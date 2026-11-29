extends Node3D
# Protótipo: mapa hexagonal 3D com câmera fixa, unidades e ciclo de turno.
# Todo o código é próprio, sem addons.

const HexGridScript := preload("res://scripts/hex_grid.gd")
const CameraRigScript := preload("res://scripts/camera_rig.gd")

const PLAYER_COLOR := Color(0.18, 0.45, 0.22)
const RIVAL_COLOR := Color(0.55, 0.18, 0.18)
const SCOUT_COLOR := Color(0.20, 0.35, 0.60)

var grid
var rig
var sun: DirectionalLight3D

var hover_marker: MeshInstance3D
var select_marker: MeshInstance3D
var hovered := Vector2i(-999, -999)

var units: Array = []
var cities: Array = []
var selected_unit = null
var turn := 1
var seed_value := 20261129
var busy := false

var label_status: Label
var label_hint: Label
var shot_path := ""


func _ready() -> void:
	var autotest := false
	for arg in OS.get_cmdline_args():
		if arg.begins_with("--shot="):
			shot_path = arg.substr(7)
		elif arg == "--autotest":
			autotest = true
	_setup_environment()
	_setup_grid()
	_setup_markers()
	_setup_starting_pieces()
	_setup_hud()
	if autotest:
		_autotest()
	elif shot_path != "":
		_frame_for_shot()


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
	hover_marker = _make_marker(Color(1.0, 1.0, 1.0, 0.22))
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


func _setup_starting_pieces() -> void:
	var land: Array = grid.land_tiles()
	if land.is_empty():
		return
	# Escolhe um continente razoavelmente central para começar.
	var start: Vector2i = land[land.size() / 2]
	_spawn_unit(start, PLAYER_COLOR, "jogador", 3)
	_spawn_unit(_nearest_land(start, 3), PLAYER_COLOR, "jogador", 3)
	_spawn_unit(_nearest_land(start, 7), RIVAL_COLOR, "rival", 2)
	_spawn_unit(_nearest_land(start, 9), SCOUT_COLOR, "batedor", 4)
	_center_on(start)


func _nearest_land(from: Vector2i, ring: int) -> Vector2i:
	var candidates: Array = []
	for p in grid.land_tiles():
		if grid.find_path(from, p, 40).size() >= 1:
			candidates.append(p)
	if candidates.is_empty():
		return from
	candidates.sort_custom(func(a, b):
		var da: int = absi(a.x - from.x) + absi(a.y - from.y)
		var db: int = absi(b.x - from.x) + absi(b.y - from.y)
		return absi(da - ring) < absi(db - ring)
	)
	return candidates[0]


func _center_on(tile: Vector2i) -> void:
	var world: Vector3 = grid.tile_to_world(tile.x, tile.y)
	rig.target = world
	rig.global_position = world


func _spawn_unit(tile: Vector2i, color: Color, owner: String, moves: int) -> void:
	var mi := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.22
	capsule.height = 0.68
	mi.mesh = capsule
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.65
	mi.material_override = mat
	add_child(mi)
	mi.position = _unit_position(tile)
	units.append({"node": mi, "tile": tile, "moves": moves, "moves_max": moves, "owner": owner})


func _unit_position(tile: Vector2i) -> Vector3:
	var world: Vector3 = grid.tile_to_world(tile.x, tile.y)
	return world + Vector3(0.0, grid.tile_top(tile) + 0.42, 0.0)


func _setup_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	label_status = _make_label(20, Color(0.96, 0.96, 0.92))
	label_status.position = Vector2(18.0, 12.0)
	layer.add_child(label_status)

	label_hint = _make_label(15, Color(0.86, 0.88, 0.84))
	label_hint.position = Vector2(18.0, 44.0)
	layer.add_child(label_hint)
	label_hint.text = "WASD move a câmera, roda do mouse aproxima. Clique numa unidade, botão direito move. B funda cidade, N próximo turno, R novo mapa."

	var button := Button.new()
	button.text = "Próximo turno"
	button.anchor_left = 1.0
	button.anchor_top = 1.0
	button.anchor_right = 1.0
	button.anchor_bottom = 1.0
	button.offset_left = -212.0
	button.offset_top = -66.0
	button.offset_right = -20.0
	button.offset_bottom = -20.0
	button.add_theme_font_size_override("font_size", 18)
	button.pressed.connect(_next_turn)
	layer.add_child(button)

	_update_hud()


func _make_label(size: int, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.85))
	l.add_theme_constant_override("outline_size", 5)
	return l


func _update_hud() -> void:
	if label_status == null:
		return
	var sel := "nenhuma"
	if selected_unit != null:
		sel = "unidade %s, %d de %d movimentos" % [selected_unit.owner, selected_unit.moves, selected_unit.moves_max]
	label_status.text = "Turno %d   |   Cidades: %d   |   Unidades: %d   |   Seleção: %s" % [turn, cities.size(), units.size(), sel]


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
			KEY_R:
				_regenerate()
			KEY_ESCAPE:
				_select(null)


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


func _unit_at(tile: Vector2i):
	for u in units:
		if u.tile == tile:
			return u
	return null


func _click_select() -> void:
	if not grid.has_tile(hovered):
		return
	var u = _unit_at(hovered)
	_select(u)


func _select(u) -> void:
	selected_unit = u
	if u == null:
		select_marker.visible = false
	else:
		var world: Vector3 = grid.tile_to_world(u.tile.x, u.tile.y)
		select_marker.position = world + Vector3(0.0, grid.tile_top(u.tile) + 0.06, 0.0)
		select_marker.visible = true
	_update_hud()


func _click_move() -> void:
	if selected_unit == null or busy:
		return
	if not grid.has_tile(hovered):
		return
	var path: Array = grid.find_path(selected_unit.tile, hovered, selected_unit.moves)
	if path.is_empty():
		return
	_move_unit(selected_unit, path)


func _move_unit(u, path: Array) -> void:
	busy = true
	for step in path:
		var target := _unit_position(step)
		var tw := create_tween()
		tw.tween_property(u.node, "position", target, 0.14)
		await tw.finished
		u.tile = step
		u.moves -= 1
		select_marker.position = grid.tile_to_world(u.tile.x, u.tile.y) + Vector3(0.0, grid.tile_top(u.tile) + 0.06, 0.0)
	busy = false
	_update_hud()


func _found_city() -> void:
	if selected_unit == null or selected_unit.owner != "jogador":
		return
	for c in cities:
		if _tile_distance(c.tile, selected_unit.tile) < 3:
			return
	var tile: Vector2i = selected_unit.tile
	var node := Node3D.new()
	node.position = grid.tile_to_world(tile.x, tile.y) + Vector3(0.0, grid.tile_top(tile), 0.0)
	add_child(node)

	var base := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.62, 0.26, 0.62)
	base.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.80, 0.74, 0.58)
	mat.roughness = 0.85
	base.material_override = mat
	base.position = Vector3(0.0, 0.13, 0.0)
	node.add_child(base)

	var tower := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.14
	cyl.bottom_radius = 0.18
	cyl.height = 0.5
	tower.mesh = cyl
	var mat2 := StandardMaterial3D.new()
	mat2.albedo_color = Color(0.55, 0.24, 0.20)
	mat2.roughness = 0.7
	tower.material_override = mat2
	tower.position = Vector3(0.18, 0.5, -0.14)
	node.add_child(tower)

	cities.append({"node": node, "tile": tile})

	units.erase(selected_unit)
	selected_unit.node.queue_free()
	_select(null)
	_update_hud()


func _tile_distance(a: Vector2i, b: Vector2i) -> int:
	var dq: int = a.x - b.x
	var dr: int = a.y - b.y
	return (absi(dq) + absi(dq + dr) + absi(dr)) / 2


func _next_turn() -> void:
	turn += 1
	for u in units:
		u.moves = u.moves_max
	_update_hud()


func _regenerate() -> void:
	seed_value = int(Time.get_unix_time_from_system()) % 100000
	for u in units:
		u.node.queue_free()
	units.clear()
	for c in cities:
		c.node.queue_free()
	cities.clear()
	_select(null)
	grid.generate(seed_value, 34, 24)
	var bounds: Array = grid.map_bounds()
	rig.bounds_min = bounds[0]
	rig.bounds_max = bounds[1]
	_setup_starting_pieces()
	_update_hud()


func _frame_for_shot() -> void:
	await get_tree().create_timer(1.4).timeout
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var err := img.save_png(shot_path)
	print("captura: ", shot_path, " erro=", err)
	get_tree().quit()


func _autotest() -> void:
	await get_tree().create_timer(0.4).timeout
	print("unidades no início: ", units.size(), " cidades: ", cities.size())
	var u = units[0]
	_select(u)
	var goal: Vector2i = _nearest_land(u.tile, 3)
	var path: Array = grid.find_path(u.tile, goal, u.moves)
	print("teste caminho: ", path)
	if not path.is_empty():
		await _move_unit(u, path)
	print("após mover: tile=", u.tile, " moves=", u.moves)
	_select(u)
	_found_city()
	print("após fundar: cidades=", cities.size(), " unidades=", units.size())
	_next_turn()
	print("turno final: ", turn, " | HUD: ", label_status.text)
	await get_tree().create_timer(0.4).timeout
	if shot_path != "":
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.save_png(shot_path)
		print("captura do teste: ", shot_path)
	print("AUTOTEST OK")
	get_tree().quit()
