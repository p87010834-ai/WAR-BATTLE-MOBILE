extends Node3D
class_name WbmBattlefieldEnvironment

# Original lightweight battlefield set dressing. Visual-only props keep the
# current prototype mobile-friendly; production collision/navigation is separate.

var _materials: Dictionary = {}

func _ready() -> void:
	_make_materials()
	_add_roads()
	_add_ruins()
	_add_trench_sections()
	_add_barriers_and_sandbags()
	_add_craters_and_debris()
	_add_forest_details()
	_add_ground_detail()
	_add_road_markings()
	_add_rock_fields()
	_add_ground_scars()
	_add_scrub_and_grass()
	_add_outpost()
	_add_imported_environment_assets()

func _make_materials() -> void:
	_materials["road"] = _mat(Color(0.16, 0.17, 0.15), 1.0)
	_materials["concrete"] = _mat(Color(0.34, 0.34, 0.31), 0.94)
	_materials["broken"] = _mat(Color(0.23, 0.23, 0.21), 1.0)
	_materials["brick"] = _mat(Color(0.31, 0.22, 0.17), 0.96)
	_materials["sand"] = _mat(Color(0.43, 0.38, 0.27), 1.0)
	_materials["metal"] = _mat(Color(0.12, 0.15, 0.15), 0.72)
	_materials["wood"] = _mat(Color(0.20, 0.14, 0.09), 1.0)
	_materials["crater"] = _mat(Color(0.075, 0.078, 0.068), 1.0)
	_materials["grass"] = _mat(Color(0.18, 0.22, 0.13), 1.0)

	# Real 2K PBR surfaces from the pinned CC0 environment pack.
	_apply_pbr_maps(_materials["road"], "Asphalt021_2K-JPG", "Asphalt021")
	_apply_pbr_maps(_materials["concrete"], "Concrete012_2K-JPG", "Concrete012")
	_apply_pbr_maps(_materials["sand"], "Ground037_2K-JPG", "Ground037")
	_apply_pbr_maps(_materials["grass"], "Grass004_2K-JPG", "Grass004")

func _mat(color: Color, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material


func _apply_pbr_maps(material: StandardMaterial3D, folder: String, prefix: String) -> void:
	# The Android CI pipeline fetches this CC0 environment pack before import.
	# Keep a safe procedural fallback for editor sessions without the pack.
	var root := "res://assets/world_environment/environment/ground-textures/ambientcg/%s/" % folder
	var color_path := root + prefix + "_2K-JPG_Color.jpg"
	var normal_path := root + prefix + "_2K-JPG_NormalGL.jpg"
	var roughness_path := root + prefix + "_2K-JPG_Roughness.jpg"
	if ResourceLoader.exists(color_path):
		material.albedo_texture = load(color_path) as Texture2D
		material.albedo_color = Color.WHITE
		material.uv1_scale = Vector3(8.0, 8.0, 1.0)
	if ResourceLoader.exists(normal_path):
		material.normal_enabled = true
		material.normal_texture = load(normal_path) as Texture2D
	if ResourceLoader.exists(roughness_path):
		material.roughness_texture = load(roughness_path) as Texture2D
		material.roughness = 1.0

func _box(parent: Node3D, size: Vector3, at: Vector3, material: Material, yaw: float = 0.0) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	instance.rotation.y = yaw
	parent.add_child(instance)
	return instance

func _cylinder(parent: Node3D, radius: float, height: float, at: Vector3, material: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 8
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	parent.add_child(instance)
	return instance

func _add_roads() -> void:
	# A broken, branching supply road across the combat area.
	var segments := [
		[Vector3(-62.0, 0.025, 12.0), 0.0, Vector3(24.0, 0.05, 5.5)],
		[Vector3(-38.0, 0.025, 12.0), 0.0, Vector3(24.0, 0.05, 5.5)],
		[Vector3(-14.0, 0.025, 12.0), 0.0, Vector3(24.0, 0.05, 5.5)],
		[Vector3(10.0, 0.025, 12.0), 0.0, Vector3(24.0, 0.05, 5.5)],
		[Vector3(34.0, 0.025, 12.0), 0.0, Vector3(24.0, 0.05, 5.5)],
		[Vector3(58.0, 0.025, 12.0), 0.0, Vector3(24.0, 0.05, 5.5)],
		[Vector3(0.0, 0.03, -24.0), 1.5708, Vector3(5.0, 0.05, 38.0)]
	]
	for segment in segments:
		_box(self, segment[2], segment[0], _materials["road"], segment[1])
	for road_x: float in [-49.0, -25.0, 23.0, 47.0]:
		_box(self, Vector3(1.2, 0.055, 5.8), Vector3(road_x, 0.06, 12.0), _materials["concrete"], 0.0)

func _add_ruins() -> void:
	var sites := [Vector3(-55.0, 0.0, -43.0), Vector3(55.0, 0.0, -42.0), Vector3(-58.0, 0.0, 48.0), Vector3(58.0, 0.0, 47.0)]
	for index in range(sites.size()):
		var site := Node3D.new()
		site.position = sites[index]
		add_child(site)
		var yaw := float(index) * 0.63
		_box(site, Vector3(10.0, 0.45, 0.8), Vector3(0.0, 1.5, -4.0), _materials["brick"], yaw)
		_box(site, Vector3(0.8, 2.8, 7.0), Vector3(-4.4, 1.4, 0.0), _materials["concrete"], yaw)
		_box(site, Vector3(7.0, 1.0, 0.65), Vector3(1.8, 0.5, 3.5), _materials["brick"], yaw)
		_box(site, Vector3(0.8, 1.4, 4.2), Vector3(4.2, 0.7, -1.4), _materials["broken"], yaw)
		for piece in range(7):
			var rubble := _box(site, Vector3(randf_range(0.35, 1.3), randf_range(0.2, 0.65), randf_range(0.3, 1.1)), Vector3(randf_range(-5.0, 5.0), 0.25, randf_range(-5.0, 5.0)), _materials["broken"], randf_range(0.0, TAU))
			rubble.scale.y = randf_range(0.7, 1.4)

func _add_trench_sections() -> void:
	for side in [-1.0, 1.0]:
		for i in range(8):
			var x: float = side * (18.0 + float(i) * 3.0)
			var z := -11.0 if i % 2 == 0 else -13.0
			_box(self, Vector3(2.8, 0.65, 0.55), Vector3(x, 0.33, z), _materials["sand"], 0.0)
			_box(self, Vector3(0.55, 0.65, 2.2), Vector3(x + 1.35, 0.33, z + 0.9), _materials["sand"], 0.0)
		_box(self, Vector3(28.0, 0.08, 2.0), Vector3(side * 28.0, 0.02, -15.0), _materials["crater"])

func _add_barriers_and_sandbags() -> void:
	for i in range(12):
		var x: float = -48.0 + float(i) * 8.5
		if absf(x) < 15.0:
			continue
		_box(self, Vector3(3.2, 0.85, 0.65), Vector3(x, 0.43, 28.0), _materials["concrete"], 0.0)
		_box(self, Vector3(2.2, 0.42, 0.55), Vector3(x + 0.4, 0.95, 27.8), _materials["sand"], 0.0)
	for side in [-1.0, 1.0]:
		for row in range(3):
			for col in range(5):
				var bag := _box(self, Vector3(1.0, 0.42, 0.55), Vector3(side * (35.0 + float(col) * 1.0), 0.22 + float(row) * 0.4, -3.0 + float(row % 2) * 0.35), _materials["sand"], 0.0)
				bag.rotation.z = randf_range(-0.05, 0.05)

func _add_craters_and_debris() -> void:
	for i in range(24):
		var crater := MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		mesh.top_radius = randf_range(0.7, 1.8)
		mesh.bottom_radius = mesh.top_radius * 1.2
		mesh.height = 0.06
		mesh.radial_segments = 12
		crater.mesh = mesh
		crater.material_override = _materials["crater"]
		crater.position = Vector3(randf_range(-72.0, 72.0), 0.04, randf_range(-62.0, 62.0))
		if Vector2(crater.position.x, crater.position.z - 18.0).length() > 16.0:
			add_child(crater)
	for i in range(32):
		var debris := _box(self, Vector3(randf_range(0.25, 1.0), randf_range(0.12, 0.35), randf_range(0.2, 0.8)), Vector3(randf_range(-70.0, 70.0), 0.12, randf_range(-65.0, 65.0)), _materials["broken"], randf_range(0.0, TAU))
		debris.scale.y = randf_range(0.6, 1.2)

func _add_forest_details() -> void:
	# Batch the perimeter forest into two MultiMeshes. The previous version
	# created 216 separate MeshInstance3D nodes (and draw submissions) here.
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.16
	trunk_mesh.bottom_radius = 0.16
	trunk_mesh.height = 1.0
	trunk_mesh.radial_segments = 7
	var trunk_material := StandardMaterial3D.new()
	trunk_material.albedo_color = Color(0.20, 0.14, 0.09)
	trunk_material.roughness = 1.0
	var trunks := MultiMesh.new()
	trunks.transform_format = MultiMesh.TRANSFORM_3D
	trunks.mesh = trunk_mesh
	trunks.instance_count = 54
	var crown_mesh := CylinderMesh.new()
	crown_mesh.top_radius = 0.04
	crown_mesh.bottom_radius = 1.65
	crown_mesh.height = 2.2
	crown_mesh.radial_segments = 8
	var crown_material := StandardMaterial3D.new()
	crown_material.albedo_color = Color(0.18, 0.22, 0.13)
	crown_material.roughness = 1.0
	var crowns := MultiMesh.new()
	crowns.transform_format = MultiMesh.TRANSFORM_3D
	crowns.use_colors = true
	crowns.mesh = crown_mesh
	crowns.instance_count = 162
	var crown_index := 0
	var trunk_index := 0
	for i in range(54):
		var x: float = randf_range(-86.0, 86.0)
		var z: float = randf_range(-78.0, 68.0)
		if Vector2(x, z - 18.0).length() < 38.0:
			continue
		var trunk_height := randf_range(2.4, 4.2)
		var trunk_basis := Basis.IDENTITY.scaled(Vector3(1.0, trunk_height, 1.0))
		trunks.set_instance_transform(trunk_index, Transform3D(trunk_basis, Vector3(x, trunk_height * 0.5, z)))
		trunk_index += 1
		for tier in range(3):
			var crown_height := randf_range(1.7, 2.5)
			var crown_radius := randf_range(1.0, 1.65) * (1.0 - float(tier) * 0.16)
			var crown_basis := Basis.IDENTITY.scaled(Vector3(crown_radius / 1.65, crown_height / 2.2, crown_radius / 1.65))
			var crown_at := Vector3(x, trunk_height * 0.55 + float(tier) * 1.1, z)
			crowns.set_instance_transform(crown_index, Transform3D(crown_basis, crown_at))
			var shade := randf_range(0.82, 1.12)
			crowns.set_instance_color(crown_index, Color(shade, shade, shade * 0.9, 1.0))
			crown_index += 1
	crowns.instance_count = crown_index
	trunks.instance_count = trunk_index
	var trunk_instance := MultiMeshInstance3D.new()
	trunk_instance.multimesh = trunks
	trunk_instance.material_override = trunk_material
	add_child(trunk_instance)
	var crown_instance := MultiMeshInstance3D.new()
	crown_instance.multimesh = crowns
	crown_instance.material_override = crown_material
	add_child(crown_instance)
func _add_outpost() -> void:
	var tower := Node3D.new()
	tower.position = Vector3(0.0, 0.0, -51.0)
	add_child(tower)
	for corner in [Vector2(-1.4, -1.4), Vector2(1.4, -1.4), Vector2(-1.4, 1.4), Vector2(1.4, 1.4)]:
		_cylinder(tower, 0.12, 5.0, Vector3(corner.x, 2.5, corner.y), _materials["metal"])
	_box(tower, Vector3(3.4, 0.18, 3.4), Vector3(0.0, 4.7, 0.0), _materials["wood"])
	_box(tower, Vector3(4.0, 0.18, 4.0), Vector3(0.0, 5.2, 0.0), _materials["metal"])
	_box(tower, Vector3(3.8, 0.15, 3.8), Vector3(0.0, 6.8, 0.0), _materials["wood"])
	_cylinder(tower, 0.045, 2.0, Vector3(0.0, 7.8, 0.0), _materials["metal"])


func _add_ground_detail() -> void:
	# Low-cost instanced grass tufts: many silhouettes, one draw-friendly mesh.
	var blade_mesh := BoxMesh.new()
	blade_mesh.size = Vector3(0.075, 0.52, 0.055)
	var blade_mat := StandardMaterial3D.new()
	blade_mat.albedo_color = Color(0.19, 0.24, 0.13)
	blade_mat.roughness = 1.0
	blade_mat.vertex_color_use_as_albedo = true
	blade_mesh.material = blade_mat
	var grass_multi := MultiMesh.new()
	grass_multi.transform_format = MultiMesh.TRANSFORM_3D
	grass_multi.use_colors = true
	grass_multi.mesh = blade_mesh
	grass_multi.instance_count = 210
	for i in range(grass_multi.instance_count):
		var x := randf_range(-84.0, 84.0)
		var z := randf_range(-78.0, 68.0)
		if Vector2(x, z - 18.0).length() < 27.0:
			x += 34.0 if x >= 0.0 else -34.0
		var yaw := randf_range(0.0, TAU)
		var height := randf_range(0.55, 1.25)
		var basis := Basis(Vector3.UP, yaw).scaled(Vector3(1.0, height, 1.0))
		grass_multi.set_instance_transform(i, Transform3D(basis, Vector3(x, height * 0.25, z)))
		var shade := randf_range(0.72, 1.18)
		grass_multi.set_instance_color(i, Color(shade, shade, shade * randf_range(0.78, 0.96), 1.0))
	var grass_instance := MultiMeshInstance3D.new()
	grass_instance.multimesh = grass_multi
	add_child(grass_instance)

	# Scattered low earth berms break up the flat horizon without blocking play.
	for i in range(13):
		var berm := MeshInstance3D.new()
		var berm_mesh := SphereMesh.new()
		berm_mesh.radius = randf_range(3.0, 6.0)
		berm_mesh.height = randf_range(1.1, 2.0)
		berm_mesh.radial_segments = 16
		berm_mesh.rings = 8
		berm.mesh = berm_mesh
		berm.material_override = _materials["sand"]
		berm.position = Vector3(randf_range(-82.0, 82.0), -0.38, randf_range(-72.0, 66.0))
		berm.scale = Vector3(randf_range(1.2, 2.1), 0.75, randf_range(1.0, 1.8))
		if Vector2(berm.position.x, berm.position.z - 18.0).length() > 31.0:
			add_child(berm)

	# Broken timber and twisted metal around ruined positions.
	for i in range(18):
		var log := MeshInstance3D.new()
		var log_mesh := CylinderMesh.new()
		log_mesh.top_radius = randf_range(0.07, 0.13)
		log_mesh.bottom_radius = log_mesh.top_radius * 1.25
		log_mesh.height = randf_range(1.4, 3.8)
		log_mesh.radial_segments = 7
		log.mesh = log_mesh
		log.material_override = _materials["wood"] if i % 2 == 0 else _materials["metal"]
		log.position = Vector3(randf_range(-70.0, 70.0), 0.16, randf_range(-62.0, 60.0))
		log.rotation = Vector3(randf_range(-0.08, 0.08), randf_range(0.0, TAU), PI * 0.5 + randf_range(-0.08, 0.08))
		add_child(log)


func _add_road_markings() -> void:
	var faded_paint := _mat(Color(0.48, 0.46, 0.37), 0.96)
	var shoulder := _mat(Color(0.27, 0.27, 0.23), 1.0)
	# Faded broken centre markings and worn road shoulders.
	for i in range(18):
		var x := -68.0 + float(i) * 7.8
		_box(self, Vector3(2.2, 0.018, 0.12), Vector3(x, 0.061, 12.0), faded_paint)
	for side in [-1.0, 1.0]:
		_box(self, Vector3(140.0, 0.025, 0.16), Vector3(0.0, 0.058, 12.0 + side * 2.48), shoulder)
	# Short worn lane guides on the north-south road.
	for i in range(7):
		var z := -39.0 + float(i) * 5.0
		_box(self, Vector3(0.12, 0.018, 2.0), Vector3(0.0, 0.064, z), faded_paint)


func _add_rock_fields() -> void:
	var rock_mesh := SphereMesh.new()
	rock_mesh.radius = 0.55
	rock_mesh.height = 0.8
	rock_mesh.radial_segments = 7
	rock_mesh.rings = 4
	var rock_material := StandardMaterial3D.new()
	rock_material.albedo_color = Color(0.24, 0.25, 0.22)
	rock_material.roughness = 1.0
	rock_material.vertex_color_use_as_albedo = true
	rock_mesh.material = rock_material
	var rocks := MultiMesh.new()
	rocks.transform_format = MultiMesh.TRANSFORM_3D
	rocks.use_colors = true
	rocks.mesh = rock_mesh
	rocks.instance_count = 64
	for i in range(rocks.instance_count):
		var x := randf_range(-86.0, 86.0)
		var z := randf_range(-78.0, 68.0)
		if Vector2(x, z - 18.0).length() < 30.0:
			x += 38.0 if x >= 0.0 else -38.0
		var sx := randf_range(0.35, 1.5)
		var sy := randf_range(0.28, 0.85)
		var sz := randf_range(0.4, 1.25)
		var basis := Basis(Vector3.UP, randf_range(0.0, TAU)).scaled(Vector3(sx, sy, sz))
		rocks.set_instance_transform(i, Transform3D(basis, Vector3(x, sy * 0.34, z)))
		var tint := randf_range(0.78, 1.18)
		rocks.set_instance_color(i, Color(tint, tint * randf_range(0.94, 1.02), tint * 0.88, 1.0))
	var rock_instance := MultiMeshInstance3D.new()
	rock_instance.multimesh = rocks
	add_child(rock_instance)


func _add_ground_scars() -> void:
	# Three batched MultiMeshes replace up to 140 separate scar/tuft nodes.
	var soil_dark := _mat(Color(0.105, 0.095, 0.075), 1.0)
	var soil_edge := _mat(Color(0.29, 0.25, 0.18), 1.0)
	var dry_tuft := _mat(Color(0.31, 0.29, 0.17), 1.0)
	var scar_mesh := CylinderMesh.new()
	scar_mesh.top_radius = 1.0
	scar_mesh.bottom_radius = 1.2
	scar_mesh.height = 0.035
	scar_mesh.radial_segments = 12
	var scars := MultiMesh.new()
	scars.transform_format = MultiMesh.TRANSFORM_3D
	scars.mesh = scar_mesh
	var lip_mesh := TorusMesh.new()
	lip_mesh.inner_radius = 0.78
	lip_mesh.outer_radius = 1.0
	lip_mesh.rings = 6
	lip_mesh.ring_segments = 12
	var lips := MultiMesh.new()
	lips.transform_format = MultiMesh.TRANSFORM_3D
	lips.mesh = lip_mesh
	var tuft_mesh := BoxMesh.new()
	tuft_mesh.size = Vector3(0.08, 0.2, 0.42)
	var tufts := MultiMesh.new()
	tufts.transform_format = MultiMesh.TRANSFORM_3D
	tufts.mesh = tuft_mesh
	scars.instance_count = 28
	lips.instance_count = 28
	tufts.instance_count = 84
	var scar_count := 0
	var tuft_count := 0
	for i in range(28):
		var x := randf_range(-78.0, 78.0)
		var z := randf_range(-70.0, 62.0)
		if Vector2(x, z - 18.0).length() < 23.0:
			continue
		var radius := randf_range(0.8, 2.2)
		var scar_basis := Basis.IDENTITY.scaled(Vector3(radius, 1.0, radius))
		scars.set_instance_transform(scar_count, Transform3D(scar_basis, Vector3(x, 0.045, z)))
		var lip_basis := Basis(Vector3.RIGHT, PI * 0.5).scaled(Vector3(radius, radius, radius))
		lips.set_instance_transform(scar_count, Transform3D(lip_basis, Vector3(x, 0.07, z)))
		scar_count += 1
		for tuft_index in range(3):
			var tuft_basis := Basis(Vector3.UP, randf_range(-0.7, 0.7))
			tuft_basis = tuft_basis.rotated(Vector3.FORWARD, randf_range(-0.12, 0.12))
			tuft_basis = tuft_basis.scaled(Vector3(1.0, randf_range(0.6, 1.4), 1.0))
			var tuft_at := Vector3(x + randf_range(-radius, radius), 0.12, z + randf_range(-radius, radius))
			tufts.set_instance_transform(tuft_count, Transform3D(tuft_basis, tuft_at))
			tuft_count += 1
	 scars.instance_count = scar_count
	lips.instance_count = scar_count
	tufts.instance_count = tuft_count
	var scar_instance := MultiMeshInstance3D.new()
	scar_instance.multimesh = scars
	scar_instance.material_override = soil_dark
	add_child(scar_instance)
	var lip_instance := MultiMeshInstance3D.new()
	lip_instance.multimesh = lips
	lip_instance.material_override = soil_edge
	add_child(lip_instance)
	var tuft_instance := MultiMeshInstance3D.new()
	tuft_instance.multimesh = tufts
	tuft_instance.material_override = dry_tuft
	add_child(tuft_instance)
func _add_scrub_and_grass() -> void:
	# Instanced scrub clumps add silhouette variation without spawning hundreds of nodes.
	var shrub_mesh := SphereMesh.new()
	shrub_mesh.radius = 0.62
	shrub_mesh.height = 0.78
	shrub_mesh.radial_segments = 8
	shrub_mesh.rings = 5
	var shrub_mat := StandardMaterial3D.new()
	shrub_mat.albedo_color = Color(0.13, 0.19, 0.11)
	shrub_mat.roughness = 1.0
	shrub_mesh.material = shrub_mat
	var shrubs := MultiMesh.new()
	shrubs.transform_format = MultiMesh.TRANSFORM_3D
	shrubs.use_colors = true
	shrubs.mesh = shrub_mesh
	shrubs.instance_count = 96
	for i in range(shrubs.instance_count):
		var x := randf_range(-86.0, 86.0)
		var z := randf_range(-78.0, 68.0)
		if Vector2(x, z - 18.0).length() < 34.0:
			x += 40.0 if x >= 0.0 else -40.0
		var scale_x := randf_range(0.55, 1.5)
		var scale_y := randf_range(0.35, 0.8)
		var scale_z := randf_range(0.6, 1.35)
		var basis := Basis(Vector3.UP, randf_range(0.0, TAU)).scaled(Vector3(scale_x, scale_y, scale_z))
		shrubs.set_instance_transform(i, Transform3D(basis, Vector3(x, scale_y * 0.34, z)))
		var shade := randf_range(0.75, 1.18)
		shrubs.set_instance_color(i, Color(shade, shade * 1.02, shade * 0.82, 1.0))
	var shrub_instance := MultiMeshInstance3D.new()
	shrub_instance.multimesh = shrubs
	add_child(shrub_instance)

	# Small gravel and dry-earth flecks are instanced in a separate pass.
	var gravel_mesh := SphereMesh.new()
	gravel_mesh.radius = 0.12
	gravel_mesh.height = 0.07
	gravel_mesh.radial_segments = 6
	gravel_mesh.rings = 3
	var gravel_mat := StandardMaterial3D.new()
	gravel_mat.albedo_color = Color(0.31, 0.29, 0.23)
	gravel_mat.roughness = 1.0
	gravel_mesh.material = gravel_mat
	var gravel := MultiMesh.new()
	gravel.transform_format = MultiMesh.TRANSFORM_3D
	gravel.mesh = gravel_mesh
	gravel.instance_count = 180
	for i in range(gravel.instance_count):
		var x := randf_range(-86.0, 86.0)
		var z := randf_range(-78.0, 68.0)
		var size := randf_range(0.45, 1.8)
		var basis := Basis(Vector3.UP, randf_range(0.0, TAU)).scaled(Vector3(size, size * 0.3, size))
		gravel.set_instance_transform(i, Transform3D(basis, Vector3(x, 0.045, z)))
	var gravel_instance := MultiMeshInstance3D.new()
	gravel_instance.multimesh = gravel
	add_child(gravel_instance)


func _add_imported_environment_assets() -> void:
	# Imported, licensed GLB props are placed around the outer combat perimeter.
	# They remain visual-only in this pass; collision/navigation is handled separately.
	var building_path := "res://assets/world_environment/buildings/kenney-city-kit-suburban/Models/GLB format/building-type-a.glb"
	var building_scene: PackedScene = null
	if ResourceLoader.exists(building_path):
		building_scene = load(building_path) as PackedScene
	if building_scene != null:
		var building_spots := [
			Vector3(-72.0, 0.0, -48.0),
			Vector3(72.0, 0.0, -48.0),
			Vector3(-74.0, 0.0, 52.0),
			Vector3(74.0, 0.0, 52.0)
		]
		for i in range(building_spots.size()):
			var building := building_scene.instantiate() as Node3D
			if building == null:
				continue
			building.position = building_spots[i]
			building.rotation.y = float(i) * 1.17
			building.scale = Vector3.ONE * 1.8
			_configure_imported_visuals(building, 135.0, false)
			add_child(building)

	var tree_path := "res://assets/world_environment/buildings/kenney-city-kit-suburban/Models/GLB format/tree-large.glb"
	var tree_scene: PackedScene = null
	if ResourceLoader.exists(tree_path):
		tree_scene = load(tree_path) as PackedScene
	if tree_scene != null:
		var tree_spots := [
			Vector3(-66.0, 0.0, -28.0), Vector3(-78.0, 0.0, -12.0),
			Vector3(66.0, 0.0, -28.0), Vector3(78.0, 0.0, -12.0),
			Vector3(-68.0, 0.0, 35.0), Vector3(68.0, 0.0, 35.0)
		]
		for i in range(tree_spots.size()):
			var tree := tree_scene.instantiate() as Node3D
			if tree == null:
				continue
			tree.position = tree_spots[i]
			tree.rotation.y = float(i) * 0.83
			tree.scale = Vector3.ONE * randf_range(0.85, 1.2)
			_configure_imported_visuals(tree, 105.0, false)
			add_child(tree)

func _configure_imported_visuals(root: Node3D, visibility_end: float, cast_shadows: bool) -> void:
	# Keep distant perimeter scenery inexpensive on mobile GPUs. Buildings keep
	# their shadows; foliage uses baked-looking ambient shading without extra maps.
	for visual in root.find_children("*", "GeometryInstance3D", true, false):
		var geometry := visual as GeometryInstance3D
		if geometry == null:
			continue
		geometry.visibility_range_end = visibility_end
		geometry.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		geometry.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
