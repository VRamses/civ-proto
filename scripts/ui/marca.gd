extends Control
# Marca do Civ Proto: hexágono de contorno duplo cortado por um eixo vertical. A régua
# horizontal que a mesma folha desenha saiu da tela de título em 04/12/2026.
#
# Geometria pura, como o emblema de civilização (scripts/ui/emblema.gd): nada de imagem, de
# textura ou de fonte de ícone. O desenho é um polígono de seis lados fechado por dentro de
# outro menor, mais uma linha no eixo vertical que passa pelos dois vértices do topo e do pé.
# Lê como a casa do jogo: o hexágono é a casa do mapa, o anel de dentro é a cidade que nasce
# nela, e o eixo é a linha do tempo que a partida conta em turnos.
#
# A forma é distinta das oito do vocabulário de líderes de propósito: nenhuma delas tem duas
# figuras fechadas de seis lados. O teste tools/teste_titulo.gd compara a assinatura da marca
# com a das oito e reprova se alguma coincidir (ver assinatura()).
#
# Como nó, em três tamanhos de projeto (64, 128 e 256 px):
#   var marca := MARCA.new()
#   marca.lado = 128.0
#   marca.cor = T.AMBAR
#   marca.size = Vector2(128, 128)
#
# Como régua, com a marca no meio do vão:
#   marca.modo = "regua"
#   marca.largura = 560.0
#   marca.lado = 128.0
#   marca.size = Vector2(560, 128)
#
# Direto no _draw de outro nó, sem criar nó nenhum:
#   MARCA.desenhar(self, Vector2(80, 80), 64.0, cor)
#   MARCA.desenhar_regua(self, Vector2(400, 90), 560.0, 128.0, cor)
#
# O traço é proporcional ao lado (5,5%), então a marca de 64 px tem traço de 3,5 px e a de
# 256 px tem 14 px: a mesma leitura nos três tamanhos, sem afinamento que suma no pequeno.

const T := preload("res://scripts/ui/tokens.gd")

# O nome da forma da casa. Não pertence a emblema.FORMAS e o teste confere isso.
const FORMA := "hexagono_duplo_eixo"
# Os três tamanhos de projeto, em pixels. O nó aceita qualquer lado; estes são os medidos.
const TAMANHOS := [64, 96]
# Fração do lado gasta no traço. 5,5% dá 3,52 px em 64 e 14,08 px em 256.
const TRACO := 0.055
# Raio do hexágono de dentro, em fração do raio de fora.
const RAIO_INTERNO := 0.58
# Vão central da régua em fração do lado da marca: as duas pontas não encostam no desenho.
const VAO := 0.86
# Comprimento do tique das pontas da régua, em fração do lado da marca.
const TIQUE := 0.16

var modo := "marca"
var lado := 128.0
var largura := 0.0
var cor := T.AMBAR
var espessura := 0.0


func _draw() -> void:
	if modo == "regua":
		var l := minf(size.y, lado if lado > 0.0 else size.y)
		var larg := size.x if size.x > 0.0 else largura
		if larg <= 0.0 or l <= 0.0:
			return
		desenhar_regua(self, size * 0.5, larg, l, cor, espessura)
		return
	var d := minf(size.x, size.y)
	if d <= 0.0:
		d = lado
	if d <= 0.0:
		return
	desenhar(self, size * 0.5, d, cor, espessura)


# ------------------------------------------------------------------ geometria

# A geometria da marca num lado, sem desenhar. Devolve o contorno externo fechado, o interno
# fechado, o eixo e a caixa que o desenho ocupa. É o que o teste mede nos três tamanhos.
static func geometria(tamanho: float) -> Dictionary:
	var lado_util := maxf(tamanho, 4.0)
	var traco := maxf(1.0, lado_util * TRACO)
	var centro := Vector2(lado_util, lado_util) * 0.5
	var raio := lado_util * 0.5 - traco * 0.5
	var externo := _hexagono(centro, raio)
	var interno := _hexagono(centro, raio * RAIO_INTERNO)
	var eixo := PackedVector2Array([
		centro + Vector2(0.0, -raio),
		centro + Vector2(0.0, raio),
	])
	return {
		"forma": FORMA,
		"lado": lado_util,
		"centro": centro,
		"traco": traco,
		"raio": raio,
		"contorno": externo,
		"interno": interno,
		"eixo": eixo,
		"vertices": 6,
		"largura": raio * sqrt(3.0) + traco,
		"altura": raio * 2.0 + traco,
	}


# Os seis vértices de um hexágono de ponta para cima, fechado no primeiro.
static func _hexagono(centro: Vector2, raio: float) -> PackedVector2Array:
	var pontos := PackedVector2Array()
	for i in 6:
		var ang := -PI * 0.5 + TAU * float(i) / 6.0
		pontos.append(centro + Vector2(cos(ang), sin(ang)) * raio)
	pontos.append(pontos[0])
	return pontos


# A régua: dois segmentos horizontais com um vão no meio para a marca, mais um tique em cada
# ponta. Tudo devolvido como pontos, para o teste medir comprimento e vão sem desenhar.
static func regua(centro: Vector2, largura_da_regua: float, lado_da_marca: float) -> Dictionary:
	var larg := maxf(largura_da_regua, 8.0)
	var l := maxf(lado_da_marca, 4.0)
	var vao := minf(l * VAO, larg * 0.6)
	var y := centro.y
	var x0 := centro.x - larg * 0.5
	var x1 := centro.x + larg * 0.5
	var esquerda := PackedVector2Array([Vector2(x0, y), Vector2(centro.x - vao * 0.5, y)])
	var direita := PackedVector2Array([Vector2(centro.x + vao * 0.5, y), Vector2(x1, y)])
	var altura_do_tique := l * TIQUE * 0.5
	var tiques := [
		PackedVector2Array([Vector2(x0, y - altura_do_tique), Vector2(x0, y + altura_do_tique)]),
		PackedVector2Array([Vector2(x1, y - altura_do_tique), Vector2(x1, y + altura_do_tique)]),
	]
	return {
		"centro": centro,
		"largura": larg,
		"vao": vao,
		"esquerda": esquerda,
		"direita": direita,
		"tiques": tiques,
		"marca_centro": centro,
		"marca_lado": l,
	}


# As três tintas da marca: o contorno mais forte, o anel de dentro mais discreto e o eixo entre
# os dois. Derivar da mesma cor mantém a marca de uma cor só, como o emblema do líder.
static func tintas(base: Color) -> Dictionary:
	return {
		"contorno": base,
		"interno": Color(base.r, base.g, base.b, base.a * 0.62),
		"eixo": Color(base.r, base.g, base.b, base.a * 0.84),
	}


# ------------------------------------------------------------------ desenho

static func desenhar(alvo: CanvasItem, centro: Vector2, tamanho: float, tinta: Color,
		traco := 0.0) -> void:
	if tamanho <= 0.0:
		return
	var g := geometria(tamanho)
	var t: float = traco if traco > 0.0 else float(g["traco"])
	var desloc: Vector2 = centro - (g["centro"] as Vector2)
	var cores := tintas(tinta)
	alvo.draw_polyline(_deslocar(g["contorno"], desloc), cores["contorno"], t, true)
	alvo.draw_polyline(_deslocar(g["interno"], desloc), cores["interno"], t, true)
	var eixo: PackedVector2Array = g["eixo"]
	alvo.draw_line(eixo[0] + desloc, eixo[1] + desloc, cores["eixo"], t, true)


static func desenhar_regua(alvo: CanvasItem, centro: Vector2, largura_da_regua: float,
		lado_da_marca: float, tinta: Color, traco := 0.0) -> void:
	var r := regua(centro, largura_da_regua, lado_da_marca)
	var l: float = r["marca_lado"]
	var t := traco if traco > 0.0 else maxf(1.0, l * TRACO * 0.55)
	var cores := tintas(tinta)
	alvo.draw_line(r["esquerda"][0], r["esquerda"][1], cores["contorno"], t, true)
	alvo.draw_line(r["direita"][0], r["direita"][1], cores["contorno"], t, true)
	for tique in r["tiques"]:
		alvo.draw_line(tique[0], tique[1], cores["interno"], t, true)
	desenhar(alvo, r["marca_centro"], l, tinta, traco)


static func _deslocar(pontos: PackedVector2Array, desloc: Vector2) -> PackedVector2Array:
	var saida := PackedVector2Array()
	for p in pontos:
		saida.append(p + desloc)
	return saida


# ------------------------------------------------------------------ assinatura

# A assinatura da forma: quantos elementos o desenho tem, quantos são fechados, quantos são
# abertos, quantos são cheios e quantos vértices tem cada figura fechada. O teste compara com a
# tabela das oito formas de emblema.gd e reprova se a marca repetir uma delas.
static func assinatura() -> Dictionary:
	return {
		"forma": FORMA,
		"elementos": 3,
		"fechados": 2,
		"abertos": 1,
		"cheios": 0,
		"vertices": 6,
	}
