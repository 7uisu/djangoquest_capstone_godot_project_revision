# end_game_office_controller.gd — Calm free-roam Junior Developer RPG office, DLC Modules & Hub
extends Node

const FLOOR_SCENES := {
	"ground": "res://Scenes/End Game Office/office_floor_ground.tscn",
	"second": "res://Scenes/End Game Office/office_floor_2.tscn",
	"third": "res://Scenes/End Game Office/office_floor_3.tscn"
}
const SHIFT_START_SCENE := "res://Scenes/End Game Office/Shift/shift_office_2.tscn"
const DESK_UI_SCENE := preload("res://Scenes/UI/developer_desk_ui.tscn")
const CODING_UI_SCENE := preload("res://Scenes/Games/coding_challenge_ui.tscn")
const CHALLENGE_PICKER_SCENE := preload("res://Scenes/Games/challenge_picker_ui.tscn")
const PR_REVIEW_SCENE := preload("res://Scenes/UI/gethub_pull_request_ui.tscn")
const SHOP_UI_SCENE := preload("res://Scenes/UI/shop_ui.tscn")
const PIXEL_FONT := preload("res://Textures/Fonts/Pixelify_Sans/PixelifySans-VariableFont_wght.ttf")
const ShiftTicketData = preload("res://Scripts/Ch3/shift_ticket_data.gd")
const DlcOfficeData = preload("res://Scripts/Ch3/dlc_office_data.gd")

const EPILOGUE_LINES := {
	"NPCAugustCreed": [
		{"name": "August Creed", "text": "Welcome back, Junior Developer. That Blue Badge looks right at home on you."},
		{"name": "August Creed", "text": "Check your Career & Module Roadmap anytime, or head to Floor 2 Backend Desk for an On-Call Shift."}
	],
	"NPCIvanaDanielaGabani": [
		{"name": "Ivana Daniela Gabani", "text": "You earned your seat here through clean architecture and accountability."},
		{"name": "Ivana Daniela Gabani", "text": "Clear all 5 DLC Modules or 4+ Shifts and talk to me on Floor 3 for your Promotion Exam."}
	],
	"NPCKendraBarba": [
		{"name": "Kendra Barba", "text": "Welcome to DJQ Corp Reception! Check in once per shift day for your daily perk."}
	],
	"NPCKennaLouisaArizobal": [
		{"name": "Kenna Louisa Arizobal", "text": "Glad to have you on the backend team! Talk to me on Floor 2 for Backend DLC Modules 1 & 3."}
	],
	"NPCAbelAbendano": [
		{"name": "Abel Abendaño", "text": "Talk to me on Floor 2 when you're ready for DLC Module 2: DRF Serializers & Validation!"}
	],
	"NPCDivinoCinaon": [
		{"name": "Divino Cinaon", "text": "Check the Floor 3 Shop before clocking in, or talk to me on Floor 3 for DLC Module 4!"}
	],
	"NPCTercioMateoRamos": [
		{"name": "Tercio Mateo Ramos", "text": "Need coding gear or buffs before your shift? Talk to me on Floor 3 to open the Shop!"}
	],
	"NPCJuliaRoa": [
		{"name": "Julia Roa", "text": "Talk to me on Floor 3 when you're ready for DLC Module 5: Production Security!"}
	],
	"NPCMarioEllanCruz": [
		{"name": "Mario Ellan Cruz", "text": "Thanks for keeping our school portal reliable. Let me know if the kiosk ever slows down!"}
	]
}

const HUB_ROLES := [
	"NPCAugustCreed",
	"NPCKendraBarba",
	"NPCHannaLuisaPaday",
	"NPCCelestinaBalon",
	"NPCAlexaApuyan",
	"NPCKennaLouisaArizobal",
	"NPCAbelAbendano",
	"NPCLukaNeri",
	"NPCDivinoCinaon",
	"NPCTercioMateoRamos",
	"NPCJuliaRoa",
	"NPCIvanaDanielaGabani"
]

var _busy: bool = false
var _desk_ui: CanvasLayer = null
var _dialogue_box: Node = null

func _ready() -> void:
	var cd := get_node_or_null("/root/CharacterData")
	if cd:
		cd.junior_dev_mode_active = true
		cd.endgame_shift_active = false
		if cd.endgame_has_return_pos:
			var scene_path := str(get_tree().current_scene.scene_file_path)
			if scene_path == cd.endgame_return_scene:
				var p := _find_player()
				if p:
					p.global_position = cd.endgame_return_pos
				cd.endgame_has_return_pos = false
				cd.endgame_return_pos = Vector2.ZERO

	_dialogue_box = _find_dialogue_box()
	_configure_elevators()
	_configure_workstations()
	_configure_npcs()
	_update_hud()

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
			node.override_ground_floor_scene = FLOOR_SCENES["ground"]
			node.override_2nd_floor_scene = FLOOR_SCENES["second"]
			node.override_3rd_floor_scene = FLOOR_SCENES["third"]

func _configure_workstations() -> void:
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

func _configure_npcs() -> void:
	var root := get_parent()
	if not root:
		return
	var npcs: Array[Node] = []
	_find_npcs(root, npcs)
	for npc in npcs:
		if npc.name in HUB_ROLES:
			npc.set_meta("lesson_controller", self)
			npc.set_meta("ch3_narrative_role", npc.name)
		elif EPILOGUE_LINES.has(npc.name):
			var lines: Array = EPILOGUE_LINES[npc.name]
			if "dialogue_line_1" in npc:
				npc.dialogue_line_1 = str(lines[0].get("text", "")) if lines.size() > 0 else ""
			if "dialogue_line_2" in npc:
				npc.dialogue_line_2 = str(lines[1].get("text", "")) if lines.size() > 1 else ""
			for prop in ["dialogue_line_3", "dialogue_line_4", "dialogue_line_5", "second_visit_dialogue", "reminder_dialogue", "optional_choice_prompt"]:
				if prop in npc:
					npc.set(prop, "")

func _find_npcs(node: Node, out: Array[Node]) -> void:
	if node.name.begins_with("NPC") and node.has_method("interact"):
		out.append(node)
	for c in node.get_children():
		_find_npcs(c, out)

func _find_by_signal(node: Node, sig: String, out: Array[Node]) -> void:
	if node.has_signal(sig):
		out.append(node)
	for c in node.get_children():
		_find_by_signal(c, sig, out)

func _update_hud() -> void:
	var qm := get_node_or_null("/root/QuestManager")
	var cd := get_node_or_null("/root/CharacterData")
	var day := int(cd.get("endgame_shift_day")) if cd and cd.get("endgame_shift_day") != null else 1
	var mods: int = cd.endgame_modules_cleared.size() if cd else 0
	var rank: String = cd.get_dev_rank_title() if cd and cd.has_method("get_dev_rank_title") else "Junior Dev"
	var mastery: String = " ★ Backend Master" if (cd and cd.has_method("has_backend_mastery") and cd.has_backend_mastery()) else ""
	if qm and qm.has_method("set_quest"):
		qm.set_quest("endgame_freeroam", "[%s%s] Office (Day %d · Modules %d/5) — Talk to Mentors or [F] 2nd Floor Backend Desk." % [rank, mastery, day, mods], "BackendWorkstation", "2nd Floor")

# ─── NPC Hub & DLC Routing ───────────────────────────────────────────────────

func _on_ch3_narrative_interacted(npc: Node) -> void:
	if _busy:
		return
	_busy = true
	_set_player_can_move(false)

	match npc.name:
		"NPCAugustCreed":
			await _handle_august_career_board()
		"NPCKendraBarba":
			await _handle_kendra_reception()
		"NPCHannaLuisaPaday":
			await _handle_hanna_learning_and_espresso()
		"NPCCelestinaBalon":
			await _handle_celestina_challenge_mode()
		"NPCAlexaApuyan":
			await _handle_alexa_traceback_warmup()
		"NPCLukaNeri":
			await _handle_luka_pr_review()
		"NPCIvanaDanielaGabani":
			await _handle_ivana_promotion_exam()
		"NPCTercioMateoRamos":
			await _handle_tercio_shop()
		"NPCKennaLouisaArizobal", "NPCAbelAbendano", "NPCDivinoCinaon", "NPCJuliaRoa":
			await _handle_mentor_npc(npc.name)

	_update_hud()
	_set_player_can_move(true)
	_busy = false

func _ask_choice(speaker: String, prompt: String, choices: Array, hints: Array = [], steps_text: String = "") -> int:
	if not _dialogue_box:
		return -1
	var hint_index := 0
	while true:
		var visible_choices: Array = choices.duplicate()
		var has_hint_option := hint_index < hints.size()
		if has_hint_option:
			visible_choices.append("Show Hint")
		var picked := {"idx": -1}
		var cb := func(idx: int): picked["idx"] = idx
		_dialogue_box.choice_selected.connect(cb, CONNECT_ONE_SHOT)
		var lines: Array = []
		if not steps_text.is_empty():
			lines.append({"name": speaker, "text": steps_text})
		lines.append({"name": speaker, "text": prompt, "choices": visible_choices})
		_dialogue_box.start(lines)
		await _dialogue_box.dialogue_finished
		if _dialogue_box.choice_selected.is_connected(cb):
			_dialogue_box.choice_selected.disconnect(cb)
		if has_hint_option and picked["idx"] == choices.size():
			await _say(speaker, "Hint %d: %s" % [hint_index + 1, str(hints[hint_index])])
			hint_index += 1
			continue
		return int(picked["idx"])
	return -1

func _say(speaker: String, text: String) -> void:
	if not _dialogue_box:
		return
	_dialogue_box.start([{"name": speaker, "text": text}])
	await _dialogue_box.dialogue_finished

# ─── 1. August: Career & Module Roadmap ──────────────────────────────────────

func _handle_august_career_board() -> void:
	var cd := get_node_or_null("/root/CharacterData")
	if not cd:
		return
	var rank: String = cd.get_dev_rank_title()
	var shifts: int = cd.endgame_shifts_completed
	var mods: int = cd.endgame_modules_cleared.size()
	var upgrades: int = 0
	for k in cd.endgame_desk_upgrades.keys():
		if bool(cd.endgame_desk_upgrades[k]):
			upgrades += 1
	var badge_lbl := "★ Backend Master" if cd.has_backend_mastery() else "Locked (Clear Module 5)"
	var summary := "Rank: %s\nBadge: %s\nShifts Completed: %d\nDLC Modules Cleared: %d/5\nDesk Upgrades: %d/10\nCredits: %d" % [rank, badge_lbl, shifts, mods, upgrades, cd.credits]
	var choice := await _ask_choice("August Creed · Career Board", summary, ["View DLC Module Roadmap", "Close"])
	if choice == 0:
		var lines := ""
		for m in DlcOfficeData.MODULES:
			var mid := str(m["id"])
			var status := "✓ Cleared" if cd.endgame_modules_cleared.has(mid) else ("▶ Available" if DlcOfficeData.is_module_unlocked(mid, cd.endgame_modules_cleared) else "🔒 Locked")
			lines += "%s — %s (%s)\n" % [str(m["title"]), status, str(m["floor_name"])]
		await _say("DLC Backend Roadmap", lines.strip_edges())

# ─── 2. Kendra: Daily Check-In + Floor Directory ─────────────────────────────

func _handle_kendra_reception() -> void:
	var cd := get_node_or_null("/root/CharacterData")
	var can_checkin: bool = cd != null and int(cd.endgame_last_checkin_day) < int(cd.endgame_shift_day)
	var checkin_lbl := "Claim Daily Check-In (+25 Credits)" if can_checkin else "Daily Check-In (Claimed Today ✓)"
	var c := await _ask_choice("Kendra Barba · Reception", "Welcome to DJQ Corp! How can I help?", [checkin_lbl, "Floor Directory", "Never mind"])
	if c == 0:
		if can_checkin:
			cd.endgame_last_checkin_day = cd.endgame_shift_day
			cd.add_credits(25)
			var sm := get_node_or_null("/root/SaveManager")
			if sm and sm.has_method("save_junior_dev_state"):
				sm.save_junior_dev_state()
			await _say("Kendra Barba", "Checked in for Day %d! Added +25 Credits to your account." % cd.endgame_shift_day)
		else:
			await _say("Kendra Barba", "You already claimed today's check-in! Finish a Shift on Floor 2 to advance to the next day.")
	elif c == 1:
		await _say("DJQ Corp Floor Guide", "Ground Floor: Learning Mode & Espresso (Hanna), Challenge Drills & Traceback Warm-Up (Celestina & Alexa).\n2nd Floor: Backend Desk (Start Shift/Upgrades), Modules 1-3 (Kenna & Abel), PR Review (Luka).\n3rd Floor: Shop (Tercio), Module 4 (Divino), Module 5 (Julia), Promotion Exam (Ivana).")

# ─── 3. Hanna: Learning Mode + Breakroom Espresso ────────────────────────────

func _handle_hanna_learning_and_espresso() -> void:
	var cd := get_node_or_null("/root/CharacterData")
	var esp_lbl := "Grab Free Shift Espresso (+15% Shift Speed)" if (cd and not cd.endgame_espresso_active) else "Shift Espresso Active ✓"
	var c := await _ask_choice("Hanna Luisa Paday · Lounge", "Need a refresher or a caffeine boost before clocking in?", ["Open Learning Mode (Review Professors)", esp_lbl, "Back"])
	if c == 0 and cd:
		cd.learning_return_scene = str(get_tree().current_scene.scene_file_path)
		var st := get_node_or_null("/root/SceneTransition")
		if st and st.has_method("transition_to_scene"):
			st.transition_to_scene("res://Scenes/UI/learning_mode.tscn", Vector2.ZERO, "none", 0.4, 0.4)
		else:
			get_tree().change_scene_to_file("res://Scenes/UI/learning_mode.tscn")
	elif c == 1 and cd:
		if not cd.endgame_espresso_active:
			cd.endgame_espresso_active = true
			var sm := get_node_or_null("/root/SaveManager")
			if sm and sm.has_method("save_junior_dev_state"):
				sm.save_junior_dev_state()
			await _say("Hanna Luisa Paday", "Fresh espresso ready! You'll move +15% faster on your next On-Call Shift.")
		else:
			await _say("Hanna Luisa Paday", "You're already caffeinated for your next shift!")

# ─── 4. Celestina: Challenge Mode Picker ─────────────────────────────────────

func _handle_celestina_challenge_mode() -> void:
	var c := await _ask_choice("Celestina Balon · QA Room", "Want to sharpen your skills with standalone coding drills?", ["Open Challenge Mode", "Not right now"])
	if c == 0:
		var picker := CHALLENGE_PICKER_SCENE.instantiate()
		get_tree().current_scene.add_child(picker)
		await picker.tree_exited

# ─── 5. Alexa: QA Traceback Warm-Up ──────────────────────────────────────────

func _handle_alexa_traceback_warmup() -> void:
	var cd := get_node_or_null("/root/CharacterData")
	if not cd:
		return
	if cd.endgame_last_warmup_day >= cd.endgame_shift_day:
		await _say("Alexa Apuyan · QA", "Nice job on today's traceback warm-up! Come back after your next Shift.")
		return
	var q: Dictionary = DlcOfficeData.TRACEBACK_WARMUPS[cd.endgame_shift_day % DlcOfficeData.TRACEBACK_WARMUPS.size()]
	var picked := await _ask_choice("Alexa Apuyan · QA Warm-Up", str(q["prompt"]), q["choices"], q.get("hints", []), str(q.get("steps", "")))
	if picked == int(q["correct"]):
		cd.endgame_last_warmup_day = cd.endgame_shift_day
		cd.add_credits(15)
		var sm := get_node_or_null("/root/SaveManager")
		if sm and sm.has_method("save_junior_dev_state"):
			sm.save_junior_dev_state()
		await _say("Alexa Apuyan", "Correct! %s (+15 Credits)" % str(q["explain"]))
	elif picked >= 0:
		await _say("Alexa Apuyan", "Not quite. %s" % str(q.get("feedback_fail", "Review the exception details and try again next time.")))

# ─── 6. Luka: Pull Request Review ────────────────────────────────────────────

func _handle_luka_pr_review() -> void:
	var cd := get_node_or_null("/root/CharacterData")
	if not cd:
		return
	if cd.endgame_last_pr_day >= cd.endgame_shift_day:
		await _say("Luka Neri · Floor 2", "Thanks for reviewing my PR today! I'll have another one ready next shift day.")
		return
	var pr: Dictionary = DlcOfficeData.PR_REVIEWS[cd.endgame_shift_day % DlcOfficeData.PR_REVIEWS.size()]
	var pr_ui := PR_REVIEW_SCENE.instantiate() as CanvasLayer
	pr_ui.set("pr_number", int(pr["pr_number"]))
	pr_ui.set("pr_title", str(pr["pr_title"]))
	pr_ui.set("author_name", str(pr["author_name"]))
	pr_ui.set("author_role", str(pr["author_role"]))
	pr_ui.set("branch_target", str(pr["branch_target"]))
	pr_ui.set("description", str(pr["description"]))
	pr_ui.set("checklist", PackedStringArray(pr["checklist"]))
	pr_ui.set("diff_content", str(pr["diff_content"]))
	pr_ui.set("review_steps_text", str(pr.get("review_steps", "Review the overview and diff before submitting.")))
	pr_ui.set("review_hints", PackedStringArray(pr.get("review_hints", [])))
	pr_ui.set("require_diff_review", true)
	var res := {"done": false, "approved": false}
	pr_ui.connect("pr_reviewed", func(approved: bool, _num: int, _comment: String):
		res["done"] = true
		res["approved"] = approved
		pr_ui.queue_free()
	, CONNECT_ONE_SHOT)
	pr_ui.connect("closed", func():
		res["done"] = false
		pr_ui.queue_free()
	, CONNECT_ONE_SHOT)
	get_tree().current_scene.add_child(pr_ui)
	await pr_ui.tree_exited

	if res["done"]:
		if bool(res["approved"]) == bool(pr["should_approve"]):
			cd.endgame_last_pr_day = cd.endgame_shift_day
			cd.add_credits(30)
			var sm := get_node_or_null("/root/SaveManager")
			if sm and sm.has_method("save_junior_dev_state"):
				sm.save_junior_dev_state()
			await _say("Luka Neri", str(pr["feedback_pass"]))
		else:
			await _say("Luka Neri", str(pr["feedback_fail"]))

# ─── 6b. Tercio: Floor 3 Shop ─────────────────────────────────────────────────

func _handle_tercio_shop() -> void:
	var shop := SHOP_UI_SCENE.instantiate()
	get_tree().current_scene.add_child(shop)
	if shop.has_method("open"):
		shop.open()
	if shop.has_signal("shop_closed"):
		await shop.shop_closed
	if is_instance_valid(shop):
		shop.queue_free()

# ─── 7. Ivana: Promotion Exam ────────────────────────────────────────────────

func _handle_ivana_promotion_exam() -> void:
	var cd := get_node_or_null("/root/CharacterData")
	if not cd:
		return
	if cd.endgame_promotion_rank == "Senior Dev":
		await _say("Ivana Daniela Gabani", "You're already a certified Senior Dev at DJQ Corp. Keep mentoring the team!")
		return
	var target_rank := "Senior Dev" if cd.endgame_modules_cleared.size() >= 5 else ("Mid Dev" if int(cd.endgame_shifts_completed) >= 4 else "")
	if target_rank.is_empty():
		await _say("Ivana Daniela Gabani", "Complete all 5 DLC Modules or 4+ Shifts first (%d/5 modules, %d/4 shifts) to unlock the Promotion Exam." % [cd.endgame_modules_cleared.size(), cd.endgame_shifts_completed])
		return
	if cd.endgame_promotion_rank == "Mid Dev" and target_rank == "Mid Dev":
		await _say("Ivana Daniela Gabani", "You're already Mid Dev! Clear all 5 DLC Modules (%d/5) to qualify for the Senior Dev Promotion Exam." % cd.endgame_modules_cleared.size())
		return
	var c := await _ask_choice("Ivana Daniela Gabani · Promotion Exam", "Ready for your 3-question %s Promotion Defense?" % target_rank, ["Start Promotion Exam", "Not yet"])
	if c != 0:
		return
	var score := 0
	for q in DlcOfficeData.PROMOTION_EXAM:
		var picked := await _ask_choice("Promotion Defense", str(q["prompt"]), q["choices"], q.get("hints", []), str(q.get("steps", "")))
		if picked == int(q["correct"]):
			score += 1
			await _say("Promotion Defense", "Correct. %s" % str(q.get("explain", "")))
		elif picked >= 0:
			await _say("Promotion Defense", "Not quite. %s" % str(q.get("feedback_fail", "Review this Django concept before your next attempt.")))
	if score == DlcOfficeData.PROMOTION_EXAM.size():
		cd.endgame_promotion_rank = target_rank
		cd.add_credits(100)
		var sm := get_node_or_null("/root/SaveManager")
		if sm and sm.has_method("save_junior_dev_state"):
			sm.save_junior_dev_state()
		await _say("Ivana Daniela Gabani", "3/3 Passed! You are officially promoted to %s! (+100 Credits)" % cd.endgame_promotion_rank)
	else:
		await _say("Ivana Daniela Gabani", "You scored %d/3. Review the DLC modules and try the Promotion Exam again!" % score)

# ─── 8. Sequential DLC Modules (Play & Replay per Mentor NPC) ─────────────────

func _handle_mentor_npc(npc_name: String) -> void:
	var cd := get_node_or_null("/root/CharacterData")
	if not cd:
		return
	var mods := DlcOfficeData.get_modules_for_npc(npc_name)
	if mods.is_empty():
		return
	var choices: Array = []
	for m in mods:
		var mid := str(m["id"])
		if cd.endgame_modules_cleared.has(mid):
			choices.append("✓ Replay %s" % str(m["title"]))
		elif DlcOfficeData.is_module_unlocked(mid, cd.endgame_modules_cleared):
			choices.append("▶ Start %s (+%d Cr)" % [str(m["title"]), int(m["reward"])])
		else:
			choices.append("🔒 %s (Clear Module %d first)" % [str(m["title"]), int(m["order"]) - 1])
	choices.append("Back")

	var speaker := str(mods[0]["mentor_name"])
	var picked := await _ask_choice(speaker, "Select a Junior Backend DLC Module:", choices)
	if picked < 0 or picked >= mods.size():
		return
	var mod: Dictionary = mods[picked]
	var mod_id := str(mod["id"])
	if not DlcOfficeData.is_module_unlocked(mod_id, cd.endgame_modules_cleared) and not cd.endgame_modules_cleared.has(mod_id):
		await _say(speaker, "Complete Module %d first before starting %s!" % [int(mod["order"]) - 1, str(mod["title"])])
		return

	var proceed := await _show_module_slides(mod)
	if not proceed:
		return
	var passed := await _run_coding_challenge(mod["challenge"])
	if passed:
		var first_clear: bool = not cd.endgame_modules_cleared.has(mod_id)
		if first_clear:
			cd.endgame_modules_cleared.append(mod_id)
			cd.add_credits(int(mod["reward"]))
			var sm := get_node_or_null("/root/SaveManager")
			if sm and sm.has_method("save_junior_dev_state"):
				sm.save_junior_dev_state()
			await _say(speaker, "%s Cleared! +%d Credits! Next module unlocked." % [str(mod["title"]), int(mod["reward"])])
		else:
			await _say(speaker, "%s Review Complete!" % str(mod["title"]))

func _show_module_slides(mod: Dictionary) -> bool:
	var slides: Array = mod.get("slides", [])
	var idx := 0
	var layer := CanvasLayer.new()
	layer.layer = 70
	get_tree().current_scene.add_child(layer)

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(dim)

	var card := PanelContainer.new()
	card.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	card.offset_left = -280
	card.offset_right = 280
	card.offset_top = -170
	card.offset_bottom = 170
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.06, 0.09, 0.16, 0.98)
	st.border_color = Color(0.36, 0.65, 0.96, 0.95)
	st.set_border_width_all(2)
	st.set_corner_radius_all(12)
	st.set_content_margin_all(22)
	card.add_theme_stylebox_override("panel", st)
	layer.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	card.add_child(vb)

	var title := Label.new()
	title.text = "%s — %s" % [str(mod["title"]), str(mod["subtitle"])]
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", PIXEL_FONT)
	title.add_theme_font_size_override("font_size", 16)
	title.add_theme_color_override("font_color", Color(0.58, 0.86, 1.0))
	vb.add_child(title)

	var body := Label.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_override("font", PIXEL_FONT)
	body.add_theme_font_size_override("font_size", 14)
	body.add_theme_color_override("font_color", Color(0.93, 0.96, 1.0))
	vb.add_child(body)

	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 12)
	vb.add_child(hb)

	var prev_btn := Button.new()
	prev_btn.text = "← Prev"
	prev_btn.custom_minimum_size = Vector2(100, 34)
	var next_btn := Button.new()
	next_btn.custom_minimum_size = Vector2(150, 34)
	var close_btn := Button.new()
	close_btn.text = "Close"
	close_btn.custom_minimum_size = Vector2(90, 34)
	hb.add_child(prev_btn)
	hb.add_child(next_btn)
	hb.add_child(close_btn)

	var res := {"done": false, "start_check": false}
	var refresh := func():
		body.text = "[Slide %d/%d]\n\n%s" % [idx + 1, slides.size(), str(slides[idx])]
		prev_btn.disabled = idx <= 0
		next_btn.text = "Start Check →" if idx >= slides.size() - 1 else "Next →"
	refresh.call()

	prev_btn.pressed.connect(func():
		if idx > 0:
			idx -= 1
			refresh.call()
	)
	next_btn.pressed.connect(func():
		if idx < slides.size() - 1:
			idx += 1
			refresh.call()
		else:
			res["done"] = true
			res["start_check"] = true
			layer.queue_free()
	)
	close_btn.pressed.connect(func():
		res["done"] = true
		res["start_check"] = false
		layer.queue_free()
	)
	await layer.tree_exited
	return res["start_check"]

func _run_coding_challenge(data: Dictionary) -> bool:
	var layer := CanvasLayer.new()
	layer.layer = 75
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

# ─── Floor 2 Backend Desk (DeveloperDeskUI + Difficulty Picker) ──────────────

func _on_workstation_used(_ws_id: String) -> void:
	if _busy or (_desk_ui and is_instance_valid(_desk_ui)):
		return
	_busy = true
	_set_player_can_move(false)

	var cd := get_node_or_null("/root/CharacterData")
	var day := int(cd.endgame_shift_day) if cd else 1
	var credits := int(cd.credits) if cd else 0
	var upgrades: Dictionary = cd.endgame_desk_upgrades if cd else {}

	_desk_ui = DESK_UI_SCENE.instantiate() as CanvasLayer
	get_tree().current_scene.add_child(_desk_ui)
	if _desk_ui.has_method("set_day"):
		_desk_ui.set_day(day)
	if _desk_ui.has_method("set_currency"):
		_desk_ui.set_currency(credits)
	if _desk_ui.has_method("set_owned_upgrades"):
		_desk_ui.set_owned_upgrades(upgrades)

	_desk_ui.connect("upgrade_purchased", func(item_id: String, cost: int):
		if cd and cd.spend_credits(cost):
			cd.endgame_desk_upgrades[item_id] = true
			var sm := get_node_or_null("/root/SaveManager")
			if sm and sm.has_method("save_junior_dev_state"):
				sm.save_junior_dev_state()
	)
	_desk_ui.connect("tickets_requested", _on_desk_start_shift_pressed)
	_desk_ui.connect("close_requested", func():
		if is_instance_valid(_desk_ui):
			_desk_ui.queue_free()
		_desk_ui = null
		_set_player_can_move(true)
		_busy = false
	)

func _on_desk_start_shift_pressed() -> void:
	var picker := _build_difficulty_picker()
	if is_instance_valid(_desk_ui):
		_desk_ui.add_child(picker)
	else:
		get_tree().current_scene.add_child(picker)

func _build_difficulty_picker() -> CanvasLayer:
	var layer := CanvasLayer.new()
	layer.layer = 95

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(dim)

	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.offset_left = -260
	panel.offset_right = 260
	panel.offset_top = -175
	panel.offset_bottom = 175
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.06, 0.09, 0.16, 0.98)
	st.border_color = Color(0.36, 0.60, 0.96, 0.95)
	st.set_border_width_all(2)
	st.set_corner_radius_all(12)
	st.set_content_margin_all(20)
	panel.add_theme_stylebox_override("panel", st)
	layer.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	panel.add_child(vb)

	var title := Label.new()
	title.text = "SELECT ON-CALL SHIFT DIFFICULTY"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", PIXEL_FONT)
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", Color(0.92, 0.96, 1.0))
	vb.add_child(title)

	var tiers := [
		["easy", "EASY  ·  4 Tasks (2 Field + 2 GetHub)", "Short Django basics  ·  ~120 Base Credits", Color(0.22, 0.65, 0.42)],
		["medium", "MEDIUM  ·  5 Tasks (2 Field + 3 GetHub)", "Mixed Django & DRF  ·  ~275 Base Credits", Color(0.24, 0.48, 0.85)],
		["hard", "HARD  ·  6 Tasks (3 Field + 3 GetHub)", "Complex Django/DRF  ·  ~480 Base Credits", Color(0.78, 0.28, 0.32)]
	]
	for t in tiers:
		var btn := Button.new()
		btn.text = "%s\n%s" % [t[1], t[2]]
		btn.custom_minimum_size = Vector2(0, 56)
		btn.add_theme_font_override("font", PIXEL_FONT)
		btn.add_theme_font_size_override("font_size", 13)
		var bst := StyleBoxFlat.new()
		bst.bg_color = Color(0.10, 0.14, 0.24, 0.95)
		bst.border_color = t[3]
		bst.set_border_width_all(2)
		bst.set_corner_radius_all(8)
		btn.add_theme_stylebox_override("normal", bst)
		var diff_id: String = t[0]
		btn.pressed.connect(func():
			layer.queue_free()
			_start_shift_with_difficulty(diff_id)
		)
		vb.add_child(btn)

	var cancel := Button.new()
	cancel.text = "Cancel"
	cancel.custom_minimum_size = Vector2(120, 32)
	cancel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	cancel.add_theme_font_override("font", PIXEL_FONT)
	cancel.pressed.connect(func(): layer.queue_free())
	vb.add_child(cancel)

	return layer

func _start_shift_with_difficulty(difficulty: String) -> void:
	var cd := get_node_or_null("/root/CharacterData")
	var p := _find_player()
	var spawn_pos := p.global_position if p else Vector2(360, 120)
	if cd:
		var plan := ShiftTicketData.generate_shift_tasks(difficulty, cd.endgame_shift_day)
		cd.endgame_shift_difficulty = difficulty
		cd.endgame_shift_tasks = plan["tasks"]
		cd.endgame_shift_task_index = 0
		cd.endgame_shift_tickets_done = 0
		cd.endgame_shift_quota = int(plan["quota"])
		cd.endgame_shift_active = true
		cd.endgame_return_scene = FLOOR_SCENES["second"]
		cd.endgame_return_pos = spawn_pos
		cd.endgame_has_return_pos = true

	if is_instance_valid(_desk_ui):
		_desk_ui.queue_free()
	_desk_ui = null
	_set_player_can_move(true)
	_busy = false

	var st := get_node_or_null("/root/SceneTransition")
	if st and st.has_method("transition_to_scene"):
		st.transition_to_scene(SHIFT_START_SCENE, spawn_pos, "none", 0.5, 0.5)
	else:
		get_tree().change_scene_to_file(SHIFT_START_SCENE)
