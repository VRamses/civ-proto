# 61 - O turno e a IA rival, medidos antes e depois

Escrito em 11/12/2026. Este documento guarda a frente que atacou o congelamento de fim de turno: o
tempo que o jogo passava calculando a vez dos seis povos antes de devolver o controle ao jogador. A
nota 60 guarda os modelos, a 62 a partida automática, a 63 os portões, a 64 a tela larga, a 65 o
colono a 40 pixels e a 66 a silhueta a 52 graus. Esta guarda o turno até a quarta poda; o quinto e o
sexto corte, que baixaram o p95 para 196,59 ms, estão na [67](67-quinto-e-sexto-corte-do-turno.md).

O trabalho mexeu em dois arquivos: `scripts/sim/jogo.gd`, no avanço de turno e na manutenção, e
`scripts/sim/ia_rival.gd`, no planejamento do rival. Nenhum dos dois mudou o que o jogo faz, e a
prova disso é a assinatura de estado: vinte conferências ao longo de 200 turnos saem iguais byte a
byte antes e depois. O que mudou foi quanto custa chegar no mesmo lugar.

## A linha de base

Medida com `tools/medir_turno.gd`, mapa 40 por 30, seis povos, semente fixa, 200 turnos, numa
execução headless sem outro processo pesado na máquina:

| medida | antes | três podas | quatro podas | ganho total |
|---|---|---|---|---|
| p50 | 1.653,52 ms | 503,10 ms | 393,00 ms | 4,21 vezes |
| p95 | 5.502,51 ms | 1.582,40 ms | 1.385,54 ms | 3,97 vezes |
| máximo | 6.744,65 ms | 2.744,27 ms | 1.770,60 ms | 3,81 vezes |
| total dos 200 turnos | 405.626 ms | 133.646 ms | 108.075 ms | 3,75 vezes |

A coluna das três podas é a da primeira rodada; a das quatro é a da mesma sexta-feira, depois da poda
descrita mais abaixo, medida com o mesmo comando e a mesma semente.

A assinatura de estado, que é o que prova que o jogo continua igual, saiu idêntica nas duas etapas:
`10` igual a `f036bada9d3735c3`, `20` igual a `4526d58a26a6cd57`, `30` igual a `0573df7d53c01726` e
`200` igual a `3bf087c83ffe2049`, nos dois lados. Nenhum empate de caminho mudou de lado, nenhuma
fundação nasceu em casa diferente.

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

## O perfil novo, e a quarta poda

O perfil antigo envelheceu: ele era de antes das três podas. Para achar a quarta, uma cópia
instrumentada de `jogo.gd` e `ia_rival.gd` marcou cada fase do plano e cada pedaço da visão, somando
ao longo dos 200 turnos. A instrumentação foi revertida com `git checkout` e não está no repositório.
Mesma configuração da medida: 40 por 30, seis povos, semente fixa, 200 turnos, total de 133.725 ms
naquela execução.

| fatia | total | parte do plano ou da visão |
|---|---|---|
| `_marchas` | 22.631 | 68 por cento do plano |
| `_ataques` | 6.408 | 19 por cento do plano |
| `_caminhadas` | 1.853 | 6 por cento do plano |
| `_producao` do plano | 1.582 | 5 por cento do plano |
| `mapa_cidades` | 941 | 3 por cento do plano |
| resto do plano | 52 | menos de 1 por cento |
| plano inteiro | 33.467 | 25 por cento do turno |
| `grade` da visão | 4.975 | 47 por cento da visão |
| opções de cidade da visão | 4.696 | 45 por cento da visão |
| listas de unidades e cidades | 800 | 8 por cento da visão |
| visão inteira | 10.477 | 8 por cento do turno |

A conta que domina é a marcha, e dentro dela o suspeito de sempre: `_distancias` é um Dijkstra de
mapa inteiro, com baldes e ordenação por nível, e era chamada uma vez por peça que anda, uma vez por
colono e mais uma vez por trabalhador que vai para a casa da obra. O resultado dela só é consultado
para casas com custo até `movimentos`: quem chama descarta tudo acima disso na primeira linha do laço.
Ou seja, o plano pagava a grade inteira para olhar duas ou três casas de distância.

**A quarta poda: raio declarado na busca de custo.** `_distancias` ganhou um parâmetro de raio, e os
três chamadores passam `movimentos`, que era o limite que eles já aplicavam depois. É a mesma poda da
busca em passos, aplicada à busca de custo. A equivalência é demonstrável e não depende de teste:

- casa com custo acima do raio era descartada por quem chama, então o veredito dela é o mesmo da
  ausência;
- o corte para de processar níveis a partir do raio, e uma casa de custo até o raio só pode ser
  descoberta de um nível menor que o raio, que continua sendo processado;
- a ordem de descoberta das casas que ficam é a mesma, porque os níveis menores são processados na
  mesma ordem e a ordenação por casa dentro do balde não mudou. Como o empate das fases seguintes é
  decidido por essa ordem, o empate não muda de lado.

Medido com o mesmo comando, 200 turnos: p50 de 499,19 para 393,00 ms, p95 de 1.601,28 para 1.385,54
ms, máximo de 1.786,85 para 1.770,60 ms e total de 133.725 para 108.075 ms. As vinte conferências de
assinatura saíram idênticas, das dez às duzentas, e a bateria de portões fechou verde depois.

A conferência por turno, que é a prova mais fina, também rodou nesta etapa: a tabela-base de 540
turnos (três sementes, os três tamanhos de mapa, 60 turnos cada) foi gerada na árvore de antes com
`tools/medir_turno.gd --golden`, guardada em `build/assinaturas_base.txt` e comparada turno a turno
depois da poda. Resultado: **540 turnos conferidos de 540, 0 divergentes**.

Duas armadilhas apareceram nessa conferência e ficaram fechadas:

- a tabela-base mora em `build/`, que não vai para o git, e tinha desaparecido. Sem ela a suíte
  imprimia "assinatura por turno NAO conferida" e passava assim mesmo: o portão ficava verde sem a
  prova que ele deveria cobrar. Agora a tabela foi gerada de novo a partir de `HEAD` antes da poda, e
  o processo está escrito acima, com o comando de cada uma das nove configurações;
- a prova comparava chave por chave, e uma tabela com formato de chave diferente deixaria zero turnos
  comparados e zero divergências, que é o mesmo veredito de uma comparação perfeita. A prova passou a
  exigir `turnos_comparados > 0` quando a tabela existe e imprime o número conferido no log.

## A prova de que a IA continua decidindo igual

`tools/teste_ia.gd` fechou em 193 provas, 0 falhas, e a contagem é parte do contrato: `TOTAL_ESPERADO`
é 193 no arquivo. As três chamadas que mudaram de assinatura foram atualizadas junto, e a prova que
já existia sobre espaço por mapa foi estendida para comparar o corte por raio contra a busca por
cidade, nos dois raios. Se o corte comesse uma casa que a busca completa visitava, a prova reprova.

O portão que sustenta isso é o 1 de `tools/portoes.ps1`: 34 suítes, 13.700 provas, 0 falhas.

## O limite honesto

O critério que a análise do Opus propôs era p95 de 100 ms e ganho de 5 vezes. O medido é p95 de
1.385,54 ms e ganho de 3,97 vezes no p95, com 4,21 no p50. **O critério não foi atingido, e este
documento não afirma que foi.** O que sobrou, com o perfil de antes da quarta poda:

- **A marcha.** Custava 22,6 s dos 33,5 s do plano, e a quarta poda cortou a busca de custo pelo raio.
  O número de depois não está no perfil: a poda foi medida pelo turno, não pelo perfil, e refazer o
  perfil custa outra rodada inteira de instrumentação. O que dá para afirmar é que a marcha continua
  sendo a fase mais cara do plano, porque é a única que faz uma busca por peça que anda.
- **A grade da visão, 5,0 s.** É a mesma grade de terreno montada de novo para cada dono, e o que
  muda de um dono para o outro é só o campo de dono da casa. Guardar por conteúdo exige uma chave
  estável, e a chave óbvia é justamente o que a função calcula. A troca que resolveria isso muda o
  contrato que a IA lê, então fica para quem aceitar mexer nas provas de forma da visão.
- **As opções de cidade, 4,7 s.** São `opcoes_da_cidade` chamadas para cada cidade do dono, e elas
  dependem de tecnologia, recursos e felicidade: é a regra de produção, não uma repetição que dê para
  guardar sem inventar chave.
- **O laço do dono, cerca de 10 s.** Já foi podado onde dava sem tocar no estado.

O que ficou provado: o mesmo jogo, 3,75 vezes mais rápido no turno, com o estado igual byte a byte em
540 turnos conferidos contra a tabela da árvore antiga. O que não ficou: turno de 100 ms.
