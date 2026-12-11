# Nota 69: oitavo corte tentado e recusado, e o fecho da T1

Oitavo corte do turno da IA. Diferente dos sete anteriores, este não entrou: ele foi medido,
reprovado na assinatura de estado, consertado, medido de novo e descartado por não pagar nada. A
nota guarda o caminho inteiro porque o erro que apareceu aqui é o tipo de erro que passa por
teste de equivalência e só cai quando alguém compara o estado turno a turno.

## O que foi tentado

A marca `v_prod` do perfil é a lista de produção que a visão do rival monta para cada cidade dele,
e ela custava `16,3 ms` por turno no turno 100. A ideia era guardar a resposta de
`opcoes_da_cidade` por cidade e descartá-la quando o que ela depende mudasse: tecnologia concluída,
obra erguida, cidade fundada, cidade tomada, partida iniciada e retrato carregado.

## O erro que a assinatura pegou

A primeira versão usava **uma versão global** para todas as cidades. O primeiro pedido depois de
um avanço de versão recalculava a cidade pedida e carimbava a versão nova como válida para todas,
então as outras cidades devolviam lista velha. O tempo ficou ótimo e o jogo ficou errado:

| rodada de 200 turnos | p50 | p95 | máximo | total | assinaturas de estado |
|---|---|---|---|---|---|
| árvore sem o corte | 142,01 | 214,11 | 233,56 | 26.338 | iguais à base |
| memória com versão global | 108,03 | 149,38 | 174,67 | 20.196 | **divergem no turno 100** |
| memória com versão por cidade | 141,10 | 215,50 | 303,21 | 26.751 | iguais à base |

A base é `10=f036bada9d3735c3`, `20=4526d58a26a6cd57`, `100=439c12054d309c9b` e
`200=3bf087c83ffe2049`. A rodada com versão global deu `100=d1d99e147edff9b8` e
`200=b8e2b9bb88c2d8ef`. Os `24 ms` de ganho eram o trabalho que o jogo deixou de fazer.

Vale registrar o detalhe que importa para as próximas ondas: `tools/teste_ia.gd` passou verde nas
duas versões, com as 540 assinaturas e as 193 provas. O que pegou o defeito foi o medidor de 200
turnos, que compara 20 assinaturas de estado a cada 10 turnos. A tabela do teste_ia olha 60 turnos
por partida, em três sementes e três tamanhos, e mesmo assim não viu: o defeito só aparece quando a
partida dura o bastante para uma cidade ficar com lista velha.

## Por que o corte não paga

Com a versão por cidade, o estado volta a ser idêntico e o ganho desaparece: `141,10` contra
`142,01` na mediana, dentro do ruído. O motivo é estrutural, não é falta de ajuste:

- dentro de um turno, cada pedido é de uma cidade diferente, então não há repetição para aproveitar;
- de um turno para o outro, o dono conclui obra ou tecnologia quase todo turno, e isso avança a
  versão dele antes do próximo pedido;
- a memória só viveria se o dono parasse de progredir, que é o contrário do que o jogo faz.

Foi por isso que a versão errada parecia tão mais rápida: ela vivia de resposta velha.

## A reversão

`scripts/sim/jogo.gd` voltou para `aee7cb8` e a árvore ficou limpa. A bateria de portões rodou
verde nessa árvore: 34 suítes com 13.700 provas, autoteste com 748 provas, portões 4b, 4c, 4d, 4e e
5, `RESULTADO: ok`. Os dois scripts do corte ficam em `build/patch_catalogo.py` e
`build/patch_catalogo2.py` como registro do que foi tentado.

## A T1 fechada com número

Comparação de 200 turnos no 44x30 com seis povos, mesma semente, mesma máquina, medidas no mesmo
trecho do dia:

| | p50 | p95 | máximo | total |
|---|---|---|---|---|
| linha de base, antes das seis podas | 1.653,52 | 5.502,51 | 6.744,65 | 405.626 |
| agora | 142,01 | 214,11 | 233,56 | 26.338 |
| queda | 11,6x | 25,7x | 28,9x | 15,4x |

O critério do escopo era p95 abaixo de `100 ms`, com a ressalva escrita de que, se a linha de base
mostrasse que o número não era realista, o alvo absoluto seria fixado depois da medição e a queda
mínima seria de 5 vezes. A linha de base deu p95 de `5.502,51 ms`, então 100 ms seria uma queda de
55 vezes, e a queda mínima de 5 vezes está batida em 25,7 vezes com o máximo em `233,56 ms`,
abaixo do teto de 250 ms.

O que sobrou de gordo, medido no turno 100 do perfil de 120 turnos:

| marca | ms por turno | o que é |
|---|---|---|
| `ia_plano` | 43,5 | `_marchas` refaz a busca de passos por peça militar |
| `v_prod` | 16,3 | 44 opções por cidade, com tecnologia e obra do dono relidas por item |
| `ia_exec` | 10,6 | execução dos comandos escolhidos |
| `v_grade` | 3,8 | grade da visão, já em memória por versão |
| `v_cid`, `v_unid`, `v_prec`, `v_tec` | 2,4 somados | o resto da visão |

O `ia_plano` é o item 4 da ordem de trabalho do escopo do Opus: uma BFS a partir de todas as
cidades de uma vez, limitada à distância entre cidades, no lugar de uma busca por peça. É a única
peça que ainda pode mover o p95 de forma grande, e é também a que mexe em decisão da IA, então ela
precisa da tabela de 540 turnos e das 20 assinaturas de estado no mesmo dia. A conta honesta: mesmo
zerando `ia_plano` e `v_prod`, o p95 desta máquina fica perto de `150 ms`, porque o resto do turno
é a simulação em si. Quem decide se vale abrir essa frente é o dono.

## O que fica provado

- 540 assinaturas de turno idênticas à base, 193 provas da IA, 34 suítes com 13.700 provas e
  autoteste com 748, tudo na árvore que está na main.
- 20 assinaturas de estado idênticas à base nos 200 turnos, medidas três vezes hoje.
- A queda de 25,7 vezes no p95 e de 28,9 vezes no máximo, contra a linha de base registrada.
- O que não fica: p95 de 100 ms, e a memória das opções de produção como corte, que é o que esta
  nota descarta com medida.
