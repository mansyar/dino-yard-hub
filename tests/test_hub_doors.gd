extends GdToolsTest

## FR-5 / FR-6 / FR-7 (AC-5..AC-7): five station doors with one-word
## Fredoka signs along the far yard edge, nearest-door steady highlight
## and one-button wiggle on locked doors, the PROGRAM door alone
## opening to the station, and no timer, score, fail-state, or quit
## logic anywhere in the hub scripts or scene.

const HUB_SCENE_PATH := "res://scenes/hub.tscn"
const EXPECTED_WORDS := ["PROGRAM", "TRUCKS", "SPACE", "FARM", "DRIVE"]
const EXPECTED_MOTIFS := ["card", "wheel", "rocket", "leaf", "road"]
const HUB_SCRIPT_PATHS := [
	"res://scripts/hub.gd",
	"res://scripts/hub_door.gd",
	"res://scripts/hub_trex.gd",
	"res://scripts/hub_decoration.gd",
	"res://scenes/hub.tscn",
]


func test_hub_builds_five_doors_with_sign_texts() -> void:
	var hub := _instantiate_hub()
	if hub == null:
		return
	hub.build_hub()
	var doors_node := hub.get_node_or_null("Doors")
	assert_not_null(doors_node, "hub scene must contain the Doors node")
	if doors_node == null:
		hub.free()
		return
	assert_eq(doors_node.get_child_count(), 5, "the hub must build exactly five doors")
	assert_eq(hub.doors.size(), 5, "the hub must collect the five built doors")
	var expected_positions := HubDoor.all_door_positions()
	for index in EXPECTED_WORDS.size():
		var door := doors_node.get_child(index) as HubDoor
		assert_not_null(door, "door %d must carry the HubDoor script" % index)
		if door == null:
			continue
		assert_eq(door.sign_word, EXPECTED_WORDS[index], "door %d sign word" % index)
		assert_eq(door.position, expected_positions[index], "door %d position" % index)
		if EXPECTED_WORDS[index] == "PROGRAM":
			assert_false(door.is_locked(), "the PROGRAM door must start unlocked")
			assert_true(door.is_open(), "the PROGRAM door must be the open door")
		else:
			assert_true(door.is_locked(), "door %d must start locked" % index)
			assert_false(door.is_open(), "door %d must stay locked" % index)
		assert_false(door.is_highlighted(), "door %d must start dimmed" % index)
		assert_false(door.is_wiggling(), "door %d must start at rest" % index)
		var sign := door.get_sign_label()
		assert_not_null(sign, "door %d must carry its sign label" % index)
		if sign != null:
			assert_eq(sign.text, EXPECTED_WORDS[index], "door %d sign text" % index)
			assert_not_null(sign.font, "door %d sign must carry a font" % index)
			if sign.font != null:
				assert_true(
					sign.font.resource_path.contains("Fredoka"),
					"door %d sign font must be Fredoka" % index
				)
		assert_not_null(door.get_panel(), "door %d must carry a door panel" % index)
		assert_eq(
			door.get_motif_kind(),
			EXPECTED_MOTIFS[index],
			"door %d (%s) must carry its own picture motif" % [index, EXPECTED_WORDS[index]]
		)
		var motif := door.get_motif()
		assert_not_null(motif, "door %d must carry a built motif on its panel" % index)
		if motif != null:
			assert_true(motif.get_child_count() > 0, "door %d motif must have toy shapes" % index)
		assert_not_null(door.get_frame_material(), "door %d must carry a frame material" % index)
		assert_not_null(door.get_sign_material(), "door %d must carry a sign material" % index)
		if door.get_panel_material() != null:
			assert_eq(
				door.get_panel_material().albedo_color,
				HubDoor.panel_color_for_word(EXPECTED_WORDS[index]),
				"door %d panel must wear its tinted colour" % index
			)
		if motif != null:
			assert_true(
				motif.get_child_count() >= 6, "door %d motif must be bold toy parts" % index
			)
		var panel := door.get_panel()
		if panel != null:
			for trim in ["TrimTop", "TrimBottom", "TrimLeft", "TrimRight", "LockKnob"]:
				assert_not_null(
					panel.get_node_or_null(trim), "door %d panel must carry %s" % [index, trim]
				)
		for part in ["PostBaseL", "PostBaseR", "FinialLeft", "FinialRight", "SignBoard"]:
			assert_not_null(door.get_node_or_null(part), "door %d must carry %s" % [index, part])
		var board := door.get_node_or_null("SignBoard") as MeshInstance3D
		var finial := door.get_node_or_null("FinialLeft") as Node3D
		if board != null and finial != null:
			var board_mesh := board.mesh as BoxMesh
			assert_not_null(board_mesh, "door %d sign board must be a box" % index)
			if board_mesh != null:
				assert_true(board_mesh.size.x >= 3.0, "door %d sign board must be chunky" % index)
				assert_true(board_mesh.size.z >= 0.14, "door %d sign board must be thick" % index)
			assert_true(
				finial.position.y < board.position.y - 0.3,
				"door %d finial must clear the sign word" % index
			)
	_check_door_identity_helpers_cover_every_word_and_fallback()
	hub.free()


func test_door_row_lines_far_edge_and_is_reachable() -> void:
	var positions := HubDoor.all_door_positions()
	assert_eq(positions.size(), 5, "the door row must hold five positions")
	assert_eq(
		HubDoor.SIGN_WORDS,
		EXPECTED_WORDS,
		"the sign words must read PROGRAM, TRUCKS, SPACE, FARM, DRIVE in order"
	)
	for index in positions.size():
		var door_position := positions[index]
		assert_eq(door_position.z, HubDoor.DOOR_ROW_Z, "door %d must line the far -Z edge" % index)
		assert_true(
			Hub.within_half_extents(door_position, Hub.FENCE_HALF_EXTENTS),
			"door %d must sit inside the fence" % index
		)
		var reachable := HubTrex.clamp_to_yard(Vector3(door_position.x, 0.0, door_position.z))
		var offset := door_position - reachable
		var distance := Vector2(offset.x, offset.z).length()
		assert_true(
			distance <= HubDoor.INTERACT_RANGE,
			"door %d must be reachable from the clamped yard" % index
		)
	assert_eq(
		HubDoor.door_position_for_index(0),
		Vector3(-8.0, 0.0, HubDoor.DOOR_ROW_Z),
		"the first door must start the row at x -8 on the far edge"
	)
	assert_eq(
		HubDoor.door_position_for_index(4),
		Vector3(8.0, 0.0, HubDoor.DOOR_ROW_Z),
		"the last door must end the row at x +8 on the far edge"
	)


func test_build_doors_is_idempotent() -> void:
	var hub := _instantiate_hub()
	if hub == null:
		return
	var first := hub.build_doors()
	var second := hub.build_doors()
	assert_eq(first, 5, "build_doors must build the five doors")
	assert_eq(second, first, "a second build_doors call must return the same count")
	var doors_node := hub.get_node_or_null("Doors")
	assert_not_null(doors_node, "build_doors must create the Doors node")
	if doors_node != null:
		assert_eq(doors_node.get_child_count(), 5, "a second call must build nothing new")
	hub.free()


func _check_door_identity_helpers_cover_every_word_and_fallback() -> void:
	var frame_colors: Array[Color] = []
	for index in EXPECTED_WORDS.size():
		var word: String = EXPECTED_WORDS[index]
		assert_eq(
			HubDoor.motif_for_word(word),
			EXPECTED_MOTIFS[index],
			"%s must carry the %s motif" % [word, EXPECTED_MOTIFS[index]]
		)
		assert_eq(
			HubDoor.panel_color_for_word(word),
			HubDoor.panel_color_for_word(word),
			"%s panel colour must be stable" % word
		)
		assert_false(
			HubDoor.sign_color_for_word(word) == HubDoor.frame_color_for_word(word),
			"%s sign board must contrast with its frame" % word
		)
		frame_colors.append(HubDoor.frame_color_for_word(word))
	for first in frame_colors.size():
		for second in range(first + 1, frame_colors.size()):
			assert_false(
				frame_colors[first] == frame_colors[second],
				"every door frame colour must be distinct (%d vs %d)" % [first, second]
			)
	assert_eq(
		HubDoor.frame_color_for_word("MYSTERY"),
		Color(0.45, 0.32, 0.20),
		"an unknown word must fall back to the wood frame"
	)
	assert_eq(
		HubDoor.motif_for_word("MYSTERY"),
		"card",
		"an unknown word must fall back to the card motif"
	)
	assert_eq(
		HubDoor.panel_color_for_word("MYSTERY"),
		Color(0.36, 0.40, 0.46),
		"an unknown word must fall back to the plain panel"
	)
	assert_eq(
		HubDoor.sign_color_for_word("MYSTERY"),
		Color(0.45, 0.32, 0.20),
		"an unknown word must fall back to the wood sign board"
	)
	var door := HubDoor.new()
	door.build_visuals("SPACE")
	assert_eq(door.get_motif_kind(), "rocket", "a built SPACE door must carry the rocket motif")
	assert_not_null(door.get_motif(), "a built door must carry its motif node")
	assert_false(door.is_open(), "a decorated door must still never open")
	assert_true(door.is_locked(), "a decorated door must stay locked")
	door.free()


func test_collect_doors_without_doors_node_is_no_op() -> void:
	var hub := Hub.new()
	hub._collect_doors()
	assert_eq(hub.doors.size(), 0, "collecting with no Doors node must leave no doors")
	var doors_node := Node3D.new()
	doors_node.name = "Doors"
	hub.add_child(doors_node)
	var plain := Node3D.new()
	doors_node.add_child(plain)
	var door := HubDoor.new()
	doors_node.add_child(door)
	hub._collect_doors()
	assert_eq(hub.doors.size(), 1, "only HubDoor children must be collected")
	assert_true(hub.doors[0] == door, "the collected door must be the HubDoor child")
	hub.free()


func test_build_hub_on_bare_node_builds_doors() -> void:
	var hub := Hub.new()
	hub.save_profile_path = _temp_profile_path()
	hub._ready()
	assert_not_null(hub.get_node_or_null("Doors"), "_ready must build the Doors node")
	assert_eq(hub.doors.size(), 5, "_ready must build the five doors")
	var doors_node := hub.get_node_or_null("Doors")
	if doors_node != null:
		assert_eq(doors_node.get_child_count(), 5, "the bare build must hold five doors")
	hub.free()


func test_nearest_door_index_selects_nearest_in_range() -> void:
	var positions := HubDoor.all_door_positions()
	assert_eq(
		HubDoor.nearest_door_index(Vector3(0.2, 0.0, -6.0), positions, HubDoor.INTERACT_RANGE),
		2,
		"standing by the SPACE door must select it"
	)
	assert_eq(
		HubDoor.nearest_door_index(Vector3(-7.6, 0.0, -6.0), positions, HubDoor.INTERACT_RANGE),
		0,
		"standing by the PROGRAM door must select it"
	)
	assert_eq(
		HubDoor.nearest_door_index(Vector3(8.0, 5.0, -6.0), positions, HubDoor.INTERACT_RANGE),
		4,
		"XZ distance must ignore the y coordinate"
	)


func test_nearest_door_index_none_in_range_and_empty() -> void:
	var positions := HubDoor.all_door_positions()
	assert_eq(
		HubDoor.nearest_door_index(Vector3(0.0, 0.0, 6.0), positions, HubDoor.INTERACT_RANGE),
		-1,
		"a player far from every door must select none"
	)
	var empty: Array[Vector3] = []
	assert_eq(
		HubDoor.nearest_door_index(Vector3.ZERO, empty, HubDoor.INTERACT_RANGE),
		-1,
		"an empty door row must select none"
	)


func test_nearest_door_index_tie_keeps_first_and_boundary_is_inclusive() -> void:
	var tied: Array[Vector3] = [Vector3(2.0, 0.0, 0.0), Vector3(-2.0, 0.0, 0.0)]
	assert_eq(
		HubDoor.nearest_door_index(Vector3.ZERO, tied, 3.0),
		0,
		"equally near doors must keep the first one"
	)
	var boundary: Array[Vector3] = [Vector3(3.5, 0.0, 0.0), Vector3(9.0, 0.0, 0.0)]
	assert_eq(
		HubDoor.nearest_door_index(Vector3.ZERO, boundary, 3.5),
		0,
		"a door exactly at range must still be selected"
	)
	var mixed: Array[Vector3] = [Vector3(9.0, 0.0, 0.0), Vector3(1.0, 0.0, 0.0)]
	assert_eq(
		HubDoor.nearest_door_index(Vector3.ZERO, mixed, 3.5),
		1,
		"out-of-range doors must be skipped for a nearer later door"
	)


func test_refresh_highlights_selects_only_the_nearest_door() -> void:
	var hub := _instantiate_hub()
	if hub == null:
		return
	hub.build_hub()
	var selected := hub.refresh_door_highlights(Vector3(-3.8, 0.0, -6.0))
	assert_true(selected == hub.doors[1], "the TRUCKS door must be selected near it")
	for index in hub.doors.size():
		assert_eq(
			hub.doors[index].is_highlighted(),
			index == 1,
			"only the selected door %d may be highlighted" % index
		)
	var none := hub.refresh_door_highlights(Vector3(0.0, 0.0, 6.0))
	assert_true(none == null, "standing far away must select no door")
	for door in hub.doors:
		assert_false(door.is_highlighted(), "every door must dim when none is selected")
	hub.free()


func test_highlight_is_steady_not_pulsing() -> void:
	assert_almost_eq(
		HubDoor.emission_energy_for_highlighted(true),
		HubDoor.HIGHLIGHT_ENERGY,
		0.0001,
		"the highlighted state must use the constant highlight energy"
	)
	assert_almost_eq(
		HubDoor.emission_energy_for_highlighted(false),
		HubDoor.DIM_ENERGY,
		0.0001,
		"the dimmed state must use the constant dim energy"
	)
	var hub := _instantiate_hub()
	if hub == null:
		return
	hub.build_hub()
	var near := Vector3(0.0, 0.0, -6.0)
	hub.refresh_door_highlights(near)
	var selected := hub.doors[2]
	assert_almost_eq(
		selected.get_panel_material().emission_energy_multiplier,
		HubDoor.HIGHLIGHT_ENERGY,
		0.0001,
		"the selected panel must glow at the steady highlight energy"
	)
	for _step in 10:
		hub.step_interaction(0.1, near)
		assert_almost_eq(
			selected.get_panel_material().emission_energy_multiplier,
			HubDoor.HIGHLIGHT_ENERGY,
			0.0001,
			"the highlight must stay constant while selected, never pulsing"
		)
	assert_almost_eq(
		hub.doors[0].get_panel_material().emission_energy_multiplier,
		HubDoor.DIM_ENERGY,
		0.0001,
		"unselected doors must stay dimmed"
	)
	hub.free()


func test_interact_triggers_wiggle_and_door_stays_locked() -> void:
	var hub := _instantiate_hub()
	if hub == null:
		return
	hub.build_hub()
	assert_true(
		hub.interact_with_nearest_door(Vector3(0.0, 0.0, -6.0)),
		"interact near a door must trigger its wiggle"
	)
	var door := hub.doors[2]
	assert_true(door.is_wiggling(), "the pressed door must enter the wiggle state")
	assert_false(door.is_open(), "the pressed door must stay locked")
	assert_true(door.is_locked(), "the pressed door must report locked")
	assert_true(door.get_panel().visible, "the pressed panel must stay visible, never opening")
	assert_eq(
		door.position,
		HubDoor.door_position_for_index(2),
		"the wiggle must not move the door from its doorway"
	)
	assert_false(
		hub.interact_with_nearest_door(Vector3(0.0, 0.0, 6.0)),
		"interact far from every door must do nothing"
	)
	hub.free()


func test_every_door_responds_but_only_program_opens() -> void:
	var hub := _instantiate_hub()
	if hub == null:
		return
	hub.build_hub()
	for index in hub.doors.size():
		var door_position := HubDoor.door_position_for_index(index)
		var near := Vector3(door_position.x, 0.0, -6.0)
		assert_true(
			hub.interact_with_nearest_door(near),
			"door %d must respond when pressed near it" % index
		)
		var door := hub.doors[index]
		if door.sign_word == "PROGRAM":
			assert_true(door.is_open(), "the PROGRAM door must be open")
			assert_false(door.is_wiggling(), "the PROGRAM door must open, not wiggle")
		else:
			assert_true(door.is_wiggling(), "door %d must be wiggling after a press" % index)
			assert_false(door.is_open(), "door %d must stay locked shut" % index)
			assert_true(door.is_locked(), "door %d must stay locked" % index)
			assert_true(door.get_panel().visible, "door %d panel must stay shut" % index)
	hub.free()


func test_wiggle_steps_settles_and_repeated_presses_extend() -> void:
	var door := HubDoor.new()
	door.build_visuals("SPACE")
	door.trigger_wiggle()
	assert_true(door.is_wiggling(), "trigger must start the wiggle")
	assert_almost_eq(
		door.wiggle_remaining_time(),
		HubDoor.WIGGLE_DURATION,
		0.0001,
		"a press must reset the wiggle"
	)
	door.step_wiggle(0.1)
	assert_true(absf(door.get_panel().rotation.z) > 0.001, "a mid-wiggle step must tilt the panel")
	door.trigger_wiggle()
	assert_almost_eq(
		door.wiggle_remaining_time(),
		HubDoor.WIGGLE_DURATION,
		0.0001,
		"a repeated press must restart the wiggle harmlessly"
	)
	door.step_wiggle(HubDoor.WIGGLE_DURATION + 1.0)
	assert_false(door.is_wiggling(), "the wiggle must settle after its duration")
	assert_almost_eq(
		door.get_panel().rotation.z, 0.0, 0.0001, "a settled door must rest at zero rotation"
	)
	door.step_wiggle(0.1)
	assert_false(door.is_wiggling(), "stepping a settled door must stay settled")
	door.free()


func test_wiggle_angle_helper_bounds() -> void:
	assert_almost_eq(
		HubDoor.wiggle_angle_for_remaining(0.0), 0.0, 0.0001, "no time remaining means rest"
	)
	assert_almost_eq(
		HubDoor.wiggle_angle_for_remaining(-1.0), 0.0, 0.0001, "negative time means rest"
	)
	assert_almost_eq(
		HubDoor.wiggle_angle_for_remaining(HubDoor.WIGGLE_DURATION + 1.0),
		0.0,
		0.0001,
		"time beyond the wiggle means rest"
	)
	var mid := HubDoor.wiggle_angle_for_remaining(HubDoor.WIGGLE_DURATION - 0.1)
	assert_true(mid != 0.0, "a mid-wiggle remaining time must tilt the panel")
	assert_true(absf(mid) <= HubDoor.WIGGLE_AMPLITUDE, "the wiggle tilt must stay soft and bounded")


func test_unbuilt_door_state_is_safe() -> void:
	var door := HubDoor.new()
	door.set_highlighted(true)
	assert_true(door.is_highlighted(), "an unbuilt door must still record its highlight state")
	assert_true(door.get_panel_material() == null, "an unbuilt door has no panel material")
	assert_true(door.get_panel() == null, "an unbuilt door has no panel")
	assert_true(door.get_sign_label() == null, "an unbuilt door has no sign label")
	door.trigger_wiggle()
	assert_true(door.is_wiggling(), "an unbuilt door must still track its wiggle state")
	door.set_highlighted(false)
	assert_false(door.is_highlighted(), "an unbuilt door must record the dimmed state")
	door.free()


func test_step_interaction_advances_wiggle_and_highlight() -> void:
	var hub := _instantiate_hub()
	if hub == null:
		return
	hub.build_hub()
	var near := Vector3(-4.0, 0.0, -6.0)
	hub.interact_with_nearest_door(near)
	var selected := hub.step_interaction(0.1, near)
	assert_true(selected == hub.doors[1], "the step must keep the TRUCKS door selected")
	assert_true(hub.doors[1].is_wiggling(), "the step must advance the wiggle without ending it")
	hub.step_interaction(HubDoor.WIGGLE_DURATION + 1.0, near)
	assert_false(hub.doors[1].is_wiggling(), "a long step must settle the wiggle")
	hub.free()


func test_selected_door_for_without_doors_is_null() -> void:
	var hub := Hub.new()
	assert_true(hub.selected_door_for(Vector3.ZERO) == null, "no built doors must select nothing")
	hub.free()


func test_physics_process_interaction_paths() -> void:
	var bare := Hub.new()
	bare._physics_process(0.1)
	assert_eq(bare.doors.size(), 0, "physics before build must be a no-op")
	bare.save_profile_path = _temp_profile_path()
	bare.build_hub()
	bare._physics_process(0.1)
	assert_eq(bare.doors.size(), 5, "physics without a T. rex must be a no-op")
	bare.free()
	var hub := _instantiate_hub()
	if hub == null:
		return
	hub.build_hub()
	var trex := hub.get_node_or_null("HubTrex") as Node3D
	assert_not_null(trex, "hub scene must contain the T. rex holder")
	if trex == null:
		hub.free()
		return
	trex.position = Vector3(0.0, 0.0, -6.0)
	hub._physics_process(0.1)
	assert_true(hub.doors[2].is_highlighted(), "physics must highlight the nearest door")
	Input.action_press("interact")
	hub._physics_process(0.1)
	Input.action_release("interact")
	assert_true(hub.doors[2].is_wiggling(), "physics must wiggle on an interact press")
	hub.free()


func test_no_banned_words_on_signs_or_sign_list() -> void:
	for word in HubDoor.SIGN_WORDS:
		assert_false(HubDoor.contains_banned_word(word), "sign word %s must be child-safe" % word)
	for banned in HubDoor.BANNED_WORDS:
		assert_true(
			HubDoor.contains_banned_word(banned), "the banned-word check must catch '%s'" % banned
		)
	assert_true(HubDoor.contains_banned_word("Wrong"), "the check must be case-insensitive")
	assert_true(HubDoor.contains_banned_word("FAIL"), "the check must catch shouting FAIL")
	assert_false(HubDoor.contains_banned_word(""), "empty text must be safe")
	assert_false(HubDoor.contains_banned_word("PROGRAM"), "clean text must pass the check")


func test_hub_scripts_and_scene_have_no_pressure_or_quit_logic() -> void:
	for path in HUB_SCRIPT_PATHS:
		var file := FileAccess.open(path, FileAccess.READ)
		assert_not_null(file, "hub source must be readable: %s" % path)
		if file == null:
			continue
		var text := file.get_as_text().to_lower()
		assert_false(text.contains("get_tree().quit"), "%s must have no quit path" % path)
		assert_false(text.contains("timer"), "%s must have no timer logic" % path)
		assert_false(text.contains("create_timer"), "%s must have no timer logic" % path)
		assert_false(text.contains("score"), "%s must have no score logic" % path)
		# hub_door.gd legitimately names the banned words once, in its BANNED_WORDS
		# definition; drop that line so the check targets pressure copy, not the guard.
		var copy_lines: Array[String] = []
		for line in text.split("\n"):
			if line.contains("const banned_words"):
				continue
			copy_lines.append(line)
		var pressure_copy := "\n".join(copy_lines)
		assert_false(
			pressure_copy.contains("game over"), "%s must carry no banned pressure copy" % path
		)
		assert_false(
			pressure_copy.contains("try harder"), "%s must carry no banned pressure copy" % path
		)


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
	## Fresh empty profile per hub build so tests never read or write
	## the real player save.
	var path := "user://test_hub_%d_%d.json" % [Time.get_ticks_msec(), randi() % 1000000]
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	return path
