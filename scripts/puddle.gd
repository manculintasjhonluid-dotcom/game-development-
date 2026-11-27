extends Area2D
# Slime puddle: harmless while it grows (warmup), then hurts anyone standing in it.
# It is only ~24px tall, so the player can jump over it.

@export var damage := 6
@export var lifetime := 4.0
@export var warmup := 0.5
@export var tick := 0.5

var age := 0.0
var tick_left := 0.0

@onready var visual: Polygon2D = $Visual


func _ready() -> void:
	visual.scale = Vector2(0.3, 0.3)
	visual.modulate.a = 0.5


func _physics_process(delta: float) -> void:
	age += delta
	if age < warmup:
		var k := age / warmup
		visual.scale = Vector2(0.3 + 0.7 * k, 0.3 + 0.7 * k)
		visual.modulate.a = 0.5 + 0.5 * k
		return
	visual.scale = Vector2.ONE
	if age > lifetime - 0.6:
		visual.modulate.a = clampf((lifetime - age) / 0.6, 0.0, 1.0)
	if age >= lifetime:
		queue_free()
		return
	tick_left -= delta
	if tick_left <= 0.0:
		tick_left = tick
		for body in get_overlapping_bodies():
			if body.is_in_group("player"):
				body.take_damage(damage)
