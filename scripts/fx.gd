extends RefCounted
# Small "game feel" helpers: screen shake, hit-stop (brief freeze) and floating numbers.
# const Fx = preload("res://scripts/fx.gd")  ->  Fx.shake(get_tree(), 6.0, 0.2)


static func shake(tree: SceneTree, amount: float, seconds: float = 0.2) -> void:
	var cam := tree.get_first_node_in_group("camera")
	if cam != null:
		cam.shake(amount, seconds)


## Freezes the game for a split second so hits feel heavy.
static func hitstop(tree: SceneTree, seconds: float = 0.06) -> void:
	if Engine.time_scale < 1.0:
		return
	Engine.time_scale = 0.05
	# 4th argument = ignore_time_scale, so this timer still counts real time
	tree.create_timer(seconds, true, false, true).timeout.connect(func(): Engine.time_scale = 1.0)


## Floating text (damage numbers etc.) that rises and fades.
static func number(parent: Node, pos: Vector2, text: String, color: Color = Color.WHITE, font_size: int = 28) -> void:
	var l := Label.new()
	l.text = text
	l.z_index = 90
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	parent.add_child(l)
	l.global_position = pos
	var tw := l.create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "position:y", l.position.y - 50.0, 0.7)
	tw.tween_property(l, "modulate:a", 0.0, 0.7).set_delay(0.25)
	tw.chain().tween_callback(l.queue_free)


## A round puff of coloured particles (villain death, orb bursts...).
static func puff(parent: Node, pos: Vector2, color: Color = Color(0.7, 0.3, 1.0), strength: float = 1.0) -> void:
	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	grad.offsets = PackedFloat32Array([0.0, 1.0])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.width = 32
	tex.height = 32
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.7), Color(1, 1, 1, 0)])
	fade.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	# big soft cloud + smaller bright sparks
	for layer in 2:
		var p := CPUParticles2D.new()
		p.z_index = 80
		p.texture = tex
		p.one_shot = true
		p.explosiveness = 1.0
		p.direction = Vector2(0, -1)
		p.spread = 180.0
		p.gravity = Vector2(0, 200)
		p.color_ramp = fade
		if layer == 0:
			p.amount = int(30.0 * strength)
			p.lifetime = 0.9
			p.initial_velocity_min = 60.0 * strength
			p.initial_velocity_max = 220.0 * strength
			p.damping_min = 50.0
			p.damping_max = 110.0
			p.scale_amount_min = 0.9 * strength
			p.scale_amount_max = 1.9 * strength
			p.color = color
		else:
			p.amount = int(16.0 * strength)
			p.lifetime = 0.6
			p.initial_velocity_min = 140.0 * strength
			p.initial_velocity_max = 340.0 * strength
			p.scale_amount_min = 0.25 * strength
			p.scale_amount_max = 0.55 * strength
			p.color = color.lightened(0.55)
		parent.add_child(p)
		p.global_position = pos
		p.emitting = true
		p.get_tree().create_timer(p.lifetime + 0.4).timeout.connect(p.queue_free)
