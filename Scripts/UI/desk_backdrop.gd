extends Control

var _anim_time: float = 0.0
var _walkers: Array = []
var _walker_layer: Control = null

@onready var company_cursor: ColorRect = $Company_Monitor/Frame/Screen/BlinkingCursor
@onready var hdd_led: ColorRect = $Company_Tower/HddLED
@onready var phone_led: ColorRect = $Company_DeskPhone/VoicemailLED


func _ready() -> void:
	_setup_background_walkers()


func _setup_background_walkers() -> void:
	var cubicles := get_node_or_null("CubiclePartitions")
	_walker_layer = Control.new()
	_walker_layer.name = "BackgroundWalkers"
	_walker_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_walker_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_walker_layer)
	if cubicles:
		move_child(_walker_layer, cubicles.get_index())

	var configs := [
		{
			"x": 160.0, "y": 129.0, "dir": 1.0, "speed": 32.0, "phase": 0.0,
			"skin": Color(0.92, 0.76, 0.65, 0.95),
			"hair": Color(0.16, 0.14, 0.18, 0.96),
			"shirt": Color(0.26, 0.44, 0.68, 0.96),
			"style": "short", "prop": "mug"
		},
		{
			"x": 760.0, "y": 131.0, "dir": -1.0, "speed": 27.0, "phase": 1.8,
			"skin": Color(0.86, 0.69, 0.58, 0.95),
			"hair": Color(0.30, 0.18, 0.13, 0.96),
			"shirt": Color(0.56, 0.32, 0.42, 0.96),
			"style": "ponytail", "prop": "folder"
		},
		{
			"x": 450.0, "y": 128.0, "dir": 1.0, "speed": 38.0, "phase": 3.4,
			"skin": Color(0.95, 0.81, 0.71, 0.95),
			"hair": Color(0.11, 0.12, 0.15, 0.96),
			"shirt": Color(0.24, 0.52, 0.46, 0.96),
			"style": "parted", "prop": "none"
		}
	]
	for cfg in configs:
		var person := Node2D.new()
		person.position = Vector2(cfg["x"], cfg["y"])
		person.scale = Vector2(cfg["dir"] * 0.82, 0.82)

		# Side-profile torso & arm (narrower, facing walking direction)
		_add_poly(person, PackedVector2Array([
			Vector2(-9, 14), Vector2(-4, 11), Vector2(6, 11), Vector2(10, 15),
			Vector2(10, 30), Vector2(-9, 30)
		]), cfg["shirt"])

		# Subtle front collar notch
		_add_poly(person, PackedVector2Array([
			Vector2(2, 11), Vector2(7, 11), Vector2(6, 15), Vector2(3, 14)
		]), Color(0.92, 0.94, 0.98, 0.85))

		# Neck
		_add_poly(person, PackedVector2Array([
			Vector2(-3, 7), Vector2(4, 7), Vector2(4, 12), Vector2(-3, 12)
		]), cfg["skin"].darkened(0.12))

		# Ponytail behind head (if ponytail style)
		if cfg["style"] == "ponytail":
			_add_poly(person, PackedVector2Array([
				Vector2(-7, -2), Vector2(-13, 1), Vector2(-15, 9), Vector2(-10, 13), Vector2(-7, 6)
			]), cfg["hair"].darkened(0.08))

		# Side-profile head (slightly forward nose/brow & rounded back)
		_add_poly(person, PackedVector2Array([
			Vector2(-7, -7), Vector2(-2, -10), Vector2(5, -10), Vector2(8, -6),
			Vector2(10, -1), Vector2(8, 2), Vector2(8, 6), Vector2(4, 9),
			Vector2(-4, 9), Vector2(-8, 5), Vector2(-8, -1)
		]), cfg["skin"])

		# Stylized side-profile hair (covers back & crown)
		if cfg["style"] == "parted":
			_add_poly(person, PackedVector2Array([
				Vector2(-9, 2), Vector2(-9, -7), Vector2(-3, -12), Vector2(5, -12),
				Vector2(9, -8), Vector2(8, -5), Vector2(2, -6), Vector2(-4, -3), Vector2(-6, 3)
			]), cfg["hair"])
		else:
			_add_poly(person, PackedVector2Array([
				Vector2(-9, 3), Vector2(-9, -7), Vector2(-3, -12), Vector2(5, -12),
				Vector2(9, -8), Vector2(7, -5), Vector2(1, -6), Vector2(-5, -4), Vector2(-6, 4)
			]), cfg["hair"])

		# Side-profile eye
		_add_poly(person, PackedVector2Array([
			Vector2(4, -3), Vector2(6, -3), Vector2(6, -1), Vector2(4, -1)
		]), Color(0.14, 0.16, 0.22, 0.85))

		# Carried prop held forward
		if cfg["prop"] == "mug":
			_add_poly(person, PackedVector2Array([
				Vector2(10, 15), Vector2(16, 15), Vector2(15, 22), Vector2(11, 22)
			]), Color(0.95, 0.95, 0.97, 0.95))
			_add_poly(person, PackedVector2Array([
				Vector2(11, 14), Vector2(15, 14), Vector2(15, 16), Vector2(11, 16)
			]), Color(0.38, 0.22, 0.14, 0.95))
		elif cfg["prop"] == "folder":
			_add_poly(person, PackedVector2Array([
				Vector2(8, 17), Vector2(18, 15), Vector2(19, 26), Vector2(9, 28)
			]), Color(0.92, 0.76, 0.36, 0.95))

		_walker_layer.add_child(person)
		_walkers.append({
			"node": person,
			"base_y": cfg["y"],
			"dir": cfg["dir"],
			"speed": cfg["speed"],
			"phase": cfg["phase"]
		})


func _add_poly(parent: Node2D, points: PackedVector2Array, color: Color) -> Polygon2D:
	var poly := Polygon2D.new()
	poly.polygon = points
	poly.color = color
	parent.add_child(poly)
	return poly


func _process(delta: float) -> void:
	_anim_time += delta

	# Walk coworkers left <-> right behind the cubicle partitions
	var max_w := maxf(1024.0, size.x) + 60.0
	for w in _walkers:
		var node: Node2D = w["node"]
		var t: float = (_anim_time + float(w["phase"])) * 6.5
		node.position.x += w["dir"] * w["speed"] * delta
		node.position.y = w["base_y"] - absf(sin(t)) * 2.4
		node.rotation = sin(t) * 0.03 * w["dir"]
		if w["dir"] > 0.0 and node.position.x > max_w:
			node.position.x = -60.0
		elif w["dir"] < 0.0 and node.position.x < -60.0:
			node.position.x = max_w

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
