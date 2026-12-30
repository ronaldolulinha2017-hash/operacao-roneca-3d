extends CharacterBody3D
class_name RonecaEnemy

signal defeated

@export var max_health := 100
@export var move_speed := 2.3
@export var attack_range := 15.0
var health := 100
var target: Node3D
var attack_timer := 0.8
var gravity := 18.0
var visual: Node3D
var uniform_material: StandardMaterial3D
var armor_material: StandardMaterial3D
var walk_phase := 0.0
var stagger_time := 0.0
var is_defeated := false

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
	health = max_health
	_build_soldier()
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
		_part(visual, leg, Vector3(side * 0.22, 0.46, 0), uniform_material, "Leg")
		var boot := BoxMesh.new()
		boot.size = Vector3(0.34, 0.17, 0.43)
		_part(visual, boot, Vector3(side * 0.22, 0.11, -0.04), dark, "Boot")
		var arm := CapsuleMesh.new()
		arm.radius = 0.125
		arm.height = 0.65
		_part(visual, arm, Vector3(side * 0.5, 1.15, -0.02), uniform_material, "Arm")
	var head := SphereMesh.new()
	head.radius = 0.2
	head.height = 0.4
	_part(visual, head, Vector3(0, 1.85, 0), skin, "Head")
	var helmet := SphereMesh.new()
	helmet.radius = 0.24
	helmet.height = 0.27
	_part(visual, helmet, Vector3(0, 2.0, 0.015), dark, "Helmet")
	var pack := BoxMesh.new()
	pack.size = Vector3(0.42, 0.58, 0.22)
	_part(visual, pack, Vector3(0, 1.2, 0.28), dark, "Field_Pack")
	var rifle := BoxMesh.new()
	rifle.size = Vector3(0.11, 0.11, 0.7)
	_part(visual, rifle, Vector3(0.27, 1.05, -0.34), dark, "Rifle")

func _physics_process(delta: float) -> void:
	if is_defeated or not is_instance_valid(target):
		return
	attack_timer = maxf(0.0, attack_timer - delta)
	stagger_time = maxf(0.0, stagger_time - delta)
	var offset := target.global_position - global_position
	var distance := offset.length()
	var flat_direction := Vector3(offset.x, 0.0, offset.z).normalized()
	if distance > attack_range:
		velocity.x = flat_direction.x * move_speed
		velocity.z = flat_direction.z * move_speed
		look_at(Vector3(target.global_position.x, global_position.y, target.global_position.z), Vector3.UP)
	elif distance > 8.0:
		velocity.x = move_toward(velocity.x, 0.0, move_speed * delta * 3.0)
		velocity.z = move_toward(velocity.z, 0.0, move_speed * delta * 3.0)
		look_at(Vector3(target.global_position.x, global_position.y, target.global_position.z), Vector3.UP)
		if attack_timer <= 0.0:
			attack_timer = 1.65
			if target.has_method("take_damage"):
				target.take_damage(6)
	else:
		velocity.x = flat_direction.x * move_speed * 0.35
		velocity.z = flat_direction.z * move_speed * 0.35
		look_at(Vector3(target.global_position.x, global_position.y, target.global_position.z), Vector3.UP)
		if attack_timer <= 0.0:
			attack_timer = 1.2
			if target.has_method("take_damage"):
				target.take_damage(9)
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = -0.2
	move_and_slide()
	if Vector2(velocity.x, velocity.z).length() > 0.2:
		walk_phase += delta * 8.5
		visual.position.y = absf(sin(walk_phase)) * 0.035
	else:
		visual.position.y = move_toward(visual.position.y, 0.0, delta * 0.1)

func take_damage(amount: int) -> void:
	if is_defeated:
		return
	health -= amount
	armor_material.albedo_color = Color(0.55, 0.16, 0.1)
	if health <= 0:
		is_defeated = true
		defeated.emit()
		var tween := create_tween()
		tween.tween_property(visual, "rotation:z", -1.25, 0.35)
		tween.parallel().tween_property(visual, "position:y", -0.65, 0.35)
		tween.tween_callback(queue_free)
	else:
		stagger_time = 0.18
		velocity += -global_transform.basis.z * 1.5
		await get_tree().create_timer(0.18).timeout
		if is_instance_valid(armor_material):
			armor_material.albedo_color = Color(0.12, 0.075, 0.06)
