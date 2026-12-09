extends RefCounted
## Floresta com árvore de verdade: as peças são modelos do forma, não malha desenhada em código.
##
## A vegetação anterior era um arranjo de cones em SurfaceTool. Ela lia como pontinho verde, e o dono
## apontou o que faltava: o verde escuro não parecia floresta porque não existia modelo 3D de árvore.
## Aqui cada árvore é um `.glb` de `ferramentas/forma/arvore_*.forma` (folhosa, pinheiro e baixa),
## pintado em vértice com a mesma regra do resto da arte do jogo e desenhado com o material único da
## cidade, então a floresta entra na mesma luz e no mesmo faceted das construções.
##
## A montagem é uma só: `Arvores.montar(grade, pai)` devolve o nó `Floresta` recém pendurado, que
## guarda um `MultiMeshInstance3D` por peça (para o custo de desenho ser uma chamada por modelo) e a
## lista de postos para conferência. Árvore só nasce em casa de floresta seca, dentro de 0,62 do
## centro do hexágono, com a altura presa ao tampo da casa e sorteio semeado pelo endereço dela: a
## mesma casa desenha a mesma mata em toda execução, sem `randf` global e sem depender da ordem de
## varredura do mapa.
##
## Tudo em `--headless` descarta a transformação de instância do MultiMesh, então a verdade fica em
## `postos()`: a suíte mede por ali, e não pelo nó desenhado.

const PASTA := "res://assets/modelos/"
const PECAS := ["arvore_folhosa", "arvore_pinheiro", "arvore_baixa"]
const NOME := "Arvores"

# Teto por peça, separado do `TETO_CENARIO` de 60: a árvore é desenhada em MultiMesh, então o custo
# que pesa é triângulo por instância e não chamada de desenho. Com 60 a copa saía como um ovo de cinco
# lados, sem tronco visível, e o dono leu o resultado como monte verde em vez de árvore. O teto de 220
# cabe a folhosa de três lobos (214) e trava qualquer peça futura de virar escultura cara.
const TETO_DE_TRIANGULOS := 220

# O anel antigo cabia em 0,52 e deixava cinturão vazio na borda do hexágono. Com 0,66 a massa de
# copas cobre o tampo e a borda continua livre para o degrau do terreno aparecer. O disco de 0,66
# cabe inteiro no hexágono de raio 1,0, então nenhuma árvore passa do lote dela.
const RAIO_DO_BOSQUE := 0.66

# O espaço entre árvores era 0,20 com três a sete por casa, o que dava mata rala: o dono olhou a
# captura e disse que eram poucas árvores para chamar de floresta. Com 0,145 de folga mínima as copas
# se encostam sem o tronco sumir, e é isso que lê como mata fechada de cima.
const DISTANCIA_MINIMA := 0.145
const TENTATIVAS := 40

# Nove a dezesseis árvores por casa. Abaixo de nove o disco de 0,66 fica com clareira no miolo, e
# acima de dezesseis a rejeição de vizinho não acha mais lugar e as últimas caem espremidas na borda.
const ARVORES_MIN := 9
const ARVORES_MAX := 16
const SEMENTE := 20261208

# Altura de referência da casa de floresta: nível 1 em `sim/mapa.gd` é 0,10 de chão mais 0,45 do
# degrau. A árvore cresce junto com o tampo que ela pisa (a mesma altura que a casa usa para
# assentar), e as duas travas impedem que a mata de planície vire arbusto e a de serra vire torre.
const ALTURA_DA_CASA := 0.55
const ESCALA_MIN := 0.82
const ESCALA_MAX := 1.30

# Variação individual em cima da escala da casa: duas árvores vizinhas nunca têm o mesmo volume nem
# o mesmo aperto de copa, e nenhuma delas trai a altura do terreno.
const SORTEIO_MIN := 0.92
const SORTEIO_MAX := 1.08
const APERTO_MIN := 0.90
const APERTO_MAX := 1.10

# A cor é sRGB e vira linear no vértice, como na vegetação anterior: o albedo do vértice é
# multiplicado pelo sol, então um verde 0,38 em sRGB é 0,12 em linear, e é essa metade que clareia.
# O tronco é marrom quase preto: a essa distância ele é uma linha, não uma superfície.
const COR_COPA := Color(0.24, 0.38, 0.19)
const COR_TRONCO := Color(0.33, 0.24, 0.16)
const FATOR_DE_TOPO := 1.06
const FATOR_DE_LADO := 0.82
const FATOR_DE_FUNDO := 0.52

# O tronco é o que fica perto do eixo: as faces baixas e finas da peça. Sem o raio, o ápice da copa
# (que também está no eixo) sairia marrom; sem a altura, o colo do tronco sairia verde.
const TRONCO_ATE := 0.40
const RAIO_DO_TRONCO := 0.075

# Cor de instância multiplica o albedo do vértice: sombra de grupo na árvore de dentro da mata, sol
# na que pegou a beirada. Sem isso a floresta é um verde chapado, que foi a queixa original.
const SOMBRA_DO_GRUPO := 0.88
const SOL_DA_BORDA := 1.14


# ------------------------------------------------------------------ montagem

static func montar(grade, pai: Node3D, material: Material = null, livre := Callable(),
		mostravel := Callable()) -> Node3D:
	# `montar` pendura a floresta no pai que o chamador passar e devolve o nó criado. O nome é
	# sempre "Arvores", então remontar o cenário troca a mata em vez de empilhar duas.
	if pai == null:
		return null
	var anterior := pai.get_node_or_null(NOME)
	if anterior != null:
		pai.remove_child(anterior)
		anterior.queue_free()
	var no := Floresta.new()
	no.name = NOME
	no.material = material if material != null else _material_de_apoio()
	pai.add_child(no)
	if grade == null:
		return no
	var malhas: Array[ArrayMesh] = []
	for peca in PECAS:
		malhas.append(_malha_pintada(PASTA + String(peca) + ".glb"))
	var registros: Array[Dictionary] = []
	for y in range(int(grade.height)):
		for x in range(int(grade.width)):
			var p := Vector2i(x, y)
			var casa: Dictionary = grade.tile_at(p)
			if casa.is_empty():
				continue
			if str(casa.get("type", "")) != "floresta":
				continue
			if bool(casa.get("water", false)):
				continue
			if not _passe(livre, p) or not _passe(mostravel, p):
				continue
			_espalhar(grade, p, casa, registros)
	for i in range(PECAS.size()):
		var do_modelo: Array[Dictionary] = []
		for registro in registros:
			if int(registro["peca"]) == i:
				do_modelo.append(registro)
		if do_modelo.is_empty():
			continue
		var no_mm := _multimesh(no, _nome_da_peca(i), malhas[i], do_modelo)
		for registro in do_modelo:
			var posto: Dictionary = registro["posto"]
			posto["no"] = String(no_mm.name)
			no.anotar(posto)
	no.fechar(registros.size(), _soma_de_triangulos(malhas, registros))
	return no


static func _passe(consulta: Callable, p: Vector2i) -> bool:
	# O chamador decide se a casa está ocupada por cidade ou exército: é o mesmo gancho que a
	# vegetação anterior recebia, e sem ele a árvore nasceria dentro da prefeitura.
	if not consulta.is_valid():
		return true
	return bool(consulta.call(p))


static func _nome_da_peca(indice: int) -> String:
	# O primeiro MultiMesh leva o nome da família e os outros numeram, como no cenário antigo: quem
	# procura filho de nome "Arvores" acha os três e não precisa saber quantas peças existem.
	if indice == 0:
		return NOME
	return "%s%d" % [NOME, indice + 1]


static func pecas() -> Array:
	return PECAS.duplicate()


# ------------------------------------------------------------------ escala e semente

static func escala_da_altura(altura_da_casa: float) -> float:
	# A altura da árvore é proporcional à altura da casa: o tampo do hexágono é a altura que a casa
	# usa para assentar, e a mata acompanha. As travas são o que impede a árvore de planície nascer
	# de 0,08 e a da serra de nascer de 2,50, que seriam dois absurdos de leitura.
	return clampf(altura_da_casa / ALTURA_DA_CASA, ESCALA_MIN, ESCALA_MAX)


static func semente_da_casa(p: Vector2i) -> int:
	# Hash do mesmo tipo do resto da cena, misturado com a semente do módulo: a árvore da casa (3, 4)
	# cai no mesmo lugar em toda partida, sem depender de ordem de varredura nem de `randf` global.
	var h := int(p.x) * 73856093 ^ int(p.y) * 19349663 ^ SEMENTE * 83492791
	return absi(h) % 2147483647


# ------------------------------------------------------------------ distribuição

static func _espalhar(grade, p: Vector2i, casa: Dictionary, registros: Array[Dictionary]) -> void:
	var altura: float = float(casa.get("height", grade.tile_top(p)))
	var base: Vector3 = grade.tile_to_world(p.x, p.y)
	base.y = grade.tile_top(p)
	var sorteio := RandomNumberGenerator.new()
	sorteio.seed = semente_da_casa(p)
	var quantas := sorteio.randi_range(ARVORES_MIN, ARVORES_MAX)
	var da_casa := escala_da_altura(altura)
	var usados: Array[Vector2] = []
	for i in range(quantas):
		var lugar := _lugar(sorteio, usados)
		usados.append(lugar)
		var escala := da_casa * sorteio.randf_range(SORTEIO_MIN, SORTEIO_MAX)
		var aperto := sorteio.randf_range(APERTO_MIN, APERTO_MAX)
		var giro := sorteio.randf() * TAU
		var peca := sorteio.randi_range(0, PECAS.size() - 1)
		var tom := sorteio.randf()
		var origem := base + Vector3(lugar.x, 0.0, lugar.y)
		# Copa mais estreita ou mais larga sai do mesmo sorteio da escala: o aperto troca largura por
		# profundidade e a árvore continua com o mesmo volume.
		var base_girada := Basis(Vector3.UP, giro).scaled(
				Vector3(escala * aperto, escala, escala * (2.0 - aperto)))
		registros.append({
			"peca": peca,
			"transformada": Transform3D(base_girada, origem),
			"cor": _tom_do_verde(tom),
			"posto": {
				"peca": peca,
				"casa": p,
				"posicao": origem,
				"escala": escala,
				"giro": giro,
				"altura_da_casa": altura,
			},
		})


static func _lugar(sorteio: RandomNumberGenerator, usados: Array[Vector2]) -> Vector2:
	# Ponto no disco com rejeição de vizinho: sem isso duas árvores caem no mesmo lugar e a copa de
	# uma esconde o tronco da outra. A raiz quadrada distribui por área, senão o miolo fica com o
	# dobro de peças da borda. O sorteio é da casa, então a rejeição é determinística também.
	var melhor := Vector2.ZERO
	var melhor_folga := -1.0
	for tentativa in range(TENTATIVAS):
		var angulo := sorteio.randf() * TAU
		var raio := RAIO_DO_BOSQUE * sqrt(sorteio.randf())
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


static func _tom_do_verde(sorteio: float) -> Color:
	var t := SOMBRA_DO_GRUPO + (SOL_DA_BORDA - SOMBRA_DO_GRUPO) * sorteio
	return Color(t * 0.94, t, t * 0.86)


# ------------------------------------------------------------------ malha pintada

static func _malha_pintada(caminho: String) -> ArrayMesh:
	var achada := _malha_do_arquivo(caminho)
	if achada == null:
		return ArrayMesh.new()
	return _pintar(achada)


static func _malha_do_arquivo(caminho: String) -> ArrayMesh:
	if not ResourceLoader.exists(caminho):
		return null
	var recurso = load(caminho)
	if recurso is PackedScene:
		var raiz := (recurso as PackedScene).instantiate()
		var malha := _malha_dentro(raiz)
		raiz.free()
		return malha
	if recurso is ArrayMesh:
		return recurso as ArrayMesh
	return null


static func _malha_dentro(raiz: Node) -> ArrayMesh:
	var fila: Array[Node] = [raiz]
	while not fila.is_empty():
		var no: Node = fila.pop_front()
		if no is MeshInstance3D:
			var mi := no as MeshInstance3D
			if mi.mesh is ArrayMesh and (mi.mesh as ArrayMesh).get_surface_count() > 0:
				return mi.mesh as ArrayMesh
		for filho in no.get_children():
			fila.push_back(filho)
	return null


static func _pintar(origem: ArrayMesh) -> ArrayMesh:
	var caixa := origem.get_aabb()
	var baixo := caixa.position.y
	var vao := maxf(caixa.end.y - baixo, 0.0001)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for superficie in range(origem.get_surface_count()):
		var arrays := origem.surface_get_arrays(superficie)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var indices = arrays[Mesh.ARRAY_INDEX]
		var normais = arrays[Mesh.ARRAY_NORMAL]
		var ordem: PackedInt32Array
		if indices == null:
			ordem = PackedInt32Array()
			ordem.resize(vertices.size())
			for i in range(vertices.size()):
				ordem[i] = i
		else:
			ordem = indices
		var passo := 0
		while passo + 2 < ordem.size():
			var ia := int(ordem[passo])
			var ib := int(ordem[passo + 1])
			var ic := int(ordem[passo + 2])
			var a := vertices[ia]
			var b := vertices[ib]
			var c := vertices[ic]
			var normal := _normal_da_face(a, b, c, normais, ia, ib, ic)
			var meio := (a + b + c) / 3.0
			var relativo := clampf((meio.y - baixo) / vao, 0.0, 1.0)
			var cor := _cor_da_face(normal, relativo, Vector2(meio.x, meio.z).length())
			# Normal da face nos três cantos: a peça é low poly de propósito, e a faceta é o que lê
			# como volume no mapa. Normal suave apagaria a quina da copa.
			for v in [a, b, c]:
				var ponto: Vector3 = v
				st.set_color(cor)
				st.set_normal(normal)
				st.add_vertex(ponto - Vector3(0.0, baixo, 0.0))
			passo += 3
	var pintada := st.commit()
	if pintada == null:
		return ArrayMesh.new()
	return pintada


static func _normal_da_face(a: Vector3, b: Vector3, c: Vector3, normais, ia: int, ib: int, ic: int) -> Vector3:
	# A malha do forma chega com normal por vértice. Somar as três é mais fiel que o produto vetorial,
	# que depende do sentido de giro escolhido pelo exportador.
	if normais != null:
		var soma: Vector3 = normais[ia] + normais[ib] + normais[ic]
		if soma.length() > 0.0001:
			return soma.normalized()
	var produto := (b - a).cross(c - a)
	if produto.length() < 0.0001:
		return Vector3.UP
	return produto.normalized()


static func _cor_da_face(normal: Vector3, relativo: float, raio: float) -> Color:
	var tinta := COR_COPA
	if relativo < TRONCO_ATE and raio < RAIO_DO_TRONCO:
		tinta = COR_TRONCO
	var fator := FATOR_DE_LADO
	if normal.y > 0.5:
		fator = FATOR_DE_TOPO
	elif normal.y < -0.35:
		fator = FATOR_DE_FUNDO
	return Color(tinta.r * fator, tinta.g * fator, tinta.b * fator).srgb_to_linear()


static func _material_de_apoio() -> StandardMaterial3D:
	# Mesma receita do material único de `construcao.gd`: quando o chamador não passa material, a
	# árvore ainda sai com a cor do vértice no albedo, em vez de sair branca.
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color.WHITE
	mat.roughness = 0.82
	return mat


# ------------------------------------------------------------------ MultiMesh

static func _multimesh(dono: Node3D, nome: String, malha: ArrayMesh,
		registros: Array[Dictionary]) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = malha
	mm.instance_count = registros.size()
	for i in range(registros.size()):
		mm.set_instance_transform(i, registros[i]["transformada"])
		mm.set_instance_color(i, registros[i]["cor"])
	var no := MultiMeshInstance3D.new()
	no.name = nome
	no.multimesh = mm
	var floresta := dono as Floresta
	if floresta != null:
		no.material_override = floresta.material
	dono.add_child(no)
	return no


static func _soma_de_triangulos(malhas: Array[ArrayMesh], registros: Array[Dictionary]) -> int:
	var total := 0
	for registro in registros:
		total += _triangulos_da(malhas[int(registro["peca"])])
	return total


static func _triangulos_da(malha: ArrayMesh) -> int:
	if malha == null or malha.get_surface_count() == 0:
		return 0
	var arrays := malha.surface_get_arrays(0)
	var vertices = arrays[Mesh.ARRAY_VERTEX]
	if vertices == null:
		return 0
	return int(vertices.size() / 3)


# ------------------------------------------------------------------ nó devolvido

class Floresta extends Node3D:
	## O nó que `montar` devolve. Guarda a lista de postos porque em `--headless` o MultiMesh
	## descarta a transformação de instância: a suíte e a captura leem daqui, e o desenho lê do
	## MultiMesh.
	var material: Material = null

	var _postos: Array[Dictionary] = []
	var _instancias := 0
	var _triangulos := 0
	var _casas := 0

	func anotar(posto: Dictionary) -> void:
		_postos.append(posto)

	func fechar(instancias: int, triangulos: int) -> void:
		_instancias = instancias
		_triangulos = triangulos
		var vistas := {}
		for posto in _postos:
			vistas[posto["casa"]] = true
		_casas = vistas.size()

	func postos() -> Array[Dictionary]:
		# Cópia rasa: quem confere não mexe no que está pendurado na cena.
		return _postos.duplicate(true)

	func instancias() -> int:
		return _instancias

	func triangulos() -> int:
		return _triangulos

	func casas() -> int:
		return _casas

	func por_casa(p: Vector2i) -> int:
		var n := 0
		for posto in _postos:
			if Vector2i(posto["casa"]) == p:
				n += 1
		return n

	func malhas() -> int:
		return nos().size()

	func nos() -> Array[MultiMeshInstance3D]:
		var lista: Array[MultiMeshInstance3D] = []
		for filho in get_children():
			if filho is MultiMeshInstance3D:
				lista.append(filho as MultiMeshInstance3D)
		return lista
