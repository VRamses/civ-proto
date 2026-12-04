extends Control
# Emblema de civilização: uma forma geométrica fechada, desenhada com as primitivas do
# CanvasItem (draw_polyline, draw_colored_polygon, draw_arc, draw_circle, draw_line).
# Sem imagem, sem textura e sem fonte de ícone: o emblema é geometria pura, então amplia e
# reduz sem borrar e o mesmo desenho serve para a lista (16 px), para o cartão (32 px) e
# para a tela cheia de diplomacia.
#
# O vocabulário é fechado de propósito: oito formas, cada uma com silhueta que se distingue
# das outras mesmo pequena, e o dado do líder aponta para uma delas pelo nome, no campo
# "emblema". Forma fora da lista não desenha nada, e tools/validar.gd recusa o dado.
#
# Como nó:
#   var emblema := EMBLEMA.new()
#   emblema.forma = "cruz_grega"
#   emblema.cor = Color("#45C4C0")
#   emblema.size = Vector2(32, 32)
#
# Direto no _draw de outro nó, sem criar nó nenhum:
#   EMBLEMA.desenhar(self, "cruz_grega", Vector2(16, 16), 13.0, cor)
#
# O traço padrão é de 2 px e o parâmetro existe para quem precisar de 1 px no tamanho
# pequeno. O emblema nunca é o único portador do significado: ele anda junto do nome do povo
# e da cor, e por isso pode ser vazado ou cheio sem perder a leitura.

const ESPESSURA := 2.0
# As oito formas do vocabulário, na ordem em que aparecem na vitrine e no documento.
const FORMAS := [
	"losango_vazado",
	"chevron_duplo",
	"triangulo_duplo",
	"cruz_grega",
	"barra_e_ponto",
	"estrela_de_quatro",
	"circulo_cortado",
	"roda_de_quatro",
]

var forma := "losango_vazado"
var cor := Color(1.0, 1.0, 1.0)
var lado := 32.0
var espessura := ESPESSURA


func _draw() -> void:
	var d := minf(size.x, size.y)
	if d <= 0.0:
		d = lado
	if d <= 0.0:
		return
	desenhar(self, forma, size * 0.5, d * 0.5 - maxf(1.0, espessura), cor, espessura)


# Confere se o nome pertence ao vocabulário, sem desenhar nada. É o que o validador de dados
# e a vitrine usam para recusar um emblema inventado antes de chegar na tela.
static func validar(nome: String) -> bool:
	return FORMAS.has(nome)


# Desenha a forma centrada em "centro" com "raio" de meio lado. O alvo é qualquer CanvasItem,
# então serve tanto para um Control quanto para um Node2D.
static func desenhar(alvo: CanvasItem, nome: String, centro: Vector2, raio: float,
		tinta: Color, traco: float = ESPESSURA) -> void:
	if raio <= 0.0 or not FORMAS.has(nome):
		return
	match nome:
		"losango_vazado":
			_losango_vazado(alvo, centro, raio, tinta, traco)
		"chevron_duplo":
			_chevron_duplo(alvo, centro, raio, tinta, traco)
		"triangulo_duplo":
			_triangulo_duplo(alvo, centro, raio, tinta, traco)
		"cruz_grega":
			_cruz_grega(alvo, centro, raio, tinta)
		"barra_e_ponto":
			_barra_e_ponto(alvo, centro, raio, tinta)
		"estrela_de_quatro":
			_estrela_de_quatro(alvo, centro, raio, tinta)
		"circulo_cortado":
			_circulo_cortado(alvo, centro, raio, tinta, traco)
		"roda_de_quatro":
			_roda_de_quatro(alvo, centro, raio, tinta, traco)


# ------------------------------------------------------------------ formas vazadas

# Losango de contorno: quatro pontos cardeais. É o losango da bandeira do Brasil.
static func _losango_vazado(alvo: CanvasItem, centro: Vector2, raio: float, tinta: Color,
		traco: float) -> void:
	var pontos := PackedVector2Array([
		centro + Vector2(0.0, -raio),
		centro + Vector2(raio, 0.0),
		centro + Vector2(0.0, raio),
		centro + Vector2(-raio, 0.0),
	])
	_contorno(alvo, pontos, tinta, traco)


# Dois chevrons empilhados: o V da insígnia da legião romana, e o V de vitória.
static func _chevron_duplo(alvo: CanvasItem, centro: Vector2, raio: float, tinta: Color,
		traco: float) -> void:
	var meia := raio * 0.82
	var altura := raio * 0.46
	for i in 2:
		var topo := centro + Vector2(0.0, -raio * 0.55 + float(i) * raio * 0.58)
		var pontos := PackedVector2Array([
			topo + Vector2(-meia, 0.0),
			topo + Vector2(0.0, altura),
			topo + Vector2(meia, 0.0),
		])
		alvo.draw_polyline(pontos, tinta, traco, true)


# Dois triângulos lado a lado: as duas pirâmides do Egito.
static func _triangulo_duplo(alvo: CanvasItem, centro: Vector2, raio: float, tinta: Color,
		traco: float) -> void:
	var meia := raio * 0.56
	var altura := raio * 0.86
	for sinal in [-1.0, 1.0]:
		var c := centro + Vector2(float(sinal) * raio * 0.44, raio * 0.06)
		var pontos := PackedVector2Array([
			c + Vector2(0.0, -altura * 0.5),
			c + Vector2(meia, altura * 0.5),
			c + Vector2(-meia, altura * 0.5),
		])
		_contorno(alvo, pontos, tinta, traco)


# Anel aberto no topo, com a alidade atravessada: o limbo do astrolábio.
static func _circulo_cortado(alvo: CanvasItem, centro: Vector2, raio: float, tinta: Color,
		traco: float) -> void:
	alvo.draw_arc(centro, raio * 0.86, deg_to_rad(-52.0), deg_to_rad(232.0), 40, tinta, traco, true)
	var a := centro + Vector2(cos(deg_to_rad(200.0)), sin(deg_to_rad(200.0))) * raio * 0.74
	var b := centro + Vector2(cos(deg_to_rad(20.0)), sin(deg_to_rad(20.0))) * raio * 0.74
	alvo.draw_line(a, b, tinta, traco, true)


# Anel com quatro raios e miolo cheio: a roda de Ashoka.
static func _roda_de_quatro(alvo: CanvasItem, centro: Vector2, raio: float, tinta: Color,
		traco: float) -> void:
	alvo.draw_arc(centro, raio * 0.88, 0.0, TAU, 48, tinta, traco, true)
	alvo.draw_circle(centro, raio * 0.13, tinta)
	for i in 4:
		var ang := TAU * float(i) / 4.0 - PI * 0.5
		var dir := Vector2(cos(ang), sin(ang))
		alvo.draw_line(centro + dir * raio * 0.26, centro + dir * raio * 0.88, tinta, traco, true)


# ------------------------------------------------------------------ formas cheias

# Cruz grega de braços iguais: a cruz de São Jorge, da Inglaterra.
static func _cruz_grega(alvo: CanvasItem, centro: Vector2, raio: float, tinta: Color) -> void:
	var e := raio * 0.17
	var ponta := raio * 0.92
	var pontos := PackedVector2Array([
		centro + Vector2(-e, -ponta), centro + Vector2(e, -ponta), centro + Vector2(e, -e),
		centro + Vector2(ponta, -e), centro + Vector2(ponta, e), centro + Vector2(e, e),
		centro + Vector2(e, ponta), centro + Vector2(-e, ponta), centro + Vector2(-e, e),
		centro + Vector2(-ponta, e), centro + Vector2(-ponta, -e), centro + Vector2(-e, -e),
	])
	alvo.draw_colored_polygon(pontos, tinta)


# Barra horizontal com quatro pontos em cima: o numeral nove maia, cujo sistema conta com
# barras de cinco e pontos de um. É o glifo de pedra de Palenque. Dois pontos sobre uma barra
# viravam carinha sorridente em 32 px, então são quatro pontos, como no numeral de verdade.
static func _barra_e_ponto(alvo: CanvasItem, centro: Vector2, raio: float, tinta: Color) -> void:
	var meia := raio * 0.78
	var altura := raio * 0.20
	var topo := centro + Vector2(-meia, raio * 0.34 - altura * 0.5)
	alvo.draw_rect(Rect2(topo, Vector2(meia * 2.0, altura)), tinta)
	for k in 4:
		var x: float = -0.48 + 0.32 * float(k)
		alvo.draw_circle(centro + Vector2(x * raio, -raio * 0.30), raio * 0.132, tinta)


# Estrela de quatro pontas côncavas: a estrela da união e a rosa dos ventos do oeste.
static func _estrela_de_quatro(alvo: CanvasItem, centro: Vector2, raio: float, tinta: Color) -> void:
	var pontos := PackedVector2Array()
	for i in 8:
		var ang := -PI * 0.5 + TAU * float(i) / 8.0
		var r := raio if i % 2 == 0 else raio * 0.30
		pontos.append(centro + Vector2(cos(ang), sin(ang)) * r)
	alvo.draw_colored_polygon(pontos, tinta)


# ------------------------------------------------------------------ auxiliares

static func _contorno(alvo: CanvasItem, pontos: PackedVector2Array, tinta: Color, traco: float) -> void:
	var fechado := pontos.duplicate()
	fechado.append(pontos[0])
	alvo.draw_polyline(fechado, tinta, traco, true)
