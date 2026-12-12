class_name ProofYard
extends Node3D

## Proof scene for the asset-risk spike: the full hand-authored Prehistoric
## Valley placements plus the T. rex at its measured real-metre scale (1.0),
## spawned through PlacementsLoader under the identity coordinate mapping.

const PLACEMENTS_PATH := "res://assets/polyfork/prehistoric-valley/placements.json"
const TREX_PATH := "res://assets/polyfork/tyrannosaurus-rex/tyrannosaurus-rex.glb"
const WALK_CLIP := "Walk"

var trex: Node3D
var loader: PlacementsLoader
var walk_player: AnimationPlayer
var placements_path := PLACEMENTS_PATH
var trex_path := TREX_PATH
var _placements_loaded := false


func _ready() -> void:
	build_proof()


func build_proof() -> int:
	## Spawn all placements plus the T. rex. Idempotent: a second call spawns
	## nothing new and returns the same total (placements + T. rex).
	if trex != null:
		return loader.get_child_count() + 1
	if loader == null:
		loader = PlacementsLoader.new()
		add_child(loader)
	var spawned := loader.get_child_count()
	if not _placements_loaded:
		spawned = loader.load_placements(placements_path)
		if spawned < 0:
			printerr(
				(
					"ProofYard: placements failed to load from '%s'; proof yard not built"
					% placements_path
				)
			)
			return -1
		_placements_loaded = true
	if not FileAccess.file_exists(trex_path):
		printerr("ProofYard: T. rex scene file not found: '%s'" % trex_path)
		return -1
	var trex_scene := load(trex_path) as PackedScene
	if trex_scene == null:
		printerr("ProofYard: T. rex scene failed to load from '%s'" % trex_path)
		return -1
	trex = trex_scene.instantiate() as Node3D
	if trex == null:
		printerr("ProofYard: T. rex scene at '%s' did not instantiate a Node3D" % trex_path)
		return -1
	PlacementsLoader.apply_vertex_color_materials(trex)
	trex.name = "TRex"
	trex.position = Vector3.ZERO
	trex.scale = Vector3.ONE
	add_child(trex)
	_setup_walk_player()
	return spawned + 1


func set_walk_playing(playing: bool) -> void:
	## Play the T. rex Walk clip (looping, set up by build_proof) or stop it.
	## No-op safe before build_proof or when the clip is missing.
	if walk_player == null:
		return
	if playing:
		if walk_player.has_animation(WALK_CLIP):
			walk_player.play(WALK_CLIP)
	else:
		walk_player.stop()


func _setup_walk_player() -> void:
	## Find the T. rex AnimationPlayer, give its Walk clip looping playback,
	## and start the walk so the proof scene shows the walking T. rex.
	var players := trex.find_children("*", "AnimationPlayer", true, false)
	if players.is_empty():
		return
	walk_player = players[0] as AnimationPlayer
	_enable_walk_looping()
	set_walk_playing(true)


func _enable_walk_looping() -> void:
	# The imported Animation and AnimationLibrary resources are shared with
	# every instance of the GLB scene, so neither is mutated in place: the
	# library holding Walk is duplicated with a LOOP_LINEAR copy of the Walk
	# animation (other clips carried over by reference) and the copy is
	# swapped in on this player only.
	for library_name in walk_player.get_animation_library_list():
		var library := walk_player.get_animation_library(library_name)
		if not library.has_animation(WALK_CLIP):
			continue
		var looping_library := AnimationLibrary.new()
		for anim_name in library.get_animation_list():
			var animation := library.get_animation(anim_name)
			if anim_name == WALK_CLIP:
				var looping := animation.duplicate() as Animation
				looping.loop_mode = Animation.LOOP_LINEAR
				looping_library.add_animation(anim_name, looping)
			else:
				looping_library.add_animation(anim_name, animation)
		walk_player.remove_animation_library(library_name)
		walk_player.add_animation_library(library_name, looping_library)
		return
