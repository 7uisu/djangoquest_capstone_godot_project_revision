extends CenterContainer

signal quick_check_completed(first_try: bool)

@onready var quick_check_box: Control = $QuickCheckOverlay
@onready var qc_question: Label = $QuickCheckOverlay/Center/QuickCheckBox/Margin/VBox/QuestionLabel
@onready var qc_options: VBoxContainer = $QuickCheckOverlay/Center/QuickCheckBox/Margin/VBox/OptionsVBox
@onready var qc_feedback: Label = $QuickCheckOverlay/Center/QuickCheckBox/Margin/VBox/FeedbackLabel
@onready var qc_continue_btn: Button = $QuickCheckOverlay/Center/QuickCheckBox/Margin/VBox/ContinueButton

var _correct_index: int = 0
var _explanation: String = ""
var _first_try: bool = true
var _answered_correctly: bool = false
var _pixel_font: FontFile = preload("res://Textures/Fonts/Pixelify_Sans/PixelifySans-VariableFont_wght.ttf")


func _ready() -> void:
	if quick_check_box:
		quick_check_box.visible = false
	if qc_continue_btn:
		qc_continue_btn.pressed.connect(_on_continue_pressed)


func run_quick_check(question: String, options: Array, correct_index: int, explanation: String = "") -> bool:
	if not quick_check_box:
		return true

	_correct_index = correct_index
	_explanation = explanation
	_first_try = true
	_answered_correctly = false

	qc_question.text = question
	qc_feedback.visible = false
	qc_continue_btn.visible = false

	for child in qc_options.get_children():
		child.queue_free()

	for i in range(options.size()):
		var btn := Button.new()
		btn.text = "%s)  %s" % [char(65 + i), str(options[i])]
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.custom_minimum_size = Vector2(0, 34)
		btn.add_theme_font_override("font", _pixel_font)
		btn.add_theme_font_size_override("font_size", 13)
		btn.add_theme_color_override("font_color", Color(0.92, 0.96, 1.0))

		var normal := StyleBoxFlat.new()
		normal.bg_color = Color(0.11, 0.16, 0.27, 0.95)
		normal.border_color = Color(0.32, 0.48, 0.8, 0.85)
		normal.set_border_width_all(1)
		normal.set_corner_radius_all(6)
		normal.set_content_margin_all(8)

		var hover := normal.duplicate()
		hover.bg_color = Color(0.17, 0.25, 0.42, 0.98)
		hover.border_color = Color(0.55, 0.74, 1.0, 1.0)

		btn.add_theme_stylebox_override("normal", normal)
		btn.add_theme_stylebox_override("hover", hover)
		btn.pressed.connect(_on_option_pressed.bind(i, btn))
		qc_options.add_child(btn)

	quick_check_box.visible = true
	quick_check_box.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(quick_check_box, "modulate:a", 1.0, 0.18)

	var result: bool = await quick_check_completed
	return result


func _on_option_pressed(idx: int, btn: Button) -> void:
	if _answered_correctly:
		return

	var style := StyleBoxFlat.new()
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(8)

	if idx == _correct_index:
		_answered_correctly = true
		style.bg_color = Color(0.1, 0.3, 0.18, 0.98)
		style.border_color = Color(0.35, 0.88, 0.52, 1.0)
		btn.add_theme_stylebox_override("normal", style)
		btn.add_theme_stylebox_override("hover", style)

		for child in qc_options.get_children():
			if child is Button and child != btn:
				child.disabled = true

		var reward_note := ""
		if _first_try:
			var cd := get_node_or_null("/root/CharacterData")
			if cd and "credits" in cd:
				cd.credits += 10
				reward_note = " (+10 Credits)"

		qc_feedback.text = "✓ Correct%s! %s" % [reward_note, _explanation]
		qc_feedback.add_theme_color_override("font_color", Color(0.52, 0.92, 0.64))
		qc_feedback.visible = true
		qc_continue_btn.visible = true
		qc_continue_btn.call_deferred("grab_focus")
	else:
		_first_try = false
		style.bg_color = Color(0.32, 0.12, 0.15, 0.96)
		style.border_color = Color(0.92, 0.38, 0.42, 1.0)
		btn.add_theme_stylebox_override("normal", style)
		btn.disabled = true
		qc_feedback.text = "✕ Not quite — try another answer."
		qc_feedback.add_theme_color_override("font_color", Color(0.96, 0.52, 0.54))
		qc_feedback.visible = true


func _on_continue_pressed() -> void:
	quick_check_box.visible = false
	quick_check_completed.emit(_first_try)
