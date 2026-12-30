extends Node
## Collects what each module wants to keep and stores it in one file.
## Only the host saves, because the world belongs to the host.

const FOLDER := "user://saves/"

var _writers: Dictionary[StringName, Callable] = {}
var _readers: Dictionary[StringName, Callable] = {}


## [param writer] returns the module's data as a Dictionary.
## [param reader] receives that Dictionary back, or an empty one from an older save.
func register_section(section: StringName, writer: Callable, reader: Callable) -> void:
	_writers[section] = writer
	_readers[section] = reader


func unregister_section(section: StringName) -> void:
	_writers.erase(section)
	_readers.erase(section)


func save(slot: String) -> Error:
	if not multiplayer.is_server():
		return ERR_UNAUTHORIZED
	var sections := {}
	for section in _writers:
		sections[section] = _writers[section].call()
	return SaveFile.write(path_for(slot), sections)


## Changes nothing when the file cannot be read.
func load_slot(slot: String) -> Error:
	if not multiplayer.is_server():
		return ERR_UNAUTHORIZED
	var result := SaveFile.read(path_for(slot))
	if result["error"] == OK:
		for section in _readers:
			_readers[section].call(result["sections"].get(section, {}))
	return result["error"]


func path_for(slot: String) -> String:
	return FOLDER + slot.validate_filename() + ".json"
