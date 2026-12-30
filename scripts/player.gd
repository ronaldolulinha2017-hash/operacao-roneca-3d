extends CharacterBody3D
class_name RonecaPlayer

signal health_changed(value: int)
signal ammo_changed(value: int)
signal hit_confirmed

@export var walk_speed := 5.2
@export var sprint_speed := 8.0
@export var mouse_sensitivity := 0.0022
@export var max_health := 100
@export var magazine_size := 30

var health := 100
var ammo := 30
var reserve_ammo := 120
var gravity := 18.0
var is_sprinting := false
var is_aiming := false
var third_person := false
var reloading := false
var fire_cooldown := 0.0
var pitch := 0.0
var camera_pivot: Node3D
var camera: Camera3D
var weapon: MeshInstance3D

func _ready() -> void:
	health = max_health
	_build_body()
	health_changed.emit(health)
	ammo_changed.emit(ammo)

func _build_body() -> void:
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.38
	capsule.height = 1.8
	var body_mesh := MeshInstance3D.new()
	body_mesh.mesh = capsule
	body_mesh.position.y = 0.9
	var body_mat := StandardMaterial3D.new()
	body_mat.albedo_color = Color(0.12, 0.19, 0.16)
	body_mat.metallic = 0.25
	body_mesh.material_override = body_mat
	add_child(body_mesh)

	var collision := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.38
	shape.height = 1.8
	collision.shape = shape
	collision.position.y = 0.9
	add_child(collision)

	camera_pivot = Node3D.new()
	camera_pivot.position.y = 1.55
	add_child(camera_pivot)
	camera = Camera3D.new()
	camera.position = Vector3(0.0, 0.0, 0.0)
	camera.current = true
	camera_pivot.add_child(camera)
	_set_camera_mode()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * mouse_sensitivity)
		pitch = clampf(pitch - event.relative.y * mouse_sensitivity, -1.35, 1.35)
		camera_pivot.rotation.x = pitch
	if event is InputEventKey and event.pressed and event.keycode == KEY_V:
		third_person = !third_person
		_set_camera_mode()
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		fire_weapon()

func _physics_process(delta: float) -> void:
	fire_cooldown = maxf(0.0, fire_cooldown - delta)
	var input := Vector2(
		Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
		Input.get_action_strength("move_back") - Input.get_action_strength("move_forward")
	)
	var direction := (transform.basis * Vector3(input.x, 0.0, input.y)).normalized()
	is_sprinting = Input.is_key_pressed(KEY_SHIFT) and input.length() > 0.1
	var speed := sprint_speed if is_sprinting else walk_speed
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = -0.2
	move_and_slide()

func _set_camera_mode() -> void:
	if camera == null:
		return
	if third_person:
		camera.position = Vector3(0.0, 1.0, 4.2)
		camera.rotation = Vector3(-0.12, 0.0, 0.0)
	else:
		camera.position = Vector3.ZERO
		camera.rotation = Vector3.ZERO

func fire_weapon() -> void:
	if reloading or fire_cooldown > 0.0:
		return
	if ammo <= 0:
		reload_weapon()
		return
	ammo -= 1
	fire_cooldown = 0.105
	ammo_changed.emit(ammo)
	var from := camera.global_position
	var to := from + (-camera.global_transform.basis.z * 100.0)
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [self]
	var result := get_world_3d().direct_space_state.intersect_ray(query)
	if result and result.collider.has_method("take_damage"):
		result.collider.take_damage(34)
		hit_confirmed.emit()

func reload_weapon() -> void:
	if reloading or ammo == magazine_size or reserve_ammo <= 0:
		return
	reloading = true
	await get_tree().create_timer(1.65).timeout
	var needed := magazine_size - ammo
	var loaded := mini(needed, reserve_ammo)
	ammo += loaded
	reserve_ammo -= loaded
	reloading = false
	ammo_changed.emit(ammo)

func take_damage(amount: int) -> void:
	health = maxi(0, health - amount)
	health_changed.emit(health)
	if health <= 0:
		get_tree().reload_current_scene()
