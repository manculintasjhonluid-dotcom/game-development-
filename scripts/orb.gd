extends Area2D
# The villain's orb. Jump over it, dash through it, or smash it with your hammer!

const Fx = preload("res://scripts/fx.gd")
const Sfx = preload("res://scripts/sfx.gd")

@export var damage := 12
@export var lifetime := 3.5
@export var floor_y := 548.0

var velocity := Vector2.ZERO
var spent := false

@onready var sprite: Sprite2D = $Orb


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	position += velocity * delta
	sprite.rotation += 6.0 * delta
	lifetime -= delta
	if lifetime <= 0.0 or position.y >= floor_y or position.x < -40.0 or position.x > 1192.0:
		_burst()


func _on_body_entered(body: Node) -> void:
	if spent or not body.is_in_group("player"):
		return
	if body.get("dashing") == true:
		return   # dashing players slip right through
	body.take_damage(damage, global_position.x)
	_burst()


## Called by the player's hammer.
func destroy() -> void:
	if spent:
		return
	Sfx.play_on(get_tree(), "hit")
	_burst()


func _burst() -> void:
	if spent:
		return
	spent = true
	Fx.puff(get_parent(), global_position, Color(0.65, 0.3, 1.0), 0.5)
	queue_free()
