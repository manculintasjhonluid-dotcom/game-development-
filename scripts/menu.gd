extends Control

const InputSetup = preload("res://scripts/input_setup.gd")
const GameState = preload("res://scripts/game_state.gd")
const DialogueBox = preload("res://scripts/dialogue_box.gd")

@export_file("*.tscn") var arena_scene := "res://scenes/arena.tscn"

const HOW_TO_PLAY := [
	"Hey, challenger! Name's Gorm. Let me show you how this works.",
	"Move with A and D, or the arrow keys. Hold Shift to run, and press Space to jump.",
	"Press J for a quick swing. Tap it again and again for a 3-hit combo!",
	"Press K for the heavy hammer slam. It's slow, but it hits hard.",
	"Press L to dash. For a split second, nothing can hurt you. It needs a moment to recharge.",
	"Villains throw purple orbs. Jump over them, dash through them, or smash them with your hammer!",
	"Survive five waves, and beat the boss at the end. The Healer patches you up between waves and gives tips.",
	"If you fall, Continue picks up from the last wave you cleared. Good luck, hero!",
]

const MENU_TIPS := [
	"Psst! Pick HOW TO PLAY and I'll show you the ropes.",
	"Dash through an orb and it can't touch you!",
	"J, J, J: three quick swings make a combo.",
	"Slime puddles are low. Jump over them!",
	"After a roll, the villain is dizzy. Hit him then!",
	"Watch out for the boss at the end...",
]

var tip_index := 0

@onready var buttons: VBoxContainer = $Buttons
@onready var continue_button: Button = $Buttons/ContinueButton
@onready var new_game_button: Button = $Buttons/NewGameButton
@onready var how_button: Button = $Buttons/HowToPlayButton
@onready var options_button: Button = $Buttons/OptionsButton
@onready var quit_button: Button = $Buttons/QuitButton
@onready var options_panel: Panel = $OptionsPanel
@onready var fullscreen_check: CheckButton = $OptionsPanel/FullscreenCheck
@onready var volume_slider: HSlider = $OptionsPanel/VolumeSlider
@onready var back_button: Button = $OptionsPanel/BackButton
@onready var guide: Node2D = $Guide
@onready var dialogue = $Dialogue
@onready var tip_timer: Timer = $TipTimer
@onready var sfx = $Sfx


func _ready() -> void:
	Engine.time_scale = 1.0
	get_tree().paused = false
	InputSetup.ensure_actions()
	sfx.play_music("menu")
	options_panel.visible = false
	continue_button.disabled = GameState.saved_waves() <= 0
	continue_button.pressed.connect(_on_continue)
	new_game_button.pressed.connect(_on_new_game)
	how_button.pressed.connect(_on_how_to_play)
	options_button.pressed.connect(_on_options)
	quit_button.pressed.connect(get_tree().quit)
	back_button.pressed.connect(_on_back)
	fullscreen_check.toggled.connect(_on_fullscreen_toggled)
	volume_slider.value_changed.connect(_on_volume_changed)
	for b in buttons.get_children():
		if b is Button:
			b.mouse_entered.connect(_hover.bind(b))
			b.focus_entered.connect(_on_focus_sound)
			b.pressed.connect(_on_click_sound)
	dialogue.finished.connect(_on_dialogue_finished)
	tip_timer.timeout.connect(_on_tip_timer)
	_focus_first()
	get_tree().create_timer(0.8).timeout.connect(_first_tip)


func _focus_first() -> void:
	if not continue_button.disabled:
		continue_button.grab_focus()
	else:
		new_game_button.grab_focus()


func _on_focus_sound() -> void:
	sfx.play("hover", -4.0, 0.0)


func _on_click_sound() -> void:
	sfx.play("click")


func _hover(b: Button) -> void:
	if not b.disabled:
		b.grab_focus()


func _first_tip() -> void:
	guide.say(MENU_TIPS[0], 4.5)


func _on_tip_timer() -> void:
	if dialogue.is_open() or options_panel.visible:
		return
	tip_index = (tip_index + 1) % MENU_TIPS.size()
	guide.say(MENU_TIPS[tip_index], 4.5)


func _on_continue() -> void:
	GameState.set_start_wave(GameState.saved_waves())
	get_tree().change_scene_to_file(arena_scene)


func _on_new_game() -> void:
	GameState.clear_save()
	GameState.set_start_wave(0)
	get_tree().change_scene_to_file(arena_scene)


func _on_how_to_play() -> void:
	buttons.visible = false
	var portrait := DialogueBox.atlas("res://assets/sprites/processed/npc_green.png", Rect2(40, 45, 170, 170))
	dialogue.show_dialogue("Gorm", HOW_TO_PLAY, portrait)


func _on_dialogue_finished() -> void:
	buttons.visible = true
	how_button.grab_focus()


func _on_options() -> void:
	buttons.visible = false
	options_panel.visible = true
	fullscreen_check.button_pressed = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	volume_slider.value = db_to_linear(AudioServer.get_bus_volume_db(0))
	back_button.grab_focus()


func _on_back() -> void:
	options_panel.visible = false
	buttons.visible = true
	options_button.grab_focus()


func _on_fullscreen_toggled(on: bool) -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED)


func _on_volume_changed(v: float) -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(v, 0.0001)))
