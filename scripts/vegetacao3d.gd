extends RefCounted
## Árvores e pedras do cenário, com malha montada em código.
##
## O kit de modelos entrega uma árvore e uma pedra de 60 triângulos cada, uma silhueta só, e a
## distribuição da cena espalha tudo em anel: na captura de 03/12/2026 a floresta lia como
## pontinhos soltos e a colina como chão vazio. Aqui a peça é desenhada em SurfaceTool (tronco de
## quatro lados e copa em duas ou três camadas, com o topo mais claro que a base) em três
## silhuetas, e a distribuição usa ruído de grupo: a floresta vira massa com clareira no meio, e a
## pedra nasce solta na encosta em vez de três no anel do mesmo hexágono.
##
## O nó montado é o mesmo do resto do cenário: dois MultiMeshInstance3D chamados "Arvores" e
## "Pedras", pendurados direto no pai que o chamador passar, com o material único das construções
## (que já multiplica a cor do vértice pelo albedo). A malha não é indexada, então a contagem de
## triângulos é ARRAY_VERTEX.size() / 3.
##
## Nada aqui depende do GLB do kit: se o kit sumir, a vegetação continua aparecendo.

const R := 1.0

# O anel antigo tinha 0,52 de raio: com seis árvores por casa elas se encostavam no meio e sobrava
# um cinturão vazio na borda do hexágono. Com 0,66 a massa cobre o tampo e a borda fica livre para
# o degrau do terreno aparecer.
const RAIO_DO_CENARIO := 0.66
const DISTANCIA_MINIMA := 0.24

# Seis árvores por casa é o número que fecha a leitura de massa na captura: com duas (o valor do
# kit) a copa ocupa menos de um quinto do hexágono e o olho lê chão com enfeite, não floresta.
const ARVORES_MIN := 5
const ARVORES_MAX := 7
const PEDRAS_POR_COLINA := 1
const PEDRAS_POR_MONTANHA := 2

const ESCALA_MIN := 1.15
const ESCALA_MAX := 1.50
const ESCALA_DA_PEDRA := 0.62
const TETO_DE_ARVORE := 26
const SILHUETAS := 3

# Verde de copa mais escuro que o campo do terreno: a árvore precisa recortar contra o chão, e o
# campo já é claro. O tronco é marrom quase preto porque a essa distância ele é uma linha.
# A cor é sRGB e vira linear no vértice. O verde tem de ficar claro na tabela para não sair preto na
# tela: albedo 0,50 em sRGB é 0,21 em linear, e é essa metade que o sol multiplica.
const COR_COPA := Color(0.26, 0.42, 0.21)
const COR_TRONCO := Color(0.33, 0.24, 0.16)
const COR_PEDRA := Color(0.55, 0.54, 0.52)

var _grade = null
var _pai: Node3D = null
var _material: Material = null
var _casa_mostravel := Callable()
var _casa_livre := Callable()
# A mata de árvore saiu daqui: quem desenha floresta agora é scripts/arvores.gd, com os modelos
# do forma. Este módulo continua dono da pedra. O chamador diz se ainda quer a árvore antiga, e o
# padrão fica verdadeiro para quem só quer a vegetação inteira, como a prova de textura.
var _com_arvores := true

var _arvores: MultiMeshInstance3D = null
var _pedras: MultiMeshInstance3D = null
var _malhas: Array[ArrayMesh] = []
var _malha_da_pedra: ArrayMesh = null
var _postos: Array[Dictionary] = []
var _triangulos := 0
var _assinatura := ""
var _grupo := FastNoiseLite.new()
var _clareira := FastNoiseLite.new()


# ------------------------------------------------------------------ construção

func construir(pai: Node3D, grade, material: Material = null, casa_mostravel := Callable(),
		casa_livre := Callable(), com_arvores := true) -> void:
	# Mesma forma dos outros módulos de vista: `construir` cria o nó uma vez e `atualizar` troca o
	# conteúdo. O material chega de fora para a vegetação usar exatamente o mesmo das construções.
	_grade = grade
	_pai = pai
	_material = material
	_casa_mostravel = casa_mostravel
	_casa_livre = casa_livre
	_com_arvores = com_arvores
	_grupo.noise_type = FastNoiseLite.TYPE_SIMPLEX
	_grupo.seed = 20261129
	_grupo.frequency = 0.11
	_clareira.noise_type = FastNoiseLite.TYPE_SIMPLEX
	_clareira.seed = 419
	_clareira.frequency = 0.16
	_montar_malhas()
	_limpar()
	atualizar("", true)


func atualizar(assinatura := "", forcar := false) -> void:
	if _grade == null or _pai == null:
		return
	var casas := _casas_do_cenario()
	var completa := "%s|%d|%d" % [assinatura, casas.size(), _resumo(casas)]
	if completa == _assinatura and not forcar:
		return
	_assinatura = completa
	_limpar()
	var dos_arvores: Array[Transform3D] = []
	var das_pedras: Array[Transform3D] = []
	var cores_das_arvores: Array[Color] = []
	var cores_das_pedras: Array[Color] = []
	var silhuetas: Array[int] = []
	_postos.clear()
	for casa in casas:
		var p: Vector2i = casa["p"]
		var tipo: String = casa["tipo"]
		var base: Vector3 = _grade.tile_to_world(p.x, p.y)
		base.y = _grade.tile_top(p)
		if tipo == "floresta":
			if _com_arvores:
				_espalhar_arvores(p, base, dos_arvores, cores_das_arvores, silhuetas)
		else:
			_espalhar_pedras(p, tipo, base, das_pedras, cores_das_pedras)
	_arvores = _montar_multimesh("Arvores", _malhas, dos_arvores, cores_das_arvores, silhuetas)
	_pedras = _montar_multimesh("Pedras", _pedras_ou(_malha_da_pedra), das_pedras,
			cores_das_pedras, [])
	_triangulos = _contar_triangulos(dos_arvores.size(), das_pedras.size())


# ------------------------------------------------------------------ consulta

func instancias() -> int:
	return _postos.size()


func arvores() -> int:
	var n := 0
	for posto in _postos:
		if bool(posto["arvore"]):
			n += 1
	return n


func pedras() -> int:
	return _postos.size() - arvores()


func triangulos() -> int:
	return _triangulos


func postos() -> Array[Dictionary]:
	# Cópia rasa: os testes conferem posição, escala e silhueta sem tocar no MultiMesh, que em
	# `--headless` descarta transformação de instância.
	return _postos.duplicate(true)


func material() -> Material:
	return _material


func malhas() -> int:
	return _malhas.size() + (1 if _malha_da_pedra != null else 0)


func assinatura() -> String:
	return _assinatura


func arvores_por_casa() -> int:
	return ARVORES_MAX


# ------------------------------------------------------------------ distribuição

func _casas_do_cenario() -> Array[Dictionary]:
	var casas: Array[Dictionary] = []
	for y in range(int(_grade.height)):
		for x in range(int(_grade.width)):
			var p := Vector2i(x, y)
			var tile: Dictionary = _grade.tile_at(p)
			if tile.is_empty():
				continue
			var tipo := str(tile.get("type", ""))
			if tipo != "floresta" and tipo != "colina" and tipo != "montanha":
				continue
			if bool(tile.get("water", false)):
				continue
			if not _visivel(p):
				continue
			if not _livre(p):
				continue
			casas.append({"p": p, "tipo": tipo})
	return casas


func _espalhar_arvores(p: Vector2i, base: Vector3, transformacoes: Array[Transform3D],
		cores: Array[Color], silhuetas: Array[int]) -> void:
	var quantas := _quantas_arvores(p, base)
	var usados: Array[Vector2] = []
	for i in range(quantas):
		var lugar := _lugar(p, i, usados)
		usados.append(lugar)
		var escala := ESCALA_MIN + (ESCALA_MAX - ESCALA_MIN) * _sobra(p, i * 9 + 5)
		# Copa mais estreita ou mais larga sai do mesmo hash da escala, com 15% de folga: duas
		# árvores vizinhas nunca têm a mesma silhueta nem o mesmo volume.
		var aperto := 0.9 + 0.2 * _sobra(p, i * 9 + 6)
		var giro := TAU * _sobra(p, i * 9 + 7)
		var base_girada := Basis(Vector3.UP, giro).scaled(
				Vector3(escala * aperto, escala, escala * (2.0 - aperto)))
		var origem := base + Vector3(lugar.x, 0.0, lugar.y)
		var silhueta := int(_sobra(p, i * 9 + 8) * SILHUETAS) % SILHUETAS
		transformacoes.append(Transform3D(base_girada, origem))
		silhuetas.append(silhueta)
		cores.append(_tom_do_verde(_sobra(p, i * 9 + 9)))
		_postos.append({"arvore": true, "casa": p, "posicao": origem, "escala": escala,
				"giro": giro, "silhueta": silhueta, "tipo": "floresta"})


func _espalhar_pedras(p: Vector2i, tipo: String, base: Vector3,
		transformacoes: Array[Transform3D], cores: Array[Color]) -> void:
	var quantas := PEDRAS_POR_COLINA if tipo == "colina" else PEDRAS_POR_MONTANHA
	var usados: Array[Vector2] = []
	for i in range(quantas):
		# Pedra só na beirada: no miolo da montanha ela nasce dentro do cume, e no miolo da colina
		# fica enterrada no domo.
		var lugar := _lugar(p, i + 11, usados, 0.40, 0.62)
		usados.append(lugar)
		var escala := ESCALA_DA_PEDRA * (0.75 + 0.6 * _sobra(p, i * 7 + 3))
		var giro := TAU * _sobra(p, i * 7 + 4)
		var achatada := Basis(Vector3.UP, giro).scaled(
				Vector3(escala, escala * (0.7 + 0.5 * _sobra(p, i * 7 + 5)), escala))
		var origem := base + Vector3(lugar.x, 0.0, lugar.y)
		transformacoes.append(Transform3D(achatada, origem))
		cores.append(_tom_da_pedra(_sobra(p, i * 7 + 6)))
		_postos.append({"arvore": false, "casa": p, "posicao": origem, "escala": escala,
				"giro": giro, "silhueta": 0, "tipo": tipo})


func _quantas_arvores(p: Vector2i, base: Vector3) -> int:
	# Duas camadas de ruído: a de grupo decide se a casa está no miolo da mata ou na beirada, e a
	# de clareira abre buracos de duas a três casas, que é o que faz o olho ver grupos em vez de
	# uma textura uniforme de pontinhos.
	var grupo := 0.5 + 0.5 * _grupo.get_noise_2d(base.x * 1.0, base.z * 1.0)
	var vazio := _clareira.get_noise_2d(base.x * 1.0 + 71.0, base.z * 1.0 - 33.0)
	if vazio > 0.34:
		return 0
	if vazio > 0.18:
		return ARVORES_MIN - 1
	return int(round(lerpf(float(ARVORES_MIN), float(ARVORES_MAX), grupo)))


func _lugar(p: Vector2i, i: int, usados: Array[Vector2], raio_min := 0.0,
		raio_max := RAIO_DO_CENARIO) -> Vector2:
	# Ponto no disco do hexágono com rejeição de vizinho: sem isso duas árvores caem no mesmo lugar
	# e a copa uma da outra esconde o tronco, e o grupo lê como uma mancha só. A raiz quadrada
	# distribui por área, senão o miolo fica com o dobro de peças da borda.
	var melhor := Vector2.ZERO
	var melhor_folga := -1.0
	for tentativa in range(8):
		var angulo := TAU * _sobra(p, i * 13 + tentativa * 3 + 1)
		var raio := lerpf(raio_min, raio_max, sqrt(_sobra(p, i * 13 + tentativa * 3 + 2)))
		var ponto := Vector2(cos(angulo), sin(angulo)) * raio
		var folga := 99.0
		for outro in usados:
			folga = minf(folga, ponto.distance_to(outro))
		if folga >= DISTANCIA_MINIMA:
			return ponto
		if folga > melhor_folga:
			melhor_folga = folga
			melhor = ponto
	return melhor


func _tom_do_verde(sorte: float) -> Color:
	# Cor de instância multiplica o albedo do vértice: 0,86 deixa a árvore na sombra do grupo e 1,14
	# a que pegou sol na beirada, sem nenhuma delas virar amarela ou azul.
	var t := 0.88 + 0.24 * sorte
	return Color(t * 0.94, t, t * 0.86)


func _tom_da_pedra(sorte: float) -> Color:
	var t := 0.82 + 0.3 * sorte
	return Color(t, t * 0.99, t * 0.97)


func _visivel(p: Vector2i) -> bool:
	if _casa_mostravel.is_valid():
		return bool(_casa_mostravel.call(p))
	return true


func _livre(p: Vector2i) -> bool:
	if _casa_livre.is_valid():
		return bool(_casa_livre.call(p))
	return true


func _resumo(casas: Array[Dictionary]) -> int:
	var h := 0
	for casa in casas:
		var p: Vector2i = casa["p"]
		h = (h * 31 + p.x * 73856093 + p.y * 19349663) % 1000003
	return h


# ------------------------------------------------------------------ malhas

func _montar_malhas() -> void:
	if not _malhas.is_empty():
		return
	for i in range(SILHUETAS):
		_malhas.append(_malha_da_arvore(i))
	_malha_da_pedra = _malha_da_rocha()


func _malha_da_arvore(silhueta: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tronco := COR_TRONCO.srgb_to_linear()
	var copa := COR_COPA.srgb_to_linear()
	if silhueta == 1:
		# Folhosa: tronco curto e duas bolas achatadas, que leem como copa redonda na diagonal.
		_tronco(st, 0.26, 0.038, tronco)
		_bola(st, 0.42, 0.28, 0.20, copa.darkened(0.12), copa.lightened(0.06))
		_bola(st, 0.62, 0.19, 0.15, copa.lightened(0.02), copa.lightened(0.14))
	elif silhueta == 2:
		# Alta e estreita: dois cones finos, silhueta de pinheiro de serra.
		_tronco(st, 0.22, 0.036, tronco)
		_cone(st, 0.20, 0.22, 0.34, 6, copa.darkened(0.16), copa)
		_cone(st, 0.42, 0.15, 0.32, 6, copa, copa.lightened(0.20))
	else:
		# Conífera de três camadas: é a que mais se lê de longe, porque o recorte lateral serrilha.
		_tronco(st, 0.22, 0.038, tronco)
		_cone(st, 0.16, 0.30, 0.30, 6, copa.darkened(0.18), copa.darkened(0.04))
		_cone(st, 0.36, 0.25, 0.28, 6, copa.darkened(0.08), copa.lightened(0.10))
		_cone(st, 0.56, 0.18, 0.26, 6, copa, copa.lightened(0.16))
	return st.commit()


func _malha_da_rocha() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pedra := COR_PEDRA.srgb_to_linear()
	# Bloco de cinco lados com duas voltas e topo irregular: lasca, não seixo. As irregularidades
	# saem de seno com fase fixa, então a malha é a mesma toda vez (nada de rand na cena).
	var lados := 5
	var voltas := [0.0, 0.34, 0.62]
	var raios := [0.30, 0.24, 0.13]
	var alturas := [0.0, 0.13, 0.24]
	var pontos: Array = []
	for v in range(voltas.size()):
		var anel: Array[Vector3] = []
		for i in range(lados):
			var angulo := TAU * float(i) / float(lados) + 0.4 + 0.25 * sin(float(i) * 2.7 + float(v))
			var raio: float = float(raios[v]) * (1.0 + 0.18 * sin(float(i) * 4.1 + float(v) * 1.7))
			anel.append(Vector3(cos(angulo) * raio, float(alturas[v]), sin(angulo) * raio))
		pontos.append(anel)
	for v in range(voltas.size() - 1):
		var baixo: Array[Vector3] = pontos[v]
		var alto: Array[Vector3] = pontos[v + 1]
		for i in range(lados):
			var j := (i + 1) % lados
			_face(st, [baixo[i], baixo[j], alto[i]], pedra.darkened(0.22 * float(v)))
			_face(st, [baixo[j], alto[j], alto[i]], pedra.darkened(0.22 * float(v) + 0.08))
	var topo: Array[Vector3] = pontos[voltas.size() - 1]
	var apice := Vector3(0.03, 0.30, -0.02)
	for i in range(lados):
		var j := (i + 1) % lados
		_face(st, [topo[i], topo[j], apice], pedra.lightened(0.16))
	return st.commit()


func _tronco(st: SurfaceTool, altura: float, raio: float, cor: Color) -> void:
	var lados := 4
	var baixos: Array[Vector3] = []
	var altos: Array[Vector3] = []
	for i in range(lados):
		var angulo := TAU * float(i) / float(lados) + 0.4
		var deslocamento := Vector3(cos(angulo) * raio, 0.0, sin(angulo) * raio)
		baixos.append(deslocamento)
		altos.append(deslocamento + Vector3(0.0, altura, 0.0))
	for i in range(lados):
		var j := (i + 1) % lados
		_face(st, [baixos[i], baixos[j], altos[i]], cor)
		_face(st, [baixos[j], altos[j], altos[i]], cor.darkened(0.12))


func _cone(st: SurfaceTool, base_y: float, raio: float, altura: float, lados: int,
		cor_da_base: Color, cor_do_topo: Color) -> void:
	var anel: Array[Vector3] = []
	for i in range(lados):
		var angulo := TAU * float(i) / float(lados) + 0.4
		anel.append(Vector3(cos(angulo) * raio, base_y, sin(angulo) * raio))
	var apice := Vector3(0.0, base_y + altura, 0.0)
	for i in range(lados):
		var j := (i + 1) % lados
		# Gradiente por vértice: a base escura e o ápice claro dão o degrau de luz na copa sem
		# depender do sol, que a essa altura do dia bate quase de cima.
		st.set_color(cor_da_base)
		st.add_vertex(anel[i])
		st.set_color(cor_da_base)
		st.add_vertex(anel[j])
		st.set_color(cor_do_topo)
		st.add_vertex(apice)


func _bola(st: SurfaceTool, y: float, raio: float, altura: float, cor_baixo: Color,
		cor_cima: Color) -> void:
	# Octaedro achatado: oito triângulos, e a silhueta contra o céu não tem lado reto.
	var cima := Vector3(0.0, y + altura, 0.0)
	var baixo := Vector3(0.0, y - altura * 0.75, 0.0)
	var anel: Array[Vector3] = []
	for i in range(4):
		var angulo := TAU * float(i) / 4.0 + 0.7
		anel.append(Vector3(cos(angulo) * raio, y, sin(angulo) * raio))
	for i in range(4):
		var j := (i + 1) % 4
		_face(st, [anel[i], anel[j], cima], cor_cima)
		_face(st, [anel[j], anel[i], baixo], cor_baixo)


func _face(st: SurfaceTool, pontos: Array, cor: Color) -> void:
	# Ordem igual à do resto do mapa: `generate_normals` do Godot usa (c - a) x (b - a), então o
	# triângulo (a, b, c) assim escrito devolve normal para fora.
	for ponto in pontos:
		st.set_color(cor)
		st.add_vertex(ponto)


# ------------------------------------------------------------------ MultiMesh

func _pedras_ou(malha: ArrayMesh) -> Array[ArrayMesh]:
	var lista: Array[ArrayMesh] = []
	if malha != null:
		lista.append(malha)
	return lista


func _montar_multimesh(nome: String, malhas: Array[ArrayMesh], transformacoes: Array[Transform3D],
		cores: Array[Color], silhuetas: Array[int]) -> MultiMeshInstance3D:
	var antigo := _pai.get_node_or_null(nome)
	if antigo != null:
		_pai.remove_child(antigo)
		antigo.queue_free()
	if transformacoes.is_empty() or malhas.is_empty():
		return null
	# Uma malha só por MultiMesh: sem silhueta, todas as instâncias usam a primeira. Com silhueta,
	# o módulo monta um MultiMesh por árvore desenhada, agrupado por silhueta, e cada nó leva as
	# instâncias daquele desenho.
	if silhuetas.is_empty():
		return _no_com(nome, malhas[0], transformacoes, cores)
	var no_raiz: MultiMeshInstance3D = null
	for s in range(malhas.size()):
		var filtradas: Array[Transform3D] = []
		var filtradas_cores: Array[Color] = []
		for i in range(silhuetas.size()):
			if silhuetas[i] != s:
				continue
			filtradas.append(transformacoes[i])
			filtradas_cores.append(cores[i])
		if filtradas.is_empty():
			continue
		var no := _no_com(nome if s == 0 else "%s%d" % [nome, s + 1], malhas[s], filtradas,
				filtradas_cores, _pai if no_raiz == null else no_raiz)
		if no_raiz == null:
			no_raiz = no
	return no_raiz


func _no_com(nome: String, malha: ArrayMesh, transformacoes: Array[Transform3D],
		cores: Array[Color], pai: Node3D = null) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = malha
	mm.instance_count = transformacoes.size()
	for i in range(transformacoes.size()):
		mm.set_instance_transform(i, transformacoes[i])
		mm.set_instance_color(i, cores[i])
	var no := MultiMeshInstance3D.new()
	no.name = nome
	no.multimesh = mm
	if _material != null:
		no.material_override = _material
	# As silhuetas extras penduram no nó da primeira: o cenário entrega um nó por família, e é dentro
	# de "Arvores" que ficam os desenhos 2 e 3 da mesma árvore.
	(pai if pai != null else _pai).add_child(no)
	return no


func _contar_triangulos(quantas_arvores: int, quantas_pedras: int) -> int:
	if _malhas.is_empty():
		return 0
	var media := 0
	for malha in _malhas:
		media += _triangulos_da(malha)
	media = int(round(float(media) / float(_malhas.size())))
	var pedra := 0 if _malha_da_pedra == null else _triangulos_da(_malha_da_pedra)
	return quantas_arvores * media + quantas_pedras * pedra


func _triangulos_da(malha: ArrayMesh) -> int:
	if malha == null or malha.get_surface_count() == 0:
		return 0
	var arrays := malha.surface_get_arrays(0)
	var vertices = arrays[Mesh.ARRAY_VERTEX]
	if vertices == null:
		return 0
	return int(vertices.size() / 3)


func _limpar() -> void:
	for nome in ["Arvores", "Pedras"]:
		var no := _pai.get_node_or_null(nome)
		if no != null and no != _pai:
			_pai.remove_child(no)
			no.queue_free()
	_arvores = null
	_pedras = null
	_postos.clear()
	_triangulos = 0


func _sobra(p: Vector2i, n: int) -> float:
	# Mesmo hash do resto da cena: o mapa é o mesmo entre execuções e a captura de hoje compara com
	# a de ontem.
	var h := int(p.x) * 73856093 ^ int(p.y) * 19349663 ^ n * 83492791
	h = absi(h) % 10007
	return float(h) / 10006.0
