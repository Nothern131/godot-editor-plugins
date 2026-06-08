@tool
class_name MapExpander
extends RefCounted
## 地图扩图核心算法
## 基于规则自动扩展TileMapLayer地图

## 瓦片Atlas坐标定义（需要配合实际TileSet）
## 这里使用通用的坐标，用户需要根据实际TileSet调整
const TILES = {
	GRASS = Vector2i(0, 0),
	GRASS_DARK = Vector2i(1, 0),
	PATH = Vector2i(2, 0),
	PATH_EDGE = Vector2i(3, 0),
	WATER = Vector2i(4, 0),
	DEEP_WATER = Vector2i(5, 0),
	TREE = Vector2i(6, 0),
	BUSH = Vector2i(7, 0),
	FLOWER = Vector2i(0, 1),
	CLIFF = Vector2i(1, 1),
	HILL = Vector2i(2, 1),
	FIELD = Vector2i(3, 1),
	FENCE_H = Vector2i(4, 1),
	FENCE_V = Vector2i(5, 1),
	BRIDGE = Vector2i(6, 1),
	SAND = Vector2i(7, 1),
	WALL = Vector2i(0, 2),
	DOOR = Vector2i(1, 2),
	ROOF = Vector2i(2, 2),
	FLOOR = Vector2i(3, 2),
}

## 扩展地图
static func expand_map(tilemap: TileMapLayer, direction: int, size: int, style: int) -> int:
	var used_cells = tilemap.get_used_cells()
	if used_cells.is_empty():
		# 空地图，从原点开始
		return _generate_new_area(tilemap, Rect2i(0, 0, 20, 20), style)

	# 计算当前地图边界
	var min_x = 999999; var min_y = 999999
	var max_x = -999999; var max_y = -999999
	for cell in used_cells:
		min_x = mini(min_x, cell.x)
		min_y = mini(min_y, cell.y)
		max_x = maxi(max_x, cell.x)
		max_y = maxi(max_y, cell.y)

	var expand_rect: Rect2i
	match direction:
		0: expand_rect = Rect2i(max_x + 1, min_y, size, max_y - min_y + 1)
		1: expand_rect = Rect2i(min_x, max_y + 1, max_x - min_x + 1, size)
		2: expand_rect = Rect2i(min_x - size, min_y, size, max_y - min_y + 1)
		3: expand_rect = Rect2i(min_x, min_y - size, max_x - min_x + 1, size)
		4: expand_rect = Rect2i(min_x - size, min_y - size, max_x - min_x + 1 + size * 2, max_y - min_y + 1 + size * 2)

	return _generate_new_area(tilemap, expand_rect, style)

## 根据风格和噪声值获取瓦片坐标
static func _get_tile_for_style(style: int, noise_val: float) -> Vector2i:
	match style:
		0: # 草地+树木
			if noise_val > 0.6:
				return TILES.TREE
			elif noise_val > 0.4:
				return TILES.BUSH
			elif noise_val > 0.3:
				return TILES.FLOWER
			else:
				return TILES.GRASS if noise_val > -0.2 else TILES.GRASS_DARK

		1: # 村庄延伸
			if noise_val > 0.5:
				return TILES.PATH
			elif noise_val > 0.35:
				return TILES.GRASS
			elif noise_val > 0.25 and randi() % 8 == 0:
				return TILES.TREE
			else:
				return TILES.GRASS

		2: # 河流+桥梁
			if abs(noise_val) < 0.08:
				return TILES.BRIDGE
			elif noise_val > 0.0:
				return TILES.WATER
			elif noise_val > -0.1:
				return TILES.DEEP_WATER
			else:
				return TILES.GRASS

		3: # 山地+悬崖
			if noise_val > 0.6:
				return TILES.CLIFF
			elif noise_val > 0.4:
				return TILES.HILL
			elif noise_val > 0.2:
				return TILES.GRASS
			else:
				return TILES.GRASS_DARK

		4: # 农田+篱笆
			if noise_val > 0.3:
				return TILES.FIELD
			elif noise_val > 0.2:
				return TILES.FENCE_H if randi() % 2 == 0 else TILES.FENCE_V
			else:
				return TILES.GRASS

		_:
			return TILES.GRASS

## 生成新区域
static func _generate_new_area(tilemap: TileMapLayer, rect: Rect2i, style: int) -> int:
	var count = 0
	var source_id = _get_first_tile_source(tilemap)
	if source_id == -1:
		return 0

	var noise = FastNoiseLite.new()
	noise.seed = randi()
	noise.frequency = 0.05
	noise.fractal_octaves = 3

	for x in range(rect.position.x, rect.end.x):
		for y in range(rect.position.y, rect.end.y):
			var noise_val = noise.get_noise_2d(x, y)
			var tile_coord = _get_tile_for_style(style, noise_val)
			tilemap.set_cell(Vector2i(x, y), source_id, tile_coord)
			count += 1

	return count

## 自动生成道路（连接现有建筑）
static func generate_roads(tilemap: TileMapLayer) -> int:
	var used_cells = tilemap.get_used_cells()
	if used_cells.size() < 2:
		return 0

	var source_id = _get_first_tile_source(tilemap)
	if source_id == -1:
		return 0

	# 找到所有"建筑"瓦片（墙壁、门、屋顶）
	var building_cells: Array[Vector2i] = []
	for cell in used_cells:
		var data = tilemap.get_cell_tile_data(cell)
		if data:
			var coord = data.get_atlas_coords()
			if coord == TILES.WALL or coord == TILES.DOOR or coord == TILES.ROOF:
				building_cells.append(cell)

	if building_cells.size() < 2:
		return 0

	# 在建筑之间生成道路
	var count = 0
	for i in range(building_cells.size() - 1):
		var from = building_cells[i]
		var to = building_cells[i + 1]
		var path = _find_path(from, to, tilemap)
		for cell in path:
			var existing = tilemap.get_cell_tile_data(cell)
			if not existing:
				tilemap.set_cell(cell, source_id, TILES.PATH)
				count += 1

	return count

## 填充空地
static func fill_empty(tilemap: TileMapLayer, style: int) -> int:
	var used_cells = tilemap.get_used_cells()
	if used_cells.is_empty():
		return 0

	var source_id = _get_first_tile_source(tilemap)
	if source_id == -1:
		return 0

	var min_x = 999999; var min_y = 999999
	var max_x = -999999; var max_y = -999999
	for cell in used_cells:
		min_x = mini(min_x, cell.x)
		min_y = mini(min_y, cell.y)
		max_x = maxi(max_x, cell.x)
		max_y = maxi(max_y, cell.y)

	var count = 0
	var noise = FastNoiseLite.new()
	noise.seed = randi()
	noise.frequency = 0.08

	for x in range(min_x, max_x + 1):
		for y in range(min_y, max_y + 1):
			var cell = Vector2i(x, y)
			if tilemap.get_cell_tile_data(cell) == null:
				var noise_val = noise.get_noise_2d(x, y)
				var tile_coord = _get_tile_for_style(style, noise_val)
				tilemap.set_cell(cell, source_id, tile_coord)
				count += 1

	return count

## 贪心直线寻路
static func _find_path(from: Vector2i, to: Vector2i, tilemap: TileMapLayer) -> Array[Vector2i]:
	var path: Array[Vector2i] = []
	var current = from
	var max_steps = 200
	var steps = 0

	while current != to and steps < max_steps:
		path.append(current)
		var dx = sign(to.x - current.x)
		var dy = sign(to.y - current.y)

		# 优先走直线
		if abs(to.x - current.x) > abs(to.y - current.y):
			current = Vector2i(current.x + dx, current.y)
		else:
			current = Vector2i(current.x, current.y + dy)

		steps += 1

	path.append(to)
	return path

## 获取第一个可用的TileSet Source ID
static func _get_first_tile_source(tilemap: TileMapLayer) -> int:
	var tile_set = tilemap.tile_set
	if not tile_set:
		return -1
	var sources = tile_set.get_source_ids()
	if sources.is_empty():
		return -1
	return sources[0]
