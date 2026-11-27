# inventory_ui.gd — Upgraded two-column Inventory overlay panel
# Attach to the CanvasLayer root of inventory_ui.tscn
# Toggle with the "toggle_inventory" input action (I key).
extends CanvasLayer

@onready var backdrop: ColorRect = $Backdrop
@onready var panel: PanelContainer = $Panel
@onready var grid: GridContainer = $Panel/RootVBox/MarginContainer/VBoxContainer/BodySplit/GridWell/GridMargin/ScrollContainer/GridContainer
@onready var empty_label: Label = $Panel/RootVBox/MarginContainer/VBoxContainer/BodySplit/GridWell/GridMargin/EmptyLabel
@onready var count_label: Label = $Panel/RootVBox/HeaderBar/Margin/HBox/CountBadge/CountLabel
@onready var close_button: Button = $Panel/RootVBox/HeaderBar/Margin/HBox/CloseButton

# Right-side inspector panel
@onready var detail_icon: TextureRect = $Panel/RootVBox/MarginContainer/VBoxContainer/BodySplit/InspectorPanel/Margin/InspectorVBox/PreviewCenter/Pedestal/DetailIcon
@onready var detail_name: Label = $Panel/RootVBox/MarginContainer/VBoxContainer/BodySplit/InspectorPanel/Margin/InspectorVBox/DetailName
@onready var tag_badge: PanelContainer = $Panel/RootVBox/MarginContainer/VBoxContainer/BodySplit/InspectorPanel/Margin/InspectorVBox/TagCenter/TagBadge
@onready var tag_label: Label = $Panel/RootVBox/MarginContainer/VBoxContainer/BodySplit/InspectorPanel/Margin/InspectorVBox/TagCenter/TagBadge/TagLabel
@onready var detail_desc: Label = $Panel/RootVBox/MarginContainer/VBoxContainer/BodySplit/InspectorPanel/Margin/InspectorVBox/DetailDesc
@onready var buff_box: PanelContainer = $Panel/RootVBox/MarginContainer/VBoxContainer/BodySplit/InspectorPanel/Margin/InspectorVBox/BuffBox
@onready var buff_label: Label = $Panel/RootVBox/MarginContainer/VBoxContainer/BodySplit/InspectorPanel/Margin/InspectorVBox/BuffBox/BuffLabel
@onready var consumable_label: Label = $Panel/RootVBox/MarginContainer/VBoxContainer/BodySplit/InspectorPanel/Margin/InspectorVBox/ConsumableLabel

var is_open: bool = false
var _selected_id: String = ""
var _slot_styles: Dictionary = {} # item_id -> StyleBoxFlat
var _open_tween: Tween = null

const SLOT_SIZE := Vector2(92, 102)
const BODY_FONT := preload("res://Textures/Fonts/Pixelify_Sans/PixelifySans-VariableFont_wght.ttf")

const FALLBACK_ICONS := {
	"ojt_kit": "res://Textures/Items/internship_kit.png",
	"green_ojt_badge": "res://Textures/Items/color_green_ID_pixelart.png",
	"blue_junior_developer_badge": "res://Textures/Items/color_blue_ID_pixelart.png",
}


func _ready() -> void:
	visible = false
	panel.visible = false
	if backdrop:
		backdrop.visible = false

	if close_button:
		close_button.pressed.connect(close)

	var inv = get_node_or_null("/root/InventoryManager")
	if inv:
		inv.inventory_changed.connect(_refresh)


func _unhandled_input(event: InputEvent) -> void:
	if is_open and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func open() -> void:
	is_open = true
	visible = true
	panel.visible = true
	if backdrop:
		backdrop.visible = true
	_refresh()
	_set_player_can_move(false)

	if _open_tween and _open_tween.is_valid():
		_open_tween.kill()
	panel.scale = Vector2(0.94, 0.94)
	panel.modulate.a = 0.0
	_open_tween = create_tween().set_parallel(true)
	_open_tween.tween_property(panel, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_open_tween.tween_property(panel, "modulate:a", 1.0, 0.14)


func close() -> void:
	is_open = false
	visible = false
	panel.visible = false
	if backdrop:
		backdrop.visible = false
	_set_player_can_move(true)


func _refresh() -> void:
	_slot_styles.clear()
	for child in grid.get_children():
		child.queue_free()

	var inv = get_node_or_null("/root/InventoryManager")
	if not inv:
		_clear_inspector()
		return

	var items: Array = inv.get_items()
	if count_label:
		count_label.text = "%d Item%s" % [items.size(), "" if items.size() == 1 else "s"]

	empty_label.visible = items.is_empty()
	if items.is_empty():
		_selected_id = ""
		_clear_inspector()
		return

	var selected_item: Dictionary = {}
	for item in items:
		var slot := _create_slot(item)
		grid.add_child(slot)
		if item.get("id", "") == _selected_id:
			selected_item = item

	# Auto-select first item if nothing is selected yet
	if selected_item.is_empty() and not items.is_empty():
		selected_item = items[0]
		_selected_id = selected_item.get("id", "")

	_update_slot_highlights()
	_inspect_item(selected_item)


func _resolve_icon(item: Dictionary) -> Texture2D:
	var item_icon = item.get("icon")
	if item_icon is Texture2D:
		return item_icon
	var item_id: String = item.get("id", "")
	if FALLBACK_ICONS.has(item_id):
		var tex = load(FALLBACK_ICONS[item_id])
		if tex is Texture2D:
			return tex
	return null


func _create_slot(item: Dictionary) -> PanelContainer:
	var item_id: String = item.get("id", "")

	var slot := PanelContainer.new()
	slot.custom_minimum_size = SLOT_SIZE
	slot.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	slot.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	slot.clip_contents = true
	slot.mouse_filter = Control.MOUSE_FILTER_STOP
	slot.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.11, 0.19, 0.95)
	style.set_corner_radius_all(8)
	style.set_border_width_all(1)
	style.border_width_bottom = 2
	style.border_color = Color(0.24, 0.36, 0.62, 0.7)
	style.set_content_margin_all(6)
	slot.add_theme_stylebox_override("panel", style)
	_slot_styles[item_id] = style

	var root := Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(root)

	var vbox := VBoxContainer.new()
	vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 5)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(vbox)

	# Icon well
	var icon_well := PanelContainer.new()
	icon_well.custom_minimum_size = Vector2(46, 46)
	icon_well.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	icon_well.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var well_style := StyleBoxFlat.new()
	well_style.bg_color = Color(0.05, 0.06, 0.12, 1.0)
	well_style.set_corner_radius_all(6)
	well_style.set_border_width_all(1)
	well_style.border_color = Color(0.18, 0.25, 0.42, 0.6)
	icon_well.add_theme_stylebox_override("panel", well_style)
	vbox.add_child(icon_well)

	var icon_rect := TextureRect.new()
	icon_rect.custom_minimum_size = Vector2(36, 36)
	icon_rect.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	icon_rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_rect.texture = _resolve_icon(item)
	icon_well.add_child(icon_rect)

	# Item name
	var name_label := Label.new()
	name_label.text = item.get("name", "???")
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_label.custom_minimum_size = Vector2(SLOT_SIZE.x - 14, 24)
	name_label.clip_text = true
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_label.add_theme_font_override("font", BODY_FONT)
	name_label.add_theme_font_size_override("font_size", 10)
	name_label.add_theme_color_override("font_color", Color(0.88, 0.92, 1.0))
	vbox.add_child(name_label)

	# Quantity pill in top-right corner
	var qty: int = int(item.get("quantity", 1))
	if qty > 1:
		var qty_pill := PanelContainer.new()
		qty_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		qty_pill.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		qty_pill.offset_left = -28
		qty_pill.offset_top = 0
		qty_pill.offset_right = 0
		qty_pill.offset_bottom = 16
		var q_style := StyleBoxFlat.new()
		q_style.bg_color = Color(0.16, 0.34, 0.62, 0.95)
		q_style.set_corner_radius_all(5)
		q_style.content_margin_left = 4
		q_style.content_margin_right = 4
		qty_pill.add_theme_stylebox_override("panel", q_style)

		var qty_label := Label.new()
		qty_label.text = "x%d" % qty
		qty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		qty_label.add_theme_font_override("font", BODY_FONT)
		qty_label.add_theme_font_size_override("font_size", 9)
		qty_label.add_theme_color_override("font_color", Color(0.92, 0.96, 1.0))
		qty_pill.add_child(qty_label)
		root.add_child(qty_pill)

	slot.mouse_entered.connect(func():
		if _selected_id != item_id:
			style.bg_color = Color(0.12, 0.17, 0.3, 0.98)
			style.border_color = Color(0.45, 0.68, 0.98, 0.9)
	)
	slot.mouse_exited.connect(func():
		_update_slot_highlights()
	)
	slot.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed:
			if event.button_index == MOUSE_BUTTON_LEFT or event.button_index == MOUSE_BUTTON_RIGHT:
				_selected_id = item_id
				_update_slot_highlights()
				_inspect_item(item)
	)

	return slot


func _update_slot_highlights() -> void:
	for id in _slot_styles.keys():
		var st: StyleBoxFlat = _slot_styles[id]
		if id == _selected_id:
			st.bg_color = Color(0.14, 0.21, 0.36, 1.0)
			st.border_color = Color(0.48, 0.78, 1.0, 1.0)
			st.set_border_width_all(2)
		else:
			st.bg_color = Color(0.08, 0.11, 0.19, 0.95)
			st.border_color = Color(0.24, 0.36, 0.62, 0.7)
			st.set_border_width_all(1)
			st.border_width_bottom = 2


func _clear_inspector() -> void:
	if detail_icon:
		detail_icon.texture = null
	if detail_name:
		detail_name.text = "Select an Item"
	if tag_badge:
		tag_badge.visible = false
	if detail_desc:
		detail_desc.text = "Click any item in your bag to view details and active effects."
	if buff_box:
		buff_box.visible = false
	if consumable_label:
		consumable_label.visible = false


func _inspect_item(item: Dictionary) -> void:
	if item.is_empty():
		_clear_inspector()
		return

	var item_id: String = item.get("id", "")
	var item_name: String = item.get("name", "???")
	var flavor_desc: String = item.get("description", "")
	var buff_desc: String = ""
	var is_consumable := false

	if CodingItems.ITEMS.has(item_id):
		var ci: Dictionary = CodingItems.ITEMS[item_id]
		flavor_desc = ci.get("description", flavor_desc)
		buff_desc = ci.get("buff_description", "")
		is_consumable = bool(ci.get("consumable", false))

	if detail_icon:
		detail_icon.texture = _resolve_icon(item)
	if detail_name:
		detail_name.text = item_name
	if detail_desc:
		detail_desc.text = flavor_desc if not flavor_desc.is_empty() else "A collected item."

	if tag_badge and tag_label:
		tag_badge.visible = true
		if is_consumable:
			tag_label.text = "CONSUMABLE"
		elif not buff_desc.is_empty():
			tag_label.text = "PASSIVE BUFF"
		else:
			tag_label.text = "KEY ITEM"

	if buff_box and buff_label:
		buff_box.visible = not buff_desc.is_empty()
		buff_label.text = buff_desc

	if consumable_label:
		consumable_label.visible = is_consumable


func _set_player_can_move(value: bool) -> void:
	for p in get_tree().get_nodes_in_group("player"):
		if "can_move" in p:
			p.can_move = value
