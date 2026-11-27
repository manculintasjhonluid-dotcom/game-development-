extends RefCounted
# Adds the input actions this game needs if they don't exist yet.
# Usage: const InputSetup = preload("res://scripts/input_setup.gd") ; InputSetup.ensure_actions()
#
#   J / Left click   = attack_light  (quick swing, chain up to 3)
#   K / Right click  = attack_heavy  (hammer slam)
#   L / X            = dash

static func ensure_actions() -> void:
	_add_keys("move_left", [KEY_A, KEY_LEFT])
	_add_keys("move_right", [KEY_D, KEY_RIGHT])
	_add_keys("jump", [KEY_SPACE, KEY_W, KEY_UP])
	_add_keys("run", [KEY_SHIFT])
	_add_keys("attack_light", [KEY_J])
	_add_keys("attack_heavy", [KEY_K])
	_add_keys("dash", [KEY_L, KEY_X])
	_add_keys("interact", [KEY_E])
	_add_mouse("attack_light", MOUSE_BUTTON_LEFT)
	_add_mouse("attack_heavy", MOUSE_BUTTON_RIGHT)

static func _add_keys(action: String, keys: Array) -> void:
	if InputMap.has_action(action) and not InputMap.action_get_events(action).is_empty():
		return
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for k in keys:
		var e := InputEventKey.new()
		e.physical_keycode = k as Key
		InputMap.action_add_event(action, e)

static func _add_mouse(action: String, button: MouseButton) -> void:
	for e in InputMap.action_get_events(action):
		if e is InputEventMouseButton:
			return
	var click := InputEventMouseButton.new()
	click.button_index = button
	InputMap.action_add_event(action, click)
