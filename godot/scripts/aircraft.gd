extends CharacterBody3D
class_name WbmAircraft

signal destroyed(vehicle: WbmAircraft)

@export var team := 0
@export var max_health := 120.0
@export var throttle_acceleration := 22.0
@export var max_speed := 95.0
@export var turn_rate := 1.05
@export var projectile_scene: PackedScene

var health := 120.0
var speed := 25.0
var throttle := 0.35
var fire_cooldown := 0.0
var gun_audio_timer := 0.0
var is_player := false
var target: Node3D
var ai_target_scan_timer := 0.0
var _visual_material: StandardMaterial3D
var _control_surface_material: StandardMaterial3D
var _fairing_material: StandardMaterial3D
var _surface_normal_texture: NoiseTexture2D
var _surface_roughness_texture: NoiseTexture2D
var stall_warning := false
var engine_health := 100.0
var control_health := 100.0
var oil_leak_time := 0.0
var module_status := "СИСТЕМЫ ИСПРАВНЫ"
var _crash_emitted := false
var _propeller: Node3D
var _left_aileron: Node3D
var _right_aileron: Node3D
var _elevator: Node3D
var _rudder: Node3D
var _visual_time := 0.0
var _control_surface_timer := 0.05
var _bank_angle := 0.0

var _aircraft_scorch_marks: Array[MeshInstance3D] = []
func apply_hangar_paint(paint: Color) -> void:
	if is_instance_valid(_visual_material):
		_visual_material.albedo_color = paint

func _make_hangar_camo_texture(paint_id: String) -> ImageTexture:
	var palettes := {
		"olive": [Color(0.20, 0.27, 0.18), Color(0.29, 0.34, 0.22), Color(0.12, 0.17, 0.13)],
		"woodland": [Color(0.22, 0.29, 0.18), Color(0.39, 0.34, 0.22), Color(0.12, 0.18, 0.15)],
		"desert": [Color(0.58, 0.47, 0.31), Color(0.72, 0.62, 0.43), Color(0.36, 0.30, 0.22)],
		"winter": [Color(0.72, 0.75, 0.73), Color(0.88, 0.88, 0.82), Color(0.43, 0.49, 0.50)],
		"navy": [Color(0.16, 0.27, 0.34), Color(0.29, 0.38, 0.42), Color(0.09, 0.16, 0.22)],
		"urban": [Color(0.36, 0.39, 0.38), Color(0.55, 0.55, 0.51), Color(0.22, 0.25, 0.26)]
	}
	var colors: Array = palettes.get(paint_id, palettes["olive"])
	var broad_noise := FastNoiseLite.new()
	broad_noise.seed = 731 + abs(paint_id.hash() % 10000)
	broad_noise.frequency = 0.055
	broad_noise.fractal_octaves = 2
	var detail_noise := FastNoiseLite.new()
	detail_noise.seed = broad_noise.seed + 97
	detail_noise.frequency = 0.42
	var image := Image.create(512, 512, false, Image.FORMAT_RGBA8)
	var micro_noise := FastNoiseLite.new()
	micro_noise.seed = broad_noise.seed + 211
	micro_noise.frequency = 1.65
	for y in range(512):
		for x in range(512):
			var broad := broad_noise.get_noise_2d(float(x), float(y))
			var index := 0
			if broad > 0.20:
				index = 1
			elif broad < -0.28:
				index = 2
			var wear := detail_noise.get_noise_2d(float(x), float(y)) * 0.045 + micro_noise.get_noise_2d(float(x), float(y)) * 0.018
			var color: Color = colors[index]
			color = Color(
				clampf(color.r + wear, 0.0, 1.0),
				clampf(color.g + wear, 0.0, 1.0),
				clampf(color.b + wear, 0.0, 1.0),
				1.0
			)
			image.set_pixel(x, y, color)
	return ImageTexture.create_from_image(image)

func apply_hangar_camo(paint_id: String) -> void:
	var camo_texture := _make_hangar_camo_texture(paint_id)
	for material in [_visual_material, _control_surface_material, _fairing_material]:
		if is_instance_valid(material):
			material.albedo_texture = camo_texture
			material.albedo_color = Color.WHITE

func _ready() -> void:
	add_to_group("combat_vehicles")
	health = max_health
	_build_aircraft()
	var audio := get_tree().get_first_node_in_group("wbm_audio_manager")
	if audio:
		audio.attach_engine(self, "aircraft")
	if not is_player:
		# Spread target acquisition across frames when many aircraft are active.
		ai_target_scan_timer = randf_range(0.0, 0.9)

func _process(delta: float) -> void:
	_visual_time += delta
	if is_instance_valid(_propeller):
		var engine_factor := clampf(engine_health / 100.0, 0.0, 1.0)
		_propeller.rotate_object_local(Vector3(0, 0, 1), delta * (18.0 + speed * 0.9) * engine_factor)
	# Tiny idle control-surface movements are decorative; update them at 20 Hz.
	# Keep the propeller above on every frame so its motion remains smooth.
	_control_surface_timer -= delta
	if _control_surface_timer > 0.0:
		return
	_control_surface_timer = 0.05
	var control_factor := clampf(control_health / 100.0, 0.2, 1.0)
	if is_instance_valid(_left_aileron):
		_left_aileron.rotation.z = sin(_visual_time * 2.4) * 0.025 * control_factor
	if is_instance_valid(_right_aileron):
		_right_aileron.rotation.z = -sin(_visual_time * 2.4) * 0.025 * control_factor
	if is_instance_valid(_elevator):
		_elevator.rotation.x = sin(_visual_time * 1.7) * 0.018 * control_factor
	if is_instance_valid(_rudder):
		_rudder.rotation.y = sin(_visual_time * 1.3) * 0.025 * control_factor

func _physics_process(delta: float) -> void:
	fire_cooldown = maxf(0.0, fire_cooldown - delta)
	gun_audio_timer = maxf(0.0, gun_audio_timer - delta)
	if is_player:
		_player_flight(delta)
	else:
		_ai_flight(delta)
	if engine_health < 55.0 and engine_health > 0.0:
		oil_leak_time += delta
		if oil_leak_time > 10.0:
			engine_health = maxf(0.0, engine_health - delta * 1.8)
	if engine_health <= 0.0:
		speed = move_toward(speed, 16.0, throttle_acceleration * delta)
		velocity.y -= 7.5 * delta
	velocity += Vector3.DOWN * 9.81 * delta * (0.15 if speed > 18.0 and engine_health > 0.0 else 1.0)
	move_and_slide()
	# Keep a small terrain clearance in the current arena; the aircraft must
	# remain controllable instead of scraping along the ground at 3 metres.
	if global_position.y < 8.0:
		global_position.y = 8.0
		velocity.y = maxf(0.0, velocity.y)
		if engine_health <= 0.0 and not _crash_emitted:
			_crash_emitted = true
			health = 0.0
			destroyed.emit(self)
			queue_free()
			return
	if global_position.y > 150.0:
		global_position.y = 150.0
		velocity.y = minf(0.0, velocity.y)

func _ai_flight(delta: float) -> void:
	ai_target_scan_timer -= delta
	if ai_target_scan_timer <= 0.0 or not is_instance_valid(target) or not target.has_method("apply_damage") or float(target.get("health")) <= 0.0:
		target = _find_enemy_target()
		ai_target_scan_timer = 0.9
	if not is_instance_valid(target):
		velocity = -global_transform.basis.z * speed
		return
	var to_target := target.global_position - global_position
	var aim_point := target.global_position + Vector3.UP * 1.5
	speed = move_toward(speed, max_speed * 0.72, throttle_acceleration * delta)
	var control_authority := clampf(speed / 45.0, 0.2, 1.0) * clampf(control_health / 100.0, 0.25, 1.0)
	if to_target.length() > 0.5:
		var desired_transform := global_transform.looking_at(aim_point, Vector3.UP)
		global_transform = global_transform.interpolate_with(desired_transform, clampf(turn_rate * control_authority * delta, 0.0, 1.0))
	velocity = -global_transform.basis.z * speed
	if to_target.length() < 115.0 and absf(to_target.normalized().dot(-global_transform.basis.z)) > 0.82:
		fire_weapon()

func _find_enemy_target() -> Node3D:
	var best: Node3D
	var best_distance := INF
	var manager := get_tree().get_first_node_in_group("game_manager")
	var candidates: Array = manager.get_combat_vehicle_snapshot() if manager and manager.has_method("get_combat_vehicle_snapshot") else get_tree().get_nodes_in_group("combat_vehicles")
	for candidate in candidates:
		if not is_instance_valid(candidate) or not candidate.has_method("apply_damage"):
			continue
		if int(candidate.get("team")) == team or float(candidate.get("health")) <= 0.0:
			continue
		var distance := global_position.distance_squared_to(candidate.global_position)
		if distance < best_distance:
			best_distance = distance
			best = candidate as Node3D
	return best

func _player_flight(delta: float) -> void:
	var pitch := Input.get_action_strength("air_pitch_down") - Input.get_action_strength("air_pitch_up")
	var roll := Input.get_action_strength("air_roll_right") - Input.get_action_strength("air_roll_left")
	var yaw := Input.get_action_strength("air_yaw_right") - Input.get_action_strength("air_yaw_left")
	# The mobile stick commands a coordinated bank-and-turn. Bank is limited
	# and self-centres on release, so holding the stick cannot cause endless rolls.
	yaw += roll * 0.55
	throttle = clampf(throttle + Input.get_axis("air_throttle_down", "air_throttle_up") * delta * 0.35, 0.12, 1.0)
	speed = move_toward(speed, max_speed * throttle, throttle_acceleration * delta)
	stall_warning = speed < 22.0
	var control_authority := clampf(speed / 45.0, 0.2, 1.0) * clampf(control_health / 100.0, 0.25, 1.0)
	var target_bank := roll * 0.58
	var next_bank := move_toward(_bank_angle, target_bank, delta * 1.7)
	rotate_object_local(Vector3.FORWARD, next_bank - _bank_angle)
	_bank_angle = next_bank
	rotate_object_local(Vector3.RIGHT, pitch * turn_rate * control_authority * delta)
	# Yaw must stay aligned to world-up; rotating around the banked local
	# up-axis couples rudder input to roll and can prevent a clean horizontal turn.
	global_rotate(Vector3.UP, yaw * turn_rate * control_authority * delta)
	velocity = -global_transform.basis.z * speed
	if stall_warning:
		velocity += Vector3.DOWN * (22.0 - speed) * 0.22
	if Input.is_action_pressed("air_fire"):
		fire_weapon()

func fire_weapon() -> void:
	if fire_cooldown > 0.0 or WbmAircraftBullet.active_count >= WbmAircraftBullet.MAX_ACTIVE:
		return
	fire_cooldown = 0.18
	var bolt := Area3D.new()
	var visual := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.12
	mesh.height = 0.24
	visual.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.55, 0.15)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.3, 0.05)
	visual.material_override = mat
	bolt.add_child(visual)
	var shape_node := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 0.2
	shape_node.shape = shape
	bolt.add_child(shape_node)
	bolt.set_script(load("res://scripts/aircraft_bullet.gd"))
	bolt.set_meta("team", team)
	bolt.set_meta("direction", -global_transform.basis.z)
	get_tree().current_scene.add_child(bolt)
	bolt.global_position = global_position - global_transform.basis.z * 4.0
	if gun_audio_timer <= 0.0:
		var audio := get_tree().get_first_node_in_group("wbm_audio_manager")
		if audio:
			audio.play_event("gun", bolt.global_position, -8.0)
		gun_audio_timer = 0.42

func apply_damage(amount: float, attacker_team: int, impact: Vector3 = Vector3.ZERO) -> void:
	if attacker_team == team or health <= 0.0:
		return
	if impact != Vector3.ZERO and health > amount:
		_add_aircraft_scorch(impact)
	var local_hit := to_local(impact) if impact != Vector3.ZERO else Vector3.ZERO
	if absf(local_hit.x) > 1.65:
		engine_health = maxf(0.0, engine_health - amount * 1.35)
		if engine_health < 55.0:
			module_status = "УТЕЧКА МАСЛА / ДВИГАТЕЛЬ"
		else:
			module_status = "ДВИГАТЕЛЬ ПОВРЕЖДЁН"
	elif local_hit.z > 1.5:
		control_health = maxf(0.0, control_health - amount * 1.5)
		module_status = "РУЛЕВОЕ УПРАВЛЕНИЕ %d%%" % roundi(control_health)
	else:
		module_status = "ФЮЗЕЛЯЖ ПОВРЕЖДЁН"
	health = maxf(0.0, health - amount)
	if health <= 0.0:
		var audio := get_tree().get_first_node_in_group("wbm_audio_manager")
		if audio:
			audio.play_event("explosion", global_position, 0.0)
		destroyed.emit(self)
		queue_free()

func _build_aircraft() -> void:
	var collision := CollisionShape3D.new()
	var collision_shape := SphereShape3D.new()
	collision_shape.radius = 2.35
	collision.shape = collision_shape
	add_child(collision)
	_visual_material = StandardMaterial3D.new()
	_visual_material.albedo_color = Color(0.24, 0.31, 0.35) if team == 0 else Color(0.42, 0.19, 0.15)
	_visual_material.metallic = 0.24
	_visual_material.metallic_specular = 0.68
	_visual_material.roughness = 0.66
	_visual_material.albedo_texture = _make_aircraft_surface_texture()
	_surface_normal_texture = _make_aircraft_normal_texture()
	_surface_roughness_texture = _make_aircraft_roughness_texture()
	_visual_material.uv1_scale = Vector3(3.0, 3.0, 3.0)
	_visual_material.normal_enabled = true
	_visual_material.normal_texture = _surface_normal_texture
	_visual_material.normal_scale = 0.2
	_visual_material.roughness_texture = _surface_roughness_texture
	var dark := _air_material(Color(0.07, 0.085, 0.09), 0.72, 0.42)
	# Slightly transparent blue-grey glazing catches the scene lighting while
	# keeping the pilot canopy readable on mobile screens.
	var glass := _air_material(Color(0.12, 0.28, 0.34, 0.58), 0.48, 0.16)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.metallic_specular = 0.72
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	var fuselage := _air_cylinder(0.43, 6.1, Vector3(0, 0, 0), Vector3(PI / 2.0, 0, 0), _visual_material, 20)
	_air_box(Vector3(0.72, 0.38, 2.3), Vector3(0, 0.08, 0.15), _visual_material)
	_air_cylinder(0.4, 0.85, Vector3(0, 0, -3.38), Vector3(PI / 2.0, 0, 0), dark, 16)
	_air_cylinder(0.19, 0.34, Vector3(0, 0, -3.91), Vector3(PI / 2.0, 0, 0), steel_air(), 16)
	# Animated original propeller assembly.
	_propeller = Node3D.new()
	_propeller.name = "AnimatedPropeller"
	_propeller.position = Vector3(0, 0, -4.12)
	add_child(_propeller)
	var prop_hub := MeshInstance3D.new()
	var prop_hub_mesh := CylinderMesh.new()
	prop_hub_mesh.top_radius = 0.14
	prop_hub_mesh.bottom_radius = 0.16
	prop_hub_mesh.height = 0.28
	prop_hub_mesh.radial_segments = 16
	prop_hub.mesh = prop_hub_mesh
	prop_hub.rotation.x = PI / 2.0
	prop_hub.material_override = steel_air()
	_propeller.add_child(prop_hub)
	for blade_angle in [0.0, PI]:
		var blade := MeshInstance3D.new()
		var blade_mesh := BoxMesh.new()
		blade_mesh.size = Vector3(0.16, 1.35, 0.075)
		blade.mesh = blade_mesh
		blade.position = Vector3(0, 0.78, 0)
		blade.rotation.z = blade_angle
		blade.material_override = dark
		_propeller.add_child(blade)

	var wings := _air_box(Vector3(11.2, 0.2, 1.55), Vector3(0, -0.12, -0.32), _visual_material)
	var wing_tip_l := _air_box(Vector3(1.15, 0.16, 1.05), Vector3(-5.65, -0.12, -0.25), dark)
	wing_tip_l.rotation.y = -0.08
	var wing_tip_r := _air_box(Vector3(1.15, 0.16, 1.05), Vector3(5.65, -0.12, -0.25), dark)
	wing_tip_r.rotation.y = 0.08
	_air_box(Vector3(3.25, 0.16, 0.82), Vector3(0, 0.12, 2.18), _visual_material)
	_air_box(Vector3(0.2, 1.45, 1.05), Vector3(0, 0.67, 2.35), _visual_material)
	_air_box(Vector3(0.72, 0.12, 0.62), Vector3(0, 0.48, 2.35), dark)

	# Raised cockpit glazing and framed canopy.
	var canopy := MeshInstance3D.new()
	canopy.name = "CockpitCanopy"
	var canopy_mesh := SphereMesh.new()
	canopy_mesh.radius = 0.62
	canopy_mesh.height = 1.0
	canopy.mesh = canopy_mesh
	canopy.scale = Vector3(0.72, 0.72, 1.55)
	canopy.position = Vector3(0, 0.48, -0.78)
	canopy.material_override = glass
	add_child(canopy)
	_air_box(Vector3(0.06, 0.09, 1.15), Vector3(0, 0.87, -0.82), dark)

	# Canopy side rails, rear frame and front windscreen reinforcement.
	var canopy_frame_mat := _air_material(Color(0.19, 0.22, 0.23), 0.78, 0.38)
	for canopy_side in [-1.0, 1.0]:
		_air_box(Vector3(0.055, 0.075, 1.55), Vector3(canopy_side * 0.405, 0.53, -0.78), canopy_frame_mat)
		_air_box(Vector3(0.07, 0.08, 0.12), Vector3(canopy_side * 0.40, 0.78, -1.45), canopy_frame_mat)
	_air_box(Vector3(0.78, 0.075, 0.07), Vector3(0, 0.83, -1.48), canopy_frame_mat)
	_air_box(Vector3(0.72, 0.06, 0.06), Vector3(0, 0.88, -0.15), canopy_frame_mat)
	# Distinctive low-intensity wingtip navigation lamps.
	var nav_red := _air_material(Color(0.85, 0.08, 0.045), 0.05, 0.3)
	nav_red.emission_enabled = true
	nav_red.emission = Color(0.3, 0.02, 0.01)
	var nav_green := _air_material(Color(0.04, 0.72, 0.18), 0.05, 0.3)
	nav_green.emission_enabled = true
	nav_green.emission = Color(0.01, 0.22, 0.04)
	_air_box(Vector3(0.22, 0.12, 0.18), Vector3(-5.95, -0.06, -0.28), nav_red)
	_air_box(Vector3(0.22, 0.12, 0.18), Vector3(5.95, -0.06, -0.28), nav_green)

	# Twin engine nacelles, exhausts, pylons and wing hardpoints.
	for side in [-1.0, 1.0]:
		_air_cylinder(0.22, 2.35, Vector3(side * 2.45, -0.05, 0.72), Vector3(PI / 2.0, 0, 0), dark, 16)
		_air_cylinder(0.18, 0.22, Vector3(side * 2.45, -0.05, 1.95), Vector3(PI / 2.0, 0, 0), steel_air(), 16)
		_air_box(Vector3(0.18, 0.58, 0.22), Vector3(side * 3.45, -0.35, -0.34), dark)
		_air_cylinder(0.09, 1.65, Vector3(side * 3.5, -0.45, -0.88), Vector3(PI / 2.0, 0, 0), steel_air(), 12)
		_air_box(Vector3(0.32, 0.14, 0.9), Vector3(side * 4.65, -0.18, 0.35), dark)
		_air_box(Vector3(0.12, 0.16, 0.42), Vector3(side * 5.25, -0.05, -0.34), glass)

	var marking := _air_material(Color(0.95, 0.48, 0.12) if team == 0 else Color(0.78, 0.22, 0.13), 0.22, 0.62)
	# Fixed landing gear assemblies with oleo struts, hubs, brake discs and doors.
	var tyre_mat := _air_material(Color(0.025, 0.03, 0.032), 0.0, 0.96)
	var hub_mat := _air_material(Color(0.24, 0.27, 0.29), 0.82, 0.38)
	for side in [-1.0, 1.0]:
		var gear_x: float = side * 2.05
		_air_cylinder(0.075, 0.82, Vector3(gear_x, -0.48, 0.48), Vector3(0, 0, side * -0.16), hub_mat, 12)
		_air_cylinder(0.34, 0.17, Vector3(gear_x, -0.91, 0.48), Vector3(PI / 2.0, 0, PI / 2.0), tyre_mat, 20)
		_air_cylinder(0.19, 0.19, Vector3(gear_x, -0.91, 0.48), Vector3(PI / 2.0, 0, PI / 2.0), hub_mat, 16)
		_air_cylinder(0.10, 0.20, Vector3(gear_x, -0.91, 0.48), Vector3(PI / 2.0, 0, PI / 2.0), steel_air(), 12)
		_air_box(Vector3(0.42, 0.055, 0.62), Vector3(gear_x, -0.34, 0.48), dark)
		_air_box(Vector3(0.12, 0.035, 0.72), Vector3(gear_x, -0.27, 0.48), marking)
	# Nose wheel and twin fork.
	_air_cylinder(0.065, 0.68, Vector3(0, -0.48, -2.42), Vector3.ZERO, hub_mat, 12)
	_air_cylinder(0.27, 0.14, Vector3(0, -0.82, -2.42), Vector3(PI / 2.0, 0, PI / 2.0), tyre_mat, 18)
	_air_cylinder(0.14, 0.16, Vector3(0, -0.82, -2.42), Vector3(PI / 2.0, 0, PI / 2.0), hub_mat, 14)
	_air_box(Vector3(0.42, 0.055, 0.55), Vector3(0, -0.31, -2.42), dark)
	# Original underwing pylons, stores rails and gun-port detailing.
	var ordnance_mat := _air_material(Color(0.19, 0.21, 0.20), 0.58, 0.62)
	var warning_mat := _air_material(Color(0.78, 0.36, 0.10), 0.18, 0.72)
	for side in [-1.0, 1.0]:
		for station in range(2):
			var station_x: float = side * (2.95 + float(station) * 1.45)
			_air_box(Vector3(0.22, 0.42, 0.34), Vector3(station_x, -0.39, 0.38), ordnance_mat)
			_air_box(Vector3(0.12, 0.055, 0.62), Vector3(station_x, -0.61, 0.38), steel_air())
			_air_cylinder(0.105, 1.28, Vector3(station_x, -0.79, 0.38), Vector3(PI / 2.0, 0, 0), ordnance_mat, 14)
			_air_cylinder(0.11, 0.12, Vector3(station_x, -0.79, -0.28), Vector3(PI / 2.0, 0, 0), warning_mat, 12)
		# Wing-root gun ports and inspection marks.
		_air_cylinder(0.065, 0.07, Vector3(side * 1.02, -0.105, -1.08), Vector3(PI / 2.0, 0, 0), dark, 12)
		_air_box(Vector3(0.22, 0.018, 0.11), Vector3(side * 1.02, -0.005, -1.28), warning_mat)
	# Wing access panels and recessed-looking inspection covers.
	for side in [-1.0, 1.0]:
		for panel_index in range(3):
			var panel_x: float = side * (1.2 + float(panel_index) * 0.82)
			_air_box(Vector3(0.48, 0.018, 0.34), Vector3(panel_x, -0.015, -0.28), dark)
			_air_box(Vector3(0.34, 0.012, 0.025), Vector3(panel_x, -0.003, -0.43), steel_air())
	# Antenna, pitot probe and small surface panels.
	_air_cylinder(0.035, 0.8, Vector3(0, 0.53, 1.55), Vector3.ZERO, dark, 8)
	_air_cylinder(0.035, 0.9, Vector3(0, 0.02, -3.25), Vector3(PI / 2.0, 0, 0), steel_air(), 8)
	_air_box(Vector3(0.14, 0.08, 0.65), Vector3(0, -0.15, 1.15), dark)
	# Original squadron bands and maintenance panels.
	for side in [-1.0, 1.0]:
		_air_box(Vector3(0.72, 0.035, 0.28), Vector3(side * 3.9, -0.005, -0.3), marking)
		_air_box(Vector3(0.36, 0.035, 0.22), Vector3(side * 4.65, -0.005, -0.3), dark)
		_air_box(Vector3(0.18, 0.035, 0.52), Vector3(side * 0.34, -0.22, 0.35), dark)
	_air_box(Vector3(0.5, 0.035, 0.42), Vector3(0, -0.22, -2.1), marking)
	# Flight-control surfaces, hinge lines and engine intake lips.
	var control_mat := _air_material(Color(0.13, 0.17, 0.19) if team == 0 else Color(0.25, 0.12, 0.10), 0.48, 0.68)
	for side in [-1.0, 1.0]:
		var hinge := Node3D.new()
		hinge.position = Vector3(side * 4.15, -0.235, 0.62)
		add_child(hinge)
		var aileron := MeshInstance3D.new()
		var aileron_mesh := BoxMesh.new()
		aileron_mesh.size = Vector3(2.25, 0.075, 0.32)
		aileron.mesh = aileron_mesh
		aileron.material_override = control_mat
		hinge.add_child(aileron)
		aileron.rotation.y = side * 0.035
		if side < 0.0:
			_left_aileron = hinge
		else:
			_right_aileron = hinge
		_air_box(Vector3(2.15, 0.025, 0.045), Vector3(side * 4.1, -0.235, 0.43), dark)
		_air_cylinder(0.245, 0.09, Vector3(side * 2.45, -0.05, -0.42), Vector3(PI / 2.0, 0, 0), steel_air(), 20)
		_air_box(Vector3(0.42, 0.06, 0.18), Vector3(side * 2.45, -0.23, 1.72), marking)
	_elevator = Node3D.new()
	_elevator.position = Vector3(0, 0.08, 2.62)
	add_child(_elevator)
	var elevator_mesh := MeshInstance3D.new()
	var elevator_shape := BoxMesh.new()
	elevator_shape.size = Vector3(2.65, 0.07, 0.28)
	elevator_mesh.mesh = elevator_shape
	elevator_mesh.material_override = control_mat
	_elevator.add_child(elevator_mesh)
	_rudder = Node3D.new()
	_rudder.position = Vector3(0, 0.78, 2.35)
	add_child(_rudder)
	var rudder_mesh := MeshInstance3D.new()
	var rudder_shape := BoxMesh.new()
	rudder_shape.size = Vector3(0.2, 0.78, 0.16)
	rudder_mesh.mesh = rudder_shape
	rudder_mesh.material_override = control_mat
	_rudder.add_child(rudder_mesh)
	_air_box(Vector3(0.08, 0.08, 0.72), Vector3(0, 0.78, 2.35), steel_air())

	# Final airframe detailing: trailing-edge flaps, hinges, aerials, pitot probe and gun ports.
	_control_surface_material = _air_material(Color(0.17, 0.22, 0.24), 0.62, 0.58)
	_control_surface_material.albedo_texture = _visual_material.albedo_texture
	_control_surface_material.uv1_scale = Vector3(3.0, 3.0, 3.0)
	_control_surface_material.normal_enabled = true
	_control_surface_material.normal_texture = _surface_normal_texture
	_control_surface_material.normal_scale = 0.16
	_control_surface_material.roughness_texture = _surface_roughness_texture
	var fastener_mat := _air_material(Color(0.36, 0.39, 0.39), 0.82, 0.42)
	for side in [-1.0, 1.0]:
		# Segmented flap panels and hinge fairings along both wing trailing edges.
		for flap_index in range(3):
			var flap_x: float = side * (1.15 + float(flap_index) * 1.28)
			var flap := _air_box(Vector3(1.12, 0.075, 0.48), Vector3(flap_x, -0.13, 0.76), _control_surface_material)
			flap.rotation.x = -0.035
			for hinge_index in range(2):
				_air_cylinder(0.045, 0.18, Vector3(flap_x + side * (hinge_index - 0.5) * 0.72, -0.19, 0.48), Vector3(0, 0, PI / 2.0), fastener_mat, 8)
		# Wing access covers and restrained fastener rows.
		for panel_index in range(3):
			var panel_x: float = side * (1.0 + float(panel_index) * 1.25)
			_air_box(Vector3(0.62, 0.018, 0.34), Vector3(panel_x, -0.008, -0.35), _control_surface_material)
			for bolt_index in range(4):
				var bolt_x: float = panel_x + (float(bolt_index) - 1.5) * 0.13
				_air_cylinder(0.018, 0.022, Vector3(bolt_x, 0.006, -0.48), Vector3.ZERO, fastener_mat, 6)
		# Exhaust lips and inspection details on the engine nacelles.
		_air_cylinder(0.235, 0.12, Vector3(side * 2.45, -0.05, 1.98), Vector3(PI / 2.0, 0, 0), fastener_mat, 16)
		_air_box(Vector3(0.12, 0.06, 0.38), Vector3(side * 2.45, 0.20, 0.85), dark)
	# Pitot tube on the port wing and dorsal radio aerial.
	_air_cylinder(0.025, 0.82, Vector3(-5.15, -0.04, -0.72), Vector3(PI / 2.0, 0, 0), fastener_mat, 8)
	_air_cylinder(0.025, 0.62, Vector3(0, 0.72, 1.35), Vector3(0.16, 0, 0), dark, 8)
	_air_cylinder(0.035, 0.16, Vector3(0, 0.99, 1.63), Vector3.ZERO, fastener_mat, 8)
	# Recessed-looking gun ports and small service panels at the wing roots.
	for side in [-1.0, 1.0]:
		for port_index in range(2):
			_air_cylinder(0.055, 0.035, Vector3(side * (1.35 + float(port_index) * 0.34), -0.005, -1.02), Vector3(PI / 2.0, 0, 0), dark, 10)
		_air_box(Vector3(0.32, 0.025, 0.22), Vector3(side * 0.82, 0.015, -0.38), marking)

	# Airframe finish pass: access fasteners, panel joints and exhaust heat shields.
	var panel_line := _air_material(Color(0.075, 0.09, 0.095), 0.35, 0.88)
	var fastener := _air_material(Color(0.48, 0.51, 0.50), 0.82, 0.42)
	for side in [-1.0, 1.0]:
		# Fine segmented inspection panels along the wing roots.
		for panel_index in range(4):
			var px: float = side * (0.78 + float(panel_index) * 0.62)
			_air_box(Vector3(0.025, 0.012, 0.42), Vector3(px, -0.002, -0.30), panel_line)
			for fastener_index in range(3):
				var fz := -0.44 + float(fastener_index) * 0.14
				_air_cylinder(0.018, 0.018, Vector3(px + side * 0.12, 0.012, fz), Vector3.ZERO, fastener, 6)
		# Exhaust heat-stain rings and protective service panels.
		_air_cylinder(0.255, 0.055, Vector3(side * 2.45, -0.05, 2.08), Vector3(PI / 2.0, 0, 0), fastener, 18)
		_air_box(Vector3(0.52, 0.035, 0.28), Vector3(side * 2.45, 0.18, 0.95), panel_line)
	# Tailplane trim tabs and dorsal antenna base.
	_air_box(Vector3(0.68, 0.035, 0.10), Vector3(0, 0.15, 2.77), fastener)
	_air_box(Vector3(0.22, 0.08, 0.26), Vector3(0, 0.56, 1.40), panel_line)


	# Airframe silhouette pass: wing-root fairings, flap-track covers and tail service details.
	_fairing_material = _air_material(Color(0.16, 0.19, 0.20), 0.58, 0.66)
	_fairing_material.albedo_texture = _visual_material.albedo_texture
	_fairing_material.uv1_scale = Vector3(3.0, 3.0, 3.0)
	_fairing_material.normal_enabled = true
	_fairing_material.normal_texture = _surface_normal_texture
	_fairing_material.normal_scale = 0.16
	_fairing_material.roughness_texture = _surface_roughness_texture
	for side in [-1.0, 1.0]:
		_air_box(Vector3(0.62, 0.13, 1.18), Vector3(side * 1.18, -0.12, 0.18), _fairing_material)
		for track_index in range(3):
			var track_x: float = side * (1.55 + float(track_index) * 1.18)
			_air_box(Vector3(0.13, 0.10, 0.62), Vector3(track_x, -0.20, 0.70), dark)
			_air_box(Vector3(0.09, 0.07, 0.46), Vector3(track_x, -0.26, 0.70), steel_air())
		# Reinforced tailplane root and rudder hinge fairings.
		_air_box(Vector3(0.42, 0.10, 0.48), Vector3(side * 0.82, 0.10, 2.35), _fairing_material)
	# Two dorsal blade antennas with low-profile mounting plates.
	for antenna_x in [-0.24, 0.24]:
		_air_box(Vector3(0.10, 0.045, 0.28), Vector3(antenna_x, 0.45, 1.05), dark)
		_air_box(Vector3(0.025, 0.34, 0.035), Vector3(antenna_x, 0.63, 1.05), steel_air())

func _add_aircraft_scorch(impact: Vector3) -> void:
	_aircraft_scorch_marks.erase(null)
	while _aircraft_scorch_marks.size() >= 6:
		var oldest_mark: MeshInstance3D = _aircraft_scorch_marks.pop_front()
		if is_instance_valid(oldest_mark):
			oldest_mark.queue_free()
	var mark := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.3
	mesh.height = 0.08
	mark.mesh = mesh
	var mat := _air_material(Color(0.035, 0.028, 0.025), 0.0, 1.0)
	mark.material_override = mat
	mark.position = to_local(impact)
	mark.scale = Vector3(1.25, 0.2, 0.7)
	add_child(mark)
	_aircraft_scorch_marks.append(mark)


func _make_aircraft_surface_texture() -> NoiseTexture2D:
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	noise.frequency = 0.11
	noise.fractal_octaves = 5
	noise.fractal_gain = 0.36
	var texture := NoiseTexture2D.new()
	texture.noise = noise
	texture.width = 512
	texture.height = 512
	texture.seamless = true
	var gradient := Gradient.new()
	gradient.set_color(0, Color(0.78, 0.79, 0.76))
	gradient.set_color(1, Color(1.0, 1.0, 0.98))
	texture.color_ramp = gradient
	return texture


func _make_aircraft_normal_texture() -> NoiseTexture2D:
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	noise.frequency = 0.075
	noise.fractal_octaves = 5
	noise.fractal_gain = 0.32
	var texture := NoiseTexture2D.new()
	texture.noise = noise
	texture.width = 256
	texture.height = 256
	texture.seamless = true
	texture.as_normal_map = true
	texture.bump_strength = 0.045
	return texture

func _make_aircraft_roughness_texture() -> NoiseTexture2D:
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	noise.frequency = 0.065
	noise.fractal_octaves = 5
	noise.fractal_gain = 0.30
	var texture := NoiseTexture2D.new()
	texture.noise = noise
	texture.width = 256
	texture.height = 256
	texture.seamless = true
	var gradient := Gradient.new()
	gradient.set_color(0, Color(0.66, 0.66, 0.66))
	gradient.set_color(1, Color(0.92, 0.92, 0.92))
	texture.color_ramp = gradient
	return texture

func _air_material(color: Color, metal: float, rough: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.metallic = metal
	mat.roughness = rough
	return mat

func steel_air() -> StandardMaterial3D:
	return _air_material(Color(0.32, 0.36, 0.38), 0.82, 0.34)

func _air_box(size: Vector3, at: Vector3, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.position = at
	node.material_override = material
	add_child(node)
	return node

func _air_cylinder(radius: float, height: float, at: Vector3, angles: Vector3, material: Material, segments: int = 16) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius * 0.9
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = segments
	node.mesh = mesh
	node.position = at
	node.rotation = angles
	node.material_override = material
	add_child(node)
	return node
