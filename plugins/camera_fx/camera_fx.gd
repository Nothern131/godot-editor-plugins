extends Camera2D
class_name CameraFX

## 震动衰减速度
@export var shake_decay: float = 5.0
## 最大震动偏移
@export var shake_max_offset: Vector2 = Vector2(10, 8)
## 缩放速度
@export var zoom_speed: float = 5.0
## 闪烁颜色
@export var flash_color: Color = Color.WHITE
## 闪烁持续时间
@export var flash_duration: float = 0.15

# 震动内部状态
var _shake_strength: float = 0.0
var _shake_decay_rate: float = 5.0
var _shake_noise_offset: Vector2 = Vector2.ZERO

# 缩放内部状态
var _zoom_target: Vector2 = Vector2.ONE
var _zoom_active: bool = false

# 闪烁内部状态
var _flash_layer: CanvasLayer = null
var _flash_rect: ColorRect = null
var _flash_tween: Tween = null

# 停顿内部状态
var _freeze_timer: SceneTreeTimer = null

# Perlin噪声用于平滑震动
var _noise: FastNoiseLite = null


func _ready() -> void:
	_noise = FastNoiseLite.new()
	_noise.seed = randi()
	_noise.frequency = 8.0
	_zoom_target = zoom


func _process(delta: float) -> void:
	# 震动衰减
	if _shake_strength > 0.0:
		_shake_strength = maxf(_shake_strength - _shake_decay_rate * delta, 0.0)
		var noise_x: float = _noise.get_noise_2d(_shake_noise_offset.x, 0.0)
		var noise_y: float = _noise.get_noise_2d(0.0, _shake_noise_offset.y)
		var rand_x: float = randf_range(-1.0, 1.0)
		var rand_y: float = randf_range(-1.0, 1.0)
		# 混合Perlin噪声和随机值，避免纯随机抖动
		var offset_x: float = (noise_x * 0.6 + rand_x * 0.4) * shake_max_offset.x * _shake_strength
		var offset_y: float = (noise_y * 0.6 + rand_y * 0.4) * shake_max_offset.y * _shake_strength
		offset = Vector2(offset_x, offset_y)
		_shake_noise_offset += Vector2.ONE * delta * 30.0
	else:
		offset = Vector2.ZERO

	# 缩放插值
	if _zoom_active:
		zoom = zoom.lerp(_zoom_target, minf(zoom_speed * delta, 1.0))
		if zoom.distance_squared_to(_zoom_target) < 0.0001:
			zoom = _zoom_target
			_zoom_active = false


## 触发屏幕震动
func shake(strength: float = 1.0, decay: float = -1.0) -> void:
	_shake_strength = clampf(strength, 0.0, 1.0)
	_shake_decay_rate = decay if decay > 0.0 else shake_decay
	_shake_noise_offset = Vector2(randf() * 100.0, randf() * 100.0)


## 平滑缩放到目标zoom值
func zoom_to(target_zoom: Vector2, duration: float = -1.0) -> void:
	_zoom_target = target_zoom
	_zoom_active = true
	if duration > 0.0:
		zoom_speed = 1.0 / duration


## 屏幕闪烁效果
func flash(color: Color = Color.WHITE, duration: float = -1.0) -> void:
	var actual_duration: float = duration if duration > 0.0 else flash_duration
	var actual_color: Color = color if color != Color.WHITE or duration > 0.0 else flash_color

	# 清理之前的闪烁
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	if _flash_layer != null and is_instance_valid(_flash_layer):
		_flash_layer.queue_free()

	# 创建CanvasLayer确保闪烁在最上层
	_flash_layer = CanvasLayer.new()
	_flash_layer.layer = 100
	add_child(_flash_layer)

	# 创建全屏ColorRect
	_flash_rect = ColorRect.new()
	_flash_rect.color = Color(actual_color.r, actual_color.g, actual_color.b, 1.0)
	_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# 设置为全屏覆盖
	_flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash_rect.size = Vector2(10000, 10000)
	_flash_rect.position = Vector2(-5000, -5000)
	_flash_layer.add_child(_flash_rect)

	# Tween淡出动画
	_flash_tween = create_tween()
	_flash_tween.tween_property(_flash_rect, "color:a", 0.0, actual_duration)
	_flash_tween.tween_callback(_on_flash_finished)


## 平滑跟随目标
func follow_target(target: Node2D, smoothing: float = 5.0) -> void:
	position_smoothing_enabled = true
	position_smoothing_speed = smoothing
	if target != null:
		global_position = target.global_position


## 命中停顿效果（hit stop）
## 使用SceneTreeTimer实现，ignore_time_scale=true确保time_scale=0时仍能触发
func screen_freeze(duration: float = 0.05) -> void:
	# 断开旧定时器，防止重复调用时提前解除停顿
	if _freeze_timer != null and _freeze_timer.time_left > 0.0:
		_freeze_timer.timeout.disconnect(_on_freeze_finished)
	Engine.time_scale = 0.0
	_freeze_timer = get_tree().create_timer(duration, true, true, true)
	_freeze_timer.timeout.connect(_on_freeze_finished)


func _on_flash_finished() -> void:
	if _flash_layer != null and is_instance_valid(_flash_layer):
		_flash_layer.queue_free()
		_flash_layer = null
		_flash_rect = null


func _on_freeze_finished() -> void:
	Engine.time_scale = 1.0
