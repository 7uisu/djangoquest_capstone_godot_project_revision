# shop_ui.gd — In-game shop overlay for buying buff items
# Built entirely in code to match the pattern of laptop_ui.gd and inventory_ui.gd
extends CanvasLayer

signal shop_closed

var is_open: bool = false
var _panel: PanelContainer = null
var _credit_label: Label = null
var _item_container: VBoxContainer = null
var _open_tween: Tween = null

const BODY_FONT := preload("res://Textures/Fonts/Pixelify_Sans/PixelifySans-VariableFont_wght.ttf")

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 95  # Above game, below SceneTransition
	visible = false
	_build_ui()

func open():
	is_open = true
	visible = true
	get_tree().paused = true
	_refresh()

	if _panel:
		if _open_tween and _open_tween.is_valid():
			_open_tween.kill()
		_panel.scale = Vector2(0.94, 0.94)
		_panel.modulate.a = 0.0
		_open_tween = create_tween().set_parallel(true)
		_open_tween.tween_property(_panel, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_open_tween.tween_property(_panel, "modulate:a", 1.0, 0.14)

func close():
	is_open = false
	visible = false
	get_tree().paused = false
	_set_player_movement(true)
	shop_closed.emit()

# ─── Build Full UI ───────────────────────────────────────────────────────────

func _bind_scene_ui() -> void:
	var dimmer := $Dimmer as ColorRect
	if dimmer:
		dimmer.gui_input.connect(func(event: InputEvent):
			if event is InputEventMouseButton and event.pressed:
				close()
		)
	_panel = $Panel
	_credit_label = $Panel/MainVBox/Header/HBox/CreditPill/HBox/CreditLabel
	_item_container = $Panel/MainVBox/BodyMargin/BodyWell/ScrollContainer/ItemContainer

	var top_close := $Panel/MainVBox/Header/HBox/TopCloseButton as Button
	if top_close:
		top_close.pressed.connect(close)
	var close_btn := $Panel/MainVBox/Footer/HBox/CloseButton as Button
	if close_btn:
		close_btn.pressed.connect(close)


func _build_ui():
	if has_node("Panel"):
		_bind_scene_ui()
		return

	# Full screen dimmer (fallback if instantiated without .tscn)
	var dimmer = ColorRect.new()
	dimmer.color = Color(0, 0, 0, 0.7)
	dimmer.set_anchors_preset(Control.PRESET_FULL_RECT)
	dimmer.mouse_filter = Control.MOUSE_FILTER_STOP
	dimmer.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed:
			close()
	)
	add_child(dimmer)

	# Main panel
	var panel = PanelContainer.new()
	var panel_style = StyleBoxFlat.new()
	panel_style.bg_color = Color(0.06, 0.08, 0.14, 0.98)
	panel_style.border_color = Color(0.3, 0.5, 0.8, 0.8)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(12)
	panel_style.set_content_margin_all(0)
	panel.add_theme_stylebox_override("panel", panel_style)

	panel.anchor_left = 0.15
	panel.anchor_top = 0.08
	panel.anchor_right = 0.85
	panel.anchor_bottom = 0.92
	panel.offset_left = 0
	panel.offset_top = 0
	panel.offset_right = 0
	panel.offset_bottom = 0
	add_child(panel)

	var main_vbox = VBoxContainer.new()
	main_vbox.add_theme_constant_override("separation", 0)
	panel.add_child(main_vbox)

	# ─── Header ──────────────────────────────────────────────────────────
	var header = _create_header()
	main_vbox.add_child(header)

	# ─── Scrollable item list ────────────────────────────────────────────
	var scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	main_vbox.add_child(scroll)

	_item_container = VBoxContainer.new()
	_item_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_item_container.add_theme_constant_override("separation", 8)
	scroll.add_child(_item_container)

	# ─── Footer ──────────────────────────────────────────────────────────
	var footer = _create_footer()
	main_vbox.add_child(footer)

func _create_header() -> PanelContainer:
	var header_panel = PanelContainer.new()
	var h_style = StyleBoxFlat.new()
	h_style.bg_color = Color(0.08, 0.12, 0.22)
	h_style.set_content_margin_all(12)
	h_style.corner_radius_top_left = 12
	h_style.corner_radius_top_right = 12
	h_style.border_color = Color(0.2, 0.3, 0.5)
	h_style.border_width_bottom = 1
	header_panel.add_theme_stylebox_override("panel", h_style)

	var hbox = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 12)
	header_panel.add_child(hbox)

	# Shop title
	var title = Label.new()
	title.text = "🏪 IT Staff's Supply Closet"
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", Color(0.85, 0.9, 1.0))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(title)

	# Credit display
	var credit_hbox = HBoxContainer.new()
	credit_hbox.add_theme_constant_override("separation", 6)
	hbox.add_child(credit_hbox)

	# Credit icon
	var credit_icon = TextureRect.new()
	credit_icon.custom_minimum_size = Vector2(20, 20)
	credit_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	credit_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	var icon_tex = load("res://Textures/School Textures/Items/Interactable/Credit-32x32.png")
	if icon_tex:
		credit_icon.texture = icon_tex
	credit_hbox.add_child(credit_icon)

	_credit_label = Label.new()
	_credit_label.text = "0"
	_credit_label.add_theme_font_size_override("font_size", 16)
	_credit_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	credit_hbox.add_child(_credit_label)

	return header_panel

func _create_footer() -> PanelContainer:
	var footer_panel = PanelContainer.new()
	var f_style = StyleBoxFlat.new()
	f_style.bg_color = Color(0.08, 0.1, 0.16)
	f_style.set_content_margin_all(8)
	f_style.corner_radius_bottom_left = 12
	f_style.corner_radius_bottom_right = 12
	f_style.border_color = Color(0.2, 0.3, 0.5)
	f_style.border_width_top = 1
	footer_panel.add_theme_stylebox_override("panel", f_style)

	var center = CenterContainer.new()
	footer_panel.add_child(center)

	var close_btn = Button.new()
	close_btn.text = "Close Shop"
	close_btn.custom_minimum_size = Vector2(160, 36)
	close_btn.add_theme_font_size_override("font_size", 13)

	var btn_style = StyleBoxFlat.new()
	btn_style.bg_color = Color(0.5, 0.2, 0.2, 0.8)
	btn_style.set_corner_radius_all(6)
	btn_style.set_content_margin_all(6)
	close_btn.add_theme_stylebox_override("normal", btn_style)

	var hover_style = btn_style.duplicate()
	hover_style.bg_color = Color(0.7, 0.25, 0.25, 0.9)
	close_btn.add_theme_stylebox_override("hover", hover_style)

	close_btn.add_theme_color_override("font_color", Color.WHITE)
	close_btn.pressed.connect(close)
	center.add_child(close_btn)

	return footer_panel

# ─── Refresh / Populate Items ────────────────────────────────────────────────

func _refresh():
	# Update credit display
	var cd = get_node_or_null("/root/CharacterData")
	var current_credits = cd.get_credits() if cd else 0
	if _credit_label:
		_credit_label.text = str(current_credits)

	# Clear old items
	for child in _item_container.get_children():
		child.queue_free()

	# Add margin at top
	var spacer_top = Control.new()
	spacer_top.custom_minimum_size = Vector2(0, 4)
	_item_container.add_child(spacer_top)

	# Build item cards
	for item_id in CodingItems.ITEMS:
		var item_def = CodingItems.ITEMS[item_id]
		var card = _create_item_card(item_def, current_credits)
		_item_container.add_child(card)

func _create_item_card(item_def: Dictionary, current_credits: int) -> PanelContainer:
	var card = PanelContainer.new()
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.11, 0.19, 0.96)
	style.border_color = Color(0.24, 0.35, 0.58, 0.8)
	style.set_border_width_all(1)
	style.border_width_bottom = 2
	style.set_corner_radius_all(8)
	style.set_content_margin_all(10)
	card.add_theme_stylebox_override("panel", style)
	card.mouse_entered.connect(func():
		style.bg_color = Color(0.11, 0.15, 0.25, 1.0)
		style.border_color = Color(0.38, 0.56, 0.88, 0.95)
	)
	card.mouse_exited.connect(func():
		style.bg_color = Color(0.08, 0.11, 0.19, 0.96)
		style.border_color = Color(0.24, 0.35, 0.58, 0.8)
	)

	var hbox = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 12)
	card.add_child(hbox)

	# Icon
	var icon_container = PanelContainer.new()
	var icon_bg = StyleBoxFlat.new()
	icon_bg.bg_color = Color(0.05, 0.06, 0.12, 1.0)
	icon_bg.border_color = Color(0.2, 0.28, 0.45, 0.7)
	icon_bg.set_border_width_all(1)
	icon_bg.set_corner_radius_all(8)
	icon_bg.set_content_margin_all(6)
	icon_container.add_theme_stylebox_override("panel", icon_bg)
	icon_container.custom_minimum_size = Vector2(54, 54)
	hbox.add_child(icon_container)

	var icon_rect = TextureRect.new()
	icon_rect.custom_minimum_size = Vector2(36, 36)
	icon_rect.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	icon_rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var icon_tex = CodingItems.get_icon(item_def["id"])
	if icon_tex:
		icon_rect.texture = icon_tex
	icon_container.add_child(icon_rect)

	# Text info (name + description)
	var info_vbox = VBoxContainer.new()
	info_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_vbox.add_theme_constant_override("separation", 3)
	hbox.add_child(info_vbox)

	var name_label = Label.new()
	name_label.text = item_def["name"]
	name_label.add_theme_font_override("font", BODY_FONT)
	name_label.add_theme_font_size_override("font_size", 15)
	name_label.add_theme_color_override("font_color", Color(0.95, 0.9, 0.65))
	info_vbox.add_child(name_label)

	var desc_label = Label.new()
	desc_label.text = item_def.get("buff_description", item_def.get("description", ""))
	desc_label.add_theme_font_override("font", BODY_FONT)
	desc_label.add_theme_font_size_override("font_size", 11)
	desc_label.add_theme_color_override("font_color", Color(0.72, 0.78, 0.88))
	desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_vbox.add_child(desc_label)

	# Consumable / quantity info
	if item_def.get("consumable", false):
		var uses_label = Label.new()
		uses_label.text = "⚠ %d uses per purchase" % item_def.get("pickup_quantity", 1)
		uses_label.add_theme_font_override("font", BODY_FONT)
		uses_label.add_theme_font_size_override("font_size", 10)
		uses_label.add_theme_color_override("font_color", Color(0.95, 0.65, 0.32))
		info_vbox.add_child(uses_label)
	else:
		var perm_label = Label.new()
		perm_label.text = "♾ Unlimited uses"
		perm_label.add_theme_font_override("font", BODY_FONT)
		perm_label.add_theme_font_size_override("font_size", 10)
		perm_label.add_theme_color_override("font_color", Color(0.45, 0.88, 0.58))
		info_vbox.add_child(perm_label)

	# Price + buy button column
	var buy_vbox = VBoxContainer.new()
	buy_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	buy_vbox.add_theme_constant_override("separation", 5)
	buy_vbox.custom_minimum_size = Vector2(96, 0)
	hbox.add_child(buy_vbox)

	var price = item_def.get("price", 0)
	var can_afford = current_credits >= price

	var price_label = Label.new()
	price_label.text = "💰 %d" % price
	price_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	price_label.add_theme_font_override("font", BODY_FONT)
	price_label.add_theme_font_size_override("font_size", 14)
	price_label.add_theme_color_override("font_color", Color(1.0, 0.86, 0.35) if can_afford else Color(0.68, 0.35, 0.38))
	buy_vbox.add_child(price_label)

	var buy_btn = Button.new()
	buy_btn.text = "BUY"
	buy_btn.custom_minimum_size = Vector2(84, 30)
	buy_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	buy_btn.add_theme_font_override("font", BODY_FONT)
	buy_btn.add_theme_font_size_override("font_size", 12)

	if can_afford:
		var buy_style = StyleBoxFlat.new()
		buy_style.bg_color = Color(0.15, 0.4, 0.2, 0.9)
		buy_style.border_color = Color(0.3, 0.7, 0.4)
		buy_style.set_border_width_all(1)
		buy_style.set_corner_radius_all(4)
		buy_btn.add_theme_stylebox_override("normal", buy_style)

		var buy_hover = buy_style.duplicate()
		buy_hover.bg_color = Color(0.2, 0.55, 0.3, 0.95)
		buy_btn.add_theme_stylebox_override("hover", buy_hover)

		buy_btn.add_theme_color_override("font_color", Color(0.7, 1.0, 0.7))
		var item_id = item_def["id"]
		buy_btn.pressed.connect(func(): _on_buy_pressed(item_id))
	else:
		var disabled_style = StyleBoxFlat.new()
		disabled_style.bg_color = Color(0.15, 0.15, 0.2, 0.5)
		disabled_style.set_corner_radius_all(4)
		buy_btn.add_theme_stylebox_override("normal", disabled_style)
		buy_btn.add_theme_color_override("font_color", Color(0.4, 0.4, 0.5))
		buy_btn.disabled = true

	buy_vbox.add_child(buy_btn)

	return card

# ─── Purchase Logic ──────────────────────────────────────────────────────────

func _on_buy_pressed(item_id: String):
	var cd = get_node_or_null("/root/CharacterData")
	var inv = get_node_or_null("/root/InventoryManager")
	if not cd or not inv:
		return

	var item_def = CodingItems.get_item(item_id)
	if item_def.is_empty():
		return

	var price = item_def.get("price", 0)
	if not cd.spend_credits(price):
		return  # Can't afford

	# Add item to inventory
	var icon = CodingItems.get_icon(item_id)
	var qty = item_def.get("pickup_quantity", 1)
	inv.add_item(
		item_id,
		item_def["name"],
		item_def.get("description", ""),
		icon,
		qty
	)

	print("[Shop] Purchased %s for %d credits" % [item_def["name"], price])
	if bool(cd.get("junior_dev_mode_active")):
		var sm = get_node_or_null("/root/SaveManager")
		if sm and sm.has_method("save_junior_dev_state"):
			sm.save_junior_dev_state()

	# Visual feedback — flash the card
	_refresh()

# ─── Input ───────────────────────────────────────────────────────────────────

func _input(event):
	if not is_open:
		return
	if event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()

# ─── Helpers ─────────────────────────────────────────────────────────────────

func _set_player_movement(enabled: bool):
	var players = get_tree().get_nodes_in_group("player")
	for p in players:
		if "can_move" in p:
			p.can_move = enabled
