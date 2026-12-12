extends RefCounted
# Modelo de terreno puro: sem malha, sem nó e sem câmera.
# É a única fonte da fórmula de altura. A view (hex_grid.gd) só desenha o que este arquivo calcula.
#
# A camada de recurso também mora aqui, e só aqui: recurso é derivado da semente e do terreno,
# igual ao relevo, então não entra no retrato salvo e não pode divergir do mapa que ele descreve.
# A regra do sorteio fica em scripts/sim/recursos.gd; este arquivo só guarda o resultado e o
# entrega pronto, uma vez por mapa.

const RECURSOS := preload("res://scripts/sim/recursos.gd")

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
# Relevo em degraus. O chão de terra mais baixo fica em ALTURA_DO_CHAO e cada nível sobe
# PASSO_DE_NIVEL; o degrau é o que a câmera consegue enxergar como escarpa, e a diferença contínua
# de antes (0,01 a 0,04 entre vizinhos, menos de um pixel e meio) não aparecia.
const ESCALA_DA_FORMA := 1.15
const ALTURA_DO_CHAO := 0.10
const PASSO_DE_NIVEL := 0.45
const NIVEL_MAX := 4
# Ruido acima do qual a cordilheira inteira sobe para o nivel de cima, o unico que ganha neve.
const NIVEL_SOCIAL_DA_SERRA := 0.05
const NIVEL_DO_TIPO := {
	"planície": 0,
	"campo": 1,
	"floresta": 1,
	"colina": 2,
	"montanha": 3,
}

var largura := 34
var altura := 24
var semente := 0

var _formas := {}
var _ruido := FastNoiseLite.new()
var _detalhe := FastNoiseLite.new()
var _relevo := FastNoiseLite.new()
# Nivel por cordilheira: preenchido de uma vez em _preencher_niveis_da_serra().
var _niveis_da_serra := {}
# Casa -> id do recurso, e o catalogo que o sorteio leu. Preenchido na primeira pergunta, nao em
# gerar(): mapa que ninguem consulta nao paga o sorteio, e a suite do mapa gera dezenas.
var recursos := {}
var catalogo_recursos := {}
var _recursos_prontos := false


func gerar(semente_nova: int, largura_nova := 34, altura_nova := 24) -> void:
	_niveis_da_serra.clear()
	# Dicionario novo em vez de clear(): catalogo_recursos pode ser o mesmo objeto que outro mapa
	# ou o cache do modulo esta lendo, e limpar aqui apagava a tabela debaixo dos pes de quem ja
	# tinha consultado. A suite dos recursos pegou exatamente isso.
	recursos = {}
	catalogo_recursos = {}
	_recursos_prontos = false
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

	# Relevo lento de propósito: em 0,11 de frequência uma ondulação cobre dezenas de casas, então o
	# degrau vira platô com escarpa em vez de confete de um hexágono.
	_relevo.seed = semente + 137
	_relevo.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_relevo.frequency = 0.11
	_relevo.fractal_octaves = 2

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
	# O ruído de forma tem desvio 0,24 e quase nunca passa de 0,70 em módulo, então (n mais 1)/2
	# ficava entre 0,15 e 0,85 e não alcançava os cortes altos: montanha dava 0,0% do mapa em oito
	# sementes e colina ficava abaixo de 2%. A escala estica a forma para preencher 0..1.
	var forma := 0.5 + n * ESCALA_DA_FORMA

	# Queda radial: a borda do mapa vira oceano e o continente fica no meio.
	var nx := float(p.x) / float(maxi(largura - 1, 1)) * 2.0 - 1.0
	var ny := float(p.y) / float(maxi(altura - 1, 1)) * 2.0 - 1.0
	var dist := sqrt(nx * nx * 0.8 + ny * ny * 1.15)
	# A queda radial abre o oceano da borda sem comer o continente: com 2,6 e 0,90 a terra ficava em
	# 24% do mapa, ilha pequena demais para duas civilizações. Com 4,4 e 0,24 fica entre 48% e 61%.
	forma -= pow(clampf(dist, 0.0, 1.4), 4.4) * 0.24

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


# Nível de relevo da casa, de 0 a NIVEL_MAX. O bioma dá o degrau de partida e um ruído lento levanta
# ou afunda regiões inteiras, para o relevo virar platô e escarpa. Água é sempre nível 0.
func nivel(p: Vector2i) -> int:
	var t := tipo(p)
	if t == "" or t == "água":
		return 0
	if t == "montanha":
		# Uma cordilheira sobe num degrau so. Com o empurrao de ruido cada casa de serra podia cair em
		# nivel 3 ou 4, e a diferenca de 0,45 entre elas virava parede dentro da propria serra: a
		# captura de 09/12/2026 mostrou a cordilheira como tabuleiro de placas. Agora o degrau e
		# sorteado uma vez por cordilheira, e a superficie da serra encontra o mesmo plano em toda a
		# extensao da massa. A neve continua existindo nas cordilheiras sorteadas para o nivel de cima.
		return _nivel_da_cordilheira(p)
	var base := int(NIVEL_DO_TIPO.get(t, 0))
	var c := centro(p)
	var r := _relevo.get_noise_2d(c.x, c.y)
	var empurrao := 0
	if r > 0.38:
		empurrao = 1
	elif r < -0.38:
		empurrao = -1
	return clampi(base + empurrao, 0, NIVEL_MAX)


func _nivel_da_cordilheira(p: Vector2i) -> int:
	if _niveis_da_serra.is_empty():
		_preencher_niveis_da_serra()
	return int(_niveis_da_serra.get(p, int(NIVEL_DO_TIPO["montanha"])))


func _preencher_niveis_da_serra() -> void:
	# Junta as casas de montanha ligadas por aresta, sorteia o degrau pelo ruido lento no centro da
	# cordilheira e grava o mesmo nivel em todas as casas do grupo.
	var casas: Array = _formas.keys()
	for p in casas:
		var casa: Vector2i = p
		if tipo(casa) != "montanha" or _niveis_da_serra.has(casa):
			continue
		var fila: Array = [casa]
		var grupo: Array = []
		var visto := {casa: true}
		while not fila.is_empty():
			var atual: Vector2i = fila.pop_back()
			grupo.append(atual)
			for d in DIRS:
				var viz: Vector2i = atual + d
				if visto.has(viz) or not existe(viz) or tipo(viz) != "montanha":
					continue
				visto[viz] = true
				fila.append(viz)
		var soma := Vector2.ZERO
		for g in grupo:
			soma += centro(g)
		var meio := soma / float(grupo.size())
		var degrau := int(NIVEL_DO_TIPO["montanha"])
		if _relevo.get_noise_2d(meio.x, meio.y) > NIVEL_SOCIAL_DA_SERRA:
			degrau += 1
		degrau = mini(degrau, NIVEL_MAX)
		for g in grupo:
			_niveis_da_serra[g] = degrau


# Altura do topo do hexágono, a mesma que a view levanta em 3D. É degrau inteiro: vizinhos que estão
# no mesmo nível têm exatamente a mesma altura, e a casa que sobe um nível sobe PASSO_DE_NIVEL.
func altura_relativa(p: Vector2i) -> float:
	if tipo(p) == "" or tipo(p) == "água":
		return 0.0
	return ALTURA_DO_CHAO + float(nivel(p)) * PASSO_DE_NIVEL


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
			linha_txt += tipo(Vector2i(coluna, linha)) + str(nivel(Vector2i(coluna, linha))) + "|"
		partes.append(linha_txt)
	return "\n".join(partes)


# ------------------------------------------------------------------ camada de recurso

# Sorteia os recursos na primeira pergunta. Não fica em gerar() porque mapa que ninguém consulta
# não deve pagar o sorteio, e a mesma semente sempre dá o mesmo resultado: o estado aqui é cache,
# não verdade separada.
func _preparar_recursos() -> void:
	if _recursos_prontos:
		return
	_recursos_prontos = true
	# Copia defensiva: o modulo guarda a tabela num cache compartilhado e este mapa nao pode ser
	# o dono dela, nem por acidente.
	catalogo_recursos = RECURSOS.carregar().duplicate(true)
	recursos = RECURSOS.colocar(catalogo_recursos, self)


# O id do recurso que nasceu nesta casa, ou "" quando a casa está limpa.
func recurso(p: Vector2i) -> String:
	_preparar_recursos()
	return String(recursos.get(p, ""))


func tem_recurso(p: Vector2i) -> bool:
	return not recurso(p).is_empty()


# Quanto o recurso desta casa soma ao rendimento dela, nas cinco chaves de territorio.gd. Casa
# limpa devolve tudo zerado, e o dicionário sai novo a cada chamada.
func rendimento_do_recurso(p: Vector2i) -> Dictionary:
	var recurso_id := recurso(p)
	return RECURSOS.rendimento(catalogo_recursos, recurso_id)


# Nome do recurso desta casa, para o painel. Casa limpa devolve "".
func nome_do_recurso(p: Vector2i) -> String:
	var recurso_id := recurso(p)
	if recurso_id.is_empty():
		return ""
	return RECURSOS.nome(catalogo_recursos, recurso_id)


# Quantas casas têm recurso. Leitura curta para o painel e para as provas.
func recursos_colocados() -> int:
	_preparar_recursos()
	return recursos.size()


# Casa -> id do recurso, para percorrer. Prepara a camada na primeira chamada, então quem varre
# o mapa do jogo não precisa lembrar do sorteio preguiçoso. O dicionário é o interno: leia, não
# mexa.
func casas_com_recurso() -> Dictionary:
	_preparar_recursos()
	return recursos


# Assinatura da camada, separada da assinatura do terreno de propósito: a do terreno é contrato
# fechado de várias provas antigas, e recurso é camada nova que precisa da sua própria.
func assinatura_dos_recursos() -> String:
	_preparar_recursos()
	var partes := PackedStringArray()
	partes.append("recursos:%d:%dx%d" % [semente, largura, altura])
	for linha in range(altura):
		var linha_txt := ""
		for coluna in range(largura):
			linha_txt += recurso(Vector2i(coluna, linha)) + "|"
		partes.append(linha_txt)
	return "\n".join(partes)
