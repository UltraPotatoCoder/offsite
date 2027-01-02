extends Node
## Checks the core module: items, save files and the test menu.

const SLOT := "core_check"

var _problems := 0


func _ready() -> void:
	_check_items()
	_check_saving()
	_check_test_menu()
	print("core check: %s" % ("OK" if _problems == 0 else "%d FAILED" % _problems))
	get_tree().quit(mini(_problems, 1))


func _check_items() -> void:
	_expect(Items.all_items().size() >= 4, "item files are loaded")
	_expect(Items.has_item(&"canned_food"), "canned food exists")
	_expect(Items.get_item(&"canned_food").max_stack == 5, "item values are read")
	_expect(not Items.has_item(&"nothing"), "an unknown item is not found")


func _check_saving() -> void:
	var state := { "bike": Vector3(8000.25, 12.5, -7999.75), "fuel": 4.5, "bullets": 6, 3: "three" }
	var loaded: Array[Dictionary] = []
	SaveGame.register_section(&"check", func() -> Dictionary: return state, loaded.append)
	_expect(SaveGame.save(SLOT) == OK, "saving works")
	_expect(SaveGame.save(SLOT) == OK, "saving over an older file works")
	_expect(SaveGame.load_slot(SLOT) == OK, "loading works")
	_expect(loaded == [state], "the same values and types come back")
	_expect(loaded.size() == 1 and loaded[0]["bullets"] is int, "whole numbers stay whole")

	_expect(SaveGame.save_player(SLOT, "me", state) == OK, "saving a player works")
	_expect(SaveGame.load_player(SLOT, "me") == state, "a player gets the same values back")
	_expect(SaveGame.load_player(SLOT, "somebody") == {}, "a new player has nothing yet")

	var path: String = SaveGame.path_for(SLOT)
	FileAccess.open(path, FileAccess.WRITE).store_string("broken")
	_expect(SaveGame.load_slot(SLOT) == OK and loaded.size() == 2, "the save before a broken one is used")
	DirAccess.remove_absolute(path + ".bak")
	for bad in ["", "not a save", "[]", "{}", '{"format":"offsite-save","version":999}',
			'{"format":"offsite-save","version":1,"sections":"broken"}']:
		var file := FileAccess.open(path, FileAccess.WRITE)
		file.store_string(bad)
		file.close()
		_expect(SaveGame.load_slot(SLOT) != OK, "a bad file is refused: %s" % bad)
	_expect(loaded.size() == 2, "a bad file changes nothing")
	_expect(SaveGame.load_slot("missing") == ERR_FILE_NOT_FOUND, "a missing file is reported")

	SaveGame.unregister_section(&"check")
	var folder := path.get_base_dir()
	for file: String in ["players/me.json", "players", "world.json"]:
		DirAccess.remove_absolute(folder.path_join(file))
	DirAccess.remove_absolute(folder)


func _check_test_menu() -> void:
	var module := Node.new()
	add_child(module)
	TestMenu.add_button(module, "Check", "One", func() -> void: pass)
	TestMenu.add_button(module, "Check", "Two", func() -> void: pass)
	_expect(TestMenu.buttons.size() == 2, "test buttons are added")
	module.free()
	_expect(TestMenu.buttons.is_empty(), "test buttons leave with their module")


func _expect(passed: bool, what: String) -> void:
	if not passed:
		_problems += 1
		printerr("FAILED: %s" % what)
