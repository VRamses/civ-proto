extends RefCounted

# Fonte única dos tokens visuais do HUD.
#
# Antes desta mudança cada tela escrevia Color(0.14, 0.16, 0.19) e 12 solto no meio do
# código: o mesmo cartão mudava de tom sem ninguém perceber. Agora toda tela lê daqui.
#
# A arquitetura é a do Radix Themes (MIT, https://www.radix-ui.com/themes/docs/theme/color):
# uma escala de cinza de 12 passos em que cada passo tem um papel fixo, mais escalas
# separadas de espaço, tipo e raio. Os valores são os da paleta escura deste jogo, não os
# do Radix: o que veio de lá é a organização, não a cor.
#
# Papel de cada passo da escala de cinza:
#   1  fundo da tela e da barra do topo
#   2  superfície de cartão
#   3  superfície de cartão sobreposto (segundo plano dentro do cartão)
#   4  fundo de controle (botão neutro, trilho de barra)
#   5  controle em repouso mais claro (linha de lista)
#   6  borda de cartão
#   7  borda de controle
#   8  borda de foco e de destaque
#   9  texto terciário (o mais apagado que ainda passa em contraste)
#   10 realce de superfície (controle sob o ponteiro)
#   11 texto secundário
#   12 texto primário
#
# Nada aqui conhece regra de jogo: é só aparência.

# ------------------------------------------------------------------ espaços
# Escala de 4 px. Toda margem, respiro e distância entre cartões sai daqui.
const ESPACO_1 := 4.0
const ESPACO_2 := 8.0
const ESPACO_3 := 12.0
const ESPACO_4 := 16.0
const ESPACO_5 := 24.0
const ESPACO_6 := 32.0
# Margem interna padrão de cartão e distância entre o cartão e a borda da tela.
const MARGEM_CARTAO := ESPACO_4
const MARGEM_TELA := ESPACO_4

# ------------------------------------------------------------------ tipografia
# Seis passos, do menor texto legível ao título de marca. O piso é 12: abaixo disso o
# jogador no monitor de 1080p não lê, e a suíte de acessibilidade reprova.
const TEXTO_1 := 12
const TEXTO_2 := 13
const TEXTO_3 := 16
const TEXTO_4 := 18
const TEXTO_5 := 22
const TEXTO_6 := 26
# Papéis fixos, para a tela não escolher o passo por conta própria.
const TEXTO_LEGENDA := TEXTO_1
const TEXTO_NOTA := TEXTO_2
const TEXTO_CORPO := TEXTO_3
const TEXTO_DESTAQUE := TEXTO_4
const TEXTO_TITULO := TEXTO_5
const TEXTO_MARCA := TEXTO_6

# ------------------------------------------------------------------ raios
const RAIO_BARRA := 2
const RAIO_CONTROLE := 6
const RAIO_CARTAO := 10
const RAIO_TELA := 12

# ------------------------------------------------------------------ cores
# Escala de cinza de 12 passos, escura: o passo 1 é o mais escuro.
const CINZA_1 := Color(0.106, 0.122, 0.141, 0.94)
const CINZA_2 := Color(0.141, 0.165, 0.192, 0.96)
const CINZA_3 := Color(0.161, 0.188, 0.220, 0.97)
const CINZA_4 := Color(0.180, 0.212, 0.251, 1.0)
const CINZA_5 := Color(0.208, 0.243, 0.286, 1.0)
const CINZA_6 := Color(1.0, 1.0, 1.0, 0.09)
const CINZA_7 := Color(1.0, 1.0, 1.0, 0.14)
const CINZA_8 := Color(1.0, 1.0, 1.0, 0.24)
const CINZA_9 := Color(0.585, 0.617, 0.657, 1.0)
const CINZA_10 := Color(0.660, 0.694, 0.737, 1.0)
const CINZA_11 := Color(0.725, 0.755, 0.795, 1.0)
const CINZA_12 := Color(0.910, 0.902, 0.882, 1.0)

# Cores de estado e de recurso: um tom por significado, com a variante clara para quando
# o mesmo tom precisa aparecer como texto sobre superfície escura.
const AMBAR := Color(0.851, 0.643, 0.255)
const VERDE := Color(0.498, 0.753, 0.416)
const VERMELHO := Color(0.925, 0.420, 0.360)
const AZUL := Color(0.550, 0.780, 0.950)
const ROXO := Color(0.800, 0.600, 0.900)

# ------------------------------------------------------------------ elevação
# Quanto mais alto o cartão, mais escura a cortina atrás dele e mais forte a borda. A
# sombra é curta de propósito: o mapa já tem muito detalhe, sombra longa vira sujeira.
const ELEVACAO_MAPA := 0
const ELEVACAO_CARTAO := 1
const ELEVACAO_TELA := 2
const CORTINA_DA_TELA := 0.92
const CORTINA_DO_MENU := 1.0
const SOMBRA_DA_TELA := 18

# ------------------------------------------------------------------ interação
# O que o estado do controle faz com a tinta: opacidade de item travado e de item fora do
# alcance, e a tinta escura que o texto precisa ter em cima de um botão de cor cheia.
const APAGADO := 0.45
const RECUADO := 0.55
const TINTA_SOBRE_COR := Color(0.08, 0.09, 0.10)

# ------------------------------------------------------------------ nomes semânticos
# O que as telas escrevem. Cada apelido aponta para um passo da escala, então mudar o
# tom do jogo inteiro é mudar o passo uma vez aqui.
const FUNDO := CINZA_1
const CARTAO := CINZA_2
const CARTAO_ALTO := CINZA_3
const CONTROLE := CINZA_4
const CONTROLE_ALTO := CINZA_5
const BORDA := CINZA_6
const BORDA_FORTE := CINZA_7
const BORDA_DE_FOCO := CINZA_8
const FRACO := CINZA_9
const TEXTO_SECUNDARIO := CINZA_11
const TEXTO := CINZA_12
const SEM_BORDA := Color(1.0, 1.0, 1.0, 0.0)
const SEM_FUNDO := Color(0.0, 0.0, 0.0, 0.0)
