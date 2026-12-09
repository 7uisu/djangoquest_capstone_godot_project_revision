# map_data.gd — Shared floor layouts, room bounds, and NPC directory for Minimap HUD & Laptop Map App
class_name MapData
extends RefCounted

const OFFICE_FLOORS := ["office_f1", "office_f2", "office_f3"]
const ENDGAME_FLOORS := ["endgame_f1", "endgame_f2", "endgame_f3"]
const COLLEGE_FLOORS := ["college_f1", "college_f2"]


static func detect_current_map(scene_path: String) -> Dictionary:
	var p := scene_path.to_lower()
	if p.ends_with("main_office_3_floor_map.tscn"):
		return {"building": "office", "floor_id": "office_f1"}
	if p.ends_with("main_office_3_floor_map_2nd_floor.tscn"):
		return {"building": "office", "floor_id": "office_f2"}
	if p.ends_with("main_office_3_floor_map_3rd_floor.tscn"):
		return {"building": "office", "floor_id": "office_f3"}
	if p.ends_with("office_floor_ground.tscn") or p.ends_with("shift_office_ground.tscn"):
		return {"building": "endgame", "floor_id": "endgame_f1"}
	if p.ends_with("office_floor_2.tscn") or p.ends_with("shift_office_2.tscn"):
		return {"building": "endgame", "floor_id": "endgame_f2"}
	if p.ends_with("office_floor_3.tscn") or p.ends_with("shift_office_3.tscn"):
		return {"building": "endgame", "floor_id": "endgame_f3"}
	if p.ends_with("college_map.tscn"):
		return {"building": "college", "floor_id": "college_f1"}
	if p.ends_with("college_2nd_floor_map.tscn"):
		return {"building": "college", "floor_id": "college_f2"}
	return {}


static func get_building_floors(building: String) -> Array:
	if building == "office":
		return OFFICE_FLOORS
	if building == "endgame":
		return ENDGAME_FLOORS
	return COLLEGE_FLOORS


static func get_scene_path(floor_id: String) -> String:
	match floor_id:
		"office_f1", "endgame_f1":
			return "res://Scenes/Ch3/Templates/office_floor_ground_template.tscn"
		"office_f2", "endgame_f2":
			return "res://Scenes/Ch3/Templates/office_floor_2_template.tscn"
		"office_f3", "endgame_f3":
			return "res://Scenes/Ch3/Templates/office_floor_3_template.tscn"
		"college_f1":
			return "res://Scenes/Ch2/College Indoor/college_map.tscn"
		"college_f2":
			return "res://Scenes/Ch2/College Indoor/Floors/college_2nd_floor_map.tscn"
	return ""


static func get_floor_data(floor_id: String) -> Dictionary:
	match floor_id:
		"endgame_f1":
			var d := get_floor_data("office_f1")
			d["id"] = "endgame_f1"
			d["building"] = "endgame"
			return d
		"endgame_f2":
			var d := get_floor_data("office_f2")
			d["id"] = "endgame_f2"
			d["building"] = "endgame"
			return d
		"endgame_f3":
			var d := get_floor_data("office_f3")
			d["id"] = "endgame_f3"
			d["building"] = "endgame"
			return d
		"office_f1":
			return {
				"id": "office_f1",
				"building": "office",
				"title": "DJQ Corp — Ground Floor",
				"short": "F1 · Ground",
				"rooms": [
					{"name": "", "is_corridor": true, "rect": Rect2(-520, 225, 743, 95), "color": Color(0.10, 0.14, 0.22, 0.95)},
					{"name": "Main Hallway", "is_corridor": true, "rect": Rect2(255, -32, 706, 257), "color": Color(0.10, 0.14, 0.22, 0.95)},
					{"name": "QA & Design", "rect": Rect2(-225, -162, 480, 292), "color": Color(0.17, 0.30, 0.38, 0.92)},
					{"name": "Sprint / Meeting", "rect": Rect2(961, -130, 447, 258), "color": Color(0.18, 0.28, 0.42, 0.92)},
					{"name": "Reception", "rect": Rect2(223, 225, 768, 282), "color": Color(0.16, 0.26, 0.44, 0.92)},
					{"name": "Locker Room", "rect": Rect2(991, 171, 578, 336), "color": Color(0.20, 0.26, 0.38, 0.92)},
					{"name": "Male CR", "rect": Rect2(-256, 320, 448, 159), "color": Color(0.15, 0.21, 0.31, 0.9)},
					{"name": "Female CR", "rect": Rect2(-737, 320, 449, 159), "color": Color(0.15, 0.21, 0.31, 0.9)},
				],
				"npcs": [
					{"name": "Kendra Barba", "role": "Receptionist", "room": "Reception", "pos": Vector2(560, 310)},
					{"name": "August Creed", "role": "Senior Tech Lead", "room": "Sprint / Meeting", "pos": Vector2(1077, -76)},
					{"name": "Celestina Balon", "role": "QA Lead", "room": "QA & Design", "pos": Vector2(20, -20)},
					{"name": "Mario Ellan Cruz", "role": "Client Representative", "room": "Hallway / Sprint", "pos": Vector2(793, 53)},
				],
				"exits": [
					{"icon": "🛗", "label": "Elevator", "pos": Vector2(608, -32)},
				],
			}
		"office_f2":
			return {
				"id": "office_f2",
				"building": "office",
				"title": "DJQ Corp — 2nd Floor",
				"short": "F2 · Dev Wing",
				"rooms": [
					{"name": "", "is_corridor": true, "rect": Rect2(-520, 160, 744, 160), "color": Color(0.10, 0.14, 0.22, 0.95)},
					{"name": "Main Hallway", "is_corridor": true, "rect": Rect2(224, -1, 1217, 218), "color": Color(0.10, 0.14, 0.22, 0.95)},
					{"name": "DevOps Room", "rect": Rect2(-224, -193, 448, 322), "color": Color(0.24, 0.25, 0.42, 0.92)},
					{"name": "Frontend Room", "rect": Rect2(991, -353, 450, 352), "color": Color(0.17, 0.30, 0.45, 0.92)},
					{"name": "Backend Room", "rect": Rect2(1441, -96, 480, 320), "color": Color(0.16, 0.33, 0.34, 0.92)},
					{"name": "Break Room", "rect": Rect2(224, 217, 800, 353), "color": Color(0.21, 0.29, 0.32, 0.92)},
					{"name": "Pantry", "rect": Rect2(1024, 217, 384, 262), "color": Color(0.26, 0.28, 0.21, 0.92)},
					{"name": "Male CR", "rect": Rect2(-256, 320, 448, 159), "color": Color(0.15, 0.21, 0.31, 0.9)},
					{"name": "Female CR", "rect": Rect2(-737, 320, 449, 159), "color": Color(0.15, 0.21, 0.31, 0.9)},
				],
				"npcs": [
					{"name": "Kenna Arizobal", "role": "Backend Lead", "room": "Backend Room", "pos": Vector2(1650, 40)},
					{"name": "Abel Abendaño", "role": "Frontend Dev", "room": "Frontend Room", "pos": Vector2(1210, -180)},
					{"name": "Reynalda", "role": "Staging / DevOps", "room": "DevOps Room", "pos": Vector2(0, -40)},
					{"name": "Noriela, Luka & Patricio", "role": "Break Room Staff", "room": "Break Room / Pantry", "pos": Vector2(680, 360)},
				],
				"exits": [
					{"icon": "🛗", "label": "Elevator", "pos": Vector2(608, -32)},
				],
			}
		"office_f3":
			return {
				"id": "office_f3",
				"building": "office",
				"title": "DJQ Corp — 3rd Floor",
				"short": "F3 · Executive",
				"rooms": [
					{"name": "Main Hallway", "is_corridor": true, "rect": Rect2(-96, 0, 1312, 220), "color": Color(0.10, 0.14, 0.22, 0.95)},
					{"name": "", "is_corridor": true, "rect": Rect2(863, -97, 353, 97), "color": Color(0.10, 0.14, 0.22, 0.95)},
					{"name": "", "is_corridor": true, "rect": Rect2(64, 220, 608, 100), "color": Color(0.10, 0.14, 0.22, 0.95)},
					{"name": "Server Room", "rect": Rect2(-576, -160, 480, 288), "color": Color(0.34, 0.18, 0.22, 0.92)},
					{"name": "IT Storage", "rect": Rect2(-96, -322, 320, 322), "color": Color(0.25, 0.25, 0.36, 0.92)},
					{"name": "Lead's Office", "rect": Rect2(863, -481, 384, 384), "color": Color(0.19, 0.30, 0.44, 0.92)},
					{"name": "Executive Boardroom", "rect": Rect2(1216, -96, 481, 320), "color": Color(0.28, 0.23, 0.40, 0.92)},
					{"name": "Male CR", "rect": Rect2(64, 320, 288, 320), "color": Color(0.15, 0.21, 0.31, 0.9)},
					{"name": "Female CR", "rect": Rect2(384, 320, 288, 320), "color": Color(0.15, 0.21, 0.31, 0.9)},
				],
				"npcs": [
					{"name": "Ivana Gabani", "role": "Engineering Lead", "room": "Lead's Office", "pos": Vector2(1040, -300)},
					{"name": "Divino Cinaon", "role": "Systems / Infra", "room": "Server Room", "pos": Vector2(-330, -20)},
					{"name": "Tercio Ramos", "role": "IT Security", "room": "IT Storage", "pos": Vector2(60, -160)},
					{"name": "Julia Roa", "role": "Executive Director", "room": "Executive Boardroom", "pos": Vector2(1440, 40)},
				],
				"exits": [
					{"icon": "🛗", "label": "Elevator", "pos": Vector2(608, -32)},
				],
			}
		"college_f1":
			return {
				"id": "college_f1",
				"building": "college",
				"title": "College — Ground Floor",
				"short": "College F1",
				"rooms": [
					{"name": "Main Hallway & Stairs", "is_corridor": true, "rect": Rect2(358, -200, 256, 1120), "color": Color(0.10, 0.14, 0.22, 0.95)},
					{"name": "Lab 101 (Prof. Markup)", "rect": Rect2(-100, -120, 458, 360), "color": Color(0.32, 0.22, 0.22, 0.92)},
					{"name": "Restrooms", "rect": Rect2(-100, 240, 458, 180), "color": Color(0.15, 0.21, 0.31, 0.9)},
					{"name": "Lab 102 (Prof. View)", "rect": Rect2(-100, 420, 458, 360), "color": Color(0.17, 0.32, 0.28, 0.92)},
					{"name": "Campus Shop", "rect": Rect2(614, -120, 420, 270), "color": Color(0.26, 0.30, 0.20, 0.92)},
					{"name": "Lab 103 (Prof. Syntax)", "rect": Rect2(614, 150, 420, 340), "color": Color(0.17, 0.28, 0.42, 0.92)},
					{"name": "Lab 104 (Prof. Query)", "rect": Rect2(614, 490, 420, 360), "color": Color(0.30, 0.26, 0.18, 0.92)},
				],
				"npcs": [
					{"name": "Prof. Markup (Y1S1)", "role": "HTML & CSS", "room": "Lab 101", "pos": Vector2(128, 4)},
					{"name": "Prof. Syntax (Y1S2)", "role": "Python OOP", "room": "Lab 103", "pos": Vector2(800, 310)},
					{"name": "Prof. View (Y2S1)", "role": "Django Views", "room": "Lab 102", "pos": Vector2(127, 553)},
					{"name": "Prof. Query (Y2S2)", "role": "Models & ORM", "room": "Lab 104", "pos": Vector2(666, 693)},
					{"name": "Campus Shopkeeper", "role": "Items & Boosts", "room": "Campus Shop", "pos": Vector2(669, 73)},
				],
				"exits": [
					{"icon": "🪜", "label": "Stairs L", "pos": Vector2(336, -96)},
					{"icon": "🪜", "label": "Stairs R", "pos": Vector2(592, -96)},
				],
			}
		"college_f2":
			return {
				"id": "college_f2",
				"building": "college",
				"title": "College — 2nd Floor",
				"short": "College F2",
				"rooms": [
					{"name": "2F Hallway & Stairs", "is_corridor": true, "rect": Rect2(358, -160, 256, 1040), "color": Color(0.10, 0.14, 0.22, 0.95)},
					{"name": "Lab 201 (Prof. Token)", "rect": Rect2(-100, -120, 458, 360), "color": Color(0.32, 0.21, 0.32, 0.92)},
					{"name": "Restrooms", "rect": Rect2(-100, 240, 458, 180), "color": Color(0.15, 0.21, 0.31, 0.9)},
					{"name": "Lab 202 (Prof. Auth)", "rect": Rect2(-100, 420, 458, 360), "color": Color(0.22, 0.21, 0.40, 0.92)},
					{"name": "Thesis Defense Room", "rect": Rect2(614, -120, 460, 340), "color": Color(0.34, 0.19, 0.23, 0.92)},
					{"name": "Lab 203 (Prof. REST)", "rect": Rect2(614, 420, 460, 360), "color": Color(0.16, 0.30, 0.38, 0.92)},
				],
				"npcs": [
					{"name": "Prof. Token (Y3S1)", "role": "Forms & CSRF", "room": "Lab 201", "pos": Vector2(128, 7)},
					{"name": "Prof. Auth (Y3S2)", "role": "Auth & Security", "room": "Lab 202", "pos": Vector2(129, 551)},
					{"name": "Prof. REST (Midyear)", "role": "DRF & APIs", "room": "Lab 203", "pos": Vector2(749, 579)},
					{"name": "Panelists Cruz, Santos & Reyes", "role": "Thesis Defense", "room": "Thesis Defense Room", "pos": Vector2(815, 67)},
				],
				"exits": [
					{"icon": "🪜", "label": "Stairs L", "pos": Vector2(380, -74)},
					{"icon": "🪜", "label": "Stairs R", "pos": Vector2(550, -74)},
				],
			}
	return {}


static func compute_bounds(rooms: Array) -> Rect2:
	if rooms.is_empty():
		return Rect2(-500, -500, 1500, 1000)
	var b: Rect2 = rooms[0]["rect"]
	for i in range(1, rooms.size()):
		b = b.merge(rooms[i]["rect"])
	return b.grow(80.0)
