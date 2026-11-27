extends Control

var _anim_time: float = 0.0

@onready var sunbeam: Polygon2D = $WindowSunbeam
@onready var clock_hand: ColorRect = $WallClock/SecondHand
@onready var projector_led: ColorRect = $Projector/StatusLED


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	size = get_viewport_rect().size


func _process(delta: float) -> void:
	_anim_time += delta

	if sunbeam:
		sunbeam.color.a = 0.08 + 0.025 * sin(_anim_time * 1.1)

	if clock_hand:
		clock_hand.rotation = _anim_time * (TAU / 60.0)

	if projector_led:
		projector_led.modulate.a = 0.5 + 0.5 * (0.5 + 0.5 * sin(_anim_time * 3.0))
