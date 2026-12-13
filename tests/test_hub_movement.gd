extends GdToolsTest

## FR-3 / FR-4 / AC-2..AC-4: camera-relative heading mapping, smooth turn
## convergence, the yard clamp on all sides and corners, constant-speed
## movement, and Walk/Idle animation-state selection. The pure helpers and
## the off-tree move step are exercised without a running tree.


func test_heading_mapping_is_camera_relative() -> void:
	assert_eq(
		HubTrex.heading_for_input(Vector2.UP),
		Vector3(0.0, 0.0, -1.0),
		"stick up must walk away from the camera toward -Z"
	)
	assert_eq(
		HubTrex.heading_for_input(Vector2.DOWN),
		Vector3(0.0, 0.0, 1.0),
		"stick down must walk toward the camera at +Z"
	)
	assert_eq(
		HubTrex.heading_for_input(Vector2.RIGHT),
		Vector3(1.0, 0.0, 0.0),
		"stick right must walk toward +X"
	)
	assert_eq(
		HubTrex.heading_for_input(Vector2.LEFT),
		Vector3(-1.0, 0.0, 0.0),
		"stick left must walk toward -X"
	)
	var diagonal := HubTrex.heading_for_input(Vector2(1.0, -1.0))
	assert_almost_eq(diagonal.length(), 1.0, 0.001, "diagonal heading must be normalized")
	assert_eq(
		HubTrex.heading_for_input(Vector2(0.1, 0.0)), Vector3.ZERO, "sub-deadzone input must stop"
	)
	assert_eq(
		HubTrex.heading_for_input(Vector2.ZERO), Vector3.ZERO, "no input must stop the T. rex"
	)


func test_input_vector_from_strengths() -> void:
	assert_eq(
		HubTrex.input_vector_from_strengths(1.0, 0.0, 0.0, 0.0),
		Vector2.LEFT,
		"left strength alone must point left"
	)
	assert_eq(
		HubTrex.input_vector_from_strengths(0.0, 0.0, 1.0, 0.0),
		Vector2.UP,
		"up strength alone must point up"
	)
	assert_eq(
		HubTrex.input_vector_from_strengths(1.0, 1.0, 0.5, 0.5),
		Vector2.ZERO,
		"opposing strengths must cancel"
	)


func test_yaw_for_heading_faces_model_along_heading() -> void:
	# The T. rex model faces +Z locally (Head bone global rest z +2.50).
	assert_almost_eq(
		HubTrex.yaw_for_heading(Vector3(0.0, 0.0, 1.0)), 0.0, 0.001, "+Z heading needs no yaw"
	)
	assert_almost_eq(
		HubTrex.yaw_for_heading(Vector3(1.0, 0.0, 0.0)),
		PI * 0.5,
		0.001,
		"+X heading needs a +90 degree yaw"
	)
	assert_almost_eq(
		absf(HubTrex.yaw_for_heading(Vector3(0.0, 0.0, -1.0))),
		PI,
		0.001,
		"-Z heading needs a 180 degree yaw"
	)


func test_turn_toward_yaw_converges_without_overshoot() -> void:
	assert_almost_eq(
		HubTrex.turn_toward_yaw(0.0, PI * 0.5, 0.1), 0.1, 0.0001, "one step turns at most max_step"
	)
	assert_almost_eq(
		HubTrex.turn_toward_yaw(0.0, 0.05, 1.0), 0.05, 0.0001, "turn must not overshoot the target"
	)
	assert_almost_eq(
		HubTrex.turn_toward_yaw(0.0, -PI * 0.5, 0.1),
		-0.1,
		0.0001,
		"negative turns go the short way"
	)
	# Shortest arc across the +/-PI seam: from 3.0 to -3.0 the short way is
	# increasing yaw through PI, not a long sweep back through 0.
	var wrapped := HubTrex.turn_toward_yaw(3.0, -3.0, 0.5)
	assert_true(wrapped > 3.0, "turn across the seam must take the shortest arc")


func test_clamp_to_yard_on_all_sides_and_corners() -> void:
	var half := HubTrex.YARD_HALF_EXTENTS
	assert_eq(
		HubTrex.clamp_to_yard(Vector3(999.0, 0.0, 0.0)),
		Vector3(half.x, 0.0, 0.0),
		"+X side must clamp"
	)
	assert_eq(
		HubTrex.clamp_to_yard(Vector3(-999.0, 0.0, 0.0)),
		Vector3(-half.x, 0.0, 0.0),
		"-X side must clamp"
	)
	assert_eq(
		HubTrex.clamp_to_yard(Vector3(0.0, 0.0, 999.0)),
		Vector3(0.0, 0.0, half.y),
		"+Z side must clamp"
	)
	assert_eq(
		HubTrex.clamp_to_yard(Vector3(0.0, 0.0, -999.0)),
		Vector3(0.0, 0.0, -half.y),
		"-Z side must clamp"
	)
	assert_eq(
		HubTrex.clamp_to_yard(Vector3(999.0, 3.0, -999.0)),
		Vector3(half.x, 3.0, -half.y),
		"corners clamp on both axes and y passes through"
	)
	assert_eq(
		HubTrex.clamp_to_yard(Vector3(1.0, 0.0, 1.0)),
		Vector3(1.0, 0.0, 1.0),
		"inside positions stay unchanged"
	)


func test_move_step_advances_at_constant_speed_and_turns() -> void:
	var trex := HubTrex.new()
	trex.move_with_input(Vector2(0.0, -1.0), 0.5)
	assert_almost_eq(
		trex.position.z, -HubTrex.WALK_SPEED * 0.5, 0.001, "half a second up walks 1.5 m toward -Z"
	)
	assert_almost_eq(
		absf(trex.rotation.y),
		HubTrex.TURN_SPEED * 0.5,
		0.001,
		"the turn is rate-limited toward the -Z heading"
	)
	assert_true(trex.is_moving(), "moving input must select the moving state")
	trex.move_with_input(Vector2.ZERO, 0.5)
	assert_false(trex.is_moving(), "released input must select the stopped state")
	trex.free()


func test_move_step_turn_converges_to_heading() -> void:
	var trex := HubTrex.new()
	for _step in 120:
		trex.move_with_input(Vector2.RIGHT, 1.0 / 60.0)
	assert_almost_eq(trex.rotation.y, PI * 0.5, 0.01, "repeated steps converge facing +X")
	trex.free()


func test_move_step_clamps_inside_yard() -> void:
	var trex := HubTrex.new()
	trex.position = Vector3(HubTrex.YARD_HALF_EXTENTS.x - 0.1, 0.0, 0.0)
	for _step in 60:
		trex.move_with_input(Vector2.RIGHT, 1.0 / 60.0)
	assert_almost_eq(
		trex.position.x,
		HubTrex.YARD_HALF_EXTENTS.x,
		0.001,
		"walking into the fence side clamps at the yard edge"
	)
	trex.free()


func test_animation_state_selection() -> void:
	assert_eq(HubTrex.animation_for_moving(true), "Walk", "moving must select Walk")
	assert_eq(HubTrex.animation_for_moving(false), "Idle", "stopped must select Idle")


func test_physics_process_reads_input_actions() -> void:
	var trex := HubTrex.new()
	Input.action_press("move_right")
	trex._physics_process(0.25)
	Input.action_release("move_right")
	assert_almost_eq(
		trex.position.x,
		HubTrex.WALK_SPEED * 0.25,
		0.001,
		"a pressed move_right action must walk the T. rex +X"
	)
	assert_true(trex.is_moving(), "pressed input must select the moving state")
	Input.action_press("move_left")
	Input.action_press("move_right")
	trex._physics_process(0.25)
	Input.action_release("move_left")
	Input.action_release("move_right")
	assert_false(trex.is_moving(), "opposing actions must cancel to a stop")
	trex.free()


func test_setup_runtime_without_player_is_no_op() -> void:
	var trex := HubTrex.new()
	trex._ready()
	assert_true(trex.animation_player == null, "_ready without a model must be a no-op")
	trex.setup_runtime()
	assert_true(trex.animation_player == null, "setup_runtime without a player must be a no-op")
	trex.free()


func test_apply_animation_state_with_missing_clip_is_no_op() -> void:
	var trex := HubTrex.new()
	trex.animation_player = AnimationPlayer.new()
	trex.apply_animation_state(true)
	assert_eq(
		String(trex.animation_player.current_animation),
		"",
		"a player without the clip must not start an animation"
	)
	trex.apply_animation_state(false)
	assert_true(trex.is_moving() == false, "the stopped state must still be recorded")
	trex._enable_clip_looping("NoSuchClip")
	trex.animation_player.free()
	trex.free()


func test_apply_animation_state_without_player_is_no_op() -> void:
	var trex := HubTrex.new()
	assert_true(trex.animation_player == null, "a fresh HubTrex has no animation player")
	trex.apply_animation_state(true)
	trex.apply_animation_state(false)
	assert_true(trex.animation_player == null, "state selection without a player must be a no-op")
	trex.free()
