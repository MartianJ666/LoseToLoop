extends SceneTree

var checks=0
var failed=false

func check(ok: bool, message: String) -> void:
	checks+=1
	if not ok:
		failed=true
		push_error("FINAL_STATIC: "+message)

func files_under(path: String, suffix: String) -> Array[String]:
	var result: Array[String]=[]
	var directory=DirAccess.open(path)
	if directory==null: return result
	directory.list_dir_begin()
	var name=directory.get_next()
	while not name.is_empty():
		if name.begins_with("."):
			name=directory.get_next()
			continue
		var child=path.path_join(name)
		if directory.current_is_dir(): result.append_array(files_under(child,suffix))
		elif name.ends_with(suffix): result.append(child)
		name=directory.get_next()
	directory.list_dir_end()
	return result

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var scripts=files_under("res://scripts",".gd")
	check(scripts.size()>=100,"production script inventory shrank unexpectedly")
	for path in scripts:
		var script=load(path)
		check(script is GDScript,path+" does not compile as GDScript")
		var source=FileAccess.get_file_as_string(path)
		check(not source.is_empty(),path+" is empty")
		var pattern="res://"
		var at=source.find(pattern)
		while at>=0:
			var start=at+pattern.length()
			var end=start
			while end<source.length() and source[end] not in ["\"","'","?","\n","\r"]:
				end+=1
			var resource=source.substr(start,end-start)
			if not resource.contains("://") and not resource.begins_with("assets/locales/") and not resource.ends_with("/"):
				var exists=FileAccess.file_exists(pattern+resource) or DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(pattern+resource))
				if not exists and resource.contains("%"):
					for number in range(10):
						var expanded=resource.replace("%02d","%02d" % number).replace("%d",str(number))
						if FileAccess.file_exists(pattern+expanded):
							exists=true
							break
				if not exists:
					var directory=DirAccess.open(pattern+resource.get_base_dir())
					if directory:
						directory.list_dir_begin()
						var candidate=directory.get_next()
						while not candidate.is_empty():
							if not directory.current_is_dir() and (pattern+resource.get_base_dir().path_join(candidate)).begins_with(pattern+resource):
								exists=true
								break
							candidate=directory.get_next()
						directory.list_dir_end()
				check(exists,path+" references a missing resource: "+pattern+resource)
			at=source.find(pattern,end)
		check(not source.contains("E:/LoseToLoop") or path.contains("_qa"),path+" contains a machine-specific absolute path")
		check(not source.contains("HTTPRequest") and not source.contains("HTTPClient") or path.ends_with("npc_director.gd"),path+" unexpectedly opens a network request")

	var version=str(ProjectSettings.get_setting("application/config/version"))
	check(version=="1.0.2","project version changed without a coordinated release update")
	var main_source=FileAccess.get_file_as_string("res://scripts/main.gd")
	check(main_source.contains("const VERSION=\""+version+"\""),"main.gd and project.godot versions differ")
	var presets=FileAccess.get_file_as_string("res://export_presets.cfg")
	check(presets.contains("version/name=\""+version+"\""),"Android version name differs")
	check(presets.contains("version/code=40"),"Android version code must increase for this release")
	check(presets.contains("package/unique_name=\"com.quastars.losetoloop\""),"Android package identity changed")
	check(presets.contains("permissions/internet=false"),"offline build must not request internet permission")

	var locale_files=files_under("res://assets/locales",".json")
	for path in locale_files:
		var parser=JSON.new()
		check(parser.parse(FileAccess.get_file_as_string(path))==OK,path+" is not valid JSON")

	print("FINAL_STATIC_OK: ",checks," checks across ",scripts.size()," scripts")
	quit(1 if failed else 0)
