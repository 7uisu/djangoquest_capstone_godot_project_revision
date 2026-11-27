extends CanvasLayer

signal retry_pressed

@onready var title_label: Label = $Screen/CenterContainer/VBox/TitleLabel
@onready var quote_label: Label = $Screen/CenterContainer/VBox/QuoteLabel
@onready var description_label: Label = $Screen/CenterContainer/VBox/DescriptionLabel
@onready var retry_button: Button = $Screen/CenterContainer/VBox/RetryButton
@onready var background: ColorRect = $Screen/Background

var _bg_texture_rect: TextureRect = null

func _ready() -> void:
	visible = false
	if retry_button:
		retry_button.pressed.connect(_on_retry_pressed)

func set_background_texture(tex: Texture2D) -> void:
	if tex == null:
		return
	var screen := get_node_or_null("Screen") as Control
	if screen == null:
		return
	if _bg_texture_rect == null:
		_bg_texture_rect = TextureRect.new()
		_bg_texture_rect.name = "TextureBackground"
		_bg_texture_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_bg_texture_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		_bg_texture_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_bg_texture_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		screen.add_child(_bg_texture_rect)
		screen.move_child(_bg_texture_rect, 0)
	_bg_texture_rect.texture = tex

func show_failure(title: String, quote: String, description: String, button_text: String = "↺  Retry") -> void:
	visible = true
	if title_label:
		title_label.text = title
	if quote_label:
		quote_label.text = "\"%s\"" % quote
	if description_label:
		description_label.text = description
	if retry_button:
		retry_button.text = button_text
		retry_button.disabled = false
		retry_button.grab_focus()

	# Dramatic slow fade-in
	if background:
		var target_alpha: float = 0.88 if _bg_texture_rect != null else 0.95
		background.color.a = 0.0
		var tween := create_tween()
		tween.tween_property(background, "color:a", target_alpha, 0.8)

func hide_failure() -> void:
	visible = false

func _on_retry_pressed() -> void:
	if retry_button:
		retry_button.disabled = true
	hide_failure()
	retry_pressed.emit()
