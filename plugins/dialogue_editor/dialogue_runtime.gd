extends CanvasLayer

## 对话运行时系统 - Autoload

signal dialogue_started
signal dialogue_ended
signal choice_made(choice_index: int)

const PANEL_HEIGHT: int = 200
const TYPE_SPEED: float = 0.04

var _current_data: DialogueData = null
var _current_node: DialogueData.DialogueNode = null
var _is_active: bool = false
var _is_typing: bool = false
var _full_text: String = ""
var _typed_chars: int = 0

var _panel: PanelContainer = null
var _speaker_label: Label = null
var _text_label: RichTextLabel = null
var _choices_container: HBoxContainer = null
var _continue_hint: Label = null

## 灵魂系统引用（由外部设置）
var soul_system: Node = null


func _ready() -> void:
	layer = 10
	_build_ui()


func _build_ui() -> void:
	# 主面板
	_panel = PanelContainer.new()
	_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_panel.offset_top = -PANEL_HEIGHT
	add_child(_panel)

	# 样式
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0.85)
	style.border_color = Color(0.7, 0.5, 1.0, 0.6)
	style.set_border_width_all(2)
	_panel.add_theme_stylebox_override("panel", style)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	_panel.add_child(vbox)

	# 角色名
	_speaker_label = Label.new()
	_speaker_label.add_theme_font_size_override("font_size", 20)
	_speaker_label.add_theme_color_override("font_color", Color(0.7, 0.5, 1.0))
	_speaker_label.horizontal_alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_LEFT
	vbox.add_child(_speaker_label)

	# 对话文本
	_text_label = RichTextLabel.new()
	_text_label.bbcode_enabled = true
	_text_label.fit_content = true
	_text_label.custom_minimum_size = Vector2(0, 60)
	vbox.add_child(_text_label)

	# 继续提示
	_continue_hint = Label.new()
	_continue_hint.text = "▼ 点击继续"
	_continue_hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.5))
	_continue_hint.horizontal_alignment = HorizontalAlignment.HORIZONTAL_ALIGNMENT_RIGHT
	_continue_hint.visible = false
	vbox.add_child(_continue_hint)

	# 选项容器
	_choices_container = HBoxContainer.new()
	_choices_container.add_theme_constant_override("separation", 10)
	vbox.add_child(_choices_container)

	_panel.visible = false


func _input(event: InputEvent) -> void:
	if not _is_active:
		return

	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_handle_click()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_SPACE:
		_handle_click()


func _handle_click() -> void:
	if _is_typing:
		# 跳过打字机效果，直接显示全部文本
		_is_typing = false
		_text_label.text = _full_text
		_on_typing_finished()
		return

	if _current_node == null:
		return

	match _current_node.type:
		DialogueData.NodeType.TEXT, \
		DialogueData.NodeType.ACTION:
			_advance_to_next(_current_node.next_id)
		DialogueData.NodeType.CONDITION:
			var next: String = _evaluate_condition(_current_node)
			_advance_to_next(next)
		DialogueData.NodeType.JUMP:
			_advance_to_next(_current_node.next_id)


## 开始对话
func start_dialogue(data: DialogueData) -> void:
	if data == null:
		return

	_current_data = data
	_current_node = data.get_node_by_id(data.start_id)
	_is_active = true
	_panel.visible = true

	dialogue_started.emit()
	_show_current_node()


## 结束对话
func end_dialogue() -> void:
	_is_active = false
	_is_typing = false
	_current_data = null
	_current_node = null
	_panel.visible = false

	dialogue_ended.emit()


## 显示当前节点
func _show_current_node() -> void:
	if _current_node == null:
		end_dialogue()
		return

	_speaker_label.text = _current_node.speaker
	_continue_hint.visible = false
	_clear_choices()

	# 执行动作
	if _current_node.type == DialogueData.NodeType.ACTION:
		_execute_action(_current_node.action)

	# 显示文本
	_full_text = _current_node.text
	_text_label.text = ""

	if _current_node.type == DialogueData.NodeType.CHOICE:
		_text_label.text = _full_text
		_show_choices()
		return

	_start_typing()


## 打字机效果
func _start_typing() -> void:
	_is_typing = true
	_typed_chars = 0
	_text_label.text = ""
	_type_next_char()


func _type_next_char() -> void:
	if not _is_typing:
		return

	if _typed_chars >= _full_text.length():
		_on_typing_finished()
		return

	_typed_chars += 1
	_text_label.text = _full_text.substr(0, _typed_chars)
	get_tree().create_timer(TYPE_SPEED).timeout.connect(_type_next_char)


func _on_typing_finished() -> void:
	_is_typing = false
	if _current_node != null and _current_node.type != DialogueData.NodeType.CHOICE:
		_continue_hint.visible = true


## 显示选项
func _show_choices() -> void:
	for i: int in range(_current_node.choices.size()):
		var choice: Dictionary = _current_node.choices[i]
		var btn := Button.new()
		btn.text = choice.get("text", "选项")
		btn.custom_minimum_size = Vector2(120, 36)
		var idx: int = i
		btn.pressed.connect(_on_choice_selected.bind(idx))
		_choices_container.add_child(btn)


func _clear_choices() -> void:
	for child: Node in _choices_container.get_children():
		child.queue_free()


func _on_choice_selected(index: int) -> void:
	choice_made.emit(index)
	if index < _current_node.choices.size():
		var next: String = _current_node.choices[index].get("next_id", "")
		_advance_to_next(next)


## 推进到下一节点
func _advance_to_next(next_id: String) -> void:
	if next_id == "" or next_id == "end":
		end_dialogue()
		return

	var next_node: DialogueData.DialogueNode = _current_data.get_node_by_id(next_id)
	if next_node == null:
		end_dialogue()
		return

	_current_node = next_node
	_show_current_node()


## 条件判断 - 返回满足条件的next_id，否则返回空字符串
## 使用方式：CONDITION节点可设置next_id为"条件不满足时的跳转ID"
## condition字段格式: "relationship.张婶 >= 50"
func _evaluate_condition(node: DialogueData.DialogueNode) -> String:
	if node.condition == "":
		return node.next_id

	# 解析条件表达式，格式: "relationship.张婶 >= 50"
	var parts: PackedStringArray = node.condition.split(" ")
	if parts.size() < 3:
		return node.next_id

	var variable_path: PackedStringArray = parts[0].split(".")
	var operator: String = parts[1]
	var threshold: float = float(parts[2])

	var current_value: float = _get_variable_value(variable_path)
	var condition_met: bool = false

	match operator:
		">=":
			condition_met = current_value >= threshold
		"<=":
			condition_met = current_value <= threshold
		">":
			condition_met = current_value > threshold
		"<":
			condition_met = current_value < threshold
		"==":
			condition_met = current_value == threshold
		"!=":
			condition_met = current_value != threshold

	if condition_met:
		return node.next_id
	# 条件不满足时，检查是否有choices作为备选分支
	if node.choices.size() > 0:
		return node.choices[0].get("next_id", "")
	return ""


## 获取变量值（从灵魂系统）
func _get_variable_value(path: PackedStringArray) -> float:
	if soul_system == null:
		return 0.0

	if path.size() < 2:
		return 0.0

	var category: String = path[0]
	var key: String = path[1]

	# 尝试从灵魂系统获取值
	if category == "relationship" and soul_system.has_method("get_relationship"):
		return float(soul_system.get_relationship(key))

	if soul_system.has_method("get_variable"):
		return float(soul_system.get_variable(category, key))

	return 0.0


## 执行动作
func _execute_action(action: String) -> void:
	if action == "":
		return

	# 解析动作，格式: "add_relationship.张婶.10"
	var parts: PackedStringArray = action.split(".")
	if parts.size() < 2:
		return

	var action_type: String = parts[0]

	match action_type:
		"add_relationship":
			if parts.size() >= 3 and soul_system != null and soul_system.has_method("add_relationship"):
				var amount: float = float(parts[2]) if parts.size() >= 3 else 0.0
				soul_system.add_relationship(parts[1], amount)
		"trigger_event":
			if parts.size() >= 2:
				var event_name: String = parts[1]
				if soul_system != null and soul_system.has_signal(event_name):
					# 通用事件触发
					pass
		"set_variable":
			if parts.size() >= 3 and soul_system != null and soul_system.has_method("set_variable"):
				soul_system.set_variable(parts[1], parts[2])
