# Tela de título

Rodada 46. O sintoma relatado pelo autor: o "menu inicial" do jogo não era uma tela, era uma
sobreposição em cima de uma partida já montada. Atrás do menu apareciam a névoa, a barra de turno,
o cartão de unidade e as três mensagens do tutorial, porque `_ready` montava a partida inteira e o
menu era só mais uma camada por cima dela. Abrir o jogo custava uma partida que ninguém tinha
pedido.

Duas decisões do autor fecharam o desenho: **abertura sem nome escrito** (nenhum logotipo de
palavra no alto, só a marca e a régua) e **mundo 3D com vinheta e marca por cima**.

## O que a tela é

Uma tela de verdade, com cena própria, que não conhece a partida: `scripts/ui/titulo.gd` (862
linhas) é um `Control` numa `CanvasLayer` de camada 6, sobre um mundo 3D de semente fixa que
existe só para ela. A partida nasce quando o jogador escolhe "Nova partida" ou "Continuar", e
nasce no meio de uma cortina de 240 ms.

| peça | arquivo:linha | o que faz |
|---|---|---|
| abertura sem partida | `scripts/main.gd:289-304` | `abre_no_titulo` decide entre `_montar_tela_de_titulo()` e `_montar_partida()`. As provas, a captura antiga e o `--menu` continuam abrindo a partida direto |
| tela de título | `scripts/main.gd:366-386` | cria o `Control`, a camada 6, chama `montar()` e `mostrar()`, e liga os cinco sinais |
| mundo de abertura | `scripts/main.gd:340-347` | `_montar_mundo_de_abertura()` liga `_mundo_de_abertura`, chama `_setup_grid(true)` e guarda o centro da deriva |
| grade e câmera da abertura | `scripts/main.gd:550-567` | com `para_abertura`, a semente é `SEMENTE_DA_ABERTURA` (linha 556) e a câmera fica a `DISTANCIA_DA_ABERTURA` (linha 567) |
| limpeza da abertura | `scripts/main.gd:350-363` | `remove_child` mais `queue_free` na grade e no rig antes de os da partida entrarem, senão o nó da partida nasceria como "Grade2" |
| descarte da tela | `scripts/main.gd:411-420` | `_fechar_tela_de_titulo()` anula a referência e manda a camada embora |

O que **não** existe atrás da tela, provado por ausência e não por `visible == false`, em
`tools/teste_titulo.gd`: `cena.jogo == null`, `cena.hud == null`, `cena.nevoa == null`,
`cena.fronteira == null`, nenhum texto visível com "Turno" e a lista de `CanvasLayer` da cena é
exatamente `[6]`. Com a partida montada, depois da cortina, a mesma prova passa a achar a barra de
turno: o teste não é um "não achei" cego.

## Semente fixa e deriva da câmera

O mundo da abertura é o mesmo mapa em toda máquina: semente `20261203` (`main.gd:153`), grade de
34 por 24, câmera a 30 unidades (`main.gd:159`). A prova gera a grade de novo com a mesma semente e
compara casa por casa o tipo e o nível das 816 casas: igual. Com `20261204`, diferente. Sem isso a
"semente fixa" seria só um comentário.

A câmera não corta: ela anda. Só o `target` do rig se move, e o rig continua fazendo o lerp de
sempre, então não há salto de enquadramento.

| medida | valor |
|---|---|
| amplitude | 3,6 unidades no eixo x do mundo e 2,4 no eixo z (`main.gd:157`) |
| períodos | 74 s e 101,4 s (`main.gd:158`), primos entre si o bastante para o desenho não repetir |
| deslocamento em t = 0 | exatamente zero: as duas componentes são seno (`main.gd:472-475`) |
| velocidade de pico por eixo | 3,6 × 2π / 74 = 0,3057 unidade por segundo; 2,4 × 2π / 101,4 = 0,1487 |
| velocidade resultante de pico | 0,33993 unidade por segundo |
| passo por quadro a 60 Hz | 0,0057 unidade, ou 0,19% da distância da câmera |

Em 74 s a câmera percorre 7,2 unidades no eixo x, com a câmera a 30 de distância: é deriva de
fundo, não movimento de jogo.

## Fundo desenhado em código

Nada de textura pintada, nada de imagem: `_draw()` e as duas funções que ele chama
(`titulo.gd:796-862`) pintam o gradiente e a vinheta com `draw_rect` e `draw_polygon`, em cima do
mundo 3D e atrás do conteúdo.

O gradiente é vertical, em 72 bandas de 12,5 px em 900 px de altura (`BANDAS_DO_GRADIENTE`,
`titulo.gd:56`), sobre a cor de fundo `Color(0.043, 0.055, 0.071)`, que em 8 bits é `#0B0E12`.

| posição | alfa | leitura |
|---|---|---|
| topo (0,0) | 0,92 | o alto fica quase fechado, e é onde a marca e a régua vivem |
| parada do meio (0,56) | 0,30 | o meio abre, para o mundo aparecer atrás do menu |
| pé (1,0) | 0,96 | o pé fecha de novo, segurando o rodapé |

A curva interpola linearmente entre as três paradas e **trava nas pontas**: `alfa_do_gradiente(-1)`
devolve 0,92 e `alfa_do_gradiente(2)` devolve 0,96, em vez de extrapolar (`titulo.gd:849-856`).

A vinheta é radial, em 48 por 27 células (`CELULAS_DA_VINHETA`, `titulo.gd:57`), o que dá células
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

A captura confirma o desenho na imagem de verdade, em `capturas/titulo.png`:

| medida na imagem | valor |
|---|---|
| luminância média na faixa do alto (y 0 a 60, x 1040 a 1560) | 16,86 |
| mesma faixa no meio (y 420 a 480) | 71,26 |
| mesma faixa no pé (y 840 a 900) | 20,38 |
| luminância nos quatro cantos, em blocos de 64 px | 15,23 a 16,61 |
| luminância no centro, bloco de 64 px | 79,12 |
| coluna da borda esquerda contra coluna do centro, mesma faixa de y | 48,13 contra 68,69 |
| pixels âmbar na faixa da marca (x 480 a 1120, y 60 a 240) | 3.516 |

A leitura é a luma Rec.709 (`0,2126 R + 0,7152 G + 0,0722 B`) sobre os bytes do PNG; as colunas são
x 0 a 64 contra x 768 a 832 na faixa y 300 a 600; âmbar é `R > 190`, `G > 140` e `B < 120`, o que
pega o metal da marca e da régua.

O meio é 4,2 vezes mais claro que o alto e 3,5 vezes mais claro que o pé, o que é a assinatura de
0,92 / 0,30 / 0,96; os cantos, com média de 15,78, são 5,0 vezes mais escuros que o centro, o que é
a vinheta. O mundo 3D também varia de brilho, então a leitura de pixel é confirmação de ordem de
grandeza: o alfa exato é provado nas funções puras, não na imagem.

O fonte da própria tela é lido no teste, e ele não contém `TextureRect`, `Texture2D`, `.png`,
`.jpg`, `.webp` nem `res://assets`. Na árvore, os únicos `TextureRect` são os dois nós internos que
o `ScrollContainer` dos créditos cria para a barra de rolagem (nome começando por `@`), e nenhuma
textura deles vem de arquivo do projeto.

## A marca do jogo

`scripts/ui/marca.gd` (199 linhas) desenha o emblema: **dois hexágonos de ponta para cima, um
dentro do outro, cortados por um eixo vertical**. É a forma que o autor pediu sem palavra escrita.

| medida | 64 px | 128 px | 256 px |
|---|---|---|---|
| traço (5,5% do lado, piso de 1 px) | 3,52 px | 7,04 px | 14,08 px |
| raio do hexágono externo (lado ÷ 2 menos meio traço) | 30,24 px | 60,48 px | 120,96 px |
| raio do hexágono interno (58% do externo) | 17,54 px | 35,08 px | 70,16 px |
| largura total (raio × √3 + traço) | 55,90 px | 111,79 px | 223,59 px |
| altura | 64,0 px | 128,0 px | 256,0 px |

O traço é centrado na linha do hexágono, e é por isso que o raio do desenho é o lado menos meio
traço: sem isso a marca estouraria a caixa que o layout reserva para ela.

Os três tamanhos são declarados em `TAMANHOS` (`marca.gd:39`) e usados na tela: 128 px no alto, ao
lado da régua (`marca.gd:114-137`); 256 px como marca d'água discreta no fundo, com alfa 0,12,
centrada em 1184, 495; e 64 px no painel de créditos.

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

A **régua** é desenhada pela mesma folha, com um vão no meio para a marca: 576 px de largura em
1600x900, vão de 110,08 px (86% do lado da marca), dois lados de 232,96 px e um tique vertical de
20,48 px de altura em cada ponta. Na tela ela fica em 512, 93,5, com 576 por 128 px, então o centro
da régua cai em y 157,5 e a marca de 128 px encaixa no vão sem tocar nos lados.

## Os cinco itens

`ITENS_DO_MENU` (`titulo.gd:42`): **Nova partida, Continuar, Opções, Créditos, Sair**. Em 1600x900
a coluna tem margem de 88 px, 416 px de largura, itens de 46,8 px de altura e passo de 59,4 px; o
primeiro começa em y 423 e o quinto em y 660,6.

| item | o que faz | como está provado |
|---|---|---|
| Nova partida | emite `pedido_nova`, e a cena monta a partida no meio da cortina | a suíte clica pelo sinal e mede que `jogo` só existe no oitavo quadro |
| Continuar | emite `pedido_continuar` e carrega `CAMINHO_SALVO` | com save o item habilita e o foco cai nele |
| Opções | abre painel próprio com a tela cheia e o que ficou de fora | `texto_das_opcoes()` contém "Tela cheia" e "Ficaram de fora" |
| Créditos | abre painel com o texto dos créditos em RichTextLabel próprio | `texto_dos_creditos()` contém as quatro licenças e a data 03/12/2026 |
| Sair | emite `pedido_sair`, que a cena liga em `_menu_sair` | o sinal existe e está conectado em `main.gd:384` |

O **Continuar desabilitado** não é um botão morto e mudo: quando não há save, o item fica
desabilitado **e** o motivo aparece escrito ao lado, na mesma linha, em 536, 482,4, com 480 por
46,8 px: `sem partida salva`. O rótulo não nomeia arquivo, porque `user://partida.json` é endereço
interno de arquivo e não texto de jogo. O caminho continua guardado no campo `caminho_do_salvo`
(`titulo.gd:105`), alimentado por `CAMINHO_SALVO` em `main.gd`, que é quem carrega de fato; a prova
confere o campo separado e confere que o rótulo visível não tem `user://` nem barra. O mesmo texto
vai para o `tooltip_text` do botão, e o foco pula para "Nova partida" em vez de parar num item que
não responde. A prova monta as duas situações: sem save, motivo escrito e foco em "Nova partida";
com save, item habilitado, motivo vazio e foco em "Continuar".

Os créditos da tela são texto próprio (`CREDITOS_TEXTO`, `titulo.gd:76-99`), não leitura de
`CREDITOS.md` em tempo de execução: arquivo lido em tempo de execução é o tipo de prova que quebra
quando o executável é exportado. O texto da tela credita autor, versão, licença e link de origem,
e não mostra caminho de arquivo: `assets/ui/fontes/Inter-Variable.ttf` fica só no `CREDITOS.md` do
repositório, que é documento de licença, e não no painel. O teste
confere que o texto da tela e o `CREDITOS.md` do repositório contam a mesma história, com Inter
4.001, Source Serif 4 4.004, SIL OFL 1.1, o link `github.com/google/fonts/tree/main/ofl/inter` e a
linha de 03/12/2026, e confere que nenhum dos dois tem travessão.

## Rodapé

`texto_do_rodape()` (`titulo.gd:421-423`) monta `"v%s  ·  build %s"` com
`application/config/version` e `application/config/build` do `ProjectSettings`, e cai para a data
do sistema quando o build não está definido, como `texto_da_versao()` da HUD. Hoje sai
`v1.0.0  ·  build 2026.12.02`, em y 844,2, à esquerda; a dica de teclado fica à direita, na mesma
linha.

## A transição de 240 ms

`TRANSICAO_S := 0.24` (`titulo.gd:52`) e `duracao_da_transicao_ms()` devolve 240. A cortina é um
`ColorRect` filho da raiz da tela, não do conteúdo, e o alfa é triangular:
`1 - abs(2p - 1)` (`alfa_da_transicao`, `titulo.gd:640-645`). Ela sobe até 1 na metade e volta a 0
no fim.

| quadro a 60 Hz | tempo | progresso | alfa da cortina | o que acontece |
|---|---|---|---|---|
| 7 | 116,7 ms | 0,486 | 0,972 | o título ainda cobre a cena, sem partida |
| 8 | 133,3 ms | 0,556 | 0,889 | a partida é montada e o título sai da frente |
| 15 | 250,0 ms | 1,0 | 0,0 | a cortina fecha e a tela de título é descartada |

O meio da transição cai entre o sétimo e o oitavo quadro, com a cortina em 0,93 de alfa: a troca de
cena acontece tapada. A partida é montada pela callback do meio (`main.gd:396-409`), e a tela é
descartada pela callback do fim (`main.gd:411-420`). A prova avança a transição quadro a quadro
com `avancar_transicao(1/60)` e mede: `jogo == null` no sétimo quadro, `jogo != null` no oitavo,
`transicao_em_curso()` falso no décimo quinto.

## O menu de pausa

A pausa é uma segunda instância da mesma folha, com `modo = "pausa"` (`titulo.gd:280-309`), na
camada 7 (`main.gd:432-446`). Ela não é a tela de título: não tem marca grande, não tem régua, não
tem créditos nem opções, e os itens são só **Continuar** e **Sair do jogo**, num cartão de 480 por
225,6 px centrado em 560, 337.

| tecla | com a pausa fechada | com a pausa aberta |
|---|---|---|
| Esc | solta a peça ou a cidade selecionada, sem abrir a pausa (`main.gd:2542-2545`); sem seleção e sem painel da HUD na frente, abre a pausa (`main.gd:2546-2547`) | fecha a pausa e volta ao jogo (`main.gd:2383-2393`) |
| F10 | abre o menu da HUD, como sempre | fecha a pausa e abre o menu da HUD |

O F10 continua abrindo o menu da HUD porque a suíte de acessibilidade promete "F10 menu" na dica e
as provas antigas dependem disso. O `_process` da cena tem duas saídas novas: no título só a deriva
roda (`main.gd:2061-2065`), e com a pausa aberta o mapa para de verdade (`main.gd:2066-2068`).

## O que mudou em main.gd

| faixa | o que entrou |
|---|---|
| `main.gd:153-159` | `SEMENTE_DA_ABERTURA`, `DERIVA_AMPLITUDE`, `DERIVA_PERIODO` e `DISTANCIA_DA_ABERTURA` |
| `main.gd:161-169` | `tela_de_titulo`, `pausa`, `_no_titulo`, `_mundo_de_abertura`, `_deriva_ativa`, `_deriva_t`, `_centro_da_deriva` |
| `main.gd:189` | `titulo_na_captura` |
| `main.gd:282-284` | o argumento `--titulo` |
| `main.gd:289-304` | a escolha entre abrir no título e abrir na partida, com o relógio parado na captura |
| `main.gd:320-338` | `_montar_partida(automatica)`, que antes era o corpo do `_ready` |
| `main.gd:340-363` | montar e limpar o mundo de abertura |
| `main.gd:366-386` | `_montar_tela_de_titulo()` |
| `main.gd:388-394` | os pedidos de nova partida e de continuar |
| `main.gd:396-409` | `_transicao_para_a_partida()` |
| `main.gd:411-420` | `_fechar_tela_de_titulo()` |
| `main.gd:423-429` | `_titulo_tela_cheia()`, que reaproveita `_menu_tela_cheia()` |
| `main.gd:432-451` | abrir e fechar a pausa |
| `main.gd:454-475` | a deriva da abertura, com o congelamento na captura, e `deriva_em()` |
| `main.gd:550-567` | o parâmetro `para_abertura` de `_setup_grid()` |
| `main.gd:2061-2068` | as saídas de `_process` no título e na pausa |
| `main.gd:2378-2393` | `_unhandled_input` no título e com a pausa aberta |
| `main.gd:2526-2547` | o Esc que solta a peça selecionada e, sem seleção nem painel, abre a pausa |
| `main.gd:3269-3281` | `_frame_do_titulo()`, a captura |

Nada em `scripts/hud.gd`, `scripts/ui/tokens.gd`, `scripts/ui/escala.gd`, `scripts/camera_rig.gd`,
`shaders/terreno.gdshader` nem em `project.godot` foi tocado. A API pública da HUD que o `main.gd` e
as suítes usam (`menu_em_exibicao()`, `mostrar_menu(tem_salvo)`, `esconder_menu()`,
`botao_do_menu_com_foco()`, `lista_do_menu()`, `partida_nova_em_exibicao()` e o resto) continua
igual, e a bateria inteira passa por cima dela.

## O que ficou de fora

| ficou de fora | por quê |
|---|---|
| som e música | não existe sistema de áudio no projeto; a opção está escrita no painel de opções em vez de virar botão que não faz nada |
| idioma | a interface é uma só, em português; traduzir é trabalho de conteúdo, não desta rodada |
| remapeamento de teclas | mexe no `_unhandled_input` inteiro e na suíte de acessibilidade, que fixa as teclas de hoje |
| escala de texto e qualidade gráfica | `escala.gd` e o rig estão fora do escopo desta tarefa, e as duas opções mexem neles |
| carregar outro save pelo título | o título tem só "Continuar", que abre `CAMINHO_SALVO`; a lista de salvamentos continua sendo F9 dentro da partida |
| créditos dentro da pausa | a pausa é curta de propósito, com dois itens; créditos ficam no título |
| versão e build no executável | o rodapé lê `ProjectSettings`, e o `project.godot` não é meu para mexer; o valor de hoje é 1.0.0 e 2026.12.02 |
| aplicar as duas fontes do repositório | os `.ttf` continuam sem `.import` versionado e nenhum script os carrega; fica para quem abrir o projeto no editor e versionar os dois `.import` |

## Provas

| prova | comando | total |
|---|---|---|
| suíte da tela de título | `Godot --headless --path . --script res://tools/teste_titulo.gd --quit` | **246 provas, 0 falhas** |
| autoteste com janela | `Godot --path . --autotest` | **548 provas, 0 falhas, "AUTOTEST OK"**, igual ao de antes |
| bateria inteira | `cmd /c rodar_testes.cmd` | **20 suítes, 4.076 provas, 0 falhas**; eram 19 suítes e 3.830 provas antes desta tarefa |

A suíte tem 246 provas e roda inteira dentro de um quadro, como as outras dezenove: o `--quit` do
Godot sai depois da primeira iteração, então nada que dependa de tempo real sobreviveria. O que
precisaria de tempo é medido em chamada direta: a transição avança por `avancar_transicao()`, a
deriva por `deriva_em()`, e a montagem da partida acontece na callback do meio da cortina.

As famílias de prova são quatro:

1. **geometria**: marca nos três tamanhos, régua, assinatura distinta dos oito emblemas;
2. **fundo**: alfas do gradiente e da vinheta em pontos escolhidos, monotonia, travas nas pontas, e
   ausência de textura no fonte e na árvore;
3. **tela**: cinco itens, motivo escrito do Continuar sem caminho de arquivo, foco, rodapé,
   créditos sem caminho de fonte, opções, layout de 1600x900, pausa com dois itens e cartão
   centrado;
4. **cena**: abertura sem jogo, HUD, névoa ou fronteira, semente fixa igual casa por casa, deriva
   sem salto, deriva congelada em t = 0 no modo captura, partida nascendo no oitavo quadro, Esc
   soltando a peça selecionada sem abrir a pausa, Esc abrindo a pausa sem seleção e fechando a
   pausa aberta, F10 abrindo o menu da HUD.

A captura sai por `--titulo --shot=capturas/titulo.png` e imprime
`captura: capturas/titulo.png erro=0 tamanho=1600x900`. O tamanho sai de `get_viewport_rect().size`,
não de um 1600 fixo: numa janela maior a imagem cresce junto, porque o projeto usa
`canvas_items` com `aspect="expand"`. O modo captura chama `mostrar_sem_salvamento(CAMINHO_SALVO)`
(`main.gd:378-380`), então o motivo do Continuar aparece sempre, mesmo numa máquina que tenha
save, e aparece como `sem partida salva`, sem caminho de arquivo.

A captura é determinística, e isso foi uma correção: três capturas seguidas chegaram a diferir em
10,9% dos pixels, com delta máximo 37, porque a deriva da câmera corria com o relógio real. No modo
captura a deriva fica parada em t = 0 (`main.gd:454-462`) e o relógio do motor fica em zero
(`Engine.time_scale = 0.0`, `main.gd:302`), o que para junto o `TIME` que anima a água em
`shaders/terreno.gdshader` (o shader não foi alterado; quem para é o relógio do motor); a espera de
1,2 s antes da foto ignora esse `time_scale` de propósito (`main.gd:3276`), para a fonte e o `_draw`
assentarem. Fora da captura, deriva e relógio correm
normal. Três capturas em `build/titulo-frio-{1,2,3}.png` deram `ImageChops.difference` de 0 pixel,
delta máximo 0 e o mesmo sha256, `279d8c0b2bbe4d52b96c3345ea2403634adc240ee9fc1b2f92ca7da2382716a3`,
com 1.047.366 bytes cada. É esse o arquivo de `capturas/titulo.png`.
