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


# Tinta do emblema de delta quando o motivo é negativo. O vermelho da paleta foi medido
# para passar sobre o cartão (4,71:1), mas o emblema tem fundo do próprio vermelho a 10% e
# isso derruba a tinta para 4,12:1, abaixo do mínimo de leitura. Puxado 20% para a tinta
# clara, o mesmo vermelho mede 4,89:1 sobre o fundo do emblema e continua lido como
# vermelho. O verde não precisa de variante: verde sobre verde a 10% mede 5,51:1.
static func vermelho_do_emblema() -> Color:
	return VERMELHO.lerp(CINZA_12, 0.2)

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

# ------------------------------------------------------------------ ação
# Medidas do botão de ação, tiradas do kit Dev Libraries (biblioteca ReUI, MIT) e fixadas
# aqui para o cartão da unidade e para o rodapé de toda tela. O kit é claro e usa oklch;
# o que veio dele é a arquitetura e o número, não a cor, que continua sendo a desta paleta.
#
# Quatro degraus de altura no kit (24, 32, 36, 40). Aqui só entram os três que podem ser
# clicados: o piso de alvo da suíte de acessibilidade é 32, então 24 não é botão, é peça de
# tecla. Ação de cartão usa o degrau padrão, ação primária de tela usa o grande.
const ALTURA_ACAO_PEQUENA := 32.0
const ALTURA_ACAO_PADRAO := 36.0
const ALTURA_ACAO_GRANDE := 40.0
# Recheio horizontal e distância entre rótulo e tecla.
const PADDING_ACAO := 10.0
const PADDING_ACAO_PEQUENA := 8.0
const ESPACO_ACAO_TECLA := 6.0
const RAIO_ACAO := RAIO_CONTROLE
const LARGURA_MINIMA_ACAO := 64.0
# O kit pede 14 px de rótulo; esta escala não tem 14, e o degrau mais próximo sem furar o
# piso legível é o 13. A diferença de 1 px não muda a leitura e evita um sétimo passo.
const TEXTO_ACAO := TEXTO_2

# Peça de tecla: o "B" de Fundar, o "P" de Parar, o "N" de turno. Deixa de ser dois espaços
# dentro do rótulo e vira peça desenhada, com fundo e borda próprios.
const ALTURA_TECLA := 20.0
const LARGURA_TECLA := 20.0
const RAIO_TECLA := RAIO_BARRA
const TEXTO_TECLA := TEXTO_1
const FUNDO_TECLA := CINZA_6
const BORDA_TECLA := CINZA_7
const TINTA_TECLA := TEXTO_SECUNDARIO
# Peça de tecla sobre botão primário: o fundo escuro do cartão some no âmbar, então a peça
# passa a usar a tinta do próprio rótulo, a 12% de fundo e 70% no texto.
const FUNDO_TECLA_SOBRE_PRIMARIA := 0.12
const TINTA_TECLA_SOBRE_PRIMARIA := 0.70

# Estados. O desabilitado do kit é opacidade 50% e nenhum evento de ponteiro. O HUD não usa
# essa opacidade: modulate apaga o rótulo junto com o fundo e derrubava a tinta do controle
# apagado para 2,41:1 sobre o cartão, metade do mínimo de leitura. O apagado do HUD é a tinta
# FRACO (4,97:1 sobre CARTAO_ALTO) num fundo chapado sem borda, em _apagar_controle. A
# constante fica aqui porque é medida do kit, não do HUD.
const APAGADO_DO_CONTROLE := 0.5
const ANEL_DE_FOCO := 3.0
const TINTA_DO_ANEL := 0.5

# Perigo: fundo na cor de perigo a 10% e texto na cor de perigo, que sobe a 20% no cursor.
# Botão vermelho cheio não entra: o ataque não é o botão mais importante da tela, é o mais
# caro, e caro se lê pelo texto, não por uma mancha de cor no canto.
const FUNDO_DE_PERIGO := 0.10
const FUNDO_DE_PERIGO_SOBRE := 0.20

# Grupo de ações: bordas fundidas com separador de 1 px, e o passo que não cabe no estado
# fica desabilitado no lugar em vez de sumir, para o grupo não dançar a cada seleção.
const SEPARADOR_DE_GRUPO := 1.0
const TETO_DE_ACOES_POR_LINHA := 3
const LINHAS_DE_ACOES := 2

# Recheio de cartão por densidade, como no kit: compacto 16 e padrão 24.
const MARGEM_COMPACTA := ESPACO_4
const MARGEM_DIALOGO := ESPACO_5
const RAIO_DIALOGO := RAIO_TELA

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
