extends Node3D

var player: RonecaPlayer
var enemies_remaining := 5
var status_label: Label
var ammo_label: Label
var health_label: Label
var objective_label: Label
var enemy_container: Node3D

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_build_environment()
	_build_player()
	_build_enemies()
	_build_hud()

func _build_environment() -> void:
	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = ProceduralSkyMaterial.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.42, 0.48, 0.52)
	env.ambient_light_energy = 0.65
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -32, 0)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	add_child(sun)

	_add_box(self, Vector3(0, -0.5, 0), Vector3(90, 1, 90), Color(0.16, 0.19, 0.17), true)
	_add_box(self, Vector3(0, 1.5, -22), Vector3(42, 3, 1), Color(0.25, 0.27, 0.26), true)
	_add_box(self, Vector3(-21, 1.5, 0), Vector3(1, 3, 44), Color(0.25, 0.27, 0.26), true)
	_add_box(self, Vector3(21, 1.5, 0), Vector3(1, 3, 44), Color(0.25, 0.27, 0.26), true)
	for i in range(8):
		var x := -15.0 + float(i) * 4.2
		_add_box(self, Vector3(x, 0.65, -8.0), Vector3(2.8, 1.3, 1.1), Color(0.28, 0.30, 0.27), true)
	_add_box(self, Vector3(7, 1.2, 8), Vector3(5, 2.4, 2), Color(0.20, 0.24, 0.22), true)
	_add_box(self, Vector3(-9, 0.8, 12), Vector3(3.5, 1.6, 1.5), Color(0.28, 0.22, 0.16), true)

func _add_box(parent: Node3D, pos: Vector3, size: Vector3, color: Color, collision: bool) -> void:
	var body := StaticBody3D.new() if collision else Node3D.new()
	body.position = pos
	parent.add_child(body)
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.88
	mesh.material_override = mat
	body.add_child(mesh)
	if collision:
		var shape := CollisionShape3D.new()
		var box_shape := BoxShape3D.new()
		box_shape.size = size
		shape.shape = box_shape
		body.add_child(shape)

func _build_player() -> void:
	player = RonecaPlayer.new()
	player.position = Vector3(0, 0.1, 15)
	add_child(player)
	player.health_changed.connect(_on_health_changed)
	player.ammo_changed.connect(_on_ammo_changed)
	player.hit_confirmed.connect(_on_hit_confirmed)

func _build_enemies() -> void:
	enemy_container = Node3D.new()
	enemy_container.name = "Hostiles"
	add_child(enemy_container)
	var positions := [Vector3(-12, 0, -12), Vector3(-5, 0, -17), Vector3(5, 0, -16), Vector3(13, 0, -11), Vector3(0, 0, -5)]
	for pos in positions:
		var enemy := RonecaEnemy.new()
		enemy.position = pos
		enemy.target = player
		enemy.defeated.connect(_on_enemy_defeated)
		enemy_container.add_child(enemy)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(22, 18)
	panel.size = Vector2(360, 132)
	layer.add_child(panel)
	var vbox := VBoxContainer.new()
	panel.add_child(vbox)
	var title := Label.new()
	title.text = "OPERAÇÃO RONECA 3D  //  2032"
	title.add_theme_font_size_override("font_size", 19)
	vbox.add_child(title)
	objective_label = Label.new()
	objective_label.text = "OBJETIVO: neutralize os hostis"
	vbox.add_child(objective_label)
	health_label = Label.new()
	health_label.text = "VIDA: 100"
	vbox.add_child(health_label)
	ammo_label = Label.new()
	ammo_label.text = "MUNIÇÃO: 30 / 120"
	vbox.add_child(ammo_label)
	status_label = Label.new()
	status_label.text = "V: alternar câmera  |  Clique: disparar  |  R: recarregar"
	status_label.position = Vector2(22, 665)
	layer.add_child(status_label)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_R and is_instance_valid(player):
		player.reload_weapon()
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _on_health_changed(value: int) -> void:
	if is_instance_valid(health_label):
		health_label.text = "VIDA: %d" % value

func _on_ammo_changed(value: int) -> void:
	if is_instance_valid(ammo_label):
		ammo_label.text = "MUNIÇÃO: %d / %d" % [value, player.reserve_ammo]

func _on_hit_confirmed() -> void:
	if is_instance_valid(status_label):
		status_label.text = "ALVO ATINGIDO"

func _on_enemy_defeated() -> void:
	enemies_remaining -= 1
	objective_label.text = "HOSTIS RESTANTES: %d" % enemies_remaining
	if enemies_remaining <= 0:
		objective_label.text = "OBJETIVO CONCLUÍDO: área segura"
		status_label.text = "PRIMEIRA OPERAÇÃO CONCLUÍDA"
