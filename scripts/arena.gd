extends Node2D

const InputSetup = preload("res://scripts/input_setup.gd")
const GameState = preload("res://scripts/game_state.gd")
const DialogueBox = preload("res://scripts/dialogue_box.gd")
const Fx = preload("res://scripts/fx.gd")

@export var scene_normal: PackedScene
@export var scene_fast: PackedScene
@export var scene_brute: PackedScene
@export var scene_boss: PackedScene
@export var coin_scene: PackedScene
@export var coins_per_villain := 3
@export var heal_after_wave := 35
@export_file("*.tscn") var menu_scene := "res://scenes/main_menu.tscn"

# Which villains appear in each wave. The last wave is the boss. Edit freely!
const WAVES := [
	["normal"],
	["normal", "fast"],
	["brute"],
	["fast", "normal", "fast"],
	["boss"],
]

# What the Healer says BEFORE each wave (same order as WAVES).
const WAVE_LINES := [
	[
		"Welcome to the arena, Arguz! I'm the Healer. I'll patch you up after every wave.",
		"J is a quick swing. Tap it again to chain a 3-hit combo. K is your heavy hammer slam. L is a dash that dodges attacks.",
		"He rolls at you and throws purple orbs. Jump over them, dash through them, or smash them with your hammer!",
		"After a roll he's dizzy for a moment. That's your chance to hit him!",
	],
	[
		"Well done! Now there's a fast little one too. He's weak, but quick.",
		"Tip: the dash makes you untouchable for a moment. Use it to slip through rolls and orbs.",
		"Tip: the third swing of a combo hits harder. Keep chaining!",
	],
	[
		"Careful, here comes a big brute. He's slow, but every hit hurts.",
		"Tip: hit him with a quick combo, then dash away before he swings back.",
		"Tip: never trade blows with him. Stay mobile!",
	],
	[
		"Three at once! Stay calm and keep moving.",
		"Tip: fight near a wall so they can only come from one side, and watch for orbs.",
		"Tip: the bar under your health shows when your dash is ready again.",
	],
	[
		"This is it, the boss! He's huge, and he has new tricks.",
		"Watch for three orbs at once, and three slime puddles around you. Keep jumping and dashing!",
		"When he gets angry, he gets faster. Stay patient and use your combos. I believe in you!",
	],
]

# Short hints the Healer shouts during a fight.
const ROLL_TIPS := ["He's rolling! Jump over him or dash through!", "Roll incoming! Dash!", "Hop over the roll, then hit him!"]
const ORB_TIPS := ["An orb! Smash it with your hammer or dash through it!", "Jump the orb, or hit it away!", "Orb coming! Dash through it!"]
const SLIME_TIPS := ["Slime! Jump over the puddles!", "Watch your feet! That slime burns.", "Move! Puddles are landing around you."]
const LOW_HEALTH_TIP := "You're hurt! Stay mobile. I'll heal you when the wave is over."

var wave := 0                # waves started so far (= waves cleared, between waves)
var alive := 0
var finished := false
var last_tip_ms := -100000
var low_tip_said := false
var healer_portrait: Texture2D
var coins := 0

@onready var player = $Player
@onready var player_bar: ProgressBar = $HUD/PlayerBar
@onready var dash_bar: ProgressBar = $HUD/DashBar
@onready var wave_label: Label = $HUD/WaveLabel
@onready var enemy_label: Label = $HUD/EnemyLabel
@onready var message_label: Label = $HUD/MessageLabel
@onready var dialogue = $HUD/Dialogue
@onready var spawn_left: Marker2D = $SpawnLeft
@onready var spawn_right: Marker2D = $SpawnRight
@onready var npc_cheer = $NpcCheer
@onready var npc_healer = $NpcHealer
@onready var coin_label: Label = $HUD/CoinLabel
@onready var sfx = $Sfx


func _ready() -> void:
	Engine.time_scale = 1.0
	InputSetup.ensure_actions()
	sfx.play_music("arena")
	_update_coin_label()
	healer_portrait = DialogueBox.atlas("res://assets/sprites/processed/npc_blue.png", Rect2(110, 60, 260, 260))
	player.health_changed.connect(_on_player_health_changed)
	player.died.connect(_on_player_died)
	_on_player_health_changed(player.health, player.max_health)
	wave = GameState.get_start_wave()
	if wave >= WAVES.size():
		wave = 0
	wave_label.text = "Wave %d / %d" % [wave + 1, WAVES.size()]
	message_label.text = ""
	_update_enemy_label()
	get_tree().create_timer(0.8).timeout.connect(_begin_wave_talk)


func _process(_delta: float) -> void:
	dash_bar.value = player.dash_ratio() * 100.0


# ---------- waves ----------

func _begin_wave_talk() -> void:
	if finished:
		return
	var lines: Array = WAVE_LINES[mini(wave, WAVE_LINES.size() - 1)]
	dialogue.finished.connect(_start_wave, CONNECT_ONE_SHOT)
	dialogue.show_dialogue("Healer", lines, healer_portrait)


func _scene_for(kind: String) -> PackedScene:
	match kind:
		"fast":
			return scene_fast
		"brute":
			return scene_brute
		"boss":
			return scene_boss
		_:
			return scene_normal


func _start_wave() -> void:
	if finished:
		return
	var index := wave
	wave += 1
	low_tip_said = false
	wave_label.text = "Wave %d / %d" % [wave, WAVES.size()]
	var kinds: Array = WAVES[index]
	var has_boss := kinds.has("boss")
	message_label.text = "BOSS!" if has_boss else "Wave %d" % wave
	if has_boss:
		sfx.play("roar")
		Fx.shake(get_tree(), 8.0, 0.5)
	var i := 0
	for kind in kinds:
		var v = _scene_for(kind).instantiate()
		if not v.is_boss:
			v.max_health = int(v.max_health * (1.0 + 0.08 * wave))
			v.run_speed *= 1.0 + 0.04 * wave
		var base: Vector2 = (spawn_right if (i % 2 == 1 or has_boss) else spawn_left).position
		v.position = base + Vector2(randf_range(-30.0, 30.0), 0.0)
		add_child(v)
		v.died.connect(_on_villain_died)
		v.action_started.connect(_on_villain_action)
		alive += 1
		i += 1
	_update_enemy_label()
	get_tree().create_timer(1.4).timeout.connect(_clear_message)


func _clear_message() -> void:
	if not finished:
		message_label.text = ""


func _update_enemy_label() -> void:
	enemy_label.text = "Enemies left: %d" % alive


func _on_villain_died(villain) -> void:
	var drops := coins_per_villain * (5 if villain.is_boss else 1)
	for i in drops:
		var c = coin_scene.instantiate()
		c.position = villain.position + Vector2(randf_range(-30.0, 30.0), -70.0)
		c.collected.connect(_on_coin_collected)
		add_child.call_deferred(c)
	alive -= 1
	_update_enemy_label()
	if alive <= 0 and not finished:
		_wave_cleared()


func _on_coin_collected(value: int) -> void:
	coins += value
	_update_coin_label()


func _update_coin_label() -> void:
	coin_label.text = "Coins: %d" % coins


func _wave_cleared() -> void:
	GameState.save_waves(wave)
	if wave >= WAVES.size():
		_victory()
		return
	message_label.text = "Wave cleared!"
	sfx.play("wave_clear")
	sfx.play("heal", -3.0)
	npc_cheer.cheer(2.5)
	npc_healer.cheer(2.5)
	player.heal(heal_after_wave)
	_popup("+%d HP" % heal_after_wave, player.global_position + Vector2(-30.0, -190.0))
	get_tree().create_timer(2.0).timeout.connect(_after_clear_pause)


func _after_clear_pause() -> void:
	_clear_message()
	_begin_wave_talk()


func _victory() -> void:
	finished = true
	GameState.clear_save()
	message_label.text = "VICTORY!\nPress Enter to return to the menu"
	sfx.play("victory")
	npc_cheer.cheer(999.0)
	npc_healer.cheer(999.0)


# ---------- live tips from the Healer ----------

func _on_villain_action(action: String) -> void:
	if finished or dialogue.is_open():
		return
	var now := Time.get_ticks_msec()
	if now - last_tip_ms < 8000:
		return
	last_tip_ms = now
	var pool: Array = ROLL_TIPS
	if action == "orb":
		pool = ORB_TIPS
	elif action == "slime":
		pool = SLIME_TIPS
	npc_healer.say(pool.pick_random(), 3.5)


func _on_player_health_changed(current: int, maximum: int) -> void:
	player_bar.max_value = maximum
	player_bar.value = current
	if current > 0 and current <= maximum * 0.3 and alive > 0 and not low_tip_said and not finished:
		low_tip_said = true
		last_tip_ms = Time.get_ticks_msec()
		npc_healer.say(LOW_HEALTH_TIP, 4.0)


# ---------- game over / input ----------

func _on_player_died() -> void:
	finished = true
	message_label.text = "GAME OVER\nEnter: retry this wave     Esc: menu"
	sfx.play("game_over")
	for v in get_tree().get_nodes_in_group("villain"):
		v.celebrate()


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.keycode == KEY_ESCAPE:
		if finished:
			get_tree().change_scene_to_file(menu_scene)
	elif finished and (key.keycode == KEY_ENTER or key.keycode == KEY_KP_ENTER):
		if player.dead:
			GameState.set_start_wave(maxi(wave - 1, 0))   # retry the wave you fell on
			get_tree().reload_current_scene()
		else:
			get_tree().change_scene_to_file(menu_scene)   # after victory


func _exit_tree() -> void:
	Engine.time_scale = 1.0
	get_tree().paused = false


func _popup(text: String, pos: Vector2) -> void:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.add_theme_font_size_override("font_size", 30)
	l.add_theme_color_override("font_color", Color(0.5, 1.0, 0.6))
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	add_child(l)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "position:y", pos.y - 60.0, 1.2)
	tw.tween_property(l, "modulate:a", 0.0, 1.2)
	tw.chain().tween_callback(l.queue_free)
