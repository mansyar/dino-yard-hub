class_name ProgramLessons
extends RefCounted

## The three handmade Program-a-Dino lessons as pure data (see
## ProgramExecutor for the grid, heading, and log-jump encoding). Each
## lesson is a Dictionary Phase 2 can consume directly:
##   "number"        lesson sign number, 1..3
##   "slot_count"    card slots: 3 / 4 / 5 (FR-3)
##   "start_tile"    Vector2i the dino starts (and resets) on
##   "start_heading" ProgramExecutor.Heading at the start tile
##   "path_tiles"    landable tiles in route order, start and egg included
##                   and log tiles excluded: WALK/JUMP may only land here
##   "egg_tile"      Vector2i the run stops on (also the last path tile)
##   "log_tiles"     obstacle tiles the dino jumps over and never lands on
##                   (lesson 3 only; empty elsewhere)
##   "solution"      card fixture that reaches the egg, for tests only;
##                   Phase 2 never shows it to the child
##
## Solutions: lesson 1 walks straight north three tiles; lesson 2 walks
## past the turn, turns right, and walks onto the egg; lesson 3 walks, jumps
## the log, walks, turns right, and walks onto the egg. Every solution uses
## all of its lesson's slots.


static func lesson_count() -> int:
	## Number of handmade lessons (signs 1..3).
	return 3


static func get_lesson(number: int) -> Dictionary:
	## Lesson data for a sign number (1..3); anything else falls back to
	## lesson 1 so a stray sign can never strand the child.
	match number:
		2:
			return {
				"number": 2,
				"slot_count": 4,
				"start_tile": Vector2i(0, 0),
				"start_heading": ProgramExecutor.Heading.NORTH,
				"path_tiles":
				[
					Vector2i(0, 0),
					Vector2i(0, -1),
					Vector2i(0, -2),
					Vector2i(1, -2),
				],
				"egg_tile": Vector2i(1, -2),
				"log_tiles": [],
				"solution":
				[
					ProgramExecutor.Card.WALK,
					ProgramExecutor.Card.WALK,
					ProgramExecutor.Card.TURN_RIGHT,
					ProgramExecutor.Card.WALK,
				],
			}
		3:
			return {
				"number": 3,
				"slot_count": 5,
				"start_tile": Vector2i(0, 0),
				"start_heading": ProgramExecutor.Heading.NORTH,
				"path_tiles":
				[
					Vector2i(0, 0),
					Vector2i(0, -1),
					Vector2i(0, -3),
					Vector2i(0, -4),
					Vector2i(1, -4),
				],
				"egg_tile": Vector2i(1, -4),
				"log_tiles": [Vector2i(0, -2)],
				"solution":
				[
					ProgramExecutor.Card.WALK,
					ProgramExecutor.Card.JUMP,
					ProgramExecutor.Card.WALK,
					ProgramExecutor.Card.TURN_RIGHT,
					ProgramExecutor.Card.WALK,
				],
			}
		_:
			return {
				"number": 1,
				"slot_count": 3,
				"start_tile": Vector2i(0, 0),
				"start_heading": ProgramExecutor.Heading.NORTH,
				"path_tiles":
				[
					Vector2i(0, 0),
					Vector2i(0, -1),
					Vector2i(0, -2),
					Vector2i(0, -3),
				],
				"egg_tile": Vector2i(0, -3),
				"log_tiles": [],
				"solution":
				[
					ProgramExecutor.Card.WALK,
					ProgramExecutor.Card.WALK,
					ProgramExecutor.Card.WALK,
				],
			}


static func default_cards(lesson: Dictionary) -> Array:
	## Fresh card row for a lesson: every slot WALK (FR-3), used at run
	## start and whenever a lesson switch resets the cards (FR-8).
	var cards: Array = []
	cards.resize(int(lesson["slot_count"]))
	cards.fill(ProgramExecutor.Card.WALK)
	return cards
