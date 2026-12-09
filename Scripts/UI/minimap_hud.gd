# minimap_hud.gd — GTA-style top-left live .tscn radar minimap using shared World2D SubViewport
extends CanvasLayer

const PIXEL_FONT := preload("res://Textures/Fonts/Pixelify_Sans/PixelifySans-VariableFont_wght.ttf")
const RADAR_ZOOM := Vector2(0.18, 0.18)

var _panel: PanelContainer = null
var _header_label: Label = null
var _sub_viewport: SubViewport = null
var _cam: Camera2D = null
var _overlay: MinimapMarkerOverlay = null

var _current_floor_data: Dictionary = {}
var _pulse_time: float = 0.0
var _last_scene_path: String = ""


func _ready() -> void:
	layer = 19
	name = "MinimapHud"
	_build_ui()
	visible = false


func _build_ui() -> void:
	_panel = PanelContainer.new()
	_panel.name = "MinimapPanel"
	_panel.position = Vector2(18.0, 56.0)
	_panel.custom_minimum_size = Vector2(182.0, 128.0)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.045, 0.068, 0.125, 0.92)
	style.border_color = Color(0.34, 0.56, 0.92, 0.90)
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.shadow_color = Color(0, 0, 0, 0.45)
	style.shadow_size = 10
	style.shadow_offset = Vector2(0, 4)
	style.set_content_margin_all(7)
	_panel.add_theme_stylebox_override("panel", style)
	add_child(_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(vbox)

	_header_label = Label.new()
	_header_label.text = "🗺️  Map  [M]"
	_header_label.add_theme_font_override("font", PIXEL_FONT)
	_header_label.add_theme_font_size_override("font_size", 11)
	_header_label.add_theme_color_override("font_color", Color(0.76, 0.88, 1.0))
	_header_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(_header_label)

	var map_frame := Control.new()
	map_frame.custom_minimum_size = Vector2(166.0, 96.0)
	map_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_frame.clip_contents = true
	map_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(map_frame)

	var svc := SubViewportContainer.new()
	svc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	svc.stretch = true
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_frame.add_child(svc)

	_sub_viewport = SubViewport.new()
	_sub_viewport.disable_3d = true
	_sub_viewport.handle_input_locally = false
	_sub_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svc.add_child(_sub_viewport)

	_cam = Camera2D.new()
	_cam.enabled = true
	_cam.zoom = RADAR_ZOOM
	_sub_viewport.add_child(_cam)

	_overlay = MinimapMarkerOverlay.new()
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_frame.add_child(_overlay)


func _process(delta: float) -> void:
	_pulse_time += delta
	var scene := get_tree().current_scene
	if scene == null:
		visible = false
		return

	var spath := str(scene.scene_file_path)
	if spath != _last_scene_path:
		_last_scene_path = spath
		var info := MapData.detect_current_map(spath)
		if info.is_empty():
			_current_floor_data = {}
			visible = false
			return
		_current_floor_data = MapData.get_floor_data(info["floor_id"])
		if _header_label:
			_header_label.text = "🗺️  %s  [M]" % str(_current_floor_data.get("short", "Map"))

	if _current_floor_data.is_empty():
		visible = false
		return

	var room_ind := scene.get_node_or_null("RoomIndicator/RoomIndicatorLayer") as CanvasLayer
	if room_ind:
		_panel.position = Vector2(18.0, 56.0)
	else:
		_panel.position = Vector2(18.0, 18.0)

	var should_show := _should_show_minimap(room_ind)
	visible = should_show
	if not should_show:
		return

	# Share live World2D from the main viewport so the exact .tscn renders with zero duplication
	var main_vp := get_viewport()
	if _sub_viewport and main_vp and _sub_viewport.world_2d != main_vp.world_2d:
		_sub_viewport.world_2d = main_vp.world_2d

	var player_pos := _get_player_pos()
	if _cam:
		_cam.global_position = player_pos
		_cam.make_current()

	if _overlay:
		_overlay.update_markers(_collect_target_markers(scene), player_pos, RADAR_ZOOM.x, _pulse_time)


func _should_show_minimap(room_ind: CanvasLayer) -> bool:
	if get_tree().paused:
		return false
	if room_ind and not room_ind.visible:
		return false
	for db in get_tree().get_nodes_in_group("dialogue_box"):
		if "is_active" in db and db.is_active:
			return false
	var laptop := get_node_or_null("/root/GlobalLaptopUI")
	if laptop and "is_open" in laptop and laptop.is_open:
		return false
	var player := _get_player_node()
	if player and "block_ui_input" in player and player.block_ui_input:
		return false
	if player and "can_move" in player and not player.can_move:
		return false
	return true


func _get_player_node() -> Node2D:
	var players := get_tree().get_nodes_in_group("player")
	if players.size() > 0 and players[0] is Node2D:
		return players[0] as Node2D
	return null


func _get_player_pos() -> Vector2:
	var p := _get_player_node()
	return p.global_position if p else Vector2.ZERO


func _collect_target_markers(scene: Node) -> Array:
	var out: Array = []
	var qm := get_node_or_null("/root/QuestManager")
	if not qm or qm.target_node_names.is_empty():
		return out
	_scan_targets(scene, qm.target_node_names, out)
	return out


func _scan_targets(node: Node, target_names: PackedStringArray, out: Array) -> void:
	for child in node.get_children():
		if child is Node2D and child.visible and child.name in target_names:
			out.append(child.global_position)
		if child.get_child_count() > 0:
			_scan_targets(child, target_names, out)


class MinimapMarkerOverlay extends Control:
	var _targets: Array = []
	var _player_pos: Vector2 = Vector2.ZERO
	var _zoom: float = 0.18
	var _pulse: float = 0.0

	func update_markers(targets: Array, player_pos: Vector2, zoom: float, pulse: float) -> void:
		_targets = targets
		_player_pos = player_pos
		_zoom = zoom
		_pulse = pulse
		queue_redraw()

	func _draw() -> void:
		var center := size * 0.5
		for t_pos in _targets:
			var pt: Vector2 = center + (Vector2(t_pos) - _player_pos) * _zoom
			pt.x = clampf(pt.x, 6.0, size.x - 6.0)
			pt.y = clampf(pt.y, 6.0, size.y - 6.0)
			var ring_r := 5.0 + 2.0 * (0.5 + 0.5 * sin(_pulse * 5.0))
			draw_arc(pt, ring_r, 0.0, TAU, 16, Color(0.98, 0.82, 0.32, 0.9), 1.5)
			draw_circle(pt, 3.0, Color(0.98, 0.84, 0.32, 1.0))

		# Player marker fixed at center
		draw_circle(center, 4.5, Color(1.0, 1.0, 1.0, 0.96))
		draw_circle(center, 3.0, Color(0.22, 0.78, 0.98, 1.0))
