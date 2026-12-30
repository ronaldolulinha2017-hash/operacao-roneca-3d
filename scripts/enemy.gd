extends CharacterBody3D
class_name RonecaEnemy

signal defeated

@export var max_health := 100
@export var move_speed := 2.3
@export var attack_range := 17.0
var health := 100
var target: Node3D
var attack_timer := 0.0
var gravity := 18.0
var body_mesh: MeshInstance3D

func _ready() -> void:
	health = max_health
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.36
	capsule.height = 1.75
	body_mesh = MeshInstance3D.new()
	body_mesh.mesh = capsule
	body_mesh.position.y = 0.88
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.24, 0.10, 0.075)
	mat.roughness = 0.9
	body_mesh.material_override = mat
	add_child(body_mesh)
	var collision := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.36
	shape.height = 1.75
	collision.shape = shape
	collision.position.y = 0.88
	add_child(collision)

func _physics_process(delta: float) -> void:
	if not is_instance_valid(target):
		return
	attack_timer = maxf(0.0, attack_timer - delta)
	var offset := target.global_position - global_position
	var distance := offset.length()
	if distance > 7.0:
		var direction := offset.normalized()
		velocity.x = direction.x * move_speed
		velocity.z = direction.z * move_speed
		look_at(Vector3(target.global_position.x, global_position.y, target.global_position.z), Vector3.UP)
	else:
		velocity.x = move_toward(velocity.x, 0.0, move_speed * delta * 3.0)
		velocity.z = move_toward(velocity.z, 0.0, move_speed * delta * 3.0)
		if attack_timer <= 0.0:
			attack_timer = 1.25
			if target.has_method("take_damage"):
				target.take_damage(8)
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = -0.2
	move_and_slide()

func take_damage(amount: int) -> void:
	health -= amount
	if health <= 0:
		defeated.emit()
		queue_free()
	else:
		var mat := body_mesh.material_override as StandardMaterial3D
		mat.albedo_color = Color(0.65, 0.12, 0.08)
