extends Control
## Developer-only launcher for checking authored coding challenges without
## advancing or changing Story Mode / Junior Dev save progress.

const CODING_CHALLENGE_SCENE := preload("res://Scenes/Games/coding_challenge_ui.tscn")
const SHIFT_TICKET_DATA := preload("res://Scripts/Ch3/shift_ticket_data.gd")
const DLC_OFFICE_DATA := preload("res://Scripts/Ch3/dlc_office_data.gd")
const PROFESSOR_DATA_PATH := "res://Data/professor_challenges.json"
const SHARED_CHALLENGE_DATA := preload("res://Scripts/Games/shared_checked_challenge_data.gd")
const STUDENT_CHALLENGE_DATA := preload("res://Scripts/Ch2/student_challenge_data.gd")
const THESIS_CHALLENGE_DATA := preload("res://Scripts/Ch2/thesis_challenge_data.gd")
const TEST_STATUS_PATH := "user://challenge_test_status.json"
const ACTUAL_LESSON_SCRIPTS := {
	"Professor Markup": "res://Scripts/Ch2/ch2_professor_markup_controller.gd",
	"Professor Syntax": "res://Scripts/Ch2/ch2_professor_syntax_controller.gd",
	"Professor View": "res://Scripts/Ch2/ch2_professor_view_controller.gd",
	"Professor Query": "res://Scripts/Ch2/ch2_professor_query_controller.gd",
	"Professor Token": "res://Scripts/Ch2/ch2_professor_token_controller.gd",
	"Professor Auth": "res://Scripts/Ch2/ch2_professor_auth_controller.gd",
	"Professor REST": "res://Scripts/Ch2/ch2_professor_rest_controller.gd",
	"Spaghetti Guy": "res://Scripts/Ch1/ch1_internet_cafe_controller.gd",
	"SHS Teacher": "res://Scripts/Ch1/ch1_school_controller.gd"
}
const ACTUAL_STORY_SCENES := [
	{"label": "Chapter 1 ? School", "path": "res://Scenes/Ch1/school_map.tscn"},
	{"label": "Chapter 1 ? Internet Cafe", "path": "res://Scenes/Ch1/internet_cafe_map.tscn"},
	{"label": "Chapter 2 ? College", "path": "res://Scenes/Ch2/College Indoor/college_map.tscn"},
	{"label": "Endgame ? Calm Office", "path": "res://Scenes/End Game Office/office_floor_ground.tscn"}
]
const PROFESSOR_LABELS := {
	"markup": "Professor Markup", "syntax": "Professor Syntax", "view": "Professor View",
	"query": "Professor Query", "token": "Professor Token", "auth": "Professor Auth", "rest": "Professor REST"
}
const STUDENT_PROFESSOR_KEYS := ["y1s1", "y1s2", "y2s1", "y2s2", "y3s1", "y3s2", "y3mid"]
const STUDENT_PROFESSOR_LABELS := {
	"y1s1": "Professor Markup", "y1s2": "Professor Syntax", "y2s1": "Professor View",
	"y2s2": "Professor Query", "y3s1": "Professor Token", "y3s2": "Professor Auth", "y3mid": "Professor REST"
}
const PROFESSOR_AVATARS := {
	"Professor Markup": "res://Textures/NPC/College Profs/Male/NPCMaleCollegeProf01.png",
	"Professor Syntax": "res://Textures/NPC/College Profs/Female/NPCFemaleCollegeProf01.png",
	"Professor View": "res://Textures/NPC/College Profs/Male/NPCMaleCollegeProf02.png",
	"Professor Query": "res://Textures/NPC/College Profs/Male/NPCMaleCollegeProf03.png",
	"Professor Token": "res://Textures/NPC/College Profs/Male/NPCMaleCollegeProf04.png",
	"Professor Auth": "res://Textures/NPC/College Profs/Female/NPCFemaleCollegeProf02.png",
	"Professor REST": "res://Textures/NPC/College Profs/Female/NPCFemaleCollegeProf03.png"
}

var _entries: Array[Dictionary] = []
var _test_status: Dictionary = {}
var _category_select: OptionButton
var _search_input: LineEdit
var _entries_list: VBoxContainer
var _status_label: Label
var _pixel_font: Font
var _active_test_layer: CanvasLayer
var _active_actual_lesson: Node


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
	_add_student_sequence_challenges()
	_add_thesis_panelist_challenges()
	_add_office_tickets()
	_add_story_incident_checks()
	_add_endgame_challenges()


func _add_challenge(category: String, challenge: Dictionary, actor_name: String = "") -> void:
	var normalized_challenge: Dictionary = SHARED_CHALLENGE_DATA.merge_into(challenge)
	if normalized_challenge.is_empty() or str(normalized_challenge.get("type", "free_type")) not in ["free_type", "terminal", "debug", "follow_steps", "predict_output"]:
		return
	var expected = normalized_challenge.get("expected_answers", [])
	var has_expected: bool = false
	if expected is Dictionary:
		has_expected = not expected.is_empty()
	elif expected is Array:
		has_expected = not expected.is_empty()
	var options = normalized_challenge.get("options", [])
	if not has_expected and not (options is Array and not options.is_empty()):
		return
	var test_data: Dictionary = normalized_challenge.duplicate(true)
	test_data["skip_intro"] = true
	test_data["dev_test_mode"] = true
	if str(test_data.get("id", "")).is_empty():
		test_data["id"] = _make_stable_id(category, str(test_data.get("title", "challenge")))
	if str(test_data.get("id", "")) == "query_model":
		test_data["validation_mode"] = "server_ast"
	var resolved_actor := actor_name
	if resolved_actor.is_empty():
		resolved_actor = str(test_data.get("professor", test_data.get("mentor_name", test_data.get("reporter_name", ""))))
	if resolved_actor.is_empty():
		if category.contains("Chapter 1"):
			resolved_actor = "Spaghetti Guy"
		elif category.contains("Chapter 12"):
			resolved_actor = "Divino Cinaon"
		elif category.contains("Office GetHub"):
			var issue_number_text := str(test_data.get("id", "")).get_slice("_", 2)
			var issue_path := "res://Resources/office_ticket_%s.tres" % issue_number_text
			var issue_resource = load(issue_path) if ResourceLoader.exists(issue_path) else null
			resolved_actor = str(issue_resource.reporter_name) if issue_resource else "QA Reporter"
		elif category.contains("Field Incidents"):
			resolved_actor = "Office Coworker"
			for incident in SHIFT_TICKET_DATA.FIELD_INCIDENTS:
				var incident_challenge: Dictionary = incident.get("challenge", {})
				if str(incident_challenge.get("id", "")) == str(test_data.get("id", "")):
					resolved_actor = str(incident.get("npc_name", resolved_actor))
					break
		elif category.contains("Calm Office Modules"):
			resolved_actor = "Calm Office Mentor"
			for module in DLC_OFFICE_DATA.MODULES:
				var module_challenge: Dictionary = module.get("challenge", {})
				if str(module_challenge.get("id", "")) == str(test_data.get("id", "")):
					resolved_actor = str(module.get("mentor_name", resolved_actor))
					break
		elif category.contains("Shift Tickets"):
			resolved_actor = "Shift Mentor"
		else:
			resolved_actor = "DjangoQuest NPC"
	_entries.append({
		"category": category,
		"actor": resolved_actor,
		"title": str(test_data.get("title", test_data.get("id", "Untitled challenge"))),
		"subtitle": resolved_actor,
		"id": str(test_data.get("id", "")),
		"challenge": test_data
	})


func _make_stable_id(category: String, title: String) -> String:
	var result := ""
	for character in (category + "_" + title).to_lower():
		if character.is_valid_identifier() or character.is_valid_int():
			result += character
		elif character in [" ", "-", "/", ":"]:
			result += "_"
	return result.trim_suffix("_")


func _add_story_chapter_one() -> void:
	var chapter_one_data := FileAccess.get_file_as_string("res://Data/ch1_checked_challenges.json")
	var parsed = JSON.parse_string(chapter_one_data)
	if not parsed is Dictionary:
		push_warning("Developer challenge browser: checked Chapter 1 challenge data is invalid JSON.")
		return
	for challenge_id in ["spag_print", "spag_variable", "spag_print_var"]:
		_add_challenge("Story Mode �-Chapter 1", parsed.get(challenge_id, {}))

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
		var actor_name: String = PROFESSOR_LABELS.get(professor_key, "Professor")
		for challenge in parsed[professor_key]:
			if challenge is Dictionary:
				_add_challenge(professor_label, challenge, actor_name)


func _add_student_sequence_challenges() -> void:
	for professor_key in STUDENT_PROFESSOR_KEYS:
		var professor_name: String = STUDENT_PROFESSOR_LABELS.get(professor_key, "Professor")
		var student_sets: Array = STUDENT_CHALLENGE_DATA.get_challenges_for_professor(professor_key)
		for student_index in range(student_sets.size()):
			var student_set: Dictionary = student_sets[student_index]
			var questions: Array = student_set.get("questions", [])
			for question_index in range(questions.size()):
				var question: Dictionary = questions[question_index].duplicate(true)
				question["id"] = "student_%s_%02d_%02d" % [professor_key, student_index + 1, question_index + 1]
				var actor_name := "Student %d · %s" % [student_index + 1, professor_name]
				_add_challenge("Story · Chapter 2 Student Help", question, actor_name)


func _add_thesis_panelist_challenges() -> void:
	var panelist_names := {1: "Panelist Cruz", 2: "Panelist Santos", 3: "Panelist Reyes"}
	for panelist_index in [1, 2, 3]:
		var actor_name: String = panelist_names[panelist_index]
		var challenges: Array = THESIS_CHALLENGE_DATA.get_challenges(panelist_index)
		for challenge in challenges:
			if challenge is Dictionary:
				_add_challenge("Story · Chapter 2 Thesis Defense", challenge, actor_name)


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
	title.text = "Developer Mode · Challenge NPC Roster"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_font(title, 20, Color("#c8d8e8"))
	header.add_child(title)
	var close_btn := Button.new()
	close_btn.text = "Close"
	close_btn.pressed.connect(queue_free)
	header.add_child(close_btn)

	var description := Label.new()
	description.text = "Play Sequence is a coding-only shortcut from the same authored challenge sources. Actual Lesson runs the real Learning Mode controller, including its dialogue, teaching modules, and coding UI. Story map buttons launch the real chapter scenes."
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_apply_font(description, 13, Color("#94a2b2"))
	layout.add_child(description)

	var actual_scenes := HFlowContainer.new()
	actual_scenes.add_theme_constant_override("h_separation", 8)
	actual_scenes.add_theme_constant_override("v_separation", 6)
	layout.add_child(actual_scenes)
	for scene_info in ACTUAL_STORY_SCENES:
		var scene_button := Button.new()
		scene_button.text = "Open Actual " + str(scene_info["label"])
		scene_button.pressed.connect(_launch_actual_scene.bind(str(scene_info["path"])))
		actual_scenes.add_child(scene_button)

	var filters := HBoxContainer.new()
	filters.add_theme_constant_override("separation", 8)
	layout.add_child(filters)
	_category_select = OptionButton.new()
	_category_select.custom_minimum_size = Vector2(260, 34)
	filters.add_child(_category_select)
	_search_input = LineEdit.new()
	_search_input.placeholder_text = "Search NPC, challenge name, or ID"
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
	var actors := ["All NPCs"]
	for entry in _entries:
		var actor_name := str(entry.get("actor", "DjangoQuest NPC"))
		if not actors.has(actor_name):
			actors.append(actor_name)
	if _category_select.item_count == 0:
		for actor_name in actors:
			_category_select.add_item(actor_name)
		_category_select.select(0)
	var selected_actor := _category_select.get_item_text(_category_select.selected) if _category_select.item_count > 0 else "All NPCs"
	var query := _search_input.text.strip_edges().to_lower()
	var grouped: Dictionary = {}
	var actor_order: Array[String] = []
	for entry in _entries:
		var actor_name := str(entry.get("actor", "DjangoQuest NPC"))
		if selected_actor != "All NPCs" and actor_name != selected_actor:
			continue
		if not grouped.has(actor_name):
			grouped[actor_name] = []
			actor_order.append(actor_name)
		grouped[actor_name].append(entry)
	var shown := 0
	for actor_name in actor_order:
		var actor_entries: Array = grouped[actor_name]
		var actor_matches_query := query.is_empty()
		for candidate in actor_entries:
			var search_text := "%s %s %s %s" % [candidate.get("title", ""), candidate.get("id", ""), candidate.get("category", ""), actor_name]
			if search_text.to_lower().find(query) >= 0:
				actor_matches_query = true
				break
		if not actor_matches_query:
			continue
		shown += actor_entries.size()
		var card := PanelContainer.new()
		var card_style := StyleBoxFlat.new()
		card_style.bg_color = Color("#141d27")
		card_style.border_color = Color("#304154")
		card_style.set_border_width_all(1)
		card_style.set_corner_radius_all(7)
		card_style.set_content_margin_all(10)
		card.add_theme_stylebox_override("panel", card_style)
		_entries_list.add_child(card)
		var card_column := VBoxContainer.new()
		card_column.add_theme_constant_override("separation", 6)
		card.add_child(card_column)
		var header := HBoxContainer.new()
		card_column.add_child(header)
		header.add_child(_make_actor_portrait(actor_name))
		var actor_label := Label.new()
		actor_label.text = "%s  ?  %d coding steps" % [actor_name, actor_entries.size()]
		actor_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_apply_font(actor_label, 15, Color("#d3dce5"))
		header.add_child(actor_label)
		var launch := Button.new()
		launch.text = "Play Sequence"
		launch.custom_minimum_size = Vector2(130, 36)
		launch.text = "Coding Sequence"
		launch.custom_minimum_size = Vector2(142, 36)
		launch.pressed.connect(_launch_challenge_sequence.bind(actor_name, actor_entries.duplicate()))
		header.add_child(launch)
		if ACTUAL_LESSON_SCRIPTS.has(actor_name):
			var actual_lesson := Button.new()
			actual_lesson.text = "Actual Lesson"
			actual_lesson.custom_minimum_size = Vector2(118, 36)
			actual_lesson.tooltip_text = "Runs the same professor controller used by Learning Mode, including dialogue, teaching modules, and coding challenges."
			actual_lesson.pressed.connect(_launch_actual_lesson.bind(actor_name))
			header.add_child(actual_lesson)
		for index in range(actor_entries.size()):
			var entry: Dictionary = actor_entries[index]
			var step_row := HBoxContainer.new()
			step_row.add_theme_constant_override("separation", 8)
			card_column.add_child(step_row)
			var step_label := Label.new()
			var status_text := _get_entry_status(entry)
			step_label.text = "%02d. %s  ?  %s  ?  %s" % [index + 1, entry.get("title", entry.get("id", "Challenge")), entry.get("category", ""), status_text]
			step_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			step_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			_apply_font(step_label, 11, _get_status_color(entry))
			step_row.add_child(step_label)
			var checked := CheckBox.new()
			checked.text = "Checked"
			checked.button_pressed = bool(_test_status.get(_entry_key(entry), {}).get("reviewed", false))
			checked.toggled.connect(_on_reviewed_toggled.bind(entry))
			_apply_font(checked, 10, Color("#aebbc9"))
			step_row.add_child(checked)
	_status_label.text = "%d coding challenges shown ? %s" % [shown, _get_progress_text()]


func _make_actor_portrait(actor_name: String) -> Control:
	var portrait := PanelContainer.new()
	portrait.custom_minimum_size = Vector2(40, 48)
	var portrait_style := StyleBoxFlat.new()
	portrait_style.bg_color = Color("#202c39")
	portrait_style.border_color = Color("#49627a")
	portrait_style.set_border_width_all(1)
	portrait_style.set_corner_radius_all(5)
	portrait.add_theme_stylebox_override("panel", portrait_style)
	var texture_path := str(PROFESSOR_AVATARS.get(actor_name, ""))
	if actor_name.begins_with("Student"):
		var student_number_text := actor_name.get_slice(" ", 1)
		var student_number := int(student_number_text) if student_number_text.is_valid_int() else 1
		if student_number % 2 == 0:
			texture_path = "res://Textures/NPC/College Students/Female College Students/NPCFemaleCollegeStudent02.png"
		else:
			texture_path = "res://Textures/NPC/College Students/Male College Students/NPCMaleCollegeStudent02.png"
	elif actor_name == "Spaghetti Guy":
		texture_path = "res://Textures/NPC/NPC Male Students/NPCMaleStudent01.png"
	elif actor_name == "Panelist Cruz":
		texture_path = str(PROFESSOR_AVATARS.get("Professor Markup", ""))
	elif actor_name == "Panelist Santos":
		texture_path = str(PROFESSOR_AVATARS.get("Professor Syntax", ""))
	elif actor_name == "Panelist Reyes":
		texture_path = str(PROFESSOR_AVATARS.get("Professor Query", ""))
	if not texture_path.is_empty() and ResourceLoader.exists(texture_path):
		var source_texture := load(texture_path) as Texture2D
		if source_texture == null or source_texture.get_width() < 608 or source_texture.get_height() < 128:
			texture_path = ""
	if not texture_path.is_empty() and ResourceLoader.exists(texture_path):
		var atlas := AtlasTexture.new()
		atlas.atlas = load(texture_path) as Texture2D
		atlas.region = Rect2(576, 64, 32, 64)
		var image := TextureRect.new()
		image.texture = atlas
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		image.custom_minimum_size = Vector2(36, 44)
		portrait.add_child(image)
	else:
		var initials := Label.new()
		initials.text = actor_name.substr(0, 1).to_upper()
		initials.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		initials.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		initials.add_theme_font_size_override("font_size", 20)
		initials.add_theme_color_override("font_color", Color("#d9e7f4"))
		portrait.add_child(initials)
	return portrait


func _launch_challenge_sequence(actor_name: String, sequence: Array, sequence_index: int = 0) -> void:
	if is_instance_valid(_active_test_layer):
		return
	if sequence.is_empty():
		return
	var test_layer := CanvasLayer.new()
	test_layer.layer = 80
	get_tree().root.add_child(test_layer)
	_active_test_layer = test_layer
	_run_sequence_step(test_layer, actor_name, sequence, sequence_index)


func _run_sequence_step(test_layer: CanvasLayer, actor_name: String, sequence: Array, sequence_index: int) -> void:
	if not is_instance_valid(test_layer) or sequence_index >= sequence.size():
		if is_instance_valid(test_layer):
			test_layer.queue_free()
		_active_test_layer = null
		if is_instance_valid(_status_label):
			_status_label.text = "%s sequence complete ? %s" % [actor_name, _get_progress_text()]
		return
	var entry: Dictionary = sequence[sequence_index]
	var challenge_ui := CODING_CHALLENGE_SCENE.instantiate()
	test_layer.add_child(challenge_ui)
	var challenge_data: Dictionary = entry["challenge"].duplicate(true)
	challenge_data["skip_intro"] = true
	challenge_ui.load_challenge(challenge_data)
	if challenge_ui.has_node("ProgressLabel"):
		challenge_ui.get_node("ProgressLabel").text = "%s ? Challenge %d/%d" % [actor_name, sequence_index + 1, sequence.size()]
	challenge_ui.challenge_completed.connect(func(success: bool, challenge_id: String):
		var key := _entry_key(entry)
		var saved: Dictionary = _test_status.get(key, {})
		saved["result"] = "passed" if success else "failed"
		saved["reviewed"] = true
		_test_status[key] = saved
		_save_test_status()
		if is_instance_valid(_status_label):
			_status_label.text = "%s ? %d/%d ? %s: %s" % [actor_name, sequence_index + 1, sequence.size(), "All good" if success else "Needs fixing", challenge_id]
		_refresh_entries()
	)
	challenge_ui.tree_exited.connect(func():
		if is_instance_valid(test_layer):
			_run_sequence_step.call_deferred(test_layer, actor_name, sequence, sequence_index + 1)
	)
	if challenge_ui.has_method("is_intro_active") and challenge_ui.is_intro_active():
		await challenge_ui.intro_dismissed


func _launch_actual_scene(scene_path: String) -> void:
	if ResourceLoader.exists(scene_path):
		get_tree().change_scene_to_file(scene_path)
	else:
		push_error("Developer challenge browser: actual scene is missing: " + scene_path)


func _launch_actual_lesson(actor_name: String) -> void:
	if is_instance_valid(_active_test_layer) or is_instance_valid(_active_actual_lesson):
		return
	var script_path := str(ACTUAL_LESSON_SCRIPTS.get(actor_name, ""))
	if script_path.is_empty() or not ResourceLoader.exists(script_path):
		push_error("Developer challenge browser: actual lesson controller is missing for " + actor_name)
		return
	var lesson_script = load(script_path)
	var lesson_controller: Node
	if actor_name == "Spaghetti Guy":
		lesson_controller = CharacterBody2D.new()
	else:
		lesson_controller = Node.new()
	lesson_controller.set_script(lesson_script)
	if actor_name == "Spaghetti Guy":
		var interaction_label := Label.new()
		interaction_label.name = "Label"
		lesson_controller.add_child(interaction_label)
	lesson_controller.set("is_learning_mode", true)
	lesson_controller.name = "DevActualLesson_" + actor_name.replace(" ", "")
	get_tree().current_scene.add_child(lesson_controller)
	_active_actual_lesson = lesson_controller
	lesson_controller.tree_exited.connect(func():
		_active_actual_lesson = null
		if is_instance_valid(_status_label):
			_status_label.text = "%s actual lesson finished ? %s" % [actor_name, _get_progress_text()]
	)
	# Learning Mode controllers signal when their actual lesson is complete.
	# Remove the temporary controller so the browser can launch another lesson.
	if lesson_controller.has_signal("learning_mode_finished"):
		lesson_controller.connect("learning_mode_finished", _on_actual_lesson_finished.bind(lesson_controller), CONNECT_ONE_SHOT)
	if actor_name in ["Spaghetti Guy", "SHS Teacher"]:
		var dialogue_box := _get_or_create_dialogue_box()
		lesson_controller.call_deferred("start_learning_mode", dialogue_box)
	else:
		lesson_controller.call_deferred("_on_professor_interacted")
	if is_instance_valid(_status_label):
		_status_label.text = "Running actual %s lesson: dialogue, modules, and coding challenges" % actor_name


func _on_actual_lesson_finished(lesson_controller: Node) -> void:
	if is_instance_valid(lesson_controller):
		lesson_controller.queue_free()


func _get_or_create_dialogue_box() -> Node:
	var boxes := get_tree().get_nodes_in_group("dialogue_box")
	if not boxes.is_empty():
		return boxes[0]
	var dialogue_scene := load("res://Scenes/UI/dialogue_box.tscn") as PackedScene
	var dialogue_box := dialogue_scene.instantiate()
	get_tree().current_scene.add_child(dialogue_box)
	return dialogue_box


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
