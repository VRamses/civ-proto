extends SceneTree
# Prova da textura procedural do terreno: o shader, a camada por bioma que viaja no UV2 do vértice e
# o ajuste que chega ao material. Nenhuma imagem é lida aqui, porque não existe imagem de terreno no
# projeto: o padrão é conta feita no fragmento.
# Roda sem tela: Godot --headless --path . --script tools/teste_textura.gd --quit

const HEX_GRID := preload("res://scripts/hex_grid.gd")
const CAMINHO_SHADER := "res://shaders/terreno.gdshader"
const SEMENTE := 20261201

const TIPOS := ["água", "planície", "campo", "floresta", "colina", "montanha"]

var falhas := 0
var provas := 0


func _initialize() -> void:
	print("== teste da textura do terreno ==")
	_conferir_shader()
	_conferir_camadas()
	_conferir_malha()
	_conferir_cores()
	_conferir_material()
	_conferir_determinismo()
	print("")
	print("provas: %d | falhas: %d" % [provas, falhas])
	if falhas > 0:
		print("TESTE DA TEXTURA FALHOU")
		quit(1)
	else:
		print("TESTE DA TEXTURA OK")
		quit(0)


func _ok(condicao: bool, texto: String) -> void:
	provas += 1
	if not condicao:
		falhas += 1
		print("FALHA: " + texto)


func _uniformes() -> Dictionary:
	var shader := load(CAMINHO_SHADER) as Shader
	var nomes := {}
	for u in shader.get_shader_uniform_list():
		var d: Dictionary = u
		nomes[str(d.get("name", ""))] = d
	return nomes


func _conferir_shader() -> void:
	var shader := load(CAMINHO_SHADER) as Shader
	_ok(shader != null, "o shader do terreno carrega")
	var u := _uniformes()
	# A rampa de 3 bandas é a decisão de arte e continua sendo o que o shader faz com a luz.
	_ok(u.has("banda_baixa") and u.has("banda_alta"), "a rampa de 3 bandas continua declarada")
	_ok(u.has("forca_baixa") and u.has("forca_media") and u.has("forca_alta"), "as três forças de banda continuam declaradas")
	_ok(u.has("saturacao"), "a saturação do vértice continua declarada")
	# O que esta rodada acrescenta.
	_ok(u.has("textura_forca"), "o shader declara a força da textura")
	_ok(u.has("textura_escala"), "o shader declara a escala da textura")
	_ok(u.has("textura_contraste"), "o shader declara o contraste da textura")
	_ok(u.has("textura_longe"), "o shader declara o quanto a textura sobrevive ao longe")
	_ok(u.has("ondulacao"), "o shader declara a ondulação da água")
	_ok(u.has("relevo"), "o shader declara a força do falso relevo")
	_ok(u.has("relevo_escala"), "o shader declara a escala do falso relevo")
	_ok(u.has("variacao_tom"), "o shader declara a diferença de tom entre hexágonos")
	_ok(u.has("mancha_regional"), "o shader declara a mancha regional")
	_ok(u.has("exposicao"), "o shader declara a exposição da rampa de luz")
	# O ponto de ajuste da escala precisa caber a escala que o código usa hoje.
	var escala: Dictionary = u.get("textura_escala", {})
	var faixa := str(escala.get("hint_string", ""))
	var partes := faixa.split(",")
	var maximo := float(partes[1]) if partes.size() > 1 else 0.0
	_ok(maximo >= float(HEX_GRID.TEXTURA_ESCALA), "a faixa do ajuste de escala cobre o valor usado no código")


func _conferir_camadas() -> void:
	var g := HEX_GRID.new()
	var vistas := {}
	for tipo in TIPOS:
		var camada := g.camada_do_tipo(tipo)
		vistas[camada] = true
	_ok(vistas.size() == 6, "os seis biomas têm camada própria")
	_ok(g.camada_do_tipo("água") == 0.0, "água é a camada 0")
	_ok(g.camada_do_tipo("planície") == 1.0, "planície é a camada 1")
	_ok(g.camada_do_tipo("campo") == 2.0, "campo é a camada 2")
	_ok(g.camada_do_tipo("floresta") == 3.0, "floresta é a camada 3")
	_ok(g.camada_do_tipo("colina") == 4.0, "colina é a camada 4")
	_ok(g.camada_do_tipo("montanha") == 5.0, "montanha é a camada 5")
	_ok(g.camada_do_tipo("pântano") == 1.0, "tipo desconhecido cai em planície")
	g.free()


func _malha(g) -> Array:
	return (g.land_mesh.mesh as ArrayMesh).surface_get_arrays(0)


func _conferir_malha() -> void:
	var g := HEX_GRID.new()
	g.generate(SEMENTE, 20, 14)
	var mesh := g.land_mesh.mesh as ArrayMesh
	_ok(mesh.get_surface_count() == 1, "o terreno continua numa superfície só")
	var arr := _malha(g)
	var vertices: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var cores: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	var uv2 = arr[Mesh.ARRAY_TEX_UV2]
	_ok(uv2 != null, "a malha do terreno tem UV2")
	var uv: PackedVector2Array = uv2
	_ok(uv.size() == vertices.size(), "todo vértice tem UV2")
	_ok(cores.size() == vertices.size(), "todo vértice continua com cor")

	# Normais por face. Com o grupo suave padrão do SurfaceTool, o tampo e a parede de um mesmo canto
	# dividem vértice e a normal sai na média: cada hexágono virava uma bolha iluminada, que foi o
	# defeito que o autor viu no mapa. Esta prova fixa o grupo -1 do _add_tile_geometry.
	var normais = arr[Mesh.ARRAY_NORMAL]
	_ok(normais != null, "a malha do terreno tem normais")
	var ns: PackedVector3Array = normais
	var faces_chapadas := 0
	var total := ns.size() / 3
	for f in range(total):
		var a := ns[f * 3]
		var b := ns[f * 3 + 1]
		var c := ns[f * 3 + 2]
		if a.distance_to(b) < 0.001 and a.distance_to(c) < 0.001:
			faces_chapadas += 1
	_ok(faces_chapadas == total, "toda face tem normal única, sem média entre tampo e parede")

	# Bisel do tampo. Sem ele o tampo é horizontal, a normal é a mesma em toda a cena e a rampa de
	# três bandas entrega o mesmo valor em quase toda a tela. A conta é exata, e não um piso solto:
	# cada casa de terra entrega doze faces de bisel (seis lados do anel, dois triângulos cada) e,
	# quando o miolo tem pico (colina ou montanha), mais seis do leque. Água não tem bisel nem pico,
	# então fica plana de propósito e não entra na conta.
	#
	# A janela da normal separa as três famílias de face do terreno: parede lateral é vertical
	# (normal em y zero), tampo é horizontal (normal em y um) e bisel fica no meio. A janela antiga
	# era 0,25 a 0,95 e passou a falhar em 03/12/2026 sem nada quebrar: com o bisel baixo que tirou
	# a borda escura das casas, a face do anel ficou em 0,97, acima do teto da janela. O que a prova
	# cobra é a existência do bisel, não o ângulo dele, e por isso o teto agora é 0,999.
	var casas_de_terra := 0
	var com_pico := 0
	for tile in g.tiles.values():
		if not tile.water:
			casas_de_terra += 1
			if str(tile.type) == "montanha" or str(tile.type) == "colina":
				com_pico += 1
	var inclinadas := 0
	for f in range(total):
		var ny := ns[f * 3].y
		if ny > 0.05 and ny < 0.999:
			inclinadas += 1
	_ok(inclinadas == 12 * casas_de_terra + 6 * com_pico,
		"cada casa de terra tem as seis faces inclinadas do bisel")
	_ok(HEX_GRID.BISEL_ALTURA > 0.0 and HEX_GRID.BISEL_RAIO > 0.5 and HEX_GRID.BISEL_RAIO < 1.0,
		"o bisel sobe e o miolo é menor que a casa")

	# A camada que chega ao shader tem que cobrir exatamente os biomas que existem no mapa.
	var esperadas := {}
	var presentes := {}
	for tile in g.tiles.values():
		esperadas[g.camada_do_tipo(str(tile.type))] = true
	var valor_min := 99.0
	var valor_max := -99.0
	var variacoes := {}
	for i in range(uv.size()):
		presentes[uv[i].x] = true
		valor_min = minf(valor_min, uv[i].y)
		valor_max = maxf(valor_max, uv[i].y)
		variacoes[snappedf(uv[i].y, 0.01)] = true
	_ok(presentes.size() == esperadas.size(), "o UV2 leva ao shader a mesma quantidade de camadas que o mapa tem")
	var conferem := true
	for camada in esperadas.keys():
		if not presentes.has(camada):
			conferem = false
	_ok(conferem, "toda camada usada no mapa aparece no UV2")
	_ok(valor_min >= 0.0 and valor_max <= 1.0, "a variação por hexágono fica entre 0 e 1")
	_ok(variacoes.size() > 20, "a variação por hexágono muda de casa para casa")
	g.free()


func _conferir_cores() -> void:
	var g := HEX_GRID.new()
	g.generate(SEMENTE, 12, 10)
	var arr := _malha(g)
	var cores: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	# A textura não inventa cor: o vértice continua saindo da cor do bioma em hex_grid.gd, no tampo,
	# na lateral e na lateral escurecida. A textura só multiplica por cima, no fragmento.
	var esperadas := {}
	for tile in g.tiles.values():
		var top: Color = tile.color.srgb_to_linear()
		var side: Color = tile.color.darkened(HEX_GRID.ESCURECE_LATERAL).srgb_to_linear()
		esperadas[top] = true
		esperadas[top.darkened(HEX_GRID.ESCURECE_BISEL)] = true
		esperadas[side] = true
		esperadas[side.darkened(HEX_GRID.ESCURECE_LATERAL2)] = true
	var fora_da_paleta := 0
	for i in range(cores.size()):
		var achou := false
		for esperada in esperadas.keys():
			var d: Color = cores[i]
			var e: Color = esperada
			if absf(d.r - e.r) < 0.012 and absf(d.g - e.g) < 0.012 and absf(d.b - e.b) < 0.012 and absf(d.a - e.a) < 0.012:
				achou = true
				break
		if not achou:
			fora_da_paleta += 1
	_ok(fora_da_paleta == 0, "toda cor de vértice sai da cor do bioma, a textura só multiplica por cima")
	# O alpha do vértice é 1.0: a textura não inventa transparência nem no tampo nem na lateral.
	var todos_opacos := true
	for i in range(cores.size()):
		if not is_equal_approx(cores[i].a, 1.0):
			todos_opacos = false
	_ok(todos_opacos, "o vértice continua opaco, com ou sem textura")
	g.free()


func _conferir_material() -> void:
	var g := HEX_GRID.new()
	g.generate(SEMENTE, 10, 8)
	var mat := g.land_mesh.material_override as ShaderMaterial
	_ok(mat != null, "o terreno usa ShaderMaterial")
	_ok(str(mat.shader.resource_path) == CAMINHO_SHADER, "o material aponta para o shader do terreno")
	_ok(is_equal_approx(float(mat.get_shader_parameter("textura_forca")), HEX_GRID.TEXTURA_FORCA), "a força da textura chega ao material")
	_ok(is_equal_approx(float(mat.get_shader_parameter("textura_escala")), HEX_GRID.TEXTURA_ESCALA), "a escala da textura chega ao material")
	_ok(is_equal_approx(float(mat.get_shader_parameter("textura_contraste")), HEX_GRID.TEXTURA_CONTRASTE), "o contraste da textura chega ao material")
	_ok(is_equal_approx(float(mat.get_shader_parameter("textura_longe")), HEX_GRID.TEXTURA_LONGE), "o quanto sobrevive ao longe chega ao material")
	_ok(is_equal_approx(float(mat.get_shader_parameter("ondulacao")), HEX_GRID.ONDULACAO), "a ondulação da água chega ao material")
	_ok(is_equal_approx(float(mat.get_shader_parameter("relevo")), HEX_GRID.RELEVO), "a força do falso relevo chega ao material")
	_ok(is_equal_approx(float(mat.get_shader_parameter("relevo_escala")), HEX_GRID.RELEVO_ESCALA), "a escala do falso relevo chega ao material")
	_ok(is_equal_approx(float(mat.get_shader_parameter("variacao_tom")), HEX_GRID.VARIACAO_TOM), "a diferença de tom por hexágono chega ao material")
	_ok(is_equal_approx(float(mat.get_shader_parameter("mancha_regional")), HEX_GRID.MANCHA_REGIONAL), "a mancha regional chega ao material")
	_ok(is_equal_approx(float(mat.get_shader_parameter("exposicao")), HEX_GRID.EXPOSICAO), "a exposição da rampa de luz chega ao material")
	_ok(HEX_GRID.EXPOSICAO > 0.0 and HEX_GRID.EXPOSICAO < 1.0, "a exposição escurece o terreno em vez de clarear")
	# O ajuste da captura de comparação: 0 devolve o terreno chapado e o teto é 1.
	g.ajustar_textura(0.0)
	_ok(is_equal_approx(float(mat.get_shader_parameter("textura_forca")), 0.0), "ajustar_textura aceita desligar a textura")
	g.ajustar_textura(2.0)
	_ok(is_equal_approx(float(mat.get_shader_parameter("textura_forca")), 1.0), "ajustar_textura prende o teto em 1")
	g.free()


func _conferir_determinismo() -> void:
	# Mesma semente, mesmo mapa: o UV2 tem que sair igual, senão a captura de comparação não vale.
	var a := HEX_GRID.new()
	a.generate(SEMENTE, 8, 6)
	var uv_a: PackedVector2Array = _malha(a)[Mesh.ARRAY_TEX_UV2]
	var b := HEX_GRID.new()
	b.generate(SEMENTE, 8, 6)
	var uv_b: PackedVector2Array = _malha(b)[Mesh.ARRAY_TEX_UV2]
	_ok(uv_a.size() == uv_b.size(), "duas gerações iguais têm a mesma quantidade de vértices")
	var igual := true
	for i in range(mini(uv_a.size(), uv_b.size())):
		if uv_a[i].distance_to(uv_b[i]) > 0.0001:
			igual = false
			break
	_ok(igual, "a mesma semente devolve o mesmo UV2")
	a.free()
	b.free()
