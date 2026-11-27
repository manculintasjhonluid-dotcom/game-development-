extends Node
# Plays sound effects and music. Put ONE node with this script (named "Sfx") in a scene.
# From any other script:  Sfx.play_on(get_tree(), "hit")   (with  const Sfx = preload("res://scripts/sfx.gd") )

const SOUNDS := {
	"swing": preload("res://assets/audio/swing.wav"),
	"slam": preload("res://assets/audio/slam.wav"),
	"hit": preload("res://assets/audio/hit.wav"),
	"roll": preload("res://assets/audio/roll.wav"),
	"spit": preload("res://assets/audio/spit.wav"),
	"splat": preload("res://assets/audio/splat.wav"),
	"hurt": preload("res://assets/audio/hurt.wav"),
	"villain_die": preload("res://assets/audio/villain_die.wav"),
	"coin": preload("res://assets/audio/coin.wav"),
	"heal": preload("res://assets/audio/heal.wav"),
	"wave_clear": preload("res://assets/audio/wave_clear.wav"),
	"victory": preload("res://assets/audio/victory.wav"),
	"game_over": preload("res://assets/audio/game_over.wav"),
	"click": preload("res://assets/audio/click.wav"),
	"hover": preload("res://assets/audio/hover.wav"),
	"blip": preload("res://assets/audio/blip.wav"),
	"jump": preload("res://assets/audio/jump.wav"),
	"dash": preload("res://assets/audio/dash.wav"),
	"roar": preload("res://assets/audio/roar.wav"),
}

const MUSIC := {
	"menu": preload("res://assets/audio/music_menu.wav"),
	"arena": preload("res://assets/audio/music_arena.wav"),
}

@export var music_volume_db := -9.0

var pool: Array[AudioStreamPlayer] = []
var pool_index := 0
var music_player: AudioStreamPlayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS   # keep playing while the game is paused
	add_to_group("sfx")
	for i in 12:
		var p := AudioStreamPlayer.new()
		add_child(p)
		pool.append(p)
	music_player = AudioStreamPlayer.new()
	music_player.volume_db = music_volume_db
	add_child(music_player)
	music_player.finished.connect(_restart_music)


func play(sound: String, volume_db: float = 0.0, pitch_jitter: float = 0.06) -> void:
	if not SOUNDS.has(sound):
		return
	var p := pool[pool_index]
	pool_index = (pool_index + 1) % pool.size()
	p.stream = SOUNDS[sound]
	p.volume_db = volume_db
	p.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	p.play()


func play_music(music_name: String) -> void:
	if not MUSIC.has(music_name):
		return
	if music_player.stream == MUSIC[music_name] and music_player.playing:
		return
	music_player.stream = MUSIC[music_name]
	music_player.play()


func _restart_music() -> void:
	music_player.play()   # fallback loop in case the WAV's loop flag isn't picked up


static func play_on(tree: SceneTree, sound: String, volume_db: float = 0.0) -> void:
	var node := tree.get_first_node_in_group("sfx")
	if node != null:
		node.play(sound, volume_db)
