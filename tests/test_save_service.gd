extends GdToolsTest

## SaveService persistence contract (FR-1, FR-8, NFR-1..NFR-3): every test
## uses its own temporary user:// path so the real player profile is never
## touched (NFR-2), and cleans that file up afterwards.


func _cleanup(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _write(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	assert_ne(file, null)
	file.store_string(text)
	file.close()


func _read_json(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	assert_ne(file, null)
	var json := JSON.new()
	assert_eq(json.parse(file.get_as_text()), OK)
	file.close()
	assert_true(json.data is Dictionary)
	return json.data


func test_missing_file_loads_fresh_profile() -> void:
	var path := "user://test_save_missing.json"
	_cleanup(path)
	var service := SaveService.new(path)
	assert_eq(service.baby_count(), 0)
	assert_eq(service.babies().size(), 0)
	assert_true(service.is_lesson_unlocked(1))
	assert_false(service.is_lesson_unlocked(2))
	assert_false(service.is_lesson_unlocked(3))
	_cleanup(path)


func test_round_trip_through_new_instance_same_path() -> void:
	var path := "user://test_save_round_trip.json"
	_cleanup(path)
	var service := SaveService.new(path)
	assert_true(service.add_baby("triceratops-base"))
	assert_true(service.add_baby("compsognathus-base"))
	assert_true(service.unlock_lesson(2))
	assert_true(service.unlock_lesson(3))

	var reloaded := SaveService.new(path)
	assert_eq(reloaded.baby_count(), 2)
	var babies := reloaded.babies()
	assert_eq(str(babies[0].get("species")), "triceratops-base")
	assert_eq(int(babies[0].get("nest_spot")), 0)
	assert_eq(str(babies[1].get("species")), "compsognathus-base")
	assert_eq(int(babies[1].get("nest_spot")), 1)
	assert_eq(reloaded.unlocked_lessons(), [1, 2, 3])
	_cleanup(path)


func test_written_file_carries_schema_version_1() -> void:
	var path := "user://test_save_schema_version.json"
	_cleanup(path)
	var service := SaveService.new(path)
	assert_true(service.add_baby("stegosaurus-base"))
	var data := _read_json(path)
	assert_eq(int(data.get("schema_version")), 1)
	assert_eq(int(data.get("schema_version")), SaveService.SCHEMA_VERSION)
	_cleanup(path)


func test_corrupt_json_loads_fresh_without_crashing() -> void:
	var path := "user://test_save_corrupt.json"
	_cleanup(path)
	_write(path, "{ this is not json")
	var service := SaveService.new(path)
	assert_eq(service.baby_count(), 0)
	assert_true(service.is_lesson_unlocked(1))
	_cleanup(path)


func test_truncated_json_loads_fresh_without_crashing() -> void:
	var path := "user://test_save_truncated.json"
	_cleanup(path)
	var service := SaveService.new(path)
	assert_true(service.add_baby("triceratops-base"))
	var file := FileAccess.open(path, FileAccess.READ)
	var full_text := file.get_as_text()
	file.close()
	_write(path, full_text.substr(0, full_text.length() / 2))
	var reloaded := SaveService.new(path)
	assert_eq(reloaded.baby_count(), 0)
	assert_true(reloaded.is_lesson_unlocked(1))
	_cleanup(path)


func test_newer_schema_version_loads_fresh() -> void:
	var path := "user://test_save_newer_schema.json"
	_cleanup(path)
	var payload := {
		"schema_version": SaveService.SCHEMA_VERSION + 1,
		"babies": [{"species": "triceratops-base", "nest_spot": 0}],
		"unlocked_lessons": [1, 2, 3],
	}
	_write(path, JSON.stringify(payload))
	var service := SaveService.new(path)
	assert_eq(service.baby_count(), 0)
	assert_false(service.is_lesson_unlocked(2))
	assert_true(service.is_lesson_unlocked(1))
	_cleanup(path)


func test_non_object_json_loads_fresh() -> void:
	var path := "user://test_save_non_object.json"
	_cleanup(path)
	_write(path, "[]")
	var service := SaveService.new(path)
	assert_eq(service.baby_count(), 0)
	assert_true(service.is_lesson_unlocked(1))
	_cleanup(path)


func test_reset_returns_to_fresh_profile() -> void:
	var path := "user://test_save_reset.json"
	_cleanup(path)
	var service := SaveService.new(path)
	assert_true(service.add_baby("triceratops-base"))
	assert_true(service.unlock_lesson(3))
	assert_true(service.reset_profile())
	assert_eq(service.baby_count(), 0)
	assert_false(service.is_lesson_unlocked(3))
	assert_true(service.is_lesson_unlocked(1))
	var reloaded := SaveService.new(path)
	assert_eq(reloaded.baby_count(), 0)
	assert_eq(reloaded.unlocked_lessons(), [1])
	_cleanup(path)


func test_sequential_spots_never_overlap() -> void:
	var path := "user://test_save_sequential_spots.json"
	_cleanup(path)
	var service := SaveService.new(path)
	assert_true(service.add_baby("triceratops-base"))
	assert_true(service.add_baby("compsognathus-base"))
	assert_true(service.add_baby("velociraptor-base"))
	var spots: Array[int] = []
	for baby in service.babies():
		spots.append(int(baby.get("nest_spot")))
	assert_eq(spots, [0, 1, 2])
	_cleanup(path)


func test_explicit_spot_and_taken_spot_rejection() -> void:
	var path := "user://test_save_explicit_spot.json"
	_cleanup(path)
	var service := SaveService.new(path)
	assert_true(service.add_baby("triceratops-base", 5))
	assert_false(service.add_baby("compsognathus-base", 5))
	assert_false(service.add_baby("compsognathus-base", 12))
	assert_eq(service.baby_count(), 1)
	# Next automatic spot fills the lowest free slot, not a taken one.
	assert_true(service.add_baby("compsognathus-base"))
	assert_eq(int(service.babies()[1].get("nest_spot")), 0)
	_cleanup(path)


func test_add_baby_rejects_empty_species() -> void:
	var path := "user://test_save_empty_species.json"
	_cleanup(path)
	var service := SaveService.new(path)
	assert_false(service.add_baby(""))
	assert_eq(service.baby_count(), 0)
	_cleanup(path)


func test_baby_cap_12_rejects_thirteenth() -> void:
	var path := "user://test_save_cap.json"
	_cleanup(path)
	var service := SaveService.new(path)
	for i in range(SaveService.MAX_BABIES):
		assert_true(service.add_baby("triceratops-base"))
	assert_eq(service.baby_count(), 12)
	assert_false(service.add_baby("triceratops-base"))
	assert_eq(service.baby_count(), 12)
	_cleanup(path)


func test_lesson_species_mapping_is_stored_as_asset_id() -> void:
	assert_eq(SaveService.species_for_lesson(1), "triceratops-base")
	assert_eq(SaveService.species_for_lesson(2), "compsognathus-base")
	assert_eq(SaveService.species_for_lesson(3), "stegosaurus-base")
	assert_eq(SaveService.species_for_lesson(0), "")
	assert_eq(SaveService.species_for_lesson(4), "")
	var path := "user://test_save_lesson_baby.json"
	_cleanup(path)
	var service := SaveService.new(path)
	assert_true(service.add_baby_for_lesson(2))
	assert_false(service.add_baby_for_lesson(9))
	assert_eq(str(service.babies()[0].get("species")), "compsognathus-base")
	_cleanup(path)


func test_malformed_entries_are_sanitized_on_load() -> void:
	var path := "user://test_save_sanitize.json"
	_cleanup(path)
	var payload := {
		"schema_version": 1,
		"babies":
		[
			{"species": "triceratops-base", "nest_spot": 3},
			42,
			{"species": "", "nest_spot": 4},
			{"species": "compsognathus-base", "nest_spot": 3},
			{"species": "stegosaurus-base", "nest_spot": "nope"},
			{"species": "velociraptor-base", "nest_spot": 99},
			{"nest_spot": 1},
		],
		"unlocked_lessons": [2, "x", 2, 99, 3.0],
	}
	_write(path, JSON.stringify(payload))
	var service := SaveService.new(path)
	assert_eq(service.baby_count(), 1)
	assert_eq(str(service.babies()[0].get("species")), "triceratops-base")
	assert_eq(int(service.babies()[0].get("nest_spot")), 3)
	# Lesson 1 is restored by sanitization; duplicates/invalid dropped.
	assert_eq(service.unlocked_lessons(), [1, 2, 3])
	_cleanup(path)


func test_unwritable_path_reports_failure_without_crashing() -> void:
	var path := "user://test_save_no_such_dir/profile.json"
	var service := SaveService.new(path)
	assert_eq(service.baby_count(), 0)
	assert_false(service.save_profile())
	assert_false(service.add_baby("triceratops-base"))
	assert_false(service.unlock_lesson(2))


func test_unlock_lesson_validates_and_is_idempotent() -> void:
	var path := "user://test_save_unlock_validation.json"
	_cleanup(path)
	var service := SaveService.new(path)
	assert_false(service.unlock_lesson(0))
	assert_false(service.unlock_lesson(4))
	assert_true(service.unlock_lesson(1))
	assert_true(service.unlock_lesson(2))
	assert_true(service.unlock_lesson(2))
	assert_eq(service.unlocked_lessons(), [1, 2])
	_cleanup(path)


func test_set_profile_path_reloads_from_new_file() -> void:
	var first_path := "user://test_save_set_path_first.json"
	var second_path := "user://test_save_set_path_second.json"
	_cleanup(first_path)
	_cleanup(second_path)
	var service := SaveService.new(first_path)
	assert_true(service.add_baby("triceratops-base"))
	service.set_profile_path(second_path)
	assert_eq(service.profile_path, second_path)
	assert_eq(service.baby_count(), 0)
	assert_true(service.unlock_lesson(2))
	var reloaded := SaveService.new(second_path)
	assert_eq(reloaded.unlocked_lessons(), [1, 2])
	_cleanup(first_path)
	_cleanup(second_path)


func test_non_integral_floats_are_dropped_on_load() -> void:
	var path := "user://test_save_non_integral_floats.json"
	_cleanup(path)
	var payload := {
		"schema_version": 1,
		"babies":
		[
			{"species": "triceratops-base", "nest_spot": 2.7},
			{"species": "compsognathus-base", "nest_spot": 3.0},
		],
		"unlocked_lessons": [1.5, 2.5, 3.0],
	}
	_write(path, JSON.stringify(payload))
	var service := SaveService.new(path)
	# nest_spot 2.7 is dropped (never truncated to 2); integral 3.0 stays.
	assert_eq(service.baby_count(), 1)
	if service.baby_count() == 1:
		assert_eq(str(service.babies()[0].get("species")), "compsognathus-base")
		assert_eq(int(service.babies()[0].get("nest_spot")), 3)
	# Lessons 1.5 and 2.5 are dropped (never truncated); 3.0 stays, and
	# lesson 1 is restored, so the profile still behaves fresh otherwise.
	assert_eq(service.unlocked_lessons(), [1, 3])
	_cleanup(path)


func test_non_integral_schema_version_loads_fresh() -> void:
	var path := "user://test_save_non_integral_schema.json"
	_cleanup(path)
	var payload := {
		"schema_version": 1.9,
		"babies": [{"species": "triceratops-base", "nest_spot": 0}],
		"unlocked_lessons": [1, 2, 3],
	}
	_write(path, JSON.stringify(payload))
	var service := SaveService.new(path)
	assert_eq(service.baby_count(), 0)
	assert_eq(service.unlocked_lessons(), [1])
	_cleanup(path)
