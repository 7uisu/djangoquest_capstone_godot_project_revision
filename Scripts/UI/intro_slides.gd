# intro_slides.gd — Visual novel intro with gender-specific slides + narration
# After all slides, plays bus transition (right-to-left) then loads school map.
extends Control

@onready var character_data = get_node("/root/CharacterData")
@onready var background_image: TextureRect = $BackgroundImage
@onready var slide_label: Label = $SlideIndicator
@onready var narration_panel: PanelContainer = $NarrationPanel
@onready var narration_text: RichTextLabel = $NarrationPanel/MarginContainer/VBoxContainer/NarrationText
@onready var continue_indicator: Label = $NarrationPanel/MarginContainer/VBoxContainer/ContinueIndicator

# Typewriter
@export var chars_per_second: float = 40.0
var _type_tween: Tween = null
var _indicator_tween: Tween = null
var is_typing: bool = false

# Slide data — loading actual introduction backgrounds and text
var male_slides: Array = [
	{ "image": "res://Textures/Introduction Cutscenes/INTRO1.png", "text": "In the bustling city, a young student named Mateo prepares for a new school year..." },
	{ "image": "res://Textures/Introduction Cutscenes/INTRO2BOY.png", "text": "He's heard rumors about a special class that teaches web development with Django." },
	{ "image": "res://Textures/Introduction Cutscenes/INTRO3BOY.png", "text": "Excited and curious, Mateo packs his bag and gets ready for the journey." },
	{ "image": "res://Textures/Introduction Cutscenes/INTRO4.png", "text": "The school is on the other side of town - a long bus ride away." },
	{ "image": "res://Textures/Introduction Cutscenes/INTRO5BOY.png", "text": "As the cityscape passes by, Mateo imagines the projects he'll build." },
	{ "image": "res://Textures/Introduction Cutscenes/INTRO6.png", "text": "The bus slows down... his new school comes into view." },
	{ "image": "res://Textures/Introduction Cutscenes/INTRO7.png", "text": "Taking a deep breath, Mateo prepares to step into a new chapter of his life." },
	{ "image": "res://Textures/Introduction Cutscenes/INTRO8BOY.png", "text": "The hallway seems larger, buzzing with students eager to learn." },
	{ "image": "res://Textures/Introduction Cutscenes/INTRO9BOY.png", "text": "He finds his classroom, spotting a familiar face among the crowd." },
	{ "image": "res://Textures/Introduction Cutscenes/INTRO10BOY.png", "text": "This is it - the beginning of his Django Quest!" },
]

var female_slides: Array = [
	{ "image": "res://Textures/Introduction Cutscenes/INTRO1.png", "text": "In the bustling city, a young student named Solmi prepares for a new school year..." },
	{ "image": "res://Textures/Introduction Cutscenes/INTRO2GIRL.png", "text": "She's heard rumors about a special class that teaches web development with Django." },
	{ "image": "res://Textures/Introduction Cutscenes/INTRO3GIRL.png", "text": "Excited and curious, Solmi packs her bag and gets ready for the journey." },
	{ "image": "res://Textures/Introduction Cutscenes/INTRO4.png", "text": "The school is on the other side of town - a long bus ride away." },
	{ "image": "res://Textures/Introduction Cutscenes/INTRO5GIRL.png", "text": "As the cityscape passes by, Solmi imagines the projects she'll build." },
	{ "image": "res://Textures/Introduction Cutscenes/INTRO6.png", "text": "The bus slows down... her new school comes into view." },
	{ "image": "res://Textures/Introduction Cutscenes/INTRO7.png", "text": "Taking a deep breath, Solmi prepares to step into a new chapter of her life." },
	{ "image": "res://Textures/Introduction Cutscenes/INTRO8GIRL.png", "text": "The hallway seems larger, buzzing with students eager to learn." },
	{ "image": "res://Textures/Introduction Cutscenes/INTRO9GIRL.png", "text": "She finds her classroom, spotting a familiar face among the crowd." },
	{ "image": "res://Textures/Introduction Cutscenes/INTRO10GIRL.png", "text": "This is it - the beginning of her Django Quest!" },
]

var current_slides: Array = []
var current_slide_index: int = -1
var is_active: bool = false
var _bg_fader: TextureRect = null

func _ready():
	# Pick slides based on gender
	if character_data.selected_gender == "female":
		current_slides = female_slides
	else:
		current_slides = male_slides

	# Create a fader node for smooth crossfades
	if background_image:
		_bg_fader = background_image.duplicate()
		_bg_fader.name = "BackgroundFader"
		_bg_fader.modulate.a = 0.0
		background_image.get_parent().add_child(_bg_fader)
		background_image.get_parent().move_child(_bg_fader, background_image.get_index() + 1)

	continue_indicator.visible = false
	if narration_panel:
		narration_panel.visible = false
	if slide_label:
		slide_label.visible = false

	# Preload textures asynchronously on background threads with loading UI
	await _preload_slides_async()

	if narration_panel:
		narration_panel.visible = true
	if slide_label:
		slide_label.visible = true
	_start_indicator_blink()
	_advance()


func _preload_slides_async() -> void:
	var pixel_font = preload("res://Textures/Fonts/Pixelify_Sans/PixelifySans-VariableFont_wght.ttf")

	var loading_layer := CanvasLayer.new()
	loading_layer.layer = 80
	loading_layer.name = "IntroLoadingOverlay"
	add_child(loading_layer)

	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.045, 0.08, 1.0)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	loading_layer.add_child(bg)

	var card := PanelContainer.new()
	card.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	card.offset_left = -210
	card.offset_right = 210
	card.offset_top = -65
	card.offset_bottom = 65
	var card_style := StyleBoxFlat.new()
	card_style.bg_color = Color(0.06, 0.09, 0.16, 0.98)
	card_style.border_color = Color(0.36, 0.58, 0.94, 0.9)
	card_style.set_border_width_all(2)
	card_style.set_corner_radius_all(12)
	card_style.set_content_margin_all(18)
	card.add_theme_stylebox_override("panel", card_style)
	loading_layer.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	card.add_child(vbox)

	var lbl := Label.new()
	lbl.text = "Loading story..."
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_override("font", pixel_font)
	lbl.add_theme_font_size_override("font_size", 16)
	lbl.add_theme_color_override("font_color", Color(0.88, 0.94, 1.0))
	vbox.add_child(lbl)

	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(0, 14)
	bar.max_value = 100.0
	bar.value = 0.0
	bar.show_percentage = false
	var bar_bg := StyleBoxFlat.new()
	bar_bg.bg_color = Color(0.1, 0.14, 0.24, 1.0)
	bar_bg.set_corner_radius_all(6)
	var bar_fill := StyleBoxFlat.new()
	bar_fill.bg_color = Color(0.38, 0.68, 1.0, 1.0)
	bar_fill.set_corner_radius_all(6)
	bar.add_theme_stylebox_override("background", bar_bg)
	bar.add_theme_stylebox_override("fill", bar_fill)
	vbox.add_child(bar)

	# Queue threaded loads
	var pending: Array = []
	for slide in current_slides:
		if slide.has("image"):
			var path: String = slide["image"]
			if ResourceLoader.exists(path):
				var err := ResourceLoader.load_threaded_request(path, "Texture2D")
				if err == OK:
					pending.append({"slide": slide, "path": path})
				else:
					slide["loaded_texture"] = _load_slide_texture(path)

	var total := maxf(1.0, float(pending.size()))
	var loaded_count := 0
	for item in pending:
		var path: String = item["path"]
		var slide: Dictionary = item["slide"]
		while true:
			var status := ResourceLoader.load_threaded_get_status(path)
			if status == ResourceLoader.THREAD_LOAD_LOADED:
				var res = ResourceLoader.load_threaded_get(path)
				if res is Texture2D:
					slide["loaded_texture"] = res
				break
			elif status == ResourceLoader.THREAD_LOAD_FAILED or status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
				slide["loaded_texture"] = _load_slide_texture(path)
				break
			await get_tree().process_frame
		loaded_count += 1
		bar.value = (float(loaded_count) / total) * 100.0
		lbl.text = "Loading story... (%d / %d)" % [loaded_count, int(total)]
		await get_tree().process_frame

	var tw := loading_layer.create_tween()
	tw.tween_property(bg, "modulate:a", 0.0, 0.25)
	tw.parallel().tween_property(card, "modulate:a", 0.0, 0.25)
	await tw.finished
	loading_layer.queue_free()

func _input(event):
	if not is_active:
		return

	if event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
		if is_typing:
			_skip_typing()
		else:
			_advance()
		get_viewport().set_input_as_handled()

func _advance():
	current_slide_index += 1

	if current_slide_index >= current_slides.size():
		# All slides done — transition to school via bus
		_start_bus_transition()
		return

	is_active = true
	var slide = current_slides[current_slide_index]

	# Update slide indicator
	slide_label.text = str(current_slide_index + 1) + " / " + str(current_slides.size())

	# Update background image with crossfade
	if background_image and slide.has("image"):
		var tex = slide.get("loaded_texture", null)
		if not tex: # Fallback just in case
			tex = _load_slide_texture(slide["image"])
			slide["loaded_texture"] = tex
			
		if tex and background_image.texture != tex:
			if background_image.texture != null and _bg_fader != null:
				# Crossfade
				_bg_fader.texture = background_image.texture
				_bg_fader.modulate.a = 1.0
				background_image.texture = tex
				
				var tw = create_tween()
				tw.tween_property(_bg_fader, "modulate:a", 0.0, 0.4)
			else:
				# First image, just snap
				background_image.texture = tex
			
	var color_rect = $BackgroundColor
	if color_rect:
		color_rect.visible = background_image.texture == null

	# Typewriter narration
	continue_indicator.visible = false
	_type_text(slide["text"])

func _type_text(text: String):
	is_typing = true
	narration_text.text = text
	narration_text.visible_ratio = 0.0

	if _type_tween and _type_tween.is_valid():
		_type_tween.kill()

	var duration = text.length() / chars_per_second
	_type_tween = create_tween()
	_type_tween.tween_property(narration_text, "visible_ratio", 1.0, duration)
	_type_tween.tween_callback(_on_typing_finished)

func _skip_typing():
	if _type_tween and _type_tween.is_valid():
		_type_tween.kill()
	narration_text.visible_ratio = 1.0
	_on_typing_finished()

func _on_typing_finished():
	is_typing = false
	continue_indicator.visible = true

func _start_bus_transition():
	is_active = false
	# Use SceneTransition autoload for bus transition to school map
	var scene_transition = get_node("/root/SceneTransition")
	if scene_transition and scene_transition.has_method("transition_to_scene_with_bus"):
		scene_transition.transition_to_scene_with_bus(
			"res://Scenes/Ch1/school_map.tscn",
			false  # goes_right = false → right-to-left
		)
	else:
		# Fallback: simple scene change
		get_tree().change_scene_to_file("res://Scenes/Ch1/school_map.tscn")

func _start_indicator_blink():
	_indicator_tween = create_tween().set_loops()
	_indicator_tween.tween_property(continue_indicator, "modulate:a", 0.3, 0.5)
	_indicator_tween.tween_property(continue_indicator, "modulate:a", 1.0, 0.5)

func _load_slide_texture(path: String) -> Texture2D:
	if not ResourceLoader.exists(path):
		push_warning("Intro slide image is missing or has a case-sensitive path mismatch: " + path)
		return null

	var tex = load(path)
	if tex is Texture2D:
		return tex
	if tex == null:
		push_warning("Intro slide image failed to load: " + path)
	else:
		push_warning("Intro slide path did not load a texture: " + path)
	return null
