extends Node3D
# Câmera em perspectiva com inclinação fixa, como o Civ V: sem rotação,
# com pan e zoom. O giro fica pronto atrás de uma flag para o futuro.

# Enquadramento do mundo. O stretch do projeto é "canvas_items" com base 1600x900: o 2D cresce
# junto com a janela, mas o 3D é desenhado na resolução real da tela. Com o mesmo fov vertical,
# uma janela mais larga que 16:9 mostra mais chão na horizontal e a contagem de hexes na tela
# sobe: 362 casas em 3166x1323 contra 275 na base 1600x900 (+31,6%, medido em tools/medir_escala.gd).
# O fov abaixo devolve à cena a área de chão visível da base: a tela larga ganha largura e perde
# profundidade, e a contagem volta para 282 (+2,5%). A distância, o alvo e a inclinação não
# mudam, então o centro da tela continua no mesmo ponto do mapa em qualquer resolução.
const ASPECTO_BASE := 1600.0 / 900.0
const FOV_BASE := 38.0
const FOV_MINIMO := 20.0
const FOV_MAXIMO := 70.0
# Expoente da compensação. 0,5 seria a área projetada exata, mas a contagem medida não é
# proporcional à área (a grade perde fileiras no horizonte antes do que o modelo plano prevê):
# com 0,5 o fov em 3166x1323 fica em 33,07 graus e a contagem cai para 250 (-9,1%, fora da
# tolerância de 8%). Com 0,44 o fov fica em 33,6 e a contagem em 282. Os dois números saem da
# varredura de fov de tools/medir_escala.gd com --calibrar.
const EXPOENTE_DO_ENQUADRAMENTO := 0.44

var cam: Camera3D

var target := Vector3.ZERO
var distance := 18.0
var pitch_deg := -52.0
var yaw_deg := 0.0

var allow_rotation := false
var min_distance := 7.0
var max_distance := 46.0
var bounds_min := Vector3(-30.0, 0.0, -20.0)
var bounds_max := Vector3(30.0, 0.0, 20.0)

var _yaw_target := 0.0
var _fov_atual := FOV_BASE
var _escala: Node


func _ready() -> void:
	cam = Camera3D.new()
	cam.name = "Camera"
	cam.fov = FOV_BASE
	cam.near = 0.1
	cam.far = 500.0
	add_child(cam)
	# A Escala é autoload, então já existe quando o rig entra na cena.
	_escala = get_node_or_null("/root/Escala")
	_atualizar_enquadramento()
	_apply()
	global_position = target


func _process(delta: float) -> void:
	global_position = global_position.lerp(target, clampf(delta * 8.0, 0.0, 1.0))
	if allow_rotation:
		yaw_deg = lerpf(yaw_deg, _yaw_target, clampf(delta * 6.0, 0.0, 1.0))
	_atualizar_enquadramento()
	_apply()


# O viewport devolve o tamanho lógico (o mesmo 1600x900 que o HUD usa), então a razão entre
# lados é a mesma do quadro físico e serve para o enquadramento. O fov só é reescrito quando
# muda de verdade: a janela muda de tamanho em poucos quadros, não a cada um. O fator da
# interface é avisado daqui, na mesma passada, porque é a mesma conta do fov.
func _atualizar_enquadramento() -> void:
	var tamanho := get_viewport().get_visible_rect().size
	if tamanho.x < 1.0 or tamanho.y < 1.0:
		return
	var novo := fov_para_aspecto(tamanho.x / tamanho.y)
	if not is_equal_approx(novo, _fov_atual):
		_fov_atual = novo
		cam.fov = _fov_atual
	_aplicar_fator_de_interface()


# O fator de enquadramento é a medida de quanto o mundo cresceu em relação à base, e é a mesma
# conta que a interface precisa para não encolher junto: em 3166x1323 o fov cai para 33,6 e o
# mundo cresce 1,14, então a interface cresce 1,14 também e a relação hexe/barra volta a 1,68.
# Quem aplica é a Escala, dona da parte da janela: aqui só se avisa, para a conta do fov morar
# num arquivo só.
func _aplicar_fator_de_interface() -> void:
	if cam == null:
		return
	if _escala == null or not _escala.has_method("aplicar_fator"):
		_escala = get_node_or_null("/root/Escala")
		if _escala == null or not _escala.has_method("aplicar_fator"):
			return
	_escala.aplicar_fator(fator_de_enquadramento())


# tan(fov/2) proporcional a (base/aspecto)^expoente mantém a área de chão visível, que é o que a
# contagem de hexes mede. Em 16:9 o fator é 1 e o fov é o de sempre; em 2,393 (3166x1323) o fov
# cai para 33,6 graus: o hexe cresce 14% em vez de a tela mostrar 31,6% mais casas. Os limites
# evitam fov degenerado em janela muito estreita ou muito larga.
func fov_para_aspecto(aspecto: float) -> float:
	var razao := ASPECTO_BASE / maxf(aspecto, 0.1)
	var tangente := tan(deg_to_rad(FOV_BASE) * 0.5) * pow(razao, EXPOENTE_DO_ENQUADRAMENTO)
	return clampf(rad_to_deg(2.0 * atan(tangente)), FOV_MINIMO, FOV_MAXIMO)


# Quanto o mundo está comprimido em relação à base: 1,0 em 16:9, 1,14 em 3166x1323.
func fator_de_enquadramento() -> float:
	return tan(deg_to_rad(FOV_BASE) * 0.5) / tan(deg_to_rad(cam.fov) * 0.5)


func _apply() -> void:
	cam.rotation_degrees = Vector3(pitch_deg, yaw_deg, 0.0)
	var forward := -cam.transform.basis.z
	cam.position = -forward * distance


func set_distance(value: float) -> void:
	distance = clampf(value, min_distance, max_distance)


func clamp_target() -> void:
	target.x = clampf(target.x, bounds_min.x, bounds_max.x)
	target.z = clampf(target.z, bounds_min.z, bounds_max.z)


func rotate_step(step_degrees: float) -> void:
	if allow_rotation:
		_yaw_target += step_degrees


func ray_from_screen(screen_pos: Vector2) -> Array:
	return [cam.project_ray_origin(screen_pos), cam.project_ray_normal(screen_pos)]
