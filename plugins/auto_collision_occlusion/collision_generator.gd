@tool
class_name CollisionGenerator
extends RefCounted
## 碰撞形状生成器
## 从TileMapLayer或Sprite2D自动生成CollisionPolygon2D

const TILE_SIZE = 16

## 从TileMapLayer生成碰撞形状
## 原理：扫描所有非空瓦片，找到实心瓦片的边缘轮廓，生成简化多边形
static func generate_for_tilemap(tilemap: TileMapLayer) -> int:
	var used_cells = tilemap.get_used_cells()
	if used_cells.is_empty():
		return 0

	# 创建StaticBody2D容器
	var static_body = StaticBody2D.new()
	static_body.name = "AutoCollision"
	static_body.add_to_group("auto_generated")
	tilemap.add_child(static_body)
	static_body.owner = tilemap.get_tree().edited_scene_root

	# 构建瓦片占用网格
	var cell_set: Dictionary = {}
	for cell in used_cells:
		cell_set[Vector2i(cell.x, cell.y)] = true

	# 找到边界轮廓
	var contours = _find_contours(cell_set)

	# 为每个轮廓生成碰撞多边形
	var count = 0
	for contour in contours:
		if contour.size() < 3:
			continue
		var polygon = _simplify_polygon(contour, 2.0)
		if polygon.size() < 3:
			continue

		var col_poly = CollisionPolygon2D.new()
		col_poly.name = "CollisionPoly_%d" % count
		col_poly.polygon = polygon
		col_poly.one_way_collision = false
		static_body.add_child(col_poly)
		col_poly.owner = tilemap.get_tree().edited_scene_root
		count += 1

	return count

## 从Sprite2D生成碰撞形状
## 原理：读取纹理像素，找到alpha边缘轮廓
static func generate_for_sprite(sprite: Sprite2D) -> int:
	var texture = sprite.texture
	if not texture:
		return 0

	var img = texture.get_image()
	if not img:
		return 0

	# 创建StaticBody2D容器
	var static_body = StaticBody2D.new()
	static_body.name = "AutoCollision"
	static_body.add_to_group("auto_generated")
	sprite.add_child(static_body)
	static_body.owner = sprite.get_tree().edited_scene_root

	# 获取像素数据
	var w = img.get_width()
	var h = img.get_height()
	var alpha_threshold = 128

	# 构建占用网格（降采样提高性能）
	var sample_step = max(1, int(min(w, h) / 64))
	var cell_set: Dictionary = {}
	for y in range(0, h, sample_step):
		for x in range(0, w, sample_step):
			var pixel = img.get_pixel(x, y)
			if pixel.a * 255 > alpha_threshold:
				cell_set[Vector2i(int(x / sample_step), int(y / sample_step))] = true

	if cell_set.is_empty():
		return 0

	# 找轮廓
	var contours = _find_contours(cell_set)
	var count = 0
	var scale = float(sample_step)
	for contour in contours:
		if contour.size() < 3:
			continue
		# 缩放回原始像素坐标
		var scaled = contour.map(func(p): return p * scale)
		var polygon = _simplify_polygon(scaled, scale * 2.0)
		if polygon.size() < 3:
			continue

		# 转换为本地坐标（相对于Sprite中心）
		var offset = Vector2(w * 0.5, h * 0.5)
		polygon = polygon.map(func(p): return p - offset)

		var col_poly = CollisionPolygon2D.new()
		col_poly.name = "CollisionPoly_%d" % count
		col_poly.polygon = polygon
		static_body.add_child(col_poly)
		col_poly.owner = sprite.get_tree().edited_scene_root
		count += 1

	return count

## 查找轮廓
static func _find_contours(cell_set: Dictionary) -> Array:
	if cell_set.is_empty():
		return []

	var contours: Array = []

	# 使用边界追踪算法生成轮廓
	var contour = _trace_contour(cell_set)
	if contour.size() >= 3:
		contours.append(contour)

	# 如果轮廓追踪失败，使用凸包作为后备
	if contours.is_empty() and cell_set.size() > 0:
		var points: Array[Vector2] = []
		for cell in cell_set.keys():
			points.append(Vector2(cell.x * TILE_SIZE + TILE_SIZE * 0.5, cell.y * TILE_SIZE + TILE_SIZE * 0.5))
		var hull = _convex_hull(points)
		if hull.size() >= 3:
			contours.append(hull)

	return contours

## 追踪轮廓（边界追踪算法）
static func _trace_contour(cell_set: Dictionary) -> Array:
	if cell_set.is_empty():
		return []

	# 找到起始点（最左上的瓦片）
	var min_x = 999999
	var min_y = 999999
	for cell in cell_set.keys():
		if cell.x < min_x or (cell.x == min_x and cell.y < min_y):
			min_x = cell.x
			min_y = cell.y

	var start = Vector2i(min_x, min_y)
	var contour: Array = []
	var current = start
	var direction = 0  # 0=右, 1=下, 2=左, 3=上
	var max_steps = cell_set.size() * 4 + 100
	var steps = 0

	# 方向偏移
	var dx = [1, 0, -1, 0]
	var dy = [0, 1, 0, -1]

	# 从起始点开始顺时针追踪
	while steps < max_steps:
		# 添加当前角点
		contour.append(Vector2(current.x * TILE_SIZE, current.y * TILE_SIZE))

		# 尝试右转
		var found = false
		for i in range(4):
			var try_dir = (direction + 3 + i) % 4  # 优先右转
			var next_cell = Vector2i(current.x + dx[try_dir], current.y + dy[try_dir])
			if cell_set.has(next_cell):
				current = next_cell
				direction = try_dir
				found = true
				break

		if not found:
			break

		steps += 1
		if current == start and steps > 2:
			break

	# 如果追踪失败，返回空
	if contour.size() < 3:
		return []

	return contour

## Douglas-Peucker算法简化多边形
static func _simplify_polygon(points: Array, epsilon: float) -> Array:
	if points.size() <= 3:
		return points

	# 找到最大距离的点
	var max_dist = 0.0
	var max_idx = 0
	var start = points[0]
	var end = points[points.size() - 1]

	for i in range(1, points.size() - 1):
		var dist = _point_line_distance(points[i], start, end)
		if dist > max_dist:
			max_dist = dist
			max_idx = i

	if max_dist > epsilon:
		var left = _simplify_polygon(points.slice(0, max_idx + 1), epsilon)
		var right = _simplify_polygon(points.slice(max_idx), epsilon)
		return left.slice(0, -1) + right
	else:
		return [start, end]

## 点到线段的距离
static func _point_line_distance(point: Vector2, line_start: Vector2, line_end: Vector2) -> float:
	var line = line_end - line_start
	var len_sq = line.length_squared()
	if len_sq == 0:
		return point.distance_to(line_start)
	var t = clamp((point - line_start).dot(line) / len_sq, 0.0, 1.0)
	var proj = line_start + t * line
	return point.distance_to(proj)

## 凸包算法（Graham Scan）
static func _convex_hull(points: Array) -> Array:
	if points.size() < 3:
		return points

	# 找到最低点
	var lowest = points[0]
	for p in points:
		if p.y > lowest.y or (p.y == lowest.y and p.x < lowest.x):
			lowest = p

	# 按极角排序
	var sorted = points.duplicate()
	sorted.sort_custom(func(a, b):
		var angle_a = atan2(a.y - lowest.y, a.x - lowest.x)
		var angle_b = atan2(b.y - lowest.y, b.x - lowest.x)
		if abs(angle_a - angle_b) < 0.0001:
			return a.distance_to(lowest) < b.distance_to(lowest)
		return angle_a < angle_b
	)

	# Graham Scan
	var hull: Array = []
	for p in sorted:
		while hull.size() >= 2:
			var a = hull[hull.size() - 2]
			var b = hull[hull.size() - 1]
			if _cross_product(a, b, p) <= 0:
				hull.pop_back()
			else:
				break
		hull.append(p)

	return hull

## 叉积
static func _cross_product(a: Vector2, b: Vector2, c: Vector2) -> float:
	return (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x)
