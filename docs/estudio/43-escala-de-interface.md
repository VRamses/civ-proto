# Escala da interface e enquadramento do mundo

Rodada 20. Sintoma relatado pelo autor: na janela de 2410x1439 a interface cabe, mas em tela
cheia (3166x1323) "a interface fica pela metade": os painéis colados nas bordas, o meio da tela
vazio e a tipografia ainda com 12 a 13 px. A rodada 21, no fim do documento, fechou o primeiro item
de "O que continua torto": a barra do topo e as cortinas agora medem a tela lógica.

Causa medida: `project.godot` declarava a viewport base de 1600x900 e **nenhum modo de stretch**.
Sem stretch, o Godot desenha o 2D em pixels absolutos: a barra do topo media 56 px em qualquer
tela (6,22% da altura em 900 px, 4,23% em 1323 px, 2,59% em 2160 px) e o texto de 12 px ficava com
12 px numa tela de 3166 px de largura.

## O que mudou

| peça | arquivo:linha | o que faz |
|---|---|---|
| modo e aspecto do stretch, com a base 1600x900 | `project.godot:22-35` | `window/stretch/mode="canvas_items"` e `window/stretch/aspect="expand"`; a interface passa a ser desenhada em unidades de 1600x900 e o motor multiplica tudo pelo fator da janela |
| fonte gerada no tamanho real | `project.godot:37-41` | `gui/fonts/dynamic_fonts/use_oversampling=true`, para o texto não sair borrado quando o fator é quebrado (1,4705 em 3166x1323) |
| nó de escala para o modo headless | `project.godot:15-20` e `scripts/ui/escala.gd` (novo) | em headless não há janela e o quadro lógico sairia quadrado (1600x1600); o nó fixa a janela em 1600x900 só nesse caso, para as provas medirem o mesmo quadro do jogador |
| compensação do enquadramento | `scripts/camera_rig.gd:5-21` | constantes do enquadramento, incluindo `EXPOENTE_DO_ENQUADRAMENTO := 0.44`, com o porquê medido |
| `_atualizar_enquadramento()` | `scripts/camera_rig.gd:60-71` | lê o tamanho lógico do viewport no `_process` e reescreve o fov só quando ele muda de verdade |
| `fov_para_aspecto()` e `fator_de_enquadramento()` | `scripts/camera_rig.gd:74-86` | a regra do fov e a leitura de quanto o mundo está comprimido (1,14 em 3166x1323) |
| `--res=LxA` | `scripts/main.gd:175-177, 249-251, 291-299` | abre a janela na resolução pedida, para a captura e a medição; formato inválido é ignorado em vez de derrubar a cena |
| `--medir-escala` | `scripts/main.gd:178-180, 252-254, 274` | monta a partida e não abre o menu inicial, para a captura sair limpa |
| ferramenta de medição | `tools/medir_escala.gd` (novo) | mede as seis resoluções, salva as capturas, confere a tela cheia e a volta, e imprime o CSV |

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

| janela | aspecto | lógico | escala | barra lógica | barra na tela | barra % da altura | hexe px | casas visíveis | desvio da base | fov | escala na imagem | captura |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1280x720 | 1,778 | 1600x900 | 0,8000 | 56 | 44,8 px | 6,22% | 75,5 | 275 | 0,0% | 38,00 | 0,795 | `build/escala-1280x720.png` |
| 1600x900 | 1,778 | 1600x900 | 1,0000 | 56 | 56,0 px | 6,22% | 94,3 | 275 | 0,0% | 38,00 | 1,000 | `build/escala-1600x900.png` |
| 1920x1080 | 1,778 | 1600x900 | 1,2000 | 56 | 67,2 px | 6,22% | 113,2 | 275 | 0,0% | 38,00 | 1,192 | `build/escala-1920x1080.png` |
| 2560x1440 | 1,778 | 1600x900 | 1,6000 | 56 | 89,6 px | 6,22% | 150,9 | 275 | 0,0% | 38,00 | 1,598 | `build/escala-2560x1440.png` |
| 3166x1323 | 2,393 | 2153x900 | 1,4700 | 56 | 82,3 px | 6,22% | 158,0 | 282 | +2,5% | 33,63 | 1,452 | `build/escala-3166x1323.png` |
| 3840x2160 | 1,778 | 1600x900 | 2,4000 | 56 | 134,4 px | 6,22% | 226,4 | 275 | 0,0% | 38,00 | 2,397 | `build/escala-3840x2160.png` |
| 2410x1439 (janela do autor) | 1,675 | 1600x955 | 1,5068 | 56 | 84,4 px | 5,86% | 146,9 | 265 | -3,6% | 38,93 | 1,498 | `build/escala-2410x1439-janela-do-dono.png` |
| 3440x1440 em tela cheia | 2,389 | 2150x900 | 1,6000 | 56 | 89,6 px | 6,22% | 171,9 | 282 | +2,5% | 33,65 | 1,589 | `build/escala-3440x1440-tela-cheia.png` |
| 1600x900 depois de voltar da tela cheia | 1,778 | 1600x900 | 1,0000 | 56 | 56,0 px | 6,22% | 94,3 | 275 | 0,0% | 38,00 | 1,000 | `build/escala-1600x900-volta.png` |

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
desenho multiplicado por 1,47, não um efeito do stretch. A causa é o cartão de tamanho fixo de
360x132 (`scripts/hud.gd:96-101`), com a caixa de texto de 62 unidades (`scripts/hud.gd:816`)
dimensionada para o resumo da vitória, que é mais longo que o passo do tutorial, e o rodapé pregado
no fim (`scripts/hud.gd:821`).

Os outros cartões de tamanho fixo seguem a mesma construção: `LARGURA_CIDADE` (`scripts/hud.gd:72`)
e `LARGURA_CASA` (`scripts/hud.gd:82`) alimentam o mesmo `_painel(cor, x, y, w, h, raio, borda)`
(`scripts/hud.gd:3707`), com largura e altura em unidades lógicas. Então o risco de vazio interno é
o mesmo neles, mas eu não os medi: as capturas de escala abrem a partida, sem cartão de unidade nem
de pesquisa na tela, e não troco medição por estimativa. Se o dono do HUD quiser fechar o vazio do
cartão do tutorial, são três números em unidades lógicas: a altura do cartão
(`scripts/hud.gd:101`, hoje 132), a caixa de texto (`scripts/hud.gd:816`, hoje 62) e a posição do
rodapé (`scripts/hud.gd:821`, hoje 132 - 26). Com o texto terminando em 64 e começando em 30, a
caixa bastaria com 34, e o cartão com 104.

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
uma casa na frente tapa o centro da de trás, desvio máximo de 81,07 px, meio passo de hexe de
158,0 px) e **nenhuma** casa errada de verdade. É a prova de que o espaço do ponteiro e o espaço do
quadro continuam alinhados com o stretch ligado.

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
prova falhou: "comecar o arrasto apaga a linha da rota" (`scripts/main.gd:6521`), que depende da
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
| cartão da unidade e cartão da prévia | `UNIDADE_Y` e 734 | ancorados embaixo, margem 16 |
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
35 de 40 com 5 vizinhas e desvio máximo de 81,07 px.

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

## O que continua torto

1. **A relação mundo/interface muda em tela larga.** Em 16:9 o hexe mede 1,68 vezes a barra
   (94,3 / 56,0); em 3166x1323 mede 1,92 (158,0 / 82,3). É o preço de manter a área de chão
   visível: o mundo fica 14% maior em relação à interface. Sem compensação nenhuma a relação
   mundo/interface ficaria exata, mas apareceriam 362 casas (+31,6%).
2. **3840x2160 não cabe no monitor de 3440x1440** usado nas medições. A janela foi pedida desse
   tamanho e o Godot a criou assim (a captura saiu com 3840x2160), mas não houve tela física para
   exibir: a medição vale para a geometria, não para a leitura a olho nu nessa densidade.
3. **A tipografia continua em pixels lógicos fixos.** Como o stretch desenha tudo em unidades de
   1600x900, o texto de 12 e 13 ocupa a mesma fração da tela em qualquer resolução. Numa janela de
   2560x1440 ele sai com 1,6 vez mais pixels, mas continua com 12 e 13 unidades de tamanho: quem
   quiser letra maior em tela grande precisa de um fator de tipografia, que não existe hoje. A
   largura da barra não resolve isso, e é o que mais se vê na captura de 3166x1323.

## Como repetir

```
& $godot --path . --script res://tools/medir_escala.gd --medir-escala
& $godot --path . --script res://tools/medir_escala.gd --calibrar
```

`--calibrar` faz a varredura de fov em 3166x1323 e imprime a contagem de casas de cada valor;
`--so-calibrar` faz só a varredura e sai. A ferramenta abre janela de verdade, então não entra no
`rodar_testes.cmd`, que roda tudo em `--headless`.

A ferramenta imprime uma linha por resolução, com as colunas
`pedida;janela;aspecto;logico;escala;barra_logica;barra_px;barra_pct;barra_largura_logica;barra_largura_pct;hex_px;...`,
e sai com código 1 quando a barra fica abaixo de 99,5% da largura lógica, quando o desvio de casas
passa de 8% ou quando a captura sai com tamanho diferente do pedido.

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

A semente da partida é fixa, então duas capturas do mesmo binário diferem só na água: 4254 px, delta
máximo 3, na caixa x 999 a 1133, y 410 a 557. Sem essa linha de base uma diferença de 0,3% seria
lida como mudança.

O autoteste de cena também é de janela de verdade:

```
& $godot --path . --autotest
```

Em `--headless` ele não termina: a prova de textura espera o quadro assentar e, sem tela, espera
para sempre. Medido duas vezes, uma delas numa cópia sem o nó de escala: mais de 15 minutos sem
imprimir a primeira linha de prova, processo interrompido à mão. Não é efeito deste trabalho, é do
próprio autoteste.
