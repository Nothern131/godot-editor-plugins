extends CanvasLayer
## 调试叠加层运行时脚本 - 作为Autoload运行

var _visible := true
var _show_fps := true
var _show_collision := true
var _show_areas := true
var _show_npc := true
var _show_grid := false

var _fps_label: Label = null
var _draw_control: Control = null
var _grid_color := Color(1.0, 1.0, 1.0, 0.15)
var _grid_spacing := 64

# 碰撞形状可见性的原始值，用于恢复
var _original_collision_debug := false


func _ready() -> void:
	# 仅在运行时生效，编辑器中不运行
	if Engine.is_editor_hint():
		return

	# 从配置文件读取设置
	_load_settings()

	# 创建FPS标签
	_fps_label = Label.new()
	_fps_label.name = "FPSLabel"
	_fps_label.position = Vector2(10, 10)
	_fps_label.add_theme_font_size_override("font_size", 14)
	_fps_label.add_theme_color_override("font_color", Color(0.2, 1.0, 0.2, 0.9))
	_fps_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	_fps_label.add_theme_constant_override("shadow_offset_x", 1)
	_fps_label.add_theme_constant_override("shadow_offset_y", 1)
	add_child(_fps_label)

	# 创建绘制控件（用于网格等自定义绘制）
	_draw_control = Control.new()
	_draw_control.name = "DebugDraw"
	_draw_control.set_anchors_preset(Control.PRESET_FULL_RECT)
	_draw_control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_draw_control)

	# 连接绘制信号
	_draw_control.draw.connect(_on_draw)

	# 应用碰撞形状可见性
	_apply_collision_visibility()

	# 监听场景树变化以检测NPC和交互区域
	get_tree().node_added.connect(_on_node_added)

	# 初始隐藏（如果设置如此）
	if not _visible:
		_set_overlay_visible(false)


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return

	# 更新FPS显示
	if _visible and _show_fps and _fps_label:
		var fps := Performance.get_monitor(Performance.TIME_FPS)
		var frame_time := Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		var physics_time := Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
		_fps_label.text = "FPS: %d | 帧: %.1fms | 物理: %.1fms" % [fps, frame_time, physics_time]

		# FPS颜色指示
		if fps >= 55:
			_fps_label.add_theme_color_override("font_color", Color(0.2, 1.0, 0.2, 0.9))
		elif fps >= 30:
			_fps_label.add_theme_color_override("font_color", Color(1.0, 0.8, 0.2, 0.9))
		else:
			_fps_label.add_theme_color_override("font_color", Color(1.0, 0.2, 0.2, 0.9))

	# 更新NPC状态显示
	if _visible and _show_npc:
		_update_npc_labels()

	# 更新交互区域显示
	if _visible and _show_areas:
		_update_area_labels()

	# 重绘自定义绘制控件
	if _visible and _draw_control:
		_draw_control.queue_redraw()


func _input(event: InputEvent) -> void:
	if Engine.is_editor_hint():
		return

	if event is InputEventKey:
		var key_event := event as InputEventKey
		if key_event.keycode == KEY_F3 and not key_event.echo and key_event.pressed:
			_visible = not _visible
			_set_overlay_visible(_visible)


func _set_overlay_visible(vis: bool) -> void:
	if _fps_label:
		_fps_label.visible = vis and _show_fps
	if _draw_control:
		_draw_control.visible = vis and _show_grid

	_apply_collision_visibility()

	# 更新NPC标签可见性
	for label in _npc_labels.values():
		if is_instance_valid(label):
			label.visible = vis and _show_npc

	# 更新交互区域标签可见性
	for label in _area_labels.values():
		if is_instance_valid(label):
			label.visible = vis and _show_areas


func _apply_collision_visibility() -> void:
	if Engine.is_editor_hint():
		return

	var should_show := _visible and _show_collision
	ProjectSettings.set_setting("debug/shapes/collision/visible", should_show)
	# 确保设置生效
	ProjectSettings.save()


# === NPC状态显示 ===
var _npc_labels: Dictionary = {}  # NodePath -> Label
var _npc_scan_done := false


func _on_node_added(node: Node) -> void:
	if Engine.is_editor_hint():
		return

	# 检测NPC节点
	if _is_npc_node(node):
		_add_npc_label(node)

	# 检测交互区域节点
	if _is_area_node(node):
		_add_area_label(node)


func _is_npc_node(node: Node) -> bool:
	# 通过组名或脚本名识别NPC
	if node.is_in_group("npc") or node.is_in_group("NPC"):
		return true
	# 通过类名识别
	var script := node.get_script() as Script
	if script:
		var script_name := script.resource_path.get_file().get_basename().to_lower()
		if "npc" in script_name:
			return true
	return false


func _is_area_node(node: Node) -> bool:
	if node is Area2D:
		# 检查是否是交互区域
		if node.is_in_group("interact_area") or node.is_in_group("trigger_zone"):
			return true
		# 检查碰撞层是否在交互层
		if node is CollisionObject2D:
			var layers := (node as CollisionObject2D).collision_layer
			# 层4=TriggerZone, 层5=Interactable
			if layers & (1 << 3) or layers & (1 << 4):
				return true
	return false


func _add_npc_label(npc: Node) -> void:
	if _npc_labels.has(npc.get_path()):
		return

	var label := Label.new()
	label.name = "NPCDebug_" + npc.name
	label.add_theme_font_size_override("font_size", 10)
	label.add_theme_color_override("font_color", Color(1.0, 0.7, 0.3, 0.9))
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	label.visible = _visible and _show_npc
	label.z_index = 100

	# 挂载到NPC节点上
	npc.add_child(label)
	_npc_labels[npc.get_path()] = label

	# 监听NPC移除
	if not npc.tree_exiting.is_connected(_on_npc_removed):
		npc.tree_exiting.connect(_on_npc_removed.bind(npc))


func _on_npc_removed(npc: Node) -> void:
	var path := npc.get_path()
	if _npc_labels.has(path):
		var label := _npc_labels[path] as Label
		if is_instance_valid(label):
			label.queue_free()
		_npc_labels.erase(path)


func _update_npc_labels() -> void:
	for path in _npc_labels:
		var label := _npc_labels[path] as Label
		if not is_instance_valid(label):
			continue

		var npc := get_node_or_null(path) as Node2D
		if not is_instance_valid(npc):
			continue

		# 将标签定位在NPC上方
		label.position = Vector2(-30, -40)

		# 收集NPC状态信息
		var info := npc.name
		if "state" in npc:
			info += " | " + str(npc.get("state"))
		if "velocity" in npc:
			var vel: Vector2 = npc.get("velocity")
			info += "\n速度: %.0f" % vel.length()
		if "direction" in npc:
			info += " 方向: " + str(npc.get("direction"))

		label.text = info


# === 交互区域显示 ===
var _area_labels: Dictionary = {}  # NodePath -> Label


func _add_area_label(area: Node) -> void:
	if _area_labels.has(area.get_path()):
		return

	var label := Label.new()
	label.name = "AreaDebug_" + area.name
	label.add_theme_font_size_override("font_size", 10)
	label.add_theme_color_override("font_color", Color(0.3, 0.8, 1.0, 0.9))
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	label.visible = _visible and _show_areas
	label.z_index = 100

	area.add_child(label)
	_area_labels[area.get_path()] = label

	if not area.tree_exiting.is_connected(_on_area_removed):
		area.tree_exiting.connect(_on_area_removed.bind(area))


func _on_area_removed(area: Node) -> void:
	var path := area.get_path()
	if _area_labels.has(path):
		var label := _area_labels[path] as Label
		if is_instance_valid(label):
			label.queue_free()
		_area_labels.erase(path)


func _update_area_labels() -> void:
	for path in _area_labels:
		var label := _area_labels[path] as Label
		if not is_instance_valid(label):
			continue

		var area := get_node_or_null(path) as Node2D
		if not is_instance_valid(area):
			continue

		label.position = Vector2(-20, -20)
		var info := area.name
		if area.is_in_group("interact_area"):
			info += " [交互]"
		elif area.is_in_group("trigger_zone"):
			info += " [触发]"
		if "is_active" in area:
			info += " 活跃:" + str(area.get("is_active"))
		label.text = info


# === 网格绘制 ===
func _on_draw() -> void:
	if not _visible or not _show_grid:
		return

	var control := _draw_control
	var size := control.get_rect().size
	var cam := _get_current_camera()
	var offset := Vector2.ZERO

	if cam:
		offset = cam.get_screen_center_position() if cam is Camera2D else Vector2.ZERO
		# 对齐到网格
		offset = Vector2(fmod(offset.x, _grid_spacing), fmod(offset.y, _grid_spacing))

	# 绘制竖线
	for x in range(-_grid_spacing, size.x + _grid_spacing, _grid_spacing):
		var x_pos := x + offset.x
		control.draw_line(Vector2(x_pos, 0), Vector2(x_pos, size.y), _grid_color, 1.0)

	# 绘制横线
	for y in range(-_grid_spacing, size.y + _grid_spacing, _grid_spacing):
		var y_pos := y + offset.y
		control.draw_line(Vector2(0, y_pos), Vector2(size.x, y_pos), _grid_color, 1.0)

	# 绘制原点十字线（更亮）
	var origin_color := Color(1.0, 1.0, 0.0, 0.4)
	var origin_x := -offset.x
	var origin_y := -offset.y
	control.draw_line(Vector2(origin_x, 0), Vector2(origin_x, size.y), origin_color, 2.0)
	control.draw_line(Vector2(0, origin_y), Vector2(size.x, origin_y), origin_color, 2.0)


func _get_current_camera() -> Camera2D:
	var cameras := get_tree().get_nodes_in_group("cameras")
	if cameras.size() > 0:
		return cameras[0] as Camera2D

	# 尝试从当前场景获取
	var root := get_tree().current_scene
	if root:
		var cam_nodes := root.find_children("*", "Camera2D", true, false)
		if cam_nodes.size() > 0:
			return cam_nodes[0] as Camera2D

	return null


# === 设置持久化 ===
const SETTINGS_PATH := "user://debug_overlay_settings.cfg"


func _load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) == OK:
		_show_fps = config.get_value("debug", "show_fps", _show_fps)
		_show_collision = config.get_value("debug", "show_collision", _show_collision)
		_show_areas = config.get_value("debug", "show_areas", _show_areas)
		_show_npc = config.get_value("debug", "show_npc", _show_npc)
		_show_grid = config.get_value("debug", "show_grid", _show_grid)
		_visible = config.get_value("debug", "visible", _visible)


func save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value("debug", "show_fps", _show_fps)
	config.set_value("debug", "show_collision", _show_collision)
	config.set_value("debug", "show_areas", _show_areas)
	config.set_value("debug", "show_npc", _show_npc)
	config.set_value("debug", "show_grid", _show_grid)
	config.set_value("debug", "visible", _visible)
	config.save(SETTINGS_PATH)


# 供外部调用的设置接口
func set_show_fps(value: bool) -> void:
	_show_fps = value
	if _fps_label:
		_fps_label.visible = _visible and _show_fps
	save_settings()


func set_show_collision(value: bool) -> void:
	_show_collision = value
	_apply_collision_visibility()
	save_settings()


func set_show_areas(value: bool) -> void:
	_show_areas = value
	for label in _area_labels.values():
		if is_instance_valid(label):
			label.visible = _visible and _show_areas
	save_settings()


func set_show_npc(value: bool) -> void:
	_show_npc = value
	for label in _npc_labels.values():
		if is_instance_valid(label):
			label.visible = _visible and _show_npc
	save_settings()


func set_show_grid(value: bool) -> void:
	_show_grid = value
	if _draw_control:
		_draw_control.visible = _visible and _show_grid
		if _show_grid:
			_draw_control.queue_redraw()
	save_settings()


func toggle_visibility() -> void:
	_visible = not _visible
	_set_overlay_visible(_visible)
	save_settings()
