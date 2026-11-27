extends Node2D
# Background NPC. Plays "idle" normally, "celebrate" when cheer() is called,
# and can show a speech bubble above its head with say().

@export var idle_animation: StringName = &"idle"
@export var cheer_animation: StringName = &"celebrate"
@export var flip := false
## How high above the NPC's feet the speech bubble sits.
@export var bubble_height := 150.0

var hide_token := 0

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var bubble: PanelContainer = $Bubble
@onready var bubble_label: Label = $Bubble/Label


func _ready() -> void:
	sprite.flip_h = flip
	sprite.play(idle_animation)
	bubble.visible = false


func cheer(duration: float = 3.0) -> void:
	sprite.play(cheer_animation)
	get_tree().create_timer(duration).timeout.connect(_back_to_idle)


func _back_to_idle() -> void:
	sprite.play(idle_animation)


func say(text: String, seconds: float = 4.0) -> void:
	bubble_label.text = text
	bubble.visible = true
	bubble.reset_size()
	_place_bubble.call_deferred()
	hide_token += 1
	get_tree().create_timer(seconds).timeout.connect(_hide_bubble.bind(hide_token))


func _place_bubble() -> void:
	var screen_w := get_viewport_rect().size.x
	var x := clampf(global_position.x - bubble.size.x * 0.5, 12.0, screen_w - 12.0 - bubble.size.x)
	bubble.global_position = Vector2(x, global_position.y - bubble_height - bubble.size.y)


func _hide_bubble(token: int) -> void:
	if token == hide_token:
		bubble.visible = false
