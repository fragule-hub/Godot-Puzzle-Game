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

**SE 信号流**：方块/卡片/游戏逻辑**统一通过 `AudioManager.play_se(key)` 播放音效**，AudioManager 内部从对象池取播放器处理。全局信号 `se_play_requested` 作为解耦备选保留（AudioManager 内部连接转发到 `play_se`），供未来"需被其他系统监听 SE 事件"的场景使用；常规调用方直接调 `play_se()`，不必发信号。

**场景跳转流**：所有场景 **不直接调用** `get_tree().change_scene_to_file()`，调用 `SceneManager.switch_to()` → SceneManager 处理 BGM 切换 + SE 池清理 + 场景切换。任何场景 **不在 `_ready()` 中调用 BGM**，BGM 逻辑全部集中在 SceneManager。

### 2.3 音频总线

```
Master  (bus 0, Godot 隐式默认总线，0 dB)
├── Music  (bus 1, .tres 定义, BGM)
└── SE     (bus 2, .tres 定义, 音效)
```

通过 `AudioServer.get_bus_index()` 取索引，`AudioServer.set_bus_volume_db()` 调节。**不要**调用 `add_bus()`——会与 .tres 布局冲突。用户调节后持久化到 `user://settings.cfg`。

**dB 转换注意（全局适用）**：`linear_to_db(0.0)` 返回 `-inf`，直接 `set_bus_volume_db(-inf)` 会触发 NaN。**静音统一用 -80.0 dB 截断，不可线性 0 直转**：
```gdscript
var db: float = linear_to_db(linear) if linear > 0.0 else -80.0
```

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

signal se_play_requested(se_name: String)  # 全局 SE 请求信号（保留：便于未来多系统监听 SE 事件）
# ⚠️ 本工程调用方通常直接调 AudioManager.play_se()。se_play_requested 主要供"解耦监听"场景，
#    如有需要可由 AudioManager 内部连接到 play_se 转发（见 3.3 _ready）。

func play_bgm(key: String) -> void:
	if _current_bgm_key == key:
		return  # 同一曲不重复切换
	_current_bgm_key = key
	_fade_to(_bgm_library[key])             # 淡出当前 → 切换流 → 淡入

func stop_bgm(fade_out: bool = true) -> void: pass
func _fade_to(stream: AudioStream) -> void: pass
# set/get_music_volume 实现见 3.4（统一走 _linear_to_db_safe）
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

# ── 合并后的唯一 _ready()：BGM 初始化 + SE 池 + 信号连接 ──
func _ready() -> void:
	# BGM 库与单例播放器
	_bgm_library = {
		BGM_MENU: load("res://assets/sound/music/缓慢乌鸦.wav"),
		BGM_GAME: load("res://assets/sound/music/欢快乌鸦.wav"),
	}
	_music_player = AudioStreamPlayer.new()
	_music_player.bus = "Music"
	add_child(_music_player)

	# SE 库
	_se_library = {
		SE_CLICK:   load("res://assets/sound/SE/click/JDSherbert - Ultimate UI SFX Pack - Select - 2.mp3"),
		SE_HOVER:   load("res://assets/sound/SE/hover/JDSherbert - Ultimate UI SFX Pack - Cursor - 3.mp3"),
		SE_SUCCESS: load("res://assets/sound/SE/success/JDSherbert - Ultimate UI SFX Pack - Cancel - 1.mp3"),
		SE_FAIL:    load("res://assets/sound/SE/fail/JDSherbert - Ultimate UI SFX Pack - Error - 1.mp3"),
	}

	# SE 对象池
	for i in range(SE_POOL_SIZE):
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.bus = "SE"
		player.finished.connect(_on_se_finished.bind(player))
		add_child(player)
		_se_pool.append(player)

	# 全局信号转发（保留解耦能力）
	se_play_requested.connect(_on_se_play_requested)

func play_se(key: String) -> void:
	if not _se_library.has(key):
		push_warning("AudioManager: unknown SE key '%s'" % key)
		return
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

# set/get_se_volume 实现见 3.4（统一走 _linear_to_db_safe）

func _on_se_play_requested(se_name: String) -> void:
	play_se(se_name)
```

**对象池行为**：
- 初始化创建 `SE_POOL_SIZE` 个播放器，连接 `finished` 信号
- `play_se()` 取空闲播放器播放；命中 debounce 窗口或池满则跳过
- `finished` 仅 `stop()`，保留 stream 缓存以便复用
- 场景切换调 `stop_all_se()`，**不销毁节点、不清 stream**

### 3.4 全局音量控制

所有音量参数统一线性 0.0~1.0。**统一用 `_linear_to_db_safe()` 转换**——线性 0 走 -80 dB 截断，避开 `linear_to_db(0)=-inf` 的 NaN 陷阱（见 2.3）。

```gdscript
func _linear_to_db_safe(linear: float) -> float:
	return linear_to_db(linear) if linear > 0.0 else -80.0

func set_master_volume(linear: float) -> void:
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Master"), _linear_to_db_safe(linear))
func set_music_volume(linear: float) -> void:
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), _linear_to_db_safe(linear))
func set_se_volume(linear: float) -> void:
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SE"), _linear_to_db_safe(linear))

func _db_to_linear_safe(db: float) -> float:
	return db_to_linear(db) if db > -80.0 else 0.0

func get_master_volume() -> float:
	return _db_to_linear_safe(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Master")))
func get_music_volume() -> float:
	return _db_to_linear_safe(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music")))
func get_se_volume() -> float:
	return _db_to_linear_safe(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("SE")))
```

### 3.5 外部调用方式

调用方**直接调 `play_se()`**（首选，最简）；信号 `se_play_requested` 保留供"需被其他系统监听 SE"的解耦场景。

```gdscript
# 推荐写法：直接调用
AudioManager.play_se(AudioManager.SE_CLICK)
AudioManager.play_se(AudioManager.SE_SUCCESS)

# 解耦监听场景备选：发信号（AudioManager 内部连了转发）
AudioManager.se_play_requested.emit(AudioManager.SE_CLICK)
```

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
	# 切场景前清空 SE 池：避免上一场景的余音带入新场景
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
- **所有 scale 动画走统一接口**：基类维护唯一 `_scale_tween`，通过 `animate_scale()` 统一管理。悬停和子类点击反馈均走此通道，**任何时候只有一个 tween 在控制 scale**，从根本上消除 tween 冲突

### 5.2 新增成员

```gdscript
const HOVER_SCALE: float = 1.1
const HOVER_DURATION: float = 0.1

var _is_hovered: bool = false
var _scale_tween: Tween        # 唯一的 scale 动画 tween

signal hovered(item: BaseClickableItem)
signal unhovered(item: BaseClickableItem)

# ── 统一的 scale 动画接口 ──────────────────────
# 基类与子类均通过此方法修改 scale，确保同一时间只有一条 tween 控制 scale
# on_complete 支持多步链式调用（如 LinkBlock 弹跳：放大 → 回弹 → 恢复）
func animate_scale(target: Vector2, duration: float, on_complete: Callable = Callable()) -> void:
	if _scale_tween and _scale_tween.is_valid():
		_scale_tween.kill()
	_scale_tween = create_tween()
	_scale_tween.tween_property(self, "scale", target, duration).set_ease(Tween.EASE_OUT)
	if on_complete.is_valid():
		_scale_tween.tween_callback(on_complete)

# ── 杀掉当前 scale tween（reset_* 立即复位时调用）──
func _kill_scale_tween() -> void:
	if _scale_tween and _scale_tween.is_valid():
		_scale_tween.kill()

# ── 悬停 ──────────────────────────────────────

func _on_mouse_entered() -> void:
	_is_hovered = true
	animate_scale(Vector2(HOVER_SCALE, HOVER_SCALE), HOVER_DURATION)
	AudioManager.play_se(AudioManager.SE_HOVER)
	hovered.emit(self)

func _on_mouse_exited() -> void:
	_is_hovered = false
	animate_scale(Vector2.ONE, HOVER_DURATION)
	unhovered.emit(self)

# ── 点击 ──────────────────────────────────────

func _on_input_event(_viewport: Node, event: InputEvent, _shape_idx: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		AudioManager.play_se(AudioManager.SE_CLICK)
		item_clicked.emit(self)

# ── 悬停恢复 ──────────────────────────────────
# 子类动画完成后调用——根据 _is_hovered 将 scale 恢复为悬停或正常状态

func _restore_hover_state() -> void:
	if not is_inside_tree():
		return
	if _is_hovered:
		animate_scale(Vector2(HOVER_SCALE, HOVER_SCALE), HOVER_DURATION)
	else:
		animate_scale(Vector2.ONE, HOVER_DURATION)

func _ready() -> void:
	input_event.connect(_on_input_event)
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
```

### 5.3 子类点击视觉

#### 统一机制

基类提供 `animate_scale(target, duration, on_complete)`，子类通过 `on_complete` 回调链式串联多步动画。

```gdscript
# ── 子类完成点击动画后调用基类的恢复方法 ──
_restore_hover_state()  # 根据 _is_hovered 恢复悬停或正常 scale
```

#### LinkBlock

```gdscript
const SELECT_SCALE: float = 1.25   # 选中弹跳峰值，显著大于悬停 1.1，视觉可辨

func select() -> void:
	is_selected = true
	# 弹跳：先放大 → 回弹 → 恢复悬停
	animate_scale(Vector2(SELECT_SCALE, SELECT_SCALE), 0.1, func() -> void:
		animate_scale(Vector2.ONE, 0.1, _restore_hover_state)
	)

func deselect() -> void:
	is_selected = false
	_restore_hover_state()   # 直接恢复，无需弹跳

func remove_animation() -> void:
	disable_input()
	is_removed = true
	var fade_tween: Tween = create_tween()
	fade_tween.tween_property(self, "modulate:a", 0.0, 0.2)
	animate_scale(Vector2.ZERO, 0.2, queue_free)   # scale 归零走统一通道

func reset_block() -> void:
	is_selected = false
	is_removed = false
	_kill_scale_tween()
	scale = Vector2(1.0, 1.0)
	modulate.a = 1.0
	enable_input()
```

**`select()` 执行序列**（鼠标悬停时）：
```
scale 1.0 → animate_scale(1.25, 0.1) → callback → animate_scale(1.0, 0.1) → _restore_hover_state → animate_scale(1.1, 0.1)
```
从视觉上看就是：1.0 → 1.25（弹起）→ 1.0（回弹）→ 1.1（恢复悬停）。注意 `animate_scale()` 每次调用会杀死前一个 tween，但链式调用中前一个已自然完成，不存在冲突。

#### MemoryCard

`flip_to_front()` / `flip_to_back()` 翻牌使用 shader 参数（rot_y_deg），**不修改 scale**，与 `_scale_tween` 无冲突。在完成回调中加入 `_restore_hover_state()` 作为安全兜底：

```gdscript
# flip_to_front() 完成回调
_flip_tween.chain().tween_callback(func() -> void:
	is_face_up = true
	if not is_matched:
		enable_input()
	_restore_hover_state()      # ★ 安全兜底
	flipped.emit()
)

# flip_to_back() 完成回调同理
```

`set_matched()` 使用统一的 `animate_scale()` 接口：

```gdscript
func set_matched() -> void:
	is_matched = true
	disable_input()
	animate_scale(Vector2(0.85, 0.85), 0.08, func() -> void:
		var fade_tween: Tween = create_tween()
		fade_tween.set_parallel(true)
		fade_tween.tween_property(self, "modulate:a", 0.0, 0.35).set_ease(Tween.EASE_OUT)
		animate_scale(Vector2(1.15, 1.15), 0.35, queue_free)
	)

func reset_card() -> void:
	is_face_up = false
	is_matched = false
	_kill_scale_tween()
	scale = Vector2.ONE
	# ... 恢复 sprite 可见性、shader 参数 ...
	modulate.a = 1.0
	enable_input()
```

#### 两种情况的对比

| 子类 | `disable_input` 周期 | 悬停恢复方式 |
|------|---------------------|-------------|
| **LinkBlock** | `select()` 不 disable input | 显式：`on_complete` 链中调用 `_restore_hover_state()` |
| **MemoryCard** | `flip_to_front()` 全程 disable → 完成 enable | 隐式：`enable_input` 后 `mouse_entered` 重发 + `_restore_hover_state()` 兜底 |

#### 扩展规则

新增子类只需遵守：
1. **通过 `animate_scale()` 修改 scale**，勿自行创建 scale tween
2. **动画完成时调用 `_restore_hover_state()`**

### 5.4 交互接口总结

| 交互 | 动画 | SE | 管理位置 | 悬停恢复 |
|------|------|-----|---------|---------|
| 悬停 | `animate_scale(1.1)` | `SE_HOVER`（`play_se`） | BaseClickableItem | — |
| 取消悬停 | `animate_scale(1.0)` | 无 | BaseClickableItem | — |
| 点击 | 无（仅发信号） | `SE_CLICK`（`play_se`） | BaseClickableItem | — |
| 选中（LinkBlock） | `animate_scale(1.25)` 链式弹跳 | 无 | LinkBlock + `on_complete` 链 | 显式 |
| 取消选中（LinkBlock） | `_restore_hover_state()` | 无 | LinkBlock | 显式 |
| 翻牌（MemoryCard） | shader 参数动画 | 无 | MemoryCard | 隐式 + 显式兜底 |
| 配对成功 | `animate_scale` 缩小→放大 | `SE_SUCCESS`（Game 层 `play_se`） | MemoryCard + `animate_scale` | 节点销毁，无需恢复 |

---

## 六、记忆翻牌 — SE 与配对动画

**文件**：`scenes/memory_game/memory_game.gd` + `scenes/clickable/memory_card.gd`

### 6.1 MemoryCard 配对成功动画

使用 `animate_scale()` 走统一 scale 通道，modulate 渐出单独 tween：

```gdscript
func set_matched() -> void:
	is_matched = true
	disable_input()
	# 缩小
	animate_scale(Vector2(0.85, 0.85), 0.08, func() -> void:
		# 放大 + 透明渐出（并行）
		var fade_tween: Tween = create_tween()
		fade_tween.set_parallel(true)
		fade_tween.tween_property(self, "modulate:a", 0.0, 0.35).set_ease(Tween.EASE_OUT)
		animate_scale(Vector2(1.15, 1.15), 0.35, queue_free)
	)
```

### 6.2 SE 触发

**点击音效**：BaseClickableItem 已处理，MemoryCard 继承自动生效。

**成功/失败音效**：在 `memory_game.gd` 的 `_check_match()` 中（保持现有 `pending_pairs` 的 Dictionary pair 结构）：

```gdscript
func _check_match(card_a: MemoryCard, card_b: MemoryCard) -> void:
	if card_a.item_id == card_b.item_id:
		AudioManager.play_se(AudioManager.SE_SUCCESS)
		card_a.set_matched()
		card_b.set_matched()
		matched_pairs += 1
		game_hud.set_status("配对: %d/%d" % [matched_pairs, total_pairs])
		selection_changed.emit(null)
		if matched_pairs == total_pairs:
			game_won.emit()
	else:
		AudioManager.play_se(AudioManager.SE_FAIL)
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
	AudioManager.play_se(AudioManager.SE_SUCCESS)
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
var _current_window_mode: int = 2      # WINDOW_WINDOWED，与常量初始化顺序匹配
var _current_resolution: Vector2i = Vector2i(1920, 1080)

func _ready() -> void:
	hide()
	_connect_signals()
	_load_settings()           # 从 ConfigFile 加载到 _current_* 与 AudioManager
	_apply_saved_settings()    # 应用音量/窗口到当前会话（含 sync 控件值）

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
	_current_window_mode = index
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
		_:
			pass  # 防御性兜底
	_update_resolution_option_enabled(index)
```

**注意**：切全屏/窗口模式需先清 borderless flag。`WINDOW_MODE_MAXIMIZED` 是最大化（有边框），**不是**无边框。

### 8.5 分辨率

```gdscript
const RESOLUTIONS: Array[Vector2i] = [
	Vector2i(1280, 720), Vector2i(1600, 900),
	Vector2i(1920, 1080), Vector2i(2560, 1440)
]

func _on_resolution_selected(index: int) -> void:
	_current_resolution = RESOLUTIONS[index]
	DisplayServer.window_set_size(_current_resolution)
# 全屏下 window_set_size 影响有限；项目用 canvas_items + expand，viewport 渲染分辨率不变，
# 分辨率选项主要影响窗口模式下的窗口尺寸。

# 全屏时禁用分辨率选项，避免给用户无效控件
func _update_resolution_option_enabled(window_mode: int) -> void:
	%ResolutionOption.disabled = (window_mode == WINDOW_FULLSCREEN)
```

### 8.6 返回主界面 / 退出

```gdscript
func _on_back_to_menu_pressed() -> void:
	var current_scene: String = get_tree().current_scene.scene_file_path
	if current_scene == "res://scenes/main_menu/main_menu.tscn":
		return  # 已在主菜单
	hide()
	_is_visible = false
	_save_settings()              # 离开前持久化当前音量设置
	SceneManager.switch_to_main_menu()

func _refresh_display() -> void:
	var current_scene: String = get_tree().current_scene.scene_file_path
	%BackToMenuBtn.disabled = (current_scene == "res://scenes/main_menu/main_menu.tscn")
	# 同步窗口模式与分辨率控件到 _current_* 状态
	%WindowModeOption.selected = _current_window_mode
	_update_resolution_option_enabled(_current_window_mode)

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

func _load_settings() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(CONFIG_PATH) != OK:
		return  # 首次运行无配置文件，沿用代码默认值
	# 音量（AudioManager 内部 set 即写入总线）
	AudioManager.set_master_volume(cfg.get_value("audio", "master_volume", 1.0))
	AudioManager.set_music_volume(cfg.get_value("audio", "music_volume", 0.6))
	AudioManager.set_se_volume(cfg.get_value("audio", "se_volume", 1.0))
	# 显示
	_current_window_mode = int(cfg.get_value("display", "window_mode", WINDOW_WINDOWED))
	var w: int = int(cfg.get_value("display", "resolution_width", 1920))
	var h: int = int(cfg.get_value("display", "resolution_height", 1080))
	_current_resolution = Vector2i(w, h)

func _apply_saved_settings() -> void:
	# _ready() 中调用，启动时恢复上次设置（同步控件 + 应用到 DisplayServer）
	%MasterSlider.value = AudioManager.get_master_volume() * 100.0
	%MusicSlider.value = AudioManager.get_music_volume() * 100.0
	%SESlider.value = AudioManager.get_se_volume() * 100.0
	%WindowModeOption.selected = _current_window_mode
	%ResolutionOption.selected = _find_resolution_index(_current_resolution)
	_update_resolution_option_enabled(_current_window_mode)
	# 真正应用窗口模式与尺寸（slider 的 value 设置会触发 changed → 已生效，OptionButton 需手动应用）
	_on_window_mode_selected(_current_window_mode)
	if _current_window_mode != WINDOW_FULLSCREEN:
		DisplayServer.window_set_size(_current_resolution)

func _find_resolution_index(res: Vector2i) -> int:
	for i in range(RESOLUTIONS.size()):
		if RESOLUTIONS[i] == res:
			return i
	return RESOLUTIONS.size() - 1  # 兜底：未知分辨率选最大可用
```

**注意**：`GameSettings.current_game_type` / `current_difficulty` 是每局会话状态，不持久化——难度属当次决策，下次启动回默认 MEDIUM。

---

## 九、制作团队场景

**文件**：`scenes/credits/credits_panel.tscn` + `credits_panel.gd`

### 9.1 场景结构

```
CreditsPanel (Control, 全屏)
├── ColorRect (%MaskColorRect, 半透明遮罩，点击空白处关闭)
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

@onready var mask: ColorRect = %MaskColorRect

func _ready() -> void:
	%CloseBtn.pressed.connect(_on_close)
	# 点击半透明遮罩也可关闭
	mask.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed:
			_on_close()
	)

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
| 全屏/无边框切换兼容性 | 只改 window 模式，viewport 拉伸策略（canvas_items + expand）不变；全屏时禁用分辨率选项避免无效控件 |
| 对象池并发音效过多 | 同类 SE debounce 60ms；池满丢弃新请求（不抢占正在播的） |
| 场景切换 SE 池清理 | `switch_to()` 切场景前先 `stop_all_se()`；`stop()` 而非 `queue_free()`，节点与 stream 缓存保留 |
| 命名混淆（game_config vs settings_panel） | 难度配置场景放 `scenes/game_config/`，类名 `GameConfig`；系统设置面板放 `scenes/settings_panel/`，类名 `SettingsPanel`——两者职责不同（游戏参数 vs 系统设置） |
| Autoload _ready 时序 | `get_tree().current_scene` 在 autoload _ready 时为 null。SceneManager._ready() 不读 current_scene 直接播 BGM_MENU；SettingsPanel 读 current_scene 的逻辑延后到用户主动触发时 |
| 悬停与 LinkBlock.select() scale 冲突 | 基类维护唯一 `_scale_tween`，所有 scale 动画走 `animate_scale()` 统一通道；`reset_*` 用 `_kill_scale_tween()` 立即复位；子类动画完成后调用 `_restore_hover_state()` 恢复（不依赖 `mouse_entered` 重发） |
| `linear_to_db(0)=-inf` 触发 NaN | 全局音量统一走 `_linear_to_db_safe()`：线性 0 截断为 -80 dB，不可直接转 |
| SE key 拼错导致运行崩溃 | `play_se()` 先 `_se_library.has(key)` 校验，未知 key 仅 `push_warning` 跳过 |
| 持久化的分辨率不在预设列表 | `_find_resolution_index()` 命中失败兜底选最大可用分辨率，不越界 |

---

## 十三、验收标准

1. **BGM**：主菜单/设置播放 `BGM_MENU`，进入游戏播放 `BGM_GAME`，切换有淡入淡出
2. **SE**：点击有 `SE_CLICK`，悬停有 `SE_HOVER`，配对成功有 `SE_SUCCESS`，失败有 `SE_FAIL`；未知 SE key 仅告警不崩溃
3. **配对动画**：记忆游戏配对成功时卡片缩小→放大→消散
4. **悬停**：卡片/方块鼠标悬停轻微放大并播放悬停音效
5. **选中弹跳**：LinkBlock 选中弹跳峰值（1.25）显著大于悬停（1.1），视觉可辨
6. **设置面板**：ESC 打开/关闭，滑块调节音量实时生效，窗口模式/分辨率可切换，返回主界面/退出正常
7. **分辨率控件**：全屏模式时分辨率 OptionButton 禁用，切回窗口/无边框自动启用
8. **制作团队**：主菜单"制作团队"按钮打开面板，点击关闭可返回
9. **配置持久化**：退出后再进入，音量/窗口/分辨率设置保持上次状态；未知分辨率兜底不报错
10. **场景切换**：BGM 不中断（AudioManager 是 Autoload）；切场景前 SE 池已 `stop_all_se()` 清理，无余音带入新场景
11. **警告零容忍**：所有新增/修改代码通过 Godot 编辑器的 WARNING 检查
