extends Control
# Reusable dialogue box with a typewriter effect.
#   dialogue.show_dialogue("Healer", ["line 1", "line 2"], portrait_texture)
#   dialogue.finished.connect(...)   # emitted after the last line
# Advance with E or Enter (or the Next button). Lines also advance by themselves after a few seconds.

const Sfx = preload("res://scripts/sfx.gd")

signal finished

@export var chars_per_second := 55.0
@export var auto_advance_seconds := 7.0

var lines: Array = []
var index := 0
var chars := 0.0
var typing := false
var idle_time := 0.0

@onready var name_label: Label = $NameLabel
@onready var text_label: Label = $TextLabel
@onready var portrait: TextureRect = $Portrait
@onready var next_button: Button = $NextButton


func _ready() -> void:
	visible = false
	next_button.pressed.connect(_on_next_pressed)
	next_button.focus_mode = Control.FOCUS_NONE


## Helper: crop part of a sheet to use as a speaker portrait.
static func atlas(path: String, region: Rect2) -> Texture2D:
	var t := AtlasTexture.new()
	t.atlas = load(path)
	t.region = region
	return t


func show_dialogue(speaker: String, new_lines: Array, portrait_tex: Texture2D = null) -> void:
	if new_lines.is_empty():
		finished.emit()
		return
	lines = new_lines
	index = 0
	name_label.text = speaker
	portrait.texture = portrait_tex
	portrait.visible = portrait_tex != null
	visible = true
	_show_line()


func is_open() -> bool:
	return visible


func _show_line() -> void:
	text_label.text = str(lines[index])
	text_label.visible_characters = 0
	chars = 0.0
	typing = true
	idle_time = 0.0
	Sfx.play_on(get_tree(), "blip")
	next_button.text = "Next >" if index < lines.size() - 1 else "Close"


func _process(delta: float) -> void:
	if not visible:
		return
	if typing:
		chars += chars_per_second * delta
		text_label.visible_characters = int(chars)
		if int(chars) >= text_label.text.length():
			typing = false
			text_label.visible_characters = -1
	elif auto_advance_seconds > 0.0:
		idle_time += delta
		if idle_time >= auto_advance_seconds:
			_advance()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	var pressed := false
	if event.is_action_pressed("interact"):
		pressed = true
	elif event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER):
		pressed = true
	if pressed:
		get_viewport().set_input_as_handled()
		_on_next_pressed()


func _on_next_pressed() -> void:
	if typing:
		typing = false
		text_label.visible_characters = -1
		idle_time = 0.0
	else:
		_advance()


func _advance() -> void:
	index += 1
	if index >= lines.size():
		visible = false
		finished.emit()
	else:
		_show_line()
