@tool
extends EditorPlugin
## 地图扩图插件 - 基于规则自动扩展TileMapLayer

var dock: Control = null
var direction_option: OptionButton = null
var size_spin: SpinBox = null
var style_option: OptionButton = null
var expand_btn: Button = null
var fill_btn: Button = null
var road_btn: Button = null
var info_label: Label = null

func _enter_tree() -> void:
	dock = _create_dock()
	add_control_to_dock(DOCK_SLOT_RIGHT_BL, dock)


func _create_dock() -> VBoxContainer:
	var container := VBoxContainer.new()
	container.custom_minimum_size = Vector2(220, 0)

	var title = Label.new()
	title.text = "地图扩图器"
	title.add_theme_font_size_override("font_size", 16)
	title.add_theme_color_override("font_color", Color(0.3, 0.8, 0.5))
	container.add_child(title)

	container.add_child(HSeparator.new())

	_add_options_section(container)
	_add_action_buttons(container)
	return container


func _add_options_section(container: VBoxContainer) -> void:
	# 扩展方向
	var dir_label = Label.new()
	dir_label.text = "扩展方向:"
	container.add_child(dir_label)

	direction_option = OptionButton.new()
	direction_option.add_item("向右 (东)", 0)
	direction_option.add_item("向下 (南)", 1)
	direction_option.add_item("向左 (西)", 2)
	direction_option.add_item("向上 (北)", 3)
	direction_option.add_item("四周扩展", 4)
	container.add_child(direction_option)

	# 扩展大小
	var size_label = Label.new()
	size_label.text = "扩展格数:"
	container.add_child(size_label)

	size_spin = SpinBox.new()
	size_spin.min_value = 1
	size_spin.max_value = 50
	size_spin.value = 10
	size_spin.suffix = " 格"
	container.add_child(size_spin)

	# 地形风格
	var style_label = Label.new()
	style_label.text = "地形风格:"
	container.add_child(style_label)

	style_option = OptionButton.new()
	style_option.add_item("草地+树木", 0)
	style_option.add_item("村庄延伸", 1)
	style_option.add_item("河流+桥梁", 2)
	style_option.add_item("山地+悬崖", 3)
	style_option.add_item("农田+篱笆", 4)
	container.add_child(style_option)


func _add_action_buttons(container: VBoxContainer) -> void:
	container.add_child(HSeparator.new())

	# 按钮
	expand_btn = Button.new()
	expand_btn.text = "扩展地图"
	expand_btn.tooltip_text = "在选中TileMapLayer的指定方向扩展地图"
	expand_btn.pressed.connect(_on_expand)
	container.add_child(expand_btn)

	road_btn = Button.new()
	road_btn.text = "自动生成道路"
	road_btn.tooltip_text = "在现有建筑之间自动生成道路"
	road_btn.pressed.connect(_on_generate_roads)
	container.add_child(road_btn)

	fill_btn = Button.new()
	fill_btn.text = "填充空地"
	fill_btn.tooltip_text = "用选定风格填充地图中的空白区域"
	fill_btn.pressed.connect(_on_fill_empty)
	container.add_child(fill_btn)

	container.add_child(HSeparator.new())

	info_label = Label.new()
	info_label.text = "选中TileMapLayer后操作"
	info_label.add_theme_font_size_override("font_size", 11)
	info_label.add_theme_color_override("font_color", Color(0.5, 0.8, 0.5))
	info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	container.add_child(info_label)


func _exit_tree() -> void:
	if dock:
		remove_control_from_docks(dock)
		dock.queue_free()
		dock = null


func _get_tilemap() -> TileMapLayer:
	var selected = EditorInterface.get_selection().get_selected_nodes()
	if selected.is_empty():
		_set_info("请先选中TileMapLayer", Color(1, 0.3, 0.3))
		return null
	var node = selected[0]
	if not node is TileMapLayer:
		_set_info("请选中TileMapLayer节点", Color(1, 0.3, 0.3))
		return null
	return node


func _on_expand() -> void:
	var tilemap = _get_tilemap()
	if not tilemap: return

	var direction = direction_option.selected
	var size = int(size_spin.value)
	var style = style_option.selected

	_set_info("正在扩展地图...", Color(1, 1, 0.5))
	var count = MapExpander.expand_map(tilemap, direction, size, style)
	_set_info("完成！扩展了 %d 个瓦片" % count, Color(0.3, 1.0, 0.3))


func _on_generate_roads() -> void:
	var tilemap = _get_tilemap()
	if not tilemap: return

	_set_info("正在生成道路...", Color(1, 1, 0.5))
	var count = MapExpander.generate_roads(tilemap)
	_set_info("完成！生成了 %d 个道路瓦片" % count, Color(0.3, 1.0, 0.3))


func _on_fill_empty() -> void:
	var tilemap = _get_tilemap()
	if not tilemap: return

	var style = style_option.selected
	_set_info("正在填充空地...", Color(1, 1, 0.5))
	var count = MapExpander.fill_empty(tilemap, style)
	_set_info("完成！填充了 %d 个瓦片" % count, Color(0.3, 1.0, 0.3))


func _set_info(text: String, color: Color = Color(0.5, 0.8, 0.5)) -> void:
	if info_label:
		info_label.text = text
		info_label.add_theme_color_override("font_color", color)
