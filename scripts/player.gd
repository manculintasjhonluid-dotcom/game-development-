extends CharacterBody2D

const InputSetup = preload("res://scripts/input_setup.gd")
const Fx = preload("res://scripts/fx.gd")
const Sfx = preload("res://scripts/sfx.gd")

signal health_changed(current: int, maximum: int)
signal died

@export var walk_speed := 170.0
@export var run_speed := 290.0
@export var jump_velocity := -560.0
@export var max_health := 100
@export var light_damage := 10
@export var light_finisher_damage := 16
@export var heavy_damage := 30
## Frames (of each attack animation) where the hammer can hurt.
@export var light_hit_frames := Vector2i(3, 4)
@export var heavy_hit_frames := Vector2i(11, 14)
@export var dash_speed := 720.0
@export var dash_time := 0.18
@export var dash_cooldown := 0.8
@export var knockback := 260.0

var health := 0
var facing := 1
var attacking := false
var attack_kind := ""          # "light" or "heavy"
var combo := 0                 # which quick swing we're on (1-3)
var combo_queued := false
var landing := false
var dead := false
var invulnerable := false
var dashing := false
var dash_left := 0.0
var dash_cd_left := 0.0
var ghost_timer := 0.0
var stun := 0.0
var hit_list: Array = []
var gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity")

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var hitbox: Area2D = $Hitbox
@onready var hitbox_shape: CollisionShape2D = $Hitbox/CollisionShape2D


func _ready() -> void:
	InputSetup.ensure_actions()
	add_to_group("player")
	health = max_health
	hitbox_shape.shape = hitbox_shape.shape.duplicate()
	hitbox.monitoring = false
	hitbox.body_entered.connect(_on_hitbox_body_entered)
	hitbox.area_entered.connect(_on_hitbox_area_entered)
	sprite.animation_finished.connect(_on_animation_finished)
	sprite.frame_changed.connect(_on_frame_changed)
	sprite.play("idle")
	health_changed.emit(health, max_health)


func dash_ratio() -> float:
	return 1.0 - clampf(dash_cd_left / dash_cooldown, 0.0, 1.0)


func _physics_process(delta: float) -> void:
	if not is_on_floor() and not dashing:
		velocity.y += gravity * delta
	if dash_cd_left > 0.0:
		dash_cd_left -= delta

	if dead:
		velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
		move_and_slide()
		return

	if stun > 0.0:
		stun -= delta
		velocity.x = move_toward(velocity.x, 0.0, 700.0 * delta)
		move_and_slide()
		return

	var dir := Input.get_axis("move_left", "move_right")

	if dashing:
		dash_left -= delta
		ghost_timer -= delta
		if ghost_timer <= 0.0:
			ghost_timer = 0.035
			_spawn_ghost()
		velocity = Vector2(facing * dash_speed, 0.0)
		move_and_slide()
		if dash_left <= 0.0:
			_end_dash()
		return

	if Input.is_action_just_pressed("dash") and dash_cd_left <= 0.0:
		_start_dash(dir)
		return

	var running := Input.is_action_pressed("run")

	if attacking:
		velocity.x = move_toward(velocity.x, 0.0, 1500.0 * delta)
		if attack_kind == "light" and Input.is_action_just_pressed("attack_light") and sprite.frame >= 2:
			combo_queued = true
	else:
		velocity.x = dir * (run_speed if running else walk_speed)
		if dir != 0.0:
			facing = 1 if dir > 0.0 else -1
			sprite.flip_h = facing < 0
		if Input.is_action_just_pressed("jump") and is_on_floor():
			velocity.y = jump_velocity
			landing = false
			Sfx.play_on(get_tree(), "jump")
		if is_on_floor():
			if Input.is_action_just_pressed("attack_light"):
				_start_light(1)
			elif Input.is_action_just_pressed("attack_heavy"):
				_start_heavy()

	var was_on_floor := is_on_floor()
	move_and_slide()
	if not was_on_floor and is_on_floor() and not attacking:
		landing = true
		sprite.play("land")
	if not attacking:
		_update_animation(dir, running)


func _update_animation(dir: float, running: bool) -> void:
	if not is_on_floor():
		landing = false
		if velocity.y < 0.0:
			if sprite.animation != &"jump":
				sprite.play("jump")
		elif sprite.animation != &"fall":
			sprite.play("fall")
		return
	if landing:
		if dir == 0.0:
			return
		landing = false
	if dir != 0.0:
		var anim := "run" if running else "walk"
		if sprite.animation != StringName(anim):
			sprite.play(anim)
	elif sprite.animation != &"idle":
		sprite.play("idle")


# ---------- attacks ----------

func _set_hitbox(size: Vector2, reach: float) -> void:
	(hitbox_shape.shape as RectangleShape2D).size = size
	hitbox.position.x = reach * facing


func _start_light(step: int) -> void:
	attacking = true
	attack_kind = "light"
	combo = step
	combo_queued = false
	landing = false
	hit_list.clear()
	_set_hitbox(Vector2(125, 90), 75.0)
	velocity.x = facing * 260.0
	sprite.speed_scale = 1.0 + 0.12 * float(step - 1)
	sprite.play("light")
	Sfx.play_on(get_tree(), "swing")


func _start_heavy() -> void:
	attacking = true
	attack_kind = "heavy"
	combo = 0
	landing = false
	hit_list.clear()
	_set_hitbox(Vector2(150, 110), 90.0)
	sprite.speed_scale = 1.0
	sprite.play("heavy")
	Sfx.play_on(get_tree(), "swing")


func _end_attack() -> void:
	attacking = false
	attack_kind = ""
	combo = 0
	combo_queued = false
	sprite.speed_scale = 1.0
	hitbox.set_deferred("monitoring", false)


func _on_frame_changed() -> void:
	if sprite.animation == &"light":
		var f := sprite.frame
		hitbox.set_deferred("monitoring", f >= light_hit_frames.x and f <= light_hit_frames.y)
		if f == light_hit_frames.x and combo >= 3:
			Fx.shake(get_tree(), 4.0, 0.15)
	elif sprite.animation == &"heavy":
		var f := sprite.frame
		if f == heavy_hit_frames.x:
			Sfx.play_on(get_tree(), "slam")
			Fx.shake(get_tree(), 8.0, 0.3)
		hitbox.set_deferred("monitoring", f >= heavy_hit_frames.x and f <= heavy_hit_frames.y)


func _on_animation_finished() -> void:
	if sprite.animation == &"light":
		if combo_queued and combo < 3 and not dead:
			var d := Input.get_axis("move_left", "move_right")
			if d != 0.0:
				facing = 1 if d > 0.0 else -1
				sprite.flip_h = facing < 0
			_start_light(combo + 1)
		else:
			_end_attack()
	elif sprite.animation == &"heavy":
		_end_attack()
	elif sprite.animation == &"land":
		landing = false


func _on_hitbox_body_entered(body: Node) -> void:
	if not (body.is_in_group("villain") and body.has_method("take_damage")) or hit_list.has(body):
		return
	hit_list.append(body)
	if attack_kind == "heavy":
		body.take_damage(heavy_damage, global_position.x)
		Fx.hitstop(get_tree(), 0.07)
		Fx.shake(get_tree(), 5.0, 0.15)
	else:
		body.take_damage(light_finisher_damage if combo >= 3 else light_damage, global_position.x)
		Fx.hitstop(get_tree(), 0.05 if combo >= 3 else 0.035)
		Fx.shake(get_tree(), 3.0, 0.1)


func _on_hitbox_area_entered(area: Area2D) -> void:
	if area.has_method("destroy"):
		area.destroy()
		Fx.hitstop(get_tree(), 0.03)


# ---------- dash ----------

func _start_dash(dir: float) -> void:
	if attacking:
		_end_attack()
	dashing = true
	dash_left = dash_time
	dash_cd_left = dash_cooldown
	ghost_timer = 0.0
	landing = false
	if dir != 0.0:
		facing = 1 if dir > 0.0 else -1
		sprite.flip_h = facing < 0
	sprite.speed_scale = 1.8
	sprite.play("run")
	sprite.self_modulate = Color(0.7, 0.95, 1.0, 0.8)
	Sfx.play_on(get_tree(), "dash")


func _end_dash() -> void:
	dashing = false
	velocity.x *= 0.3
	sprite.speed_scale = 1.0
	sprite.self_modulate = Color.WHITE


func _spawn_ghost() -> void:
	var tex := sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	if tex == null:
		return
	var g := Sprite2D.new()
	g.texture = tex
	g.flip_h = sprite.flip_h
	g.scale = sprite.scale
	g.offset = sprite.offset
	g.modulate = Color(0.55, 0.9, 1.0, 0.55)
	g.z_index = -1
	get_parent().add_child(g)
	g.global_position = global_position
	var tw := g.create_tween()
	tw.tween_property(g, "modulate:a", 0.0, 0.25)
	tw.tween_callback(g.queue_free)


# ---------- damage ----------

## from_x: x position of whatever hit us, used for knockback. Leave NAN for no knockback (e.g. puddles).
func take_damage(amount: int, from_x: float = NAN) -> void:
	if dead or invulnerable or dashing:
		return
	health = maxi(health - amount, 0)
	health_changed.emit(health, max_health)
	Sfx.play_on(get_tree(), "hurt")
	Fx.number(get_parent(), global_position + Vector2(0.0, -140.0), str(amount), Color(1.0, 0.35, 0.35))
	Fx.shake(get_tree(), 6.0, 0.25)
	Fx.hitstop(get_tree(), 0.05)
	if health == 0:
		_die()
		return
	if not is_nan(from_x):
		velocity.x = signf(global_position.x - from_x) * knockback
		velocity.y = -180.0
		stun = 0.18
		if attacking and attack_kind == "light":
			_end_attack()   # quick swings get interrupted, the heavy slam has super armor
	invulnerable = true
	var tw := create_tween()
	for i in 4:
		tw.tween_property(sprite, "modulate:a", 0.35, 0.1)
		tw.tween_property(sprite, "modulate:a", 1.0, 0.1)
	tw.finished.connect(_end_invulnerable)


func _end_invulnerable() -> void:
	invulnerable = false
	sprite.modulate.a = 1.0


func heal(amount: int) -> void:
	if dead:
		return
	health = mini(health + amount, max_health)
	health_changed.emit(health, max_health)


func _die() -> void:
	dead = true
	attacking = false
	dashing = false
	hitbox.set_deferred("monitoring", false)
	sprite.speed_scale = 1.0
	sprite.self_modulate = Color.WHITE
	sprite.modulate.a = 1.0
	sprite.play("death")
	died.emit()
