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
	get_tree().change_scene_to_file(path)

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
	# 启动时播菜单 BGM。Autoload _ready 在主场景加载前执行，
	# current_scene 为 null，不能调用 get_current_scene()。
	# project.godot main_scene 固定为 main_menu → 直接播 BGM_MENU。
	AudioManager.play_bgm(AudioManager.BGM_MENU)
