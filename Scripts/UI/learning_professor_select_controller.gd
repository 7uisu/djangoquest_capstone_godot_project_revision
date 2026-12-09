# learning_professor_select_controller.gd — Professor Selection UI Controller
# Manages the professor selection interface for learning mode
extends Control

signal professor_selected(professor_name: String)
signal back_pressed

@onready var markup_button: Button = $CenterContainer/VBoxContainer/ProfessorGrid/MarkupButton
@onready var syntax_button: Button = $CenterContainer/VBoxContainer/ProfessorGrid/SyntaxButton
@onready var view_button: Button = $CenterContainer/VBoxContainer/ProfessorGrid/ViewButton
@onready var query_button: Button = $CenterContainer/VBoxContainer/ProfessorGrid/QueryButton
@onready var auth_button: Button = $CenterContainer/VBoxContainer/ProfessorGrid/AuthButton
@onready var token_button: Button = $CenterContainer/VBoxContainer/ProfessorGrid/TokenButton
@onready var rest_button: Button = $CenterContainer/VBoxContainer/ProfessorGrid/RESTButton
@onready var back_button: Button = $CenterContainer/VBoxContainer/ButtonContainer/BackButton

@onready var character_data = get_node("/root/CharacterData")

const PROFESSOR_NOTES_PATH = "res://Data/professor_notes_slides.json"
const GLOSSARY_POPUP_SCENE = preload("res://Scenes/UI/glossary_popup.tscn")

var shs_button: Button = null
var spaghetti_button: Button = null
var sis_overlay: Control
var sis_panel: PanelContainer
var sis_label: RichTextLabel
var _notes_overlay: CanvasLayer = null
var _glossary_overlay: CanvasLayer = null

func _ready():
	# Add 00a (SHS Prof) & 00b (Spaghetti Guy) to ProfessorGrid -> clean 3x3 grid
	_create_ch1_learning_buttons()

	# Connect button signals
	markup_button.pressed.connect(_on_markup_pressed)
	syntax_button.pressed.connect(_on_syntax_pressed)
	view_button.pressed.connect(_on_view_pressed)
	query_button.pressed.connect(_on_query_pressed)
	auth_button.pressed.connect(_on_auth_pressed)
	token_button.pressed.connect(_on_token_pressed)
	rest_button.pressed.connect(_on_rest_pressed)
	back_button.pressed.connect(_on_back_pressed)
	
	# Update button states based on progress
	_update_button_states()
	
	# ─── Programmatically Add SIS, Study Notes & Glossary Buttons ─────
	var pixel_font = preload("res://Textures/Fonts/Pixelify_Sans/PixelifySans-VariableFont_wght.ttf")
	var btn_container = $CenterContainer/VBoxContainer/ButtonContainer
	if btn_container:
		var notes_btn = _make_footer_btn("📖 Study Notes", Color(0.12, 0.28, 0.34, 0.96), Color(0.32, 0.72, 0.85, 0.9), pixel_font)
		notes_btn.pressed.connect(_open_study_notes)
		btn_container.add_child(notes_btn)

		var glossary_btn = _make_footer_btn("📚 Glossary", Color(0.22, 0.18, 0.36, 0.96), Color(0.58, 0.48, 0.92, 0.9), pixel_font)
		glossary_btn.pressed.connect(_open_glossary_browser)
		btn_container.add_child(glossary_btn)

	var sis_btn = Button.new()
	sis_btn.text = "🎓 View SIS Grades"
	sis_btn.custom_minimum_size = Vector2(180, 40)
	sis_btn.add_theme_font_override("font", pixel_font)
	sis_btn.add_theme_font_size_override("font_size", 15)
	var sis_normal = StyleBoxFlat.new()
	sis_normal.bg_color = Color(0.14, 0.28, 0.56, 0.96)
	sis_normal.border_color = Color(0.42, 0.62, 0.95, 0.9)
	sis_normal.set_border_width_all(2)
	sis_normal.set_corner_radius_all(8)
	var sis_hover = sis_normal.duplicate()
	sis_hover.bg_color = Color(0.2, 0.38, 0.72, 1.0)
	sis_hover.border_color = Color(0.62, 0.78, 1.0, 1.0)
	var sis_pressed = sis_normal.duplicate()
	sis_pressed.bg_color = Color(0.1, 0.2, 0.42, 1.0)
	sis_btn.add_theme_stylebox_override("normal", sis_normal)
	sis_btn.add_theme_stylebox_override("hover", sis_hover)
	sis_btn.add_theme_stylebox_override("pressed", sis_pressed)
	sis_btn.add_theme_color_override("font_color", Color(0.95, 0.98, 1.0))
	if btn_container:
		btn_container.add_child(sis_btn)
	sis_btn.pressed.connect(_on_sis_pressed)
	
	sis_overlay = Control.new()
	sis_overlay.visible = false
	sis_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sis_overlay.mouse_filter = Control.MOUSE_FILTER_STOP

	var dimmer = ColorRect.new()
	dimmer.color = Color(0.0, 0.0, 0.0, 0.58)
	dimmer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sis_overlay.add_child(dimmer)

	var center = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sis_overlay.add_child(center)

	sis_panel = PanelContainer.new()
	sis_panel.custom_minimum_size = Vector2(640, 460)
	
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.075, 0.095, 0.135, 0.98)
	style.border_color = Color(0.28, 0.38, 0.55, 0.9)
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(18)
	sis_panel.add_theme_stylebox_override("panel", style)
	
	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	sis_panel.add_child(vbox)
	
	var header = HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	vbox.add_child(header)

	var title_box = VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.add_theme_constant_override("separation", 2)
	header.add_child(title_box)

	var title = Label.new()
	title.text = "Learning Mode Transcript"
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color(0.92, 0.95, 1.0))
	title_box.add_child(title)

	var subtitle = Label.new()
	subtitle.text = "Best grades recorded from professor practice sessions"
	subtitle.add_theme_font_size_override("font_size", 12)
	subtitle.add_theme_color_override("font_color", Color(0.58, 0.64, 0.74))
	title_box.add_child(subtitle)

	var close_btn = Button.new()
	close_btn.text = "Close"
	close_btn.custom_minimum_size = Vector2(86, 34)
	close_btn.pressed.connect(func(): sis_overlay.visible = false)
	header.add_child(close_btn)
	
	var sep = HSeparator.new()
	vbox.add_child(sep)
	
	sis_label = RichTextLabel.new()
	sis_label.bbcode_enabled = true
	sis_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sis_label.fit_content = false
	sis_label.scroll_active = true
	sis_label.add_theme_font_size_override("normal_font_size", 14)
	vbox.add_child(sis_label)

	center.add_child(sis_panel)
	add_child(sis_overlay)

func _update_button_states():
	var cards := {
		"shs": {"btn": shs_button, "accent": Color("#facc15"), "label": "🏫  00a • SHS Professor\nPython History & Origins"},
		"spaghetti": {"btn": spaghetti_button, "accent": Color("#fb923c"), "label": "🍝  00b • Spaghetti Guy\nFirst Steps: print() & Vars"},
		"markup": {"btn": markup_button, "accent": Color("#e34c26"), "label": "🌐  01 • Prof. Markup\nHTML5, CSS3 & Web Basics"},
		"syntax": {"btn": syntax_button, "accent": Color("#3572a5"), "label": "🐍  02 • Prof. Syntax\nPython Logic & OOP"},
		"view": {"btn": view_button, "accent": Color("#10b981"), "label": "⚡  03 • Prof. View\nDjango Views, URLs & MVT"},
		"query": {"btn": query_button, "accent": Color("#f59e0b"), "label": "🗄️  04 • Prof. Query\nModels, Migrations & ORM"},
		"auth": {"btn": auth_button, "accent": Color("#8b5cf6"), "label": "🔐  05 • Prof. Auth\nUsers, Sessions & Permissions"},
		"token": {"btn": token_button, "accent": Color("#ec4899"), "label": "🛡️  06 • Prof. Token\nForms, CSRF & Validation"},
		"rest": {"btn": rest_button, "accent": Color("#06b6d4"), "label": "🔌  07 • Prof. REST\nAPIs, Serializers & JSON"},
	}
	var grades: Dictionary = character_data.learning_mode_grades if character_data else {}
	var completed_count := 0
	for prof_id in cards.keys():
		var info: Dictionary = cards[prof_id]
		var btn: Button = info["btn"]
		if not btn:
			continue
		var accent: Color = info["accent"]
		var is_done: bool = grades.has(prof_id)
		if is_done:
			completed_count += 1
			btn.text = "%s\n✓ Best: %.2f" % [info["label"], float(grades[prof_id])]
		else:
			btn.text = info["label"]

		var normal := StyleBoxFlat.new()
		normal.bg_color = Color(0.085, 0.125, 0.215, 0.96)
		normal.border_color = accent if is_done else accent.darkened(0.15)
		normal.set_border_width_all(2)
		normal.border_width_left = 5
		normal.set_corner_radius_all(8)
		normal.set_content_margin_all(10)

		var hover := normal.duplicate()
		hover.bg_color = Color(0.14, 0.2, 0.34, 0.98)
		hover.border_color = accent.lightened(0.25)

		btn.add_theme_stylebox_override("normal", normal)
		btn.add_theme_stylebox_override("hover", hover)

	var progress_badge := get_node_or_null("CenterContainer/VBoxContainer/HeaderBox/ProgressBadge") as Label
	if progress_badge:
		progress_badge.text = "%d / 7 Modules Completed" % completed_count

func _on_markup_pressed():
	professor_selected.emit("markup")

func _on_syntax_pressed():
	if not syntax_button.disabled:
		professor_selected.emit("syntax")

func _on_view_pressed():
	if not view_button.disabled:
		professor_selected.emit("view")

func _on_query_pressed():
	if not query_button.disabled:
		professor_selected.emit("query")

func _on_auth_pressed():
	if not auth_button.disabled:
		professor_selected.emit("auth")

func _on_token_pressed():
	if not token_button.disabled:
		professor_selected.emit("token")

func _on_rest_pressed():
	if not rest_button.disabled:
		professor_selected.emit("rest")

func _on_back_pressed():
	back_pressed.emit()

# ─── SIS LOGIC ──────────────────────────────────────────────────
func _on_sis_pressed():
	sis_overlay.visible = true
	_update_sis_display()

func _update_sis_display():
	if not character_data:
		sis_label.text = "No character data found."
		return
		
	var grades = character_data.learning_mode_grades
	if grades.is_empty():
		sis_label.text = "\n\n[center][color=#9aa4b8]No professor modules completed in Learning Mode yet.[/color]\n[color=#657086]Finish a practice professor to record your best grade here.[/color][/center]"
		return
		
	var text = "[color=#6b7890]PROFESSOR RECORDS[/color]\n\n"
	text += "[table=3]\n"
	text += "[cell][color=#8fa2c2][b]Module[/b][/color][/cell]"
	text += "[cell][color=#8fa2c2][b]Best Grade[/b][/color][/cell]"
	text += "[cell][color=#8fa2c2][b]Standing[/b][/color][/cell]\n"
	
	var total = 0.0
	var count = 0
	
	var name_map = {
		"markup": "Prof. Markup (HTML/CSS)",
		"syntax": "Prof. Syntax (Python OOP)",
		"view": "Prof. View (Django Views)",
		"query": "Prof. Query (DB Models)",
		"auth": "Prof. Auth (Security)",
		"token": "Prof. Token (Forms)",
		"rest": "Prof. REST (JSON API)"
	}
	
	for prof_id in grades:
		var raw = grades[prof_id]
		total += raw
		count += 1
		var prof_name = name_map[prof_id] if name_map.has(prof_id) else prof_id
		
		var grade_class = _get_grade_class(raw)
		text += "[cell][color=#e7ecf7]%s[/color][/cell]" % prof_name
		text += "[cell][color=%s][b]%.2f[/b][/color][/cell]" % [grade_class[1], raw]
		text += "[cell][color=%s]%s[/color][/cell]\n" % [grade_class[1], grade_class[0]]
		
	text += "[/table]\n\n"
	
	var gwa = total / float(count)
	var gwa_class = _get_grade_class(gwa)
	text += "[center][color=#8fa2c2]OVERALL LEARNING MODE GWA[/color]\n"
	text += "[font_size=30][color=%s][b]%.2f[/b][/color][/font_size]\n" % [gwa_class[1], gwa]
	text += "[color=%s]%s[/color][/center]" % [gwa_class[1], gwa_class[0]]
	
	sis_label.text = text

func _get_grade_class(raw: float) -> Array:
	if raw <= 1.25: return ["Excellent", "#4ade80"]
	if raw <= 1.75: return ["Very Good", "#a3e635"]
	if raw <= 2.25: return ["Good", "#facc15"]
	if raw <= 2.75: return ["Satisfactory", "#fb923c"]
	if raw <= 3.00: return ["Passing", "#f87171"]
	if raw <= 4.00: return ["Incomplete", "#a78bfa"]
	return ["Failed", "#ef4444"]


func _create_ch1_learning_buttons() -> void:
	var grid := get_node_or_null("CenterContainer/VBoxContainer/ProfessorGrid") as GridContainer
	if not grid:
		return
	var pixel_font = preload("res://Textures/Fonts/Pixelify_Sans/PixelifySans-VariableFont_wght.ttf")

	shs_button = Button.new()
	shs_button.name = "SHSButton"
	shs_button.custom_minimum_size = Vector2(260, 88)
	shs_button.add_theme_font_override("font", pixel_font)
	shs_button.add_theme_font_size_override("font_size", 14)
	shs_button.add_theme_color_override("font_color", Color(0.92, 0.95, 1.0))
	shs_button.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0))
	shs_button.pressed.connect(func(): professor_selected.emit("shs"))
	grid.add_child(shs_button)
	grid.move_child(shs_button, 0)

	spaghetti_button = Button.new()
	spaghetti_button.name = "SpaghettiButton"
	spaghetti_button.custom_minimum_size = Vector2(260, 88)
	spaghetti_button.add_theme_font_override("font", pixel_font)
	spaghetti_button.add_theme_font_size_override("font_size", 14)
	spaghetti_button.add_theme_color_override("font_color", Color(0.92, 0.95, 1.0))
	spaghetti_button.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0))
	spaghetti_button.pressed.connect(func(): professor_selected.emit("spaghetti"))
	grid.add_child(spaghetti_button)
	grid.move_child(spaghetti_button, 1)


func _make_footer_btn(label_text: String, bg: Color, border: Color, font: Font) -> Button:
	var btn := Button.new()
	btn.text = label_text
	btn.custom_minimum_size = Vector2(150, 40)
	btn.add_theme_font_override("font", font)
	btn.add_theme_font_size_override("font_size", 14)
	btn.add_theme_color_override("font_color", Color(0.95, 0.98, 1.0))
	var normal := StyleBoxFlat.new()
	normal.bg_color = bg
	normal.border_color = border
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(8)
	var hover := normal.duplicate()
	hover.bg_color = bg.lightened(0.14)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	return btn


func _load_notes_json() -> Dictionary:
	if not FileAccess.file_exists(PROFESSOR_NOTES_PATH):
		return {}
	var f := FileAccess.open(PROFESSOR_NOTES_PATH, FileAccess.READ)
	if not f:
		return {}
	var parsed = JSON.parse_string(f.get_as_text())
	return parsed if parsed is Dictionary else {}


func _open_study_notes() -> void:
	if _notes_overlay and is_instance_valid(_notes_overlay):
		_notes_overlay.queue_free()
		_notes_overlay = null

	var notes_data := _load_notes_json()
	var decks: Array = [
		{
			"title": "00a • SHS Professor — Python History",
			"preview": "Guido van Rossum, Monty Python origin, readability, Python 3, and modern uses.",
			"slides": [
				{"title": "Python's Creator", "body": "Python was created by Guido van Rossum in 1989.\n\n• Influenced by the ABC language.\n• Designed for readability and clean structure."},
				{"title": "Why the Name Python?", "body": "Named after the British comedy show 'Monty Python's Flying Circus', not the snake!"},
				{"title": "Python Today", "body": "Python 3.0 released in 2008. Used by NASA, Google, Netflix, and powers the Django web framework."}
			]
		},
		{"title": "01 • Prof. Markup — HTML, CSS & Layout", "preview": "HTML structure, CSS styling, Box Model, and Flexbox.", "slides": notes_data.get("markup", [])},
		{"title": "02 • Prof. Syntax — Python Core & OOP", "preview": "Data types, loops, classes, constructors, and HTTP.", "slides": notes_data.get("syntax", [])},
		{"title": "03 • Prof. View — Django Setup, Views & Templates", "preview": "Virtualenv, manage.py, URLs, views, templates, static files.", "slides": notes_data.get("view", [])},
		{"title": "04 • Prof. Query — Models, ORM & Relationships", "preview": "Models, migrations, ForeignKey, ManyToMany, ORM queries.", "slides": notes_data.get("query", [])},
		{"title": "05 • Prof. Auth — Users, Sessions & Permissions", "preview": "Authentication, login_required, AbstractUser, hashing.", "slides": notes_data.get("auth", [])},
		{"title": "06 • Prof. Token — Forms, Validation & CSRF", "preview": "HTML forms, Django forms, clean(), CSRF tokens, messages.", "slides": notes_data.get("token", [])},
		{"title": "07 • Prof. REST — APIs, Serializers & JSON", "preview": "DRF serializers, APIView, ViewSets, status codes, tokens.", "slides": notes_data.get("rest", [])},
	]

	var pixel_font = preload("res://Textures/Fonts/Pixelify_Sans/PixelifySans-VariableFont_wght.ttf")
	_notes_overlay = CanvasLayer.new()
	_notes_overlay.layer = 70
	add_child(_notes_overlay)

	var backdrop := ColorRect.new()
	backdrop.color = Color(0, 0, 0, 0.65)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_notes_overlay.add_child(backdrop)

	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.offset_left = -350
	panel.offset_right = 350
	panel.offset_top = -235
	panel.offset_bottom = 235
	var p_style := StyleBoxFlat.new()
	p_style.bg_color = Color(0.055, 0.08, 0.145, 0.98)
	p_style.border_color = Color(0.32, 0.72, 0.85, 0.92)
	p_style.set_border_width_all(2)
	p_style.set_corner_radius_all(12)
	p_style.set_content_margin_all(18)
	panel.add_theme_stylebox_override("panel", p_style)
	_notes_overlay.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)

	var header := HBoxContainer.new()
	vbox.add_child(header)
	var title := Label.new()
	title.text = "📖  Study Notes (All Modules)"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_override("font", pixel_font)
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color(0.86, 0.95, 1.0))
	header.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "✕"
	close_btn.custom_minimum_size = Vector2(34, 32)
	close_btn.pressed.connect(func():
		_notes_overlay.queue_free()
		_notes_overlay = null
	)
	header.add_child(close_btn)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(scroll)

	var list_box := VBoxContainer.new()
	list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_box.add_theme_constant_override("separation", 8)
	scroll.add_child(list_box)

	for deck in decks:
		var slides: Array = deck.get("slides", [])
		var btn := Button.new()
		btn.text = "%s  (%d slides)\n%s" % [deck["title"], slides.size(), deck["preview"]]
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.custom_minimum_size = Vector2(0, 56)
		btn.add_theme_font_override("font", pixel_font)
		btn.add_theme_font_size_override("font_size", 13)
		btn.add_theme_color_override("font_color", Color(0.92, 0.96, 1.0))
		var b_style := StyleBoxFlat.new()
		b_style.bg_color = Color(0.1, 0.15, 0.25, 0.96)
		b_style.border_color = Color(0.3, 0.52, 0.82, 0.85)
		b_style.set_border_width_all(1)
		b_style.set_corner_radius_all(8)
		b_style.set_content_margin_all(10)
		var b_hover := b_style.duplicate()
		b_hover.bg_color = Color(0.16, 0.24, 0.4, 1.0)
		btn.add_theme_stylebox_override("normal", b_style)
		btn.add_theme_stylebox_override("hover", b_hover)
		btn.pressed.connect(func(): _open_note_slide_viewer(deck))
		list_box.add_child(btn)


func _open_note_slide_viewer(deck: Dictionary) -> void:
	var slides: Array = deck.get("slides", [])
	if slides.is_empty():
		return
	var pixel_font = preload("res://Textures/Fonts/Pixelify_Sans/PixelifySans-VariableFont_wght.ttf")

	var viewer := CanvasLayer.new()
	viewer.layer = 75
	add_child(viewer)

	var backdrop := ColorRect.new()
	backdrop.color = Color(0, 0, 0, 0.7)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	viewer.add_child(backdrop)

	var card := PanelContainer.new()
	card.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	card.offset_left = -350
	card.offset_right = 350
	card.offset_top = -222
	card.offset_bottom = 222
	var c_style := StyleBoxFlat.new()
	c_style.bg_color = Color(0.055, 0.08, 0.145, 0.98)
	c_style.border_color = Color(0.36, 0.62, 0.95, 0.95)
	c_style.set_border_width_all(2)
	c_style.set_corner_radius_all(12)
	c_style.set_content_margin_all(18)
	card.add_theme_stylebox_override("panel", c_style)
	viewer.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	card.add_child(vbox)

	var header := HBoxContainer.new()
	vbox.add_child(header)
	var d_title := Label.new()
	d_title.text = str(deck.get("title", "Notes"))
	d_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	d_title.add_theme_font_override("font", pixel_font)
	d_title.add_theme_font_size_override("font_size", 17)
	d_title.add_theme_color_override("font_color", Color(0.86, 0.93, 1.0))
	header.add_child(d_title)

	var counter := Label.new()
	counter.add_theme_font_override("font", pixel_font)
	counter.add_theme_font_size_override("font_size", 13)
	counter.add_theme_color_override("font_color", Color(0.6, 0.78, 1.0))
	header.add_child(counter)

	var close_btn := Button.new()
	close_btn.text = "✕"
	close_btn.custom_minimum_size = Vector2(32, 30)
	close_btn.pressed.connect(func(): viewer.queue_free())
	header.add_child(close_btn)

	var prog := ProgressBar.new()
	prog.custom_minimum_size = Vector2(0, 6)
	prog.show_percentage = false
	prog.max_value = maxf(1.0, float(slides.size()))
	vbox.add_child(prog)

	var well := PanelContainer.new()
	well.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var w_style := StyleBoxFlat.new()
	w_style.bg_color = Color(0.08, 0.115, 0.2, 0.96)
	w_style.border_color = Color(0.24, 0.36, 0.58, 0.8)
	w_style.set_border_width_all(1)
	w_style.set_corner_radius_all(8)
	w_style.set_content_margin_all(14)
	well.add_theme_stylebox_override("panel", w_style)
	vbox.add_child(well)

	var well_vbox := VBoxContainer.new()
	well_vbox.add_theme_constant_override("separation", 8)
	well.add_child(well_vbox)

	var slide_title := Label.new()
	slide_title.add_theme_font_override("font", pixel_font)
	slide_title.add_theme_font_size_override("font_size", 18)
	slide_title.add_theme_color_override("font_color", Color(0.98, 0.85, 0.45))
	well_vbox.add_child(slide_title)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	well_vbox.add_child(scroll)

	var body_rtl := RichTextLabel.new()
	body_rtl.bbcode_enabled = true
	body_rtl.fit_content = true
	body_rtl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_rtl.meta_underlined = true
	body_rtl.add_theme_font_override("normal_font", pixel_font)
	body_rtl.add_theme_font_size_override("normal_font_size", 14)
	body_rtl.meta_clicked.connect(func(meta):
		var pop := GLOSSARY_POPUP_SCENE.instantiate()
		viewer.add_child(pop)
		if pop.has_method("show_term"):
			pop.show_term(str(meta))
	)
	scroll.add_child(body_rtl)

	var nav := HBoxContainer.new()
	nav.alignment = BoxContainer.ALIGNMENT_CENTER
	nav.add_theme_constant_override("separation", 16)
	vbox.add_child(nav)

	var prev_btn := Button.new()
	prev_btn.text = "← Previous"
	prev_btn.custom_minimum_size = Vector2(120, 34)
	nav.add_child(prev_btn)

	var next_btn := Button.new()
	next_btn.text = "Next →"
	next_btn.custom_minimum_size = Vector2(120, 34)
	nav.add_child(next_btn)

	var idx := [0]
	var render_slide := func():
		var s: Dictionary = slides[idx[0]]
		slide_title.text = str(s.get("title", ""))
		counter.text = " %d / %d " % [idx[0] + 1, slides.size()]
		prog.value = float(idx[0] + 1)
		prev_btn.disabled = idx[0] == 0
		next_btn.disabled = idx[0] >= slides.size() - 1
		if s.has("body"):
			body_rtl.text = GlossaryData.auto_link(str(s.get("body", "")))
		else:
			var lines: Array[String] = []
			var sub := str(s.get("subtitle", "")).strip_edges()
			if not sub.is_empty():
				lines.append("[color=#9fb3d9]" + sub + "[/color]\n")
			for b in s.get("bullets", []):
				lines.append("[color=#7dacf0]  ●[/color]  " + GlossaryData.auto_link(str(b)))
			var code := str(s.get("code", "")).strip_edges()
			if not code.is_empty():
				lines.append("\n[color=#9fd18b]Code:[/color]\n[code]" + code + "[/code]")
			body_rtl.text = "\n".join(lines)

	prev_btn.pressed.connect(func():
		if idx[0] > 0:
			idx[0] -= 1
			render_slide.call()
	)
	next_btn.pressed.connect(func():
		if idx[0] < slides.size() - 1:
			idx[0] += 1
			render_slide.call()
	)
	render_slide.call()


func _open_glossary_browser() -> void:
	if _glossary_overlay and is_instance_valid(_glossary_overlay):
		_glossary_overlay.queue_free()
		_glossary_overlay = null

	var pixel_font = preload("res://Textures/Fonts/Pixelify_Sans/PixelifySans-VariableFont_wght.ttf")
	_glossary_overlay = CanvasLayer.new()
	_glossary_overlay.layer = 70
	add_child(_glossary_overlay)

	var backdrop := ColorRect.new()
	backdrop.color = Color(0, 0, 0, 0.65)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_glossary_overlay.add_child(backdrop)

	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.offset_left = -350
	panel.offset_right = 350
	panel.offset_top = -235
	panel.offset_bottom = 235
	var p_style := StyleBoxFlat.new()
	p_style.bg_color = Color(0.055, 0.08, 0.145, 0.98)
	p_style.border_color = Color(0.58, 0.48, 0.92, 0.92)
	p_style.set_border_width_all(2)
	p_style.set_corner_radius_all(12)
	p_style.set_content_margin_all(18)
	panel.add_theme_stylebox_override("panel", p_style)
	_glossary_overlay.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)

	var header := HBoxContainer.new()
	vbox.add_child(header)
	var title := Label.new()
	title.text = "📚  DjangoQuest Glossary"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_override("font", pixel_font)
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color(0.9, 0.88, 1.0))
	header.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "✕"
	close_btn.custom_minimum_size = Vector2(34, 32)
	close_btn.pressed.connect(func():
		_glossary_overlay.queue_free()
		_glossary_overlay = null
	)
	header.add_child(close_btn)

	var search := LineEdit.new()
	search.placeholder_text = "Search terms (e.g. ORM, CSRF, ViewSet, Model)..."
	search.add_theme_font_override("font", pixel_font)
	search.add_theme_font_size_override("font_size", 13)
	vbox.add_child(search)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(scroll)

	var rtl := RichTextLabel.new()
	rtl.bbcode_enabled = true
	rtl.fit_content = true
	rtl.selection_enabled = true
	rtl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rtl.add_theme_font_override("normal_font", pixel_font)
	rtl.add_theme_font_override("bold_font", pixel_font)
	rtl.add_theme_font_override("italics_font", pixel_font)
	rtl.add_theme_font_size_override("normal_font_size", 13)
	rtl.add_theme_constant_override("line_separation", 4)
	rtl.meta_clicked.connect(func(meta):
		var url := str(meta)
		if url.begins_with("http"):
			OS.shell_open(url)
	)
	scroll.add_child(rtl)

	var keys := GlossaryData.TERMS.keys()
	keys.sort()

	var url_rx := RegEx.new()
	url_rx.compile("(https?://[^\\s\\|\\)\\]]+)")

	var populate := func(q: String):
		var query := q.to_lower().strip_edges()
		var bb := ""
		for k in keys:
			var entry: Dictionary = GlossaryData.TERMS[k]
			var defn := str(entry.get("def", entry.get("definition", "")))
			var src := str(entry.get("src", entry.get("source", ""))).strip_edges()
			if not query.is_empty() and not k.contains(query) and not defn.to_lower().contains(query):
				continue
			var src_bb := ""
			if not src.is_empty():
				var formatted_src := url_rx.sub(src, "[url=$1][color=#79c0ff][u]$1[/u][/color][/url]", true)
				src_bb = "\n[font_size=11][color=#8b9ec2]📖 Source: %s[/color][/font_size]" % formatted_src
			bb += "[font_size=15][color=#f0c674][b]%s[/b][/color][/font_size]\n[font_size=13][color=#dce6f7]%s[/color][/font_size]%s\n\n" % [
				k.capitalize(), defn, src_bb
			]
		if bb.is_empty():
			bb = "[color=#7b8ba6]No matching glossary terms found.[/color]"
		rtl.text = bb

	search.text_changed.connect(populate)
	populate.call("")
