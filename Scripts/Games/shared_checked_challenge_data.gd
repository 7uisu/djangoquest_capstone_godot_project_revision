extends RefCounted
## Shared source for challenges currently marked Checked in the Developer Mode test lab.

const CHAPTER_ONE_DATA_PATH := "res://Data/ch1_checked_challenges.json"
const PROFESSOR_DATA_PATH := "res://Data/professor_challenges.json"
const CHECKED_CHALLENGE_IDS := {
	"spag_print": true,
	"spag_variable": true,
	"spag_print_var": true,
	"markup_web_basics": true,
	"markup_html": true,
	"markup_css": true,
	"markup_flexbox": true,
	"markup_responsive": true,
	"syntax_loops": true,
	"syntax_oop": true,
	"syntax_requests": true,
	"view_venv": true,
	"view_activate_venv": true
}


static func is_checked_challenge(challenge_id: String) -> bool:
	return CHECKED_CHALLENGE_IDS.has(challenge_id)


static func get_challenge(challenge_id: String) -> Dictionary:
	if not is_checked_challenge(challenge_id):
		return {}
	if challenge_id.begins_with("spag_"):
		var chapter_one_data := _read_json_dictionary(CHAPTER_ONE_DATA_PATH)
		var chapter_one_challenge = chapter_one_data.get(challenge_id, {})
		return chapter_one_challenge.duplicate(true) if chapter_one_challenge is Dictionary else {}

	var professor_data := _read_json_dictionary(PROFESSOR_DATA_PATH)
	for professor_challenges in professor_data.values():
		if not professor_challenges is Array:
			continue
		for challenge in professor_challenges:
			if challenge is Dictionary and str(challenge.get("id", "")) == challenge_id:
				return challenge.duplicate(true)
	return {}


static func merge_into(challenge: Dictionary) -> Dictionary:
	var challenge_id := str(challenge.get("id", ""))
	var shared_challenge := get_challenge(challenge_id)
	if shared_challenge.is_empty():
		return challenge
	var merged := challenge.duplicate(true)
	for key in shared_challenge.keys():
		merged[key] = shared_challenge[key]
	return merged


static func _read_json_dictionary(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		push_error("Shared checked challenge data is missing: " + path)
		return {}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary:
		push_error("Shared checked challenge data is invalid JSON: " + path)
		return {}
	return parsed
