@tool
class_name OcclusionGenerator
extends RefCounted
## 遮挡区域生成器
## 从TileMapLayer自动生成LightOccluder2D

const TILE_SIZE = 16

## 从TileMapLayer生成遮挡区域
static func generate_for_tilemap(tilemap: TileMapLayer) -> int:
	var used_cells = tilemap.get_used_cells()
	if used_cells.is_empty():
		return 0

	# 构建瓦片占用网格
	var cell_set: Dictionary = {}
	for cell in used_cells:
		cell_set[Vector2i(cell.x, cell.y)] = true

	# 生成遮挡轮廓
	var contours = _generate_occlusion_contours(cell_set)

	var count = 0
	for contour in contours:
		if contour.size() < 3:
			continue

		var occluder = LightOccluder2D.new()
		occluder.name = "Occluder_%d" % count
		occluder.add_to_group("auto_generated")

		var polygon = OccluderPolygon2D.new()
		polygon.polygon = contour
		polygon.cull_mode = OccluderPolygon2D.CULL_DISABLED
		occluder.occluder = polygon

		tilemap.add_child(occluder)
		occluder.owner = tilemap.get_tree().edited_scene_root
		count += 1

	return count

## 生成遮挡轮廓
static func _generate_occlusion_contours(cell_set: Dictionary) -> Array:
	var contours: Array = []

	# 方法：对每个实心瓦片，检查四个方向
	# 如果邻居也是实心的，则该边不需要遮挡
	# 只对暴露的边生成遮挡线段

	var edge_segments: Array = []

	for cell in cell_set.keys():
		var x = cell.x
		var y = cell.y
		var px = x * TILE_SIZE
		var py = y * TILE_SIZE

		# 上边暴露
		if not cell_set.has(Vector2i(x, y - 1)):
			edge_segments.append([Vector2(px, py), Vector2(px + TILE_SIZE, py)])
		# 下边暴露
		if not cell_set.has(Vector2i(x, y + 1)):
			edge_segments.append([Vector2(px, py + TILE_SIZE), Vector2(px + TILE_SIZE, py + TILE_SIZE)])
		# 左边暴露
		if not cell_set.has(Vector2i(x - 1, y)):
			edge_segments.append([Vector2(px, py), Vector2(px, py + TILE_SIZE)])
		# 右边暴露
		if not cell_set.has(Vector2i(x + 1, y)):
			edge_segments.append([Vector2(px + TILE_SIZE, py), Vector2(px + TILE_SIZE, py + TILE_SIZE)])

	if edge_segments.is_empty():
		return []

	# 将相邻边段合并为连续轮廓
	var merged = _merge_edge_segments(edge_segments)

	# 为每个合并后的轮廓创建闭合多边形
	for contour_points in merged:
		if contour_points.size() < 3:
			continue
		# 简化轮廓
		var simplified = _simplify_polygon(contour_points, 1.0)
		if simplified.size() >= 3:
			contours.append(simplified)

	# 如果合并失败，使用凸包作为后备
	if contours.is_empty() and cell_set.size() > 0:
		var points: Array[Vector2] = []
		for cell in cell_set.keys():
			points.append(Vector2(cell.x * TILE_SIZE + TILE_SIZE * 0.5, cell.y * TILE_SIZE + TILE_SIZE * 0.5))
		var hull = _convex_hull(points)
		if hull.size() >= 3:
			contours.append(hull)

	return contours

## 合并相邻边段
static func _merge_edge_segments(segments: Array) -> Array:
	if segments.is_empty():
		return []

	# 构建邻接图
	var point_map: Dictionary = {}
	for seg in segments:
		var a = seg[0]
		var b = seg[1]
		var key_a = "%.1f,%.1f" % [a.x, a.y]
		var key_b = "%.1f,%.1f" % [b.x, b.y]
		if not point_map.has(key_a):
			point_map[key_a] = {"point": a, "neighbors": []}
		if not point_map.has(key_b):
			point_map[key_b] = {"point": b, "neighbors": []}
		point_map[key_a]["neighbors"].append(key_b)
		point_map[key_b]["neighbors"].append(key_a)

	# 追踪轮廓
	var visited_edges: Dictionary = {}
	var contours: Array = []

	for key in point_map.keys():
		for neighbor_key in point_map[key]["neighbors"]:
			var edge_key = "%s-%s" % [key, neighbor_key]
			if visited_edges.has(edge_key):
				continue
			visited_edges[edge_key] = true

			# 追踪一条轮廓
			var contour: Array = []
			var current_key = key
			var next_key = neighbor_key
			var max_steps = segments.size() + 10
			var steps = 0

			while steps < max_steps:
				var pt = point_map[current_key]["point"]
				contour.append(pt)
				visited_edges["%s-%s" % [current_key, next_key]] = true

				# 找下一个未访问的边
				var found_next = false
				for nn in point_map[next_key]["neighbors"]:
					var ek = "%s-%s" % [next_key, nn]
					if not visited_edges.has(ek):
						current_key = next_key
						next_key = nn
						found_next = true
						break

				if not found_next:
					break

				steps += 1
				if next_key == key:
					contour.append(point_map[next_key]["point"])
					break

			if contour.size() >= 3:
				contours.append(contour)

	return contours

## Douglas-Peucker简化
static func _simplify_polygon(points: Array, epsilon: float) -> Array:
	if points.size() <= 3:
		return points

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

## 点到线段距离
static func _point_line_distance(point: Vector2, line_start: Vector2, line_end: Vector2) -> float:
	var line = line_end - line_start
	var len_sq = line.length_squared()
	if len_sq == 0:
		return point.distance_to(line_start)
	var t = clamp((point - line_start).dot(line) / len_sq, 0.0, 1.0)
	var proj = line_start + t * line
	return point.distance_to(proj)

## 凸包
static func _convex_hull(points: Array) -> Array:
	if points.size() < 3:
		return points

	var lowest = points[0]
	for p in points:
		if p.y > lowest.y or (p.y == lowest.y and p.x < lowest.x):
			lowest = p

	var sorted = points.duplicate()
	sorted.sort_custom(func(a, b):
		var angle_a = atan2(a.y - lowest.y, a.x - lowest.x)
		var angle_b = atan2(b.y - lowest.y, b.x - lowest.x)
		if abs(angle_a - angle_b) < 0.0001:
			return a.distance_to(lowest) < b.distance_to(lowest)
		return angle_a < angle_b
	)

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
