class_name ProgramExecutor
extends RefCounted

## Pure route executor for Program-a-Dino: cards in, tile outcomes out, with
## no rendering or scene dependency so every rule is testable headlessly.
##
## Grid and heading mapping (Phase 2 maps the grid onto the 3D station):
## a tile is a Vector2i(x, y) where x grows east and y grows south. As world
## directions that is +X east and +Z south (toward the fixed camera), so
## NORTH is Vector2i(0, -1) (world -Z, away from the camera, the hub's stick
## "up"), EAST is Vector2i(1, 0), SOUTH is Vector2i(0, 1), and WEST is
## Vector2i(-1, 0). The Heading values run clockwise N -> E -> S -> W viewed
## from above, so TURN RIGHT is +1 and TURN LEFT is -1 (mod 4). Phase 2 can
## place a tile at Vector3(tile.x, 0, tile.y) * tile_size and face the rex
## (which faces +Z locally) with HubTrex.yaw_for_heading on the step vector.
##
## Log encoding (lesson 3): a log tile is an obstacle tile on the path that
## the dino never lands on. WALK into it bonks. JUMP facing it clears it and
## lands on the tile beyond (two tiles from the take-off tile); JUMP with no
## log ahead hops exactly one tile like a walk. Landing on a log tile (only
## possible past a double log) or off the path is a bonk.
##
## A bonk stops the run with the dino staying on its current tile: the bad
## tile is never entered, so Phase 2 can play a bump toward it and back.
## Entering the egg tile stops the run at once; remaining cards never run.

enum Card { WALK, TURN_LEFT, TURN_RIGHT, JUMP }
enum Heading { NORTH, EAST, SOUTH, WEST }
enum Outcome { EGG, BONK, OUT_OF_CARDS }

const CARD_NAMES := ["WALK", "TURN LEFT", "TURN RIGHT", "JUMP"]


static func card_name(card: int) -> String:
	## Display word for a card, in cycle order (wrapping for any int).
	return CARD_NAMES[wrapi(card, 0, CARD_NAMES.size())]


static func next_card(card: int) -> int:
	## The next card in the cycle WALK -> TURN LEFT -> TURN RIGHT -> JUMP,
	## wrapping back to WALK. The one button cycles with this.
	return wrapi(card + 1, 0, CARD_NAMES.size())


static func heading_step(heading: int) -> Vector2i:
	## The one-tile step for a heading; unknown headings face NORTH.
	match heading:
		Heading.EAST:
			return Vector2i(1, 0)
		Heading.SOUTH:
			return Vector2i(0, 1)
		Heading.WEST:
			return Vector2i(-1, 0)
		_:
			return Vector2i(0, -1)


static func heading_after_turn_left(heading: int) -> int:
	## Heading after a 90-degree turn to the dino's left, in place.
	return wrapi(heading - 1, 0, 4)


static func heading_after_turn_right(heading: int) -> int:
	## Heading after a 90-degree turn to the dino's right, in place.
	return wrapi(heading + 1, 0, 4)


static func execute_step(lesson: Dictionary, tile: Vector2i, heading: int, card: int) -> Dictionary:
	## Execute one card from (tile, heading) on a lesson grid. Turns rotate
	## in place and never bonk. WALK/JUMP move to their landing tile or bonk
	## (staying put) when that tile is a log or off the path; a JUMP facing a
	## log lands on the tile beyond it. The result reports from/to tile and
	## heading plus is_bonk / is_egg / is_jump flags for animation.
	var path_tiles: Array = lesson.get("path_tiles", [])
	var log_tiles: Array = lesson.get("log_tiles", [])
	var egg_tile: Vector2i = lesson.get("egg_tile", Vector2i(2147483647, 2147483647))
	var result := {
		"card": card,
		"from_tile": tile,
		"to_tile": tile,
		"from_heading": heading,
		"to_heading": heading,
		"is_bonk": false,
		"is_egg": false,
		"is_jump": false,
	}
	match card:
		Card.TURN_LEFT:
			result["to_heading"] = heading_after_turn_left(heading)
		Card.TURN_RIGHT:
			result["to_heading"] = heading_after_turn_right(heading)
		Card.WALK, Card.JUMP:
			var step := heading_step(heading)
			var landing := tile + step
			result["is_jump"] = card == Card.JUMP
			if card == Card.JUMP and log_tiles.has(landing):
				landing = tile + step * 2
			if log_tiles.has(landing) or not path_tiles.has(landing):
				result["is_bonk"] = true
			else:
				result["to_tile"] = landing
				result["is_egg"] = landing == egg_tile
		_:
			result["is_bonk"] = true
	return result


static func run_route(lesson: Dictionary, cards: Array) -> Dictionary:
	## Run cards in sequence from the lesson start. Stops the moment the egg
	## tile is entered or a step bonks; remaining cards never execute. The
	## result reports the outcome, the stop_index (index of the egg/bonk
	## card, or cards.size() when the cards simply ran out), the final tile
	## and heading, and one executed-step record per card that ran (the
	## terminal bonk/egg step included, later cards omitted) so Phase 2 can
	## replay the run step by step with the active card glowing.
	var tile: Vector2i = lesson["start_tile"]
	var heading: int = lesson["start_heading"]
	var steps: Array = []
	var outcome := Outcome.OUT_OF_CARDS
	var stop_index := cards.size()
	for index in cards.size():
		var step := execute_step(lesson, tile, heading, int(cards[index]))
		step["index"] = index
		steps.append(step)
		tile = step["to_tile"]
		heading = step["to_heading"]
		if bool(step["is_bonk"]):
			outcome = Outcome.BONK
			stop_index = index
			break
		if bool(step["is_egg"]):
			outcome = Outcome.EGG
			stop_index = index
			break
	return {
		"outcome": outcome,
		"stop_index": stop_index,
		"final_tile": tile,
		"final_heading": heading,
		"steps": steps,
	}
