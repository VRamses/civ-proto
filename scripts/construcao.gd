extends RefCounted
# Vista da cidade: o que desenhar em cima de uma casa que tem cidade.
# Lê só o estado que a simulação já guarda (dono, população e a lista de edifícios) e devolve
# a lista de prédios. Nenhuma regra de jogo mora aqui: quem decide o que a cidade tem é
# scripts/sim/jogo.gd, e esta vista só desenha.
#
# Enquanto não houver kit de construção, a malha de cada prédio é gerada em código, no mesmo
# espírito do resto do projeto: nenhum arquivo de modelo, nenhum sprite, tudo triângulo contado.
# A cor entra por vértice (paredes claras, telhado na cor do dono), então um prédio inteiro
# custa uma chamada de desenho e um material só.

const TETO_TRIANGULOS := 192        # por cidade desenhada
const TETO_POR_PREDIO := 40         # nenhum prédio sozinho passa disto

const ESCALA_DA_VILA := 1.15        # quanto o prédio cresce, para a vila ler de longe
const ESPALHAMENTO := 0.34          # quanto o lugar dentro do hexágono se afasta do centro
const PRACA_RAIO := 0.52            # praça elevada que assenta a vila no tampo da casa
const PRACA_ALTURA := 0.15         # o miolo do tampo fica em 0,12: a praça tem que passar dele

# Cada prédio é um dos seis arquétipos abaixo. O id vem do catálogo data/sim/edificios.json.
const ARQUETIPO := {
	"monumento": "torre", "catedral": "torre", "templo": "torre", "observatorio": "torre",
	"aqueduto": "torre",
	"muralha": "muro", "quartel": "muro",
	"mercado": "mercado", "celeiro": "mercado", "granja": "mercado", "porto": "mercado",
	"estacao_ferroviaria": "mercado",
	"fabrica": "oficina", "forja": "oficina", "oficina": "oficina", "mina_ouro": "oficina",
	"olaria": "oficina",
	"biblioteca": "estudo", "escola_escribas": "estudo", "universidade": "estudo",
	"academia": "estudo", "imprensa": "estudo", "teatro": "estudo", "banco": "estudo",
}

# Lugares dentro do hexágono, em fração do raio. O primeiro é o centro, onde fica o prédio
# principal; os outros cinco cabem na área do tampo sem encostar na borda.
const LUGARES := [
	Vector3(0.0, 0.0, 0.10),
	Vector3(-0.34, 0.0, -0.24),
	Vector3(0.34, 0.0, -0.24),
	Vector3(-0.40, 0.0, 0.34),
	Vector3(0.40, 0.0, 0.34),
	Vector3(0.0, 0.0, -0.46),
]

const CASAS_POR_POPULACAO := 3      # população 1 desenha 1 casa, população 3 ou mais desenha 3
const MAXIMO_EDIFICIOS := 3         # o resto da lista de edifícios fica só no painel

const PAREDE := Color(0.30, 0.26, 0.19)
const PEDRA := Color(0.26, 0.24, 0.21)
const MADEIRA := Color(0.18, 0.13, 0.08)

var _malhas := {}
var _material_unico: StandardMaterial3D


# Lista de prédios de uma cidade, do mais importante para o menos.
# Cada item é {arquetipo, lugar, escala, principal}. A ordem é estável: mesma cidade, mesma lista.
func predios(c: Dictionary) -> Array:
	var lista := []
	var populacao := int(c.get("populacao", 1))
	var quantidade_casas := clampi(populacao, 1, CASAS_POR_POPULACAO)
	var escalas := [1.00, 0.82, 0.90]
	lista.append({"arquetipo": "casa", "escala": escalas[0], "principal": true})
	for i in range(1, quantidade_casas):
		lista.append({"arquetipo": "casa", "escala": escalas[i], "principal": false})
	var edificios: Array = c.get("edificios", [])
	var vistos := 0
	for ed_id in edificios:
		if vistos >= MAXIMO_EDIFICIOS:
			break
		var arquetipo: String = ARQUETIPO.get(String(ed_id), "casa")
		lista.append({"arquetipo": arquetipo, "escala": 1.0, "principal": false})
		vistos += 1
	if lista.size() > LUGARES.size():
		lista.resize(LUGARES.size())
	# O giro da lista usa o id da cidade: duas cidades de mesmo tamanho não saem iguais.
	var deslocamento := int(c.get("id", 0)) % LUGARES.size()
	var espelhar := -1.0 if int(c.get("id", 0)) % 2 == 1 else 1.0
	for i in range(lista.size()):
		var lugar: Vector3 = LUGARES[(i + deslocamento) % LUGARES.size()]
		lugar.x *= espelhar
		lista[i]["lugar"] = lugar * ESPALHAMENTO
	return lista


# Triângulos que a cidade desenhada custa. Sai da malha de verdade, não de uma tabela.
func triangulos(c: Dictionary, cor_do_dono := Color.WHITE) -> int:
	var total := 0
	for p in predios(c):
		total += triangulos_do_predio(String(p["arquetipo"]), cor_do_dono)
	return total


func triangulos_do_predio(arquetipo: String, cor_do_dono := Color.WHITE) -> int:
	var desenho := malha(arquetipo, cor_do_dono)
	if desenho == null:
		return 0
	return desenho.get_faces().size() / 3


# Monta os prédios debaixo de um nó já posicionado no centro do tampo da casa.
# Devolve quantos triângulos foram desenhados, para a prova de cena conferir o orçamento.
func montar(pai: Node3D, c: Dictionary, cor_do_dono: Color) -> int:
	var total := 0
	for p in predios(c):
		var arquetipo := String(p["arquetipo"])
		var desenho := malha(arquetipo, cor_do_dono)
		if desenho == null:
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = desenho
		mi.material_override = material_unico()
		var lugar: Vector3 = p["lugar"]
		var escala := float(p["escala"]) * ESCALA_DA_VILA
		mi.position = Vector3(lugar.x * ESCALA_DA_VILA, PRACA_ALTURA, lugar.z * ESCALA_DA_VILA)
		mi.rotation.y = float(int(c.get("id", 0)) % 3) * 0.42
		mi.scale = Vector3(escala, escala, escala)
		pai.add_child(mi)
		total += triangulos_do_predio(arquetipo, cor_do_dono)
	return total


# ------------------------------------------------------------------ material

func material_unico() -> StandardMaterial3D:
	if _material_unico != null:
		return _material_unico
	var mat := StandardMaterial3D.new()
	# A cor de cada face vem do vértice, então o material é um só para toda a cidade.
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color.WHITE
	mat.roughness = 0.82
	_material_unico = mat
	return mat


# ------------------------------------------------------------------ malha em código

func malha(arquetipo: String, cor_do_dono: Color) -> ArrayMesh:
	var chave := "%s|%s" % [arquetipo, cor_do_dono.to_html(false)]
	if _malhas.has(chave):
		return _malhas[chave] as ArrayMesh
	var telhado := _cor_do_telhado(arquetipo, cor_do_dono)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)          # normal por face: low poly de faceta, igual ao terreno
	match arquetipo:
		"torre":
			_bloco(st, Vector3(-0.105, 0.0, -0.105), Vector3(0.105, 0.52, 0.105), PEDRA)
			_piramide(st, 0.155, 0.22, 0.52, telhado)
		"muro":
			_bloco(st, Vector3(-0.34, 0.0, -0.06), Vector3(0.34, 0.22, 0.06), PEDRA)
			_bloco(st, Vector3(-0.34, 0.22, -0.09), Vector3(-0.24, 0.34, 0.09), PEDRA)
			_bloco(st, Vector3(0.24, 0.22, -0.09), Vector3(0.34, 0.34, 0.09), PEDRA)
		"mercado":
			_bloco(st, Vector3(-0.23, 0.0, -0.16), Vector3(0.23, 0.18, 0.16), PAREDE)
			_bloco(st, Vector3(-0.27, 0.18, -0.22), Vector3(0.27, 0.24, 0.22), telhado)
		"oficina":
			_bloco(st, Vector3(-0.16, 0.0, -0.14), Vector3(0.16, 0.24, 0.14), MADEIRA)
			_bloco(st, Vector3(0.00, 0.24, -0.09), Vector3(0.07, 0.44, -0.02), PEDRA)
		"estudo":
			_bloco(st, Vector3(-0.19, 0.0, -0.15), Vector3(0.19, 0.30, 0.15), PAREDE)
			_telhado(st, 0.23, 0.26, 0.15, 0.30, telhado)
		_:
			_bloco(st, Vector3(-0.130, 0.0, -0.130), Vector3(0.130, 0.17, 0.130), PAREDE)
			_telhado(st, 0.175, 0.22, 0.130, 0.17, telhado)
			# Chaminé: dois triângulos de silhueta que fazem a casa ler como casa de longe.
			_bloco(st, Vector3(0.070, 0.17, 0.055), Vector3(0.110, 0.29, 0.100), PEDRA)
	var final := st.commit()
	_malhas[chave] = final
	return final


# Praça hexagonal elevada: assenta a vila no tampo da casa sem flutuar e já mostra o dono pela
# cor do piso. São 12 triângulos, uma chamada de desenho.
func praca(cor_do_dono: Color) -> ArrayMesh:
	var chave := "praca|%s" % cor_do_dono.to_html(false)
	if _malhas.has(chave):
		return _malhas[chave] as ArrayMesh
	# Terra batida da praça: escura de propósito, para o casario claro saltar em cima dela.
	var piso := Color(0.115, 0.095, 0.070).lerp(cor_do_dono.darkened(0.50), 0.25)
	var lateral := piso.darkened(0.28)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var cantos := []
	for i in range(6):
		var ang := deg_to_rad(60.0 * i - 30.0)
		cantos.append(Vector3(cos(ang) * PRACA_RAIO, 0.0, sin(ang) * PRACA_RAIO))
	for i in range(6):
		var a: Vector3 = cantos[i]
		var b: Vector3 = cantos[(i + 1) % 6]
		var b_topo := Vector3(b.x, PRACA_ALTURA, b.z)
		var a_topo := Vector3(a.x, PRACA_ALTURA, a.z)
		_triangulo(st, Vector3.ZERO + Vector3(0.0, PRACA_ALTURA, 0.0), a_topo, b_topo, Vector3.UP, piso)
		var normal_lateral := Vector3(b.x - a.x, 0.0, b.z - a.z).cross(Vector3.UP).normalized()
		_quad(st, a, b, b_topo, a_topo, normal_lateral, lateral)
	var final := st.commit()
	_malhas[chave] = final
	return final

func _cor_do_telhado(arquetipo: String, cor_do_dono: Color) -> Color:
	if arquetipo == "muro":
		return PEDRA
	# Telhado de barro, com um toque da cor do dono: de longe o que se lê é telhado de vila,
	# e de perto a cor lembra de quem é a cidade.
	return Color(0.34, 0.10, 0.055).lerp(cor_do_dono.darkened(0.55), 0.18)


func _vertice(st: SurfaceTool, p: Vector3, normal: Vector3, cor: Color) -> void:
	st.set_normal(normal)
	st.set_color(cor)
	st.add_vertex(p)


func _triangulo(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, normal: Vector3, cor: Color) -> void:
	_vertice(st, a, normal, cor)
	_vertice(st, b, normal, cor)
	_vertice(st, c, normal, cor)


func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, normal: Vector3, cor: Color) -> void:
	_triangulo(st, a, b, c, normal, cor)
	_triangulo(st, a, c, d, normal, cor)


func _bloco(st: SurfaceTool, min_: Vector3, max_: Vector3, cor: Color) -> void:
	var x0 := min_.x
	var y0 := min_.y
	var z0 := min_.z
	var x1 := max_.x
	var y1 := max_.y
	var z1 := max_.z
	_quad(st, Vector3(x0, y1, z0), Vector3(x1, y1, z0), Vector3(x1, y1, z1), Vector3(x0, y1, z1), Vector3.UP, cor.lightened(0.10))
	_quad(st, Vector3(x0, y0, z1), Vector3(x1, y0, z1), Vector3(x1, y0, z0), Vector3(x0, y0, z0), Vector3.DOWN, cor.darkened(0.20))
	_quad(st, Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y1, z0), Vector3(x0, y1, z0), Vector3.FORWARD, cor.darkened(0.06))
	_quad(st, Vector3(x1, y0, z1), Vector3(x0, y0, z1), Vector3(x0, y1, z1), Vector3(x1, y1, z1), Vector3.BACK, cor.darkened(0.06))
	_quad(st, Vector3(x0, y0, z1), Vector3(x0, y0, z0), Vector3(x0, y1, z0), Vector3(x0, y1, z1), Vector3.LEFT, cor.darkened(0.12))
	_quad(st, Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(x1, y1, z1), Vector3(x1, y1, z0), Vector3.RIGHT, cor)


# Telhado de duas águas, com beiral maior que a parede: é o que dá silhueta de vila de longe.
func _telhado(st: SurfaceTool, beiral: float, altura: float, fundo: float, base: float, cor: Color) -> void:
	var h := base + altura
	_quad(st, Vector3(-beiral, base, fundo), Vector3(0.0, h, fundo), Vector3(0.0, h, -fundo),
		Vector3(-beiral, base, -fundo), Vector3(-1.0, 0.9, 0.0).normalized(), cor)
	_quad(st, Vector3(beiral, base, -fundo), Vector3(0.0, h, -fundo), Vector3(0.0, h, fundo),
		Vector3(beiral, base, fundo), Vector3(1.0, 0.9, 0.0).normalized(), cor.darkened(0.10))
	_triangulo(st, Vector3(-beiral, base, fundo), Vector3(beiral, base, fundo), Vector3(0.0, h, fundo),
		Vector3.BACK, cor.darkened(0.18))
	_triangulo(st, Vector3(beiral, base, -fundo), Vector3(-beiral, base, -fundo), Vector3(0.0, h, -fundo),
		Vector3.FORWARD, cor.darkened(0.18))


func _piramide(st: SurfaceTool, raio: float, altura: float, base: float, cor: Color) -> void:
	var topo := Vector3(0.0, base + altura, 0.0)
	var cantos := [
		Vector3(-raio, base, -raio), Vector3(raio, base, -raio),
		Vector3(raio, base, raio), Vector3(-raio, base, raio),
	]
	for i in range(4):
		var a: Vector3 = cantos[i]
		var b: Vector3 = cantos[(i + 1) % 4]
		var normal := (b - a).cross(topo - a).normalized()
		_triangulo(st, a, b, topo, normal, cor if i % 2 == 0 else cor.darkened(0.12))
