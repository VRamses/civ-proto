extends RefCounted

# Fonte unica dos tokens visuais do HUD.
#
# ARQUIVO GERADO. Nao edite a mao: rode `python ferramentas/paleta/gerar_tokens.py
# --instalar`, que le DIRECOES de ferramentas/paleta/paletas.py, escreve as tres
# direcoes em build/ e instala a B aqui. O mesmo script prova os 21 pares de contraste
# (16 de texto, 5 de grafico) antes de escrever.
#
# Esta e a direcao B, PAPEL: Documento de estado sobre o mapa: papel marfim, tinta de nanquim, ocre de carimbo.
#
# A arquitetura e a do Radix Themes (MIT): escala de 12 passos em que cada passo tem
# um papel fixo, mais escalas separadas de espaco, tipo e raio. O que veio de la e a
# organizacao, nao a cor.
#
# Papel de cada passo da escala:
#   1  fundo da tela e da barra do topo   7  borda de controle
#   2  superficie de cartao              8  borda de foco e de destaque
#   3  superficie sobreposta no cartao    9  texto terciario
#   4  fundo de controle                10  realce de superficie (ponteiro)
#   5  controle em repouso claro        11  texto secundario
#   6  borda de cartao                  12  texto primario

# Direcao desta paleta. scripts/ui/tema.gd le daqui para escolher a familia dos
# titulos; ferramentas/paleta/gerar_tokens.py escreve. Nao e regra de jogo, e etiqueta.
const DIRECAO := "B"
const DIRECAO_CONCEITO := "PAPEL"

# ------------------------------------------------------------------ espacos
# Escala de 4 px. Toda margem, respiro e distancia entre cartoes sai daqui.
const ESPACO_1 := 4.0
const ESPACO_2 := 8.0
const ESPACO_3 := 12.0
const ESPACO_4 := 16.0
const ESPACO_5 := 24.0
const ESPACO_6 := 32.0
const MARGEM_CARTAO := ESPACO_4
const MARGEM_TELA := ESPACO_4

# ------------------------------------------------------------------ tipografia
# Seis passos, do menor texto legivel ao titulo de marca. O piso e 12: abaixo disso o
# jogador no monitor de 1080p nao le, e a suite de acessibilidade reprova.
const TEXTO_1 := 13
const TEXTO_2 := 14
const TEXTO_3 := 17
const TEXTO_4 := 19
const TEXTO_5 := 23
const TEXTO_6 := 28
const TEXTO_LEGENDA := TEXTO_1
const TEXTO_NOTA := TEXTO_2
const TEXTO_CORPO := TEXTO_3
const TEXTO_DESTAQUE := TEXTO_4
const TEXTO_TITULO := TEXTO_5
const TEXTO_MARCA := TEXTO_6

# ------------------------------------------------------------------ raios
const RAIO_BARRA := 1
const RAIO_CONTROLE := 4
const RAIO_CARTAO := 6
const RAIO_TELA := 8

# ------------------------------------------------------------------ cores
# Escala de 12 passos. As alfas de 1 a 5 sao 1.0 de proposito: o pixel do cartao no
# PNG tem de ser exatamente o token, senao medir a direcao na captura vira chute.
const CINZA_1 := Color(0.1098, 0.0902, 0.0667, 1.0)
const CINZA_2 := Color(0.9608, 0.9333, 0.8784, 1.0)
const CINZA_3 := Color(0.9765, 0.9686, 0.9451, 1.0)
const CINZA_4 := Color(0.6392, 0.5137, 0.3451, 1.0)
const CINZA_5 := Color(0.702, 0.5922, 0.4471, 1.0)
const CINZA_6 := Color(0.2275, 0.1804, 0.1098, 0.74)
const CINZA_7 := Color(0.2275, 0.1804, 0.1098, 0.82)
const CINZA_8 := Color(0.2275, 0.1804, 0.1098, 0.9)
const CINZA_9 := Color(0.4824, 0.3882, 0.2588, 1.0)
const CINZA_10 := Color(0.8629, 0.6935, 0.4659, 1.0)
const CINZA_11 := Color(0.1647, 0.1176, 0.0706, 1.0)
const CINZA_12 := Color(0.1216, 0.0863, 0.051, 1.0)

# Cores de estado e de recurso. Uma por significado; cada uma foi medida como texto
# sobre o cartao e sobre a placa, nao so como mancha.
const AMBAR := Color(0.5176, 0.3333, 0.0588, 1.0)
const VERDE := Color(0.1922, 0.3961, 0.149, 1.0)
const VERMELHO := Color(0.6431, 0.1294, 0.0706, 1.0)
const AZUL := Color(0.1608, 0.349, 0.4824, 1.0)
const ROXO := Color(0.3882, 0.2392, 0.4941, 1.0)
const CIVILIZACAO := Color(0.098, 0.3412, 0.3922, 1.0)

# Tinta dos emblemas de delta (hud.gd, em _desenhar_motivos). O emblema tem fundo da propria cor a
# 10%, e isso derruba a tinta: por isso as duas tem variante propria, medida sobre o
# fundo do emblema e nao sobre o cartao.
static func vermelho_do_emblema() -> Color:
	return VERMELHO_DO_EMBLEMA

static func verde_do_emblema() -> Color:
	return VERDE_DO_EMBLEMA

# ------------------------------------------------------------------ elevacao
# Quanto mais alto o cartao, mais escura a cortina atras dele e mais forte a borda.
const ELEVACAO_MAPA := 0
const ELEVACAO_CARTAO := 1
const ELEVACAO_TELA := 2
const CORTINA_DA_TELA := 0.92
const CORTINA_DO_MENU := 1.0
const SOMBRA_DA_TELA := 18

# ------------------------------------------------------------------ interacao
const APAGADO := 0.45
const RECUADO := 0.55
const TINTA_SOBRE_COR := Color(0.9608, 0.9333, 0.8784, 1.0)

# ------------------------------------------------------------------ acao
# Medidas do botao de acao, do kit Dev Libraries (biblioteca ReUI, MIT).
const ALTURA_ACAO_PEQUENA := 32.0
const ALTURA_ACAO_PADRAO := 36.0
const ALTURA_ACAO_GRANDE := 40.0
const PADDING_ACAO := 10.0
const PADDING_ACAO_PEQUENA := 8.0
const ESPACO_ACAO_TECLA := 6.0
const RAIO_ACAO := RAIO_CONTROLE
const LARGURA_MINIMA_ACAO := 64.0
const TEXTO_ACAO := TEXTO_2

const ALTURA_TECLA := 20.0
const LARGURA_TECLA := 20.0
const RAIO_TECLA := RAIO_BARRA
const TEXTO_TECLA := TEXTO_1
const FUNDO_TECLA := CINZA_6
const BORDA_TECLA := CINZA_7
const TINTA_TECLA := TEXTO_SECUNDARIO
const FUNDO_TECLA_SOBRE_PRIMARIA := 0.12
const TINTA_TECLA_SOBRE_PRIMARIA := 0.70

# ------------------------------------------------------------------ estados
const APAGADO_DO_CONTROLE := 0.5
const ANEL_DE_FOCO := 3.0
const TINTA_DO_ANEL := 0.5

# ------------------------------------------------------------------ perigo
# Fundo na cor de perigo a 10% sobre a placa de acoes, texto na cor de perigo, que sobe
# a 20% no cursor. Botao vermelho cheio nao entra: o ataque e o mais caro, nao o mais
# importante, e caro se le pelo texto.
const FUNDO_DE_PERIGO := 0.10
const FUNDO_DE_PERIGO_SOBRE := 0.20

const SEPARADOR_DE_GRUPO := 1.0
const TETO_DE_ACOES_POR_LINHA := 3
const LINHAS_DE_ACOES := 2

const MARGEM_COMPACTA := ESPACO_4
const MARGEM_DIALOGO := ESPACO_5
const RAIO_DIALOGO := RAIO_TELA

# ------------------------------------------------------------------ nomes semanticos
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

# ------------------------------------------------------------------ barra do topo
# A barra do topo e desenhada com FUNDO (_barra_superior, em hud.gd) e nao com CARTAO.
# Numa direcao de papel claro a tinta do cartao desaparece ali, entao a barra tem as tintas
# dela. Nas direcoes escuras os valores sao iguais aos do cartao: o patch nao muda nada.
const BORDA_DO_TOPO := Color(0.9608, 0.9333, 0.8784, 1.0)
const TINTA_DO_TOPO := Color(0.9529, 0.9333, 0.902, 1.0)
const TINTA_SECUNDARIA_DO_TOPO := Color(0.8863, 0.851, 0.7843, 1.0)
const TINTA_FRACA_DO_TOPO := Color(0.7922, 0.7451, 0.651, 1.0)
const OURO_DO_TOPO := Color(0.9412, 0.7882, 0.4824, 1.0)
const CIENCIA_DO_TOPO := Color(0.6863, 0.8157, 0.9098, 1.0)
const CULTURA_DO_TOPO := Color(0.8392, 0.7569, 0.8941, 1.0)
# A felicidade entrou na faixa na fatia 1 do rework da HUD (14/12/2026). O verde e o papel de
# "ganho" no vocabulario do jogo, e a tinta do topo precisa ser clara para sobreviver ao FUNDO
# escuro da fita: 11,72:1 medido contra ele, na mesma faixa do ouro (11,31) e da ciencia (11,03).
const FELICIDADE_DO_TOPO := Color(0.7412, 0.8588, 0.6431, 1.0)

const VERDE_DO_EMBLEMA := Color(0.1922, 0.3961, 0.149, 1.0)
const VERMELHO_DO_EMBLEMA := Color(0.6431, 0.1294, 0.0706, 1.0)

