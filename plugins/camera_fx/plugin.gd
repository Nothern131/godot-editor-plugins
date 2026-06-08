@tool
extends EditorPlugin

var _dock: Control = null


func _enter_tree() -> void:
	_dock = _create_dock()
	add_control_to_dock(DOCK_SLOT_RIGHT_UL, _dock)


func _exit_tree() -> void:
	if _dock != null:
		remove_control_from_docks(_dock)
		_dock.queue_free()
		_dock = null


func _create_dock() -> Control:
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	vbox.add_child(_create_header_section())
	vbox.add_child(HSeparator.new())
	# 震动预览
	vbox.add_child(_create_shake_section())
	var shake_label := Label.new()
	shake_label.text = "震动强度"
	shake_label.add_theme_color_override("font_color", Color(0.6, 0.6, 0.6))
	vbox.add_child(shake_label)
	# 缩放预览
	vbox.add_child(_create_zoom_section())
	var zoom_label := Label.new()
	zoom_label.text = "缩放目标"
	zoom_label.add_theme_color_override("font_color", Color(0.6, 0.6, 0.6))
	vbox.add_child(zoom_label)
	# 闪烁预览
	vbox.add_child(_create_flash_section())
	# 停顿预览
	vbox.add_child(_create_freeze_section())
	var freeze_label := Label.new()
	freeze_label.text = "停顿时间"
	freeze_label.add_theme_color_override("font_color", Color(0.6, 0.6, 0.6))
	vbox.add_child(freeze_label)
	vbox.add_child(HSeparator.new())
	# 挂载脚本按钮
	var mount_btn := Button.new()
	mount_btn.text = "挂载CameraFX脚本"
	mount_btn.name = "MountButton"
	vbox.add_child(mount_btn)
	mount_btn.pressed.connect(_on_mount_pressed)
	# 信息标签
	var info := Label.new()
	info.text = "请选中Camera2D节点后挂载"
	info.name = "InfoLabel"
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.add_theme_color_override("font_color", Color(0.8, 0.8, 0.3))
	vbox.add_child(info)
	return vbox


func _create_header_section() -> VBoxContainer:
	var header := VBoxContainer.new()
	var title := Label.new()
	title.text = "摄像机特效"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", Color(0.3, 0.9, 1.0))
	title.add_theme_font_size_override("font_size", 18)
	header.add_child(title)
	var desc := Label.new()
	desc.text = "将CameraFX脚本挂载到Camera2D节点上使用"
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	header.add_child(desc)
	return header


func _create_shake_section() -> HBoxContainer:
	var shake_box := HBoxContainer.new()
	var shake_slider := HSlider.new()
	shake_slider.min_value = 0.0
	shake_slider.max_value = 1.0
	shake_slider.step = 0.01
	shake_slider.value = 0.5
	shake_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shake_slider.name = "ShakeSlider"
	var shake_btn := Button.new()
	shake_btn.text = "预览震动"
	shake_box.add_child(shake_slider)
	shake_box.add_child(shake_btn)

	shake_btn.pressed.connect(func() -> void:
		var cam: CameraFX = _find_camera_fx()
		if cam != null:
			cam.shake(shake_slider.value)
		else:
			_show_info("未找到CameraFX节点")
	)
	return shake_box


func _create_zoom_section() -> HBoxContainer:
	var zoom_box := HBoxContainer.new()
	var zoom_x := SpinBox.new()
	zoom_x.min_value = 0.1
	zoom_x.max_value = 10.0
	zoom_x.step = 0.1
	zoom_x.value = 2.0
	zoom_x.prefix = "X:"
	zoom_x.name = "ZoomX"
	var zoom_y := SpinBox.new()
	zoom_y.min_value = 0.1
	zoom_y.max_value = 10.0
	zoom_y.step = 0.1
	zoom_y.value = 2.0
	zoom_y.prefix = "Y:"
	zoom_y.name = "ZoomY"
	var zoom_btn := Button.new()
	zoom_btn.text = "预览缩放"
	zoom_box.add_child(zoom_x)
	zoom_box.add_child(zoom_y)
	zoom_box.add_child(zoom_btn)

	zoom_btn.pressed.connect(func() -> void:
		var cam: CameraFX = _find_camera_fx()
		if cam != null:
			cam.zoom_to(Vector2(zoom_x.value, zoom_y.value))
		else:
			_show_info("未找到CameraFX节点")
	)
	return zoom_box


func _create_flash_section() -> HBoxContainer:
	var flash_box := HBoxContainer.new()
	var flash_color := ColorPickerButton.new()
	flash_color.color = Color.WHITE
	flash_color.custom_minimum_size = Vector2(60, 24)
	flash_color.name = "FlashColor"
	var flash_btn := Button.new()
	flash_btn.text = "预览闪烁"
	flash_box.add_child(flash_color)
	flash_box.add_child(flash_btn)

	flash_btn.pressed.connect(func() -> void:
		var cam: CameraFX = _find_camera_fx()
		if cam != null:
			cam.flash(flash_color.color)
		else:
			_show_info("未找到CameraFX节点")
	)
	return flash_box


func _create_freeze_section() -> HBoxContainer:
	var freeze_box := HBoxContainer.new()
	var freeze_spin := SpinBox.new()
	freeze_spin.min_value = 0.0
	freeze_spin.max_value = 0.5
	freeze_spin.step = 0.01
	freeze_spin.value = 0.05
	freeze_spin.suffix = "s"
	freeze_spin.name = "FreezeDuration"
	freeze_spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var freeze_btn := Button.new()
	freeze_btn.text = "预览停顿"
	freeze_box.add_child(freeze_spin)
	freeze_box.add_child(freeze_btn)

	freeze_btn.pressed.connect(func() -> void:
		var cam: CameraFX = _find_camera_fx()
		if cam != null:
			cam.screen_freeze(freeze_spin.value)
		else:
			_show_info("未找到CameraFX节点")
	)
	return freeze_box


func _find_camera_fx() -> CameraFX:
	var edited_scene: Node = EditorInterface.get_edited_scene_root()
	if edited_scene == null:
		return null
	var cameras: Array[Node] = edited_scene.find_children("*", "CameraFX")
	if cameras.size() > 0:
		return cameras[0] as CameraFX
	# 也查找挂载了CameraFX脚本的Camera2D
	var cam2ds: Array[Node] = edited_scene.find_children("*", "Camera2D")
	for cam: Node in cam2ds:
		if cam is CameraFX:
			return cam as CameraFX
	return null


func _on_mount_pressed() -> void:
	var selected: Array[Node] = EditorInterface.get_selection().get_selected_nodes()
	if selected.size() == 0:
		_show_info("请先选中Camera2D节点")
		return

	var node: Node = selected[0]
	if not (node is Camera2D):
		_show_info("选中的节点不是Camera2D")
		return

	if node is CameraFX:
		_show_info("该节点已挂载CameraFX脚本")
		return

	var script_path: String = get_script().resource_path.get_base_dir() + "/camera_fx.gd"
	var script: GDScript = load(script_path) as GDScript
	if script == null:
		_show_info("无法加载camera_fx.gd脚本")
		return

	node.set_script(script)
	_show_info("已挂载CameraFX脚本到 " + node.name)


func _show_info(text: String) -> void:
	if _dock == null:
		return
	var info_label: Label = _dock.find_child("InfoLabel", true, false)
	if info_label != null:
		info_label.text = text
