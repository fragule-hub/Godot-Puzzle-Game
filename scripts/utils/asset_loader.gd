class_name AssetLoader
extends RefCounted

# ====== 资源路径清单 ======
# ⚠️ 所有路径必须在此显式列出（static var 让 Godot 导出时追踪到依赖），
#    不能在运行时用 DirAccess.open() 枚举——导出后打包进 PCK，DirAccess 无法访问。

static var CARD_FRONT_PATHS: Array[String] = [
	"res://assets/image/card/split/clubs_10.png",
	"res://assets/image/card/split/clubs_2.png",
	"res://assets/image/card/split/clubs_3.png",
	"res://assets/image/card/split/clubs_4.png",
	"res://assets/image/card/split/clubs_5.png",
	"res://assets/image/card/split/clubs_6.png",
	"res://assets/image/card/split/clubs_7.png",
	"res://assets/image/card/split/clubs_8.png",
	"res://assets/image/card/split/clubs_9.png",
	"res://assets/image/card/split/clubs_A.png",
	"res://assets/image/card/split/clubs_J.png",
	"res://assets/image/card/split/clubs_K.png",
	"res://assets/image/card/split/clubs_Q.png",
	"res://assets/image/card/split/clubs_joker.png",
	"res://assets/image/card/split/diamonds_10.png",
	"res://assets/image/card/split/diamonds_2.png",
	"res://assets/image/card/split/diamonds_3.png",
	"res://assets/image/card/split/diamonds_4.png",
	"res://assets/image/card/split/diamonds_5.png",
	"res://assets/image/card/split/diamonds_6.png",
	"res://assets/image/card/split/diamonds_7.png",
	"res://assets/image/card/split/diamonds_8.png",
	"res://assets/image/card/split/diamonds_9.png",
	"res://assets/image/card/split/diamonds_A.png",
	"res://assets/image/card/split/diamonds_J.png",
	"res://assets/image/card/split/diamonds_K.png",
	"res://assets/image/card/split/diamonds_Q.png",
	"res://assets/image/card/split/diamonds_joker.png",
	"res://assets/image/card/split/hearts_10.png",
	"res://assets/image/card/split/hearts_2.png",
	"res://assets/image/card/split/hearts_3.png",
	"res://assets/image/card/split/hearts_4.png",
	"res://assets/image/card/split/hearts_5.png",
	"res://assets/image/card/split/hearts_6.png",
	"res://assets/image/card/split/hearts_7.png",
	"res://assets/image/card/split/hearts_8.png",
	"res://assets/image/card/split/hearts_9.png",
	"res://assets/image/card/split/hearts_A.png",
	"res://assets/image/card/split/hearts_J.png",
	"res://assets/image/card/split/hearts_K.png",
	"res://assets/image/card/split/hearts_Q.png",
	"res://assets/image/card/split/hearts_joker.png",
	"res://assets/image/card/split/spades_10.png",
	"res://assets/image/card/split/spades_2.png",
	"res://assets/image/card/split/spades_3.png",
	"res://assets/image/card/split/spades_4.png",
	"res://assets/image/card/split/spades_5.png",
	"res://assets/image/card/split/spades_6.png",
	"res://assets/image/card/split/spades_7.png",
	"res://assets/image/card/split/spades_8.png",
	"res://assets/image/card/split/spades_9.png",
	"res://assets/image/card/split/spades_A.png",
	"res://assets/image/card/split/spades_J.png",
	"res://assets/image/card/split/spades_K.png",
	"res://assets/image/card/split/spades_Q.png",
	"res://assets/image/card/split/spades_joker.png",
]

static var CARD_BACK_PATHS: Array[String] = [
	"res://assets/image/card/split/back/clubs_back.png",
	"res://assets/image/card/split/back/diamonds_back.png",
	"res://assets/image/card/split/back/hearts_back.png",
	"res://assets/image/card/split/back/spades_back.png",
]

static var EMOJI_PATHS: Array[String] = [
	"res://assets/image/match/Angry face 256.png",
	"res://assets/image/match/Angry face with horns 256.png",
	"res://assets/image/match/Anguished face 256.png",
	"res://assets/image/match/Anxious face with sweat 256.png",
	"res://assets/image/match/Astonished face 256.png",
	"res://assets/image/match/Beaming face with smiling eyes 256.png",
	"res://assets/image/match/Clown face 256.png",
	"res://assets/image/match/Cold face 256.png",
	"res://assets/image/match/Confounded face 256.png",
	"res://assets/image/match/Confused face 256.png",
	"res://assets/image/match/Cowboy hat face 256.png",
	"res://assets/image/match/Crying face 256.png",
	"res://assets/image/match/Disappointed face 256.png",
	"res://assets/image/match/Disguised face 256.png",
	"res://assets/image/match/Dizzy face 256.png",
	"res://assets/image/match/Dotted line face 256.png",
	"res://assets/image/match/Downcase face with sweat 256.png",
	"res://assets/image/match/Drooling face 256.png",
	"res://assets/image/match/Exploding head 256.png",
	"res://assets/image/match/Expressionless face 256.png",
	"res://assets/image/match/Face blowing a kiss 256.png",
	"res://assets/image/match/Face exhaling 256.png",
	"res://assets/image/match/Face holding back tears 256.png",
	"res://assets/image/match/Face in clouds 256.png",
	"res://assets/image/match/Face savoring food 256.png",
	"res://assets/image/match/Face screaming in fear 256.png",
	"res://assets/image/match/Face vomiting 256.png",
	"res://assets/image/match/Face with diagonal mouth 256.png",
	"res://assets/image/match/Face with hand over mouth 256.png",
	"res://assets/image/match/Face with head bandage 256.png",
	"res://assets/image/match/Face with medical mask 256.png",
	"res://assets/image/match/Face with monocle 256.png",
	"res://assets/image/match/Face with open eyes and hand over mouth 256.png",
	"res://assets/image/match/Face with open mouth 256.png",
	"res://assets/image/match/Face with peeking eye 256.png",
	"res://assets/image/match/Face with raised eyebrow 256.png",
	"res://assets/image/match/Face with rolling eyes 256.png",
	"res://assets/image/match/Face with spiral eyes 256.png",
	"res://assets/image/match/Face with steam from nose 256.png",
	"res://assets/image/match/Face with symbols on mouth 256.png",
	"res://assets/image/match/Face with tears of joy 256.png",
	"res://assets/image/match/Face with thermometer 256.png",
	"res://assets/image/match/Face with tongue 256.png",
	"res://assets/image/match/Face without mouth 256.png",
	"res://assets/image/match/Fearful face 256.png",
	"res://assets/image/match/Flushed face 256.png",
	"res://assets/image/match/Frowning face 256.png",
	"res://assets/image/match/Frowning face with open mouth 256.png",
	"res://assets/image/match/Grimacing face 256.png",
	"res://assets/image/match/Grinning face 256.png",
	"res://assets/image/match/Grinning face with big eyes 256.png",
	"res://assets/image/match/Grinning face with smiling eyes 256.png",
	"res://assets/image/match/Grinning face with sweat 256.png",
	"res://assets/image/match/Grinning squinting face 256.png",
	"res://assets/image/match/Head shaking horizontally 256.png",
	"res://assets/image/match/Head shaking vertically 256.png",
	"res://assets/image/match/Hot face 256.png",
	"res://assets/image/match/Hugging face 256.png",
	"res://assets/image/match/Hushed face 256.png",
	"res://assets/image/match/Kissing face 256.png",
	"res://assets/image/match/Kissing face with closed eyes 256.png",
	"res://assets/image/match/Kissing face with smiling eyes 256.png",
	"res://assets/image/match/Loudly crying face 256.png",
	"res://assets/image/match/Lying face 256.png",
	"res://assets/image/match/Melting face 256.png",
	"res://assets/image/match/Mewing face 256.png",
	"res://assets/image/match/Money mouth face 256.png",
	"res://assets/image/match/Nauseated face 256.png",
	"res://assets/image/match/Nerd face 256.png",
	"res://assets/image/match/Neutral face 256.png",
	"res://assets/image/match/Partying face 256.png",
	"res://assets/image/match/Pensive face 256.png",
	"res://assets/image/match/Persevering face 256.png",
	"res://assets/image/match/Pile of poo 256.png",
	"res://assets/image/match/Pleading face 256.png",
	"res://assets/image/match/Pouting face 256.png",
	"res://assets/image/match/Relieved face 256.png",
	"res://assets/image/match/Robot 256.png",
	"res://assets/image/match/Rolling on the floor laughing 256.png",
	"res://assets/image/match/Sad but relieved face 256.png",
	"res://assets/image/match/Saluting face 256.png",
	"res://assets/image/match/Shaking face 256.png",
	"res://assets/image/match/Shushing face 256.png",
	"res://assets/image/match/Skull 256.png",
	"res://assets/image/match/Sleeping face 256.png",
	"res://assets/image/match/Sleepy face 256.png",
	"res://assets/image/match/Slightly frowning face 256.png",
	"res://assets/image/match/Slightly smiling face 256.png",
	"res://assets/image/match/Smiling face 256.png",
	"res://assets/image/match/Smiling face with halo 256.png",
	"res://assets/image/match/Smiling face with heart-eyes 256.png",
	"res://assets/image/match/Smiling face with hearts 256.png",
	"res://assets/image/match/Smiling face with horns 256.png",
	"res://assets/image/match/Smiling face with smiling eyes 256.png",
	"res://assets/image/match/Smiling face with sunglasses 256.png",
	"res://assets/image/match/Smiling face with tear 256.png",
	"res://assets/image/match/Smirking face 256.png",
	"res://assets/image/match/Sneezing face 256.png",
	"res://assets/image/match/Squinting face with tongue 256.png",
	"res://assets/image/match/Star-struck 256.png",
	"res://assets/image/match/Thinking face 256.png",
	"res://assets/image/match/Tired face 256.png",
	"res://assets/image/match/Unamused face 256.png",
	"res://assets/image/match/Upside-down face 256.png",
	"res://assets/image/match/Weary face 256.png",
	"res://assets/image/match/Winking face 256.png",
	"res://assets/image/match/Winking face with tongue 256.png",
	"res://assets/image/match/Woozy face 256.png",
	"res://assets/image/match/Worried face 256.png",
	"res://assets/image/match/Yawning face 256.png",
	"res://assets/image/match/Zany face 256.png",
	"res://assets/image/match/Zipper-mouth face 256.png",
]


# ====== 扑克牌（记忆翻牌）======

# 返回指定配对数的扑克牌路径列表，每张牌的配对 id 与 path 绑定后整体 shuffle
# 关键：id 必须跟着 path 走，而不是按位置算，否则 shuffle 后会脱节
# count: 需要的配对数（如 HIGH 难度 18 对）
# 返回: [{ "path": String, "id": int }, ...]，长度 = count * 2，位置已随机
static func get_poker_pairs(count: int) -> Array[Dictionary]:
	if CARD_FRONT_PATHS.size() < count:
		push_error("AssetLoader: not enough card images, need %d, got %d" % [count, CARD_FRONT_PATHS.size()])
		return []

	var pool: Array[String] = CARD_FRONT_PATHS.duplicate()
	pool.shuffle()
	var selected: Array[String] = pool.slice(0, count)

	# id 与 path 绑定后再 shuffle 位置
	var result: Array[Dictionary] = []
	result.resize(count * 2)
	for i: int in range(count):
		result[i * 2] = { "path": selected[i], "id": i }
		result[i * 2 + 1] = { "path": selected[i], "id": i }
	result.shuffle()
	return result


# 返回卡背纹理路径
static func get_card_back_path() -> String:
	return CARD_BACK_PATHS[1]  # diamonds_back


# ====== 表情（连连看）======

# 返回指定数量的表情路径列表，每种类型的 id 与 path 绑定后整体 shuffle
# type_count: 类型数；per_type_count: 每种出现次数（必须为偶数）
# 返回: [{ "path": String, "id": int }, ...]，长度 = type_count * per_type_count
static func get_emoji_blocks(type_count: int, per_type_count: int) -> Array[Dictionary]:
	assert(per_type_count % 2 == 0, "AssetLoader: per_type_count must be even, got %d" % per_type_count)

	if EMOJI_PATHS.size() < type_count:
		push_error("AssetLoader: not enough emoji images, need %d, got %d" % [type_count, EMOJI_PATHS.size()])
		return []

	var pool: Array[String] = EMOJI_PATHS.duplicate()
	pool.shuffle()
	var selected: Array[String] = pool.slice(0, type_count)

	# id 与 path 绑定后再 shuffle 位置
	var result: Array[Dictionary] = []
	result.resize(type_count * per_type_count)
	for i: int in range(type_count):
		for j: int in range(per_type_count):
			result[i * per_type_count + j] = { "path": selected[i], "id": i }
	result.shuffle()
	return result
