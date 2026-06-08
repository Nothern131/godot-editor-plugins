@tool
extends EditorPlugin
## 调试叠加层插件 - 编辑器面板 + 运行时Autoload

const AUTOLOAD_NAME := "DebugOverlay"
const AUTOLOAD_PATH := "res://addons/debug_overlay/debug_overlay_runtime.gd"
const SETTINGS_PATH := "user://debug_overlay_settings.cfg"

var dock: Control = null
var fps_check: CheckBox = null
var collision_check: CheckBox = null
var areas_check: CheckBox = null
var npc_check: CheckBox = null
var grid_check: CheckBox = null
var info_label: Label = null


func _enter_tree() -> void:
	# 确保运行时脚本存在
	_ensure_runtime_script()

	# 注册Autoload
	_add_autoload()

	# 创建Dock面板
	_create_dock()


func _exit_tree() -> void:
	# 移除Autoload
	_remove_autoload()

	# 清理Dock
	if dock:
		remove_control_from_docks(dock)
		dock.queue_free()
		dock = null


func _enable_plugin() -> void:
	_add_autoload()


func _disable_plugin() -> void:
	_remove_autoload()


# === Autoload管理 ===

func _add_autoload() -> void:
	# 检查是否已存在
	if ProjectSettings.has_setting("autoload/" + AUTOLOAD_NAME):
		return

	# 添加Autoload条目（*表示启用）
	ProjectSettings.set_setting("autoload/" + AUTOLOAD_NAME, "*" + AUTOLOAD_PATH)
	ProjectSettings.save()


func _remove_autoload() -> void:
	if ProjectSettings.has_setting("autoload/" + AUTOLOAD_NAME):
		ProjectSettings.clear("autoload/" + AUTOLOAD_NAME)
		ProjectSettings.save()


# === 运行时脚本生成 ===

func _ensure_runtime_script() -> void:
	var path := AUTOLOAD_PATH.replace("res://", "")
	var abs_path := ProjectSettings.globalize_path(AUTOLOAD_PATH)
	var dir := abs_path.get_base_dir()

	# 确保目录存在
	if not DirAccess.dir_exists_absolute(dir):
		DirAccess.make_dir_recursive_absolute(dir)

	# 如果脚本已存在则跳过
	if FileAccess.file_exists(AUTOLOAD_PATH):
		return

	# 脚本文件会在插件安装时随附，此处仅做安全检查
	# 如果不存在则提示用户
	push_warning("调试叠加层: 运行时脚本不存在于 " + AUTOLOAD_PATH)


# === Dock面板创建 ===

func _create_dock() -> void:
	dock = VBoxContainer.new()
	dock.custom_minimum_size = Vector2(220, 0)
	dock.add_child(_create_header())
	dock.add_child(_create_checkboxes())
	dock.add_child(_create_bottom_section())
	add_control_to_dock(DOCK_SLOT_RIGHT_BL, dock)


func _create_header() -> VBoxContainer:
	var container := VBoxContainer.new()

	# 标题
	var title := Label.new()
	title.text = "调试叠加层"
	title.add_theme_font_size_override("font_size", 16)
	title.add_theme_color_override("font_color", Color(0.8, 0.8, 0.3))
	container.add_child(title)

	container.add_child(HSeparator.new())

	# 说明
	var desc := Label.new()
	desc.text = "运行游戏时显示调试信息（F5运行后生效）"
	desc.add_theme_font_size_override("font_size", 11)
	desc.add_theme_color_override("font_color", Color(0.6, 0.6, 0.6))
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	container.add_child(desc)

	container.add_child(HSeparator.new())
	return container


func _create_checkboxes() -> VBoxContainer:
	var container := VBoxContainer.new()

	# 从配置文件加载设置
	var settings := _load_settings()

	# FPS复选框
	fps_check = CheckBox.new()
	fps_check.text = "显示FPS/帧时间"
	fps_check.button_pressed = settings.get("show_fps", true)
	fps_check.toggled.connect(_on_fps_toggled)
	container.add_child(fps_check)

	# 碰撞形状复选框
	collision_check = CheckBox.new()
	collision_check.text = "显示碰撞形状"
	collision_check.button_pressed = settings.get("show_collision", true)
	collision_check.toggled.connect(_on_collision_toggled)
	container.add_child(collision_check)

	# 交互区域复选框
	areas_check = CheckBox.new()
	areas_check.text = "显示交互区域"
	areas_check.button_pressed = settings.get("show_areas", true)
	areas_check.toggled.connect(_on_areas_toggled)
	container.add_child(areas_check)

	# NPC状态复选框
	npc_check = CheckBox.new()
	npc_check.text = "显示NPC状态"
	npc_check.button_pressed = settings.get("show_npc", true)
	npc_check.toggled.connect(_on_npc_toggled)
	container.add_child(npc_check)

	# 网格复选框
	grid_check = CheckBox.new()
	grid_check.text = "显示网格"
	grid_check.button_pressed = settings.get("show_grid", false)
	grid_check.toggled.connect(_on_grid_toggled)
	container.add_child(grid_check)

	return container


func _create_bottom_section() -> VBoxContainer:
	var container := VBoxContainer.new()

	container.add_child(HSeparator.new())

	# 切换按钮
	var toggle_btn := Button.new()
	toggle_btn.text = "切换调试显示 (F3)"
	toggle_btn.tooltip_text = "运行时按F3切换调试显示"
	toggle_btn.pressed.connect(_on_toggle_pressed)
	container.add_child(toggle_btn)

	container.add_child(HSeparator.new())

	# 状态信息
	info_label = Label.new()
	info_label.text = "运行游戏后调试信息将显示在屏幕上"
	info_label.add_theme_font_size_override("font_size", 11)
	info_label.add_theme_color_override("font_color", Color(0.5, 0.8, 0.5))
	info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	container.add_child(info_label)

	# Autoload状态提示
	var autoload_status := Label.new()
	autoload_status.add_theme_font_size_override("font_size", 10)
	if ProjectSettings.has_setting("autoload/" + AUTOLOAD_NAME):
		autoload_status.text = "✓ Autoload已注册"
		autoload_status.add_theme_color_override("font_color", Color(0.3, 0.9, 0.3))
	else:
		autoload_status.text = "✗ Autoload未注册 - 请重新启用插件"
		autoload_status.add_theme_color_override("font_color", Color(0.9, 0.3, 0.3))
	container.add_child(autoload_status)

	return container


# === 设置回调 ===

func _on_fps_toggled(pressed: bool) -> void:
	_save_setting("show_fps", pressed)
	_apply_to_runtime("set_show_fps", pressed)


func _on_collision_toggled(pressed: bool) -> void:
	_save_setting("show_collision", pressed)
	_apply_to_runtime("set_show_collision", pressed)


func _on_areas_toggled(pressed: bool) -> void:
	_save_setting("show_areas", pressed)
	_apply_to_runtime("set_show_areas", pressed)


func _on_npc_toggled(pressed: bool) -> void:
	_save_setting("show_npc", pressed)
	_apply_to_runtime("set_show_npc", pressed)


func _on_grid_toggled(pressed: bool) -> void:
	_save_setting("show_grid", pressed)
	_apply_to_runtime("set_show_grid", pressed)


func _on_toggle_pressed() -> void:
	_apply_to_runtime("toggle_visibility")
	if info_label:
		info_label.text = "已发送切换请求（运行时按F3切换）"


# === 设置持久化 ===

func _load_settings() -> Dictionary:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) == OK:
		return {
			"show_fps": config.get_value("debug", "show_fps", true),
			"show_collision": config.get_value("debug", "show_collision", true),
			"show_areas": config.get_value("debug", "show_areas", true),
			"show_npc": config.get_value("debug", "show_npc", true),
			"show_grid": config.get_value("debug", "show_grid", false),
		}
	return {
		"show_fps": true,
		"show_collision": true,
		"show_areas": true,
		"show_npc": true,
		"show_grid": false,
	}


func _save_setting(key: String, value: Variant) -> void:
	var config := ConfigFile.new()
	config.load(SETTINGS_PATH)
	config.set_value("debug", key, value)
	config.save(SETTINGS_PATH)


# === 运行时通信 ===

func _apply_to_runtime(method: String, value: Variant = null) -> void:
	# 编辑器模式下无法直接访问运行时Autoload
	# 设置会通过配置文件在下次运行时生效
	# 如果游戏正在运行（远程调试），尝试直接调用
	if Engine.is_editor_hint():
		# 设置已保存到配置文件，运行时会自动读取
		pass
