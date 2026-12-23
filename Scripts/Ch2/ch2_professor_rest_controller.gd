# ch2_professor_rest_controller.gd — Year 3 Midyear Professor Controller
# Manages the teach-code-teach-code flow for Professor REST (APIs & Modern Systems)
# Wired to NPCFemaleCollegeProf03 via college_map_manager.gd
#
# Flow:
#   Player interacts with NPCFemaleCollegeProf03 → gate check (all Y1-Y3S2 required) →
#   lecture prompt → 2 modules of (Teaching slides + dialogue) then IDE coding
#   challenges → Mark ch2_y3mid_teaching_done = true
#
# Year 3, Midyear Modules:
#   Module 1 — APIs & JSON (DRF basics, ModelSerializer)
#   Module 2 — Token Authentication (API security, TokenAuthentication)
extends Node

const CODING_UI_SCENE = preload("res://Scenes/Games/coding_challenge_ui.tscn")
const DIALOGUE_BOX_SCENE = preload("res://Scenes/UI/dialogue_box.tscn")
const GLOSSARY_POPUP_SCENE = preload("res://Scripts/UI/glossary_popup.gd")

@onready var character_data = get_node("/root/CharacterData")

var player: Node2D = null
var professor_npc: Area2D = null
var dialogue_box = null

var is_learning_mode: bool = false
var _cutscene_running: bool = false
var _teaching_canvas: CanvasLayer = null
var _dialogue_log: Array = []
var _log_overlay: CanvasLayer = null

var _challenge_canvas: CanvasLayer = null
var _challenge_ui: Node = null
var _original_dialogue_layer: int = 10

var _session_wrong_attempts: int = 0
var _session_hints_used: int = 0

const deduction_wrong_attempt: float = 0.25
const deduction_hint_used: float = 0.50
const removal_pass_score: int = 3

var reward_credits_retake_0: int = 300
var reward_credits_retake_1: int = 250
var reward_credits_retake_2: int = 200
var reward_credits_retake_3: int = 150
var reward_credits_retake_4_plus: int = 100

const REMOVAL_QUIZ_SCENE = preload("res://Scenes/Games/removal_quiz_game.tscn")

var retake_dialogues: Array = [
	[],
	[{ "name": "Professor REST", "text": "Back for another try. Let's cover APIs again." }],
	[
		{ "name": "Professor REST", "text": "Two attempts. You're struggling with Token Authentication." },
		{ "name": "Professor REST", "text": "Pay close attention this time." }
	],
	[
		{ "name": "Professor REST", "text": "Software development requires persistence." },
		{ "name": "Professor REST", "text": "Let's secure this API one more time." }
	]
]


# ── Interaction Handler ───────────────────────────────────────────────

func _on_professor_interacted():
	print("ProfRESTController: _on_professor_interacted() called!")
	if _cutscene_running:
		return
	
	# Find player
	if not player:
		var players = get_tree().get_nodes_in_group("player")
		if players.size() > 0:
			player = players[0]
	
	dialogue_box = _get_dialogue_box()
	
	if is_learning_mode:
		_cutscene_running = true
		_start_lesson_sequence()
		return
	
	# Check INC loop state
	if character_data and character_data.get("ch2_y3mid_inc_triggered"):
		_cutscene_running = true
		if player:
			player.can_move = false
			player.can_interact = false
		if dialogue_box:
			dialogue_box.start([
				{ "name": "Professor REST", "text": "You still have an INC (4.0) unresolved." },
				{ "name": "Professor REST", "text": "Take the removal exam now." }
			])
			await dialogue_box.dialogue_finished
			
		var passed = await _launch_removal_exam()
		if passed:
			character_data.ch2_y3mid_removal_passed = true
			character_data.ch2_y3mid_teaching_done = true
			character_data.ch2_y3mid_teaching_done_at = Time.get_datetime_string_from_system()
			character_data.ch2_y3mid_inc_triggered = false
			character_data.ch2_y3mid_final_grade = 3.0
			_dispatch_rewards()
			
			if dialogue_box:
				dialogue_box.start([
					{ "name": "Professor REST", "text": "You passed. Grade finalized at [color=#f0c674]3.0[/color]." },
					{ "name": "Professor REST", "text": "Do not fail me again." }
				])
				await dialogue_box.dialogue_finished
		else:
			character_data.ch2_y3mid_removal_passed = false
			character_data.ch2_y3mid_teaching_done = false
			character_data.ch2_y3mid_inc_triggered = false
			character_data.ch2_y3mid_retake_count += 1
			character_data.ch2_y3mid_current_module = 0
			character_data.ch2_y3mid_final_grade = 5.0
			
			if dialogue_box:
				dialogue_box.start([
					{ "name": "Professor REST", "text": "You failed the removal exam. Grade is [color=#f0c674]5.0[/color]." },
					{ "name": "Professor REST", "text": "You must retake my class from the beginning." }
				])
				await dialogue_box.dialogue_finished
		
		if player:
			player.can_move = true
			player.can_interact = true
		_cutscene_running = false
		return

	# ── Retake dialogue ───────────────────────────────────────────
	if dialogue_box and character_data:
		var retake_count = character_data.get("ch2_y3mid_retake_count")
		if retake_count > 0:
			var dialogue_index = min(retake_count, retake_dialogues.size() - 1)
			if dialogue_index >= 0 and dialogue_index < retake_dialogues.size():
				var dialogue_lines = retake_dialogues[dialogue_index]
				if dialogue_lines.size() > 0:
					dialogue_box.start(dialogue_lines)
					await dialogue_box.dialogue_finished

	
	# ── Gate: Must complete ALL previous semesters (Y1S1 through Y3S2) ──
	var has_markup = character_data and character_data.ch2_y1s1_teaching_done
	var has_syntax = character_data and character_data.ch2_y1s2_teaching_done
	var has_view   = character_data and character_data.ch2_y2s1_teaching_done
	var has_query  = character_data and character_data.ch2_y2s2_teaching_done
	var has_token  = character_data and character_data.ch2_y3s1_teaching_done
	var has_auth   = character_data and character_data.ch2_y3s2_teaching_done
	
	if not (has_markup and has_syntax and has_view and has_query and has_token and has_auth):
		if dialogue_box:
			dialogue_box.start([
				{ "name": "Professor REST", "text": "You're not ready for APIs yet." },
				{ "name": "Professor REST", "text": "Complete all previous courses first — including [color=#f0c674]Professor Auth's[/color] Authentication & Permissions class." },
				{ "name": "Professor REST", "text": "Come back when every prerequisite is cleared." }
			])
		return
	
	# ── Post-completion dialogue ──────────────────────────────────
	if character_data and character_data.ch2_y3mid_teaching_done:
		if dialogue_box:
			dialogue_box.start([
				{ "name": "Professor REST", "text": "You've finished my midyear course." },
				{ "name": "Professor REST", "text": "[color=#f0c674]APIs[/color] and [color=#f0c674]token authentication[/color]. Your Django app can now serve data to anything — mobile apps, frontends, other servers." },
				{ "name": "Professor REST", "text": "Year 3 is officially behind you. The capstone awaits." }
			])
		return
	
	# ── Lecture prompt ────────────────────────────────────────────
	if dialogue_box:
		var current_mod = 0
		if character_data:
			current_mod = character_data.ch2_y3mid_current_module
		
		var mod_names = ["APIs & JSON", "Token Authentication"]
		var mod_label = mod_names[current_mod] if current_mod < mod_names.size() else "the lesson"
		
		var lines = [{
			"name": "Professor REST",
			"text": "Ready for the lecture on " + mod_label + "?",
			"choices": ["Yes", "Not yet"]
		}]
		
		dialogue_box.choice_selected.connect(_on_lecture_choice, CONNECT_ONE_SHOT)
		dialogue_box.start(lines)

func _on_lecture_choice(choice_index: int):
	print("ProfRESTController: choice_index = ", choice_index)
	if choice_index == 0:
		_cutscene_running = true
		_start_lesson_sequence()


# ── LESSON SEQUENCE ───────────────────────────────────────────────────

func _start_lesson_sequence():
	var qm = get_node_or_null("/root/QuestManager")
	if qm:
		qm.hide_quest()

	dialogue_box = _get_dialogue_box()
	
	# Freeze player
	if player:
		player.can_move = false
		player.can_interact = false
		player.set_physics_process(false)
		player.block_ui_input = true
		if player.has_method("play_idle_animation") and "current_dir" in player:
			player.play_idle_animation(player.current_dir)
	
	var current_module = 0
	if character_data:
		current_module = character_data.ch2_y3mid_current_module
	
	_session_wrong_attempts = 0
	_session_hints_used = 0
	
	if is_learning_mode:
		current_module = 0
	
	# ─── DEBUG SKIP IDE ────────────────────────────────────────────
	# @TODO: CHANGE THIS TO false WHEN DONE TESTING
	var DEBUG_SKIP_IDE: bool = character_data.is_dev_skip("prof_rest", false) if character_data else false
	# ─── END OF DEBUG SKIP IDE ────────────────────────────────────
	
	_challenge_canvas = null
	_challenge_ui = null
	
	# ─── Run modules from current progress ────────────────────────
	
	if current_module <= 0:
		await _play_module_1_apis_json(DEBUG_SKIP_IDE)
		if character_data:
			character_data.ch2_y3mid_current_module = 1
	
	if current_module <= 1:
		await _play_module_2_token_auth(DEBUG_SKIP_IDE)
		if character_data:
			character_data.ch2_y3mid_current_module = 2

	if current_module <= 2:
		await _play_module_3_viewsets_routers(DEBUG_SKIP_IDE)
		if character_data:
			character_data.ch2_y3mid_current_module = 3
	
	# ─── All modules done ─────────────────────────────────────────
	
	if dialogue_box and dialogue_box is CanvasLayer and not DEBUG_SKIP_IDE:
		dialogue_box.layer = _original_dialogue_layer
	
	if _challenge_canvas and is_instance_valid(_challenge_canvas):
		_challenge_canvas.queue_free()
	_challenge_canvas = null
	_challenge_ui = null
	
	if is_learning_mode:
		var parent_node = get_parent()
		if parent_node and parent_node.has_method("show_professor_selector_disabled"):
			parent_node.show_professor_selector_disabled()
	
	await get_tree().create_timer(0.3).timeout
	
	# Evaluate Grade
	if not DEBUG_SKIP_IDE:
		character_data.ch2_y3mid_wrong_attempts = _session_wrong_attempts
		character_data.ch2_y3mid_hints_used = _session_hints_used
		var grade_result = await _evaluate_and_finalize_grade()
		if grade_result == "fail" or grade_result == "inc_fail":
			if player:
				player.can_move = true
				player.can_interact = true
				player.set_physics_process(true)
				player.block_ui_input = false
			_cutscene_running = false
			return
			
	if is_learning_mode or DEBUG_SKIP_IDE:
		dialogue_box = _get_dialogue_box()
		if dialogue_box:
			dialogue_box.start([
				{ "name": "Professor REST", "text": "That's it. You've completed the midyear." },
				{ "name": "Professor REST", "text": "You now understand [color=#f0c674]APIs[/color], [color=#f0c674]serializers[/color], and [color=#f0c674]token-based authentication[/color]." },
				{ "name": "Professor REST", "text": "Your Django app no longer just renders HTML. It serves [color=#f0c674]data[/color] to anything that asks for it." },
				{ "name": "Professor REST", "text": "Modern systems don't return pages. They return JSON. And now, so does yours." },
				{ "name": "Professor REST", "text": "Year 3 is done. Prepare yourself for the capstone." }
			])
			await dialogue_box.dialogue_finished
	
	# Mark complete
	if character_data and not is_learning_mode:
		character_data.ch2_y3mid_teaching_done = true
		character_data.ch2_y3mid_teaching_done_at = Time.get_datetime_string_from_system()
	
	# Unfreeze player
	if player:
		player.can_move = true
		player.can_interact = true
		player.set_physics_process(true)
		player.block_ui_input = false
	
	_cutscene_running = false

	# ─── Scene Transition ─────────────────────────────────────────
	if is_learning_mode:
		var parent_node = get_parent()
		if parent_node and parent_node.has_method("enable_professor_selector"):
			parent_node.enable_professor_selector()
		queue_free()
		return

	if qm:
		qm.show_quest()
		if qm.has_method("refresh_college_2nd_floor_quest"):
			qm.refresh_college_2nd_floor_quest()

# ── Teaching slides (Ch1-style) + lazy IDE ────────────────────────────

func _before_teaching_slides() -> void:
	if _challenge_canvas and is_instance_valid(_challenge_canvas):
		_challenge_canvas.visible = false

func _transition_from_teaching_to_ide(skip_ide: bool) -> void:
	if skip_ide:
		_hide_fullscreen_image()
		return
	await _ensure_challenge_ui()
	if _challenge_canvas and is_instance_valid(_challenge_canvas):
		_challenge_canvas.visible = false
	_hide_fullscreen_image()

func _show_challenge_canvas() -> void:
	if _challenge_canvas and is_instance_valid(_challenge_canvas):
		_challenge_canvas.visible = true

func _await_challenge_done(ui) -> void:
	while not ui.is_completed:
		await get_tree().create_timer(0.1).timeout
	while not ui.results_overlay.visible:
		await get_tree().create_timer(0.1).timeout
	# Show the continue button and wait for the player to click it
	ui.continue_button.visible = true
	ui.continue_button.text = "Next ▸"
	await ui.continue_button.pressed
	ui.continue_button.visible = false
	ui.results_overlay.visible = false
	ui.lock_typing(true)

func _ensure_challenge_ui() -> Node:
	if _challenge_ui and is_instance_valid(_challenge_ui):
		dialogue_box = _get_dialogue_box()
		if dialogue_box and dialogue_box is CanvasLayer:
			_original_dialogue_layer = dialogue_box.layer if dialogue_box.layer != 60 else _original_dialogue_layer
			dialogue_box.layer = 60
		return _challenge_ui
	_challenge_canvas = CanvasLayer.new()
	_challenge_canvas.layer = 50
	_challenge_canvas.name = "ChallengeCanvasLayer"
	get_tree().current_scene.add_child(_challenge_canvas)
	var dim_bg = ColorRect.new()
	dim_bg.color = Color(0, 0, 0, 1.0)
	dim_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_challenge_canvas.add_child(dim_bg)

	_challenge_ui = CODING_UI_SCENE.instantiate()
	_challenge_ui.hide_close_button = true
	_challenge_canvas.add_child(_challenge_ui)
	
	if not _challenge_ui.is_connected("challenge_failed", Callable(self, "_on_wrong_attempt")):
		_challenge_ui.connect("challenge_failed", Callable(self, "_on_wrong_attempt"))
	if not _challenge_ui.is_connected("hint_used", Callable(self, "_on_hint_used")):
		_challenge_ui.connect("hint_used", Callable(self, "_on_hint_used"))
		
	await get_tree().process_frame
	if _challenge_ui.continue_button.pressed.is_connected(_challenge_ui._on_continue_pressed):
		_challenge_ui.continue_button.pressed.disconnect(_challenge_ui._on_continue_pressed)
	_challenge_ui.close_button.visible = false
	_challenge_ui.continue_button.visible = false
	_create_log_button(_challenge_canvas)
	dialogue_box = _get_dialogue_box()
	if dialogue_box and dialogue_box is CanvasLayer:
		_original_dialogue_layer = dialogue_box.layer
		dialogue_box.layer = 60
	return _challenge_ui


# ══════════════════════════════════════════════════════════════════════
#  MODULE 1 — APIs & JSON (DRF basics, ModelSerializer)
# ══════════════════════════════════════════════════════════════════════

func _play_module_1_apis_json(skip_ide: bool):
	dialogue_box = _get_dialogue_box()
	_before_teaching_slides()
	
	# ─── Teaching Slide 1: What is an API? ────────────────────────
	_show_teaching_slide({
		"icon": "🌐",
		"title": "APIs & JSON",
		"subtitle": "Data, not pages",
		"bullets": [
			"An [b]API[/b] (Application Programming Interface) lets apps talk to each other.",
			"Instead of returning HTML, an API returns [b]JSON[/b] data.",
			"[b]Django REST Framework (DRF)[/b] adds API support to Django.",
			"Mobile apps, frontends, and other services consume your API."
		],
		"faq": [
			{"q": "Why return JSON instead of HTML?", "a": "JSON is lightweight structured data that mobile apps, SPAs, and other servers can all read."},
			{"q": "What does DRF stand for?", "a": "Django REST Framework — the standard toolkit for building Web APIs in Django."}
		],
		"header": "MODULE 1 — APIs & JSON",
		"header_icon": "📡",
		"slide_num": "1 / 4",
		"reference": "Source: Django 6.1 Docs (Ch. 3.21, pp. 758-772) | https://www.django-rest-framework.org/ | W3Schools: https://www.w3schools.com/django/django_rest.php"
	})
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor REST", "text": "Everything you've built so far returns [color=#f0c674]HTML pages[/color]." },
			{ "name": "Professor REST", "text": "But what if a mobile app needs your data? It can't use HTML." },
			{ "name": "Student", "text": "So we send something else?" },
			{ "name": "Professor REST", "text": "Exactly. We send [color=#f0c674]JSON[/color] — raw structured data. No styling. No templates. Just data." },
			{ "name": "Professor REST", "text": "An [color=#f0c674]API[/color] is how your server talks to [color=#f0c674]anything[/color] — not just browsers." },
			{ "name": "Professor REST", "text": "And [color=#f0c674]Django REST Framework[/color] makes building APIs in Django almost trivial." }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.2).timeout
	
	# ─── Teaching Slide 2: ModelSerializer ────────────────────────
	_show_teaching_slide({
		"icon": "📦",
		"title": "The ModelSerializer",
		"subtitle": "Converting models to JSON",
		"bullets": [
			"A [b]Serializer[/b] converts Django models into JSON (and back).",
			"[b]ModelSerializer[/b] auto-generates fields from your model.",
			"Define which [b]fields[/b] to expose in the [b]Meta[/b] class.",
			"Think of it as a translator between Python and JSON."
		],
		"code": "from rest_framework import serializers\nfrom .models import Post\n\nclass PostSerializer(serializers.ModelSerializer):\n    class Meta:\n        model = Post\n        fields = [...]  # Choose the public fields for this API",
		"snippet_preview": {
			"lang": "serializers.py",
			"preview_title": "JSON Output",
			"theme": "dark",
			"bbcode": "[color=#7ee787]{\n  \"id\": 1,\n  \"title\": \"Intro to DRF\",\n  \"published\": true\n}[/color]"
		},
		"faq": [
			{"q": "What does a Serializer do in both directions?", "a": "It converts Python models -> JSON (serialization) and validates incoming JSON -> Python (deserialization)."},
			{"q": "How is ModelSerializer like ModelForm?", "a": "Both use class Meta with model and fields to auto-generate fields from a model."}
		],
		"header": "MODULE 1 — APIs & JSON",
		"header_icon": "📡",
		"slide_num": "2 / 4",
		"reference": "Source: Django 6.1 Docs (Ch. 3.21, pp. 758-772) | https://www.django-rest-framework.org/ | W3Schools: https://www.w3schools.com/django/django_rest.php"
	})
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor REST", "text": "Your Django models store data in Python objects. APIs need JSON." },
			{ "name": "Professor REST", "text": "A [color=#f0c674]Serializer[/color] is the bridge. It converts your model into JSON automatically." },
			{ "name": "Student", "text": "So we don't have to manually write JSON?" },
			{ "name": "Professor REST", "text": "Correct. [color=#f0c674]ModelSerializer[/color] reads your model and generates the JSON structure for you." },
			{ "name": "Professor REST", "text": "You just tell it which [color=#f0c674]model[/color] and which [color=#f0c674]fields[/color] to include." },
			{ "name": "Professor REST", "text": "Now build one yourself." }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.3).timeout
	
	await _run_slide_quick_check(
		"What is the main job of a DRF [b]ModelSerializer[/b] when working with [b]model instances[/b] and [b]JSON[/b]?",
		["Render HTML templates", "Convert model instances to/from JSON", "Run database migrations"],
		1,
		"Serializers translate Django model instances into JSON and validate incoming JSON."
	)

	await _transition_from_teaching_to_ide(skip_ide)
	
	# ─── Coding Challenge ─────────────────────────────────────────
	if skip_ide:
		return
	
	var ui = await _ensure_challenge_ui()
	var ch_data = _make_challenge(
		"rest_serializer", "Create a ModelSerializer", "python", "serializers.py",
		["from rest_framework import serializers", "from .models import Post", "", "class PostSerializer(serializers.ModelSerializer):", "    class Meta:", "        model = Post", "        # Add the public fields this API should expose", "        "],
		["In [b]serializers.py[/b], choose which [b]Post[/b] data the API is allowed to expose.", "Why: API clients should receive only the model fields the endpoint intends to make public."],
		"Type your code here...", [],
		"✅ Serializer created successfully!\n  PostSerializer → Post model\n  Fields: id, title, content\n  Output: {\"id\": 1, \"title\": \"Hello\", \"content\": \"World\"}",
		"serializers.py: Check the nested Meta configuration and public field allowlist.",
		[
			"The format is 'fields = [\"field1\", \"field2\", \"field3\"]'.",
			"Define the fields variable as a list of strings.",
			"Include only the public fields named in the Step, represented as strings in the allowlist."
		])
	
	ch_data["interactive_steps"] = [{"title": "Choose the public data", "description": "Configure the serializer metadata to expose the [b]Post[/b] fields [b]id[/b], [b]title[/b], and [b]content[/b].", "trigger": "code_contains", "validator_value": "(?m)fields\\s*=\\s*\\[[^\\]]*id[^\\]]*title[^\\]]*content[^\\]]*\\]", "hints": ["Check the nested serializer metadata.", "The fields setting is an allowlist.", "Keep only the public fields requested by the task."]}]
	ch_data["validation_mode"] = "server_ast"
	ch_data["solution_code"] = "from rest_framework import serializers\nfrom .models import Post\n\nclass PostSerializer(serializers.ModelSerializer):\n    class Meta:\n        model = Post\n        fields = ['id', 'title', 'content']"
	ch_data["project_tree"] = {"venv": {}, "mysite": {"__init__.py": "file", "asgi.py": "file", "settings.py": "file", "urls.py": "file", "wsgi.py": "file"}, "blog": {"__init__.py": "file", "admin.py": "file", "apps.py": "file", "models.py": "file", "tests.py": "file", "views.py": "file", "serializers.py": "file"}, "manage.py": "file"}
	ui.load_challenge(ch_data)
	_show_challenge_canvas()
	if ui.has_method("is_intro_active") and ui.is_intro_active():
		await ui.intro_dismissed
	ui.lock_typing(true)
	
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor REST", "text": "Decide which parts of a Post should be visible to an API client." },
			{ "name": "Professor REST", "text": "Use the serializer metadata to limit the representation to the fields the task requires." }
		])
		await dialogue_box.dialogue_finished
	
	ui.lock_typing(false)
	
	await _await_challenge_done(ui)
	
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor REST", "text": "Good. Your model now speaks JSON." },
			{ "name": "Professor REST", "text": "Any client — a phone, a website, another server — can now request this data." },
			{ "name": "Professor REST", "text": "But right now, anyone can access it. That's a problem." },
			{ "name": "Professor REST", "text": "Next: securing your API with [color=#f0c674]tokens[/color]." }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.3).timeout

	# ─── HTTP verbs lesson ────────────────────────────────────────
	_show_teaching_slide({
		"icon": "📮",
		"title": "The 4 HTTP Verbs",
		"subtitle": "Every API action is one of four verbs",
		"bullets": [
			"[b]GET[/b] = Read/retrieve (looking up info — no changes)",
			"[b]POST[/b] = Create something new (making a new record)",
			"[b]PUT[/b] = Update something that exists (editing a record)",
			"[b]DELETE[/b] = Remove something permanently (destroying a record)"
		],
		"code": "# Real life → HTTP verb:\n# Reading the newspaper  →  GET\n# Painting a new picture →  POST\n# Editing your resume    →  PUT\n# Throwing away trash    →  DELETE",
		"header": "MODULE 1 — APIs & JSON",
		"header_icon": "📡",
		"slide_num": "2 / 4",
		"reference": "Source: Django 6.1 Docs (Ch. 3.21, pp. 758-772) | https://www.django-rest-framework.org/ | W3Schools: https://www.w3schools.com/django/django_rest.php"
	})
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor REST", "text": "Before we move on to security, let's connect HTTP verbs to everyday actions." },
			{ "name": "Professor REST", "text": "Every API action maps to one of four verbs: [color=#f0c674]GET[/color], [color=#f0c674]POST[/color], [color=#f0c674]PUT[/color], [color=#f0c674]DELETE[/color]." },
			{ "name": "Professor REST", "text": "Here are two examples:" },
			{ "name": "Professor REST", "text": "[color=#f0c674]'Reading the morning newspaper'[/color] → That's a [color=#98c379]GET[/color] — you're retrieving information." },
			{ "name": "Professor REST", "text": "[color=#f0c674]'Painting a brand new painting'[/color] → That's a [color=#98c379]POST[/color] — you're creating something new." },
			{ "name": "Professor REST", "text": "The key is to identify whether the request reads, creates, updates, or removes data." }
		])
		await dialogue_box.dialogue_finished

	await _transition_from_teaching_to_ide(skip_ide)

# ══════════════════════════════════════════════════════════════════════
#  MODULE 2 — Token Authentication (API security)
# ══════════════════════════════════════════════════════════════════════

func _play_module_2_token_auth(skip_ide: bool):
	dialogue_box = _get_dialogue_box()
	_before_teaching_slides()
	
	# ─── Teaching Slide 3: Why Tokens? ────────────────────────────
	_show_teaching_slide({
		"icon": "🔑",
		"title": "Token Authentication",
		"subtitle": "Securing your API",
		"bullets": [
			"Browser sessions don't work for APIs — there's no browser.",
			"[b]Tokens[/b] replace sessions for API authentication.",
			"The client sends a [b]token[/b] in the request header.",
			"If the token is valid — access granted. If not — denied."
		],
		"code": "Authorization: Token 9944b09199c62bcf9418ad846dd0e4bbdfc6ee4b",
		"header": "MODULE 2 — TOKEN AUTHENTICATION",
		"header_icon": "🔐",
		"slide_num": "3 / 4",
		"reference": "Source: Django 6.1 Docs (Ch. 3.21, pp. 758-772) | https://www.django-rest-framework.org/ | W3Schools: https://www.w3schools.com/django/django_rest.php"
	})
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor REST", "text": "When a mobile app talks to your API, there's no login page. No session cookies." },
			{ "name": "Student", "text": "So how does the server know who's asking?" },
			{ "name": "Professor REST", "text": "[color=#f0c674]Tokens[/color]. The client sends a unique token with every request." },
			{ "name": "Professor REST", "text": "Think of it like an access badge. Show it at the door. If it's valid, you get in." },
			{ "name": "Professor REST", "text": "Choose a backend that can read the credentials clients send with their requests." }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.2).timeout
	
	# ─── Teaching Slide 4: Setting Up Token Auth ──────────────────
	_show_teaching_slide({
		"icon": "⚙️",
		"title": "Configuring DRF Auth",
		"subtitle": "settings.py setup",
		"bullets": [
			"Choose an authentication backend appropriate for API clients.",
			"Place it in DRF's default authentication configuration.",
			"This tells DRF: 'check for tokens on every request'.",
			"Clients must include the token in their [b]Authorization[/b] header."
		],
		"code": "REST_FRAMEWORK = {\n    # Configure DRF authentication here\n}",
		"snippet_preview": {
			"lang": "settings.py",
			"preview_title": "API Request Header",
			"theme": "dark",
			"bbcode": "[color=#8b949e]GET /api/posts/ HTTP/1.1[/color]\n[color=#7ee787]Authorization: Token 9944b09199c62bcf9418ad846dd0e4bbdfc6ee4b[/color]"
		},
		"faq": [
			{"q": "Why use Tokens instead of browser cookies for APIs?", "a": "Mobile apps and external clients don't use browser sessions; an Authorization header works everywhere."},
			{"q": "Where do I register DRF token auth?", "a": "Add 'rest_framework.authtoken' to INSTALLED_APPS and set DEFAULT_AUTHENTICATION_CLASSES."}
		],
		"header": "MODULE 2 — TOKEN AUTHENTICATION",
		"header_icon": "🔐",
		"slide_num": "4 / 4",
		"reference": "Source: Django 6.1 Docs (Ch. 3.21, pp. 758-772) | https://www.django-rest-framework.org/ | W3Schools: https://www.w3schools.com/django/django_rest.php"
	})
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor REST", "text": "To enable token auth, you configure it in [color=#f0c674]settings.py[/color]." },
			{ "name": "Professor REST", "text": "Register an API authentication backend in the project settings." },
			{ "name": "Student", "text": "And that's all it takes?" },
			{ "name": "Professor REST", "text": "For the config — yes. DRF handles the rest. Token generation, validation, everything." },
			{ "name": "Professor REST", "text": "Now write the configuration." }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.3).timeout
	
	await _run_slide_quick_check(
		"Which DRF setting contains the [b]authentication backends[/b] used for API requests?",
		["DEFAULT_AUTHENTICATION_CLASSES", "INSTALLED_APPS", "ALLOWED_HOSTS"],
		0,
		"DRF reads configured authentication backends from its default authentication setting."
	)

	await _transition_from_teaching_to_ide(skip_ide)
	
	# ─── Coding Challenge ─────────────────────────────────────────
	if skip_ide:
		return
	
	var ui = await _ensure_challenge_ui()
	var ch_data = _make_challenge(
		"rest_token_auth", "Configure Token Authentication", "python", "settings.py",
		["REST_FRAMEWORK = {", "    'DEFAULT_AUTHENTICATION_CLASSES': [", "        # Add the token authentication class", "    ]", "}"],
		["In [b]settings.py[/b], configure DRF to check API requests using [b]token authentication[/b].", "Why: DRF must know which authentication backend to use, and the settings structure must remain valid Python."],
		"Type your code here...", [],
		"✅ Token Authentication configured!\n  DRF Settings Updated\n  Auth Class: TokenAuthentication\n  All API endpoints now require a valid token.",
		"settings.py: Check the authentication list, token backend entry, and matching closing brackets.",
		[
			"The format is '\"module.path.ClassName\",'.",
			"Find the token authentication backend in DRF's authentication module and add its dotted class path.",
			"Keep the class path as a string and preserve the list's punctuation."
		])
	
	ch_data["interactive_steps"] = [{"title": "Configure token authentication", "description": "Add the token backend to DRF default authentication settings and keep the Python structure complete.", "trigger": "code_contains", "validator_value": "(?s)REST_FRAMEWORK\\s*=\\s*\\{[\\s\\S]*?DEFAULT_AUTHENTICATION_CLASSES[\\s\\S]*?TokenAuthentication[\\s\\S]*?\\]\\s*\\}", "hints": ["Check project DRF settings.", "The class belongs in the default authentication list.", "Keep the list and outer settings dictionary closed."]}]
	ch_data["project_tree"] = {"venv": {}, "mysite": {"__init__.py": "file", "asgi.py": "file", "settings.py": "file", "urls.py": "file", "wsgi.py": "file"}, "blog": {"__init__.py": "file", "admin.py": "file", "apps.py": "file", "models.py": "file", "tests.py": "file", "views.py": "file", "serializers.py": "file"}, "manage.py": "file"}
	ui.load_challenge(ch_data)
	_show_challenge_canvas()
	if ui.has_method("is_intro_active") and ui.is_intro_active():
		await ui.intro_dismissed
	ui.lock_typing(true)
	
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor REST", "text": "DRF reads its authentication backends from the project setting." },
			{ "name": "Professor REST", "text": "Use the built-in token backend so requests can be authenticated by their credentials." }
		])
		await dialogue_box.dialogue_finished
	
	ui.lock_typing(false)
	
	await _await_challenge_done(ui)
	
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor REST", "text": "Done. Your API is now protected." },
			{ "name": "Professor REST", "text": "No valid token? No access. That's how modern systems work." },
			{ "name": "Professor REST", "text": "You've gone from building [color=#f0c674]websites[/color] to building [color=#f0c674]systems[/color]." },
			{ "name": "Professor REST", "text": "The midyear is complete. Well done." }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.3).timeout



# ══════════════════════════════════════════════════════════════════════
#  MODULE 3 — ViewSets & Routers (DRF Architecture)
# ══════════════════════════════════════════════════════════════════════

func _play_module_3_viewsets_routers(skip_ide: bool):
	dialogue_box = _get_dialogue_box()
	_before_teaching_slides()

	# ─── Slide: ViewSets ───
	_show_teaching_slide({
		"icon": "🏗️",
		"title": "ViewSets & Routers",
		"subtitle": "Full CRUD API in minimal code",
		"bullets": [
			"Writing separate views for list, create, retrieve, update, delete is repetitive.",
			"A [b]ModelViewSet[/b] combines ALL of those into a single class.",
			"A [b]Router[/b] automatically generates all the URL patterns.",
			"Together: [b]one class + one router = full REST API[/b]."
		],
		"code": "from rest_framework.viewsets import ModelViewSet\nfrom rest_framework.routers import DefaultRouter\n\nclass PostViewSet(ModelViewSet):\n    queryset = Post.objects.all()\n    serializer_class = PostSerializer\n\nrouter = DefaultRouter()\nrouter.register('posts', PostViewSet)",
		"snippet_preview": {
			"lang": "urls.py",
			"preview_title": "Generated Endpoints",
			"theme": "dark",
			"bbcode": "[color=#7ee787]GET    /api/posts/      -> list()\nPOST   /api/posts/      -> create()\nGET    /api/posts/{id}/ -> retrieve()\nDELETE /api/posts/{id}/ -> destroy()[/color]"
		},
		"faq": [
			{"q": "What does DefaultRouter do?", "a": "It automatically generates all list and detail URL patterns for a ViewSet."},
			{"q": "What is ModelViewSet?", "a": "A single class that gives you full CRUD (list, create, retrieve, update, destroy) for a model."}
		],
		"header": "MODULE 3 — VIEWSETS & ROUTERS",
		"header_icon": "🔧",
		"slide_num": "5 / 6"
	})
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor REST", "text": "You wrote a Serializer. You configured Token Auth." },
			{ "name": "Professor REST", "text": "But right now, you'd need to write 5 separate views just for basic CRUD." },
			{ "name": "Student", "text": "That sounds like a lot of repetition." },
			{ "name": "Professor REST", "text": "Exactly. That's why DRF gives you [color=#f0c674]ModelViewSet[/color]." },
			{ "name": "Professor REST", "text": "One class. Full CRUD. And a [color=#f0c674]Router[/color] auto-generates all your URLs." }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.3).timeout
	await _run_slide_quick_check(
		"What [b]CRUD routes[/b] does a DRF DefaultRouter automatically generate for a ViewSet ([b]list, detail, create, update, delete[/b])?",
		["CSS stylesheets", "All CRUD URL routes (list, detail, create, update, delete)", "SQLite database files"],
		1,
		"DefaultRouter wires all standard REST endpoints to your ViewSet automatically."
	)

	await _transition_from_teaching_to_ide(skip_ide)

	# ─── Challenge: ViewSet + Router ───
	if not skip_ide:
		var ui = await _ensure_challenge_ui()
		var ch_data = _make_challenge(
			"rest_viewset", "Build a ViewSet & Router", "django", "views.py",
			[],
		["In [b]views.py[/b], connect the Post data and serializer in a ViewSet. In [b]urls.py[/b], make it available under the [b]posts[/b] API route.", "Why: The ViewSet defines the resource behavior; the router connects that behavior to URL patterns."],
			"Type the ViewSet and Router...",
			[],
			"✅ Full REST API generated!\n  GET    /api/posts/      → List\n  POST   /api/posts/      → Create\n  GET    /api/posts/{id}/  → Retrieve\n  PUT    /api/posts/{id}/  → Update\n  DELETE /api/posts/{id}/  → Delete",
			"views.py or urls.py: The output identifies the file whose ViewSet or route requirement is incomplete.",
		[
			"The viewset needs a collection of Post records and the serializer that represents them.",
			"In the URL file, connect the router to the provided viewset using the route prefix requested by the task.",
			"Check that the API route uses the posts prefix and that both files reference the supplied classes."
		])
		ch_data["files"] = {
			"views.py": "from rest_framework.viewsets import ModelViewSet\nfrom .models import Post\nfrom .serializers import PostSerializer\n\nclass PostViewSet(ModelViewSet):\n    # TODO: Set the queryset to all Post objects\n    queryset = \n    # TODO: Set the serializer class\n    serializer_class = \n",
			"urls.py": "from rest_framework.routers import DefaultRouter\nfrom .views import PostViewSet\n\nrouter = DefaultRouter()\n# TODO: Register the PostViewSet with the prefix 'posts'\n\n\nurlpatterns = router.urls\n"
		}
		ch_data["project_tree"] = {"venv": {}, "mysite": {"settings.py": "file", "urls.py": "file"}, "blog": {"__init__.py": "file", "models.py": "file", "serializers.py": "file", "views.py": "file", "urls.py": "file"}, "manage.py": "file"}
		ch_data["active_file"] = "views.py"
		ch_data["expected_answers"] = {
			"views.py": ["queryset = Post.objects.all()\nserializer_class = PostSerializer"],
			"urls.py": ["router.register('posts', PostViewSet)", "router.register(\"posts\", PostViewSet)"]
		}
		ch_data["validation_mode"] = "server_ast"
		ch_data["solution_files"] = {
			"views.py": "from rest_framework.viewsets import ModelViewSet\nfrom .models import Post\nfrom .serializers import PostSerializer\n\nclass PostViewSet(ModelViewSet):\n    queryset = Post.objects.all()\n    serializer_class = PostSerializer",
			"urls.py": "from rest_framework.routers import DefaultRouter\nfrom .views import PostViewSet\n\nrouter = DefaultRouter()\nrouter.register('posts', PostViewSet)\n\nurlpatterns = router.urls"
		}
		ch_data["interactive_steps"] = [{"title": "Configure the ViewSet", "description": "Connect the [b]Post[/b] records and their serializer to PostViewSet in [b]views.py[/b].", "trigger": "code_contains", "validator_value": "(?sm)^class\\s+PostViewSet\\s*\\(\\s*ModelViewSet\\s*\\)\\s*:[\\s\\S]*?^[ \\t]+queryset\\s*=\\s*Post\\.objects\\.all\\s*\\(\\s*\\)[\\s\\S]*?^[ \\t]+serializer_class\\s*=\\s*PostSerializer", "validator_file": "views.py", "hints": ["The ViewSet needs a source of Post records.", "Use the imported model manager to describe the collection.", "The class and its two settings must be correctly nested in views.py."]}, {"title": "Register the API route", "description": "Connect the router's posts endpoint to PostViewSet in [b]urls.py[/b].", "trigger": "code_contains", "validator_value": "(?m)^router\\.register\\s*\\(\\s*.posts.\\s*,\\s*PostViewSet\\s*\\)", "validator_file": "urls.py", "hints": ["The URL wiring belongs in urls.py.", "Use the router and imported ViewSet provided in the starter.", "Connect the endpoint prefix required by this task to the Post ViewSet."]}]
		ui.load_challenge(ch_data)
		if ui.has_method("is_intro_active") and ui.is_intro_active():
			await ui.intro_dismissed
		_show_challenge_canvas()
		ui.lock_typing(true)

		if dialogue_box:
			_show_dialogue_with_log(dialogue_box, [
				{ "name": "Professor REST", "text": "One file describes the records and serializer. The other connects a URL prefix to the ViewSet." },
				{ "name": "Professor REST", "text": "Check both tabs before running the challenge; each file completes a different part of the API." }
			])
			await dialogue_box.dialogue_finished

		ui.lock_typing(false)
		await _await_challenge_done(ui)

		if dialogue_box:
			_show_dialogue_with_log(dialogue_box, [
				{ "name": "Professor REST", "text": "That's it. Two files. Five API endpoints. Fully functional CRUD." },
				{ "name": "Professor REST", "text": "This is how production Django REST APIs are built." },
				{ "name": "Professor REST", "text": "Serializers. Authentication. ViewSets. You now build [color=#f0c674]systems[/color], not pages." }
			])
			await dialogue_box.dialogue_finished


#  HELPERS — Identical to other professor controllers
# ══════════════════════════════════════════════════════════════════════

const CHALLENGE_SOURCES := {
	"rest_serializer": "Django 6.1 Docs (Ch. 3.21, pp. 758-772) | https://www.django-rest-framework.org/api-guide/serializers/",
	"rest_token_auth": "Django 6.1 Docs (Ch. 3.10.1, pp. 539-546) | https://www.django-rest-framework.org/api-guide/authentication/",
	"rest_viewset": "Django 6.1 Docs (Ch. 3.6.2, pp. 420-425) | https://www.django-rest-framework.org/api-guide/viewsets/"
}

func _make_challenge(id: String, title: String, topic: String, file_name: String,
	code_lines: Array, mission_steps: Array, placeholder: String,
	expected_answers: Array, correct_output: String, error_output: String,
	progressive_hints: Array = []) -> Dictionary:
	
	var base_hint = progressive_hints[0] if progressive_hints.size() > 0 else "Read the professor's instructions carefully."

	return {
		"id": id,
		"source": CHALLENGE_SOURCES.get(id, ""),
		"title": title,
		"topic": topic,
		"type": "free_type",
		"file_name": file_name,
		"code_lines": code_lines,
		"mission_steps": mission_steps,
		"placeholder": placeholder,
		"expected_answers": expected_answers,
		"correct_output": correct_output,
		"error_output": error_output,
		"progressive_hints": progressive_hints,
		"show_output": true,
		"output_type": "browser" if topic in ["html", "css", "django"] else "terminal",
		"hint": base_hint,
		"timed": false
	}

func _get_dialogue_box():
	var boxes = get_tree().get_nodes_in_group("dialogue_box")
	if boxes.size() > 0:
		return boxes[0]
	var root = get_tree().current_scene
	for child in root.get_children():
		if child.has_method("start") and child is CanvasLayer:
			return child
	var instance = DIALOGUE_BOX_SCENE.instantiate()
	root.add_child(instance)
	return instance

func _log_dialogue(lines: Array):
	for line in lines:
		_dialogue_log.append(line)

func _show_dialogue_with_log(dbox, lines: Array):
	_log_dialogue(lines)
	dbox.start(lines)

func _show_fullscreen_image(texture: Texture2D) -> void:
	_ensure_teaching_canvas()
	var img_rect = _teaching_canvas.get_node_or_null("TextureRect")
	if img_rect:
		img_rect.texture = texture
		img_rect.visible = true
	var placeholder = _teaching_canvas.get_node_or_null("PlaceholderPanel")
	if placeholder:
		placeholder.visible = false
	_teaching_canvas.visible = true

func _show_placeholder_image(text: String) -> void:
	_ensure_teaching_canvas()
	var img_rect = _teaching_canvas.get_node_or_null("TextureRect")
	if img_rect:
		img_rect.visible = false
	var placeholder = _teaching_canvas.get_node_or_null("PlaceholderPanel")
	if not placeholder:
		placeholder = _create_placeholder_panel()
		_teaching_canvas.add_child(placeholder)
	var lbl = placeholder.find_child("Text", true, false)
	if lbl is Label:
		(lbl as Label).text = text
	placeholder.visible = true
	_teaching_canvas.visible = true

func _hide_fullscreen_image() -> void:
	if _teaching_canvas:
		var ct = _teaching_canvas.get_node_or_null("CenteredTextLabel")
		if ct:
			ct.queue_free()
		_teaching_canvas.visible = false

func _ensure_teaching_canvas() -> void:
	if _teaching_canvas:
		return
	_teaching_canvas = CanvasLayer.new()
	_teaching_canvas.layer = 5
	_teaching_canvas.name = "ProfRESTTeachingCanvas"
	get_tree().current_scene.add_child(_teaching_canvas)

	var bg = ColorRect.new()
	bg.name = "Background"
	bg.color = Color(0, 0, 0, 1.0)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	_teaching_canvas.add_child(bg)

	var img_rect = TextureRect.new()
	img_rect.name = "TextureRect"
	img_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	img_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_teaching_canvas.add_child(img_rect)

func _create_placeholder_panel() -> CenterContainer:
	var slide_scene := load("res://Scenes/UI/lecture_slide_ui.tscn") as PackedScene
	if slide_scene:
		var inst := slide_scene.instantiate() as CenterContainer
		if inst:
			inst.name = "PlaceholderPanel"
			return inst
	return CenterContainer.new()

func _run_slide_fill_blank(masked_code: String, full_code: String, chips: Array, correct_index: int, goal_prompt: String = "") -> void:
	if not _teaching_canvas:
		return
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor REST", "text": "Quick check on this snippet — pick the missing keyword chip to complete it!" }
		])
		await dialogue_box.dialogue_finished
	var placeholder = _teaching_canvas.get_node_or_null("PlaceholderPanel")
	if placeholder and placeholder.has_method("run_fill_blank"):
		await placeholder.run_fill_blank(masked_code, full_code, chips, correct_index, goal_prompt)


func _run_slide_quick_check(question: String, options: Array, correct_index: int, explanation: String = "") -> void:
	if not _teaching_canvas:
		return
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor REST", "text": "Before we jump into coding, let's do a quick check on what we just covered!" }
		])
		await dialogue_box.dialogue_finished
	var placeholder = _teaching_canvas.get_node_or_null("PlaceholderPanel")
	if placeholder and placeholder.has_method("run_quick_check"):
		await placeholder.run_quick_check(question, options, correct_index, explanation)


func _show_teaching_slide(slide_data: Dictionary) -> void:
	if _challenge_canvas and is_instance_valid(_challenge_canvas):
		_challenge_canvas.visible = false
	_ensure_teaching_canvas()
	var img_rect = _teaching_canvas.get_node_or_null("TextureRect")
	if img_rect:
		img_rect.visible = false

	var placeholder = _teaching_canvas.get_node_or_null("PlaceholderPanel")
	if not placeholder:
		placeholder = _create_placeholder_panel()
		_teaching_canvas.add_child(placeholder)

	var icon_lbl = placeholder.find_child("SlideIcon", true, false)
	if icon_lbl is Label:
		icon_lbl.text = slide_data.get("icon", "📖")

	var title_lbl = placeholder.find_child("SlideTitle", true, false)
	if title_lbl is Label:
		title_lbl.text = slide_data.get("title", "")

	var subtitle_lbl = placeholder.find_child("SlideSubtitle", true, false)
	if subtitle_lbl is Label:
		var sub = slide_data.get("subtitle", "")
		subtitle_lbl.text = sub
		subtitle_lbl.visible = sub != ""

	var bullets_rtl = placeholder.find_child("SlideBullets", true, false)
	if bullets_rtl is RichTextLabel:
		var bullet_arr: Array = slide_data.get("bullets", [])
		if bullet_arr.size() > 0:
			var bb = ""
			for b in bullet_arr:
				bb += "[color=#7dacf0]  ●[/color]  " + GlossaryData.auto_link(b) + "\n"
			bullets_rtl.text = bb.strip_edges()
			bullets_rtl.visible = true
			if not bullets_rtl.meta_clicked.is_connected(_on_slide_glossary_clicked):
				bullets_rtl.meta_underlined = true
				bullets_rtl.meta_clicked.connect(_on_slide_glossary_clicked)
		else:
			bullets_rtl.visible = false

	var code_panel = placeholder.find_child("CodePanel", true, false)
	var code_text = placeholder.find_child("CodeText", true, false)
	var code_str: String = slide_data.get("code", "")
	if code_panel and code_text is Label:
		if code_str != "":
			code_text.text = code_str
			code_panel.visible = true
		else:
			code_panel.visible = false
	if placeholder.has_method("configure_snippet_preview"):
		placeholder.configure_snippet_preview(slide_data.get("snippet_preview", {}))
	if placeholder.has_method("configure_ask_prof"):
		placeholder.configure_ask_prof(slide_data.get("faq", []))
	if placeholder.has_method("configure_log_button"):
		placeholder.configure_log_button(true)
	if placeholder.has_signal("log_requested") and not placeholder.log_requested.is_connected(_toggle_log_overlay):
		placeholder.log_requested.connect(_toggle_log_overlay)

	var slide_num_lbl = placeholder.find_child("SlideNum", true, false)
	if slide_num_lbl is Label:
		slide_num_lbl.text = slide_data.get("slide_num", "")

	var header_title = placeholder.find_child("HeaderTitle", true, false)
	if header_title is Label:
		header_title.text = slide_data.get("header", "LECTURE SLIDE")

	var header_icon = placeholder.find_child("HeaderIcon", true, false)
	if header_icon is Label:
		header_icon.text = slide_data.get("header_icon", "📡")

	var ref_lbl = placeholder.find_child("ReferenceLabel", true, false)
	if ref_lbl is Label:
		var ref_text = slide_data.get("reference", "")
		ref_lbl.text = ref_text
		ref_lbl.visible = ref_text != ""

	var legacy = placeholder.find_child("Text", true, false)
	if legacy is Label:
		legacy.visible = false

	placeholder.visible = true
	_teaching_canvas.visible = true


# ── Dialogue Log Overlay UI ──────────────────────────────────────────

func _create_log_button(parent_canvas: CanvasLayer):
	if parent_canvas.find_child("LogButton", true, false):
		return
	var btn = Button.new()
	btn.name = "LogButton"
	btn.text = "📜 Log"
	btn.custom_minimum_size = Vector2(78, 30)
	btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER

	var pixel_font = preload("res://Textures/Fonts/Pixelify_Sans/PixelifySans-VariableFont_wght.ttf")
	btn.add_theme_font_override("font", pixel_font)
	btn.add_theme_font_size_override("font_size", 12)
	btn.add_theme_color_override("font_color", Color(0.86, 0.92, 1.0))
	btn.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0))

	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.11, 0.16, 0.27, 0.96)
	style.border_color = Color(0.36, 0.54, 0.88, 0.85)
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(6)
	btn.add_theme_stylebox_override("normal", style)

	var hover_style = style.duplicate()
	hover_style.bg_color = Color(0.18, 0.26, 0.42, 1.0)
	hover_style.border_color = Color(0.58, 0.76, 1.0, 1.0)
	btn.add_theme_stylebox_override("hover", hover_style)

	btn.pressed.connect(_toggle_log_overlay)

	var title_bar := _challenge_ui.get_node_or_null("IDEScreen/TitleBar") if is_instance_valid(_challenge_ui) else null
	if title_bar:
		title_bar.add_child(btn)
		var item_btn := title_bar.get_node_or_null("ItemButton")
		if item_btn:
			title_bar.move_child(btn, item_btn.get_index())
	else:
		btn.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		btn.offset_left = -92
		btn.offset_right = -14
		btn.offset_top = 6
		btn.offset_bottom = 36
		parent_canvas.add_child(btn)

func _toggle_log_overlay():
	if _log_overlay and is_instance_valid(_log_overlay):
		_log_overlay.visible = not _log_overlay.visible
		if _log_overlay.visible:
			_refresh_log_content()
		return

	_log_overlay = CanvasLayer.new()
	_log_overlay.layer = 70
	_log_overlay.name = "DialogueLogOverlay"
	get_tree().current_scene.add_child(_log_overlay)

	var backdrop = ColorRect.new()
	backdrop.name = "Backdrop"
	backdrop.color = Color(0, 0, 0, 0.6)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_log_overlay.add_child(backdrop)

	var panel = PanelContainer.new()
	panel.name = "LogPanel"
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.offset_left = -320
	panel.offset_right = 320
	panel.offset_top = -245
	panel.offset_bottom = 245

	var panel_style = StyleBoxFlat.new()
	panel_style.bg_color = Color(0.055, 0.08, 0.145, 0.97)
	panel_style.border_color = Color(0.34, 0.52, 0.88, 0.92)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(12)
	panel_style.shadow_color = Color(0, 0, 0, 0.5)
	panel_style.shadow_size = 16
	panel_style.shadow_offset = Vector2(0, 8)
	panel_style.set_content_margin_all(18)
	panel.add_theme_stylebox_override("panel", panel_style)
	_log_overlay.add_child(panel)

	var pixel_font = preload("res://Textures/Fonts/Pixelify_Sans/PixelifySans-VariableFont_wght.ttf")

	var vbox = VBoxContainer.new()
	vbox.name = "VBox"
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)

	var title_bar = HBoxContainer.new()
	title_bar.add_theme_constant_override("separation", 10)
	vbox.add_child(title_bar)

	var title_col = VBoxContainer.new()
	title_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_col.add_theme_constant_override("separation", 2)
	title_bar.add_child(title_col)

	var title = Label.new()
	title.text = "📜  Dialogue Log"
	title.add_theme_font_override("font", pixel_font)
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color(0.86, 0.93, 1.0))
	title_col.add_child(title)

	var subtitle = Label.new()
	subtitle.text = "Recent lecture & guidance transcript"
	subtitle.add_theme_font_override("font", pixel_font)
	subtitle.add_theme_font_size_override("font_size", 11)
	subtitle.add_theme_color_override("font_color", Color(0.58, 0.68, 0.84))
	title_col.add_child(subtitle)

	var close_btn = Button.new()
	close_btn.text = "✕"
	close_btn.custom_minimum_size = Vector2(34, 32)
	close_btn.add_theme_font_override("font", pixel_font)
	close_btn.add_theme_font_size_override("font_size", 14)
	var close_style = StyleBoxFlat.new()
	close_style.bg_color = Color(0.18, 0.11, 0.14, 0.95)
	close_style.border_color = Color(0.72, 0.3, 0.35, 0.85)
	close_style.set_border_width_all(1)
	close_style.set_corner_radius_all(6)
	var close_hover = close_style.duplicate()
	close_hover.bg_color = Color(0.32, 0.15, 0.18, 1.0)
	close_btn.add_theme_stylebox_override("normal", close_style)
	close_btn.add_theme_stylebox_override("hover", close_hover)
	close_btn.add_theme_color_override("font_color", Color(1.0, 0.78, 0.8))
	close_btn.pressed.connect(func(): _log_overlay.visible = false)
	title_bar.add_child(close_btn)

	var sep = HSeparator.new()
	sep.add_theme_color_override("separator", Color(0.24, 0.34, 0.56, 0.85))
	vbox.add_child(sep)

	var scroll = ScrollContainer.new()
	scroll.name = "LogScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)

	var log_vbox = VBoxContainer.new()
	log_vbox.name = "LogContent"
	log_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	log_vbox.add_theme_constant_override("separation", 6)
	scroll.add_child(log_vbox)

	var footer_btn = Button.new()
	footer_btn.text = "Close Log"
	footer_btn.custom_minimum_size = Vector2(0, 34)
	footer_btn.add_theme_font_override("font", pixel_font)
	footer_btn.add_theme_font_size_override("font_size", 13)
	var f_style = StyleBoxFlat.new()
	f_style.bg_color = Color(0.12, 0.18, 0.32, 0.96)
	f_style.border_color = Color(0.36, 0.54, 0.88, 0.88)
	f_style.set_border_width_all(1)
	f_style.set_corner_radius_all(8)
	footer_btn.add_theme_stylebox_override("normal", f_style)
	footer_btn.add_theme_color_override("font_color", Color(0.92, 0.96, 1.0))
	footer_btn.pressed.connect(func(): _log_overlay.visible = false)
	vbox.add_child(footer_btn)

	_refresh_log_content()

func _refresh_log_content():
	if not _log_overlay or not is_instance_valid(_log_overlay):
		return

	var log_content = _log_overlay.get_node_or_null("LogPanel/VBox/LogScroll/LogContent")
	if not log_content:
		return

	for child in log_content.get_children():
		child.queue_free()

	var challenge_active = _challenge_ui and is_instance_valid(_challenge_ui) and bool(_challenge_ui.get("_challenge_active"))

	for entry in _dialogue_log:
		var line_label = RichTextLabel.new()
		line_label.bbcode_enabled = true
		line_label.fit_content = true
		line_label.scroll_active = false
		line_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line_label.add_theme_font_size_override("normal_font_size", 13)

		var speaker = entry.get("name", "???")
		var text = entry.get("text", "")
		var name_color = "#a3c4f3" if speaker == "Professor REST" else "#c8e6c9"
		if challenge_active and (
			text.find("\n") != -1
			or text.find("GET") != -1
			or text.find("POST") != -1
			or text.find("PUT") != -1
			or text.find("DELETE") != -1
			or text.find("/") != -1
			or text.find("{") != -1
		):
			text = "[REDACTED - solve the challenge first!]"

		line_label.text = "[color=" + name_color + "][b]" + speaker + ":[/b][/color] [color=#d4d4d8]" + text + "[/color]"
		log_content.add_child(line_label)

	var scroll = _log_overlay.get_node_or_null("LogPanel/VBox/LogScroll")
	if scroll:
		await get_tree().process_frame
		scroll.scroll_vertical = scroll.get_v_scroll_bar().max_value

# ─── Glossary ────────────────────────────────────────────────────────────────
func _on_slide_glossary_clicked(meta) -> void:
	var term = str(meta).strip_edges().to_lower()
	var popup = GLOSSARY_POPUP_SCENE.new()
	get_tree().root.add_child(popup)
	popup.show_definition(term)

# ── Grade Evaluation & Backend ───────────────────────────────────────

func _on_wrong_attempt() -> void:
	_session_wrong_attempts += 1
	var minus_grade = _session_wrong_attempts * deduction_wrong_attempt
	print("[DEBUG] Prof REST: Wrong attempt #", _session_wrong_attempts, "! Added to raw grade: +", deduction_wrong_attempt, " (Total added: ", minus_grade, ")")

func _on_hint_used() -> void:
	_session_hints_used += 1
	var minus_grade = _session_hints_used * deduction_hint_used
	print("[DEBUG] Prof REST: Hint used #", _session_hints_used, "! Added to raw grade: +", deduction_hint_used, " (Total added: ", minus_grade, ")")

func _evaluate_and_finalize_grade() -> String:

	var final_grade = GradeCalculator.compute_grade(_session_wrong_attempts, _session_hints_used, deduction_wrong_attempt, deduction_hint_used)

	if is_learning_mode:
		character_data.update_learning_mode_grade("rest", final_grade)
		await _autosave_progress()
		if dialogue_box:
			dialogue_box.start([
				{ "name": "Professor REST", "text": "Learning mode session complete. Grade is %s." % GradeCalculator.grade_to_label(final_grade) }
			])
			await dialogue_box.dialogue_finished
		return "learning"
	if character_data:
		character_data.ch2_y3mid_final_grade = final_grade

	print("--- DEBUG REST GRADE EVALUATION ---")
	print("Wrong Attempts: ", _session_wrong_attempts, " | Hints Used: ", _session_hints_used)
	print("Raw Computed Grade: ", final_grade, " (", GradeCalculator.grade_to_label(final_grade), ")")
	print("------------------------------------")

	dialogue_box = _get_dialogue_box()

	if GradeCalculator.is_passing(final_grade):
		if character_data:
			character_data.ch2_y3mid_teaching_done = true
			character_data.ch2_y3mid_teaching_done_at = Time.get_datetime_string_from_system()
		_dispatch_rewards()
		if dialogue_box:
			dialogue_box.start([
				{ "name": "Professor REST", "text": "Your API is serving data flawlessly. Final grade: [color=#f0c674]" + GradeCalculator.grade_to_label(final_grade) + "[/color]." },
				{ "name": "Professor REST", "text": "You are now building systems, not just simple websites." }
			])
			await dialogue_box.dialogue_finished
		await _autosave_progress()
		return "pass"

	elif GradeCalculator.is_inc(final_grade):
		if character_data:
			character_data.ch2_y3mid_inc_triggered = true
		if player:
			player.can_move = false
			player.can_interact = false
		if dialogue_box:
			dialogue_box.start([
				{ "name": "Professor REST", "text": "Your endpoints are bleeding unauthorized data." },
				{ "name": "Professor REST", "text": "You are receiving an INC (4.0)." },
				{ "name": "Professor REST", "text": "Take the removal exam now. Prove you didn't just copy-paste your serializers." }
			])
			await dialogue_box.dialogue_finished

		var passed = await _launch_removal_exam()
		if passed:
			if character_data:
				character_data.ch2_y3mid_final_grade = 3.0
				character_data.ch2_y3mid_removal_passed = true
				character_data.ch2_y3mid_teaching_done = true
				character_data.ch2_y3mid_teaching_done_at = Time.get_datetime_string_from_system()
				character_data.ch2_y3mid_inc_triggered = false
			_dispatch_rewards()
			if dialogue_box:
				dialogue_box.start([
					{ "name": "Professor REST", "text": "You passed the removal exam. Final grade: [color=#f0c674]3.0[/color]." },
					{ "name": "Professor REST", "text": "Don't let your security slip like that again." }
				])
				await dialogue_box.dialogue_finished
			await _autosave_progress()
			return "inc_pass"
		else:
			if character_data:
				character_data.ch2_y3mid_final_grade = 5.0
				character_data.ch2_y3mid_removal_passed = false
				character_data.ch2_y3mid_teaching_done = false
				character_data.ch2_y3mid_inc_triggered = false
				character_data.ch2_y3mid_retake_count += 1
				character_data.ch2_y3mid_current_module = 0
			if dialogue_box:
				dialogue_box.start([
					{ "name": "Professor REST", "text": "You failed the removal exam. Final grade: [color=#f0c674]5.0[/color]." },
					{ "name": "Professor REST", "text": "You must retake my class from the beginning." }
				])
				await dialogue_box.dialogue_finished
			await _autosave_progress()
			return "inc_fail"

	else:
		if character_data:
			character_data.ch2_y3mid_final_grade = 5.0
			character_data.ch2_y3mid_retake_count += 1
			character_data.ch2_y3mid_current_module = 0
			character_data.ch2_y3mid_teaching_done = false
		if dialogue_box:
			dialogue_box.start([
				{ "name": "Professor REST", "text": "Your API is fundamentally broken. Final grade: [color=#f0c674]5.0 (FAILED)[/color]." },
				{ "name": "Professor REST", "text": "You must retake all modules from the beginning." }
			])
			await dialogue_box.dialogue_finished
		await _autosave_progress()
		return "fail"

func _dispatch_rewards() -> void:
	if not character_data: return
	var retake = character_data.ch2_y3mid_retake_count
	var credits_reward = 0
	match retake:
		0: credits_reward = reward_credits_retake_0
		1: credits_reward = reward_credits_retake_1
		2: credits_reward = reward_credits_retake_2
		3: credits_reward = reward_credits_retake_3
		_: credits_reward = reward_credits_retake_4_plus
	character_data.add_credits(credits_reward)
	print("ProfRESTController: Dispatched %d credits for retake %d" % [credits_reward, retake])

func _launch_removal_exam() -> bool:
	var canvas = CanvasLayer.new()
	canvas.layer = 75
	get_tree().current_scene.add_child(canvas)

	var quiz_instance = REMOVAL_QUIZ_SCENE.instantiate()
	quiz_instance.pass_score = removal_pass_score
	quiz_instance.quiz_count = 5
	
	quiz_instance.all_questions = [
		{
			"question": "What is the standard format for sending raw structured data over an API?",
			"options": ["A) XML", "B) JSON", "C) HTML", "D) CSV"],
			"correct": 1
		},
		{
			"question": "Which Django REST Framework class converts Models into JSON and back?",
			"options": ["A) JSONConverter", "B) Objectifier", "C) ModelSerializer", "D) TokenAuthenticator"],
			"correct": 2
		},
		{
			"question": "What is the primary method used to secure a stateless API without using session cookies?",
			"options": ["A) TokenAuthentication", "B) Form Validation", "C) Database Locks", "D) CSRF Tokens"],
			"correct": 0
		},
		{
			"question": "Which DRF class handles List, Retrieve, Create, Update, and Delete in a single class?",
			"options": ["A) APIView", "B) GenericAPI", "C) DetailView", "D) ModelViewSet"],
			"correct": 3
		},
		{
			"question": "Which DRF feature auto-generates all URLs for a ModelViewSet?",
			"options": ["A) urls.py", "B) LinkResolver", "C) Object Mapper", "D) Router"],
			"correct": 3
		}
	]
	
	canvas.add_child(quiz_instance)
	var score = await quiz_instance.quiz_completed
	var passed = score >= removal_pass_score
	
	canvas.queue_free()
	return passed

func _autosave_progress():
	var sm = get_node_or_null("/root/SaveManager")
	if sm:
		sm.save_game(true, "Saving progress...")

	if player:
		player.can_move = false
		player.block_ui_input = true
		player.set_physics_process(false)

	var LoadingOverlay = load("res://Scripts/UI/loading_overlay.gd")
	var overlay = LoadingOverlay.create(get_tree(), "Auto Saving, please wait...")
	await get_tree().create_timer(2.5).timeout
	if is_instance_valid(overlay):
		await overlay.dismiss()

	if player:
		player.can_move = true
		player.block_ui_input = false
		player.set_physics_process(true)
