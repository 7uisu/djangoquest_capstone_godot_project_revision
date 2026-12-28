extends Node

const MUSIC_BUS_NAME := "Music"
const SFX_BUS_NAME := "SFX"
const SETTINGS_PATH := "user://audio_settings.cfg"
const FADE_DURATION := 0.45
const AMBIENT_FADE_DURATION := 0.8

const TRACK_PATHS := {
	"MAIN_MENU_MUSIC": "res://Sounds/BACKGROUND_MUSICS/MAIN_MENU_MUSIC.mp3",
	"Introduction_Music": "res://Sounds/BACKGROUND_MUSICS/Introduction_Music.mp3",
	"INSIDE_SCHOOL_MAP": "res://Sounds/BACKGROUND_MUSICS/INSIDE_SCHOOL_MAP.mp3",
	"SHS_PROFESSOR_TEACHING": "res://Sounds/BACKGROUND_MUSICS/SHS_PROFESSOR_TEACHING.mp3",
	"REMEDIAL": "res://Sounds/BACKGROUND_MUSICS/REMEDIAL.mp3",
	"OUTSIDE_SCHOOL": "res://Sounds/BACKGROUND_MUSICS/OUTSIDE_SCHOOL.mp3",
	"11-7_PROF CUTSCENE": "res://Sounds/BACKGROUND_MUSICS/11-7_PROF CUTSCENE.mp3",
	"INTERNET_CAFE": "res://Sounds/BACKGROUND_MUSICS/INTERNET_CAFE.mp3",
	"SPAGHETTI_MAN_CUTSCENE": "res://Sounds/BACKGROUND_MUSICS/SPAGHETTI_MAN_CUTSCENE.mp3",
	"GRADUATION_DAY": "res://Sounds/BACKGROUND_MUSICS/GRADUATION_DAY.mp3",
	"CHOOSE YOUR FAVORITE PROFESSOR": "res://Sounds/BACKGROUND_MUSICS/CHOOSE YOUR FAVORITE PROFESSOR.mp3",
	"INSIDE_COLLEGE_MAP": "res://Sounds/BACKGROUND_MUSICS/INSIDE_COLLEGE_MAP.mp3",
	"Professor_Markup": "res://Sounds/BACKGROUND_MUSICS/Professor_Markup.mp3",
	"Professor_Syntax": "res://Sounds/BACKGROUND_MUSICS/Professor_Syntax.mp3",
	"Professor_View": "res://Sounds/BACKGROUND_MUSICS/Professor_View.mp3",
	"Professor_Query": "res://Sounds/BACKGROUND_MUSICS/Professor_Query.mp3",
	"Professor_Token": "res://Sounds/BACKGROUND_MUSICS/Professor_Token.mp3",
	"Professor_Auth": "res://Sounds/BACKGROUND_MUSICS/Professor_Auth.mp3",
	"Professor_Rest": "res://Sounds/BACKGROUND_MUSICS/Professor_Rest.mp3",
	"STUDENT_CHALLENGES": "res://Sounds/BACKGROUND_MUSICS/STUDENT_CHALLENGES.mp3",
	"PPT": "res://Sounds/BACKGROUND_MUSICS/PPT.mp3",
	"REMOVAL EXAMS": "res://Sounds/BACKGROUND_MUSICS/REMOVAL EXAMS.mp3",
}

const SFX_PATHS := {
	"air_condition": "res://Sounds/SFX/aircondition.mp3",
	"alarm_pulse": "res://Sounds/SFX/alarm pulse.mp3",
	"credits_swell": "res://Sounds/SFX/bgm credits swell.mp3",
	"coffee_mug": "res://Sounds/SFX/coffe_mug_placed.mp3",
	"classic_door_close": "res://Sounds/SFX/dragon-studio-close-door-382723.mp3",
	"classic_door_open": "res://Sounds/SFX/dragon-studio-door-opening-454242.mp3",
	"computer_error": "res://Sounds/SFX/computer error alert.mp3",
	"door_close": "res://Sounds/SFX/door closing.mp3",
	"door_chime": "res://Sounds/SFX/door sensor chime.mp3",
	"door_slide_open": "res://Sounds/SFX/door_slide_open.wav",
	"elevator_arrival": "res://Sounds/SFX/elevator arrival.mp3",
	"emergency_beep": "res://Sounds/SFX/emergancy beep.mp3",
	"footstep_tiles": "res://Sounds/SFX/footstep polished tiles.mp3",
	"lobby_ambience": "res://Sounds/SFX/general lobby abience.mp3",
	"gentle_knock": "res://Sounds/SFX/gentle knock.mp3",
	"gentle_wind": "res://Sounds/SFX/gentle wind rustling trees.mp3",
	"hard_drive_start": "res://Sounds/SFX/hard drive spin up.mp3",
	"heavy_door_open": "res://Sounds/SFX/heavy door opening.mp3",
	"high_five": "res://Sounds/SFX/high five.mp3",
	"item_fanfare": "res://Sounds/SFX/item fanfare.mp3",
	"keyboard_typing": "res://Sounds/SFX/keyboard typing.mp3",
	"metallic_locker": "res://Sounds/SFX/metallic locker.mp3",
	"mouse_click": "res://Sounds/SFX/mouse clicking.mp3",
	"notification": "res://Sounds/SFX/notification.mp3",
	"object_sliding": "res://Sounds/SFX/object sliding.mp3",
	"pen_signing": "res://Sounds/SFX/pen signing.mp3",
	"phone_connected": "res://Sounds/SFX/phone call connected.mp3",
	"papers_rustle": "res://Sounds/SFX/rustling papers.mp3",
	"seal_stamp": "res://Sounds/SFX/seal stamp.mp3",
	"phone_vibration": "res://Sounds/SFX/smartphone vibration.mp3",
	"street_traffic": "res://Sounds/SFX/street traffic outside.mp3",
	"walking": "res://Sounds/SFX/u_3x9ga8wevj-walking-sound-effect-272246.mp3",
}

var _music_player: AudioStreamPlayer
var _track_cache: Dictionary = {}
var _sfx_cache: Dictionary = {}
var _sfx_last_played_ms: Dictionary = {}
var _loop_sfx_players: Dictionary = {}
var _current_track: String = ""
var _current_scene_path: String = ""
var _music_volume: float = 0.75
var _sfx_volume: float = 0.85
var _fade_tween: Tween = null
var _pending_track: String = ""
var _ambient_player: AudioStreamPlayer
var _ambient_tween: Tween = null
var _current_ambient: String = ""
var _pending_ambient: String = ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_audio_bus(MUSIC_BUS_NAME)
	_ensure_audio_bus(SFX_BUS_NAME)
	_load_settings()

	_music_player = AudioStreamPlayer.new()
	_music_player.name = "BackgroundMusicPlayer"
	_music_player.bus = MUSIC_BUS_NAME
	_music_player.volume_db = -80.0
	add_child(_music_player)
	_music_player.finished.connect(_on_music_finished)
	_ambient_player = AudioStreamPlayer.new()
	_ambient_player.name = "SceneAmbiencePlayer"
	_ambient_player.bus = SFX_BUS_NAME
	_ambient_player.volume_db = -80.0
	add_child(_ambient_player)

	_apply_volumes()

	get_tree().node_added.connect(_on_node_added)
	_route_audio_tree(get_tree().root)

	_current_scene_path = _get_current_scene_path()
	play_scene_music(true)
	set_process(true)

func _process(_delta: float) -> void:
	var scene_path = _get_current_scene_path()
	if scene_path == _current_scene_path:
		return

	var previous_scene_path := _current_scene_path
	_current_scene_path = scene_path
	play_scene_music()
	if _is_office_floor_scene(scene_path) and _is_office_floor_scene(previous_scene_path):
		play_sfx("elevator_arrival", -5.0)

func play_track(track_key: String, restart: bool = false) -> void:
	if track_key == "":
		return

	var stream = _get_track_stream(track_key)
	if stream == null:
		return

	if not restart and _current_track == track_key and _music_player.playing and _pending_track == track_key:
		return

	_pending_track = track_key
	_transition_to_track(track_key, stream)

func play_scene_music(restart: bool = false) -> void:
	var scene_track = _resolve_scene_track(_current_scene_path)
	if scene_track != "":
		play_track(scene_track, restart)
	else:
		_stop_music()
	_set_scene_ambience(_resolve_scene_ambience(_current_scene_path))

func play_sfx(sfx_key: String, volume_db: float = 0.0, pitch_scale: float = 1.0, cooldown_sec: float = 0.0, max_duration_sec: float = 0.0) -> void:
	var now_ms := Time.get_ticks_msec()
	if cooldown_sec > 0.0 and now_ms - int(_sfx_last_played_ms.get(sfx_key, -1000000)) < int(cooldown_sec * 1000.0):
		return
	var stream := _get_sfx_stream(sfx_key)
	if stream == null:
		return
	_sfx_last_played_ms[sfx_key] = now_ms
	var player := AudioStreamPlayer.new()
	player.bus = SFX_BUS_NAME
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = pitch_scale
	add_child(player)
	player.finished.connect(player.queue_free, CONNECT_ONE_SHOT)
	player.play()
	if max_duration_sec > 0.0:
		get_tree().create_timer(max_duration_sec).timeout.connect(_stop_sfx_player.bind(player), CONNECT_ONE_SHOT)

func _stop_sfx_player(player: AudioStreamPlayer) -> void:
	if is_instance_valid(player):
		player.stop()
		player.queue_free()

func set_loop_sfx(sfx_key: String, enabled: bool, volume_db: float = -10.0) -> void:
	var player := _loop_sfx_players.get(sfx_key) as AudioStreamPlayer
	if not enabled:
		if player and player.playing:
			player.stop()
		return
	var stream := _get_sfx_stream(sfx_key)
	if stream == null:
		return
	if player == null:
		player = AudioStreamPlayer.new()
		player.name = "LoopingSFX_" + sfx_key
		player.bus = SFX_BUS_NAME
		add_child(player)
		_loop_sfx_players[sfx_key] = player
	if player.playing and player.stream == stream:
		return
	_prepare_stream_for_looping(stream)
	player.stream = stream
	player.volume_db = volume_db
	player.play()

func _get_sfx_stream(sfx_key: String) -> AudioStream:
	if _sfx_cache.has(sfx_key):
		return _sfx_cache[sfx_key]
	if not SFX_PATHS.has(sfx_key):
		push_warning("AudioManager: Unknown SFX key: " + sfx_key)
		return null
	var stream := load(String(SFX_PATHS[sfx_key])) as AudioStream
	if stream == null:
		push_warning("AudioManager: Could not load SFX: " + String(SFX_PATHS[sfx_key]))
		return null
	_sfx_cache[sfx_key] = stream
	return stream

func _set_scene_ambience(ambient_key: String) -> void:
	if ambient_key == "":
		_stop_ambience()
	else:
		_play_ambience(ambient_key)

func _play_ambience(ambient_key: String) -> void:
	if _current_ambient == ambient_key and _ambient_player.playing and _pending_ambient == ambient_key:
		return
	var stream := _get_sfx_stream(ambient_key)
	if stream == null:
		return
	_pending_ambient = ambient_key
	if _ambient_tween and _ambient_tween.is_valid():
		_ambient_tween.kill()
	if _ambient_player.playing:
		_ambient_tween = create_tween()
		_ambient_tween.tween_property(_ambient_player, "volume_db", -80.0, AMBIENT_FADE_DURATION)
		_ambient_tween.finished.connect(_start_ambience_after_fade.bind(ambient_key, stream), CONNECT_ONE_SHOT)
		return
	_start_ambience_after_fade(ambient_key, stream)

func _start_ambience_after_fade(ambient_key: String, stream: AudioStream) -> void:
	if _pending_ambient != ambient_key:
		return
	_prepare_stream_for_looping(stream)
	_ambient_player.stream = stream
	_ambient_player.volume_db = -80.0
	_ambient_player.play()
	_current_ambient = ambient_key
	_ambient_tween = create_tween()
	_ambient_tween.tween_property(_ambient_player, "volume_db", -18.0, AMBIENT_FADE_DURATION)

func _stop_ambience() -> void:
	_pending_ambient = ""
	if _ambient_tween and _ambient_tween.is_valid():
		_ambient_tween.kill()
	if not _ambient_player.playing:
		_current_ambient = ""
		return
	var stopped_ambient := _current_ambient
	_ambient_tween = create_tween()
	_ambient_tween.tween_property(_ambient_player, "volume_db", -80.0, AMBIENT_FADE_DURATION)
	_ambient_tween.finished.connect(_finish_ambience_stop.bind(stopped_ambient), CONNECT_ONE_SHOT)

func _finish_ambience_stop(stopped_ambient: String) -> void:
	if _pending_ambient != "" or _current_ambient != stopped_ambient:
		return
	_ambient_player.stop()
	_ambient_player.stream = null
	_current_ambient = ""

func _stop_music() -> void:
	_pending_track = ""
	if _fade_tween and _fade_tween.is_valid():
		_fade_tween.kill()

	if not _music_player.playing:
		_current_track = ""
		return

	var stopped_track := _current_track
	_fade_tween = create_tween()
	_fade_tween.tween_property(_music_player, "volume_db", -80.0, FADE_DURATION)
	_fade_tween.finished.connect(_finish_music_stop.bind(stopped_track), CONNECT_ONE_SHOT)

func _finish_music_stop(stopped_track: String) -> void:
	if _pending_track != "" or _current_track != stopped_track:
		return
	_music_player.stop()
	_music_player.stream = null
	_current_track = ""

func get_current_track() -> String:
	return _current_track

func is_playing_music() -> bool:
	return _music_player != null and _music_player.playing

func _transition_to_track(track_key: String, stream: AudioStream) -> void:
	if _fade_tween and _fade_tween.is_valid():
		_fade_tween.kill()

	if _music_player.playing and _music_player.stream != null:
		_fade_tween = create_tween()
		_fade_tween.tween_property(_music_player, "volume_db", -80.0, FADE_DURATION)
		_fade_tween.finished.connect(_start_track_after_fade.bind(track_key, stream), CONNECT_ONE_SHOT)
		return
	_start_track_after_fade(track_key, stream)

func _start_track_after_fade(track_key: String, stream: AudioStream) -> void:
	if _pending_track != track_key:
		return
	_current_track = track_key
	_prepare_stream_for_looping(stream)
	if _music_player.stream != stream:
		_music_player.stream = stream
	_music_player.volume_db = -80.0
	_music_player.play()

	_fade_tween = create_tween()
	_fade_tween.tween_property(_music_player, "volume_db", 0.0, FADE_DURATION)

func set_music_volume(value: float) -> void:
	_music_volume = clampf(value, 0.0, 1.0)
	_apply_bus_volume(MUSIC_BUS_NAME, _music_volume)
	_save_settings()

func set_sfx_volume(value: float) -> void:
	_sfx_volume = clampf(value, 0.0, 1.0)
	_apply_bus_volume(SFX_BUS_NAME, _sfx_volume)
	_save_settings()

func get_music_volume() -> float:
	return _music_volume

func get_sfx_volume() -> float:
	return _sfx_volume

func _ensure_audio_bus(bus_name: String) -> void:
	if AudioServer.get_bus_index(bus_name) != -1:
		return

	AudioServer.add_bus(AudioServer.get_bus_count())
	AudioServer.set_bus_name(AudioServer.get_bus_count() - 1, bus_name)

func _apply_volumes() -> void:
	_apply_bus_volume(MUSIC_BUS_NAME, _music_volume)
	_apply_bus_volume(SFX_BUS_NAME, _sfx_volume)

func _apply_bus_volume(bus_name: String, linear_value: float) -> void:
	var bus_index = AudioServer.get_bus_index(bus_name)
	if bus_index == -1:
		return
	AudioServer.set_bus_volume_db(bus_index, _linear_to_db(linear_value))

func _linear_to_db(value: float) -> float:
	if value <= 0.001:
		return -80.0
	return linear_to_db(value)

func _get_track_stream(track_key: String) -> AudioStream:
	if _track_cache.has(track_key):
		return _track_cache[track_key]

	if not TRACK_PATHS.has(track_key):
		push_warning("AudioManager: Unknown track key: " + track_key)
		return null

	var path = String(TRACK_PATHS[track_key])
	if not ResourceLoader.exists(path):
		push_warning("AudioManager: Missing music file: " + path)
		return null

	var stream = load(path)
	if stream is AudioStream:
		_prepare_stream_for_looping(stream)
		_track_cache[track_key] = stream
		return stream

	push_warning("AudioManager: Resource is not an AudioStream: " + path)
	return null

func _prepare_stream_for_looping(stream: AudioStream) -> void:
	if stream == null:
		return

	if _has_property(stream, "loop"):
		stream.set("loop", true)
	if _has_property(stream, "loop_mode"):
		stream.set("loop_mode", 1)

func _has_property(object: Object, property_name: String) -> bool:
	for property in object.get_property_list():
		if String(property.get("name", "")) == property_name:
			return true
	return false

func _on_music_finished() -> void:
	if _current_track == "" or _music_player.stream == null:
		return

	_music_player.volume_db = -80.0
	_music_player.play()
	if _fade_tween and _fade_tween.is_valid():
		_fade_tween.kill()
	_fade_tween = create_tween()
	_fade_tween.tween_property(_music_player, "volume_db", 0.0, FADE_DURATION)

func _get_current_scene_path() -> String:
	var scene = get_tree().current_scene
	if scene == null:
		return ""
	return String(scene.scene_file_path)

func _resolve_scene_track(scene_path: String) -> String:
	if scene_path.ends_with("login_screen.tscn") or scene_path.ends_with("main_menu.tscn") or scene_path.ends_with("gender_select.tscn"):
		return "MAIN_MENU_MUSIC"
	if scene_path.contains("main_office") or scene_path.contains("/End Game Office/") or scene_path.ends_with("story_ending_office_cutscene.tscn"):
		return "STUDENT_CHALLENGES"
	if scene_path.ends_with("intro_slides.tscn"):
		return "Introduction_Music"
	if scene_path.ends_with("learning_mode.tscn") or scene_path.ends_with("learning_professor_select.tscn"):
		return "CHOOSE YOUR FAVORITE PROFESSOR"
	if scene_path.ends_with("python_history_quiz_game.tscn"):
		return "SHS_PROFESSOR_TEACHING"
	if scene_path.ends_with("school_map.tscn") or scene_path.ends_with("school_map_npc_challenges_testing.tscn"):
		return "INSIDE_SCHOOL_MAP"
	if scene_path.ends_with("outdoor_map_convenience_store_cutscene2.tscn"):
		return "11-7_PROF CUTSCENE"
	if scene_path.ends_with("outdoor_map.tscn") or scene_path.ends_with("outdoor_map_local_backup.tscn"):
		return "OUTSIDE_SCHOOL"
	if scene_path.ends_with("internet_cafe_map.tscn") or scene_path.ends_with("internet_cafe_map_cutscene.tscn"):
		return "INTERNET_CAFE"
	if scene_path.ends_with("removal_quiz_game.tscn"):
		return "REMOVAL EXAMS"
	if scene_path.ends_with("college_map.tscn") or scene_path.ends_with("college_2nd_floor_map.tscn"):
		return "INSIDE_COLLEGE_MAP"
	if scene_path.ends_with("college_graduation_after_ojt_scene.tscn"):
		return "GRADUATION_DAY"
	return ""

func _resolve_scene_ambience(scene_path: String) -> String:
	if scene_path.ends_with("outdoor_map.tscn"):
		return "gentle_wind"
	if scene_path.ends_with("internet_cafe_map.tscn") or scene_path.ends_with("internet_cafe_map_cutscene.tscn"):
		return "street_traffic"
	if scene_path.ends_with("main_office_3_floor_map.tscn"):
		return "lobby_ambience"
	if scene_path.ends_with("school_map.tscn") or scene_path.ends_with("college_map.tscn") or scene_path.ends_with("college_2nd_floor_map.tscn"):
		return "air_condition"
	if scene_path.contains("main_office") or scene_path.contains("story_ending_office"):
		return "air_condition"
	return ""

func _is_office_floor_scene(scene_path: String) -> bool:
	return scene_path.contains("main_office_3_floor_map")

func _on_node_added(node: Node) -> void:
	_route_audio_tree(node)

func _route_audio_tree(node: Node) -> void:
	_route_audio_node(node)
	for child in node.get_children():
		_route_audio_tree(child)

func _route_audio_node(node: Node) -> void:
	if node == _music_player:
		return
	if node is AudioStreamPlayer or node is AudioStreamPlayer2D or node is AudioStreamPlayer3D:
		if String(node.bus) == "" or String(node.bus) == "Master":
			node.bus = SFX_BUS_NAME

func _load_settings() -> void:
	var config = ConfigFile.new()
	if config.load(SETTINGS_PATH) != OK:
		return
	_music_volume = float(config.get_value("audio", "music_volume", _music_volume))
	_sfx_volume = float(config.get_value("audio", "sfx_volume", _sfx_volume))

func _save_settings() -> void:
	var config = ConfigFile.new()
	config.set_value("audio", "music_volume", _music_volume)
	config.set_value("audio", "sfx_volume", _sfx_volume)
	config.save(SETTINGS_PATH)
