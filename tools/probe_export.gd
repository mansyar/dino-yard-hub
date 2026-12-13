extends SceneTree

## Export probe: for each station asset path, print whether the raw file
## exists (FileAccess), whether the resource loader sees it
## (ResourceLoader.exists), and what load() returns. Used to compare the
## editor against the exported build headlessly:
##   godot --headless --path . -s tools/probe_export.gd
##   builds/dino-yard-hub.exe --headless --script tools/probe_export.gd

const PROBE_PATHS: Array[String] = [
	"res://assets/polyfork/prehistoric-valley/dinosaur-nest-2be2b8.glb",
	"res://assets/polyfork/prehistoric-valley/hollow-log-329fd7.glb",
	"res://assets/polyfork/tyrannosaurus-rex/tyrannosaurus-rex.glb",
	"res://assets/polyfork/prehistoric-valley/dawn-redwood-001c29.glb",
	"res://assets/polyfork/prehistoric-valley/program-placements.json",
	"res://scenes/program_a_dino.tscn",
	"res://assets/fonts/Fredoka-Bold.ttf",
]


func _init() -> void:
	print("probe_export: start")
	for path in PROBE_PATHS:
		var raw_exists := FileAccess.file_exists(path)
		var loader_exists := ResourceLoader.exists(path)
		var loaded := load(path)
		var loaded_kind := "null"
		if loaded != null:
			loaded_kind = "%s (%s)" % [loaded.get_class(), loaded.resource_path]
		print(
			(
				"probe_export: %s | FileAccess.file_exists=%s ResourceLoader.exists=%s load=%s"
				% [path, str(raw_exists), str(loader_exists), loaded_kind]
			)
		)
	print("probe_export: done")
	quit(0)
