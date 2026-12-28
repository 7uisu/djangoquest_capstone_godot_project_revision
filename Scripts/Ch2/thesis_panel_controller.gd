# thesis_panel_controller.gd — Orchestrates the 3-panelist Thesis Defense
# Placed as a child of college_map_manager or the 2nd floor scene.
# Handles: sequential panelist gating, per-panelist challenge loops, heart system,
#           items disabled, overflow stack hidden, dramatic P3 failure, auto-save.
extends Node

signal panelist_defeated(panelist_index: int)
signal thesis_completed

const IDE_SCENE := preload("res://Scenes/Games/coding_challenge_ui.tscn")
const DIALOGUE_BOX_SCENE = preload("res://Scenes/UI/dialogue_box.tscn")
const ThesisChallenges = preload("res://Scripts/Ch2/thesis_challenge_data.gd")

# ─── Panelist Configuration ──────────────────────────────────────────────────

const PANELIST_CONFIG = {
	1: { "name": "Panelist Cruz", "title": "The Setup Specialist", "hearts": 5 },
	2: { "name": "Panelist Santos", "title": "The Data Tester", "hearts": 5 },
	3: { "name": "Panelist Reyes", "title": "The System Debugger", "hearts": 3 },
}

# ─── State ───────────────────────────────────────────────────────────────────
var _character_data: Node = null
var _quest_manager: Node = null

var _active: bool = false
var _current_panelist: int = 0         # 1, 2, or 3
var _current_challenge_idx: int = 0
var _challenges: Array = []
var _hearts: int = 5
var _max_hearts: int = 5

var _ide_canvas: CanvasLayer = null
var _ide_instance: Control = null
var _health_ui: Control = null
var _reaction_toast: PanelContainer = null

var _panelist_npcs: Dictionary = {}    # { 1: Node, 2: Node, 3: Node }

# ─── Lifecycle ───────────────────────────────────────────────────────────────

func _ready() -> void:
	_character_data = get_node_or_null("/root/CharacterData")
	_quest_manager = get_node_or_null("/root/QuestManager")

# ─── Public API ──────────────────────────────────────────────────────────────

func register_panelist_npc(panelist_index: int, npc_node: Node) -> void:
	_panelist_npcs[panelist_index] = npc_node

## Called by dialogue_interactable via lesson_controller meta pattern
func _on_professor_interacted() -> void:
	# Find which panelist NPC was interacted with (closest to player)
	var players = get_tree().get_nodes_in_group("player")
	if players.is_empty():
		return
	var player = players[0] as Node2D

	var closest_idx := -1
	var closest_dist := INF

	for idx in _panelist_npcs.keys():
		var npc = _panelist_npcs[idx]
		if npc == null or not is_instance_valid(npc):
			continue
		var dist = player.global_position.distance_squared_to(npc.global_position)
		if dist < closest_dist:
			closest_dist = dist
			closest_idx = idx

	if closest_idx > 0:
		on_panelist_interacted(closest_idx)

func get_panelist_progress() -> int:
	if _character_data:
		return _character_data.thesis_panelist_progress
	return 0

func is_panelist_available(panelist_index: int) -> bool:
	var progress = get_panelist_progress()
	# Panelist N is available when progress == N-1 (previous panelists defeated)
	return panelist_index == progress + 1

func is_panelist_defeated(panelist_index: int) -> bool:
	return get_panelist_progress() >= panelist_index

## Called when a panelist NPC is interacted with
func on_panelist_interacted(panelist_index: int) -> void:
	if _active:
		return
	if is_panelist_defeated(panelist_index):
		_show_already_defeated_dialogue(panelist_index)
		return
	if not is_panelist_available(panelist_index):
		_show_locked_dialogue(panelist_index)
		return

	_current_panelist = panelist_index
	_show_intro_dialogue(panelist_index)

# ─── Dialogue ────────────────────────────────────────────────────────────────

func _show_intro_dialogue(panelist_index: int) -> void:
	var config = PANELIST_CONFIG[panelist_index]
	var pname = config["name"]
	var ptitle = config["title"]
	var hearts = config["hearts"]

	var lines = []
	match panelist_index:
		1:
			lines.append({ "name": pname, "text": "I'm [color=#f0c674]%s[/color], %s." % [pname, ptitle] })
			lines.append({ "name": pname, "text": "I'll test your grasp of [color=#61afef]Django fundamentals[/color] — URLs, views, models, templates, and settings. 5 challenges. You have [color=#e06c75]%d hearts[/color]." % hearts })
		2:
			lines.append({ "name": pname, "text": "I'm [color=#f0c674]%s[/color], %s." % [pname, ptitle] })
			lines.append({ "name": pname, "text": "10 rapid-fire questions on [color=#61afef]Models, ORM, and Forms[/color]. [color=#e5c07b]20 seconds each[/color]. You have [color=#e06c75]%d hearts[/color]." % hearts })
		3:
			lines.append({ "name": pname, "text": "I'm [color=#f0c674]%s[/color], %s. The final challenge." % [pname, ptitle] })
			lines.append({ "name": pname, "text": "10 debugging challenges across [color=#61afef]the entire curriculum[/color]. Only [color=#e06c75]%d hearts[/color]. Ask for step-by-step hints when you need guidance. No items." % hearts })
			lines.append({ "name": pname, "text": "[color=#e06c75]Are you ready to defend your thesis?[/color]" })

	lines.append({
		"name": "You",
		"text": "Begin the defense?",
		"choices": ["Yes, I'm ready.", "Not yet."]
	})

	var players = get_tree().get_nodes_in_group("player")
	var player = players[0] if players.size() > 0 else null
	if player:
		player.can_move = false
		player.can_interact = false

	var dialogue_box = _get_dialogue_box()
	var choice_state = {"selected": -1}

	if dialogue_box:
		var cb = func(idx): choice_state["selected"] = idx
		dialogue_box.choice_selected.connect(cb)
		dialogue_box.start(lines)
		await dialogue_box.dialogue_finished
		if dialogue_box.choice_selected.is_connected(cb):
			dialogue_box.choice_selected.disconnect(cb)

	if player:
		player.can_move = true
		player.can_interact = true

	await get_tree().create_timer(0.1).timeout

	if choice_state["selected"] == 1 or choice_state["selected"] == -1:
		return

	await _run_oral_defense_question(panelist_index)
	_start_panelist(panelist_index)

func _show_already_defeated_dialogue(panelist_index: int) -> void:
	var config = PANELIST_CONFIG[panelist_index]
	var pname = config["name"]

	var players = get_tree().get_nodes_in_group("player")
	var player = players[0] if players.size() > 0 else null
	if player:
		player.can_move = false
		player.can_interact = false

	var dialogue_box = _get_dialogue_box()
	if dialogue_box:
		dialogue_box.start([
			{ "name": pname, "text": "You've already passed my part of the defense. [color=#98c379]Good work![/color]" }
		])
		await dialogue_box.dialogue_finished

	if player:
		player.can_move = true
		player.can_interact = true

func _show_locked_dialogue(panelist_index: int) -> void:
	var config = PANELIST_CONFIG[panelist_index]
	var pname = config["name"]
	var prev_name = PANELIST_CONFIG.get(panelist_index - 1, {}).get("name", "previous panelist")

	var players = get_tree().get_nodes_in_group("player")
	var player = players[0] if players.size() > 0 else null
	if player:
		player.can_move = false
		player.can_interact = false

	var dialogue_box = _get_dialogue_box()
	if dialogue_box:
		dialogue_box.start([
			{ "name": pname, "text": "You need to pass [color=#e5c07b]%s[/color] first before I can evaluate you." % prev_name }
		])
		await dialogue_box.dialogue_finished

	if player:
		player.can_move = true
		player.can_interact = true

# ─── Challenge Orchestration ─────────────────────────────────────────────────

func _start_panelist(panelist_index: int) -> void:
	# ─── DEBUG SKIP THESIS ───────────────────────────────────────────────
	# @TODO: CHANGE THIS TO false WHEN DONE TESTING
	var DEBUG_SKIP_THESIS: bool = _character_data.is_dev_skip("thesis_panel", false) if _character_data else false
	# ─── END OF DEBUG SKIP THESIS ────────────────────────────────────────
	if DEBUG_SKIP_THESIS:
		_active = true
		_current_panelist = panelist_index
		var config = PANELIST_CONFIG[panelist_index]
		_max_hearts = config["hearts"]
		_hearts = _max_hearts
		_current_challenge_idx = 0
		_challenges = []
		if _character_data:
			_character_data.set("thesis_panelist_%d_grade" % panelist_index, 1.0)
			_character_data.thesis_panelist_progress = panelist_index
			if panelist_index >= 3:
				_character_data.thesis_completed = true
				_character_data.thesis_completed_at = Time.get_datetime_string_from_system()
		_active = false
		panelist_defeated.emit(panelist_index)
		if panelist_index >= 3:
			thesis_completed.emit()
		await _autosave_progress()
		_update_npc_visuals()
		_update_quest_hud()
		return

	_active = true
	_current_panelist = panelist_index
	_current_challenge_idx = 0

	var audio_manager = get_node_or_null("/root/AudioManager")
	if audio_manager and audio_manager.has_method("play_track"):
		audio_manager.play_track("PPT")

	var config = PANELIST_CONFIG[panelist_index]
	_max_hearts = config["hearts"]
	_hearts = _max_hearts

	# Load challenges for this panelist
	_challenges = ThesisChallenges.get_challenges(panelist_index)
	if _challenges.is_empty():
		push_error("ThesisPanelController: No challenges for panelist %d" % panelist_index)
		_active = false
		return
	_randomize_panelist_challenges()

	_open_ide()

func _open_ide() -> void:
	if _ide_instance == null or not is_instance_valid(_ide_instance) or _ide_canvas == null or not is_instance_valid(_ide_canvas):
		if _ide_canvas and is_instance_valid(_ide_canvas):
			_ide_canvas.queue_free()

		_ide_canvas = CanvasLayer.new()
		_ide_canvas.layer = 100
		_ide_canvas.process_mode = Node.PROCESS_MODE_ALWAYS
		get_tree().current_scene.add_child(_ide_canvas)

		_ide_instance = IDE_SCENE.instantiate()
		_ide_canvas.add_child(_ide_instance)

	# Connect signals
	if not _ide_instance.challenge_completed.is_connected(_on_challenge_completed):
		_ide_instance.challenge_completed.connect(_on_challenge_completed)
	if not _ide_instance.challenge_failed.is_connected(_on_challenge_failed):
		_ide_instance.challenge_failed.connect(_on_challenge_failed)

	_configure_ide()
	_load_current_challenge()

	get_tree().paused = true
	_ide_canvas.visible = true
	_ide_instance.visible = true

func _configure_ide() -> void:
	if _ide_instance == null:
		return

	# Panelist 1 uses OverflowStack; Panelists 2 and 3 have per-step hints.
	var overflow_btn = _ide_instance.get_node_or_null("IDEScreen/MainContent/MissionPanel/MissionScroll/MissionVBox/OverflowStackButton")
	if overflow_btn:
		overflow_btn.visible = _current_panelist == 1

	# Hide close button
	_ide_instance.hide_close_button = true
	_ide_instance.is_student_sequence = true
	var close_btn = _ide_instance.get_node_or_null("IDEScreen/TitleBar/CloseButton")
	if close_btn:
		close_btn.visible = false

	# Hide items button unless Developer Mode "Allow Items Everywhere" is ON
	var cd := get_node_or_null("/root/CharacterData")
	var allow_items := bool(cd and cd.has_method("is_dev_skip") and (cd.is_dev_skip("dev_allow_items_panelist", false) or cd.is_dev_skip("dev_allow_items", false)))
	var items_btn = _ide_instance.get_node_or_null("IDEScreen/MainContent/MissionPanel/MissionScroll/MissionVBox/ItemsButton")
	if items_btn:
		items_btn.visible = allow_items
	if "item_button" in _ide_instance and _ide_instance.item_button:
		_ide_instance.item_button.disabled = not allow_items

	# Create health UI
	_create_health_ui()

func _create_health_ui() -> void:
	var mission_vbox = _ide_instance.get_node_or_null("IDEScreen/MainContent/MissionPanel/MissionScroll/MissionVBox")
	if mission_vbox == null:
		return

	if _health_ui and is_instance_valid(_health_ui):
		_health_ui.queue_free()

	_health_ui = VBoxContainer.new()
	_health_ui.name = "PanelistHealthUI"
	_health_ui.custom_minimum_size = Vector2(0, 40)

	_update_heart_display()

	var overflow_btn = mission_vbox.get_node_or_null("OverflowStackButton")
	if overflow_btn:
		var idx = overflow_btn.get_index()
		mission_vbox.add_child(_health_ui)
		mission_vbox.move_child(_health_ui, idx)
	else:
		mission_vbox.add_child(_health_ui)

func _update_heart_display() -> void:
	if _health_ui == null or not is_instance_valid(_health_ui):
		return

	for child in _health_ui.get_children():
		child.queue_free()

	var config = PANELIST_CONFIG[_current_panelist]

	# Panelist name label
	var title = Label.new()
	title.text = "❤️ %s:" % config["name"]
	title.add_theme_font_size_override("font_size", 13)
	title.add_theme_color_override("font_color", Color("e06c75"))
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_health_ui.add_child(title)

	# Hearts row
	var hearts_row = HBoxContainer.new()
	hearts_row.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in range(_max_hearts):
		var heart = Label.new()
		if i < _hearts:
			heart.text = "♥ "
			heart.add_theme_color_override("font_color", Color("e06c75"))
		else:
			heart.text = "♡ "
			heart.add_theme_color_override("font_color", Color("5c6370"))
		heart.add_theme_font_size_override("font_size", 18)
		hearts_row.add_child(heart)
	_health_ui.add_child(hearts_row)

	# Progress label
	var prog = Label.new()
	prog.text = "Challenge %d/%d" % [_current_challenge_idx + 1, _challenges.size()]
	prog.add_theme_font_size_override("font_size", 11)
	prog.add_theme_color_override("font_color", Color("abb2bf"))
	prog.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_health_ui.add_child(prog)

func _load_current_challenge() -> void:
	if _current_challenge_idx >= _challenges.size():
		_on_panelist_completed()
		return

	var challenge = _challenges[_current_challenge_idx].duplicate(true)
	var config = PANELIST_CONFIG[_current_panelist]

	# Prefix title with panelist info
	var prefix = "🎓 %s — " % config["name"]
	if _current_panelist == 3:
		prefix = "⚔️ FINAL BOSS: %s — " % config["name"]
	challenge["title"] = prefix + challenge.get("title", "Challenge")

	_ide_instance.activity_mode = "learning"
	_ide_instance.load_challenge(challenge)
	_ide_instance.progress_label.text = "Challenge %d/%d — %s" % [
		_current_challenge_idx + 1, _challenges.size(), config["title"]
	]

	_configure_ide()

# ─── Signal Handlers ─────────────────────────────────────────────────────────

func _on_challenge_completed(success: bool, _challenge_id: String) -> void:
	if not _active:
		return

	if success:
		_current_challenge_idx += 1
		if _current_challenge_idx >= _challenges.size():
			_show_panelist_reaction(true)
			_on_panelist_completed()
		else:
			_show_panelist_reaction(true)
			await get_tree().create_timer(1.0).timeout
			_load_current_challenge()

func _on_challenge_failed() -> void:
	if not _active:
		return

	_hearts -= 1
	_update_heart_display()
	_show_panelist_reaction(false)

	if _hearts <= 0:
		# Failed this panelist
		_increment_retakes()

		if _current_panelist == 3:
			_show_dramatic_failure()
		else:
			_show_normal_failure()
	else:
		# Retry same question
		await get_tree().create_timer(1.5).timeout
		_load_current_challenge()

func _show_normal_failure() -> void:
	if _ide_instance and _ide_instance.has_method("show_custom_result"):
		await get_tree().create_timer(1.0).timeout
		if is_instance_valid(_ide_instance):
			_ide_instance.show_custom_result(
				"💥 Defense Failed",
				"You ran out of hearts. Regroup and try again.",
				"OK"
			)
			await _ide_instance.challenge_completed
	_close_ide()
	_active = false

func _show_dramatic_failure() -> void:
	if _ide_instance and _ide_instance.has_method("show_custom_result"):
		await get_tree().create_timer(1.0).timeout
		if is_instance_valid(_ide_instance):
			_ide_instance.show_custom_result(
				"⚔️ DEFENSE FAILED!",
				"The panel has found critical gaps in your knowledge.\nYou must start this defense over from the beginning.\n\nStudy harder and come back stronger.",
				"Accept Defeat"
			)
			await _ide_instance.challenge_completed
	_close_ide()
	_active = false

func _on_panelist_completed() -> void:
	_active = false

	# Calculate grade based on hearts remaining
	var config = PANELIST_CONFIG[_current_panelist]
	var max_h = config["hearts"]
	var grade = _calculate_grade(_hearts, max_h)

	# Store grade in character data
	if _character_data:
		_character_data.set("thesis_panelist_%d_grade" % _current_panelist, grade)
		_character_data.thesis_panelist_progress = _current_panelist

		if _current_panelist >= 3:
			_character_data.thesis_completed = true
			_character_data.thesis_completed_at = Time.get_datetime_string_from_system()

	# Show Dark-Glass Defense Verdict Card
	await get_tree().create_timer(0.8).timeout
	if is_instance_valid(_ide_canvas):
		await _show_verdict_card(config, grade)

	_close_ide()

	panelist_defeated.emit(_current_panelist)

	if _current_panelist >= 3:
		thesis_completed.emit()

	# Auto-save with loading overlay
	await _autosave_progress()

	# Update panelist NPC visuals
	_update_npc_visuals()

	# Update quest HUD
	_update_quest_hud()



func _close_ide() -> void:
	get_tree().paused = false
	if _ide_canvas and is_instance_valid(_ide_canvas):
		_ide_canvas.queue_free()
		_ide_canvas = null
		_ide_instance = null
		_health_ui = null
		_reaction_toast = null

	var audio_manager = get_node_or_null("/root/AudioManager")
	if audio_manager and audio_manager.has_method("play_scene_music"):
		audio_manager.play_scene_music()

func _increment_retakes() -> void:
	if _character_data:
		var key = "thesis_panelist_%d_retakes" % _current_panelist
		var current = _character_data.get(key)
		if current != null:
			_character_data.set(key, current + 1)

func _randomize_panelist_challenges() -> void:
	# Cruz is a setup workflow, so keep that sequence stable. Santos and Reyes
	# are evaluation banks and can vary per defense attempt.
	if _current_panelist in [2, 3] and _challenges.size() > 1:
		_challenges.shuffle()

func _calculate_grade(hearts_remaining: int, max_hearts: int) -> float:
	# Grade scale: all hearts = 1.0, 0 hearts = 5.0
	if max_hearts <= 0:
		return 3.0
	var ratio = float(hearts_remaining) / float(max_hearts)
	if ratio >= 1.0:
		return 1.0
	elif ratio >= 0.8:
		return 1.25
	elif ratio >= 0.6:
		return 1.5
	elif ratio >= 0.4:
		return 2.0
	elif ratio >= 0.2:
		return 2.5
	else:
		return 3.0

func _grade_to_string(grade: float) -> String:
	if grade <= 1.0: return "1.0 — Excellent!"
	elif grade <= 1.25: return "1.25 — Great!"
	elif grade <= 1.5: return "1.5 — Very Good"
	elif grade <= 2.0: return "2.0 — Good"
	elif grade <= 2.5: return "2.5 — Satisfactory"
	else: return "3.0 — Passing"

func _get_combined_thesis_grade() -> float:
	# Average of all 3 panelist grades = one "Thesis Defense" subject grade
	if not _character_data:
		return 3.0
	var g1 = _character_data.thesis_panelist_1_grade
	var g2 = _character_data.thesis_panelist_2_grade
	var g3 = _character_data.thesis_panelist_3_grade
	var avg = (g1 + g2 + g3) / 3.0
	# Snap to nearest standard grade
	if avg <= 1.125: return 1.0
	elif avg <= 1.375: return 1.25
	elif avg <= 1.75: return 1.5
	elif avg <= 2.25: return 2.0
	elif avg <= 2.75: return 2.5
	else: return 3.0

# ─── Auto-save ───────────────────────────────────────────────────────────────

func _autosave_progress() -> void:
	var sm = get_node_or_null("/root/SaveManager")
	if sm:
		sm.save_game(true, "Saving progress...")

	var players = get_tree().get_nodes_in_group("player")
	var player = players[0] if players.size() > 0 else null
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

# ─── NPC Visuals ─────────────────────────────────────────────────────────────

func _update_npc_visuals() -> void:
	for idx in _panelist_npcs.keys():
		var npc = _panelist_npcs[idx]
		if npc == null or not is_instance_valid(npc):
			continue

		var label_text := ""
		if is_panelist_defeated(idx):
			label_text = "✓ Done"
		elif is_panelist_available(idx):
			label_text = "❗"
		else:
			label_text = "🔒"

		if npc.has_method("set_passive_label"):
			npc.set_passive_label(label_text)
		elif npc.get_node_or_null("Label"):
			npc.get_node("Label").text = label_text

# ─── Quest Tracking ─────────────────────────────────────────────────────────

func _update_quest_hud() -> void:
	if not _quest_manager:
		return
	var progress = get_panelist_progress()
	if progress >= 3:
		_quest_manager.set_quest("ch2:_go_to_markup", "🎓 Thesis defended! Go to the 1st Floor and talk to Professor Markup.", ["CollegeStairsLeft", "CollegeStairsRight"])
	elif progress == 2:
		_quest_manager.set_quest("ch2:_final_panelist", "⚔️ Face the final panelist, Reyes!", "NPCPanelist03")
	elif progress == 1:
		_quest_manager.set_quest("ch2:_panelist_santos", "📋 Panelist Santos is waiting to evaluate you.", "NPCPanelist02")
	else:
		_quest_manager.set_quest("ch2:_panelist_cruz", "📋 Defend your thesis! Talk to Panelist Cruz.", "NPCPanelist01")

# ─── Helpers ─────────────────────────────────────────────────────────────────

func _get_dialogue_box() -> Node:
	var boxes = get_tree().get_nodes_in_group("dialogue_box")
	if boxes.size() > 0:
		return boxes[0]
	var scene_root = get_tree().current_scene
	for child in scene_root.get_children():
		if child.has_method("start") and child is CanvasLayer:
			return child
	var instance = DIALOGUE_BOX_SCENE.instantiate()
	scene_root.add_child(instance)
	return instance


# ─── Oral Defense, Live Reaction & Verdict Card ──────────────────────────────

func _run_oral_defense_question(panelist_index: int) -> void:
	var dialogue_box = _get_dialogue_box()
	if not dialogue_box:
		return

	var config = PANELIST_CONFIG[panelist_index]
	var pname: String = config["name"]
	var question_text := ""
	var choices := []
	var good_reply := ""
	var bad_reply := ""

	match panelist_index:
		1:
			question_text = "Before we touch code: why separate views.py and templates instead of mixing Python inside HTML?"
			choices = [
				"Separation of concerns — cleaner & safer",
				"HTML runs faster without Python",
				"Django forbids HTML files"
			]
			good_reply = "Exactly right. Keep presentation and logic separate. (+10 Credits)"
			bad_reply = "Not quite — it's about separation of concerns. Let's see how your code holds up."
		2:
			question_text = "Quick database check: why use a ForeignKey instead of copying an author's name into every Post?"
			choices = [
				"Avoids duplicate data & keeps updates synced",
				"ForeignKey encrypts the database",
				"Django models only allow one CharField"
			]
			good_reply = "Good. Normalization prevents stale duplicates. (+10 Credits)"
			bad_reply = "No — ForeignKeys avoid duplicate data and keep relations consistent. On to the test."
		_:
			question_text = "Production throws a 500 right after deploy — what is your first check?"
			choices = [
				"Server logs & pending migrations",
				"Delete the database and restart",
				"Disable all URL routes"
			]
			good_reply = "Sharp instinct. Always check logs and migrations first. (+10 Credits)"
			bad_reply = "Dangerous guess! Always check server logs and pending migrations first. Begin."

	var players = get_tree().get_nodes_in_group("player")
	var player = players[0] if players.size() > 0 else null
	if player:
		player.can_move = false
		player.can_interact = false

	var selected := {"idx": -1}
	var cb := func(idx: int): selected["idx"] = idx
	dialogue_box.choice_selected.connect(cb, CONNECT_ONE_SHOT)
	dialogue_box.start([{
		"name": pname,
		"text": question_text,
		"choices": choices
	}])
	await dialogue_box.dialogue_finished
	if dialogue_box.choice_selected.is_connected(cb):
		dialogue_box.choice_selected.disconnect(cb)

	if selected["idx"] == 0:
		if _character_data and "credits" in _character_data:
			_character_data.credits += 10
		dialogue_box.start([{ "name": pname, "text": good_reply }])
	else:
		dialogue_box.start([{ "name": pname, "text": bad_reply }])
	await dialogue_box.dialogue_finished

	if player:
		player.can_move = true
		player.can_interact = true


func _show_panelist_reaction(passed: bool) -> void:
	if not _ide_canvas or not is_instance_valid(_ide_canvas):
		return
	if _reaction_toast and is_instance_valid(_reaction_toast):
		_reaction_toast.queue_free()
		_reaction_toast = null

	var config = PANELIST_CONFIG.get(_current_panelist, {})
	var pname: String = config.get("name", "Panelist")

	var pass_lines := [
		"%s: Clean solution. Keep that pace." % pname,
		"%s: Solid. Moving to the next item." % pname,
		"%s: Acceptable. Don't get complacent." % pname
	]
	var fail_lines := [
		"%s: Careful — that cost you a heart." % pname,
		"%s: Check your syntax and logic. -1 Heart." % pname,
		"%s: A costly slip. Stay sharp." % pname
	]
	var msg: String = pass_lines[randi() % pass_lines.size()] if passed else fail_lines[randi() % fail_lines.size()]

	var toast := PanelContainer.new()
	toast.name = "PanelistReactionToast"
	toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast.anchor_left = 0.5
	toast.anchor_right = 0.5
	toast.anchor_top = 0.0
	toast.anchor_bottom = 0.0
	toast.offset_left = -220
	toast.offset_right = 220
	toast.offset_top = 48
	toast.offset_bottom = 84

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.14, 0.1, 0.94) if passed else Color(0.18, 0.07, 0.09, 0.94)
	style.border_color = Color(0.35, 0.85, 0.55, 0.95) if passed else Color(0.92, 0.38, 0.42, 0.95)
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(8)
	toast.add_theme_stylebox_override("panel", style)

	var pixel_font = preload("res://Textures/Fonts/Pixelify_Sans/PixelifySans-VariableFont_wght.ttf")
	var lbl := Label.new()
	lbl.text = ("✓  " if passed else "✕  ") + msg
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_override("font", pixel_font)
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.add_theme_color_override("font_color", Color(0.75, 0.96, 0.82) if passed else Color(0.98, 0.72, 0.74))
	toast.add_child(lbl)

	_ide_canvas.add_child(toast)
	_reaction_toast = toast
	toast.modulate.a = 0.0
	var tw := toast.create_tween()
	tw.tween_property(toast, "modulate:a", 1.0, 0.15)
	tw.tween_interval(1.1)
	tw.tween_property(toast, "modulate:a", 0.0, 0.25)
	tw.tween_callback(func():
		if is_instance_valid(toast):
			toast.queue_free()
		if _reaction_toast == toast:
			_reaction_toast = null
	)


func _show_verdict_card(config: Dictionary, grade: float) -> void:
	if not _ide_canvas or not is_instance_valid(_ide_canvas):
		return

	var backdrop := ColorRect.new()
	backdrop.color = Color(0, 0, 0, 0.65)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_ide_canvas.add_child(backdrop)

	var card := PanelContainer.new()
	card.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	card.offset_left = -280
	card.offset_right = 280
	card.offset_top = -210
	card.offset_bottom = 210

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.055, 0.08, 0.145, 0.98)
	style.border_color = Color(0.94, 0.78, 0.36, 0.95) if _current_panelist == 3 else Color(0.36, 0.78, 0.56, 0.95)
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	style.set_content_margin_all(20)
	card.add_theme_stylebox_override("panel", style)
	_ide_canvas.add_child(card)

	var pixel_font = preload("res://Textures/Fonts/Pixelify_Sans/PixelifySans-VariableFont_wght.ttf")

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	card.add_child(vbox)

	var title := Label.new()
	title.text = "🎓  THESIS DEFENDED!" if _current_panelist == 3 else ("✅  PANEL %d PASSED!" % _current_panelist)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", pixel_font)
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color(0.98, 0.86, 0.45) if _current_panelist == 3 else Color(0.58, 0.95, 0.72))
	vbox.add_child(title)

	var sub := Label.new()
	sub.text = "%s  ·  %s" % [config.get("name", ""), config.get("title", "")]
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_override("font", pixel_font)
	sub.add_theme_font_size_override("font_size", 13)
	sub.add_theme_color_override("font_color", Color(0.68, 0.78, 0.94))
	vbox.add_child(sub)

	var stats_panel := PanelContainer.new()
	var stats_style := StyleBoxFlat.new()
	stats_style.bg_color = Color(0.085, 0.12, 0.21, 0.95)
	stats_style.border_color = Color(0.28, 0.42, 0.7, 0.75)
	stats_style.set_border_width_all(1)
	stats_style.set_corner_radius_all(8)
	stats_style.set_content_margin_all(12)
	stats_panel.add_theme_stylebox_override("panel", stats_style)
	vbox.add_child(stats_panel)

	var retakes := 0
	if _character_data:
		var r = _character_data.get("thesis_panelist_%d_retakes" % _current_panelist)
		if r != null:
			retakes = int(r)

	var body_lines := "❤️ Hearts Remaining:  %d / %d\n🔁 Retakes:  %d\n📊 Panel Grade:  %s" % [_hearts, _max_hearts, retakes, _grade_to_string(grade)]
	if _current_panelist == 3 and _character_data:
		var combined := _get_combined_thesis_grade()
		body_lines += "\n\nPanel Breakdown:\n  • Cruz: %s   • Santos: %s   • Reyes: %s\n★ Combined Thesis GWA: %s ★" % [
			_grade_to_string(_character_data.thesis_panelist_1_grade),
			_grade_to_string(_character_data.thesis_panelist_2_grade),
			_grade_to_string(grade),
			_grade_to_string(combined)
		]

	var body_lbl := Label.new()
	body_lbl.text = body_lines
	body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body_lbl.add_theme_font_override("font", pixel_font)
	body_lbl.add_theme_font_size_override("font_size", 14)
	body_lbl.add_theme_color_override("font_color", Color(0.92, 0.96, 1.0))
	stats_panel.add_child(body_lbl)

	var panel_sources: Array = ThesisChallengeData.PANELIST_SOURCES.get(_current_panelist, [])
	if not panel_sources.is_empty():
		var src_panel := PanelContainer.new()
		var src_st := StyleBoxFlat.new()
		src_st.bg_color = Color(0.08, 0.12, 0.22, 0.92)
		src_st.border_color = Color(0.30, 0.46, 0.74, 0.7)
		src_st.set_border_width_all(1)
		src_st.set_corner_radius_all(6)
		src_st.set_content_margin_all(8)
		src_panel.add_theme_stylebox_override("panel", src_st)
		vbox.add_child(src_panel)
		var sources_scroll := ScrollContainer.new()
		sources_scroll.custom_minimum_size = Vector2(0, 84)
		sources_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		src_panel.add_child(sources_scroll)
		var sources_column := VBoxContainer.new()
		sources_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sources_column.add_theme_constant_override("separation", 3)
		sources_scroll.add_child(sources_column)
		for source_entry in panel_sources:
			if not source_entry is Dictionary:
				continue
			var source_url := str(source_entry.get("url", "")).strip_edges()
			if source_url.is_empty():
				continue
			var source_row := HBoxContainer.new()
			source_row.add_theme_constant_override("separation", 6)
			sources_column.add_child(source_row)
			var source_label := Label.new()
			source_label.text = "📖 " + str(source_entry.get("title", "Reference"))
			source_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			source_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			source_label.add_theme_font_override("font", pixel_font)
			source_label.add_theme_font_size_override("font_size", 11)
			source_label.add_theme_color_override("font_color", Color(0.68, 0.80, 0.98))
			source_row.add_child(source_label)
			var source_button := Button.new()
			source_button.text = "Open"
			source_button.custom_minimum_size = Vector2(58, 22)
			source_button.add_theme_font_override("font", pixel_font)
			source_button.add_theme_font_size_override("font_size", 10)
			source_button.pressed.connect(_open_reference_link.bind(source_url))
			source_row.add_child(source_button)
	var cont_btn := Button.new()
	cont_btn.text = "Continue →"
	cont_btn.custom_minimum_size = Vector2(150, 36)
	cont_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	cont_btn.add_theme_font_override("font", pixel_font)
	cont_btn.add_theme_font_size_override("font_size", 14)
	var btn_style := StyleBoxFlat.new()
	btn_style.bg_color = Color(0.14, 0.24, 0.42, 0.98)
	btn_style.border_color = Color(0.45, 0.72, 1.0, 0.95)
	btn_style.set_border_width_all(1)
	btn_style.set_corner_radius_all(8)
	btn_style.set_content_margin_all(8)
	cont_btn.add_theme_stylebox_override("normal", btn_style)
	vbox.add_child(cont_btn)
	cont_btn.call_deferred("grab_focus")

	await cont_btn.pressed
	backdrop.queue_free()
	card.queue_free()


func _open_reference_link(url: String) -> void:
	if not url.is_empty():
		OS.shell_open(url)
