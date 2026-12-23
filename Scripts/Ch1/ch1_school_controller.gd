#  — Manages the Chapter 1 school classroom flow
# Add as a child Node of SchoolMap in school_map.tscn
#
# Flow:
#   Phase 1 (pre-teaching): Player walks freely. BFs at chair positions.
#   Phase 2 (teaching):     Player sits at chair19. Prof teaching cutscene + quiz.
#   Phase 3 (post-quiz):    Dialogue with best friends about comshop / 7-11.
#   Phase 4 (hallway):      BFs move to hallway. Interacting triggers next scene.
extends Node

signal learning_mode_finished

const QUIZ_SCENE = preload("res://Scenes/Ch1/Games/Game Scenes/python_history_quiz_game.tscn")

@onready var character_data = get_node("/root/CharacterData")

# --- Chair / hallway positions ---
const PLAYER_CHAIR_POS = Vector2(-49, 669)        # SchoolChairFacingUp19
const MALE_BF_CHAIR_POS = Vector2(175, 669)        # SchoolChairFacingUp22
const FEMALE_BF_CHAIR_POS = Vector2(239, 669)      # SchoolChairFacingUp23
const MALE_BF_HALLWAY_POS = Vector2(418, 523)      # hallway after class
const FEMALE_BF_HALLWAY_POS = Vector2(467, 528)    # hallway after class

# Chair seat offset (same as the chairs use)
const CHAIR_SEAT_OFFSET = Vector2(0, -10)

# Node references — set in _ready()
var player: CharacterBody2D = null
var male_bf: CharacterBody2D = null
var female_bf: CharacterBody2D = null
var teacher: Area2D = null
var dialogue_box = null

var _is_fading: bool = false
var _teaching_image_rect: ColorRect = null  # DEPRECATED — kept for compatibility
var _hallway_dialogue_played: bool = false
var _did_remedial_class: bool = false
var is_learning_mode: bool = false
var _dialogue_log: Array = []
var _log_overlay: CanvasLayer = null
var _log_rtl: RichTextLabel = null
var _ask_prof_btn: Button = null
var _slide_log_btn: Button = null
var _ask_prof_overlay: CanvasLayer = null
var _current_faq: Array = []

func _ready():
	if is_learning_mode:
		return
	# Wait a frame so all sibling nodes are ready
	await get_tree().process_frame
	_find_nodes()
	_setup_initial_state()


func start_learning_mode(dbox) -> void:
	is_learning_mode = true
	dialogue_box = dbox
	await _play_teaching_sequence()
	_cleanup_teaching_image()

	var quiz_canvas := CanvasLayer.new()
	quiz_canvas.name = "LearningSHSQuizOverlay"
	quiz_canvas.layer = 60
	get_parent().add_child(quiz_canvas)

	var quiz_instance = QUIZ_SCENE.instantiate()
	quiz_canvas.add_child(quiz_instance)
	var score: int = await quiz_instance.quiz_completed
	quiz_canvas.queue_free()

	if dialogue_box:
		dialogue_box.start([
			{ "name": "SHS Professor", "text": "Great practice! You scored %d on the Python History Quiz." % score }
		])
		await dialogue_box.dialogue_finished
	learning_mode_finished.emit()

# -----------------------------------------------------------------------
#  SETUP
# -----------------------------------------------------------------------

func _find_nodes():
	var root = get_parent()  # SchoolMap
	player = _find_in_tree(root, "Player")
	male_bf = _find_in_tree(root, "MaleBestFriend")
	female_bf = _find_in_tree(root, "FemaleBestFriend")
	teacher = _find_in_tree(root, "SHSTeacherInteractable")
	dialogue_box = _get_dialogue_box()

func _find_in_tree(root: Node, node_name: String) -> Node:
	# Try direct child first
	var n = root.get_node_or_null(node_name)
	if n:
		return n
	# Try YSortLayer
	var ysort = root.get_node_or_null("YSortLayer")
	if ysort:
		n = ysort.get_node_or_null(node_name)
		if n:
			return n
	# Fallback: search all children
	for child in root.get_children():
		if child.name == node_name:
			return child
	return null

func _setup_initial_state():
	if not character_data:
		return

	# Lock exit doors until the player has spoken to their friends in the hallway
	var root = get_parent()
	var door1 = root.get_node_or_null("YSortLayer/ExitDoor1")
	var door2 = root.get_node_or_null("YSortLayer/ExitDoor2")
	if not character_data.ch1_post_quiz_dialogue_done:
		var locked_msg = "Now is not the time for that."
		if door1:
			door1.lock()
			door1.lock_message = locked_msg
		if door2:
			door2.lock()
			door2.lock_message = locked_msg

	if character_data.ch1_post_quiz_dialogue_done:
		# BFs have already left the hallway (hide and disable collision)
		for npc in [male_bf, female_bf]:
			if npc:
				npc.visible = false
				npc.process_mode = Node.PROCESS_MODE_DISABLED
		
		# Update teacher dialogue
		if teacher:
			teacher.dialogue_line_1 = "Class is over. You can go now."
			teacher.dialogue_line_2 = ""
			teacher.dialogue_line_3 = ""
			teacher.dialogue_line_4 = ""
			teacher.dialogue_line_5 = ""
	elif character_data.ch1_quiz_done:
		# Phase 3 — post-quiz dialogue
		_enter_phase_3()
	elif character_data.ch1_teaching_done:
		# Teaching done but quiz not done — show quiz again
		_show_quiz()
	else:
		# Phase 1 — pre-teaching
		_enter_phase_1()

	_sync_school_quest()

# -----------------------------------------------------------------------
#  PHASE 1 — Pre-teaching (walk around freely, talk to prof to start)
# -----------------------------------------------------------------------

func _enter_phase_1():
	_set_friend_chairs_reserved(true)

	# Position best friends at their chair positions (seated)
	if male_bf:
		male_bf.position = MALE_BF_CHAIR_POS + CHAIR_SEAT_OFFSET
		var male_sprite = male_bf.get_node_or_null("AnimatedSprite2D")
		if male_sprite:
			male_sprite.play("male_student_idle_up")

	if female_bf:
		female_bf.position = FEMALE_BF_CHAIR_POS + CHAIR_SEAT_OFFSET
		var female_sprite = female_bf.get_node_or_null("AnimatedSprite2D")
		if female_sprite:
			female_sprite.play("female_student_idle_up")

	# Override the teacher's interact so we can intercept it
	if teacher:
		_override_teacher_interact()

func _override_teacher_interact():
	if not teacher:
		return

	# Disable the old teacher interactable so it doesn't conflict
	teacher.collision_layer = 0
	
	# Create a new interaction area just for this phase
	var area = Area2D.new()
	area.name = "TeacherLecturePromptArea"
	area.collision_layer = 1
	area.collision_mask = 0
	teacher.add_child(area)
	
	var shape = CollisionShape2D.new()
	var circle = CircleShape2D.new()
	circle.radius = 30.0
	shape.shape = circle
	area.add_child(shape)
	
	var script = GDScript.new()
	script.source_code = """extends Area2D
var controller = null
func interact():
	if controller: controller._show_lecture_prompt()
"""
	script.reload()
	area.set_script(script)
	area.set("controller", self)

func _show_lecture_prompt():
	if character_data.ch1_teaching_done:
		return
	
	if dialogue_box:
		var lines = [{
			"name": "Professor",
			"text": "Are you ready to start the lecture?",
			"choices": ["Yes", "No"]
		}]
		
		dialogue_box.choice_selected.connect(_on_lecture_choice, CONNECT_ONE_SHOT)
		dialogue_box.start(lines)

func _on_lecture_choice(choice_index: int):
	if choice_index == 0:
		# Wait a tiny bit for the dialogue box to cleanly close and unfreeze the player,
		# then we immediately freeze them again for the cutscene.
		await get_tree().create_timer(0.1).timeout
		
		var area = teacher.get_node_or_null("TeacherLecturePromptArea")
		if area:
			area.queue_free()
		teacher.collision_layer = 1
		
		_enter_phase_2()

# -----------------------------------------------------------------------
#  PHASE 2 — Teaching cutscene
# -----------------------------------------------------------------------

func _enter_phase_2():
	var qm = get_node_or_null("/root/QuestManager")
	if qm:
		qm.hide_quest()

	var audio_manager = get_node_or_null("/root/AudioManager")
	if audio_manager and audio_manager.has_method("play_track"):
		audio_manager.play_track("SHS_PROFESSOR_TEACHING")

	# 1. Freeze the player
	if player:
		player.can_move = false

	# 2. Fade out, sit player instantly, fade in
	await _fade_screen(true, 0.5)
	_sit_player_instantly()
	await _fade_screen(false, 0.5)

	# 3. Show the teaching cutscene sequence
	await _play_teaching_sequence()

	# 4. Mark teaching as done
	character_data.ch1_teaching_done = true

	# 5. Show the quiz
	_show_quiz()

func _sit_player_instantly():
	if not player:
		return
	player.position = PLAYER_CHAIR_POS + CHAIR_SEAT_OFFSET
	player.is_sitting = true
	player.play_sitting_animation("up")
	var shadow = player.get_node_or_null("Shadow")
	if shadow:
		shadow.visible = false

func _play_teaching_sequence():
	# Multi-part teaching sequence with fullscreen slides + student banter
	# All lines use dialogue box + fullscreen images (no chat bubbles — they go off-screen)
	# Quiz-relevant terms are highlighted with [color=yellow][b]...[/b][/color]
	
	# Slide texture paths
	const SLIDES = "res://Textures/SHS_Prof_Teaching_Slides/"
	
	# Pick gender-appropriate student images
	var is_male = character_data.selected_gender == "male"
	var img_student_raising = SLIDES + ("StudentRaisingHandMale.png" if is_male else "StudentRaisingHandFemale.png")
	var img_student_talking = SLIDES + ("StudentTalkingMale.png" if is_male else "StudentTalkingFemale.png")
	var img_player_with_students = SLIDES + ("PlayerWithStudentsMale.png" if is_male else "PlayerWithStudentsFemale.png")
	var pname: String = "You"
	if character_data and character_data.player_name != "":
		pname = character_data.player_name
	_dialogue_log.clear()
	
	# ─── Part 1: Introduction ──────────────────────────────────────────
	_show_teaching_image_fullscreen(SLIDES + "TeacherFacingStudentStanding.png")
	_set_slide_faq([
		{ "q": "Why start with Python's history?", "a": "Knowing why Python was built helps you understand why its syntax is so clean and beginner-friendly.", "source": "Python Module 1 (Lesson 1, pp. 6-9) | https://docs.python.org/3/tutorial/appetite.html" },
		{ "q": "Will this be on the quiz?", "a": "Yes! Pay attention to the highlighted yellow terms — creators, dates, and key concepts.", "source": "Python Module 1 (Lesson 1, pp. 6-9) | https://docs.python.org/3/tutorial/appetite.html" }
	])
	
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor", "text": "Good morning, class! Since you are all graduating soon, this will be our very last lesson." },
			{ "name": "Professor", "text": "And fittingly, today we'll be diving into the history of [color=#f0c674]Python[/color]." },
			{ "name": "Professor", "text": "Pay attention — there will be a [color=#f0c674]quiz[/color] at the end!" }
		])
		await dialogue_box.dialogue_finished
	
	# ─── Part 2: Creator & Origins (Quiz Q1, Q3, Q6) ─────────────────────
	_change_teaching_image(SLIDES + "TeacherFacingStudentPointingAtBoard.png")
	_set_slide_faq([
		{ "q": "Who created Python again?", "a": "Guido van Rossum, a Dutch programmer, started creating Python in December 1989.", "source": "Python Module 1 (Lesson 1, pp. 6-7) | https://docs.python.org/3/faq/general.html" },
		{ "q": "What was the ABC language?", "a": "ABC was a teaching language Guido worked on earlier; it inspired Python's indentation and clean syntax.", "source": "Python Module 1 (Lesson 1, pp. 6-7) | https://docs.python.org/3/faq/general.html" }
	])
	
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor", "text": "[color=#f0c674]Python[/color] was created by a Dutch programmer named [color=#f0c674]Guido van Rossum[/color]." },
			{ "name": "Professor", "text": "He began working on it back in [color=#f0c674]1989[/color] — that's over 30 years ago!" },
			{ "name": "Professor", "text": "Before Python, he worked on a language called [color=#f0c674]ABC[/color], which heavily influenced Python's clean structure." }
		])
		await dialogue_box.dialogue_finished
	
	# Interactive "Raise Hand" choice before showing StudentRaisingHand
	var hand_choice: int = 0
	if dialogue_box:
		var _on_hand_choice := func(idx: int):
			hand_choice = idx
		dialogue_box.choice_selected.connect(_on_hand_choice, CONNECT_ONE_SHOT)
		_show_dialogue_with_log(dialogue_box, [{
			"name": pname,
			"text": "I want to [b]raise my hand[/b] and ask a question...",
			"choices": ["Is Python named after the snake?", "Why did Guido move on from ABC?"]
		}])
		await dialogue_box.dialogue_finished
	
	_change_teaching_image(img_student_raising)
	
	if hand_choice == 1:
		if dialogue_box:
			_show_dialogue_with_log(dialogue_box, [
				{ "name": pname, "text": "Sir! Why did Guido move on from ABC to make a brand-new language?" }
			])
			await dialogue_box.dialogue_finished
		_change_teaching_image(SLIDES + "TeacherFacingStudentArmsCrossed2.png")
		if dialogue_box:
			_show_dialogue_with_log(dialogue_box, [
				{ "name": "Professor", "text": "Great question! ABC had clean syntax, but it was hard to extend with new features." },
				{ "name": "Professor", "text": "So Guido kept the clean style and built a more flexible language — [color=#f0c674]Python[/color]!" }
			])
			await dialogue_box.dialogue_finished
		_change_teaching_image(img_student_talking)
		if dialogue_box:
			_show_dialogue_with_log(dialogue_box, [
				{ "name": "Student", "text": "Wait, speaking of the name... is it named after the snake? 🐍" }
			])
			await dialogue_box.dialogue_finished
	else:
		if dialogue_box:
			_show_dialogue_with_log(dialogue_box, [
				{ "name": pname, "text": "Sir! Is Python named after the snake? 🐍" }
			])
			await dialogue_box.dialogue_finished
	
	# Professor reacts (amused)
	_change_teaching_image(SLIDES + "TeacherFacingStudentArmsCrossed2.png")
	
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor", "text": "Ha! That's actually a very common misconception." },
			{ "name": "Professor", "text": "A lot of people think it's named after a snake, but nope!" }
		])
		await dialogue_box.dialogue_finished
	
	# ─── Part 3: The Name (Quiz Q2) ───────────────────────────────────
	_change_teaching_image(SLIDES + "TeacherFacingWWhiteboardLookingAtStudents1.png")
	_set_slide_faq([
		{ "q": "Why Monty Python?", "a": "Guido wanted a short, unique, and slightly mysterious name — and he loved the comedy troupe Monty Python.", "source": "Python Crash Course (Matthes, 2023, Ch. 1, p. 3) | https://docs.python.org/3/faq/general.html" },
		{ "q": "Why is the logo two snakes then?", "a": "Because 'python' is a snake in real life, the community adopted snake mascots later, even though the name came from comedy.", "source": "Python Crash Course (Matthes, 2023, Ch. 1, p. 3) | https://docs.python.org/3/faq/general.html" }
	])
	
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor", "text": "The name actually comes from a British comedy show..." },
			{ "name": "Professor", "text": "[color=#f0c674]\"Monty Python's Flying Circus!\"[/color] Guido was a huge fan." },
			{ "name": "Professor", "text": "He wanted his programming language to be just as fun and approachable." }
		])
		await dialogue_box.dialogue_finished
	
	# Student reacts — surprised
	_change_teaching_image(img_student_talking)
	
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Student", "text": "Wait, so it's from a comedy show? That's actually cool!" }
		])
		await dialogue_box.dialogue_finished
	
	# Another student reacts — funny (use raising hand variant for variety)
	_change_teaching_image(img_student_raising)
	
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Student", "text": "I thought programmers were supposed to be serious... guess not! 😂" }
		])
		await dialogue_box.dialogue_finished
	
	# Mid-Lecture QuickCheck 1 — Why the Name Python?
	await _run_shs_quick_check(
		"Where did the name [b]Python[/b] actually come from?",
		[
			"A species of Burmese snake",
			"Monty Python's Flying Circus",
			"Guido van Rossum's pet"
		],
		1,
		"Guido named it after the British comedy show Monty Python's Flying Circus!",
		"Python Crash Course (Matthes, 2023, Ch. 1, p. 3) | https://docs.python.org/3/faq/general.html"
	)
	
	# ─── Part 4: Design Goals, Zen, and Foundation (Quiz Q4, Q7, Q8, Q9) ───────────────────────────────
	_change_teaching_image(SLIDES + "TeacherFacingWWhiteboardLookingAtStudents2.png")
	_set_slide_faq([
		{ "q": "What is The Zen of Python?", "a": "It's 19 guiding principles (like 'Simple is better than complex') written by Tim Peters. You can even type `import this` in Python!", "source": "Python Module 1 (Lessons 1 & 7, pp. 6, 40-42) | https://peps.python.org/pep-0020/" },
		{ "q": "What does the PSF do?", "a": "The Python Software Foundation is the non-profit that manages Python's open-source license, conferences, and community.", "source": "Python Software Foundation | https://www.python.org/psf/" }
	])
	
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor", "text": "Now, one of Python's core design goals is [color=#f0c674]readability and simplicity[/color]." },
			{ "name": "Professor", "text": "It even has a 19-principle guide for writing good code, called [color=#f0c674]The Zen of Python[/color]." },
			{ "name": "Professor", "text": "To protect and promote the language, the [color=#f0c674]Python Software Foundation[/color] was created!" }
		])
		await dialogue_box.dialogue_finished
	
	# Student raises hand — asks about readability
	_change_teaching_image(img_student_raising)
	
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Student", "text": "So that's why the code almost looks like plain English? That's neat!" }
		])
		await dialogue_box.dialogue_finished
	
	_change_teaching_image(SLIDES + "TeacherFacingStudentArmsCrossed1.png")
	
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor", "text": "Exactly! That's one of the reasons [color=#f0c674]Python[/color] is so popular with beginners." },
			{ "name": "Professor", "text": "Another major milestone was [color=#f0c674]Python 3.0[/color] released in [color=#f0c674]2008[/color], designed to fix old language flaws." }
		])
		await dialogue_box.dialogue_finished
	
	# ─── Part 5: Python Today (Quiz Q5, Q10) ───────────────────────────────
	_change_teaching_image(SLIDES + "TeacherFacingWWhiteboardLookingAtStudents3.png")
	_set_slide_faq([
		{ "q": "How does NASA use Python?", "a": "NASA uses Python for scientific computing, data analysis, and automating spacecraft/mission workflows.", "source": "Python Module 1 (Lesson 1, pp. 7-8) | https://www.python.org/success-stories/" },
		{ "q": "What is Django used for?", "a": "Django is a high-level Python web framework used to build fast, secure backends — just like what you'll build in DjangoQuest!", "source": "Django 6.1 Docs (Ch. 2.1, p. 7) | https://docs.djangoproject.com/en/6.1/intro/overview/" }
	])
	
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor", "text": "Today, [color=#f0c674]Python[/color] is used everywhere. Even [color=#f0c674]NASA[/color] uses it for space-related tasks." },
			{ "name": "Professor", "text": "Companies like Google and Netflix also rely heavily on it." },
			{ "name": "Professor", "text": "It's also famous for its powerful web development framework, [color=#f0c674]Django[/color], which is what we will learn!" }
		])
		await dialogue_box.dialogue_finished
	
	# Student reacts — amazed
	_change_teaching_image(img_student_raising)
	
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Student", "text": "Wow, even NASA uses it?! That's awesome! 🚀" }
		])
		await dialogue_box.dialogue_finished
	
	_change_teaching_image(img_student_talking)
	
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Student", "text": "I can't wait to build a web app with Django!" }
		])
		await dialogue_box.dialogue_finished
	
	# Mid-Lecture QuickCheck 2 — Python Today
	await _run_shs_quick_check(
		"Which [b]Python web framework[/b] will we be learning to build web apps?",
		[
			"Django",
			"React",
			"Laravel"
		],
		0,
		"Django is Python's famous full-featured web development framework!",
		"Django 6.1 Official Documentation Manual (pp. 7-12) | https://docs.djangoproject.com/en/6.1/"
	)
	
	# ─── Part 6: Wrap-up & Quiz Announcement ──────────────────────────
	_change_teaching_image(SLIDES + "TeacherFacingStudentStanding.png")
	_set_slide_faq([])
	
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor", "text": "Alright class, that wraps up our lesson on [color=#f0c674]Python's history[/color]!" },
			{ "name": "Professor", "text": "The foundational concepts are from our [color=#f0c674]Computer Programming 1 Course Module[/color], while the extra history and lore come from [color=#f0c674]Python Crash Course (Matthes, 2023)[/color] and the official [color=#f0c674]Python Documentation[/color]!" },
			{ "name": "Professor", "text": "Now, let's see how well you were paying attention..." },
			{ "name": "Professor", "text": "Time for a quick [color=#f0c674]quiz[/color]! Good luck!" }
		])
		await dialogue_box.dialogue_finished
	
	# Hide the image before the quiz starts
	_hide_teaching_image()
	# Don't unfreeze the player yet — quiz comes next


# ── Fullscreen Teaching Image Helpers ─────────────────────────────────

var _teaching_canvas: CanvasLayer = null
var _teaching_texture_rect: TextureRect = null

func _show_teaching_image_fullscreen(texture_path: String):
	# Create the canvas layer if it doesn't exist yet
	if not _teaching_canvas:
		_teaching_canvas = CanvasLayer.new()
		_teaching_canvas.name = "TeachingImageLayer"
		_teaching_canvas.layer = 5
		get_parent().add_child(_teaching_canvas)
		
		_teaching_texture_rect = TextureRect.new()
		_teaching_texture_rect.name = "TeachingImage"
		_teaching_texture_rect.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
		_teaching_texture_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		_teaching_texture_rect.anchors_preset = Control.PRESET_FULL_RECT
		_teaching_texture_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		_teaching_canvas.add_child(_teaching_texture_rect)
		
		var pill_bar = HBoxContainer.new()
		pill_bar.name = "SlideHeaderPills"
		pill_bar.anchor_left = 1.0
		pill_bar.anchor_right = 1.0
		pill_bar.anchor_top = 0.0
		pill_bar.anchor_bottom = 0.0
		pill_bar.offset_left = -280
		pill_bar.offset_top = 14
		pill_bar.offset_right = -14
		pill_bar.offset_bottom = 50
		pill_bar.alignment = BoxContainer.ALIGNMENT_END
		pill_bar.add_theme_constant_override("separation", 8)
		_teaching_canvas.add_child(pill_bar)
		
		var pixel_font = preload("res://Textures/Fonts/Pixelify_Sans/PixelifySans-VariableFont_wght.ttf")
		
		_ask_prof_btn = Button.new()
		_ask_prof_btn.name = "AskProfButton"
		_ask_prof_btn.text = "❓ Ask Prof"
		_ask_prof_btn.custom_minimum_size = Vector2(118, 34)
		_ask_prof_btn.add_theme_font_override("font", pixel_font)
		_ask_prof_btn.add_theme_font_size_override("font_size", 13)
		_ask_prof_btn.add_theme_color_override("font_color", Color(0.88, 0.94, 1.0))
		_ask_prof_btn.visible = false
		_style_header_pill(_ask_prof_btn)
		_ask_prof_btn.pressed.connect(_toggle_ask_prof_overlay)
		pill_bar.add_child(_ask_prof_btn)
		
		_slide_log_btn = Button.new()
		_slide_log_btn.name = "SlideLogButton"
		_slide_log_btn.text = "📜 Log"
		_slide_log_btn.custom_minimum_size = Vector2(92, 34)
		_slide_log_btn.add_theme_font_override("font", pixel_font)
		_slide_log_btn.add_theme_font_size_override("font_size", 13)
		_slide_log_btn.add_theme_color_override("font_color", Color(0.88, 0.94, 1.0))
		_style_header_pill(_slide_log_btn)
		_slide_log_btn.pressed.connect(_toggle_log_overlay)
		pill_bar.add_child(_slide_log_btn)
		
	# Load and set the texture
	var tex = load(texture_path)
	if tex:
		_teaching_texture_rect.texture = tex
	
	_teaching_canvas.visible = true

func _change_teaching_image(texture_path: String):
	if _teaching_texture_rect:
		var tex = load(texture_path)
		if tex:
			_teaching_texture_rect.texture = tex
		if _teaching_canvas:
			_teaching_canvas.visible = true
	else:
		_show_teaching_image_fullscreen(texture_path)

func _hide_teaching_image():
	_close_ask_prof_overlay()
	if _log_overlay and is_instance_valid(_log_overlay):
		_log_overlay.visible = false
	if _teaching_canvas:
		_teaching_canvas.visible = false

func _cleanup_teaching_image():
	_close_ask_prof_overlay()
	if _log_overlay and is_instance_valid(_log_overlay):
		_log_overlay.queue_free()
		_log_overlay = null
		_log_rtl = null
	if _teaching_canvas:
		_teaching_canvas.queue_free()
		_teaching_canvas = null
		_teaching_texture_rect = null
		_ask_prof_btn = null
		_slide_log_btn = null

## Spawn or reuse a chat bubble on any NPC node and start dialogue
func _start_bubble_on(npc: Node2D, bubble_scene: PackedScene, lines: Array):
	var bubble = npc.get_node_or_null("ChatBubble")
	if not bubble:
		bubble = bubble_scene.instantiate()
		bubble.name = "ChatBubble"
		npc.add_child(bubble)
	bubble.start(lines, null)
	return bubble

# -----------------------------------------------------------------------
#  QUIZ
# -----------------------------------------------------------------------

func _show_quiz():
	# ─── DEBUG SKIP QUIZ ────────────────────────────────────────────
	var DEBUG_SKIP_QUIZ: bool = character_data.is_dev_skip("shs_quiz", false) if character_data else false
	if DEBUG_SKIP_QUIZ:
		_on_quiz_completed(3)
		return
	# ─── END OF DEBUG SKIP QUIZ ────────────────────────────────────────────

	var qm = get_node_or_null("/root/QuestManager")
	if qm:
		qm.hide_quest()

	# Instantiate the quiz as a CanvasLayer overlay
	var quiz_canvas = CanvasLayer.new()
	quiz_canvas.name = "QuizOverlay"
	quiz_canvas.layer = 10
	get_parent().add_child(quiz_canvas)

	var quiz_instance = QUIZ_SCENE.instantiate()
	quiz_canvas.add_child(quiz_instance)

	# Connect to the quiz completed signal
	quiz_instance.quiz_completed.connect(_on_quiz_completed)

func _on_quiz_completed(score: int):
	print("Ch1Controller: Quiz completed with score: ", score)

	# Clean up quiz overlay
	var quiz_overlay = get_parent().get_node_or_null("QuizOverlay")
	if quiz_overlay:
		quiz_overlay.queue_free()

	if score >= 3:
		# Store the score — if this was a remedial attempt, save as remedial score
		if _did_remedial_class:
			character_data.ch1_remedial_score = score
		else:
			character_data.ch1_quiz_score = score
		character_data.ch1_quiz_done = true
		_enter_phase_3()
	else:
		# Store the failing first-attempt score before entering remedial
		character_data.ch1_quiz_score = score
		_enter_remedial_phase()

func _enter_remedial_phase():
	_did_remedial_class = true
	character_data.ch1_did_remedial = true
	var audio_manager = get_node_or_null("/root/AudioManager")
	if audio_manager and audio_manager.has_method("play_track"):
		audio_manager.play_track("REMEDIAL")
	var qm = get_node_or_null("/root/QuestManager")
	if qm:
		qm.hide_quest()
	# Freeze the player so they can't move during the long fade
	if player: player.can_move = false

	# Fade out
	await _fade_screen(true, 1.2)
	
	# Hide BFs
	if male_bf:
		male_bf.visible = false
		male_bf.process_mode = Node.PROCESS_MODE_DISABLED
	if female_bf:
		female_bf.visible = false
		female_bf.process_mode = Node.PROCESS_MODE_DISABLED
		
	# Ensure player remains seated
	_sit_player_instantly()
		
	# Fade back in
	await _fade_screen(false, 1.2)
	
	if dialogue_box:
		var lines = [
			{ "name": "Professor", "text": "It seems you didn't quite grasp the material." },
			{ "name": "Professor", "text": "Since the rest of the class has left, we will have a remedial session." }
		]
		dialogue_box.dialogue_finished.connect(_start_remedial_sequence, CONNECT_ONE_SHOT)
		dialogue_box.start(lines)

func _start_remedial_sequence():
	await _play_teaching_sequence()
	_show_quiz()

# -----------------------------------------------------------------------
#  PHASE 3 — Post-quiz: stand up, BFs move to hallway, player walks free
# -----------------------------------------------------------------------

func _enter_phase_3():
	# Freeze the player so they can't move during the long fade
	if player: player.can_move = false

	# Fade out first to hide transitions — make it longer and smoother
	await _fade_screen(true, 1.2)

	# Stand the player up
	if player:
		player.is_sitting = false
		player.can_move = true
		player.play_idle_animation("down")
		var shadow = player.get_node_or_null("Shadow")
		if shadow:
			shadow.visible = true

	# Move BFs to hallway silently (no dialogue yet)
	_place_bfs_in_hallway()

	# Fade back in (longer/smoother)
	await _fade_screen(false, 1.2)

	# Make the teacher say class is over
	if teacher:
		teacher.dialogue_line_1 = "Class is over. You can go now."
		teacher.dialogue_line_2 = ""
		teacher.dialogue_line_3 = ""
		teacher.dialogue_line_4 = ""
		teacher.dialogue_line_5 = ""

	# Set up interaction on BFs so player can talk to them in the hallway
	_setup_hallway_bf_interactions()

	var qm = get_node_or_null("/root/QuestManager")
	if qm and qm.has_method("reset_suppression"):
		qm.reset_suppression()
	_sync_school_quest()

func _place_bfs_in_hallway():
	if male_bf:
		male_bf.position = MALE_BF_HALLWAY_POS
		male_bf.visible = true
		male_bf.process_mode = Node.PROCESS_MODE_INHERIT
		var male_sprite = male_bf.get_node_or_null("AnimatedSprite2D")
		if male_sprite:
			male_sprite.play("male_student_idle_down")

	if female_bf:
		female_bf.position = FEMALE_BF_HALLWAY_POS
		female_bf.visible = true
		female_bf.process_mode = Node.PROCESS_MODE_INHERIT
		var female_sprite = female_bf.get_node_or_null("AnimatedSprite2D")
		if female_sprite:
			female_sprite.play("female_student_idle_down")

# -----------------------------------------------------------------------
#  HALLWAY INTERACTION — talk to BFs, then they walk away
# -----------------------------------------------------------------------


func _setup_hallway_bf_interactions():
	# If BFs already left (post-dialogue done), hide them and skip
	if character_data.ch1_post_quiz_dialogue_done:
		if male_bf:
			male_bf.visible = false
		if female_bf:
			female_bf.visible = false
		return

	_add_hallway_interactable(male_bf, "HallwayAreaMale")
	_add_hallway_interactable(female_bf, "HallwayAreaFemale")

func _add_hallway_interactable(npc: Node, area_name: String):
	if not npc:
		return

	# Don't duplicate
	if npc.get_node_or_null(area_name):
		return

	var area = Area2D.new()
	area.name = area_name
	area.collision_layer = 0
	area.collision_mask = 1  # detect player body
	npc.add_child(area)

	var shape = CollisionShape2D.new()
	var circle = CircleShape2D.new()
	circle.radius = 24.0
	shape.shape = circle
	shape.position = Vector2(0, 9)
	area.add_child(shape)

	# Use the existing Label node on the NPC
	var label = npc.get_node_or_null("Label")
	if label:
		label.visible = false
		area.body_entered.connect(func(body):
			if body.is_in_group("player"):
				label.visible = true
		)
		area.body_exited.connect(func(body):
			if body.is_in_group("player"):
				label.visible = false
		)

	# Store a reference to the controller so interact() can call back
	area.set_meta("controller", self)

func _process(_delta):
	# Listen for interact key while near a hallway BF
	if _hallway_dialogue_played or not character_data.ch1_quiz_done or character_data.ch1_post_quiz_dialogue_done:
		return

	if Input.is_action_just_pressed("interact"):
		if _is_player_near_hallway_bf():
			_start_hallway_dialogue()

func _is_player_near_hallway_bf() -> bool:
	if not player:
		return false
	if male_bf and male_bf.visible:
		if player.global_position.distance_to(male_bf.global_position) < 35:
			return true
	if female_bf and female_bf.visible:
		if player.global_position.distance_to(female_bf.global_position) < 35:
			return true
	return false

func _start_hallway_dialogue():
	_hallway_dialogue_played = true

	# Freeze the player
	if player:
		player.can_move = false

	# Get the player name for dialogue
	var pname = "You"
	if character_data and character_data.player_name != "":
		pname = character_data.player_name

	var hallway_lines = []
	
	if _did_remedial_class:
		hallway_lines.append({ "name": "Male Best Friend", "text": "Hey, we waited for you! How was the remedial?" })
		hallway_lines.append({ "name": pname, "text": "It was rough, but I got through it." })
	else:
		hallway_lines.append({ "name": pname, "text": "Hey! Class is finally over." })
		
	hallway_lines.append_array([
		{ "name": pname, "text": "I'm planning on going to the computer shop after this." },
		{ "name": "Male Best Friend", "text": "Nice! We'll probably just hang out in front of 7-Eleven." },
		{ "name": "Female Best Friend", "text": "Yeah, we'll be there if you need us!" },
		{ "name": pname, "text": "Alright, see you guys later then!" }
	])

	if dialogue_box:
		dialogue_box.dialogue_finished.connect(_on_hallway_dialogue_finished, CONNECT_ONE_SHOT)
		dialogue_box.start(hallway_lines)
	else:
		_on_hallway_dialogue_finished()

func _on_hallway_dialogue_finished():
	# The DialogueBox automatically unfreezes the player on close.
	# Re-freeze them so they must wait for the BFs to walk away!
	if player: player.can_move = false

	# Hide the interaction labels
	for npc in [male_bf, female_bf]:
		if npc:
			var lbl = npc.get_node_or_null("Label")
			if lbl:
				lbl.visible = false

	# Play walk-away animation: BFs walk upward and disappear
	await _bfs_walk_away()

	# Mark as done
	character_data.ch1_post_quiz_dialogue_done = true
	
	# Unlock the exit doors now that we've talked to them
	var root = get_parent()
	var door1 = root.get_node_or_null("YSortLayer/ExitDoor1")
	var door2 = root.get_node_or_null("YSortLayer/ExitDoor2")
	if door1: door1.unlock()
	if door2: door2.unlock()

	# Unfreeze the player
	if player:
		player.can_move = true

	var qm2 = get_node_or_null("/root/QuestManager")
	if qm2 and qm2.has_method("reset_suppression"):
		qm2.reset_suppression()
	_sync_school_quest()

func _bfs_walk_away():
	# Both BFs turn to face up and walk upward out of view
	var walk_duration = 2.0
	var walk_distance = 200.0  # pixels upward

	_walk_bf_away_one(male_bf, "male_student_walking_up", walk_duration, walk_distance)
	_walk_bf_away_one(female_bf, "female_student_walking_up", walk_duration, walk_distance)
	await get_tree().create_timer(walk_duration + 0.55).timeout

	# Hide them and disable collision — they've "left" for 7-11
	for npc in [male_bf, female_bf]:
		if npc:
			npc.visible = false
			npc.process_mode = Node.PROCESS_MODE_DISABLED
	_set_friend_chairs_reserved(false)


func _set_friend_chairs_reserved(reserved: bool) -> void:
	var root := get_parent()
	if not root:
		return
	for chair_name in ["SchoolChairFacingUp22", "SchoolChairFacingUp23"]:
		var chair := root.find_child(chair_name, true, false)
		if chair and chair.has_method("set_reserved_by_npc"):
			chair.set_reserved_by_npc(reserved)

func _walk_bf_away_one(npc: Node2D, up_animation: String, walk_duration: float, walk_distance: float) -> void:
	if not npc:
		return
	_disable_npc_collision_for_walk(npc)
	var sprite = npc.get_node_or_null("AnimatedSprite2D")
	if sprite:
		sprite.play(up_animation)

	var target_y = npc.position.y - walk_distance
	var tween = create_tween()
	tween.tween_property(npc, "position:y", target_y, walk_duration)

func _disable_npc_collision_for_walk(npc: Node) -> void:
	if npc is CollisionObject2D:
		(npc as CollisionObject2D).collision_layer = 0
		(npc as CollisionObject2D).collision_mask = 0
	for child in npc.get_children():
		if child is CollisionObject2D:
			(child as CollisionObject2D).collision_layer = 0
			(child as CollisionObject2D).collision_mask = 0
		elif child is CollisionShape2D:
			(child as CollisionShape2D).disabled = true

# -----------------------------------------------------------------------
#  HELPERS
# -----------------------------------------------------------------------

func _fade_screen(fade_out: bool, duration: float = 0.5):
	var transition = get_node_or_null("/root/SceneTransition")
	if not transition: return
	var rect = transition.get_node_or_null("ColorRect")
	if not rect: return

	var target_alpha = 1.0 if fade_out else 0.0
	var tween = create_tween()
	tween.tween_property(rect, "color:a", target_alpha, duration).set_ease(Tween.EASE_IN_OUT)
	await tween.finished

func _get_dialogue_box():
	var boxes = get_tree().get_nodes_in_group("dialogue_box")
	if boxes.size() > 0:
		return boxes[0]
	var root = get_parent()
	for child in root.get_children():
		if child.has_method("start") and child is CanvasLayer:
			return child
	return null


func _sync_school_quest():
	var qm = get_node_or_null("/root/QuestManager")
	if qm and qm.has_method("refresh_ch1_school_quest"):
		qm.refresh_ch1_school_quest()


# ── Interactive Lecture Helpers (QuickCheck, Ask Prof, Slide Log) ─────

func _style_header_pill(btn: Button) -> void:
	if not btn:
		return
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.08, 0.12, 0.24, 0.94)
	normal.border_color = Color(0.42, 0.65, 0.98, 0.9)
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(8)
	normal.set_content_margin_all(6)
	var hover := normal.duplicate()
	hover.bg_color = normal.bg_color.lightened(0.15)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)


func _set_slide_faq(faq_list: Array) -> void:
	_current_faq = faq_list
	_close_ask_prof_overlay()
	if _ask_prof_btn:
		_ask_prof_btn.visible = not faq_list.is_empty()


func _close_ask_prof_overlay() -> void:
	if _ask_prof_overlay and is_instance_valid(_ask_prof_overlay):
		_ask_prof_overlay.queue_free()
		_ask_prof_overlay = null
	if dialogue_box and is_instance_valid(dialogue_box) and dialogue_box is CanvasLayer:
		dialogue_box.visible = true


func _toggle_ask_prof_overlay() -> void:
	if _ask_prof_overlay and is_instance_valid(_ask_prof_overlay):
		_close_ask_prof_overlay()
		return
	if _current_faq.is_empty():
		return

	if dialogue_box and is_instance_valid(dialogue_box) and dialogue_box is CanvasLayer:
		dialogue_box.visible = false

	_ask_prof_overlay = CanvasLayer.new()
	_ask_prof_overlay.layer = 65
	_ask_prof_overlay.name = "SHSAskProfOverlay"
	get_tree().current_scene.add_child(_ask_prof_overlay)

	var backdrop := ColorRect.new()
	backdrop.color = Color(0, 0, 0, 0.58)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_ask_prof_overlay.add_child(backdrop)

	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.offset_left = -270
	panel.offset_right = 270
	panel.offset_top = -175
	panel.offset_bottom = 175

	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.055, 0.08, 0.145, 0.97)
	panel_style.border_color = Color(0.38, 0.62, 0.96, 0.92)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(12)
	panel_style.set_content_margin_all(16)
	panel.add_theme_stylebox_override("panel", panel_style)
	_ask_prof_overlay.add_child(panel)

	var pixel_font = preload("res://Textures/Fonts/Pixelify_Sans/PixelifySans-VariableFont_wght.ttf")

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)

	var header := HBoxContainer.new()
	vbox.add_child(header)

	var title := Label.new()
	title.text = "❓  Ask Professor"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_override("font", pixel_font)
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", Color(0.86, 0.93, 1.0))
	header.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "✕"
	close_btn.custom_minimum_size = Vector2(32, 30)
	close_btn.add_theme_font_override("font", pixel_font)
	close_btn.add_theme_font_size_override("font_size", 13)
	close_btn.pressed.connect(_close_ask_prof_overlay)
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

	var source_panel := PanelContainer.new()
	source_panel.visible = false
	var src_style := StyleBoxFlat.new()
	src_style.bg_color = Color(0.08, 0.12, 0.22, 0.92)
	src_style.border_color = Color(0.30, 0.46, 0.74, 0.7)
	src_style.set_border_width_all(1)
	src_style.set_corner_radius_all(6)
	src_style.set_content_margin_all(8)
	source_panel.add_theme_stylebox_override("panel", src_style)
	vbox.add_child(source_panel)

	var src_hbox := HBoxContainer.new()
	src_hbox.add_theme_constant_override("separation", 8)
	source_panel.add_child(src_hbox)

	var src_lbl := Label.new()
	src_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	src_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	src_lbl.add_theme_font_override("font", pixel_font)
	src_lbl.add_theme_font_size_override("font_size", 11)
	src_lbl.add_theme_color_override("font_color", Color(0.68, 0.80, 0.98))
	src_hbox.add_child(src_lbl)

	var src_url_state := {"url": ""}
	var src_btn := Button.new()
	src_btn.text = "📖 Open Link"
	src_btn.visible = false
	src_btn.custom_minimum_size = Vector2(92, 24)
	src_btn.add_theme_font_override("font", pixel_font)
	src_btn.add_theme_font_size_override("font_size", 11)
	src_btn.pressed.connect(func():
		if not src_url_state["url"].is_empty():
			OS.shell_open(src_url_state["url"])
	)
	src_hbox.add_child(src_btn)

	for item in _current_faq:
		var q_text := str(item.get("q", ""))
		var a_text := str(item.get("a", ""))
		var s_text := str(item.get("source", ""))
		var q_btn := Button.new()
		q_btn.text = "💬  " + q_text
		q_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		q_btn.custom_minimum_size = Vector2(0, 34)
		q_btn.add_theme_font_override("font", pixel_font)
		q_btn.add_theme_font_size_override("font_size", 12)
		q_btn.add_theme_color_override("font_color", Color(0.92, 0.96, 1.0))

		var q_normal := StyleBoxFlat.new()
		q_normal.bg_color = Color(0.11, 0.16, 0.27, 0.96)
		q_normal.border_color = Color(0.32, 0.48, 0.8, 0.85)
		q_normal.set_border_width_all(1)
		q_normal.set_corner_radius_all(6)
		q_normal.set_content_margin_all(8)
		var q_hover := q_normal.duplicate()
		q_hover.bg_color = Color(0.18, 0.27, 0.44, 1.0)
		q_btn.add_theme_stylebox_override("normal", q_normal)
		q_btn.add_theme_stylebox_override("hover", q_hover)

		q_btn.pressed.connect(func():
			answer_lbl.text = "👨‍🏫 " + a_text
			answer_panel.visible = true
			if not s_text.is_empty():
				src_lbl.text = "📖 Source: " + s_text
				source_panel.visible = true
				var rx := RegEx.new()
				src_url_state["url"] = ""
				if rx.compile("https?://[^\\s\\|\\)\\]]+") == OK:
					var m := rx.search(s_text)
					if m:
						src_url_state["url"] = m.get_string()
				src_btn.visible = not src_url_state["url"].is_empty()
			else:
				source_panel.visible = false
		)
		questions_box.add_child(q_btn)


func _run_shs_quick_check(question: String, options: Array, correct_index: int, explanation: String = "", source: String = "") -> void:
	if dialogue_box:
		_show_dialogue_with_log(dialogue_box, [
			{ "name": "Professor", "text": "Before we move on, let's do a quick check on what we just covered!" }
		])
		await dialogue_box.dialogue_finished

	var qc_layer := CanvasLayer.new()
	qc_layer.layer = 65
	qc_layer.name = "SHSQuickCheckOverlay"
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

	var continue_btn := Button.new()
	continue_btn.text = "Continue →"
	continue_btn.visible = false
	continue_btn.custom_minimum_size = Vector2(140, 34)
	continue_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	continue_btn.add_theme_font_override("font", pixel_font)
	continue_btn.add_theme_font_size_override("font_size", 13)
	_style_header_pill(continue_btn)
	var src_panel := PanelContainer.new()
	src_panel.visible = false
	var src_st := StyleBoxFlat.new()
	src_st.bg_color = Color(0.08, 0.12, 0.22, 0.92)
	src_st.border_color = Color(0.30, 0.46, 0.74, 0.7)
	src_st.set_border_width_all(1)
	src_st.set_corner_radius_all(6)
	src_st.set_content_margin_all(8)
	src_panel.add_theme_stylebox_override("panel", src_st)
	vbox.add_child(src_panel)

	var src_hbox := HBoxContainer.new()
	src_hbox.add_theme_constant_override("separation", 8)
	src_panel.add_child(src_hbox)

	var src_lbl := Label.new()
	src_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	src_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	src_lbl.add_theme_font_override("font", pixel_font)
	src_lbl.add_theme_font_size_override("font_size", 11)
	src_lbl.add_theme_color_override("font_color", Color(0.68, 0.80, 0.98))
	src_hbox.add_child(src_lbl)

	var src_url := ""
	var rx := RegEx.new()
	if not source.is_empty() and rx.compile("https?://[^\\s\\|\\)\\]]+") == OK:
		var m := rx.search(source)
		if m:
			src_url = m.get_string()

	var src_btn := Button.new()
	src_btn.text = "📖 Open Link"
	src_btn.visible = false
	src_btn.custom_minimum_size = Vector2(92, 24)
	src_btn.add_theme_font_override("font", pixel_font)
	src_btn.add_theme_font_size_override("font_size", 11)
	src_btn.pressed.connect(func():
		if not src_url.is_empty():
			OS.shell_open(src_url)
	)
	src_hbox.add_child(src_btn)

	vbox.add_child(continue_btn)

	var state := { "first_try": true, "done": false }

	for i in range(options.size()):
		var btn := Button.new()
		btn.text = "%s)  %s" % [char(65 + i), str(options[i])]
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.custom_minimum_size = Vector2(0, 36)
		btn.add_theme_font_override("font", pixel_font)
		btn.add_theme_font_size_override("font_size", 13)
		btn.add_theme_color_override("font_color", Color(0.92, 0.96, 1.0))

		var normal := StyleBoxFlat.new()
		normal.bg_color = Color(0.11, 0.16, 0.27, 0.95)
		normal.border_color = Color(0.32, 0.48, 0.8, 0.85)
		normal.set_border_width_all(1)
		normal.set_corner_radius_all(6)
		normal.set_content_margin_all(8)
		var hover := normal.duplicate()
		hover.bg_color = Color(0.17, 0.25, 0.42, 0.98)
		hover.border_color = Color(0.55, 0.74, 1.0, 1.0)
		btn.add_theme_stylebox_override("normal", normal)
		btn.add_theme_stylebox_override("hover", hover)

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
				if not source.strip_edges().is_empty():
					src_lbl.text = "📖 Source: " + source.strip_edges()
					src_panel.visible = true
					src_btn.visible = not src_url.is_empty()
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


func _show_dialogue_with_log(dbox, lines: Array) -> void:
	for entry in lines:
		if entry is Dictionary:
			_dialogue_log.append({
				"name": entry.get("name", ""),
				"text": entry.get("text", "")
			})
	if dbox:
		dbox.start(lines)


func _toggle_log_overlay() -> void:
	if _log_overlay and is_instance_valid(_log_overlay):
		_log_overlay.visible = not _log_overlay.visible
		if _log_overlay.visible:
			_refresh_log_content()
		return

	_log_overlay = CanvasLayer.new()
	_log_overlay.layer = 70
	_log_overlay.name = "DialogueLogOverlay"
	get_tree().current_scene.add_child(_log_overlay)

	var backdrop := ColorRect.new()
	backdrop.color = Color(0, 0, 0, 0.6)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_log_overlay.add_child(backdrop)

	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.offset_left = -320
	panel.offset_right = 320
	panel.offset_top = -245
	panel.offset_bottom = 245

	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.055, 0.08, 0.145, 0.97)
	panel_style.border_color = Color(0.34, 0.52, 0.88, 0.92)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(12)
	panel_style.set_content_margin_all(18)
	panel.add_theme_stylebox_override("panel", panel_style)
	_log_overlay.add_child(panel)

	var pixel_font = preload("res://Textures/Fonts/Pixelify_Sans/PixelifySans-VariableFont_wght.ttf")

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)

	var title_bar := HBoxContainer.new()
	title_bar.add_theme_constant_override("separation", 10)
	vbox.add_child(title_bar)

	var title_col := VBoxContainer.new()
	title_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_col.add_theme_constant_override("separation", 2)
	title_bar.add_child(title_col)

	var title := Label.new()
	title.text = "📜  Dialogue Log"
	title.add_theme_font_override("font", pixel_font)
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color(0.86, 0.93, 1.0))
	title_col.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "Recent lecture transcript"
	subtitle.add_theme_font_override("font", pixel_font)
	subtitle.add_theme_font_size_override("font_size", 11)
	subtitle.add_theme_color_override("font_color", Color(0.58, 0.68, 0.84))
	title_col.add_child(subtitle)

	var close_btn := Button.new()
	close_btn.text = "✕"
	close_btn.custom_minimum_size = Vector2(34, 32)
	close_btn.add_theme_font_override("font", pixel_font)
	close_btn.add_theme_font_size_override("font_size", 14)
	close_btn.pressed.connect(func(): _log_overlay.visible = false)
	title_bar.add_child(close_btn)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(scroll)

	_log_rtl = RichTextLabel.new()
	_log_rtl.bbcode_enabled = true
	_log_rtl.fit_content = true
	_log_rtl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_log_rtl.add_theme_font_override("normal_font", pixel_font)
	_log_rtl.add_theme_font_size_override("normal_font_size", 14)
	scroll.add_child(_log_rtl)

	_refresh_log_content()


func _refresh_log_content() -> void:
	if not _log_rtl:
		return
	var bb := ""
	for entry in _dialogue_log:
		var speaker: String = entry.get("name", "")
		var txt: String = entry.get("text", "")
		if speaker != "":
			bb += "[color=#8cb8ff][b]%s:[/b][/color] %s\n\n" % [speaker, txt]
		else:
			bb += "%s\n\n" % txt
	if bb == "":
		bb = "[color=#7b8ba6]No lecture lines recorded yet.[/color]"
	_log_rtl.text = bb
