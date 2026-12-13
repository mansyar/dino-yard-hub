extends Node

## Dev capture tool: loads the hub scene as a child, waits for a few frames,
## saves the viewport as a PNG, and quits. Run the capture scene windowed:
##   godot --path . res://tools/capture_hub.tscn --resolution 1280x720 -- capture=res://.../out.png
## The output path comes from the `capture=` user arg; defaults to
## res://capture.png.

const DEFAULT_OUT := "res://capture.png"
const HUB_SCENE := "res://scenes/hub.tscn"
const SETTLE_SECONDS := 2.0


func _ready() -> void:
	_run()


func _run() -> void:
	var out_path := DEFAULT_OUT
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("capture="):
			out_path = arg.trim_prefix("capture=")
	var packed := load(HUB_SCENE) as PackedScene
	if packed == null:
		printerr("capture_hub: could not load ", HUB_SCENE)
		get_tree().quit(1)
		return
	var hub := packed.instantiate()
	add_child(hub)
	await get_tree().create_timer(SETTLE_SECONDS).timeout
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	if image == null or image.is_empty():
		printerr("capture_hub: viewport image is empty")
		get_tree().quit(1)
		return
	var error := image.save_png(out_path)
	if error != OK:
		printerr("capture_hub: save_png failed with error ", error, " for ", out_path)
		get_tree().quit(1)
		return
	print("capture_hub: saved ", out_path, " (", image.get_width(), "x", image.get_height(), ")")
	get_tree().quit(0)
