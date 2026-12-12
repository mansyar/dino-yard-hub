class_name HubDecoration
extends Node3D

## Storybook dressing for the bounded yard hub: layered grass patches,
## sandy paths, inside-corner flora, a lush outside border, and distant
## hills, volcano, and clouds. Visual only: no colliders or gameplay
## effects. Built by Hub.build_hub(); build_decoration() is idempotent.
## Inside flora stays inside the fence but outside the playable clamp
## (plus margin), off the path, and clear of door lanes.

const GROUND_GROUP := "GroundPatches"
const PATHS_GROUP := "Paths"
const INSIDE_FLORA_GROUP := "InsideFlora"
const FENCE_SOFTENING_GROUP := "FenceSoftening"
const OUTSIDE_BORDER_GROUP := "OutsideBorder"
const HILLS_GROUP := "HillsAndSky"
const CLAMP_MARGIN := 1.2
const PATCH_Y := 0.02
const DIRT_Y := 0.035
const MAIN_PATH_Y := 0.055
const DOOR_ROW_PATH_Y := 0.085
const DOOR_PAD_Y := 0.1
const STEPPING_STONE_Y := 0.12
const SPAWN_POSITION := Vector3(0.0, 0.0, 4.0)
const BUSH_COLORS := [
	Color(0.30, 0.55, 0.26),
	Color(0.38, 0.62, 0.28),
	Color(0.50, 0.66, 0.30),
	Color(0.24, 0.48, 0.30),
]
const FLOWER_COLORS := [
	Color(0.95, 0.45, 0.62),
	Color(0.98, 0.75, 0.25),
	Color(0.97, 0.95, 0.90),
	Color(0.95, 0.55, 0.30),
]
const ROCK_COLORS := [Color(0.55, 0.53, 0.50), Color(0.62, 0.56, 0.46), Color(0.48, 0.48, 0.52)]
const BUNTING_COLORS := [
	Color(0.92, 0.40, 0.38),
	Color(0.98, 0.72, 0.28),
	Color(0.40, 0.72, 0.42),
	Color(0.35, 0.55, 0.90),
	Color(0.75, 0.50, 0.85),
]
const HILL_COLORS := [
	Color(0.48, 0.62, 0.42),
	Color(0.42, 0.60, 0.38),
	Color(0.38, 0.58, 0.34),
	Color(0.32, 0.52, 0.30),
	Color(0.36, 0.56, 0.32),
	Color(0.28, 0.48, 0.28),
]
const GRASS_PATCH_COLORS := [
	Color(0.36, 0.52, 0.28),
	Color(0.40, 0.56, 0.30),
	Color(0.33, 0.50, 0.29),
	Color(0.44, 0.59, 0.32),
	Color(0.38, 0.54, 0.26),
]
const SAND_COLORS := [
	Color(0.78, 0.64, 0.40),
	Color(0.84, 0.70, 0.46),
	Color(0.74, 0.60, 0.38),
]

var _materials: Dictionary = {}


func build_decoration() -> void:
	## Build every decoration layer once. A second call is a no-op.
	if get_child_count() > 0:
		return
	_build_ground_patches()
	_build_paths()
	_build_inside_flora()
	_build_fence_softening()
	_build_outside_border()
	_build_hills_and_sky()


static func ground_patch_specs() -> Array:
	## Many small irregular grass patches from a seeded generator (inside
	## the yard off the path corridors, the border, and toward the hills)
	## in subtle greens; each built patch adds two satellite discs.
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261213
	var specs: Array = []
	var placed := 0
	var attempts := 0
	while placed < 44 and attempts < 400:
		attempts += 1
		var pos := Vector3(rng.randf_range(-13.2, 13.2), PATCH_Y, rng.randf_range(-9.4, 9.4))
		if absf(pos.x) < 1.7 and pos.z > -7.6 and pos.z < 7.2:
			continue
		if pos.z > -7.9 and pos.z < -5.9 and absf(pos.x) < 9.8:
			continue
		specs.append(_patch_spec(rng, pos, 1.25))
		placed += 1
	placed = 0
	attempts = 0
	while placed < 42 and attempts < 400:
		attempts += 1
		var pos := Vector3(rng.randf_range(-23.0, 23.0), PATCH_Y, rng.randf_range(-19.0, 19.0))
		if Hub.within_half_extents(pos, Hub.FENCE_HALF_EXTENTS):
			continue
		specs.append(_patch_spec(rng, pos, 1.6))
		placed += 1
	for step in 14:
		var far_pos := Vector3(rng.randf_range(-30.0, 30.0), PATCH_Y, rng.randf_range(-30.0, -19.0))
		specs.append(_patch_spec(rng, far_pos, 2.3))
	return specs


static func _patch_spec(rng: RandomNumberGenerator, pos: Vector3, max_radius: float) -> Dictionary:
	var radius_x := rng.randf_range(0.55, max_radius)
	var radius_z := rng.randf_range(0.45, max_radius * 0.8)
	var color: Color = GRASS_PATCH_COLORS[rng.randi_range(0, GRASS_PATCH_COLORS.size() - 1)]
	return {
		"pos": pos,
		"scale": Vector2(radius_x, radius_z),
		"color": color,
		"yaw": rng.randf_range(-PI, PI)
	}


static func worn_dirt_specs() -> Array:
	## Worn sandy dirt around the spawn as tuples [pos, scale, color,
	## yaw]: wider than the path so it reads as trodden ground.
	return [
		[Vector3(0, DIRT_Y, 4.2), Vector2(2.1, 1.5), Color(0.62, 0.52, 0.36), 0.3],
		[Vector3(-1.7, DIRT_Y, 5.4), Vector2(1.4, 1.0), Color(0.66, 0.56, 0.4), -0.5],
		[Vector3(1.8, DIRT_Y, 3.2), Vector2(1.3, 0.95), Color(0.59, 0.49, 0.34), 0.9],
		[Vector3(0.4, DIRT_Y, 6.1), Vector2(1.5, 1.0), Color(0.64, 0.54, 0.38), 0.1],
	]


static func midground_accent_positions() -> Array[Vector3]:
	## Small tuft/pebble/flower spots through the mid-ground quadrants:
	## off the path, clear of the spawn and every door lane.
	var rng := RandomNumberGenerator.new()
	rng.seed = 777001
	var positions: Array[Vector3] = []
	var attempts := 0
	while positions.size() < 38 and attempts < 500:
		attempts += 1
		var pos := Vector3(rng.randf_range(-12.4, 12.4), 0.0, rng.randf_range(-4.4, 9.2))
		if absf(pos.x) < 2.1:
			continue
		if Vector2(pos.x - SPAWN_POSITION.x, pos.z - SPAWN_POSITION.z).length() < 2.4:
			continue
		positions.append(pos)
	return positions


static func inside_flora_positions() -> Array[Vector3]:
	## Low-flora spots inside the fence: corners and edge strips only,
	## every spot clear of the playable clamp, the main path, and the
	## door approach lanes (see is_extra_flora_position_clear).
	return [
		Vector3(-12.6, 0.0, 8.9),
		Vector3(-11.9, 0.0, 7.7),
		Vector3(12.6, 0.0, 8.9),
		Vector3(11.9, 0.0, 7.7),
		Vector3(-12.6, 0.0, -9.0),
		Vector3(-12.0, 0.0, -7.8),
		Vector3(12.6, 0.0, -9.0),
		Vector3(12.0, 0.0, -7.8),
		Vector3(-13.0, 0.0, 0.0),
		Vector3(-12.4, 0.0, 3.8),
		Vector3(-12.4, 0.0, -3.8),
		Vector3(13.0, 0.0, 0.0),
		Vector3(12.4, 0.0, 3.8),
		Vector3(12.4, 0.0, -3.8),
		Vector3(-8.5, 0.0, 9.2),
		Vector3(8.5, 0.0, 9.2),
		Vector3(-3.5, 0.0, 9.3),
		Vector3(3.5, 0.0, 9.3),
		Vector3(-12.8, 0.0, 5.9),
		Vector3(12.8, 0.0, -5.9),
		Vector3(-12.8, 0.0, -5.9),
		Vector3(12.8, 0.0, 5.9),
	]


static func outside_border_positions() -> Array[Vector3]:
	## Low border spots just outside the fence on all four sides: a
	## hedge-and-rock line that softens the fence rectangle and carries
	## the eye outward to the trees and hills.
	return [
		Vector3(-18.0, 0.0, -12.0),
		Vector3(-14.5, 0.0, -13.0),
		Vector3(-10.5, 0.0, -12.2),
		Vector3(-6.0, 0.0, -13.0),
		Vector3(-1.5, 0.0, -12.2),
		Vector3(3.0, 0.0, -13.0),
		Vector3(7.5, 0.0, -12.2),
		Vector3(12.0, 0.0, -13.0),
		Vector3(16.5, 0.0, -12.2),
		Vector3(-15.6, 0.0, -8.0),
		Vector3(-16.2, 0.0, -4.0),
		Vector3(-15.6, 0.0, 0.0),
		Vector3(-16.2, 0.0, 4.0),
		Vector3(-15.6, 0.0, 8.0),
		Vector3(15.6, 0.0, -8.0),
		Vector3(16.2, 0.0, -4.0),
		Vector3(15.6, 0.0, 0.0),
		Vector3(16.2, 0.0, 4.0),
		Vector3(15.6, 0.0, 8.0),
		Vector3(-12.0, 0.0, 12.0),
		Vector3(-7.0, 0.0, 12.6),
		Vector3(7.0, 0.0, 12.6),
		Vector3(12.0, 0.0, 12.0),
		Vector3(-17.0, 0.0, 12.0),
		Vector3(17.0, 0.0, 12.0),
		Vector3(17.8, 0.0, -1.5),
		Vector3(18.4, 0.0, 2.5),
		Vector3(17.8, 0.0, 6.0),
		Vector3(19.0, 0.0, 10.5),
		Vector3(-18.4, 0.0, 13.5),
		Vector3(-15.5, 0.0, 15.0),
		Vector3(15.5, 0.0, 15.0),
		Vector3(18.4, 0.0, 13.5),
		Vector3(-20.0, 0.0, 16.5),
		Vector3(20.0, 0.0, 16.5),
	]


static func tree_specs() -> Array:
	## Chunky border trees as tuples [pos, kind, scale, color, yaw],
	## filling far corners, side strips, and foreground corners.
	return [
		[Vector3(-21, 0, -17), "round", 1.25, Color(0.34, 0.6, 0.28), 0.0],
		[Vector3(-13, 0, -20), "pine", 1.0, Color(0.26, 0.52, 0.3), 0.0],
		[Vector3(19, 0, -17), "round", 1.2, Color(0.42, 0.64, 0.3), 0.0],
		[Vector3(12.5, 0, -20.5), "pine", 1.05, Color(0.3, 0.54, 0.28), 0.0],
		[Vector3(-22.5, 0, -8), "palm", 1.1, Color(0.36, 0.64, 0.3), 0.0],
		[Vector3(22.5, 0, -10), "palm", 1.0, Color(0.4, 0.62, 0.28), 0.0],
		[Vector3(-21.5, 0, 5), "round", 1.1, Color(0.38, 0.61, 0.29), 0.0],
		[Vector3(21.5, 0, 7), "pine", 1.1, Color(0.28, 0.51, 0.31), 0.0],
		[Vector3(-19, 0, 15), "pine", 1.0, Color(0.32, 0.55, 0.29), 0.0],
		[Vector3(19, 0, 15), "round", 1.05, Color(0.44, 0.63, 0.31), 0.0],
		[Vector3(-6, 0, -21), "round", 0.95, Color(0.36, 0.59, 0.27), 0.0],
		[Vector3(6.5, 0, -21.5), "round", 0.95, Color(0.39, 0.63, 0.29), 0.0],
		[Vector3(24.5, 0, 1), "round", 1.3, Color(0.36, 0.62, 0.28), 0.7],
		[Vector3(23.5, 0, -15), "pine", 1.05, Color(0.27, 0.53, 0.3), 1.9],
		[Vector3(-20.5, 0, 18.5), "round", 1.2, Color(0.4, 0.62, 0.29), 2.6],
		[Vector3(20.5, 0, 18.5), "palm", 1.15, Color(0.38, 0.64, 0.3), 1.2],
		[Vector3(-16.5, 0, 19.5), "pine", 1.0, Color(0.3, 0.54, 0.31), 0.4],
		[Vector3(16.5, 0, 19.5), "round", 1.1, Color(0.43, 0.63, 0.3), 2.1],
		[Vector3(25, 0, 12), "pine", 1.1, Color(0.29, 0.52, 0.29), 2.9],
	]


static func hill_specs() -> Array:
	## Valley-rim hills in three depth bands as tuples [pos, scale,
	## color index, band], ringing the horizon on back and sides.
	return [
		[Vector3(-30, 0, -44), Vector3(17, 6.5, 10), 0, 0],
		[Vector3(-6, 0, -50), Vector3(21, 7.5, 11), 1, 0],
		[Vector3(19, 0, -46), Vector3(16, 6, 10), 0, 0],
		[Vector3(38, 0, -26), Vector3(13, 5, 9), 1, 0],
		[Vector3(-38, 0, -24), Vector3(13, 5.5, 9), 0, 0],
		[Vector3(-24, 0, -38), Vector3(14, 5, 9), 2, 1],
		[Vector3(4, 0, -42), Vector3(15, 5.5, 10), 3, 1],
		[Vector3(28, 0, -38), Vector3(13, 4.8, 9), 2, 1],
		[Vector3(41, 0, 2), Vector3(14, 5, 10), 3, 1],
		[Vector3(-41, 0, 4), Vector3(14, 5, 10), 2, 1],
		[Vector3(-16, 0, -31), Vector3(10, 3.4, 7), 4, 2],
		[Vector3(9, 0, -33), Vector3(11, 3.8, 7.5), 5, 2],
		[Vector3(26, 0, -29), Vector3(9, 3.2, 6.5), 4, 2],
		[Vector3(-34, 0, -14), Vector3(10, 3.4, 7), 5, 2],
		[Vector3(34, 0, -12), Vector3(10, 3.2, 7), 4, 2],
	]


static func stepping_stone_positions() -> Array[Vector3]:
	## Flat stones ON the sandy path to each door: two per door on the
	## connector (never beside it), at irregular x offsets.
	var positions: Array[Vector3] = []
	var offsets := [0.42, -0.38, 0.3, -0.45, 0.38]
	for index in HubDoor.SIGN_WORDS.size():
		var door_position := HubDoor.door_position_for_index(index)
		positions.append(Vector3(door_position.x, STEPPING_STONE_Y, door_position.z + 0.85))
		var offset: float = offsets[index]
		positions.append(
			Vector3(door_position.x + offset, STEPPING_STONE_Y, door_position.z + 1.85)
		)
	return positions


static func door_pad_positions() -> Array[Vector3]:
	## Per-door sandy pads in front of each doorway, sized for the
	## doorway only, replacing the old single row-spanning plank.
	var positions: Array[Vector3] = []
	for index in HubDoor.SIGN_WORDS.size():
		var door_position := HubDoor.door_position_for_index(index)
		positions.append(Vector3(door_position.x, DOOR_PAD_Y, door_position.z + 1.35))
	return positions


static func main_path_slab_specs() -> Array:
	## Irregular overlapping sand discs forming the T path (spine plus
	## curved door crossbar), speckled lighter discs under each slab.
	var rng := RandomNumberGenerator.new()
	rng.seed = 424242
	var specs: Array = []
	for step in 13:
		var t := float(step) / 12.0
		var pos := Vector3(rng.randf_range(-0.12, 0.12), MAIN_PATH_Y, lerpf(6.9, -6.2, t))
		specs.append(_slab_spec(rng, pos, 1.05))
	for step in 15:
		var t := float(step) / 14.0
		var curve := sin(t * PI) * 0.35
		var pos := Vector3(
			lerpf(-9.4, 9.4, t), DOOR_ROW_PATH_Y, -6.85 + curve + rng.randf_range(-0.08, 0.08)
		)
		specs.append(_slab_spec(rng, pos, 1.15))
	return specs


static func _slab_spec(rng: RandomNumberGenerator, pos: Vector3, radius: float) -> Dictionary:
	var color: Color = SAND_COLORS[rng.randi_range(0, SAND_COLORS.size() - 1)]
	return {
		"pos": pos,
		"scale":
		Vector2(
			rng.randf_range(radius * 0.95, radius * 1.3),
			rng.randf_range(radius * 0.8, radius * 1.15)
		),
		"color": color,
		"yaw": rng.randf_range(-0.5, 0.5)
	}


static func volcano_position() -> Vector3:
	## Friendly volcano on the back-left horizon: smaller than round 1
	## and pulled in from the frame edge, fully inside the frame.
	return Vector3(-29.0, 0.0, -31.0)


static func cloud_positions() -> Array[Vector3]:
	## Low soft cloud puffs behind the hills: lower and smaller than
	## round 1, clear of the volcano crater, fully inside the frame.
	return [
		Vector3(5.0, 7.6, -48.0),
		Vector3(18.0, 7.2, -44.0),
		Vector3(29.0, 7.8, -36.0),
		Vector3(-33.0, 7.4, -28.0),
		Vector3(-8.0, 7.0, -50.0),
	]


static func is_extra_flora_position_clear(position: Vector3) -> bool:
	## True when an inside-fence flora spot stays clear of the clamp
	## (plus margin), the path corridor, and every door lane.
	if not Hub.within_half_extents(position, Hub.FENCE_HALF_EXTENTS):
		return false
	var clamp_half := HubTrex.YARD_HALF_EXTENTS
	var inside_clamp_margin := (
		absf(position.x) <= clamp_half.x + CLAMP_MARGIN
		and absf(position.z) <= clamp_half.y + CLAMP_MARGIN
	)
	if inside_clamp_margin:
		return false
	if absf(position.x) < 1.8 and position.z > HubDoor.DOOR_ROW_Z and position.z < 8.0:
		return false
	for door_position in HubDoor.all_door_positions():
		var in_lane_x := absf(position.x - door_position.x) < 1.8
		var in_lane_z := position.z > door_position.z and position.z < door_position.z + 3.4
		if in_lane_x and in_lane_z:
			return false
	return true


func _build_ground_patches() -> void:
	var group := _group(GROUND_GROUP)
	var specs := ground_patch_specs()
	for index in specs.size():
		var spec: Dictionary = specs[index]
		var patch_scale: Vector2 = spec["scale"]
		var color: Color = spec["color"]
		var yaw := float(spec["yaw"])
		var center: Vector3 = spec["pos"]
		var full := Vector3(patch_scale.x, 1.0, patch_scale.y)
		_disc(group, "Patch%d" % index, full, center, _mat(color), yaw)
		# Two offset satellites per patch break the oval into an
		# irregular mown cluster.
		var sat_a := center + Vector3(patch_scale.x * 0.62, 0.004, patch_scale.y * 0.3)
		var scale_a := Vector3(patch_scale.x * 0.55, 1.0, patch_scale.y * 0.6)
		_disc(group, "Patch%dSatA" % index, scale_a, sat_a, _mat(color.lightened(0.045)), yaw + 0.5)
		var sat_b := center + Vector3(-patch_scale.x * 0.55, 0.007, -patch_scale.y * 0.28)
		var scale_b := Vector3(patch_scale.x * 0.45, 1.0, patch_scale.y * 0.5)
		_disc(group, "Patch%dSatB" % index, scale_b, sat_b, _mat(color.darkened(0.045)), yaw - 0.4)
	for index in worn_dirt_specs().size():
		var dirt: Array = worn_dirt_specs()[index]
		var dirt_scale: Vector2 = dirt[1]
		var disc_scale := Vector3(dirt_scale.x, 1.0, dirt_scale.y)
		_disc(group, "Worn%d" % index, disc_scale, dirt[0], _mat(dirt[2]), float(dirt[3]))


func _build_paths() -> void:
	var group := _group(PATHS_GROUP)
	# Irregular overlapping slabs form the T, each speckled lighter so
	# the surface reads worn, not one hard rectangle.
	var slab_specs := main_path_slab_specs()
	for index in slab_specs.size():
		var spec: Dictionary = slab_specs[index]
		var slab_scale: Vector2 = spec["scale"]
		var slab_pos: Vector3 = spec["pos"]
		var slab_color: Color = spec["color"]
		var slab_yaw := float(spec["yaw"])
		var slab_full := Vector3(slab_scale.x, 1.0, slab_scale.y)
		_disc(group, "Slab%d" % index, slab_full, slab_pos, _mat(slab_color), slab_yaw)
		var speck_scale := Vector3(slab_scale.x * 0.5, 1.0, slab_scale.y * 0.45)
		var speck_pos := slab_pos + Vector3(slab_scale.x * 0.3, 0.006, slab_scale.y * 0.25)
		var speck_mat := _mat(slab_color.lightened(0.09))
		_disc(group, "Slab%dSpeckle" % index, speck_scale, speck_pos, speck_mat, slab_yaw + 0.4)
	# Legacy anchors sit under the slabs as worn sand, never alone.
	var anchor_mat := _mat(Color(0.74, 0.60, 0.38))
	var main_pos := Vector3(0.0, MAIN_PATH_Y - 0.012, -6.1)
	_disc(group, "MainPath", Vector3(1.35, 1.0, 1.15), main_pos, anchor_mat, 0.2)
	var row_pos := Vector3(0.0, DOOR_ROW_PATH_Y - 0.012, -6.7)
	var row_mat := _mat(Color(0.80, 0.66, 0.42))
	_disc(group, "DoorRowPath", Vector3(2.2, 1.0, 1.05), row_pos, row_mat, -0.15)
	# One sandy pad per door, only as wide as its doorway.
	var pad_mat := _mat(Color(0.82, 0.68, 0.44))
	for index in door_pad_positions().size():
		var pad_pos: Vector3 = door_pad_positions()[index]
		_disc(group, "Pad%d" % index, Vector3(1.55, 1, 1), pad_pos, pad_mat, float(index) * 0.35)
	var stone_mat := _mat(Color(0.68, 0.62, 0.52))
	for index in stepping_stone_positions().size():
		var stone_pos: Vector3 = stepping_stone_positions()[index]
		var radii := Vector3(0.5, 1, 0.38) if index % 2 == 0 else Vector3(0.44, 1, 0.35)
		_disc(group, "Stone%d" % index, radii, stone_pos, stone_mat, float(index) * 0.7)
	# Pebble edging along the main path so its border reads hand-laid.
	var pebble_scale := Vector3(0.22, 1.0, 0.17)
	for step in 9:
		var z := -5.5 + float(step) * 1.6
		var pebble_y := PATCH_Y + 0.01
		var left_mat := _mat(ROCK_COLORS[step % ROCK_COLORS.size()])
		var left_pos := Vector3(-1.45, pebble_y, z)
		_disc(group, "PebbleL%d" % step, pebble_scale, left_pos, left_mat, float(step) * 0.9)
		var right_index := (step + 1) % ROCK_COLORS.size()
		var right_mat := _mat(ROCK_COLORS[right_index])
		var right_pos := Vector3(1.45, pebble_y, z + 0.8)
		_disc(group, "PebbleR%d" % step, pebble_scale, right_pos, right_mat, float(step) * 1.3)


func _build_inside_flora() -> void:
	var group := _group(INSIDE_FLORA_GROUP)
	var positions := inside_flora_positions()
	for index in positions.size():
		_build_flora_spot(group, "Spot%d" % index, positions[index], index, 1.0)
	# Mid-ground accents densify the seeded lawn: tufts, pebbles, and
	# flower heads scattered through the quadrants off the path.
	var accents := midground_accent_positions()
	for index in accents.size():
		_build_flora_spot(group, "Accent%d" % index, accents[index], index + 7, 0.8)


func _build_fence_softening() -> void:
	var group := _group(FENCE_SOFTENING_GROUP)
	# Vine puffs on every third fence post (bush companions every sixth)
	# so the rectangle reads planted; bounds and rails untouched.
	var posts := Hub.fence_post_positions(Hub.FENCE_HALF_EXTENTS, Hub.FENCE_POST_SPACING)
	var vine_index := 0
	for post_index in posts.size():
		if post_index % 3 != 0:
			continue
		var post_position: Vector3 = posts[post_index]
		var outward := _outward_offset(post_position)
		_build_vine(group, "Vine%d" % vine_index, post_position + outward * 0.30, vine_index)
		if post_index % 6 == 0:
			_build_flora_spot(
				group,
				"FenceBush%d" % vine_index,
				post_position + outward * 0.85,
				vine_index + 3,
				1.1
			)
		vine_index += 1
	# Bunting swags strung between neighbouring door lintels.
	for pair in HubDoor.SIGN_WORDS.size() - 1:
		var start_x: float = HubDoor.door_position_for_index(pair).x + 1.2
		var end_x: float = HubDoor.door_position_for_index(pair + 1).x - 1.2
		_build_bunting_swag(group, "Swag%d" % pair, start_x, end_x, pair)


func _build_outside_border() -> void:
	var group := _group(OUTSIDE_BORDER_GROUP)
	var positions := outside_border_positions()
	for index in positions.size():
		_build_flora_spot(group, "Border%d" % index, positions[index], index + 2, 1.25)
	# Procedural chunky trees in the far corners and side strips.
	var specs := tree_specs()
	for index in specs.size():
		var spec: Array = specs[index]
		var tree_pos: Vector3 = spec[0]
		var tree_kind := str(spec[1])
		var tree_scale := float(spec[2])
		var tree_yaw := float(spec[4])
		_build_tree(group, "Tree%d" % index, tree_pos, tree_kind, tree_scale, spec[3], tree_yaw)
	# Egg nests tucked outside the walking area where the border is lush.
	_build_egg_nest(group, "NestA", Vector3(9.0, 0.0, 12.8))
	_build_egg_nest(group, "NestB", Vector3(-9.5, 0.0, -12.8))
	_build_egg_nest(group, "NestC", Vector3(16.8, 0.0, -4.5))


func _build_hills_and_sky() -> void:
	var group := _group(HILLS_GROUP)
	var specs := hill_specs()
	for index in specs.size():
		var spec: Array = specs[index]
		var hill_pos: Vector3 = spec[0]
		var hill_scale: Vector3 = spec[1]
		var hill_color: Color = HILL_COLORS[int(spec[2]) % HILL_COLORS.size()]
		var dome_pos := Vector3(hill_pos.x, -hill_scale.y * 0.35, hill_pos.z)
		_sphere(group, "Hill%d" % index, hill_scale, dome_pos, _mat(hill_color))
		# Near-band hills carry two toy trees on their front slope so
		# the layered silhouettes do not read as smooth blobs.
		if int(spec[3]) == 2:
			var kind_a := "pine" if index % 2 == 0 else "round"
			var pos_a := hill_pos + Vector3(-hill_scale.x * 0.3, 0, hill_scale.z * 0.45)
			_build_tree(group, "HillTree%dA" % index, pos_a, kind_a, 0.5, hill_color.darkened(0.18))
			var pos_b := hill_pos + Vector3(hill_scale.x * 0.32, 0, hill_scale.z * 0.5)
			var kind_b := "round" if index % 2 == 0 else "pine"
			_build_tree(
				group, "HillTree%dB" % index, pos_b, kind_b, 0.42, hill_color.lightened(0.06)
			)
	_build_volcano(group)
	var puff_positions := cloud_positions()
	for index in puff_positions.size():
		_build_cloud(group, "Cloud%d" % index, puff_positions[index], index)


func _build_volcano(group: Node3D) -> void:
	var base := volcano_position()
	var volcano := Node3D.new()
	volcano.name = "Volcano"
	volcano.position = base
	group.add_child(volcano)
	var rock := _mat(Color(0.56, 0.39, 0.33))
	var rock_light := _mat(Color(0.66, 0.47, 0.38))
	# Smaller cone: base skirt, two-tone body, torus crater rim over a
	# warm lava disc, three smoke puffs clear of the crater.
	var skirt_mat := _mat(Color(0.48, 0.56, 0.34))
	var skirt_scale := Vector3(5.2, 1.0, 4.6)
	_disc(volcano, "BaseSkirt", skirt_scale, Vector3(0, 0.06, 0), skirt_mat)
	_cone(volcano, "Cone", 1.7, 6.8, 5.6, Vector3(0.0, 2.8, 0.0), rock)
	_cone(volcano, "ConeBand", 2.0, 3.6, 1.8, Vector3(0.0, 4.55, 0.0), rock_light)
	var rim := MeshInstance3D.new()
	rim.name = "CraterRim"
	var rim_mesh := TorusMesh.new()
	rim_mesh.inner_radius = 1.05
	rim_mesh.outer_radius = 1.75
	rim_mesh.rings = 24
	rim_mesh.ring_segments = 10
	rim.mesh = rim_mesh
	rim.position = Vector3(0.0, 5.62, 0.0)
	rim.material_override = _mat(Color(0.44, 0.32, 0.28))
	volcano.add_child(rim)
	var lava_mat := _mat(Color(0.92, 0.52, 0.22))
	_disc(volcano, "Crater", Vector3(1.15, 1, 1.15), Vector3(0, 5.6, 0), lava_mat)
	var smoke := [
		[Vector3(0.5, 6.7, 0), Vector3(1.3, 0.75, 1.1)],
		[Vector3(1.6, 7.5, -0.3), Vector3(0.95, 0.6, 0.85)],
		[Vector3(2.5, 8.15, -0.5), Vector3(0.65, 0.45, 0.6)],
	]
	var smoke_names := ["SmokeA", "SmokeB", "SmokeC"]
	for puff in smoke.size():
		var puff_pos: Vector3 = smoke[puff][0]
		var puff_scale: Vector3 = smoke[puff][1]
		var puff_mat := _mat_unshaded(Color(0.96, 0.97, 0.99))
		_sphere(volcano, smoke_names[puff], puff_scale, puff_pos, puff_mat)


func _build_cloud(group: Node3D, cloud_name: String, pos: Vector3, index: int) -> void:
	var cloud := Node3D.new()
	cloud.name = cloud_name
	cloud.position = pos
	# Per-cloud scale/yaw vary the silhouette so no two clouds match.
	cloud.scale = Vector3.ONE * (0.72 + float(index % 3) * 0.07)
	cloud.rotation.y = float(index) * 0.45
	group.add_child(cloud)
	var shades := [Color(1.0, 1.0, 1.0), Color(0.93, 0.95, 1.0), Color(0.97, 0.98, 1.0)]
	var puffs := [
		[Vector3(0.0, 0.0, 0.0), Vector3(3.4, 1.05, 1.9)],
		[Vector3(-2.7, -0.25, 0.25), Vector3(2.2, 0.8, 1.5)],
		[Vector3(2.8, -0.15, -0.15), Vector3(2.4, 0.85, 1.6)],
		[Vector3(0.7, 0.65, 0.0), Vector3(2.0, 0.9, 1.4)],
		[Vector3(-1.2, -0.55, -0.2), Vector3(1.7, 0.65, 1.3)],
		[Vector3(1.8, -0.5, 0.2), Vector3(1.5, 0.6, 1.15)],
	]
	for puff_index in puffs.size():
		var puff_pos: Vector3 = puffs[puff_index][0]
		var puff_scale: Vector3 = puffs[puff_index][1]
		var shade: Color = shades[(index + puff_index) % shades.size()]
		_sphere(cloud, "Puff%d" % puff_index, puff_scale, puff_pos, _mat_unshaded(shade))


func _build_flora_spot(
	group: Node3D, spot_name: String, pos: Vector3, index: int, spot_scale: float
) -> void:
	# One deterministic planting per spot, cycling bush, tufts, flowers,
	# mushrooms, and rocks so repeated spots never read as a stamp.
	var spot := Node3D.new()
	spot.name = spot_name
	spot.position = pos
	spot.scale = Vector3.ONE * spot_scale
	group.add_child(spot)
	match index % 5:
		0:
			_build_bush(spot, index)
			_build_flower_clump(spot, index, Vector3(0.55, 0.0, 0.3))
		1:
			_build_grass_tuft(spot, index, Vector3.ZERO)
			_build_grass_tuft(spot, index + 1, Vector3(0.5, 0.0, -0.35))
			_build_rock(spot, index, Vector3(-0.55, 0.0, 0.35))
		2:
			_build_flower_clump(spot, index, Vector3.ZERO)
			_build_grass_tuft(spot, index, Vector3(0.6, 0.0, 0.35))
		3:
			_build_mushroom_pair(spot, index)
			_build_grass_tuft(spot, index + 2, Vector3(-0.5, 0.0, -0.3))
		_:
			_build_bush(spot, index + 1)
			_build_rock(spot, index, Vector3(0.6, 0.0, 0.45))


func _build_bush(parent: Node3D, index: int) -> void:
	var color: Color = BUSH_COLORS[index % BUSH_COLORS.size()]
	var bush := Node3D.new()
	bush.name = "Bush"
	parent.add_child(bush)
	# Three overlapping puffs at index-varied heights/scales so bushes
	# never repeat as one uniform half-buried ball.
	var lift := float(index % 3) * 0.07
	var puffs := [
		[Vector3(0, 0.4 + lift, 0), Vector3(0.66, 0.5, 0.62) * (1.0 + lift), _mat(color)],
		[Vector3(0.48, 0.28, 0.2), Vector3(0.44, 0.34, 0.42), _mat(color.lightened(0.1))],
		[Vector3(-0.3, 0.62 + lift, -0.15), Vector3(0.4, 0.32, 0.38), _mat(color.darkened(0.06))],
	]
	var puff_names := ["Canopy", "CanopySide", "CanopyTop"]
	for puff in puffs.size():
		var puff_pos: Vector3 = puffs[puff][0]
		var puff_scale: Vector3 = puffs[puff][1]
		_sphere(bush, puff_names[puff], puff_scale, puff_pos, puffs[puff][2])


func _build_grass_tuft(parent: Node3D, index: int, pos: Vector3) -> void:
	var color: Color = BUSH_COLORS[(index + 1) % BUSH_COLORS.size()].lightened(0.14)
	var tuft := Node3D.new()
	tuft.name = "Tuft"
	tuft.position = pos
	parent.add_child(tuft)
	# Five blades fanned at varied tilts/heights read as a tuft clump
	# rather than three matched spikes.
	var tilts := [-0.42, -0.18, 0.05, 0.24, 0.45]
	var heights := [0.42, 0.58, 0.5, 0.62, 0.44]
	for blade in 5:
		var blade_pos := Vector3(
			float(blade - 2) * 0.13, heights[blade] * 0.48, float((blade % 2) * 2 - 1) * 0.08
		)
		var cone := _cone(
			tuft, "Blade%d" % blade, 0.01, 0.1, heights[blade], blade_pos, _mat(color)
		)
		cone.rotation.z = tilts[blade]


func _build_flower_clump(parent: Node3D, index: int, pos: Vector3) -> void:
	var clump := Node3D.new()
	clump.name = "Flowers"
	clump.position = pos
	parent.add_child(clump)
	var offsets := [
		Vector3.ZERO,
		Vector3(0.3, 0.0, 0.18),
		Vector3(-0.28, 0.0, 0.22),
		Vector3(0.18, 0.0, -0.26),
		Vector3(-0.2, 0.0, -0.18),
	]
	var stem_mat := _mat(Color(0.30, 0.52, 0.26))
	var centre_mat := _mat(Color(0.98, 0.92, 0.72))
	for flower in 5:
		var flower_pos: Vector3 = offsets[flower]
		var color: Color = FLOWER_COLORS[(index + flower) % FLOWER_COLORS.size()]
		var stem_pos := flower_pos + Vector3(0, 0.17, 0)
		_cylinder(clump, "Stem%d" % flower, 0.025, 0.025, 0.34, stem_pos, stem_mat)
		# Flat disc head with a pale centre so flowers read at distance.
		var head_pos := flower_pos + Vector3(0, 0.37, 0)
		var head_scale := Vector3(0.16, 1, 0.16)
		_disc(clump, "Head%d" % flower, head_scale, head_pos, _mat(color), float(flower) * 0.6)
		var centre_pos := flower_pos + Vector3(0, 0.4, 0)
		_sphere(clump, "Centre%d" % flower, Vector3(0.07, 0.06, 0.07), centre_pos, centre_mat)


func _build_mushroom_pair(parent: Node3D, index: int) -> void:
	var pair := Node3D.new()
	pair.name = "Mushrooms"
	parent.add_child(pair)
	var cap_color := Color(0.85, 0.45, 0.30) if index % 2 == 0 else Color(0.88, 0.62, 0.30)
	_build_mushroom(pair, "MushroomA", Vector3.ZERO, 1.0, cap_color)
	_build_mushroom(pair, "MushroomB", Vector3(0.38, 0.0, 0.2), 0.65, cap_color.lightened(0.1))


func _build_mushroom(
	parent: Node3D, mushroom_name: String, pos: Vector3, mushroom_scale: float, cap_color: Color
) -> void:
	var mushroom := Node3D.new()
	mushroom.name = mushroom_name
	mushroom.position = pos
	mushroom.scale = Vector3.ONE * mushroom_scale
	parent.add_child(mushroom)
	var stem_mat := _mat(Color(0.95, 0.90, 0.78))
	_cylinder(mushroom, "Stem", 0.07, 0.09, 0.26, Vector3(0.0, 0.13, 0.0), stem_mat)
	_sphere(mushroom, "Cap", Vector3(0.24, 0.15, 0.24), Vector3(0.0, 0.30, 0.0), _mat(cap_color))


func _build_rock(parent: Node3D, index: int, pos: Vector3) -> void:
	var color: Color = ROCK_COLORS[index % ROCK_COLORS.size()]
	_sphere(parent, "Rock", Vector3(0.34, 0.22, 0.28), pos + Vector3(0.0, 0.10, 0.0), _mat(color))


func _build_vine(parent: Node3D, vine_name: String, pos: Vector3, index: int) -> void:
	var vine := Node3D.new()
	vine.name = vine_name
	vine.position = pos
	parent.add_child(vine)
	var color: Color = BUSH_COLORS[index % BUSH_COLORS.size()]
	var leaf_scale := Vector3(0.20, 0.16, 0.20)
	for step in 3:
		var leaf_pos := Vector3(0.0, 0.35 + float(step) * 0.32, 0.0)
		_sphere(vine, "Leaf%d" % step, leaf_scale, leaf_pos, _mat(color))
	var flower_color: Color = FLOWER_COLORS[index % FLOWER_COLORS.size()]
	_sphere(vine, "Bloom", Vector3(0.10, 0.09, 0.10), Vector3(0.12, 0.72, 0.10), _mat(flower_color))


func _build_bunting_swag(
	parent: Node3D, swag_name: String, start_x: float, end_x: float, color_offset: int
) -> void:
	# Colourful triangle flags on a sagging string between two door
	# lintels, hung below the sign boards so the words stay clear.
	var swag := Node3D.new()
	swag.name = swag_name
	parent.add_child(swag)
	var string_mat := _mat(Color(0.45, 0.34, 0.22))
	var samples: Array[Vector3] = []
	for step in 7:
		var t := float(step) / 6.0
		var x := lerpf(start_x, end_x, t)
		var y := 3.18 - sin(t * PI) * 0.30
		samples.append(Vector3(x, y, -7.55))
	for step in samples.size() - 1:
		var from_pos := samples[step]
		var to_pos := samples[step + 1]
		var midpoint := (from_pos + to_pos) * 0.5
		var segment_length := from_pos.distance_to(to_pos)
		var segment := _box(
			swag,
			"String%d" % step,
			Vector3(segment_length + 0.04, 0.035, 0.035),
			midpoint,
			string_mat
		)
		segment.rotation.z = atan2(to_pos.y - from_pos.y, to_pos.x - from_pos.x)
	# Fewer, larger flags (3 per swag) so the bunting reads as one
	# chunky streamer row instead of small repeated teeth.
	for flag in 3:
		var t := (float(flag) + 0.5) / 3.0
		var x := lerpf(start_x, end_x, t)
		var y := 3.18 - sin(t * PI) * 0.30
		var color: Color = BUNTING_COLORS[(flag + color_offset) % BUNTING_COLORS.size()]
		_cone(swag, "Flag%d" % flag, 0.3, 0.02, 0.55, Vector3(x, y - 0.28, -7.55), _mat(color))


func _build_tree(
	parent: Node3D,
	tree_name: String,
	pos: Vector3,
	kind: String,
	tree_scale: float,
	canopy_color: Color,
	yaw: float = 0.0
) -> void:
	var tree := Node3D.new()
	tree.name = tree_name
	tree.position = pos
	tree.scale = Vector3.ONE * tree_scale
	tree.rotation.y = yaw
	parent.add_child(tree)
	var trunk_mat := _mat(Color(0.45, 0.32, 0.20))
	var canopy_mat := _mat(canopy_color)
	# Optional yaw from the spec rotates the crown so repeated trees
	# never present the same silhouette.
	match kind:
		"round":
			_cylinder(tree, "Trunk", 0.26, 0.42, 1.9, Vector3(0.0, 0.95, 0.0), trunk_mat)
			# Root flare grounds the trunk instead of a thin pole.
			_cone(tree, "RootFlare", 0.55, 0.3, 0.5, Vector3(0.0, 0.25, 0.0), trunk_mat)
			_sphere(tree, "Canopy", Vector3(1.55, 1.3, 1.55), Vector3(0.0, 2.75, 0.0), canopy_mat)
			var side_mat := _mat(canopy_color.lightened(0.1))
			var side_pos := Vector3(1.05, 2.25, 0.35)
			_sphere(tree, "CanopySide", Vector3(1.05, 0.85, 1.05), side_pos, side_mat)
			var back_mat := _mat(canopy_color.darkened(0.08))
			var back_pos := Vector3(-0.95, 2.45, -0.3)
			_sphere(tree, "CanopyBack", Vector3(0.95, 0.8, 0.95), back_pos, back_mat)
		"pine":
			_cylinder(tree, "Trunk", 0.2, 0.32, 1.5, Vector3(0.0, 0.75, 0.0), trunk_mat)
			_cone(tree, "LayerLow", 0.15, 1.75, 2.4, Vector3(0.0, 2.3, 0.0), canopy_mat)
			var mid_mat := _mat(canopy_color.lightened(0.07))
			_cone(tree, "LayerMid", 0.12, 1.25, 2.0, Vector3(0.0, 3.8, 0.0), mid_mat)
			_cone(tree, "LayerTop", 0.08, 0.72, 1.6, Vector3(0.0, 5.15, 0.0), canopy_mat)
			_sphere(tree, "TopTuft", Vector3(0.5, 0.45, 0.5), Vector3(0.0, 5.9, 0.0), canopy_mat)
		_:
			_build_palm(tree, trunk_mat, canopy_mat)


func _build_palm(tree: Node3D, trunk_mat: Material, canopy_mat: Material) -> void:
	# Leaning segmented trunk with a flattened frond crown.
	var lean := 0.45
	for step in 3:
		var segment_y := 0.95 + float(step) * 1.8
		var segment_x := lean * float(step)
		var seg_pos := Vector3(segment_x, segment_y, 0.0)
		var segment := _cylinder(tree, "TrunkSeg%d" % step, 0.20, 0.26, 1.9, seg_pos, trunk_mat)
		segment.rotation.z = -0.24
	var crown_pos := Vector3(lean * 2.0 + 0.25, 5.6, 0.0)
	_sphere(tree, "Crown", Vector3(0.85, 0.5, 0.85), crown_pos, canopy_mat)
	# Six drooping fronds in two tiers (upper flatter, lower more droop).
	for leaf in 6:
		var tier := leaf / 3
		var leaf_angle := float(leaf % 3) * TAU / 3.0 + 0.4 + float(tier) * 0.55
		var reach := 1.55 if tier == 0 else 1.3
		var drop := 0.35 if tier == 0 else 0.85
		var leaf_pos := crown_pos + Vector3(cos(leaf_angle) * reach, -drop, sin(leaf_angle) * reach)
		var frond := _box(tree, "Frond%d" % leaf, Vector3(2.8, 0.12, 0.55), leaf_pos, canopy_mat)
		frond.rotation.y = -leaf_angle
		frond.rotation.z = -0.5 if tier == 0 else -0.85


func _build_egg_nest(parent: Node3D, nest_name: String, pos: Vector3) -> void:
	var nest := Node3D.new()
	nest.name = nest_name
	nest.position = pos
	parent.add_child(nest)
	# Twig rim leaning inward over a darker woven base; eggs nestle
	# smaller inside the rim so it reads built, not a flat disc.
	var base_mat := _mat(Color(0.48, 0.37, 0.23))
	_disc(nest, "NestBase", Vector3(0.95, 1, 0.85), Vector3(0, 0.05, 0), base_mat)
	var twig_mat := _mat(Color(0.58, 0.44, 0.27))
	var twig_light := _mat(Color(0.68, 0.53, 0.33))
	for twig in 8:
		var angle := float(twig) * TAU / 8.0
		var twig_pos := Vector3(cos(angle) * 0.52, 0.2, sin(angle) * 0.48)
		var twig_choice := twig_mat if twig % 2 == 0 else twig_light
		var twig_mesh := _cylinder(nest, "Twig%d" % twig, 0.045, 0.06, 0.55, twig_pos, twig_choice)
		twig_mesh.rotation.x = sin(angle) * 0.5
		twig_mesh.rotation.z = -cos(angle) * 0.5
	var egg_offsets := [
		Vector3(-0.28, 0.3, 0.08), Vector3(0.26, 0.3, -0.12), Vector3(0.0, 0.34, 0.3)
	]
	var egg_colors := [Color(0.96, 0.90, 0.76), Color(0.90, 0.82, 0.66), Color(0.94, 0.86, 0.70)]
	for egg in 3:
		var egg_pos: Vector3 = egg_offsets[egg]
		var egg_color: Color = egg_colors[egg]
		var egg_mesh := _sphere(
			nest, "Egg%d" % egg, Vector3(0.27, 0.36, 0.27), egg_pos, _mat(egg_color)
		)
		egg_mesh.rotation.z = 0.22 if egg == 0 else -0.18


func _outward_offset(post_position: Vector3) -> Vector3:
	# Unit step away from the yard centre for a fence-line position:
	# posts on a side step straight out, corner posts step diagonally.
	var offset := Vector3.ZERO
	if absf(absf(post_position.x) - Hub.FENCE_HALF_EXTENTS.x) < 0.01:
		offset.x = signf(post_position.x)
	if absf(absf(post_position.z) - Hub.FENCE_HALF_EXTENTS.y) < 0.01:
		offset.z = signf(post_position.z)
	return offset.normalized()


func _group(group_name: String) -> Node3D:
	var group := Node3D.new()
	group.name = group_name
	add_child(group)
	return group


func _mat(color: Color) -> StandardMaterial3D:
	var key := color.to_html()
	if _materials.has(key):
		return _materials[key] as StandardMaterial3D
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.9
	_materials[key] = material
	return material


func _mat_unshaded(color: Color) -> StandardMaterial3D:
	var key := "unshaded_" + color.to_html()
	if _materials.has(key):
		return _materials[key] as StandardMaterial3D
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.shading_mode = StandardMaterial3D.SHADING_MODE_UNSHADED
	_materials[key] = material
	return material


func _box(
	parent: Node3D, node_name: String, size: Vector3, pos: Vector3, material: Material
) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.position = pos
	parent.add_child(instance)
	return instance


func _disc(
	parent: Node3D,
	node_name: String,
	disc_scale: Vector3,
	pos: Vector3,
	material: Material,
	yaw: float = 0.0
) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 1.0
	mesh.bottom_radius = 1.0
	mesh.height = 0.05
	mesh.radial_segments = 24
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.position = pos
	instance.scale = disc_scale
	instance.rotation.y = yaw
	parent.add_child(instance)
	return instance


func _sphere(
	parent: Node3D, node_name: String, sphere_scale: Vector3, pos: Vector3, material: Material
) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	mesh.radial_segments = 14
	mesh.rings = 8
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.position = pos
	instance.scale = sphere_scale
	parent.add_child(instance)
	return instance


func _cone(
	parent: Node3D,
	node_name: String,
	top_radius: float,
	bottom_radius: float,
	height: float,
	pos: Vector3,
	material: Material
) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top_radius
	mesh.bottom_radius = bottom_radius
	mesh.height = height
	mesh.radial_segments = 14
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.position = pos
	parent.add_child(instance)
	return instance


func _cylinder(
	parent: Node3D,
	node_name: String,
	top_radius: float,
	bottom_radius: float,
	height: float,
	pos: Vector3,
	material: Material
) -> MeshInstance3D:
	return _cone(parent, node_name, top_radius, bottom_radius, height, pos, material)
