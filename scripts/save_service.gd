class_name SaveService
extends RefCounted

## Owns the player's persistent profile: hatched babies and unlocked lessons.
## Stored as versioned JSON at a user:// path so progress survives restarts
## (FR-1). A missing, corrupt, truncated, wrong-typed, or newer-schema file
## loads as a fresh profile instead of crashing (NFR-1), and every state
## change is saved immediately with no per-frame I/O (NFR-3).
##
## In-memory API (used by ProgramCards now, nest/spawn code in Phase 2):
## - load_profile() / save_profile()
## - babies() / baby_count() / add_baby() / add_baby_for_lesson()
## - unlocked_lessons() / is_lesson_unlocked() / unlock_lesson()
## - reset_profile() : parent reset back to a fresh profile (FR-8)
## - is_durable_profile() : state is backed by a valid on-disk profile
## - profile_data() : the exact dictionary written to disk
## - species_for_lesson() (static): lesson number -> manifested species id

const SCHEMA_VERSION := 1
const DEFAULT_PROFILE_PATH := "user://dino_yard_profile.json"
const MAX_BABIES := 12
const LESSON_COUNT := 3
# Lesson number -> Polyfork asset_id manifested in assets/polyfork/. The
# stored baby species is this asset_id, so the save file round-trips through
# the asset manifests without a translation table at spawn time.
const LESSON_SPECIES: Dictionary = {
	1: "triceratops-base",
	2: "compsognathus-base",
	3: "stegosaurus-base",
}

var profile_path: String

var _babies: Array[Dictionary] = []
var _unlocked_lessons: Array[int] = [1]
var _loaded_from_disk := false


func _init(path: String = DEFAULT_PROFILE_PATH) -> void:
	profile_path = path
	load_profile()


static func species_for_lesson(lesson_number: int) -> String:
	## Manifested species asset_id rewarded by a lesson, or "" if unmapped.
	return str(LESSON_SPECIES.get(lesson_number, ""))


static func species_by_lesson() -> Dictionary:
	## Copy of the full lesson -> species asset_id mapping.
	return LESSON_SPECIES.duplicate()


func set_profile_path(path: String) -> void:
	## Point this service at a different file and load it. Tests pass a
	## temporary path so the real player profile is never touched (NFR-2).
	profile_path = path
	load_profile()


func load_profile() -> void:
	## (Re)load state from profile_path. Any unreadable or unexpected content
	## falls back to a fresh profile: empty babies, lesson 1 unlocked.
	if not FileAccess.file_exists(profile_path):
		_set_fresh()
		return
	var file := FileAccess.open(profile_path, FileAccess.READ)
	if file == null:
		push_warning("SaveService: could not open profile %s; starting fresh" % profile_path)
		_set_fresh()
		return
	var text := file.get_as_text()
	file.close()
	var json := JSON.new()
	if json.parse(text) != OK or not (json.data is Dictionary):
		push_warning("SaveService: corrupt profile %s; starting fresh" % profile_path)
		_set_fresh()
		return
	var data: Dictionary = json.data
	var version_value = data.get("schema_version")
	if not _is_json_int(version_value) or int(version_value) != SCHEMA_VERSION:
		push_warning("SaveService: unsupported profile schema in %s; starting fresh" % profile_path)
		_set_fresh()
		return
	_babies = _sanitize_babies(data.get("babies"))
	_unlocked_lessons = _sanitize_unlocked_lessons(data.get("unlocked_lessons"))
	_loaded_from_disk = true


func save_profile() -> bool:
	## Write the current state to profile_path. Returns false (with a warning,
	## never a crash) when the file cannot be written.
	var file := FileAccess.open(profile_path, FileAccess.WRITE)
	if file == null:
		push_warning("SaveService: could not write profile %s" % profile_path)
		return false
	file.store_string(JSON.stringify(profile_data(), "\t"))
	var write_error := file.get_error()
	file.close()
	if write_error != OK:
		push_warning("SaveService: failed writing profile %s" % profile_path)
		return false
	_loaded_from_disk = true
	return true


func is_durable_profile() -> bool:
	## Whether this service holds state backed by a valid on-disk profile
	## (parsed from disk in load_profile() or written by a successful
	## save_profile()), as opposed to a fresh fallback in _set_fresh() for
	## a missing, corrupt, or unwritable file. ProgramCards uses this to
	## supersede session statics exactly for durable profiles (FR-9).
	return _loaded_from_disk


func profile_data() -> Dictionary:
	## The exact shape persisted on disk:
	## {"schema_version": 1, "babies": [{"species":..,"nest_spot":..}],
	##  "unlocked_lessons": [int, ..]}
	var babies_copy: Array = []
	for baby in _babies:
		babies_copy.append(baby.duplicate())
	var unlocked_copy: Array[int] = []
	unlocked_copy.assign(_unlocked_lessons)
	return {
		"schema_version": SCHEMA_VERSION,
		"babies": babies_copy,
		"unlocked_lessons": unlocked_copy,
	}


func babies() -> Array[Dictionary]:
	## Copy of the saved babies, oldest first.
	var copy: Array[Dictionary] = []
	for baby in _babies:
		copy.append(baby.duplicate())
	return copy


func baby_count() -> int:
	return _babies.size()


func add_baby(species: String, nest_spot: int = -1) -> bool:
	## Record a hatched baby and save. With nest_spot -1 the next free
	## sequential spot is assigned. Returns false without saving when the
	## species is empty, the 12-baby cap is reached, or the spot is taken.
	if species.is_empty() or _babies.size() >= MAX_BABIES:
		return false
	var spot := nest_spot
	if spot < 0:
		spot = _next_free_spot()
		if spot < 0:
			return false
	elif spot >= MAX_BABIES or _spot_taken(spot):
		return false
	_babies.append({"species": species, "nest_spot": spot})
	return save_profile()


func add_baby_for_lesson(lesson_number: int) -> bool:
	## Hatch the species mapped to a lesson (see species_for_lesson()).
	if species_for_lesson(lesson_number).is_empty():
		return false
	return add_baby(species_for_lesson(lesson_number))


func unlocked_lessons() -> Array[int]:
	## Copy of the durable unlocked lesson numbers, ascending.
	var copy: Array[int] = []
	copy.assign(_unlocked_lessons)
	return copy


func is_lesson_unlocked(lesson_number: int) -> bool:
	return _unlocked_lessons.has(lesson_number)


func unlock_lesson(lesson_number: int) -> bool:
	## Durably unlock a lesson and save. Returns false for unmapped lessons.
	if not LESSON_SPECIES.has(lesson_number):
		return false
	if _unlocked_lessons.has(lesson_number):
		return true
	_unlocked_lessons.append(lesson_number)
	_unlocked_lessons.sort()
	return save_profile()


func reset_profile() -> bool:
	## Parent reset (FR-8): clear babies and unlocks back to a fresh profile
	## (lesson 1 unlocked, no babies) and persist that state.
	_set_fresh()
	return save_profile()


func _set_fresh() -> void:
	_babies = []
	_unlocked_lessons = [1]
	_loaded_from_disk = false


func _next_free_spot() -> int:
	for spot in range(MAX_BABIES):
		if not _spot_taken(spot):
			return spot
	return -1


func _spot_taken(spot: int) -> bool:
	for baby in _babies:
		if int(baby.get("nest_spot", -1)) == spot:
			return true
	return false


func _is_json_int(value) -> bool:
	## JSON numbers arrive as int or float. Accept ints, and floats that
	## are finite, integral, and exactly representable (2^53 bound), so
	## values like 1.9 or 2.7 are rejected instead of truncated by int()
	## downstream; integral floats such as 3.0 and -1.0 stay accepted.
	if value is int:
		return true
	if not (value is float):
		return false
	var number := float(value)
	return is_finite(number) and number == floorf(number) and absf(number) <= 9007199254740991.0


func _sanitize_babies(value) -> Array[Dictionary]:
	## Keep only well-formed entries: non-empty string species, integer
	## nest_spot in range and unique, capped at MAX_BABIES. Malformed
	## entries are dropped, never fatal.
	var clean: Array[Dictionary] = []
	if not (value is Array):
		return clean
	for entry_value in value:
		if clean.size() >= MAX_BABIES:
			break
		if not (entry_value is Dictionary):
			continue
		var entry: Dictionary = entry_value
		var species_value = entry.get("species")
		var spot_value = entry.get("nest_spot")
		if not (species_value is String) or (species_value as String).is_empty():
			continue
		if not _is_json_int(spot_value):
			continue
		var spot := int(spot_value)
		if spot < 0 or spot >= MAX_BABIES or _babies_contains_spot(clean, spot):
			continue
		clean.append({"species": species_value, "nest_spot": spot})
	return clean


func _babies_contains_spot(entries: Array[Dictionary], spot: int) -> bool:
	for entry in entries:
		if int(entry.get("nest_spot", -1)) == spot:
			return true
	return false


func _sanitize_unlocked_lessons(value) -> Array[int]:
	## Keep only mapped lesson numbers, de-duplicated and sorted. Lesson 1 is
	## always present so a sanitized profile is never fully locked.
	var clean: Array[int] = []
	if value is Array:
		for entry_value in value:
			if not _is_json_int(entry_value):
				continue
			var lesson_number := int(entry_value)
			if LESSON_SPECIES.has(lesson_number) and not clean.has(lesson_number):
				clean.append(lesson_number)
	if not clean.has(1):
		clean.append(1)
	clean.sort()
	return clean
