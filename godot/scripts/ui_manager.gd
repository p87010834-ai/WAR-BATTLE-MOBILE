extends CanvasLayer
class_name WbmUIManager

var game_manager: Node
var overlay: ColorRect
var panel: PanelContainer
var page_title: Label
var content_box: VBoxContainer
var current_page := "Главное меню"
var compact_layout := false
var local_data := ConfigFile.new()
var local_data_path := "user://interface_data.cfg"
var hangar_preview_model: Node3D
var hangar_preview_viewport: SubViewport
var hangar_preview_class := "tank"
var hangar_preview_camera: Camera3D
var hangar_manual_rotate := false
var hangar_zoom := 1.0

const ACCENT := Color(1.0, 0.58, 0.22)
const PAGES := [
	"Главное меню", "Выбор боя", "Ангар", "Профиль", "Миссии", "Достижения",
	"Друзья", "Отряды", "Кланы", "Магазин", "Боевой пропуск",
	"Рейтинг", "События", "Обучение", "Повторы", "Настройки",
	"Управление", "Графика", "Звук", "Интерфейс", "Аккаунт", "Безопасность",
	"Жалобы", "Уведомления"
]

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	game_manager = get_tree().get_first_node_in_group("game_manager")
	add_to_group("game_ui_manager")
	var viewport_size := get_viewport().get_visible_rect().size
	compact_layout = viewport_size.x < 1100.0 or viewport_size.x / maxf(viewport_size.y, 1.0) > 1.65
	local_data.load(local_data_path)
	_build_interface()


func _process(delta: float) -> void:
	if is_instance_valid(hangar_preview_model) and overlay.visible and current_page == "Ангар" and not hangar_manual_rotate:
		hangar_preview_model.rotate_y(delta * 0.18)

func _compact_page_label(page: String) -> String:
	match page:
		"Главное меню": return "Главная"
		"Выбор боя": return "Бой"
		"Ангар": return "Ангар"
		"Профиль": return "Профиль"
		"Миссии": return "Миссии"
		"Достижения": return "Награды"
		"Друзья": return "Друзья"
		"Отряды": return "Отряд"
		"Кланы": return "Клан"
		"Магазин": return "Магазин"
		"Боевой пропуск": return "Пропуск"
		"Рейтинг": return "Рейтинг"
		"События": return "События"
		"Обучение": return "Учеба"
		"Повторы": return "Повторы"
		"Настройки": return "Настройки"
		"Управление": return "Управл."
		"Графика": return "Графика"
		"Звук": return "Звук"
		"Интерфейс": return "Экран"
		"Аккаунт": return "Аккаунт"
		"Безопасность": return "Защита"
		"Жалобы": return "Жалобы"
		"Уведомления": return "Почта"
	return page


func _build_interface() -> void:
	var open_button := Button.new()
	open_button.text = "МЕНЮ"
	open_button.focus_mode = Control.FOCUS_NONE
	open_button.position = Vector2(18, 142)
	open_button.size = Vector2(114, 46)
	open_button.add_theme_font_size_override("font_size", 16)
	_style_button(open_button, Color(0.43, 0.20, 0.08, 0.96))
	add_child(open_button)
	open_button.pressed.connect(_show_menu)
	open_button.visible = false

	overlay = ColorRect.new()
	overlay.color = Color(0.008, 0.014, 0.02, 0.91)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.visible = true
	add_child(overlay)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_bottom", 10)
	overlay.add_child(margin)

	panel = PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.custom_minimum_size = Vector2(300, 380)
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.045, 0.065, 0.075, 0.99)
	panel_style.border_color = Color(0.88, 0.39, 0.12, 1)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(10)
	panel_style.content_margin_left = 12
	panel_style.content_margin_right = 12
	panel_style.content_margin_top = 12
	panel_style.content_margin_bottom = 12
	panel.add_theme_stylebox_override("panel", panel_style)
	margin.add_child(panel)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 8)
	panel.add_child(layout)

	var header := HBoxContainer.new()
	layout.add_child(header)
	page_title = Label.new()
	page_title.text = "WAR BATTLE MOBILE"
	page_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page_title.add_theme_font_size_override("font_size", 19 if compact_layout else 25)
	page_title.add_theme_color_override("font_color", ACCENT)
	header.add_child(page_title)
	var close := Button.new()
	close.text = "✕"
	close.custom_minimum_size = Vector2(42, 38)
	_style_button(close, Color(0.35, 0.12, 0.08, 1))
	header.add_child(close)
	close.pressed.connect(_hide_menu)

	var body_column := VBoxContainer.new()
	body_column.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_column.add_theme_constant_override("separation", 8)
	layout.add_child(body_column)

	var nav_scroll := ScrollContainer.new()
	nav_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nav_scroll.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	if compact_layout:
		nav_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
		nav_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		nav_scroll.custom_minimum_size.y = 46
		body_column.add_child(nav_scroll)
		var nav_row := HBoxContainer.new()
		nav_row.add_theme_constant_override("separation", 4)
		nav_scroll.add_child(nav_row)
		for page in PAGES:
			var nav_button := Button.new()
			nav_button.text = _compact_page_label(page) if compact_layout else page
			nav_button.tooltip_text = page
			nav_button.add_to_group("wbm_navigation_buttons")
			nav_button.set_meta("wbm_page", page)
			nav_button.custom_minimum_size = Vector2(82, 40)
			nav_button.focus_mode = Control.FOCUS_NONE
			nav_button.add_theme_font_size_override("font_size", 10)
			_style_button(nav_button, Color(0.12, 0.17, 0.19, 1))
			nav_row.add_child(nav_button)
			nav_button.pressed.connect(_open_page.bind(page))
	else:
		var body_row := HBoxContainer.new()
		body_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
		body_row.add_theme_constant_override("separation", 8)
		body_column.add_child(body_row)
		nav_scroll.custom_minimum_size.x = 178
		nav_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		body_row.add_child(nav_scroll)
		var nav := VBoxContainer.new()
		nav.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nav.add_theme_constant_override("separation", 5)
		nav_scroll.add_child(nav)
		for page in PAGES:
			var nav_button := Button.new()
			nav_button.text = _compact_page_label(page) if compact_layout else page
			nav_button.tooltip_text = page
			nav_button.add_to_group("wbm_navigation_buttons")
			nav_button.set_meta("wbm_page", page)
			nav_button.custom_minimum_size.y = 40
			nav_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			nav_button.focus_mode = Control.FOCUS_NONE
			nav_button.add_theme_font_size_override("font_size", 14)
			_style_button(nav_button, Color(0.12, 0.17, 0.19, 1))
			nav.add_child(nav_button)
			nav_button.pressed.connect(_open_page.bind(page))
		body_row.add_child(VSeparator.new())

	var page_scroll := ScrollContainer.new()
	page_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_column.add_child(page_scroll)
	content_box = VBoxContainer.new()
	content_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_box.add_theme_constant_override("separation", 10)
	page_scroll.add_child(content_box)
	_open_page("Главное меню")

func _style_button(button: Button, color: Color) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = Color(0.88, 0.42, 0.16, 0.95)
	style.set_border_width_all(1)
	style.set_corner_radius_all(7)
	button.add_theme_stylebox_override("normal", style)
	var hover := style.duplicate()
	hover.bg_color = color.lightened(0.16)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_color_override("font_color", Color(0.96, 0.94, 0.9))

func _show_menu() -> void:
	overlay.visible = true
	get_tree().paused = true
	_open_page("Главное меню")

func _hide_menu() -> void:
	# Closing the lobby must never launch a battle implicitly. Before the
	# first match, keep the operations menu open; only the explicit battle
	# confirmation button is allowed to call start_match().
	if not is_instance_valid(game_manager) or not is_instance_valid(game_manager.player):
		_show_menu()
		return
	overlay.visible = false
	get_tree().paused = false

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if overlay.visible:
			_hide_menu()
		else:
			_show_menu()
		get_viewport().set_input_as_handled()

func _open_page(page: String) -> void:
	current_page = page
	page_title.text = "WBM / " + page.to_upper()
	_refresh_navigation_state()
	for child in content_box.get_children():
		child.queue_free()
	match page:
		"Главное меню":
			_build_main_menu_page()
		"Выбор боя":
			_build_battle_selection_page()
		"Ангар":
			_build_hangar_page()
		"Профиль":
			_build_profile_page()
		"Миссии":
			_build_missions_page()
		"Достижения":
			_build_achievements_page()
		"Настройки":
			_build_settings_page()
		"Управление":
			_build_control_settings()
		"Графика":
			_build_graphics_settings()
		"Звук":
			_build_audio_settings()
		"Интерфейс":
			_build_interface_settings()
		"Аккаунт":
			_build_account_page()
		"Безопасность":
			_build_security_page()
		"Жалобы":
			_build_reports_page()
		"Уведомления":
			_build_notifications_page()
		"Обучение":
			_add_heading("УЧЕБНЫЙ ПОЛИГОН")
			_add_text("ТАНК: виртуальный джойстик — движение и поворот; кнопка ОГОНЬ — выстрел; РЕМОНТ — восстановление модулей.")
			_add_text("САМОЛЁТ: джойстик — тангаж и рыскание; отдельные кнопки — крен и тяга; ОГОНЬ — пушка.")
			_add_text("КОРАБЛЬ: джойстик — курс и скорость; ОГОНЬ — корабельные орудия.")
			_add_text("Захватывайте три контрольные точки. Удержание точек приносит команде очки.")
			_add_action("НАЧАТЬ ЗАНОВО", _restart_match)
		"Повторы":
			_build_replays_page()
		"Друзья":
			_build_friends_page()
		"Отряды":
			_build_squad_page()
		"Кланы":
			_build_clan_page()
		"Магазин":
			_build_shop_page()
		"Рейтинг":
			_build_rating_page()
		"События":
			_build_events_page()
		"Боевой пропуск":
			_build_season_page()
	# Apply one coherent visual language to every page, including controls created
	# directly by individual screens. Keep each screen's behavior and data intact.
	_polish_page_tree()


func _polish_page_tree() -> void:
	if not is_instance_valid(content_box):
		return
	for control in content_box.find_children("*", "Button", true, false):
		var button := control as Button
		if button == null:
			continue
		button.custom_minimum_size.y = maxi(button.custom_minimum_size.y, 42)
		button.add_theme_font_size_override("font_size", 12 if compact_layout else 14)
		button.add_theme_color_override("font_color", Color(0.96, 0.95, 0.91))
		button.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0))
		button.add_theme_color_override("font_disabled_color", Color(0.48, 0.53, 0.53))
		var normal := StyleBoxFlat.new()
		normal.bg_color = Color(0.105, 0.15, 0.17, 1.0)
		normal.border_color = Color(0.31, 0.39, 0.39, 1.0)
		normal.set_border_width_all(1)
		normal.set_corner_radius_all(6)
		normal.content_margin_left = 9
		normal.content_margin_right = 9
		normal.content_margin_top = 5
		normal.content_margin_bottom = 5
		var hover := normal.duplicate()
		hover.bg_color = Color(0.17, 0.23, 0.24, 1.0)
		hover.border_color = ACCENT
		var pressed := normal.duplicate()
		pressed.bg_color = Color(0.30, 0.16, 0.10, 1.0)
		pressed.border_color = ACCENT
		var disabled := normal.duplicate()
		disabled.bg_color = Color(0.07, 0.09, 0.10, 1.0)
		button.add_theme_stylebox_override("normal", normal)
		button.add_theme_stylebox_override("hover", hover)
		button.add_theme_stylebox_override("pressed", pressed)
		button.add_theme_stylebox_override("disabled", disabled)
	for control in content_box.find_children("*", "OptionButton", true, false):
		var option := control as OptionButton
		if option != null:
			option.custom_minimum_size.y = maxi(option.custom_minimum_size.y, 42)
			option.add_theme_font_size_override("font_size", 12 if compact_layout else 14)
	for control in content_box.find_children("*", "LineEdit", true, false):
		var field := control as LineEdit
		if field != null:
			field.custom_minimum_size.y = maxi(field.custom_minimum_size.y, 40)
			field.add_theme_color_override("font_color", Color(0.94, 0.95, 0.92))
			field.add_theme_color_override("font_placeholder_color", Color(0.54, 0.61, 0.62))
			var field_style := StyleBoxFlat.new()
			field_style.bg_color = Color(0.025, 0.045, 0.052, 1.0)
			field_style.border_color = Color(0.25, 0.34, 0.36, 1.0)
			field_style.set_border_width_all(1)
			field_style.set_corner_radius_all(5)
			field_style.content_margin_left = 9
			field_style.content_margin_right = 9
			field.add_theme_stylebox_override("normal", field_style)
	for control in content_box.find_children("*", "CheckButton", true, false):
		var toggle := control as CheckButton
		if toggle != null:
			toggle.custom_minimum_size.y = maxi(toggle.custom_minimum_size.y, 38)
			toggle.add_theme_font_size_override("font_size", 12 if compact_layout else 14)
			toggle.add_theme_color_override("font_color", Color(0.85, 0.89, 0.88))
	for control in content_box.find_children("*", "TextEdit", true, false):
		var editor := control as TextEdit
		if editor != null:
			editor.add_theme_color_override("font_color", Color(0.93, 0.95, 0.92))
			editor.add_theme_color_override("font_placeholder_color", Color(0.52, 0.60, 0.61))
			var editor_style := StyleBoxFlat.new()
			editor_style.bg_color = Color(0.025, 0.045, 0.052, 1.0)
			editor_style.border_color = Color(0.25, 0.34, 0.36, 1.0)
			editor_style.set_border_width_all(1)
			editor_style.set_corner_radius_all(5)
			editor.add_theme_stylebox_override("normal", editor_style)
	for control in content_box.find_children("*", "HSlider", true, false):
		var slider := control as HSlider
		if slider != null:
			slider.custom_minimum_size.y = maxi(slider.custom_minimum_size.y, 30)
			var track := StyleBoxLine.new()
			track.color = Color(0.24, 0.32, 0.34, 1.0)
			track.thickness = 5
			slider.add_theme_stylebox_override("slider", track)
			var fill := StyleBoxLine.new()
			fill.color = ACCENT
			fill.thickness = 5
			slider.add_theme_stylebox_override("grabber_area", fill)
	for control in content_box.find_children("*", "ProgressBar", true, false):
		var progress := control as ProgressBar
		if progress != null:
			progress.custom_minimum_size.y = maxi(progress.custom_minimum_size.y, 12)
			var progress_bg := StyleBoxFlat.new()
			progress_bg.bg_color = Color(0.10, 0.15, 0.16, 1.0)
			progress_bg.set_corner_radius_all(4)
			var progress_fill := StyleBoxFlat.new()
			progress_fill.bg_color = ACCENT
			progress_fill.set_corner_radius_all(4)
			progress.add_theme_stylebox_override("background", progress_bg)
			progress.add_theme_stylebox_override("fill", progress_fill)



func _refresh_navigation_state() -> void:
	for control in get_tree().get_nodes_in_group("wbm_navigation_buttons"):
		if not is_instance_valid(control) or not control is Button:
			continue
		var button := control as Button
		var selected := str(button.get_meta("wbm_page", "")) == current_page
		var base := StyleBoxFlat.new()
		base.bg_color = Color(0.31, 0.17, 0.10, 1.0) if selected else Color(0.12, 0.17, 0.19, 1.0)
		base.border_color = ACCENT if selected else Color(0.25, 0.33, 0.35, 1.0)
		base.set_border_width_all(1)
		base.border_width_left = 3 if selected else 1
		base.set_corner_radius_all(5)
		button.add_theme_stylebox_override("normal", base)
		var hover := base.duplicate()
		hover.bg_color = Color(0.34, 0.22, 0.15, 1.0) if selected else Color(0.18, 0.24, 0.25, 1.0)
		hover.border_color = ACCENT
		button.add_theme_stylebox_override("hover", hover)


func _build_battle_selection_page() -> void:
	_add_heading("ПОДБОР БОЯ")
	_add_text("Настройте локальный тестовый матч. Выбор сохраняется на устройстве и применяется при запуске новой сцены.")
	if not is_instance_valid(game_manager):
		_add_text("Игровой менеджер недоступен.")
		return
	var config := ConfigFile.new()
	config.load("user://match_config.cfg")
	var battle_type := OptionButton.new()
	battle_type.add_item("Объединённый бой — танки, авиация и флот", 0)
	battle_type.add_item("Танковое сражение", 1)
	battle_type.add_item("Воздушное сражение", 2)
	battle_type.add_item("Морское сражение", 3)
	var saved_type := int(config.get_value("match", "battle_type", 0))
	battle_type.select(clampi(saved_type, 0, 3))
	content_box.add_child(battle_type)
	_add_text("ТИП СРАЖЕНИЯ")
	var mode := OptionButton.new()
	mode.add_item("Захват контрольных точек", 0)
	mode.add_item("Командная схватка", 1)
	mode.select(clampi(int(config.get_value("match", "game_mode", 0)), 0, 1))
	content_box.add_child(mode)
	_add_text("РАЗМЕР КОМАНДЫ")
	var team_size := OptionButton.new()
	for size in range(1, 11):
		team_size.add_item("%d на %d" % [size, size], size)
	var saved_size := clampi(int(config.get_value("match", "team_size", 3)), 1, 10)
	team_size.select(saved_size - 1)
	content_box.add_child(team_size)
	_add_text("КАРТА")
	var map_choice := OptionButton.new()
	map_choice.add_item("Тестовый полигон — единственная доступная карта", 0)
	map_choice.select(0)
	map_choice.disabled = true
	content_box.add_child(map_choice)
	_add_text("Авиационный и морской пресеты передают управление самолёту или кораблю; танки остаются ботами поддержки. Размер команды задаёт число танков-ботов на стороне противника и союзников. Сетевой матчмейкинг и другие карты пока не подключены.")
	_add_action("ПРИМЕНИТЬ И НАЧАТЬ БОЙ", func():
		var save := ConfigFile.new()
		save.set_value("match", "battle_type", battle_type.selected)
		save.set_value("match", "game_mode", mode.selected)
		save.set_value("match", "team_size", team_size.get_item_id(team_size.selected))
		save.set_value("match", "map_id", 0)
		var err := save.save("user://match_config.cfg")
		if err != OK:
			_add_text("Не удалось сохранить параметры боя: %s" % error_string(err))
			return
		game_manager.battle_type = battle_type.get_selected_id()
		game_manager.game_mode = mode.get_selected_id()
		game_manager.team_size = team_size.get_item_id(team_size.selected)
		overlay.visible = false
		if not is_instance_valid(game_manager.player):
			game_manager.start_match()
		else:
			get_tree().paused = false
			get_tree().reload_current_scene()
	)
	_add_action("НАЗАД В ГЛАВНОЕ МЕНЮ", _open_page.bind("Главное меню"))

func _build_main_menu_page() -> void:
	# Original "operations deck" visual direction: premium military lobby
	# hierarchy, but with WBM typography, orange signal accents and a distinct
	# layout. No copied Tanks Blitz artwork, icons, wording or screen geometry.
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 12)
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_box.add_child(root)

	var top := PanelContainer.new()
	var top_style := StyleBoxFlat.new()
	top_style.bg_color = Color(0.055, 0.075, 0.09, 1.0)
	top_style.border_color = Color(0.22, 0.29, 0.32, 1.0)
	top_style.set_border_width_all(1)
	top_style.set_corner_radius_all(8)
	top_style.content_margin_left = 14
	top_style.content_margin_right = 14
	top_style.content_margin_top = 10
	top_style.content_margin_bottom = 10
	top.add_theme_stylebox_override("panel", top_style)
	root.add_child(top)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 12)
	top.add_child(top_row)

	var insignia := Label.new()
	insignia.text = "WBM"
	insignia.add_theme_font_size_override("font_size", 22)
	insignia.add_theme_color_override("font_color", ACCENT)
	top_row.add_child(insignia)

	var identity := VBoxContainer.new()
	identity.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	identity.add_theme_constant_override("separation", 1)
	top_row.add_child(identity)

	var game_title := Label.new()
	game_title.text = "WAR BATTLE MOBILE"
	game_title.add_theme_font_size_override("font_size", 13)
	game_title.add_theme_color_override("font_color", Color(0.94, 0.95, 0.94))
	identity.add_child(game_title)

	var subtitle := Label.new()
	subtitle.text = "ОПЕРАЦИОННЫЙ ЦЕНТР  /  СЕЗОННАЯ СВОДКА"
	subtitle.add_theme_font_size_override("font_size", 9)
	subtitle.add_theme_color_override("font_color", Color(0.62, 0.70, 0.73))
	identity.add_child(subtitle)

	var profile_button := Button.new()
	profile_button.text = "ПРОФИЛЬ"
	profile_button.custom_minimum_size = Vector2(92, 38)
	profile_button.focus_mode = Control.FOCUS_NONE
	profile_button.add_theme_font_size_override("font_size", 10)
	_style_button(profile_button, Color(0.16, 0.21, 0.23, 1.0))
	top_row.add_child(profile_button)
	profile_button.pressed.connect(_open_page.bind("Профиль"))

	var operation := PanelContainer.new()
	var operation_style := StyleBoxFlat.new()
	operation_style.bg_color = Color(0.085, 0.115, 0.125, 1.0)
	operation_style.border_color = Color(0.58, 0.30, 0.13, 1.0)
	operation_style.set_border_width_all(1)
	operation_style.set_corner_radius_all(8)
	operation_style.content_margin_left = 16
	operation_style.content_margin_right = 16
	operation_style.content_margin_top = 15
	operation_style.content_margin_bottom = 15
	operation.add_theme_stylebox_override("panel", operation_style)
	root.add_child(operation)

	var operation_content := VBoxContainer.new()
	operation_content.add_theme_constant_override("separation", 7)
	operation.add_child(operation_content)

	var eyebrow := Label.new()
	eyebrow.text = "ТЕКУЩАЯ ОПЕРАЦИЯ  /  ОБЪЕДИНЁННЫЕ СИЛЫ"
	eyebrow.add_theme_font_size_override("font_size", 10)
	eyebrow.add_theme_color_override("font_color", Color(0.88, 0.56, 0.32))
	operation_content.add_child(eyebrow)

	var headline := Label.new()
	headline.text = "ВСТУПИТЬ В СРАЖЕНИЕ"
	headline.add_theme_font_size_override("font_size", 23 if compact_layout else 30)
	headline.add_theme_color_override("font_color", Color(0.96, 0.96, 0.92))
	operation_content.add_child(headline)

	var description := Label.new()
	description.text = "Танковые подразделения, авиационная поддержка и боевые корабли. Выберите состав сил и отправляйтесь на поле боя."
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.add_theme_font_size_override("font_size", 12 if compact_layout else 15)
	description.add_theme_color_override("font_color", Color(0.73, 0.79, 0.80))
	operation_content.add_child(description)

	var profile_stats := Label.new()
	if is_instance_valid(game_manager):
		var profile = game_manager.profile
		profile_stats.text = "УРОВЕНЬ %d     БОИ %d     ПОБЕДЫ %d" % [profile.account_level, profile.total_battles, profile.total_wins]
	else:
		profile_stats.text = "ЗАГРУЗКА СВОДКИ ПРОФИЛЯ"
	profile_stats.add_theme_font_size_override("font_size", 11)
	profile_stats.add_theme_color_override("font_color", Color(0.94, 0.66, 0.38))
	operation_content.add_child(profile_stats)

	var battle_button := Button.new()
	battle_button.text = "  НАСТРОИТЬ И НАЧАТЬ БОЙ  "
	battle_button.custom_minimum_size = Vector2(0, 58)
	battle_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	battle_button.focus_mode = Control.FOCUS_NONE
	battle_button.add_theme_font_size_override("font_size", 15)
	_style_button(battle_button, Color(0.76, 0.31, 0.10, 1.0))
	operation_content.add_child(battle_button)
	battle_button.pressed.connect(_open_page.bind("Выбор боя"))

	var section_label := Label.new()
	section_label.text = "ШТАБ И УПРАВЛЕНИЕ"
	section_label.add_theme_font_size_override("font_size", 10)
	section_label.add_theme_color_override("font_color", Color(0.70, 0.76, 0.77))
	root.add_child(section_label)

	var actions := GridContainer.new()
	var view_size := get_viewport().get_visible_rect().size
	actions.columns = 3 if view_size.x > view_size.y * 1.45 else 2
	actions.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_theme_constant_override("h_separation", 8)
	actions.add_theme_constant_override("v_separation", 8)
	root.add_child(actions)

	var action_items := [
		["АНГАР", _open_page.bind("Ангар")],
		["ЗАДАНИЯ", _open_page.bind("Миссии")],
		["ДОСТИЖЕНИЯ", _open_page.bind("Достижения")],
		["ДРУЗЬЯ", _open_page.bind("Друзья")],
		["НАСТРОЙКИ", _open_page.bind("Настройки")],
		["ВЫБОР БОЯ", _open_page.bind("Выбор боя")]
	]
	for item in action_items:
		var button := Button.new()
		button.text = str(item[0])
		button.custom_minimum_size = Vector2(0, 48)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_font_size_override("font_size", 10 if compact_layout else 12)
		_style_button(button, Color(0.12, 0.17, 0.19, 1.0))
		actions.add_child(button)
		button.pressed.connect(item[1])

	var status := Label.new()
	status.text = "ТЕХНИЧЕСКИЙ ПРОТОТИП  •  ЛОКАЛЬНЫЕ БОИ С БОТАМИ  •  СЕТЕВОЙ СЕРВЕР НЕ ПОДКЛЮЧЁН"
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.add_theme_font_size_override("font_size", 9 if compact_layout else 11)
	status.add_theme_color_override("font_color", Color(0.58, 0.66, 0.68))
	root.add_child(status)

func _add_heading(value: String) -> void:
	var heading_panel := PanelContainer.new()
	heading_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var heading_style := StyleBoxFlat.new()
	heading_style.bg_color = Color(0.075, 0.105, 0.115, 1.0)
	heading_style.border_color = Color(0.72, 0.33, 0.13, 0.9)
	heading_style.border_width_left = 3
	heading_style.set_corner_radius_all(5)
	heading_style.content_margin_left = 10
	heading_style.content_margin_right = 8
	heading_style.content_margin_top = 7
	heading_style.content_margin_bottom = 7
	heading_panel.add_theme_stylebox_override("panel", heading_style)
	content_box.add_child(heading_panel)
	var label := Label.new()
	label.text = value
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", 16 if compact_layout else 20)
	label.add_theme_color_override("font_color", ACCENT)
	heading_panel.add_child(label)

func _add_text(value: String) -> void:
	var label := Label.new()
	label.text = value
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_font_size_override("font_size", 12 if compact_layout else 15)
	label.add_theme_color_override("font_color", Color(0.86, 0.89, 0.89))
	content_box.add_child(label)

func _add_action(caption: String, callback: Callable) -> void:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size.y = 42
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_button(button, Color(0.46, 0.20, 0.08, 1))
	content_box.add_child(button)
	button.pressed.connect(callback)


func _build_control_settings() -> void:
	_add_heading("УПРАВЛЕНИЕ ТЕХНИКОЙ")
	if not is_instance_valid(game_manager):
		_add_text("Настройки управления недоступны.")
		return
	var settings = game_manager.settings
	_add_text("Чувствительность виртуального джойстика")
	var sensitivity := HSlider.new()
	sensitivity.min_value = 0.25
	sensitivity.max_value = 2.5
	sensitivity.step = 0.05
	sensitivity.value = settings.sensitivity
	content_box.add_child(sensitivity)
	sensitivity.value_changed.connect(func(value: float):
		settings.sensitivity = value
		settings.save_settings()
	)
	var vibration := CheckButton.new()
	vibration.text = "Вибрация при попадании (если поддерживается устройством)"
	vibration.button_pressed = settings.vibration_enabled
	content_box.add_child(vibration)
	vibration.toggled.connect(func(value: bool):
		settings.vibration_enabled = value
		settings.save_settings()
	)
	var aim := CheckButton.new()
	aim.text = "Помощь в прицеливании"
	aim.button_pressed = settings.aim_assist_enabled
	content_box.add_child(aim)
	aim.toggled.connect(func(value: bool):
		settings.aim_assist_enabled = value
		settings.save_settings()
	)
	_add_text("Раскладка кнопок и переназначение клавиш пока не реализованы.")

func _build_graphics_settings() -> void:
	_add_heading("ГРАФИКА И ПРОИЗВОДИТЕЛЬНОСТЬ")
	if not is_instance_valid(game_manager):
		_add_text("Графические настройки недоступны.")
		return
	var settings = game_manager.settings
	var quality := OptionButton.new()
	quality.add_item("Производительность", 0)
	quality.add_item("Сбалансированно", 1)
	quality.add_item("Качество", 2)
	quality.select(clampi(settings.graphics_quality, 0, 2))
	content_box.add_child(quality)
	quality.item_selected.connect(func(index: int):
		settings.graphics_quality = index
		settings.apply_graphics()
		settings.save_settings()
	)
	_add_text("Выбранный профиль сохраняется. Полное применение профилей к теням, LOD, эффектам и разрешению ещё требует графического менеджера.")

func _build_audio_settings() -> void:
	_add_heading("ЗВУК")
	if not is_instance_valid(game_manager):
		_add_text("Настройки звука недоступны.")
		return
	var settings = game_manager.settings
	for entry in [["Общая громкость", "master_volume"], ["Музыка", "music_volume"], ["Эффекты", "effects_volume"]]:
		_add_text(str(entry[0]))
		var slider := HSlider.new()
		slider.min_value = 0.0
		slider.max_value = 1.0
		slider.step = 0.05
		slider.value = float(settings.get(entry[1]))
		content_box.add_child(slider)
		var property_name := str(entry[1])
		slider.value_changed.connect(func(value: float):
			settings.set(property_name, value)
			settings.apply_audio()
			settings.save_settings()
		)

func _build_interface_settings() -> void:
	_add_heading("ИНТЕРФЕЙС БОЯ")
	if not is_instance_valid(game_manager):
		_add_text("Настройки интерфейса недоступны.")
		return
	var settings = game_manager.settings
	var language := OptionButton.new()
	language.add_item("Русский", 0)
	language.add_item("English", 1)
	language.select(0 if settings.language == "ru" else 1)
	content_box.add_child(language)
	language.item_selected.connect(func(index: int):
		settings.language = "ru" if index == 0 else "en"
		settings.save_settings()
		_add_text("Язык сохранён. Перевод всех игровых сообщений будет подключаться по мере локализации.")
	)
	_add_text("Основной стиль: тёмная тактическая панель с оранжевыми акцентами.")
	_add_text("HUD: индикаторы техники, прочности и телеметрия. Персональная настройка расположения HUD пока не реализована.")

func _build_account_page() -> void:
	_add_heading("АККАУНТ И ПРОФИЛЬ")
	if not is_instance_valid(game_manager):
		_add_text("Локальный профиль недоступен.")
		return
	var profile = game_manager.profile
	_add_text("Позывной: %s" % profile.username)
	_add_text("Уровень: %d / 100" % profile.account_level)
	_add_text("Опыт: %d XP" % profile.experience)
	_add_text("Это локальный профиль данного устройства. Регистрация, облачная синхронизация и перенос прогресса пока не подключены.")
	_add_action("ОТКРЫТЬ ЛИЧНОЕ ДЕЛО", _open_page.bind("Профиль"))

func _build_security_page() -> void:
	_add_heading("БЕЗОПАСНОСТЬ И ПРАВИЛА")
	_add_text("В прототипе нет регистрации, платежей или сетевого чата. Не вводите пароли и платёжные данные.")
	_add_text("Планируемые меры: серверная проверка матчей, фильтрация оскорблений, жалобы на игроков, защита сессии и инструменты модерации.")
	_add_text("Важно: эти серверные меры ещё не подключены; локальный фильтр текста не является полноценной защитой.")
	_add_text("Голосовой чат не предусмотрен. Текстовый онлайн-чат появится только после реализации серверной инфраструктуры.")



func _hangar_paint_options() -> Array[Dictionary]:
	# Original WBM paint schemes. Each scheme recolors the primary vehicle finish
	# while retaining its procedural surface, normal and roughness textures.
	return [
		{"id": "olive", "name": "ОЛИВКОВАЯ", "color": Color(0.20, 0.27, 0.18)},
		{"id": "woodland", "name": "ЛЕСНАЯ", "color": Color(0.25, 0.31, 0.19)},
		{"id": "desert", "name": "ПУСТЫННАЯ", "color": Color(0.53, 0.43, 0.28)},
		{"id": "winter", "name": "ЗИМНЯЯ", "color": Color(0.66, 0.70, 0.68)},
		{"id": "navy", "name": "МОРСКАЯ", "color": Color(0.18, 0.29, 0.38)},
		{"id": "urban", "name": "ГОРОДСКАЯ", "color": Color(0.36, 0.38, 0.37)}
	]

func _hangar_paint_color(paint_id: String) -> Color:
	for option in _hangar_paint_options():
		if str(option.id) == paint_id:
			return option.color
	return Color(0.20, 0.27, 0.18)

func _apply_hangar_paint(vehicle: Node, paint_id: String) -> void:
	if not is_instance_valid(vehicle):
		return
	if vehicle.has_method("apply_hangar_camo"):
		vehicle.apply_hangar_camo(paint_id)
	elif vehicle.has_method("apply_hangar_paint"):
		vehicle.apply_hangar_paint(_hangar_paint_color(paint_id))

func _apply_paint_to_current_fleet(vehicle_class: String, paint_id: String) -> void:
	if not is_instance_valid(game_manager):
		return
	if vehicle_class == "tank":
		if is_instance_valid(game_manager.player):
			_apply_hangar_paint(game_manager.player, paint_id)
		for vehicle in game_manager.allies:
			_apply_hangar_paint(vehicle, paint_id)
	elif vehicle_class == "aircraft":
		for vehicle in game_manager.allied_aircraft:
			_apply_hangar_paint(vehicle, paint_id)
	elif vehicle_class == "ship":
		for vehicle in game_manager.allied_ships:
			_apply_hangar_paint(vehicle, paint_id)

func _build_hangar_paint_controls(vehicle_class: String) -> void:
	_add_heading("КАМУФЛЯЖ И ОКРАСКА")
	var selected_paint := str(local_data.get_value("hangar_paint", vehicle_class, "olive"))
	_apply_paint_to_current_fleet(vehicle_class, selected_paint)
	var paint_selector := OptionButton.new()
	for option in _hangar_paint_options():
		paint_selector.add_item(str(option.name))
	paint_selector.select( maxi(0, _hangar_paint_options().find_custom(func(option): return str(option.id) == selected_paint)) )
	paint_selector.custom_minimum_size.y = 42
	content_box.add_child(paint_selector)
	_add_text("Шесть оригинальных схем для текущего класса. Выбор сразу виден на 3D-модели и сохраняется локально для танков, авиации и флота.")
	var swatch_row := HFlowContainer.new()
	swatch_row.add_theme_constant_override("h_separation", 7)
	swatch_row.add_theme_constant_override("v_separation", 7)
	content_box.add_child(swatch_row)
	for option in _hangar_paint_options():
		var paint_id := str(option.id)
		var swatch := Button.new()
		swatch.text = "●"
		swatch.tooltip_text = str(option.name)
		swatch.custom_minimum_size = Vector2(48, 38)
		swatch.focus_mode = Control.FOCUS_NONE
		var swatch_style := StyleBoxFlat.new()
		swatch_style.bg_color = option.color
		swatch_style.border_color = ACCENT if paint_id == selected_paint else Color(0.32, 0.40, 0.42, 1.0)
		swatch_style.set_border_width_all(3 if paint_id == selected_paint else 1)
		swatch_style.set_corner_radius_all(5)
		swatch.add_theme_stylebox_override("normal", swatch_style)
		var hover_style := swatch_style.duplicate() as StyleBoxFlat
		hover_style.border_color = Color(1.0, 0.78, 0.48, 1.0)
		swatch.add_theme_stylebox_override("hover", hover_style)
		swatch.add_theme_color_override("font_color", Color(0.06, 0.08, 0.08, 1.0))
		swatch_row.add_child(swatch)
		swatch.pressed.connect(func():
			var options := _hangar_paint_options()
			var index := options.find_custom(func(candidate): return str(candidate.id) == paint_id)
			if index >= 0:
				paint_selector.select(index)
			local_data.set_value("hangar_paint", vehicle_class, paint_id)
			_save_local_data()
			_apply_hangar_paint(hangar_preview_model, paint_id)
			_apply_paint_to_current_fleet(vehicle_class, paint_id)
			_open_page("Ангар")
		)
	paint_selector.item_selected.connect(func(index: int):
		var options := _hangar_paint_options()
		var paint_id := str(options[index].id)
		local_data.set_value("hangar_paint", vehicle_class, paint_id)
		_save_local_data()
		_apply_hangar_paint(hangar_preview_model, paint_id)
		_apply_paint_to_current_fleet(vehicle_class, paint_id)
	)
	var apply_button := Button.new()
	apply_button.text = "ПРИМЕНИТЬ ОКРАСКУ"
	apply_button.custom_minimum_size.y = 42
	_style_button(apply_button, Color(0.43, 0.20, 0.08, 1))
	content_box.add_child(apply_button)
	apply_button.pressed.connect(func():
		var options := _hangar_paint_options()
		var paint_id := str(options[paint_selector.selected].id)
		local_data.set_value("hangar_paint", vehicle_class, paint_id)
		_save_local_data()
		_apply_hangar_paint(hangar_preview_model, paint_id)
		_apply_paint_to_current_fleet(vehicle_class, paint_id)
		_add_text("Окраска применена и сохранена.")
	)

func _build_hangar_page() -> void:
	if not is_instance_valid(game_manager):
		_add_heading("АНГАР / ТЕХНИЧЕСКИЙ ЦЕНТР")
		_add_text("Игровая сессия ещё не готова.")
		return
	var level := int(game_manager.profile.account_level)
	hangar_preview_class = str(local_data.get_value("hangar", "preview_class", hangar_preview_class))
	if not ["tank", "aircraft", "ship"].has(hangar_preview_class):
		hangar_preview_class = "tank"

	# Original WBM hangar: a vehicle showcase with a compact tactical data rail.
	var hero := PanelContainer.new()
	var hero_style := StyleBoxFlat.new()
	hero_style.bg_color = Color(0.035, 0.055, 0.065, 1.0)
	hero_style.border_color = Color(0.82, 0.36, 0.13, 1.0)
	hero_style.set_border_width_all(2)
	hero_style.set_corner_radius_all(10)
	hero_style.content_margin_left = 10
	hero_style.content_margin_right = 10
	hero_style.content_margin_top = 10
	hero_style.content_margin_bottom = 10
	hero.add_theme_stylebox_override("panel", hero_style)
	hero.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_box.add_child(hero)
	var hero_column := VBoxContainer.new()
	hero_column.add_theme_constant_override("separation", 8)
	hero.add_child(hero_column)

	var heading_row := HBoxContainer.new()
	hero_column.add_child(heading_row)
	var heading := Label.new()
	heading.text = "АНГАР  /  ПАРК БОЕВОЙ ТЕХНИКИ"
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_theme_font_size_override("font_size", 15 if compact_layout else 19)
	heading.add_theme_color_override("font_color", ACCENT)
	heading_row.add_child(heading)
	var level_tag := Label.new()
	level_tag.text = "УР. %d / 100" % level
	level_tag.add_theme_font_size_override("font_size", 11)
	level_tag.add_theme_color_override("font_color", Color(0.77, 0.84, 0.83))
	heading_row.add_child(level_tag)

	var preview_frame := PanelContainer.new()
	preview_frame.custom_minimum_size = Vector2(0, 330 if compact_layout else 440)
	preview_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var preview_style := StyleBoxFlat.new()
	preview_style.bg_color = Color(0.012, 0.024, 0.032, 1.0)
	preview_style.border_color = Color(0.22, 0.31, 0.34, 1.0)
	preview_style.set_border_width_all(1)
	preview_style.set_corner_radius_all(7)
	preview_frame.add_theme_stylebox_override("panel", preview_style)
	hero_column.add_child(preview_frame)
	var viewport_container := SubViewportContainer.new()
	viewport_container.stretch = true
	viewport_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	viewport_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	preview_frame.add_child(viewport_container)
	hangar_preview_viewport = SubViewport.new()
	hangar_preview_viewport.size = Vector2i(720, 405)
	hangar_preview_viewport.own_world_3d = true
	hangar_preview_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	viewport_container.add_child(hangar_preview_viewport)
	viewport_container.mouse_filter = Control.MOUSE_FILTER_STOP
	viewport_container.gui_input.connect(_on_hangar_preview_input)
	_create_hangar_preview(hangar_preview_class)

	var vehicle_tabs := HBoxContainer.new()
	vehicle_tabs.add_theme_constant_override("separation", 6)
	hero_column.add_child(vehicle_tabs)
	var classes := [
		{"id": "tank", "label": "ТАНКИ"},
		{"id": "aircraft", "label": "АВИАЦИЯ"},
		{"id": "ship", "label": "ФЛОТ"}
	]
	for entry in classes:
		var vehicle_class := str(entry.id)
		var tab := Button.new()
		tab.text = str(entry.label)
		tab.custom_minimum_size = Vector2(0, 43)
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.focus_mode = Control.FOCUS_NONE
		tab.add_theme_font_size_override("font_size", 11)
		_style_button(tab, ACCENT.darkened(0.42) if vehicle_class == hangar_preview_class else Color(0.12, 0.18, 0.21, 1.0))
		vehicle_tabs.add_child(tab)
		tab.pressed.connect(func():
			local_data.set_value("hangar", "preview_class", vehicle_class)
			_save_local_data()
			_open_page("Ангар")
		)

	var selected_item: Dictionary = {}
	for item in WbmVehicleCatalog.get_all():
		if str(item.get("class", "")) == hangar_preview_class:
			selected_item = item
			break
	var model_name := str(selected_item.get("name", "БОЕВАЯ МАШИНА")).to_upper()
	var data_strip := PanelContainer.new()
	var strip_style := StyleBoxFlat.new()
	strip_style.bg_color = Color(0.075, 0.105, 0.115, 1.0)
	strip_style.set_corner_radius_all(6)
	strip_style.content_margin_left = 10
	strip_style.content_margin_right = 10
	strip_style.content_margin_top = 8
	strip_style.content_margin_bottom = 8
	data_strip.add_theme_stylebox_override("panel", strip_style)
	hero_column.add_child(data_strip)
	var data_column := VBoxContainer.new()
	data_column.add_theme_constant_override("separation", 3)
	data_strip.add_child(data_column)
	var name_label := Label.new()
	name_label.text = model_name
	name_label.add_theme_font_size_override("font_size", 18 if compact_layout else 22)
	name_label.add_theme_color_override("font_color", Color(0.96, 0.95, 0.89))
	data_column.add_child(name_label)
	var role_label := Label.new()
	role_label.text = _vehicle_class_description(hangar_preview_class)
	role_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	role_label.add_theme_font_size_override("font_size", 10 if compact_layout else 12)
	role_label.add_theme_color_override("font_color", Color(0.67, 0.76, 0.77))
	data_column.add_child(role_label)
	var ready_now := _is_vehicle_class_ready(hangar_preview_class)
	var state_label := Label.new()
	state_label.text = "● ДОСТУПНА В ТЕКУЩЕМ БОЮ" if ready_now else "○ НЕТ ЖИВОЙ СОЮЗНОЙ МАШИНЫ ЭТОГО КЛАССА"
	state_label.add_theme_font_size_override("font_size", 10)
	state_label.add_theme_color_override("font_color", Color(0.42, 0.83, 0.59) if ready_now else Color(0.91, 0.66, 0.39))
	data_column.add_child(state_label)

	var primary_actions := HBoxContainer.new()
	primary_actions.add_theme_constant_override("separation", 7)
	hero_column.add_child(primary_actions)
	var manage_button := Button.new()
	manage_button.text = "ВЫБРАТЬ ДЛЯ БОЯ"
	manage_button.custom_minimum_size = Vector2(0, 48)
	manage_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	manage_button.disabled = not ready_now or str(game_manager.current_vehicle_mode) == hangar_preview_class
	_style_button(manage_button, Color(0.76, 0.31, 0.10, 1.0))
	primary_actions.add_child(manage_button)
	manage_button.pressed.connect(_select_hangar_vehicle.bind(hangar_preview_class))
	var back_button := Button.new()
	back_button.text = "В БОЙ"
	back_button.custom_minimum_size = Vector2(90, 48)
	_style_button(back_button, Color(0.14, 0.21, 0.23, 1.0))
	primary_actions.add_child(back_button)
	back_button.pressed.connect(_hide_menu)

	_open_hangar_details(hangar_preview_class)
	_build_hangar_paint_controls(hangar_preview_class)

	_add_heading("ДОСТУПНЫЕ МАШИНЫ")
	var catalog_grid := GridContainer.new()
	catalog_grid.columns = 1 if compact_layout else 2
	catalog_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	catalog_grid.add_theme_constant_override("h_separation", 8)
	catalog_grid.add_theme_constant_override("v_separation", 8)
	content_box.add_child(catalog_grid)
	for item in WbmVehicleCatalog.get_all():
		var vehicle_class := str(item.get("class", "tank"))
		var required_level := int(item.get("unlock_level", 1))
		var unlocked := level >= required_level
		var card := PanelContainer.new()
		var card_style := StyleBoxFlat.new()
		card_style.bg_color = Color(0.065, 0.09, 0.10, 1.0)
		card_style.border_color = ACCENT if vehicle_class == hangar_preview_class else Color(0.20, 0.28, 0.30, 1.0)
		card_style.set_border_width_all(2 if vehicle_class == hangar_preview_class else 1)
		card_style.set_corner_radius_all(7)
		card_style.content_margin_left = 9
		card_style.content_margin_right = 9
		card_style.content_margin_top = 8
		card_style.content_margin_bottom = 8
		card.add_theme_stylebox_override("panel", card_style)
		catalog_grid.add_child(card)
		var card_body := VBoxContainer.new()
		card_body.add_theme_constant_override("separation", 5)
		card.add_child(card_body)
		var card_title := Label.new()
		card_title.text = str(item.get("name", "Техника")).to_upper()
		card_title.add_theme_font_size_override("font_size", 14)
		card_title.add_theme_color_override("font_color", ACCENT if vehicle_class == hangar_preview_class else Color(0.91, 0.93, 0.92))
		card_body.add_child(card_title)
		var unlock_label := Label.new()
		unlock_label.text = "ОТКРЫТА" if unlocked else "ТРЕБУЕТСЯ УРОВЕНЬ %d" % required_level
		unlock_label.add_theme_font_size_override("font_size", 10)
		unlock_label.add_theme_color_override("font_color", Color(0.52, 0.82, 0.62) if unlocked else Color(0.88, 0.63, 0.38))
		card_body.add_child(unlock_label)
		var inspect := Button.new()
		inspect.text = "ОСМОТРЕТЬ"
		inspect.custom_minimum_size.y = 38
		_style_button(inspect, Color(0.12, 0.19, 0.22, 1.0))
		card_body.add_child(inspect)
		inspect.pressed.connect(func():
			local_data.set_value("hangar", "preview_class", vehicle_class)
			_save_local_data()
			_open_page("Ангар")
		)
	_add_text("Примечание: окраска меняет базовый цвет модели. Настройка вооружения, модулей и камуфляжных текстур пока не влияет на характеристики боя.")


func _on_hangar_preview_input(event: InputEvent) -> void:
	if not is_instance_valid(hangar_preview_model):
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			hangar_manual_rotate = event.pressed
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_set_hangar_zoom(hangar_zoom - 0.08)
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_set_hangar_zoom(hangar_zoom + 0.08)
	elif event is InputEventMouseMotion and hangar_manual_rotate:
		hangar_preview_model.rotate_y(-event.relative.x * 0.008)
	elif event is InputEventScreenTouch:
		hangar_manual_rotate = event.pressed
	elif event is InputEventScreenDrag:
		hangar_preview_model.rotate_y(-event.relative.x * 0.009)

func _set_hangar_zoom(value: float) -> void:
	hangar_zoom = clampf(value, 0.72, 1.38)
	if is_instance_valid(hangar_preview_camera):
		hangar_preview_camera.fov = clampf(43.0 * hangar_zoom, 32.0, 58.0)

func _create_hangar_preview(vehicle_class: String) -> void:
	if not is_instance_valid(hangar_preview_viewport):
		return
	for child in hangar_preview_viewport.get_children():
		child.queue_free()
	var stage := Node3D.new()
	hangar_preview_viewport.add_child(stage)
	var world_env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.025, 0.045, 0.06)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.56, 0.62, 0.68)
	environment.ambient_light_energy = 0.95
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.glow_enabled = true
	environment.glow_intensity = 0.32
	environment.glow_bloom = 0.12
	world_env.environment = environment
	stage.add_child(world_env)
	var key_light := DirectionalLight3D.new()
	key_light.rotation_degrees = Vector3(-48, -32, 0)
	key_light.light_energy = 2.0
	key_light.shadow_enabled = true
	stage.add_child(key_light)
	var fill_light := DirectionalLight3D.new()
	fill_light.rotation_degrees = Vector3(-18, 145, 0)
	fill_light.light_energy = 0.65
	stage.add_child(fill_light)
	var rim_light := OmniLight3D.new()
	rim_light.position = Vector3(-5.5, 5.0, -4.0)
	rim_light.light_color = Color(0.42, 0.62, 0.78)
	rim_light.light_energy = 1.15
	rim_light.omni_range = 16.0
	stage.add_child(rim_light)
	var floor := MeshInstance3D.new()
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(34, 34)
	floor.mesh = floor_mesh
	var floor_material := StandardMaterial3D.new()
	floor_material.albedo_color = Color(0.075, 0.095, 0.105)
	floor_material.roughness = 0.82
	floor_material.metallic = 0.12
	floor.material_override = floor_material
	floor.position.y = -0.15
	stage.add_child(floor)
	# Restrained service-bay markings around the inspection turntable.
	var marking_mat := StandardMaterial3D.new()
	marking_mat.albedo_color = Color(0.19, 0.25, 0.27)
	marking_mat.roughness = 0.9
	for mark_index in range(8):
		var mark := MeshInstance3D.new()
		var mark_mesh := BoxMesh.new()
		mark_mesh.size = Vector3(0.055, 0.012, 2.4)
		mark.mesh = mark_mesh
		mark.material_override = marking_mat
		mark.position = Vector3(-10.0 + float(mark_index) * 2.85, -0.135, -8.0)
		stage.add_child(mark)

	# Enclosed service-bay backdrop gives the vehicle a readable silhouette.
	var rear_wall := MeshInstance3D.new()
	var rear_mesh := BoxMesh.new()
	rear_mesh.size = Vector3(30.0, 9.0, 0.35)
	rear_wall.mesh = rear_mesh
	var wall_material := StandardMaterial3D.new()
	wall_material.albedo_color = Color(0.035, 0.055, 0.065)
	wall_material.metallic = 0.32
	wall_material.roughness = 0.76
	rear_wall.material_override = wall_material
	rear_wall.position = Vector3(0.0, 4.35, -11.5)
	stage.add_child(rear_wall)
	# Recessed overhead light bars; emissive strips are decorative, area lights do the illumination.
	for bar_index in range(3):
		var light_bar := MeshInstance3D.new()
		var bar_mesh := BoxMesh.new()
		bar_mesh.size = Vector3(7.5, 0.045, 0.16)
		light_bar.mesh = bar_mesh
		var bar_material := StandardMaterial3D.new()
		bar_material.albedo_color = Color(0.62, 0.72, 0.78)
		bar_material.emission_enabled = true
		bar_material.emission = Color(0.48, 0.66, 0.78)
		bar_material.emission_energy_multiplier = 1.35
		light_bar.material_override = bar_material
		light_bar.position = Vector3(-7.0 + float(bar_index) * 7.0, 7.8, -1.5)
		stage.add_child(light_bar)
		var bay_light := OmniLight3D.new()
		bay_light.name = "HangarBayLight%d" % bar_index
		bay_light.shadow_enabled = false
		bay_light.position = Vector3(-7.0 + float(bar_index) * 7.0, 7.1, -0.5)
		bay_light.light_color = Color(0.72, 0.82, 0.92)
		bay_light.light_energy = 1.1
		bay_light.omni_range = 13.0
		stage.add_child(bay_light)
	# Orange service markers on the rear wall reinforce the WBM hangar identity.
	for marker_index in range(4):
		var wall_marker := MeshInstance3D.new()
		var marker_mesh := BoxMesh.new()
		marker_mesh.size = Vector3(0.8, 0.055, 0.045)
		wall_marker.mesh = marker_mesh
		var marker_material := StandardMaterial3D.new()
		marker_material.albedo_color = ACCENT
		marker_material.emission_enabled = true
		marker_material.emission = ACCENT.darkened(0.12)
		marker_material.emission_energy_multiplier = 0.55
		wall_marker.material_override = marker_material
		wall_marker.position = Vector3(-9.0 + float(marker_index) * 6.0, 5.2, -11.28)
		stage.add_child(wall_marker)

	# Raised inspection turntable with restrained WBM orange guide rings.
	var pedestal := MeshInstance3D.new()
	var pedestal_mesh := CylinderMesh.new()
	pedestal_mesh.top_radius = 4.8
	pedestal_mesh.bottom_radius = 5.0
	pedestal_mesh.height = 0.22
	pedestal.mesh = pedestal_mesh
	var pedestal_material := StandardMaterial3D.new()
	pedestal_material.albedo_color = Color(0.10, 0.13, 0.14)
	pedestal_material.metallic = 0.48
	pedestal_material.roughness = 0.62
	pedestal.material_override = pedestal_material
	pedestal.position.y = -0.035
	stage.add_child(pedestal)

	var guide_ring := MeshInstance3D.new()
	var guide_mesh := TorusMesh.new()
	guide_mesh.inner_radius = 4.62
	guide_mesh.outer_radius = 4.68
	guide_ring.mesh = guide_mesh
	var guide_material := StandardMaterial3D.new()
	guide_material.albedo_color = ACCENT
	guide_material.emission_enabled = true
	guide_material.emission = ACCENT.darkened(0.18)
	guide_material.emission_energy_multiplier = 0.45
	guide_ring.material_override = guide_material
	guide_ring.position.y = 0.085
	stage.add_child(guide_ring)

	var model: Node3D
	match vehicle_class:
		"aircraft":
			model = WbmAircraft.new()
			(model as WbmAircraft).team = 0
			(model as WbmAircraft).is_player = true
		"ship":
			model = WbmShip.new()
			(model as WbmShip).team = 0
			(model as WbmShip).is_player = true
		_:
			model = WbmTank.new()
			(model as WbmTank).team = 0
			(model as WbmTank).is_player = true
	model.position = Vector3.ZERO
	stage.add_child(model)
	var saved_paint := str(local_data.get_value("hangar_paint", vehicle_class, "olive"))
	_apply_hangar_paint(model, saved_paint)
	model.remove_from_group("combat_vehicles")
	model.remove_from_group("naval_vehicles")
	model.set_process(false)
	model.set_physics_process(false)
	hangar_preview_model = model
	var camera := Camera3D.new()
	camera.name = "HangarInspectionCamera"
	camera.near = 0.08
	camera.far = 120.0
	hangar_preview_camera = camera
	hangar_zoom = 1.0
	camera.current = true
	match vehicle_class:
		"aircraft":
			camera.position = Vector3(8, 4.8, 9.5)
		"ship":
			camera.position = Vector3(10, 6.0, 12)
		_:
			camera.position = Vector3(5.5, 3.8, 6.2)
	camera.look_at(Vector3(0, 1.0, 0), Vector3.UP)
	camera.fov = 34 if vehicle_class == "tank" else 38
	stage.add_child(camera)

func _open_hangar_details(vehicle_class: String) -> void:
	var item: Dictionary = {}
	for entry in WbmVehicleCatalog.get_all():
		if str(entry.get("class", "")) == vehicle_class:
			item = entry
			break
	if item.is_empty():
		return
	_add_heading("ТЕХНИЧЕСКАЯ КАРТОЧКА")
	_add_text(str(item.get("name", "Техника")) + "  •  " + _vehicle_class_description(vehicle_class))
	match vehicle_class:
		"tank":
			_add_text("КЛАСС: средний танк\nРОЛЬ: удержание позиций и огневая поддержка\nСИСТЕМЫ: броня, двигатель, гусеницы, орудие")
		"aircraft":
			_add_text("КЛАСС: истребитель\nРОЛЬ: перехват и поддержка союзников\nСИСТЕМЫ: двигатель, управление, вооружение")
		"ship":
			_add_text("КЛАСС: эсминец\nРОЛЬ: дальняя огневая и морская поддержка\nСИСТЕМЫ: корпус, энергетика, рулевое управление")
	_add_heading("ТАКТИКО-ТЕХНИЧЕСКИЕ ДАННЫЕ")
	match vehicle_class:
		"tank":
			_add_text("ПРОЧНОСТЬ  100 ед.   •   СКОРОСТЬ  8 м/с   •   ПЕРЕЗАРЯДКА  1,6 с")
			_add_text("ОСОБЕННОСТИ: раздельные модули двигателя, гусениц и орудия; ремонт в бою.")
		"aircraft":
			_add_text("ПРОЧНОСТЬ  120 ед.   •   МАКС. СКОРОСТЬ  95 м/с   •   МАНЁВРЕННОСТЬ  0,8")
			_add_text("ОСОБЕННОСТИ: управление тягой, аэродинамические поверхности, повреждение двигателя и системы управления.")
		"ship":
			_add_text("ПРОЧНОСТЬ  300 ед.   •   КРЕЙСЕРСКАЯ СКОРОСТЬ  8 м/с   •   ПОВОРОТ  0,42")
			_add_text("ОСОБЕННОСТИ: корпус, энергетика, рулевое управление и корабельное вооружение.")
	_add_text("ОСМОТР: проведите пальцем или мышью по модели, чтобы вращать её. Колесо мыши меняет масштаб.")
	if not is_instance_valid(game_manager):
		return
	var vehicle_class_ready := _is_vehicle_class_ready(vehicle_class)
	_add_text("СТАТУС В ТЕКУЩЕМ БОЮ: " + ("СОЮЗНАЯ МАШИНА ДОСТУПНА" if vehicle_class_ready else "НЕТ ЖИВОЙ СОЮЗНОЙ МАШИНЫ ЭТОГО КЛАССА"))

func _vehicle_class_description(vehicle_class: String) -> String:
	match vehicle_class:
		"tank":
			return "НАЗЕМНАЯ ТЕХНИКА • ГУСЕНИЧНОЕ ШАССИ • ПРЯМАЯ ОГНЕВАЯ ПОДДЕРЖКА"
		"aircraft":
			return "АВИАЦИЯ • ВОЗДУШНЫЙ БОЙ • ВЫСОКАЯ СКОРОСТЬ"
		"ship":
			return "ФЛОТ • МОРСКОЙ БОЙ • ТЯЖЁЛОЕ ВООРУЖЕНИЕ"
	return "БОЕВАЯ ЕДИНИЦА"

func _is_vehicle_class_ready(vehicle_class: String) -> bool:
	if not is_instance_valid(game_manager):
		return false
	match vehicle_class:
		"tank":
			return is_instance_valid(game_manager.player) and game_manager.player.health > 0.0
		"aircraft":
			for aircraft in game_manager.allied_aircraft:
				if is_instance_valid(aircraft) and aircraft.health > 0.0:
					return true
		"ship":
			for vessel in game_manager.allied_ships:
				if is_instance_valid(vessel) and vessel.health > 0.0:
					return true
	return false

func _select_hangar_vehicle(vehicle_class: String) -> void:
	if not is_instance_valid(game_manager):
		return
	if game_manager.select_vehicle_from_hangar(vehicle_class):
		local_data.set_value("hangar", "selected_class", vehicle_class)
		_save_local_data()
		_open_page("Ангар")
	else:
		_add_text("Техника этого класса сейчас недоступна. Попробуйте после её возрождения.")

func _build_profile_page() -> void:
	_add_heading("ЛИЧНОЕ ДЕЛО / КОМАНДИР")
	if not is_instance_valid(game_manager):
		_add_text("Профиль пока недоступен.")
		return
	var p = game_manager.profile
	_add_text("ПОЗЫВНОЙ: %s" % p.username.to_upper())
	var nickname_input := LineEdit.new()
	nickname_input.placeholder_text = "Новый позывной (3–16 символов)"
	nickname_input.text = p.username
	content_box.add_child(nickname_input)
	_add_action("СОХРАНИТЬ ПОЗЫВНОЙ", func():
		var clean_nickname := nickname_input.text.strip_edges()
		var validation := WbmPlayerIdentity.validate_username(clean_nickname)
		if bool(validation.valid):
			p.username = clean_nickname
			p.save_profile()
			_open_page("Профиль")
		else:
			_add_text(str(validation.reason))
	)
	_add_heading("ПРОГРЕСС КОМАНДИРА")
	_add_text("УРОВЕНЬ %d / 100" % p.account_level)
	var xp_bar := ProgressBar.new()
	xp_bar.min_value = 0.0
	xp_bar.max_value = 1.0
	xp_bar.show_percentage = false
	var xp_needed := 0
	if p.account_level < WbmPlayerProfile.MAX_LEVEL:
		xp_needed = 500 + int(p.account_level) * 125
		xp_bar.value = clampf(float(p.experience) / float(maxi(1, xp_needed)), 0.0, 1.0)
	else:
		xp_bar.value = 1.0
	content_box.add_child(xp_bar)
	if p.account_level < WbmPlayerProfile.MAX_LEVEL:
		_add_text("ОПЫТ: %d / %d XP ДО СЛЕДУЮЩЕГО УРОВНЯ" % [p.experience, xp_needed])
	else:
		_add_text("МАКСИМАЛЬНЫЙ УРОВЕНЬ ДОСТИГНУТ")
	_add_heading("БОЕВАЯ СТАТИСТИКА")
	var losses := maxi(0, p.total_battles - p.total_wins)
	var win_rate := 0.0 if p.total_battles == 0 else float(p.total_wins) * 100.0 / float(p.total_battles)
	_add_text("ПРОВЕДЕНО БОЁВ: %d" % p.total_battles)
	_add_text("ПОБЕД: %d     ПОРАЖЕНИЙ: %d" % [p.total_wins, losses])
	_add_text("ДОЛЯ ПОБЕД: %.1f%%" % win_rate)
	_add_text("Статистика и прогресс хранятся локально на этом устройстве; облачная синхронизация ещё не подключена.")
	_add_action("ПОЛУЧИТЬ ЕЖЕДНЕВНУЮ НАГРАДУ", _claim_daily_reward)

func _claim_daily_reward() -> void:
	if not is_instance_valid(game_manager):
		return
	var date_key := Time.get_date_string_from_system()
	if game_manager.profile.claim_daily_reward(date_key):
		_open_page("Профиль")
	else:
		_add_text("Ежедневная награда на сегодня уже получена.")

func _build_missions_page() -> void:
	_add_heading("БОЕВЫЕ ЗАДАНИЯ")
	if not is_instance_valid(game_manager):
		_add_text("Миссии недоступны.")
		return
	var missions = game_manager.missions
	for mission_id in missions.definitions.keys():
		var definition: Dictionary = missions.definitions[mission_id]
		var current := int(missions.progress.get(mission_id, 0))
		var target := int(definition.target)
		_add_text("%s — %d / %d" % [str(definition.title), current, target])
		var progress_bar := ProgressBar.new()
		progress_bar.max_value = target
		progress_bar.value = current
		progress_bar.show_percentage = false
		content_box.add_child(progress_bar)
		if missions.is_complete(mission_id):
			var claimed: Array = missions.progress.get("_claimed", [])
			if mission_id in claimed:
				_add_text("Награда получена")
			else:
				_add_action("ЗАБРАТЬ %d XP" % int(definition.reward_xp), _claim_mission.bind(str(mission_id)))

func _claim_mission(mission_id: String) -> void:
	if is_instance_valid(game_manager):
		game_manager.missions.claim_reward(mission_id, game_manager.profile)
	_open_page("Миссии")

func _build_achievements_page() -> void:
	_add_heading("НАГРАДЫ И ДОСТИЖЕНИЯ")
	if not is_instance_valid(game_manager):
		_add_text("Достижения недоступны.")
		return
	var achievements = game_manager.achievements
	for achievement_id in WbmAchievementSystem.DEFINITIONS.keys():
		var definition: Dictionary = WbmAchievementSystem.DEFINITIONS[achievement_id]
		var unlocked: bool = achievements.unlocked.has(achievement_id)
		_add_text("%s — %s" % [("✓" if unlocked else "🔒"), str(definition.title)])
		_add_text(str(definition.description))
	_add_text("Открыто: %d / %d" % [achievements.get_unlocked_count(), WbmAchievementSystem.DEFINITIONS.size()])

func _build_season_page() -> void:
	_add_heading("СЕЗОННЫЙ ПРОПУСК")
	if not is_instance_valid(game_manager):
		_add_text("Сезонные данные недоступны.")
		return
	var season = game_manager.season
	_add_text("Сезон: %s" % season.season_id)
	_add_text("Уровень пропуска: %d / %d" % [season.get_tier(), season.MAX_TIERS])
	_add_text("Сезонный опыт: %d XP" % season.season_xp)
	var bar := ProgressBar.new()
	bar.max_value = 1000
	bar.value = season.season_xp % 1000
	bar.show_percentage = false
	content_box.add_child(bar)
	_add_text("Награды и премиальная ветка пока не подключены к серверу.")

func _build_online_placeholder(page: String) -> void:
	_add_heading(page.to_upper())
	match page:
		"Друзья":
			_add_text("Список друзей, приглашения и статусы появятся после подключения аккаунтов и серверного API.")
		"Отряды":
			_add_text("Создание отрядов и совместный поиск боя требуют серверного лобби и матчмейкинга.")
		"Кланы":
			_add_text("Планируются создание клана, роли, состав, клановый чат и глобальная война за территории.")
		"Магазин":
			_add_text("Планируются техника, косметика и наборы. Покупки не активированы; платёжная система отсутствует.")
		"Рейтинг":
			_add_text("Рейтинговые матчи, дивизионы и таблицы лидеров требуют серверной статистики.")
		"События":
			_add_text("Сезонные события и временные режимы пока представлены только разделом интерфейса.")
	_add_text("Это экран-заготовка, а не работающая онлайн-функция. Мы не показываем фиктивные аккаунты или товары.")

func _build_settings_page() -> void:
	_add_heading("ПАРАМЕТРЫ ИГРЫ")
	if not is_instance_valid(game_manager):
		_add_text("Настройки временно недоступны.")
		return
	var settings = game_manager.settings
	_add_text("Общая громкость")
	var volume := HSlider.new()
	volume.min_value = 0.0
	volume.max_value = 1.0
	volume.step = 0.05
	volume.value = settings.master_volume
	content_box.add_child(volume)
	volume.value_changed.connect(func(value: float):
		settings.master_volume = value
		settings.apply_audio()
		settings.save_settings()
	)
	_add_text("Качество графики")
	var quality := OptionButton.new()
	quality.add_item("Низкое", 0)
	quality.add_item("Среднее", 1)
	quality.add_item("Высокое", 2)
	quality.select(clampi(settings.graphics_quality, 0, 2))
	content_box.add_child(quality)
	quality.item_selected.connect(func(index: int):
		settings.graphics_quality = index
		settings.apply_graphics()
		settings.save_settings()
	)
	_add_text("Язык интерфейса")
	var language := OptionButton.new()
	language.add_item("Русский", 0)
	language.add_item("English", 1)
	language.select(0 if settings.language == "ru" else 1)
	content_box.add_child(language)
	language.item_selected.connect(func(index: int):
		settings.language = "ru" if index == 0 else "en"
		settings.save_settings()
	)
	_add_text("Чувствительность управления")
	var sensitivity := HSlider.new()
	sensitivity.min_value = 0.25
	sensitivity.max_value = 2.5
	sensitivity.step = 0.05
	sensitivity.value = settings.sensitivity
	content_box.add_child(sensitivity)
	sensitivity.value_changed.connect(func(value: float):
		settings.sensitivity = value
		settings.save_settings()
	)
	var vibration := CheckButton.new()
	vibration.text = "Вибрация"
	vibration.button_pressed = settings.vibration_enabled
	content_box.add_child(vibration)
	vibration.toggled.connect(func(value: bool):
		settings.vibration_enabled = value
		settings.save_settings()
	)
	var aim := CheckButton.new()
	aim.text = "Помощь в прицеливании"
	aim.button_pressed = settings.aim_assist_enabled
	content_box.add_child(aim)
	aim.toggled.connect(func(value: bool):
		settings.aim_assist_enabled = value
		settings.save_settings()
	)

func _restart_match() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func _save_local_data() -> void:
	local_data.save(local_data_path)

func _build_friends_page() -> void:
	_add_heading("СПИСОК ДРУЗЕЙ")
	_add_text("Локальная адресная книга. Приглашения в реальные матчи станут доступны после подключения серверов.")
	var friends: Array = local_data.get_value("social", "friends", [])
	if friends.is_empty():
		_add_text("Контактов пока нет.")
	for friend in friends:
		var friend_row := HBoxContainer.new()
		content_box.add_child(friend_row)
		var friend_label := Label.new()
		friend_label.text = "● " + str(friend)
		friend_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		friend_row.add_child(friend_label)
		var remove_button := Button.new()
		remove_button.text = "УДАЛИТЬ"
		_style_button(remove_button, Color(0.35, 0.12, 0.08, 1))
		friend_row.add_child(remove_button)
		remove_button.pressed.connect(func():
			friends.erase(friend)
			local_data.set_value("social", "friends", friends)
			_save_local_data()
			_open_page("Друзья")
		)
	var field := LineEdit.new()
	field.placeholder_text = "Позывной друга"
	content_box.add_child(field)
	_add_action("ДОБАВИТЬ КОНТАКТ", func():
		var nick := field.text.strip_edges()
		var validation := WbmPlayerIdentity.validate_username(nick)
		if bool(validation.valid) and not nick in friends:
			friends.append(nick)
			local_data.set_value("social", "friends", friends)
			_save_local_data()
			_open_page("Друзья")
		else:
			_add_text(str(validation.reason) if not bool(validation.valid) else "Этот контакт уже добавлен.")
	)

func _build_squad_page() -> void:
	_add_heading("ОТРЯД / ПОДГОТОВКА")
	var created := bool(local_data.get_value("squad", "created", false))
	var members: Array = local_data.get_value("squad", "members", [])
	_add_text("Статус: " + ("отряд создан локально" if created else "вы не состоите в отряде"))
	_add_text("Состав: %d / 4. Локальная настройка состава; сетевой поиск и синхронизация пока не подключены." % (members.size() + 1 if created else 0))
	if created:
		_add_text("КОМАНДИР: " + (game_manager.profile.username if is_instance_valid(game_manager) else "Игрок"))
		for member in members:
			var row := HBoxContainer.new()
			content_box.add_child(row)
			var label := Label.new()
			label.text = str(member)
			label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(label)
			var kick := Button.new()
			kick.text = "УБРАТЬ"
			row.add_child(kick)
			kick.pressed.connect(func():
				members.erase(member)
				local_data.set_value("squad", "members", members)
				_save_local_data()
				_open_page("Отряды")
			)
		var invite := LineEdit.new()
		invite.placeholder_text = "Позывной участника из списка друзей"
		content_box.add_child(invite)
		_add_action("ДОБАВИТЬ В ОТРЯД", func():
			var nick := invite.text.strip_edges()
			var friends: Array = local_data.get_value("social", "friends", [])
			if members.size() >= 3:
				_add_text("Отряд уже заполнен.")
			elif not friends.has(nick):
				_add_text("Сначала добавьте этот позывной в список друзей.")
			else:
				members.append(nick)
				local_data.set_value("squad", "members", members)
				_save_local_data()
				_open_page("Отряды")
		)
	else:
		_add_action("СОЗДАТЬ ОТРЯД", func():
			local_data.set_value("squad", "created", true)
			local_data.set_value("squad", "members", [])
			local_data.set_value("squad", "created_at", Time.get_datetime_string_from_system())
			_save_local_data()
			_open_page("Отряды")
		)
	if created:
		_add_action("РАСПУСТИТЬ ОТРЯД", func():
			local_data.set_value("squad", "created", false)
			local_data.set_value("squad", "members", [])
			_save_local_data()
			_open_page("Отряды")
		)

func _build_clan_page() -> void:
	_add_heading("КЛАНОВЫЙ ЦЕНТР")
	var clan := str(local_data.get_value("clan", "name", ""))
	_add_text("Ваш клан: " + (clan if not clan.is_empty() else "не создан"))
	var field := LineEdit.new()
	field.placeholder_text = "Название клана"
	field.text = clan
	content_box.add_child(field)
	_add_action("СОЗДАТЬ / ПЕРЕИМЕНОВАТЬ", func():
		var value := field.text.strip_edges()
		if value.length() >= 3 and value.length() <= 20:
			local_data.set_value("clan", "name", value)
			_save_local_data()
			_open_page("Кланы")
		else:
			_add_text("Название должно содержать 3–20 символов.")
	)
	_add_text("Участники, роли, чат и война за территории требуют серверной версии.")

func _build_shop_page() -> void:
	_add_heading("АРСЕНАЛ / ВНЕШНИЙ ВИД")
	_add_text("Демонстрационные бесплатные варианты оформления. Реальных платежей и покупок за деньги здесь нет.")
	var owned: Array = local_data.get_value("shop", "unlocked", ["Стандартный камуфляж"])
	for skin in ["Песчаный камуфляж", "Лесной камуфляж", "Зимний камуфляж"]:
		var is_owned: bool = owned.has(skin)
		_add_text(skin + (" — открыт" if is_owned else " — доступен в демо"))
		if not is_owned:
			_add_action("ОТКРЫТЬ БЕСПЛАТНО: " + skin.to_upper(), func():
				owned.append(skin)
				local_data.set_value("shop", "unlocked", owned)
				_save_local_data()
				_open_page("Магазин")
			)

func _build_rating_page() -> void:
	_add_heading("ЛИЧНАЯ СТАТИСТИКА")
	if not is_instance_valid(game_manager):
		_add_text("Статистика пока недоступна.")
		return
	var p = game_manager.profile
	var rate := 0.0 if p.total_battles == 0 else 100.0 * float(p.total_wins) / float(p.total_battles)
	_add_text("Боёв: %d" % p.total_battles)
	_add_text("Побед: %d" % p.total_wins)
	_add_text("Поражений: %d" % maxi(0, p.total_battles - p.total_wins))
	_add_text("Доля побед: %.1f%%" % rate)
	_add_text("Глобальная таблица лидеров и рейтинговый подбор требуют серверной статистики.")

func _build_events_page() -> void:
	_add_heading("ТЕКУЩЕЕ СОБЫТИЕ")
	_add_text("Операция «Стальной рубеж» — локальное демонстрационное событие.")
	var claimed := bool(local_data.get_value("events", "steel_claimed", false))
	_add_text("Награда за участие: 150 XP профиля (один раз на устройстве).")
	if not claimed:
		_add_action("ПОЛУЧИТЬ НАГРАДУ СОБЫТИЯ", func():
			if is_instance_valid(game_manager):
				game_manager.profile.add_experience(150)
				game_manager.profile.save_profile()
			local_data.set_value("events", "steel_claimed", true)
			_save_local_data()
			_open_page("События")
		)
	else:
		_add_text("Награда уже получена.")
	_add_text("Сезонные сетевые события и глобальные таблицы появятся после подключения сервера.")

func show_match_results(won: bool, blue_score: int, red_score: int) -> void:
	get_tree().paused = true
	overlay.visible = true
	current_page = "Результаты боя"
	page_title.text = "WBM / РЕЗУЛЬТАТЫ"
	for child in content_box.get_children():
		child.queue_free()
	_add_heading("ПОБЕДА" if won else ("НИЧЬЯ" if blue_score == red_score else "ПОРАЖЕНИЕ"))
	_add_text("СИНИЕ  %d  :  %d  КРАСНЫЕ" % [blue_score, red_score])
	if is_instance_valid(game_manager):
		_add_text("Всего боёв: %d" % game_manager.profile.total_battles)
		_add_text("Побед: %d" % game_manager.profile.total_wins)
		_add_text("Уровень аккаунта: %d / 100" % game_manager.profile.account_level)
	_add_text("Телеметрия матча сохранена локально. Повтор пока нельзя воспроизвести.")
	_add_action("НОВЫЙ БОЙ", _restart_match)
	_add_action("В АНГАР / ГЛАВНОЕ МЕНЮ", func():
		_open_page("Главное меню")
	)


func _build_replays_page() -> void:
	_add_heading("АРХИВ СРАЖЕНИЙ")
	_add_text("Локальные записи на этом устройстве. Выберите бой, чтобы просмотреть сводку и временные отметки телеметрии.")
	if not is_instance_valid(game_manager) or not is_instance_valid(game_manager.replay_recorder):
		_add_text("Архив пока недоступен.")
		return
	var recorder = game_manager.replay_recorder
	var replays: Array[Dictionary] = recorder.list_replays()
	if replays.is_empty():
		_add_text("Сохранённых повторов пока нет. Запись текущего боя сохранится после его завершения.")
		return
	for replay_info in replays:
		var file_name := str(replay_info.get("name", ""))
		var duration := float(replay_info.get("duration", 0.0))
		var count := int(replay_info.get("sample_count", 0))
		_add_heading(file_name)
		_add_text("Длительность: %s  •  записей телеметрии: %d" % [_format_replay_time(duration), count])
		if bool(replay_info.get("valid", false)):
			_add_action("ОТКРЫТЬ СВОДКУ", _inspect_replay.bind(file_name))
		_add_action("УДАЛИТЬ ПОВТОР", _delete_replay.bind(file_name))
	_add_text("Важно: здесь доступен просмотр сохранённых данных и временных отметок. Полноценное 3D-воспроизведение и свободная камера ещё не реализованы.")

func _inspect_replay(file_name: String) -> void:
	if not is_instance_valid(game_manager) or not is_instance_valid(game_manager.replay_recorder):
		return
	var data: Dictionary = game_manager.replay_recorder.load_replay(file_name)
	if data.is_empty():
		_add_text("Не удалось прочитать этот файл повтора.")
		return
	_open_page("Повторы")
	_add_heading("СВОДКА: " + file_name)
	var entries: Array = data.get("samples", [])
	_add_text("Длительность: %s" % _format_replay_time(float(data.get("duration", 0.0))))
	_add_text("Всего точек телеметрии: %d" % entries.size())
	var first_by_vehicle: Dictionary = {}
	var last_by_vehicle: Dictionary = {}
	for sample in entries:
		if not sample is Dictionary:
			continue
		var vehicle_id := str(sample.get("id", "unknown"))
		if not first_by_vehicle.has(vehicle_id):
			first_by_vehicle[vehicle_id] = sample
		last_by_vehicle[vehicle_id] = sample
	_add_heading("УЧАСТНИКИ ЗАПИСИ")
	for vehicle_id in first_by_vehicle.keys():
		var first: Dictionary = first_by_vehicle[vehicle_id]
		var last: Dictionary = last_by_vehicle[vehicle_id]
		var team_label := "Синие" if int(first.get("team", 0)) == 0 else "Красные"
		var hp := float(last.get("hp", 0.0))
		_add_text("%s — %s; последняя записанная прочность: %.0f" % [str(vehicle_id), team_label, hp])
	_add_heading("ВРЕМЕННЫЕ ОТМЕТКИ")
	var step := maxi(1, int(entries.size() / 8))
	for index in range(0, entries.size(), step):
		var sample = entries[index]
		if sample is Dictionary:
			_add_text("%s  •  %s  •  HP %.0f" % [_format_replay_time(float(sample.get("t", 0.0))), str(sample.get("id", "—")), float(sample.get("hp", 0.0))])
	_add_action("НАЗАД К АРХИВУ", _open_page.bind("Повторы"))

func _delete_replay(file_name: String) -> void:
	if not is_instance_valid(game_manager) or not is_instance_valid(game_manager.replay_recorder):
		return
	var result: Error = game_manager.replay_recorder.delete_replay(file_name)
	_open_page("Повторы")
	if result != OK:
		_add_text("Не удалось удалить файл: %s" % error_string(result))

func _format_replay_time(seconds: float) -> String:
	var total := maxi(0, int(seconds))
	return "%02d:%02d" % [total / 60, total % 60]


func _build_reports_page() -> void:
	_add_heading("ЦЕНТР ЖАЛОБ")
	_add_text("Жалобы сохраняются только на этом устройстве и не отправляются модераторам. Для реальной модерации нужен сервер.")
	var reported_name := LineEdit.new()
	reported_name.placeholder_text = "Позывной игрока"
	content_box.add_child(reported_name)
	var category := OptionButton.new()
	for item in ["Оскорбления в чате", "Неспортивное поведение", "Подозрение на нечестную игру", "Неподходящий никнейм", "Другое"]:
		category.add_item(item)
	content_box.add_child(category)
	var details := TextEdit.new()
	details.placeholder_text = "Описание ситуации (не более 500 символов)"
	details.custom_minimum_size.y = 90
	content_box.add_child(details)
	_add_action("СОХРАНИТЬ ЧЕРНОВИК ЖАЛОБЫ", func():
		var nick := reported_name.text.strip_edges()
		if nick.is_empty() or details.text.strip_edges().is_empty():
			_add_text("Укажите позывной и описание.")
			return
		var reports: Array = local_data.get_value("reports", "drafts", [])
		reports.append({"player": nick, "category": category.get_item_text(category.selected), "details": details.text.strip_edges().substr(0, 500), "created": Time.get_datetime_string_from_system()})
		local_data.set_value("reports", "drafts", reports)
		_save_local_data()
		_open_page("Жалобы")
	)
	var saved: Array = local_data.get_value("reports", "drafts", [])
	_add_heading("СОХРАНЁННЫЕ ЧЕРНОВИКИ: %d" % saved.size())
	for report in saved:
		if report is Dictionary:
			_add_text("%s • %s • %s" % [str(report.get("player", "")), str(report.get("category", "")), str(report.get("created", ""))])
	_add_action("ОЧИСТИТЬ ЧЕРНОВИКИ", func():
		local_data.set_value("reports", "drafts", [])
		_save_local_data()
		_open_page("Жалобы")
	)

func _build_notifications_page() -> void:
	_add_heading("УВЕДОМЛЕНИЯ")
	_add_text("Локальные настройки уведомлений интерфейса. Push-уведомления и серверные события пока не подключены.")
	for item in [["Награды и задания", "rewards"], ["Сезонные события", "events"], ["Системные сообщения", "system"]]:
		var toggle := CheckButton.new()
		toggle.text = str(item[0])
		toggle.button_pressed = bool(local_data.get_value("notifications", str(item[1]), true))
		content_box.add_child(toggle)
		var key := str(item[1])
		toggle.toggled.connect(func(value: bool):
			local_data.set_value("notifications", key, value)
			_save_local_data()
		)
	_add_action("ВКЛЮЧИТЬ ВСЕ", func():
		for key in ["rewards", "events", "system"]:
			local_data.set_value("notifications", key, true)
		_save_local_data()
		_open_page("Уведомления")
	)
	_add_action("ОТКЛЮЧИТЬ ВСЕ", func():
		for key in ["rewards", "events", "system"]:
			local_data.set_value("notifications", key, false)
		_save_local_data()
		_open_page("Уведомления")
	)
