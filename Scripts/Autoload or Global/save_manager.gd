# scripts/Autoload or Global/save_manager.gd
# Save system: one guest save plus one local cache per logged-in account.
extends Node

const GUEST_SAVE_FILE: String = "user://guest_save.json"
const LEGACY_ACCOUNT_SAVE_FILE: String = "user://account_save.json"
const JUNIOR_DEV_GUEST_FILE: String = "user://junior_dev_save.json"

signal save_completed(success: bool, message: String)
signal load_completed(success: bool)
signal cloud_save_checked(has_cloud_save: bool)
signal cloud_sync_status_changed(pending: bool)

# Set to true while a cloud download is in progress (used by main menu)
var _cloud_check_in_progress: bool = false
var _cloud_save_data: Dictionary = {}
var _waiting_for_save_upload: bool = false
var _blocking_save_overlay = null
var _blocking_save_previous_pause: bool = false

# ─── Public API ──────────────────────────────────────────────────────────────

func save_game(block_player: bool = false, blocking_message: String = "Saving progress...", scene_path_override: String = "") -> void:
	var cd = get_node_or_null("/root/CharacterData")
	if not cd:
		emit_signal("save_completed", false, "CharacterData not found.")
		return
	if "junior_dev_mode_active" in cd and cd.junior_dev_mode_active:
		save_junior_dev_state()
		emit_signal("save_completed", true, "Junior Dev progress saved.")
		return

	var save_data: Dictionary = cd.to_save_dict()
	save_data["cloud_sync_pending"] = ApiManager.is_logged_in()
	if ApiManager.is_logged_in():
		save_data["api_username"] = ApiManager.get_username()
	else:
		save_data["api_username"] = ""
	# Add scene path so we can restore position
	var current = get_tree().current_scene
	if not scene_path_override.is_empty():
		save_data["current_scene_path"] = scene_path_override
	elif current:
		save_data["current_scene_path"] = current.scene_file_path
	else:
		save_data["current_scene_path"] = save_data.get("current_scene_path", "res://Scenes/Ch1/school_map.tscn")
	save_data["timestamp"] = Time.get_unix_time_from_system()

	# Save tracked quest
	var qm = get_node_or_null("/root/QuestManager")
	if qm:
		save_data["tracked_quest_id"] = qm.tracked_quest_id

	# Save player position within the scene
	var players = get_tree().get_nodes_in_group("player")
	if not players.is_empty():
		var player = players[0] as Node2D
		if player:
			save_data["player_x"] = player.global_position.x
			save_data["player_y"] = player.global_position.y

	# Serialize inventory items (excluding non-serializable Texture2D)
	var inv = get_node_or_null("/root/InventoryManager")
	if inv:
		var inv_items: Array = []
		for item in inv.get_items():
			var ipath = ""
			if item.get("icon") and item["icon"] is Texture2D:
				ipath = item["icon"].resource_path
			inv_items.append({
				"id": item["id"],
				"name": item["name"],
				"description": item.get("description", ""),
				"quantity": item.get("quantity", 1),
				"icon_path": ipath
			})
		save_data["inventory"] = inv_items

	# Write to the correct local file
	var file_path: String = _get_save_path()
	var ok = _write_json(file_path, save_data)
	if not ok:
		emit_signal("save_completed", false, "Failed to write save file.")
		return
	if ApiManager.is_logged_in():
		emit_signal("cloud_sync_status_changed", true)

	# If logged in, also upload to the cloud
	if ApiManager.is_logged_in():
		_waiting_for_save_upload = true
		if block_player:
			_show_blocking_save_overlay(blocking_message)
		print("SaveManager: Game saved to %s; waiting for online sync." % file_path)
		emit_signal("save_completed", true, "Saving...")
		ApiManager.upload_save(save_data)
		return

	print("SaveManager: Game saved to %s" % file_path)
	emit_signal("save_completed", true, "Game saved!")


func load_game() -> bool:
	var LoadingOverlay = load("res://Scripts/UI/loading_overlay.gd")
	if LoadingOverlay:
		_pending_overlay = LoadingOverlay.create(get_tree(), "Loading...")
	
	var file_path: String = _get_save_path()

	# For logged-in users, prefer cloud data if available and newer
	if ApiManager.is_logged_in() and not _cloud_save_data.is_empty():
		var cloud_ts = float(_cloud_save_data.get("timestamp", 0))
		var local_data = _read_json(file_path)
		var local_ts = float(local_data.get("timestamp", 0)) if not local_data.is_empty() else 0.0

		if cloud_ts > local_ts and not bool(local_data.get("cloud_sync_pending", false)):
			print("SaveManager: Using newer cloud save.")
			_apply_save(_cloud_save_data)
			# Also update local copy
			_write_json(file_path, _cloud_save_data)
			return true

	# Fall back to local save
	var save_data = _read_json(file_path)
	if save_data.is_empty():
		printerr("SaveManager: No save data found at %s" % file_path)
		emit_signal("load_completed", false)
		if _pending_overlay and is_instance_valid(_pending_overlay):
			_pending_overlay.queue_free()
			_pending_overlay = null
		return false

	_apply_save(save_data)
	return true


func has_save() -> bool:
	var path = _get_save_path()
	if FileAccess.file_exists(path):
		return true
	# For logged-in users, also check if cloud save was found
	if ApiManager.is_logged_in() and not _cloud_save_data.is_empty():
		return true
	return false


func has_confirmed_cloud_save() -> bool:
	return not _cloud_save_data.is_empty()


func get_save_summary() -> Dictionary:
	"""Return a brief summary for the main menu (player name + timestamp)."""
	var data = _read_json(_get_save_path())
	# Merge with cloud data if available and newer
	if ApiManager.is_logged_in() and not _cloud_save_data.is_empty():
		var cloud_ts = float(_cloud_save_data.get("timestamp", 0))
		var local_ts = float(data.get("timestamp", 0)) if not data.is_empty() else 0.0
		if cloud_ts > local_ts and not bool(data.get("cloud_sync_pending", false)):
			data = _cloud_save_data

	if data.is_empty():
		return {}
	return {
		"player_name": data.get("player_name", "Unknown"),
		"timestamp": data.get("timestamp", 0),
		"current_scene_path": data.get("current_scene_path", ""),
	}


func delete_save() -> void:
	var path = _get_save_path()
	if FileAccess.file_exists(path):
		var dir = DirAccess.open("user://")
		dir.remove(path.replace("user://", ""))
		print("SaveManager: Deleted %s" % path)

	# If logged in, also delete cloud save
	if ApiManager.is_logged_in():
		ApiManager.delete_cloud_save()


func clear_account_save() -> void:
	"""Called on logout — clears only in-memory account/cloud state, not local account files."""
	_cloud_save_data = {}
	print("SaveManager: Cleared active account state on logout.")


func promote_guest_to_account() -> void:
	"""Checks if a guest save exists, changes its api_username, and saves it as account save."""
	if not FileAccess.file_exists(GUEST_SAVE_FILE):
		return
	var guest_data = _read_json(GUEST_SAVE_FILE)
	if not guest_data.is_empty():
		guest_data["api_username"] = ApiManager.get_username()
		guest_data["cloud_sync_pending"] = true
		_write_json(_get_account_save_path(), guest_data)
		emit_signal("cloud_sync_status_changed", true)

		# Restore CharacterData from the guest save WITHOUT changing scenes.
		# The login screen will navigate to main_menu on its own.
		var cd = get_node_or_null("/root/CharacterData")
		if cd:
			cd.from_save_dict(guest_data)

		# Upload to cloud so the save is synced
		if ApiManager.is_logged_in():
			ApiManager.upload_save(guest_data)

		print("SaveManager: Promoted guest save to account '%s'." % ApiManager.get_username())

	# Also migrate guest Junior Dev progress if account does not have one yet
	if FileAccess.file_exists(JUNIOR_DEV_GUEST_FILE):
		var acct_jd_path := _get_junior_dev_save_path()
		if acct_jd_path != JUNIOR_DEV_GUEST_FILE and not FileAccess.file_exists(acct_jd_path):
			var jd_guest := _read_json(JUNIOR_DEV_GUEST_FILE)
			if not jd_guest.is_empty():
				_write_json(acct_jd_path, jd_guest)
				load_junior_dev_meta()
				print("SaveManager: Promoted guest Junior Dev progress to '%s'." % acct_jd_path)


func has_guest_save() -> bool:
	return FileAccess.file_exists(GUEST_SAVE_FILE)


func has_local_account_save() -> bool:
	if not ApiManager.is_logged_in():
		return false
	return FileAccess.file_exists(_get_account_save_path())


func check_cloud_save() -> void:
	"""Trigger a cloud download to check if a save exists (async). Main menu calls this."""
	if not ApiManager.is_logged_in():
		emit_signal("cloud_save_checked", false)
		return
	_cloud_check_in_progress = true
	_cloud_save_data = {}
	ApiManager.download_save()


func prepare_new_game_session_data():
	var cd = get_node_or_null("/root/CharacterData")
	if cd:
		cd.reset_data()
		print("SaveManager: Prepared CharacterData for a new game session.")


# ─── Internal ────────────────────────────────────────────────────────────────

func _ready():
	# Listen for cloud download response
	if not ApiManager.save_downloaded.is_connected(_on_save_downloaded):
		ApiManager.save_downloaded.connect(_on_save_downloaded)
	if not ApiManager.save_uploaded.is_connected(_on_save_uploaded):
		ApiManager.save_uploaded.connect(_on_save_uploaded)
	load_junior_dev_meta()

func _on_save_downloaded(success: bool, data: Dictionary):
	_cloud_check_in_progress = false
	if success:
		_cloud_save_data = data.get("save_data", {})
		print("SaveManager: Cloud save found (timestamp: %s)" % _cloud_save_data.get("timestamp", "?"))
	else:
		_cloud_save_data = {}
	var local_data := _read_json(_get_save_path())
	if ApiManager.is_logged_in() and bool(local_data.get("cloud_sync_pending", false)):
		ApiManager.upload_save(local_data)
	emit_signal("cloud_save_checked", not _cloud_save_data.is_empty())

func _on_save_uploaded(success: bool, message: String) -> void:
	_finish_blocking_save_overlay()
	if success:
		print("SaveManager: Cloud sync completed.")
		_set_local_cloud_sync_pending(false)
		if _waiting_for_save_upload:
			_waiting_for_save_upload = false
			emit_signal("save_completed", true, "Game saved!")
	else:
		push_warning("SaveManager: Local save completed, but cloud sync failed: " + message)
		if ApiManager.is_logged_in():
			_set_local_cloud_sync_pending(true)
		if _waiting_for_save_upload:
			_waiting_for_save_upload = false
			emit_signal("save_completed", false, "Game saved on this device, but online progress did not update. " + message)


func has_pending_cloud_sync() -> bool:
	if not ApiManager.is_logged_in():
		return false
	var data := _read_json(_get_save_path())
	return bool(data.get("cloud_sync_pending", false))


func _set_local_cloud_sync_pending(pending: bool) -> void:
	if not ApiManager.is_logged_in():
		return
	var path := _get_save_path()
	var data := _read_json(path)
	if data.is_empty():
		return
	data["cloud_sync_pending"] = pending
	_write_json(path, data)
	emit_signal("cloud_sync_status_changed", pending)

func _show_blocking_save_overlay(message: String) -> void:
	if _blocking_save_overlay and is_instance_valid(_blocking_save_overlay):
		if _blocking_save_overlay.has_method("set_subtitle"):
			_blocking_save_overlay.set_subtitle(message)
		return
	_blocking_save_previous_pause = get_tree().paused
	get_tree().paused = true
	var LoadingOverlay = load("res://Scripts/UI/loading_overlay.gd")
	if LoadingOverlay:
		_blocking_save_overlay = LoadingOverlay.create(get_tree(), message)

func _finish_blocking_save_overlay() -> void:
	if not (_blocking_save_overlay and is_instance_valid(_blocking_save_overlay)):
		return
	var overlay = _blocking_save_overlay
	_blocking_save_overlay = null
	overlay.dismiss()
	get_tree().paused = _blocking_save_previous_pause


func _get_save_path() -> String:
	if ApiManager.is_logged_in():
		return _get_account_save_path()
	return GUEST_SAVE_FILE


func _get_account_save_path() -> String:
	var username = ApiManager.get_username().strip_edges().to_lower()
	if username == "":
		return LEGACY_ACCOUNT_SAVE_FILE
	var safe_name = ""
	for i in range(username.length()):
		var character = username.substr(i, 1)
		if character.is_valid_identifier() or character.is_valid_int() or character in ["-", "_"]:
			safe_name += character
		else:
			safe_name += "_"
	return "user://account_save_%s.json" % safe_name


func _apply_save(save_data: Dictionary) -> void:
	var cd = get_node_or_null("/root/CharacterData")
	if cd:
		cd.from_save_dict(save_data)

	# Restore tracked quest
	var qm = get_node_or_null("/root/QuestManager")
	if qm:
		var tracked_id = save_data.get("tracked_quest_id", "")
		if tracked_id != "":
			qm.tracked_quest_id = tracked_id

	# Restore inventory
	var inv = get_node_or_null("/root/InventoryManager")
	if inv:
		inv.clear()
		var items = save_data.get("inventory", [])
		for item in items:
			var item_id = item.get("id", "")
			# Restore icon from CodingItems registry or from generic resource_path
			var icon: Texture2D = null
			if item_id != "" and CodingItems.ITEMS.has(item_id):
				icon = CodingItems.get_icon(item_id)
			elif item.get("icon_path", "") != "":
				var tex = load(item["icon_path"])
				if tex is Texture2D:
					icon = tex
			inv.add_item(
				item_id,
				item.get("name", ""),
				item.get("description", ""),
				icon,
				int(item.get("quantity", 1))
			)

	# Change to the saved scene
	var scene_path = save_data.get("current_scene_path", "res://Scenes/Ch1/school_map.tscn")
	if get_tree().change_scene_to_file(scene_path) != OK:
		printerr("SaveManager: Failed to load scene %s, falling back." % scene_path)
		get_tree().change_scene_to_file("res://Scenes/Ch1/school_map.tscn")

	# Restore player position after the scene finishes loading
	var px = save_data.get("player_x", null)
	var py = save_data.get("player_y", null)
	if px != null and py != null:
		_pending_position = Vector2(float(px), float(py))
		get_tree().process_frame.connect(_deferred_set_player_position, CONNECT_ONE_SHOT)
	else:
		get_tree().process_frame.connect(_deferred_clear_overlay, CONNECT_ONE_SHOT)

	print("SaveManager: Save loaded.")
	emit_signal("load_completed", true)


var _pending_position: Vector2 = Vector2.ZERO
var _pending_overlay = null

func _deferred_set_player_position():
	# Wait one more frame so the scene's _ready() has finished
	await get_tree().process_frame
	var players = get_tree().get_nodes_in_group("player")
	if not players.is_empty():
		var player = players[0] as Node2D
		if player:
			player.global_position = _pending_position
			print("SaveManager: Player position restored to %s" % _pending_position)
	if _pending_overlay and is_instance_valid(_pending_overlay):
		_pending_overlay.queue_free()
		_pending_overlay = null

func _deferred_clear_overlay():
	await get_tree().process_frame
	if _pending_overlay and is_instance_valid(_pending_overlay):
		_pending_overlay.queue_free()
		_pending_overlay = null


func _write_json(path: String, data: Dictionary) -> bool:
	var file = FileAccess.open(path, FileAccess.WRITE)
	if FileAccess.get_open_error() != OK:
		printerr("SaveManager: Error writing to %s" % path)
		return false
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	return true


func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file = FileAccess.open(path, FileAccess.READ)
	if FileAccess.get_open_error() != OK:
		return {}
	var json_string = file.get_as_text()
	file.close()
	var result = JSON.parse_string(json_string)
	if result == null or not result is Dictionary:
		return {}
	return result


# ─── Isolated Junior Web Dev Gamemode Save ───────────────────────────────────

func _get_junior_dev_save_path() -> String:
	if ApiManager.is_logged_in():
		var uname: String = ApiManager.get_username().strip_edges().to_lower()
		var safe := ""
		for ch in uname:
			if (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9") or ch == "_" or ch == "-":
				safe += ch
			else:
				safe += "_"
		if not safe.is_empty():
			return "user://junior_dev_save_%s.json" % safe
	return JUNIOR_DEV_GUEST_FILE

func load_junior_dev_meta() -> void:
	var cd := get_node_or_null("/root/CharacterData")
	if not cd:
		return
	var data := _read_json(_get_junior_dev_save_path())
	if data.is_empty():
		cd.junior_dev_mode_unlocked = false
		cd.junior_dev_unlock_popup_seen = false
		return
	cd.junior_dev_mode_unlocked = bool(data.get("junior_dev_mode_unlocked", false))
	cd.junior_dev_unlock_popup_seen = bool(data.get("junior_dev_unlock_popup_seen", false))
	cd.junior_dev_desk_tutorial_seen = bool(data.get("junior_dev_desk_tutorial_seen", false))

func unlock_junior_dev_mode() -> void:
	var cd := get_node_or_null("/root/CharacterData")
	if not cd:
		return
	var existing := _read_json(_get_junior_dev_save_path())
	var already_unlocked := bool(existing.get("junior_dev_mode_unlocked", false))
	if already_unlocked:
		# 2nd+ Story Mode playthrough: preserve existing Junior Dev progress
		cd.junior_dev_mode_unlocked = true
		cd.junior_dev_unlock_popup_seen = bool(existing.get("junior_dev_unlock_popup_seen", true))
		cd.credits = int(existing.get("credits", 0))
		cd.endgame_shift_day = int(existing.get("endgame_shift_day", 1))
		cd.endgame_shifts_completed = int(existing.get("endgame_shifts_completed", 0))
		cd.endgame_desk_upgrades = existing.get("endgame_desk_upgrades", {}).duplicate(true)
		_write_json(_get_junior_dev_save_path(), existing)
		return

	cd.junior_dev_mode_unlocked = true
	cd.junior_dev_unlock_popup_seen = false
	cd.junior_dev_desk_tutorial_seen = false
	cd.credits = 0
	cd.endgame_shift_day = 1
	cd.endgame_shifts_completed = 0
	cd.endgame_desk_upgrades = {}
	cd.endgame_modules_cleared = []
	cd.endgame_promotion_rank = ""
	cd.endgame_last_checkin_day = 0
	cd.endgame_last_pr_day = 0
	cd.endgame_last_warmup_day = 0
	cd.endgame_espresso_active = false
	var inv := get_node_or_null("/root/InventoryManager")
	if inv and inv.has_method("clear"):
		inv.clear()
	save_junior_dev_state()

func save_junior_dev_state() -> void:
	var cd := get_node_or_null("/root/CharacterData")
	if not cd:
		return
	var inv_items: Array = []
	var inv := get_node_or_null("/root/InventoryManager")
	if inv and inv.has_method("get_items"):
		for item in inv.get_items():
			var ipath := ""
			if item.get("icon") and item["icon"] is Texture2D:
				ipath = item["icon"].resource_path
			inv_items.append({
				"id": item["id"],
				"name": item["name"],
				"description": item.get("description", ""),
				"quantity": item.get("quantity", 1),
				"icon_path": ipath
			})
	var payload := {
		"junior_dev_mode_unlocked": cd.junior_dev_mode_unlocked,
		"junior_dev_unlock_popup_seen": cd.junior_dev_unlock_popup_seen,
		"junior_dev_desk_tutorial_seen": cd.junior_dev_desk_tutorial_seen,
		"credits": cd.credits,
		"endgame_shift_day": cd.endgame_shift_day,
		"endgame_shifts_completed": cd.endgame_shifts_completed,
		"endgame_desk_upgrades": cd.endgame_desk_upgrades.duplicate(true),
		"endgame_modules_cleared": cd.endgame_modules_cleared.duplicate(),
		"endgame_promotion_rank": cd.endgame_promotion_rank,
		"endgame_last_checkin_day": cd.endgame_last_checkin_day,
		"endgame_last_pr_day": cd.endgame_last_pr_day,
		"endgame_last_warmup_day": cd.endgame_last_warmup_day,
		"endgame_espresso_active": cd.endgame_espresso_active,
		"activity_summaries": cd.activity_summaries.duplicate(true),
		"inventory": inv_items
	}
	_write_json(_get_junior_dev_save_path(), payload)
	# Keep the DLC activity summary synced without changing the main-story scene save.
	if ApiManager.is_logged_in():
		var cloud_payload := _read_json(_get_save_path())
		if not cloud_payload.is_empty():
			cloud_payload["activity_summaries"] = cd.activity_summaries.duplicate(true)
			cloud_payload["dlc_progress"] = {
				"shifts_completed": cd.endgame_shifts_completed,
				"modules_cleared": cd.endgame_modules_cleared.duplicate(),
				"promotion_rank": cd.endgame_promotion_rank,
				"shift_day": cd.endgame_shift_day,
			}
			cloud_payload["timestamp"] = Time.get_unix_time_from_system()
			cloud_payload["cloud_sync_pending"] = true
			_write_json(_get_save_path(), cloud_payload)
			emit_signal("cloud_sync_status_changed", true)
			ApiManager.upload_save(cloud_payload)

func load_junior_dev_session() -> bool:
	var cd := get_node_or_null("/root/CharacterData")
	if not cd:
		return false
	var data := _read_json(_get_junior_dev_save_path())
	cd.junior_dev_mode_active = true
	cd.endgame_shift_active = false
	cd.endgame_shift_tickets_done = 0
	cd.endgame_shift_emergency_floor = 0
	cd.endgame_shift_tasks = []
	cd.endgame_shift_task_index = 0
	cd.endgame_return_pos = Vector2.ZERO
	cd.endgame_has_return_pos = false
	cd.learning_return_scene = ""
	cd.ch3_has_green_badge = true
	cd.ch3_has_blue_badge = true
	if not data.is_empty():
		cd.junior_dev_mode_unlocked = bool(data.get("junior_dev_mode_unlocked", true))
		cd.junior_dev_unlock_popup_seen = bool(data.get("junior_dev_unlock_popup_seen", true))
		cd.junior_dev_desk_tutorial_seen = bool(data.get("junior_dev_desk_tutorial_seen", false))
		cd.credits = int(data.get("credits", 0))
		cd.endgame_shift_day = int(data.get("endgame_shift_day", 1))
		cd.endgame_shifts_completed = int(data.get("endgame_shifts_completed", 0))
		cd.endgame_desk_upgrades = data.get("endgame_desk_upgrades", {}).duplicate(true)
		cd.endgame_modules_cleared = data.get("endgame_modules_cleared", []).duplicate()
		cd.endgame_promotion_rank = str(data.get("endgame_promotion_rank", ""))
		cd.endgame_last_checkin_day = int(data.get("endgame_last_checkin_day", 0))
		cd.endgame_last_pr_day = int(data.get("endgame_last_pr_day", 0))
		cd.endgame_last_warmup_day = int(data.get("endgame_last_warmup_day", 0))
		cd.endgame_espresso_active = bool(data.get("endgame_espresso_active", false))
		var saved_activities = data.get("activity_summaries", [])
		if saved_activities is Array and cd.has_method("merge_activity_summaries"):
			cd.merge_activity_summaries(saved_activities)
	var inv := get_node_or_null("/root/InventoryManager")
	if inv and inv.has_method("clear"):
		inv.clear()
		for item in data.get("inventory", []):
			var item_id := str(item.get("id", ""))
			var icon: Texture2D = null
			if item_id != "" and CodingItems.ITEMS.has(item_id):
				icon = CodingItems.get_icon(item_id)
			elif str(item.get("icon_path", "")) != "":
				var tex = load(str(item["icon_path"]))
				if tex is Texture2D:
					icon = tex
			inv.add_item(
				item_id,
				str(item.get("name", "")),
				str(item.get("description", "")),
				icon,
				int(item.get("quantity", 1))
			)
	return true
