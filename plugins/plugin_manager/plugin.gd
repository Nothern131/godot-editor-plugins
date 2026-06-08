@tool
extends EditorPlugin

var dock: Control = null
var plugin_list: ItemList = null
var plugin_info: RichTextLabel = null
var create_btn: Button = null
var refresh_btn: Button = null
var plugins_data: Array = []
var _dlg_name_edit: LineEdit = null
var _dlg_desc_edit: LineEdit = null
var _dlg_author_edit: LineEdit = null


func _enter_tree() -> void:
	dock = _create_dock()
	add_control_to_dock(DOCK_SLOT_RIGHT_BL, dock)
	_refresh_plugin_list()


func _create_dock() -> VBoxContainer:
	var container := VBoxContainer.new()
	container.custom_minimum_size = Vector2(280, 0)

	# 标题栏
	var title_bar := HBoxContainer.new()
	var title_label := Label.new()
	title_label.text = "插件管理器"
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_bar.add_child(title_label)
	container.add_child(title_bar)

	# 分隔线
	container.add_child(HSeparator.new())

	# 插件列表
	plugin_list = ItemList.new()
	plugin_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	plugin_list.item_selected.connect(_on_plugin_selected)
	container.add_child(plugin_list)

	# 插件信息面板
	plugin_info = RichTextLabel.new()
	plugin_info.custom_minimum_size = Vector2(0, 100)
	plugin_info.size_flags_vertical = Control.SIZE_EXPAND_FILL
	plugin_info.bbcode_enabled = true
	plugin_info.fit_content = true
	plugin_info.scroll_following = true
	container.add_child(plugin_info)

	# 分隔线
	container.add_child(HSeparator.new())

	# 按钮栏
	_add_button_bar(container)
	return container


func _add_button_bar(container: VBoxContainer) -> void:
	var btn_bar := HBoxContainer.new()

	refresh_btn = Button.new()
	refresh_btn.text = "刷新"
	refresh_btn.tooltip_text = "刷新插件列表"
	refresh_btn.pressed.connect(_refresh_plugin_list)
	btn_bar.add_child(refresh_btn)

	create_btn = Button.new()
	create_btn.text = "创建新插件"
	create_btn.tooltip_text = "快速创建新插件骨架"
	create_btn.pressed.connect(_show_create_dialog)
	btn_bar.add_child(create_btn)

	# 启用/禁用按钮
	var toggle_btn := Button.new()
	toggle_btn.text = "启用/禁用"
	toggle_btn.tooltip_text = "切换选中插件的启用状态"
	toggle_btn.pressed.connect(_toggle_plugin)
	btn_bar.add_child(toggle_btn)

	container.add_child(btn_bar)


func _exit_tree() -> void:
	if dock:
		remove_control_from_docks(dock)
		dock.queue_free()
		dock = null


func _refresh_plugin_list() -> void:
	plugin_list.clear()
	plugins_data.clear()
	plugin_info.text = ""

	var addons_dir := DirAccess.open("res://addons")
	if not addons_dir:
		return

	addons_dir.list_dir_begin()
	var folder_name := addons_dir.get_next()
	while folder_name != "":
		if addons_dir.current_is_dir() and folder_name != "." and folder_name != "..":
			var cfg_path := "res://addons/" + folder_name + "/plugin.cfg"
			if ResourceLoader.exists(cfg_path):
				var data := _parse_plugin_cfg(cfg_path, folder_name)
				if not data.is_empty():
					plugins_data.append(data)
					var enabled := _is_plugin_enabled(cfg_path)
					var status_icon := "✅" if enabled else "⬜"
					plugin_list.add_item(status_icon + " " + data.name)
		folder_name = addons_dir.get_next()
	addons_dir.list_dir_end()


func _parse_plugin_cfg(cfg_path: String, folder_name: String) -> Dictionary:
	var config := ConfigFile.new()
	if config.load(cfg_path) != OK:
		return {}
	return {
		"name": config.get_value("plugin", "name", folder_name),
		"description": config.get_value("plugin", "description", ""),
		"author": config.get_value("plugin", "author", ""),
		"version": config.get_value("plugin", "version", "1.0.0"),
		"folder": folder_name,
		"cfg_path": cfg_path,
	}


func _is_plugin_enabled(cfg_path: String) -> bool:
	var project_config := ConfigFile.new()
	if project_config.load("res://project.godot") != OK:
		return false
	var enabled_plugins: PackedStringArray = project_config.get_value("editor_plugins", "enabled", PackedStringArray())
	return cfg_path in enabled_plugins


func _on_plugin_selected(index: int) -> void:
	if index < 0 or index >= plugins_data.size():
		return
	var data: Dictionary = plugins_data[index]
	var enabled := _is_plugin_enabled(data.cfg_path)
	var status := "[color=green]已启用[/color]" if enabled else "[color=gray]已禁用[/color]"
	plugin_info.text = (
		"[b]%s[/b] %s\n" % [data.name, status] +
		"[i]%s[/i]\n" % data.description +
		"作者: %s | 版本: %s\n" % [data.author, data.version] +
		"路径: %s" % data.folder
	)


func _toggle_plugin() -> void:
	var selected := plugin_list.get_selected_items()
	if selected.is_empty():
		return
	var index := selected[0]
	if index < 0 or index >= plugins_data.size():
		return
	var data: Dictionary = plugins_data[index]
	var cfg_path: String = data.cfg_path

	var project_config := ConfigFile.new()
	if project_config.load("res://project.godot") != OK:
		return

	var enabled_plugins: PackedStringArray = project_config.get_value("editor_plugins", "enabled", PackedStringArray())
	var new_plugins := PackedStringArray()

	if cfg_path in enabled_plugins:
		# 禁用：移除该插件
		for p in enabled_plugins:
			if p != cfg_path:
				new_plugins.append(p)
	else:
		# 启用：添加该插件
		for p in enabled_plugins:
			new_plugins.append(p)
		new_plugins.append(cfg_path)

	project_config.set_value("editor_plugins", "enabled", new_plugins)
	project_config.save("res://project.godot")
	_refresh_plugin_list()


func _show_create_dialog() -> void:
	var dialog := AcceptDialog.new()
	dialog.title = "创建新插件"
	dialog.min_size = Vector2(400, 280)

	var fields := _create_dialog_fields()
	dialog.add_child(fields)

	_create_dialog_actions(dialog)

	add_child(dialog)
	dialog.popup_centered()


func _create_dialog_fields() -> VBoxContainer:
	var vbox := VBoxContainer.new()

	var name_label := Label.new()
	name_label.text = "插件名称（英文，用于目录名）："
	vbox.add_child(name_label)

	_dlg_name_edit = LineEdit.new()
	_dlg_name_edit.placeholder_text = "my_plugin"
	vbox.add_child(_dlg_name_edit)

	var desc_label := Label.new()
	desc_label.text = "插件描述："
	vbox.add_child(desc_label)

	_dlg_desc_edit = LineEdit.new()
	_dlg_desc_edit.placeholder_text = "我的自定义插件"
	vbox.add_child(_dlg_desc_edit)

	var author_label := Label.new()
	author_label.text = "作者："
	vbox.add_child(author_label)

	_dlg_author_edit = LineEdit.new()
	_dlg_author_edit.placeholder_text = "云落镇开发团队"
	_dlg_author_edit.text = "云落镇开发团队"
	vbox.add_child(_dlg_author_edit)

	return vbox


func _create_dialog_actions(dialog: AcceptDialog) -> void:
	# 用自定义按钮替代默认按钮
	dialog.get_ok_button().text = "取消"

	var create_action_btn := Button.new()
	create_action_btn.text = "创建"
	dialog.add_child(create_action_btn)

	create_action_btn.pressed.connect(func():
		var plugin_name := _dlg_name_edit.text.strip_edges()
		var plugin_desc := _dlg_desc_edit.text.strip_edges()
		var plugin_author := _dlg_author_edit.text.strip_edges()

		if plugin_name == "":
			return

		_create_plugin_skeleton(plugin_name, plugin_desc, plugin_author)
		dialog.hide()
		_refresh_plugin_list()
	)

	dialog.confirmed.connect(func(): pass)


func _create_plugin_skeleton(plugin_name: String, plugin_desc: String, plugin_author: String) -> void:
	var plugin_dir := "res://addons/" + plugin_name

	# 创建目录
	var dir := DirAccess.open("res://addons")
	if dir:
		dir.make_dir(plugin_name)

	# 生成 plugin.cfg
	var cfg_content := (
		"[plugin]\n\n" +
		"name=\"%s\"\n" % plugin_name +
		"description=\"%s\"\n" % (plugin_desc if plugin_desc != "" else plugin_name) +
		"author=\"%s\"\n" % (plugin_author if plugin_author != "" else "云落镇开发团队") +
		"version=\"1.0.0\"\n" +
		"script=\"plugin.gd\"\n"
	)
	var cfg_file := FileAccess.open(plugin_dir + "/plugin.cfg", FileAccess.WRITE)
	if cfg_file:
		cfg_file.store_string(cfg_content)
		cfg_file.close()

	# 生成 plugin.gd（基本EditorPlugin模板）
	var gd_content := (
		"@tool\n" +
		"extends EditorPlugin\n\n" +
		"func _enter_tree() -> void:\n" +
		"\t# 初始化插件\n" +
		"\tpass\n\n" +
		"func _exit_tree() -> void:\n" +
		"\t# 清理插件\n" +
		"\tpass\n"
	)
	var gd_file := FileAccess.open(plugin_dir + "/plugin.gd", FileAccess.WRITE)
	if gd_file:
		gd_file.store_string(gd_content)
		gd_file.close()

	# 自动添加到 project.godot 的 editor_plugins
	var project_config := ConfigFile.new()
	if project_config.load("res://project.godot") == OK:
		var enabled_plugins: PackedStringArray = project_config.get_value("editor_plugins", "enabled", PackedStringArray())
		var new_cfg_path := "res://addons/" + plugin_name + "/plugin.cfg"
		if not new_cfg_path in enabled_plugins:
			enabled_plugins.append(new_cfg_path)
			project_config.set_value("editor_plugins", "enabled", enabled_plugins)
			project_config.save("res://project.godot")

	print("[PluginManager] 插件 '%s' 已创建" % plugin_name)
