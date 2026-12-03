extends SceneTree
# Prova da textura procedural do terreno: o shader, a camada por bioma que viaja no UV2 do vértice e
# o ajuste que chega ao material. Nenhuma imagem é lida aqui, porque não existe imagem de terreno no
# projeto: o padrão é conta feita no fragmento.
# Roda sem tela: Godot --headless --path . --script tools/teste_textura.gd --quit

const HEX_GRID := preload("res://scripts/hex_grid.gd")
const NEVOA := preload("res://scripts/nevoa3d.gd")
const VEGETACAO := preload("res://scripts/vegetacao3d.gd")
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
	_conferir_nevoa()
	_conferir_tinta_cobre_a_casa()
	_conferir_vegetacao()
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
	# A conta da serra: colina continua com o domo de seis faces, montanha agora entrega dois ou três
	# cumes, cada cume com cinco encostas (dois triângulos cada) e cinco triângulos de ápice. Os
	# parâmetros saem da mesma função que desenha, então a prova pega qualquer cume que suma do
	# desenho, mas não recalcula a silhueta por conta própria.
	var esperadas_inclinadas := 12 * casas_de_terra
	var cumes_por_casa := {}
	for tile in g.tiles.values():
		if str(tile.type) == "montanha":
			var quantos: int = g.cumes_da_casa(tile.pos).size()
			cumes_por_casa[quantos] = int(cumes_por_casa.get(quantos, 0)) + 1
			esperadas_inclinadas += g.faces_do_cume() * quantos
		elif str(tile.type) == "colina":
			esperadas_inclinadas += 6
	_ok(inclinadas == esperadas_inclinadas,
		"cada casa de terra tem as faces inclinadas do bisel e do relevo (contadas %d, esperadas %d)" % [inclinadas, esperadas_inclinadas])
	_ok(g.faces_do_cume() == HEX_GRID.LADOS_DO_CUME * 3,
		"o cume custa cinco encostas de dois triângulos mais cinco triângulos de ápice")
	_ok(HEX_GRID.BISEL_ALTURA > 0.0 and HEX_GRID.BISEL_RAIO > 0.5 and HEX_GRID.BISEL_RAIO < 1.0,
		"o bisel sobe e o miolo é menor que a casa")
	_conferir_serra(g, cumes_por_casa)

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


func _conferir_serra(g, cumes_por_casa: Dictionary) -> void:
	# A serra é silhueta, não cor: cada casa de montanha tem dois ou três cumes alinhados numa crista,
	# o mais alto dentro da faixa declarada, e todos com o pé dentro do miolo da própria casa.
	var casas_de_montanha := 0
	var fora_da_faixa := 0
	var pe_fora := 0
	var mais_alto := 0.0
	for tile in g.tiles.values():
		if str(tile.type) != "montanha":
			continue
		casas_de_montanha += 1
		var cumes: Array = g.cumes_da_casa(tile.pos)
		var centro: Vector3 = tile.center
		for cume in cumes:
			var altura := float(cume["altura"])
			mais_alto = maxf(mais_alto, altura)
			if altura > HEX_GRID.CUME_ALTO + 0.0001:
				fora_da_faixa += 1
			var d: Vector3 = (cume["centro"] as Vector3) - centro
			if Vector2(d.x, d.z).length() + float(cume["raio"]) > HEX_GRID.BISEL_RAIO:
				pe_fora += 1
	var quantos_ok := true
	for quantos in cumes_por_casa.keys():
		if int(quantos) < HEX_GRID.CUMES_MIN or int(quantos) > HEX_GRID.CUMES_MAX:
			quantos_ok = false
	_ok(casas_de_montanha > 0 and quantos_ok, "toda casa de montanha tem de dois a três cumes")
	_ok(fora_da_faixa == 0 and mais_alto >= HEX_GRID.CUME_BAIXO,
		"o cume mais alto fica entre o cume baixo e o cume alto declarados")
	_ok(pe_fora == 0, "o pé de cada cume cabe no miolo da própria casa")
	_ok(mais_alto <= HEX_GRID.CUME_ALTO + 0.0001, "nenhuma serra passa do teto de altura")
	# O relevo que a névoa lê é altura da geometria acima do tampo, e sai da mesma função do desenho.
	var relevo_errado := 0
	for tile in g.tiles.values():
		var esperado := 0.0
		if not bool(tile.water):
			if str(tile.type) == "montanha":
				var alto := 0.0
				for cume in g.cumes_da_casa(tile.pos):
					alto = maxf(alto, float(cume["altura"]))
				esperado = HEX_GRID.BISEL_ALTURA + alto
			elif str(tile.type) == "colina":
				esperado = HEX_GRID.BISEL_ALTURA + 0.16
			else:
				esperado = HEX_GRID.BISEL_ALTURA + 0.02
		if absf(float(tile.relief) - esperado) > 0.0001:
			relevo_errado += 1
		if absf(float(g.altura_do_relevo(tile.pos)) - float(tile.relief)) > 0.0001:
			relevo_errado += 1
	_ok(relevo_errado == 0, "a altura de relevo de cada casa acompanha a geometria dela")


func _conferir_nevoa() -> void:
	# A tinta da névoa pousa acima do relevo da própria casa. Era o defeito do pico atravessando a
	# névoa em casa desconhecida. A malha é a de sempre: o que muda é só a altura da instância.
	var g := HEX_GRID.new()
	g.generate(SEMENTE, 20, 14)
	var nevoa = NEVOA.new()
	nevoa.construir(g, g)
	nevoa.atualizar(g, {}, {})
	var no := g.get_node_or_null("Nevoa") as MultiMeshInstance3D
	_ok(no != null and no.multimesh != null, "a camada da névoa monta uma MultiMesh")
	if no == null or no.multimesh == null:
		g.free()
		return
	var mm := no.multimesh
	_ok(mm.instance_count == g.tiles.size(), "a névoa desenha uma instância por casa sem visão")
	# A transformação da MultiMesh não volta no renderer dummy do headless, então a prova lê a mesma
	# função que monta a instância em vez de reler a matriz.
	var no_tampo := 0
	var acima_da_tinta := 0
	var relevos_ok := 0
	for tile in g.tiles.values():
		var p: Vector2i = tile.pos
		var origem: Vector3 = nevoa.origem_da_casa(g, p)
		var esperado := float(g.tile_top(p)) + float(g.altura_do_relevo(p)) + NEVOA.DESLOCAMENTO_Y
		if absf(origem.y - esperado) > 0.001:
			no_tampo += 1
		if origem.y < float(g.tile_top(p)) + float(g.altura_do_relevo(p)):
			acima_da_tinta += 1
		if str(tile.type) == "montanha" and origem.y > float(g.tile_top(p)) + 0.2:
			relevos_ok += 1
	_ok(no_tampo == 0, "a tinta sobe com o relevo da casa em vez de ficar presa no tampo")
	_ok(acima_da_tinta == 0, "nenhum pico fica acima da tinta da névoa")
	_ok(relevos_ok > 0, "a tinta das casas de serra sobe mais que a das casas planas")
	var arrays := nevoa.malha_do_hex().surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	_ok(vertices.size() == 19 and indices.size() == 54,
		"a malha da névoa continua com dezenove vértices e cinquenta e quatro índices")
	var raio_do_tampo := 0.0
	for v in vertices:
		if is_zero_approx(v.y):
			raio_do_tampo = maxf(raio_do_tampo, Vector2(v.x, v.z).length())
	_ok(is_equal_approx(raio_do_tampo, NEVOA.RAIO_DA_CASA),
		"o tampo da névoa continua no raio exato da casa")
	no.queue_free()
	g.free()


func _conferir_tinta_cobre_a_casa() -> void:
	# A tinta cobre a casa inteira, e não só o tampo. São duas pontas, e as duas foram defeito:
	# vértice acima do tampo da tinta é o cume furando a névoa, e vértice abaixo do fundo da saia
	# é a faixa clara no pé da parede da serra coberta. A medida sai da malha do terreno, e não da
	# fórmula que desenha a tinta, para a prova não repetir a conta que está conferindo.
	var g := HEX_GRID.new()
	g.generate(SEMENTE, 20, 14)
	var nevoa = NEVOA.new()
	nevoa.construir(g, g)
	var vertices: PackedVector3Array = _malha(g)[Mesh.ARRAY_VERTEX]
	# Só o miolo da casa conta: vértice de aresta pertence à casa vizinha ou à parede do degrau,
	# que é coberta pela saia da casa de cima.
	var miolo := 0.8660254037844386 - 0.05
	var acima := 0
	var abaixo := 0
	var pior_acima := 0.0
	var pior_abaixo := 0.0
	for v in vertices:
		var p: Vector2i = g.world_to_tile(v)
		if not g.has_tile(p):
			continue
		var centro := g.tile_to_world(p.x, p.y)
		if Vector2(v.x - centro.x, v.z - centro.z).length() > miolo:
			continue
		var tampo := nevoa.origem_da_casa(g, p).y
		var fundo := nevoa.fundo_da_casa(g, p)
		if v.y > tampo + 0.0001:
			acima += 1
			pior_acima = maxf(pior_acima, v.y - tampo)
		if v.y < fundo - 0.0001:
			abaixo += 1
			pior_abaixo = maxf(pior_abaixo, fundo - v.y)
	_ok(acima == 0, "nenhum vertice da casa fica acima do tampo da tinta (pior excesso %.4f)" % pior_acima)
	# A ponta de baixo é medida contra o tampo da vizinha mais baixa, e não contra o miolo: a
	# parede do degrau é justamente a aresta da casa, e é ela que a saia existe para cobrir.
	var frestas := 0
	var pior_fresta := 0.0
	var serras_medidas := 0
	for tile in g.tiles.values():
		var p: Vector2i = tile.pos
		var fundo := nevoa.fundo_da_casa(g, p)
		var mais_baixo := INF
		for q_bruta in g.neighbors(p):
			var q: Vector2i = q_bruta
			mais_baixo = minf(mais_baixo, float(g.tile_top(q)))
		if mais_baixo == INF:
			continue
		var excesso := fundo - (mais_baixo - NEVOA.MARGEM_DA_SAIA)
		if excesso > 0.0001:
			frestas += 1
			pior_fresta = maxf(pior_fresta, excesso)
		if str(tile.type) == "montanha" and float(g.altura_do_relevo(p)) > 0.5:
			serras_medidas += 1
	_ok(frestas == 0, "a saia da tinta desce abaixo do tampo da vizinha mais baixa (pior fresta %.4f)" % pior_fresta)
	_ok(abaixo == 0, "nenhum vertice da casa fica abaixo do fundo da saia da tinta (pior fresta %.4f)" % pior_abaixo)
	_ok(serras_medidas > 0, "a prova da saia encontra serra alta para medir")
	# A tinta desconhecida nao pode deixar o relevo se ler antes de ser explorado. O cume mais claro
	# e o da neve, com 0,90 de luz: o que sobra e a tinta vezes ele. O limite de 0,02 e onde o cume
	# deixa de se ler como mancha clara dentro da casa preta (medido em build/: 10 % deixava 0,098
	# e virava cupula cinza; 1,5 % deixa 0,015 e some).
	var luz_do_cume := NEVOA.COR_DESCONHECIDA.get_luminance() * 0.90
	_ok(luz_do_cume <= 0.02, "sob a tinta desconhecida o cume fica abaixo de 0,02 de luz (luz=%.4f)" % luz_do_cume)
	# A transformacao da instancia nao volta no renderer dummy do headless, entao a prova confere a
	# funcao que a monta: o tampo da tinta e o alto da saia nao podem sair do lugar, e a saia so
	# pode esticar para baixo.
	var tampo_fora := 0
	var saia_curta := 0
	for tile in g.tiles.values():
		var p: Vector2i = tile.pos
		var t: Transform3D = nevoa.transformacao_da_casa(g, p)
		var alto := t * Vector3(0.0, 0.0, 0.0)
		var pe := t * Vector3(0.0, -NEVOA.DESLOCAMENTO_Y, 0.0)
		if alto.y < float(g.tile_top(p)) + float(g.altura_do_relevo(p)) + NEVOA.DESLOCAMENTO_Y - 0.0001:
			tampo_fora += 1
		if absf(pe.y - (float(g.tile_top(p)) + float(g.altura_do_relevo(p)))) > 0.0001:
			saia_curta += 1
	_ok(tampo_fora == 0, "o tampo da tinta de toda casa fica acima do relevo dela")
	_ok(saia_curta == 0, "o alto da saia de toda casa encosta no tampo da propria casa")
	no_da_nevoa(g).queue_free()
	g.free()


func no_da_nevoa(g) -> Node:
	return g.get_node_or_null("Nevoa")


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
		# A serra acrescenta a paleta da rocha: base escura, ombro médio, ápice claro e, em casa de
		# nível alto, o gorro de neve do cume mais alto. Sai do tampo já escurecido, porque é essa a
		# cor que a casa de montanha entrega ao cume.
		esperadas[top.darkened(HEX_GRID.ESCURECE_MONTANHA)] = true
		esperadas[top.darkened(HEX_GRID.ESCURECE_MONTANHA).darkened(HEX_GRID.ROCHA_BAIXA)] = true
		esperadas[top.darkened(HEX_GRID.ESCURECE_MONTANHA).darkened(HEX_GRID.ROCHA_BAIXA * 0.4)] = true
		esperadas[top.darkened(HEX_GRID.ESCURECE_MONTANHA).lightened(HEX_GRID.ROCHA_ALTA)] = true
		if int(tile.get("level", 0)) >= HEX_GRID.NIVEL_DA_NEVE:
			esperadas[HEX_GRID.NEVE.srgb_to_linear()] = true
		# Degrau: a aresta clara do topo e a faixa de rocha do pé.
		esperadas[side.lightened(HEX_GRID.CLAREIA_TOPO_DA_PAREDE)] = true
		esperadas[side.darkened(HEX_GRID.ESCURECE_PE_DA_PAREDE)] = true
		# Costa: a beirada da casa de terra que encosta no mar clareia com a espuma.
		esperadas[top.lerp(HEX_GRID.COR_ESPUMA.srgb_to_linear(), HEX_GRID.ESPUMA_NA_COSTA)] = true
	var fora_da_paleta := 0
	for i in range(cores.size()):
		var achou := false
		for esperada in esperadas.keys():
			var d: Color = cores[i]
			var e: Color = esperada
			# O alfa fica de fora desta prova porque ele passou a ser canal de faixa de água, e é
			# provado logo abaixo. Aqui interessa que o RGB venha da cor do bioma.
			if absf(d.r - e.r) < 0.012 and absf(d.g - e.g) < 0.012 and absf(d.b - e.b) < 0.012:
				achou = true
				break
		if not achou:
			fora_da_paleta += 1

	_ok(fora_da_paleta == 0, "toda cor de vértice sai da cor do bioma, a textura só multiplica por cima")
	# O alfa do vértice é o canal da faixa de profundidade do mar: zero em terra, e de 1 a 4 faixas
	# na água (gravado como faixa / 5). Nenhum outro valor é aceito, e a terra continua opaca, que
	# era a prova antiga: a água é a única exceção e ela é discreta, não um alfa qualquer.
	var fora_da_faixa := 0
	var com_faixa := 0
	var terra_opaca := true
	var tem_agua := false
	for tile in g.tiles.values():
		if bool(tile.water):
			tem_agua = true
	for i in range(cores.size()):
		var a: float = cores[i].a
		if is_zero_approx(a):
			continue
		terra_opaca = false
		var faixa: float = a * float(HEX_GRID.FAIXAS_DA_AGUA + 1)
		if faixa >= 0.999 and faixa <= float(HEX_GRID.FAIXAS_DA_AGUA) + 0.001 and absf(faixa - roundf(faixa)) < 0.001:
			com_faixa += 1
		else:
			fora_da_faixa += 1
	_ok(fora_da_faixa == 0, "o alfa do vértice só carrega faixa inteira de água, de 1 a 4")
	_ok(not tem_agua or com_faixa > 0, "o mar do mapa de prova tem faixa de profundidade marcada")
	_ok(tem_agua or terra_opaca, "sem mar no mapa, todo vértice continua em terra")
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


func _conferir_vegetacao() -> void:
	# A vegetação é a única peça do cenário que não mexe na malha do terreno: ela é instância por
	# cima dele. O que se prova é a regra de ocupação (árvore só em floresta, pedra só em colina e
	# montanha), o assentamento exato no tampo da casa e o custo em triângulo por casa.
	var g := HEX_GRID.new()
	g.generate(SEMENTE, 14, 12)
	var raiz := Node3D.new()
	root.add_child(raiz)
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	var vegetacao := VEGETACAO.new()
	vegetacao.construir(raiz, g, material)
	_ok(raiz.get_child_count() >= 1, "a vegetação pendura os nós dela no cenário")
	var do_topo := 0
	var com_material := 0
	for filho in raiz.get_children():
		var mm := filho as MultiMeshInstance3D
		if mm == null:
			continue
		do_topo += 1
		if mm.material_override == material:
			com_material += 1
	_ok(do_topo == raiz.get_child_count() and do_topo >= 2,
		"todo nó de vegetação no cenário é MultiMeshInstance3D")
	_ok(com_material == do_topo, "toda MultiMesh de vegetação usa o material que veio de fora")
	# "Arvores" leva as árvores (com os desenhos 2 e 3 pendurados nela) e "Pedras" leva as pedras: é o
	# que a prova do cenário em main.gd confere pela regra de tipo por nome de nó.
	var arvores_no := 0
	var pedras_no := 0
	for filho in raiz.get_children():
		var mm := filho as MultiMeshInstance3D
		if mm == null or mm.multimesh == null:
			continue
		var quantas := mm.multimesh.instance_count
		for neto in mm.get_children():
			var pendurada := neto as MultiMeshInstance3D
			if pendurada != null and pendurada.multimesh != null:
				quantas += pendurada.multimesh.instance_count
		if str(mm.name).begins_with("Arvores"):
			arvores_no += quantas
		elif str(mm.name) == "Pedras":
			pedras_no += quantas
	_ok(arvores_no == vegetacao.arvores() and pedras_no == vegetacao.pedras(),
		"as instâncias se dividem certo entre os nós Arvores e Pedras")
	_ok(vegetacao.instancias() > 20, "o mapa de prova tem vegetação de sobra")
	_ok(vegetacao.arvores() > 0 and vegetacao.pedras() > 0, "o mapa de prova tem árvore e pedra")
	# Ocupação: árvore nunca cai em casa de pedra e pedra nunca cai em floresta.
	var fora_do_tipo := 0
	var fora_da_altura := 0
	var fora_do_raio := 0
	var por_casa := {}
	for posto in vegetacao.postos():
		var p: Vector2i = posto["casa"]
		var tipo := str(g.tile_at(p).get("type", ""))
		if bool(posto["arvore"]):
			if tipo != "floresta":
				fora_do_tipo += 1
			por_casa[p] = int(por_casa.get(p, 0)) + 1
		elif tipo != "colina" and tipo != "montanha":
			fora_do_tipo += 1
		# Assentamento: a instância fica no tampo da casa, dentro do disco do cenário.
		var posicao: Vector3 = posto["posicao"]
		if absf(posicao.y - g.tile_top(p)) > 0.0001:
			fora_da_altura += 1
		var centro := g.tile_to_world(p.x, p.y)
		if Vector2(posicao.x - centro.x, posicao.z - centro.z).length() > VEGETACAO.RAIO_DO_CENARIO + 0.0001:
			fora_do_raio += 1
	_ok(fora_do_tipo == 0, "árvore só em floresta, pedra só em colina e montanha")
	_ok(fora_da_altura == 0, "toda instância assenta no tampo exato da casa")
	_ok(fora_do_raio == 0, "nenhuma instância sai do disco do cenário")
	var maior_grupo := 0
	for n in por_casa.values():
		maior_grupo = maxi(maior_grupo, int(n))
	_ok(maior_grupo <= VEGETACAO.ARVORES_MAX, "nenhuma casa passa do teto de árvores")
	# Custo: no máximo TETO_DE_ARVORE por árvore e 25 por pedra, que é a malha de cinco lados.
	_ok(vegetacao.triangulos() <= vegetacao.arvores() * VEGETACAO.TETO_DE_ARVORE
			+ vegetacao.pedras() * 25, "o custo em triângulo cabe no teto por casa")
	# Determinismo: nada aqui usa rand de cena, então a segunda construção sai igual.
	var antes := "%d|%d" % [vegetacao.instancias(), vegetacao.triangulos()]
	vegetacao.atualizar("prova", true)
	_ok("%d|%d" % [vegetacao.instancias(), vegetacao.triangulos()] == antes,
		"a vegetação sai igual na segunda construção")
	raiz.queue_free()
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
