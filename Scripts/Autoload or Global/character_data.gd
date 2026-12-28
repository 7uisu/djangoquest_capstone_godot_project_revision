# scripts/Autoload or Global/character_data.gd
extends Node

var selected_gender: String = ""  # "male" or "female"
var player_name: String = ""
var api_username: String = ""  # Username from Django API login (empty if guest)
var has_seen_tutorial: bool = false
var has_seen_learning_mode_intro: bool = false

# ── Contextual Spotlight Tutorial Flags ───────────────────────────────────────
var has_seen_controls_tutorial: bool = false
var has_seen_inventory_tutorial: bool = false
var has_seen_laptop_tutorial: bool = false
var has_seen_ide_tutorial: bool = false
var has_seen_college_sis_tutorial: bool = false
var has_seen_overflow_stack_tutorial: bool = false
var has_seen_shop_tutorial: bool = false
var has_reached_college: bool = false

# Chapter 1 progress
var ch1_teaching_done: bool = false
var ch1_quiz_done: bool = false
var ch1_quiz_score: int = 0
var ch1_did_remedial: bool = false
var ch1_remedial_score: int = 0
var ch1_post_quiz_dialogue_done: bool = false
var ch1_convenience_store_cutscene_done: bool = false
var ch1_spaghetti_guy_cutscene_done: bool = false

# Chapter 2 (College) progress
var ch2_y1s1_teaching_done: bool = false       # Year 1 Sem 1 all modules complete
var ch2_y1s1_teaching_done_at: String = ""     # ISO datetime when completed
var ch2_y1s1_current_module: int = 0           # 0-4 (which module player is on)
var ch2_y1s2_teaching_done: bool = false       # Year 1 Sem 2 all modules complete
var ch2_y1s2_teaching_done_at: String = ""     # ISO datetime when completed
var ch2_y1s2_current_module: int = 0           # 0-2 (which module player is on)
var ch2_y2s1_teaching_done: bool = false       # Year 2 Sem 1 all modules complete
var ch2_y2s1_teaching_done_at: String = ""     # ISO datetime when completed
var ch2_y2s1_current_module: int = 0           # 0-3 (which module player is on)
var ch2_y2s2_teaching_done: bool = false       # Year 2 Sem 2 all modules complete
var ch2_y2s2_teaching_done_at: String = ""     # ISO datetime when completed
var ch2_y2s2_current_module: int = 0           # 0-3 (which module player is on)
var ch2_y3s1_teaching_done: bool = false       # Year 3 Sem 1 all modules complete
var ch2_y3s1_teaching_done_at: String = ""     # ISO datetime when completed
var ch2_y3s1_current_module: int = 0           # 0-2 (which module player is on)
var ch2_y3s2_teaching_done: bool = false       # Year 3 Sem 2 all modules complete
var ch2_y3s2_teaching_done_at: String = ""     # ISO datetime when completed
var ch2_y3s2_current_module: int = 0           # 0-1 (which module player is on)
var ch2_y3mid_teaching_done: bool = false      # Year 3 Midyear all modules complete
var ch2_y3mid_teaching_done_at: String = ""    # ISO datetime when completed
var ch2_y3mid_current_module: int = 0          # 0-1 (which module player is on)

# Chapter 3 — DJQ Corp office arc
var ch3_intro_cutscene_done: bool = false
var ch3_receptionist_talked: bool = false
var ch3_interview_passed: bool = false
var ch3_has_green_badge: bool = false
var ch3_has_blue_badge: bool = false
var story_mode_completed: bool = false
var story_mode_completed_at: String = ""

# ─── Student Application Sequence Tracking ───────────────────────────────────
# Per-professor: how many of the 5 students (4 regular + 1 mini-boss) are done
var student_seq_progress: Dictionary = {}  # e.g. {"y1s1": 3, "y1s2": 5}
var student_seq_active_professor: String = ""  # which prof's students are currently active
var student_seq_active_npcs: Array = []  # node names of the 5 randomly chosen NPCs
var student_seq_miniboss_npc: String = ""  # node name of the mini-boss NPC
var student_seq_names: Array = [] # node names tracking in current sequence
var student_seq_completed_indices: Array = [] # explicitly track beaten students

# Retake tracking per professor's student challenges (for analytics)
var student_retakes: Dictionary = {}  # e.g. {"y1s1": 2, "y2s1": 0}

# Item usage tracking for future achievement
var used_item_in_college: bool = false  # flips true the moment ANY item is consumed

# ─── Grade / Retake Tracking (per professor semester) ────────────────────────
# Y1S1 — Professor Markup (HTML, CSS, Web Basics)
var ch2_y1s1_retake_count: int = 0
var ch2_y1s1_wrong_attempts: int = 0
var ch2_y1s1_hints_used: int = 0
var ch2_y1s1_final_grade: float = 0.0
var ch2_y1s1_bonus_item_earned: bool = false
var ch2_y1s1_inc_triggered: bool = false
var ch2_y1s1_removal_passed: bool = false

# Y1S2 — Professor Syntax (Python Core & OOP)
var ch2_y1s2_retake_count: int = 0
var ch2_y1s2_wrong_attempts: int = 0
var ch2_y1s2_hints_used: int = 0
var ch2_y1s2_final_grade: float = 0.0
var ch2_y1s2_bonus_item_earned: bool = false
var ch2_y1s2_inc_triggered: bool = false
var ch2_y1s2_removal_passed: bool = false



# Y2S1 — Professor View (Django Setup & Views)
var ch2_y2s1_retake_count: int = 0
var ch2_y2s1_wrong_attempts: int = 0
var ch2_y2s1_hints_used: int = 0
var ch2_y2s1_final_grade: float = 0.0
var ch2_y2s1_bonus_item_earned: bool = false
var ch2_y2s1_inc_triggered: bool = false
var ch2_y2s1_removal_passed: bool = false

# Y2S2 — Professor Query (Models, ORM & Databases)
var ch2_y2s2_retake_count: int = 0
var ch2_y2s2_wrong_attempts: int = 0
var ch2_y2s2_hints_used: int = 0
var ch2_y2s2_final_grade: float = 0.0
var ch2_y2s2_bonus_item_earned: bool = false
var ch2_y2s2_inc_triggered: bool = false
var ch2_y2s2_removal_passed: bool = false

# ─── AI Minigame Skip Tracking (Prof Query Module 1 — Relationship Architecture) ───
# Tracks which of the three AI evaluator challenges were auto-skipped due to
# connection failures. "true" = skipped (teacher dashboard will flag it).
# These reset on each new full attempt (retake), NOT on individual challenge retries.
var ch2_y2s2_ai_oto_skipped: bool = false    # One-to-One challenge auto-skipped
var ch2_y2s2_ai_otm_skipped: bool = false    # One-to-Many challenge auto-skipped
var ch2_y2s2_ai_mtm_skipped: bool = false    # Many-to-Many challenge auto-skipped
var ch2_y2s2_ai_fully_offline: bool = false  # TRUE = all AI was down, full offline run

# ── AI Minigame skip flags — Prof Syntax (Y1S2: Data Type Detective) ──────
var ch2_y1s2_ai_data_types_skipped: bool = false
var ch2_y1s2_ai_fully_offline: bool = false

# ── AI Minigame skip flags — Prof View (Y2S1: Mailman URL Router) ─────────
var ch2_y2s1_ai_url_routing_skipped: bool = false
var ch2_y2s1_ai_fully_offline: bool = false

# ── AI Minigame skip flags — Prof Auth (Y3S2: ID Checker) ─────────────────
var ch2_y3s2_ai_auth_checker_skipped: bool = false
var ch2_y3s2_ai_fully_offline: bool = false

# ── AI Minigame skip flags — Prof REST (Y3MID: The 4 Verbs) ───────────────
var ch2_y3mid_ai_http_verbs_skipped: bool = false
var ch2_y3mid_ai_fully_offline: bool = false

# ─── Learning Mode Grading ───────────────────────────────────────────────────
var learning_mode_grades: Dictionary = {}

func update_learning_mode_grade(professor_id: String, new_grade: float) -> void:
	# Only keep the best (lowest numerical) grade
	if not learning_mode_grades.has(professor_id) or new_grade < learning_mode_grades[professor_id]:
		learning_mode_grades[professor_id] = new_grade
		print("CharacterData: Saved new best learning mode grade for ", professor_id, " -> ", new_grade)

# ─── Retake Loop Guard ───────────────────────────────────────────────────────
func reset_ai_skip_flags_y2s2() -> void:
	ch2_y2s2_ai_oto_skipped = false
	ch2_y2s2_ai_otm_skipped = false
	ch2_y2s2_ai_mtm_skipped = false
	ch2_y2s2_ai_fully_offline = false
	print("CharacterData: AI skip flags for Y2S2 cleared (retake loop guard).")

func get_ai_skip_count_y2s2() -> int:
	var count = 0
	if ch2_y2s2_ai_oto_skipped: count += 1
	if ch2_y2s2_ai_otm_skipped: count += 1
	if ch2_y2s2_ai_mtm_skipped: count += 1
	return count

func reset_ai_skip_flags_all() -> void:
	reset_ai_skip_flags_y2s2()
	ch2_y1s2_ai_data_types_skipped = false
	ch2_y1s2_ai_fully_offline = false
	ch2_y2s1_ai_url_routing_skipped = false
	ch2_y2s1_ai_fully_offline = false
	ch2_y3s2_ai_auth_checker_skipped = false
	ch2_y3s2_ai_fully_offline = false
	ch2_y3mid_ai_http_verbs_skipped = false
	ch2_y3mid_ai_fully_offline = false
	print("CharacterData: All AI skip flags cleared.")


# Y3S1 — Professor Token (Forms & Security)
var ch2_y3s1_retake_count: int = 0
var ch2_y3s1_wrong_attempts: int = 0
var ch2_y3s1_hints_used: int = 0
var ch2_y3s1_final_grade: float = 0.0
var ch2_y3s1_bonus_item_earned: bool = false
var ch2_y3s1_inc_triggered: bool = false
var ch2_y3s1_removal_passed: bool = false

# Y3S2 — Professor Auth (Authentication & CRUD)
var ch2_y3s2_retake_count: int = 0
var ch2_y3s2_wrong_attempts: int = 0
var ch2_y3s2_hints_used: int = 0
var ch2_y3s2_final_grade: float = 0.0
var ch2_y3s2_bonus_item_earned: bool = false
var ch2_y3s2_inc_triggered: bool = false
var ch2_y3s2_removal_passed: bool = false

# Y3 Midyear — Professor REST (APIs & Modern Systems)
var ch2_y3mid_retake_count: int = 0
var ch2_y3mid_wrong_attempts: int = 0
var ch2_y3mid_hints_used: int = 0
var ch2_y3mid_final_grade: float = 0.0
var ch2_y3mid_bonus_item_earned: bool = false
var ch2_y3mid_inc_triggered: bool = false
var ch2_y3mid_removal_passed: bool = false

# ─── Thesis Defense (Panelist System) ────────────────────────────────────────
var thesis_panelist_progress: int = 0       # 0=locked, 1=P1 done, 2=P2 done, 3=all done
var thesis_panelist_1_grade: float = 0.0
var thesis_panelist_2_grade: float = 0.0
var thesis_panelist_3_grade: float = 0.0
var thesis_panelist_1_retakes: int = 0
var thesis_panelist_2_retakes: int = 0
var thesis_panelist_3_retakes: int = 0
var thesis_completed: bool = false
var thesis_completed_at: String = ""
var thesis_spotlight_shown: bool = false

# Challenges completed counter (for teacher dashboard tracking)
var challenges_completed: int = 0

# Currency system
var credits: int = 0

# Tracks which ChallengeNPCs have been defeated (one-time rewards)
var defeated_challenge_npcs: Array = []

# Level unlock tracking (index 0 = level 1, etc.)
const LEVEL_COUNT = 4
var unlocked_levels: Array[bool] = [true, false, false, false]
var unlocked_books_and_minigames: Array[bool] = [true, false, false, false]

# Tracks which world items have been picked up (by node name) to prevent respawn
var picked_up_items: Array = []

# Achievements unlocked (list of achievement key strings, synced from server)
var unlocked_achievements: Array = []
var activity_summaries: Array[Dictionary] = []

# Runtime-only Developer Mode toggles (unlocked via Ctrl+Shift+D on Main Menu)
var dev_mode_unlocked: bool = false
var dev_skips: Dictionary = {
	"shs_quiz": false,
	"spaghetti_ide": false,
	"prof_markup": false,
	"prof_syntax": false,
	"prof_view": false,
	"prof_query": false,
	"prof_auth": false,
	"prof_token": false,
	"prof_rest": false,
	"student_quiz": false,
	"thesis_panel": false,
	"college_all": false,
	"dev_allow_items": false,
	"dev_allow_items_prof": true,
	"dev_allow_items_panelist": false,
}

# End Game Office / Junior Web Dev Gamemode state
var junior_dev_mode_unlocked: bool = false
var junior_dev_unlock_popup_seen: bool = false
var junior_dev_desk_tutorial_seen: bool = false
var junior_dev_mode_active: bool = false
var endgame_desk_upgrades: Dictionary = {}
var endgame_shift_active: bool = false
var endgame_shift_day: int = 1
var endgame_shifts_completed: int = 0
var endgame_shift_tickets_done: int = 0
var endgame_shift_emergency_floor: int = 0
var endgame_shift_difficulty: String = "medium"
var endgame_shift_tasks: Array = []
var endgame_shift_task_index: int = 0
var endgame_shift_quota: int = 5
var endgame_return_scene: String = "res://Scenes/End Game Office/office_floor_2.tscn"
var endgame_return_pos: Vector2 = Vector2.ZERO
var endgame_has_return_pos: bool = false
var endgame_modules_cleared: Array = []
var endgame_promotion_rank: String = ""
var endgame_last_checkin_day: int = 0
var endgame_last_pr_day: int = 0
var endgame_last_warmup_day: int = 0
var endgame_espresso_active: bool = false
var learning_return_scene: String = ""

func has_desk_upgrade(upgrade_id: String) -> bool:
	return bool(endgame_desk_upgrades.get(upgrade_id, false))

func get_shift_credit_multiplier() -> float:
	var mult := 1.0
	if has_desk_upgrade("desk_plant"):
		mult += 0.10
	if has_desk_upgrade("nameplate"):
		mult += 0.15
	if has_desk_upgrade("ergo_mouse"):
		mult += 0.10
	if has_desk_upgrade("desk_lamp"):
		mult += 0.10
	if has_desk_upgrade("secondary_monitor"):
		mult += 0.20
	if has_desk_upgrade("personal_laptop"):
		mult += 0.35
	return mult

func get_shift_speed_multiplier() -> float:
	var mult := 1.0
	if has_desk_upgrade("mech_keyboard"):
		mult += 0.10
	if has_desk_upgrade("headphones"):
		mult += 0.15
	if has_desk_upgrade("personal_laptop"):
		mult += 0.15
	if endgame_espresso_active:
		mult += 0.15
	return mult

func get_shift_bonus_hints() -> int:
	var bonus := 0
	if has_desk_upgrade("rubber_duck"):
		bonus += 1
	if has_desk_upgrade("mech_keyboard"):
		bonus += 1
	if has_desk_upgrade("secondary_monitor"):
		bonus += 1
	if has_desk_upgrade("personal_laptop"):
		bonus += 1
	return bonus

func has_backend_mastery() -> bool:
	return endgame_modules_cleared.has("mod_5")

func get_dev_rank_title() -> String:
	if not endgame_promotion_rank.is_empty():
		return endgame_promotion_rank
	return "Junior Dev"

func is_dev_skip(key: String, default_val: bool = false) -> bool:
	return bool(dev_skips.get(key, default_val))

func reset_data():
	selected_gender = ""
	player_name = ""
	api_username = ""
	has_seen_tutorial = false
	has_seen_learning_mode_intro = false
	has_seen_controls_tutorial = false
	has_seen_inventory_tutorial = false
	has_seen_laptop_tutorial = false
	has_seen_ide_tutorial = false
	has_seen_college_sis_tutorial = false
	has_seen_overflow_stack_tutorial = false
	has_seen_shop_tutorial = false
	has_reached_college = false
	ch1_teaching_done = false
	ch1_quiz_done = false
	ch1_quiz_score = 0
	ch1_did_remedial = false
	ch1_remedial_score = 0
	ch1_post_quiz_dialogue_done = false
	ch1_convenience_store_cutscene_done = false
	ch1_spaghetti_guy_cutscene_done = false
	ch2_y1s1_teaching_done = false
	ch2_y1s1_teaching_done_at = ""
	ch2_y1s1_current_module = 0
	ch2_y1s2_teaching_done = false
	ch2_y1s2_teaching_done_at = ""
	ch2_y1s2_current_module = 0
	ch2_y2s1_teaching_done = false
	ch2_y2s1_teaching_done_at = ""
	ch2_y2s1_current_module = 0
	ch2_y2s2_teaching_done = false
	ch2_y2s2_teaching_done_at = ""
	ch2_y2s2_current_module = 0
	ch2_y3s1_teaching_done = false
	ch2_y3s1_teaching_done_at = ""
	ch2_y3s1_current_module = 0
	ch2_y3s2_teaching_done = false
	ch2_y3s2_teaching_done_at = ""
	ch2_y3s2_current_module = 0
	ch2_y3mid_teaching_done = false
	ch2_y3mid_teaching_done_at = ""
	ch2_y3mid_current_module = 0
	ch3_intro_cutscene_done = false
	ch3_receptionist_talked = false
	ch3_interview_passed = false
	ch3_has_green_badge = false
	ch3_has_blue_badge = false
	story_mode_completed = false
	story_mode_completed_at = ""
	# Grade / Retake tracking reset
	for prefix in ["y1s1", "y1s2", "y2s1", "y2s2", "y3s1", "y3s2", "y3mid"]:
		set("ch2_%s_retake_count" % prefix, 0)
		set("ch2_%s_wrong_attempts" % prefix, 0)
		set("ch2_%s_hints_used" % prefix, 0)
		set("ch2_%s_final_grade" % prefix, 0.0)
		set("ch2_%s_bonus_item_earned" % prefix, false)
		set("ch2_%s_inc_triggered" % prefix, false)
		set("ch2_%s_removal_passed" % prefix, false)
	# AI skip flags
	reset_ai_skip_flags_all()
	challenges_completed = 0
	credits = 0
	defeated_challenge_npcs = []
	unlocked_levels = [true, false, false, false]
	unlocked_books_and_minigames = [true, false, false, false]
	picked_up_items = []
	unlocked_achievements = []
	student_seq_progress = {}
	student_seq_active_professor = ""
	student_seq_active_npcs = []
	student_seq_miniboss_npc = ""
	student_seq_names = []
	student_seq_completed_indices = []
	student_retakes = {}
	activity_summaries = []
	used_item_in_college = false
	# Thesis Defense reset
	thesis_panelist_progress = 0
	thesis_panelist_1_grade = 0.0
	thesis_panelist_2_grade = 0.0
	thesis_panelist_3_grade = 0.0
	thesis_panelist_1_retakes = 0
	thesis_panelist_2_retakes = 0
	thesis_panelist_3_retakes = 0
	thesis_completed = false
	thesis_completed_at = ""
	thesis_spotlight_shown = false

func set_all_data(name: String, gender: String, ul1: bool, ul2: bool, ul3: bool, ul4: bool,
	ubam1: bool, ubam2: bool, ubam3: bool, ubam4: bool):
	player_name = name
	selected_gender = gender
	unlocked_levels = [ul1, ul2, ul3, ul4]
	unlocked_books_and_minigames = [ubam1, ubam2, ubam3, ubam4]

func record_activity_summary(activity_id: String, mode: String, outcome: String, attempts: int, hints: int) -> void:
	if activity_id.is_empty() or mode not in ["story", "learning", "dlc"] or outcome not in ["completed", "failed", "abandoned"]:
		return
	var index := -1
	for i in range(activity_summaries.size()):
		var existing: Dictionary = activity_summaries[i]
		if str(existing.get("activity_id", "")) == activity_id and str(existing.get("mode", "")) == mode:
			index = i
			break
	var old: Dictionary = activity_summaries[index] if index >= 0 else {}
	var now := Time.get_datetime_string_from_system(true)
	var entry := {
		"activity_id": activity_id,
		"mode": mode,
		"status": ("completed" if str(old.get("status", "")) == "completed" or outcome == "completed" else outcome),
		"attempt_count": int(old.get("attempt_count", 0)) + max(0, attempts),
		"hints_requested": int(old.get("hints_requested", 0)) + max(0, hints),
		"updated_at": now,
		"completed_at": (now if outcome == "completed" else str(old.get("completed_at", ""))),
	}
	if index >= 0:
		activity_summaries[index] = entry
	else:
		activity_summaries.append(entry)
	while activity_summaries.size() > 200:
		activity_summaries.pop_front()

func merge_activity_summaries(saved_entries: Array) -> void:
	for saved in saved_entries:
		if not saved is Dictionary:
			continue
		var match_index := -1
		for i in range(activity_summaries.size()):
			var current: Dictionary = activity_summaries[i]
			if current.get("activity_id", "") == saved.get("activity_id", "") and current.get("mode", "") == saved.get("mode", ""):
				match_index = i
				break
		if match_index < 0:
			activity_summaries.append(saved.duplicate(true))
			continue
		var merged: Dictionary = activity_summaries[match_index].duplicate(true)
		var saved_updated := str(saved.get("updated_at", ""))
		var current_updated := str(merged.get("updated_at", ""))
		if saved_updated >= current_updated:
			merged["status"] = saved.get("status", merged.get("status", "abandoned"))
			merged["updated_at"] = saved_updated
		merged["attempt_count"] = max(int(merged.get("attempt_count", 0)), int(saved.get("attempt_count", 0)))
		merged["hints_requested"] = max(int(merged.get("hints_requested", 0)), int(saved.get("hints_requested", 0)))
		if str(merged.get("status", "")) == "completed" or str(saved.get("status", "")) == "completed":
			merged["status"] = "completed"
			if str(saved.get("completed_at", "")) != "":
				merged["completed_at"] = saved.get("completed_at")
		activity_summaries[match_index] = merged
	while activity_summaries.size() > 200:
		activity_summaries.pop_front()

# ─── Save / Load helpers ────────────────────────────────────────────────────

func to_save_dict() -> Dictionary:
	"""Serialize all game progress state into a Dictionary for saving."""
	var d: Dictionary = {
		"player_name": player_name,
		"selected_gender": selected_gender,
		"api_username": api_username,
		"has_seen_tutorial": has_seen_tutorial,
		"has_seen_learning_mode_intro": has_seen_learning_mode_intro,
		"has_seen_controls_tutorial": has_seen_controls_tutorial,
		"has_seen_inventory_tutorial": has_seen_inventory_tutorial,
		"has_seen_laptop_tutorial": has_seen_laptop_tutorial,
		"has_seen_ide_tutorial": has_seen_ide_tutorial,
		"has_seen_college_sis_tutorial": has_seen_college_sis_tutorial,
		"has_seen_overflow_stack_tutorial": has_seen_overflow_stack_tutorial,
		"has_seen_shop_tutorial": has_seen_shop_tutorial,
		"has_reached_college": has_reached_college,
		# Chapter 1
		"ch1_teaching_done": ch1_teaching_done,
		"ch1_quiz_done": ch1_quiz_done,
		"ch1_quiz_score": ch1_quiz_score,
		"ch1_did_remedial": ch1_did_remedial,
		"ch1_remedial_score": ch1_remedial_score,
		"ch1_post_quiz_dialogue_done": ch1_post_quiz_dialogue_done,
		"ch1_convenience_store_cutscene_done": ch1_convenience_store_cutscene_done,
		"ch1_spaghetti_guy_cutscene_done": ch1_spaghetti_guy_cutscene_done,
		# Chapter 2 — semesters
		"ch2_y1s1_teaching_done": ch2_y1s1_teaching_done,
		"ch2_y1s1_teaching_done_at": ch2_y1s1_teaching_done_at,
		"ch2_y1s1_current_module": ch2_y1s1_current_module,
		"ch2_y1s2_teaching_done": ch2_y1s2_teaching_done,
		"ch2_y1s2_teaching_done_at": ch2_y1s2_teaching_done_at,
		"ch2_y1s2_current_module": ch2_y1s2_current_module,
		"ch2_y2s1_teaching_done": ch2_y2s1_teaching_done,
		"ch2_y2s1_teaching_done_at": ch2_y2s1_teaching_done_at,
		"ch2_y2s1_current_module": ch2_y2s1_current_module,
		"ch2_y2s2_teaching_done": ch2_y2s2_teaching_done,
		"ch2_y2s2_teaching_done_at": ch2_y2s2_teaching_done_at,
		"ch2_y2s2_current_module": ch2_y2s2_current_module,
		"ch2_y3s1_teaching_done": ch2_y3s1_teaching_done,
		"ch2_y3s1_teaching_done_at": ch2_y3s1_teaching_done_at,
		"ch2_y3s1_current_module": ch2_y3s1_current_module,
		"ch2_y3s2_teaching_done": ch2_y3s2_teaching_done,
		"ch2_y3s2_teaching_done_at": ch2_y3s2_teaching_done_at,
		"ch2_y3s2_current_module": ch2_y3s2_current_module,
		"ch2_y3mid_teaching_done": ch2_y3mid_teaching_done,
		"ch2_y3mid_teaching_done_at": ch2_y3mid_teaching_done_at,
		"ch2_y3mid_current_module": ch2_y3mid_current_module,
		# Chapter 3 — DJQ Corp
		"ch3_intro_cutscene_done": ch3_intro_cutscene_done,
		"ch3_receptionist_talked": ch3_receptionist_talked,
		"ch3_interview_passed": ch3_interview_passed,
		"ch3_has_green_badge": ch3_has_green_badge,
		"ch3_has_blue_badge": ch3_has_blue_badge,
		"story_mode_completed": story_mode_completed,
		"story_mode_completed_at": story_mode_completed_at,
		"activity_summaries": activity_summaries,
		"dlc_progress": {
			"shifts_completed": endgame_shifts_completed,
			"modules_cleared": endgame_modules_cleared.duplicate(),
			"promotion_rank": endgame_promotion_rank,
			"shift_day": endgame_shift_day,
		},
	}
	for prefix in ["y1s1", "y1s2", "y2s1", "y2s2", "y3s1", "y3s2", "y3mid"]:
		for suffix in ["retake_count", "wrong_attempts", "hints_used", "final_grade",
			"bonus_item_earned", "inc_triggered", "removal_passed"]:
			var key = "ch2_%s_%s" % [prefix, suffix]
			d[key] = get(key)
	# AI minigame skip flags (Y2S2 — Prof Query)
	d["ch2_y2s2_ai_oto_skipped"] = ch2_y2s2_ai_oto_skipped
	d["ch2_y2s2_ai_otm_skipped"] = ch2_y2s2_ai_otm_skipped
	d["ch2_y2s2_ai_mtm_skipped"] = ch2_y2s2_ai_mtm_skipped
	d["ch2_y2s2_ai_fully_offline"] = ch2_y2s2_ai_fully_offline
	# AI minigame skip flags — other professors
	d["ch2_y1s2_ai_data_types_skipped"] = ch2_y1s2_ai_data_types_skipped
	d["ch2_y1s2_ai_fully_offline"] = ch2_y1s2_ai_fully_offline
	d["ch2_y2s1_ai_url_routing_skipped"] = ch2_y2s1_ai_url_routing_skipped
	d["ch2_y2s1_ai_fully_offline"] = ch2_y2s1_ai_fully_offline
	d["ch2_y3s2_ai_auth_checker_skipped"] = ch2_y3s2_ai_auth_checker_skipped
	d["ch2_y3s2_ai_fully_offline"] = ch2_y3s2_ai_fully_offline
	d["ch2_y3mid_ai_http_verbs_skipped"] = ch2_y3mid_ai_http_verbs_skipped
	d["ch2_y3mid_ai_fully_offline"] = ch2_y3mid_ai_fully_offline
	d.merge({
		# Tracking
		"challenges_completed": challenges_completed,
		"credits": credits,
		"defeated_challenge_npcs": defeated_challenge_npcs,
		"learning_mode_grades": learning_mode_grades,
		# Unlocks
		"unlocked_level_1": unlocked_levels[0],
		"unlocked_level_2": unlocked_levels[1],
		"unlocked_level_3": unlocked_levels[2],
		"unlocked_level_4": unlocked_levels[3],
		"unlocked_book_and_minigame_1": unlocked_books_and_minigames[0],
		"unlocked_book_and_minigame_2": unlocked_books_and_minigames[1],
		"unlocked_book_and_minigame_3": unlocked_books_and_minigames[2],
		"unlocked_book_and_minigame_4": unlocked_books_and_minigames[3],
		# Picked up world items
		"picked_up_items": picked_up_items,
		# Student sequence
		"student_seq_progress": student_seq_progress,
		"student_seq_active_professor": student_seq_active_professor,
		"student_seq_active_npcs": student_seq_active_npcs,
		"student_seq_miniboss_npc": student_seq_miniboss_npc,
		"student_seq_names": student_seq_names,
		"student_seq_completed_indices": student_seq_completed_indices,
		"student_retakes": student_retakes,
		"used_item_in_college": used_item_in_college,
		# Thesis Defense
		"thesis_panelist_progress": thesis_panelist_progress,
		"thesis_panelist_1_grade": thesis_panelist_1_grade,
		"thesis_panelist_2_grade": thesis_panelist_2_grade,
		"thesis_panelist_3_grade": thesis_panelist_3_grade,
		"thesis_panelist_1_retakes": thesis_panelist_1_retakes,
		"thesis_panelist_2_retakes": thesis_panelist_2_retakes,
		"thesis_panelist_3_retakes": thesis_panelist_3_retakes,
		"thesis_completed": thesis_completed,
		"thesis_completed_at": thesis_completed_at,
		"thesis_spotlight_shown": thesis_spotlight_shown,
		# Achievements
		"unlocked_achievements": unlocked_achievements,
	})
	return d


func from_save_dict(data: Dictionary):
	"""Restore all game progress state from a saved Dictionary."""
	player_name = data.get("player_name", "")
	selected_gender = data.get("selected_gender", "")
	api_username = data.get("api_username", "")
	activity_summaries.clear()
	var saved_activities = data.get("activity_summaries", [])
	if saved_activities is Array:
		for item in saved_activities:
			if item is Dictionary:
				activity_summaries.append(item.duplicate(true))
	while activity_summaries.size() > 200:
		activity_summaries.pop_front()
	var dlc_progress = data.get("dlc_progress", {})
	if dlc_progress is Dictionary:
		endgame_shifts_completed = int(dlc_progress.get("shifts_completed", endgame_shifts_completed))
		var loaded_modules = dlc_progress.get("modules_cleared", endgame_modules_cleared)
		if loaded_modules is Array:
			endgame_modules_cleared = loaded_modules.duplicate()
		endgame_promotion_rank = str(dlc_progress.get("promotion_rank", endgame_promotion_rank))
		endgame_shift_day = int(dlc_progress.get("shift_day", endgame_shift_day))
	has_seen_tutorial = data.get("has_seen_tutorial", false)
	has_seen_learning_mode_intro = data.get("has_seen_learning_mode_intro", false)
	has_seen_controls_tutorial = data.get("has_seen_controls_tutorial", false)
	has_seen_inventory_tutorial = data.get("has_seen_inventory_tutorial", false)
	has_seen_laptop_tutorial = data.get("has_seen_laptop_tutorial", false)
	has_seen_ide_tutorial = data.get("has_seen_ide_tutorial", false)
	has_seen_college_sis_tutorial = data.get("has_seen_college_sis_tutorial", false)
	has_seen_overflow_stack_tutorial = data.get("has_seen_overflow_stack_tutorial", false)
	has_seen_shop_tutorial = data.get("has_seen_shop_tutorial", false)
	has_reached_college = data.get("has_reached_college", false)
	# Chapter 1
	ch1_teaching_done = data.get("ch1_teaching_done", false)
	ch1_quiz_done = data.get("ch1_quiz_done", false)
	ch1_quiz_score = int(data.get("ch1_quiz_score", 0))
	ch1_did_remedial = data.get("ch1_did_remedial", false)
	ch1_remedial_score = int(data.get("ch1_remedial_score", 0))
	ch1_post_quiz_dialogue_done = data.get("ch1_post_quiz_dialogue_done", false)
	ch1_convenience_store_cutscene_done = data.get("ch1_convenience_store_cutscene_done", false)
	ch1_spaghetti_guy_cutscene_done = data.get("ch1_spaghetti_guy_cutscene_done", false)
	# Chapter 2 — semesters
	ch2_y1s1_teaching_done = data.get("ch2_y1s1_teaching_done", false)
	ch2_y1s1_teaching_done_at = str(data.get("ch2_y1s1_teaching_done_at", ""))
	ch2_y1s1_current_module = int(data.get("ch2_y1s1_current_module", 0))
	ch2_y1s2_teaching_done = data.get("ch2_y1s2_teaching_done", false)
	ch2_y1s2_teaching_done_at = str(data.get("ch2_y1s2_teaching_done_at", ""))
	ch2_y1s2_current_module = int(data.get("ch2_y1s2_current_module", 0))
	ch2_y2s1_teaching_done = data.get("ch2_y2s1_teaching_done", false)
	ch2_y2s1_teaching_done_at = str(data.get("ch2_y2s1_teaching_done_at", ""))
	ch2_y2s1_current_module = int(data.get("ch2_y2s1_current_module", 0))
	ch2_y2s2_teaching_done = data.get("ch2_y2s2_teaching_done", false)
	ch2_y2s2_teaching_done_at = str(data.get("ch2_y2s2_teaching_done_at", ""))
	ch2_y2s2_current_module = int(data.get("ch2_y2s2_current_module", 0))
	ch2_y3s1_teaching_done = data.get("ch2_y3s1_teaching_done", false)
	ch2_y3s1_teaching_done_at = str(data.get("ch2_y3s1_teaching_done_at", ""))
	ch2_y3s1_current_module = int(data.get("ch2_y3s1_current_module", 0))
	ch2_y3s2_teaching_done = data.get("ch2_y3s2_teaching_done", false)
	ch2_y3s2_teaching_done_at = str(data.get("ch2_y3s2_teaching_done_at", ""))
	ch2_y3s2_current_module = int(data.get("ch2_y3s2_current_module", 0))
	ch2_y3mid_teaching_done = data.get("ch2_y3mid_teaching_done", false)
	ch2_y3mid_teaching_done_at = str(data.get("ch2_y3mid_teaching_done_at", ""))
	ch2_y3mid_current_module = int(data.get("ch2_y3mid_current_module", 0))
	# Chapter 3 — DJQ Corp
	ch3_intro_cutscene_done = data.get("ch3_intro_cutscene_done", false)
	ch3_receptionist_talked = data.get("ch3_receptionist_talked", false)
	ch3_interview_passed = data.get("ch3_interview_passed", false)
	ch3_has_green_badge = data.get("ch3_has_green_badge", false)
	ch3_has_blue_badge = data.get("ch3_has_blue_badge", false)
	story_mode_completed = data.get("story_mode_completed", false)
	story_mode_completed_at = str(data.get("story_mode_completed_at", ""))
	# Grade / Retake tracking
	for prefix in ["y1s1", "y1s2", "y2s1", "y2s2", "y3s1", "y3s2", "y3mid"]:
		set("ch2_%s_retake_count" % prefix, int(data.get("ch2_%s_retake_count" % prefix, 0)))
		set("ch2_%s_wrong_attempts" % prefix, int(data.get("ch2_%s_wrong_attempts" % prefix, 0)))
		set("ch2_%s_hints_used" % prefix, int(data.get("ch2_%s_hints_used" % prefix, 0)))
		set("ch2_%s_final_grade" % prefix, float(data.get("ch2_%s_final_grade" % prefix, 0.0)))
		set("ch2_%s_bonus_item_earned" % prefix, data.get("ch2_%s_bonus_item_earned" % prefix, false))
		set("ch2_%s_inc_triggered" % prefix, data.get("ch2_%s_inc_triggered" % prefix, false))
		set("ch2_%s_removal_passed" % prefix, data.get("ch2_%s_removal_passed" % prefix, false))
	# AI skip flags — Prof Query
	ch2_y2s2_ai_oto_skipped = data.get("ch2_y2s2_ai_oto_skipped", false)
	ch2_y2s2_ai_otm_skipped = data.get("ch2_y2s2_ai_otm_skipped", false)
	ch2_y2s2_ai_mtm_skipped = data.get("ch2_y2s2_ai_mtm_skipped", false)
	ch2_y2s2_ai_fully_offline = data.get("ch2_y2s2_ai_fully_offline", false)
	# AI skip flags — other professors
	ch2_y1s2_ai_data_types_skipped = data.get("ch2_y1s2_ai_data_types_skipped", false)
	ch2_y1s2_ai_fully_offline = data.get("ch2_y1s2_ai_fully_offline", false)
	ch2_y2s1_ai_url_routing_skipped = data.get("ch2_y2s1_ai_url_routing_skipped", false)
	ch2_y2s1_ai_fully_offline = data.get("ch2_y2s1_ai_fully_offline", false)
	ch2_y3s2_ai_auth_checker_skipped = data.get("ch2_y3s2_ai_auth_checker_skipped", false)
	ch2_y3s2_ai_fully_offline = data.get("ch2_y3s2_ai_fully_offline", false)
	ch2_y3mid_ai_http_verbs_skipped = data.get("ch2_y3mid_ai_http_verbs_skipped", false)
	ch2_y3mid_ai_fully_offline = data.get("ch2_y3mid_ai_fully_offline", false)
	# Tracking
	learning_mode_grades = data.get("learning_mode_grades", {})
	challenges_completed = int(data.get("challenges_completed", 0))
	credits = int(data.get("credits", 0))
	defeated_challenge_npcs = data.get("defeated_challenge_npcs", [])
	# Unlocks
	unlocked_levels = [
		data.get("unlocked_level_1", true),
		data.get("unlocked_level_2", false),
		data.get("unlocked_level_3", false),
		data.get("unlocked_level_4", false),
	]
	unlocked_books_and_minigames = [
		data.get("unlocked_book_and_minigame_1", true),
		data.get("unlocked_book_and_minigame_2", false),
		data.get("unlocked_book_and_minigame_3", false),
		data.get("unlocked_book_and_minigame_4", false),
	]
	# Picked up world items
	picked_up_items = data.get("picked_up_items", [])
	# Student sequence
	student_seq_progress = data.get("student_seq_progress", {})
	student_seq_active_professor = data.get("student_seq_active_professor", "")
	student_seq_active_npcs = data.get("student_seq_active_npcs", [])
	student_seq_miniboss_npc = data.get("student_seq_miniboss_npc", "")
	student_seq_names = data.get("student_seq_names", [])
	student_seq_completed_indices = data.get("student_seq_completed_indices", [])
	student_retakes = data.get("student_retakes", {})
	used_item_in_college = data.get("used_item_in_college", false)
	# Thesis Defense
	thesis_panelist_progress = int(data.get("thesis_panelist_progress", 0))
	thesis_panelist_1_grade = float(data.get("thesis_panelist_1_grade", 0.0))
	thesis_panelist_2_grade = float(data.get("thesis_panelist_2_grade", 0.0))
	thesis_panelist_3_grade = float(data.get("thesis_panelist_3_grade", 0.0))
	thesis_panelist_1_retakes = int(data.get("thesis_panelist_1_retakes", 0))
	thesis_panelist_2_retakes = int(data.get("thesis_panelist_2_retakes", 0))
	thesis_panelist_3_retakes = int(data.get("thesis_panelist_3_retakes", 0))
	thesis_completed = data.get("thesis_completed", false)
	thesis_completed_at = str(data.get("thesis_completed_at", ""))
	thesis_spotlight_shown = data.get("thesis_spotlight_shown", false)
	unlocked_achievements = data.get("unlocked_achievements", [])
	apply_debug_skips()

# --- Convenience getters/setters for backward compatibility ---
# These properties let existing code like `character_data.unlocked_level_2 = true` still work.

var unlocked_level_1: bool:
	get: return unlocked_levels[0]
	set(v): unlocked_levels[0] = v

var unlocked_level_2: bool:
	get: return unlocked_levels[1]
	set(v): unlocked_levels[1] = v

var unlocked_level_3: bool:
	get: return unlocked_levels[2]
	set(v): unlocked_levels[2] = v

var unlocked_level_4: bool:
	get: return unlocked_levels[3]
	set(v): unlocked_levels[3] = v

var unlocked_book_and_minigame_1: bool:
	get: return unlocked_books_and_minigames[0]
	set(v): unlocked_books_and_minigames[0] = v

var unlocked_book_and_minigame_2: bool:
	get: return unlocked_books_and_minigames[1]
	set(v): unlocked_books_and_minigames[1] = v

var unlocked_book_and_minigame_3: bool:
	get: return unlocked_books_and_minigames[2]
	set(v): unlocked_books_and_minigames[2] = v

var unlocked_book_and_minigame_4: bool:
	get: return unlocked_books_and_minigames[3]
	set(v): unlocked_books_and_minigames[3] = v

# --- Scalable helpers ---

func is_level_unlocked(level_number: int) -> bool:
	var idx = level_number - 1
	if idx >= 0 and idx < unlocked_levels.size():
		return unlocked_levels[idx]
	return false

func unlock_level(level_number: int):
	var idx = level_number - 1
	if idx >= 0 and idx < unlocked_levels.size():
		unlocked_levels[idx] = true

func is_book_unlocked(level_number: int) -> bool:
	var idx = level_number - 1
	if idx >= 0 and idx < unlocked_books_and_minigames.size():
		return unlocked_books_and_minigames[idx]
	return false

func unlock_book(level_number: int):
	var idx = level_number - 1
	if idx >= 0 and idx < unlocked_books_and_minigames.size():
		unlocked_books_and_minigames[idx] = true

# --- Debug skip functionality ---
# --- Make it false after testing ---
@export var DEBUG_SKIP_TO_REST_PROFESSOR: bool = false
@export var DEBUG_SKIP_TO_AUTH_PROFESSOR: bool = false
@export var DEBUG_SKIP_TO_TOKEN_PROFESSOR: bool = false
@export var DEBUG_SKIP_TO_VIEW_PROFESSOR: bool = false
@export var DEBUG_SKIP_TO_QUERY_PROFESSOR: bool = false
@export var DEBUG_SKIP_TO_PANELIST: bool = false

func _ready():
	apply_debug_skips()

func apply_debug_skips():
	if DEBUG_SKIP_TO_REST_PROFESSOR:
		ch2_y1s1_teaching_done = true
		ch2_y1s1_final_grade = 1.50
		student_seq_progress["y1s1"] = 5
		ch2_y1s2_teaching_done = true
		ch2_y1s2_final_grade = 2.25
		student_seq_progress["y1s2"] = 5
		ch2_y2s1_teaching_done = true
		ch2_y2s1_final_grade = 1.75
		student_seq_progress["y2s1"] = 5
		ch2_y2s2_teaching_done = true
		ch2_y2s2_final_grade = 2.25
		student_seq_progress["y2s2"] = 5
		ch2_y3s1_teaching_done = true
		ch2_y3s1_final_grade = 2.75
		student_seq_progress["y3s1"] = 5
		ch2_y3s2_teaching_done = true
		ch2_y3s2_final_grade = 2.00
		student_seq_progress["y3s2"] = 5
		print("DEBUG: All professors prior to REST skipped (Y1S1 -> Y3S2 done with mock grades).")
	elif DEBUG_SKIP_TO_AUTH_PROFESSOR:
		ch2_y1s1_teaching_done = true
		ch2_y1s1_final_grade = 1.50
		student_seq_progress["y1s1"] = 5
		ch2_y1s2_teaching_done = true
		ch2_y1s2_final_grade = 2.25
		student_seq_progress["y1s2"] = 5
		ch2_y2s1_teaching_done = true
		ch2_y2s1_final_grade = 1.75
		student_seq_progress["y2s1"] = 5
		ch2_y2s2_teaching_done = true
		ch2_y2s2_final_grade = 2.25
		student_seq_progress["y2s2"] = 5
		ch2_y3s1_teaching_done = true
		ch2_y3s1_final_grade = 2.75
		student_seq_progress["y3s1"] = 5
		print("DEBUG: Skipped to Professor Auth. Mock grades injected.")
	elif DEBUG_SKIP_TO_TOKEN_PROFESSOR:
		ch2_y1s1_teaching_done = true
		ch2_y1s1_final_grade = 1.50
		student_seq_progress["y1s1"] = 5
		ch2_y1s2_teaching_done = true
		ch2_y1s2_final_grade = 2.25
		student_seq_progress["y1s2"] = 5
		ch2_y2s1_teaching_done = true
		ch2_y2s1_final_grade = 1.75
		student_seq_progress["y2s1"] = 5
		ch2_y2s2_teaching_done = true
		ch2_y2s2_final_grade = 2.25
		student_seq_progress["y2s2"] = 5
		print("DEBUG: Skipped to Professor Token. Mock grades injected.")
	elif DEBUG_SKIP_TO_VIEW_PROFESSOR:
		ch2_y1s1_teaching_done = true
		ch2_y1s1_final_grade = 1.50
		student_seq_progress["y1s1"] = 5
		ch2_y1s2_teaching_done = true
		ch2_y1s2_final_grade = 2.25
		student_seq_progress["y1s2"] = 5
		print("DEBUG: Skipped to Professor View. Mock grades injected.")
	elif DEBUG_SKIP_TO_QUERY_PROFESSOR:
		ch2_y1s1_teaching_done = true
		ch2_y1s1_final_grade = 1.50
		student_seq_progress["y1s1"] = 5
		ch2_y1s2_teaching_done = true
		ch2_y1s2_final_grade = 2.25
		student_seq_progress["y1s2"] = 5
		ch2_y2s1_teaching_done = true
		ch2_y2s1_final_grade = 1.75
		student_seq_progress["y2s1"] = 5
		print("DEBUG: Skipped to Professor Query. Mock grades injected.")
	elif DEBUG_SKIP_TO_PANELIST:
		# Skip ALL professors + ALL students to jump straight to panelists
		for key in ["y1s1", "y1s2", "y2s1", "y2s2", "y3s1", "y3s2", "y3mid"]:
			set("ch2_%s_teaching_done" % key, true)
			set("ch2_%s_final_grade" % key, 1.75)
			student_seq_progress[key] = 5
		thesis_spotlight_shown = false
		print("DEBUG: All professors + students skipped. Panelists ready.")

	var any_skip = DEBUG_SKIP_TO_REST_PROFESSOR or DEBUG_SKIP_TO_AUTH_PROFESSOR or DEBUG_SKIP_TO_TOKEN_PROFESSOR or DEBUG_SKIP_TO_VIEW_PROFESSOR or DEBUG_SKIP_TO_QUERY_PROFESSOR or DEBUG_SKIP_TO_PANELIST
	if any_skip:
		has_seen_tutorial = true
		has_reached_college = true
		ch1_teaching_done = true
		ch1_quiz_done = true
		ch1_post_quiz_dialogue_done = true
		ch1_convenience_store_cutscene_done = true
		ch1_spaghetti_guy_cutscene_done = true
		has_seen_controls_tutorial = true
		has_seen_inventory_tutorial = true
		has_seen_laptop_tutorial = true
		has_seen_ide_tutorial = true

# ─── Currency Helpers ────────────────────────────────────────────────────────

func add_credits(amount: int) -> void:
	credits += amount
	print("Credits: +%d (total: %d)" % [amount, credits])

func spend_credits(amount: int) -> bool:
	if credits >= amount:
		credits -= amount
		print("Credits: -%d (total: %d)" % [amount, credits])
		return true
	return false

func get_credits() -> int:
	return credits

func is_npc_defeated(npc_id: String) -> bool:
	return npc_id in defeated_challenge_npcs

func mark_npc_defeated(npc_id: String) -> void:
	if npc_id not in defeated_challenge_npcs:
		defeated_challenge_npcs.append(npc_id)
