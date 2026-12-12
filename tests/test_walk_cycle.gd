extends GdToolsTest

## Walk-cycle decision (Phase 1 probe: usable `Walk` clip, 1.9 s, 24 tracks,
## GLB loop_mode 0) implemented in ProofYard: build_proof ends with the T. rex
## Walk clip looping, and set_walk_playing starts/stops it safely.

const PROOF_SCENE_PATH := "res://scenes/proof_yard.tscn"


func test_build_proof_plays_looping_walk_clip() -> void:
	var proof := _build_proof()
	if proof == null:
		return
	assert_not_null(proof.walk_player, "build_proof must find the T. rex AnimationPlayer")
	if proof.walk_player == null:
		proof.free()
		return
	assert_true(proof.walk_player.is_playing(), "build_proof must end with the walk playing")
	assert_eq(
		proof.walk_player.get_current_animation(),
		ProofYard.WALK_CLIP,
		"current animation must be the Walk clip"
	)
	assert_true(
		proof.walk_player.has_animation(ProofYard.WALK_CLIP), "walk player must carry the Walk clip"
	)
	if proof.walk_player.has_animation(ProofYard.WALK_CLIP):
		var walk := proof.walk_player.get_animation(ProofYard.WALK_CLIP)
		assert_true(
			walk.loop_mode != Animation.LOOP_NONE,
			"Walk clip must loop (GLB imports it with loop_mode 0)"
		)
		assert_eq(walk.loop_mode, Animation.LOOP_LINEAR, "Walk clip must be given linear looping")
	proof.free()


func test_set_walk_playing_stops_and_resumes() -> void:
	var proof := _build_proof()
	if proof == null:
		return
	assert_not_null(proof.walk_player, "build_proof must find the T. rex AnimationPlayer")
	if proof.walk_player == null:
		proof.free()
		return
	proof.set_walk_playing(false)
	assert_false(proof.walk_player.is_playing(), "set_walk_playing(false) must stop the walk")
	proof.set_walk_playing(true)
	assert_true(proof.walk_player.is_playing(), "set_walk_playing(true) must resume the walk")
	assert_eq(
		proof.walk_player.get_current_animation(),
		ProofYard.WALK_CLIP,
		"resumed animation must be the Walk clip"
	)
	proof.free()


func test_set_walk_playing_without_player_or_clip_is_no_op() -> void:
	var bare := ProofYard.new()
	assert_true(bare.walk_player == null, "a fresh ProofYard has no walk player")
	bare.set_walk_playing(true)
	bare.set_walk_playing(false)
	assert_true(bare.walk_player == null, "set_walk_playing without a player must be a no-op")
	bare.walk_player = AnimationPlayer.new()
	bare.set_walk_playing(true)
	assert_false(
		bare.walk_player.is_playing(), "a player without the Walk clip must not start playing"
	)
	bare.set_walk_playing(false)
	assert_false(bare.walk_player.is_playing(), "stopping a clipless player must be a no-op")
	bare.walk_player.free()
	bare.free()


func _build_proof() -> ProofYard:
	var packed_scene := load(PROOF_SCENE_PATH) as PackedScene
	assert_not_null(packed_scene, "proof yard scene must load: %s" % PROOF_SCENE_PATH)
	if packed_scene == null:
		return null
	var proof := packed_scene.instantiate() as ProofYard
	assert_not_null(proof, "proof yard scene must instantiate as ProofYard")
	if proof == null:
		return null
	proof.build_proof()
	return proof
