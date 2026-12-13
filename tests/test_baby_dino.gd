extends GdToolsTest

## BabyDino behaviour (FR-7, AC-2/AC-4 headless half): per-species
## baby scale lands near 1 m, rigged species play Idle/Walk clips,
## clip-less babies use the procedural fallback without erroring,
## FOLLOW closes distance to a target, SETTLE stays near its anchor,
## and hop() animates then settles back at rest.


func _make_root() -> Node3D:
	var root := Node3D.new()
	add_child(root)
	return root


func _make_baby(root: Node3D, species: String, at: Vector3) -> BabyDino:
	var baby := BabyDino.new(species)
	root.add_child(baby)
	baby.position = at
	return baby


func test_species_scales_land_near_one_metre() -> void:
	var root := _make_root()
	var expectations := {
		"triceratops-base": 0.16,
		"compsognathus-base": 1.0,
		"stegosaurus-base": 0.154,
	}
	for species in expectations:
		var baby := _make_baby(root, species, Vector3.ZERO)
		var measured := baby.scaled_max_dimension()
		assert_gt(measured, 0.8, "%s measured %.3f m" % [species, measured])
		assert_lt(measured, 1.25, "%s measured %.3f m" % [species, measured])
		assert_almost_eq(baby.scale_factor(), float(expectations[species]), 0.001)
		assert_almost_eq(measured, BabyDino.TARGET_MAX_DIMENSION_M, 0.25)


func test_rigged_species_use_clips_unknown_species_falls_back() -> void:
	var root := _make_root()
	var baby := _make_baby(root, "triceratops-base", Vector3.ZERO)
	assert_true(baby.uses_clips())
	assert_eq(baby.current_clip_name(), "Idle")
	var unknown := _make_baby(root, "no-such-species", Vector3.ZERO)
	assert_false(unknown.uses_clips())
	assert_gt(unknown.scaled_max_dimension(), 0.0)
	unknown.set_settle_anchor(Vector3.ZERO)
	unknown.step_behavior(0.05)
	unknown.hop()
	unknown.step_behavior(0.25)


func test_follow_closes_distance_and_turns_toward_target() -> void:
	var root := _make_root()
	var baby := _make_baby(root, "triceratops-base", Vector3.ZERO)
	var target := Node3D.new()
	root.add_child(target)
	target.position = Vector3(6.0, 0.0, 0.0)
	baby.set_follow_target(target)
	assert_true(baby.is_following())
	for i in 20:
		baby.step_behavior(0.05)
	assert_lt(baby.distance_to_follow_target(), 3.5)
	assert_true(baby.is_moving())
	assert_eq(baby.current_clip_name(), "Walk")
	assert_lt(absf(angle_difference(baby.rotation.y, PI * 0.5)), 0.2)
	for i in 60:
		baby.step_behavior(0.05)
	assert_lte(baby.distance_to_follow_target(), baby.follow_stop_distance + 0.2)
	assert_false(baby.is_moving())
	assert_eq(baby.current_clip_name(), "Idle")


func test_follow_without_target_is_safe() -> void:
	var root := _make_root()
	var baby := _make_baby(root, "compsognathus-base", Vector3.ZERO)
	baby.set_follow_target(null)
	baby.step_behavior(0.05)
	assert_false(baby.is_moving())
	assert_lt(baby.distance_to_follow_target(), 0.0)


func test_settle_stays_near_anchor() -> void:
	var root := _make_root()
	var anchor := Vector3(2.0, 0.0, 2.0)
	var baby := _make_baby(root, "stegosaurus-base", anchor)
	baby.nest_spot = 3
	baby.set_settle_anchor(anchor)
	assert_true(baby.is_settled())
	for step_index in 24:
		for i in 5:
			baby.step_behavior(0.05)
		assert_lte(
			baby.distance_to_settle_anchor(),
			baby.settle_radius + 0.05,
			"step %d drifted to %.3f" % [step_index, baby.distance_to_settle_anchor()]
		)


func test_hop_animates_then_settles() -> void:
	var root := _make_root()
	var baby := _make_baby(root, "triceratops-base", Vector3.ZERO)
	var visual := baby.get_node("Visual") as Node3D
	assert_false(baby.is_hopping())
	baby.hop()
	assert_true(baby.is_hopping())
	baby.step_behavior(0.2)
	assert_gt(visual.position.y, 0.2)
	assert_ne(visual.rotation.z, 0.0)
	baby.step_behavior(0.2)
	baby.step_behavior(0.2)
	assert_false(baby.is_hopping())
	assert_almost_eq(visual.position.y, 0.0, 0.001)
	assert_almost_eq(visual.rotation.z, 0.0, 0.001)


func test_highlight_ring_is_steady_and_toggles() -> void:
	var root := _make_root()
	var baby := _make_baby(root, "compsognathus-base", Vector3.ZERO)
	var ring := baby.get_node("HighlightRing") as MeshInstance3D
	assert_false(baby.is_highlighted())
	assert_false(ring.visible)
	baby.set_highlighted(true)
	assert_true(baby.is_highlighted())
	assert_true(ring.visible)
	for i in 10:
		baby.step_behavior(0.1)
	assert_true(ring.visible)
	baby.set_highlighted(false)
	assert_false(baby.is_highlighted())
	assert_false(ring.visible)
