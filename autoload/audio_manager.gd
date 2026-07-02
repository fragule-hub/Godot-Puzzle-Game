extends Node

# ====== BGM ======

const BGM_MENU: String = "缓慢乌鸦"
const BGM_GAME: String = "欢快乌鸦"
const BGM_FADE_DURATION: float = 0.8

var _music_player: AudioStreamPlayer
var _bgm_library: Dictionary = {}
var _current_bgm_key: String = ""
var _fade_tween: Tween

# ====== SE ======

const SE_CLICK: String = "click"
const SE_HOVER: String = "hover"
const SE_SUCCESS: String = "success"
const SE_FAIL: String = "fail"
const SE_POOL_SIZE: int = 4
const MIN_POOL_SIZE: int = 4

var _se_pool: Array[AudioStreamPlayer] = []
var _se_library: Dictionary = {}

# 全局 SE 请求信号（保留：供"需被其他系统监听 SE"的解耦场景；常规调用方直接调 play_se）
signal se_play_requested(se_name: String)

# ====== _ready ======

func _ready() -> void:
	# — BGM 库与单例播放器 —
	_bgm_library = {
		BGM_MENU: load("res://assets/sound/music/缓慢乌鸦.wav"),
		BGM_GAME: load("res://assets/sound/music/欢快乌鸦.wav"),
	}
	_music_player = AudioStreamPlayer.new()
	_music_player.bus = "Music"
	add_child(_music_player)

	# — SE 库 —
	_se_library = {
		SE_CLICK:   load("res://assets/sound/SE/click/JDSherbert - Ultimate UI SFX Pack - Select - 2.mp3"),
		SE_HOVER:   load("res://assets/sound/SE/hover/JDSherbert - Ultimate UI SFX Pack - Cursor - 3.mp3"),
		SE_SUCCESS: load("res://assets/sound/SE/success/JDSherbert - Ultimate UI SFX Pack - Cancel - 1.mp3"),
		SE_FAIL:    load("res://assets/sound/SE/fail/JDSherbert - Ultimate UI SFX Pack - Error - 1.mp3"),
	}

	# — SE 对象池 —
	for i in range(SE_POOL_SIZE):
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.bus = "SE"
		player.finished.connect(_on_se_finished.bind(player))
		add_child(player)
		_se_pool.append(player)

	# 全局信号转发（保留解耦能力）
	se_play_requested.connect(_on_se_play_requested)

# ====== BGM ======

func play_bgm(key: String) -> void:
	if _current_bgm_key == key:
		return
	if not _bgm_library.has(key):
		push_warning("AudioManager: unknown BGM key '%s'" % key)
		return
	_current_bgm_key = key
	_fade_to(_bgm_library[key])

func stop_bgm(fade_out: bool = true) -> void:
	if not fade_out:
		_music_player.stop()
		return
	if _fade_tween and _fade_tween.is_valid():
		_fade_tween.kill()
	_fade_tween = create_tween()
	_fade_tween.tween_property(_music_player, "volume_db", -80.0, BGM_FADE_DURATION)
	_fade_tween.tween_callback(_music_player.stop)

func _fade_to(stream: AudioStream) -> void:
	if _fade_tween and _fade_tween.is_valid():
		_fade_tween.kill()

	if _music_player.playing:
		# 淡出当前 → 切换流 → 淡入
		_fade_tween = create_tween()
		_fade_tween.tween_property(_music_player, "volume_db", -80.0, BGM_FADE_DURATION * 0.4)
		_fade_tween.tween_callback(func() -> void:
			_music_player.stream = stream
			_music_player.play()
		)
		_fade_tween.tween_property(_music_player, "volume_db", 0.0, BGM_FADE_DURATION * 0.6)
	else:
		# 首次直接播
		_music_player.stream = stream
		_music_player.volume_db = 0.0
		_music_player.play()

# ====== SE ======

func play_se(key: String) -> void:
	if not _se_library.has(key):
		push_warning("AudioManager: unknown SE key '%s'" % key)
		return
	var player: AudioStreamPlayer = _get_pooled_player()
	if player == null:
		return
	player.stream = _se_library[key]
	player.play()

func _get_pooled_player() -> AudioStreamPlayer:
	# 找空闲播放器
	for p in _se_pool:
		if not p.playing:
			return p
	# 池满则新建一个
	var player: AudioStreamPlayer = AudioStreamPlayer.new()
	player.bus = "SE"
	player.finished.connect(_on_se_finished.bind(player))
	add_child(player)
	_se_pool.append(player)
	return player

func _on_se_finished(player: AudioStreamPlayer) -> void:
	player.stop()

func stop_all_se() -> void:
	for p in _se_pool:
		p.stop()
	# 清理多余的播放器，保持最少 MIN_POOL_SIZE 个
	while _se_pool.size() > MIN_POOL_SIZE:
		var p: AudioStreamPlayer = _se_pool.back()
		if p.playing:
			break  # 正在播的不硬删
		p.queue_free()
		_se_pool.pop_back()

func _on_se_play_requested(se_name: String) -> void:
	play_se(se_name)

# ====== 全局音量控制 ======

func _linear_to_db_safe(linear: float) -> float:
	return linear_to_db(linear) if linear > 0.0 else -80.0

func _db_to_linear_safe(db: float) -> float:
	return db_to_linear(db) if db > -80.0 else 0.0

func set_master_volume(linear: float) -> void:
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Master"), _linear_to_db_safe(linear))

func get_master_volume() -> float:
	return _db_to_linear_safe(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Master")))

func set_music_volume(linear: float) -> void:
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), _linear_to_db_safe(linear))

func get_music_volume() -> float:
	return _db_to_linear_safe(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music")))

func set_se_volume(linear: float) -> void:
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SE"), _linear_to_db_safe(linear))

func get_se_volume() -> float:
	return _db_to_linear_safe(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("SE")))
