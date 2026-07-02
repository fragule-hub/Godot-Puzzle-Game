extends Node

enum Scene {
	MAIN_MENU,
	GAME_CONFIG,
	MEMORY_GAME,
	LINK_GAME,
}

const SCENE_PATHS: Dictionary = {
	Scene.MAIN_MENU:   "res://scenes/main_menu/main_menu.tscn",
	Scene.GAME_CONFIG: "res://scenes/game_config/game_config.tscn",
	Scene.MEMORY_GAME: "res://scenes/memory_game/memory_game.tscn",
	Scene.LINK_GAME:   "res://scenes/link_game/link_game.tscn",
}

const TRANSITION_IN_DURATION: float = 0.4
const TRANSITION_OUT_DURATION: float = 0.4
const MIN_BLACK_DURATION: float = 0.2
const TRANSITION_OVERLAY: PackedScene = preload("res://scenes/transition_overlay/transition_overlay.tscn")

var _transition: TransitionOverlay
var _is_transitioning: bool = false

## 所有场景切换的唯一入口
func switch_to(scene: Scene) -> void:
	var path: String = SCENE_PATHS.get(scene, "")
	if path.is_empty():
		push_error("SceneManager: unknown scene %d" % scene)
		return
	# BGM 决策
	match scene:
		Scene.MEMORY_GAME, Scene.LINK_GAME:
			AudioManager.play_bgm(AudioManager.BGM_GAME)
		_:
			AudioManager.play_bgm(AudioManager.BGM_MENU)
	# 切场景前清空 SE 池
	AudioManager.stop_all_se()
	_switch_scene_with_transition(path)


func _switch_scene_with_transition(path: String) -> void:
	if _is_transitioning:
		return
	_is_transitioning = true

	# 1. 开始异步加载场景资源
	ResourceLoader.load_threaded_request(path)

	# 2. 淡入至黑
	var fade_in: Tween = _transition.fade_in(TRANSITION_IN_DURATION)
	await fade_in.finished

	# 3. 等待场景加载完成 + 至少 0.2s 黑屏
	var min_timer: SceneTreeTimer = get_tree().create_timer(MIN_BLACK_DURATION)
	while ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_LOADED:
		await get_tree().process_frame
	if min_timer.time_left > 0.0:
		await min_timer.timeout

	# 4. 切换场景
	var packed_scene: PackedScene = ResourceLoader.load_threaded_get(path) as PackedScene
	if packed_scene == null:
		push_error("SceneManager: failed to load scene: %s" % path)
		get_tree().change_scene_to_file(path)  # 降级同步切换
		_is_transitioning = false
		return
	get_tree().change_scene_to_packed(packed_scene)

	# 5. 淡出
	var fade_out: Tween = _transition.fade_out(TRANSITION_OUT_DURATION)
	await fade_out.finished

	_is_transitioning = false


## 根据 GameSettings.current_game_type 跳转
func switch_to_game() -> void:
	match GameSettings.current_game_type:
		GameSettings.GameType.MEMORY:
			switch_to(Scene.MEMORY_GAME)
		GameSettings.GameType.LINK:
			switch_to(Scene.LINK_GAME)

func switch_to_main_menu() -> void:
	switch_to(Scene.MAIN_MENU)

func go_to_game_config() -> void:
	switch_to(Scene.GAME_CONFIG)

func get_current_scene() -> Scene:
	# 用于设置面板"返回主界面"按钮状态判断
	# ⚠️ 不可在 autoload _ready() 中调用——此时 current_scene 尚未就绪
	var path: String = get_tree().current_scene.scene_file_path
	for scene_enum in SCENE_PATHS:
		if SCENE_PATHS[scene_enum] == path:
			return scene_enum
	return Scene.MAIN_MENU

func _ready() -> void:
	_transition = TRANSITION_OVERLAY.instantiate()
	add_child(_transition)
	# 启动时播菜单 BGM。Autoload _ready 在主场景加载前执行，
	# current_scene 为 null，不能调用 get_current_scene()。
	# project.godot main_scene 固定为 main_menu → 直接播 BGM_MENU。
	AudioManager.play_bgm(AudioManager.BGM_MENU)
