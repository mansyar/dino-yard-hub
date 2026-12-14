extends GdToolsTest

## Nest corner (FR-3 / FR-4): the hub builds a 12-spot nest corner inside
## the fence from hub-placements.json, spawns one settled BabyDino per
## saved baby at its saved spot, and answers a walk-up press with a hop,
## mirroring the door interaction pattern.

const HUB_SCENE_PATH := "res://scenes/hub.tscn"
const HUB_PLACEMENTS_PATH := "res://assets/polyfork/prehistoric-valley/hub-placements.json"


func test_nest_spots_sit_inside_fence_and_reachable_from_clamp() -> void:
	for index in SaveService.MAX_BABIES:
		var spot := Hub.nest_spot_position(index)
		assert_true(
			Hub.within_half_extents(spot, Hub.FENCE_HALF_EXTENTS),
			"nest spot %d must sit inside the fence" % index
		)
		var clamped := Vector3(
			clampf(spot.x, -HubTrex.YARD_HALF_EXTENTS.x, HubTrex.YARD_HALF_EXTENTS.x),
			0.0,
			clampf(spot.z, -HubTrex.YARD_HALF_EXTENTS.y, HubTrex.YARD_HALF_EXTENTS.y)
		)
		assert_true(
			clamped.distance_to(spot) <= Hub.BABY_INTERACT_RANGE,
			"nest spot %d must be reachable from the playable clamp" % index
		)


func test_hub_placements_nest_section_matches_grid_and_fence() -> void:
	var data := _read_json(HUB_PLACEMENTS_PATH)
	assert_false(data.is_empty(), "hub placements JSON must parse")
	if data.is_empty():
		return
	var spots = data.get("nest_spots", [])
	assert_eq(
		spots.size(), SaveService.MAX_BABIES, "the nest grid must hold one spot per saved baby"
	)
	for entry_value in spots:
		assert_true(entry_value is Dictionary, "each nest spot entry must be an object")
		if not (entry_value is Dictionary):
			continue
		var entry := entry_value as Dictionary
		var index := int(entry.get("index", -1))
		var expected := Hub.nest_spot_position(index)
		var position = entry.get("position", [])
		assert_true(
			position is Array and position.size() == 3,
			"nest spot %d must carry a 3D position" % index
		)
		if position is Array and position.size() == 3:
			var actual := Vector3(float(position[0]), float(position[1]), float(position[2]))
			assert_true(
				actual.distance_to(expected) < 0.001,
				"nest spot %d in JSON must match the Hub grid" % index
			)
	var props = data.get("nest_props", [])
	assert_eq(props.size(), 2, "the nest corner must frame itself with two nest props")
	for entry_value in props:
		if entry_value is Dictionary:
			var entry := entry_value as Dictionary
			assert_eq(
				str(entry.get("asset_id", "")),
				"dinosaur-nest-2be2b8",
				"nest props must be the manifested nest GLB"
			)
			var position = entry.get("position", [])
			if position is Array and position.size() == 3:
				var spot := Vector3(float(position[0]), float(position[1]), float(position[2]))
				assert_true(
					Hub.within_half_extents(spot, Hub.FENCE_HALF_EXTENTS),
					"nest props must sit inside the fence with the corner"
				)


func test_build_hub_builds_empty_nest_corner_for_fresh_profile() -> void:
	var hub := _instantiate_hub()
	if hub == null:
		return
	hub.build_hub()
	var nest := hub.get_node_or_null(Hub.NEST_NODE)
	assert_not_null(nest, "build_hub must create the nest corner")
	if nest != null:
		var markers := nest.get_node_or_null(Hub.NEST_MARKERS_NODE)
		assert_not_null(markers, "the nest corner must mark every spot")
		if markers != null:
			assert_eq(markers.get_child_count(), SaveService.MAX_BABIES, "one marker per nest spot")
		var props := nest.get_node_or_null(Hub.NEST_PROPS_NODE)
		assert_not_null(props, "the nest corner must spawn its manifested props")
		if props != null:
			assert_eq(props.get_child_count(), 2, "both nest props must spawn")
	assert_eq(hub.nest_babies.size(), 0, "a fresh profile must yield an empty nest")
	hub.free()


func test_build_hub_loads_saved_babies_settled_at_saved_spots() -> void:
	var path := _temp_profile_path()
	var service := SaveService.new(path)
	assert_true(service.add_baby_for_lesson(1), "seeding lesson 1 baby must succeed")
	assert_true(service.add_baby_for_lesson(2), "seeding lesson 2 baby must succeed")
	var hub := _instantiate_hub()
	if hub == null:
		return
	hub.save_profile_path = path
	hub.build_hub()
	assert_eq(hub.nest_babies.size(), 2, "one settled baby per saved record")
	if hub.nest_babies.size() == 2:
		var first := hub.nest_babies[0]
		assert_eq(first.species_id, "triceratops-base", "spot 0 must hold the lesson 1 species")
		assert_eq(first.nest_spot, 0, "the first saved baby keeps spot 0")
		assert_true(first.is_settled(), "nest babies must settle at their spot")
		assert_true(
			first.position.distance_to(Hub.nest_spot_position(0)) < 0.001,
			"the baby must spawn at its saved spot"
		)
		var second := hub.nest_babies[1]
		assert_eq(second.species_id, "compsognathus-base", "spot 1 must hold the lesson 2 species")
		assert_eq(second.nest_spot, 1, "the second saved baby keeps spot 1")
	hub.free()


func test_walk_up_press_hops_nearest_baby() -> void:
	var hub := _build_hub_with_babies(1)
	if hub == null:
		return
	var baby := hub.nest_babies[0]
	var near := baby.position + Vector3(1.0, 0.0, 0.0)
	assert_true(hub.selected_baby_for(near) == baby, "the baby in range must be selected")
	assert_true(hub.interact_with_nearest_baby(near), "a walk-up press must be answered")
	assert_true(baby.is_hopping(), "the pressed baby must hop")
	assert_true(baby.is_highlighted(), "the pressed baby must stay highlighted in range")
	hub.step_interaction(BabyDino.HOP_DURATION + 0.1, Vector3(-9.0, 0.0, -5.0))
	assert_false(baby.is_hopping(), "the hop must finish")
	assert_false(baby.is_highlighted(), "leaving range must clear the highlight")
	assert_false(
		hub.interact_with_nearest_baby(Vector3(-9.0, 0.0, -5.0)), "no baby in range, no hop"
	)
	hub.free()


func test_step_interaction_settles_babies_near_their_spots() -> void:
	var hub := _build_hub_with_babies(2)
	if hub == null:
		return
	for step in 120:
		hub.step_interaction(1.0 / 60.0, Vector3(-9.0, 0.0, -5.0))
	for baby in hub.nest_babies:
		assert_true(
			baby.distance_to_settle_anchor() <= BabyDino.SETTLE_RADIUS + 0.05,
			"settled babies must stay near their nest spot"
		)
	hub.free()


func test_step_interaction_settle_transitions_are_calm_in_real_hub() -> void:
	# R6: in the real hub the old settle strobed Walk/Idle ~40/s.
	# Twelve seconds of hub stepping must stay calm with real idle
	# dwells (the hub drives each baby exactly once per frame).
	var hub := _build_hub_with_babies(2)
	if hub == null:
		return
	var prev: Array = []
	var run_len: Array = []
	var transitions: Array = []
	var idle_runs: Array = []
	for baby in hub.nest_babies:
		prev.append(baby.is_moving())
		run_len.append(0)
		transitions.append(0)
		idle_runs.append([])
	for step in 720:
		hub.step_interaction(1.0 / 60.0, Vector3(-9.0, 0.0, -5.0))
		for i in hub.nest_babies.size():
			var baby := hub.nest_babies[i] as BabyDino
			var moving := baby.is_moving()
			if moving != bool(prev[i]):
				transitions[i] = int(transitions[i]) + 1
				if not bool(prev[i]) and int(run_len[i]) > 0:
					idle_runs[i].append(float(int(run_len[i])) / 60.0)
				run_len[i] = 0
			run_len[i] = int(run_len[i]) + 1
			prev[i] = moving
	for i in hub.nest_babies.size():
		var baby := hub.nest_babies[i] as BabyDino
		assert_lte(
			int(transitions[i]),
			24,
			(
				"%s hub settle transitions %d in 12 s (ceiling 2/s)"
				% [baby.species_id, int(transitions[i])]
			)
		)
		assert_gt(idle_runs[i].size(), 1, "%s must complete hub idle dwells" % baby.species_id)
		for dwell in idle_runs[i]:
			assert_gte(
				float(dwell),
				BabyDino.SETTLE_MIN_IDLE_S - 2.0 / 60.0,
				"%s hub idle dwell %.3f below the minimum" % [baby.species_id, float(dwell)]
			)
	hub.free()


func _build_hub_with_babies(count: int) -> Hub:
	var path := _temp_profile_path()
	var service := SaveService.new(path)
	for lesson in range(1, count + 1):
		service.add_baby_for_lesson(lesson)
	var hub := _instantiate_hub()
	if hub == null:
		return null
	hub.save_profile_path = path
	hub.build_hub()
	return hub


func _instantiate_hub() -> Hub:
	var packed_scene := load(HUB_SCENE_PATH) as PackedScene
	assert_not_null(packed_scene, "hub scene must load: %s" % HUB_SCENE_PATH)
	if packed_scene == null:
		return null
	var hub := packed_scene.instantiate() as Hub
	assert_not_null(hub, "hub scene must instantiate as Hub")
	hub.save_profile_path = _temp_profile_path()
	return hub


func _temp_profile_path() -> String:
	## Fresh empty profile per test so nothing touches the real save.
	var path := "user://test_nest_%d_%d.json" % [Time.get_ticks_msec(), randi() % 1000000]
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	return path


func _read_json(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var json := JSON.new()
	assert_eq(json.parse(file.get_as_text()), OK, "JSON must parse: %s" % path)
	file.close()
	if json.data is Dictionary:
		return json.data as Dictionary
	return {}
