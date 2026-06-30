class_name AssetLoader
extends RefCounted

# ====== 扑克牌（记忆翻牌）======

# 返回指定配对数的扑克牌路径列表，每张牌的配对 id 与 path 绑定后整体 shuffle
# 关键：id 必须跟着 path 走，而不是按位置算，否则 shuffle 后会脱节
# count: 需要的配对数（如 HIGH 难度 18 对）
# 返回: [{ "path": String, "id": int }, ...]，长度 = count * 2，位置已随机
static func get_poker_pairs(count: int) -> Array[Dictionary]:
    var dir_path: String = "res://assets/image/card/split"
    var dir: DirAccess = DirAccess.open(dir_path)
    if dir == null:
        push_error("AssetLoader: cannot open card split folder")
        return []

    var all_cards: Array[String] = []
    dir.list_dir_begin()
    var file_name: String = dir.get_next()
    while file_name != "":
        # 只收集当前目录下的 .png 文件，跳过子目录（back/ 等）
        if not dir.current_is_dir():
            var ext: String = file_name.get_extension().to_lower()
            if ext == "png":
                all_cards.append(dir_path + "/" + file_name)
        file_name = dir.get_next()

    if all_cards.size() < count:
        push_error("AssetLoader: not enough card images, need %d, got %d" % [count, all_cards.size()])
        return []

    all_cards.shuffle()
    var selected: Array[String] = all_cards.slice(0, count)

    # id 与 path 绑定后再 shuffle 位置
    var result: Array[Dictionary] = []
    result.resize(count * 2)
    for i: int in range(count):
        result[i * 2] = { "path": selected[i], "id": i }
        result[i * 2 + 1] = { "path": selected[i], "id": i }
    result.shuffle()
    return result

# 返回卡背纹理路径（默认 diamonds_back）
static func get_card_back_path() -> String:
    return "res://assets/image/card/split/back/diamonds_back.png"

# ====== 表情（连连看）======

# 返回指定数量的表情路径列表，每种类型的 id 与 path 绑定后整体 shuffle
# type_count: 类型数；per_type_count: 每种出现次数（必须为偶数）
# 返回: [{ "path": String, "id": int }, ...]，长度 = type_count * per_type_count
static func get_emoji_blocks(type_count: int, per_type_count: int) -> Array[Dictionary]:
    assert(per_type_count % 2 == 0, "AssetLoader: per_type_count must be even, got %d" % per_type_count)

    var dir_path: String = "res://assets/image/match"
    var dir: DirAccess = DirAccess.open(dir_path)
    if dir == null:
        push_error("AssetLoader: cannot open match folder")
        return []

    var emojis: Array[String] = []
    dir.list_dir_begin()
    var file_name: String = dir.get_next()
    while file_name != "":
        if not dir.current_is_dir():
            var ext: String = file_name.get_extension().to_lower()
            if ext == "png":
                emojis.append(dir_path + "/" + file_name)
        file_name = dir.get_next()

    if emojis.size() < type_count:
        push_error("AssetLoader: not enough emoji images, need %d, got %d" % [type_count, emojis.size()])
        return []

    emojis.shuffle()
    var selected: Array[String] = emojis.slice(0, type_count)

    # id 与 path 绑定后再 shuffle 位置
    var result: Array[Dictionary] = []
    result.resize(type_count * per_type_count)
    for i: int in range(type_count):
        for j: int in range(per_type_count):
            result[i * per_type_count + j] = { "path": selected[i], "id": i }
    result.shuffle()
    return result
