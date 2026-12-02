# Contrato da fase 10

A fase 10 não estava na lista de fases de `14-fases-e-estimativa.md`: ela nasceu das quatro propostas
que o [relatório de balanceamento da fase 9](21-relatorio-balance.md) deixou em aberto. Três delas
foram autorizadas e entram aqui; a quarta, compensar a segunda posição do rival, não foi autorizada e
continua registrada como pendência.

O que a fase tinha de resolver, item por item, e onde cada um foi conferido:

| Item do escopo | Como foi conferido | Onde está a prova |
|---|---|---|
| Teto de unidade por cidade e por população | 20 partidas por configuração, com o teto em 0, 2 e 4 nas duas formas | `tools/balance.gd` e a matriz da seção 3 |
| Meta de ciência de 30 para 14 | mesma leva, com a meta em 0, 14 e a árvore inteira | `tools/teste_vitoria.gd`, seção 12, e `tools/balance.gd` |
| Ciência por turno multiplicada | mesma leva, com o multiplicador em 1, em 1,5 e em 2 | `tools/teste_sim.gd` e a matriz da seção 3 |
| Fim imediato por Legado sem cidade | partida sem cidade e sem colono fechando na hora, e seguindo quando a alavanca desliga | `tools/teste_vitoria.gd`, seção 13 |
| Números fixados com comentário da medição | cada campo novo de `scripts/sim/jogo.gd` tem o número medido no comentário acima dele | leitura do arquivo |
| Painel mostrando o motivo da cidade travada | prova de cena e prova de cidade conferindo o texto que chega ao painel | `tools/teste_cidade.gd`, seção 4b, e `--autotest` |
| Defeito de fundação da IA corrigido | sementes que congelavam no turno 290 passam a fundar cidade no turno 0 | `tools/teste_ia.gd` e a seção 4 |

## 1. As alavancas, e por que medir antes de fixar

`tools/balance.gd` recebeu uma alavanca para cada número do balanceamento, e cada alavanca tem três
estados: ausente deixa o padrão do jogo em paz, `0` desliga, e valor positivo sobrescreve. A diferença
importa: uma leva sem nenhuma flag mede o jogo como ele está, e uma leva com `--teto-cidade=0 --meta=0
--ciencia=1 --sem-legado` mede o jogo como ele era antes da fase. Antes, a ferramenta aplicava os
valores medidos por cima da partida e o relatório repetia os números do código, então medir o padrão
era impossível.

As flags são `--teto` (unidade por ponto de população), `--teto-cidade` (unidade por cidade), `--meta`
(tecnologias para a vitória por ciência), `--ciencia` (multiplicador do rendimento de ciência por turno),
`--legado` e `--sem-legado` (fim imediato por Legado) e as habituais `--partidas` e `--sementes`. A
ferramenta lê os padrões de `JOGO.new()` e imprime cada alavanca com `(padrao)` quando ninguém mexeu
nela, então o relatório nunca repete um número que o jogo não usa.

Os campos fixados em `scripts/sim/jogo.gd`, cada um com o comentário da medição:

| Campo | Valor fixado | O que a medição mostrou |
|---|---|---|
| `teto_por_populacao` | 0, desligado | razão máxima medida de 1,23 unidade por ponto de população, então esse teto nunca chegaria a segurar nada |
| `teto_por_cidade` | 4 | com o teto desligado o jogador termina com até 185 unidades; com 4 por cidade fica entre 12 e 20 |
| `meta_de_ciencia` | 14 | com a meta em 30 ela nunca fecha, porque a cultura fecha primeiro, com 10 a 13 tecnologias no fim |
| `multiplicador_de_ciencia` | 1,5 | em 1 não muda nada, em 2 todas as partidas viram ciência e a vitória por cultura desaparece |
| `fim_imediato_por_legado` | ligado | partida sem cidade dos dois lados arrastava até o turno 300 só para o Legado decidir |

## 2. O modelo que entrou

O teto de unidade não mata a unidade que já existe nem apaga a fila: quando a produção de uma unidade
fecha e o dono está no teto, a cidade fica com o progresso parado no custo, marca `travada` e escreve o
motivo. A fila continua igual, então o turno seguinte tenta de novo, e no instante em que uma unidade
morre a produção sai sozinha. É a mesma trava que já existia para falta de casa livre, com um motivo
diferente no painel: `Teto de unidades: 12 de 12` em vez de `Sem casa livre para a unidade`.

O multiplicador de ciência entra no fim de `rendimento()`, sobre a soma de todas as cidades do dono, e
não sobre o rendimento de cada cidade. Somar depois arredondar é o que mantém o `1,5` previsível: cinco
cidades com 2 de ciência cada dão 15, e não 15 ou 20 conforme o arredondamento de cada cidade.

O fim imediato por Legado exige duas condições ao mesmo tempo: nenhum dos dois lados tem cidade e nenhum
dos dois lados tem colono. A segunda condição não é zelo: sem ela a partida fechava no turno 2, porque
no começo ninguém tem cidade ainda e os dois lados têm colono. A regra só fecha quando não existe mais
caminho de volta.

## 3. A matriz medida

Vinte sementes por linha, sempre as mesmas, sempre com a IA já corrigida. A coluna de tempo só vale
para a linha do padrão, que rodou sozinha na máquina; as outras sete rodaram em paralelo e o relógio
delas não serve para comparação (a de 840 s é a mais lenta porque essas partidas vão até o turno 301 com
185 unidades no mapa). A saída da linha do padrão está inteira em
[balance-saida-fase-10.txt](balance-saida-fase-10.txt).

| Configuração | Fim das partidas | Placar | Turno mediano | Unidades (maior e média) | Tempo |
|---|---|---|---|---|---|
| sem alavanca (como era antes da fase) | jogador: 13 cultura, 3 dominação; rival: 3 cultura, 1 legado | jogador 16, rival 4 | 153 (109 a 301) | 185 e 78 | 840 s |
| teto por população 2 | igual à linha de cima, partida por partida | jogador 16, rival 4 | 153 | 185 e 75,6 | 805 s |
| teto por população 4 | igual à linha de cima, partida por partida | jogador 16, rival 4 | 153 | 185 e 77,6 | 824 s |
| teto por cidade 2 | jogador: 16 cultura; rival: 3 cultura, 1 legado | jogador 16, rival 4 | 154 (113 a 301) | 12 e 7,1 | 166 s |
| teto por cidade 4 | jogador: 16 cultura; rival: 3 cultura, 1 legado | jogador 16, rival 4 | 159 (117 a 301) | 20 e 13,9 | 258 s |
| meta de ciência 14 | igual à linha sem alavanca, partida por partida | jogador 16, rival 4 | 153 | 185 e 77,8 | 841 s |
| teto por cidade 4, meta 14, ciência x2, Legado | 20 ciência | jogador 20, rival 0 | 108 (95 a 194) | 20 e 13,9 | 143 s |
| **padrão fixado: cidade 4, meta 14, ciência x1,5, Legado** | 16 ciência, 4 cultura | jogador 20, rival 0 | 139 (117 a 232) | 19 e 13,9 | 169 s |

Quatro linhas da matriz dão o mesmo resultado, partida por partida: sem alavanca, com teto por
população em 2, com teto por população em 4 e com meta de ciência em 14. A razão é a mesma nos três
casos: o teto por população nunca chega a morder, porque o pico medido é de 1,23 unidade por ponto de
população, e a meta de 14 sozinha não muda nada porque a cultura de 900 chega antes, com 12 tecnologias
no fim. As linhas ficaram na tabela de propósito: são a prova de que essas duas alavancas não são o que
resolve o problema.

O teto por cidade sozinho corta as unidades (de 185 para 12 ou 20) e o tempo de máquina, mas não muda o
fim: a cultura continua fechando 16 vezes e o turno mediano até sobe, de 153 para 159 com o teto em 4. O
que muda o jogo é a combinação: com a ciência a 1,5 vez o base a corrida de ciência empata com a de
cultura, e as duas rotas ficam vivas. Com o multiplicador em 2 a ciência atropela: 20 vitórias por
ciência, nenhuma por cultura, e a partida fecha no turno 108, cedo demais para o mapa de 34 por 24 ser
explorado.

## 4. O defeito que a medição achou

Duas sementes da leva, 20261264 e 20261278, terminavam no turno 290 com zero cidade e zero colono: os
dois lados ficavam parados, com as unidades sem sair do lugar, até o limite de turnos. O diagnóstico foi
feito com um script descartável que imprimia o plano da IA turno a turno, e a causa não era o
balanceamento:

1. `iniciar()` coloca o colono e o guerreiro de cada lado em casas vizinhas, para a unidade não começar
   sozinha no mapa.
2. `IA.planejar` montava a lista de casas de fundação com `_unidade_vizinha` procurando unidade em casa
   vizinha, mas a visão que a partida monta para a IA já vem filtrada pelo dono, então a função só
   enxergava as unidades do próprio lado.
3. Com isso a fundação era recusada por causa do guerreiro amigo, e o passo seguinte, que é caminhar até
   a melhor casa, também não saía, porque o colono já estava na melhor casa. Os dois lados congelavam.

A correção foi fazer a função olhar a lista inteira de unidades da visão e ignorar só as do mesmo dono,
devolvendo verdadeiro apenas para unidade estrangeira na casa vizinha. Depois dela, as duas sementes
abrem com `plano ["fundar"]` no turno 0 e terminam com cidade dos dois lados. `tools/teste_ia.gd` ganhou
duas provas para os dois lados do caso: guerreiro amigo na casa vizinha não impede a fundação, guerreiro
inimigo impede.

O defeito é anterior à fase 10 e não foi introduzido por ela. A leva da fase 9 não o mostrou porque o
limite de turnos fechava essas partidas por Legado e o placar saía preenchido, sem ninguém olhar por que
elas não terminavam antes.

## 5. Provas

- `tools/teste_vitoria.gd` passou de 179 para 202 provas: a meta vem do retrato da partida, a árvore
  inteira ainda vence, a meta menos uma não vence, id repetido não conta duas vezes, o motivo cita a meta
  cumprida, e a partida sem cidade e sem colono fecha na hora com e sem a alavanca.
- `tools/teste_cidade.gd` passou de 178 para 197 provas: o teto por cidade trava a cidade com o motivo
  escrito, o progresso para no custo, o aviso entra nos eventos, a unidade nasce no turno seguinte quando
  o teto desliga, e a soma do teto por população é a conta declarada.
- `tools/teste_ia.gd` passou de 103 para 105 provas, com as duas provas de fundação com guerra ao lado.
- `tools/teste_sim.gd` passou de 220 para 221 provas: o rendimento base sem cidade continua sendo o
  rendimento base, e o multiplicador do jogo entra por cima dele.

O autoteste de cena quebrou de primeira, e por um motivo que vale registrar. Dez provas caíram porque o
bloco do painel da cidade pegava `jogo.cidades[0]` e, com a IA corrigida, a cidade do rival passou a nascer
antes da do jogador. O painel abria a cidade do rival, a produção era recusada com `cidade invalida`, o
tutorial travava no passo de escolher produção e as oito provas do cartão de vitória caíam em cascata. A
cena ganhou `_cidade_do_jogador()`, que procura a cidade pelo dono em vez do índice, e as 184 provas
voltaram a passar. A suíte confiava num acidente: enquanto o rival congelava, a lista de cidades tinha uma
cidade só.

Total de script depois da fase: 2238 provas nas catorze suítes headless mais 25 do validador da
proposta, 2263, todas verdes, e 184 provas de cena no `--autotest`. O detalhe está em `07-testes.md`.

## 6. Desvios

**A vitória por dominação desapareceu.** Com o teto por cidade o jogador deixa de cercar a cidade do
rival com trinta unidades, e nenhuma das 20 partidas termina por dominação. É consequência direta da
decisão, não um defeito: a dominação continua sendo uma condição de vitória válida e o Legado continua
somando cidade e unidade do rival. Fica registrado como custo aceito, com a alternativa anotada de subir
o teto por cidade para 6 se a dominação precisar voltar a acontecer sozinha.

**O jogador vence as 20 partidas, e isso é artefato da ferramenta.** `tools/balance.gd` dirige só o
jogador 0: o rival é jogado dentro de `avancar_turno()`. Então o mesmo cérebro joga dos dois lados com o
jogador 0 sempre um passo à frente, e a corrida de ciência fecha com uma tecnologia de diferença, em dois
ou três turnos. Em várias partidas o rival termina com mais cultura que o jogador (787 contra 650,
652 contra 657) e perde do mesmo jeito, porque o desempate é a ordem e não o placar. A leitura honesta é
que o placar mede a ordem da ferramenta, não a força de cada lado; o lado humano, na mão de uma pessoa,
é o mais lento dos dois.

**O multiplicador de ciência virou número de vírgula.** Em 1,5 o campo precisou deixar de ser inteiro, e
`tools/balance.gd` passou a tratar a alavanca como sentinela `-1,0` para distinguir "não mexa" de "sem
multiplicador". Sem isso `--ciencia=1` era lido como valor positivo e virava `1` por cima de um padrão
que já era 1.

## 7. O que ficou de fora, de propósito

- **Compensar a segunda posição do rival.** Era a quarta proposta do relatório da fase 9 e não foi
  autorizada nesta fase. Sem ela o placar de 20 a 0 continua sem dizer nada sobre dificuldade.
- **Textura de terreno.** Não foi escolhida na pergunta de escopo da fase.
- **Teste de usabilidade com uma pessoa de fora.** O autor adiou explicitamente. Até ele acontecer, o
  balanceamento mede se a partida fecha e por qual caminho, não se ela é gostosa de jogar.
- **Custo de manutenção de unidade em ouro.** O teto resolveu a espiral, então a manutenção não entrou;
  ela é a próxima alavanca natural se o teto fixo incomodar.
