extends Node3D
# Protótipo: mapa hexagonal 3D com câmera fixa, unidades e ciclo de turno.
# A verdade do jogo mora em scripts/sim/jogo.gd; este arquivo só desenha e traduz cliques em comandos.
# Todo o código é próprio, sem addons.

const HexGridScript := preload("res://scripts/hex_grid.gd")
const CameraRigScript := preload("res://scripts/camera_rig.gd")
const JogoScript := preload("res://scripts/sim/jogo.gd")
const HudScript := preload("res://scripts/hud.gd")

const CORES_DONO := [Color(0.18, 0.45, 0.22), Color(0.55, 0.18, 0.18)]

var grid
var rig
var sun: DirectionalLight3D
var hud

var hover_marker: MeshInstance3D
var select_marker: MeshInstance3D
var hovered := Vector2i(-999, -999)

var jogo
var unidades_view := {}
var cidades_view := {}
var selecionada := -1
var seed_value := 20261129
var busy := false
var eventos_vistos := 0

var shot_path := ""
var cidade_na_captura := false


func _ready() -> void:
	var autotest := false
	var bench := false
	for arg in OS.get_cmdline_args():
		if arg.begins_with("--shot="):
			shot_path = arg.substr(7)
		elif arg == "--cidade":
			# Só serve para a captura: abre o painel da cidade antes do quadro.
			cidade_na_captura = true
		elif arg == "--autotest":
			autotest = true
		elif arg == "--bench":
			bench = true

	jogo = JogoScript.new()
	if not jogo.iniciar(seed_value, 34, 24):
		push_error("não consegui iniciar a simulação")
		return

	_setup_environment()
	_setup_grid()
	_setup_markers()
	_setup_hud()
	_sincronizar_pecas()
	_centralizar_no_inicio()

	if bench:
		_bench()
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


func _setup_markers() -> void:
	hover_marker = _make_marker(Color(1.0, 0.95, 0.84, 0.13))
	select_marker = _make_marker(Color(1.0, 0.86, 0.30, 0.35))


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
	for id in unidades_view.keys():
		if not vivos.has(id):
			unidades_view[id].queue_free()
			unidades_view.erase(id)

	var cidades_vivas := {}
	for c in jogo.cidades:
		var id := int(c.id)
		cidades_vivas[id] = true
		if not cidades_view.has(id):
			cidades_view[id] = _criar_cidade_view(c)
	for id in cidades_view.keys():
		if not cidades_vivas.has(id):
			cidades_view[id].queue_free()
			cidades_view.erase(id)

	if selecionada >= 0 and jogo.unidade_por_id(selecionada).is_empty():
		selecionada = -1
	_atualizar_marcador()
	_update_hud()


func _cor_do_dono(dono: int) -> Color:
	if dono >= 0 and dono < CORES_DONO.size():
		return CORES_DONO[dono]
	return Color(0.6, 0.6, 0.6)


func _criar_unidade_view(u: Dictionary) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var corpo := CapsuleMesh.new()
	corpo.radius = 0.22
	corpo.height = 0.68 if String(u.tipo) == "guerreiro" else 0.78
	mi.mesh = corpo
	var mat := StandardMaterial3D.new()
	var cor := _cor_do_dono(int(u.dono))
	if String(u.tipo) == "colono":
		cor = cor.lerp(Color(0.95, 0.88, 0.62), 0.55)
	mat.albedo_color = cor
	mat.roughness = 0.65
	mi.material_override = mat
	add_child(mi)
	mi.position = _unit_position(u.tile)
	return mi


func _criar_cidade_view(c: Dictionary) -> Node3D:
	var tile: Vector2i = c.tile
	var node := Node3D.new()
	node.position = grid.tile_to_world(tile.x, tile.y) + Vector3(0.0, grid.tile_top(tile), 0.0)
	add_child(node)

	var base := _caixa(Vector3(0.86, 0.30, 0.86), Color(0.82, 0.76, 0.60))
	base.position = Vector3(0.0, 0.15, 0.0)
	node.add_child(base)

	# Anel na cor do dono, para saber de quem é a cidade de longe.
	var anel := _caixa(Vector3(0.92, 0.06, 0.92), _cor_do_dono(int(c.dono)).lightened(0.15))
	anel.position = Vector3(0.0, 0.33, 0.0)
	node.add_child(anel)

	var torre := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.16
	cyl.bottom_radius = 0.20
	cyl.height = 0.78
	torre.mesh = cyl
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.78, 0.72, 0.58)
	mat.roughness = 0.8
	torre.material_override = mat
	torre.position = Vector3(0.18, 0.72, -0.16)
	node.add_child(torre)

	var telhado := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.26
	cone.height = 0.34
	telhado.mesh = cone
	var mat2 := StandardMaterial3D.new()
	mat2.albedo_color = _cor_do_dono(int(c.dono)).lerp(Color(0.60, 0.26, 0.18), 0.45)
	mat2.roughness = 0.7
	telhado.material_override = mat2
	telhado.position = Vector3(0.18, 1.28, -0.16)
	node.add_child(telhado)

	var casa := _caixa(Vector3(0.30, 0.26, 0.30), Color(0.88, 0.82, 0.66))
	casa.position = Vector3(-0.22, 0.43, 0.20)
	node.add_child(casa)
	return node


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
	var world: Vector3 = grid.tile_to_world(tile.x, tile.y)
	return world + Vector3(0.0, grid.tile_top(tile) + 0.42, 0.0)


func _centralizar_no_inicio() -> void:
	if jogo.unidades.is_empty():
		return
	_center_on(jogo.unidades[0].tile)
	_select(int(jogo.unidades[0].id))


func _center_on(tile: Vector2i) -> void:
	var world: Vector3 = grid.tile_to_world(tile.x, tile.y)
	rig.target = world
	rig.global_position = world


# ------------------------------------------------------------------ interface

func _setup_hud() -> void:
	hud = HudScript.new()
	add_child(hud)
	hud.montar()
	hud.pedido_turno.connect(_next_turn)
	hud.pedido_fundar.connect(_found_city)
	hud.pedido_produzir.connect(_produzir)
	_update_hud()
	for e in jogo.eventos:
		hud.avisar(String(e.texto))
	eventos_vistos = jogo.eventos.size()


func _update_hud() -> void:
	if hud == null:
		return
	var sel := {}
	if selecionada >= 0:
		sel = jogo.unidade_por_id(selecionada)
	hud.atualizar(jogo, sel)
	_atualizar_painel_cidade()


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
	if hud.cidade_em_exibicao() >= 0:
		hud.esconder_cidade()
		return
	var id := _cidade_em_foco()
	if id < 0:
		return
	var detalhe: Dictionary = jogo.cidade_detalhe(id)
	if detalhe.is_empty():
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


func _produzir(cidade_id: int, item: String) -> void:
	var res: Dictionary = jogo.executar({"tipo": "produzir", "cidade": cidade_id, "item": item})
	if not bool(res.get("ok", false)):
		var motivo := String(res.get("motivo", ""))
		if motivo == "":
			motivo = "a simulação não disse o motivo"
		hud.avisar("Produção recusada: " + motivo, Color(0.85, 0.45, 0.42))
	_publicar_avisos()
	_update_hud()


# ------------------------------------------------------------------ entrada

func _process(delta: float) -> void:
	_update_hover()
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
	var mouse := get_viewport().get_mouse_position()
	var ray: Array = rig.ray_from_screen(mouse)
	var hit = Plane(Vector3.UP, 0.0).intersects_ray(ray[0], ray[1])
	if hit == null:
		hovered = Vector2i(-999, -999)
		hover_marker.visible = false
		return
	var tile: Vector2i = grid.world_to_tile(hit)
	if not grid.has_tile(tile):
		hovered = Vector2i(-999, -999)
		hover_marker.visible = false
		return
	hovered = tile
	var world: Vector3 = grid.tile_to_world(tile.x, tile.y)
	hover_marker.position = world + Vector3(0.0, grid.tile_top(tile) + 0.05, 0.0)
	hover_marker.visible = true


func _unhandled_input(event: InputEvent) -> void:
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
			KEY_R:
				_regenerate()
			KEY_ESCAPE:
				# Esc fecha o painel da cidade antes de mexer na seleção.
				if hud != null and hud.cidade_em_exibicao() >= 0:
					hud.esconder_cidade()
				else:
					_select(-1)


func _zoom(direction: float, screen_pos: Vector2) -> void:
	var ray: Array = rig.ray_from_screen(screen_pos)
	var hit = Plane(Vector3.UP, 0.0).intersects_ray(ray[0], ray[1])
	if hit != null:
		var tile: Vector2i = grid.world_to_tile(hit)
		if grid.has_tile(tile):
			var world: Vector3 = grid.tile_to_world(tile.x, tile.y)
			rig.target = rig.target.lerp(world, 0.18)
			rig.clamp_target()
	rig.set_distance(rig.distance * (0.9 if direction < 0.0 else 1.1))


# ------------------------------------------------------------------ comandos

func _click_select() -> void:
	if not grid.has_tile(hovered):
		return
	var u: Dictionary = jogo.unidade_no_tile(hovered)
	_select(-1 if u.is_empty() else int(u.id))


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
	if selecionada < 0 or busy:
		return
	if not grid.has_tile(hovered):
		return
	_mover_selecionada(hovered)


func _mover_selecionada(destino: Vector2i) -> void:
	var u: Dictionary = jogo.unidade_por_id(selecionada)
	if u.is_empty():
		return
	var caminho: Array = jogo.caminho(u.tile, destino, int(u.movimentos))
	if caminho.is_empty():
		hud.avisar("Esta unidade não chega lá neste turno.", Color(0.85, 0.45, 0.42))
		return
	var res: Dictionary = jogo.executar({"tipo": "mover", "unidade": selecionada, "destino": destino})
	if not bool(res.ok):
		hud.avisar("Movimento recusado: " + String(res.motivo), Color(0.85, 0.45, 0.42))
		return
	busy = true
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
	if selecionada < 0:
		return
	var u: Dictionary = jogo.unidade_por_id(selecionada)
	if u.is_empty():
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
		return
	jogo.executar({"tipo": "turno"})
	_publicar_avisos()
	_atualizar_marcador()
	_update_hud()


func _regenerate() -> void:
	seed_value = int(Time.get_unix_time_from_system()) % 100000
	if hud != null:
		hud.esconder_cidade()
	for id in unidades_view.keys():
		unidades_view[id].queue_free()
	unidades_view.clear()
	for id in cidades_view.keys():
		cidades_view[id].queue_free()
	cidades_view.clear()
	selecionada = -1
	select_marker.visible = false
	jogo.iniciar(seed_value, 34, 24)
	grid.generate(seed_value, 34, 24)
	var bounds: Array = grid.map_bounds()
	rig.bounds_min = bounds[0]
	rig.bounds_max = bounds[1]
	_sincronizar_pecas()
	eventos_vistos = jogo.eventos.size() - 1
	_publicar_avisos()
	_centralizar_no_inicio()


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


func _frame_for_shot() -> void:
	if cidade_na_captura:
		_perparar_cidade_para_captura()
	await get_tree().create_timer(1.4).timeout
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var err := img.save_png(shot_path)
	print("captura: ", shot_path, " erro=", err)
	get_tree().quit()


func _autotest() -> void:
	await get_tree().create_timer(0.4).timeout
	print("unidades no início: ", jogo.unidades.size(), " cidades: ", jogo.cidades.size())
	print("assinatura inicial: ", jogo.assinatura().hash())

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
		_found_city()
	print("após fundar: cidades=", jogo.cidades.size(), " unidades=", jogo.unidades.size())
	for i in range(12):
		_next_turn()
	print("turno final: ", jogo.turno, " | ouro=", jogo.jogador(0).ouro,
		" | pesquisa=", jogo.estado_pesquisa(0).atual,
		" | concluídas=", jogo.estado_pesquisa(0).concluidas.size())
	print("assinatura final: ", jogo.assinatura().hash())
	await get_tree().create_timer(0.4).timeout
	if shot_path != "":
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.save_png(shot_path)
		print("captura do teste: ", shot_path)
	print("AUTOTEST OK")
	get_tree().quit()


func _ok_print(condicao: bool, texto: String) -> void:
	if condicao:
		print("ok: ", texto)
	else:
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
