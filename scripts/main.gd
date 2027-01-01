extends Node3D

var player: RonecaPlayer
var enemies_remaining := 5
var mission_phase := 0
var second_wave_remaining := 0
var second_wave_timer := 45.0
var extraction_area: Area3D
var extraction_light: OmniLight3D
var extraction_ring: MeshInstance3D
var status_label: Label
var ammo_label: Label
var eliminations_label: Label
var accuracy_label: Label
var mission_timer_label: Label
var damage_taken_label: Label
var headshots_label: Label
var total_eliminations := 0
var total_damage_taken := 0
var shots_fired := 0
var shots_hit := 0
var headshots := 0
var mission_elapsed := 0.0
var missions_completed := 0
var best_mission_time := 0.0
var best_mission_rank := "NENHUMA"
var career_total_eliminations := 0
var career_total_headshots := 0
var campaign_progress := ConfigFile.new()
var health_label: Label
var objective_label: Label
var crosshair_label: Label
var hit_marker_timer := 0.0
var damage_flash_timer := 0.0
var damage_overlay: ColorRect
var victory_overlay: ColorRect
var defeat_overlay: ColorRect
var pause_overlay: ColorRect
var hud_layer: CanvasLayer
var enemy_container: Node3D
var ally_nodes: Array[Node3D] = []
var ally_fire_timers: Array[float] = []
var ally_walk_phases: Array[float] = []
var ally_recoil: Array[float] = []
var ally_target_cache: Array[Node3D] = []
var ally_target_scan_timers: Array[float] = []
var ally_offsets: Array[Vector3] = [Vector3(-2.4, 0, 2.8), Vector3(2.4, 0, 3.5), Vector3(0, 0, 5.2)]
var move_flags := {"up": false, "down": false, "left": false, "right": false}

func _ready() -> void:
	_load_campaign_progress()
	if not OS.has_feature("android"):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_build_environment()
	_build_player()
	_build_allies()
	_build_enemies()
	_build_ammo_pickups()
	_build_medkits()
	_build_extraction()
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
	# Cobertura, caixas de suprimentos e obstáculos espalhados pelo pátio.
	_add_box(self, Vector3(-16, 0.55, -2), Vector3(2.2, 1.1, 1.8), Color(0.22, 0.25, 0.21), true)
	_add_box(self, Vector3(15, 0.7, 3), Vector3(2.6, 1.4, 1.7), Color(0.25, 0.19, 0.13), true)
	_add_box(self, Vector3(-4, 0.45, -1), Vector3(1.5, 0.9, 1.2), Color(0.31, 0.25, 0.16), true)
	_add_box(self, Vector3(10, 0.45, -19), Vector3(2.0, 0.9, 1.4), Color(0.25, 0.27, 0.23), true)
	_add_box(self, Vector3(-14, 0.35, -20), Vector3(1.4, 0.7, 1.1), Color(0.29, 0.22, 0.15), true)
	_add_box(self, Vector3(0, 0.12, -25), Vector3(8, 0.24, 0.35), Color(0.12, 0.13, 0.12), true)
	_build_military_installation()
	_build_transport_vehicle()
	_build_sandbag_positions()


func _build_military_installation() -> void:
	# Torre de observação com estrutura, plataforma, guarda-corpo e escada.
	var tower_color := Color(0.19, 0.22, 0.19)
	var metal_color := Color(0.075, 0.09, 0.085)
	for x in [-1.8, 1.8]:
		for z in [-1.8, 1.8]:
			_add_box(self, Vector3(-16.0 + x, 3.0, -15.0 + z), Vector3(0.22, 6.0, 0.22), tower_color, true)
	_add_box(self, Vector3(-16, 5.4, -15), Vector3(4.4, 0.28, 4.4), metal_color, true)
	_add_box(self, Vector3(-16, 7.4, -15), Vector3(4.6, 0.22, 4.6), tower_color, true)
	for x in [-1.9, 1.9]:
		_add_box(self, Vector3(-16.0 + x, 6.05, -15), Vector3(0.12, 1.0, 4.0), metal_color, true)
	for z in [-1.9, 1.9]:
		_add_box(self, Vector3(-16, 6.05, -15.0 + z), Vector3(4.0, 1.0, 0.12), metal_color, true)
	for step in range(10):
		_add_box(self, Vector3(-13.3, 0.35 + float(step) * 0.52, -16.7 + float(step) * 0.16), Vector3(1.1, 0.12, 0.28), Color(0.12, 0.14, 0.13), true)
	_add_box(self, Vector3(-16, 8.0, -15), Vector3(0.18, 1.0, 0.18), Color(0.55, 0.12, 0.08), false)
	# Posto de comando baixo, com entrada reforçada.
	_add_box(self, Vector3(-15, 1.4, 8), Vector3(7.0, 2.8, 5.0), Color(0.20, 0.23, 0.21), true)
	_add_box(self, Vector3(-15, 2.9, 8), Vector3(7.5, 0.25, 5.5), Color(0.12, 0.15, 0.13), true)
	_add_box(self, Vector3(-15, 1.25, 5.45), Vector3(1.5, 2.3, 0.18), Color(0.07, 0.09, 0.08), true)
	_add_box(self, Vector3(-15, 2.1, 5.32), Vector3(1.1, 0.12, 0.06), Color(0.55, 0.13, 0.08), false)

func _build_transport_vehicle() -> void:
	# Caminhão militar parado; rodas e carroceria são elementos visuais.
	var body_color := Color(0.16, 0.21, 0.16)
	var dark_color := Color(0.045, 0.055, 0.05)
	_add_box(self, Vector3(13, 1.25, 13), Vector3(3.0, 0.55, 6.2), dark_color, true)
	_add_box(self, Vector3(13, 2.0, 14.2), Vector3(2.8, 1.45, 3.0), body_color, true)
	_add_box(self, Vector3(13, 2.0, 10.7), Vector3(2.8, 1.7, 2.0), body_color, true)
	_add_box(self, Vector3(13, 2.15, 10.0), Vector3(2.5, 0.18, 0.12), Color(0.07, 0.09, 0.08), false)
	for x in [11.35, 14.65]:
		for z in [10.8, 13.0, 15.2]:
			var wheel := MeshInstance3D.new()
			var wheel_mesh := CylinderMesh.new()
			wheel_mesh.top_radius = 0.58
			wheel_mesh.bottom_radius = 0.58
			wheel_mesh.height = 0.28
			wheel_mesh.radial_segments = 12
			wheel.mesh = wheel_mesh
			wheel.position = Vector3(x, 0.78, z)
			wheel.rotation_degrees.z = 90
			var wheel_mat := StandardMaterial3D.new()
			wheel_mat.albedo_color = dark_color
			wheel_mat.roughness = 1.0
			wheel.material_override = wheel_mat
			add_child(wheel)
	_add_box(self, Vector3(13, 2.95, 14.2), Vector3(2.65, 0.12, 2.8), Color(0.12, 0.16, 0.12), false)
	_add_box(self, Vector3(13, 2.8, 9.65), Vector3(0.35, 0.22, 0.15), Color(0.7, 0.48, 0.12), false)

func _build_sandbag_positions() -> void:
	var sandbag := Color(0.38, 0.34, 0.23)
	# Três posições defensivas em linhas quebradas para criar rotas de avanço.
	for i in range(5):
		_add_box(self, Vector3(-7.0 + float(i) * 1.25, 0.28, -2.8), Vector3(1.2, 0.55, 0.65), sandbag, true)
		_add_box(self, Vector3(6.0 + float(i) * 1.25, 0.28, -12.5), Vector3(1.2, 0.55, 0.65), sandbag, true)
	for i in range(3):
		_add_box(self, Vector3(2.0, 0.28, 3.0 + float(i) * 1.15), Vector3(0.65, 0.55, 1.1), sandbag, true)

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
	player.reload_state_changed.connect(_on_reload_state_changed)
	player.hit_confirmed.connect(_on_hit_confirmed)
	player.headshot_confirmed.connect(_on_headshot_confirmed)
	player.shot_fired.connect(_on_shot_fired)
	player.empty_triggered.connect(_on_empty_triggered)
	player.damage_taken.connect(_on_player_damaged)
	player.player_defeated.connect(_show_game_over_screen)


func _build_allies() -> void:
	var names := ["HELENA", "MARCOS", "VICTOR"]
	var uniforms := [Color(0.20, 0.27, 0.22), Color(0.25, 0.23, 0.17), Color(0.17, 0.24, 0.27)]
	for i in range(names.size()):
		var ally := Node3D.new()
		ally.name = "Aliado_" + names[i].capitalize()
		ally.position = player.position + ally_offsets[i]
		add_child(ally)
		_build_ally_model(ally, names[i], uniforms[i])
		ally_nodes.append(ally)
		ally_fire_timers.append(0.5 + float(i) * 0.45)
		ally_walk_phases.append(0.0)
		ally_recoil.append(0.0)
		ally_target_cache.append(null)
		# Distribui as verificações para evitar três picos de raycast no mesmo frame.
		ally_target_scan_timers.append(float(i) * 0.07)

func _build_ally_model(root: Node3D, callsign: String, uniform_color: Color) -> void:
	var uniform := StandardMaterial3D.new()
	uniform.albedo_color = uniform_color
	uniform.roughness = 0.82
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.035, 0.045, 0.04)
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color(0.48, 0.32, 0.23)
	_add_box(root, Vector3(0, 1.18, 0), Vector3(0.72, 0.76, 0.38), uniform_color, false)
	_add_box(root, Vector3(0, 1.22, -0.02), Vector3(0.78, 0.52, 0.43), Color(0.075, 0.10, 0.085), false)
	for side in [-1.0, 1.0]:
		_add_box(root, Vector3(side * 0.21, 0.48, 0), Vector3(0.28, 0.72, 0.32), uniform_color, false)
		root.get_child(root.get_child_count() - 1).name = "Leg_Left" if side < 0 else "Leg_Right"
		_add_box(root, Vector3(side * 0.21, 0.12, -0.05), Vector3(0.32, 0.18, 0.42), Color(0.035, 0.045, 0.04), false)
		var arm := MeshInstance3D.new()
		var arm_mesh := CapsuleMesh.new()
		arm_mesh.radius = 0.12
		arm_mesh.height = 0.62
		arm.mesh = arm_mesh
		arm.position = Vector3(side * 0.47, 1.15, -0.02)
		arm.material_override = uniform
		arm.name = "Arm_Left" if side < 0 else "Arm_Right"
		root.add_child(arm)
	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.19
	head_mesh.height = 0.38
	head.mesh = head_mesh
	head.position = Vector3(0, 1.84, 0)
	head.material_override = skin
	head.name = "Head"
	root.add_child(head)
	var helmet := MeshInstance3D.new()
	var helmet_mesh := SphereMesh.new()
	helmet_mesh.radius = 0.23
	helmet_mesh.height = 0.25
	helmet.mesh = helmet_mesh
	helmet.position = Vector3(0, 2.0, 0.015)
	helmet.material_override = dark
	root.add_child(helmet)
	# Faixa frontal do capacete, óculos de proteção e distintivos laterais.
	_add_box(root, Vector3(0, 2.015, -0.205), Vector3(0.31, 0.055, 0.035), Color(0.16, 0.18, 0.15), false)
	_add_box(root, Vector3(0, 1.88, -0.176), Vector3(0.30, 0.095, 0.045), Color(0.035, 0.045, 0.04), false)
	_add_box(root, Vector3(-0.16, 1.88, -0.202), Vector3(0.12, 0.075, 0.025), Color(0.12, 0.18, 0.16), false)
	_add_box(root, Vector3(0.16, 1.88, -0.202), Vector3(0.12, 0.075, 0.025), Color(0.12, 0.18, 0.16), false)
	_add_box(root, Vector3(-0.39, 1.47, 0.0), Vector3(0.055, 0.16, 0.18), Color(0.62, 0.65, 0.48), false)
	_add_box(root, Vector3(0.39, 1.47, 0.0), Vector3(0.055, 0.16, 0.18), Color(0.62, 0.65, 0.48), false)
	_add_box(root, Vector3(0, 1.2, 0.27), Vector3(0.42, 0.56, 0.2), Color(0.04, 0.055, 0.045), false)
	# Detalhes de colete tático e proteção individual dos aliados.
	_add_box(root, Vector3(0, 1.34, 0.255), Vector3(0.48, 0.30, 0.055), Color(0.12, 0.15, 0.12), false)
	var chest_breathing := MeshInstance3D.new()
	var chest_breathing_mesh := BoxMesh.new()
	chest_breathing_mesh.size = Vector3(0.40, 0.27, 0.025)
	chest_breathing.mesh = chest_breathing_mesh
	chest_breathing.position = Vector3(0.0, 1.22, -0.224)
	var chest_breathing_material := StandardMaterial3D.new()
	chest_breathing_material.albedo_color = uniform_color.darkened(0.18)
	chest_breathing_material.roughness = 0.9
	chest_breathing.material_override = chest_breathing_material
	chest_breathing.name = "Chest_Breathing"
	root.add_child(chest_breathing)
	_add_box(root, Vector3(-0.25, 1.42, 0.015), Vector3(0.20, 0.22, 0.30), uniform_color.darkened(0.12), false)
	_add_box(root, Vector3(0.25, 1.42, 0.015), Vector3(0.20, 0.22, 0.30), uniform_color.darkened(0.12), false)
	for pouch_x in [-0.16, 0.0, 0.16]:
		_add_box(root, Vector3(pouch_x, 1.08, 0.265), Vector3(0.12, 0.16, 0.08), Color(0.09, 0.11, 0.085), false)
	for knee_x in [-0.21, 0.21]:
		_add_box(root, Vector3(knee_x, 0.48, 0.17), Vector3(0.22, 0.18, 0.08), Color(0.075, 0.085, 0.07), false)
	_add_box(root, Vector3(0.0, 1.54, 0.235), Vector3(0.12, 0.08, 0.035), Color(0.62, 0.67, 0.48), false)
	# Rádio portátil, antena e identificação de equipe no equipamento traseiro/lateral.
	_add_box(root, Vector3(-0.30, 1.43, 0.22), Vector3(0.16, 0.28, 0.12), Color(0.055, 0.065, 0.055), false)
	_add_box(root, Vector3(-0.30, 1.62, 0.22), Vector3(0.035, 0.20, 0.035), Color(0.12, 0.14, 0.12), false)
	var antenna_tip := MeshInstance3D.new()
	var antenna_mesh := CapsuleMesh.new()
	antenna_mesh.radius = 0.018
	antenna_mesh.height = 0.24
	antenna_tip.mesh = antenna_mesh
	antenna_tip.position = Vector3(-0.30, 1.79, 0.22)
	antenna_tip.material_override = dark
	antenna_tip.name = "Radio_Antenna"
	root.add_child(antenna_tip)
	var radio_led := MeshInstance3D.new()
	var radio_led_mesh := SphereMesh.new()
	radio_led_mesh.radius = 0.025
	radio_led_mesh.height = 0.05
	radio_led.mesh = radio_led_mesh
	radio_led.position = Vector3(-0.30, 1.48, 0.285)
	var radio_led_material := StandardMaterial3D.new()
	radio_led_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	radio_led_material.albedo_color = Color(0.12, 0.75, 0.28)
	radio_led_material.emission_enabled = true
	radio_led_material.emission = Color(0.08, 0.8, 0.2)
	radio_led_material.emission_energy_multiplier = 1.2
	radio_led.material_override = radio_led_material
	radio_led.name = "Radio_LED"
	root.add_child(radio_led)
	_add_box(root, Vector3(0.47, 1.34, 0.0), Vector3(0.045, 0.20, 0.20), Color(0.12, 0.15, 0.11), false)
	_add_box(root, Vector3(0.0, 0.82, 0.20), Vector3(0.62, 0.12, 0.12), Color(0.065, 0.075, 0.06), false)
	_add_box(root, Vector3(0.0, 0.82, 0.27), Vector3(0.16, 0.13, 0.045), Color(0.42, 0.36, 0.20), false)
	_add_box(root, Vector3(0.24, 1.02, -0.34), Vector3(0.10, 0.10, 0.68), Color(0.045, 0.05, 0.045), false)
	# Rifle visível em terceira pessoa, alinhado ao eixo frontal do soldado.
	_add_box(root, Vector3(0.31, 1.08, -0.30), Vector3(0.18, 0.22, 0.34), Color(0.055, 0.065, 0.055), false)
	_add_box(root, Vector3(0.31, 1.08, -0.61), Vector3(0.10, 0.12, 0.42), Color(0.035, 0.042, 0.038), false)
	_add_box(root, Vector3(0.31, 1.20, -0.38), Vector3(0.12, 0.07, 0.18), Color(0.075, 0.085, 0.07), false)
	_add_box(root, Vector3(0.31, 0.91, -0.22), Vector3(0.12, 0.28, 0.12), Color(0.045, 0.05, 0.043), false)
	var patch := Label3D.new()
	patch.text = callsign
	patch.position = Vector3(0, 2.25, 0)
	patch.font_size = 28
	patch.pixel_size = 0.006
	patch.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	patch.modulate = Color(0.82, 0.9, 0.76)
	root.add_child(patch)

func _move_ally_with_obstacle_avoidance(ally: Node3D, destination: Vector3, delta: float) -> Vector3:
	var current := ally.global_position
	var offset := destination - current
	offset.y = 0.0
	var follow_speed := 3.4
	if is_instance_valid(player) and player is CharacterBody3D:
		var player_speed := Vector2(player.velocity.x, player.velocity.z).length()
		if player_speed > 5.0:
			follow_speed = 6.2
		elif player_speed > 2.0:
			follow_speed = 4.6
	if offset.length() < 0.08:
		return current.move_toward(destination, delta * follow_speed)
	var direction := offset.normalized()
	var origin := current + Vector3(0, 0.95, 0)
	var space := get_world_3d().direct_space_state
	var probe := PhysicsRayQueryParameters3D.create(origin, origin + direction * 1.15)
	probe.exclude = [ally]
	var obstacle := space.intersect_ray(probe)
	if not obstacle.is_empty():
		var side := Vector3(-direction.z, 0.0, direction.x)
		var left_probe := PhysicsRayQueryParameters3D.create(origin, origin + side * 1.25)
		left_probe.exclude = [ally]
		var right_probe := PhysicsRayQueryParameters3D.create(origin, origin - side * 1.25)
		right_probe.exclude = [ally]
		var left_hit := space.intersect_ray(left_probe)
		var right_hit := space.intersect_ray(right_probe)
		if left_hit.is_empty() and not right_hit.is_empty():
			direction = side
		elif right_hit.is_empty() and not left_hit.is_empty():
			direction = -side
		elif left_hit.is_empty() and right_hit.is_empty():
			direction = side if int(ally.get_instance_id()) % 2 == 0 else -side
		else:
			return current
	# Mantém espaço entre Helena, Marcos e Victor para evitar que atravessem uns aos outros.
	var separation := Vector3.ZERO
	for other in ally_nodes:
		if not is_instance_valid(other) or other == ally:
			continue
		var away := current - other.global_position
		away.y = 0.0
		var ally_distance := away.length()
		if ally_distance > 0.01 and ally_distance < 1.45:
			var strength := (1.45 - ally_distance) / 1.45
			separation += away.normalized() * strength
	if separation.length() > 0.01:
		direction = (direction + separation.normalized() * 0.72).normalized()
	var step := direction * minf(delta * follow_speed, offset.length())
	return current + step

func _process(delta: float) -> void:
	if mission_phase < 3 and is_instance_valid(player):
		mission_elapsed += delta
		if is_instance_valid(mission_timer_label):
			mission_timer_label.text = "TEMPO: %s" % _format_mission_time()
	if damage_flash_timer > 0.0:
		damage_flash_timer = maxf(0.0, damage_flash_timer - delta)
		if is_instance_valid(damage_overlay):
			var flash_color := damage_overlay.color
			flash_color.a = 0.34 * (damage_flash_timer / 0.32)
			damage_overlay.color = flash_color
	if hit_marker_timer > 0.0:
		hit_marker_timer = maxf(0.0, hit_marker_timer - delta)
		if is_instance_valid(crosshair_label) and hit_marker_timer == 0.0:
			crosshair_label.text = "+"
			crosshair_label.add_theme_color_override("font_color", Color(0.92, 0.96, 0.84, 0.92))
	if is_instance_valid(crosshair_label) and is_instance_valid(player) and hit_marker_timer <= 0.0:
		var base_size := 32.0
		if player.is_sprinting:
			base_size = 43.0
		elif player.mobile_move.length() > 0.1 or Vector2(Input.get_action_strength("move_right") - Input.get_action_strength("move_left"), Input.get_action_strength("move_back") - Input.get_action_strength("move_forward")).length() > 0.1:
			base_size = 38.0
		if player.is_aiming:
			base_size = 24.0
		var current_size := crosshair_label.get_theme_font_size("font_size")
		crosshair_label.add_theme_font_size_override("font_size", roundi(lerpf(float(current_size), base_size, minf(1.0, delta * 9.0))))
	if mission_phase >= 1 and mission_phase < 3:
		var beacon_pulse := 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) * 0.004)
		if is_instance_valid(extraction_light):
			extraction_light.light_energy = 0.65 + beacon_pulse * 1.25
		if is_instance_valid(extraction_ring):
			var ring_scale := 0.94 + beacon_pulse * 0.12
			extraction_ring.scale = Vector3(ring_scale, 1.0, ring_scale)
	if not is_instance_valid(player):
		return
	if is_instance_valid(ammo_label):
		_refresh_ammo_hud()
	if is_instance_valid(health_label):
		if player.health <= 25:
			var pulse := 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) * 0.008)
			health_label.add_theme_color_override("font_color", Color(1.0, 0.18 + pulse * 0.22, 0.12))
			health_label.text = "VIDA CRÍTICA: %d" % player.health
		else:
			health_label.add_theme_color_override("font_color", Color(0.9, 0.95, 0.86))
	if mission_phase == 1 and is_instance_valid(objective_label):
		var to_extraction := Vector2(-player.global_position.x, -18.5 - player.global_position.z)
		var extraction_distance := to_extraction.length()
		var local_target := player.global_transform.basis.inverse() * Vector3(to_extraction.x, 0.0, to_extraction.y)
		var direction_hint := "FRENTE" if local_target.z < -absf(local_target.x) * 0.70 else ("ATRÁS" if local_target.z > absf(local_target.x) * 0.70 else ("DIREITA" if local_target.x > 0.0 else "ESQUERDA"))
		objective_label.text = "EXTRAÇÃO: %.0f m // %s" % [extraction_distance, direction_hint]
	if mission_phase == 2:
		second_wave_timer = maxf(0.0, second_wave_timer - delta)
		if second_wave_timer <= 0.0:
			_complete_campaign_mission()
		elif is_instance_valid(objective_label):
			objective_label.text = "DEFENDA A EXTRAÇÃO: %d s // HOSTIS: %d" % [ceili(second_wave_timer), second_wave_remaining]
			if second_wave_timer <= 10.0:
				var warning_pulse := 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) * 0.012)
				objective_label.add_theme_color_override("font_color", Color(1.0, 0.18 + warning_pulse * 0.18, 0.08))
				if is_instance_valid(status_label):
					status_label.text = "ALERTA: EXTRAÇÃO SOB PRESSÃO // %d SEGUNDOS" % ceili(second_wave_timer)
			else:
				objective_label.add_theme_color_override("font_color", Color(0.9, 0.95, 0.86))
	for i in range(ally_nodes.size()):
		var ally := ally_nodes[i]
		if not is_instance_valid(ally):
			continue
		ally_recoil[i] = move_toward(ally_recoil[i], 0.0, delta * 0.9)
		var destination := player.global_position + player.global_transform.basis * ally_offsets[i]
		destination.y = 0.1
		var previous_position := ally.global_position
		ally.global_position = _move_ally_with_obstacle_avoidance(ally, destination, delta)
		var travel := ally.global_position - previous_position
		var ally_is_walking := Vector2(travel.x, travel.z).length() > 0.015
		if ally_is_walking:
			ally_walk_phases[i] += delta * 9.0
		for part in ally.get_children():
			if not part is MeshInstance3D:
				continue
			if part.name == "Leg_Left" or part.name == "Leg_Right":
				if ally_is_walking:
					part.position.y = 0.48 + sin(ally_walk_phases[i] + (0.0 if part.name == "Leg_Left" else PI)) * 0.07
				else:
					part.position.y = move_toward(part.position.y, 0.48, delta * 0.25)
			if part.name == "Arm_Left" or part.name == "Arm_Right":
				var arm_phase := ally_walk_phases[i] + (PI if part.name == "Arm_Right" else 0.0)
				var arm_target := sin(arm_phase) * 0.10 if ally_is_walking else 0.0
				part.rotation.x = move_toward(part.rotation.x, arm_target, delta * 1.8)
			if part.name == "Radio_Antenna":
				var antenna_sway := sin(float(Time.get_ticks_msec()) * 0.004 + float(i)) * 0.035
				part.rotation.z = move_toward(part.rotation.z, antenna_sway, delta * 1.8)
			if part.name == "Radio_LED" and part.material_override is StandardMaterial3D:
				var led_pulse := 0.45 + 0.55 * absf(sin(float(Time.get_ticks_msec()) * 0.003 + float(i) * 1.9))
				part.material_override.emission_energy_multiplier = 0.35 + led_pulse * 1.4
			if part.name == "Chest_Breathing":
				var breathing_phase := float(Time.get_ticks_msec()) * 0.0022 + float(i) * 1.7
				var breathing_amount := sin(breathing_phase) * (0.012 if ally_is_walking else 0.022)
				part.scale.y = 1.0 + breathing_amount

		# Atualiza a seleção de alvo em intervalos curtos, reduzindo raycasts por frame no Android.
		var nearest_enemy: RonecaEnemy
		ally_target_scan_timers[i] = maxf(0.0, ally_target_scan_timers[i] - delta)
		var cached_target := ally_target_cache[i] as RonecaEnemy
		if not is_instance_valid(cached_target) or cached_target.is_defeated:
			ally_target_cache[i] = null
			cached_target = null
			ally_target_scan_timers[i] = 0.0
		if ally_target_scan_timers[i] <= 0.0:
			ally_target_scan_timers[i] = 0.18 + float(i) * 0.045
			var best_candidate: RonecaEnemy
			var nearest_distance := 24.0
			if is_instance_valid(enemy_container):
				for candidate in enemy_container.get_children():
					if not candidate is RonecaEnemy or candidate.is_defeated:
						continue
					var ally_distance := ally.global_position.distance_to(candidate.global_position)
					if ally_distance > 26.0:
						continue
					# Só seleciona alvos visíveis: o esquadrão não desperdiça fogo contra paredes.
					var candidate_aim := candidate.global_position + Vector3(0, 1.15, 0)
					var sight_query := PhysicsRayQueryParameters3D.create(ally.global_position + Vector3(0, 1.25, 0), candidate_aim)
					sight_query.exclude = [ally]
					var sight_hit := get_world_3d().direct_space_state.intersect_ray(sight_query)
					if sight_hit.is_empty() or sight_hit.collider != candidate:
						continue
					var player_distance := player.global_position.distance_to(candidate.global_position)
					# Prioriza hostis que ameaçam Rafael, sem perder de vista a posição do aliado.
					var threat_score := player_distance * 0.65 + ally_distance * 0.35
					# O esquadrão dá prioridade moderada a hostis já enfraquecidos para concluir ameaças.
					if candidate.health <= 25:
						threat_score -= 3.5
					if threat_score < nearest_distance:
						nearest_distance = threat_score
						best_candidate = candidate
			ally_target_cache[i] = best_candidate
			cached_target = best_candidate
		if is_instance_valid(cached_target) and not cached_target.is_defeated:
			nearest_enemy = cached_target

		var squad_head := ally.get_node_or_null("Head") as MeshInstance3D
		if is_instance_valid(squad_head):
			var head_target_yaw := 0.0
			if not is_instance_valid(nearest_enemy):
				var scan_phase := float(Time.get_ticks_msec()) * 0.00075 + float(i) * 2.1
				head_target_yaw = sin(scan_phase) * (0.07 if ally_is_walking else 0.16)
			squad_head.rotation.y = move_toward(squad_head.rotation.y, head_target_yaw, delta * 0.45)

		if is_instance_valid(nearest_enemy):
			var aim_point := nearest_enemy.global_position + Vector3(0, 1.15, 0)
			var aim_direction := aim_point - (ally.global_position + Vector3(0, 1.25, 0))
			if aim_direction.length() > 0.1:
				var flat_aim := Vector3(aim_direction.x, 0.0, aim_direction.z).normalized()
				var desired_yaw := atan2(-flat_aim.x, -flat_aim.z)
				ally.rotation.y = rotate_toward(ally.rotation.y, desired_yaw, delta * 3.2)
			# Eleva os braços para uma postura de cobertura quando há um alvo visível.
			for part in ally.get_children():
				if part is MeshInstance3D and (part.name == "Arm_Left" or part.name == "Arm_Right"):
					var support_pose := -0.36 if part.name == "Arm_Left" else -0.22
					part.rotation.x = move_toward(part.rotation.x, support_pose + ally_recoil[i], delta * 2.4)
					var inward_angle := -0.10 if part.name == "Arm_Left" else 0.08
					part.rotation.z = move_toward(part.rotation.z, inward_angle, delta * 2.0)
			ally_fire_timers[i] = maxf(0.0, ally_fire_timers[i] - delta)
			if ally_fire_timers[i] <= 0.0:
				# Revalida a linha de tiro no instante do disparo: o alvo pode ter se escondido desde a última varredura.
				var muzzle_position := ally.global_position + Vector3(0, 1.25, 0) - ally.global_transform.basis.z * 0.62
				var final_sight_query := PhysicsRayQueryParameters3D.create(muzzle_position, aim_point)
				final_sight_query.exclude = [ally]
				var final_sight_hit := get_world_3d().direct_space_state.intersect_ray(final_sight_query)
				ally_fire_timers[i] = 0.16
				if not final_sight_hit.is_empty() and final_sight_hit.collider == nearest_enemy:
					# A cobertura acelera contra ameaças próximas e varia por integrante.
					var target_distance := ally.global_position.distance_to(nearest_enemy.global_position)
					var distance_cadence := lerpf(1.12, 1.72, clampf(target_distance / 26.0, 0.0, 1.0))
					ally_fire_timers[i] = maxf(0.85, distance_cadence + randf_range(-0.13, 0.13) + float(i) * 0.045)
					_show_ally_tracer(muzzle_position, aim_point)
					ally_recoil[i] = -0.13
					nearest_enemy.take_damage(randi_range(7, 9))
					if is_instance_valid(status_label):
						status_label.text = "ESQUADRÃO: alvo visível sob fogo"
				else:
					# Não causa dano nem desenha rastro através de cobertura; força nova busca.
					ally_target_cache[i] = null
					ally_target_scan_timers[i] = 0.0
		else:
			ally_fire_timers[i] = minf(ally_fire_timers[i], 0.35)
			for part in ally.get_children():
				if part is MeshInstance3D and (part.name == "Arm_Left" or part.name == "Arm_Right"):
					part.rotation.x = move_toward(part.rotation.x, 0.0, delta * 2.0)
					part.rotation.z = move_toward(part.rotation.z, 0.0, delta * 2.0)
			var to_player := player.global_position - ally.global_position
			to_player.y = 0.0
			if to_player.length() > 0.25:
				var return_direction := to_player.normalized()
				var return_yaw := atan2(-return_direction.x, -return_direction.z)
				ally.rotation.y = rotate_toward(ally.rotation.y, return_yaw, delta * 2.4)

func _show_ally_tracer(start: Vector3, finish: Vector3) -> void:
	# Rastro curto e luminoso para tornar visível o fogo de cobertura dos aliados.
	var tracer := MeshInstance3D.new()
	var line_mesh := ImmediateMesh.new()
	var tracer_material := StandardMaterial3D.new()
	tracer_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tracer_material.albedo_color = Color(1.0, 0.78, 0.32, 0.96)
	tracer_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tracer_material.emission_enabled = true
	tracer_material.emission = Color(1.0, 0.48, 0.12)
	tracer_material.emission_energy_multiplier = 2.8
	tracer_material.no_depth_test = false
	line_mesh.surface_begin(Mesh.PRIMITIVE_LINES, tracer_material)
	line_mesh.surface_add_vertex(Vector3.ZERO)
	line_mesh.surface_add_vertex(finish - start)
	line_mesh.surface_end()
	tracer.mesh = line_mesh
	tracer.global_position = start
	add_child(tracer)
	get_tree().create_timer(0.075).timeout.connect(tracer.queue_free)

	# Pequeno clarão na boca do rifle acompanha cada disparo do aliado.
	var muzzle_flash := MeshInstance3D.new()
	var flash_mesh := SphereMesh.new()
	flash_mesh.radius = 0.075
	flash_mesh.height = 0.15
	muzzle_flash.mesh = flash_mesh
	var flash_material := StandardMaterial3D.new()
	flash_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flash_material.albedo_color = Color(1.0, 0.72, 0.25)
	flash_material.emission_enabled = true
	flash_material.emission = Color(1.0, 0.42, 0.08)
	flash_material.emission_energy_multiplier = 4.0
	muzzle_flash.material_override = flash_material
	# Luz pontual breve ilumina o entorno imediato do disparo do aliado.
	var flash_light := OmniLight3D.new()
	flash_light.light_color = Color(1.0, 0.58, 0.22)
	flash_light.light_energy = 1.6
	flash_light.omni_range = 3.2
	flash_light.shadow_enabled = false
	muzzle_flash.add_child(flash_light)
	muzzle_flash.global_position = start
	add_child(muzzle_flash)
	get_tree().create_timer(0.055).timeout.connect(muzzle_flash.queue_free)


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


func _build_ammo_pickups() -> void:
	# Caixas de munição opcionais espalhadas pela área de combate.
	for data in [
		{"position": Vector3(-5.5, 0.35, 7.0), "amount": 60},
		{"position": Vector3(5.5, 0.35, -1.0), "amount": 60}
	]:
		var pickup := Area3D.new()
		pickup.name = "Ammo_Crate"
		pickup.position = data["position"]
		pickup.collision_layer = 0
		pickup.collision_mask = 1
		var crate := MeshInstance3D.new()
		var crate_mesh := BoxMesh.new()
		crate_mesh.size = Vector3(0.9, 0.65, 0.65)
		crate.mesh = crate_mesh
		var crate_material := StandardMaterial3D.new()
		crate_material.albedo_color = Color(0.24, 0.29, 0.18)
		crate_material.metallic = 0.28
		crate_material.roughness = 0.72
		crate.material_override = crate_material
		pickup.add_child(crate)
		var marking := MeshInstance3D.new()
		var marking_mesh := BoxMesh.new()
		marking_mesh.size = Vector3(0.48, 0.08, 0.08)
		marking.mesh = marking_mesh
		marking.position = Vector3(0, 0.02, -0.34)
		var marking_material := StandardMaterial3D.new()
		marking_material.albedo_color = Color(0.9, 0.72, 0.18)
		marking.material_override = marking_material
		pickup.add_child(marking)
		var collision := CollisionShape3D.new()
		var sphere := SphereShape3D.new()
		sphere.radius = 1.25
		collision.shape = sphere
		collision.position.y = 0.35
		pickup.add_child(collision)
		add_child(pickup)
		pickup.body_entered.connect(_on_ammo_pickup_body_entered.bind(pickup, int(data["amount"])))

func _on_ammo_pickup_body_entered(body: Node3D, pickup: Area3D, amount: int) -> void:
	if body != player or not is_instance_valid(pickup):
		return
	var added := player.add_reserve_ammo(amount)
	if added <= 0:
		if is_instance_valid(status_label):
			status_label.text = "RESERVA CHEIA // NÃO FOI POSSÍVEL COLETAR"
		return
	pickup.queue_free()
	if is_instance_valid(status_label):
		status_label.text = "SUPRIMENTO COLETADO: +%d MUNIÇÕES" % added

func _build_medkits() -> void:
	# Kits médicos permitem recuperar vida durante o combate.
	for position in [Vector3(-11.0, 0.45, 4.0), Vector3(11.0, 0.45, -6.0)]:
		var pickup := Area3D.new()
		pickup.name = "Medical_Kit"
		pickup.position = position
		pickup.collision_layer = 0
		pickup.collision_mask = 1
		var case_mesh := MeshInstance3D.new()
		var case_box := BoxMesh.new()
		case_box.size = Vector3(0.72, 0.42, 0.58)
		case_mesh.mesh = case_box
		var case_material := StandardMaterial3D.new()
		case_material.albedo_color = Color(0.72, 0.76, 0.68)
		case_material.roughness = 0.62
		case_mesh.material_override = case_material
		pickup.add_child(case_mesh)
		var cross_vertical := MeshInstance3D.new()
		var vertical_mesh := BoxMesh.new()
		vertical_mesh.size = Vector3(0.13, 0.035, 0.32)
		cross_vertical.mesh = vertical_mesh
		cross_vertical.position.y = 0.23
		var cross_material := StandardMaterial3D.new()
		cross_material.albedo_color = Color(0.78, 0.08, 0.06)
		cross_vertical.material_override = cross_material
		pickup.add_child(cross_vertical)
		var cross_horizontal := MeshInstance3D.new()
		var horizontal_mesh := BoxMesh.new()
		horizontal_mesh.size = Vector3(0.32, 0.035, 0.13)
		cross_horizontal.mesh = horizontal_mesh
		cross_horizontal.position.y = 0.23
		cross_horizontal.material_override = cross_material
		pickup.add_child(cross_horizontal)
		var collision := CollisionShape3D.new()
		var sphere := SphereShape3D.new()
		sphere.radius = 1.25
		collision.shape = sphere
		collision.position.y = 0.35
		pickup.add_child(collision)
		add_child(pickup)
		pickup.body_entered.connect(_on_medkit_body_entered.bind(pickup))

func _on_medkit_body_entered(body: Node3D, pickup: Area3D) -> void:
	if body != player or not is_instance_valid(pickup):
		return
	var restored := player.restore_health(35)
	if restored <= 0:
		return
	pickup.queue_free()
	if is_instance_valid(status_label):
		status_label.text = "KIT MÉDICO COLETADO: +%d VIDA" % restored

func _build_extraction() -> void:
	# Baliza luminosa e zona de extração ativada somente após limpar o pátio.
	var beacon := MeshInstance3D.new()
	var beacon_mesh := CylinderMesh.new()
	beacon_mesh.top_radius = 0.22
	beacon_mesh.bottom_radius = 0.32
	beacon_mesh.height = 2.8
	beacon.mesh = beacon_mesh
	beacon.position = Vector3(0, 1.4, -18.5)
	var beacon_mat := StandardMaterial3D.new()
	beacon_mat.albedo_color = Color(0.12, 0.65, 0.42)
	beacon_mat.emission_enabled = true
	beacon_mat.emission = Color(0.05, 0.8, 0.35)
	beacon_mat.emission_energy_multiplier = 1.8
	beacon.material_override = beacon_mat
	add_child(beacon)
	extraction_light = OmniLight3D.new()
	extraction_light.position = Vector3(0, 3.0, -18.5)
	extraction_light.light_color = Color(0.12, 1.0, 0.48)
	extraction_light.light_energy = 1.2
	extraction_light.omni_range = 9.0
	add_child(extraction_light)
	extraction_ring = MeshInstance3D.new()
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 2.5
	ring_mesh.outer_radius = 2.8
	extraction_ring.mesh = ring_mesh
	extraction_ring.position = Vector3(0, 0.08, -18.5)
	var ring_mat := StandardMaterial3D.new()
	ring_mat.albedo_color = Color(0.1, 0.8, 0.4)
	ring_mat.emission_enabled = true
	ring_mat.emission = Color(0.05, 0.5, 0.2)
	extraction_ring.material_override = ring_mat
	add_child(extraction_ring)
	extraction_area = Area3D.new()
	extraction_area.name = "ExtractionZone"
	extraction_area.position = Vector3(0, 1.0, -18.5)
	extraction_area.collision_layer = 0
	extraction_area.collision_mask = 1
	var shape_node := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 3.2
	shape_node.shape = sphere
	extraction_area.add_child(shape_node)
	add_child(extraction_area)
	extraction_area.body_entered.connect(_on_extraction_body_entered)

func _on_extraction_body_entered(body: Node3D) -> void:
	if body != player or mission_phase != 1:
		return
	mission_phase = 2
	second_wave_timer = 45.0
	_spawn_second_wave()
	objective_label.text = "NOVA ORDEM: DEFENDA A ZONA DE EXTRAÇÃO"
	status_label.text = "REFORÇOS HOSTIS DETECTADOS // SEGURE A POSIÇÃO"

func _spawn_second_wave() -> void:
	var positions := [Vector3(-18, 0, -19), Vector3(-8, 0, -21), Vector3(8, 0, -21), Vector3(18, 0, -19)]
	second_wave_remaining = positions.size()
	for pos in positions:
		var enemy := RonecaEnemy.new()
		enemy.position = pos
		enemy.target = player
		enemy.defeated.connect(_on_enemy_defeated)
		enemy_container.add_child(enemy)

func _complete_campaign_mission() -> void:
	if mission_phase == 3:
		return
	_save_campaign_result()
	mission_phase = 3
	# Ao concluir por tempo ou eliminação, encerra a atividade dos hostis restantes.
	if is_instance_valid(enemy_container):
		for hostile in enemy_container.get_children():
			if is_instance_valid(hostile):
				hostile.queue_free()
	second_wave_remaining = 0
	objective_label.text = "MISSÃO 01 CONCLUÍDA // CAMPANHA DESBLOQUEADA"
	status_label.text = "ZONA SEGURA // ESQUADRÃO RONECA PRONTO PARA A PRÓXIMA OPERAÇÃO"
	_show_mission_complete_screen()

func _load_campaign_progress() -> void:
	var load_error := campaign_progress.load("user://campaign_progress.cfg")
	if load_error != OK:
		return
	missions_completed = int(campaign_progress.get_value("campaign", "missions_completed", 0))
	best_mission_time = float(campaign_progress.get_value("campaign", "best_mission_time", 0.0))
	best_mission_rank = str(campaign_progress.get_value("campaign", "best_mission_rank", "NENHUMA"))
	career_total_eliminations = int(campaign_progress.get_value("campaign", "career_total_eliminations", 0))
	career_total_headshots = int(campaign_progress.get_value("campaign", "career_total_headshots", 0))

func _save_campaign_result() -> void:
	# Registra cada conclusão, mas preserva recordes anteriores quando a repetição é pior.
	missions_completed += 1
	var current_rank := _get_mission_rank()
	var is_new_best_time := best_mission_time <= 0.0 or mission_elapsed < best_mission_time
	if is_new_best_time:
		best_mission_time = mission_elapsed
	if _get_rank_score(current_rank) > _get_rank_score(best_mission_rank):
		best_mission_rank = current_rank
	campaign_progress.set_value("campaign", "missions_completed", missions_completed)
	campaign_progress.set_value("campaign", "best_mission_time", best_mission_time)
	campaign_progress.set_value("campaign", "best_mission_rank", best_mission_rank)
	campaign_progress.set_value("campaign", "last_mission_time", mission_elapsed)
	campaign_progress.set_value("campaign", "last_mission_rank", current_rank)
	career_total_eliminations += total_eliminations
	career_total_headshots += headshots
	campaign_progress.set_value("campaign", "career_total_eliminations", career_total_eliminations)
	campaign_progress.set_value("campaign", "career_total_headshots", career_total_headshots)
	campaign_progress.set_value("campaign", "mission_01_unlocked", true)
	var save_error := campaign_progress.save("user://campaign_progress.cfg")
	if save_error != OK:
		push_warning("Não foi possível salvar o progresso da campanha: %s" % save_error)


func _get_rank_score(rank: String) -> int:
	match rank:
		"S // LENDÁRIO":
			return 4
		"A // ELITE":
			return 3
		"B // OPERACIONAL":
			return 2
		"C // EM TREINAMENTO":
			return 1
		_:
			return 0

func _format_mission_time() -> String:
	var total_seconds := int(floor(mission_elapsed))
	return "%02d:%02d" % [int(total_seconds / 60), total_seconds % 60]

func _format_saved_time() -> String:
	if best_mission_time <= 0.0:
		return "--:--"
	var total_seconds := int(floor(best_mission_time))
	return "%02d:%02d" % [int(total_seconds / 60), total_seconds % 60]

func _get_accuracy_percent() -> int:
	return roundi(float(shots_hit) / float(maxi(1, shots_fired)) * 100.0)

func _get_mission_rank() -> String:
	var accuracy := _get_accuracy_percent()
	if accuracy >= 85 and total_eliminations >= 9:
		return "S // LENDÁRIO"
	if accuracy >= 70:
		return "A // ELITE"
	if accuracy >= 50:
		return "B // OPERACIONAL"
	return "C // EM TREINAMENTO"

func _show_game_over_screen() -> void:
	if is_instance_valid(defeat_overlay) or mission_phase == 3:
		return
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	defeat_overlay = ColorRect.new()
	defeat_overlay.name = "Mission_Failed_Overlay"
	defeat_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	defeat_overlay.color = Color(0.035, 0.008, 0.008, 0.9)
	defeat_overlay.anchor_right = 1.0
	defeat_overlay.anchor_bottom = 1.0
	hud_layer.add_child(defeat_overlay)
	var panel := PanelContainer.new()
	panel.anchor_left = 0.5
	panel.anchor_top = 0.5
	panel.anchor_right = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -180
	panel.offset_top = -130
	panel.offset_right = 180
	panel.offset_bottom = 130
	defeat_overlay.add_child(panel)
	var content := VBoxContainer.new()
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(content)
	var heading := Label.new()
	heading.text = "MISSÃO FALHOU"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 26)
	heading.add_theme_color_override("font_color", Color(1.0, 0.22, 0.16))
	content.add_child(heading)
	var details := Label.new()
	details.text = "CAPITÃO RAFAEL FORA DE COMBATE\nTEMPO: %s // ELIMINAÇÕES: %d\nPRECISÃO: %d%% // TIROS NA CABEÇA: %d\nDANO SOFRIDO: %d" % [_format_mission_time(), total_eliminations, _get_accuracy_percent(), headshots, total_damage_taken]
	details.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(details)
	var retry := Button.new()
	retry.text = "TENTAR NOVAMENTE"
	retry.custom_minimum_size = Vector2(0, 48)
	retry.pressed.connect(_restart_mission)
	content.add_child(retry)

func _show_mission_complete_screen() -> void:
	if is_instance_valid(victory_overlay):
		return
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	victory_overlay = ColorRect.new()
	victory_overlay.name = "Mission_Complete_Overlay"
	victory_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	victory_overlay.color = Color(0.015, 0.035, 0.025, 0.82)
	victory_overlay.anchor_right = 1.0
	victory_overlay.anchor_bottom = 1.0
	victory_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_layer.add_child(victory_overlay)
	var panel := PanelContainer.new()
	panel.anchor_left = 0.5
	panel.anchor_top = 0.5
	panel.anchor_right = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -190
	panel.offset_top = -112
	panel.offset_right = 190
	panel.offset_bottom = 112
	victory_overlay.add_child(panel)
	var content := VBoxContainer.new()
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(content)
	var heading := Label.new()
	heading.text = "MISSÃO 01 CONCLUÍDA"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 24)
	heading.add_theme_color_override("font_color", Color(0.45, 1.0, 0.62))
	content.add_child(heading)
	var subtitle := Label.new()
	subtitle.text = "A ÚLTIMA LINHA DE DEFESA"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(subtitle)
	var result := Label.new()
	result.text = "TEMPO: %s\nELIMINAÇÕES: %d // VIDA: %d\nPRECISÃO: %d%% (%d/%d)\nTIROS NA CABEÇA: %d\nDANO SOFRIDO: %d\nCLASSIFICAÇÃO: %s" % [_format_mission_time(), total_eliminations, player.health, _get_accuracy_percent(), shots_hit, shots_fired, headshots, total_damage_taken, _get_mission_rank()]
	result.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(result)
	var unlock := Label.new()
	unlock.text = "CAMPANHA DESBLOQUEADA // CONCLUSÕES REGISTRADAS: %d" % missions_completed
	unlock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	unlock.add_theme_color_override("font_color", Color(0.95, 0.78, 0.32))
	content.add_child(unlock)
	var footer := Label.new()
	footer.text = "RECORDE: %s // MELHOR: %s\nCARREIRA: %d ELIMINAÇÕES // %d HEADSHOTS" % [_format_saved_time(), best_mission_rank, career_total_eliminations, career_total_headshots]
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(footer)
	var replay_button := Button.new()
	replay_button.text = "JOGAR NOVAMENTE"
	replay_button.custom_minimum_size = Vector2(0, 46)
	replay_button.pressed.connect(_restart_mission)
	content.add_child(replay_button)

func _restart_mission() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()

func _build_hud() -> void:
	hud_layer = CanvasLayer.new()
	add_child(hud_layer)
	var layer := hud_layer
	var panel := PanelContainer.new()
	panel.position = Vector2(18, 16)
	panel.size = Vector2(340, 128)
	layer.add_child(panel)
	var vbox := VBoxContainer.new()
	panel.add_child(vbox)
	var title := Label.new()
	title.text = "OPERAÇÃO RONECA 3D  //  2032"
	title.add_theme_font_size_override("font_size", 18)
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
	eliminations_label = Label.new()
	eliminations_label.text = "ELIMINAÇÕES: 0"
	vbox.add_child(eliminations_label)
	accuracy_label = Label.new()
	accuracy_label.text = "PRECISÃO: 0%"
	vbox.add_child(accuracy_label)
	mission_timer_label = Label.new()
	mission_timer_label.text = "TEMPO: 00:00"
	vbox.add_child(mission_timer_label)
	damage_taken_label = Label.new()
	damage_taken_label.text = "DANO SOFRIDO: 0"
	vbox.add_child(damage_taken_label)
	headshots_label = Label.new()
	headshots_label.text = "TIROS NA CABEÇA: 0"
	vbox.add_child(headshots_label)
	panel.custom_minimum_size = Vector2(340, 190)
	var pause_button := Button.new()
	pause_button.text = "PAUSAR"
	pause_button.anchor_left = 1.0
	pause_button.anchor_right = 1.0
	pause_button.offset_left = -118
	pause_button.offset_right = -18
	pause_button.offset_top = 18
	pause_button.offset_bottom = 66
	pause_button.focus_mode = Control.FOCUS_NONE
	pause_button.pressed.connect(_toggle_pause_menu)
	layer.add_child(pause_button)
	status_label = Label.new()
	status_label.text = "Arraste o lado direito para olhar"
	status_label.position = Vector2(20, 155)
	layer.add_child(status_label)
	damage_overlay = ColorRect.new()
	damage_overlay.name = "Damage_Flash"
	damage_overlay.color = Color(0.85, 0.025, 0.015, 0.0)
	damage_overlay.anchor_right = 1.0
	damage_overlay.anchor_bottom = 1.0
	damage_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(damage_overlay)
	crosshair_label = Label.new()
	crosshair_label.text = "+"
	crosshair_label.anchor_left = 0.5
	crosshair_label.anchor_top = 0.5
	crosshair_label.anchor_right = 0.5
	crosshair_label.anchor_bottom = 0.5
	crosshair_label.offset_left = -14
	crosshair_label.offset_top = -24
	crosshair_label.offset_right = 14
	crosshair_label.offset_bottom = 24
	crosshair_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	crosshair_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	crosshair_label.add_theme_font_size_override("font_size", 32)
	crosshair_label.add_theme_color_override("font_color", Color(0.92, 0.96, 0.84, 0.92))
	crosshair_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	crosshair_label.add_theme_constant_override("shadow_offset_x", 2)
	crosshair_label.add_theme_constant_override("shadow_offset_y", 2)
	layer.add_child(crosshair_label)
	_build_touch_controls(layer)
	_apply_mobile_ui_scale()

func _apply_mobile_ui_scale() -> void:
	var viewport_size := Vector2(DisplayServer.window_get_size())
	var scale_factor := clampf(minf(viewport_size.x / 1280.0, viewport_size.y / 720.0), 0.72, 1.0)
	for control in hud_layer.get_children():
		if control is Button or control is PanelContainer:
			control.scale = Vector2.ONE * scale_factor

func _make_touch_button(layer: CanvasLayer, text_value: String, anchor: Vector2, offset: Vector2, button_size: Vector2, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text_value
	button.anchor_left = anchor.x
	button.anchor_top = anchor.y
	button.anchor_right = anchor.x
	button.anchor_bottom = anchor.y
	button.offset_left = offset.x
	button.offset_top = offset.y
	button.offset_right = offset.x + button_size.x
	button.offset_bottom = offset.y + button_size.y
	button.add_theme_font_size_override("font_size", 19)
	button.custom_minimum_size = button_size
	button.focus_mode = Control.FOCUS_NONE
	button.modulate = Color(1, 1, 1, 0.88)
	layer.add_child(button)
	button.pressed.connect(callback)
	return button

func _build_touch_controls(layer: CanvasLayer) -> void:
	# Direcional virtual: cada botão mantém a direção enquanto pressionado.
	_make_hold_button(layer, "▲", Vector2(0, 1), Vector2(112, -190), Vector2(66, 62), "up")
	_make_hold_button(layer, "▼", Vector2(0, 1), Vector2(112, -72), Vector2(66, 62), "down")
	_make_hold_button(layer, "◀", Vector2(0, 1), Vector2(42, -131), Vector2(66, 62), "left")
	_make_hold_button(layer, "▶", Vector2(0, 1), Vector2(182, -131), Vector2(66, 62), "right")
	_make_touch_button(layer, "ATIRAR", Vector2(1, 1), Vector2(-148, -115), Vector2(126, 76), _on_fire_pressed)
	_make_touch_button(layer, "MIRAR", Vector2(1, 1), Vector2(-282, -104), Vector2(112, 58), _on_aim_pressed)
	_make_touch_button(layer, "RECARREGAR", Vector2(1, 1), Vector2(-282, -38), Vector2(112, 54), _on_reload_pressed)
	_make_touch_button(layer, "CÂMERA", Vector2(1, 1), Vector2(-148, -194), Vector2(126, 58), _on_camera_pressed)
	_make_sprint_button(layer)

func _make_sprint_button(layer: CanvasLayer) -> void:
	var button := Button.new()
	button.text = "CORRER"
	button.anchor_left = 1.0
	button.anchor_top = 1.0
	button.anchor_right = 1.0
	button.anchor_bottom = 1.0
	button.offset_left = -148
	button.offset_top = -265
	button.offset_right = -22
	button.offset_bottom = -210
	button.add_theme_font_size_override("font_size", 17)
	button.focus_mode = Control.FOCUS_NONE
	button.modulate = Color(1.0, 0.88, 0.68, 0.9)
	layer.add_child(button)
	button.button_down.connect(player.set_mobile_sprint.bind(true))
	button.button_up.connect(player.set_mobile_sprint.bind(false))

func _make_hold_button(layer: CanvasLayer, caption: String, anchor: Vector2, offset: Vector2, button_size: Vector2, direction: String) -> void:
	var button := Button.new()
	button.text = caption
	button.anchor_left = anchor.x
	button.anchor_top = anchor.y
	button.anchor_right = anchor.x
	button.anchor_bottom = anchor.y
	button.offset_left = offset.x
	button.offset_top = offset.y
	button.offset_right = offset.x + button_size.x
	button.offset_bottom = offset.y + button_size.y
	button.add_theme_font_size_override("font_size", 24)
	button.focus_mode = Control.FOCUS_NONE
	button.modulate = Color(1, 1, 1, 0.82)
	layer.add_child(button)
	button.button_down.connect(_set_move_flag.bind(direction, true))
	button.button_up.connect(_set_move_flag.bind(direction, false))

func _set_move_flag(direction: String, pressed: bool) -> void:
	move_flags[direction] = pressed
	var x := float(move_flags["right"]) - float(move_flags["left"])
	var y := float(move_flags["down"]) - float(move_flags["up"])
	player.set_mobile_move(Vector2(x, y))

func _on_fire_pressed() -> void:
	player.fire_weapon()

func _on_aim_pressed() -> void:
	player.toggle_aim()

func _on_reload_pressed() -> void:
	player.reload_weapon()

func _on_camera_pressed() -> void:
	player.toggle_camera()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_R and is_instance_valid(player):
		player.reload_weapon()
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		_toggle_pause_menu()

func _toggle_pause_menu() -> void:
	if mission_phase == 3 or is_instance_valid(defeat_overlay) or is_instance_valid(victory_overlay):
		return
	if get_tree().paused:
		_resume_game()
	else:
		_show_pause_menu()

func _show_pause_menu() -> void:
	if is_instance_valid(pause_overlay):
		return
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	pause_overlay = ColorRect.new()
	pause_overlay.name = "Pause_Menu"
	pause_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	pause_overlay.color = Color(0.01, 0.025, 0.02, 0.86)
	pause_overlay.anchor_right = 1.0
	pause_overlay.anchor_bottom = 1.0
	hud_layer.add_child(pause_overlay)
	var panel := PanelContainer.new()
	panel.anchor_left = 0.5
	panel.anchor_top = 0.5
	panel.anchor_right = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -155
	panel.offset_top = -105
	panel.offset_right = 155
	panel.offset_bottom = 105
	pause_overlay.add_child(panel)
	var content := VBoxContainer.new()
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(content)
	var heading := Label.new()
	heading.text = "JOGO PAUSADO"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 25)
	content.add_child(heading)
	var resume_button := Button.new()
	resume_button.text = "CONTINUAR"
	resume_button.custom_minimum_size = Vector2(0, 48)
	resume_button.pressed.connect(_resume_game)
	content.add_child(resume_button)
	var hint := Label.new()
	hint.text = "OPERAÇÃO RONECA // 2032"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(hint)

func _resume_game() -> void:
	if is_instance_valid(pause_overlay):
		pause_overlay.queue_free()
		pause_overlay = null
	get_tree().paused = false
	if not OS.has_feature("android"):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _on_health_changed(value: int) -> void:
	if is_instance_valid(health_label):
		health_label.text = "VIDA CRÍTICA: %d" % value if value <= 25 else "VIDA: %d" % value

func _on_ammo_changed(value: int) -> void:
	if is_instance_valid(ammo_label) and is_instance_valid(player):
		_refresh_ammo_hud()

func _refresh_ammo_hud() -> void:
	if not is_instance_valid(ammo_label) or not is_instance_valid(player):
		return
	var current_ammo := player.ammo
	var reserve := player.reserve_ammo
	var ammo_color := Color(0.92, 0.96, 0.84)
	if player.reloading:
		ammo_label.text = "RECARREGANDO... %d / %d" % [current_ammo, reserve]
		ammo_color = Color(1.0, 0.78, 0.25)
	elif current_ammo == 0 and reserve == 0:
		ammo_label.text = "SEM MUNIÇÃO"
		ammo_color = Color(1.0, 0.18, 0.12)
	elif current_ammo <= 5:
		var ammo_pulse := 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) * 0.012)
		ammo_label.text = "MUNIÇÃO CRÍTICA: %d / %d" % [current_ammo, reserve]
		ammo_color = Color(1.0, 0.18 + ammo_pulse * 0.2, 0.08)
	elif current_ammo <= 10:
		ammo_label.text = "MUNIÇÃO BAIXA: %d / %d" % [current_ammo, reserve]
		ammo_color = Color(1.0, 0.72, 0.22)
	elif reserve <= 10:
		ammo_label.text = "RESERVA CRÍTICA: %d / %d" % [current_ammo, reserve]
		ammo_color = Color(1.0, 0.24, 0.18)
	elif reserve <= 30:
		ammo_label.text = "RESERVA BAIXA: %d / %d" % [current_ammo, reserve]
		ammo_color = Color(1.0, 0.72, 0.22)
	else:
		ammo_label.text = "MUNIÇÃO: %d / %d" % [current_ammo, reserve]
	ammo_label.add_theme_color_override("font_color", ammo_color)

func _on_reload_state_changed(is_reloading: bool) -> void:
	if not is_instance_valid(ammo_label):
		return
	if is_reloading:
		ammo_label.text = "RECARREGANDO..."
		ammo_label.add_theme_color_override("font_color", Color(1.0, 0.78, 0.28))
	else:
		_refresh_ammo_hud()

func _on_empty_triggered() -> void:
	if is_instance_valid(status_label):
		status_label.text = "SEM MUNIÇÃO // PROCURE SUPRIMENTOS"
	if is_instance_valid(ammo_label):
		ammo_label.text = "SEM MUNIÇÃO"
		ammo_label.add_theme_color_override("font_color", Color(1.0, 0.18, 0.12))


func _on_shot_fired() -> void:
	shots_fired += 1
	_update_accuracy_hud()

func _on_hit_confirmed() -> void:
	shots_hit += 1
	_update_accuracy_hud()
	hit_marker_timer = 0.16
	if is_instance_valid(crosshair_label):
		crosshair_label.text = "×"
	if is_instance_valid(status_label):
		status_label.text = "ALVO ATINGIDO"

func _on_headshot_confirmed() -> void:
	headshots += 1
	hit_marker_timer = 0.24
	if is_instance_valid(crosshair_label):
		crosshair_label.text = "✦"
		crosshair_label.add_theme_color_override("font_color", Color(1.0, 0.72, 0.2))
	if is_instance_valid(headshots_label):
		headshots_label.text = "TIROS NA CABEÇA: %d" % headshots
	if is_instance_valid(status_label):
		status_label.text = "TIRO NA CABEÇA // DANO CRÍTICO"

func _update_accuracy_hud() -> void:
	if is_instance_valid(accuracy_label):
		var accuracy := roundi(float(shots_hit) / float(maxi(1, shots_fired)) * 100.0)
		accuracy_label.text = "PRECISÃO: %d%%" % accuracy

func _on_enemy_defeated() -> void:
	total_eliminations += 1
	if is_instance_valid(eliminations_label):
		eliminations_label.text = "ELIMINAÇÕES: %d" % total_eliminations
	if is_instance_valid(status_label):
		status_label.text = "HOSTIL NEUTRALIZADO // +1 ELIMINAÇÃO"
	if mission_phase == 0:
		enemies_remaining = maxi(0, enemies_remaining - 1)
		objective_label.text = "HOSTIS RESTANTES: %d" % enemies_remaining
		if enemies_remaining <= 0:
			mission_phase = 1
			objective_label.text = "NOVO OBJETIVO: alcance a extração"
			status_label.text = "BALIZA VERDE ATIVADA AO NORTE"
	elif mission_phase == 2:
		second_wave_remaining = maxi(0, second_wave_remaining - 1)
		if second_wave_remaining <= 0:
			_complete_campaign_mission()

func _on_player_damaged(amount: int) -> void:
	total_damage_taken += maxi(0, amount)
	if is_instance_valid(damage_taken_label):
		damage_taken_label.text = "DANO SOFRIDO: %d" % total_damage_taken
	damage_flash_timer = 0.32
	if is_instance_valid(damage_overlay):
		damage_overlay.color = Color(0.85, 0.025, 0.015, 0.34)
	if is_instance_valid(status_label):
		status_label.text = "ATENÇÃO: VOCÊ ESTÁ SOB FOGO"
