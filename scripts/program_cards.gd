class_name ProgramCards
extends RefCounted

## Pure card-row and focus rules for the Program-a-Dino station: slot
## count from the lesson, default cards, wrapping focus across cards,
## GO, the lesson signs, and RETURN, one-button card cycling, and the
## in-session lesson unlock gate. The station owns visuals, run playback,
## and input polling; this class owns only testable state so focus and
## cycling can be driven headlessly with no tree.

const TARGET_CARD := "card"
const TARGET_GO := "go"
const TARGET_LESSON := "lesson"
const TARGET_RETURN := "return"

## Process-lifetime unlock state (spec: unlocks persist within the
## session across hub -> station re-entry), so every cards/station
## instance adopts the same signs. When a SaveService is attached (see
## attach_save_service), unlocks additionally persist across restarts.
static var _session_unlocked: Array[bool] = [false, true, false, false]

## Optional durable profile. Null keeps the in-session-only behavior.
var save_service: SaveService

var lesson_number := 1
var slot_count := 3
var cards: Array = []
var focus_index := 0


static func reset_session_unlocks_for_tests() -> void:
	## Test-only fresh unlock state: lesson 1 unlocked, the rest locked.
	## Session statics only; an attached SaveService re-adopts its saved
	## unlocks on the next attach_save_service() call.
	_session_unlocked.assign([false, true, false, false])


func attach_save_service(service: SaveService) -> void:
	## Attach the durable profile. A profile genuinely backed by a valid
	## on-disk file supersedes the session statics exactly (saved lessons
	## only, FR-9), so a reset_profile() is not undone by re-attaching.
	## A fresh/missing/unwritable profile instead unions: session unlocks
	## are adopted into it and persisted, keeping the session unlock when
	## the save itself fails (NFR-1). From now on every unlock_lesson()
	## also saves through the service.
	save_service = service
	if save_service == null:
		return
	var durable := save_service.is_durable_profile()
	for number in range(1, ProgramLessons.lesson_count() + 1):
		if durable:
			_session_unlocked[number] = save_service.is_lesson_unlocked(number)
		elif save_service.is_lesson_unlocked(number):
			_session_unlocked[number] = true
		elif _session_unlocked[number]:
			save_service.unlock_lesson(number)


func setup_lesson(number: int, lesson: Dictionary) -> void:
	## Reset for a lesson: its sign number and slot count, every card
	## back to the WALK default, and focus on the first card slot. The
	## session unlock state is deliberately not reset here.
	lesson_number = int(lesson.get("number", number))
	slot_count = int(lesson.get("slot_count", 3))
	cards = []
	cards.resize(slot_count)
	cards.fill(ProgramExecutor.Card.WALK)
	focus_index = 0


func target_count() -> int:
	## Focus targets in fixed order: card slots, GO, lesson signs 1..3,
	## then RETURN.
	return slot_count + 1 + ProgramLessons.lesson_count() + 1


func target_at(index: int) -> Dictionary:
	## The focus target at a (wrapping) position in the fixed order.
	var wrapped := wrapi(index, 0, target_count())
	if wrapped < slot_count:
		return {"kind": TARGET_CARD, "index": wrapped}
	wrapped -= slot_count
	if wrapped == 0:
		return {"kind": TARGET_GO}
	wrapped -= 1
	if wrapped < ProgramLessons.lesson_count():
		return {"kind": TARGET_LESSON, "number": wrapped + 1}
	return {"kind": TARGET_RETURN}


func focused_target() -> Dictionary:
	return target_at(focus_index)


func move_focus(delta: int) -> Dictionary:
	## Move focus by delta targets, wrapping at both ends, and return
	## the newly focused target. There is no dead-end focus state.
	focus_index = wrapi(focus_index + delta, 0, target_count())
	return focused_target()


func card_at(index: int) -> int:
	## The card in a slot; an out-of-range slot reads as the WALK default.
	if index < 0 or index >= cards.size():
		return ProgramExecutor.Card.WALK
	return int(cards[index])


func set_card(index: int, card: int) -> bool:
	## Set a slot's card (wrapped into the cycle). Returns false when the
	## slot does not exist, leaving the row unchanged.
	if index < 0 or index >= cards.size():
		return false
	cards[index] = wrapi(card, 0, ProgramExecutor.CARD_NAMES.size())
	return true


func cycle_focused_card() -> bool:
	## Cycle the focused card WALK -> TURN LEFT -> TURN RIGHT -> JUMP,
	## wrapping. Returns false (and changes nothing) when focus is not
	## on a card slot.
	var target := focused_target()
	if str(target.get("kind", "")) != TARGET_CARD:
		return false
	var index := int(target["index"])
	cards[index] = ProgramExecutor.next_card(int(cards[index]))
	return true


func activate_focused() -> Dictionary:
	## Resolve a one-button press on the focused target into the action
	## the station should perform: cycle, go, switch lesson, a locked
	## lesson sign (wiggle only), or return to the hub.
	var target := focused_target()
	match str(target.get("kind", "")):
		TARGET_CARD:
			var index := int(target["index"])
			cycle_focused_card()
			return {"action": "cycle", "index": index, "card": int(cards[index])}
		TARGET_GO:
			return {"action": "go"}
		TARGET_LESSON:
			var number := int(target["number"])
			if is_unlocked(number):
				return {"action": "lesson", "number": number}
			return {"action": "locked_lesson", "number": number}
		_:
			return {"action": "return"}


func is_unlocked(number: int) -> bool:
	## Whether a lesson sign may be selected in this session. Lesson 1
	## starts unlocked; reaching an egg unlocks the next sign.
	if number < 1 or number > ProgramLessons.lesson_count():
		return false
	return _session_unlocked[number]


func unlock_lesson(number: int) -> bool:
	## Unlock one lesson sign for the session, and durably through the
	## attached SaveService when there is one. Returns false for a sign
	## number outside the handmade lessons.
	if number < 1 or number > ProgramLessons.lesson_count():
		return false
	_session_unlocked[number] = true
	if save_service != null:
		save_service.unlock_lesson(number)
	return true


func unlock_next() -> bool:
	## Unlock the lesson after the current one, when there is one.
	return unlock_lesson(lesson_number + 1)
