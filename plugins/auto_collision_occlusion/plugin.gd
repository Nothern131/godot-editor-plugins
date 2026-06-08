@tool
extends EditorPlugin
## 自动碰撞与遮挡生成器 - Godot 4.x 编辑器插件
## 功能：
##   1. 从TileMapLayer自动生成碰撞多边形
##   2. 从TileMapLayer自动生成遮挡多边形
##   3. 从Sprite2D/Texture2D自动生成碰撞多边形

var dock: Control = null
var generate_collision_btn: Button = null
var generate_occlusion_btn: Button = null
var generate_sprite_collision_btn: Button = null
var remove_all_btn: Button = null
var info_label: Label = null

func _enter_tree() -> void:
	dock = _create_dock()
	add_control_to_dock(DOCK_SLOT_RIGHT_BL, dock)


func _create_dock() -> VBoxContainer:
	var container := VBoxContainer.new()
	container.custom_minimum_size = Vector2(200, 0)
	_add_header(container)
	_add_tilemap_section(container)
	_add_sprite_section(container)
	_add_cleanup_section(container)
	return container


func _add_header(container: VBoxContainer) -> void:
	var title = Label.new()
	title.text = "碰撞/遮挡生成器"
	title.add_theme_font_size_override("font_size", 16)
	title.add_theme_color_override("font_color", Color(0.9, 0.6, 0.2))
	container.add_child(title)
	container.add_child(HSeparator.new())
	var desc = Label.new()
	desc.text = "选中TileMapLayer或Sprite2D节点，\n然后点击下方按钮生成。"
	desc.add_theme_font_size_override("font_size", 12)
	desc.add_theme_color_override("font_color", Color(0.6, 0.6, 0.6))
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	container.add_child(desc)
	container.add_child(HSeparator.new())


func _add_tilemap_section(container: VBoxContainer) -> void:
	var col_label = Label.new()
	col_label.text = "── TileMapLayer ──"
	col_label.add_theme_color_override("font_color", Color(0.4, 0.7, 1.0))
	container.add_child(col_label)

	generate_collision_btn = Button.new()
	generate_collision_btn.text = "生成碰撞形状 (Collision)"
	generate_collision_btn.tooltip_text = "从选中的TileMapLayer生成StaticBody2D+CollisionPolygon2D"
	generate_collision_btn.pressed.connect(_on_generate_collision)
	container.add_child(generate_collision_btn)

	generate_occlusion_btn = Button.new()
	generate_occlusion_btn.text = "生成遮挡区域 (Occlusion)"
	generate_occlusion_btn.tooltip_text = "从选中的TileMapLayer生成LightOccluder2D"
	generate_occlusion_btn.pressed.connect(_on_generate_occlusion)
	container.add_child(generate_occlusion_btn)
	container.add_child(HSeparator.new())


func _add_sprite_section(container: VBoxContainer) -> void:
	var spr_label = Label.new()
	spr_label.text = "── Sprite2D ──"
	spr_label.add_theme_color_override("font_color", Color(0.4, 0.7, 1.0))
	container.add_child(spr_label)

	generate_sprite_collision_btn = Button.new()
	generate_sprite_collision_btn.text = "从图片生成碰撞"
	generate_sprite_collision_btn.tooltip_text = "从选中的Sprite2D纹理生成CollisionPolygon2D"
	generate_sprite_collision_btn.pressed.connect(_on_generate_sprite_collision)
	container.add_child(generate_sprite_collision_btn)
	container.add_child(HSeparator.new())


func _add_cleanup_section(container: VBoxContainer) -> void:
	remove_all_btn = Button.new()
	remove_all_btn.text = "移除生成的节点"
	remove_all_btn.tooltip_text = "移除所有自动生成的碰撞/遮挡节点"
	remove_all_btn.pressed.connect(_on_remove_all)
	container.add_child(remove_all_btn)
	container.add_child(HSeparator.new())

	info_label = Label.new()
	info_label.text = "就绪"
	info_label.add_theme_font_size_override("font_size", 11)
	info_label.add_theme_color_override("font_color", Color(0.5, 0.8, 0.5))
	info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	container.add_child(info_label)


func _exit_tree() -> void:
	if dock:
		remove_control_from_docks(dock)
		dock.queue_free()
		dock = null


func _on_generate_collision() -> void:
	var selected = EditorInterface.get_selection().get_selected_nodes()
	if selected.is_empty():
		_set_info("请先选中一个TileMapLayer节点", Color(1, 0.3, 0.3))
		return

	var node = selected[0]
	if not node is TileMapLayer:
		_set_info("请选中TileMapLayer节点", Color(1, 0.3, 0.3))
		return

	_set_info("正在生成碰撞形状...", Color(1, 1, 0.5))
	var count = CollisionGenerator.generate_for_tilemap(node)
	_set_info("完成！生成了 %d 个碰撞多边形" % count, Color(0.3, 1.0, 0.3))


func _on_generate_occlusion() -> void:
	var selected = EditorInterface.get_selection().get_selected_nodes()
	if selected.is_empty():
		_set_info("请先选中一个TileMapLayer节点", Color(1, 0.3, 0.3))
		return

	var node = selected[0]
	if not node is TileMapLayer:
		_set_info("请选中TileMapLayer节点", Color(1, 0.3, 0.3))
		return

	_set_info("正在生成遮挡区域...", Color(1, 1, 0.5))
	var count = OcclusionGenerator.generate_for_tilemap(node)
	_set_info("完成！生成了 %d 个遮挡多边形" % count, Color(0.3, 1.0, 0.3))


func _on_generate_sprite_collision() -> void:
	var selected = EditorInterface.get_selection().get_selected_nodes()
	if selected.is_empty():
		_set_info("请先选中一个Sprite2D节点", Color(1, 0.3, 0.3))
		return

	var node = selected[0]
	if not node is Sprite2D:
		_set_info("请选中Sprite2D节点", Color(1, 0.3, 0.3))
		return

	_set_info("正在从图片生成碰撞...", Color(1, 1, 0.5))
	var count = CollisionGenerator.generate_for_sprite(node)
	_set_info("完成！生成了 %d 个碰撞多边形" % count, Color(0.3, 1.0, 0.3))


func _on_remove_all() -> void:
	var selected = EditorInterface.get_selection().get_selected_nodes()
	if selected.is_empty():
		_set_info("请先选中一个节点", Color(1, 0.3, 0.3))
		return

	var node = selected[0]
	var count = 0
	for child in node.get_children():
		if child.is_in_group("auto_generated"):
			child.queue_free()
			count += 1
	_set_info("移除了 %d 个自动生成的节点" % count, Color(0.3, 1.0, 0.3))


func _set_info(text: String, color: Color = Color(0.5, 0.8, 0.5)) -> void:
	if info_label:
		info_label.text = text
		info_label.add_theme_color_override("font_color", color)
