extends Control

var _anim_time: float = 0.0

@onready var company_cursor: ColorRect = $Company_Monitor/Frame/Screen/BlinkingCursor
@onready var hdd_led: ColorRect = $Company_Tower/HddLED
@onready var phone_led: ColorRect = $Company_DeskPhone/VoicemailLED


func _process(delta: float) -> void:
	_anim_time += delta

	# Blinking workstation terminal cursor (~1.6 Hz)
	var cursor_on := fmod(_anim_time, 0.9) < 0.5
	if company_cursor:
		company_cursor.visible = cursor_on

	# Company PC HDD activity LED flicker
	if hdd_led:
		var flicker := sin(_anim_time * 19.0) * cos(_anim_time * 7.3)
		hdd_led.color = Color(0.96, 0.55, 0.14, 1.0) if flicker > 0.25 else Color(0.32, 0.2, 0.1, 1.0)

	# Office desk phone voicemail LED pulse
	if phone_led:
		phone_led.modulate.a = 0.35 + 0.65 * (0.5 + 0.5 * sin(_anim_time * 2.8))
