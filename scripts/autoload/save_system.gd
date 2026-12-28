extends Node

const SAVE_PATH := "user://save_v1.json"
const AUTO_SAVE_INTERVAL_SEC := 30.0

var _auto_save_timer: float = 0.0
var auto_save_enabled: bool = true


func _process(delta: float) -> void:
	if not auto_save_enabled:
		return
	_auto_save_timer += delta
	if _auto_save_timer >= AUTO_SAVE_INTERVAL_SEC:
		_auto_save_timer = 0.0
		save_game()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_game()


func save_game(path: String = SAVE_PATH) -> bool:
	var payload := GameState.export_dict()
	var json_text := JSON.stringify(payload, "\t")
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_warning("SaveSystem: failed to open %s for writing" % path)
		return false
	file.store_string(json_text)
	file.close()
	return true


func load_game(path: String = SAVE_PATH) -> bool:
	if not FileAccess.file_exists(path):
		GameState.reset_to_new_game(true)
		return false

	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_warning("SaveSystem: failed to open %s for reading" % path)
		GameState.reset_to_new_game(true)
		return false

	var text := file.get_as_text()
	file.close()

	var parsed = JSON.parse_string(text)
	if not (parsed is Dictionary):
		push_warning("SaveSystem: corrupted save file %s, resetting to new game" % path)
		GameState.reset_to_new_game(true)
		return false

	GameState.import_dict(parsed)
	return true


func delete_save(path: String = SAVE_PATH) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	GameState.reset_to_new_game(true)
