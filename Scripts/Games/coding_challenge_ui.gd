# coding_challenge_ui.gd — DjangoQuest IDE: VSCode-style coding minigame controller
# Attach to the root Control of coding_challenge_ui.tscn
extends Control

const MISSION_TEXT_FONT := preload("res://Textures/Fonts/Pixelify_Sans/static/PixelifySans-Regular.ttf")
const MISSION_TEXT_BOLD_FONT := preload("res://Textures/Fonts/Pixelify_Sans/static/PixelifySans-Bold.ttf")

const SHARED_CHECKED_CHALLENGE_DATA := preload("res://Scripts/Games/shared_checked_challenge_data.gd")

signal challenge_completed(success: bool, challenge_id: String)
signal challenge_failed
signal hint_used
signal alt_tab_to_gethub
signal intro_dismissed

@export_group("Guided Mission Steps")
@export var guided_completed_prefix: String = "✓ "
@export var guided_active_prefix: String = "▶ "
@export var guided_pending_prefix: String = "○ "
@export var guided_hint_button_label: String = "Show step hint"
@export var guided_completed_title_color: Color = Color("7ee787")
@export var guided_completed_description_color: Color = Color("8b949e")
@export var guided_completed_background: Color = Color("13251c")
@export var guided_completed_border: Color = Color("238636")
@export var guided_active_title_color: Color = Color("f0f6fc")
@export var guided_active_description_color: Color = Color("c9d1d9")
@export var guided_active_background: Color = Color("161b22")
@export var guided_active_border: Color = Color("1f6feb")
@export var guided_active_glow_color: Color = Color(0.12, 0.43, 0.92, 0.45)
@export_range(0, 16, 1) var guided_active_glow_size: int = 6
@export_range(0, 8, 1) var guided_active_accent_width: int = 3
@export var guided_pending_title_color: Color = Color("484f58")
@export var guided_pending_description_color: Color = Color("484f58")
@export var guided_pending_background: Color = Color("0d1117")
@export var guided_pending_border: Color = Color("21262d")
@export_range(8, 24, 1) var guided_title_font_size: int = 12
@export_range(8, 24, 1) var guided_description_font_size: int = 11
@export_range(0, 16, 1) var guided_row_padding: int = 8
@export_range(0, 16, 1) var guided_row_separation: int = 4
@export_range(0, 16, 1) var guided_row_corner_radius: int = 4

# ─── Challenge Data ──────────────────────────────────────────────────────────
var current_challenge: Dictionary = {}
var selected_option: int = -1
var is_completed: bool = false
var timer_running: bool = false
var time_remaining: float = 0.0
var is_free_type: bool = false  # true when challenge uses free typing instead of options
var is_terminal: bool = false   # true for terminal command challenges
var is_dark_theme: bool = true  # light theme troll toggle
var hide_close_button: bool = false  # when true, prevent closing (NPC challenges)
var is_student_sequence: bool = false # explicitly for the rapid-fire NPC loop
var office_gethub_enabled: bool = false
var music_track_override: String = ""
var activity_mode: String = "story"
@export var show_pre_ide_intro: bool = true
@export var show_laptop_transition: bool = true
var skip_laptop_transition: bool = false

var _attempts: int = 0  # tracks incorrect submissions
var _activity_attempt_count: int = 0
var _activity_hints_count: int = 0
var _activity_recorded: bool = false
var _activity_reported_attempts: int = 0
var _activity_reported_hints: int = 0
var _terminal_shell: PanelContainer = null
var _terminal_history_rtl: RichTextLabel = null
var _terminal_prompt_lbl: Label = null
var _terminal_title_lbl: Label = null
var _terminal_cmd_input: LineEdit = null
var _terminal_cmd_history: Array[String] = []
var _terminal_cmd_hist_idx: int = -1
var _terminal_prompt_str: String = "(venv) dev@djq-corp:~/djq_portal$"
var _terminal_venv_active: bool = false
var _reset_code_btn: Button = null
var _free_hints_revealed: int = 0     # how many free hints are visible in OverflowStack
var MAX_FREE_HINTS: int = 3         # maximum free hints per challenge
var _challenge_active: bool = false   # true while player is working on a challenge (for log censoring)
var _reveal_hint_button: Button = null
var why_button: Button = null
var why_overlay: PanelContainer = null
var why_text_label: RichTextLabel = null
var _current_why_text: String = ""
var project_tree_view: Tree = null
var project_tree_panel: PanelContainer = null
var terminal_prefix_label: Label = null
var _active_file_name: String = ""
var _file_buffers: Dictionary = {}
var _guided_steps: Array[Dictionary] = []
var _guided_step_rows: Array[Control] = []
var _guided_completed: Array[bool] = []
var _guided_action_history: Dictionary = {}
var _typing_sfx_timer: Timer

# ─── Node References ─────────────────────────────────────────────────────────
# Screens
@onready var ide_screen: Control = $IDEScreen
@onready var browser_screen: Control = $BrowserScreen
var _is_browser_visible: bool = false

@onready var title_label: Label = $IDEScreen/TitleBar/TitleLabel
@onready var timer_label: Label = $IDEScreen/TitleBar/TimerLabel
@onready var close_button: Button = $IDEScreen/TitleBar/CloseButton
@onready var gear_button: Button = $IDEScreen/TitleBar/GearButton
@onready var gethub_button: Button = $IDEScreen/TitleBar/GetHubButton

# Mission Panel
@onready var mission_title: Label = $IDEScreen/MainContent/MissionPanel/MissionScroll/MissionVBox/MissionTitle
@onready var steps_container: VBoxContainer = $IDEScreen/MainContent/MissionPanel/MissionScroll/MissionVBox/StepsContainer
@onready var hint_button: Button = $IDEScreen/MainContent/MissionPanel/MissionScroll/MissionVBox/HintButton
@onready var hint_label: RichTextLabel = $IDEScreen/MainContent/MissionPanel/MissionScroll/MissionVBox/HintLabel
@onready var overflow_stack_button: Button = $IDEScreen/MainContent/MissionPanel/MissionScroll/MissionVBox/OverflowStackButton
@onready var alt_tab_button: Button = $IDEScreen/MainContent/MissionPanel/MissionScroll/MissionVBox/AltTabButton

# Code Panel
@onready var file_tabs_container: HBoxContainer = $IDEScreen/MainContent/CodePanel/CodeVBox/FileTabs
@onready var file_tab_label: Label = $IDEScreen/MainContent/CodePanel/CodeVBox/FileTabs/FileTab
@onready var code_display: RichTextLabel = $IDEScreen/MainContent/CodePanel/CodeVBox/CodeScroll/CodeDisplay
@onready var code_edit: CodeEdit = $IDEScreen/MainContent/CodePanel/CodeVBox/CodeEditor
@onready var code_scroll: ScrollContainer = $IDEScreen/MainContent/CodePanel/CodeVBox/CodeScroll
@onready var options_label: Label = $IDEScreen/MainContent/CodePanel/CodeVBox/OptionsLabel
@onready var options_container: VBoxContainer = $IDEScreen/MainContent/CodePanel/CodeVBox/OptionsContainer
@onready var free_type_edit: TextEdit = $IDEScreen/MainContent/CodePanel/CodeVBox/FreeTypeEdit
@onready var linter_label: RichTextLabel = $IDEScreen/MainContent/CodePanel/CodeVBox/LinterLabel

# Terminal Strip (bottom of code panel)
@onready var terminal_strip: PanelContainer = $IDEScreen/MainContent/CodePanel/CodeVBox/TerminalStrip
@onready var terminal_header: Label = $IDEScreen/MainContent/CodePanel/CodeVBox/TerminalStrip/TerminalVBox/TerminalHeader
@onready var terminal_output: RichTextLabel = $IDEScreen/MainContent/CodePanel/CodeVBox/TerminalStrip/TerminalVBox/TerminalScroll/TerminalOutput

# Browser Screen
@onready var browser_back_btn: Button = $BrowserScreen/BrowserToolbar/BackToIDEButton
@onready var browser_address: Label = $BrowserScreen/BrowserToolbar/AddressBar
@onready var reload_button: Button = $BrowserScreen/BrowserToolbar/ReloadButton
@onready var browser_preview: RichTextLabel = $BrowserScreen/BrowserMargin/BrowserPreview

# Bottom Bar
@onready var run_button: Button = $IDEScreen/BottomBar/RunButton
@onready var progress_label: Label = $IDEScreen/BottomBar/ProgressLabel
@onready var feedback_label: Label = $IDEScreen/BottomBar/FeedbackLabel

# Results Overlay
@onready var results_overlay: PanelContainer = $ResultsOverlay
@onready var results_title: Label = $ResultsOverlay/ResultsVBox/ResultsTitle
@onready var results_text: Label = $ResultsOverlay/ResultsVBox/ResultsText
@onready var source_label: Label = $ResultsOverlay/ResultsVBox/SourceLabel
@onready var source_button: Button = $ResultsOverlay/ResultsVBox/SourceButton
@onready var continue_button: Button = $ResultsOverlay/ResultsVBox/ContinueButton
var _current_source_url: String = ""

# Audio
@onready var correct_sfx: AudioStreamPlayer = $CorrectSFX
@onready var wrong_sfx: AudioStreamPlayer = $WrongSFX
@onready var keypad_sfx: AudioStreamPlayer = $KeypadSFX
@onready var mouse_click_sfx: AudioStreamPlayer = $MouseClickSFX
var _keypad_cooldown: float = 0.0
const KEYPAD_COOLDOWN_TIME: float = 0.15  # seconds between keypad clicks

# Light Theme Troll
@onready var light_flash: ColorRect = $LightFlash
@onready var troll_dialogue: PanelContainer = $TrollDialogue
@onready var troll_name: Label = $TrollDialogue/TrollMargin/TrollVBox/TrollName
@onready var troll_text: RichTextLabel = $TrollDialogue/TrollMargin/TrollVBox/TrollText
@onready var troll_continue: Label = $TrollDialogue/TrollMargin/TrollVBox/TrollContinue
var _troll_tween: Tween = null
var _light_theme_tween: Tween = null
var _light_theme_origin: Vector2 = Vector2.ZERO
var _light_theme_origin_set: bool = false
var _troll_lines: Array = []
var _troll_line_index: int = 0
var _troll_typing: bool = false

# Overflow Stack (overlay on top of everything)
@onready var overflow_overlay: PanelContainer = $OverflowStackOverlay
@onready var stack_question: Label = $OverflowStackOverlay/StackVBox/StackQuestion
@onready var stack_votes: Label = $OverflowStackOverlay/StackVBox/StackVotes
@onready var stack_answer: RichTextLabel = $OverflowStackOverlay/StackVBox/StackAnswer
@onready var stack_user: Label = $OverflowStackOverlay/StackVBox/StackUser
@onready var stack_logo: Label = $OverflowStackOverlay/StackVBox/StackHeader/StackLogo
@onready var stack_close_button: Button = $OverflowStackOverlay/StackVBox/StackHeader/StackCloseButton

# Item Buff System
@onready var item_button: Button = $IDEScreen/TitleBar/ItemButton
@onready var item_popup: PanelContainer = $ItemPopup

# Pre-IDE Boot & Mission Brief Overlay
@onready var pre_ide_intro_overlay: ColorRect = $PreIDEIntroOverlay
@onready var intro_laptop_stage: CenterContainer = $PreIDEIntroOverlay/LaptopStage
@onready var intro_laptop_lid: PanelContainer = $PreIDEIntroOverlay/LaptopStage/LaptopRig/LaptopLid
@onready var intro_laptop_glow: ColorRect = $PreIDEIntroOverlay/LaptopStage/LaptopRig/LaptopLid/ScreenPanel/ScreenGlow
@onready var intro_brief_center: CenterContainer = $PreIDEIntroOverlay/Center
@onready var intro_boot_status: Label = $PreIDEIntroOverlay/Center/BriefCard/Margin/VBox/TopRow/BootStatusBadge
@onready var intro_boot_bar: ProgressBar = $PreIDEIntroOverlay/Center/BriefCard/Margin/VBox/BootBar
@onready var intro_type_pill: Label = $PreIDEIntroOverlay/Center/BriefCard/Margin/VBox/TypePill
@onready var intro_title_label: Label = $PreIDEIntroOverlay/Center/BriefCard/Margin/VBox/MissionTitle
@onready var intro_file_label: Label = $PreIDEIntroOverlay/Center/BriefCard/Margin/VBox/FileTarget
@onready var intro_brief_label: Label = $PreIDEIntroOverlay/Center/BriefCard/Margin/VBox/BriefPanel/BriefMargin/BriefText
@onready var intro_open_button: Button = $PreIDEIntroOverlay/Center/BriefCard/Margin/VBox/FooterRow/OpenIDEButton
var _intro_pending_timer: bool = false
var _intro_tween: Tween = null
@onready var item_popup_title: Label = $ItemPopup/ItemPopupVBox/ItemPopupTitle
@onready var item_list: VBoxContainer = $ItemPopup/ItemPopupVBox/ItemPopupScroll/ItemList
@onready var item_popup_close: Button = $ItemPopup/ItemPopupVBox/ItemPopupClose

# ─── Syntax Colors ───────────────────────────────────────────────────────────
const COLOR_KEYWORD = "#c678dd"    # purple
const COLOR_STRING = "#98c379"     # green
const COLOR_FUNCTION = "#61afef"   # blue
const COLOR_COMMENT = "#5c6370"    # grey
const COLOR_NUMBER = "#d19a66"     # orange
const COLOR_NORMAL = "#abb2bf"     # light grey
const COLOR_TAG = "#e06c75"        # red (for HTML tags)
const COLOR_ATTR = "#d19a66"       # orange (for HTML attributes)
const COLOR_BUG_BG = "#3e2020"     # dark red background for bug line
const COLOR_LINE_NUM = "#636d83"   # dim line numbers

# Python keywords for syntax highlighting
const PYTHON_KEYWORDS = ["def", "return", "if", "else", "elif", "for", "while",
	"in", "import", "from", "class", "True", "False", "None", "and", "or", "not",
	"print", "range", "len", "str", "int", "float", "list", "dict"]

const HTML_TAGS = ["html", "head", "body", "h1", "h2", "h3", "h4", "p", "div",
	"span", "ul", "ol", "li", "a", "img", "form", "input", "button", "DOCTYPE",
	"link", "script", "style", "meta", "title", "br", "hr", "table", "tr", "td", "th"]

const CSS_PROPERTIES = ["color", "background-color", "font-size", "text-align",
	"margin", "padding", "border", "display", "position", "width", "height",
	"font-weight", "text-decoration", "flex", "grid"]

# ─── Lifecycle ───────────────────────────────────────────────────────────────

func _ready():
	_typing_sfx_timer = Timer.new()
	_typing_sfx_timer.one_shot = true
	_typing_sfx_timer.wait_time = 0.75
	_typing_sfx_timer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_typing_sfx_timer)
	_typing_sfx_timer.timeout.connect(_stop_typing_sfx)
	# Apply custom pixel font
	var custom_font = preload("res://Textures/Fonts/Pixelify_Sans/static/PixelifySans-Regular.ttf")
	var custom_theme = Theme.new()
	custom_theme.default_font = custom_font
	theme = custom_theme

	# RichTextLabels need the font enforced explicitly sometimes
	hint_label.add_theme_font_override("normal_font", custom_font)
	
	# IDE Code Monospace Fonts
	var code_font = preload("res://Textures/Fonts/JetBrainsMono/JetBrainsMono-Regular.ttf")
	code_display.add_theme_font_override("normal_font", code_font)
	code_display.add_theme_font_size_override("normal_font_size", 14)
	terminal_output.add_theme_font_override("normal_font", code_font)
	terminal_output.add_theme_font_size_override("normal_font_size", 14)
	free_type_edit.add_theme_font_override("font", code_font)
	free_type_edit.add_theme_font_size_override("font_size", 14)
	stack_answer.add_theme_font_override("normal_font", code_font)
	stack_answer.add_theme_font_size_override("normal_font_size", 13)
	stack_answer.fit_content = false
	stack_answer.scroll_active = true
	stack_answer.size_flags_vertical = Control.SIZE_EXPAND_FILL

	# Ensure SFX streams are loaded
	keypad_sfx.stream = preload("res://Sounds/UI SFX/UIClick_BLEEOOP_Keypad_Click.wav")
	mouse_click_sfx.stream = preload("res://Sounds/SFX/mouse clicking.mp3")
	mouse_click_sfx.volume_db = -6.0
	keypad_sfx.volume_db = -8.0

	# Connect signals
	close_button.pressed.connect(_on_close_pressed)
	gethub_button.pressed.connect(_on_gethub_alt_tab_pressed)
	hint_button.pressed.connect(_on_hint_pressed)
	run_button.pressed.connect(_on_run_pressed)
	reload_button.pressed.connect(_on_reload_pressed)
	continue_button.pressed.connect(_on_continue_pressed)
	free_type_edit.text_changed.connect(_on_free_type_changed)
	gear_button.pressed.connect(_on_gear_pressed)
	stack_close_button.pressed.connect(func():
		overflow_overlay.visible = false
	)
	troll_dialogue.gui_input.connect(_on_troll_panel_clicked)
	troll_dialogue.mouse_filter = Control.MOUSE_FILTER_STOP
	item_button.pressed.connect(_on_item_button_pressed)
	item_popup_close.pressed.connect(func(): item_popup.visible = false)
	if intro_open_button:
		intro_open_button.pressed.connect(_dismiss_pre_ide_intro)

	# New screen-switching buttons
	alt_tab_button.pressed.connect(_switch_to_browser)
	browser_back_btn.pressed.connect(_switch_to_ide)
	overflow_stack_button.pressed.connect(_on_overflow_stack_btn_pressed)
	if source_button:
		source_button.pressed.connect(func():
			if not _current_source_url.is_empty():
				OS.shell_open(_current_source_url)
		)

	_setup_why_ui()
	_setup_tree_ui()
	_setup_terminal_prefix_ui()

	# Initial state
	results_overlay.visible = false
	hint_label.visible = false
	timer_label.visible = false
	feedback_label.visible = false
	run_button.disabled = true
	free_type_edit.visible = false
	linter_label.visible = false
	overflow_overlay.visible = false
	light_flash.visible = false
	troll_dialogue.visible = false
	item_popup.visible = false
	if pre_ide_intro_overlay:
		pre_ide_intro_overlay.visible = false
	browser_screen.visible = false
	gethub_button.visible = office_gethub_enabled

	# Style new UI elements
	_style_terminal_strip()
	_style_browser_screen()
	_style_action_buttons()
	_style_layout_panels()

	# Style the free-type editor
	_style_free_type_edit()

	# Load a default challenge if none set (for testing) without blocking controller tutorials
	if current_challenge.is_empty():
		var ChallengeData = preload("res://Scripts/Games/coding_challenge_data.gd")
		var test_ch: Dictionary = ChallengeData.python_challenges[0].duplicate()
		test_ch["skip_intro"] = true
		load_challenge(test_ch)

func _process(delta):
	# Keypad cooldown timer
	if _keypad_cooldown > 0:
		_keypad_cooldown -= delta

	if timer_running and time_remaining > 0:
		time_remaining -= delta
		_update_timer_display()
		if time_remaining <= 0:
			time_remaining = 0
			timer_running = false
			_on_time_up()

# ─── Public API ──────────────────────────────────────────────────────────────

func get_attempts() -> int:
	return _attempts


func enable_gethub_alt_tab(enabled: bool) -> void:
	office_gethub_enabled = enabled
	if is_node_ready():
		gethub_button.visible = enabled


func _on_gethub_alt_tab_pressed() -> void:
	if office_gethub_enabled:
		alt_tab_to_gethub.emit()


func get_hints_used() -> int:
	return _free_hints_revealed

func load_challenge(challenge: Dictionary) -> void:
	# Reviewed Developer Mode challenges use the same canonical payload in
	# Story Mode, Learning Mode, and the test lab.
	var challenge_data: Dictionary = SHARED_CHECKED_CHALLENGE_DATA.merge_into(challenge)
	var challenge_id := str(challenge_data.get("id", ""))
	if challenge_id == "view_venv":
		_terminal_venv_active = false
	if challenge_id == "view_activate_venv":
		challenge_data.erase("venv_active")
	elif challenge_id in [
		"view_pip_django",
		"view_startproject",
		"view_cd_mysite",
		"view_migrate",
		"view_runserver",
		"view_startapp",
	] or (_terminal_venv_active and challenge_data.get("topic", "") in ["python", "django"]):
		challenge_data["venv_active"] = true
	current_challenge = challenge_data
	activity_mode = str(challenge_data.get("activity_mode", activity_mode))
	if activity_mode not in ["story", "learning", "dlc"]:
		activity_mode = "story"
	_play_challenge_music(current_challenge)
	is_completed = false
	selected_option = -1
	_attempts = 0
	_free_hints_revealed = 0
	_activity_attempt_count = 0
	_activity_hints_count = 0
	_activity_recorded = false
	_activity_reported_attempts = 0
	_activity_reported_hints = 0
	MAX_FREE_HINTS = 3
	var _cd = get_node_or_null("/root/CharacterData")
	if _cd and bool(_cd.get("endgame_shift_active")):
		if _cd.has_method("get_shift_bonus_hints"):
			MAX_FREE_HINTS = 3 + _cd.get_shift_bonus_hints()
		if _cd.has_method("has_desk_upgrade") and _cd.has_desk_upgrade("ergo_mouse") and free_type_edit:
			free_type_edit.call_deferred("grab_focus")
	_challenge_active = true
	_active_file_name = ""
	_file_buffers.clear()
	is_free_type = challenge.get("type", "") == "free_type"
	var f_name = challenge.get("file_name", "")
	is_terminal = challenge.get("type", "") == "terminal" or f_name == "terminal.py" or f_name == "terminal"

	_setup_title()
	_setup_mission_panel()
	_setup_code_panel()
	_setup_terminal()
	_setup_timer()
	_setup_bottom_bar()
	_apply_prof_item_dev_toggle()

	results_overlay.visible = false
	feedback_label.visible = false

	if is_free_type or is_terminal:
		run_button.disabled = true  # enabled when they type something
	else:
		run_button.disabled = true

	linter_label.visible = false
	overflow_overlay.visible = false

	# Reset browser and terminal
	_switch_to_ide_instant()
	_setup_terminal()
	_setup_file_tabs()
	var initially_open_file := _active_file_name if not _active_file_name.is_empty() else str(current_challenge.get("file_name", ""))
	if not initially_open_file.is_empty():
		_record_guided_action("file_opened", initially_open_file)
	_evaluate_active_step()
	
	# Initialize Tree
	if current_challenge.has("project_tree"):
		project_tree_panel.visible = true
		_render_project_tree(current_challenge["project_tree"], _active_file_name)
	elif project_tree_panel:
		project_tree_panel.visible = false
	_refresh_custom_browser_preview()

	if show_pre_ide_intro and not bool(challenge.get("skip_intro", false)):
		_show_pre_ide_intro(challenge)
	elif pre_ide_intro_overlay:
		pre_ide_intro_overlay.visible = false

func _play_challenge_music(challenge: Dictionary) -> void:
	var audio_manager = get_node_or_null("/root/AudioManager")
	if audio_manager == null or not audio_manager.has_method("play_track"):
		return

	if music_track_override != "":
		audio_manager.play_track(music_track_override)
		return

	var current_track = ""
	if audio_manager.has_method("get_current_track"):
		current_track = audio_manager.get_current_track()

	if current_track.begins_with("Professor_") or current_track in ["STUDENT_CHALLENGES", "PPT", "SPAGHETTI_MAN_CUTSCENE"]:
		return

	var track = _resolve_challenge_music(challenge)
	if track != "":
		audio_manager.play_track(track)

func _resolve_challenge_music(challenge: Dictionary) -> String:
	if challenge.has("music_track"):
		return String(challenge["music_track"])

	var topic = String(challenge.get("topic", "")).to_lower()
	var combined = (
		String(challenge.get("id", "")) + " " +
		String(challenge.get("title", "")) + " " +
		String(challenge.get("file_name", ""))
	).to_lower()

	if topic in ["html", "css"] or combined.contains("html") or combined.contains("css"):
		return "Professor_Markup"
	if topic == "python":
		return "Professor_Syntax"
	if combined.contains("auth") or combined.contains("login") or combined.contains("permission") or combined.contains("password") or combined.contains("user"):
		return "Professor_Auth"
	if combined.contains("form") or combined.contains("csrf") or combined.contains("message"):
		return "Professor_Token"
	if combined.contains("api") or combined.contains("rest") or combined.contains("json") or combined.contains("serializer") or combined.contains("viewset"):
		return "Professor_Rest"
	if combined.contains("model") or combined.contains("query") or combined.contains("orm") or combined.contains("database") or combined.contains("admin"):
		return "Professor_Query"
	if topic == "django" or combined.contains("django") or combined.contains("view") or combined.contains("url") or combined.contains("template") or combined.contains("static"):
		return "Professor_View"

	return "STUDENT_CHALLENGES"

func load_challenge_set(challenges: Array, index: int = 0) -> void:
	"""Load a set of challenges, showing progress like 'Challenge 1 / 5'."""
	if index < challenges.size():
		var item: Dictionary = challenges[index]
		if index > 0 and not item.has("skip_intro"):
			item = item.duplicate()
			item["skip_intro"] = true
		load_challenge(item)
		progress_label.text = "Challenge " + str(index + 1) + " / " + str(challenges.size())


func is_intro_active() -> bool:
	return pre_ide_intro_overlay != null and pre_ide_intro_overlay.visible


func _is_student_laptop_context() -> bool:
	if not show_laptop_transition or skip_laptop_transition or office_gethub_enabled:
		return false
	var tree := get_tree()
	if tree == null or tree.current_scene == null:
		return false
	var scene_path := tree.current_scene.scene_file_path.to_lower()
	return scene_path.contains("/ch1/") or scene_path.contains("/ch2/") or scene_path.contains("ch1_") or scene_path.contains("ch2_")


func _show_pre_ide_intro(challenge: Dictionary) -> void:
	if not pre_ide_intro_overlay:
		return
	if _intro_tween and _intro_tween.is_valid():
		_intro_tween.kill()

	_intro_pending_timer = timer_running
	timer_running = false

	var challenge_type := str(challenge.get("type", "debug"))
	var type_label := "🔧 DEBUG MISSION"
	match challenge_type:
		"follow_steps": type_label = "📝 GUIDED MISSION"
		"predict_output": type_label = "🤔 PREDICT OUTPUT"
		"free_type": type_label = "⌨️ CODE CHALLENGE"
		"terminal": type_label = "💻 TERMINAL TASK"
	intro_type_pill.text = type_label
	intro_title_label.text = str(challenge.get("title", "Coding Mission"))

	var f_name := str(challenge.get("file_name", ""))
	if f_name.is_empty():
		intro_file_label.text = "📂 Workspace Ready"
	else:
		intro_file_label.text = "📁 " + f_name

	var brief := str(challenge.get("description", challenge.get("prompt", "Inspect the code and resolve the issue.")))
	if brief.length() > 220:
		brief = brief.substr(0, 217).strip_edges() + "..."
	intro_brief_label.text = brief

	intro_boot_status.text = "Booting IDE..."
	intro_boot_status.add_theme_color_override("font_color", Color(0.95, 0.78, 0.42, 1))
	intro_boot_bar.value = 0.0
	pre_ide_intro_overlay.modulate.a = 1.0
	pre_ide_intro_overlay.visible = true

	_intro_tween = create_tween()
	if _is_student_laptop_context() and intro_laptop_stage and intro_laptop_lid and intro_brief_center:
		intro_laptop_stage.visible = true
		intro_laptop_stage.modulate.a = 1.0
		intro_laptop_lid.scale = Vector2(1.0, 0.14)
		if intro_laptop_glow:
			intro_laptop_glow.color = Color(0.06, 0.09, 0.15, 1)
		intro_brief_center.visible = false
		intro_brief_center.modulate.a = 0.0

		_intro_tween.tween_property(intro_laptop_lid, "scale:y", 1.0, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		if intro_laptop_glow:
			_intro_tween.parallel().tween_property(intro_laptop_glow, "color", Color(0.14, 0.24, 0.4, 1), 0.42)
		_intro_tween.tween_interval(0.18)
		_intro_tween.tween_property(intro_laptop_stage, "modulate:a", 0.0, 0.16)
		_intro_tween.tween_callback(func():
			if is_instance_valid(intro_laptop_stage):
				intro_laptop_stage.visible = false
			if is_instance_valid(intro_brief_center):
				intro_brief_center.visible = true
		)
		_intro_tween.tween_property(intro_brief_center, "modulate:a", 1.0, 0.18)
	else:
		if intro_laptop_stage:
			intro_laptop_stage.visible = false
		if intro_brief_center:
			intro_brief_center.visible = true
			intro_brief_center.modulate.a = 1.0

	_intro_tween.tween_property(intro_boot_bar, "value", 100.0, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_intro_tween.tween_callback(func():
		if is_instance_valid(intro_boot_status):
			intro_boot_status.text = "Workspace Ready"
			intro_boot_status.add_theme_color_override("font_color", Color(0.55, 0.85, 0.62, 1))
	)
	if intro_open_button:
		intro_open_button.call_deferred("grab_focus")


func _dismiss_pre_ide_intro() -> void:
	if not pre_ide_intro_overlay or not pre_ide_intro_overlay.visible:
		return
	if _intro_tween and _intro_tween.is_valid():
		_intro_tween.kill()
	if mouse_click_sfx and mouse_click_sfx.stream:
		mouse_click_sfx.play()
	_intro_tween = create_tween()
	_intro_tween.tween_property(pre_ide_intro_overlay, "modulate:a", 0.0, 0.18)
	_intro_tween.tween_callback(func():
		if is_instance_valid(pre_ide_intro_overlay):
			pre_ide_intro_overlay.visible = false
			pre_ide_intro_overlay.modulate.a = 1.0
		if _intro_pending_timer:
			timer_running = true
			_intro_pending_timer = false
		intro_dismissed.emit()
	)

# ─── UI Setup ────────────────────────────────────────────────────────────────

func _setup_title():
	title_label.text = "  DjangoQuest IDE — " + current_challenge.get("title", "Challenge")

func _setup_mission_panel():
	# Title based on type
	var type_label = ""
	match current_challenge.get("type", "debug"):
		"debug": type_label = "🔧 DEBUG"
		"follow_steps": type_label = "📝 FOLLOW STEPS"
		"predict_output": type_label = "🤔 PREDICT OUTPUT"
		"free_type": type_label = "⌨️ CODE IT"
		"terminal": type_label = "💻 TERMINAL"
	mission_title.text = type_label

	# Clear old steps
	for child in steps_container.get_children():
		child.queue_free()

	# Interactive steps are authored on the ticket resource. Older challenges keep the legacy list.
	_guided_steps.clear()
	_guided_step_rows.clear()
	_guided_completed.clear()
	_guided_action_history.clear()
	_current_why_text = ""
	if why_button:
		why_button.visible = false
	var code_font = preload("res://Textures/Fonts/JetBrainsMono/JetBrainsMono-Regular.ttf")
	var authored_steps: Array = current_challenge.get("interactive_steps", [])
	if not authored_steps.is_empty():
		for step: Dictionary in authored_steps:
			_guided_steps.append(step.duplicate(true))
			_guided_completed.append(false)
			var row := _create_guided_step_row(step, code_font)
			_guided_step_rows.append(row)
			steps_container.add_child(row)
	else:
		var steps = current_challenge.get("mission_steps", [])
		var step_idx = 1
		for i in range(steps.size()):
			var step_text = steps[i]
			if step_text.begins_with("Why:"):
				_current_why_text = step_text.substr(4).strip_edges()
				if why_button:
					why_button.visible = true
				continue
			var step_label: Control
			if str(step_text).contains("[b]"):
				var rich_step := RichTextLabel.new()
				rich_step.bbcode_enabled = true
				rich_step.fit_content = true
				rich_step.scroll_active = false
				rich_step.text = str(step_idx) + ". " + str(step_text)
				rich_step.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				rich_step.add_theme_color_override("default_color", Color("abb2bf"))
				rich_step.add_theme_font_override("normal_font", MISSION_TEXT_FONT)
				rich_step.add_theme_font_override("bold_font", MISSION_TEXT_BOLD_FONT)
				rich_step.add_theme_font_size_override("normal_font_size", 12)
				rich_step.add_theme_font_size_override("bold_font_size", 12)
				step_label = rich_step
			else:
				var plain_step := Label.new()
				plain_step.text = str(step_idx) + ". " + str(step_text)
				plain_step.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				plain_step.add_theme_color_override("font_color", Color("abb2bf"))
				plain_step.add_theme_font_override("font", code_font)
				plain_step.add_theme_font_size_override("font_size", 12)
				step_label = plain_step
			steps_container.add_child(step_label)
			step_idx += 1
	_evaluate_active_step()

	# Office tickets use authored mentor guidance, not a generated AI answer.
	var mentor_hint := str(current_challenge.get("mentor_hint", ""))
	var mentor_name := str(current_challenge.get("mentor_name", "your mentor"))
	hint_button.visible = office_gethub_enabled and not mentor_hint.is_empty()
	if hint_button.visible:
		hint_button.text = "Ask %s for a Hint" % mentor_name
	hint_label.visible = false

	# OverflowStack button — visible for any challenge with hints
	var has_hint = current_challenge.get("hint", "") != "" or current_challenge.get("hints", []).size() > 0 or current_challenge.get("progressive_hints", []).size() > 0
	overflow_stack_button.visible = has_hint
	if has_hint:
		_update_overflow_button_label()


func _create_guided_step_row(step: Dictionary, _code_font: Font) -> PanelContainer:
	var row := PanelContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", guided_row_separation)
	var title := RichTextLabel.new()
	title.name = "StepTitle"
	title.bbcode_enabled = true
	title.fit_content = true
	title.scroll_active = false
	title.text = "[b]%s[/b]" % str(step.get("title", ""))
	title.add_theme_color_override("default_color", Color("abb2bf"))
	title.add_theme_font_override("normal_font", MISSION_TEXT_FONT)
	title.add_theme_font_override("bold_font", MISSION_TEXT_BOLD_FONT)
	title.add_theme_font_size_override("normal_font_size", guided_title_font_size)
	title.add_theme_font_size_override("bold_font_size", guided_title_font_size)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var description := RichTextLabel.new()
	description.name = "StepDescription"
	description.bbcode_enabled = true
	description.fit_content = true
	description.scroll_active = false
	description.text = str(step.get("description", ""))
	description.add_theme_color_override("default_color", Color("abb2bf"))
	description.add_theme_font_override("normal_font", MISSION_TEXT_FONT)
	description.add_theme_font_override("bold_font", MISSION_TEXT_BOLD_FONT)
	description.add_theme_font_size_override("normal_font_size", guided_description_font_size)
	description.add_theme_font_size_override("bold_font_size", guided_description_font_size)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(title)
	content.add_child(description)
	var step_hints: Array = step.get("hints", [])
	if step_hints.is_empty() and not str(step.get("hint", "")).is_empty():
		step_hints = [str(step.get("hint", ""))]
	if not step_hints.is_empty():
		var hint := Button.new()
		hint.name = "StepHintButton"
		hint.text = str(step.get("hint_button_label", guided_hint_button_label))
		hint.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		hint.set_meta("revealed_hint_count", 0)
		hint.pressed.connect(_show_next_guided_step_hint.bind(hint, step_hints))
		content.add_child(hint)
	row.add_child(content)
	return row


func _show_next_guided_step_hint(button: Button, step_hints: Array) -> void:
	var revealed := int(button.get_meta("revealed_hint_count", 0))
	if revealed >= step_hints.size():
		return
	hint_label.text = str(step_hints[revealed])
	hint_label.visible = true
	revealed += 1
	button.set_meta("revealed_hint_count", revealed)
	_activity_hints_count += 1
	hint_used.emit()
	if revealed < step_hints.size():
		button.text = "Show stronger hint (%d/%d)" % [revealed + 1, step_hints.size()]
	else:
		button.text = "All hints shown"
		button.disabled = true


func _record_guided_action(trigger: String, value: String = "") -> void:
	if not _guided_action_history.has(trigger):
		_guided_action_history[trigger] = []
	var values: Array = _guided_action_history[trigger]
	values.append(value)
	_guided_action_history[trigger] = values
	_evaluate_active_step()


func _evaluate_active_step() -> void:
	if _guided_steps.is_empty():
		return
	var first_pending := -1
	var completed_a_step := false
	for index in range(_guided_steps.size()):
		if not _guided_completed[index] and _guided_step_is_satisfied(_guided_steps[index]):
			_guided_completed[index] = true
			completed_a_step = true
		if first_pending == -1 and not _guided_completed[index]:
			first_pending = index
	for index in range(_guided_step_rows.size()):
		var row := _guided_step_rows[index]
		var content := row.get_child(0) as VBoxContainer
		var title := content.get_node("StepTitle") as RichTextLabel
		var description := content.get_node("StepDescription") as RichTextLabel
		var step := _guided_steps[index]
		var is_done := _guided_completed[index]
		var is_active := index == first_pending
		var state_prefix := guided_completed_prefix if is_done else (guided_active_prefix if is_active else guided_pending_prefix)
		title.text = state_prefix + "[b]%s[/b]" % str(step.get("title", "Step %d" % (index + 1)))
		description.visible = is_active or is_done
		title.add_theme_color_override("default_color", guided_completed_title_color if is_done else (guided_active_title_color if is_active else guided_pending_title_color))
		description.add_theme_color_override("default_color", guided_completed_description_color if is_done else (guided_active_description_color if is_active else guided_pending_description_color))
		var style := StyleBoxFlat.new()
		style.bg_color = guided_completed_background if is_done else (guided_active_background if is_active else guided_pending_background)
		style.border_color = guided_completed_border if is_done else (guided_active_border if is_active else guided_pending_border)
		style.set_border_width_all(1 if not is_active else 0)
		if is_active:
			style.border_width_left = guided_active_accent_width
			style.shadow_color = guided_active_glow_color
			style.shadow_size = guided_active_glow_size
		style.set_corner_radius_all(guided_row_corner_radius)
		style.set_content_margin_all(guided_row_padding)
		row.add_theme_stylebox_override("panel", style)
		var hint_button := row.find_child("StepHintButton", true, false) as Button
		if hint_button:
			hint_button.visible = is_active
	if completed_a_step and keypad_sfx.stream and not keypad_sfx.playing:
		keypad_sfx.play()
	if first_pending >= 0:
		call_deferred("_scroll_guided_step_into_view", first_pending)


func _guided_step_is_satisfied(step: Dictionary) -> bool:
	var trigger := str(step.get("trigger", ""))
	var expected := str(step.get("validator_value", ""))
	if trigger == "terminal_input_matches":
		if not is_terminal or not _terminal_cmd_input or expected.is_empty():
			return false
		var terminal_pattern := RegEx.new()
		if terminal_pattern.compile(expected) != OK:
			return false
		return terminal_pattern.search(_terminal_cmd_input.text.strip_edges()) != null
	if trigger == "code_contains":
		if expected.is_empty():
			return false
		if str(current_challenge.get("id", "")) == "syntax_miniboss_init":
			var student_source := _get_guided_source_text(str(step.get("validator_file", "")))
			return _student_miniboss_submission_is_valid({"full_text": student_source})
		if str(current_challenge.get("id", "")) == "view_miniboss_request":
			var view_source := _get_guided_source_text(str(step.get("validator_file", "")))
			return _student_miniboss_submission_is_valid({"full_text": view_source})
		if str(current_challenge.get("id", "")) == "query_miniboss_filter":
			var query_source := _get_guided_source_text(str(step.get("validator_file", "")))
			return _student_miniboss_submission_is_valid({"full_text": query_source})
		if str(current_challenge.get("id", "")) == "token_miniboss_csrf":
			var form_source := _get_guided_source_text(str(step.get("validator_file", "")))
			return _student_miniboss_submission_is_valid({"full_text": form_source})
		if str(current_challenge.get("id", "")) == "auth_miniboss_login":
			var login_source := _get_guided_source_text(str(step.get("validator_file", "")))
			return _student_miniboss_submission_is_valid({"full_text": login_source})
		if str(current_challenge.get("id", "")) == "dlc_mod_3":
			var permission_source := _get_guided_source_text(str(step.get("validator_file", "")))
			return _dlc_mod_3_guided_step_is_satisfied(str(step.get("id", "")), permission_source)
		if str(current_challenge.get("id", "")) == "dlc_mod_4":
			var transaction_source := _get_guided_source_text(str(step.get("validator_file", "")))
			return _dlc_mod_4_guided_step_is_satisfied(str(step.get("id", "")), transaction_source)
		if str(current_challenge.get("id", "")) == "dlc_mod_5":
			var settings_source := _get_guided_source_text(str(step.get("validator_file", "")))
			return _dlc_mod_5_guided_step_is_satisfied(str(step.get("id", "")), settings_source)
		if str(current_challenge.get("id", "")) == "dlc_mod_2":
			var serializer_source := _get_guided_source_text(str(step.get("validator_file", "")))
			return _dlc_mod_2_guided_step_is_satisfied(str(step.get("id", "")), serializer_source)
		if str(current_challenge.get("id", "")) == "dlc_mod_1":
			var module_source := _get_guided_source_text(str(step.get("validator_file", "")))
			return _dlc_mod_1_guided_step_is_satisfied(str(step.get("id", "")), module_source)
		if _is_field_incident_ticket(str(current_challenge.get("id", ""))):
			var field_source := _get_guided_source_text(str(step.get("validator_file", "")))
			return _field_incident_guided_step_is_satisfied(str(current_challenge.get("id", "")), str(step.get("id", "")), field_source)
		if str(current_challenge.get("id", "")) == "office_gethub_151":
			var views_source := _get_guided_source_text(str(step.get("validator_file", "")))
			return _office_ticket_151_submission_is_valid({"all_files": {"views.py": views_source}})
		if str(current_challenge.get("id", "")) == "office_gethub_152":
			var endpoint_source := _get_guided_source_text(str(step.get("validator_file", "")))
			return _office_ticket_152_guided_step_is_satisfied(str(step.get("id", "")), endpoint_source)
		if str(current_challenge.get("id", "")) == "office_gethub_153":
			var serializer_source := _get_guided_source_text(str(step.get("validator_file", "")))
			return _office_ticket_153_guided_step_is_satisfied(str(step.get("id", "")), serializer_source)
		if _is_hard_shift_ticket(str(current_challenge.get("id", ""))):
			var hard_source := _get_guided_source_text(str(step.get("validator_file", "")))
			return _hard_shift_guided_step_is_satisfied(str(current_challenge.get("id", "")), str(step.get("id", "")), hard_source)
		if _is_medium_shift_ticket(str(current_challenge.get("id", ""))):
			var medium_source := _get_guided_source_text(str(step.get("validator_file", "")))
			return _medium_shift_guided_step_is_satisfied(str(current_challenge.get("id", "")), str(step.get("id", "")), medium_source)
		if _is_easy_shift_ticket(str(current_challenge.get("id", ""))):
			var easy_source := _get_guided_source_text(str(step.get("validator_file", "")))
			return _easy_shift_guided_step_is_satisfied(str(current_challenge.get("id", "")), str(step.get("id", "")), easy_source)
		var regex := RegEx.new()
		var status := regex.compile(expected)
		var source := _get_guided_source_text(str(step.get("validator_file", "")))
		return source.contains(expected) if status != OK else regex.search(source) != null
	var values: Array = _guided_action_history.get(trigger, [])
	if values.is_empty():
		return false
	return expected.is_empty() or values.has(expected)


func _get_guided_source_text(only_file: String = "") -> String:
	if code_edit.visible and not _active_file_name.is_empty():
		_file_buffers[_active_file_name] = code_edit.text
	if free_type_edit.visible:
		return free_type_edit.text
	if not only_file.is_empty():
		return str(_file_buffers.get(only_file, ""))
	var sources: PackedStringArray = []
	for source in _file_buffers.values():
		sources.append(str(source))
	if code_edit.visible and sources.is_empty():
		return code_edit.text
	return "\n".join(sources)


func _scroll_guided_step_into_view(index: int) -> void:
	if index < 0 or index >= _guided_step_rows.size():
		return
	var ancestor: Node = steps_container.get_parent()
	while ancestor and not ancestor is ScrollContainer:
		ancestor = ancestor.get_parent()
	if ancestor is ScrollContainer:
		(ancestor as ScrollContainer).ensure_control_visible(_guided_step_rows[index])

func _setup_code_panel():
	# File tab
	file_tab_label.text = "  📄 " + current_challenge.get("file_name", "code.py")

	var code_lines = current_challenge.get("code_lines", [])
	var bug_line = current_challenge.get("bug_line", -1)
	var topic = current_challenge.get("topic", "python")
	var ctype = current_challenge.get("type", "debug")
	var files = current_challenge.get("files", {})

	if _terminal_shell and is_instance_valid(_terminal_shell):
		_terminal_shell.visible = false

	# ── Dedicated Real Terminal Shell for terminal challenges ──
	if is_terminal:
		code_scroll.visible = false
		free_type_edit.visible = false
		code_edit.visible = false
		options_label.visible = false
		options_container.visible = false
		for child in options_container.get_children():
			child.queue_free()
		if terminal_prefix_label:
			terminal_prefix_label.visible = false
		_setup_terminal_shell(topic, code_lines, files)
		return

	# ── CodeEdit mode: free_type challenges ──
	if is_free_type:
		# Hide the old RichTextLabel display and TextEdit
		code_scroll.visible = false
		free_type_edit.visible = false
		options_label.visible = false
		options_container.visible = false
		for child in options_container.get_children():
			child.queue_free()

		# Show CodeEdit
		code_edit.visible = true

		# Build initial editable content (single-file or multi-file challenge)
		if not files.is_empty():
			var preferred_active = current_challenge.get("active_file", "")
			if preferred_active == "" or not files.has(preferred_active):
				preferred_active = str(files.keys()[0])
			_active_file_name = preferred_active
			for file_name in files.keys():
				_file_buffers[file_name] = str(files[file_name])
			code_edit.text = str(_file_buffers.get(_active_file_name, ""))
			code_edit.clear_undo_history()
		else:
			var starter = current_challenge.get("starter_code", "")
			var full_code = ""
			if code_lines.size() > 0:
				full_code = "\n".join(code_lines)
				if starter != "":
					full_code += "\n" + starter
			else:
				full_code = starter
			code_edit.text = full_code
			code_edit.clear_undo_history()
		code_edit.editable = true

		# Apply real-time syntax highlighting for active topic
		if is_terminal:
			code_edit.syntax_highlighter = null
		else:
			_setup_code_highlighter(topic)

		# Style CodeEdit
		var code_font = preload("res://Textures/Fonts/JetBrainsMono/JetBrainsMono-Regular.ttf")
		code_edit.add_theme_font_override("font", code_font)
		code_edit.add_theme_font_size_override("font_size", 14)

		if is_terminal:
			code_edit.gutters_draw_line_numbers = false
			code_edit.add_theme_color_override("font_color", Color("e6edf3"))
			code_edit.add_theme_color_override("caret_color", Color("58a6ff"))
			var term_style = StyleBoxFlat.new()
			term_style.bg_color = Color("0b101b")
			term_style.border_color = Color("2e4a78")
			term_style.set_border_width_all(1)
			term_style.set_corner_radius_all(8)

			var current_user = "Player"
			if ApiManager.has_method("get_username") and ApiManager.get_username() != "":
				current_user = ApiManager.get_username()
			
			var dynamic_prefix = ""
			if current_challenge.has("terminal_prefix"):
				dynamic_prefix = current_challenge["terminal_prefix"].replace("{user}", current_user)
			else:
				var path_base = "C:\\Users\\" + current_user
				if topic in ["python", "oop", "variables", "functions", "loops"]:
					path_base += "\\Documents\\PythonProjects"
				elif topic in ["html", "css", "http"]:
					path_base += "\\Documents\\WebRoot"
				else:
					path_base += "\\Documents\\Websites"
					
				if current_challenge.get("active_dir", "") == "websites":
					pass
				elif current_challenge.get("active_dir", "") == "mysite" or (current_challenge.has("project_tree") and current_challenge["project_tree"].has("mysite")):
					path_base += "\\mysite"
				
				if current_challenge.has("project_tree") and current_challenge["project_tree"].has("venv"):
					dynamic_prefix = "(venv) " + path_base + ">"
				else:
					dynamic_prefix = path_base + ">"
				
			if dynamic_prefix != "" and terminal_prefix_label:
				terminal_prefix_label.text = "⌨️  TERMINAL  ·  " + dynamic_prefix
				terminal_prefix_label.visible = true
				term_style.border_width_top = 0
				term_style.corner_radius_top_left = 0
				term_style.corner_radius_top_right = 0
			elif terminal_prefix_label:
				terminal_prefix_label.visible = false

			term_style.set_content_margin_all(12)
			code_edit.add_theme_stylebox_override("normal", term_style)
			code_edit.add_theme_stylebox_override("focus", term_style)
			if run_button:
				run_button.text = "▶ Execute"
		else:
			code_edit.gutters_draw_line_numbers = true
			if terminal_prefix_label:
				terminal_prefix_label.visible = false
			if run_button:
				run_button.text = "▶ Run Code"
			# IDE dark theme
			code_edit.add_theme_color_override("font_color", Color("abb2bf"))
			var ide_style = StyleBoxFlat.new()
			ide_style.bg_color = Color("1e1e2e")
			ide_style.border_color = Color("3d3d5c")
			ide_style.set_border_width_all(1)
			ide_style.set_corner_radius_all(0)
			ide_style.set_content_margin_all(8)
			code_edit.add_theme_stylebox_override("normal", ide_style)
			code_edit.add_theme_stylebox_override("focus", ide_style)

		# Place cursor at the end
		code_edit.set_caret_line(code_edit.get_line_count() - 1)
		code_edit.set_caret_column(code_edit.get_line(code_edit.get_line_count() - 1).length())

		# Connect text changed
		if not code_edit.text_changed.is_connected(_on_code_edit_changed):
			code_edit.text_changed.connect(_on_code_edit_changed)
		return

	# ── RichTextLabel mode: multiple-choice challenges ──
	code_edit.visible = false
	code_scroll.visible = true
	free_type_edit.visible = false
	options_label.visible = true

	# Syntax-highlighted code (BBCode)
	var bbcode = ""
	for i in range(code_lines.size()):
		var line_num = str(i + 1).lpad(3, " ")
		var line_color = COLOR_LINE_NUM

		if i == bug_line:
			bbcode += "[bgcolor=" + COLOR_BUG_BG + "]"
			bbcode += "[color=" + line_color + "]" + line_num + " [/color]"
			bbcode += _syntax_highlight(code_lines[i], topic)
			bbcode += "[/bgcolor]"
		else:
			bbcode += "[color=" + line_color + "]" + line_num + " [/color]"
			bbcode += _syntax_highlight(code_lines[i], topic)

		if i < code_lines.size() - 1:
			bbcode += "\n"

	code_display.bbcode_enabled = true
	code_display.text = bbcode

	# Multiple-choice mode
	options_container.visible = true
	match ctype:
		"debug": options_label.text = "Select the fix:"
		"follow_steps": options_label.text = "Select the correct code:"
		"predict_output": options_label.text = "What will the output be?"

	# Clear old options
	for child in options_container.get_children():
		child.queue_free()

	# Create option buttons
	var options = current_challenge.get("options", [])
	for i in range(options.size()):
		var btn = Button.new()
		btn.text = options[i].get("text", "")
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.add_theme_font_size_override("font_size", 13)

		var style_normal = StyleBoxFlat.new()
		style_normal.bg_color = Color("2d2d3d")
		style_normal.border_color = Color("3d3d5c")
		style_normal.set_border_width_all(1)
		style_normal.set_corner_radius_all(4)
		style_normal.set_content_margin_all(8)
		btn.add_theme_stylebox_override("normal", style_normal)

		var style_hover = style_normal.duplicate()
		style_hover.bg_color = Color("3d3d5c")
		style_hover.border_color = Color("5c5c8a")
		btn.add_theme_stylebox_override("hover", style_hover)

		var style_pressed = style_normal.duplicate()
		style_pressed.bg_color = Color("1a3a5c")
		style_pressed.border_color = Color("4a9eff")
		btn.add_theme_stylebox_override("pressed", style_pressed)

		btn.add_theme_color_override("font_color", Color("abb2bf"))
		btn.add_theme_color_override("font_hover_color", Color("e0e0e0"))

		btn.pressed.connect(_on_option_selected.bind(i))
		options_container.add_child(btn)

# ─── CodeEdit Syntax Highlighter ────────────────────────────────────────────

func _setup_code_highlighter(topic: String):
	var highlighter = CodeHighlighter.new()

	# Base colors
	highlighter.number_color = Color("d19a66")       # orange
	highlighter.symbol_color = Color("abb2bf")        # light grey
	highlighter.function_color = Color("61afef")      # blue
	highlighter.member_variable_color = Color("e06c75")  # red

	match topic:
		"python":
			highlighter.keyword_colors = {
				"def": Color("c678dd"), "return": Color("c678dd"),
				"if": Color("c678dd"), "else": Color("c678dd"),
				"elif": Color("c678dd"), "for": Color("c678dd"),
				"while": Color("c678dd"), "in": Color("c678dd"),
				"import": Color("c678dd"), "from": Color("c678dd"),
				"class": Color("c678dd"), "and": Color("c678dd"),
				"or": Color("c678dd"), "not": Color("c678dd"),
				"True": Color("d19a66"), "False": Color("d19a66"),
				"None": Color("d19a66"), "print": Color("61afef"),
				"range": Color("61afef"), "len": Color("61afef"),
				"str": Color("61afef"), "int": Color("61afef"),
				"float": Color("61afef"), "list": Color("61afef"),
				"dict": Color("61afef"), "self": Color("e06c75"),
				"pass": Color("c678dd"), "break": Color("c678dd"),
				"continue": Color("c678dd"), "with": Color("c678dd"),
				"as": Color("c678dd"), "try": Color("c678dd"),
				"except": Color("c678dd"), "finally": Color("c678dd"),
				"raise": Color("c678dd"), "yield": Color("c678dd"),
				"lambda": Color("c678dd"), "global": Color("c678dd"),
			}
			highlighter.add_color_region("\"", "\"", Color("98c379"))
			highlighter.add_color_region("'", "'", Color("98c379"))
			highlighter.add_color_region("#", "", Color("5c6370"), true)
		"html", "django":
			highlighter.keyword_colors = {
				"html": Color("e06c75"), "head": Color("e06c75"),
				"body": Color("e06c75"), "div": Color("e06c75"),
				"h1": Color("e06c75"), "h2": Color("e06c75"),
				"h3": Color("e06c75"), "p": Color("e06c75"),
				"a": Color("e06c75"), "img": Color("e06c75"),
				"form": Color("e06c75"), "input": Color("e06c75"),
				"button": Color("e06c75"), "span": Color("e06c75"),
				"ul": Color("e06c75"), "ol": Color("e06c75"),
				"li": Color("e06c75"), "table": Color("e06c75"),
				"tr": Color("e06c75"), "td": Color("e06c75"),
				"link": Color("e06c75"), "meta": Color("e06c75"),
				"title": Color("e06c75"), "script": Color("e06c75"),
				"style": Color("e06c75"),
			}
			highlighter.add_color_region("\"", "\"", Color("98c379"))
			highlighter.add_color_region("'", "'", Color("98c379"))
			highlighter.add_color_region("<!--", "-->", Color("5c6370"))
			highlighter.add_color_region("{#", "#}", Color("5c6370"))
			highlighter.add_color_region("{%", "%}", Color("d19a66"))
			highlighter.add_color_region("{{", "}}", Color("d19a66"))
		"css":
			highlighter.keyword_colors = {
				"color": Color("61afef"), "background-color": Color("61afef"),
				"font-size": Color("61afef"), "text-align": Color("61afef"),
				"margin": Color("61afef"), "padding": Color("61afef"),
				"border": Color("61afef"), "display": Color("61afef"),
				"position": Color("61afef"), "width": Color("61afef"),
				"height": Color("61afef"), "flex": Color("61afef"),
				"grid": Color("61afef"),
			}
			highlighter.add_color_region("\"", "\"", Color("98c379"))
			highlighter.add_color_region("'", "'", Color("98c379"))
			highlighter.add_color_region("/*", "*/", Color("5c6370"))

	code_edit.syntax_highlighter = highlighter

# Helper to detect output_type — auto-detects from topic if not explicitly set
func _get_output_type() -> String:
	var output_type = current_challenge.get("output_type", "")
	if output_type == "":
		var topic = current_challenge.get("topic", "python")
		if topic in ["html", "css", "django"]:
			output_type = "browser"
		else:
			output_type = "terminal"
	return output_type

func _setup_terminal():
	# Hide bottom TerminalStrip when dedicated interactive _terminal_shell is active
	var term_strip := get_node_or_null("IDEScreen/MainContent/CodePanel/CodeVBox/TerminalStrip") as Control
	if term_strip:
		term_strip.visible = not is_terminal
	# Always-visible terminal strip at the bottom of the code panel (for non-terminal code challenges)
	terminal_output.bbcode_enabled = true
	var ctype = current_challenge.get("type", "debug")
	var starting_error := _challenge_has_initial_debug_error()
	if ctype == "predict_output":
		terminal_output.text = "[color=#5c6370][i]Run the code to see the output...[/i][/color]"
	elif starting_error:
		terminal_output.text = "[color=#e06c75]" + current_challenge["error_output"] + "[/color]"
	else:
		terminal_output.text = "[color=#5c6370][i]Click ▶ Run to execute...[/i][/color]"

	# Set browser preview initial state
	var output_type = _get_output_type()
	if output_type == "browser":
		browser_address.text = " 🔒 http://127.0.0.1:8000/"
		if starting_error:
			browser_preview.text = "[color=#cc3333][font_size=14]" + str(current_challenge.get("error_output", "")) + "[/font_size][/color]"
		else:
			browser_preview.text = "[color=#888888][i]Press ▶ Run in the IDE, then Alt-Tab here to see the result.[/i][/color]"

func _challenge_has_initial_debug_error() -> bool:
	return (
		str(current_challenge.get("type", "debug")) == "debug"
		and int(current_challenge.get("bug_line", -1)) >= 0
		and not str(current_challenge.get("error_output", "")).is_empty()
	)


func _setup_file_tabs():
	# Clear old dynamic tab buttons (keep the static FileTab label as fallback)
	for child in file_tabs_container.get_children():
		if child != file_tab_label:
			child.queue_free()

	var files = current_challenge.get("files", {})
	if files.is_empty():
		# Single-file challenge: show the simple label
		file_tab_label.visible = true
		if is_terminal:
			file_tab_label.text = "  >_ Terminal"
		else:
			file_tab_label.text = "  📄 " + current_challenge.get("file_name", "code.py")
		file_tab_label.add_theme_font_size_override("font_size", 11)
		file_tab_label.add_theme_color_override("font_color", Color("a9b4c0"))
		return

	# Multi-file challenge: hide the simple label and create tab buttons
	file_tab_label.visible = false
	var active_file = current_challenge.get("active_file", "")
	var first_file = true
	for file_name in files.keys():
		var tab_btn = Button.new()
		tab_btn.text = "  📄 " + file_name
		tab_btn.custom_minimum_size = Vector2(0, 24)
		tab_btn.add_theme_font_size_override("font_size", 11)

		var is_active = (file_name == active_file) or (active_file == "" and first_file)
		var style = StyleBoxFlat.new()
		if is_active:
			style.bg_color = Color("1e1e2e")
			style.border_color = Color("007acc")
			style.set_border_width_all(0)
			style.border_width_top = 3
			tab_btn.add_theme_color_override("font_color", Color("ffffff"))
		else:
			style.bg_color = Color("252537")
			style.border_color = Color("343847")
			style.set_border_width_all(0)
			tab_btn.add_theme_color_override("font_color", Color("7f8794"))

		style.set_corner_radius_all(0)
		style.set_content_margin_all(4)
		tab_btn.add_theme_stylebox_override("normal", style)
		var hover_style = style.duplicate()
		if not is_active:
			hover_style.bg_color = Color("2d3042")
		tab_btn.add_theme_stylebox_override("hover", hover_style)
		tab_btn.add_theme_stylebox_override("pressed", style)

		# Connect press to switch file content
		var captured_name = file_name
		tab_btn.pressed.connect(func(): _on_file_tab_pressed(captured_name))
		file_tabs_container.add_child(tab_btn)
		first_file = false

func _on_file_tab_pressed(file_name: String):
	var files = current_challenge.get("files", {})
	var content = files.get(file_name, "")
	var topic = current_challenge.get("topic", "python")

	# Determine file topic from extension
	if file_name.ends_with(".html"):
		topic = "html"
	elif file_name.ends_with(".css"):
		topic = "css"
	elif file_name.ends_with(".py"):
		topic = "python"

	# Re-render content depending on challenge mode
	if is_free_type or is_terminal:
		if _active_file_name != "" and _file_buffers.has(_active_file_name):
			_file_buffers[_active_file_name] = code_edit.text
		_active_file_name = file_name
		if _file_buffers.has(file_name):
			code_edit.text = str(_file_buffers[file_name])
		else:
			_file_buffers[file_name] = str(content)
			code_edit.text = str(content)
		code_edit.clear_undo_history()
		code_edit.set_caret_line(0)
		code_edit.set_caret_column(0)
		
		# Update real-time syntax highlighting based on the active tab
		if is_terminal:
			code_edit.syntax_highlighter = null
		else:
			_setup_code_highlighter(topic)
	else:
		var lines = str(content).split("\n")
		var bbcode = ""
		for i in range(lines.size()):
			var line_num = str(i + 1).lpad(3, " ")
			bbcode += "[color=" + COLOR_LINE_NUM + "]" + line_num + " [/color]"
			bbcode += _syntax_highlight(lines[i], topic)
			if i < lines.size() - 1:
				bbcode += "\n"
		code_display.text = bbcode

	# Update tab highlighting
	var active_file = current_challenge.get("active_file", "")
	if is_free_type or is_terminal:
		active_file = _active_file_name
	# Legacy free_type_edit should stay hidden while CodeEdit is used.
	free_type_edit.visible = false

	# Restyle all tabs
	for child in file_tabs_container.get_children():
		if child is Button:
			var is_active = child.text.strip_edges().ends_with(file_name)
			var style = StyleBoxFlat.new()
			if is_active:
				style.bg_color = Color("1e1e2e")
				style.border_color = Color("007acc")
				style.set_border_width_all(0)
				style.border_width_top = 3
				child.add_theme_color_override("font_color", Color("ffffff"))
			else:
				style.bg_color = Color("252537")
				style.border_color = Color("343847")
				style.set_border_width_all(0)
				child.add_theme_color_override("font_color", Color("7f8794"))
			style.set_corner_radius_all(0)
			style.set_content_margin_all(4)
			child.add_theme_stylebox_override("normal", style)
			var hover_style = style.duplicate()
			if not is_active:
				hover_style.bg_color = Color("2d3042")
			child.add_theme_stylebox_override("hover", hover_style)
			child.add_theme_stylebox_override("pressed", style)
	_record_guided_action("file_opened", file_name)

# Generate fake rendered website content for the browser preview
func _get_browser_preview_content(challenge_id: String, correct_output: String) -> String:
	if current_challenge.has("browser_preview_after"):
		return str(current_challenge.get("browser_preview_after", correct_output))
	# Map challenge IDs to fake website previews
	match challenge_id:
		# ── Professor Markup (HTML/CSS) ────────────────
		"markup_web_basics":
			return "[font_size=16][b]200 OK[/b][/font_size]\n\n[font_size=13][color=#555555]HTTP/1.1 200 OK\nContent-Type: text/html\nServer: Django/4.2[/color][/font_size]\n\n[font_size=14]Request successful — page loaded.[/font_size]"
		"markup_html":
			return "[font_size=24][b]Hello[/b][/font_size]\n\n[font_size=14]World[/font_size]\n\n[font_size=11][color=#888888]Page rendered with proper body, heading, and paragraph tags.[/color][/font_size]"
		"markup_css":
			return "[font_size=18][b]Styled Box[/b][/font_size]\n\n[font_size=14]  ┌─────────────────────┐\n  │                     │\n  │   margin: 20px      │\n  │   padding: 10px     │\n  │                     │\n  └─────────────────────┘[/font_size]\n\n[font_size=11][color=#888888]Box model applied correctly.[/color][/font_size]"
		"markup_flexbox":
			return "[font_size=18][b]Centered Layout[/b][/font_size]\n\n[font_size=14]      ┌───┐  ┌───┐  ┌───┐\n      │ A │  │ B │  │ C │\n      └───┘  └───┘  └───┘[/font_size]\n\n[font_size=11][color=#888888]Items centered with flexbox.[/color][/font_size]"
		"markup_responsive":
			return "[font_size=18][b]Responsive Preview[/b][/font_size]\n\n[font_size=13][color=#2266cc]Desktop (> 600px):[/color]  ║ A ║ B ║ C ║\n[color=#cc6622]Mobile  (≤ 600px):[/color]  ║ A ║\n                       ║ B ║\n                       ║ C ║[/font_size]\n\n[font_size=11][color=#888888]Media query active at 600px.[/color][/font_size]"
		# ── Professor Token (CSRF form)  ────────────────
		"token_csrf":
			return "[font_size=18][b]Student Form[/b][/font_size]\n[color=#aaaaaa]──────────────────────────[/color]\n\nName: [color=#cccccc][███████████][/color]\nGrade: [color=#cccccc][███████████][/color]\n\n[color=#3a8f3a][█ Save █][/color]\n\n[font_size=11][color=#4a9e4a]🔒 CSRF token verified — form is protected[/color][/font_size]"
		_:
			# Fallback: render the correct_output as fake page content
			return "[font_size=14]" + correct_output + "[/font_size]"

func _setup_timer():
	if current_challenge.get("timed", false):
		time_remaining = float(current_challenge.get("time_limit", 30))
		timer_label.visible = true
		timer_running = true

		# Make timer more prominent
		timer_label.add_theme_font_size_override("font_size", 16)
		timer_label.custom_minimum_size = Vector2(90, 0)
		timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

		_update_timer_display()
	else:
		timer_label.visible = false
		timer_running = false

func _setup_bottom_bar():
	progress_label.text = current_challenge.get("topic", "").to_upper() + " — " + current_challenge.get("title", "")
	_ensure_reset_code_button()
	if _reset_code_btn and is_instance_valid(_reset_code_btn):
		_reset_code_btn.visible = is_free_type or is_terminal
		_reset_code_btn.disabled = false

func _ensure_reset_code_button() -> void:
	if _reset_code_btn and is_instance_valid(_reset_code_btn):
		return
	var bar := run_button.get_parent() if run_button else null
	if not bar:
		return
	_reset_code_btn = Button.new()
	_reset_code_btn.name = "ResetCodeButton"
	_reset_code_btn.text = "↺ Reset"
	_reset_code_btn.tooltip_text = "Reset code to the starting template"
	_reset_code_btn.custom_minimum_size = Vector2(92, run_button.custom_minimum_size.y if run_button.custom_minimum_size.y > 0 else 32)
	var btn_font = run_button.get_theme_font("font")
	if btn_font:
		_reset_code_btn.add_theme_font_override("font", btn_font)
	_reset_code_btn.add_theme_font_size_override("font_size", run_button.get_theme_font_size("font_size"))
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.14, 0.16, 0.22, 0.95)
	st.border_color = Color(0.38, 0.44, 0.56, 0.9)
	st.set_border_width_all(1)
	st.set_corner_radius_all(6)
	st.set_content_margin_all(6)
	var hv := st.duplicate()
	hv.bg_color = Color(0.22, 0.25, 0.34, 1.0)
	_reset_code_btn.add_theme_stylebox_override("normal", st)
	_reset_code_btn.add_theme_stylebox_override("hover", hv)
	_reset_code_btn.add_theme_color_override("font_color", Color(0.88, 0.92, 0.98))
	_reset_code_btn.pressed.connect(_on_reset_code_pressed)
	bar.add_child(_reset_code_btn)
	bar.move_child(_reset_code_btn, run_button.get_index() + 1)

func _on_reset_code_pressed() -> void:
	if is_completed:
		return
	_play_click()
	var topic: String = current_challenge.get("topic", "python")
	var code_lines: Array = current_challenge.get("code_lines", [])
	var files: Dictionary = current_challenge.get("files", {})

	if is_terminal:
		_setup_terminal_shell(topic, code_lines, files)
	elif not files.is_empty():
		for file_name in files.keys():
			_file_buffers[file_name] = str(files[file_name])
		code_edit.text = str(_file_buffers.get(_active_file_name, ""))
		code_edit.clear_undo_history()
		code_edit.set_caret_line(code_edit.get_line_count() - 1)
		code_edit.set_caret_column(code_edit.get_line(code_edit.get_line_count() - 1).length())
		run_button.disabled = code_edit.text.strip_edges() == ""
	else:
		var starter := str(current_challenge.get("starter_code", ""))
		var full_code := ""
		if code_lines.size() > 0:
			full_code = "\n".join(code_lines)
			if starter != "":
				full_code += "\n" + starter
		else:
			full_code = starter
		code_edit.text = full_code
		code_edit.clear_undo_history()
		code_edit.set_caret_line(code_edit.get_line_count() - 1)
		code_edit.set_caret_column(code_edit.get_line(code_edit.get_line_count() - 1).length())
		run_button.disabled = code_edit.text.strip_edges() == ""

	linter_label.visible = false
	feedback_label.text = ""

	feedback_label.visible = false
	# Reset both the editor and the guided-step state. Step completion is stored
	# separately from the code, so clear it before evaluating the restored starter.
	_guided_action_history.clear()
	for index in range(_guided_completed.size()):
		_guided_completed[index] = false
	_setup_terminal()
	_refresh_custom_browser_preview()
	_evaluate_active_step()

var _timer_pulse_tween: Tween = null

func _update_timer_display():
	var seconds = int(time_remaining)
	var color = "#98c379" # green
	if seconds <= 10:
		color = "#e06c75" # red — danger!
		# Pulse effect when low
		if _timer_pulse_tween == null or not _timer_pulse_tween.is_valid():
			_timer_pulse_tween = create_tween().set_loops()
			_timer_pulse_tween.tween_property(timer_label, "modulate:a", 0.4, 0.4)
			_timer_pulse_tween.tween_property(timer_label, "modulate:a", 1.0, 0.4)
	elif seconds <= 20:
		color = "#d19a66" # orange — warning
		# Stop pulse if it was running
		if _timer_pulse_tween and _timer_pulse_tween.is_valid():
			_timer_pulse_tween.kill()
			_timer_pulse_tween = null
			timer_label.modulate.a = 1.0
	else:
		# Stop pulse if it was running
		if _timer_pulse_tween and _timer_pulse_tween.is_valid():
			_timer_pulse_tween.kill()
			_timer_pulse_tween = null
			timer_label.modulate.a = 1.0

	timer_label.text = "⏱ " + str(seconds) + "s"
	timer_label.add_theme_color_override("font_color", Color(color))

# ─── Syntax Highlighting ────────────────────────────────────────────────────

func _syntax_highlight(line: String, topic: String) -> String:
	if line.strip_edges() == "":
		return " "

	match topic:
		"python": return _highlight_python(line)
		"html": return _highlight_html(line)
		"css": return _highlight_css(line)
		"django": return _highlight_python(line) # Django uses Python syntax
		_: return "[color=" + COLOR_NORMAL + "]" + _escape_bbcode(line) + "[/color]"

func _highlight_python(line: String) -> String:
	var result = ""
	var stripped = line.strip_edges()

	# Comment
	if stripped.begins_with("#"):
		return "[color=" + COLOR_COMMENT + "]" + _escape_bbcode(line) + "[/color]"

	# Leading whitespace
	var indent = ""
	for c in line:
		if c == ' ' or c == '\t':
			indent += c
		else:
			break
	if indent != "":
		result += indent

	var remaining = line.substr(indent.length())

	# Simple token-based highlighting
	var in_string = false
	var string_char = ""
	var current_token = ""
	var i = 0

	while i < remaining.length():
		var ch = remaining[i]

		# String handling
		if not in_string and (ch == "'" or ch == '"'):
			# Flush current token
			if current_token != "":
				result += _colorize_python_token(current_token)
				current_token = ""
			in_string = true
			string_char = ch
			current_token = ch
			i += 1
			continue

		if in_string:
			current_token += ch
			if ch == string_char:
				result += "[color=" + COLOR_STRING + "]" + _escape_bbcode(current_token) + "[/color]"
				current_token = ""
				in_string = false
			i += 1
			continue

		# Token boundaries
		if ch == ' ' or ch == '(' or ch == ')' or ch == ':' or ch == ',' or ch == '=' or ch == '+' or ch == '.':
			if current_token != "":
				result += _colorize_python_token(current_token)
				current_token = ""
			result += "[color=" + COLOR_NORMAL + "]" + _escape_bbcode(str(ch)) + "[/color]"
			i += 1
			continue

		current_token += ch
		i += 1

	# Flush remaining
	if current_token != "":
		if in_string:
			result += "[color=" + COLOR_STRING + "]" + _escape_bbcode(current_token) + "[/color]"
		else:
			result += _colorize_python_token(current_token)

	return result

func _colorize_python_token(token: String) -> String:
	if token in PYTHON_KEYWORDS:
		if token in ["def", "return", "if", "else", "elif", "for", "while", "in",
			"import", "from", "class", "and", "or", "not", "True", "False", "None"]:
			return "[color=" + COLOR_KEYWORD + "]" + _escape_bbcode(token) + "[/color]"
		else:
			return "[color=" + COLOR_FUNCTION + "]" + _escape_bbcode(token) + "[/color]"

	# Numbers
	if token.is_valid_int() or token.is_valid_float():
		return "[color=" + COLOR_NUMBER + "]" + _escape_bbcode(token) + "[/color]"

	return "[color=" + COLOR_NORMAL + "]" + _escape_bbcode(token) + "[/color]"

func _highlight_html(line: String) -> String:
	var result = ""
	var stripped = line.strip_edges()

	# Comment
	if stripped.begins_with("<!--"):
		return "[color=" + COLOR_COMMENT + "]" + _escape_bbcode(line) + "[/color]"

	# Simple approach: color < > and tag names
	var in_tag = false
	var current_token = ""

	for ch in line:
		if ch == '<':
			if current_token != "":
				result += "[color=" + COLOR_NORMAL + "]" + _escape_bbcode(current_token) + "[/color]"
				current_token = ""
			in_tag = true
			current_token = "<"
		elif ch == '>' and in_tag:
			current_token += ">"
			result += "[color=" + COLOR_TAG + "]" + _escape_bbcode(current_token) + "[/color]"
			current_token = ""
			in_tag = false
		else:
			current_token += ch

	if current_token != "":
		var color = COLOR_TAG if in_tag else COLOR_NORMAL
		result += "[color=" + color + "]" + _escape_bbcode(current_token) + "[/color]"

	return result

func _highlight_css(line: String) -> String:
	var stripped = line.strip_edges()

	# Comment
	if stripped.begins_with("/*") or stripped.begins_with("*"):
		return "[color=" + COLOR_COMMENT + "]" + _escape_bbcode(line) + "[/color]"

	# Selector (lines with {)
	if "{" in line or "}" in line:
		return "[color=" + COLOR_TAG + "]" + _escape_bbcode(line) + "[/color]"

	# Property: value;
	if ":" in stripped:
		var parts = line.split(":", true, 1)
		if parts.size() == 2:
			return (
				"[color=" + COLOR_FUNCTION + "]" + _escape_bbcode(parts[0]) + "[/color]"
				+ "[color=" + COLOR_NORMAL + "]:[/color]"
				+ "[color=" + COLOR_STRING + "]" + _escape_bbcode(parts[1]) + "[/color]"
			)

	return "[color=" + COLOR_NORMAL + "]" + _escape_bbcode(line) + "[/color]"

func _escape_bbcode(text: String) -> String:
	return text.replace("[", "[lb]").replace("]", "[rb]")

# ─── Event Handlers ──────────────────────────────────────────────────────────

func _on_option_selected(index: int):
	if is_completed:
		return

	# Play mouse click
	_play_click()

	selected_option = index
	run_button.disabled = false

	# Highlight selected option, dim others
	var buttons = options_container.get_children()
	for i in range(buttons.size()):
		var btn = buttons[i] as Button
		if i == index:
			var style = StyleBoxFlat.new()
			style.bg_color = Color("1a3a5c")
			style.border_color = Color("4a9eff")
			style.set_border_width_all(2)
			style.set_corner_radius_all(4)
			style.set_content_margin_all(8)
			btn.add_theme_stylebox_override("normal", style)
			btn.add_theme_color_override("font_color", Color("e0e0e0"))
		else:
			var style = StyleBoxFlat.new()
			style.bg_color = Color("2d2d3d")
			style.border_color = Color("3d3d5c")
			style.set_border_width_all(1)
			style.set_corner_radius_all(4)
			style.set_content_margin_all(8)
			btn.add_theme_stylebox_override("normal", style)
			btn.add_theme_color_override("font_color", Color("6b7280"))

func _on_run_pressed():
	if is_completed:
		return

	# Play mouse click
	_play_click()
	_activity_attempt_count += 1

	# Handle free-type or terminal mode
	if is_terminal:
		_submit_terminal_command()
		return
	if is_free_type:
		_run_free_type()
		return

	# Handle multiple-choice mode
	if selected_option < 0:
		return

	is_completed = true
	timer_running = false

	# Immediately update timer display so player sees it stopped
	if timer_label.visible:
		timer_label.text = "✅ Done"
		timer_label.add_theme_color_override("font_color", Color("98c379"))
		timer_label.modulate.a = 1.0
		if _timer_pulse_tween and _timer_pulse_tween.is_valid():
			_timer_pulse_tween.kill()

	var options = current_challenge.get("options", [])
	var is_correct = false
	if selected_option < options.size():
		is_correct = options[selected_option].get("correct", false)
	if str(current_challenge.get("id", "")).begins_with("thesis_p2_"):
		_record_guided_action("answer_submitted", "correct" if is_correct else "incorrect")
	if str(current_challenge.get("id", "")).begins_with("student_"):
		_record_guided_action("run_executed", "success" if is_correct else "failed")

	# Update terminal + browser output
	terminal_output.bbcode_enabled = true
	if is_correct:
		var correct_output = current_challenge.get("correct_output", "Success!")
		var challenge_id = current_challenge.get("id", "")
		terminal_output.text = "[color=#98c379]" + correct_output + "[/color]"
		if is_terminal and _terminal_history_rtl and is_instance_valid(_terminal_history_rtl):
			_terminal_history_rtl.append_text("[color=#98c379]" + correct_output + "[/color]\n")
			if _terminal_cmd_input and is_instance_valid(_terminal_cmd_input):
				_terminal_cmd_input.editable = false
				_terminal_cmd_input.text = ""
		if _get_output_type() == "browser":
			browser_preview.text = _get_browser_preview_content(challenge_id, correct_output)

		feedback_label.text = "✅ Correct!"
		feedback_label.add_theme_color_override("font_color", Color("98c379"))
		if correct_sfx.stream:
			correct_sfx.play()
	else:
		_attempts += 1
		emit_signal("challenge_failed")
		var error_output = current_challenge.get("error_output", "Error!")
		if is_student_sequence:
			var selected_text := str(options[selected_option].get("text", "")) if selected_option >= 0 and selected_option < options.size() else "your selection"
			error_output = "Question: %s. Your choice (%s) does not fit the requested concept. Recheck the example and compare the behavior before retrying." % [str(current_challenge.get("title", "this question")), selected_text]
		terminal_output.text = "[color=#e06c75]" + error_output + "[/color]"
		if _get_output_type() == "browser":
			browser_preview.text = "[color=#cc3333]" + error_output + "[/color]"

		feedback_label.text = "❌ Incorrect — try to learn from this!"
		feedback_label.add_theme_color_override("font_color", Color("e06c75"))
		if wrong_sfx.stream:
			wrong_sfx.play()

	feedback_label.visible = true

	# Color the option buttons green/red
	var buttons = options_container.get_children()
	for i in range(buttons.size()):
		var btn = buttons[i] as Button
		btn.disabled = true
		if is_correct and options[i].get("correct", false):
			var style = StyleBoxFlat.new()
			style.bg_color = Color("1a3a2a")
			style.border_color = Color("98c379")
			style.set_border_width_all(2)
			style.set_corner_radius_all(4)
			style.set_content_margin_all(8)
			btn.add_theme_stylebox_override("normal", style)
			btn.add_theme_stylebox_override("disabled", style)
			btn.add_theme_color_override("font_disabled_color", Color("98c379"))
		elif not is_correct and i == selected_option:
			var style = StyleBoxFlat.new()
			style.bg_color = Color("3a1a1a")
			style.border_color = Color("e06c75")
			style.set_border_width_all(2)
			style.set_corner_radius_all(4)
			style.set_content_margin_all(8)
			btn.add_theme_stylebox_override("normal", style)
			btn.add_theme_stylebox_override("disabled", style)
			btn.add_theme_color_override("font_disabled_color", Color("e06c75"))

	# Disable run button
	run_button.disabled = true

	# Show results after delay
	await get_tree().create_timer(2.0).timeout
	_show_results(is_correct)

func _on_time_up():
	if is_completed:
		return

	is_completed = true
	feedback_label.text = "⏰ Time's up!"
	feedback_label.add_theme_color_override("font_color", Color("e06c75"))
	feedback_label.visible = true
	run_button.disabled = true

	# Disable all option buttons
	for btn in options_container.get_children():
		btn.disabled = true

	if wrong_sfx.stream:
		wrong_sfx.play()

	emit_signal("challenge_failed")

	if is_student_sequence:
		# For timed student NPC challenges, skip the popup entirely and instantly proceed
		return

	await get_tree().create_timer(1.5).timeout
	_show_results(false)

# Hints are revealed progressively in the OverflowStack.

func _update_overflow_button_label():
	var hints_array = _get_hints_array()
	var total = min(hints_array.size(), MAX_FREE_HINTS)
	var remaining = total - min(_free_hints_revealed, total)
	var free_str = "[Free: %d/%d]" % [remaining, total]
	overflow_stack_button.text = "📚 OverflowStack %s" % free_str

func _get_hints_array() -> Array:
	var hints_array: Array = current_challenge.get("progressive_hints", [])
	if hints_array.is_empty():
		hints_array = current_challenge.get("hints", [])
	if hints_array.is_empty():
		var single = current_challenge.get("hint", "")
		if single != "":
			hints_array = [single]
	return hints_array

func _on_hint_pressed():
	var mentor_hint := str(current_challenge.get("mentor_hint", ""))
	if not office_gethub_enabled or mentor_hint.is_empty():
		return
	hint_label.bbcode_enabled = true
	hint_label.text = "[b]%s’s guidance:[/b] %s" % [str(current_challenge.get("mentor_name", "Your mentor")), mentor_hint]
	hint_label.visible = true

func _on_why_btn_pressed():
	_play_click()
	if why_text_label and _current_why_text != "":
		why_text_label.text = "[color=#abb2bf][b]Why are we typing this?[/b]\n\n%s[/color]" % _current_why_text
		why_overlay.visible = true

func _on_overflow_stack_btn_pressed():
	_play_click()
	_update_overflow_button_label()
	_show_overflow_stack()

func _get_player_submission() -> Dictionary:
	if _active_file_name != "":
		_file_buffers[_active_file_name] = code_edit.text

	var full_text = ""
	var player_typed_only = ""

	if is_terminal and _terminal_cmd_input and is_instance_valid(_terminal_cmd_input):
		full_text = _terminal_cmd_input.text
		player_typed_only = full_text.strip_edges()
		return {
			"full_text": full_text,
			"player_typed_only": player_typed_only,
		}

	if code_edit.visible:
		if _active_file_name != "":
			full_text = str(_file_buffers.get(_active_file_name, code_edit.text))
		else:
			full_text = code_edit.text

		var files = current_challenge.get("files", {})
		if _active_file_name != "" and files.has(_active_file_name):
			var baseline = str(files[_active_file_name]).strip_edges()
			var current_text = full_text.strip_edges()
			if current_text.begins_with(baseline) and current_text.length() > baseline.length():
				player_typed_only = current_text.substr(baseline.length()).strip_edges()
			else:
				player_typed_only = current_text
		else:
			var code_lines_arr = current_challenge.get("code_lines", [])
			var all_lines = full_text.split("\n")
			if code_lines_arr.size() > 0 and all_lines.size() > code_lines_arr.size():
				var player_lines = []
				for i in range(code_lines_arr.size(), all_lines.size()):
					player_lines.append(all_lines[i])
				player_typed_only = "\n".join(player_lines).strip_edges()
			else:
				player_typed_only = full_text.strip_edges()
	else:
		full_text = free_type_edit.text
		player_typed_only = full_text.strip_edges()

	var result = {
		"full_text": full_text,
		# Keep the editor's original whitespace for syntax checks. The ordinary
		# answer matcher trims edges, which would hide leading Python indentation.
		"raw_full_text": full_text,
		"player_typed_only": player_typed_only,
	}

	# ── Multi-tab: build dict of ALL file buffers ──
	var files = current_challenge.get("files", {})
	if not files.is_empty():
		var all_files: Dictionary = {}
		for file_name in files.keys():
			if _file_buffers.has(file_name):
				all_files[file_name] = str(_file_buffers[file_name])
			else:
				all_files[file_name] = str(files[file_name])
		result["all_files"] = all_files

	return result

func _ensure_reveal_hint_button() -> Button:
	if _reveal_hint_button and is_instance_valid(_reveal_hint_button):
		return _reveal_hint_button

	var stack_vbox = overflow_overlay.get_node_or_null("StackVBox")
	if stack_vbox == null:
		return null

	_reveal_hint_button = Button.new()
	_reveal_hint_button.text = "Reveal Next Free Hint (-0.5 points)"
	_reveal_hint_button.custom_minimum_size = Vector2(0, 34)
	_reveal_hint_button.add_theme_font_size_override("font_size", 12)
	_reveal_hint_button.pressed.connect(_on_reveal_hint_pressed)

	var btn_style = StyleBoxFlat.new()
	btn_style.bg_color = Color("28a745")
	btn_style.border_color = Color("218838")
	btn_style.set_border_width_all(1)
	btn_style.set_corner_radius_all(4)
	btn_style.set_content_margin_all(6)
	_reveal_hint_button.add_theme_stylebox_override("normal", btn_style)
	_reveal_hint_button.add_theme_color_override("font_color", Color("ffffff"))

	var hover_style = btn_style.duplicate()
	hover_style.bg_color = Color("218838")
	_reveal_hint_button.add_theme_stylebox_override("hover", hover_style)

	var disabled_style = btn_style.duplicate()
	disabled_style.bg_color = Color("5b6470")
	disabled_style.border_color = Color("444b54")
	_reveal_hint_button.add_theme_stylebox_override("disabled", disabled_style)
	_reveal_hint_button.add_theme_color_override("font_disabled_color", Color("d7dce2"))

	stack_vbox.add_child(_reveal_hint_button)
	stack_vbox.move_child(_reveal_hint_button, stack_user.get_index())
	return _reveal_hint_button

func _on_reveal_hint_pressed():
	_play_click()
	var hints_array = _get_hints_array()
	var total = min(hints_array.size(), MAX_FREE_HINTS)
	if _free_hints_revealed < total:
		_free_hints_revealed += 1
		_activity_hints_count += 1
		emit_signal("hint_used")
	_update_overflow_button_label()
	_show_overflow_stack()

func _strip_code_comments(code: String, language: String) -> String:
	"""Remove hardcoded template comment lines before validating submitted code.
	These are pre-filled comments in the editor that are NOT the student's answer."""
	var lines = code.split("\n")
	var cleaned: Array[String] = []
	var in_block_comment = false

	for line in lines:
		var trimmed = line.strip_edges()

		# Skip empty lines
		if trimmed == "":
			continue

		# Python / GDScript line comments
		if language in ["python", "django"] and trimmed.begins_with("#"):
			continue

		# HTML comments <!-- ... -->
		if language == "html":
			if trimmed.begins_with("<!--") and trimmed.ends_with("-->"):
				continue
			if trimmed.begins_with("<!--"):
				in_block_comment = true
				continue
			if in_block_comment:
				if trimmed.ends_with("-->"):
					in_block_comment = false
				continue

		# CSS block comments /* ... */
		if trimmed.begins_with("/*") and trimmed.ends_with("*/"):
			continue
		if trimmed.begins_with("/*"):
			in_block_comment = true
			continue
		if in_block_comment:
			if trimmed.ends_with("*/"):
				in_block_comment = false
			continue

		# Django template comments {# ... #}
		if language == "django" and trimmed.begins_with("{#") and trimmed.ends_with("#}"):
			continue

		cleaned.append(line)

	return "\n".join(cleaned).strip_edges()

func _on_free_type_changed():
	# Enable run button when player has typed something (legacy TextEdit)
	_refresh_typing_sfx()
	if (is_free_type or is_terminal) and not is_completed:
		run_button.disabled = free_type_edit.text.strip_edges() == ""
	_evaluate_active_step()

func _on_code_edit_changed():
	# Enable run button when player has typed something (CodeEdit)
	_refresh_typing_sfx()
	if (is_free_type or is_terminal) and not is_completed:
		if _active_file_name != "":
			_file_buffers[_active_file_name] = code_edit.text
		run_button.disabled = code_edit.text.strip_edges() == ""
		_refresh_custom_browser_preview()
	_evaluate_active_step()

func _refresh_typing_sfx() -> void:
	var audio_manager := get_node_or_null("/root/AudioManager")
	if audio_manager and audio_manager.has_method("set_loop_sfx"):
		audio_manager.set_loop_sfx("keyboard_typing", true, -17.0)
	if _typing_sfx_timer:
		_typing_sfx_timer.start()

func _stop_typing_sfx() -> void:
	var audio_manager := get_node_or_null("/root/AudioManager")
	if audio_manager and audio_manager.has_method("set_loop_sfx"):
		audio_manager.set_loop_sfx("keyboard_typing", false)

func _exit_tree() -> void:
	_stop_typing_sfx()


func _refresh_custom_browser_preview() -> void:
	if not current_challenge.has("browser_preview_before") or browser_preview == null:
		return
	var edited_code := code_edit.text if code_edit.visible else free_type_edit.text
	var required_code := str(current_challenge.get("preview_required_code", ""))
	var preview_text := str(current_challenge.get("browser_preview_before", ""))
	if not required_code.is_empty() and required_code in edited_code:
		preview_text = str(current_challenge.get("browser_preview_after", preview_text))
	browser_preview.bbcode_enabled = true
	browser_preview.text = preview_text

func _on_close_pressed():
	_stop_typing_sfx()
	_play_click()
	_record_activity_summary("abandoned")
	emit_signal("challenge_completed", false, current_challenge.get("id", ""))
	queue_free()

# ─── SFX Helper ──────────────────────────────────────────────────────────────

func _play_click():
	# Create a fresh one-shot player to guarantee sound plays
	var player = AudioStreamPlayer.new()
	player.stream = preload("res://Sounds/UI SFX/UIClick_BLEEOOP_Mouse_Click.wav")
	player.volume_db = -6.0
	add_child(player)
	player.play()
	player.finished.connect(player.queue_free)

var _browser_nag_shown: bool = false

func _on_continue_pressed():
	var success = results_title.text.contains("Correct") or results_title.text.contains("Solved")
	
	# Give the student a chance to view their browser before destroying the IDE
	if success and _get_output_type() == "browser" and not _browser_nag_shown:
		_browser_nag_shown = true
		_play_click()
		results_text.text = "You can view the browser first!\nClick Next again to continue."
		continue_button.text = "Next ▸"
		return

	_challenge_active = false
	emit_signal("challenge_completed", success, current_challenge.get("id", ""))
	queue_free()

# ─── Results ─────────────────────────────────────────────────────────────────

func _record_activity_summary(outcome: String) -> void:
	if _activity_recorded and outcome == "abandoned":
		return
	_activity_recorded = outcome in ["completed", "abandoned"]
	var data := get_node_or_null("/root/CharacterData")
	if data and data.has_method("record_activity_summary"):
		data.record_activity_summary(str(current_challenge.get("id", "")), activity_mode, outcome, _activity_attempt_count - _activity_reported_attempts, _activity_hints_count - _activity_reported_hints)
		_activity_reported_attempts = _activity_attempt_count
		_activity_reported_hints = _activity_hints_count
		var save_manager := get_node_or_null("/root/SaveManager")
		if save_manager and save_manager.has_method("save_game"):
			save_manager.call_deferred("save_game")

func _show_results(success: bool):
	_record_activity_summary("completed" if success else "failed")
	# Always show results on the IDE, never the browser
	_switch_to_ide_instant()
	if success and str(current_challenge.get("id", "")) == "view_activate_venv":
		_terminal_venv_active = true
		current_challenge["venv_active"] = true
		_terminal_prompt_str = "(venv) dev@djq-corp:~/djq_portal$"
		if _terminal_prompt_lbl:
			_terminal_prompt_lbl.text = _terminal_prompt_str

	if is_student_sequence:
		# For timed student NPC challenges, skip the popup entirely.
		# If success, emit completion to advance. If failure, the failure signal was already emitted.
		if success:
			_challenge_active = false
			emit_signal("challenge_completed", true, current_challenge.get("id", ""))
		# DO NOT CALL queue_free() so the student_quiz_controller can reuse this instance
		return

	results_overlay.visible = true

	if success:
		if current_challenge.has("project_tree_on_success"):
			_render_project_tree(current_challenge["project_tree_on_success"], _active_file_name)
		results_title.text = "✅ Challenge Solved!"
		results_title.add_theme_color_override("font_color", Color("98c379"))
		var encrypted_solution_display := str(current_challenge.get("encrypted_solution_display", ""))
		if not encrypted_solution_display.is_empty():
			results_text.text = encrypted_solution_display
		elif str(current_challenge.get("id", "")) == "view_activate_venv":
			results_text.text = "Virtual environment activated!\n\n%s\nPackage installs now use the venv." % _terminal_prompt_str
		else:
			results_text.text = "Great job! You got it right."

		# Show continue button with context-aware label
		continue_button.visible = true
		if hide_close_button:
			# NPC challenge — show Next or Done
			close_button.visible = false
			continue_button.text = "Next ▸"
		else:
			continue_button.text = "Done ✓"
	else:
		results_title.text = "❌ Not Quite..."
		results_title.add_theme_color_override("font_color", Color("e06c75"))
		# Do NOT reveal the correct answer
		results_text.text = "Review the lesson material and try again."
		continue_button.visible = true
		continue_button.text = "OK"

	results_text.add_theme_color_override("font_color", Color("abb2bf"))
	_apply_result_source()

	# Animate in
	results_overlay.modulate.a = 0.0
	var tween = create_tween()
	tween.tween_property(results_overlay, "modulate:a", 1.0, 0.3)

func show_custom_result(custom_title: String, custom_body: String, button_text: String):
	_switch_to_ide_instant()
	results_overlay.visible = true
	results_title.text = custom_title
	results_title.add_theme_color_override("font_color", Color("e06c75"))
	results_text.text = custom_body
	results_text.add_theme_color_override("font_color", Color("abb2bf"))
	continue_button.visible = true
	continue_button.text = button_text
	close_button.visible = false
	if source_label:
		source_label.visible = false
	if source_button:
		source_button.visible = false
	_current_source_url = ""
	
	results_overlay.modulate.a = 0.0
	var tween = create_tween()
	tween.tween_property(results_overlay, "modulate:a", 1.0, 0.3)

func _apply_result_source() -> void:
	var src_text := str(current_challenge.get("source", "")).strip_edges()
	var src_url := str(current_challenge.get("source_url", "")).strip_edges()
	if src_url.is_empty() and not src_text.is_empty():
		var rx := RegEx.new()
		if rx.compile("https?://[^\\s\\|\\)\\]]+") == OK:
			var m := rx.search(src_text)
			if m:
				src_url = m.get_string()
	_current_source_url = src_url
	if source_label:
		if not src_text.is_empty():
			source_label.text = src_text if src_text.begins_with("Source:") else ("Source: " + src_text)
			source_label.visible = true
		else:
			source_label.visible = false
	if source_button:
		source_button.visible = not src_url.is_empty()

# ─── Free-Type Validation ────────────────────────────────────────────────────

func _run_free_type():
	var submission = _get_player_submission()
	var expected_answers = current_challenge.get("expected_answers", [])

	terminal_output.bbcode_enabled = true
	terminal_output.text = "[color=#61afef]⏳ Checking...[/color]"
	feedback_label.text = "Checking your code..."
	feedback_label.add_theme_color_override("font_color", Color("61afef"))
	feedback_label.visible = true
	run_button.disabled = true
	free_type_edit.editable = false
	code_edit.editable = false

	# Brief delay for visual feedback
	await get_tree().create_timer(0.5).timeout
	var challenge_topic := str(current_challenge.get("topic", "python"))
	var uses_server_ast := str(current_challenge.get("validation_mode", "")) == "server_ast"
	var needs_python_syntax_gate := not is_terminal and challenge_topic in ["python", "django"]
	if uses_server_ast or needs_python_syntax_gate:
		var challenge_id_for_check := str(current_challenge.get("id", "unknown"))
		print("[CodeCheck] %s: trying %s validation." % [challenge_id_for_check, "AST requirement" if uses_server_ast else "whole-file Python syntax"])
		var code_to_check: Variant = submission.get("all_files", submission.get("full_text", submission.get("player_typed_only", "")))
		var server_expected_answers: Variant = expected_answers
		ApiManager.check_code(
			code_to_check,
			challenge_topic,
			str(current_challenge.get("id", "")),
			server_expected_answers,
			str(current_challenge.get("correct_output", "")),
			"",
			false,
			{
				"file_name": current_challenge.get("file_name", ""),
				"solution_code": current_challenge.get("solution_code", ""),
				"accepted_solution_codes": current_challenge.get("accepted_solution_codes", []),
				"solution_files": current_challenge.get("solution_files", {}),
				"accepted_solution_files": current_challenge.get("accepted_solution_files", []),
			}
		)
		var result: Dictionary = await ApiManager.code_checked
		if result.get("offline", false):
			# Keep offline play available through the existing local challenge
			# validators when the Python parser service cannot be reached.
			print("[CodeCheck] Server validation unavailable for %s; falling back to local challenge validation." % challenge_id_for_check)
			_run_free_type_local(submission, expected_answers)
			return
		if not uses_server_ast:
			if not result.get("success", false):
				print("[CodeCheck] Whole-file Python parsing or answer-structure check rejected %s." % challenge_id_for_check)
				await _handle_server_result(result)
				return
			print("[CodeCheck] Whole-file syntax and authored answer checks passed for %s; applying any additional challenge rules locally." % challenge_id_for_check)
			_run_free_type_local(submission, expected_answers)
			return
		if result.get("success", false):
			# These editor challenges teach by extending a provided starter file.
			# Keep that authored context required on the server path too.
			var ast_lang := str(current_challenge.get("topic", "python"))
			if ast_lang not in ["html", "css", "django"]:
				ast_lang = "python"
			var starter_context_preserved := _starter_imports_are_preserved(submission)
			starter_context_preserved = starter_context_preserved and _file_scaffolds_are_preserved(submission, expected_answers)
			starter_context_preserved = starter_context_preserved and _single_file_scaffold_is_preserved(submission, expected_answers, ast_lang)
			if not starter_context_preserved:
				print("[CodeCheck] AST passed, but required starter context is missing for %s; checking locally." % str(current_challenge.get("id", "unknown")))
				_run_free_type_local(submission, expected_answers)
				return
			print("[CodeCheck] AST validation passed for %s." % challenge_id_for_check)
			await _handle_server_result(result)
		else:
			# An authoritative AST rejection must not be overridden by a looser
			# substring matcher; that would reintroduce the fragment-pass bug.
			print("[CodeCheck] AST validation rejected %s." % challenge_id_for_check)
			await _handle_server_result(result)
		return

	# Existing challenges remain available offline through the local matcher.
	_run_free_type_local(submission, expected_answers)


func _handle_server_result(result: Dictionary):
	"""Handle the response from Django GameCheckCodeView."""
	terminal_output.bbcode_enabled = true
	var is_correct = result.get("success", false)
	var output = result.get("output", "")

	if is_correct:
		_record_guided_action("run_executed", "success")
		is_completed = true
		timer_running = false
		free_type_edit.editable = false
		code_edit.editable = false

		var challenge_id = current_challenge.get("id", "")
		terminal_output.text = "[color=#98c379]" + output + "[/color]"
		if _get_output_type() == "browser":
			browser_preview.text = _get_browser_preview_content(challenge_id, output)

		feedback_label.text = "✅ Correct! Your code works!"
		feedback_label.add_theme_color_override("font_color", Color("98c379"))
		feedback_label.visible = true
		run_button.disabled = true
		if correct_sfx.stream:
			correct_sfx.play()

		await get_tree().create_timer(2.0).timeout
		_show_results(true)
	else:
		_attempts += 1
		emit_signal("challenge_failed")

		# Show error only in terminal — no hints here
		var error_text = "[color=#e06c75]" + output + "[/color]"
		terminal_output.text = error_text

		# Also show error on browser for web topics
		if _get_output_type() == "browser":
			browser_preview.text = "[color=#cc3333]" + output + "[/color]"

		var server_failure_id := str(current_challenge.get("id", ""))
		feedback_label.text = "Not quite — see the file or command feedback and active mission step." if server_failure_id.begins_with("markup_") or server_failure_id.begins_with("syntax_") or server_failure_id.begins_with("view_") or server_failure_id.begins_with("query_") or server_failure_id.begins_with("auth_") else "❌ Not quite — check OverflowStack for hints!"
		feedback_label.add_theme_color_override("font_color", Color("e06c75"))
		feedback_label.visible = true
		free_type_edit.editable = true
		code_edit.editable = true
		run_button.disabled = false
		if wrong_sfx.stream:
			wrong_sfx.play()


func _run_free_type_local(submission: Dictionary, expected_answers):
	"""Offline fallback: local multi-pass validation (no server needed)."""
	print("[CodeCheck] Using local expected-answer matching for %s." % str(current_challenge.get("id", "unknown")))
	var is_correct = false
	var spaghetti_validation_error := ""
	var markup_validation_error := ""
	var syntax_validation_error := ""
	var topic = current_challenge.get("topic", "python")
	
	# ── Determine language for comment stripping ──────────────────────────────
	var lang = "python"
	if topic in ["html", "css", "django"]:
		lang = topic
	
	# ── Multi-tab validation: expected_answers is a dict {filename: [answers]} ──
	if expected_answers is Dictionary and submission.has("all_files"):
		var all_files = submission["all_files"]
		var all_tabs_pass = true
		for file_name in expected_answers.keys():
			var raw_content = str(all_files.get(file_name, "")).strip_edges()
			
			# Detect file language from extension
			var file_lang = "python"
			if file_name.ends_with(".html"):
				file_lang = "html"
			elif file_name.ends_with(".css"):
				file_lang = "css"
			
			var file_content = _strip_code_comments(raw_content, file_lang).strip_edges()
			
			# Guard: if stripping leaves nothing, player only has comments — fail
			if file_content == "":
				all_tabs_pass = false
				break
			
			var file_answers = expected_answers[file_name]
			var tab_pass = false
			for answer in file_answers:
				var cleaned_ans = _strip_code_comments(str(answer), file_lang).strip_edges()
				if _file_contains_answer_block(file_content, cleaned_ans, file_lang):
					tab_pass = true
					break
			if not tab_pass:
				all_tabs_pass = false
				break
		is_correct = all_tabs_pass
	else:
		# ── Single-tab validation ──────────────────────────────────────────────
		var raw_full = submission.get("full_text", "")
		var raw_typed = submission.get("player_typed_only", "")
		
		# Strip ALL comment lines before comparing — prevents uncommented 
		# instruction templates from accidentally matching expected answers
		var full_text = _strip_code_comments(raw_full, lang).strip_edges()
		var player_typed_only = _strip_code_comments(raw_typed, lang).strip_edges()
		
		# Guard: if the entire submission is just comments, always fail
		if full_text == "" and player_typed_only == "":
			is_correct = false
		elif str(current_challenge.get("id", "")) in ["spag_print", "spag_variable", "spag_print_var"]:
			var spaghetti_result := _validate_spaghetti_challenge(str(current_challenge.get("id", "")), str(submission.get("raw_full_text", raw_full)))
			is_correct = bool(spaghetti_result.get("valid", false))
			if not is_correct:
				spaghetti_validation_error = str(spaghetti_result.get("error", "Check the Python file and try again."))
		elif str(current_challenge.get("id", "")) == "view_register_app":
			is_correct = _view_register_app_list_is_valid(full_text)
		elif str(current_challenge.get("id", "")) == "view_urlpath":
			is_correct = _view_urlpath_submission_is_valid(submission)
		else:
			for answer in expected_answers:
				var cleaned_ans = _strip_code_comments(str(answer), lang).strip_edges()
				if _submission_matches_answer(full_text, player_typed_only, cleaned_ans, lang):
					is_correct = true
					break

	var validation_challenge_id := str(current_challenge.get("id", ""))
	if validation_challenge_id == "view_urlpath":
		is_correct = _view_urlpath_submission_is_valid(submission)
	elif validation_challenge_id == "view_template":
		is_correct = _view_template_submission_is_valid(submission)
	if validation_challenge_id in ["syntax_loops", "syntax_oop", "syntax_requests"]:
		var syntax_result := _validate_syntax_submission(submission)
		is_correct = bool(syntax_result.get("valid", false))
		if not is_correct:
			syntax_validation_error = str(syntax_result.get("error", ""))
	if validation_challenge_id.begins_with("thesis_p3_") and validation_challenge_id != "thesis_p3_ch2":
		is_correct = _thesis_p3_complete_submission_matches(submission)
	if validation_challenge_id in ["markup_web_basics", "markup_html", "markup_css", "markup_flexbox", "markup_responsive"]:
		var markup_result := _validate_markup_submission(submission)
		is_correct = bool(markup_result.get("valid", false))
		if not is_correct:
			markup_validation_error = str(markup_result.get("error", ""))

	if validation_challenge_id in ["markup_miniboss_meta", "syntax_miniboss_init", "view_miniboss_request", "query_miniboss_filter", "token_miniboss_csrf", "auth_miniboss_login", "rest_miniboss_serializer"]:
		is_correct = _student_miniboss_submission_is_valid(submission)
	elif validation_challenge_id.begins_with("query_"):
		is_correct = _query_submission_is_valid(submission)
	elif validation_challenge_id.begins_with("token_"):
		is_correct = _token_submission_is_valid(submission)
	elif validation_challenge_id.begins_with("auth_"):
		is_correct = _auth_submission_is_valid(submission)
	elif validation_challenge_id.begins_with("rest_"):
		is_correct = _rest_submission_is_valid(submission)
	elif validation_challenge_id == "office_gethub_101":
		is_correct = _office_ticket_101_submission_is_valid(submission)
	elif validation_challenge_id == "office_gethub_151":
		is_correct = _office_ticket_151_submission_is_valid(submission)
	elif validation_challenge_id == "office_gethub_152":
		is_correct = _office_ticket_152_submission_is_valid(submission)
	elif validation_challenge_id == "office_gethub_153":
		is_correct = _office_ticket_153_submission_is_valid(submission)
	elif _is_medium_shift_ticket(validation_challenge_id):
		is_correct = _medium_shift_submission_is_valid(validation_challenge_id, submission)
	elif _is_hard_shift_ticket(validation_challenge_id):
		is_correct = _hard_shift_submission_is_valid(validation_challenge_id, submission)
	elif _is_easy_shift_ticket(validation_challenge_id):
		is_correct = _easy_shift_submission_is_valid(validation_challenge_id, submission)
	elif _is_field_incident_ticket(validation_challenge_id):
		is_correct = _field_incident_submission_is_valid(validation_challenge_id, submission)
	elif validation_challenge_id == "dlc_mod_1":
		is_correct = _dlc_mod_1_submission_is_valid(submission)
	elif validation_challenge_id == "dlc_mod_2":
		is_correct = _dlc_mod_2_submission_is_valid(submission)
	elif validation_challenge_id == "dlc_mod_3":
		is_correct = _dlc_mod_3_submission_is_valid(submission)
	elif validation_challenge_id == "dlc_mod_4":
		is_correct = _dlc_mod_4_submission_is_valid(submission)
	elif validation_challenge_id == "dlc_mod_5":
		is_correct = _dlc_mod_5_submission_is_valid(submission)

	terminal_output.bbcode_enabled = true

	var custom_error = ""
	custom_error = spaghetti_validation_error
	if custom_error.is_empty():
		custom_error = markup_validation_error
	if custom_error.is_empty():
		custom_error = syntax_validation_error

	# ── Anti-Cheat: Did they uncomment the instructions? ──
	# If the raw instruction text (without the comment '#') is still in the 
	# stripped player submission, it means they deleted the '#' to cheat the parser.
	if is_correct:
		var all_instructions = []
		var code_lines = current_challenge.get("code_lines", [])
		for raw_line in code_lines:
			var trimmed = str(raw_line).strip_edges()
			if trimmed.begins_with("#"):
				all_instructions.append(trimmed.substr(1).strip_edges())
		
		# Also check files if multi-tab
		var files = current_challenge.get("files", {})
		for f_content in files.values():
			for f_line in str(f_content).split("\n"):
				var trimmed = str(f_line).strip_edges()
				if trimmed.begins_with("#"):
					all_instructions.append(trimmed.substr(1).strip_edges())
				elif trimmed.begins_with("<!--"):
					all_instructions.append(trimmed.replace("<!--", "").replace("-->", "").strip_edges())
					
		# Check against the player's stripped code
		# For multi-tab, we just merge all tabs for a quick check
		var concat_stripped_code = ""
		if submission.has("all_files"):
			for file_name in submission["all_files"].keys():
				var file_language := "python"
				if str(file_name).ends_with(".html"):
					file_language = "html"
				elif str(file_name).ends_with(".css"):
					file_language = "css"
				concat_stripped_code += " " + _strip_code_comments(str(submission["all_files"][file_name]), file_language)
		else:
			var challenge_language := str(current_challenge.get("topic", "python"))
			if challenge_language not in ["html", "css"]:
				challenge_language = "python"
			concat_stripped_code = _strip_code_comments(submission.get("full_text", ""), challenge_language)
			
		for inst in all_instructions:
			if inst.length() > 5 and concat_stripped_code.find(inst) != -1:
				is_correct = false
				custom_error = "SyntaxError: Please do not uncomment the instruction lines."
				break

	# Starter imports are part of the challenge context. Do not let an expected
	# answer fragment pass after the player deletes a dependency such as
	# `import requests` from the provided scaffold.
	if is_correct and not _starter_imports_are_preserved(submission):
		is_correct = false
		var import_challenge_id := str(current_challenge.get("id", ""))
		if import_challenge_id.begins_with("thesis_p3_"):
			custom_error = _get_thesis_final_validation_error(submission)
		elif import_challenge_id in ["markup_miniboss_meta", "syntax_miniboss_init", "view_miniboss_request", "query_miniboss_filter", "token_miniboss_csrf", "auth_miniboss_login", "rest_miniboss_serializer"]:
			custom_error = _get_student_miniboss_validation_error(submission)
		elif import_challenge_id == "syntax_requests":
			custom_error = "api_call.py: Keep the provided requests import; the challenge uses it to make the HTTP call."
		elif _is_medium_shift_ticket(import_challenge_id):
			custom_error = _get_medium_shift_validation_error(import_challenge_id, submission)
		elif _is_hard_shift_ticket(import_challenge_id):
			custom_error = _get_hard_shift_validation_error(import_challenge_id, submission)
		elif _is_field_incident_ticket(import_challenge_id):
			custom_error = _get_field_incident_validation_error(import_challenge_id, submission)
		elif import_challenge_id.begins_with("view_"):
			custom_error = _get_view_validation_error(submission)
		elif import_challenge_id.begins_with("query_"):
			custom_error = _get_query_validation_error(submission)
		elif import_challenge_id.begins_with("token_"):
			custom_error = _get_token_validation_error(submission)
		elif import_challenge_id.begins_with("auth_"):
			custom_error = _get_auth_validation_error(submission)
		elif import_challenge_id.begins_with("rest_"):
			custom_error = _get_rest_validation_error(submission)
		else:
			custom_error = "Required starter import is missing. Keep the provided imports and complete the requested code."
	if is_correct and not _file_scaffolds_are_preserved(submission, expected_answers):
		is_correct = false
		var scaffold_challenge_id := str(current_challenge.get("id", ""))
		if scaffold_challenge_id == "office_gethub_101":
			custom_error = _get_office_ticket_101_validation_error(submission)
		elif scaffold_challenge_id == "office_gethub_151":
			custom_error = _get_office_ticket_151_validation_error(submission)
		elif scaffold_challenge_id == "office_gethub_152":
			custom_error = _get_office_ticket_152_validation_error(submission)
		elif scaffold_challenge_id == "office_gethub_153":
			custom_error = _get_office_ticket_153_validation_error(submission)
		elif _is_medium_shift_ticket(scaffold_challenge_id):
			custom_error = _get_medium_shift_validation_error(scaffold_challenge_id, submission)
		elif _is_hard_shift_ticket(scaffold_challenge_id):
			custom_error = _get_hard_shift_validation_error(scaffold_challenge_id, submission)
		elif _is_field_incident_ticket(scaffold_challenge_id):
			custom_error = _get_field_incident_validation_error(scaffold_challenge_id, submission)
		elif scaffold_challenge_id.begins_with("thesis_p3_"):
			custom_error = _get_thesis_final_validation_error(submission)
		elif scaffold_challenge_id.begins_with("auth_"):
			custom_error = _get_auth_validation_error(submission)
		elif scaffold_challenge_id.begins_with("token_"):
			custom_error = _get_token_validation_error(submission)
		elif scaffold_challenge_id.begins_with("rest_"):
			custom_error = _get_rest_validation_error(submission)
		else:
			custom_error = "Keep the provided file structure and complete the requested sections."
	var student_miniboss_ids := ["syntax_miniboss_init", "view_miniboss_request", "query_miniboss_filter"]
	if is_correct and str(current_challenge.get("id", "")) != "view_register_app" and not str(current_challenge.get("id", "")) in student_miniboss_ids and not _single_file_scaffold_is_preserved(submission, expected_answers, lang):
		is_correct = false
		var single_scaffold_id := str(current_challenge.get("id", ""))
		if _is_medium_shift_ticket(single_scaffold_id):
			custom_error = _get_medium_shift_validation_error(single_scaffold_id, submission)
		elif _is_hard_shift_ticket(single_scaffold_id):
			custom_error = _get_hard_shift_validation_error(single_scaffold_id, submission)
		elif _is_field_incident_ticket(single_scaffold_id):
			custom_error = _get_field_incident_validation_error(single_scaffold_id, submission)
		else:
			custom_error = _get_thesis_final_validation_error(submission) if single_scaffold_id.begins_with("thesis_p3_") else (_get_auth_validation_error(submission) if single_scaffold_id.begins_with("auth_") else (_get_token_validation_error(submission) if single_scaffold_id.begins_with("token_") else (_get_rest_validation_error(submission) if single_scaffold_id.begins_with("rest_") else "Keep the provided code structure and complete the requested sections.")))

	if is_correct:
		# ── Indentation Check ──
		var indentation_warning = _check_indentation_warning(submission, expected_answers)
		if indentation_warning != "":
			is_correct = false
			var indentation_challenge_id := str(current_challenge.get("id", ""))
			if _is_medium_shift_ticket(indentation_challenge_id) or _is_hard_shift_ticket(indentation_challenge_id) or _is_field_incident_ticket(indentation_challenge_id):
				custom_error = "%s: IndentationError: %s" % [str(current_challenge.get("file_name", "code editor")), indentation_warning]
			elif indentation_challenge_id.begins_with("thesis_p3_"):
				var affected_file := _active_file_name if not _active_file_name.is_empty() else str(current_challenge.get("file_name", "code editor"))
				custom_error = "%s: IndentationError: %s" % [affected_file, indentation_warning]
			else:
				custom_error = "IndentationError: " + indentation_warning

	if not is_correct and custom_error.is_empty():
		custom_error = _get_challenge_validation_error(submission)

	if is_correct:
		# ── Correct: lock everything and show results ──
		_record_guided_action("run_executed", "success")
		is_completed = true
		timer_running = false
		free_type_edit.editable = false
		code_edit.editable = false

		var correct_output = current_challenge.get("correct_output", "Success!")
		var challenge_id = current_challenge.get("id", "")
		terminal_output.text = "[color=#98c379]" + correct_output + "[/color]"
		if is_terminal and _terminal_history_rtl and is_instance_valid(_terminal_history_rtl):
			_terminal_history_rtl.append_text("[color=#98c379]" + correct_output + "[/color]\n")
			if _terminal_cmd_input and is_instance_valid(_terminal_cmd_input):
				_terminal_cmd_input.editable = false
				_terminal_cmd_input.text = ""
		if _get_output_type() == "browser":
			browser_preview.text = _get_browser_preview_content(challenge_id, correct_output)

		feedback_label.text = "✅ Correct! Your code works!"
		feedback_label.add_theme_color_override("font_color", Color("98c379"))
		feedback_label.visible = true
		run_button.disabled = true
		if correct_sfx.stream:
			correct_sfx.play()

		await get_tree().create_timer(2.0).timeout
		_show_results(true)
	else:
		_attempts += 1
		emit_signal("challenge_failed")
		var error_output = custom_error if custom_error != "" else current_challenge.get("error_output", "Error!")
		terminal_output.text = "[color=#e06c75]" + error_output + "[/color]"
		if is_terminal and _terminal_history_rtl and is_instance_valid(_terminal_history_rtl):
			_terminal_history_rtl.append_text("[color=#e06c75]" + error_output + "[/color]\n")
			if _terminal_cmd_input and is_instance_valid(_terminal_cmd_input):
				_terminal_cmd_input.editable = true
				_terminal_cmd_input.text = ""
				_terminal_cmd_input.call_deferred("grab_focus")
		var failure_challenge_id := str(current_challenge.get("id", ""))
		feedback_label.text = "Not quite — see the file or command feedback and active mission step." if failure_challenge_id == "office_gethub_101" or failure_challenge_id == "office_gethub_151" or failure_challenge_id == "office_gethub_152" or failure_challenge_id == "office_gethub_153" or _is_medium_shift_ticket(failure_challenge_id) or _is_hard_shift_ticket(failure_challenge_id) or _is_easy_shift_ticket(failure_challenge_id) or _is_field_incident_ticket(failure_challenge_id) or failure_challenge_id.begins_with("thesis_p3_") or failure_challenge_id.begins_with("markup_") or failure_challenge_id.begins_with("syntax_") or failure_challenge_id.begins_with("view_") or failure_challenge_id.begins_with("query_") or failure_challenge_id.begins_with("token_") or failure_challenge_id.begins_with("auth_") or failure_challenge_id.begins_with("rest_") or failure_challenge_id.begins_with("student_") else "❌ Not quite — check OverflowStack for hints!"

		# Also update browser preview for browser-type challenges
		if _get_output_type() == "browser":
			browser_preview.text = "[color=#cc3333]" + error_output + "[/color]"

		feedback_label.add_theme_color_override("font_color", Color("e06c75"))
		feedback_label.visible = true
		if wrong_sfx.stream:
			wrong_sfx.play()

		# Keep editor editable so they can fix and retry
		free_type_edit.editable = true
		code_edit.editable = true
		run_button.disabled = false

		# Show red squiggle linter
		linter_label.visible = true
		linter_label.bbcode_enabled = true
		if str(current_challenge.get("id", "")) == "office_gethub_101" or str(current_challenge.get("id", "")) == "office_gethub_151" or str(current_challenge.get("id", "")) == "office_gethub_152" or str(current_challenge.get("id", "")) == "office_gethub_153" or _is_medium_shift_ticket(str(current_challenge.get("id", ""))) or _is_hard_shift_ticket(str(current_challenge.get("id", ""))) or _is_easy_shift_ticket(str(current_challenge.get("id", ""))) or _is_field_incident_ticket(str(current_challenge.get("id", ""))) or str(current_challenge.get("id", "")).begins_with("thesis_p3_") or str(current_challenge.get("id", "")).begins_with("markup_") or str(current_challenge.get("id", "")).begins_with("syntax_") or str(current_challenge.get("id", "")).begins_with("view_") or str(current_challenge.get("id", "")).begins_with("query_") or str(current_challenge.get("id", "")).begins_with("token_") or str(current_challenge.get("id", "")).begins_with("auth_") or str(current_challenge.get("id", "")).begins_with("rest_") or str(current_challenge.get("id", "")).begins_with("student_"):
			linter_label.text = "[color=#e06c75]Check the requirement shown in the output[/color]"
		else:
			linter_label.text = "[color=#e06c75]~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~[/color] [color=#5c6370]syntax error[/color]"

func _get_challenge_validation_error(submission: Dictionary) -> String:
	var challenge_id := str(current_challenge.get("id", ""))
	if challenge_id == "office_gethub_101":
		return _get_office_ticket_101_validation_error(submission)
	if challenge_id == "office_gethub_151":
		return _get_office_ticket_151_validation_error(submission)
	if challenge_id == "office_gethub_152":
		return _get_office_ticket_152_validation_error(submission)
	if challenge_id == "office_gethub_153":
		return _get_office_ticket_153_validation_error(submission)
	if challenge_id == "view_urlpath":
		return _get_view_urlpath_validation_error(submission)
	if challenge_id == "view_template":
		return _get_view_template_validation_error(submission)
	if challenge_id == "dlc_mod_1":
		return _get_dlc_mod_1_validation_error(submission)
	if challenge_id == "dlc_mod_2":
		return _get_dlc_mod_2_validation_error(submission)
	if challenge_id == "dlc_mod_3":
		return _get_dlc_mod_3_validation_error(submission)
	if challenge_id == "dlc_mod_4":
		return _get_dlc_mod_4_validation_error(submission)
	if challenge_id == "dlc_mod_5":
		return _get_dlc_mod_5_validation_error(submission)
	if _is_medium_shift_ticket(challenge_id):
		return _get_medium_shift_validation_error(challenge_id, submission)
	if _is_hard_shift_ticket(challenge_id):
		return _get_hard_shift_validation_error(challenge_id, submission)
	if _is_field_incident_ticket(challenge_id):
		return _get_field_incident_validation_error(challenge_id, submission)
	if _is_easy_shift_ticket(challenge_id):
		return _get_easy_shift_validation_error(challenge_id, submission)
	if challenge_id.begins_with("thesis_p1_"):
		return _get_thesis_setup_validation_error(submission)
	if challenge_id.begins_with("thesis_p3_"):
		return _get_thesis_final_validation_error(submission)
	if challenge_id in ["markup_miniboss_meta", "syntax_miniboss_init", "view_miniboss_request", "query_miniboss_filter", "token_miniboss_csrf", "auth_miniboss_login", "rest_miniboss_serializer"]:
		return _get_student_miniboss_validation_error(submission)
	if challenge_id.begins_with("markup_"):
		return _get_markup_validation_error(submission)
	if challenge_id.begins_with("syntax_"):
		return _get_syntax_validation_error(submission)
	if challenge_id.begins_with("view_"):
		return _get_view_validation_error(submission)
	if challenge_id.begins_with("query_"):
		return _get_query_validation_error(submission)
	if challenge_id.begins_with("token_"):
		return _get_token_validation_error(submission)
	if challenge_id.begins_with("auth_"):
		return _get_auth_validation_error(submission)
	if challenge_id.begins_with("rest_"):
		return _get_rest_validation_error(submission)
	return ""


func _office_ticket_101_submission_is_valid(submission: Dictionary) -> bool:
	var submitted_files: Dictionary = submission.get("all_files", {})
	var source := str(submitted_files.get("responsive.css", submission.get("full_text", "")))
	return _office_ticket_101_css_error(source).is_empty()


func _office_ticket_101_css_error(source: String) -> String:
	var clean_source := _strip_code_comments(source, "css")
	var rule_match := _markup_regex_capture("(?is)\\A\\s*\\.portal-cards\\s*\\{([^{}]*)\\}\\s*\\Z", clean_source, 1)
	if rule_match.is_empty():
		return "responsive.css: Keep one complete .portal-cards rule as the entire file."
	var declarations: Dictionary = {}
	for raw_declaration in rule_match.split(";"):
		var declaration := str(raw_declaration).strip_edges()
		if declaration.is_empty():
			continue
		var colon_index := declaration.find(":")
		if colon_index <= 0:
			return "responsive.css: Write each .portal-cards setting as a valid property: value declaration."
		var property := declaration.substr(0, colon_index).strip_edges().to_lower()
		var value := declaration.substr(colon_index + 1).strip_edges().to_lower()
		if declarations.has(property):
			return "responsive.css: Define each layout property only once in .portal-cards."
		declarations[property] = value
	if declarations.get("display", "") != "flex":
		return "responsive.css: Preserve display: flex so the desktop cards remain in a flex row."
	if declarations.get("gap", "") != "12px":
		return "responsive.css: Preserve the supplied 12px gap between cards."
	if declarations.get("flex-wrap", "") != "wrap":
		return "responsive.css: Add flex-wrap: wrap inside the existing .portal-cards rule."
	if declarations.size() != 3:
		return "responsive.css: Keep this targeted file to the existing display and gap settings plus the wrapping setting."
	return ""


func _office_ticket_151_submission_is_valid(submission: Dictionary) -> bool:
	return _get_office_ticket_151_validation_error(submission).is_empty()


func _get_office_ticket_151_validation_error(submission: Dictionary) -> String:
	var submitted_files: Dictionary = submission.get("all_files", {})
	var source := _strip_code_comments(str(submitted_files.get("views.py", submission.get("full_text", ""))), "python")
	var lines: Array[String] = []
	for raw_line in source.split("\n"):
		var line := str(raw_line)
		if not line.strip_edges().is_empty():
			lines.append(line)
	if lines.size() != 2:
		return "views.py: Keep the complete file to get_classroom_students() and its single queryset return; remove extra executable statements."
	if lines[0] != lines[0].strip_edges(true, false):
		return "views.py: Define get_classroom_students() at the top level without leading indentation."
	if not _markup_regex_matches("^def\\s+get_classroom_students\\s*\\(\\s*classroom\\s*,?\\s*\\)\\s*:$", lines[0].strip_edges()):
		return "views.py: Define get_classroom_students(classroom) with the classroom parameter."
	var body_indent := lines[1].substr(0, lines[1].length() - lines[1].strip_edges(true, false).length())
	if body_indent.is_empty() or (body_indent.contains(" ") and body_indent.contains("\t")):
		return "views.py: Indent the queryset return inside get_classroom_students() with a consistent indentation style."
	if not _markup_regex_matches("^return\\s+Student\\.objects\\.filter\\s*\\(\\s*profile__classroom\\s*=\\s*classroom\\s*,?\\s*\\)\\s*;?$", lines[1].strip_edges()):
		if _markup_regex_matches("Student\\.objects\\.filter\\s*\\(\\s*classroom\\s*=", lines[1]):
			return "views.py: Student has no direct classroom field here. Follow the relationship to StudentProfile in the queryset filter."
		if not _markup_regex_matches("return\\s+Student\\.objects\\.filter", lines[1]):
			return "views.py: Return the filtered Student queryset from inside get_classroom_students()."
		return "views.py: Filter through profile__classroom=classroom and return that queryset."
	return ""


func _office_ticket_152_view_body(source: String) -> String:
	var clean_source := _strip_code_comments(source, "python")
	var lines := clean_source.split("\n")
	var signature := RegEx.new()
	if signature.compile("^def\\s+classroom_roster\\s*\\(\\s*request\\s*,\\s*classroom_id\\s*,?\\s*\\)\\s*:") != OK:
		return ""
	var function_line := -1
	for index in range(lines.size()):
		if signature.search(str(lines[index])) != null:
			function_line = index
			break
	if function_line < 0:
		return ""
	var body := ""
	for index in range(function_line + 1, lines.size()):
		var line := str(lines[index])
		if line.strip_edges().is_empty():
			continue
		if _python_indent_width(line) == 0:
			break
		body += line + "\n"
	return body


func _office_ticket_152_guided_step_is_satisfied(step_id: String, source: String) -> bool:
	var body := _office_ticket_152_view_body(source)
	if body.is_empty():
		return false
	if step_id == "endpoint":
		var queryset_ready := _markup_regex_matches("(?m)^[ \\t]+(?:students|queryset)\\s*=\\s*Student\\.objects\\.filter\\s*\\(\\s*profile__classroom\\s*=\\s*classroom\\s*,?\\s*\\)", body)
		var serializer_configured := _markup_regex_matches("StudentRosterSerializer\\s*\\(\\s*(?:students|queryset)\\s*,\\s*many\\s*=\\s*True\\s*,?\\s*\\)", body)
		var response_returned := _markup_regex_matches("(?m)^[ \\t]+return\\s+Response\\s*\\(\\s*serializer\\.data\\s*\\)", body)
		return queryset_ready and serializer_configured and response_returned
	return false


func _office_ticket_152_import_present(source: String, module_path: String, symbol: String) -> bool:
	var pattern := "(?m)^from\\s+" + module_path.replace(".", "\\.") + "\\s+import\\s+[^\\n]*\\b" + symbol + "\\b"
	return _markup_regex_matches(pattern, source)


func _normalize_python_submission_structure(source: String) -> String:
	var clean_source := _strip_code_comments(source, "python")
	var code_lines: Array[String] = []
	var line_widths: Array[int] = []
	var indent_widths: Array[int] = []
	for raw_line in clean_source.replace("\r", "").split("\n"):
		var line := str(raw_line)
		if line.strip_edges().is_empty():
			continue
		var indent_text := line.substr(0, line.length() - line.strip_edges(true, false).length())
		if indent_text.contains(" ") and indent_text.contains("\t"):
			return "__INVALID_MIXED_INDENT__"
		var indent_width := _python_indent_width(line)
		code_lines.append(line.strip_edges().replace(" ", "").replace("\t", "").replace("\"", "'"))
		line_widths.append(indent_width)
		if not indent_widths.has(indent_width):
			indent_widths.append(indent_width)
	indent_widths.sort()
	var normalized_lines: Array[String] = []
	for index in range(code_lines.size()):
		normalized_lines.append("%d:%s" % [indent_widths.find(line_widths[index]), code_lines[index]])
	return "\n".join(normalized_lines)


func _office_ticket_152_complete_file_error(submission: Dictionary) -> String:
	var files: Dictionary = submission.get("all_files", {})
	var expected_files: Dictionary = current_challenge.get("files", {})
	var expected_views: Dictionary = current_challenge.get("expected_answers", {})
	for filename in ["models.py", "serializers.py", "views.py"]:
		if not files.has(filename):
			return "%s: This challenge file is missing from the submission." % filename
		var source := str(files.get(filename, ""))
		if source.strip_edges().is_empty():
			return "%s: Submit the complete file before running the endpoint check." % filename
		if filename in ["models.py", "serializers.py"]:
			if not expected_files.has(filename) or _normalize_python_submission_structure(source) != _normalize_python_submission_structure(str(expected_files.get(filename, ""))):
				return "%s: Keep the supplied reference file's complete model/serializer structure intact." % filename
		elif not (expected_views is Dictionary) or not expected_views.has(filename):
			return "views.py: The challenge's complete endpoint answer is not configured."
		else:
			var matches_expected_view := false
			var view_answers: Variant = expected_views[filename]
			if view_answers is Array or view_answers is PackedStringArray:
				for answer in view_answers:
					if _normalize_python_submission_structure(source) == _normalize_python_submission_structure(str(answer)):
						matches_expected_view = true
						break
			else:
				matches_expected_view = _normalize_python_submission_structure(source) == _normalize_python_submission_structure(str(view_answers))
			if not matches_expected_view:
				return "views.py: Keep the complete imported, decorated classroom_roster endpoint and one of its accepted full-file queryset forms."
	for filename in files.keys():
		if not str(filename) in ["models.py", "serializers.py", "views.py"] and not str(files[filename]).strip_edges().is_empty():
			return "%s: This exercise uses only models.py, serializers.py, and views.py." % str(filename)
	return ""


func _office_ticket_152_submission_is_valid(submission: Dictionary) -> bool:
	if _office_ticket_152_complete_file_error(submission).is_empty():
		return true
	var files: Dictionary = submission.get("all_files", {})
	var models := _strip_code_comments(str(files.get("models.py", "")), "python")
	var serializers := _strip_code_comments(str(files.get("serializers.py", "")), "python")
	var views := _strip_code_comments(str(files.get("views.py", submission.get("full_text", ""))), "python")
	if models.is_empty() or serializers.is_empty() or views.is_empty():
		return false
	if not _markup_regex_matches("(?m)^class\\s+Classroom\\s*\\(\\s*models\\.Model\\s*\\)\\s*:", models):
		return false
	if not _markup_regex_matches("(?m)^class\\s+Student\\s*\\(\\s*models\\.Model\\s*\\)\\s*:", models):
		return false
	if not _markup_regex_matches("(?m)^class\\s+StudentProfile\\s*\\(\\s*models\\.Model\\s*\\)\\s*:", models):
		return false
	if not _markup_regex_matches("(?m)^from\\s+django\\.db\\s+import\\s+[^\\n]*\\bmodels\\b", models):
		return false
	if not _markup_regex_matches("student\\s*=\\s*models\\.OneToOneField\\s*\\(\\s*Student\\s*,[^\\n]*related_name\\s*=\\s*['\"]profile['\"]", models):
		return false
	if not _markup_regex_matches("classroom\\s*=\\s*models\\.ForeignKey\\s*\\(\\s*Classroom\\b", models):
		return false
	if not _markup_regex_matches("(?m)^class\\s+StudentRosterSerializer\\s*\\(\\s*serializers\\.ModelSerializer\\s*\\)\\s*:", serializers):
		return false
	if not _markup_regex_matches("(?m)^from\\s+rest_framework\\s+import\\s+[^\\n]*\\bserializers\\b", serializers):
		return false
	if not _markup_regex_matches("(?m)^from\\s+\\.models\\s+import\\s+[^\\n]*\\bStudent\\b", serializers):
		return false
	if not _markup_regex_matches("classroom_name\\s*=\\s*serializers\\.CharField\\s*\\(\\s*source\\s*=\\s*['\"]profile\\.classroom\\.name['\"]", serializers):
		return false
	if not _markup_regex_matches("(?m)^\\s*model\\s*=\\s*Student\\s*$", serializers):
		return false
	if not _markup_regex_matches("(?s)class\\s+Meta\\s*:[\\s\\S]*?model\\s*=\\s*Student", serializers):
		return false
	if not _markup_regex_matches("(?m)^\\s*fields\\s*=\\s*\\[\\s*['\"]id['\"]\\s*,\\s*['\"]full_name['\"]\\s*,\\s*['\"]classroom_name['\"]\\s*\\]", serializers):
		return false
	if not _office_ticket_152_import_present(views, "rest_framework.decorators", "api_view"):
		return false
	if not _office_ticket_152_import_present(views, "rest_framework.response", "Response"):
		return false
	if not _office_ticket_152_import_present(views, ".models", "Classroom") or not _office_ticket_152_import_present(views, ".models", "Student"):
		return false
	if not _office_ticket_152_import_present(views, ".serializers", "StudentRosterSerializer"):
		return false
	if not _markup_regex_matches("(?m)^@api_view\\s*\\(\\s*\\[\\s*['\"]GET['\"]\\s*,?\\s*\\]\\s*\\)\\s*$", views):
		return false
	if _office_ticket_152_view_body(views).is_empty():
		return false
	var body := _office_ticket_152_view_body(views)
	if not _markup_regex_matches("(?m)^[ \\t]+classroom\\s*=\\s*Classroom\\.objects\\.get\\s*\\(\\s*id\\s*=\\s*classroom_id\\s*,?\\s*\\)", body):
		return false
	if not _markup_regex_matches("(?m)^[ \\t]+(?:students|queryset)\\s*=\\s*Student\\.objects\\.filter\\s*\\(\\s*profile__classroom\\s*=\\s*classroom\\s*,?\\s*\\)", body):
		return false
	if not _markup_regex_matches("StudentRosterSerializer\\s*\\(\\s*(?:students|queryset)\\s*,\\s*many\\s*=\\s*True\\s*,?\\s*\\)", body):
		return false
	return _office_ticket_152_complete_file_error(submission).is_empty() and _markup_regex_matches("(?m)^[ \\t]+return\\s+Response\\s*\\(\\s*serializer\\.data\\s*\\)", body)


func _get_office_ticket_152_validation_error(submission: Dictionary) -> String:
	var complete_file_error := _office_ticket_152_complete_file_error(submission)
	if complete_file_error.is_empty():
		return ""
	var files: Dictionary = submission.get("all_files", {})
	var models := _strip_code_comments(str(files.get("models.py", "")), "python")
	var serializers := _strip_code_comments(str(files.get("serializers.py", "")), "python")
	var views := _strip_code_comments(str(files.get("views.py", submission.get("full_text", ""))), "python")
	if models.is_empty():
		return "models.py: Keep the supplied Classroom, Student, and StudentProfile reference models available."
	if not _markup_regex_matches("(?m)^class\\s+Classroom\\s*\\(\\s*models\\.Model\\s*\\)\\s*:", models) or not _markup_regex_matches("(?m)^class\\s+Student\\s*\\(\\s*models\\.Model\\s*\\)\\s*:", models):
		return "models.py: Keep the supplied Classroom and Student reference models available."
	if not _markup_regex_matches("(?m)^class\\s+StudentProfile\\s*\\(\\s*models\\.Model\\s*\\)\\s*:", models):
		return "models.py: Keep StudentProfile available; it owns the classroom relationship used by this endpoint."
	if not _markup_regex_matches("(?m)^from\\s+django\\.db\\s+import\\s+[^\\n]*\\bmodels\\b", models):
		return "models.py: Keep Django's models import for the supplied reference models."
	if not _markup_regex_matches("student\\s*=\\s*models\\.OneToOneField\\s*\\(\\s*Student\\s*,[^\\n]*related_name\\s*=\\s*['\"]profile['\"]", models):
		return "models.py: Preserve the StudentProfile link that exposes the student's profile relationship."
	if not _markup_regex_matches("classroom\\s*=\\s*models\\.ForeignKey\\s*\\(\\s*Classroom\\b", models):
		return "models.py: Preserve StudentProfile's Classroom relationship used by this roster."
	if serializers.is_empty():
		return "serializers.py: Keep the supplied StudentRosterSerializer reference available."
	if not _markup_regex_matches("(?m)^class\\s+StudentRosterSerializer\\s*\\(\\s*serializers\\.ModelSerializer\\s*\\)\\s*:", serializers):
		return "serializers.py: Preserve the StudentRosterSerializer class used by the endpoint."
	if not _markup_regex_matches("(?m)^from\\s+rest_framework\\s+import\\s+[^\\n]*\\bserializers\\b", serializers):
		return "serializers.py: Keep the DRF serializers import used by StudentRosterSerializer."
	if not _markup_regex_matches("(?m)^from\\s+\\.models\\s+import\\s+[^\\n]*\\bStudent\\b", serializers):
		return "serializers.py: Keep the Student model import used by the roster serializer."
	if not _markup_regex_matches("classroom_name\\s*=\\s*serializers\\.CharField\\s*\\(\\s*source\\s*=\\s*['\"]profile\\.classroom\\.name['\"]", serializers):
		return "serializers.py: Preserve the read-only classroom_name field derived from the student's profile."
	if not _markup_regex_matches("(?s)class\\s+Meta\\s*:[\\s\\S]*?model\\s*=\\s*Student", serializers):
		return "serializers.py: Set Student as the model for the roster serializer."
	if not _markup_regex_matches("(?m)^\\s*fields\\s*=\\s*\\[\\s*['\"]id['\"]\\s*,\\s*['\"]full_name['\"]\\s*,\\s*['\"]classroom_name['\"]\\s*\\]", serializers):
		return "serializers.py: Keep the id, full_name, and classroom_name fields in the roster output."
	if not _office_ticket_152_import_present(views, "rest_framework.decorators", "api_view"):
		return "views.py: Import the DRF decorator used to expose this endpoint as a GET API view."
	if not _office_ticket_152_import_present(views, "rest_framework.response", "Response"):
		return "views.py: Import DRF's Response class for the endpoint result."
	if not _office_ticket_152_import_present(views, ".models", "Classroom") or not _office_ticket_152_import_present(views, ".models", "Student"):
		return "views.py: Import Classroom and Student from the local models module."
	if not _office_ticket_152_import_present(views, ".serializers", "StudentRosterSerializer"):
		return "views.py: Import StudentRosterSerializer from the local serializers module."
	if not _markup_regex_matches("(?m)^@api_view\\s*\\(\\s*\\[\\s*['\"]GET['\"]\\s*,?\\s*\\]\\s*\\)\\s*$", views):
		return "views.py: Mark classroom_roster as a GET endpoint with the DRF API-view decorator."
	var body := _office_ticket_152_view_body(views)
	if body.is_empty():
		return "views.py: Define classroom_roster(request, classroom_id) beneath the endpoint decorator."
	if not _markup_regex_matches("(?m)^[ \\t]+classroom\\s*=\\s*Classroom\\.objects\\.get\\s*\\(\\s*id\\s*=\\s*classroom_id\\s*,?\\s*\\)", body):
		return "views.py: Look up the requested Classroom by classroom_id inside the endpoint."
	if not _markup_regex_matches("(?m)^[ \\t]+(?:students|queryset)\\s*=\\s*Student\\.objects\\.filter\\s*\\(\\s*profile__classroom\\s*=\\s*classroom\\s*,?\\s*\\)", body):
		if _markup_regex_matches("Student\\.objects\\.filter\\s*\\(\\s*classroom\\s*=", body):
			return "views.py: Student has no direct classroom field. Follow profile to classroom in the queryset filter."
		return "views.py: Build a Student queryset that filters through the profile-to-classroom relationship."
	if not _markup_regex_matches("StudentRosterSerializer\\s*\\(\\s*(?:students|queryset)\\s*,\\s*many\\s*=\\s*True\\s*,?\\s*\\)", body):
		return "views.py: Configure StudentRosterSerializer for the queryset as a collection using many=True."
	if not _markup_regex_matches("(?m)^[ \\t]+return\\s+Response\\s*\\(\\s*serializer\\.data\\s*\\)", body):
		return "views.py: Return serializer.data in a DRF Response from classroom_roster."
	return complete_file_error


func _office_ticket_153_function_body(source: String) -> String:
	var clean_source := _strip_code_comments(source, "python")
	var lines := clean_source.split("\n")
	var class_pattern := RegEx.new()
	if class_pattern.compile("^class\\s+ProgressResponseSerializer\\s*\\(\\s*serializers\\.Serializer\\s*\\)\\s*:") != OK:
		return ""
	var class_line := -1
	var class_indent := -1
	var class_member_indent := -1
	for index in range(lines.size()):
		if class_pattern.search(str(lines[index])) != null:
			class_line = index
			class_indent = _python_indent_width(str(lines[index]))
			break
	if class_line < 0:
		return ""
	var method_pattern := RegEx.new()
	if method_pattern.compile("^[ \\t]+def\\s+validate_progress_percentage\\s*\\(\\s*self\\s*,\\s*value\\s*,?\\s*\\)\\s*:") != OK:
		return ""
	for index in range(class_line + 1, lines.size()):
		var candidate := str(lines[index])
		if candidate.strip_edges().is_empty():
			continue
		if _python_indent_width(candidate) <= class_indent:
			break
		if _markup_regex_matches("^progress_percentage\\s*=\\s*serializers\\.IntegerField\\s*\\(", candidate.strip_edges()):
			class_member_indent = _python_indent_width(candidate)
			break
	if class_member_indent <= class_indent:
		return ""
	var method_line := -1
	var method_indent := -1
	for index in range(class_line + 1, lines.size()):
		var candidate := str(lines[index])
		if not candidate.strip_edges().is_empty() and _python_indent_width(candidate) <= class_indent:
			break
		var matched := method_pattern.search(candidate)
		if matched != null and _python_indent_width(candidate) == class_member_indent:
			method_line = index
			method_indent = _python_indent_width(candidate)
			break
	if method_line < 0:
		return ""
	var body := ""
	var has_indented_statement := false
	for index in range(method_line + 1, lines.size()):
		var line := str(lines[index])
		if line.strip_edges().is_empty():
			continue
		var indent := _python_indent_width(line)
		if indent <= method_indent:
			break
		has_indented_statement = true
		body += line + "\n"
	return body if has_indented_statement else ""


func _office_ticket_153_condition_is_valid(line: String) -> bool:
	var condition := line.strip_edges()
	var valid_range := RegEx.new()
	if valid_range.compile("^if\\s+(?:not\\s*\\(?\\s*0\\s*<=\\s*value\\s*<=\\s*100\\s*\\)?|value\\s*<\\s*0\\s+or\\s+value\\s*>\\s*100|value\\s*>\\s*100\\s+or\\s+value\\s*<\\s*0)\\s*:") != OK:
		return false
	return valid_range.search(condition) != null


func _office_ticket_153_guard_has_raise(body: String) -> bool:
	var lines := body.split("\n")
	for index in range(lines.size()):
		var guard_line := str(lines[index])
		if not _office_ticket_153_condition_is_valid(guard_line):
			continue
		var guard_indent := _python_indent_width(guard_line)
		for nested_index in range(index + 1, lines.size()):
			var nested_line := str(lines[nested_index])
			if nested_line.strip_edges().is_empty():
				continue
			var nested_indent := _python_indent_width(nested_line)
			if nested_indent <= guard_indent:
				break
			if _markup_regex_matches("^raise\\s+serializers\\.ValidationError\\s*\\(", nested_line.strip_edges()):
				return true
	return false


func _office_ticket_153_return_is_after_guard(body: String) -> bool:
	var lines := body.split("\n")
	var guard_index := -1
	var guard_indent := -1
	for index in range(lines.size()):
		var line := str(lines[index])
		if _office_ticket_153_condition_is_valid(line):
			guard_index = index
			guard_indent = _python_indent_width(line)
			break
	if guard_index < 0:
		return false
	for index in range(guard_index + 1, lines.size()):
		var line := str(lines[index])
		if _markup_regex_matches("^return\\s+value\\s*$", line.strip_edges()):
			var indent := _python_indent_width(line)
			return indent > 0 and indent <= guard_indent
	return false


func _office_ticket_153_guided_step_is_satisfied(step_id: String, source: String) -> bool:
	var body := _office_ticket_153_function_body(source)
	if body.is_empty():
		return false
	if step_id == "guard":
		for line in body.split("\n"):
			if _office_ticket_153_condition_is_valid(str(line)):
				return true
		return false
	if step_id == "validate":
		return _office_ticket_153_guard_has_raise(body) and _office_ticket_153_return_is_after_guard(body)
	return false


func _office_ticket_153_submission_is_valid(submission: Dictionary) -> bool:
	if _office_ticket_153_complete_file_error(submission).is_empty():
		return true
	var files: Dictionary = submission.get("all_files", {})
	var source := str(files.get("serializers.py", submission.get("full_text", "")))
	if source.strip_edges().is_empty():
		return false
	if not _markup_regex_matches("(?m)^class\\s+ProgressResponseSerializer\\s*\\(\\s*serializers\\.Serializer\\s*\\)\\s*:", source):
		return false
	if not _markup_regex_matches("(?m)^\\s*progress_percentage\\s*=\\s*serializers\\.IntegerField\\s*\\(\\s*\\)", source):
		return false
	var body := _office_ticket_153_function_body(source)
	if body.is_empty() or not _office_ticket_153_guard_has_raise(body) or not _office_ticket_153_return_is_after_guard(body):
		return false
	return _markup_regex_matches("(?m)^from\\s+rest_framework\\s+import\\s+[^\\n]*\\bserializers\\b", source) and _office_ticket_153_complete_file_error(submission).is_empty()


func _office_ticket_153_complete_file_error(submission: Dictionary) -> String:
	var files: Dictionary = submission.get("all_files", {})
	if not files.has("serializers.py"):
		return "serializers.py: This challenge file is missing from the submission."
	var source := str(files.get("serializers.py", ""))
	if source.strip_edges().is_empty():
		return "serializers.py: Submit the complete ProgressResponseSerializer file."
	var complete_solution := str(current_challenge.get("solution_code", ""))
	if complete_solution.is_empty():
		return "serializers.py: The complete Encrypted Drive solution is not configured."
	var accepted_solutions: Array[String] = [complete_solution]
	var range_condition := "if not (0 <= value <= 100):"
	accepted_solutions.append(complete_solution.replace(range_condition, "if value < 0 or value > 100:"))
	accepted_solutions.append(complete_solution.replace(range_condition, "if value > 100 or value < 0:"))
	var submitted_structure := _normalize_python_submission_structure(source)
	for accepted_solution in accepted_solutions:
		if submitted_structure == _normalize_python_submission_structure(accepted_solution):
			return ""
	return "serializers.py: Keep the complete serializer file and its existing fields; reject out-of-range values with ValidationError, then return valid values."


func _get_office_ticket_153_validation_error(submission: Dictionary) -> String:
	var complete_file_error := _office_ticket_153_complete_file_error(submission)
	if complete_file_error.is_empty():
		return ""
	var files: Dictionary = submission.get("all_files", {})
	var source := _strip_code_comments(str(files.get("serializers.py", submission.get("full_text", ""))), "python")
	if source.is_empty():
		return "serializers.py: Keep the supplied ProgressResponseSerializer and its field definitions."
	if not _markup_regex_matches("(?m)^from\\s+rest_framework\\s+import\\s+[^\\n]*\\bserializers\\b", source):
		return "serializers.py: Keep the DRF serializers import used by this class and its validation error."
	if not _markup_regex_matches("(?m)^class\\s+ProgressResponseSerializer\\s*\\(\\s*serializers\\.Serializer\\s*\\)\\s*:", source):
		return "serializers.py: Preserve ProgressResponseSerializer as a DRF Serializer."
	if not _markup_regex_matches("(?m)^\\s*progress_percentage\\s*=\\s*serializers\\.IntegerField\\s*\\(\\s*\\)", source):
		return "serializers.py: Keep progress_percentage as an IntegerField on ProgressResponseSerializer."
	var body := _office_ticket_153_function_body(source)
	if body.is_empty():
		return "serializers.py: Define validate_progress_percentage(self, value) as a method inside ProgressResponseSerializer."
	var has_condition := false
	for line in body.split("\n"):
		if _office_ticket_153_condition_is_valid(str(line)):
			has_condition = true
			break
	if not has_condition:
		return "serializers.py: Check the inclusive 0–100 range in the field validator."
	if not _office_ticket_153_guard_has_raise(body):
		return "serializers.py: Raise serializers.ValidationError inside the out-of-range branch."
	if not _office_ticket_153_return_is_after_guard(body):
		return "serializers.py: Return value from the method level after the rejection branch."
	return complete_file_error


func _dlc_significant_python_lines(source: String) -> Array[String]:
	var result: Array[String] = []
	for raw_line in source.split("\n"):
		var line := str(raw_line)
		if not line.strip_edges().is_empty():
			result.append(line)
	return result


func _dlc_mod_3_source(submission: Dictionary) -> String:
	var submitted_files: Dictionary = submission.get("all_files", {})
	return _strip_code_comments(str(submitted_files.get("permissions.py", submission.get("full_text", ""))), "python")


func _dlc_mod_3_method_body(source: String) -> String:
	return _hard_shift_method_body(source, "IsRecordOwner", "has_object_permission")


func _dlc_mod_3_method_signature_is_valid(source: String) -> bool:
	return _markup_regex_matches("(?m)^[ \\t]+def\\s+has_object_permission\\s*\\(\\s*self\\s*,\\s*request\\s*,\\s*view\\s*,\\s*obj\\s*\\)\\s*:", source)


func _dlc_mod_3_return_is_valid(source: String) -> bool:
	var body := _dlc_mod_3_method_body(source)
	if body.is_empty():
		return false
	var minimum_body_indent := -1
	for raw_line in body.split("\n"):
		var line := str(raw_line)
		if line.strip_edges().is_empty():
			continue
		var indent := _python_indent_width(line)
		if minimum_body_indent < 0 or indent < minimum_body_indent:
			minimum_body_indent = indent
		if indent == minimum_body_indent and _markup_regex_matches("^\\s*return\\s+\\(?\\s*obj\\.owner\\s*==\\s*request\\.user\\s*\\)?\\s*$", line):
			return true
	return false


func _dlc_mod_3_submission_is_valid(submission: Dictionary) -> bool:
	var source := _dlc_mod_3_source(submission)
	var lines := _dlc_significant_python_lines(source)
	if lines.size() != 4 or lines[0].strip_edges() != "from rest_framework.permissions import BasePermission":
		return false
	if not _markup_regex_matches("^class\\s+IsRecordOwner\\s*\\(\\s*BasePermission\\s*\\)\\s*:$", lines[1].strip_edges()):
		return false
	if _python_visual_indent_width(lines[1]) != 0 or _python_visual_indent_width(lines[2]) <= 0 or _python_visual_indent_width(lines[3]) <= _python_visual_indent_width(lines[2]):
		return false
	if not _dlc_mod_3_method_signature_is_valid(source):
		return false
	return _markup_regex_matches("^return\\s+\\(?\\s*obj\\.owner\\s*==\\s*request\\.user\\s*\\)?$", lines[3].strip_edges())


func _dlc_mod_3_guided_step_is_satisfied(step_id: String, source: String) -> bool:
	var clean_source := _strip_code_comments(source, "python")
	match step_id:
		"owner_permission_class":
			return _markup_regex_matches("(?m)^from\\s+rest_framework\\.permissions\\s+import\\s+[^\\n]*\\bBasePermission\\b", clean_source) and _markup_regex_matches("(?m)^class\\s+IsRecordOwner\\s*\\(\\s*BasePermission\\s*\\)\\s*:", clean_source)
		"object_permission_method":
			return _dlc_mod_3_method_signature_is_valid(clean_source) and not _dlc_mod_3_method_body(clean_source).is_empty()
		"owner_comparison":
			var body := _dlc_mod_3_method_body(clean_source)
			return body.contains("obj.owner") and body.contains("request.user")
		"permission_return":
			return _dlc_mod_3_submission_is_valid({"full_text": clean_source})
	return false


func _get_dlc_mod_3_validation_error(submission: Dictionary) -> String:
	var source := _dlc_mod_3_source(submission)
	if not _markup_regex_matches("(?m)^from\\s+rest_framework\\.permissions\\s+import\\s+[^\\n]*\\bBasePermission\\b", source):
		return "permissions.py: Keep the BasePermission import from DRF."
	if not _markup_regex_matches("(?m)^class\\s+IsRecordOwner\\s*\\(\\s*BasePermission\\s*\\)\\s*:", source):
		return "permissions.py: Keep IsRecordOwner as a BasePermission subclass."
	if _dlc_mod_3_method_body(source).is_empty():
		return "permissions.py: Define has_object_permission() inside IsRecordOwner."
	if not _dlc_mod_3_method_signature_is_valid(source):
		return "permissions.py: Use has_object_permission(self, request, view, obj) for the object-level hook."
	var body := _dlc_mod_3_method_body(source)
	if not body.contains("obj.owner") or not body.contains("request.user"):
		return "permissions.py: Compare the record's owner with the user making the request."
	return "permissions.py: Return the ownership comparison directly from has_object_permission() at method-body indentation."


func _dlc_mod_5_source(submission: Dictionary) -> String:
	var submitted_files: Dictionary = submission.get("all_files", {})
	return _strip_code_comments(str(submitted_files.get("settings.py", submission.get("full_text", ""))), "python")


func _dlc_mod_5_setting_is_valid(source: String) -> bool:
	var lines := _dlc_significant_python_lines(source)
	if lines.size() != 2 or lines[0].strip_edges() != "import os":
		return false
	var assignment_pattern := "^SECRET_KEY\\s*=\\s*os\\.environ\\.get\\s*\\(\\s*(?:'DJANGO_SECRET_KEY'|\\\"DJANGO_SECRET_KEY\\\")\\s*\\)\\s*$"
	return _python_visual_indent_width(lines[0]) == 0 and _python_visual_indent_width(lines[1]) == 0 and _markup_regex_matches(assignment_pattern, lines[1].strip_edges())


func _dlc_mod_5_submission_is_valid(submission: Dictionary) -> bool:
	return _dlc_mod_5_setting_is_valid(_dlc_mod_5_source(submission))


func _dlc_mod_5_guided_step_is_satisfied(step_id: String, source: String) -> bool:
	var clean_source := _strip_code_comments(source, "python")
	match step_id:
		"os_import":
			return _markup_regex_matches("(?m)^import\\s+os\\s*$", clean_source)
		"secret_setting":
			return _markup_regex_matches("(?m)^SECRET_KEY\\s*=\\s*\\S", clean_source)
		"environment_variable":
			return _dlc_mod_5_setting_is_valid(clean_source)
	return false


func _get_dlc_mod_5_validation_error(submission: Dictionary) -> String:
	var source := _dlc_mod_5_source(submission)
	if not _markup_regex_matches("(?m)^import\\s+os\\s*$", source):
		return "settings.py: Keep the top-level import os statement for environment access."
	if not _markup_regex_matches("(?m)^SECRET_KEY\\s*=\\s*\\S", source):
		return "settings.py: Assign a value to the top-level SECRET_KEY setting."
	return "settings.py: Set SECRET_KEY from os.environ.get('DJANGO_SECRET_KEY') and remove any duplicate SECRET_KEY assignment."


func _dlc_mod_4_source(submission: Dictionary) -> String:
	var submitted_files: Dictionary = submission.get("all_files", {})
	return _strip_code_comments(str(submitted_files.get("services.py", submission.get("full_text", ""))), "python")


func _dlc_mod_4_function_body(source: String) -> String:
	return _easy_shift_function_body(source, "award_bonus")


func _dlc_mod_4_atomic_scope_is_valid(source: String) -> bool:
	var body := _dlc_mod_4_function_body(source)
	if body.is_empty():
		return false
	var lines := body.split("\n")
	var atomic_index := -1
	var atomic_indent := -1
	for index in range(lines.size()):
		var line := str(lines[index])
		if _markup_regex_matches("^\\s*with\\s+transaction\\.atomic\\s*\\(\\s*\\)\\s*:", line):
			atomic_index = index
			atomic_indent = _python_indent_width(line)
			break
	if atomic_index < 0:
		return false
	var debit_index := -1
	var credit_index := -1
	for index in range(atomic_index + 1, lines.size()):
		var line := str(lines[index])
		if line.strip_edges().is_empty():
			continue
		var indent := _python_indent_width(line)
		if indent <= atomic_indent:
			break
		if debit_index < 0 and _markup_regex_matches("^\\s*pool\\.balance\\s*-=\\s*amount\\s*$", line):
			debit_index = index
		elif debit_index >= 0 and _markup_regex_matches("^\\s*dev\\.credits\\s*\\+=\\s*amount\\s*$", line):
			credit_index = index
	return debit_index >= 0 and credit_index > debit_index


func _dlc_mod_4_submission_is_valid(submission: Dictionary) -> bool:
	var source := _dlc_mod_4_source(submission)
	var lines := _dlc_significant_python_lines(source)
	if lines.size() != 5 or lines[0].strip_edges() != "from django.db import transaction":
		return false
	if not _markup_regex_matches("^def\\s+award_bonus\\s*\\(\\s*dev\\s*,\\s*pool\\s*,\\s*amount\\s*\\)\\s*:$", lines[1].strip_edges()):
		return false
	if not _markup_regex_matches("^with\\s+transaction\\.atomic\\s*\\(\\s*\\)\\s*:$", lines[2].strip_edges()):
		return false
	var function_indent := _python_visual_indent_width(lines[1])
	var atomic_indent := _python_visual_indent_width(lines[2])
	var debit_indent := _python_visual_indent_width(lines[3])
	var credit_indent := _python_visual_indent_width(lines[4])
	return function_indent == 0 and atomic_indent > function_indent and debit_indent > atomic_indent and credit_indent == debit_indent and _markup_regex_matches("^pool\\.balance\\s*-\\s*=\\s*amount$", lines[3].strip_edges()) and _markup_regex_matches("^dev\\.credits\\s*\\+\\s*=\\s*amount$", lines[4].strip_edges())


func _dlc_mod_4_guided_step_is_satisfied(step_id: String, source: String) -> bool:
	var clean_source := _strip_code_comments(source, "python")
	match step_id:
		"award_bonus_function":
			return _markup_regex_matches("(?m)^def\\s+award_bonus\\s*\\(\\s*dev\\s*,\\s*pool\\s*,\\s*amount\\s*\\)\\s*:", clean_source) and not _dlc_mod_4_function_body(clean_source).is_empty()
		"atomic_scope":
			return _markup_regex_matches("(?m)^from\\s+django\\.db\\s+import\\s+[^\\n]*\\btransaction\\b", clean_source) and _markup_regex_matches("^\\s*with\\s+transaction\\.atomic\\s*\\(\\s*\\)\\s*:", _dlc_mod_4_function_body(clean_source))
		"balance_updates_in_scope":
			return _dlc_mod_4_atomic_scope_is_valid(clean_source)
	return false


func _get_dlc_mod_4_validation_error(submission: Dictionary) -> String:
	var source := _dlc_mod_4_source(submission)
	if not _markup_regex_matches("(?m)^from\\s+django\\.db\\s+import\\s+[^\\n]*\\btransaction\\b", source):
		return "services.py: Keep the Django transaction import used by the payout."
	if not _markup_regex_matches("(?m)^def\\s+award_bonus\\s*\\(\\s*dev\\s*,\\s*pool\\s*,\\s*amount\\s*\\)\\s*:", source) or _dlc_mod_4_function_body(source).is_empty():
		return "services.py: Complete the existing award_bonus(dev, pool, amount) function."
	if not _markup_regex_matches("^\\s*with\\s+transaction\\.atomic\\s*\\(\\s*\\)\\s*:", _dlc_mod_4_function_body(source)):
		return "services.py: Add a transaction context inside award_bonus() to group the payout writes."
	if not _dlc_mod_4_atomic_scope_is_valid(source):
		return "services.py: Keep the pool debit and developer credit, in that order, indented inside the same transaction block."
	return "services.py: Check the complete transaction structure and Python indentation."


func _dlc_mod_2_source(submission: Dictionary) -> String:
	var submitted_files: Dictionary = submission.get("all_files", {})
	return _strip_code_comments(str(submitted_files.get("serializers.py", submission.get("full_text", ""))), "python")


func _dlc_mod_2_method_body(source: String) -> String:
	return _hard_shift_method_body(source, "ScoreSerializer", "validate_points")


func _dlc_mod_2_negative_branch_is_valid(source: String) -> bool:
	var body := _dlc_mod_2_method_body(source)
	var lines := body.split("\n")
	var guard_index := -1
	var guard_indent := -1
	for index in range(lines.size()):
		var line := str(lines[index])
		if _markup_regex_matches("^\\s*if\\s+value\\s*<\\s*0\\s*:", line):
			guard_index = index
			guard_indent = _python_indent_width(line)
			break
	if guard_index < 0:
		return false
	for index in range(guard_index + 1, lines.size()):
		var line := str(lines[index])
		if line.strip_edges().is_empty():
			continue
		var indent := _python_indent_width(line)
		if indent <= guard_indent:
			break
		if _markup_regex_matches("^\\s*raise\\s+serializers\\.ValidationError\\s*\\(\\s*['\\\"]Invalid points['\\\"]\\s*\\)\\s*$", line):
			return true
	return false


func _dlc_mod_2_valid_return_is_after_guard(source: String) -> bool:
	var body := _dlc_mod_2_method_body(source)
	var lines := body.split("\n")
	var guard_index := -1
	var guard_indent := -1
	var raise_index := -1
	for index in range(lines.size()):
		var line := str(lines[index])
		if _markup_regex_matches("^\\s*if\\s+value\\s*<\\s*0\\s*:", line):
			guard_index = index
			guard_indent = _python_indent_width(line)
			break
	if guard_index < 0:
		return false
	for index in range(guard_index + 1, lines.size()):
		var line := str(lines[index])
		if line.strip_edges().is_empty():
			continue
		var indent := _python_indent_width(line)
		if indent <= guard_indent:
			break
		if _markup_regex_matches("^\\s*raise\\s+serializers\\.ValidationError\\s*\\(\\s*['\\\"]Invalid points['\\\"]\\s*\\)\\s*$", line):
			raise_index = index
			break
	if raise_index < 0:
		return false
	for index in range(raise_index + 1, lines.size()):
		var line := str(lines[index])
		if line.strip_edges().is_empty():
			continue
		var indent := _python_indent_width(line)
		if indent < guard_indent:
			break
		if indent == guard_indent and _markup_regex_matches("^\\s*return\\s+value\\s*$", line):
			return true
	return false


func _dlc_mod_2_submission_is_valid(submission: Dictionary) -> bool:
	var source := _dlc_mod_2_source(submission)
	var lines := _dlc_significant_python_lines(source)
	if lines.size() != 6 or lines[0].strip_edges() != "from rest_framework import serializers":
		return false
	if not _markup_regex_matches("^class\\s+ScoreSerializer\\s*\\(\\s*serializers\\.ModelSerializer\\s*\\)\\s*:$", lines[1].strip_edges()):
		return false
	if not _markup_regex_matches("^def\\s+validate_points\\s*\\(\\s*self\\s*,\\s*value\\s*\\)\\s*:$", lines[2].strip_edges()):
		return false
	if not _markup_regex_matches("^if\\s+value\\s*<\\s*0\\s*:$", lines[3].strip_edges()):
		return false
	if not _markup_regex_matches("^raise\\s+serializers\\.ValidationError\\s*\\(\\s*['\\\"]Invalid points['\\\"]\\s*\\)$", lines[4].strip_edges()):
		return false
	if lines[5].strip_edges() != "return value":
		return false
	var class_indent := _python_visual_indent_width(lines[1])
	var method_indent := _python_visual_indent_width(lines[2])
	var guard_indent := _python_visual_indent_width(lines[3])
	var raise_indent := _python_visual_indent_width(lines[4])
	var return_indent := _python_visual_indent_width(lines[5])
	return class_indent == 0 and method_indent > class_indent and guard_indent > method_indent and raise_indent > guard_indent and return_indent == guard_indent


func _dlc_mod_2_guided_step_is_satisfied(step_id: String, source: String) -> bool:
	var clean_source := _strip_code_comments(source, "python")
	match step_id:
		"score_serializer":
			return _markup_regex_matches("(?m)^class\\s+ScoreSerializer\\s*\\(\\s*serializers\\.ModelSerializer\\s*\\)\\s*:", clean_source)
		"points_validator":
			return _markup_regex_matches("(?m)^[ \\t]+def\\s+validate_points\\s*\\(\\s*self\\s*,\\s*value\\s*\\)\\s*:", clean_source)
		"negative_guard":
			return _dlc_mod_2_negative_branch_is_valid(clean_source)
		"valid_return":
			return _dlc_mod_2_submission_is_valid({"full_text": clean_source})
	return false


func _get_dlc_mod_2_validation_error(submission: Dictionary) -> String:
	var source := _dlc_mod_2_source(submission)
	if not _markup_regex_matches("(?m)^from\\s+rest_framework\\s+import\\s+[^\\n]*\\bserializers\\b", source):
		return "serializers.py: Keep the DRF serializers import used by the validator."
	if not _markup_regex_matches("(?m)^class\\s+ScoreSerializer\\s*\\(\\s*serializers\\.ModelSerializer\\s*\\)\\s*:", source):
		return "serializers.py: Keep ScoreSerializer as a ModelSerializer class."
	if _dlc_mod_2_method_body(source).is_empty():
		return "serializers.py: Define validate_points(self, value) inside ScoreSerializer."
	if not _markup_regex_matches("(?m)^[ \\t]+def\\s+validate_points\\s*\\(\\s*self\\s*,\\s*value\\s*\\)\\s*:", source):
		return "serializers.py: Use the validate_points(self, value) method signature inside ScoreSerializer."
	if not _markup_regex_matches("if\\s+value\\s*<\\s*0", _dlc_mod_2_method_body(source)):
		return "serializers.py: Add the negative-value condition inside validate_points()."
	if not _dlc_mod_2_negative_branch_is_valid(source):
		return "serializers.py: Raise serializers.ValidationError with the required message inside the negative-value branch."
	return "serializers.py: Return value at the method level after the rejection branch so valid input passes validation."


func _dlc_mod_1_submission_is_valid(submission: Dictionary) -> bool:
	var submitted_files: Dictionary = submission.get("all_files", {})
	var source := _strip_code_comments(str(submitted_files.get("views.py", submission.get("full_text", ""))), "python")
	var lines := _dlc_significant_python_lines(source)
	if lines.size() != 3 or lines[0].strip_edges() != "from .models import Student":
		return false
	if not _markup_regex_matches("^def\\s+list_students\\s*\\(\\s*\\)\\s*:$", lines[1].strip_edges()):
		return false
	if _python_visual_indent_width(lines[1]) != 0 or _python_visual_indent_width(lines[2]) == 0:
		return false
	return _markup_regex_matches("^return\\s+Student\\.objects\\.select_related\\s*\\(\\s*['\\\"]profile['\\\"]\\s*\\)(?:\\s*\\.\\s*all\\s*\\(\\s*\\))?$", lines[2].strip_edges())


func _dlc_mod_1_guided_step_is_satisfied(step_id: String, source: String) -> bool:
	var clean_source := _strip_code_comments(source, "python")
	match step_id:
		"student_list_function":
			return _markup_regex_matches("(?m)^def\\s+list_students\\s*\\(\\s*\\)\\s*:", clean_source)
		"profile_join":
			return _markup_regex_matches("Student\\.objects\\.select_related\\s*\\(\\s*['\\\"]profile['\\\"]", clean_source)
		"student_queryset_return":
			return _dlc_mod_1_submission_is_valid({"full_text": clean_source})
	return false


func _get_dlc_mod_1_validation_error(submission: Dictionary) -> String:
	var submitted_files: Dictionary = submission.get("all_files", {})
	var source := _strip_code_comments(str(submitted_files.get("views.py", submission.get("full_text", ""))), "python")
	if not _markup_regex_matches("(?m)^from\\s+\\.models\\s+import\\s+[^\\n]*\\bStudent\\b", source):
		return "views.py: Keep the Student model import used by this queryset."
	var function_body := _easy_shift_function_body(source, "list_students")
	if function_body.is_empty():
		return "views.py: Define list_students() and put its queryset inside the function body."
	if not function_body.contains("select_related"):
		return "views.py: Use Django's join-based QuerySet method for the single-valued profile relationship."
	if not function_body.contains("'profile'") and not function_body.contains("\"profile\""):
		return "views.py: Pass the related field name `profile` to the queryset method."
	return "views.py: Return Student.objects with profile loaded through select_related() inside list_students()."


func _is_field_incident_ticket(challenge_id: String) -> bool:
	return challenge_id in ["shift_field_f1_kiosk", "shift_field_f1_active", "shift_field_f2_import", "shift_field_f3_migrate", "shift_field_f3_check"]


func _field_incident_source(submission: Dictionary) -> String:
	if is_terminal:
		return str(submission.get("player_typed_only", submission.get("full_text", ""))).strip_edges()
	var files: Dictionary = submission.get("all_files", {})
	var file_name := str(current_challenge.get("file_name", "views.py"))
	return _strip_code_comments(str(files.get(file_name, submission.get("full_text", ""))), "python")


func _field_incident_submission_is_valid(challenge_id: String, submission: Dictionary) -> bool:
	var source := _field_incident_source(submission)
	if source.is_empty():
		return false
	var significant_lines: Array[String] = []
	for raw_line in source.split("\n"):
		if not str(raw_line).strip_edges().is_empty():
			significant_lines.append(str(raw_line))
	match challenge_id:
		"shift_field_f1_kiosk":
			if significant_lines.size() != 3 or significant_lines[0].strip_edges() != "from .models import Enrollment":
				return false
			if not _markup_regex_matches("^def\\s+kiosk_roster\\s*\\(\\s*\\)\\s*:$", significant_lines[1].strip_edges()):
				return false
			if _python_visual_indent_width(significant_lines[2]) == 0:
				return false
			if not _markup_regex_matches("(?m)^from\\s+\\.models\\s+import\\s+[^\\n]*\\bEnrollment\\b", source):
				return false
			var body := _easy_shift_function_body(source, "kiosk_roster")
			return _markup_regex_matches("(?m)^[ \\t]+return\\s+Enrollment\\.objects\\.select_related\\s*\\(\\s*['\\\"]student['\\\"]\\s*\\)(?:\\s*\\.\\s*all\\s*\\(\\s*\\))?\\s*$", body)
		"shift_field_f1_active":
			if significant_lines.size() != 3 or significant_lines[0].strip_edges() != "from .models import Student":
				return false
			if not _markup_regex_matches("^def\\s+kiosk_active_students\\s*\\(\\s*\\)\\s*:$", significant_lines[1].strip_edges()):
				return false
			if _python_visual_indent_width(significant_lines[2]) == 0:
				return false
			if not _markup_regex_matches("(?m)^from\\s+\\.models\\s+import\\s+[^\\n]*\\bStudent\\b", source):
				return false
			var body := _easy_shift_function_body(source, "kiosk_active_students")
			return _markup_regex_matches("(?m)^[ \\t]+return\\s+Student\\.objects\\.filter\\s*\\(\\s*is_active\\s*=\\s*True\\s*,?\\s*\\)(?:\\s*\\.\\s*all\\s*\\(\\s*\\))?\\s*$", body)
		"shift_field_f2_import":
			if significant_lines.size() != 3:
				return false
			var has_api_view := false
			var has_response := false
			var has_serializer := false
			for line in significant_lines:
				var clean_line := line.strip_edges()
				if clean_line == "from rest_framework.decorators import api_view":
					has_api_view = true
				elif clean_line == "from rest_framework.response import Response":
					has_response = true
				elif clean_line == "from .serializers import StudentRosterSerializer":
					has_serializer = true
				else:
					return false
			return has_api_view and has_response and has_serializer
		"shift_field_f3_migrate":
			return _markup_regex_matches("^(?:python|python3|py)\\s+manage\\.py\\s+migrate$", source)
		"shift_field_f3_check":
			return _markup_regex_matches("^(?:python|python3|py)\\s+manage\\.py\\s+check$", source)
	return false


func _field_incident_guided_step_is_satisfied(challenge_id: String, step_id: String, source: String) -> bool:
	var clean_source := _strip_code_comments(source, "python")
	match challenge_id:
		"shift_field_f1_kiosk":
			if step_id == "kiosk_function":
				return _markup_regex_matches("(?m)^def\\s+kiosk_roster\\s*\\(\\s*\\)\\s*:", clean_source)
			if step_id == "kiosk_query":
				return _markup_regex_matches("Enrollment\\.objects", clean_source)
			if step_id == "kiosk_verify":
				return _field_incident_submission_is_valid(challenge_id, {"full_text": clean_source})
		"shift_field_f1_active":
			if step_id == "active_function":
				return _markup_regex_matches("(?m)^def\\s+kiosk_active_students\\s*\\(\\s*\\)\\s*:", clean_source)
			if step_id == "active_filter":
				return _field_incident_submission_is_valid(challenge_id, {"full_text": clean_source})
		"shift_field_f2_import":
			return _markup_regex_matches("(?m)^from\\s+\\.serializers\\s+import\\s+[^\\n]*\\bStudentRosterSerializer\\b\\s*$", clean_source)
	return false


func _get_field_incident_validation_error(challenge_id: String, submission: Dictionary) -> String:
	var source := _field_incident_source(submission)
	match challenge_id:
		"shift_field_f1_kiosk":
			if not _markup_regex_matches("(?m)^from\\s+\\.models\\s+import\\s+[^\\n]*\\bEnrollment\\b", source):
				return "views.py: Keep the Enrollment model import used by the kiosk query."
			if _easy_shift_function_body(source, "kiosk_roster").is_empty():
				return "views.py: Define kiosk_roster() and keep its queryset inside the function."
			if not source.contains("select_related"):
				return "views.py: Optimize the single related student lookup with Django's relationship-loading queryset method."
			if not source.contains("'student'") and not source.contains("\"student\""):
				return "views.py: Pass the Student relationship field name to the queryset optimization."
			return "views.py: Return Enrollment.objects with the student relationship loaded inside kiosk_roster()."
		"shift_field_f1_active":
			if not _markup_regex_matches("(?m)^from\\s+\\.models\\s+import\\s+[^\\n]*\\bStudent\\b", source):
				return "views.py: Keep the Student model import used by the kiosk query."
			if _easy_shift_function_body(source, "kiosk_active_students").is_empty():
				return "views.py: Define kiosk_active_students() and keep its queryset inside the function."
			if not source.contains("filter"):
				return "views.py: Narrow the Student queryset to records matching the active-state field."
			if not source.contains("is_active") or not source.contains("True"):
				return "views.py: Filter with the Boolean active-state field set to True."
			return "views.py: Return Student.objects.filter(is_active=True) inside kiosk_active_students()."
		"shift_field_f2_import":
			if not source.contains("StudentRosterSerializer"):
				return "views.py: Restore the missing StudentRosterSerializer dependency from the app's serializers module."
			if not source.contains(".serializers"):
				return "views.py: Import StudentRosterSerializer from the local serializers module."
			return "views.py: Place the StudentRosterSerializer import at module level, not inside a function or class."
		"shift_field_f3_migrate":
			return "Terminal: use manage.py with Django's command for applying pending database migrations. Accepted launchers are python, python3, and py."
		"shift_field_f3_check":
			return "Terminal: use manage.py with Django's non-mutating project configuration check. Accepted launchers are python, python3, and py."
	return "Check the active file or terminal command for this Floor Field Incident."


func _is_medium_shift_ticket(challenge_id: String) -> bool:
	return challenge_id in ["shift_nplus1", "shift_pagination", "shift_permission", "shift_env_secret", "shift_active_filter"]


func _medium_shift_source(submission: Dictionary) -> String:
	var file_name := str(current_challenge.get("file_name", ""))
	var files: Dictionary = submission.get("all_files", {})
	return _strip_code_comments(str(files.get(file_name, submission.get("full_text", ""))), "python")


func _medium_shift_submission_is_valid(challenge_id: String, submission: Dictionary) -> bool:
	var source := _medium_shift_source(submission)
	if source.is_empty():
		return false
	match challenge_id:
		"shift_nplus1":
			var complete_query_file_pattern := "(?s)\\A[ \\t]*from\\s+\\.models\\s+import\\s+Student[ \\t]*\\n(?:[ \\t]*\\n)*[ \\t]*def\\s+get_students_with_classrooms\\s*\\(\\s*\\)\\s*:[ \\t]*\\n([ \\t]+)return\\s+Student\\.objects\\.select_related\\s*\\(\\s*['\\\"]profile__classroom['\\\"]\\s*,?\\s*\\)(?:\\.all\\s*\\(\\s*\\))?\\s*\\Z"
			return _markup_regex_matches(complete_query_file_pattern, source)
		"shift_pagination":
			var class_then_size := "(?s)\\AREST_FRAMEWORK\\s*=\\s*\\{\\s*['\\\"]DEFAULT_PAGINATION_CLASS['\\\"]\\s*:\\s*['\\\"]rest_framework\\.pagination\\.PageNumberPagination['\\\"]\\s*,\\s*['\\\"]PAGE_SIZE['\\\"]\\s*:\\s*20\\s*,?\\s*\\}\\s*\\Z"
			var size_then_class := "(?s)\\AREST_FRAMEWORK\\s*=\\s*\\{\\s*['\\\"]PAGE_SIZE['\\\"]\\s*:\\s*20\\s*,\\s*['\\\"]DEFAULT_PAGINATION_CLASS['\\\"]\\s*:\\s*['\\\"]rest_framework\\.pagination\\.PageNumberPagination['\\\"]\\s*,?\\s*\\}\\s*\\Z"
			return _markup_regex_matches(class_then_size, source) or _markup_regex_matches(size_then_class, source)
		"shift_permission":
			var complete_permission_file_pattern := "(?s)\\A[ \\t]*from\\s+rest_framework\\.viewsets\\s+import\\s+ModelViewSet[ \\t]*\\n[ \\t]*from\\s+rest_framework\\.permissions\\s+import\\s+IsAuthenticated[ \\t]*\\n[ \\t]*from\\s+\\.models\\s+import\\s+Report[ \\t]*\\n(?:[ \\t]*\\n)*[ \\t]*class\\s+ReportViewSet\\s*\\(\\s*ModelViewSet\\s*\\)\\s*:[ \\t]*\\n([ \\t]+)queryset\\s*=\\s*Report\\.objects\\.all\\s*\\(\\s*\\)[ \\t]*\\n\\1permission_classes\\s*=\\s*\\[\\s*IsAuthenticated\\s*,?\\s*\\][ \\t]*\\Z"
			return _markup_regex_matches(complete_permission_file_pattern, source)
		"shift_env_secret":
			var complete_secret_file_pattern := "(?s)\\A[ \\t]*import\\s+os[ \\t]*\\n(?:[ \\t]*\\n)*[ \\t]*SECRET_KEY\\s*=\\s*os\\.environ\\.get\\s*\\(\\s*['\\\"]DJANGO_SECRET_KEY['\\\"]\\s*,?\\s*\\)[ \\t]*\\Z"
			return _markup_regex_matches(complete_secret_file_pattern, source)
		"shift_active_filter":
			var complete_active_file_pattern := "(?s)\\A[ \\t]*from\\s+\\.models\\s+import\\s+Enrollment[ \\t]*\\n(?:[ \\t]*\\n)*[ \\t]*def\\s+get_active_enrollments\\s*\\(\\s*\\)\\s*:[ \\t]*\\n([ \\t]+)return\\s+Enrollment\\.objects\\.filter\\s*\\(\\s*is_active\\s*=\\s*True\\s*,?\\s*\\)\\.order_by\\s*\\(\\s*['\\\"]-created_at['\\\"]\\s*,?\\s*\\)[ \\t]*\\Z"
			return _markup_regex_matches(complete_active_file_pattern, source)
	return false


func _medium_shift_class_body(source: String, target_class_name: String) -> String:
	var lines := source.split("\n")
	var class_line := -1
	var class_indent := -1
	var class_pattern := RegEx.new()
	if class_pattern.compile("^class\\s+" + target_class_name + "\\s*\\([^)]*\\)\\s*:") != OK:
		return ""
	for index in range(lines.size()):
		var line := str(lines[index])
		if class_pattern.search(line) != null:
			class_line = index
			class_indent = _python_indent_width(line)
			break
	if class_line < 0:
		return ""
	var body := ""
	for index in range(class_line + 1, lines.size()):
		var line := str(lines[index])
		if not line.strip_edges().is_empty() and _python_indent_width(line) <= class_indent:
			break
		body += line + "\n"
	return body


func _medium_shift_guided_step_is_satisfied(challenge_id: String, step_id: String, source: String) -> bool:
	var clean_source := _strip_code_comments(source, "python")
	match challenge_id:
		"shift_nplus1":
			if step_id == "join":
				return _markup_regex_matches("Student\\.objects\\.select_related", clean_source)
			if step_id == "return":
				return _medium_shift_submission_is_valid(challenge_id, {"full_text": clean_source})
		"shift_pagination":
			if step_id == "key":
				return clean_source.contains("DEFAULT_PAGINATION_CLASS")
			if step_id == "class_path":
				return _medium_shift_submission_is_valid(challenge_id, {"full_text": clean_source})
		"shift_permission":
			if step_id == "policy":
				return _markup_regex_matches("permission_classes\\s*=\\s*\\[\\s*IsAuthenticated", clean_source)
			if step_id == "placement":
				return _medium_shift_submission_is_valid(challenge_id, {"full_text": clean_source})
		"shift_env_secret":
			if step_id == "environment":
				return clean_source.contains("os.environ.get")
			if step_id == "variable":
				return _medium_shift_submission_is_valid(challenge_id, {"full_text": clean_source})
		"shift_active_filter":
			if step_id == "filter":
				return _markup_regex_matches("Enrollment\\.objects\\.filter\\s*\\(\\s*is_active\\s*=\\s*True", clean_source)
			if step_id == "order":
				return _medium_shift_submission_is_valid(challenge_id, {"full_text": clean_source})
	return false


func _is_hard_shift_ticket(challenge_id: String) -> bool:
	return challenge_id in ["hard_prefetch_related", "hard_q_lookup", "hard_atomic_tx", "hard_serializer_validate", "hard_custom_perm"]


func _hard_shift_method_body(source: String, class_name_to_find: String, method_name: String) -> String:
	var lines := source.split("\n")
	var class_pattern := RegEx.new()
	if class_pattern.compile("^class\\s+" + class_name_to_find + "\\s*\\([^)]*\\)\\s*:") != OK:
		return ""
	var class_line := -1
	var class_indent := -1
	for index in range(lines.size()):
		if class_pattern.search(str(lines[index])) != null:
			class_line = index
			class_indent = _python_indent_width(str(lines[index]))
			break
	if class_line < 0:
		return ""
	var method_pattern := RegEx.new()
	if method_pattern.compile("^[ \\t]+def\\s+" + method_name + "\\s*\\([^\\n]*\\)\\s*:") != OK:
		return ""
	var method_line := -1
	var method_indent := -1
	for index in range(class_line + 1, lines.size()):
		var line := str(lines[index])
		if not line.strip_edges().is_empty() and _python_indent_width(line) <= class_indent:
			break
		if method_pattern.search(line) != null:
			method_line = index
			method_indent = _python_indent_width(line)
			break
	if method_line < 0:
		return ""
	var body := ""
	for index in range(method_line + 1, lines.size()):
		var line := str(lines[index])
		if not line.strip_edges().is_empty() and _python_indent_width(line) <= method_indent:
			break
		body += line + "\n"
	return body


func _hard_atomic_updates_are_valid(source: String) -> bool:
	var body := _easy_shift_function_body(source, "transfer_credits")
	var lines := body.split("\n")
	var atomic_indent := -1
	var atomic_line := -1
	for index in range(lines.size()):
		var line := str(lines[index])
		if _markup_regex_matches("^\\s*with\\s+transaction\\.atomic\\s*\\(\\s*\\)\\s*:", line):
			atomic_indent = _python_indent_width(line)
			atomic_line = index
			break
	if atomic_line < 0:
		return false
	var sender_line := -1
	var receiver_line := -1
	for index in range(atomic_line + 1, lines.size()):
		var line := str(lines[index])
		if line.strip_edges().is_empty():
			continue
		var indent := _python_indent_width(line)
		if indent <= atomic_indent:
			break
		if line.contains("sender.credits") and line.contains("amount"):
			sender_line = index
		if line.contains("receiver.credits") and line.contains("amount"):
			receiver_line = index
	return sender_line > atomic_line and receiver_line > sender_line


func _hard_serializer_guard_is_valid(source: String) -> bool:
	if not _markup_regex_matches("(?m)^class\\s+GradeSerializer\\s*\\(\\s*serializers\\.ModelSerializer\\s*\\)\\s*:", source):
		return false
	var body := _hard_shift_method_body(source, "GradeSerializer", "validate_score")
	var lines := body.split("\n")
	var condition_line := -1
	var condition_indent := -1
	var raise_line := -1
	var return_line := -1
	for index in range(lines.size()):
		var line := str(lines[index])
		var indent := _python_indent_width(line)
		if _markup_regex_matches("^\\s*if\\s+value\\s*<\\s*0\\s*:", line):
			condition_line = index
			condition_indent = indent
		elif condition_line >= 0 and index > condition_line and indent > condition_indent and _markup_regex_matches("^\\s*raise\\s+serializers\\.ValidationError\\s*\\(\\s*['\\\"]Score cannot be negative['\\\"]\\s*\\)", line):
			raise_line = index
		elif condition_line >= 0 and raise_line > condition_line and indent == condition_indent and _markup_regex_matches("^\\s*return\\s+value\\s*$", line):
			return_line = index
	return condition_line >= 0 and raise_line > condition_line and return_line > raise_line


func _hard_shift_submission_is_valid(challenge_id: String, submission: Dictionary) -> bool:
	var source := _medium_shift_source(submission)
	if source.is_empty():
		return false
	match challenge_id:
		"hard_prefetch_related":
			var select_then_prefetch := "(?s)\\A[ \\t]*from\\s+\\.models\\s+import\\s+Ticket[ \\t]*\\n(?:[ \\t]*\\n)*[ \\t]*def\\s+list_tickets_with_tags\\s*\\(\\s*\\)\\s*:[ \\t]*\\n([ \\t]+)return\\s+Ticket\\.objects\\.select_related\\s*\\(\\s*['\\\"]assignee['\\\"]\\s*\\)\\s*\\.\\s*prefetch_related\\s*\\(\\s*['\\\"]tags['\\\"]\\s*\\)(?:\\s*\\.\\s*all\\s*\\(\\s*\\))?\\s*\\Z"
			var prefetch_then_select := "(?s)\\A[ \\t]*from\\s+\\.models\\s+import\\s+Ticket[ \\t]*\\n(?:[ \\t]*\\n)*[ \\t]*def\\s+list_tickets_with_tags\\s*\\(\\s*\\)\\s*:[ \\t]*\\n([ \\t]+)return\\s+Ticket\\.objects\\.prefetch_related\\s*\\(\\s*['\\\"]tags['\\\"]\\s*\\)\\s*\\.\\s*select_related\\s*\\(\\s*['\\\"]assignee['\\\"]\\s*\\)(?:\\s*\\.\\s*all\\s*\\(\\s*\\))?\\s*\\Z"
			return _markup_regex_matches(select_then_prefetch, source) or _markup_regex_matches(prefetch_then_select, source)
		"hard_q_lookup":
			var first_or_email := "Q\\s*\\(\\s*first_name__icontains\\s*=\\s*term\\s*\\)\\s*\\|\\s*Q\\s*\\(\\s*email__icontains\\s*=\\s*term\\s*\\)"
			var email_or_first := "Q\\s*\\(\\s*email__icontains\\s*=\\s*term\\s*\\)\\s*\\|\\s*Q\\s*\\(\\s*first_name__icontains\\s*=\\s*term\\s*\\)"
			var full_search_prefix := "(?s)\\A[ \\t]*from\\s+django\\.db\\.models\\s+import\\s+Q[ \\t]*\\n[ \\t]*from\\s+\\.models\\s+import\\s+Student[ \\t]*\\n(?:[ \\t]*\\n)*[ \\t]*def\\s+search_students\\s*\\(\\s*term\\s*\\)\\s*:[ \\t]*\\n([ \\t]+)return\\s+Student\\.objects\\.filter\\s*\\(\\s*(?:"
			return _markup_regex_matches(full_search_prefix + first_or_email + "|" + email_or_first + ")\\s*\\)[ \\t]*\\Z", source)
		"hard_atomic_tx":
			var complete_atomic_file_pattern := "(?s)\\A[ \\t]*from\\s+django\\.db\\s+import\\s+transaction[ \\t]*\\n(?:[ \\t]*\\n)*[ \\t]*def\\s+transfer_credits\\s*\\(\\s*sender\\s*,\\s*receiver\\s*,\\s*amount\\s*\\)\\s*:[ \\t]*\\n([ \\t]+)with\\s+transaction\\.atomic\\s*\\(\\s*\\)\\s*:[ \\t]*\\n(\\1[ \\t]+)sender\\.credits\\s*-\\=\\s*amount[ \\t]*\\n\\2receiver\\.credits\\s*\\+=\\s*amount[ \\t]*\\Z"
			return _markup_regex_matches(complete_atomic_file_pattern, source)
		"hard_serializer_validate":
			var complete_serializer_pattern := "(?s)\\A[ \\t]*from\\s+rest_framework\\s+import\\s+serializers[ \\t]*\\n(?:[ \\t]*\\n)*[ \\t]*class\\s+GradeSerializer\\s*\\(\\s*serializers\\.ModelSerializer\\s*\\)\\s*:[ \\t]*\\n([ \\t]+)def\\s+validate_score\\s*\\(\\s*self\\s*,\\s*value\\s*\\)\\s*:[ \\t]*\\n\\1if\\s+value\\s*<\\s*0\\s*:[ \\t]*\\n(\\1[ \\t]+)raise\\s+serializers\\.ValidationError\\s*\\(\\s*['\\\"]Score cannot be negative['\\\"]\\s*,?\\s*\\)[ \\t]*\\n\\1return\\s+value[ \\t]*\\Z"
			return _markup_regex_matches(complete_serializer_pattern, source)
		"hard_custom_perm":
			var complete_permission_pattern := "(?s)\\A[ \\t]*from\\s+rest_framework\\.permissions\\s+import\\s+BasePermission[ \\t]*\\n(?:[ \\t]*\\n)*[ \\t]*class\\s+IsOwner\\s*\\(\\s*BasePermission\\s*\\)\\s*:[ \\t]*\\n([ \\t]+)def\\s+has_object_permission\\s*\\(\\s*self\\s*,\\s*request\\s*,\\s*view\\s*,\\s*obj\\s*\\)\\s*:[ \\t]*\\n(\\1[ \\t]+)return\\s+obj\\.owner\\s*==\\s*request\\.user[ \\t]*\\Z"
			return _markup_regex_matches(complete_permission_pattern, source)
	return false


func _hard_shift_guided_step_is_satisfied(challenge_id: String, step_id: String, source: String) -> bool:
	var clean_source := _strip_code_comments(source, "python")
	match challenge_id:
		"hard_prefetch_related":
			if step_id == "join":
				return _markup_regex_matches("select_related\\s*\\(\\s*['\\\"]assignee['\\\"]", clean_source)
			if step_id == "prefetch":
				return _hard_shift_submission_is_valid(challenge_id, {"full_text": clean_source})
		"hard_q_lookup":
			if step_id == "first_lookup":
				return clean_source.contains("first_name__icontains")
			if step_id == "or_lookup":
				return _hard_shift_submission_is_valid(challenge_id, {"full_text": clean_source})
		"hard_atomic_tx":
			if step_id == "atomic":
				return clean_source.contains("transaction.atomic")
			if step_id == "scope":
				return _hard_atomic_updates_are_valid(clean_source)
		"hard_serializer_validate":
			if step_id == "raise":
				return clean_source.contains("serializers.ValidationError")
			if step_id == "message":
				return _hard_serializer_guard_is_valid(clean_source)
		"hard_custom_perm":
			if step_id == "compare":
				return _markup_regex_matches("obj\\.owner\\s*==\\s*request\\.user", clean_source)
			if step_id == "return":
				return _hard_shift_submission_is_valid(challenge_id, {"full_text": clean_source})
	return false


func _get_hard_shift_validation_error(challenge_id: String, submission: Dictionary) -> String:
	var source := _medium_shift_source(submission)
	match challenge_id:
		"hard_prefetch_related":
			var body := _easy_shift_function_body(source, "list_tickets_with_tags")
			if body.is_empty():
				return "views.py: Define list_tickets_with_tags() and place the Ticket queryset in its body."
			if not _markup_regex_matches("select_related\\s*\\(\\s*['\\\"]assignee['\\\"]", body):
				return "views.py: Use select_related('assignee') for the single-valued assignee relation."
			if not _markup_regex_matches("prefetch_related\\s*\\(\\s*['\\\"]tags['\\\"]", body):
				return "views.py: Add prefetch_related('tags') for the many-to-many tags relation."
			return "views.py: Keep only the Ticket import and list_tickets_with_tags() returning the queryset with both relationship-loading methods."
		"hard_q_lookup":
			var body := _easy_shift_function_body(source, "search_students")
			if body.is_empty():
				return "views.py: Define search_students(term) and place the search queryset in its body."
			if not body.contains("first_name__icontains") or not body.contains("email__icontains"):
				return "views.py: Include case-insensitive Q lookups for both first_name and email using term."
			if not body.contains("|"):
				return "views.py: Combine the two Q conditions with | so either field can match."
			return "views.py: Keep both imports and search_students(term) returning Student.objects.filter() with both Q lookups joined by OR."
		"hard_atomic_tx":
			if _easy_shift_function_body(source, "transfer_credits").is_empty():
				return "services.py: Define transfer_credits(sender, receiver, amount)."
			if not source.contains("transaction.atomic"):
				return "services.py: Open transaction.atomic() inside transfer_credits()."
			return "services.py: Indent both sender and receiver balance updates inside the same atomic block."
		"hard_serializer_validate":
			if _hard_shift_method_body(source, "GradeSerializer", "validate_score").is_empty():
				return "serializers.py: Keep validate_score(value) inside GradeSerializer."
			if not source.contains("if value < 0"):
				return "serializers.py: Check for a negative score in the validator's if condition."
			if not source.contains("serializers.ValidationError"):
				return "serializers.py: Raise serializers.ValidationError inside the negative-score branch."
			return "serializers.py: Use the required negative-score message and keep return value after the guard."
		"hard_custom_perm":
			if _hard_shift_method_body(source, "IsOwner", "has_object_permission").is_empty():
				return "permissions.py: Define has_object_permission() inside IsOwner."
			if not source.contains("obj.owner") or not source.contains("request.user"):
				return "permissions.py: Compare the requested object's owner with request.user."
			return "permissions.py: Return the ownership comparison from has_object_permission()."
	return "Check the active file and complete the Hard ticket requirement."


func _get_medium_shift_validation_error(challenge_id: String, submission: Dictionary) -> String:
	var source := _medium_shift_source(submission)
	match challenge_id:
		"shift_nplus1":
			if not _markup_regex_matches("(?m)^from\\s+\\.models\\s+import\\s+[^\\n]*\\bStudent\\b", source):
				return "views.py: Keep the Student model import used by this query."
			if _easy_shift_function_body(source, "get_students_with_classrooms").is_empty():
				return "views.py: Define get_students_with_classrooms() and place its query inside the function."
			if not _markup_regex_matches("Student\\.objects\\.select_related\\s*\\(\\s*['\\\"]profile__classroom['\\\"]", source):
				return "views.py: Use select_related() on Student.objects with the profile-to-classroom relationship path."
			return "views.py: Keep only the Student import and get_students_with_classrooms() returning the optimized related-object queryset."
		"shift_pagination":
			if not _markup_regex_matches("(?s)REST_FRAMEWORK\\s*=\\s*\\{", source):
				return "settings.py: Define the REST_FRAMEWORK dictionary."
			if not _markup_regex_matches("['\\\"]DEFAULT_PAGINATION_CLASS['\\\"]\\s*:\\s*['\\\"]rest_framework\\.pagination\\.PageNumberPagination['\\\"]", source):
				return "settings.py: Set DEFAULT_PAGINATION_CLASS to DRF's PageNumberPagination dotted path."
			if not _markup_regex_matches("['\\\"]PAGE_SIZE['\\\"]\\s*:\\s*20", source):
				return "settings.py: Preserve PAGE_SIZE = 20 inside REST_FRAMEWORK."
			return "settings.py: Keep only the REST_FRAMEWORK dictionary with both required settings."
		"shift_permission":
			if not _markup_regex_matches("(?m)^from\\s+rest_framework\\.permissions\\s+import\\s+[^\\n]*\\bIsAuthenticated\\b", source):
				return "views.py: Keep or add the IsAuthenticated import from rest_framework.permissions."
			if _medium_shift_class_body(source, "ReportViewSet").is_empty():
				return "views.py: Define ReportViewSet as a ModelViewSet before configuring its permissions."
			return "views.py: Keep the ModelViewSet and Report imports, queryset, and permission_classes = [IsAuthenticated] inside the complete file."
		"shift_env_secret":
			if not _markup_regex_matches("(?m)^import\\s+os\\s*$", source):
				return "settings.py: Keep the os import used to read environment variables."
			return "settings.py: Keep only the os import and assign SECRET_KEY from os.environ.get('DJANGO_SECRET_KEY')."
		"shift_active_filter":
			if not _markup_regex_matches("(?m)^from\\s+\\.models\\s+import\\s+[^\\n]*\\bEnrollment\\b", source):
				return "views.py: Keep the Enrollment model import used by this query."
			if _easy_shift_function_body(source, "get_active_enrollments").is_empty():
				return "views.py: Define get_active_enrollments() and place the queryset in its body."
			if not _markup_regex_matches("Enrollment\\.objects\\.filter\\s*\\(\\s*is_active\\s*=\\s*True", source):
				return "views.py: Filter the Enrollment queryset by the Boolean condition is_active=True."
			return "views.py: Keep only the Enrollment import and get_active_enrollments() returning the active queryset ordered by -created_at."
	return "Check the active file and complete the ticket requirement."


func _is_easy_shift_ticket(challenge_id: String) -> bool:
	return challenge_id in ["easy_filter_active", "easy_url_path", "easy_render_template", "easy_model_str", "easy_get_object_404"]


func _easy_shift_source(submission: Dictionary) -> String:
	var file_name := str(current_challenge.get("file_name", ""))
	var files: Dictionary = submission.get("all_files", {})
	return _strip_code_comments(str(files.get(file_name, submission.get("full_text", ""))), "python")


func _easy_shift_function_body(source: String, function_name: String) -> String:
	var lines := source.split("\n")
	var signature := RegEx.new()
	if signature.compile("^def\\s+" + function_name + "\\s*\\([^\\n]*\\)\\s*:") != OK:
		return ""
	var function_line := -1
	for index in range(lines.size()):
		if signature.search(str(lines[index])) != null:
			function_line = index
			break
	if function_line < 0:
		return ""
	var body := ""
	for index in range(function_line + 1, lines.size()):
		var line := str(lines[index])
		if line.strip_edges().is_empty():
			continue
		if _python_indent_width(line) == 0:
			break
		body += line + "\n"
	return body


func _easy_course_str_body(source: String) -> String:
	var lines := source.split("\n")
	var class_line := -1
	for index in range(lines.size()):
		if _markup_regex_matches("^class\\s+Course\\s*\\(\\s*models\\.Model\\s*\\)\\s*:", str(lines[index])):
			class_line = index
			break
	if class_line < 0:
		return ""
	var method_pattern := RegEx.new()
	if method_pattern.compile("^[ \\t]+def\\s+__str__\\s*\\(\\s*self\\s*\\)\\s*:") != OK:
		return ""
	var method_line := -1
	var method_indent := -1
	for index in range(class_line + 1, lines.size()):
		var line := str(lines[index])
		if not line.strip_edges().is_empty() and _python_indent_width(line) == 0:
			break
		if method_pattern.search(line) != null:
			method_line = index
			method_indent = _python_indent_width(line)
			break
	if method_line < 0:
		return ""
	var body := ""
	for index in range(method_line + 1, lines.size()):
		var line := str(lines[index])
		if line.strip_edges().is_empty():
			continue
		if _python_indent_width(line) <= method_indent:
			break
		body += line + "\n"
	return body


func _easy_course_model_body(source: String) -> String:
	var lines := source.split("\n")
	var class_line := -1
	var class_indent := -1
	for index in range(lines.size()):
		var line := str(lines[index])
		if _markup_regex_matches("^class\\s+Course\\s*\\(\\s*models\\.Model\\s*\\)\\s*:", line):
			class_line = index
			class_indent = _python_indent_width(line)
			break
	if class_line < 0:
		return ""
	var body := ""
	for index in range(class_line + 1, lines.size()):
		var line := str(lines[index])
		if not line.strip_edges().is_empty() and _python_indent_width(line) <= class_indent:
			break
		body += line + "\n"
	return body


func _easy_shift_submission_is_valid(challenge_id: String, submission: Dictionary) -> bool:
	var source := _easy_shift_source(submission)
	if source.is_empty():
		return false
	match challenge_id:
		"easy_filter_active":
			var complete_file_pattern := "(?s)\\A\\s*from\\s+\\.models\\s+import\\s+Student\\s*\\n\\s*def\\s+get_active_students\\s*\\(\\s*\\)\\s*:\\s*\\n([ \\t]+)return\\s+Student\\.objects\\.filter\\s*\\(\\s*is_active\\s*=\\s*True\\s*,?\\s*\\)(?:\\.all\\s*\\(\\s*\\))?\\s*\\Z"
			return _markup_regex_matches(complete_file_pattern, source)
		"easy_url_path":
			var complete_url_file_pattern := "(?s)\\A\\s*from\\s+django\\.urls\\s+import\\s+path\\s*\\n\\s*from\\s+\\.\\s+import\\s+views\\s*\\n\\s*urlpatterns\\s*=\\s*\\[\\s*path\\s*\\(\\s*['\\\"]dashboard/['\\\"]\\s*,\\s*views\\.dashboard\\s*,\\s*name\\s*=\\s*['\\\"]dashboard['\\\"]\\s*,?\\s*\\)\\s*,?\\s*\\]\\s*\\Z"
			return _markup_regex_matches(complete_url_file_pattern, source)
		"easy_render_template":
			var complete_view_pattern := "(?s)\\A[ \\t]*from\\s+django\\.shortcuts\\s+import\\s+render[ \\t]*\\n(?:[ \\t]*\\n)*[ \\t]*def\\s+dashboard\\s*\\(\\s*request\\s*\\)\\s*:[ \\t]*\\n([ \\t]+)context\\s*=\\s*\\{\\s*['\\\"]title['\\\"]\\s*:\\s*['\\\"]DJQ Portal['\\\"]\\s*\\}[ \\t]*\\n\\1return\\s+render\\s*\\(\\s*request\\s*,\\s*['\\\"]portal/dashboard\\.html['\\\"]\\s*,\\s*context\\s*,?\\s*\\)[ \\t]*\\Z"
			return _markup_regex_matches(complete_view_pattern, source)
		"easy_model_str":
			var complete_model_pattern := "(?s)\\A[ \\t]*from\\s+django\\.db\\s+import\\s+models[ \\t]*\\n(?:[ \\t]*\\n)*[ \\t]*class\\s+Course\\s*\\(\\s*models\\.Model\\s*\\)\\s*:[ \\t]*\\n([ \\t]+)code\\s*=\\s*models\\.CharField\\s*\\(\\s*max_length\\s*=\\s*20\\s*,?\\s*\\)[ \\t]*\\n(?:[ \\t]*\\n)*\\1def\\s+__str__\\s*\\(\\s*self\\s*\\)\\s*:[ \\t]*\\n(\\1[ \\t]+)return\\s+self\\.code[ \\t]*\\Z"
			return _markup_regex_matches(complete_model_pattern, source)
		"easy_get_object_404":
			var complete_lookup_pattern := "(?s)\\A[ \\t]*from\\s+django\\.shortcuts\\s+import\\s+get_object_or_404[ \\t]*\\n[ \\t]*from\\s+\\.models\\s+import\\s+Student[ \\t]*\\n(?:[ \\t]*\\n)*[ \\t]*def\\s+student_detail\\s*\\(\\s*request\\s*,\\s*pk\\s*\\)\\s*:[ \\t]*\\n([ \\t]+)student\\s*=\\s*get_object_or_404\\s*\\(\\s*Student\\s*,\\s*pk\\s*=\\s*pk\\s*,?\\s*\\)[ \\t]*\\Z"
			return _markup_regex_matches(complete_lookup_pattern, source)
	return false


func _easy_shift_guided_step_is_satisfied(challenge_id: String, step_id: String, source: String) -> bool:
	var clean_source := _strip_code_comments(source, "python")
	match challenge_id:
		"easy_filter_active":
			if step_id == "filter":
				return _markup_regex_matches("Student\\.objects\\.filter\\s*\\(\\s*is_active\\s*=\\s*True", clean_source)
			if step_id == "return":
				return _markup_regex_matches("(?m)^[ \\t]+return\\s+Student\\.objects\\.filter\\s*\\(\\s*is_active\\s*=\\s*True", clean_source)
		"easy_url_path":
			if step_id == "path":
				return _markup_regex_matches("path\\s*\\(\\s*['\\\"]dashboard/['\\\"]\\s*,\\s*views\\.dashboard", clean_source)
			if step_id == "name":
				return _markup_regex_matches("path\\s*\\([^)]*name\\s*=\\s*['\\\"]dashboard['\\\"]", clean_source)
		"easy_render_template":
			if step_id == "render":
				return _markup_regex_matches("(?m)^[ \\t]+return\\s+render\\s*\\(\\s*request\\s*,\\s*['\\\"]portal/dashboard\\.html['\\\"]\\s*,\\s*context", clean_source)
		"easy_model_str":
			if step_id == "method":
				return _easy_shift_submission_is_valid(challenge_id, {"full_text": clean_source})
		"easy_get_object_404":
			if step_id == "lookup":
				return _markup_regex_matches("(?m)^[ \\t]+student\\s*=\\s*get_object_or_404\\s*\\(\\s*Student\\s*,\\s*pk\\s*=\\s*pk", clean_source)
	return false


func _get_easy_shift_validation_error(challenge_id: String, submission: Dictionary) -> String:
	var source := _easy_shift_source(submission)
	match challenge_id:
		"easy_filter_active":
			if not _markup_regex_matches("(?m)^from\\s+\\.models\\s+import\\s+[^\\n]*\\bStudent\\b", source):
				return "views.py: Keep the Student import from the app's models module."
			if _easy_shift_function_body(source, "get_active_students").is_empty():
				return "views.py: Define get_active_students() and indent its return statement inside the function."
			if not _markup_regex_matches("Student\\.objects\\.filter\\s*\\(\\s*is_active\\s*=\\s*True", source):
				return "views.py: Return a queryset filtered by the is_active=True condition."
			return "views.py: Keep the file to the Student import and one get_active_students() function returning that queryset."
		"easy_url_path":
			if not _markup_regex_matches("(?m)^from\\s+django\\.urls\\s+import\\s+path\\s*$", source):
				return "urls.py: Keep the path import from django.urls."
			if not _markup_regex_matches("(?m)^from\\s+\\.\\s+import\\s+views\\s*$", source):
				return "urls.py: Keep the local views import for the dashboard route."
			if not _markup_regex_matches("(?m)^urlpatterns\\s*=\\s*\\[", source):
				return "urls.py: Define urlpatterns as a list containing the dashboard route."
			return "urls.py: Keep only the two imports and the named dashboard/ route inside urlpatterns."
		"easy_render_template":
			if not _markup_regex_matches("(?m)^from\\s+django\\.shortcuts\\s+import\\s+[^\\n]*\\brender\\b", source):
				return "views.py: Keep the render import from django.shortcuts."
			if _easy_shift_function_body(source, "dashboard").is_empty():
				return "views.py: Define dashboard(request) and keep its response inside the function."
			if not _markup_regex_matches("(?m)^\\s*context\\s*=", source):
				return "views.py: Preserve the supplied context dictionary for the template."
			if not _markup_regex_matches("portal/dashboard\\.html", source):
				return "views.py: Render the portal/dashboard.html template."
			return "views.py: Keep the file to the render import and dashboard(request) with its context and returned template response."
		"easy_model_str":
			if not _markup_regex_matches("(?m)^from\\s+django\\.db\\s+import\\s+models\\s*$", source):
				return "models.py: Keep the models import from django.db."
			if not _markup_regex_matches("(?m)^class\\s+Course\\s*\\(\\s*models\\.Model\\s*\\):", source):
				return "models.py: Define Course as a Django model."
			if not _markup_regex_matches("(?m)^[ \\t]+code\\s*=\\s*models\\.CharField", source):
				return "models.py: Preserve the Course code field with max_length=20."
			return "models.py: Keep the complete Course model and return self.code from its __str__() method."
		"easy_get_object_404":
			if not _markup_regex_matches("(?m)^from\\s+django\\.shortcuts\\s+import\\s+[^\\n]*\\bget_object_or_404\\b", source):
				return "views.py: Import get_object_or_404 from django.shortcuts."
			if not _markup_regex_matches("(?m)^from\\s+\\.models\\s+import\\s+[^\\n]*\\bStudent\\b", source):
				return "views.py: Import Student from the local models module."
			if _easy_shift_function_body(source, "student_detail").is_empty():
				return "views.py: Define student_detail(request, pk) and place its lookup in the function body."
			return "views.py: Keep only the two required imports and student_detail(request, pk) assigning the 404-aware lookup to student."
	return "Review the active file and the requirement shown in the mission step."


func _get_office_ticket_101_validation_error(submission: Dictionary) -> String:
	var submitted_files: Dictionary = submission.get("all_files", {})
	var source := str(submitted_files.get("responsive.css", submission.get("full_text", "")))
	return _office_ticket_101_css_error(source)


func _get_thesis_final_validation_error(submission: Dictionary) -> String:
	var challenge_id := str(current_challenge.get("id", ""))
	var text := str(submission.get("full_text", ""))
	var files: Dictionary = submission.get("all_files", {})
	if not files.is_empty():
		text = str(files.get("views.py", ""))
	if challenge_id in ["thesis_p3_ch7", "thesis_p3_ch9"]:
		var complete_files: Dictionary = current_challenge.get("solution_files", {})
		for file_name in complete_files.keys():
			if not files.has(file_name):
				return "%s: This required challenge file is missing." % str(file_name)
			if not _thesis_p3_source_matches(str(files[file_name]), str(complete_files[file_name]), "python"):
				return "%s: Check this complete file's imports, structure, and requested Django behavior." % str(file_name)
	match challenge_id:
		"thesis_p3_ch1":
			if not _markup_regex_matches("\\{%\\s*for\\s+post\\s+in\\s+posts\\s*%\\}", text):
				return "blog_list.html: Start a template loop over posts."
			if not _markup_regex_matches("<li>\\s*\\{\\{\\s*post\\.title\\s*\\}\\}\\s*</li>", text):
				return "blog_list.html: Render each post's title inside a list item."
			return "blog_list.html: Close the posts loop after its repeated list item with Django's matching template tag."
		"thesis_p3_ch2":
			return "Terminal: Enter a Python manage.py command that generates migration files."
		"thesis_p3_ch3":
			return "settings.py: Add the blog app's AppConfig dotted path as a valid INSTALLED_APPS item."
		"thesis_p3_ch4":
			return "urls.py: Complete the home/ path with its view callable; keep the path() arguments valid."
		"thesis_p3_ch5":
			if not _markup_regex_matches("(?m)^\\s*class\\s+Post\\s*\\(\\s*models\\.Model\\s*\\)\\s*:", text):
				return "models.py: Define the Post model class before adding its title field."
			if not _markup_regex_matches("(?m)^\\s*title\\s*=\\s*models\\.CharField\\s*\\(\\s*max_length\\s*=\\s*200\\s*\\)", text):
				return "models.py: Add the title character field with a maximum length of 200 inside Post."
			return "models.py: Keep the title field indented inside Post."
		"thesis_p3_ch6":
			return "views.py: The is_published filter must receive a Python Boolean value, not quoted text."
		"thesis_p3_ch7":
			if not _markup_regex_matches("(?m)^\\s*from\\s+\\.models\\s+import\\s+Article\\s*$", text):
				return "views.py: Import Article from the app's models module."
			if not _markup_regex_matches("Article\\.objects\\.all\\s*\\(\\s*\\)", text):
				return "views.py: article_list must retrieve the Article queryset."
			return "views.py: Render articles.html and pass the queryset in the articles context value."
		"thesis_p3_ch8":
			return "views.py: Apply the login-required decorator to dashboard; keep the required render import and view body."
		"thesis_p3_ch9":
			if not _markup_regex_matches("(?m)^\\s*from\\s+\\.serializers\\s+import\\s+PostSerializer\\s*$", text):
				return "views.py: Import PostSerializer from the app's serializers module."
			if not _markup_regex_matches("(?m)^\\s*from\\s+\\.models\\s+import\\s+Post\\s*$", text):
				return "views.py: Import Post from the app's models module."
			if not _markup_regex_matches("Post\\.objects\\.all\\s*\\(\\s*\\)", text):
				return "views.py: post_list must retrieve the Post queryset."
			if not _markup_regex_matches("many\\s*=\\s*True", text):
				return "views.py: Serialize the queryset in collection mode with the serializer's many option."
			return "views.py: Return serializer.data through a DRF Response."
		"thesis_p3_ch10":
			return "settings.py: Add the token authentication class path as a string inside DEFAULT_AUTHENTICATION_CLASSES."
	return "Check the required Django code in the file named by this challenge."


func _thesis_p3_complete_submission_matches(submission: Dictionary) -> bool:
	var expected_files: Dictionary = current_challenge.get("solution_files", {})
	if not expected_files.is_empty():
		var submitted_files: Dictionary = submission.get("all_files", {})
		if submitted_files.size() != expected_files.size():
			return false
		for file_name in expected_files.keys():
			if not submitted_files.has(file_name) or not _thesis_p3_source_matches(str(submitted_files[file_name]), str(expected_files[file_name]), "python"):
				return false
		return true

	var language := str(current_challenge.get("topic", "python"))
	var actual := str(submission.get("raw_full_text", submission.get("full_text", "")))
	var candidates: Array[String] = [str(current_challenge.get("solution_code", ""))]
	for candidate in current_challenge.get("accepted_solution_codes", []):
		candidates.append(str(candidate))
	for candidate in candidates:
		if not candidate.is_empty() and _thesis_p3_source_matches(actual, candidate, language):
			return true
	return false


func _thesis_p3_source_matches(actual: String, expected: String, language: String) -> bool:
	var actual_clean := _strip_code_comments(actual, language)
	var expected_clean := _strip_code_comments(expected, language)
	if language == "html":
		return actual_clean.replace(" ", "").replace("\t", "").replace("\r", "").replace("\n", "") == expected_clean.replace(" ", "").replace("\t", "").replace("\r", "").replace("\n", "")
	var actual_lines: Array[String] = []
	var expected_lines: Array[String] = []
	for line in actual_clean.split("\n"):
		if not str(line).strip_edges().is_empty():
			actual_lines.append(str(line))
	for line in expected_clean.split("\n"):
		if not str(line).strip_edges().is_empty():
			expected_lines.append(str(line))
	if actual_lines.size() != expected_lines.size():
		return false
	for index in range(actual_lines.size()):
		var actual_line := actual_lines[index]
		var expected_line := expected_lines[index]
		if _python_indent_columns(actual_line) != _python_indent_columns(expected_line):
			return false
		var actual_code := actual_line.strip_edges().replace(" ", "").replace("\t", "")
		var expected_code := expected_line.strip_edges().replace(" ", "").replace("\t", "")
		if actual_code != expected_code:
			return false
	return true


func _get_thesis_setup_validation_error(submission: Dictionary) -> String:
	var challenge_id := str(current_challenge.get("id", ""))
	var command := str(submission.get("player_typed_only", submission.get("full_text", ""))).strip_edges().to_lower()
	match challenge_id:
		"thesis_p1_ch1":
			if not command.begins_with("python") and not command.begins_with("py "):
				return "Terminal check: start with a Python interpreter command."
			if not command.contains("-m venv"):
				return "Terminal check: use Python's module option to run the virtual-environment tool."
			if not command.ends_with("venv"):
				return "Terminal check: name the new environment folder `venv`."
			return "Terminal check: check the interpreter, module option, and environment name."
		"thesis_p1_ch2":
			if not command.contains("pip"):
				return "Terminal check: use pip, either directly or through Python."
			if not command.contains("install"):
				return "Terminal check: choose pip's package installation action."
			if not command.contains("django"):
				return "Terminal check: include Django as the package to install."
			return "Terminal check: install Django with pip in the active virtual environment."
		"thesis_p1_ch3":
			if not command.contains("startproject"):
				return "Terminal check: use Django's project creation action."
			if not command.ends_with("mysite"):
				return "Terminal check: name the new project `mysite`."
			return "Terminal check: use Django's project tool with the requested project name."
		"thesis_p1_ch4":
			if not command.contains("manage.py"):
				return "Terminal check: run the project's `manage.py` from the project directory."
			if not command.contains("startapp"):
				return "Terminal check: use the management action that creates an app."
			if not command.ends_with("blog"):
				return "Terminal check: name the new app `blog`."
			return "Terminal check: create the requested app with the project's management script."
		"thesis_p1_ch5":
			if not command.contains("manage.py"):
				return "Terminal check: run the project's `manage.py` from the project directory."
			if not command.contains("runserver"):
				return "Terminal check: use Django's local development-server action."
			return "Terminal check: start the local server through the project's management script."
	return "Terminal check: review the command requirements shown in the active mission step."


func _rest_submission_is_valid(submission: Dictionary) -> bool:
	var challenge_id := str(current_challenge.get("id", ""))
	var files: Dictionary = submission.get("all_files", {})
	match challenge_id:
		"rest_serializer":
			var source := _strip_code_comments(str(submission.get("full_text", "")), "python")
			var complete_file_pattern := "(?s)\\A\\s*from\\s+rest_framework\\s+import\\s+serializers\\s*\\n\\s*from\\s+\\.models\\s+import\\s+Post\\s*\\n\\s*class\\s+PostSerializer\\s*\\(\\s*serializers\\.ModelSerializer\\s*\\)\\s*:\\s*\\n([ \\t]+)class\\s+Meta\\s*:\\s*\\n\\1[ \\t]+model\\s*=\\s*Post\\s*\\n\\1[ \\t]+fields\\s*=\\s*\\[\\s*(?:'id'|\"id\")\\s*,\\s*(?:'title'|\"title\")\\s*,\\s*(?:'content'|\"content\")\\s*,?\\s*\\]\\s*\\Z"
			return _markup_regex_matches(complete_file_pattern, source)
		"rest_token_auth":
			var settings := _strip_code_comments(str(submission.get("full_text", "")), "python")
			return _markup_regex_matches("(?s)REST_FRAMEWORK\\s*=\\s*\\{[\\s\\S]*?['\\\"]DEFAULT_AUTHENTICATION_CLASSES['\\\"]\\s*:\\s*\\[[\\s\\S]*?['\\\"]rest_framework\\.authentication\\.TokenAuthentication['\\\"]\\s*,?\\s*\\][\\s\\S]*?\\}", settings)
		"rest_viewset":
			var views := _strip_code_comments(str(files.get("views.py", "")), "python")
			var urls := _strip_code_comments(str(files.get("urls.py", "")), "python")
			var complete_views_pattern := "(?s)\\A\\s*from\\s+rest_framework\\.viewsets\\s+import\\s+ModelViewSet\\s*\\n\\s*from\\s+\\.models\\s+import\\s+Post\\s*\\n\\s*from\\s+\\.serializers\\s+import\\s+PostSerializer\\s*\\n\\s*class\\s+PostViewSet\\s*\\(\\s*ModelViewSet\\s*\\)\\s*:\\s*\\n([ \\t]+)queryset\\s*=\\s*Post\\.objects\\.all\\s*\\(\\s*\\)\\s*\\n\\1serializer_class\\s*=\\s*PostSerializer\\s*\\Z"
			if not _markup_regex_matches(complete_views_pattern, views):
				return false
			var complete_urls_pattern := "(?s)\\A\\s*from\\s+rest_framework\\.routers\\s+import\\s+DefaultRouter\\s*\\n\\s*from\\s+\\.views\\s+import\\s+PostViewSet\\s*\\n\\s*router\\s*=\\s*DefaultRouter\\s*\\(\\s*\\)\\s*\\nrouter\\.register\\s*\\(\\s*(?:'posts'|\"posts\")\\s*,\\s*PostViewSet\\s*\\)\\s*\\nurlpatterns\\s*=\\s*router\\.urls\\s*\\Z"
			return _markup_regex_matches(complete_urls_pattern, urls)
	return false


func _student_miniboss_submission_is_valid(submission: Dictionary) -> bool:
	var challenge_id := str(current_challenge.get("id", ""))
	var topic := str(current_challenge.get("topic", "python"))
	var source := _strip_code_comments(str(submission.get("full_text", "")), topic)
	match challenge_id:
		"markup_miniboss_meta":
			return _markup_regex_matches("(?is)\\A\\s*<!doctype\\s+html>\\s*<html\\s*>\\s*<head\\s*>\\s*<title>\\s*My Site\\s*</title>\\s*<meta\\b(?=[^>]*\\bname\\s*=\\s*(['\\\"])viewport\\1)(?=[^>]*\\bcontent\\s*=\\s*(['\\\"])width=device-width,\\s*initial-scale=1\\.0\\2)[^>]*/?>\\s*</head>\\s*<body\\s*>\\s*<h1>\\s*Welcome\\s*</h1>\\s*</body>\\s*</html>\\s*\\Z", source)
		"syntax_miniboss_init":
			return _get_syntax_miniboss_validation_error(source).is_empty()
		"view_miniboss_request":
			return _get_view_miniboss_validation_error(source).is_empty()
		"query_miniboss_filter":
			return _get_query_miniboss_validation_error(source).is_empty()
		"token_miniboss_csrf":
			return _get_token_miniboss_validation_error(source).is_empty()
		"auth_miniboss_login":
			return _get_auth_miniboss_validation_error(source).is_empty()
		"rest_miniboss_serializer":
			return _get_rest_miniboss_validation_error(source).is_empty()
	return false


func _get_student_miniboss_validation_error(submission: Dictionary) -> String:
	var challenge_id := str(current_challenge.get("id", ""))
	var source := _strip_code_comments(str(submission.get("full_text", "")), str(current_challenge.get("topic", "python")))
	match challenge_id:
		"markup_miniboss_meta":
			return "index.html: Add responsive viewport metadata inside the head section, using the device width and initial scale."
		"syntax_miniboss_init":
			return _get_syntax_miniboss_validation_error(source)
		"view_miniboss_request":
			return _get_view_miniboss_validation_error(source)
		"query_miniboss_filter":
			return _get_query_miniboss_validation_error(source)
		"token_miniboss_csrf":
			return _get_token_miniboss_validation_error(source)
		"auth_miniboss_login":
			return _get_auth_miniboss_validation_error(source)
		"rest_miniboss_serializer":
			return _get_rest_miniboss_validation_error(source)
	return "Check the named file and the active step, then try again."


func _get_rest_miniboss_validation_error(source: String) -> String:
	var code_lines: Array[String] = []
	for raw_line in source.split("\n"):
		var line := str(raw_line)
		var comment_index := line.find("#")
		if comment_index >= 0:
			line = line.substr(0, comment_index)
		if not line.strip_edges().is_empty():
			code_lines.append(line)

	if code_lines.size() != 6:
		return "serializers.py: Submit only the two required imports, PostSerializer, its nested Meta, and the model/fields settings."
	for line_index in [0, 1, 2]:
		if code_lines[line_index] != code_lines[line_index].strip_edges(true, false):
			return "serializers.py: Keep imports and PostSerializer at the top level without leading indentation."
	if not _markup_regex_matches("^from\\s+rest_framework\\s+import\\s+serializers$", code_lines[0].strip_edges()):
		return "serializers.py: Import serializers from rest_framework."
	if not _markup_regex_matches("^from\\s+\\.models\\s+import\\s+Post$", code_lines[1].strip_edges()):
		return "serializers.py: Import Post from the app's local models module."
	if not _markup_regex_matches("^class\\s+PostSerializer\\s*\\(\\s*serializers\\.ModelSerializer\\s*\\)\\s*:$", code_lines[2].strip_edges()):
		return "serializers.py: Define PostSerializer as a serializers.ModelSerializer."
	var meta_indent := code_lines[3].substr(0, code_lines[3].length() - code_lines[3].strip_edges(true, false).length())
	if meta_indent.is_empty() or meta_indent.contains(" ") and meta_indent.contains("\t"):
		return "serializers.py: Indent the nested Meta class inside PostSerializer using one consistent indentation style."
	if not _markup_regex_matches("^class\\s+Meta\\s*:$", code_lines[3].strip_edges()):
		return "serializers.py: Define a nested Meta class inside PostSerializer."
	for line_index in [4, 5]:
		var line_indent := code_lines[line_index].substr(0, code_lines[line_index].length() - code_lines[line_index].strip_edges(true, false).length())
		if not line_indent.begins_with(meta_indent) or line_indent.length() <= meta_indent.length() or (line_indent.contains(" ") and line_indent.contains("\t")) or line_indent.contains("\t") != meta_indent.contains("\t"):
			return "serializers.py: Indent both Meta settings one level inside the nested class."
	if code_lines[4].substr(0, code_lines[4].length() - code_lines[4].strip_edges(true, false).length()) != code_lines[5].substr(0, code_lines[5].length() - code_lines[5].strip_edges(true, false).length()):
		return "serializers.py: Keep the model and fields settings aligned inside Meta."
	if not _markup_regex_matches("^model\\s*=\\s*Post$", code_lines[4].strip_edges()):
		return "serializers.py: Set Meta.model to the imported Post model."
	if not _markup_regex_matches("^fields\\s*=\\s*(['\\\"])__all__\\1$", code_lines[5].strip_edges()):
		return "serializers.py: Configure Meta.fields to expose all Post model fields."
	return ""


func _get_syntax_miniboss_validation_error(source: String) -> String:
	var code_lines: Array[String] = []
	for raw_line in source.split("\n"):
		var line := str(raw_line)
		var comment_index := line.find("#")
		if comment_index >= 0:
			line = line.substr(0, comment_index)
		if not line.strip_edges().is_empty():
			code_lines.append(line)

	if code_lines.is_empty() or not _markup_regex_matches("^class\\s+Student\\s*:\\s*$", code_lines[0]):
		return "student.py: Keep the submission focused on a top-level Student class."
	if code_lines.size() < 2 or not _markup_regex_matches("^[ \\t]+def\\s+__init__\\s*\\(\\s*self\\s*,\\s*name\\s*\\)\\s*:\\s*$", code_lines[1]):
		return "student.py: Define __init__ inside Student and accept both self and the incoming name."
	if code_lines.size() < 3 or not _markup_regex_matches("^[ \\t]+self\\s*\\.\\s*name\\s*=\\s*name\\s*$", code_lines[2]):
		return "student.py: Assign the incoming name to self.name inside __init__."
	var initializer_indent := code_lines[1].substr(0, code_lines[1].length() - code_lines[1].strip_edges(true, false).length())
	var assignment_indent := code_lines[2].substr(0, code_lines[2].length() - code_lines[2].strip_edges(true, false).length())
	var mixed_indent_style := (initializer_indent.contains("\t") and initializer_indent.contains(" ")) or (assignment_indent.contains("\t") and assignment_indent.contains(" "))
	if initializer_indent.is_empty() or not assignment_indent.begins_with(initializer_indent) or assignment_indent.length() <= initializer_indent.length() or mixed_indent_style or initializer_indent.contains("\t") != assignment_indent.contains("\t"):
		return "student.py: Indent the initializer inside the class and its assignment inside the initializer."
	if code_lines.size() > 3:
		return "student.py: Remove extra executable statements; this task needs only the Student initializer and assignment."
	return ""


func _get_view_miniboss_validation_error(source: String) -> String:
	var code_lines: Array[String] = []
	for raw_line in source.split("\n"):
		var line := str(raw_line)
		var comment_index := line.find("#")
		if comment_index >= 0:
			line = line.substr(0, comment_index)
		if not line.strip_edges().is_empty():
			code_lines.append(line)

	if code_lines.is_empty() or not _markup_regex_matches("^from\\s+django\\s*\\.\\s*shortcuts\\s+import\\s+render\\s*$", code_lines[0]):
		return "views.py: Import Django's render helper because the view returns a template response."
	if code_lines.size() < 2 or not _markup_regex_matches("^def\\s+my_view\\s*\\(\\s*request\\s*\\)\\s*:\\s*$", code_lines[1]):
		return "views.py: Define one top-level my_view function that accepts Django's request parameter."
	if code_lines.size() < 3 or not _markup_regex_matches("^[ \\t]+return\\s+render\\s*\\(\\s*request\\s*,\\s*(['\\\"])home\\.html\\1\\s*\\)\\s*;?\\s*$", code_lines[2]):
		return "views.py: Return the home template response from inside my_view, passing the request to render."
	var function_indent := code_lines[1].substr(0, code_lines[1].length() - code_lines[1].strip_edges(true, false).length())
	var return_indent := code_lines[2].substr(0, code_lines[2].length() - code_lines[2].strip_edges(true, false).length())
	var mixed_indent_style := (function_indent.contains("\t") and function_indent.contains(" ")) or (return_indent.contains("\t") and return_indent.contains(" "))
	if not function_indent.is_empty() or return_indent.is_empty() or not return_indent.begins_with(function_indent) or mixed_indent_style:
		return "views.py: Keep my_view at the file's top level and indent its return inside the function."
	if code_lines.size() > 3:
		return "views.py: Remove extra executable statements; this task needs only the render import and my_view response."
	return ""


func _get_query_miniboss_validation_error(source: String) -> String:
	var code_lines: Array[String] = []
	for raw_line in source.split("\n"):
		var line := str(raw_line)
		var comment_index := line.find("#")
		if comment_index >= 0:
			line = line.substr(0, comment_index)
		if not line.strip_edges().is_empty():
			code_lines.append(line)

	if code_lines.is_empty() or not _markup_regex_matches("^from\\s+django\\.contrib\\.auth\\.models\\s+import\\s+User\\s*$", code_lines[0]):
		return "views.py: Import Django's built-in User model because the query targets user accounts."
	if code_lines.size() < 2 or not _markup_regex_matches("^User\\.objects\\.get\\s*\\(\\s*username\\s*=\\s*(['\\\"])admin\\1\\s*\\)\\s*$", code_lines[1]):
		return "views.py: Use User.objects.get() to retrieve the account whose username is 'admin'."
	if code_lines.size() > 2:
		return "views.py: Remove extra executable statements; this file needs the User import and one requested lookup."
	if code_lines[0] != code_lines[0].strip_edges() or code_lines[1] != code_lines[1].strip_edges():
		return "views.py: Keep both the User import and lookup at the file's top level."
	return ""


func _get_token_miniboss_validation_error(source: String) -> String:
	var complete_form_pattern := "(?is)\\A\\s*<form\\b(?=[^>]*\\bmethod\\s*=\\s*(['\\\"])POST\\1)[^>]*>\\s*\\{%\\s*csrf_token\\s*%\\}\\s*<input\\b(?=[^>]*\\btype\\s*=\\s*(['\\\"])text\\2)(?=[^>]*\\bname\\s*=\\s*(['\\\"])title\\3)[^>]*>\\s*<button\\b(?=[^>]*\\btype\\s*=\\s*(['\\\"])submit\\4)[^>]*>\\s*Save\\s*</button\\s*>\\s*</form>\\s*\\Z"
	if not _markup_regex_matches(complete_form_pattern, source):
		if not _markup_regex_matches("(?is)<form\\b[^>]*\\bmethod\\s*=\\s*(['\\\"])POST\\1[^>]*>", source):
			return "form.html: Keep a single form configured with method=POST."
		if not _markup_regex_matches("(?is)<form\\b[^>]*>[\\s\\S]*?\\{%\\s*csrf_token\\s*%\\}[\\s\\S]*?</form>", source):
			return "form.html: Add the CSRF template tag inside the form, before its text input."
		if not _markup_regex_matches("(?is)<input\\b(?=[^>]*\\btype\\s*=\\s*(['\\\"])text\\1)(?=[^>]*\\bname\\s*=\\s*(['\\\"])title\\2)[^>]*>", source):
			return "form.html: Preserve the provided text input named title."
		if not _markup_regex_matches("(?is)<button\\b(?=[^>]*\\btype\\s*=\\s*(['\\\"])submit\\1)[^>]*>\\s*Save\\s*</button>", source):
			return "form.html: Preserve the submit button labeled Save."
		return "form.html: Keep exactly one complete POST form with the CSRF tag, text input, and Save button in that order; remove extra markup."
	return ""


func _get_auth_miniboss_validation_error(source: String) -> String:
	var code_lines: Array[String] = []
	for raw_line in source.split("\n"):
		var line := str(raw_line)
		var comment_index := line.find("#")
		if comment_index >= 0:
			line = line.substr(0, comment_index)
		if not line.strip_edges().is_empty():
			code_lines.append(line)

	if code_lines.is_empty() or not _markup_regex_matches("^from\\s+django\\.contrib\\.auth\\s+import\\s+authenticate\\s*,\\s*login\\s*$", code_lines[0]):
		return "views.py: Keep the authenticate and login imports from django.contrib.auth."
	if code_lines.size() < 2 or not _markup_regex_matches("^def\\s+login_view\\s*\\(\\s*request\\s*\\)\\s*:\\s*$", code_lines[1]):
		return "views.py: Define one top-level login_view that accepts Django's request."
	if code_lines.size() < 3 or not _markup_regex_matches("^[ \\t]+if\\s+request\\.method\\s*==\\s*(['\\\"])POST\\1\\s*:\\s*$", code_lines[2]):
		return "views.py: Check request.method for POST before reading submitted credentials."
	if code_lines.size() < 6 or not _markup_regex_matches("^[ \\t]+username\\s*=\\s*request\\.POST\\[['\\\"]username['\\\"]\\]\\s*$", code_lines[3]):
		return "views.py: Inside the POST branch, read the submitted username from request.POST."
	if not _markup_regex_matches("^[ \\t]+password\\s*=\\s*request\\.POST\\[['\\\"]password['\\\"]\\]\\s*$", code_lines[4]):
		return "views.py: Inside the POST branch, read the submitted password from request.POST."
	if not _markup_regex_matches("^[ \\t]+user\\s*=\\s*authenticate\\s*\\(\\s*request\\s*,\\s*username\\s*=\\s*username\\s*,\\s*password\\s*=\\s*password\\s*\\)\\s*$", code_lines[5]):
		return "views.py: Assign authenticate(request, username=username, password=password) to user."
	var function_indent := code_lines[1].substr(0, code_lines[1].length() - code_lines[1].strip_edges(true, false).length())
	var post_indent := code_lines[2].substr(0, code_lines[2].length() - code_lines[2].strip_edges(true, false).length())
	var username_indent := code_lines[3].substr(0, code_lines[3].length() - code_lines[3].strip_edges(true, false).length())
	var password_indent := code_lines[4].substr(0, code_lines[4].length() - code_lines[4].strip_edges(true, false).length())
	var authenticate_indent := code_lines[5].substr(0, code_lines[5].length() - code_lines[5].strip_edges(true, false).length())
	var indent_values := [post_indent, username_indent, password_indent, authenticate_indent]
	var uses_tabs := false
	var uses_spaces := false
	for indent_value in indent_values:
		uses_tabs = uses_tabs or str(indent_value).contains("\t")
		uses_spaces = uses_spaces or str(indent_value).contains(" ")
	if not function_indent.is_empty() or post_indent.is_empty() or not username_indent.begins_with(post_indent) or username_indent.length() <= post_indent.length() or password_indent != username_indent or authenticate_indent != username_indent or (uses_tabs and uses_spaces):
		return "views.py: Keep login_view at the file's top level, nest the POST condition inside it, and indent all three statements consistently inside that condition."
	if code_lines.size() > 6:
		return "views.py: Remove extra executable statements; this task needs the import, login view, POST branch, and three credential statements."
	return ""


func _get_rest_validation_error(submission: Dictionary) -> String:
	var challenge_id := str(current_challenge.get("id", ""))
	var files: Dictionary = submission.get("all_files", {})
	match challenge_id:
		"rest_serializer":
			var source := _strip_code_comments(str(submission.get("full_text", "")), "python")
			if not source.contains("from rest_framework import serializers"):
				return "serializers.py: Keep the DRF serializers import at the top of the file."
			if not source.contains("from .models import Post"):
				return "serializers.py: Keep the local Post model import at the top of the file."
			if not _markup_regex_matches("(?m)^class\\s+PostSerializer\\s*\\(\\s*serializers\\.ModelSerializer\\s*\\)\\s*:", source):
				return "serializers.py: Define PostSerializer using DRF's ModelSerializer."
			if not _markup_regex_matches("(?m)^[ \\t]+class\\s+Meta\\s*:", source):
				return "serializers.py: Add Meta inside PostSerializer, with one indentation level."
			if not _markup_regex_matches("(?m)^[ \\t]{2,}model\\s*=\\s*Post\\s*$", source):
				return "serializers.py: Inside Meta, set model to the provided Post model."
			return "serializers.py: Inside Meta, set fields to exactly id, title, and content in that order; remove extra executable lines."
		"rest_token_auth":
			var settings := _strip_code_comments(str(submission.get("full_text", "")), "python")
			if not settings.contains("REST_FRAMEWORK") or not settings.contains("DEFAULT_AUTHENTICATION_CLASSES"):
				return "settings.py: Keep the REST_FRAMEWORK setting and its DEFAULT_AUTHENTICATION_CLASSES list."
			if not settings.contains("TokenAuthentication"):
				return "settings.py: Add DRF's built-in TokenAuthentication class path to the authentication list."
			if not settings.contains("]") or not settings.contains("}"):
				return "settings.py: Close the authentication list with ] and the REST_FRAMEWORK dictionary with }."
			return "settings.py: Check that the token class string is inside DEFAULT_AUTHENTICATION_CLASSES."
		"rest_viewset":
			var views := _strip_code_comments(str(files.get("views.py", "")), "python")
			var urls := _strip_code_comments(str(files.get("urls.py", "")), "python")
			if not views.contains("from rest_framework.viewsets import ModelViewSet") or not views.contains("from .models import Post") or not views.contains("from .serializers import PostSerializer"):
				return "views.py: Keep the ModelViewSet, Post, and PostSerializer imports in this file."
			if not _markup_regex_matches("(?m)^class\\s+PostViewSet\\s*\\(\\s*ModelViewSet\\s*\\)\\s*:", views):
				return "views.py: Define PostViewSet as a ModelViewSet."
			if not _markup_regex_matches("(?m)^[ \\t]+queryset\\s*=\\s*Post\\.objects\\.all\\s*\\(\\s*\\)", views):
				return "views.py: Inside PostViewSet, set queryset to all Post records."
			if not _markup_regex_matches("(?m)^[ \\t]+serializer_class\\s*=\\s*PostSerializer\\s*$", views):
				return "views.py: Inside PostViewSet, set serializer_class to PostSerializer."
			if not urls.contains("from rest_framework.routers import DefaultRouter") or not urls.contains("from .views import PostViewSet"):
				return "urls.py: Keep the DefaultRouter and local PostViewSet imports."
			if not _markup_regex_matches("(?m)^router\\s*=\\s*DefaultRouter\\s*\\(\\s*\\)", urls):
				return "urls.py: Create a DefaultRouter named router."
			if not _markup_regex_matches("(?m)^router\\.register\\s*\\(\\s*(?:'posts'|\"posts\")\\s*,\\s*PostViewSet\\s*\\)", urls):
				return "urls.py: Register PostViewSet on the router with the 'posts' prefix."
			return "urls.py: Set urlpatterns to router.urls after the ViewSet has been registered."
	return "REST challenge: Review the named file and the unmet requirement."


func _auth_submission_is_valid(submission: Dictionary) -> bool:
	var challenge_id := str(current_challenge.get("id", ""))
	var files: Dictionary = submission.get("all_files", {})
	var views := _strip_code_comments(str(files.get("views.py", submission.get("full_text", ""))), "python")
	var models := _strip_code_comments(str(files.get("models.py", "")), "python")
	var settings := _strip_code_comments(str(files.get("settings.py", "")), "python")
	match challenge_id:
		"auth_authenticate":
			return _auth_authenticate_complete_file(views)
		"auth_permissions":
			return _auth_permissions_complete_file(views)
		"auth_abstract_user":
			return _auth_abstract_user_complete_files(models, settings)
		"auth_set_password":
			return _auth_set_password_complete_file(views)
	return false


func _auth_authenticate_complete_file(source: String) -> bool:
	var lines: Array[String] = []
	for raw_line in source.split("\n"):
		if not str(raw_line).strip_edges().is_empty():
			lines.append(str(raw_line))
	if lines.size() != 7:
		return false
	if _python_indent_columns(lines[0]) != 0 or not _markup_regex_matches("^from\\s+django\\.contrib\\.auth\\s+import\\s+(?:authenticate\\s*,\\s*login|login\\s*,\\s*authenticate)$", str(lines[0]).strip_edges()):
		return false
	if _python_indent_columns(lines[1]) != 0 or str(lines[1]).strip_edges() != "def login_view(request):":
		return false
	if _python_indent_columns(lines[2]) != 4 or not _markup_regex_matches("^username\\s*=\\s*request\\.POST\\[['\"]username['\"]\\]$", str(lines[2]).strip_edges()):
		return false
	if _python_indent_columns(lines[3]) != 4 or not _markup_regex_matches("^password\\s*=\\s*request\\.POST\\[['\"]password['\"]\\]$", str(lines[3]).strip_edges()):
		return false
	if _python_indent_columns(lines[4]) != 4 or not _markup_regex_matches("^user\\s*=\\s*authenticate\\s*\\(\\s*request\\s*,(?=[^)]*username\\s*=\\s*username)(?=[^)]*password\\s*=\\s*password)[^)]*\\)$", str(lines[4]).strip_edges()):
		return false
	if _python_indent_columns(lines[5]) != 4 or str(lines[5]).strip_edges() != "if user is not None:":
		return false
	return _python_indent_columns(lines[6]) == 8 and _markup_regex_matches("^login\\s*\\(\\s*request\\s*,\\s*user\\s*\\)$", str(lines[6]).strip_edges())


func _auth_permissions_complete_file(source: String) -> bool:
	var lines: Array[String] = []
	for raw_line in source.split("\n"):
		if not str(raw_line).strip_edges().is_empty():
			lines.append(str(raw_line))
	if lines.size() != 6:
		return false
	var first_import := str(lines[0]).strip_edges()
	var second_import := str(lines[1]).strip_edges()
	var imports_ok := (
		first_import == "from django.http import HttpResponseForbidden" and second_import == "from .models import Post"
		or first_import == "from .models import Post" and second_import == "from django.http import HttpResponseForbidden"
	)
	if not imports_ok or _python_indent_columns(lines[0]) != 0 or _python_indent_columns(lines[1]) != 0:
		return false
	if _python_indent_columns(lines[2]) != 0 or str(lines[2]).strip_edges() != "def edit_post(request, post_id):":
		return false
	if _python_indent_columns(lines[3]) != 4 or not _markup_regex_matches("^post\\s*=\\s*Post\\.objects\\.get\\s*\\(\\s*id\\s*=\\s*post_id\\s*\\)$", str(lines[3]).strip_edges()):
		return false
	if _python_indent_columns(lines[4]) != 4 or str(lines[4]).strip_edges() != "if post.author != request.user:":
		return false
	return _python_indent_columns(lines[5]) == 8 and _markup_regex_matches("^return\\s+HttpResponseForbidden\\s*\\(\\s*\\)$", str(lines[5]).strip_edges())


func _auth_abstract_user_complete_files(models_source: String, settings_source: String) -> bool:
	var model_lines: Array[String] = []
	for raw_line in models_source.split("\n"):
		if not str(raw_line).strip_edges().is_empty():
			model_lines.append(str(raw_line))
	if model_lines.size() != 4:
		return false
	var imports_ok := (
		str(model_lines[0]).strip_edges() == "from django.contrib.auth.models import AbstractUser"
		and str(model_lines[1]).strip_edges() == "from django.db import models"
		or str(model_lines[1]).strip_edges() == "from django.contrib.auth.models import AbstractUser"
		and str(model_lines[0]).strip_edges() == "from django.db import models"
	)
	if not imports_ok or _python_indent_columns(model_lines[0]) != 0 or _python_indent_columns(model_lines[1]) != 0:
		return false
	if _python_indent_columns(model_lines[2]) != 0 or str(model_lines[2]).strip_edges() != "class CustomUser(AbstractUser):":
		return false
	if _python_indent_columns(model_lines[3]) != 4 or not _markup_regex_matches("^phone\\s*=\\s*models\\.CharField\\s*\\(\\s*max_length\\s*=\\s*15\\s*\\)$", str(model_lines[3]).strip_edges()):
		return false
	var settings_lines: Array[String] = []
	for raw_line in settings_source.split("\n"):
		if not str(raw_line).strip_edges().is_empty():
			settings_lines.append(str(raw_line))
	if settings_lines.size() != 1 or _python_indent_columns(settings_lines[0]) != 0:
		return false
	return _markup_regex_matches("^AUTH_USER_MODEL\\s*=\\s*['\\\"]accounts\\.CustomUser['\\\"]$", str(settings_lines[0]).strip_edges())


func _auth_set_password_complete_file(source: String) -> bool:
	var lines: Array[String] = []
	for raw_line in source.split("\n"):
		if not str(raw_line).strip_edges().is_empty():
			lines.append(str(raw_line))
	if lines.size() != 5:
		return false
	if _python_indent_columns(lines[0]) != 0 or str(lines[0]).strip_edges() != "from django.contrib.auth import get_user_model":
		return false
	if _python_indent_columns(lines[1]) != 0 or not _markup_regex_matches("^User\\s*=\\s*get_user_model\\s*\\(\\s*\\)$", str(lines[1]).strip_edges()):
		return false
	if _python_indent_columns(lines[2]) != 0 or not _markup_regex_matches("^user\\s*=\\s*User\\.objects\\.get\\s*\\(\\s*username\\s*=\\s*['\\\"]alice['\\\"]\\s*\\)$", str(lines[2]).strip_edges()):
		return false
	if _python_indent_columns(lines[3]) != 0 or not _markup_regex_matches("^user\\.set_password\\s*\\(\\s*['\\\"]new_secure_pass['\\\"]\\s*\\)$", str(lines[3]).strip_edges()):
		return false
	return _python_indent_columns(lines[4]) == 0 and _markup_regex_matches("^user\\.save\\s*\\(\\s*\\)$", str(lines[4]).strip_edges())


func _get_auth_validation_error(submission: Dictionary) -> String:
	var challenge_id := str(current_challenge.get("id", ""))
	var files: Dictionary = submission.get("all_files", {})
	var views := _strip_code_comments(str(files.get("views.py", submission.get("full_text", ""))), "python")
	var models := _strip_code_comments(str(files.get("models.py", "")), "python")
	var settings := _strip_code_comments(str(files.get("settings.py", "")), "python")
	match challenge_id:
		"auth_authenticate":
			if not _markup_regex_matches("(?m)^from\\s+django\\.contrib\\.auth\\s+import\\s+(?:authenticate\\s*,\\s*login|login\\s*,\\s*authenticate)$", views):
				return "views.py: Keep both authenticate and login imported from django.contrib.auth."
			if not views.contains("def login_view(request):"):
				return "views.py: Keep the login_view(request) function from the starter."
			if not _markup_regex_matches("request\\.POST\\[['\"]username['\"]\\]", views) or not _markup_regex_matches("request\\.POST\\[['\"]password['\"]\\]", views):
				return "views.py: Read both submitted credentials before checking them."
			if not _markup_regex_matches("(?m)^[ \\t]+user\\s*=\\s*authenticate\\s*\\(\\s*request\\s*,(?=[^)]*username\\s*=\\s*username)(?=[^)]*password\\s*=\\s*password)[^)]*\\)", views):
				return "views.py: Store authenticate()'s result using the request and both submitted credential values."
			if not _auth_authenticate_complete_file(views):
				return "views.py: Keep the complete flow in order: read both credentials, authenticate, then call login only inside the user-is-not-None guard."
			return "views.py: Check the complete login_view structure and remove unrelated statements."
		"auth_permissions":
			if not views.contains("def edit_post(request, post_id):") or not views.contains("Post.objects.get(id=post_id)"):
				return "views.py: Keep the edit_post view and its post lookup."
			if not _markup_regex_matches("if\\s+post\\.author\\s*!=\\s*request\\.user\\s*:", views):
				return "views.py: Check the unauthorized case: the post author differs from request.user."
			return "views.py: Return HttpResponseForbidden() inside the ownership guard to stop the unauthorized edit."
		"auth_abstract_user":
			if not _markup_regex_matches("(?m)^from\\s+django\\.contrib\\.auth\\.models\\s+import\\s+AbstractUser\\s*$", models):
				return "models.py: Import AbstractUser from django.contrib.auth.models."
			if not _markup_regex_matches("(?m)^class\\s+CustomUser\\s*\\(\\s*AbstractUser\\s*\\)\\s*:", models):
				return "models.py: Define CustomUser as an AbstractUser subclass."
			if not _markup_regex_matches("(?m)^[ \\t]+phone\\s*=\\s*models\\.CharField\\s*\\(\\s*max_length\\s*=\\s*15\\s*\\)", models):
				return "models.py: Add phone = models.CharField(max_length=15) inside CustomUser."
			if not _markup_regex_matches("(?m)^AUTH_USER_MODEL\\s*=\\s*['\\\"]accounts\\.CustomUser['\\\"]\\s*$", settings):
				return "settings.py: Set AUTH_USER_MODEL to 'accounts.CustomUser'."
			return "models.py/settings.py: Keep only the requested model and setting structures, with valid Python indentation."
		"auth_set_password":
			if not _markup_regex_matches("(?m)^from\\s+django\\.contrib\\.auth\\s+import\\s+get_user_model\\s*$", views):
				return "views.py: Keep the get_user_model import required by this file."
			if not _markup_regex_matches("(?m)^User\\s*=\\s*get_user_model\\s*\\(\\s*\\)$", views) or not _markup_regex_matches("(?m)^user\\s*=\\s*User\\.objects\\.get\\s*\\(\\s*username\\s*=\\s*['\\\"]alice['\\\"]\\s*\\)$", views):
				return "views.py: Preserve the configured User model and Alice lookup before changing her password."
			if not _markup_regex_matches("(?m)^user\\.set_password\\s*\\(\\s*['\\\"]new_secure_pass['\\\"]\\s*\\)$", views):
				return "views.py: Call user.set_password() with the requested new password; do not assign raw text to user.password."
			if not _markup_regex_matches("(?m)^user\\.save\\s*\\(\\s*\\)$", views):
				return "views.py: Call user.save() after hashing so Django persists the new password."
			return "views.py: Keep the import, lookup, password update, and save as the complete file in that order."
	return "Auth challenge: Review the file-specific requirement and try again."


func _token_submission_is_valid(submission: Dictionary) -> bool:
	var challenge_id := str(current_challenge.get("id", ""))
	var source := str(submission.get("full_text", submission.get("player_typed_only", "")))
	match challenge_id:
		"token_modelform":
			var clean_python := _strip_code_comments(source, "python")
			return _token_model_form_complete_file(clean_python)
		"token_csrf":
			return _token_csrf_form_is_valid(_strip_code_comments(source, "html"))
		"token_messages":
			return _token_success_message_is_valid(_strip_code_comments(source, "python"))
	return false


func _get_token_validation_error(submission: Dictionary) -> String:
	var challenge_id := str(current_challenge.get("id", ""))
	var source := str(submission.get("full_text", submission.get("player_typed_only", "")))
	match challenge_id:
		"token_modelform":
			var modelform_source := _strip_code_comments(source, "python")
			if not modelform_source.contains("from django import forms") or not modelform_source.contains("from .models import Student"):
				return "forms.py: Keep the provided Django forms and Student model imports."
			var modelform_state := _token_model_form_state(modelform_source)
			if not bool(modelform_state.get("form", false)):
				return "forms.py: Keep StudentForm inheriting from Django's ModelForm class."
			if not bool(modelform_state.get("meta", false)):
				return "forms.py: Add the configuration class inside StudentForm, with Python indentation showing the nesting."
			if not bool(modelform_state.get("model", false)):
				return "forms.py: In the nested configuration, link the form to the provided Student model."
			if not bool(modelform_state.get("fields", false)):
				return "forms.py: In the nested configuration, expose the requested name and grade fields."
			return "forms.py: Check the StudentForm declaration and nested configuration indentation."
		"token_csrf":
			var clean_html := _strip_code_comments(source, "html")
			if not _token_has_post_form(clean_html):
				return "form.html: Keep the provided form configured for POST submission."
			if not _markup_regex_matches("\\{%\\s*csrf_token\\s*%\\}", clean_html):
				return "form.html: Add Django's built-in CSRF template tag."
			if not _token_csrf_form_is_valid(clean_html):
				return "form.html: Place the CSRF tag inside the POST form, before its closing tag."
			return "form.html: Check the form tag boundaries and CSRF tag placement."
		"token_messages":
			var messages_source := _strip_code_comments(source, "python")
			if not messages_source.contains("from django.contrib import messages"):
				return "views.py: Keep the provided Django messages import."
			if not _markup_regex_matches("(?m)^def\\s+save_student\\s*\\(\\s*request\\s*\\)\\s*:", messages_source):
				return "views.py: Keep the provided save_student view and request parameter."
			if not _token_success_message_is_valid(messages_source):
				return "views.py: Add the success message inside save_student, passing its request and the requested confirmation text."
			return "views.py: Check the success message call and its indentation inside save_student."
	return "Check the required form, template, or view structure for this Token challenge."


func _token_model_form_state(source: String) -> Dictionary:
	var state := {"form": false, "meta": false, "model": false, "fields": false}
	var form_indent := -1
	var meta_indent := -1
	for raw_line in source.split("\n"):
		var line := str(raw_line)
		if line.strip_edges().is_empty():
			continue
		var indent := _python_indent_columns(line)
		if form_indent < 0:
			if indent == 0 and _markup_regex_matches("^class\\s+StudentForm\\s*\\(\\s*forms\\.ModelForm\\s*\\)\\s*:", line.strip_edges()):
				state["form"] = true
				form_indent = indent
			continue
		if indent <= form_indent:
			break
		if meta_indent < 0:
			if _markup_regex_matches("^class\\s+Meta\\s*:", line.strip_edges()):
				meta_indent = indent
				state["meta"] = true
			continue
		if indent <= meta_indent:
			continue
		var content := line.strip_edges()
		if _markup_regex_matches("^model\\s*=", content):
			state["model"] = _markup_regex_matches("^model\\s*=\\s*Student\\s*$", content)
		if _markup_regex_matches("^fields\\s*=", content):
			state["fields"] = _markup_regex_matches("^fields\\s*=\\s*(?:\\[\\s*['\\\"]name['\\\"]\\s*,\\s*['\\\"]grade['\\\"]\\s*,?\\s*\\]|\\(\\s*['\\\"]name['\\\"]\\s*,\\s*['\\\"]grade['\\\"]\\s*,?\\s*\\))\\s*$", content)
	return state


func _token_model_form_complete_file(source: String) -> bool:
	var lines: Array[String] = []
	for raw_line in source.split("\n"):
		if not str(raw_line).strip_edges().is_empty():
			lines.append(str(raw_line))
	if lines.size() != 6:
		return false
	if str(lines[0]).strip_edges() != "from django import forms" or _python_indent_columns(lines[0]) != 0:
		return false
	if str(lines[1]).strip_edges() != "from .models import Student" or _python_indent_columns(lines[1]) != 0:
		return false
	if str(lines[2]).strip_edges() != "class StudentForm(forms.ModelForm):" or _python_indent_columns(lines[2]) != 0:
		return false
	if str(lines[3]).strip_edges() != "class Meta:" or _python_indent_columns(lines[3]) != 4:
		return false
	if str(lines[4]).strip_edges() != "model = Student" or _python_indent_columns(lines[4]) != 8:
		return false
	if _python_indent_columns(lines[5]) != 8:
		return false
	return _markup_regex_matches("^fields\\s*=\\s*(?:\\[\\s*['\"]name['\"]\\s*,\\s*['\"]grade['\"]\\s*,?\\s*\\]|\\(\\s*['\"]name['\"]\\s*,\\s*['\"]grade['\"]\\s*,?\\s*\\))$", str(lines[5]).strip_edges())


func _token_csrf_form_is_valid(source: String) -> bool:
	var opening := RegEx.new()
	if opening.compile("(?is)<form\\b[^>]*>") != OK:
		return false
	var open_match := opening.search(source)
	if open_match == null or not _token_has_post_form(open_match.get_string()):
		return false
	var lower_source := source.to_lower()
	var close_index := lower_source.find("</form>", open_match.get_end())
	if close_index < 0 or lower_source.find("</form>", close_index + 7) >= 0:
		return false
	var token_regex := RegEx.new()
	if token_regex.compile("\\{%\\s*csrf_token\\s*%\\}") != OK:
		return false
	var token_match := token_regex.search(source, open_match.get_end())
	if token_match == null or token_match.get_start() >= close_index:
		return false
	return _markup_regex_matches("(?is)^\\s*<form\\b(?=[^>]*\\bmethod\\s*=\\s*(?:\"post\"|'post'|post(?:\\s|>)))[^>]*>\\s*\\{%\\s*csrf_token\\s*%\\}\\s*\\{\\{\\s*form\\.as_p\\s*\\}\\}\\s*<button\\b(?=[^>]*\\btype\\s*=\\s*(?:\"submit\"|'submit'|submit(?:\\s|>)))[^>]*>\\s*Save\\s*</button>\\s*</form>\\s*$", source)


func _token_has_post_form(source: String) -> bool:
	var form_regex := RegEx.new()
	if form_regex.compile("(?is)<form\\b[^>]*>") != OK:
		return false
	var form_match := form_regex.search(source)
	if form_match == null:
		return false
	return _markup_regex_matches("(?is)\\bmethod\\s*=\\s*(?:\"post\"|'post'|post(?:\\s|>))", form_match.get_string())


func _token_success_message_is_valid(source: String) -> bool:
	var lines: Array[String] = []
	for raw_line in source.split("\n"):
		if not str(raw_line).strip_edges().is_empty():
			lines.append(str(raw_line))
	if lines.size() != 3:
		return false
	return (
		str(lines[0]).strip_edges() == "from django.contrib import messages"
		and _python_indent_columns(lines[0]) == 0
		and str(lines[1]).strip_edges() == "def save_student(request):"
		and _python_indent_columns(lines[1]) == 0
		and _python_indent_columns(lines[2]) == 4
		and _markup_regex_matches("^messages\\.success\\s*\\(\\s*request\\s*,\\s*['\\\"]Saved!['\\\"]\\s*\\)$", str(lines[2]).strip_edges())
	)


func _query_submission_is_valid(submission: Dictionary) -> bool:
	var challenge_id := str(current_challenge.get("id", ""))
	if challenge_id in ["query_model", "query_guess_fields", "query_orm", "query_admin", "query_mvt"]:
		return bool(_validate_syntax_submission(submission).get("valid", false))
	var files: Dictionary = submission.get("all_files", {})
	var source := str(submission.get("full_text", ""))
	if challenge_id == "query_guess_fields":
		source = str(files.get("models.py", source))
	var code := _strip_code_comments(source, "python")
	match challenge_id:
		"query_model":
			return _markup_regex_matches("(?sm)class\\s+Student\\s*\\(\\s*models\\.Model\\s*\\)\\s*:[\\s\\S]*?^[ \\t]+name\\s*=\\s*models\\.CharField\\s*\\(\\s*max_length\\s*=\\s*100\\s*\\)", code)
		"query_guess_fields":
			return (
				_markup_regex_matches("(?m)^[ \\t]+title\\s*=\\s*models\\.CharField\\s*\\(\\s*max_length\\s*=\\s*200\\s*\\)\\s*$", code)
				and _markup_regex_matches("(?m)^[ \\t]+synopsis\\s*=\\s*models\\.TextField\\s*\\(\\s*\\)\\s*$", code)
				and _markup_regex_matches("(?m)^[ \\t]+is_published\\s*=\\s*models\\.BooleanField\\s*\\(\\s*(?:default\\s*=\\s*False\\s*)?\\)\\s*$", code)
			)
		"query_orm":
			return _markup_regex_matches("(?sm)def\\s+get_excellent_students\\s*\\([^)]*\\)\\s*:[\\s\\S]*?^[ \\t]+return\\s+Student\\.objects\\.filter\\s*\\(\\s*grade\\s*=\\s*['\"]A['\"]\\s*\\)", code)
		"query_admin":
			return _markup_regex_matches("(?m)^\\s*admin\\.site\\.register\\s*\\(\\s*Student\\s*\\)\\s*$", code)
		"query_mvt":
			return _markup_regex_matches("(?sm)def\\s+list_students\\s*\\(\\s*request\\s*\\)\\s*:[\\s\\S]*?^[ \\t]+students\\s*=\\s*Student\\.objects\\.all\\s*\\(\\s*\\)\\s*$[\\s\\S]*?^[ \\t]+return\\s+render\\s*\\(\\s*request\\s*,\\s*['\"]list\\.html['\"]\\s*,\\s*\\{\\s*['\"]students['\"]\\s*:\\s*students\\s*\\}\\s*\\)", code)
	return false


func _get_query_validation_error(submission: Dictionary) -> String:
	var challenge_id := str(current_challenge.get("id", ""))
	if challenge_id in ["query_model", "query_guess_fields", "query_orm", "query_admin", "query_mvt"]:
		return str(_validate_syntax_submission(submission).get("error", ""))
	var files: Dictionary = submission.get("all_files", {})
	var source := str(submission.get("full_text", submission.get("player_typed_only", "")))
	if challenge_id == "query_guess_fields":
		source = str(files.get("models.py", source))
	var code := _strip_code_comments(source, "python")
	match challenge_id:
		"query_model":
			if not code.contains("class Student"):
				return "models.py: Keep the Student model class from the starter code."
			if not _markup_regex_matches("(?m)^[ \\t]+name\\s*=", code):
				return "models.py: Add the requested name attribute inside the Student model."
			if not code.contains("models.CharField"):
				return "models.py: Choose a model field suitable for bounded text."
			if not _markup_regex_matches("max_length\\s*=\\s*100", code):
				return "models.py: Set the text field's maximum length to the value required by the task."
			return "models.py: Check the field assignment syntax and keep it inside the Student model."
		"query_guess_fields":
			if not _markup_regex_matches("(?m)^[ \\t]+title\\s*=\\s*models\\.CharField\\s*\\(", code):
				return "models.py: The title needs a bounded text field."
			if not _markup_regex_matches("(?m)^[ \\t]+title\\s*=\\s*models\\.CharField\\s*\\(\\s*max_length\\s*=\\s*200\\s*\\)", code):
				return "models.py: Set the title field's maximum length to 200."
			if not _markup_regex_matches("(?m)^[ \\t]+synopsis\\s*=\\s*models\\.TextField\\s*\\(\\s*\\)", code):
				return "models.py: Store the synopsis as long-form text without a fixed maximum length."
			if not _markup_regex_matches("(?m)^[ \\t]+is_published\\s*=\\s*models\\.BooleanField\\s*\\(", code):
				return "models.py: Represent publication state with a Boolean model field."
			return "models.py: Check the three field declarations and their placement inside Book."
		"query_orm":
			if not code.contains("Student.objects"):
				return "views.py: Query through the Student model's manager."
			if not code.contains(".filter"):
				return "views.py: Use a filtering operation to select only matching students."
			if not _markup_regex_matches("grade\\s*=\\s*['\"]A['\"]", code):
				return "views.py: Apply the requested grade condition to the QuerySet."
			if not _markup_regex_matches("(?m)^[ \\t]+return\\s+Student\\.objects\\.filter", code):
				return "views.py: Return the filtered QuerySet from get_excellent_students."
			return "views.py: Check the filter call, grade lookup, and returned result."
		"query_admin":
			if not code.contains("admin.site"):
				return "admin.py: Use Django's admin site configuration."
			if not code.contains("register"):
				return "admin.py: Add the model-registration operation."
			if not _markup_regex_matches("admin\\.site\\.register\\s*\\(\\s*Student\\s*\\)", code):
				return "admin.py: Register the Student model imported by this file."
			return "admin.py: Check the registration call syntax and model argument."
		"query_mvt":
			if not _markup_regex_matches("(?m)^def\\s+list_students\\s*\\(\\s*request\\s*\\)\\s*:", code):
				return "views.py: Keep the list_students view and its request parameter."
			if not code.contains("Student.objects") or not code.contains(".all"):
				return "views.py: Retrieve the full Student collection from the model manager."
			if not _markup_regex_matches("(?m)^[ \\t]+students\\s*=\\s*Student\\.objects\\.all", code):
				return "views.py: Assign the retrieved records to the variable used by the provided context."
			if not _markup_regex_matches("(?m)^[ \\t]+return\\s+render\\s*\\(", code) or not code.contains("'students': students") and not code.contains("\"students\": students"):
				return "views.py: Pass the student collection through the render context to list.html."
			return "views.py: Check the view body, QuerySet assignment, and template context."
	return "Check the required Query exercise structure and try again."


func _get_view_validation_error(submission: Dictionary) -> String:
	var challenge_id := str(current_challenge.get("id", ""))
	var files: Dictionary = submission.get("all_files", {})
	var source := str(submission.get("full_text", submission.get("player_typed_only", "")))
	var clean_source := _strip_code_comments(source, "python")
	var command := str(submission.get("player_typed_only", source)).strip_edges().to_lower()
	var urls := _strip_code_comments(str(files.get("urls.py", "")), "python")
	var views := _strip_code_comments(str(files.get("views.py", "")), "python")
	var template := str(files.get("templates/home.html", ""))
	var lowered_template := template.to_lower()
	match challenge_id:
		"view_venv":
			if not command.contains("python") and not command.begins_with("py "):
				return "terminal.py: Start with the Python interpreter command."
			if not command.contains("-m"):
				return "terminal.py: Run the environment creator as a Python module."
			if not command.contains("venv"):
				return "terminal.py: Select Python's built-in virtual-environment module."
			if not command.ends_with("venv"):
				return "terminal.py: Include the requested environment folder name at the end."
			return "terminal.py: Check the interpreter, module option, and environment name."
		"view_activate_venv":
			if not command.contains("venv"):
				return "terminal.py: Activate the environment created in the previous step."
			if not command.contains("scripts"):
				return "terminal.py: On Windows, the activation script is inside the environment's Scripts folder."
			if not command.contains("activate"):
				return "terminal.py: Run the environment's activation script."
			return "terminal.py: Check the Windows path separators and activation script name."
		"view_pip_django":
			if not command.begins_with("pip"):
				return "terminal.py: Use Python's package installer to add a dependency."
			if not command.contains("install"):
				return "terminal.py: Add pip's package-install action."
			if not command.contains("django"):
				return "terminal.py: Name Django as the package to install."
			return "terminal.py: Check the package installation command and package name."
		"view_startproject":
			if not command.begins_with("django-admin"):
				return "terminal.py: Use Django's administrative command-line tool."
			if not command.contains("startproject"):
				return "terminal.py: Choose the command that creates a Django project scaffold."
			if not command.contains("mysite"):
				return "terminal.py: Use the project name requested by this exercise."
			return "terminal.py: Check the project-creation command and its project name."
		"view_cd_mysite":
			if not command.begins_with("cd "):
				return "terminal.py: Use the shell command for changing the current directory."
			if not command.contains("mysite"):
				return "terminal.py: Navigate into the project folder created in the previous step."
			return "terminal.py: Check that the directory command targets the project folder."
		"view_migrate":
			if not command.contains("manage.py"):
				return "terminal.py: Run this Django project task through manage.py."
			if not command.contains("migrate"):
				return "terminal.py: Choose the command that applies pending database migrations."
			return "terminal.py: Check the Python interpreter, manage.py, and migration command."
		"view_runserver":
			if not command.contains("manage.py"):
				return "terminal.py: Run the development-server command through manage.py."
			if not command.contains("runserver"):
				return "terminal.py: Choose Django's local development-server command."
			return "terminal.py: Check the Python interpreter, manage.py, and server command."
		"view_startapp":
			if not command.contains("manage.py"):
				return "terminal.py: Use the project's manage.py script to create an app."
			if not command.contains("startapp"):
				return "terminal.py: Choose the manage.py action for creating a Django app."
			if not command.ends_with("blog"):
				return "terminal.py: Include the requested app name as the final command argument."
			return "terminal.py: Check the command, app-creation action, and requested app name."
		"view_register_app":
			if not clean_source.contains("INSTALLED_APPS"):
				return "settings.py: Add the app configuration to Django's installed-apps setting."
			var list_open := clean_source.find("[", clean_source.find("INSTALLED_APPS"))
			if list_open < 0 or clean_source.find("]", list_open + 1) < 0:
				return "settings.py: Keep the installed-apps entries inside a complete list."
			var list_body := clean_source.substr(list_open, clean_source.find("]", list_open + 1) - list_open + 1)
			for required: String in ["django.contrib.admin", "django.contrib.auth", "django.contrib.contenttypes"]:
				if not list_body.contains(required):
					return "settings.py: Preserve the existing Django entries in INSTALLED_APPS while adding the app."
			if not list_body.contains("blog"):
				return "settings.py: Add the blog app's configuration entry inside INSTALLED_APPS."
			if not list_body.contains("apps"):
				return "settings.py: Refer to the app configuration through its apps module."
			if not list_body.contains("BlogConfig"):
				return "settings.py: Check the AppConfig class name and capitalization against blog/apps.py."
			return "settings.py: Check that the AppConfig dotted path is a quoted list entry."
		"view_urlpath":
			return _get_view_urlpath_validation_error(submission)
		"view_template":
			return _get_view_template_validation_error(submission)
		"view_static":
			if not _markup_regex_matches("(?m)^\\s*\\{%\\s*load\\s+static\\s*%\\}\\s*$", template):
				if not template.contains("{% load static %}"):
					return "templates/base.html: Load Django's static template library before using static asset tags."
				return "templates/base.html: Place the static-library load tag on its own line near the top of the template."
			if not lowered_template.contains("{% static"):
				return "templates/base.html: Reference static assets with Django's static template tag."
			return "templates/base.html: Check the static library tag and the asset reference that uses it."
		"view_generic_list":
			if not _markup_regex_matches("(?m)from\\s+django\\.views\\.generic\\s+import\\s+[^\\n]*\\bListView\\b", views):
				return "views.py: Import ListView from Django's generic view package."
			if not _markup_regex_matches("(?m)from\\s+\\.models\\s+import\\s+[^\\n]*\\bBook\\b", views):
				return "views.py: Import the Book model used by this list page."
			if not _markup_regex_matches("(?s)class\\s+BookListView\\s*\\(\\s*ListView\\s*\\)\\s*:[\\s\\S]*?model\\s*=\\s*Book", views):
				if not views.contains("ListView"):
					return "views.py: Use Django's generic view for displaying a collection of records."
				if not views.contains("class BookListView"):
					return "views.py: Define the requested BookListView class using the collection view."
				return "views.py: Set the generic view's model to Book inside the class body."
			if not _markup_regex_matches("(?m)path\\s*\\(\\s*['\"]books/['\"]\\s*,\\s*BookListView\\.as_view\\s*\\(\\s*\\)", urls):
				return "urls.py: Connect the books route to the class-based view's callable form."
			if not _markup_regex_matches("(?s)\\{%\\s*for\\s+book\\s+in\\s+object_list\\s*%\\}[\\s\\S]*?\\{\\{\\s*book\\.title\\s*\\}\\}[\\s\\S]*?\\{%\\s*endfor\\s*%\\}", str(files.get("templates/book_list.html", ""))):
				return "templates/book_list.html: Loop through the generic list context and display each book's title."
			return "Check views.py, urls.py, and templates/book_list.html for the list view, route, and loop."
		"view_generic_detail":
			if not _markup_regex_matches("(?m)from\\s+\\.views\\s+import\\s+[^\\n]*\\bBookDetailView\\b", urls):
				return "urls.py: Import the BookDetailView class that this route will call."
			if not _markup_regex_matches("(?m)path\\s*\\(\\s*['\"]book/<int:pk>/['\"]\\s*,\\s*BookDetailView\\.as_view\\s*\\(\\s*\\)", urls):
				if not urls.contains("<int:pk>"):
					return "urls.py: Capture the book's integer primary key in the detail route."
				return "urls.py: Connect the detail route to BookDetailView in class-based view form."
			return "urls.py: Check the book route, integer primary-key converter, and detail view target."
		"view_generic_create":
			if not _markup_regex_matches("(?m)from\\s+django\\.views\\.generic\\s+import\\s+[^\\n]*\\bCreateView\\b", views):
				return "views.py: Import the generic create view used by this form."
			if not _markup_regex_matches("(?m)from\\s+django\\.urls\\s+import\\s+[^\\n]*\\breverse_lazy\\b", views):
				return "views.py: Import Django's lazy URL resolver for the post-save destination."
			if not _markup_regex_matches("(?m)^\\s*fields\\s*=\\s*\\[\\s*['\"]name['\"]\\s*\\]", views):
				if not views.contains("fields"):
					return "views.py: Restrict the create form to the permitted model field."
				return "views.py: The create form's fields allowlist should contain only the requested field."
			if not _markup_regex_matches("(?m)^\\s*success_url\\s*=\\s*reverse_lazy\\s*\\(\\s*['\"]books['\"]\\s*\\)", views):
				if not views.contains("success_url"):
					return "views.py: Set the destination used after the record is created."
				return "views.py: Resolve the books destination lazily for the successful create redirect."
			return "views.py: Check the CreateView field allowlist and post-save destination."
	return ""


func _view_urlpath_submission_is_valid(submission: Dictionary) -> bool:
	return _get_view_urlpath_validation_error(submission).is_empty()


func _get_view_urlpath_validation_error(submission: Dictionary) -> String:
	var files: Dictionary = submission.get("all_files", {})
	if not files.has("urls.py"):
		return "urls.py: This required challenge file is missing."
	if not files.has("views.py"):
		return "views.py: This required challenge file is missing."
	if not files.has("templates/home.html"):
		return "templates/home.html: This required challenge file is missing."
	var urls := _strip_code_comments(str(files.get("urls.py", "")), "python")
	var views := _strip_code_comments(str(files.get("views.py", "")), "python")
	var template := _strip_code_comments(str(files.get("templates/home.html", "")), "html")
	var urls_pattern := "(?s)\\A\\s*from\\s+django\\.urls\\s+import\\s+path\\s*\\n\\s*from\\s+\\.\\s+import\\s+views\\s*\\n\\s*urlpatterns\\s*=\\s*\\[\\s*path\\s*\\(\\s*(['\"])home/\\1\\s*,\\s*views\\.home(?:\\s*,\\s*name\\s*=\\s*(['\"])home\\2)?\\s*\\)\\s*,?\\s*\\]\\s*\\Z"
	if not _markup_regex_matches(urls_pattern, urls):
		return "urls.py: Keep the two imports and one valid home/ route to views.home as the complete URL file."
	var views_pattern := "(?s)\\A\\s*from\\s+django\\.http\\s+import\\s+HttpResponse\\s*\\n\\s*def\\s+home\\s*\\(\\s*request\\s*\\)\\s*:\\s*\\n([ \\t]+)return\\s+HttpResponse\\s*\\(\\s*(['\"])Welcome!\\2\\s*\\)\\s*\\Z"
	if not _markup_regex_matches(views_pattern, views):
		return "views.py: Keep the HttpResponse import and home(request) returning the requested welcome response as the complete file."
	if not _markup_regex_matches("(?s)\\A\\s*<h1\\s*>\\s*Welcome!\\s*</h1>\\s*\\Z", template):
		return "templates/home.html: Keep the requested Welcome! heading as the complete template file."
	return ""


func _view_template_submission_is_valid(submission: Dictionary) -> bool:
	return _get_view_template_validation_error(submission).is_empty()


func _get_view_template_validation_error(submission: Dictionary) -> String:
	var files: Dictionary = submission.get("all_files", {})
	for file_name in ["views.py", "templates/home.html", "urls.py"]:
		if not files.has(file_name):
			return "%s: This required challenge file is missing." % file_name
	var views := _strip_code_comments(str(files.get("views.py", "")), "python")
	var template := _strip_code_comments(str(files.get("templates/home.html", "")), "html")
	var urls := _strip_code_comments(str(files.get("urls.py", "")), "python")
	var views_pattern := "(?s)\\A\\s*from\\s+django\\.shortcuts\\s+import\\s+render\\s*\\n\\s*def\\s+home\\s*\\(\\s*request\\s*\\)\\s*:\\s*\\n([ \\t]+)context\\s*=\\s*\\{\\s*(['\"])user\\2\\s*:\\s*\\{\\s*(['\"])name\\3\\s*:\\s*(['\"])Alice\\4\\s*,?\\s*\\}\\s*,?\\s*\\}\\s*\\n\\1return\\s+render\\s*\\(\\s*request\\s*,\\s*(['\"])home\\.html\\5\\s*,\\s*context\\s*\\)\\s*\\Z"
	if not _markup_regex_matches(views_pattern, views):
		if not _markup_regex_matches("(?m)^\\s*from\\s+django\\.shortcuts\\s+import\\s+[^\\n]*\\brender\\b", views):
			return "views.py: Import render from django.shortcuts."
		if not _markup_regex_matches("(?m)^\\s*def\\s+home\\s*\\(\\s*request\\s*\\)\\s*:", views):
			return "views.py: Define home(request) with the incoming request parameter."
		return "views.py: Keep the supplied user-name context and return render(request, 'home.html', context) as the complete view file."
	var urls_pattern := "(?s)\\A\\s*from\\s+django\\.urls\\s+import\\s+path\\s*\\n\\s*from\\s+\\.\\s+import\\s+views\\s*\\n\\s*urlpatterns\\s*=\\s*\\[\\s*path\\s*\\(\\s*(['\"])home/\\1\\s*,\\s*views\\.home(?:\\s*,\\s*name\\s*=\\s*(['\"])home\\2)?\\s*\\)\\s*,?\\s*\\]\\s*\\Z"
	if not _markup_regex_matches(urls_pattern, urls):
		return "urls.py: Keep the route imports and one home/ path to views.home as the complete URL file."
	var template_pattern := "(?is)\\A\\s*<html\\s*>\\s*<body\\s*>\\s*<h1\\s*>\\s*Welcome!\\s*</h1\\s*<p\\s*>\\s*Hello\\s*,\\s*\\{\\{\\s*user\\.name\\s*\\}\\}\\s*</p\\s*>\\s*</body\\s*>\\s*</html>\\s*\\Z"
	if not _markup_regex_matches(template_pattern, template):
		return "templates/home.html: Preserve the page scaffold and render user.name after the greeting comma inside its paragraph."
	return ""


func _get_syntax_validation_error(submission: Dictionary) -> String:
	var challenge_id := str(current_challenge.get("id", ""))
	var source := str(submission.get("full_text", submission.get("player_typed_only", "")))
	var code := _strip_code_comments(source, "python")
	match challenge_id:
		"syntax_loops":
			if not _markup_regex_matches("(?m)^\\s*for\\b", code):
				return "loops.py: Start a loop that iterates over a sequence."
			if not _markup_regex_matches("(?m)^\\s*for\\s+\\w+\\s+in\\b", code):
				return "loops.py: The loop header needs a variable and an iterable."
			if not _markup_regex_matches("range\\s*\\(\\s*5\\s*\\)", code):
				return "loops.py: The sequence must produce the five requested values."
			if not _markup_regex_matches("(?m)^\\s*for\\s+[^\\n]*:", code):
				return "loops.py: Finish the loop header before its body."
			if not _markup_regex_matches("print\\s*\\(", code):
				return "loops.py: The loop needs to output each value."
			var loop_line := _find_python_line(code, "for ")
			var print_line := _find_python_line(code, "print")
			if not loop_line.is_empty() and not print_line.is_empty() and not loop_line.contains("print") and _python_indent_width(print_line) <= _python_indent_width(loop_line):
				return "loops.py: The output statement must be indented inside the loop body."
			return "loops.py: Check the loop header, requested range, and output statement."
		"syntax_oop":
			if not _markup_regex_matches("(?m)^\\s*class\\s+Student\\b", code):
				return "student.py: Define the Student class before adding its behavior."
			if not _markup_regex_matches("def\\s+__init__\\s*\\(", code):
				return "student.py: The class needs an initializer method for new student objects."
			if not _markup_regex_matches("def\\s+__init__\\s*\\(\\s*self\\s*,\\s*name\\s*\\)\\s*:", code):
				return "student.py: Check the initializer parameters and make sure its header ends with a colon."
			if not _markup_regex_matches("self\\.name\\s*=\\s*name", code):
				return "student.py: Store the incoming name on the student instance."
			var class_line := _find_python_line(code, "class Student")
			var init_line := _find_python_line(code, "def __init__")
			var assignment_line := _find_python_line(code, "self.name")
			if not class_line.is_empty() and not init_line.is_empty() and _python_indent_width(init_line) <= _python_indent_width(class_line):
				return "student.py: Indent the initializer inside the Student class."
			if not init_line.is_empty() and not assignment_line.is_empty() and _python_indent_width(assignment_line) <= _python_indent_width(init_line):
				return "student.py: Indent the name assignment inside the initializer body."
			return "student.py: Check that the initializer and instance assignment are inside the class."
		"syntax_requests":
			if not code.contains("requests.get"):
				return "api_call.py: Use the requests library's retrieval method."
			if not code.contains("https://api.example.com/data"):
				return "api_call.py: The request must target the data URL supplied in the instructions."
			if not _markup_regex_matches("(?m)^\\s*response\\s*=", code):
				return "api_call.py: Save the returned result in the response variable."
			return "api_call.py: Check the request call and its assigned response."
	return ""


func _validate_syntax_submission(submission: Dictionary) -> Dictionary:
	var challenge_id := str(current_challenge.get("id", ""))
	var file_name := str(current_challenge.get("file_name", "code.py"))
	var submitted_files: Dictionary = submission.get("all_files", {})
	var source := str(submitted_files.get(file_name, submission.get("raw_full_text", submission.get("full_text", ""))))
	var comment_regex := RegEx.new()
	if comment_regex.compile("(?m)#.*$") != OK:
		return {"valid": false, "error": "%s: Could not check Python comments." % file_name}
	var uncommented := comment_regex.sub(source, "", true)
	var lines: Array[String] = []
	for raw_line in uncommented.split("\n"):
		if not str(raw_line).strip_edges().is_empty():
			lines.append(str(raw_line))
	match challenge_id:
		"syntax_loops":
			if lines.size() == 1:
				var loop_name := _markup_regex_capture("^for\\s+([A-Za-z_]\\w*)\\s+in\\s+range\\s*\\(\\s*5\\s*\\)\\s*:", lines[0].strip_edges(), 1)
				if not loop_name.is_empty() and _python_visual_indent_width(lines[0]) == 0 and _markup_regex_matches("^for\\s+" + loop_name + "\\s+in\\s+range\\s*\\(\\s*5\\s*\\)\\s*:\\s+print\\s*\\(\\s*" + loop_name + "\\s*\\)\\s*$", lines[0].strip_edges()):
					return {"valid": true, "error": ""}
			if lines.size() == 2:
				var variable := _markup_regex_capture("^for\\s+([A-Za-z_]\\w*)\\s+in\\s+range\\s*\\(\\s*5\\s*\\)\\s*:$", lines[0].strip_edges(), 1)
				if not variable.is_empty() and _python_visual_indent_width(lines[0]) == 0 and _python_visual_indent_width(lines[1]) > 0 and _markup_regex_matches("^\\s+print\\s*\\(\\s*" + variable + "\\s*\\)\\s*$", lines[1]):
					return {"valid": true, "error": ""}
			if lines.is_empty() or not _markup_regex_matches("^for\\b", lines[0].strip_edges()):
				return {"valid": false, "error": "%s: Start with a top-level for loop." % file_name}
			if lines.size() < 2 or _python_visual_indent_width(lines[1]) == 0:
				return {"valid": false, "error": "%s: IndentationError: indent the print statement inside the loop." % file_name}
			return {"valid": false, "error": "%s: Use range(5) and print the loop variable as the loop's only body statement." % file_name}
		"syntax_oop":
			if lines.is_empty() or not _markup_regex_matches("^class\\s+Student\\s*:\\s*$", lines[0].strip_edges()) or _python_visual_indent_width(lines[0]) != 0:
				return {"valid": false, "error": "%s: Define the Student class at the top level." % file_name}
			if lines.size() < 2 or not _markup_regex_matches("^\\s+def\\s+__init__\\s*\\(\\s*self\\s*,\\s*name\\s*\\)\\s*:$", lines[1]):
				return {"valid": false, "error": "%s: Add __init__(self, name) as a method inside Student." % file_name}
			if lines.size() < 3 or not _markup_regex_matches("^\\s+self\\.name\\s*=\\s*name\\s*$", lines[2]):
				return {"valid": false, "error": "%s: Store the constructor parameter with self.name = name." % file_name}
			if lines.size() != 3 or _python_visual_indent_width(lines[1]) == 0 or _python_visual_indent_width(lines[2]) <= _python_visual_indent_width(lines[1]):
				return {"valid": false, "error": "%s: IndentationError: indent __init__ inside the class and self.name inside __init__; remove unrelated statements." % file_name}
			return {"valid": true, "error": ""}
		"query_model":
			if lines.is_empty():
				return {"valid": false, "error": "%s: Keep the Django models import and complete Student model." % file_name}
			var has_import := _markup_regex_matches("^from\\s+django\\.db\\s+import\\s+models\\s*$", lines[0].strip_edges())
			has_import = has_import or _markup_regex_matches("^import\\s+django\\.db\\.models\\s+as\\s+models\\s*$", lines[0].strip_edges())
			if lines.is_empty() or not has_import or _python_visual_indent_width(lines[0]) != 0:
				return {"valid": false, "error": "%s: Keep the top-level Django models import in the complete file." % file_name}
			if lines.size() < 2 or _python_visual_indent_width(lines[1]) != 0 or not _markup_regex_matches("^class\\s+Student\\s*\\(\\s*models\\.Model\\s*\\)\\s*:\\s*$", lines[1].strip_edges()):
				return {"valid": false, "error": "%s: Define Student as a top-level subclass of models.Model." % file_name}
			if lines.size() < 3 or _python_visual_indent_width(lines[2]) == 0 or not _markup_regex_matches("^\\s+name\\s*=\\s*models\\.CharField\\s*\\(\\s*max_length\\s*=\\s*100\\s*\\)\\s*$", lines[2]):
				return {"valid": false, "error": "%s: Inside Student, set name to models.CharField(max_length=100)." % file_name}
			if lines.size() != 3:
				return {"valid": false, "error": "%s: Keep the complete exercise to its import, Student model, and requested name field." % file_name}
			return {"valid": true, "error": ""}
		"query_guess_fields":
			if lines.is_empty():
				return {"valid": false, "error": "%s: Restore the models import, Book model, and all three field declarations." % file_name}
			var has_models_import := _markup_regex_matches("^from\\s+django\\.db\\s+import\\s+models\\s*$", lines[0].strip_edges())
			has_models_import = has_models_import or _markup_regex_matches("^import\\s+django\\.db\\.models\\s+as\\s+models\\s*$", lines[0].strip_edges())
			if not has_models_import or _python_visual_indent_width(lines[0]) != 0:
				return {"valid": false, "error": "%s: Keep the Django models import at the top level." % file_name}
			if lines.size() < 2 or _python_visual_indent_width(lines[1]) != 0 or not _markup_regex_matches("^class\\s+Book\\s*\\(\\s*models\\.Model\\s*\\)\\s*:\\s*$", lines[1].strip_edges()):
				return {"valid": false, "error": "%s: Define Book as a top-level subclass of models.Model." % file_name}
			var seen_fields := {"title": false, "synopsis": false, "is_published": false}
			var field_indent := -1
			for index in range(2, lines.size()):
				var field_line := lines[index]
				var current_indent := _python_visual_indent_width(field_line)
				if current_indent == 0:
					return {"valid": false, "error": "%s, line %d: IndentationError: indent model fields inside the Book class." % [file_name, index + 1]}
				if field_indent < 0:
					field_indent = current_indent
				elif current_indent != field_indent:
					return {"valid": false, "error": "%s, line %d: IndentationError: align all Book model fields at the same indentation level." % [file_name, index + 1]}
				var field_id := ""
				if _markup_regex_matches("^\\s*title\\s*=\\s*models\\.CharField\\s*\\(\\s*max_length\\s*=\\s*200\\s*\\)\\s*$", field_line):
					field_id = "title"
				elif _markup_regex_matches("^\\s*synopsis\\s*=\\s*models\\.TextField\\s*\\(\\s*\\)\\s*$", field_line):
					field_id = "synopsis"
				elif _markup_regex_matches("^\\s*is_published\\s*=\\s*models\\.BooleanField\\s*\\(\\s*(?:default\\s*=\\s*False\\s*)?\\)\\s*$", field_line):
					field_id = "is_published"
				if field_id.is_empty():
					return {"valid": false, "error": "%s, line %d: Use the requested field type and settings for title, synopsis, or is_published." % [file_name, index + 1]}
				if bool(seen_fields[field_id]):
					return {"valid": false, "error": "%s, line %d: The %s field is declared more than once." % [file_name, index + 1, field_id]}
				seen_fields[field_id] = true
			if lines.size() != 5 or not bool(seen_fields["title"]) or not bool(seen_fields["synopsis"]) or not bool(seen_fields["is_published"]):
				return {"valid": false, "error": "%s: Include all three requested fields exactly once and remove unrelated statements." % file_name}
			return {"valid": true, "error": ""}
		"query_orm":
			if lines.size() != 3 or not _markup_regex_matches("^from\\s+\\.models\\s+import\\s+Student\\s*$", lines[0].strip_edges()):
				return {"valid": false, "error": "%s: Keep the Student model import and complete view in this file." % file_name}
			if _python_visual_indent_width(lines[0]) != 0 or _python_visual_indent_width(lines[1]) != 0 or not _markup_regex_matches("^def\\s+get_excellent_students\\s*\\(\\s*\\)\\s*:\\s*$", lines[1].strip_edges()):
				return {"valid": false, "error": "%s: Define get_excellent_students() at the top level." % file_name}
			if _python_visual_indent_width(lines[2]) == 0 or not _markup_regex_matches("^\\s+return\\s+Student\\.objects\\.filter\\s*\\(\\s*grade\\s*=\\s*(['\"]A['\"])\\s*\\)\\s*$", lines[2]):
				return {"valid": false, "error": "%s: Return the Student QuerySet filtered to grade A from the view." % file_name}
			return {"valid": true, "error": ""}
		"query_admin":
			if lines.size() != 3:
				return {"valid": false, "error": "%s: Keep both required imports and one Student registration call." % file_name}
			var has_admin_import := false
			var has_student_import := false
			var has_registration := false
			for index in range(lines.size()):
				var line := lines[index].strip_edges()
				if _python_visual_indent_width(lines[index]) != 0:
					return {"valid": false, "error": "%s, line %d: Keep imports and registration at the top level." % [file_name, index + 1]}
				if _markup_regex_matches("^from\\s+django\\.contrib\\s+import\\s+admin\\s*$", line):
					has_admin_import = true
				elif _markup_regex_matches("^from\\s+\\.models\\s+import\\s+Student\\s*$", line):
					has_student_import = true
				elif _markup_regex_matches("^admin\\.site\\.register\\s*\\(\\s*Student\\s*\\)\\s*$", line):
					has_registration = true
				else:
					return {"valid": false, "error": "%s, line %d: Keep the admin imports and register the imported Student model." % [file_name, index + 1]}
			if not has_admin_import:
				return {"valid": false, "error": "%s: Import admin from django.contrib." % file_name}
			if not has_student_import:
				return {"valid": false, "error": "%s: Import Student from the local models module." % file_name}
			if not has_registration:
				return {"valid": false, "error": "%s: Register Student with admin.site.register(Student)." % file_name}
			return {"valid": true, "error": ""}
		"query_mvt":
			if lines.size() != 5:
				return {"valid": false, "error": "%s: Keep both imports, the list_students view, the QuerySet assignment, and its render response." % file_name}
			if not _markup_regex_matches("^from\\s+django\\.shortcuts\\s+import\\s+render\\s*$", lines[0].strip_edges()) or _python_visual_indent_width(lines[0]) != 0:
				return {"valid": false, "error": "%s: Import render from django.shortcuts at the top level." % file_name}
			if not _markup_regex_matches("^from\\s+\\.models\\s+import\\s+Student\\s*$", lines[1].strip_edges()) or _python_visual_indent_width(lines[1]) != 0:
				return {"valid": false, "error": "%s: Import Student from the local models module." % file_name}
			if _python_visual_indent_width(lines[2]) != 0 or not _markup_regex_matches("^def\\s+list_students\\s*\\(\\s*request\\s*\\)\\s*:\\s*$", lines[2].strip_edges()):
				return {"valid": false, "error": "%s: Define list_students(request) after the imports." % file_name}
			var body_indent := _python_visual_indent_width(lines[3])
			if body_indent == 0 or not _markup_regex_matches("^\\s+students\\s*=\\s*Student\\.objects\\.all\\s*\\(\\s*\\)\\s*$", lines[3]):
				return {"valid": false, "error": "%s: IndentationError or missing QuerySet assignment: set students to Student.objects.all() inside the view." % file_name}
			if _python_visual_indent_width(lines[4]) != body_indent or not _markup_regex_matches("^\\s+return\\s+render\\s*\\(\\s*request\\s*,\\s*(['\"]list\\.html['\"])\\s*,\\s*\\{\\s*(['\"]students['\"])\\s*:\\s*students\\s*\\}\\s*\\)\\s*$", lines[4]):
				return {"valid": false, "error": "%s: Keep the render response and pass the students QuerySet under the students context key." % file_name}
			return {"valid": true, "error": ""}
		"syntax_requests":
			if lines.is_empty() or not _markup_regex_matches("^import\\s+requests\\s*$", lines[0].strip_edges()) or _python_visual_indent_width(lines[0]) != 0:
				return {"valid": false, "error": "%s: Keep the top-level import requests statement." % file_name}
			if lines.size() < 2 or _python_visual_indent_width(lines[1]) != 0:
				return {"valid": false, "error": "%s: Assign requests.get with the supplied URL to response." % file_name}
			if not _markup_regex_matches("^response\\s*=\\s*requests\\.get\\s*\\(\\s*(['\"]https://api\\.example\\.com/data['\"])\\s*\\)\\s*$", lines[1]):
				return {"valid": false, "error": "%s: Assign requests.get with the supplied URL to response." % file_name}
			if lines.size() != 2:
				return {"valid": false, "error": "%s: Keep the complete exercise to the required import and response assignment." % file_name}
			return {"valid": true, "error": ""}
	return {"valid": false, "error": "%s: No complete-program check is configured for this Python challenge." % file_name}


func _python_visual_indent_width(line: String) -> int:
	var column := 0
	for index in range(line.length()):
		var character := line.substr(index, 1)
		if character == " ":
			column += 1
		elif character == "\t":
			column += 8 - (column % 8)
		else:
			break
	return column


func _find_python_line(source: String, fragment: String) -> String:
	for line: String in source.split("\n"):
		if line.contains(fragment):
			return line
	return ""


func _python_indent_width(line: String) -> int:
	var leading := line.length() - line.strip_edges(true, false).length()
	return line.substr(0, leading).replace("\t", "    ").length()


func _get_markup_validation_error(submission: Dictionary) -> String:
	var challenge_id := str(current_challenge.get("id", ""))
	var source := str(submission.get("full_text", submission.get("player_typed_only", "")))
	var normalized := source.to_lower()
	match challenge_id:
		"markup_web_basics":
			var submitted_request := str(submission.get("player_typed_only", "")).strip_edges()
			if submitted_request.is_empty():
				submitted_request = source.strip_edges()
			var request_line := submitted_request.to_upper()
			if not request_line.begins_with("GET "):
				return "request.txt: Use a method that retrieves a page for this request."
			if not request_line.contains("/HOME/"):
				return "request.txt: The request needs to target the homepage route."
			if not request_line.contains("HTTP/1.1"):
				return "request.txt: Include the HTTP protocol version after the route."
			return "request.txt: Check the request-line format and spacing."
		"markup_html":
			if not normalized.contains("<body") or not normalized.contains("</body>"):
				return "index.html: Add a body element and place the visible page content inside it."
			if not _markup_regex_matches("(?is)<h1\\b[^>]*>\\s*hello\\s*</h1>", source):
				return "index.html: The main heading is missing or its text does not match the requested title."
			if not _markup_regex_matches("(?is)<p\\b[^>]*>\\s*world\\s*</p>", source):
				return "index.html: Add the requested supporting text as a paragraph."
			return "index.html: Check that the HTML elements are properly opened and closed."
		"markup_css":
			if not _markup_css_has_value(source, ".box", "margin", "20px"):
				return "style.css: The .box rule is missing its required outside spacing declaration."
			if not _markup_css_has_value(source, ".box", "padding", "10px"):
				return "style.css: The .box rule is missing its required inside spacing declaration."
			return "style.css: Check that the .box rule uses valid property: value; declarations."
		"markup_flexbox":
			if not _markup_css_has_value(source, ".container", "display", "flex"):
				return "layout.css: The .container rule must establish a flex layout before its items can be aligned."
			if not _markup_css_has_value(source, ".container", "justify-content", "center"):
				return "layout.css: The .container rule does not center its items along the flex main axis."
			return "layout.css: Check that both declarations are inside the .container rule."
		"markup_responsive":
			if not normalized.contains("@media"):
				return "responsive.css: Add a media query so the layout can change on smaller screens."
			if not normalized.contains("max-width") or not normalized.contains("600px"):
				return "responsive.css: The media query must use the requested maximum screen width."
			if not normalized.contains("{") or not normalized.contains("}"):
				return "responsive.css: The media query block needs matching opening and closing braces."
			return "responsive.css: Check the media query condition and block syntax."
	return ""


func _validate_markup_submission(submission: Dictionary) -> Dictionary:
	var challenge_id := str(current_challenge.get("id", ""))
	var source := str(submission.get("full_text", submission.get("player_typed_only", "")))
	match challenge_id:
		"markup_web_basics":
			var request_lines: Array[String] = []
			for raw_line in source.split("\n"):
				var line := str(raw_line).strip_edges()
				if line.is_empty() or line.begins_with("#"):
					continue
				request_lines.append(line)
			if request_lines.size() == 1 and _markup_regex_matches("(?i)^GET\\s+/home/\\s+HTTP/1\\.1$", request_lines[0]):
				return {"valid": true, "error": ""}
			return {"valid": false, "error": _get_markup_validation_error(submission)}
		"markup_html":
			if _markup_html_document_is_valid(source):
				return {"valid": true, "error": ""}
			return {"valid": false, "error": _get_markup_validation_error(submission)}
		"markup_css", "markup_flexbox", "markup_responsive":
			var uncommented := _remove_markup_comments(source, "css")
			if not _css_rule_list_is_valid(uncommented):
				return {"valid": false, "error": _get_markup_validation_error(submission)}
			if challenge_id == "markup_css" and _markup_css_has_value(uncommented, ".box", "margin", "20px") and _markup_css_has_value(uncommented, ".box", "padding", "10px"):
				return {"valid": true, "error": ""}
			if challenge_id == "markup_flexbox" and _markup_css_has_value(uncommented, ".container", "display", "flex") and _markup_css_has_value(uncommented, ".container", "justify-content", "center"):
				return {"valid": true, "error": ""}
			if challenge_id == "markup_responsive" and _markup_regex_matches("(?is)@media\\s*\\(\\s*max-width\\s*:\\s*600px\\s*\\)\\s*\\{", uncommented):
				return {"valid": true, "error": ""}
			return {"valid": false, "error": _get_markup_validation_error(submission)}
	return {"valid": false, "error": "The markup validator is not configured for this challenge."}


func _remove_markup_comments(source: String, language: String) -> String:
	var comment_pattern := "(?s)<!--.*?-->" if language == "html" else "(?s)/\\*.*?\\*/"
	var comment_regex := RegEx.new()
	if comment_regex.compile(comment_pattern) != OK:
		return source
	return comment_regex.sub(source, "", true)


func _markup_html_document_is_valid(source: String) -> bool:
	var uncommented := _remove_markup_comments(source, "html")
	if not _markup_regex_matches("(?i)<!doctype\\s+html\\s*>", uncommented):
		return false
	if not _markup_regex_matches("(?is)<title>\\s*My Page\\s*</title>", uncommented):
		return false
	var body_content := _markup_regex_capture("(?is)<body\\b[^>]*>(.*?)</body\\s*>", uncommented, 1)
	if body_content.is_empty():
		return false
	if not _markup_regex_matches("(?is)<h1\\b[^>]*>\\s*Hello\\s*</h1>", body_content):
		return false
	if not _markup_regex_matches("(?is)<p\\b[^>]*>\\s*World\\s*</p>", body_content):
		return false
	var tag_regex := RegEx.new()
	if tag_regex.compile("(?is)<(/?)([a-z][a-z0-9:-]*)\\b[^>]*>") != OK:
		return false
	var tag_matches := tag_regex.search_all(uncommented)
	var tag_stack: Array[String] = []
	var void_tags := ["area", "base", "br", "col", "embed", "hr", "img", "input", "link", "meta", "param", "source", "track", "wbr"]
	var html_count := 0
	var head_count := 0
	var head_closed := false
	var body_count := 0
	var title_count := 0
	for tag_match in tag_matches:
		var is_closing := tag_match.get_string(1) == "/"
		var tag_name := tag_match.get_string(2).to_lower()
		if is_closing:
			if tag_stack.is_empty() or tag_stack[-1] != tag_name:
				return false
			tag_stack.pop_back()
			if tag_name == "head":
				head_closed = true
			continue
		if tag_name == "html":
			html_count += 1
			if html_count != 1 or not tag_stack.is_empty():
				return false
		elif tag_name == "head":
			head_count += 1
			if head_count != 1 or tag_stack.is_empty() or tag_stack[-1] != "html":
				return false
		elif tag_name == "body":
			body_count += 1
			if body_count != 1 or not head_closed or tag_stack.is_empty() or tag_stack[-1] != "html":
				return false
		elif tag_name == "title":
			title_count += 1
			if tag_stack.is_empty() or tag_stack[-1] != "head":
				return false
		var full_tag := tag_match.get_string().strip_edges()
		if tag_name not in void_tags and not full_tag.ends_with("/>"):
			tag_stack.append(tag_name)
	var doctype_regex := RegEx.new()
	doctype_regex.compile("(?i)<!doctype\\s+html\\s*>")
	var without_doctype := doctype_regex.sub(uncommented, "", true)
	var tags_removed := tag_regex.sub(without_doctype, "", true)
	return tag_stack.is_empty() and html_count == 1 and head_count == 1 and body_count == 1 and title_count == 1 and not tags_removed.contains("<") and not tags_removed.contains(">")


func _css_rule_list_is_valid(source: String) -> bool:
	var remaining := source.strip_edges()
	while not remaining.is_empty():
		var opening_brace := remaining.find("{")
		if opening_brace < 0:
			return false
		var prelude := remaining.substr(0, opening_brace).strip_edges()
		if prelude.is_empty():
			return false
		var closing_brace := _css_matching_brace(remaining, opening_brace)
		if closing_brace < 0:
			return false
		var body := remaining.substr(opening_brace + 1, closing_brace - opening_brace - 1)
		if prelude.begins_with("@"):
			if not prelude.begins_with("@media") or not _markup_regex_matches("(?i)^@media\\s*\\([^()]+\\)$", prelude):
				return false
			if not body.strip_edges().is_empty() and not _css_rule_list_is_valid(body):
				return false
		elif not _css_declarations_are_valid(body):
			return false
		remaining = remaining.substr(closing_brace + 1).strip_edges()
	return true


func _css_matching_brace(source: String, opening_brace: int) -> int:
	var depth := 0
	for index in range(opening_brace, source.length()):
		var character := source.substr(index, 1)
		if character == "{":
			depth += 1
		elif character == "}":
			depth -= 1
			if depth == 0:
				return index
	return -1


func _css_declarations_are_valid(source: String) -> bool:
	for raw_declaration in source.split(";"):
		var declaration := str(raw_declaration).strip_edges()
		if declaration.is_empty():
			continue
		var colon_index := declaration.find(":")
		if colon_index <= 0:
			return false
		var property_name := declaration.substr(0, colon_index).strip_edges()
		var property_value := declaration.substr(colon_index + 1).strip_edges()
		if not _markup_regex_matches("^-?[A-Za-z][A-Za-z0-9-]*$", property_name) or property_value.is_empty():
			return false
		if property_value.contains("{") or property_value.contains("}"):
			return false
	return true


func _markup_css_has_value(source: String, selector: String, property_name: String, expected_value: String) -> bool:
	var lowered := source.to_lower()
	var selector_index := lowered.find(selector.to_lower())
	if selector_index < 0:
		return false
	var opening_brace := lowered.find("{", selector_index + selector.length())
	var closing_brace := lowered.find("}", opening_brace + 1) if opening_brace >= 0 else -1
	if opening_brace < 0 or closing_brace < 0:
		return false
	var declarations := lowered.substr(opening_brace + 1, closing_brace - opening_brace - 1).split(";")
	for declaration: String in declarations:
		var pair := declaration.split(":", false, 2)
		if pair.size() == 2 and pair[0].strip_edges() == property_name.to_lower() and pair[1].strip_edges() == expected_value.to_lower():
			return true
	return false


func _markup_regex_matches(pattern: String, source: String) -> bool:
	var regex := RegEx.new()
	if regex.compile(pattern) != OK:
		return false
	return regex.search(source) != null


func _markup_regex_capture(pattern: String, source: String, capture_index: int = 0) -> String:
	var regex := RegEx.new()
	if regex.compile(pattern) != OK:
		return ""
	var match_result := regex.search(source)
	if match_result == null:
		return ""
	return match_result.get_string(capture_index)


func _check_indentation_warning(submission: Dictionary, expected_answers) -> String:
	var topic = current_challenge.get("topic", "python")
	if topic not in ["python", "django"]:
		return ""  # Only warn for Python/Django

	if expected_answers is Dictionary and submission.has("all_files"):
		var all_files = submission["all_files"]
		for file_name in expected_answers.keys():
			if not file_name.ends_with(".py"):
				continue
			var file_content = str(all_files.get(file_name, ""))
			var structure_error := _check_expected_python_indentation(file_content, expected_answers[file_name], str(file_name))
			if not structure_error.is_empty():
				return structure_error
			for answer in expected_answers[file_name]:
				var ans = str(answer)
				for ans_line in ans.split("\n"):
					if ans_line.begins_with("    ") or ans_line.begins_with("\t"):
						var stripped_ans = ans_line.strip_edges()
						for line in file_content.split("\n"):
							if line.strip_edges() == stripped_ans and not line.begins_with("    ") and not line.begins_with("\t"):
								return str(file_name) + ": This statement belongs inside a Python block and needs indentation."
	else:
		var player_text = submission.get("player_typed_only", "")
		var full_text = submission.get("full_text", "")
		var text_to_check = player_text if player_text != "" else full_text
		var active_file := str(current_challenge.get("active_file", ""))
		var structure_error := _check_expected_python_indentation(full_text, expected_answers, active_file)
		if not structure_error.is_empty():
			return structure_error
		for answer in expected_answers:
			var ans = str(answer)
			for ans_line in ans.split("\n"):
				if ans_line.begins_with("    ") or ans_line.begins_with("\t"):
					var stripped_ans = ans_line.strip_edges()
					for line in text_to_check.split("\n"):
						if line.strip_edges() == stripped_ans:
							if not line.begins_with("    ") and not line.begins_with("\t"):
								return active_file + ": This statement belongs inside a Python block and needs indentation." if not active_file.is_empty() else "Correct logic, but Python relies on indentation. This line would need to be indented inside its block."

		var top_level_indent_error := _find_unexpected_top_level_indent(full_text, expected_answers)
		if not top_level_indent_error.is_empty():
			return active_file + ": " + top_level_indent_error if not active_file.is_empty() else top_level_indent_error

	return ""


func _check_expected_python_indentation(source: String, expected_answers, file_name: String = "") -> String:
	if not expected_answers is Array:
		return ""
	var actual_lines := _strip_code_comments(source, "python").split("\n")
	for raw_answer in expected_answers:
		var expected_lines := _strip_code_comments(str(raw_answer), "python").split("\n")
		var meaningful_expected: Array[String] = []
		for raw_line in expected_lines:
			if not str(raw_line).strip_edges().is_empty():
				meaningful_expected.append(str(raw_line))
		if meaningful_expected.size() < 2:
			continue

		# Match the answer's meaningful lines in order, keeping their original
		# leading whitespace so relative block depth can be checked.
		var matched_actual: Array[String] = []
		var next_actual_index := 0
		var complete_match := true
		for expected_line in meaningful_expected:
			var expected_text := _normalize_whitespace(expected_line.strip_edges())
			var found := false
			while next_actual_index < actual_lines.size():
				var actual_line := str(actual_lines[next_actual_index])
				next_actual_index += 1
				if _normalize_whitespace(actual_line.strip_edges()) == expected_text:
					matched_actual.append(actual_line)
					found = true
					break
			if not found:
				complete_match = false
				break
		if not complete_match or matched_actual.size() != meaningful_expected.size():
			continue

		for index in range(1, meaningful_expected.size()):
			var expected_delta := _python_indent_columns(meaningful_expected[index]) - _python_indent_columns(meaningful_expected[index - 1])
			var actual_delta := _python_indent_columns(matched_actual[index]) - _python_indent_columns(matched_actual[index - 1])
			if (expected_delta > 0 and actual_delta <= 0) or (expected_delta < 0 and actual_delta >= 0) or (expected_delta == 0 and actual_delta != 0):
				var location := file_name + ": " if not file_name.is_empty() else ""
				return location + "The indentation levels do not match the code blocks. A method body must be indented farther than its def line, and nested statements must keep that structure."
	return ""


func _python_indent_columns(line: String) -> int:
	var columns := 0
	for character in line:
		if character == " ":
			columns += 1
		elif character == "\t":
			columns += 8 - (columns % 8)
		else:
			break
	return columns


func _find_unexpected_top_level_indent(full_text: String, expected_answers) -> String:
	if current_challenge.get("topic", "python") not in ["python", "django"] or not expected_answers is Array:
		return ""
	# A list item in settings.py is allowed to be indented even though it is not
	# inside a Python block. The scaffolded INSTALLED_APPS list is the context
	# for this answer, so do not mistake its formatting for top-level block code.
	var challenge_id := str(current_challenge.get("id", ""))
	if challenge_id == "view_register_app":
		return ""
	var starter := ""
	for raw_line in current_challenge.get("code_lines", []):
		starter += str(raw_line) + "\n"
	if starter.is_empty():
		starter = str(current_challenge.get("starter_code", ""))
	var clean_starter := _strip_code_comments(starter, "python")
	var last_starter_line := ""
	var bracket_depth := 0
	for raw_starter_line in clean_starter.split("\n"):
		var line := str(raw_starter_line).strip_edges()
		if line.is_empty():
			continue
		last_starter_line = line
		bracket_depth += line.count("(") + line.count("[") + line.count("{")
		bracket_depth -= line.count(")") + line.count("]") + line.count("}")
	# A trailing block header needs an indented answer; an open bracket allows
	# flexible continuation indentation. Their indentation is checked separately.
	if bracket_depth > 0 or last_starter_line.ends_with(":"):
		return ""

	var submitted_lines := _strip_code_comments(full_text, "python").split("\n")
	for raw_answer in expected_answers:
		var answer_lines := _strip_code_comments(str(raw_answer), "python").split("\n")
		var first_answer_line := ""
		for answer_line in answer_lines:
			if not str(answer_line).strip_edges().is_empty():
				first_answer_line = str(answer_line)
				break
		if first_answer_line.is_empty() or first_answer_line.begins_with(" ") or first_answer_line.begins_with("\t"):
			continue
		var normalized_answer_line := _normalize_whitespace(first_answer_line.strip_edges())
		for submitted_line in submitted_lines:
			var actual_line := str(submitted_line)
			if _normalize_whitespace(actual_line.strip_edges()) == normalized_answer_line:
				if actual_line.begins_with(" ") or actual_line.begins_with("\t"):
					return "This Python statement belongs at the top level. Remove the leading tabs or spaces."
	return ""

func _normalize_whitespace(text: String) -> String:
	# Collapse all whitespace sequences into single spaces
	var result = ""
	var prev_was_space = false
	for c in text:
		if c == ' ' or c == '\t' or c == '\n':
			if not prev_was_space:
				result += " "
				prev_was_space = true
		else:
			result += c
			prev_was_space = false
	return result.strip_edges()

func _starter_imports_are_preserved(submission: Dictionary) -> bool:
	var starter_files: Dictionary = current_challenge.get("files", {})
	var submitted_files: Dictionary = submission.get("all_files", {})
	var required_imports: Array[Dictionary] = []

	if not starter_files.is_empty():
		for file_name in starter_files.keys():
			for raw_line in str(starter_files[file_name]).split("\n"):
				var line := raw_line.strip_edges()
				if line.begins_with("import ") or line.begins_with("from "):
					required_imports.append({"file": str(file_name), "line": line})
	else:
		var starter_lines: Array = current_challenge.get("code_lines", [])
		var starter_text := ""
		for starter_line in starter_lines:
			starter_text += str(starter_line) + "\n"
		if starter_text.is_empty():
			starter_text = str(current_challenge.get("starter_code", ""))
		for raw_line in starter_text.split("\n"):
			var line := raw_line.strip_edges()
			if line.begins_with("import ") or line.begins_with("from "):
				required_imports.append({"file": "", "line": line})

	for required in required_imports:
		var file_name: String = required["file"]
		var source := str(submitted_files.get(file_name, "")) if file_name != "" else str(submission.get("full_text", ""))
		var found := false
		for submitted_line in source.split("\n"):
			if _normalize_whitespace(str(submitted_line)) == _normalize_whitespace(str(required["line"])):
				found = true
				break
		if not found:
			return false
	return true

func _file_scaffolds_are_preserved(submission: Dictionary, expected_answers) -> bool:
	var starter_files: Dictionary = current_challenge.get("files", {})
	if starter_files.is_empty():
		return true
	var submitted_files: Dictionary = submission.get("all_files", {})

	for file_name in starter_files.keys():
		var language := "python"
		if str(file_name).ends_with(".html"):
			language = "html"
		elif str(file_name).ends_with(".css"):
			language = "css"
		var starter_text := _strip_code_comments(str(starter_files[file_name]), language)
		var submitted_text := _strip_code_comments(str(submitted_files.get(file_name, "")), language)
		var submitted_lines: Array[String] = []
		for raw_submitted_line in submitted_text.split("\n"):
			var submitted_line := _normalize_answer_semantics(str(raw_submitted_line).strip_edges(), language)
			if not submitted_line.is_empty():
				submitted_lines.append(submitted_line)

		var answer_fragments: Array[String] = []
		var file_answers = expected_answers.get(file_name, []) if expected_answers is Dictionary else []
		for raw_answer in file_answers:
			var answer_text := _strip_code_comments(str(raw_answer), language).strip_edges()
			var compact_answer := _normalize_answer_semantics(answer_text, language)
			if not compact_answer.is_empty():
				answer_fragments.append(compact_answer)

		for raw_starter_line in starter_text.split("\n"):
			var starter_line := _normalize_answer_semantics(str(raw_starter_line).strip_edges(), language)
			if starter_line.is_empty():
				continue
			var replaceable_scaffold_lines: PackedStringArray = current_challenge.get("replaceable_scaffold_lines", PackedStringArray())
			var is_replaceable_scaffold := false
			for replaceable_line in replaceable_scaffold_lines:
				if starter_line == _normalize_answer_semantics(str(replaceable_line).strip_edges(), language):
					is_replaceable_scaffold = true
					break
			if is_replaceable_scaffold:
				continue
			# These scaffold lines are deliberately unfinished insertion points:
			# a route call ends at its argument comma, and the template loop has
			# an empty iterable slot. The expected-answer check validates completion.
			if starter_line.ends_with(","):
				continue
			if language == "html" and starter_line.begins_with("{%for ") and starter_line.contains(" in%}"):
				continue
			# These are intentionally incomplete insertion points in starter files.
			if starter_line.ends_with("=") or starter_line.ends_with("(") or starter_line.ends_with("pass") or starter_line == "return":
				continue

			var preserved := starter_line in submitted_lines
			if not preserved:
				for submitted_line in submitted_lines:
					for answer_fragment in answer_fragments:
						if answer_fragment in submitted_line and submitted_line.replace(answer_fragment, "") == starter_line:
							preserved = true
							break
					if preserved:
						break
			if not preserved:
				return false
	return true

func _submission_matches_answer(full_text: String, player_typed_only: String, answer: String, language: String) -> bool:
	var answer_clean = answer.strip_edges()
	if answer_clean == "":
		return false

	var candidates = []
	if player_typed_only.strip_edges() != "":
		candidates.append(player_typed_only.strip_edges())
	if full_text.strip_edges() != "":
		candidates.append(full_text.strip_edges())

	for candidate in candidates:
		if candidate == answer_clean:
			return true

		var norm_candidate = _normalize_whitespace(candidate)
		var norm_answer = _normalize_whitespace(answer_clean)
		if norm_candidate == norm_answer:
			return true

		var compact_candidate = _normalize_answer_semantics(candidate, language)
		var compact_answer = _normalize_answer_semantics(answer_clean, language)
		if compact_candidate == compact_answer:
			return true

	# Scaffolded editors expect an answer fragment inside the provided program.
	# Accept the complete expected fragment there only; a later scaffold check
	# confirms the rest of the starter code is still present.
	if _single_file_has_required_scaffold(language):
		var compact_full := _normalize_answer_semantics(full_text, language)
		var compact_answer := _normalize_answer_semantics(answer_clean, language)
		return not compact_answer.is_empty() and compact_answer in compact_full

	return false

func _validate_spaghetti_challenge(challenge_id: String, raw_source: String) -> Dictionary:
	var file_name := str(current_challenge.get("file_name", "code.py"))
	var raw_lines := raw_source.split("\n")
	var lines: Array[String] = []
	var code_line_numbers: Array[int] = []
	for index in range(raw_lines.size()):
		var raw_line := str(raw_lines[index])
		var trimmed := raw_line.strip_edges()
		if trimmed.is_empty() or trimmed.begins_with("#"):
			continue
		if raw_line.begins_with(" ") or raw_line.begins_with("\t"):
			return {
				"valid": false,
				"error": "%s, line %d: IndentationError: unexpected indent. A top-level statement must start at column 1." % [file_name, index + 1]
			}
		lines.append(trimmed)
		code_line_numbers.append(index + 1)

	var valid_assignment := not lines.is_empty() and _matches_python_line("^name\\s*=\\s*('DjangoQuest'|\\\"DjangoQuest\\\")$", lines[0])
	match challenge_id:
		"spag_print":
			if lines.size() == 1 and _matches_python_line("^print\\s*\\(\\s*('Hello, World!'|\\\"Hello, World!\\\")\\s*\\)$", lines[0]):
				return {"valid": true, "error": ""}
			if lines.size() == 1 and _matches_python_line("^print\\s*\\(", lines[0]):
				return {"valid": false, "error": "%s, line %d: print() is present, but its text must be exactly Hello, World! (including capitalization and punctuation)." % [file_name, code_line_numbers[0]]}
			if lines.size() == 1 and lines[0].begins_with("printer"):
				return {"valid": false, "error": "%s, line %d: NameError: Python's built-in output function is print(), not printer()." % [file_name, code_line_numbers[0]]}
			return {"valid": false, "error": "%s: expected one top-level print() statement for the requested greeting. Remove unrelated executable lines." % file_name}
		"spag_variable":
			if lines.size() == 1 and valid_assignment:
				return {"valid": true, "error": ""}
			if lines.size() == 1 and lines[0].begins_with("name"):
				return {"valid": false, "error": "%s, line %d: assign the text 'DjangoQuest' to name. Text values need matching quotes." % [file_name, code_line_numbers[0]]}
			return {"valid": false, "error": "%s: expected one top-level assignment to name. The next exercise reads this variable." % file_name}
		"spag_print_var":
			if lines.size() < 2 or not valid_assignment:
				return {"valid": false, "error": "%s, line %d: name is not defined with the required value. Keep name = 'DjangoQuest' above the print call." % [file_name, code_line_numbers[0] if not code_line_numbers.is_empty() else raw_lines.size() + 1]}
			if lines.size() > 2:
				return {"valid": false, "error": "%s, line %d: unexpected extra statement. This exercise needs the assignment followed by one print call." % [file_name, code_line_numbers[2]]}
			if not _matches_python_line("^print\\s*\\(\\s*name\\s*\\)$", lines[1]):
				if lines[1] == "print('name')" or lines[1] == "print(\"name\")":
					return {"valid": false, "error": "%s, line %d: print('name') displays literal text. Pass the variable name without quotes." % [file_name, code_line_numbers[1]]}
				return {"valid": false, "error": "%s, line %d: expected a print() call that displays the existing name variable." % [file_name, code_line_numbers[1]]}
			return {"valid": true, "error": ""}
	return {"valid": false, "error": "Unknown Spaghetti Guy exercise."}


func _matches_python_line(pattern: String, line: String) -> bool:
	var expression := RegEx.new()
	if expression.compile(pattern) != OK:
		return false
	return expression.search(line) != null


func _view_register_app_list_is_valid(source: String) -> bool:
	var clean_source := _strip_code_comments(source, "python")
	var assignment_start := clean_source.find("INSTALLED_APPS")
	if assignment_start < 0:
		return false
	var list_start := clean_source.find("[", assignment_start)
	if list_start < 0:
		return false
	var list_end := clean_source.find("]", list_start + 1)
	if list_end < 0:
		return false
	var required_entries := [
		"django.contrib.admin",
		"django.contrib.auth",
		"django.contrib.contenttypes",
		"blog.apps.BlogConfig"
	]
	var found_entries: Array[String] = []
	for raw_entry in clean_source.substr(list_start + 1, list_end - list_start - 1).split(","):
		var entry := str(raw_entry).strip_edges()
		if entry.begins_with("'") and entry.ends_with("'"):
			entry = entry.substr(1, entry.length() - 2)
		elif entry.begins_with("\"") and entry.ends_with("\""):
			entry = entry.substr(1, entry.length() - 2)
		if not entry.is_empty():
			found_entries.append(entry)
	for required_entry in required_entries:
		if not required_entry in found_entries:
			return false
	return true


func _single_file_has_required_scaffold(language: String) -> bool:
	var starter_source := ""
	var starter_lines: Array = current_challenge.get("code_lines", [])
	for starter_line in starter_lines:
		starter_source += str(starter_line) + "\n"
	if starter_source.is_empty():
		starter_source = str(current_challenge.get("starter_code", ""))

	var uncommented := _strip_code_comments(starter_source, language)
	for raw_line in uncommented.split("\n"):
		var normalized := _normalize_answer_semantics(str(raw_line).strip_edges(), language)
		if normalized.is_empty() or normalized.ends_with("=") or normalized.ends_with("(") or normalized.ends_with("pass") or normalized == "return":
			continue
		return true
	return false

func _single_file_scaffold_is_preserved(submission: Dictionary, expected_answers, language: String) -> bool:
	if not current_challenge.get("files", {}).is_empty():
		return true
	var starter_source := ""
	var starter_lines: Array = current_challenge.get("code_lines", [])
	for starter_line in starter_lines:
		starter_source += str(starter_line) + "\n"
	if starter_source.is_empty():
		starter_source = str(current_challenge.get("starter_code", ""))
	var uncommented_starter := _strip_code_comments(starter_source, language)
	var uncommented_submission := _strip_code_comments(str(submission.get("full_text", "")), language)
	var submitted_lines: Array[String] = []
	for raw_line in uncommented_submission.split("\n"):
		var submitted_line := _normalize_answer_semantics(str(raw_line).strip_edges(), language)
		if not submitted_line.is_empty():
			submitted_lines.append(submitted_line)

	var answer_fragments: Array[String] = []
	if expected_answers is Array:
		for raw_answer in expected_answers:
			var answer := _strip_code_comments(str(raw_answer), language).strip_edges()
			var compact_answer := _normalize_answer_semantics(answer, language)
			if not compact_answer.is_empty():
				answer_fragments.append(compact_answer)

	for raw_starter_line in uncommented_starter.split("\n"):
		var starter_line := _normalize_answer_semantics(str(raw_starter_line).strip_edges(), language)
		if starter_line.is_empty() or starter_line.ends_with("=") or starter_line.ends_with("(") or starter_line.ends_with("pass") or starter_line == "return":
			continue
		var replaceable_lines: Array = current_challenge.get("replaceable_scaffold_lines", [])
		var is_replaceable := false
		for replaceable_line in replaceable_lines:
			if starter_line == _normalize_answer_semantics(str(replaceable_line).strip_edges(), language):
				is_replaceable = true
				break
		if is_replaceable:
			continue
		var preserved := starter_line in submitted_lines
		if not preserved:
			for submitted_line in submitted_lines:
				for answer_fragment in answer_fragments:
					if answer_fragment in submitted_line and submitted_line.replace(answer_fragment, "") == starter_line:
						preserved = true
						break
				if preserved:
					break
		if not preserved:
			return false
	return true

func _file_contains_answer_block(file_content: String, answer: String, language: String) -> bool:
	# Multi-file lessons ask players to fill a specific location inside a supplied
	# file, so compare the authored answer as an embedded code fragment there.
	# Required imports from each starter file are separately enforced above.
	var compact_content := _normalize_answer_semantics(file_content, language)
	var compact_answer := _normalize_answer_semantics(answer, language)
	return not compact_answer.is_empty() and compact_answer in compact_content

func _normalize_answer_semantics(text: String, language: String) -> String:
	var normalized = _normalize_whitespace(text)
	match language:
		"html":
			return _compact_html_for_answer(normalized)
		"css":
			return _compact_css_for_answer(normalized)
		_:
			return normalized

func _compact_html_for_answer(text: String) -> String:
	var normalized_text := text
	# Django template tags treat whitespace just inside their delimiters as
	# formatting. Normalize it for answer matching.
	var variable_tag := RegEx.new()
	if variable_tag.compile("\\{\\{\\s*(.*?)\\s*\\}\\}") == OK:
		normalized_text = variable_tag.sub(normalized_text, "{{$1}}", true)
	var block_tag := RegEx.new()
	if block_tag.compile("\\{%\\s*(.*?)\\s*%\\}") == OK:
		normalized_text = block_tag.sub(normalized_text, "{%$1%}", true)
	# Comma spacing is presentational in this HTML exercise; tolerate either
	# style so it does not block a valid context-variable insertion.
	normalized_text = normalized_text.replace(", ", ",")
	var result := ""
	var i = 0
	while i < normalized_text.length():
		var c = normalized_text.substr(i, 1)
		if c == " ":
			var prev_char = result.substr(result.length() - 1, 1) if result.length() > 0 else ""
			var next_char = normalized_text.substr(i + 1, 1) if i + 1 < normalized_text.length() else ""
			if prev_char == ">" and next_char == "<":
				i += 1
				continue
		result += c
		i += 1
	return result

func _compact_css_for_answer(text: String) -> String:
	var result = text
	for token in [":", ";", "{", "}", "(", ")", ","]:
		result = result.replace(" " + token, token)
		result = result.replace(token + " ", token)
	return result

func _style_free_type_edit():
	# Dark theme for the code text editor
	var style = StyleBoxFlat.new()
	style.bg_color = Color("1e1e2e")
	style.border_color = Color("3d3d5c")
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	style.set_content_margin_all(8)
	free_type_edit.add_theme_stylebox_override("normal", style)
	free_type_edit.add_theme_stylebox_override("focus", style)
	free_type_edit.add_theme_color_override("font_color", Color("abb2bf"))
	free_type_edit.add_theme_color_override("caret_color", Color("61afef"))
	free_type_edit.add_theme_font_size_override("font_size", 14)

# ─── Input Override ──────────────────────────────────────────────────────────

func _input(event):
	# When the player is typing in the free-type editor, let ALL keys through
	if (is_free_type or is_terminal) and (free_type_edit.has_focus() or code_edit.has_focus() or (_terminal_cmd_input and is_instance_valid(_terminal_cmd_input) and _terminal_cmd_input.has_focus())):
		# Play keypad SFX on real key presses only (not held-key echoes)
		if event is InputEventKey and event.pressed and not event.is_echo():
			if keypad_sfx and keypad_sfx.stream:
				keypad_sfx.play()
		return

	# Otherwise block game-specific actions (movement, interact, etc.)
	if (
		event.is_action("interact") or event.is_action("ui_cancel")
		or event.is_action("up") or event.is_action("down")
		or event.is_action("left") or event.is_action("right")
	):
		get_viewport().set_input_as_handled()

# ─── Overflow Stack Popup ───────────────────────────────────────────────────

const OVERFLOW_USERS = [
	"xX_codeMaster69_Xx  •  ⭐ 42,069 rep",
	"django_guru_420  •  ⭐ 1,337 rep",
	"django_debugger  •  ⭐ 99,999 rep",
	"i_hate_css  •  ⭐ 8,008 rep",
	"copy_paste_webdev  •  ⭐ 12,345 rep",
	"stackoverflow_is_life  •  ⭐ 77,777 rep",
]

const OVERFLOW_INTROS = [
	"Smh, this question again... Anyway, ",
	"I literally answered this 5 minutes ago but okay. ",
	"*sigh* Did you even try googling first? ",
	"This is BASIC stuff but I'll help because I'm nice. ",
	"Marking as duplicate but here's the answer anyway: ",
	"Not sure why this has 47 upvotes but fine. ",
]

func _show_overflow_stack():
	var hints_array = _get_hints_array()
	var total_free_hints = min(hints_array.size(), MAX_FREE_HINTS)
	var title = current_challenge.get("title", "Help")
	_layout_overflow_stack_panel()

	# Style the overlay
	var panel_style = StyleBoxFlat.new()
	panel_style.bg_color = Color("fdf7e2")  # Stack Overflow cream
	panel_style.border_color = Color("e3d5a0")
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(8)
	panel_style.set_content_margin_all(12)
	overflow_overlay.add_theme_stylebox_override("panel", panel_style)

	# Logo
	stack_logo.add_theme_color_override("font_color", Color("f48024"))  # SO orange
	stack_logo.add_theme_font_size_override("font_size", 16)

	# Question
	stack_question.text = "Q: I'm really stuck on \"" + title + "\". What clues can I get without revealing the answer?"
	stack_question.add_theme_color_override("font_color", Color("3b4045"))
	stack_question.add_theme_font_size_override("font_size", 13)

	# Votes
	var vote_count = randi_range(12, 247) + (_free_hints_revealed * 3)
	stack_votes.text = "▲ " + str(vote_count) + " votes  •  Hints revealed %d/%d" % [_free_hints_revealed, total_free_hints]
	stack_votes.add_theme_color_override("font_color", Color("6a9955"))
	stack_votes.add_theme_font_size_override("font_size", 12)

	stack_answer.bbcode_enabled = true
	stack_answer.scroll_active = true
	stack_answer.scroll_following = true
	stack_answer.fit_content = false
	stack_answer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var thread_lines: Array[String] = []
	thread_lines.append("[color=#3b4045][b]%s[/b][/color]" % ("Mentor and community hints" if office_gethub_enabled else "Step-by-step hints"))

	if _free_hints_revealed <= 0:
		thread_lines.append("[color=#5c6370]No free hints revealed yet. Click the OverflowStack button again to unlock Hint 1.[/color]")
	else:
		for i in range(_free_hints_revealed):
			var intro = OVERFLOW_INTROS[i % OVERFLOW_INTROS.size()]
			var hint_text = hints_array[i] if i < hints_array.size() else "Review the lesson material and trace the code carefully."
			thread_lines.append("[color=#3b4045][b]Hint %d:[/b] %s%s[/color]" % [i + 1, intro, hint_text])

	if _free_hints_revealed >= total_free_hints and total_free_hints > 0:
		thread_lines.append("[color=#e06c75][b]Free hints exhausted.[/b] The answer will not be shown here.[/color]")

	stack_answer.text = "\n\n".join(thread_lines)
	stack_answer.add_theme_font_size_override("normal_font_size", 13)

	var reveal_button = _ensure_reveal_hint_button()
	if reveal_button:
		reveal_button.visible = true
		if _free_hints_revealed >= total_free_hints:
			reveal_button.disabled = true
			reveal_button.text = "No More Free Hints"
		else:
			reveal_button.disabled = false
			reveal_button.text = "Reveal Next Free Hint (-0.5 points)"

	# User
	stack_user.text = "answered by " + OVERFLOW_USERS[randi() % OVERFLOW_USERS.size()]
	stack_user.add_theme_color_override("font_color", Color("6a737c"))
	stack_user.add_theme_font_size_override("font_size", 11)

	overflow_overlay.visible = true

	# Animate in
	overflow_overlay.modulate.a = 0.0
	var tween = create_tween()
	tween.tween_property(overflow_overlay, "modulate:a", 1.0, 0.25)

func _layout_overflow_stack_panel() -> void:
	var viewport_size = get_viewport_rect().size
	var target_width = min(720.0, viewport_size.x - 48.0)
	var target_height = min(520.0, viewport_size.y - 48.0)
	target_width = max(target_width, 360.0)
	target_height = max(target_height, 320.0)

	overflow_overlay.anchor_left = 0.5
	overflow_overlay.anchor_top = 0.5
	overflow_overlay.anchor_right = 0.5
	overflow_overlay.anchor_bottom = 0.5
	overflow_overlay.offset_left = -target_width / 2.0
	overflow_overlay.offset_right = target_width / 2.0
	overflow_overlay.offset_top = -target_height / 2.0
	overflow_overlay.offset_bottom = target_height / 2.0

# ─── Light Theme Troll ─────────────────────────────────────────────────────

func _on_gear_pressed():
	if is_dark_theme:
		_troll_light_theme()
	else:
		_restore_dark_theme()

func _troll_light_theme():
	is_dark_theme = false
	if not _light_theme_origin_set:
		_light_theme_origin = position
		_light_theme_origin_set = true
	if _light_theme_tween and _light_theme_tween.is_valid():
		_light_theme_tween.kill()
	position = _light_theme_origin

	# Blinding white flash
	light_flash.visible = true
	light_flash.modulate.a = 1.0

	# Screen shake
	var original_pos = _light_theme_origin
	_light_theme_tween = create_tween()
	for i in range(6):
		var shake_x = randf_range(-8, 8)
		var shake_y = randf_range(-5, 5)
		_light_theme_tween.tween_property(self, "position", original_pos + Vector2(shake_x, shake_y), 0.05)
	_light_theme_tween.tween_property(self, "position", original_pos, 0.05)
	_light_theme_tween.tween_callback(func(): position = original_pos)

	# Fade flash down
	var flash_tween = create_tween()
	flash_tween.tween_property(light_flash, "modulate:a", 0.0, 0.8)
	flash_tween.tween_callback(func(): light_flash.visible = false)

	# Visual novel dialogue reaction
	_show_troll_dialogue([
		{"name": "☀️ IDE", "text": "AAAGHHH!!! MY PIXELS ARE BURNING!!!"},
		{"name": "😵 You", "text": "...Why did I click that? WHO uses light theme?!"},
		{"name": "🌙 IDE", "text": "Switching back to dark mode... my eyes thank you."},
	])

func _show_troll_dialogue(lines: Array):
	_troll_lines = lines
	_troll_line_index = 0

	# Style the dialogue box
	var panel_style = StyleBoxFlat.new()
	panel_style.bg_color = Color("1a1a2e")
	panel_style.border_color = Color("e06c75")
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(8)
	panel_style.set_content_margin_all(0)
	troll_dialogue.add_theme_stylebox_override("panel", panel_style)

	troll_dialogue.visible = true
	_advance_troll_dialogue()

func _advance_troll_dialogue():
	if _troll_line_index >= _troll_lines.size():
		# Done — close and restore dark theme
		troll_dialogue.visible = false
		_restore_dark_theme()
		return

	var line = _troll_lines[_troll_line_index]

	# Speaker name
	troll_name.text = line.get("name", "")
	troll_name.add_theme_color_override("font_color", Color("61afef"))
	troll_name.add_theme_font_size_override("font_size", 14)

	# Typewriter effect
	var text = line.get("text", "")
	troll_text.text = text
	troll_text.visible_ratio = 0.0
	troll_text.add_theme_color_override("default_color", Color("e0e0e0"))
	troll_text.add_theme_font_size_override("normal_font_size", 14)

	troll_continue.visible = false
	troll_continue.add_theme_color_override("font_color", Color("abb2bf"))

	_troll_typing = true

	if _troll_tween and _troll_tween.is_valid():
		_troll_tween.kill()

	var duration = text.length() / 40.0  # 40 chars per second
	_troll_tween = create_tween()
	_troll_tween.tween_property(troll_text, "visible_ratio", 1.0, duration)
	_troll_tween.tween_callback(_on_troll_type_done)

func _on_troll_type_done():
	_troll_typing = false
	troll_continue.visible = true

	# Blink the continue indicator
	var blink = create_tween().set_loops()
	blink.tween_property(troll_continue, "modulate:a", 0.3, 0.4)
	blink.tween_property(troll_continue, "modulate:a", 1.0, 0.4)

func _on_troll_panel_clicked(event: InputEvent):
	if not troll_dialogue.visible:
		return
	if event is InputEventMouseButton and event.pressed:
		if _troll_typing:
			# Skip typewriter
			if _troll_tween and _troll_tween.is_valid():
				_troll_tween.kill()
			troll_text.visible_ratio = 1.0
			_on_troll_type_done()
		else:
			# Advance to next line
			_troll_line_index += 1
			_advance_troll_dialogue()

func _restore_dark_theme():
	is_dark_theme = true
	if _light_theme_tween and _light_theme_tween.is_valid():
		_light_theme_tween.kill()
	if _light_theme_origin_set:
		position = _light_theme_origin
	light_flash.visible = false
	troll_dialogue.visible = false

# ─── Item Buff System ────────────────────────────────────────────────────────

func _on_item_button_pressed():
	if is_completed:
		return
	_play_click()
	if item_popup.visible:
		item_popup.visible = false
		return
	_populate_item_popup()

func _populate_item_popup():
	# Clear old items
	for child in item_list.get_children():
		child.queue_free()

	# Style the popup
	var panel_style = StyleBoxFlat.new()
	panel_style.bg_color = Color("1e1e2e")
	panel_style.border_color = Color("4a9eff")
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(8)
	panel_style.set_content_margin_all(10)
	item_popup.add_theme_stylebox_override("panel", panel_style)

	item_popup_title.add_theme_color_override("font_color", Color("e0e0e0"))
	item_popup_title.add_theme_font_size_override("font_size", 14)

	# Get usable items for this challenge type
	var challenge_type = current_challenge.get("type", "debug")
	var inv = get_node_or_null("/root/InventoryManager")
	if inv == null:
		_show_no_items_message("Inventory not available")
		return

	var usable_items: Array = []
	for item_id in CodingItems.ITEMS:
		var item_def = CodingItems.ITEMS[item_id]
		if challenge_type in item_def["usable_on"] and inv.has_item(item_id):
			usable_items.append(item_def)

	if usable_items.is_empty():
		_show_no_items_message("No usable items for this challenge type")
		return

	# Create a button for each usable item
	for item_def in usable_items:
		var item_btn = Button.new()
		var icon_text = ""
		match item_def["id"]:
			CodingItems.RUBBER_DUCK: icon_text = "🦆"
			CodingItems.WANSTER_ENERGY: icon_text = "☕"
			CodingItems.SYNTAX_GLASSES: icon_text = "👓"
			CodingItems.OS_PREMIUM: icon_text = "💳"
			CodingItems.ENCRYPTED_DRIVE: icon_text = "💾"

		# Show remaining uses
		var qty_text = ""
		if item_def.get("consumable", false):
			var qty = inv.get_item_quantity(item_def["id"])
			qty_text = " (x" + str(qty) + ")"
		else:
			qty_text = " (∞)"

		item_btn.text = icon_text + " " + item_def["name"] + qty_text
		item_btn.tooltip_text = item_def.get("buff_description", item_def["description"])
		item_btn.custom_minimum_size = Vector2(0, 36)
		item_btn.add_theme_font_size_override("font_size", 12)

		var btn_style = StyleBoxFlat.new()
		btn_style.bg_color = Color("2a2a3e")
		btn_style.border_color = Color("3d3d5c")
		btn_style.set_border_width_all(1)
		btn_style.set_corner_radius_all(4)
		btn_style.set_content_margin_all(6)
		item_btn.add_theme_stylebox_override("normal", btn_style)
		item_btn.add_theme_color_override("font_color", Color("e0e0e0"))

		var hover_style = btn_style.duplicate()
		hover_style.bg_color = Color("3a3a5e")
		hover_style.border_color = Color("4a9eff")
		item_btn.add_theme_stylebox_override("hover", hover_style)

		# Capture item_id for the lambda
		var captured_id = item_def["id"]
		item_btn.pressed.connect(func(): _use_item(captured_id))
		item_list.add_child(item_btn)

	item_popup.visible = true
	# Animate in
	item_popup.modulate.a = 0.0
	var tween = create_tween()
	tween.tween_property(item_popup, "modulate:a", 1.0, 0.2)

func _show_no_items_message(msg: String):
	var label = Label.new()
	label.text = msg
	label.add_theme_color_override("font_color", Color("6a6a8a"))
	label.add_theme_font_size_override("font_size", 12)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	item_list.add_child(label)
	item_popup.visible = true

func _use_item(item_id: String):
	item_popup.visible = false

	var inv = get_node_or_null("/root/InventoryManager")
	if inv == null:
		return

	var item_def = CodingItems.ITEMS.get(item_id, {})
	var item_name = item_def.get("name", "Item")

	# Consume if consumable
	if item_def.get("consumable", false):
		inv.remove_item(item_id)

	# Apply the buff
	match item_id:
		CodingItems.RUBBER_DUCK:
			_buff_rubber_duck()
		CodingItems.WANSTER_ENERGY:
			_buff_wanster_energy()
		CodingItems.SYNTAX_GLASSES:
			_buff_syntax_glasses()
		CodingItems.OS_PREMIUM:
			_buff_os_premium()
		CodingItems.ENCRYPTED_DRIVE:
			_buff_encrypted_drive()

	# Show usage feedback
	feedback_label.text = "✨ Used: " + item_name + "!"
	feedback_label.add_theme_color_override("font_color", Color("61afef"))
	feedback_label.visible = true
	await get_tree().create_timer(2.0).timeout
	if not is_completed:
		feedback_label.visible = false

# ─── Buff Implementations ────────────────────────────────────────────────────

func _buff_rubber_duck():
	# Highlight the bug line in yellow in the code display
	var bug_line = current_challenge.get("bug_line", -1)
	if bug_line < 0:
		feedback_label.text = "🦆 Quack! ...but there's no bug to find here."
		return

	var code_lines = current_challenge.get("code_lines", [])
	var highlighted_code = ""
	for i in range(code_lines.size()):
		var line_num = str(i + 1).pad_zeros(2) if code_lines.size() > 9 else str(i + 1)
		var line_text = code_lines[i]
		if i == bug_line:
			# Highlight this line with a yellow background marker
			highlighted_code += "[color=#e5c07b][b]→ " + line_num + "  " + line_text + "  ◄ 🦆[/b][/color]\n"
		else:
			highlighted_code += "  " + line_num + "  " + line_text + "\n"
	code_display.text = highlighted_code

func _buff_wanster_energy():
	# Add 15 seconds to the timer
	if timer_running:
		time_remaining += 15.0
		_update_timer_display()
		feedback_label.text = "☕ +15 SECONDS! MAXIMUM ENERGY!"
	else:
		feedback_label.text = "☕ No timer active, but you feel energized!"

func _buff_syntax_glasses():
	# Remove one incorrect option button
	var buttons = options_container.get_children()
	var wrong_buttons: Array = []
	var options = current_challenge.get("options", [])

	for i in range(min(buttons.size(), options.size())):
		if not options[i].get("correct", false) and buttons[i].visible:
			wrong_buttons.append(buttons[i])

	if wrong_buttons.is_empty():
		feedback_label.text = "👓 No wrong options to remove!"
		return

	# Pick a random wrong one and cross it out
	var to_remove = wrong_buttons[randi() % wrong_buttons.size()]
	to_remove.disabled = true
	to_remove.modulate = Color(0.4, 0.4, 0.4, 0.5)
	to_remove.text = "✕ " + to_remove.text

func _buff_os_premium():
	# Auto-type the first half of the expected answer
	var expected = current_challenge.get("expected_answers", [])
	var answer_text = ""
	
	if typeof(expected) == TYPE_ARRAY and not expected.is_empty():
		answer_text = expected[0]
	elif typeof(expected) == TYPE_DICTIONARY:
		answer_text = "# Code structure started...\n# Don't forget your imports and functions!"

	if answer_text == "":
		feedback_label.text = "💳 No answer to auto-complete!"
		return

	var half = answer_text
	if typeof(expected) == TYPE_ARRAY:
		half = answer_text.substr(0, int(answer_text.length() * 0.5))

	if is_terminal and _terminal_cmd_input and is_instance_valid(_terminal_cmd_input):
		_terminal_cmd_input.text = half
		_terminal_cmd_input.caret_column = half.length()
	elif code_edit.visible:
		code_edit.text = half
	else:
		free_type_edit.text = half
		free_type_edit.visible = true
	run_button.disabled = false

func _buff_encrypted_drive():
	# Instantly solve the challenge
	is_completed = true

	# Show correct output
	var correct_output = current_challenge.get("correct_output", "✓ Correct!")
	var challenge_id = current_challenge.get("id", "")
	terminal_output.text = "[color=#98c379]" + correct_output + "[/color]"
	if _get_output_type() == "browser":
		browser_preview.text = _get_browser_preview_content(challenge_id, correct_output)

	# A challenge can author a complete solution separately from its required
	# answer fragments. Prefer the complete solution when it exists.
	var expected: Variant = current_challenge.get("expected_answers", [])
	var answer_text := ""
	var solution_display := ""
	var complete_solution: Variant = current_challenge.get("solution_code", "")
	var complete_solution_files: Variant = current_challenge.get("solution_files", {})
	if complete_solution is String and not complete_solution.is_empty():
		answer_text = complete_solution
		solution_display = "Complete example solution\n\n" + answer_text
	elif complete_solution_files is Dictionary and not complete_solution_files.is_empty():
		var solution_sections: Array[String] = []
		for file_name in complete_solution_files.keys():
			var file_solution := str(complete_solution_files[file_name])
			_file_buffers[str(file_name)] = file_solution
			solution_sections.append("File: %s\n%s" % [str(file_name), file_solution])
		answer_text = str(complete_solution_files.get(_active_file_name, ""))
		if answer_text.is_empty() and not complete_solution_files.is_empty():
			answer_text = str(complete_solution_files.values()[0])
		solution_display = "Complete example solution\n\n" + "\n\n".join(solution_sections)
	elif expected is Array and not expected.is_empty():
		answer_text = str(expected[0])
		solution_display = "Configured expected answer\n\n%s\n\nThis challenge has no authored complete-solution field yet." % answer_text
	elif expected is Dictionary:
		var answer_sections: Array[String] = []
		for file_name in expected.keys():
			var answers: Variant = expected[file_name]
			var first_answer := str(answers[0]) if answers is Array and not answers.is_empty() else str(answers)
			answer_sections.append("File: %s\n%s" % [str(file_name), first_answer])
		answer_text = "\n\n".join(answer_sections)
		solution_display = "Configured per-file expected answers\n\n%s\n\nThis challenge has no authored complete-solution field yet." % answer_text
	elif current_challenge.get("topic") == "ai_evaluator":
		answer_text = "The evaluator approved the submitted architecture."
		solution_display = answer_text

	current_challenge["encrypted_solution_display"] = solution_display
	if not answer_text.is_empty():
		if is_terminal and _terminal_history_rtl and is_instance_valid(_terminal_history_rtl):
			_terminal_history_rtl.append_text("[color=#3fb950]%s[/color] [color=#e6edf3]%s[/color]\n[color=#98c379]%s[/color]\n" % [_terminal_prompt_str, answer_text, correct_output])
			if _terminal_cmd_input and is_instance_valid(_terminal_cmd_input):
				_terminal_cmd_input.editable = false
		elif code_edit.visible:
			code_edit.text = answer_text
			code_edit.editable = false
		elif free_type_edit.visible:
			free_type_edit.text = answer_text
			free_type_edit.editable = false

	# Play correct SFX
	if correct_sfx and correct_sfx.stream:
		correct_sfx.play()

	# Show results
	feedback_label.text = "💾 Encrypted Drive activated! Review the configured answer or complete solution shown above."
	feedback_label.add_theme_color_override("font_color", Color("98c379"))
	feedback_label.visible = true
	run_button.disabled = true

	await get_tree().create_timer(1.5).timeout
	_show_results(true)

# ─── Programmatic Locks ──────────────────────────────────────────────────────

func lock_typing(_locked: bool):
	if is_free_type or is_terminal:
		free_type_edit.editable = not _locked
		code_edit.editable = not _locked
		if _terminal_cmd_input and is_instance_valid(_terminal_cmd_input):
			_terminal_cmd_input.editable = not _locked
		if _reset_code_btn and is_instance_valid(_reset_code_btn):
			_reset_code_btn.disabled = _locked or is_completed
		if _locked:
			run_button.disabled = true
		else:
			# only enable run if there's text
			var current_text = ""
			if is_terminal and _terminal_cmd_input and is_instance_valid(_terminal_cmd_input):
				current_text = _terminal_cmd_input.text
			elif code_edit.visible:
				current_text = code_edit.text
			else:
				current_text = free_type_edit.text
			run_button.disabled = current_text.strip_edges() == ""

func _ensure_terminal_shell() -> void:
	if _terminal_shell and is_instance_valid(_terminal_shell):
		return
	var parent_vbox := code_edit.get_parent()
	if not parent_vbox:
		return

	var code_font := preload("res://Textures/Fonts/JetBrainsMono/JetBrainsMono-Regular.ttf")

	_terminal_shell = PanelContainer.new()
	_terminal_shell.name = "TerminalShell"
	_terminal_shell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_terminal_shell.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var shell_style := StyleBoxFlat.new()
	shell_style.bg_color = Color("0a0e17")
	shell_style.border_color = Color("2e3b52")
	shell_style.set_border_width_all(2)
	shell_style.set_corner_radius_all(8)
	shell_style.set_content_margin_all(0)
	_terminal_shell.add_theme_stylebox_override("panel", shell_style)

	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 0)
	_terminal_shell.add_child(vbox)

	# Title bar
	var header := PanelContainer.new()
	var h_style := StyleBoxFlat.new()
	h_style.bg_color = Color("121824")
	h_style.border_color = Color("232e42")
	h_style.border_width_bottom = 1
	h_style.corner_radius_top_left = 6
	h_style.corner_radius_top_right = 6
	h_style.set_content_margin_all(8)
	header.add_theme_stylebox_override("panel", h_style)
	vbox.add_child(header)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 8)
	header.add_child(hbox)

	for dot_col in [Color("ff5f56"), Color("ffbd2e"), Color("27c93f")]:
		var dot := ColorRect.new()
		dot.custom_minimum_size = Vector2(10, 10)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dot.color = dot_col
		hbox.add_child(dot)

	_terminal_title_lbl = Label.new()
	_terminal_title_lbl.text = "bash — ~/djq_portal"
	_terminal_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_terminal_title_lbl.add_theme_font_override("font", code_font)
	_terminal_title_lbl.add_theme_font_size_override("font_size", 12)
	_terminal_title_lbl.add_theme_color_override("font_color", Color("8b949e"))
	hbox.add_child(_terminal_title_lbl)

	var clear_btn := Button.new()
	clear_btn.text = "clear"
	clear_btn.custom_minimum_size = Vector2(56, 22)
	clear_btn.add_theme_font_override("font", code_font)
	clear_btn.add_theme_font_size_override("font_size", 11)
	clear_btn.pressed.connect(func():
		if _terminal_history_rtl:
			_terminal_history_rtl.clear()
	)
	hbox.add_child(clear_btn)

	# Scrollback history
	var body_margin := MarginContainer.new()
	body_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_margin.add_theme_constant_override("margin_left", 12)
	body_margin.add_theme_constant_override("margin_right", 12)
	body_margin.add_theme_constant_override("margin_top", 10)
	body_margin.add_theme_constant_override("margin_bottom", 8)
	vbox.add_child(body_margin)

	var inner_vb := VBoxContainer.new()
	inner_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inner_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inner_vb.add_theme_constant_override("separation", 6)
	body_margin.add_child(inner_vb)

	_terminal_history_rtl = RichTextLabel.new()
	_terminal_history_rtl.bbcode_enabled = true
	_terminal_history_rtl.scroll_following = true
	_terminal_history_rtl.selection_enabled = true
	_terminal_history_rtl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_terminal_history_rtl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_terminal_history_rtl.add_theme_font_override("normal_font", code_font)
	_terminal_history_rtl.add_theme_font_size_override("normal_font_size", 13)
	inner_vb.add_child(_terminal_history_rtl)

	# Live prompt row
	var prompt_row := HBoxContainer.new()
	prompt_row.add_theme_constant_override("separation", 8)
	inner_vb.add_child(prompt_row)

	_terminal_prompt_lbl = Label.new()
	_terminal_prompt_lbl.text = _terminal_prompt_str
	_terminal_prompt_lbl.add_theme_font_override("font", code_font)
	_terminal_prompt_lbl.add_theme_font_size_override("font_size", 13)
	_terminal_prompt_lbl.add_theme_color_override("font_color", Color("3fb950"))
	prompt_row.add_child(_terminal_prompt_lbl)

	_terminal_cmd_input = LineEdit.new()
	_terminal_cmd_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_terminal_cmd_input.flat = true
	_terminal_cmd_input.caret_blink = true
	_terminal_cmd_input.placeholder_text = "Type command & press Enter (or 'help')"
	_terminal_cmd_input.add_theme_font_override("font", code_font)
	_terminal_cmd_input.add_theme_font_size_override("font_size", 13)
	_terminal_cmd_input.add_theme_color_override("font_color", Color("e6edf3"))
	_terminal_cmd_input.add_theme_color_override("caret_color", Color("58a6ff"))
	_terminal_cmd_input.text_changed.connect(func(new_txt: String):
		if is_terminal and not is_completed:
			run_button.disabled = new_txt.strip_edges() == ""
			_evaluate_active_step()
	)
	_terminal_cmd_input.text_submitted.connect(func(_txt: String):
		if is_terminal and not is_completed:
			_submit_terminal_command()
	)
	_terminal_cmd_input.gui_input.connect(_on_terminal_input_gui)
	prompt_row.add_child(_terminal_cmd_input)

	parent_vbox.add_child(_terminal_shell)
	parent_vbox.move_child(_terminal_shell, code_edit.get_index())

func _setup_terminal_shell(topic: String, code_lines: Array, files: Dictionary) -> void:
	_ensure_terminal_shell()
	if not _terminal_shell:
		return
	var current_user := "dev"
	if ApiManager.has_method("get_username") and ApiManager.get_username() != "":
		current_user = ApiManager.get_username()
	var has_venv: bool = bool(current_challenge.get("venv_active", false))
	if has_venv:
		_terminal_prompt_str = "(venv) dev@djq-corp:~/djq_portal$"
	elif current_challenge.has("terminal_prefix"):
		_terminal_prompt_str = str(current_challenge["terminal_prefix"]).replace("{user}", current_user)
	else:
		_terminal_prompt_str = "%s@djq-corp:~/djq_portal$" % current_user
	if _terminal_title_lbl:
		_terminal_title_lbl.text = str(current_challenge.get("terminal_title", "bash — (venv) ~/djq_portal" if has_venv else "bash — ~/djq_portal"))
	if _terminal_prompt_lbl:
		_terminal_prompt_lbl.text = _terminal_prompt_str

	_terminal_cmd_history.clear()
	_terminal_cmd_hist_idx = -1
	_terminal_history_rtl.clear()

	# Show initial terminal context / error lines
	var intro_lines: Array = []
	if not files.is_empty():
		for k in files.keys():
			var content := str(files[k]).strip_edges()
			if not content.is_empty():
				intro_lines.append_array(content.split("\n"))
	elif not code_lines.is_empty():
		intro_lines = code_lines
	for raw in intro_lines:
		var line := str(raw)
		if line.strip_edges().begins_with("#"):
			_terminal_history_rtl.append_text("[color=#d29922]%s[/color]\n" % line)
		elif not line.strip_edges().is_empty():
			_terminal_history_rtl.append_text("[color=#c9d1d9]%s[/color]\n" % line)
	_terminal_history_rtl.append_text("[color=#58a6ff]Shell ready. Type a command and press Enter (built-ins: help, ls, pwd, whoami, clear).[/color]\n")

	_terminal_cmd_input.text = ""
	_terminal_cmd_input.editable = true
	_terminal_shell.visible = true
	if run_button:
		run_button.text = "▶ Execute"
		run_button.disabled = true
	_terminal_cmd_input.call_deferred("grab_focus")

func _on_terminal_input_gui(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed):
		return
	if _terminal_cmd_history.is_empty():
		return
	if event.keycode == KEY_UP:
		if _terminal_cmd_hist_idx < 0:
			_terminal_cmd_hist_idx = _terminal_cmd_history.size() - 1
		else:
			_terminal_cmd_hist_idx = maxi(0, _terminal_cmd_hist_idx - 1)
		_terminal_cmd_input.text = _terminal_cmd_history[_terminal_cmd_hist_idx]
		_terminal_cmd_input.caret_column = _terminal_cmd_input.text.length()
		get_viewport().set_input_as_handled()
	elif event.keycode == KEY_DOWN:
		if _terminal_cmd_hist_idx >= 0:
			_terminal_cmd_hist_idx += 1
			if _terminal_cmd_hist_idx >= _terminal_cmd_history.size():
				_terminal_cmd_hist_idx = -1
				_terminal_cmd_input.text = ""
			else:
				_terminal_cmd_input.text = _terminal_cmd_history[_terminal_cmd_hist_idx]
				_terminal_cmd_input.caret_column = _terminal_cmd_input.text.length()
			get_viewport().set_input_as_handled()

func _submit_terminal_command() -> void:
	if not _terminal_cmd_input or is_completed:
		return
	var cmd := _terminal_cmd_input.text.strip_edges()
	if cmd.is_empty():
		return
	_terminal_cmd_history.append(cmd)
	_terminal_cmd_hist_idx = -1
	_terminal_history_rtl.append_text("[color=#3fb950]%s[/color] [color=#e6edf3]%s[/color]\n" % [_terminal_prompt_str, cmd])

	var low := cmd.to_lower()
	if low == "clear" or low == "cls":
		_terminal_history_rtl.clear()
		_terminal_cmd_input.text = ""
		run_button.disabled = true
		return
	elif low == "help":
		_terminal_history_rtl.append_text("[color=#8b949e]Built-in commands: help, ls, pwd, whoami, clear\nSolve the task by running the required Django / CLI command.[/color]\n")
		_terminal_cmd_input.text = ""
		run_button.disabled = true
		return
	elif low == "pwd":
		_terminal_history_rtl.append_text("[color=#c9d1d9]/home/dev/djq_portal[/color]\n")
		_terminal_cmd_input.text = ""
		run_button.disabled = true
		return
	elif low == "whoami":
		_terminal_history_rtl.append_text("[color=#c9d1d9]junior_dev[/color]\n")
		_terminal_cmd_input.text = ""
		run_button.disabled = true
		return
	elif low == "ls" or low == "dir":
		var tree_dict: Dictionary = current_challenge.get("project_tree", {})
		var entries: Array = tree_dict.keys() if not tree_dict.is_empty() else ["manage.py", "portal/", "requirements.txt", ".env"]
		_terminal_history_rtl.append_text("[color=#79c0ff]%s[/color]\n" % "  ".join(entries))
		_terminal_cmd_input.text = ""
		run_button.disabled = true
		return

	_run_free_type()

# ─── Screen Switching (IDE ↔ Browser) ────────────────────────────────────────

var _results_was_visible: bool = false  # track overlay state across screen switches

func _switch_to_browser():
	if _is_browser_visible:
		return
	_play_click()
	_record_guided_action("preview_viewed")
	_is_browser_visible = true
	browser_screen.visible = true
	# Hide results overlay so it stays on the IDE only
	_results_was_visible = results_overlay.visible
	if _results_was_visible:
		results_overlay.visible = false

	var vp_width = get_viewport_rect().size.x
	# Slide IDE left, Browser in from the right
	var tween = create_tween().set_parallel(true)
	tween.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(ide_screen, "position:x", -vp_width, 0.35)
	browser_screen.position.x = vp_width
	tween.tween_property(browser_screen, "position:x", 0.0, 0.35)

func _switch_to_ide():
	if not _is_browser_visible:
		return
	_play_click()
	_is_browser_visible = false
	# Restore results overlay if it was showing before we switched
	if _results_was_visible:
		results_overlay.visible = true

	var vp_width = get_viewport_rect().size.x
	var tween = create_tween().set_parallel(true)
	tween.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(ide_screen, "position:x", 0.0, 0.35)
	tween.tween_property(browser_screen, "position:x", vp_width, 0.35)
	tween.chain().tween_callback(func(): browser_screen.visible = false)

func _switch_to_ide_instant():
	# Instantly reset to IDE view (no animation, used during load_challenge)
	_is_browser_visible = false
	ide_screen.position.x = 0
	browser_screen.position.x = get_viewport_rect().size.x
	browser_screen.visible = false

func _on_reload_pressed():
	_play_click()

	if _get_output_type() != "browser":
		feedback_label.text = "Nothing to reload for this challenge."
		feedback_label.add_theme_color_override("font_color", Color("d19a66"))
		feedback_label.visible = true
		return

	if is_completed:
		var correct_output = current_challenge.get("correct_output", "Success!")
		var challenge_id = current_challenge.get("id", "")
		browser_preview.text = _get_browser_preview_content(challenge_id, correct_output)
	elif current_challenge.get("error_output", "") != "":
		browser_preview.text = "[color=#cc3333]" + current_challenge.get("error_output", "") + "[/color]"
	else:
		browser_preview.text = "[color=#888888][i]Press ▶ Run in the IDE, then Alt-Tab here to see the result.[/i][/color]"

# ─── Styling for New UI Elements ─────────────────────────────────────────────

func _style_terminal_strip():
	# Dark terminal-style background
	var term_style = StyleBoxFlat.new()
	term_style.bg_color = Color("0d0d0d")
	term_style.border_color = Color("333333")
	term_style.set_border_width_all(1)
	term_style.set_corner_radius_all(0)
	term_style.set_content_margin_all(6)
	terminal_strip.add_theme_stylebox_override("panel", term_style)

	# Terminal header label
	terminal_header.add_theme_color_override("font_color", Color("888888"))
	terminal_header.add_theme_font_size_override("font_size", 11)

	# Terminal output text
	var code_font = preload("res://Textures/Fonts/JetBrainsMono/JetBrainsMono-Regular.ttf")
	terminal_output.add_theme_font_override("normal_font", code_font)
	terminal_output.add_theme_font_size_override("normal_font_size", 12)
	terminal_output.add_theme_color_override("default_color", Color("00ff41"))  # Matrix green

func _style_browser_screen():
	# Browser toolbar styling
	var toolbar_style = StyleBoxFlat.new()
	toolbar_style.bg_color = Color("e0e0e0")
	toolbar_style.set_content_margin_all(6)

	# Address bar
	browser_address.add_theme_color_override("font_color", Color("333333"))
	browser_address.add_theme_font_size_override("font_size", 13)

	# Back button
	var btn_style = StyleBoxFlat.new()
	btn_style.bg_color = Color("d0d0d0")
	btn_style.border_color = Color("aaaaaa")
	btn_style.set_border_width_all(1)
	btn_style.set_corner_radius_all(4)
	btn_style.set_content_margin_all(6)
	browser_back_btn.add_theme_stylebox_override("normal", btn_style)
	browser_back_btn.add_theme_color_override("font_color", Color("333333"))
	browser_back_btn.add_theme_font_size_override("font_size", 12)

	# Browser preview text
	browser_preview.add_theme_color_override("default_color", Color("222222"))
	browser_preview.add_theme_font_size_override("normal_font_size", 14)

func _style_action_buttons():
	# Overflow Stack button — orange themed
	var os_style = StyleBoxFlat.new()
	os_style.bg_color = Color("b05c00")
	os_style.set_corner_radius_all(3)
	os_style.set_content_margin_all(5)
	overflow_stack_button.add_theme_stylebox_override("normal", os_style)
	overflow_stack_button.add_theme_color_override("font_color", Color("ffffff"))
	overflow_stack_button.add_theme_font_size_override("font_size", 11)

	var os_hover = os_style.duplicate()
	os_hover.bg_color = Color("d16d00")
	overflow_stack_button.add_theme_stylebox_override("hover", os_hover)

	# Why button — purple themed (learning)
	if why_button:
		var why_style = StyleBoxFlat.new()
		why_style.bg_color = Color("5e2b97")
		why_style.set_corner_radius_all(3)
		why_style.set_content_margin_all(5)
		why_button.add_theme_stylebox_override("normal", why_style)
		why_button.add_theme_color_override("font_color", Color("ffffff"))
		why_button.add_theme_font_size_override("font_size", 11)

		var why_hover = why_style.duplicate()
		why_hover.bg_color = Color("793bbf")
		why_button.add_theme_stylebox_override("hover", why_hover)

	# Alt-tab button — blue themed
	var at_style = StyleBoxFlat.new()
	at_style.bg_color = Color("2d2d3d")
	at_style.border_color = Color("007acc")
	at_style.set_border_width_all(1)
	at_style.set_corner_radius_all(3)
	at_style.set_content_margin_all(5)
	alt_tab_button.add_theme_stylebox_override("normal", at_style)
	alt_tab_button.add_theme_color_override("font_color", Color("ffffff"))
	alt_tab_button.add_theme_font_size_override("font_size", 11)

	var at_hover = at_style.duplicate()
	at_hover.bg_color = Color("3e3e52")
	alt_tab_button.add_theme_stylebox_override("hover", at_hover)

func _style_layout_panels():
	# Subtle desktop-like panel contrast and tighter spacing.
	var mission_panel = get_node_or_null("IDEScreen/MainContent/MissionPanel")
	var code_panel = get_node_or_null("IDEScreen/MainContent/CodePanel")

	if mission_panel:
		var mission_style = StyleBoxFlat.new()
		mission_style.bg_color = Color("202233")
		mission_style.border_color = Color("343847")
		mission_style.set_border_width_all(1)
		mission_style.set_corner_radius_all(3)
		mission_style.set_content_margin_all(6)
		mission_panel.add_theme_stylebox_override("panel", mission_style)

	if code_panel:
		var code_style = StyleBoxFlat.new()
		code_style.bg_color = Color("1b1d2b")
		code_style.border_color = Color("303648")
		code_style.set_border_width_all(1)
		code_style.set_corner_radius_all(3)
		code_style.set_content_margin_all(6)
		code_panel.add_theme_stylebox_override("panel", code_style)

	if project_tree_panel:
		var tree_style = StyleBoxFlat.new()
		tree_style.bg_color = Color("181a26")
		tree_style.border_color = Color("303648")
		tree_style.set_border_width_all(1)
		tree_style.set_content_margin_all(6)
		project_tree_panel.add_theme_stylebox_override("panel", tree_style)

func _setup_why_ui():
	var mission_vbox = overflow_stack_button.get_parent()
	why_button = Button.new()
	why_button.name = "WhyButton"
	why_button.text = "📘 Purpose of Code"
	why_button.visible = false
	mission_vbox.add_child(why_button)
	mission_vbox.move_child(why_button, overflow_stack_button.get_index())
	why_button.pressed.connect(_on_why_btn_pressed)
	
	why_overlay = overflow_overlay.duplicate()
	why_overlay.name = "WhyOverlay"
	# Explicitly copy the opaque panel style, as duplicate() does not copy dynamic overrides
	if overflow_overlay.has_theme_stylebox_override("panel"):
		why_overlay.add_theme_stylebox_override("panel", overflow_overlay.get_theme_stylebox("panel", "PanelContainer"))
	self.add_child(why_overlay)
	why_overlay.visible = false
	
	var why_close_btn = why_overlay.find_child("StackCloseButton", true, false)
	if why_close_btn:
		var conns = why_close_btn.pressed.get_connections()
		for c in conns:
			why_close_btn.pressed.disconnect(c.callable)
		why_close_btn.pressed.connect(func(): why_overlay.visible = false)
	
	var why_title = why_overlay.find_child("StackLogo", true, false)
	if why_title:
		why_title.text = "📘 Purpose of Code"
		why_title.add_theme_color_override("font_color", Color("a280d4"))
	
	why_text_label = why_overlay.find_child("StackAnswer", true, false)
	if why_text_label:
		why_text_label.text = ""
	
	var votes = why_overlay.find_child("StackVotes", true, false)
	if votes: votes.visible = false
	var q = why_overlay.find_child("StackQuestion", true, false)
	if q: q.visible = false
	var u = why_overlay.find_child("StackUser", true, false)
	if u: u.visible = false

func _setup_tree_ui():
	var main_content = $IDEScreen/MainContent
	var code_panel = main_content.get_node_or_null("CodePanel")
	if not code_panel:
		return
	
	project_tree_panel = PanelContainer.new()
	project_tree_panel.name = "ProjectTreePanel"
	project_tree_panel.custom_minimum_size = Vector2(180, 0)
	
	var tree_vbox = VBoxContainer.new()
	project_tree_panel.add_child(tree_vbox)
	
	var tree_header = Label.new()
	tree_header.text = "📁 EXPLORER"
	tree_header.add_theme_font_size_override("font_size", 11)
	tree_header.add_theme_color_override("font_color", Color("888888"))
	tree_header.custom_minimum_size = Vector2(0, 20)
	tree_vbox.add_child(tree_header)
	
	project_tree_view = Tree.new()
	project_tree_view.name = "ProjectTree"
	project_tree_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	project_tree_view.columns = 1
	project_tree_view.hide_root = false
	
	var font = preload("res://Textures/Fonts/JetBrainsMono/JetBrainsMono-Regular.ttf")
	project_tree_view.add_theme_font_override("font", font)
	project_tree_view.add_theme_font_size_override("font_size", 12)
	project_tree_view.add_theme_color_override("font_color", Color("abb2bf"))
	
	var tree_style = StyleBoxEmpty.new()
	project_tree_view.add_theme_stylebox_override("panel", tree_style)
	
	tree_vbox.add_child(project_tree_view)
	
	var new_split = HSplitContainer.new()
	new_split.name = "RightSplit"
	new_split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	
	main_content.remove_child(code_panel)
	main_content.add_child(new_split)
	new_split.add_child(code_panel)
	new_split.add_child(project_tree_panel)

func _render_project_tree(tree_dict: Dictionary, highlight_file: String):
	if not project_tree_view or not project_tree_panel:
		return
	project_tree_view.clear()
	var display_tree := tree_dict.duplicate(true)
	var has_manage_py := tree_dict.has("manage.py")
	var has_project_package := tree_dict.get("mysite", null) is Dictionary
	if has_manage_py and has_project_package:
		# Show the outer project folder explicitly. Its manage.py and the inner
		# mysite settings package are siblings inside this project directory.
		var project_contents: Dictionary = {}
		for key in tree_dict.keys():
			if key != "venv":
				project_contents[key] = tree_dict[key]
		display_tree = {}
		if tree_dict.has("venv"):
			display_tree["venv"] = tree_dict["venv"]
		display_tree["mysite"] = project_contents
	
	var root = project_tree_view.create_item()
	var current_user = "Player"
	if ApiManager.has_method("get_username") and ApiManager.get_username() != "":
		current_user = ApiManager.get_username()
	
	var root_str = "C:\\...\\" + current_user
	var topic = current_challenge.get("topic", "")
	if topic in ["python", "oop", "variables", "functions", "loops"]:
		root_str += "\\PythonProjects"
	elif topic in ["html", "css", "http"]:
		root_str += "\\WebRoot"
	else:
		root_str += "\\Websites"
	
	var active_dir = current_challenge.get("active_dir", "")
	if not has_manage_py and (active_dir == "mysite" or (active_dir != "websites" and current_challenge.has("project_tree") and current_challenge["project_tree"].has("mysite"))):
		root_str += "\\mysite"
	root_str += ">"
	
	root.set_text(0, root_str)
	root.set_custom_color(0, Color("5c6370"))
	
	_build_tree_recursive(display_tree, root, highlight_file.get_file())
	root.collapsed = false

func _build_tree_recursive(current_dict: Dictionary, parent_item: TreeItem, highlight_file: String):
	var keys = current_dict.keys()
	# Sort keys so folders and files are somewhat organized
	keys.sort()
	for key in keys:
		var val = current_dict[key]
		var item = project_tree_view.create_item(parent_item)
		var is_highlighted = (key == highlight_file)
		
		if typeof(val) == TYPE_DICTIONARY:
			# Folder
			if is_highlighted:
				item.set_text(0, "📂 " + str(key))
				item.set_custom_color(0, Color("98c379"))
			else:
				item.set_text(0, "📁 " + str(key))
				item.set_custom_color(0, Color("61afef"))
			_build_tree_recursive(val, item, highlight_file)
			item.collapsed = false
		else:
			# File
			if is_highlighted:
				item.set_text(0, "📝 " + str(key))
				item.set_custom_color(0, Color("98c379"))
			else:
				item.set_text(0, "📄 " + str(key))
				item.set_custom_color(0, Color("abb2bf"))
func _setup_terminal_prefix_ui():
	var code_vbox = code_edit.get_parent()
	if not code_vbox:
		return
	terminal_prefix_label = Label.new()
	terminal_prefix_label.name = "TerminalPrefixLabel"
	terminal_prefix_label.visible = false
	terminal_prefix_label.add_theme_font_size_override("font_size", 12)
	terminal_prefix_label.add_theme_color_override("font_color", Color("7ee787"))
	var code_font = preload("res://Textures/Fonts/JetBrainsMono/JetBrainsMono-Regular.ttf")
	terminal_prefix_label.add_theme_font_override("font", code_font)
	
	var term_style = StyleBoxFlat.new()
	term_style.bg_color = Color("121a2b")
	term_style.border_color = Color("2e4a78")
	term_style.set_border_width_all(1)
	term_style.border_width_bottom = 1
	term_style.corner_radius_top_left = 8
	term_style.corner_radius_top_right = 8
	term_style.content_margin_left = 12
	term_style.content_margin_right = 12
	term_style.content_margin_top = 6
	term_style.content_margin_bottom = 6
	terminal_prefix_label.add_theme_stylebox_override("normal", term_style)
	code_vbox.add_child(terminal_prefix_label)
	code_vbox.move_child(terminal_prefix_label, code_edit.get_index())

func _apply_prof_item_dev_toggle() -> void:
	if not item_button:
		return
	var cid := str(current_challenge.get("id", ""))
	var is_prof := false
	for p in ["markup_", "syntax_", "view_", "query_", "token_", "auth_", "rest_"]:
		if cid.begins_with(p):
			is_prof = true
			break
	if not is_prof:
		return
	var cd := get_node_or_null("/root/CharacterData")
	var allow := true
	if cd and cd.has_method("is_dev_skip"):
		allow = bool(cd.is_dev_skip("dev_allow_items_prof", true))
	item_button.visible = allow
	item_button.disabled = not allow
