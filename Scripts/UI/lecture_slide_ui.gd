extends CenterContainer

signal quick_check_completed(first_try: bool)
signal fill_blank_completed(first_try: bool)
signal log_requested

@onready var quick_check_box: Control = $QuickCheckOverlay
@onready var qc_question: Label = $QuickCheckOverlay/Center/QuickCheckBox/Margin/VBox/QuestionLabel
@onready var qc_options: VBoxContainer = $QuickCheckOverlay/Center/QuickCheckBox/Margin/VBox/OptionsVBox
@onready var qc_feedback: Label = $QuickCheckOverlay/Center/QuickCheckBox/Margin/VBox/FeedbackLabel
@onready var qc_continue_btn: Button = $QuickCheckOverlay/Center/QuickCheckBox/Margin/VBox/ContinueButton
@onready var code_lang_label: Label = $SlideCard/OuterVBox/BodyMargin/BodyVBox/ContentSplit/CodePanel/CodeVBox/CodeHeader/CodeLang
@onready var run_snippet_btn: Button = $SlideCard/OuterVBox/BodyMargin/BodyVBox/ContentSplit/CodePanel/CodeVBox/CodeHeader/RunSnippetButton
@onready var code_text_label: Label = $SlideCard/OuterVBox/BodyMargin/BodyVBox/ContentSplit/CodePanel/CodeVBox/CodeText
@onready var snippet_preview_panel: PanelContainer = $SlideCard/OuterVBox/BodyMargin/BodyVBox/ContentSplit/CodePanel/CodeVBox/SnippetPreviewPanel
@onready var snippet_preview_label: RichTextLabel = $SlideCard/OuterVBox/BodyMargin/BodyVBox/ContentSplit/CodePanel/CodeVBox/SnippetPreviewPanel/SnippetPreviewLabel
@onready var fill_blank_box: VBoxContainer = $SlideCard/OuterVBox/BodyMargin/BodyVBox/ContentSplit/CodePanel/CodeVBox/FillBlankBox
@onready var fill_prompt_label: Label = $SlideCard/OuterVBox/BodyMargin/BodyVBox/ContentSplit/CodePanel/CodeVBox/FillBlankBox/PromptLabel
@onready var fill_chip_row: HBoxContainer = $SlideCard/OuterVBox/BodyMargin/BodyVBox/ContentSplit/CodePanel/CodeVBox/FillBlankBox/ChipRow
@onready var ask_prof_btn: Button = $SlideCard/OuterVBox/Header/HBox/AskProfButton
@onready var slide_log_btn: Button = $SlideCard/OuterVBox/Header/HBox/SlideLogButton
@onready var ask_prof_overlay: Control = $AskProfOverlay
@onready var ask_prof_close_btn: Button = $AskProfOverlay/Center/AskProfCard/Margin/VBox/HeaderRow/CloseButton
@onready var ask_prof_questions: VBoxContainer = $AskProfOverlay/Center/AskProfCard/Margin/VBox/QuestionsVBox
@onready var ask_prof_answer_panel: PanelContainer = $AskProfOverlay/Center/AskProfCard/Margin/VBox/AnswerPanel
@onready var ask_prof_answer_label: Label = $AskProfOverlay/Center/AskProfCard/Margin/VBox/AnswerPanel/AnswerLabel

var _correct_index: int = 0
var _explanation: String = ""
var _first_try: bool = true
var _answered_correctly: bool = false
var _showing_preview: bool = false
var _snippet_data: Dictionary = {}
var _faq_list: Array = []
var _hidden_dialogue_boxes: Array = []
var _pixel_font: FontFile = preload("res://Textures/Fonts/Pixelify_Sans/PixelifySans-VariableFont_wght.ttf")


func _ready() -> void:
	if quick_check_box:
		quick_check_box.visible = false
	if qc_continue_btn:
		qc_continue_btn.pressed.connect(_on_continue_pressed)
	if run_snippet_btn:
		_style_snippet_button(false)
		run_snippet_btn.pressed.connect(_on_run_snippet_pressed)
	if ask_prof_btn:
		_style_ask_prof_button()
		ask_prof_btn.pressed.connect(_open_ask_prof)
	if slide_log_btn:
		_style_header_pill(slide_log_btn)
		slide_log_btn.pressed.connect(func(): log_requested.emit())
	if ask_prof_overlay:
		ask_prof_overlay.visible = false
	if ask_prof_close_btn:
		ask_prof_close_btn.pressed.connect(_close_ask_prof)


func configure_snippet_preview(data: Dictionary) -> void:
	_snippet_data = data
	_showing_preview = false
	if fill_blank_box:
		fill_blank_box.visible = false
	if code_text_label:
		code_text_label.visible = true
	if snippet_preview_panel:
		snippet_preview_panel.visible = false
	if not run_snippet_btn:
		return
	if data.is_empty():
		run_snippet_btn.visible = false
		if code_lang_label:
			code_lang_label.text = "  example"
		return
	run_snippet_btn.visible = true
	_style_snippet_button(false)
	if code_lang_label:
		code_lang_label.text = "  " + str(data.get("lang", "example"))


func _on_run_snippet_pressed() -> void:
	if _snippet_data.is_empty():
		return
	_showing_preview = not _showing_preview
	_style_snippet_button(_showing_preview)
	if code_text_label:
		code_text_label.visible = not _showing_preview
	if snippet_preview_panel:
		snippet_preview_panel.visible = _showing_preview
	if _showing_preview and snippet_preview_panel and snippet_preview_label:
		var is_light := str(_snippet_data.get("theme", "dark")) == "light"
		var box_style := StyleBoxFlat.new()
		box_style.bg_color = Color(0.95, 0.97, 1.0, 1.0) if is_light else Color(0.06, 0.09, 0.14, 1.0)
		box_style.border_color = Color(0.65, 0.75, 0.9, 1.0) if is_light else Color(0.24, 0.42, 0.68, 0.9)
		box_style.set_border_width_all(1)
		box_style.set_corner_radius_all(6)
		box_style.set_content_margin_all(10)
		snippet_preview_panel.add_theme_stylebox_override("panel", box_style)
		snippet_preview_label.text = str(_snippet_data.get("bbcode", ""))
		if code_lang_label:
			code_lang_label.text = "  " + str(_snippet_data.get("preview_title", "Live Preview"))
	elif code_lang_label:
		code_lang_label.text = "  " + str(_snippet_data.get("lang", "example"))


func _style_snippet_button(is_preview: bool) -> void:
	if not run_snippet_btn:
		return
	run_snippet_btn.text = "◀ View Code" if is_preview else "▶ Run Snippet"
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.16, 0.24, 0.42, 0.96) if is_preview else Color(0.12, 0.36, 0.22, 0.96)
	normal.border_color = Color(0.45, 0.65, 0.96, 0.95) if is_preview else Color(0.32, 0.82, 0.5, 0.95)
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(4)
	normal.set_content_margin_all(4)
	var hover := normal.duplicate()
	hover.bg_color = normal.bg_color.lightened(0.15)
	run_snippet_btn.add_theme_stylebox_override("normal", normal)
	run_snippet_btn.add_theme_stylebox_override("hover", hover)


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


func run_fill_blank(masked_code: String, full_code: String, chips: Array, correct_index: int, goal_prompt: String = "") -> bool:
	if not fill_blank_box or not code_text_label or not fill_chip_row:
		return true

	_showing_preview = false
	_style_snippet_button(false)
	if snippet_preview_panel:
		snippet_preview_panel.visible = false
	code_text_label.visible = true
	code_text_label.text = masked_code

	var state := {"first_try": true, "solved": false}
	var prev_top := offset_top
	var prev_bottom := offset_bottom
	offset_top = 0.0
	offset_bottom = 0.0
	if goal_prompt.is_empty():
		fill_prompt_label.text = "🧩 Click the missing keyword chip below to reveal the code:"
	else:
		fill_prompt_label.text = "🧩 " + goal_prompt + " (click a chip):"
	fill_prompt_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fill_prompt_label.add_theme_color_override("font_color", Color(0.96, 0.78, 0.38))

	for child in fill_chip_row.get_children():
		child.queue_free()

	for i in range(chips.size()):
		var btn := Button.new()
		btn.text = str(chips[i])
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 28)
		btn.add_theme_font_override("font", _pixel_font)
		btn.add_theme_font_size_override("font_size", 12)
		btn.add_theme_color_override("font_color", Color(0.92, 0.96, 1.0))

		var normal := StyleBoxFlat.new()
		normal.bg_color = Color(0.11, 0.16, 0.27, 0.96)
		normal.border_color = Color(0.36, 0.54, 0.88, 0.9)
		normal.set_border_width_all(1)
		normal.set_corner_radius_all(6)
		normal.set_content_margin_all(4)
		var hover := normal.duplicate()
		hover.bg_color = Color(0.18, 0.27, 0.44, 1.0)
		btn.add_theme_stylebox_override("normal", normal)
		btn.add_theme_stylebox_override("hover", hover)

		btn.pressed.connect(func():
			if state["solved"]:
				return
			var res_style := StyleBoxFlat.new()
			res_style.set_border_width_all(2)
			res_style.set_corner_radius_all(6)
			res_style.set_content_margin_all(4)
			if i == correct_index:
				state["solved"] = true
				res_style.bg_color = Color(0.1, 0.32, 0.18, 0.98)
				res_style.border_color = Color(0.35, 0.88, 0.52, 1.0)
				btn.add_theme_stylebox_override("normal", res_style)
				btn.add_theme_stylebox_override("hover", res_style)
				code_text_label.text = full_code
				var bonus := ""
				if state["first_try"]:
					var cd := get_node_or_null("/root/CharacterData")
					if cd and "credits" in cd:
						cd.credits += 5
						bonus = " (+5 Credits)"
				fill_prompt_label.text = "✓ Revealed%s!" % bonus
				fill_prompt_label.add_theme_color_override("font_color", Color(0.52, 0.92, 0.64))
				for c in fill_chip_row.get_children():
					if c is Button and c != btn:
						c.disabled = true
				await get_tree().create_timer(0.75).timeout
				if is_instance_valid(fill_blank_box):
					fill_blank_box.visible = false
				offset_top = prev_top
				offset_bottom = prev_bottom
				fill_blank_completed.emit(state["first_try"])
			else:
				state["first_try"] = false
				res_style.bg_color = Color(0.32, 0.12, 0.15, 0.96)
				res_style.border_color = Color(0.92, 0.38, 0.42, 1.0)
				btn.add_theme_stylebox_override("normal", res_style)
				btn.disabled = true
				fill_prompt_label.text = "✕ Not quite — try another chip"
				fill_prompt_label.add_theme_color_override("font_color", Color(0.96, 0.52, 0.54))
		)
		fill_chip_row.add_child(btn)

	fill_blank_box.visible = true
	var res: bool = await fill_blank_completed
	return res


func configure_ask_prof(faq_list: Array) -> void:
	_faq_list = faq_list
	_close_ask_prof()
	if ask_prof_btn:
		ask_prof_btn.visible = not faq_list.is_empty()


func configure_log_button(enabled: bool) -> void:
	if slide_log_btn:
		slide_log_btn.visible = enabled


func _style_header_pill(btn: Button) -> void:
	if not btn:
		return
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.12, 0.19, 0.34, 0.96)
	normal.border_color = Color(0.42, 0.65, 0.98, 0.9)
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(6)
	normal.set_content_margin_all(4)
	var hover := normal.duplicate()
	hover.bg_color = normal.bg_color.lightened(0.15)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)


func _style_ask_prof_button() -> void:
	_style_header_pill(ask_prof_btn)


func _open_ask_prof() -> void:
	if not ask_prof_overlay or _faq_list.is_empty():
		return
	if ask_prof_answer_panel:
		ask_prof_answer_panel.visible = false
	for child in ask_prof_questions.get_children():
		child.queue_free()

	for item in _faq_list:
		var q_text := str(item.get("q", ""))
		var a_text := str(item.get("a", ""))
		var btn := Button.new()
		btn.text = "💬  " + q_text
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.custom_minimum_size = Vector2(0, 34)
		btn.add_theme_font_override("font", _pixel_font)
		btn.add_theme_font_size_override("font_size", 12)
		btn.add_theme_color_override("font_color", Color(0.92, 0.96, 1.0))

		var normal := StyleBoxFlat.new()
		normal.bg_color = Color(0.11, 0.16, 0.27, 0.96)
		normal.border_color = Color(0.32, 0.48, 0.8, 0.85)
		normal.set_border_width_all(1)
		normal.set_corner_radius_all(6)
		normal.set_content_margin_all(8)
		var hover := normal.duplicate()
		hover.bg_color = Color(0.18, 0.27, 0.44, 1.0)
		btn.add_theme_stylebox_override("normal", normal)
		btn.add_theme_stylebox_override("hover", hover)

		btn.pressed.connect(func():
			if ask_prof_answer_label and ask_prof_answer_panel:
				ask_prof_answer_label.text = "👨‍🏫 " + a_text
				ask_prof_answer_panel.visible = true
		)
		ask_prof_questions.add_child(btn)

	_hidden_dialogue_boxes.clear()
	for node in get_tree().get_nodes_in_group("dialogue_box"):
		if node is CanvasLayer and node.visible:
			node.visible = false
			_hidden_dialogue_boxes.append(node)
		elif node is Control and node.visible:
			node.visible = false
			_hidden_dialogue_boxes.append(node)

	ask_prof_overlay.visible = true


func _close_ask_prof() -> void:
	if ask_prof_overlay:
		ask_prof_overlay.visible = false
	for node in _hidden_dialogue_boxes:
		if is_instance_valid(node):
			node.visible = true
	_hidden_dialogue_boxes.clear()
