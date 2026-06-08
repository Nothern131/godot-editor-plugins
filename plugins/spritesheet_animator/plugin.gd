@tool
extends EditorPlugin

var _dock: Control
var _source_path_line: LineEdit
var _cols_spin: SpinBox
var _rows_spin: SpinBox
var _frame_w_spin: SpinBox
var _frame_h_spin: SpinBox
var _separation_spin: SpinBox
var _anim_name_line: LineEdit
var _fps_spin: SpinBox
var _loop_check: CheckBox
var _preview_rect: TextureRect
var _source_texture: Texture2D


func _enter_tree() -> void:
	_dock = _build_dock()
	add_control_to_dock(DOCK_SLOT_RIGHT_UL, _dock)


func _exit_tree() -> void:
	if _dock:
		remove_control_from_docks(_dock)
		_dock.queue_free()
		_dock = null


func _build_dock() -> Control:
	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var title := Label.new()
	title.text = "精灵图动画器"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var title_font := title.get_theme_font("font")
	if title_font:
		title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", Color(1.0, 0.6, 0.2))
	vbox.add_child(title)

	vbox.add_child(HSeparator.new())
	vbox.add_child(_create_source_section())
	vbox.add_child(_create_cut_settings())
	vbox.add_child(_create_anim_settings())
	vbox.add_child(_create_preview_section())
	vbox.add_child(HSeparator.new())
	vbox.add_child(_create_action_buttons())

	return vbox


func _create_source_section() -> HBoxContainer:
	var source_box := HBoxContainer.new()

	var source_label := Label.new()
	source_label.text = "源图片："
	source_label.custom_minimum_size.x = 70
	source_box.add_child(source_label)

	_source_path_line = LineEdit.new()
	_source_path_line.placeholder_text = "选择Sprite Sheet图片..."
	_source_path_line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_source_path_line.editable = false
	source_box.add_child(_source_path_line)

	var browse_btn := Button.new()
	browse_btn.text = "浏览"
	browse_btn.pressed.connect(_on_browse_pressed)
	source_box.add_child(browse_btn)

	return source_box


func _create_cut_settings() -> VBoxContainer:
	var vbox := VBoxContainer.new()

	var cut_header := Label.new()
	cut_header.text = "切割设置"
	cut_header.add_theme_color_override("font_color", Color(1.0, 0.6, 0.2))
	vbox.add_child(cut_header)

	_cols_spin = _add_spin_row(vbox, "列数：", 1, 64, 4)
	_rows_spin = _add_spin_row(vbox, "行数：", 1, 64, 4)
	_frame_w_spin = _add_spin_row(vbox, "帧宽：", 1, 512, 16)
	_frame_h_spin = _add_spin_row(vbox, "帧高：", 1, 512, 16)
	_separation_spin = _add_spin_row(vbox, "间距：", 0, 32, 0)

	return vbox


func _create_anim_settings() -> VBoxContainer:
	var vbox := VBoxContainer.new()

	var anim_header := Label.new()
	anim_header.text = "动画设置"
	anim_header.add_theme_color_override("font_color", Color(1.0, 0.6, 0.2))
	vbox.add_child(anim_header)

	var anim_name_box := HBoxContainer.new()
	var anim_name_label := Label.new()
	anim_name_label.text = "动画名："
	anim_name_label.custom_minimum_size.x = 70
	anim_name_box.add_child(anim_name_label)
	_anim_name_line = LineEdit.new()
	_anim_name_line.text = "idle"
	_anim_name_line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	anim_name_box.add_child(_anim_name_line)
	vbox.add_child(anim_name_box)

	_fps_spin = _add_spin_row(vbox, "FPS：", 1, 60, 8)

	var loop_box := HBoxContainer.new()
	var loop_label := Label.new()
	loop_label.text = "循环："
	loop_label.custom_minimum_size.x = 70
	loop_box.add_child(loop_label)
	_loop_check = CheckBox.new()
	_loop_check.button_pressed = true
	loop_box.add_child(_loop_check)
	vbox.add_child(loop_box)

	return vbox


func _create_preview_section() -> TextureRect:
	_preview_rect = TextureRect.new()
	_preview_rect.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	_preview_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_preview_rect.custom_minimum_size.y = 180
	_preview_rect.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_preview_rect.draw.connect(_on_preview_draw)

	return _preview_rect


func _create_action_buttons() -> VBoxContainer:
	var vbox := VBoxContainer.new()

	var auto_btn := Button.new()
	auto_btn.text = "自动检测"
	auto_btn.pressed.connect(_on_auto_detect)
	vbox.add_child(auto_btn)

	var cut_btn := Button.new()
	cut_btn.text = "切割并创建"
	cut_btn.pressed.connect(_on_cut_and_create)
	vbox.add_child(cut_btn)

	var export_btn := Button.new()
	export_btn.text = "导出为场景"
	export_btn.pressed.connect(_on_export_scene)
	vbox.add_child(export_btn)

	return vbox


func _add_spin_row(parent: VBoxContainer, label_text: String, min_val: int, max_val: int, default: int) -> SpinBox:
	var row := HBoxContainer.new()
	var label := Label.new()
	label.text = label_text
	label.custom_minimum_size.x = 70
	row.add_child(label)

	var spin := SpinBox.new()
	spin.min_value = min_val
	spin.max_value = max_val
	spin.value = default
	spin.step = 1
	spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spin)

	parent.add_child(row)
	return spin


func _on_browse_pressed() -> void:
	var base_control: Control = EditorInterface.get_base_control()
	var dialog := EditorFileDialog.new()
	dialog.file_mode = EditorFileDialog.FILE_MODE_OPEN_FILE
	dialog.access = EditorFileDialog.ACCESS_RESOURCES
	dialog.filters = PackedStringArray(["*.png ; PNG Images", "*.jpg ; JPEG Images", "*.webp ; WebP Images"])
	dialog.title = "选择Sprite Sheet图片"

	dialog.file_selected.connect(_on_file_selected)
	dialog.canceled.connect(func() -> void: dialog.queue_free())

	base_control.add_child(dialog)
	dialog.popup_centered(Vector2i(800, 600))


func _on_file_selected(path: String) -> void:
	_source_path_line.text = path
	_source_texture = load(path) as Texture2D
	if _source_texture == null:
		push_warning("精灵图动画器: 无法加载图片 %s" % path)
	_preview_rect.texture = _source_texture
	_preview_rect.queue_redraw()


func _on_preview_draw() -> void:
	if _source_texture == null:
		return
	var tex_size: Vector2 = _source_texture.get_size()
	if tex_size.x <= 0 or tex_size.y <= 0:
		return
	var rect: Rect2 = _preview_rect.get_rect()
	if rect.size.x <= 0 or rect.size.y <= 0:
		return

	var scale: float = minf(rect.size.x / tex_size.x, rect.size.y / tex_size.y)
	var draw_size: Vector2 = tex_size * scale
	var offset: Vector2 = (rect.size - draw_size) * 0.5
	var cols: int = int(_cols_spin.value)
	var rows: int = int(_rows_spin.value)
	var frame_w: int = int(_frame_w_spin.value)
	var frame_h: int = int(_frame_h_spin.value)
	var separation: int = int(_separation_spin.value)

	_draw_vertical_lines(offset, cols, rows, frame_w, frame_h, separation, scale)
	_draw_horizontal_lines(offset, cols, rows, frame_w, frame_h, separation, scale)


func _draw_vertical_lines(offset: Vector2, cols: int, rows: int, frame_w: int, frame_h: int, separation: int, scale: float) -> void:
	var line_color := Color(1.0, 0.6, 0.2, 0.6)
	var total_h: float = rows * (frame_h + separation) * scale - separation * scale
	for col: int in range(cols + 1):
		var x: float = offset.x + col * (frame_w + separation) * scale
		if col > 0:
			x -= separation * scale
		if col < cols:
			var x2: float = offset.x + (col * (frame_w + separation) + frame_w) * scale
			_preview_rect.draw_line(Vector2(x2, offset.y), Vector2(x2, offset.y + total_h), line_color, 1.0)
		if col > 0 and col < cols:
			_preview_rect.draw_line(Vector2(x, offset.y), Vector2(x, offset.y + total_h), line_color, 1.0)


func _draw_horizontal_lines(offset: Vector2, cols: int, rows: int, frame_w: int, frame_h: int, separation: int, scale: float) -> void:
	var line_color := Color(1.0, 0.6, 0.2, 0.6)
	var total_w: float = cols * (frame_w + separation) * scale - separation * scale
	for row: int in range(rows + 1):
		var y: float = offset.y + row * (frame_h + separation) * scale
		if row > 0:
			y -= separation * scale
		if row < rows:
			var y2: float = offset.y + (row * (frame_h + separation) + frame_h) * scale
			_preview_rect.draw_line(Vector2(offset.x, y2), Vector2(offset.x + total_w, y2), line_color, 1.0)
		if row > 0 and row < rows:
			_preview_rect.draw_line(Vector2(offset.x, y), Vector2(offset.x + total_w, y), line_color, 1.0)


func _on_auto_detect() -> void:
	if _source_texture == null:
		push_warning("精灵图动画器: 请先选择图片")
		return

	var img_width: int = _source_texture.get_width()
	var img_height: int = _source_texture.get_height()
	var cols: int = int(_cols_spin.value)
	var rows: int = int(_rows_spin.value)
	var separation: int = int(_separation_spin.value)

	if cols <= 0 or rows <= 0:
		return

	var frame_w: int = (img_width - (cols - 1) * separation) / cols
	var frame_h: int = (img_height - (rows - 1) * separation) / rows

	frame_w = clampi(frame_w, 1, 512)
	frame_h = clampi(frame_h, 1, 512)

	_frame_w_spin.value = frame_w
	_frame_h_spin.value = frame_h

	_preview_rect.queue_redraw()


func _on_cut_and_create() -> void:
	var textures: Array[AtlasTexture] = _do_cut()
	if textures.is_empty():
		return

	var anim_name: String = _anim_name_line.text.strip_edges()
	if anim_name.is_empty():
		anim_name = "idle"
	var fps: float = _fps_spin.value
	var loop: bool = _loop_check.button_pressed

	var animated_sprite := SpritesheetCutter.create_animated_sprite(textures, anim_name, fps, loop)
	if animated_sprite == null:
		push_error("精灵图动画器: 创建AnimatedSprite2D失败")
		return

	var edited_scene: Node = EditorInterface.get_edited_scene_root()
	if edited_scene == null:
		push_error("精灵图动画器: 没有打开的场景")
		return

	edited_scene.add_child(animated_sprite)
	animated_sprite.owner = edited_scene
	animated_sprite.position = Vector2.ZERO

	print("精灵图动画器: 已添加AnimatedSprite2D到场景")


func _on_export_scene() -> void:
	var textures: Array[AtlasTexture] = _do_cut()
	if textures.is_empty():
		return

	var anim_name: String = _anim_name_line.text.strip_edges()
	if anim_name.is_empty():
		anim_name = "idle"
	var fps: float = _fps_spin.value
	var loop: bool = _loop_check.button_pressed

	var animated_sprite := SpritesheetCutter.create_animated_sprite(textures, anim_name, fps, loop)
	if animated_sprite == null:
		push_error("精灵图动画器: 创建AnimatedSprite2D失败")
		return

	var scene_name: String = _source_path_line.text.get_file().get_basename()
	if scene_name.is_empty():
		scene_name = "Character"

	var scene := SpritesheetCutter.create_character_scene(animated_sprite, scene_name)
	if scene == null:
		push_error("精灵图动画器: 创建场景失败")
		return

	var save_dir: String = "res://scenes/characters/"
	var abs_dir: String = ProjectSettings.globalize_path(save_dir)
	if not DirAccess.dir_exists_absolute(abs_dir):
		var err: int = DirAccess.make_dir_recursive_absolute(abs_dir)
		if err != OK:
			push_error("精灵图动画器: 创建目录失败 %s，错误码: %d" % [abs_dir, err])
			return

	var save_path: String = save_dir + scene_name + ".tscn"
	var err: int = ResourceSaver.save(scene, save_path)
	if err != OK:
		push_error("精灵图动画器: 保存场景失败，错误码: %d" % err)
		return

	print("精灵图动画器: 场景已保存到 %s" % save_path)
	EditorInterface.get_resource_filesystem().scan()


func _do_cut() -> Array[AtlasTexture]:
	if _source_texture == null:
		push_error("精灵图动画器: 请先选择图片")
		return []

	var cols: int = int(_cols_spin.value)
	var rows: int = int(_rows_spin.value)
	var frame_w: int = int(_frame_w_spin.value)
	var frame_h: int = int(_frame_h_spin.value)
	var separation: int = int(_separation_spin.value)

	return SpritesheetCutter.cut_spritesheet(_source_texture, cols, rows, frame_w, frame_h, separation)
