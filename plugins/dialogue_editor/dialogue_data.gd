@tool
class_name DialogueData
extends Resource

## 对话节点类型
enum NodeType {
	TEXT,       ## 普通文本
	CHOICE,     ## 选择分支
	CONDITION,  ## 条件判断
	ACTION,     ## 执行动作
	JUMP,       ## 跳转
}

## 单个对话节点
class DialogueNode:
	var id: String = ""
	var type: int = NodeType.TEXT
	var speaker: String = ""
	var text: String = ""
	var choices: Array[Dictionary] = []  ## [{text: String, next_id: String}]
	var condition: String = ""
	var action: String = ""
	var next_id: String = ""
	var position: Vector2 = Vector2.ZERO

	func _init(p_id: String = "", p_type: int = NodeType.TEXT) -> void:
		id = p_id
		type = p_type

	func _to_string() -> String:
		return "DialogueNode(id=%s, type=%d, speaker=%s)" % [id, type, speaker]

## 所有对话节点（DialogueNode数组）
@export var nodes: Array = []
## 起始节点ID
@export var start_id: String = ""
## NPC名称
@export var npc_name: String = ""


## 根据ID获取节点
func get_node_by_id(node_id: String) -> DialogueNode:
	for node: DialogueNode in nodes:
		if node.id == node_id:
			return node
	return null


## 添加节点
func add_node(node: DialogueNode) -> void:
	nodes.append(node)


## 删除节点
func remove_node(node_id: String) -> bool:
	for i: int in range(nodes.size()):
		if nodes[i].id == node_id:
			nodes.remove_at(i)
			return true
	return false


## 生成唯一节点ID
static func generate_node_id() -> String:
	return "node_" + str(randi() % 1000000).lpad(6, "0")
