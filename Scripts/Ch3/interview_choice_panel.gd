extends CanvasLayer

signal choice_selected(choice_index: int)

@export_range(1.0, 60.0, 1.0) var time_limit_seconds := 20.0

const PIXEL_FONT := preload("res://Textures/Fonts/Pixelify_Sans/PixelifySans-VariableFont_wght.ttf")

@onready var center_container: CenterContainer = $CenterContainer
@onready var panel: PanelContainer = $CenterContainer/ChoicePanel
@onready var choices_box: VBoxContainer = $CenterContainer/ChoicePanel/MarginContainer/ChoicesBox
@onready var timer_label: Label = $CenterContainer/ChoicePanel/MarginContainer/ChoicesBox/TimerLabel
@onready var question_label: RichTextLabel = $CenterContainer/ChoicePanel/MarginContainer/ChoicesBox/QuestionLabel
@onready var buttons_box: VBoxContainer = $CenterContainer/ChoicePanel/MarginContainer/ChoicesBox/Buttons

var _active := false
var _generation := 0
var _backdrop: ColorRect = null
var _timer_bar: ProgressBar = null
var _timer_fill_style: StyleBoxFlat = null


func _ready() -> void:
	visible = false
	_apply_redesign()


func _apply_redesign() -> void:
	# Semi-transparent backdrop behind CenterContainer
	if not _backdrop:
		_backdrop = ColorRect.new()
		_backdrop.name = "Backdrop"
		_backdrop.color = Color(0.02, 0.03, 0.06, 0.68)
		_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
		add_child(_backdrop)
		move_child(_backdrop, 0)

	# Dark-glass panel style
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.055, 0.08, 0.145, 0.97)
	panel_style.border_color = Color(0.36, 0.58, 0.94, 0.92)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(14)
	panel_style.shadow_color = Color(0, 0, 0, 0.55)
	panel_style.shadow_size = 20
	panel_style.shadow_offset = Vector2(0, 8)
	panel.add_theme_stylebox_override("panel", panel_style)
	panel.custom_minimum_size = Vector2(760, 280)

	# Header pill ("💼 TECHNICAL INTERVIEW") above QuestionLabel
	if not choices_box.get_node_or_null("HeaderRow"):
		var header := HBoxContainer.new()
		header.name = "HeaderRow"
		header.add_theme_constant_override("separation", 8)

		var badge := Label.new()
		badge.text = "💼  TECHNICAL INTERVIEW"
		badge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		badge.add_theme_font_override("font", PIXEL_FONT)
		badge.add_theme_font_size_override("font_size", 13)
		badge.add_theme_color_override("font_color", Color(0.55, 0.78, 1.0))
		header.add_child(badge)

		choices_box.add_child(header)
		choices_box.move_child(header, 0)

	# Styled QuestionLabel
	var q_style := StyleBoxFlat.new()
	q_style.bg_color = Color(0.085, 0.125, 0.22, 0.96)
	q_style.border_color = Color(0.28, 0.44, 0.72, 0.85)
	q_style.set_border_width_all(1)
	q_style.set_corner_radius_all(10)
	q_style.set_content_margin_all(14)
	question_label.add_theme_stylebox_override("normal", q_style)
	question_label.add_theme_font_override("font", PIXEL_FONT)
	question_label.add_theme_font_size_override("font_size", 18)
	question_label.add_theme_color_override("font_color", Color(0.95, 0.97, 1.0))

	# TimerLabel + ProgressBar
	timer_label.add_theme_font_override("font", PIXEL_FONT)
	timer_label.add_theme_font_size_override("font_size", 14)
	timer_label.add_theme_color_override("font_color", Color(0.62, 0.82, 1.0))

	if not _timer_bar:
		_timer_bar = ProgressBar.new()
		_timer_bar.name = "TimerBar"
		_timer_bar.show_percentage = false
		_timer_bar.custom_minimum_size = Vector2(0, 6)
		_timer_bar.max_value = time_limit_seconds
		_timer_bar.value = time_limit_seconds

		var bg := StyleBoxFlat.new()
		bg.bg_color = Color(0.1, 0.14, 0.24, 0.95)
		bg.set_corner_radius_all(3)
		_timer_bar.add_theme_stylebox_override("background", bg)

		_timer_fill_style = StyleBoxFlat.new()
		_timer_fill_style.bg_color = Color(0.36, 0.68, 1.0, 1.0)
		_timer_fill_style.set_corner_radius_all(3)
		_timer_bar.add_theme_stylebox_override("fill", _timer_fill_style)

		choices_box.add_child(_timer_bar)
		choices_box.move_child(_timer_bar, timer_label.get_index() + 1)


func show_choices(choices: Array, question_text: String = "") -> void:
	if choices.is_empty():
		choice_selected.emit(-1)
		return
	_generation += 1
	var this_generation := _generation
	for child in buttons_box.get_children():
		child.queue_free()
	question_label.text = question_text
	question_label.visible = not question_text.is_empty()
	for i in range(choices.size()):
		var button := Button.new()
		button.text = "%s)  %s" % [char(65 + i), str(choices[i])]
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.custom_minimum_size = Vector2(0.0, 48.0)
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.add_theme_font_override("font", PIXEL_FONT)
		button.add_theme_font_size_override("font_size", 15)
		_apply_button_styles(button)
		button.pressed.connect(_select.bind(i))
		buttons_box.add_child(button)
	_active = true
	visible = true
	if _timer_bar:
		_timer_bar.max_value = time_limit_seconds
		_timer_bar.value = time_limit_seconds
	if _timer_fill_style:
		_timer_fill_style.bg_color = Color(0.36, 0.68, 1.0, 1.0)
	timer_label.text = "⏱  Choose an answer  •  %02ds" % ceili(time_limit_seconds)
	timer_label.add_theme_color_override("font_color", Color(0.62, 0.82, 1.0))

	# Smooth fade-in
	panel.modulate.a = 0.0
	var tw := panel.create_tween()
	tw.tween_property(panel, "modulate:a", 1.0, 0.16)

	(buttons_box.get_child(0) as Button).grab_focus()
	_update_timer(this_generation, time_limit_seconds)
	await get_tree().create_timer(time_limit_seconds).timeout
	if _active and this_generation == _generation:
		_select(choices.size() - 1)


func hide_choices() -> void:
	_active = false
	_generation += 1
	visible = false


func _update_timer(generation: int, seconds_left: float) -> void:
	if not _active or generation != _generation:
		return
	var secs := ceili(seconds_left)
	timer_label.text = "⏱  Choose an answer  •  %02ds" % secs
	if _timer_bar:
		_timer_bar.value = seconds_left
	if secs <= 5:
		timer_label.add_theme_color_override("font_color", Color(0.98, 0.45, 0.48))
		if _timer_fill_style:
			_timer_fill_style.bg_color = Color(0.95, 0.38, 0.42, 1.0)
	elif secs <= 10:
		timer_label.add_theme_color_override("font_color", Color(0.98, 0.78, 0.38))
		if _timer_fill_style:
			_timer_fill_style.bg_color = Color(0.95, 0.72, 0.3, 1.0)
	if seconds_left <= 0.0:
		return
	await get_tree().create_timer(1.0).timeout
	_update_timer(generation, maxf(0.0, seconds_left - 1.0))


func _select(index: int) -> void:
	if not _active:
		return
	_active = false
	_generation += 1
	choice_selected.emit(index)


func _apply_button_styles(button: Button) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.10, 0.15, 0.25, 0.96)
	normal.border_color = Color(0.28, 0.42, 0.68, 0.88)
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(8)
	normal.set_content_margin_all(12)

	var hover := normal.duplicate()
	hover.bg_color = Color(0.16, 0.25, 0.42, 1.0)
	hover.border_color = Color(0.45, 0.72, 1.0, 1.0)
	hover.set_border_width_all(2)

	var pressed := normal.duplicate()
	pressed.bg_color = Color(0.08, 0.12, 0.20, 1.0)
	pressed.border_color = Color(0.32, 0.56, 0.92, 1.0)

	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("focus", hover)

	button.add_theme_color_override("font_color", Color(0.92, 0.95, 1.0))
	button.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0))
	button.add_theme_color_override("font_pressed_color", Color(0.85, 0.92, 1.0))
	button.add_theme_color_override("font_focus_color", Color(1.0, 1.0, 1.0))
