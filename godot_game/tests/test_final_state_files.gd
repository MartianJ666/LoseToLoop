extends SceneTree

const Legacy=preload("res://scripts/state.gd")
const Puzzle=preload("res://scripts/puzzle_state.gd")

var checks=0
var failed=false

func check(ok: bool, message: String) -> void:
	checks+=1
	if not ok:
		failed=true
		push_error("FINAL_STATE_FILES: "+message)

func write_json(path: String, value: Variant) -> void:
	var file=FileAccess.open(path,FileAccess.WRITE)
	check(file!=null,"fixture can be written: "+path)
	if file:
		file.store_string(JSON.stringify(value))
		file.close()

func remove(path: String) -> void:
	if FileAccess.file_exists(path): DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var legacy_path="user://final-audit-legacy.json"
	var puzzle_path="user://final-audit-puzzle.json"
	remove(legacy_path)
	remove(puzzle_path)

	var legacy=Legacy.new()
	legacy.save_path=legacy_path
	legacy.flags={"first_habit":true}
	legacy.evidence.assign(["photo","knock"])
	legacy.observations={"photo":{"title":"照片","body":"门缝里没有雨","replay":"knock"}}
	legacy.auditions={"pause":{"seconds":6.0,"position":3.25}}
	legacy.last_room="archive"
	check(legacy.save_game(),"legacy save round trip writes")
	var loaded=Legacy.new()
	loaded.save_path=legacy_path
	check(loaded.load_game(),"legacy save round trip reads")
	check(loaded.flags.has("first_habit") and loaded.evidence==["photo","knock"],"legacy save preserves flags and evidence")
	check(loaded.last_room=="archive" and absf(loaded.auditions.pause.position-3.25)<.001,"legacy save preserves room and audition")

	var malformed=[
		null,[],
		{"version":4},
		{"version":4,"flags":{},"evidence":"photo"},
		{"version":4,"flags":[],"evidence":[]},
		{"version":4,"flags":{},"evidence":[],"observations":[]},
		{"version":4,"flags":{},"evidence":[],"observations":{},"auditions":{"pause":[]}},
		{"version":4,"flags":{},"evidence":[],"observations":{},"auditions":{"pause":{"seconds":{}, "position":3}}}
	]
	for data in malformed:
		write_json(legacy_path,data)
		var probe=Legacy.new(); probe.save_path=legacy_path
		check(not probe.load_game(),"legacy loader rejects malformed data: "+str(data))

	var puzzle=Puzzle.new()
	puzzle.save_path=puzzle_path
	puzzle.stage=3
	puzzle.solved=[true,true,true,false,false,false]
	check(puzzle.save_game(),"puzzle save writes")
	var puzzle_loaded=Puzzle.new()
	puzzle_loaded.save_path=puzzle_path
	check(puzzle_loaded.load_game(),"puzzle save reads")
	check(puzzle_loaded.solved==[true,true,true,false,false,false],"puzzle save preserves solved flags")
	check(puzzle_loaded.stage==3,"completed stages unlock the saved stage")
	for data in [null,[],{},{"version":1,"stage":0,"solved":[true,false,false,false,false]},
		{"version":1,"stage":0,"solved":[true,false,false,false,false,"bad"]},
		{"version":1,"stage":{},"solved":[false,false,false,false,false,false]}]:
		write_json(puzzle_path,data)
		var probe=Puzzle.new(); probe.save_path=puzzle_path
		check(not probe.load_game(),"puzzle loader rejects malformed data: "+str(data))

	remove(legacy_path)
	remove(puzzle_path)
	print("FINAL_STATE_FILES_OK: ",checks," checks")
	quit(1 if failed else 0)
