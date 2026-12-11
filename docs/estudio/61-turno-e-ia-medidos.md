# 61 - O turno e a IA rival, medidos antes e depois

Escrito em 11/12/2026. Este documento guarda a frente que atacou o congelamento de fim de turno: o
tempo que o jogo passava calculando a vez dos seis povos antes de devolver o controle ao jogador. A
nota 60 guarda os modelos, a 62 a partida automática, a 63 os portões, a 64 a tela larga, a 65 o
colono a 40 pixels e a 66 a silhueta a 52 graus. Esta guarda o turno.

O trabalho mexeu em dois arquivos: `scripts/sim/jogo.gd`, no avanço de turno e na manutenção, e
`scripts/sim/ia_rival.gd`, no planejamento do rival. Nenhum dos dois mudou o que o jogo faz, e a
prova disso é a assinatura de estado: vinte conferências ao longo de 200 turnos saem iguais byte a
byte antes e depois. O que mudou foi quanto custa chegar no mesmo lugar.

## A linha de base

Medida com `tools/medir_turno.gd`, mapa 40 por 30, seis povos, semente fixa, 200 turnos, numa
execução headless sem outro processo pesado na máquina:

| medida | antes | depois | ganho |
|---|---|---|---|
| p50 | 1.653,52 ms | 503,10 ms | 3,29 vezes |
| p95 | 5.502,51 ms | 1.582,40 ms | 3,48 vezes |
| máximo | 6.744,65 ms | 2.744,27 ms | 2,46 vezes |
| total dos 200 turnos | 405.626 ms | 133.646 ms | 3,03 vezes |

A assinatura de estado, que é o que prova que o jogo continua igual, saiu idêntica: `10` igual a
`f036bada9d3735c3`, `20` igual a `4526d58a26a6cd57`, `30` igual a `0573df7d53c01726` e `200` igual a
`3bf087c83ffe2049`, nos dois lados. Nenhum empate de caminho mudou de lado, nenhuma fundação nasceu
em casa diferente.

## O retrato fino, e a armadilha dele

`build/perfil_resumo.md` quebrou o turno depois da primeira rodada. Os números são somas ao longo
dos 200 turnos, em milissegundos, e eles se aninham:

| fatia | total | parte do turno |
|---|---|---|
| rival inteiro | 40.244 | 30,1 por cento |
| plano dentro do rival | 30.512 | 22,8 por cento |
| visao_rival dentro do rival | 8.087 | 6,1 por cento |
| execucao dentro do rival | 1.645 | 1,2 por cento |
| unidades | 30.735 | 23,0 por cento |
| laco do dono | 10.187 | 7,6 por cento |
| renda | 2.148 | 1,6 por cento |
| fim de turno | 460 | 0,3 por cento |

A armadilha está na primeira leitura: `visao_rival` com 43,4 por cento do rival parece maior que o
próprio rival com 46,6 por cento do turno, o que é impossível. Os cronômetros se aninham, então o
que conta é a diferença: `visao_rival` de verdade é o rival menos o plano e menos a execução, e o
plano de verdade é o plano menos o que está dentro dele. Quem ler o perfil bruto sem desaninhar
chega em conclusão errada, e é por isso que este parágrafo existe.

## As três podas, e por que são seguras

1. **Uma dívida por dono, não por unidade.** O laço de cura em `avancar_turno` chamava
   `divida_do_dono` uma vez por unidade daquele dono, e a função recalcula manutenção de unidades e
   de edifícios a partir do estado inteiro. Agora o laço guarda o valor por dono num dicionário
   local. A equivalência é demonstrável: dentro do laço só mudam `vida` e `movimentos` da unidade
   corrente, e nenhuma das duas coisas entra em `manutencao_de_unidades`, em `manutencao_do_dono` ou
   em `rendimento`. Como a função não lê o que o laço escreve, o valor é o mesmo em todas as
   voltas.
2. **Um mapa de cidades para todas as perguntas.** `_fundacoes` e `_caminhadas` montavam cada uma o
   seu mapa de distâncias até as cidades, com a mesma origem e o mesmo raio. Agora existe um
   `mapa_cidades` compartilhado, montado uma vez por plano e passado às duas. `_espaco_para_cidade`
   passou de quatro para dois parâmetros porque o mapa já carrega a origem.
3. **Busca com o raio declarado.** `_mapa_multi` aceita um raio e corta a busca nele, marcando tudo
   o que está fora como `LONGE`, em vez de varrer o mapa inteiro para descobrir que a casa está
   longe. Os dois campos de ameaça, `RAIO_AMEACA` e `RAIO_GUARNICAO`, são de raio único, então o
   corte não muda veredito: é a mesma resposta, mais curta de obter.

Junto vieram podas menores: `grade` e `vizinhos` são içados para fora dos laços, o balde da busca
em largura é ordenado pela chave empacotada `casa.y * 65536 + casa.x` com o `sort()` nativo em vez de
ordenar listas de vetores, e `_casas_de_obra` varre o catálogo uma vez por plano.

## A prova de que a IA continua decidindo igual

`tools/teste_ia.gd` fechou em 193 provas, 0 falhas, e a contagem é parte do contrato: `TOTAL_ESPERADO`
é 193 no arquivo. As três chamadas que mudaram de assinatura foram atualizadas junto, e a prova que
já existia sobre espaço por mapa foi estendida para comparar o corte por raio contra a busca por
cidade, nos dois raios. Se o corte comesse uma casa que a busca completa visitava, a prova reprova.

O portão que sustenta isso é o 1 de `tools/portoes.ps1`: 34 suítes, 13.700 provas, 0 falhas.

## O limite honesto

O critério que a análise do Opus propôs era p95 de 100 ms e ganho de 5 vezes. O medido é p95 de
1.582,40 ms e ganho de 3,48 vezes. **O critério não foi atingido, e este documento não afirma que
foi.** O que sobrou, com número:

- `visao_rival` ainda custa cerca de 8 segundos no total porque a grade de visão é remontada por
  dono mesmo quando o conteúdo é o mesmo e só o dono muda de nome. Guardar por conteúdo exige uma
  chave estável, e a chave estável óbvia é o conjunto de casas visíveis, que é justamente o que a
  função calcula.
- `_distancias` por unidade só cai com troca de algoritmo, e toda troca de algoritmo muda desempate,
  o que muda a assinatura de estado. A assinatura idêntica foi a condição desta frente, então a
  troca fica para quem aceitar mudar o resultado.
- O laço do dono custa cerca de 10 segundos no total, e ele já foi podado onde dava sem tocar no
  estado.

O que ficou provado: o mesmo jogo, 3 vezes mais rápido no turno. O que não ficou: turno de 100 ms.
