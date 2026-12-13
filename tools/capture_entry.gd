extends Node

## Dev capture tool (entry path): spawns the runner under the root
## viewport so it survives the hub door's scene change, then quits
## itself via the scene swap. Run the capture scene windowed:
##   godot --path . res://tools/capture_entry.tscn --resolution 1280x720


func _ready() -> void:
	var runner_script := load("res://tools/capture_entry_runner.gd") as GDScript
	if runner_script == null:
		printerr("capture_entry: could not load the runner script")
		get_tree().quit(1)
		return
	var runner := Node.new()
	runner.name = "CaptureEntryRunner"
	runner.set_script(runner_script)
	get_tree().root.add_child.call_deferred(runner)
