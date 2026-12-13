extends GdToolsTest

## FR-5 / FR-6 / AC-4 / AC-5: step semantics (walk one tile, turn 90 degrees
## in place and never bonk, jump one tile, or two over a log), stop-on-egg,
## and bonk stop-reporting with the expected step index. All three handmade
## lessons are solvable headlessly and the classic wrong routes bonk where
## expected. Pure logic, exercised without a running tree.


func test_heading_steps_are_cardinal() -> void:
	assert_eq(
		ProgramExecutor.heading_step(ProgramExecutor.Heading.NORTH),
		Vector2i(0, -1),
		"north must step to world -Z (away from the camera)"
	)
	assert_eq(
		ProgramExecutor.heading_step(ProgramExecutor.Heading.EAST),
		Vector2i(1, 0),
		"east must step to world +X"
	)
	assert_eq(
		ProgramExecutor.heading_step(ProgramExecutor.Heading.SOUTH),
		Vector2i(0, 1),
		"south must step to world +Z (toward the camera)"
	)
	assert_eq(
		ProgramExecutor.heading_step(ProgramExecutor.Heading.WEST),
		Vector2i(-1, 0),
		"west must step to world -X"
	)
	assert_eq(
		ProgramExecutor.heading_step(99), Vector2i(0, -1), "an unknown heading must face north"
	)


func test_turns_rotate_headings_in_place() -> void:
	var north := ProgramExecutor.Heading.NORTH
	var east := ProgramExecutor.Heading.EAST
	var south := ProgramExecutor.Heading.SOUTH
	var west := ProgramExecutor.Heading.WEST
	assert_eq(ProgramExecutor.heading_after_turn_left(north), west, "left of north is west")
	assert_eq(ProgramExecutor.heading_after_turn_left(west), south, "left of west is south")
	assert_eq(ProgramExecutor.heading_after_turn_left(south), east, "left of south is east")
	assert_eq(ProgramExecutor.heading_after_turn_left(east), north, "left of east is north")
	assert_eq(ProgramExecutor.heading_after_turn_right(north), east, "right of north is east")
	assert_eq(ProgramExecutor.heading_after_turn_right(east), south, "right of east is south")
	assert_eq(ProgramExecutor.heading_after_turn_right(south), west, "right of south is west")
	assert_eq(ProgramExecutor.heading_after_turn_right(west), north, "right of west is north")


func test_card_cycle_order_and_names() -> void:
	assert_eq(
		ProgramExecutor.next_card(ProgramExecutor.Card.WALK),
		ProgramExecutor.Card.TURN_LEFT,
		"WALK must cycle to TURN LEFT"
	)
	assert_eq(
		ProgramExecutor.next_card(ProgramExecutor.Card.TURN_LEFT),
		ProgramExecutor.Card.TURN_RIGHT,
		"TURN LEFT must cycle to TURN RIGHT"
	)
	assert_eq(
		ProgramExecutor.next_card(ProgramExecutor.Card.TURN_RIGHT),
		ProgramExecutor.Card.JUMP,
		"TURN RIGHT must cycle to JUMP"
	)
	assert_eq(
		ProgramExecutor.next_card(ProgramExecutor.Card.JUMP),
		ProgramExecutor.Card.WALK,
		"JUMP must wrap back to WALK"
	)
	assert_eq(ProgramExecutor.card_name(ProgramExecutor.Card.WALK), "WALK", "walk word sign")
	assert_eq(
		ProgramExecutor.card_name(ProgramExecutor.Card.TURN_LEFT),
		"TURN LEFT",
		"turn left word sign"
	)
	assert_eq(
		ProgramExecutor.card_name(ProgramExecutor.Card.TURN_RIGHT),
		"TURN RIGHT",
		"turn right word sign"
	)
	assert_eq(ProgramExecutor.card_name(ProgramExecutor.Card.JUMP), "JUMP", "jump word sign")


func test_walk_moves_one_tile_forward() -> void:
	var lesson := ProgramLessons.get_lesson(1)
	var step := ProgramExecutor.execute_step(
		lesson, Vector2i(0, 0), ProgramExecutor.Heading.NORTH, ProgramExecutor.Card.WALK
	)
	assert_eq(step["to_tile"], Vector2i(0, -1), "walk must move exactly one tile forward")
	assert_eq(step["to_heading"], ProgramExecutor.Heading.NORTH, "walk must keep the heading")
	assert_false(bool(step["is_bonk"]), "walking along the path must not bonk")
	assert_false(bool(step["is_egg"]), "the first tile is not the egg")
	assert_false(bool(step["is_jump"]), "a walk is not a jump")


func test_turn_never_bonks_even_facing_off_path() -> void:
	var lesson := ProgramLessons.get_lesson(2)
	# (0, -2) facing north looks straight off the path; turning must be safe.
	var step := ProgramExecutor.execute_step(
		lesson, Vector2i(0, -2), ProgramExecutor.Heading.NORTH, ProgramExecutor.Card.TURN_RIGHT
	)
	assert_eq(step["to_tile"], Vector2i(0, -2), "a turn must stay on the same tile")
	assert_eq(step["to_heading"], ProgramExecutor.Heading.EAST, "turn right must face east")
	assert_false(bool(step["is_bonk"]), "turning in place must never bonk")
	assert_false(bool(step["is_egg"]), "turning never enters the egg tile")


func test_jump_without_obstacle_hops_one_tile() -> void:
	var lesson := ProgramLessons.get_lesson(1)
	var step := ProgramExecutor.execute_step(
		lesson, Vector2i(0, 0), ProgramExecutor.Heading.NORTH, ProgramExecutor.Card.JUMP
	)
	assert_eq(step["to_tile"], Vector2i(0, -1), "a bare jump must hop exactly one tile")
	assert_true(bool(step["is_jump"]), "the step must report itself as a jump")
	assert_false(bool(step["is_bonk"]), "jumping one tile along the path must not bonk")


func test_jump_over_log_clears_it_and_lands_beyond() -> void:
	var lesson := ProgramLessons.get_lesson(3)
	var step := ProgramExecutor.execute_step(
		lesson, Vector2i(0, -1), ProgramExecutor.Heading.NORTH, ProgramExecutor.Card.JUMP
	)
	assert_eq(step["to_tile"], Vector2i(0, -3), "jumping the log must land on the tile beyond")
	assert_true(bool(step["is_jump"]), "the log clear must report itself as a jump")
	assert_false(bool(step["is_bonk"]), "jumping the log must not bonk")
	assert_false(bool(step["is_egg"]), "the landing tile past the log is not the egg")


func test_jump_over_log_onto_egg_ends_the_step() -> void:
	var lesson := {
		"start_tile": Vector2i(0, 0),
		"start_heading": ProgramExecutor.Heading.NORTH,
		"path_tiles": [Vector2i(0, 0), Vector2i(0, -1), Vector2i(0, -3)],
		"egg_tile": Vector2i(0, -3),
		"log_tiles": [Vector2i(0, -2)],
	}
	var step := ProgramExecutor.execute_step(
		lesson, Vector2i(0, -1), ProgramExecutor.Heading.NORTH, ProgramExecutor.Card.JUMP
	)
	assert_eq(step["to_tile"], Vector2i(0, -3), "the jump must land beyond the log")
	assert_true(bool(step["is_egg"]), "landing on the egg by jumping must report the egg")


func test_jump_landing_on_a_second_log_bonks() -> void:
	var lesson := {
		"start_tile": Vector2i(0, 0),
		"start_heading": ProgramExecutor.Heading.NORTH,
		"path_tiles": [Vector2i(0, 0), Vector2i(0, -1), Vector2i(0, -4)],
		"egg_tile": Vector2i(0, -4),
		"log_tiles": [Vector2i(0, -2), Vector2i(0, -3)],
	}
	var step := ProgramExecutor.execute_step(
		lesson, Vector2i(0, -1), ProgramExecutor.Heading.NORTH, ProgramExecutor.Card.JUMP
	)
	assert_true(bool(step["is_bonk"]), "landing on a log past the first must bonk")
	assert_eq(step["to_tile"], Vector2i(0, -1), "a bonk must stay on the take-off tile")


func test_walk_off_path_bonks_and_stays_put() -> void:
	var lesson := ProgramLessons.get_lesson(1)
	var step := ProgramExecutor.execute_step(
		lesson, Vector2i(0, 0), ProgramExecutor.Heading.WEST, ProgramExecutor.Card.WALK
	)
	assert_true(bool(step["is_bonk"]), "leaving the path must bonk")
	assert_eq(step["to_tile"], Vector2i(0, 0), "a bonk must never enter the bad tile")
	assert_false(bool(step["is_egg"]), "a bonk is never the egg")


func test_unknown_card_bonks_and_stays_put() -> void:
	var lesson := ProgramLessons.get_lesson(1)
	var step := ProgramExecutor.execute_step(
		lesson, Vector2i(0, 0), ProgramExecutor.Heading.NORTH, 99
	)
	assert_true(bool(step["is_bonk"]), "an unknown card must bonk rather than wander")
	assert_eq(step["to_tile"], Vector2i(0, 0), "an unknown card must stay put")


func test_all_lesson_solutions_reach_the_egg() -> void:
	for number in 3:
		var lesson := ProgramLessons.get_lesson(number + 1)
		var solution: Array = lesson["solution"]
		var result := ProgramExecutor.run_route(lesson, solution)
		assert_eq(
			int(result["outcome"]),
			ProgramExecutor.Outcome.EGG,
			"lesson %d solution must reach the egg" % (number + 1)
		)
		assert_eq(
			int(result["stop_index"]),
			solution.size() - 1,
			"lesson %d solution must stop on its final card" % (number + 1)
		)
		assert_eq(
			result["final_tile"],
			lesson["egg_tile"],
			"lesson %d solution must end on the egg tile" % (number + 1)
		)
		assert_eq(
			(result["steps"] as Array).size(),
			solution.size(),
			"lesson %d solution must execute every card" % (number + 1)
		)


func test_run_stops_on_egg_and_skips_remaining_cards() -> void:
	var lesson := ProgramLessons.get_lesson(1)
	var cards: Array = lesson["solution"]
	cards.append(ProgramExecutor.Card.TURN_LEFT)
	cards.append(ProgramExecutor.Card.WALK)
	var result := ProgramExecutor.run_route(lesson, cards)
	assert_eq(int(result["outcome"]), ProgramExecutor.Outcome.EGG, "the run must end at the egg")
	assert_eq(int(result["stop_index"]), 2, "the run must stop on the egg-entering card")
	assert_eq(result["final_tile"], Vector2i(0, -3), "the dino must stay on the egg tile")
	assert_eq((result["steps"] as Array).size(), 3, "cards after the egg must not execute")


func test_all_walk_bonks_in_lesson_2_at_step_index_2() -> void:
	var lesson := ProgramLessons.get_lesson(2)
	var result := ProgramExecutor.run_route(lesson, ProgramLessons.default_cards(lesson))
	assert_eq(int(result["outcome"]), ProgramExecutor.Outcome.BONK, "all-WALK must bonk")
	assert_eq(int(result["stop_index"]), 2, "all-WALK must bonk on the card that walks off north")
	assert_eq(
		result["final_tile"],
		Vector2i(0, -2),
		"the bonk must leave the dino on the tile before the miss"
	)
	assert_eq(
		int(result["final_heading"]),
		ProgramExecutor.Heading.NORTH,
		"the failed walk keeps the north heading"
	)
	var steps: Array = result["steps"]
	assert_eq(steps.size(), 3, "the run must stop after the bonking card")
	assert_true(bool(steps[2]["is_bonk"]), "the reported step must be the bonk")
	assert_eq(int(steps[2]["index"]), 2, "the bonk record must carry its step index")


func test_walk_into_log_bonks_in_lesson_3_at_step_index_1() -> void:
	var lesson := ProgramLessons.get_lesson(3)
	var result := ProgramExecutor.run_route(lesson, ProgramLessons.default_cards(lesson))
	assert_eq(int(result["outcome"]), ProgramExecutor.Outcome.BONK, "walking at the log must bonk")
	assert_eq(int(result["stop_index"]), 1, "the log bonk must land on the second card")
	assert_eq(
		result["final_tile"],
		Vector2i(0, -1),
		"the log bonk must leave the dino before the log tile"
	)
	var steps: Array = result["steps"]
	assert_eq(steps.size(), 2, "the run must stop after the bonking card")
	assert_true(bool(steps[1]["is_bonk"]), "the reported step must be the log bonk")
	assert_eq(steps[1]["to_tile"], Vector2i(0, -1), "the log bonk step must not enter the log tile")


func test_routes_that_run_out_of_cards_report_out_of_cards() -> void:
	var lesson := ProgramLessons.get_lesson(1)
	var one_walk := ProgramExecutor.run_route(lesson, [ProgramExecutor.Card.WALK])
	assert_eq(
		int(one_walk["outcome"]),
		ProgramExecutor.Outcome.OUT_OF_CARDS,
		"ending mid-path must report out of cards, not a bonk"
	)
	assert_eq(int(one_walk["stop_index"]), 1, "out-of-cards stop index is one past the last card")
	assert_eq(one_walk["final_tile"], Vector2i(0, -1), "the dino simply stops mid-path")
	var empty := ProgramExecutor.run_route(lesson, [])
	assert_eq(
		int(empty["outcome"]),
		ProgramExecutor.Outcome.OUT_OF_CARDS,
		"an empty route must report out of cards"
	)
	assert_eq(int(empty["stop_index"]), 0, "an empty route stops at index 0")
	assert_eq(empty["final_tile"], Vector2i(0, 0), "an empty route never leaves the start")
	assert_eq((empty["steps"] as Array).size(), 0, "an empty route executes no steps")


func test_all_jump_still_solves_the_straight_lesson() -> void:
	var lesson := ProgramLessons.get_lesson(1)
	var result := (
		ProgramExecutor
		. run_route(
			lesson,
			[
				ProgramExecutor.Card.JUMP,
				ProgramExecutor.Card.JUMP,
				ProgramExecutor.Card.JUMP,
			]
		)
	)
	assert_eq(
		int(result["outcome"]),
		ProgramExecutor.Outcome.EGG,
		"jumps with no obstacle ahead hop one tile each and reach the egg"
	)
	assert_eq(int(result["stop_index"]), 2, "the last hop lands on the egg")
