extends CharacterBody3D
class_name WbmTank

signal destroyed(tank: WbmTank)

@export var is_player := false
@export var team := 0
@export var move_speed := 8.0
@export var turn_speed := 1.7
@export var max_health := 100.0
@export var reload_seconds := 1.6

var health := 100.0
var reload_left := 0.0
var target: Node3D
var ai_fire_timer := 0.0
var ai_target_scan_timer := 0.0
var turret: Node3D
var muzzle: Marker3D
var hull_material: StandardMaterial3D
var _painted_steel_material: StandardMaterial3D
var engine_damaged := false
var track_damaged := false
var gun_disabled_left := 0.0
var module_status := "НОРМА"
var repair_progress := 0.0
var repair_cooldown := 0.0
var _road_wheels: Array[MeshInstance3D] = []
var _suspension_phase := 0.0
var _wheel_visual_timer := 0.05

var _tank_scorch_marks: Array[MeshInstance3D] = []
func apply_hangar_paint(paint: Color) -> void:
	if is_instance_valid(hull_material):
		hull_material.albedo_color = paint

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
	if is_instance_valid(hull_material):
		hull_material.albedo_texture = camo_texture
		hull_material.albedo_color = Color.WHITE
	if is_instance_valid(_painted_steel_material):
		_painted_steel_material.albedo_texture = camo_texture
		_painted_steel_material.albedo_color = Color.WHITE

func _ready() -> void:
	add_to_group("combat_vehicles")
	health = max_health
	_build_vehicle()
	var audio := get_tree().get_first_node_in_group("wbm_audio_manager")
	if audio:
		audio.attach_engine(self, "tank")
	if not is_player:
		ai_fire_timer = randf_range(0.5, 1.5)
		# Desynchronize bot target scans so a full team does not scan on one frame.
		ai_target_scan_timer = randf_range(0.0, 0.75)

func _build_vehicle() -> void:
	var body_shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(3.5, 1.65, 4.8)
	body_shape.shape = box
	body_shape.position.y = 1.0
	add_child(body_shape)

	hull_material = StandardMaterial3D.new()
	hull_material.albedo_color = Color(0.20, 0.27, 0.18) if team == 0 else Color(0.34, 0.16, 0.13)
	# Matte military coating: painted armor should read as dense, worn steel,
	# not polished chrome. Team colors remain distinct.
	hull_material.metallic = 0.24
	hull_material.roughness = 0.88
	# Fine-scale coating variation: a seamless procedural noise texture breaks up
	# the flat colour without adding large texture files or changing vehicle stats.
	var armor_surface_texture := _make_armor_surface_texture()
	hull_material.albedo_texture = armor_surface_texture
	hull_material.uv1_scale = Vector3(3.2, 3.2, 3.2)
	var armor_shadow := _make_material(Color(0.13, 0.18, 0.13) if team == 0 else Color(0.25, 0.12, 0.10), 0.18, 0.91)
	var armor_edge := _make_material(Color(0.29, 0.34, 0.25) if team == 0 else Color(0.39, 0.22, 0.17), 0.36, 0.72)
	_painted_steel_material = _make_material(Color(0.19, 0.25, 0.17) if team == 0 else Color(0.31, 0.15, 0.12), 0.30, 0.82)
	_painted_steel_material.albedo_texture = armor_surface_texture
	_painted_steel_material.uv1_scale = Vector3(2.4, 2.4, 2.4)

	_add_box(self, Vector3(3.0, 0.9, 4.35), Vector3(0, 1.05, 0), hull_material)
	_add_box(self, Vector3(2.45, 0.48, 3.05), Vector3(0, 1.68, 0.18), hull_material)
	_add_box(self, Vector3(2.8, 0.18, 3.8), Vector3(0, 1.48, 0), hull_material)
	# Layered armor plates and subtle raised edges break up the large flat hull faces.
	for side in [-1.0, 1.0]:
		var upper_plate := _add_box(self, Vector3(0.075, 0.43, 2.45), Vector3(side * 1.515, 1.12, -0.05), _painted_steel_material)
		upper_plate.rotation.z = side * -0.035
		_add_box(self, Vector3(0.028, 0.035, 2.28), Vector3(side * 1.558, 1.34, -0.05), armor_edge)
		for seam_index in range(3):
			var seam_z := -0.82 + float(seam_index) * 0.78
			_add_box(self, Vector3(0.035, 0.29, 0.025), Vector3(side * 1.56, 1.12, seam_z), armor_shadow)

	var dark := _make_material(Color(0.055, 0.065, 0.058), 0.12, 0.96)
	var steel := _make_material(Color(0.16, 0.18, 0.17), 0.68, 0.58)
	var rubber := _make_material(Color(0.025, 0.029, 0.027), 0.0, 0.99)
	# Rubber and exposed steel use different fine-grain patterns so their
	# response to hangar and battlefield lighting is visibly distinct.
	var rubber_texture := _make_surface_texture(0.19, Color(0.88, 0.88, 0.88), Color(1.0, 1.0, 1.0), 256)
	rubber.albedo_texture = rubber_texture
	rubber.uv1_scale = Vector3(3.0, 3.0, 3.0)

	# Individually modeled track shoes: segmented links around both track runs.
	var track_steel := _make_material(Color(0.075, 0.083, 0.078), 0.38, 0.82)
	var track_ridge := _make_material(Color(0.17, 0.18, 0.16), 0.56, 0.64)
	var track_texture := _make_surface_texture(0.14, Color(0.70, 0.70, 0.70), Color(1.0, 1.0, 1.0), 512)
	track_steel.albedo_texture = track_texture
	track_steel.uv1_scale = Vector3(2.2, 2.2, 2.2)
	track_ridge.albedo_texture = track_texture
	track_ridge.uv1_scale = Vector3(2.8, 2.8, 2.8)
	for side in [-1.0, 1.0]:
		for link_index in range(16):
			var link_z := -2.12 + float(link_index) * 0.282
			var shoe := _add_box(self, Vector3(0.105, 0.19, 0.235), Vector3(side * 1.965, 1.16, link_z), track_steel)
			shoe.rotation.x = -0.025
			_add_box(self, Vector3(0.025, 0.035, 0.17), Vector3(side * 2.025, 1.16, link_z), track_ridge)
			var lower_shoe := _add_box(self, Vector3(0.105, 0.19, 0.235), Vector3(side * 1.965, 0.19, link_z), track_steel)
			lower_shoe.rotation.x = 0.025
		for link_index in range(7):
			var link_y := 0.24 + float(link_index) * 0.145
			_add_box(self, Vector3(0.105, 0.19, 0.22), Vector3(side * 1.965, link_y, -2.34), track_steel)
			_add_box(self, Vector3(0.105, 0.19, 0.22), Vector3(side * 1.965, link_y, 2.34), track_steel)
		# Reinforced side-skirt panels and visible mounting bolts.
		for panel_index in range(4):
			var panel_z := -1.55 + float(panel_index) * 1.02
			var skirt := _add_box(self, Vector3(0.10, 0.34, 0.88), Vector3(side * 1.88, 1.19, panel_z), hull_material)
			skirt.rotation.z = side * -0.035
			for bolt_side in [-1.0, 1.0]:
				_add_cylinder(self, 0.045, 0.025, Vector3(side * 1.945, 1.31, panel_z + bolt_side * 0.31), Vector3(0, 0, PI / 2.0), steel, 8)
	# Rear engine grille, exhaust outlets and front tow fittings.
	_add_box(self, Vector3(1.35, 0.12, 0.48), Vector3(0, 1.56, 2.13), dark)
	for grille_index in range(7):
		_add_box(self, Vector3(0.045, 0.025, 0.39), Vector3(-0.55 + float(grille_index) * 0.18, 1.63, 2.13), steel)
	for side in [-1.0, 1.0]:
		_add_cylinder(self, 0.16, 0.22, Vector3(side * 0.88, 1.05, 2.38), Vector3(PI / 2.0, 0, 0), dark, 12)
		_add_cylinder(self, 0.105, 0.24, Vector3(side * 0.88, 1.05, 2.48), Vector3(PI / 2.0, 0, 0), steel, 12)
		_add_cylinder(self, 0.11, 0.18, Vector3(side * 1.25, 0.92, -2.36), Vector3(0, 0, PI / 2.0), steel, 12)
	for side in [-1.0, 1.0]:
		_add_box(self, Vector3(0.62, 0.9, 4.75), Vector3(side * 1.62, 0.72, 0), dark)
		_add_box(self, Vector3(0.7, 0.16, 4.55), Vector3(side * 1.62, 1.18, 0), steel)
		for wheel_index in range(6):
			var wheel_z := -1.78 + float(wheel_index) * 0.71
			var road_wheel := _add_cylinder(self, 0.39, 0.20, Vector3(side * 1.69, 0.66, wheel_z), Vector3(0, 0, PI / 2.0), rubber, 16)
			_road_wheels.append(road_wheel)
			var hub := _add_cylinder(self, 0.17, 0.215, Vector3(side * 1.70, 0.66, wheel_z), Vector3(0, 0, PI / 2.0), steel, 12)
			_road_wheels.append(hub)
			for hub_bolt_index in range(6):
				var hub_angle: float = TAU * float(hub_bolt_index) / 6.0
				var hub_bolt_at := Vector3(side * 1.825, 0.66 + sin(hub_angle) * 0.125, wheel_z + cos(hub_angle) * 0.125)
				_add_cylinder(self, 0.027, 0.025, hub_bolt_at, Vector3(0, 0, PI / 2.0), dark, 6)
		_add_cylinder(self, 0.43, 0.2, Vector3(side * 1.69, 0.66, -2.12), Vector3(0, 0, PI / 2.0), steel, 16)
		_add_cylinder(self, 0.43, 0.2, Vector3(side * 1.69, 0.66, 2.12), Vector3(0, 0, PI / 2.0), steel, 16)

	turret = Node3D.new()
	turret.position = Vector3(0, 2.02, -0.12)
	add_child(turret)
	_add_cylinder(turret, 1.0, 0.42, Vector3.ZERO, Vector3.ZERO, steel, 24)
	_add_box(turret, Vector3(1.95, 0.62, 2.0), Vector3(0, 0.37, 0.12), hull_material)
	_add_box(turret, Vector3(1.7, 0.12, 1.5), Vector3(0, 0.74, 0.12), steel)
	_add_box(turret, Vector3(0.72, 0.42, 0.45), Vector3(0, 0.38, -1.03), steel)
	_add_cylinder(turret, 0.14, 2.75, Vector3(0, 0.43, -2.18), Vector3(PI / 2.0, 0, 0), steel, 16)
	_add_cylinder(turret, 0.19, 0.34, Vector3(0, 0.43, -0.98), Vector3(PI / 2.0, 0, 0), dark, 16)
	# Turret smoke dischargers, sight housings and additional armor fittings.
	var optic_glass := _make_material(Color(0.035, 0.12, 0.16), 0.62, 0.18)
	var smoke_tube := _make_material(Color(0.075, 0.085, 0.08), 0.58, 0.66)
	for side in [-1.0, 1.0]:
		for tube_index in range(3):
			var tube_z := -0.18 + float(tube_index) * 0.25
			var launcher := _add_cylinder(turret, 0.075, 0.48, Vector3(side * 0.88, 0.48, tube_z), Vector3(PI / 2.0, 0, side * -0.18), smoke_tube, 10)
			launcher.rotation.x = PI / 2.0
		_add_box(turret, Vector3(0.28, 0.16, 0.42), Vector3(side * 0.72, 0.77, -0.52), dark)
		_add_box(turret, Vector3(0.22, 0.12, 0.18), Vector3(side * 0.72, 0.86, -0.58), optic_glass)
		# Welded lifting lugs and side stowage brackets.
		_add_box(turret, Vector3(0.12, 0.18, 0.24), Vector3(side * 0.78, 0.73, 0.88), steel)
		_add_box(turret, Vector3(0.42, 0.22, 0.58), Vector3(side * 0.78, 0.05, 0.72), dark)
	# Roof hatch hinges and low-profile periscope blocks.
	for hatch_side in [-1.0, 1.0]:
		_add_box(turret, Vector3(0.32, 0.045, 0.08), Vector3(hatch_side * 0.55, 0.96, 0.58), steel)
		_add_box(turret, Vector3(0.16, 0.11, 0.12), Vector3(hatch_side * 0.28, 0.88, 0.82), optic_glass)
	# Cannon thermal sleeve, reinforced collar bands and multi-port muzzle brake.
	var barrel_band_mat := _make_material(Color(0.22, 0.25, 0.24), 0.78, 0.46)
	for band_index in range(4):
		var band_z: float = -1.42 - float(band_index) * 0.48
		_add_cylinder(turret, 0.165, 0.075, Vector3(0, 0.43, band_z), Vector3(PI / 2.0, 0, 0), barrel_band_mat, 16)
	_add_cylinder(turret, 0.205, 0.38, Vector3(0, 0.43, -3.42), Vector3(PI / 2.0, 0, 0), dark, 16)
	_add_cylinder(turret, 0.155, 0.10, Vector3(0, 0.43, -3.64), Vector3(PI / 2.0, 0, 0), steel, 16)
	for port_side in [-1.0, 1.0]:
		_add_box(turret, Vector3(0.035, 0.11, 0.18), Vector3(port_side * 0.16, 0.43, -3.43), barrel_band_mat)
	# Fine service bolts around the turret ring.
	for bolt_index in range(12):
		var bolt_angle: float = TAU * float(bolt_index) / 12.0
		_add_cylinder(turret, 0.035, 0.045, Vector3(cos(bolt_angle) * 0.91, 0.20, sin(bolt_angle) * 0.91), Vector3(PI / 2.0, 0, 0), steel, 8)
	# Production-detail pass: modular reactive armour tiles, tool clamps and tow fittings.
	var era_mat := _make_material(Color(0.13, 0.18, 0.12) if team == 0 else Color(0.27, 0.12, 0.095), 0.28, 0.84)
	var era_edge := _make_material(Color(0.28, 0.31, 0.25), 0.62, 0.58)
	for side in [-1.0, 1.0]:
		for row in range(2):
			for tile in range(5):
				var tile_z := -1.05 + float(tile) * 0.43
				var tile_y := 1.76 + float(row) * 0.22
				var tile_node := _add_box(self, Vector3(0.12, 0.19, 0.36), Vector3(side * 1.78, tile_y, tile_z), era_mat)
				tile_node.rotation.z = side * -0.08
				_add_box(self, Vector3(0.035, 0.025, 0.30), Vector3(side * 1.85, tile_y + 0.105, tile_z), era_edge)
		# Rear stowage bins with lid seams and locking catches.
		for bin_index in range(2):
			var bin_z := 0.78 + float(bin_index) * 0.72
			_add_box(self, Vector3(0.54, 0.42, 0.58), Vector3(side * 1.18, 1.72, bin_z), dark)
			_add_box(self, Vector3(0.56, 0.045, 0.60), Vector3(side * 1.18, 1.95, bin_z), hull_material)
			for catch in [-1.0, 1.0]:
				_add_box(self, Vector3(0.045, 0.10, 0.055), Vector3(side * 1.18, 1.88, bin_z + catch * 0.20), steel)
	# Welded lifting eyes and tow shackles on the glacis.
	for side in [-1.0, 1.0]:
		_add_cylinder(self, 0.095, 0.12, Vector3(side * 1.12, 1.37, -2.30), Vector3(PI / 2.0, 0, 0), steel, 10)
		_add_box(self, Vector3(0.22, 0.10, 0.18), Vector3(side * 1.12, 1.31, -2.25), steel)
	muzzle = Marker3D.new()
	muzzle.position = Vector3(0, 0.43, -3.58)
	turret.add_child(muzzle)

	# Commander cupola, hatches, periscopes and external stowage.
	_add_cylinder(turret, 0.34, 0.18, Vector3(0.55, 0.78, 0.42), Vector3.ZERO, steel, 16)
	_add_cylinder(turret, 0.23, 0.12, Vector3(-0.58, 0.79, 0.42), Vector3.ZERO, dark, 16)
	_add_box(turret, Vector3(0.48, 0.12, 0.52), Vector3(0.55, 0.89, 0.42), hull_material)
	for side in [-1.0, 1.0]:
		_add_box(turret, Vector3(0.12, 0.25, 0.28), Vector3(side * 0.88, 0.30, 0.4), steel)
		_add_box(self, Vector3(0.18, 0.28, 0.5), Vector3(side * 1.12, 1.55, 1.52), dark)
		_add_box(self, Vector3(0.22, 0.18, 0.34), Vector3(side * 1.48, 1.18, -1.72), steel)
	_add_box(self, Vector3(0.38, 0.28, 0.42), Vector3(-0.82, 1.48, 2.05), dark)
	_add_box(self, Vector3(0.38, 0.28, 0.42), Vector3(0.82, 1.48, 2.05), dark)
	var lamp_mat := _make_material(Color(1.0, 0.78, 0.42), 0.05, 0.25)
	lamp_mat.emission_enabled = true
	lamp_mat.emission = Color(0.35, 0.2, 0.08)
	for side in [-1.0, 1.0]:
		_add_cylinder(self, 0.13, 0.12, Vector3(side * 0.92, 1.2, -2.18), Vector3(PI / 2.0, 0, 0), lamp_mat, 12)
	_add_box(self, Vector3(0.18, 0.18, 1.0), Vector3(0, 1.55, 2.2), steel)
	# Original irregular camouflage panels and team identification.
	var camo := _make_material(Color(0.12, 0.17, 0.12) if team == 0 else Color(0.22, 0.095, 0.075), 0.12, 0.92)
	var camo_light := _make_material(Color(0.34, 0.31, 0.20) if team == 0 else Color(0.48, 0.27, 0.20), 0.08, 0.95)
	for patch_index in range(7):
		var px: float = float([-0.92, 0.62, -0.35, 0.88, -0.7, 0.25, 0.0][patch_index])
		var pz: float = float([-1.25, -0.82, 0.12, 0.75, 1.25, 1.05, -0.25][patch_index])
		var patch_mat: Material = camo if patch_index % 2 == 0 else camo_light
		_add_box(self, Vector3(0.48, 0.025, 0.72), Vector3(px, 1.515, pz), patch_mat)
	_add_box(self, Vector3(0.08, 0.035, 0.72), Vector3(-1.505, 1.55, -0.15), camo_light)
	_add_box(self, Vector3(0.08, 0.035, 0.72), Vector3(1.505, 1.55, -0.15), camo_light)
	# Additional original armor geometry: sloped glacis, side skirts and service fittings.
	var glacis := _add_box(self, Vector3(2.78, 0.22, 1.18), Vector3(0, 1.48, -1.72), hull_material)
	glacis.rotation.x = -0.24
	var applique := _make_material(Color(0.16, 0.21, 0.15) if team == 0 else Color(0.29, 0.14, 0.12), 0.34, 0.82)
	for side in [-1.0, 1.0]:
		_add_box(self, Vector3(0.12, 0.48, 1.35), Vector3(side * 1.78, 1.18, -0.75), applique)
		for bolt_index in range(4):
			_add_cylinder(self, 0.055, 0.035, Vector3(side * 1.79, 1.31, -1.25 + bolt_index * 0.32), Vector3(0, 0, PI / 2.0), steel, 8)
	_add_box(turret, Vector3(0.18, 0.12, 0.58), Vector3(0.82, 0.52, 0.45), dark)
	_add_box(turret, Vector3(0.18, 0.12, 0.58), Vector3(-0.82, 0.52, 0.45), dark)

	# Final exterior fittings: tow cables, spare track links, lifting eyes and grab handles.
	var cable_mat := _make_material(Color(0.095, 0.105, 0.10), 0.82, 0.58)
	var fitting_mat := _make_material(Color(0.29, 0.31, 0.28), 0.78, 0.52)
	for side in [-1.0, 1.0]:
		# Paired tow-cable runs along the upper rear hull shoulders.
		for cable_offset in [-0.18, 0.18]:
			_add_cylinder(self, 0.035, 2.65, Vector3(side * 1.43, 1.53, 0.52 + cable_offset), Vector3(PI / 2.0, 0, 0), cable_mat, 8)
		# Three spare track links secured to each rear quarter.
		for spare_index in range(3):
			var spare_z: float = 1.45 + float(spare_index) * 0.27
			var spare := _add_box(self, Vector3(0.12, 0.16, 0.24), Vector3(side * 1.49, 1.72, spare_z), track_steel)
			spare.rotation.x = 0.08
			_add_cylinder(self, 0.035, 0.035, Vector3(side * 1.56, 1.72, spare_z), Vector3(0, 0, PI / 2.0), fitting_mat, 8)
		# Welded lifting eyes and grab handles on the hull shoulders.
		for handle_index in range(2):
			var handle_z: float = -1.55 + float(handle_index) * 2.8
			_add_box(self, Vector3(0.10, 0.07, 0.32), Vector3(side * 1.32, 1.72, handle_z), fitting_mat)
			_add_box(self, Vector3(0.10, 0.07, 0.32), Vector3(side * 1.32, 1.82, handle_z), fitting_mat)
			_add_box(self, Vector3(0.10, 0.17, 0.07), Vector3(side * 1.32, 1.77, handle_z - 0.13), fitting_mat)
			_add_box(self, Vector3(0.10, 0.17, 0.07), Vector3(side * 1.32, 1.77, handle_z + 0.13), fitting_mat)
	# Rear towing pintle and armored access-panel fasteners.
	_add_cylinder(self, 0.16, 0.32, Vector3(0, 0.88, 2.43), Vector3(PI / 2.0, 0, 0), fitting_mat, 12)
	for access_x in [-0.42, 0.42]:
		for access_z in [-1.82, 1.82]:
			_add_cylinder(self, 0.045, 0.035, Vector3(access_x, 1.59, access_z), Vector3.ZERO, fitting_mat, 8)


	# Final silhouette pass: reinforced fenders, rear mudguards and antenna base.
	var fender_mat := _make_material(Color(0.11, 0.13, 0.12), 0.42, 0.78)
	for side in [-1.0, 1.0]:
		_add_box(self, Vector3(0.34, 0.10, 4.55), Vector3(side * 1.78, 1.48, 0.0), fender_mat)
		_add_box(self, Vector3(0.16, 0.62, 0.18), Vector3(side * 1.91, 0.72, 2.40), dark)
		_add_box(self, Vector3(0.16, 0.62, 0.18), Vector3(side * 1.91, 0.72, -2.40), dark)
		# Side service vents and protective slats.
		_add_box(self, Vector3(0.035, 0.34, 0.72), Vector3(side * 1.94, 1.52, 0.82), dark)
		for vent_index in range(5):
			_add_box(self, Vector3(0.025, 0.025, 0.62), Vector3(side * 1.965, 1.39 + vent_index * 0.055, 0.82), steel)
	# Whip antenna and armored base on the turret roof.
	_add_cylinder(turret, 0.075, 0.16, Vector3(-0.78, 0.88, 0.72), Vector3.ZERO, dark, 10)
	_add_cylinder(turret, 0.018, 1.65, Vector3(-0.78, 1.76, 0.72), Vector3(0.04, 0, 0), steel, 6)

func _make_armor_surface_texture() -> NoiseTexture2D:
	return _make_surface_texture(0.085, Color(0.76, 0.76, 0.76), Color(1.0, 1.0, 1.0), 512)

func _make_surface_texture(frequency: float, low: Color, high: Color, texture_size: int = 256) -> NoiseTexture2D:
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	noise.frequency = frequency
	noise.fractal_octaves = 5
	noise.fractal_gain = 0.38
	var ramp := Gradient.new()
	ramp.set_color(0, low)
	ramp.set_color(1, high)
	var texture := NoiseTexture2D.new()
	texture.noise = noise
	texture.color_ramp = ramp
	texture.width = texture_size
	texture.height = texture_size
	texture.seamless = true
	return texture

func _make_material(color: Color, metal: float, rough: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.metallic = metal
	mat.roughness = rough
	return mat

func _add_box(parent: Node3D, size: Vector3, at: Vector3, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.position = at
	node.material_override = material
	parent.add_child(node)
	return node

func _add_cylinder(parent: Node3D, radius: float, height: float, at: Vector3, angles: Vector3, material: Material, segments: int = 16) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius * 0.92
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = segments
	node.mesh = mesh
	node.position = at
	node.rotation = angles
	node.material_override = material
	parent.add_child(node)
	return node
func _process(delta: float) -> void:
	var travel_speed := Vector2(velocity.x, velocity.z).length()
	# Wheel meshes are decorative: skip stationary tanks and update their
	# rotation at 20 Hz instead of iterating every wheel on every render frame.
	if travel_speed > 0.15:
		_wheel_visual_timer -= delta
		if _wheel_visual_timer <= 0.0:
			var visual_step := 0.05 + maxf(0.0, -_wheel_visual_timer)
			var wheel_rotation := travel_speed * 0.72 * visual_step
			for wheel in _road_wheels:
				if is_instance_valid(wheel):
					wheel.rotate_object_local(Vector3.RIGHT, wheel_rotation)
			_wheel_visual_timer = 0.05
	_suspension_phase += delta * (2.0 + travel_speed * 0.55)

func _physics_process(delta: float) -> void:
	reload_left = maxf(0.0, reload_left - delta)
	gun_disabled_left = maxf(0.0, gun_disabled_left - delta)
	repair_cooldown = maxf(0.0, repair_cooldown - delta)
	_update_repair(delta)
	if is_player:
		_player_drive(delta)
	else:
		_bot_drive(delta)
	move_and_slide()

func _player_drive(delta: float) -> void:
	var throttle := Input.get_action_strength("move_forward") - Input.get_action_strength("move_backward")
	var steering := Input.get_action_strength("turn_left") - Input.get_action_strength("turn_right")
	rotation.y += steering * turn_speed * (0.55 if track_damaged else 1.0) * delta * (0.45 + absf(throttle) * 0.55)
	var forward := -global_transform.basis.z
	var effective_speed := move_speed * (0.55 if engine_damaged else 1.0)
	velocity.x = forward.x * throttle * effective_speed
	velocity.z = forward.z * throttle * effective_speed
	velocity.y -= 24.0 * delta
	if not Input.is_action_pressed("repair") and Input.is_action_just_pressed("fire") and gun_disabled_left <= 0.0:
		fire_shell()

func _bot_drive(delta: float) -> void:
	ai_target_scan_timer -= delta
	if ai_target_scan_timer <= 0.0 or not is_instance_valid(target) or float(target.get("health")) <= 0.0 or int(target.get("team")) == team:
		target = _find_nearest_opponent()
		ai_target_scan_timer = 0.75
	if not is_instance_valid(target):
		velocity = Vector3.ZERO
		return
	var to_target := target.global_position - global_position
	to_target.y = 0.0
	var desired_angle := atan2(-to_target.x, -to_target.z)
	rotation.y = rotate_toward(rotation.y, desired_angle, turn_speed * (0.55 if track_damaged else 1.0) * delta)
	var distance := to_target.length()
	var forward := -global_transform.basis.z
	var target_local := to_local(target.global_position)
	var desired_turret_yaw := atan2(-target_local.x, -target_local.z)
	turret.rotation.y = rotate_toward(turret.rotation.y, desired_turret_yaw, 1.8 * delta)
	var throttle := 1.0 if distance > 17.0 else (-0.25 if distance < 9.0 else 0.0)
	var effective_speed := move_speed * (0.55 if engine_damaged else 1.0)
	velocity.x = forward.x * throttle * effective_speed * 0.72
	velocity.z = forward.z * throttle * effective_speed * 0.72
	velocity.y -= 24.0 * delta
	ai_fire_timer -= delta
	if distance < 42.0 and ai_fire_timer <= 0.0 and gun_disabled_left <= 0.0:
		fire_shell()
		ai_fire_timer = randf_range(1.8, 3.0)

func _find_nearest_opponent() -> Node3D:
	var nearest: Node3D
	var nearest_distance := INF
	var manager := get_tree().get_first_node_in_group("game_manager")
	var candidates: Array = manager.get_combat_vehicle_snapshot() if manager and manager.has_method("get_combat_vehicle_snapshot") else get_tree().get_nodes_in_group("combat_vehicles")
	for candidate in candidates:
		if candidate == self or not candidate is Node3D or not candidate.has_method("apply_damage"):
			continue
		var vehicle := candidate as Node3D
		if int(vehicle.get("team")) == team or float(vehicle.get("health")) <= 0.0:
			continue
		var distance := global_position.distance_squared_to(vehicle.global_position)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest = vehicle
	return nearest

func fire_shell() -> void:
	if reload_left > 0.0 or gun_disabled_left > 0.0 or WbmShell.active_count >= WbmShell.MAX_ACTIVE:
		return
	reload_left = reload_seconds
	var shell := Area3D.new()
	shell.name = "TankShell"
	var collision := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.28
	collision.shape = sphere
	shell.add_child(collision)
	var visual := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.22
	mesh.height = 0.44
	visual.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.53, 0.12)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.24, 0.035)
	visual.material_override = mat
	shell.add_child(visual)
	var direction := -turret.global_transform.basis.z
	shell.set_meta("team", team)
	shell.set_meta("direction", direction)
	shell.set_meta("speed", 55.0)
	shell.set_meta("damage", 28.0)
	shell.set_meta("shooter_id", get_instance_id())
	shell.set_script(load("res://scripts/shell.gd"))
	get_tree().current_scene.add_child(shell)
	shell.global_position = muzzle.global_position
	var audio := get_tree().get_first_node_in_group("wbm_audio_manager")
	if audio:
		audio.play_event("cannon", muzzle.global_position, -1.0)

func _update_repair(delta: float) -> void:
	if not is_player:
		return
	var repairing := Input.is_action_pressed("repair")
	var moving := absf(Input.get_action_strength("move_forward") - Input.get_action_strength("move_backward")) > 0.08 or absf(Input.get_action_strength("turn_left") - Input.get_action_strength("turn_right")) > 0.08
	if not repairing or moving or repair_cooldown > 0.0:
		repair_progress = 0.0
		return
	repair_progress += delta
	if repair_progress >= 4.0:
		health = minf(max_health, health + 20.0 * delta)
		engine_damaged = false
		track_damaged = false
		gun_disabled_left = 0.0
		module_status = "РЕМОНТ" if health < max_health else "НОРМА"
		if health >= max_health:
			repair_cooldown = 1.0
	if is_instance_valid(hull_material) and not engine_damaged and not track_damaged:
		hull_material.albedo_color = Color(0.20, 0.27, 0.18) if team == 0 else Color(0.34, 0.16, 0.13)

func _apply_module_damage(impact_position: Vector3) -> void:
	var local_hit := to_local(impact_position)
	if local_hit.z < -0.75:
		gun_disabled_left = maxf(gun_disabled_left, 8.0)
		module_status = "ОРУДИЕ ПОВРЕЖДЕНО"
	elif local_hit.z > 0.75:
		engine_damaged = true
		module_status = "ДВИГАТЕЛЬ ПОВРЕЖДЁН"
	elif absf(local_hit.x) > 0.9:
		track_damaged = true
		module_status = "ГУСЕНИЦА ПОВРЕЖДЕНА"
	else:
		module_status = "БРОНЯ ПРОБИТА"
	if is_instance_valid(hull_material):
		hull_material.albedo_color = Color(0.38, 0.22, 0.12) if (engine_damaged or track_damaged) else Color(0.48, 0.34, 0.16)

func _add_impact_scorch(world_position: Vector3) -> void:
	_tank_scorch_marks.erase(null)
	while _tank_scorch_marks.size() >= 8:
		var oldest_mark: MeshInstance3D = _tank_scorch_marks.pop_front()
		if is_instance_valid(oldest_mark):
			oldest_mark.queue_free()
	var mark := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.24
	mesh.height = 0.07
	mark.mesh = mesh
	var mat := _make_material(Color(0.045, 0.035, 0.028), 0.0, 1.0)
	mark.material_override = mat
	mark.position = to_local(world_position)
	mark.scale = Vector3(1.0, 0.18, 1.35)
	add_child(mark)
	_tank_scorch_marks.append(mark)

func apply_damage(amount: float, attacker_team: int, impact_position: Vector3 = Vector3.ZERO) -> void:
	if attacker_team == team or health <= 0.0:
		return
	_apply_module_damage(impact_position)
	if impact_position != Vector3.ZERO and health > amount:
		_add_impact_scorch(impact_position)
	health = maxf(0.0, health - amount)
	if health <= 0.0:
		var audio := get_tree().get_first_node_in_group("wbm_audio_manager")
		if audio:
			audio.play_event("explosion", global_position, 1.0)
		destroyed.emit(self)
		queue_free()
