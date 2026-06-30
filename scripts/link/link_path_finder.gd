class_name LinkPathFinder
extends RefCounted

# grid: Array[Array]，空位=null，方块=LinkBlock
# 返回路径点数组（含起终点）；空数组表示不可连接
static func find_path(grid: Array, pos1: Vector2i, pos2: Vector2i) -> Array[Vector2i]:
    if _check_direct(grid, pos1, pos2):
        return [pos1, pos2]
    var p: Array[Vector2i] = _check_one_corner(grid, pos1, pos2)
    if not p.is_empty():
        return p
    p = _check_two_corners(grid, pos1, pos2)
    if not p.is_empty():
        return p
    return []

# 0 拐角：同行/同列直连
static func _check_direct(grid: Array, pos1: Vector2i, pos2: Vector2i) -> bool:
    if pos1.x != pos2.x and pos1.y != pos2.y:
        return false
    return _is_line_clear(grid, pos1, pos2)

# 1 拐角
static func _check_one_corner(grid: Array, pos1: Vector2i, pos2: Vector2i) -> Array[Vector2i]:
    var corner1: Vector2i = Vector2i(pos1.x, pos2.y)
    if grid[corner1.y][corner1.x] == null \
       and _is_line_clear(grid, pos1, corner1) \
       and _is_line_clear(grid, corner1, pos2):
        return [pos1, corner1, pos2]
    var corner2: Vector2i = Vector2i(pos2.x, pos1.y)
    if grid[corner2.y][corner2.x] == null \
       and _is_line_clear(grid, pos1, corner2) \
       and _is_line_clear(grid, corner2, pos2):
        return [pos1, corner2, pos2]
    return []

# 2 拐角
static func _check_two_corners(grid: Array, pos1: Vector2i, pos2: Vector2i) -> Array[Vector2i]:
    var grid_rows: int = grid.size()
    var grid_columns: int = grid[0].size()
    for x: int in range(grid_columns):
        var p1: Vector2i = Vector2i(x, pos1.y)
        var p2: Vector2i = Vector2i(x, pos2.y)
        if grid[p1.y][p1.x] == null and grid[p2.y][p2.x] == null \
           and _is_line_clear(grid, pos1, p1) \
           and _is_line_clear(grid, p1, p2) \
           and _is_line_clear(grid, p2, pos2):
            return [pos1, p1, p2, pos2]
    for y: int in range(grid_rows):
        var p1: Vector2i = Vector2i(pos1.x, y)
        var p2: Vector2i = Vector2i(pos2.x, y)
        if grid[p1.y][p1.x] == null and grid[p2.y][p2.x] == null \
           and _is_line_clear(grid, pos1, p1) \
           and _is_line_clear(grid, p1, p2) \
           and _is_line_clear(grid, p2, pos2):
            return [pos1, p1, p2, pos2]
    return []

# 线段无障碍（不含端点）
static func _is_line_clear(grid: Array, start: Vector2i, end: Vector2i) -> bool:
    if start.x == end.x:
        var y_min: int = min(start.y, end.y)
        var y_max: int = max(start.y, end.y)
        for y: int in range(y_min + 1, y_max):
            if grid[y][start.x] != null:
                return false
        return true
    elif start.y == end.y:
        var x_min: int = min(start.x, end.x)
        var x_max: int = max(start.x, end.x)
        for x: int in range(x_min + 1, x_max):
            if grid[start.y][x] != null:
                return false
        return true
    return false
