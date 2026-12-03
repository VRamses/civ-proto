extends Node3D
# Grade hexagonal de topo pontudo (como o Civ V), gerada por ruído.
# Tudo desenhado em uma única malha por tipo de superfície para não criar
# um nó por hexágono.

const R := 1.0                      # raio do hexágono (centro até vértice)
const SQRT3 := 1.7320508075688772

# A fórmula do terreno mora no modelo (sim/mapa.gd). A view só levanta o que ele calcula, em vez de
# manter uma segunda cópia dos cortes e das alturas que podia divergir em silêncio.
const MapaScript := preload("res://scripts/sim/mapa.gd")

# Cor de cada bioma. Só a view conhece cor: o modelo não sabe que existe tela.
const CORES := {
	"planície": Color(0.36, 0.44, 0.20),
	"campo": Color(0.54, 0.50, 0.28),
	"floresta": Color(0.22, 0.36, 0.17),
	"colina": Color(0.60, 0.54, 0.40),
	"montanha": Color(0.52, 0.50, 0.46),
}

# Direções dos seis vizinhos em coordenada axial.
const DIRS := [
	Vector2i(1, 0), Vector2i(1, -1), Vector2i(0, -1),
	Vector2i(-1, 0), Vector2i(-1, 1), Vector2i(0, 1),
]

var width := 32
var height := 22
var tiles := {}
var detail := FastNoiseLite.new()
var modelo                            # sim/mapa.gd: a única fonte de tipo, nível e altura

var land_mesh: MeshInstance3D
var line_mesh: MeshInstance3D

# A linha da grade nasce desligada. O bisel de cada casa já separa uma da outra pela luz,
# e a linha escura em cima de tudo virava sujeira no mapa, como o autor viu na captura de
# 03/12/2026. Quem quiser a grade de leitura liga com a tecla G; a cor é clara e fraca para
# servir de guia, não de contorno.
var mostrar_linhas := false
const COR_DA_LINHA := Color(0.93, 0.95, 0.90, 0.13)


func generate(seed_value: int, w: int, h: int) -> void:
	width = w
	height = h
	if modelo == null:
		modelo = MapaScript.new()
	modelo.gerar(seed_value, w, h)
	detail.seed = seed_value + 71
	detail.noise_type = FastNoiseLite.TYPE_SIMPLEX
	detail.frequency = 0.4

	tiles.clear()
	for row in range(height):
		for col in range(width):
			tiles[Vector2i(col, row)] = _make_tile(col, row)
	_rebuild_meshes()


func _make_tile(col: int, row: int) -> Dictionary:
	var p := Vector2i(col, row)
	var center := tile_to_world(col, row)
	# Ruído fino só para quebrar a monotonia da cor: não mexe em tipo, nível nem altura.
	var speck := detail.get_noise_2d(center.x * 4.0, center.z * 4.0)

	var tipo: String = modelo.tipo(p)
	var t := {
		"center": center,
		"pos": p,
		"type": tipo,
		"water": tipo == "água",
		"level": modelo.nivel(p),
		"height": modelo.altura_relativa(p),
	}
	if tipo == "água":
		t.color = Color(0.16, 0.26, 0.34).lerp(Color(0.11, 0.20, 0.28), absf(speck))
	else:
		t.color = CORES.get(tipo, Color(1.0, 0.0, 1.0))

	# Variação sutil de cor por hexágono, para não parecer papel de parede. Só o RGB varia: o alpha
	# fica em 1.0 para o vértice não carregar uma transparência que ninguém pediu.
	var variation := 0.92 + absf(speck) * 0.16
	t.color = Color(t.color.r * variation, t.color.g * variation, t.color.b * variation, 1.0)
	return t


func _rebuild_meshes() -> void:
	if land_mesh == null:
		land_mesh = MeshInstance3D.new()
		land_mesh.name = "Terreno"
		add_child(land_mesh)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for tile in tiles.values():
		_add_tile_geometry(st, tile)
	st.generate_normals()
	land_mesh.mesh = st.commit()

	if land_mesh.material_override == null:
		# Rampa de 3 bandas em shader próprio, decidida em docs/estudio/02-arte.md.
		# O vértice já traz cor em espaço linear, então o shader só decide a luz.
		var shader := load("res://shaders/terreno.gdshader") as Shader
		if shader != null:
			var mat := ShaderMaterial.new()
			mat.shader = shader
			land_mesh.material_override = mat
			_aplicar_textura(mat)
		else:
			var mat := StandardMaterial3D.new()
			mat.vertex_color_use_as_albedo = true
			mat.roughness = 0.95
			mat.metallic = 0.0
			# Sem descarte de face: o winding das paredes varia com a altura.
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			land_mesh.material_override = mat

	_add_grid_lines()


# Camada da textura procedural por bioma. A ordem é a mesma do shader
# (shaders/terreno.gdshader), que decide o padrão pelo primeiro componente do UV2 do vértice.
const CAMADAS := {
	"água": 0.0,
	"planície": 1.0,
	"campo": 2.0,
	"floresta": 3.0,
	"colina": 4.0,
	"montanha": 5.0,
}

# Ajuste da textura procedural do terreno. Os valores moram aqui, e não só no shader, para a prova
# headless conseguir ler o que de fato chega ao material e para o ajuste fino acontecer em um lugar só.
const TEXTURA_FORCA := 0.85
const TEXTURA_ESCALA := 1.6
const TEXTURA_CONTRASTE := 1.0
const TEXTURA_LONGE := 0.30
const ONDULACAO := 0.16
# Falso relevo: o gradiente de um grão de luz entra no albedo e o topo plano do hexágono ganha sombra
# e brilho de terreno acidentado. É o que dá forma ao mapa enquanto não existe altura por casa.
const RELEVO := 0.30
const RELEVO_ESCALA := 4.2
# Diferença de brilho entre hexágonos vizinhos: identidade de cada casa, sem virar xadrez colorido.
const VARIACAO_TOM := 0.08
# Diferença de brilho em escala de província, uns 18 hexágonos de diâmetro.
const MANCHA_REGIONAL := 0.06
# Exposição da rampa de luz do terreno. Com 1.0 a captura de abertura media planície em 69% de valor;
# com 0.45 a mesma casa cai para 53%, que é a faixa de Civilization V e a que 02-arte.md pede no render.
const EXPOSICAO := 0.45
# Escurecimento das duas faces da parede lateral do hexágono, em fração da cor do topo.
const BISEL_ALTURA := 0.03          # quanto o miolo do tampo sobe em relação à borda da casa
const BISEL_RAIO := 0.88            # raio do miolo, em fração do raio do hexágono
const ESCURECE_BISEL := 0.0         # a face do bisel entra com a cor do miolo: quem separa é a luz, não o tom
const ESCURECE_LATERAL := 0.0
const ESCURECE_LATERAL2 := 0.0


func camada_do_tipo(tipo: String) -> float:
	# Tipo desconhecido cai em planície, que é o terreno neutro, em vez de virar buraco preto.
	return float(CAMADAS.get(tipo, 1.0))


func _aplicar_textura(mat: ShaderMaterial) -> void:
	mat.set_shader_parameter("textura_forca", TEXTURA_FORCA)
	mat.set_shader_parameter("textura_escala", TEXTURA_ESCALA)
	mat.set_shader_parameter("textura_contraste", TEXTURA_CONTRASTE)
	mat.set_shader_parameter("textura_longe", TEXTURA_LONGE)
	mat.set_shader_parameter("ondulacao", ONDULACAO)
	mat.set_shader_parameter("relevo", RELEVO)
	mat.set_shader_parameter("relevo_escala", RELEVO_ESCALA)
	mat.set_shader_parameter("variacao_tom", VARIACAO_TOM)
	mat.set_shader_parameter("mancha_regional", MANCHA_REGIONAL)
	mat.set_shader_parameter("exposicao", EXPOSICAO)


func ajustar_textura(forca: float) -> void:
	# Serve à captura de comparação: com forca 0 o terreno volta a ser chapado.
	var mat: ShaderMaterial = null
	if land_mesh != null:
		mat = land_mesh.material_override as ShaderMaterial
	if mat != null:
		mat.set_shader_parameter("textura_forca", clampf(forca, 0.0, 1.0))


func _variacao_do_hex(c: Vector3) -> float:
	# Tom próprio do hexágono, de 0 a 1: entra como diferença leve de brilho, não como deslocamento
	# do padrão, para a textura não cortar na divisa entre duas casas vizinhas do mesmo bioma.
	return 0.5 + 0.5 * detail.get_noise_2d(c.x * 3.1 + 41.0, c.z * 2.7 - 17.0)


func _add_tile_geometry(st: SurfaceTool, tile: Dictionary) -> void:
	var c: Vector3 = tile.center
	var h: float = tile.height
	# Normal por face (-1 no grupo suave): sem isso o SurfaceTool suaviza a normal do vértice de
	# canto entre o tampo e a parede, e cada casa vira uma almofada com halo claro no meio.
	st.set_smooth_group(-1)
	# Cor de vértice no Godot é espaço linear: converter o sRGB escolhido acima.
	var top: Color = tile.color.srgb_to_linear()
	var side: Color = tile.color.darkened(ESCURECE_LATERAL).srgb_to_linear()
	# UV2 não é coordenada de imagem aqui: x é a camada do bioma e y é o deslocamento do hexágono.
	var uv := Vector2(camada_do_tipo(str(tile.type)), _variacao_do_hex(c))

	# Pico no centro: montanha vira cone, colina vira domo suave. O pico da montanha é baixo de
	# propósito: com 0,85 a 1,55 por cima do nível 3 a serra ficava com 2,9 de altura, o dobro do
	# degrau, e a silhueta deixava de dizer qual casa é nível 3 e qual é nível 4. Agora a altura de
	# uma montanha é quase toda o nível dela, e o miolo desconta as encostas.
	var pico_montanha := 0.60 + absf(detail.get_noise_2d(c.x * 2.0, c.z * 2.0)) * 0.45
	var peak := 0.0
	if tile.type == "montanha":
		peak = pico_montanha
	elif tile.type == "colina":
		peak = 0.14
	# Ápice fora do centro: com o pico no meio geométrico, vinte casas de serra viram uma fileira de
	# tendas alinhadas na rede. O deslocamento sai do mesmo ruído e não passa de 0,24.
	var desvio := Vector3.ZERO
	if tile.type == "montanha":
		desvio = Vector3(detail.get_noise_2d(c.x * 3.7 + 11.0, c.z * 3.7) * 0.24, 0.0,
			detail.get_noise_2d(c.x * 3.7, c.z * 3.7 + 23.0) * 0.24)

	# Tampo com bisel: o miolo sobe BISEL_ALTURA e o anel da borda fica no nível da casa, então cada
	# um dos seis lados do tampo ganha normal inclinada própria. Sem o bisel todo topo é horizontal,
	# cai na mesma banda de luz e a rampa de três bandas não tem o que quantizar: o mapa inteiro vira
	# um plano de placas planas. A água fica sem bisel de propósito, para a superfície ser um plano.
	var bisel := 0.0 if tile.water else BISEL_ALTURA
	var raio_miolo := 1.0 if tile.water else BISEL_RAIO
	# Miolo acima do anel, não abaixo: com y_centro = h + 0.02 e o anel em h + 0.10 a casa virava
	# prato com borda levantada, e o olho via um hexágono dentro do outro em todo tampo de terra.
	var y_anel := h + bisel
	var y_centro := h + peak + bisel + (0.0 if tile.water else 0.02)
	var cor_bisel: Color = top if tile.water else top.darkened(ESCURECE_BISEL)
	if bisel > 0.0:
		for i in range(6):
			var a := _corner(c, i) + Vector3(0.0, h, 0.0)
			var b := _corner(c, i + 1) + Vector3(0.0, h, 0.0)
			var ai := _corner(c, i, R * raio_miolo) + Vector3(0.0, y_anel, 0.0)
			var bi := _corner(c, i + 1, R * raio_miolo) + Vector3(0.0, y_anel, 0.0)
			st.set_uv2(uv)
			st.set_color(cor_bisel)
			st.add_vertex(a)
			st.set_uv2(uv)
			st.set_color(cor_bisel)
			st.add_vertex(b)
			st.set_uv2(uv)
			st.set_color(cor_bisel)
			st.add_vertex(bi)
			st.set_uv2(uv)
			st.set_color(cor_bisel)
			st.add_vertex(a)
			st.set_uv2(uv)
			st.set_color(cor_bisel)
			st.add_vertex(bi)
			st.set_uv2(uv)
			st.set_color(cor_bisel)
			st.add_vertex(ai)
	# Miolo do tampo: leque de seis triângulos do centro até o anel de cima.
	for i in range(6):
		var a := _corner(c, i, R * raio_miolo) + Vector3(0.0, y_anel, 0.0)
		var b := _corner(c, i + 1, R * raio_miolo) + Vector3(0.0, y_anel, 0.0)
		st.set_uv2(uv)
		st.set_color(top)
		st.add_vertex(Vector3(c.x + desvio.x, y_centro, c.z + desvio.z))
		st.set_uv2(uv)
		st.set_color(top)
		st.add_vertex(a)
		st.set_uv2(uv)
		st.set_color(top)
		st.add_vertex(b)

	# Paredes laterais: só onde a casa vizinha é mais baixa. Antes toda casa desenhava as seis
	# paredes desde o nível do mar, e mesmo num planalto plano as duas paredes de cada divisa
	# ficavam coplanares no mesmo lugar: o empate de profundidade virava uma linha escura em toda
	# aresta do mapa, que é a sujeira que o autor viu na captura de 03/12/2026. Agora a parede
	# nasce na altura do vizinho, então divisa de mesmo nível não gera geometria nenhuma.
	var p: Vector2i = tile.pos
	for i in range(6):
		var base := 0.0
		var vizinho := p + Vector2i(DIRS[(6 - i) % 6])
		if tiles.has(vizinho):
			base = float(tiles[vizinho].height)
			if base >= h - 0.001:
				continue
		if h - base <= 0.001:
			continue
		var a1 := _corner(c, i) + Vector3(0.0, h, 0.0)
		var b1 := _corner(c, i + 1) + Vector3(0.0, h, 0.0)
		var a0 := Vector3(a1.x, base, a1.z)
		var b0 := Vector3(b1.x, base, b1.z)
		st.set_uv2(uv)
		st.set_color(side)
		st.add_vertex(a1)
		st.set_uv2(uv)
		st.set_color(side)
		st.add_vertex(b1)
		st.set_uv2(uv)
		st.set_color(side)
		st.add_vertex(b0)
		st.set_uv2(uv)
		st.set_color(side.darkened(ESCURECE_LATERAL2))
		st.add_vertex(a1)
		st.set_uv2(uv)
		st.set_color(side.darkened(ESCURECE_LATERAL2))
		st.add_vertex(b0)
		st.set_uv2(uv)
		st.set_color(side.darkened(ESCURECE_LATERAL2))
		st.add_vertex(a0)


func _add_grid_lines() -> void:
	if line_mesh == null:
		line_mesh = MeshInstance3D.new()
		line_mesh.name = "Linhas"
		add_child(line_mesh)
	if not mostrar_linhas:
		line_mesh.mesh = null
		return
	var im := ImmediateMesh.new()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = COR_DA_LINHA
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	im.surface_begin(Mesh.PRIMITIVE_LINES, mat)
	for tile in tiles.values():
		var c: Vector3 = tile.center
		var y: float = tile.height + 0.03
		for i in range(6):
			var a := _corner(c, i)
			var b := _corner(c, i + 1)
			im.surface_add_vertex(Vector3(a.x, y, a.z))
			im.surface_add_vertex(Vector3(b.x, y, b.z))
	im.surface_end()
	line_mesh.mesh = im


# Liga e desliga a grade de leitura sem reconstruir o relevo inteiro.
func definir_linhas(ligadas: bool) -> void:
	mostrar_linhas = ligadas
	_add_grid_lines()


func _corner(center: Vector3, i: int, raio: float = R) -> Vector3:
	# Vértices a cada 60 graus, começando em -30: topo pontudo.
	var angle := deg_to_rad(60.0 * float(i) - 30.0)
	return Vector3(center.x + raio * cos(angle), 0.0, center.z + raio * sin(angle))


# --- Conversões e consultas -------------------------------------------------

func tile_to_world(col: int, row: int) -> Vector3:
	return Vector3(SQRT3 * R * (float(col) + float(row) * 0.5), 0.0, 1.5 * R * float(row))


func world_to_tile(pos: Vector3) -> Vector2i:
	var row := pos.z / (1.5 * R)
	var col := pos.x / (SQRT3 * R) - row * 0.5
	return _cube_round(col, row)


func _cube_round(qf: float, rf: float) -> Vector2i:
	var x := qf
	var z := rf
	var y := -x - z
	var rx := roundf(x)
	var ry := roundf(y)
	var rz := roundf(z)
	var dx := absf(rx - x)
	var dy := absf(ry - y)
	var dz := absf(rz - z)
	if dx > dy and dx > dz:
		rx = -ry - rz
	elif dy > dz:
		ry = -rx - rz
	else:
		rz = -rx - ry
	return Vector2i(int(rx), int(rz))


func has_tile(p: Vector2i) -> bool:
	return tiles.has(p)


func tile_at(p: Vector2i) -> Dictionary:
	return tiles.get(p, {})


func tile_top(p: Vector2i) -> float:
	var t = tiles.get(p)
	return t.height if t != null else 0.0


func tile_at_ray(origem: Vector3, direcao: Vector3) -> Vector2i:
	# Escolhe a casa pela face de cima e não pelo plano do chão. Com o relevo em degraus o tampo fica
	# até 1,90 acima do mar e mirar no chão jogava o clique na casa de trás: o desvio chegava a 1,5
	# casa, mais que a meia largura de 0,75. Aqui cada candidata é testada no próprio nível do tampo e
	# vence a que o raio cruza primeiro. O disco de raio 3 em volta da casa do chão basta, porque o
	# desvio máximo é 1,5 casa.
	var chao = Plane(Vector3.UP, 0.0).intersects_ray(origem, direcao)
	if chao == null:
		return Vector2i(-999, -999)
	var central: Vector2i = world_to_tile(chao)
	if absf(direcao.y) < 0.00001:
		return central
	var melhor := central
	var melhor_t := INF
	for dq: int in range(-3, 4):
		for dr: int in range(maxi(-3, -dq - 3), mini(3, -dq + 3) + 1):
			var casa := Vector2i(central.x + dq, central.y + dr)
			if not tiles.has(casa):
				continue
			var t := (tile_top(casa) - origem.y) / direcao.y
			if t <= 0.0 or t >= melhor_t:
				continue
			var ponto := origem + direcao * t
			if world_to_tile(ponto) == casa:
				melhor_t = t
				melhor = casa
	if not tiles.has(melhor):
		return Vector2i(-999, -999)
	return melhor


func is_passable(p: Vector2i) -> bool:
	var t = tiles.get(p)
	if t == null or t.water:
		return false
	if t.type == "montanha":
		return false
	return true


func neighbors(p: Vector2i) -> Array:
	var out := []
	for d in DIRS:
		var n: Vector2i = p + d
		if tiles.has(n):
			out.append(n)
	return out


func find_path(from: Vector2i, to: Vector2i, max_steps: int) -> Array:
	if from == to or not is_passable(to):
		return []
	var frontier := [from]
	var came := {from: from}
	var depth := {from: 0}
	while not frontier.is_empty():
		var current: Vector2i = frontier.pop_front()
		if current == to:
			break
		if depth[current] >= max_steps:
			continue
		for n in neighbors(current):
			if came.has(n) or not is_passable(n):
				continue
			came[n] = current
			depth[n] = depth[current] + 1
			frontier.append(n)
	if not came.has(to):
		return []
	var path := []
	var step: Vector2i = to
	while step != from:
		path.push_front(step)
		step = came[step]
	return path


func land_tiles() -> Array:
	var out := []
	for p in tiles.keys():
		if is_passable(p):
			out.append(p)
	return out


func map_bounds() -> Array:
	var min_x := 0.0
	var max_x := 0.0
	var min_z := 0.0
	var max_z := 0.0
	for col in range(width):
		for row in range(height):
			var c := tile_to_world(col, row)
			min_x = minf(min_x, c.x - R * SQRT3)
			max_x = maxf(max_x, c.x + R * SQRT3)
			min_z = minf(min_z, c.z - R)
			max_z = maxf(max_z, c.z + R)
	return [Vector3(min_x, 0.0, min_z), Vector3(max_x, 0.0, max_z)]
