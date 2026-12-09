# coding_challenge_ui.gd — DjangoQuest IDE: VSCode-style coding minigame controller
# Attach to the root Control of coding_challenge_ui.tscn
extends Control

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
@export var show_pre_ide_intro: bool = true
@export var show_laptop_transition: bool = true
var skip_laptop_transition: bool = false

var _attempts: int = 0  # tracks incorrect submissions
var _ai_hint_used: bool = false       # one AI hint per challenge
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
var _ai_hint_text: String = ""        # cached AI hint so player can review it
var _free_hints_revealed: int = 0     # how many free hints are visible in OverflowStack
var MAX_FREE_HINTS: int = 3         # maximum free hints per challenge
var _challenge_active: bool = false   # true while player is working on a challenge (for log censoring)
var _premium_hint_loading: bool = false  # true while premium AI hint is being fetched
var _premium_hint_button: Button = null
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
const PREMIUM_HINT_INSTRUCTIONS := "You are a tutoring assistant. Give exactly 3 short, straight-to-the-point hints. Do NOT reveal the final answer or paste the full correct code. If the user is wrong, explain what concept to look at and what to change, in ≤ 2 sentences per hint. Use bullet points."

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
	mouse_click_sfx.stream = preload("res://Sounds/UI SFX/UIClick_BLEEOOP_Mouse_Click.wav")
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
		if _premium_hint_loading:
			return  # Block close while loading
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
	return _free_hints_revealed + (1 if _ai_hint_used else 0)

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
	_play_challenge_music(current_challenge)
	is_completed = false
	selected_option = -1
	_attempts = 0
	_ai_hint_used = false
	_ai_hint_text = ""
	_free_hints_revealed = 0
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
			var step_label = Label.new()
			step_label.text = str(step_idx) + ". " + step_text
			step_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			step_label.add_theme_color_override("font_color", Color("abb2bf"))
			step_label.add_theme_font_override("font", code_font)
			step_label.add_theme_font_size_override("font_size", 12)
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
	var has_hint = current_challenge.get("hint", "") != "" or current_challenge.get("hints", []).size() > 0
	overflow_stack_button.visible = has_hint
	if has_hint:
		_update_overflow_button_label()


func _create_guided_step_row(step: Dictionary, code_font: Font) -> PanelContainer:
	var row := PanelContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", guided_row_separation)
	var title := Label.new()
	title.name = "StepTitle"
	title.add_theme_font_override("font", code_font)
	title.add_theme_font_size_override("font_size", guided_title_font_size)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var description := Label.new()
	description.name = "StepDescription"
	description.text = str(step.get("description", ""))
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.add_theme_font_size_override("font_size", guided_description_font_size)
	content.add_child(title)
	content.add_child(description)
	var step_hint := str(step.get("hint", ""))
	if not step_hint.is_empty():
		var hint := Button.new()
		hint.name = "StepHintButton"
		hint.text = str(step.get("hint_button_label", guided_hint_button_label))
		hint.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		hint.pressed.connect(_show_guided_step_hint.bind(step_hint))
		content.add_child(hint)
	row.add_child(content)
	return row


func _show_guided_step_hint(step_hint: String) -> void:
	hint_label.text = step_hint
	hint_label.visible = true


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
		var title := content.get_node("StepTitle") as Label
		var description := content.get_node("StepDescription") as Label
		var step := _guided_steps[index]
		var is_done := _guided_completed[index]
		var is_active := index == first_pending
		var state_prefix := guided_completed_prefix if is_done else (guided_active_prefix if is_active else guided_pending_prefix)
		title.text = state_prefix + str(step.get("title", "Step %d" % (index + 1)))
		description.visible = is_active or is_done
		title.add_theme_color_override("font_color", guided_completed_title_color if is_done else (guided_active_title_color if is_active else guided_pending_title_color))
		description.add_theme_color_override("font_color", guided_completed_description_color if is_done else (guided_active_description_color if is_active else guided_pending_description_color))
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
	if trigger == "code_contains":
		if expected.is_empty():
			return false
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
	if ctype == "predict_output":
		terminal_output.text = "[color=#5c6370][i]Run the code to see the output...[/i][/color]"
	elif current_challenge.get("error_output", "") != "":
		terminal_output.text = "[color=#e06c75]" + current_challenge["error_output"] + "[/color]"
	else:
		terminal_output.text = "[color=#5c6370][i]Click ▶ Run to execute...[/i][/color]"

	# Set browser preview initial state
	var output_type = _get_output_type()
	if output_type == "browser":
		browser_address.text = " 🔒 http://127.0.0.1:8000/"
		var error_out = current_challenge.get("error_output", "")
		if error_out != "":
			browser_preview.text = "[color=#cc3333][font_size=14]" + error_out + "[/font_size][/color]"
		else:
			browser_preview.text = "[color=#888888][i]Press ▶ Run in the IDE, then Alt-Tab here to see the result.[/i][/color]"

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
	feedback_label.text = "↺ Code reset to starting template."
	feedback_label.add_theme_color_override("font_color", Color("8b949e"))
	feedback_label.visible = true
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
			return "[color=" + COLOR_FUNCTION + "]" + _escape_bbcode(parts[0]) + "[/color]" + \
				"[color=" + COLOR_NORMAL + "]:[/color]" + \
				"[color=" + COLOR_STRING + "]" + _escape_bbcode(parts[1]) + "[/color]"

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

# (Old guilt-trip _on_hint_pressed removed — hints are now in OverflowStack)

func _update_overflow_button_label():
	var hints_array = _get_hints_array()
	var total = min(hints_array.size(), MAX_FREE_HINTS)
	var remaining = total - min(_free_hints_revealed, total)
	var free_str = "[Free: %d/%d]" % [remaining, total]
	if office_gethub_enabled:
		overflow_stack_button.text = "📚 OverflowStack %s" % free_str
	else:
		var ai_str = "[AI: 0/1]" if _ai_hint_used else "[AI: 1/1]"
		overflow_stack_button.text = "📚 OverflowStack %s %s" % [free_str, ai_str]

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
		"player_typed_only": player_typed_only,
	}

	# ── Multi-tab: build dict of ALL file buffers ──
	var files = current_challenge.get("files", {})
	if not files.is_empty():
		var all_files: Dictionary = {}
		for file_name in files.keys():
			if _file_buffers.has(file_name):
				all_files[file_name] = str(_file_buffers[file_name]).strip_edges()
			else:
				all_files[file_name] = str(files[file_name]).strip_edges()
		result["all_files"] = all_files

	return result

func _ensure_premium_hint_button() -> Button:
	if _premium_hint_button and is_instance_valid(_premium_hint_button):
		return _premium_hint_button

	var stack_vbox = overflow_overlay.get_node_or_null("StackVBox")
	if stack_vbox == null:
		return null

	_premium_hint_button = Button.new()
	_premium_hint_button.text = "Use Premium AI Hint"
	_premium_hint_button.custom_minimum_size = Vector2(0, 34)
	_premium_hint_button.add_theme_font_size_override("font_size", 12)
	_premium_hint_button.pressed.connect(_on_premium_hint_pressed)

	var btn_style = StyleBoxFlat.new()
	btn_style.bg_color = Color("0077cc")
	btn_style.border_color = Color("005999")
	btn_style.set_border_width_all(1)
	btn_style.set_corner_radius_all(4)
	btn_style.set_content_margin_all(6)
	_premium_hint_button.add_theme_stylebox_override("normal", btn_style)
	_premium_hint_button.add_theme_color_override("font_color", Color("ffffff"))

	var hover_style = btn_style.duplicate()
	hover_style.bg_color = Color("1290f0")
	_premium_hint_button.add_theme_stylebox_override("hover", hover_style)

	var disabled_style = btn_style.duplicate()
	disabled_style.bg_color = Color("5b6470")
	disabled_style.border_color = Color("444b54")
	_premium_hint_button.add_theme_stylebox_override("disabled", disabled_style)
	_premium_hint_button.add_theme_color_override("font_disabled_color", Color("d7dce2"))

	stack_vbox.add_child(_premium_hint_button)
	stack_vbox.move_child(_premium_hint_button, stack_user.get_index())
	return _premium_hint_button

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
		emit_signal("hint_used")
	_update_overflow_button_label()
	_show_overflow_stack()

func _on_premium_hint_pressed():
	_play_click()
	if _ai_hint_used:
		_show_overflow_stack()
		return

	if is_completed:
		feedback_label.text = "Premium hint unavailable after the challenge is solved."
		feedback_label.add_theme_color_override("font_color", Color("d19a66"))
		feedback_label.visible = true
		return

	CustomConfirm.prompt(
		"Use Premium AI Hint",
		"Are you sure you want to use your 1 premium AI hint?\n\nIMPORTANT: Be sure to input your thought code first before using this! The AI will analyze what you've typed.",
		_request_premium_ai_hint
	)

func _request_premium_ai_hint():
	if _ai_hint_used:
		_show_overflow_stack()
		return

	var submission = _get_player_submission()
	var expected_answers = current_challenge.get("expected_answers", [])
	var topic = current_challenge.get("topic", "python")
	var language = "python"
	match topic:
		"html":
			language = "html"
		"css":
			language = "css"
		"http":
			language = "text"
		"django":
			language = "django"
		"python", "oop", "variables", "functions", "loops":
			language = "python"

	var challenge_id = current_challenge.get("id", "")
	var expected_output = current_challenge.get("correct_output", "Success!")
	var code_to_check = submission.get("full_text", "")
	if code_to_check == "":
		code_to_check = submission.get("player_typed_only", "")
	# Strip hardcoded template comments before sending to AI
	code_to_check = _strip_code_comments(code_to_check, language)
	var hint_context = _build_ai_context_payload(code_to_check)

	# Lock the OverflowStack so it can't be closed while loading
	_premium_hint_loading = true
	_show_overflow_stack()
	# Show loading state inside the OverflowStack
	stack_answer.bbcode_enabled = true
	var loading_lines: Array[String] = []
	loading_lines.append("[color=#3b4045][b]Accepted Answer[/b][/color]")
	loading_lines.append("")
	loading_lines.append("[color=#61afef]⏳ Generating your Premium AI Hint... Please wait.[/color]")
	loading_lines.append("[color=#5c6370]The AI is analyzing your code. This panel will update automatically.[/color]")
	stack_answer.text = "\n\n".join(loading_lines)
	stack_close_button.disabled = true

	feedback_label.text = "Requesting your premium AI hint..."
	feedback_label.add_theme_color_override("font_color", Color("61afef"))
	feedback_label.visible = true
	var premium_button = _ensure_premium_hint_button()
	if premium_button:
		premium_button.disabled = true
		premium_button.text = "Loading Premium AI Hint..."

	ApiManager.check_code(code_to_check, language, challenge_id, expected_answers, expected_output, hint_context, true)
	var result = await ApiManager.code_checked

	if result.get("offline", false):
		_ai_hint_text = "Premium AI hint is unavailable right now because the server could not be reached. Please try again later."
		_ai_hint_used = false
	elif result.get("ai_hint", "") != "":
		_ai_hint_text = result.get("ai_hint", "")
		_ai_hint_used = true
		emit_signal("hint_used")
	else:
		_ai_hint_text = "The premium assistant could not generate a hint for this attempt. Please try again with a little more code written first."
		_ai_hint_used = false

	# Unlock close and refresh the panel with the actual hint
	_premium_hint_loading = false
	stack_close_button.disabled = false
	_show_overflow_stack()
	if _ai_hint_used:
		feedback_label.text = "Premium AI hint added to OverflowStack."
		feedback_label.add_theme_color_override("font_color", Color("61afef"))
	else:
		feedback_label.text = "Premium AI hint was not used. Try again in a moment."
		feedback_label.add_theme_color_override("font_color", Color("e5c07b"))
	feedback_label.visible = true

func _build_ai_context_payload(active_code: String) -> String:
	# Provide multi-file context (tabs) + strict hinting instructions.
	var files = current_challenge.get("files", {})
	if files.is_empty():
		return "# " + PREMIUM_HINT_INSTRUCTIONS + "\n\n" + active_code

	# Ensure latest active buffer is captured
	if _active_file_name != "":
		_file_buffers[_active_file_name] = code_edit.text

	var parts: Array[String] = []
	parts.append("# " + PREMIUM_HINT_INSTRUCTIONS)
	parts.append("# CONTEXT: This is a multi-file Django-style project. Read ALL files below before hinting.")
	parts.append("# The user may be editing only one file at a time. Do not assume missing files are correct.")
	parts.append("")
	parts.append("### ACTIVE_FILE: " + (_active_file_name if _active_file_name != "" else str(current_challenge.get("active_file", ""))))
	parts.append("")

	# Use buffers if present (includes user edits), otherwise fall back to original challenge files
	var file_names: Array = files.keys()
	file_names.sort()
	for file_name in file_names:
		var content = ""
		if _file_buffers.has(file_name):
			content = str(_file_buffers[file_name])
		else:
			content = str(files[file_name])
		parts.append("### FILE: " + str(file_name))
		parts.append(content)
		parts.append("")

	# Also include the active snippet explicitly (helps models focus)
	parts.append("### USER_ACTIVE_SNIPPET")
	parts.append(active_code)
	return "\n".join(parts)

func _strip_code_comments(code: String, language: String) -> String:
	"""Remove hardcoded template comment lines from code before sending to AI.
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
	if (is_free_type or is_terminal) and not is_completed:
		run_button.disabled = free_type_edit.text.strip_edges() == ""
	_evaluate_active_step()

func _on_code_edit_changed():
	# Enable run button when player has typed something (CodeEdit)
	if (is_free_type or is_terminal) and not is_completed:
		if _active_file_name != "":
			_file_buffers[_active_file_name] = code_edit.text
		run_button.disabled = code_edit.text.strip_edges() == ""
		_refresh_custom_browser_preview()
	_evaluate_active_step()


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
	_play_click()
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

func _show_results(success: bool):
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
		if str(current_challenge.get("id", "")) == "view_activate_venv":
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
	if str(current_challenge.get("validation_mode", "")) == "server_ast":
		print("[CodeCheck] %s: trying AST validation." % str(current_challenge.get("id", "unknown")))
		var code_to_check := str(submission.get("full_text", submission.get("player_typed_only", "")))
		ApiManager.check_code(
			code_to_check,
			str(current_challenge.get("topic", "python")),
			str(current_challenge.get("id", "")),
			expected_answers,
			str(current_challenge.get("correct_output", "")),
			"",
			false
		)
		var result: Dictionary = await ApiManager.code_checked
		if result.get("offline", false):
			# Keep these challenges playable offline: if AST checking cannot be
			# reached, use the challenge's existing local expected-answer matcher.
			print("[CodeCheck] AST unavailable for %s; falling back to local expected-answer matching." % str(current_challenge.get("id", "unknown")))
			_run_free_type_local(submission, expected_answers)
			return
		if result.get("success", false):
			# AST validation evaluates the submitted code, but these editor
			# challenges also teach by extending a provided starter file. Keep
			# that authored context required on the server path too. If it was
			# removed, let the local validator show the regular actionable error.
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
			print("[CodeCheck] AST validation passed for %s." % str(current_challenge.get("id", "unknown")))
			await _handle_server_result(result)
		else:
			# AST grading is the primary check. The local matcher is a fallback
			# for the authored canonical answers when AST grading rejects them.
			print("[CodeCheck] AST validation rejected %s; falling back to local expected-answer matching." % str(current_challenge.get("id", "unknown")))
			_run_free_type_local(submission, expected_answers)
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

		feedback_label.text = "❌ Not quite — check OverflowStack for hints!"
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
		elif str(current_challenge.get("id", "")) == "view_register_app":
			is_correct = _view_register_app_list_is_valid(full_text)
		else:
			for answer in expected_answers:
				var cleaned_ans = _strip_code_comments(str(answer), lang).strip_edges()
				if _submission_matches_answer(full_text, player_typed_only, cleaned_ans, lang):
					is_correct = true
					break

	terminal_output.bbcode_enabled = true

	var custom_error = ""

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
		custom_error = "Required starter import is missing. Keep the provided imports and complete the requested code."
	if is_correct and not _file_scaffolds_are_preserved(submission, expected_answers):
		is_correct = false
		custom_error = "Keep the provided file structure and complete the requested sections."
	if is_correct and str(current_challenge.get("id", "")) != "view_register_app" and not _single_file_scaffold_is_preserved(submission, expected_answers, lang):
		is_correct = false
		custom_error = "Keep the provided code structure and complete the requested sections."

	if is_correct:
		# ── Indentation Check ──
		var indentation_warning = _check_indentation_warning(submission, expected_answers)
		if indentation_warning != "":
			is_correct = false
			custom_error = "IndentationError: " + indentation_warning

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
		feedback_label.text = "❌ Not quite — check OverflowStack for hints!"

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
		linter_label.text = "[color=#e06c75]~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~[/color] [color=#5c6370]syntax error[/color]"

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
			var structure_error := _check_expected_python_indentation(file_content, expected_answers[file_name])
			if not structure_error.is_empty():
				return structure_error
			for answer in expected_answers[file_name]:
				var ans = str(answer)
				for ans_line in ans.split("\n"):
					if ans_line.begins_with("    ") or ans_line.begins_with("\t"):
						var stripped_ans = ans_line.strip_edges()
						for line in file_content.split("\n"):
							if line.strip_edges() == stripped_ans:
								if not line.begins_with("    ") and not line.begins_with("\t"):
									return "Code in " + file_name + " lacks indentation! Python relies on it; real code would need to be indented."
	else:
		var player_text = submission.get("player_typed_only", "")
		var full_text = submission.get("full_text", "")
		var text_to_check = player_text if player_text != "" else full_text
		var structure_error := _check_expected_python_indentation(full_text, expected_answers)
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
								return "Correct logic, but Python relies on indentation. This line would need to be indented inside its block."

		var top_level_indent_error := _find_unexpected_top_level_indent(full_text, expected_answers)
		if not top_level_indent_error.is_empty():
			return top_level_indent_error

	return ""


func _check_expected_python_indentation(source: String, expected_answers) -> String:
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
				return "The indentation levels do not match the code blocks. A method body must be indented farther than its def line, and nested statements must keep that structure."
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
	if event.is_action("interact") or event.is_action("ui_cancel") \
		or event.is_action("up") or event.is_action("down") \
		or event.is_action("left") or event.is_action("right"):
		get_viewport().set_input_as_handled()

# ─── Overflow Stack Popup ───────────────────────────────────────────────────

const OVERFLOW_USERS = [
	"xX_codeMaster69_Xx  •  ⭐ 42,069 rep",
	"django_guru_420  •  ⭐ 1,337 rep",
	"definitely_not_AI  •  ⭐ 99,999 rep",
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
	var premium_status = "Mentor guidance available" if office_gethub_enabled else ("Premium AI used" if _ai_hint_used else "Premium AI available")
	stack_votes.text = "▲ " + str(vote_count) + " votes  •  Free hints %d/%d  •  %s" % [_free_hints_revealed, total_free_hints, premium_status]
	stack_votes.add_theme_color_override("font_color", Color("6a9955"))
	stack_votes.add_theme_font_size_override("font_size", 12)

	stack_answer.bbcode_enabled = true
	stack_answer.scroll_active = true
	stack_answer.scroll_following = true
	stack_answer.fit_content = false
	stack_answer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var thread_lines: Array[String] = []
	thread_lines.append("[color=#3b4045][b]%s[/b][/color]" % ("Community hints" if office_gethub_enabled else "Accepted Answer"))

	if _free_hints_revealed <= 0:
		thread_lines.append("[color=#5c6370]No free hints revealed yet. Click the OverflowStack button again to unlock Hint 1.[/color]")
	else:
		for i in range(_free_hints_revealed):
			var intro = OVERFLOW_INTROS[i % OVERFLOW_INTROS.size()]
			var hint_text = hints_array[i] if i < hints_array.size() else "Review the lesson material and trace the code carefully."
			thread_lines.append("[color=#3b4045][b]Hint %d:[/b] %s%s[/color]" % [i + 1, intro, hint_text])

	if _free_hints_revealed >= total_free_hints and total_free_hints > 0:
		thread_lines.append("[color=#e06c75][b]Free hints exhausted.[/b] The answer will not be shown here.[/color]")

	if _ai_hint_used and not office_gethub_enabled:
		thread_lines.append("")
		thread_lines.append("[color=#0077cc][b]Premium AI Hint:[/b] %s[/color]" % _ai_hint_text)
	elif not office_gethub_enabled:
		thread_lines.append("")
		if _ai_hint_text != "":
			thread_lines.append("[color=#d19a66][b]Premium AI:[/b] %s[/color]" % _ai_hint_text)
		thread_lines.append("[color=#5c6370]Need a stronger nudge? Use your one premium AI hint for this challenge.[/color]")
		thread_lines.append("[color=#c678dd]Pro Tip: You must input your thought code in the IDE first! The AI will analyze your exact attempt.[/color]")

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

	var premium_button = _ensure_premium_hint_button()
	if premium_button:
		premium_button.visible = not office_gethub_enabled
		premium_button.disabled = _ai_hint_used
		premium_button.text = "Premium AI Hint Used" if _ai_hint_used else "Use Premium AI Hint (-0.5 points)"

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

	# ── Display the correct answer in the code editor so the player can learn ──
	var expected = current_challenge.get("expected_answers", [])
	var answer_text = ""
	
	if typeof(expected) == TYPE_ARRAY and not expected.is_empty():
		answer_text = expected[0]
	elif typeof(expected) == TYPE_DICTIONARY:
		if current_challenge.get("topic") == "ai_evaluator":
			answer_text = "# AI Evaluator passed via Encrypted Drive.\n# Your concepts matched the required architecture."
		
	if answer_text != "":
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
	feedback_label.text = "💾 Encrypted Drive activated! Solution uploaded. Review the answer above."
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
