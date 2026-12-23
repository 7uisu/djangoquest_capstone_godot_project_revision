# ch2_professor_view_controller.gd — Year 2 Semester 1 Professor Controller
# Manages the teach-code-teach-code flow for Professor View (Django Setup & Views)
# Wired to NPCMaleCollegeProf02 via college_map_manager.gd
#
# Flow:
#   Player interacts with NPCMaleCollegeProf02 → gate check (Y1S1+Y1S2 required) →
#   lecture prompt → 4 modules of (Teaching slides + dialogue) then IDE coding
#   challenges → Mark ch2_y2s1_teaching_done = true
#
# Year 2, Semester 1 Modules:
#   Module 1 — Project Setup (django-admin startproject, startapp) [HEAVY EMPHASIS]
#   Module 2 — Views & Routing (URLs → Views flow)
#   Module 3 — Templates / DTL (Dynamic HTML rendering)
#   Module 4 — Static Files (CSS/JS integration)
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

# ── Grade Evaluation Config ───────────────────────────────────────────
@export var deduction_wrong_attempt: float = 0.25
@export var deduction_hint_used: float = 0.50
@export var removal_pass_score: int = 3

var reward_credits_retake_0: int = 100
var reward_credits_retake_1: int = 90
var reward_credits_retake_2: int = 80
var reward_credits_retake_3: int = 60
var reward_credits_retake_4_plus: int = 50

# ── Interaction Handler ───────────────────────────────────────────────

func _on_professor_interacted():
	print("ProfViewController: _on_professor_interacted() called!")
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
	
	# ── Gate: Must complete Year 1 Sem 1 AND Sem 2 first ─────────
	if character_data and (not character_data.ch2_y1s1_teaching_done or not character_data.ch2_y1s2_teaching_done):
		if dialogue_box:
			dialogue_box.start([
				{ "name": "Professor View", "text": "Hold on. I can see you haven't completed your prerequisites." },
				{ "name": "Professor View", "text": "Finish [color=#f0c674]Professor Markup's[/color] and [color=#f0c674]Professor Syntax's[/color] courses first." },
				{ "name": "Professor View", "text": "Django builds on everything you learned in Year 1. No shortcuts." }
			])
		return
	
	# ── Post-completion dialogue ──────────────────────────────────
	if character_data and character_data.ch2_y2s1_teaching_done:
		if dialogue_box:
			dialogue_box.start([
				{ "name": "Professor View", "text": "You've completed all my lessons for this semester." },
				{ "name": "Professor View", "text": "[color=#f0c674]Project setup[/color], [color=#f0c674]views[/color], [color=#f0c674]templates[/color], and [color=#f0c674]static files[/color]. You know how Django works now." },
				{ "name": "Professor View", "text": "Next semester, you'll learn about databases. Don't get comfortable." }
			])
		return
	
	# ── INC / Removal Exam Check ──────────────────────────────────
	if character_data and character_data.ch2_y2s1_inc_triggered and not character_data.ch2_y2s1_removal_passed:
		_cutscene_running = true
		if player:
			player.can_move = false
			player.can_interact = false
		if dialogue_box:
			dialogue_box.start([
				{ "name": "Professor View", "text": "Your grade is currently an [color=#f0c674]INC (4.0)[/color]." },
				{ "name": "Professor View", "text": "You accumulated too many errors in your previous attempt." },
				{ "name": "Professor View", "text": "To remove the INC, you must pass my removal exam right now." }
			])
			await dialogue_box.dialogue_finished
		_launch_removal_exam()
		return

	# ── Lecture prompt (Retake-Aware) ────────────────────────────
	if dialogue_box:
		var current_mod = 0
		var r_count = 0
		if character_data:
			current_mod = character_data.ch2_y2s1_current_module
			r_count = character_data.ch2_y2s1_retake_count
		
		var mod_names = ["Project Setup", "Views & Routing", "Templates", "Static Files", "Generic Views"]
		var mod_label = mod_names[current_mod] if current_mod < mod_names.size() else "the lesson"
		
		var intro_text = "Ready to start " + mod_label + "?"
		if r_count == 1:
			intro_text = "Let's review " + mod_label + ". Remember the structure this time."
		elif r_count > 1:
			intro_text = "Back again for " + mod_label + "? Focus. This is a core Django concept."
		
		var lines = [{
			"name": "Professor View",
			"text": intro_text,
			"choices": ["Yes", "Not yet"]
		}]
		
		dialogue_box.choice_selected.connect(_on_lecture_choice, CONNECT_ONE_SHOT)
		dialogue_box.start(lines)

func _on_lecture_choice(choice_index: int):
	print("ProfViewController: choice_index = ", choice_index)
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
		current_module = character_data.ch2_y2s1_current_module
	
	if current_module == 0:
		_session_wrong_attempts = 0
		_session_hints_used = 0
	
	if is_learning_mode:
		current_module = 0
	
	# ─── DEBUG SKIP IDE ────────────────────────────────────────────
	# @TODO: CHANGE THIS TO false WHEN DONE TESTING
	var DEBUG_SKIP_IDE: bool = character_data.is_dev_skip("prof_view", false) if character_data else false
	# ─── END OF DEBUG SKIP IDE ────────────────────────────────────
	
	_challenge_canvas = null
	_challenge_ui = null
	
	# ─── Run modules from current progress ────────────────────────
	
	if current_module <= 0:
		await _play_module_1_project_setup(DEBUG_SKIP_IDE)
		if character_data:
			character_data.ch2_y2s1_current_module = 1
	
	if current_module <= 1:
		await _play_module_2_views_routing(DEBUG_SKIP_IDE)
		if character_data:
			character_data.ch2_y2s1_current_module = 2
	
	if current_module <= 2:
		await _play_module_3_templates(DEBUG_SKIP_IDE)
		if character_data:
			character_data.ch2_y2s1_current_module = 3
	
	if current_module <= 3:
		await _play_module_4_static_files(DEBUG_SKIP_IDE)
		if character_data:
			character_data.ch2_y2s1_current_module = 4

	if current_module <= 4:
		await _play_module_5_generic_views(DEBUG_SKIP_IDE)
		if character_data:
			character_data.ch2_y2s1_current_module = 5
	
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
	
	# Mark complete / Evaluate Grade
	if not DEBUG_SKIP_IDE:
		character_data.ch2_y2s1_wrong_attempts = _session_wrong_attempts
		character_data.ch2_y2s1_hints_used = _session_hints_used
		var grade_result = await _evaluate_and_finalize_grade()
		if grade_result == "fail" or grade_result == "inc_fail":
			if player:
				player.can_move = true
				player.can_interact = true
				player.set_physics_process(true)
				player.block_ui_input = false
			_cutscene_running = false
			return
	
	await get_tree().create_timer(0.3).timeout
	
	if is_learning_mode or DEBUG_SKIP_IDE:
		dialogue_box = _get_dialogue_box()
		if dialogue_box:
			dialogue_box.start([
				{ "name": "Professor View", "text": "You made it through." },
				{ "name": "Professor View", "text": "Semester complete." }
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
	# The coding_challenge_ui has a 2s delay before showing results_overlay.
	# We must wait for it to actually appear before we can dismiss it.
	while not ui.results_overlay.visible:
		await get_tree().create_timer(0.1).timeout
	# Show the continue button and wait for the player to click it
	ui.continue_button.visible = true
	ui.continue_button.text = "Next ▸"
	await ui.continue_button.pressed
	ui.continue_button.visible = false
	ui.results_overlay.visible = false
	ui.lock_typing(true)

func _on_challenge_failed() -> void:
	_session_wrong_attempts += 1

func _on_hint_used() -> void:
	_session_hints_used += 1

func _ensure_challenge_ui() -> Node:
	if _challenge_ui and is_instance_valid(_challenge_ui):
		# Even when reusing, ensure dialogue stays above the challenge canvas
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
	await get_tree().process_frame
	if not _challenge_ui.challenge_failed.is_connected(_on_challenge_failed):
		_challenge_ui.challenge_failed.connect(_on_challenge_failed)
	if not _challenge_ui.hint_used.is_connected(_on_hint_used):
		_challenge_ui.hint_used.connect(_on_hint_used)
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
#  MODULE 1 — Project Setup (HEAVY EMPHASIS)
#  This is the hardest topic for beginners — extra slides & challenges
# ══════════════════════════════════════════════════════════════════════

func _play_module_1_project_setup(skip_ide: bool):
	dialogue_box = _get_dialogue_box()
	_before_teaching_slides()
	
	# ─── Teaching Slide 0: Virtual Environments ─────────────────────────
	_show_teaching_slide({
		"icon": "🛡️",
		"title": "Virtual Environments",
		"subtitle": "Isolating your project",
		"bullets": [
			"Never install Django globally on your computer.",
			"A [b]Virtual Environment (venv)[/b] creates an isolated space.",
			"It keeps project dependencies from conflicting with each other.",
			"[b]python -m venv venv[/b] creates it."
		],
		"code": "python -m venv venv
source venv/bin/activate  # macOS/Linux
venv\\Scripts\\activate  # Windows",
		"snippet_preview": {
			"lang": "terminal",
			"preview_title": "Directory Created",
			"theme": "dark",
			"bbcode": "[color=#7ee787]Created ./venv/\n├── Scripts/python.exe\n├── Scripts/activate\n└── Lib/site-packages/[/color]"
		},
		"faq": [
			{"q": "Why not install Django globally?", "a": "Different projects need different package versions. A venv keeps each project isolated."},
			{"q": "What does -m venv mean?", "a": "It tells Python to run its built-in venv module as a script."}
		],
		"header": "MODULE 1 — PROJECT SETUP",
		"header_icon": "🐍",
		"slide_num": "1 / 17"
	})
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor View", "text": "Welcome to [color=#f0c674]Year 2[/color]. This is where Django begins." },
			{ "name": "Professor View", "text": "Before creating a project, you must isolate it. Create a virtual environment." },
			{ "name": "Professor View", "text": "If you fail to do this, your computer's global packages will clash." }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.3).timeout

	await _run_slide_quick_check(
		"Why do we create a virtual environment (venv) per Django project?",
		["To speed up CPU clock rate", "To isolate project packages and versions", "To replace HTML files"],
		1,
		"Virtual environments keep each project's dependencies cleanly separated."
	)

	await _transition_from_teaching_to_ide(skip_ide)

	# ─── Coding Challenge 0: venv ─────────────────────────
	if skip_ide:
		pass
	else:
		var ui = await _ensure_challenge_ui()
		var ch_data = _make_challenge(
			"view_venv",
			"Create a Virtual Environment",
			"python",
			"terminal.py",
			["# Create a new virtual environment called 'venv'", "# Use the built-in python module"],
			[
				"Create a virtual environment folder named [b]venv[/b]",
				"Why: Virtual environments isolate your project's packages so they don't conflict with other Python projects on your computer."
			],
			"Type your command here...",
			[
				"python -m venv venv",
				"python3 -m venv venv",
				"py -m venv venv"
			],
			"✅ Virtual environment 'venv' created successfully!",
			"That command did not complete. Check the command syntax and try again.",
			[
				"The environment tool is included with Python's standard library.",
				"Run the module through the Python interpreter instead of looking for a separate package.",
				"Name the new isolated environment folder venv."
			]
		)
		ch_data["project_tree"] = {}
		ch_data["project_tree_on_success"] = {"venv": {}}
		ch_data["terminal_title"] = "Command Prompt - DJQ Corp Training Workspace"
		ch_data["terminal_prefix"] = "C:\\djq-corp\\djq_portal>"
		
		ui.load_challenge(ch_data)
		_show_challenge_canvas()
		if ui.has_method("is_intro_active") and ui.is_intro_active():
			await ui.intro_dismissed
		ui.lock_typing(true)
		
		if dialogue_box:
			_show_dialogue_with_log(dialogue_box, [
				{ "name": "Student", "text": "The command requires 'python', the '-m' flag, the 'venv' module, and the name 'venv'?" },
				{ "name": "Professor View", "text": "The first is the built-in module. The second is the folder name. You could name that folder 'apple', but naming it 'venv' is the universal standard." },
				{ "name": "Professor View", "text": "The format is [color=#f0c674]python -m <module> <name>[/color]." },
				{ "name": "Professor View", "text": "Run the built-in [color=#f0c674]venv[/color] module and name the directory [color=#f0c674]venv[/color]." }
			])
			await dialogue_box.dialogue_finished
		
		ui.lock_typing(false)
		await _await_challenge_done(ui)
		
		if dialogue_box:
			_show_dialogue_with_log(dialogue_box, [
				{ "name": "Professor View", "text": "Good. Your environment is created." },
				{ "name": "Professor View", "text": "But it's not active yet. You have to [color=#f0c674]activate[/color] it first." }
			])
			await dialogue_box.dialogue_finished

	_before_teaching_slides()

	# ─── Teaching Slide 0.3: Activating the Virtual Environment ──
	_show_teaching_slide({
		"icon": "⚡",
		"title": "Activating the venv",
		"subtitle": "Entering the isolated space",
		"bullets": [
			"Creating a venv is not enough — you must [b]activate[/b] it.",
			"On macOS/Linux: [b]source venv/bin/activate[/b]",
			"On Windows Command Prompt: [b]venv\\Scripts\\activate.bat[/b] (or activate)",
			"Your terminal prompt will change to show [b](venv)[/b] when active."
		],
		"code": "venv\\Scripts\\activate.bat       # Windows Command Prompt\nsource venv/bin/activate          # macOS/Linux\n\n(venv) C:\\djq-corp\\djq_portal>   # Simulated Command Prompt",
		"header": "MODULE 1 — PROJECT SETUP",
		"header_icon": "🐍",
		"slide_num": "2 / 17"
	})
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor View", "text": "The virtual environment exists, but your terminal isn't using it yet." },
			{ "name": "Professor View", "text": "You need to [color=#f0c674]activate[/color] it. This tells your terminal to use the isolated packages." },
			{ "name": "Student", "text": "How do we know it's active?" },
			{ "name": "Professor View", "text": "Your terminal prompt will show [color=#f0c674](venv)[/color] at the beginning. That's your indicator." }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.3).timeout

	await _transition_from_teaching_to_ide(skip_ide)

	# ─── Coding Challenge 0.3: Activate venv ─────────────────────
	if not skip_ide:
		var ui_act = await _ensure_challenge_ui()
		var ch_data_act = _make_challenge(
			"view_activate_venv",
			"Activate the Virtual Environment",
			"python",
			"terminal.py",
			["# Your virtual environment 'venv' has been created", "# Now activate it (Windows command)"],
			[
				"Activate the [b]venv[/b] environment using the Windows activation command",
				"Why: Activating the environment ensures that any packages you install or run are contained within this specific sandbox."
			],
			"Type your command here...",
			[
				"venv\\Scripts\\activate",
				"venv\\Scripts\\activate.bat",
				".\\venv\\Scripts\\activate",
				".\\venv\\Scripts\\activate.bat",
				"venv/Scripts/activate"
			],
			"Virtual environment activated!\n  (venv) dev@djq-corp:~/djq_portal$\n  Package installs now use the venv.",
			"That command did not complete. Check the command syntax and try again.",
			[
				"Activation scripts are created inside the environment folder.",
				"On Windows, the script is under the environment's Scripts directory.",
				"Run the activate script using the Windows path form accepted by the terminal."
			]
		)
		ch_data_act["project_tree"] = {"venv": {}}
		ch_data_act["terminal_title"] = "Command Prompt - DJQ Corp Training Workspace"
		ch_data_act["terminal_prefix"] = "C:\\djq-corp\\djq_portal>"
		ui_act.load_challenge(ch_data_act)
		_show_challenge_canvas()
		ui_act.lock_typing(true)
		if dialogue_box:
			_show_dialogue_with_log(dialogue_box, [
				{ "name": "Professor View", "text": "The path format for Windows is [color=#f0c674]<folder>\\Scripts\\activate[/color]." },
				{ "name": "Professor View", "text": "Run the [color=#f0c674]activate[/color] script from the [color=#f0c674]Scripts[/color] directory inside [color=#f0c674]venv[/color]." }
			])
			await dialogue_box.dialogue_finished
		ui_act.lock_typing(false)
		await _await_challenge_done(ui_act)

		if dialogue_box:
			_show_dialogue_with_log(dialogue_box, [
				{ "name": "Professor View", "text": "Good. Your environment is active." },
				{ "name": "Professor View", "text": "Now we need to install [color=#f0c674]Django[/color] inside this environment." }
			])
			await dialogue_box.dialogue_finished

	_before_teaching_slides()

	# ─── Teaching Slide 0.5: Installing Django ───────────────────
	_show_teaching_slide({
		"icon": "📦",
		"title": "Installing Django",
		"subtitle": "pip install django",
		"bullets": [
			"[b]pip[/b] is Python's package manager.",
			"Django is installed from PyPI using [b]pip install django[/b].",
			"Always install inside your [b]activated venv[/b], never globally.",
			"You can verify with: [b]python -m django --version[/b]"
		],
		"code": "pip install django\n# Successfully installed Django-5.0",
		"header": "MODULE 1 — PROJECT SETUP",
		"header_icon": "🐍",
		"slide_num": "3 / 17"
	})
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor View", "text": "Your virtual environment is empty right now." },
			{ "name": "Professor View", "text": "You must install Django [color=#f0c674]inside[/color] this environment using [color=#f0c674]pip[/color]." },
			{ "name": "Student", "text": "What's pip?" },
			{ "name": "Professor View", "text": "[color=#f0c674]pip[/color] is Python's package installer. Think of it like an app store for Python libraries." },
			{ "name": "Professor View", "text": "One command. That's all it takes." }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.3).timeout

	await _transition_from_teaching_to_ide(skip_ide)

	# ─── Coding Challenge 0.5: pip install django ─────────────────
	if not skip_ide:
		var ui = await _ensure_challenge_ui()
		var ch_data = _make_challenge(
			"view_pip_django",
			"Install Django",
			"python",
			"terminal.py",
			["# Install the Django framework using pip", "# Make sure your venv is activated first!"],
			[
				"Install the [b]Django[/b] package with [b]pip[/b] inside the active environment",
				"Why: pip is Python's package manager. Installing Django gives you the framework needed to build powerful web applications."
			],
			"Type your command here...",
			[
				"pip install django",
				"pip3 install django",
				"pip install Django",
				"pip3 install Django"
			],
			"✅ Collecting django\n  Downloading Django-5.0-py3-none-any.whl (8.1 MB)\nSuccessfully installed Django-5.0 asgiref-3.7.2 sqlparse-0.4.4",
			"ERROR: Could not find a version that satisfies the requirement. Check your command.",
			[
				"Install packages into the currently active environment.",
				"Use Python's package installer and its package-install action.",
				"The package to add is Django; its package name is django."
			]
		)
		ch_data["solution_code"] = "pip install django"
		ch_data["project_tree"] = {"venv": {}}
		ui.load_challenge(ch_data)
		_show_challenge_canvas()
		if ui.has_method("is_intro_active") and ui.is_intro_active():
			await ui.intro_dismissed
		ui.lock_typing(true)
		if dialogue_box:
			_show_dialogue_with_log(dialogue_box, [
				{ "name": "Professor View", "text": "The format is [color=#f0c674]pip install <package>[/color]." },
				{ "name": "Professor View", "text": "Use [color=#f0c674]pip[/color] to install the [color=#f0c674]django[/color] package." }
			])
			await dialogue_box.dialogue_finished
		ui.lock_typing(false)
		await _await_challenge_done(ui)
		
		if dialogue_box:
			_show_dialogue_with_log(dialogue_box, [
				{ "name": "Professor View", "text": "Django is now installed." },
				{ "name": "Professor View", "text": "Remember: [color=#f0c674]venv first[/color], then [color=#f0c674]pip install[/color]. In that order. Always." }
			])
			await dialogue_box.dialogue_finished

	_before_teaching_slides()

	# ─── Teaching Slide 1: Project vs App ─────────────────────────
	_show_teaching_slide({
		"icon": "🏗️",
		"title": "Project vs App",
		"subtitle": "Understanding Django's architecture",
		"bullets": [
			"A [b]Project[/b] is the entire web application system",
			"An [b]App[/b] is a feature module inside your project",
			"One project can have [b]many apps[/b] (blog, users, api…)",
			"[b]django-admin startproject[/b] creates the project skeleton"
		],
		"code": "django-admin startproject mysite",
		"header": "MODULE 1 — PROJECT SETUP",
		"header_icon": "🐍",
		"slide_num": "4 / 17"
	})
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor View", "text": "Now that your environment is secure, we build the structure." },
			{ "name": "Professor View", "text": "A [color=#f0c674]Project[/color] is the whole system. Your entire website." },
			{ "name": "Professor View", "text": "An [color=#f0c674]App[/color] is a single feature inside it. Like a blog, or user accounts." },
			{ "name": "Student", "text": "So one project can have multiple apps?" },
			{ "name": "Professor View", "text": "Exactly. And that's what makes Django [color=#f0c674]scalable[/color]." }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.3).timeout

	await _transition_from_teaching_to_ide(skip_ide)
	
	# ─── Coding Challenge 1: startproject ─────────────────────────
	if not skip_ide:
		var ui = await _ensure_challenge_ui()
		var ch_data = _make_challenge(
			"view_startproject",
			"Create a Django Project",
			"python",
			"terminal.py",
			["# Create a new Django project called 'mysite'"],
			[
				"Create a Django project named [b]mysite[/b]",
				"Why: django-admin creates the foundational folder structure and settings files required for every Django app."
			],
			"Type your command here...",
			[
				"django-admin startproject mysite",
				"django-admin startproject mysite ."
			],
			"✅ Project 'mysite' created successfully!",
			"That command did not complete. Check the command syntax and try again.",
			[
				"Django's command-line utility creates project scaffolding.",
				"Choose the action for creating a project rather than an app.",
				"Use the project identifier requested in the task."
			]
		)
		ch_data["project_tree"] = {"venv": {}}
		ch_data["solution_code"] = "django-admin startproject mysite"
		ch_data["project_tree_on_success"] = {"venv": {}, "mysite": {"__init__.py": "file", "asgi.py": "file", "settings.py": "file", "urls.py": "file", "wsgi.py": "file"}, "manage.py": "file"}
		ui.load_challenge(ch_data)
		_show_challenge_canvas()
		if ui.has_method("is_intro_active") and ui.is_intro_active():
			await ui.intro_dismissed
		ui.lock_typing(true)
		if dialogue_box:
			_show_dialogue_with_log(dialogue_box, [
				{ "name": "Professor View", "text": "Create a new Django project called [color=#f0c674]mysite[/color]." },
				{ "name": "Student", "text": "Do we have to name it 'mysite'?" },
				{ "name": "Professor View", "text": "No, you can name the project anything. But 'mysite' is standard convention for learning." },
				{ "name": "Professor View", "text": "The format is [color=#f0c674]django-admin <command> <name>[/color]." },
				{ "name": "Professor View", "text": "Use [color=#f0c674]django-admin[/color] with the [color=#f0c674]startproject[/color] command to create it." }
			])
			await dialogue_box.dialogue_finished
		ui.lock_typing(false)
		await _await_challenge_done(ui)

	# ─── Coding Challenge 1.1: cd mysite ─────────────────────────────
	if not skip_ide:
		var ui = await _ensure_challenge_ui()
		var ch_data = _make_challenge(
			"view_cd_mysite",
			"Navigate to Project Folder",
			"python",
			"terminal.py",
			["# Navigate into your newly created project directory!"],
			[
				"Change into the project directory [b]mysite[/b], where manage.py is located",
				"Why: manage.py exists only inside the 'mysite' folder. You can't use it if you are not inside the correct folder."
			],
			"Type your command here...",
			[
				"cd mysite",
				"cd ./mysite",
				"cd mysite/"
			],
			"✅ Changed directory to mysite/",
			"That command did not complete. Check the command syntax and try again.",
			[
				"The terminal must enter the folder created by the project setup command.",
				"Use the shell command that changes the current directory, with mysite as its target."
			]
		)
		ch_data["project_tree"] = {"venv": {}, "mysite": {"__init__.py": "file", "asgi.py": "file", "settings.py": "file", "urls.py": "file", "wsgi.py": "file"}, "manage.py": "file"}
		ch_data["solution_code"] = "cd mysite"
		ch_data["active_dir"] = "websites"
		ui.load_challenge(ch_data)
		_show_challenge_canvas()
		if ui.has_method("is_intro_active") and ui.is_intro_active():
			await ui.intro_dismissed
		ui.lock_typing(true)
		if dialogue_box:
			_show_dialogue_with_log(dialogue_box, [
				{ "name": "Professor View", "text": "The format is [color=#f0c674]cd <directory>[/color]." },
				{ "name": "Professor View", "text": "Navigate into it using the [color=#f0c674]cd[/color] command followed by the project name." }
			])
			await dialogue_box.dialogue_finished
		ui.lock_typing(false)
		await _await_challenge_done(ui)

		if dialogue_box:
			_show_dialogue_with_log(dialogue_box, [
				{ "name": "Professor View", "text": "Good. You are now inside the project directory where [color=#f0c674]manage.py[/color] lives." }
			])
			await dialogue_box.dialogue_finished

	_before_teaching_slides()

	# ─── Teaching Slide 2: manage.py — The Command Center ────────
	_show_teaching_slide({
		"icon": "⚙️",
		"title": "manage.py",
		"subtitle": "Your project's command center",
		"bullets": [
			"[b]manage.py[/b] is the tool you use to control your project",
			"[b]migrate[/b] — prepares the database infrastructure",
			"[b]runserver[/b] — starts the development server",
			"[b]startapp[/b] — creates a new app inside the project"
		],
		"code": "python manage.py migrate\npython manage.py runserver",
		"header": "MODULE 1 — PROJECT SETUP",
		"header_icon": "🐍",
		"slide_num": "5 / 17"
	})
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor View", "text": "When you create a project, Django gives you a file called [color=#f0c674]manage.py[/color]." },
			{ "name": "Professor View", "text": "This is your [color=#f0c674]command center[/color]. Everything flows through it." },
			{ "name": "Student", "text": "So we never run Django directly?" },
			{ "name": "Professor View", "text": "Correct. But before you run the server, you must format the initial database." },
			{ "name": "Professor View", "text": "To do this, we [color=#f0c674]migrate[/color]." }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.3).timeout

	await _transition_from_teaching_to_ide(skip_ide)

	# ─── Coding Challenge 1.2: migrate ─────────────────────────────
	if not skip_ide:
		var ui = await _ensure_challenge_ui()
		var ch_data = _make_challenge(
			"view_migrate",
			"Migrate Database",
			"python",
			"terminal.py",
			["# Apply the initial database migrations"],
			[
				"Use the project's [b]manage.py[/b] command to apply the pending database migrations",
				"Why: 'migrate' prepares the default database tables needed by Django for things like users and sessions."
			],
			"Type your command here...",
			[
				"python manage.py migrate",
				"python3 manage.py migrate",
				"py manage.py migrate"
			],
			"✅ Operations to perform:
  Apply all migrations: admin, auth, contenttypes, sessions
Running migrations:
  Applying contenttypes.0001_initial... OK
  Applying auth.0001_initial... OK",
			"That command did not complete. Check the command syntax and try again.",
			[
				"The database has pending schema changes from Django migrations.",
				"Use the project's management script and its migration-application action."
			]
		)
		ch_data["solution_code"] = "python manage.py migrate"
		ch_data["project_tree"] = {"venv": {}, "mysite": {"__init__.py": "file", "asgi.py": "file", "settings.py": "file", "urls.py": "file", "wsgi.py": "file"}, "manage.py": "file"}
		ui.load_challenge(ch_data)
		_show_challenge_canvas()
		if ui.has_method("is_intro_active") and ui.is_intro_active():
			await ui.intro_dismissed
		ui.lock_typing(true)
		if dialogue_box:
			_show_dialogue_with_log(dialogue_box, [
				{ "name": "Professor View", "text": "The format is [color=#f0c674]python manage.py <command>[/color]." },
				{ "name": "Professor View", "text": "Run [color=#f0c674]manage.py[/color] through python, passing the [color=#f0c674]migrate[/color] command." }
			])
			await dialogue_box.dialogue_finished
		ui.lock_typing(false)
		await _await_challenge_done(ui)
		ui.is_completed = false
		
		if dialogue_box:
			_show_dialogue_with_log(dialogue_box, [
				{ "name": "Professor View", "text": "Good. The database is prepped." },
				{ "name": "Professor View", "text": "Now start the server so we can see the site." }
			])
			await dialogue_box.dialogue_finished
		await get_tree().create_timer(0.3).timeout
		
		# Now runserver challenge
		var ch_data2 = _make_challenge(
			"view_runserver",
			"Start the Server",
			"python",
			"terminal.py",
			["# Start the Django development server"],
			[
				"Start Django's local development server",
				"Why: The dev server runs your code locally on port 8000 so you can test your app in the browser."
			],
			"Type your command here...",
			[
				"python manage.py runserver",
				"python3 manage.py runserver",
				"py manage.py runserver"
			],
			"✅ Django version 5.0, using settings 'mysite.settings'\nStarting development server at http://127.0.0.1:8000/\nQuit the server with CONTROL-C.",
			"That command did not complete. Check the command syntax and try again.",
			[
				"Django has a local server intended for development.",
				"Run the server-starting management action through manage.py."
			]
		)
		ch_data2["solution_code"] = "python manage.py runserver"
		ch_data2["project_tree"] = {"venv": {}, "mysite": {"__init__.py": "file", "asgi.py": "file", "settings.py": "file", "urls.py": "file", "wsgi.py": "file"}, "manage.py": "file"}
		ui.load_challenge(ch_data2)
		_show_challenge_canvas()
		if ui.has_method("is_intro_active") and ui.is_intro_active():
			await ui.intro_dismissed
		ui.lock_typing(true)
		if dialogue_box:
			_show_dialogue_with_log(dialogue_box, [
				{ "name": "Professor View", "text": "Use the format [color=#f0c674]python manage.py <command>[/color]." },
				{ "name": "Professor View", "text": "Make Python run [color=#f0c674]manage.py[/color] with the [color=#f0c674]runserver[/color] argument." }
			])
			await dialogue_box.dialogue_finished
		ui.lock_typing(false)
		await _await_challenge_done(ui)

	_before_teaching_slides()

	# ─── Teaching Slide 3: Startapp ─────────────────────────
	_show_teaching_slide({
		"icon": "🧩",
		"title": "Creating an App",
		"subtitle": "Building a feature module",
		"bullets": [
			"[b]python manage.py startapp appname[/b]",
			"Generates a folder for your specific feature.",
			"Contains views.py, models.py, admin.py.",
			"Next step: register it."
		],
		"code": "python manage.py startapp blog",
		"snippet_preview": {
			"lang": "terminal",
			"preview_title": "App Scaffold",
			"theme": "dark",
			"bbcode": "[color=#7ee787]myapp/ created!\n  models.py  views.py  admin.py  apps.py[/color]"
		},
		"faq": [
			{"q": "Project vs App — what is the difference?", "a": "A Project is the whole website config; an App is one reusable feature module like blog or users."},
			{"q": "Where do I register a new app?", "a": "Add its name to INSTALLED_APPS inside settings.py."}
		],
		"header": "MODULE 1 — PROJECT SETUP",
		"header_icon": "🐍",
		"slide_num": "6 / 17"
	})
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor View", "text": "The server works. But a project completely devoid of apps is useless." },
			{ "name": "Professor View", "text": "We need to create a dedicated [color=#f0c674]app[/color] module." }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.3).timeout

	await _run_slide_fill_blank(
		"python manage.py [ ____ ] blog",
		"python manage.py startapp blog",
		["startapp", "startproject", "migrate"],
		0,
		"Goal: Create a new Django [b]app[/b] named [b]blog[/b]"
	)

	await _transition_from_teaching_to_ide(skip_ide)

	# ─── Coding Challenge 2: startapp ─────────────────────────────
	if not skip_ide:
		var ui = await _ensure_challenge_ui()
		var ch_data = _make_challenge(
			"view_startapp",
			"Create a Django App",
			"python",
			"terminal.py",
			["# Create a new app called 'blog' inside your project"],
			[
				"Create a Django app named [b]blog[/b] inside the project",
				"Why: Projects are built out of smaller apps (like 'store' or 'blog') to keep code organized and modular."
			],
			"Type your command here...",
			[
				"python manage.py startapp blog",
				"python3 manage.py startapp blog",
				"py manage.py startapp blog"
			],
			"✅ App 'blog' created successfully!",
			"That command did not complete. Check the command syntax and try again.",
			[
				"A Django project can contain multiple applications.",
				"Use the project's management script to create the app named blog."
			]
		)
		ch_data["project_tree"] = {"venv": {}, "mysite": {"__init__.py": "file", "asgi.py": "file", "settings.py": "file", "urls.py": "file", "wsgi.py": "file"}, "manage.py": "file"}
		ch_data["solution_code"] = "python manage.py startapp blog"
		ch_data["project_tree_on_success"] = {"venv": {}, "mysite": {"__init__.py": "file", "asgi.py": "file", "settings.py": "file", "urls.py": "file", "wsgi.py": "file"}, "blog": {"__init__.py": "file", "admin.py": "file", "apps.py": "file", "models.py": "file", "tests.py": "file", "views.py": "file", "templates": {"home.html": "file", "base.html": "file", "book_list.html": "file", "book_form.html": "file"}, "static": {"css": {"style.css": "file"}}}, "manage.py": "file"}
		ui.load_challenge(ch_data)
		_show_challenge_canvas()
		if ui.has_method("is_intro_active") and ui.is_intro_active():
			await ui.intro_dismissed
		ui.lock_typing(true)
		if dialogue_box:
			_show_dialogue_with_log(dialogue_box, [
				{ "name": "Professor View", "text": "Create an app called [color=#f0c674]blog[/color] using manage.py." },
				{ "name": "Student", "text": "And just like 'mysite', I assume we could name this app whatever feature we are building? Like 'store' or 'users'?" },
				{ "name": "Professor View", "text": "Exactly. Whatever feature it will hold. For this module, we build a blog." },
				{ "name": "Professor View", "text": "The format is [color=#f0c674]python manage.py startapp <name>[/color]." },
				{ "name": "Professor View", "text": "Pass the [color=#f0c674]startapp[/color] command to [color=#f0c674]manage.py[/color] with the name [color=#f0c674]blog[/color]." }
			])
			await dialogue_box.dialogue_finished
		ui.lock_typing(false)
		await _await_challenge_done(ui)

	_before_teaching_slides()

	# ─── Teaching Slide 4: INSTALLED_APPS ─────────────────────────
	_show_teaching_slide({
		"icon": "📋",
		"title": "INSTALLED_APPS",
		"subtitle": "Registering your apps",
		"bullets": [
			"Creating an app isn't enough — you must [b]register[/b] it",
			"[b]settings.py[/b] contains your project's configuration",
			"[b]INSTALLED_APPS[/b] is the list of active apps",
			"Use the app's AppConfig dotted path to select its configuration class",
			"Django loads the configuration class declared in blog/apps.py. Its name and capitalization matter."
		],
		"code": "# settings.py\nINSTALLED_APPS = [\n    'django.contrib.admin',\n    'django.contrib.auth',\n    # Add the dotted path to the class declared in blog/apps.py.\n]",
		"header": "MODULE 1 — PROJECT SETUP",
		"header_icon": "🐍",
		"slide_num": "7 / 17"
	})
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor View", "text": "This is where [color=#f0c674]most beginners get stuck[/color]." },
			{ "name": "Professor View", "text": "You create an app. You write code. You run the server. [color=#f0c674]Nothing works.[/color]" },
			{ "name": "Student", "text": "Why not?" },
			{ "name": "Professor View", "text": "Because you forgot to [color=#f0c674]register your app[/color] in settings.py." },
			{ "name": "Professor View", "text": "If your app isn't in [color=#f0c674]INSTALLED_APPS[/color], Django doesn't know it exists." },
			{ "name": "Professor View", "text": "Always register your app. [color=#f0c674]Always[/color]." }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.3).timeout
	
	await _transition_from_teaching_to_ide(skip_ide)

	# ─── Coding Challenge 3: Register app ─────────────────────────
	if not skip_ide:
		var ui = await _ensure_challenge_ui()
		var ch_data = _make_challenge(
			"view_register_app",
			"Register Your App",
			"python",
			"settings.py",
			[
				"INSTALLED_APPS = [",
				"    'django.contrib.admin',",
				"    'django.contrib.auth',",
				"    'django.contrib.contenttypes',",
				"    # Add the blog app's AppConfig path below:",
				"    ",
				"]"
			],
			[
				"In [b]settings.py[/b], register the blog app using its explicit AppConfig dotted path. Find the class in [b]blog/apps.py[/b].",
				"Find the configuration class in blog/apps.py, then refer to it using the app package and module path."
			],
			"Enter the AppConfig dotted path...",
			[
				"    'blog.apps.BlogConfig',",
				"    \"blog.apps.BlogConfig\","
			],
			"✅ blog.apps.BlogConfig registered!\n  Django now loads the blog AppConfig.\n  Models, views, and templates will be loaded.",
			"Error: Use the exact AppConfig dotted path from blog/apps.py.",
			[
				"Open blog/apps.py and find the AppConfig class declaration.",
				"Use this pattern, keeping the exact capitalization: '<app_package>.apps.<ConfigClass>'."
			]
		)
		ch_data["solution_code"] = "INSTALLED_APPS = [\n    'django.contrib.admin',\n    'django.contrib.auth',\n    'django.contrib.contenttypes',\n    # Custom AppConfig defined in blog/apps.py:\n    'blog.apps.BlogConfig',\n]"
		ch_data["project_tree"] = {"venv": {}, "mysite": {"__init__.py": "file", "asgi.py": "file", "settings.py": "file", "urls.py": "file", "wsgi.py": "file"}, "blog": {"__init__.py": "file", "admin.py": "file", "apps.py": "file", "models.py": "file", "tests.py": "file", "views.py": "file", "templates": {"home.html": "file", "base.html": "file", "book_list.html": "file", "book_form.html": "file"}, "static": {"css": {"style.css": "file"}}}, "manage.py": "file"}
		ui.load_challenge(ch_data)
		_show_challenge_canvas()
		if ui.has_method("is_intro_active") and ui.is_intro_active():
			await ui.intro_dismissed
		ui.lock_typing(true)
		if dialogue_box:
			_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor View", "text": "Register the app using the configuration class declared in blog/apps.py." },
			{ "name": "Professor View", "text": "Follow the pattern: [color=#f0c674]<app_package>.apps.<ConfigClass>[/color]" }
			])
			await dialogue_box.dialogue_finished
		ui.lock_typing(false)
		await _await_challenge_done(ui)

	_before_teaching_slides()

	# ─── Teaching Slide 5: File Structure ─────────────────────────
	_show_teaching_slide({
		"icon": "📁",
		"title": "Django File Structure",
		"subtitle": "Know what each file does",
		"bullets": [
			"[b]settings.py[/b] — project configuration",
			"[b]urls.py[/b] — URL routing, directs traffic",
			"[b]views.py[/b] — logic that handles requests",
			"[b]models.py[/b] — database definitions, next semester"
		],
		"code": "mysite/\n├── manage.py\n├── mysite/\n│   ├── settings.py\n│   ├── urls.py\n│   └── wsgi.py\n└── blog/\n    ├── views.py\n    ├── models.py\n    └── urls.py",
		"header": "MODULE 1 — PROJECT SETUP",
		"header_icon": "🐍",
		"slide_num": "8 / 17"
	})
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor View", "text": "Let me show you what Django created for you." },
			{ "name": "Professor View", "text": "[color=#f0c674]urls.py[/color] directs traffic. [color=#f0c674]views.py[/color] handles logic." },
			{ "name": "Student", "text": "And models.py?" },
			{ "name": "Professor View", "text": "That's for [color=#f0c674]databases[/color]. You'll learn that next semester with Professor Query." },
			{ "name": "Professor View", "text": "You now have a fully working project setup. Well done." }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.3).timeout

	if dialogue_box and dialogue_box is CanvasLayer and not skip_ide:
		dialogue_box.layer = _original_dialogue_layer

func _play_module_2_views_routing(skip_ide: bool):
	dialogue_box = _get_dialogue_box()
	_before_teaching_slides()
	
	# ─── Teaching Slide 5: URL Patterns ───────────────────────────
	_show_teaching_slide({
		"icon": "🔗",
		"title": "URL Patterns",
		"subtitle": "Directing traffic in Django",
		"bullets": [
			"[b]urls.py[/b] maps URLs to view functions",
			"[b]path()[/b] defines a single URL route",
			"The first argument is the [b]URL pattern[/b]",
			"The second argument is the [b]view function[/b] to call"
		],
		"code": "# urls.py\nfrom django.urls import path\nfrom . import views\n\nurlpatterns = [\n    path('home/', views.home),\n]",
		"header": "MODULE 2 — VIEWS & ROUTING",
		"header_icon": "🌐",
		"slide_num": "9 / 17"
	})
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor View", "text": "Now that you have a project… how does Django know what to show?" },
			{ "name": "Student", "text": "Like… when someone visits a page?" },
			{ "name": "Professor View", "text": "Exactly. When a user visits [color=#f0c674]/home/[/color], Django checks [color=#f0c674]urls.py[/color]." },
			{ "name": "Professor View", "text": "It looks for a matching [color=#f0c674]path[/color]. If it finds one, it calls the connected [color=#f0c674]view[/color]." },
			{ "name": "Student", "text": "So urls.py is like a traffic director?" },
			{ "name": "Professor View", "text": "Precisely. URL = route. View = logic." }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.2).timeout
	
	# ─── Teaching Slide 6: View Functions ─────────────────────────
	_show_teaching_slide({
		"icon": "👁️",
		"title": "View Functions",
		"subtitle": "Where the logic lives",
		"bullets": [
			"A [b]view[/b] is a Python function that takes a [b]request[/b]",
			"It processes data and returns a [b]response[/b]",
			"[b]HttpResponse[/b] sends raw text/HTML back",
			"Views connect [b]URLs[/b] to what the user sees"
		],
		"code": "# views.py\nfrom django.http import HttpResponse\n\ndef home(request):\n    return HttpResponse('Welcome!')",
		"snippet_preview": {
			"lang": "views.py",
			"preview_title": "Browser Response",
			"theme": "light",
			"bbcode": "[color=#1f2937][font_size=16]Hello Django![/font_size][/color]"
		},
		"faq": [
			{"q": "Why does every view accept request?", "a": "Django passes an HttpRequest object containing URL path, method (GET/POST), and user info."},
			{"q": "What must every Django view return?", "a": "An HttpResponse object (or render(), which builds an HttpResponse for you)."}
		],
		"header": "MODULE 2 — VIEWS & ROUTING",
		"header_icon": "🌐",
		"slide_num": "10 / 17",
		"reference": "Source: Django 6.1 Docs (Ch. 2.8.1, pp. 64-65) | https://docs.djangoproject.com/en/6.1/howto/static-files/"
	})
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor View", "text": "A [color=#f0c674]view[/color] is just a Python function." },
			{ "name": "Professor View", "text": "It receives a [color=#f0c674]request[/color] — and returns a [color=#f0c674]response[/color]." },
			{ "name": "Student", "text": "That's it? Just a function?" },
			{ "name": "Professor View", "text": "That's it. But what you do [color=#f0c674]inside[/color] that function is everything." },
			{ "name": "Professor View", "text": "Query databases. Check permissions. Render templates. All inside the view." },
			{ "name": "Professor View", "text": "Now connect them. Write a URL path." }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.3).timeout
	
	await _run_slide_quick_check(
		"What is the required [b]first parameter[/b] of a Django function-based view?",
		["response", "request", "settings"],
		1,
		"Every Django view receives the incoming HttpRequest as its first parameter."
	)

	await _transition_from_teaching_to_ide(skip_ide)
	
	# ─── Coding Challenge ─────────────────────────────────────────
	if skip_ide:
		return
	
	var ui = await _ensure_challenge_ui()
	var ch_data = _make_challenge(
			"view_urlpath",
			"Connect URLs, Views & Templates",
			"django",
			"urls.py",
			[
				"from django.urls import path",
				"from . import views",
				"",
				"urlpatterns = [",
				"    # Add a path for 'home/' that calls views.home",
				"]"
			],
			[
				"In [b]urls.py[/b], add the route for [b]home/[/b] using path().",
				"In [b]views.py[/b], return the requested page response.",
				"In [b]templates/home.html[/b], add a level-one heading displaying [b]Welcome![/b].",
				"Why: This represents the core Django flow (MTV). The URL routes traffic, the View processes it, and the Template displays the result."
			],
			"Type your code here...",
			[],
			# replaced by per-file dict below
		"✅ All 3 files connected!\n  urls.py → views.home → home.html\n  Your first Django page is live!",
			"ImproperlyConfigured: Check all 3 files — each tab needs the correct code!",
			[
				"Connect the URL pattern to the home view using the imports already in urls.py.",
				"Return an HTTP response from the view with the welcome text required by the task.",
				"Present the welcome text as the page's primary heading."
			]
		)
	ch_data["files"] = {
		"urls.py": "from django.urls import path\nfrom . import views\n\nurlpatterns = [\n    # Add a path for 'home/' that calls views.home\n]",
		"views.py": "from django.http import HttpResponse\n\ndef home(request):\n    # Return an HttpResponse with 'Welcome!'\n    ",
		"templates/home.html": "<!-- Add a heading that says Welcome! -->\n"
	}
	ch_data["active_file"] = "urls.py"
	ch_data["starter_code"] = ""
	# Per-file expected answers (dict = multi-tab-edit mode)
	ch_data["expected_answers"] = {
		"urls.py": [
			"    path('home/', views.home)",
			"    path('home/',views.home)",
			"    path(\"home/\", views.home)",
			"    path('home/', views.home, name='home')",
			"    path(\"home/\", views.home, name=\"home\")"
		],
		"views.py": [
			"    return HttpResponse('Welcome!')",
			"    return HttpResponse(\"Welcome!\")"
		],
		"templates/home.html": [
			"<h1>Welcome!</h1>",
			"<h1>Welcome! </h1>"
		]
	}
	ch_data["solution_files"] = {
		"urls.py": "from django.urls import path\nfrom . import views\n\nurlpatterns = [\n    # Add a path for 'home/' that calls views.home\n    path('home/', views.home)\n]",
		"views.py": "from django.http import HttpResponse\n\ndef home(request):\n    # Return an HttpResponse with 'Welcome!'\n    return HttpResponse('Welcome!')",
		"templates/home.html": "<!-- Add a heading that says Welcome! -->\n<h1>Welcome!</h1>"
	}
	ch_data["validation_mode"] = "server_ast"
	
	ch_data["project_tree"] = {"venv": {}, "mysite": {"__init__.py": "file", "asgi.py": "file", "settings.py": "file", "urls.py": "file", "wsgi.py": "file"}, "blog": {"__init__.py": "file", "admin.py": "file", "apps.py": "file", "models.py": "file", "tests.py": "file", "views.py": "file", "templates": {"home.html": "file", "base.html": "file", "book_list.html": "file", "book_form.html": "file"}, "static": {"css": {"style.css": "file"}}}, "manage.py": "file"}
	ui.load_challenge(ch_data)
	_show_challenge_canvas()
	if ui.has_method("is_intro_active") and ui.is_intro_active():
		await ui.intro_dismissed
	ui.lock_typing(true)
	
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor View", "text": "This time you're editing [color=#f0c674]all three files[/color]." },
			{ "name": "Professor View", "text": "In [color=#f0c674]urls.py[/color]: construct [color=#f0c674]path('route', views.function)[/color]." },
			{ "name": "Professor View", "text": "In [color=#f0c674]views.py[/color]: use [color=#f0c674]return HttpResponse('Text')[/color]." },
			{ "name": "Professor View", "text": "In [color=#f0c674]templates/home.html[/color]: format the heading as [color=#f0c674]<h1>Text</h1>[/color]." },
			{ "name": "Professor View", "text": "Switch between tabs to edit each file. All three must be correct." }
		])
		await dialogue_box.dialogue_finished
	
	ui.lock_typing(false)
	
	await _await_challenge_done(ui)
	
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor View", "text": "Good. You just connected a [color=#f0c674]URL[/color] to a [color=#f0c674]view[/color]." },
			{ "name": "Professor View", "text": "This is the core of Django's routing system. Every page works this way." },
			{ "name": "Professor View", "text": "But returning raw text isn't enough. We need [color=#f0c674]templates[/color]." }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.3).timeout

	# ─── URL routing lesson ───────────────────────────────────────
	_show_teaching_slide({
		"icon": "📬",
		"title": "URLs Are Like City Addresses",
		"subtitle": "Every page has a specific route",
		"bullets": [
			"Django's [b]urls.py[/b] is like a city map.",
			"Each URL path is an [b]address[/b] that leads to a specific [b]building[/b] (view).",
			"You can't get to the bakery by going to the police station address.",
			"The same logic applies to web apps — wrong URL = wrong page."
		],
		"code": "# Real life → Django URL:\n# 'Report a crime'    →  /police-station/\n# 'Buy some bread'    →  /bakery/\n# 'See a doctor'      →  /hospital/",
		"header": "MODULE 2 — VIEWS & ROUTING",
		"header_icon": "🌐",
		"slide_num": "6 / 17",
		"reference": "Source: Django 6.1 Docs (Ch. 2.3-2.8, pp. 22-65) | https://docs.djangoproject.com/en/6.1/ | W3Schools: https://www.w3schools.com/django/"
	})
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor View", "text": "Before we move to templates, let's connect routing to a familiar city map." },
			{ "name": "Professor View", "text": "Think of Django's urls.py like a [color=#f0c674]city map[/color]. Every URL is an address." },
			{ "name": "Professor View", "text": "Here are two examples:" },
			{ "name": "Professor View", "text": "[color=#f0c674]'I need to report a crime'[/color] → Routes to [color=#98c379]/police-station/[/color]" },
			{ "name": "Professor View", "text": "[color=#f0c674]'I want to buy some bread'[/color] → Routes to [color=#98c379]/bakery/[/color]" },
			{ "name": "Professor View", "text": "The key idea is simple: each path must lead to the view responsible for that destination." }
		])
		await dialogue_box.dialogue_finished

	await _transition_from_teaching_to_ide(skip_ide)

# ══════════════════════════════════════════════════════════════════════
#  MODULE 3 — Templates / DTL (Dynamic HTML Rendering)
# ══════════════════════════════════════════════════════════════════════

func _play_module_3_templates(skip_ide: bool):
	dialogue_box = _get_dialogue_box()
	_before_teaching_slides()
	
	# ─── Teaching Slide 7: Django Template Language ────────────────
	_show_teaching_slide({
		"icon": "📄",
		"title": "Django Templates",
		"subtitle": "Dynamic HTML with Python data",
		"bullets": [
			"Templates are [b]HTML files[/b] with special Django tags",
			"[b]{{ variable }}[/b] inserts Python data into HTML",
			"[b]{% tag %}[/b] adds logic like loops and conditions",
			"Views pass data to templates via [b]context[/b] dictionaries"
		],
		"code": "<!-- template.html -->\n<h1>Hello, {{ user.name }}!</h1>\n<p>You have {{ message_count }} messages.</p>",
		"header": "MODULE 3 — TEMPLATES",
		"header_icon": "📄",
		"slide_num": "11 / 17",
		"reference": "Source: Django 6.1 Docs (Ch. 2.5.3 & 3.5, pp. 37-40, 380-395) | https://docs.djangoproject.com/en/6.1/topics/templates/ | W3Schools: https://www.w3schools.com/django/django_templates.php"
	})
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor View", "text": "Right now, your views return raw text. That's useless for real websites." },
			{ "name": "Student", "text": "So how do we return actual HTML?" },
			{ "name": "Professor View", "text": "[color=#f0c674]Templates[/color]. They're HTML files with special Django syntax." },
			{ "name": "Professor View", "text": "Double curly braces — [color=#f0c674]{{ variable }}[/color] — inject Python data into HTML." },
			{ "name": "Student", "text": "So we can show different things for different users?" },
			{ "name": "Professor View", "text": "Exactly. That's what makes a website [color=#f0c674]dynamic[/color]." }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.2).timeout
	
	# ─── Teaching Slide 8: render() and Context ───────────────────
	_show_teaching_slide({
		"icon": "🔄",
		"title": "render() & Context",
		"subtitle": "Connecting views to templates",
		"bullets": [
			"[b]render()[/b] combines a template with data and returns HTML",
			"The [b]context[/b] is a dictionary of variables for the template",
			"Template files go in a [b]templates/[/b] folder inside your app",
			"This replaces [b]HttpResponse[/b] for real pages"
		],
		"code": "# views.py\nfrom django.shortcuts import render\n\ndef home(request):\n    context = {'name': 'Alice'}\n    return render(request, 'home.html', context)",
		"snippet_preview": {
			"lang": "views.py",
			"preview_title": "Rendered Template",
			"theme": "light",
			"bbcode": "[color=#1f2937]Welcome, [b]Alex[/b]![/color]"
		},
		"faq": [
			{"q": "What is the context dictionary for?", "a": "It passes Python variables from your view into the HTML template as {{ variable }}."},
			{"q": "Where does Django look for home.html?", "a": "Inside each registered app's templates/ folder."}
		],
		"header": "MODULE 3 — TEMPLATES",
		"header_icon": "📄",
		"slide_num": "12 / 17",
		"reference": "Source: Django 6.1 Docs (Ch. 2.3-2.8, pp. 22-65) | https://docs.djangoproject.com/en/6.1/ | W3Schools: https://www.w3schools.com/django/"
	})
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor View", "text": "To use a template, you use the [color=#f0c674]render()[/color] function." },
			{ "name": "Professor View", "text": "It takes three things: the [color=#f0c674]request[/color], the [color=#f0c674]template name[/color], and a [color=#f0c674]context dictionary[/color]." },
			{ "name": "Professor View", "text": "The context is just a Python dictionary. Keys become template variables." },
			{ "name": "Student", "text": "So {{ name }} in the template shows whatever 'name' is in the context?" },
			{ "name": "Professor View", "text": "Exactly. Now write a template variable." }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.3).timeout
	
	await _run_slide_fill_blank(
		"return [ ____ ](request, 'home.html', context)",
		"return render(request, 'home.html', context)",
		["render", "redirect", "print"],
		0,
		"Goal: Choose the Django function that returns a [b]rendered template response[/b] using context data"
	)

	await _transition_from_teaching_to_ide(skip_ide)
	
	# ─── Coding Challenge ─────────────────────────────────────────
	if skip_ide:
		return
	
	var ui = await _ensure_challenge_ui()
	var ch_data = _make_challenge(
			"view_template",
			"Connect View, Template & URL",
			"django",
			"templates/home.html",
			[
				"<html>",
				"<body>",
				"  <h1>Welcome!</h1>",
				"  <!-- Display the user's name below -->",
				"  <p>Hello, </p>",
				"</body>",
				"</html>"
			],
			[
				"In [b]views.py[/b], render the page with its existing context data.",
				"In [b]templates/home.html[/b], display the supplied name and preserve the greeting's punctuation and spacing.",
				"In [b]urls.py[/b], connect [b]home/[/b] to its view.",
				"Why: The context dictionary is how backend data is injected dynamically into frontend HTML templates."
			],
			"Type your code here...",
			[],
			# replaced by per-file dict below
		"✅ Template rendered!\n  Hello, Alice!\n  All 3 files working together!",
			"TemplateSyntaxError: Check all 3 files — each needs the correct code!",
			[
				"Return the rendered page with the existing request, home template, and context.",
				"Use Django template variable syntax to display the name from the user context.",
				"Keep the home route connected to the existing home view."
			]
		)
	ch_data["files"] = {
		"views.py": "from django.shortcuts import render\n\ndef home(request):\n    context = {'user': {'name': 'Alice'}}\n    # Return the rendered template with context\n    ",
		"templates/home.html": "<html>\n<body>\n  <h1>Welcome!</h1>\n  <!-- Display the user's name below -->\n  <p>Hello, </p>\n</body>\n</html>",
		"urls.py": "from django.urls import path\nfrom . import views\n\nurlpatterns = [\n    # Add a path for 'home/' that calls views.home\n]"
	}
	ch_data["active_file"] = "views.py"
	ch_data["starter_code"] = ""
	# Per-file expected answers (dict = multi-tab-edit mode)
	ch_data["expected_answers"] = {
		"views.py": [
			"    return render(request, 'home.html', context)",
			"    return render(request, \"home.html\", context)"
		],
		"templates/home.html": [
			"{{ user.name }}",
			"{{user.name}}",
			"{{ user.name}}"
		],
		"urls.py": [
			"    path('home/', views.home)",
			"    path('home/', views.home, name='home')",
			"    path(\"home/\", views.home)",
			"    path(\"home/\", views.home, name=\"home\")"
		]
	}
	ch_data["solution_files"] = {
		"views.py": "from django.shortcuts import render\n\ndef home(request):\n    context = {'user': {'name': 'Alice'}}\n    # Return the rendered template with context\n    return render(request, 'home.html', context)",
		"templates/home.html": "<html>\n<body>\n  <h1>Welcome!</h1>\n  <!-- Display the user's name below -->\n  <p>Hello, {{ user.name }}</p>\n</body>\n</html>",
		"urls.py": "from django.urls import path\nfrom . import views\n\nurlpatterns = [\n    # Add a path for 'home/' that calls views.home\n    path('home/', views.home)\n]"
	}
	ch_data["validation_mode"] = "server_ast"
	
	ch_data["project_tree"] = {"venv": {}, "mysite": {"__init__.py": "file", "asgi.py": "file", "settings.py": "file", "urls.py": "file", "wsgi.py": "file"}, "blog": {"__init__.py": "file", "admin.py": "file", "apps.py": "file", "models.py": "file", "tests.py": "file", "views.py": "file", "templates": {"home.html": "file", "base.html": "file", "book_list.html": "file", "book_form.html": "file"}, "static": {"css": {"style.css": "file"}}}, "manage.py": "file"}
	ui.load_challenge(ch_data)
	_show_challenge_canvas()
	if ui.has_method("is_intro_active") and ui.is_intro_active():
		await ui.intro_dismissed
	ui.lock_typing(true)
	
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor View", "text": "Now connect [color=#f0c674]all three files[/color] again — this time with templates." },
			{ "name": "Professor View", "text": "In [color=#f0c674]views.py[/color]: return [color=#f0c674]render(request, 'file.html', context)[/color]." },
			{ "name": "Professor View", "text": "In [color=#f0c674]templates/home.html[/color]: use [color=#f0c674]{{ variable }}[/color] to display [color=#f0c674]user.name[/color]." },
			{ "name": "Professor View", "text": "In [color=#f0c674]urls.py[/color]: construct [color=#f0c674]path('route', views.function)[/color]." },
			{ "name": "Professor View", "text": "Switch tabs and complete all three. That's how Django connects everything." }
		])
		await dialogue_box.dialogue_finished
	
	ui.lock_typing(false)
	
	await _await_challenge_done(ui)
	
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor View", "text": "Good. You just made your first [color=#f0c674]dynamic template[/color]." },
			{ "name": "Professor View", "text": "Every Django website uses this. Views pass data. Templates display it." },
			{ "name": "Professor View", "text": "One more topic. Your templates look ugly without [color=#f0c674]static files[/color]." }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.3).timeout

# ══════════════════════════════════════════════════════════════════════
#  MODULE 4 — Static Files (CSS/JS Integration)
# ══════════════════════════════════════════════════════════════════════

func _play_module_4_static_files(skip_ide: bool):
	dialogue_box = _get_dialogue_box()
	_before_teaching_slides()
	
	# ─── Teaching Slide 9: What Are Static Files? ─────────────────
	_show_teaching_slide({
		"icon": "🎨",
		"title": "Static Files",
		"subtitle": "CSS, JavaScript, and images in Django",
		"bullets": [
			"[b]Static files[/b] = CSS, JS, images — files that don't change",
			"Django does [b]NOT[/b] serve them automatically",
			"You must use [b]{% load static %}[/b] at the top of your template",
			"Then reference files with [b]{% static 'path' %}[/b]"
		],
		"code": "{% load static %}\n<html>\n<head>\n    <link rel=\"stylesheet\"\n          href=\"{% static 'css/style.css' %}\">\n</head>",
		"header": "MODULE 4 — STATIC FILES",
		"header_icon": "🎨",
		"slide_num": "13 / 17",
		"reference": "Source: Django 6.1 Docs (Ch. 2.3-2.8, pp. 22-65) | https://docs.djangoproject.com/en/6.1/ | W3Schools: https://www.w3schools.com/django/"
	})
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor View", "text": "Your templates work. But they look [color=#f0c674]terrible[/color]." },
			{ "name": "Student", "text": "Because there's no CSS?" },
			{ "name": "Professor View", "text": "Exactly. CSS, JavaScript, images — Django calls these [color=#f0c674]static files[/color]." },
			{ "name": "Professor View", "text": "And here's what confuses students: Django [color=#f0c674]doesn't serve them automatically[/color]." },
			{ "name": "Student", "text": "So how do we load them?" },
			{ "name": "Professor View", "text": "You tell Django explicitly. With a template tag: [color=#f0c674]{% load static %}[/color]." }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.2).timeout
	
	# ─── Teaching Slide 10: Static File Structure ─────────────────
	_show_teaching_slide({
		"icon": "📂",
		"title": "Static File Structure",
		"subtitle": "Where to put your CSS and JS",
		"bullets": [
			"Create a [b]static/[/b] folder inside your app",
			"Organize into subfolders: [b]css/[/b], [b]js/[/b], [b]images/[/b]",
			"Always run [b]collectstatic[/b] before deployment",
			"[b]STATIC_URL[/b] in settings.py controls the URL prefix"
		],
		"code": "blog/\n├── static/\n│   └── css/\n│       └── style.css\n├── templates/\n│   └── home.html\n└── views.py",
		"header": "MODULE 4 — STATIC FILES",
		"header_icon": "🎨",
		"slide_num": "14 / 17",
		"reference": "Source: Django 6.1 Docs (Ch. 2.8.1, pp. 64-65) | https://docs.djangoproject.com/en/6.1/howto/static-files/"
	})
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor View", "text": "Put your static files in a [color=#f0c674]static/[/color] folder inside your app." },
			{ "name": "Professor View", "text": "Organize them: [color=#f0c674]css/[/color], [color=#f0c674]js/[/color], [color=#f0c674]images/[/color]." },
			{ "name": "Professor View", "text": "In your template, always start with [color=#f0c674]{% load static %}[/color]. Without it, nothing works." },
			{ "name": "Student", "text": "So it's like registering apps — you have to be explicit?" },
			{ "name": "Professor View", "text": "Django never guesses. You [color=#f0c674]tell it everything[/color]. Now write the tag." }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.3).timeout
	
	await _transition_from_teaching_to_ide(skip_ide)
	
	if skip_ide:
		return
	
	var ui = await _ensure_challenge_ui()
	var ch_data = _make_challenge(
			"view_static",
			"Load Static Files",
			"html",
			"base.html",
			[
				"<!-- Load Django's static file system -->",
				"",
				"<html>",
				"<head>",
				"    <title>My Blog</title>",
				"</head>"
			],
			[
				"Inspect [b]settings.py[/b] for STATIC_URL",
				"Open [b]templates/base.html[/b]",
				"At the top of the template, load the built-in library used to reference the [b]static asset path[/b]",
				"Why: Static files like CSS and images are never served automatically. They must be explicitly loaded in templates."
			],
			"Type your code here...",
			[
			"{% load static %}",
			"{%load static%}",
			"{% load static  %}"
		],
			"✅ Static files loaded!\n  CSS and JS are now available in your template.",
			"TemplateSyntaxError: A template tag was used before its tag library was enabled.",
			[
				"Django requires you to explicitly bring in the static file system.",
				"Use Django's template tag for loading a built-in library, then make the static library available.",
				"This tag must be placed at the very top of the HTML file."
			]
		)
	ch_data["files"] = {
		"templates/base.html": "<!-- Load Django's static file system -->\n\n<html>\n<head>\n    <title>My Blog</title>\n    <link rel=\"stylesheet\" href=\"{% static 'css/style.css' %}\">\n</head>\n<body>\n    <h1>Blog</h1>\n</body>\n</html>",
		"settings.py": "STATIC_URL = '/static/'\nSTATICFILES_DIRS = [BASE_DIR / 'static']",
		"static/css/style.css": "body {\n    font-family: Arial, sans-serif;\n    background: #111827;\n    color: #f9fafb;\n}"
	}
	ch_data["active_file"] = "templates/base.html"
	ch_data["starter_code"] = ""
	ch_data["solution_files"] = {
		"templates/base.html": "<!-- Load Django's static file system -->\n{% load static %}\n<html>\n<head>\n    <title>My Blog</title>\n    <link rel=\"stylesheet\" href=\"{% static 'css/style.css' %}\">\n</head>\n<body>\n    <h1>Blog</h1>\n</body>\n</html>",
		"settings.py": "STATIC_URL = '/static/'\nSTATICFILES_DIRS = [BASE_DIR / 'static']",
		"static/css/style.css": "body {\n    font-family: Arial, sans-serif;\n    background: #111827;\n    color: #f9fafb;\n}"
	}
	
	ch_data["project_tree"] = {"venv": {}, "mysite": {"__init__.py": "file", "asgi.py": "file", "settings.py": "file", "urls.py": "file", "wsgi.py": "file"}, "blog": {"__init__.py": "file", "admin.py": "file", "apps.py": "file", "models.py": "file", "tests.py": "file", "views.py": "file", "templates": {"home.html": "file", "base.html": "file", "book_list.html": "file", "book_form.html": "file"}, "static": {"css": {"style.css": "file"}}}, "manage.py": "file"}
	ui.load_challenge(ch_data)
	_show_challenge_canvas()
	if ui.has_method("is_intro_active") and ui.is_intro_active():
		await ui.intro_dismissed
	ui.lock_typing(true)
	
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor View", "text": "Load Django's static file system into your template." },
			{ "name": "Professor View", "text": "Use the tag format [color=#f0c674]{% load module %}[/color]." },
			{ "name": "Professor View", "text": "This goes at the [color=#f0c674]very top[/color] of your HTML file." }
		])
		await dialogue_box.dialogue_finished
	
	ui.lock_typing(false)
	
	await _await_challenge_done(ui)
	
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
   # { "name": "Professor View", "text": "Done. You now know how to [color=#f0c674]structure[/color], [color=#f0c674]route[/color], [color=#f0c674]render[/color], and [color=#f0c674]style[/color] a Django app." },
			{ "name": "Professor View", "text": "Project setup. Views. Templates. Static files. That's the foundation." },
			{ "name": "Professor View", "text": "Next semester, you'll learn [color=#f0c674]databases[/color] and [color=#f0c674]models[/color]. The real power of Django." }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.3).timeout


# ══════════════════════════════════════════════════════════════════════
#  HELPERS
# ══════════════════════════════════════════════════════════════════════

const CHALLENGE_SOURCES := {
	"view_venv": "Django 6.1 Docs (Ch. 2.11.7, pp. 88-90) | https://docs.python.org/3/library/venv.html",
	"view_activate_venv": "Django 6.1 Docs (Ch. 2.11.7, pp. 88-90) | https://docs.python.org/3/library/venv.html",
	"view_pip_django": "Django 6.1 Docs (Ch. 2.2, pp. 14-16) | https://docs.djangoproject.com/en/6.1/intro/install/",
	"view_startproject": "Django 6.1 Docs (Ch. 2.3.1, pp. 16-17) | https://docs.djangoproject.com/en/6.1/intro/tutorial01/",
	"view_cd_mysite": "Django 6.1 Docs (Ch. 2.3.1, pp. 16-17) | https://docs.djangoproject.com/en/6.1/intro/tutorial01/",
	"view_migrate": "Django 6.1 Docs (Ch. 2.4.2, p. 22) | https://docs.djangoproject.com/en/6.1/topics/migrations/",
	"view_runserver": "Django 6.1 Docs (Ch. 2.3.2, pp. 17-18) | https://docs.djangoproject.com/en/6.1/intro/tutorial01/#the-development-server",
	"view_startapp": "Django 6.1 Docs (Ch. 2.3.3, pp. 18-19) | https://docs.djangoproject.com/en/6.1/ref/django-admin/#startapp",
	"view_register_app": "Django 6.1 Docs (Ch. 2.4.3, p. 23) | https://docs.djangoproject.com/en/6.1/ref/settings/#installed-apps",
	"view_urlpath": "Django 6.1 Docs (Ch. 2.3.4, pp. 19-20) | https://docs.djangoproject.com/en/6.1/topics/http/urls/",
	"view_template": "Django 6.1 Docs (Ch. 2.5.3, pp. 37-40) | https://docs.djangoproject.com/en/6.1/topics/http/shortcuts/#render",
	"view_static": "Django 6.1 Docs (Ch. 2.8.1, pp. 64-65) | https://docs.djangoproject.com/en/6.1/howto/static-files/",
	"view_generic_list": "Django 6.1 Docs (Ch. 2.6, pp. 48-52) | https://docs.djangoproject.com/en/6.1/ref/class-based-views/generic-display/#listview",
	"view_generic_detail": "Django 6.1 Docs (Ch. 3.6, pp. 415-425) | https://docs.djangoproject.com/en/6.1/ref/class-based-views/generic-display/#detailview",
	"view_generic_create": "Django 6.1 Docs (Ch. 3.6, pp. 425-440) | https://docs.djangoproject.com/en/6.1/ref/class-based-views/generic-editing/#createview"
}

const GUIDED_CHALLENGE_STEPS := {
	"view_venv": [{"id": "create", "title": "Create the isolated environment", "description": "Run the Python command that creates a virtual environment named [b]venv[/b].", "trigger": "run_executed", "validator_value": "success", "hints": ["Python includes a module for creating isolated environments.", "Use Python's module execution option with the environment module.", "Name the new environment venv."]}],
	"view_activate_venv": [{"id": "activate", "title": "Activate the environment", "description": "Run the Windows activation command for the environment you created.", "trigger": "run_executed", "validator_value": "success", "hints": ["The environment includes platform-specific activation scripts.", "For Windows, look inside the venv Scripts folder.", "Run the activate script from venv\\Scripts; the batch-file form is also valid."]}],
	"view_pip_django": [{"id": "install", "title": "Install the framework", "description": "Use [b]pip[/b] to [b]install[/b] Django into the active environment.", "trigger": "run_executed", "validator_value": "success", "hints": ["Python packages are installed with its package installer.", "Use pip's install subcommand.", "Install the package named django."]}],
	"view_startproject": [{"id": "project", "title": "Create the project", "description": "Use Django's project creation command to create a project named [b]mysite[/b].", "trigger": "run_executed", "validator_value": "success", "hints": ["Django provides an admin command-line tool.", "Choose the subcommand that creates a project scaffold.", "The project name requested in the starter is mysite."]}],
	"view_cd_mysite": [{"id": "directory", "title": "Enter the project directory", "description": "Change the terminal's current directory to the newly created project folder.", "trigger": "run_executed", "validator_value": "success", "hints": ["The terminal command for changing folders is short.", "Provide the project folder as its argument.", "The folder created in the previous step is mysite."]}],
	"view_migrate": [{"id": "migrate", "title": "Prepare the database", "description": "Run the project's management command that applies pending database migrations.", "trigger": "run_executed", "validator_value": "success", "hints": ["Django provides database changes through migrations.", "Use the project's manage.py command.", "Choose the subcommand that applies migrations."]}],
	"view_runserver": [{"id": "server", "title": "Start the development server", "description": "Launch Django's local server so the project can be opened in a browser.", "trigger": "run_executed", "validator_value": "success", "hints": ["Django includes a command for serving a project during development.", "Run it through manage.py.", "Use the runserver subcommand."]}],
	"view_startapp": [{"id": "app", "title": "Create the blog app", "description": "Use the project management command to scaffold an app named [b]blog[/b].", "trigger": "run_executed", "validator_value": "success", "hints": ["A Django project can contain multiple apps.", "Use manage.py and the subcommand for creating an app.", "Name the app blog."]}],
	"view_register_app": [{"id": "config", "title": "Register the app configuration", "description": "Add [b]blog.apps.BlogConfig[/b] to [b]INSTALLED_APPS[/b] in [b]settings.py[/b].", "trigger": "code_contains", "validator_file": "settings.py", "validator_value": "blog\\.apps\\.BlogConfig", "hints": ["Django loads installed apps from a setting in the project configuration.", "The app package contains an apps module with its AppConfig class.", "Add the blog app configuration class from its apps module to the installed-apps setting."]}],
	"view_urlpath": [{"id": "route", "title": "Connect the URL route", "description": "In [b]urls.py[/b], connect the [b]home/[/b] route to the provided [b]home[/b] view.", "trigger": "code_contains", "validator_file": "urls.py", "validator_value": "path\\s*\\(\\s*['\"]home/['\"]\\s*,\\s*views\\.home\\s*\\)", "hints": ["The URL configuration maps a route to a view callable.", "Use Django's path helper with the route string and imported views module.", "The route is home/ and the callable is views.home."]}, {"id": "response", "title": "Return the page response", "description": "In [b]views.py[/b], make the [b]home[/b] view return an HTTP response containing [b]Welcome![/b].", "trigger": "code_contains", "validator_file": "views.py", "validator_value": "HttpResponse\\s*\\(\\s*['\"]Welcome!['\"]\\s*\\)", "hints": ["A view must return an HTTP response object.", "Use the response class imported from django.http.", "The response body should contain the requested welcome text."]}, {"id": "heading", "title": "Add the page heading", "description": "In [b]templates/home.html[/b], display [b]Welcome![/b] as the page's level-one heading.", "trigger": "code_contains", "validator_file": "templates/home.html", "validator_value": "<h1>\\s*Welcome!\\s*</h1>", "hints": ["Templates contain the HTML that visitors see.", "Use the highest-level heading element for the page title.", "Place Welcome! inside that heading element."]}],
	"view_template": [{"id": "context", "title": "Pass data from the view", "description": "In [b]views.py[/b], render the template with the provided context dictionary.", "trigger": "code_contains", "validator_file": "views.py", "validator_value": "render\\s*\\(\\s*request\\s*,\\s*['\"]home\\.html['\"]\\s*,\\s*context\\s*\\)", "hints": ["The shortcut that combines a request, template, and context is in django.shortcuts.", "The view should return the rendered page rather than a plain response.", "Pass request, the home template name, and the existing context to the rendering shortcut."]}, {"id": "template_value", "title": "Display the supplied name", "description": "In [b]home.html[/b], display the [b]user.name[/b] value from the supplied context after [b]Hello, [/b], preserving the greeting punctuation.", "trigger": "code_contains", "validator_file": "templates/home.html", "validator_value": "Hello\\s*,\\s*\\{\\{\\s*user\\.name\\s*\\}\\}", "hints": ["Django templates print context values with a variable expression.", "The context provides a user object with a name field.", "Read the name field from the supplied user context and place it after the greeting prefix."]}, {"id": "route", "title": "Connect the home URL", "description": "In [b]urls.py[/b], route [b]home/[/b] to the home view.", "trigger": "code_contains", "validator_file": "urls.py", "validator_value": "path\\s*\\(\\s*['\"]home/['\"]\\s*,\\s*views\\.home\\s*\\)", "hints": ["The URL configuration connects a path to a view callable.", "Use Django's path helper and the imported views module.", "Route home/ to views.home."]}],
	"view_static": [{"id": "load_library", "title": "Enable the static template library", "description": "At the top of [b]base.html[/b], load the Django template library needed for static asset references.", "trigger": "code_contains", "validator_file": "templates/base.html", "validator_value": "\\{%\\s*load\\s+static\\s*%\\}", "hints": ["Django templates load built-in tag libraries with a template tag.", "The library for static assets has a short name.", "Load the static library before using its template tag."]}],
	"view_generic_list": [{"id": "view_class", "title": "Configure the list view", "description": "Configure [b]BookListView[/b] in [b]views.py[/b] to retrieve [b]Book[/b] records for [b]book_list.html[/b].", "trigger": "code_contains", "validator_file": "views.py", "validator_value": "class\\s+BookListView\\s*\\(\\s*ListView\\s*\\)[\\s\\S]*model\\s*=\\s*Book", "hints": ["Django has a generic view for displaying a collection.", "The view class should inherit from the collection view and point to the model.", "Use BookListView with ListView as its parent and Book as its model."]}, {"id": "url", "title": "Route to the list view", "description": "In [b]urls.py[/b], connect the [b]books/[/b] route to [b]BookListView[/b].", "trigger": "code_contains", "validator_file": "urls.py", "validator_value": "path\\s*\\(\\s*['\"]books/['\"]\\s*,\\s*BookListView\\.as_view\\s*\\(\\s*\\)\\s*\\)", "hints": ["A class-based view must be adapted before Django can use it as a route callback.", "Django provides a class-view adapter for this purpose.", "Connect the books route to the class-based view using Django's class-view adapter."]}, {"id": "template", "title": "Render every book", "description": "In [b]book_list.html[/b], iterate over the collection supplied by the generic view and display each book's [b]title[/b].", "trigger": "code_contains", "validator_file": "templates/book_list.html", "validator_value": "\\{%\\s*for\\s+book\\s+in\\s+object_list\\s*%\\}[\\s\\S]*\\{\\{\\s*book\\.title\\s*\\}\\}[\\s\\S]*\\{%\\s*endfor\\s*%\\}", "hints": ["Generic list views provide the results to the template automatically.", "Use a template loop to visit each record and display its title.", "Iterate through the collection provided by the generic view and display each item's title."]}],
	"view_generic_detail": [{"id": "route", "title": "Route using the record key", "description": "In [b]urls.py[/b], connect [b]BookDetailView[/b] to [b]book/<int:pk>/[/b] so the route supplies the book's integer primary key.", "trigger": "code_contains", "validator_file": "urls.py", "validator_value": "path\\s*\\(\\s*['\"]book/<int:pk>/['\"]\\s*,\\s*BookDetailView\\.as_view\\s*\\(\\s*\\)\\s*(,\\s*name\\s*=\\s*['\"]book-detail['\"])?\\s*\\)", "hints": ["The detail page needs an identifier from the URL.", "Django's path converter can capture an integer parameter.", "Give the captured integer the key name expected by the detail view, then connect that view to the route."]}],
	"view_generic_create": [{"id": "fields", "title": "Limit the editable fields", "description": "Configure the create form to expose only the [b]Book[/b] model's [b]name[/b] field.", "trigger": "code_contains", "validator_file": "views.py", "validator_value": "fields\\s*=\\s*\\[\\s*['\"]name['\"]\\s*\\]", "hints": ["CreateView needs an allowlist of fields for the form.", "The allowlist is represented as a Python list.", "Keep the form limited to the single model field requested in the Step."]}, {"id": "redirect", "title": "Choose the success destination", "description": "After a book is created, send the user back to the books page.", "trigger": "code_contains", "validator_file": "views.py", "validator_value": "success_url\\s*=\\s*reverse_lazy\\s*\\(\\s*['\"]books['\"]\\s*\\)", "hints": ["The view needs a destination after saving the new record.", "Use the lazy URL reversing helper imported in this file.", "Reverse the route named books for success_url."]}]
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
		"interactive_steps": GUIDED_CHALLENGE_STEPS.get(id, []),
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


# ── Fullscreen teaching (Ch1 pattern: layer 5, under dialogue layer 10) ───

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
	_teaching_canvas.name = "ProfViewTeachingCanvas"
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
			{ "name": "Professor View", "text": "Quick check on this snippet — pick the missing keyword chip to complete it!" }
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
			{ "name": "Professor View", "text": "Before we jump into coding, let's do a quick check on what we just covered!" }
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

	# Populate structured fields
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
		header_icon.text = slide_data.get("header_icon", "🐍")

	var ref_lbl = placeholder.find_child("ReferenceLabel", true, false)
	if ref_lbl is Label:
		var ref_text = slide_data.get("reference", "")
		ref_lbl.text = ref_text
		ref_lbl.visible = ref_text != ""

	# Hide the legacy Text label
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
		var name_color = "#a3c4f3" if speaker == "Professor View" else "#c8e6c9"
		if challenge_active and (
			text.find("\n") != -1
			or text.find("def ") != -1
			or text.find("render(") != -1
			or text.find("HttpResponse") != -1
			or text.find("=") != -1
			or text.find("request") != -1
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


# ══════════════════════════════════════════════════════════════════════
#  MODULE 5 — Generic Views (Class-Based Architecture)
# ══════════════════════════════════════════════════════════════════════

func _play_module_5_generic_views(skip_ide: bool):
	dialogue_box = _get_dialogue_box()
	_before_teaching_slides()

	# ─── Slide: ListView ───
	_show_teaching_slide({
		"icon": "🏭",
		"title": "Class-Based Generic Views",
		"subtitle": "The CRUD Factories",
		"bullets": [
			"[b]C.R.U.D.[/b] stands for Create, Read, Update, Delete. It is the blood of the web.",
			"Function-Based Views require you to write repetitive CRUD SQL logic manually.",
			"Django provides [b]Class-Based Generic Views[/b] to automate this.",
			"A [b]ListView[/b] automatically queries all objects and passes them to a template."
		],
		"code": "from django.views.generic import ListView\n\nclass BookListView(ListView):\n    model = Book\n    template_name = 'book_list.html'",
		"snippet_preview": {
			"lang": "views.py",
			"preview_title": "CBV Output",
			"theme": "dark",
			"bbcode": "[color=#7ee787]Queries Post.objects.all()\nPasses object_list -> blog/post_list.html[/color]"
		},
		"faq": [
			{"q": "How do you wire a CBV in urls.py?", "a": "Call .as_view() on the class: path('', PostListView.as_view())."},
			{"q": "Why use ListView instead of a function view?", "a": "ListView handles querying all objects and rendering the template in 3 lines."}
		],
		"header": "MODULE 5 — CRUD & GENERIC VIEWS",
		"header_icon": "🗃️",
		"slide_num": "15 / 17"
	})
	
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor View", "text": "Listen closely. The web is built entirely on C.R.U.D." },
			{ "name": "Professor View", "text": "Instead of writing function after function to pull data, Django provides [color=#f0c674]Class-Based Views (CBV)[/color]." }
		])
		await dialogue_box.dialogue_finished
	
	await get_tree().create_timer(0.3).timeout
	await _run_slide_quick_check(
		"Which generic class-based view displays a [b]list of model records[/b]?",
		["DetailView", "ListView", "CreateView"],
		1,
		"ListView automatically queries all records and passes them to the template."
	)

	await _transition_from_teaching_to_ide(skip_ide)

	# ─── Challenge 1: ListView ───
	if not skip_ide:
		var ui = await _ensure_challenge_ui()
		var ch_data = _make_challenge(
			"view_generic_list",
			"Generic ListView (Read All)",
			"django",
			"views.py",
			[],
			[
				"In [b]views.py[/b], create a list view for [b]Book[/b] records. In [b]urls.py[/b], connect it to [b]books/[/b]. In [b]book_list.html[/b], display every book from the provided collection.",
				"Why: Django's ORM and generic views handle common database-backed pages with less repeated code."
			],
			"Type the class-based components...",
			[],
			"✅ Success! ListView successfully routed and rendered.",
			"Error: Ensure you hit all 3 files. Use BookListView in urls, and object_list in the template.",
			[
				"In views.py, make sure the generic view is connected to the Book model.",
				"In urls.py, adapt the class-based view so it can handle the route.",
				"In book_list.html, use a template loop over the collection supplied by the generic view."
			]
		)
		ch_data["files"] = {
			"views.py": "from django.views.generic import ListView\nfrom .models import Book\n\n# TODO: Create a BookListView that inherits from ListView\nclass BookListView(\n    model = \n    template_name = 'book_list.html'\n",
			"urls.py": "from django.urls import path\nfrom .views import BookListView\n\nurlpatterns = [\n    # TODO: Add the path for BookListView using .as_view()\n    path('books/', \n]\n",
			"templates/book_list.html": "<h1>All Books</h1>\n<ul>\n    <!-- TODO: Generic Views automatically inject a variable called 'object_list' -->\n    <!-- Loop through object_list and print book.title! -->\n    {% for book in    %}\n        <li>{{ book.title }}</li>\n    {% endfor %}\n</ul>"
		}
		ch_data["project_tree"] = {"venv": {}, "mysite": {"__init__.py": "file", "settings.py": "file", "urls.py": "file"}, "app": {"__init__.py": "file", "models.py": "file", "urls.py": "file", "views.py": "file"}, "templates": {"book_list.html": "file"}, "manage.py": "file"}
		ch_data["active_file"] = "views.py"
		ch_data["expected_answers"] = {
			"views.py": [
				"class BookListView(ListView):\n    model = Book"
			],
			"urls.py": [
				"path('books/', BookListView.as_view()"
			],
			"templates/book_list.html": [
				"{% for book in object_list %}"
			]
		}
		ch_data["solution_files"] = {
			"views.py": "from django.views.generic import ListView\nfrom .models import Book\n\n# TODO: Create a BookListView that inherits from ListView\nclass BookListView(ListView):\n    model = Book\n    template_name = 'book_list.html'",
			"urls.py": "from django.urls import path\nfrom .views import BookListView\n\nurlpatterns = [\n    # TODO: Add the path for BookListView using .as_view()\n    path('books/', BookListView.as_view())\n]",
			"templates/book_list.html": "<h1>All Books</h1>\n<ul>\n    <!-- TODO: Generic Views automatically inject a variable called 'object_list' -->\n    <!-- Loop through object_list and print book.title! -->\n    {% for book in object_list %}\n        <li>{{ book.title }}</li>\n    {% endfor %}\n</ul>"
		}
		ui.load_challenge(ch_data)
		_show_challenge_canvas()
		if ui.has_method("is_intro_active") and ui.is_intro_active():
			await ui.intro_dismissed
		ui.lock_typing(true)
		
		if dialogue_box:
			_show_dialogue_with_log(dialogue_box, [
				{ "name": "Professor View", "text": "Let's build the R in CRUD. Read All." },
				{ "name": "Professor View", "text": "In views: define [color=#f0c674]class Name(ListView):[/color] and [color=#f0c674]model = Book[/color]." },
				{ "name": "Professor View", "text": "In urls: use [color=#f0c674]path('route', View.as_view())[/color]. In html: use [color=#f0c674]{% for item in list %}[/color]." }
			])
			await dialogue_box.dialogue_finished
		
		ui.lock_typing(false)
		await _await_challenge_done(ui)

	# ─── Slide: DetailView ───
	_before_teaching_slides()
	_show_teaching_slide({
		"icon": "🔍",
		"title": "DetailView",
		"subtitle": "Read a single object",
		"bullets": [
			"[b]DetailView[/b] is used to view a specific item (like a single user profile or specific book).",
			"To do this, the URL must pass a Primary Key ([b]pk[/b]) or Slug to the view.",
			"The view intercepts the [b]<int:pk>[/b] from the URL, automatically fetches the database item, and injects it into the template as [color=#f0c674]object[/color]."
		],
		"code": "from django.views.generic import DetailView\n\nclass BookDetailView(DetailView):\n    model = Book\n    # Automatically looks for book_detail.html and passes 'object'",
		"snippet_preview": {
			"lang": "views.py",
			"preview_title": "DetailView Lookup",
			"theme": "dark",
			"bbcode": "[color=#7ee787]Matches /post/<int:pk>/\nFetches Post.objects.get(pk=pk)[/color]"
		},
		"header": "MODULE 5 — CRUD & GENERIC VIEWS",
		"header_icon": "🗃️",
		"slide_num": "16 / 17"
	})
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor View", "text": "A list is useless if we cannot drill down into specific items." },
			{ "name": "Professor View", "text": "This is where [color=#f0c674]DetailView[/color] comes in." }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.3).timeout
	await _run_slide_fill_blank(
		"class PostDetailView(DetailView):\n    [ ____ ] = Post",
		"class PostDetailView(DetailView):\n    model = Post",
		["model", "url", "app"],
		0,
		"Goal: Choose the [b]model reference[/b] that tells DetailView which database records to fetch"
	)

	await _transition_from_teaching_to_ide(skip_ide)

	# ─── Challenge 2: DetailView ───
	if not skip_ide:
		var ui = await _ensure_challenge_ui()
		var ch_data = _make_challenge(
			"view_generic_detail",
			"Generic DetailView (Read Single)",
			"django",
			"urls.py",
			[],
			[
				"In [b]urls.py[/b], capture the book's integer primary key as [b]pk[/b] and route it to the detail view.",
				"Why: DetailView inherently relies on URL parameters to safely query the exact database record requested."
			],
			"Type the URL routing...",
			[],
			"✅ Success! DetailView successfully routed via Primary Key.",
			"Error: Use <int:pk> in the URL path, and BookDetailView.as_view().",
			[
				"The detail URL needs a numeric record identifier after the book path.",
				"Connect the route to the provided class-based detail view.",
				"A route name is optional; keep it descriptive if you include one."
			]
		)
		ch_data["files"] = {
			"urls.py": "from django.urls import path\nfrom .views import BookDetailView\n\nurlpatterns = [\n    # TODO: Route to BookDetailView.as_view(). Pass an integer 'pk' in the URL!\n    path('book/',\n]\n",
			"views.py": "from django.views.generic import DetailView\nfrom .models import Book\n\nclass BookDetailView(DetailView):\n    model = Book\n    template_name = 'book_detail.html'\n"
		}
		ch_data["project_tree"] = {"venv": {}, "mysite": {"__init__.py": "file", "settings.py": "file", "urls.py": "file"}, "app": {"__init__.py": "file", "models.py": "file", "urls.py": "file", "views.py": "file"}, "manage.py": "file"}
		ch_data["active_file"] = "urls.py"
		ch_data["expected_answers"] = {
			"urls.py": [
				"path('book/<int:pk>/', BookDetailView.as_view(), name='book-detail')"
			]
		}
		ch_data["solution_files"] = {
			"urls.py": "from django.urls import path\nfrom .views import BookDetailView\n\nurlpatterns = [\n    # TODO: Route to BookDetailView.as_view(). Pass an integer 'pk' in the URL!\n    path('book/<int:pk>/', BookDetailView.as_view(), name='book-detail')\n]",
			"views.py": "from django.views.generic import DetailView\nfrom .models import Book\n\nclass BookDetailView(DetailView):\n    model = Book\n    template_name = 'book_detail.html'"
		}
		ui.load_challenge(ch_data)
		_show_challenge_canvas()
		if ui.has_method("is_intro_active") and ui.is_intro_active():
			await ui.intro_dismissed
		ui.lock_typing(true)
		
		if dialogue_box:
			_show_dialogue_with_log(dialogue_box, [
				{ "name": "Professor View", "text": "I have written the DetailView class for you." },
				{ "name": "Professor View", "text": "In urls.py: the path format requires the parameter [color=#f0c674]<int:pk>[/color]." }
			])
			await dialogue_box.dialogue_finished
		
		ui.lock_typing(false)
		await _await_challenge_done(ui)

	# ─── Slide: Create/Update/Delete ───
	_before_teaching_slides()
	_show_teaching_slide({
		"icon": "🏗️",
		"title": "Create, Update, Delete",
		"subtitle": "Writing data directly to the Database.",
		"bullets": [
			"[b]CreateView / UpdateView[/b]: These automatically generate an HTML Form based on the model's fields, save data on POST, and redirect.",
			"You must specify [color=#f0c674]fields = ['title', 'author'][/color] and a [color=#f0c674]success_url[/color].",
			"[b]DeleteView[/b]: Automatically asks for confirmation and deletes the database record."
		],
		"code": "from django.views.generic import CreateView\n\nclass BookCreateView(CreateView):\n    model = Book\n    fields = ['title', 'author']\n    success_url = '/books/'",
		"header": "MODULE 5 — CRUD & GENERIC VIEWS",
		"header_icon": "🗃️",
		"slide_num": "17 / 17"
	})
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor View", "text": "We can read. Now we must alter." },
			{ "name": "Professor View", "text": "CreateView and UpdateView are incredibly aggressive shortcuts. They literally generate HTML forms for you." }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.3).timeout
	await _transition_from_teaching_to_ide(skip_ide)

	# ─── Challenge 3: CreateView ───
	if not skip_ide:
		var ui = await _ensure_challenge_ui()
		var ch_data = _make_challenge(
			"view_generic_create",
			"Generic CreateView (Create Data)",
			"django",
			"views.py",
			[],
			[
				"In [b]views.py[/b], use CreateView to allow only the requested [b]name[/b] field and return to the [b]books[/b] page after saving.",
				"Why: Without specifying fields and success_url, CreateView does not know what data to permit or where to send the user after saving."
			],
			"Type the missing variables...",
			[],
			"✅ Success! C.R.U.D is fully complete.",
			"Error: Specify 'fields' as a list containing 'name', and reverse_lazy for the success_url.",
			[
				"Configure an allowlist so the creation form exposes only the requested model field.",
				"Send the user to the existing books route after a successful creation."
			]
		)
		ch_data["files"] = {
			"views.py": "from django.views.generic import CreateView, DeleteView\nfrom django.urls import reverse_lazy\nfrom .models import Book\n\nclass BookCreateView(CreateView):\n    model = Book\n    # TODO: We only want users to input the 'name' field\n    fields = \n    # TODO: Redirect them back to the /books/ URL upon creation\n    success_url = \n\nclass BookDeleteView(DeleteView):\n    model = Book\n    success_url = reverse_lazy('books')\n"
		}
		ch_data["solution_files"] = {
			"views.py": "from django.views.generic import CreateView, DeleteView\nfrom django.urls import reverse_lazy\nfrom .models import Book\n\nclass BookCreateView(CreateView):\n    model = Book\n    # TODO: We only want users to input the 'name' field\n    fields = ['name']\n    # TODO: Redirect them back to the /books/ URL upon creation\n    success_url = reverse_lazy('books')\n\nclass BookDeleteView(DeleteView):\n    model = Book\n    success_url = reverse_lazy('books')\n"
		}
		ch_data["project_tree"] = {"venv": {}, "mysite": {"__init__.py": "file", "settings.py": "file", "urls.py": "file"}, "app": {"__init__.py": "file", "models.py": "file", "urls.py": "file", "views.py": "file"}, "manage.py": "file"}
		ch_data["active_file"] = "views.py"
		ch_data["expected_answers"] = {
			"views.py": [
				"fields = ['name']\nsuccess_url = reverse_lazy('books')",
				"fields = [\"name\"]\nsuccess_url = reverse_lazy(\"books\")"
			]
		}
		ui.load_challenge(ch_data)
		_show_challenge_canvas()
		if ui.has_method("is_intro_active") and ui.is_intro_active():
			await ui.intro_dismissed
		ui.lock_typing(true)
		
		if dialogue_box:
			_show_dialogue_with_log(dialogue_box, [
				{ "name": "Professor View", "text": "Declare the required components to validate and lock our [color=#f0c674]CreateView[/color]." },
				{ "name": "Professor View", "text": "Set [color=#f0c674]fields = ['name'][/color] and [color=#f0c674]success_url = reverse_lazy('route')[/color]." }
			])
			await dialogue_box.dialogue_finished
		
		ui.lock_typing(false)
		await _await_challenge_done(ui)

# ── Grade Evaluation & Backend ───────────────────────────────────────

func _evaluate_and_finalize_grade() -> String:
		
	var grade_calc = get_node_or_null("/root/GradeCalculator")
	if not grade_calc:
		push_error("Professor View: GradeCalculator autoload not found!")
		return "passed"
		
	var final_grade = grade_calc.compute_grade(_session_wrong_attempts, _session_hints_used, deduction_wrong_attempt, deduction_hint_used)
	
	if is_learning_mode:
		character_data.update_learning_mode_grade("view", final_grade)
		await _autosave_progress()
		if dialogue_box:
			dialogue_box.start([
				{ "name": "Professor View", "text": "Learning mode session complete. Grade is %s." % GradeCalculator.grade_to_label(final_grade) }
			])
			await dialogue_box.dialogue_finished
		return "learning"
	character_data.ch2_y2s1_final_grade = final_grade
	print("Professor View - Final Grade: ", final_grade)
	
	if final_grade == 4.0:
		character_data.ch2_y2s1_inc_triggered = true
		
		# Auto-trigger INC prompt
		dialogue_box = _get_dialogue_box()
		if player:
			player.can_move = false
			player.can_interact = false
		if dialogue_box:
			dialogue_box.start([
				{ "name": "Professor View", "text": "Your code is failing fundamentally, but not completely." },
				{ "name": "Professor View", "text": "You accumulated too many mistakes. You are receiving an INC (4.0)." },
				{ "name": "Professor View", "text": "Take the removal exam now. Pass it, or fail completely." }
			])
			await dialogue_box.dialogue_finished
		
		var passed = await _launch_removal_exam()
		if passed:
			character_data.ch2_y2s1_removal_passed = true
			character_data.ch2_y2s1_final_grade = 3.0
			character_data.ch2_y2s1_teaching_done = true
			character_data.ch2_y2s1_teaching_done_at = Time.get_datetime_string_from_system()
			_dispatch_rewards(3.0)
			
			if dialogue_box:
				dialogue_box.start([
					{ "name": "Professor View", "text": "You passed the removal exam. Your grade is [color=#f0c674]3.0[/color]." },
					{ "name": "Professor View", "text": "Do better next semester." }
				])
				await dialogue_box.dialogue_finished
			await _autosave_progress()
			return "inc_pass"
		else:
			character_data.ch2_y2s1_removal_passed = false
			character_data.ch2_y2s1_teaching_done = false
			character_data.ch2_y2s1_retake_count += 1
			character_data.ch2_y2s1_current_module = 0
			character_data.ch2_y2s1_final_grade = 5.0
			
			if dialogue_box:
				dialogue_box.start([
					{ "name": "Professor View", "text": "You failed the removal exam. Your grade is officially a [color=#f0c674]5.0[/color]." },
					{ "name": "Professor View", "text": "You must retake the entire chapter." }
				])
				await dialogue_box.dialogue_finished
			await _autosave_progress()
			return "inc_fail"
	elif final_grade == 5.0:
		character_data.ch2_y2s1_teaching_done = false
		character_data.ch2_y2s1_retake_count += 1
		character_data.ch2_y2s1_current_module = 0
		_dispatch_rewards(final_grade)
		
		# Show fail dialogue
		if player:
			player.can_move = false
			player.can_interact = false
		dialogue_box = _get_dialogue_box()
		if dialogue_box:
			dialogue_box.start([
				{ "name": "Professor View", "text": "Your code is failing fundamentally. Your grade is [color=#f0c674]5.0[/color]." },
				{ "name": "Professor View", "text": "You must retake the entire chapter from the beginning." }
			])
			await dialogue_box.dialogue_finished
		await _autosave_progress()
		return "fail"
	else:
		# Passing condition
		character_data.ch2_y2s1_teaching_done = true
		character_data.ch2_y2s1_teaching_done_at = Time.get_datetime_string_from_system()
		_dispatch_rewards(final_grade)
		
		if player:
			player.can_move = false
			player.can_interact = false
		
		dialogue_box = _get_dialogue_box()
		if dialogue_box:
			var grade_str = "%.1f" % final_grade
			dialogue_box.start([
				{ "name": "Professor View", "text": "We are done here. Your final grade for this module is [color=#f0c674]" + grade_str + "[/color]." },
				{ "name": "Professor View", "text": "Keep your project structured." }
			])
			await dialogue_box.dialogue_finished
		await _autosave_progress()
		return "passed"

func _dispatch_rewards(grade: float) -> void:
	if not character_data: return
	
	var r_count = character_data.ch2_y2s1_retake_count
	
	# Only give credits if they pass (grade <= 3.0)
	if grade <= 3.0:
		var reward_amount = reward_credits_retake_0
		if r_count == 2:
			reward_amount = reward_credits_retake_1
		elif r_count == 3:
			reward_amount = reward_credits_retake_2
		elif r_count == 4:
			reward_amount = reward_credits_retake_3
		elif r_count > 4:
			reward_amount = reward_credits_retake_4_plus
			
		character_data.add_credits(reward_amount)
		print("Professor View: Awarded " + str(reward_amount) + " credits.")

# ── Removal Exam System ──────────────────────────────────────────────

const REMOVAL_QUIZ_SCENE = preload("res://Scenes/Games/removal_quiz_game.tscn")
var removal_quiz_instance: Node = null

func _launch_removal_exam() -> bool:
	var canvas = CanvasLayer.new()
	canvas.layer = 75
	get_tree().current_scene.add_child(canvas)
	
	var q_scene = REMOVAL_QUIZ_SCENE
	removal_quiz_instance = q_scene.instantiate()
	
	# The quiz sets the 'correct' key to specify the index
	var all_questions = [
		{
			"question": "Which file serves as your Django project's command center?",
			"options": ["A) admin.py", "B) manage.py", "C) views.py", "D) settings.py"],
			"correct": 1
		},
		{
			"question": "In Django routing (urls.py), what maps a browser path to a specific view?",
			"options": ["A) render()", "B) path()", "C) HttpResponse()", "D) include()"],
			"correct": 1
		},
		{
			"question": "When defining an HTML template context, how is it typically structured?",
			"options": ["A) As a Python list", "B) As a Python Dictionary", "C) As a JSON string", "D) As an array tuple"],
			"correct": 1
		},
		{
			"question": "Which generic view is designed to handle form submissions and save a new object?",
			"options": ["A) CreateView", "B) DetailView", "C) ListView", "D) TemplateView"],
			"correct": 0
		},
		{
			"question": "Where do you register a new app so Django knows it exists?",
			"options": ["A) views.py imports", "B) urls.py pathways", "C) settings.py INSTALLED_APPS", "D) manage.py setup"],
			"correct": 2
		}
	]
	
	removal_quiz_instance.all_questions = all_questions
	removal_quiz_instance.quiz_count = 5
	removal_quiz_instance.pass_score = removal_pass_score
	
	canvas.add_child(removal_quiz_instance)
	
	var score = await removal_quiz_instance.quiz_completed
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
