# map_door.gd — Door that transitions to another map scene
extends "res://Scenes/Ch1/Interactive Objects/Door/Scripts/door.gd"

@export var target_scene: String = ""
@export var spawn_position: Vector2 = Vector2.ZERO
## Direction the player should face when entering this door (e.g. "up", "down", "left", "right")
@export var entry_direction: String = "up"

func interact():
	if show_once and has_interacted:
		return
	if is_animating:
		return
	if is_locked:
		_show_locked_feedback()
		return

	# Play door open animation
	is_animating = true
	has_interacted = true
	var audio_manager := get_node_or_null("/root/AudioManager")
	if audio_manager and audio_manager.has_method("play_sfx"):
		audio_manager.play_sfx("classic_door_open", -5.0)
	anim_sprite.play("open_animation")

	# Wait for the animation to finish (one loop)
	await anim_sprite.animation_looped
	is_animating = false
	is_door_open = true
	anim_sprite.play("open_idle")
	if door_collision:
		door_collision.disabled = true

	# Face the player toward the door before transitioning
	var player = get_tree().get_nodes_in_group("player")
	if player.size() > 0:
		var p = player[0]
		p.current_dir = entry_direction
		p.play_walk_animation(entry_direction)
		
		# Restore player movement when entering internet cafe
		if target_scene.contains("internet_cafe_map_cutscene.tscn"):
			p.can_move = true
			p.can_interact = true

	# Trigger the scene transition
	if target_scene != "":
		if audio_manager and target_scene.contains("internet_cafe_map_cutscene.tscn"):
			audio_manager.play_sfx("door_chime", -6.0)
		var scene_transition = get_node("/root/SceneTransition")
		if scene_transition:
			scene_transition.transition_to_scene(target_scene, spawn_position, entry_direction)
