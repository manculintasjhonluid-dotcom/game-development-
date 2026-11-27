extends Camera2D
# Screen shake. Call from anywhere with Fx.shake(get_tree(), strength, seconds).

var strength := 0.0
var duration := 0.0
var time_left := 0.0


func _ready() -> void:
	add_to_group("camera")


func shake(amount: float, seconds: float = 0.2) -> void:
	strength = maxf(strength * (time_left / maxf(duration, 0.001)), amount)
	duration = seconds
	time_left = seconds


func _process(delta: float) -> void:
	if time_left > 0.0:
		time_left -= delta
		var k := clampf(time_left / maxf(duration, 0.001), 0.0, 1.0)
		offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * strength * k
		if time_left <= 0.0:
			offset = Vector2.ZERO
			strength = 0.0
