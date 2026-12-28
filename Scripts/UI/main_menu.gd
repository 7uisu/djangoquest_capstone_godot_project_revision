# main_menu.gd — Main menu with Continue, New Game, Learning, and Challenge modes
extends Control

var ChallengePickerUI = preload("res://Scenes/Games/challenge_picker_ui.tscn")
var EnrollPopupScene = preload("res://Scenes/UI/enroll_popup.tscn")
var ChallengeTestBrowserScene = preload("res://Scenes/UI/challenge_test_browser.tscn")
var _loading_overlay = null
var _settings_overlay: Control = null
var _dev_overlay: Control = null
var _dev_button: Button = null
var _dev_unlock_sequence_index: int = 0
var _dev_unlock_last_key_time_msec: int = 0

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
	_setup_junior_dev_mode_ui()

	# ── Set up Continue button ────────────────────────────────────────
	var sm = get_node_or_null("/root/SaveManager")
	if sm:
		if not sm.cloud_sync_status_changed.is_connected(_on_cloud_sync_status_changed):
			sm.cloud_sync_status_changed.connect(_on_cloud_sync_status_changed)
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
	_update_account_status_label(ApiManager.is_logged_in())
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
		var sm = get_node_or_null("/root/SaveManager")
		var pending = sm and sm.has_method("has_pending_cloud_sync") and sm.has_pending_cloud_sync()
		var has_cloud_save = sm and sm.has_method("has_confirmed_cloud_save") and sm.has_confirmed_cloud_save()
		var sync_summary = "progress waiting to sync" if pending else ("server save confirmed" if has_cloud_save else "cloud save status not confirmed")
		account_status_label.text = "Signed in as %s | %s" % [username, sync_summary]
		account_status_label.add_theme_color_override("font_color", Color(1.0, 0.78, 0.4) if pending else Color(0.62, 0.92, 0.72))
	else:
		account_status_label.text = "Guest mode | saves stay on this laptop"
		account_status_label.add_theme_color_override("font_color", Color(0.72, 0.76, 0.88))

func _on_cloud_sync_status_changed(_pending: bool) -> void:
	_update_account_status_label(ApiManager.is_logged_in())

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
	var cd = get_node_or_null("/root/CharacterData")
	if cd:
		cd.junior_dev_mode_active = false
	var sm = get_node_or_null("/root/SaveManager")
	if sm:
		sm.load_game()

func _on_story_pressed():
	var cd = get_node_or_null("/root/CharacterData")
	if cd:
		cd.junior_dev_mode_active = false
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

var _junior_dev_button: Button = null

func _setup_junior_dev_mode_ui() -> void:
	var sm = get_node_or_null("/root/SaveManager")
	if sm and sm.has_method("load_junior_dev_meta"):
		sm.load_junior_dev_meta()
	var cd = get_node_or_null("/root/CharacterData")
	if not cd:
		return

	var vbox := get_node_or_null("MenuScroll/MenuCenter/VBoxContainer")
	var mode_box := get_node_or_null("MenuScroll/MenuCenter/VBoxContainer/ModeButtons")
	if vbox and not _junior_dev_button:
		_junior_dev_button = Button.new()
		_junior_dev_button.name = "JuniorDevModeButton"
		_junior_dev_button.text = "Junior Web Dev Gamemode"
		_junior_dev_button.custom_minimum_size = Vector2(320, 40)
		_junior_dev_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		if challenge_button:
			var f = challenge_button.get_theme_font("font")
			if f:
				_junior_dev_button.add_theme_font_override("font", f)
			_junior_dev_button.add_theme_font_size_override("font_size", challenge_button.get_theme_font_size("font_size"))
		var st := StyleBoxFlat.new()
		st.bg_color = Color(0.11, 0.28, 0.22, 0.96)
		st.border_color = Color(0.32, 0.85, 0.56, 0.95)
		st.set_border_width_all(2)
		st.set_corner_radius_all(8)
		_junior_dev_button.add_theme_stylebox_override("normal", st)
		var hv := st.duplicate()
		hv.bg_color = Color(0.16, 0.38, 0.30, 1.0)
		_junior_dev_button.add_theme_stylebox_override("hover", hv)
		_junior_dev_button.add_theme_color_override("font_color", Color(0.90, 1.0, 0.94))
		_junior_dev_button.pressed.connect(_on_junior_dev_pressed)
		vbox.add_child(_junior_dev_button)
		if mode_box:
			vbox.move_child(_junior_dev_button, mode_box.get_index() + 1)

	var unlocked := bool(cd.get("junior_dev_mode_unlocked"))
	var popup_seen := bool(cd.get("junior_dev_unlock_popup_seen"))
	if _junior_dev_button:
		_junior_dev_button.visible = unlocked and popup_seen
	if unlocked and not popup_seen:
		call_deferred("_show_junior_dev_unlock_popup")

func _show_junior_dev_unlock_popup() -> void:
	var overlay := CanvasLayer.new()
	overlay.layer = 120
	add_child(overlay)

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(dim)

	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.offset_left = -250
	panel.offset_right = 250
	panel.offset_top = -125
	panel.offset_bottom = 125
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.06, 0.09, 0.16, 0.98)
	st.border_color = Color(0.32, 0.85, 0.56, 0.98)
	st.set_border_width_all(2)
	st.set_corner_radius_all(12)
	st.set_content_margin_all(22)
	panel.add_theme_stylebox_override("panel", st)
	overlay.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	panel.add_child(vb)

	var title := Label.new()
	title.text = "🎉 STORY MODE COMPLETE!"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color(0.45, 0.95, 0.68))
	vb.add_child(title)

	var body := Label.new()
	body.text = "Congratulations for finishing Story Mode!\nYou unlocked the Junior Web Dev Gamemode.\n\nYour credits have been reset for your new career at DJQ Corp."
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_size_override("font_size", 14)
	body.add_theme_color_override("font_color", Color(0.92, 0.96, 1.0))
	vb.add_child(body)

	var ok_btn := Button.new()
	ok_btn.text = "Awesome!"
	ok_btn.custom_minimum_size = Vector2(150, 38)
	ok_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ok_btn.pressed.connect(func():
		var cd = get_node_or_null("/root/CharacterData")
		if cd:
			cd.junior_dev_unlock_popup_seen = true
		var sm = get_node_or_null("/root/SaveManager")
		if sm and sm.has_method("save_junior_dev_state"):
			sm.save_junior_dev_state()
		if _junior_dev_button:
			_junior_dev_button.visible = true
		overlay.queue_free()
	)
	vb.add_child(ok_btn)

func _on_junior_dev_pressed() -> void:
	var sm = get_node_or_null("/root/SaveManager")
	if sm and sm.has_method("load_junior_dev_session"):
		sm.load_junior_dev_session()
	var target := "res://Scenes/End Game Office/office_floor_ground.tscn"
	var st := get_node_or_null("/root/SceneTransition")
	if st and st.has_method("transition_to_scene"):
		st.transition_to_scene(target, Vector2.ZERO, "none", 0.5, 0.5)
	else:
		get_tree().change_scene_to_file(target)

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
		_dev_unlock_sequence_index = 0
		return
	if not (event is InputEventKey):
		return
	var key_event := event as InputEventKey
	if not key_event.pressed or key_event.echo:
		return
	if not key_event.ctrl_pressed or not key_event.shift_pressed or key_event.alt_pressed:
		_dev_unlock_sequence_index = 0
		return

	var now_msec := Time.get_ticks_msec()
	if now_msec - _dev_unlock_last_key_time_msec > 3000:
		_dev_unlock_sequence_index = 0
	_dev_unlock_last_key_time_msec = now_msec

	var expected_keys := [KEY_D, KEY_J, KEY_Q]
	if key_event.keycode != expected_keys[_dev_unlock_sequence_index]:
		_dev_unlock_sequence_index = 1 if key_event.keycode == KEY_D else 0
		return

	_dev_unlock_sequence_index += 1
	if _dev_unlock_sequence_index < expected_keys.size():
		return
	_dev_unlock_sequence_index = 0

	var cd := get_node_or_null("/root/CharacterData")
	if cd:
		cd.dev_mode_unlocked = not cd.dev_mode_unlocked
		if _dev_button:
			_dev_button.visible = cd.dev_mode_unlocked
	elif _dev_button:
		_dev_button.visible = not _dev_button.visible
	get_viewport().set_input_as_handled()


func _create_dev_mode_button() -> void:
	var vbox := get_node_or_null("MenuScroll/MenuCenter/VBoxContainer")
	if not vbox:
		return
	var pixel_font = preload("res://Textures/Fonts/Pixelify_Sans/PixelifySans-VariableFont_wght.ttf")
	_dev_button = Button.new()
	_dev_button.name = "DevModeButton"
	_dev_button.text = "🛠 Developer Mode"
	_dev_button.custom_minimum_size = Vector2(320, 36)
	_dev_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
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
	vbox.add_child(_dev_button)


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
	sub.text = "ON skips the labeled content on your next visit. Hold Ctrl + Shift, then tap D, J, Q to unlock."
	sub.add_theme_font_override("font", pixel_font)
	sub.add_theme_font_size_override("font_size", 12)
	sub.add_theme_color_override("font_color", Color(0.65, 0.74, 0.88))
	vbox.add_child(sub)

	var test_code_btn := Button.new()
	test_code_btn.name = "TestAllCodeButton"
	test_code_btn.text = "Test All Story & Endgame Code"
	test_code_btn.custom_minimum_size = Vector2(0, 36)
	style_action.call(test_code_btn, Color(0.10, 0.22, 0.30, 0.98), Color(0.30, 0.72, 0.90, 0.92), Color(0.82, 0.94, 1.0))
	test_code_btn.pressed.connect(_open_challenge_test_browser)
	vbox.add_child(test_code_btn)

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
		{ "key": "prof_markup", "label": "Ch 2 • Skip Prof. Markup Course" },
		{ "key": "prof_syntax", "label": "Ch 2 • Skip Prof. Syntax Course" },
		{ "key": "prof_view", "label": "Ch 2 • Skip Prof. View Course" },
		{ "key": "prof_query", "label": "Ch 2 • Skip Prof. Query Course" },
		{ "key": "prof_auth", "label": "Ch 2 • Skip Prof. Auth Course" },
		{ "key": "prof_token", "label": "Ch 2 • Skip Prof. Token Course" },
		{ "key": "prof_rest", "label": "Ch 2 • Skip Prof. REST Course" },
		{ "key": "student_quiz", "label": "Ch 2 • 5-Student Sequences" },
		{ "key": "thesis_panel", "label": "Ch 2 • Thesis Defense Panelists" },
		{ "key": "college_all", "label": "Ch 2 • Skip All College Map Flags" },
		{ "key": "dev_allow_items_prof", "label": "Items • Allow in Professors" },
		{ "key": "dev_allow_items_panelist", "label": "Items • Allow in Thesis Panelists" },
	]

	var toggle_buttons: Array = []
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
		_style_dev_toggle(t_btn, cd.is_dev_skip(k))
		t_btn.pressed.connect(_on_dev_skip_toggle_pressed.bind(k, t_btn))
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
			_style_dev_toggle(tb["btn"], false)
	)
	footer.add_child(all_off)

	var all_on := Button.new()
	all_on.text = "All ON"
	all_on.custom_minimum_size = Vector2(82, 32)
	style_action.call(all_on, Color(0.12, 0.28, 0.18, 0.96), Color(0.35, 0.82, 0.52, 0.9), Color(0.78, 0.98, 0.84))
	all_on.pressed.connect(func():
		for tb in toggle_buttons:
			cd.dev_skips[tb["key"]] = true
			_style_dev_toggle(tb["btn"], true)
	)
	footer.add_child(all_on)


func _open_challenge_test_browser() -> void:
	var browser := ChallengeTestBrowserScene.instantiate()
	add_child(browser)


func _on_dev_skip_toggle_pressed(skip_key: String, toggle_button: Button) -> void:
	var cd := get_node_or_null("/root/CharacterData")
	if not cd:
		return
	var enabled: bool = not cd.is_dev_skip(skip_key)
	cd.dev_skips[skip_key] = enabled
	_style_dev_toggle(toggle_button, enabled)


func _style_dev_toggle(toggle_button: Button, enabled: bool) -> void:
	toggle_button.text = "ON" if enabled else "OFF"
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.12, 0.34, 0.2, 0.98) if enabled else Color(0.22, 0.12, 0.14, 0.96)
	style.border_color = Color(0.35, 0.88, 0.52, 1.0) if enabled else Color(0.75, 0.34, 0.38, 0.9)
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(4)
	toggle_button.add_theme_stylebox_override("normal", style)
	toggle_button.add_theme_stylebox_override("hover", style)
	toggle_button.add_theme_color_override("font_color", Color(0.75, 0.98, 0.82) if enabled else Color(0.98, 0.72, 0.74))
