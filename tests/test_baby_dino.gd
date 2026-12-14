extends GdToolsTest

## BabyDino behaviour (FR-7, AC-2/AC-4 headless half; R1 gait): per-
## species baby scale lands near 1.35 m, rigged species play
## Idle/Walk clips with the Walk cadence calibrated to the actual
## ground speed and a distance-locked gait overlay (bob/pitch/roll
## advance by distance travelled, never raw time) in both FOLLOW
## and SETTLE, clip-less babies step with the overlay alone without
## erroring, FOLLOW closes distance to a target, SETTLE stays near
## its anchor, and hop() animates then settles back at rest.


func _make_root() -> Node3D:
	var root := Node3D.new()
	add_child(root)
	return root


func _make_baby(root: Node3D, species: String, at: Vector3) -> BabyDino:
	var baby := BabyDino.new(species)
	root.add_child(baby)
	baby.position = at
	return baby


func test_species_scales_land_near_1_35_metres() -> void:
	var root := _make_root()
	var expectations := {
		"triceratops-base": 0.216,
		"compsognathus-base": 1.35,
		"stegosaurus-base": 0.208,
	}
	for species in expectations:
		var baby := _make_baby(root, species, Vector3.ZERO)
		var measured := baby.scaled_max_dimension()
		assert_gt(measured, 1.1, "%s measured %.3f m" % [species, measured])
		assert_lt(measured, 1.6, "%s measured %.3f m" % [species, measured])
		assert_almost_eq(baby.scale_factor(), float(expectations[species]), 0.001)
		assert_almost_eq(measured, BabyDino.TARGET_MAX_DIMENSION_M, 0.25)
		# Still baby-sized next to the ~7.7 m rex: the 1.35 m target
		# must stay well under 2 m.
		assert_lt(measured, 2.0, "%s no longer baby-sized: %.3f m" % [species, measured])


func test_gait_calibration_helpers() -> void:
	# Stride assumption (R3): one full Walk cycle advances the baby
	# by about two body lengths (STRIDE_FRACTION_OF_BODY_LENGTH =
	# 2.0), ~2.7 m for every species -- the doubled stride calms the
	# FOLLOW cadence from ~2.22 to ~1.11 cycles/s at the old speed.
	# R4 then halved FOLLOW_SPEED itself (3.0 -> 1.5 m/s, dad session
	# 4: translation at ~2.2 body lengths/s still read frantic), so
	# the calibrated FOLLOW scale is now ~0.56 cycles/s.
	for species in ["triceratops-base", "compsognathus-base", "stegosaurus-base"]:
		assert_almost_eq(
			BabyDino.stride_length_for_species(species), 2.7, 0.05, "%s stride" % species
		)
	assert_almost_eq(BabyDino.stride_length_for_species("no-such-species"), 2.7, 0.001)
	# speed_scale = clip_length * ground_speed / stride_length. The
	# R2 Blender-authored Walk clips are 1.0 s on every species.
	assert_almost_eq(
		BabyDino.calibrated_walk_speed_scale(1.0, BabyDino.FOLLOW_SPEED, 2.7), 0.556, 0.01
	)
	assert_almost_eq(BabyDino.calibrated_walk_speed_scale(1.0, 0.8, 2.7), 0.296, 0.01)
	# Unusable inputs fall back to the authored cadence; extremes clamp.
	assert_almost_eq(BabyDino.calibrated_walk_speed_scale(0.0, 3.0, 2.7), 1.0, 0.001)
	assert_almost_eq(BabyDino.calibrated_walk_speed_scale(1.0, 0.0, 2.7), 1.0, 0.001)
	assert_almost_eq(BabyDino.calibrated_walk_speed_scale(1.0, 3.0, 0.0), 1.0, 0.001)
	assert_almost_eq(
		BabyDino.calibrated_walk_speed_scale(1.0, 3.0, 0.1), BabyDino.MAX_WALK_SPEED_SCALE, 0.001
	)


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
	# 40 steps at the R4 FOLLOW_SPEED (1.5 m/s x 0.05 s x 40 = 3.0 m
	# travelled) closes the 6.0 m gap to under 3.5 m and still moving.
	for i in 40:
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


func test_follow_restart_hysteresis_band() -> void:
	# R5: measured station strobe at the 1.40 m stop edge (lesson 2
	# final step: four Walk/Idle flips in five frames while the
	# distance hovered at 1.402-1.418 m). A settled baby inside the
	# restart dead-band must stay settled; only a clear pull-away
	# beyond FOLLOW_RESTART_DISTANCE restarts the walk.
	var root := _make_root()
	var baby := _make_baby(root, "triceratops-base", Vector3.ZERO)
	var target := Node3D.new()
	root.add_child(target)
	target.position = Vector3(6.0, 0.0, 0.0)
	baby.set_follow_target(target)
	for i in 200:
		baby.step_behavior(0.05)
	assert_false(baby.is_moving())
	var settled_x := baby.position.x
	target.position.x = settled_x + 1.50
	for i in 60:
		baby.step_behavior(0.05)
	assert_false(baby.is_moving())
	assert_eq(baby.current_clip_name(), "Idle")
	assert_almost_eq(baby.position.x, settled_x, 0.001)
	target.position.x = settled_x + 1.60
	baby.step_behavior(0.05)
	assert_true(baby.is_moving())


func test_follow_no_strobe_at_stop_edge() -> void:
	# R5 replay of the measured strobe: after arrival, oscillate the
	# target back and forth across the stop edge every frame; the
	# baby must never flicker back to Walk inside the dead-band.
	var root := _make_root()
	var baby := _make_baby(root, "triceratops-base", Vector3.ZERO)
	var target := Node3D.new()
	root.add_child(target)
	target.position = Vector3(6.0, 0.0, 0.0)
	baby.set_follow_target(target)
	for i in 200:
		baby.step_behavior(0.05)
	assert_false(baby.is_moving())
	var settled_x := baby.position.x
	var was_moving := false
	var restarts := 0
	for i in 120:
		var gap := 1.41 if i % 2 == 0 else 1.45
		target.position.x = settled_x + gap
		baby.step_behavior(0.05)
		if baby.is_moving() and not was_moving:
			restarts += 1
		was_moving = baby.is_moving()
	assert_eq(restarts, 0)
	assert_almost_eq(baby.position.x, settled_x, 0.001)


func test_follow_walk_cadence_matches_ground_speed() -> void:
	var root := _make_root()
	# Walk clip lengths: the R2 Blender-authored cycles are 24
	# frames @ 24 fps = 1.0 s on every species.
	var clip_expectations := {
		"triceratops-base": 1.0,
		"compsognathus-base": 1.0,
		"stegosaurus-base": 1.0,
	}
	for species in clip_expectations:
		var baby := _make_baby(root, species, Vector3.ZERO)
		var target := Node3D.new()
		root.add_child(target)
		target.position = Vector3(30.0, 0.0, 0.0)
		baby.set_follow_target(target)
		var visual := baby.get_node("Visual") as Node3D
		var y_min := INF
		var y_max := -INF
		var pitch_min := INF
		var pitch_max := -INF
		for i in 20:
			baby.step_behavior(0.05)
			y_min = minf(y_min, visual.position.y)
			y_max = maxf(y_max, visual.position.y)
			pitch_min = minf(pitch_min, visual.rotation.x)
			pitch_max = maxf(pitch_max, visual.rotation.x)
		assert_true(baby.is_moving(), "%s should be moving" % species)
		assert_eq(baby.current_clip_name(), "Walk")
		var snap := baby.gait_snapshot()
		assert_almost_eq(
			float(snap["walk_clip_length_s"]),
			float(clip_expectations[species]),
			0.1,
			"%s Walk clip length" % species
		)
		# Ground speed is the real FOLLOW advance speed.
		assert_almost_eq(float(snap["ground_speed_m_s"]), BabyDino.FOLLOW_SPEED, 0.05)
		# Cadence invariant: one Walk cycle must cover exactly one
		# stride at this ground speed, i.e.
		# ground_speed * clip_length / speed_scale == stride_length.
		var implied_stride := (
			float(snap["ground_speed_m_s"])
			* float(snap["walk_clip_length_s"])
			/ float(snap["walk_speed_scale"])
		)
		assert_almost_eq(
			implied_stride,
			float(snap["stride_length_m"]),
			float(snap["stride_length_m"]) * 0.05,
			(
				"%s implied stride %.3f vs %.3f"
				% [species, implied_stride, float(snap["stride_length_m"])]
			)
		)
		# R4 cadence band (dad session 4: R3's halved 1.11 cycles/s at
		# 3.0 m/s still read "really fast", because translation at
		# ~2.2 body lengths/s was unchanged and the visible event rate
		# -- clip hips bounce/foot-lift flashes plus the abs-sine bob
		# at twice the phase rate -- ran at ~2.3-4.4/s): at the R4
		# FOLLOW_SPEED the derived cycle rate must land in the calm
		# 0.5-0.65 cycles/s band, and the distance-locked overlay
		# phase advances at the same rate (ground_speed / stride), so
		# the bob/pitch/roll slow in step with the clip.
		var cycles_per_s := float(snap["walk_speed_scale"]) / float(snap["walk_clip_length_s"])
		assert_gte(cycles_per_s, 0.5, "%s FOLLOW cadence %.3f cycles/s" % [species, cycles_per_s])
		assert_lte(cycles_per_s, 0.65, "%s FOLLOW cadence %.3f cycles/s" % [species, cycles_per_s])
		var overlay_cycles_per_s: float = (
			float(snap["ground_speed_m_s"]) / float(snap["stride_length_m"])
		)
		assert_gte(
			overlay_cycles_per_s,
			0.5,
			"%s FOLLOW overlay %.3f cycles/s" % [species, overlay_cycles_per_s]
		)
		assert_lte(
			overlay_cycles_per_s,
			0.65,
			"%s FOLLOW overlay %.3f cycles/s" % [species, overlay_cycles_per_s]
		)
		# R4 guards for the diagnosed defect: the visible bob-peak
		# rate (abs-sine peaks twice per overlay cycle) and the
		# translation rate in body lengths/s must both stay calm at
		# full chase, not just the headline clip cadence.
		var bob_peaks_per_s := 2.0 * overlay_cycles_per_s
		assert_lte(bob_peaks_per_s, 1.3, "%s FOLLOW bob peaks %.3f/s" % [species, bob_peaks_per_s])
		var body_lengths_per_s: float = (
			float(snap["ground_speed_m_s"]) / BabyDino.TARGET_MAX_DIMENSION_M
		)
		assert_lte(
			body_lengths_per_s,
			1.25,
			"%s FOLLOW %.3f body lengths/s" % [species, body_lengths_per_s]
		)
		# The calibrated scale is actually applied to the player.
		var player := _find_animation_player(visual)
		assert_true(player != null, "%s has an AnimationPlayer" % species)
		if player != null:
			assert_almost_eq(player.speed_scale, float(snap["walk_speed_scale"]), 0.01)
		# Distance-locked gait: travelled distance matches the real
		# displacement (20 steps x 0.05 s x FOLLOW_SPEED = 1.5 m at
		# the R4 speed), and the phase is TAU per stride of it.
		var displacement := baby.position.distance_to(Vector3.ZERO)
		assert_almost_eq(float(snap["gait_distance_m"]), displacement, 0.05)
		assert_almost_eq(float(snap["gait_distance_m"]), 20.0 * 0.05 * BabyDino.FOLLOW_SPEED, 0.05)
		assert_almost_eq(
			float(snap["gait_phase"]),
			TAU * float(snap["gait_distance_m"]) / float(snap["stride_length_m"]),
			0.01
		)
		# The visual bob/pitch visibly oscillates while moving.
		assert_gt(y_max - y_min, 0.03, "%s bob range %.3f" % [species, y_max - y_min])
		assert_gt(
			pitch_max - pitch_min, 0.06, "%s pitch range %.3f" % [species, pitch_max - pitch_min]
		)
		# On arrival the baby idles and the overlay returns to rest.
		for i in 400:
			baby.step_behavior(0.05)
		assert_false(baby.is_moving(), "%s should arrive and idle" % species)
		assert_eq(baby.current_clip_name(), "Idle")
		assert_almost_eq(visual.position.y, 0.0, 0.001)
		assert_almost_eq(visual.rotation.x, 0.0, 0.001)


func test_walk_pose_moves_leg_bones_while_following() -> void:
	# R2 regression guard: the played Walk clip must actually drive
	# the leg bones through visible fore/aft swing and foot lift in
	# baby-local space (dad session 2: the old clips moved feet only
	# ~0.16 m fore/aft with ~0.04 m lift at baby scale, which read as
	# sliding). Thresholds sit below the measured R2 travels
	# (0.24-0.43 m fore/aft, 0.087-0.20 m lift) with margin, and above
	# the old clips' baby-scale lift, so a static or faded-out Walk
	# fails here.
	var root := _make_root()
	for species in ["triceratops-base", "compsognathus-base", "stegosaurus-base"]:
		var baby := _make_baby(root, species, Vector3.ZERO)
		var target := Node3D.new()
		root.add_child(target)
		target.position = Vector3(30.0, 0.0, 0.0)
		baby.set_follow_target(target)
		for i in 5:
			baby.step_behavior(0.05)
		assert_true(baby.is_moving(), "%s should be moving" % species)
		assert_eq(baby.current_clip_name(), "Walk")
		var visual := baby.get_node("Visual") as Node3D
		var player := _find_animation_player(visual)
		assert_true(player != null, "%s has an AnimationPlayer" % species)
		var skeleton: Skeleton3D = null
		for node in visual.find_children("*", "Skeleton3D", true, false):
			skeleton = node as Skeleton3D
		assert_true(skeleton != null, "%s has a Skeleton3D" % species)
		if player == null or skeleton == null:
			continue
		var clip_len: float = player.get_animation("Walk").length
		var foot_bones: Array[String] = []
		for bone_index in range(skeleton.get_bone_count()):
			var bone_name := str(skeleton.get_bone_name(bone_index))
			if "Foot" in bone_name:
				foot_bones.append(bone_name)
		assert_gt(foot_bones.size(), 0, "%s has foot bones" % species)
		var inv: Transform3D = baby.global_transform.affine_inverse()
		var min_y := {}
		var max_y := {}
		var min_z := {}
		var max_z := {}
		for b in foot_bones:
			min_y[b] = INF
			max_y[b] = -INF
			min_z[b] = INF
			max_z[b] = -INF
		for k in 9:
			player.seek(clip_len * float(k) / 8.0, true)
			skeleton.force_update_all_bone_transforms()
			for b in foot_bones:
				var pose_index := skeleton.find_bone(b)
				var global_pos: Vector3 = (
					skeleton.global_transform * skeleton.get_bone_global_pose(pose_index).origin
				)
				var local_pos: Vector3 = inv * global_pos
				min_y[b] = minf(float(min_y[b]), local_pos.y)
				max_y[b] = maxf(float(max_y[b]), local_pos.y)
				min_z[b] = minf(float(min_z[b]), local_pos.z)
				max_z[b] = maxf(float(max_z[b]), local_pos.z)
		for b in foot_bones:
			var fore_aft: float = float(max_z[b]) - float(min_z[b])
			var lift: float = float(max_y[b]) - float(min_y[b])
			assert_gt(fore_aft, 0.18, "%s %s fore/aft travel %.3f m" % [species, b, fore_aft])
			assert_gt(lift, 0.055, "%s %s lift travel %.3f m" % [species, b, lift])


func test_settle_cadence_matches_slower_ground_speed() -> void:
	var root := _make_root()
	var anchor := Vector3(2.0, 0.0, 2.0)
	var baby := _make_baby(root, "stegosaurus-base", anchor)
	baby.nest_spot = 3
	baby.set_settle_anchor(anchor)
	var visual := baby.get_node("Visual") as Node3D
	var y_min := INF
	var y_max := -INF
	var saw_full_speed_step := false
	for i in 240:
		baby.step_behavior(0.05)
		if not baby.is_moving():
			continue
		var snap := baby.gait_snapshot()
		# Every moving step's Walk cadence matches that step's actual
		# ground speed (the SETTLE speed is far below FOLLOW_SPEED).
		var expected := BabyDino.calibrated_walk_speed_scale(
			float(snap["walk_clip_length_s"]),
			float(snap["ground_speed_m_s"]),
			float(snap["stride_length_m"])
		)
		assert_almost_eq(float(snap["walk_speed_scale"]), expected, 0.02, "settle step %d" % i)
		assert_lt(float(snap["ground_speed_m_s"]), BabyDino.FOLLOW_SPEED)
		if float(snap["ground_speed_m_s"]) > 0.7:
			saw_full_speed_step = true
			# At the full 0.8 m/s SETTLE speed the stegosaurus Walk
			# scale is ~0.30 cycles/s, well below its ~0.56 FOLLOW scale.
			assert_lt(float(snap["walk_speed_scale"]), 1.0)
		y_min = minf(y_min, visual.position.y)
		y_max = maxf(y_max, visual.position.y)
	assert_true(saw_full_speed_step)
	assert_gt(y_max - y_min, 0.02, "settle bob range %.3f" % (y_max - y_min))
	assert_gt(float(baby.gait_snapshot()["gait_distance_m"]), 1.0)


func test_placeholder_steps_with_gait_overlay_without_clips() -> void:
	var root := _make_root()
	var baby := _make_baby(root, "no-such-species", Vector3.ZERO)
	var target := Node3D.new()
	root.add_child(target)
	target.position = Vector3(30.0, 0.0, 0.0)
	baby.set_follow_target(target)
	var visual := baby.get_node("Visual") as Node3D
	var y_min := INF
	var y_max := -INF
	var pitch_min := INF
	var pitch_max := -INF
	for i in 20:
		baby.step_behavior(0.05)
		y_min = minf(y_min, visual.position.y)
		y_max = maxf(y_max, visual.position.y)
		pitch_min = minf(pitch_min, visual.rotation.x)
		pitch_max = maxf(pitch_max, visual.rotation.x)
	assert_true(baby.is_moving())
	assert_false(baby.uses_clips())
	var snap := baby.gait_snapshot()
	assert_almost_eq(float(snap["walk_clip_length_s"]), 0.0, 0.001)
	assert_almost_eq(float(snap["walk_speed_scale"]), 1.0, 0.001)
	assert_almost_eq(float(snap["gait_distance_m"]), 20.0 * 0.05 * BabyDino.FOLLOW_SPEED, 0.05)
	assert_gt(y_max - y_min, 0.03, "placeholder bob range %.3f" % (y_max - y_min))
	assert_gt(pitch_max - pitch_min, 0.06, "placeholder pitch range %.3f" % (pitch_max - pitch_min))


func _find_animation_player(visual: Node3D) -> AnimationPlayer:
	for node in visual.find_children("*", "AnimationPlayer", true, false):
		return node as AnimationPlayer
	return null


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


func test_settle_transition_rate_is_calm_with_real_idle_dwell() -> void:
	# R6: the old moving-target settle strobed Walk/Idle 37.9-42.8
	# times/s (median dwell 1 frame) in the real hub. A piecewise
	# waypoint + minimum idle dwell must keep transitions calm, give
	# every completed idle at least the minimum dwell, and never
	# crawl-snap the Walk speed_scale to the floor.
	var root := _make_root()
	var anchor := Vector3(2.0, 0.0, 2.0)
	var dt := 1.0 / 60.0
	var species_list := ["triceratops-base", "compsognathus-base", "stegosaurus-base"]
	for species_index in species_list.size():
		var species_name: String = species_list[species_index]
		var baby := _make_baby(root, species_name, anchor)
		baby.nest_spot = species_index
		baby.set_settle_anchor(anchor)
		var transitions := 0
		var walk_frames := 0
		var min_scale_frames := 0
		var prev_moving := false
		var run_len := 0
		var idle_runs: Array = []
		var walk_runs: Array = []
		for i in 720:
			baby.step_behavior(dt)
			var moving := baby.is_moving()
			if moving:
				walk_frames += 1
				var snap := baby.gait_snapshot()
				if float(snap["walk_speed_scale"]) < 0.06:
					min_scale_frames += 1
				assert_gt(
					float(snap["ground_speed_m_s"]),
					0.7,
					(
						"%s settle frame %d ground %.3f"
						% [species_name, i, float(snap["ground_speed_m_s"])]
					)
				)
			if moving != prev_moving:
				transitions += 1
				if run_len > 0:
					(walk_runs if prev_moving else idle_runs).append(float(run_len) * dt)
				run_len = 0
			run_len += 1
			prev_moving = moving
			assert_lte(baby.distance_to_settle_anchor(), baby.settle_radius + 0.05)
		assert_lte(
			transitions, 24, "%s settle transitions %d in 12 s" % [species_name, transitions]
		)
		var duty := float(walk_frames) / 720.0
		assert_gt(duty, 0.15, "%s settle duty %.3f must wander" % [species_name, duty])
		assert_lt(duty, 0.70, "%s settle duty %.3f must idle" % [species_name, duty])
		assert_eq(min_scale_frames, 0, "%s must not crawl-snap" % species_name)
		assert_gt(idle_runs.size(), 2, "%s must complete idle dwells" % species_name)
		for dwell in idle_runs:
			assert_gte(
				float(dwell),
				BabyDino.SETTLE_MIN_IDLE_S - 2.0 * dt,
				"%s idle dwell %.3f below minimum" % [species_name, float(dwell)]
			)
		for dwell in walk_runs:
			assert_gte(
				float(dwell), 0.2, "%s walk dwell %.3f strobes" % [species_name, float(dwell)]
			)


func test_settle_waypoint_is_reachable_and_idle_holds_position() -> void:
	var root := _make_root()
	var anchor := Vector3(2.0, 0.0, 2.0)
	var baby := _make_baby(root, "stegosaurus-base", anchor)
	baby.nest_spot = 3
	baby.set_settle_anchor(anchor)
	var dt := 1.0 / 60.0
	var saw_walk := false
	var arrived := false
	var idle_pos := Vector3.ZERO
	for i in 300:
		baby.step_behavior(dt)
		if baby.is_moving():
			saw_walk = true
		elif saw_walk:
			arrived = true
			idle_pos = baby.position
			break
	assert_true(saw_walk, "settle baby must walk to its waypoint")
	assert_true(arrived, "settle baby must reach its waypoint and idle")
	for i in 60:
		baby.step_behavior(dt)
		assert_false(baby.is_moving(), "idle dwell frame %d must stay still" % i)
	assert_lt(baby.position.distance_to(idle_pos), 0.000001, "idle baby must hold its position")
	var walked_again := false
	var arrived_again := false
	for i in 360:
		baby.step_behavior(dt)
		if baby.is_moving():
			walked_again = true
		elif walked_again:
			arrived_again = true
			break
	assert_true(walked_again, "wander must stay alive after the dwell")
	assert_true(arrived_again, "baby must reach the next waypoint and idle again")
	assert_lte(baby.distance_to_settle_anchor(), baby.settle_radius + 0.05)


func test_hop_animates_then_settles() -> void:
	var root := _make_root()
	var baby := _make_baby(root, "triceratops-base", Vector3.ZERO)
	# Park the baby idle (follow with no target) so SETTLE wandering
	# cannot keep the gait overlay moving at the hop's end: the rest
	# assertions below are about the hop arc returning to zero.
	baby.set_follow_target(null)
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
