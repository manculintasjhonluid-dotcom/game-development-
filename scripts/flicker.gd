extends Sprite2D
# Makes a lantern glow flicker gently.

@export var base_alpha := 0.8
@export var flicker_amount := 0.18
@export var speed := 7.0

var t := 0.0
var base_scale := Vector2.ONE


func _ready() -> void:
	base_scale = scale
	t = randf() * 10.0


func _process(delta: float) -> void:
	t += delta * speed
	var f := sin(t) * 0.5 + sin(t * 2.3 + 1.7) * 0.3 + sin(t * 5.1) * 0.2
	modulate.a = clampf(base_alpha + f * flicker_amount, 0.0, 1.0)
	scale = base_scale * (1.0 + f * 0.03)
