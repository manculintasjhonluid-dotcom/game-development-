extends Area2D
# A coin dropped by a villain. Pops up, falls to the floor, flies to the player when close, and blinks before vanishing.

const Sfx = preload("res://scripts/sfx.gd")

signal collected(value: int)

@export var value := 1
@export var floor_y := 548.0
@export var lifetime := 12.0
@export var magnet_range := 140.0

var velocity := Vector2.ZERO
var age := 0.0
var landed := false
var player: Node2D

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D


func _ready() -> void:
	velocity = Vector2(randf_range(-120.0, 120.0), randf_range(-420.0, -280.0))
	player = get_tree().get_first_node_in_group("player")
	body_entered.connect(_on_body_entered)
	sprite.play("spin")
	sprite.frame = randi() % 12


func _physics_process(delta: float) -> void:
	age += delta
	if age >= lifetime:
		queue_free()
		return
	if age > lifetime - 2.5:
		sprite.visible = int(age * 12.0) % 2 == 0
	if player != null and is_instance_valid(player) and not player.dead:
		var target: Vector2 = player.global_position + Vector2(0.0, -50.0)
		if global_position.distance_to(target) < magnet_range:
			global_position = global_position.move_toward(target, 460.0 * delta)
			return
	if not landed:
		velocity.y += 1400.0 * delta
		position += velocity * delta
		position.x = clampf(position.x, 20.0, 1132.0)
		if position.y >= floor_y and velocity.y > 0.0:
			position.y = floor_y
			landed = true


func _on_body_entered(body: Node) -> void:
	if body.is_in_group("player"):
		Sfx.play_on(get_tree(), "coin")
		collected.emit(value)
		queue_free()
