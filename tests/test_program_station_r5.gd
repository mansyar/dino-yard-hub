extends GdToolsTest

## Program-a-Dino station, R5 replay-staging guards. Split from
## test_program_station.gd because that file sits at the gd-tools
## lint caps (1000 lines / 20 public methods); helpers mirror the
## sibling file's temp-profile station setup exactly.

const STATION_SCENE_PATH := "res://scenes/program_a_dino.tscn"


func _temp_profile_path() -> String:
	var path := "user://test_station_r5_%d_%d.json" % [Time.get_ticks_msec(), randi() % 1000000]
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	return path


func _instantiate_station() -> ProgramStation:
	var packed := load(STATION_SCENE_PATH) as PackedScene
	assert_not_null(packed, "the station scene must load")
	if packed == null:
		return null
	var station := packed.instantiate() as ProgramStation
	assert_not_null(station, "the station scene root must carry ProgramStation")
	station.save_profile_path = _temp_profile_path()
	return station


func _build_station() -> ProgramStation:
	## Fresh unlocks per test; each station gets its own temp save.
	ProgramCards.reset_session_unlocks_for_tests()
	var station := _instantiate_station()
	if station == null:
		return null
	station.build_station()
	return station


func _press_go(station: ProgramStation) -> void:
	assert_eq(
		str(station.cards_state.focused_target().get("kind", "")),
		"card",
		"helper expects focus on a card slot before GO"
	)
	assert_true(
		station.move_focus(station.cards_state.slot_count), "focus must move from cards to GO"
	)
	var result := station.activate_focused()
	assert_eq(str(result.get("action", "")), "go", "pressing GO must start the run")
	assert_true(station.is_running(), "the run must be playing after GO")


func _finish_current_run(station: ProgramStation) -> void:
	station.advance_run(
		ProgramStation.STEP_DURATION * 8.0 + ProgramStation.CELEBRATE_DURATION + 1.0
	)
	assert_false(station.is_running(), "the run must have finished")
	assert_true(station.is_editing(), "editing must resume after the run")


func test_replay_go_stages_hatched_baby_beside_rex_start() -> void:
	# R5 measured pass-through: on a replayed GO the rex teleports to
	# the start tile while the baby is still near the end tile; the
	# rex then bursts through the baby (distance minimum 0.45 m) and
	# the baby idles 48 of 161 move frames. GO must stage the baby
	# beside the rex start instead, outside the restart band.
	var station := _build_station()
	if station == null:
		return
	_press_go(station)
	_finish_current_run(station)
	var holder := station.get_node_or_null("Babies") as Node3D
	assert_not_null(holder, "a hatched baby must exist after the first run")
	if holder == null or holder.get_child_count() == 0:
		station.free()
		return
	var baby := holder.get_child(0) as BabyDino
	assert_not_null(baby, "the hatched station child must be a BabyDino")
	assert_true(station.start_run(), "the replayed GO must start")
	var staged := baby.distance_to_follow_target()
	assert_gt(staged, BabyDino.FOLLOW_RESTART_DISTANCE)
	assert_lt(staged, 3.0, "the baby must be staged beside the rex start, not left at the end")
	station.free()


func test_replay_go_baby_trails_without_pass_through_statue() -> void:
	# R5: after staging, the replayed run's move steps must keep the
	# baby on foot trailing the rex: never closer than the arrival
	# band (pre-fix the rex passed through at 0.45 m) and walking on
	# almost every move frame (pre-fix 113 of 161).
	var station := _build_station()
	if station == null:
		return
	_press_go(station)
	_finish_current_run(station)
	var holder := station.get_node_or_null("Babies") as Node3D
	if holder == null or holder.get_child_count() == 0:
		station.free()
		return
	var baby := holder.get_child(0) as BabyDino
	assert_true(station.start_run(), "the replayed GO must start")
	var min_distance := INF
	var moving_frames := 0
	var frames := 0
	# Lesson 1 is three 0.9 s walk steps; sample every frame of them.
	while frames < 162 and station.is_running():
		station.advance_run(1.0 / 60.0)
		frames += 1
		if baby.is_moving():
			moving_frames += 1
		min_distance = minf(min_distance, baby.distance_to_follow_target())
	assert_gt(frames, 0)
	assert_gt(
		float(moving_frames) / float(maxi(frames, 1)),
		0.9,
		"the staged baby must trail on foot, not statue through the burst"
	)
	assert_gt(min_distance, 1.3, "the rex must never pass through the trailing baby")
	station.free()
