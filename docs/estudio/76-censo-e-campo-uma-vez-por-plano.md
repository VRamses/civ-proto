# 76 - Um censo e um campo por plano

> `main`, Godot `4.7.2.stable.official.ed1daf0bf`, 12/12/2026, madrugada. Rodada seguinte à
> [75](75-turno-da-ia-pela-metade.md): em vez de cortar função quente, o alvo virou o que a IA
> pergunta mais de uma vez por plano. O plano da IA cai de 6,11 para 4,93 ms por plano, medido em
> par de execuções na mesma janela de carga, e as dez corridas seguidas são refeitas nesta árvore.

## 1. O que a rodada mudou

Os dois cortes desta rodada são de repetição, não de algoritmo: a mesma resposta era calculada mais
de uma vez dentro de um plano só, e o plano morre no fim do turno. Nada aqui muda decisão, e a prova
disso é a comparação de assinatura descrita na seção 5.

**Corte D, o censo de casas de obra uma vez por plano.** `_casas_de_obra` varre a grade inteira
procurando casa do próprio dono, fora do centro, ainda limpa, cujo terreno e tecnologia aceitem
alguma melhoria. Ela era chamada uma vez em `_producao` e mais uma vez por trabalhador, dentro de
`_casa_de_obra_mais_proxima`, e o censo é do dono: não muda entre fases do mesmo plano. Agora
`planejar` calcula o censo uma vez e passa o dicionário pronto para `_producao`, `_marchas`,
`_destino_do_civil` e `_casa_de_obra_mais_proxima`.

**Corte E, o campo de inimigo uma vez por plano.** "Perto de inimigo" é a distância até a peça
inimiga mais próxima, e as duas fases perguntavam isso com o mesmo conjunto de origens: `_producao`
comparava com `RAIO_AMEACA` (4) por cidade, `_marchas` comparava com `RAIO_GUARNICAO` (3) para achar
cidade sob ameaça. Cada fase montava o seu próprio campo multi-origem. Agora `planejar` monta um
campo só, com o maior dos dois raios, `maxi(RAIO_AMEACA, RAIO_GUARNICAO)`, e as duas fases leem dele.

O raio maior é o que torna o corte exato: o campo carrega distância verdadeira até o raio 4, então
quem compara com 4 continua vendo tudo que comparava, e quem compara com 3 continua rejeitando a
casa de distância 4 exatamente como rejeitava antes. Casa fora do raio não entra no dicionário e
responde `LONGE`, que é a resposta que as duas fases já liam para ausência de chave.

## 2. O perfil que apontou o alvo

O instrumento desta rodada é `build/perfil5.py`, que carimba o custo do anel por chamador, o censo
de casas de obra, `_aproximar` e quantas casas o anel andou. Uma corrida de `200` turnos, que
produzem `1000` planos, `build/pf5_run1.txt`:

| linha | ms por 1000 planos | chamadas |
|---|---|---|
| censo de casas de obra | 1.365,9 | 1.721 |
| anel da cidade ameaçada | 184,8 | 8.054 |
| anel do mais próximo | 1.227,1 | 4.611 |
| anel da casa de obra | 16,3 | 721 |
| `_aproximar` (inclui passos e distâncias) | 1.307,7 | 8.271 |
| casas andadas pelo anel | 774.245 | 13.386 chamadas |

Duas leituras saem daí e as duas viraram corte. O censo custa `0,79` ms por chamada e era chamado
`1,72` vez por plano: uma vez é obrigatória, a segunda é repetição. E o anel do mais próximo custa
`0,27` ms por chamada, com `58` casas andadas em média, o que diz que a busca em anel do corte B e C
da [75](75-turno-da-ia-pela-metade.md) já está no tamanho do problema, não é gordura de laço.

## 3. Antes e depois por função

Contas por `1000` planos, juntando o `perfil5` desta rodada com a contagem de chamadas do `perfil4`
da [75](75-turno-da-ia-pela-metade.md):

| item | antes | depois | variação |
|---|---|---|---|
| censo de casas de obra, chamadas | 1.721 | 1.000 | -41,9% |
| censo de casas de obra, custo | 1,37 ms/plano | 0,79 ms/plano | -42,3% |
| campo de inimigo, chamadas | 2 | 1 | -50,0% |
| campo de inimigo, custo | 1,21 ms/plano | 0,61 ms/plano | -49,6% |
| plano da IA inteiro | 6,11 ms/plano | 4,93 ms/plano | -19,3% |
| plano da IA por turno | 30,6 ms | 24,7 ms | -5,9 ms |

## 4. O par de execuções

Duas rodadas de base e duas novas, alternadas na mesma janela de carga, `build/ab3_base1.txt`,
`ab3_novo1.txt`, `ab3_base2.txt` e `ab3_novo2.txt`. Base é `a713716`, a árvore da
[75](75-turno-da-ia-pela-metade.md).

| medida | base 1 | novo 1 | base 2 | novo 2 |
|---|---|---|---|---|
| p50 | 91,78 | 89,66 | 117,70 | 109,61 |
| p95 | 148,38 | 134,81 | 179,33 | 176,06 |
| pior turno | 173,83 | 165,77 | 217,86 | 209,56 |
| média | 92,34 | 85,63 | 108,67 | 103,20 |

Média do turno: `-6,71` ms no primeiro par e `-5,47` ms no segundo, `-6,09` ms na média dos dois, o
que dá `-6,5%` de tempo de turno. A previsão da seção 3 era `5,95` ms por turno, então o medido e o
previsto fecham dentro de 2%. A carga subiu durante a janela, e isso aparece na coluna: o mesmo
código de base fez `92,34` e depois `108,67` ms de média, `17,7%` de diferença sem uma linha
diferente. Por isso o que vale é o par, não a coluna.

## 5. As dez corridas seguidas, cada uma em processo novo

Árvore com os cortes D e E, `build/n2_run1.txt` a `r10.txt`:

| rodada | p50 | p95 | pior turno | média | carga média |
|---|---|---|---|---|---|
| r1 | 108,48 | 175,17 | 192,71 | 103,14 | 68% |
| r2 | 117,96 | 181,20 | 209,55 | 108,93 | 76% |
| r3 | 106,93 | 163,77 | 183,92 | 100,00 | 61% |
| r4 | 90,59 | 176,32 | 211,94 | 94,81 | 61% |
| r5 | 103,87 | 171,06 | 206,28 | 100,52 | 72% |
| r6 | 108,89 | 175,87 | 210,29 | 102,95 | 72% |
| r7 | 107,77 | 147,07 | 179,19 | 97,07 | 63% |
| r8 | 91,95 | 178,22 | 205,86 | 97,93 | 67% |
| r9 | 111,99 | 171,69 | 192,47 | 104,41 | 71% |
| r10 | 107,57 | 167,83 | 198,41 | 100,90 | 71% |

Mediana das dez: p50 `107,67`, p95 `173,43`, média `100,71`, pior turno `202,13` ms, com o pior de
todos em `211,94` ms.

A conferência de comportamento foi por comparação de string inteira contra a base `9231cbc`: as
vinte assinaturas de estado são idênticas nas dez corridas oficiais, nas duas corridas novas do par
e na corrida do perfil, treze execuções no total, zero divergência.

Dois alvos ficam ditos como são. **O p95 de 100 ms continua não atingido**: mediana `173,43` ms. **O
teto de 250 ms no pior turno foi respeitado nas dez**, e essa é a diferença grande em relação à
[75](75-turno-da-ia-pela-metade.md), onde oito de dez passaram; a [75](75-turno-da-ia-pela-metade.md)
teve duas corridas acima do teto e uma delas, `637,20` ms, num pico de carga de 96%.

## 6. A carga desta janela, para a tabela não mentir

Esta madrugada a máquina estava mais livre que a da [75](75-turno-da-ia-pela-metade.md): carga média
mediana de `69,45%` contra `87,65%`, com pico mediano de `87%` contra `95%`. A tabela desta rodada
tem p50 `107,67` e a da [75](75-turno-da-ia-pela-metade.md) tinha `133,34`, mas essa diferença de
`25,67` ms **não é toda de código**: são `18,2` pontos de carga a menos na mesma máquina. O número
que isola o código é o par da seção 4, `-6,09` ms por turno.

Correlação de carga contra tempo por turno, nas dez corridas desta árvore:

| par medido | correlação `r` |
|---|---|
| carga contra média do turno | 0,831 |
| carga contra p95 | 0,479 |
| carga contra pior turno | 0,436 |

A correlação da média subiu para `0,831` e a do pior turno caiu para `0,436` nesta janela, contra
`0,765` e `0,581` na [75](75-turno-da-ia-pela-metade.md). As duas janelas juntas dão vinte e oito
corridas com a mesma árvore de medição, e o que se mantém nas duas é a média acompanhando a carga.
O pior turno não acompanha de perto, porque ele é evento raro: quando a máquina rouba o processo, o
pico aparece em um turno só, e não na média do intervalo.

## 7. O que sobrou e a conta do p95 de 100 ms

Sobra no plano da IA, por `1000` planos: anel do mais próximo `1.227,1` ms, `_aproximar` `1.307,7` ms
(com `_passos` e `_distancias` dentro), censo de casas `790` ms, campo de cidades `610` ms, campo de
inimigo `610` ms. O plano inteiro é `4,93` ms por plano, `24,7` ms por turno.

Com a média desta janela em `100,71` ms por turno e `24,7` deles no plano da IA, mesmo zerando o
plano inteiro a média cairia para uns `76` ms e o p95 ficaria na casa dos `140` a `150` ms, porque a
largura da distribuição não vem da IA. As fases do lado do jogo continuam sendo a maior parte do
turno: `p_renda` `25` ms, `v_prod` `24` ms e `p_producao` `10` ms, medidos na
[75](75-turno-da-ia-pela-metade.md) e não tocados nesta rodada. **O p95 de 100 ms não fecha por
corte de IA**, e a distância que falta agora é maior que o plano da IA inteiro.

## 8. O que fica aberto

- **Campo multi-origem das cidades inimigas no ataque da marcha.** A conta foi refeita nesta rodada
  e o ganho líquido estimado é de `0,4` ms por plano, não `1,2`: o campo custa uma BFS de grade
  inteira e substitui apenas as buscas de cidade inimiga, que já param no primeiro anel com
  candidata. Deixou de ser prioridade com o número na mão.
- **`_passos` com raio.** `_aproximar` faz BFS de grade inteira a partir da cidade alvo só para ler a
  distância de um punhado de casas vizinhas da peça. Um BFS que para em `dist(peça, alvo) +
  movimentos` cortaria perto de metade desse custo, mas o memo de `passos` é compartilhado no plano e
  um campo truncado mentiria para a segunda peça que consultasse a mesma origem. Precisa de raio
  registrado por entrada do memo antes de valer.
- **Censo de casas de obra.** Continua varrendo a grade inteira uma vez por plano, `0,79` ms por
  plano, porque não existe índice de casas do dono na visão. Fazer o índice é mudança de contrato da
  visão, não corte de laço.
- **Fases do lado do jogo.** `p_renda` e `v_prod` somam `49` ms por turno contra `24,7` do plano da
  IA, e nenhuma das duas é plano de rival.
- **As dez corridas valem para esta árvore.** Qualquer corte novo derruba a tabela inteira: o
  protocolo é dez corridas novas depois da última mudança de código, nunca antes.
