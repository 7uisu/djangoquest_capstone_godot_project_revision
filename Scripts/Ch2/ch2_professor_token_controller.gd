# ch2_professor_token_controller.gd — Year 3 Semester 1 Professor Controller
# Manages the teach-code-teach-code flow for Professor Token (Forms & Security)
# Wired to NPCMaleCollegeProf04 via college_map_manager.gd
#
# Flow:
#   Player interacts with NPCMaleCollegeProf04 → gate check (Y1S1+Y1S2+Y2S1+Y2S2 required) →
#   lecture prompt → 3 modules of (Teaching slides + dialogue) then IDE coding
#   challenges → Mark ch2_y3s1_teaching_done = true
#
# Year 3, Semester 1 Modules:
#   Module 1 — Forms & Validation (ModelForm, validation)
#   Module 2 — CSRF Protection (Security tokens)
#   Module 3 — Messages Framework (User feedback)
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
	[{ "name": "Professor Token", "text": "Back again. Let's review Forms & Security from scratch." }],
	[
		{ "name": "Professor Token", "text": "Two attempts now." },
		{ "name": "Professor Token", "text": "Pay closer attention to CSRF tokens and validation this time." }
	],
	[
		{ "name": "Professor Token", "text": "A secure app requires persistence." },
		{ "name": "Professor Token", "text": "Let's harden this system one more time." }
	]
]

# ── Interaction Handler ───────────────────────────────────────────────

func _on_professor_interacted():
	print("ProfTokenController: _on_professor_interacted() called!")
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
	if character_data and character_data.get("ch2_y3s1_inc_triggered"):
		_cutscene_running = true
		if player:
			player.can_move = false
			player.can_interact = false
		if dialogue_box:
			dialogue_box.start([
				{ "name": "Professor Token", "text": "You still have an INC (4.0) unresolved." },
				{ "name": "Professor Token", "text": "Take the removal exam now." }
			])
			await dialogue_box.dialogue_finished
			
		var passed = await _launch_removal_exam()
		if passed:
			character_data.ch2_y3s1_removal_passed = true
			character_data.ch2_y3s1_teaching_done = true
			character_data.ch2_y3s1_teaching_done_at = Time.get_datetime_string_from_system()
			character_data.ch2_y3s1_inc_triggered = false
			character_data.ch2_y3s1_final_grade = 3.0
			_dispatch_rewards()
			
			if dialogue_box:
				dialogue_box.start([
					{ "name": "Professor Token", "text": "You passed. Grade finalized at [color=#f0c674]3.0[/color]." },
					{ "name": "Professor Token", "text": "Do not fail me again." }
				])
				await dialogue_box.dialogue_finished
		else:
			character_data.ch2_y3s1_removal_passed = false
			character_data.ch2_y3s1_teaching_done = false
			character_data.ch2_y3s1_inc_triggered = false
			character_data.ch2_y3s1_retake_count += 1
			character_data.ch2_y3s1_current_module = 0
			character_data.ch2_y3s1_final_grade = 5.0
			
			if dialogue_box:
				dialogue_box.start([
					{ "name": "Professor Token", "text": "You failed the removal exam. Grade is [color=#f0c674]5.0[/color]." },
					{ "name": "Professor Token", "text": "You must retake my class from the beginning." }
				])
				await dialogue_box.dialogue_finished
		
		if player:
			player.can_move = true
			player.can_interact = true
		_cutscene_running = false
		return
	
	# ── Gate: Must complete Y1S1, Y1S2, Y2S1, AND Y2S2 first ─────
	var has_markup = character_data and character_data.ch2_y1s1_teaching_done
	var has_syntax = character_data and character_data.ch2_y1s2_teaching_done
	var has_view   = character_data and character_data.ch2_y2s1_teaching_done
	var has_query  = character_data and character_data.ch2_y2s2_teaching_done
	
	if not (has_markup and has_syntax and has_view and has_query):
		if dialogue_box:
			dialogue_box.start([
				{ "name": "Professor Token", "text": "Hold on. You're not cleared for this class." },
				{ "name": "Professor Token", "text": "You need to finish [color=#f0c674]Professor Markup[/color], [color=#f0c674]Professor Syntax[/color], [color=#f0c674]Professor View[/color], and [color=#f0c674]Professor Query[/color] first." },
				{ "name": "Professor Token", "text": "Security without foundations is reckless. Come back when you're ready." }
			])
		return
	
	# ── Post-completion dialogue ──────────────────────────────────
	if character_data and character_data.ch2_y3s1_teaching_done:
		if dialogue_box:
			dialogue_box.start([
				{ "name": "Professor Token", "text": "You've completed all my lessons for this semester." },
				{ "name": "Professor Token", "text": "[color=#f0c674]Forms[/color], [color=#f0c674]CSRF protection[/color], [color=#f0c674]user messages[/color]. Your apps are safer now." },
				{ "name": "Professor Token", "text": "Don't ever ship a form without validation. Ever." }
			])
		return
	
	# ── Retake dialogue ───────────────────────────────────────────
	if dialogue_box and character_data:
		var retake_count = character_data.ch2_y3s1_retake_count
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
			current_mod = character_data.ch2_y3s1_current_module
		
		var mod_names = ["Forms & Validation", "CSRF Protection", "Messages Framework"]
		var mod_label = mod_names[current_mod] if current_mod < mod_names.size() else "the lesson"
		
		var lines = [{
			"name": "Professor Token",
			"text": "Ready for the lecture on " + mod_label + "?",
			"choices": ["Yes", "Not yet"]
		}]
		
		dialogue_box.choice_selected.connect(_on_lecture_choice, CONNECT_ONE_SHOT)
		dialogue_box.start(lines)

func _on_lecture_choice(choice_index: int):
	print("ProfTokenController: choice_index = ", choice_index)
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
		current_module = character_data.ch2_y3s1_current_module
	
	_session_wrong_attempts = 0
	_session_hints_used = 0
	
	if is_learning_mode:
		current_module = 0
	
	# ─── DEBUG SKIP IDE ────────────────────────────────────────────
	# @TODO: CHANGE THIS TO false WHEN DONE TESTING
	var DEBUG_SKIP_IDE: bool = character_data.is_dev_skip("prof_token", false) if character_data else false
	# ─── END OF DEBUG SKIP IDE ────────────────────────────────────
	
	_challenge_canvas = null
	_challenge_ui = null
	
	# ─── Run modules from current progress ────────────────────────
	
	if current_module <= 0:
		await _play_module_1_forms(DEBUG_SKIP_IDE)
		if character_data:
			character_data.ch2_y3s1_current_module = 1
	
	if current_module <= 1:
		await _play_module_2_csrf(DEBUG_SKIP_IDE)
		if character_data:
			character_data.ch2_y3s1_current_module = 2
	
	if current_module <= 2:
		await _play_module_3_messages(DEBUG_SKIP_IDE)
		if character_data:
			character_data.ch2_y3s1_current_module = 3
	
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
		character_data.ch2_y3s1_wrong_attempts = _session_wrong_attempts
		character_data.ch2_y3s1_hints_used = _session_hints_used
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
				{ "name": "Professor Token", "text": "You survived the semester." },
				{ "name": "Professor Token", "text": "You now understand [color=#f0c674]form validation[/color], [color=#f0c674]CSRF protection[/color], and [color=#f0c674]user messaging[/color]." },
				{ "name": "Professor Token", "text": "These aren't optional features. They're the difference between a [color=#f0c674]secure app[/color] and a liability." },
				{ "name": "Professor Token", "text": "Semester complete. Stay vigilant." }
			])
			await dialogue_box.dialogue_finished
	
	# Mark complete
	if character_data and not is_learning_mode:
		character_data.ch2_y3s1_teaching_done = true
		character_data.ch2_y3s1_teaching_done_at = Time.get_datetime_string_from_system()
	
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
#  MODULE 1 — Forms & Validation (ModelForm, validation)
# ══════════════════════════════════════════════════════════════════════

func _play_module_1_forms(skip_ide: bool):
	dialogue_box = _get_dialogue_box()
	_before_teaching_slides()
	
	# ─── Teaching Slide 1: Django Forms ───────────────────────────
	_show_teaching_slide({
		"icon": "📋",
		"title": "Django Forms",
		"subtitle": "Handling user input safely",
		"bullets": [
			"Users will submit data through your app — [b]Forms[/b] handle that.",
			"Django's [b]Form[/b] class validates and cleans input automatically.",
			"[b]ModelForm[/b] links a form directly to a database Model.",
			"Never trust raw user input. [b]Always validate.[/b]"
		],
		"code": "from django import forms\nfrom .models import Student\n\nclass StudentForm(forms.ModelForm):\n    class Meta:\n        model = Student\n        fields = ['name', 'grade']",
		"faq": [
			{"q": "Why use Django Forms instead of raw HTML <input>?", "a": "Django Forms automatically validate user input, escape XSS, and render error messages."},
			{"q": "How do I check if submitted form data is valid?", "a": "Call form.is_valid() before reading form.cleaned_data."}
		],
		"header": "MODULE 1 — FORMS & VALIDATION",
		"header_icon": "🛡️",
		"slide_num": "1 / 6",
		"reference": "Source: Django 6.1 Docs (Ch. 3.4 & 3.22, pp. 329-370, 772-780) | https://docs.djangoproject.com/en/6.1/topics/forms/ | W3Schools: https://www.w3schools.com/django/django_forms.php"
	})
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor Token", "text": "Welcome to [color=#f0c674]Year 3[/color]. This is where your apps start dealing with the real world." },
			{ "name": "Professor Token", "text": "Users will input data. And they [color=#f0c674]will[/color] break your system." },
			{ "name": "Student", "text": "Break it how?" },
			{ "name": "Professor Token", "text": "Invalid data. Malicious input. Empty fields where you expected values." },
			{ "name": "Professor Token", "text": "This is why we use [color=#f0c674]Forms[/color]. They validate everything before it touches your database." },
			{ "name": "Student", "text": "So Django checks the data for us?" },
			{ "name": "Professor Token", "text": "If you use it properly. A [color=#f0c674]ModelForm[/color] connects directly to your Model." }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.2).timeout
	
	# ─── Teaching Slide 2: ModelForm Meta ─────────────────────────
	_show_teaching_slide({
		"icon": "⚙️",
		"title": "ModelForm Meta Class",
		"subtitle": "Linking Form to Model",
		"bullets": [
			"Every [b]ModelForm[/b] needs an inner [b]class Meta[/b].",
			"[b]model[/b] = which database table this form maps to.",
			"[b]fields[/b] = which columns the form exposes.",
			"Django auto-generates form fields from your Model definition."
		],
		"code": "class StudentForm(forms.ModelForm):\n    class Meta:\n        model = Student\n        fields = ['name', 'grade']",
		"snippet_preview": {
			"lang": "forms.py",
			"preview_title": "Rendered Form",
			"theme": "light",
			"bbcode": "[color=#1f2937][b]StudentForm[/b]\nName:  [ ____________ ]\nGrade: [ ____ ]\n[ Submit ][/color]"
		},
		"faq": [
			{"q": "What does class Meta tell a ModelForm?", "a": "Which model to mirror and which fields should appear in the form."},
			{"q": "How do you save a valid ModelForm to the DB?", "a": "Simply call form.save() after if form.is_valid():!"}
		],
		"header": "MODULE 1 — FORMS & VALIDATION",
		"header_icon": "🛡️",
		"slide_num": "2 / 6",
		"reference": "Source: Django 6.1 Docs (Ch. 3.4 & 3.22, pp. 329-370, 772-780) | https://docs.djangoproject.com/en/6.1/topics/forms/ | W3Schools: https://www.w3schools.com/django/django_forms.php"
	})
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor Token", "text": "The key to a [color=#f0c674]ModelForm[/color] is the inner [color=#f0c674]class Meta[/color]." },
			{ "name": "Professor Token", "text": "Inside Meta, you specify the [color=#f0c674]model[/color] and the [color=#f0c674]fields[/color] you want." },
			{ "name": "Student", "text": "So we don't have to define each form field manually?" },
			{ "name": "Professor Token", "text": "Exactly. Django reads your Model and builds the form for you." },
			{ "name": "Professor Token", "text": "Less code, fewer mistakes. That's the Django way." },
			{ "name": "Professor Token", "text": "Now define one yourself." }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.3).timeout
	
	await _run_slide_quick_check(
		"In a Django [b]ModelForm[/b], what does the [b]inner class Meta[/b] specify?",
		["The database engine password", "The linked model and form fields", "The CSS stylesheet path"],
		1,
		"class Meta binds the ModelForm to a specific model and lists its fields."
	)

	await _transition_from_teaching_to_ide(skip_ide)
	
	# ─── Coding Challenge ─────────────────────────────────────────
	if skip_ide:
		return
	
	var ui = await _ensure_challenge_ui()
	var ch_data = _make_challenge(
		"token_modelform", "Define a ModelForm", "python", "forms.py",
		["from django import forms", "from .models import Student", "", "class StudentForm(forms.ModelForm):", "    # Define the Meta class linking to the Student model", "    "],
		["In [b]forms.py[/b], configure StudentForm for the [b]Student[/b] model and expose the requested [b]name[/b] and [b]grade[/b] fields.", "Why: ModelForms can generate and validate form fields from model metadata."],
		"Type your code here...",
		[
			"    class Meta:\n        model = Student\n        fields = ['name', 'grade']",
			"    class Meta:\n        model = Student\n        fields = [\"name\", \"grade\"]"
		],
		"✅ ModelForm created successfully!\n  Linked to: Student\n  Fields: name, grade\n  Validation: Active",
		"forms.py: Check that StudentForm has a nested Meta configuration, links Student, and lists the requested fields.",
		[
			"Add the nested configuration class inside StudentForm.",
			"Link that configuration to the Student model already imported by the file.",
			"Expose only the two model fields required by the Step."
		])
	ch_data["validation_mode"] = "server_ast"
	ch_data["solution_code"] = "from django import forms\nfrom .models import Student\n\nclass StudentForm(forms.ModelForm):\n    class Meta:\n        model = Student\n        fields = ['name', 'grade']"
	
	ch_data["project_tree"] = {"venv": {}, "mysite": {"__init__.py": "file", "asgi.py": "file", "settings.py": "file", "urls.py": "file", "wsgi.py": "file", "manage.py": "file"}, "blog": {"__init__.py": "file", "admin.py": "file", "apps.py": "file", "models.py": "file", "tests.py": "file", "views.py": "file", "forms.py": "file", "templates": {"form.html": "file"}}, "api": {"__init__.py": "file", "urls.py": "file", "views.py": "file", "serializers.py": "file"}, ".env": "file"}
	ui.load_challenge(ch_data)
	_show_challenge_canvas()
	if ui.has_method("is_intro_active") and ui.is_intro_active():
		await ui.intro_dismissed
	ui.lock_typing(true)
	
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor Token", "text": "Use the ModelForm configuration area inside StudentForm." },
			{ "name": "Professor Token", "text": "Connect it to the model already imported, then expose only the fields requested in the task." }
		])
		await dialogue_box.dialogue_finished
	
	ui.lock_typing(false)
	
	await _await_challenge_done(ui)
	
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor Token", "text": "Good. Your form now maps directly to the database." },
			{ "name": "Professor Token", "text": "Django will validate every field before saving. No garbage gets through." },
			{ "name": "Professor Token", "text": "But validation alone isn't enough. We need to talk about [color=#f0c674]security[/color]." }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.3).timeout

# ══════════════════════════════════════════════════════════════════════
#  MODULE 2 — CSRF Protection (Security tokens)
# ══════════════════════════════════════════════════════════════════════

func _play_module_2_csrf(skip_ide: bool):
	dialogue_box = _get_dialogue_box()
	_before_teaching_slides()
	
	# ─── Teaching Slide 3: What is CSRF ───────────────────────────
	_show_teaching_slide({
		"icon": "🔒",
		"title": "CSRF Attacks",
		"subtitle": "Cross-Site Request Forgery",
		"bullets": [
			"[b]CSRF[/b] = a malicious site tricks your browser into submitting a form.",
			"The attacker exploits your [b]logged-in session[/b].",
			"Without protection, your app can't tell real submissions from fake ones.",
			"Django blocks this with a [b]CSRF token[/b] — a unique, secret key per form."
		],
		"header": "MODULE 2 — CSRF PROTECTION",
		"header_icon": "🔐",
		"slide_num": "3 / 6",
		"reference": "Source: Django 6.1 Docs (Ch. 3.19.3 & 6.7, pp. 744-750, 1466-1470) | https://docs.djangoproject.com/en/6.1/ref/csrf/"
	})
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor Token", "text": "Here's a question. How does your server know a form submission is [color=#f0c674]legitimate[/color]?" },
			{ "name": "Student", "text": "Because… the user clicked submit?" },
			{ "name": "Professor Token", "text": "Wrong. A malicious website can submit forms to YOUR server using YOUR user's session." },
			{ "name": "Professor Token", "text": "This is called a [color=#f0c674]CSRF attack[/color]. Cross-Site Request Forgery." },
			{ "name": "Student", "text": "That sounds terrifying." },
			{ "name": "Professor Token", "text": "It is. Which is why Django has built-in protection." }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.2).timeout
	
	# ─── Teaching Slide 4: CSRF Token ─────────────────────────────
	_show_teaching_slide({
		"icon": "🎫",
		"title": "The CSRF Token",
		"subtitle": "No token, no trust",
		"bullets": [
			"Add [b]{% csrf_token %}[/b] inside every POST form.",
			"Django generates a [b]unique token[/b] for each user session.",
			"The server verifies the token on submission.",
			"If the token is [b]missing or wrong[/b], the request is rejected."
		],
		"code": "<form method=\"POST\">\n    {% csrf_token %}\n    {{ form.as_p }}\n    <button type=\"submit\">Save</button>\n</form>",
		"snippet_preview": {
			"lang": "form.html",
			"preview_title": "Rendered HTML",
			"theme": "dark",
			"bbcode": "[color=#7ee787]<input type=\"hidden\" name=\"csrfmiddlewaretoken\" value=\"k9xP2m...\">[/color]"
		},
		"faq": [
			{"q": "What happens if I omit {% csrf_token %} in a POST form?", "a": "Django rejects the submission with a 403 Forbidden (CSRF verification failed) error."},
			{"q": "Do GET forms need a CSRF token?", "a": "No, CSRF protection applies to state-changing requests like POST, PUT, and DELETE."}
		],
		"header": "MODULE 2 — CSRF PROTECTION",
		"header_icon": "🔐",
		"slide_num": "4 / 6",
		"reference": "Source: Django 6.1 Docs (Ch. 3.19.3 & 6.7, pp. 744-750, 1466-1470) | https://docs.djangoproject.com/en/6.1/ref/csrf/"
	})
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor Token", "text": "The fix is simple. One line." },
			{ "name": "Professor Token", "text": "Add [color=#f0c674]{% csrf_token %}[/color] inside every POST form." },
			{ "name": "Student", "text": "That's it?" },
			{ "name": "Professor Token", "text": "That's it. But forget it, and your form is wide open." },
			{ "name": "Professor Token", "text": "[color=#f0c674]No token, no trust.[/color] Remember that." },
			{ "name": "Professor Token", "text": "Now add the token to a form." }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.3).timeout
	
	await _run_slide_fill_blank(
		"<form method=\"post\">\n    {% [ ____ ] %}\n</form>",
		"<form method=\"post\">\n    {% csrf_token %}\n</form>",
		["csrf_token", "extends", "for"],
		0,
		"Goal: Add [b]CSRF protection[/b] to this HTML POST form"
	)

	await _transition_from_teaching_to_ide(skip_ide)
	
	# ─── Coding Challenge ─────────────────────────────────────────
	if skip_ide:
		return
	
	var ui = await _ensure_challenge_ui()
	var ch_data = _make_challenge(
		"token_csrf", "Add CSRF Protection", "html", "form.html",
		["<form method=\"POST\">", "    <!-- Add the CSRF token below -->", "    ", "    {{ form.as_p }}", "    <button type=\"submit\">Save</button>", "</form>"],
		["In [b]form.html[/b], protect the provided [b]POST[/b] form with Django's CSRF template tag.", "Why: Django checks the token when a state-changing form is submitted."],
		"Type the template tag here...",
		[
			"{% csrf_token %}",
			"{%csrf_token%}",
			"{% csrf_token%}",
			"{%csrf_token %}"
		],
		"✅ CSRF token added!\n  Form is now protected against Cross-Site Request Forgery.\n  Token: Unique per session, verified on submit.",
		"form.html: Check that the POST form contains Django's CSRF template tag before its closing tag.",
		[
			"Django template tags have a distinct delimiter from ordinary HTML.",
			"The required protection tag is named for the request-forgery risk it prevents.",
			"Place Django's protection tag inside the POST form, before its submitted fields."
		])
	ch_data["validation_mode"] = "server_ast"
	ch_data["solution_code"] = "<form method=\"POST\">\n    {% csrf_token %}\n    {{ form.as_p }}\n    <button type=\"submit\">Save</button>\n</form>"
	
	ch_data["project_tree"] = {"venv": {}, "mysite": {"__init__.py": "file", "asgi.py": "file", "settings.py": "file", "urls.py": "file", "wsgi.py": "file", "manage.py": "file"}, "blog": {"__init__.py": "file", "admin.py": "file", "apps.py": "file", "models.py": "file", "tests.py": "file", "views.py": "file", "forms.py": "file", "templates": {"form.html": "file"}}, "api": {"__init__.py": "file", "urls.py": "file", "views.py": "file", "serializers.py": "file"}, ".env": "file"}
	ui.load_challenge(ch_data)
	_show_challenge_canvas()
	if ui.has_method("is_intro_active") and ui.is_intro_active():
		await ui.intro_dismissed
	ui.lock_typing(true)
	
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor Token", "text": "This POST form needs Django's built-in request-forgery protection." },
			{ "name": "Professor Token", "text": "Place the template tag inside the form so Django can verify the submission." }
		])
		await dialogue_box.dialogue_finished
	
	ui.lock_typing(false)
	
	await _await_challenge_done(ui)
	
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor Token", "text": "Good. Your form is now [color=#f0c674]protected[/color]." },
			{ "name": "Professor Token", "text": "Every POST form. Every time. No exceptions." },
			{ "name": "Professor Token", "text": "Now we need to talk about communicating [color=#f0c674]back[/color] to the user." }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.3).timeout

# ══════════════════════════════════════════════════════════════════════
#  MODULE 3 — Messages Framework (User feedback)
# ══════════════════════════════════════════════════════════════════════

func _play_module_3_messages(skip_ide: bool):
	dialogue_box = _get_dialogue_box()
	_before_teaching_slides()
	
	# ─── Teaching Slide 5: Messages Framework ─────────────────────
	_show_teaching_slide({
		"icon": "💬",
		"title": "Messages Framework",
		"subtitle": "Talking back to the user",
		"bullets": [
			"After a user action, they need [b]feedback[/b] — success, error, warning.",
			"Django's [b]messages[/b] framework handles this cleanly.",
			"[b]messages.success(request, 'Saved!')[/b] queues a success message.",
			"Messages are displayed once, then automatically cleared."
		],
		"code": "from django.contrib import messages\n\ndef save_student(request):\n    # After saving...\n    messages.success(request, 'Student saved!')",
		"header": "MODULE 3 — MESSAGES FRAMEWORK",
		"header_icon": "📢",
		"slide_num": "5 / 6",
		"reference": "Source: Django 6.1 Docs (Ch. 3.4 & 3.22, pp. 329-370, 772-780) | https://docs.djangoproject.com/en/6.1/topics/forms/ | W3Schools: https://www.w3schools.com/django/django_forms.php"
	})
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor Token", "text": "Your form works. It validates. It's secure." },
			{ "name": "Professor Token", "text": "But after a user submits data… what happens?" },
			{ "name": "Student", "text": "The page refreshes?" },
			{ "name": "Professor Token", "text": "And the user has [color=#f0c674]no idea[/color] if it worked or failed." },
			{ "name": "Professor Token", "text": "Systems must communicate clearly. That's what the [color=#f0c674]messages framework[/color] does." },
			{ "name": "Professor Token", "text": "Success. Error. Warning. Info. One line of code each." }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.2).timeout
	
	# ─── Teaching Slide 6: Message Types ──────────────────────────
	_show_teaching_slide({
		"icon": "📊",
		"title": "Message Types",
		"subtitle": "Contextual user feedback",
		"bullets": [
			"[b]messages.success(request, '...')[/b] — green, positive feedback.",
			"[b]messages.error(request, '...')[/b] — red, something went wrong.",
			"[b]messages.warning(request, '...')[/b] — yellow, caution.",
			"[b]messages.info(request, '...')[/b] — blue, neutral information."
		],
		"code": "messages.success(request, 'Saved!')\nmessages.error(request, 'Invalid data.')\nmessages.warning(request, 'Check inputs.')\nmessages.info(request, 'Welcome back.')",
		"snippet_preview": {
			"lang": "views.py",
			"preview_title": "Flash Banners",
			"theme": "dark",
			"bbcode": "[color=#7ee787]✓ Saved successfully![/color]\n[color=#f59e0b]⚠ Check your inputs[/color]\n[color=#f87171]✕ Permission denied[/color]"
		},
		"faq": [
			{"q": "How long does a Django message last?", "a": "It is stored once in the session/cookie and cleared as soon as the next page renders it."},
			{"q": "How do templates display messages?", "a": "Loop over {% for message in messages %} in your base template."}
		],
		"header": "MODULE 3 — MESSAGES FRAMEWORK",
		"header_icon": "📢",
		"slide_num": "6 / 6",
		"reference": "Source: Django 6.1 Docs (Ch. 3.4 & 3.22, pp. 329-370, 772-780) | https://docs.djangoproject.com/en/6.1/topics/forms/ | W3Schools: https://www.w3schools.com/django/django_forms.php"
	})
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor Token", "text": "There are four types: [color=#f0c674]success[/color], [color=#f0c674]error[/color], [color=#f0c674]warning[/color], and [color=#f0c674]info[/color]." },
			{ "name": "Professor Token", "text": "Each carries a different meaning to the user." },
			{ "name": "Student", "text": "So we just call messages.success and it shows up?" },
			{ "name": "Professor Token", "text": "Yes. Django queues the message and delivers it on the next page render." },
			{ "name": "Professor Token", "text": "Now write one." }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.3).timeout
	
	await _run_slide_quick_check(
		"Which Django messages helper creates a [b]green confirmation banner[/b] after saving?",
		["messages.error(request, ...)", "messages.success(request, ...)", "messages.debug(request, ...)"],
		1,
		"messages.success() tags the flash message with the success level."
	)

	await _transition_from_teaching_to_ide(skip_ide)
	
	# ─── Coding Challenge ─────────────────────────────────────────
	if skip_ide:
		return
	
	var ui = await _ensure_challenge_ui()
	var ch_data = _make_challenge(
		"token_messages", "Send a Success Message", "python", "views.py",
		["from django.contrib import messages", "", "def save_student(request):", "    # Student saved successfully!", "    # Send a success message to the user", "    "],
		["In [b]views.py[/b], queue a [b]success-level[/b] message for the request after the student is saved.", "Why: Django's messages framework displays one-time feedback to the user on the next page."],
		"Type your code here...",
		[
			"messages.success(request, 'Saved!')",
			"messages.success(request, \"Saved!\")",
			"messages.success(request,'Saved!')",
			"messages.success(request,\"Saved!\")"
		],
		"✅ Message queued!\n  Type: SUCCESS\n  Text: \"Saved!\"\n  Will display on next page render.",
		"views.py: Check the success-message call, its request and text arguments, and its placement inside save_student.",
		[
			"The messages framework is already imported; use its helper for successful actions.",
			"The helper needs the current request and the confirmation text.",
			"Keep the call inside save_student and use the success text specified in the Step."
		])
	ch_data["validation_mode"] = "server_ast"
	ch_data["solution_code"] = "from django.contrib import messages\n\ndef save_student(request):\n    messages.success(request, 'Saved!')"
	
	ch_data["project_tree"] = {"venv": {}, "mysite": {"__init__.py": "file", "asgi.py": "file", "settings.py": "file", "urls.py": "file", "wsgi.py": "file", "manage.py": "file"}, "blog": {"__init__.py": "file", "admin.py": "file", "apps.py": "file", "models.py": "file", "tests.py": "file", "views.py": "file", "forms.py": "file", "templates": {"form.html": "file"}}, "api": {"__init__.py": "file", "urls.py": "file", "views.py": "file", "serializers.py": "file"}, ".env": "file"}
	ui.load_challenge(ch_data)
	_show_challenge_canvas()
	if ui.has_method("is_intro_active") and ui.is_intro_active():
		await ui.intro_dismissed
	ui.lock_typing(true)
	
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor Token", "text": "Give the user a success-level confirmation after the save completes." },
			{ "name": "Professor Token", "text": "Use the provided request and a short confirmation message in the view." }
		])
		await dialogue_box.dialogue_finished
	
	ui.lock_typing(false)
	
	await _await_challenge_done(ui)
	
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor Token", "text": "Well done." },
			{ "name": "Professor Token", "text": "Your apps can now [color=#f0c674]validate input[/color], [color=#f0c674]prevent attacks[/color], and [color=#f0c674]communicate with users[/color]." },
			{ "name": "Professor Token", "text": "That's all three pillars of this semester. You've earned your place in Year 3." }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.3).timeout


# ══════════════════════════════════════════════════════════════════════
#  HELPERS — Identical to Professor Query / View pattern
# ══════════════════════════════════════════════════════════════════════

const GUIDED_CHALLENGE_STEPS := {
	"token_modelform": [{"id": "meta", "title": "Add the form configuration", "description": "Add the ModelForm configuration inside the provided form class.", "trigger": "code_contains", "validator_value": "(?m)^[ \\t]{4,}class\\s+Meta\\s*:", "hints": ["A ModelForm reads its setup from a nested configuration class.", "Keep the configuration indented inside StudentForm.", "Python uses indentation to show that one class is nested inside another."]}, {"id": "model", "title": "Connect the model", "description": "Connect the form to the already imported [b]Student[/b] model.", "trigger": "code_contains", "validator_value": "(?m)^[ \\t]{8,}model\\s*=\\s*Student\\s*$", "hints": ["The form should be based on the existing student data model.", "The Meta configuration has a setting for selecting its model.", "Use the imported Student class as that setting's value."]}, {"id": "fields", "title": "Choose the exposed fields", "description": "Expose [b]name[/b] and [b]grade[/b] through the form's field collection.", "trigger": "code_contains", "validator_value": "(?m)^[ \\t]{8,}fields\\s*=\\s*(?:\\[\\s*['\\\"]name['\\\"]\\s*,\\s*['\\\"]grade['\\\"]\\s*,?\\s*\\]|\\(\\s*['\\\"]name['\\\"]\\s*,\\s*['\\\"]grade['\\\"]\\s*,?\\s*\\))\\s*$", "hints": ["The Meta class controls which model fields the form exposes.", "The task names two fields; list them as strings in a Python collection.", "Check both requested field names and their order in the task."]}],
	"token_csrf": [{"id": "post_form", "title": "Locate the POST form", "description": "Keep the existing form configured to submit with the state-changing method.", "trigger": "code_contains", "validator_value": "(?is)<form\\b[^>]*\\bmethod\\s*=\\s*(?:\\\"post\\\"|'post'|post(?:\\s|>))[^>]*>", "hints": ["CSRF checks protect state-changing form submissions.", "This exercise already supplies a form that submits data.", "Confirm that the form uses POST before adding its protection."]}, {"id": "token_tag", "title": "Add Django's protection tag", "description": "Add Django's built-in template tag for CSRF protection.", "trigger": "code_contains", "validator_value": "\\{%\\s*csrf_token\\s*%\\}", "hints": ["Django template tags use their own delimiters.", "The required tag is named for the protection it provides.", "Use Django's documented CSRF template tag."]}, {"id": "inside_form", "title": "Place protection in the form", "description": "Place the tag between the opening and closing tags of the POST form.", "trigger": "code_contains", "validator_value": "(?is)<form[^>]*method\\s*=\\s*['\\\"]?post[^>]*>[\\s\\S]*?\\{%\\s*csrf_token\\s*%\\}[\\s\\S]*?</form>", "hints": ["The browser submits the content between the form tags.", "Django must be able to render the token as part of that form.", "Check the tag's position relative to the closing form tag."]}],
	"token_messages": [{"id": "view", "title": "Work in the provided view", "description": "Add the success feedback in the existing [b]save_student[/b] view.", "trigger": "code_contains", "validator_value": "(?m)^def\\s+save_student\\s*\\(\\s*request\\s*\\)\\s*:", "hints": ["The starter file already contains the view for this action.", "The request object is available as a view parameter.", "Place the new statement in the existing function body."]}, {"id": "level", "title": "Choose the feedback level", "description": "Use the message level for a successful action.", "trigger": "code_contains", "validator_value": "messages\\.success\\s*\\(\\s*request\\s*,", "hints": ["Django provides different message levels for different outcomes.", "This operation completed successfully, so use a positive confirmation level.", "Look at the success helper in the messages framework."]}, {"id": "text", "title": "Include the confirmation", "description": "Show the confirmation text [b]Saved![/b] after the save succeeds.", "trigger": "code_contains", "validator_value": "(?m)^[ \\t]+messages\\.success\\s*\\(\\s*request\\s*,\\s*['\\\"]Saved!['\\\"]\\s*\\)\\s*$", "hints": ["A message call needs the request and the text the user will see.", "Use the short confirmation specified by the challenge.", "Check that the call is indented within save_student."]}]
}


const CHALLENGE_SOURCES := {
	"token_modelform": "Django 6.1 Docs (Ch. 3.4, pp. 364-370) | https://docs.djangoproject.com/en/6.1/topics/forms/modelforms/",
	"token_csrf": "Django 6.1 Docs (Ch. 3.19.3, pp. 744-746) | https://docs.djangoproject.com/en/6.1/ref/csrf/",
	"token_messages": "Django 6.1 Docs (Ch. 3.22, pp. 772-780) | https://docs.djangoproject.com/en/6.1/ref/contrib/messages/"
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
	_teaching_canvas.name = "ProfTokenTeachingCanvas"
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
			{ "name": "Professor Token", "text": "Quick check on this snippet — pick the missing keyword chip to complete it!" }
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
			{ "name": "Professor Token", "text": "Before we jump into coding, let's do a quick check on what we just covered!" }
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
		header_icon.text = slide_data.get("header_icon", "🛡️")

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
		var name_color = "#a3c4f3" if speaker == "Professor Token" else "#c8e6c9"
		if challenge_active and (
			text.find("\n") != -1
			or text.find("{%") != -1
			or text.find("%}") != -1
			or text.find("csrf") != -1
			or text.find("<form") != -1
			or text.find("method=") != -1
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
	print("[DEBUG] Prof Token: Wrong attempt #", _session_wrong_attempts, "! Added to raw grade: +", deduction_wrong_attempt, " (Total added: ", minus_grade, ")")

func _on_hint_used() -> void:
	_session_hints_used += 1
	var minus_grade = _session_hints_used * deduction_hint_used
	print("[DEBUG] Prof Token: Hint used #", _session_hints_used, "! Added to raw grade: +", deduction_hint_used, " (Total added: ", minus_grade, ")")

func _evaluate_and_finalize_grade() -> String:

	var final_grade = GradeCalculator.compute_grade(_session_wrong_attempts, _session_hints_used, deduction_wrong_attempt, deduction_hint_used)

	if is_learning_mode:
		character_data.update_learning_mode_grade("token", final_grade)
		await _autosave_progress()
		if dialogue_box:
			dialogue_box.start([
				{ "name": "Professor Token", "text": "Learning mode session complete. Grade is %s." % GradeCalculator.grade_to_label(final_grade) }
			])
			await dialogue_box.dialogue_finished
		return "learning"
	if character_data:
		character_data.ch2_y3s1_final_grade = final_grade

	print("--- DEBUG TOKEN GRADE EVALUATION ---")
	print("Wrong Attempts: ", _session_wrong_attempts, " | Hints Used: ", _session_hints_used)
	print("Raw Computed Grade: ", final_grade, " (", GradeCalculator.grade_to_label(final_grade), ")")
	print("------------------------------------")

	dialogue_box = _get_dialogue_box()

	if GradeCalculator.is_passing(final_grade):
		if character_data:
			character_data.ch2_y3s1_teaching_done = true
			character_data.ch2_y3s1_teaching_done_at = Time.get_datetime_string_from_system()
		_dispatch_rewards()
		if dialogue_box:
			dialogue_box.start([
				{ "name": "Professor Token", "text": "Forms validate. CSRF tokens present. Final grade: [color=#f0c674]" + GradeCalculator.grade_to_label(final_grade) + "[/color]." },
				{ "name": "Professor Token", "text": "These aren't optional features. They're the difference between a secure app and a liability." }
			])
			await dialogue_box.dialogue_finished
		await _autosave_progress()
		return "pass"

	elif GradeCalculator.is_inc(final_grade):
		if character_data:
			character_data.ch2_y3s1_inc_triggered = true
		if player:
			player.can_move = false
			player.can_interact = false
		if dialogue_box:
			dialogue_box.start([
				{ "name": "Professor Token", "text": "Your endpoints are exposed. Your validation has holes." },
				{ "name": "Professor Token", "text": "You are receiving an INC (4.0)." },
				{ "name": "Professor Token", "text": "Take the removal exam now. Prove you understand security basics." }
			])
			await dialogue_box.dialogue_finished

		var passed = await _launch_removal_exam()
		if passed:
			if character_data:
				character_data.ch2_y3s1_final_grade = 3.0
				character_data.ch2_y3s1_removal_passed = true
				character_data.ch2_y3s1_teaching_done = true
				character_data.ch2_y3s1_teaching_done_at = Time.get_datetime_string_from_system()
				character_data.ch2_y3s1_inc_triggered = false
			_dispatch_rewards()
			if dialogue_box:
				dialogue_box.start([
					{ "name": "Professor Token", "text": "You passed the removal exam. Final grade: [color=#f0c674]3.0[/color]." },
					{ "name": "Professor Token", "text": "Harden your defenses before next semester." }
				])
				await dialogue_box.dialogue_finished
			await _autosave_progress()
			return "inc_pass"
		else:
			if character_data:
				character_data.ch2_y3s1_final_grade = 5.0
				character_data.ch2_y3s1_removal_passed = false
				character_data.ch2_y3s1_teaching_done = false
				character_data.ch2_y3s1_inc_triggered = false
				character_data.ch2_y3s1_retake_count += 1
				character_data.ch2_y3s1_current_module = 0
			if dialogue_box:
				dialogue_box.start([
					{ "name": "Professor Token", "text": "You failed the removal exam. Final grade: [color=#f0c674]5.0[/color]." },
					{ "name": "Professor Token", "text": "You must retake my class from the beginning." }
				])
				await dialogue_box.dialogue_finished
			await _autosave_progress()
			return "inc_fail"

	else:
		if character_data:
			character_data.ch2_y3s1_final_grade = 5.0
			character_data.ch2_y3s1_retake_count += 1
			character_data.ch2_y3s1_current_module = 0
			character_data.ch2_y3s1_teaching_done = false
		if dialogue_box:
			dialogue_box.start([
				{ "name": "Professor Token", "text": "Your code is a massive security risk. Final grade: [color=#f0c674]5.0 (FAILED)[/color]." },
				{ "name": "Professor Token", "text": "You must retake all modules from the beginning." }
			])
			await dialogue_box.dialogue_finished
		await _autosave_progress()
		return "fail"

func _dispatch_rewards() -> void:
	if not character_data: return
	var retake = character_data.ch2_y3s1_retake_count
	var credits_reward = 0
	match retake:
		0: credits_reward = reward_credits_retake_0
		1: credits_reward = reward_credits_retake_1
		2: credits_reward = reward_credits_retake_2
		3: credits_reward = reward_credits_retake_3
		_: credits_reward = reward_credits_retake_4_plus
	character_data.add_credits(credits_reward)
	print("ProfTokenController: Dispatched %d credits for retake %d" % [credits_reward, retake])

func _launch_removal_exam() -> bool:
	var canvas = CanvasLayer.new()
	canvas.layer = 75
	get_tree().current_scene.add_child(canvas)

	var quiz_instance = REMOVAL_QUIZ_SCENE.instantiate()
	quiz_instance.pass_score = removal_pass_score
	quiz_instance.quiz_count = 5
	
	quiz_instance.all_questions = [
		{
			"question": "What class links a form directly to a database model in Django?",
			"options": ["A) LinkedForm", "B) DatabaseForm", "C) ModelForm", "D) DataForm"],
			"correct": 2
		},
		{
			"question": "Which attribute inside the Meta class designates the exposed columns?",
			"options": ["A) columns", "B) fields", "C) layout", "D) inputs"],
			"correct": 1
		},
		{
			"question": "How do you protect a POST form against Cross-Site Request Forgery in a template?",
			"options": ["A) {% secure_form %}", "B) {{ csrf }}", "C) <csrf_protect>", "D) {% csrf_token %}"],
			"correct": 3
		},
		{
			"question": "What happens if you omit the CSRF token from a Django POST form?",
			"options": ["A) HTTP 403 Forbidden Error", "B) Submits without issue", "C) Removes malicious data", "D) Shows terminal warning"],
			"correct": 0
		},
		{
			"question": "Which function is used to queue positive feedback in the built-in messages framework?",
			"options": ["A) messages.info()", "B) messages.success()", "C) messages.positive()", "D) messages.alert()"],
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
