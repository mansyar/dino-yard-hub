extends GdToolsTest

## Program-a-Dino station (Phase 2): the scene builds tiles, card boards,
## GO, lesson signs, RETURN, the rex, nest and log props; focus wraps in
## the fixed order; the one button cycles cards and drives GO, lessons,
## and RETURN with all input ignored during a run; runs replay through
## ProgramExecutor with walk, turn, jump, bonk, and egg celebration; the
## planning camera frames editing and a follow camera tracks runs.

const STATION_SCENE_PATH := "res://scenes/program_a_dino.tscn"
const STATION_SCRIPT_PATHS := [
	"res://scripts/program_station.gd",
	"res://scripts/program_cards.gd",
	"res://scenes/program_a_dino.tscn",
]


func _temp_profile_path() -> String:
	var path := "user://test_station_%d_%d.json" % [Time.get_ticks_msec(), randi() % 1000000]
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


func _set_cards(station: ProgramStation, cards: Array) -> void:
	for index in cards.size():
		assert_true(
			station.set_card(index, int(cards[index])), "slot %d must accept its card" % index
		)


func test_station_builds_tiles_cards_signs_rex_and_props() -> void:
	var station := _build_station()
	if station == null:
		return
	assert_eq(station.build_station(), 8, "the placements file must spawn eight scenery pieces")
	for required in ["Camera3D", "Tiles", "Cards", "Signs", "Props", "StationTrex"]:
		assert_not_null(station.get_node_or_null(required), "station must build node %s" % required)
	var camera := station.get_node_or_null("Camera3D") as Camera3D
	assert_true(camera.current, "the planning camera must be current")
	assert_eq(
		station.get_node("Tiles").get_child_count(), 4, "lesson 1 must build its four path tiles"
	)
	assert_eq(
		station.get_node("Cards").get_child_count(),
		4,
		"lesson 1 must build three card boards plus GO"
	)
	assert_eq(
		station.get_node("Signs").get_child_count(),
		4,
		"the station must build three lesson signs plus RETURN"
	)
	var rex_holder := station.get_node("StationTrex")
	assert_true(rex_holder.get_child_count() > 0, "the StationTrex holder must carry the rex")
	assert_true(
		rex_holder.find_children("*", "MeshInstance3D", true, false).size() > 0,
		"the rex must carry its meshes"
	)
	assert_not_null(station._egg_prop, "the nest prop must be spawned")
	if station._egg_prop != null:
		assert_true(station._egg_prop.visible, "the nest must show on the egg tile")
		assert_eq(
			station._egg_prop.position,
			ProgramStation.tile_world_position(Vector2i(0, -3)) + ProgramStation.EGG_NEST_OFFSET,
			"the nest must sit offset toward the camera in lesson 1's egg tile"
		)
		assert_true(
			ProgramStation.EGG_NEST_OFFSET.x > 0.5 and ProgramStation.EGG_NEST_OFFSET.z > 0.5,
			"the nest offset must move it beside the rex, toward the camera side"
		)
	assert_not_null(station._log_prop, "the log prop must be spawned")
	if station._log_prop != null:
		assert_false(station._log_prop.visible, "lesson 1 has no log, so the log must hide")
	assert_eq(station.camera_mode(), "planning", "the station must start in the planning camera")
	assert_eq(
		camera.position,
		ProgramStation.PLANNING_CAMERA_POSITION,
		"the planning camera must pose at its constant"
	)
	station.free()


func test_bare_station_builds_itself_without_the_scene() -> void:
	var station := ProgramStation.new()
	station.save_profile_path = _temp_profile_path()
	station._ready()
	assert_not_null(station.get_node_or_null("Tiles"), "a bare station must build its Tiles node")
	assert_not_null(station.get_node_or_null("Cards"), "a bare station must build its Cards node")
	assert_not_null(station.get_node_or_null("Signs"), "a bare station must build its Signs node")
	assert_not_null(station.get_node_or_null("Props"), "a bare station must build its Props node")
	assert_not_null(
		station.get_node_or_null("Camera3D"), "a bare station must build its planning camera"
	)
	assert_eq(
		station.get_node("Tiles").get_child_count(), 4, "a bare station builds lesson 1 tiles"
	)
	assert_true(
		station.get_node("StationTrex").get_child_count() > 0,
		"a bare station must instance the rex GLB"
	)
	station.free()


func test_unbuilt_and_degraded_station_behavior() -> void:
	var degraded := ProgramStation.new()
	degraded.save_profile_path = _temp_profile_path()
	degraded.placements_path = "res://does-not-exist.json"
	assert_eq(
		degraded.build_station(),
		0,
		"a missing placements file must degrade to zero scenery, not fail the build"
	)
	assert_true(degraded.is_editing(), "a station with failed scenery must still reach editing")
	assert_gt(
		degraded.get_node("Tiles").get_child_count(),
		0,
		"a station with failed scenery must still build its tiles"
	)
	assert_gt(
		degraded.get_node("Cards").get_child_count(),
		0,
		"a station with failed scenery must still build its foreground boards"
	)
	degraded.free()
	var station := ProgramStation.new()
	station._process(0.016)
	assert_false(station.move_focus(1), "an unbuilt station must not move focus")
	assert_eq(
		str(station.activate_focused().get("action", "")),
		"none",
		"an unbuilt station must not activate"
	)
	assert_false(station.select_lesson(1), "an unbuilt station must not select a lesson")
	assert_false(station.start_run(), "an unbuilt station must not start a run")
	station.free()
	var built := _build_station()
	if built != null:
		built._egg_prop = null
		built._log_prop = null
		# (Phase R1 F4) the degraded build must survive a full run:
		# lesson 1 solution to the celebration, then editing resumes.
		_press_go(built)
		built.advance_run(ProgramStation.STEP_DURATION * 3.0)
		assert_eq(built.run_state(), "celebrate", "null props must not block the egg")
		built.advance_run(ProgramStation.CELEBRATE_DURATION + 1.0)
		assert_true(built.is_editing(), "degraded celebration must resume editing")
		assert_eq(built.rex_tile(), Vector2i.ZERO, "rex must reset after the degraded egg")
		assert_true(built.cards_state.is_unlocked(2), "degraded egg must unlock lesson 2")
		assert_true(built.cards_state.unlock_lesson(2), "lesson 2 must unlock for the switch check")
		assert_true(built.select_lesson(2), "lesson switching must survive missing props")
		assert_eq(built.active_lesson_number(), 2, "the lesson must switch despite missing props")
		assert_true(built.is_editing(), "the station must stay in editing despite missing props")
		_set_cards(
			built,
			[
				ProgramExecutor.Card.WALK,
				ProgramExecutor.Card.WALK,
				ProgramExecutor.Card.TURN_RIGHT,
				ProgramExecutor.Card.WALK
			]
		)
		_press_go(built)
		_finish_current_run(built)
		assert_true(built.cards_state.is_unlocked(3), "lesson 2 egg must unlock lesson 3")
		assert_true(built.select_lesson(3), "lesson 3 must open with null props")
		_set_cards(
			built,
			[
				ProgramExecutor.Card.WALK,
				ProgramExecutor.Card.JUMP,
				ProgramExecutor.Card.WALK,
				ProgramExecutor.Card.TURN_RIGHT,
				ProgramExecutor.Card.WALK
			]
		)
		_press_go(built)
		built.advance_run(ProgramStation.STEP_DURATION * 2.0)
		assert_eq(built.rex_tile(), Vector2i(0, -3), "jump must clear the log tile sans prop")
		_finish_current_run(built)
		assert_eq(built.rex_tile(), Vector2i.ZERO, "rex must reset after lesson 3 egg")
		built.free()


func test_tile_mapping_heading_yaw_and_start_pose() -> void:
	assert_eq(ProgramStation.TILE_SIZE_M, 3.0, "the tile size must be the measured 3.0 m")
	assert_eq(
		ProgramStation.tile_world_position(Vector2i(1, -2)),
		Vector3(3.0, 0.0, -6.0),
		"tile (1, -2) must map east 3, north 6"
	)
	assert_eq(
		ProgramStation.tile_world_position(Vector2i.ZERO),
		Vector3.ZERO,
		"the start tile must sit at the origin"
	)
	assert_eq(
		ProgramStation.heading_world_vector(ProgramExecutor.Heading.NORTH),
		Vector3(0.0, 0.0, -1.0),
		"north must be -Z"
	)
	assert_eq(
		ProgramStation.heading_world_vector(ProgramExecutor.Heading.EAST),
		Vector3(1.0, 0.0, 0.0),
		"east must be +X"
	)
	assert_almost_eq(
		ProgramStation.yaw_for_program_heading(ProgramExecutor.Heading.NORTH),
		PI,
		0.0001,
		"a north-facing rex turns half a turn from its +Z rest pose"
	)
	assert_almost_eq(
		ProgramStation.yaw_for_program_heading(ProgramExecutor.Heading.EAST),
		PI * 0.5,
		0.0001,
		"an east-facing rex yaws a quarter turn"
	)
	assert_almost_eq(
		ProgramStation.yaw_for_program_heading(ProgramExecutor.Heading.SOUTH),
		0.0,
		0.0001,
		"a south-facing rex keeps its rest yaw"
	)
	var station := _build_station()
	if station == null:
		return
	var rex_holder := station.get_node("StationTrex") as Node3D
	assert_eq(rex_holder.position, Vector3.ZERO, "the rex must start on the start tile")
	assert_almost_eq(rex_holder.rotation.y, PI, 0.0001, "the rex must face north at the start")
	assert_eq(station.rex_heading(), ProgramExecutor.Heading.NORTH, "the logical heading is north")
	station.free()


func test_focus_wraps_both_ends_in_the_fixed_order() -> void:
	var station := _build_station()
	if station == null:
		return
	assert_eq(station.cards_state.target_count(), 8, "lesson 1 has 3 cards + GO + 3 signs + RETURN")
	assert_eq(
		str(station.cards_state.focused_target().get("kind", "")),
		"card",
		"focus must start on the first card slot"
	)
	assert_true(station.move_focus(-1), "moving back from the first slot must wrap")
	assert_eq(
		str(station.cards_state.focused_target().get("kind", "")),
		"return",
		"wrapping back from slot one must land on RETURN"
	)
	assert_true(station.move_focus(1), "moving forward from RETURN must wrap")
	assert_eq(
		int(station.cards_state.focused_target().get("index", -1)),
		0,
		"wrapping forward from RETURN must land on slot one"
	)
	var expected_kinds := ["card", "card", "go", "lesson", "lesson", "lesson", "return", "card"]
	var lesson_seen := 0
	for step in expected_kinds.size():
		assert_true(station.move_focus(1), "focus step %d must move" % step)
		var target := station.cards_state.focused_target()
		assert_eq(
			str(target.get("kind", "")),
			expected_kinds[step],
			"focus step %d must land on %s" % [step, expected_kinds[step]]
		)
		if expected_kinds[step] == "lesson":
			lesson_seen += 1
			assert_eq(
				int(target.get("number", -1)),
				lesson_seen,
				"lesson signs must focus in order 1, 2, 3"
			)
	station.free()


func test_card_button_cycles_every_card_and_wraps_the_label() -> void:
	var station := _build_station()
	if station == null:
		return
	assert_eq(station._card_labels[0].text, "WALK", "a fresh slot must show the WALK word")
	var expected := [
		[ProgramExecutor.Card.TURN_LEFT, "TURN\nLEFT"],
		[ProgramExecutor.Card.TURN_RIGHT, "TURN\nRIGHT"],
		[ProgramExecutor.Card.JUMP, "JUMP"],
		[ProgramExecutor.Card.WALK, "WALK"],
	]
	for entry in expected:
		var result := station.activate_focused()
		assert_eq(str(result.get("action", "")), "cycle", "pressing a card must cycle it")
		assert_eq(
			station.cards_state.card_at(0),
			int(entry[0]),
			"the slot must hold the cycled card %s" % str(entry[1])
		)
		assert_eq(
			station._card_labels[0].text,
			str(entry[1]),
			"the board word must follow the cycled card"
		)
		assert_true(
			station._card_motifs[0].get_child_count() > 0,
			"the cycled card must rebuild its picture motif"
		)
	# (Phase R1 F3) station set_card must refresh the board visuals.
	var motif_children := station._card_motifs[0].get_child_count()
	assert_true(station.set_card(0, ProgramExecutor.Card.JUMP), "set_card must place JUMP")
	assert_eq(station._card_labels[0].text, "JUMP", "set_card must refresh the word")
	assert_eq(
		station._card_materials[0].albedo_color,
		ProgramStation.card_color(ProgramExecutor.Card.JUMP),
		"set_card must refresh the colour"
	)
	assert_true(
		station._card_motifs[0].get_child_count() != motif_children, "set_card must rebuild motif"
	)
	assert_true(
		station.set_card(1, ProgramExecutor.Card.TURN_LEFT), "set_card must place TURN LEFT"
	)
	assert_eq(station._card_labels[1].text, "TURN\nLEFT", "set_card must stack turn words")
	assert_false(
		station.set_card(99, ProgramExecutor.Card.JUMP), "set_card must refuse a missing slot"
	)
	station.free()


func test_focus_highlight_is_steady_and_follows_focus() -> void:
	var station := _build_station()
	if station == null:
		return
	assert_almost_eq(
		station._card_materials[0].emission_energy_multiplier,
		ProgramStation.FOCUS_ENERGY,
		0.0001,
		"the focused card must glow steadily"
	)
	station._process(0.016)
	assert_almost_eq(
		station._card_materials[0].emission_energy_multiplier,
		ProgramStation.FOCUS_ENERGY,
		0.0001,
		"the highlight must not strobe between frames"
	)
	assert_true(station.move_focus(station.cards_state.slot_count), "focus must reach GO")
	assert_almost_eq(
		station._go_material.emission_energy_multiplier,
		ProgramStation.FOCUS_ENERGY,
		0.0001,
		"the focused GO board must glow"
	)
	assert_almost_eq(
		station._card_materials[0].emission_energy_multiplier,
		0.0,
		0.0001,
		"the card must stop glowing once focus leaves it"
	)
	assert_true(station.move_focus(1), "focus must reach lesson sign 1")
	assert_almost_eq(
		station._lesson_sign_materials[0].emission_energy_multiplier,
		ProgramStation.FOCUS_ENERGY,
		0.0001,
		"the focused lesson sign must glow"
	)
	station.free()


func test_movement_actions_drive_focus_and_interact_cycles() -> void:
	var station := _build_station()
	if station == null:
		return
	Input.action_press("move_right")
	station._process(0.016)
	Input.action_release("move_right")
	assert_eq(
		int(station.cards_state.focused_target().get("index", -1)),
		1,
		"move_right must advance focus to the second slot"
	)
	Input.action_press("interact")
	station._process(0.016)
	Input.action_release("interact")
	assert_eq(
		station.cards_state.card_at(1),
		ProgramExecutor.Card.TURN_LEFT,
		"interact must cycle the focused card"
	)
	Input.action_press("move_up")
	station._process(0.016)
	Input.action_release("move_up")
	assert_eq(
		int(station.cards_state.focused_target().get("index", -1)),
		0,
		"move_up must move focus back"
	)
	Input.action_press("move_down")
	station._process(0.016)
	Input.action_release("move_down")
	assert_eq(
		int(station.cards_state.focused_target().get("index", -1)),
		1,
		"move_down must move focus forward"
	)
	# (Phase R1 F1) actions held through build must not edge on entry.
	var held := _instantiate_station()
	if held != null:
		Input.action_press("move_right")
		Input.action_press("interact")
		held.build_station()
		held._process(0.016)
		Input.action_release("move_right")
		Input.action_release("interact")
		assert_eq(
			int(held.cards_state.focused_target().get("index", -1)),
			0,
			"held stick must not jump focus"
		)
		assert_eq(
			held.cards_state.card_at(0), ProgramExecutor.Card.WALK, "held button must not cycle"
		)
		held._process(0.016)  # poll the released state before re-pressing
		Input.action_press("move_right")
		held._process(0.016)
		Input.action_release("move_right")
		assert_eq(
			int(held.cards_state.focused_target().get("index", -1)), 1, "re-press must move focus"
		)
		held.free()
	station.free()


func test_locked_lesson_sign_wiggles_once_and_never_switches() -> void:
	var station := _build_station()
	if station == null:
		return
	assert_false(station.cards_state.is_unlocked(2), "lesson 2 must start locked")
	assert_eq(
		station._lesson_sign_materials[1].albedo_color,
		ProgramStation.SIGN_LOCKED_COLOR,
		"a locked sign must read dimmed"
	)
	assert_true(station.move_focus(5), "focus must reach lesson sign 2")
	var result := station.activate_focused()
	assert_eq(str(result.get("action", "")), "locked_lesson", "a locked sign must only wiggle")
	assert_eq(station.active_lesson_number(), 1, "a locked sign must not switch the lesson")
	assert_true(station.is_sign_wiggling(), "the locked sign must wiggle on the press")
	station.step_sign_wiggle(0.1)
	assert_true(
		absf(station._lesson_sign_holders[1].rotation.z) > 0.001,
		"a mid-wiggle step must tilt the locked sign"
	)
	station.step_sign_wiggle(HubDoor.WIGGLE_DURATION + 1.0)
	assert_false(station.is_sign_wiggling(), "the locked sign wiggle must settle")
	assert_almost_eq(
		station._lesson_sign_holders[1].rotation.z, 0.0, 0.0001, "the sign must rest upright again"
	)
	assert_false(station.select_lesson(2), "a locked lesson must refuse selection")
	station.free()


func test_lesson_switch_resets_cards_focus_rex_and_counts() -> void:
	var station := _build_station()
	if station == null:
		return
	station.activate_focused()
	station.activate_focused()
	station.activate_focused()
	assert_eq(
		station.cards_state.card_at(0), ProgramExecutor.Card.JUMP, "setup must change slot one"
	)
	assert_true(station.move_focus(2), "setup must move focus off the first slot")
	assert_true(station.select_lesson(1), "reselecting lesson 1 must reset the station")
	assert_eq(station.cards_state.card_at(0), ProgramExecutor.Card.WALK, "cards must reset to WALK")
	assert_eq(
		int(station.cards_state.focused_target().get("index", -1)),
		0,
		"focus must return to the first slot"
	)
	assert_eq(station.rex_tile(), Vector2i.ZERO, "the rex must reset to the start tile")
	assert_eq(
		station.get_node("Tiles").get_child_count(), 4, "lesson 1 tiles must rebuild at four slabs"
	)
	station.free()


func test_egg_run_unlocks_next_lesson_sign_and_resets_the_rex() -> void:
	var station := _build_station()
	if station == null:
		return
	_press_go(station)
	station.advance_run(ProgramStation.STEP_DURATION)
	assert_eq(station.rex_tile(), Vector2i(0, -1), "the first walk must land one tile north")
	assert_eq(station.active_card_index(), 1, "the second card must glow during its step")
	station.advance_run(ProgramStation.STEP_DURATION * 2.0)
	assert_eq(station.run_state(), "celebrate", "reaching the egg must start the celebration")
	station.advance_run(0.35)
	assert_true(station.is_egg_wiggling(), "the nest must wiggle during the celebration")
	assert_true(absf(station._egg_prop.rotation.z) > 0.001, "the nest must tilt mid-celebration")
	assert_true(station.cards_state.is_unlocked(2), "the egg must unlock lesson 2 in-session")
	assert_eq(
		station._lesson_sign_materials[1].albedo_color,
		ProgramStation.SIGN_UNLOCKED_COLOR,
		"the unlocked sign must brighten at once"
	)
	station.advance_run(ProgramStation.CELEBRATE_DURATION + 1.0)
	assert_true(station.is_editing(), "editing must resume after the celebration")
	assert_eq(station.rex_tile(), Vector2i.ZERO, "the rex must auto-reset to the start tile")
	assert_eq(station.active_card_index(), -1, "no card glows outside a run")
	assert_eq(station.camera_mode(), "planning", "the planning camera must return after the egg")
	for index in station.cards_state.cards.size():
		assert_eq(
			station.cards_state.card_at(index),
			ProgramExecutor.Card.WALK,
			"a finished run must not change the placed cards"
		)
	assert_true(station.move_focus(1), "focus must step from GO to lesson sign 1")
	assert_eq(
		str(station.activate_focused().get("action", "")),
		"lesson",
		"lesson 1 must stay replayable through its sign"
	)
	assert_true(station.move_focus(5), "focus must step back to lesson sign 2")
	assert_eq(
		str(station.activate_focused().get("action", "")),
		"lesson",
		"the unlocked lesson 2 sign must switch lessons"
	)
	assert_eq(station.active_lesson_number(), 2, "the station must now teach lesson 2")
	assert_eq(station.cards_state.slot_count, 4, "lesson 2 has four card slots")
	assert_eq(station.get_node("Cards").get_child_count(), 5, "lesson 2 builds four cards plus GO")
	assert_eq(station.rex_tile(), Vector2i.ZERO, "a lesson switch resets the rex to its start")
	# (Phase R1 F2) unlocks live in the session, not this station.
	var reentered := _instantiate_station()
	if reentered != null:
		reentered.save_profile_path = station.save_profile_path
		reentered.build_station()
		assert_true(reentered.cards_state.is_unlocked(2), "unlock must survive re-entry")
		assert_eq(
			reentered._lesson_sign_materials[1].albedo_color,
			ProgramStation.SIGN_UNLOCKED_COLOR,
			"sign must stay bright after re-entry"
		)
		reentered.free()
	station.free()


func test_all_input_is_ignored_during_a_run() -> void:
	var station := _build_station()
	if station == null:
		return
	_press_go(station)
	assert_false(station.start_run(), "GO during a run must not restart it")
	assert_false(station.move_focus(1), "focus moves during a run must be ignored")
	assert_eq(
		str(station.activate_focused().get("action", "")),
		"none",
		"activating during a run must do nothing"
	)
	Input.action_press("move_right")
	station._process(0.01)
	Input.action_release("move_right")
	Input.action_press("interact")
	station._process(0.01)
	Input.action_release("interact")
	assert_eq(
		str(station.cards_state.focused_target().get("kind", "")),
		"go",
		"polled actions during a run must not move focus"
	)
	for index in station.cards_state.cards.size():
		assert_eq(
			station.cards_state.card_at(index),
			ProgramExecutor.Card.WALK,
			"polled actions during a run must not cycle cards"
		)
	_finish_current_run(station)
	station.free()


func test_bonk_bumps_toward_the_bad_tile_and_resumes_editing() -> void:
	var station := _build_station()
	if station == null:
		return
	_press_go(station)
	_finish_current_run(station)
	assert_true(station.select_lesson(2), "lesson 2 must unlock after the lesson 1 egg")
	_press_go(station)
	station.advance_run(ProgramStation.STEP_DURATION * 2.0)
	assert_eq(station.rex_tile(), Vector2i(0, -2), "two walks must land before the failing walk")
	station.advance_run(ProgramStation.STEP_DURATION * 0.5)
	assert_eq(station.active_card_index(), 2, "the failing card must glow during the bonk")
	assert_almost_eq(
		station._card_materials[2].emission_energy_multiplier,
		ProgramStation.GLOW_ENERGY,
		0.0001,
		"the active card must glow stronger during the run"
	)
	var rex_holder := station.get_node("StationTrex") as Node3D
	assert_almost_eq(
		rex_holder.position.z,
		-6.0 - ProgramStation.TILE_SIZE_M * 0.45,
		0.01,
		"mid-bonk the rex must bump toward the bad tile"
	)
	station.advance_run(ProgramStation.STEP_DURATION * 0.5)
	assert_true(station.is_editing(), "a bonk must hand editing straight back")
	assert_eq(station.rex_tile(), Vector2i(0, -2), "a bonk must never enter the bad tile")
	assert_eq(rex_holder.position, Vector3(0.0, 0.0, -6.0), "the rex must settle back on its tile")
	assert_eq(
		station.rex_heading(), ProgramExecutor.Heading.NORTH, "a bonk must not change the heading"
	)
	assert_eq(station.camera_mode(), "planning", "the planning camera must return after a bonk")
	for index in station.cards_state.cards.size():
		assert_eq(
			station.cards_state.card_at(index),
			ProgramExecutor.Card.WALK,
			"a bonk must leave the placed cards unchanged"
		)
	station.free()


func test_lesson_three_jump_turn_egg_and_log_prop() -> void:
	var station := _build_station()
	if station == null:
		return
	_press_go(station)
	_finish_current_run(station)
	assert_true(station.select_lesson(2), "lesson 2 must unlock after lesson 1")
	_set_cards(
		station,
		[
			ProgramExecutor.Card.WALK,
			ProgramExecutor.Card.WALK,
			ProgramExecutor.Card.TURN_RIGHT,
			ProgramExecutor.Card.WALK,
		]
	)
	_press_go(station)
	_finish_current_run(station)
	assert_true(station.cards_state.is_unlocked(3), "the lesson 2 egg must unlock lesson 3")
	assert_true(station.select_lesson(3), "lesson 3 must be selectable once unlocked")
	assert_eq(station.cards_state.slot_count, 5, "lesson 3 has five card slots")
	assert_eq(
		station.get_node("Tiles").get_child_count(),
		6,
		"lesson 3 builds five path slabs plus the log tile slab"
	)
	assert_not_null(
		station.get_node_or_null("Tiles/Tile_0_-2"), "the log tile slab must build under the log"
	)
	assert_not_null(station._log_prop, "the log prop must exist")
	if station._log_prop != null:
		assert_true(station._log_prop.visible, "lesson 3 must show the log across the path")
		assert_eq(
			station._log_prop.position, Vector3(0.0, 0.0, -6.0), "the log must sit on its tile"
		)
		assert_almost_eq(
			station._log_prop.rotation.y, PI * 0.5, 0.0001, "the log must lie across the north path"
		)
	_set_cards(
		station,
		[
			ProgramExecutor.Card.WALK,
			ProgramExecutor.Card.JUMP,
			ProgramExecutor.Card.WALK,
			ProgramExecutor.Card.TURN_RIGHT,
			ProgramExecutor.Card.WALK,
		]
	)
	_press_go(station)
	station.advance_run(ProgramStation.STEP_DURATION)
	assert_eq(station.rex_tile(), Vector2i(0, -1), "the first walk must reach the take-off tile")
	station.advance_run(ProgramStation.STEP_DURATION * 0.5)
	var rex_holder := station.get_node("StationTrex") as Node3D
	assert_true(rex_holder.position.y > 0.5, "mid-jump the rex must arc above the ground")
	assert_almost_eq(
		rex_holder.position.z, -6.0, 0.01, "mid-jump the rex must hang over the log tile"
	)
	station.advance_run(ProgramStation.STEP_DURATION * 0.5)
	assert_eq(station.rex_tile(), Vector2i(0, -3), "the jump must land beyond the log")
	station.advance_run(ProgramStation.STEP_DURATION)
	assert_eq(station.rex_tile(), Vector2i(0, -4), "the third walk must reach the turning tile")
	station.advance_run(ProgramStation.STEP_DURATION)
	assert_eq(station.rex_tile(), Vector2i(0, -4), "the turn step must stay on its tile")
	assert_eq(
		station.rex_heading(), ProgramExecutor.Heading.EAST, "TURN RIGHT from north must face east"
	)
	assert_almost_eq(
		rex_holder.rotation.y, PI * 0.5, 0.01, "the rex model must yaw east after the turn"
	)
	station.advance_run(ProgramStation.STEP_DURATION + ProgramStation.CELEBRATE_DURATION + 1.0)
	assert_true(station.is_editing(), "the lesson 3 egg must end back in editing")
	assert_eq(station.rex_tile(), Vector2i.ZERO, "the rex must auto-reset after the egg")
	assert_eq(
		station.rex_heading(), ProgramExecutor.Heading.NORTH, "the reset rex must face north again"
	)
	station.free()


func test_running_out_of_cards_ends_editing_on_the_final_tile() -> void:
	var station := _build_station()
	if station == null:
		return
	_set_cards(
		station,
		[
			ProgramExecutor.Card.TURN_LEFT,
			ProgramExecutor.Card.TURN_LEFT,
			ProgramExecutor.Card.TURN_LEFT,
		]
	)
	_press_go(station)
	_finish_current_run(station)
	assert_eq(station.rex_tile(), Vector2i.ZERO, "three turns stay on the start tile")
	assert_eq(
		station.rex_heading(),
		ProgramExecutor.Heading.EAST,
		"three left turns from north must face east"
	)
	assert_eq(station.camera_mode(), "planning", "the planning camera returns when cards run out")
	station.free()


func test_follow_camera_tracks_the_run_and_planning_returns() -> void:
	var station := _build_station()
	if station == null:
		return
	var camera := station.get_node("Camera3D") as Camera3D
	_press_go(station)
	assert_eq(station.camera_mode(), "follow", "the run must switch to the follow camera")
	station.advance_run(ProgramStation.STEP_DURATION * 0.5)
	assert_true(
		camera.position != ProgramStation.PLANNING_CAMERA_POSITION,
		"the follow camera must leave the planning pose during the run"
	)
	station.snap_follow_camera()
	var rex_holder := station.get_node("StationTrex") as Node3D
	assert_eq(
		camera.position,
		ProgramStation.follow_camera_position(rex_holder.position),
		"the snapped follow camera must sit at the follow offset"
	)
	_finish_current_run(station)
	assert_eq(station.camera_mode(), "planning", "finishing must restore the planning camera")
	assert_eq(
		camera.position,
		ProgramStation.PLANNING_CAMERA_POSITION,
		"the planning pose must be restored exactly"
	)
	station.cards_state.cards = []
	assert_false(station.start_run(), "an empty card row must not start a run")
	assert_true(station.is_editing(), "the station must stay in editing")
	_check_follow_framing_keeps_cards_in_frame()
	station.free()


func _project_to_ndc(
	cam: Vector3, look: Vector3, point: Vector3, tan_h: float, tan_v: float
) -> Vector2:
	var basis := Transform3D.IDENTITY.looking_at(look - cam, Vector3.UP).basis
	var cam_space := basis.inverse() * (point - cam)
	if cam_space.z >= -0.01:
		return Vector2(999.0, 999.0)
	return Vector2(cam_space.x / -cam_space.z / tan_h, cam_space.y / -cam_space.z / tan_v)


func _check_follow_framing_keeps_cards_in_frame() -> void:
	var station := _build_station()
	if station == null:
		return
	var camera := station.get_node("Camera3D") as Camera3D
	var tan_v := tan(deg_to_rad(camera.fov * 0.5))
	var tan_h := tan_v * (16.0 / 9.0)
	for lesson_number in [1, 2, 3]:
		var lesson = ProgramLessons.get_lesson(lesson_number)
		var slot_count: int = int(lesson["slot_count"])
		var path_tiles: Array = lesson["path_tiles"]
		var rex_samples: Array[Vector3] = []
		for index in path_tiles.size():
			var tile: Vector2i = path_tiles[index]
			rex_samples.append(ProgramStation.tile_world_position(tile))
			if index + 1 < path_tiles.size():
				var next_tile: Vector2i = path_tiles[index + 1]
				var midpoint := (
					(
						ProgramStation.tile_world_position(tile)
						+ ProgramStation.tile_world_position(next_tile)
					)
					* 0.5
				)
				rex_samples.append(midpoint)
		for rex_position in rex_samples:
			var cam := ProgramStation.follow_camera_position(rex_position)
			var look := ProgramStation.follow_look_target(rex_position)
			assert_true(
				cam.z > ProgramStation.CARD_ROW_Z + 5.0,
				"lesson %d follow cam must stay south of the card row" % lesson_number
			)
			var rex_ndc := _project_to_ndc(
				cam, look, rex_position + Vector3(0.0, 1.0, 0.0), tan_h, tan_v
			)
			assert_true(
				absf(rex_ndc.x) <= 0.9 and rex_ndc.y > -0.6 and rex_ndc.y < 0.9,
				"lesson %d rex must stay in frame during the follow" % lesson_number
			)
			for slot in slot_count:
				var center := (
					ProgramStation.card_slot_position(slot, slot_count) + Vector3(0.0, 1.55, 0.0)
				)
				var card_ndc := _project_to_ndc(cam, look, center, tan_h, tan_v)
				assert_true(
					absf(card_ndc.x) <= 0.92 and card_ndc.y < -0.05 and card_ndc.y > -0.95,
					"lesson %d card %d must stay in the bottom of frame" % [lesson_number, slot]
				)
			var go_center := ProgramStation.go_board_position(slot_count) + Vector3(0.0, 1.35, 0.0)
			var go_ndc := _project_to_ndc(cam, look, go_center, tan_h, tan_v)
			assert_true(
				absf(go_ndc.x) <= 0.92 and go_ndc.y < -0.05 and go_ndc.y > -0.95,
				"lesson %d GO board must stay in the bottom of frame" % lesson_number
			)
	station.free()


func test_return_sign_records_the_exit_without_a_tree() -> void:
	var station := _build_station()
	if station == null:
		return
	assert_true(station.move_focus(-1), "wrapping back must land on RETURN")
	var result := station.activate_focused()
	assert_eq(str(result.get("action", "")), "return", "RETURN must resolve to the exit action")
	assert_true(station.exit_requested, "the exit must be recorded off-tree")
	assert_false(
		station.is_inside_tree(),
		"the headless station has no tree, so the change-scene call stays guarded"
	)
	assert_eq(
		HubDoor.STATION_SCENE_PATH,
		"res://scenes/program_a_dino.tscn",
		"the PROGRAM door must point at the station scene"
	)
	assert_true(
		FileAccess.file_exists("res://scenes/program_a_dino.tscn"),
		"the station scene the door opens must exist"
	)
	assert_true(
		FileAccess.file_exists(ProgramStation.HUB_SCENE_PATH),
		"the hub scene RETURN leaves for must exist"
	)
	station.free()


func test_pure_card_helpers_bounds_and_unlock_gate() -> void:
	ProgramCards.reset_session_unlocks_for_tests()
	var cards := ProgramCards.new()
	cards.setup_lesson(2, ProgramLessons.get_lesson(2))
	assert_eq(cards.slot_count, 4, "lesson 2 setup must take the lesson slot count")
	assert_eq(cards.target_count(), 9, "lesson 2 focus wraps over 4 + GO + 3 signs + RETURN")
	assert_eq(
		str(cards.target_at(-1).get("kind", "")),
		"return",
		"a negative target index must wrap to RETURN"
	)
	assert_eq(
		str(cards.target_at(9).get("kind", "")),
		"card",
		"an overflowing target index must wrap to the first slot"
	)
	assert_eq(cards.card_at(99), ProgramExecutor.Card.WALK, "a missing slot reads as WALK")
	assert_false(cards.set_card(99, ProgramExecutor.Card.JUMP), "a missing slot refuses a set")
	assert_true(cards.set_card(0, 99), "an in-range set wraps the card value")
	assert_eq(cards.card_at(0), ProgramExecutor.Card.JUMP, "99 wraps to the fourth card")
	cards.move_focus(4)
	assert_eq(str(cards.focused_target().get("kind", "")), "go", "setup must land focus on GO")
	assert_false(cards.cycle_focused_card(), "GO must not cycle as a card")
	assert_eq(str(cards.activate_focused().get("action", "")), "go", "activating GO resolves to go")
	cards.move_focus(4)
	assert_eq(
		str(cards.activate_focused().get("action", "")),
		"return",
		"the last target must resolve to return"
	)
	assert_false(cards.is_unlocked(0), "sign zero never exists")
	assert_false(cards.is_unlocked(4), "sign four never exists")
	assert_false(cards.unlock_lesson(0), "sign zero cannot unlock")
	assert_false(cards.unlock_lesson(4), "sign four cannot unlock")
	assert_true(cards.unlock_lesson(3), "sign three unlocks in-session")
	assert_true(cards.is_unlocked(3), "sign three must report unlocked")
	assert_true(cards.unlock_next(), "the next sign after lesson 2 is sign 3")


func test_station_display_helpers_and_wiggle_math() -> void:
	assert_eq(
		ProgramStation.card_display_text(ProgramExecutor.Card.TURN_LEFT),
		"TURN\nLEFT",
		"turn words must stack on two big lines"
	)
	assert_eq(
		ProgramStation.card_display_text(ProgramExecutor.Card.WALK),
		"WALK",
		"single words stay on one line"
	)
	var walk_pixel := ProgramStation.label_pixel_size("WALK", 1.9)
	assert_true(walk_pixel > 0.004 and walk_pixel < 0.007, "WALK text must size inside its board")
	assert_true(
		ProgramStation.label_pixel_size("RIGHT", 1.9) < walk_pixel,
		"longer words must shrink to fit the same board"
	)
	assert_eq(
		ProgramStation.follow_camera_position(Vector3(3.0, 0.0, -6.0)),
		Vector3(2.5, 15.5, 18.0),
		"the follow camera must pull back south of the card row, x blended to planning"
	)
	assert_eq(
		ProgramStation.follow_camera_position(Vector3(0.0, 0.0, 0.0)),
		Vector3(1.0, 15.5, 19.0),
		"near the start tile the follow camera trails the rex without the clamp"
	)
	var look := ProgramStation.follow_look_target(Vector3(3.0, 0.0, -6.0))
	assert_almost_eq(
		look.x, 2.475, 0.0001, "the follow aim must blend toward the card-row anchor x"
	)
	assert_almost_eq(look.y, 1.0, 0.0001, "the follow aim must stay at chest height")
	assert_almost_eq(look.z, -1.275, 0.0001, "the follow aim must blend toward the card row")
	assert_eq(
		ProgramStation.card_color(ProgramExecutor.Card.JUMP),
		Color(0.95, 0.55, 0.15),
		"JUMP cards carry their own board colour"
	)
	assert_almost_eq(
		ProgramStation.egg_wiggle_angle(ProgramStation.CELEBRATE_DURATION, 1.4),
		0.0,
		0.0001,
		"the nest starts rest at the celebration's first instant"
	)
	assert_true(
		absf(ProgramStation.egg_wiggle_angle(1.05, 1.4)) > 0.01,
		"the nest must rock mid-celebration"
	)
	assert_almost_eq(
		ProgramStation.egg_wiggle_angle(0.0, 1.4), 0.0, 0.0001, "no time left, no rock"
	)
	assert_almost_eq(
		ProgramStation.egg_wiggle_angle(0.5, 0.0), 0.0, 0.0001, "a zero window never rocks"
	)


func test_station_scripts_and_scene_have_no_pressure_logic() -> void:
	for path in STATION_SCRIPT_PATHS:
		var file := FileAccess.open(path, FileAccess.READ)
		assert_not_null(file, "must read %s" % path)
		if file == null:
			continue
		var content := file.get_as_text().to_lower()
		assert_false(content.contains("get_tree().quit"), "%s must not quit the game" % path)
		assert_false(content.contains("timer"), "%s must not carry pressure timing" % path)
		assert_false(content.contains("score"), "%s must not carry any tally" % path)
