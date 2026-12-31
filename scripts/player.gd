extends CharacterBody3D
class_name RonecaPlayer

signal health_changed(value: int)
signal ammo_changed(value: int)
signal reload_state_changed(is_reloading: bool)
signal hit_confirmed
signal headshot_confirmed
signal shot_fired
signal empty_triggered
signal damage_taken(amount: int)
signal player_defeated

@export var walk_speed := 5.2
@export var sprint_speed := 8.0
@export var mouse_sensitivity := 0.0022
@export var touch_sensitivity := 0.0035
@export var max_health := 100
@export var magazine_size := 30

var health := 100
var ammo := 30
var reserve_ammo := 120
var gravity := 18.0
var is_sprinting := false
var mobile_sprint := false
var is_aiming := false
var third_person := false
var reloading := false
var fire_cooldown := 0.0
var empty_trigger_cooldown := 0.0
var muzzle_flash_time := 0.0
var muzzle_flash: MeshInstance3D
var pitch := 0.0
var camera_recoil := 0.0
var mobile_move := Vector2.ZERO
var camera_pivot: Node3D
var camera: Camera3D
var soldier_visual: Node3D
var first_person_weapon: Node3D
var walk_phase := 0.0
var weapon_rest_position := Vector3.ZERO
var camera_rest_position := Vector3.ZERO
var weapon_recoil_tween: Tween
var weapon_reload_tween: Tween
var magazine_reload_tween: Tween
var weapon_magazine: MeshInstance3D
var magazine_rest_position := Vector3.ZERO
var shot_rng := RandomNumberGenerator.new()

func _ready() -> void:
	max_health = maxi(1, max_health)
	magazine_size = maxi(1, magazine_size)
	health = max_health
	ammo = magazine_size
	reserve_ammo = clampi(reserve_ammo, 0, 240)
	shot_rng.randomize()
	_build_body()
	health_changed.emit(health)
	ammo_changed.emit(ammo)

func _mat(color: Color, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metal
	m.roughness = 0.72
	return m

func _piece(parent: Node3D, mesh_resource: PrimitiveMesh, pos: Vector3, mat: Material, label: String) -> void:
	var item := MeshInstance3D.new()
	item.name = label
	item.mesh = mesh_resource
	item.position = pos
	item.material_override = mat
	parent.add_child(item)

func _build_body() -> void:
	soldier_visual = Node3D.new()
	soldier_visual.name = "Rafael_Roneca_3D"
	add_child(soldier_visual)
	var uniform := _mat(Color(0.16, 0.22, 0.17))
	var armor := _mat(Color(0.085, 0.12, 0.105), 0.18)
	var dark := _mat(Color(0.045, 0.06, 0.052), 0.35)
	var skin := _mat(Color(0.48, 0.31, 0.21))
	var torso := BoxMesh.new()
	torso.size = Vector3(0.78, 0.76, 0.4)
	_piece(soldier_visual, torso, Vector3(0, 1.18, 0), uniform, "Uniform_Torso")
	var vest := BoxMesh.new()
	vest.size = Vector3(0.84, 0.56, 0.46)
	_piece(soldier_visual, vest, Vector3(0, 1.22, -0.015), armor, "Tactical_Vest")
	for side in [-1.0, 1.0]:
		var leg := BoxMesh.new()
		leg.size = Vector3(0.3, 0.72, 0.34)
		_piece(soldier_visual, leg, Vector3(side * 0.22, 0.48, 0), uniform, "Combat_Trousers")
		var boot := BoxMesh.new()
		boot.size = Vector3(0.34, 0.18, 0.46)
		_piece(soldier_visual, boot, Vector3(side * 0.22, 0.12, -0.06), dark, "Combat_Boot")
		var arm := CapsuleMesh.new()
		arm.radius = 0.13
		arm.height = 0.68
		_piece(soldier_visual, arm, Vector3(side * 0.5, 1.17, 0), uniform, "Sleeve")
	var head := SphereMesh.new()
	head.radius = 0.21
	head.height = 0.42
	_piece(soldier_visual, head, Vector3(0, 1.88, 0), skin, "Head")
	var helmet := SphereMesh.new()
	helmet.radius = 0.25
	helmet.height = 0.28
	_piece(soldier_visual, helmet, Vector3(0, 2.03, 0.015), dark, "Combat_Helmet")
	var pack := BoxMesh.new()
	pack.size = Vector3(0.46, 0.62, 0.24)
	_piece(soldier_visual, pack, Vector3(0, 1.24, 0.29), dark, "Field_Backpack")
	var badge := BoxMesh.new()
	badge.size = Vector3(0.2, 0.12, 0.025)
	_piece(soldier_visual, badge, Vector3(0, 1.36, -0.25), _mat(Color(0.62, 0.68, 0.48), 0.2), "Roneca_Insignia")

	var collision := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.38
	shape.height = 1.9
	collision.shape = shape
	collision.position.y = 0.95
	add_child(collision)
	camera_pivot = Node3D.new()
	camera_pivot.position.y = 1.58
	add_child(camera_pivot)
	camera = Camera3D.new()
	camera.current = true
	camera_pivot.add_child(camera)
	_build_first_person_weapon()
	_set_camera_mode()

func _build_first_person_weapon() -> void:
	first_person_weapon = Node3D.new()
	first_person_weapon.position = Vector3(0.28, -0.25, -0.52)
	weapon_rest_position = first_person_weapon.position
	camera.add_child(first_person_weapon)
	var gun := _mat(Color(0.07, 0.08, 0.075), 0.65)
	var grip := _mat(Color(0.12, 0.13, 0.11))
	var receiver := BoxMesh.new()
	receiver.size = Vector3(0.14, 0.15, 0.48)
	_piece(first_person_weapon, receiver, Vector3.ZERO, gun, "Rifle_Receiver")
	var barrel := CylinderMesh.new()
	barrel.top_radius = 0.025
	barrel.bottom_radius = 0.025
	barrel.height = 0.48
	_piece(first_person_weapon, barrel, Vector3(0, 0.01, -0.43), gun, "Rifle_Barrel")
	first_person_weapon.get_node("Rifle_Barrel").rotation_degrees.x = 90.0
	var stock := BoxMesh.new()
	stock.size = Vector3(0.12, 0.13, 0.27)
	_piece(first_person_weapon, stock, Vector3(0, -0.01, 0.31), grip, "Rifle_Stock")
	var magazine := BoxMesh.new()
	magazine.size = Vector3(0.09, 0.24, 0.12)
	_piece(first_person_weapon, magazine, Vector3(0, -0.17, 0.07), grip, "Rifle_Magazine")
	weapon_magazine = first_person_weapon.get_node("Rifle_Magazine") as MeshInstance3D
	magazine_rest_position = weapon_magazine.position
	var optic := BoxMesh.new()
	optic.size = Vector3(0.07, 0.08, 0.1)
	_piece(first_person_weapon, optic, Vector3(0, 0.11, -0.04), gun, "Optic")
	var foregrip := BoxMesh.new()
	foregrip.size = Vector3(0.1, 0.14, 0.16)
	_piece(first_person_weapon, foregrip, Vector3(0, -0.12, -0.2), grip, "Foregrip")
	var flash_mesh := SphereMesh.new()
	flash_mesh.radius = 0.075
	flash_mesh.height = 0.15
	muzzle_flash = MeshInstance3D.new()
	muzzle_flash.name = "Muzzle_Flash"
	muzzle_flash.mesh = flash_mesh
	muzzle_flash.material_override = _mat(Color(1.0, 0.72, 0.22), 0.0)
	muzzle_flash.position = Vector3(0, 0.01, -0.72)
	muzzle_flash.visible = false
	first_person_weapon.add_child(muzzle_flash)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_apply_look(event.relative * mouse_sensitivity)
	elif event is InputEventScreenDrag:
		var viewport_size := get_viewport().get_visible_rect().size
		if event.position.x > viewport_size.x * 0.48 and event.position.y < viewport_size.y - 205.0:
			_apply_look(event.relative * touch_sensitivity)
	if event is InputEventKey and event.pressed and event.keycode == KEY_V:
		toggle_camera()
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		fire_weapon()

func _apply_look(delta: Vector2) -> void:
	rotate_y(-delta.x)
	pitch = clampf(pitch - delta.y, -1.35, 1.35)
	camera_pivot.rotation.x = pitch + camera_recoil

func set_mobile_sprint(enabled: bool) -> void:
	mobile_sprint = enabled

func set_mobile_move(value: Vector2) -> void:
	mobile_move = value.limit_length(1.0)

func _physics_process(delta: float) -> void:
	fire_cooldown = maxf(0.0, fire_cooldown - delta)
	empty_trigger_cooldown = maxf(0.0, empty_trigger_cooldown - delta)
	muzzle_flash_time = maxf(0.0, muzzle_flash_time - delta)
	if is_instance_valid(muzzle_flash):
		muzzle_flash.visible = muzzle_flash_time > 0.0 and not third_person
	var keyboard := Vector2(
		Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
		Input.get_action_strength("move_back") - Input.get_action_strength("move_forward")
	)
	var input := (keyboard + mobile_move).limit_length(1.0)
	var direction := (transform.basis * Vector3(input.x, 0.0, input.y)).normalized()
	# Mirar e correr são estados exclusivos: prioriza precisão ao manter a mira.
	is_sprinting = (Input.is_key_pressed(KEY_SHIFT) or mobile_sprint) and input.length() > 0.1 and not is_aiming
	camera_recoil = move_toward(camera_recoil, 0.0, delta * 0.11)
	if is_instance_valid(camera_pivot):
		camera_pivot.rotation.x = pitch + camera_recoil
	if is_instance_valid(camera):
		var target_fov := 82.0 if is_sprinting else (52.0 if is_aiming else 75.0)
		camera.fov = lerpf(camera.fov, target_fov, minf(1.0, delta * 8.0))
	var speed := sprint_speed if is_sprinting else walk_speed
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = -0.2
	move_and_slide()
	_adjust_third_person_camera()
	if is_instance_valid(camera) and not third_person:
		var bob_amount := 0.035 if is_sprinting else 0.018
		if is_aiming:
			bob_amount *= 0.28
		var camera_bob := sin(walk_phase * 2.0) * bob_amount if input.length() > 0.1 else 0.0
		camera.position.y = lerpf(camera.position.y, camera_rest_position.y + camera_bob, minf(1.0, delta * 10.0))
	if input.length() > 0.1:
		walk_phase += delta * (12.0 if is_sprinting else 8.0)
		soldier_visual.position.y = absf(sin(walk_phase)) * 0.035
	else:
		soldier_visual.position.y = move_toward(soldier_visual.position.y, 0.0, delta * 0.1)
	if is_instance_valid(first_person_weapon) and not third_person:
		var sway_strength := 0.28 if is_aiming else 1.0
		var movement_sway := 1.0 if input.length() > 0.1 else 0.18
		var target_sway := Vector3(sin(walk_phase * 0.5) * 0.012, 0.0, sin(walk_phase) * 0.018) * sway_strength * movement_sway
		first_person_weapon.rotation = first_person_weapon.rotation.lerp(target_sway, minf(1.0, delta * 7.0))

func _adjust_third_person_camera() -> void:
	if not third_person or not is_instance_valid(camera) or not is_instance_valid(camera_pivot):
		return
	camera.position = Vector3(0.0, 1.0, 4.2)
	var desired_position := camera.global_position
	var ray := PhysicsRayQueryParameters3D.create(camera_pivot.global_position, desired_position)
	ray.exclude = [self]
	ray.collision_mask = 1
	var obstruction := get_world_3d().direct_space_state.intersect_ray(ray)
	if not obstruction.is_empty():
		camera.global_position = obstruction.position + obstruction.normal * 0.18

func _set_camera_mode() -> void:
	if camera == null:
		return
	soldier_visual.visible = third_person
	first_person_weapon.visible = not third_person
	if third_person:
		camera.position = Vector3(0.0, 1.0, 4.2)
		camera.rotation = Vector3(-0.12, 0.0, 0.0)
	else:
		camera.position = Vector3.ZERO
		camera.rotation = Vector3.ZERO
	camera_rest_position = camera.position

func toggle_camera() -> void:
	third_person = !third_person
	_set_camera_mode()

func toggle_aim() -> void:
	is_aiming = !is_aiming

func fire_weapon() -> void:
	if reloading or fire_cooldown > 0.0:
		return
	if ammo <= 0:
		if reserve_ammo > 0:
			reload_weapon()
		elif empty_trigger_cooldown <= 0.0:
			empty_trigger_cooldown = 0.55
			empty_triggered.emit()
		return
	ammo -= 1
	fire_cooldown = 0.105
	ammo_changed.emit(ammo)
	shot_fired.emit()
	camera_recoil = maxf(camera_recoil - (0.008 if is_aiming else 0.014), -0.055)
	_play_weapon_recoil()
	muzzle_flash_time = 0.055
	var from := camera.global_position
	var spread := 0.0015 if is_aiming else 0.009
	var movement_amount := mobile_move.length()
	var keyboard_amount := Vector2(Input.get_action_strength("move_right") - Input.get_action_strength("move_left"), Input.get_action_strength("move_back") - Input.get_action_strength("move_forward")).length()
	if maxf(movement_amount, keyboard_amount) > 0.1:
		spread += 0.0035 if is_aiming else 0.006
	if is_sprinting:
		spread += 0.008
	var shot_direction := -camera.global_transform.basis.z
	shot_direction += camera.global_transform.basis.x * shot_rng.randf_range(-spread, spread)
	shot_direction += camera.global_transform.basis.y * shot_rng.randf_range(-spread, spread)
	shot_direction = shot_direction.normalized()
	var to := from + shot_direction * 100.0
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [self]
	var result := get_world_3d().direct_space_state.intersect_ray(query)
	if result and result.collider.has_method("take_damage"):
		var is_headshot := result.collider is Node3D and result.position.y >= result.collider.global_position.y + 1.62
		var damage := 68 if is_headshot else 34
		result.collider.take_damage(damage)
		hit_confirmed.emit()
		if is_headshot:
			headshot_confirmed.emit()

func _play_weapon_recoil() -> void:
	if not is_instance_valid(first_person_weapon):
		return
	if weapon_recoil_tween and weapon_recoil_tween.is_running():
		weapon_recoil_tween.kill()
	weapon_recoil_tween = create_tween()
	weapon_recoil_tween.tween_property(first_person_weapon, "position", weapon_rest_position + Vector3(0, 0, 0.12), 0.045)
	weapon_recoil_tween.tween_property(first_person_weapon, "position", weapon_rest_position, 0.11).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func restore_health(amount: int) -> int:
	var previous_health := health
	health = mini(max_health, health + maxi(0, amount))
	var restored := health - previous_health
	if restored > 0:
		health_changed.emit(health)
	return restored

func add_reserve_ammo(amount: int) -> int:
	var previous_reserve := reserve_ammo
	reserve_ammo = mini(240, reserve_ammo + maxi(0, amount))
	var added := reserve_ammo - previous_reserve
	if added > 0:
		ammo_changed.emit(ammo)
	return added

func reload_weapon() -> void:
	if reloading or ammo == magazine_size or reserve_ammo <= 0:
		return
	reloading = true
	reload_state_changed.emit(true)
	if is_instance_valid(first_person_weapon) and not third_person:
		if weapon_reload_tween and weapon_reload_tween.is_running():
			weapon_reload_tween.kill()
		weapon_reload_tween = create_tween()
		weapon_reload_tween.tween_property(first_person_weapon, "position", weapon_rest_position + Vector3(0.0, -0.14, 0.12), 0.24).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		weapon_reload_tween.tween_interval(0.92)
		weapon_reload_tween.tween_property(first_person_weapon, "position", weapon_rest_position, 0.32).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if is_instance_valid(weapon_magazine) and not third_person:
		if magazine_reload_tween and magazine_reload_tween.is_running():
			magazine_reload_tween.kill()
		magazine_reload_tween = create_tween()
		magazine_reload_tween.tween_property(weapon_magazine, "position", magazine_rest_position + Vector3(0.0, -0.20, 0.05), 0.28).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		magazine_reload_tween.tween_interval(0.82)
		magazine_reload_tween.tween_property(weapon_magazine, "position", magazine_rest_position, 0.36).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await get_tree().create_timer(1.65, false).timeout
	if not is_inside_tree():
		return
	var needed := magazine_size - ammo
	var loaded := mini(needed, reserve_ammo)
	ammo += loaded
	reserve_ammo -= loaded
	reloading = false
	reload_state_changed.emit(false)
	ammo_changed.emit(ammo)

func take_damage(amount: int) -> void:
	if health <= 0:
		return
	var actual_damage := mini(maxi(0, amount), health)
	if actual_damage <= 0:
		return
	health -= actual_damage
	health_changed.emit(health)
	damage_taken.emit(actual_damage)
	if health <= 0:
		player_defeated.emit()
