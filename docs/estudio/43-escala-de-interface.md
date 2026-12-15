# Escala da interface e enquadramento do mundo

Rodada 20. Sintoma relatado pelo autor: na janela de 2410x1439 a interface cabe, mas em tela
cheia (3166x1323) "a interface fica pela metade": os painéis colados nas bordas, o meio da tela
vazio e a tipografia ainda com 12 a 13 px. A rodada 21, no fim do documento, fechou o primeiro item
de "O que continua torto": a barra do topo e as cortinas agora medem a tela lógica. A rodada 22
aplicou o fator de enquadramento à interface e a rodada 23 pôs piso de tamanho de janela; as duas
estão no fim do documento.

Causa medida: `project.godot` declarava a viewport base de 1600x900 e **nenhum modo de stretch**.
Sem stretch, o Godot desenha o 2D em pixels absolutos: a barra do topo media 56 px em qualquer
tela (6,22% da altura em 900 px, 4,23% em 1323 px, 2,59% em 2160 px) e o texto de 12 px ficava com
12 px numa tela de 3166 px de largura.

## O que mudou

| peça | arquivo:linha | o que faz |
|---|---|---|
| modo e aspecto do stretch, com a base 1600x900 | `project.godot:30-35` | a base em `viewport_width` e `viewport_height` (30 a 33) e as duas chaves de stretch (34 e 35): `window/stretch/mode="canvas_items"` e `window/stretch/aspect="expand"`; a interface passa a ser desenhada em unidades de 1600x900 e o motor multiplica tudo pelo fator da janela |
| fonte gerada no tamanho real | `project.godot:39-41` | `gui/fonts/dynamic_fonts/use_oversampling=true`, para o texto não sair borrado quando o fator é quebrado (1,4705 em 3166x1323) |
| nó de escala para o modo headless | `project.godot:15-20` e `scripts/ui/escala.gd` (novo) | em headless não há janela e o quadro lógico sairia quadrado (1600x1600); o nó fixa a janela em 1600x900 só nesse caso, para as provas medirem o mesmo quadro do jogador |
| compensação do enquadramento | `scripts/camera_rig.gd:5-21` | constantes do enquadramento, incluindo `EXPOENTE_DO_ENQUADRAMENTO := 0.44`, com o porquê medido |
| `_atualizar_enquadramento()` | `scripts/camera_rig.gd:67-75` | lê o tamanho lógico do viewport no `_process` e reescreve o fov só quando ele muda de verdade; a última linha (75) avisa a interface, que é a rodada 22 |
| `fov_para_aspecto()` e `fator_de_enquadramento()` | `scripts/camera_rig.gd:97-100` e `104-105` | a regra do fov (97 a 100) e a leitura de quanto o mundo está comprimido, 1,14 em 3166x1323 (104 e 105) |
| `--res=LxA` | `scripts/main.gd:276` | abre a janela na resolução pedida, para a captura e a medição; formato inválido é ignorado em vez de derrubar a cena |
| `--medir-escala` | `scripts/main.gd:279` | monta a partida e não abre o menu inicial, para a captura sair limpa |
| `aplicar_fator()` (rodada 22) | `scripts/ui/escala.gd:59-83` | recebe o fator do mundo, compõe com a razão entre a escala do 3D e a do 2D (linha 72), aplica o teto do cartão (76) e escreve no motor (`98-104`) |
| aviso do rig para a Escala (rodada 22) | `scripts/camera_rig.gd:83-90` | `_aplicar_fator_de_interface()`: lê o nó `Escala` uma vez e chama `aplicar_fator(fator_de_enquadramento())` (90) |
| teto do cartão mais alto (rodada 22) | `scripts/ui/escala.gd:26-31` | `ALTURA_NECESSARIA := 840.0`, com o porquê medido no comentário |
| piso de janela (rodada 23) | `scripts/ui/escala.gd:49-50` e `68-77` | `min_size = Vector2i(1280, 720)`, em código porque o projeto não tem `min_width` nem `min_height`; o porquê medido está no comentário e na rodada 23 |
| ferramenta de medição | `tools/medir_escala.gd` (novo) | mede as oito linhas de resolução do CSV, salva as capturas, confere a tela cheia e a volta, e imprime o CSV |

Na rodada 20 nada em `scripts/hud.gd` e `scripts/ui/tokens.gd` foi tocado: a interface foi escalada
pelo motor, não por código de tela. A rodada 21 mexeu no `hud.gd`, e o registro dela está no fim
deste documento.

## Por que `canvas_items` e não `viewport`

Os dois modos existem para a mesma pergunta: em que resolução o 2D é desenhado.

| modo | o que o motor faz | efeito aqui |
|---|---|---|
| `canvas_items` | desenha o 2D **na resolução real da janela**, só aplicando o fator de escala nas coordenadas | texto e bordas saem na resolução nativa da tela; o 3D não é afetado |
| `viewport` | renderiza o quadro inteiro em 1600x900 e **amplia como bitmap** até a tela | a interface inteira e o 3D sairiam borrados em 3166x1323, que é exatamente o defeito que se queria evitar |

A documentação do projeto (ProjectSettings, chave `display/window/stretch/mode`) diz, no valor
`canvas_items`: "everything is rendered directly at the target resolution. 3D is unaffected by the
stretch"; no valor `viewport`: "the root Viewport is set to be the same size as the base size, then
it will be scaled". É a diferença entre desenhar grande e ampliar pequeno. A base 1600x900 continua
sendo o sistema de coordenadas do HUD, então em 1600x900 o fator é exatamente 1 e nenhuma
coordenada existente muda (as provas de perto que afirmam coordenada absoluta continuam válidas).

## Por que `expand` e não `keep`

| aspecto | comportamento | por que não |
|---|---|---|
| `keep` (padrão antigo) | mantém 16:9 e põe tarja preta nas sobras | desperdiça tela justamente no caso do autor (2,393) |
| `keep_width` | mantém 1600 de largura lógica e cresce em altura | a tela larga continuaria com 1600 de largura lógica, e o mundo mostraria mais chão |
| `keep_height` | mantém 900 de altura lógica e cresce em largura | seria 2153x900 em 3166x1323: mesmo efeito prático de `expand` aqui, mas diferente em tela mais alta que 16:9 |
| `expand` | não mantém nem largura nem altura: a tela mais larga ganha largura lógica, a mais alta ganha altura lógica | escolhido: sem tarja e sem sobra morta |

Consequência medida com `expand`, com a base 1600x900:

| janela | aspecto | tamanho lógico |
|---|---|---|
| 1600x900 | 1,778 | 1600x900 |
| 3166x1323 | 2,393 | 2153x900 (largura cresce) |
| 3440x1440 em tela cheia | 2,389 | 2150x900 (largura cresce) |
| 2410x1439 (janela do autor) | 1,675 | 1600x955 (altura cresce) |

É por isso que a barra do topo mede 5,86% da altura em 2410x1439 e 6,22% nas telas 16:9: ali a
altura lógica é 955, não 900. A barra continua com 56 unidades lógicas, que é a altura que o HUD
declara.

## O quadro lógico em headless não é 16:9

`expand` faz o tamanho lógico depender do formato da janela. Em headless não existe janela: o
servidor de vídeo de mentira fica com um quadrado de 100x100, e a conta do `expand` num quadrado dá
**1600x1600** em vez de 1600x900. Isso quebrou uma suíte de verdade: `teste_acessibilidade` exige
que todo painel caiba em 1600x900 (`tools/teste_acessibilidade.gd:20` fixa `TELA`), e o painel de
tela cheia que acompanha o tamanho do quadro foi medido com 1600x1600 e acusado de "sair da tela"
(2 falhas, `@Panel@89`). Em janela de verdade o mesmo painel mede 1600x900 e o jogo está correto:
as capturas provam.

A correção ficou no caminho do motor, não na tela: `scripts/ui/escala.gd` é um nó de autoload que,
**só quando `DisplayServer.get_name()` é `"headless"`**, fixa a janela em 1600x900, de modo que
`get_visible_rect()` volte a ser o quadro 16:9 que todas as provas assumem. Em janela de verdade o
`_ready()` sai na primeira linha e nada muda. Prova: a suíte de acessibilidade voltou a
**409 provas, 0 falhas**, e a captura 1600x900 continua com a barra de 56 px e a borda direita em
x=1599, ou seja, fator 1.

## O enquadramento do mundo

Com `canvas_items` o 3D é desenhado na resolução real da tela e o fov é vertical. Numa janela mais
larga que 16:9, o mesmo fov vertical mostra mais chão na horizontal: a contagem de casas visíveis
sobe. Medido em 3166x1323 com o fov da base (38 graus): **362 casas** contra **275** em 1600x900,
mais 31,6%.

O invariante que a medição revelou: `hex_px * tan(fov/2) / altura_da_janela` é constante
(**0,03608** em todas as seis resoluções). Ou seja, o tamanho do hexe na tela depende só da altura
física da janela e do fov, e nada mais; é isso que permite compensar o fov em vez de mexer na
câmera.

A regra que a documentação sugere de imediato (multiplicar o fov por `altura_lógica / 900`) não
serve aqui: com `canvas_items` a altura física já é a da tela, então essa regra não mudaria nada.
A regra geométrica pura (manter a área de chão visível, `tan(fov/2)` proporcional a
`base/aspecto`, expoente 0,5) também não fecha, porque a contagem de casas não é proporcional à
área projetada: a grade perde fileiras no horizonte antes do que o modelo plano prevê.

Ficou então `tan(fov/2) ∝ (aspecto_base / aspecto)^0,44`, com o expoente escolhido por varredura
medida em 3166x1323 (`tools/medir_escala.gd --calibrar`, contagem da base 275):

| fov (graus) | casas visíveis | desvio da base |
|---|---|---|
| 33,0 | 250 | -9,1% |
| 33,2 | 254 | -7,6% |
| 33,4 | 254 | -7,6% |
| 33,6 | 282 | +2,5% |
| 33,8 | 282 | +2,5% |
| 34,0 | 300 | +9,1% |
| 34,5 | 302 | +9,8% |
| 35,0 | 306 | +11,3% |
| 36,0 | 318 | +15,6% |
| 37,0 | 353 | +28,4% |
| 38,0 | 362 | +31,6% |

Com 0,5 (área exata) o fov cairia para 33,07 e a contagem para 250, fora da tolerância de 8%. Com
0,44 o fov fica em 33,6 e a contagem em 282, dentro.

## Tabela medida

Saída de `tools/medir_escala.gd --medir-escala` (log completo em `build/escala-medicao.log`). Cada
linha foi medida com a janela realmente naquele tamanho, com 12 quadros de espera depois da troca.
`escala` é o fator do motor (altura da janela dividida pela altura lógica); `escala na imagem` é o
mesmo fator medido **fora do motor**, pela largura do botão de turno na captura dividida pela
largura dele na base (219 px), o que prova que o fator que o motor aplica é o que a geometria do
HUD prevê.

| janela | aspecto | lógico | escala | barra lógica | barra na tela | barra % da altura | hexe px | casas visíveis | desvio da base | fov | escala na imagem | vaivém | vizinhas | pior desvio (lógicas) | captura |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1280x720 | 1,778 | 1600x900 | 0,8000 | 56 | 44,8 px | 6,22% | 75,5 | 275 | 0,0% | 38,00 | 0,795 | 40/40 | 0 | 0,00 | `build/escala-1280x720.png` |
| 1600x900 | 1,778 | 1600x900 | 1,0000 | 56 | 56,0 px | 6,22% | 94,3 | 275 | 0,0% | 38,00 | 1,000 | 40/40 | 0 | 0,00 | `build/escala-1600x900.png` |
| 1920x1080 | 1,778 | 1600x900 | 1,2000 | 56 | 67,2 px | 6,22% | 113,2 | 275 | 0,0% | 38,00 | 1,192 | 40/40 | 0 | 0,00 | `build/escala-1920x1080.png` |
| 2560x1440 | 1,778 | 1600x900 | 1,6000 | 56 | 89,6 px | 6,22% | 150,9 | 275 | 0,0% | 38,00 | 1,598 | 40/40 | 0 | 0,00 | `build/escala-2560x1440.png` |
| 3166x1323 | 2,393 | 2153x900 | 1,4700 | 56 | 82,3 px | 6,22% | 158,0 | 282 | +2,5% | 33,63 | 1,452 | 35/40 | 5 | 81,07 | `build/escala-3166x1323.png` |
| 3840x2160 | 1,778 | 1600x900 | 2,4000 | 56 | 134,4 px | 6,22% | 226,4 | 275 | 0,0% | 38,00 | 2,397 | 40/40 | 0 | 0,00 | `build/escala-3840x2160.png` |
| 2410x1439 (janela do autor) | 1,675 | 1600x955 | 1,5068 | 56 | 84,4 px | 5,86% | 146,9 | 265 | -3,6% | 38,93 | 1,498 | 40/40 | 0 | 0,00 | `build/escala-2410x1439-janela-do-dono.png` |
| 3440x1440 em tela cheia | 2,389 | 2150x900 | 1,6000 | 56 | 89,6 px | 6,22% | 171,9 | 282 | +2,5% | 33,65 | 1,589 | - | - | - | `build/escala-3440x1440-tela-cheia.png` |
| 1600x900 depois de voltar da tela cheia | 1,778 | 1600x900 | 1,0000 | 56 | 56,0 px | 6,22% | 94,3 | 275 | 0,0% | 38,00 | 1,000 | - | - | - | `build/escala-1600x900-volta.png` |

As três últimas colunas saem do mesmo CSV (`vaivem`, `vaivem_vizinhos` e `vaivem_px`) e são o teste
de clique descrito em "Provas": 40 casas projetadas na tela, o raio de cada ponto convertido em casa
e comparado com a que foi projetada. `vizinhos` são os cliques que caíram na casa ao lado e `pior
desvio` é a maior distância entre o centro da casa pedida e o da casa devolvida, em unidades lógicas.
As duas últimas linhas não têm vaivém porque a ferramenta imprime a tela cheia e a volta em linha
própria, só com barra, hexe, casas e fov.

A tabela foi medida de novo no fim do trabalho, com os arquivos já fechados (log em
`build/escala-medicao-final.log`) e deu os mesmos números linha por linha. A única linha diferente
é a da tela cheia: nesta rodada o monitor principal da máquina era 2560x1440 e não 3440x1440, então
a captura saiu em `build/escala-2560x1440-tela-cheia.png` com 16:9 de verdade (barra 89,6 px, hexe
150,9 px, 275 casas, fov 38,00, desvio 0,0%), e a volta para a base devolveu 56,0 px de barra,
94,3 px de hexe e 275 casas.

O que a tabela prova:

- a barra do topo é a mesma fração da tela em toda resolução: 6,22% (e 5,86% em 2410x1439, onde a
  altura lógica é 955), contra 4,23% em 3166x1323 e 2,59% em 3840x2160 antes da mudança;
- o texto de 12 e 13 unidades lógicas passa a medir 17,4 e 18,9 px em 3166x1323 (12 e 13 vezes o
  fator medido de 1,452 na imagem), em vez de 12 e 13 px;
- a contagem de casas fica dentro de ±8% da base (alvo de 253 a 297) em todas as resoluções: 275
  em todas as telas 16:9, 282 em 3166x1323 e na tela cheia, 265 em 2410x1439;
- a volta da tela cheia devolve exatamente os números da base: 56,0 px de barra, 94,3 px de hexe,
  275 casas e fov de 38,00 graus.

## A barra, o cartão e o mundo medidos no pixel

Os números acima vêm da ferramenta, que lê a cena pelas funções do próprio jogo. Para não
depender só disso, as capturas foram medidas pixel a pixel (amostragem com `System.Drawing`).

A barra do topo, contada na captura: o preenchimento chapado termina numa coluna, a borda ocupa a
seguinte e o mundo aparece na outra.

| janela | última coluna da barra | borda | primeira coluna do mundo | largura da barra | % da largura | altura da barra | % da altura |
|---|---|---|---|---|---|---|---|
| 1600x900 | 1598 | 1599 | não há | 1600 px | 100% | 56 px | 6,22% |
| 2410x1439 | 2407 | 2408 e 2409 | não há | 2410 px | 100% | 84 px | 5,84% |
| 3166x1323 | 2347 | 2348 a 2351 | 2352 | 2352 px | 74,3% | 82 px | 6,20% |
| 3440x1440 em tela cheia | 2557 | 2558 e 2559 | 2560 | 2560 px | 74,4% | 90 px | 6,25% |

A altura da barra medida é 56 x `escala` em todas (56, 84, 82 e 90 px), com 1 px de diferença de
arredondamento, e é a mesma fração da tela. A largura não: 1600 unidades lógicas viram 1,778 vez a
altura da janela em pixels, então a barra só ocupa a tela inteira quando o aspecto é 1,778 ou menor.
Em 3166x1323 sobram 814 px (25,7% da largura) descobertos à direita; em 3440x1440, 881 px (25,6%).

O cartão do tutorial, medido na captura em unidades lógicas contadas do topo do cartão:

| faixa de texto | 1600x900 | 3166x1323 |
|---|---|---|
| título "TUTORIAL 1 de 5" | 13,0 a 22,0 | 13,6 a 22,4 |
| primeira linha do texto | 34,0 a 46,0 | 33,3 a 46,9 |
| segunda linha do texto | 55,0 a 64,0 | 54,4 a 64,6 |
| rodapé "F1 esconde esta dica" | 109,0 a 118,0 | 109,5 a 118,4 |

Entre o fim do texto (64,0) e o rodapé (109,0) ficam **45 unidades lógicas de vazio dentro de um
cartão de 132**. As quatro faixas caem nos mesmos lugares lógicos nas duas capturas: é o mesmo
desenho multiplicado por 1,47, não um efeito do stretch. A causa era o cartão de tamanho fixo de
360x132, com a caixa de texto de 62 unidades dimensionada para o resumo da vitória, que é mais longo
que o passo do tutorial, e o rodapé pregado no fim. A rodada 21 trocou a altura fixa por altura
medida (ver "Rodada 21" adiante): hoje `PROG_LARGURA` é 360 (`scripts/hud.gd:161`) e `PROG_ALTURA`
é 104 (`scripts/hud.gd:164`), e `_ajustar_cartao_progresso()` (`scripts/hud.gd:910-922`) só cresce
o cartão quando o texto pede, então o vazio de 45 unidades medido acima não existe mais.

Os outros cartões de tamanho fixo seguem a mesma construção: `LARGURA_CIDADE` (`scripts/hud.gd:131`)
e `LARGURA_CASA` (`scripts/hud.gd:141`) alimentam o mesmo `_painel(cor, x, y, w, h, raio, borda)`
(`scripts/hud.gd:3818`), com largura e altura em unidades lógicas. Então o risco de vazio interno é
o mesmo neles, mas eu não os medi: as capturas de escala abrem a partida, sem cartão de unidade nem
de pesquisa na tela, e não troco medição por estimativa. O conserto do cartão do tutorial saiu com
três números em unidades lógicas: a altura do cartão (`PROG_ALTURA`, `scripts/hud.gd:164`, 104), a
caixa de texto (`scripts/hud.gd:897`, `PROG_ALTURA - 60`) e a posição do rodapé
(`scripts/hud.gd:902`, `PROG_ALTURA - 26`).

O chão revelado (a mancha de terreno colorido, medida por saturação de cor, sem os painéis):

| janela | largura da mancha | % da largura | altura da mancha | % da altura |
|---|---|---|---|---|
| 1600x900 | 564 px = 564 lógicas | 35,2% | 350 px = 350 lógicas | 38,9% |
| 3166x1323 | 952 px = 648 lógicas | 30,1% | 590 px = 401 lógicas | 44,6% |

Em unidades lógicas a mancha cresce 14,9% na largura e 14,6% na altura, que é o fator 1,14 da
compensação: o mundo fica maior, como projetado. Como a largura lógica da tela cresce 34,6% (1600
para 2154), a mancha cai de 35,2% para 30,1% da largura; sem compensação ela ficaria em 26,2% e com
362 casas visíveis.

## Provas

Medição completa (janela de verdade, não roda em `--headless`):

```
& $godot --path . --script res://tools/medir_escala.gd --medir-escala
...
falhas: 0
RESULTADO: ok
```

A ferramenta também confere o vaivém do clique: projeta 40 casas na tela, converte cada ponto em
raio pela mesma função que o jogo usa no clique e compara a casa devolvida. Em todas as resoluções
deu 40 de 40 exatos, menos em 3166x1323, onde deu 35 exatos e 5 **vizinhas** (o tampo mais alto de
uma casa na frente tapa o centro da de trás) e **nenhuma** casa errada de verdade. O desvio dessas
cinco é medido em unidades lógicas, as mesmas de `unproject_position`, e não muda com o fator: era
de 81,07 lógicas em 2153x900 e é de 75,67 lógicas em 2009,5x840, que é exatamente 81,07 / 1,0714.
O passo do hexe é de 100,3 lógicas em 3166x1323 (158,0 px físicos), então o pior desvio é 0,754 do
passo nos dois casos: o fator multiplica o ponteiro e o quadro pelo mesmo número, e a relação entre
eles fica intacta. É a prova de que o espaço do ponteiro e o espaço do quadro continuam alinhados
com o stretch ligado.

Verificações de que nada existente quebrou:

| prova | comando | resultado |
|---|---|---|
| sintaxe | `--headless --check-only --script` em `main.gd`, `camera_rig.gd`, `scripts/ui/escala.gd` e `tools/medir_escala.gd` | código de saída 0 nos quatro |
| captura na base | `--path . --res=1600x900 --shot=build/prova-escala-1600x900.png` | `captura: build/prova-escala-1600x900.png erro=0`, PNG de 1600x900 |
| captura na base com o nó de escala | `--path . --shot=build/escala-pos-autoload-1600x900.png` | `captura: build/escala-pos-autoload-1600x900.png erro=0`, PNG de 1600x900, barra de 56 px e borda direita em x=1599, ou seja, fator 1 |
| autoteste de cena | `--path . --autotest` | `log provas_ok=548 falhas=0` e `AUTOTEST OK` |
| suítes de teste | `cmd /c rodar_testes.cmd` | 18 suítes, 3653 provas, `suites com falha: 0`, código de saída 0 |
| suíte de acessibilidade sozinha | `--headless --script res://tools/teste_acessibilidade.gd --quit` | `provas: 409 \| falhas: 0` |
| validador de dados | `--headless --path . --script res://tools/validar.gd --quit` | `RESULTADO: ok, 0 aviso(s)` |

O autoteste foi rodado quatro vezes no total. Numa delas, logo depois da bateria de suítes, uma
prova falhou: "comecar o arrasto apaga a linha da rota" (`scripts/main.gd:6759`), que depende da
ordem entre o sinal de quadro e o `_process`. As três rodadas seguintes, duas com o nó de escala e
uma com ele comentado, deram `provas_ok=548 falhas=0`: a falha é de tempo de quadro, não da escala,
e não se reproduziu.

A base 1600x900 saiu igual antes e depois, comparada no pixel. Primeiro o piso de ruído: duas
capturas seguidas com a mesma configuração diferem em 3047 px de 1.440.000 (0,21%), no máximo 2 de
255 por canal, todas dentro dos hexes de água. A captura não é determinística ao bit por causa da
água, então a comparação tem que ser tolerante.

Depois a prova de verdade: uma cópia do projeto foi para `%TEMP%\civproto-head` com tudo que existe
hoje, menos `project.godot` e `scripts/camera_rig.gd`, que voltaram para o HEAD com
`git show HEAD:arquivo`. A captura 1600x900 dessa cópia difere da atual em 7536 px (0,52%), no
máximo 18 de 255 por canal, **todas dentro da mesma água** (caixa de x 999 a 1134, y 409 a 561).
Nenhum pixel da barra, dos painéis, do texto ou dos botões difere: em 1600x900 o desenho é o mesmo,
mudam só as duas linhas de configuração de stretch e o fov que continua em 38,00 graus.

## Rodada 21: a barra e as cortinas passaram a medir a tela

O antigo item 1 de "O que continua torto" foi fechado. O HUD deixou de desenhar a barra e as bordas
com a constante da base e passou a ler a tela lógica do viewport, com âncora nas bordas:

| peça | antes | agora |
|---|---|---|
| barra do topo | `LARGURA`, 1600 | `largura_da_tela()`, ancorada à direita com folga 0 |
| resumo do rival | x fixo em 1290 | ancorado à direita da barra, margem 16 |
| limite da dica | `LARGURA - ESPACO_4` | `largura_da_tela() - ESPACO_4` |
| pilha de avisos | x fixo em 1040 | ancorada à direita, margem 16 |
| painel da cidade | `CIDADE_X` | ancorado à direita, margem 16 |
| cartão da unidade (com a prévia dentro desde 15/12/2026) | `UNIDADE_Y` e 734 | ancorados embaixo, margem 16 |
| cartões de fim, menu e partida nova | x e y fixos | centrados nos dois eixos |
| cartões de tecnologia e diplomacia | x fixo | centrados na largura |
| as quatro cortinas | `LARGURA, ALTURA` | `largura_da_tela(), altura_da_tela()` mais `PRESET_FULL_RECT` |

`largura_da_tela()` e `altura_da_tela()` leem `get_viewport().get_visible_rect().size` e caem para
1600x900 quando não há viewport, que é o caso do HUD montado fora da árvore nas provas que só
medem. As âncoras ficam em quatro funções escritas uma vez: `_ancorar_a_direita`,
`_ancorar_a_esquerda_e_embaixo`, `_ancorar_ao_centro_horizontal` e `_ancorar_ao_centro`.

**O invariante: em 1600x900 nada se move.** A prova é a captura do `hud.gd` anterior contra a do
atual, na mesma máquina e na mesma semente, com os arquivos guardados em `build/`:

| região | pixels diferentes | delta máximo |
|---|---|---|
| barra do topo inteira (0,0 a 1600,57) | 0 | 0 |
| rodapé esquerdo, cartão da unidade e prévia (0,640 a 1000,900) | 0 | 0 |
| fora do cartão do tutorial (400,0 a 1600,900) | 4573 | 3 |
| cartão do tutorial (0,440 a 400,640) | 11108 | 154 |

Os 4573 px de delta 3 são a água: duas capturas do mesmo binário diferem em 4254 px, delta 3, na
mesma caixa (x 999 a 1133, y 410 a 557), então ali não há mudança nenhuma. A diferença de verdade é
só o cartão do tutorial, e ela é intencional.

**O cartão do tutorial caiu de 132 para 104.** Medido com a fonte do tema na largura de texto de
328 px: cada passo do tutorial ocupa duas linhas de 13, 36,0 no total (o maior texto tem 90
caracteres) e o texto final também 36,0. O cartão pede 30 de título e folga, 36 de texto, 4 de
respiro e 26 de rodapé com folga: 96, então 104 sobram 8. A lista da vitória tem três linhas fixas,
54,0, e pediria 114: por isso o cartão passou a crescer por medida, em `_ajustar_cartao_progresso()`
(`scripts/hud.gd`), em vez de o rodapé subir por cima do texto como aconteceria com 104 fixo.

**A barra medida em sete resoluções:**

| janela | lógico | largura da barra | % da tela lógica |
|---|---|---|---|
| 1280x720 | 1600x900 | 1600,0 | 100,00 |
| 1600x900 | 1600x900 | 1600,0 | 100,00 |
| 1920x1080 | 1600x900 | 1600,0 | 100,00 |
| 2560x1440 | 1600x900 | 1600,0 | 100,00 |
| 3166x1323 | 2153x900 | 2153,0 | 100,00 |
| 3840x2160 | 1600x900 | 1600,0 | 100,00 |
| 2410x1439 | 1600x955 | 1600,0 | 100,00 |

Antes da mudança essa coluna daria 1600,0 nas sete linhas: 74,31% em 3166x1323, com 553 unidades
lógicas de mapa sem barra em cima. A ferramenta passou a medir a coluna e a falhar abaixo de 99,5%
(`tools/medir_escala.gd`, colunas `barra_largura_logica` e `barra_largura_pct`). As outras colunas
do CSV ficaram nos números da rodada 20: fov 33,63 e 282 hexes em 3166x1323, desvio de 2,5%, vaivém
35 de 40 com 5 vizinhas e desvio máximo de 81,07 unidades lógicas. A rodada 22 refez a conta com o
fator ligado e a tabela dela, mais abaixo, traz as mesmas colunas de vaivém antes e depois.

As duas capturas de referência desta rodada ficaram versionadas: `capturas/escala-3166x1323.png`,
no aspecto 2,39, com a barra de 3166 px de largura e o mapa sem sobra em cima, e
`capturas/escala-2410x1439.png`, no aspecto 1,675, onde a tela lógica cresce em altura (1600x955) e
os cartões de baixo e a cortina acompanham. As capturas antigas de `capturas/` continuam como estão,
pelas razões que o documento 36 já registra: são de rodadas anteriores.

As duas capturas versionadas saíram da árvore principal, na mesma execução da tabela de sete
resoluções, e não da cópia onde o `hud.gd` foi escrito. A comparação entre as duas rodadas, feita com
`ImageChops.difference` do Pillow 12.3.0, dá 9.658 px diferentes em 3166x1323 (0,23%, delta máximo 3,
caixa x 1916-2141 / y 594-848) e 7.747 px em 2410x1439 (0,22%, delta máximo 10, caixa x 1516-1725 /
y 654-895). As duas caixas caem na água, que é a única parte do quadro que não é determinística entre
execuções. Ou seja: as imagens versionadas mostram a mesma tela que as medições desta rodada, com o
ruído conhecido da água em cima.

Provas desta rodada:

| prova | resultado |
|---|---|
| `cmd /c rodar_testes.cmd` na cópia, antes da promoção | 19 suítes, 3830 provas, `suites com falha: 0` |
| `cmd /c rodar_testes.cmd` na árvore principal, com o `hud.gd` novo | 20 suítes, 4076 provas, `suites com falha: 0` |
| `--autotest` com janela na árvore principal | 548 provas, `AUTOTEST OK` |
| `--script res://tools/medir_escala.gd --medir-escala` | sete resoluções, `falhas: 0`, barra em 100,00% em todas |
| captura 1600x900 contra o `hud.gd` anterior | barra e rodapé com 0 px de diferença, só o cartão do tutorial mudou |
| `capturas/escala-3166x1323.png` | barra de 3166 px, rival, avisos e botão de turno nos cantos |

A bateria foi rodada numa cópia do projeto sem `.godot`, e ali `teste_modelos` falhou com 18 provas
de malha vazia porque os `.glb` ainda não estavam importados. Numa cópia assim é preciso rodar
`--headless --path . --import` uma vez antes da bateria; depois disso as 19 suítes passam.

## Rodada 22: a interface cresce junto com o mundo

O item 1 de "O que continua torto" era este defeito: em 16:9 o hexe media 1,68 vezes a barra
(94,3 / 56,0) e em 3166x1323 media 1,92 (158,0 / 82,3). O mundo cresce 14% em relação ao HUD
porque `scripts/camera_rig.gd` fecha o fov para preservar a área de chão visível (282 casas contra
362 sem compensação), e o 2D ficava no tamanho da base: texto e cartões encolhiam na mesma
proporção, que é a queixa do dono ("em tela cheia a interface fica pela metade").

O conserto não inventa número. `fator_de_enquadramento()` (`scripts/camera_rig.gd:104`) já
devolvia `tan(fov_base/2)/tan(fov/2)`, que é 1,000 em 16:9 e 1,140 em 3166x1323; ele passou a ser
avisado à Escala sempre que o rig recalcula o fov (`scripts/camera_rig.gd:83-90`), e a Escala o
aplica em `get_window().content_scale_factor` (`scripts/ui/escala.gd:59-104`). O projeto já desenha
em `canvas_items` (`project.godot:34-35`), então o fator multiplica o 2D inteiro; o 3D não é tocado e
o rig não entra em laço, porque ele lê a razão de aspecto do quadro lógico e o fator escala as duas
dimensões.

Duas peças entraram junto com o fator principal, e as duas são medidas:

- **a ponte entre o 3D e o 2D.** O 3D é desenhado na resolução real da janela e, com fov vertical,
  cresce com a altura; o 2D do motor cresce com a menor das duas dimensões
  (`min(largura/1600, altura/900)`, a regra do `canvas_items`). Em 16:9 e em tela mais larga que
  16:9 as duas contas dão o mesmo; em 2410x1439, que é mais estreita que 16:9, o 2D cresce 1,506 e
  o 3D 1,599. Sem esse termo a interface encolheria 6% em relação ao mundo e a relação ficaria em
  1,787 (`scripts/ui/escala.gd:88-95`);
- **o teto do HUD.** A interface não pode crescer mais do que a altura lógica que sobra permite,
  senão o cartão de tecnologia sai pela borda de baixo. O teto é a altura lógica sem fator
  dividida por 840, a borda do cartão mais alto (`_cartao_tec`, TEC_Y 60 + TEC_ALTURA 780,
  `scripts/hud.gd:193-195`), medida em todas as oito resoluções (`scripts/ui/escala.gd:31`).

| janela | lógico antes | lógico depois | fator do mundo | fator aplicado | barra antes | barra depois | hexe | hexe/barra antes | hexe/barra depois | folga | interface na imagem |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 1280x720 | 1600x900 | 1600x900 | 1,000 | 1,000 | 44,8 px | 44,8 px | 75,5 px | 1,684 | 1,684 | 60,0 | 0,795 |
| 1600x900 | 1600x900 | 1600x900 | 1,000 | 1,000 | 56,0 px | 56,0 px | 94,3 px | 1,684 | 1,684 | 60,0 | 1,000 |
| 1920x1080 | 1600x900 | 1600x900 | 1,000 | 1,000 | 67,2 px | 67,2 px | 113,2 px | 1,684 | 1,684 | 60,0 | 1,192 |
| 2560x1440 | 1600x900 | 1600x900 | 1,000 | 1,000 | 89,6 px | 89,6 px | 150,9 px | 1,684 | 1,684 | 60,0 | 1,598 |
| 3166x1323 | 2153x900 | 2009,5x840 | 1,1395 | 1,0714 | 82,3 px | 88,2 px | 158,0 px | 1,919 | 1,791 | 0,0 | 1,452 para 1,562 |
| 3840x2160 | 1600x900 | 1600x900 | 1,000 | 1,000 | 134,4 px | 134,4 px | 226,4 px | 1,684 | 1,684 | 60,0 | 2,397 |
| 2410x1439 (janela do autor) | 1600x955 | 1547x923 | 0,9742 | 1,0342 | 84,4 px | 87,3 px | 146,9 px | 1,741 | 1,684 | 83,4 | 1,498 para 1,553 |
| 3440x1440 em tela cheia | 2150x900 | 2007x840 | 1,1388 | 1,0714 | 89,6 px | 96,0 px | 171,9 px | 1,918 | 1,790 | 0,0 | 1,589 para 1,699 |
| 1600x900 depois de voltar da tela cheia | 1600x900 | 1600x900 | 1,000 | 1,000 | 56,0 px | 56,0 px | 94,3 px | 1,684 | 1,684 | 60,0 | 1,000 |

Saída de `tools/medir_escala.gd --medir-escala` (log em `build/medicao-depois.log`), com os cinco pontos do ponteiro medidos na mesma ferramenta em modo `--ponteiro`; os
números de antes saíram da mesma ferramenta na árvore sem a mudança (`build/medicao-antes.log`).
`fator do mundo` é `fator_de_enquadramento()`; `fator aplicado` é o que a Escala escreveu no
`content_scale_factor`; `folga` é a altura lógica menos a borda do cartão mais alto (840); a
última coluna é a escala total do 2D medida **na captura**, pela largura do botão de turno
dividida pelos 219 px da base (a coluna `escala_img` da ferramenta).

O que a tabela diz:

- as cinco resoluções 16:9 ficaram idênticas ao milésimo, e a volta da tela cheia também: o fator é
  1,000 e nada foi reescalado;
- em 3166x1323 a barra passou de 82,3 para 88,2 px (1,0714, o teto) e o quadro lógico de 2153x900
  para 2009,5x840: o cartão de tecnologia termina na borda (folga 0,0), ou seja, cabe sem margem;
- em 2410x1439 a barra foi de 84,4 para 87,3 px e a relação voltou de 1,741 para 1,684;
- na tela cheia 3440x1440 a barra foi de 89,6 para 96,0 px e a relação de 1,918 para 1,790.

**O que ainda não fecha, com a conta à vista.** Nas duas telas mais largas que 16:9 a relação para
em 1,79 e não em 1,684, porque o teto do HUD segura o fator:

| janela | fator que o mundo pede | teto (altura lógica sem fator / 840) | fator aplicado | hexe/barra | desvio da base |
|---|---|---|---|---|---|
| 3166x1323 | 1,1395 | 900 / 840 = 1,0714 | 1,0714 | 1,791 | +6,4% |
| 3440x1440 | 1,1388 | 900 / 840 = 1,0714 | 1,0714 | 1,790 | +6,3% |
| 2410x1439 | 0,9742 | 955,4 / 840 = 1,1374 | 1,0342 | 1,684 | 0,0% |

A tolerância da ferramenta é 5%, então as duas primeiras linhas falham de propósito (`falhas: 2`,
com a mensagem impressa junto dos dois fatores). Para elas passarem, o cartão de tecnologia precisa
caber em menos altura: com TEC_Y 30 e TEC_ALTURA 700 (`scripts/hud.gd:193-195`, hoje TEC_Y 60 na 193 e TEC_ALTURA 780 na 195) a borda
do cartão cai para 730 e o painel mais alto passa a ser o da cidade, com 772 medidos em todas as
resoluções (`_painel_cidade=772.0`). O teto iria para 900 / 772 = 1,1658, acima dos 1,1395 que o
mundo pede em 3166x1323: a relação voltaria a 1,684 e sobrariam 900 / 1,1395 - 772 = 17,8 unidades
lógicas de folga (17,9 em 3440x1440).

O limite de aspecto dessa conta: 1,1658 é o fator máximo que um cartão de 772 permite, e o mundo
só pede mais do que isso a partir do aspecto 2,52 (1,778 x 1,1658 elevado a 1/0,44). Isso cobre
21:9 (2,33) e não cobre 32:9: em 3840x1080 o fov fecha para 28,5 graus, o mundo pede 1,357, a
altura lógica cairia para 663 e o cartão de 772 não caberia de jeito nenhum. Em 32:9 o HUD precisa
de um cartão que caiba em 663 unidades lógicas, ou de aceitar a relação em 1,96.

**As provas.**

A captura 1600x900 de antes (`build/antes-1600x900.png`) contra a de depois
(`build/depois-1600x900.png`) difere em 6161 px de 1.440.000 (0,43%), todos dentro da caixa da água
(x 656 a 1140, y 300 a 575); **fora dela, 0 px, delta 0**. O mesmo binário capturado duas vezes
seguidas difere em 4459 px na mesma caixa, com delta máximo 206 (`build/repet-1600x900.png`), e
antes contra repet dá 5938 px, delta 228: a água anima e não serve de medida, então a prova é a
igualdade fora dela. A quarta conferência, a captura da ferramenta (`capturas/escala-1600x900.png`)
contra a de `--shot`, dá 10823 px dentro da caixa e **0 px fora**, o que mostra que as duas saem do
mesmo estado da partida. A contagem é a de pixels com qualquer canal diferente, com
`ImageChops.difference` e a diferença convertida para `L`. A caixa é maior que a de rodadas
anteriores porque nesta máquina a água variou mais entre as capturas (delta 228 contra 3).

O botão de turno na captura de 3166x1323 mede 320 px antes e 343 px depois, razão 1,0719 contra o
fator de 1,0714, lido com a mesma varredura de âmbar da ferramenta. É a prova de que a captura
`--shot` aplica o fator antes de fotografar, e não um quadro depois.

O ponteiro devolveu as mesmas cinco casas antes e depois, com a janela em 3166x1323:

| ponto físico | casa antes | casa depois |
|---|---|---|
| (380, 265) | (10, 8) | (10, 8) |
| (950, 463) | (14, 10) | (14, 10) |
| (1583, 662) | (17, 12) | (17, 12) |
| (2216, 953) | (19, 15) | (19, 15) |
| (2723, 370) | (27, 9) | (27, 9) |

O ponto lógico lido mudou junto com o quadro (o primeiro passou de (257,7, 151,4) para
(240,6, 167,6)) e a casa escolhida é a mesma, que é o que importa: `scripts/main.gd:2111` continua lendo o
ponteiro no espaço lógico e o `content_scale_factor` escala os dois lados. O botão 2D também
responde no ponto em que é desenhado: em (1883,5, 796,0) lógicos = (2967, 1254) físicos o
`gui_get_hovered_control()` devolveu `@Button@41`.

O vaivém do clique, medido antes e depois com a mesma ferramenta, não mudou de qualidade:

| janela | vaivém antes | vaivém depois | vizinhas | longe | pior desvio antes | pior desvio depois |
|---|---|---|---|---|---|---|
| 1280x720, 1600x900, 1920x1080, 2560x1440, 3840x2160 | 40/40 | 40/40 | 0 | 0 | 0,00 | 0,00 |
| 2410x1439 | 40/40 | 40/40 | 0 | 0 | 0,00 | 0,00 |
| 3166x1323 | 35/40 | 35/40 | 5 | 0 | 81,07 lógicas | 75,67 lógicas |

Em 3166x1323, 5 dos 40 cliques no centro de uma casa caem na casa **vizinha**: o tampo de uma casa
na frente tapa o centro da de trás, e o raio acerta a que está na frente. Não é defeito de escala e
não é efeito do fator: os mesmos 5 cliques caíam no vizinho antes da mudança, e nenhum clique caiu
em casa que não seja vizinha (`longe 0`) nem antes nem depois. O pior desvio caiu de 81,07 para
75,67 unidades lógicas, e a razão entre os dois é 81,07 / 75,67 = 1,0714, exatamente o fator: o
quadro lógico encolheu 1,0714 e o desvio encolheu junto, então a fração do passo do hexe continua
a mesma, 75,67 / 100,3 = 0,754 (o passo em 3166x1323 é 100,3 lógicas = 158,0 px físicos). É o
comportamento esperado quando o ponteiro e o quadro são multiplicados pelo mesmo número.

A bateria inteira passou: 20 suítes, 4076 provas, `suites com falha: 0`, código de saída 0
(`build/testes-depois.log`).

A ferramenta ganhou quatro conferências, todas com coluna nova no fim do CSV (`fator_interface`,
`largura_antes`, `altura_antes`, `largura_logica`, `altura_logica`, `escala_do_motor`,
`escala_da_interface`, `altura_necessaria`, `altura_disponivel`, `folga`, `cartao_mais_alto`,
`hex_por_barra`, `texto_px`): falha se o motor não aplicar o fator que o rig mandou (medido pelo
quadro lógico, não perguntando à Escala), se o fator passar do teto do cartão mais alto, se algum
cartão estourar a borda de baixo e se a relação hexe/barra sair de 1,68 em mais de 5%. Na rodada 23
entrou a coluna `texto_px` (12 unidades lógicas vezes a escala medida do 2D) e a primeira linha do
CSV passou a ser 640x360, abaixo do piso de janela: a ferramenta lê o piso do jogo e o desfaz para
poder medir ali.

As capturas desta rodada estão versionadas: `capturas/escala-3166x1323.png` e
`capturas/escala-2410x1439.png` regeradas com o fator, `capturas/escala-3166x1323-antes.png` com o
estado anterior e `capturas/escala-1600x900.png` com a base.

Provas desta rodada:

| prova | comando | resultado |
|---|---|---|
| sintaxe | `--headless --check-only` em `scripts/ui/escala.gd`, `scripts/camera_rig.gd` e `tools/medir_escala.gd` | código 0 nos três |
| suítes | `cmd /c rodar_testes.cmd` | 20 suítes, 4076 provas, 0 falhas |
| medição | `--script res://tools/medir_escala.gd --medir-escala --ponteiro` | 8 linhas de CSV, de 640x360 a 2410x1439, `falhas: 2`, as duas do teto acima |
| base 1600x900 contra a de antes | `ImageChops.difference` | 0 px fora da caixa da água |
| base 1600x900 com o piso de janela | `--shot` sem `--res` e `ImageChops.difference` | 5159 px dentro da caixa da água, 0 px fora |
| 3166x1323 contra a de antes | largura do botão de turno | 320 para 343 px, razão 1,0719 |
| ponteiro | 5 pontos físicos | mesmas 5 casas antes e depois |
| vaivém do clique | 40 casas por resolução, antes e depois | 40/40 em sete resoluções; em 3166x1323, 35/40 com 5 vizinhas e 0 longe nas duas medições |
| botão 2D | cursor em (2967, 1254) | `hovered=true`, `@Button@41` |
| texto mínimo | coluna `texto_px` do CSV | 4,80 px em 640x360, 9,60 em 1280x720, 12,00 em 1600x900, 18,70 em 2410x1439, 18,90 em 3166x1323 |
| piso de janela | sonda `build/sonda-piso.gd` pedindo 640x360 | sem `--res`, piso lido (1280, 720) e a janela ficou 1280x720; com `--res=640x360`, piso (64, 64) e a janela ficou 640x360 |
| captura abaixo do piso | `--res=640x360 --shot=build/teste-minimo.png` | PNG de 640x360, `erro=0` |

## Rodada 23: o piso de janela

O fator de interface corrige a razão entre o mundo e a interface, mas não havia piso de tamanho: o
jogo abria em qualquer janela. Em 4.7.2 não existe chave para isso. Varrendo `ProjectSettings` com
`ProjectSettings.get_property_list()` em `--headless`, as chaves de tamanho são `viewport_width`,
`viewport_height`, `window_width_override`, `window_height_override`, `resizable` e `mode`, e não há
`display/window/size/min_width` nem `min_height`. Sem piso, em 640x360 o menor texto do HUD, 12
unidades lógicas (`scripts/ui/tokens.gd:44`, o mesmo número que `tools/teste_acessibilidade.gd:21`
confere), sai com 4,8 px físicos: 12 x 0,4, a escala do motor em 640x360 (coluna `texto_px` de
`build/medicao-piso.log`).

O piso é código e mora onde mora a escala: `scripts/ui/escala.gd:68-77` escreve
`get_window().min_size = Vector2i(1280, 720)`, com os números em `scripts/ui/escala.gd:49-50`, e
`_ready` chama o piso e depois o fator (`scripts/ui/escala.gd:55-61`).

**Por que 1280x720.** Três contas, todas medidas ou aritmética sobre medida:

- cabe numa tela de 1366x768 com 86x48 px de folga (1366 - 1280 e 768 - 720), que é a referência de
  tela pequena desta rodada;
- nele o texto de 12 unidades mede 9,6 px físicos (12 x 0,8), o dobro dos 4,8 px de 640x360 e 80% do
  texto da base;
- nele o HUD cabe com 60 unidades lógicas de folga (coluna `folga` da linha de 1280x720 no CSV),
  então o piso não encosta no teto do cartão.

**O fator de interface não substitui o piso.** Em 16:9 o fator é 1,0000 em qualquer tamanho, porque
ele corrige a razão entre o mundo e a interface, não o tamanho absoluto: 1,0000 medido em 640x360,
1280x720, 1600x900, 1920x1080, 2560x1440 e 3840x2160 (coluna `fator_interface` do CSV). Em 16:9,
encolher a janela encolhe o texto na proporção da escala do motor e nada no código compensa. É por
isso que o piso é necessário, e não redundante com o fator.

| janela | escala do motor | fator de interface | texto de 12 unidades | barra | hexe | hexe/barra | folga do HUD | vaivém |
|---|---|---|---|---|---|---|---|---|
| 640x360 (só na ferramenta) | 0,4000 | 1,0000 | 4,80 px | 22,4 px | 37,7 px | 1,684 | 60,0 | 40/40 |
| 1280x720 (o piso) | 0,8000 | 1,0000 | 9,60 px | 44,8 px | 75,5 px | 1,684 | 60,0 | 40/40 |
| 1600x900 | 1,0000 | 1,0000 | 12,00 px | 56,0 px | 94,3 px | 1,684 | 60,0 | 40/40 |
| 2410x1439 | 1,5583 | 1,0342 | 18,70 px | 87,3 px | 146,9 px | 1,684 | 83,4 | 40/40 |
| 3166x1323 | 1,5750 | 1,0714 | 18,90 px | 88,2 px | 158,0 px | 1,791 | 0,0 | 35/40, 5 vizinhas |

A linha de 640x360 mostra o que o piso evita e, ao mesmo tempo, o que ele não tem a ver: a relação
hexe/barra continua 1,684 e o HUD cabe com 60 unidades de folga, ou seja, o enquadramento está certo
também nessa janela. O que quebra ali é só o tamanho absoluto do texto. É a diferença entre "a
interface encolheu em relação ao mundo", que era o defeito da rodada 22, e "a interface inteira
encolheu", que é o desta rodada.

**A ferramenta desfaz o piso para medir.** `tools/medir_escala.gd:178-183` lê o piso do próprio jogo
e o desfaz antes de pedir o tamanho, senão o pedido de 640x360 sairia 1280x720 e a linha mentiria. A
leitura sai impressa no log: `piso de janela lido do jogo: 1280x720 (texto minimo 9.6 px fisicos
nele)`. É ela que confirma que o piso está ativo, sem perguntar à Escala.

**A captura de `--res` continua honesta.** `--res=LxA` é ferramenta (`scripts/main.gd:276`) e precisa
fotografar o tamanho pedido, então o piso não vale quando `--res=` está na linha de comando
(`scripts/ui/escala.gd:64-74`). Medido:

```
& $godot --path . --res=640x360 --shot=build/teste-minimo.png
captura: build/teste-minimo.png erro=0
teste-minimo.png (640, 360)      # Pillow, Image.open(...).size
```

Sem o `--res`, a mesma cena pede 640x360 e o sistema devolve 1280x720, que é a prova de que o piso
está de pé. As duas medidas saíram de uma sonda descartável em `build/sonda-piso.gd`, que carrega
`main.tscn` e imprime o estado da janela:

| linha de comando | piso lido | tamanho da janela | depois de pedir 640x360 |
|---|---|---|---|
| sem `--res` | (1280, 720) | (1600, 900) | (1280, 720) |
| com `--res=640x360` | (64, 64) | (640, 360) | (640, 360) |

**Em 1600x900 o piso não move um pixel.** Uma captura `--shot` em 1600x900 sem `--res`, com o piso
valendo (`build/piso-1600x900.png`), contra a captura da rodada 22 (`build/depois-1600x900.png`),
difere em 5159 px, todos dentro da caixa da água (x 656 a 1140, y 300 a 575; a caixa do que mudou é
x 999 a 1135, y 410 a 562) e **0 px fora dela**. É a mesma linha de base da rodada 22, medida de
novo com o piso no caminho.

**Em headless o piso não atrapalha.** `_ready` fixa a janela de mentira em 1600x900 primeiro
(`scripts/ui/escala.gd:55-61`) e só depois escreve o piso; como 1600x900 é maior que 1280x720, nada
muda. A bateria inteira roda em `--headless` e passou com o piso escrito: 20 suítes, 4076 provas,
`suites com falha: 0`, código de saída 0 (`build/testes-piso.log`). Nenhuma suíte redimensiona a
janela: varrendo `tools/*.gd` por `window_set_size` e `.size = Vector2i`, os únicos acertos são a
própria ferramenta de medição e um `SubViewport` da vitrine (`tools/vitrine_identidade.gd:389`, com
`vista.size` em 390), que não é a janela.

## O que continua torto

1. **A relação mundo/interface em tela mais larga que 16:9 para em 1,79, não em 1,68.** O fator
   resolveu 16:9 e 2410x1439 (1,684 medido) e levou 3166x1323 de 1,919 para 1,791 e 3440x1440 de
   1,918 para 1,790, mas o teto do cartão de tecnologia (840 de borda, `scripts/hud.gd:193-195`) segura
   o fator em 1,0714 onde o mundo pede 1,1395. A conta e o conserto estão na rodada 22 acima: com
   o cartão em 730 de borda, o teto vai para 1,1658 e a relação volta a 1,684 com 17,8 unidades de
   folga. Isso não foi feito aqui porque `scripts/hud.gd` não estava no escopo desta rodada. O
   clique foi medido junto, porque a relação torta é a do mundo com a interface e não a do ponteiro:
   em 3166x1323, 5 dos 40 cliques no centro de uma casa caem na casa vizinha (o tampo da casa da
   frente tapa o centro da de trás), nenhum cai em casa errada, e o número é o mesmo antes e depois
   do fator (35/40 nas duas medições, pior desvio de 81,07 para 75,67 unidades lógicas, razão
   1,0714). O que continua torto aqui é o tamanho relativo, não o alinhamento do clique.
2. **3840x2160 não cabe no monitor de 3440x1440** usado nas medições. A janela foi pedida desse
   tamanho e o Godot a criou assim (a captura saiu com 3840x2160), mas não houve tela física para
   exibir: a medição vale para a geometria, não para a leitura a olho nu nessa densidade.
3. **A tipografia continua em pixels lógicos fixos, mas agora cresce com o mundo.** Como o stretch
   desenha tudo em unidades de 1600x900 e o fator entrou no `content_scale_factor`, o texto passou a
   acompanhar a altura da janela em vez de ficar no tamanho da base: 12 unidades lógicas medem
   12 px em 1600x900, 14,4 px em 1920x1080, 18,9 px em 3166x1323 (eram 17,6 antes do fator) e
   20,6 px em 3440x1440 em tela cheia; 13 unidades dão 20,5 px em 3166x1323 (eram 19,1). O que
   continua torto é a fração da **largura**: 12 / 2009,5 = 0,60% em 3166x1323 contra 0,75% em
   16:9, porque o quadro lógico cresce em largura e a tipografia não. Quem quiser letra proporcional
   à largura precisa de um fator de tipografia, que não existe hoje; o fator atual resolve o
   "encolheu junto com o mundo", não o "letra pequena numa tela larga". O piso de janela da rodada
   23 fecha a parte de baixo dessa conta: com ele, 12 unidades nunca medem menos de 9,6 px físicos,
   o valor de 1280x720. Em 640x360, que o piso impede, medem 4,8 px, medido na coluna `texto_px`.
   O piso não conserta a fração da largura: numa tela larga o texto continua a mesma fração pequena
   da largura lógica, só que com tamanho físico maior.
4. **O piso de 1280x720 não cabe numa tela menor que ele.** Numa tela de 1024x768 a janela do jogo
   ficaria mais larga que o monitor. O piso foi escolhido para a referência de 1366x768, com 86x48
   px de folga, e o preço é esse: abaixo disso o jogo abre maior que a tela em vez de abrir com
   texto ilegível. Dentro dessa faixa ainda há uma escolha que não sai de medida: 1024x576 também
   caberia na tela e deixaria o texto em 7,7 px (64% da base), enquanto 1280x720 deixa em 9,6 px
   (80% da base). O piso está em 80% porque 4,8 px era ilegível e 9,6 px é o dobro disso; não há
   número medido de legibilidade dizendo qual dos dois tamanhos é o certo.

## Como repetir

```
& $godot --path . --script res://tools/medir_escala.gd --medir-escala --ponteiro
& $godot --path . --script res://tools/medir_escala.gd --calibrar
```

`--calibrar` faz a varredura de fov em 3166x1323 e imprime a contagem de casas de cada valor;
`--so-calibrar` faz só a varredura e sai. `--ponteiro` põe a janela em (0, 0), leva o cursor a cinco
pontos físicos em 3166x1323 e imprime a casa de cada um, mais o botão de turno com
`gui_get_hovered_control()`. A ferramenta abre janela de verdade, então não entra no
`rodar_testes.cmd`, que roda tudo em `--headless`. A captura por `--res=LxA` e a própria ferramenta
dispensam o piso de janela de propósito (rodada 23), senão não haveria como medir e fotografar um
tamanho abaixo de 1280x720.

A ferramenta imprime uma linha por resolução, com as colunas
`pedida;janela;aspecto;logico;escala;barra_logica;barra_px;barra_pct;barra_largura_logica;barra_largura_pct;hex_px;...`,
e as novas ficam no fim: `fator_interface;largura_antes;altura_antes;largura_logica;altura_logica;escala_do_motor;escala_da_interface;altura_necessaria;altura_disponivel;folga;cartao_mais_alto;hex_por_barra;texto_px`.
Ela sai com código 1 quando a barra fica abaixo de 99,5% da largura lógica, quando o desvio de
casas passa de 8%, quando a captura sai com tamanho diferente do pedido, quando o motor não aplica
o fator que o rig mandou, quando o fator passa do teto do cartão mais alto, quando um cartão estoura
a borda de baixo ou quando `hex_por_barra` sai de 1,68 em mais de 5%.

A primeira linha do CSV é 640x360, abaixo do piso de janela, e só existe porque a ferramenta desfaz
o piso antes de medir (`tools/medir_escala.gd:178-183`, que também imprime o piso lido do jogo). Ela
é o número do que o piso evita: `texto_px` 4,80 contra 9,60 em 1280x720.

A comparação de duas versões do HUD, que é a prova de que em 1600x900 nada se move, é uma troca de
arquivo e duas capturas:

```
Copy-Item scripts/hud.gd build/hud-novo.gd
Copy-Item <árvore de referência>\scripts\hud.gd scripts/hud.gd
& $godot --path . --res=1600x900 --shot=build/old-jogavel.png
Copy-Item build/hud-novo.gd scripts/hud.gd
& $godot --path . --res=1600x900 --shot=build/px-jogavel.png
```

E a conta, em qualquer Python com Pillow, sem precisar dos ajudantes que ficaram em `build/`:

```python
from PIL import Image, ImageChops
a, b = (Image.open(caminho).convert("RGB") for caminho in (antes, depois))
d = ImageChops.difference(a, b)
print(d.getbbox(), max(canal.getextrema()[1] for canal in d.split()))
```

A semente da partida é fixa, então duas capturas do mesmo binário diferem só na água. Nesta máquina
a água variou mais do que nas rodadas anteriores: duas capturas seguidas do mesmo binário diferiram
em 4459 px, com delta máximo 206, todos na caixa x 656 a 1140, y 300 a 575
(`build/repet-1600x900.png` contra `build/depois-1600x900.png`). Por isso a linha de base desta
rodada é a caixa da água e não um número de pixels solto: a comparação antes/depois deu 6161 px
dentro da caixa e **0 px fora dela**, com delta 0, e o mesmo vale para as outras três comparações
(antes contra repet, depois contra repet e a captura da ferramenta contra a de `--shot`). Quem
repetir a medição precisa refazer a linha de base do mesmo binário na mesma máquina, porque o número
da água muda de máquina para máquina (a rodada 20 mediu 4254 px com delta 3).

O autoteste de cena também é de janela de verdade:

```
& $godot --path . --autotest
```

Em `--headless` ele não termina: a prova de textura espera o quadro assentar e, sem tela, espera
para sempre. Medido duas vezes, uma delas numa cópia sem o nó de escala: mais de 15 minutos sem
imprimir a primeira linha de prova, processo interrompido à mão. Não é efeito deste trabalho, é do
próprio autoteste.
