extends SceneTree

const MAIN_SCENE = preload("res://scenes/main.tscn")

func _verify_camo_texture(texture: Texture2D, label: String) -> bool:
	var image_texture := texture as ImageTexture
	if image_texture == null:
		push_error("SMOKE TEST: " + label + " camouflage is not an ImageTexture")
		return false
	var image := image_texture.get_image()
	if image == null or image.get_width() != 512 or image.get_height() != 512:
		push_error("SMOKE TEST: " + label + " camouflage texture must be 512x512")
		return false
	return true

func _initialize() -> void:
	call_deferred("_run_test")

func _run_test() -> void:
	var game := MAIN_SCENE.instantiate() as Node3D
	if game == null:
		push_error("SMOKE TEST: main scene could not be instantiated")
		quit(1)
		return
	root.add_child(game)
	current_scene = game
	await process_frame
	await process_frame
	var first_launch_ui := root.get_tree().get_first_node_in_group("game_ui_manager")
	if first_launch_ui == null or is_instance_valid(game.get("player")):
		push_error("SMOKE TEST: first launch must show the menu before spawning a battle")
		quit(1)
		return
	var first_overlay := first_launch_ui.get("overlay") as Control
	if first_overlay == null or not first_overlay.visible or not paused:
		push_error("SMOKE TEST: first launch menu must be visible and gameplay paused")
		quit(1)
		return
	# Closing the initial menu must not spawn a bot match.
	first_launch_ui.call("_hide_menu")
	await process_frame
	if is_instance_valid(game.get("player")) or not first_overlay.visible or not paused:
		push_error("SMOKE TEST: closing the first-launch menu must not start a battle")
		quit(1)
		return
	game.call("start_match")
	await process_frame
	await process_frame
	await create_timer(1.0).timeout

	# The Android build must import the pinned environment GLBs used by the battlefield.
	var building_asset_path := "res://assets/world_environment/buildings/kenney-city-kit-suburban/Models/GLB format/building-type-a.glb"
	var tree_asset_path := "res://assets/world_environment/buildings/kenney-city-kit-suburban/Models/GLB format/tree-large.glb"
	if not ResourceLoader.exists(building_asset_path) or not ResourceLoader.exists(tree_asset_path):
		push_error("SMOKE TEST: imported battlefield building/tree GLB assets are missing")
		quit(1)
		return
	var imported_building := load(building_asset_path) as PackedScene
	var imported_tree := load(tree_asset_path) as PackedScene
	if imported_building == null or imported_tree == null:
		push_error("SMOKE TEST: battlefield GLB assets did not import as PackedScenes")
		quit(1)
		return

	var player := game.get("player") as Node3D
	var points: Array = game.get("capture_points")
	var enemies: Array = game.get("enemies")
	var allies: Array = game.get("allies")
	var active_vehicle := game.get("active_vehicle") as Node3D
	var ui := root.get_tree().get_first_node_in_group("game_ui_manager")
	var manager := root.get_tree().get_first_node_in_group("game_manager")
	var controls := root.get_tree().get_first_node_in_group("game_touch_controls")

	var telemetry := game.get("telemetry_label") as Label
	if telemetry == null or not telemetry.text.contains("FPS") or not telemetry.text.contains("PING"):
		push_error("SMOKE TEST: FPS and ping telemetry must be visible in the battle HUD")
		quit(1)
		return
	if not is_instance_valid(player):
		push_error("SMOKE TEST: player tank was not spawned")
		quit(1)
		return
	if points.size() != 3:
		push_error("SMOKE TEST: expected three capture points, got %d" % points.size())
		quit(1)
		return
	if enemies.is_empty() or allies.is_empty():
		push_error("SMOKE TEST: both bot teams must spawn")
		quit(1)
		return
	if not is_instance_valid(active_vehicle) or active_vehicle != player:
		push_error("SMOKE TEST: player must start in the tank")
		quit(1)
		return
	if ui == null or manager == null or controls == null:
		push_error("SMOKE TEST: gameplay UI or game manager is missing")
		quit(1)
		return

	# Validate every screen on the compact/mobile layout, not only the main menu.
	var expected_pages := [
		"Главное меню", "Выбор боя", "Ангар", "Профиль", "Миссии", "Достижения",
		"Друзья", "Отряды", "Кланы", "Магазин", "Боевой пропуск", "Рейтинг",
		"События", "Обучение", "Повторы", "Настройки", "Управление", "Графика",
		"Звук", "Интерфейс", "Аккаунт", "Безопасность", "Жалобы", "Уведомления"
	]
	var navigation_buttons := ui.get_tree().get_nodes_in_group("wbm_navigation_buttons")
	if navigation_buttons.size() != expected_pages.size():
		push_error("SMOKE TEST: expected 24 navigation buttons, got %d" % navigation_buttons.size())
		quit(1)
		return
	for page_name in expected_pages:
		var matching_nav_button: Button = null
		for candidate in navigation_buttons:
			if str((candidate as Button).get_meta("wbm_page", "")) == page_name:
				matching_nav_button = candidate as Button
				break
		if matching_nav_button == null or matching_nav_button.tooltip_text != page_name or matching_nav_button.text.is_empty():
			push_error("SMOKE TEST: navigation label/tooltip is missing for " + page_name)
			quit(1)
			return
		ui.call("_open_page", page_name)
		await process_frame
		var page_content := ui.get("content_box") as VBoxContainer
		var title_label := ui.get("page_title") as Label
		if str(ui.get("current_page")) != page_name or title_label == null or not title_label.text.contains(page_name.to_upper()):
			push_error("SMOKE TEST: navigation failed for screen " + page_name)
			quit(1)
			return
		if page_content == null or page_content.get_child_count() == 0:
			push_error("SMOKE TEST: screen has no content: " + page_name)
			quit(1)
			return
	ui.call("_open_page", "Главное меню")
	await process_frame

	# Verify tank and ship touch controls map to their own actions and repair labels.
	controls.set("current_mode", "tank")
	controls.call("_on_joystick_changed", Vector2(-1.0, 0.0))
	if not Input.is_action_pressed("turn_left"):
		push_error("SMOKE TEST: tank joystick did not trigger tank steering")
		quit(1)
		return
	controls.call("_on_joystick_changed", Vector2.ZERO)
	manager.set("current_vehicle_mode", "ship")
	controls.call("_process", 0.016)
	controls.call("_on_joystick_changed", Vector2(1.0, -1.0))
	if not Input.is_action_pressed("ship_turn_right") or not Input.is_action_pressed("ship_forward"):
		push_error("SMOKE TEST: ship joystick did not trigger naval steering/throttle")
		quit(1)
		return
	if controls.get("repair_button") == null or not (controls.get("repair_button") as Button).visible:
		push_error("SMOKE TEST: naval emergency repair control is not visible")
		quit(1)
		return
	if controls.get("fire_button") == null:
		push_error("SMOKE TEST: mobile fire control is missing")
		quit(1)
		return
	controls.call("_on_joystick_changed", Vector2.ZERO)
	manager.set("current_vehicle_mode", "tank")
	controls.call("_process", 0.016)

	if game.get("current_vehicle_mode") != "tank":
		push_error("SMOKE TEST: initial vehicle mode is not tank")
		quit(1)
		return
	# Vehicle class cannot be changed after deployment.
	game.call("switch_player_vehicle")
	if game.get("active_vehicle") != player or bool(game.call("select_vehicle_from_hangar", "aircraft")):
		push_error("SMOKE TEST: player vehicle class changed during the match")
		quit(1)
		return

	# Verify the hangar paint selection is saved per vehicle class and can be reloaded.
	var ui_data := ui.get("local_data") as ConfigFile
	var ui_data_path := str(ui.get("local_data_path"))
	if ui_data == null or ui_data_path.is_empty():
		push_error("SMOKE TEST: hangar local settings are unavailable")
		quit(1)
		return
	var previous_tank_paint := str(ui_data.get_value("hangar_paint", "tank", "olive"))
	ui_data.set_value("hangar_paint", "tank", "winter")
	ui.call("_save_local_data")
	var reloaded_ui_data := ConfigFile.new()
	if reloaded_ui_data.load(ui_data_path) != OK or str(reloaded_ui_data.get_value("hangar_paint", "tank", "")) != "winter":
		push_error("SMOKE TEST: hangar paint selection was not persisted")
		quit(1)
		return
	ui_data.set_value("hangar_paint", "tank", previous_tank_paint)
	ui.call("_save_local_data")

	# Verify the mobile battlefield lighting rig is instantiated and configured.
	var world_environments := game.find_children("*", "WorldEnvironment", true, false)
	var directional_lights := game.find_children("*", "DirectionalLight3D", true, false)
	var world_environment := world_environments[0] as WorldEnvironment if not world_environments.is_empty() else null
	var sun: DirectionalLight3D = null
	var sky_fill: DirectionalLight3D = null
	for light_node in directional_lights:
		var light := light_node as DirectionalLight3D
		if light.name == "Sun":
			sun = light
		elif light.name == "SkyFill":
			sky_fill = light
	if world_environment == null or world_environment.environment == null:
		push_error("SMOKE TEST: battlefield WorldEnvironment is missing")
		quit(1)
		return
	if world_environment.environment.ambient_light_source != Environment.AMBIENT_SOURCE_SKY:
		push_error("SMOKE TEST: sky-based ambient lighting is not enabled")
		quit(1)
		return
	if sun == null or not sun.shadow_enabled:
		push_error("SMOKE TEST: directional sun or its shadows are missing")
		quit(1)
		return
	if sky_fill == null or sky_fill.shadow_enabled or sky_fill.light_energy <= 0.0:
		push_error("SMOKE TEST: soft non-shadowing sky fill light is missing")
		quit(1)
		return

	# Verify the current tank visual-material pass is actually instantiated.
	var tank_material := player.get("hull_material") as StandardMaterial3D
	var tank_texture := tank_material.albedo_texture if tank_material != null else null
	player.apply_hangar_paint(Color(0.53, 0.43, 0.28))
	if tank_material == null or tank_material.albedo_color != Color(0.53, 0.43, 0.28):
		push_error("SMOKE TEST: tank desert paint was not applied to the primary armor")
		quit(1)
		return
	if tank_material.albedo_texture != tank_texture or tank_texture == null:
		push_error("SMOKE TEST: tank paint removed the procedural armor texture")
		quit(1)
		return
	player.apply_hangar_camo("woodland")
	if tank_material.albedo_texture == tank_texture or tank_material.albedo_texture == null:
		push_error("SMOKE TEST: tank woodland camouflage texture was not generated")
		quit(1)
		return
	if not _verify_camo_texture(tank_material.albedo_texture, "tank"):
		quit(1)
		return
	if tank_material.albedo_color != Color.WHITE:
		push_error("SMOKE TEST: tank camouflage texture tint was not reset")
		quit(1)
		return
	var tank_plate_material := player.get("_painted_steel_material") as StandardMaterial3D
	if tank_plate_material == null or tank_plate_material.albedo_texture != tank_material.albedo_texture:
		push_error("SMOKE TEST: tank camouflage did not reach layered armor plates")
		quit(1)
		return
	var road_wheels: Array = player.get("_road_wheels")
	if tank_material == null or tank_material.albedo_texture == null:
		push_error("SMOKE TEST: tank armor coating texture was not created")
		quit(1)
		return
	if road_wheels.size() < 24:
		push_error("SMOKE TEST: tank road-wheel assembly is incomplete")
		quit(1)
		return

	# The flight stick must provide both coordinated yaw and a bounded bank command.
	controls.set("current_mode", "aircraft")
	controls.call("_on_joystick_changed", Vector2(1.0, 0.0))
	if not Input.is_action_pressed("air_roll_right") or Input.is_action_pressed("air_yaw_right"):
		push_error("SMOKE TEST: aircraft joystick must bank without duplicating rudder yaw")
		quit(1)
		return
	controls.call("_on_joystick_changed", Vector2.ZERO)
	controls.set("current_mode", "tank")
	# Instantiate the aircraft and verify its painted finish survives hangar recoloring.
	# Module damage must affect the corresponding vehicle subsystem, not only hull HP.
	var damage_test_tank := WbmTank.new()
	damage_test_tank.team = 0
	game.add_child(damage_test_tank)
	await process_frame
	var tank_health_before := damage_test_tank.health
	damage_test_tank.apply_damage(12.0, 1, damage_test_tank.to_global(Vector3(0.0, 0.0, 2.0)))
	if damage_test_tank.health >= tank_health_before or not bool(damage_test_tank.get("engine_damaged")):
		push_error("SMOKE TEST: rear tank impact did not damage the engine module")
		quit(1)
		return

	var aircraft := WbmAircraft.new()
	aircraft.team = 0
	aircraft.position = Vector3(0, 40, 0)
	game.add_child(aircraft)
	await process_frame
	var aircraft_health_before := aircraft.health
	aircraft.apply_damage(10.0, 1, aircraft.to_global(Vector3(2.0, 0.0, 0.0)))
	if aircraft.health >= aircraft_health_before or aircraft.engine_health >= 100.0:
		push_error("SMOKE TEST: aircraft side impact did not damage the engine module")
		quit(1)
		return
	var aircraft_material := aircraft.get("_visual_material") as StandardMaterial3D
	if aircraft_material == null or aircraft_material.albedo_texture == null:
		push_error("SMOKE TEST: aircraft painted surface texture was not created")
		quit(1)
		return
	if not aircraft_material.normal_enabled or aircraft_material.normal_texture == null:
		push_error("SMOKE TEST: aircraft micro-surface normal map was not created")
		quit(1)
		return
	if aircraft_material.roughness_texture == null:
		push_error("SMOKE TEST: aircraft roughness variation texture was not created")
		quit(1)
		return
	var canopy := aircraft.get_node_or_null("CockpitCanopy") as MeshInstance3D
	var canopy_material := canopy.material_override as StandardMaterial3D if canopy != null else null
	if canopy_material == null or canopy_material.transparency != BaseMaterial3D.TRANSPARENCY_ALPHA:
		push_error("SMOKE TEST: aircraft canopy alpha glazing is missing")
		quit(1)
		return
	if canopy_material.cull_mode != BaseMaterial3D.CULL_DISABLED:
		push_error("SMOKE TEST: aircraft canopy material must render from both sides")
		quit(1)
		return
	# Verify the aircraft chase camera reacts to speed and remains active.
	var aircraft_camera := game.get("battle_camera") as Camera3D
	if aircraft_camera == null:
		push_error("SMOKE TEST: aircraft chase camera is missing")
		quit(1)
		return
	aircraft.speed = aircraft.max_speed
	var previous_fov := aircraft_camera.fov
	game.call("_update_aircraft_camera", aircraft, 0.5)
	if aircraft_camera.fov <= previous_fov:
		push_error("SMOKE TEST: aircraft camera FOV did not widen at high speed")
		quit(1)
		return
	var aircraft_texture := aircraft_material.albedo_texture
	aircraft.apply_hangar_paint(Color(0.25, 0.31, 0.19))
	if aircraft_material.albedo_color != Color(0.25, 0.31, 0.19):
		push_error("SMOKE TEST: aircraft woodland paint was not applied")
		quit(1)
		return
	if aircraft_material.albedo_texture != aircraft_texture:
		push_error("SMOKE TEST: aircraft hangar paint unexpectedly removed its surface texture")
		quit(1)
		return
	aircraft.apply_hangar_camo("desert")
	if aircraft_material.albedo_texture == aircraft_texture or aircraft_material.albedo_texture == null:
		push_error("SMOKE TEST: aircraft desert camouflage texture was not generated")
		quit(1)
		return
	if not _verify_camo_texture(aircraft_material.albedo_texture, "aircraft"):
		quit(1)
		return
	var aircraft_control_material := aircraft.get("_control_surface_material") as StandardMaterial3D
	var aircraft_fairing_material := aircraft.get("_fairing_material") as StandardMaterial3D
	if aircraft_control_material == null or aircraft_control_material.albedo_texture != aircraft_material.albedo_texture:
		push_error("SMOKE TEST: aircraft camouflage did not reach control surfaces")
		quit(1)
		return
	if aircraft_fairing_material == null or aircraft_fairing_material.albedo_texture != aircraft_material.albedo_texture:
		push_error("SMOKE TEST: aircraft camouflage did not reach wing and tail fairings")
		quit(1)
		return

	# Instantiate the ship and verify the hull/deck surface texture is present.
	# Naval deployments must align the hull waterline with the actual ocean surface.
	var spawned_friendly_ships := game.get("allied_ships") as Array
	if spawned_friendly_ships.is_empty():
		push_error("SMOKE TEST: naval battle did not spawn a friendly ship")
		quit(1)
		return
	var deployed_ship := spawned_friendly_ships[0] as WbmShip
	# Let physics settle once: the ship must remain at its intended draft rather
	# than being lifted by the land collider under the ocean basin.
	await physics_frame
	if absf(deployed_ship.global_position.y - 0.715) > 0.02 or absf(deployed_ship.global_position.y + (-0.68) - 0.035) > 0.02:
		push_error("SMOKE TEST: friendly ship spawn height is not aligned to the sea waterline")
		quit(1)
		return
	var ship := WbmShip.new()
	ship.team = 0
	ship.position = Vector3(30, 0, 0)
	game.add_child(ship)
	await process_frame
	var ship_health_before := ship.health
	ship.apply_damage(10.0, 1, ship.to_global(Vector3(0.0, 0.0, 4.0)))
	if ship.health >= ship_health_before or ship.engine_health >= 100.0:
		push_error("SMOKE TEST: aft ship impact did not damage the engine module")
		quit(1)
		return
	var ship_hull_material := ship.get("_hull_material") as StandardMaterial3D
	if ship_hull_material == null or ship_hull_material.albedo_texture == null:
		push_error("SMOKE TEST: ship hull surface texture was not created")
		quit(1)
		return
	var ship_texture := ship_hull_material.albedo_texture
	ship.apply_hangar_paint(Color(0.18, 0.29, 0.38))
	if ship_hull_material.albedo_color != Color(0.18, 0.29, 0.38):
		push_error("SMOKE TEST: ship naval paint was not applied")
		quit(1)
		return
	if ship_hull_material.albedo_texture != ship_texture:
		push_error("SMOKE TEST: ship hangar paint unexpectedly removed its surface texture")
		quit(1)
		return
	ship.apply_hangar_camo("navy")
	if ship_hull_material.albedo_texture == ship_texture or ship_hull_material.albedo_texture == null:
		push_error("SMOKE TEST: ship naval camouflage texture was not generated")
		quit(1)
		return
	if not _verify_camo_texture(ship_hull_material.albedo_texture, "ship"):
		quit(1)
		return
	var ship_deck_material := ship.get("_deck_material") as StandardMaterial3D
	if ship_deck_material == null or ship_deck_material.albedo_texture != ship_hull_material.albedo_texture:
		push_error("SMOKE TEST: ship camouflage did not reach the deck")
		quit(1)
		return

	# Verify the hangar exposes all six original paint schemes.
	var paint_options: Array = ui.call("_hangar_paint_options")
	if paint_options.size() != 6:
		push_error("SMOKE TEST: hangar must expose six paint schemes")
		quit(1)
		return
	var expected_paints := ["olive", "woodland", "desert", "winter", "navy", "urban"]
	for paint_id in expected_paints:
		var found_paint := false
		for option in paint_options:
			if str(option.get("id", "")) == paint_id:
				found_paint = true
				break
		if not found_paint:
			push_error("SMOKE TEST: hangar paint scheme is missing: " + paint_id)
			quit(1)
			return

	# Build a real hangar preview stage and verify its lighting/camera setup.
	var hangar_viewport := SubViewport.new()
	hangar_viewport.size = Vector2i(640, 360)
	root.add_child(hangar_viewport)
	ui.set("hangar_preview_viewport", hangar_viewport)
	ui.call("_create_hangar_preview", "tank")
	await process_frame
	var hangar_stage := hangar_viewport.get_child(0) as Node3D if hangar_viewport.get_child_count() > 0 else null
	if hangar_stage == null:
		push_error("SMOKE TEST: hangar preview stage was not created")
		quit(1)
		return
	var hangar_environment_nodes := hangar_stage.find_children("*", "WorldEnvironment", true, false)
	var hangar_environment := hangar_environment_nodes[0] as WorldEnvironment if not hangar_environment_nodes.is_empty() else null
	if hangar_environment == null or hangar_environment.environment == null or not hangar_environment.environment.glow_enabled:
		push_error("SMOKE TEST: hangar cinematic environment/glow is missing")
		quit(1)
		return
	var hangar_lights := hangar_stage.find_children("HangarBayLight*", "OmniLight3D", true, false)
	if hangar_lights.size() != 3:
		push_error("SMOKE TEST: hangar must create three overhead bay lights")
		quit(1)
		return
	for bay_light_node in hangar_lights:
		var bay_light := bay_light_node as OmniLight3D
		if bay_light.shadow_enabled or bay_light.light_energy <= 0.0:
			push_error("SMOKE TEST: hangar fill lights must be enabled without extra shadow cost")
			quit(1)
			return
	var hangar_camera := hangar_stage.get_node_or_null("HangarInspectionCamera") as Camera3D
	if hangar_camera == null or not hangar_camera.current or hangar_camera.near > 0.1:
		push_error("SMOKE TEST: hangar inspection camera is missing or misconfigured")
		quit(1)
		return
	if hangar_camera.fov > 38.0:
		push_error("SMOKE TEST: hangar vehicle framing is too wide; model would appear undersized")
		quit(1)
		return
	var preview_model := ui.get("hangar_preview_model") as Node3D
	if not is_instance_valid(preview_model):
		push_error("SMOKE TEST: hangar 3D vehicle preview was not spawned")
		quit(1)
		return
	if preview_model.is_processing() or preview_model.is_physics_processing():
		push_error("SMOKE TEST: hangar preview vehicle must not run combat processing")
		quit(1)
		return
	if preview_model.is_in_group("combat_vehicles") or preview_model.is_in_group("naval_vehicles"):
		push_error("SMOKE TEST: hangar preview vehicle leaked into combat groups")
		quit(1)
		return
	if hangar_viewport.render_target_update_mode != SubViewport.UPDATE_WHEN_VISIBLE:
		push_error("SMOKE TEST: hangar viewport must stop rendering while hidden")
		quit(1)
		return

	# Run a second match with the air preset to validate its spawn and mobile steering.
	var saved_match_config := ConfigFile.new()
	saved_match_config.load("user://match_config.cfg")
	var old_battle_type := int(saved_match_config.get_value("match", "battle_type", 0))
	var old_game_mode := int(saved_match_config.get_value("match", "game_mode", 0))
	var old_team_size := int(saved_match_config.get_value("match", "team_size", 3))
	saved_match_config.set_value("match", "battle_type", 2)
	saved_match_config.save("user://match_config.cfg")
	game.queue_free()
	await process_frame
	var air_game := MAIN_SCENE.instantiate() as Node3D
	root.add_child(air_game)
	current_scene = air_game
	await process_frame
	await process_frame
	air_game.call("start_match")
	await process_frame
	await process_frame
	var player_plane := air_game.get("active_vehicle") as WbmAircraft
	if player_plane == null or not player_plane.is_player:
		push_error("SMOKE TEST: air preset did not deploy the player in an aircraft")
		quit(1)
		return
	if player_plane.global_position.y < 8.0 or player_plane.global_position.y > 150.0 or absf(player_plane.global_position.x) > 90.0 or absf(player_plane.global_position.z) > 90.0:
		push_error("SMOKE TEST: player aircraft spawned outside the playable battlefield")
		quit(1)
		return
	var air_controls := root.get_tree().get_first_node_in_group("game_touch_controls")
	if air_controls == null:
		push_error("SMOKE TEST: aircraft touch controls are missing")
		quit(1)
		return
	air_controls.set("current_mode", "aircraft")
	air_controls.call("_on_joystick_changed", Vector2(1.0, 0.0))
	if not Input.is_action_pressed("air_roll_right") or Input.is_action_pressed("air_yaw_right"):
		push_error("SMOKE TEST: right joystick must bank without duplicating rudder yaw")
		quit(1)
		return
	var initial_plane_forward := -player_plane.global_transform.basis.z
	player_plane.call("_player_flight", 0.25)
	if initial_plane_forward.is_equal_approx(-player_plane.global_transform.basis.z):
		push_error("SMOKE TEST: aircraft bank input did not produce a coordinated turn")
		quit(1)
		return
	air_controls.call("_on_joystick_changed", Vector2.ZERO)
	air_game.call("switch_player_vehicle")
	if air_game.get("active_vehicle") != player_plane or air_game.get("current_vehicle_mode") != "aircraft":
		push_error("SMOKE TEST: air preset allowed switching away from the selected aircraft")
		quit(1)
		return
	if air_controls.find_child("VehicleSwitchButton", true, false) != null:
		push_error("SMOKE TEST: in-match vehicle switch button is still visible")
		quit(1)
		return
	var restore_match_config := ConfigFile.new()
	restore_match_config.set_value("match", "battle_type", old_battle_type)
	restore_match_config.set_value("match", "game_mode", old_game_mode)
	restore_match_config.set_value("match", "team_size", old_team_size)
	restore_match_config.save("user://match_config.cfg")

	# Run a third match with the naval preset: ship must spawn on-map and remain locked.
	var naval_config := ConfigFile.new()
	naval_config.load("user://match_config.cfg")
	naval_config.set_value("match", "battle_type", 3)
	naval_config.save("user://match_config.cfg")
	air_game.queue_free()
	await process_frame
	var naval_game := MAIN_SCENE.instantiate() as Node3D
	root.add_child(naval_game)
	current_scene = naval_game
	await process_frame
	await process_frame
	naval_game.call("start_match")
	await process_frame
	await process_frame
	var player_ship := naval_game.get("active_vehicle") as WbmShip
	if player_ship == null or not player_ship.is_player:
		push_error("SMOKE TEST: naval preset did not deploy the player in a ship")
		quit(1)
		return
	if absf(player_ship.global_position.x) > 50.0 or absf(player_ship.global_position.z + 69.0) > 19.0 or absf(player_ship.global_position.y - 0.715) > 0.02:
		push_error("SMOKE TEST: player ship spawned outside the playable battlefield; actual position=%s, expected x within 50, z near -69, y near 0.715" % str(player_ship.global_position))
		quit(1)
		return
	naval_game.call("switch_player_vehicle")
	if naval_game.get("active_vehicle") != player_ship or naval_game.get("current_vehicle_mode") != "ship":
		push_error("SMOKE TEST: naval preset allowed switching away from the selected ship")
		quit(1)
		return
	var final_restore := ConfigFile.new()
	final_restore.set_value("match", "battle_type", old_battle_type)
	final_restore.set_value("match", "game_mode", old_game_mode)
	final_restore.set_value("match", "team_size", old_team_size)
	final_restore.save("user://match_config.cfg")

	# Validate the maximum supported ground match size (10v10) without
	# changing saved match preferences after the test completes.
	var ten_v_ten_config := ConfigFile.new()
	ten_v_ten_config.load("user://match_config.cfg")
	ten_v_ten_config.set_value("match", "battle_type", 1)
	ten_v_ten_config.set_value("match", "team_size", 10)
	ten_v_ten_config.save("user://match_config.cfg")
	naval_game.queue_free()
	await process_frame
	var large_match_game := MAIN_SCENE.instantiate() as Node3D
	root.add_child(large_match_game)
	current_scene = large_match_game
	await process_frame
	await process_frame
	large_match_game.call("start_match")
	await process_frame
	await process_frame
	var large_match_allies: Array = large_match_game.get("allies")
	var large_match_enemies: Array = large_match_game.get("enemies")
	if large_match_allies.size() != 9 or large_match_enemies.size() != 10:
		push_error("SMOKE TEST: 10v10 preset must spawn 9 allied bots plus the player and 10 enemy bots; got %d allies and %d enemies" % [large_match_allies.size(), large_match_enemies.size()])
		quit(1)
		return
	var restore_final_config := ConfigFile.new()
	restore_final_config.set_value("match", "battle_type", old_battle_type)
	restore_final_config.set_value("match", "game_mode", old_game_mode)
	restore_final_config.set_value("match", "team_size", old_team_size)
	restore_final_config.save("user://match_config.cfg")

	print("SMOKE TEST PASSED: scene, player tank, textured armor and aircraft and ship finishes, wheel assembly, AI teams, 3 capture points, HUD, touch controls and 10v10 deployment initialized") scene, player tank, textured armor and aircraft and ship finishes, wheel assembly, AI teams, 3 capture points, HUD and touch controls initialized")
	quit(0)
