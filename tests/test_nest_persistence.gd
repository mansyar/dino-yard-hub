extends GdToolsTest

## Restart persistence and the nest cap (AC-3 / AC-5): a baby hatched at
## the station is saved under its nest spot, a rebuilt hub (a fresh
## process would do the same) loads it settled at that spot, and a full
## nest blocks further hatches without touching the celebration.

const HUB_SCENE_PATH := "res://scenes/hub.tscn"


func test_station_hatch_survives_restart_into_hub_nest() -> void:
	var path := _temp_profile_path()
	var station := _bare_station(path)
	station._start_celebration()
	assert_eq(BabyDino.station_baby_count(station), 1, "lesson completion must hatch one baby")
	var saved := SaveService.new(path).babies()
	assert_eq(saved.size(), 1, "the hatch must persist one baby record")
	if saved.size() == 1:
		assert_eq(int(saved[0].get("nest_spot", -1)), 0, "the first baby takes nest spot 0")
		assert_eq(
			str(saved[0].get("species", "")),
			"triceratops-base",
			"the saved species must be the lesson 1 baby"
		)
	station.free()
	var hub := _instantiate_hub(path)
	if hub == null:
		return
	hub.build_hub()
	assert_eq(hub.nest_babies.size(), 1, "the nest must reload the hatched baby after restart")
	if hub.nest_babies.size() == 1:
		var baby := hub.nest_babies[0]
		assert_eq(baby.species_id, "triceratops-base", "the reloaded baby keeps its species")
		assert_eq(baby.nest_spot, 0, "the reloaded baby keeps its spot")
		assert_true(baby.is_settled(), "the reloaded baby settles at its spot")
		assert_true(
			baby.position.distance_to(Hub.nest_spot_position(0)) < 0.001,
			"the reloaded baby stands at spot 0"
		)
	hub.free()


func test_repeated_hatch_adds_one_baby_per_completion() -> void:
	var path := _temp_profile_path()
	var station := _bare_station(path)
	var first := BabyDino.hatch_following(station)
	var second := BabyDino.hatch_following(station)
	assert_not_null(first, "a replayed completion must hatch again")
	assert_not_null(second, "a second replay must hatch again")
	assert_eq(BabyDino.station_baby_count(station), 2, "each completion adds one baby")
	assert_eq(SaveService.new(path).babies().size(), 2, "both replay babies must persist")
	station.free()


func test_hub_rebuild_from_same_profile_restores_every_baby() -> void:
	var path := _temp_profile_path()
	var service := SaveService.new(path)
	service.add_baby_for_lesson(1)
	service.add_baby_for_lesson(3)
	var first_hub := _instantiate_hub(path)
	if first_hub == null:
		return
	first_hub.build_hub()
	assert_eq(first_hub.nest_babies.size(), 2, "the first build must load both saved babies")
	first_hub.free()
	var second_hub := _instantiate_hub(path)
	if second_hub == null:
		return
	second_hub.build_hub()
	assert_eq(
		second_hub.nest_babies.size(), 2, "a rebuilt hub must restore both babies from the profile"
	)
	if second_hub.nest_babies.size() == 2:
		assert_eq(
			second_hub.nest_babies[0].species_id,
			"triceratops-base",
			"spot 0 baby must keep its species across rebuilds"
		)
		assert_eq(
			second_hub.nest_babies[1].species_id,
			"stegosaurus-base",
			"spot 1 baby must keep its species across rebuilds"
		)
	second_hub.free()


func test_full_nest_blocks_station_hatch() -> void:
	var path := _temp_profile_path()
	var service := SaveService.new(path)
	for index in SaveService.MAX_BABIES:
		assert_true(
			service.add_baby_for_lesson(1 + (index % 3)),
			"seeding baby %d must succeed below the cap" % index
		)
	assert_false(service.add_baby_for_lesson(1), "the thirteenth baby must not fit the nest")
	var station := _bare_station(path)
	station._start_celebration()
	assert_eq(
		BabyDino.station_baby_count(station), 0, "a full nest must hatch nothing at the station"
	)
	assert_eq(
		SaveService.new(path).babies().size(),
		SaveService.MAX_BABIES,
		"the blocked hatch must not change the saved nest"
	)
	assert_true(
		BabyDino.hatch_following(station) == null,
		"a direct hatch request at the cap must be refused"
	)
	station.free()


func test_hub_loads_a_full_nest_of_twelve_settled_babies() -> void:
	var path := _temp_profile_path()
	var service := SaveService.new(path)
	for index in SaveService.MAX_BABIES:
		service.add_baby_for_lesson(1 + (index % 3))
	var hub := _instantiate_hub(path)
	if hub == null:
		return
	hub.build_hub()
	assert_eq(hub.nest_babies.size(), SaveService.MAX_BABIES, "all twelve babies must load")
	var seen_spots := {}
	for baby in hub.nest_babies:
		assert_true(baby.is_settled(), "every nest baby must settle")
		assert_false(seen_spots.has(baby.nest_spot), "no two babies may share a spot")
		seen_spots[baby.nest_spot] = true
		assert_true(
			BabyDino.GLB_PATHS.has(baby.species_id), "every saved species must be a manifested baby"
		)
	hub.free()


func _bare_station(path: String) -> ProgramStation:
	var station := ProgramStation.new()
	station.save_profile_path = path
	station._ready()
	return station


func _instantiate_hub(path: String) -> Hub:
	var packed_scene := load(HUB_SCENE_PATH) as PackedScene
	assert_not_null(packed_scene, "hub scene must load: %s" % HUB_SCENE_PATH)
	if packed_scene == null:
		return null
	var hub := packed_scene.instantiate() as Hub
	assert_not_null(hub, "hub scene must instantiate as Hub")
	hub.save_profile_path = path
	return hub


func _temp_profile_path() -> String:
	## Fresh empty profile per test so nothing touches the real save.
	var path := "user://test_persist_%d_%d.json" % [Time.get_ticks_msec(), randi() % 1000000]
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	return path
