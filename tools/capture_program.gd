extends Node

## Dev capture tool: loads the Program-a-Dino station as a child, poses it
## through its own testable methods (planning views, mid-run steps, the
## lesson-3 jump over the log, a mid-bonk bump, and the egg celebration),
## saves the viewport as PNGs, and quits. Run the capture scene windowed:
##   godot --path . res://tools/capture_program.tscn --resolution 1280x720
## Output directory comes from the `capture_dir=` user arg; defaults to the
## track verification folder.

const DEFAULT_DIR := "res://conductor/tracks/20261214-program-a-dino/verification"
const STATION_SCENE := "res://scenes/program_a_dino.tscn"
const SETTLE_SECONDS := 1.5

var _out_dir := DEFAULT_DIR


func _ready() -> void:
	_run()


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("capture_dir="):
			_out_dir = arg.trim_prefix("capture_dir=")
	var packed := load(STATION_SCENE) as PackedScene
	if packed == null:
		printerr("capture_program: could not load ", STATION_SCENE)
		get_tree().quit(1)
		return
	var station := packed.instantiate() as ProgramStation
	add_child(station)
	await _settle(SETTLE_SECONDS)
	var ok := await _shoot(station, "planning-lesson1.png")
	if ok:
		station.start_run()
		station.advance_run(ProgramStation.STEP_DURATION * 1.45)
		ok = await _shoot(station, "run-mid-walk.png")
	if ok:
		# From the mid-walk pose, 1.685s lands near the celebration wiggle peak
		# (0.29s into the celebration, where the nest rock is near its max).
		station.advance_run(1.685)
		ok = await _shoot(station, "egg-celebration.png")
	if ok:
		station.advance_run(10.0)
		station.select_lesson(2)
		_apply_solution(station, 2)
		station.start_run()
		station.advance_run(10.0)
		station.advance_run(10.0)
		station.select_lesson(3)
		ok = await _shoot(station, "planning-lesson3.png")
	if ok:
		_apply_solution(station, 3)
		station.start_run()
		station.advance_run(ProgramStation.STEP_DURATION * 1.45)
		ok = await _shoot(station, "run-jump-log.png")
	if ok:
		station.advance_run(10.0)
		station.advance_run(10.0)
		station.select_lesson(2)
		station.start_run()
		station.advance_run(ProgramStation.STEP_DURATION * 2.5)
		ok = await _shoot(station, "run-bonk.png")
	get_tree().quit(0 if ok else 1)


func _apply_solution(station: ProgramStation, number: int) -> void:
	var lesson := ProgramLessons.get_lesson(number)
	var solution: Array = lesson["solution"]
	for index in solution.size():
		station.set_card(index, int(solution[index]))


func _settle(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw


func _shoot(station: ProgramStation, file_name: String) -> bool:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	if image == null or image.is_empty():
		printerr("capture_program: viewport image is empty for ", file_name)
		get_tree().quit(1)
		return false
	if image.get_width() != 1280 or image.get_height() != 720:
		image.resize(1280, 720, Image.INTERPOLATE_LANCZOS)
	var out_path := _out_dir + "/" + file_name
	var error := image.save_png(out_path)
	if error != OK:
		printerr("capture_program: save_png failed with error ", error, " for ", out_path)
		get_tree().quit(1)
		return false
	print(
		"capture_program: saved ", file_name, " (", image.get_width(), "x", image.get_height(), ")"
	)
	return station != null
