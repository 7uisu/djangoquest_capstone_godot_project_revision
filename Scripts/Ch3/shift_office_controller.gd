# shift_office_controller.gd — Active "Among Us" Shift Controller (Field Tasks + GetHub Batch)
extends Node

const DEFAULT_RETURN_SCENE := "res://Scenes/End Game Office/office_floor_2.tscn"
const SHIFT_SCENES := {
	"ground": "res://Scenes/End Game Office/Shift/shift_office_ground.tscn",
	"second": "res://Scenes/End Game Office/Shift/shift_office_2.tscn",
	"third": "res://Scenes/End Game Office/Shift/shift_office_3.tscn"
}
const CODING_UI_SCENE := preload("res://Scenes/Games/coding_challenge_ui.tscn")
const GETHUB_ISSUES_SCENE := preload("res://Scenes/UI/gethub_issues_ui.tscn")
const PIXEL_FONT := preload("res://Textures/Fonts/Pixelify_Sans/PixelifySans-VariableFont_wght.ttf")
const ShiftTicketData = preload("res://Scripts/Ch3/shift_ticket_data.gd")

var _floor_num: int = 2
var _dialogue_box: Node = null
var _busy: bool = false
var _toast_layer: CanvasLayer = null
var _toast_panel: PanelContainer = null
var _toast_lbl: Label = null
var _toast_tween: Tween = null
var _beacon_poly: Polygon2D = null
var _beacon_ring: Polygon2D = null
var _beacon_time: float = 0.0

func _ready() -> void:
	var path := str(get_tree().current_scene.scene_file_path).to_lower()
	if path.ends_with("shift_office_ground.tscn"):
		_floor_num = 1
	elif path.ends_with("shift_office_3.tscn"):
		_floor_num = 3
	else:
		_floor_num = 2

	_dialogue_box = _find_dialogue_box()
	_configure_elevators()
	_wire_interactables()
	_build_slack_toast()
	_refresh_shift_state(true)

func _process(delta: float) -> void:
	if _beacon_poly and is_instance_valid(_beacon_poly):
		_beacon_time += delta
		_beacon_poly.position.y = sin(_beacon_time * 4.5) * 6.0 - 44.0
		var s := 1.0 + sin(_beacon_time * 5.0) * 0.14
		if _beacon_ring and is_instance_valid(_beacon_ring):
			_beacon_ring.scale = Vector2(s, s)
			_beacon_ring.modulate.a = 0.45 + 0.35 * sin(_beacon_time * 5.0)

func _find_dialogue_box() -> Node:
	for b in get_tree().get_nodes_in_group("dialogue_box"):
		if b.has_signal("dialogue_finished") and b.has_method("start"):
			return b
	return null

func _find_player() -> Node2D:
	var players := get_tree().get_nodes_in_group("player")
	if not players.is_empty() and players[0] is Node2D:
		return players[0] as Node2D
	return get_parent().find_child("Player", true, false) as Node2D

func _set_player_can_move(can_move: bool) -> void:
	var p := _find_player()
	if p and "can_move" in p:
		p.can_move = can_move

func _configure_elevators() -> void:
	var root := get_parent()
	if not root:
		return
	for node in root.get_children():
		if node.name.begins_with("ElevatorDoor") and "override_ground_floor_scene" in node:
			node.required_badge = "None"
			node.override_ground_floor_scene = SHIFT_SCENES["ground"]
			node.override_2nd_floor_scene = SHIFT_SCENES["second"]
			node.override_3rd_floor_scene = SHIFT_SCENES["third"]

func _wire_interactables() -> void:
	var root := get_parent()
	if not root:
		return
	var stations: Array[Node] = []
	_find_by_signal(root, "workstation_used", stations)
	for ws in stations:
		var is_backend: bool = (ws.name == "BackendWorkstation") or ("workstation_id" in ws and str(ws.get("workstation_id")) == "backend_trainee_desk")
		if is_backend:
			if not ws.is_connected("workstation_used", _on_workstation_used):
				ws.connect("workstation_used", _on_workstation_used)
		else:
			if ws is Area2D:
				ws.monitoring = false
				ws.monitorable = false
			if ws is CanvasItem:
				ws.visible = false

	var racks: Array[Node] = []
	_find_by_signal(root, "server_console_interacted", racks)
	for rack in racks:
		if not rack.is_connected("server_console_interacted", _on_server_rack_used):
			rack.connect("server_console_interacted", _on_server_rack_used)

	var npcs: Array[Node] = []
	_find_npcs(root, npcs)
	for npc in npcs:
		npc.set_meta("lesson_controller", self)
		npc.set_meta("ch3_narrative_role", npc.name)

func _find_npcs(node: Node, out: Array[Node]) -> void:
	if node.name.begins_with("NPC") and node.has_method("interact"):
		out.append(node)
	for c in node.get_children():
		_find_npcs(c, out)

func _on_ch3_narrative_interacted(npc: Node) -> void:
	await _on_npc_interacted(npc)

func _find_by_signal(node: Node, sig: String, out: Array[Node]) -> void:
	if node.has_signal(sig):
		out.append(node)
	for c in node.get_children():
		_find_by_signal(c, sig, out)

func _build_slack_toast() -> void:
	_toast_layer = CanvasLayer.new()
	_toast_layer.layer = 40
	add_child(_toast_layer)

	_toast_panel = PanelContainer.new()
	_toast_panel.visible = false
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_toast_panel.offset_left = -270
	_toast_panel.offset_right = 270
	_toast_panel.offset_top = -72
	_toast_panel.offset_bottom = -20
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.10, 0.14, 0.24, 0.94)
	st.border_color = Color(0.95, 0.42, 0.36, 0.95)
	st.set_border_width_all(2)
	st.set_corner_radius_all(8)
	st.set_content_margin_all(10)
	_toast_panel.add_theme_stylebox_override("panel", st)
	_toast_layer.add_child(_toast_panel)

	_toast_lbl = Label.new()
	_toast_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast_lbl.add_theme_font_override("font", PIXEL_FONT)
	_toast_lbl.add_theme_font_size_override("font_size", 12)
	_toast_lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.88))
	_toast_panel.add_child(_toast_lbl)

func _show_toast(msg: String) -> void:
	if not _toast_panel or not _toast_lbl or msg.is_empty():
		return
	if _toast_tween and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_lbl.text = msg
	_toast_panel.modulate.a = 1.0
	_toast_panel.visible = true
	_toast_tween = create_tween()
	_toast_tween.tween_interval(3.5)
	_toast_tween.tween_property(_toast_panel, "modulate:a", 0.0, 0.5)
	_toast_tween.tween_callback(func():
		if is_instance_valid(_toast_panel):
			_toast_panel.visible = false
	)

func _get_current_task() -> Dictionary:
	var cd := get_node_or_null("/root/CharacterData")
	if not cd or cd.endgame_shift_tasks.is_empty():
		return {}
	var idx: int = cd.endgame_shift_task_index
	if idx < 0 or idx >= cd.endgame_shift_tasks.size():
		return {}
	return cd.endgame_shift_tasks[idx]

func _refresh_shift_state(show_toast_msg: bool = false) -> void:
	var cd := get_node_or_null("/root/CharacterData")
	if not cd:
		return
	if cd.endgame_shift_tasks.is_empty():
		var plan := ShiftTicketData.generate_shift_tasks(cd.endgame_shift_difficulty, cd.endgame_shift_day)
		cd.endgame_shift_tasks = plan["tasks"]
		cd.endgame_shift_quota = int(plan["quota"])
		cd.endgame_shift_task_index = 0

	var task := _get_current_task()
	if task.is_empty():
		_clear_beacon()
		return

	var done: int = _count_completed_units(cd)
	var quota: int = cd.endgame_shift_quota
	var diff_label: String = str(ShiftTicketData.get_difficulty_config(cd.endgame_shift_difficulty).get("label", "MED"))
	var rank_prefix := "[%s] " % cd.get_dev_rank_title() if cd.has_desk_upgrade("nameplate") else ""
	var mission: String = str(task.get("mission_text", "Complete Shift Task"))
	var target_floor: int = int(task.get("floor", 2))
	var target_node: String = str(task.get("target_node", ""))
	var floor_name: String = str(task.get("floor_name", "2nd Floor"))

	# Primary Monitor vision buff: point to ElevatorDoor when task is on another floor
	var beacon_node := target_node
	var on_this_floor := (target_floor == _floor_num)
	if not on_this_floor and cd.has_desk_upgrade("primary_monitor"):
		mission += " (Take Elevator -> %s)" % floor_name
		beacon_node = "ElevatorDoor1"
		on_this_floor = true

	var qm := get_node_or_null("/root/QuestManager")
	if qm and qm.has_method("set_quest"):
		qm.set_quest("shift_quota", "%sSHIFT [%s] (%d/%d) — %s" % [rank_prefix, diff_label, done, quota, mission], beacon_node, floor_name)

	_spawn_beacon(beacon_node, on_this_floor)
	if show_toast_msg:
		_show_toast(str(task.get("alert_text", "")))

func _spawn_beacon(target_name: String, active_on_this_floor: bool) -> void:
	_clear_beacon()
	if not active_on_this_floor or target_name.is_empty():
		return
	var target := get_parent().find_child(target_name, true, false)
	if not target or not (target is Node2D):
		return

	_beacon_ring = Polygon2D.new()
	var pts := PackedVector2Array()
	for i in range(20):
		var a := TAU * float(i) / 20.0
		pts.append(Vector2(cos(a) * 28.0, sin(a) * 14.0))
	_beacon_ring.polygon = pts
	_beacon_ring.color = Color(0.95, 0.22, 0.28, 0.45)
	_beacon_ring.z_index = 20
	target.add_child(_beacon_ring)

	_beacon_poly = Polygon2D.new()
	_beacon_poly.polygon = PackedVector2Array([
		Vector2(0, -14), Vector2(10, -28), Vector2(0, -42), Vector2(-10, -28)
	])
	_beacon_poly.color = Color(1.0, 0.35, 0.35, 0.95)
	_beacon_poly.z_index = 30
	target.add_child(_beacon_poly)

func _clear_beacon() -> void:
	if _beacon_poly and is_instance_valid(_beacon_poly):
		_beacon_poly.queue_free()
	if _beacon_ring and is_instance_valid(_beacon_ring):
		_beacon_ring.queue_free()
	_beacon_poly = null
	_beacon_ring = null

func _on_workstation_used(_ws_id: String) -> void:
	if _busy:
		return
	var task := _get_current_task()
	if task.is_empty():
		return

	_busy = true
	_set_player_can_move(false)

	if str(task.get("kind", "")) != "gethub_batch":
		if _dialogue_box:
			var picked := {"idx": 0}
			var on_choice := func(idx: int): picked["idx"] = idx
			_dialogue_box.choice_selected.connect(on_choice, CONNECT_ONE_SHOT)
			_dialogue_box.start([{
				"name": "Floor 2 Workstation",
				"text": "Active Shift Task: %s" % str(task.get("mission_text", "")),
				"choices": ["Keep Working", "Abandon Shift (0 Credits)"]
			}])
			await _dialogue_box.dialogue_finished
			if _dialogue_box.choice_selected.is_connected(on_choice):
				_dialogue_box.choice_selected.disconnect(on_choice)
			if picked["idx"] == 1:
				await _abandon_shift()
				return
		_set_player_can_move(true)
		_busy = false
		return

	var cd := get_node_or_null("/root/CharacterData")
	var day := int(cd.endgame_shift_day) if cd else 1
	var diff := str(task.get("difficulty", "medium"))
	var count := int(task.get("ticket_count", 3))
	var done_tickets := int(cd.endgame_shift_tickets_done) if cd else 0
	var tickets := ShiftTicketData.build_gethub_tickets_for_difficulty(diff, day, count, done_tickets)

	var gethub_ui := GETHUB_ISSUES_SCENE.instantiate() as CanvasLayer
	gethub_ui.set("tickets", tickets)
	gethub_ui.connect("ticket_closed", func(_issue_num: int):
		if cd:
			cd.endgame_shift_tickets_done += 1
			_refresh_shift_state(false)
	)
	var batch_res := {"ok": false}
	gethub_ui.connect("finished", func(success: bool, _issue_num: int):
		batch_res["ok"] = success
	, CONNECT_ONE_SHOT)
	get_parent().add_child(gethub_ui)
	await gethub_ui.finished

	if batch_res["ok"]:
		await _advance_shift_task()
	else:
		_set_player_can_move(true)
		_busy = false

func _on_server_rack_used(_is_em: bool) -> void:
	await _try_resolve_field_task("ServerRackInteractable", 3)

func _on_npc_interacted(npc: Node) -> void:
	var task := _get_current_task()
	if str(task.get("kind", "")) == "field" and str(task.get("target_node", "")) == npc.name and int(task.get("floor", 0)) == _floor_num:
		await _try_resolve_field_task(npc.name, _floor_num)
	elif not _busy and _dialogue_box:
		_busy = true
		_set_player_can_move(false)
		_dialogue_box.start([{"name": npc.name.trim_prefix("NPC"), "text": "Swamped with sprint tasks right now — check your Quest HUD!"}])
		await _dialogue_box.dialogue_finished
		_set_player_can_move(true)
		_busy = false

func _try_resolve_field_task(target_name: String, floor_idx: int) -> void:
	if _busy:
		return
	var task := _get_current_task()
	if str(task.get("kind", "")) != "field" or int(task.get("floor", 0)) != floor_idx or str(task.get("target_node", "")) != target_name:
		return

	_busy = true
	_set_player_can_move(false)
	if _dialogue_box:
		_dialogue_box.start(task.get("dialogue", []))
		await _dialogue_box.dialogue_finished

	var solved := await _run_coding_challenge(task.get("challenge", {}))
	if solved:
		await _advance_shift_task()
	else:
		_set_player_can_move(true)
		_busy = false

func _advance_shift_task() -> void:
	var cd := get_node_or_null("/root/CharacterData")
	if not cd:
		_set_player_can_move(true)
		_busy = false
		return

	cd.endgame_shift_task_index += 1
	if cd.endgame_shift_task_index >= cd.endgame_shift_quota:
		_clear_beacon()
		await _complete_shift(cd)
		return

	_refresh_shift_state(true)
	_set_player_can_move(true)
	_busy = false

func _complete_shift(cd: Node) -> void:
	var cfg := ShiftTicketData.get_difficulty_config(cd.endgame_shift_difficulty)
	var base_total: int = cd.endgame_shift_quota * int(cfg["base_per_task"]) + int(cfg["clear_bonus"])
	var mult: float = cd.get_shift_credit_multiplier() if cd.has_method("get_shift_credit_multiplier") else 1.0
	var earned := int(round(float(base_total) * mult))

	cd.add_credits(earned)
	var finished_day: int = cd.endgame_shift_day
	cd.endgame_shift_day += 1
	cd.endgame_shifts_completed += 1
	cd.endgame_shift_active = false
	cd.endgame_espresso_active = false
	cd.endgame_shift_tasks = []
	cd.endgame_shift_task_index = 0

	var sm := get_node_or_null("/root/SaveManager")
	if sm and sm.has_method("save_junior_dev_state"):
		sm.save_junior_dev_state()

	await _show_shift_complete_card(finished_day, str(cfg["label"]), cd.endgame_shift_quota, base_total, earned, mult)
	_return_to_calm_office(cd)

func _abandon_shift() -> void:
	var cd := get_node_or_null("/root/CharacterData")
	if cd:
		cd.endgame_shift_active = false
		cd.endgame_espresso_active = false
		cd.endgame_shift_tasks = []
		cd.endgame_shift_task_index = 0
		var sm := get_node_or_null("/root/SaveManager")
		if sm and sm.has_method("save_junior_dev_state"):
			sm.save_junior_dev_state()
	_return_to_calm_office(cd)

func _return_to_calm_office(cd: Node) -> void:
	var return_scene := str(cd.endgame_return_scene) if cd and not str(cd.endgame_return_scene).is_empty() else DEFAULT_RETURN_SCENE
	var return_pos: Vector2 = Vector2(360, 120)
	if cd and bool(cd.get("endgame_has_return_pos")):
		return_pos = cd.endgame_return_pos
	_set_player_can_move(true)
	_busy = false
	var st := get_node_or_null("/root/SceneTransition")
	if st and st.has_method("transition_to_scene"):
		st.transition_to_scene(return_scene, return_pos, "none", 0.6, 0.6)
	else:
		get_tree().change_scene_to_file(return_scene)

func _count_completed_units(cd: Node) -> int:
	var units := 0
	for i in range(cd.endgame_shift_task_index):
		if i < cd.endgame_shift_tasks.size():
			var t: Dictionary = cd.endgame_shift_tasks[i]
			if str(t.get("kind", "")) == "gethub_batch":
				units += int(t.get("ticket_count", 1))
			else:
				units += 1
	var cur := _get_current_task()
	if str(cur.get("kind", "")) == "gethub_batch":
		units += int(cd.endgame_shift_tickets_done)
	return units

func _run_coding_challenge(data: Dictionary) -> bool:
	var layer := CanvasLayer.new()
	layer.layer = 55
	get_tree().current_scene.add_child(layer)

	var ui := CODING_UI_SCENE.instantiate()
	layer.add_child(ui)
	ui.activity_mode = "dlc"
	ui.load_challenge(data)
	if ui.has_method("is_intro_active") and ui.is_intro_active():
		await ui.intro_dismissed

	var res := {"ok": false}
	ui.challenge_completed.connect(func(success: bool, _id: String): res["ok"] = success, CONNECT_ONE_SHOT)
	await ui.challenge_completed
	layer.queue_free()
	return res["ok"]

func _show_shift_complete_card(day: int, diff_label: String, quota: int, base_total: int, earned: int, mult: float) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 75
	get_tree().current_scene.add_child(layer)

	var card := PanelContainer.new()
	card.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	card.offset_left = -250
	card.offset_right = 250
	card.offset_top = -140
	card.offset_bottom = 140
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.055, 0.08, 0.145, 0.98)
	st.border_color = Color(0.36, 0.85, 0.56, 0.95)
	st.set_border_width_all(2)
	st.set_corner_radius_all(12)
	st.set_content_margin_all(20)
	card.add_theme_stylebox_override("panel", st)
	layer.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	card.add_child(vb)

	var title := Label.new()
	title.text = "✅  SHIFT COMPLETE — DAY %d (%s)" % [day, diff_label]
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", PIXEL_FONT)
	title.add_theme_font_size_override("font_size", 19)
	title.add_theme_color_override("font_color", Color(0.58, 0.95, 0.72))
	vb.add_child(title)

	var body := Label.new()
	var bonus_pct := int(round((mult - 1.0) * 100.0))
	var bonus_line := "Desk Upgrade Multiplier: +%d%%\n" % bonus_pct if bonus_pct > 0 else ""
	body.text = "%d/%d Shift Tasks Completed\nBase Payout: %d Credits\n%sTotal Earned: +%d Credits\n\nReturning to your Floor 2 Desk..." % [quota, quota, base_total, bonus_line, earned]
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_theme_font_override("font", PIXEL_FONT)
	body.add_theme_font_size_override("font_size", 13)
	body.add_theme_color_override("font_color", Color(0.90, 0.95, 1.0))
	vb.add_child(body)

	var btn := Button.new()
	btn.text = "Clock Out →"
	btn.custom_minimum_size = Vector2(160, 36)
	btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn.add_theme_font_override("font", PIXEL_FONT)
	btn.add_theme_font_size_override("font_size", 14)
	vb.add_child(btn)

	await btn.pressed
	layer.queue_free()
