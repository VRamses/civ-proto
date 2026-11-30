extends RefCounted
# Modelo de terreno puro: sem malha, sem nó e sem câmera.
# É a única fonte da fórmula de altura. A view (hex_grid.gd) só desenha o que este arquivo calcula.

const R := 1.0
const SQRT3 := 1.7320508075688772
# Vizinhos na axial: leste, nordeste, noroeste, oeste, sudoeste, sudeste.
const DIRS := [
	Vector2i(1, 0), Vector2i(1, -1), Vector2i(0, -1),
	Vector2i(-1, 0), Vector2i(-1, 1), Vector2i(0, 1),
]
# Cortes de forma que separam um terreno do outro.
const CORTE_AGUA := 0.32
const CORTE_CAMPO := 0.48
const CORTE_FLORESTA := 0.60
const CORTE_COLINA := 0.72
const CORTE_MONTANHA := 0.84
const TIPOS := ["água", "planície", "campo", "floresta", "colina", "montanha"]

var largura := 34
var altura := 24
var semente := 0

var _formas := {}
var _ruido := FastNoiseLite.new()
var _detalhe := FastNoiseLite.new()


func gerar(semente_nova: int, largura_nova := 34, altura_nova := 24) -> void:
	semente = semente_nova
	largura = largura_nova
	altura = altura_nova

	_ruido.seed = semente
	_ruido.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_ruido.frequency = 0.045
	_ruido.fractal_octaves = 5
	_ruido.fractal_gain = 0.5

	_detalhe.seed = semente + 71
	_detalhe.noise_type = FastNoiseLite.TYPE_SIMPLEX
	_detalhe.frequency = 0.4

	_formas.clear()
	for linha in range(altura):
		for coluna in range(largura):
			var p := Vector2i(coluna, linha)
			_formas[p] = _calcular_forma(p)


func centro(p: Vector2i) -> Vector2:
	return Vector2(SQRT3 * R * (float(p.x) + float(p.y) * 0.5), 1.5 * R * float(p.y))


func _calcular_forma(p: Vector2i) -> float:
	var c := centro(p)
	var n := _ruido.get_noise_2d(c.x, c.y)
	var forma := (n + 1.0) * 0.5

	# Queda radial: a borda do mapa vira oceano e o continente fica no meio.
	var nx := float(p.x) / float(maxi(largura - 1, 1)) * 2.0 - 1.0
	var ny := float(p.y) / float(maxi(altura - 1, 1)) * 2.0 - 1.0
	var dist := sqrt(nx * nx * 0.8 + ny * ny * 1.15)
	forma -= pow(clampf(dist, 0.0, 1.4), 2.6) * 0.9

	var speck := _detalhe.get_noise_2d(c.x * 4.0, c.y * 4.0)
	return clampf(forma + speck * 0.035, 0.0, 1.0)


func existe(p: Vector2i) -> bool:
	return _formas.has(p)


func forma(p: Vector2i) -> float:
	return float(_formas.get(p, -1.0))


func tipo(p: Vector2i) -> String:
	var f := forma(p)
	if f < 0.0:
		return ""
	if f < CORTE_AGUA:
		return "água"
	if f < CORTE_CAMPO:
		return "planície"
	if f < CORTE_FLORESTA:
		return "campo"
	if f < CORTE_COLINA:
		return "floresta"
	if f < CORTE_MONTANHA:
		return "colina"
	return "montanha"


# Altura relativa do topo do hexágono, a mesma que a view levanta em 3D.
func altura_relativa(p: Vector2i) -> float:
	var f := forma(p)
	if f < CORTE_AGUA:
		return 0.0
	if f < CORTE_CAMPO:
		return 0.10 + (f - CORTE_AGUA) * 0.9
	if f < CORTE_FLORESTA:
		return 0.16 + (f - CORTE_CAMPO) * 1.1
	if f < CORTE_COLINA:
		return 0.28 + (f - CORTE_FLORESTA) * 1.3
	if f < CORTE_MONTANHA:
		return 0.55 + (f - CORTE_COLINA) * 2.6
	return 1.35 + (f - CORTE_MONTANHA) * 6.5


func passavel(p: Vector2i) -> bool:
	var t := tipo(p)
	return t != "" and t != "água" and t != "montanha"


func custo_movimento(p: Vector2i) -> int:
	var t := tipo(p)
	if t == "floresta" or t == "colina":
		return 2
	if t == "" or t == "água" or t == "montanha":
		return 0
	return 1


func vizinhos(p: Vector2i) -> Array:
	var saida := []
	for d in DIRS:
		var n: Vector2i = p + d
		if existe(n):
			saida.append(n)
	return saida


func terrenos_passaveis() -> Array:
	var saida := []
	for p in _formas.keys():
		if passavel(p):
			saida.append(p)
	saida.sort_custom(func(a, b): return a.y < b.y or (a.y == b.y and a.x < b.x))
	return saida


# Assinatura do terreno, para provar que a mesma semente gera o mesmo mapa.
func assinatura() -> String:
	var partes := PackedStringArray()
	partes.append("mapa:%d:%dx%d" % [semente, largura, altura])
	for linha in range(altura):
		var linha_txt := ""
		for coluna in range(largura):
			linha_txt += tipo(Vector2i(coluna, linha)) + "|"
		partes.append(linha_txt)
	return "\n".join(partes)
