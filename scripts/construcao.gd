extends RefCounted
# Vista da cidade: o que desenhar em cima de uma casa que tem cidade.
# Lê só o estado que a simulação já guarda (dono, população e a lista de edifícios) e devolve
# a lista de prédios. Nenhuma regra de jogo mora aqui: quem decide o que a cidade tem é
# scripts/sim/jogo.gd, e esta vista só desenha.
#
# A geometria de cada prédio vem do Blender: um .glb por arquétipo em assets/modelos/construcao/,
# escrito por ferramentas/blender/construcoes.py. A peça chega só com posição e normal, sem
# material e sem cor de vértice, então quem pinta é este arquivo, face por face, com a paleta da
# cidade e a cor do dono no telhado.
#
# A malha em código continua aqui como plano B: se o .glb faltar ou não servir, ela responde no
# lugar do arquivo, sem erro e sem aviso, e a cidade nunca fica sem prédio.
#
# A cor entra por vértice, então um prédio inteiro custa uma chamada de desenho e um material só.

const TETO_TRIANGULOS := 2190      # por cidade desenhada: 3 casas, dois muros e um estudo dão 1.994
const TETO_POR_PREDIO := 600       # nenhum prédio sozinho passa disto: o muro, o mais caro, mede 540

# Um .glb por arquétipo, escrito por ferramentas/blender/construcoes.py. A peça chega só com
# posição e normal: a geometria é do arquivo, a cor é daqui.
const PASTA_DO_ARQUIVO := "res://assets/modelos/construcao/%s.glb"

# Réguas da pintura por face, tiradas das normais e da altura de cada peça. Nenhuma parede dos
# seis .glb tem normal inclinada: o que sobe é telhado, e o que é deitado para cima é tampo.
const REGUA_DO_FUNDO := -0.40       # normal para baixo é fundo, a face que some na sombra
const REGUA_DO_TELHADO := 0.30      # normal inclinada para cima é água de telhado
const REGUA_DO_TOPO := 0.97         # normal deitada para cima é tampo e não água: a tenda do mercado chega a 0,95
const ALTURA_DO_CUME := 0.80        # tampo acima desta fração da altura acompanha o telhado: cume e aba de chaminé
const ALTURA_DO_EMBASAMENTO := 0.030 # primeiro degrau de pedra, medido nas seis peças

# Réguas do arranjo, medidas na caixa de cada .glb: a meia-largura em XZ vai de 0,106 (torre) a
# 0,329 (muro) na escala 1. Na escala 0,68 o prédio mais largo tem raio 0,224; no anel de 0,42 ele
# termina em 0,644, ainda em cima do piso da praça (0,66), e dois vizinhos do anel estão a 0,494 um
# do outro, mais que os 0,447 do par mais largo. Antes o lugar era 0,156 e o prédio chegava a 0,30:
# todos caíam dentro uns dos outros e a cidade lia como um casarão só.
const ESCALA_DA_VILA := 0.68        # tamanho do prédio em relação ao .glb
const PRACA_RAIO := 0.66            # praça elevada que assenta a vila no tampo da casa
const PRACA_ALTURA := 0.15          # o miolo do tampo fica em 0,12: a praça tem que passar dele

# Cada prédio é um dos seis arquétipos abaixo. O id vem do catálogo data/sim/edificios.json.
const ARQUETIPO := {
	"monumento": "torre", "catedral": "torre", "templo": "torre", "observatorio": "torre",
	"aqueduto": "torre", "nave": "torre", "utopia": "torre",
	"hospital": "torre", "arranha_ceu": "torre", "domo": "torre",
	"muralha": "muro", "quartel": "muro",
	"mercado": "mercado", "celeiro": "mercado", "granja": "mercado", "porto": "mercado",
	"estacao_ferroviaria": "mercado", "porto_espacial": "mercado",
	"fabrica": "oficina", "forja": "oficina", "oficina": "oficina", "mina_ouro": "oficina",
	"olaria": "oficina", "usina": "oficina", "reator": "oficina",
	"biblioteca": "estudo", "escola_escribas": "estudo", "universidade": "estudo",
	"academia": "estudo", "imprensa": "estudo", "teatro": "estudo", "banco": "estudo",
	"escola_tecnica": "estudo", "laboratorio": "estudo", "laboratorio_orbital": "estudo",
}

# Lugares dentro da praça, em fração do raio dela. O primeiro é o centro, onde fica o prédio
# principal; os outros cinco sentam num anel de 0,636 do raio, a 72 graus um do outro. A fração é
# multiplicada pelo raio da praça em predios(), então o "lugar" que sai de lá já está em unidade
# do mundo e pode ser medido direto contra o tampo.
const LUGARES := [
	Vector3(0.0, 0.0, 0.0),
	Vector3(0.0, 0.0, -0.636),
	Vector3(0.605, 0.0, -0.196),
	Vector3(0.374, 0.0, 0.514),
	Vector3(-0.374, 0.0, 0.514),
	Vector3(-0.605, 0.0, -0.196),
]

const CASAS_POR_POPULACAO := 3      # população 1 desenha 1 casa, população 3 ou mais desenha 3
const MAXIMO_EDIFICIOS := 3         # o resto da lista de edifícios fica só no painel

const PAREDE := Color(0.30, 0.26, 0.19)
const PEDRA := Color(0.26, 0.24, 0.21)
const MADEIRA := Color(0.18, 0.13, 0.08)

var _malhas := {}                  # malha pronta para a cena, por arquétipo e cor do dono
var _pecas := {}                   # malha crua do .glb, por arquétipo: a mesma serve a todo dono
var _sem_arquivo := {}             # arquétipo que já falhou uma vez, para não bater no disco de novo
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
		# O lugar sai daqui em unidade do mundo: quem mede o arranjo não precisa saber da fração.
		lista[i]["lugar"] = Vector3(lugar.x * PRACA_RAIO, 0.0, lugar.z * PRACA_RAIO)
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
		mi.position = Vector3(lugar.x, PRACA_ALTURA, lugar.z)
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


# ------------------------------------------------------------------ malha

# Malha de um prédio, pronta para a cena: sai do .glb do arquétipo e é pintada aqui.
# Se o arquivo faltar ou não servir, cai na malha em código, sem erro e sem aviso.
func malha(arquetipo: String, cor_do_dono: Color) -> ArrayMesh:
	var chave := "%s|%s" % [arquetipo, cor_do_dono.to_html(false)]
	if _malhas.has(chave):
		return _malhas[chave] as ArrayMesh
	var final := _malha_do_arquivo(arquetipo, cor_do_dono)
	if final == null:
		final = _malha_em_codigo(arquetipo, cor_do_dono)
	_malhas[chave] = final
	return final


func _malha_do_arquivo(arquetipo: String, cor_do_dono: Color) -> ArrayMesh:
	var peca := _peca_do_arquivo(arquetipo)
	if peca == null:
		return null
	return _pintar(peca, arquetipo, cor_do_dono)


# A cena importada do .glb é uma peça só, com uma malha dentro. A malha fica no cache: o nó que
# a segurava é liberado, mas o recurso continua vivo porque o cache é dono dele.
func _peca_do_arquivo(arquetipo: String) -> Mesh:
	if _pecas.has(arquetipo):
		return _pecas[arquetipo] as Mesh
	if _sem_arquivo.has(arquetipo):
		return null
	var peca: Mesh = null
	var caminho := PASTA_DO_ARQUIVO % arquetipo
	if ResourceLoader.exists(caminho):
		var cena := load(caminho) as PackedScene
		if cena != null:
			var raiz := cena.instantiate()
			if raiz != null:
				peca = _primeira_malha(raiz)
				raiz.free()
	if peca == null:
		_sem_arquivo[arquetipo] = true
		return null
	_pecas[arquetipo] = peca
	return peca


func _primeira_malha(no: Node) -> Mesh:
	if no is MeshInstance3D:
		var mi := no as MeshInstance3D
		if mi.mesh != null:
			return mi.mesh
	for filho in no.get_children():
		var achada := _primeira_malha(filho)
		if achada != null:
			return achada
	return null


# Pinta face por face e devolve tudo numa superfície só, que é o que a cena já desenhava.
# A normal é a da face e a cor é da face: a peça é low poly de faceta, então vértice por aresta
# não serve. As normais vêm do arquivo, e é delas que sai a régua de cada cor.
func _pintar(origem: Mesh, arquetipo: String, cor_do_dono: Color) -> ArrayMesh:
	var caixa := origem.get_aabb()
	if caixa.size.y <= 0.0001:
		return null
	var altura := caixa.size.y
	var deslocamento := Vector3(0.0, caixa.position.y, 0.0)   # a peça assenta em y=0, como a em código
	var base := _cor_da_parede(arquetipo)
	var telhado := _cor_do_telhado(arquetipo, cor_do_dono)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for s in range(origem.get_surface_count()):
		var arrays := origem.surface_get_arrays(s)
		if arrays.is_empty():
			continue
		if arrays[Mesh.ARRAY_VERTEX] == null:
			continue
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		if vertices.is_empty():
			continue
		if arrays.size() <= Mesh.ARRAY_NORMAL or arrays[Mesh.ARRAY_NORMAL] == null:
			return null      # sem normal não há régua de cor: melhor a malha em código
		var normais: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		if normais.size() != vertices.size():
			return null
		var ordem := PackedInt32Array()
		if arrays.size() > Mesh.ARRAY_INDEX and arrays[Mesh.ARRAY_INDEX] != null:
			ordem = arrays[Mesh.ARRAY_INDEX]
		else:
			for i in range(vertices.size()):
				ordem.append(i)
		for i in range(0, ordem.size() - 2, 3):
			var ia := ordem[i]
			var ib := ordem[i + 1]
			var ic := ordem[i + 2]
			var normal := (normais[ia] + normais[ib] + normais[ic]).normalized()
			if normal.length_squared() < 0.25:
				return null  # normal dobrada: a peça não serve, e a em código responde
			var a := vertices[ia] - deslocamento
			var b := vertices[ib] - deslocamento
			var c := vertices[ic] - deslocamento
			var centro := (a + b + c) / 3.0
			var cor := _cor_da_face(centro, normal, base, telhado, altura)
			_vertice(st, a, normal, cor)
			_vertice(st, b, normal, cor)
			_vertice(st, c, normal, cor)
	var final := st.commit()
	if final == null or final.get_surface_count() == 0:
		return null
	return final


# Cor de uma face, na ordem em que as réguas se sobrepõem: fundo, telhado, embasamento, parede.
func _cor_da_face(centro: Vector3, normal: Vector3, base: Color, telhado: Color, altura: float) -> Color:
	if normal.y < REGUA_DO_FUNDO:
		return base.darkened(0.20)     # a mesma sombra do fundo do _bloco
	var relativo := clampf(centro.y / altura, 0.0, 1.0)
	if normal.y >= REGUA_DO_TELHADO and (normal.y < REGUA_DO_TOPO or relativo >= ALTURA_DO_CUME):
		return _com_luz(telhado, normal)
	if centro.y < ALTURA_DO_EMBASAMENTO:
		return _com_luz(PEDRA, normal)
	return _com_luz(base, normal)


# A mesma escada de luz que o _bloco finge: topo claro, lado de -x escuro, lado de z médio.
func _com_luz(cor: Color, normal: Vector3) -> Color:
	if normal.y > 0.9:
		return cor.lightened(0.10)
	if normal.x < -0.35:
		return cor.darkened(0.12)
	if normal.z > 0.35 or normal.z < -0.35:
		return cor.darkened(0.06)
	return cor


# A cor de parede de cada arquétipo é a mesma que a malha em código usava, para a cidade não
# trocar de tom na troca das peças: pedra na torre e no muro, madeira na oficina.
func _cor_da_parede(arquetipo: String) -> Color:
	match arquetipo:
		"torre", "muro":
			return PEDRA
		"oficina":
			return MADEIRA
		_:
			return PAREDE


# Malha em código, o plano B: a mesma que a cidade desenhava antes das peças do Blender.
func _malha_em_codigo(arquetipo: String, cor_do_dono: Color) -> ArrayMesh:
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
	return st.commit()


# Praça hexagonal elevada: assenta a vila no tampo da casa sem flutuar e já mostra o dono pela
# cor do piso. São 18 triângulos (6 do piso e 12 da borda), uma chamada de desenho.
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
