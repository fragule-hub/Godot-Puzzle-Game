# 游戏完善计划：音频系统 / 设置面板 / 制作团队

> Godot 4.7 / GDScript。遵循 `godot-code-style` 规范。

---

## 一、总览

| 模块 | 核心内容 | 优先级 |
|------|---------|--------|
| **音频系统** | AudioManager Autoload + 信号驱动 + 对象池 SE + BGM 淡入淡出 | P0 |
| **场景管理** | SceneManager Autoload — 集中管理所有场景跳转与 BGM 切换 | P0 |
| **设置面板** | ESC 唤出 CanvasLayer、音量/窗口/分辨率控制 | P0 |
| **交互增强** | 悬停动画+音效、记忆游戏配对动画 | P1 |
| **制作团队** | 占位面板，主菜单入口 | P2 |

**现有素材**：`default_bus_layout.tres` 已定义 Master/Music/SE 三总线（均 0 dB）；BGM/SE 文件已就位于 `assets/sound/`。

---

## 二、架构设计

### 2.1 Autoload 注册

```
project.godot [autoload]  （注册顺序 = 加载顺序）
  ├── MCPGameBridge     (已有)
  ├── GameSettings      (已有)
  ├── AudioManager      ★新增 — 纯脚本 Autoload（Node）
  ├── SceneManager      ★新增 — 纯脚本 Autoload（Node）
  └── SettingsPanel     ★新增 — 场景 Autoload（注册 .tscn）
```

**依赖链**：`GameSettings` → `AudioManager` → `SceneManager` → `SettingsPanel`

**注册约定**：
- 纯脚本 Autoload（AudioManager/SceneManager）→ 脚本放 `autoload/`，注册 `.gd`
- 场景 Autoload（SettingsPanel 的 CanvasLayer+UI）→ 场景与脚本放 `scenes/settings_panel/`，注册 `.tscn`

### 2.2 信号驱动流程

**SE 信号流**：方块/卡片/游戏逻辑 **不直接播放音效**，发出 `se_play_requested` 信号 → AudioManager 从对象池取播放器处理。

**场景跳转流**：所有场景 **不直接调用** `get_tree().change_scene_to_file()`，调用 `SceneManager.switch_to()` → SceneManager 处理 BGM 切换 + 场景切换。任何场景 **不在 `_ready()` 中调用 BGM**，BGM 逻辑全部集中在 SceneManager。

### 2.3 音频总线

```
Master  (bus 0, 0 dB)
├── Music  (bus 1, BGM)
└── SE     (bus 2, 音效)
```

通过 `AudioServer.get_bus_index()` 取索引，`AudioServer.set_bus_volume_db()` 调节。**不要**调用 `add_bus()`——会与 .tres 布局冲突。用户调节后持久化到 `user://settings.cfg`。

### 2.4 文件布局

```
res://
├── autoload/
│   ├── game_settings.gd          (已有)
│   ├── audio_manager.gd          ★新增
│   └── scene_manager.gd          ★新增
├── scenes/
│   ├── settings_panel/           ★新增 — 场景 Autoload
│   │   ├── settings_panel.tscn   # 根节点 CanvasLayer
│   │   └── settings_panel.gd
│   ├── credits/                  ★新增
│   │   ├── credits_panel.tscn
│   │   └── credits_panel.gd
│   └── ... (已有模块)
├── assets/sound/                 (已有素材)
│   ├── music/  (欢快乌鸦.wav, 缓慢乌鸦.wav)
│   └── SE/     (click/, hover/, success/, fail/)
└── docs/plan_audio_settings_credits.md
```

---

## 三、AudioManager Autoload

**文件**：`autoload/audio_manager.gd`

### 3.1 常量与键名

```gdscript
extends Node

# BGM 键名
const BGM_MENU: String = "缓慢乌鸦"     # 菜单场景
const BGM_GAME: String = "欢快乌鸦"     # 游戏场景
const BGM_FADE_DURATION: float = 0.8

# SE 键名
const SE_CLICK: String = "click"
const SE_HOVER: String = "hover"
const SE_SUCCESS: String = "success"
const SE_FAIL: String = "fail"
const SE_POOL_SIZE: int = 8
const SE_DEBOUNCE_MS: int = 60
```

### 3.2 BGM 子系统

```gdscript
var _music_player: AudioStreamPlayer       # 单例播放器，输出到 Music 总线
var _bgm_library: Dictionary               # { BGM_MENU: stream, BGM_GAME: stream }
var _current_bgm_key: String = ""
var _fade_tween: Tween

signal se_play_requested(se_name: String)  # 全局 SE 请求信号

func _ready() -> void:
    _bgm_library = {
        BGM_MENU: load("res://assets/sound/music/缓慢乌鸦.wav"),
        BGM_GAME: load("res://assets/sound/music/欢快乌鸦.wav"),
    }
    _music_player = AudioStreamPlayer.new()
    _music_player.bus = "Music"
    add_child(_music_player)
    # ... SE 池初始化、信号连接

func play_bgm(key: String) -> void:
    if _current_bgm_key == key:
        return  # 同一曲不重复切换
    _current_bgm_key = key
    _fade_to(_bgm_library[key])             # 淡出当前 → 切换流 → 淡入

func stop_bgm(fade_out: bool = true) -> void: pass
func _fade_to(stream: AudioStream) -> void: pass
func set_music_volume(linear: float) -> void: pass   # 0.0~1.0 → dB
func get_music_volume() -> float: pass
```

**切换规则**：
- BGM 切换集中在 `SceneManager.switch_to()` 中，场景不自行调用 `play_bgm()`
- 淡入淡出时长 `BGM_FADE_DURATION`（0.8 秒）
- 同一曲不重复切换（`_current_bgm_key == key` 直接 return）

### 3.3 SE 对象池子系统

```gdscript
var _se_pool: Array[AudioStreamPlayer] = []
var _se_library: Dictionary = {}
var _last_play_time: Dictionary = {}        # debounce 记录

func _ready() -> void:
    _se_library = {
        SE_CLICK:   load("res://assets/sound/SE/click/JDSherbert - Ultimate UI SFX Pack - Select - 2.mp3"),
        SE_HOVER:   load("res://assets/sound/SE/hover/JDSherbert - Ultimate UI SFX Pack - Cursor - 3.mp3"),
        SE_SUCCESS: load("res://assets/sound/SE/success/JDSherbert - Ultimate UI SFX Pack - Cancel - 1.mp3"),
        SE_FAIL:    load("res://assets/sound/SE/fail/JDSherbert - Ultimate UI SFX Pack - Error - 1.mp3"),
    }
    for i in range(SE_POOL_SIZE):
        var player: AudioStreamPlayer = AudioStreamPlayer.new()
        player.bus = "SE"
        player.finished.connect(_on_se_finished.bind(player))
        add_child(player)
        _se_pool.append(player)
    se_play_requested.connect(_on_se_play_requested)

func play_se(key: String) -> void:
    var now: int = Time.get_ticks_msec()
    if _last_play_time.has(key) and (now - _last_play_time[key]) < SE_DEBOUNCE_MS:
        return  # debounce 窗口内跳过
    _last_play_time[key] = now
    var player: AudioStreamPlayer = _get_pooled_player()
    if player == null:
        return  # 池满，丢弃
    player.stream = _se_library[key]
    player.play()

func _get_pooled_player() -> AudioStreamPlayer:
    for p in _se_pool:
        if not p.playing:
            return p
    return null

func _on_se_finished(player: AudioStreamPlayer) -> void:
    player.stop()  # 归还池（保留 stream 缓存）

func stop_all_se() -> void:
    for p in _se_pool:
        p.stop()   # 场景切换时调用，不销毁节点、不清 stream

func set_se_volume(linear: float) -> void: pass
func get_se_volume() -> float: pass

func _on_se_play_requested(se_name: String) -> void:
    play_se(se_name)
```

**对象池行为**：
- 初始化创建 `SE_POOL_SIZE` 个播放器，连接 `finished` 信号
- `play_se()` 取空闲播放器播放；命中 debounce 窗口或池满则跳过
- `finished` 仅 `stop()`，保留 stream 缓存以便复用
- 场景切换调 `stop_all_se()`，**不销毁节点、不清 stream**

### 3.4 全局音量控制

所有音量参数统一线性 0.0~1.0，内部 `linear_to_db()` 转换（0 → -80 dB 静音，1 → 0 dB）。

```gdscript
func set_master_volume(linear: float) -> void: pass
func get_master_volume() -> float: pass
```

### 3.5 外部调用方式

```gdscript
# 游戏逻辑用常量键名 emit 信号
AudioManager.se_play_requested.emit(AudioManager.SE_CLICK)
AudioManager.se_play_requested.emit(AudioManager.SE_SUCCESS)
```

**注意**：BGM 不由信号驱动，由 `SceneManager.switch_to()` 直接调用 `AudioManager.play_bgm()`。

---

## 四、SceneManager Autoload

**文件**：`autoload/scene_manager.gd`

```gdscript
extends Node

enum Scene {
    MAIN_MENU,
    GAME_CONFIG,
    MEMORY_GAME,
    LINK_GAME,
}

const SCENE_PATHS: Dictionary = {
    Scene.MAIN_MENU: "res://scenes/main_menu/main_menu.tscn",
    Scene.GAME_CONFIG: "res://scenes/game_config/game_config.tscn",
    Scene.MEMORY_GAME: "res://scenes/memory_game/memory_game.tscn",
    Scene.LINK_GAME: "res://scenes/link_game/link_game.tscn",
}

## 所有场景切换的唯一入口
func switch_to(scene: Scene) -> void:
    var path: String = SCENE_PATHS.get(scene, "")
    if path.is_empty():
        push_error("SceneManager: unknown scene %d" % scene)
        return
    # BGM 决策：游戏场景 → BGM_GAME，菜单场景 → BGM_MENU
    match scene:
        Scene.MEMORY_GAME, Scene.LINK_GAME:
            AudioManager.play_bgm(AudioManager.BGM_GAME)
        _:
            AudioManager.play_bgm(AudioManager.BGM_MENU)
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
```

**BGM 切换时机**：

```
启动 → SceneManager._ready() → play_bgm(BGM_MENU)
点击"开始" → switch_to(MEMORY_GAME) → play_bgm(BGM_GAME)
点击"返回" → switch_to(MAIN_MENU) → play_bgm(BGM_MENU)（同名跳过）
```

场景层零 BGM 代码。新增场景也无需在 `_ready()` 中处理 BGM。

**规避递归**：SceneManager 调 `change_scene_to_file()` 后，新场景 `_ready` 只做自身初始化（绑按钮、连信号），**不再调用 SceneManager**，避免循环。

### 4.1 各场景跳转调用

| 场景 | 调用 |
|------|------|
| `main_menu_ui.gd` | 选择游戏按钮：先设 `GameSettings.current_game_type`，再 `SceneManager.go_to_game_config()` |
| `game_config.gd` | Back → `SceneManager.switch_to_main_menu()`；Start → `SceneManager.switch_to_game()` |
| `memory_game.gd` / `link_game.gd` | HUD Back → `SceneManager.switch_to_main_menu()` |
| `settings_panel.gd` | 返回主界面 → `SceneManager.switch_to_main_menu()` |

---

## 五、BaseClickableItem 悬停增强

**文件**：`scenes/clickable/base_clickable_item.gd`

### 5.1 设计原则

- **基类只做悬停**：scale 动画 + hover/click SE 信号。点击只发 `item_clicked` + `SE_CLICK`，**不做任何视觉反馈**
- **点击视觉是子类的事**：LinkBlock 用 select 弹跳，MemoryCard 用翻牌——各不相同
- 基类维护唯一 `_hover_tween`，子类 scale 动画自行创建 Tween，互不干涉

### 5.2 新增成员

```gdscript
const HOVER_SCALE: float = 1.1
const HOVER_DURATION: float = 0.1

var _is_hovered: bool = false
var _hover_tween: Tween

signal hovered(item: BaseClickableItem)
signal unhovered(item: BaseClickableItem)

func _kill_hover_tween() -> void:
    if _hover_tween and _hover_tween.is_valid():
        _hover_tween.kill()

func _apply_hover(target: Vector2) -> void:
    if _hover_tween and _hover_tween.is_valid():
        _hover_tween.kill()
    _hover_tween = create_tween()
    _hover_tween.tween_property(self, "scale", target, HOVER_DURATION).set_ease(Tween.EASE_OUT)

func _on_mouse_entered() -> void:
    _is_hovered = true
    _apply_hover(Vector2(HOVER_SCALE, HOVER_SCALE))
    AudioManager.se_play_requested.emit(AudioManager.SE_HOVER)
    hovered.emit(self)

func _on_mouse_exited() -> void:
    _is_hovered = false
    _apply_hover(Vector2.ONE)
    unhovered.emit(self)

func _on_input_event(_viewport: Node, event: InputEvent, _shape_idx: int) -> void:
    if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
        AudioManager.se_play_requested.emit(AudioManager.SE_CLICK)
        item_clicked.emit(self)

func _ready() -> void:
    input_event.connect(_on_input_event)
    mouse_entered.connect(_on_mouse_entered)
    mouse_exited.connect(_on_mouse_exited)
```

### 5.3 子类点击视觉

- **LinkBlock**：`select()` 弹跳即点击反馈，与基类 `_hover_tween` 各走各的，弹跳结束后悬停状态由鼠标重入自然恢复
- **MemoryCard**：`flip_to_front()` 翻牌即点击反馈

### 5.4 交互接口总结

| 交互 | 动画 | SE | 管理位置 |
|------|------|-----|---------|
| 悬停 | scale → 1.1 | `SE_HOVER` | BaseClickableItem |
| 取消悬停 | scale → 1.0 | 无 | BaseClickableItem |
| 点击 | 无（仅发信号） | `SE_CLICK` | BaseClickableItem |
| 选中（LinkBlock） | `select()` 弹跳 | 无 | LinkBlock |
| 翻牌（MemoryCard） | `flip_to_front()` | 无 | MemoryCard |
| 配对成功 | `set_matched()` 缩小→放大→消失 | `SE_SUCCESS`（Game 层发） | MemoryCard / Game 层 |

---

## 六、记忆翻牌 — SE 与配对动画

**文件**：`scenes/memory_game/memory_game.gd` + `scenes/clickable/memory_card.gd`

### 6.1 MemoryCard 配对成功动画

```gdscript
func set_matched() -> void:
    is_matched = true
    disable_input()
    var tween: Tween = create_tween()
    tween.set_parallel(false)
    tween.tween_property(self, "scale", Vector2(0.85, 0.85), 0.08).set_ease(Tween.EASE_OUT)
    tween.tween_property(self, "scale", Vector2(1.15, 1.15), 0.35).set_ease(Tween.EASE_OUT)
    tween.parallel().tween_property(self, "modulate:a", 0.0, 0.35).set_ease(Tween.EASE_OUT)
    tween.tween_callback(queue_free)
```

### 6.2 SE 触发

**点击音效**：BaseClickableItem 已处理，MemoryCard 继承自动生效。

**成功/失败音效**：在 `memory_game.gd` 的 `_check_match()` 中（保持现有 `pending_pairs` 的 Dictionary pair 结构）：

```gdscript
func _check_match(card_a: MemoryCard, card_b: MemoryCard) -> void:
    if card_a.item_id == card_b.item_id:
        AudioManager.se_play_requested.emit(AudioManager.SE_SUCCESS)
        card_a.set_matched()
        card_b.set_matched()
        matched_pairs += 1
        game_hud.set_status("配对: %d/%d" % [matched_pairs, total_pairs])
        selection_changed.emit(null)
        if matched_pairs == total_pairs:
            game_won.emit()
    else:
        AudioManager.se_play_requested.emit(AudioManager.SE_FAIL)
        var pair: Dictionary = {card1=card_a, card2=card_b}
        pending_pairs.append(pair)
        get_tree().create_timer(1.0).timeout.connect(func() -> void:
            _on_flip_back_timeout(pair)
        , CONNECT_ONE_SHOT)
```

**时点**：成功/失败音效在翻牌动画完成后（`flipped` 信号触发 `_check_match`）发声。

---

## 七、连连看 — SE 集成

**文件**：`scenes/link_game/link_game.gd`

**点击音效**：BaseClickableItem 已处理。

**成功音效**：`_on_item_clicked()` 匹配成功路径（寻路成功、绘制线后、消除方块前）：

```gdscript
if not path.is_empty():
    AudioManager.se_play_requested.emit(AudioManager.SE_SUCCESS)
    selected_block.remove_animation()
    block.remove_animation()
    path_line.draw_path(path, card_size, board_origin, GameSettings.BLOCK_SPACING)
    # ...后续 grid 清理、计数
```

**失败音效**：无（点击不匹配方块不消除，玩家可重选）。

**场景切换**：HUD Back → `SceneManager.switch_to_main_menu()`。BGM 由 SceneManager 处理，link_game.gd 无 BGM 代码。

---

## 八、设置面板（场景 Autoload）

**文件**：`scenes/settings_panel/settings_panel.gd` + `settings_panel.tscn`

**注册**：`project.godot [autoload]` 注册 `.tscn`。根节点 CanvasLayer 挂 `settings_panel.gd`，整个场景树常驻。

### 8.1 场景结构

```
SettingsPanel (CanvasLayer)
└── PanelContainer (Control, 全屏遮挡 + 半透明暗色背景)
    └── CenterContainer
        └── Panel (style_card_bg, 600x500, 锚点居中)
            └── VBoxContainer
                ├── TitleLabel ("设置", style_label_title)
                ├── HSeparator
                ├── VBoxContainer (SoundSection)
                │   ├── SectionLabel ("声音", style_label_body)
                │   ├── HBoxContainer
                │   │   ├── Label ("主音量")
                │   │   ├── HSlider (%MasterSlider, 0-100, step 1)
                │   │   └── Label (%MasterValue, "100%")
                │   ├── HBoxContainer (音乐, %MusicSlider, %MusicValue)
                │   └── HBoxContainer (音效, %SESlider, %SEValue)
                ├── HSeparator
                ├── VBoxContainer (DisplaySection)
                │   ├── SectionLabel ("显示", style_label_body)
                │   ├── HBoxContainer
                │   │   ├── Label ("窗口模式")
                │   │   └── OptionButton (%WindowModeOption)
                │   │       ├── "全屏" (FULLSCREEN)
                │   │       ├── "无边框窗口" (BORDERLESS)
                │   │       └── "窗口" (WINDOWED)
                │   └── HBoxContainer
                │       ├── Label ("分辨率")
                │       └── OptionButton (%ResolutionOption)
                │           ├── "1280x720" / "1600x900" / "1920x1080" / "2560x1440"
                ├── HSeparator
                └── VBoxContainer (ActionSection)
                    ├── Button (%BackToMenuBtn, "返回主界面")
                    └── Button (%QuitBtn, "退出游戏", style_btn_normal)
```

### 8.2 生命周期

```gdscript
class_name SettingsPanel
extends CanvasLayer

var _is_visible: bool = false

func _ready() -> void:
    hide()
    _load_settings()           # 从 ConfigFile 加载
    _connect_signals()
    _apply_saved_settings()    # 应用音量/窗口到当前会话

func _unhandled_input(event: InputEvent) -> void:
    # 用 _unhandled_input 而非 _input：让游戏内 UI 先消费事件
    if event.is_action_pressed("ui_cancel"):  # ESC
        _toggle()
        get_viewport().set_input_as_handled()

func _toggle() -> void:
    _is_visible = not _is_visible
    visible = _is_visible
    if _is_visible:
        _refresh_display()
```

### 8.3 音量滑块

```gdscript
func _on_master_slider_changed(value: float) -> void:
    var linear: float = value / 100.0
    AudioManager.set_master_volume(linear)
    %MasterValue.text = str(int(value)) + "%"
# MusicSlider, SESlider 同理
```

### 8.4 窗口模式

```gdscript
const WINDOW_FULLSCREEN: int = 0
const WINDOW_BORDERLESS: int = 1
const WINDOW_WINDOWED: int = 2

func _on_window_mode_selected(index: int) -> void:
    match index:
        WINDOW_FULLSCREEN:
            DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
        WINDOW_BORDERLESS:
            # Godot 4 无 BORDERLESS 常量，需 WINDOWED + flag
            DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
            DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
        WINDOW_WINDOWED:
            DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
            DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
```

**注意**：切全屏/窗口模式需先清 borderless flag。`WINDOW_MODE_MAXIMIZED` 是最大化（有边框），**不是**无边框。

### 8.5 分辨率

```gdscript
const RESOLUTIONS: Array[Vector2i] = [
    Vector2i(1280, 720), Vector2i(1600, 900),
    Vector2i(1920, 1080), Vector2i(2560, 1440)
]

func _on_resolution_selected(index: int) -> void:
    DisplayServer.window_set_size(RESOLUTIONS[index])
# 全屏下 window_set_size 影响有限；项目用 canvas_items + expand，viewport 渲染分辨率不变，
# 分辨率选项主要影响窗口模式下的窗口尺寸。
```

### 8.6 返回主界面 / 退出

```gdscript
func _on_back_to_menu_pressed() -> void:
    var current_scene: String = get_tree().current_scene.scene_file_path
    if current_scene == "res://scenes/main_menu/main_menu.tscn":
        return  # 已在主菜单
    hide()
    _is_visible = false
    SceneManager.switch_to_main_menu()

func _refresh_display() -> void:
    var current_scene: String = get_tree().current_scene.scene_file_path
    %BackToMenuBtn.disabled = (current_scene == "res://scenes/main_menu/main_menu.tscn")

func _on_quit_pressed() -> void:
    _save_settings()
    get_tree().quit()
```

### 8.7 配置持久化

```gdscript
const CONFIG_PATH: String = "user://settings.cfg"
# 结构：
#   [audio] master_volume=1.0 / music_volume=0.6 / se_volume=1.0
#   [display] window_mode=2 / resolution_width=1920 / resolution_height=1080

func _save_settings() -> void:
    var cfg: ConfigFile = ConfigFile.new()
    cfg.set_value("audio", "master_volume", AudioManager.get_master_volume())
    cfg.set_value("audio", "music_volume", AudioManager.get_music_volume())
    cfg.set_value("audio", "se_volume", AudioManager.get_se_volume())
    cfg.set_value("display", "window_mode", _current_window_mode)
    cfg.set_value("display", "resolution_width", _current_resolution.x)
    cfg.set_value("display", "resolution_height", _current_resolution.y)
    cfg.save(CONFIG_PATH)

func _load_settings() -> void: pass
func _apply_saved_settings() -> void: pass   # _ready() 中调用，启动时恢复上次设置
```

**注意**：`GameSettings.current_game_type` / `current_difficulty` 是每局会话状态，不持久化——难度属当次决策，下次启动回默认 MEDIUM。

---

## 九、制作团队场景

**文件**：`scenes/credits/credits_panel.tscn` + `credits_panel.gd`

### 9.1 场景结构

```
CreditsPanel (Control, 全屏)
├── ColorRect (半透明遮罩，点击空白处关闭)
└── CenterContainer
    └── Panel (style_card_bg, 500x400)
        └── VBoxContainer
            ├── TitleLabel ("制作团队", style_label_title)
            ├── HSeparator
            ├── VBoxContainer
            │   ├── Label ("游戏设计：Han", style_label_body)
            │   ├── Label ("程序：Han", style_label_body)
            │   ├── Label ("美术：待补充", style_label_body)
            │   ├── Label ("音乐音效：待补充", style_label_body)
            │   └── Label ("特别鸣谢：Godot Engine", style_label_medium)
            ├── Spacer
            └── Button (%CloseBtn, "关闭")
```

### 9.2 逻辑

```gdscript
class_name CreditsPanel
extends Control

func _ready() -> void:
    %CloseBtn.pressed.connect(_on_close)

func _on_close() -> void:
    queue_free()
```

### 9.3 主菜单集成

`main_menu.tscn` 中新增 `%CreditsBtn`（"制作团队"）。`main_menu_ui.gd` 中：

```gdscript
@onready var credits_btn: Button = %CreditsBtn

func _ready() -> void:
    # ... 已有连接
    credits_btn.pressed.connect(_on_credits_pressed)

func _on_credits_pressed() -> void:
    var panel: CreditsPanel = preload("res://scenes/credits/credits_panel.tscn").instantiate()
    add_child(panel)
```

**BGM**：制作团队面板打开时保持 `BGM_MENU`，无需切换。

---

## 十、实施顺序

```
Phase 1 — 音频基础（无依赖）
  └── AudioManager（总线引用 + BGM + SE 池）→ 注册到 project.godot 并测试

Phase 2 — 场景管理（依赖 Phase 1）
  └── SceneManager + 替换所有 change_scene_to_file() → 注册并测试

Phase 3 — 交互层（依赖 Phase 1）
  ├── BaseClickableItem 悬停增强
  ├── MemoryCard 配对动画（无依赖）
  └── MemoryGame / LinkGame SE 接入

Phase 4 — UI 层（依赖 Phase 1, 2）
  ├── 设置面板场景 → 注册 .tscn 为 Autoload → 测试
  ├── 配置持久化
  └── 制作团队 + 主菜单按钮（无依赖）

Phase 5 — 全量测试
```

**关键**：每个 Phase 完成后立即注册对应 autoload 并测试，不堆到最后。

| 步骤 | 内容 | 产出 |
|------|------|------|
| 1 | AudioManager（总线 + BGM + SE 池） | `autoload/audio_manager.gd` |
| 2 | 注册 AudioManager 并测试 | project.godot |
| 3 | SceneManager + 替换跳转调用 | `autoload/scene_manager.gd` + 4 个场景修改 |
| 4 | 注册 SceneManager 并测试 | project.godot |
| 5 | BaseClickableItem 悬停 + 点击 SE | `base_clickable_item.gd` |
| 6 | MemoryGame / LinkGame SE 接入 | `memory_game.gd` / `link_game.gd` |
| 7 | MemoryCard 配对动画 | `memory_card.gd` |
| 8 | 设置面板场景 | `scenes/settings_panel/*` |
| 9 | 注册 settings_panel.tscn 并测试 | project.godot |
| 10 | 配置持久化 | `settings_panel.gd` |
| 11 | 制作团队场景 | `scenes/credits/*` |
| 12 | 主菜单接入制作团队按钮 | `main_menu_ui.gd` / `.tscn` |
| 13 | 全量测试并修复 | — |

---

## 十一、文件变更清单

### 新建

| 文件 | 说明 |
|------|------|
| `autoload/audio_manager.gd` | AudioManager 纯脚本 Autoload |
| `autoload/scene_manager.gd` | SceneManager 纯脚本 Autoload |
| `scenes/settings_panel/settings_panel.gd` | 设置面板脚本（extends CanvasLayer） |
| `scenes/settings_panel/settings_panel.tscn` | 设置面板场景（注册为 Autoload） |
| `scenes/credits/credits_panel.gd` | 制作团队脚本 |
| `scenes/credits/credits_panel.tscn` | 制作团队场景 |

### 修改

| 文件 | 修改内容 |
|------|---------|
| `project.godot` | 注册 AudioManager、SceneManager、SettingsPanel |
| `scenes/clickable/base_clickable_item.gd` | 悬停检测 + 动画 + hover/click SE 信号 |
| `scenes/clickable/memory_card.gd` | `set_matched()` 配对成功动画 |
| `scenes/memory_game/memory_game.gd` | `_check_match()` 接入 success/fail SE；Back → SceneManager |
| `scenes/link_game/link_game.gd` | 配对成功接入 success SE；Back → SceneManager |
| `scenes/main_menu/main_menu.tscn` | 添加"制作团队"按钮 |
| `scenes/main_menu/main_menu_ui.gd` | 连接制作团队按钮；选择游戏按钮接入 SceneManager |
| `scenes/game_config/game_config.gd` | Back / Start 按钮接入 SceneManager |

---

## 十二、风险与注意事项

| 风险 | 缓解 |
|------|------|
| 全屏/无边框切换兼容性 | 只改 window 模式，viewport 拉伸策略（canvas_items + expand）不变 |
| 对象池并发音效过多 | 同类 SE debounce 60ms；池满丢弃新请求（不抢占正在播的） |
| 场景切换 SE 池清理 | `stop_all_se()` 中 `stop()` 而非 `queue_free()`，节点与 stream 缓存保留 |
| 命名混淆（game_config vs settings_panel） | 难度配置场景放 `scenes/game_config/`，类名 `GameConfig`；系统设置面板放 `scenes/settings_panel/`，类名 `SettingsPanel`——两者职责不同（游戏参数 vs 系统设置） |
| Autoload _ready 时序 | `get_tree().current_scene` 在 autoload _ready 时为 null。SceneManager._ready() 不读 current_scene 直接播 BGM_MENU；SettingsPanel 读 current_scene 的逻辑延后到用户主动触发时 |
| 悬停与 LinkBlock.select() scale 冲突 | 基类 `_hover_tween` 与子类 Tween 独立；弹跳结束后悬停状态由鼠标重入自然恢复 |

---

## 十三、验收标准

1. **BGM**：主菜单/设置播放 `BGM_MENU`，进入游戏播放 `BGM_GAME`，切换有淡入淡出
2. **SE**：点击有 `SE_CLICK`，悬停有 `SE_HOVER`，配对成功有 `SE_SUCCESS`，失败有 `SE_FAIL`
3. **配对动画**：记忆游戏配对成功时卡片缩小→放大→消散
4. **悬停**：卡片/方块鼠标悬停轻微放大并播放悬停音效
5. **设置面板**：ESC 打开/关闭，滑块调节音量实时生效，窗口模式/分辨率可切换，返回主界面/退出正常
6. **制作团队**：主菜单"制作团队"按钮打开面板，点击关闭可返回
7. **配置持久化**：退出后再进入，音量/窗口设置保持上次状态
8. **场景切换**：BGM 不中断（AudioManager 是 Autoload），SE 池在切场景时清理
9. **警告零容忍**：所有新增/修改代码通过 Godot 编辑器的 WARNING 检查
