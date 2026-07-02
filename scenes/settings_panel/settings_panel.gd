class_name SettingsPanel
extends CanvasLayer

const WINDOW_FULLSCREEN: int = 0
const WINDOW_BORDERLESS: int = 1
const WINDOW_WINDOWED: int = 2

const RESOLUTIONS: Array[Vector2i] = [
	Vector2i(1280, 720), Vector2i(1600, 900),
	Vector2i(1920, 1080), Vector2i(2560, 1440),
]

const CONFIG_PATH: String = "user://settings.cfg"

@onready var master_slider: HSlider = %MasterSlider
@onready var music_slider: HSlider = %MusicSlider
@onready var se_slider: HSlider = %SESlider
@onready var master_value: Label = %MasterValue
@onready var music_value: Label = %MusicValue
@onready var se_value: Label = %SEValue
@onready var window_mode_option: OptionButton = %WindowModeOption
@onready var resolution_option: OptionButton = %ResolutionOption
@onready var back_to_menu_btn: Button = %BackToMenuBtn
@onready var quit_btn: Button = %QuitBtn

var _is_visible: bool = false
var _current_window_mode: int = WINDOW_WINDOWED
var _current_resolution: Vector2i = Vector2i(1920, 1080)


func _ready() -> void:
	_populate_options()
	hide()
	_connect_signals()
	_load_settings()
	_apply_saved_settings()


func _populate_options() -> void:
	window_mode_option.add_item("全屏", WINDOW_FULLSCREEN)
	window_mode_option.add_item("无边框窗口", WINDOW_BORDERLESS)
	window_mode_option.add_item("窗口", WINDOW_WINDOWED)
	window_mode_option.selected = WINDOW_WINDOWED

	resolution_option.add_item("1280x720", 0)
	resolution_option.add_item("1600x900", 1)
	resolution_option.add_item("1920x1080", 2)
	resolution_option.add_item("2560x1440", 3)
	resolution_option.selected = 2


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_toggle()
		get_viewport().set_input_as_handled()


func _toggle() -> void:
	_is_visible = not _is_visible
	visible = _is_visible
	if _is_visible:
		_refresh_display()


# ── 信号连接 ──────────────────────────────────

func _connect_signals() -> void:
	master_slider.value_changed.connect(_on_master_slider_changed)
	music_slider.value_changed.connect(_on_music_slider_changed)
	se_slider.value_changed.connect(_on_se_slider_changed)
	window_mode_option.item_selected.connect(_on_window_mode_selected)
	resolution_option.item_selected.connect(_on_resolution_selected)
	back_to_menu_btn.pressed.connect(_on_back_to_menu_pressed)
	quit_btn.pressed.connect(_on_quit_pressed)


# ── 音量滑块 ──────────────────────────────────

func _on_master_slider_changed(value: float) -> void:
	var linear: float = value / 100.0
	AudioManager.set_master_volume(linear)
	master_value.text = str(int(value)) + "%"

func _on_music_slider_changed(value: float) -> void:
	var linear: float = value / 100.0
	AudioManager.set_music_volume(linear)
	music_value.text = str(int(value)) + "%"

func _on_se_slider_changed(value: float) -> void:
	var linear: float = value / 100.0
	AudioManager.set_se_volume(linear)
	se_value.text = str(int(value)) + "%"


# ── 窗口模式 ──────────────────────────────────

func _on_window_mode_selected(index: int) -> void:
	_current_window_mode = index
	match index:
		WINDOW_FULLSCREEN:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		WINDOW_BORDERLESS:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
			DisplayServer.window_set_size(DisplayServer.screen_get_size())
			DisplayServer.window_set_position(Vector2i(0, 0))
		WINDOW_WINDOWED:
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			_center_window()
		_:
			pass
	_update_resolution_option_enabled(index)


func _center_window() -> void:
	var screen_size: Vector2i = DisplayServer.screen_get_size()
	var window_size: Vector2i = DisplayServer.window_get_size()
	var pos: Vector2i = Vector2i((Vector2(screen_size) - Vector2(window_size)) * 0.5)
	DisplayServer.window_set_position(pos)


func _update_resolution_option_enabled(window_mode: int) -> void:
	resolution_option.disabled = (window_mode == WINDOW_FULLSCREEN)


# ── 分辨率 ─────────────────────────────────────

func _on_resolution_selected(index: int) -> void:
	if _current_window_mode != WINDOW_WINDOWED:
		return
	_current_resolution = RESOLUTIONS[index]
	DisplayServer.window_set_size(_current_resolution)
	_center_window()


func _update_resolution_option_enabled(window_mode: int) -> void:
	resolution_option.disabled = (window_mode != WINDOW_WINDOWED)


# ── 返回主界面 / 退出 ────────────────────────

func _on_back_to_menu_pressed() -> void:
	var current_scene: String = get_tree().current_scene.scene_file_path
	if current_scene == "res://scenes/main_menu/main_menu.tscn":
		return
	hide()
	_is_visible = false
	_save_settings()
	SceneManager.switch_to_main_menu()


func _on_quit_pressed() -> void:
	_save_settings()
	get_tree().quit()


func _refresh_display() -> void:
	var current_scene: String = get_tree().current_scene.scene_file_path
	back_to_menu_btn.disabled = (current_scene == "res://scenes/main_menu/main_menu.tscn")
	window_mode_option.selected = _current_window_mode
	resolution_option.selected = _find_resolution_index(_current_resolution)
	_update_resolution_option_enabled(_current_window_mode)


# ── 配置持久化 ────────────────────────────────

func _save_settings() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	cfg.set_value("audio", "master_volume", AudioManager.get_master_volume())
	cfg.set_value("audio", "music_volume", AudioManager.get_music_volume())
	cfg.set_value("audio", "se_volume", AudioManager.get_se_volume())
	cfg.set_value("display", "window_mode", _current_window_mode)
	cfg.set_value("display", "resolution_width", _current_resolution.x)
	cfg.set_value("display", "resolution_height", _current_resolution.y)
	cfg.save(CONFIG_PATH)


func _load_settings() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(CONFIG_PATH) != OK:
		return
	AudioManager.set_master_volume(cfg.get_value("audio", "master_volume", 1.0))
	AudioManager.set_music_volume(cfg.get_value("audio", "music_volume", 0.6))
	AudioManager.set_se_volume(cfg.get_value("audio", "se_volume", 1.0))
	_current_window_mode = int(cfg.get_value("display", "window_mode", WINDOW_WINDOWED))
	var w: int = int(cfg.get_value("display", "resolution_width", 1920))
	var h: int = int(cfg.get_value("display", "resolution_height", 1080))
	_current_resolution = Vector2i(w, h)


func _apply_saved_settings() -> void:
	master_slider.value = AudioManager.get_master_volume() * 100.0
	music_slider.value = AudioManager.get_music_volume() * 100.0
	se_slider.value = AudioManager.get_se_volume() * 100.0
	window_mode_option.selected = _current_window_mode
	resolution_option.selected = _find_resolution_index(_current_resolution)
	_update_resolution_option_enabled(_current_window_mode)
	_on_window_mode_selected(_current_window_mode)
	if _current_window_mode == WINDOW_WINDOWED:
		DisplayServer.window_set_size(_current_resolution)
		_center_window()


func _find_resolution_index(res: Vector2i) -> int:
	for i in range(RESOLUTIONS.size()):
		if RESOLUTIONS[i] == res:
			return i
	return RESOLUTIONS.size() - 1
