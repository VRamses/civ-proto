# Linguagem visual: três direções para escolher pelo olho

O pedido foi três direções de linguagem visual para o dono escolher olhando, não lendo tabela. A
imagem que decide é `capturas/paleta-comparacao.png`: as três telas de diplomacia em 1600 x 900
exatos, uma sobre a outra, com uma faixa de rótulo entre elas. Este documento é o que a imagem não
diz: o que cada direção promete, quanto ela mede em contraste e o que ela custa.

O resultado, adiantado: os 21 pares de cor que o HUD usa foram medidos nas três direções, 63 de 63
passam o mínimo que o projeto já adotava (4,5:1 para texto, 3,0:1 para peça gráfica) e 17 deles
falhavam antes. Nenhuma direção chega lá de graça: o preço está na seção 4, e é ele que o dono
precisa pesar junto com a imagem.

## 1. O que está na mesa

| arquivo | o que é | tamanho | sha256 |
|---|---|---|---|
| `capturas/paleta-comparacao.png` | as três direções, 1:1, com faixa de rótulo entre elas | 1600 x 3024, 503.304 bytes | `179011C316D455733693989A56B640CFEDC5B7DCB7A3DD2A727786E5DC83744A` |
| `capturas/paleta-a.png` | direção A, OFICINA | 1600 x 900, 166.067 bytes | `F664F285E94622D0CED9D1003BECE2DA371DA8673D19DF354F36597B7C35F0FA` |
| `capturas/paleta-b.png` | direção B, PAPEL | 1600 x 900, 162.119 bytes | `54D07ED32E7B61D4305719793397B1C638F04DBD8A7B0848E3D70DD76A341236` |
| `capturas/paleta-c.png` | direção C, INSTRUMENTO | 1600 x 900, 151.779 bytes | `4F0A4907AD1B3F8724318EC42A4DF3E2370755022D4E25D5AD38BF14258DD663` |

Fazem parte da entrega, além das quatro imagens:

- `scripts/ui/tema.gd`, novo, 127 linhas, 4.854 bytes, sha256 `B9D64B3D5A87237E41468861F5134DE902219E9936EB2880D5C3ABC8C83D91B1`.
  Tipografia por direção e por papel, aplicada por uma chamada.
- `build/paletas.py` corrigido, 378 linhas, 15.782 bytes, sha256 `53F505FF3ED0BF1B475F632E5F16F4163968211D41A80730A206B91AF19EB9A1`.
  É o modelo das três paletas e o medidor dos 21 pares.
- Na cópia de trabalho `CivProto-paleta/build/`: `gerar_tokens.py` (gera os tokens das três
  direções), `tokens-a.gd`, `tokens-b.gd`, `tokens-c.gd` (os três candidatos a `scripts/ui/tokens.gd`),
  `capturar.ps1` (a receita das capturas), `medir.py`, `comparar.py`, `tabela.py`,
  `patch-hud-topo.diff` (o patch das tintas de topo), `gerar_patch.py` (regenera esse patch a partir do
  `hud.gd` base) e `original/tokens.gd` (o backup do arquivo original).

O `tokens.gd` da árvore principal não foi tocado: continua com 189 linhas e sha256
`24AF20B5EF811B723C5CE2243A20CCF52B4323C225C75967EA465F5921352D25`, conferido no fim da tarefa.

## 2. As três direções

Cada direção é um conjunto completo de 104 constantes: as 92 do arquivo original mais 12 que ela
precisa para existir (a letra da direção, o nome do conceito, a cor de civilização e as sete tintas da
barra do topo, que é uma superfície própria e não o cartão). O gerador não deixa nenhum valor ser
digitado à mão em dois lugares: `CivProto-paleta/build/gerar_tokens.py:72` lê `DIRECOES` de
`paletas.py` e escreve o arquivo.

### A. OFICINA

> Bancada de madeira e bronze: cartão de couro, poço escuro para as ações e o âmbar como único metal.

- Superfícies: fundo `#070604`, cartão `#77583D`, placa de ações `#080706`, botão `#785A44`.
- Tinta: texto `#FBFAF9`, secundário `#F1EFEB`, fraco `#E1D8CD`, acento `#F6D695` (âmbar pálido).
- Borda branca a 62% (72% na forte, 86% no foco), raios 2/6/10/12.
- Escala de texto 13/14/16/18/22/27, sem serifa.
- No jogo: o cartão vira uma placa de couro que ocupa 33,6% da tela, o poço das ações fica quase preto
  e o âmbar pálido assume tudo o que hoje é âmbar, o que inclui 34 chamadas em `scripts/hud.gd`
  (barra de pesquisa `scripts/hud.gd:593`, barra da cidade `:995`, botão primário `:3879`, cursor de
  texto `:3124`).
- O preço: o texto primário no cartão cai de 14,01:1 para 6,20:1, e a linha de separação passa a ser
  uma luz forte sobre a placa escura (seção 4).

### B. PAPEL

> Documento de estado sobre o mapa: papel marfim, tinta de nanquim, ocre de carimbo.

- Superfícies: fundo `#1C1711`, cartão `#F5EEE0`, placa de ações `#F9F7F1` (mais clara que o cartão),
  botão `#A38358` (ocre).
- Tinta: texto `#1F160D`, secundário `#2A1E12`, fraco `#7B6342`, acento `#84550F`.
- Borda escura `#3A2E1C` a 74%, raios 1/4/6/8.
- Escala de texto 13/14/17/19/23/28, com Source Serif 4 nos tamanhos de título (23 px ou mais).
- No jogo: a escada se inverte. O papel é a superfície clara, a tinta é quase preta, a placa é mais
  clara que o cartão e o botão é a única superfície de tom médio, então carrega a tinta escura. É a
  única direção com serifa, e é a única em que a borda escura lê como linha de impressão em vez de
  brilho.
- O preço: a barra do topo é desenhada com `FUNDO` (`scripts/hud.gd:460`), que aqui é escuro, então a
  tinta do cartão sumiria nela. A direção declara sete tintas de topo próprias, e o patch que as usa
  está em `CivProto-paleta/build/patch-hud-topo.diff`, refeito contra o `hud.gd` de 4.029 linhas
  (sha256 `E1DE3E5D…`), que é o que vai para a árvore principal. A conferência é a da seção 7, passo 8.

### C. INSTRUMENTO

> Painel de aço e vidro: cinza azulado chapado, linha clara separando as superfícies e acentos lavados.

- Superfícies: fundo `#040608`, cartão `#4F616D`, placa de ações `#060809`, botão `#4F6371`.
- Tinta: texto `#FAFAFB`, secundário `#EEEFF0`, fraco `#D5DADD`, acento `#8AEAE2` (verde-água).
- Borda branca a 62%, raios 1/3/4/6.
- Escala de texto 12/13/15/17/21/25, a mais apertada das três.
- No jogo: o cartão é um painel de aço azulado, o poço das ações desce para quase preto e o acento
  deixa de ser metal: é o verde-água, o mesmo do povo.
- O preço: o token `AMBAR` passa a carregar verde-água. Funciona na tela e mente no nome (seção 4.4).

## 3. A régua: os mesmos 21 pares nas três direções

Os 21 pares são os que o HUD realmente pinta, e não uma lista de combinações teoricamente possíveis.
Cada um tem um fundo e uma tinta tirados do código: o cartão e a placa de ações, o botão de ação, o
botão de perigo desenhado dentro da placa (`scripts/hud.gd:2364-2391`), o emblema de delta dentro do
cartão de diplomacia (`:2609-2621`), a barra do topo (que é `FUNDO`, `:460-477`), a borda do cartão e
o trilho da barra de progresso. Onde a superfície é um véu de 10%, o par é composto em sRGB antes de
medir, como o Godot compõe.

Os 16 pares de texto exigem 4,5:1. Os 5 gráficos (barra, trilho, botão sobre a placa, cartão sobre o
fundo, borda) exigem 3,0:1, que é o mínimo de peça de interface do WCAG. A conta é a mesma do resto do
projeto: luminância relativa e razão de contraste, em `CivProto-paleta/build/paletas.py:36-46`.

| # | par | A antes | A depois | B antes | B depois | C antes | C depois | mínimo |
|---|---|---|---|---|---|---|---|---|
| T1 | texto primário sobre o cartão | `14.01` | 6.20 | `13.78` | 15.43 | `14.78` | 6.17 | 4,5:1 |
| T2 | texto primário sobre a placa de ações | `12.68` | 19.31 | `11.90` | 16.63 | `13.19` | 19.24 | 4,5:1 |
| T3 | texto primário sobre o botão de ação | `10.71` | 6.02 | `10.37` | 5.04 | `10.91` | 6.00 | 4,5:1 |
| T4 | texto secundário sobre o cartão | `9.62` | 5.63 | `8.63` | 14.07 | `9.04` | 5.59 | 4,5:1 |
| T5 | texto secundário sobre a placa | `8.71` | 17.53 | `7.45` | 15.16 | `8.07` | 17.43 | 4,5:1 |
| T6 | texto secundário sobre o botão | `7.36` | 5.47 | `6.50` | 4.60 | `6.67` | 5.44 | 4,5:1 |
| T7 | texto fraco sobre o cartão | `6.21` | 4.59 | `5.31` | 4.91 | `5.59` | 4.57 | 4,5:1 |
| T8 | texto fraco sobre a placa | `5.62` | 14.29 | `4.58` | 5.29 | `4.99` | 14.24 | 4,5:1 |
| T9 | acento de marca sobre o cartão | `7.49` | 4.61 | `4.85` | 5.53 | `7.49` | 4.58 | 4,5:1 |
| T10 | acento de marca sobre a placa | `6.78` | 14.35 | **4.19** | 5.96 | `6.68` | 14.28 | 4,5:1 |
| T11 | tinta do emblema positivo no cartão | `6.66` | 4.59 | `5.07` | 5.23 | `5.33` | 4.60 | 4,5:1 |
| T12 | tinta do emblema negativo no cartão | `4.97` | 4.59 | `5.20` | 5.51 | `4.52` | 4.59 | 4,5:1 |
| T13 | perigo sobre o botão de perigo | **4.48** | 12.16 | `4.52` | 5.91 | **4.02** | 12.07 | 4,5:1 |
| T14 | ouro do topo sobre a barra | `8.17` | 14.30 | **3.02** | 11.28 | `8.14` | 14.30 | 4,5:1 |
| T15 | ciência do topo sobre a barra | `8.62` | 13.14 | **2.41** | 11.00 | `7.95` | 13.18 | 4,5:1 |
| T16 | cultura do topo sobre a barra | `7.49` | 13.21 | **1.92** | 10.66 | `7.56` | 13.17 | 4,5:1 |
| G1 | gráfico: barra do acento sobre o cartão | `7.49` | 4.61 | `4.85` | 5.53 | `7.49` | 4.58 | 3,0:1 |
| G2 | gráfico: trilho da barra sobre o cartão | **1.65** | 4.26 | **1.62** | 6.77 | **1.59** | 4.25 | 3,0:1 |
| G3 | gráfico: botão sobre a placa | **1.18** | 3.21 | **1.15** | 3.30 | **1.21** | 3.21 | 3,0:1 |
| G4 | gráfico: cartão sobre o fundo | **1.10** | 3.13 | `14.66` | 15.41 | **1.09** | 3.15 | 3,0:1 |
| G5 | gráfico: borda do cartão sobre o cartão | **1.35** | 3.61 | **1.33** | 5.34 | **1.30** | 3.61 | 3,0:1 |

Em negrito, o par que falhava antes, com o valor medido no commit `b68e4f0`. A coluna do depois é a
direção de hoje. Os 21 pares e os 126 números saem de `CivProto-paleta/build/tabela.py`, que lê o mesmo
modelo que o medidor; na passagem para cá só a vírgula decimal mudou, mais cinco linhas que ganharam um
nome de par mais explícito. Conferi célula por célula contra `CivProto-paleta/build/tabela-combinada.md`:
126 números, 0 divergências.

Placar: 17 falhas antes (A: 1 de texto e 4 de gráfico; B: 4 de texto e 3 de gráfico; C: 1 de texto e 4
de gráfico) e 0 depois nas três. `python paletas.py` termina com `falhas totais depois: 0`.

Três coisas que a tabela mostra e que valem ser ditas:

- **O que falhava antes era o que não tinha sido medido.** Nenhum par de texto do cartão falhava; o
  que falhava era o perigo sobre o botão de perigo (A e C) e, em B, os três números do topo sobre a
  cortina. Os cinco pares gráficos, esses falhavam em quase toda parte: o trilho da barra em 1,65:1,
  o botão sobre a placa em 1,18:1, o cartão sobre o fundo em 1,10:1 e a borda em 1,35:1. Eram
  componentes que ninguém tinha medido porque a régua antiga só olhava texto sobre cartão.
- **A e C continuam parecidas em números e diferentes na tela.** As duas descem o texto do cartão para
  ~6,2:1 e sobem a placa e a borda; o que as separa é a matiz (A em 40 graus, argila; C em 210 graus,
  aço) e a saturação do acento (0,39 e 0,41, as duas lavadas).
- **B é a única que sobe o texto em vez de descer.** O texto do cartão vai de 13,78:1 para 15,43:1 e o
  do topo de 1,92:1 para 10,66:1, porque a superfície clara permite tinta escura.

## 4. O preço que cada direção paga

### 4.1 O cartão tem de sair do extremo da escala (A e C)

Hoje o cartão é quase preto (`#221C17`, luminância 0,012) e o fundo é mais escuro ainda (`#171310`,
0,007). A regra gráfica de 3,0:1 entre cartão e fundo (G4) proíbe isso: dois quase pretos nunca chegam a
3:1, mediram 1,10:1 em A e 1,09:1 em C. Para passar, o cartão tem de subir para o meio da escala, e no
meio da escala a tinta clara perde contraste. Foi uma troca, não um conserto: o cartão de A ficou com
luminância 0,112 (3,13:1 contra o fundo) e o texto primário no cartão caiu de 14,01:1 para 6,20:1.
Continua acima de 4,5:1, com folga de 1,7 ponto, mas é o par mais apertado da direção A junto com o texto
fraco (4,59:1).

Em B a troca não existe, porque o cartão já estava no extremo claro: luminância 0,859, 14,66:1 contra o
fundo. É por isso que B tem os maiores números de texto das três.

### 4.2 A linha de separação fica barulhenta (A e C)

A borda do cartão tinha de passar de 1,35:1 para 3,0:1 contra o próprio cartão (G5). Com o cartão no
meio da escala, só existe um jeito de conseguir isso em A e C: borda branca transparente, a 62%. O
resultado é visível na imagem: em A e C as divisórias internas do cartão, que usam a mesma borda,
aparecem como linhas de luz sobre a placa escura. Em B a borda é escura e lê como linha de impressão.
Este é o efeito colateral mais visível da régua, e é uma escolha de gosto, não de número: quem achar A
ou C barulhentas está vendo o preço de G5.

### 4.3 A tinta do emblema virou token (A, B e C)

O emblema de delta é um véu da própria cor a 10% com o sinal escrito na mesma cor. Sobre cartão de tom
médio, a cor pura sobre o próprio véu não passa de 4,5:1 em nenhuma das três direções, então cada uma
declara duas tintas só para ele (`VERDE_DO_EMBLEMA` e `VERMELHO_DO_EMBLEMA`), medidas contra o véu e
não contra o cartão. Em A a tinta do emblema é `#E3F1DB`, que não é o `VERDE` da direção; em B são as
mesmas cores, porque no papel o véu clareia. É um token a mais para manter, e é o tipo de coisa que só
aparece quando se mede o componente composto.

### 4.4 Dois nomes que passam a mentir (A e C)

- Em C, `AMBAR` carrega `#8AEAE2`, verde-água. A tela funciona; o nome do token não.
- Em A e C, `CIVILIZACAO` repete o acento de marca (a saturação medida é a mesma: 0,39 em A, 0,41 em
  C). Hoje isso não custa nada porque `T.CIVILIZACAO` não é lido por nenhum script do projeto: a
  busca por `.CIVILIZACAO` em todos os `.gd` da árvore devolve zero. No dia em que alguém usar o token
  para marcar civilização no mapa, A e C vão precisar de uma quinta cor.

## 5. O que os pixels provam

As três capturas foram medidas pixel a pixel com Pillow 12.3.0 em Python 3.12.0
(`CivProto-paleta/build/medir.py`, saída 0, resultado também em `build/medidas.json`). A prova de que a
direção pegou é esta: o canto superior esquerdo da captura é exatamente a cor declarada em `FUNDO`, e o
cartão tem centenas de milhares de pixels exatamente na cor declarada em `CARTAO`. Se o `tokens.gd` não
tivesse entrado, o canto seria `#171310` nas três.

| | A OFICINA | B PAPEL | C INSTRUMENTO |
|---|---|---|---|
| canto (8, 28) | `#070604` | `#1C1711` | `#040608` |
| é o `FUNDO` declarado? | sim | sim | sim |
| pixels exatos de `CARTAO` | 483.655 | 483.736 | 483.792 |
| `CARTAO` sobre a tela | 33,6% | 33,6% | 33,6% |
| retângulo do cartão | (201,153)-(1399,748) | (201,153)-(1399,748) | (201,154)-(1399,747) |
| cor dominante dentro do cartão | `#77583D`, 67,2% | `#F5EEE0`, 67,2% | `#4F616D`, 67,5% |
| cores distintas na imagem | 1.799 | 1.865 | 1.510 |
| pixels exatos de `TEXTO` | 832 | 769 | 554 |
| pixel mais claro da barra do topo | `#1B1A18` | `#2D2822` | `#181A1C` |

O retângulo do cartão é o mesmo nas três, com 1 pixel de diferença em C por causa do raio menor: a
geometria não mudou, só a cor. O cartão ocupa um terço da tela em qualquer direção, e dentro dele 67%
dos pixels são a cor chapada, o que é o esperado de uma superfície sem textura.

**Determinismo.** A receita rodou seis vezes: quatro com o `hud.gd` anterior e duas com o de 4.029
linhas. A segunda de cada par escreveu em `build/tmp/run2` e as outras sobrescreveram as capturas da
árvore principal, e todas deram a mesma sha256 nas três direções (`F664F285…`, `54D07ED3…`,
`4F0A4907…`). O gerador de tokens também é estável: rodar de novo não muda um byte dos três arquivos
(`284BC02B…`, `064BCB58…`, `5F107319…`). E a montagem da comparação é reproduzível: rodar
`comparar.py` de novo sobre as mesmas três capturas deu a mesma sha256 e os mesmos 503.304 bytes.

**A prova do tema.** A mesma direção A foi capturada com e sem a chamada de `tema.gd`, no mesmo quadro,
com a mesma paleta: 116.287 pixels diferentes de 1.440.000, 8,08% da tela, caixa (24,12)-(1584,871),
diferença máxima de canal 236 (`CivProto-paleta/build/dif_tema.py`, imagem sem tema em
`build/tmp/a-sem-tema.png`). É a medida de quanto a tipografia muda a tela sozinha.

**O que a captura não prova: a barra do topo.** A tela de diplomacia desenha uma cortina de tela cheia
por cima de tudo, inclusive da barra (`scripts/hud.gd:2235-2237`, e a barra nasce antes, em `:460`). A
consequência: o pixel mais claro da barra nestas capturas é `#1B1A18` em A, `#2D2822` em B e `#181A1C`
em C, ou seja, a tinta da barra aparece a 8% do que é. Medido: 79.428 pixels de `FUNDO` exato na barra
de A, 79.038 em B, 79.600 em C, e o resto são as tintas esmagadas. Isso não é efeito destas direções:
a captura de base, com a paleta antiga, tem o mesmo esmagamento (o mais claro da barra é `#404346`
contra uma tinta declarada `#F2E9DC`). Os pares T14 a T16 modelam o jogo normal, com a barra visível, e
não o que aparece nesta captura. Quem escolher uma direção precisa de uma segunda captura, sem o cartão
de diplomacia aberto, para julgar a barra.

## 6. Tipografia: uma família por papel, e o que foi medido

`scripts/ui/tema.gd` é o único arquivo que escolhe família. Ele existe porque o HUD inteiro cria rótulo
com `_rotulo(texto, tamanho, cor)` (`scripts/hud.gd:3845-3851`), que define só `font_size` e
`font_color` e nunca escolhe família. O tema aproveita isso: lê o tamanho de cada rótulo e decide a
família por papel.

- **Famílias, as duas já no projeto e as duas com licença OFL**: Inter em todo texto de interface, e
  Source Serif 4 nos títulos, na direção B e só a partir de `TEXTO_TITULO`, que em B mede 23 px. Nas
  outras duas direções não há serifa: ela brigaria com a promessa de bancada e de painel.
- **Onde a serifa de fato aparece**: no cartão de diplomacia ela alcança dois rótulos, o nome do rival
  (`scripts/hud.gd:2259`, `T.TEXTO_5`) e a nota de opinião (`:2280`, `T.TEXTO_6`). O resto do cartão é
  `T.TEXTO_1` e `T.TEXTO_2`, que continuam em Inter. Nas capturas dá para ver a diferença no nome: mesma
  caixa, mesmo lugar, glifo com serifa em B e sem serifa em A e C.
- **Pesos declarados**: 400 no texto, 500 no médio, 600 no forte e 600 na serifa. O eixo `wght` dos dois
  arquivos vai de 100 a 900 com padrão 400.
- **O que foi medido sobre o peso**: pedir 600 em `FontVariation` não mudou a métrica do texto. A mesma
  string mediu 164,0 px em 100, 400, 600, 700 e 900, e 115,0 px sem o "Hhh". Não afirmo, portanto, que
  o peso mude a espessura do traço; o que afirmo é que ele não reposiciona nada, e isso é bom: mudar de
  direção não reflui o HUD. A diferença visível entre as direções vem da família e do tamanho.
- **Corpo por papel**: o tamanho vem dos tokens, e a escala de cada direção é a da seção 2. Vale saber
  que a escala só alcança parte do HUD: das 93 chamadas de `_rotulo`, 34 leem `T.TEXTO_*` e 54 passam
  número literal (por exemplo `scripts/hud.gd:986` e `:1734`, os dois com 15). Nas 54 a direção não
  muda nada. Isso é dívida antiga do HUD, não desta tarefa.
- **Carga das fontes**: por `FileAccess.get_file_as_bytes` em `FontFile.data`, não por `preload`. O
  projeto tem os dois `.ttf` em `assets/ui/fontes/` mas nunca os importou (não existe `.ttf.import`), e
  `preload("res://....ttf")` falha com "no resource loaders" e derrubaria o `main.gd` inteiro. Ler o
  arquivo em tempo de execução não depende do sistema de importação, e continua funcionando se o
  projeto importar as fontes depois.
- **O gancho**: duas chamadas idempotentes, porque o cartão de diplomacia nasce sob demanda e não existe
  no primeiro quadro. Na cópia, `scripts/main.gd:55` carrega o script, `:999` chama
  `TemaScript.aplicar(self)` logo depois de `hud.montar()` e `:3036` chama de novo em `_frame_for_shot()`,
  antes da espera de 1,4 s da captura. O `Theme` fica na raiz da árvore
  (`raiz.get_tree().root.theme`), então alcança os controles que nascerem depois.

## 7. Como reproduzir

Tudo abaixo roda na cópia `C:\Users\victo\Documents\Projetos\CivProto-paleta`. O Godot é o
`4.7.2-stable_win64_console.exe` em `C:\Users\victo\AppData\Local\Programs\Godot\4.7.2\`.

Os caminhos `build\...` abaixo são os da cópia de trabalho do dia. Hoje o gerador mora no
repositório: `ferramentas/paleta/gerar_tokens.py` (com `paletas.py` ao lado) escreve as três
direções em `build/` e, com `--instalar`, grava a B em `scripts/ui/tokens.gd`.

1. `python build\paletas.py` (saída 0). Termina com `falhas totais depois: 0` e imprime, por direção, a
   saturação do acento, a matiz do fundo e a do cartão.
2. `python build\gerar_tokens.py` (saída 0). Escreve `build\tokens-a.gd`, `tokens-b.gd` e `tokens-c.gd`,
   104 constantes e 2 funções cada. Rodar de novo não muda um byte.
3. `python build\conferir_tokens.py` (saída 0). Confere que nenhuma constante do original ficou de
   fora: `original: 92 constantes, 1 funcoes` e `A: 104 constantes, 2 funcoes` (idem B e C).
4. `powershell -NoProfile -ExecutionPolicy Bypass -File build\capturar.ps1` (saída 0). Para cada
   direção: copia o `tokens-<x>.gd` para `scripts\ui\tokens.gd`, apaga o PNG velho, roda
   `Godot --path <cópia> --diplomacia --shot=<caminho>` e devolve o original no fim. Cada direção imprime
   a linha `captura: <caminho> erro=0`, leva de 3,4 a 3,5 s e sai com `godot exit=0`. O script guarda a
   sha256 e o tamanho de cada PNG e termina com `tokens.gd restaurado: 24AF20B5…`.
   `-Repeticao` grava em `build\tmp\run2`, para comparar as duas execuções.
5. `python build\medir.py` (saída 0). Imprime a tabela da seção 5 e escreve `build\medidas.json`.
6. `python build\comparar.py` (saída 0). Monta `capturas\paleta-comparacao.png` com as três capturas
   coladas em 1:1, sem reescala, cada uma com sua faixa de rótulo.
7. `python build\tabela.py` (saída 0). Escreve `build\tabela.md` e `build\tabela-combinada.md`, a tabela
   da seção 3.
8. `python build\gerar_patch.py` (saída 0). Regenera `build\patch-hud-topo.diff` contra o `hud.gd` base,
   que é `CivProto-escala\scripts\hud.gd`: 4.029 linhas, 161.186 bytes, sha256
   `E1DE3E5DA2814A2372DF610CC9A090DBAA8556C3289B7FC63F9759004F849EB2`, o mesmo arquivo que vai para a
   árvore principal. O gerador escreve em LF e troca os cabeçalhos do `git diff --no-index` por
   `a/scripts/hud.gd` e `b/scripts/hud.gd`. A conferência usa a base limpa numa pasta vazia:
   `git -c core.autocrlf=false apply --check` sai 0 sobre a base e `--check --reverse` sai 0 sobre o
   arquivo já com o patch, e o resultado do `apply` é byte a byte o `scripts\hud.gd` da cópia
   (`31C23EC4…`, 4.041 linhas). Na árvore principal, que já tem esse `hud.gd`, `--check` sai 0 e `--stat`
   responde `1 file changed, 24 insertions(+), 12 deletions(-)`. O `-c core.autocrlf=false` não é enfeite:
   com o `autocrlf` ligado o `git apply` grava CRLF e o arquivo deixa de bater com o da cópia.

Observação de repositório: `build/` é ignorado pelo git (`.gitignore:6`), então o `paletas.py` corrigido
vive na árvore principal sem estar versionado. Se ele deve ser versionado, isso é decisão do dono.

## 8. O que muda no jogo em cada direção

Muda o HUD, e só ele:

- Todas as superfícies e tintas, porque todas vêm de `scripts/ui/tokens.gd`.
- Os quatro acentos que aparecem como texto no cartão da casa (`scripts/hud.gd:1748`), mais o vermelho.
  É por isso que os acentos de A e C são pálidos: `VERDE`, `AMBAR`, `AZUL` e `ROXO` precisam passar
  4,5:1 sobre o cartão em qualquer direção, e o cartão de A e C está no meio da escala.
- O botão primário, que é preenchido com o acento (`scripts/hud.gd:3879`), e o cursor de texto
  (`:3124`), e a borda de marcação (`:3984`).
- A barra do topo: em A e C as tintas do topo são as do cartão; em B são próprias, e sem elas os
  números do topo ficam em 1,92:1.
- O tamanho de 34 rótulos (os que leem a escala) e nenhum dos 54 que passam número literal.
- Os raios: A mantém 2/6/10/12 do arquivo original, B desce para 1/4/6/8 e C para 1/3/4/6.
- A família dos títulos em B (Source Serif 4 a partir de 23 px, o `TEXTO_TITULO` de B).

Não muda o mundo: o relevo, a cidade, as unidades e o líder são os mesmos nas três capturas, com o
mesmo enquadramento. Nenhuma constante de `tokens.gd` pinta terreno, água ou unidade.

## 9. O que o dono precisa decidir

1. **Qual das três.** A imagem é a decisão; o resto deste documento é a nota de rodapé dela.
2. **Se aceita o preço de A e C**: divisórias claras sobre a placa escura, texto no cartão em ~6,2:1 (e
   o texto fraco em 4,59:1, no limite).
3. **Se aceita a barra do topo com tinta própria.** Em B isso é obrigatório, e custa o patch de 7
   aliases e 12 substituições em `scripts/hud.gd` (8 na barra, 2 repinturas do ouro, 1 da dica e a do
   verde do emblema), que está pronto e aplica limpo sobre o `hud.gd` de 4.029 linhas.
4. **Se a serifa entra.** Ela só existe em B, e só a partir de 23 px (`TEXTO_TITULO`): abaixo disso o
   cartão de B é Inter como os outros.
5. **O que fazer com os nomes.** `AMBAR` mentindo em C e `CIVILIZACAO` sem uso em A e C são dívidas
   pequenas, mas ficam registradas.
6. **Autorizar a promoção.** Custa quatro mudanças: `scripts/ui/tokens.gd` trocado pelo arquivo gerado
   da direção escolhida, `scripts/ui/tema.gd` novo, 9 linhas em `scripts/main.gd` (o gancho) e o patch
   de `scripts/hud.gd`. As duas últimas andam juntas: o patch lê sete tokens de topo que só existem no
   `tokens.gd` gerado, então aplicá-lo sobre o `tokens.gd` original quebra o parse do `hud.gd`.
   Nada disso foi feito por esta tarefa na árvore principal, e só o `tema.gd` estava no escopo desta
   tarefa: os outros três arquivos são proibidos aqui.

Se eu tivesse de escolher uma para levar adiante, seria **B**: é a única que sobe o contraste do texto em
vez de descer, é a única em que a borda lê como linha impressa e não como brilho, e é a que responde ao
pedido original ("as telas não estão legais") com uma mudança que se vê de longe. O preço de B é o maior
número de peças novas (sete tintas de topo e o patch do `hud.gd`) e o risco de o cartão claro brigar com
o mapa escuro atrás dele, que esta captura não permite julgar porque a cortina cobre o mapa.

## 10. Pendências e dúvidas

- **As suítes não rodaram.** Nesta tarefa era proibido rodar `--autotest`. Se
  `tools/teste_acessibilidade.gd` afirma razões da paleta antiga, ele vai falhar quando uma direção for
  promovida, e vai precisar ser reescrito para ler os tokens em vez de constantes.
- **Uma tela, não o HUD inteiro.** As capturas são do cartão de diplomacia, que é a T12 do inventário.
  Os 21 pares cobrem os componentes que ele usa, não as outras 16 telas previstas
  (`docs/estudio/36-interface-estado.md:62-63`).
- **A barra do topo não é julgável nestas capturas** (seção 5). Precisa de uma captura sem cortina.
- **O mapa atrás do cartão** aparece sempre com a mesma cortina de 92%, então nenhuma direção foi
  julgada contra o mapa em cor plena. É o maior risco de B.
- **O peso da fonte não é uma alavanca medida.** Declarei os pesos, mas a métrica não muda com eles;
  não medi espessura de traço no pixel.
- **A árvore principal andou.** As capturas saem da cópia, que é o commit `b68e4f0` mais as 9 linhas do
  gancho do tema, mais o `hud.gd` novo no lugar do antigo. Hoje a árvore principal tem 220 linhas a
  mais em `scripts/main.gd` (trabalho de outra tarefa, a tela de título), então os números de linha de
  `main.gd` citados aqui são da cópia. O `scripts/hud.gd` da árvore principal também não é mais o do
  commit `b68e4f0` (3.918 linhas, sha256 `0D430D0B…`): é o de 4.029 linhas, 161.186 bytes e sha256
  `E1DE3E5DA2814A2372DF610CC9A090DBAA8556C3289B7FC63F9759004F849EB2`, com a barra do topo e as cortinas
  medindo a tela lógica e o cartão do tutorial em 104 px de altura. Todas as referências de linha a
  `scripts/hud.gd` neste documento são desse arquivo, não do antigo: as 15 citações que existiam foram
  remedidas pelo conteúdo do trecho, não por deslocamento de linha.
- **Não existe uma quarta direção.** Se nenhuma das três servir, o caminho é ajustar a que chegou mais
  perto, não pedir outra rodada de três.

## 11. Integridade

O arquivo que não podia mudar não mudou:

```
Get-FileHash -Algorithm SHA256 scripts\ui\tokens.gd
24AF20B5EF811B723C5CE2243A20CCF52B4323C225C75967EA465F5921352D25
```

É a mesma sha256 do backup em `CivProto-paleta/build/original/tokens.gd`, e a receita de captura termina
conferindo que devolveu esse arquivo ao lugar (`tokens.gd restaurado: 24AF20B5…`). Nem esse arquivo nem a
cópia dele em `CivProto-paleta/build/original/` foram tocados por esta tarefa.

O `scripts/hud.gd` é outra história, e é dela que trata esta revisão: o da árvore principal não é mais o
do commit `b68e4f0` (3.918 linhas, sha256 `0D430D0B…`), e sim o de 4.029 linhas, 161.186 bytes e sha256
`E1DE3E5DA2814A2372DF610CC9A090DBAA8556C3289B7FC63F9759004F849EB2`, com a barra do topo e as cortinas
medindo a tela lógica e o cartão do tutorial em 104 px de altura. É esse arquivo que está na cópia e em
`CivProto-escala`, é contra ele que o patch das tintas de topo foi refeito (seção 7, passo 8) e é com ele
que as quatro capturas da seção 1 foram tiradas. O `scripts/main.gd` da árvore principal tem apenas as
mudanças da outra tarefa.
