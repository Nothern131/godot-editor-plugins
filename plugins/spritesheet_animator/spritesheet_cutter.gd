@tool
class_name SpritesheetCutter
extends RefCounted


## 从Texture2D中按网格切割，返回AtlasTexture数组
static func cut_spritesheet(
	texture: Texture2D,
	cols: int,
	rows: int,
	frame_w: int,
	frame_h: int,
	separation: int
) -> Array[AtlasTexture]:
	var result: Array[AtlasTexture] = []

	if texture == null:
		push_error("SpritesheetCutter: texture 为空")
		return result

	if cols <= 0 or rows <= 0:
		push_error("SpritesheetCutter: cols 和 rows 必须大于 0")
		return result

	if frame_w <= 0 or frame_h <= 0:
		push_error("SpritesheetCutter: frame_w 和 frame_h 必须大于 0")
		return result

	if separation < 0:
		separation = 0

	var img_width: int = texture.get_width()
	var img_height: int = texture.get_height()

	# 检查图片尺寸是否足够容纳所有帧
	var required_width: int = cols * frame_w + (cols - 1) * separation
	var required_height: int = rows * frame_h + (rows - 1) * separation
	if required_width > img_width or required_height > img_height:
		push_warning(
			"SpritesheetCutter: 图片尺寸(%d×%d)不足以容纳 %d×%d 帧(需要%dx%d)" %
			[img_width, img_height, cols, rows, required_width, required_height]
		)

	for row: int in range(rows):
		for col: int in range(cols):
			var atlas_tex := AtlasTexture.new()
			atlas_tex.atlas = texture
			var x: int = col * (frame_w + separation)
			var y: int = row * (frame_h + separation)
			atlas_tex.region = Rect2(x, y, frame_w, frame_h)
			result.append(atlas_tex)

	return result


## 创建AnimatedSprite2D节点，包含指定动画
static func create_animated_sprite(
	textures: Array[AtlasTexture],
	anim_name: String,
	fps: float,
	loop: bool
) -> AnimatedSprite2D:
	if textures.is_empty():
		push_error("SpritesheetCutter: textures 数组为空")
		return null

	if anim_name.is_empty():
		anim_name = "idle"

	if fps <= 0.0:
		fps = 8.0

	var sprite := AnimatedSprite2D.new()
	var frames := SpriteFrames.new()

	# 添加默认动画 "default"
	frames.add_animation("default")
	frames.set_animation_speed("default", fps)
	frames.set_animation_loop("default", loop)
	for tex: AtlasTexture in textures:
		frames.add_frame("default", tex)

	# 添加用户指定的动画（如果与 default 不同）
	if anim_name != "default":
		frames.add_animation(anim_name)
		frames.set_animation_speed(anim_name, fps)
		frames.set_animation_loop(anim_name, loop)
		for tex: AtlasTexture in textures:
			frames.add_frame(anim_name, tex)

	sprite.sprite_frames = frames
	sprite.animation = anim_name

	return sprite


## 创建角色场景（CharacterBody2D + AnimatedSprite2D + CollisionShape2D + Camera2D）
static func create_character_scene(
	animated_sprite: AnimatedSprite2D,
	scene_name: String
) -> PackedScene:
	if animated_sprite == null:
		push_error("SpritesheetCutter: animated_sprite 为空")
		return null

	if scene_name.is_empty():
		scene_name = "Character"

	var root := CharacterBody2D.new()
	root.name = scene_name

	animated_sprite.name = "AnimatedSprite2D"
	root.add_child(animated_sprite)
	animated_sprite.owner = root

	# 获取帧尺寸用于碰撞体
	var frame_size := Vector2(16, 16)
	if animated_sprite.sprite_frames != null:
		var anim_names: PackedStringArray = animated_sprite.sprite_frames.get_animation_names()
		if anim_names.size() > 0:
			var first_frame: Texture2D = animated_sprite.sprite_frames.get_frame_texture(anim_names[0], 0)
			if first_frame != null:
				frame_size = first_frame.get_size()

	# 碰撞形状（帧尺寸的一半）
	var collision := CollisionShape2D.new()
	collision.name = "CollisionShape2D"
	var shape := RectangleShape2D.new()
	shape.size = frame_size * 0.5
	collision.shape = shape
	collision.position = Vector2(0, -shape.size.y * 0.5)
	root.add_child(collision)
	collision.owner = root

	# 摄像机
	var camera := Camera2D.new()
	camera.name = "Camera2D"
	camera.smoothing_enabled = true
	root.add_child(camera)
	camera.owner = root

	# 临时加入场景树以使PackedScene.pack()正确工作
	# 不在场景树中的节点pack后子节点会丢失
	var temp_parent := Node.new()
	temp_parent.add_child(root)

	var scene := PackedScene.new()
	var err: int = scene.pack(root)

	# 清理临时父节点（不在场景树中，用free()而非queue_free()）
	temp_parent.remove_child(root)
	temp_parent.free()

	if err != OK:
		push_error("SpritesheetCutter: 打包场景失败，错误码: %d" % err)
		root.queue_free()
		return null

	return scene
