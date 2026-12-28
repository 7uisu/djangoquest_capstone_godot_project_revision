# elevator_door.gd — Elevator door interactable with floor selection UI
# Attach to elevator_door_1.tscn root Area2D.
# Works like the school outdoor door: plays open animation, then shows a floor chooser.
extends Area2D

@export var interaction_text: String = "(F) Elevator"
@export_enum("None", "Green OJT Badge", "Blue Developer Badge") var required_badge: String = "None"
@export var lock_message: String = "A Green OJT Badge is required to use the elevator."

## Which floor is THIS elevator on? Must match one of the floor names below.
@export var current_floor: String = "Ground Floor"

## Optional per-floor scene overrides. If non-empty, replace the matching FLOORS entry.
## Useful in template/sandbox scenes to redirect to template maps instead of story maps.
@export_file("*.tscn") var override_ground_floor_scene: String = ""
@export_file("*.tscn") var override_2nd_floor_scene: String = ""
@export_file("*.tscn") var override_3rd_floor_scene: String = ""

@onready var interaction_label: Label = $Label
@onready var anim_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var static_body: StaticBody2D = $StaticBody2D
@onready var door_collision: CollisionShape2D = $StaticBody2D/CollisionShape2D

var player_is_inside: bool = false
var is_animating: bool = false
var is_door_open: bool = false
var _label_tween: Tween = null
var _elevator_ui_instance = null

var _elevator_ui_scene = preload("res://Scenes/UI/elevator_ui.tscn")

# Floor definitions — scene paths and spawn positions
# Spawn position is slightly below the elevator so the player appears in front
const ELEVATOR_SPAWN_OFFSET = Vector2(0, 40)

const FLOORS = [
	{
		"name": "Ground Floor",
		"scene": "res://Scenes/Ch3/main_office_3_floor_map.tscn",
		"spawn": Vector2(608, 8)  # Between the two elevator doors + offset
	},
	{
		"name": "2nd Floor",
		"scene": "res://Scenes/Ch3/Office Floors/main_office_3_floor_map_2nd_floor.tscn",
		"spawn": Vector2(608, 8)
	},
	{
		"name": "3rd Floor",
		"scene": "res://Scenes/Ch3/Office Floors/main_office_3_floor_map_3rd_floor.tscn",
		"spawn": Vector2(608, 8)
	}
]

func _ready():
	if interaction_label:
		interaction_label.text = interaction_text
		interaction_label.visible = false
		interaction_label.modulate.a = 0.0

	if anim_sprite:
		if not anim_sprite.animation_looped.is_connected(_on_animation_looped):
			anim_sprite.animation_looped.connect(_on_animation_looped)
		anim_sprite.play("close_idle")

	is_door_open = false
	if door_collision:
		door_collision.disabled = false

	# Connect area signals
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		player_is_inside = true
		_show_label()

func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		player_is_inside = false
		_hide_label()

## Called by the player's _input() when pressing interact
func interact():
	if is_animating:
		return
	if _elevator_ui_instance != null:
		return  # UI already open
	if not _has_badge_access():
		_show_locked_feedback()
		return

	# Play door open animation
	is_animating = true
	var audio_manager := get_node_or_null("/root/AudioManager")
	if audio_manager and audio_manager.has_method("play_sfx"):
		audio_manager.play_sfx("door_slide_open", -6.0)
	anim_sprite.play("open_animation")

	# Wait for the animation to finish (one loop)
	await anim_sprite.animation_looped
	is_animating = false
	is_door_open = true
	anim_sprite.play("open_idle")
	if door_collision:
		door_collision.disabled = true

	# Now show the floor selection UI
	_open_floor_menu()

func _on_animation_looped():
	pass  # Handled by await in interact()

func _open_floor_menu():
	# Disable player movement while menu is open
	_set_player_movement(false)

	# Build floor list, applying any per-instance overrides
	var floors := []
	for entry in FLOORS:
		var e: Dictionary = entry.duplicate()
		if e["name"] == "Ground Floor" and override_ground_floor_scene != "":
			e["scene"] = override_ground_floor_scene
		elif e["name"] == "2nd Floor" and override_2nd_floor_scene != "":
			e["scene"] = override_2nd_floor_scene
		elif e["name"] == "3rd Floor" and override_3rd_floor_scene != "":
			e["scene"] = override_3rd_floor_scene
		floors.append(e)

	_elevator_ui_instance = _elevator_ui_scene.instantiate()
	get_tree().current_scene.add_child(_elevator_ui_instance)
	_elevator_ui_instance.setup(floors, current_floor)
	_elevator_ui_instance.floor_selected.connect(_on_floor_selected)
	_elevator_ui_instance.cancelled.connect(_on_cancelled)

func _on_floor_selected(scene_path: String, _spawn_pos_ignored: Vector2):
	_cleanup_ui()

	# Face the player toward the elevator before transitioning
	var player = _find_player()
	if player:
		player.current_dir = "up"
		player.play_walk_animation("up")

	# Spawn exactly in front of the specific elevator door that was used
	var dynamic_spawn_pos = global_position + ELEVATOR_SPAWN_OFFSET

	# Use SceneTransition to change scenes
	var scene_transition = get_node("/root/SceneTransition")
	if scene_transition:
		scene_transition.transition_to_scene(scene_path, dynamic_spawn_pos, "up")

func _on_cancelled():
	_cleanup_ui()
	_set_player_movement(true)

	# Close the door back
	if is_door_open:
		is_animating = true
		var audio_manager := get_node_or_null("/root/AudioManager")
		if audio_manager and audio_manager.has_method("play_sfx"):
			audio_manager.play_sfx("door_close", -6.0)
		anim_sprite.play("close_animation")
		await anim_sprite.animation_looped
		is_animating = false
		is_door_open = false
		anim_sprite.play("close_idle")
		if door_collision:
			door_collision.disabled = false

func _cleanup_ui():
	if _elevator_ui_instance:
		_elevator_ui_instance.floor_selected.disconnect(_on_floor_selected)
		_elevator_ui_instance.cancelled.disconnect(_on_cancelled)
		_elevator_ui_instance.queue_free()
		_elevator_ui_instance = null

func _find_player() -> Node2D:
	var players = get_tree().get_nodes_in_group("player")
	if players.size() > 0:
		return players[0]
	return null

func _set_player_movement(enabled: bool) -> void:
	var player = _find_player()
	if player and "can_move" in player:
		player.can_move = enabled

# --- Label fade helpers ---

func _show_label():
	if not interaction_label:
		return
	interaction_label.text = interaction_text if _has_badge_access() else lock_message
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

func _has_badge_access() -> bool:
	if required_badge == "None":
		return true
	var data: Node = get_node_or_null("/root/CharacterData")
	if data == null:
		return false
	if required_badge == "Green OJT Badge":
		return bool(data.get("ch3_has_green_badge")) or bool(data.get("ch3_has_blue_badge"))
	if required_badge == "Blue Developer Badge":
		return bool(data.get("ch3_has_blue_badge"))
	return true

func _show_locked_feedback() -> void:
	if interaction_label == null:
		return
	interaction_label.text = lock_message
	interaction_label.visible = true
	interaction_label.modulate.a = 1.0
