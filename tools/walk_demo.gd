extends SceneTree

## R5 judgeable walk capture tool (not shipped gameplay).
##
## Usage:
##   godot --path . -s tools/walk_demo.gd --write-movie <out.avi> \
##       --fixed-fps 60 --resolution 960x540 -- \
##       --mode=fixed-line --speed=1.5 --frames=600
##   godot --path . -s tools/walk_demo.gd --write-movie <out.avi> \
##       --fixed-fps 60 --resolution 960x540 -- \
##       --mode=station --frames=900
##   godot --path . -s tools/walk_demo.gd --write-movie <out.avi> \
##       --fixed-fps 60 --resolution 960x540 -- \
##       --mode=hub --frames=600 [--zoom=2]
##
## hub (R6): the real hub scene with a seeded temp profile (3 babies,
## spots 0/1/2), camera framed on the nest corner; the hub drives its
## own settle stepping in-tree, so the demo never steps manually.
## --zoom>1 moves the camera closer by that factor.
## fixed-line: triceratops baby chases a target that moves slightly
## faster, side-on tracking camera, 1 m ground strips, on-screen
## readout (frame counter, follow speed, walk_speed_scale, clip
## cycles/s, clip name). station: drives the real ProgramStation
## through GO1, editing catch-up and a second GO, using the station
## follow camera.

const DT := 1.0 / 60.0
const TARGET_LEAD_SPEED := 0.35

var _mode := "fixed-line"
var _speed := -1.0
var _frames := 600
var _frame := 0
var _baby: BabyDino
var _target: Node3D
var _camera: Camera3D
var _station: ProgramStation
var _corner: Label3D
var _above: Label3D
var _second_go_done := false
var _station_started := false
var _hub: Hub
var _zoom := 1.0
var _hub_framed := false


func _init() -> void:
	DisplayServer.window_set_size(Vector2i(960, 540))
	_parse_args()
	if _mode == "station":
		_build_station_mode()
	elif _mode == "hub":
		_build_hub_mode()
	else:
		_build_fixed_line_mode()


func _parse_args() -> void:
	for arg in OS.get_cmdline_user_args():
		var text := str(arg)
		if text.begins_with("--mode="):
			_mode = text.trim_prefix("--mode=")
		elif text.begins_with("--speed="):
			_speed = float(text.trim_prefix("--speed="))
		elif text.begins_with("--frames="):
			_frames = int(text.trim_prefix("--frames="))
		elif text.begins_with("--zoom="):
			_zoom = maxf(float(text.trim_prefix("--zoom=")), 0.25)
		# --out-dir=/--prefix= accepted for brief compatibility; the
		# caller controls the movie path via --write-movie directly.


func _make_label(pixel_size: float, font_size: int) -> Label3D:
	var label := Label3D.new()
	label.pixel_size = pixel_size
	label.font_size = font_size
	label.modulate = Color(1.0, 1.0, 0.2)
	label.outline_size = 8
	label.outline_modulate = Color(0.0, 0.0, 0.0)
	label.shaded = false
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	return label


func _build_fixed_line_mode() -> void:
	var holder := Node3D.new()
	root.add_child(holder)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(140.0, 10.0)
	ground.mesh = plane
	ground.position = Vector3(35.0, -0.02, 0.0)
	var ground_mat := StandardMaterial3D.new()
	ground_mat.albedo_color = Color(0.35, 0.65, 0.3)
	ground.material_override = ground_mat
	holder.add_child(ground)
	var strip_mat := StandardMaterial3D.new()
	strip_mat.albedo_color = Color(0.95, 0.95, 0.9)
	for i in range(-10, 95):
		var strip := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.08, 0.02, 5.0)
		strip.mesh = box
		strip.material_override = strip_mat
		strip.position = Vector3(float(i), 0.0, 0.0)
		holder.add_child(strip)
	_baby = BabyDino.new("triceratops-base")
	holder.add_child(_baby)
	_baby.position = Vector3(2.0, 0.0, 0.0)
	if _speed >= 0.0:
		_baby.follow_speed = _speed
	_target = Node3D.new()
	holder.add_child(_target)
	_target.position = Vector3(5.0, 0.0, 0.0)
	var marker := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.16
	ball.height = 0.32
	marker.mesh = ball
	var marker_mat := StandardMaterial3D.new()
	marker_mat.albedo_color = Color(0.9, 0.2, 0.2)
	marker.material_override = marker_mat
	marker.position = Vector3(0.0, 1.1, 0.0)
	_target.add_child(marker)
	_baby.set_follow_target(_target)
	_camera = Camera3D.new()
	holder.add_child(_camera)
	_camera.fov = 50.0
	_camera.current = true
	_corner = _make_label(0.0026, 64)
	_corner.position = Vector3(-2.2, 0.92, -3.0)
	_camera.add_child(_corner)
	_above = _make_label(0.006, 64)
	_above.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	holder.add_child(_above)
	_add_demo_light(holder)


func _add_demo_light(parent: Node3D) -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55.0, -35.0, 0.0)
	sun.light_energy = 1.1
	parent.add_child(sun)
	var env_node := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.55, 0.75, 0.95)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.8, 0.85, 0.9)
	env.ambient_light_energy = 0.7
	env_node.environment = env
	parent.add_child(env_node)


func _build_station_mode() -> void:
	var packed := load("res://scenes/program_a_dino.tscn") as PackedScene
	_station = packed.instantiate() as ProgramStation
	# Set the temp profile before _ready (deferred to first iteration)
	# builds the station, so the demo never touches a real profile.
	var stamp := "%d_%d" % [Time.get_ticks_msec(), randi() % 1000000]
	_station.save_profile_path = "user://r5_walk_demo_%s.json" % stamp
	root.add_child(_station)


func _ensure_station_started() -> void:
	if _station_started:
		return
	_station_started = true
	_camera = _station._camera
	if _camera != null:
		_camera.current = true
		_corner = _make_label(0.009, 56)
		_corner.position = Vector3(-5.9, 2.9, -7.0)
		_camera.add_child(_corner)
	_baby = _station_baby()
	_station.start_run()


func _station_baby() -> BabyDino:
	if _station == null:
		return null
	var holder := _station.get_node_or_null("Babies") as Node3D
	if holder == null or holder.get_child_count() == 0:
		return null
	return holder.get_child(0) as BabyDino


func _build_hub_mode() -> void:
	var packed := load("res://scenes/hub.tscn") as PackedScene
	_hub = packed.instantiate() as Hub
	# Seed a temp profile (one baby per species, spots 0/1/2 on the
	# seeded slots) and set it before _ready builds the hub, so the
	# demo never touches a real profile (same pattern as station mode).
	var stamp := "%d_%d" % [Time.get_ticks_msec(), randi() % 1000000]
	var profile_path := "user://r6_walk_demo_%s.json" % stamp
	var service := SaveService.new(profile_path)
	for lesson in [1, 2, 3]:
		service.add_baby_for_lesson(lesson)
	_hub.save_profile_path = profile_path
	root.add_child(_hub)


func _ensure_hub_framed() -> void:
	if _hub_framed:
		return
	_hub_framed = true
	_camera = _hub.get_node_or_null("Camera3D") as Camera3D
	var focus := Vector3(7.6, 0.3, 2.9)
	if _camera != null:
		# Offset west of south so the placed bamboo south-east of the
		# nest row does not occlude the babies (measured in R6 captures).
		_camera.position = focus + Vector3(-3.4, 3.2, 6.6) / _zoom
		_camera.look_at(focus, Vector3.UP)
		_camera.current = true
	_above = _make_label(0.009, 64)
	_above.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_above.position = focus + Vector3(0.0, 2.1, 0.0)
	root.add_child(_above)


func _process(_delta: float) -> bool:
	if _frame >= _frames:
		return true
	if _mode == "station":
		_ensure_station_started()
		_step_station_frame()
	elif _mode == "hub":
		_ensure_hub_framed()
		# The hub is in-tree, so its own _physics_process steps the
		# settle babies once per fixed frame; manual stepping here
		# would double-drive them. Nothing to advance per frame.
	else:
		_step_fixed_frame()
	_update_readout()
	_frame += 1
	return _frame >= _frames


func _step_fixed_frame() -> void:
	var lead := TARGET_LEAD_SPEED
	_target.position.x += (float(_baby.follow_speed) + lead) * DT
	_baby.step_behavior(DT)
	var focus: Vector3 = _baby.position + Vector3(0.0, 0.5, 0.0)
	_camera.position = _baby.position + Vector3(0.0, 1.5, 4.8)
	_camera.look_at(focus, Vector3.UP)
	if _above != null:
		_above.position = _baby.position + Vector3(0.0, 1.7, 0.0)


func _step_station_frame() -> void:
	# The station is in-tree, so its own _process drives advance_run /
	# editing baby steps with the fixed-fps delta. Only add the second
	# GO press here; manual stepping would double-drive the run.
	if _frame == 420 and not _second_go_done and _station.is_editing():
		_station.start_run()
		_second_go_done = true
	_baby = _station_baby()


func _update_readout() -> void:
	if _mode == "hub" and _hub != null:
		var marks := ""
		for baby in _hub.nest_babies:
			var b := baby as BabyDino
			marks += ("W" if b.is_moving() else "I") + " "
		if _above != null:
			_above.text = "f=%04d hub settle\n%s" % [_frame, marks]
		return
	var follow := 0.0
	var scale := 0.0
	var cycles := 0.0
	var clip := "-"
	var ground := 0.0
	if _baby != null:
		var snap: Dictionary = _baby.gait_snapshot()
		follow = float(_baby.follow_speed)
		scale = float(snap.get("walk_speed_scale", 0.0))
		ground = float(snap.get("ground_speed_m_s", 0.0))
		clip = _baby.current_clip_name()
		var clip_len := float(snap.get("walk_clip_length_s", 1.0))
		clip_len = maxf(clip_len, 0.001)
		cycles = scale / clip_len
	var text := (
		"f=%04d follow %.2f m/s\nground %.2f scale %.3f\n%.2f cyc/s %s"
		% [_frame, follow, ground, scale, cycles, clip]
	)
	if _corner != null:
		_corner.text = text
	if _above != null:
		_above.text = "f=%04d" % _frame
