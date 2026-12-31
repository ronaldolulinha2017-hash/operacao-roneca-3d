extends CharacterBody3D
class_name RonecaEnemy

signal defeated

@export var max_health := 100
@export var move_speed := 2.3
@export var attack_range := 12.0
var health := 100
var target: Node3D
var attack_timer := 0.8
var gravity := 18.0
var visual: Node3D
var uniform_material: StandardMaterial3D
var armor_material: StandardMaterial3D
var walk_phase := 0.0
var stagger_time := 0.0
var hit_flash_time := 0.0
var is_defeated := false
var strafe_direction := 1.0
var strafe_timer := 1.2
var tracer_timer := 0.0
var tracer_instance: MeshInstance3D
var health_bar_root: Node3D
var health_bar_fill: MeshInstance3D
var health_bar_timer := 0.0
var enemy_legs: Array[MeshInstance3D] = []
var enemy_arms: Array[MeshInstance3D] = []
var enemy_rifle: MeshInstance3D
var enemy_head: MeshInstance3D
var rifle_rest_position := Vector3(0.27, 1.05, -0.34)

func _mat(color: Color, metal := 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metal
	material.roughness = 0.78
	return material

func _part(parent: Node3D, mesh_resource: PrimitiveMesh, pos: Vector3, material: Material, label: String) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.name = label
	item.mesh = mesh_resource
	item.position = pos
	item.material_override = material
	parent.add_child(item)
	return item

func _ready() -> void:
	max_health = maxi(1, max_health)
	health = max_health
	# Cada hostil inicia com ritmo e direção próprios para evitar ataques sincronizados.
	strafe_direction = -1.0 if randf() < 0.5 else 1.0
	strafe_timer = randf_range(0.35, 1.5)
	attack_timer = randf_range(0.4, 1.2)
	_build_soldier()
	_build_shot_tracer()
	_build_health_bar()
	var collision := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.36
	shape.height = 1.8
	collision.shape = shape
	collision.position.y = 0.9
	add_child(collision)

func _build_soldier() -> void:
	visual = Node3D.new()
	visual.name = "Hostile_Soldier_Model"
	add_child(visual)
	uniform_material = _mat(Color(0.24, 0.105, 0.075))
	armor_material = _mat(Color(0.12, 0.075, 0.06), 0.12)
	var dark := _mat(Color(0.055, 0.052, 0.048), 0.2)
	var skin := _mat(Color(0.38, 0.25, 0.18))
	var torso := BoxMesh.new()
	torso.size = Vector3(0.76, 0.74, 0.4)
	_part(visual, torso, Vector3(0, 1.16, 0), uniform_material, "Combat_Uniform")
	var vest := BoxMesh.new()
	vest.size = Vector3(0.82, 0.54, 0.45)
	_part(visual, vest, Vector3(0, 1.2, -0.02), armor_material, "Body_Armor")
	for side in [-1.0, 1.0]:
		var leg := BoxMesh.new()
		leg.size = Vector3(0.3, 0.7, 0.33)
		var leg_instance := _part(visual, leg, Vector3(side * 0.22, 0.46, 0), uniform_material, "Leg")
		enemy_legs.append(leg_instance)
		var boot := BoxMesh.new()
		boot.size = Vector3(0.34, 0.17, 0.43)
		_part(visual, boot, Vector3(side * 0.22, 0.11, -0.04), dark, "Boot")
		var arm := CapsuleMesh.new()
		arm.radius = 0.125
		arm.height = 0.65
		var arm_instance := _part(visual, arm, Vector3(side * 0.5, 1.15, -0.02), uniform_material, "Arm")
		enemy_arms.append(arm_instance)
	var head := SphereMesh.new()
	head.radius = 0.2
	head.height = 0.4
	enemy_head = _part(visual, head, Vector3(0, 1.85, 0), skin, "Head")
	var helmet := SphereMesh.new()
	helmet.radius = 0.24
	helmet.height = 0.27
	_part(visual, helmet, Vector3(0, 2.0, 0.015), dark, "Helmet")
	var pack := BoxMesh.new()
	pack.size = Vector3(0.42, 0.58, 0.22)
	_part(visual, pack, Vector3(0, 1.2, 0.28), dark, "Field_Pack")
	var rifle := BoxMesh.new()
	rifle.size = Vector3(0.11, 0.11, 0.7)
	enemy_rifle = _part(visual, rifle, rifle_rest_position, dark, "Rifle")

func _has_line_of_sight() -> bool:
	if not is_instance_valid(target):
		return false
	var origin := global_position + Vector3(0, 1.35, 0)
	var destination := target.global_position + Vector3(0, 1.15, 0)
	var query := PhysicsRayQueryParameters3D.create(origin, destination)
	query.exclude = [self]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or hit.collider == target

func _choose_combat_strafe(flat_direction: Vector3) -> Vector3:
	# Verifica os dois lados antes de se deslocar lateralmente durante o tiroteio.
	var side := Vector3(-flat_direction.z, 0.0, flat_direction.x)
	var origin := global_position + Vector3(0, 0.95, 0)
	var space := get_world_3d().direct_space_state
	var left_query := PhysicsRayQueryParameters3D.create(origin, origin + side * 1.35)
	left_query.exclude = [self]
	var right_query := PhysicsRayQueryParameters3D.create(origin, origin - side * 1.35)
	right_query.exclude = [self]
	var left_blocked := not space.intersect_ray(left_query).is_empty()
	var right_blocked := not space.intersect_ray(right_query).is_empty()
	if left_blocked and not right_blocked:
		return -side
	if right_blocked and not left_blocked:
		return side
	if left_blocked and right_blocked:
		return Vector3.ZERO
	return side * strafe_direction

func _turn_toward_direction(direction: Vector3, delta: float, turn_speed: float) -> void:
	var flat_direction := Vector3(direction.x, 0.0, direction.z)
	if flat_direction.length_squared() < 0.0001:
		return
	flat_direction = flat_direction.normalized()
	var desired_yaw := atan2(-flat_direction.x, -flat_direction.z)
	rotation.y = rotate_toward(rotation.y, desired_yaw, delta * turn_speed)

func _physics_process(delta: float) -> void:
	if is_defeated or not is_instance_valid(target):
		return
	attack_timer = maxf(0.0, attack_timer - delta)
	tracer_timer = maxf(0.0, tracer_timer - delta)
	health_bar_timer = maxf(0.0, health_bar_timer - delta)
	if is_instance_valid(health_bar_root):
		health_bar_root.visible = health_bar_timer > 0.0
		if is_instance_valid(target):
			health_bar_root.look_at(target.global_position + Vector3(0, 1.4, 0), Vector3.UP)
	if is_instance_valid(tracer_instance):
		tracer_instance.visible = tracer_timer > 0.0
	stagger_time = maxf(0.0, stagger_time - delta)
	if hit_flash_time > 0.0:
		hit_flash_time = maxf(0.0, hit_flash_time - delta)
		if hit_flash_time == 0.0 and is_instance_valid(armor_material):
			armor_material.albedo_color = Color(0.12, 0.075, 0.06)
	var offset := target.global_position - global_position
	var distance := offset.length()
	var flat_direction := Vector3(offset.x, 0.0, offset.z).normalized()
	var can_see_target := distance <= attack_range and _has_line_of_sight()
	# Inimigos muito feridos adotam uma postura mais baixa sob pressão.
	var should_crouch := health <= 25 and distance < 10.0
	var crouch_scale := 0.82 if should_crouch else 1.0
	visual.scale.y = lerpf(visual.scale.y, crouch_scale, minf(1.0, delta * 3.5))

	# Reação a impacto: interrompe o avanço por um instante antes de retomar o combate.
	if stagger_time > 0.0:
		velocity.x = move_toward(velocity.x, 0.0, move_speed * delta * 7.0)
		velocity.z = move_toward(velocity.z, 0.0, move_speed * delta * 7.0)
	elif not can_see_target:
		var desired := flat_direction
		var space := get_world_3d().direct_space_state
		var probe_from := global_position + Vector3(0, 1.0, 0)
		var probe_to := probe_from + desired * 1.8
		var probe := PhysicsRayQueryParameters3D.create(probe_from, probe_to)
		probe.exclude = [self]
		var obstacle := space.intersect_ray(probe)
		if not obstacle.is_empty():
			var side := Vector3(-desired.z, 0, desired.x)
			var left_probe := PhysicsRayQueryParameters3D.create(probe_from, probe_from + side * 1.8)
			left_probe.exclude = [self]
			var right_probe := PhysicsRayQueryParameters3D.create(probe_from, probe_from - side * 1.8)
			right_probe.exclude = [self]
			var left_blocked := not space.intersect_ray(left_probe).is_empty()
			var right_blocked := not space.intersect_ray(right_probe).is_empty()
			if left_blocked and not right_blocked:
				desired = -side
			elif right_blocked and not left_blocked:
				desired = side
			else:
				desired = side if int(get_instance_id()) % 2 == 0 else -side
		velocity.x = desired.x * move_speed
		velocity.z = desired.z * move_speed
		if desired.length() > 0.1:
			_turn_toward_direction(desired, delta, 4.0)
	elif distance > 2.2:
		# Hostis tentam manter distância de combate e mudam de posição em vez de ficarem imóveis.
		strafe_timer -= delta
		if strafe_timer <= 0.0:
			strafe_timer = 1.0 + randf() * 1.4
			strafe_direction *= -1.0 if randf() < 0.72 else 1.0
		var lateral := _choose_combat_strafe(flat_direction)
		var movement := lateral * 0.72
		if health <= 25 and distance < 10.0:
			# Feridos recuam apenas quando o jogador está perto; não fogem para longe do combate.
			movement -= flat_direction * 0.95
		elif distance > 8.0:
			movement += flat_direction * 0.55
		elif distance < 5.0:
			movement -= flat_direction * 0.8
		if movement.length() > 1.0:
			movement = movement.normalized()
		velocity.x = move_toward(velocity.x, movement.x * move_speed, move_speed * delta * 3.0)
		velocity.z = move_toward(velocity.z, movement.z * move_speed, move_speed * delta * 3.0)
		_turn_toward_direction(flat_direction, delta, 5.0)
		if attack_timer <= 0.0:
			attack_timer = randf_range(1.45, 1.95)
			_show_shot_tracer()
			_show_muzzle_flash()
			_animate_rifle_recoil()
			if target.has_method("take_damage") and _enemy_shot_hits_target(distance):
				target.take_damage(6)
	else:
		velocity.x = flat_direction.x * move_speed * 0.25
		velocity.z = flat_direction.z * move_speed * 0.25
		# Mesmo no alcance corpo a corpo, o inimigo acompanha Rafael com rotação gradual.
		_turn_toward_direction(flat_direction, delta, 7.0)
		if attack_timer <= 0.0:
			attack_timer = randf_range(1.05, 1.4)
			if target.has_method("take_damage") and _enemy_melee_hits_target():
				target.take_damage(9)
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = -0.2
	move_and_slide()
	# A cabeça acompanha altura e direção lateral do alvo sem girar bruscamente.
	if is_instance_valid(enemy_head):
		var target_height := target.global_position.y + 1.15 - (global_position.y + 1.85)
		var head_pitch := clampf(atan2(target_height, maxf(distance, 0.5)), -0.28, 0.28) if can_see_target else 0.0
		var local_target := visual.to_local(target.global_position) if can_see_target else Vector3(0, 0, -1)
		var head_yaw := clampf(atan2(local_target.x, -local_target.z), -0.55, 0.55) if can_see_target else 0.0
		enemy_head.rotation.x = lerpf(enemy_head.rotation.x, head_pitch, minf(1.0, delta * 4.5))
		enemy_head.rotation.y = lerpf(enemy_head.rotation.y, head_yaw, minf(1.0, delta * 5.5))
	var horizontal_speed := Vector2(velocity.x, velocity.z).length()
	var stride := clampf(horizontal_speed / maxf(move_speed, 0.1), 0.0, 1.0)
	if horizontal_speed > 0.2:
		walk_phase += delta * (8.5 if horizontal_speed < 3.0 else 11.0)
		visual.position.y = absf(sin(walk_phase)) * 0.035
		for i in range(enemy_legs.size()):
			var phase_offset := 0.0 if i == 0 else PI
			enemy_legs[i].rotation.x = sin(walk_phase + phase_offset) * 0.34 * stride
	else:
		visual.position.y = move_toward(visual.position.y, 0.0, delta * 0.1)
		for leg_instance in enemy_legs:
			leg_instance.rotation.x = move_toward(leg_instance.rotation.x, 0.0, delta * 2.8)
	# Hostis levantam os braços para apontar o rifle quando têm linha de visão.
	for i in range(enemy_arms.size()):
		var arm_phase := PI if i == 0 else 0.0
		var walking_pose := sin(walk_phase + arm_phase) * 0.16 * stride if horizontal_speed > 0.2 else 0.0
		var combat_pose := -0.38 if can_see_target else walking_pose
		enemy_arms[i].rotation.x = lerpf(enemy_arms[i].rotation.x, combat_pose, minf(1.0, delta * 8.0))

func _show_muzzle_flash() -> void:
	# Clarão breve na ponta do rifle durante o disparo à distância.
	var flash := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.085
	sphere.height = 0.17
	flash.mesh = sphere
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(1.0, 0.72, 0.24)
	material.emission_enabled = true
	material.emission = Color(1.0, 0.48, 0.12)
	material.emission_energy_multiplier = 3.0
	flash.material_override = material
	flash.position = Vector3(0.27, 1.12, -0.78)
	visual.add_child(flash)
	var tween := create_tween()
	tween.tween_property(flash, "scale", Vector3(0.15, 0.15, 0.15), 0.065)
	tween.tween_callback(flash.queue_free)

func _animate_rifle_recoil() -> void:
	if not is_instance_valid(enemy_rifle):
		return
	var tween := create_tween()
	tween.tween_property(enemy_rifle, "position:z", rifle_rest_position.z + 0.09, 0.045)
	tween.tween_property(enemy_rifle, "position:z", rifle_rest_position.z, 0.12)

func _enemy_melee_hits_target() -> bool:
	# O golpe corpo a corpo exige proximidade real e não acerta automaticamente.
	var origin := global_position + Vector3(0, 1.0, 0)
	var destination := target.global_position + Vector3(0, 1.0, 0)
	var query := PhysicsRayQueryParameters3D.create(origin, destination)
	query.exclude = [self]
	var obstruction := get_world_3d().direct_space_state.intersect_ray(query)
	if not obstruction.is_empty() and obstruction.collider != target:
		return false
	var hit_chance := 0.82
	if target is CharacterBody3D:
		var target_body := target as CharacterBody3D
		var speed := Vector2(target_body.velocity.x, target_body.velocity.z).length()
		if speed > 4.0:
			hit_chance -= 0.30
		elif speed > 1.0:
			hit_chance -= 0.14
	return randf() < hit_chance

func _enemy_shot_hits_target(distance: float) -> bool:
	# Tiros inimigos ficam menos precisos a longa distância e contra um jogador em movimento.
	var hit_chance := 0.78 if distance <= 5.0 else (0.62 if distance <= 8.0 else 0.48)
	if target is CharacterBody3D:
		var target_body := target as CharacterBody3D
		var horizontal_speed := Vector2(target_body.velocity.x, target_body.velocity.z).length()
		if horizontal_speed > 4.0:
			hit_chance -= 0.22
		elif horizontal_speed > 1.0:
			hit_chance -= 0.10
	return randf() < clampf(hit_chance, 0.15, 0.85)

func _build_shot_tracer() -> void:
	tracer_instance = MeshInstance3D.new()
	tracer_instance.name = "Incoming_Shot_Tracer"
	var tracer_material := StandardMaterial3D.new()
	tracer_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tracer_material.albedo_color = Color(1.0, 0.48, 0.12, 1.0)
	tracer_material.emission_enabled = true
	tracer_material.emission = Color(1.0, 0.22, 0.035)
	tracer_material.emission_energy_multiplier = 2.5
	tracer_instance.material_override = tracer_material
	tracer_instance.visible = false
	add_child(tracer_instance)

func _show_shot_tracer() -> void:
	if not is_instance_valid(target) or not is_instance_valid(tracer_instance):
		return
	var beam := ImmediateMesh.new()
	beam.surface_begin(Mesh.PRIMITIVE_LINES)
	beam.surface_add_vertex(Vector3(0.28, 1.12, -0.45))
	beam.surface_add_vertex(to_local(target.global_position + Vector3(0, 1.1, 0)))
	beam.surface_end()
	tracer_instance.mesh = beam
	tracer_instance.visible = true
	tracer_timer = 0.09

func _build_health_bar() -> void:
	health_bar_root = Node3D.new()
	health_bar_root.name = "Enemy_Health_Bar"
	health_bar_root.position = Vector3(0, 2.35, 0)
	health_bar_root.visible = false
	add_child(health_bar_root)
	var background := MeshInstance3D.new()
	var background_mesh := BoxMesh.new()
	background_mesh.size = Vector3(0.96, 0.11, 0.055)
	background.mesh = background_mesh
	var background_material := StandardMaterial3D.new()
	background_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	background_material.albedo_color = Color(0.035, 0.035, 0.035, 0.92)
	background.material_override = background_material
	health_bar_root.add_child(background)
	health_bar_fill = MeshInstance3D.new()
	var fill_mesh := BoxMesh.new()
	fill_mesh.size = Vector3(0.88, 0.065, 0.07)
	health_bar_fill.mesh = fill_mesh
	var fill_material := StandardMaterial3D.new()
	fill_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fill_material.albedo_color = Color(0.18, 0.82, 0.28)
	health_bar_fill.material_override = fill_material
	health_bar_fill.position.z = -0.012
	health_bar_root.add_child(health_bar_fill)

func _update_health_bar() -> void:
	if not is_instance_valid(health_bar_root) or not is_instance_valid(health_bar_fill):
		return
	var ratio := clampf(float(health) / float(maxi(1, max_health)), 0.0, 1.0)
	health_bar_fill.scale.x = maxf(0.001, ratio)
	health_bar_fill.position.x = -0.44 * (1.0 - ratio)
	var fill_material := health_bar_fill.material_override as StandardMaterial3D
	if is_instance_valid(fill_material):
		if ratio <= 0.5:
			fill_material.albedo_color = Color(0.92, 0.16, 0.10).lerp(Color(1.0, 0.78, 0.12), ratio * 2.0)
		else:
			fill_material.albedo_color = Color(1.0, 0.78, 0.12).lerp(Color(0.20, 0.86, 0.30), (ratio - 0.5) * 2.0)
	health_bar_timer = 2.8
	health_bar_root.visible = health > 0

func take_damage(amount: int) -> void:
	if is_defeated or amount <= 0:
		return
	health = maxi(0, health - amount)
	_update_health_bar()
	if health <= 0:
		is_defeated = true
		defeated.emit()
		var tween := create_tween()
		tween.tween_property(visual, "rotation:z", -1.25, 0.35)
		tween.parallel().tween_property(visual, "position:y", -0.65, 0.35)
		tween.tween_callback(queue_free)
	else:
		armor_material.albedo_color = Color(0.55, 0.16, 0.1)
		stagger_time = 0.22
		attack_timer = maxf(attack_timer, 0.55)
		hit_flash_time = 0.14
		velocity += -global_transform.basis.z * 1.8
		# Reação visual curta ao impacto, com inclinação e recuperação suave do tronco.
		var impact_tween := create_tween()
		impact_tween.tween_property(visual, "rotation:x", -0.16, 0.055)
		impact_tween.tween_property(visual, "rotation:x", 0.0, 0.18)
