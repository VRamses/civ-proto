extends Node3D
# Câmera em perspectiva com inclinação fixa, como o Civ V: sem rotação,
# com pan e zoom. O giro fica pronto atrás de uma flag para o futuro.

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


func _ready() -> void:
	cam = Camera3D.new()
	cam.name = "Camera"
	cam.fov = 38.0
	cam.near = 0.1
	cam.far = 500.0
	add_child(cam)
	_apply()
	global_position = target


func _process(delta: float) -> void:
	global_position = global_position.lerp(target, clampf(delta * 8.0, 0.0, 1.0))
	if allow_rotation:
		yaw_deg = lerpf(yaw_deg, _yaw_target, clampf(delta * 6.0, 0.0, 1.0))
	_apply()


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
