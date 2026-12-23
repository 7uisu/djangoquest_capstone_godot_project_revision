# ch2_professor_syntax_controller.gd — Year 1 Semester 2 Professor Controller
# Manages the teach-code-teach-code flow for Professor Syntax (Python Core & OOP)
# Wired to NPCFemaleCollegeProf01 via college_map_manager.gd
#
# Flow:
#   Player interacts with NPCFemaleCollegeProf01 → gate check (Sem 1 required) →
#   lecture prompt → 3 modules of (Teaching slides + dialogue) then IDE coding
#   challenges → Mark ch2_y1s2_teaching_done = true
#
# Semester 2 Modules:
#   Module 1 — Python Syntax Mastery (Loops, conditionals)
#   Module 2 — Object-Oriented Programming (Classes, objects, methods)
#   Module 3 — HTTP & Requests (requests library, GET/POST)
extends Node

const CODING_UI_SCENE = preload("res://Scenes/Games/coding_challenge_ui.tscn")
const DIALOGUE_BOX_SCENE = preload("res://Scenes/UI/dialogue_box.tscn")
const GLOSSARY_POPUP_SCENE = preload("res://Scripts/UI/glossary_popup.gd")
const REMOVAL_QUIZ_SCENE = preload("res://Scenes/Games/removal_quiz_game.tscn")

var _session_wrong_attempts: int = 0
var _session_hints_used: int = 0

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
	print("ProfSyntaxController: _on_professor_interacted() called!")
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
	
		# ── Retake Interception ───────────────────────────────────────
	if character_data and not character_data.ch2_y1s2_teaching_done and character_data.ch2_y1s2_retake_count > 0:
		if dialogue_box:
			var retakes = character_data.ch2_y1s2_retake_count
			var lines = []
			if retakes == 1:
				lines.append({ "name": "Professor Syntax", "text": "A 5.0. You failed." })
				lines.append({ "name": "Professor Syntax", "text": "Do not pretend you understand. We go back to the beginning." })
			else:
				lines.append({ "name": "Professor Syntax", "text": "Failed again. A 5.0." })
				lines.append({ "name": "Professor Syntax", "text": "Programming requires precision. Try again from Module 1." })
				
			lines.append({
				"name": "Professor Syntax",
				"text": "Ready to restart the lecture sequence for Year 1 Semester 2?",
				"choices": ["Yes", "Not yet"]
			})
			dialogue_box.choice_selected.connect(_on_lecture_choice, CONNECT_ONE_SHOT)
			dialogue_box.start(lines)
		return

	# ── Gate: Must complete Semester 1 first ──────────────────────
	if character_data and not character_data.ch2_y1s1_teaching_done:
		if dialogue_box:
			dialogue_box.start([
				{ "name": "Professor Syntax", "text": "Hmm. You look eager. But you're not ready." },
				{ "name": "Professor Syntax", "text": "Finish [color=#f0c674]Professor Markup's[/color] course first. Then come back." },
				{ "name": "Professor Syntax", "text": "I don't teach students who skip prerequisites." }
			])
		return
	
	# ── Post-completion dialogue ──────────────────────────────────
	if character_data and character_data.ch2_y1s2_teaching_done:
		if dialogue_box:
			dialogue_box.start([
				{ "name": "Professor Syntax", "text": "You've completed all my lessons for this semester." },
				{ "name": "Professor Syntax", "text": "[color=#f0c674]Loops[/color], [color=#f0c674]OOP[/color], [color=#f0c674]HTTP requests[/color]. You know the foundations now." },
				{ "name": "Professor Syntax", "text": "Don't forget them. Everything ahead builds on this." }
			])
		return
	
	# ── Lecture prompt ────────────────────────────────────────────
	if dialogue_box:
		var current_mod = 0
		if character_data:
			current_mod = character_data.ch2_y1s2_current_module
		
		var mod_names = ["Python Syntax Mastery", "Object-Oriented Programming", "HTTP & Requests"]
		var mod_label = mod_names[current_mod] if current_mod < mod_names.size() else "the lesson"
		
		var lines = [{
			"name": "Professor Syntax",
			"text": "Ready for the lecture on " + mod_label + "?",
			"choices": ["Yes", "Not yet"]
		}]
		
		dialogue_box.choice_selected.connect(_on_lecture_choice, CONNECT_ONE_SHOT)
		dialogue_box.start(lines)

func _on_lecture_choice(choice_index: int):
	print("ProfSyntaxController: choice_index = ", choice_index)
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
		current_module = character_data.ch2_y1s2_current_module
	
	if is_learning_mode:
		current_module = 0
	
	# ─── DEBUG SKIP IDE ────────────────────────────────────────────
	# @TODO: CHANGE THIS TO false WHEN DONE TESTING
	var DEBUG_SKIP_IDE: bool = character_data.is_dev_skip("prof_syntax", false) if character_data else false
	# ─── END OF DEBUG SKIP IDE ────────────────────────────────────
	
	_challenge_canvas = null
	_challenge_ui = null
	_session_wrong_attempts = 0
	_session_hints_used = 0
	
	# ─── Run modules from current progress ────────────────────────
	
	if current_module <= 0:
		await _play_module_1_python_basics(DEBUG_SKIP_IDE)
		if character_data:
			character_data.ch2_y1s2_current_module = 1
	
	if current_module <= 1:
		await _play_module_2_oop(DEBUG_SKIP_IDE)
		if character_data:
			character_data.ch2_y1s2_current_module = 2
	
	if current_module <= 2:
		await _play_module_3_http_requests(DEBUG_SKIP_IDE)
		if character_data:
			character_data.ch2_y1s2_current_module = 3
	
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
	
		# ─── Grade Evaluation (normal mode, IDE was used) ────────────
	if not DEBUG_SKIP_IDE:
		character_data.ch2_y1s2_wrong_attempts = _session_wrong_attempts
		character_data.ch2_y1s2_hints_used = _session_hints_used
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
		# Dummy completion for learning mode
		dialogue_box = _get_dialogue_box()
		if dialogue_box:
			dialogue_box.start([
				{ "name": "Professor Syntax", "text": "You made it through." },
				{ "name": "Professor Syntax", "text": "Semester complete." }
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
	if _challenge_canvas and is_instance_valid(_challenge_canvas):
		_challenge_canvas.visible = true
	await get_tree().process_frame
	await get_tree().process_frame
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
#  MODULE 1 — Python Syntax Mastery (Loops & Conditionals)
# ══════════════════════════════════════════════════════════════════════

func _play_module_1_python_basics(skip_ide: bool):
	dialogue_box = _get_dialogue_box()
	_before_teaching_slides()
	
	# ─── Teaching Slide 1: For Loops ─────────────────────────────
	_show_teaching_slide({
		"icon": "🔁",
		"title": "For Loops",
		"subtitle": "Repeat actions over collections",
		"bullets": [
			"A [b]for loop[/b] iterates over a collection",
			"[b]range(n)[/b] generates numbers from 0 to n-1",
			"Each pass through the loop is called an [b]iteration[/b]",
			"Loops eliminate repetitive code"
		],
		"code": "for i in range(5):\n    print(i)\n# Output: 0, 1, 2, 3, 4",
		"snippet_preview": {
			"lang": "loops.py",
			"preview_title": "Console Output",
			"theme": "dark",
			"bbcode": "[color=#7ee787]0\n1\n2\n3\n4[/color]"
		},
		"faq": [
			{"q": "Why does range(5) stop at 4?", "a": "Python range(n) starts at 0 and stops before n, giving 5 numbers: 0, 1, 2, 3, 4."},
			{"q": "Can I loop over a list directly?", "a": "Yes! Use for item in my_list: to visit every element without needing an index."}
		],
		"header": "MODULE 1 — PYTHON BASICS",
		"slide_num": "1 / 6",
		"reference": "Source: Python Module 1 (Lessons 1-6, pp. 11-39) | Python Docs: https://docs.python.org/3/tutorial/ | W3Schools: https://www.w3schools.com/python/"
	})
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor Syntax", "text": "You've written [color=#f0c674]Python[/color] before." },
			{ "name": "Professor Syntax", "text": "Let's see if you actually understood it." },
			{ "name": "Student", "text": "...that sounds like a trap." },
			{ "name": "Professor Syntax", "text": "It is." },
			{ "name": "Professor Syntax", "text": "What does a [color=#f0c674]for loop[/color] do?" },
			{ "name": "Student", "text": "It repeats something?" },
			{ "name": "Professor Syntax", "text": "Correct… but incomplete." },
			{ "name": "Professor Syntax", "text": "A [color=#f0c674]for loop[/color] iterates over a [color=#f0c674]collection[/color]. A list. A range. A string." }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.3).timeout
	
	# ─── Teaching Slide 2: Conditionals ──────────────────────────
	_show_teaching_slide({
		"icon": "🔀",
		"title": "Conditionals",
		"subtitle": "Making decisions in code",
		"bullets": [
			"[b]if[/b] checks a condition — runs code if True",
			"[b]elif[/b] checks another condition if the first was False",
			"[b]else[/b] runs when nothing matched",
			"Conditions use [b]comparison operators[/b]: ==, !=, <, >"
		],
		"code": "if score >= 90:\n    print('A')\nelif score >= 80:\n    print('B')\nelse:\n    print('C')",
		"snippet_preview": {
			"lang": "grades.py",
			"preview_title": "Output (score = 85)",
			"theme": "dark",
			"bbcode": "[color=#8b949e]>>> score = 85[/color]\n[color=#7ee787]B[/color]"
		},
		"faq": [
			{"q": "What is the difference between = and ==?", "a": "= assigns a value to a variable, while == checks if two values are equal."},
			{"q": "Can I have multiple elif branches?", "a": "Yes, Python checks each elif in order and runs only the first branch that is True."}
		],
		"header": "MODULE 1 — PYTHON BASICS",
		"slide_num": "2 / 6",
		"reference": "Source: Python Module 1 (Lessons 1-6, pp. 11-39) | Python Docs: https://docs.python.org/3/tutorial/ | W3Schools: https://www.w3schools.com/python/"
	})
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Student", "text": "So like… going through a list?" },
			{ "name": "Professor Syntax", "text": "Exactly. And when you combine loops with [color=#f0c674]conditionals[/color]…" },
			{ "name": "Professor Syntax", "text": "You get decision-making inside repetition." },
			{ "name": "Professor Syntax", "text": "[color=#f0c674]if[/color], [color=#f0c674]elif[/color], [color=#f0c674]else[/color]. These are the building blocks of logic." },
			{ "name": "Professor Syntax", "text": "Without them, your code is a straight line. No branching. No intelligence." },
			{ "name": "Professor Syntax", "text": "Now prove you understand. Write a loop." }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.3).timeout
	
	await _run_slide_quick_check(
		"If [b]score = 85[/b], what does the [b]if/elif/else[/b] block print?",
		["A", "B", "C"],
		1,
		"85 is not >= 90, so it matches elif score >= 80 and prints B."
	)

	await _transition_from_teaching_to_ide(skip_ide)
	
	# ─── Coding Challenge ─────────────────────────────────────────
	if skip_ide:
		return
	
	var ui = await _ensure_challenge_ui()
	var ch_data = _make_challenge(
		"syntax_loops", "Write a For Loop", "python", "loops.py",
		["# Write a for loop that prints 0 to 4", "# Use range() to generate the numbers"],
		["The report should show each value from [b]0[/b] through [b]4[/b] once. Use a loop to produce those values. Print the current value on every pass through the loop.", "Why: Loops automate repetitive tasks, allowing you to process lists or run code multiple times instantly."],
		"Type your code here...",
		[
			"for i in range(5):\n    print(i)",
			"for i in range(5):\n\tprint(i)",
			"for i in range(5): print(i)"
		],
		"0\n1\n2\n3\n4",
		"SyntaxError: invalid syntax — check your for loop structure!",
		[
			"A loop header names a variable and the sequence of values it will visit.",
			"The required sequence has five values; remember that range stops before its endpoint.",
			"Indent the loop body and display the current value on each pass."
		]
	)
	ch_data["validation_mode"] = "server_ast"
	
	ch_data["project_tree"] = {"loops.py": "file", "student.py": "file", "api_call.py": "file"}
	ui.load_challenge(ch_data)
	if ui.has_method("is_intro_active") and ui.is_intro_active():
		await ui.intro_dismissed
	ui.lock_typing(true)
	
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor Syntax", "text": "Write a [color=#f0c674]for loop[/color] that prints numbers 0 through 4." },
			{ "name": "Professor Syntax", "text": "Use [color=#f0c674]range(5)[/color] to generate the numbers." },
			{ "name": "Professor Syntax", "text": "Set up the loop using the structure [color=#f0c674]for item in collection:[/color]." }
		])
		await dialogue_box.dialogue_finished
	
	ui.lock_typing(false)
	
	await _await_challenge_done(ui)
	
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor Syntax", "text": "Good. You understand [color=#f0c674]iteration[/color]." },
			{ "name": "Professor Syntax", "text": "Every list, every database query, every file — you'll loop through them." },
			{ "name": "Professor Syntax", "text": "Now we stop writing random code. We start [color=#f0c674]designing systems[/color]." }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.3).timeout

	# ─── Data Types lesson ─────────────────────────────────────────
	_show_teaching_slide({
		"icon": "📦",
		"title": "Data Types",
		"subtitle": "The building blocks of every variable",
		"bullets": [
			"[b]String[/b] — stores text (names, messages, addresses)",
			"[b]Integer[/b] — stores whole numbers (age, score, quantity)",
			"[b]Boolean[/b] — stores True/False (yes/no questions)",
			"[b]List[/b] — stores multiple items together (shopping list, student names)"
		],
		"code": "name = 'Alice'       # String\nage = 20             # Integer\nis_enrolled = True   # Boolean\ngrades = [90, 85]    # List",
		"snippet_preview": {
			"lang": "types.py",
			"preview_title": "type() Inspector",
			"theme": "dark",
			"bbcode": "[color=#7ee787]<class 'str'>   # 'Alice'\n<class 'int'>   # 20\n<class 'bool'>  # True\n<class 'list'>  # [90, 85][/color]"
		},
		"faq": [
			{"q": "Why does '20' differ from 20?", "a": "'20' in quotes is a String (text), while 20 without quotes is an Integer you can do math with."},
			{"q": "Do booleans need capital T/F in Python?", "a": "Yes! Python booleans must be True or False with an uppercase first letter."}
		],
		"header": "MODULE 1 — PYTHON BASICS",
		"slide_num": "2 / 6",
		"reference": "Source: Python Module 1 (Lessons 1-6, pp. 11-39) | Python Docs: https://docs.python.org/3/tutorial/ | W3Schools: https://www.w3schools.com/python/"
	})
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor Syntax", "text": "Before we move on, let's connect these types to everyday data." },
			{ "name": "Professor Syntax", "text": "Python stores everything in [color=#f0c674]data types[/color]. Think of them as different kinds of boxes." },
			{ "name": "Professor Syntax", "text": "Here are two examples:" },
			{ "name": "Professor Syntax", "text": "[color=#f0c674]'My exact age'[/color] → That's a number. So it goes in an [color=#f0c674]Integer[/color] box." },
			{ "name": "Professor Syntax", "text": "[color=#f0c674]'My middle name'[/color] → That's text. It belongs in a [color=#f0c674]String[/color] box." },
			{ "name": "Professor Syntax", "text": "The important part is recognizing which kind of value each variable should store." }
		])
		await dialogue_box.dialogue_finished

	await _transition_from_teaching_to_ide(skip_ide)

# ══════════════════════════════════════════════════════════════════════
#  MODULE 2 — Object-Oriented Programming (Classes & Objects)
# ══════════════════════════════════════════════════════════════════════

func _play_module_2_oop(skip_ide: bool):
	dialogue_box = _get_dialogue_box()
	_before_teaching_slides()
	
	# ─── Teaching Slide 3: Classes & Objects ──────────────────────
	_show_teaching_slide({
		"icon": "🏗️",
		"title": "Classes & Objects",
		"subtitle": "Blueprints for building systems",
		"bullets": [
			"A [b]class[/b] is a blueprint — a template for creating things",
			"An [b]object[/b] is an instance built from that blueprint",
			"Class = plan, Object = result",
			"[b]Django is built entirely on classes[/b]"
		],
		"code": "class Student:\n    def __init__(self, name):\n        self.name = name\n\nstudent1 = Student('Alice')",
		"snippet_preview": {
			"lang": "student.py",
			"preview_title": "Object Output",
			"theme": "dark",
			"bbcode": "[color=#8b949e]>>> print(student1.name)[/color]\n[color=#7ee787]Alice[/color]"
		},
		"faq": [
			{"q": "What is the difference between a class and an object?", "a": "A class is the blueprint (Student), and an object is a real instance built from it (student1)."},
			{"q": "Why are class names capitalized?", "a": "Python convention uses PascalCase (like Student) for classes and snake_case for variables."}
		],
		"header": "MODULE 2 — OOP",
		"slide_num": "3 / 6",
		"reference": "Source: Python Module 1 (Lessons 1-6, pp. 11-39) | Python Docs: https://docs.python.org/3/tutorial/ | W3Schools: https://www.w3schools.com/python/"
	})
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor Syntax", "text": "Now we stop writing random code." },
			{ "name": "Professor Syntax", "text": "We start [color=#f0c674]designing systems[/color]." },
			{ "name": "Student", "text": "That sounds harder." },
			{ "name": "Professor Syntax", "text": "It is. But it [color=#f0c674]scales[/color]." },
			{ "name": "Professor Syntax", "text": "A [color=#f0c674]class[/color] is a blueprint." },
			{ "name": "Student", "text": "And an [color=#f0c674]object[/color]?" },
			{ "name": "Professor Syntax", "text": "The actual thing built from it." },
			{ "name": "Student", "text": "So like… [color=#f0c674]class[/color] = plan, [color=#f0c674]object[/color] = result?" },
			{ "name": "Professor Syntax", "text": "Yes." }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.2).timeout
	
	# ─── Teaching Slide 4: Methods & __init__ ────────────────────
	_show_teaching_slide({
		"icon": "⚙️",
		"title": "Methods & __init__",
		"subtitle": "Giving objects behavior and identity",
		"bullets": [
			"[b]__init__[/b] is the constructor — runs when an object is created",
			"[b]self[/b] refers to the current object instance",
			"[b]Methods[/b] are functions that belong to a class",
			"Every method's first parameter must be [b]self[/b]"
		],
		"code": "class Student:\n    def __init__(self, name, grade):\n        self.name = name\n        self.grade = grade\n    \n    def introduce(self):\n        print(f'I am {self.name}')",
		"snippet_preview": {
			"lang": "student.py",
			"preview_title": "Method Call",
			"theme": "dark",
			"bbcode": "[color=#8b949e]>>> student1.introduce()[/color]\n[color=#7ee787]I am Alice[/color]"
		},
		"faq": [
			{"q": "When does __init__ run?", "a": "Automatically every time you create a new object like Student('Alice', 95)."},
			{"q": "Do I pass self manually when calling introduce()?", "a": "No! Python passes the object as self automatically."}
		],
		"header": "MODULE 2 — OOP",
		"slide_num": "4 / 6",
		"reference": "Source: Python Module 1 (Lessons 1-6, pp. 11-39) | Python Docs: https://docs.python.org/3/tutorial/ | W3Schools: https://www.w3schools.com/python/"
	})
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor Syntax", "text": "When you create an object, Python calls [color=#f0c674]__init__[/color] automatically." },
			{ "name": "Professor Syntax", "text": "That's the [color=#f0c674]constructor[/color]. It sets up the object's initial state." },
			{ "name": "Professor Syntax", "text": "And [color=#f0c674]self[/color]? It refers to the specific object being created." },
			{ "name": "Student", "text": "Why do we always write self?" },
			{ "name": "Professor Syntax", "text": "Because every method needs to know which object it belongs to." },
			{ "name": "Professor Syntax", "text": "If you understand this… you understand how [color=#f0c674]large systems[/color] are built." },
			{ "name": "Professor Syntax", "text": "Now build one." }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.3).timeout
	
	await _run_slide_quick_check(
		"In a Python class method, what does self refer to?",
		["The current object instance", "A global variable", "The parent module"],
		0,
		"self refers to the specific object instance whose method was called."
	)

	await _transition_from_teaching_to_ide(skip_ide)
	
	# ─── Coding Challenge ─────────────────────────────────────────
	if skip_ide:
		return
	
	var ui = await _ensure_challenge_ui()
	var ch_data = _make_challenge(
		"syntax_oop", "Create a Class", "python", "student.py",
		["# Create a Student class with a constructor", "# The constructor should accept 'name' as a parameter"],
		["Define a [b]Student[/b] class that can represent an individual student. Give the initializer a parameter for the new student's [b]name[/b]. Store the supplied [b]name[/b] on the instance so later code can read it.", "Why: Classes act as blueprints. They let you create objects that bundle data and behavior, which is how Django builds its structures."],
		"Type your code here...",
		[
			"class Student:\n    def __init__(self, name):\n        self.name = name",
			"class Student:\n\tdef __init__(self, name):\n\t\tself.name = name",
			"class Student:\n    def __init__(self,name):\n        self.name = name",
			"class Student:\n    def __init__(self, name):\n        self.name=name"
		],
		"✅ Class Student created with constructor!",
		"SyntaxError: invalid class definition — check your indentation and colons!",
		[
			"The format is 'class ClassName:'.",
			"The constructor format is 'def __init__(self, param):'.",
			"Inside the constructor, assign the parameter using 'self.param = param'."
		]
	)
	ch_data["validation_mode"] = "server_ast"
	
	ch_data["project_tree"] = {"loops.py": "file", "student.py": "file", "api_call.py": "file"}
	ui.load_challenge(ch_data)
	if ui.has_method("is_intro_active") and ui.is_intro_active():
		await ui.intro_dismissed
	ui.lock_typing(true)
	
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor Syntax", "text": "Create a [color=#f0c674]class[/color] called [color=#f0c674]Student[/color]." },
			{ "name": "Professor Syntax", "text": "Set up the constructor using [color=#f0c674]def __init__(self, name):[/color] and assign [color=#f0c674]self.name = name[/color]." },
			{ "name": "Professor Syntax", "text": "Three lines. No excuses." }
		])
		await dialogue_box.dialogue_finished
	
	ui.lock_typing(false)
	
	await _await_challenge_done(ui)
	
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor Syntax", "text": "Good. You just defined a [color=#f0c674]blueprint[/color]." },
			{ "name": "Professor Syntax", "text": "Every [color=#f0c674]Django model[/color], every [color=#f0c674]view[/color], every form you'll write — they're all classes." },
			{ "name": "Professor Syntax", "text": "One more topic. The most practical one." }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.3).timeout

# ══════════════════════════════════════════════════════════════════════
#  MODULE 3 — HTTP & Requests
# ══════════════════════════════════════════════════════════════════════

func _play_module_3_http_requests(skip_ide: bool):
	dialogue_box = _get_dialogue_box()
	_before_teaching_slides()
	
	# ─── Teaching Slide 5: HTTP & the Web ─────────────────────────
	_show_teaching_slide({
		"icon": "🌐",
		"title": "HTTP & the Web (Revisited)",
		"subtitle": "Now we talk to servers using Python",
		"bullets": [
			"You learned [b]HTTP[/b] in Semester 1 — now we use it",
			"[b]GET[/b] = request data from a server",
			"[b]POST[/b] = send data to a server",
			"Every [b]web app[/b] is just requests and responses"
		],
		"header": "MODULE 3 — HTTP & REQUESTS",
		"slide_num": "5 / 6",
		"reference": "Source: Python Module 1 (Lesson 7, pp. 40-42) | Django 6.1 Docs (Ch. 3.3.3, pp. 284-285) | https://docs.python.org/3/"
	})
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor Syntax", "text": "Last semester, you learned what [color=#f0c674]HTTP[/color] is." },
			{ "name": "Professor Syntax", "text": "This semester, you learn to [color=#f0c674]use it[/color]." },
			{ "name": "Professor Syntax", "text": "Every [color=#f0c674]web app[/color] is just [color=#f0c674]requests[/color] and [color=#f0c674]responses[/color]. Understand this." },
			{ "name": "Student", "text": "So we can talk to servers with Python?" },
			{ "name": "Professor Syntax", "text": "Exactly." }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.2).timeout
	
	# ─── Teaching Slide 6: The requests Library ───────────────────
	_show_teaching_slide({
		"icon": "📡",
		"title": "The requests Library",
		"subtitle": "Python's way of talking to the web",
		"bullets": [
			"[b]requests[/b] is a Python library for making HTTP calls",
			"[b]requests.get(url)[/b] sends a GET request",
			"The response has a [b]status_code[/b] (200 = success)",
			"And [b].text[/b] or [b].json()[/b] for the response body"
		],
		"code": "import requests\n\nresponse = requests.get('https://api.example.com/data')\nprint(response.status_code)  # 200\nprint(response.json())",
		"snippet_preview": {
			"lang": "api_call.py",
			"preview_title": "Console Output",
			"theme": "dark",
			"bbcode": "[color=#7ee787]200\n{'status': 'ok', 'items': [1, 2, 3]}[/color]"
		},
		"faq": [
			{"q": "What does status_code 200 mean?", "a": "200 OK means the server received the request and returned data successfully."},
			{"q": "Why call response.json()?", "a": "It parses the JSON text from the API directly into a Python dictionary or list."}
		],
		"header": "MODULE 3 — HTTP & REQUESTS",
		"slide_num": "6 / 6",
		"reference": "Source: Python Module 1 (Lesson 7, pp. 40-42) | https://requests.readthedocs.io/en/latest/ | W3Schools: https://www.w3schools.com/python/module_requests.asp"
	})
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor Syntax", "text": "Python has a library called [color=#f0c674]requests[/color]. It does exactly what the name says." },
			{ "name": "Professor Syntax", "text": "[color=#f0c674]requests.get()[/color] sends a GET request to any URL." },
			{ "name": "Professor Syntax", "text": "The response comes back with a [color=#f0c674]status code[/color] — 200 means success." },
			{ "name": "Professor Syntax", "text": "You can read the data with [color=#f0c674].json()[/color] or [color=#f0c674].text[/color]." },
			{ "name": "Professor Syntax", "text": "Now write one." }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.3).timeout
	
	await _run_slide_fill_blank(
		"response = requests.[ ____ ]('https://api.example.com/data')",
		"response = requests.get('https://api.example.com/data')",
		["get", "print", "class"],
		0,
		"Goal: Send an HTTP GET request to fetch data from the API"
	)

	await _transition_from_teaching_to_ide(skip_ide)
	
	# ─── Coding Challenge ─────────────────────────────────────────
	if skip_ide:
		return
	
	var ui = await _ensure_challenge_ui()
	var ch_data = _make_challenge(
		"syntax_requests", "Make an HTTP Request", "python", "api_call.py",
		["import requests", "", "# Make a GET request to the URL below", "# URL: 'https://api.example.com/data'"],
		["Import the [b]requests[/b] package so the program can make the HTTP request. Send a [b]GET[/b] request to [b]https://api.example.com/data[/b] and keep the returned response.", "Why: Making HTTP requests allows your code to talk to APIs and other servers to retrieve live data over the web."],
		"Type your code here...",
		[
			"response = requests.get('https://api.example.com/data')",
			"response = requests.get(\"https://api.example.com/data\")",
			"response=requests.get('https://api.example.com/data')",
			"response=requests.get(\"https://api.example.com/data\")"
		],
		"200 OK — Data received successfully!",
		"ConnectionError: Could not reach the server — check your URL and method!",
		[
			"The request result should be assigned to a variable so the program can use the response.",
			"The request method needs the endpoint URL as its argument.",
			"Keep the returned response in the variable named in the starter file."
		]
	)
	ch_data["validation_mode"] = "server_ast"
	
	ch_data["project_tree"] = {"loops.py": "file", "student.py": "file", "api_call.py": "file"}
	ui.load_challenge(ch_data)
	if ui.has_method("is_intro_active") and ui.is_intro_active():
		await ui.intro_dismissed
	ui.lock_typing(true)
	
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor Syntax", "text": "Use the format [color=#f0c674]response = requests.get('url')[/color]." },
			{ "name": "Professor Syntax", "text": "The URL is: [color=#f0c674]'https://api.example.com/data'[/color]" },
			{ "name": "Professor Syntax", "text": "Make sure you store the result in the [color=#f0c674]response[/color] variable." }
		])
		await dialogue_box.dialogue_finished
	
	ui.lock_typing(false)
	
	await _await_challenge_done(ui)
	
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor Syntax", "text": "You just made your first [color=#f0c674]API call[/color] in Python." },
			{ "name": "Professor Syntax", "text": "This is how modern applications communicate. [color=#f0c674]APIs[/color] are everywhere." },
			{ "name": "Professor Syntax", "text": "And with that… the fundamentals are complete." }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.3).timeout


# ══════════════════════════════════════════════════════════════════════
#  HELPERS
# ══════════════════════════════════════════════════════════════════════

const CHALLENGE_SOURCES := {
	"syntax_loops": "Python Module 1 (Lesson 2, pp. 19-21) | https://docs.python.org/3/tutorial/controlflow.html#for-statements",
	"syntax_oop": "Python Module 1 (Lesson 6, pp. 35-38) | https://docs.python.org/3/tutorial/classes.html",
	"syntax_requests": "Python Module 1 (Lesson 7, pp. 40-42) | https://requests.readthedocs.io/en/latest/"
}

const GUIDED_CHALLENGE_STEPS := {
	"syntax_loops": [{"id":"loop", "title":"Repeat the five values", "description":"The report should show each value from [b]0[/b] through [b]4[/b] once. Use a loop to produce those values.", "trigger":"code_contains", "validator_value":"for\\s+\\w+\\s+in\\s+range\\s*\\(\\s*5\\s*\\)\\s*:", "hints":["A for loop takes a target variable and a sequence to visit.", "The range function can generate a sequence of numbers.", "Use a range that produces five values, then print the loop variable on an indented line."]}, {"id":"output", "title":"Print each value", "description":"Print the current value on every pass through the loop.", "trigger":"code_contains", "validator_value":"(?m)^\\s{1,}print\\s*\\(\\s*\\w+\\s*\\)", "hints":["The repeated action belongs inside the loop body.", "Python marks the loop body with indentation.", "Call print with the same variable used by the loop."]}],
	"syntax_oop": [{"id":"class", "title":"Define the student type", "description":"Define a [b]Student[/b] class that can represent an individual student.", "trigger":"code_contains", "validator_value":"class\\s+Student\\s*:", "hints":["A class declaration begins with a keyword followed by its name.", "The requested class name describes one student.", "Use a class statement named Student and finish its header with a colon."]}, {"id":"constructor", "title":"Accept a name when creating a student", "description":"Give the initializer a parameter for the new student's [b]name[/b].", "trigger":"code_contains", "validator_value":"def\\s+__init__\\s*\\(\\s*self\\s*,\\s*name\\s*\\)\\s*:", "hints":["Python uses a special method when a new instance is initialized.", "That method receives the instance and the value to store.", "Python names the initialization method __init__; give it the instance parameter and the supplied name."]}, {"id":"assignment", "title":"Store the student's name", "description":"Store the supplied [b]name[/b] on the instance so later code can read the student's [b]name[/b].", "trigger":"code_contains", "validator_value":"self\\.name\\s*=\\s*name", "hints":["Instance attributes are accessed through the instance parameter.", "Assign the incoming name value to an attribute on self.", "Store the incoming value as an instance attribute so it remains available after initialization."]}],
	"syntax_requests": [{"id":"import", "title":"Load the HTTP client", "description":"Import the [b]requests[/b] package so the program can make the HTTP request.", "trigger":"code_contains", "validator_value":"(?m)^\\s*import\\s+requests\\s*$", "hints":["The challenge uses a third-party Python package.", "The package is the HTTP client named in the lesson.", "Import requests at the top of the file."]}, {"id":"request", "title":"Request the data endpoint", "description":"Send a [b]GET[/b] request to [b]https://api.example.com/data[/b] and keep the returned response.", "trigger":"code_contains", "validator_value":"response\\s*=\\s*requests\\.get\\s*\\(\\s*['\"]https://api\\.example\\.com/data['\"]\\s*\\)", "hints":["Call the package's function for retrieving a resource.", "Store the function result in a variable so it can be inspected.", "Use requests.get with the exact URL shown in the starter instructions."]}]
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
	_teaching_canvas.name = "ProfSyntaxTeachingCanvas"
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
			{ "name": "Professor Syntax", "text": "Quick check on this snippet — pick the missing keyword chip to complete it!" }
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
			{ "name": "Professor Syntax", "text": "Before we jump into coding, let's do a quick check on what we just covered!" }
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
		var name_color = "#a3c4f3" if speaker == "Professor Syntax" else "#c8e6c9"
		if challenge_active and (
			text.find("\n") != -1
			or text.find("def ") != -1
			or text.find("return ") != -1
			or text.find("print(") != -1
			or text.find("=") != -1
			or text.find(":") != -1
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


# ─── Grade System Extensions ──────────────────────────────────────────

func _on_challenge_failed() -> void:
	_session_wrong_attempts += 1
	print("ProfSyntax: wrong_attempts = ", _session_wrong_attempts)

func _on_hint_used() -> void:
	_session_hints_used += 1
	print("ProfSyntax: hints_used = ", _session_hints_used)

func _evaluate_and_finalize_grade() -> String:
	if not character_data: return "pass"

	var GradeCalculator = load("res://Scripts/Autoload or Global/grade_calculator.gd")
	var raw = GradeCalculator.compute_grade(_session_wrong_attempts, _session_hints_used, deduction_wrong_attempt, deduction_hint_used)
	
	if is_learning_mode:
		character_data.update_learning_mode_grade("syntax", raw)
		await _autosave_progress()
		if dialogue_box:
			dialogue_box.start([
				{ "name": "Professor Syntax", "text": "Learning mode session complete. Grade is %s." % GradeCalculator.grade_to_label(raw) }
			])
			await dialogue_box.dialogue_finished
		return "learning"
	
	character_data.ch2_y1s2_wrong_attempts += _session_wrong_attempts
	character_data.ch2_y1s2_hints_used += _session_hints_used
	character_data.ch2_y1s2_final_grade = raw

	print("ProfSyntax Final Grade Computed: ", raw)

	dialogue_box = _get_dialogue_box()

	if GradeCalculator.is_passing(raw):
		var qm = get_node_or_null("/root/QuestManager")
		character_data.ch2_y1s2_teaching_done = true
		character_data.ch2_y1s2_teaching_done_at = Time.get_datetime_string_from_system()
		_dispatch_rewards()
		
		if dialogue_box:
			dialogue_box.start([
				{ "name": "Professor Syntax", "text": "You passed. Grade: " + GradeCalculator.grade_to_label(raw) + "." },
				{ "name": "Professor Syntax", "text": "You understand the foundations of Python, OOP, and HTTP." },
				{ "name": "Professor Syntax", "text": "Prepare yourself for Django. It won't be easy." }
			])
			await dialogue_box.dialogue_finished
		if qm:
			qm.show_quest()
			if qm.has_method("refresh_college_quest"):
				qm.refresh_college_quest()
		await _autosave_progress()
		return "pass"

	elif GradeCalculator.is_inc(raw):
		character_data.ch2_y1s2_inc_triggered = true
		if dialogue_box:
			dialogue_box.start([
				{ "name": "Professor Syntax", "text": "Your code works, but it's sloppy." },
				{ "name": "Professor Syntax", "text": "You accumulated too many errors and hints. You are receiving an INC (4.0)." },
				{ "name": "Professor Syntax", "text": "Take the removal exam now. Pass it, or fail completely." }
			])
			await dialogue_box.dialogue_finished
			
		var passed = await _launch_removal_exam()
		if passed:
			character_data.ch2_y1s2_removal_passed = true
			character_data.ch2_y1s2_final_grade = 3.0
			character_data.ch2_y1s2_teaching_done = true
			character_data.ch2_y1s2_teaching_done_at = Time.get_datetime_string_from_system()
			_dispatch_rewards()
			if dialogue_box:
				dialogue_box.start([
					{ "name": "Professor Syntax", "text": "You passed the removal exam. Grade updated to 3.0." },
					{ "name": "Professor Syntax", "text": "Barely acceptable, but you may proceed." }
				])
				await dialogue_box.dialogue_finished
			character_data.ch2_y1s2_teaching_done = true
			character_data.ch2_y1s2_teaching_done_at = Time.get_datetime_string_from_system()
			await _autosave_progress()
			return "inc_pass"
		else:
			character_data.ch2_y1s2_retake_count += 1
			character_data.ch2_y1s2_current_module = 0
			character_data.ch2_y1s2_final_grade = 5.0
			character_data.ch2_y1s2_removal_passed = false
			if dialogue_box:
				dialogue_box.start([
					{ "name": "Professor Syntax", "text": "You failed the removal exam." },
					{ "name": "Professor Syntax", "text": "You will retake this semester. Goodbye." }
				])
				await dialogue_box.dialogue_finished
			await _autosave_progress()
			return "inc_fail"

	else:
		character_data.ch2_y1s2_retake_count += 1
		character_data.ch2_y1s2_current_module = 0
		character_data.ch2_y1s2_final_grade = 5.0
		
		if dialogue_box:
			dialogue_box.start([
				{ "name": "Professor Syntax", "text": "A 5.0? Ridiculous." },
				{ "name": "Professor Syntax", "text": "Your errors reflect a lack of discipline." },
				{ "name": "Professor Syntax", "text": "You have failed Semester 2. You will have to retake these lessons." }
			])
			await dialogue_box.dialogue_finished
		await _autosave_progress()
		return "fail"

func _launch_removal_exam() -> bool:
	var canvas = CanvasLayer.new()
	canvas.layer = 75
	get_tree().current_scene.add_child(canvas)

	var quiz_instance = REMOVAL_QUIZ_SCENE.instantiate()
	quiz_instance.pass_score = removal_pass_score
	quiz_instance.quiz_count = 5
	
	quiz_instance.all_questions = [
		{
			"question": "Which construct allows repeating code a specific number of times?",
			"options": ["A) A map function", "B) An if statement", "C) A for loop", "D) A switch statement"],
			"correct": 2
		},
		{
			"question": "What is the primary keyword used to define a class in Python?",
			"options": ["A) def", "B) object", "C) class", "D) struct"],
			"correct": 2
		},
		{
			"question": "Which requests method is used to retrieve data from a server?",
			"options": ["A) requests.post()", "B) requests.get()", "C) requests.fetch()", "D) requests.read()"],
			"correct": 1
		},
		{
			"question": "Which Python data structure stores data in key-value pairs?",
			"options": ["A) List", "B) Tuple", "C) Dictionary", "D) Set"],
			"correct": 2
		},
		{
			"question": "What is the correct syntax for defining a function in Python?",
			"options": ["A) function my_func():", "B) void my_func():", "C) def my_func():", "D) create my_func():"],
			"correct": 2
		}
	]
	
	canvas.add_child(quiz_instance)
	var score = await quiz_instance.quiz_completed
	var passed = score >= removal_pass_score
	
	canvas.queue_free()
	return passed

func _dispatch_rewards():
	var retakes = character_data.ch2_y1s2_retake_count
	var credits_earned = 0
	if retakes == 0:
		credits_earned = reward_credits_retake_0
	elif retakes == 1:
		credits_earned = reward_credits_retake_1
	elif retakes == 2:
		credits_earned = reward_credits_retake_2
	elif retakes == 3:
		credits_earned = reward_credits_retake_3
	else:
		credits_earned = reward_credits_retake_4_plus
		
	if credits_earned > 0:
		character_data.add_credits(credits_earned)
		print("ProfSyntax: Dispatched ", credits_earned, " credits for retake count: ", retakes)
	else:
		print("ProfSyntax: No credits dispatched (retakes >= 3)")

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
