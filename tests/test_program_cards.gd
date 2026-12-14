extends GdToolsTest

## ProgramCards session unlocks (Phase R1, F2): unlocks live for the
## process lifetime, so a new cards instance (a hub -> station re-entry
## in the same app session) adopts them; only the test reset hook
## returns to the fresh state (lesson 1 unlocked, lessons 2-3 locked).


func test_unlocks_persist_across_cards_instances() -> void:
	ProgramCards.reset_session_unlocks_for_tests()
	var first := ProgramCards.new()
	first.setup_lesson(1, ProgramLessons.get_lesson(1))
	assert_true(first.is_unlocked(1), "lesson 1 must start unlocked")
	assert_false(first.is_unlocked(2), "lesson 2 must start locked")
	assert_true(first.unlock_lesson(2), "lesson 2 must unlock in-session")
	var second := ProgramCards.new()
	second.setup_lesson(1, ProgramLessons.get_lesson(1))
	assert_true(second.is_unlocked(2), "a new cards instance must adopt the session unlock state")
	assert_false(second.is_unlocked(3), "lesson 3 must stay locked until its egg")


func test_setup_lesson_does_not_reset_session_unlocks() -> void:
	ProgramCards.reset_session_unlocks_for_tests()
	var cards := ProgramCards.new()
	cards.setup_lesson(1, ProgramLessons.get_lesson(1))
	assert_true(cards.unlock_lesson(3), "lesson 3 must unlock in-session")
	cards.setup_lesson(2, ProgramLessons.get_lesson(2))
	assert_true(cards.is_unlocked(3), "setup_lesson must not clear session unlocks")
	assert_eq(cards.lesson_number, 2, "setup must still switch the active lesson")
	assert_eq(cards.card_at(0), ProgramExecutor.Card.WALK, "cards still reset to WALK")


func _cleanup_profile(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func test_unlocks_persist_across_simulated_restart_via_save_service() -> void:
	var path := "user://test_program_cards_restart.json"
	_cleanup_profile(path)
	ProgramCards.reset_session_unlocks_for_tests()
	var service := SaveService.new(path)
	var first := ProgramCards.new()
	first.setup_lesson(1, ProgramLessons.get_lesson(1))
	first.attach_save_service(service)
	assert_true(first.unlock_next(), "reaching the egg must unlock lesson 2")
	assert_true(service.is_lesson_unlocked(2), "the unlock must be saved durably")

	# Simulated restart: fresh process unlock statics, then a brand-new
	# SaveService and ProgramCards reading the same profile file.
	ProgramCards.reset_session_unlocks_for_tests()
	var restarted_service := SaveService.new(path)
	var second := ProgramCards.new()
	second.setup_lesson(1, ProgramLessons.get_lesson(1))
	assert_false(second.is_unlocked(2), "fresh statics must start locked before attach")
	second.attach_save_service(restarted_service)
	assert_true(second.is_unlocked(2), "saved unlock must survive the simulated restart")
	assert_false(second.is_unlocked(3), "lesson 3 was never unlocked")
	_cleanup_profile(path)


func test_attach_adopts_previously_saved_unlocks() -> void:
	var path := "user://test_program_cards_adopt.json"
	_cleanup_profile(path)
	var service := SaveService.new(path)
	assert_true(service.unlock_lesson(3), "save lesson 3 directly in the profile")
	ProgramCards.reset_session_unlocks_for_tests()
	var cards := ProgramCards.new()
	cards.attach_save_service(service)
	assert_true(cards.is_unlocked(3), "attach must adopt the saved lesson 3 unlock")
	_cleanup_profile(path)


func test_unwritable_save_service_keeps_in_session_unlock() -> void:
	ProgramCards.reset_session_unlocks_for_tests()
	var service := SaveService.new("user://test_program_cards_no_such_dir/profile.json")
	var cards := ProgramCards.new()
	cards.attach_save_service(service)
	assert_true(cards.unlock_lesson(2), "in-session unlock must succeed despite save failure")
	assert_true(cards.is_unlocked(2), "lesson 2 stays unlocked for the session")


func test_reset_hook_restores_fresh_unlock_state() -> void:
	var cards := ProgramCards.new()
	cards.setup_lesson(1, ProgramLessons.get_lesson(1))
	assert_true(cards.unlock_lesson(2), "lesson 2 must unlock for the reset check")
	ProgramCards.reset_session_unlocks_for_tests()
	assert_true(cards.is_unlocked(1), "lesson 1 stays unlocked after reset")
	assert_false(cards.is_unlocked(2), "the reset hook must re-lock lesson 2")
	assert_false(cards.is_unlocked(3), "the reset hook must re-lock lesson 3")
