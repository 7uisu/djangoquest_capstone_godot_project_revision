extends CanvasLayer

signal close_requested
signal tickets_requested
signal upgrade_purchased(item_id: String, cost: int)

const TUTORIAL_OVERLAY_SCRIPT := preload("res://Scripts/UI/tutorial_overlay.gd")

@export var current_day: int = 1
@export var currency_amount: int = 2500
@export var show_all_upgrades_in_preview: bool = false

const ITEM_CONFIG := {
	"personal_laptop": {
		"name": "Beefy Dev Laptop (Big Upgrade)",
		"cost": 1500,
		"buff_desc": "+35% Shift Credits, +15% Shift Speed, & +1 Free Hint",
		"node": "DeskScene/Personal_Laptop",
		"replaces": "DeskScene/Company_Tower"
	},
	"primary_monitor": {
		"name": "27\" IPS Main Monitor",
		"cost": 900,
		"buff_desc": "Vision: Shows target floor & directional arrow to active task",
		"node": "DeskScene/Personal_PrimaryMonitor",
		"replaces": "DeskScene/Company_Monitor"
	},
	"secondary_monitor": {
		"name": "Extension Monitor (Vertical)",
		"cost": 1100,
		"buff_desc": "Dual-screen setup: +20% Shift Credits & +1 Free Hint",
		"node": "DeskScene/Personal_SecondaryMonitor",
		"replaces": ""
	},
	"mech_keyboard": {
		"name": "Mechanical Keyboard",
		"cost": 450,
		"buff_desc": "+1 Free OverflowStack Hint & +10% Shift Walk Speed",
		"node": "DeskScene/Personal_MechanicalKeyboard",
		"replaces": "DeskScene/Company_Keyboard"
	},
	"ergo_mouse": {
		"name": "Wireless Ergo Mouse",
		"cost": 300,
		"buff_desc": "Auto-focuses IDE input & +10% Shift Credits",
		"node": "DeskScene/Personal_Mouse",
		"replaces": "DeskScene/Company_Mouse"
	},
	"desk_lamp": {
		"name": "Architect Desk Lamp",
		"cost": 300,
		"buff_desc": "Warm task lighting: +10% Shift Credit payout",
		"node": "DeskScene/Personal_DeskLamp",
		"replaces": ""
	},
	"desk_plant": {
		"name": "Monstera Desk Plant",
		"cost": 200,
		"buff_desc": "Calm focus bonus: +10% Shift Credit payout",
		"node": "DeskScene/Personal_DeskPlant",
		"replaces": ""
	},
	"rubber_duck": {
		"name": "Debug Rubber Duck",
		"cost": 150,
		"buff_desc": "+1 Free OverflowStack Hint per coding challenge",
		"node": "DeskScene/Personal_RubberDuck",
		"replaces": ""
	},
	"headphones": {
		"name": "Studio Headphones",
		"cost": 550,
		"buff_desc": "Focus sprint zone: +15% Shift Walk Speed",
		"node": "DeskScene/Personal_Headphones",
		"replaces": ""
	},
	"nameplate": {
		"name": "Junior Dev Nameplate",
		"cost": 250,
		"buff_desc": "Official DJQ badge: +15% Shift Credits & HUD Rank title",
		"node": "DeskScene/Personal_RankNameplate",
		"replaces": ""
	},
}

var owned_upgrades: Dictionary = {}
var _anim_time: float = 0.0
var _duck_bounce_tween: Tween = null

@onready var day_label: Label = $HUD/TopBar/Margin/HBox/DayLabel
@onready var currency_label: Label = $HUD/TopBar/Margin/HBox/CurrencyLabel
@onready var close_button: Button = $HUD/TopBar/Margin/HBox/CloseButton
@onready var tickets_button: Button = $HUD/ActionDock/HBox/TicketsButton
@onready var shop_button: Button = $HUD/ActionDock/HBox/ShopButton
@onready var shop_drawer: PanelContainer = $HUD/ShopDrawer
@onready var shop_list: VBoxContainer = $HUD/ShopDrawer/Margin/VBox/Scroll/ItemList
@onready var shop_close_button: Button = $HUD/ShopDrawer/Margin/VBox/Header/ShopCloseButton

# Animated equipment nodes
@onready var rgb_strip: Polygon2D = $DeskScene/Personal_MechanicalKeyboard/RGBStrip
@onready var rgb_spacebar: Polygon2D = $DeskScene/Personal_MechanicalKeyboard/Spacebar
@onready var mouse_scroll: Polygon2D = $DeskScene/Personal_Mouse/ScrollWheel
@onready var primary_cursor: ColorRect = $DeskScene/Personal_PrimaryMonitor/Frame/Screen/BlinkingCursor
@onready var company_cursor: ColorRect = $DeskScene/Company_Monitor/Frame/Screen/BlinkingCursor
@onready var terminal_cursor: ColorRect = $DeskScene/Personal_SecondaryMonitor/BlinkingCursor
@onready var hdd_led: ColorRect = $DeskScene/Company_Tower/HddLED
@onready var laptop_notif_dot: ColorRect = $DeskScene/Personal_Laptop/NotifDot
@onready var plant_leaves: Control = $DeskScene/Personal_DeskPlant/LeavesPivot
@onready var lamp_cone: Polygon2D = $DeskScene/Personal_DeskLamp/LightCone
@onready var duck_node: Control = $DeskScene/Personal_RubberDuck


func _ready() -> void:
	for item_id in ITEM_CONFIG.keys():
		owned_upgrades[item_id] = show_all_upgrades_in_preview

	if close_button:
		close_button.pressed.connect(_on_close_pressed)
	if tickets_button:
		tickets_button.text = "▶ Start Shift"
		tickets_button.pressed.connect(func(): tickets_requested.emit())
	if shop_button:
		shop_button.text = "Desk Upgrades"
		shop_button.pressed.connect(_toggle_shop_drawer)
	if shop_close_button:
		shop_close_button.pressed.connect(func(): shop_drawer.visible = false)
	if duck_node:
		duck_node.gui_input.connect(_on_duck_gui_input)

	if shop_drawer:
		shop_drawer.visible = false

	_refresh_ui()
	_maybe_show_desk_spotlight()


func _maybe_show_desk_spotlight() -> void:
	var cd := get_node_or_null("/root/CharacterData")
	if not cd or bool(cd.get("junior_dev_desk_tutorial_seen")):
		return
	cd.junior_dev_desk_tutorial_seen = true
	var sm := get_node_or_null("/root/SaveManager")
	if sm and sm.has_method("save_junior_dev_state"):
		sm.save_junior_dev_state()

	var tutorial := CanvasLayer.new()
	tutorial.name = "DeskContextualSpotlight"
	tutorial.set_script(TUTORIAL_OVERLAY_SCRIPT)
	tutorial.layer = 150
	tutorial.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(tutorial)
	await get_tree().process_frame
	tutorial.start_tutorial([
		{
			"text": "Welcome to your Backend Developer Desk! This is your home base on the 2nd Floor Backend Room.",
			"highlight_node": day_label,
			"tooltip_side": "bottom"
		},
		{
			"text": "Desk Upgrades: Spend Credits earned from shifts to upgrade your PC & gear for permanent Shift buffs.",
			"highlight_node": shop_button,
			"tooltip_side": "top"
		},
		{
			"text": "Start Shift: Clock in and pick Easy, Medium, or Hard to solve Django field incidents & GetHub tickets!",
			"highlight_node": tickets_button,
			"tooltip_side": "top"
		}
	])
	await tutorial.tutorial_finished
	if is_instance_valid(tutorial):
		tutorial.queue_free()


func _process(delta: float) -> void:
	_anim_time += delta

	# 1. RGB keyboard & mouse rainbow wave
	var hue := fmod(_anim_time * 0.22, 1.0)
	var rgb_col := Color.from_hsv(hue, 0.72, 0.96, 0.92)
	if rgb_strip and rgb_strip.visible:
		rgb_strip.color = rgb_col
	if rgb_spacebar:
		rgb_spacebar.color = Color.from_hsv(fmod(hue + 0.12, 1.0), 0.6, 0.92, 1.0)
	if mouse_scroll:
		mouse_scroll.color = rgb_col

	# 2. Blinking IDE / Terminal cursors (~1.6 Hz)
	var cursor_on := fmod(_anim_time, 0.9) < 0.5
	if primary_cursor:
		primary_cursor.visible = cursor_on
	if company_cursor:
		company_cursor.visible = cursor_on
	if terminal_cursor:
		terminal_cursor.visible = cursor_on

	# 3. Company PC HDD activity LED flicker
	if hdd_led:
		var flicker := sin(_anim_time * 19.0) * cos(_anim_time * 7.3)
		hdd_led.color = Color(0.96, 0.55, 0.14, 1.0) if flicker > 0.25 else Color(0.32, 0.2, 0.1, 1.0)

	# 4. Laptop Slack unread dot pulse
	if laptop_notif_dot:
		laptop_notif_dot.modulate.a = 0.45 + 0.55 * (0.5 + 0.5 * sin(_anim_time * 3.5))

	# 5. Gentle AC breeze sway on plant leaves
	if plant_leaves:
		plant_leaves.rotation = sin(_anim_time * 1.4) * 0.025

	# 6. Subtle warm breathe on desk lamp cone
	if lamp_cone:
		lamp_cone.color.a = 0.13 + 0.025 * sin(_anim_time * 2.0)


func _on_duck_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if _duck_bounce_tween and _duck_bounce_tween.is_valid():
			_duck_bounce_tween.kill()
		duck_node.scale = Vector2(1.18, 0.82)
		_duck_bounce_tween = create_tween().set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		_duck_bounce_tween.tween_property(duck_node, "scale", Vector2.ONE, 0.45)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		if shop_drawer and shop_drawer.visible:
			shop_drawer.visible = false
		else:
			_on_close_pressed()
		get_viewport().set_input_as_handled()


func set_currency(amount: int) -> void:
	currency_amount = max(0, amount)
	_refresh_ui()


func set_day(day: int) -> void:
	current_day = max(1, day)
	_refresh_ui()


func set_owned_upgrades(upgrades: Dictionary) -> void:
	for item_id in ITEM_CONFIG.keys():
		owned_upgrades[item_id] = bool(upgrades.get(item_id, false))
	_refresh_ui()


func _refresh_ui() -> void:
	if day_label:
		day_label.text = "DAY %d  •  JUNIOR DEVELOPER DESK" % current_day
	if currency_label:
		currency_label.text = "%d Credits" % currency_amount

	for item_id in ITEM_CONFIG.keys():
		var cfg: Dictionary = ITEM_CONFIG[item_id]
		var is_equipped: bool = owned_upgrades.get(item_id, false)

		var personal_node := get_node_or_null(cfg["node"]) as CanvasItem
		if personal_node:
			personal_node.visible = is_equipped

		var replaces_path: String = cfg.get("replaces", "")
		if not replaces_path.is_empty():
			var company_node := get_node_or_null(replaces_path) as CanvasItem
			if company_node:
				company_node.visible = not is_equipped

	_rebuild_shop_list()


func _rebuild_shop_list() -> void:
	if shop_list == null:
		return
	for child in shop_list.get_children():
		child.queue_free()

	for item_id in ITEM_CONFIG.keys():
		var cfg: Dictionary = ITEM_CONFIG[item_id]
		var is_owned: bool = owned_upgrades.get(item_id, false)
		var cost: int = cfg["cost"]

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)

		var info_col := VBoxContainer.new()
		info_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_col.add_theme_constant_override("separation", 2)

		var name_lbl := Label.new()
		name_lbl.text = cfg["name"]
		name_lbl.add_theme_font_size_override("font_size", 13)
		info_col.add_child(name_lbl)

		var buff_lbl := Label.new()
		buff_lbl.text = str(cfg.get("buff_desc", ""))
		buff_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		buff_lbl.add_theme_font_size_override("font_size", 11)
		buff_lbl.add_theme_color_override("font_color", Color(0.55, 0.85, 0.96))
		info_col.add_child(buff_lbl)

		row.add_child(info_col)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(96, 32)
		btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if is_owned:
			btn.text = "Owned ✓"
			btn.disabled = true
		else:
			btn.text = "%d Cr" % cost
			btn.disabled = currency_amount < cost
			btn.pressed.connect(func():
				if currency_amount >= cost:
					currency_amount -= cost
					owned_upgrades[item_id] = true
					upgrade_purchased.emit(item_id, cost)
					_refresh_ui()
			)
		row.add_child(btn)
		shop_list.add_child(row)


func _toggle_shop_drawer() -> void:
	if shop_drawer:
		shop_drawer.visible = not shop_drawer.visible
		if shop_drawer.visible:
			_rebuild_shop_list()


func _on_close_pressed() -> void:
	close_requested.emit()
