extends CharacterBody2D
# One script for every villain type (normal, fast, brute, boss) - the scene sets the numbers.
# The villain's art faces LEFT, so flip_h is true when it should face right.

const Fx = preload("res://scripts/fx.gd")
const Sfx = preload("res://scripts/sfx.gd")

signal health_changed(current: int, maximum: int)
signal died(villain: Node)
## Emitted when an attack begins: "roll", "orb" or "slime" (used for the Healer's live tips).
signal action_started(action: String)

enum State { CHASE, ROLL, THROW, SPIT, CELEBRATE, DEAD }

@export var puddle_scene: PackedScene
@export var orb_scene: PackedScene
@export var max_health := 120
@export var run_speed := 130.0
@export var roll_speed := 520.0
@export var roll_duration := 0.6
@export var contact_damage := 5
@export var roll_damage := 18
@export var orb_damage := 12
@export var orb_speed := 360.0
@export var action_interval := 2.2
@export var stop_distance := 90.0
## Attacks this villain can use: "roll", "orb" (1 orb), "orb_volley" (3 orbs), "slime" (3 puddles).
@export var actions: PackedStringArray = ["roll", "orb"]
## Where the orb leaves the villain's left hand (pixels from its feet, when facing left).
@export var hand_offset := Vector2(-48.0, -57.0)
@export var is_boss := false
@export var puff_color := Color(0.7, 0.3, 1.0)
@export var bar_width := 78.0
@export var arena_min_x := 60.0
@export var arena_max_x := 1092.0

var health := 0
var state: State = State.CHASE
var player: Node2D
var action_timer := 1.5
var stagger := 0.0
var roll_dir := -1.0
var roll_time := 0.0
var thrown := false
var puddles_done := false
var orbs_to_throw := 1
var puddles_to_spit := 3
var last_action := ""
var enraged := false
var gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity")

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var hurt_zone: Area2D = $HurtZone
@onready var health_bar: Node2D = $HealthBar
@onready var bar_fill: ColorRect = $HealthBar/Fill


func _ready() -> void:
	health = max_health
	add_to_group("villain")
	player = get_tree().get_first_node_in_group("player")
	sprite.frame_changed.connect(_on_frame_changed)
	sprite.animation_finished.connect(_on_animation_finished)
	sprite.play("idle")
	_update_bar()


func _update_bar() -> void:
	bar_fill.size.x = bar_width * float(health) / float(max_health)


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y += gravity * delta
	match state:
		State.CHASE:
			_chase(delta)
		State.ROLL:
			_roll(delta)
		_:
			velocity.x = move_toward(velocity.x, 0.0, 1200.0 * delta)
	move_and_slide()
	_check_contact()


func _chase(delta: float) -> void:
	if stagger > 0.0:
		stagger -= delta
		velocity.x = move_toward(velocity.x, 0.0, 800.0 * delta)
		_play("idle")
		return
	if player == null or not is_instance_valid(player):
		velocity.x = 0.0
		_play("idle")
		return
	var dx: float = player.global_position.x - global_position.x
	_face(dx)
	if absf(dx) > stop_distance:
		velocity.x = signf(dx) * run_speed
		_play("run")
	else:
		velocity.x = 0.0
		_play("idle")
	action_timer -= delta
	if action_timer <= 0.0:
		action_timer = action_interval + randf_range(0.0, 1.0)
		_pick_action(dx)


func _face(dx: float) -> void:
	if dx != 0.0:
		sprite.flip_h = dx > 0.0


func _play(anim: String) -> void:
	if sprite.animation != StringName(anim) or not sprite.is_playing():
		sprite.play(anim)


# ---------- choosing an attack ----------

func _pick_action(dx: float) -> void:
	var choice: String = actions[randi() % actions.size()]
	if choice == last_action and actions.size() > 1:
		choice = actions[randi() % actions.size()]   # one re-roll so it doesn't repeat too often
	last_action = choice
	match choice:
		"orb":
			_start_throw(dx, 1)
		"orb_volley":
			_start_throw(dx, 3)
		"slime":
			_start_spit(dx, 3)
		_:
			_start_roll(dx)


# ---------- roll ----------

func _start_roll(dx: float) -> void:
	state = State.ROLL
	roll_dir = signf(dx) if dx != 0.0 else -1.0
	roll_time = 0.0
	_face(roll_dir)
	sprite.play("roll")
	action_started.emit("roll")
	Sfx.play_on(get_tree(), "roll")


func _roll(delta: float) -> void:
	roll_time += delta
	velocity.x = roll_dir * roll_speed
	if roll_time >= roll_duration or is_on_wall():
		_end_action(0.7)


# ---------- orb throw (the sphere floating by his left hand) ----------

func _start_throw(dx: float, count: int) -> void:
	state = State.THROW
	thrown = false
	orbs_to_throw = count
	_face(dx)
	sprite.play("throw")
	action_started.emit("orb")


func _throw_orbs() -> void:
	thrown = true
	if orb_scene == null or player == null or not is_instance_valid(player):
		return
	var side := hand_offset.x if not sprite.flip_h else -hand_offset.x
	var start := global_position + Vector2(side, hand_offset.y)
	var target: Vector2 = player.global_position + Vector2(0.0, -55.0)
	var aim := (target - start).normalized()
	var angles: Array[float] = [0.0]
	if orbs_to_throw >= 3:
		angles = [-0.24, 0.0, 0.24]
	for a in angles:
		var orb = orb_scene.instantiate()
		orb.position = start
		orb.velocity = aim.rotated(a) * orb_speed
		orb.damage = orb_damage
		get_parent().add_child.call_deferred(orb)
	Sfx.play_on(get_tree(), "spit")


# ---------- slime spit (3 puddles around the player) ----------

func _start_spit(dx: float, count: int) -> void:
	state = State.SPIT
	puddles_done = false
	puddles_to_spit = count
	_face(dx)
	sprite.play("attack")
	action_started.emit("slime")
	Sfx.play_on(get_tree(), "spit")


func _spawn_puddles() -> void:
	puddles_done = true
	if puddle_scene == null or player == null or not is_instance_valid(player):
		return
	var offsets: Array[float] = [0.0]
	if puddles_to_spit >= 3:
		offsets = [-150.0, 0.0, 150.0]
	for off in offsets:
		var puddle: Node2D = puddle_scene.instantiate()
		get_parent().add_child(puddle)
		puddle.global_position = Vector2(clampf(player.global_position.x + off, arena_min_x, arena_max_x), global_position.y)
	Sfx.play_on(get_tree(), "splat")


# ---------- animation hooks ----------

func _on_frame_changed() -> void:
	if state == State.THROW and sprite.animation == &"throw" and sprite.frame == 2 and not thrown:
		_throw_orbs()
	elif state == State.SPIT and sprite.animation == &"attack" and sprite.frame == 4 and not puddles_done:
		_spawn_puddles()


func _on_animation_finished() -> void:
	if state == State.THROW and sprite.animation == &"throw":
		_end_action(0.4)
	elif state == State.SPIT and sprite.animation == &"attack":
		_end_action(0.4)
	elif state == State.ROLL and sprite.animation == &"roll":
		_end_action(0.7)


## recovery: how long the villain stays dazed afterwards (your window to hit it).
func _end_action(recovery: float = 0.0) -> void:
	state = State.CHASE
	velocity.x = 0.0
	stagger = recovery


func _check_contact() -> void:
	if state == State.DEAD or state == State.CELEBRATE:
		return
	for body in hurt_zone.get_overlapping_bodies():
		if body.is_in_group("player"):
			var dmg: int = roll_damage if state == State.ROLL else contact_damage
			body.take_damage(dmg, global_position.x)


# ---------- damage / death ----------

func take_damage(amount: int, _from_x: float = NAN) -> void:
	if state == State.DEAD:
		return
	health = maxi(health - amount, 0)
	health_changed.emit(health, max_health)
	_update_bar()
	Sfx.play_on(get_tree(), "hit")
	Fx.number(get_parent(), global_position + Vector2(randf_range(-20.0, 20.0), hand_offset.y * 3.0), str(amount), Color(1.0, 0.92, 0.4))
	var tw := create_tween()
	tw.tween_property(sprite, "modulate", Color(1.0, 0.45, 0.45), 0.05)
	tw.tween_property(sprite, "modulate", Color.WHITE, 0.12)
	if health == 0:
		_die()
		return
	if is_boss and not enraged and health <= max_health / 2:
		_enrage()
	if state == State.CHASE and not is_boss:
		stagger = 0.18


func _enrage() -> void:
	enraged = true
	action_interval *= 0.65
	run_speed *= 1.25
	orb_speed *= 1.2
	Sfx.play_on(get_tree(), "roar")
	Fx.shake(get_tree(), 10.0, 0.5)
	Fx.number(get_parent(), global_position + Vector2(-70.0, hand_offset.y * 3.5), "ENRAGED!", Color(1.0, 0.3, 0.2), 40)


func _die() -> void:
	state = State.DEAD
	hurt_zone.set_deferred("monitoring", false)
	health_bar.visible = false
	Sfx.play_on(get_tree(), "villain_die")
	Fx.shake(get_tree(), 12.0 if is_boss else 8.0, 0.4)
	Fx.puff(get_parent(), global_position + Vector2(0.0, hand_offset.y * 1.4), puff_color, 2.2 if is_boss else 1.0)
	sprite.pause()
	died.emit(self)
	var tw := create_tween()
	tw.tween_property(sprite, "modulate:a", 0.0, 0.5)
	tw.tween_callback(queue_free)


func celebrate() -> void:
	if state == State.DEAD:
		return
	state = State.CELEBRATE
	hurt_zone.set_deferred("monitoring", false)
	sprite.play("celebrate")
