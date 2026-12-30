class_name SaveFile
extends RefCounted
## The save file format: JSON text with a small header and one section per module.
##
##   { "format": "offsite-save", "version": 1, "game_version": "0.0.1",
##     "saved_at": "2026-12-30T12:00:00", "sections": { "climate": ... } }
##
## Godot types such as Vector3 are kept. Objects are never stored or loaded, so a
## save file from someone else cannot run code.

const FORMAT := "offsite-save"
## Raise this when the layout changes, and convert older files in [method _upgrade].
const VERSION := 1


## Writes to a temporary file first, so a crash cannot destroy the previous save.
static func write(path: String, sections: Dictionary) -> Error:
	var document := {
		"format": FORMAT,
		"version": VERSION,
		"game_version": ProjectSettings.get_setting("application/config/version"),
		"saved_at": Time.get_datetime_string_from_system(true),
		"sections": JSON.from_native(sections),
	}
	var error := DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	if error != OK:
		return error

	var temporary := path + ".tmp"
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	var stored := file.store_string(JSON.stringify(document, "\t"))
	file.close()
	if not stored:
		return ERR_FILE_CANT_WRITE

	if FileAccess.file_exists(path):
		error = DirAccess.copy_absolute(path, path + ".bak")
		if error != OK:
			return error
	return DirAccess.rename_absolute(temporary, path)


## Returns { "error": Error, "sections": Dictionary }.
static func read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return _failed(ERR_FILE_NOT_FOUND)
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or json.data is not Dictionary:
		return _failed(ERR_FILE_CORRUPT)

	var document: Dictionary = json.data
	if document.get("format") != FORMAT or document.get("version") is not float:
		return _failed(ERR_FILE_UNRECOGNIZED)
	if int(document["version"]) > VERSION:
		return _failed(ERR_UNAVAILABLE)
	document = _upgrade(document)
	if document.get("sections") is not Dictionary:
		return _failed(ERR_FILE_CORRUPT)

	var sections: Variant = JSON.to_native(document["sections"])
	if sections is not Dictionary:
		return _failed(ERR_FILE_CORRUPT)
	return { "error": OK, "sections": sections }


static func _upgrade(document: Dictionary) -> Dictionary:
	return document


static func _failed(error: Error) -> Dictionary:
	return { "error": error, "sections": {} }
