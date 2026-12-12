class_name HubDecoration
extends Node3D

## Storybook dressing for the bounded yard hub: layered grass patches and
## sandy paths on the ground, low chunky flora tucked into the inside
## corners and along the fence, a lush border of bushes, rocks, trees and
## egg nests outside the fence, and distant hills, a friendly volcano and
## soft cloud puffs so the wide ground plane reads as a valley rim rather
## than a bare sheet. Everything here is visual only: no colliders, no
## movement, bounds, input, or door-logic effects. Built by Hub.build_hub()
## as the Decoration child of the hub root; build_decoration() is
## idempotent, so a second call builds nothing new.
##
## Inside-yard flora positions come from explicit spec lists guarded by
## static helpers: every spot sits inside the fence but outside the
## playable clamp rectangle (expanded by a safety margin), off the main
## sandy path, and clear of every door approach lane, so decoration can
## never block or visually collide with T. rex walking routes, door
## approaches, or the interaction highlight. Flat ground patches and
## paths sit at stepped heights so layers never flicker against the
## ground plane or each other.

const GROUND_GROUP := "GroundPatches"
const PATHS_GROUP := "Paths"
const INSIDE_FLORA_GROUP := "InsideFlora"
const FENCE_SOFTENING_GROUP := "FenceSoftening"
const OUTSIDE_BORDER_GROUP := "OutsideBorder"
const HILLS_GROUP := "HillsAndSky"
const CLAMP_MARGIN := 1.2
const PATCH_Y := 0.02
const MAIN_PATH_Y := 0.055
const DOOR_ROW_PATH_Y := 0.085
const STEPPING_STONE_Y := 0.12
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
	Color(0.36, 0.56, 0.32),
	Color(0.30, 0.50, 0.30),
	Color(0.42, 0.60, 0.34),
	Color(0.33, 0.53, 0.36),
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
	## Flat grass patches: dictionaries with pos (centre), scale (x/z radii
	## of the flattened disc), color, and yaw. Inside-yard patches fill the
	## four quadrants and edges off the main path; outside-yard patches
	## carpet the border under the trees so the ground never reads flat.
	return [
		{
			"pos": Vector3(-7.0, PATCH_Y, -3.2),
			"scale": Vector2(3.6, 2.4),
			"color": Color(0.42, 0.60, 0.30),
			"yaw": 0.4
		},
		{
			"pos": Vector3(7.0, PATCH_Y, -3.2),
			"scale": Vector2(3.6, 2.4),
			"color": Color(0.50, 0.62, 0.32),
			"yaw": -0.3
		},
		{
			"pos": Vector3(-7.0, PATCH_Y, 3.6),
			"scale": Vector2(3.6, 2.4),
			"color": Color(0.50, 0.62, 0.32),
			"yaw": 0.25
		},
		{
			"pos": Vector3(7.0, PATCH_Y, 3.6),
			"scale": Vector2(3.6, 2.4),
			"color": Color(0.42, 0.60, 0.30),
			"yaw": -0.45
		},
		{
			"pos": Vector3(-12.2, PATCH_Y, 0.0),
			"scale": Vector2(1.8, 3.4),
			"color": Color(0.45, 0.61, 0.30),
			"yaw": 0.15
		},
		{
			"pos": Vector3(12.2, PATCH_Y, 0.0),
			"scale": Vector2(1.8, 3.4),
			"color": Color(0.45, 0.61, 0.30),
			"yaw": -0.15
		},
		{
			"pos": Vector3(-3.5, PATCH_Y, -4.6),
			"scale": Vector2(1.9, 1.2),
			"color": Color(0.56, 0.66, 0.34),
			"yaw": 0.7
		},
		{
			"pos": Vector3(3.8, PATCH_Y, 5.4),
			"scale": Vector2(2.0, 1.3),
			"color": Color(0.56, 0.66, 0.34),
			"yaw": -0.6
		},
		{
			"pos": Vector3(-12.4, PATCH_Y, -8.6),
			"scale": Vector2(1.8, 1.5),
			"color": Color(0.48, 0.62, 0.31),
			"yaw": 0.3
		},
		{
			"pos": Vector3(12.4, PATCH_Y, 8.6),
			"scale": Vector2(1.8, 1.5),
			"color": Color(0.48, 0.62, 0.31),
			"yaw": -0.3
		},
		{
			"pos": Vector3(-14.0, PATCH_Y, -16.0),
			"scale": Vector2(9.0, 5.0),
			"color": Color(0.40, 0.58, 0.31),
			"yaw": 0.2
		},
		{
			"pos": Vector3(2.0, PATCH_Y, -17.0),
			"scale": Vector2(10.0, 5.0),
			"color": Color(0.45, 0.61, 0.32),
			"yaw": -0.15
		},
		{
			"pos": Vector3(16.0, PATCH_Y, -15.0),
			"scale": Vector2(8.0, 5.0),
			"color": Color(0.40, 0.58, 0.31),
			"yaw": 0.35
		},
		{
			"pos": Vector3(-20.0, PATCH_Y, 0.0),
			"scale": Vector2(6.0, 10.0),
			"color": Color(0.43, 0.59, 0.31),
			"yaw": 0.1
		},
		{
			"pos": Vector3(20.0, PATCH_Y, -2.0),
			"scale": Vector2(6.0, 10.0),
			"color": Color(0.43, 0.59, 0.31),
			"yaw": -0.1
		},
		{
			"pos": Vector3(-14.0, PATCH_Y, 15.0),
			"scale": Vector2(8.0, 5.0),
			"color": Color(0.46, 0.60, 0.32),
			"yaw": 0.25
		},
		{
			"pos": Vector3(14.0, PATCH_Y, 15.0),
			"scale": Vector2(8.0, 5.0),
			"color": Color(0.46, 0.60, 0.32),
			"yaw": -0.25
		},
		{
			"pos": Vector3(0.0, PATCH_Y, 17.0),
			"scale": Vector2(9.0, 5.0),
			"color": Color(0.41, 0.58, 0.31),
			"yaw": 0.0
		},
	]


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
	]


static func tree_specs() -> Array:
	## Procedural chunky trees beyond the border hedge: dictionaries with
	## pos, kind (round / pine / palm), height scale, and canopy color.
	## They fill the far corners and side strips beyond the kept Valley
	## placements so no sightline ends on bare ground.
	return [
		{
			"pos": Vector3(-21.0, 0.0, -17.0),
			"kind": "round",
			"scale": 1.25,
			"color": Color(0.34, 0.60, 0.28)
		},
		{
			"pos": Vector3(-13.0, 0.0, -20.0),
			"kind": "pine",
			"scale": 1.15,
			"color": Color(0.26, 0.52, 0.30)
		},
		{
			"pos": Vector3(19.0, 0.0, -17.0),
			"kind": "round",
			"scale": 1.2,
			"color": Color(0.42, 0.64, 0.30)
		},
		{
			"pos": Vector3(12.5, 0.0, -20.5),
			"kind": "pine",
			"scale": 1.05,
			"color": Color(0.30, 0.54, 0.28)
		},
		{
			"pos": Vector3(-22.5, 0.0, -8.0),
			"kind": "palm",
			"scale": 1.1,
			"color": Color(0.36, 0.64, 0.30)
		},
		{
			"pos": Vector3(22.5, 0.0, -10.0),
			"kind": "palm",
			"scale": 1.0,
			"color": Color(0.40, 0.62, 0.28)
		},
		{
			"pos": Vector3(-21.5, 0.0, 5.0),
			"kind": "round",
			"scale": 1.1,
			"color": Color(0.38, 0.61, 0.29)
		},
		{
			"pos": Vector3(21.5, 0.0, 7.0),
			"kind": "pine",
			"scale": 1.1,
			"color": Color(0.28, 0.51, 0.31)
		},
		{
			"pos": Vector3(-19.0, 0.0, 15.0),
			"kind": "pine",
			"scale": 1.0,
			"color": Color(0.32, 0.55, 0.29)
		},
		{
			"pos": Vector3(19.0, 0.0, 15.0),
			"kind": "round",
			"scale": 1.05,
			"color": Color(0.44, 0.63, 0.31)
		},
		{
			"pos": Vector3(-6.0, 0.0, -21.0),
			"kind": "round",
			"scale": 0.95,
			"color": Color(0.36, 0.59, 0.27)
		},
		{
			"pos": Vector3(6.5, 0.0, -21.5),
			"kind": "palm",
			"scale": 0.9,
			"color": Color(0.39, 0.63, 0.29)
		},
	]


static func hill_specs() -> Array:
	## Distant valley-rim hills: dictionaries with pos and sphere scale
	## (flattened domes half-buried in the ground plane) plus a color
	## index into HILL_COLORS. The ring sits at the horizon all around
	## the back and sides so the ground-plane edge never shows.
	return [
		{"pos": Vector3(-30.0, 0.0, -40.0), "scale": Vector3(17.0, 6.5, 10.0), "color_index": 0},
		{"pos": Vector3(-6.0, 0.0, -46.0), "scale": Vector3(20.0, 7.5, 11.0), "color_index": 1},
		{"pos": Vector3(18.0, 0.0, -42.0), "scale": Vector3(16.0, 6.0, 10.0), "color_index": 2},
		{"pos": Vector3(37.0, 0.0, -24.0), "scale": Vector3(13.0, 5.0, 9.0), "color_index": 3},
		{"pos": Vector3(-37.0, 0.0, -22.0), "scale": Vector3(13.0, 5.5, 9.0), "color_index": 0},
		{"pos": Vector3(39.0, 0.0, 4.0), "scale": Vector3(14.0, 5.0, 10.0), "color_index": 1},
		{"pos": Vector3(-39.0, 0.0, 6.0), "scale": Vector3(14.0, 5.0, 10.0), "color_index": 2},
		{"pos": Vector3(31.0, 0.0, -38.0), "scale": Vector3(12.0, 5.0, 9.0), "color_index": 3},
	]


static func stepping_stone_positions() -> Array[Vector3]:
	## Flat stones from the door-row path up to each door step: two per
	## door, sitting just in front of the doorway along its approach.
	var positions: Array[Vector3] = []
	for index in HubDoor.SIGN_WORDS.size():
		var door_position := HubDoor.door_position_for_index(index)
		positions.append(Vector3(door_position.x, STEPPING_STONE_Y, door_position.z + 0.75))
		var offset := 0.35 if index % 2 == 0 else -0.35
		positions.append(
			Vector3(door_position.x + offset, STEPPING_STONE_Y, door_position.z + 1.65)
		)
	return positions


static func volcano_position() -> Vector3:
	## The friendly volcano cone on the back-left horizon, clear of the
	## tall kept Valley trees so its silhouette stays readable.
	return Vector3(-25.0, 0.0, -38.0)


static func cloud_positions() -> Array[Vector3]:
	## Low soft cloud puffs behind the hills and over the volcano: low
	## enough to stay inside the fixed camera frame, high enough to
	## read as drifting valley cloud rather than ground fog.
	return [
		Vector3(-6.0, 9.4, -48.0),
		Vector3(-4.0, 9.6, -50.0),
		Vector3(16.0, 8.9, -46.0),
		Vector3(28.0, 9.8, -38.0),
		Vector3(-34.0, 9.2, -30.0),
	]


static func is_extra_flora_position_clear(position: Vector3) -> bool:
	## True when a decorative flora spot inside the fence can never
	## fight the T. rex: inside the fence, outside the playable clamp
	## expanded by CLAMP_MARGIN, off the main sandy path corridor, and
	## clear of every door approach lane in front of the door row.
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
		_disc(
			group,
			"Patch%d" % index,
			Vector3(patch_scale.x, 1.0, patch_scale.y),
			spec["pos"],
			_mat(color),
			float(spec["yaw"])
		)


func _build_paths() -> void:
	var group := _group(PATHS_GROUP)
	var sand := _mat(Color(0.78, 0.64, 0.40))
	var sand_light := _mat(Color(0.84, 0.70, 0.46))
	_box(group, "MainPath", Vector3(2.4, 0.06, 14.5), Vector3(0.0, MAIN_PATH_Y, 0.75), sand)
	_box(
		group,
		"DoorRowPath",
		Vector3(19.5, 0.06, 2.1),
		Vector3(0.0, DOOR_ROW_PATH_Y, -6.85),
		sand_light
	)
	var stone_positions := stepping_stone_positions()
	for index in stone_positions.size():
		var stone_pos := stone_positions[index]
		var radii := Vector3(0.58, 1.0, 0.44) if index % 2 == 0 else Vector3(0.5, 1.0, 0.4)
		_disc(
			group,
			"Stone%d" % index,
			radii,
			stone_pos,
			_mat(Color(0.72, 0.66, 0.55)),
			float(index) * 0.7
		)
	# Pebble edging along the main path so its border reads hand-laid.
	for step in 9:
		var z := -5.5 + float(step) * 1.6
		_disc(
			group,
			"PebbleL%d" % step,
			Vector3(0.22, 1.0, 0.17),
			Vector3(-1.45, PATCH_Y + 0.01, z),
			_mat(ROCK_COLORS[step % ROCK_COLORS.size()]),
			float(step) * 0.9
		)
		_disc(
			group,
			"PebbleR%d" % step,
			Vector3(0.22, 1.0, 0.17),
			Vector3(1.45, PATCH_Y + 0.01, z + 0.8),
			_mat(ROCK_COLORS[(step + 1) % ROCK_COLORS.size()]),
			float(step) * 1.3
		)


func _build_inside_flora() -> void:
	var group := _group(INSIDE_FLORA_GROUP)
	var positions := inside_flora_positions()
	for index in positions.size():
		_build_flora_spot(group, "Spot%d" % index, positions[index], index, 1.0)


func _build_fence_softening() -> void:
	var group := _group(FENCE_SOFTENING_GROUP)
	# Leafy vine puffs climbing the outside of every fourth fence post,
	# with a flower head at the base, so the rectangle reads planted
	# rather than bare. Bounds and rails are untouched.
	var posts := Hub.fence_post_positions(Hub.FENCE_HALF_EXTENTS, Hub.FENCE_POST_SPACING)
	var vine_index := 0
	for post_index in posts.size():
		if post_index % 4 != 0:
			continue
		var post_position: Vector3 = posts[post_index]
		var outward := _outward_offset(post_position)
		_build_vine(group, "Vine%d" % vine_index, post_position + outward * 0.30, vine_index)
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
		var spec: Dictionary = specs[index]
		_build_tree(
			group,
			"Tree%d" % index,
			spec["pos"],
			str(spec["kind"]),
			float(spec["scale"]),
			spec["color"]
		)
	# Egg nests tucked outside the walking area where the border is lush.
	_build_egg_nest(group, "NestA", Vector3(9.0, 0.0, 12.8))
	_build_egg_nest(group, "NestB", Vector3(-9.5, 0.0, -12.8))
	_build_egg_nest(group, "NestC", Vector3(16.8, 0.0, -4.5))


func _build_hills_and_sky() -> void:
	var group := _group(HILLS_GROUP)
	var specs := hill_specs()
	for index in specs.size():
		var spec: Dictionary = specs[index]
		var color_index: int = spec["color_index"]
		var hill_color: Color = HILL_COLORS[color_index % HILL_COLORS.size()]
		var hill_scale: Vector3 = spec["scale"]
		var hill_pos: Vector3 = spec["pos"]
		_sphere(
			group,
			"Hill%d" % index,
			hill_scale,
			Vector3(hill_pos.x, -hill_scale.y * 0.35, hill_pos.z),
			_mat(hill_color)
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
	_cone(volcano, "Cone", 2.2, 9.0, 7.5, Vector3(0.0, 3.75, 0.0), rock)
	_cone(volcano, "ConeBand", 2.6, 4.6, 2.4, Vector3(0.0, 6.1, 0.0), rock_light)
	_disc(
		volcano,
		"Crater",
		Vector3(2.0, 1.0, 2.0),
		Vector3(0.0, 7.55, 0.0),
		_mat(Color(0.38, 0.27, 0.24))
	)
	_sphere(
		volcano,
		"SmokeA",
		Vector3(2.2, 1.2, 1.8),
		Vector3(0.4, 8.6, 0.0),
		_mat_unshaded(Color(0.96, 0.97, 0.99))
	)
	_sphere(
		volcano,
		"SmokeB",
		Vector3(1.5, 0.9, 1.3),
		Vector3(1.9, 9.3, -0.4),
		_mat_unshaded(Color(0.90, 0.93, 0.97))
	)


func _build_cloud(group: Node3D, cloud_name: String, pos: Vector3, index: int) -> void:
	var cloud := Node3D.new()
	cloud.name = cloud_name
	cloud.position = pos
	group.add_child(cloud)
	var shades := [Color(1.0, 1.0, 1.0), Color(0.93, 0.95, 1.0), Color(0.97, 0.98, 1.0)]
	var puffs := [
		[Vector3(0.0, 0.0, 0.0), Vector3(4.2, 1.5, 2.4)],
		[Vector3(-3.4, -0.3, 0.3), Vector3(2.8, 1.1, 1.9)],
		[Vector3(3.5, -0.2, -0.2), Vector3(3.0, 1.2, 2.0)],
		[Vector3(0.9, 0.9, 0.0), Vector3(2.6, 1.3, 1.8)],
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
	_sphere(bush, "Canopy", Vector3(0.72, 0.52, 0.68), Vector3(0.0, 0.42, 0.0), _mat(color))
	_sphere(
		bush,
		"CanopySide",
		Vector3(0.45, 0.34, 0.42),
		Vector3(0.5, 0.28, 0.22),
		_mat(color.lightened(0.08))
	)


func _build_grass_tuft(parent: Node3D, index: int, pos: Vector3) -> void:
	var color: Color = BUSH_COLORS[(index + 1) % BUSH_COLORS.size()].lightened(0.12)
	var tuft := Node3D.new()
	tuft.name = "Tuft"
	tuft.position = pos
	parent.add_child(tuft)
	var tilts := [-0.28, 0.0, 0.28]
	for blade in 3:
		var blade_pos := Vector3(float(blade - 1) * 0.16, 0.22, float((blade % 2) * 2 - 1) * 0.07)
		var cone := _cone(tuft, "Blade%d" % blade, 0.01, 0.11, 0.48, blade_pos, _mat(color))
		cone.rotation.z = tilts[blade]


func _build_flower_clump(parent: Node3D, index: int, pos: Vector3) -> void:
	var clump := Node3D.new()
	clump.name = "Flowers"
	clump.position = pos
	parent.add_child(clump)
	var offsets := [Vector3.ZERO, Vector3(0.3, 0.0, 0.18), Vector3(-0.28, 0.0, 0.22)]
	for flower in 3:
		var flower_pos: Vector3 = offsets[flower]
		var color: Color = FLOWER_COLORS[(index + flower) % FLOWER_COLORS.size()]
		_cylinder(
			clump,
			"Stem%d" % flower,
			0.025,
			0.025,
			0.3,
			flower_pos + Vector3(0.0, 0.15, 0.0),
			_mat(Color(0.30, 0.52, 0.26))
		)
		_sphere(
			clump,
			"Head%d" % flower,
			Vector3(0.11, 0.09, 0.11),
			flower_pos + Vector3(0.0, 0.34, 0.0),
			_mat(color)
		)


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
	_cylinder(
		mushroom, "Stem", 0.07, 0.09, 0.26, Vector3(0.0, 0.13, 0.0), _mat(Color(0.95, 0.90, 0.78))
	)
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
	for step in 3:
		_sphere(
			vine,
			"Leaf%d" % step,
			Vector3(0.20, 0.16, 0.20),
			Vector3(0.0, 0.35 + float(step) * 0.32, 0.0),
			_mat(color)
		)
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
	for flag in 5:
		var t := (float(flag) + 0.5) / 5.0
		var x := lerpf(start_x, end_x, t)
		var y := 3.18 - sin(t * PI) * 0.30
		var color: Color = BUNTING_COLORS[(flag + color_offset) % BUNTING_COLORS.size()]
		_cone(swag, "Flag%d" % flag, 0.16, 0.01, 0.34, Vector3(x, y - 0.18, -7.55), _mat(color))


func _build_tree(
	parent: Node3D,
	tree_name: String,
	pos: Vector3,
	kind: String,
	tree_scale: float,
	canopy_color: Color
) -> void:
	var tree := Node3D.new()
	tree.name = tree_name
	tree.position = pos
	tree.scale = Vector3.ONE * tree_scale
	parent.add_child(tree)
	var trunk_mat := _mat(Color(0.45, 0.32, 0.20))
	var canopy_mat := _mat(canopy_color)
	match kind:
		"round":
			_cylinder(tree, "Trunk", 0.22, 0.34, 2.6, Vector3(0.0, 1.3, 0.0), trunk_mat)
			_sphere(tree, "Canopy", Vector3(2.1, 1.7, 2.1), Vector3(0.0, 3.6, 0.0), canopy_mat)
			_sphere(
				tree,
				"CanopySide",
				Vector3(1.3, 1.0, 1.3),
				Vector3(1.2, 2.9, 0.4),
				_mat(canopy_color.lightened(0.08))
			)
		"pine":
			_cylinder(tree, "Trunk", 0.18, 0.28, 1.6, Vector3(0.0, 0.8, 0.0), trunk_mat)
			_cone(tree, "LayerLow", 0.15, 1.9, 2.6, Vector3(0.0, 2.6, 0.0), canopy_mat)
			_cone(
				tree,
				"LayerMid",
				0.12,
				1.35,
				2.2,
				Vector3(0.0, 4.2, 0.0),
				_mat(canopy_color.lightened(0.06))
			)
			_cone(tree, "LayerTop", 0.08, 0.8, 1.8, Vector3(0.0, 5.7, 0.0), canopy_mat)
		_:
			_build_palm(tree, trunk_mat, canopy_mat)


func _build_palm(tree: Node3D, trunk_mat: Material, canopy_mat: Material) -> void:
	# A leaning segmented trunk with a flattened frond crown: three
	# short cylinders stepping sideways as they rise.
	var lean := 0.45
	for step in 3:
		var segment_y := 0.95 + float(step) * 1.8
		var segment_x := lean * float(step)
		var segment := _cylinder(
			tree,
			"TrunkSeg%d" % step,
			0.20,
			0.26,
			1.9,
			Vector3(segment_x, segment_y, 0.0),
			trunk_mat
		)
		segment.rotation.z = -0.24
	var crown_pos := Vector3(lean * 2.0 + 0.25, 5.6, 0.0)
	_sphere(tree, "Crown", Vector3(1.9, 0.55, 1.9), crown_pos, canopy_mat)
	for leaf in 4:
		var leaf_angle := float(leaf) * PI * 0.5 + 0.4
		var leaf_pos := crown_pos + Vector3(cos(leaf_angle) * 1.5, -0.35, sin(leaf_angle) * 1.5)
		var frond := _box(tree, "Frond%d" % leaf, Vector3(2.2, 0.09, 0.42), leaf_pos, canopy_mat)
		frond.rotation.y = -leaf_angle
		frond.rotation.z = -0.35


func _build_egg_nest(parent: Node3D, nest_name: String, pos: Vector3) -> void:
	var nest := Node3D.new()
	nest.name = nest_name
	nest.position = pos
	parent.add_child(nest)
	_disc(
		nest,
		"NestBase",
		Vector3(1.05, 1.0, 0.95),
		Vector3(0.0, 0.06, 0.0),
		_mat(Color(0.55, 0.42, 0.26))
	)
	var egg_offsets := [Vector3(-0.35, 0.3, 0.1), Vector3(0.3, 0.3, -0.15), Vector3(0.0, 0.32, 0.4)]
	var egg_colors := [Color(0.96, 0.90, 0.76), Color(0.90, 0.82, 0.66), Color(0.94, 0.86, 0.70)]
	for egg in 3:
		var egg_pos: Vector3 = egg_offsets[egg]
		var egg_color: Color = egg_colors[egg]
		var egg_mesh := _sphere(
			nest, "Egg%d" % egg, Vector3(0.34, 0.44, 0.34), egg_pos, _mat(egg_color)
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
