extends SceneTree
## Ways to read the same region file again on a worker thread.

const PATH := "res://modules/world/data/terrain/terrain3d_00_00.res"
var _how := 0


func _initialize() -> void:
	for how in 4:
		_how = how
		for i in 3:
			var job := WorkerThreadPool.add_task(_read)
			WorkerThreadPool.wait_for_task_completion(job)
	quit()


func _read() -> void:
	var found: Resource
	match _how:
		0: found = ResourceLoader.load(PATH, "", ResourceLoader.CACHE_MODE_IGNORE)
		1: found = ResourceLoader.load(PATH, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP)
		2: found = ResourceLoader.load(PATH, "", ResourceLoader.CACHE_MODE_REUSE)
		3: found = ResourceLoader.load(PATH, "", ResourceLoader.CACHE_MODE_REPLACE)
	print("way ", _how, " ", found)
