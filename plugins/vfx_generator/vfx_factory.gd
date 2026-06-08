@tool
class_name VFXFactory
extends RefCounted
## 特效工厂 - 创建各种2D实时战斗特效

## 创建特效场景
static func create_effect_scene(effect_type: String, effect_name: String) -> Node2D:
	var root = Node2D.new()
	root.name = effect_name
	_build_effect(root, effect_type)
	return root

## 创建特效节点（添加到现有场景）
static func create_effect_node(effect_type: String, effect_name: String) -> Node2D:
	var node = Node2D.new()
	node.name = effect_name
	_build_effect(node, effect_type)
	return node

## 构建特效
static func _build_effect(parent: Node2D, effect_type: String) -> void:
	match effect_type:
		"slash": _build_slash(parent)
		"stab": _build_stab(parent)
		"heavy": _build_heavy(parent)
		"fireball": _build_fireball(parent)
		"ice_arrow": _build_ice_arrow(parent)
		"lightning": _build_lightning(parent)
		"heal": _build_heal(parent)
		"poison": _build_poison(parent)
		"damage_num": _build_damage_num(parent)
		"crit_num": _build_crit_num(parent)
		"block": _build_block(parent)
		"dodge": _build_dodge(parent)
		"death": _build_death(parent)
		"levelup": _build_levelup(parent)
		"explosion": _build_explosion(parent)
		"smoke": _build_smoke(parent)
		"blood": _build_blood(parent)
		"sword_wave": _build_sword_wave(parent)
		_: _build_explosion(parent)

## 创建白色圆形纹理（16x16，带抗锯齿边缘）
static func _make_circle_texture() -> ImageTexture:
	var img = Image.create(16, 16, false, Image.FORMAT_RGBA8)
	var center := Vector2(8.0, 8.0)
	var radius := 7.0
	for y in range(16):
		for x in range(16):
			var dist := Vector2(x, y).distance_to(center)
			if dist <= radius:
				var alpha := 1.0 - smoothstep(radius - 1.5, radius, dist)
				img.set_pixel(x, y, Color(1.0, 1.0, 1.0, alpha))
			else:
				img.set_pixel(x, y, Color(0.0, 0.0, 0.0, 0.0))
	var tex := ImageTexture.create_from_image(img)
	return tex

## 创建GPUParticles2D的辅助函数
static func _make_particles(name: String, amount: int, lifetime: float,
		direction: Vector2, spread: float, speed_min: float, speed_max: float,
		scale_min: float, scale_max: float, color: Color,
		gravity: Vector2 = Vector2.ZERO, explosiveness: float = 0.0,
		one_shot: bool = true, local_coords: bool = false) -> GPUParticles2D:
	var particles = GPUParticles2D.new()
	particles.name = name
	particles.amount = amount
	particles.lifetime = lifetime
	particles.one_shot = one_shot
	particles.explosiveness = explosiveness
	particles.local_coords = local_coords

	# 纹理 - 白色圆形
	particles.texture = _make_circle_texture()

	# ProcessMaterial
	var mat = ParticleProcessMaterial.new()
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_POINT
	mat.direction = Vector3(direction.x, direction.y, 0.0)
	mat.spread = spread
	mat.gravity = Vector3(gravity.x, gravity.y, 0.0)

	# 初始速度
	mat.initial_velocity_min = speed_min
	mat.initial_velocity_max = speed_max

	# 缩放
	mat.scale_min = scale_min
	mat.scale_max = scale_max

	# 缩放曲线 - 粒子从大到小渐变消失
	var scale_curve := Curve.new()
	scale_curve.add_point(Vector2(0.0, 1.0))
	scale_curve.add_point(Vector2(1.0, 0.0))
	var curve_tex := CurveTexture.new()
	curve_tex.curve = scale_curve
	mat.scale_curve = curve_tex

	# 颜色
	mat.color = color

	particles.process_material = mat

	return particles

## === 近战特效 ===

static func _build_slash(parent: Node2D) -> void:
	# 弧线斩击轨迹
	var arc = _make_particles("SlashTrail", 30, 0.3,
		Vector2(1, 0), 60.0, 80.0, 200.0,
		2.0, 5.0, Color(1.0, 0.9, 0.5, 0.8),
		Vector2.ZERO, 0.8)
	parent.add_child(arc)

	# 火花
	var sparks = _make_particles("Sparks", 15, 0.2,
		Vector2(1, -0.5), 45.0, 50.0, 150.0,
		1.0, 2.0, Color(1.0, 0.7, 0.2),
		Vector2(0, 50), 0.9)
	parent.add_child(sparks)

	# 闪光
	var flash = ColorRect.new()
	flash.name = "Flash"
	flash.size = Vector2(40, 8)
	flash.color = Color(1, 1, 0.8, 0.9)
	flash.position = Vector2(-20, -4)
	parent.add_child(flash)

static func _build_stab(parent: Node2D) -> void:
	var trail = _make_particles("StabTrail", 20, 0.15,
		Vector2(1, 0), 10.0, 150.0, 300.0,
		1.0, 3.0, Color(0.9, 0.95, 1.0, 0.9),
		Vector2.ZERO, 0.95)
	parent.add_child(trail)

	var impact = _make_particles("ImpactSparks", 10, 0.1,
		Vector2(1, 0), 180.0, 30.0, 100.0,
		1.0, 2.0, Color(1.0, 1.0, 0.8),
		Vector2.ZERO, 1.0)
	impact.position = Vector2(20, 0)
	parent.add_child(impact)

static func _build_heavy(parent: Node2D) -> void:
	# 冲击波
	var shockwave = _make_particles("Shockwave", 25, 0.4,
		Vector2(0, -1), 180.0, 40.0, 120.0,
		3.0, 6.0, Color(1.0, 0.8, 0.3, 0.6),
		Vector2.ZERO, 0.7)
	parent.add_child(shockwave)

	# 地面碎片
	var debris = _make_particles("Debris", 12, 0.5,
		Vector2(0, -1), 45.0, 60.0, 150.0,
		2.0, 4.0, Color(0.6, 0.5, 0.3),
		Vector2(0, 200), 0.5)
	parent.add_child(debris)

## === 远程特效 ===

static func _build_fireball(parent: Node2D) -> void:
	# 火焰核心
	var core = _make_particles("FireCore", 40, 0.5,
		Vector2(1, 0), 15.0, 10.0, 30.0,
		3.0, 6.0, Color(1.0, 0.5, 0.1, 0.9),
		Vector2.ZERO, 0.3, true)
	parent.add_child(core)

	# 拖尾
	var trail = _make_particles("FireTrail", 30, 0.8,
		Vector2(-1, 0), 30.0, 5.0, 20.0,
		2.0, 5.0, Color(1.0, 0.3, 0.0, 0.6),
		Vector2(0, -20), 0.1, true)
	parent.add_child(trail)

	# 烟雾
	var smoke = _make_particles("Smoke", 10, 1.0,
		Vector2(0, -1), 20.0, 5.0, 15.0,
		4.0, 8.0, Color(0.3, 0.3, 0.3, 0.3),
		Vector2(0, -30), 0.0, true)
	parent.add_child(smoke)

static func _build_ice_arrow(parent: Node2D) -> void:
	var core = _make_particles("IceCore", 30, 0.4,
		Vector2(1, 0), 10.0, 80.0, 150.0,
		2.0, 4.0, Color(0.5, 0.8, 1.0, 0.9),
		Vector2.ZERO, 0.5, true)
	parent.add_child(core)

	var shards = _make_particles("IceShards", 15, 0.6,
		Vector2(-1, 0), 40.0, 10.0, 40.0,
		1.0, 3.0, Color(0.7, 0.9, 1.0, 0.7),
		Vector2(0, 20), 0.2, true)
	parent.add_child(shards)

static func _build_lightning(parent: Node2D) -> void:
	var bolt = _make_particles("LightningBolt", 20, 0.15,
		Vector2(0, 1), 10.0, 200.0, 400.0,
		1.0, 3.0, Color(0.7, 0.8, 1.0, 0.95),
		Vector2.ZERO, 0.95)
	parent.add_child(bolt)

	var glow = _make_particles("Glow", 8, 0.2,
		Vector2(0, 0), 180.0, 5.0, 20.0,
		5.0, 10.0, Color(0.5, 0.6, 1.0, 0.4),
		Vector2.ZERO, 0.8)
	parent.add_child(glow)

static func _build_sword_wave(parent: Node2D) -> void:
	var wave = _make_particles("WaveTrail", 25, 0.5,
		Vector2(1, 0), 8.0, 100.0, 200.0,
		2.0, 5.0, Color(0.8, 0.9, 1.0, 0.7),
		Vector2.ZERO, 0.4, true)
	parent.add_child(wave)

	var edge = _make_particles("EdgeGlow", 10, 0.3,
		Vector2(1, 0), 5.0, 80.0, 160.0,
		1.0, 2.0, Color(1.0, 1.0, 1.0, 0.9),
		Vector2.ZERO, 0.6, true)
	parent.add_child(edge)

## === 状态特效 ===

static func _build_heal(parent: Node2D) -> void:
	var particles = _make_particles("HealParticles", 30, 1.5,
		Vector2(0, -1), 30.0, 10.0, 30.0,
		2.0, 4.0, Color(0.3, 1.0, 0.3, 0.7),
		Vector2(0, -20), 0.1, true)
	parent.add_child(particles)

	var glow = _make_particles("HealGlow", 5, 1.0,
		Vector2(0, -1), 10.0, 3.0, 8.0,
		8.0, 15.0, Color(0.2, 0.8, 0.2, 0.2),
		Vector2(0, -10), 0.0, true)
	parent.add_child(glow)

static func _build_poison(parent: Node2D) -> void:
	var bubbles = _make_particles("PoisonBubbles", 15, 2.0,
		Vector2(0, -1), 20.0, 5.0, 15.0,
		2.0, 5.0, Color(0.5, 0.0, 0.8, 0.6),
		Vector2(0, -15), 0.1, true)
	parent.add_child(bubbles)

	var drip = _make_particles("PoisonDrip", 8, 1.5,
		Vector2(0, 1), 15.0, 10.0, 25.0,
		1.0, 2.0, Color(0.3, 0.0, 0.5, 0.5),
		Vector2(0, 30), 0.3, true)
	parent.add_child(drip)

## === 数字特效 ===

static func _build_damage_num(parent: Node2D) -> void:
	var label = Label.new()
	label.name = "DamageNumber"
	label.text = "-999"
	label.add_theme_font_size_override("font_size", 20)
	label.add_theme_color_override("font_color", Color(1, 0.3, 0.2))
	label.outline_size = 2
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	label.position = Vector2(-20, -30)
	parent.add_child(label)

	# 上升粒子
	var particles = _make_particles("NumParticles", 5, 0.5,
		Vector2(0, -1), 30.0, 10.0, 30.0,
		1.0, 2.0, Color(1.0, 0.5, 0.3, 0.5),
		Vector2(0, -20), 0.3)
	parent.add_child(particles)

static func _build_crit_num(parent: Node2D) -> void:
	var label = Label.new()
	label.name = "CritNumber"
	label.text = "CRIT! -9999"
	label.add_theme_font_size_override("font_size", 28)
	label.add_theme_color_override("font_color", Color(1, 0.8, 0.0))
	label.outline_size = 3
	label.add_theme_color_override("font_outline_color", Color(0.5, 0.0, 0.0))
	label.position = Vector2(-40, -40)
	parent.add_child(label)

	# 爆炸粒子
	var particles = _make_particles("CritBurst", 20, 0.3,
		Vector2(0, 0), 180.0, 50.0, 150.0,
		2.0, 4.0, Color(1.0, 0.8, 0.2, 0.7),
		Vector2.ZERO, 0.9)
	parent.add_child(particles)

## === 战斗反馈 ===

static func _build_block(parent: Node2D) -> void:
	var sparks = _make_particles("BlockSparks", 20, 0.2,
		Vector2(-1, 0), 45.0, 50.0, 150.0,
		1.0, 3.0, Color(0.8, 0.9, 1.0, 0.9),
		Vector2.ZERO, 0.9)
	parent.add_child(sparks)

	var shield = _make_particles("ShieldFlash", 8, 0.15,
		Vector2(0, 0), 180.0, 5.0, 15.0,
		8.0, 15.0, Color(0.5, 0.7, 1.0, 0.4),
		Vector2.ZERO, 0.8)
	parent.add_child(shield)

static func _build_dodge(parent: Node2D) -> void:
	var afterimage = _make_particles("DodgeAfterimage", 5, 0.4,
		Vector2(-1, 0), 10.0, 5.0, 15.0,
		5.0, 10.0, Color(0.7, 0.7, 0.9, 0.3),
		Vector2.ZERO, 0.5)
	parent.add_child(afterimage)

	var speed_lines = _make_particles("SpeedLines", 10, 0.2,
		Vector2(-1, 0), 5.0, 80.0, 200.0,
		1.0, 3.0, Color(0.9, 0.9, 1.0, 0.5),
		Vector2.ZERO, 0.8)
	parent.add_child(speed_lines)

static func _build_death(parent: Node2D) -> void:
	var dissolve = _make_particles("DeathDissolve", 40, 1.5,
		Vector2(0, -1), 30.0, 10.0, 40.0,
		2.0, 5.0, Color(0.5, 0.5, 0.5, 0.6),
		Vector2(0, -15), 0.1)
	parent.add_child(dissolve)

	var soul = _make_particles("SoulRise", 8, 2.0,
		Vector2(0, -1), 10.0, 15.0, 30.0,
		3.0, 6.0, Color(0.8, 0.9, 1.0, 0.4),
		Vector2(0, -20), 0.0)
	parent.add_child(soul)

static func _build_levelup(parent: Node2D) -> void:
	var pillar = _make_particles("LevelPillar", 50, 2.0,
		Vector2(0, -1), 15.0, 30.0, 80.0,
		2.0, 5.0, Color(1.0, 0.9, 0.3, 0.8),
		Vector2(0, -30), 0.1)
	parent.add_child(pillar)

	var ring = _make_particles("LevelRing", 30, 1.0,
		Vector2(0, -1), 180.0, 20.0, 60.0,
		3.0, 6.0, Color(1.0, 0.8, 0.2, 0.5),
		Vector2(0, -10), 0.5)
	parent.add_child(ring)

## === 通用特效 ===

static func _build_explosion(parent: Node2D) -> void:
	var fire = _make_particles("ExplosionFire", 40, 0.5,
		Vector2(0, -1), 180.0, 50.0, 200.0,
		3.0, 8.0, Color(1.0, 0.5, 0.1, 0.9),
		Vector2(0, -50), 0.8)
	parent.add_child(fire)

	var smoke = _make_particles("ExplosionSmoke", 20, 1.0,
		Vector2(0, -1), 30.0, 10.0, 40.0,
		5.0, 10.0, Color(0.3, 0.3, 0.3, 0.4),
		Vector2(0, -30), 0.2)
	parent.add_child(smoke)

	var flash = _make_particles("ExplosionFlash", 5, 0.1,
		Vector2(0, 0), 180.0, 5.0, 10.0,
		15.0, 25.0, Color(1.0, 1.0, 0.8, 0.8),
		Vector2.ZERO, 1.0)
	parent.add_child(flash)

static func _build_smoke(parent: Node2D) -> void:
	var particles = _make_particles("SmokeClouds", 25, 2.0,
		Vector2(0, -1), 30.0, 10.0, 30.0,
		5.0, 12.0, Color(0.4, 0.4, 0.4, 0.5),
		Vector2(0, -15), 0.1)
	parent.add_child(particles)

static func _build_blood(parent: Node2D) -> void:
	var splatter = _make_particles("BloodSplatter", 20, 0.4,
		Vector2(1, -0.5), 60.0, 40.0, 120.0,
		1.0, 3.0, Color(0.8, 0.0, 0.0, 0.9),
		Vector2(0, 80), 0.7)
	parent.add_child(splatter)

	var drip = _make_particles("BloodDrip", 8, 1.0,
		Vector2(0, 1), 15.0, 5.0, 15.0,
		1.0, 2.0, Color(0.6, 0.0, 0.0, 0.7),
		Vector2(0, 50), 0.3)
	parent.add_child(drip)
