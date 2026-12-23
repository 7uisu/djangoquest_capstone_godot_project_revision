# ch2_professor_query_controller.gd — Year 2 Semester 2 Professor Controller
# Manages the teach-code-teach-code flow for Professor Query (Models, ORM & Databases)
# Wired to NPCMaleCollegeProf03 via college_map_manager.gd
#
# Flow:
#   Player interacts with NPCMaleCollegeProf03 → gate check (Y1S1+Y1S2+Y2S1 required) →
#   lecture prompt → 4 modules of (Teaching slides + dialogue) then IDE coding
#   challenges → Mark ch2_y2s2_teaching_done = true
#
# Semester 2 Modules:
#   Module 1 — Models & Migrations
#   Module 2 — Django ORM (QuerySets)
#   Module 3 — Admin Panel
#   Module 4 — MVT Flow (Review)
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
	# Index 0 — first time (normal intro, handled by existing code)
	[],
	# Index 1 — retake 1
	[{ "name": "Professor Query", "text": "Back again. Let's review the data layer from scratch." }],
	# Index 2 — retake 2
	[
		{ "name": "Professor Query", "text": "Two attempts now." },
		{ "name": "Professor Query", "text": "Pay closer attention to migrations and querysets this time." }
	],
	# Index 3 — retake 3+
	[
		{ "name": "Professor Query", "text": "I've seen students struggle with the ORM before." },
		{ "name": "Professor Query", "text": "But persistence is a valid algorithm. One more time." }
	]
]

# ── Interaction Handler ───────────────────────────────────────────────

func _on_professor_interacted():
	print("ProfQueryController: _on_professor_interacted() called!")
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
	if character_data and character_data.get("ch2_y2s2_inc_triggered"):
		_cutscene_running = true
		if player:
			player.can_move = false
			player.can_interact = false
		if dialogue_box:
			dialogue_box.start([
				{ "name": "Professor Query", "text": "You still have an INC (4.0) unresolved." },
				{ "name": "Professor Query", "text": "Take the removal exam now." }
			])
			await dialogue_box.dialogue_finished
			
		var passed = await _launch_removal_exam()
		if passed:
			character_data.ch2_y2s2_removal_passed = true
			character_data.ch2_y2s2_teaching_done = true
			character_data.ch2_y2s2_teaching_done_at = Time.get_datetime_string_from_system()
			character_data.ch2_y2s2_inc_triggered = false
			character_data.ch2_y2s2_final_grade = 3.0
			_dispatch_rewards()
			
			if dialogue_box:
				dialogue_box.start([
					{ "name": "Professor Query", "text": "You passed. Grade finalized at [color=#f0c674]3.0[/color]." },
					{ "name": "Professor Query", "text": "Do not fail me again." }
				])
				await dialogue_box.dialogue_finished
		else:
			character_data.ch2_y2s2_removal_passed = false
			character_data.ch2_y2s2_teaching_done = false
			character_data.ch2_y2s2_inc_triggered = false
			character_data.ch2_y2s2_retake_count += 1
			character_data.ch2_y2s2_current_module = 0
			character_data.ch2_y2s2_final_grade = 5.0
			
			if dialogue_box:
				dialogue_box.start([
					{ "name": "Professor Query", "text": "You failed the removal exam. Grade is [color=#f0c674]5.0[/color]." },
					{ "name": "Professor Query", "text": "You must retake my class from the beginning." }
				])
				await dialogue_box.dialogue_finished
		
		if player:
			player.can_move = true
			player.can_interact = true
		_cutscene_running = false
		return
	
	# ── Gate: Must complete Y1S1, Y1S2, AND Y2S1 first ────────
	var has_markup = character_data and character_data.ch2_y1s1_teaching_done
	var has_syntax = character_data and character_data.ch2_y1s2_teaching_done
	var has_view = character_data and character_data.ch2_y2s1_teaching_done
	
	if not (has_markup and has_syntax and has_view):
		if dialogue_box:
			dialogue_box.start([
				{ "name": "Professor Query", "text": "You're not ready for my class yet." },
				{ "name": "Professor Query", "text": "You need to finish [color=#f0c674]Professor Markup[/color], [color=#f0c674]Professor Syntax[/color], and [color=#f0c674]Professor View[/color] first." },
				{ "name": "Professor Query", "text": "Come back when you've completed all three." }
			])
		return
	
	# ── Post-completion dialogue ──────────────────────────────────
	if character_data and character_data.ch2_y2s2_teaching_done:
		if dialogue_box:
			dialogue_box.start([
				{ "name": "Professor Query", "text": "You've completed all my lessons for this semester." },
				{ "name": "Professor Query", "text": "[color=#f0c674]Models[/color], [color=#f0c674]ORM[/color], [color=#f0c674]Admin Panel[/color], [color=#f0c674]MVT Flow[/color]. The database layer is yours." },
				{ "name": "Professor Query", "text": "Do not let your data corrupt. Move forward." }
			])
		return
	
	# ── Retake dialogue ───────────────────────────────────────────
	if dialogue_box and character_data:
		var retake_count = character_data.ch2_y2s2_retake_count
		if retake_count > 0:
			var dialogue_index = min(retake_count, retake_dialogues.size() - 1)
			var dialogue_lines = retake_dialogues[dialogue_index]
			if dialogue_lines.size() > 0:
				dialogue_box.start(dialogue_lines)
				await dialogue_box.dialogue_finished
	
	# ── Lecture prompt ────────────────────────────────────────────
	if dialogue_box:
		var current_mod = 0
		if character_data:
			current_mod = character_data.ch2_y2s2_current_module
		
		var mod_names = ["Models & Migrations", "Django ORM", "Admin Panel", "MVT Flow"]
		var mod_label = mod_names[current_mod] if current_mod < mod_names.size() else "the lesson"
		
		var lines = [{
			"name": "Professor Query",
			"text": "Ready for the lecture on " + mod_label + "?",
			"choices": ["Yes", "Not yet"]
		}]
		
		dialogue_box.choice_selected.connect(_on_lecture_choice, CONNECT_ONE_SHOT)
		dialogue_box.start(lines)

func _on_lecture_choice(choice_index: int):
	print("ProfQueryController: choice_index = ", choice_index)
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
		current_module = character_data.ch2_y2s2_current_module
	
	_session_wrong_attempts = 0
	_session_hints_used = 0
	
	if is_learning_mode:
		current_module = 0
	
	# ─── DEBUG SKIP IDE ────────────────────────────────────────────
	# @TODO: CHANGE THIS TO false WHEN DONE TESTING
	var DEBUG_SKIP_IDE: bool = character_data.is_dev_skip("prof_query", false) if character_data else false
	# ─── END OF DEBUG SKIP IDE ────────────────────────────────────
	
	_challenge_canvas = null
	_challenge_ui = null
	
	# ─── Run modules from current progress ────────────────────────
	
	if current_module <= 0:
		await _play_module_1_models(DEBUG_SKIP_IDE)
		if character_data:
			character_data.ch2_y2s2_current_module = 1
	
	if current_module <= 1:
		await _play_module_2_orm(DEBUG_SKIP_IDE)
		if character_data:
			character_data.ch2_y2s2_current_module = 2
	
	if current_module <= 2:
		await _play_module_3_admin(DEBUG_SKIP_IDE)
		if character_data:
			character_data.ch2_y2s2_current_module = 3
	
	if current_module <= 3:
		await _play_module_4_mvt(DEBUG_SKIP_IDE)
		if character_data:
			character_data.ch2_y2s2_current_module = 4
	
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
		character_data.ch2_y2s2_wrong_attempts = _session_wrong_attempts
		character_data.ch2_y2s2_hints_used = _session_hints_used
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
				{ "name": "Professor Query", "text": "Database migrations applied. Models normalized." },
				{ "name": "Professor Query", "text": "You now understand [color=#f0c674]models[/color], [color=#f0c674]ORM queries[/color], [color=#f0c674]admin registration[/color], and the [color=#f0c674]MVT flow[/color]." },
				{ "name": "Professor Query", "text": "These aren't just topics. They're the data backbone of every Django application." },
				{ "name": "Professor Query", "text": "Year 2 complete. Do not let your data corrupt." }
			])
			await dialogue_box.dialogue_finished
			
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
		if qm.has_method("refresh_college_quest"):
			qm.refresh_college_quest()

# ── Teaching slides (Ch1-style) + lazy IDE ────────────────────────────

func _before_teaching_slides() -> void:
	if _challenge_canvas and is_instance_valid(_challenge_canvas):
		_challenge_canvas.visible = false

func _transition_from_teaching_to_ide(skip_ide: bool) -> void:
	if skip_ide:
		_hide_fullscreen_image()
		return
	await _ensure_challenge_ui()
	# Keep canvas hidden — it will be shown AFTER load_challenge() populates it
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
#  MODULE 1 — Models & Migrations
# ══════════════════════════════════════════════════════════════════════

func _play_module_1_models(skip_ide: bool):
	dialogue_box = _get_dialogue_box()
	_before_teaching_slides()
	
	# ─── Teaching Slide 1: What are Models ─────────────────────────
	_show_teaching_slide({
		"icon": "🗄️",
		"title": "Django Models",
		"subtitle": "Your database, defined in Python",
		"bullets": [
			"[b]Models[/b] define your database structure using Python classes.",
			"Each model class = One database table.",
			"Each class attribute = One database column.",
			"Django auto-generates SQL from your Models."
		],
		"code": "class Student(models.Model):\n    name = models.CharField(max_length=100)\n    grade = models.CharField(max_length=2)",
		"snippet_preview": {
			"lang": "models.py",
			"preview_title": "Generated Table",
			"theme": "dark",
			"bbcode": "[color=#7ee787]TABLE app_student (\n  id INTEGER PRIMARY KEY,\n  name VARCHAR(100),\n  grade VARCHAR(2)\n)[/color]"
		},
		"faq": [
			{"q": "Do I need to write an id field manually?", "a": "No! Django automatically creates an auto-incrementing id primary key for every model."},
			{"q": "Why inherit from models.Model?", "a": "It gives your Python class all of Django's ORM database methods like .save() and .objects."}
		],
		"header": "MODULE 1 — MODELS & MIGRATIONS",
		"header_icon": "🗃️",
		"slide_num": "1 / 10"
	})
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor Query", "text": "Welcome. This semester, we deal with data." },
			{ "name": "Professor Query", "text": "Every application needs a way to store and organize information." },
			{ "name": "Student", "text": "So we write SQL?" },
			{ "name": "Professor Query", "text": "No. That's the old way." },
			{ "name": "Professor Query", "text": "In Django, we use [color=#f0c674]Models[/color] to define database tables using Python classes." },
			{ "name": "Professor Query", "text": "One class equals one table. Each attribute is a column. Clean and simple." }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.2).timeout
	
	# ─── Teaching Slide 2: Migrations ─────────────────────────
	_show_teaching_slide({
		"icon": "🔄",
		"title": "Migrations",
		"subtitle": "Version control for your database",
		"bullets": [
			"[b]python manage.py makemigrations[/b]",
			"→ Creates instructions for database changes.",
			"[b]python manage.py migrate[/b]",
			"→ Applies those instructions to the actual database."
		],
		"code": "python manage.py makemigrations\npython manage.py migrate",
		"snippet_preview": {
			"lang": "terminal",
			"preview_title": "Migration Log",
			"theme": "dark",
			"bbcode": "[color=#7ee787]Migrations for 'app': 0001_initial.py\nApplying app.0001_initial... OK[/color]"
		},
		"faq": [
			{"q": "What is the difference between makemigrations and migrate?", "a": "makemigrations creates the migration blueprint file; migrate actually updates the database."},
			{"q": "When should I run these commands?", "a": "Any time you add, remove, or change a field on a model in models.py."}
		],
		"header": "MODULE 1 — MODELS & MIGRATIONS",
		"header_icon": "🗃️",
		"slide_num": "2 / 10"
	})
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor Query", "text": "Writing the Python class isn't enough. You need to tell the database to actually create the table." },
			{ "name": "Student", "text": "How do we do that?" },
			{ "name": "Professor Query", "text": "Two commands. [color=#f0c674]makemigrations[/color] prepares the changes. [color=#f0c674]migrate[/color] applies them." },
			{ "name": "Professor Query", "text": "Think of migrations like version control for your database." },
			{ "name": "Professor Query", "text": "Now let's see if you can define a model field." }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.3).timeout
	
	await _run_slide_quick_check(
		"Which command applies pending migration files to the database?",
		["python manage.py makemigrations", "python manage.py migrate", "python manage.py runserver"],
		1,
		"migrate executes the SQL changes in your database."
	)

	await _transition_from_teaching_to_ide(skip_ide)
	
	# ─── Coding Challenge ─────────────────────────────────────────
	if skip_ide:
		return
	
	var ui = await _ensure_challenge_ui()
	var ch_data = _make_challenge(
		"query_model", "Define a Model Field", "python", "models.py",
		["from django.db import models", "", "class Student(models.Model):", "    # Define a name field using a CharField with max_length=100", "    "],
		["In [b]models.py[/b], add the student's name as bounded text with a maximum length of [b]100 characters[/b].", "Why: A model field becomes part of the database schema and determines what kind of value the column stores."],
		"Type the field definition here...",
		[
			"name = models.CharField(max_length=100)",
			"name=models.CharField(max_length=100)"
		],
		"✅ Success! Table column 'name' defined.\n  Column type: VARCHAR(100)\n  Nullable: False",
		"models.py: Check the field name, text-field type, and required length setting.",
		[
			"Model attributes describe individual database columns.",
			"This value is short text with a fixed maximum length, so look at Django's bounded text field.",
			"Apply the 100-character limit stated in the Step using the field's length option."
		])
	ch_data["validation_mode"] = "server_ast"
	ch_data["solution_code"] = "from django.db import models\n\nclass Student(models.Model):\n    name = models.CharField(max_length=100)"
	
	ch_data["project_tree"] = {"venv": {}, "mysite": {"__init__.py": "file", "asgi.py": "file", "settings.py": "file", "urls.py": "file", "wsgi.py": "file"}, "blog": {"__init__.py": "file", "admin.py": "file", "apps.py": "file", "models.py": "file", "tests.py": "file", "views.py": "file"}, "manage.py": "file"}
	ui.load_challenge(ch_data)
	_show_challenge_canvas()
	if ui.has_method("is_intro_active") and ui.is_intro_active():
		await ui.intro_dismissed
	ui.lock_typing(true)
	
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor Query", "text": "Use the format [color=#f0c674]field_name = models.FieldType(param=value)[/color]." },
			{ "name": "Professor Query", "text": "Define a [color=#f0c674]name[/color] field using [color=#f0c674]models.CharField[/color]." },
			{ "name": "Professor Query", "text": "Set the [color=#f0c674]max_length[/color] parameter to 100." }
		])
		await dialogue_box.dialogue_finished
	
	ui.lock_typing(false)
	
	await _await_challenge_done(ui)
	
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor Query", "text": "Good. That column can now hold up to 100 characters of text." },
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.2).timeout
	
	# ─── Teaching Slide 2.1: Database Backends ─────────────────────────
	_show_teaching_slide({
		"icon": "🗄️",
		"title": "Database Backends",
		"subtitle": "SQLite vs PostgreSQL",
		"bullets": [
			"[b]SQLite[/b] comes built into Django by default. It's stored as a simple file (db.sqlite3).",
			"Perfect for local development.",
			"[b]PostgreSQL[/b] or [b]MySQL[/b] is what you use in production.",
			"You configure this inside [b]settings.py[/b]!"
		],
		"code": "DATABASES = {\n    'default': {\n        'ENGINE': 'django.db.backends.sqlite3',\n        'NAME': BASE_DIR / 'db.sqlite3',\n    }\n}",
		"snippet_preview": {
			"lang": "settings.py",
			"preview_title": "DB Connection",
			"theme": "dark",
			"bbcode": "[color=#7ee787]Engine: SQLite 3\nFile:   ./db.sqlite3 (Connected)[/color]"
		},
		"header": "MODULE 1 — MODELS & MIGRATIONS",
		"header_icon": "🗃️",
		"slide_num": "3 / 10"
	})
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor Query", "text": "Out of the box, Django is configured to use [color=#f0c674]SQLite[/color]." },
			{ "name": "Professor Query", "text": "It's lightweight. But when you deploy to production, you will usually swap it out for PostgreSQL." },
			{ "name": "Professor Query", "text": "Now, let's test your structural intuition before moving on to Relationships." }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.3).timeout

	await _run_slide_fill_blank(
		"author = models.ForeignKey(Author, on_delete=models.[ ____ ])",
		"author = models.ForeignKey(Author, on_delete=models.CASCADE)",
		["CASCADE", "CharField", "Filter"],
		0,
		"Goal: Automatically delete related posts when the Author is deleted"
	)

	await _transition_from_teaching_to_ide(skip_ide)
	
	# ─── Coding Challenge 1.2: Guess the Field Minigame ────────────
	if not skip_ide:
		ui = await _ensure_challenge_ui()
		ch_data = _make_challenge(
			"query_guess_fields", "Guess The Field Mapping", "python", "models.py",
			[
				"from django.db import models", 
				"", 
				"class Book(models.Model):",
				"    # 1. Stores a short Title string (max length 200)",
				"    title = ",
				"",
				"    # 2. Stores a gigantic text block (unlimited length)",
				"    synopsis = ",
				"",
				"    # 3. Stores True or False",
				"    is_published = ",
				""
			],
			["In [b]models.py[/b], choose fields for a [b]short title[/b], [b]long synopsis[/b], and [b]true/false publication state[/b].", "Why: Choosing a field based on the data prevents truncation and gives the database the right value type."],
			"Type the field declarations here...",
			[],
			"✅ Success! Fields mapped properly to VARCHAR, TEXT, and BOOLEAN.",
			"models.py: Check the title, synopsis, and publication fields against their requested data types.",
		[
			"Match each field to the kind of data it stores: bounded text, unrestricted text, or a Boolean value.",
			"The title needs a maximum length; the synopsis does not. The publication flag stores true/false.",
			"Choose a bounded text field for the title, a long-text field for the synopsis, and a true/false field for publication status."
		])
		ch_data["files"] = {
			"models.py": "from django.db import models\n\nclass Book(models.Model):\n    # 1. Stores a short Title string (max length 200)\n    title = \n\n    # 2. Stores a gigantic text block (unlimited length)\n    synopsis = \n\n    # 3. Stores True or False\n    is_published = \n"
		}
		ch_data["active_file"] = "models.py"
		ch_data["starter_code"] = ""
		ch_data["expected_answers"] = {
			"models.py": [
				"    title = models.CharField(max_length=200)\n\n    # 2. Stores a gigantic text block (unlimited length)\n    synopsis = models.TextField()\n\n    # 3. Stores True or False\n    is_published = models.BooleanField()",
				"    title = models.CharField(max_length=200)\n\n    # 2. Stores a gigantic text block (unlimited length)\n    synopsis = models.TextField()\n\n    # 3. Stores True or False\n    is_published = models.BooleanField(default=False)"
			]
		}
		ch_data["validation_mode"] = "server_ast"
		ch_data["solution_files"] = {
			"models.py": "from django.db import models\n\nclass Book(models.Model):\n    title = models.CharField(max_length=200)\n    synopsis = models.TextField()\n    is_published = models.BooleanField()"
		}
		ch_data["project_tree"] = {"venv": {}, "mysite": {"__init__.py": "file", "settings.py": "file", "urls.py": "file"}, "blog": {"__init__.py": "file", "admin.py": "file", "migrations": {"0001_initial.py": "file"}, "models.py": "file", "views.py": "file"}, "db.sqlite3": "file", "manage.py": "file"}
		ui.load_challenge(ch_data)
		_show_challenge_canvas()
		if ui.has_method("is_intro_active") and ui.is_intro_active():
			await ui.intro_dismissed
		ui.lock_typing(true)
		
		if dialogue_box:
			_show_dialogue_with_log(dialogue_box, [
				{ "name": "Professor Query", "text": "Use the format [color=#f0c674]models.FieldType()[/color] to fill the blanks." },
				{ "name": "Professor Query", "text": "You will need [color=#f0c674]CharField[/color], [color=#f0c674]TextField[/color], and [color=#f0c674]BooleanField[/color]." },
			])
			await dialogue_box.dialogue_finished
		
		ui.lock_typing(false)
		await _await_challenge_done(ui)
	
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor Query", "text": "Perfect. Moving along." }
		])
		await dialogue_box.dialogue_finished

	# ─── Teaching Slide 2.2: DB Relationships ─────────────────────────
	_show_teaching_slide({
		"icon": "🔗",
		"title": "Database Relationships",
		"subtitle": "Connecting your tables",
		"bullets": [
			"[b]One-to-Many (ForeignKey)[/b]: One Author has Many Books.",
			"[b]One-to-One (OneToOneField)[/b]: One User has One Profile.",
			"[b]Many-to-Many (ManyToManyField)[/b]: Many Students take Many Courses."
		],
		"code": "author = models.ForeignKey(Author, on_delete=models.CASCADE)",
		"snippet_preview": {
			"lang": "models.py",
			"preview_title": "Relation Preview",
			"theme": "dark",
			"bbcode": "[color=#7ee787]Author (1) ──▶ Post (Many)\nDelete Author -> cascades to Posts[/color]"
		},
		"faq": [
			{"q": "What does ForeignKey represent?", "a": "A many-to-one link: many Posts can belong to one Author."},
			{"q": "Why is on_delete required?", "a": "Django needs to know what to do with child rows if the parent Author is deleted."}
		],
		"header": "MODULE 1 — MODELS & MIGRATIONS",
		"header_icon": "🗃️",
		"slide_num": "4 / 10"
	})
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor Query", "text": "Data rarely exists in isolation. Tables connect to other tables." },
			{ "name": "Professor Query", "text": "A Book isn't just a book. It belongs to an Author." },
			{ "name": "Professor Query", "text": "Before you write code, you must understand the real-world semantics." }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.3).timeout

	await _transition_from_teaching_to_ide(skip_ide)
	

	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor Query", "text": "Adequate logic. Now we need to learn how to actually [color=#f0c674]get data out[/color] of these tables using the ORM." }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.3).timeout

# ══════════════════════════════════════════════════════════════════════
#  MODULE 2 — Django ORM
# ══════════════════════════════════════════════════════════════════════

func _play_module_2_orm(skip_ide: bool):
	dialogue_box = _get_dialogue_box()
	_before_teaching_slides()
	
	# ─── Teaching Slide 3: ORM Basics ─────────────────────────
	_show_teaching_slide({
		"icon": "🤖",
		"title": "Django ORM",
		"subtitle": "Object Relational Mapper",
		"bullets": [
			"You don't write SQL. Django writes it for you.",
			"Django translates Python into optimized SQL queries.",
			"[b]Model.objects.all()[/b] → Retrieves every row.",
			"[b]Model.objects.get(id=1)[/b] → Retrieves one specific row."
		],
		"code": "# Get ALL students\nstudents = Student.objects.all()\n\n# Get ONE student by ID\nstudent = Student.objects.get(id=1)",
		"snippet_preview": {
			"lang": "shell",
			"preview_title": "ORM Query Result",
			"theme": "dark",
			"bbcode": "[color=#7ee787]<QuerySet [<Student: Alice>, <Student: Bob>]>\n<Student: Alice>[/color]"
		},
		"header": "MODULE 2 — THE ORM",
		"header_icon": "🔎",
		"slide_num": "5 / 10",
		"reference": "Source: Django 6.1 Docs (Ch. 3.2.2, pp. 138-145) | https://docs.djangoproject.com/en/6.1/ref/models/querysets/ | W3Schools: https://www.w3schools.com/django/django_queryset.php"
	})
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor Query", "text": "Storing data is only half the job. You also need to retrieve it." },
			{ "name": "Professor Query", "text": "Django has a built-in system called the [color=#f0c674]ORM[/color] for this." },
			{ "name": "Student", "text": "So we never write SQL at all?" },
			{ "name": "Professor Query", "text": "Correct. Django handles all the SQL behind the scenes." },
			{ "name": "Professor Query", "text": "Every model has a manager called [color=#f0c674]objects[/color]. That's how you access data." }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.2).timeout
	
	# ─── Teaching Slide 4: QuerySets ─────────────────────────
	_show_teaching_slide({
		"icon": "🔎",
		"title": "QuerySets & Filtering",
		"subtitle": "Precision data extraction",
		"bullets": [
			"[b]Model.objects.filter()[/b] returns a QuerySet.",
			"A QuerySet is a list of results matching a condition.",
			"You can chain filters for complex lookups.",
			"The database does the heavy lifting, not Python."
		],
		"code": "# Get students with grade 'A'\nhonor_roll = Student.objects.filter(grade='A')\n\n# Chain filters\nseniors = Student.objects.filter(grade='A', year=4)",
		"snippet_preview": {
			"lang": "shell",
			"preview_title": "Filtered QuerySet",
			"theme": "dark",
			"bbcode": "[color=#7ee787]honor_roll -> <QuerySet [<Student: Alice>]>\nseniors    -> <QuerySet [<Student: Alice>]>[/color]"
		},
		"faq": [
			{"q": "When should I use filter() vs get()?", "a": "Use get() for a single unique match, and filter() when 0, 1, or many rows may match."},
			{"q": "Does filter() crash if nothing matches?", "a": "No, filter() safely returns an empty QuerySet [], whereas get() raises DoesNotExist."}
		],
		"header": "MODULE 2 — THE ORM",
		"header_icon": "🔎",
		"slide_num": "6 / 10",
		"reference": "Source: Django 6.1 Docs (Ch. 3.2.2, pp. 138-145) | https://docs.djangoproject.com/en/6.1/ref/models/querysets/ | W3Schools: https://www.w3schools.com/django/django_queryset.php"
	})
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Student", "text": "What if I only need certain records?" },
			{ "name": "Professor Query", "text": "Then you use [color=#f0c674]filter[/color]." },
			{ "name": "Professor Query", "text": "It tells the database to only return the rows that match your condition." },
			{ "name": "Professor Query", "text": "Don't pull everything into Python and loop through it yourself. That's wasteful." },
			{ "name": "Professor Query", "text": "Let me see if you can write a filter query." }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.3).timeout
	
	await _run_slide_quick_check(
		"Which ORM method safely returns a [b]QuerySet[/b] of all matching records, [b]even if empty[/b]?",
		["Student.objects.get(...)", "Student.objects.filter(...)", "Student.objects.create(...)"],
		1,
		"filter() returns a QuerySet of matching rows without crashing on empty results."
	)

	await _transition_from_teaching_to_ide(skip_ide)
	
	if skip_ide:
		return
	
	var ui = await _ensure_challenge_ui()
	var ch_data = _make_challenge(
		"query_orm", "Extract Specific Data", "python", "views.py",
		["from .models import Student", "", "def get_excellent_students():", "    # Use ORM to get all students whose grade is 'A'", "    return "],
		["In [b]views.py[/b], return only students whose grade is [b]A[/b] using a QuerySet filter.", "Why: Filtering lets the database select matching rows instead of loading every row and checking them in Python."],
		"Type the ORM query here...",
		[
			"Student.objects.filter(grade='A')",
			"Student.objects.filter(grade=\"A\")"
		],
		"✅ QuerySet generated successfully!\n  <QuerySet [<Student: Alice>, <Student: Bob>]>\n  2 records matched.",
		"views.py: Check that the view returns a Student QuerySet filtered by the grade condition.",
		[
			"Build a QuerySet from the Student model manager rather than loading one object.",
			"Filter the collection by the grade field specified in the task.",
			"Return the filtered QuerySet from get_excellent_students()."
		])
	ch_data["validation_mode"] = "server_ast"
	ch_data["solution_code"] = "from .models import Student\n\ndef get_excellent_students():\n    return Student.objects.filter(grade='A')"
	
	ch_data["project_tree"] = {"venv": {}, "mysite": {"__init__.py": "file", "asgi.py": "file", "settings.py": "file", "urls.py": "file", "wsgi.py": "file"}, "blog": {"__init__.py": "file", "admin.py": "file", "apps.py": "file", "models.py": "file", "tests.py": "file", "views.py": "file"}, "manage.py": "file"}
	ui.load_challenge(ch_data)
	_show_challenge_canvas()
	if ui.has_method("is_intro_active") and ui.is_intro_active():
		await ui.intro_dismissed
	ui.lock_typing(true)
	
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor Query", "text": "Use the format [color=#f0c674]Model.objects.filter(field=value)[/color]." },
			{ "name": "Professor Query", "text": "Get all students where [color=#f0c674]grade[/color] equals [color=#f0c674]'A'[/color]." }
		])
		await dialogue_box.dialogue_finished
	
	ui.lock_typing(false)
	
	await _await_challenge_done(ui)
	
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor Query", "text": "Good. The database filtered the records for you." },
			{ "name": "Professor Query", "text": "Python just received the results. That's the right way to do it." }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.3).timeout

# ══════════════════════════════════════════════════════════════════════
#  MODULE 3 — Admin Panel
# ══════════════════════════════════════════════════════════════════════

func _play_module_3_admin(skip_ide: bool):
	dialogue_box = _get_dialogue_box()
	_before_teaching_slides()
	
	# ─── Teaching Slide 5: Admin Overview ─────────────────────────
	_show_teaching_slide({
		"icon": "🔑",
		"title": "Django Admin",
		"subtitle": "A free, built-in CMS",
		"bullets": [
			"Django comes with a fully-featured admin GUI out of the box.",
			"You do NOT have to build CRUD interfaces for your staff.",
			"Access it at [b]/admin/[/b] after creating a superuser.",
			"Models are hidden by default — you must [b]register[/b] them."
		],
		"header": "MODULE 3 — ADMIN PANEL",
		"header_icon": "🛠️",
		"slide_num": "7 / 10",
		"reference": "Source: Django 6.1 Docs (Ch. 2.4.5 & 3.7, pp. 30-31, 450-460) | https://docs.djangoproject.com/en/6.1/ref/contrib/admin/ | W3Schools: https://www.w3schools.com/django/django_admin.php"
	})
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Student", "text": "The data is in the database now. But how do I actually see it?" },
			{ "name": "Professor Query", "text": "Django gives you a built-in [color=#f0c674]admin panel[/color]." },
			{ "name": "Professor Query", "text": "It's a full management interface. You get it for free just by using Django." },
			{ "name": "Student", "text": "So my models just show up there?" },
			{ "name": "Professor Query", "text": "Not automatically. You have to [color=#f0c674]register[/color] them first." }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.2).timeout
	
	# ─── Teaching Slide 6: Registering Models ─────────────────────
	_show_teaching_slide({
		"icon": "📝",
		"title": "Registering Models",
		"subtitle": "Connecting to the Admin Site",
		"bullets": [
			"Edit [b]admin.py[/b] inside your app folder.",
			"Import your model from [b]models.py[/b].",
			"Use [b]admin.site.register(ModelName)[/b].",
			"The model will now appear in your Admin dashboard."
		],
		"code": "# admin.py\nfrom django.contrib import admin\nfrom .models import Student\n\nadmin.site.register(Student)",
		"snippet_preview": {
			"lang": "admin.py",
			"preview_title": "/admin/ Dashboard",
			"theme": "light",
			"bbcode": "[color=#1f2937][b]Django Administration[/b]\nApp: Students  |  + Add   ✎ Change[/color]"
		},
		"faq": [
			{"q": "Why don't my models show in /admin/ automatically?", "a": "You must explicitly register each model in admin.py with admin.site.register()."},
			{"q": "Who can log into /admin/?", "a": "Staff or superuser accounts created with python manage.py createsuperuser."}
		],
		"header": "MODULE 3 — ADMIN PANEL",
		"header_icon": "🛠️",
		"slide_num": "8 / 10",
		"reference": "Source: Django 6.1 Docs (Ch. 2.4.5 & 3.7, pp. 30-31, 450-460) | https://docs.djangoproject.com/en/6.1/ref/contrib/admin/ | W3Schools: https://www.w3schools.com/django/django_admin.php"
	})
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor Query", "text": "To make a model visible in the admin, you edit [color=#f0c674]admin.py[/color]." },
			{ "name": "Professor Query", "text": "Import your model and register it. One line of code." },
			{ "name": "Professor Query", "text": "Go ahead and register the Student model." }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.3).timeout
	
	await _run_slide_fill_blank(
		"admin.site.[ ____ ](Student)",
		"admin.site.register(Student)",
		["register", "migrate", "render"],
		0,
		"Goal: Make the [b]Student model available[/b] in the [b]Django Admin site[/b]"
	)

	await _transition_from_teaching_to_ide(skip_ide)
	
	if skip_ide:
		return
	
	var ui = await _ensure_challenge_ui()
	var ch_data = _make_challenge(
		"query_admin", "Register to Admin", "python", "admin.py",
		["from django.contrib import admin", "from .models import Student", "", "# Register the Student model below:", ""],
		["In [b]admin.py[/b], register the provided [b]Student[/b] model with Django's admin site.", "Why: Registering a model makes it available for staff to manage through the Django admin interface."],
		"Type the admin register command...",
		[
			"admin.site.register(Student)"
		],
		"✅ Success! Student Model registered.\n  Admin panel: /admin/blog/student/\n  Actions: Add, Change, Delete, View",
		"admin.py: Check that the admin site registers the imported Student model.",
		[
			"Django exposes the configured admin interface through an object in the admin module.",
			"The model is already imported; register that class with the admin interface.",
			"Keep the registration call at module level in admin.py."
		])
	ch_data["validation_mode"] = "server_ast"
	ch_data["solution_code"] = "from django.contrib import admin\nfrom .models import Student\n\nadmin.site.register(Student)"
	
	ch_data["project_tree"] = {"venv": {}, "mysite": {"__init__.py": "file", "asgi.py": "file", "settings.py": "file", "urls.py": "file", "wsgi.py": "file"}, "blog": {"__init__.py": "file", "admin.py": "file", "apps.py": "file", "models.py": "file", "tests.py": "file", "views.py": "file"}, "manage.py": "file"}
	ui.load_challenge(ch_data)
	_show_challenge_canvas()
	if ui.has_method("is_intro_active") and ui.is_intro_active():
		await ui.intro_dismissed
	ui.lock_typing(true)
	
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor Query", "text": "Use the format [color=#f0c674]admin.site.register(ModelClass)[/color]." },
			{ "name": "Professor Query", "text": "Register the [color=#f0c674]Student[/color] model." }
		])
		await dialogue_box.dialogue_finished
	
	ui.lock_typing(false)
	
	await _await_challenge_done(ui)
	
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor Query", "text": "Done. Your staff can now manage Student records through the browser." },
			{ "name": "Professor Query", "text": "One line of code gave you an entire admin dashboard. That's Django." }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.3).timeout

# ══════════════════════════════════════════════════════════════════════
#  MODULE 4 — MVT Flow Review
# ══════════════════════════════════════════════════════════════════════

func _play_module_4_mvt(skip_ide: bool):
	dialogue_box = _get_dialogue_box()
	_before_teaching_slides()
	
	# ─── Teaching Slide 7: MVT Triangle ─────────────────────────
	_show_teaching_slide({
		"icon": "🔄",
		"title": "MVT Convergence",
		"subtitle": "Model → View → Template",
		"bullets": [
			"[b]Model[/b]: Defines and queries the database.",
			"[b]View[/b]: Fetches data from Models, processes logic.",
			"[b]Template[/b]: Receives context from View, renders HTML.",
			"They form the structural triangle of every Django app."
		],
		"header": "MODULE 4 — MVT FLOW",
		"header_icon": "🔁",
		"slide_num": "9 / 10",
		"reference": "Source: Django 6.1 Docs (Ch. 2.5.3 & 3.5, pp. 47-50, 380-385) | https://docs.djangoproject.com/en/6.1/topics/templates/"
	})
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Student", "text": "So MVT means Model, View, Template?" },
			{ "name": "Professor Query", "text": "Yes. The View sits in the middle. It pulls data from the Model and sends it to the Template." },
			{ "name": "Professor Query", "text": "Without the View passing data, the Template has nothing to show." },
			{ "name": "Student", "text": "So the View connects everything?" },
			{ "name": "Professor Query", "text": "Exactly. It's the glue that holds the whole system together." }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.2).timeout
	
	# ─── Teaching Slide 8: The View Bridge ─────────────────────────
	_show_teaching_slide({
		"icon": "🌉",
		"title": "The View Bridge",
		"subtitle": "Extracting and packing context",
		"bullets": [
			"1. Retrieve data: [b]data = Model.objects.all()[/b]",
			"2. Pack context: [b]context = {'items': data}[/b]",
			"3. Pass to render: [b]return render(request, 'page.html', context)[/b]"
		],
		"code": "def student_list(request):\n    students = Student.objects.all()\n    return render(request, 'list.html', {'students': students})",
		"snippet_preview": {
			"lang": "views.py",
			"preview_title": "Rendered list.html",
			"theme": "light",
			"bbcode": "[color=#1f2937][b]Student Roster[/b]\n• Alice (A)\n• Bob (B+)[/color]"
		},
		"faq": [
			{"q": "How do Model, View, and Template connect here?", "a": "Model fetches Student rows, View runs the logic, and Template renders the HTML."},
			{"q": "How does list.html loop over students?", "a": "Using {% for student in students %} inside the Django template."}
		],
		"header": "MODULE 4 — MVT FLOW",
		"header_icon": "🔁",
		"slide_num": "10 / 10",
		"reference": "Source: Django 6.1 Docs (Ch. 2.4.5 & 3.7, pp. 30-31, 450-460) | https://docs.djangoproject.com/en/6.1/ref/contrib/admin/ | W3Schools: https://www.w3schools.com/django/django_admin.php"
	})
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor Query", "text": "Time for the final exercise." },
			{ "name": "Professor Query", "text": "Pull every student record from the database and pass it to the template." },
			{ "name": "Professor Query", "text": "This brings together everything you learned this semester." }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.3).timeout
	
	await _run_slide_quick_check(
		"In MVT, how does a view pass database records into an HTML template using a [b]context dictionary[/b] and [b]render()[/b]?",
		["Through settings.py", "Through the context dictionary in render()", "Through makemigrations"],
		1,
		"The context dict passed to render() exposes variables to the template."
	)

	await _transition_from_teaching_to_ide(skip_ide)
	
	if skip_ide:
		return
	
	var ui = await _ensure_challenge_ui()
	var ch_data = _make_challenge(
		"query_mvt", "Complete the View", "python", "views.py",
		["from django.shortcuts import render", "from .models import Student", "", "def list_students(request):", "    # Retrieve ALL student records to pass to the template", "    students = ", "", "    return render(request, 'list.html', {'students': students})"],
		["In [b]views.py[/b], retrieve every [b]Student[/b] record and pass the collection through the existing [b]students[/b] context value.", "Why: The ORM returns database records as a QuerySet that the view can provide to a template."],
		"Type the extraction query here...",
		[
			"Student.objects.all()"
		],
		"✅ Correct! The View successfully bridges the Database and the Template.\n  Context: {'students': <QuerySet [...]>}\n  Template: list.html",
		"views.py: Check the queryset assignment and that the existing render call receives its variable.",
		[
			"The view needs a collection of Student records, not a single object.",
			"Use the model manager to retrieve the records and bind them to the variable already used below.",
			"Preserve the existing render call and its context mapping so the template receives the collection."
		])
	ch_data["validation_mode"] = "server_ast"
	ch_data["solution_code"] = "from django.shortcuts import render\nfrom .models import Student\n\ndef list_students(request):\n    students = Student.objects.all()\n    return render(request, 'list.html', {'students': students})"
	
	ch_data["project_tree"] = {"venv": {}, "mysite": {"__init__.py": "file", "asgi.py": "file", "settings.py": "file", "urls.py": "file", "wsgi.py": "file"}, "blog": {"__init__.py": "file", "admin.py": "file", "apps.py": "file", "models.py": "file", "tests.py": "file", "views.py": "file"}, "manage.py": "file"}
	ui.load_challenge(ch_data)
	_show_challenge_canvas()
	if ui.has_method("is_intro_active") and ui.is_intro_active():
		await ui.intro_dismissed
	ui.lock_typing(true)
	
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor Query", "text": "Use the format [color=#f0c674]Model.objects.all()[/color] to fetch the data." },
			{ "name": "Professor Query", "text": "Retrieve all [color=#f0c674]Student[/color] records." }
		])
		await dialogue_box.dialogue_finished
	
	ui.lock_typing(false)
	
	await _await_challenge_done(ui)
	
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor Query", "text": "Well done." },
			{ "name": "Professor Query", "text": "Model feeds the View. View feeds the Template. That's how Django works." },
			{ "name": "Professor Query", "text": "You've finished everything I have to teach you this semester." },
			{ "name": "Professor Query", "text": "Next up is [color=#f0c674]Year 3[/color]. Forms and security. Good luck." }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.3).timeout


# ══════════════════════════════════════════════════════════════════════
#  HELPERS — Identical to Professor Syntax / Markup pattern
# ══════════════════════════════════════════════════════════════════════

const GUIDED_CHALLENGE_STEPS := {
	"query_model": [{"id": "field", "title": "Add the model field", "description": "Create the requested [b]name[/b] attribute inside [b]Student[/b] using a field suitable for bounded text.", "trigger": "code_contains", "validator_file": "models.py", "validator_value": "(?m)^[ \\t]+name\\s*=\\s*models\\.CharField\\s*\\(", "hints": ["A model attribute defines a database column.", "Choose Django's model field for short text with a length limit.", "The length limit belongs in a keyword argument inside the field constructor."]}, {"id": "length", "title": "Apply the requested limit", "description": "Set the [b]name[/b] field's maximum length to [b]100 characters[/b].", "trigger": "code_contains", "validator_file": "models.py", "validator_value": "name\\s*=\\s*models\\.CharField\\s*\\(\\s*max_length\\s*=\\s*100\\s*\\)", "hints": ["The text column has a fixed size.", "Use the field option that sets the maximum number of characters.", "Compare the numeric limit with the one stated in the task."]}],
	"query_guess_fields": [{"id": "title", "title": "Choose storage for a short title", "description": "Give the [b]title[/b] a text field with a [b]200-character[/b] limit.", "trigger": "code_contains", "validator_file": "models.py", "validator_value": "title\\s*=\\s*models\\.CharField\\s*\\(\\s*max_length\\s*=\\s*200\\s*\\)", "hints": ["The title is short text, unlike the synopsis.", "Use a text field that requires a maximum length.", "The title's requested limit is 200 characters."]}, {"id": "synopsis", "title": "Choose storage for a long synopsis", "description": "Give the [b]synopsis[/b] a text field that supports a long body without a fixed maximum length.", "trigger": "code_contains", "validator_file": "models.py", "validator_value": "synopsis\\s*=\\s*models\\.TextField\\s*\\(\\s*\\)", "hints": ["This value can be much longer than the title.", "Django has a text field that does not ask for max_length.", "Use the long-text field with no size option."]}, {"id": "published", "title": "Choose storage for publication state", "description": "Represent whether the book is published as a true/false model value.", "trigger": "code_contains", "validator_file": "models.py", "validator_value": "is_published\\s*=\\s*models\\.BooleanField\\s*\\(\\s*(?:default\\s*=\\s*False\\s*)?\\)", "hints": ["This value has only two logical states.", "Choose the model field designed for true/false values.", "This field does not need a length or text-content option."]}],
	"query_orm": [{"id": "filter", "title": "Narrow the result set", "description": "In [b]views.py[/b], update [b]get_excellent_students()[/b] to return only students whose [b]grade[/b] is [b]A[/b].", "trigger": "code_contains", "validator_file": "views.py", "validator_value": "Student\\.objects\\.filter\\s*\\(", "hints": ["The model manager can build a QuerySet.", "Choose the manager method that accepts lookup conditions.", "Use the field lookup for the grade value requested in the task."]}, {"id": "return", "title": "Return the filtered result", "description": "Make the view return the filtered QuerySet rather than leaving the expression unused.", "trigger": "code_contains", "validator_file": "views.py", "validator_value": "(?m)^\\s*return\\s+Student\\.objects\\.filter\\s*\\(\\s*grade\\s*=\\s*['\"]A['\"]\\s*\\)", "hints": ["This view should give its result back to its caller.", "Use the QuerySet expression as the returned value.", "Check that the lookup compares grade with the requested letter."]}],
	"query_admin": [{"id": "site", "title": "Use the admin registration API", "description": "Add a registration call to the provided admin configuration file.", "trigger": "code_contains", "validator_file": "admin.py", "validator_value": "admin\\.site\\.register\\s*\\(", "hints": ["The admin module exposes the configured admin site.", "Models are added to that site through its registration API.", "Look for the method that registers a model class."]}, {"id": "model", "title": "Register the intended model", "description": "Pass the imported [b]Student[/b] model to the registration call.", "trigger": "code_contains", "validator_file": "admin.py", "validator_value": "admin\\.site\\.register\\s*\\(\\s*Student\\s*\\)", "hints": ["The file already imports the model to expose.", "The registration call takes a model class as its argument.", "Use the Student class supplied by the starter file."]}],
	"query_mvt": [{"id": "queryset", "title": "Retrieve the model records", "description": "Retrieve all records from the [b]Student[/b] model.", "trigger": "code_contains", "validator_file": "views.py", "validator_value": "Student\\.objects\\.all\\s*\\(\\s*\\)", "hints": ["The model manager is the entry point for database retrieval.", "Choose the operation that returns every row.", "Use the Student model and the manager's all-records method."]}, {"id": "assignment", "title": "Keep the result in the view", "description": "Store the retrieved collection in [b]students[/b], the variable used by the existing render context.", "trigger": "code_contains", "validator_file": "views.py", "validator_value": "(?m)^[ \\t]+students\\s*=\\s*Student\\.objects\\.all\\s*\\(\\s*\\)", "hints": ["The render call already refers to a variable named for the collection.", "Assign the QuerySet before returning the response.", "Use the same variable name that appears in the existing context mapping."]}, {"id": "context", "title": "Pass records to the template", "description": "Keep the existing render response and pass the retrieved students to the template.", "trigger": "code_contains", "validator_file": "views.py", "validator_value": "render\\s*\\(\\s*request\\s*,\\s*['\"]list\\.html['\"]\\s*,\\s*\\{\\s*['\"]students['\"]\\s*:\\s*students\\s*\\}\\s*\\)", "hints": ["A template receives view data through render's context argument.", "The view's context should map the template key to the QuerySet variable.", "Keep the existing request and list template arguments while checking that mapping."]}]
}
const CHALLENGE_SOURCES := {
	"query_model": "Django 6.1 Docs (Ch. 2.4.1, pp. 20-21) | https://docs.djangoproject.com/en/6.1/topics/db/models/",
	"query_guess_fields": "Django 6.1 Docs (Ch. 3.2.1, pp. 107-118) | https://docs.djangoproject.com/en/6.1/ref/models/fields/",
	"query_orm": "Django 6.1 Docs (Ch. 3.2.2, pp. 138-145) | https://docs.djangoproject.com/en/6.1/topics/db/queries/#retrieving-specific-objects-with-filters",
	"query_admin": "Django 6.1 Docs (Ch. 2.4.5, pp. 30-31) | https://docs.djangoproject.com/en/6.1/ref/contrib/admin/",
	"query_mvt": "Django 6.1 Docs (Ch. 3.2.2, p. 139) | https://docs.djangoproject.com/en/6.1/topics/db/queries/#retrieving-all-objects"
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
		"interactive_steps": GUIDED_CHALLENGE_STEPS.get(id, []),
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
	_teaching_canvas.name = "ProfQueryTeachingCanvas"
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
			{ "name": "Professor Query", "text": "Quick check on this snippet — pick the missing keyword chip to complete it!" }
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
			{ "name": "Professor Query", "text": "Before we jump into coding, let's do a quick check on what we just covered!" }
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
		header_icon.text = slide_data.get("header_icon", "🎓")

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
		var name_str = entry.get("name", "Unknown")
		var text_str = entry.get("text", "")
		if challenge_active and (
			text_str.find("\n") != -1
			or text_str.find("QuerySet") != -1
			or text_str.find(".filter(") != -1
			or text_str.find(".get(") != -1
			or text_str.find("=") != -1
			or text_str.find("objects.") != -1
		):
			text_str = "[REDACTED - solve the challenge first!]"
		
		var entry_vbox = VBoxContainer.new()
		entry_vbox.add_theme_constant_override("separation", 0)
		
		var name_lbl = Label.new()
		name_lbl.text = name_str
		name_lbl.add_theme_font_size_override("font_size", 12)
		if name_str == "Student" or name_str == "You":
			name_lbl.add_theme_color_override("font_color", Color(0.6, 0.8, 1.0))
		else:
			name_lbl.add_theme_color_override("font_color", Color(1.0, 0.8, 0.4))
		
		var text_lbl = RichTextLabel.new()
		text_lbl.bbcode_enabled = true
		text_lbl.text = "[color=#cccccc]" + text_str + "[/color]"
		text_lbl.fit_content = true
		text_lbl.scroll_active = false
		text_lbl.add_theme_font_size_override("normal_font_size", 14)
		text_lbl.custom_minimum_size = Vector2(500, 0)
		
		entry_vbox.add_child(name_lbl)
		entry_vbox.add_child(text_lbl)
		
		var spacer = Control.new()
		spacer.custom_minimum_size = Vector2(0, 4)
		entry_vbox.add_child(spacer)
		
		log_content.add_child(entry_vbox)

	await get_tree().process_frame
	var scroll = _log_overlay.get_node_or_null("LogPanel/VBox/LogScroll")
	if scroll:
		scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)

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
	print("[DEBUG] Prof Query: Wrong attempt #", _session_wrong_attempts, "! Added to raw grade: +", deduction_wrong_attempt, " (Total added: ", minus_grade, ")")

func _on_hint_used() -> void:
	_session_hints_used += 1
	var minus_grade = _session_hints_used * deduction_hint_used
	print("[DEBUG] Prof Query: Hint used #", _session_hints_used, "! Added to raw grade: +", deduction_hint_used, " (Total added: ", minus_grade, ")")

func _evaluate_and_finalize_grade() -> String:

	var final_grade = GradeCalculator.compute_grade(_session_wrong_attempts, _session_hints_used, deduction_wrong_attempt, deduction_hint_used)

	if is_learning_mode:
		character_data.update_learning_mode_grade("query", final_grade)
		await _autosave_progress()
		if dialogue_box:
			dialogue_box.start([
				{ "name": "Professor Query", "text": "Learning mode session complete. Grade is %s." % GradeCalculator.grade_to_label(final_grade) }
			])
			await dialogue_box.dialogue_finished
		return "learning"
	character_data.ch2_y2s2_final_grade = final_grade

	print("--- DEBUG QUERY GRADE EVALUATION ---")
	print("Wrong Attempts: ", _session_wrong_attempts, " | Hints Used: ", _session_hints_used)
	print("Raw Computed Grade: ", final_grade, " (", GradeCalculator.grade_to_label(final_grade), ")")
	print("------------------------------------")

	dialogue_box = _get_dialogue_box()

	if GradeCalculator.is_passing(final_grade):
		character_data.ch2_y2s2_teaching_done = true
		character_data.ch2_y2s2_teaching_done_at = Time.get_datetime_string_from_system()
		_dispatch_rewards()
		if dialogue_box:
			dialogue_box.start([
				{ "name": "Professor Query", "text": "Database migrations applied. Models normalized. Final grade: [color=#f0c674]" + GradeCalculator.grade_to_label(final_grade) + "[/color]." },
				{ "name": "Professor Query", "text": "These aren't just topics. They're the data backbone of every Django application." }
			])
			await dialogue_box.dialogue_finished
		await _autosave_progress()
		return "pass"

	elif GradeCalculator.is_inc(final_grade):
		character_data.ch2_y2s2_inc_triggered = true
		if player:
			player.can_move = false
			player.can_interact = false
		if dialogue_box:
			dialogue_box.start([
				{ "name": "Professor Query", "text": "Your queries are inefficient and your schemas are messy." },
				{ "name": "Professor Query", "text": "You are receiving an INC (4.0)." },
				{ "name": "Professor Query", "text": "Take the removal exam now. Prove you understand the underlying concepts." }
			])
			await dialogue_box.dialogue_finished

		var passed = await _launch_removal_exam()
		if passed:
			character_data.ch2_y2s2_final_grade = 3.0
			character_data.ch2_y2s2_removal_passed = true
			character_data.ch2_y2s2_teaching_done = true
			character_data.ch2_y2s2_teaching_done_at = Time.get_datetime_string_from_system()
			character_data.ch2_y2s2_inc_triggered = false
			_dispatch_rewards()
			if dialogue_box:
				dialogue_box.start([
					{ "name": "Professor Query", "text": "You passed the removal exam. Final grade: [color=#f0c674]3.0[/color]." },
					{ "name": "Professor Query", "text": "Review your data structures before the next semester." }
				])
				await dialogue_box.dialogue_finished
			await _autosave_progress()
			return "inc_pass"
		else:
			character_data.ch2_y2s2_final_grade = 5.0
			character_data.ch2_y2s2_removal_passed = false
			character_data.ch2_y2s2_teaching_done = false
			character_data.ch2_y2s2_inc_triggered = false
			character_data.ch2_y2s2_retake_count += 1
			character_data.ch2_y2s2_current_module = 0
			if dialogue_box:
				var inc_fail_lines = [
					{ "name": "Professor Query", "text": "You failed the removal exam. Final grade: [color=#f0c674]5.0[/color]." },
					{ "name": "Professor Query", "text": "You must retake my class from the beginning." }
				]
				# If all three AI challenges were skipped, warn about retake loop
				if character_data.ch2_y2s2_ai_fully_offline:
					inc_fail_lines.append({ "name": "Professor Query", "text": "[color=#e5c07b]Note:[/color] The AI evaluation system was fully offline this run. On your next attempt, those exercises will reset and you will get a fresh chance to complete them if the server is back up." })
				dialogue_box.start(inc_fail_lines)
				await dialogue_box.dialogue_finished
			await _autosave_progress()
			return "inc_fail"

	else:
		character_data.ch2_y2s2_final_grade = 5.0
		character_data.ch2_y2s2_retake_count += 1
		character_data.ch2_y2s2_current_module = 0
		character_data.ch2_y2s2_teaching_done = false
		if dialogue_box:
			var fail_lines = [
				{ "name": "Professor Query", "text": "Your code has failed my tests. Final grade: [color=#f0c674]5.0 (FAILED)[/color]." },
				{ "name": "Professor Query", "text": "You must retake all modules from the beginning." }
			]
			# If all three AI challenges were skipped, explain the retake loop guard
			if character_data and character_data.ch2_y2s2_ai_fully_offline:
				fail_lines.append({ "name": "Professor Query", "text": "[color=#e5c07b]Note:[/color] The AI evaluation server was completely offline this run. All three relationship exercises were skipped. On your next retake, those skip flags will be cleared so you can attempt them again if the server recovers." })
			elif character_data and character_data.get_ai_skip_count_y2s2() > 0:
				var n = character_data.get_ai_skip_count_y2s2()
				fail_lines.append({ "name": "Professor Query", "text": "[color=#e5c07b]Note:[/color] " + str(n) + " of the 3 relationship exercises were auto-skipped due to connection issues. Your teacher has been notified. These will persist on your record but will not loop — you can re-attempt them on the next run if the server is up." })
			dialogue_box.start(fail_lines)
			await dialogue_box.dialogue_finished
		await _autosave_progress()
		return "fail"

func _dispatch_rewards() -> void:
	if not character_data: return
	var retake = character_data.ch2_y2s2_retake_count
	var credits_reward = 0
	match retake:
		0: credits_reward = reward_credits_retake_0
		1: credits_reward = reward_credits_retake_1
		2: credits_reward = reward_credits_retake_2
		3: credits_reward = reward_credits_retake_3
		_: credits_reward = reward_credits_retake_4_plus
	character_data.add_credits(credits_reward)
	print("ProfQueryController: Dispatched %d credits for retake %d" % [credits_reward, retake])

func _launch_removal_exam() -> bool:
	var canvas = CanvasLayer.new()
	canvas.layer = 75
	get_tree().current_scene.add_child(canvas)

	var quiz_instance = REMOVAL_QUIZ_SCENE.instantiate()
	quiz_instance.pass_score = removal_pass_score
	quiz_instance.quiz_count = 5
	
	quiz_instance.all_questions = [
		{
			"question": "Which file is the correct location to define Django Models?",
			"options": ["A) urls.py", "B) views.py", "C) models.py", "D) settings.py"],
			"correct": 2
		},
		{
			"question": "What is the command to apply migrations to the database?",
			"options": ["A) python manage.py migrate", "B) python manage.py apply", "C) python manage.py pushdb", "D) python manage.py makemigrations"],
			"correct": 0
		},
		{
			"question": "Which ORM method retrieves all records from a Model?",
			"options": ["A) select_all()", "B) get_all()", "C) objects.all()", "D) query.all()"],
			"correct": 2
		},
		{
			"question": "What field type should be used for a short text string like a Title?",
			"options": ["A) BooleanField", "B) TextField", "C) IntegerField", "D) CharField"],
			"correct": 3
		},
		{
			"question": "In which file do you register models so they appear in the Django Admin interface?",
			"options": ["A) settings.py", "B) admin.py", "C) urls.py", "D) views.py"],
			"correct": 1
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
