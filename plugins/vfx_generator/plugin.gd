@tool
extends EditorPlugin
## 2D实时战斗特效生成器

var dock: Control = null
var effect_list: ItemList = null
var preview_btn: Button = null
var create_btn: Button = null
var info_label: Label = null

const EFFECTS = {
	"斩击": {"type": "slash", "desc": "近战斩击特效，带弧线轨迹和拖尾"},
	"刺击": {"type": "stab", "desc": "突刺攻击特效，直线冲击"},
	"重击": {"type": "heavy", "desc": "重击地面，带冲击波"},
	"火焰弹": {"type": "fireball", "desc": "飞行火焰弹，带拖尾粒子"},
	"冰霜箭": {"type": "ice_arrow", "desc": "冰属性飞行物，带冰晶碎片"},
	"雷电": {"type": "lightning", "desc": "闪电链特效"},
	"治疗光环": {"type": "heal", "desc": "治疗绿色上升粒子"},
	"中毒": {"type": "poison", "desc": "紫色毒气泡"},
	"伤害数字": {"type": "damage_num", "desc": "浮动伤害数字"},
	"暴击数字": {"type": "crit_num", "desc": "大号暴击伤害数字+震动"},
	"格挡": {"type": "block", "desc": "格挡火花特效"},
	"闪避": {"type": "dodge", "desc": "闪避残影特效"},
	"死亡": {"type": "death", "desc": "角色死亡消散特效"},
	"升级": {"type": "levelup", "desc": "升级光柱特效"},
	"爆炸": {"type": "explosion", "desc": "通用爆炸特效"},
	"烟雾": {"type": "smoke", "desc": "烟雾弹/消失特效"},
	"血迹": {"type": "blood", "desc": "受击血迹飞溅"},
	"剑气": {"type": "sword_wave", "desc": "远程剑气飞行物"},
}

func _enter_tree() -> void:
	dock = _create_dock()
	add_control_to_dock(DOCK_SLOT_RIGHT_BL, dock)


func _create_dock() -> VBoxContainer:
	var container := VBoxContainer.new()
	container.custom_minimum_size = Vector2(240, 0)

	_add_header(container)
	_add_effect_list(container)
	_add_buttons(container)

	return container


func _add_header(container: VBoxContainer) -> void:
	var title = Label.new()
	title.text = "2D战斗特效生成器"
	title.add_theme_font_size_override("font_size", 16)
	title.add_theme_color_override("font_color", Color(1.0, 0.4, 0.2))
	container.add_child(title)
	container.add_child(HSeparator.new())
	var desc_label = Label.new()
	desc_label.text = "选中特效后点击创建，\n将在当前场景中生成特效节点。\n特效基于GPUParticles2D和Shader。"
	desc_label.add_theme_font_size_override("font_size", 11)
	desc_label.add_theme_color_override("font_color", Color(0.6, 0.6, 0.6))
	desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	container.add_child(desc_label)
	container.add_child(HSeparator.new())


func _add_effect_list(container: VBoxContainer) -> void:
	effect_list = ItemList.new()
	effect_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for e_name in EFFECTS:
		effect_list.add_item(e_name)
	if effect_list.item_count > 0:
		effect_list.select(0)
	container.add_child(effect_list)
	container.add_child(HSeparator.new())


func _add_buttons(container: VBoxContainer) -> void:
	create_btn = Button.new()
	create_btn.text = "创建特效场景"
	create_btn.tooltip_text = "创建选中的特效为独立场景文件"
	create_btn.pressed.connect(_on_create)
	container.add_child(create_btn)
	preview_btn = Button.new()
	preview_btn.text = "预览特效（添加到当前场景）"
	preview_btn.tooltip_text = "将特效直接添加到当前编辑的场景中预览"
	preview_btn.pressed.connect(_on_preview)
	container.add_child(preview_btn)
	container.add_child(HSeparator.new())
	info_label = Label.new()
	info_label.text = "选择特效后操作"
	info_label.add_theme_font_size_override("font_size", 11)
	info_label.add_theme_color_override("font_color", Color(0.5, 0.8, 0.5))
	info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	container.add_child(info_label)


func _exit_tree() -> void:
	if dock:
		remove_control_from_docks(dock)
		dock.queue_free()
		dock = null


func _on_create() -> void:
	var selected = effect_list.get_selected_items()
	if selected.is_empty():
		_set_info("请先选择特效", Color(1, 0.3, 0.3))
		return

	var idx = selected[0]
	var e_name = effect_list.get_item_text(idx)
	var effect_data = EFFECTS[e_name]

	_set_info("正在创建 %s ..." % e_name, Color(1, 1, 0.5))

	var scene = VFXFactory.create_effect_scene(effect_data.type, e_name)
	if scene:
		var path = "res://scenes/vfx/%s.tscn" % e_name
		var abs_dir: String = ProjectSettings.globalize_path("res://scenes/vfx/")
		if not DirAccess.dir_exists_absolute(abs_dir):
			var dir_err: int = DirAccess.make_dir_recursive_absolute(abs_dir)
			if dir_err != OK:
				_set_info("创建目录失败！错误码: %d" % dir_err, Color(1, 0.3, 0.3))
				scene.queue_free()
				return
		var packed = PackedScene.new()
		EditorInterface.get_base_control().add_child(scene)
		for child in scene.get_children():
			child.owner = scene
		scene.owner = scene
		var err = packed.pack(scene)
		if err == OK:
			ResourceSaver.save(packed, path)
			_set_info("已创建: %s\n路径: %s" % [e_name, path], Color(0.3, 1.0, 0.3))
		else:
			_set_info("保存失败！错误码: %d" % err, Color(1, 0.3, 0.3))
		scene.queue_free()
	else:
		_set_info("创建失败", Color(1, 0.3, 0.3))


func _on_preview() -> void:
	var selected = effect_list.get_selected_items()
	if selected.is_empty():
		_set_info("请先选择特效", Color(1, 0.3, 0.3))
		return

	var idx = selected[0]
	var e_name = effect_list.get_item_text(idx)
	var effect_data = EFFECTS[e_name]

	var root = EditorInterface.get_edited_scene_root()
	if not root:
		_set_info("请先打开一个场景", Color(1, 0.3, 0.3))
		return

	_set_info("添加 %s 到当前场景" % e_name, Color(1, 1, 0.5))
	var effect_node = VFXFactory.create_effect_node(effect_data.type, e_name)
	if effect_node:
		root.add_child(effect_node)
		effect_node.owner = root
		_set_info("已添加 %s 到场景" % e_name, Color(0.3, 1.0, 0.3))
	else:
		_set_info("创建失败", Color(1, 0.3, 0.3))


func _set_info(text: String, color: Color = Color(0.5, 0.8, 0.5)) -> void:
	if info_label:
		info_label.text = text
		info_label.add_theme_color_override("font_color", color)
