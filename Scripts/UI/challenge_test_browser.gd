extends Control
## Developer-only launcher for checking authored coding challenges without
## advancing or changing Story Mode / Junior Dev save progress.

const CODING_CHALLENGE_SCENE := preload("res://Scenes/Games/coding_challenge_ui.tscn")
const SHIFT_TICKET_DATA := preload("res://Scripts/Ch3/shift_ticket_data.gd")
const DLC_OFFICE_DATA := preload("res://Scripts/Ch3/dlc_office_data.gd")
const PROFESSOR_DATA_PATH := "res://Data/professor_challenges.json"
const SHARED_CHALLENGE_DATA := preload("res://Scripts/Games/shared_checked_challenge_data.gd")
const TEST_STATUS_PATH := "user://challenge_test_status.json"

var _entries: Array[Dictionary] = []
var _test_status: Dictionary = {}
var _category_select: OptionButton
var _search_input: LineEdit
var _entries_list: VBoxContainer
var _status_label: Label
var _pixel_font: Font
var _active_test_layer: CanvasLayer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_load_test_status()
	_collect_challenges()
	_build_ui()
	_refresh_entries()


func _exit_tree() -> void:
	if is_instance_valid(_active_test_layer):
		_active_test_layer.queue_free()


func _collect_challenges() -> void:
	_add_story_chapter_one()
	_add_professor_challenges()
	_add_office_tickets()
	_add_story_incident_checks()
	_add_endgame_challenges()


func _add_challenge(category: String, challenge: Dictionary) -> void:
	var normalized_challenge: Dictionary = SHARED_CHALLENGE_DATA.merge_into(challenge)
	if normalized_challenge.is_empty() or str(normalized_challenge.get("type", "free_type")) not in ["free_type", "terminal"]:
		return
	var expected = normalized_challenge.get("expected_answers", [])
	if expected is Dictionary:
		if expected.is_empty():
			return
	elif expected is Array and expected.is_empty():
		return
	var test_data: Dictionary = normalized_challenge.duplicate(true)
	test_data["skip_intro"] = true
	test_data["dev_test_mode"] = true
	if str(test_data.get("id", "")) == "query_model":
		test_data["validation_mode"] = "server_ast"
	_entries.append({
		"category": category,
		"title": str(test_data.get("title", test_data.get("id", "Untitled challenge"))),
		"subtitle": str(test_data.get("professor", "")),
		"id": str(test_data.get("id", "")),
		"challenge": test_data
	})


func _add_story_chapter_one() -> void:
	var chapter_one_data := FileAccess.get_file_as_string("res://Data/ch1_checked_challenges.json")
	var parsed = JSON.parse_string(chapter_one_data)
	if not parsed is Dictionary:
		push_warning("Developer challenge browser: checked Chapter 1 challenge data is invalid JSON.")
		return
	for challenge_id in ["spag_print", "spag_variable", "spag_print_var"]:
		_add_challenge("Story Mode 繚 Chapter 1", parsed.get(challenge_id, {}))

func _add_professor_challenges() -> void:
	if not FileAccess.file_exists(PROFESSOR_DATA_PATH):
		push_warning("Developer challenge browser: professor challenge data is missing.")
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(PROFESSOR_DATA_PATH))
	if not parsed is Dictionary:
		push_warning("Developer challenge browser: professor challenge data is invalid JSON.")
		return
	# Keep the course progression consistent even if the JSON's dictionary order changes.
	var professor_order := ["markup", "syntax", "view", "query", "token", "auth", "rest"]
	for professor_key in professor_order:
		if not parsed.has(professor_key):
			continue
		var professor_label := "Story Mode · Chapter 2"
		for challenge in parsed[professor_key]:
			if challenge is Dictionary:
				_add_challenge(professor_label, challenge)


func _add_office_tickets() -> void:
	for issue in [101, 151, 152, 153]:
		var path := "res://Resources/office_ticket_%d.tres" % issue
		var ticket = load(path)
		if ticket and ticket.has_method("build_challenge"):
			_add_challenge("Story Mode · Office GetHub", ticket.build_challenge())


func _add_endgame_challenges() -> void:
	for group in [
		{"name": "Endgame · Easy Shift Tickets", "items": SHIFT_TICKET_DATA.EASY_TICKETS},
		{"name": "Endgame · Medium Shift Tickets", "items": SHIFT_TICKET_DATA.MEDIUM_TICKETS},
		{"name": "Endgame · Hard Shift Tickets", "items": SHIFT_TICKET_DATA.HARD_TICKETS}
	]:
		for challenge in group["items"]:
			_add_challenge(group["name"], challenge)

	for incident in SHIFT_TICKET_DATA.FIELD_INCIDENTS:
		_add_challenge("Endgame · Field Incidents", incident.get("challenge", {}))
	for module in DLC_OFFICE_DATA.MODULES:
		_add_challenge("Endgame · Calm Office Modules", module.get("challenge", {}))


func _add_story_incident_checks() -> void:
	_add_challenge("Story Mode · Chapter 12", {
		"id": "story_ch12_migration_command", "title": "Server Room · Apply Pending Migrations",
		"topic": "python", "type": "terminal", "file_name": "terminal.py",
		"code_lines": ["# Staging reports a missing database column.", "# Apply pending migrations:"],
		"expected_answers": ["python manage.py migrate", "python3 manage.py migrate", "py manage.py migrate"],
		"mission_steps": ["Run the Django migration command."],
		"correct_output": "Migrations applied. Server returns 200 OK.",
		"error_output": "Run python manage.py migrate."
	})
	_add_challenge("Story Mode · Chapter 12", {
		"id": "story_ch12_env_secret", "title": "Security Audit · Load the Secret from Environment",
		"topic": "python", "type": "free_type", "file_name": "settings.py",
		"code_lines": ["import os", "", "# Read the rotated AWS key from the environment", ""],
		"expected_answers": ["os.environ.get('AWS_SECRET_KEY')", "os.environ.get(\"AWS_SECRET_KEY\")"],
		"mission_steps": ["Read AWS_SECRET_KEY from the environment."],
		"correct_output": "Secret loaded from environment.",
		"error_output": "Use os.environ.get('AWS_SECRET_KEY')."
	})


func _build_ui() -> void:
	var backdrop := ColorRect.new()
	backdrop.color = Color("#070b10")
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.anchor_left = 0.06
	panel.anchor_top = 0.055
	panel.anchor_right = 0.94
	panel.anchor_bottom = 0.945
	panel.offset_left = 0
	panel.offset_top = 0
	panel.offset_right = 0
	panel.offset_bottom = 0
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("#101720")
	panel_style.border_color = Color("#2b394a")
	panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(10)
	panel_style.set_content_margin_all(18)
	panel.add_theme_stylebox_override("panel", panel_style)
	add_child(panel)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 12)
	panel.add_child(layout)

	var header := HBoxContainer.new()
	layout.add_child(header)
	var title := Label.new()
	title.text = "Coding Challenge Test Lab"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_font(title, 20, Color("#c8d8e8"))
	header.add_child(title)
	var close_btn := Button.new()
	close_btn.text = "Close"
	close_btn.pressed.connect(queue_free)
	header.add_child(close_btn)

	var description := Label.new()
	description.text = "Test a challenge directly. Results are saved here and do not change story progress or rewards."
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_apply_font(description, 13, Color("#94a2b2"))
	layout.add_child(description)

	var filters := HBoxContainer.new()
	filters.add_theme_constant_override("separation", 8)
	layout.add_child(filters)
	_category_select = OptionButton.new()
	_category_select.custom_minimum_size = Vector2(260, 34)
	filters.add_child(_category_select)
	_search_input = LineEdit.new()
	_search_input.placeholder_text = "Search challenge name or ID"
	_search_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	filters.add_child(_search_input)
	_category_select.item_selected.connect(func(_index: int): _refresh_entries())
	_search_input.text_changed.connect(func(_text: String): _refresh_entries())

	var list_panel := PanelContainer.new()
	list_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var list_style := StyleBoxFlat.new()
	list_style.bg_color = Color("#0c1219")
	list_style.set_corner_radius_all(8)
	list_style.set_content_margin_all(10)
	list_panel.add_theme_stylebox_override("panel", list_style)
	layout.add_child(list_panel)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list_panel.add_child(scroll)
	_entries_list = VBoxContainer.new()
	_entries_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_entries_list.add_theme_constant_override("separation", 5)
	scroll.add_child(_entries_list)

	_status_label = Label.new()
	_status_label.text = _get_progress_text()
	_apply_font(_status_label, 12, Color("#9aabba"))
	layout.add_child(_status_label)


func _refresh_entries() -> void:
	if not is_instance_valid(_entries_list):
		return
	for child in _entries_list.get_children():
		child.queue_free()
	var categories := ["All Categories"]
	for entry in _entries:
		var category := str(entry["category"])
		if not categories.has(category):
			categories.append(category)
	if _category_select.item_count == 0:
		for category in categories:
			_category_select.add_item(category)
		_category_select.select(0)
	var selected_category := _category_select.get_item_text(_category_select.selected) if _category_select.item_count > 0 else "All Categories"
	var query := _search_input.text.strip_edges().to_lower()
	var shown := 0
	var previous_category := ""
	for entry in _entries:
		var title := str(entry["title"])
		var id := str(entry["id"])
		var category := str(entry["category"])
		if selected_category != "All Categories" and category != selected_category:
			continue
		var subtitle := str(entry.get("subtitle", ""))
		if not query.is_empty() and query not in (title + " " + id + " " + subtitle + " " + category).to_lower():
			continue
		if selected_category == "All Categories" and category != previous_category:
			var section := Label.new()
			section.text = category
			_apply_font(section, 12, Color("#86a9c6"))
			_entries_list.add_child(section)
		previous_category = category
		shown += 1
		var card := PanelContainer.new()
		var card_style := StyleBoxFlat.new()
		card_style.bg_color = Color("#141d27")
		card_style.border_color = Color("#263443")
		card_style.set_border_width_all(1)
		card_style.set_corner_radius_all(6)
		card_style.set_content_margin(SIDE_LEFT, 10)
		card_style.set_content_margin(SIDE_TOP, 7)
		card_style.set_content_margin(SIDE_RIGHT, 10)
		card_style.set_content_margin(SIDE_BOTTOM, 7)
		card.add_theme_stylebox_override("panel", card_style)
		_entries_list.add_child(card)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		card.add_child(row)
		var text_column := VBoxContainer.new()
		text_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text_column.add_theme_constant_override("separation", 2)
		row.add_child(text_column)
		var label := Label.new()
		var display_title := "%s · %s" % [subtitle, title] if not subtitle.is_empty() else title
		label.text = "%s  ·  %s" % [id, display_title] if not id.is_empty() else display_title
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_apply_font(label, 13, Color("#d3dce5"))
		text_column.add_child(label)
		var status := Label.new()
		status.text = _get_entry_status(entry)
		_apply_font(status, 11, _get_status_color(entry))
		text_column.add_child(status)
		var launch := Button.new()
		launch.text = "Open Test"
		launch.custom_minimum_size = Vector2(98, 32)
		launch.pressed.connect(_launch_challenge.bind(entry))
		row.add_child(launch)
		var checked := CheckBox.new()
		checked.text = "Checked"
		checked.button_pressed = bool(_test_status.get(_entry_key(entry), {}).get("reviewed", false))
		checked.toggled.connect(_on_reviewed_toggled.bind(entry))
		_apply_font(checked, 11, Color("#aebbc9"))
		row.add_child(checked)
	_status_label.text = "%d shown · %s" % [shown, _get_progress_text()]


func _launch_challenge(entry: Dictionary) -> void:
	if is_instance_valid(_active_test_layer):
		return
	var test_layer := CanvasLayer.new()
	test_layer.layer = 80
	get_tree().root.add_child(test_layer)
	_active_test_layer = test_layer
	var challenge_ui := CODING_CHALLENGE_SCENE.instantiate()
	test_layer.add_child(challenge_ui)
	var challenge_data: Dictionary = entry["challenge"].duplicate(true)
	challenge_data["skip_intro"] = true
	challenge_ui.load_challenge(challenge_data)
	challenge_ui.challenge_completed.connect(func(success: bool, challenge_id: String):
		var key := _entry_key(entry)
		var saved: Dictionary = _test_status.get(key, {})
		saved["result"] = "passed" if success else "failed"
		saved["reviewed"] = true
		_test_status[key] = saved
		_save_test_status()
		if is_instance_valid(_status_label):
			_status_label.text = "%s · %s" % ["All good" if success else "Needs fixing", challenge_id]
			_status_label.add_theme_color_override("font_color", _get_status_color({"id": challenge_id, "category": entry["category"]}))
			_refresh_entries()
	)
	challenge_ui.tree_exited.connect(func():
		if is_instance_valid(test_layer):
			test_layer.queue_free()
		_active_test_layer = null
	)
	if challenge_ui.has_method("is_intro_active") and challenge_ui.is_intro_active():
		await challenge_ui.intro_dismissed


func _apply_font(label: Control, size: int, color: Color) -> void:
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)


func _entry_key(entry: Dictionary) -> String:
	return "%s::%s" % [str(entry.get("category", "")), str(entry.get("id", entry.get("title", "")))]


func _get_entry_status(entry: Dictionary) -> String:
	var status: Dictionary = _test_status.get(_entry_key(entry), {})
	match str(status.get("result", "")):
		"passed":
			return "All good"
		"failed":
			return "Needs fixing"
		_:
			return "Not tested"


func _get_status_color(entry: Dictionary) -> Color:
	var status: Dictionary = _test_status.get(_entry_key(entry), {})
	match str(status.get("result", "")):
		"passed":
			return Color("#83b89a")
		"failed":
			return Color("#c98787")
		_:
			return Color("#8997a6")


func _on_reviewed_toggled(checked: bool, entry: Dictionary) -> void:
	var key := _entry_key(entry)
	var status: Dictionary = _test_status.get(key, {})
	status["reviewed"] = checked
	_test_status[key] = status
	_save_test_status()
	_status_label.text = _get_progress_text()


func _get_progress_text() -> String:
	var reviewed := 0
	for entry in _entries:
		if bool(_test_status.get(_entry_key(entry), {}).get("reviewed", false)):
			reviewed += 1
	return "%d / %d challenges checked" % [reviewed, _entries.size()]


func _load_test_status() -> void:
	if not FileAccess.file_exists(TEST_STATUS_PATH):
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(TEST_STATUS_PATH))
	if parsed is Dictionary:
		_test_status = parsed


func _save_test_status() -> void:
	var file := FileAccess.open(TEST_STATUS_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(_test_status, "\t"))
