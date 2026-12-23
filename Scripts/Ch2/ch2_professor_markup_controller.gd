# ch2_professor_markup_controller.gd — Year 1 Semester 1 Professor Controller
# Manages the teach-code-teach-code flow for Professor Markup (HTML, CSS & Web Basics)
# Attach to the college_map_manager or reference from it.
#
# Flow:
#   Player interacts with NPCMaleCollegeProf01 → lecture prompt →
#   5 modules of (Teaching placeholders + dialogue) then IDE coding challenges →
#   Mark ch2_y1s1_teaching_done = true
extends Node

const CODING_UI_SCENE = preload("res://Scenes/Games/coding_challenge_ui.tscn")
const DIALOGUE_BOX_SCENE = preload("res://Scenes/UI/dialogue_box.tscn")
const GLOSSARY_POPUP_SCENE = preload("res://Scripts/UI/glossary_popup.gd")
const REMOVAL_QUIZ_SCENE = preload("res://Scenes/Games/removal_quiz_game.tscn")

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

# Reward variables (Hardcoded for script editing)
var reward_credits_retake_0: int = 100
var reward_credits_retake_1: int = 90
var reward_credits_retake_2: int = 80
var reward_credits_retake_3: int = 60
var reward_credits_retake_4_plus: int = 50

var _session_wrong_attempts: int = 0
var _session_hints_used: int = 0

var _removal_questions: Array = [
	{"question": "What HTTP method is used to retrieve a webpage?", "options": ["A) POST", "B) GET", "C) PUT", "D) DELETE"], "correct": 1},
	{"question": "What does HTML stand for?", "options": ["A) Hyper Tool Markup Language", "B) HyperText Markup Language", "C) Home Text Making Language", "D) HyperText Machine Logic"], "correct": 1},
	{"question": "Which HTML tag defines a paragraph?", "options": ["A) <h1>", "B) <div>", "C) <p>", "D) <span>"], "correct": 2},
	{"question": "What is the CSS Box Model order (inside out)?", "options": ["A) Margin, Border, Padding, Content", "B) Content, Padding, Border, Margin", "C) Border, Margin, Content, Padding", "D) Padding, Content, Margin, Border"], "correct": 1},
	{"question": "Which CSS property makes a container use Flexbox?", "options": ["A) position: flex", "B) layout: flexbox", "C) display: flex", "D) flex: enabled"], "correct": 2},
	{"question": "What does justify-content: center do in Flexbox?", "options": ["A) Centers items vertically", "B) Centers items along the main axis", "C) Adds padding to all sides", "D) Makes text bold"], "correct": 1},
	{"question": "What CSS feature adapts layout based on screen size?", "options": ["A) Flexbox", "B) Animations", "C) Media queries", "D) Variables"], "correct": 2},
	{"question": "What does a server send back after receiving a request?", "options": ["A) A cookie", "B) A response", "C) A token", "D) A redirect"], "correct": 1},
	{"question": "Which tag is used for the main heading of a page?", "options": ["A) <title>", "B) <header>", "C) <h1>", "D) <main>"], "correct": 2},
	{"question": "What does padding control in CSS?", "options": ["A) Space outside the element", "B) Space between content and border", "C) The element background color", "D) The font size"], "correct": 1}
]

# ── Public: called by college_map_manager to wire up ──────────────────
# Note: The manager handles NPC wiring (clearing dialogue, creating
# the interaction Area2D). This controller just needs to be referenced.

# ── Interaction Handler ───────────────────────────────────────────────

var retake_dialogues: Array = [
	# Index 0 — first time (normal intro, handled by existing code, leave empty or use as override)
	[],
	# Index 1 — retake 1
	[{ "name": "Professor Markup", "text": "Let's go through this again. Take your time." }],
	# Index 2 — retake 2
	[
		{ "name": "Professor Markup", "text": "Before we start —" },
		{ "name": "Professor Markup", "text": "What do you think went wrong last time?" }
	],
	# Index 3 — retake 3+
	[
		{ "name": "Professor Markup", "text": "I'm not going to pretend this has been easy." },
		{ "name": "Professor Markup", "text": "But I've seen students exactly where you are become the best in the class." },
		{ "name": "Professor Markup", "text": "One more time." }
	]
]

func _dispatch_rewards() -> void:
	var retake = character_data.ch2_y1s1_retake_count
	var credits_reward = 0
	match retake:
		0: credits_reward = reward_credits_retake_0
		1: credits_reward = reward_credits_retake_1
		2: credits_reward = reward_credits_retake_2
		3: credits_reward = reward_credits_retake_3
		_: credits_reward = reward_credits_retake_4_plus

	character_data.credits += credits_reward
	print("ProfMarkupController: Dispatched %d credits for retake %d" % [credits_reward, retake])

func _on_professor_interacted():
	print("ProfMarkupController: _on_professor_interacted() called!")
	if _cutscene_running:
		return
	
	# Find player
	if not player:
		var players = get_tree().get_nodes_in_group("player")
		if players.size() > 0:
			player = players[0]
	
	dialogue_box = _get_dialogue_box()
	print("ProfMarkupController: dialogue_box = ", dialogue_box)
	print("ProfMarkupController: character_data = ", character_data)
	
	if is_learning_mode:
		_cutscene_running = true
		_start_lesson_sequence()
		return
	
	if character_data and character_data.ch2_y1s1_teaching_done:
		# ── Thesis Complete → OJT Dialogue ────────────────────────
		if character_data.get("thesis_completed") and dialogue_box:
			_show_ojt_dialogue()
			return

		# Post-completion dialogue (normal)
		if dialogue_box:
			dialogue_box.start([
				{ "name": "Professor Markup", "text": "You've completed all my lessons for this semester. Well done!" },
				{ "name": "Professor Markup", "text": "Keep practicing what you've learned. HTML and CSS are the foundation of everything." }
			])
		return
	
	if dialogue_box and character_data:
		var retake_count = character_data.ch2_y1s1_retake_count
		if retake_count > 0:
			var dialogue_index = min(retake_count, retake_dialogues.size() - 1)
			var dialogue_lines = retake_dialogues[dialogue_index]
			if dialogue_lines.size() > 0:
				dialogue_box.start(dialogue_lines)
				await dialogue_box.dialogue_finished
	
	# Show lecture prompt with choices
	if dialogue_box:
		var current_mod = 0
		if character_data:
			current_mod = character_data.ch2_y1s1_current_module
		
		var mod_names = ["How the Web Works", "HTML Documents", "CSS Styling", "Flexbox Layouts", "Responsiveness"]
		var mod_label = mod_names[current_mod] if current_mod < mod_names.size() else "the lesson"
		
		var lines = [{
			"name": "Professor Markup",
			"text": "Are you ready to start the lecture on " + mod_label + "?",
			"choices": ["Yes", "Not yet"]
		}]
		
		# Use choice_selected signal (same pattern as ch1_school_controller.gd)
		dialogue_box.choice_selected.connect(_on_lecture_choice, CONNECT_ONE_SHOT)
		dialogue_box.start(lines)

func _on_lecture_choice(choice_index: int):
	print("ProfMarkupController: choice_index = ", choice_index)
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
		current_module = character_data.ch2_y1s1_current_module
	
	if is_learning_mode:
		current_module = 0
		
	# ─── DEBUG SKIP IDE ────────────────────────────────────────────
	# @TODO: CHANGE THIS TO false WHEN DONE TESTING
	var DEBUG_SKIP_IDE: bool = character_data.is_dev_skip("prof_markup", false) if character_data else false
	# ─── END OF DEBUG SKIP IDE ────────────────────────────────────
	
	# IDE is created lazily on first challenge (after teaching placeholders).
	_challenge_canvas = null
	_challenge_ui = null
	_session_wrong_attempts = 0
	_session_hints_used = 0
	
	# ─── Run modules from current progress ────────────────────────
	
	if current_module <= 0:
		await _play_module_1_web_basics(DEBUG_SKIP_IDE)
		if character_data:
			character_data.ch2_y1s1_current_module = 1
	
	if current_module <= 1:
		await _play_module_2_html(DEBUG_SKIP_IDE)
		if character_data:
			character_data.ch2_y1s1_current_module = 2
	
	if current_module <= 2:
		await _play_module_3_css(DEBUG_SKIP_IDE)
		if character_data:
			character_data.ch2_y1s1_current_module = 3
	
	if current_module <= 3:
		await _play_module_4_flexbox(DEBUG_SKIP_IDE)
		if character_data:
			character_data.ch2_y1s1_current_module = 4
	
	if current_module <= 4:
		await _play_module_5_responsiveness(DEBUG_SKIP_IDE)
		if character_data:
			character_data.ch2_y1s1_current_module = 5
	
	# ─── All modules done ─────────────────────────────────────────
	
	# Restore dialogue box layer
	if dialogue_box and dialogue_box is CanvasLayer and not DEBUG_SKIP_IDE:
		dialogue_box.layer = _original_dialogue_layer
	
	# Close the IDE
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
		character_data.ch2_y1s1_wrong_attempts = _session_wrong_attempts
		character_data.ch2_y1s1_hints_used = _session_hints_used
		var grade_result = await _evaluate_and_finalize_grade()
		if grade_result == "fail" or grade_result == "inc_fail":
			if player:
				player.can_move = true
				player.can_interact = true
				player.set_physics_process(true)
				player.block_ui_input = false
			_cutscene_running = false
			var qm2 = get_node_or_null("/root/QuestManager")
			if qm2:
				qm2.show_quest()
			return
	
	await get_tree().create_timer(0.3).timeout
	
	# Completion dialogue
	dialogue_box = _get_dialogue_box()
	if dialogue_box:
		dialogue_box.start([
			{ "name": "Professor Markup", "text": "Outstanding work today, everyone." },
			{ "name": "Professor Markup", "text": "You now understand [color=#f0c674]how the web works[/color], [color=#f0c674]HTML structure[/color], [color=#f0c674]CSS styling[/color], [color=#f0c674]layouts[/color], and [color=#f0c674]responsiveness[/color]." },
			{ "name": "Professor Markup", "text": "These are the building blocks of every website you'll ever create." },
			{ "name": "Professor Markup", "text": "That concludes our semester. Keep practicing!" }
		])
		await dialogue_box.dialogue_finished
	
	# Mark complete
	if character_data and not is_learning_mode:
		character_data.ch2_y1s1_teaching_done = true
		character_data.ch2_y1s1_teaching_done_at = Time.get_datetime_string_from_system()
		_dispatch_rewards()
	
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


## Show IDE first and let it paint, then remove teaching — avoids a flash of the map.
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
#  MODULE 1 — How the Web Works
# ══════════════════════════════════════════════════════════════════════

func _play_module_1_web_basics(skip_ide: bool):
	dialogue_box = _get_dialogue_box()
	_before_teaching_slides()
	
	# ─── Teaching slides (1st half: visual lecture) ─────────────────
	_show_teaching_slide({
		"icon": "🌐",
		"title": "How the Web Works",
		"subtitle": "Understanding the request-response cycle",
		"bullets": [
			"You type a URL → Your [b]browser[/b] sends a request",
			"A [b]server[/b] receives the request and processes it",
			"The server sends back a [b]response[/b] (the webpage)",
			"This all happens in [b]milliseconds[/b]"
		],
		"header": "MODULE 1 — WEB BASICS",
		"slide_num": "1 / 10",
		"faq": [
			{"q": "Why doesn't the browser just read files from my PC?", "a": "Websites live on remote servers so anyone can access them from any device over the internet."},
			{"q": "What is inside a server's response?", "a": "Usually an HTML page, CSS/JS assets, or JSON data along with a status code like 200 OK."}
		],
		"reference": "Source: Django 6.1 Docs (Ch. 3.3.1, pp. 266-268) | MDN: https://developer.mozilla.org/en-US/docs/Learn/Getting_started_with_the_web/How_the_Web_works"
	})
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor Markup", "text": "Good morning, everyone. Welcome to your very first college lecture." },
			{ "name": "Professor Markup", "text": "Before we build anything… you need to understand what happens when you open a website." },
			{ "name": "Student", "text": "We just… type a URL and hit Enter?" },
			{ "name": "Professor Markup", "text": "That's what you see. But behind the scenes, a conversation is happening." },
			{ "name": "Professor Markup", "text": "Your [color=#f0c674]browser[/color] sends a [color=#f0c674]Request[/color] to a [color=#f0c674]server[/color]." },
			{ "name": "Professor Markup", "text": "The server processes it… and sends back a [color=#f0c674]Response[/color]." }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.3).timeout
	
	_show_teaching_slide({
		"icon": "📨",
		"title": "HTTP Methods",
		"subtitle": "How browsers talk to servers",
		"bullets": [
			"[b]GET[/b]  →  'Give me this page'  (viewing)",
			"[b]POST[/b] →  'Here is some data'  (submitting)",
			"Every URL visit = a GET request",
			"Every form submission = a POST request"
		],
		"code": "GET /home/ HTTP/1.1\nHost: www.example.com",
		"snippet_preview": {
			"lang": "http",
			"preview_title": "HTTP 200 OK",
			"theme": "dark",
			"bbcode": "[color=#7ee787][b]HTTP/1.1 200 OK[/b][/color]\n[color=#8b949e]Content-Type: text/html[/color]\n\n[color=#f0f6fc]<html>\n  <h1>Welcome Home!</h1>\n</html>[/color]"
		},
		"header": "MODULE 1 — WEB BASICS",
		"slide_num": "2 / 10",
		"faq": [
			{"q": "When should I use GET vs POST?", "a": "Use GET to fetch/read a page, and POST when sending user data like login forms or comments."},
			{"q": "What does HTTP/1.1 mean at the end?", "a": "It specifies the HTTP protocol version the browser and server use to format the request."}
		],
		"reference": "Source: Django 6.1 Docs (Ch. 3.3.1, pp. 266-285) | MDN: https://developer.mozilla.org/en-US/docs/Web/HTTP/Methods"
	})
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Student", "text": "So it's like sending a letter and getting a reply?" },
			{ "name": "Professor Markup", "text": "Exactly. Except it happens in milliseconds." },
			{ "name": "Professor Markup", "text": "The most common request is called a [color=#f0c674]GET[/color] request." },
			{ "name": "Professor Markup", "text": "When you visit a page, your browser says: '[color=#f0c674]GET[/color] me this resource.'" },
			{ "name": "Student", "text": "So every time I open Google… that's a [color=#f0c674]GET[/color] request?" },
			{ "name": "Professor Markup", "text": "Every single time." },
			{ "name": "Professor Markup", "text": "There's also [color=#f0c674]POST[/color] — that's when you submit data. Like filling out a form or logging in." },
			{ "name": "Professor Markup", "text": "Remember this flow: [color=#f0c674]Client[/color] sends [color=#f0c674]Request[/color] → [color=#f0c674]Server[/color] processes → Server sends [color=#f0c674]Response[/color]." },
			{ "name": "Professor Markup", "text": "Now let's put that knowledge to the test!" }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.3).timeout

	await _run_slide_quick_check(
		"Which [b]HTTP method[/b] is used when you visit a [b]webpage URL[/b]?",
		["POST — submits form data", "GET — requests a page", "DELETE — removes a route"],
		1,
		"Visiting a URL sends a GET request."
	)

	await _transition_from_teaching_to_ide(skip_ide)
	
	# ─── Coding Challenge ─────────────────────────────────────────
	if skip_ide:
		return
	
	var ui = await _ensure_challenge_ui()
	var ch_data = _make_challenge(
		"markup_web_basics", "Write an HTTP Request", "http", "request.txt",
		["# Write the HTTP method to request a homepage", "# Format: METHOD /path/ HTTP/1.1"],
		["Write a [b]GET[/b] request for the [b]/home/[/b] path using [b]HTTP/1.1[/b]", "Why: HTTP GET is the fundamental method that all browsers use to retrieve web pages from servers."],
		"Type your request here...",
		["GET /home/ HTTP/1.1", "GET /home/ HTTP/1.1 "],
		"200 OK — Page loaded successfully!",
		"400 Bad Request — Check your HTTP method and path format!",
		[
			"The format is 'METHOD PATH PROTOCOL'.",
			"Choose the method used to retrieve a page and the homepage path shown in the task.",
			"Finish with the HTTP protocol version specified in the task."
		]
	)
	
	ch_data["project_tree"] = {"request.txt": "file", "index.html": "file", "style.css": "file", "layout.css": "file", "responsive.css": "file"}
	ui.load_challenge(ch_data)
	ui.lock_typing(true)
	if ui.has_method("is_intro_active") and ui.is_intro_active():
		await ui.intro_dismissed

	# ── Overflow Stack Spotlight Tutorial (first time only) ────────────
	var cd = get_node_or_null("/root/CharacterData")
	if cd and not cd.has_seen_overflow_stack_tutorial:
		var TUTORIAL_OVERLAY_SCRIPT = preload("res://Scripts/UI/tutorial_overlay.gd")
		var tut_overlay = CanvasLayer.new()
		tut_overlay.set_script(TUTORIAL_OVERLAY_SCRIPT)
		tut_overlay.layer = 150
		tut_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
		get_tree().current_scene.add_child(tut_overlay)
		await get_tree().process_frame

		var tut_steps = []

		# Spotlight Purpose Code button if it exists
		if ui.get("why_button") and is_instance_valid(ui.why_button) and ui.why_button.visible:
			tut_steps.append({
				"text": "This is the [color=#f0c674]📘 Purpose of Code[/color] button.\nClick it to understand [color=#f0c674]why[/color] you're learning this concept.",
				"highlight_node": ui.why_button,
				"tooltip_side": "right"
			})

		# Spotlight Overflow Stack button
		if ui.overflow_stack_button and ui.overflow_stack_button.visible:
			tut_steps.append({
				"text": "This is the [color=#f0c674]📚 OverflowStack[/color]!\nClick it when you need help with the challenge.",
				"highlight_node": ui.overflow_stack_button,
				"tooltip_side": "right"
			})
			tut_steps.append({
				"text": "Hints are revealed one at a time, starting with a gentle clue. Read the current hint, try the challenge, and reveal a stronger clue only if you still need it.",
				"highlight_node": ui.overflow_stack_button,
				"tooltip_side": "right"
			})

		if tut_steps.size() > 0:
			tut_overlay.start_tutorial(tut_steps)
			await tut_overlay.tutorial_finished
		tut_overlay.queue_free()
		cd.has_seen_overflow_stack_tutorial = true

	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor Markup", "text": "Use the format: [color=#f0c674]METHOD PATH PROTOCOL[/color]." },
			{ "name": "Professor Markup", "text": "Use [color=#f0c674]GET[/color] for the METHOD, and [color=#f0c674]/home/[/color] for the PATH." },
			{ "name": "Professor Markup", "text": "End it with the protocol [color=#f0c674]HTTP/1.1[/color]!" }
		])
		await dialogue_box.dialogue_finished
	
	ui.lock_typing(false)
	
	await _await_challenge_done(ui)
	_session_wrong_attempts += ui.get_attempts()
	_session_hints_used += ui.get_hints_used()
	
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor Markup", "text": "Well done! You just sent your first [color=#f0c674]HTTP request[/color]!" },
			{ "name": "Professor Markup", "text": "Every website you've ever visited started with exactly that." },
			{ "name": "Professor Markup", "text": "Now let's move on to what the server actually sends back…" }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.3).timeout

# ══════════════════════════════════════════════════════════════════════
#  MODULE 2 — HTML Documents
# ══════════════════════════════════════════════════════════════════════

func _play_module_2_html(skip_ide: bool):
	dialogue_box = _get_dialogue_box()
	_before_teaching_slides()
	
	_show_teaching_slide({
		"icon": "📄",
		"title": "HTML — The Skeleton",
		"subtitle": "Every website starts with structure",
		"bullets": [
			"HTML = [b]HyperText Markup Language[/b]",
			"It defines [b]what[/b] content is, not how it looks",
			"Think of it as the [b]skeleton[/b] of a webpage",
			"Without HTML, there is no website"
		],
		"header": "MODULE 2 — HTML DOCUMENTS",
		"slide_num": "3 / 10",
		"reference": "Source: Django 6.1 Docs (Ch. 2.5.3, pp. 47-48) | MDN: https://developer.mozilla.org/en-US/docs/Glossary/Semantics | W3Schools: https://www.w3schools.com/html/html5_semantic_elements.php"
	})
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor Markup", "text": "Now let me clarify something." },
			{ "name": "Professor Markup", "text": "You are not learning how to make websites look good." },
			{ "name": "Student", "text": "...then what are we learning?" },
			{ "name": "Professor Markup", "text": "You are learning how websites [color=#f0c674]exist[/color]." },
			{ "name": "Professor Markup", "text": "Underneath, every website is made of [color=#f0c674]HTML[/color]." },
			{ "name": "Professor Markup", "text": "If your site were a human, [color=#f0c674]HTML[/color] would be the [color=#f0c674]skeleton[/color]." },
			{ "name": "Student", "text": "So [color=#f0c674]HTML[/color] is like… the base layer?" }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.2).timeout
	
	_show_teaching_slide({
		"icon": "🏷️",
		"title": "Semantic Tags",
		"subtitle": "Tags carry meaning — not just appearance",
		"bullets": [
			"<h1>  =  a [b]heading[/b], not just 'big text'",
			"<p>   =  a [b]paragraph[/b], not just 'text'",
			"<a>   =  a [b]link[/b] to another page",
			"Good HTML → accessible, searchable, meaningful"
		],
		"code": "<body>\n  <h1>Hello</h1>\n  <p>World</p>\n</body>",
		"snippet_preview": {
			"lang": "index.html",
			"preview_title": "Browser Render",
			"theme": "light",
			"bbcode": "[color=#1f2937][font_size=22][b]Hello[/b][/font_size]\n[font_size=13]World[/font_size][/color]"
		},
		"header": "MODULE 2 — HTML DOCUMENTS",
		"slide_num": "4 / 10",
		"faq": [
			{"q": "Why not just use <div> for everything?", "a": "Screen readers, search engines, and browsers rely on semantic tags like <h1> and <p> to understand page structure."},
			{"q": "Can a page have multiple <h1> tags?", "a": "Technically yes, but best practice is one main <h1> per page for the primary title."}
		],
		"reference": "Source: Django 6.1 Docs (Ch. 2.5.3, pp. 47-48) | MDN: https://developer.mozilla.org/en-US/docs/Glossary/Semantics | W3Schools: https://www.w3schools.com/html/html5_semantic_elements.php"
	})
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor Markup", "text": "More than that. It is the [color=#f0c674]structure[/color]." },
			{ "name": "Professor Markup", "text": "[color=#f0c674]HTML[/color] is made of [color=#f0c674]tags[/color]. Tags tell the browser what each piece of content means." },
			{ "name": "Professor Markup", "text": "A [color=#f0c674]<h1>[/color] is not just big text. It is a [color=#f0c674]heading[/color]." },
			{ "name": "Professor Markup", "text": "A [color=#f0c674]<p>[/color] is not just text. It is a [color=#f0c674]paragraph[/color]." },
			{ "name": "Professor Markup", "text": "That's why we call them [color=#f0c674]semantic tags[/color]." },
			{ "name": "Professor Markup", "text": "If you ignore [color=#f0c674]semantics[/color]… you build websites that look fine… but are fundamentally broken." },
			{ "name": "Professor Markup", "text": "Now let's write some [color=#f0c674]HTML[/color]!" }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.3).timeout

	await _run_slide_fill_blank(
		"<body>\n  [ ____ ]Hello</h1>\n  <p>World</p>\n</body>",
		"<body>\n  <h1>Hello</h1>\n  <p>World</p>\n</body>",
		["<h1>", "<div>", "<span>"],
		0,
		"Goal: Mark 'Hello' as a [b]top-level heading[/b]."
	)

	await _transition_from_teaching_to_ide(skip_ide)
	
	# ─── Coding Challenge ─────────────────────────────────────────
	if skip_ide:
		return
	
	var ui = await _ensure_challenge_ui()
	var ch_data = _make_challenge(
		"markup_html", "Write HTML Tags", "html", "index.html",
		["<!DOCTYPE html>", "<html>", "<head><title>My Page</title></head>", "", "<!-- Add the body, heading, and paragraph tags below -->", "</html>"],
		["Add a [b]<body>[/b], a primary [b]<h1>[/b] containing [b]Hello[/b], and a [b]<p>[/b] containing [b]World[/b]", "Why: HTML provides the core structure of the web. Headings and paragraphs define the semantic meaning of the text."],
		"Type your HTML here...",
		[
			"<body><h1>Hello</h1><p>World</p></body>",
			"<body>\n<h1>Hello</h1>\n<p>World</p>\n</body>",
			"<body> <h1>Hello</h1> <p>World</p> </body>"
		],
		"✅ Page rendered: Hello (heading) + World (paragraph)",
		"SyntaxError: Missing or mismatched tags — check your angle brackets!",
		[
			"The body contains the visible page content and should wrap the requested elements.",
			"Use the semantic element for the page's primary heading and the element for supporting paragraph text.",
			"Keep the heading and paragraph inside the body, with the heading before the paragraph."
		]
	)
	
	ch_data["project_tree"] = {"request.txt": "file", "index.html": "file", "style.css": "file", "layout.css": "file", "responsive.css": "file"}
	ui.load_challenge(ch_data)
	ui.lock_typing(true)
	if ui.has_method("is_intro_active") and ui.is_intro_active():
		await ui.intro_dismissed
	
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor Markup", "text": "Use the format [color=#f0c674]<body><tag>Text</tag></body>[/color]." },
			{ "name": "Professor Markup", "text": "Add an [color=#f0c674]<h1>[/color] heading for 'Hello', and a [color=#f0c674]<p>[/color] paragraph for 'World'." },
			{ "name": "Professor Markup", "text": "Don't forget to close every tag!" }
		])
		await dialogue_box.dialogue_finished
	
	ui.lock_typing(false)
	
	await _await_challenge_done(ui)
	_session_wrong_attempts += ui.get_attempts()
	_session_hints_used += ui.get_hints_used()
	
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor Markup", "text": "Excellent! You just wrote a complete [color=#f0c674]HTML document[/color]." },
			{ "name": "Professor Markup", "text": "The browser now knows what to display and what it means." },
			{ "name": "Professor Markup", "text": "But it looks ugly, right? That's where [color=#f0c674]CSS[/color] comes in…" }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.3).timeout

# ══════════════════════════════════════════════════════════════════════
#  MODULE 3 — CSS Basics
# ══════════════════════════════════════════════════════════════════════

func _play_module_3_css(skip_ide: bool):
	dialogue_box = _get_dialogue_box()
	_before_teaching_slides()
	
	_show_teaching_slide({
		"icon": "🎨",
		"title": "CSS & The Box Model",
		"subtitle": "Everything on the web is a box",
		"bullets": [
			"CSS = [b]Cascading Style Sheets[/b]",
			"Controls [b]layout[/b], [b]colors[/b], [b]spacing[/b], [b]fonts[/b]",
			"Every element is a [b]box[/b] with 4 layers",
			"Content → Padding → Border → Margin"
		],
		"header": "MODULE 3 — CSS BASICS",
		"slide_num": "5 / 10",
		"reference": "Source: Django 6.1 Docs (Ch. 2.5.3, pp. 47-48) | MDN: https://developer.mozilla.org/en-US/docs/Glossary/Semantics | W3Schools: https://www.w3schools.com/html/html5_semantic_elements.php"
	})
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor Markup", "text": "Now that we have structure… we fix the ugliness." },
			{ "name": "Student", "text": "Finally!" },
			{ "name": "Professor Markup", "text": "That ugliness was intentional. It forced you to focus on [color=#f0c674]structure[/color] first." },
			{ "name": "Professor Markup", "text": "[color=#f0c674]CSS[/color] controls [color=#f0c674]layout[/color], [color=#f0c674]spacing[/color], and [color=#f0c674]visual hierarchy[/color]." },
			{ "name": "Professor Markup", "text": "Repeat after me. Everything… is a [color=#f0c674]box[/color]." },
			{ "name": "Student", "text": "...everything is a [color=#f0c674]box[/color]." }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.2).timeout
	
	_show_teaching_slide({
		"icon": "📦",
		"title": "Inside vs Outside",
		"subtitle": "Padding lives inside — Margin lives outside",
		"bullets": [
			"[b]padding[/b]: space between content and border",
			"[b]margin[/b]: space between the box and neighbors",
			"[b]border[/b]: the visible edge of the box"
		],
		"code": ".box {\n  margin: 20px;   /* outside */\n  padding: 10px;  /* inside */\n}",
		"snippet_preview": {
			"lang": "style.css",
			"preview_title": "Box Model Preview",
			"theme": "dark",
			"bbcode": "[color=#f59e0b]┌── Margin: 20px (outside) ──┐[/color]\n[color=#60a5fa]│ ┌─ Padding: 10px (inside) ─┐ │[/color]\n[color=#7ee787]│ │   [   Content Box   ]    │ │[/color]\n[color=#60a5fa]│ └──────────────────────────┘ │[/color]\n[color=#f59e0b]└──────────────────────────────┘[/color]"
		},
		"header": "MODULE 3 — CSS BASICS",
		"slide_num": "6 / 10",
		"faq": [
			{"q": "Which one pushes neighboring elements away?", "a": "Margin! Margin is outside the border, so it creates space between separate boxes."},
			{"q": "Does background color show inside padding?", "a": "Yes! Background color fills content + padding, while margin stays transparent."}
		],
		"reference": "Source: Django 6.1 Docs (Ch. 2.5.3, pp. 47-48) | MDN: https://developer.mozilla.org/en-US/docs/Glossary/Semantics | W3Schools: https://www.w3schools.com/html/html5_semantic_elements.php"
	})
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor Markup", "text": "Yes. Even images. Even buttons. Everything." },
			{ "name": "Professor Markup", "text": "Each box has layers: [color=#f0c674]Content[/color] → [color=#f0c674]Padding[/color] → [color=#f0c674]Border[/color] → [color=#f0c674]Margin[/color]" },
			{ "name": "Professor Markup", "text": "[color=#f0c674]Padding[/color] is inside the box. [color=#f0c674]Margin[/color] is outside the box." },
			{ "name": "Professor Markup", "text": "Let's try styling a box!" }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.3).timeout

	await _run_slide_quick_check(
		"In the CSS Box Model, which property adds space INSIDE the border?",
		["margin", "padding", "outline"],
		1,
		"Padding creates space inside the border around content."
	)

	await _transition_from_teaching_to_ide(skip_ide)
	
	# ─── Coding Challenge ─────────────────────────────────────────
	if skip_ide:
		return
	
	var ui = await _ensure_challenge_ui()
	var ch_data = _make_challenge(
		"markup_css", "Style a Box", "css", "style.css",
		["/* Style the div to have proper spacing */", ".box {", "", "    /* Add margin and padding below */", "", "}"],
		["Set the box's outer spacing to [b]20px[/b] and inner spacing to [b]10px[/b]", "Why: CSS controls visual layout. The Box Model (margins and padding) determines how elements are spaced."],
		"Type your CSS here...",
		[
			"margin: 20px;\n    padding: 10px;",
			"margin: 20px; padding: 10px;",
			"margin:20px;padding:10px;",
			"margin: 20px;\npadding: 10px;"
		],
		"✅ Box styled — margin: 20px, padding: 10px applied!",
		"Error: Invalid CSS property — check your syntax (property: value;)",
		[
			"CSS declarations use a property, a value, and a terminating semicolon.",
			"Choose the property for space outside the border and the property for space inside it.",
			"Apply each spacing value from the Steps and end both declarations with semicolons."
		]
	)
	
	ch_data["project_tree"] = {"request.txt": "file", "index.html": "file", "style.css": "file", "layout.css": "file", "responsive.css": "file"}
	ui.load_challenge(ch_data)
	ui.lock_typing(true)
	if ui.has_method("is_intro_active") and ui.is_intro_active():
		await ui.intro_dismissed
	
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor Markup", "text": "Use the format [color=#f0c674]property: value;[/color] inside the box." },
			{ "name": "Professor Markup", "text": "Set margin to [color=#f0c674]20px[/color] and padding to [color=#f0c674]10px[/color]." },
			{ "name": "Professor Markup", "text": "Remember: [color=#f0c674]margin[/color] is outside, [color=#f0c674]padding[/color] is inside." }
		])
		await dialogue_box.dialogue_finished
	
	ui.lock_typing(false)
	
	await _await_challenge_done(ui)
	_session_wrong_attempts += ui.get_attempts()
	_session_hints_used += ui.get_hints_used()
	
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor Markup", "text": "Well done! You just controlled the [color=#f0c674]spacing[/color] of a box." },
			{ "name": "Professor Markup", "text": "Now you know the building block of all [color=#f0c674]CSS layouts[/color]." },
			{ "name": "Professor Markup", "text": "But individual boxes aren't enough. We need to [color=#f0c674]arrange[/color] them…" }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.3).timeout

# ══════════════════════════════════════════════════════════════════════
#  MODULE 4 — Flexbox
# ══════════════════════════════════════════════════════════════════════

func _play_module_4_flexbox(skip_ide: bool):
	dialogue_box = _get_dialogue_box()
	_before_teaching_slides()
	
	_show_teaching_slide({
		"icon": "↔️",
		"title": "Flexbox Layouts",
		"subtitle": "Modern CSS layout made simple",
		"bullets": [
			"Before Flexbox: floats, hacks, pain",
			"[b]display: flex[/b] → turns a container into a flex container",
			"Items flow in one direction: [b]row[/b] or [b]column[/b]",
			"Easy alignment and spacing"
		],
		"header": "MODULE 4 — FLEXBOX",
		"slide_num": "7 / 10",
		"reference": "Source: Django 6.1 Docs (Ch. 2.8.1 & 5.6.10, pp. 64-65, 958) | MDN: https://developer.mozilla.org/en-US/docs/Web/CSS | W3Schools: https://www.w3schools.com/css/"
	})
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor Markup", "text": "Before modern CSS… developers suffered." },
			{ "name": "Student", "text": "That sounds dramatic." },
			{ "name": "Professor Markup", "text": "It is accurate. They used hacks. [color=#f0c674]Floats[/color]. Tables. Chaos." },
			{ "name": "Professor Markup", "text": "[color=#f0c674]Flexbox[/color] fixes that. It gives you control." },
			{ "name": "Professor Markup", "text": "It works in one direction: [color=#f0c674]Row[/color]… or [color=#f0c674]column[/color]." },
			{ "name": "Professor Markup", "text": "You define a [color=#f0c674]container[/color]… and everything inside becomes a [color=#f0c674]flex item[/color]." }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.2).timeout
	
	_show_teaching_slide({
		"icon": "◎",
		"title": "Centering & Alignment",
		"subtitle": "Finally — centering things that just works",
		"bullets": [
			"[b]justify-content[/b]: aligns items along the main axis",
			"[b]align-items[/b]: aligns items along the cross axis",
			"center, space-between, space-around, flex-start, flex-end"
		],
		"code": ".container {\n  display: flex;\n  justify-content: center;\n}",
		"snippet_preview": {
			"lang": "layout.css",
			"preview_title": "Flexbox Render",
			"theme": "light",
			"bbcode": "[center][color=#4b5563]flex container (justify-content: center)[/color]\n\n[color=#1d4ed8][b][ Box 1 ][/b][/color]   [color=#1d4ed8][b][ Box 2 ][/b][/color]   [color=#1d4ed8][b][ Box 3 ][/b][/color][/center]"
		},
		"header": "MODULE 4 — FLEXBOX",
		"slide_num": "8 / 10",
		"faq": [
			{"q": "How do I center vertically too?", "a": "Add align-items: center; alongside justify-content: center; on the flex container."},
			{"q": "Do I put display: flex on the parent or child?", "a": "Always on the parent container — its direct children automatically become flex items."}
		],
		"reference": "Source: Django 6.1 Docs (Ch. 2.8.1 & 5.6.10, pp. 64-65, 958) | MDN: https://developer.mozilla.org/en-US/docs/Web/CSS | W3Schools: https://www.w3schools.com/css/"
	})
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Student", "text": "What if I want things centered?" },
			{ "name": "Professor Markup", "text": "You use [color=#f0c674]alignment properties[/color]. And for once… they actually make sense." },
			{ "name": "Professor Markup", "text": "Let me show you!" }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.3).timeout

	await _run_slide_fill_blank(
		".container {\n  display: flex;\n  justify-content: [ ____ ];\n}",
		".container {\n  display: flex;\n  justify-content: center;\n}",
		["center", "block", "inline"],
		0,
		"Goal: Center items horizontally in the flex container"
	)

	await _transition_from_teaching_to_ide(skip_ide)
	
	# ─── Coding Challenge ─────────────────────────────────────────
	if skip_ide:
		return
	
	var ui = await _ensure_challenge_ui()
	var ch_data = _make_challenge(
		"markup_flexbox", "Center with Flexbox", "css", "layout.css",
		["/* Center the items in this container */", ".container {", "", "    /* Make this a flex container and center items */", "", "}"],
		["Enable a [b]flex[/b] layout and center its items along the [b]main axis[/b]", "Why: Flexbox is a modern CSS layout module that allows you to easily align and distribute elements dynamically."],
		"Type your CSS here...",
		[
			"display: flex;\n    justify-content: center;",
			"display: flex; justify-content: center;",
			"display:flex;justify-content:center;",
			"display: flex;\njustify-content: center;"
		],
		"✅ Items are now centered using Flexbox!",
		"Error: Invalid layout — make sure you use display: flex first!",
		[
			"The container needs one declaration to enable Flexbox and another to align items on its main axis.",
			"Set the container display mode to the Flexbox layout.",
			"Choose the main-axis alignment value that places the items in the middle."
		]
	)
	
	ch_data["project_tree"] = {"request.txt": "file", "index.html": "file", "style.css": "file", "layout.css": "file", "responsive.css": "file"}
	ui.load_challenge(ch_data)
	ui.lock_typing(true)
	if ui.has_method("is_intro_active") and ui.is_intro_active():
		await ui.intro_dismissed
	
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor Markup", "text": "Use the format [color=#f0c674]property: value;[/color]." },
			{ "name": "Professor Markup", "text": "Set [color=#f0c674]display: flex;[/color] and [color=#f0c674]justify-content: center;[/color]." },
			{ "name": "Professor Markup", "text": "Two lines. That's all it takes to center things properly!" }
		])
		await dialogue_box.dialogue_finished
	
	ui.lock_typing(false)
	
	await _await_challenge_done(ui)
	_session_wrong_attempts += ui.get_attempts()
	_session_hints_used += ui.get_hints_used()
	
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor Markup", "text": "Beautiful! Items are perfectly centered." },
			{ "name": "Professor Markup", "text": "[color=#f0c674]Flexbox[/color] is one of the most powerful tools in modern CSS." },
			{ "name": "Professor Markup", "text": "One more topic and we'll wrap up this semester…" }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.3).timeout

# ══════════════════════════════════════════════════════════════════════
#  MODULE 5 — Responsiveness
# ══════════════════════════════════════════════════════════════════════

func _play_module_5_responsiveness(skip_ide: bool):
	dialogue_box = _get_dialogue_box()
	_before_teaching_slides()
	
	_show_teaching_slide({
		"icon": "📱",
		"title": "Responsive Design",
		"subtitle": "One website — every screen size",
		"bullets": [
			"Websites must work on [b]desktop[/b], [b]tablet[/b], and [b]phone[/b]",
			"A fixed layout will [b]break[/b] on small screens",
			"Responsive design [b]adapts[/b] the layout automatically",
			"The tool for this: [b]media queries[/b]"
		],
		"header": "MODULE 5 — RESPONSIVENESS",
		"slide_num": "9 / 10",
		"reference": "Source: Django 6.1 Docs (Ch. 2.8.1 & 5.6.10, pp. 64-65, 958) | MDN: https://developer.mozilla.org/en-US/docs/Web/CSS | W3Schools: https://www.w3schools.com/css/"
	})
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor Markup", "text": "Your site works on your laptop. Now open it on a [color=#f0c674]phone[/color]." },
			{ "name": "Student", "text": "...it's broken." },
			{ "name": "Professor Markup", "text": "Correct." },
			{ "name": "Student", "text": "So how do we fix that?" }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.2).timeout
	
	_show_teaching_slide({
		"icon": "📐",
		"title": "Media Queries",
		"subtitle": "Tell the browser: 'If the screen is small… change the layout'",
		"bullets": [
			"[b]@media[/b] lets you write conditional CSS",
			"Target specific screen widths (breakpoints)",
			"Good websites [b]adapt[/b] — bad websites [b]break[/b]"
		],
		"code": "@media (max-width: 600px) {\n  .container {\n    flex-direction: column;\n  }\n}",
		"snippet_preview": {
			"lang": "responsive.css",
			"preview_title": "Mobile (<=600px)",
			"theme": "light",
			"bbcode": "[center][color=#4b5563]Viewport <= 600px (column)[/color]\n[color=#1d4ed8][b][   Item 1   ][/b][/color]\n[color=#1d4ed8][b][   Item 2   ][/b][/color]\n[color=#1d4ed8][b][   Item 3   ][/b][/color][/center]"
		},
		"header": "MODULE 5 — RESPONSIVENESS",
		"slide_num": "10 / 10",
		"faq": [
			{"q": "What is a breakpoint?", "a": "A screen width threshold like 600px or 768px where your CSS switches layout rules for mobile vs desktop."},
			{"q": "Does @media affect desktop screens?", "a": "With max-width: 600px, those rules only apply when the viewport is 600px wide or narrower."}
		],
		"reference": "Source: Django 6.1 Docs (Ch. 2.8.1 & 5.6.10, pp. 64-65, 958) | MDN: https://developer.mozilla.org/en-US/docs/Web/CSS | W3Schools: https://www.w3schools.com/css/"
	})
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor Markup", "text": "With [color=#f0c674]media queries[/color]." },
			{ "name": "Professor Markup", "text": "You tell the browser: 'If the screen is small… change the layout.'" },
			{ "name": "Professor Markup", "text": "You design one system that [color=#f0c674]adapts[/color]. Good websites adjust automatically." },
			{ "name": "Professor Markup", "text": "Bad websites don't." },
			{ "name": "Professor Markup", "text": "Let's write your first [color=#f0c674]media query[/color]!" }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.3).timeout

	await _run_slide_quick_check(
		"Which CSS rule adapts a layout for screens 600px wide or smaller?",
		["@media (max-width: 600px)", "@import (width <= 600px)", "@screen (min-size: 600px)"],
		0,
		"@media (max-width: 600px) targets narrow screens."
	)

	await _transition_from_teaching_to_ide(skip_ide)
	
	# ─── Coding Challenge ─────────────────────────────────────────
	if skip_ide:
		return
	
	var ui = await _ensure_challenge_ui()
	var ch_data = _make_challenge(
		"markup_responsive", "Write a Media Query", "css", "responsive.css",
		["/* Make the layout responsive for small screens */", "", "/* Write a media query for screens 600px or smaller */"],
		["Write a media query for screens with a maximum width of [b]600px[/b]", "Why: Media queries allow your website to adapt its CSS responsively so it looks good on both phones and desktops."],
		"Type your CSS here...",
		[
			"@media (max-width: 600px) { }",
			"@media (max-width: 600px) {\n}",
			"@media (max-width: 600px) {}",
			"@media(max-width: 600px) { }",
			"@media(max-width:600px){ }",
			"@media (max-width: 600px) {\n\n}"
		],
		"✅ Media query active — layout adapts for small screens!",
		"Error: Invalid media query syntax — check your @media rule!",
		[
			"A media rule targets a viewport size using a width condition.",
			"Because the rule should cover 600px and narrower, use a maximum-width condition.",
			"Keep the 600px breakpoint and a valid rule block in the stylesheet."
		]
	)
	
	ch_data["project_tree"] = {"request.txt": "file", "index.html": "file", "style.css": "file", "layout.css": "file", "responsive.css": "file"}
	ui.load_challenge(ch_data)
	ui.lock_typing(true)
	if ui.has_method("is_intro_active") and ui.is_intro_active():
		await ui.intro_dismissed
	
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor Markup", "text": "Use the format [color=#f0c674]@media (condition) {}[/color]." },
			{ "name": "Professor Markup", "text": "Set the condition to [color=#f0c674]max-width: 600px[/color]." },
			{ "name": "Professor Markup", "text": "This is how every [color=#f0c674]responsive[/color] website works!" }
		])
		await dialogue_box.dialogue_finished
	
	ui.lock_typing(false)
	
	await _await_challenge_done(ui)
	_session_wrong_attempts += ui.get_attempts()
	_session_hints_used += ui.get_hints_used()
	
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor Markup", "text": "Fantastic! You've written your first [color=#f0c674]media query[/color]!" },
			{ "name": "Professor Markup", "text": "Your layouts will now [color=#f0c674]adapt[/color] to any screen size." },
			{ "name": "Professor Markup", "text": "And with that… we've covered all the fundamentals!" }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.3).timeout

# ══════════════════════════════════════════════════════════════════════
#  HELPERS
# ══════════════════════════════════════════════════════════════════════

func _evaluate_and_finalize_grade() -> String:
	var raw = GradeCalculator.compute_grade(_session_wrong_attempts, _session_hints_used, deduction_wrong_attempt, deduction_hint_used)
	
	if is_learning_mode:
		character_data.update_learning_mode_grade("markup", raw)
		await _autosave_progress()
		if dialogue_box:
			dialogue_box.start([
				{ "name": "Professor Markup", "text": "Learning mode session complete. Grade is %s." % GradeCalculator.grade_to_label(raw) }
			])
			await dialogue_box.dialogue_finished
		return "learning"
	character_data.ch2_y1s1_final_grade = raw
	
	print("--- DEBUG NORMAL GRADE EVALUATION ---")
	print("Wrong Attempts: ", _session_wrong_attempts, " | Hints Used: ", _session_hints_used)
	print("Raw Computed Grade: ", raw, " (", GradeCalculator.grade_to_label(raw), ")")
	print("-------------------------------------")
	
	dialogue_box = _get_dialogue_box()
	
	if GradeCalculator.is_passing(raw):
		if dialogue_box:
			_show_dialogue_with_log(dialogue_box, [
				{ "name": "Professor Markup", "text": "I've tallied your scores. You got a %s. You passed!" % GradeCalculator.grade_to_label(raw) }
			])
			await dialogue_box.dialogue_finished
		character_data.ch2_y1s1_teaching_done = true
		await _autosave_progress()
		return "pass"
		
	elif GradeCalculator.is_inc(raw):
		if dialogue_box:
			_show_dialogue_with_log(dialogue_box, [
				{ "name": "Professor Markup", "text": "Your grade is... 4.0 (INC)." },
				{ "name": "Professor Markup", "text": "This means you didn't quite make the cut. However, you can take a removal exam." }
			])
			await dialogue_box.dialogue_finished
			
		var passed = await _launch_removal_exam()
		if passed:
			character_data.ch2_y1s1_final_grade = 3.0
			character_data.ch2_y1s1_removal_passed = true
			if dialogue_box:
				_show_dialogue_with_log(dialogue_box, [
					{ "name": "Professor Markup", "text": "You passed the removal exam! Your final grade is 3.0." }
				])
				await dialogue_box.dialogue_finished
			character_data.ch2_y1s1_teaching_done = true
			await _autosave_progress()
			return "inc_pass"
		else:
			character_data.ch2_y1s1_final_grade = 5.0
			character_data.ch2_y1s1_removal_passed = false
			character_data.ch2_y1s1_retake_count += 1
			character_data.ch2_y1s1_current_module = 0
			if dialogue_box:
				_show_dialogue_with_log(dialogue_box, [
					{ "name": "Professor Markup", "text": "You failed the removal exam. Your final grade is 5.0." },
					{ "name": "Professor Markup", "text": "You'll have to retake my class." }
				])
				await dialogue_box.dialogue_finished
			# Ensure IDE resources and states are cleared
			await _autosave_progress()
			return "inc_fail"
			
	else:
		character_data.ch2_y1s1_final_grade = 5.0
		character_data.ch2_y1s1_retake_count += 1
		character_data.ch2_y1s1_current_module = 0
		if dialogue_box:
			_show_dialogue_with_log(dialogue_box, [
				{ "name": "Professor Markup", "text": "Your score was too low. Your final grade is 5.0 (FAILED)." },
				{ "name": "Professor Markup", "text": "You will have to completely retake this module." }
			])
			await dialogue_box.dialogue_finished
		await _autosave_progress()
		return "fail"

func _launch_removal_exam() -> bool:
	var canvas = CanvasLayer.new()
	canvas.layer = 75
	get_tree().current_scene.add_child(canvas)
	
	var quiz = REMOVAL_QUIZ_SCENE.instantiate()
	quiz.all_questions = _removal_questions
	quiz.quiz_count = 5
	quiz.pass_score = removal_pass_score
	canvas.add_child(quiz)
	
	var score = await quiz.quiz_completed
	var passed = score >= removal_pass_score
	
	print("--- DEBUG REMOVAL EXAM ---")
	print("Removal Exam Score: ", score, "/", quiz.quiz_count)
	print("Removal Exam Passed? ", passed)
	print("--------------------------")
	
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
const CHALLENGE_SOURCES := {
	"markup_web_basics": "MDN Web Docs (Overview of HTTP) | https://developer.mozilla.org/en-US/docs/Web/HTTP/Overview",
	"markup_html": "W3Schools HTML Tutorial | https://www.w3schools.com/html/",
	"markup_css": "W3Schools CSS Box Model | https://www.w3schools.com/css/css_boxmodel.asp",
	"markup_flexbox": "W3Schools CSS Flexbox | https://www.w3schools.com/css/css3_flexbox.asp",
	"markup_responsive": "W3Schools CSS Media Queries | https://www.w3schools.com/css/css3_mediaqueries.asp"
}

const GUIDED_CHALLENGE_STEPS := {
	"markup_web_basics": [{"id":"request", "title":"Build the request line", "description":"Write a request line that retrieves /home/ with the GET method and uses HTTP/1.1.", "trigger":"code_contains", "validator_value":"^\\s*GET\\s+/home/\\s+HTTP/1\\.1\\s*$", "hints":["A request line has three parts: method, path, and protocol version.", "Choose the method used to retrieve a page, then use the homepage route.", "The route is /home/ and the protocol version is HTTP/1.1."]}],
	"markup_html": [{"id":"body", "title":"Add the page body", "description":"Place the page content inside the document body.", "trigger":"code_contains", "validator_value":"<body>[\\s\\S]*</body>", "hints":["The body contains the content visitors see.", "Add an opening and closing body tag around the content.", "Keep both requested text elements between those body tags."]}, {"id":"heading", "title":"Create the main heading", "description":"Mark [b]Hello[/b] as the page's primary heading.", "trigger":"code_contains", "validator_value":"<h1>\\s*Hello\\s*</h1>", "hints":["Use a heading element for the most important title.", "HTML heading levels run from h1 through h6.", "Use the primary heading level and place Hello between its tags."]}, {"id":"paragraph", "title":"Add the supporting text", "description":"Display [b]World[/b] as a paragraph below the heading.", "trigger":"code_contains", "validator_value":"<p>\\s*World\\s*</p>", "hints":["Use a paragraph element for regular text.", "Place the supporting text in a p element.", "The paragraph's visible text should be World."]}],
	"markup_css": [{"id":"margin", "title":"Set outer spacing", "description":"Give the box [b]20px[/b] of space outside its border.", "trigger":"code_contains", "validator_value":"margin\\s*:\\s*20px\\s*;", "hints":["The box model separates space outside and inside an element.", "The outside spacing property is margin.", "Set the requested outside spacing to 20 pixels and end the declaration with a semicolon."]}, {"id":"padding", "title":"Set inner spacing", "description":"Give the box [b]10px[/b] of space between its content and border.", "trigger":"code_contains", "validator_value":"padding\\s*:\\s*10px\\s*;", "hints":["Think about which spacing belongs inside the border.", "The inner spacing property is padding.", "Set the requested inner spacing to 10 pixels and end the declaration with a semicolon."]}],
	"markup_flexbox": [{"id":"display", "title":"Enable flexible layout", "description":"Turn the container into a flex layout.", "trigger":"code_contains", "validator_value":"display\\s*:\\s*flex\\s*;", "hints":["Flexbox is enabled on the parent container.", "Look for the CSS display property.", "Set display to the layout mode named flex."]}, {"id":"align", "title":"Center along the main axis", "description":"Place the items in the center of the container along its main axis.", "trigger":"code_contains", "validator_value":"justify-content\\s*:\\s*center\\s*;", "hints":["Flexbox has a property for distributing items along its main axis.", "Use the property that begins with justify-.", "Choose the value that places the items in the middle."]}],
	"markup_responsive": [{"id":"media", "title":"Target small screens", "description":"Create a media query that applies when the viewport is 600px wide or narrower.", "trigger":"code_contains", "validator_value":"@media\\s*\\(\\s*max-width\\s*:\\s*600px\\s*\\)\\s*\\{", "hints":["A media query starts with @media and a condition in parentheses.", "Use the max-width condition so the rule applies below a threshold.", "The requested threshold is 600px; include the braces for the rule block."]}]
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
		"timed": false,
		"is_professor_markup": true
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
	# Below dialogue_box (layer 10) so lines show on top of slides; same as ch1_internet_cafe_controller.
	_teaching_canvas.layer = 5
	_teaching_canvas.name = "ProfMarkupTeachingCanvas"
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
			{ "name": "Professor Markup", "text": "Quick check on this snippet — pick the missing keyword chip to complete it!" }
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
			{ "name": "Professor Markup", "text": "Before we jump into coding, let's do a quick check on what we just covered!" }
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
			# Wire glossary clicks — disconnect first to avoid duplicate connections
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
		var name_color = "#a3c4f3" if speaker == "Professor Markup" else "#c8e6c9"
		if challenge_active and (
			text.find("\n") != -1
			or text.find("<") != -1
			or text.find(">") != -1
			or text.find("{") != -1
			or text.find("}") != -1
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
# Called when a student clicks a [url=term]word[/url] on a teaching slide bullet.

func _on_slide_glossary_clicked(meta) -> void:
	var term = str(meta).strip_edges().to_lower()
	var popup = GLOSSARY_POPUP_SCENE.new()
	# Add to root so layer=100 puts it above slides (50) and dialogue (60)
	get_tree().root.add_child(popup)
	popup.show_definition(term)

# ─── Post-Thesis OJT Dialogue ───────────────────────────────────────────────

func _show_ojt_dialogue() -> void:
	if not dialogue_box:
		dialogue_box = _get_dialogue_box()
	if not dialogue_box:
		return

	if player:
		player.can_move = false

	# ── College ending: thesis celebration + faculty send-off ────────────────
	# This scene bridges directly into the office intro (job hunt / arrival).
	# CUT_01 (office ground floor) starts AFTER this send-off, not before it.
	dialogue_box.start([
		{ "name": "Professor Markup", "text": "..." },
		{ "name": "Professor Markup", "text": "Take a breath." },
		{ "name": "Professor Markup", "text": "The panel just signed the final defense sheet. You passed." },
		{ "name": "Student", "text": "I... I can't believe it, sir. Four months of debugging that model... it feels surreal." },
		{ "name": "Professor Markup", "text": "It is a milestone. Be proud of it. But the hardest part starts now." },
		{ "name": "Student", "text": "The OJT requirement?" },
		{ "name": "Professor Markup", "text": "In here is your official endorsement letter and your 300-hour checklist." },
		{ "name": "Professor Markup", "text": "In this faculty room, if your code threw an unhandled exception, we deducted five points and gave you partial credit." },
		{ "name": "Professor Markup", "text": "Out there, in the tech district — no one curves your grade." },
		{ "name": "Professor Markup", "text": "If your backend leaks student records, real families get compromised. If your database crashes on exam day, thousands of students suffer." },
		{ "name": "Professor Markup", "text": "I've seen top-of-the-class students get fired in their first week because they were too proud to ask questions." },
		{ "name": "Professor Markup", "text": "And I've seen average students get hired because they knew how to listen, admit mistakes, and read the documentation." },
		{ "name": "Student", "text": "I'll remember that, sir. I won't let you down." },
		{ "name": "Professor Markup", "text": "Good." },
		{ "name": "Professor Markup", "text": "But before you go — make sure you don't have anything else to do here." },
		{ "name": "Professor Markup", "text": "Talk to your friends, revisit your lessons, explore the campus…" },
		{ "name": "Professor Markup", "text": "Once you start your OJT, there's no coming back for a while." },
		{ "name": "Professor Markup", "text": "After you finish, come back to me. I'll be waiting." },
		{ "name": "Professor Markup", "text": "And then — [color=#f0c674]graduation[/color]." },
		{
			"name": "Professor Markup",
			"text": "So — are you ready to find a company that will challenge you?",
			"choices": ["Yes, let's go!", "Not yet, I want to explore more"]
		}
	])
	dialogue_box.choice_selected.connect(_on_ojt_choice_markup, CONNECT_ONE_SHOT)

func _on_ojt_choice_markup(choice_index: int) -> void:
	if not dialogue_box:
		dialogue_box = _get_dialogue_box()

	if choice_index == 0:
		# Yes — go to OJT
		if dialogue_box:
			dialogue_box.start([
				{ "name": "Professor Markup", "text": "Go. Find a company that will challenge you." },
				{ "name": "Professor Markup", "text": "Go make our department proud." },
			])
			await dialogue_box.dialogue_finished

		# Fade transition to Ch3
		var scene_transition = get_node_or_null("/root/SceneTransition")
		if scene_transition:
			scene_transition.transition_to_scene(
				"res://Scenes/Ch3/main_office_3_floor_map.tscn",
				Vector2(610.0, 571.0),
				"none"
			)
	else:
		# No — stay and explore
		if dialogue_box:
			dialogue_box.start([
				{ "name": "Professor Markup", "text": "Take your time." },
				{ "name": "Professor Markup", "text": "When you're ready, talk to me again." },
				{ "name": "Professor Markup", "text": "I'll be here." }
			])
			await dialogue_box.dialogue_finished

		# Unfreeze player
		if player:
			player.can_move = true
			player.can_interact = true
			player.set_physics_process(true)
			player.block_ui_input = false
