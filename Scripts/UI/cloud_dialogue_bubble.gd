@tool
class_name CloudDialogueBubble
extends Control

## Authentic comic cloud dialogue bubble with scalloped lobes and directional pointer.
## Fully editable in the Godot 2D editor in real time.

@export_group("Bubble Style")
@export var bubble_color: Color = Color(0.98, 0.98, 1.0, 0.98):
	set(val):
		bubble_color = val
		_rebuild_cloud()
		queue_redraw()

@export var border_color: Color = Color(0.12, 0.14, 0.22, 1.0):
	set(val):
		border_color = val
		queue_redraw()

@export_range(1.0, 6.0, 0.5) var border_width: float = 2.0:
	set(val):
		border_width = val
		queue_redraw()

@export var shadow_color: Color = Color(0.0, 0.0, 0.0, 0.2):
	set(val):
		shadow_color = val
		queue_redraw()

@export var shadow_offset: Vector2 = Vector2(0, 2.5):
	set(val):
		shadow_offset = val
		queue_redraw()

@export_range(6.0, 30.0, 1.0) var scallop_radius: float = 13.0:
	set(val):
		scallop_radius = val
		_rebuild_cloud()
		queue_redraw()

enum PointerSide {
	BOTTOM,
	TOP
}

@export_group("Speaker Pointer")
@export var pointer_visible: bool = true:
	set(val):
		pointer_visible = val
		_rebuild_cloud()
		queue_redraw()

## Which edge the pointer attaches to (Bottom or Top)
@export var pointer_side: PointerSide = PointerSide.BOTTOM:
	set(val):
		pointer_side = val
		_rebuild_cloud()
		queue_redraw()

## Where along the width (0.0 to 1.0) the pointer attaches
@export_range(0.05, 0.95, 0.05) var pointer_anchor_x: float = 0.3:
	set(val):
		pointer_anchor_x = val
		_rebuild_cloud()
		queue_redraw()

## Position of pointer tip relative to edge anchor. For BOTTOM: Y is downward. For TOP: Y is upward.
@export var pointer_offset: Vector2 = Vector2(-15.0, 18.0):
	set(val):
		pointer_offset = val
		_rebuild_cloud()
		queue_redraw()

@export_range(6.0, 40.0, 1.0) var pointer_width: float = 16.0:
	set(val):
		pointer_width = val
		_rebuild_cloud()
		queue_redraw()

var _cached_polygon: PackedVector2Array = PackedVector2Array()
var _cached_indices: PackedInt32Array = PackedInt32Array()


func _ready() -> void:
	resized.connect(_on_resized)
	_rebuild_cloud()


func _on_resized() -> void:
	_rebuild_cloud()
	queue_redraw()


func _make_circle(center: Vector2, radius: float, steps: int = 14) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(steps):
		var a := float(i) * TAU / float(steps)
		pts.append(center + Vector2(cos(a), sin(a)) * radius)
	return pts


func _make_rect(rect: Rect2) -> PackedVector2Array:
	return PackedVector2Array([
		rect.position,
		Vector2(rect.position.x + rect.size.x, rect.position.y),
		rect.position + rect.size,
		Vector2(rect.position.x, rect.position.y + rect.size.y)
	])


func _rebuild_cloud() -> void:
	var w := maxf(size.x, 40.0)
	var h := maxf(size.y, 30.0)
	var r := scallop_radius

	# Core interior rectangle
	var current := _make_rect(Rect2(r * 0.5, r * 0.5, maxf(w - r, 10.0), maxf(h - r, 10.0)))

	# Circles along horizontal edges
	var nx := maxi(2, int(round((w - r * 2.0) / (r * 1.5))))
	var dx := (w - r * 2.0) / float(nx)
	for i in range(nx + 1):
		var cx := r + float(i) * dx
		var c_top := _make_circle(Vector2(cx, r * 0.5), r)
		var res_top := Geometry2D.merge_polygons(current, c_top)
		if not res_top.is_empty():
			current = res_top[0]

		var c_bot := _make_circle(Vector2(cx, h - r * 0.5), r)
		var res_bot := Geometry2D.merge_polygons(current, c_bot)
		if not res_bot.is_empty():
			current = res_bot[0]

	# Circles along vertical edges
	var ny := maxi(1, int(round((h - r * 2.0) / (r * 1.5))))
	var dy := (h - r * 2.0) / float(ny)
	for i in range(ny + 1):
		var cy := r + float(i) * dy
		var c_left := _make_circle(Vector2(r * 0.5, cy), r)
		var res_left := Geometry2D.merge_polygons(current, c_left)
		if not res_left.is_empty():
			current = res_left[0]

		var c_right := _make_circle(Vector2(w - r * 0.5, cy), r)
		var res_right := Geometry2D.merge_polygons(current, c_right)
		if not res_right.is_empty():
			current = res_right[0]

	# Merge pointer tail
	if pointer_visible:
		var base_x := clampf(w * pointer_anchor_x, 15.0, w - 15.0)
		var half_w := pointer_width * 0.5
		var tail := PackedVector2Array()

		if pointer_side == PointerSide.TOP:
			var tip_y := minf(pointer_offset.y, -4.0) if pointer_offset.y < 0.0 else -absf(pointer_offset.y)
			var tip := Vector2(base_x + pointer_offset.x, tip_y)
			tail = PackedVector2Array([
				Vector2(base_x + half_w, 4.0),
				Vector2(base_x - half_w, 4.0),
				tip
			])
		else: # BOTTOM
			var tip_y := maxf(pointer_offset.y, 4.0) if pointer_offset.y > 0.0 else absf(pointer_offset.y)
			var tip := Vector2(base_x + pointer_offset.x, h + tip_y)
			tail = PackedVector2Array([
				Vector2(base_x - half_w, h - 4.0),
				Vector2(base_x + half_w, h - 4.0),
				tip
			])

		var res_tail := Geometry2D.merge_polygons(current, tail)
		if not res_tail.is_empty():
			current = res_tail[0]

	_cached_polygon = current
	_cached_indices = Geometry2D.triangulate_polygon(_cached_polygon)


func _draw() -> void:
	if _cached_polygon.is_empty():
		_rebuild_cloud()

	if _cached_polygon.is_empty():
		return

	# Draw drop shadow
	if shadow_color.a > 0.0 and not _cached_indices.is_empty():
		var shadow_poly := PackedVector2Array()
		for pt in _cached_polygon:
			shadow_poly.append(pt + shadow_offset)
		var shadow_colors := PackedColorArray([shadow_color])
		draw_polygon(shadow_poly, shadow_colors, PackedVector2Array(), null)

	# Draw filled cloud
	if not _cached_indices.is_empty():
		var fill_colors := PackedColorArray([bubble_color])
		draw_polygon(_cached_polygon, fill_colors, PackedVector2Array(), null)

	# Draw crisp cloud outline
	if border_width > 0.0:
		var closed_border := _cached_polygon.duplicate()
		closed_border.append(_cached_polygon[0])
		draw_polyline(closed_border, border_color, border_width, true)
