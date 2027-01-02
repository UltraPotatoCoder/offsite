extends Node
## The one place that reads and writes saves. A save is a folder with the world in one file
## and every player in a file of their own, so that they find their things again when they
## come back. Only the host saves, because the world belongs to the host.

const FOLDER := "user://saves/"
const ID_FILE := "user://player_id.txt"

## The save that this session continues and writes to. The main scene sets it. While it is
## empty nothing is kept, as in the checks and the test scenes.
var slot := ""

var _id := ""
var _writers: Dictionary[StringName, Callable] = {}
var _readers: Dictionary[StringName, Callable] = {}


## For a part of the world. [param writer] returns the module's data as a Dictionary.
## [param reader] receives that Dictionary back, or an empty one from an older save.
func register_section(section: StringName, writer: Callable, reader: Callable) -> void:
	_writers[section] = writer
	_readers[section] = reader


func unregister_section(section: StringName) -> void:
	_writers.erase(section)
	_readers.erase(section)


## Saves the world.
func save(to_slot: String) -> Error:
	if not multiplayer.is_server():
		return ERR_UNAUTHORIZED
	var sections := {}
	for section in _writers:
		sections[section] = _writers[section].call()
	return SaveFile.write(path_for(to_slot), sections)


## Loads the world. Changes nothing when neither the file nor the one from before it can be
## read.
func load_slot(from_slot: String) -> Error:
	if not multiplayer.is_server():
		return ERR_UNAUTHORIZED
	var result := _read(path_for(from_slot))
	if result["error"] == OK:
		for section in _readers:
			_readers[section].call(result["sections"].get(section, {}))
	return result["error"]


## Saves what one player has. [param id] is their [method my_id].
func save_player(to_slot: String, id: String, values: Dictionary) -> Error:
	if not multiplayer.is_server():
		return ERR_UNAUTHORIZED
	return SaveFile.write(_player_path(to_slot, id), { "player": values })


## Returns what this player had, or an empty Dictionary for somebody who is new here.
func load_player(from_slot: String, id: String) -> Dictionary:
	return _read(_player_path(from_slot, id))["sections"].get("player", {})


func has_save(in_slot: String) -> bool:
	var path := path_for(in_slot)
	return not in_slot.is_empty() and (FileAccess.file_exists(path) or FileAccess.file_exists(path + ".bak"))


## Makes room for a new world. The old one is renamed and not deleted.
func put_aside(old_slot: String) -> Error:
	var time := Time.get_datetime_string_from_system().replace("T", "_").replace(":", "")
	return DirAccess.rename_absolute(_folder_of(old_slot), "%s_%s" % [_folder_of(old_slot), time])


## The player on this PC. It always stays the same, so that a host can find their things
## again. Step 16 can use the Steam id instead.
func my_id() -> String:
	if _id.is_empty() and FileAccess.file_exists(ID_FILE):
		_id = FileAccess.get_file_as_string(ID_FILE).strip_edges()
	if _id.is_empty():
		_id = Crypto.new().generate_random_bytes(8).hex_encode()
		var file := FileAccess.open(ID_FILE, FileAccess.WRITE)
		if file != null:
			file.store_string(_id)
	return _id


func path_for(in_slot: String) -> String:
	return _folder_of(in_slot).path_join("world.json")


func _player_path(in_slot: String, id: String) -> String:
	return _folder_of(in_slot).path_join("players").path_join(id.validate_filename() + ".json")


func _folder_of(in_slot: String) -> String:
	return FOLDER + in_slot.validate_filename()


## When a file is broken or gone, the one from before it is used. Not when it comes from a
## newer version of the game, because the next save would then overwrite it.
func _read(path: String) -> Dictionary:
	var result := SaveFile.read(path)
	if result["error"] in [ERR_FILE_NOT_FOUND, ERR_FILE_CORRUPT, ERR_FILE_UNRECOGNIZED]:
		var before := SaveFile.read(path + ".bak")
		if before["error"] == OK:
			return before
	return result
