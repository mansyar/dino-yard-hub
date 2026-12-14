extends GdToolsTest

## Review-fix regressions for track 20261214-nest-persistence (Phase R7):
## F1 -- a durable profile supersedes the session unlock statics on
## attach, so reset_profile() followed by a rebuild cannot resurrect
## lessons 2/3 from the statics; F2 -- a hatch whose save fails still
## spawns its following baby, because the baby is recorded in memory
## before saving. Every profile here is a temporary user:// path, and
## the real player profile is never touched (NFR-2).


func test_reset_then_rebuild_does_not_resurrect_unlocked_lesson() -> void:
	var path := _temp_profile_path()
	ProgramCards.reset_session_unlocks_for_tests()
	var station := _bare_station(path)
	station._start_celebration()
	assert_true(station.cards_state.is_unlocked(2), "the celebration must unlock lesson 2")
	assert_true(
		station.cards_state.save_service.is_lesson_unlocked(2),
		"the celebration unlock must reach the profile"
	)
	assert_true(
		station.cards_state.save_service.reset_profile(), "the reset must persist the fresh profile"
	)
	station.free()
	var rebuilt := _bare_station(path)
	assert_false(
		rebuilt.cards_state.is_unlocked(2),
		"a durable reset profile must supersede the session statics"
	)
	assert_true(rebuilt.cards_state.is_unlocked(1), "lesson 1 stays unlocked after the reset")
	assert_eq(
		SaveService.new(path).unlocked_lessons(),
		[1],
		"the profile on disk must still hold only lesson 1 after re-attach"
	)
	rebuilt.free()
	_cleanup(path)


func test_celebration_on_unwritable_profile_still_hatches_following_baby() -> void:
	ProgramCards.reset_session_unlocks_for_tests()
	var station := _bare_station("user://test_review_fix_no_such_dir/profile.json")
	station._start_celebration()
	assert_eq(
		station.cards_state.save_service.baby_count(),
		1,
		"the hatch must record one baby in memory despite the failed save"
	)
	assert_eq(
		BabyDino.station_baby_count(station),
		1,
		"the celebration must spawn exactly one baby despite the failed save"
	)
	var holder := station.get_node_or_null("Babies") as Node3D
	assert_not_null(holder, "the hatched baby needs its Babies holder")
	if holder != null and holder.get_child_count() == 1:
		var baby := holder.get_child(0) as BabyDino
		assert_not_null(baby, "the spawned baby must be a BabyDino")
		if baby != null:
			assert_true(baby.is_following(), "the spawned baby must follow the rex")
			assert_true(baby.is_hopping(), "the spawned baby must play its hatch hop")
	station.free()


func _bare_station(path: String) -> ProgramStation:
	var station := ProgramStation.new()
	station.save_profile_path = path
	station._ready()
	return station


func _cleanup(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _temp_profile_path() -> String:
	## Fresh empty profile per test so nothing touches the real save.
	var path := "user://test_review_fix_%d_%d.json" % [Time.get_ticks_msec(), randi() % 1000000]
	_cleanup(path)
	return path
