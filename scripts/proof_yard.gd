class_name ProofYard
extends Node3D

## Proof scene for the asset-risk spike: the full hand-authored Prehistoric
## Valley placements plus the T. rex at its measured real-metre scale (1.0),
## spawned through PlacementsLoader under the identity coordinate mapping.

const PLACEMENTS_PATH := "res://assets/polyfork/prehistoric-valley/placements.json"
const TREX_PATH := "res://assets/polyfork/tyrannosaurus-rex/tyrannosaurus-rex.glb"

var trex: Node3D
var loader: PlacementsLoader


func _ready() -> void:
	build_proof()


func build_proof() -> int:
	## Spawn all placements plus the T. rex. Idempotent: a second call spawns
	## nothing new and returns the same total (placements + T. rex).
	if trex != null:
		return loader.get_child_count() + 1
	loader = PlacementsLoader.new()
	add_child(loader)
	var spawned := loader.load_placements(PLACEMENTS_PATH)
	if spawned < 0:
		spawned = 0
	var trex_scene := load(TREX_PATH) as PackedScene
	trex = trex_scene.instantiate() as Node3D
	trex.name = "TRex"
	trex.position = Vector3.ZERO
	trex.scale = Vector3.ONE
	add_child(trex)
	return spawned + 1
