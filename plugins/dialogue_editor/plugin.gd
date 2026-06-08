@tool
extends EditorPlugin

var _dock: Control = null
var _current_data: DialogueData = null
var _selected_node_index: int = -1

# UI 引用
var _npc_option: OptionButton = null
var _node_list: ItemList = null
var _speaker_edit: LineEdit = null
var _text_edit: TextEdit = null
var _type_option: OptionButton = null
var _next_id_edit: LineEdit = null
var _condition_edit: LineEdit = null
var _action_edit: LineEdit = null
var _choices_container: VBoxContainer = null
var _status_label: Label = null

# 预览状态
var _preview_speaker_label: Label = null
var _preview_text_label: RichTextLabel = null
var _preview_choices_box: HBoxContainer = null
var _preview_node_idx: int = 0
var _preview_data: DialogueData = null
var _preview_window: Window = null
var _preview_vbox: VBoxContainer = null


func _enter_tree() -> void:
	_current_data = DialogueData.new()
	_dock = _build_dock()
	add_control_to_dock(DOCK_SLOT_RIGHT_UL, _dock)


func _exit_tree() -> void:
	if _dock != null:
		remove_control_from_docks(_dock)
		_dock.queue_free()
		_dock = null


func _build_dock() -> Control:
	var main_vbox := VBoxContainer.new()
	main_vbox.custom_minimum_size = Vector2(300, 0)

	var title := Label.new()
	title.text = "对话编辑器"
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", Color(0.7, 0.5, 1.0))
	title.horizontal_alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER
	main_vbox.add_child(title)

	main_vbox.add_child(HSeparator.new())
	main_vbox.add_child(_create_npc_selector())

	var list_label := Label.new()
	list_label.text = "对话节点:"
	main_vbox.add_child(list_label)
	main_vbox.add_child(_create_node_list())

	main_vbox.add_child(_create_node_editor())
	main_vbox.add_child(HSeparator.new())
	main_vbox.add_child(_create_action_buttons())

	_status_label = Label.new()
	_status_label.text = "就绪"
	_status_label.add_theme_color_override("font_color", Color(0.5, 1.0, 0.5))
	main_vbox.add_child(_status_label)

	return main_vbox


func _create_npc_selector() -> HBoxContainer:
	var npc_box := HBoxContainer.new()
	var npc_label := Label.new()
	npc_label.text = "NPC:"
	npc_label.custom_minimum_size.x = 50
	npc_box.add_child(npc_label)

	_npc_option = OptionButton.new()
	_npc_option.item_selected.connect(_on_npc_selected)
	npc_box.add_child(_npc_option)

	_refresh_npc_list()
	return npc_box


func _create_node_list() -> ItemList:
	_node_list = ItemList.new()
	_node_list.custom_minimum_size.y = 120
	_node_list.item_selected.connect(_on_node_selected)
	return _node_list


func _create_labeled_line_edit(label_text: String, placeholder: String, callback: Callable) -> Dictionary:
	var box := HBoxContainer.new()
	var label := Label.new()
	label.text = label_text
	label.custom_minimum_size.x = 60
	box.add_child(label)

	var edit := LineEdit.new()
	edit.placeholder_text = placeholder
	edit.text_changed.connect(callback)
	box.add_child(edit)

	return {"box": box, "edit": edit}


func _create_type_selector() -> HBoxContainer:
	var type_box := HBoxContainer.new()
	var type_label := Label.new()
	type_label.text = "类型:"
	type_label.custom_minimum_size.x = 60
	type_box.add_child(type_label)
	_type_option = OptionButton.new()
	_type_option.add_item("文本", DialogueData.NodeType.TEXT)
	_type_option.add_item("选择", DialogueData.NodeType.CHOICE)
	_type_option.add_item("条件", DialogueData.NodeType.CONDITION)
	_type_option.add_item("动作", DialogueData.NodeType.ACTION)
	_type_option.add_item("跳转", DialogueData.NodeType.JUMP)
	_type_option.item_selected.connect(_on_type_selected)
	type_box.add_child(_type_option)
	return type_box


func _create_node_editor() -> VBoxContainer:
	var vbox := VBoxContainer.new()
	var edit_label := Label.new()
	edit_label.text = "节点编辑:"
	edit_label.add_theme_color_override("font_color", Color(0.7, 0.5, 1.0))
	vbox.add_child(edit_label)
	var speaker := _create_labeled_line_edit("说话者:", "角色名", _on_speaker_changed)
	_speaker_edit = speaker.edit
	vbox.add_child(speaker.box)
	vbox.add_child(_create_type_selector())
	var text_label := Label.new()
	text_label.text = "对话文本:"
	vbox.add_child(text_label)
	_text_edit = TextEdit.new()
	_text_edit.custom_minimum_size.y = 60
	_text_edit.text_changed.connect(_on_text_changed)
	vbox.add_child(_text_edit)
	var next := _create_labeled_line_edit("下一节点:", "节点ID 或 end", _on_next_id_changed)
	_next_id_edit = next.edit
	vbox.add_child(next.box)
	var cond := _create_labeled_line_edit("条件:", "relationship.张婶 >= 50", _on_condition_changed)
	_condition_edit = cond.edit
	vbox.add_child(cond.box)
	var act := _create_labeled_line_edit("动作:", "add_relationship.张婶.10", _on_action_changed)
	_action_edit = act.edit
	vbox.add_child(act.box)
	var choices_label := Label.new()
	choices_label.text = "选项列表:"
	choices_label.add_theme_color_override("font_color", Color(0.7, 0.5, 1.0))
	vbox.add_child(choices_label)
	_choices_container = VBoxContainer.new()
	_choices_container.visible = false
	vbox.add_child(_choices_container)
	var add_choice_btn := Button.new()
	add_choice_btn.text = "+ 添加选项"
	add_choice_btn.pressed.connect(_on_add_choice)
	vbox.add_child(add_choice_btn)
	return vbox


func _create_action_buttons() -> GridContainer:
	var btn_grid := GridContainer.new()
	btn_grid.columns = 2
	btn_grid.add_theme_constant_override("h_separation", 8)
	btn_grid.add_theme_constant_override("v_separation", 4)

	var add_btn := Button.new()
	add_btn.text = "添加节点"
	add_btn.pressed.connect(_on_add_node)
	btn_grid.add_child(add_btn)

	var del_btn := Button.new()
	del_btn.text = "删除节点"
	del_btn.pressed.connect(_on_delete_node)
	btn_grid.add_child(del_btn)

	var save_btn := Button.new()
	save_btn.text = "保存对话"
	save_btn.pressed.connect(_on_save_dialogue)
	btn_grid.add_child(save_btn)

	var load_btn := Button.new()
	load_btn.text = "加载对话"
	load_btn.pressed.connect(_on_load_dialogue)
	btn_grid.add_child(load_btn)

	var preview_btn := Button.new()
	preview_btn.text = "预览对话"
	preview_btn.pressed.connect(_on_preview_dialogue)
	btn_grid.add_child(preview_btn)

	btn_grid.add_child(Control.new())  # 占位
	return btn_grid


func _refresh_npc_list() -> void:
	_npc_option.clear()
	_npc_option.add_item("手动输入", 0)

	# 尝试从灵魂系统读取NPC列表
	var soul_path := "res://scripts/soul_system.gd"
	if ResourceLoader.exists(soul_path):
		# 如果灵魂系统存在，可以扩展此处读取NPC列表
		pass

	# 扫描已有对话文件
	var dir := DirAccess.open("res://data/dialogues/")
	if dir != null:
		dir.list_dir_begin()
		var file_name: String = dir.get_next()
		while file_name != "":
			if not dir.current_is_dir() and file_name.ends_with(".tres"):
				var npc_name: String = file_name.replace(".tres", "")
				_npc_option.add_item(npc_name)
			file_name = dir.get_next()
		dir.list_dir_end()


func _on_npc_selected(index: int) -> void:
	if index == 0:
		return

	var npc: String = _npc_option.get_item_text(index)
	_current_data.npc_name = npc
	_status_label.text = "已选择NPC: %s" % npc


func _on_node_selected(index: int) -> void:
	_selected_node_index = index
	if index < 0 or index >= _current_data.nodes.size():
		return

	var node: DialogueData.DialogueNode = _current_data.nodes[index]
	_speaker_edit.text = node.speaker
	_text_edit.text = node.text
	_type_option.select(node.type)
	_next_id_edit.text = node.next_id
	_condition_edit.text = node.condition
	_action_edit.text = node.action

	# 更新选项编辑区可见性
	_choices_container.visible = (node.type == DialogueData.NodeType.CHOICE)
	_refresh_choices(node)


func _on_speaker_changed(new_text: String) -> void:
	_apply_to_selected_node(func(node: DialogueData.DialogueNode) -> void:
		node.speaker = new_text
	)


func _on_text_changed() -> void:
	_apply_to_selected_node(func(node: DialogueData.DialogueNode) -> void:
		node.text = _text_edit.text
	)


func _on_type_selected(index: int) -> void:
	_apply_to_selected_node(func(node: DialogueData.DialogueNode) -> void:
		node.type = index
		_choices_container.visible = (index == DialogueData.NodeType.CHOICE)
	)
	_refresh_node_list()


func _on_next_id_changed(new_text: String) -> void:
	_apply_to_selected_node(func(node: DialogueData.DialogueNode) -> void:
		node.next_id = new_text
	)


func _on_condition_changed(new_text: String) -> void:
	_apply_to_selected_node(func(node: DialogueData.DialogueNode) -> void:
		node.condition = new_text
	)


func _on_action_changed(new_text: String) -> void:
	_apply_to_selected_node(func(node: DialogueData.DialogueNode) -> void:
		node.action = new_text
	)


func _apply_to_selected_node(callback: Callable) -> void:
	if _selected_node_index < 0 or _selected_node_index >= _current_data.nodes.size():
		return
	callback.call(_current_data.nodes[_selected_node_index])


func _on_add_node() -> void:
	var new_id: String = DialogueData.generate_node_id()
	var node := DialogueData.DialogueNode.new(new_id, DialogueData.NodeType.TEXT)
	node.speaker = _current_data.npc_name

	if _current_data.start_id == "":
		_current_data.start_id = new_id

	_current_data.add_node(node)
	_refresh_node_list()

	# 选中新添加的节点
	_node_list.select(_current_data.nodes.size() - 1)
	_on_node_selected(_current_data.nodes.size() - 1)

	_status_label.text = "已添加节点: %s" % new_id


func _on_delete_node() -> void:
	if _selected_node_index < 0 or _selected_node_index >= _current_data.nodes.size():
		_status_label.text = "请先选择一个节点"
		return

	var node_id: String = _current_data.nodes[_selected_node_index].id
	_current_data.remove_node(node_id)
	_selected_node_index = -1
	_refresh_node_list()
	_status_label.text = "已删除节点: %s" % node_id


func _on_save_dialogue() -> void:
	if _current_data.npc_name == "":
		_status_label.text = "请先选择或输入NPC名称"
		return

	var dir_path: String = "res://data/dialogues/"
	if not DirAccess.dir_exists_absolute(dir_path):
		var err: int = DirAccess.make_dir_recursive_absolute(dir_path)
		if err != OK:
			_status_label.text = "创建目录失败: %d" % err
			return

	var file_path: String = dir_path + _current_data.npc_name + ".tres"
	var err: int = ResourceSaver.save(_current_data, file_path)
	if err == OK:
		_status_label.text = "已保存: %s" % file_path
		_refresh_npc_list()
	else:
		_status_label.text = "保存失败: %d" % err


func _on_load_dialogue() -> void:
	var npc: String = ""
	var idx: int = _npc_option.selected
	if idx > 0:
		npc = _npc_option.get_item_text(idx)
	else:
		npc = _current_data.npc_name

	if npc == "":
		_status_label.text = "请先选择NPC"
		return

	var file_path: String = "res://data/dialogues/" + npc + ".tres"
	if not ResourceLoader.exists(file_path):
		_status_label.text = "文件不存在: %s" % file_path
		return

	var loaded: Resource = load(file_path)
	if loaded is DialogueData:
		_current_data = loaded
		_selected_node_index = -1
		_refresh_node_list()
		_status_label.text = "已加载: %s (%d个节点)" % [npc, _current_data.nodes.size()]
	else:
		_status_label.text = "文件格式错误"


func _on_preview_dialogue() -> void:
	if _current_data.nodes.is_empty():
		_status_label.text = "没有对话节点可预览"
		return

	_preview_data = _current_data
	_preview_node_idx = 0
	_create_preview_window()
	_create_preview_content()
	var show_fn: Callable = _show_preview_node()

	if _preview_data.start_id != "":
		for i: int in range(_preview_data.nodes.size()):
			if _preview_data.nodes[i].id == _preview_data.start_id:
				_preview_node_idx = i
				break

	EditorInterface.get_base_control().add_child(_preview_window)
	show_fn.call()


func _create_preview_window() -> Window:
	_preview_window = Window.new()
	_preview_window.title = "对话预览"
	_preview_window.size = Vector2i(600, 200)
	_preview_window.position = Vector2i(
		DisplayServer.screen_get_size().x / 2 - 300,
		DisplayServer.screen_get_size().y - 250
	)

	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0.85)
	style.border_color = Color(0.7, 0.5, 1.0, 0.6)
	style.set_border_width_all(2)
	panel.add_theme_stylebox_override("panel", style)
	_preview_window.add_child(panel)

	_preview_vbox = VBoxContainer.new()
	_preview_vbox.add_theme_constant_override("separation", 8)
	_preview_vbox.offset_left = 10
	_preview_vbox.offset_right = -10
	_preview_vbox.offset_top = 10
	_preview_vbox.offset_bottom = -10
	panel.add_child(_preview_vbox)

	return _preview_window


func _create_preview_content() -> void:
	_preview_speaker_label = Label.new()
	_preview_speaker_label.add_theme_font_size_override("font_size", 18)
	_preview_speaker_label.add_theme_color_override("font_color", Color(0.7, 0.5, 1.0))
	_preview_vbox.add_child(_preview_speaker_label)

	_preview_text_label = RichTextLabel.new()
	_preview_text_label.bbcode_enabled = true
	_preview_text_label.custom_minimum_size = Vector2(0, 60)
	_preview_vbox.add_child(_preview_text_label)

	_preview_choices_box = HBoxContainer.new()
	_preview_choices_box.add_theme_constant_override("separation", 10)
	_preview_vbox.add_child(_preview_choices_box)

	var close_btn := Button.new()
	close_btn.text = "关闭预览"
	close_btn.pressed.connect(_preview_window.queue_free)
	_preview_vbox.add_child(close_btn)


func _show_preview_node() -> Callable:
	var state := {"fn": Callable()}
	state.fn = func() -> void:
		if _preview_node_idx < 0 or _preview_node_idx >= _preview_data.nodes.size():
			_preview_speaker_label.text = ""
			_preview_text_label.text = "[对话结束]"
			for c: Node in _preview_choices_box.get_children():
				c.queue_free()
			return
		var node: DialogueData.DialogueNode = _preview_data.nodes[_preview_node_idx]
		_preview_speaker_label.text = node.speaker
		_preview_text_label.text = node.text
		for c: Node in _preview_choices_box.get_children():
			c.queue_free()
		if node.type == DialogueData.NodeType.CHOICE:
			_add_choice_buttons(node, state.fn)
		else:
			_add_continue_button(node, state.fn)
	return state.fn


func _add_choice_buttons(node: DialogueData.DialogueNode, callback: Callable) -> void:
	for i: int in range(node.choices.size()):
		var choice: Dictionary = node.choices[i]
		var btn := Button.new()
		btn.text = choice.get("text", "选项")
		var cidx: int = i
		btn.pressed.connect(func() -> void:
			var next_id: String = choice.get("next_id", "")
			_navigate_to_node(next_id)
			callback.call()
		)
		_preview_choices_box.add_child(btn)


func _add_continue_button(node: DialogueData.DialogueNode, callback: Callable) -> void:
	var next_btn := Button.new()
	next_btn.text = "继续 ▶"
	next_btn.pressed.connect(func() -> void:
		_navigate_to_node(node.next_id)
		callback.call()
	)
	_preview_choices_box.add_child(next_btn)


func _navigate_to_node(next_id: String) -> void:
	if next_id == "" or next_id == "end":
		_preview_node_idx = -1
	else:
		for j: int in range(_preview_data.nodes.size()):
			if _preview_data.nodes[j].id == next_id:
				_preview_node_idx = j
				break


func _refresh_node_list() -> void:
	_node_list.clear()
	for node: DialogueData.DialogueNode in _current_data.nodes:
		var type_names: PackedStringArray = ["文本", "选择", "条件", "动作", "跳转"]
		var type_name: String = type_names[node.type] if node.type < type_names.size() else "未知"
		var display: String = "[%s] %s: %s" % [node.id, type_name, node.speaker]
		if node.text.length() > 0:
			var short_text: String = node.text.left(20)
			if node.text.length() > 20:
				short_text += "..."
			display += " - " + short_text
		_node_list.add_item(display)


func _refresh_choices(node: DialogueData.DialogueNode) -> void:
	for child: Node in _choices_container.get_children():
		child.queue_free()

	for i: int in range(node.choices.size()):
		var choice: Dictionary = node.choices[i]
		var row := HBoxContainer.new()

		var text_edit := LineEdit.new()
		text_edit.text = choice.get("text", "")
		text_edit.placeholder_text = "选项文本"
		text_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var cidx: int = i
		text_edit.text_changed.connect(func(new_text: String) -> void:
			_current_data.nodes[_selected_node_index].choices[cidx]["text"] = new_text
		)
		row.add_child(text_edit)

		var id_edit := LineEdit.new()
		id_edit.text = choice.get("next_id", "")
		id_edit.placeholder_text = "下一节点ID"
		id_edit.custom_minimum_size.x = 100
		id_edit.text_changed.connect(func(new_text: String) -> void:
			_current_data.nodes[_selected_node_index].choices[cidx]["next_id"] = new_text
		)
		row.add_child(id_edit)

		var del_btn := Button.new()
		del_btn.text = "✕"
		del_btn.pressed.connect(func() -> void:
			_current_data.nodes[_selected_node_index].choices.remove_at(cidx)
			_refresh_choices(_current_data.nodes[_selected_node_index])
		)
		row.add_child(del_btn)

		_choices_container.add_child(row)


func _on_add_choice() -> void:
	if _selected_node_index < 0 or _selected_node_index >= _current_data.nodes.size():
		_status_label.text = "请先选择一个选择类型的节点"
		return

	var node: DialogueData.DialogueNode = _current_data.nodes[_selected_node_index]
	if node.type != DialogueData.NodeType.CHOICE:
		_status_label.text = "仅选择类型节点可添加选项"
		return

	node.choices.append({"text": "", "next_id": ""})
	_refresh_choices(node)
