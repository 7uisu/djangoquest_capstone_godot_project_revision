# main_menu.gd — Main menu with Continue, New Game, Learning, and Challenge modes
extends Control

var ChallengePickerUI = preload("res://Scenes/Games/challenge_picker_ui.tscn")
var EnrollPopupScene = preload("res://Scenes/UI/enroll_popup.tscn")
var _loading_overlay = null
var _settings_overlay: Control = null
var _dev_overlay: Control = null
var _dev_button: Button = null

@onready var continue_button: Button = $MenuScroll/MenuCenter/VBoxContainer/PrimaryButtons/ContinueButton
@onready var story_button: Button = $MenuScroll/MenuCenter/VBoxContainer/PrimaryButtons/StoryButton
@onready var learning_button: Button = $MenuScroll/MenuCenter/VBoxContainer/ModeButtons/LearningButton
@onready var challenge_button: Button = $MenuScroll/MenuCenter/VBoxContainer/ModeButtons/ChallengeButton
@onready var quit_button: Button = $MenuScroll/MenuCenter/VBoxContainer/FooterButtons/QuitButton
@onready var settings_button: Button = $MenuScroll/MenuCenter/VBoxContainer/FooterButtons/SettingsButton

@onready var account_status_label: Label = $ProfileCorner/ProfileVBox/AccountStatusLabel
@onready var logout_button: Button = $ProfileCorner/ProfileVBox/SessionButtons/LogoutButton
@onready var login_button: Button = $ProfileCorner/ProfileVBox/SessionButtons/LoginButton

@onready var enroll_button: Button = $EnrollCorner/AccountButtons/EnrollButton
@onready var unenroll_button: Button = $EnrollCorner/AccountButtons/UnenrollButton

@onready var testing_button: Button = $TestingButton

func _ready():
	continue_button.pressed.connect(_on_continue_pressed)
	story_button.pressed.connect(_on_story_pressed)
	learning_button.pressed.connect(_on_learning_pressed)
	challenge_button.pressed.connect(_on_challenge_pressed)
	quit_button.pressed.connect(_on_quit_pressed)
	settings_button.pressed.connect(_on_settings_pressed)
	testing_button.pressed.connect(_on_testing_pressed)
	enroll_button.pressed.connect(_on_enroll_pressed)
	unenroll_button.pressed.connect(_on_unenroll_pressed)
	logout_button.pressed.connect(_on_logout_pressed)
	login_button.pressed.connect(_on_login_pressed)
	
	ApiManager.unenroll_completed.connect(_on_unenroll_completed)

	# Show enroll and logout buttons only if logged in
	var is_logged_in = ApiManager.is_logged_in()
	enroll_button.visible = is_logged_in
	unenroll_button.visible = is_logged_in
	logout_button.visible = is_logged_in
	
	# Show login button only if NOT logged in
	login_button.visible = not is_logged_in
	login_button.text = "Login to Account"
	logout_button.text = "Logout / Switch Account"
	_update_account_status_label(is_logged_in)

	# Enable learning mode now that it's implemented
	learning_button.disabled = false
	# Enable challenge mode
	challenge_button.disabled = false

	_create_dev_mode_button()
	_build_settings_popup()

	# ── Set up Continue button ────────────────────────────────────────
	var sm = get_node_or_null("/root/SaveManager")
	if sm:
		# Check for cloud save (async) if logged in
		if is_logged_in:
			continue_button.text = "Checking Account Save..."
			continue_button.disabled = true
			_show_loading("Checking account save...")
			sm.cloud_save_checked.connect(_on_cloud_save_checked, CONNECT_ONE_SHOT)
			sm.check_cloud_save()
		else:
			# Guest — just check local save
			if sm.has_save():
				continue_button.disabled = false
				var summary = sm.get_save_summary()
				if summary.has("player_name"):
					continue_button.text = "Continue Guest: %s" % summary["player_name"]
				else:
					continue_button.text = "Continue Guest Save"
			else:
				continue_button.disabled = true
				continue_button.text = "No Guest Save Found"
	else:
		continue_button.disabled = true
		continue_button.text = "Save System Unavailable"

func _on_cloud_save_checked(_has_cloud: bool):
	_hide_loading()
	var sm = get_node_or_null("/root/SaveManager")
	if sm and sm.has_save():
		continue_button.disabled = false
		var summary = sm.get_save_summary()
		if summary.has("player_name"):
			continue_button.text = "Continue Account: %s" % summary["player_name"]
		else:
			continue_button.text = "Continue Account Save"
	else:
		continue_button.disabled = true
		continue_button.text = "No Account Save Found"

func _update_account_status_label(is_logged_in: bool) -> void:
	if is_logged_in:
		var username = ApiManager.get_username()
		if username == "":
			username = "account"
		account_status_label.text = "Signed in as %s | saves sync online" % username
		account_status_label.add_theme_color_override("font_color", Color(0.62, 0.92, 0.72))
	else:
		account_status_label.text = "Guest mode | saves stay on this laptop"
		account_status_label.add_theme_color_override("font_color", Color(0.72, 0.76, 0.88))

func _show_loading(message: String) -> void:
	if _loading_overlay and is_instance_valid(_loading_overlay):
		if _loading_overlay.has_method("set_subtitle"):
			_loading_overlay.set_subtitle(message)
		return
	var LoadingOverlay = load("res://Scripts/UI/loading_overlay.gd")
	if LoadingOverlay:
		_loading_overlay = LoadingOverlay.create(get_tree(), message)

func _hide_loading() -> void:
	if _loading_overlay and is_instance_valid(_loading_overlay):
		_loading_overlay.dismiss()
	_loading_overlay = null

func _on_continue_pressed():
	var sm = get_node_or_null("/root/SaveManager")
	if sm:
		sm.load_game()

func _on_story_pressed():
	var sm = get_node_or_null("/root/SaveManager")
	if sm and sm.has_save():
		CustomConfirm.prompt(
			"New Game",
			"Starting a new game will overwrite your current save. Continue?",
			func():
				sm.delete_save()
				sm.prepare_new_game_session_data()
				get_tree().change_scene_to_file("res://Scenes/UI/gender_select.tscn")
		)
	else:
		if sm:
			sm.prepare_new_game_session_data()
		get_tree().change_scene_to_file("res://Scenes/UI/gender_select.tscn")

func _on_learning_pressed():
	get_tree().change_scene_to_file("res://Scenes/UI/learning_mode.tscn")

func _on_challenge_pressed():
	# Open challenge picker UI
	var challenge_picker = ChallengePickerUI.instantiate()
	add_child(challenge_picker)

func _on_quit_pressed():
	CustomConfirm.prompt(
		"Quit Game", 
		"Are you sure you want to quit?", 
		func(): get_tree().quit()
	)

func _on_settings_pressed() -> void:
	if _settings_overlay:
		_settings_overlay.visible = true

func _on_testing_pressed():
	get_tree().change_scene_to_file("res://Scenes/Ch3/Shop and NPC Testing/main_office_3_floor_map_testing_shop_and_npc_challenges.tscn")

func _on_enroll_pressed():
	var popup = EnrollPopupScene.instantiate()
	add_child(popup)

func _on_unenroll_pressed():
	unenroll_button.text = "Unenrolling..."
	unenroll_button.disabled = true
	ApiManager.unenroll_from_class()

func _on_unenroll_completed(success: bool, message: String):
	unenroll_button.text = message
	await get_tree().create_timer(3.0).timeout
	unenroll_button.text = "Unenroll from Class"
	unenroll_button.disabled = false

func _on_logout_pressed():
	# Clear account save on logout, keep guest save
	var sm = get_node_or_null("/root/SaveManager")
	if sm:
		sm.clear_account_save()
	ApiManager.logout()
	get_tree().change_scene_to_file("res://Scenes/UI/login_screen.tscn")

func _on_login_pressed():
	get_tree().change_scene_to_file("res://Scenes/UI/login_screen.tscn")

func _build_settings_popup() -> void:
	if _settings_overlay:
		return

	_settings_overlay = Control.new()
	_settings_overlay.name = "SettingsOverlay"
	_settings_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_settings_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_settings_overlay.visible = false
	add_child(_settings_overlay)

	var dimmer = ColorRect.new()
	dimmer.color = Color(0.0, 0.0, 0.0, 0.68)
	dimmer.set_anchors_preset(Control.PRESET_FULL_RECT)
	dimmer.mouse_filter = Control.MOUSE_FILTER_STOP
	_settings_overlay.add_child(dimmer)

	var center = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_settings_overlay.add_child(center)

	var panel = PanelContainer.new()
	panel.custom_minimum_size = Vector2(430, 0)
	var panel_style = StyleBoxFlat.new()
	panel_style.bg_color = Color(0.055, 0.08, 0.145, 0.97)
	panel_style.border_color = Color(0.34, 0.52, 0.88, 0.92)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(12)
	panel_style.shadow_color = Color(0, 0, 0, 0.48)
	panel_style.shadow_size = 16
	panel_style.shadow_offset = Vector2(0, 8)
	panel_style.set_content_margin_all(20)
	panel.add_theme_stylebox_override("panel", panel_style)
	center.add_child(panel)

	var pixel_font = preload("res://Textures/Fonts/Pixelify_Sans/PixelifySans-VariableFont_wght.ttf")

	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	panel.add_child(vbox)

	var header_row = HBoxContainer.new()
	header_row.add_theme_constant_override("separation", 8)
	vbox.add_child(header_row)

	var title = Label.new()
	title.text = "⚙  Audio Settings"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_override("font", pixel_font)
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color(0.88, 0.93, 1.0))
	header_row.add_child(title)

	var x_btn = Button.new()
	x_btn.text = "✕"
	x_btn.custom_minimum_size = Vector2(32, 30)
	x_btn.add_theme_font_override("font", pixel_font)
	x_btn.add_theme_font_size_override("font_size", 13)
	var x_style = StyleBoxFlat.new()
	x_style.bg_color = Color(0.12, 0.15, 0.24, 0.95)
	x_style.border_color = Color(0.32, 0.44, 0.72, 0.8)
	x_style.set_border_width_all(1)
	x_style.set_corner_radius_all(6)
	x_btn.add_theme_stylebox_override("normal", x_style)
	x_btn.pressed.connect(func(): _settings_overlay.visible = false)
	header_row.add_child(x_btn)

	var subtitle = Label.new()
	subtitle.text = "Adjust background music and sound effects separately."
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle.add_theme_font_override("font", pixel_font)
	subtitle.add_theme_font_size_override("font_size", 12)
	subtitle.add_theme_color_override("font_color", Color(0.64, 0.72, 0.86))
	vbox.add_child(subtitle)

	var audio_manager = _get_audio_manager()
	var music_volume = 0.75
	var sfx_volume = 0.85
	if audio_manager:
		music_volume = audio_manager.get_music_volume()
		sfx_volume = audio_manager.get_sfx_volume()

	_add_volume_row(vbox, "🎵  Background Music", music_volume, _on_music_volume_changed)
	_add_volume_row(vbox, "🔊  Sound Effects", sfx_volume, _on_sfx_volume_changed)

	var close_button = Button.new()
	close_button.text = "Done"
	close_button.custom_minimum_size = Vector2(0, 38)
	close_button.add_theme_font_override("font", pixel_font)
	close_button.add_theme_font_size_override("font_size", 14)
	var btn_style = StyleBoxFlat.new()
	btn_style.bg_color = Color(0.16, 0.34, 0.64, 0.98)
	btn_style.border_color = Color(0.45, 0.66, 0.98, 1.0)
	btn_style.set_border_width_all(1)
	btn_style.set_corner_radius_all(8)
	var btn_hover = btn_style.duplicate()
	btn_hover.bg_color = Color(0.22, 0.44, 0.78, 1.0)
	close_button.add_theme_stylebox_override("normal", btn_style)
	close_button.add_theme_stylebox_override("hover", btn_hover)
	close_button.add_theme_color_override("font_color", Color(0.95, 0.98, 1.0))
	close_button.pressed.connect(func(): _settings_overlay.visible = false)
	vbox.add_child(close_button)

func _add_volume_row(parent: VBoxContainer, label_text: String, current_value: float, changed_handler: Callable) -> void:
	var pixel_font = preload("res://Textures/Fonts/Pixelify_Sans/PixelifySans-VariableFont_wght.ttf")
	var card = PanelContainer.new()
	var card_style = StyleBoxFlat.new()
	card_style.bg_color = Color(0.09, 0.13, 0.22, 0.92)
	card_style.border_color = Color(0.24, 0.36, 0.6, 0.72)
	card_style.set_border_width_all(1)
	card_style.set_corner_radius_all(8)
	card_style.set_content_margin_all(12)
	card.add_theme_stylebox_override("panel", card_style)
	parent.add_child(card)

	var block = VBoxContainer.new()
	block.add_theme_constant_override("separation", 8)
	card.add_child(block)

	var heading = Label.new()
	heading.text = label_text
	heading.add_theme_font_override("font", pixel_font)
	heading.add_theme_font_size_override("font_size", 13)
	heading.add_theme_color_override("font_color", Color(0.88, 0.92, 0.99))
	block.add_child(heading)

	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	block.add_child(row)

	var slider = HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 100.0
	slider.step = 1.0
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.value = roundi(current_value * 100.0)
	var rail = StyleBoxFlat.new()
	rail.bg_color = Color(0.16, 0.21, 0.34, 1.0)
	rail.set_corner_radius_all(4)
	rail.content_margin_top = 4
	rail.content_margin_bottom = 4
	var fill = StyleBoxFlat.new()
	fill.bg_color = Color(0.35, 0.6, 0.96, 1.0)
	fill.set_corner_radius_all(4)
	slider.add_theme_stylebox_override("slider", rail)
	slider.add_theme_stylebox_override("grabber_area", fill)
	slider.add_theme_stylebox_override("grabber_area_highlight", fill)
	row.add_child(slider)

	var value_label = Label.new()
	value_label.custom_minimum_size = Vector2(46, 0)
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value_label.text = "%d%%" % int(slider.value)
	value_label.add_theme_font_override("font", pixel_font)
	value_label.add_theme_font_size_override("font_size", 12)
	value_label.add_theme_color_override("font_color", Color(0.66, 0.82, 1.0))
	row.add_child(value_label)

	slider.value_changed.connect(changed_handler.bind(value_label))

func _on_music_volume_changed(value: float, value_label: Label) -> void:
	value_label.text = "%d%%" % int(round(value))
	var audio_manager = _get_audio_manager()
	if audio_manager:
		audio_manager.set_music_volume(value / 100.0)

func _on_sfx_volume_changed(value: float, value_label: Label) -> void:
	value_label.text = "%d%%" % int(round(value))
	var audio_manager = _get_audio_manager()
	if audio_manager:
		audio_manager.set_sfx_volume(value / 100.0)

func _get_audio_manager() -> Node:
	return get_node_or_null("/root/AudioManager")


# ── Secret Developer Mode (Ctrl + Shift + D + J + Q) ──────────────────────────

func _input(event: InputEvent) -> void:
	if not visible or get_tree().current_scene != self:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.ctrl_pressed and event.shift_pressed and not event.alt_pressed and event.keycode in [KEY_D, KEY_J, KEY_Q]:
			if Input.is_key_pressed(KEY_D) and Input.is_key_pressed(KEY_J) and Input.is_key_pressed(KEY_Q):
				var cd := get_node_or_null("/root/CharacterData")
				if cd:
					cd.dev_mode_unlocked = not cd.dev_mode_unlocked
					if _dev_button:
						_dev_button.visible = cd.dev_mode_unlocked
				elif _dev_button:
					_dev_button.visible = not _dev_button.visible
				get_viewport().set_input_as_handled()


func _create_dev_mode_button() -> void:
	var footer := get_node_or_null("MenuScroll/MenuCenter/VBoxContainer/FooterButtons")
	if not footer:
		return
	var pixel_font = preload("res://Textures/Fonts/Pixelify_Sans/PixelifySans-VariableFont_wght.ttf")
	_dev_button = Button.new()
	_dev_button.name = "DevModeButton"
	_dev_button.text = "🛠 Developer Mode"
	_dev_button.custom_minimum_size = Vector2(165, 36)
	_dev_button.add_theme_font_override("font", pixel_font)
	_dev_button.add_theme_font_size_override("font_size", 13)
	_dev_button.add_theme_color_override("font_color", Color(0.98, 0.85, 0.45))

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.18, 0.14, 0.06, 0.95)
	style.border_color = Color(0.88, 0.68, 0.25, 0.9)
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(8)
	var hover := style.duplicate()
	hover.bg_color = Color(0.28, 0.21, 0.08, 1.0)
	_dev_button.add_theme_stylebox_override("normal", style)
	_dev_button.add_theme_stylebox_override("hover", hover)

	var cd := get_node_or_null("/root/CharacterData")
	_dev_button.visible = bool(cd and cd.dev_mode_unlocked)
	_dev_button.pressed.connect(_open_dev_mode_overlay)
	footer.add_child(_dev_button)


func _open_dev_mode_overlay() -> void:
	if _dev_overlay and is_instance_valid(_dev_overlay):
		_dev_overlay.visible = true
		return
	var cd := get_node_or_null("/root/CharacterData")
	if not cd:
		return

	var pixel_font = preload("res://Textures/Fonts/Pixelify_Sans/PixelifySans-VariableFont_wght.ttf")
	_dev_overlay = Control.new()
	_dev_overlay.name = "DevModeOverlay"
	_dev_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dev_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_dev_overlay)

	var backdrop := ColorRect.new()
	backdrop.color = Color(0, 0, 0, 0.65)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dev_overlay.add_child(backdrop)

	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.offset_left = -280
	panel.offset_right = 280
	panel.offset_top = -245
	panel.offset_bottom = 245
	var p_style := StyleBoxFlat.new()
	p_style.bg_color = Color(0.055, 0.08, 0.145, 0.98)
	p_style.border_color = Color(0.88, 0.68, 0.25, 0.92)
	p_style.set_border_width_all(2)
	p_style.set_corner_radius_all(12)
	p_style.set_content_margin_all(18)
	panel.add_theme_stylebox_override("panel", p_style)
	_dev_overlay.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)

	var header := HBoxContainer.new()
	vbox.add_child(header)
	var title := Label.new()
	title.text = "🛠  Developer Mode — Debug Skips"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_override("font", pixel_font)
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", Color(0.98, 0.85, 0.45))
	header.add_child(title)

	var style_action := func(btn: Button, bg: Color, border: Color, txt_col: Color):
		btn.add_theme_font_override("font", pixel_font)
		btn.add_theme_font_size_override("font_size", 12)
		btn.add_theme_color_override("font_color", txt_col)
		var st := StyleBoxFlat.new()
		st.bg_color = bg
		st.border_color = border
		st.set_border_width_all(1)
		st.set_corner_radius_all(6)
		st.set_content_margin_all(6)
		var hv := st.duplicate()
		hv.bg_color = bg.lightened(0.14)
		btn.add_theme_stylebox_override("normal", st)
		btn.add_theme_stylebox_override("hover", hv)

	var close_btn := Button.new()
	close_btn.text = "✕"
	close_btn.custom_minimum_size = Vector2(34, 32)
	style_action.call(close_btn, Color(0.22, 0.11, 0.14, 0.95), Color(0.72, 0.3, 0.35, 0.85), Color(1.0, 0.74, 0.76))
	close_btn.pressed.connect(func():
		_dev_overlay.queue_free()
		_dev_overlay = null
	)
	header.add_child(close_btn)

	var sub := Label.new()
	sub.text = "Toggle any skip ON / OFF (Hotkey: Ctrl + Shift + D + J + Q)"
	sub.add_theme_font_override("font", pixel_font)
	sub.add_theme_font_size_override("font_size", 12)
	sub.add_theme_color_override("font_color", Color(0.65, 0.74, 0.88))
	vbox.add_child(sub)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(scroll)

	var list_box := VBoxContainer.new()
	list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_box.add_theme_constant_override("separation", 6)
	scroll.add_child(list_box)

	var items := [
		{ "key": "shs_quiz", "label": "Ch 1 • SHS Professor Quiz" },
		{ "key": "spaghetti_ide", "label": "Ch 1 • Spaghetti Guy IDE" },
		{ "key": "prof_markup", "label": "Ch 2 • Prof. Markup IDE" },
		{ "key": "prof_syntax", "label": "Ch 2 • Prof. Syntax IDE" },
		{ "key": "prof_view", "label": "Ch 2 • Prof. View IDE" },
		{ "key": "prof_query", "label": "Ch 2 • Prof. Query IDE" },
		{ "key": "prof_auth", "label": "Ch 2 • Prof. Auth IDE" },
		{ "key": "prof_token", "label": "Ch 2 • Prof. Token IDE" },
		{ "key": "prof_rest", "label": "Ch 2 • Prof. REST IDE" },
		{ "key": "student_quiz", "label": "Ch 2 • 5-Student Sequences" },
		{ "key": "thesis_panel", "label": "Ch 2 • Thesis Defense Panelists" },
		{ "key": "college_all", "label": "Ch 2 • Skip All College Map Flags" },
		{ "key": "dev_allow_items", "label": "Items • Allow in Prof / Panelist / Office" },
	]

	var toggle_buttons: Array = []
	var style_toggle := func(btn: Button, is_on: bool):
		btn.text = "ON" if is_on else "OFF"
		var st := StyleBoxFlat.new()
		st.bg_color = Color(0.12, 0.34, 0.2, 0.98) if is_on else Color(0.22, 0.12, 0.14, 0.96)
		st.border_color = Color(0.35, 0.88, 0.52, 1.0) if is_on else Color(0.75, 0.34, 0.38, 0.9)
		st.set_border_width_all(1)
		st.set_corner_radius_all(6)
		st.set_content_margin_all(4)
		btn.add_theme_stylebox_override("normal", st)
		btn.add_theme_stylebox_override("hover", st)
		btn.add_theme_color_override("font_color", Color(0.75, 0.98, 0.82) if is_on else Color(0.98, 0.72, 0.74))

	for item in items:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var lbl := Label.new()
		lbl.text = item["label"]
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_font_override("font", pixel_font)
		lbl.add_theme_font_size_override("font_size", 13)
		lbl.add_theme_color_override("font_color", Color(0.9, 0.94, 1.0))
		row.add_child(lbl)

		var k: String = item["key"]
		var t_btn := Button.new()
		t_btn.custom_minimum_size = Vector2(68, 28)
		t_btn.add_theme_font_override("font", pixel_font)
		t_btn.add_theme_font_size_override("font_size", 12)
		style_toggle.call(t_btn, cd.is_dev_skip(k))
		t_btn.pressed.connect(func():
			var next_val: bool = not cd.is_dev_skip(k)
			cd.dev_skips[k] = next_val
			style_toggle.call(t_btn, next_val)
		)
		row.add_child(t_btn)
		list_box.add_child(row)
		toggle_buttons.append({"key": k, "btn": t_btn})

	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_END
	footer.add_theme_constant_override("separation", 10)
	vbox.add_child(footer)

	var credits_btn := Button.new()
	credits_btn.text = "+100 Credits"
	credits_btn.custom_minimum_size = Vector2(118, 32)
	style_action.call(credits_btn, Color(0.14, 0.22, 0.12, 0.96), Color(0.38, 0.75, 0.45, 0.88), Color(0.78, 0.96, 0.82))
	credits_btn.pressed.connect(func():
		cd.credits += 100
		credits_btn.text = "+100 (Total: %d)" % cd.credits
	)
	footer.add_child(credits_btn)

	var tut_btn := Button.new()
	tut_btn.text = "Reset Tutorials"
	tut_btn.custom_minimum_size = Vector2(126, 32)
	style_action.call(tut_btn, Color(0.11, 0.16, 0.28, 0.96), Color(0.36, 0.56, 0.9, 0.88), Color(0.86, 0.93, 1.0))
	tut_btn.pressed.connect(func():
		cd.has_seen_tutorial = false
		cd.has_seen_ide_tutorial = false
		cd.has_seen_college_sis_tutorial = false
		cd.has_seen_shop_tutorial = false
		tut_btn.text = "Tutorials Reset ✓"
	)
	footer.add_child(tut_btn)

	var all_off := Button.new()
	all_off.text = "All OFF"
	all_off.custom_minimum_size = Vector2(82, 32)
	style_action.call(all_off, Color(0.22, 0.12, 0.14, 0.96), Color(0.75, 0.34, 0.38, 0.9), Color(0.98, 0.74, 0.76))
	all_off.pressed.connect(func():
		for tb in toggle_buttons:
			cd.dev_skips[tb["key"]] = false
			style_toggle.call(tb["btn"], false)
	)
	footer.add_child(all_off)

	var all_on := Button.new()
	all_on.text = "All ON"
	all_on.custom_minimum_size = Vector2(82, 32)
	style_action.call(all_on, Color(0.12, 0.28, 0.18, 0.96), Color(0.35, 0.82, 0.52, 0.9), Color(0.78, 0.98, 0.84))
	all_on.pressed.connect(func():
		for tb in toggle_buttons:
			cd.dev_skips[tb["key"]] = true
			style_toggle.call(tb["btn"], true)
	)
	footer.add_child(all_on)
