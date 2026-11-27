@tool
class_name SlantedComicPanel
extends Control

## Comic panel with custom slanted / dynamic polygonal shape.
## - Outer boundaries can stay rectangular while internal gutters slant diagonally.
## - Automatically clips and scales assigned texture to the slanted polygon.
## - Displays placeholder color when no texture is present.
## - Draws crisp outer border line.

enum StretchMode {
	KEEP_ASPECT_COVERED,
	FILL
}

@export_group("Panel Shape & Art")
## Local polygon vertices defining the panel's slanted shape.
@export var polygon: PackedVector2Array = PackedVector2Array():
	set(val):
		polygon = val
		queue_redraw()

## Comic panel artwork. Automatically clipped to the slanted polygon.
@export var texture: Texture2D:
	set(val):
		texture = val
		queue_redraw()

## Background color displayed before artwork is assigned.
@export var placeholder_color: Color = Color(0.22, 0.28, 0.4, 1.0):
	set(val):
		placeholder_color = val
		queue_redraw()

@export var stretch_mode: StretchMode = StretchMode.KEEP_ASPECT_COVERED:
	set(val):
		stretch_mode = val
		queue_redraw()

@export_group("Artwork Transform")
## Pan offset in pixels relative to panel frame. Positive X moves image right, positive Y moves image down.
@export var texture_offset: Vector2 = Vector2.ZERO:
	set(val):
		texture_offset = val
		queue_redraw()

## Zoom multiplier for the artwork (1.0 = normal covered scale, > 1.0 = zoomed in).
@export_range(0.1, 5.0, 0.05) var texture_scale: float = 1.0:
	set(val):
		texture_scale = maxf(val, 0.01)
		queue_redraw()

@export_group("Panel Border")
@export var border_color: Color = Color(0.14, 0.18, 0.26, 1.0):
	set(val):
		border_color = val
		queue_redraw()

@export_range(1.0, 6.0, 0.5) var border_width: float = 2.5:
	set(val):
		border_width = val
		queue_redraw()


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _draw() -> void:
	if polygon.size() < 3:
		return

	# Calculate bounding box of polygon
	var min_p := polygon[0]
	var max_p := polygon[0]
	for p in polygon:
		min_p.x = minf(min_p.x, p.x)
		min_p.y = minf(min_p.y, p.y)
		max_p.x = maxf(max_p.x, p.x)
		max_p.y = maxf(max_p.y, p.y)

	var w := maxf(max_p.x - min_p.x, 1.0)
	var h := maxf(max_p.y - min_p.y, 1.0)

	# 1. Fill with Texture or Placeholder
	if texture != null:
		var uvs := PackedVector2Array()
		var tw := float(texture.get_width())
		var th := float(texture.get_height())
		var s := maxf(texture_scale, 0.01)

		if stretch_mode == StretchMode.FILL or tw <= 0.0 or th <= 0.0:
			for p in polygon:
				var u := (((p.x - min_p.x - texture_offset.x) / w) - 0.5) / s + 0.5
				var v := (((p.y - min_p.y - texture_offset.y) / h) - 0.5) / s + 0.5
				uvs.append(Vector2(u, v))
		else: # KEEP_ASPECT_COVERED
			var base_scale := maxf(w / tw, h / th) * s
			var rendered_w := tw * base_scale
			var rendered_h := th * base_scale
			var center_x := (w * 0.5) + texture_offset.x
			var center_y := (h * 0.5) + texture_offset.y
			var origin_x := center_x - (rendered_w * 0.5)
			var origin_y := center_y - (rendered_h * 0.5)

			for p in polygon:
				var u := ((p.x - min_p.x) - origin_x) / rendered_w
				var v := ((p.y - min_p.y) - origin_y) / rendered_h
				uvs.append(Vector2(u, v))

		var fill_colors := PackedColorArray([Color.WHITE])
		draw_polygon(polygon, fill_colors, uvs, texture)
	else:
		var fill_colors := PackedColorArray([placeholder_color])
		draw_polygon(polygon, fill_colors)

	# 2. Draw crisp closed border
	if border_width > 0.0:
		var closed_poly := polygon.duplicate()
		closed_poly.append(polygon[0])
		draw_polyline(closed_poly, border_color, border_width, true)
