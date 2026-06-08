@tool
extends EditorPlugin
## 场景模板生成器 - 一键创建预设场景
## 支持东方仙侠、西方玄幻、现代都市等多种风格

var dock: Control = null
var template_list: ItemList = null
var desc_label: Label = null
var create_btn: Button = null
var info_label: Label = null

const TEMPLATES = {
	# === 东方仙侠 ===
	"茶馆室内": {
		"nodes": ["TileMapLayer:地面", "TileMapLayer:墙壁", "TileMapLayer:家具", "LightOccluder2D:遮挡", "PointLight2D:灯笼光", "Area2D:交互区域"],
		"desc": "东方仙侠 - 标准茶馆室内场景，含地面、墙壁、家具层、灯笼灯光",
		"category": "东方仙侠"
	},
	"铁匠铺": {
		"nodes": ["TileMapLayer:地面", "TileMapLayer:墙壁", "TileMapLayer:设备", "PointLight2D:炉火光", "Area2D:交互区域"],
		"desc": "东方仙侠 - 铁匠铺场景，含炉火光源",
		"category": "东方仙侠"
	},
	"仙山洞府": {
		"nodes": ["TileMapLayer:地面", "TileMapLayer:石壁", "TileMapLayer:灵石装饰", "PointLight2D:灵光", "Area2D:修炼区域"],
		"desc": "东方仙侠 - 仙人洞府，含灵石装饰和灵光",
		"category": "东方仙侠"
	},
	"宗门大殿": {
		"nodes": ["TileMapLayer:地面", "TileMapLayer:墙壁", "TileMapLayer:装饰", "LightOccluder2D:柱子遮挡", "PointLight2D:长明灯", "Area2D:交互区域"],
		"desc": "东方仙侠 - 修仙宗门大殿，含柱子遮挡和长明灯",
		"category": "东方仙侠"
	},
	# === 西方玄幻 ===
	"酒馆": {
		"nodes": ["TileMapLayer:地面", "TileMapLayer:墙壁", "TileMapLayer:家具", "LightOccluder2D:遮挡", "PointLight2D:壁炉光", "Area2D:交互区域"],
		"desc": "西方玄幻 - 冒险者酒馆，含壁炉灯光",
		"category": "西方玄幻"
	},
	"魔法工坊": {
		"nodes": ["TileMapLayer:地面", "TileMapLayer:墙壁", "TileMapLayer:设备", "PointLight2D:魔法光源", "Area2D:交互区域"],
		"desc": "西方玄幻 - 炼金术士工坊，含魔法光源",
		"category": "西方玄幻"
	},
	"地下城走廊": {
		"nodes": ["TileMapLayer:地面", "TileMapLayer:石壁", "TileMapLayer:装饰", "LightOccluder2D:柱子遮挡", "PointLight2D:火把光", "Area2D:陷阱检测"],
		"desc": "西方玄幻 - 地下城石质走廊，含火把和陷阱",
		"category": "西方玄幻"
	},
	"神殿": {
		"nodes": ["TileMapLayer:地面", "TileMapLayer:墙壁", "TileMapLayer:祭坛", "LightOccluder2D:柱子遮挡", "PointLight2D:圣光", "Area2D:交互区域"],
		"desc": "西方玄幻 - 神殿内部，含祭坛和圣光",
		"category": "西方玄幻"
	},
	# === 现代都市 ===
	"公寓室内": {
		"nodes": ["TileMapLayer:地面", "TileMapLayer:墙壁", "TileMapLayer:家具", "PointLight2D:台灯", "Area2D:交互区域"],
		"desc": "现代都市 - 公寓室内场景，含家具和灯光",
		"category": "现代都市"
	},
	"便利店": {
		"nodes": ["TileMapLayer:地面", "TileMapLayer:货架", "TileMapLayer:收银台", "PointLight2D:日光灯", "Area2D:交互区域"],
		"desc": "现代都市 - 便利店场景，含货架和日光灯",
		"category": "现代都市"
	},
	"办公室": {
		"nodes": ["TileMapLayer:地面", "TileMapLayer:墙壁", "TileMapLayer:办公设备", "PointLight2D:日光灯", "Area2D:交互区域"],
		"desc": "现代都市 - 办公室场景，含办公设备和日光灯",
		"category": "现代都市"
	},
	"城市街道": {
		"nodes": ["TileMapLayer:地面", "TileMapLayer:建筑", "TileMapLayer:装饰", "LightOccluder2D:建筑遮挡", "DirectionalLight2D:日光"],
		"desc": "现代都市 - 城市街道，含建筑遮挡和日光",
		"category": "现代都市"
	},
	# === 通用 ===
	"住宅": {
		"nodes": ["TileMapLayer:地面", "TileMapLayer:墙壁", "TileMapLayer:家具", "PointLight2D:灯光"],
		"desc": "通用 - 普通住宅场景",
		"category": "通用"
	},
	"室外场景": {
		"nodes": ["TileMapLayer:地面", "TileMapLayer:建筑", "TileMapLayer:装饰", "LightOccluder2D:遮挡", "DirectionalLight2D:日光"],
		"desc": "通用 - 室外场景，含建筑遮挡和日光",
		"category": "通用"
	},
	"NPC模板": {
		"nodes": ["CharacterBody2D:根", "AnimatedSprite2D:精灵", "CollisionShape2D:碰撞", "Area2D:交互检测", "Camera2D:摄像机"],
		"desc": "通用 - NPC角色模板，含碰撞和交互",
		"category": "通用"
	},
	"玩家模板": {
		"nodes": ["CharacterBody2D:根", "AnimatedSprite2D:精灵", "CollisionShape2D:碰撞", "Area2D:交互检测", "Camera2D:摄像机"],
		"desc": "通用 - 玩家角色模板",
		"category": "通用"
	},
	"对话UI": {
		"nodes": ["PanelContainer:背景", "RichTextLabel:对话文本", "HBoxContainer:选项容器", "TextureRect:角色头像"],
		"desc": "通用 - 对话系统UI模板",
		"category": "通用"
	},
	"背包UI": {
		"nodes": ["PanelContainer:背景", "GridContainer:物品格子", "RichTextLabel:描述文本", "TextureRect:物品图标"],
		"desc": "通用 - 背包/物品栏UI模板",
		"category": "通用"
	},
}

func _enter_tree() -> void:
	dock = _create_dock()
	add_control_to_dock(DOCK_SLOT_RIGHT_BL, dock)


func _create_dock() -> VBoxContainer:
	var container := VBoxContainer.new()
	container.custom_minimum_size = Vector2(240, 0)

	_add_header(container)
	_add_template_list(container)
	_add_bottom_section(container)

	return container


func _add_header(container: VBoxContainer) -> void:
	var title = Label.new()
	title.text = "场景模板"
	title.add_theme_font_size_override("font_size", 16)
	title.add_theme_color_override("font_color", Color(0.9, 0.6, 0.8))
	container.add_child(title)
	container.add_child(HSeparator.new())


func _add_template_list(container: VBoxContainer) -> void:
	template_list = ItemList.new()
	template_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var current_category := ""
	var sorted_keys := TEMPLATES.keys()
	sorted_keys.sort()
	for t_name in sorted_keys:
		var t_data: Dictionary = TEMPLATES[t_name]
		var cat: String = t_data.get("category", "")
		if cat != current_category:
			current_category = cat
			template_list.add_item("── %s ──" % cat)
		template_list.add_item(t_name)
	template_list.select(0)
	template_list.item_selected.connect(_on_template_selected)
	container.add_child(template_list)
	container.add_child(HSeparator.new())


func _add_bottom_section(container: VBoxContainer) -> void:
	desc_label = Label.new()
	desc_label.text = "选择模板查看说明"
	desc_label.add_theme_font_size_override("font_size", 11)
	desc_label.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
	desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	container.add_child(desc_label)
	container.add_child(HSeparator.new())
	create_btn = Button.new()
	create_btn.text = "创建场景"
	create_btn.pressed.connect(_on_create)
	container.add_child(create_btn)
	info_label = Label.new()
	info_label.text = "选择模板后点击创建"
	info_label.add_theme_font_size_override("font_size", 11)
	info_label.add_theme_color_override("font_color", Color(0.5, 0.8, 0.5))
	info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	container.add_child(info_label)


func _exit_tree() -> void:
	if dock:
		remove_control_from_docks(dock)
		dock.queue_free()
		dock = null


func _on_template_selected(index: int) -> void:
	var t_name: String = template_list.get_item_text(index)
	# 跳过分隔行
	if t_name.begins_with("──"):
		desc_label.text = ""
		return
	if TEMPLATES.has(t_name):
		desc_label.text = TEMPLATES[t_name].get("desc", "")


func _on_create() -> void:
	var selected = template_list.get_selected_items()
	if selected.is_empty():
		info_label.text = "请先选择模板"
		return

	var idx = selected[0]
	var t_name: String = template_list.get_item_text(idx)

	# 跳过分隔行
	if t_name.begins_with("──"):
		info_label.text = "请选择具体模板，而非分类标题"
		return

	if not TEMPLATES.has(t_name):
		info_label.text = "模板不存在: %s" % t_name
		return

	var template: Dictionary = TEMPLATES[t_name]
	var is_physics_body: bool = t_name in ["NPC模板", "玩家模板"]
	var root_node: Node = _create_root_node(t_name)
	_add_template_children(root_node, template, is_physics_body)
	var scene_path: String = "res://scenes/generated/%s.tscn" % t_name
	_save_scene(root_node, scene_path)


func _create_root_node(t_name: String) -> Node:
	var is_ui: bool = t_name in ["对话UI", "背包UI"]
	var is_physics_body: bool = t_name in ["NPC模板", "玩家模板"]
	var root_node: Node = null
	if is_ui:
		root_node = Control.new()
	elif is_physics_body:
		root_node = CharacterBody2D.new()
	else:
		root_node = Node2D.new()
	root_node.name = t_name
	return root_node


func _add_template_children(root_node: Node, template: Dictionary, is_physics_body: bool) -> void:
	for node_def in template.nodes:
		var parts: PackedStringArray = node_def.split(":")
		var type_name: String = parts[0]
		var node_name: String = parts[1] if parts.size() > 1 else type_name

		# 物理体模板的根节点已创建，跳过
		if is_physics_body and type_name == "CharacterBody2D":
			continue

		var child: Node = null
		match type_name:
			"TileMapLayer": child = TileMapLayer.new()
			"LightOccluder2D": child = LightOccluder2D.new()
			"PointLight2D": child = PointLight2D.new()
			"DirectionalLight2D": child = DirectionalLight2D.new()
			"Area2D": child = Area2D.new()
			"CharacterBody2D": child = CharacterBody2D.new()
			"AnimatedSprite2D": child = AnimatedSprite2D.new()
			"CollisionShape2D":
				child = CollisionShape2D.new()
				child.shape = RectangleShape2D.new()
			"Camera2D": child = Camera2D.new()
			"PanelContainer": child = PanelContainer.new()
			"RichTextLabel": child = RichTextLabel.new()
			"GridContainer": child = GridContainer.new()
			"HBoxContainer": child = HBoxContainer.new()
			"TextureRect": child = TextureRect.new()

		if child:
			child.name = node_name
			root_node.add_child(child)


func _save_scene(root_node: Node, scene_path: String) -> void:
	var abs_dir: String = ProjectSettings.globalize_path("res://scenes/generated/")
	if not DirAccess.dir_exists_absolute(abs_dir):
		var dir_err: int = DirAccess.make_dir_recursive_absolute(abs_dir)
		if dir_err != OK:
			info_label.text = "创建目录失败！错误码: %d" % dir_err
			info_label.add_theme_color_override("font_color", Color(1, 0.3, 0.3))
			root_node.queue_free()
			return

	var scene := PackedScene.new()
	EditorInterface.get_base_control().add_child(root_node)
	for child in root_node.get_children():
		child.owner = root_node
	root_node.owner = root_node

	var err: int = scene.pack(root_node)
	if err == OK:
		var save_err: int = ResourceSaver.save(scene, scene_path)
		if save_err == OK:
			info_label.text = "已创建: %s\n路径: %s" % [root_node.name, scene_path]
			info_label.add_theme_color_override("font_color", Color(0.3, 1.0, 0.3))
			EditorInterface.get_resource_filesystem().scan()
		else:
			info_label.text = "保存失败！错误码: %d" % save_err
			info_label.add_theme_color_override("font_color", Color(1, 0.3, 0.3))
	else:
		info_label.text = "打包失败！错误码: %d" % err
		info_label.add_theme_color_override("font_color", Color(1, 0.3, 0.3))

	root_node.queue_free()
