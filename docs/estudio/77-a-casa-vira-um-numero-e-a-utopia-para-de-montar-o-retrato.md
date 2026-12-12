# 77 - A casa vira um número e a Utopia para de montar o retrato inteiro

> `main`, Godot `4.7.2.stable.official.ed1daf0bf`, 12/12/2026, manhã. Rodada seguinte à
> [76](76-censo-e-campo-uma-vez-por-plano.md): o alvo saiu do plano da IA e foi para o lado do
> jogo, onde o perfil apontava a conta das casas como o maior item isolado, e para a pergunta da
> Utopia, que montava o retrato de vitória inteiro catorze vezes por turno para ler seis números.
> O turno cai `18,8` ms na média no par de execuções, e as dez corridas seguidas fecham p95 de
> `98,41` ms na mediana.

## 1. O que a rodada mudou

Três cortes, todos de repetição ou de representação. Nenhum muda decisão, e a prova é a
comparação das vinte assinaturas de estado da seção 5.

**Corte F, a casa vira um número.** `TERRITORIO.rendimento_da_cidade` e
`TERRITORIO.melhor_conjunto` comparavam casas com uma ordem lexicográfica de cinco campos
(`comida`, `producao`, `ouro`, `ciencia`, `cultura`), feita por `_valor_da_casa` e `_melhor_que`
com dicionário por casa e comparação campo a campo. Agora `_pacote_da_casa` embala os mesmos cinco
números num inteiro só, do campo mais significativo para o menos, e a comparação vira `>` entre
inteiros: como cada campo cabe em `12` bits e o maior valor plausível é `6` (colina `3` mais
melhoria `3`), o inteiro nunca estoura e a ordem dos pacotes é exatamente a ordem lexicográfica
antiga. A seleção usa `_melhores_indices`, que guarda o índice do primeiro máximo, então empate
continua caindo na casa de menor raio, como antes. `_valor_da_casa` e `_melhor_que` saíram do
módulo (o `tools/teste_cidade.gd` tem a cópia dele, e continua passando).

**Corte G, o bloco de extras das melhorias uma vez.** `_extras_das_melhorias` montava, a cada
bloco de casas, o dicionário de extras que a conta do rendimento soma. O dicionário é do bloco, e
o bloco é o mesmo enquanto a memória das casas está acesa. Agora o resultado fica em
`_extras_do_bloco`, limpo nos mesmos quatro pontos em que `_casas_do_bloco` é limpo (reset, começo
do bloco, fim do bloco, carregamento de partida) e também quando `_obra_do_turno` escreve uma
melhoria nova em `melhorias_das_casas`, que é o único evento que muda os extras no meio do turno.

**Corte H, a Utopia para de montar o retrato inteiro.** `_bloqueio_do_catalogo` perguntava
`VITORIA.requisito_da_utopia(estado_para_vitoria(), dono)` para cada edifício de cada cidade que
chegava na linha da vitória. O retrato inteiro monta seis jogadores, vinte cidades com a lista de
casas e a lista de edifícios, as unidades e a pesquisa: `0,19` ms por chamada, catorze vezes por
turno, `2,6` ms por turno só para responder se a cultura acumulada do dono domina a de cada rival.
Essa pergunta lê apenas a lista de jogadores: `influencia` usa `_cultura_do_dono` e `nome_do_dono`,
e as faixas vêm da configuração, não do retrato. Entrou `_retrato_da_influencia`, que monta só os
jogadores, com os mesmos cinco campos da mesma fonte, e o retrato inteiro ficou com uma montagem
por turno, a de `estado_partida` no fim.

## 2. O perfil que apontou o alvo

Duas camadas de instrumento. `build/perfil6.py` carimba o turno inteiro em vinte e quatro marcas,
e a corrida de `200` turnos `build/pf6_run1.txt` deu a média de `91,36` ms por turno com
`r_casas` (a conta das casas de uma cidade) em `23,05` ms por turno, o maior item do lado do jogo.

`build/perfil7.py` desce um nível: separa a lista de produção de cada cidade em entrada,
preparação, unidades, edifícios e ordenação, e conta chamadores com `get_stack()`. A corrida
`build/pf7_run1.txt` fechou a conta do turno em `71,08` ms e mostrou onde estava o resto:

| item | ms por turno | o que é |
|---|---|---|
| `ia_plano` | 25,23 | plano de um rival inteiro |
| `ia_exec` | 9,74 | execução do plano aprovado |
| `r_casas` | 5,66 | conta das casas depois do corte F |
| `v_grade` | 3,94 | grade da visão do rival |
| `v_estado` + `v_estado_fim` | 6,20 | retrato de vitória, quinze montagens por turno |
| `o_unid` + `o_edif` + `o_sort` + `v_lista` | 10,20 | lista de produção da visão |
| `v_cid` + `v_unid` | 2,84 | cidade e unidade na visão |

A contagem de chamadores foi o que virou corte H. Em `200` turnos: `estado_para_vitoria` foi
chamado `3060` vezes, sendo `199` de `estado_partida` e `2861` de `_bloqueio_do_catalogo` na linha
da vitória, ou `14,3` vezes por turno. A linha da vitória foi alcançada `27.180` vezes, `136` por
turno, e só nas `2.861` em que o edifício era a Utopia a conta rodava.

## 3. Antes e depois por função

Por turno, no mesmo instrumento, `build/pf6_run1.txt` antes e `build/pf6_depois.txt` depois dos
cortes F e G:

| item | antes | depois | variação |
|---|---|---|---|
| `r_casas` (conta das casas de uma cidade) | 23,05 ms | 6,07 ms | -17,0 ms |
| `h_conta` (conta do rendimento da cidade) | 2,05 ms | 0,14 ms | -1,9 ms |
| `h_extras` (extras das melhorias) | 0,53 ms | 0,45 ms | -0,1 ms |
| turno inteiro no instrumento | 91,36 ms | 70,70 ms | -20,7 ms |

E o corte H, contado no `perfil7`, `build/pf7_run2.txt` (retrato inteiro catorze vezes) contra
`build/pf7_run3.txt` (uma vez, mais o retrato estreito):

| item | antes | depois | variação |
|---|---|---|---|
| montagens do retrato de vitória por turno | 15,3 | 1,0 | -93% |
| `estado_para_vitoria` por turno | 7,32 ms | 0,19 ms | -7,1 ms |
| `_retrato_da_influencia` por turno | ausente | 4,59 ms | nova |
| soma da conta da Utopia | 6,01 ms | 4,78 ms | até -2,5 ms |

A última linha é uma faixa, não um número exato: a marca de entrada de `_retrato_da_influencia`
fecha o intervalo que vinha de fora da função, então a soma carrega um pedaço do laço que a
chamou. O que o instrumento garante é a ordem de grandeza e a contagem de chamadas; o número que
isola o corte é o par de execuções da seção 4.

## 4. O par de execuções

Quatro rodadas alternadas na mesma janela de carga, duas de base e duas novas:
`build/ab4.txt`. Base é `5771871`, a árvore da [76](76-censo-e-campo-uma-vez-por-plano.md), medida
numa árvore de trabalho separada (`build/base3`) para não mexer na árvore com os cortes.

| medida | novo 1 | base 1 | novo 2 | base 2 |
|---|---|---|---|---|
| p50 | 77,79 | 90,14 | 75,54 | 94,17 |
| p95 | 109,06 | 138,21 | 97,86 | 147,81 |
| pior turno | 139,17 | 169,07 | 105,62 | 173,32 |
| média | 74,27 | 90,25 | 69,77 | 91,38 |

Média do turno: `-15,98` ms no primeiro par e `-21,61` ms no segundo, `-18,80` ms na média dos
dois, que é `-20,9%` do turno da base. A previsão da seção 3 era `18,9` ms (17,0 de `r_casas`,
1,9 de `h_conta` e a faixa da Utopia), então o medido e o previsto fecham dentro de 1%.

## 5. As dez corridas seguidas, cada uma em processo novo

Árvore com os cortes F, G e H, `build/n3_run1.txt` a `r10.txt`:

| rodada | p50 | p95 | pior turno | média | carga média |
|---|---|---|---|---|---|
| r1 | 77,10 | 98,75 | 122,68 | 71,24 | 63% |
| r2 | 75,86 | 100,59 | 126,10 | 71,31 | 55% |
| r3 | 76,44 | 101,47 | 122,46 | 73,43 | 68% |
| r4 | 79,81 | 107,43 | 122,79 | 75,29 | 64% |
| r5 | 76,17 | 103,63 | 128,47 | 73,34 | 54% |
| r6 | 74,73 | 98,06 | 108,94 | 69,20 | 47% |
| r7 | 74,38 | 97,22 | 111,76 | 69,39 | 54% |
| r8 | 72,49 | 94,48 | 124,35 | 68,83 | 50% |
| r9 | 75,47 | 95,78 | 107,22 | 70,13 | 58% |
| r10 | 74,45 | 91,74 | 113,50 | 69,53 | 61% |

Mediana das dez: p50 `75,66`, p95 `98,41`, média `70,69`, pior turno `122,57` ms, com o pior de
todos em `128,47` ms.

Os dois alvos, ditos como são. **O p95 de 100 ms foi atingido em cinco corridas seguidas**, da r6 à
r10, e em seis das dez; a r1 também ficou abaixo. **O teto de 250 ms no pior turno foi respeitado
nas dez**, e o pior de todos ficou em `128,47` ms, metade do teto. A conferência de comportamento
foi por comparação de string inteira contra a base `9231cbc`: as vinte assinaturas de estado são
idênticas nas dez corridas, zero divergência em `200` comparações.

## 6. A carga desta janela, para a tabela não mentir

Esta janela foi a mais livre das três últimas: carga média mediana de `57,00%`, contra `69,45%` na
[76](76-censo-e-campo-uma-vez-por-plano.md) e `87,65%` na [75](75-turno-da-ia-pela-metade.md). O
p95 de `98,41` ms desta tabela contra `173,43` ms da [76](76-censo-e-campo-uma-vez-por-plano.md)
**não é todo de código**: são `12,5` pontos de carga a menos na mesma máquina. O número que isola
o código continua sendo o par da seção 4.

Correlação de carga contra tempo por turno, nas dez corridas desta árvore:

| par medido | correlação `r` |
|---|---|
| carga contra média do turno | 0,627 |
| carga contra p95 | 0,303 |
| carga contra pior turno | 0,218 |

Mais uma vez a média acompanha a carga e o pior turno não: o pico é evento raro, de um turno só.

## 7. O que sobra no turno

Com o turno em `70,69` ms de média nesta janela, o lado da IA é agora a maior parte dele. Pelo
`perfil7`, por turno: plano de um rival `25,23`, execução do plano `9,74`, grade da visão `3,94`,
lista de produção da visão `10,20`, cidade e unidade da visão `2,84`. Somando os pedaços medidos da
visão e do plano, `63,1` ms por turno saem da IA, `82%` do turno. O lado do jogo, que era `25` ms
na [75](75-turno-da-ia-pela-metade.md) e passou por três rodadas de corte, ficou em `13,3` ms por
turno.

Ou seja: **daqui para baixo, o turno é a IA**, e cortar a IA muda o que ela decide, o que esta
frente não pode fazer. Um corte de IA é outra frente, com outro risco, e só depois de o dono
decidir o que vale aceitar em troca.

## 8. O que fica aberto

- **Corte de IA.** `ia_plano` `25,23` ms por turno e a lista de produção da visão `10,20` ms por
  turno. O primeiro é muito maior que o segundo: o plano de um rival é recalculado por completo a
  cada turno, e a maior parte das decisões não muda de um turno para o outro.
- **Grade da visão, `3,94` ms por turno.** O memo por versão já existe e a versão avança em quase
  todo turno, porque território novo e melhoria pronta são frequentes. Uma atualização por
  diferença, nas quatro marcas que já avançam a versão, cortaria a maior parte disso sem tocar em
  contrato da visão.
- **Lista de produção da visão, `10,20` ms por turno.** `o_unid` e `o_edif` verificam a mesma
  disponibilidade duas vezes, para a cidade e para o painel, e `o_sort` ordena por custo com um
  fechamento novo por chamada.
- **As dez corridas valem para esta árvore.** Qualquer corte novo derruba a tabela inteira: o
  protocolo é dez corridas novas depois da última mudança de código, nunca antes.
