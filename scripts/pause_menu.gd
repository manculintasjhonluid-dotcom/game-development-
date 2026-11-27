extends CanvasLayer
# Press Esc to pause. Works while the game is running (process_mode = Always).

@export_file("*.tscn") var menu_scene := "res://scenes/main_menu.tscn"

@onready var resume_button: Button = $Panel/ResumeButton
@onready var menu_button: Button = $Panel/MenuButton
@onready var volume_slider: HSlider = $Panel/VolumeSlider


func _ready() -> void:
	visible = false
	resume_button.pressed.connect(resume)
	menu_button.pressed.connect(_on_menu)
	volume_slider.value_changed.connect(_on_volume)


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo or key.keycode != KEY_ESCAPE:
		return
	var arena := get_parent()
	if arena != null and arena.get("finished") == true:
		return   # on game over / victory, the arena handles Esc itself
	get_viewport().set_input_as_handled()
	if get_tree().paused:
		resume()
	else:
		pause()


func pause() -> void:
	get_tree().paused = true
	visible = true
	volume_slider.value = db_to_linear(AudioServer.get_bus_volume_db(0))
	resume_button.grab_focus()


func resume() -> void:
	get_tree().paused = false
	visible = false


func _on_menu() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	get_tree().change_scene_to_file(menu_scene)


func _on_volume(v: float) -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(v, 0.0001)))
