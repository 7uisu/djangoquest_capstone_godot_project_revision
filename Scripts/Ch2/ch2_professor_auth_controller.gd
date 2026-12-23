# ch2_professor_auth_controller.gd — Year 3 Semester 2 Professor Controller
# Manages the teach-code-teach-code flow for Professor Auth (Authentication & CRUD)
# Wired to NPCFemaleCollegeProf02 via college_map_manager.gd
#
# Flow:
#   Player interacts with NPCFemaleCollegeProf02 → gate check (Y1S1+Y1S2+Y2S1+Y2S2+Y3S1 required) →
#   lecture prompt → 2 modules of (Teaching slides + dialogue) then IDE coding
#   challenges → Mark ch2_y3s2_teaching_done = true
#
# Year 3, Semester 2 Modules:
#   Module 1 — Authentication (Login systems, authenticate())
#   Module 2 — Full CRUD & Permissions (Ownership logic)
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
	[{ "name": "Professor Auth", "text": "Your authentication module failed. We go again." }],
	[
		{ "name": "Professor Auth", "text": "Another failure. You're leaving security holes." },
		{ "name": "Professor Auth", "text": "Focus carefully this time." }
	],
	[
		{ "name": "Professor Auth", "text": "Without security, your entire system means nothing." },
		{ "name": "Professor Auth", "text": "Let's secure this app once more." }
	]
]

# ── Interaction Handler ───────────────────────────────────────────────

func _on_professor_interacted():
	print("ProfAuthController: _on_professor_interacted() called!")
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
	if character_data and character_data.get("ch2_y3s2_inc_triggered"):
		_cutscene_running = true
		if player:
			player.can_move = false
			player.can_interact = false
		if dialogue_box:
			dialogue_box.start([
				{ "name": "Professor Auth", "text": "You still have an INC (4.0) unresolved." },
				{ "name": "Professor Auth", "text": "Take the removal exam now." }
			])
			await dialogue_box.dialogue_finished
			
		var passed = await _launch_removal_exam()
		if passed:
			character_data.ch2_y3s2_removal_passed = true
			character_data.ch2_y3s2_teaching_done = true
			character_data.ch2_y3s2_teaching_done_at = Time.get_datetime_string_from_system()
			character_data.ch2_y3s2_inc_triggered = false
			character_data.ch2_y3s2_final_grade = 3.0
			_dispatch_rewards()
			
			if dialogue_box:
				dialogue_box.start([
					{ "name": "Professor Auth", "text": "You passed. Grade finalized at [color=#f0c674]3.0[/color]." },
					{ "name": "Professor Auth", "text": "Do not let unauthorized users access my class again." }
				])
				await dialogue_box.dialogue_finished
		else:
			character_data.ch2_y3s2_removal_passed = false
			character_data.ch2_y3s2_teaching_done = false
			character_data.ch2_y3s2_inc_triggered = false
			character_data.ch2_y3s2_retake_count += 1
			character_data.ch2_y3s2_current_module = 0
			character_data.ch2_y3s2_final_grade = 5.0
			
			if dialogue_box:
				dialogue_box.start([
					{ "name": "Professor Auth", "text": "You failed the removal exam. Grade is [color=#f0c674]5.0[/color]." },
					{ "name": "Professor Auth", "text": "You must retake my class from the beginning." }
				])
				await dialogue_box.dialogue_finished
		
		if player:
			player.can_move = true
			player.can_interact = true
		_cutscene_running = false
		return

	# ── Retake dialogue ───────────────────────────────────────────
	if dialogue_box and character_data:
		var retake_count = character_data.get("ch2_y3s2_retake_count")
		if retake_count and retake_count > 0:
			var dialogue_index = min(retake_count, retake_dialogues.size() - 1)
			if dialogue_index >= 0 and dialogue_index < retake_dialogues.size():
				var dialogue_lines = retake_dialogues[dialogue_index]
				if dialogue_lines.size() > 0:
					dialogue_box.start(dialogue_lines)
					await dialogue_box.dialogue_finished
	
	# ── Gate: Must complete Y1S1, Y1S2, Y2S1, Y2S2, AND Y3S1 first ──
	var has_markup = character_data and character_data.ch2_y1s1_teaching_done
	var has_syntax = character_data and character_data.ch2_y1s2_teaching_done
	var has_view   = character_data and character_data.ch2_y2s1_teaching_done
	var has_query  = character_data and character_data.ch2_y2s2_teaching_done
	var has_token  = character_data and character_data.ch2_y3s1_teaching_done
	
	if not (has_markup and has_syntax and has_view and has_query and has_token):
		if dialogue_box:
			dialogue_box.start([
				{ "name": "Professor Auth", "text": "You're not authorized for this class yet." },
				{ "name": "Professor Auth", "text": "Complete all previous courses first — including [color=#f0c674]Professor Token's[/color] Forms & Security class." },
				{ "name": "Professor Auth", "text": "Access denied. Come back when you've passed every prerequisite." }
			])
		return
	
	# ── Post-completion dialogue ──────────────────────────────────
	if character_data and character_data.ch2_y3s2_teaching_done:
		if dialogue_box:
			dialogue_box.start([
				{ "name": "Professor Auth", "text": "You've completed all my lessons for this semester." },
				{ "name": "Professor Auth", "text": "[color=#f0c674]Authentication[/color] and [color=#f0c674]permissions[/color]. Your app now controls who gets in and what they can do." },
				{ "name": "Professor Auth", "text": "Year 3 is done. The final year awaits." }
			])
		return
	
	# ── Lecture prompt ────────────────────────────────────────────
	if dialogue_box:
		var current_mod = 0
		if character_data:
			current_mod = character_data.ch2_y3s2_current_module
		
		var mod_names = ["Authentication", "CRUD & Permissions"]
		var mod_label = mod_names[current_mod] if current_mod < mod_names.size() else "the lesson"
		
		var lines = [{
			"name": "Professor Auth",
			"text": "Ready for the lecture on " + mod_label + "?",
			"choices": ["Yes", "Not yet"]
		}]
		
		dialogue_box.choice_selected.connect(_on_lecture_choice, CONNECT_ONE_SHOT)
		dialogue_box.start(lines)

func _on_lecture_choice(choice_index: int):
	print("ProfAuthController: choice_index = ", choice_index)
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
		current_module = character_data.ch2_y3s2_current_module
	
	_session_wrong_attempts = 0
	_session_hints_used = 0
	
	if is_learning_mode:
		current_module = 0
	
	# ─── DEBUG SKIP IDE ────────────────────────────────────────────
	# @TODO: CHANGE THIS TO false WHEN DONE TESTING
	var DEBUG_SKIP_IDE: bool = character_data.is_dev_skip("prof_auth", false) if character_data else false
	# ─── END OF DEBUG SKIP IDE ────────────────────────────────────
	
	_challenge_canvas = null
	_challenge_ui = null
	
	# ─── Run modules from current progress ────────────────────────
	
	if current_module <= 0:
		await _play_module_1_authentication(DEBUG_SKIP_IDE)
		if character_data:
			character_data.ch2_y3s2_current_module = 1
	
	if current_module <= 1:
		await _play_module_2_crud_permissions(DEBUG_SKIP_IDE)
		if character_data:
			character_data.ch2_y3s2_current_module = 2

	if current_module <= 2:
		await _play_module_3_abstract_user(DEBUG_SKIP_IDE)
		if character_data:
			character_data.ch2_y3s2_current_module = 3

	if current_module <= 3:
		await _play_module_4_password_hashing(DEBUG_SKIP_IDE)
		if character_data:
			character_data.ch2_y3s2_current_module = 4
	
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
		character_data.ch2_y3s2_wrong_attempts = _session_wrong_attempts
		character_data.ch2_y3s2_hints_used = _session_hints_used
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
				{ "name": "Professor Auth", "text": "You made it through." },
				{ "name": "Professor Auth", "text": "You now understand [color=#f0c674]user authentication[/color] and [color=#f0c674]permission-based access control[/color]." },
				{ "name": "Professor Auth", "text": "Without these, anyone can do anything. That's not a system — that's chaos." },
				{ "name": "Professor Auth", "text": "Year 3 complete. You're ready for the final year." }
			])
			await dialogue_box.dialogue_finished
	
	# Mark complete
	if character_data and not is_learning_mode:
		character_data.ch2_y3s2_teaching_done = true
		character_data.ch2_y3s2_teaching_done_at = Time.get_datetime_string_from_system()
	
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
#  MODULE 1 — Authentication (Login systems, authenticate())
# ══════════════════════════════════════════════════════════════════════

func _play_module_1_authentication(skip_ide: bool):
	dialogue_box = _get_dialogue_box()
	_before_teaching_slides()
	
	# ─── Teaching Slide 1: Why Authentication ─────────────────────
	_show_teaching_slide({
		"icon": "🔐",
		"title": "Authentication",
		"subtitle": "Who are you?",
		"bullets": [
			"[b]Authentication[/b] = verifying a user's identity.",
			"Without it, anyone can access anything in your app.",
			"Django provides a built-in [b]auth system[/b] out of the box.",
			"Login, logout, password hashing — all handled for you."
		],
		"faq": [
			{"q": "Authentication vs Authorization — what is the difference?", "a": "Authentication verifies who you are (login); Authorization checks what you are allowed to do."},
			{"q": "Does Django include user login out of the box?", "a": "Yes! django.contrib.auth handles User models, sessions, and password hashing."}
		],
		"header": "MODULE 1 — AUTHENTICATION",
		"header_icon": "🔑",
		"slide_num": "1 / 8",
		"reference": "Source: Django 6.1 Docs (Ch. 3.10.1, pp. 539-546) | https://docs.djangoproject.com/en/6.1/topics/auth/default/ | W3Schools: https://www.w3schools.com/django/django_signup.php"
	})
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor Auth", "text": "Last semester you learned to protect [color=#f0c674]forms[/color]. But who's submitting them?" },
			{ "name": "Professor Auth", "text": "Right now, your app has no idea who anyone is." },
			{ "name": "Student", "text": "Can't we just ask for a username?" },
			{ "name": "Professor Auth", "text": "Anyone can type a username. That proves nothing." },
			{ "name": "Professor Auth", "text": "[color=#f0c674]Authentication[/color] means verifying identity. Username AND password." },
			{ "name": "Professor Auth", "text": "Control access, or lose control entirely." }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.2).timeout
	
	# ─── Teaching Slide 2: Django authenticate() ──────────────────
	_show_teaching_slide({
		"icon": "🔑",
		"title": "The authenticate() Function",
		"subtitle": "Verifying credentials",
		"bullets": [
			"[b]authenticate(request, username, password)[/b] checks credentials.",
			"Returns [b]User object[/b] if valid, [b]None[/b] if not.",
			"After authentication, call [b]login(request, user)[/b] to start a session.",
			"Never store raw passwords — Django hashes them automatically."
		],
		"code": "from django.contrib.auth import authenticate, login\n\ndef login_view(request):\n    user = authenticate(\n        request,\n        username='alice',\n        password='secret123'\n    )\n    if user is not None:\n        login(request, user)",
		"snippet_preview": {
			"lang": "views.py",
			"preview_title": "Auth Result",
			"theme": "dark",
			"bbcode": "[color=#7ee787]Valid creds   -> <User: alice>\nWrong creds   -> None[/color]"
		},
		"faq": [
			{"q": "Does authenticate() log the user in automatically?", "a": "No! It only checks credentials. You must call login(request, user) next."},
			{"q": "What should I check after calling authenticate()?", "a": "Always check if user is not None: before calling login()."}
		],
		"header": "MODULE 1 — AUTHENTICATION",
		"header_icon": "🔑",
		"slide_num": "2 / 8",
		"reference": "Source: Django 6.1 Docs (Ch. 3.10.1, pp. 539-546) | https://docs.djangoproject.com/en/6.1/topics/auth/default/ | W3Schools: https://www.w3schools.com/django/django_signup.php"
	})
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor Auth", "text": "Django gives you [color=#f0c674]authenticate()[/color]. It checks credentials against the database." },
			{ "name": "Professor Auth", "text": "Pass in the [color=#f0c674]username[/color] and [color=#f0c674]password[/color]. It returns the user if valid." },
			{ "name": "Student", "text": "What if the password is wrong?" },
			{ "name": "Professor Auth", "text": "It returns [color=#f0c674]None[/color]. No user. Access denied." },
			{ "name": "Professor Auth", "text": "After a successful check, call [color=#f0c674]login()[/color] to start a session." },
			{ "name": "Professor Auth", "text": "Now write the authentication logic." }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.3).timeout
	
	await _run_slide_quick_check(
		"What does Django's [b]authenticate()[/b] return if the username or password is wrong because of [b]invalid credentials[/b]?",
		["False", "None", "An empty string ''"],
		1,
		"authenticate() returns the User object on success, or None if invalid."
	)

	await _transition_from_teaching_to_ide(skip_ide)
	
	# ─── Coding Challenge ─────────────────────────────────────────
	if skip_ide:
		return
	
	var ui = await _ensure_challenge_ui()
	var ch_data = _make_challenge(
		"auth_authenticate", "Authenticate a User", "python", "views.py",
		["from django.contrib.auth import authenticate, login", "", "def login_view(request):", "    username = request.POST['username']", "    password = request.POST['password']", "    # Authenticate credentials, then start a session only for a valid user", "    user = "],
		["In [b]views.py[/b], authenticate the submitted [b]username[/b] and [b]password[/b], then start a session only when credentials are valid.", "Why: authenticate() checks credentials and returns a user or None; login() creates the session after that check."],
		"Type your code here...", [],
		"✅ Authentication successful!\n  User: alice\n  Session: Started\n  Status: Logged in",
		"views.py: Check that credentials are authenticated before login() is called.",
		[
			"Use the imported credential-checking helper with the request and both submitted credential values.",
			"Match the username and password values already read from the form to the helper's corresponding inputs."
		])
	ch_data["validation_mode"] = "server_ast"
	ch_data["solution_code"] = "from django.contrib.auth import authenticate, login\n\ndef login_view(request):\n    username = request.POST['username']\n    password = request.POST['password']\n    user = authenticate(request, username=username, password=password)\n    if user is not None:\n        login(request, user)"
	ch_data["interactive_steps"] = [{"title": "Verify the credentials", "description": "Use the submitted username and password with Django's credential checker.", "trigger": "code_contains", "validator_value": "(?m)^[ \\t]+user\\s*=\\s*authenticate\\s*\\(\\s*request\\s*,(?=[^)]*username\\s*=\\s*username)(?=[^)]*password\\s*=\\s*password)[^)]*\\)", "hints": ["Find the authentication helper imported at the top of this file.", "It needs the request plus both values read from the form.", "Assign the helper's result to user and pass those values by their matching keyword names."]}, {"title": "Start a session safely", "description": "Only start a session when the credential check returned a user.", "trigger": "code_contains", "validator_value": "(?sm)^[ \\t]+if\\s+user\\s+is\\s+not\\s+None\\s*:\\n[ \\t]+login\\s*\\(\\s*request\\s*,\\s*user\\s*\\)", "hints": ["The credential checker can return None.", "Put session creation inside a condition that checks user is not None.", "Call the imported login helper with request and user inside that block."]}]

	ch_data["project_tree"] = {"venv": {}, "mysite": {"__init__.py": "file", "asgi.py": "file", "settings.py": "file", "urls.py": "file", "wsgi.py": "file"}, "blog": {"__init__.py": "file", "admin.py": "file", "apps.py": "file", "models.py": "file", "tests.py": "file", "views.py": "file"}, "manage.py": "file"}
	ui.load_challenge(ch_data)
	_show_challenge_canvas()
	if ui.has_method("is_intro_active") and ui.is_intro_active():
		await ui.intro_dismissed
	ui.lock_typing(true)
	
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor Auth", "text": "Use the values already read from the form to verify the credentials." },
			{ "name": "Professor Auth", "text": "The result can be missing when credentials are wrong. Start a session only after checking it." }
		])
		await dialogue_box.dialogue_finished
	
	ui.lock_typing(false)
	
	await _await_challenge_done(ui)
	
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor Auth", "text": "Good. You can now verify who a user is." },
			{ "name": "Professor Auth", "text": "But knowing [color=#f0c674]who[/color] they are is only half the problem." },
			{ "name": "Professor Auth", "text": "Next: controlling [color=#f0c674]what[/color] they're allowed to do." }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.3).timeout

	# ─── Authentication lesson ────────────────────────────────────
	_show_teaching_slide({
		"icon": "🪪",
		"title": "Authentication in Real Life",
		"subtitle": "How do you prove who you are?",
		"bullets": [
			"[b]Valid auth[/b] = something verifiable (ID card, fingerprint, password)",
			"[b]Invalid auth[/b] = unverifiable claims ('trust me', 'I look like them')",
			"Authentication isn't about trust — it's about [b]proof[/b].",
			"The same logic applies to Django's authenticate() function."
		],
		"code": "# Real life → Code concept:\n# Passport ✅  →  authenticate(username, password)\n# 'Trust me' ❌ →  No credentials provided",
		"header": "MODULE 1 — AUTHENTICATION",
		"header_icon": "🔑",
		"slide_num": "2 / 8",
		"reference": "Source: Django 6.1 Docs (Ch. 3.10.1, pp. 539-546) | https://docs.djangoproject.com/en/6.1/topics/auth/default/ | W3Schools: https://www.w3schools.com/django/django_signup.php"
	})
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor Auth", "text": "Before we move on, let's connect authentication to a familiar real-world situation." },
			{ "name": "Professor Auth", "text": "Imagine you're a [color=#f0c674]bouncer[/color] at a club. Someone wants in." },
			{ "name": "Professor Auth", "text": "Here are two examples:" },
			{ "name": "Professor Auth", "text": "[color=#98c379]✅ VALID:[/color] [color=#f0c674]Showing a government-issued passport[/color] — that's verifiable proof." },
			{ "name": "Professor Auth", "text": "[color=#e06c75]❌ INVALID:[/color] [color=#f0c674]Saying 'Trust me bro, I work here'[/color] — that proves nothing." },
			{ "name": "Professor Auth", "text": "The important distinction is that authentication requires verifiable proof, not just a claim." }
		])
		await dialogue_box.dialogue_finished

	await _transition_from_teaching_to_ide(skip_ide)

# ══════════════════════════════════════════════════════════════════════
#  MODULE 2 — Full CRUD & Permissions (Ownership logic)
# ══════════════════════════════════════════════════════════════════════

func _play_module_2_crud_permissions(skip_ide: bool):
	dialogue_box = _get_dialogue_box()
	_before_teaching_slides()
	
	# ─── Teaching Slide 3: Permissions ────────────────────────────
	_show_teaching_slide({
		"icon": "🛡️",
		"title": "Permissions & Ownership",
		"subtitle": "Who can do what?",
		"bullets": [
			"[b]Permissions[/b] control what actions a user can perform.",
			"A user should only [b]modify their own data[/b].",
			"Check [b]request.user == object.author[/b] before allowing edits.",
			"Without this, any logged-in user can modify anyone's records."
		],
		"code": "def edit_post(request, post_id):\n    post = Post.objects.get(id=post_id)\n    if request.user == post.author:\n        # Allow editing\n    else:\n        # Deny access",
		"header": "MODULE 2 — CRUD & PERMISSIONS",
		"header_icon": "🔒",
		"slide_num": "3 / 8",
		"reference": "Source: Django 6.1 Docs (Ch. 3.10.1, pp. 541-548) | https://docs.djangoproject.com/en/6.1/topics/auth/default/ | W3Schools: https://www.w3schools.com/django/django_views.php"
	})
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor Auth", "text": "Your users are logged in. Great. But can User A edit User B's data?" },
			{ "name": "Student", "text": "That shouldn't be allowed… right?" },
			{ "name": "Professor Auth", "text": "Correct. But if you don't [color=#f0c674]enforce[/color] it, nothing stops them." },
			{ "name": "Professor Auth", "text": "Every edit, every delete — check [color=#f0c674]ownership[/color] first." },
			{ "name": "Professor Auth", "text": "Users should not modify what they do not own." }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.2).timeout
	
	# ─── Teaching Slide 4: The Check ──────────────────────────────
	_show_teaching_slide({
		"icon": "✅",
		"title": "The Ownership Check",
		"subtitle": "One line that prevents chaos",
		"bullets": [
			"[b]request.user[/b] = the currently logged-in user.",
			"[b]object.author[/b] = the user who created the record.",
			"Compare them before any destructive action.",
			"If they don't match — [b]reject the request[/b]."
		],
		"code": "if request.user == post.author:\n    post.delete()\n    messages.success(request, 'Deleted!')\nelse:\n    messages.error(request, 'Permission denied.')",
		"snippet_preview": {
			"lang": "views.py",
			"preview_title": "Access Check",
			"theme": "dark",
			"bbcode": "[color=#7ee787]post.author == request.user -> 200 Allowed[/color]\n[color=#f87171]post.author != request.user -> 403 Forbidden[/color]"
		},
		"faq": [
			{"q": "Why isn't @login_required enough for editing?", "a": "@login_required only checks if someone is logged in, not whether they own that specific record."},
			{"q": "What HTTP status means forbidden?", "a": "403 Forbidden (HttpResponseForbidden) tells the client they lack permission."}
		],
		"header": "MODULE 2 — CRUD & PERMISSIONS",
		"header_icon": "🔒",
		"slide_num": "4 / 8",
		"reference": "Source: Django 6.1 Docs (Ch. 3.10.1, pp. 541-548) | https://docs.djangoproject.com/en/6.1/topics/auth/default/ | W3Schools: https://www.w3schools.com/django/django_views.php"
	})
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor Auth", "text": "The pattern is simple. One [color=#f0c674]if statement[/color]." },
			{ "name": "Professor Auth", "text": "Compare [color=#f0c674]request.user[/color] with [color=#f0c674]object.author[/color]." },
			{ "name": "Student", "text": "And if they're not the same?" },
			{ "name": "Professor Auth", "text": "You deny the action. No negotiation." },
			{ "name": "Professor Auth", "text": "Now write the check." }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.3).timeout
	
	await _run_slide_fill_blank(
		"if post.[ ____ ] != request.user:\n    return HttpResponseForbidden()",
		"if post.author != request.user:\n    return HttpResponseForbidden()",
		["author", "title", "id"],
		0,
		"Goal: Block users who do not own the post from editing it"
	)

	await _transition_from_teaching_to_ide(skip_ide)
	
	# ─── Coding Challenge ─────────────────────────────────────────
	if skip_ide:
		return
	
	var ui = await _ensure_challenge_ui()
	var ch_data = _make_challenge(
		"auth_permissions", "Check Ownership", "python", "views.py",
		["from django.http import HttpResponseForbidden", "from .models import Post", "", "def edit_post(request, post_id):", "    post = Post.objects.get(id=post_id)", "    # Reject the request when this post belongs to someone else", "    "],
		["In [b]views.py[/b], reject an edit when [b]request.user[/b] is not the post owner.", "Why: Authentication identifies the user; an ownership guard enforces authorization for this specific object."],
		"Type your code here...", [],
		"✅ Permission check passed!\n  User: alice\n  Post Owner: alice\n  Action: Allowed",
		"views.py: Deny access when the post owner does not match request.user.",
		[
			"The format is 'if condition:'.",
			"Compare the current requester with the post author and identify the case where they differ.",
			"Use the actual ownership field on the Post object and deny access for a non-owner."
		])
	ch_data["validation_mode"] = "server_ast"
	ch_data["solution_code"] = "from django.http import HttpResponseForbidden\nfrom .models import Post\n\ndef edit_post(request, post_id):\n    post = Post.objects.get(id=post_id)\n    if post.author != request.user:\n        return HttpResponseForbidden()"
	ch_data["interactive_steps"] = [{"title": "Detect a different owner", "description": "The guard should match the case where the requester does not own the post.", "trigger": "code_contains", "validator_value": "(?m)^[ \\t]+if\\s+post\\.author\\s*!=\\s*request\\.user\\s*:", "hints": ["Compare request.user with post.author.", "The condition should be true for a user who is not the owner.", "Use the not-equal comparison in the if guard."]}, {"title": "Return a forbidden response", "description": "Stop the view with a 403 response inside the unauthorized branch.", "trigger": "code_contains", "validator_value": "(?sm)^[ \\t]+if\\s+post\\.author\\s*!=\\s*request\\.user\\s*:\\n[ \\t]+return\\s+HttpResponseForbidden\\s*\\(\\s*\\)", "hints": ["A denied request should not continue to the edit operation.", "Use the imported HttpResponseForbidden response.", "Return it inside the ownership guard."]}]

	ch_data["project_tree"] = {"venv": {}, "mysite": {"__init__.py": "file", "asgi.py": "file", "settings.py": "file", "urls.py": "file", "wsgi.py": "file"}, "blog": {"__init__.py": "file", "admin.py": "file", "apps.py": "file", "models.py": "file", "tests.py": "file", "views.py": "file"}, "manage.py": "file"}
	ui.load_challenge(ch_data)
	_show_challenge_canvas()
	if ui.has_method("is_intro_active") and ui.is_intro_active():
		await ui.intro_dismissed
	ui.lock_typing(true)
	
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor Auth", "text": "Think about the unauthorized case first: whose data is this, and what should the view return if the requester is not its owner?" },
			{ "name": "Professor Auth", "text": "A denied request must stop before any edit happens." }
		])
		await dialogue_box.dialogue_finished
	
	ui.lock_typing(false)
	
	await _await_challenge_done(ui)
	
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor Auth", "text": "Well done." },
			{ "name": "Professor Auth", "text": "Your app now knows [color=#f0c674]who[/color] users are and [color=#f0c674]what[/color] they're allowed to do." },
			{ "name": "Professor Auth", "text": "Authentication plus permissions. That's the security layer every real app needs." },
			{ "name": "Professor Auth", "text": "But what if you need more than just a username and password? Let's find out." }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.3).timeout




# ══════════════════════════════════════════════════════════════════════
#  MODULE 3 — AbstractUser (Extending Django's User Model)
# ══════════════════════════════════════════════════════════════════════

func _play_module_3_abstract_user(skip_ide: bool):
	dialogue_box = _get_dialogue_box()
	_before_teaching_slides()

	# ─── Slide: Why extend the User model? ─────────────────────
	_show_teaching_slide({
		"icon": "👤",
		"title": "AbstractUser",
		"subtitle": "Extending Django's built-in User model",
		"bullets": [
			"Django's default User has: [b]username, email, password[/b] — and nothing else.",
			"Real apps need extra fields: [b]phone, bio, avatar, role[/b].",
			"[b]AbstractUser[/b] lets you inherit ALL default fields and add your own.",
			"You MUST set [b]AUTH_USER_MODEL[/b] in settings.py BEFORE your first migrate."
		],
		"code": "from django.contrib.auth.models import AbstractUser\n\nclass CustomUser(AbstractUser):\n    phone = models.CharField(max_length=15, blank=True)\n    bio = models.TextField(blank=True)\n\n# settings.py\nAUTH_USER_MODEL = 'accounts.CustomUser'",
		"snippet_preview": {
			"lang": "models.py",
			"preview_title": "CustomUser Fields",
			"theme": "dark",
			"bbcode": "[color=#7ee787]Inherited: username, email, password\nAdded:     bio, role, avatar[/color]"
		},
		"faq": [
			{"q": "What must I set in settings.py for AbstractUser?", "a": "Set AUTH_USER_MODEL = 'myapp.CustomUser' before your first migration."},
			{"q": "Why use AbstractUser instead of AbstractBaseUser?", "a": "AbstractUser keeps Django's built-in username/password/permissions fields ready to use."}
		],
		"header": "MODULE 3 — ABSTRACTUSER",
		"header_icon": "👤",
		"slide_num": "5 / 8"
	})
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor Auth", "text": "Django gives you a User model out of the box. Username, email, password." },
			{ "name": "Student", "text": "That's enough, right?" },
			{ "name": "Professor Auth", "text": "For a tutorial? Yes. For a real app? [color=#f0c674]Never.[/color]" },
			{ "name": "Professor Auth", "text": "You'll need phone numbers, profile photos, bios, roles." },
			{ "name": "Professor Auth", "text": "That's why we use [color=#f0c674]AbstractUser[/color]. You inherit everything Django gives you, then add your own fields on top." }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.3).timeout
	await _run_slide_quick_check(
		"Why extend Django's built-in user base with [b]AbstractUser[/b] when adding [b]custom fields[/b] while keeping [b]built-in authentication[/b]?",
		["To add custom fields safely while keeping built-in auth", "To disable password hashing", "To skip database migrations"],
		0,
		"AbstractUser lets you extend User with custom fields without breaking Django auth."
	)

	await _transition_from_teaching_to_ide(skip_ide)

	# ─── Challenge: AbstractUser ─────────────────────────
	if not skip_ide:
		var ui = await _ensure_challenge_ui()
		var ch_data = _make_challenge(
			"auth_abstract_user", "Create a Custom User Model", "django", "models.py",
			[],
			["In [b]models.py[/b], extend [b]AbstractUser[/b] and add a [b]phone[/b] field. In [b]settings.py[/b], register the custom user model.", "Why: The default User model cannot be modified after the first migration. AbstractUser lets you define custom fields from the start."],
			"Type the model and settings...",
			[],
			"✅ CustomUser model created with phone field!\n  AUTH_USER_MODEL set correctly.",
			"Error: Ensure you inherit from AbstractUser and set AUTH_USER_MODEL.",
		[
			"Extend the built-in Django user model so existing authentication behavior is retained.",
			"Add the phone field and point AUTH_USER_MODEL at the accounts app model."
		])
		ch_data["files"] = {
			"models.py": "from django.contrib.auth.models import AbstractUser\nfrom django.db import models\n\n# Add the requested field to this custom user model\nclass CustomUser(AbstractUser):\n    phone = \n",
			"settings.py": "# ... other settings ...\n\n# TODO: Point the project setting to the custom user model in accounts/models.py\nAUTH_USER_MODEL = \n"
		}
		ch_data["project_tree"] = {"venv": {}, "mysite": {"settings.py": "file", "urls.py": "file"}, "accounts": {"__init__.py": "file", "models.py": "file", "admin.py": "file", "views.py": "file"}, "manage.py": "file"}
		ch_data["active_file"] = "models.py"
		ch_data["expected_answers"] = {
			"models.py": ["class CustomUser(AbstractUser):\n    phone = models.CharField(max_length=15)"],
			"settings.py": [
				"AUTH_USER_MODEL = 'accounts.CustomUser'",
				"AUTH_USER_MODEL = \"accounts.CustomUser\""
			]
		}
		ch_data["validation_mode"] = "server_ast"
		ch_data["solution_files"] = {
			"models.py": "from django.contrib.auth.models import AbstractUser\nfrom django.db import models\n\nclass CustomUser(AbstractUser):\n    phone = models.CharField(max_length=15)",
			"settings.py": "AUTH_USER_MODEL = 'accounts.CustomUser'"
		}
		ch_data["interactive_steps"] = [{"title": "Extend Django's user model", "description": "In [b]accounts/models.py[/b], build the custom model and add a [b]phone[/b] field that allows up to [b]15 characters[/b].", "trigger": "code_contains", "validator_value": "(?sm)^class\\s+CustomUser\\s*\\(\\s*AbstractUser\\s*\\)\\s*:\\n[ \\t]+phone\\s*=\\s*models\\.CharField\\s*\\(\\s*max_length\\s*=\\s*15\\s*\\)", "validator_file": "models.py", "hints": ["Use the model base that keeps Django's built-in authentication behavior.", "The class belongs in accounts/models.py; its phone field belongs inside it.", "Use bounded text with the maximum length specified in the task."]}, {"title": "Register the custom model", "description": "Point the project setting at the model in the accounts app.", "trigger": "code_contains", "validator_value": "(?m)^AUTH_USER_MODEL\\s*=\\s*.accounts\\.CustomUser.\\s*$", "validator_file": "settings.py", "hints": ["This is a project setting, so edit settings.py.", "Django expects an app label followed by a model class name.", "Use the accounts app and the CustomUser class you defined."]}]
		ui.load_challenge(ch_data)
		_show_challenge_canvas()
		if ui.has_method("is_intro_active") and ui.is_intro_active():
			await ui.intro_dismissed
		ui.lock_typing(true)

		if dialogue_box:
			_show_dialogue_with_log(dialogue_box, [
				{ "name": "Professor Auth", "text": "Create the model in the app's models.py, then configure the project to use it." },
				{ "name": "Professor Auth", "text": "Keep Django's existing authentication features and add the requested contact field." }
			])
			await dialogue_box.dialogue_finished

		ui.lock_typing(false)
		await _await_challenge_done(ui)

		if dialogue_box:
			_show_dialogue_with_log(dialogue_box, [
				{ "name": "Professor Auth", "text": "Good. Your user model is now extensible." },
				{ "name": "Professor Auth", "text": "One critical rule: [color=#f0c674]set AUTH_USER_MODEL before your first migration[/color]. Changing it later is extremely painful." }
			])
			await dialogue_box.dialogue_finished

# ══════════════════════════════════════════════════════════════════════
#  MODULE 4 — Password Hashing & Security
# ══════════════════════════════════════════════════════════════════════

func _play_module_4_password_hashing(skip_ide: bool):
	dialogue_box = _get_dialogue_box()
	_before_teaching_slides()

	_show_teaching_slide({
		"icon": "🔒",
		"title": "Password Hashing",
		"subtitle": "Why you NEVER store raw passwords",
		"bullets": [
			"Storing passwords in plain text is a [b]security catastrophe[/b].",
			"Django automatically [b]hashes[/b] passwords using PBKDF2 + SHA256.",
			"[b]set_password()[/b] hashes the password before saving.",
			"[b]check_password()[/b] compares a raw input against the stored hash."
		],
		"code": "user = User.objects.create_user(\n    username='alice',\n    password='secret123'  # Hashed automatically!\n)\n\n# Manual hashing:\nuser.set_password('new_password')\nuser.save()\n\n# Checking:\nuser.check_password('secret123')  # True",
		"snippet_preview": {
			"lang": "hash.py",
			"preview_title": "Stored Password",
			"theme": "dark",
			"bbcode": "[color=#8b949e]Input:  'hunter2'[/color]\n[color=#7ee787]Stored: pbkdf2_sha256$720000$s4lt$9xK...[/color]"
		},
		"faq": [
			{"q": "Can a hashed password be decrypted back?", "a": "No! Hashing is one-way. Django hashes the login attempt and compares the two hashes."},
			{"q": "What happens if I do user.password = '1234' directly?", "a": "It stores plain text and breaks login! Always use user.set_password('1234')."}
		],
		"header": "MODULE 4 — PASSWORD SECURITY",
		"header_icon": "🔒",
		"slide_num": "7 / 8"
	})
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor Auth", "text": "If I hacked your database right now, could I see everyone's password?" },
			{ "name": "Student", "text": "I... hope not?" },
			{ "name": "Professor Auth", "text": "If you stored them as plain text, [color=#f0c674]yes[/color]. Every single one." },
			{ "name": "Professor Auth", "text": "Django prevents this by [color=#f0c674]hashing[/color] every password automatically." },
			{ "name": "Professor Auth", "text": "Even the database admin cannot reverse the hash. That's the point." }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.3).timeout
	await _run_slide_fill_blank(
		"user.[ ____ ](raw_password)\nuser.save()",
		"user.set_password(raw_password)\nuser.save()",
		["set_password", "print", "delete"],
		0,
		"Goal: Choose the user-model method that [b]hashes a password securely[/b] before saving the user"
	)

	await _transition_from_teaching_to_ide(skip_ide)

	if not skip_ide:
		var ui = await _ensure_challenge_ui()
		var ch_data = _make_challenge(
			"auth_set_password", "Hash a Password", "python", "views.py",
			["from django.contrib.auth import get_user_model", "", "User = get_user_model()", "user = User.objects.get(username='alice')", "", "# Change alice's password, then persist the updated user", ""],
			["In [b]views.py[/b], set the requested new password with Django's hashing method, then save the user.", "Why: set_password() hashes the raw password on the user object; save() is needed to persist the new hash."],
			"Type the method call...", [],
			"✅ Password updated!\n  Hash: pbkdf2_sha256$260000$...\n  Raw password is NEVER stored.",
			"views.py: Hash the new password with set_password(), then save the user.",
		[
			"Use Django's dedicated password update method so the raw password is hashed.",
			"Use the new password value required by the Step as the method argument."
		])
		ch_data["expected_answers"] = ["user.set_password('new_secure_pass')\nuser.save()", "user.set_password(\"new_secure_pass\")\nuser.save()"]
		ch_data["validation_mode"] = "server_ast"
		ch_data["solution_code"] = "from django.contrib.auth import get_user_model\n\nUser = get_user_model()\nuser = User.objects.get(username='alice')\n\nuser.set_password('new_secure_pass')\nuser.save()"
		ch_data["interactive_steps"] = [{"title": "Set the password securely", "description": "Use the user's password-setting method with the requested value [b]new_secure_pass[/b].", "trigger": "code_contains", "validator_value": "(?m)^[ \\t]*user\\.set_password\\s*\\(\\s*new_secure_pass", "hints": ["Avoid assigning to user.password directly.", "Django provides a method that hashes a raw password.", "Call that method on user with the requested string."]}, {"title": "Persist the updated hash", "description": "Save the user after changing the password so the updated hash is persisted.", "trigger": "code_contains", "validator_value": "(?m)^[ \\t]*user\\.save\\s*\\(\\s*\\)\\s*$", "hints": ["The method updates the in-memory user object.", "Database changes require saving the model instance.", "Call the instance's save method after set_password()."]}]

		ch_data["project_tree"] = {"venv": {}, "mysite": {"settings.py": "file", "urls.py": "file"}, "accounts": {"__init__.py": "file", "models.py": "file", "views.py": "file"}, "manage.py": "file"}
		ui.load_challenge(ch_data)
		_show_challenge_canvas()
		if ui.has_method("is_intro_active") and ui.is_intro_active():
			await ui.intro_dismissed
		ui.lock_typing(true)

		if dialogue_box:
			_show_dialogue_with_log(dialogue_box, [
				{ "name": "Professor Auth", "text": "Use Django's password-changing API so the raw password is never stored." },
				{ "name": "Professor Auth", "text": "Changing the object in memory does not persist it to the database by itself." }
			])
			await dialogue_box.dialogue_finished

		ui.lock_typing(false)
		await _await_challenge_done(ui)

		if dialogue_box:
			_show_dialogue_with_log(dialogue_box, [
				{ "name": "Professor Auth", "text": "Done. The password is hashed. Nobody — not even you — can read it." },
				{ "name": "Professor Auth", "text": "Authentication. Permissions. Custom users. Password security." },
				{ "name": "Professor Auth", "text": "Your app is now [color=#f0c674]production-grade secure[/color]." }
			])
			await dialogue_box.dialogue_finished



#  HELPERS — Identical to Professor Token / Query / View pattern
# ══════════════════════════════════════════════════════════════════════

const CHALLENGE_SOURCES := {
	"auth_authenticate": "Django 6.1 Docs (Ch. 3.10.1, pp. 539-546) | https://docs.djangoproject.com/en/6.1/topics/auth/default/",
	"auth_permissions": "Django 6.1 Docs (Ch. 3.10.1, pp. 545-546) | https://docs.djangoproject.com/en/6.1/topics/auth/default/",
	"auth_abstract_user": "Django 6.1 Docs (Ch. 3.10.3, pp. 592-595) | https://docs.djangoproject.com/en/6.1/topics/auth/customizing/",
	"auth_set_password": "Django 6.1 Docs (Ch. 3.10.1, pp. 540-541) | https://docs.djangoproject.com/en/6.1/topics/auth/passwords/"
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
	_teaching_canvas.name = "ProfAuthTeachingCanvas"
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
			{ "name": "Professor Auth", "text": "Quick check on this snippet — pick the missing keyword chip to complete it!" }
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
			{ "name": "Professor Auth", "text": "Before we jump into coding, let's do a quick check on what we just covered!" }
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
		header_icon.text = slide_data.get("header_icon", "🔑")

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
		var name_color = "#a3c4f3" if speaker == "Professor Auth" else "#c8e6c9"
		if challenge_active and (
			text.find("\n") != -1
			or text.find("authenticate(") != -1
			or text.find("login(") != -1
			or text.find("logout(") != -1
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

# ── Grade Evaluation & Backend ───────────────────────────────────────

func _on_wrong_attempt() -> void:
	_session_wrong_attempts += 1
	var minus_grade = _session_wrong_attempts * deduction_wrong_attempt
	print("[DEBUG] Prof Auth: Wrong attempt #", _session_wrong_attempts, "! Added to raw grade: +", deduction_wrong_attempt, " (Total added: ", minus_grade, ")")

func _on_hint_used() -> void:
	_session_hints_used += 1
	var minus_grade = _session_hints_used * deduction_hint_used
	print("[DEBUG] Prof Auth: Hint used #", _session_hints_used, "! Added to raw grade: +", deduction_hint_used, " (Total added: ", minus_grade, ")")

func _evaluate_and_finalize_grade() -> String:

	var final_grade = GradeCalculator.compute_grade(_session_wrong_attempts, _session_hints_used, deduction_wrong_attempt, deduction_hint_used)

	if is_learning_mode:
		character_data.update_learning_mode_grade("auth", final_grade)
		await _autosave_progress()
		if dialogue_box:
			dialogue_box.start([
				{ "name": "Professor Auth", "text": "Learning mode session complete. Grade is %s." % GradeCalculator.grade_to_label(final_grade) }
			])
			await dialogue_box.dialogue_finished
		return "learning"
	if character_data:
		character_data.ch2_y3s2_final_grade = final_grade

	print("--- DEBUG AUTH GRADE EVALUATION ---")
	print("Wrong Attempts: ", _session_wrong_attempts, " | Hints Used: ", _session_hints_used)
	print("Raw Computed Grade: ", final_grade, " (", GradeCalculator.grade_to_label(final_grade), ")")
	print("------------------------------------")

	dialogue_box = _get_dialogue_box()

	if GradeCalculator.is_passing(final_grade):
		if character_data:
			character_data.ch2_y3s2_teaching_done = true
			character_data.ch2_y3s2_teaching_done_at = Time.get_datetime_string_from_system()
		_dispatch_rewards()
		if dialogue_box:
			dialogue_box.start([
				{ "name": "Professor Auth", "text": "Authentication tight. Authorization valid. Final grade: [color=#f0c674]" + GradeCalculator.grade_to_label(final_grade) + "[/color]." },
				{ "name": "Professor Auth", "text": "You are now building secure systems." }
			])
			await dialogue_box.dialogue_finished
		await _autosave_progress()
		return "pass"

	elif GradeCalculator.is_inc(final_grade):
		if character_data:
			character_data.ch2_y3s2_inc_triggered = true
		if player:
			player.can_move = false
			player.can_interact = false
		if dialogue_box:
			dialogue_box.start([
				{ "name": "Professor Auth", "text": "Your system is leaking unauthorized access." },
				{ "name": "Professor Auth", "text": "You are receiving an INC (4.0)." },
				{ "name": "Professor Auth", "text": "Take the removal exam now to prove you understand user authentication." }
			])
			await dialogue_box.dialogue_finished

		var passed = await _launch_removal_exam()
		if passed:
			if character_data:
				character_data.ch2_y3s2_final_grade = 3.0
				character_data.ch2_y3s2_removal_passed = true
				character_data.ch2_y3s2_teaching_done = true
				character_data.ch2_y3s2_teaching_done_at = Time.get_datetime_string_from_system()
				character_data.ch2_y3s2_inc_triggered = false
			_dispatch_rewards()
			if dialogue_box:
				dialogue_box.start([
					{ "name": "Professor Auth", "text": "You passed the removal exam. Final grade: [color=#f0c674]3.0[/color]." },
					{ "name": "Professor Auth", "text": "Don't ignore permissions next time." }
				])
				await dialogue_box.dialogue_finished
			await _autosave_progress()
			return "inc_pass"
		else:
			if character_data:
				character_data.ch2_y3s2_final_grade = 5.0
				character_data.ch2_y3s2_removal_passed = false
				character_data.ch2_y3s2_teaching_done = false
				character_data.ch2_y3s2_inc_triggered = false
				character_data.ch2_y3s2_retake_count += 1
				character_data.ch2_y3s2_current_module = 0
			if dialogue_box:
				dialogue_box.start([
					{ "name": "Professor Auth", "text": "You failed the removal exam. Final grade: [color=#f0c674]5.0[/color]." },
					{ "name": "Professor Auth", "text": "You must retake my class." }
				])
				await dialogue_box.dialogue_finished
			await _autosave_progress()
			return "inc_fail"

	else:
		if character_data:
			character_data.ch2_y3s2_final_grade = 5.0
			character_data.ch2_y3s2_retake_count += 1
			character_data.ch2_y3s2_current_module = 0
			character_data.ch2_y3s2_teaching_done = false
		if dialogue_box:
			dialogue_box.start([
				{ "name": "Professor Auth", "text": "Unacceptable security risk. Final grade: [color=#f0c674]5.0 (FAILED)[/color]." },
				{ "name": "Professor Auth", "text": "Start over." }
			])
			await dialogue_box.dialogue_finished
		await _autosave_progress()
		return "fail"

func _dispatch_rewards() -> void:
	if not character_data: return
	var retake = character_data.ch2_y3s2_retake_count
	var credits_reward = 0
	match retake:
		0: credits_reward = reward_credits_retake_0
		1: credits_reward = reward_credits_retake_1
		2: credits_reward = reward_credits_retake_2
		3: credits_reward = reward_credits_retake_3
		_: credits_reward = reward_credits_retake_4_plus
	character_data.add_credits(credits_reward)
	print("ProfAuthController: Dispatched %d credits for retake %d" % [credits_reward, retake])

func _launch_removal_exam() -> bool:
	var canvas = CanvasLayer.new()
	canvas.layer = 75
	get_tree().current_scene.add_child(canvas)

	var quiz_instance = REMOVAL_QUIZ_SCENE.instantiate()
	quiz_instance.pass_score = removal_pass_score
	quiz_instance.quiz_count = 5
	
	quiz_instance.all_questions = [
		{
			"question": "Which function is used in Django to verify a username and password against the database?",
			"options": ["A) verify_user()", "B) check_login()", "C) authenticate()", "D) check_password()"],
			"correct": 2
		},
		{
			"question": "Which decorator prevents unauthorized users from accessing a specific view?",
			"options": ["A) @user_auth_needed", "B) @login_required", "C) @auth_only", "D) @require_user"],
			"correct": 1
		},
		{
			"question": "To prove user ownership, what comparison is standard in Django views?",
			"options": ["A) request.user == object.author", "B) request.admin == True", "C) session.user == True", "D) user.is_authenticated()"],
			"correct": 0
		},
		{
			"question": "Which class should you inherit from to extend the default Django User model with custom fields?",
			"options": ["A) CustomUser", "B) AbstractUser", "C) BaseAuthUser", "D) UserExtension"],
			"correct": 1
		},
		{
			"question": "Which function safely hashes a plaintext password before saving it to the database?",
			"options": ["A) encrypt_password()", "B) hash_string()", "C) encode()", "D) set_password()"],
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
