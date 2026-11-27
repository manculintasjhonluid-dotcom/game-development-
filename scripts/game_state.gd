extends RefCounted
# Tiny helper: passes "which wave to start at" from the menu to the arena, and saves progress to disk.

const SAVE_PATH := "user://progress.cfg"


static func set_start_wave(cleared: int) -> void:
	Engine.set_meta("arena_start_wave", cleared)


static func get_start_wave() -> int:
	return int(Engine.get_meta("arena_start_wave", 0))


static func saved_waves() -> int:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return 0
	return int(cfg.get_value("progress", "waves_cleared", 0))


static func save_waves(cleared: int) -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("progress", "waves_cleared", cleared)
	cfg.save(SAVE_PATH)


static func clear_save() -> void:
	save_waves(0)
