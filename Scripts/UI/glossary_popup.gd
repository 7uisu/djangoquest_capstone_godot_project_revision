# glossary_popup.gd — Polished glossary definition modal
# Usage: var popup = GlossaryPopup.new(); get_tree().root.add_child(popup); popup.show_definition("django")
extends CanvasLayer

var _panel: PanelContainer
var _term_label: Label
var _definition_label: RichTextLabel
var _source_box: PanelContainer
var _source_label: Label
var _source_btn: Button
var _current_source_url: String = ""


func _init():
	layer = 200  # Above everything including tutorials (150)


func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS

	var font = load("res://Textures/Fonts/Pixelify_Sans/PixelifySans-VariableFont_wght.ttf")
	var title_font = load("res://Textures/Fonts/CyberpunkCraftpixPixel.otf")

	# ── Dark overlay backdrop ──
	var overlay = ColorRect.new()
	overlay.color = Color(0.01, 0.02, 0.05, 0.68)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.gui_input.connect(func(event):
		if event is InputEventMouseButton and event.pressed:
			queue_free()
	)
	add_child(overlay)

	# ── Centered card ──
	var center = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(center)

	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(460, 0)
	_panel.pivot_offset = Vector2(230, 120)
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.08, 0.14, 0.98)
	style.border_color = Color(0.88, 0.76, 0.42, 0.95)
	style.set_border_width_all(2)
	style.border_width_bottom = 3
	style.set_corner_radius_all(12)
	style.set_content_margin_all(0)
	style.shadow_color = Color(0.88, 0.72, 0.3, 0.2)
	style.shadow_size = 18
	_panel.add_theme_stylebox_override("panel", style)
	center.add_child(_panel)

	var root_vbox = VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 0)
	_panel.add_child(root_vbox)

	# ── Header Bar ──
	var header_bar = PanelContainer.new()
	var h_style = StyleBoxFlat.new()
	h_style.bg_color = Color(0.09, 0.12, 0.21, 1.0)
	h_style.border_color = Color(0.88, 0.76, 0.42, 0.45)
	h_style.border_width_bottom = 1
	h_style.corner_radius_top_left = 10
	h_style.corner_radius_top_right = 10
	h_style.content_margin_left = 18
	h_style.content_margin_right = 14
	h_style.content_margin_top = 12
	h_style.content_margin_bottom = 12
	header_bar.add_theme_stylebox_override("panel", h_style)
	root_vbox.add_child(header_bar)

	var header = HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	header_bar.add_child(header)

	var icon_badge = PanelContainer.new()
	icon_badge.custom_minimum_size = Vector2(38, 38)
	var ib_style = StyleBoxFlat.new()
	ib_style.bg_color = Color(0.18, 0.15, 0.07, 1.0)
	ib_style.border_color = Color(0.88, 0.76, 0.42, 0.8)
	ib_style.set_border_width_all(1)
	ib_style.set_corner_radius_all(8)
	icon_badge.add_theme_stylebox_override("panel", ib_style)
	header.add_child(icon_badge)

	var icon = Label.new()
	icon.text = "📖"
	icon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	icon.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	icon.add_theme_font_size_override("font_size", 20)
	icon_badge.add_child(icon)

	var title_col = VBoxContainer.new()
	title_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_col.add_theme_constant_override("separation", 2)
	header.add_child(title_col)

	var tag_lbl = Label.new()
	tag_lbl.text = "GLOSSARY REFERENCE"
	tag_lbl.add_theme_font_size_override("font_size", 9)
	tag_lbl.add_theme_color_override("font_color", Color(0.55, 0.68, 0.88, 0.9))
	if font:
		tag_lbl.add_theme_font_override("font", font)
	title_col.add_child(tag_lbl)

	_term_label = Label.new()
	_term_label.text = "Term"
	_term_label.add_theme_font_size_override("font_size", 20)
	_term_label.add_theme_color_override("font_color", Color(0.96, 0.85, 0.48))
	if title_font:
		_term_label.add_theme_font_override("font", title_font)
	elif font:
		_term_label.add_theme_font_override("font", font)
	title_col.add_child(_term_label)

	var top_close = Button.new()
	top_close.text = "X"
	top_close.custom_minimum_size = Vector2(28, 28)
	top_close.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top_close.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if font:
		top_close.add_theme_font_override("font", font)
	top_close.add_theme_font_size_override("font_size", 12)
	var tc_style = StyleBoxFlat.new()
	tc_style.bg_color = Color(0.18, 0.11, 0.15, 0.95)
	tc_style.border_color = Color(0.75, 0.34, 0.42, 0.8)
	tc_style.set_border_width_all(1)
	tc_style.set_corner_radius_all(6)
	top_close.add_theme_stylebox_override("normal", tc_style)
	var tc_hover = tc_style.duplicate()
	tc_hover.bg_color = Color(0.3, 0.15, 0.2, 1.0)
	top_close.add_theme_stylebox_override("hover", tc_hover)
	top_close.add_theme_color_override("font_color", Color(0.96, 0.75, 0.78))
	top_close.pressed.connect(queue_free)
	header.add_child(top_close)

	# ── Body Content ──
	var body_margin = MarginContainer.new()
	body_margin.add_theme_constant_override("margin_left", 20)
	body_margin.add_theme_constant_override("margin_right", 20)
	body_margin.add_theme_constant_override("margin_top", 16)
	body_margin.add_theme_constant_override("margin_bottom", 18)
	root_vbox.add_child(body_margin)

	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	body_margin.add_child(vbox)

	# ── Definition well ──
	var def_well = PanelContainer.new()
	var dw_style = StyleBoxFlat.new()
	dw_style.bg_color = Color(0.04, 0.05, 0.1, 0.9)
	dw_style.border_color = Color(0.18, 0.24, 0.38, 0.7)
	dw_style.set_border_width_all(1)
	dw_style.set_corner_radius_all(8)
	dw_style.set_content_margin_all(12)
	def_well.add_theme_stylebox_override("panel", dw_style)
	vbox.add_child(def_well)

	_definition_label = RichTextLabel.new()
	_definition_label.bbcode_enabled = true
	_definition_label.fit_content = true
	_definition_label.scroll_active = false
	_definition_label.custom_minimum_size = Vector2(390, 56)
	_definition_label.add_theme_font_size_override("normal_font_size", 14)
	_definition_label.add_theme_color_override("default_color", Color(0.84, 0.88, 0.96))
	if font:
		_definition_label.add_theme_font_override("normal_font", font)
	def_well.add_child(_definition_label)

	# ── Source badge ──
	_source_box = PanelContainer.new()
	_source_box.visible = false
	var sb_style = StyleBoxFlat.new()
	sb_style.bg_color = Color(0.08, 0.12, 0.22, 0.9)
	sb_style.border_color = Color(0.28, 0.42, 0.68, 0.6)
	sb_style.set_border_width_all(1)
	sb_style.set_corner_radius_all(6)
	sb_style.content_margin_left = 10
	sb_style.content_margin_right = 10
	sb_style.content_margin_top = 6
	sb_style.content_margin_bottom = 6
	_source_box.add_theme_stylebox_override("panel", sb_style)
	vbox.add_child(_source_box)

	var source_hbox = HBoxContainer.new()
	source_hbox.add_theme_constant_override("separation", 8)
	_source_box.add_child(source_hbox)

	_source_label = Label.new()
	_source_label.text = ""
	_source_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_source_label.add_theme_font_size_override("font_size", 11)
	_source_label.add_theme_color_override("font_color", Color(0.68, 0.80, 0.98, 0.95))
	_source_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if font:
		_source_label.add_theme_font_override("font", font)
	source_hbox.add_child(_source_label)

	_source_btn = Button.new()
	_source_btn.text = "📖 Open"
	_source_btn.visible = false
	_source_btn.custom_minimum_size = Vector2(76, 24)
	_source_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_source_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_source_btn.add_theme_font_size_override("font_size", 11)
	if font:
		_source_btn.add_theme_font_override("font", font)
	var src_btn_style = StyleBoxFlat.new()
	src_btn_style.bg_color = Color(0.14, 0.22, 0.36, 1.0)
	src_btn_style.border_color = Color(0.45, 0.68, 0.98, 0.9)
	src_btn_style.set_border_width_all(1)
	src_btn_style.set_corner_radius_all(5)
	src_btn_style.set_content_margin_all(4)
	_source_btn.add_theme_stylebox_override("normal", src_btn_style)
	_source_btn.add_theme_color_override("font_color", Color(0.86, 0.94, 1.0))
	_source_btn.pressed.connect(func():
		if not _current_source_url.is_empty():
			OS.shell_open(_current_source_url)
	)
	source_hbox.add_child(_source_btn)

	# ── Close button ──
	var close_btn = Button.new()
	close_btn.text = "Got it  [ESC]"
	close_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	close_btn.add_theme_font_size_override("font_size", 13)
	if font:
		close_btn.add_theme_font_override("font", font)
	var btn_style = StyleBoxFlat.new()
	btn_style.bg_color = Color(0.12, 0.17, 0.28, 1.0)
	btn_style.border_color = Color(0.36, 0.54, 0.85, 0.85)
	btn_style.set_border_width_all(1)
	btn_style.set_corner_radius_all(6)
	btn_style.set_content_margin_all(8)
	close_btn.add_theme_stylebox_override("normal", btn_style)
	var btn_hover = btn_style.duplicate()
	btn_hover.bg_color = Color(0.18, 0.25, 0.4, 1.0)
	btn_hover.border_color = Color(0.52, 0.74, 1.0, 1.0)
	close_btn.add_theme_stylebox_override("hover", btn_hover)
	close_btn.add_theme_color_override("font_color", Color(0.88, 0.94, 1.0))
	close_btn.pressed.connect(queue_free)
	vbox.add_child(close_btn)

	# ── Pop-in animation ──
	_panel.modulate.a = 0.0
	_panel.scale = Vector2(0.93, 0.93)
	var tw = create_tween().set_parallel(true)
	tw.tween_property(_panel, "modulate:a", 1.0, 0.16)
	tw.tween_property(_panel, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func show_definition(term: String) -> void:
	_term_label.text = term.capitalize()
	var definition = GlossaryData.get_definition(term)
	_definition_label.text = "[color=#d6dff0]" + definition + "[/color]"
	var source = GlossaryData.get_source(term)
	_current_source_url = ""
	if source != "":
		var rx := RegEx.new()
		if rx.compile("https?://[^\\s\\|\\)\\]]+") == OK:
			var m := rx.search(source)
			if m:
				_current_source_url = m.get_string()
		_source_label.text = "📖 Source: " + source
		_source_box.visible = true
		if _source_btn:
			_source_btn.visible = not _current_source_url.is_empty()
	else:
		_source_label.text = ""
		_source_box.visible = false
		if _source_btn:
			_source_btn.visible = false


func _input(event):
	# Block ALL input while popup is open to prevent dialogue from advancing
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_ESCAPE:
			queue_free()
		get_viewport().set_input_as_handled()
