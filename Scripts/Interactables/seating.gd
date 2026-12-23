# park_bench.gd — Interactable bench that lets the player sit down
# Attach to the root Area2D of a park bench scene.
extends Area2D

@export var interaction_text: String = "(F) to Sit"
@export var sit_direction: String = "down"  ## "up", "down", "left", "right"
@export var seat_offset: Vector2 = Vector2(0, 0)  ## Fine-tune seated position
@export var stand_offset: Vector2 = Vector2(0, 0)  ## Position to move the player when standing
@export var reserved_by_npc: bool = false

@onready var interaction_label: Label = $Label

var player_is_inside: bool = false
var is_occupied: bool = false
var _label_tween: Tween = null

func _ready():
	if interaction_label:
		interaction_label.text = interaction_text
		interaction_label.visible = false
		interaction_label.modulate.a = 0.0

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		player_is_inside = true
		_show_label()

func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		# Don't hide the label if the player is sitting on this bench
		if is_occupied:
			return
		player_is_inside = false
		_hide_label()

## Called by the player's _input() when pressing interact
func interact():
	var current_scene := get_tree().current_scene
	if current_scene and bool(current_scene.get_meta("ch3_interactions_locked", false)):
		return
	if reserved_by_npc:
		return
	var players = get_tree().get_nodes_in_group("player")
	if players.is_empty():
		return
	var player = players[0]

	if is_occupied:
		# Stand up
		_stand_up(player)
	else:
		# Sit down
		_sit_down(player)

func _sit_down(player):
	is_occupied = true
	# --- Direction nudge (adjust pixel values here!) ---
	var direction_nudge := Vector2.ZERO
	match sit_direction:
		"up":    direction_nudge = Vector2(0, 0)   # nudge 2px up
		"down":  direction_nudge = Vector2(0, 0)    # no nudge
		"left":  direction_nudge = Vector2(-2, 0)   # nudge 2px left
		"right": direction_nudge = Vector2(2, 0)    # nudge 2px right
	player.global_position = global_position + seat_offset + direction_nudge
	player.can_move = false
	player.is_sitting = true
	player.play_sitting_animation(sit_direction)

	# Hide player shadow while sitting
	var shadow = player.get_node_or_null("Shadow")
	if shadow:
		shadow.visible = false

	# Hide the label while seated — it will reappear on stand-up
	_hide_label()

func _stand_up(player):
	is_occupied = false
	player.global_position = global_position + stand_offset
	player.can_move = true
	player.is_sitting = false
	player.play_idle_animation(sit_direction)
	player.current_dir = sit_direction

	# Show player shadow again
	var shadow = player.get_node_or_null("Shadow")
	if shadow:
		shadow.visible = true

	# Re-show label now that the player is standing (or hide if they walked away)
	if interaction_label:
		interaction_label.text = interaction_text
	if player_is_inside:
		_show_label()
	else:
		_hide_label()

# --- Label fade helpers (same pattern as door.gd) ---

func _show_label():
	if not interaction_label:
		return
	if is_occupied or reserved_by_npc:
		_hide_label()
		return
	interaction_label.text = interaction_text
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


func set_reserved_by_npc(value: bool) -> void:
	reserved_by_npc = value
	if reserved_by_npc:
		_hide_label()
	elif player_is_inside and not is_occupied:
		_show_label()
