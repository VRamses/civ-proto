# 97 - A lista de produção sai pronta por dono

> `main`, Godot `4.7.2.stable.official.ed1daf0bf`, 14/12/2026, madrugada. Rodada seguinte à
> [96](96-a-hud-depois-do-rework.md), que fechou a faixa nova: com a tela provada, o alvo voltou ao
> turno, que era o pedaço mais lento do jogo e o único com número na meta. A visão que a IA lê
> montava a lista de produção de cada cidade do rival cinco vezes por turno, uma por cidade; agora
> ela monta uma vez por dono e responde por cidade só o que muda de cidade para cidade. O p95 do
> turno cai de `94,10` para `86,02` ms no par de execuções, e a partida inteira sai com as mesmas
> assinaturas de antes.

## 1. O que estava sendo repetido

`visao_rival(dono)` monta o retrato que o rival lê. Um dos campos é `producao`, a lista de itens que
cada cidade do dono pode produzir, e ela vinha de `opcoes_da_cidade(cidade_id)`, chamada uma vez por
cidade do dono e uma vez por dono, em todo turno. Cada chamada refazia, para a cidade inteira:

- as trinta e quatro linhas de unidade do catálogo, das quais ficam as do povo: custo por
  `custo_de_unidade` e bloqueio por `_bloqueio_do_catalogo`;
- as trinta e cinco linhas de edifício: custo, bloqueio e rendimento de felicidade e defesa;
- as seis linhas de maravilha, por `_linha_da_maravilha`;
- a ordenação das linhas por custo e identificador, que no turno 31 de uma partida real são
  sessenta e sete por cidade.

A conta foi medida, não suposta. Com o instrumento dentro do `visao_rival`, em quarenta turnos e
duzentas amostras, a visão custava `11,65` ms por turno, e a lista de produção era `8,86` ms disso,
`76%` do total. O resto se dividia em unidades `0,77`, cidades `1,01`, listas `0,50` e censo `0,52`
ms por turno. O nono corte ([70](70-nono-corte-da-lista-de-producao.md)) já tinha tirado daqui o
que era do dono dentro de uma chamada: os conjuntos de edifícios erguidos e de tecnologias prontas
passaram a ser montados uma vez e repassados. O que sobrou foi a repetição entre cidades: a mesma
varredura do catálogo, com os mesmos conjuntos, para a cidade seguinte do mesmo dono.

Vale o número: um rival com três cidades pagava três varreduras completas do catálogo por turno, e
cinco rivais pagam quinze. O que depende da cidade são duas coisas, e só duas: o que ela já ergueu,
que troca o bloqueio por "já construído", e se ela tem costa, que decide as unidades e maravilhas
que pedem litoral.

## 2. O corte

Entrou `_producao_para_ia(dono)` em `scripts/sim/jogo.gd`, ao lado de `opcoes_da_cidade` e não no
lugar dela:

- uma vez por dono, monta os conjuntos de `_edificios_do_dono` e `_tecnologias_do_dono` e varre o
  catálogo de unidades, o de edifícios e o de maravilhas, guardando em cada linha o custo, o nome, o
  tipo, o bloqueio e, nos edifícios, a felicidade e a defesa;
- por cidade do dono, copia as linhas, troca o bloqueio por "já construído" quando a cidade tem a
  obra, aplica "exige cidade costeira" quando a linha pede litoral e a cidade não tem, e ordena por
  custo e identificador.

A regra continua com uma casa só: o bloqueio de cada item é perguntado a `_bloqueio_do_catalogo`,
com os conjuntos do dono, e as maravilhas a `_linha_da_maravilha`. O que mudou é quantas vezes a
mesma pergunta é feita. A ordem das perguntas dentro de `_bloqueio_do_catalogo` é a mesma de antes,
e o conjunto de construídos entra vazio para ser aplicado depois, por cidade, exatamente como a
consulta da tela faz na primeira pergunta dela. Por isso o texto de bloqueio sai idêntico, e não
parecido.

`visao_rival` passa a chamar `_producao_para_ia(dono)` uma vez e a ler o dicionário por cidade. A
tela não mudou de caminho: `opcoes_da_cidade` continua sendo a regra contada do começo, e é por
isso que ela serve de referência na prova da seção 3.

## 3. A prova de que a lista é a mesma

A otimização não muda decisão nenhuma, e a prova disso tem duas partes.

**Linha por linha.** `tools/teste_ia.gd` ganhou a conferência `_primeira_divergencia_da_producao`:
em cada turno da partida de equivalência, para o dono do rodízio, compara a lista nova com
`opcoes_da_cidade` cidade por cidade, na ordem, campo por campo (identificador, nome, tipo,
bloqueio, custo, felicidade, defesa), e ainda confere que o número de cidades da lista é o número de
cidades do dono no mapa. Rodou em **540 conferências** (60 turnos em três sementes e três tamanhos),
com zero divergências. A suíte passou de `258` para `259` provas, porque a conferência nova é uma
prova a mais e não um detalhe de log.

**Turno inteiro.** As vinte marcas de assinatura do medidor, uma a cada dez turnos em duzentos, são
idênticas às de antes do corte, da primeira (`10=e31e9f3bdb832d1f`) à última
(`200=e0edb7b4d1a02ecd`). A equivalência do `teste_ia` fechou em `540` de `540` turnos, zero
divergentes, e o portão 2, que compara o estado do jogo com a tabela, passou com código 0.

## 4. Medida, par de execuções

200 turnos, mapa `44x30`, seis povos, semente `20261211`, `tools/medir_turno.gd`, um processo Godot
por vez, as duas corridas na mesma madrugada e na mesma máquina.

| | p50 | p95 | máximo | média | total |
|---|---|---|---|---|---|
| antes do corte | 74,39 | 94,10 | 103,18 | 72,11 | 14.421 ms |
| depois do corte | 69,65 | 86,02 | 97,96 | 67,91 | 13.582 ms |
| diferença | −4,74 | −8,08 | −5,22 | −4,20 | −839 ms |

O p95 é o número que a meta usa: nonagésimo quinto percentil, o turno que só um em vinte passa
daquele tempo. Ele caiu `8,6%` e ficou com `14` ms de folga até a meta de `100` ms, contra `5,9` ms
de folga antes. Uma corrida só, porém, é o que a máquina quis dar naquele minuto, e por isso a
seção seguinte repete a medida dez vezes de cada lado.

## 5. Dez corridas seguidas, dez de cada lado

O mesmo comando, dez vezes com o corte e dez vezes sem ele, cada corrida em processo novo. As vinte
corridas saíram com a **mesma linha de resumo**: vinte marcas de assinatura iguais, uma a cada dez
turnos em duzentos, `10=e31e9f3bdb832d1f` até `200=e0edb7b4d1a02ecd`. O jogo não mudou de
comportamento em nenhuma delas.

| mediana de dez corridas | p50 | p95 | máximo | média | total |
|---|---|---|---|---|---|
| sem o corte | 75,98 | 93,96 | 120,66 | 74,00 | 14.800 ms |
| com o corte | 71,94 | 89,04 | 110,52 | 70,10 | 14.020 ms |
| diferença | −4,04 | −4,92 | −10,14 | −3,90 | −780 ms |

Percentualmente, `−5,3%` no p50, `−5,2%` no p95 e `−5,3%` na média: o ganho é o mesmo nos três, o
que é o esperado de um corte que só tira trabalho repetido.

O p95 não é estável de uma corrida para outra, e essa é a parte honesta da madrugada: sem o corte,
três das dez corridas passaram de `100` ms (pior `107,61`); com o corte, uma passou (`102,23`). A
meta de `100` ms vale na mediana, com `11` ms de folga, e vale em nove das dez corridas do lado de
cá contra sete do lado de lá. Uma corrida isolada acima de `100` não é regressão do jogo: é a mesma
carga da máquina que faz o máximo oscilar entre `88,97` e `150,23` ms com o código novo.

## 6. O que a conta mostra por dentro

Um diagnóstico de dez segundos, no turno 31 de uma partida real, com treze cidades fundadas e cinco
rivais. Os catálogos: `34` unidades, `35` edifícios, `6` maravilhas. Cada cidade devolve `67` linhas.

| | consulta da tela, cidade por cidade | lista nova, por dono |
|---|---|---|
| dono com 1 cidade | 881 µs | 836 µs |
| dono com 3 cidades | 2.124 a 2.547 µs | 1.361 a 2.227 µs |
| treze cidades | 9.882 µs | 7.753 µs |

O caminho novo custa `21%` menos no total, e a diferença cresce com o número de cidades do mesmo
dono: com uma cidade só, os dois caminhos fazem o mesmo trabalho e o ganho é ruído. Quem paga a
conta agora é a cópia de sessenta e sete dicionários por cidade, que a visão consome logo depois em
seis campos. Essa cópia é o próximo candidato, se o turno voltar a incomodar.

## 7. O que sobrou, com número

O plano da IA continua sendo o maior item isolado do turno, e a visão, depois deste corte, responde
por poucos milissegundos. O que sobra na lista de produção é o que não se repete entre cidades: as
linhas do catálogo são calculadas uma vez por dono e a ordenação é a única conta por cidade.

## 8. O que a rodada não tocou

- Nenhuma decisão da IA, nenhum custo, nenhum texto de bloqueio. A prova da seção 3 é exatamente
  isso, e é o que permite o corte entrar sem rebasear as duas tabelas de assinatura.
- A tela continua chamando `opcoes_da_cidade`, que é a regra contada do começo. Se um dia a tela
  passar a chamar a lista nova, ela herda de graça a conta feita uma vez por dono.
- `tools/perfil_turno.gd` ganhou um aviso no cabeçalho: as linhas "visao" e "plano" são pedaços da
  linha "rival", não fases ao lado dela, e somar as três conta duas vezes. A medição que vale para
  meta continua sendo a do `tools/medir_turno.gd`.

## 7. O que a rodada não tocou

- Nenhuma decisão da IA, nenhum custo, nenhum texto de bloqueio. A prova da seção 3 é exatamente
  isso, e é o que permite o corte entrar sem rebasear as duas tabelas de assinatura.
- A tela continua chamando `opcoes_da_cidade`, que é a regra contada do começo. Se um dia a tela
  passar a chamar a lista nova, ela herda de graça a conta feita uma vez por dono.
