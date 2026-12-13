extends Node

## Entry-path capture runner: loads the hub, teleports the rex to the
## PROGRAM door, triggers the real door interaction (which changes the
## scene to the station), then saves the station planning view and a
## GO run in progress as PNGs. Output directory comes from the
## `capture_dir=` user arg; defaults to the track verification folder.

const DEFAULT_DIR := "res://conductor/tracks/20261214-program-a-dino/verification"
const HUB_SCENE := "res://scenes/hub.tscn"
const SETTLE_SECONDS := 1.5
const WAIT_FRAMES := 900

var _out_dir := DEFAULT_DIR


func _ready() -> void:
	_run()


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("capture_dir="):
			_out_dir = arg.trim_prefix("capture_dir=")
	var packed := load(HUB_SCENE) as PackedScene
	if packed == null:
		printerr("capture_entry: could not load ", HUB_SCENE)
		get_tree().quit(1)
		return
	var hub := packed.instantiate() as Hub
	add_child(hub)
	await _settle(SETTLE_SECONDS)
	var trex := hub.get_node_or_null(Hub.TREX_NODE) as Node3D
	if trex == null:
		printerr("capture_entry: hub has no ", Hub.TREX_NODE)
		get_tree().quit(1)
		return
	var door_position := HubDoor.door_position_for_index(0)
	trex.position = door_position
	hub.refresh_door_highlights(trex.position)
	print("capture_entry: rex teleported to PROGRAM door at ", door_position)
	var interacted := hub.interact_with_nearest_door(trex.position)
	print("capture_entry: interact_with_nearest_door -> ", interacted)
	if not interacted:
		printerr("capture_entry: door interaction did not respond")
		get_tree().quit(1)
		return
	var station := await _wait_for_station()
	if station == null:
		printerr("capture_entry: station scene never became current")
		get_tree().quit(1)
		return
	print("capture_entry: station scene is current")
	await _settle(SETTLE_SECONDS)
	var ok := await _shoot("entry-station-planning.png")
	if ok:
		station.start_run()
		station.advance_run(ProgramStation.STEP_DURATION * 1.45)
		ok = await _shoot("entry-station-run.png")
	get_tree().quit(0 if ok else 1)


func _wait_for_station() -> ProgramStation:
	for frame in WAIT_FRAMES:
		await get_tree().process_frame
		if get_tree().current_scene is ProgramStation:
			return get_tree().current_scene as ProgramStation
	return null


func _settle(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw


func _shoot(file_name: String) -> bool:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	if image == null or image.is_empty():
		printerr("capture_entry: viewport image is empty for ", file_name)
		get_tree().quit(1)
		return false
	if image.get_width() != 1280 or image.get_height() != 720:
		image.resize(1280, 720, Image.INTERPOLATE_LANCZOS)
	var out_path := _out_dir + "/" + file_name
	var error := image.save_png(out_path)
	if error != OK:
		printerr("capture_entry: save_png failed with error ", error, " for ", out_path)
		get_tree().quit(1)
		return false
	print("capture_entry: saved ", file_name, " (", image.get_width(), "x", image.get_height(), ")")
	return true
