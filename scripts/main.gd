extends Node3D
# Protótipo: mapa hexagonal 3D com câmera fixa, unidades e ciclo de turno.
# A verdade do jogo mora em scripts/sim/jogo.gd; este arquivo só desenha e traduz cliques em comandos.
# Todo o código é próprio, sem addons.

const HexGridScript := preload("res://scripts/hex_grid.gd")
const CameraRigScript := preload("res://scripts/camera_rig.gd")
const JogoScript := preload("res://scripts/sim/jogo.gd")
const HudScript := preload("res://scripts/hud.gd")
const SalvarScript := preload("res://scripts/sim/salvar.gd")
const TecnologiasScript := preload("res://scripts/sim/tecnologias.gd")
const FronteiraScript := preload("res://scripts/fronteira3d.gd")
const TutorialScript := preload("res://scripts/sim/tutorial.gd")
const DiplomaciaScript := preload("res://scripts/sim/diplomacia.gd")
const ConstrucaoScript := preload("res://scripts/construcao.gd")
const ModelosScript := preload("res://scripts/modelos3d.gd")
const NevoaScript := preload("res://scripts/nevoa3d.gd")

const CORES_DONO := [Color(0.18, 0.45, 0.22), Color(0.55, 0.18, 0.18)]

# Unidade e cenário: a peça vem de assets/modelos, assenta no tampo do hexágono e cresce com a
# mesma escala em qualquer zoom. A base sobe dois centímetros para não brigar com o bisel do hex.
# Escala medida na captura de 02/12/2026: em 0.92 a unidade lia como caroço de 20 px no hexágono
# de 120 px, então sobe para 1.28 (0,79 de altura vira 1,01, ainda abaixo da colina de nível 1).
const ESCALA_DA_UNIDADE := 1.28
const UNIDADE_BASE := 0.02
const ARVORES_POR_FLORESTA := 2
const PEDRAS_POR_COLINA := 1
const PEDRAS_POR_MONTANHA := 2
const RAIO_DO_CENARIO := 0.52

# Dono do jogador humano, a mesma convenção que o resto da cena já usa. Só as peças
# deste dono recebem comando; as do rival podem ser selecionadas apenas para leitura.
const DONO_HUMANO := 0

# Barra de vida: geometria própria em código, sem sprite e sem textura, sempre virada
# para a câmera fixa. O teto da vida da unidade vem do contrato de combate.
const VIDA_MAX_UNIDADE := 100
const LARGURA_BARRA := 0.62
const ALTURA_BARRA := 0.09
const BORDA_BARRA := 0.05
const BARRA_ALTURA_LOCAL := 0.60
const BARRA_DISTANCIA_REFERENCIA := 24.0
const COR_VIDA_CHEIA := Color(0.36, 0.74, 0.32)
const COR_VIDA_MEDIA := Color(0.86, 0.68, 0.24)
const COR_VIDA_BAIXA := Color(0.80, 0.24, 0.18)
const COR_FUNDO_BARRA := Color(0.05, 0.06, 0.07, 0.9)
const COR_ALVO := Color(0.86, 0.26, 0.20, 0.38)
# Partida salva em user:// porque o build é só leitura e o jogador não tem pasta de dados.
const CAMINHO_SALVO := "user://partida.json"

# Cores dos avisos da cena: âmbar para espera, vermelho para recusa. A tela de
# tecnologia usa as mesmas para o espelho do aviso.
const COR_ESPERA := Color(0.85, 0.70, 0.40)
const COR_RECUSA := Color(0.85, 0.45, 0.42)

var grid
var rig
var sun: DirectionalLight3D
var hud

var hover_marker: MeshInstance3D
var select_marker: MeshInstance3D
var alvo_marker: MeshInstance3D
var hovered := Vector2i(-999, -999)
# Travamento do ponteiro só para as provas: em headless o mouse fica no canto da tela e
# _update_hover sobrescreveria a casa que a prova acabou de escolher.
var hover_travado := false

var jogo
var fronteira
# Digital das posses da última malha de fronteira: só reconstrói quando muda.
var _fronteira_digital := ""
# Névoa de guerra: a camada de tinta e a digital da visão da última reconstrução.
var nevoa
var _nevoa_digital := ""
var _cenario_digital := ""
# Ligada só nas provas antigas de cena: com ela desligada o mapa inteiro fica visível, porque
# as provas de peça contam o que está na tela e a névoa esconderia metade delas.
var sem_nevoa := false
var unidades_view := {}
var cidades_view := {}
var cidades_assinatura := {}
var barras_vida := {}
var construcao := ConstrucaoScript.new()
var modelos := ModelosScript.new()
var cenario_raiz: Node3D = null
var vila_na_captura := false
var selecionada := -1
var seed_value := 20261129
var busy := false
var eventos_vistos := 0
# Estado do tutorial: dicionario simples {indice, concluido}, dono e a cena.
var tutorial := {}
var partida_encerrada := false

# Cache da última prévia entregue ao HUD, para não repintar a cada quadro.
var _previa_chave := ""
var _escala_barras := 0.0
# Quando o R foi armado pela primeira vez; zero quer dizer desarmado.
var _recomeco_armado_em := 0.0
# Tecnologia que espera o segundo clique para trocar a pesquisa e zerar o acumulado.
var _tec_confirmacao := ""

var shot_path := ""
var cidade_na_captura := false
# Só serve para a captura: abre a tela de tecnologia antes do quadro.
var tecnologia_na_captura := false
# Só serve para a captura: abre a tela de diplomacia antes do quadro.
var diplomacia_na_captura := false
var combate_na_captura := false
# Só serve para a captura: anda com a unidade e funda cidade para a névoa mostrar os três estados.
var nevoa_na_captura := false
# Só serve para a captura: abre o painel da casa sobre uma casa comprável.
var casa_na_captura := false
# So serve para a captura: abre o menu inicial antes do quadro.
var menu_na_captura := false
# So serve para a captura: fecha a partida por cultura antes do quadro.
var fim_na_captura := false
# Só serve para a captura: desliga a textura do terreno, para o par antes e depois do documento.
var textura_desligada_na_captura := false

# Quantas provas do --autotest falharam: qualquer uma derruba o código de saída.
var autotest_falhas := 0
# Quantas provas passaram: o rodapé do autoteste imprime este total.
var autotest_oks := 0


func _ready() -> void:
	var autotest := false
	var bench := false
	var so_textura := false
	var so_construcao := false
	for arg in OS.get_cmdline_args():
		if arg.begins_with("--shot="):
			shot_path = arg.substr(7)
		elif arg == "--cidade":
			# Só serve para a captura: abre o painel da cidade antes do quadro.
			cidade_na_captura = true
		elif arg == "--vila":
			# Só serve para a captura: funda uma cidade grande, sem painel, e fecha o zoom nela.
			vila_na_captura = true
		elif arg == "--combate":
			# Só serve para a captura: põe um inimigo ferido ao lado e mostra a prévia.
			combate_na_captura = true
		elif arg == "--casa":
			# Só serve para a captura: abre o painel da casa sobre uma casa comprável.
			casa_na_captura = true
		elif arg == "--tecnologia":
			# Só serve para a captura: abre a tela de tecnologia antes do quadro.
			tecnologia_na_captura = true
		elif arg == "--diplomacia":
			# Só serve para a captura: abre a tela de diplomacia antes do quadro.
			diplomacia_na_captura = true
		elif arg == "--autotest":
			autotest = true
		elif arg == "--fim":
			# So serve para a captura: fecha a partida por cultura antes do quadro.
			fim_na_captura = true
		elif arg == "--menu":
			# So serve para a captura: abre o menu inicial antes do quadro.
			menu_na_captura = true
		elif arg == "--so-construcao":
			# Roda só as provas de cena da cidade e sai: serve para quem mexe em construcao.gd.
			so_construcao = true
		elif arg == "--bench":
			bench = true
		elif arg == "--so-textura":
			# Roda só a prova de quadro da textura e sai: serve para ajustar a prova em segundos.
			so_textura = true
		elif arg == "--sem-textura":
			# Só serve para a captura: desliga a textura do terreno para o par antes e depois.
			textura_desligada_na_captura = true
		elif arg == "--nevoa":
			# Só serve para a captura: anda com o batedor e funda cidade para a névoa ter
			# os três estados na mesma imagem.
			nevoa_na_captura = true

	jogo = JogoScript.new()
	if not jogo.iniciar(seed_value, 34, 24):
		push_error("não consegui iniciar a simulação")
		return

	_setup_environment()
	_setup_grid()
	_setup_markers()
	_setup_fronteira()
	_setup_nevoa()
	_setup_hud()
	_sincronizar_pecas()
	_centralizar_no_inicio()

	if not bench and not autotest and not so_textura and not so_construcao and shot_path == "":
		# O jogo abre no menu; a partida já está montada atrás dele.
		_abrir_menu()

	if bench:
		_bench()
	elif so_textura:
		_so_textura()
	elif so_construcao:
		_so_construcao()
	elif autotest:
		_autotest()
	elif shot_path != "":
		_frame_for_shot()


func _bench() -> void:
	# Mede quadro por segundo com a câmera parada, sem captura no meio.
	print("bench: resolucao ", DisplayServer.window_get_size(), " vsync ", DisplayServer.window_get_vsync_mode())
	for i in range(5):
		await get_tree().create_timer(1.0).timeout
		print("bench: segundo ", i + 1, " fps ", int(Engine.get_frames_per_second()))
	# Custo da textura do terreno: o mesmo enquadramento com a textura desligada e ligada. Com vsync
	# todo número bate no teto de 60, então esta parte desliga o vsync para medir o custo de verdade.
	var vsync_antes := DisplayServer.window_get_vsync_mode()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await get_tree().create_timer(0.5).timeout
	grid.ajustar_textura(0.0)
	await get_tree().create_timer(2.0).timeout
	var fps_sem := int(Engine.get_frames_per_second())
	grid.ajustar_textura(HexGridScript.TEXTURA_FORCA)
	await get_tree().create_timer(2.0).timeout
	var fps_com := int(Engine.get_frames_per_second())
	print("bench textura: sem=", fps_sem, " fps com=", fps_com, " fps, vsync desligado")
	DisplayServer.window_set_vsync_mode(vsync_antes)
	get_tree().quit()


func _setup_environment() -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.30, 0.44, 0.62)
	sky_mat.sky_horizon_color = Color(0.72, 0.76, 0.78)
	sky_mat.ground_bottom_color = Color(0.20, 0.22, 0.20)
	sky_mat.ground_horizon_color = Color(0.55, 0.58, 0.55)

	var sky := Sky.new()
	sky.sky_material = sky_mat

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.42
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled = true
	env.ssao_radius = 1.6
	env.ssao_intensity = 1.4

	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, -38.0, 0.0)
	sun.light_energy = 1.25
	sun.light_color = Color(1.0, 0.96, 0.88)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 90.0
	add_child(sun)


func _setup_grid() -> void:
	grid = HexGridScript.new()
	grid.name = "Grade"
	add_child(grid)
	grid.generate(seed_value, 34, 24)

	rig = CameraRigScript.new()
	rig.name = "CameraRig"
	add_child(rig)
	var bounds: Array = grid.map_bounds()
	rig.bounds_min = bounds[0]
	rig.bounds_max = bounds[1]
	var center: Vector3 = (bounds[0] + bounds[1]) * 0.5
	rig.target = center
	rig.global_position = center
	rig.set_distance(24.0)


func _setup_fronteira() -> void:
	# Uma malha só para todo o mapa, refeita só quando alguma casa muda de dono.
	fronteira = FronteiraScript.new()
	fronteira.construir(grid, grid)
	_atualizar_fronteira(true)


func _atualizar_fronteira(forcar := false) -> void:
	# A reconstrução custa uma volta nas casas conhecidas e a montagem da malha, então
	# roda só quando a digital das posses muda, e não a cada quadro.
	if fronteira == null or grid == null or jogo == null:
		return
	var digital := _digital_das_posses()
	if not sem_nevoa:
		# Com névoa, a malha também depende do que já foi explorado: descobrir uma casa
		# pode revelar fronteira que estava coberta, sem nenhuma posse mudar.
		digital += "|" + _digital_do_explorado()
	if digital == _fronteira_digital and not forcar:
		return
	_fronteira_digital = digital
	fronteira.atualizar(jogo, grid, null if sem_nevoa else jogo.explorado_do_jogador)


func _digital_das_posses() -> String:
	# Barata de propósito: id, dono e quantidade de casas de cada cidade bastam para
	# saber que a fronteira mudou, sem varrer as casas a cada quadro.
	var partes := PackedStringArray()
	var cidades: Array = jogo.cidades
	for c in cidades:
		var cidade: Dictionary = c
		var casas: Array = cidade.get("tiles", [])
		# O somatório das coordenadas entra na digital: carregar uma partida pode manter
		# o mesmo número de casas com a fronteira em outro lugar.
		var soma := 0
		for casa_bruta in casas:
			if casa_bruta is Vector2i:
				var casa: Vector2i = casa_bruta
				soma += casa.x * 31 + casa.y * 7
		partes.append("%d:%d:%d:%d" % [int(cidade.get("id", -1)), int(cidade.get("dono", -1)),
			casas.size(), soma])
	return "|".join(partes)


func _setup_nevoa() -> void:
	# Uma MultiMesh para o mapa inteiro: casa visível não leva instância, casa explorada leva a
	# tinta escura e casa desconhecida leva a tinta de cobertura.
	nevoa = NevoaScript.new()
	nevoa.construir(grid, grid)
	_atualizar_nevoa(true)


func _atualizar_nevoa(forcar := false) -> void:
	# Como a fronteira, a camada só é refeita quando a visão muda: uma volta nas casas por
	# chamada de sincronização, e não a cada quadro.
	if nevoa == null or grid == null or jogo == null:
		return
	var digital := "sem" if sem_nevoa else _digital_da_nevoa()
	if digital == _nevoa_digital and not forcar:
		return
	_nevoa_digital = digital
	if sem_nevoa:
		# Provas antigas de cena: tudo em visão, então nenhuma casa recebe tinta.
		var tudo := {}
		for y in range(jogo.mapa.altura):
			for x in range(jogo.mapa.largura):
				tudo[Vector2i(x, y)] = true
		nevoa.atualizar(grid, tudo, tudo)
		return
	nevoa.atualizar(grid, jogo.visivel_do_jogador, jogo.explorado_do_jogador)


func _digital_da_nevoa() -> String:
	# Texto montado das casas em visão e das já exploradas, na ordem que o jogo devolve. Casa que
	# troca de estado com o total empatado muda a digital, então a camada não fica velha.
	var partes := PackedStringArray()
	for casa_bruta in jogo.tiles_visiveis(DONO_HUMANO):
		var casa: Vector2i = casa_bruta
		partes.append("v%d,%d" % [casa.x, casa.y])
	for casa_bruta in jogo.tiles_explorados(DONO_HUMANO):
		var casa: Vector2i = casa_bruta
		partes.append("e%d,%d" % [casa.x, casa.y])
	return "|".join(partes)


func _atualizar_cenario() -> void:
	# Árvore e pedra só existem em casa já explorada: cenário em casa desconhecida apareceria
	# por cima da névoa, porque a tinta cobre o tampo e não a altura da peça.
	if jogo == null or grid == null:
		return
	var digital := "sem" if sem_nevoa else _digital_do_explorado()
	if digital == _cenario_digital and cenario_raiz != null:
		return
	_cenario_digital = digital
	_povoar_cenario()


func _digital_do_explorado() -> String:
	var partes := PackedStringArray()
	for casa_bruta in jogo.tiles_explorados(DONO_HUMANO):
		var casa: Vector2i = casa_bruta
		partes.append("%d,%d" % [casa.x, casa.y])
	return "|".join(partes)


func _peca_visivel(dono: int, p: Vector2i) -> bool:
	# Peça do rival fora de visão não aparece: é o que dá função ao batedor e o que faz a névoa
	# valer alguma coisa. A peça do jogador humano nunca some, e sem névoa tudo aparece.
	if sem_nevoa or dono == DONO_HUMANO:
		return true
	return jogo.visivel_para(DONO_HUMANO, p)


func _casa_mostravel(p: Vector2i) -> bool:
	# Cenário segue a memória, não a visão: floresta descoberta continua com árvore mesmo depois
	# de a unidade sair de perto, senão o mapa pisca a cada passo.
	if sem_nevoa:
		return true
	return jogo.explorado_por(DONO_HUMANO, p)


func _setup_markers() -> void:
	hover_marker = _make_marker(Color(1.0, 0.95, 0.84, 0.13))
	select_marker = _make_marker(Color(1.0, 0.86, 0.30, 0.35))
	# Disco vermelho no alvo: aparece só quando a prévia da simulação diz que o ataque vale.
	alvo_marker = _make_marker(COR_ALVO)


func _make_marker(color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _build_disc_mesh(0.92)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.no_depth_test = false
	mi.material_override = mat
	mi.visible = false
	add_child(mi)
	return mi


func _build_disc_mesh(scale_factor: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(6):
		var a := Vector3(cos(deg_to_rad(60.0 * i - 30.0)), 0.0, sin(deg_to_rad(60.0 * i - 30.0))) * scale_factor
		var b := Vector3(cos(deg_to_rad(60.0 * (i + 1) - 30.0)), 0.0, sin(deg_to_rad(60.0 * (i + 1) - 30.0))) * scale_factor
		st.add_vertex(Vector3.ZERO)
		st.add_vertex(a)
		st.add_vertex(b)
	st.generate_normals()
	return st.commit()


# ------------------------------------------------------------------ peças 3D

func _sincronizar_pecas() -> void:
	var vivos := {}
	for u in jogo.unidades:
		var id := int(u.id)
		vivos[id] = true
		if not unidades_view.has(id):
			unidades_view[id] = _criar_unidade_view(u)
		else:
			unidades_view[id].position = _unit_position(u.tile)
		# Peça do rival fora de visão some da tela, com a barra de vida que é filha dela.
		unidades_view[id].visible = _peca_visivel(int(u.dono), u.tile)
		_atualizar_barra_vida(id, int(u.vida))
	for id in unidades_view.keys():
		if not vivos.has(id):
			unidades_view[id].queue_free()
			unidades_view.erase(id)
			barras_vida.erase(id)

	var cidades_vivas := {}
	for c in jogo.cidades:
		var id := int(c.id)
		cidades_vivas[id] = true
		# A cidade cresce: mais população e mais edifício mudam o desenho, então a peça é refeita
		# quando a assinatura muda. É barato, são poucas cidades.
		var assinatura := _assinatura_da_cidade(c)
		if not cidades_view.has(id) or cidades_assinatura.get(id, "") != assinatura:
			if cidades_view.has(id):
				cidades_view[id].queue_free()
			cidades_view[id] = _criar_cidade_view(c)
			cidades_assinatura[id] = assinatura
		cidades_view[id].visible = _peca_visivel(int(c.dono), c.tile)
	for id in cidades_view.keys():
		if not cidades_vivas.has(id):
			cidades_view[id].queue_free()
			cidades_view.erase(id)
			cidades_assinatura.erase(id)

	if selecionada >= 0 and jogo.unidade_por_id(selecionada).is_empty():
		selecionada = -1
	_atualizar_nevoa()
	_atualizar_cenario()
	_atualizar_marcador()
	_update_hud()


func _cor_do_dono(dono: int) -> Color:
	if dono >= 0 and dono < CORES_DONO.size():
		return CORES_DONO[dono]
	return Color(0.6, 0.6, 0.6)


func _criar_unidade_view(u: Dictionary) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cor := _cor_do_dono(int(u.dono))
	var tipo := String(u.tipo)
	var arquetipo: String = modelos.arquetipo_de(tipo)
	# Civil leva um tom de palha na tinta: colono e trabalhador não podem se confundir com militar
	# à distância, nem quando o dono é o mesmo.
	if arquetipo == "civil":
		cor = cor.lerp(Color(0.95, 0.88, 0.62), 0.45)
	if arquetipo != "" and modelos.triangulos(arquetipo, cor) > 0:
		mi.mesh = modelos.malha(arquetipo, cor)
		mi.material_override = modelos.material_unico()
		mi.scale = Vector3.ONE * ESCALA_DA_UNIDADE
		add_child(mi)
		mi.position = _unit_position(u.tile)
		var barra := _criar_barra_vida()
		barra.raiz.position = Vector3(0.0, modelos.altura(arquetipo) * ESCALA_DA_UNIDADE + 0.10, 0.0)
		mi.add_child(barra.raiz)
		barras_vida[int(u.id)] = barra
		return mi
	# Peça ausente: a cápsula antiga fica como rede de segurança. Unidade invisível seria pior que
	# unidade sem silhueta, e o aviso da peça faltando já saiu no log.
	var corpo := CapsuleMesh.new()
	corpo.radius = 0.22
	corpo.height = 0.68 if tipo == "guerreiro" else 0.78
	mi.mesh = corpo
	var mat := StandardMaterial3D.new()
	mat.albedo_color = cor
	mat.roughness = 0.65
	mi.material_override = mat
	add_child(mi)
	# A cápsula é centrada na origem, então sobe metade da altura para pousar no tampo.
	mi.position = _unit_position(u.tile) + Vector3(0.0, corpo.height * 0.5, 0.0)
	var barra_capsula := _criar_barra_vida()
	mi.add_child(barra_capsula.raiz)
	barras_vida[int(u.id)] = barra_capsula
	return mi


func _povoar_cenario() -> void:
	# Árvore em floresta, pedra em colina e montanha. Construído uma vez só: o terreno não muda
	# durante a partida. MultiMesh porque são centenas de peças iguais, com a mesma malha pintada
	# e o mesmo material do resto do mapa.
	if cenario_raiz != null:
		cenario_raiz.queue_free()
	cenario_raiz = Node3D.new()
	cenario_raiz.name = "Cenario"
	add_child(cenario_raiz)
	var arvores: Array[Transform3D] = []
	var pedras: Array[Transform3D] = []
	for y in range(jogo.mapa.altura):
		for x in range(jogo.mapa.largura):
			var p := Vector2i(x, y)
			var tipo: String = jogo.mapa.tipo(p)
			var quantas := 0
			var e_arvore := true
			if tipo == "floresta":
				quantas = ARVORES_POR_FLORESTA
				e_arvore = true
			elif tipo == "colina":
				quantas = PEDRAS_POR_COLINA
				e_arvore = false
			elif tipo == "montanha":
				quantas = PEDRAS_POR_MONTANHA
				e_arvore = false
			if quantas == 0 or not _cenario_livre(p) or not _casa_mostravel(p):
				continue
			var base: Vector3 = grid.tile_to_world(x, y) + Vector3(0.0, grid.tile_top(p), 0.0)
			for i in range(quantas):
				var t := _transformacao_do_cenario(p, i, base)
				if e_arvore:
					arvores.append(t)
				else:
					pedras.append(t)
	_montar_multimesh("Arvores", "arvore", arvores)
	_montar_multimesh("Pedras", "rocha", pedras)


func _cenario_livre(p: Vector2i) -> bool:
	# Cidade e unidade ocupam o hexágono: nada de árvore nascendo dentro da praça.
	for c in jogo.cidades:
		if c.tile == p:
			return false
	for u in jogo.unidades:
		if u.tile == p:
			return false
	return true


func _transformacao_do_cenario(p: Vector2i, indice: int, base: Vector3) -> Transform3D:
	# Posição e giro saem de um hash do tile: o mapa é sempre o mesmo, sem rand e sem surpresa
	# entre uma execução e outra, e a captura de ontem compara com a de hoje.
	var angulo := TAU * _sobra(p, indice * 4 + 1)
	var raio := RAIO_DO_CENARIO * (0.25 + 0.75 * _sobra(p, indice * 4 + 2))
	var deslocamento := Vector3(cos(angulo) * raio, 0.0, sin(angulo) * raio)
	var giro := TAU * _sobra(p, indice * 4 + 3)
	# Escala medida na captura: com a peça em tamanho natural a árvore lia como arbusto ao lado do
	# hexágono de 2,0 de largura, então a variação sobe para 1,25 a 1,70 (0,56 a 0,76 de altura).
	var escala := 1.25 + 0.45 * _sobra(p, indice * 4 + 4)
	var base_girada := Basis(Vector3.UP, giro).scaled(Vector3.ONE * escala)
	return Transform3D(base_girada, base + deslocamento)


func _sobra(p: Vector2i, n: int) -> float:
	var h := int(p.x) * 73856093 ^ int(p.y) * 19349663 ^ n * 83492791
	h = absi(h) % 10007
	return float(h) / 10006.0


func _montar_multimesh(nome: String, arquetipo: String, transformacoes: Array[Transform3D]) -> void:
	if transformacoes.is_empty():
		return
	var malha := modelos.malha(arquetipo, Color.WHITE)
	if malha.get_surface_count() == 0:
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = malha
	mm.instance_count = transformacoes.size()
	for i in range(transformacoes.size()):
		mm.set_instance_transform(i, transformacoes[i])
	var no := MultiMeshInstance3D.new()
	no.name = nome
	no.multimesh = mm
	no.material_override = modelos.material_unico()
	cenario_raiz.add_child(no)


func _criar_cidade_view(c: Dictionary) -> Node3D:
	var tile: Vector2i = c.tile
	var cor_do_dono := _cor_do_dono(int(c.dono))
	var node := Node3D.new()
	node.position = grid.tile_to_world(tile.x, tile.y) + Vector3(0.0, grid.tile_top(tile), 0.0)
	# A cidade transborda a casa, como em Civ: de longe ela tem que se ler como cidade, não como
	# um detalhe em cima do hexágono.
	node.scale = Vector3(1.30, 1.30, 1.30)
	add_child(node)

	# Praça hexagonal elevada: assenta a vila no tampo sem flutuar e mostra o dono pelo piso.
	var praca := MeshInstance3D.new()
	praca.mesh = construcao.praca(cor_do_dono)
	praca.material_override = construcao.material_unico()
	node.add_child(praca)

	# Os prédios vêm da vista da cidade (scripts/construcao.gd), que só lê o estado:
	# população vira casa, cada edifício vira um arquétipo. Nada de regra nova aqui.
	var predios := Node3D.new()
	node.add_child(predios)
	construcao.montar(predios, c, cor_do_dono)
	return node

func _assinatura_da_cidade(c: Dictionary) -> String:
	# O que muda o desenho de uma cidade: quem é o dono (a cor da praça e do telhado sai dele),
	# a população (vira casa) e a lista de edifícios (vira arquétipo). Sem o dono na assinatura a
	# cidade tomada pelo rival continuava com a cor do dono anterior.
	return "%d|%d|%s" % [
		int(c.get("dono", 0)),
		int(c.get("populacao", 1)),
		str(c.get("edificios", [])),
	]

func _caixa(tamanho: Vector3, cor: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = tamanho
	mi.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = cor
	mat.roughness = 0.85
	mi.material_override = mat
	return mi


func _unit_position(tile: Vector2i) -> Vector3:
	# A peça autoral tem a base em y=0, então esta é a posição da sola no tampo do hexágono. A
	# cápsula de reserva é centrada e sobe metade da altura por conta própria (ver a rede em
	# _criar_unidade_view).
	var world: Vector3 = grid.tile_to_world(tile.x, tile.y)
	return world + Vector3(0.0, grid.tile_top(tile) + UNIDADE_BASE, 0.0)


func _centralizar_no_inicio() -> void:
	if jogo.unidades.is_empty():
		return
	_center_on(jogo.unidades[0].tile)
	_select(int(jogo.unidades[0].id))


func _center_on(tile: Vector2i) -> void:
	var world: Vector3 = grid.tile_to_world(tile.x, tile.y)
	rig.target = world
	rig.global_position = world


# ------------------------------------------------------------------ vida na tela

func _criar_barra_vida() -> Dictionary:
	# Fundo escuro com borda e, por cima, o preenchimento que cresce da esquerda.
	# A raiz gira junto com a câmera fixa, então a barra fica sempre de frente para ela.
	var raiz := Node3D.new()
	raiz.name = "Vida"
	raiz.position = Vector3(0.0, BARRA_ALTURA_LOCAL, 0.0)
	raiz.rotation_degrees = Vector3(rig.pitch_deg, rig.yaw_deg, 0.0)
	var escala := _escala_barras
	if escala <= 0.0:
		escala = 1.0
	raiz.scale = Vector3(escala, escala, escala)

	var malha := _build_barra_mesh()
	var largura_fundo := LARGURA_BARRA + 2.0 * BORDA_BARRA
	var altura_fundo := ALTURA_BARRA + 2.0 * BORDA_BARRA

	var fundo := MeshInstance3D.new()
	fundo.mesh = malha
	fundo.material_override = _material_barra(COR_FUNDO_BARRA)
	fundo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fundo.scale = Vector3(largura_fundo, altura_fundo, 1.0)
	fundo.position = Vector3(-largura_fundo * 0.5, -altura_fundo * 0.5, 0.0)
	raiz.add_child(fundo)

	var cheio := MeshInstance3D.new()
	cheio.mesh = malha
	cheio.material_override = _material_barra(COR_VIDA_CHEIA)
	cheio.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cheio.scale = Vector3(LARGURA_BARRA, ALTURA_BARRA, 1.0)
	# Deslocamento mínimo no eixo da câmera para o preenchimento não brigar com o fundo.
	cheio.position = Vector3(-LARGURA_BARRA * 0.5, -ALTURA_BARRA * 0.5, 0.01)
	raiz.add_child(cheio)

	return {"raiz": raiz, "cheio": cheio}


func _build_barra_mesh() -> ArrayMesh:
	# Quadrado de 1 x 1 com o canto inferior esquerdo na origem: escalar em x pela
	# fração de vida faz a barra encolher da direita para a esquerda.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.add_vertex(Vector3(0.0, 0.0, 0.0))
	st.add_vertex(Vector3(0.0, 1.0, 0.0))
	st.add_vertex(Vector3(1.0, 1.0, 0.0))
	st.add_vertex(Vector3(0.0, 0.0, 0.0))
	st.add_vertex(Vector3(1.0, 1.0, 0.0))
	st.add_vertex(Vector3(1.0, 0.0, 0.0))
	st.generate_normals()
	return st.commit()


func _material_barra(cor: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = cor
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat


func _atualizar_barra_vida(id: int, vida: int) -> void:
	var dados: Dictionary = barras_vida.get(id, {})
	if dados.is_empty():
		return
	var cheio: MeshInstance3D = dados.cheio
	var fracao := clampf(float(vida) / float(VIDA_MAX_UNIDADE), 0.0, 1.0)
	cheio.scale = Vector3(LARGURA_BARRA * fracao, ALTURA_BARRA, 1.0)
	var mat := cheio.material_override as StandardMaterial3D
	if mat != null:
		mat.albedo_color = _cor_da_vida(fracao)


func _cor_da_vida(fracao: float) -> Color:
	if fracao > 0.6:
		return COR_VIDA_CHEIA
	if fracao > 0.3:
		return COR_VIDA_MEDIA
	return COR_VIDA_BAIXA


func _ajustar_barras() -> void:
	# A barra mantém o mesmo tamanho na tela em qualquer zoom: a escala acompanha a distância.
	if rig == null:
		return
	var fator := clampf(rig.distance / BARRA_DISTANCIA_REFERENCIA, 0.3, 2.4)
	if is_equal_approx(fator, _escala_barras):
		return
	_escala_barras = fator
	for id in barras_vida.keys():
		var dados: Dictionary = barras_vida[id]
		var raiz: Node3D = dados.raiz
		if raiz != null and is_instance_valid(raiz):
			raiz.scale = Vector3(fator, fator, fator)


# ------------------------------------------------------------------ ataque

func _tem_inimigo_em(tile: Vector2i) -> bool:
	# Isto só decide se vale perguntar à simulação; quem julga o ataque é previsao_ataque.
	# Unidade antes da cidade, na mesma ordem em que a simulação escolhe o alvo.
	if selecionada < 0:
		return false
	var u: Dictionary = jogo.unidade_por_id(selecionada)
	if u.is_empty() or int(u.dono) != DONO_HUMANO:
		# Peça do rival está na tela só como leitura: não ataca e não move por esta via.
		return false
	var no_tile: Dictionary = jogo.unidade_no_tile(tile)
	if no_tile.is_empty():
		no_tile = jogo.cidade_no_tile(tile)
	if no_tile.is_empty():
		return false
	return int(no_tile.dono) != int(u.dono)


func _previa_de_ataque(tile: Vector2i) -> Dictionary:
	if selecionada < 0:
		return {}
	return jogo.previsao_ataque(selecionada, tile)


func _atualizar_previa() -> void:
	# A prévia vem inteira da simulação: dano no alvo, dano no atacante, quem morre e o motivo.
	if hud == null:
		return
	var previa := {}
	var alvo := Vector2i(-999, -999)
	if not partida_encerrada and selecionada >= 0 and grid.has_tile(hovered) and _tem_inimigo_em(hovered):
		previa = _previa_de_ataque(hovered)
		if bool(previa.get("ok", false)):
			alvo = hovered
	var chave := "%d,%d|%d|%s" % [hovered.x, hovered.y, selecionada, str(previa)]
	if chave == _previa_chave:
		return
	_previa_chave = chave
	_marcar_alvo(alvo)
	if previa.is_empty():
		hud.esconder_previsao()
	else:
		hud.mostrar_previsao(previa)


func _marcar_alvo(tile: Vector2i) -> void:
	if alvo_marker == null:
		return
	if not grid.has_tile(tile):
		alvo_marker.visible = false
		return
	var world: Vector3 = grid.tile_to_world(tile.x, tile.y)
	alvo_marker.position = world + Vector3(0.0, grid.tile_top(tile) + 0.07, 0.0)
	alvo_marker.visible = true


func _atacar_selecionada(alvo: Vector2i) -> void:
	if busy:
		# Clique em inimigo no meio da animação voltava calado: o turno espera a cena parar.
		if hud != null:
			hud.avisar("O turno está em andamento: aguarde a animação terminar.", Color(0.85, 0.70, 0.40))
		return
	if partida_encerrada or selecionada < 0:
		return
	var previa: Dictionary = _previa_de_ataque(alvo)
	if not bool(previa.get("ok", false)):
		var motivo := String(previa.get("motivo", ""))
		if motivo == "":
			motivo = "a simulação não permitiu"
		hud.avisar("Ataque recusado: " + motivo, Color(0.85, 0.45, 0.42))
		return
	var atacante := selecionada
	var res: Dictionary = jogo.executar({"tipo": "atacar", "unidade": atacante, "alvo": alvo})
	if not bool(res.get("ok", false)):
		var motivo := String(res.get("motivo", ""))
		if motivo == "":
			motivo = "a simulação não explicou"
		hud.avisar("Ataque recusado: " + motivo, Color(0.85, 0.45, 0.42))
		return
	busy = true
	hud.esconder_previsao()
	_previa_chave = ""
	await _animar_golpe(atacante, alvo)
	busy = false
	_publicar_avisos()
	_sincronizar_pecas()
	_verificar_fim()


func _animar_golpe(atacante: int, alvo: Vector2i) -> void:
	# Empurrão curto na direção do alvo e volta, só para o clique ter resposta na tela.
	var node: MeshInstance3D = unidades_view.get(atacante)
	if node == null or not is_instance_valid(node):
		return
	var origem: Vector3 = node.position
	var destino: Vector3 = _unit_position(alvo)
	var tween := create_tween()
	tween.tween_property(node, "position", origem.lerp(destino, 0.42), 0.10)
	tween.tween_property(node, "position", origem, 0.12)
	await tween.finished


# ------------------------------------------------------------------ fim de partida

func _verificar_fim() -> void:
	# A fase é da simulação; a view só abre o painel e para de aceitar comando.
	if hud == null or partida_encerrada:
		return
	var estado: Dictionary = jogo.estado_partida()
	var fase := String(estado.get("fase", "jogando"))
	if fase == "jogando":
		return
	partida_encerrada = true
	_previa_chave = ""
	_marcar_alvo(Vector2i(-999, -999))
	hud.esconder_previsao()
	hud.esconder_unidade()
	hud.mostrar_fim(fase, String(estado.get("motivo", "")), estado)


func _esconder_painel_fim() -> void:
	# O HUD novo pode não ter este método: o painel também sabe se fechar no próprio botão.
	if hud != null and hud.has_method("esconder_fim"):
		hud.esconder_fim()


# ------------------------------------------------------------------ interface

func _setup_hud() -> void:
	hud = HudScript.new()
	add_child(hud)
	hud.montar()
	hud.pedido_turno.connect(_next_turn)
	hud.pedido_fundar.connect(_found_city)
	hud.pedido_produzir.connect(_produzir)
	# O sinal é do HUD novo; a checagem só evita quebrar a cena enquanto ele é escrito.
	if hud.has_signal("pedido_nova_partida"):
		hud.pedido_nova_partida.connect(_nova_partida)
	# Menu inicial: nova partida, continuar, carregar, tela cheia e sair.
	if hud.has_signal("pedido_menu_nova"):
		hud.pedido_menu_nova.connect(_menu_nova)
	if hud.has_signal("pedido_menu_continuar"):
		hud.pedido_menu_continuar.connect(_menu_continuar)
	if hud.has_signal("pedido_menu_carregar"):
		hud.pedido_menu_carregar.connect(_menu_carregar)
	if hud.has_signal("pedido_menu_tela"):
		hud.pedido_menu_tela.connect(_menu_tela_cheia)
	if hud.has_signal("pedido_menu_sair"):
		hud.pedido_menu_sair.connect(_menu_sair)
	if hud.has_signal("pedido_cancelar"):
		hud.pedido_cancelar.connect(_cancelar)
	if hud.has_signal("pedido_pesquisar"):
		hud.pedido_pesquisar.connect(_pedir_pesquisa)
	if hud.has_signal("pedido_pesquisa_automatica"):
		hud.pedido_pesquisa_automatica.connect(_voltar_pesquisa_automatica)
	if hud.has_signal("pedido_comprar_tile"):
		hud.pedido_comprar_tile.connect(_comprar_casa)
	if hud.has_signal("pedido_diplomacia"):
		hud.pedido_diplomacia.connect(_pedir_diplomacia)
	_update_hud()
	for e in jogo.eventos:
		hud.avisar(String(e.texto))
	eventos_vistos = jogo.eventos.size()


# ------------------------------------------------------------------ menu inicial

func _tem_jogo_salvo() -> bool:
	return FileAccess.file_exists(CAMINHO_SALVO)


func _abrir_menu() -> void:
	if hud == null:
		return
	hud.esconder_cidade()
	hud.esconder_casa()
	hud.esconder_tecnologia()
	hud.esconder_diplomacia()
	hud.esconder_progresso()
	hud.mostrar_menu(_tem_jogo_salvo())


func _menu_continuar() -> void:
	# Continuar não recria nada: a partida já está montada atrás do menu. O tutorial
	# retoma do passo em que estava, sem reiniciar a contagem.
	if hud != null:
		hud.esconder_menu()
	_atualizar_tutorial()


func _menu_nova() -> void:
	if hud != null:
		hud.esconder_menu()
	tutorial = TutorialScript.inicial()
	_reiniciar_partida()
	_atualizar_tutorial()


func _menu_carregar() -> void:
	if hud != null:
		hud.esconder_menu()
	_carregar_partida()
	tutorial = TutorialScript.inicial()
	_atualizar_tutorial()


func _menu_tela_cheia() -> void:
	# Opção de tela do menu: alterna janela e tela cheia sem sair da partida.
	var cheia := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(
		DisplayServer.WINDOW_MODE_WINDOWED if cheia else DisplayServer.WINDOW_MODE_FULLSCREEN)
	if hud != null:
		hud.avisar("Tela cheia" if not cheia else "Janela", COR_ESPERA)


func _menu_sair() -> void:
	# Fecha pelo caminho normal do jogo: quem chamar quit espera o quadro terminar.
	get_tree().quit()


func _update_hud() -> void:
	if hud == null:
		return
	var sel := {}
	if selecionada >= 0:
		sel = jogo.unidade_por_id(selecionada)
	hud.atualizar(jogo, sel)
	_atualizar_tutorial()
	if sel.is_empty():
		hud.esconder_unidade()
	else:
		hud.mostrar_unidade(_cartao_da_unidade(sel))
	_atualizar_painel_cidade()
	_atualizar_painel_casa()
	_atualizar_tela_tecnologia()
	_atualizar_tela_diplomacia()
	_atualizar_fronteira()
	_previa_chave = ""


# ------------------------------------------------------------------ tutorial e vitória

# O tutorial não pede evento à mão em cada caminho do jogo morto: ele lê o estado que a
# partida já mostra (unidade selecionada, cidade fundada, painel aberto, fila escolhida,
# turno virando) e conta o passo quando a ação do passo aconteceu de verdade.
func _evento_do_tutorial() -> String:
	if tutorial.is_empty():
		return ""
	var chave: String = TutorialScript.chave_atual(tutorial)
	if chave == "":
		return ""
	match chave:
		TutorialScript.SELECIONAR_COLONO:
			if selecionada >= 0:
				return chave
		TutorialScript.FUNDAR:
			if _contar_dono(jogo.cidades, DONO_HUMANO) > 0:
				return chave
		TutorialScript.ABRIR_CIDADE:
			if hud != null and hud.cidade_em_exibicao() >= 0:
				return chave
		TutorialScript.ESCOLHER_PRODUCAO:
			for c in jogo.cidades:
				if int(c.get("dono", -1)) == DONO_HUMANO and String(c.get("fila", "")) != "":
					return chave
		TutorialScript.VIRAR_TURNO:
			if int(jogo.turno) > 1:
				return chave
	return ""


func _contar_dono(lista: Array, dono: int) -> int:
	var total := 0
	for bruta in lista:
		if not (bruta is Dictionary):
			continue
		if int(bruta.get("dono", -1)) == dono:
			total += 1
	return total


func _atualizar_tutorial() -> void:
	if hud == null:
		return
	if tutorial.is_empty():
		tutorial = TutorialScript.inicial()
	var evento := _evento_do_tutorial()
	if evento != "":
		tutorial = TutorialScript.avancar(tutorial, evento)
	if TutorialScript.concluido(tutorial):
		# Tutorial cumprido: o mesmo cartão passa a mostrar o caminho da vitória.
		hud.mostrar_meta(jogo.resumo_de_vitoria())
	else:
		hud.mostrar_tutorial({
			"titulo": TutorialScript.titulo(tutorial),
			"texto": TutorialScript.texto(tutorial),
			"progresso": TutorialScript.progresso(tutorial),
		})


func _cartao_da_unidade(u: Dictionary) -> Dictionary:
	# O HUD só desenha: todos os números vêm da simulação.
	return {
		"id": int(u.id),
		"nome": "%s %d" % [String(u.tipo).capitalize(), int(u.id)],
		"vida": int(u.vida),
		"forca": int(u.forca),
		"movimentos": int(u.movimentos),
		"movimentos_max": int(u.movimentos_max),
		"casa": u.tile,
	}


func _publicar_avisos() -> void:
	if hud == null:
		return
	while eventos_vistos < jogo.eventos.size():
		var e: Dictionary = jogo.eventos[eventos_vistos]
		hud.avisar(String(e.texto))
		eventos_vistos += 1


# ------------------------------------------------------------------ painel da cidade

func _cidade_em_foco() -> int:
	# Manda a cidade do tile da unidade selecionada; sem ela, vale a cidade sob o cursor.
	if selecionada >= 0:
		var u: Dictionary = jogo.unidade_por_id(selecionada)
		if not u.is_empty():
			var na_unidade: Dictionary = jogo.cidade_no_tile(u.tile)
			if not na_unidade.is_empty():
				return int(na_unidade.id)
	if grid != null and grid.has_tile(hovered):
		var no_cursor: Dictionary = jogo.cidade_no_tile(hovered)
		if not no_cursor.is_empty():
			return int(no_cursor.id)
	return -1


func _alternar_cidade() -> void:
	if hud == null:
		return
	var aberto: int = hud.cidade_em_exibicao()
	var id := _cidade_em_foco()
	if aberto >= 0:
		# C com outra cidade em foco troca o painel em vez de fechar; com a mesma
		# cidade em foco, fecha como antes.
		if id >= 0 and id != aberto:
			var trocado: Dictionary = jogo.cidade_detalhe(id)
			if not trocado.is_empty():
				hud.mostrar_cidade(trocado)
				return
		hud.esconder_cidade()
		return
	if id < 0:
		# C sem cidade em foco respondia calado, e a dica da barra diz que C abre a cidade.
		hud.avisar("Nenhuma cidade em foco: clique na cidade para abrir o painel.", Color(0.85, 0.70, 0.40))
		return
	var detalhe: Dictionary = jogo.cidade_detalhe(id)
	if detalhe.is_empty():
		# Cidade em foco que não entrega detalhe deixava o C calado: o painel não abre
		# e o jogador não sabe se a tecla falhou ou se a cidade sumiu.
		hud.avisar("A cidade não abriu o painel: clique nela de novo.", Color(0.85, 0.45, 0.42))
		return
	hud.mostrar_cidade(detalhe)


func _atualizar_painel_cidade() -> void:
	# Repinta só quando o painel está aberto, para não consultar a simulação à toa.
	if hud == null:
		return
	var id: int = hud.cidade_em_exibicao()
	if id < 0:
		return
	var detalhe: Dictionary = jogo.cidade_detalhe(id)
	if detalhe.is_empty():
		hud.esconder_cidade()
		return
	hud.mostrar_cidade(detalhe)


# ------------------------------------------------------------------ painel da casa

func _alternar_casa() -> void:
	# I abre e fecha o painel da casa sob o ponteiro, no mesmo padrão dos outros painéis.
	if hud == null:
		return
	if not grid.has_tile(hovered):
		if hud.casa_em_exibicao().x >= 0:
			hud.esconder_casa()
		else:
			hud.avisar("O painel da casa abre com o ponteiro sobre uma casa do mapa.",
				Color(0.85, 0.70, 0.40))
		return
	if hud.casa_em_exibicao() == hovered:
		hud.esconder_casa()
		return
	if not _casa_mostravel(hovered):
		# Casa que o jogador nunca viu não entrega terreno, rendimento nem dono: o painel
		# existe para ler o que já se descobriu, não para espiar o mapa coberto.
		hud.esconder_casa()
		hud.avisar("Essa casa ainda não foi explorada.", Color(0.85, 0.70, 0.40))
		return
	hud.mostrar_casa(jogo.dados_da_casa(hovered, DONO_HUMANO))


func _comprar_casa(cidade_id: int, alvo: Vector2i) -> void:
	# O botão do painel manda o comando pela simulação, como todo o resto da interface.
	var r: Dictionary = jogo.executar({"tipo": "comprar_tile", "cidade": cidade_id,
		"alvo": alvo, "jogador": DONO_HUMANO})
	if not bool(r.get("ok", false)):
		hud.avisar("Compra recusada: " + String(r.get("motivo", "")), Color(0.85, 0.45, 0.42))
		hud.mostrar_casa(jogo.dados_da_casa(alvo, DONO_HUMANO))
		return
	_publicar_avisos()
	_update_hud()
	hud.mostrar_casa(jogo.dados_da_casa(alvo, DONO_HUMANO))


func _atualizar_painel_casa() -> void:
	# Repinta só com o painel aberto, e fecha se a casa saiu do mapa.
	if hud == null:
		return
	var casa: Vector2i = hud.casa_em_exibicao()
	if casa.x < 0:
		return
	hud.mostrar_casa(jogo.dados_da_casa(casa, DONO_HUMANO))


# ------------------------------------------------------------------ tela de tecnologia

func _alternar_tecnologia() -> void:
	# T é a única porta da tela: abre e fecha, e nunca deixa duas sobreposições
	# abertas, porque o HUD fecha a cidade ao abrir a tecnologia.
	if hud == null:
		return
	if hud.tecnologia_em_exibicao():
		_fechar_tecnologia()
		return
	_tec_confirmacao = ""
	hud.mostrar_tecnologia(_dados_da_tecnologia())


func _fechar_tecnologia() -> void:
	# Fechar apaga a confirmação pendente: o próximo clique começa a conversa do zero.
	_tec_confirmacao = ""
	if hud != null:
		hud.esconder_tecnologia()


func _atualizar_tela_tecnologia() -> void:
	# Repinta só com a tela aberta: fechada, nem consulta a simulação à toa.
	if hud == null:
		return
	if not hud.tecnologia_em_exibicao():
		_tec_confirmacao = ""
		return
	hud.mostrar_tecnologia(_dados_da_tecnologia())


func _dados_da_tecnologia() -> Dictionary:
	# Monta o que a tela desenha: eras na ordem do arquivo, um nó por tecnologia com o
	# estado e o motivo, e o cabeçalho com a pesquisa em andamento e os turnos que faltam.
	var estado: Dictionary = jogo.estado_pesquisa(DONO_HUMANO)
	var atual := String(estado.get("atual", ""))
	var acumulado := int(estado.get("acumulado", 0))
	var bruto_concluidas = estado.get("concluidas", [])
	var concluidas: Array = bruto_concluidas if bruto_concluidas is Array else []
	var tecno: Dictionary = jogo.tecnologias
	var eras: Array = TecnologiasScript.eras(tecno)
	var arvore: Dictionary = TecnologiasScript.arvore(tecno)
	var indice_alcance: int = eras.find(_era_de_alcance(eras, arvore, tecno, atual))

	var custo := 0
	var turnos := 0
	if atual != "":
		custo = jogo.custo_pesquisa(atual)
		var ciencia := int(jogo.rendimento(DONO_HUMANO).get("ciencia", 0))
		# Mesma conta da prévia de produção na simulação: falta dividida pelo
		# rendimento do turno, arredondada para cima e com piso de um turno.
		turnos = int(ceil(float(maxi(custo - acumulado, 0)) / float(maxi(ciencia, 1))))

	var lista: Array = []
	for posicao in range(eras.size()):
		var era := String(eras[posicao])
		var bruto_ids = arvore.get(era, [])
		var ids: Array = bruto_ids if bruto_ids is Array else []
		var nos: Array = []
		for bruto_id in ids:
			nos.append(_no_da_arvore(String(bruto_id), tecno, concluidas, atual,
				posicao <= indice_alcance))
		lista.append({"nome": era, "tecnologias": nos})

	return {
		"atual": {
			"id": atual,
			"nome": _nome_da_tecnologia(atual),
			"acumulado": acumulado,
			"custo": custo,
			"turnos": turnos,
		},
		"eras": lista,
	}


func _nome_de_conteudo(id: String) -> String:
	# O nome bonito mora no arquivo de dados, com acento e preposição: "Estação
	# Ferroviária", "Escola de Escribas". O id é só o plano B, para id que ainda não
	# tem entrada em data/sim/.
	var bruto_ed: Variant = jogo.catalogo_edificios.get(id, {})
	if bruto_ed is Dictionary:
		var edif: Dictionary = bruto_ed
		if edif.has("nome"):
			return String(edif["nome"])
	var bruto_un: Variant = jogo.catalogo_unidades.get(id, {})
	if bruto_un is Dictionary:
		var unid: Dictionary = bruto_un
		if unid.has("nome"):
			return String(unid["nome"])
	var limpo := id.replace("_", " ")
	return limpo.substr(0, 1).to_upper() + limpo.substr(1)


func _lista_em_portugues(itens: Array) -> String:
	# Ids do arquivo de dados viram texto de tela, com o nome do arquivo quando existe,
	# porque o jogador lê "Celeiro, Colono" e não "celeiro, colono".
	var partes: Array = []
	for bruto in itens:
		var id := String(bruto).strip_edges()
		if id == "":
			continue
		partes.append(_nome_de_conteudo(id))
	return ", ".join(partes)


func _era_de_alcance(eras: Array, arvore: Dictionary, tecno: Dictionary, atual: String) -> String:
	# A era do alcance é a da pesquisa em andamento, e as colunas seguintes ficam
	# apagadas. Sem pesquisa, vale a primeira era que ainda tem tecnologia disponível,
	# para o jogador nunca abrir a tela sem nenhum nó aceso.
	if atual != "":
		var bruto_no = tecno.get(atual, {})
		if bruto_no is Dictionary:
			var era_do_no := String(bruto_no.get("era", ""))
			if era_do_no != "":
				return era_do_no
	var disponiveis: Array = jogo.disponiveis(DONO_HUMANO)
	for bruta_era in eras:
		var era := String(bruta_era)
		var bruto_ids = arvore.get(era, [])
		var ids: Array = bruto_ids if bruto_ids is Array else []
		for bruto_id in ids:
			if disponiveis.has(String(bruto_id)):
				return era
	if eras.is_empty():
		return ""
	return String(eras[eras.size() - 1])


func _no_da_arvore(tec_id: String, tecno: Dictionary, concluidas: Array, atual: String,
		dentro_do_alcance: bool) -> Dictionary:
	# Um estado por nó, na ordem de leitura: concluída, em pesquisa, disponível,
	# bloqueada (com o que falta) e fora do alcance da era.
	var bruto_no = tecno.get(tec_id, {})
	var no: Dictionary = bruto_no if bruto_no is Dictionary else {}
	var estado := "disponivel"
	var detalhe := "Clique para pesquisar"
	if concluidas.has(tec_id):
		estado = "concluida"
		detalhe = "Concluída"
	elif tec_id == atual:
		estado = "em_pesquisa"
		detalhe = "Em pesquisa"
	elif TecnologiasScript.disponivel(tecno, tec_id, concluidas):
		if tec_id == _tec_confirmacao:
			estado = "confirmar"
			detalhe = "Clique de novo para confirmar"
	else:
		var faltando: Array = TecnologiasScript.requisitos_faltando(tecno, tec_id, concluidas)
		var nomes := _nomes_das_tecnologias(faltando)
		if dentro_do_alcance and nomes != "":
			estado = "bloqueada"
			detalhe = "Falta " + nomes
		else:
			estado = "fora_de_alcance"
			detalhe = "Fora do alcance desta era"
	var libera := ""
	var bruto_libera: Array = TecnologiasScript.destrava(tecno, tec_id)
	if not bruto_libera.is_empty():
		libera = "Libera: " + _lista_em_portugues(bruto_libera)
	return {
		"id": tec_id,
		"nome": String(no.get("nome", tec_id)),
		"custo": int(no.get("custo", 0)),
		"estado": estado,
		"detalhe": detalhe,
		"libera": libera,
	}


func _nome_da_tecnologia(tec_id: String) -> String:
	if tec_id == "":
		return ""
	var bruto_no = jogo.tecnologias.get(tec_id, {})
	var no: Dictionary = bruto_no if bruto_no is Dictionary else {}
	return String(no.get("nome", tec_id))


func _nomes_das_tecnologias(ids: Array) -> String:
	var partes := PackedStringArray()
	for bruto_id in ids:
		var nome := _nome_da_tecnologia(String(bruto_id))
		if nome != "":
			partes.append(nome)
	return ", ".join(partes)


func _pedir_pesquisa(tec_id: String) -> void:
	# O clique é só um pedido: quem decide se a troca vale é a simulação. A cena
	# pergunta antes de zerar um acumulado que já rendeu.
	if hud == null:
		return
	if busy:
		# Clique no meio da animação não pode voltar calado.
		hud.avisar("O turno está em andamento: aguarde a animação terminar.", COR_ESPERA)
		return
	if partida_encerrada:
		hud.avisar("A partida acabou: a pesquisa não muda mais.", COR_RECUSA)
		return
	if tec_id == "" or not jogo.tecnologias.has(tec_id):
		hud.avisar("Essa tecnologia não existe na árvore do jogo.", COR_RECUSA)
		return
	var estado: Dictionary = jogo.estado_pesquisa(DONO_HUMANO)
	var atual := String(estado.get("atual", ""))
	var acumulado := int(estado.get("acumulado", 0))
	var bruto_concluidas = estado.get("concluidas", [])
	var concluidas: Array = bruto_concluidas if bruto_concluidas is Array else []
	var nome := _nome_da_tecnologia(tec_id)
	if concluidas.has(tec_id):
		_tec_confirmacao = ""
		_atualizar_tela_tecnologia()
		hud.avisar("%s já foi concluída." % nome, COR_ESPERA)
		return
	if tec_id == atual:
		_tec_confirmacao = ""
		_atualizar_tela_tecnologia()
		hud.avisar("%s já está em pesquisa." % nome, COR_ESPERA)
		return
	var faltando: Array = TecnologiasScript.requisitos_faltando(jogo.tecnologias, tec_id, concluidas)
	if not faltando.is_empty():
		_tec_confirmacao = ""
		_atualizar_tela_tecnologia()
		hud.avisar("Falta concluir %s para pesquisar %s." % [
			_nomes_das_tecnologias(faltando), nome], COR_RECUSA)
		return
	if acumulado > 0 and _tec_confirmacao != tec_id:
		# Primeiro clique com acumulado só pergunta; o segundo no mesmo nó troca.
		_tec_confirmacao = tec_id
		_atualizar_tela_tecnologia()
		hud.avisar("Trocar para %s zera os %d acumulados: clique de novo para confirmar." % [
			nome, acumulado], COR_ESPERA)
		return
	_tec_confirmacao = ""
	var resposta: Dictionary = jogo.executar({
		"tipo": "pesquisar", "tecnologia": tec_id, "jogador": DONO_HUMANO})
	if not bool(resposta.get("ok", false)):
		var motivo := String(resposta.get("motivo", ""))
		if motivo == "":
			motivo = "a simulação não permitiu"
		_atualizar_tela_tecnologia()
		hud.avisar("Pesquisa recusada: " + motivo, COR_RECUSA)
		return
	_sincronizar_pecas()
	hud.avisar("Pesquisa agora é %s." % nome)


func _voltar_pesquisa_automatica() -> void:
	# Voltar ao automático é devolver a escolha para a simulação: o estado de pesquisa
	# fica sem tecnologia e o próximo turno escolhe a mais barata disponível.
	if hud == null:
		return
	if busy:
		hud.avisar("O turno está em andamento: aguarde a animação terminar.", COR_ESPERA)
		return
	if partida_encerrada:
		hud.avisar("A partida acabou: a pesquisa não muda mais.", COR_RECUSA)
		return
	_tec_confirmacao = ""
	var estado: Dictionary = jogo.estado_pesquisa(DONO_HUMANO)
	if String(estado.get("atual", "")) == "":
		_atualizar_tela_tecnologia()
		hud.avisar("A pesquisa já está automática: a simulação escolhe a próxima.", COR_ESPERA)
		return
	estado.atual = ""
	estado.acumulado = 0
	_atualizar_tela_tecnologia()
	hud.avisar("Pesquisa automática: a simulação volta a escolher a próxima tecnologia.")


# ------------------------------------------------------------------ tela de diplomacia

func _alternar_diplomacia() -> void:
	# D é a única porta da tela. Com a partida encerrada ela ainda abre, porque ler a
	# relação final faz sentido, mas cada ação avisa que o jogo acabou.
	if hud == null:
		return
	if hud.diplomacia_em_exibicao():
		_fechar_diplomacia()
		return
	hud.mostrar_diplomacia(_dados_da_diplomacia())


func _fechar_diplomacia() -> void:
	if hud != null:
		hud.esconder_diplomacia()


func _atualizar_tela_diplomacia() -> void:
	# Repinta só com a tela aberta: fechada, nem consulta a simulação à toa.
	if hud == null:
		return
	if not hud.diplomacia_em_exibicao():
		return
	hud.mostrar_diplomacia(_dados_da_diplomacia())


func _dados_da_diplomacia() -> Dictionary:
	# A simulação já entrega a tela pronta: nome, título, opinião com faixa, motivos
	# com turno e frase, promessa, tratado e a permissão de cada uma das seis ações.
	var visao: Dictionary = jogo.visao_diplomacia()
	if not bool(visao.get("ok", false)):
		return {
			"nome": "Rival", "titulo": "", "opiniao": 50, "faixa": "neutro",
			"motivos": [], "promessa": {}, "promessa_proposta": "", "segredo": "",
			"segredo_revelado": false, "tratado_ativo": false, "tratado_desde": 0,
			"trava_ate": 0, "guerra": false, "turno": int(jogo.turno), "acoes": {},
		}
	return visao


func _pedir_diplomacia(acao: String) -> void:
	if hud == null:
		return
	if acao == "":
		# O botão Fechar da tela entra por aqui, com ação vazia.
		_fechar_diplomacia()
		return
	if busy:
		hud.avisar("O turno está em andamento: aguarde a animação terminar.", COR_ESPERA)
		return
	if partida_encerrada:
		hud.avisar("A partida acabou: a diplomacia não muda mais nada.", COR_RECUSA)
		return
	var res: Dictionary = jogo.executar_diplomacia(acao)
	if not bool(res.get("ok", false)):
		var motivo := String(res.get("motivo", ""))
		if motivo == "":
			motivo = "a simulação não disse o motivo"
		hud.avisar("Diplomacia recusada: " + motivo, COR_RECUSA)
		_atualizar_tela_diplomacia()
		return
	# Ouro, tratado, guerra e a memória mudam o cabeçalho e a própria tela: repinta os dois.
	_publicar_avisos()
	_update_hud()


func _produzir(cidade_id: int, item: String) -> void:
	var res: Dictionary = jogo.executar({"tipo": "produzir", "cidade": cidade_id, "item": item})
	if not bool(res.get("ok", false)):
		var motivo := String(res.get("motivo", ""))
		if motivo == "":
			motivo = "a simulação não disse o motivo"
		hud.avisar("Produção recusada: " + motivo, Color(0.85, 0.45, 0.42))
	_publicar_avisos()
	_update_hud()


func _cancelar(cidade_id: int) -> void:
	# Desistir da fila pelo botão do painel. O aviso de perda do acumulado está no
	# rodapé do painel antes do clique.
	var res: Dictionary = jogo.executar({"tipo": "cancelar", "cidade": cidade_id})
	if not bool(res.get("ok", false)):
		var motivo := String(res.get("motivo", ""))
		if motivo == "":
			motivo = "a simulação não disse o motivo"
		hud.avisar("Cancelamento recusado: " + motivo, Color(0.85, 0.45, 0.42))
	else:
		hud.avisar("Produção cancelada, o acumulado foi perdido.", Color(0.85, 0.70, 0.40))
	_publicar_avisos()
	_update_hud()


# ------------------------------------------------------------------ entrada

func _process(delta: float) -> void:
	_update_hover()
	_atualizar_previa()
	_ajustar_barras()
	_handle_camera(delta)


func _handle_camera(delta: float) -> void:
	if rig == null:
		return
	var speed: float = 0.018 * rig.distance * delta * 60.0
	var move := Vector3.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		move.z -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		move.z += 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		move.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		move.x += 1.0
	if move != Vector3.ZERO:
		rig.target += move.normalized() * speed * 60.0 * delta
		rig.clamp_target()


func _update_hover() -> void:
	if hover_travado:
		# Prova do painel da casa: a casa vem da prova, não do mouse.
		return
	if combate_na_captura:
		# Na captura do combate o alvo é escolhido a dedo, o mouse não manda.
		return
	var mouse := get_viewport().get_mouse_position()
	var ray: Array = rig.ray_from_screen(mouse)
	# A casa vem do próprio relevo, e não do plano do chão: com degraus de até 1,90 a mira no chão
	# acertava a casa de trás.
	var tile: Vector2i = grid.tile_at_ray(ray[0], ray[1])
	if not grid.has_tile(tile):
		hovered = Vector2i(-999, -999)
		hover_marker.visible = false
		return
	hovered = tile
	var world: Vector3 = grid.tile_to_world(tile.x, tile.y)
	hover_marker.position = world + Vector3(0.0, grid.tile_top(tile) + 0.05, 0.0)
	hover_marker.visible = true


func _unhandled_input(event: InputEvent) -> void:
	if hud != null and hud.menu_em_exibicao():
		# Menu aberto: o mapa nao recebe nada. Enter continua, Esc fecha, F10 reabre.
		if event is InputEventKey and event.pressed and not event.echo:
			match event.keycode:
				KEY_ENTER, KEY_KP_ENTER:
					_menu_continuar()
				KEY_ESCAPE:
					_menu_continuar()
				KEY_F10:
					_menu_continuar()
		return
	if partida_encerrada:
		# Partida encerrada: o mapa para de aceitar comando e quem responde é o painel do
		# HUD. R continua valendo porque a dica do painel e a da barra prometem R recomeça;
		# as outras teclas de jogo avisam por que não respondem mais, em vez de ficarem mudas.
		if event is InputEventKey and event.pressed and not event.echo:
			match event.keycode:
				KEY_R:
					_pedir_recomeco()
				KEY_T:
					# A tela de tecnologia também é leitura: abrir e fechar continua
					# valendo, mas ela já avisa que a partida acabou em cada clique.
					_alternar_tecnologia()
				KEY_D:
					# Mesma regra: ler a relação final continua valendo, agir não.
					_alternar_diplomacia()
				KEY_ESCAPE:
					# Esc continua fechando painel, como na partida em andamento.
					if hud != null and hud.diplomacia_em_exibicao():
						_fechar_diplomacia()
					elif hud != null and hud.tecnologia_em_exibicao():
						_fechar_tecnologia()
					elif hud != null and hud.cidade_em_exibicao() >= 0:
						hud.esconder_cidade()
					elif hud != null:
						hud.esconder_casa()
				KEY_I:
					# O painel da casa é leitura: fecha, mas não abre mais compra com a
					# partida encerrada.
					if hud != null and hud.casa_em_exibicao().x >= 0:
						hud.esconder_casa()
					elif hud != null:
						hud.avisar("A partida acabou: R recomeça ou o painel abre outra partida.",
							COR_ESPERA)
				KEY_N, KEY_B, KEY_C, KEY_F5, KEY_F9:
					if hud != null:
						hud.avisar("A partida acabou: R recomeça ou o painel abre outra partida.",
							COR_ESPERA)
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom(-1.0, event.position)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom(1.0, event.position)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			_click_select()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_click_move()
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_N:
				_next_turn()
			KEY_B:
				_found_city()
			KEY_C:
				_alternar_cidade()
			KEY_T:
				_alternar_tecnologia()
			KEY_D:
				_alternar_diplomacia()
			KEY_I:
				_alternar_casa()
			KEY_R:
				_pedir_recomeco()
			KEY_F5:
				_salvar_partida()
			KEY_F9:
				_carregar_partida()
			KEY_F10:
				# F10 reabre o menu inicial a qualquer momento.
				_abrir_menu()
			KEY_F1:
				# F1 liga e desliga o cartao do tutorial e, depois dele, o da vitoria.
				if hud != null:
					var visivel: bool = hud.alternar_progresso()
					hud.avisar("Dica do tutorial visivel" if visivel else "Dica do tutorial escondida", COR_ESPERA)
			KEY_ESCAPE:
				# Esc fecha a tela de diplomacia primeiro, depois a de tecnologia, depois
				# o painel da cidade, o da casa e, por último, limpa a seleção.
				if hud != null and hud.diplomacia_em_exibicao():
					_fechar_diplomacia()
				elif hud != null and hud.tecnologia_em_exibicao():
					_fechar_tecnologia()
				elif hud != null and hud.cidade_em_exibicao() >= 0:
					hud.esconder_cidade()
				elif hud != null and hud.casa_em_exibicao().x >= 0:
					hud.esconder_casa()
				else:
					_select(-1)


func _zoom(direction: float, screen_pos: Vector2) -> void:
	var ray: Array = rig.ray_from_screen(screen_pos)
	# Mesma leitura do clique, pelo tampo: no plano do chão o zoom puxava a câmera para a casa de trás.
	var tile: Vector2i = grid.tile_at_ray(ray[0], ray[1])
	if grid.has_tile(tile):
		var world: Vector3 = grid.tile_to_world(tile.x, tile.y)
		rig.target = rig.target.lerp(world, 0.18)
		rig.clamp_target()
	rig.set_distance(rig.distance * (0.9 if direction < 0.0 else 1.1))


# ------------------------------------------------------------------ comandos

func _click_select() -> void:
	if not grid.has_tile(hovered):
		# Clique fora do mapa fecha o painel, como o clique no chão; antes ele voltava
		# calado e deixava o painel preso com a partida seguindo atrás.
		if hud != null and hud.cidade_em_exibicao() >= 0:
			# Fechar o painel já é resposta visível: avisar aqui seria dizer que o
			# clique errou quando ele acertou o alvo que o jogador queria.
			hud.esconder_cidade()
		elif hud != null:
			hud.avisar("O clique ficou fora do mapa: clique numa casa do mapa.", Color(0.85, 0.70, 0.40))
		return
	# Casa ainda coberta não responde como peça: clicar no escuro não pode abrir painel de
	# cidade do rival nem avisar que existe unidade dele ali. Para o jogador é chão vazio.
	if not _casa_mostravel(hovered):
		_select(-1)
		if hud != null and hud.cidade_em_exibicao() >= 0:
			hud.esconder_cidade()
		return
	# Sobre inimigo com prévia válida, o clique esquerdo ataca em vez de trocar a seleção.
	# Quem diz se o ataque vale é previsao_ataque, nunca esta função.
	if selecionada >= 0 and _tem_inimigo_em(hovered) and bool(_previa_de_ataque(hovered).get("ok", false)):
		_atacar_selecionada(hovered)
		return
	var u: Dictionary = jogo.unidade_no_tile(hovered)
	# Cidade na casa vem antes da unidade: com guarnição em cima, clicar na cidade
	# abriria nada se a unidade tivesse prioridade. Cidade do rival também responde,
	# com o painel só de leitura, em vez de silêncio.
	var cidade: Dictionary = jogo.cidade_no_tile(hovered)
	if not cidade.is_empty():
		# Guarnição do rival não entra na seleção: o cartão é do jogador e daria a
		# impressão de que a unidade inimiga é dele.
		var guarnicao := -1
		if not u.is_empty() and int(u.get("dono", 0)) == 0:
			guarnicao = int(u.id)
		_select(guarnicao)
		_alternar_cidade_do_tile(int(cidade.id))
		return
	if not u.is_empty():
		if int(u.get("dono", 0)) != 0:
			# Unidade do rival não entra na seleção: o cartão e a prévia de ataque são
			# do jogador e dariam a impressão de que ela é dele.
			var nome_rival := String(jogo.jogador(1).get("nome", "Rival"))
			hud.avisar("Unidade de %s. Selecione a sua para atacar." % nome_rival, Color(0.85, 0.70, 0.40))
			return
		_select(int(u.id))
		return
	_select(-1)
	if hud != null and hud.cidade_em_exibicao() >= 0:
		hud.esconder_cidade()


func _alternar_cidade_do_tile(id: int) -> void:
	# Mesma regra para o painel aberto pela cidade e pelo C: o segundo toque fecha.
	if hud == null or id < 0:
		return
	if hud.cidade_em_exibicao() == id:
		hud.esconder_cidade()
		return
	var detalhe: Dictionary = jogo.cidade_detalhe(id)
	if detalhe.is_empty():
		return
	hud.mostrar_cidade(detalhe)


func _select(id: int) -> void:
	selecionada = id
	_atualizar_marcador()
	_update_hud()


func _atualizar_marcador() -> void:
	var u: Dictionary = {} if selecionada < 0 else jogo.unidade_por_id(selecionada)
	if u.is_empty():
		select_marker.visible = false
		return
	var world: Vector3 = grid.tile_to_world(u.tile.x, u.tile.y)
	select_marker.position = world + Vector3(0.0, grid.tile_top(u.tile) + 0.06, 0.0)
	select_marker.visible = true


func _click_move() -> void:
	if busy:
		# Clique direito no meio da animação do turno voltava calado: a ordem não entra
		# e o jogador não sabe se o clique errou a casa.
		hud.avisar("O turno está em andamento: aguarde a animação terminar.", Color(0.85, 0.70, 0.40))
		return
	if partida_encerrada:
		return
	if selecionada < 0:
		# Tecla ou botão sem alvo respondia nada: o jogador apertava e a tela ficava muda.
		hud.avisar("Selecione uma unidade antes de dar ordem de movimento.", Color(0.85, 0.70, 0.40))
		return
	if not grid.has_tile(hovered):
		# Fora do mapa ou sobre o HUD não existe casa para receber a ordem.
		hud.avisar("O alvo ficou fora do mapa: clique numa casa do mapa.", Color(0.85, 0.70, 0.40))
		return
	if _tem_inimigo_em(hovered):
		# Sobre inimigo o botão direito vira ataque; sem prévia válida, avisa o motivo
		# em vez de pedir um movimento que a simulação recusaria de qualquer jeito.
		var previa: Dictionary = _previa_de_ataque(hovered)
		if bool(previa.get("ok", false)):
			_atacar_selecionada(hovered)
			return
		var motivo := String(previa.get("motivo", ""))
		if motivo == "":
			motivo = "a simulação não explicou"
		hud.avisar("Ataque indisponível: " + motivo, Color(0.85, 0.45, 0.42))
		return
	_mover_selecionada(hovered)


func _mover_selecionada(destino: Vector2i) -> void:
	var u: Dictionary = jogo.unidade_por_id(selecionada)
	if u.is_empty():
		# Unidade que morreu ou não existe mais: antes o botão direito voltava calado e
		# parecia que o clique tinha errado a casa.
		hud.avisar("A unidade selecionada não existe mais: escolha outra unidade.", Color(0.85, 0.45, 0.42))
		return
	# Quem decide se o movimento vale é a simulação: ela conhece casa ocupada, unidade
	# sem movimentos e destino fora do alcance, e devolve o motivo exato da recusa.
	var origem: Vector2i = u.tile
	var res: Dictionary = jogo.executar({"tipo": "mover", "unidade": selecionada, "destino": destino})
	if not bool(res.ok):
		hud.avisar("Movimento recusado: " + String(res.motivo), Color(0.85, 0.45, 0.42))
		return
	busy = true
	# O caminho agora é só desenho: a unidade já está no destino pela simulação.
	var caminho: Array = jogo.caminho(origem, destino, 99)
	if caminho.is_empty():
		caminho = [destino]
	var node = unidades_view.get(selecionada)
	if node != null:
		for passo in caminho:
			var tw := create_tween()
			tw.tween_property(node, "position", _unit_position(passo), 0.12)
			await tw.finished
	busy = false
	_atualizar_marcador()
	_update_hud()


func _found_city() -> void:
	if partida_encerrada:
		return
	if selecionada < 0:
		hud.avisar("Selecione um colono para fundar cidade.", Color(0.85, 0.70, 0.40))
		return
	var u: Dictionary = jogo.unidade_por_id(selecionada)
	if u.is_empty():
		# A unidade selecionada morreu ou saiu do mapa desde a seleção: o B voltava calado
		# e a tecla parecia quebrada em vez de apontar para um alvo que não existe mais.
		hud.avisar("A unidade selecionada não existe mais: escolha outra unidade.", Color(0.85, 0.45, 0.42))
		return
	var res: Dictionary = jogo.executar({"tipo": "fundar", "unidade": selecionada})
	if not bool(res.ok):
		hud.avisar("Não foi possível fundar: " + String(res.motivo), Color(0.85, 0.45, 0.42))
		return
	_sincronizar_pecas()
	_publicar_avisos()
	_select(-1)


func _next_turn() -> void:
	if busy:
		# N e o botão Próximo turno no meio da animação voltavam calados: o turno só pode
		# começar com a cena parada, então a tecla explica a espera em vez de sumir.
		hud.avisar("O turno está em andamento: aguarde a animação terminar.", Color(0.85, 0.70, 0.40))
		return
	if partida_encerrada:
		return
	jogo.executar({"tipo": "turno"})
	_publicar_avisos()
	# O rival move, ataca e pode matar unidade do jogador: a cena inteira volta a sincronizar,
	# inclusive posição e barra de vida de quem sobreviveu.
	_sincronizar_pecas()
	_verificar_fim()


func _nova_partida() -> void:
	# Pedido do painel de fim: zera a cena e começa outro mapa do zero.
	_reiniciar_partida()


func _regenerate() -> void:
	seed_value = int(Time.get_unix_time_from_system()) % 100000
	_reiniciar_partida()
	if hud != null:
		hud.avisar("Partida nova, semente %d." % seed_value)


func _pedir_recomeco() -> void:
	# R apaga a partida e antes não pedia nada. O primeiro toque arma, o segundo
	# dentro de quatro segundos recomeça de fato.
	var agora := Time.get_ticks_msec() / 1000.0
	if _recomeco_armado_em > 0.0 and agora - _recomeco_armado_em <= 4.0:
		_recomeco_armado_em = 0.0
		_regenerate()
		return
	_recomeco_armado_em = agora
	if hud != null:
		hud.avisar("R de novo em até 4 segundos recomeça a partida e perde o progresso.",
			Color(0.85, 0.45, 0.42))


func _reiniciar_partida() -> void:
	# Um caminho só para o R do teclado e para o botão do painel de fim.
	busy = false
	partida_encerrada = false
	_previa_chave = ""
	_recomeco_armado_em = 0.0
	_esconder_painel_fim()
	if hud != null:
		hud.esconder_cidade()
		hud.esconder_tecnologia()
		hud.esconder_diplomacia()
		hud.esconder_previsao()
		hud.esconder_unidade()
	_destruir_pecas()
	selecionada = -1
	jogo.iniciar(seed_value, 34, 24)
	grid.generate(seed_value, 34, 24)
	var bounds: Array = grid.map_bounds()
	rig.bounds_min = bounds[0]
	rig.bounds_max = bounds[1]
	_sincronizar_pecas()
	eventos_vistos = jogo.eventos.size() - 1
	_publicar_avisos()
	_centralizar_no_inicio()
	tutorial = TutorialScript.inicial()
	_atualizar_tutorial()


func _destruir_pecas() -> void:
	# Some com tudo que é desenho. Serve para reiniciar e para carregar: a partida
	# carregada pode ter outro mapa, outras peças e outro turno.
	for id in unidades_view.keys():
		unidades_view[id].queue_free()
	unidades_view.clear()
	barras_vida.clear()
	for id in cidades_view.keys():
		cidades_view[id].queue_free()
	cidades_view.clear()
	select_marker.visible = false
	_marcar_alvo(Vector2i(-999, -999))


# ------------------------------------------------------------------ salvar e carregar

func _salvar_partida() -> void:
	var envelope: Dictionary = SalvarScript.montar(jogo.retrato_para_arquivo())
	var res: Dictionary = SalvarScript.gravar(CAMINHO_SALVO, envelope)
	if bool(res.get("ok", false)):
		hud.avisar("Partida salva no turno %d. F9 carrega." % jogo.turno)
		return
	hud.avisar("Não deu para salvar: " + String(res.get("motivo", "")), Color(0.85, 0.45, 0.42))


func _carregar_partida() -> void:
	var res: Dictionary = SalvarScript.ler(CAMINHO_SALVO)
	if not bool(res.get("ok", false)):
		hud.avisar("Não deu para carregar: " + String(res.get("motivo", "")), Color(0.85, 0.45, 0.42))
		return
	var estado: Dictionary = res.get("estado", {})
	if not jogo.carregar_retrato(estado):
		hud.avisar("O arquivo abriu, mas a partida não voltou.", Color(0.85, 0.45, 0.42))
		return
	busy = false
	partida_encerrada = false
	_previa_chave = ""
	_esconder_painel_fim()
	if hud != null:
		hud.esconder_cidade()
		hud.esconder_tecnologia()
		hud.esconder_diplomacia()
		hud.esconder_previsao()
		hud.esconder_unidade()
	selecionada = -1
	_destruir_pecas()
	# O mapa da cena vem da semente salva, igual ao mapa da simulação.
	var semente_salva: int = jogo.semente
	var largura_salva: int = jogo.mapa.largura
	var altura_salva: int = jogo.mapa.altura
	seed_value = semente_salva
	grid.generate(semente_salva, largura_salva, altura_salva)
	var bounds: Array = grid.map_bounds()
	rig.bounds_min = bounds[0]
	rig.bounds_max = bounds[1]
	_sincronizar_pecas()
	eventos_vistos = jogo.eventos.size()
	_centralizar_no_inicio()
	hud.avisar("Partida carregada: turno %d." % jogo.turno)
	_verificar_fim()


# ------------------------------------------------------------------ testes

func _perparar_cidade_para_captura() -> void:
	# Monta o estado da ficha T04 para a captura: funda a primeira cidade, põe a fila
	# andando e abre o painel. Sem cidade não há o que capturar.
	for u in jogo.unidades:
		if int(u.dono) == 0 and String(u.tipo) == "colono":
			jogo.executar({"tipo": "fundar", "unidade": int(u.id)})
			break
	var id := -1
	for c in jogo.cidades:
		if int(c.dono) == 0:
			id = int(c.id)
			break
	if id < 0:
		return
	jogo.executar({"tipo": "produzir", "cidade": id, "item": "monumento"})
	for i in 2:
		jogo.avancar_turno()
	_sincronizar_pecas()
	var detalhe: Dictionary = jogo.cidade_detalhe(id)
	if detalhe.is_empty():
		return
	selecionada = -1
	hovered = detalhe.tile
	hud.mostrar_cidade(detalhe)


func _perparar_vila_para_captura() -> void:
	# Captura da arte: funda a cidade, cresce a população e dá três edifícios, sem abrir painel
	# nenhum, para a vila ocupar o quadro. Só a vista é montada aqui; a simulação é a de sempre.
	for u in jogo.unidades:
		if int(u.dono) == 0 and String(u.tipo) == "colono":
			jogo.executar({"tipo": "fundar", "unidade": int(u.id)})
			break
	var vila: Dictionary = {}
	for cand in jogo.cidades:
		if int(cand.dono) == 0:
			vila = cand
			break
	if vila.is_empty():
		return
	vila["populacao"] = 3
	vila["edificios"] = ["monumento", "biblioteca", "mercado"]
	_sincronizar_pecas()
	_center_on(vila["tile"])
	rig.set_distance(7.5)


func _perparar_nevoa_para_captura() -> void:
	# A captura da névoa quer os três estados na mesma imagem: o núcleo em visão, o anel já
	# explorado e a borda desconhecida. Funda a cidade e anda com o guerreiro para o anel
	# existir, depois fecha o zoom no limite entre o explorado e o desconhecido.
	for u in jogo.unidades:
		if int(u.dono) == 0 and String(u.tipo) == "colono":
			jogo.executar({"tipo": "fundar", "unidade": int(u.id)})
			break
	var centro := Vector2i(-1, -1)
	for c in jogo.cidades:
		if int(c.dono) == 0:
			centro = c.tile
			break
	if centro.x < 0:
		return
	for volta in 4:
		# Três passos por turno, que é o movimento do guerreiro: uma trilha de doze casas deixa
		# um anel explorado de verdade, e não só a beirada de um passo.
		for passo in 3:
			if not _andar_para_longe_do_centro(centro):
				break
		jogo.avancar_turno()
	_sincronizar_pecas()
	# Enquadramento no limite: a casa explorada mais longe da cidade que tenha vizinha
	# desconhecida, com o zoom fechado o bastante para os três estados caberem no quadro.
	var borda := centro
	var mais_longe := -1
	for casa_bruta in jogo.tiles_explorados(DONO_HUMANO):
		var casa: Vector2i = casa_bruta
		var tem_desconhecida := false
		for vizinha_bruta in jogo.mapa.vizinhos(casa):
			var vizinha: Vector2i = vizinha_bruta
			if jogo.mapa.existe(vizinha) and not jogo.explorado_por(DONO_HUMANO, vizinha):
				tem_desconhecida = true
				break
		if not tem_desconhecida:
			continue
		var d: int = jogo._distancia_hex(casa, centro)
		if d > mais_longe:
			mais_longe = d
			borda = casa
	# Meio caminho entre a cidade e a borda da névoa: o quadro pega o núcleo visível,
	# o anel explorado e o começo do desconhecido, que é o que a captura precisa mostrar.
	_center_on(Vector2i((centro.x + borda.x) / 2, (centro.y + borda.y) / 2))
	rig.set_distance(15.0)
	# A captura também é registro: sem os números, a imagem não prova qual estado é qual.
	var tinta: Dictionary = nevoa.contar_por_tinta()
	print("nevoa na captura: visiveis=%d exploradas=%d desconhecidas=%d" % [
		int(tinta.get("visivel", 0)), int(tinta.get("explorada", 0)),
		int(tinta.get("desconhecida", 0))])


# Anda uma casa com a primeira unidade do jogador que não seja colono, sempre para longe do
# centro. Devolve true quando andou. Só serve para montar o quadro da captura.
func _andar_para_longe_do_centro(centro: Vector2i) -> bool:
	for u in jogo.unidades:
		if int(u.dono) != DONO_HUMANO or String(u.tipo) == "colono":
			continue
		var escolhida := Vector2i(-1, -1)
		var longe := -1
		for vizinha_bruta in jogo.mapa.vizinhos(u.tile):
			var vizinha: Vector2i = vizinha_bruta
			if not jogo.mapa.passavel(vizinha):
				continue
			if not jogo.unidade_no_tile(vizinha).is_empty() or not jogo.cidade_no_tile(vizinha).is_empty():
				continue
			if jogo.mapa.custo_movimento(vizinha) > int(u.movimentos):
				continue
			var d: int = jogo._distancia_hex(vizinha, centro)
			if d > longe:
				longe = d
				escolhida = vizinha
		if escolhida.x < 0:
			continue
		var r: Dictionary = jogo.executar({"tipo": "mover", "unidade": int(u.id), "destino": escolhida})
		if bool(r.get("ok", false)):
			return true
	return false


func _perparar_casa_para_captura() -> void:
	# Monta o estado da ficha do painel da casa: cidade fundada, ouro para a compra e o
	# ponteiro sobre uma casa livre encostada nela.
	for u in jogo.unidades:
		if int(u.dono) == 0 and String(u.tipo) == "colono":
			jogo.executar({"tipo": "fundar", "unidade": int(u.id)})
			break
	var id := -1
	for c in jogo.cidades:
		if int(c.dono) == 0:
			id = int(c.id)
			break
	if id < 0:
		return
	jogo.jogador(0).ouro = 400
	var alvo := Vector2i(-999, -999)
	for casa_bruta in jogo.tiles_da_cidade(id):
		var casa: Vector2i = casa_bruta
		for vizinha_bruta in jogo.mapa.vizinhos(casa):
			var vizinha: Vector2i = vizinha_bruta
			if jogo.cidade_do_tile(vizinha) >= 0:
				continue
			var dados: Dictionary = jogo.dados_da_casa(vizinha, DONO_HUMANO)
			if bool(dados.get("pode_comprar", false)):
				alvo = vizinha
				break
		if alvo.x >= 0:
			break
	_sincronizar_pecas()
	if alvo.x < 0:
		return
	_center_on(alvo)
	hovered = alvo
	_atualizar_fronteira(true)
	hud.mostrar_casa(jogo.dados_da_casa(alvo, DONO_HUMANO))


func _perparar_combate_para_captura() -> void:
	# Monta uma cena de combate só para o quadro: inimigo ferido ao lado do guerreiro do jogador.
	var guerreiro := -1
	for u in jogo.unidades:
		if int(u.dono) == 0 and String(u.tipo) == "guerreiro":
			guerreiro = int(u.id)
			break
	if guerreiro < 0:
		return
	var mim: Dictionary = jogo.unidade_por_id(guerreiro)
	if mim.is_empty():
		return
	var casa := Vector2i(-999, -999)
	for n in jogo.mapa.vizinhos(mim.tile):
		var p: Vector2i = n
		if not jogo.mapa.passavel(p):
			continue
		if not jogo.unidade_no_tile(p).is_empty() or not jogo.cidade_no_tile(p).is_empty():
			continue
		casa = p
		break
	if casa == Vector2i(-999, -999):
		return
	var rival: int = jogo._criar_unidade(1, "guerreiro", casa, 0)
	var alvo: Dictionary = jogo.unidade_por_id(rival)
	if alvo.is_empty():
		return
	alvo.vida = 55
	mim.movimentos = 2
	_sincronizar_pecas()
	_center_on(mim.tile)
	_select(guerreiro)
	hovered = casa
	_atualizar_previa()


func _frame_for_shot() -> void:
	# A captura nao quer dica de ponteiro pendurada no meio da imagem: o texto do Libera ja
	# aparece na linha do proprio no, entao o HUD desliga a dica enquanto fotografia.
	hud.captura = true
	if cidade_na_captura:
		_perparar_cidade_para_captura()
	if vila_na_captura:
		_perparar_vila_para_captura()
	if nevoa_na_captura:
		_perparar_nevoa_para_captura()
	if tecnologia_na_captura:
		# Mesma porta do jogador (T) e o mesmo estado que a tela recebe em partida.
		_tecla_do_teste(KEY_T)
	if diplomacia_na_captura:
		# Mesma porta do jogador (D). A captura mostra o retrato de abertura: opinião
		# neutra, sem memória, com a proposta de promessa e as ações que já cabem.
		_tecla_do_teste(KEY_D)
	if combate_na_captura:
		_perparar_combate_para_captura()
	if casa_na_captura:
		_perparar_casa_para_captura()
	if menu_na_captura:
		_abrir_menu()
	if fim_na_captura:
		jogo.jogadores[0]["cultura_total"] = 900
		_verificar_fim()
	if textura_desligada_na_captura:
		# Par de comparação do documento de arte: o mesmo quadro sem a textura procedural.
		grid.ajustar_textura(0.0)
	await get_tree().create_timer(1.4).timeout
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var err := img.save_png(shot_path)
	print("captura: ", shot_path, " erro=", err)
	get_tree().quit()


func _autotest() -> void:
	await get_tree().create_timer(0.4).timeout
	# A névoa fica desligada nas provas antigas: elas contam peça visível na tela, medem a faixa
	# do terreno e comparam quadro com quadro, e com metade do mapa coberto as contagens e as
	# medidas deixariam de valer. A prova da névoa liga e desliga a camada por conta própria.
	sem_nevoa = true
	_sincronizar_pecas()
	print("unidades no início: ", jogo.unidades.size(), " cidades: ", jogo.cidades.size())
	print("assinatura inicial: ", jogo.assinatura().hash())
	# A prova de quadro da textura vem antes de todas: ela fotografa o enquadramento de abertura, e as
	# provas seguintes mexem em seleção, câmera e painéis. Rodada no meio, a faixa medida já não é a
	# mesma e o par de capturas não compara o que se quer comparar.
	await _autotest_textura()
	await _autotest_ponteiro()

	var u: Dictionary = jogo.unidade_por_id(selecionada)
	_ok_print(not u.is_empty(), "há unidade selecionada")
	var alvo := _terra_livre_perto(u.tile)
	var caminho: Array = jogo.caminho(u.tile, alvo, int(u.movimentos))
	print("teste caminho: ", caminho)
	if not caminho.is_empty():
		await _mover_selecionada(alvo)
		print("após mover: tile=", jogo.unidade_por_id(selecionada).tile)

	var colono_id := -1
	for uni in jogo.unidades:
		if String(uni.tipo) == "colono" and int(uni.dono) == 0:
			colono_id = int(uni.id)
			break
	_ok_print(colono_id >= 0, "o jogador tem colono")
	if colono_id >= 0:
		_select(colono_id)
		var cidades_antes: int = jogo.cidades.size()
		# A tecla passa pelo _unhandled_input de verdade, não por chamada direta.
		var tecla_b := InputEventKey.new()
		tecla_b.keycode = KEY_B
		tecla_b.pressed = true
		Input.parse_input_event(tecla_b)
		await get_tree().process_frame
		_ok_print(jogo.cidades.size() == cidades_antes + 1, "tecla B funda cidade pelo caminho do teclado")
	print("após fundar: cidades=", jogo.cidades.size(), " unidades=", jogo.unidades.size())
	# O jogador clica na cidade que acabou de nascer. Se o clique não abrir o painel,
	# não há como escolher produção sem descobrir a tecla C.
	if not _cidade_do_jogador().is_empty():
		var cidade: Dictionary = _cidade_do_jogador()
		var casa_cidade: Vector2i = cidade.tile
		hovered = casa_cidade
		_click_select()
		_ok_print(hud.cidade_em_exibicao() == int(cidade.id), "clique na cidade abre o painel")
		_click_select()
		_ok_print(hud.cidade_em_exibicao() == -1, "segundo clique na cidade fecha o painel")
		_click_select()
		_ok_print(hud.cidade_em_exibicao() == int(cidade.id), "terceiro clique abre de novo")
		var opcoes: Array = jogo.cidade_detalhe(int(cidade.id)).get("opcoes", [])
		_ok_print(not opcoes.is_empty(), "o painel da cidade tem opção de produção para escolher")
		if not opcoes.is_empty():
			var escolha: Dictionary = opcoes[0]
			_produzir(int(cidade.id), String(escolha.id))
			var fila := String(jogo.cidade_detalhe(int(cidade.id)).get("fila", ""))
			_ok_print(fila == String(escolha.id), "escolher a produção pela cidade entra na fila")
			# Cancelar é clique no botão do painel, e o clique passa pelo sinal do HUD
			# em vez de chamar a simulação por fora.
			hud._pedir_cancelar()
			var cancelado: Dictionary = jogo.cidade_detalhe(int(cidade.id))
			_ok_print(String(cancelado.get("fila", "")) == ""
				and int(cancelado.get("progresso", 0)) == 0,
				"o botão Cancelar do painel limpa a fila e o progresso")
			# Cidade sem casa livre para a unidade pronta fica travada: o painel tem de
			# dizer isso, não prometer "Neste turno" para sempre.
			var c_ref: Dictionary = jogo.cidade_por_id(int(cidade.id))
			c_ref.fila = "guerreiro"
			c_ref.progresso = 999
			c_ref.travada = true
			var det_travada: Dictionary = jogo.cidade_detalhe(int(cidade.id))
			_ok_print(bool(det_travada.get("travada", false))
				and String(det_travada.get("motivo_travada", "")) != "",
				"a cidade travada entrega o motivo para o painel")
			hud.mostrar_cidade(det_travada)
			_ok_print(hud._lbl_cid_fila_turnos.text == "Travada",
				"o painel escreve Travada no lugar dos turnos restantes")
			c_ref.fila = ""
			c_ref.progresso = 0
			c_ref.travada = false
			hud.mostrar_cidade(jogo.cidade_detalhe(int(cidade.id)))
	hovered = Vector2i(-1, -1)
	# Fechar o jogo e voltar: grava a partida, muda o estado, carrega e compara a
	# assinatura da simulação antes e depois. Sem isso o jogador perde tudo ao sair.
	var caminho_teste := "user://autotest_partida.json"
	var escreveu: Dictionary = SalvarScript.gravar(caminho_teste,
		SalvarScript.montar(jogo.retrato_para_arquivo()))
	_ok_print(bool(escreveu.get("ok", false)), "F5 grava a partida em arquivo")
	var hash_salvo: int = jogo.assinatura().hash()
	var turno_salvo: int = jogo.turno
	var cidades_salvas: int = jogo.cidades.size()
	_next_turn()
	_next_turn()
	_ok_print(jogo.assinatura().hash() != hash_salvo, "virar turno muda a partida em memória")
	var leu: Dictionary = SalvarScript.ler(caminho_teste)
	_ok_print(bool(leu.get("ok", false)), "F9 lê o arquivo salvo")
	var voltou := bool(jogo.carregar_retrato(Dictionary(leu.get("estado", {}))))
	_ok_print(voltou, "a partida volta para a simulação")
	_ok_print(jogo.assinatura().hash() == hash_salvo, "a assinatura da simulação é a mesma da salva")
	_ok_print(jogo.turno == turno_salvo, "o turno volta ao valor salvo")
	_ok_print(jogo.cidades.size() == cidades_salvas, "as cidades voltam na mesma quantidade")
	_ok_print(typeof(jogo.unidades[0].tile) == TYPE_VECTOR2I, "a casa da unidade volta como Vector2i")
	_sincronizar_pecas()
	_ok_print(unidades_view.size() == jogo.unidades.size(), "a cena redesenha as unidades carregadas")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(caminho_teste))
	# Edifício comprado tem de mudar alguma coisa: antes Monumento, Biblioteca e Mercado
	# não mexiam na barra de cima e Muralha e Quartel não defendiam nada.
	var cid_jogador := -1
	for c in jogo.cidades:
		if int(c.dono) == 0:
			cid_jogador = int(c.id)
			break
	_ok_print(cid_jogador >= 0, "há cidade do jogador para as provas de edifício")
	if cid_jogador >= 0:
		var rend_antes: Dictionary = jogo.rendimento(0)
		var c_obj: Dictionary = jogo.cidade_por_id(cid_jogador)
		var eds: Array = c_obj.get("edificios", [])
		eds.append("monumento")
		c_obj.edificios = eds
		var rend_depois: Dictionary = jogo.rendimento(0)
		_ok_print(int(rend_depois.cultura) == int(rend_antes.cultura) + 2,
			"o Monumento soma 2 de cultura no rendimento do turno")
		var def_antes: int = jogo.defesa_da_cidade(cid_jogador)
		var eds_muro: Array = c_obj.get("edificios", [])
		eds_muro.append("muralha")
		c_obj.edificios = eds_muro
		_ok_print(jogo.defesa_da_cidade(cid_jogador) == def_antes + 3,
			"a Muralha soma 3 de defesa na cidade")
	for i in range(12):
		_next_turn()
	print("turno final: ", jogo.turno, " | ouro=", jogo.jogador(0).ouro,
		" | pesquisa=", jogo.estado_pesquisa(0).atual,
		" | concluídas=", jogo.estado_pesquisa(0).concluidas.size())
	await _autotest_combate()
	print("assinatura final: ", jogo.assinatura().hash())
	await get_tree().create_timer(0.4).timeout
	if shot_path != "":
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.save_png(shot_path)
		print("captura do teste: ", shot_path)
	# Avisos com o painel da cidade aberto: antes a pilha desaparecia atrás dele, e é
	# ali que nascem as recusas de produção e o aviso de cancelamento.
	var cidade_para_aviso: int = -1
	for c in jogo.cidades:
		if int(c.dono) == 0:
			cidade_para_aviso = int(c.id)
			break
	if cidade_para_aviso >= 0 and hud._pilha_avisos != null:
		hud.mostrar_cidade(jogo.cidade_detalhe(cidade_para_aviso))
		hud.avisar("prova de aviso com o painel aberto")
		_ok_print(hud._pilha_avisos.visible
			and hud._pilha_avisos.position.x + hud._pilha_avisos.size.x <= 1204.0
			and _ultimo_aviso(hud._pilha_avisos).contains("painel aberto"),
			"o aviso aparece fora da área do painel da cidade em vez de sumir")
		hud.esconder_cidade()
	# C sem cidade em foco precisa responder, não voltar calado.
	if hud._pilha_avisos != null:
		_select(-1)
		hovered = Vector2i(-1, -1)
		_alternar_cidade()
		_ok_print(_ultimo_aviso(hud._pilha_avisos).contains("Nenhuma cidade em foco"),
			"C sem cidade em foco mostra um aviso na tela")
	# Guarnição do rival não pode virar seleção do jogador.
	var cidade_rival := Vector2i(-1, -1)
	for c in jogo.cidades:
		if int(c.dono) != 0:
			cidade_rival = c.tile
			break
	if cidade_rival != Vector2i(-1, -1):
		var unidade_rival: Dictionary = {}
		for unid_rival in jogo.unidades:
			if int(unid_rival.get("dono", 0)) != 0:
				unidade_rival = unid_rival
				break
		if unidade_rival.is_empty():
			_ok_print(false, "há unidade do rival para a prova de guarnição")
		else:
			var casa_original: Vector2i = unidade_rival.tile
			unidade_rival.tile = cidade_rival
			hovered = cidade_rival
			_click_select()
			_ok_print(selecionada < 0
				and hud.cidade_em_exibicao() == int(jogo.cidade_no_tile(cidade_rival).get("id", -1)),
				"clique na guarnição do rival abre a cidade sem selecionar a unidade dele")
			unidade_rival.tile = casa_original
			hud.esconder_cidade()
	else:
		_ok_print(false, "há cidade do rival para a prova de guarnição")
	# Caminhos de entrada que antes voltavam calados: cada um tem de deixar aviso na tela.
	await _autotest_entrada()
	# Tela de tecnologia: teclas, exclusão mútua com a cidade, os cinco estados dos nós,
	# o comando que passa pela simulação, a confirmação de troca e a volta ao automático.
	await _autotest_tecnologia()
	# Tela de diplomacia: a tecla D, o líder com nome e título, a opinião com a palavra da
	# faixa, os motivos com turno, as seis ações com motivo de recusa e o comando que passa
	# pela simulação sem cobrar quando ela recusa.
	await _autotest_diplomacia()
	# Painel da casa na tecla I, o rendimento que ele mostra, a compra passando pela
	# simulação e a exclusão mútua com o painel da cidade.
	await _autotest_casa()
	# Economia da fase 11 na tela: felicidade da cidade, conta da produção e ouro líquido.
	await _autotest_economia()
	# Cidade desenhada: a peça da cena nasce do modelo, senta no tampo do hexágono, cabe no
	# orçamento de triângulo e é refeita quando muda o que ela desenha.
	await _autotest_cidade()
	# Unidade e cenário desenhados: a peça autoral virou malha com o material único, assentou no
	# tampo do hexágono, cabe no teto medido e o cenário só nasce onde o tipo de terreno deixa.
	await _autotest_modelos()
	# Fronteira desenhada no mapa: malha por aresta, reconstrução só quando muda e
	# malha vazia quando não há território.
	await _autotest_fronteira()
	# Névoa de guerra: os três estados na contagem, a tinta que multiplica sem sombra, o
	# hexágono com sobra e a peça do rival que só aparece dentro da visão.
	await _autotest_nevoa()
	# Tutorial e vitória: o cartão do canto conta os cinco passos e depois passa a mostrar
	# o caminho da vitória; o painel de fim traz motivo, Legado e as três condições.
	await _autotest_vitoria()
	# Menu inicial: abrir, continuar, carregar desabilitado sem arquivo, Esc e F10 e a
	# nova partida que zera a contagem do tutorial.
	await _autotest_menu()
	# R apaga a partida: o primeiro toque arma e não muda nada, o segundo em até
	# quatro segundos recomeça. Fica por último porque zera o estado do teste.
	var turno_antes_do_r: int = jogo.turno
	_pedir_recomeco()
	_ok_print(jogo.turno == turno_antes_do_r, "o primeiro R não recomeça a partida")
	_pedir_recomeco()
	_ok_print(jogo.turno == 1 and unidades_view.size() == jogo.unidades.size(),
		"o segundo R recomeça a partida e a cena redesenha as unidades")
	print("log provas_ok=", autotest_oks, " falhas=", autotest_falhas)
	if autotest_falhas > 0:
		print("AUTOTEST FALHOU: ", autotest_falhas, " prova(s)")
		get_tree().quit(1)
		return
	print("AUTOTEST OK")
	get_tree().quit()


func _autotest_cidade() -> void:
	# A cidade desenhada é vista, não regra: as provas conferem que a peça da cena nasce do
	# modelo, assenta no tampo do hexágono, gasta o que o contrato permite e é refeita quando
	# muda o que ela desenha. Nenhuma delas lê tabela chumbada: o número sai da malha montada.
	var c: Dictionary = _cidade_do_jogador()
	_ok_print(not c.is_empty(), "há cidade do jogador para a prova da vista")
	if c.is_empty():
		return
	var id := int(c.id)
	var tile: Vector2i = c.tile
	_ok_print(cidades_view.has(id), "a cidade do jogador tem peça na cena")
	if not cidades_view.has(id):
		return
	var node: Node3D = cidades_view[id]
	var esperado: Vector3 = grid.tile_to_world(tile.x, tile.y) + Vector3(0.0, grid.tile_top(tile), 0.0)
	_ok_print(node.position.distance_to(esperado) < 0.001,
		"a peça da cidade assenta no tampo do hexágono, sem flutuar")
	_ok_print(is_equal_approx(node.scale.x, 1.30) and is_equal_approx(node.scale.y, node.scale.z),
		"a cidade é desenhada maior que a casa, com escala uniforme")
	_ok_print(node.get_child_count() == 2, "a peça da cidade tem a praça e o nó dos prédios")
	if node.get_child_count() < 2:
		return
	var praca := node.get_child(0) as MeshInstance3D
	_ok_print(praca != null and praca.mesh != null, "a cidade tem a praça hexagonal no chão")
	if praca != null and praca.mesh != null:
		var faces_da_praca: int = (praca.mesh as ArrayMesh).get_faces().size() / 3
		_ok_print(faces_da_praca == 18, "a praça hexagonal custa dezoito triângulos")
		_ok_print(praca.material_override == construcao.material_unico(),
			"a praça usa o mesmo material único da cidade")
	var predios := node.get_child(1) as Node3D
	var quantos: int = construcao.predios(c).size()
	_ok_print(predios != null and predios.get_child_count() == quantos,
		"a cidade desenha um prédio para cada item da vista")
	if predios == null:
		return
	var um_material := true
	var acima_da_praca := true
	var soma := 0
	for filho in predios.get_children():
		var mi := filho as MeshInstance3D
		if mi == null or mi.mesh == null:
			um_material = false
			continue
		if mi.material_override != construcao.material_unico():
			um_material = false
		if mi.position.y < ConstrucaoScript.PRACA_ALTURA - 0.001:
			acima_da_praca = false
		soma += (mi.mesh as ArrayMesh).get_faces().size() / 3
	_ok_print(um_material, "toda a cidade sai com um material só, a cor viaja no vértice")
	_ok_print(acima_da_praca, "nenhum prédio afunda abaixo do piso da praça")
	_ok_print(soma <= ConstrucaoScript.TETO_TRIANGULOS,
		"a cidade inteira cabe no teto de triângulo da vista")
	_ok_print(soma == construcao.triangulos(c, _cor_do_dono(int(c.dono))),
		"o triângulo contado na cena é o mesmo que a vista promete")
	# A assinatura é o que decide refazer a peça: dono e população têm de mexer nela, senão a
	# cidade tomada pelo rival continua na cor antiga e a que cresceu continua pequena.
	var outro_dono: Dictionary = c.duplicate()
	outro_dono["dono"] = 1 - int(c.get("dono", 0))
	_ok_print(_assinatura_da_cidade(outro_dono) != _assinatura_da_cidade(c),
		"a assinatura da cidade muda quando muda o dono")
	var maior: Dictionary = c.duplicate()
	maior["populacao"] = int(c.get("populacao", 1)) + 1
	_ok_print(_assinatura_da_cidade(maior) != _assinatura_da_cidade(c),
		"a assinatura da cidade muda quando a população cresce")
	# A vista de outra cidade nasce com o mesmo contrato, sem depender da peça que já está na cena.
	var extra := _criar_cidade_view(maior)
	_ok_print(extra.get_child(1).get_child_count() == construcao.predios(maior).size(),
		"a vista de uma cidade maior segue a mesma regra de contagem")
	extra.free()


func _autotest_modelos() -> void:
	# Peça autoral na cena: a unidade desenhada nasce da malha do conversor, com o material único
	# do mapa, base assentada no tampo do hexágono e custo dentro do teto medido. O cenário só
	# nasce onde o tipo de terreno deixa e sempre pousado no tampo do próprio tile.
	var vistas := 0
	for u in jogo.unidades:
		var view: MeshInstance3D = unidades_view.get(int(u.id), null)
		if view == null:
			continue
		vistas += 1
		var tipo := String(u.tipo)
		var arquetipo: String = modelos.arquetipo_de(tipo)
		var tri := 0
		if view.mesh != null and view.mesh.get_surface_count() > 0:
			tri = view.mesh.get_faces().size() / 3
		_ok_print(tri >= 6 and tri <= ModelosScript.TETO_POR_UNIDADE,
			"unidade %s desenha entre 6 e %d triângulos (medido %d)" % [tipo, ModelosScript.TETO_POR_UNIDADE, tri])
		_ok_print(arquetipo != "" and modelos.altura(arquetipo) > 0.2,
			"unidade %s tem arquétipo com altura medível (%s, %.2f)" % [tipo, arquetipo, modelos.altura(arquetipo)])
		_ok_print(view.material_override == modelos.material_unico(),
			"unidade %s usa o material único do mapa" % tipo)
		var tampo: float = grid.tile_top(u.tile) + UNIDADE_BASE
		_ok_print(absf(view.position.y - tampo) < 0.02,
			"unidade %s assenta no tampo do hexágono (%.3f contra %.3f)" % [tipo, view.position.y, tampo])
		var barra = barras_vida.get(int(u.id), null)
		if barra != null:
			_ok_print(barra.raiz.position.y >= modelos.altura(arquetipo) * ESCALA_DA_UNIDADE,
				"a barra de vida de %s fica acima do topo da peça" % tipo)
	_ok_print(vistas >= 2, "a cena abre com as duas unidades do jogador desenhadas (contadas %d)" % vistas)

	# Cobertura do catálogo: os vinte ids de data/sim/unidades.json em sete arquétipos, e cada
	# peça dentro do teto do próprio papel.
	var arquetipos := {}
	var sem_peca := ""
	for id in modelos.ARQUETIPO.keys():
		var a: String = modelos.arquetipo_de(String(id))
		arquetipos[a] = true
		if modelos.triangulos_do_id(String(id)) <= 0:
			sem_peca = String(id)
	_ok_print(sem_peca == "", "todo id do catálogo tem peça com triângulo" + ("" if sem_peca == "" else " (falta %s)" % sem_peca))
	_ok_print(arquetipos.size() == 7, "os vinte ids cabem em sete arquétipos (contados %d)" % arquetipos.size())
	var estourou := ""
	for a in arquetipos.keys():
		if modelos.triangulos(String(a), Color.WHITE) > ModelosScript.TETO_POR_UNIDADE:
			estourou = String(a)
	_ok_print(estourou == "", "todo arquétipo de unidade cabe no teto de %d triângulos%s" % [ModelosScript.TETO_POR_UNIDADE, "" if estourou == "" else " (estourou %s)" % estourou])
	for peca in ModelosScript.CENARIO:
		var tri_peca: int = modelos.triangulos(String(peca), Color.WHITE)
		_ok_print(tri_peca > 0 and tri_peca <= ModelosScript.TETO_CENARIO,
			"peça de cenário %s cabe no teto de %d triângulos (medido %d)" % [String(peca), ModelosScript.TETO_CENARIO, tri_peca])

	_ok_print(cenario_raiz != null and cenario_raiz.get_child_count() >= 1,
		"o cenário foi montado com ao menos uma malha")
	var instancias := 0
	var fora_do_tipo := 0
	var fora_da_altura := 0
	var sem_material := 0
	var tiles_do_cenario := {}
	for no in cenario_raiz.get_children():
		var mm_no := no as MultiMeshInstance3D
		if mm_no == null or mm_no.multimesh == null:
			continue
		if mm_no.material_override != modelos.material_unico():
			sem_material += 1
		var permitidos := ["floresta"] if String(mm_no.name) == "Arvores" else ["colina", "montanha"]
		var mm := mm_no.multimesh
		instancias += mm.instance_count
		for i in range(mm.instance_count):
			var pos: Vector3 = mm.get_instance_transform(i).origin
			var tile: Vector2i = grid.world_to_tile(pos)
			tiles_do_cenario[tile] = true
			if not permitidos.has(jogo.mapa.tipo(tile)):
				fora_do_tipo += 1
				continue
			if absf(pos.y - grid.tile_top(tile)) > 0.02:
				fora_da_altura += 1
	_ok_print(instancias > 20, "o mapa abre com cenário espalhado (contadas %d peças)" % instancias)
	_ok_print(fora_do_tipo == 0, "árvore só nasce em floresta e pedra só em colina ou montanha (fora %d)" % fora_do_tipo)
	_ok_print(fora_da_altura == 0, "peça de cenário pousa no tampo do próprio tile (fora %d)" % fora_da_altura)
	_ok_print(sem_material == 0, "toda malha de cenário usa o material único do mapa (fora %d)" % sem_material)
	var ocupado := 0
	for u in jogo.unidades:
		if tiles_do_cenario.has(u.tile):
			ocupado += 1
	_ok_print(ocupado == 0, "cenário não nasce no tile de uma unidade (ocupados %d)" % ocupado)


func _autotest_menu() -> void:
	# O menu cobre a tela antes da partida e barra o mapa. As provas abrem e fecham pelo
	# mesmo caminho do jogador (tecla de verdade) e conferem o que fica na tela.
	_abrir_menu()
	_ok_print(hud.menu_em_exibicao(), "o menu inicial abre")
	_ok_print(hud.progresso_em_exibicao() == "", "o menu esconde o cartão do tutorial")
	_ok_print(hud.menu_pode_carregar() == _tem_jogo_salvo(),
		"o botão de carregar segue a existência do arquivo salvo")
	_ok_print(not hud.cidade_em_exibicao() >= 0, "o menu fecha o painel da cidade")

	var turno_no_menu: int = jogo.turno
	var tecla_esc := InputEventKey.new()
	tecla_esc.keycode = KEY_ESCAPE
	tecla_esc.pressed = true
	Input.parse_input_event(tecla_esc)
	await get_tree().process_frame
	_ok_print(not hud.menu_em_exibicao(), "Esc fecha o menu")
	_ok_print(jogo.turno == turno_no_menu, "fechar o menu não mexe na partida")
	_ok_print(hud.progresso_em_exibicao() != "", "fechar o menu devolve o cartão do canto")

	var tecla_f10 := InputEventKey.new()
	tecla_f10.keycode = KEY_F10
	tecla_f10.pressed = true
	Input.parse_input_event(tecla_f10)
	await get_tree().process_frame
	_ok_print(hud.menu_em_exibicao(), "F10 reabre o menu durante a partida")

	var tecla_enter := InputEventKey.new()
	tecla_enter.keycode = KEY_ENTER
	tecla_enter.pressed = true
	Input.parse_input_event(tecla_enter)
	await get_tree().process_frame
	_ok_print(not hud.menu_em_exibicao(), "Enter continua a partida do ponto em que ela estava")
	_ok_print(jogo.turno == turno_no_menu, "continuar não recomeça a partida")

	# Com o menu aberto o mapa não aceita comando: um clique passa pelo tratador de
	# entrada de verdade e não abre o painel da cidade.
	_abrir_menu()
	if jogo.cidades.size() > 0:
		var clique := InputEventMouseButton.new()
		clique.button_index = MOUSE_BUTTON_LEFT
		clique.pressed = true
		clique.position = get_viewport().get_visible_rect().size * 0.5
		_unhandled_input(clique)
		_ok_print(hud.cidade_em_exibicao() < 0, "o menu barra o clique no mapa")
		_ok_print(hud.menu_em_exibicao(), "e continua aberto depois do clique")

	# Nova partida pelo menu: partida nova e tutorial de volta ao começo.
	_menu_nova()
	_ok_print(not hud.menu_em_exibicao(), "nova partida fecha o menu")
	_ok_print(int(jogo.turno) == 1, "nova partida volta ao turno 1")
	_ok_print(not TutorialScript.concluido(tutorial) and int(tutorial.get("indice", 9)) <= 1,
		"nova partida recomeça o tutorial do primeiro passo")
	_ok_print(hud.progresso_em_exibicao() == "tutorial", "e o cartão volta a mostrar o tutorial")


func _cidade_do_jogador() -> Dictionary:
	# O rival também funda cidade, e a lista de cidades não promete ordem: o autoteste
	# procura a cidade do humano pelo dono em vez de confiar no índice zero. Antes da
	# correção da IA o rival travava e a cidade dele nunca nascia, e por isso o índice
	# zero funcionava por acidente.
	for bruta in jogo.cidades:
		var c: Dictionary = bruta
		if int(c.dono) == DONO_HUMANO:
			return c
	return {}


func _avancar_tutorial_ate(chave: String) -> bool:
	# Avança até o passo pedido (ou até o tutorial acabar, quando chave vem vazia).
	# Devolve se o tutorial chegou lá, sem se importar com quantas atualizações de HUD
	# a cena já tinha feito no caminho.
	if tutorial.is_empty():
		return false
	for _i in 6:
		if chave == "":
			if TutorialScript.concluido(tutorial):
				return true
		elif TutorialScript.chave_atual(tutorial) == chave or TutorialScript.concluido(tutorial):
			return chave == "" or TutorialScript.chave_atual(tutorial) == chave
		var antes := str(tutorial)
		_atualizar_tutorial()
		if str(tutorial) == antes:
			return false
	return chave == "" and TutorialScript.concluido(tutorial)


func _autotest_vitoria() -> void:
	# O tutorial anda pelo que o jogador faz, não por chamada de evento: cada prova aqui
	# executa a ação de verdade e confere o passo que aparece no cartão do canto.
	hud.esconder_cidade()
	hud.esconder_casa()
	_esconder_painel_fim()
	partida_encerrada = false
	tutorial = TutorialScript.inicial()
	selecionada = -1
	_atualizar_tutorial()
	_ok_print(hud.progresso_em_exibicao() == "tutorial", "o cartão do canto começa no tutorial")
	_ok_print(TutorialScript.progresso(tutorial) == "0 de 5", "o tutorial começa em 0 de 5")
	_ok_print(hud.texto_do_progresso().length() > 20, "o cartão mostra a frase do passo")
	_ok_print(not hud.texto_do_progresso().contains(String(char(0x2014))), "a frase do passo não usa travessão")

	var primeira_unidade := -1
	for unidade in jogo.unidades:
		if int(unidade.dono) == DONO_HUMANO:
			primeira_unidade = int(unidade.id)
			break
	_ok_print(primeira_unidade >= 0, "há unidade do jogador para o passo do colono")
	if primeira_unidade >= 0:
		# Cada ação do jogador passa por _update_hud, que já conta o passo; o laço só
		# garante que o tutorial chegue ao passo seguinte sem depender de quantas vezes
		# a cena atualizou o HUD no caminho.
		_select(primeira_unidade)
		_ok_print(_avancar_tutorial_ate(TutorialScript.FUNDAR), "selecionar a unidade leva o tutorial a fundar")
		_ok_print(_avancar_tutorial_ate(TutorialScript.ABRIR_CIDADE), "a cidade fundada leva o tutorial a abrir a cidade")
		# Abrir a cidade é clique na casa dela, como o jogador faz; a tecla C só abre
		# quando a unidade selecionada está na casa da cidade.
		_ok_print(not _cidade_do_jogador().is_empty(), "há cidade do jogador para o passo de abrir")
		if not _cidade_do_jogador().is_empty():
			var alvo_cidade: Dictionary = _cidade_do_jogador()
			hovered = alvo_cidade.tile
			_click_select()
			if hud.cidade_em_exibicao() < 0:
				_alternar_cidade()
			_ok_print(hud.cidade_em_exibicao() >= 0, "o painel da cidade está aberto para o passo")
		_ok_print(_avancar_tutorial_ate(TutorialScript.ESCOLHER_PRODUCAO), "abrir a cidade leva o tutorial a escolher produção")
		if not _cidade_do_jogador().is_empty():
			var cidade: Dictionary = _cidade_do_jogador()
			if String(cidade.get("fila", "")) == "":
				_produzir(int(cidade.id), "guerreiro")
			_ok_print(_avancar_tutorial_ate(TutorialScript.VIRAR_TURNO), "escolher a produção leva o tutorial a virar o turno")
			hud.esconder_cidade()
			_next_turn()
			_avancar_tutorial_ate("")
			_ok_print(TutorialScript.concluido(tutorial), "virar o turno fecha o tutorial")
			_atualizar_tutorial()
			_ok_print(hud.progresso_em_exibicao() == "meta", "o cartão troca para o caminho da vitória")
			_ok_print(hud.titulo_do_progresso().contains("VITÓRIA"), "o título do cartão anuncia a vitória")
			var meta: String = hud.texto_do_progresso()
			_ok_print(meta.contains("Dominação"), "o cartão mostra a condição de dominação")
			_ok_print(meta.contains("Ciência"), "o cartão mostra a condição de ciência")
			_ok_print(meta.contains("Cultura"), "o cartão mostra a condição de cultura")
			_ok_print(hud.rodape_do_progresso().contains("Legado"), "o rodapé mostra o Legado")
			_ok_print(hud.alternar_progresso() == false, "F1 esconde o cartão")
			_ok_print(hud.progresso_em_exibicao() == "", "escondido, o cartão não está em exibição")
			_ok_print(hud.alternar_progresso() == true, "F1 de novo mostra o cartão")
			_ok_print(hud.progresso_em_exibicao() == "meta", "e ele volta no modo da vitória")

	# Vitória por cultura pelo caminho da cena: a simulação decide, o painel desenha.
	var cultura_antes := int(jogo.jogadores[0].get("cultura_total", 0))
	jogo.jogadores[0]["cultura_total"] = 900
	var estado: Dictionary = jogo.estado_partida()
	_ok_print(String(estado.get("fase", "")) == "vitoria", "cultura na meta fecha a partida na cena")
	_verificar_fim()
	_ok_print(hud.painel_fim_em_exibicao(), "o painel de fim abre na vitória")
	_ok_print(hud.titulo_do_fim() == "Vitória", "o título do painel é Vitória")
	var fim: String = hud.texto_do_fim()
	_ok_print(fim.contains("cultura"), "o painel diz que a vitória veio da cultura")
	_ok_print(fim.begins_with("Você venceu"), "o motivo chama o jogador de Você, não de Jogador")
	_ok_print(not fim.contains("Jogador"), "o motivo não deixa o nome interno Jogador na tela")
	_ok_print(fim.contains("Legado"), "o painel lista o Legado dos dois lados")
	_ok_print(fim.contains("Ciência"), "o painel lista as tecnologias da partida")
	_ok_print(hud.progresso_em_exibicao() == "", "o cartão do canto sai quando o painel de fim abre")
	jogo.jogadores[0]["cultura_total"] = cultura_antes
	_esconder_painel_fim()
	partida_encerrada = false
	_ok_print(not hud.painel_fim_em_exibicao(), "a prova fecha o painel para o R continuar valendo")


func _autotest_entrada() -> void:
	# Prova de cada caminho de entrada que antes voltava calado: a mesma função que o
	# jogador aciona tem de deixar um aviso na pilha do HUD. O estado é restaurado no fim
	# para o R que zera a partida continuar valendo.
	var pilha: VBoxContainer = hud._pilha_avisos
	_ok_print(pilha != null, "a pilha de avisos do HUD existe para as provas de entrada")
	if pilha == null:
		return
	var unidade_prova := -1
	for uni in jogo.unidades:
		if int(uni.dono) == 0:
			unidade_prova = int(uni.id)
			break
	_ok_print(unidade_prova >= 0, "ha unidade do jogador para as provas de entrada")
	if unidade_prova < 0:
		return
	var casa_da_unidade: Vector2i = jogo.unidade_por_id(unidade_prova).tile

	# 1. Clique esquerdo fora do mapa.
	_select(-1)
	hovered = Vector2i(-999, -999)
	_click_select()
	_ok_print(_ultimo_aviso(pilha).contains("fora do mapa"),
		"clique esquerdo fora do mapa avisa que o clique ficou fora")

	# 2. Clique direito fora do mapa com unidade selecionada.
	_select(unidade_prova)
	hovered = Vector2i(-999, -999)
	_click_move()
	_ok_print(_ultimo_aviso(pilha).contains("fora do mapa"),
		"clique direito fora do mapa avisa que o alvo ficou fora")

	# 3. Clique direito durante a animação do turno.
	busy = true
	hovered = casa_da_unidade
	_click_move()
	_ok_print(_ultimo_aviso(pilha).contains("em andamento"),
		"clique direito durante a animacao avisa em vez de calar")
	busy = false

	# 4. Tecla N durante a animação: avisa e não vira o turno.
	var turno_antes_da_espera: int = jogo.turno
	busy = true
	_tecla_do_teste(KEY_N)
	await get_tree().process_frame
	_ok_print(_ultimo_aviso(pilha).contains("em andamento") and jogo.turno == turno_antes_da_espera,
		"tecla N durante a animacao avisa e nao vira o turno")
	busy = false

	# 5. Botão Próximo turno durante a animação: o sinal é o mesmo do clique no botão.
	var botao_turno: Button = hud._btn_turno
	busy = true
	botao_turno.pressed.emit()
	await get_tree().process_frame
	_ok_print(_ultimo_aviso(pilha).contains("em andamento") and jogo.turno == turno_antes_da_espera,
		"botao Proximo turno durante a animacao avisa em vez de calar")
	busy = false

	# 6. Tecla B com a unidade selecionada já fora do mapa.
	_select(999999)
	_tecla_do_teste(KEY_B)
	await get_tree().process_frame
	_ok_print(_ultimo_aviso(pilha).contains("existe mais"),
		"tecla B com unidade morta avisa que ela nao existe mais")
	_select(-1)

	# 7. Tecla C com a cidade em foco sem detalhe: a simulação é trocada por um stub que
	# acha a cidade pelo tile e devolve detalhe vazio, para o caminho real do C responder.
	hud.esconder_cidade()
	_select(-1)
	var jogo_guardado = jogo
	jogo = SimSemCidade.new()
	hovered = casa_da_unidade
	_alternar_cidade()
	jogo = jogo_guardado
	_ok_print(_ultimo_aviso(pilha).contains("abriu o painel"),
		"tecla C com detalhe vazio avisa que a cidade nao abriu")
	hovered = Vector2i(-999, -999)

	# 8. Clique esquerdo em inimigo durante a animação: avisa e não ataca.
	var guerreiro_prova := -1
	for uni in jogo.unidades:
		if int(uni.dono) == 0 and String(uni.tipo) == "guerreiro":
			guerreiro_prova = int(uni.id)
			break
	_ok_print(guerreiro_prova >= 0, "ha guerreiro do jogador para a prova do clique no inimigo")
	if guerreiro_prova >= 0:
		_select(guerreiro_prova)
		var mim: Dictionary = jogo.unidade_por_id(guerreiro_prova)
		mim.movimentos = 2
		var casa_inimiga: Vector2i = _vizinho_livre(mim.tile)
		if casa_inimiga == Vector2i(-999, -999):
			_ok_print(false, "ha casa vizinha livre para o inimigo da prova")
		else:
			var rival_prova: int = jogo._criar_unidade(1, "guerreiro", casa_inimiga, 0)
			_sincronizar_pecas()
			_select(guerreiro_prova)
			_ok_print(bool(_previa_de_ataque(casa_inimiga).get("ok", false)),
				"a previa do ataque vale antes do clique bloqueado")
			hovered = casa_inimiga
			busy = true
			_click_select()
			_ok_print(_ultimo_aviso(pilha).contains("em andamento")
				and not jogo.unidade_por_id(rival_prova).is_empty(),
				"clique esquerdo em inimigo durante a animacao avisa e nao ataca")
			busy = false

	# 9. N, B, C, F5 e F9 com a partida encerrada avisam, sem mexer no jogo.
	partida_encerrada = true
	var turno_antes_do_fim: int = jogo.turno
	var teclas_de_fim: Array[Key] = [KEY_N, KEY_B, KEY_C, KEY_F5, KEY_F9]
	for codigo in teclas_de_fim:
		_tecla_do_teste(codigo)
		await get_tree().process_frame
	_ok_print(_ultimo_aviso(pilha).contains("A partida acabou") and jogo.turno == turno_antes_do_fim,
		"N, B, C, F5 e F9 com a partida encerrada avisam e nao mexem no jogo")

	# 10. R continua armando o recomeço com a partida encerrada.
	_tecla_do_teste(KEY_R)
	await get_tree().process_frame
	_ok_print(_recomeco_armado_em > 0.0 and _ultimo_aviso(pilha).contains("R de novo"),
		"R com a partida encerrada continua armando o recomeco")
	_recomeco_armado_em = 0.0
	partida_encerrada = false

	# 11. Esc continua fechando o painel da cidade.
	hud.mostrar_cidade({"id": 1, "nome": "Cidade da prova", "dono": 0, "pop": 1,
		"tile": Vector2i(0, 0), "producao": 1, "fila": "", "progresso": 0,
		"custo": 0, "turnos_restantes": 0, "opcoes": []})
	_tecla_do_teste(KEY_ESCAPE)
	await get_tree().process_frame
	_ok_print(hud.cidade_em_exibicao() == -1, "Esc continua fechando o painel da cidade")

	# 12. Fundar cidade apagado mostra o motivo em texto.
	var nao_colono := -1
	for uni in jogo.unidades:
		if int(uni.dono) == 0 and String(uni.tipo) != "colono":
			nao_colono = int(uni.id)
			break
	_ok_print(nao_colono >= 0, "ha unidade que nao e colono para a prova do Fundar")
	if nao_colono >= 0:
		var botao_fundar: Button = hud._btn_fundar
		var ajuda: Label = hud._lbl_unid_ajuda
		_select(nao_colono)
		_ok_print(botao_fundar.disabled and ajuda != null and ajuda.text.contains("colono"),
			"o botao Fundar apagado mostra o motivo em texto no cartao")

	# 13. A prévia de combate escreve a palavra em português, não o rótulo antigo.
	var rotulo_mata: Label = hud._lbl_prev_mata
	hud.mostrar_previsao({"ok": true, "mata": true, "dano_no_alvo": 50, "dano_no_atacante": 0})
	_ok_print(rotulo_mata.visible and rotulo_mata.text == "mata",
		"a previa de combate escreve mata em vez de MATA")
	hud.esconder_previsao()

	# 14. O motivo sem acento que vem da simulação aparece acentuado no painel.
	hud.mostrar_cidade({"id": 1, "nome": "Cidade da prova", "dono": 0, "pop": 1,
		"tile": Vector2i(0, 0), "producao": 1, "fila": "", "progresso": 0,
		"custo": 0, "turnos_restantes": 0,
		"opcoes": [{"id": "monumento", "nome": "Monumento", "tipo": "edificio",
			"custo": 10, "bloqueio": "Ja construido"}]})
	var lista_cidade: VBoxContainer = hud._lista_cidade
	_ok_print(_texto_da_lista_cidade(lista_cidade).contains("Já construído"),
		"o painel da cidade escreve Ja construido com acento")
	hud.esconder_cidade()

	# 15. Fechar o painel clicando fora já é resposta na tela: não pode virar aviso de
	# erro, senão o jogador lê que errou o clique quando acertou o que queria.
	hud.mostrar_cidade({"id": 1, "nome": "Cidade da prova", "dono": 0, "pop": 1,
		"tile": Vector2i(0, 0), "producao": 1, "fila": "", "progresso": 0,
		"custo": 0, "turnos_restantes": 0, "opcoes": []})
	var aviso_antes: String = _ultimo_aviso(pilha)
	hovered = Vector2i(-999, -999)
	_click_select()
	_ok_print(hud.cidade_em_exibicao() < 0 and _ultimo_aviso(pilha) == aviso_antes,
		"clique fora com o painel aberto fecha sem acusar clique errado")

	# 16. Botão direito com a unidade selecionada já fora do mapa.
	var selecionada_antes: int = selecionada
	selecionada = 999999
	hovered = casa_da_unidade
	_click_move()
	_ok_print(_ultimo_aviso(pilha).contains("não existe mais"),
		"clique direito com unidade que sumiu avisa que ela nao existe mais")
	selecionada = selecionada_antes
	_select(-1)


func _autotest_tecnologia() -> void:
	# Prova da tela de tecnologia pela mesma porta do jogador: tecla, clique no nó,
	# botão do rodapé e aviso. O estado é restaurado no fim para o R que zera a
	# partida continuar valendo.
	var pilha: VBoxContainer = hud._pilha_avisos
	_ok_print(pilha != null, "a pilha de avisos existe para as provas da tela de tecnologia")
	if pilha == null:
		return
	busy = false
	partida_encerrada = false
	_tec_confirmacao = ""
	hud.esconder_cidade()
	hud.esconder_tecnologia()
	_select(-1)

	# 1. T abre a tela.
	_tecla_do_teste(KEY_T)
	await get_tree().process_frame
	_ok_print(hud.tecnologia_em_exibicao(), "a tecla T abre a tela de tecnologia")

	# 2. A tela desenha todas as tecnologias do arquivo, agrupadas pelas eras.
	var total_tecnologias: int = jogo.tecnologias.size()
	_ok_print(hud._botoes_tec.size() == total_tecnologias and hud._tec_eras_desenhadas == 5,
		"a tela desenha as 30 tecnologias nas 5 eras do arquivo")

	# 2b. O nó diz o que a tecnologia destrava, não só o nome e o custo.
	var no_com_libera := ""
	for bruto_no in jogo.tecnologias.values():
		var dados_no: Dictionary = bruto_no
		var bruto_alvos: Array = dados_no.get("desbloqueia", [])
		if not bruto_alvos.is_empty():
			no_com_libera = String(dados_no.get("id", ""))
			break
	var texto_do_no := ""
	if no_com_libera != "" and hud._botoes_tec.has(no_com_libera):
		var botao_no: Button = hud._botoes_tec[no_com_libera]
		for filho in botao_no.get_children():
			var rotulo_no := filho as Label
			if rotulo_no != null:
				texto_do_no += rotulo_no.text + " "
	_ok_print(texto_do_no.contains("Libera: "),
		"o no da tecnologia escreve o que ela destrava")

	# 3. T fecha a tela.
	_tecla_do_teste(KEY_T)
	await get_tree().process_frame
	_ok_print(not hud.tecnologia_em_exibicao(), "a tecla T fecha a tela de tecnologia")

	# 4. Esc fecha a tela antes de mexer na seleção.
	var unidade_da_prova := -1
	for uni in jogo.unidades:
		if int(uni.dono) == DONO_HUMANO:
			unidade_da_prova = int(uni.id)
			break
	if unidade_da_prova >= 0:
		_select(unidade_da_prova)
	_tecla_do_teste(KEY_T)
	await get_tree().process_frame
	_tecla_do_teste(KEY_ESCAPE)
	await get_tree().process_frame
	_ok_print(not hud.tecnologia_em_exibicao() and selecionada == unidade_da_prova,
		"Esc fecha a tela de tecnologia antes de limpar a seleção")
	_select(-1)

	# 5. As duas sobreposições nunca ficam abertas juntas.
	var cidade_da_prova := {"id": 1, "nome": "Cidade da prova", "dono": 0, "pop": 1,
		"tile": Vector2i(0, 0), "producao": 1, "fila": "", "progresso": 0,
		"custo": 0, "turnos_restantes": 0, "opcoes": []}
	hud.mostrar_cidade(cidade_da_prova)
	_tecla_do_teste(KEY_T)
	await get_tree().process_frame
	_ok_print(hud.tecnologia_em_exibicao() and hud.cidade_em_exibicao() < 0,
		"abrir a tela de tecnologia fecha o painel da cidade")
	hud.mostrar_cidade(cidade_da_prova)
	_ok_print(not hud.tecnologia_em_exibicao() and hud.cidade_em_exibicao() == 1,
		"abrir o painel da cidade fecha a tela de tecnologia")
	hud.esconder_cidade()
	hud.esconder_tecnologia()

	# Reabre para as provas dos nós.
	_tecla_do_teste(KEY_T)
	await get_tree().process_frame

	# 6. Nó concluído: o texto e o estado vêm da simulação.
	var estado: Dictionary = jogo.estado_pesquisa(DONO_HUMANO)
	var bruto_concluidas = estado.get("concluidas", [])
	var concluidas: Array = bruto_concluidas if bruto_concluidas is Array else []
	if concluidas.is_empty():
		# Partida curta pode não ter concluído nada: conclui uma tecnologia só para a
		# prova do desenho. O R do fim do autoteste apaga o estado forjado.
		var atual_forjado := String(estado.get("atual", ""))
		for chave in jogo.tecnologias.keys():
			if String(chave) != atual_forjado:
				concluidas.append(String(chave))
				break
		_atualizar_tela_tecnologia()
	_ok_print(not concluidas.is_empty(), "há tecnologia concluída para a prova do nó")
	if not concluidas.is_empty():
		var concluida := String(concluidas[0])
		_ok_print(hud.estado_do_no(concluida) == "concluida"
			and hud.texto_do_no(concluida).contains("Concluída"),
			"o nó concluído escreve Concluída")

	# 7. Nó bloqueado: o clique não muda a pesquisa e o aviso diz o que falta.
	var bloqueada := ""
	for chave in hud._botoes_tec.keys():
		if hud.estado_do_no(String(chave)) == "bloqueada":
			bloqueada = String(chave)
			break
	_ok_print(bloqueada != "", "há tecnologia bloqueada para a prova do clique")
	if bloqueada != "":
		_ok_print(hud.texto_do_no(bloqueada).contains("Falta"),
			"o nó bloqueado escreve o pré-requisito que falta")
		var atual_bloqueio := String(jogo.estado_pesquisa(DONO_HUMANO).get("atual", ""))
		hud._botoes_tec[bloqueada].pressed.emit()
		_ok_print(String(jogo.estado_pesquisa(DONO_HUMANO).get("atual", "")) == atual_bloqueio
			and _ultimo_aviso(pilha).contains("Falta concluir"),
			"clique no nó bloqueado não muda a pesquisa e avisa o que falta")
	else:
		_ok_print(false, "o nó bloqueado escreve o pré-requisito que falta")
		_ok_print(false, "clique no nó bloqueado não muda a pesquisa e avisa o que falta")

	# 8. Nó disponível: o clique passa pelo comando da simulação.
	var atual_agora := String(jogo.estado_pesquisa(DONO_HUMANO).get("atual", ""))
	var alvo := ""
	for bruto_id in jogo.disponiveis(DONO_HUMANO):
		if String(bruto_id) != atual_agora:
			alvo = String(bruto_id)
			break
	_ok_print(alvo != "", "há tecnologia disponível para a prova do clique")
	if alvo != "":
		# Acumulado zerado: o clique é escolha limpa, não troca a confirmar.
		estado.acumulado = 0
		_atualizar_tela_tecnologia()
		hud._botoes_tec[alvo].pressed.emit()
		var depois: Dictionary = jogo.estado_pesquisa(DONO_HUMANO)
		_ok_print(String(depois.get("atual", "")) == alvo and int(depois.get("acumulado", 0)) == 0,
			"clicar num nó disponível emite o comando e a simulação pesquisa a tecnologia")
	else:
		_ok_print(false, "clicar num nó disponível emite o comando e a simulação pesquisa a tecnologia")

	# 9. Troca com acumulado: o primeiro clique pergunta, o segundo troca.
	var atual_troca := String(jogo.estado_pesquisa(DONO_HUMANO).get("atual", ""))
	var alternativa := ""
	for bruto_id in jogo.disponiveis(DONO_HUMANO):
		if String(bruto_id) != atual_troca:
			alternativa = String(bruto_id)
			break
	if alternativa == "" and not jogo.disponiveis(DONO_HUMANO).is_empty():
		# Sem segunda opção disponível, a troca é de "nada" para a única tecnologia.
		estado.atual = ""
		alternativa = String(jogo.disponiveis(DONO_HUMANO)[0])
	_ok_print(alternativa != "", "há tecnologia para a prova da confirmação de troca")
	if alternativa != "":
		estado.acumulado = 30
		_atualizar_tela_tecnologia()
		hud._botoes_tec[alternativa].pressed.emit()
		_ok_print(String(jogo.estado_pesquisa(DONO_HUMANO).get("atual", "")) != alternativa
			and _ultimo_aviso(pilha).contains("clique de novo"),
			"trocar com acumulado pede confirmação em vez de zerar calado")
		hud._botoes_tec[alternativa].pressed.emit()
		var confirmado: Dictionary = jogo.estado_pesquisa(DONO_HUMANO)
		_ok_print(String(confirmado.get("atual", "")) == alternativa
			and int(confirmado.get("acumulado", 0)) == 0,
			"o segundo clique no mesmo nó troca a pesquisa e zera o acumulado")
	else:
		_ok_print(false, "trocar com acumulado pede confirmação em vez de zerar calado")
		_ok_print(false, "o segundo clique no mesmo nó troca a pesquisa e zera o acumulado")

	# 10. Rodapé: concluídas sobre o total de tecnologias do arquivo.
	var bruto_feitas = jogo.estado_pesquisa(DONO_HUMANO).get("concluidas", [])
	var feitas: Array = bruto_feitas if bruto_feitas is Array else []
	_ok_print(hud._lbl_tec_rodape.text == "%d de %d concluídas" % [feitas.size(), total_tecnologias],
		"o rodapé mostra as concluídas sobre o total de tecnologias")

	# 11. O botão do rodapé devolve a escolha para a simulação.
	_ok_print(hud._btn_tec_auto != null
		and hud._btn_tec_auto.text == "Voltar à pesquisa automática",
		"o botão do rodapé tem o texto de voltar à pesquisa automática")
	hud._btn_tec_auto.pressed.emit()
	_ok_print(String(jogo.estado_pesquisa(DONO_HUMANO).get("atual", "")) == "",
		"o botão volta à pesquisa automática e limpa a escolha")

	# 12. No turno seguinte a simulação escolhe sozinha de novo.
	var turno_antes_do_auto: int = jogo.turno
	_next_turn()
	var escolhida := String(jogo.estado_pesquisa(DONO_HUMANO).get("atual", ""))
	var mais_barata := ""
	for bruto_id in jogo.disponiveis(DONO_HUMANO):
		var candidata := String(bruto_id)
		if mais_barata == "" or jogo.custo_pesquisa(candidata) < jogo.custo_pesquisa(mais_barata):
			mais_barata = candidata
	_ok_print(jogo.turno == turno_antes_do_auto + 1 and escolhida != "" and escolhida == mais_barata,
		"o turno seguinte volta a escolher a pesquisa automática mais barata")

	# 13. Com a animação em andamento o clique avisa em vez de calar.
	var atual_pausado := String(jogo.estado_pesquisa(DONO_HUMANO).get("atual", ""))
	var chave_pausada := ""
	if not hud._botoes_tec.is_empty():
		chave_pausada = String(hud._botoes_tec.keys()[0])
	busy = true
	if chave_pausada != "":
		hud._botoes_tec[chave_pausada].pressed.emit()
	_ok_print(_ultimo_aviso(pilha).contains("em andamento")
		and String(jogo.estado_pesquisa(DONO_HUMANO).get("atual", "")) == atual_pausado,
		"clique com o turno em andamento avisa e não muda a pesquisa")
	busy = false

	# 14. Com a partida encerrada o clique avisa em vez de calar.
	partida_encerrada = true
	if chave_pausada != "":
		hud._botoes_tec[chave_pausada].pressed.emit()
	_ok_print(_ultimo_aviso(pilha).contains("A partida acabou")
		and String(jogo.estado_pesquisa(DONO_HUMANO).get("atual", "")) == atual_pausado,
		"clique com a partida encerrada avisa e não muda a pesquisa")

	# 15. T e Esc continuam valendo com a partida encerrada.
	_tecla_do_teste(KEY_ESCAPE)
	await get_tree().process_frame
	_ok_print(not hud.tecnologia_em_exibicao(),
		"Esc fecha a tela de tecnologia na partida encerrada")
	_tecla_do_teste(KEY_T)
	await get_tree().process_frame
	_ok_print(hud.tecnologia_em_exibicao(),
		"T abre a tela de tecnologia na partida encerrada")

	partida_encerrada = false
	_tec_confirmacao = ""
	busy = false
	_fechar_tecnologia()
	_select(-1)


func _autotest_diplomacia() -> void:
	# Prova a tela pela mesma porta do jogador: tecla de verdade, clique de verdade e o
	# aviso que aparece na pilha. Guarda ouro e relação no começo e devolve no fim, para
	# não contaminar as provas que vêm depois.
	var pilha: VBoxContainer = hud._pilha_avisos
	if pilha == null:
		_ok_print(false, "a pilha de avisos existe para as provas da diplomacia")
		return
	var ouro_antes := int(jogo.jogadores[DONO_HUMANO].get("ouro", 0))
	var relacao_antes: Dictionary = jogo.relacao.duplicate(true)
	var turno_antes: int = jogo.turno

	# A relação desta partida chega aqui marcada pelo combate das provas anteriores. A tela
	# se prova sobre uma relação limpa, com memória positiva conhecida, para cada prova
	# saber o que devia aparecer em vez de adivinhar o histórico.
	jogo.relacao = DiplomaciaScript.nova_relacao(String(jogo.lider().get("id", "")), jogo.turno)
	DiplomaciaScript.registrar(jogo.relacao, "tratado_aberto", 40, jogo.turno,
		"Assinou tratado com você.")
	jogo.jogadores[DONO_HUMANO].ouro = maxi(ouro_antes, 100)

	# 1. D abre a tela com o líder desta partida: nome, título, opinião com número e a
	# palavra da faixa (quem não distingue cor lê a mesma informação).
	_tecla_do_teste(KEY_D)
	await get_tree().process_frame
	_ok_print(hud.diplomacia_em_exibicao(), "D abre a tela de diplomacia")
	var lider: Dictionary = jogo.lider()
	var nome_do_lider := String(lider.get("nome", ""))
	var texto_lider: String = hud.texto_do_lider()
	_ok_print(nome_do_lider != "" and texto_lider.contains(nome_do_lider)
		and texto_lider.contains(String(lider.get("titulo", ""))),
		"a tela mostra o nome e o título do líder")
	# A opinião que a tela mostra é a avaliada pela simulação, não o campo cru da relação:
	# a prova confere contra a mesma visão que a tela recebeu.
	var visao: Dictionary = jogo.visao_diplomacia()
	var texto_opiniao: String = hud.texto_da_opiniao()
	var opiniao_esperada := "Opinião: %d de 100 (%s)" % [int(visao.get("opiniao", 0)),
		String(visao.get("faixa", ""))]
	_ok_print(texto_opiniao == opiniao_esperada,
		"a opinião aparece como número e com a palavra da faixa, não só a cor")

	# 2. As seis ações estão na tela, cada uma com nome e com o motivo escrito.
	var nomes_na_tela: Array[String] = []
	for acao in DiplomaciaScript.ACOES:
		var botao: Button = hud.botao_diplomacia(acao)
		var motivo: String = hud.motivo_do_botao_diplomacia(acao)
		if botao != null and botao.text != "" and motivo != "":
			nomes_na_tela.append(acao)
	_ok_print(nomes_na_tela.size() == DiplomaciaScript.ACOES.size(),
		"as seis ações aparecem com nome e com motivo escrito")
	_ok_print(hud.estado_do_botao_diplomacia(DiplomaciaScript.DENUNCIA) == "recusada"
		and hud.motivo_do_botao_diplomacia(DiplomaciaScript.DENUNCIA).contains("tratado"),
		"sem tratado, denunciar fica recusado e diz por quê")

	# 3. Uma sobreposição por vez: a tela de tecnologia fecha a diplomacia e o painel da
	# cidade também.
	_tecla_do_teste(KEY_T)
	await get_tree().process_frame
	_ok_print(not hud.diplomacia_em_exibicao() and hud.tecnologia_em_exibicao(),
		"abrir a tela de tecnologia fecha a diplomacia")
	_tecla_do_teste(KEY_D)
	await get_tree().process_frame
	_ok_print(hud.diplomacia_em_exibicao() and not hud.tecnologia_em_exibicao(),
		"abrir a diplomacia fecha a tela de tecnologia")
	if not jogo.cidades.is_empty():
		hud.mostrar_cidade(jogo.cidade_detalhe(int(jogo.cidades[0].get("id", -1))))
		_ok_print(not hud.diplomacia_em_exibicao() and hud.cidade_em_exibicao() >= 0,
			"abrir o painel da cidade fecha a diplomacia")
		hud.esconder_cidade()
	_tecla_do_teste(KEY_D)
	await get_tree().process_frame

	# 4. A promessa proposta aparece escrita, para o botão de aceitar ter contexto.
	_ok_print(hud.texto_da_promessa().contains("Ele pede:"),
		"a tela escreve a promessa que ele propõe")

	# 5. Propor tratado passa pela simulação: o tratado fica ativo, o ouro cai o custo e
	# o aviso sai na tela da própria sobreposição.
	var custo_tratado := int(DiplomaciaScript.CUSTO_DO_TRATADO)
	var ouro_do_tratado := int(jogo.jogadores[DONO_HUMANO].get("ouro", 0))
	var botao_tratado: Button = hud.botao_diplomacia(DiplomaciaScript.TRATADO)
	_ok_print(botao_tratado != null and not botao_tratado.disabled,
		"com a relação limpa e ouro, propor tratado fica liberado")
	if botao_tratado != null and not botao_tratado.disabled:
		botao_tratado.pressed.emit()
	await get_tree().process_frame
	_ok_print(bool(jogo.relacao.get("tratado", {}).get("ativo", false)),
		"o clique em propor tratado assina o tratado na simulação")
	_ok_print(int(jogo.jogadores[DONO_HUMANO].get("ouro", 0)) == ouro_do_tratado - custo_tratado,
		"o tratado cobra o custo em ouro")
	_ok_print(hud.texto_do_aviso_da_diplomacia() != "",
		"a resposta do clique aparece no aviso da própria tela")
	_ok_print(hud.texto_do_tratado().contains("em vigor"),
		"a tela passa a dizer que o tratado está em vigor")
	_ok_print(hud.estado_do_botao_diplomacia(DiplomaciaScript.DENUNCIA) == "ok",
		"com tratado, denunciar fica liberado")
	_ok_print(hud.estado_do_botao_diplomacia(DiplomaciaScript.TRATADO) == "recusada",
		"e propor tratado de novo fica recusado")

	# 6. Pagar tributo entra na memória da relação, e a tela mostra o motivo com o turno.
	var ouro_do_tributo := int(jogo.jogadores[DONO_HUMANO].get("ouro", 0))
	var botao_tributo: Button = hud.botao_diplomacia(DiplomaciaScript.TRIBUTO)
	_ok_print(botao_tributo != null and not botao_tributo.disabled,
		"pagar tributo fica liberado com ouro no bolso")
	if botao_tributo != null and not botao_tributo.disabled:
		botao_tributo.pressed.emit()
		await get_tree().process_frame
	var achou_tributo := false
	for i in hud.motivos_na_tela():
		var linha: String = hud.texto_do_motivo(i)
		if linha.contains("tributo") and linha.contains("Turno"):
			achou_tributo = true
	_ok_print(achou_tributo, "o tributo vira motivo na memória, escrito com o turno")
	_ok_print(int(jogo.jogadores[DONO_HUMANO].get("ouro", 0))
		== ouro_do_tributo - int(DiplomaciaScript.CUSTO_DO_TRIBUTO),
		"e o tributo sai do ouro do jogador")

	# 7. Sem ouro o botão fica recusado e o motivo na tela fala em ouro: nada é cobrado.
	jogo.jogadores[DONO_HUMANO].ouro = 0
	jogo.relacao["ultimo_tributo"] = 0
	_atualizar_tela_diplomacia()
	await get_tree().process_frame
	_ok_print(hud.estado_do_botao_diplomacia(DiplomaciaScript.TRIBUTO) == "recusada"
		and hud.motivo_do_botao_diplomacia(DiplomaciaScript.TRIBUTO).contains("ouro"),
		"sem ouro, o tributo fica recusado e o motivo na tela fala em ouro")

	# 8. Com o turno em andamento o clique avisa e não muda a relação.
	busy = true
	var botao_prometer: Button = hud.botao_diplomacia(DiplomaciaScript.PROMETER)
	if botao_prometer != null:
		botao_prometer.pressed.emit()
	await get_tree().process_frame
	_ok_print(_ultimo_aviso(pilha).contains("em andamento")
		and jogo.relacao.get("promessa", {}).is_empty(),
		"clique com o turno em andamento avisa e não aceita a promessa")
	busy = false

	# 9. Com a partida encerrada a tela continua abrindo e fechando, mas agir só avisa.
	partida_encerrada = true
	_tecla_do_teste(KEY_ESCAPE)
	await get_tree().process_frame
	_ok_print(not hud.diplomacia_em_exibicao(), "Esc fecha a diplomacia")
	_tecla_do_teste(KEY_D)
	await get_tree().process_frame
	_ok_print(hud.diplomacia_em_exibicao(), "D abre a diplomacia na partida encerrada")
	var botao_prometer_fim: Button = hud.botao_diplomacia(DiplomaciaScript.PROMETER)
	if botao_prometer_fim != null:
		botao_prometer_fim.pressed.emit()
	await get_tree().process_frame
	_ok_print(_ultimo_aviso(pilha).contains("A partida acabou"),
		"clique com a partida encerrada avisa e não age")
	partida_encerrada = false

	# Devolve o estado que as provas seguintes esperam.
	jogo.relacao = relacao_antes
	jogo.jogadores[DONO_HUMANO].ouro = ouro_antes
	jogo.turno = turno_antes
	_fechar_diplomacia()


class SimSemCidade:
	# Stub de simulação para a prova do C sem detalhe: acha a cidade pelo tile e devolve
	# detalhe vazio. Só a prova usa; a partida nunca roda com ele.

	func unidade_por_id(_id: int) -> Dictionary:
		return {}

	func cidade_no_tile(p: Vector2i) -> Dictionary:
		return {"id": 424242, "tile": p}

	func cidade_detalhe(_id: int) -> Dictionary:
		return {}


func _tecla_do_teste(codigo: Key) -> void:
	# Mesma rota do teclado do jogo: o evento entra pelo _unhandled_input.
	var evento := InputEventKey.new()
	evento.keycode = codigo
	evento.pressed = true
	Input.parse_input_event(evento)


func _texto_da_lista_cidade(lista: VBoxContainer) -> String:
	# Junta o texto que a lista de produção está desenhando, para a prova ler a tela.
	var texto := ""
	if lista == null:
		return texto
	for filho in lista.get_children():
		var linha: Node = filho
		for neto in linha.get_children():
			var rotulo := neto as Label
			if rotulo != null:
				texto += rotulo.text + " "
	return texto


func _autotest_casa() -> void:
	# Painel da casa: a tecla I, o rendimento que ele escreve, o botão que manda a
	# compra pela simulação e a exclusão mútua com o painel da cidade.
	if hud == null or jogo.cidades.is_empty():
		_ok_print(false, "há cidade para as provas do painel da casa")
		return
	hud.esconder_cidade()
	hud.esconder_tecnologia()
	hud.esconder_casa()
	# Sem janela o mouse fica parado no canto e _update_hover desfaria a casa escolhida
	# pela prova antes da tecla chegar.
	hover_travado = true

	var cidade_jogador := -1
	for c in jogo.cidades:
		if int(c.dono) == 0:
			cidade_jogador = int(c.id)
			break
	_ok_print(cidade_jogador >= 0, "há cidade do jogador para o painel da casa")
	if cidade_jogador < 0:
		hover_travado = false
		return

	var centro: Vector2i = jogo.cidade_por_id(cidade_jogador).tile
	hovered = centro
	_tecla_do_teste(KEY_I)
	await get_tree().process_frame
	_ok_print(hud.casa_em_exibicao() == centro, "I abre o painel da casa sob o ponteiro")
	_ok_print(hud._lbl_casa_titulo.text == "Casa %d, %d" % [centro.x, centro.y],
		"o painel escreve a casa aberta no título")
	var dados_centro: Dictionary = jogo.dados_da_casa(centro, 0)
	var renda: Dictionary = dados_centro.get("rendimento", {})
	var chaves := ["comida", "producao", "ouro", "ciencia", "cultura"]
	var renda_certa := true
	for i in range(chaves.size()):
		if hud._lbl_casa_renda[i].text != "+%d" % int(renda.get(chaves[i], 0)):
			renda_certa = false
	_ok_print(renda_certa, "as cinco linhas do painel são o rendimento da casa")
	_ok_print(hud._lbl_casa_dono.text.contains(String(jogo.cidade_por_id(cidade_jogador).nome)),
		"o painel diz de que cidade é a casa")
	_tecla_do_teste(KEY_I)
	await get_tree().process_frame
	_ok_print(hud.casa_em_exibicao() == Vector2i(-1, -1), "I de novo fecha o painel da casa")
	_tecla_do_teste(KEY_I)
	await get_tree().process_frame
	_tecla_do_teste(KEY_ESCAPE)
	await get_tree().process_frame
	_ok_print(hud.casa_em_exibicao() == Vector2i(-1, -1), "Esc fecha o painel da casa")

	# Uma casa livre encostada na cidade, achada pelo painel: sem botão de compra
	# escondido, o jogador tem de ver o preço e o botão habilitado.
	var alvo_livre := Vector2i(-1, -1)
	for casa_bruta in jogo.tiles_da_cidade(cidade_jogador):
		var casa: Vector2i = casa_bruta
		for vizinha_bruta in jogo.mapa.vizinhos(casa):
			var vizinha: Vector2i = vizinha_bruta
			if jogo.cidade_do_tile(vizinha) >= 0:
				continue
			var dados_vizinha: Dictionary = jogo.dados_da_casa(vizinha, 0)
			if bool(dados_vizinha.get("pode_comprar", false)) or int(dados_vizinha.get("preco", 0)) > 0:
				alvo_livre = vizinha
				break
		if alvo_livre.x >= 0:
			break
	_ok_print(alvo_livre.x >= 0, "há casa livre encostada na cidade para a prova de compra")
	if alvo_livre.x >= 0:
		# Ouro suficiente para a prova não depender do turno em que o teste caiu.
		jogo.jogador(0).ouro = 500
		hovered = alvo_livre
		_tecla_do_teste(KEY_I)
		await get_tree().process_frame
		var dados_alvo: Dictionary = jogo.dados_da_casa(alvo_livre, 0)
		var preco := int(dados_alvo.get("preco", 0))
		_ok_print(hud._btn_comprar_casa.visible and not hud._btn_comprar_casa.disabled
			and hud._btn_comprar_casa.text.contains(str(preco)),
			"o painel mostra o botão de compra com o preço da casa")
		var ouro_antes := int(jogo.jogador(0).ouro)
		# O clique passa pelo sinal do botão, não por chamada direta à simulação.
		hud._btn_comprar_casa.emit_signal("pressed")
		await get_tree().process_frame
		_ok_print(jogo.cidade_do_tile(alvo_livre) == cidade_jogador,
			"o botão do painel compra a casa pela simulação")
		_ok_print(int(jogo.jogador(0).ouro) == ouro_antes - preco,
			"a compra pelo painel cobra o preço do ouro")
		_ok_print(hud._lbl_casa_dono.text.contains(String(jogo.cidade_por_id(cidade_jogador).nome)),
			"o painel repinta a casa já com o nome da cidade depois da compra")
		_ok_print(not hud._btn_comprar_casa.visible,
			"casa comprada não oferece mais o botão de compra")

	# Casa livre sem cidade encostada: o botão continua na tela, apagado, com o motivo.
	var longe := Vector2i(-1, -1)
	var vazio: Vector2i = jogo.cidades[0].tile
	for passo in range(1, 40):
		var tentativa := Vector2i(vazio.x + passo, vazio.y)
		if not jogo.mapa.existe(tentativa):
			continue
		var dados_longe: Dictionary = jogo.dados_da_casa(tentativa, 0)
		if int(dados_longe.get("preco", 0)) == 0 and int(dados_longe.get("dono", -1)) < 0 \
			and String(dados_longe.get("motivo", "")) != "":
			longe = tentativa
			break
	if longe.x >= 0:
		hovered = longe
		_tecla_do_teste(KEY_I)
		await get_tree().process_frame
		_ok_print(hud._btn_comprar_casa.visible and hud._btn_comprar_casa.disabled
			and hud._lbl_casa_motivo.text != "",
			"casa sem cidade encostada mantém o botão na tela com o motivo")
		_tecla_do_teste(KEY_I)
		await get_tree().process_frame

	# Exclusão mútua: abrir a cidade fecha o painel da casa e o contrário também.
	hovered = centro
	hud.mostrar_casa(jogo.dados_da_casa(centro, 0))
	hud.mostrar_cidade(jogo.cidade_detalhe(cidade_jogador))
	_ok_print(hud.cidade_em_exibicao() == cidade_jogador and hud.casa_em_exibicao().x < 0,
		"abrir a cidade fecha o painel da casa")
	hovered = centro
	_tecla_do_teste(KEY_I)
	await get_tree().process_frame
	_ok_print(hud.casa_em_exibicao() == centro and hud.cidade_em_exibicao() < 0,
		"abrir o painel da casa fecha o painel da cidade")
	hud.esconder_casa()
	hovered = Vector2i(-1, -1)
	hover_travado = false


func _autotest_fronteira() -> void:
	# A fronteira é malha desenhada, não texto: a prova lê o MeshInstance3D do mapa.
	if fronteira == null or grid == null:
		_ok_print(false, "a fronteira foi montada na cena")
		return
	_atualizar_fronteira(true)
	# A malha usa o mapa conhecido inteiro, com -1 nas casas sem dono, para a borda
	# externa do território aparecer: a prova monta o mesmo dicionário.
	var posses: Dictionary = fronteira.posses_do_jogo(jogo)
	for chave in grid.tiles.keys():
		if not posses.has(chave):
			posses[chave] = -1
	var arestas: Array = fronteira.arestas_de_fronteira(posses)
	_ok_print(not arestas.is_empty(), "há aresta de fronteira entre casas de donos diferentes")
	var malha: ArrayMesh = null
	var no_da_malha := grid.get_node_or_null("Fronteira") as MeshInstance3D
	if no_da_malha != null:
		malha = no_da_malha.mesh as ArrayMesh
	if malha == null:
		# O nó pode ter outro nome se o módulo mudar: procura o primeiro MeshInstance3D
		# filho da grade que tenha superfície desenhada e material de vértice.
		for filho in grid.get_children():
			var mi := filho as MeshInstance3D
			if mi != null and mi.mesh is ArrayMesh and mi.mesh.get_surface_count() > 0:
				malha = mi.mesh as ArrayMesh
				break
	_ok_print(malha != null and malha.get_surface_count() > 0,
		"a malha da fronteira tem superfície para desenhar")
	if malha == null:
		return
	var vertices: int = malha.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size()
	_ok_print(vertices > 0 and vertices % 6 == 0,
		"cada aresta da fronteira gasta seis vértices")
	_ok_print(vertices == arestas.size() * 6,
		"a malha desenha uma aresta por aresta de fronteira")
	# Comprar uma casa muda a fronteira e a malha precisa ser refeita na hora.
	var cidade_jogador := -1
	for c in jogo.cidades:
		if int(c.dono) == 0:
			cidade_jogador = int(c.id)
			break
	var comprou := false
	if cidade_jogador >= 0:
		var centro: Vector2i = jogo.cidade_por_id(cidade_jogador).tile
		for casa_bruta in jogo.tiles_da_cidade(cidade_jogador):
			var casa: Vector2i = casa_bruta
			for vizinha_bruta in jogo.mapa.vizinhos(casa):
				var vizinha: Vector2i = vizinha_bruta
				if jogo.cidade_do_tile(vizinha) >= 0:
					continue
				jogo.jogador(0).ouro = 500
				if bool(jogo.dados_da_casa(vizinha, 0).get("pode_comprar", false)):
					comprou = bool(jogo.executar({"tipo": "comprar_tile",
						"cidade": cidade_jogador, "alvo": vizinha, "jogador": 0}).get("ok", false))
					break
			if comprou:
				break
		_ok_print(comprou, "a prova de fronteira consegue comprar uma casa")
		if comprou:
			_atualizar_fronteira()
			var depois: int = 0
			if no_da_malha != null and no_da_malha.mesh != null:
				var m2 := no_da_malha.mesh as ArrayMesh
				if m2 != null and m2.get_surface_count() > 0:
					depois = m2.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size()
			_ok_print(depois != vertices,
				"comprar uma casa reconstrói a malha da fronteira")
			# Segundo update sem mudança não refaz nada: a digital segura a reconstrução.
			var digital_antes := _fronteira_digital
			_atualizar_fronteira()
			_ok_print(_fronteira_digital == digital_antes,
				"sem mudança de posse a fronteira não é reconstruída")
	# Sem território nenhum a malha fica vazia e o nó invisível, em vez de desenhar lixo.
	if no_da_malha != null and jogo.cidades.size() > 0:
		var guardadas := []
		for c in jogo.cidades:
			var cidade: Dictionary = c
			guardadas.append(cidade.get("tiles", []).duplicate())
			cidade.tiles = []
		_atualizar_fronteira(true)
		_ok_print(not no_da_malha.visible or no_da_malha.mesh == null
			or no_da_malha.mesh.get_surface_count() == 0,
			"sem território a fronteira some do mapa")
		for i in range(jogo.cidades.size()):
			jogo.cidades[i].tiles = guardadas[i]
		_atualizar_fronteira(true)
		_ok_print(no_da_malha.visible, "com o território de volta a fronteira reaparece")


func _autotest_nevoa() -> void:
	# A névoa é tinta desenhada, não texto: a prova lê a contagem por estado, o material, a
	# malha e o que cada peça do rival faz na tela.
	if nevoa == null or grid == null:
		_ok_print(false, "a névoa foi montada na cena")
		return
	sem_nevoa = false
	_nevoa_digital = ""
	_cenario_digital = ""
	_sincronizar_pecas()

	var total := 0
	for linha in range(int(jogo.mapa.altura)):
		for coluna in range(int(jogo.mapa.largura)):
			if jogo.mapa.existe(Vector2i(coluna, linha)):
				total += 1
	var quantos_nos := 0
	for filho in grid.get_children():
		if String(filho.name) == "Nevoa":
			quantos_nos += 1
	_ok_print(quantos_nos == 1, "a cena tem uma camada de névoa só, mesmo depois de várias sincronizações")
	var no_da_nevoa := grid.get_node_or_null("Nevoa") as MultiMeshInstance3D
	_ok_print(no_da_nevoa != null, "a camada da névoa é um nó MultiMeshInstance3D")

	var tinta: Dictionary = nevoa.contar_por_tinta()
	var visiveis: int = jogo.casas_visiveis(DONO_HUMANO)
	var exploradas: int = jogo.casas_exploradas(DONO_HUMANO)
	_ok_print(total > 0 and int(tinta["desconhecida"]) + int(tinta["explorada"])
		+ int(tinta["visivel"]) == total, "toda casa do mapa tem um estado de névoa")
	_ok_print(int(tinta["visivel"]) == visiveis, "a casa em visão não recebe tinta")
	_ok_print(int(tinta["explorada"]) == exploradas - visiveis,
		"a tinta escura cobre o já visto que não está em visão")
	_ok_print(int(tinta["desconhecida"]) == total - exploradas,
		"a tinta de cobertura cobre o resto do mapa")
	_ok_print(int(tinta["desconhecida"]) > 0, "boa parte do mapa começa desconhecida")
	_ok_print(exploradas >= visiveis, "o já explorado contém tudo que está em visão")

	if no_da_nevoa != null:
		_ok_print(no_da_nevoa.multimesh != null
			and no_da_nevoa.multimesh.instance_count == total - visiveis,
			"o nó desenha uma instância por casa sem visão")
		_ok_print(no_da_nevoa.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
			"a névoa não projeta sombra")
	var mat: StandardMaterial3D = nevoa.material()
	_ok_print(mat.blend_mode == BaseMaterial3D.BLEND_MODE_MUL,
		"a tinta multiplica a cor do terreno em vez de cobrir")
	_ok_print(mat.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED,
		"a névoa não recebe luz do sol")
	_ok_print(mat.vertex_color_use_as_albedo, "a cor de cada casa vem do vértice")

	var malha: ArrayMesh = nevoa.malha_do_hex()
	var arrays := malha.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	_ok_print(vertices.size() == 7 and indices.size() == 18,
		"o hexágono da névoa gasta seis triângulos e sete vértices")
	var maior := 0.0
	for v in vertices:
		maior = maxf(maior, Vector2(v.x, v.z).length())
	_ok_print(is_equal_approx(maior, NevoaScript.R * NevoaScript.SOBRA),
		"o hexágono da névoa passa um pouco da casa, sem abrir risco entre elas")

	# Cada peça do rival só aparece quando a visão do jogador alcança a casa dela. A prova não
	# cria peça nenhuma: confere o que já está na cena contra a regra da simulação.
	var rival_escondido := 0
	var rival_na_tela := 0
	var jogador_na_tela := 0
	var fora_da_regra := 0
	for u in jogo.unidades:
		var id := int(u.id)
		if not unidades_view.has(id):
			continue
		var deveria: bool = int(u.dono) == DONO_HUMANO or jogo.visivel_para(DONO_HUMANO, u.tile)
		if bool(unidades_view[id].visible) != deveria:
			fora_da_regra += 1
		if int(u.dono) == DONO_HUMANO:
			if unidades_view[id].visible:
				jogador_na_tela += 1
			continue
		if bool(unidades_view[id].visible):
			rival_na_tela += 1
		else:
			rival_escondido += 1
	for c in jogo.cidades:
		var id := int(c.id)
		if not cidades_view.has(id):
			continue
		var deveria: bool = int(c.dono) == DONO_HUMANO or jogo.visivel_para(DONO_HUMANO, c.tile)
		if bool(cidades_view[id].visible) != deveria:
			fora_da_regra += 1
		if int(c.dono) == DONO_HUMANO:
			if cidades_view[id].visible:
				jogador_na_tela += 1
			continue
		if bool(cidades_view[id].visible):
			rival_na_tela += 1
		else:
			rival_escondido += 1
	_ok_print(fora_da_regra == 0, "toda peça na tela segue a regra da visão")
	_ok_print(jogador_na_tela > 0, "a peça do jogador nunca some por causa da névoa")
	_ok_print(rival_escondido > 0, "há peça do rival escondida pela névoa")
	print("névoa: rival escondido=", rival_escondido, " na tela=", rival_na_tela,
		" jogador=", jogador_na_tela)

	# Andar muda a tinta na hora, e o que a unidade deixou de enxergar continua explorado.
	var centro := Vector2i(-1, -1)
	for c in jogo.cidades:
		if int(c.dono) == DONO_HUMANO:
			centro = c.tile
			break
	var exploradas_antes: int = jogo.casas_exploradas(DONO_HUMANO)
	var digital_antes := _nevoa_digital
	if centro.x >= 0 and _andar_para_longe_do_centro(centro):
		_sincronizar_pecas()
		_ok_print(_nevoa_digital != digital_antes, "andar com a unidade refaz a névoa na hora")
		_ok_print(jogo.casas_exploradas(DONO_HUMANO) >= exploradas_antes,
			"o mapa já visto nunca encolhe depois de andar")
		var depois: int = jogo.casas_exploradas(DONO_HUMANO)
		var ainda: int = nevoa.contar_por_tinta()["explorada"]
		_ok_print(ainda == depois - jogo.casas_visiveis(DONO_HUMANO),
			"a tinta escura acompanha a casa que saiu de visão")
	else:
		_ok_print(false, "a prova da névoa consegue andar com a unidade")

	# Casa ainda coberta não responde: nem painel da casa, nem painel de cidade do rival.
	var coberta := Vector2i(-1, -1)
	for linha in range(int(jogo.mapa.altura)):
		for coluna in range(int(jogo.mapa.largura)):
			var p := Vector2i(coluna, linha)
			if jogo.mapa.existe(p) and not jogo.explorado_por(DONO_HUMANO, p):
				coberta = p
				break
		if coberta.x >= 0:
			break
	_ok_print(coberta.x >= 0, "há casa não explorada para a prova do que ela esconde")
	if coberta.x >= 0:
		_ok_print(not _casa_mostravel(coberta), "casa não explorada não é mostrável")
		if hud != null:
			hud.esconder_casa()
			hovered = coberta
			_alternar_casa()
			_ok_print(hud.casa_em_exibicao().x < 0
				and _ultimo_aviso(hud._pilha_avisos).contains("ainda não foi explorada"),
				"I em casa não explorada avisa em vez de mostrar o terreno")
			_select(-1)
			_click_select()
			_ok_print(selecionada < 0 and hud.cidade_em_exibicao() < 0,
				"clique em casa não explorada não abre painel nem seleciona peça escondida")

	# A fronteira do rival não atravessa a névoa: com o conjunto das exploradas, a malha
	# não guarda nenhuma casa fora dele.
	var posses_prova: Dictionary = fronteira.posses_do_jogo(jogo)
	var mapa_filtrado: Dictionary = fronteira._com_mapa(posses_prova, grid,
		jogo.explorado_do_jogador)
	var fora := 0
	for chave in mapa_filtrado.keys():
		var casa_filtrada: Vector2i = chave
		if not jogo.explorado_por(DONO_HUMANO, casa_filtrada):
			fora += 1
	_ok_print(fora == 0, "fronteira só desenha casa já explorada")
	var mapa_cheio: Dictionary = fronteira._com_mapa(posses_prova, grid)
	_ok_print(mapa_cheio.size() > mapa_filtrado.size(),
		"sem o filtro da névoa a fronteira cobriria o mapa inteiro")

	# Sem mudança de visão a camada não é refeita: a digital segura a reconstrução.
	var digital_parada := _nevoa_digital
	_atualizar_nevoa()
	_ok_print(_nevoa_digital == digital_parada, "sem mudança de visão a névoa não é reconstruída")

	# Com a camada desligada, nada fica coberto: é o estado que as provas antigas de cena usam.
	sem_nevoa = true
	_nevoa_digital = ""
	_sincronizar_pecas()
	var sem_tinta: Dictionary = nevoa.contar_por_tinta()
	_ok_print(int(sem_tinta["desconhecida"]) == 0 and int(sem_tinta["explorada"]) == 0,
		"com a névoa desligada nenhuma casa fica coberta")
	if no_da_nevoa != null:
		_ok_print(no_da_nevoa.multimesh == null or no_da_nevoa.multimesh.instance_count == 0,
			"com a névoa desligada o nó não desenha instância")
	sem_nevoa = false
	_nevoa_digital = ""
	_sincronizar_pecas()
	_ok_print(int(nevoa.contar_por_tinta()["desconhecida"]) > 0,
		"religar a névoa cobre o mapa de novo")


func _autotest_ponteiro() -> void:
	# Prova do caminho de entrada: o clique e a tecla que o jogador usa, passando pelas
	# mesmas funções da cena. Um hexágono na tela tem de voltar para si mesmo no raio.
	var total: int = grid.width * grid.height
	var visiveis := 0
	var erros_centro := 0
	var erros_topo := 0
	var ocultas := 0
	var desvio_max := 0.0
	var area: Vector2 = get_viewport().get_visible_rect().size
	for col in range(grid.width):
		for row in range(grid.height):
			var casa := Vector2i(col, row)
			if not grid.has_tile(casa):
				continue
			var base: Vector3 = grid.tile_to_world(col, row)
			var tela: Vector2 = rig.cam.unproject_position(base)
			if tela.x < 0.0 or tela.y < 0.0 or tela.x > area.x or tela.y > area.y:
				continue
			visiveis += 1
			var raio: Array = rig.ray_from_screen(tela)
			var acerto = Plane(Vector3.UP, 0.0).intersects_ray(raio[0], raio[1])
			if acerto == null or grid.world_to_tile(acerto) != casa:
				erros_centro += 1
				continue
			# O olho mira o alto do hexágono, não o chão: o relevo desloca o tampo até 1,5 casa na
			# tela, então a casa tem de ser lida pelo raio que atravessa o tampo, não pelo plano do
			# chão. O desvio que o relevo causa fica medido para o número não sair do lugar em
			# silêncio.
			var topo: Vector3 = base + Vector3(0.0, grid.tile_top(casa), 0.0)
			var raio_topo: Array = rig.ray_from_screen(rig.cam.unproject_position(topo))
			# Duas respostas certas: a própria casa, ou a casa da frente que tapa esse pixel porque é
			# mais alta e está mais perto da câmera. O resto é erro de mira.
			var volta: Vector2i = grid.tile_at_ray(raio_topo[0], raio_topo[1])
			if volta != casa:
				var tapada := false
				if grid.has_tile(volta) and grid.tile_top(volta) > grid.tile_top(casa):
					var topo_volta: Vector3 = grid.tile_to_world(volta.x, volta.y) + Vector3(0.0, grid.tile_top(volta), 0.0)
					if (rig.cam.global_position - topo_volta).length() < (rig.cam.global_position - topo).length():
						tapada = true
				if tapada:
					ocultas += 1
				else:
					erros_topo += 1
			var acerto_topo = Plane(Vector3.UP, 0.0).intersects_ray(raio_topo[0], raio_topo[1])
			if acerto_topo != null:
				desvio_max = maxf(desvio_max,
					Vector2(acerto_topo.x - acerto.x, acerto_topo.z - acerto.z).length())
	print("ponteiro: %d casas no mapa, %d dentro da tela, desvio do topo %.2f, tapadas pelo relevo %d" %
		[total, visiveis, desvio_max, ocultas])
	_ok_print(visiveis > 100, "há casas na tela para conferir o ponteiro")
	_ok_print(erros_centro == 0,
		"clique no centro acerta a própria casa em %d casas" % visiveis)
	_ok_print(erros_topo == 0,
		"clique no alto aparente ainda cai na mesma casa em %d casas" % visiveis)
	_ok_print(ocultas * 20 <= visiveis,
		"o relevo tapa menos de cinco por cento das casas na tela, veio %d de %d" % [ocultas, visiveis])

	# Clique direito pela função que o mouse chama, não pela conveniência do teste.
	var u: Dictionary = jogo.unidade_por_id(selecionada)
	_ok_print(not u.is_empty(), "o ponteiro tem unidade selecionada para mover")
	if u.is_empty():
		return
	var origem: Vector2i = u.tile
	var destino := Vector2i(-999, -999)
	for vizinho in grid.neighbors(origem):
		var v: Vector2i = vizinho
		if grid.is_passable(v) and jogo.unidade_no_tile(v).is_empty():
			destino = v
			break
	_ok_print(destino != Vector2i(-999, -999), "há casa vizinha livre para o clique mover")
	if destino == Vector2i(-999, -999):
		return
	hovered = destino
	_click_move()
	await get_tree().process_frame
	var depois: Dictionary = jogo.unidade_por_id(selecionada)
	_ok_print(Vector2i(depois.tile) == destino,
		"clique direito move a unidade pela função do mouse")

	# Teclado pelo mesmo _unhandled_input do jogo. A espera é porque o movimento
	# do clique ainda está animando e o turno não anda com a cena ocupada.
	while busy:
		await get_tree().process_frame
	var turno_antes: int = jogo.turno
	var tecla_n := InputEventKey.new()
	tecla_n.keycode = KEY_N
	tecla_n.pressed = true
	Input.parse_input_event(tecla_n)
	await get_tree().process_frame
	_ok_print(jogo.turno == turno_antes + 1, "tecla N encerra o turno pelo caminho do teclado")


func _autotest_combate() -> void:
	# Combate pela cena: inimigo ferido ao lado, ataque de verdade, morte e casa liberada.
	var guerreiro := -1
	for uni in jogo.unidades:
		if int(uni.dono) == 0 and String(uni.tipo) == "guerreiro":
			guerreiro = int(uni.id)
			break
	if guerreiro < 0:
		# O rival pode ter matado o guerreiro do jogador nos turnos anteriores: cria um.
		var base := Vector2i(-999, -999)
		for uni in jogo.unidades:
			if int(uni.dono) == 0:
				base = uni.tile
				break
		if base == Vector2i(-999, -999):
			for c in jogo.cidades:
				if int(c.dono) == 0:
					base = c.tile
					break
		if base == Vector2i(-999, -999):
			_ok_print(false, "há posição para o guerreiro do teste")
			return
		var livre := _terra_livre_perto(base)
		guerreiro = jogo._criar_unidade(0, "guerreiro", livre, 2)
		_sincronizar_pecas()
	_ok_print(guerreiro >= 0, "o jogador tem guerreiro para o teste de combate")
	if guerreiro < 0:
		return
	_select(guerreiro)
	var mim: Dictionary = jogo.unidade_por_id(guerreiro)
	var casa := _vizinho_livre(mim.tile)
	if casa == Vector2i(-999, -999):
		_ok_print(false, "há casa livre ao lado do guerreiro")
		return
	var rival: int = jogo._criar_unidade(1, "guerreiro", casa, 0)
	var alvo: Dictionary = jogo.unidade_por_id(rival)
	if alvo.is_empty():
		_ok_print(false, "o inimigo do teste nasceu")
		return
	alvo.vida = 12
	mim.movimentos = 2
	_sincronizar_pecas()
	var antes: int = jogo.unidades.size()
	await _atacar_selecionada(casa)
	_ok_print(jogo.unidade_por_id(rival).is_empty(), "o ataque pela cena mata o inimigo ferido")
	_ok_print(jogo.unidades.size() == antes - 1, "a cena removeu a peça morta")
	_ok_print(jogo.unidade_no_tile(casa).is_empty(), "a casa do morto ficou livre")
	_ok_print(jogo.unidade_por_id(guerreiro).vida <= 100, "o atacante continua com vida válida")


func _vizinho_livre(tile: Vector2i) -> Vector2i:
	for n in jogo.mapa.vizinhos(tile):
		var p: Vector2i = n
		if not jogo.mapa.passavel(p):
			continue
		if not jogo.unidade_no_tile(p).is_empty() or not jogo.cidade_no_tile(p).is_empty():
			continue
		return p
	return Vector2i(-999, -999)


func _ultimo_aviso(pilha: VBoxContainer) -> String:
	# A pilha guarda no máximo quatro cartões: o último filho é sempre o mais novo.
	if pilha == null or pilha.get_child_count() == 0:
		return ""
	var cartao := pilha.get_child(pilha.get_child_count() - 1)
	if cartao.get_child_count() == 0:
		return ""
	var rotulo := cartao.get_child(0) as Label
	return "" if rotulo == null else rotulo.text


func _ok_print(condicao: bool, texto: String) -> void:
	if condicao:
		autotest_oks += 1
		print("ok: ", texto)
	else:
		autotest_falhas += 1
		print("FALHOU: ", texto)


func _terra_livre_perto(origem: Vector2i) -> Vector2i:
	# Procura em largura a primeira casa passável e vazia, até 4 passos.
	var fila := [origem]
	var vistos := {origem: true}
	while not fila.is_empty():
		var atual: Vector2i = fila.pop_front()
		for n in jogo.mapa.vizinhos(atual):
			if vistos.has(n):
				continue
			vistos[n] = true
			if jogo.mapa.passavel(n) and jogo.unidade_no_tile(n).is_empty() and jogo.cidade_no_tile(n).is_empty():
				return n
			fila.append(n)
	return origem

func _autotest_economia() -> void:
	# Prova o que a fase 11 acrescentou na tela: a faixa de felicidade no painel da cidade,
	# o ouro líquido na barra e o aviso de manutenção que não cabe no rendimento.
	_ok_print(hud._texto_da_faixa("contente", 1.25) == "(contente, +25% produção)",
		"a faixa contente escreve o ganho de produção por extenso")
	_ok_print(hud._texto_da_faixa("infeliz", 0.75) == "(infeliz, -25% produção)",
		"a faixa infeliz escreve a perda de produção por extenso")
	_ok_print(hud._texto_da_faixa("neutra", 1.0) == "(neutra)",
		"a faixa neutra não promete ganho nem perda")
	_ok_print(hud._texto_da_faixa("", 1.0) == "",
		"cidade sem faixa calculada não escreve parênteses vazio")

	var cidade: Dictionary = _cidade_do_jogador()
	_ok_print(not cidade.is_empty(), "há cidade do jogador para a prova da felicidade")
	if cidade.is_empty():
		return
	var detalhe: Dictionary = jogo.cidade_detalhe(int(cidade.id))
	hud.mostrar_cidade(detalhe)
	_ok_print(hud._lbl_cid_info.text.contains("Felicidade"),
		"o painel da cidade mostra a felicidade")
	_ok_print(hud._lbl_cid_info.text.contains(hud._texto_da_faixa(
		String(detalhe.get("faixa_felicidade", "")), float(detalhe.get("multiplicador_producao", 1.0)))),
		"o painel da cidade mostra a faixa de felicidade junto do número")
	# A conta da produção e o aviso do acumulado ocupam linhas separadas: na mesma linha o
	# número do acumulado saía por baixo do texto do aviso e ninguém lia quanto já tinha.
	var retangulos: Array[Rect2] = hud.retangulos_da_fila()
	_ok_print(retangulos.size() == 2, "o painel da cidade entrega as duas linhas da fila")
	if retangulos.size() == 2:
		_ok_print(retangulos[1].end.y <= retangulos[0].position.y,
			"o aviso do acumulado fica em outra linha, acima da conta da produção")
		_ok_print(not retangulos[0].intersects(retangulos[1]),
			"a conta da produção e o aviso do acumulado não se sobrepõem")
	hud.esconder_cidade()

	# Ouro líquido: sem manutenção a barra mostra só o saldo; com exército acima da isenção
	# ela avisa quanto da manutenção não coube, em vez de escrever um rendimento que o
	# jogador não recebe.
	hud.atualizar(jogo, {})
	_ok_print(int(jogo.manutencao_do_dono(DONO_HUMANO)) == 0
		and not hud._lbl_ouro.text.contains("manutenção"),
		"sem manutenção a barra mostra só o ouro do turno")
	var unidades_antes: Array = jogo.unidades.duplicate()
	var casa_da_tropa: Vector2i = cidade.tile
	for i in 10:
		jogo._criar_unidade(DONO_HUMANO, "guerreiro", casa_da_tropa, 2)
	hud.atualizar(jogo, {})
	_ok_print(int(jogo.divida_do_dono(DONO_HUMANO)) > 0,
		"com dez soldados acima da isenção o dono entra em dívida")
	_ok_print(hud._lbl_ouro.text.contains("manutenção") and hud._lbl_ouro.text.contains("sobra"),
		"em dívida a barra avisa a manutenção e o que sobra")
	jogo.unidades = unidades_antes
	hud.atualizar(jogo, {})
	_ok_print(not hud._lbl_ouro.text.contains("manutenção"),
		"sem o exército a barra volta a mostrar só o saldo")


func _so_construcao() -> void:
	# Roda só as provas de cena da cidade e sai: quem mexe em scripts/construcao.gd ajusta a vista
	# em segundos. Funda a cidade primeiro, que é o estado que a prova precisa ver desenhado.
	_perparar_vila_para_captura()
	await get_tree().create_timer(0.2).timeout
	await _autotest_cidade()
	print("log provas_ok=", autotest_oks, " falhas=", autotest_falhas)
	get_tree().quit(1 if autotest_falhas > 0 else 0)


func _so_textura() -> void:
	# Roda só a prova de quadro da textura e sai: o ajuste da prova acontece em segundos, sem esperar
	# o autoteste inteiro. A partida já está montada; o menu fica fechado.
	await get_tree().create_timer(0.6).timeout
	await _autotest_textura()
	print("log provas_ok=", autotest_oks, " falhas=", autotest_falhas)
	get_tree().quit(1 if autotest_falhas > 0 else 0)


func _autotest_textura() -> void:
	# A textura do terreno não é imagem: é conta feita no fragmento, guiada pelo UV2 do vértice.
	# A prova olha o material, o UV2 da malha da cena e, principalmente, o quadro: compara duas
	# capturas da mesma câmera, uma com a textura ligada e outra com ela desligada.
	var mat := grid.land_mesh.material_override as ShaderMaterial
	_ok_print(mat != null, "o terreno da cena usa material de shader")
	_ok_print(mat != null and mat.shader != null
		and str(mat.shader.resource_path) == "res://shaders/terreno.gdshader",
		"o terreno da cena usa o shader de textura")
	_ok_print(mat != null
		and is_equal_approx(float(mat.get_shader_parameter("textura_forca")), HexGridScript.TEXTURA_FORCA),
		"a força da textura está no material da cena")

	var arr: Array = (grid.land_mesh.mesh as ArrayMesh).surface_get_arrays(0)
	var vertices: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var uv2 = arr[Mesh.ARRAY_TEX_UV2]
	var uv: PackedVector2Array = uv2
	_ok_print(uv2 != null and uv.size() == vertices.size(),
		"a malha da cena carrega UV2 em todo vértice")
	var presentes := {}
	for tile in grid.tiles.values():
		presentes[grid.camada_do_tipo(str(tile.type))] = true
	_ok_print(presentes.size() >= 3, "o mapa da cena tem pelo menos três biomas")
	var no_uv2 := {}
	for i in range(uv.size()):
		no_uv2[uv[i].x] = true
	var cobre := true
	for camada in presentes.keys():
		if not no_uv2.has(camada):
			cobre = false
	_ok_print(cobre, "todo bioma do mapa da cena chega ao shader pelo UV2")

	# A prova do quadro vem antes de todas no autoteste, então a câmera já está no enquadramento de
	# abertura: o zoom de 24 e o meio do mapa são garantidos aqui de novo, porque a prova também roda
	# sozinha no modo --so-textura. Mudar um parâmetro do shader custa alguns quadros até a imagem
	# assentar (o quadro logo depois da troca sai sem a luz do sol, medido aqui), então cada captura
	# espera a imagem parar de mudar.
	rig.set_distance(24.0)
	_center_on(Vector2i(17, 12))
	rig.clamp_target()
	await get_tree().create_timer(0.3).timeout
	var com_textura := await _imagem_estavel("build/grao_com.png")
	grid.ajustar_textura(0.0)
	var sem_textura := await _imagem_estavel("build/grao_sem.png")
	grid.ajustar_textura(HexGridScript.TEXTURA_FORCA)
	var medida := _medida_do_terreno(com_textura, sem_textura)
	print("textura no quadro: pixels diferentes=", medida["fracao"], " diferenca media=", medida["media"],
		" variacao fina=", medida["razao"])
	_ok_print(float(medida["fracao"]) > 0.15, "a textura muda a cor de boa parte da faixa de terreno")
	_ok_print(float(medida["razao"]) > 1.3,
		"o terreno com textura tem mais variação fina que o mesmo terreno chapado")
	_ok_print(is_equal_approx(float(mat.get_shader_parameter("textura_forca")), HexGridScript.TEXTURA_FORCA),
		"a prova devolve a textura que a partida usa")


func _imagem_estavel(rotulo: String = "") -> Image:
	# Espera a imagem parar de mudar: duas amostras seguidas quase iguais. Sem isso a captura pega
	# o quadro de transição logo depois de mexer no material, que sai sem a luz do sol.
	var anterior: Image = null
	for i in 20:
		await get_tree().create_timer(0.15).timeout
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		if img == null:
			continue
		if anterior != null and _diferenca_media(anterior, img) < 0.002:
			if rotulo != "":
				# Ajuda a conferir a olho quando a medida sai fora do esperado. build/ fica fora
				# do repositório.
				img.save_png(ProjectSettings.globalize_path("res://" + rotulo))
			return img
		anterior = img
	if anterior != null and rotulo != "":
		anterior.save_png(ProjectSettings.globalize_path("res://" + rotulo))
	return anterior


func _diferenca_media(a: Image, b: Image) -> float:
	if a == null or b == null or a.get_size() != b.get_size():
		return 1.0
	var soma := 0.0
	var n := 0
	for y in range(0, a.get_height(), 8):
		for x in range(0, a.get_width(), 8):
			var pa := a.get_pixel(x, y)
			var pb := b.get_pixel(x, y)
			soma += (absf(pa.r - pb.r) + absf(pa.g - pb.g) + absf(pa.b - pb.b)) / 3.0
			n += 1
	return soma / float(maxi(n, 1))


func _medida_do_terreno(com_textura: Image, sem_textura: Image) -> Dictionary:
	# Duas medidas na faixa de terreno da tela: quanto a textura muda a cor (fração de pixels e média)
	# e quanta variação fina cada quadro tem (diferença média entre pixels vizinhos). A variação fina
	# é a que separa material de chapa, e a razão entre as duas não depende de qual bioma caiu na
	# faixa. A faixa é o meio de baixo do mapa: fica fora dos painéis da esquerda, do botão da direita
	# e da barra de cima. Números medidos no enquadramento de abertura: fração 0,35, média 0,007 e
	# razão 1,66. O limiar de 0,008 fica acima do ruído de dithering da tela, que é de 1/255.
	var vazio := {"fracao": 0.0, "media": 0.0, "razao": 0.0}
	if com_textura == null or sem_textura == null:
		return vazio
	var x0 := int(com_textura.get_width() * 0.36)
	var x1 := int(com_textura.get_width() * 0.64)
	var y0 := int(com_textura.get_height() * 0.72)
	var y1 := int(com_textura.get_height() * 0.94)
	var mudados := 0
	var total := 0
	var soma := 0.0
	var fina_com := 0.0
	var fina_sem := 0.0
	for y in range(y0, y1, 2):
		for x in range(x0, x1 - 2, 2):
			var pa := com_textura.get_pixel(x, y)
			var pb := sem_textura.get_pixel(x, y)
			var d := (absf(pa.r - pb.r) + absf(pa.g - pb.g) + absf(pa.b - pb.b)) / 3.0
			soma += d
			total += 1
			if d > 0.008:
				mudados += 1
			var qa := com_textura.get_pixel(x + 2, y)
			var qb := sem_textura.get_pixel(x + 2, y)
			fina_com += (absf(pa.r - qa.r) + absf(pa.g - qa.g) + absf(pa.b - qa.b)) / 3.0
			fina_sem += (absf(pb.r - qb.r) + absf(pb.g - qb.g) + absf(pb.b - qb.b)) / 3.0
	var n := float(maxi(total, 1))
	var razao := 0.0
	if fina_sem > 0.0:
		razao = fina_com / fina_sem
	return {
		"fracao": float(mudados) / n,
		"media": soma / n,
		"razao": razao,
	}
