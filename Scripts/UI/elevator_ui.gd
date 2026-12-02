# elevator_ui.gd — Floor selection popup for elevator
extends CanvasLayer

signal floor_selected(scene_path: String, spawn_pos: Vector2)
signal cancelled

const PIXEL_FONT := preload("res://Textures/Fonts/Pixelify_Sans/PixelifySans-VariableFont_wght.ttf")

@onready var panel: PanelContainer = $PanelContainer
@onready var button_container: VBoxContainer = $PanelContainer/MarginContainer/VBoxContainer/ButtonContainer
@onready var title_label: Label = $PanelContainer/MarginContainer/VBoxContainer/TitleLabel
@onready var cancel_button: Button = $PanelContainer/MarginContainer/VBoxContainer/CancelButton

## The current floor name (e.g., "Ground Floor"). Buttons for this floor will be disabled.
var current_floor: String = ""

var _floors: Array = []

func _ready():
	layer = 90  # Below SceneTransition (100) but above everything else
	cancel_button.pressed.connect(_on_cancel_pressed)

	# Dimmed backdrop
	var backdrop := ColorRect.new()
	backdrop.name = "Backdrop"
	backdrop.color = Color(0.02, 0.03, 0.06, 0.62)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(backdrop)
	move_child(backdrop, 0)

	# Dark-glass elevator panel
	panel.offset_left = -185.0
	panel.offset_right = 185.0
	panel.offset_top = -165.0
	panel.offset_bottom = 165.0

	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.055, 0.08, 0.145, 0.97)
	style.border_color = Color(0.36, 0.58, 0.94, 0.92)
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	style.shadow_color = Color(0, 0, 0, 0.55)
	style.shadow_size = 18
	style.shadow_offset = Vector2(0, 6)
	style.set_content_margin_all(16)
	panel.add_theme_stylebox_override("panel", style)

	if title_label:
		title_label.text = "🛗  Select Floor"
		title_label.add_theme_font_override("font", PIXEL_FONT)
		title_label.add_theme_font_size_override("font_size", 20)
		title_label.add_theme_color_override("font_color", Color(0.86, 0.93, 1.0))

	if cancel_button:
		cancel_button.custom_minimum_size = Vector2(0, 36)
		cancel_button.add_theme_font_override("font", PIXEL_FONT)
		cancel_button.add_theme_font_size_override("font_size", 13)
		cancel_button.add_theme_color_override("font_color", Color(1.0, 0.78, 0.78))
		var c_style := StyleBoxFlat.new()
		c_style.bg_color = Color(0.2, 0.1, 0.13, 0.95)
		c_style.border_color = Color(0.72, 0.3, 0.35, 0.85)
		c_style.set_border_width_all(1)
		c_style.set_corner_radius_all(8)
		c_style.set_content_margin_all(8)
		var c_hover := c_style.duplicate()
		c_hover.bg_color = Color(0.32, 0.15, 0.18, 1.0)
		cancel_button.add_theme_stylebox_override("normal", c_style)
		cancel_button.add_theme_stylebox_override("hover", c_hover)

	# Fade in
	panel.modulate.a = 0.0
	var tween = create_tween()
	tween.tween_property(panel, "modulate:a", 1.0, 0.18)

## Call this after instantiating to populate the buttons.
## Each floor entry: { "name": String, "scene": String, "spawn": Vector2 }
func setup(floors: Array, current: String = ""):
	_floors = floors
	current_floor = current

	# Clear any existing buttons
	for child in button_container.get_children():
		child.queue_free()

	# Create a styled button for each floor
	for floor_data in _floors:
		var btn = Button.new()
		var fname: String = str(floor_data["name"])
		var is_current := fname == current_floor
		btn.text = ("●  " + fname + " (Current)") if is_current else ("▸  " + fname)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.custom_minimum_size = Vector2(280, 40)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.add_theme_font_override("font", PIXEL_FONT)
		btn.add_theme_font_size_override("font_size", 14)

		var n_style := StyleBoxFlat.new()
		n_style.bg_color = Color(0.08, 0.12, 0.2, 0.8) if is_current else Color(0.11, 0.16, 0.28, 0.96)
		n_style.border_color = Color(0.42, 0.65, 0.98, 0.45) if is_current else Color(0.34, 0.54, 0.88, 0.88)
		n_style.set_border_width_all(1)
		n_style.set_corner_radius_all(8)
		n_style.set_content_margin_all(10)
		var h_style := n_style.duplicate()
		h_style.bg_color = Color(0.18, 0.27, 0.44, 1.0)
		h_style.border_color = Color(0.56, 0.78, 1.0, 1.0)
		btn.add_theme_stylebox_override("normal", n_style)
		btn.add_theme_stylebox_override("hover", h_style)
		btn.add_theme_stylebox_override("disabled", n_style)
		btn.add_theme_color_override("font_color", Color(0.92, 0.96, 1.0))
		btn.add_theme_color_override("font_disabled_color", Color(0.55, 0.72, 0.95, 0.75))

		if is_current:
			btn.disabled = true

		var target_scene = floor_data["scene"]
		var target_spawn = floor_data["spawn"]
		btn.pressed.connect(func(): _on_floor_pressed(target_scene, target_spawn))
		button_container.add_child(btn)

func _on_floor_pressed(scene_path: String, spawn_pos: Vector2):
	floor_selected.emit(scene_path, spawn_pos)

func _on_cancel_pressed():
	cancelled.emit()

func _input(event):
	# Allow closing with Escape
	if event.is_action_pressed("ui_cancel"):
		cancelled.emit()
		get_viewport().set_input_as_handled()
