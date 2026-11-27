## comic_strip_cutscene_controller.gd
## Drives the Week 2-7 comic strip as an alternating two-phase cutscene per panel.
##
## Flow per panel (via spacebar / ui_accept / interact):
##   Phase 1 (Step A):
##     - Current panel's dark overlay fades out to reveal artwork.
##     - Simultaneously, its CaptionBox and CloudDialogueBox fade in.
##     - Bottom dialogue box remains hidden / waiting.
##     - Spacebar during animation skips fade directly to 100%.
##   Phase 2 (Step B):
##     - Bottom dialogue box appears and types out the narration for that panel.
##     - Spacebar during typing finishes typewriter text immediately.
##     - Next spacebar proceeds to Phase 1 of next panel.
##   After Panel 6 Phase 2 completes, next spacebar closes dialogue and emits cutscene_finished.

extends Node

signal cutscene_finished

enum StepState {
	SHOW_PANEL_BOXES,  ## Phase 1: reveal panel artwork, CaptionBox, CloudDialogueBox
	SHOW_BOTTOM_DIALOGUE ## Phase 2: show bottom DialogueBox and type text
}

@export_group("Timing")
@export var panel_reveal_duration: float = 0.5
@export var dark_overlay_color: Color = Color(0.03, 0.04, 0.08, 0.78)
@export var chars_per_second: float = 40.0

@export_group("Panel Dialogue")
@export var panel_dialogues: Array[Dictionary] = [
	{ "name": "Narrator", "text": "University projects had clean specs, one contributor, and a deadline two weeks away. This codebase has six years of commits, four developers, and no one who remembers why half these files exist." },
	{ "name": "Narrator", "text": "Fifteen seconds to give your standup in front of eight senior developers. You've never spoken this formally about code before. You practice the words the night before. You say them wrong anyway. Nobody notices." },
	{ "name": "Narrator", "text": "The lesson they don't teach in school: every senior developer gets stuck. The difference is they know who to call. Watching someone debug beside you teaches you more in twenty minutes than three days alone ever could." },
	{ "name": "Narrator", "text": "It's not a practice task anymore. This endpoint goes into the actual system. Real teachers. Real data. Real consequences if you get the serializer fields wrong. Your hands are cold typing the first line." },
	{ "name": "Narrator", "text": "Cups of coffee pile up as the afternoon slips away. Sticky notes, terminal tabs, and schema diagrams. And then, quietly, it clicks — one model leads to another, and the reverse lookup resolves exactly the way you hoped." },
	{ "name": "Narrator", "text": "Past midnight under the hum of the desk lamp. 120 hours logged, three merged pull requests, and real code running on production servers. Seven exhausting weeks ago, you doubted every line. Tonight, you know you belong here." },
]

var _current_panel: int = 0
var _current_step: StepState = StepState.SHOW_PANEL_BOXES
var _is_animating: bool = false
var _dialogue_box: Node = null
var _active_tween: Tween = null
var _dark_overlays: Dictionary = {} # pname -> Polygon2D

const PANEL_NAMES := ["Panel1", "Panel2", "Panel3", "Panel4", "Panel5", "Panel6"]
const CAPTION_PATH := "CaptionBox"
const CLOUD_PATH := "CloudDialogueBox"


func _ready() -> void:
	# Gender-aware texture swap for panels (defaults to Female if Male not present)
	var character_data := get_node_or_null("/root/CharacterData")
	if character_data and character_data.get("selected_gender") == "male":
		var panel_img_map: Dictionary = {
			"Panel1": "res://Textures/Week 2 to 7 Comics Strip Scene/Male_1.jpg",
			"Panel2": "res://Textures/Week 2 to 7 Comics Strip Scene/Male_2.jpg",
			"Panel3": "res://Textures/Week 2 to 7 Comics Strip Scene/Male_3.jpg",
			"Panel4": "res://Textures/Week 2 to 7 Comics Strip Scene/Male_4.jpg",
			"Panel5": "res://Textures/Week 2 to 7 Comics Strip Scene/Male_6.jpg",
			"Panel6": "res://Textures/Week 2 to 7 Comics Strip Scene/Male_5.jpg"
		}
		for pname in PANEL_NAMES:
			var male_path: String = panel_img_map.get(pname, "")
			if not male_path.is_empty() and ResourceLoader.exists(male_path):
				var p_node := _get_panel(pname)
				if p_node and "texture" in p_node:
					p_node.texture = load(male_path)

	for pname in PANEL_NAMES:
		var panel := _get_panel(pname)
		if panel:
			panel.modulate.a = 1.0
			if panel is Polygon2D:
				var overlay := Polygon2D.new()
				overlay.name = "DarkOverlay"
				overlay.polygon = panel.polygon
				overlay.color = dark_overlay_color
				panel.add_child(overlay)
				panel.move_child(overlay, 0)
				_dark_overlays[pname] = overlay

		for child_path in [CAPTION_PATH, CLOUD_PATH]:
			var child := _get_panel_child(pname, child_path)
			if child:
				child.modulate.a = 0.0

	_dialogue_box = get_node_or_null("DialogueBox")
	if _dialogue_box == null and get_parent():
		_dialogue_box = get_parent().get_node_or_null("DialogueBox")
	if _dialogue_box == null:
		_dialogue_box = get_tree().root.find_child("DialogueBox", true, false)

	if _dialogue_box:
		_dialogue_box.set_process_input(false)
		_dialogue_box.visible = false

	await get_tree().process_frame
	_set_player_can_move(false)
	_start_panel_boxes_step()


func _input(event: InputEvent) -> void:
	if _current_panel >= PANEL_NAMES.size():
		return
	if not (event.is_action_pressed("interact") or event.is_action_pressed("ui_accept")):
		return
	get_viewport().set_input_as_handled()

	var typing: bool = _dialogue_box != null and "is_typing" in _dialogue_box and bool(_dialogue_box.is_typing)

	if _current_step == StepState.SHOW_PANEL_BOXES:
		if _is_animating:
			_skip_panel_boxes_animation()
		else:
			# Panel boxes already fully shown -> proceed to bottom dialogue
			_start_bottom_dialogue_step()
	elif _current_step == StepState.SHOW_BOTTOM_DIALOGUE:
		if typing:
			_skip_dialogue_typing()
		else:
			# Bottom dialogue finished -> advance to next panel
			_current_panel += 1
			if _current_panel >= PANEL_NAMES.size():
				_finish_cutscene()
			else:
				_start_panel_boxes_step()


# ── Step 1: Reveal Panel Art + Caption + Cloud ─────────────────────────────────

func _start_panel_boxes_step() -> void:
	_current_step = StepState.SHOW_PANEL_BOXES
	_is_animating = true

	# Hide bottom dialogue box while panel boxes appear
	_hide_dialogue_box()

	var pname: String = PANEL_NAMES[_current_panel]

	if _active_tween and _active_tween.is_valid():
		_active_tween.kill()

	_active_tween = create_tween().set_parallel(true)

	var overlay: Polygon2D = _dark_overlays.get(pname)
	if overlay:
		_active_tween.tween_property(overlay, "modulate:a", 0.0, panel_reveal_duration)

	for child_path in [CAPTION_PATH, CLOUD_PATH]:
		var child := _get_panel_child(pname, child_path)
		if child:
			_active_tween.tween_property(child, "modulate:a", 1.0, panel_reveal_duration)

	_active_tween.finished.connect(func(): _is_animating = false, CONNECT_ONE_SHOT)


func _skip_panel_boxes_animation() -> void:
	var pname: String = PANEL_NAMES[_current_panel]

	if _active_tween and _active_tween.is_valid():
		_active_tween.kill()

	var overlay: Polygon2D = _dark_overlays.get(pname)
	if overlay:
		overlay.modulate.a = 0.0

	for child_path in [CAPTION_PATH, CLOUD_PATH]:
		var child := _get_panel_child(pname, child_path)
		if child:
			child.modulate.a = 1.0

	_is_animating = false


# ── Step 2: Show Bottom Dialogue ──────────────────────────────────────────────

func _start_bottom_dialogue_step() -> void:
	_current_step = StepState.SHOW_BOTTOM_DIALOGUE
	var entry: Dictionary = panel_dialogues[_current_panel] if _current_panel < panel_dialogues.size() else {}
	_show_dialogue(entry)


func _skip_dialogue_typing() -> void:
	if _dialogue_box and _dialogue_box.has_method("_skip_typing"):
		_dialogue_box.call("_skip_typing")
	elif _dialogue_box and "is_typing" in _dialogue_box and _dialogue_box.is_typing:
		if "text_label" in _dialogue_box:
			_dialogue_box.text_label.visible_ratio = 1.0
			if _dialogue_box.has_method("_on_typing_finished"):
				_dialogue_box.call("_on_typing_finished")


# ── Cutscene Completion ───────────────────────────────────────────────────────

func _finish_cutscene() -> void:
	_is_animating = false
	set_process_input(false)
	_hide_dialogue_box()
	if _dialogue_box:
		_dialogue_box.set_process_input(true)
	_set_player_can_move(true)
	emit_signal("cutscene_finished")


func _hide_dialogue_box() -> void:
	if _dialogue_box == null:
		return
	if _dialogue_box.has_method("_close"):
		_dialogue_box.call("_close")
	else:
		_dialogue_box.visible = false
	var p := _dialogue_box.get_node_or_null("Panel")
	if p:
		p.visible = false


func _show_dialogue(entry: Dictionary) -> void:
	if _dialogue_box == null:
		return

	if _dialogue_box.has_method("start"):
		_dialogue_box.suppress_player_unlock = true
		_dialogue_box.call("start", [entry])
		return

	if "is_active" in _dialogue_box:
		_dialogue_box.is_active = true
	if "visible" in _dialogue_box:
		_dialogue_box.visible = true
	var panel_node := _dialogue_box.get_node_or_null("Panel")
	if panel_node:
		panel_node.visible = true
	var name_label := _dialogue_box.get_node_or_null("Panel/MarginContainer/VBoxContainer/NameLabel") as Label
	if name_label:
		name_label.text = entry.get("name", "")
		name_label.visible = name_label.text != ""
	var text_label := _dialogue_box.get_node_or_null("Panel/MarginContainer/VBoxContainer/TextLabel")
	if text_label:
		var txt: String = entry.get("text", "")
		text_label.text = txt
		text_label.visible_ratio = 0.0
		var dur := txt.length() / chars_per_second
		var tw := create_tween()
		tw.tween_property(text_label, "visible_ratio", 1.0, dur)


func _get_panel(pname: String) -> Node:
	return get_node_or_null("ComicGrid/" + pname)


func _get_panel_child(pname: String, child_path: String) -> Node:
	return get_node_or_null("ComicGrid/%s/%s" % [pname, child_path])


func _set_player_can_move(value: bool) -> void:
	for p in get_tree().get_nodes_in_group("player"):
		if "can_move" in p:
			p.can_move = value
