# Tela de título

Rodada 46. O sintoma relatado pelo autor: o "menu inicial" do jogo não era uma tela, era uma
sobreposição em cima de uma partida já montada. Atrás do menu apareciam a névoa, a barra de turno,
o cartão de unidade e as três mensagens do tutorial, porque `_ready` montava a partida inteira e o
menu era só mais uma camada por cima dela. Abrir o jogo custava uma partida que ninguém tinha
pedido.

Duas decisões do autor fecharam o desenho nesta rodada: **abertura sem nome escrito** (nenhum
logotipo de palavra no alto, só a marca) e **mundo 3D com vinheta e marca por cima**. A primeira foi
revisada em 04/12/2026, junto com o resto do alto da tela; a revisão está logo abaixo e vale sobre o
que esta seção descreve.

## Revisão de 04/12/2026: o que saiu da tela

O autor olhou a captura de 03/12 e reprovou o resultado com uma imagem: a tela ainda tinha a régua
âmbar atravessando o alto, a marca d'água de 256 px, a etiqueta "sem partida salva" ao lado do
"Continuar", o rodapé de versão, a linha de atalhos e o sublinhado âmbar embaixo de "Nova partida".
A coluna também continuava encostada à esquerda, com 88 px de margem.

Nada disso foi "desfeito": as remoções nunca tinham sido feitas. `git log -- scripts/ui/titulo.gd`
mostrava um único commit de criação (`e1a2be6`), e os elementos que o autor mandara tirar continuavam
no arquivo, agora com número de linha. O que a revisão fez:

| saiu | prova de ausência em `tools/teste_titulo.gd` |
|---|---|
| régua âmbar no alto | `find_child("Regua")` nulo |
| marca d'água de 256 px | `find_child("MarcaGrande")` nulo |
| nome do jogo escrito no alto | `find_child("NomeDoJogo")` nulo, e cinco rótulos visíveis na tela |
| etiqueta "sem partida salva" | `find_child("MotivoDoContinuar")` nulo |
| rodapé "v1.0.0 · build 2026.12.02" | `find_child("Rodape")` nulo |
| dica "Setas escolhem · Enter confirma · Esc volta" | `find_child("Dica")` nulo |
| margem de 88 px na coluna | a chave `margem` não existe mais em `layout_para()` |

O que ficou: **a marca no alto**, em 96 px e na cor do texto, sem nenhuma palavra embaixo; e a
coluna de cinco itens, centrada nos dois eixos. O autor tirou o nome e manteve o símbolo, porque o
símbolo é o desenho que vai ser o ícone do executável. A tela passou a ter **cinco textos**, e a
suíte conta os cinco: só os itens do menu. Sem save, o "Continuar" não escreve nada ao lado, apenas
fica com o preenchimento mais escuro que os habilitados (36,42,48 contra 46,54,64 medidos no PNG) e
o motivo no tooltip. A cortina do fundo subiu de 0,30 para **0,74** na parada do meio, porque as
linhas de sobreposição do mapa atravessavam a coluna do menu e apareciam como barras claras debaixo
dos botões. A captura nova é `capturas/titulo.png`.

## O que a tela é

Uma tela de verdade, com cena própria, que não conhece a partida: `scripts/ui/titulo.gd` (768
linhas) é um `Control` numa `CanvasLayer` de camada 6, sobre um mundo 3D de semente fixa que
existe só para ela. A partida nasce quando o jogador escolhe "Nova partida" ou "Continuar", e
nasce no meio de uma cortina de 240 ms.

| peça | arquivo:linha | o que faz |
|---|---|---|
| abertura sem partida | `scripts/main.gd:330-341` | `abre_no_titulo` decide entre `_montar_tela_de_titulo()` e `_montar_partida()`. As provas, a medição de escala, a captura antiga e o `--menu` continuam abrindo a partida direto |
| tela de título | `scripts/main.gd:413-439` | cria o `Control`, a camada 6, chama `montar()` e `mostrar()`, e liga os quatro sinais |
| mundo de abertura | `scripts/main.gd:377-384` | `_montar_mundo_de_abertura()` liga `_mundo_de_abertura`, chama `_setup_grid(true)` e guarda o centro da deriva |
| grade e câmera da abertura | `scripts/main.gd:582-599` | com `para_abertura`, a semente é `SEMENTE_DA_ABERTURA` (`main.gd:154`) e a câmera fica a `DISTANCIA_DA_ABERTURA` (`main.gd:160`) |
| limpeza da abertura | `scripts/main.gd:387-400` | `remove_child` mais `queue_free` na grade e no rig antes de os da partida entrarem, senão o nó da partida nasceria como "Grade2" |
| descarte da tela | `scripts/main.gd:465-474` | `_fechar_tela_de_titulo()` anula a referência e manda a camada embora |

O que **não** existe atrás da tela, provado por ausência e não por `visible == false`, em
`tools/teste_titulo.gd`: `cena.jogo == null`, `cena.hud == null`, `cena.nevoa == null`,
`cena.fronteira == null`, nenhum texto visível com "Turno" e a lista de `CanvasLayer` da cena é
exatamente `[6]`. Com a partida montada, depois da cortina, a mesma prova passa a achar a barra de
turno: o teste não é um "não achei" cego.

## Semente fixa e deriva da câmera

O mundo da abertura é o mesmo mapa em toda máquina: semente `20261203` (`main.gd:154`), grade de
34 por 24, câmera a 30 unidades (`main.gd:160`). A prova gera a grade de novo com a mesma semente e
compara casa por casa o tipo e o nível das 816 casas: igual. Com `20261204`, diferente. Sem isso a
"semente fixa" seria só um comentário.

A câmera não corta: ela anda. Só o `target` do rig se move, e o rig continua fazendo o lerp de
sempre, então não há salto de enquadramento.

| medida | valor |
|---|---|
| amplitude | 3,6 unidades no eixo x do mundo e 2,4 no eixo z (`main.gd:158`) |
| períodos | 74 s e 101,4 s (`main.gd:159`), primos entre si o bastante para o desenho não repetir |
| deslocamento em t = 0 | exatamente zero: as duas componentes são seno (`main.gd:504-507`) |
| velocidade de pico por eixo | 3,6 × 2π / 74 = 0,3057 unidade por segundo; 2,4 × 2π / 101,4 = 0,1487 |
| velocidade resultante de pico | 0,33993 unidade por segundo |
| passo por quadro a 60 Hz | 0,0057 unidade, ou 0,19% da distância da câmera |

Em 74 s a câmera percorre 7,2 unidades no eixo x, com a câmera a 30 de distância: é deriva de
fundo, não movimento de jogo.

## Fundo desenhado em código

Nada de textura pintada, nada de imagem: `_draw()` e as duas funções que ele chama
(`titulo.gd:706-768`) pintam o gradiente e a vinheta com `draw_rect` e `draw_polygon`, em cima do
mundo 3D e atrás do conteúdo.

O gradiente é vertical, em 72 bandas de 12,5 px em 900 px de altura (`BANDAS_DO_GRADIENTE`,
`titulo.gd:49`), sobre a cor de fundo `Color(0.043, 0.055, 0.071)`, que em 8 bits é `#0B0E12`.

| posição | alfa | leitura |
|---|---|---|
| topo (0,0) | 0,92 | o alto fica quase fechado |
| parada do meio (0,56) | 0,74 | o meio fecha o suficiente para o menu não competir com o mapa |
| pé (1,0) | 0,96 | o pé fecha de novo |

A parada do meio era 0,30 até 04/12/2026, e o valor deixava o mapa atravessar a coluna do menu: as
linhas de sobreposição da grade apareciam como barras claras sob os botões, o que o autor viu na
captura. Com 0,74 o mapa continua visível nas laterais e some atrás do texto.

A curva interpola linearmente entre as três paradas e **trava nas pontas**: `alfa_do_gradiente(-1)`
devolve 0,92 e `alfa_do_gradiente(2)` devolve 0,96, em vez de extrapolar (`titulo.gd:754-758`).

A vinheta é radial, em 48 por 27 células (`CELULAS_DA_VINHETA`, `titulo.gd:50`), o que dá células
de 33,3 por 33,3 px em 1600x900. Cada célula recebe um losango de alfa proporcional à distância
normalizada do centro, elevada a 2,2 (`EXPOENTE_DA_VINHETA`) e multiplicada por 0,86
(`ALFA_DA_VINHETA`).

| ponto | alfa da vinheta |
|---|---|
| centro | 0,0 |
| meio da borda de cima | 0,467 |
| canto | 1,0 |

As duas funções são puras, então a suíte mede os valores sem depender de quadro: gradiente em 0,0,
0,25, 0,56, 0,75 e 1,0; monotonia do topo até a parada do meio; e a vinheta no centro, nos quatro
cantos, no meio de cada borda e no ponto de um quarto.

A captura confirma o desenho na imagem de verdade, em `capturas/titulo.png` (1600x900, sha256
`cc31448b790f987a23ff1be1b3eff59c0efdeef0fffb766dceffabaca792a951`, 719.025 bytes):

| medida na imagem | valor |
|---|---|
| luminância média na faixa do alto (y 0 a 60, x 1040 a 1560) | 16,10 |
| mesma faixa no meio (y 420 a 480) | 34,92 |
| mesma faixa no pé (y 840 a 900) | 15,96 |
| luminância nos quatro cantos, em blocos de 64 px | 14,81 a 15,87 |
| luminância no centro, bloco de 64 px | 60,52 |
| coluna da borda esquerda contra coluna do centro, mesma faixa de y | 26,91 contra 58,75 |
| pixels âmbar na faixa da marca (x 480 a 1120, y 60 a 240) | 0 |
| caixa do desenho da marca, em pixels claros (luma acima de 90) | x 758 a 841, y 89 a 186: 84 por 98 px |

A leitura é a luma Rec.709 (`0,2126 R + 0,7152 G + 0,0722 B`) sobre os bytes do PNG; as colunas são
x 0 a 64 contra x 768 a 832 na faixa y 300 a 600; âmbar é `R > 190`, `G > 140` e `B < 120`.

O meio é 2,17 vezes mais claro que o alto e 2,19 vezes mais claro que o pé, contra 4,2 e 3,5 na
captura de 03/12: a diferença é a cortina a 0,74 no lugar de 0,30. Os cantos, com média de 15,10,
são 4,0 vezes mais escuros que o centro, o que é a vinheta. Âmbar na faixa da marca é **zero**,
porque a régua saiu e a marca é branca: era 3.516 em 03/12. O mundo 3D também varia de brilho,
então a leitura de pixel é confirmação de ordem de grandeza: o alfa exato é provado nas funções
puras, não na imagem.

A caixa da marca medida em 84 por 98 px não é erro de 2 px: o desenho de 96 px tem 83,84 px de
largura (raio × √3 + traço) e o traço de 5,28 px é centrado na linha do hexágono, então ele passa
meio traço acima e abaixo da caixa de 96 px. A prova de posição e de tamanho fica no `Rect2` do
layout e no nó; a imagem só confirma que o desenho está onde o layout mandou.

O fonte da própria tela é lido no teste, e ele não contém `TextureRect`, `Texture2D`, `.png`,
`.jpg`, `.webp` nem `res://assets`. Na árvore, os únicos `TextureRect` são os dois nós internos que
o `ScrollContainer` dos créditos cria para a barra de rolagem (nome começando por `@`), e nenhuma
textura deles vem de arquivo do projeto.

## A marca do jogo

`scripts/ui/marca.gd` (199 linhas) desenha o emblema: **dois hexágonos de ponta para cima, um
dentro do outro, cortados por um eixo vertical**. É a forma que o autor pediu sem palavra escrita.

| medida | 64 px | 96 px |
|---|---|---|
| traço (5,5% do lado, piso de 1 px) | 3,52 px | 5,28 px |
| raio do hexágono externo (lado ÷ 2 menos meio traço) | 30,24 px | 45,36 px |
| raio do hexágono interno (58% do externo) | 17,54 px | 26,31 px |
| largura total (raio × √3 + traço) | 55,90 px | 83,84 px |
| altura | 64,0 px | 96,0 px |

O traço é centrado na linha do hexágono, e é por isso que o raio do desenho é o lado menos meio
traço: sem isso a marca estouraria a caixa que o layout reserva para ela.

Os dois tamanhos são declarados em `TAMANHOS` (`marca.gd:39`) e usados na tela: 96 px no alto, em
`T.TEXTO` (branca, não âmbar), e 64 px no painel de créditos. Em 04/12/2026 saíram o tamanho de
128 px, que ficava ao lado da régua, e o de 256 px, que era marca d'água atrás do menu; a régua
também saiu da tela, e o desenho dela continua em `marca.gd` (ver "A régua", abaixo).

A marca não repete nenhuma das oito formas de líder de `scripts/ui/emblema.gd:27-36`. A prova conta
elementos, fechados, abertos, cheios e vértices de cada forma e compara:

| forma | elementos | fechados | abertos | cheios |
|---|---|---|---|---|
| losango_vazado | 1 | 1 | 0 | 0 |
| chevron_duplo | 2 | 0 | 2 | 0 |
| triangulo_duplo | 2 | 2 | 0 | 0 |
| cruz_grega | 1 | 1 | 0 | 1 |
| barra_e_ponto | 5 | 5 | 0 | 5 |
| estrela_de_quatro | 1 | 1 | 0 | 1 |
| circulo_cortado | 2 | 0 | 2 | 0 |
| roda_de_quatro | 6 | 1 | 5 | 1 |
| **marca do jogo** | **3** | **2** | **1** | **0** |

Nenhum emblema tem três elementos, e `emblema.validar("hexagono_duplo_eixo")` devolve `false`, o que
prova que o nome também não entrou no vocabulário dos líderes. A assinatura é medida do desenho
(`marca.gd:191-199`), não escrita à mão.

A **régua** continua desenhada pela mesma folha, com um vão no meio para a marca: 576 px de largura
em 1600x900, vão de 110,08 px, dois lados de 232,96 px e um tique vertical de 20,48 px de altura em
cada ponta. **Ela não aparece mais na tela de título**: em 04/12/2026 o autor mandou tirar a linha
âmbar que atravessava o alto, e nenhum nó da tela usa o modo `regua`. As duas funções continuam em
`marca.gd` e têm chamador: `regua()` (`marca.gd:114-141`) é chamada por `tools/teste_titulo.gd:132`,
que mede a geometria, e `desenhar_regua()` (`marca.gd:166-178`) é chamada pelo próprio `_draw()` da
marca (`marca.gd:62`), quando o modo é `regua`. O desenho existe e é medido, e nada na tela de
título o acende.

## A marca no alto, sem palavra escrita

A marca fica em 752, 90, com 96 por 96 px, no eixo da tela (`lado := minf(MARCA_DO_TOPO, w * 0,12)`),
em branco a 92% de alfa, e termina em y 186: o primeiro item começa 121,8 px abaixo dela. Até
04/12/2026 havia um nome escrito embaixo: `NomeDoJogo`, um `Label` de 54 px em y 202. O autor tirou
o nome e manteve o símbolo, que é o mesmo desenho que vai ser o ícone do executável. A prova agora
é de presença para o nó `Marca` (96 por 96, centro em x 800, centro em y 138) e de ausência para
`NomeDoJogo`, que não existe em nenhum estado da abertura.

Sem o nome, a tela tem cinco rótulos visíveis, que são os cinco itens do menu; o mais alto deles é
"Nova partida", em y 307,8. Na captura, a marca ocupa x 758 a 841 e y 89 a 186 em pixels claros.

## Os cinco itens

`ITENS_DO_MENU` (`titulo.gd:37`): **Nova partida, Continuar, Opções, Créditos, Sair**. Em 1600x900
a coluna tem 384 px de largura e fica centrada (começa em x 608), os itens medem 46,8 px de altura
com passo de 59,4 px. A largura é `clampf(w * 0,24, 320, 420)`. O bloco é centrado nos dois eixos:
a altura do conjunto é `passo * 4 + altura_botao` = 284,4 px, então o primeiro item começa em
y 307,8 e o quinto em y 545,4, terminando em 592,2, com 307,8 px sobrando em cima e embaixo. Antes
o topo era `h * 0,44` = 396, escolhido para abrir espaço ao nome embaixo da marca; sem o nome, o
topo passou a sair da conta da sobra e não de uma fração fixa. O texto de cada item é centralizado
dentro do botão.

| item | o que faz | como está provado |
|---|---|---|
| Nova partida | emite `pedido_nova`, e a cena monta a partida no meio da cortina | a suíte clica pelo sinal e mede que `jogo` só existe no oitavo quadro |
| Continuar | emite `pedido_continuar` e carrega `CAMINHO_SALVO` | com save o item habilita e o foco cai nele |
| Opções | abre a tela de Configurações do jogo, a mesma da partida, com os dez ajustes | `linhas_construidas()` igual a `CFG.chaves()`, e o passo do volume muda valor, aplica e grava |
| Créditos | abre painel com o texto dos créditos em RichTextLabel próprio | `texto_dos_creditos()` contém as quatro licenças e a data 03/12/2026 |
| Sair | emite `pedido_sair`, que a cena liga em `_menu_sair` | o sinal existe e está conectado em `main.gd:435` |

O **Continuar desabilitado** não escreve nada na tela: em 04/12/2026 o rótulo "sem partida salva"
que ficava ao lado do botão, em 536, 482,4, saiu junto com a régua e o rodapé. Sem save, o item fica
com o preenchimento mais escuro que os habilitados e o motivo vai para o `tooltip_text`; o texto é o
mesmo dos dois lugares, `sem partida salva`, e não nomeia arquivo, porque `user://partida.json` é
endereço interno e não texto de jogo. O caminho continua guardado no campo `caminho_do_salvo`
(`titulo.gd:99`), alimentado por `CAMINHO_SALVO` em `main.gd`, que é quem carrega de fato. O foco
pula para "Nova partida" em vez de parar num item que não responde. A prova monta as duas situações
e confere nos dois estados que `MotivoDoContinuar` não existe como nó: sem save, item apagado, motivo
no tooltip e foco em "Nova partida"; com save, item habilitado, tooltip vazio e foco em "Continuar".

Os créditos da tela são texto próprio (`CREDITOS_TEXTO`, `titulo.gd:69-93`), não leitura de
`CREDITOS.md` em tempo de execução: arquivo lido em tempo de execução é o tipo de prova que quebra
quando o executável é exportado. O texto da tela credita autor, versão, licença e link de origem,
e não mostra caminho de arquivo: `assets/ui/fontes/Inter-Variable.ttf` fica só no `CREDITOS.md` do
repositório, que é documento de licença, e não no painel. O teste
confere que o texto da tela e o `CREDITOS.md` do repositório contam a mesma história, com Inter
4.001, Source Serif 4 4.004, SIL OFL 1.1, o link `github.com/google/fonts/tree/main/ofl/inter` e a
linha de 03/12/2026, e confere que nenhum dos dois tem travessão.

## Opções, que agora são as Configurações do jogo

Até 06/12/2026 o item **Opções** abria um painel de 960 por 660 px com um único botão, "Alternar
tela cheia", e um parágrafo que listava o que não existia: som e música, idioma, remapeamento de
teclas, escala de texto e qualidade gráfica. O dono do projeto leu o parágrafo pelo que ele era, uma
promessa não cumprida ("Lembro de ter te pedido para que Opções tivessem configurações reais como som
e gráfico"), e o texto ainda argumentava contra si mesmo: opção que não faz nada é pior do que opção
que não existe, então listar as cinco era o pior dos três arranjos.

O que existia de verdade estava do outro lado do jogo: a tela de **Configurações** da partida
(`scripts/ui/configuracoes.gd`, 483 linhas) lê a tabela única de ajustes (`scripts/ui/config.gd`,
dez linhas em três grupos), aplica pelo `main.gd` e grava em `user://config.cfg`. O título agora monta
**essa** tela, e não uma segunda parecida. A prova de que é a mesma é a contagem: `linhas_construidas()`
devolve 10 nos dois lugares, e `chaves_da_tela()` devolve exatamente `CFG.chaves()`.

| o que o jogador faz no título | o que acontece por baixo |
|---|---|
| abre Opções | `titulo.gd` monta `configuracoes.gd`, `main.gd` entrega o objeto `config` em `definir_config()` antes de `montar()` |
| aperta o + ou o − de uma linha | `configuracoes.gd:passo()` muda o valor, redesenha a linha e emite `alterado(chave, valor)` |
| o título recebe `alterado` | emite `pedido_configuracao(chave, valor)` e depois `pedido_som("clique")`, nesta ordem, para o clique soar no volume novo |
| o main recebe o pedido | `_ao_mudar_configuracao()`, que já era o da partida, aplica a chave, salva o arquivo inteiro e toca o som |
| fecha com Esc, com o Voltar da tela ou clicando fora | `fechar_opcoes()` esconde a tela, devolve a coluna do menu e põe o foco de volta em Opções |

A carta mede 1092 por 396 px e fica em 254, 252 (metade de 1600 e de 900 menos metade da carta, com
arredondamento), medida na prova e não no olho. As três colunas são Som, Tela e Gráficos, com 46 px
de passo de linha e alvos de 32 px de altura, acima do mínimo de 32 px que a suíte de acessibilidade
recusa. A tela cheia deixou de ser um botão solto e virou a linha `tela_modo`, com três valores:
janela, cheia e sem borda.

Nada de novo foi inventado para o título. O painel antigo perdeu o `TEXTO_DAS_OPCOES`, o
`texto_das_opcoes()`, o `atualizar_tela_cheia()` e o sinal `pedido_tela_cheia()`, e o `main.gd`
perdeu o `_titulo_tela_cheia()` e o `_menu_tela_cheia()`, que só existiam para ele. Onde havia um
botão com estado que só o título conhecia, passou a existir uma linha lida do arquivo.

## O rodapé e a dica, que saíram

Até 04/12/2026 o pé da tela tinha duas linhas de texto: `texto_do_rodape()`, que montava
`"v%s  ·  build %s"` com `application/config/version` e `application/config/build` do
`ProjectSettings` e caía para a data do sistema, e a dica de teclado "Setas escolhem · Enter confirma
· Esc volta". O autor mandou tirar as duas: número de versão e linha de atalho são informação de
ofício, não de jogo, e ninguém abre um jogo para ler o próprio build. As duas funções e os dois nós
saíram de `titulo.gd`; a HUD mantém a sua `texto_da_versao()` (`hud.gd:3059-3064`), que devolve o número
e não o escreve na tela desde a mesma data. A suíte prova a ausência por nó (`Rodape` e `Dica` nulos)
e por texto: nenhum
rótulo visível contém "build", começa por "v1." ou contém "Setas escolhem".

## A transição de 240 ms

`TRANSICAO_S := 0.24` (`titulo.gd:45`) e `duracao_da_transicao_ms()` devolve 240. A cortina é um
`ColorRect` filho da raiz da tela, não do conteúdo, e o alfa é triangular:
`1 - abs(2p - 1)` (`alfa_da_transicao`, `titulo.gd:581-582`). Ela sobe até 1 na metade e volta a 0
no fim.

| quadro a 60 Hz | tempo | progresso | alfa da cortina | o que acontece |
|---|---|---|---|---|
| 7 | 116,7 ms | 0,486 | 0,972 | o título ainda cobre a cena, sem partida |
| 8 | 133,3 ms | 0,556 | 0,889 | a partida é montada e o título sai da frente |
| 15 | 250,0 ms | 1,0 | 0,0 | a cortina fecha e a tela de título é descartada |

O meio da transição cai entre o sétimo e o oitavo quadro, com a cortina em 0,93 de alfa: a troca de
cena acontece tapada. A partida é montada pela callback do meio e a tela é descartada pela callback do
fim, as duas passadas em `_transicao_para_a_partida()` (`main.gd:450-462`), que chama
`_fechar_tela_de_titulo()` (`main.gd:465-474`). A prova avança a transição quadro a quadro
com `avancar_transicao(1/60)` e mede: `jogo == null` no sétimo quadro, `jogo != null` no oitavo,
`transicao_em_curso()` falso no décimo quinto.

## O menu da HUD, que é a pausa

O jogo não tem tela de pausa separada. A pausa é o menu da HUD, no `CanvasLayer` 1
(`tools/teste_titulo.gd:713`), com seis itens (`tools/teste_titulo.gd:711-712`): Continuar, Salvar,
Carregar jogo salvo, Opções, Menu principal e Sair. A tela de pausa antiga, que era uma segunda
instância da folha do título com `modo = "pausa"` na camada 7 e dois itens, saiu em 04/12/2026, e
`tools/teste_titulo.gd:703-704` registra que ela não existe mais: o que a suíte prova hoje é que o
Esc abre o menu da HUD (`tools/teste_titulo.gd:705-706`) e que o Esc de novo o fecha
(`tools/teste_titulo.gd:716-717`).

| tecla | com peça, painel ou menu aberto | sem nada aberto |
|---|---|---|
| Esc | fecha o painel da frente (`main.gd:2601-2610`), solta a peça selecionada (`main.gd:2611-2614`) ou fecha o menu da HUD (`main.gd:2467-2481`) | abre o menu da HUD (`main.gd:2615-2616`) |
| F10 | abre o menu da HUD (`main.gd:2582-2584`) | idem |

O F10 continua abrindo o menu da HUD porque a **dica da barra da HUD** promete "F10 menu" (a dica
do título saiu em 04/12/2026; a da barra é outra e ficou). O `_process` da cena tem duas saídas
novas: no título só a deriva roda (`main.gd:2163-2166`), e com a lista de salvamentos aberta o mapa
para (`main.gd:2167-2170`). O menu da HUD não para o mapa: ele só tira a entrada do jogo do caminho
(`main.gd:2467-2481`).

## O que mudou em main.gd

| faixa | o que entrou |
|---|---|
| `main.gd:154-160` | `SEMENTE_DA_ABERTURA`, `DERIVA_AMPLITUDE`, `DERIVA_PERIODO` e `DISTANCIA_DA_ABERTURA` |
| `main.gd:162-169` | `tela_de_titulo`, `_no_titulo`, `_mundo_de_abertura`, `_deriva_ativa`, `_deriva_t` e `_centro_da_deriva` |
| `main.gd:192` | `titulo_na_captura` |
| `main.gd:311-321` | os argumentos `--titulo`, `--opcoes` e `--creditos` |
| `main.gd:330-341` | a escolha entre abrir no título e abrir na partida, com o relógio parado na captura |
| `main.gd:357-374` | `_montar_partida(automatica)`, que antes era o corpo do `_ready` |
| `main.gd:377-400` | montar e limpar o mundo de abertura |
| `main.gd:413-439` | `_montar_tela_de_titulo()`, com `definir_config(config)` antes de `montar()` e as ligações de `pedido_configuracao` e `pedido_som` |
| `main.gd:442-447` | os pedidos de nova partida e de continuar |
| `main.gd:450-462` | `_transicao_para_a_partida()` |
| `main.gd:465-474` | `_fechar_tela_de_titulo()` |
| `main.gd:477-483` | `definir_config()` e as portas de sinal do título, que reaproveitam `_ao_mudar_configuracao()` e `_som_pedido()` |
| `main.gd:486-507` | a deriva da abertura, com o congelamento na captura, e `deriva_em()` |
| `main.gd:582-599` | o parâmetro `para_abertura` de `_setup_grid()` |
| `main.gd:2163-2170` | as saídas de `_process` no título e com a lista de salvamentos aberta |
| `main.gd:2450-2466` | `_unhandled_input` no título, com a lista aberta e na tela de partida nova |
| `main.gd:2467-2481` | o menu da HUD, que fecha com Esc, Enter e F10 |
| `main.gd:2595-2616` | o Esc que solta a peça selecionada e, sem seleção nem painel, abre o menu da HUD |
| `main.gd:3431-3444` | `_frame_do_titulo()`, a captura |

Nada em `scripts/hud.gd`, `scripts/ui/tokens.gd`, `scripts/ui/escala.gd`, `scripts/camera_rig.gd`,
`shaders/terreno.gdshader` nem em `project.godot` foi tocado. A API pública da HUD que o `main.gd` e
as suítes usam (`menu_em_exibicao()`, `mostrar_menu(tem_salvo)`, `esconder_menu()`,
`botao_do_menu_com_foco()`, `lista_do_menu()`, `partida_nova_em_exibicao()` e o resto) continua
igual, e a bateria inteira passa por cima dela.

## O que ficou de fora

| ficou de fora | por quê |
|---|---|
| idioma | a interface é uma só, em português; traduzir é trabalho de conteúdo, não desta rodada |
| remapeamento de teclas | mexe no `_unhandled_input` inteiro e na suíte de acessibilidade, que fixa as teclas de hoje |
| carregar outro save pelo título | o título tem só "Continuar", que abre `CAMINHO_SALVO`; a lista de salvamentos continua sendo F9 dentro da partida |
| créditos no menu da HUD | o menu da HUD é o de partida, com seis itens e nenhum de créditos; crédito é texto de abertura e fica na tela de título |
| versão e build no executável | saiu da tela em 04/12/2026 junto com o rodapé; o `project.godot` continua com 1.0.0 e 2026.12.02, e o número só é devolvido por `texto_da_versao()` (`hud.gd:3059-3064`), que também não o escreve |
| aplicar as duas fontes do repositório | os `.ttf` continuam sem `.import` versionado e nenhum script os carrega; fica para quem abrir o projeto no editor e versionar os dois `.import` |

## Provas

| prova | comando | total |
|---|---|---|
| suíte da tela de título | `Godot --headless --path . --script res://tools/teste_titulo.gd --quit` | **252 provas, 0 falhas** |
| autoteste com janela | `Godot --path . --autotest` | **673 provas, 0 falhas, "AUTOTEST OK"** |
| bateria inteira | `cmd /c rodar_testes.cmd` | **27 suítes, 0 falhas**; a contagem de cada suíte sai na linha `provas:` da própria suíte |

A suíte tem 252 provas e roda inteira dentro de um quadro, como as outras vinte e seis: o `--quit` do
Godot sai depois da primeira iteração, então nada que dependa de tempo real sobreviveria. O que
precisaria de tempo é medido em chamada direta: a transição avança por `avancar_transicao()`, a
deriva por `deriva_em()`, e a montagem da partida acontece na callback do meio da cortina.

As famílias de prova são quatro:

1. **geometria**: marca nos dois tamanhos em uso (64 e 96), geometria da régua, que a tela não
   desenha, e assinatura distinta dos oito emblemas;
2. **fundo**: alfas do gradiente e da vinheta em pontos escolhidos, monotonia, travas nas pontas, e
   ausência de textura no fonte e na árvore;
3. **tela**: cinco itens centrados nos dois eixos, marca de 96 px no alto e centrada, ausência por nó
   do nome do jogo, da régua, da marca d'água, do motivo, do rodapé e da dica, cinco textos no total,
   Continuar apagado sem save e habilitado com save, créditos sem caminho de fonte, opções e layout de
   1600x900;
4. **cena**: abertura sem jogo, HUD, névoa ou fronteira, semente fixa igual casa por casa, deriva
   sem salto, deriva congelada em t = 0 no modo captura, partida nascendo no oitavo quadro, Esc
   soltando a peça selecionada sem abrir o menu, Esc abrindo o menu da HUD sem seleção e Esc de novo
   fechando o menu, e F10 abrindo o menu da HUD.

A captura sai por `--titulo --shot=capturas/titulo.png` e imprime
`captura: capturas/titulo.png erro=0 tamanho=1600x900`. O tamanho sai de `get_viewport_rect().size`,
não de um 1600 fixo: numa janela maior a imagem cresce junto, porque o projeto usa
`canvas_items` com `aspect="expand"`. O modo captura chama `mostrar_sem_salvamento(CAMINHO_SALVO)`
(`main.gd:426`), então o "Continuar" aparece apagado em qualquer máquina, mesmo na que tenha
save, e o motivo fica só no tooltip, sem caminho de arquivo.

A captura é determinística, e isso foi uma correção: três capturas seguidas chegaram a diferir em
10,9% dos pixels, com delta máximo 37, porque a deriva da câmera corria com o relógio real. No modo
captura a deriva fica parada em t = 0 (`main.gd:489-494`) e o relógio do motor fica em zero
(`Engine.time_scale = 0.0`, `main.gd:339`), o que para junto o `TIME` que anima a água em
`shaders/terreno.gdshader` (o shader não foi alterado; quem para é o relógio do motor); a espera de
1,2 s antes da foto ignora esse `time_scale` de propósito (`main.gd:3439`), para a fonte e o `_draw`
assentarem. Fora da captura, deriva e relógio correm normal. Três capturas em 04/12/2026 depois da
revisão, `build/titulo-logo.png` e `build/titulo-frio-{1,2}.png` (pasta gerada, fora do
versionamento), deram **0 pixel de diferença**, delta máximo 0 e o mesmo sha256,
`cc31448b790f987a23ff1be1b3eff59c0efdeef0fffb766dceffabaca792a951`, com 719.025 bytes cada. É esse
o arquivo de `capturas/titulo.png`, que é o que está no repositório.

A tela de Configurações aberta pelo título tem captura própria: `--opcoes --shot=capturas/opcoes-do-titulo.png`
imprime `captura: capturas/opcoes-do-titulo.png erro=0 tamanho=1600x900`, e o arquivo do repositório
tem 134.813 bytes, com a carta em 254, 252 medindo 1092 por 396 e as dez linhas em três colunas.

