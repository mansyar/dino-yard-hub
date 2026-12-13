extends GdToolsTest

## FR-2 / AC-4 (lesson data half): the three handmade lessons carry the
## slot counts 3/4/5, start tile + heading, ordered landable path tiles,
## egg tile, and the lesson-3 log tile, with a solution fixture per lesson
## that uses every slot. Pure data, exercised headlessly.


func test_three_lessons_with_slot_counts_3_4_5() -> void:
	assert_eq(ProgramLessons.lesson_count(), 3, "there must be three handmade lessons")
	for number in 3:
		var lesson := ProgramLessons.get_lesson(number + 1)
		assert_eq(int(lesson["number"]), number + 1, "lesson number must match its sign")
		assert_eq(int(lesson["slot_count"]), number + 3, "slot counts must grow 3 / 4 / 5")


func test_lesson_1_is_a_straight_walk_north() -> void:
	var lesson := ProgramLessons.get_lesson(1)
	assert_eq(lesson["start_tile"], Vector2i(0, 0), "lesson 1 must start at the origin tile")
	assert_eq(
		int(lesson["start_heading"]),
		ProgramExecutor.Heading.NORTH,
		"lesson 1 must face north along its straight path"
	)
	assert_eq(
		lesson["path_tiles"],
		[Vector2i(0, 0), Vector2i(0, -1), Vector2i(0, -2), Vector2i(0, -3)],
		"lesson 1 path must run straight north to the egg"
	)
	assert_eq(lesson["egg_tile"], Vector2i(0, -3), "lesson 1 egg must cap the straight path")
	assert_eq(lesson["log_tiles"], [], "lesson 1 must have no log")
	assert_eq(
		lesson["solution"],
		[
			ProgramExecutor.Card.WALK,
			ProgramExecutor.Card.WALK,
			ProgramExecutor.Card.WALK,
		],
		"lesson 1 solution must be three walks"
	)


func test_lesson_2_turns_right_onto_the_egg() -> void:
	var lesson := ProgramLessons.get_lesson(2)
	assert_eq(lesson["start_tile"], Vector2i(0, 0), "lesson 2 must start at the origin tile")
	assert_eq(
		int(lesson["start_heading"]),
		ProgramExecutor.Heading.NORTH,
		"lesson 2 must start facing north so the turn is the puzzle"
	)
	assert_eq(
		lesson["path_tiles"],
		[Vector2i(0, 0), Vector2i(0, -1), Vector2i(0, -2), Vector2i(1, -2)],
		"lesson 2 path must bend east on its last tile"
	)
	assert_eq(lesson["egg_tile"], Vector2i(1, -2), "lesson 2 egg must sit past the turn")
	assert_eq(lesson["log_tiles"], [], "lesson 2 must have no log")
	assert_eq(
		lesson["solution"],
		[
			ProgramExecutor.Card.WALK,
			ProgramExecutor.Card.WALK,
			ProgramExecutor.Card.TURN_RIGHT,
			ProgramExecutor.Card.WALK,
		],
		"lesson 2 solution must walk, walk, turn right, walk"
	)


func test_lesson_3_has_a_log_tile_between_path_tiles() -> void:
	var lesson := ProgramLessons.get_lesson(3)
	assert_eq(lesson["start_tile"], Vector2i(0, 0), "lesson 3 must start at the origin tile")
	assert_eq(
		int(lesson["start_heading"]),
		ProgramExecutor.Heading.NORTH,
		"lesson 3 must start facing north toward the log"
	)
	assert_eq(
		lesson["path_tiles"],
		[
			Vector2i(0, 0),
			Vector2i(0, -1),
			Vector2i(0, -3),
			Vector2i(0, -4),
			Vector2i(1, -4),
		],
		"lesson 3 landable path must skip the log tile and land beyond it"
	)
	assert_eq(lesson["egg_tile"], Vector2i(1, -4), "lesson 3 egg must sit past the turn")
	assert_eq(
		lesson["log_tiles"],
		[Vector2i(0, -2)],
		"lesson 3 log must occupy the tile between (0, -1) and (0, -3)"
	)
	assert_eq(
		lesson["solution"],
		[
			ProgramExecutor.Card.WALK,
			ProgramExecutor.Card.JUMP,
			ProgramExecutor.Card.WALK,
			ProgramExecutor.Card.TURN_RIGHT,
			ProgramExecutor.Card.WALK,
		],
		"lesson 3 solution must jump the log, then turn right onto the egg"
	)


func test_every_path_includes_start_and_egg_and_excludes_logs() -> void:
	for number in 3:
		var lesson := ProgramLessons.get_lesson(number + 1)
		var path_tiles: Array = lesson["path_tiles"]
		assert_true(
			path_tiles.has(lesson["start_tile"]),
			"lesson %d path must include its start tile" % (number + 1)
		)
		assert_true(
			path_tiles.has(lesson["egg_tile"]),
			"lesson %d path must include its egg tile" % (number + 1)
		)
		assert_eq(
			path_tiles[path_tiles.size() - 1],
			lesson["egg_tile"],
			"lesson %d egg must be the last path tile" % (number + 1)
		)
		for log_tile in lesson["log_tiles"]:
			assert_false(
				path_tiles.has(log_tile),
				"lesson %d log tile must never be a landing tile" % (number + 1)
			)


func test_every_solution_uses_all_of_its_slots() -> void:
	for number in 3:
		var lesson := ProgramLessons.get_lesson(number + 1)
		var solution: Array = lesson["solution"]
		assert_eq(
			solution.size(),
			int(lesson["slot_count"]),
			"lesson %d solution must use every slot exactly once" % (number + 1)
		)


func test_default_cards_are_all_walk_at_slot_count() -> void:
	for number in 3:
		var lesson := ProgramLessons.get_lesson(number + 1)
		var cards := ProgramLessons.default_cards(lesson)
		assert_eq(
			cards.size(),
			int(lesson["slot_count"]),
			"lesson %d defaults must fill every slot" % (number + 1)
		)
		for card in cards:
			assert_eq(
				int(card),
				ProgramExecutor.Card.WALK,
				"lesson %d cards must default to WALK" % (number + 1)
			)


func test_unknown_lesson_number_falls_back_to_lesson_1() -> void:
	assert_eq(
		int(ProgramLessons.get_lesson(99)["number"]),
		1,
		"an unknown sign number must fall back to lesson 1"
	)
	assert_eq(
		int(ProgramLessons.get_lesson(0)["number"]), 1, "lesson number 0 must fall back to lesson 1"
	)
