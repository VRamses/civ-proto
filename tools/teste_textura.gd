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

# Total esperado de provas: o N é um contrato, não um acidente da máquina.
# Uma prova que aborta antes de contar (SCRIPT ERROR na avaliação do argumento
# do _ok, por exemplo) não soma em provas nem em falhas, então só o total
# entrega o aborto.
const TOTAL_ESPERADO := 111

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
	_conferir_nevoa_explorada()
	_conferir_vegetacao()
	_conferir_determinismo()
	print("")
	if provas != TOTAL_ESPERADO:
		print("FALHOU: TESTE DA TEXTURA: contou %d provas, esperava %d" % [provas, TOTAL_ESPERADO])
		falhas += 1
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
	# Mapa do tamanho do que o jogo sorteia. Num mapa pequeno podia n�o sobrar nenhuma dupla de
	# montanhas vizinhas, e a� a conta das cristas passava sem exercitar crista nenhuma.
	g.generate(SEMENTE, 34, 24)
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

	# A névoa é pintada no fragmento do terreno e precisa saber a que casa o pixel pertence: isso
	# viaja em UV, que estava livre (o bioma viaja em UV2 e o ajustar_textura nunca chamou set_uv).
	# A casa no UV tem de existir no mapa e tem de ser a casa onde o vértice está de verdade: é a
	# prova de que a tinta de uma casa não pode cair sobre a vizinha.
	var uv_bruto = arr[Mesh.ARRAY_TEX_UV]
	_ok(uv_bruto != null, "a malha do terreno tem UV com a casa de cada vértice")
	var uvs: PackedVector2Array = uv_bruto
	_ok(uvs.size() == vertices.size(), "todo vértice leva a casa dele no UV")
	var casa_fora := 0
	for i in range(vertices.size()):
		var p := Vector2i(int(round(uvs[i].x)), int(round(uvs[i].y)))
		if not g.has_tile(p) or absf(uvs[i].x - float(p.x)) > 0.0001 \
				or absf(uvs[i].y - float(p.y)) > 0.0001:
			casa_fora += 1
			continue
		var centro: Vector3 = g.tile_to_world(p.x, p.y)
		if Vector2(vertices[i].x - centro.x, vertices[i].z - centro.z).length() > HEX_GRID.R + 0.001:
			casa_fora += 1
	_ok(casa_fora == 0, "todo vértice mora na casa que o UV dele diz, e a casa existe no mapa")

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
	# três bandas entrega o mesmo valor em quase toda a tela. Cada casa de terra entrega doze faces de
	# bisel (seis lados do anel, dois triângulos cada); água não tem bisel de propósito.
	#
	# A conta abaixo é de triângulos, e é exata: doze do bisel, seis do leque do tampo em toda casa,
	# seis vezes o número de lados por cume, quatro triângulos por trecho de crista, e dois por parede
	# de degrau. Contar por janela de normal deixou de servir quando a montanha ganhou crista: a face
	# de crista pode ficar quase de pé ou quase deitada, e aí ela saía da janela e a conta virava
	# ruído. A janela continua aqui só para provar que o bisel inclina mesmo as faces da casa.
	var casas_de_terra := 0
	for tile in g.tiles.values():
		if not tile.water:
			casas_de_terra += 1
	var inclinadas := 0
	for f in range(total):
		var ny := ns[f * 3].y
		if ny > 0.05 and ny < 0.999:
			inclinadas += 1
	# Cumes, cristas e paredes entram na conta a partir das mesmas funções que desenham, então a prova
	# pega qualquer peça que suma da malha, mas não recalcula a silhueta por conta própria.
	var tri_esperados := 6 * g.tiles.size() + 12 * casas_de_terra
	var cumes_por_casa := {}
	var cristas_por_casa := {}
	var paredes := 0
	for tile in g.tiles.values():
		if str(tile.type) == "montanha":
			var quantos: int = g.cumes_da_casa(tile.pos).size()
			cumes_por_casa[quantos] = int(cumes_por_casa.get(quantos, 0)) + 1
			tri_esperados += g.faces_do_cume() * quantos
			var quantas: int = g.cristas_da_casa(tile.pos).size()
			cristas_por_casa[quantas] = int(cristas_por_casa.get(quantas, 0)) + 1
			tri_esperados += g.faces_da_crista() * quantas
		var h := float(tile.height)
		for i in range(6):
			var viz: Vector2i = Vector2i(tile.pos) + Vector2i(HEX_GRID.DIRS[(6 - i) % 6])
			var base := 0.0
			if g.has_tile(viz):
				base = float(g.tile_at(viz).height)
			if base < h - 0.001 and h - base > 0.001:
				paredes += 1
	tri_esperados += 2 * paredes
	_ok(total == tri_esperados,
		"a malha tem os triângulos do tampo, do bisel, dos cumes, das cristas e das paredes (contados %d, esperados %d)" % [total, tri_esperados])
	_ok(inclinadas >= 12 * casas_de_terra,
		"o bisel inclina as faces de toda casa de terra (inclinadas %d)" % inclinadas)
	# Nenhuma normal virada para baixo: no terreno em degraus toda face olha para cima ou fica de pé.
	# É a prova de que a ordem dos vértices da crista não inverteu a face para o lado da sombra.
	var de_cabeca_para_baixo := 0
	for f in range(total):
		if ns[f * 3].y < -0.0001:
			de_cabeca_para_baixo += 1
	_ok(de_cabeca_para_baixo == 0, "nenhuma face do terreno tem normal virada para baixo")
	_ok(g.faces_do_cume() == HEX_GRID.LADOS_DO_CUME * 3,
		"o cume custa uma encosta de dois triângulos e um ápice por lado")
	_ok(g.faces_da_crista() == HEX_GRID.CRISTA_PASSOS * 2,
		"cada casa gasta uma meia-água de dois triângulos por trecho de muralha")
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
	# A cordilheira. Cada aresta dividida com outra montanha ganha uma muralha, e a linha de cume dela
	# corre sobre a própria aresta: as duas casas desenham meia-água cada uma e as duas concordam no
	# colo do meio e nos dois cantos, senão sobra degrau na divisa e dá para contar as casas pelo
	# serrilhado. A cumeira também não pode passar dos dois cumes, senão a casa de nível menor
	# exibiria um pico mais alto que o dela e a altura deixaria de contar o nível.
	var cristas_esperadas := 0
	var cristas_contadas := 0
	var fio_fora := 0
	var sela_diferente := 0
	var sela_alta := 0
	var crista_solta := 0
	for tile in g.tiles.values():
		if str(tile.type) != "montanha":
			continue
		var minhas: Array = g.cristas_da_casa(tile.pos)
		cristas_contadas += minhas.size()
		var apice := float(tile.height) + HEX_GRID.BISEL_ALTURA + _pico(g, tile.pos)
		for i in range(6):
			var viz: Vector2i = Vector2i(tile.pos) + Vector2i(HEX_GRID.DIRS[(6 - i) % 6])
			if not g.has_tile(viz) or str(g.tile_at(viz).type) != "montanha":
				continue
			cristas_esperadas += 1
			var alvo: Vector3 = (Vector3(tile.center) + Vector3(g.tile_at(viz).center)) * 0.5
			var achei := {}
			for crista in minhas:
				var meio: Vector3 = crista["meio"]
				if absf(meio.x - alvo.x) < 0.0001 and absf(meio.z - alvo.z) < 0.0001:
					achei = crista
					break
			if achei.is_empty():
				fio_fora += 1
				continue
			# A cumeira é a aresta: o meio do trecho cai no meio entre os dois centros e o
			# comprimento é o lado do hexágono.
			var pa: Vector3 = achei["a"]
			var pb: Vector3 = achei["b"]
			var meio_do_trecho: Vector3 = (pa + pb) * 0.5
			if absf(meio_do_trecho.x - alvo.x) > 0.0001 or absf(meio_do_trecho.z - alvo.z) > 0.0001 \
					or absf(Vector2(pa.x - pb.x, pa.z - pb.z).length() - HEX_GRID.R) > 0.0001:
				fio_fora += 1
			if float(achei["colo"]) <= float(achei["y_anel"]) + 0.0001 \
					or float(achei["canto_a"]) < float(achei["y_fim"]) - 0.0001 \
					or float(achei["canto_b"]) < float(achei["y_fim"]) - 0.0001:
				crista_solta += 1
			var apice_viz := float(g.tile_at(viz).height) + HEX_GRID.BISEL_ALTURA + _pico(g, viz)
			if float(achei["colo"]) >= minf(apice, apice_viz) - 0.0001:
				sela_alta += 1
			for outra in g.cristas_da_casa(viz):
				var m2: Vector3 = outra["meio"]
				if absf(m2.x - alvo.x) < 0.0001 and absf(m2.z - alvo.z) < 0.0001:
					if absf(float(outra["colo"]) - float(achei["colo"])) > 0.0001:
						sela_diferente += 1
					# Os cantos são a mesma cota de propósito, mas cada casa os nomeia pelo lado
					# dela: a ordem pode trocar, os dois valores não.
					var meus := [float(achei["canto_a"]), float(achei["canto_b"])]
					var dela := [float(outra["canto_a"]), float(outra["canto_b"])]
					meus.sort()
					dela.sort()
					if absf(float(meus[0]) - float(dela[0])) > 0.0001 \
							or absf(float(meus[1]) - float(dela[1])) > 0.0001:
						sela_diferente += 1
	_ok(cristas_esperadas > 0 and cristas_contadas == cristas_esperadas,
		"toda aresta dividida com outra montanha tem uma muralha de rocha (contadas %d, esperadas %d)" % [cristas_contadas, cristas_esperadas])
	_ok(fio_fora == 0, "a linha de cume de cada muralha corre sobre a aresta dividida com a vizinha")
	_ok(sela_diferente == 0, "as duas casas da aresta põem a cumeira na mesma cota, colo e cantos")
	_ok(sela_alta == 0 and crista_solta == 0,
		"a cumeira fica acima do pé e abaixo dos dois cumes (colos altos %d, cumeiras soltas %d)" % [sela_alta, crista_solta])


func _pico(g, p: Vector2i) -> float:
	# Altura do cume mais alto da casa, acima do tampo dela. Sai do mesmo lugar que desenha.
	var maior := 0.0
	for cume in g.cumes_da_casa(p):
		maior = maxf(maior, float(cume["altura"]))
	return maior


func _conferir_nevoa() -> void:
	# A névoa deixou de ser geometria: ela é pintada no fragmento do terreno, a partir de uma imagem
	# de estado do tamanho do mapa. A prova lê os uniformes do shader, o material do terreno e a
	# imagem, e não a conta que pinta, para não repetir a fórmula que está conferindo.
	var g := HEX_GRID.new()
	g.generate(SEMENTE, 34, 24)
	var nevoa = NEVOA.new()
	nevoa.construir(g)
	nevoa.atualizar(g, {}, {})
	_ok(nevoa.imagem() != null and nevoa.imagem().get_width() == int(g.width)
			and nevoa.imagem().get_height() == int(g.height)
			and nevoa.tamanho() == Vector2i(int(g.width), int(g.height)),
		"a imagem de estado da névoa tem um pixel por casa, do tamanho do mapa")
	_ok(nevoa.imagem().get_format() == Image.FORMAT_RG8,
		"a imagem de estado tem duas bandas: o estado da casa e o tom dela")
	var sem_estado := 0
	var tom_fora := 0
	for tile in g.tiles.values():
		var p: Vector2i = tile.pos
		var cor := nevoa.imagem().get_pixel(p.x, p.y)
		if int(round(cor.r * 255.0)) != NEVOA.DESCONHECIDA \
				or nevoa.estado_da_casa(p) != NEVOA.DESCONHECIDA:
			sem_estado += 1
		var esperado := (NEVOA.jitter_da_casa(p) / NEVOA.JITTER_MAXIMO + 1.0) * 0.5
		if absf(cor.g - esperado) > 0.005:
			tom_fora += 1
	_ok(sem_estado == 0, "casa sem visão nenhuma entra na imagem como desconhecida")
	_ok(tom_fora == 0, "o canal de tom da imagem é o mesmo tom que a função pura devolve")
	# Nenhuma geometria de névoa: nem nó, nem malha, nem material próprio. Quem pinta é o material do
	# terreno, que já existia para a textura.
	_ok(g.get_node_or_null("Nevoa") == null and g.get_node_or_null("NevoaExplorada") == null,
		"a névoa não monta nó nenhum na cena: não existe chapa flutuando sobre o terreno")
	_ok(not nevoa.has_method("malha_do_hex") and not nevoa.has_method("origem_da_casa")
			and not nevoa.has_method("material_da_explorada"),
		"o módulo da névoa não guarda mais malha, plano nem material próprio")
	var mat := g.land_mesh.material_override as ShaderMaterial
	_ok(mat != null, "o material do terreno existe para a névoa pintar")
	nevoa.ligar(mat)
	_ok(mat.get_shader_parameter("nevoa_estado") is ImageTexture,
		"o material do terreno recebe a textura de estado da névoa")
	_ok(mat.get_shader_parameter("nevoa_tamanho") == Vector2(float(g.width), float(g.height)),
		"o material recebe o tamanho da imagem, que é o do mapa")
	_ok(is_equal_approx(float(mat.get_shader_parameter("nevoa_ligada")), 1.0),
		"ligar a névoa manda o shader pintar a casa")
	# O shader declara os nove ajustes da pintura, e nenhuma das tintas leva o hint source_color: as
	# constantes de nevoa3d.gd já estão em espaço linear e a conversão aconteceria duas vezes.
	var u := _uniformes()
	var nomes := ["nevoa_estado", "nevoa_tamanho", "nevoa_ligada", "nevoa_cor_desconhecida",
		"nevoa_cor_anel", "nevoa_cor_explorada", "nevoa_raio_da_casa", "nevoa_raio_do_miolo",
		"nevoa_jitter_maximo"]
	var faltando := 0
	var com_srgb := 0
	for nome in nomes:
		if not u.has(nome):
			faltando += 1
			continue
		var d: Dictionary = u[nome]
		if str(d.get("hint_string", "")).contains("source_color"):
			com_srgb += 1
	_ok(faltando == 0, "o shader do terreno declara os nove ajustes da névoa")
	_ok(com_srgb == 0, "as tintas da névoa chegam em espaço linear, sem conversão de sRGB no shader")
	# O amostrador não aparece com o filtro na lista de uniformes (a lista devolve só "Texture2D"), então
	# a prova lê a declaração: sem filtro e sem repetição, uma casa é um pixel e a borda do mapa não
	# puxa casa do outro lado.
	var codigo: String = (load(CAMINHO_SHADER) as Shader).code
	_ok(codigo.contains("filter_nearest") and codigo.contains("repeat_disable"),
		"a imagem de névoa é amostrada sem filtro e sem repetição: uma casa é um pixel")
	# As tintas e os raios são os mesmos que o módulo publica, e chegam como parâmetro de material:
	# nenhum número duplicado no shader.
	_ok((mat.get_shader_parameter("nevoa_cor_desconhecida") as Vector3).is_equal_approx(
				NEVOA.vetor_de(NEVOA.COR_DESCONHECIDA))
			and (mat.get_shader_parameter("nevoa_cor_anel") as Vector3).is_equal_approx(
				NEVOA.vetor_de(NEVOA.COR_DO_ANEL))
			and (mat.get_shader_parameter("nevoa_cor_explorada") as Vector3).is_equal_approx(
				NEVOA.vetor_de(NEVOA.COR_EXPLORADA))
			and is_equal_approx(float(mat.get_shader_parameter("nevoa_raio_do_miolo")),
				NEVOA.RAIO_DO_MIOLO)
			and is_equal_approx(float(mat.get_shader_parameter("nevoa_raio_da_casa")), NEVOA.R)
			and is_equal_approx(float(mat.get_shader_parameter("nevoa_jitter_maximo")),
				NEVOA.JITTER_MAXIMO),
		"o shader recebe as três tintas, o raio da casa e o do miolo e o tom, sem número repetido")
	# A métrica do shader é a do hexágono de topo pontudo: raio inscrito igual a raiz de três sobre
	# dois, aresta em 1,0 e miolo que para antes da borda.
	_ok(is_equal_approx(NEVOA.R, HEX_GRID.R)
			and is_equal_approx(NEVOA.INRAIO, HEX_GRID.SQRT3 * 0.5 * HEX_GRID.R)
			and NEVOA.RAIO_DO_MIOLO < NEVOA.R,
		"o raio da casa e o raio inscrito da métrica são os do hexágono, e o miolo para antes da borda")
	# O anel de contorno é o que faz o mosaico se ler: é o corpo vezes um fator, e continua a tinta
	# mais clara da cobertura. A prova compara só o RGB, porque o alfa da constante do anel é 1 e o do
	# produto é o fator.
	var corpo: Color = NEVOA.COR_DESCONHECIDA
	var anel: Color = NEVOA.COR_DO_ANEL
	_ok(anel.get_luminance() > corpo.get_luminance()
			and absf(anel.r - corpo.r * NEVOA.FATOR_DO_ANEL) < 0.0005
			and absf(anel.g - corpo.g * NEVOA.FATOR_DO_ANEL) < 0.0005
			and absf(anel.b - corpo.b * NEVOA.FATOR_DO_ANEL) < 0.0005,
		"o anel de contorno é o corpo vezes FATOR_DO_ANEL, e é a tinta mais clara da cobertura")
	# O tom por casa: sai de uma conta com as coordenadas, então a mesma casa devolve sempre o mesmo
	# número em qualquer execução, e o módulo não passa de JITTER_MAXIMO.
	var tons := {}
	var instavel := 0
	var jitter_fora := 0
	for tile in g.tiles.values():
		var p: Vector2i = tile.pos
		var j := NEVOA.jitter_da_casa(p)
		if not is_equal_approx(j, NEVOA.jitter_da_casa(p)):
			instavel += 1
		if absf(j) > NEVOA.JITTER_MAXIMO + 0.0001:
			jitter_fora += 1
		tons[snappedf(j, 0.0001)] = true
	_ok(instavel == 0, "o tom da casa coberta é o mesmo a cada chamada: sem sorteio e sem estado")
	_ok(jitter_fora == 0, "o tom de cada casa fica dentro de ±2 %")
	_ok(tons.size() > g.tiles.size() / 4,
		"as casas cobertas não saem todas do mesmo tom (tons distintos=%d)" % tons.size())
	# Desligar devolve o terreno sem tinta, e não apaga o estado: religar não precisa refazer nada.
	nevoa.desligar(mat)
	_ok(is_equal_approx(float(mat.get_shader_parameter("nevoa_ligada")), 0.0)
			and nevoa.estado_da_casa(Vector2i(0, 0)) == NEVOA.DESCONHECIDA,
		"desligar a névoa devolve o terreno sem tinta e não apaga o estado das casas")
	_ok(NEVOA.cor_do_estado(NEVOA.EM_VISAO) == Color(1, 1, 1)
			and NEVOA.cor_do_estado(NEVOA.EXPLORADA) == NEVOA.COR_EXPLORADA
			and NEVOA.cor_do_estado(NEVOA.DESCONHECIDA) == NEVOA.COR_DESCONHECIDA,
		"a tinta de cada estado sai da mesma tabela: casa em visão é branco, que é o neutro")
	g.free()


func _conferir_nevoa_explorada() -> void:
	# Casa explorada fora de visão: a memória multiplica a cor do terreno no próprio fragmento, então
	# o relevo que o jogador já conhece continua desenhando por baixo. Não existe segunda camada, nem
	# segundo material: é o mesmo shader, com um caminho por estado da casa.
	var g := HEX_GRID.new()
	g.generate(SEMENTE, 34, 24)
	var nevoa = NEVOA.new()
	nevoa.construir(g)
	var visivel := {}
	var explorado := {}
	var i := 0
	for tile in g.tiles.values():
		if i % 3 == 0:
			visivel[tile.pos] = true
		elif i % 3 == 1:
			explorado[tile.pos] = true
		i += 1
	nevoa.atualizar(g, visivel, explorado)
	var erradas := 0
	var lidas_erradas := 0
	for tile in g.tiles.values():
		var p: Vector2i = tile.pos
		var esperado: int = NEVOA.DESCONHECIDA
		if visivel.has(p):
			esperado = NEVOA.EM_VISAO
		elif explorado.has(p):
			esperado = NEVOA.EXPLORADA
		var byte := int(round(nevoa.imagem().get_pixel(p.x, p.y).r * 255.0))
		if byte != esperado:
			erradas += 1
		if nevoa.estado_da_casa(p) != esperado:
			lidas_erradas += 1
	_ok(erradas == 0, "a imagem de estado guarda o estado certo em cada casa do mapa")
	_ok(lidas_erradas == 0,
		"o estado lido por casa vem da mesma imagem, e não de uma segunda conta")
	var contagem: Dictionary = nevoa.contar_por_tinta()
	_ok(int(contagem["visivel"]) == visivel.size()
			and int(contagem["explorada"]) == explorado.size()
			and int(contagem["desconhecida"]) == g.tiles.size() - visivel.size() - explorado.size(),
		"a contagem por estado bate com os três conjuntos e fecha com o mapa")
	# A memória escurece sem apagar: é uma multiplicação, então o relevo que o jogador já conhece
	# continua à vista. A cobertura é o contrário, e a cor dela está na prova anterior.
	_ok(NEVOA.COR_EXPLORADA.r > 0.3 and NEVOA.COR_EXPLORADA.r < 1.0
			and NEVOA.COR_EXPLORADA.r > NEVOA.COR_DESCONHECIDA.r,
		"a casa em memória escurece sem apagar: multiplica por 0,62 e deixa o relevo à vista")
	# Atualizar duas vezes com o mesmo estado não reescreve a imagem: só casa que muda de estado é
	# repintada, e é isso que segura o envio da imagem para a placa de vídeo.
	var antes: PackedByteArray = nevoa.imagem().get_data()
	nevoa.atualizar(g, visivel, explorado)
	_ok(nevoa.imagem().get_data() == antes, "sem mudança de estado a imagem de névoa não é reescrita")
	nevoa.atualizar(g, {}, {})
	_ok(nevoa.imagem().get_data() != antes, "casa que sai de visão volta para o estado certo na imagem")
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
