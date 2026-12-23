# ch1_internet_cafe_controller.gd — SpaghettiGuyNPC cutscene controller
# Attach to SpaghettiGuyNPC (CharacterBody2D) in internet_cafe_map_cutscene.tscn
extends CharacterBody2D

signal learning_mode_finished

const CHAT_BUBBLE_SCENE = preload("res://Scenes/UI/chat_bubble.tscn")
const DIALOGUE_BOX_SCENE = preload("res://Scenes/UI/dialogue_box.tscn")
const CODING_UI_SCENE = preload("res://Scenes/Games/coding_challenge_ui.tscn")

func _get_gendered_texture(full_path: String) -> Texture2D:
	var prefix = "Female_" if character_data and character_data.selected_gender == "female" else "Male_"
	var last_slash = full_path.rfind("/")
	var folder = full_path.substr(0, last_slash + 1)
	var file_name = full_path.substr(last_slash + 1)
	var tex = load(folder + prefix + file_name)
	if not tex:
		if prefix == "Female_":
			push_warning("Missing female cutscene image: " + folder + prefix + file_name)
		tex = load(full_path) # Fallback
	if not tex and prefix == "Female_":
		tex = load(folder + "Male_" + file_name)
	return tex

@onready var character_data = get_node("/root/CharacterData")
@onready var interaction_label: Label = $Label

var player: Node2D = null
var spaghetti_guy: Node2D = null
var dialogue_box = null

var _cutscene_running: bool = false
var is_learning_mode: bool = false
var _teaching_canvas: CanvasLayer = null
var _challenge_ui = null
var _dialogue_log: Array = []  # stores all dialogue lines shown during cutscene
var _log_overlay: CanvasLayer = null  # dialogue log overlay UI
var _ask_overlay: CanvasLayer = null  # beginner FAQ overlay UI

# ── Interaction System (matches dialogue_interactable.gd) ─────────────

var player_is_inside: bool = false
var _label_tween: Tween = null

func _ready():
	if is_learning_mode:
		return
	spaghetti_guy = self

	if interaction_label:
		interaction_label.text = "(F) to Talk"
		interaction_label.visible = false
		interaction_label.modulate.a = 0.0

	_create_interaction_area()

func _create_interaction_area():
	var area = Area2D.new()
	area.name = "InteractableArea"
	area.collision_layer = 1
	area.collision_mask = 0

	var shape = CollisionShape2D.new()
	var circle = CircleShape2D.new()
	circle.radius = 30.0
	shape.shape = circle
	area.add_child(shape)

	var s = GDScript.new()
	s.source_code = "extends Area2D\n\nfunc interact():\n\tget_parent().interact()\n"
	s.reload()
	area.set_script(s)
	add_child(area)

	area.body_entered.connect(_on_body_entered)
	area.body_exited.connect(_on_body_exited)

	var qm = get_node_or_null("/root/QuestManager")
	if qm and qm.has_method("refresh_ch1_internet_cafe_quest"):
		qm.refresh_ch1_internet_cafe_quest()

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		player_is_inside = true
		player = body
		_show_label()

func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		player_is_inside = false
		_hide_label()

func interact():
	if _cutscene_running:
		return

	if character_data.ch1_spaghetti_guy_cutscene_done:
		dialogue_box = _get_dialogue_box()
		if dialogue_box:
			dialogue_box.start([{"name": "Spaghetti Guy", "text": "Hey! Keep practicing Python — you're doing great! 😄"}])
		return

	_cutscene_running = true
	_start_cutscene()

# ── CUTSCENE ──────────────────────────────────────────────────────────

func _start_cutscene():
	var audio_manager = get_node_or_null("/root/AudioManager")
	if audio_manager and audio_manager.has_method("play_track"):
		audio_manager.play_track("SPAGHETTI_MAN_CUTSCENE")

	if not player:
		var players = get_tree().get_nodes_in_group("player")
		if players.size() > 0:
			player = players[0]

	var qm = get_node_or_null("/root/QuestManager")
	if qm:
		qm.hide_quest()

	dialogue_box = _get_dialogue_box()

	var pname = "You"
	if character_data and character_data.player_name != "":
		pname = character_data.player_name

	# Freeze player
	if player:
		player.can_move = false
		player.can_interact = false
		player.block_ui_input = true  # Block inventory/laptop during cutscene
		player.set_physics_process(false)
		if "current_dir" in player and player.has_method("play_idle_animation"):
			player.play_idle_animation(player.current_dir)
		elif player.has_node("AnimatedSprite2D"):
			var sprite = player.get_node("AnimatedSprite2D")
			if "current_dir" in player:
				sprite.play("player_idle_" + player.current_dir)

	# ─── PHASE 1: Initial Encounter ────────────────────────────────

	var b1 = _start_bubble_on(player, [
		{ "name": pname, "text": "Hey, have you seen the owner? I wanna use one of the PCs." }
	])
	if b1: await b1.dialogue_finished
	await get_tree().create_timer(0.2).timeout

	var b2 = _start_bubble_on(spaghetti_guy, [
		{ "name": "Spaghetti Guy", "text": "Oh, the owner? He just stepped out for a bit." },
		{ "name": "Spaghetti Guy", "text": "Said he'd be back soon — just grabbed something real quick." }
	])
	if b2: await b2.dialogue_finished
	await get_tree().create_timer(0.2).timeout

	var b3 = _start_bubble_on(player, [
		{ "name": pname, "text": "Ah alright, guess I'll just wait then." }
	])
	if b3: await b3.dialogue_finished
	await get_tree().create_timer(0.3).timeout

	# ─── PHASE 2: Visual Novel Scenes ──────────────────────────────

	_show_fullscreen_image(_get_gendered_texture("res://Textures/Spag_guy_at_internet_cafe_scenes/Notices_Coding.png"))

	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": pname, "text": "Wait... is that code on your screen?" },
			{ "name": pname, "text": "What are you working on?" },
			{ "name": "Spaghetti Guy", "text": "Oh this? Yeah! I'm building something pretty cool." }
		])
		await dialogue_box.dialogue_finished
	await get_tree().create_timer(0.3).timeout

	_show_fullscreen_image(_get_gendered_texture("res://Textures/Spag_guy_at_internet_cafe_scenes/Showing_Coding.png"))

	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Spaghetti Guy", "text": "I'm actually a college student. [color=#f0c674]IT major[/color]!" },
			{ "name": "Spaghetti Guy", "text": "Right now I'm coding the [color=#f0c674]backend[/color] for my personal website." },
			{ "name": "Spaghetti Guy", "text": "It's all in [color=#f0c674]Python[/color] — using a framework called [color=#f0c674]Django[/color]." },
			{ "name": pname, "text": "Whoa, that's awesome! That looks so complicated though..." },
			{ "name": "Spaghetti Guy", "text": "Haha, it looks scary at first, but it's actually pretty fun once you get the hang of it!" },
			{ "name": pname, "text": "I've always wanted to learn how to [color=#f0c674]code[/color]... I just never knew where to start." },
			{ "name": "Spaghetti Guy", "text": "Well, you're in luck! [color=#f0c674]Python[/color] is actually the best language to start with." }
		])
		await dialogue_box.dialogue_finished

		# Interactive VN choice before opening the laptop
		var vn_choice: int = 2
		var _on_vn_choice := func(idx: int):
			vn_choice = idx
		dialogue_box.choice_selected.connect(_on_vn_choice, CONNECT_ONE_SHOT)
		_show_dialogue_with_log(dialogue_box, [{
			"name": pname,
			"text": "Wait, before we jump in...",
			"choices": ["What's a backend?", "Is Python hard?", "Let's code!"]
		}])
		await dialogue_box.dialogue_finished

		if vn_choice == 0:
			_show_dialogue_with_log(dialogue_box, [
				{ "name": pname, "text": "Wait — what's a [color=#f0c674]backend[/color]?" },
				{ "name": "Spaghetti Guy", "text": "Think of a restaurant! The frontend is the menu you see, and the [color=#f0c674]backend[/color] is the kitchen." },
				{ "name": "Spaghetti Guy", "text": "It handles accounts, saves your data, and sends the right info back to the screen!" }
			])
		elif vn_choice == 1:
			_show_dialogue_with_log(dialogue_box, [
				{ "name": pname, "text": "Is [color=#f0c674]Python[/color] hard to learn?" },
				{ "name": "Spaghetti Guy", "text": "Not at all! Python reads almost like plain English — no scary curly braces or semicolons." },
				{ "name": "Spaghetti Guy", "text": "If you can read a sentence, you can pick up Python basics in minutes!" }
			])
		else:
			_show_dialogue_with_log(dialogue_box, [
				{ "name": pname, "text": "Alright, I'm hyped — let's try coding!" },
				{ "name": "Spaghetti Guy", "text": "Haha, love the energy! Let's get your hands on some real code!" }
			])
		await dialogue_box.dialogue_finished

	# ─── PHASE 3: Teaching Offer ───────────────────────────────────

	_hide_fullscreen_image()
	await get_tree().create_timer(0.3).timeout

	var b4 = _start_bubble_on(spaghetti_guy, [
		{ "name": "Spaghetti Guy", "text": "Hey, tell you what..." },
		{ "name": "Spaghetti Guy", "text": "Since we're both waiting for the owner anyway..." },
		{ "name": "Spaghetti Guy", "text": "Want me to teach you some [color=#f0c674]Python basics[/color]? It won't take long!" }
	])
	if b4: await b4.dialogue_finished
	await get_tree().create_timer(0.2).timeout

	var b5 = _start_bubble_on(player, [
		{ "name": pname, "text": "Really? You'd do that?" },
		{ "name": pname, "text": "Sure! I actually have my laptop with me right here." },
		{ "name": pname, "text": "We can try it out while we wait for the owner!" }
	])
	if b5: await b5.dialogue_finished
	await get_tree().create_timer(0.3).timeout
	
	# ─── DEBUG SKIP IDE ────────────────────────────────────────────
	var DEBUG_SKIP_IDE: bool = character_data.is_dev_skip("spaghetti_ide", false) if character_data else false
	if DEBUG_SKIP_IDE:
		await _play_completion_sequence(pname)
		return
	# ─── END OF DEBUG SKIP IDE ────────────────────────────────────────────
	
	# ─── PHASE 4: Guided Coding Challenges ─────────────────────────
	await _run_guided_ide_challenges()

	await get_tree().create_timer(0.3).timeout

	await _play_completion_sequence(pname)


func start_learning_mode(dbox) -> void:
	is_learning_mode = true
	dialogue_box = dbox
	_dialogue_log.clear()
	await _run_guided_ide_challenges()
	learning_mode_finished.emit()


func _run_guided_ide_challenges() -> void:
	# The IDE opens and STAYS OPEN. Spaghetti Guy guides via dialogue
	# box ON TOP of the IDE. Player types code. Rinse and repeat.

	var canvas_layer = CanvasLayer.new()
	canvas_layer.layer = 50
	canvas_layer.name = "ChallengeCanvasLayer"
	get_tree().current_scene.add_child(canvas_layer)

	var ui = CODING_UI_SCENE.instantiate()
	ui.hide_close_button = true
	canvas_layer.add_child(ui)
	_challenge_ui = ui

	# Wait one frame for the UI's _ready() to finish connecting signals
	await get_tree().process_frame

	# CRITICAL: Disconnect the Continue button's default handler
	# which calls queue_free() — we need the UI to persist across challenges
	if ui.continue_button.pressed.is_connected(ui._on_continue_pressed):
		ui.continue_button.pressed.disconnect(ui._on_continue_pressed)
	ui.close_button.visible = false
	ui.continue_button.visible = true # Explicitly keep this on for the popup constraints

	# Add docked ❓ Ask + 📜 Log buttons inside IDEScreen/TitleBar
	_create_log_button(canvas_layer)
	_create_ask_button(canvas_layer)

	# ── IDE SPOTLIGHT TUTORIAL (first time only) ───────────────────────
	if character_data and not character_data.has_seen_ide_tutorial:
		var _tut_overlay = await _create_ide_tutorial_overlay()
		if _tut_overlay:
			# Find the log button we just created (docked in TitleBar)
			var log_btn = canvas_layer.find_child("LogButton", true, false)
			
			_tut_overlay.start_tutorial([
				{
					"text": "Welcome to the [color=#f0c674]Code Editor[/color]!\nThis is where you type your code.",
					"highlight_node": ui.code_edit,
					"tooltip_side": "left"
				},
				{
					"text": "This is the [color=#f0c674]Terminal[/color].\nErrors and success messages appear here.",
					"highlight_node": ui.terminal_strip,
					"tooltip_side": "top"
				},
				{
					"text": "Click [color=#f0c674]Alt Tab[/color] to switch between the IDE and the Browser view.",
					"highlight_node": ui.alt_tab_button,
					"tooltip_side": "right"
				},
				{
					"text": "The [color=#f0c674]📜 Log[/color] button lets you review past dialogue if you forget instructions.",
					"highlight_node": log_btn,
					"tooltip_side": "bottom"
				},
				{
					"text": "When you're done writing code, click [color=#f0c674]▶ Run[/color] to execute it!",
					"highlight_node": ui.run_button,
					"tooltip_side": "top"
				},
				{
					"text": "The [color=#f0c674]🎒 Use Items[/color] button lets you use inventory items during a challenge.\nItems can give you hints or boosts!",
					"highlight_node": ui.item_button,
					"tooltip_side": "bottom"
				},
			])
			await _tut_overlay.tutorial_finished
			_tut_overlay.queue_free()
			character_data.has_seen_ide_tutorial = true

	# Disable Use Items button during internet cafe cutscene
	if ui.item_button:
		ui.item_button.disabled = true

	# Raise the dialogue box layer ABOVE the IDE so it renders on top
	dialogue_box = _get_dialogue_box()
	var _original_dialogue_layer = 10
	if dialogue_box and dialogue_box is CanvasLayer:
		_original_dialogue_layer = dialogue_box.layer
		dialogue_box.layer = 60  # Above the IDE at layer 50

	# ── CHALLENGE 1: Print Statement ──────────────────────────────

	var ch1_data = _make_challenge(
		"spag_print", "Write a Print Statement", "python", "hello.py",
		["# Your first Python program!", "# Write your code below:"],
		["Your first program needs to greet the user. Use Python's built-in output function to display the message.", "Display exactly [b]Hello, World![/b] as shown, including capitalization, punctuation, and spacing. Start the statement at the beginning of the line."],
		"Type your code here...",
		["print('Hello, World!')", "print(\"Hello, World!\")"],
		"Hello, World!",
		"hello.py: expected one top-level print() statement that displays exactly Hello, World! Top-level Python statements start at column 1.",
		[
			"Recall the built-in Python function used to display text in the console.",
			"A function call encloses its argument in parentheses, and a greeting should be passed as text.",
			"Use the exact message from the mission with matching quotation marks; keep the call at column 1."
		]
	)

	ch1_data["interactive_steps"] = [
		{"id": "print_call", "title": "Choose the output action", "description": "Your first program needs to greet the user. Use Python's built-in output function to display the message.", "trigger": "code_contains", "validator_value": "print\\s*\\(", "hints": ["Python has a built-in function for displaying text in the console.", "Think of the common verb for putting text onto a page or screen; Python uses that word as its output function.", "The function is [b]print[/b]; put the value you want to display inside its parentheses."]},
		{"id": "print_message", "title": "Add the requested message", "description": "Display [b]Hello, World![/b] exactly as shown, including capitalization, punctuation, and spacing. Start the statement at the beginning of the line.", "trigger": "code_contains", "validator_value": "Hello, World!", "hints": ["Python needs to recognize the greeting as text before it can display it.", "Compare the greeting character by character with the message required by the Step.", "Enclose the message in matching quotation marks before passing it to the output function."]}
	]
	ui.load_challenge(ch1_data)
	ui.lock_typing(true) # lock while talking
	if ui.has_method("is_intro_active") and ui.is_intro_active():
		await ui.intro_dismissed

	# Guidance dialogue ON TOP of the IDE (layer is already raised)
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Spaghetti Guy", "text": "Alright! The very first thing you learn in any language is how to [color=#f0c674]print[/color] something to the screen." },
			{ "name": "Spaghetti Guy", "text": "In Python, you use the [color=#f0c674]print()[/color] function." },
			{ "name": "Spaghetti Guy", "text": "The format is [color=#f0c674]print('Your text here')[/color]." },
			{ "name": "Spaghetti Guy", "text": "Use it to output [color=#f0c674]'Hello, World!'[/color]." },
			{ "name": "Spaghetti Guy", "text": "Don't forget the [color=#f0c674]parentheses[/color] and the [color=#f0c674]quotes[/color]! Then hit ▶ Run!" }
		])
		await dialogue_box.dialogue_finished

	ui.lock_typing(false) # unlock for player to type

	# Wait for the player to complete (poll is_completed)
	while not ui.is_completed:
		await get_tree().create_timer(0.1).timeout

	# Wait for the player to press "Next" on the results overlay
	await ui.continue_button.pressed
	ui.results_overlay.visible = false
	ui.lock_typing(true)

	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Spaghetti Guy", "text": "Nice! You got it! See, that wasn't so hard!" },
			{ "name": "Spaghetti Guy", "text": "You just wrote your very first line of [color=#f0c674]Python code[/color]!" },
			{ "name": "Spaghetti Guy", "text": "Now let's try something a bit different..." }
		])
		await dialogue_box.dialogue_finished

	# ── CHECKPOINT 1 (Before Challenge 2): No-Keyword Fill-in-the-Blank ───────
	await _run_spag_fill_blank(
		"[ ____ ] = 'DjangoQuest'",
		"name = 'DjangoQuest'",
		["name", "my-name", "2name", "class"],
		0,
		"Goal: Fill the blank with [b]name[/b] for this lesson sequence. Python allows many valid variable names, but the next exercise reads the variable named name.",
		"Computer Programming 1 Module (Lesson 1, pp. 9-10) | https://docs.python.org/3/tutorial/introduction.html"
	)

	# ── CHALLENGE 2: Create a Variable ────────────────────────────

	var ch2_data = _make_challenge(
		"spag_variable", "Create a Variable", "python", "variables.py",
		["# Variables store data for later use", "# Create a variable below:"],
		["Use [b]name[/b] as the variable identifier on the left side of an assignment.", "Store the exact text [b]DjangoQuest[/b] as the value, preserving its capitalization."],
		"Type your code here...",
		["name = 'DjangoQuest'", "name = \"DjangoQuest\"", "name='DjangoQuest'", "name=\"DjangoQuest\""],
		"Variable 'name' created with value: DjangoQuest",
		"variables.py: expected one top-level assignment to name with the text 'DjangoQuest'. Top-level Python statements start at column 1.",
		[
			"A variable assignment puts an identifier on the left of = and its value on the right.",
			"Use the identifier the next exercise will read, and keep the requested text value unchanged.",
			"Keep the identifier unquoted on the left and the text in matching quotes on the right; start at column 1."
		]
	)

	ch2_data["interactive_steps"] = [
		{"id": "variable_assignment", "title": "Create the assignment", "description": "Use [b]name[/b] as the variable identifier on the left side of an assignment.", "trigger": "code_contains", "validator_value": "(?m)^\\s*name\\s*=", "hints": ["Python variables are created with assignment.", "Place the identifier on the left side of the assignment operator.", "Use the variable name requested by the task, without quotes."]},
		{"id": "variable_value", "title": "Set the text value", "description": "Store the exact text [b]DjangoQuest[/b] as the value, preserving its capitalization.", "trigger": "code_contains", "validator_value": "DjangoQuest", "hints": ["The value should be text, not a second variable name.", "Check the exact capitalization of the requested value.", "Put matching quote marks around the requested text."]}
	]
	ui.load_challenge(ch2_data)
	ui.lock_typing(true)
	if ui.has_method("is_intro_active") and ui.is_intro_active():
		await ui.intro_dismissed

	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Spaghetti Guy", "text": "Now let's learn about [color=#f0c674]variables[/color]." },
			{ "name": "Spaghetti Guy", "text": "[color=#f0c674]Variables[/color] are like containers that hold data." },
			{ "name": "Spaghetti Guy", "text": "In Python, you just write the [color=#f0c674]name[/color], an [color=#f0c674]equals sign[/color], and the [color=#f0c674]value[/color]." },
			{ "name": "Spaghetti Guy", "text": "The format is [color=#f0c674]variable = 'value'[/color]." },
			{ "name": "Spaghetti Guy", "text": "Create one named [color=#f0c674]name[/color] and assign it the text [color=#f0c674]'DjangoQuest'[/color]. No special keyword needed! Then hit ▶ Run." }
		])
		await dialogue_box.dialogue_finished

	ui.lock_typing(false)

	while not ui.is_completed:
		await get_tree().create_timer(0.1).timeout

	await ui.continue_button.pressed
	ui.results_overlay.visible = false
	ui.lock_typing(true)

	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Spaghetti Guy", "text": "You're getting the hang of this!" },
			{ "name": "Spaghetti Guy", "text": "[color=#f0c674]Variables[/color] are super important — you'll use them everywhere in programming." },
			{ "name": "Spaghetti Guy", "text": "One more challenge. Let's combine both things we learned!" }
		])
		await dialogue_box.dialogue_finished

	# ── CHECKPOINT 2 (Before Challenge 3): Quotes-vs-Variable QuickCheck ──────
	await _run_spag_quick_check(
		"If name = 'DjangoQuest', what does print([b]'name'[/b]) output?",
		[
			"name",
			"DjangoQuest",
			"SyntaxError"
		],
		0,
		"Quotes make 'name' literal text! Leave out quotes — print(name) — to print the variable's value.",
		"Computer Programming 1 Module (Lesson 1, p. 8) | https://docs.python.org/3/tutorial/inputoutput.html"
	)

	# ── CHALLENGE 3: Print a Variable ─────────────────────────────

	var ch3_data = _make_challenge(
		"spag_print_var", "Print a Variable", "python", "print_var.py",
		["# Let's combine what we learned!", "name = 'DjangoQuest'", "", "# Print the value of 'name' below:"],
		["Use Python's output function in a [b]top-level[/b] statement to display the value.", "Pass the existing variable named [b]name[/b] as the output argument.", "Make sure the argument is not quoted as literal text."],
		"Type your code here...",
		["print(name)"],
		"DjangoQuest",
		"print_var.py: Keep the name = 'DjangoQuest' assignment, then add one top-level print(name) call. Top-level statements start at column 1.",
		[
			"The starter file already creates name and stores DjangoQuest in it.",
			"Add one print() call below the assignment and pass name as its argument.",
			"Keep the variable reference unquoted and start the call at column 1."
		]
	)

	ch3_data["interactive_steps"] = [
		{"id": "print_function", "title": "Choose the output action", "description": "Use Python's output function in a [b]top-level[/b] statement to display the value.", "trigger": "code_contains", "validator_value": "print\\s*\\(", "hints": ["Use the same Python output function as the first exercise.", "A function call uses parentheses for its argument.", "The output call needs the stored value as its argument."]},
		{"id": "variable_argument", "title": "Use the existing value", "description": "Pass the existing variable named [b]name[/b] as the output argument.", "trigger": "code_contains", "validator_value": "\\bname\\b", "hints": ["The starter file already contains the data you need.", "Pass the identifier that stores that data as the argument.", "Use the variable reference rather than typing its stored text again."]},
		{"id": "variable_reference", "title": "Keep it a variable reference", "description": "Make sure the argument is not quoted as literal text.", "trigger": "code_contains", "validator_value": "print\\s*\\(\\s*name\\s*\\)", "hints": ["Quoted text and a variable reference behave differently.", "The argument should be the identifier by itself.", "Check that no quote marks surround the variable name and close the call."]}
	]
	ui.load_challenge(ch3_data)
	ui.lock_typing(true)
	if ui.has_method("is_intro_active") and ui.is_intro_active():
		await ui.intro_dismissed

	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Spaghetti Guy", "text": "Now let's combine both things we learned!" },
			{ "name": "Spaghetti Guy", "text": "You already have a [color=#f0c674]variable[/color] called [color=#f0c674]'name'[/color] set to 'DjangoQuest'." },
			{ "name": "Spaghetti Guy", "text": "Use [color=#f0c674]print()[/color] but put the variable name INSIDE — [color=#f0c674]no quotes[/color] this time!" },
			{ "name": "Spaghetti Guy", "text": "Use the format [color=#f0c674]print(variable)[/color]." },
			{ "name": "Spaghetti Guy", "text": "Call the [color=#f0c674]print()[/color] function and pass [color=#f0c674]name[/color] as the argument." },
			{ "name": "Spaghetti Guy", "text": "Notice: no quotes around 'name' — because it's a [color=#f0c674]variable[/color], not literal text!" }
		])
		await dialogue_box.dialogue_finished

	ui.lock_typing(false)

	while not ui.is_completed:
		await get_tree().create_timer(0.1).timeout

	await ui.continue_button.pressed
	ui.results_overlay.visible = false

	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Spaghetti Guy", "text": "You nailed it! You're a natural!" },
			{ "name": "Spaghetti Guy", "text": "You just learned [color=#f0c674]print statements[/color], [color=#f0c674]variables[/color], AND how to use them together!" }
		])
		await dialogue_box.dialogue_finished

	# Restore dialogue box layer to original
	if dialogue_box and dialogue_box is CanvasLayer:
		dialogue_box.layer = _original_dialogue_layer

	# Close the IDE and clean up overlays
	_close_ask_overlay()
	if _log_overlay and is_instance_valid(_log_overlay):
		_log_overlay.queue_free()
		_log_overlay = null
	_challenge_ui = null
	if canvas_layer and is_instance_valid(canvas_layer):
		canvas_layer.queue_free()


func _play_completion_sequence(pname: String):
	# ─── PHASE 5: Completion ───────────────────────────────────────

	_show_fullscreen_image(_get_gendered_texture("res://Textures/Spag_guy_at_internet_cafe_scenes/Spag_Praising_Player.png"))

	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Spaghetti Guy", "text": "You did great! Seriously, you're a natural at this!" },
			{ "name": "Spaghetti Guy", "text": "Keep practicing and you'll be building your own projects in no time!" },
			{ "name": pname, "text": "Thanks so much! That was actually really fun!" }
		])
		await dialogue_box.dialogue_finished

	await get_tree().create_timer(0.3).timeout

	_show_fullscreen_image(_get_gendered_texture("res://Textures/Spag_guy_at_internet_cafe_scenes/Internet_Cafe_Owner_Comes_Back.png"))

	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Internet Cafe Owner", "text": "Hey guys! Sorry for the wait, I'm back!" },
			{ "name": "Spaghetti Guy", "text": "Oh, welcome back! Perfect timing, we were just wrapping up." },
			{ "name": pname, "text": "Well, I was originally here to play some games since my laptop can't handle them..." },
			{ "name": pname, "text": "But at the very least, I came here and learned something new!" },
			{ "name": "Spaghetti Guy", "text": "Haha, that's the spirit! Gaming is fun, but [color=#f0c674]coding[/color] is a superpower!" },
			{ "name": "Internet Cafe Owner", "text": "Sounds like you had a productive time! The PCs are all yours now." }
		])
		await dialogue_box.dialogue_finished

	_hide_fullscreen_image()

	await _play_epilogue_sequence(pname)


func _play_epilogue_sequence(pname: String):
	# ─── PHASE 6: Epilogue — Graduation & College ───────────────────
	var audio_manager = get_node_or_null("/root/AudioManager")
	if audio_manager and audio_manager.has_method("play_track"):
		audio_manager.play_track("GRADUATION_DAY")

	# Top-down: player reflects on the experience
	await get_tree().create_timer(0.4).timeout

	var ref1 = _start_bubble_on(player, [
		{ "name": pname, "text": "I may not have played the games I wanted to play today..." },
		{ "name": pname, "text": "But I learned something new and honestly... it was worth it." },
		{ "name": pname, "text": "Coming here was definitely not a waste of time." }
	])
	if ref1: await ref1.dialogue_finished

	await get_tree().create_timer(0.5).timeout

	# Cinematic centered text: "Then came graduation day..."
	_show_centered_text("Then came graduation day...")
	await get_tree().create_timer(3.0).timeout
	await _fade_out_centered_text()

	await get_tree().create_timer(0.3).timeout

	# Graduation image + narration
	_show_fullscreen_image(_get_gendered_texture("res://Textures/SHS_Graduation_Picture.png"))

	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": pname, "text": "We actually did it... we graduated Senior High School." },
			{ "name": pname, "text": "All those late nights studying, the quizzes, the friendships we built along the way..." },
			{ "name": pname, "text": "It all led to this moment." },
			{ "name": pname, "text": "But our journey doesn't end here." }
		])
		await dialogue_box.dialogue_finished

	# Cinematic centered text: "And now... college."
	_show_centered_text("And now... college.")
	await get_tree().create_timer(3.0).timeout
	await _fade_out_centered_text()

	await get_tree().create_timer(0.3).timeout

	# College image
	_show_fullscreen_image(_get_gendered_texture("res://Textures/COLLEGE.png"))

	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": pname, "text": "Here we are now... college." },
			{ "name": pname, "text": "A brand new chapter, a bigger world, and so much more to learn." },
			{ "name": pname, "text": "The journey continues..." }
		])
		await dialogue_box.dialogue_finished

	# Mark done
	character_data.ch1_spaghetti_guy_cutscene_done = true
	_cutscene_running = false

	# Re-enable Use Items button
	var _challenge_ui = get_tree().get_first_node_in_group("coding_challenge_ui")
	if _challenge_ui == null:
		for node in get_tree().current_scene.get_children():
			if node.has_method("load_challenge"):
				_challenge_ui = node
				break
	if _challenge_ui and "item_button" in _challenge_ui and _challenge_ui.item_button:
		_challenge_ui.item_button.disabled = false

	# Restore player controls
	if player:
		player.block_ui_input = false
		player.can_move = true
		player.can_interact = true
		player.set_physics_process(true)

	var quest_mgr = get_node_or_null("/root/QuestManager")
	if quest_mgr:
		quest_mgr.clear_quest()

	# Transition to college_map.tscn with smooth crossfade
	await get_tree().create_timer(0.5).timeout
	var scene_trans = get_node_or_null("/root/SceneTransition")
	if scene_trans:
		scene_trans.transition_to_scene("res://Scenes/Ch2/College Indoor/college_map.tscn")
	else:
		get_tree().change_scene_to_file("res://Scenes/Ch2/College Indoor/college_map.tscn")

	print("Ch1InternetCafeController: Epilogue completed — transitioning to college!")

# ── Custom Challenge Builder (all free_type) ──────────────────────────

const CHALLENGE_SOURCES := {
	"spag_print": "Computer Programming 1 Module (Lesson 1, p. 7) | https://docs.python.org/3/tutorial/introduction.html",
	"spag_variable": "Computer Programming 1 Module (Lesson 1, pp. 9-10) | https://docs.python.org/3/tutorial/introduction.html",
	"spag_print_var": "Computer Programming 1 Module (Lesson 1, pp. 9-10) | https://docs.python.org/3/tutorial/introduction.html"
}

func _make_challenge(id: String, title: String, topic: String, file_name: String,
	code_lines: Array, mission_steps: Array, placeholder: String,
	expected_answers: Array, correct_output: String, error_output: String, progressive_hints: Array = []) -> Dictionary:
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
		"hint": "",
		"timed": false
	}

# ── Chat Bubble Helper ────────────────────────────────────────────────

func _start_bubble_on(target_node: Node2D, lines: Array) -> Node:
	if not target_node or not is_instance_valid(target_node):
		return null
	var bubble = CHAT_BUBBLE_SCENE.instantiate()
	target_node.add_child(bubble)
	if bubble.has_method("start"):
		bubble.start(lines)
	elif bubble.has_method("show_lines"):
		bubble.show_lines(lines)
	return bubble

# ── Fullscreen Image (fills entire viewport) ──────────────────────────

func _show_fullscreen_image(texture: Texture2D):
	_ensure_teaching_canvas()
	var img_rect = _teaching_canvas.get_node_or_null("TextureRect")
	if img_rect:
		img_rect.texture = texture
		img_rect.visible = true
	var placeholder = _teaching_canvas.get_node_or_null("PlaceholderPanel")
	if placeholder:
		placeholder.visible = false
	_teaching_canvas.visible = true

func _show_placeholder_image(text: String):
	_ensure_teaching_canvas()
	var img_rect = _teaching_canvas.get_node_or_null("TextureRect")
	if img_rect:
		img_rect.visible = false
	var placeholder = _teaching_canvas.get_node_or_null("PlaceholderPanel")
	if not placeholder:
		placeholder = _create_placeholder_panel()
		_teaching_canvas.add_child(placeholder)
	var lbl = placeholder.get_node_or_null("VBox/Text")
	if lbl:
		lbl.text = text
	placeholder.visible = true
	_teaching_canvas.visible = true

func _hide_fullscreen_image():
	if _teaching_canvas:
		# Remove any centered text label before hiding
		var ct = _teaching_canvas.get_node_or_null("CenteredTextLabel")
		if ct:
			ct.queue_free()
		_teaching_canvas.visible = false

func _fade_out_centered_text():
	if _teaching_canvas:
		var ct = _teaching_canvas.get_node_or_null("CenteredTextLabel")
		if ct:
			var tw = get_tree().create_tween()
			tw.tween_property(ct, "modulate:a", 0.0, 1.0)
			await tw.finished
			ct.queue_free()

func _show_centered_text(text: String):
	_ensure_teaching_canvas()
	# Hide image + placeholder, show just black bg with centered text
	var img_rect = _teaching_canvas.get_node_or_null("TextureRect")
	if img_rect:
		img_rect.visible = false
	var placeholder = _teaching_canvas.get_node_or_null("PlaceholderPanel")
	if placeholder:
		placeholder.visible = false

	# Remove old centered text if any
	var old_ct = _teaching_canvas.get_node_or_null("CenteredTextLabel")
	if old_ct:
		old_ct.queue_free()

	var label = Label.new()
	label.name = "CenteredTextLabel"
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.add_theme_font_size_override("font_size", 32)
	label.add_theme_color_override("font_color", Color(0.95, 0.95, 0.98, 1.0))
	
	var custom_font = load("res://Textures/Fonts/Pixelify_Sans/static/PixelifySans-Regular.ttf")
	if custom_font:
		label.add_theme_font_override("font", custom_font)
		
	label.modulate.a = 0.0
	_teaching_canvas.add_child(label)
	_teaching_canvas.visible = true

	# Subtle fade-in
	var tw = get_tree().create_tween()
	tw.tween_property(label, "modulate:a", 1.0, 1.0).set_ease(Tween.EASE_OUT)

func _ensure_teaching_canvas():
	if _teaching_canvas:
		return
	_teaching_canvas = CanvasLayer.new()
	_teaching_canvas.layer = 5
	_teaching_canvas.name = "FullscreenImageCanvas"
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
	var center = CenterContainer.new()
	center.name = "PlaceholderPanel"
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var panel = PanelContainer.new()
	panel.custom_minimum_size = Vector2(600, 350)
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.12, 0.12, 0.18, 0.95)
	style.border_color = Color(0.4, 0.4, 0.6)
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	style.set_content_margin_all(30)
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)

	var vbox = VBoxContainer.new()
	vbox.name = "VBox"
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 20)
	panel.add_child(vbox)

	var icon = Label.new()
	icon.text = "📖"
	icon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	icon.add_theme_font_size_override("font_size", 48)
	vbox.add_child(icon)

	var text_label = Label.new()
	text_label.name = "Text"
	text_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_label.add_theme_font_size_override("font_size", 22)
	text_label.add_theme_color_override("font_color", Color(0.9, 0.9, 0.95))
	vbox.add_child(text_label)

	var hint = Label.new()
	hint.text = "— Visual Novel Scene —"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 14)
	hint.add_theme_color_override("font_color", Color(0.6, 0.6, 0.7))
	vbox.add_child(hint)

	return center

# ── Label Fade Helpers (same as dialogue_interactable.gd) ─────────────

func _show_label():
	if not interaction_label:
		return
	interaction_label.text = "(F) to Talk"
	interaction_label.visible = true
	_kill_label_tween()
	_label_tween = create_tween()
	_label_tween.tween_property(interaction_label, "modulate:a", 1.0, 0.15)

func _hide_label():
	if not interaction_label:
		return
	_kill_label_tween()
	_label_tween = create_tween()
	_label_tween.tween_property(interaction_label, "modulate:a", 0.0, 0.15)
	_label_tween.tween_callback(func(): interaction_label.visible = false)

func _kill_label_tween():
	if _label_tween and _label_tween.is_valid():
		_label_tween.kill()

# ── Helpers ───────────────────────────────────────────────────────────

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

# ── Black Screen (no placeholder, just black bg + dialogue) ───────────

func _show_black_screen():
	_ensure_teaching_canvas()
	var img_rect = _teaching_canvas.get_node_or_null("TextureRect")
	if img_rect:
		img_rect.visible = false
	var placeholder = _teaching_canvas.get_node_or_null("PlaceholderPanel")
	if placeholder:
		placeholder.visible = false
	_teaching_canvas.visible = true

# ── Dialogue Logging ──────────────────────────────────────────────────

func _log_dialogue(lines: Array):
	for line in lines:
		_dialogue_log.append(line)

func _show_dialogue_with_log(dbox, lines: Array):
	_log_dialogue(lines)
	dbox.start(lines)

# ── Dialogue Log Overlay UI ──────────────────────────────────────────

func _style_title_pill(btn: Button) -> void:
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


func _create_log_button(parent_canvas: CanvasLayer):
	if parent_canvas.find_child("LogButton", true, false):
		return
	var btn = Button.new()
	btn.name = "LogButton"
	btn.text = "📜 Log"
	btn.custom_minimum_size = Vector2(78, 30)
	btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_style_title_pill(btn)
	btn.pressed.connect(_toggle_log_overlay)

	var title_bar: Node = _challenge_ui.get_node_or_null("IDEScreen/TitleBar") if is_instance_valid(_challenge_ui) else null
	if title_bar:
		title_bar.add_child(btn)
		var item_btn: Node = title_bar.get_node_or_null("ItemButton")
		if item_btn:
			title_bar.move_child(btn, item_btn.get_index())
	else:
		btn.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		btn.offset_left = -92
		btn.offset_right = -14
		btn.offset_top = 6
		btn.offset_bottom = 36
		parent_canvas.add_child(btn)


func _create_ask_button(parent_canvas: CanvasLayer):
	if parent_canvas.find_child("AskSpagButton", true, false):
		return
	var btn = Button.new()
	btn.name = "AskSpagButton"
	btn.text = "❓ Ask"
	btn.custom_minimum_size = Vector2(76, 30)
	btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_style_title_pill(btn)
	btn.pressed.connect(_toggle_ask_overlay)

	var title_bar: Node = _challenge_ui.get_node_or_null("IDEScreen/TitleBar") if is_instance_valid(_challenge_ui) else null
	if title_bar:
		title_bar.add_child(btn)
		var log_btn: Node = title_bar.get_node_or_null("LogButton")
		if log_btn:
			title_bar.move_child(btn, log_btn.get_index())
	else:
		btn.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		btn.offset_left = -176
		btn.offset_right = -100
		btn.offset_top = 6
		btn.offset_bottom = 36
		parent_canvas.add_child(btn)


func _close_ask_overlay():
	if _ask_overlay and is_instance_valid(_ask_overlay):
		_ask_overlay.queue_free()
		_ask_overlay = null
	if dialogue_box and is_instance_valid(dialogue_box) and dialogue_box is CanvasLayer:
		dialogue_box.visible = true


func _toggle_ask_overlay():
	if _ask_overlay and is_instance_valid(_ask_overlay):
		_close_ask_overlay()
		return

	if dialogue_box and is_instance_valid(dialogue_box) and dialogue_box is CanvasLayer:
		dialogue_box.visible = false

	_ask_overlay = CanvasLayer.new()
	_ask_overlay.layer = 70
	_ask_overlay.name = "SpagAskOverlay"
	get_tree().current_scene.add_child(_ask_overlay)

	var backdrop := ColorRect.new()
	backdrop.color = Color(0, 0, 0, 0.58)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_ask_overlay.add_child(backdrop)

	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.offset_left = -280
	panel.offset_right = 280
	panel.offset_top = -185
	panel.offset_bottom = 185

	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.055, 0.08, 0.145, 0.97)
	panel_style.border_color = Color(0.38, 0.62, 0.96, 0.92)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(12)
	panel_style.set_content_margin_all(16)
	panel.add_theme_stylebox_override("panel", panel_style)
	_ask_overlay.add_child(panel)

	var pixel_font = preload("res://Textures/Fonts/Pixelify_Sans/PixelifySans-VariableFont_wght.ttf")

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)

	var header := HBoxContainer.new()
	vbox.add_child(header)

	var title := Label.new()
	title.text = "❓  Ask Spaghetti Guy"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_override("font", pixel_font)
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", Color(0.86, 0.93, 1.0))
	header.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "✕"
	close_btn.custom_minimum_size = Vector2(32, 30)
	_style_title_pill(close_btn)
	close_btn.pressed.connect(_close_ask_overlay)
	header.add_child(close_btn)

	var questions_box := VBoxContainer.new()
	questions_box.add_theme_constant_override("separation", 8)
	vbox.add_child(questions_box)

	var answer_panel := PanelContainer.new()
	answer_panel.visible = false
	var ans_style := StyleBoxFlat.new()
	ans_style.bg_color = Color(0.09, 0.14, 0.24, 0.96)
	ans_style.border_color = Color(0.36, 0.68, 0.92, 0.8)
	ans_style.set_border_width_all(1)
	ans_style.set_corner_radius_all(8)
	ans_style.set_content_margin_all(10)
	answer_panel.add_theme_stylebox_override("panel", ans_style)
	vbox.add_child(answer_panel)

	var answer_lbl := Label.new()
	answer_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	answer_lbl.add_theme_font_override("font", pixel_font)
	answer_lbl.add_theme_font_size_override("font_size", 13)
	answer_lbl.add_theme_color_override("font_color", Color(0.9, 0.95, 1.0))
	answer_panel.add_child(answer_lbl)

	var faqs := [
		{ "q": "Single vs double quotes?", "a": "In Python, 'Hello' and \"Hello\" work the exact same — just match your opening and closing quote!" },
		{ "q": "Why no semicolons?", "a": "Python uses line breaks instead of semicolons! One statement per line keeps code super clean." },
		{ "q": "What if I get an error?", "a": "Check the Terminal strip at the bottom! Most beginner errors are missing quotes, parentheses, or a small typo." }
	]
	for item in faqs:
		var q_btn := Button.new()
		q_btn.text = "💬  " + item["q"]
		q_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		q_btn.custom_minimum_size = Vector2(0, 34)
		_style_title_pill(q_btn)
		var ans: String = item["a"]
		q_btn.pressed.connect(func():
			answer_lbl.text = "🍝 " + ans
			answer_panel.visible = true
		)
		questions_box.add_child(q_btn)


func _create_spag_source_row(pixel_font: Font, source_text: String) -> Dictionary:
	var panel := PanelContainer.new()
	panel.visible = false
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.08, 0.12, 0.22, 0.92)
	st.border_color = Color(0.30, 0.46, 0.74, 0.7)
	st.set_border_width_all(1)
	st.set_corner_radius_all(6)
	st.set_content_margin_all(8)
	panel.add_theme_stylebox_override("panel", st)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 8)
	panel.add_child(hbox)

	var lbl := Label.new()
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_font_override("font", pixel_font)
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", Color(0.68, 0.80, 0.98))
	hbox.add_child(lbl)

	var url := ""
	var clean := source_text.strip_edges()
	var rx := RegEx.new()
	if not clean.is_empty() and rx.compile("https?://[^\\s\\|\\)\\]]+") == OK:
		var m := rx.search(clean)
		if m:
			url = m.get_string()
	if not clean.is_empty():
		lbl.text = "📖 Source: " + clean

	var btn := Button.new()
	btn.text = "📖 Open Link"
	btn.visible = not url.is_empty()
	btn.custom_minimum_size = Vector2(92, 24)
	btn.add_theme_font_override("font", pixel_font)
	btn.add_theme_font_size_override("font_size", 11)
	btn.pressed.connect(func():
		if not url.is_empty():
			OS.shell_open(url)
	)
	hbox.add_child(btn)
	return {"panel": panel, "has_source": not clean.is_empty()}


func _run_spag_fill_blank(masked_code: String, full_code: String, chips: Array, correct_index: int, goal_prompt: String = "", source: String = "") -> void:
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Spaghetti Guy", "text": "Quick warm-up before we code variables! Tap the right chip to complete the snippet." }
		])
		await dialogue_box.dialogue_finished

	var fb_layer := CanvasLayer.new()
	fb_layer.layer = 65
	fb_layer.name = "SpagFillBlankOverlay"
	get_tree().current_scene.add_child(fb_layer)

	var backdrop := ColorRect.new()
	backdrop.color = Color(0, 0, 0, 0.62)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	fb_layer.add_child(backdrop)

	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.offset_left = -290
	panel.offset_right = 290
	panel.offset_top = -170
	panel.offset_bottom = 170

	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.055, 0.08, 0.145, 0.97)
	panel_style.border_color = Color(0.38, 0.62, 0.96, 0.92)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(12)
	panel_style.set_content_margin_all(18)
	panel.add_theme_stylebox_override("panel", panel_style)
	fb_layer.add_child(panel)

	var pixel_font = preload("res://Textures/Fonts/Pixelify_Sans/PixelifySans-VariableFont_wght.ttf")

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)

	var badge_lbl := Label.new()
	badge_lbl.text = "🧩  FILL IN THE BLANK  ·  Tap the missing token"
	badge_lbl.add_theme_font_override("font", pixel_font)
	badge_lbl.add_theme_font_size_override("font_size", 12)
	badge_lbl.add_theme_color_override("font_color", Color(0.55, 0.78, 1.0))
	vbox.add_child(badge_lbl)

	if goal_prompt != "":
		var goal_lbl := RichTextLabel.new()
		goal_lbl.bbcode_enabled = true
		goal_lbl.fit_content = true
		goal_lbl.scroll_active = false
		goal_lbl.text = goal_prompt
		goal_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		goal_lbl.add_theme_font_override("normal_font", pixel_font)
		goal_lbl.add_theme_font_override("bold_font", pixel_font)
		goal_lbl.add_theme_font_size_override("normal_font_size", 14)
		goal_lbl.add_theme_font_size_override("bold_font_size", 14)
		goal_lbl.add_theme_color_override("default_color", Color(0.95, 0.85, 0.45))
		vbox.add_child(goal_lbl)

	var code_panel := PanelContainer.new()
	var code_style := StyleBoxFlat.new()
	code_style.bg_color = Color(0.03, 0.045, 0.09, 0.98)
	code_style.border_color = Color(0.28, 0.44, 0.72, 0.8)
	code_style.set_border_width_all(1)
	code_style.set_corner_radius_all(8)
	code_style.set_content_margin_all(12)
	code_panel.add_theme_stylebox_override("panel", code_style)
	vbox.add_child(code_panel)

	var code_lbl := Label.new()
	code_lbl.text = masked_code
	code_lbl.add_theme_font_override("font", pixel_font)
	code_lbl.add_theme_font_size_override("font_size", 16)
	code_lbl.add_theme_color_override("font_color", Color(0.75, 0.93, 1.0))
	code_panel.add_child(code_lbl)

	var chip_row := HBoxContainer.new()
	chip_row.add_theme_constant_override("separation", 8)
	vbox.add_child(chip_row)

	var feedback_lbl := Label.new()
	feedback_lbl.visible = false
	feedback_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	feedback_lbl.add_theme_font_override("font", pixel_font)
	feedback_lbl.add_theme_font_size_override("font_size", 13)
	vbox.add_child(feedback_lbl)

	var src_row := _create_spag_source_row(pixel_font, source)
	var src_panel: PanelContainer = src_row["panel"]
	vbox.add_child(src_panel)

	var fb_continue_btn := Button.new()
	fb_continue_btn.text = "Continue →"
	fb_continue_btn.visible = false
	fb_continue_btn.custom_minimum_size = Vector2(140, 34)
	fb_continue_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	_style_title_pill(fb_continue_btn)
	vbox.add_child(fb_continue_btn)

	var state := { "first_try": true, "done": false }
	var _finished := [false]
	fb_continue_btn.pressed.connect(func(): _finished[0] = true)

	for i in range(chips.size()):
		var btn := Button.new()
		btn.text = str(chips[i])
		btn.custom_minimum_size = Vector2(74, 34)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_style_title_pill(btn)
		btn.pressed.connect(func():
			if state["done"]:
				return
			var res_style := StyleBoxFlat.new()
			res_style.set_border_width_all(2)
			res_style.set_corner_radius_all(6)
			res_style.set_content_margin_all(6)
			if i == correct_index:
				state["done"] = true
				res_style.bg_color = Color(0.1, 0.3, 0.18, 0.98)
				res_style.border_color = Color(0.35, 0.88, 0.52, 1.0)
				btn.add_theme_stylebox_override("normal", res_style)
				btn.add_theme_stylebox_override("hover", res_style)
				for c in chip_row.get_children():
					if c is Button:
						c.disabled = true
				code_lbl.text = full_code
				var reward_note := ""
				if state["first_try"] and character_data and "credits" in character_data:
					character_data.credits += 5
					reward_note = " (+5 Credits)"
				feedback_lbl.text = "✓ Correct%s!" % reward_note
				feedback_lbl.add_theme_color_override("font_color", Color(0.52, 0.92, 0.64))
				feedback_lbl.visible = true
				if src_row["has_source"]:
					src_panel.visible = true
				fb_continue_btn.visible = true
				fb_continue_btn.call_deferred("grab_focus")
			else:
				state["first_try"] = false
				res_style.bg_color = Color(0.32, 0.12, 0.15, 0.96)
				res_style.border_color = Color(0.92, 0.38, 0.42, 1.0)
				btn.add_theme_stylebox_override("normal", res_style)
				btn.disabled = true
				feedback_lbl.text = "✕ Python doesn't use that keyword — try another!"
				feedback_lbl.add_theme_color_override("font_color", Color(0.96, 0.52, 0.54))
				feedback_lbl.visible = true
		)
		chip_row.add_child(btn)

	while not _finished[0]:
		await get_tree().create_timer(0.05).timeout
	fb_layer.queue_free()


func _run_spag_quick_check(question: String, options: Array, correct_index: int, explanation: String = "", source: String = "") -> void:
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Spaghetti Guy", "text": "Hold up — quick brain check before the final challenge!" }
		])
		await dialogue_box.dialogue_finished

	var qc_layer := CanvasLayer.new()
	qc_layer.layer = 65
	qc_layer.name = "SpagQuickCheckOverlay"
	get_tree().current_scene.add_child(qc_layer)

	var backdrop := ColorRect.new()
	backdrop.color = Color(0, 0, 0, 0.62)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	qc_layer.add_child(backdrop)

	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.offset_left = -285
	panel.offset_right = 285
	panel.offset_top = -185
	panel.offset_bottom = 185

	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.055, 0.08, 0.145, 0.97)
	panel_style.border_color = Color(0.38, 0.62, 0.96, 0.92)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(12)
	panel_style.set_content_margin_all(18)
	panel.add_theme_stylebox_override("panel", panel_style)
	qc_layer.add_child(panel)

	var pixel_font = preload("res://Textures/Fonts/Pixelify_Sans/PixelifySans-VariableFont_wght.ttf")

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)

	var badge_lbl := Label.new()
	badge_lbl.text = "⚡  QUICK CHECK  ·  Click an option below"
	badge_lbl.add_theme_font_override("font", pixel_font)
	badge_lbl.add_theme_font_size_override("font_size", 12)
	badge_lbl.add_theme_color_override("font_color", Color(0.55, 0.78, 1.0))
	vbox.add_child(badge_lbl)

	var q_lbl := RichTextLabel.new()
	q_lbl.bbcode_enabled = true
	q_lbl.fit_content = true
	q_lbl.scroll_active = false
	q_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	q_lbl.text = question
	q_lbl.add_theme_font_override("normal_font", pixel_font)
	q_lbl.add_theme_font_override("bold_font", pixel_font)
	q_lbl.add_theme_font_size_override("normal_font_size", 16)
	q_lbl.add_theme_font_size_override("bold_font_size", 16)
	q_lbl.add_theme_color_override("default_color", Color(0.94, 0.97, 1.0))
	vbox.add_child(q_lbl)

	var options_box := VBoxContainer.new()
	options_box.add_theme_constant_override("separation", 8)
	vbox.add_child(options_box)

	var feedback_lbl := Label.new()
	feedback_lbl.visible = false
	feedback_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	feedback_lbl.add_theme_font_override("font", pixel_font)
	feedback_lbl.add_theme_font_size_override("font_size", 13)
	vbox.add_child(feedback_lbl)

	var qc_src_row := _create_spag_source_row(pixel_font, source)
	var qc_src_panel: PanelContainer = qc_src_row["panel"]
	vbox.add_child(qc_src_panel)

	var continue_btn := Button.new()
	continue_btn.text = "Continue →"
	continue_btn.visible = false
	continue_btn.custom_minimum_size = Vector2(140, 34)
	continue_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	_style_title_pill(continue_btn)
	vbox.add_child(continue_btn)

	var state := { "first_try": true, "done": false }

	for i in range(options.size()):
		var btn := Button.new()
		btn.text = "%s)  %s" % [char(65 + i), str(options[i])]
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.custom_minimum_size = Vector2(0, 36)
		_style_title_pill(btn)
		btn.pressed.connect(func():
			if state["done"]:
				return
			var res_style := StyleBoxFlat.new()
			res_style.set_border_width_all(2)
			res_style.set_corner_radius_all(6)
			res_style.set_content_margin_all(8)
			if i == correct_index:
				state["done"] = true
				res_style.bg_color = Color(0.1, 0.3, 0.18, 0.98)
				res_style.border_color = Color(0.35, 0.88, 0.52, 1.0)
				btn.add_theme_stylebox_override("normal", res_style)
				btn.add_theme_stylebox_override("hover", res_style)
				for c in options_box.get_children():
					if c is Button and c != btn:
						c.disabled = true
				var reward_note := ""
				if state["first_try"] and character_data and "credits" in character_data:
					character_data.credits += 10
					reward_note = " (+10 Credits)"
				feedback_lbl.text = "✓ Correct%s! %s" % [reward_note, explanation]
				feedback_lbl.add_theme_color_override("font_color", Color(0.52, 0.92, 0.64))
				feedback_lbl.visible = true
				if qc_src_row["has_source"]:
					qc_src_panel.visible = true
				continue_btn.visible = true
				continue_btn.call_deferred("grab_focus")
			else:
				state["first_try"] = false
				res_style.bg_color = Color(0.32, 0.12, 0.15, 0.96)
				res_style.border_color = Color(0.92, 0.38, 0.42, 1.0)
				btn.add_theme_stylebox_override("normal", res_style)
				btn.disabled = true
				feedback_lbl.text = "✕ Not quite — try another answer."
				feedback_lbl.add_theme_color_override("font_color", Color(0.96, 0.52, 0.54))
				feedback_lbl.visible = true
		)
		options_box.add_child(btn)

	await continue_btn.pressed
	qc_layer.queue_free()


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
	subtitle.text = "Recent conversation & guidance transcript"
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
	close_btn.add_theme_color_override("font_color", Color(1, 0.72, 0.74))
	close_btn.pressed.connect(func(): _log_overlay.visible = false)
	title_bar.add_child(close_btn)

	var sep = HSeparator.new()
	sep.add_theme_color_override("separator", Color(0.24, 0.34, 0.56, 0.7))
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

	_refresh_log_content()

func _refresh_log_content():
	if not _log_overlay or not is_instance_valid(_log_overlay):
		return

	var log_content = _log_overlay.get_node_or_null("LogPanel/VBox/LogScroll/LogContent")
	if not log_content:
		return

	for child in log_content.get_children():
		child.queue_free()

	var pixel_font = preload("res://Textures/Fonts/Pixelify_Sans/PixelifySans-VariableFont_wght.ttf")
	for entry in _dialogue_log:
		var line_label = RichTextLabel.new()
		line_label.bbcode_enabled = true
		line_label.fit_content = true
		line_label.scroll_active = false
		line_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line_label.add_theme_font_override("normal_font", pixel_font)
		line_label.add_theme_font_size_override("normal_font_size", 13)

		var speaker = entry.get("name", "???")
		var text = entry.get("text", "")
		var name_color = "#8cb8ff" if speaker == "Spaghetti Guy" else ("#f0c674" if speaker == "Internet Cafe Owner" else "#a5e8b8")

		line_label.text = "[color=" + name_color + "][b]" + speaker + ":[/b][/color] [color=#e2e8f5]" + text + "[/color]"
		log_content.add_child(line_label)

	var scroll = _log_overlay.get_node_or_null("LogPanel/VBox/LogScroll")
	if scroll:
		await get_tree().process_frame
		scroll.scroll_vertical = scroll.get_v_scroll_bar().max_value

# ── IDE Tutorial Overlay Helper ──────────────────────────────────────────────

func _create_ide_tutorial_overlay():
	var TUTORIAL_OVERLAY_SCRIPT = preload("res://Scripts/UI/tutorial_overlay.gd")
	var overlay = CanvasLayer.new()
	overlay.set_script(TUTORIAL_OVERLAY_SCRIPT)
	overlay.layer = 150
	overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().current_scene.add_child(overlay)
	await get_tree().process_frame
	return overlay
