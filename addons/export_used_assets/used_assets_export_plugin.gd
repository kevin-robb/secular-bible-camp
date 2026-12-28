@tool
extends EditorExportPlugin
## Leaves files in res://Assets/ out of exported builds unless the game refers to them, so whole asset
## packs can sit in there without slowing down exports or bloating the game.
##
## Everything outside of Assets is always exported. Starting from those files, this follows every quoted
## "res://..." or "uid://..." in scenes, resources, scripts, and project.godot, so it also finds files that
## are loaded by path at runtime (e.g. sounds), which Godot's own "selected scenes and dependencies" export
## mode misses.
##
## A path that code puts together from pieces can't be found, except: a quoted folder path in a script,
## ending in "/", keeps everything directly in that folder.
## To keep something else, add it to ALWAYS_KEEP.
##
## Release exports for Linux also use the smaller engine that Tools/build_export_template.sh makes, if it's been built
## for this version of Godot. Otherwise they use the normal export template.

## Only files in here are ever left out
const FILTERED_DIR: String = "res://Assets/"
## Files (or folders, ending in "/", with everything in them) to export even if nothing refers to them
const ALWAYS_KEEP: Array[String] = []
const TEXT_EXTENSIONS: Array[String] = ["gd", "tscn", "tres", "gdshader", "gdshaderinc", "godot", "cfg", "json"]
const BINARY_EXTENSIONS: Array[String] = ["scn", "res"]
## Sections of project.godot that only matter in the editor
const EDITOR_SECTIONS: Array[String] = ["[editor_plugins]", "[file_customization]"]

## Where Tools/build_export_template.sh puts the engine, by Godot version
const SMALL_TEMPLATE: String = "res://bin/export_templates/%s/linux_release.x86_64"

## Files in FILTERED_DIR that the game uses
var _used: Dictionary[String, bool] = { }
var _skipped_count: int = 0
var _reference_regex := RegEx.create_from_string("[\"']((?:res|uid)://[^\"'\\n]*)[\"']")


func _get_name() -> String:
	return "UsedAssets"


func _supports_platform(_platform: EditorExportPlatform) -> bool:
	return true


func _get_export_options_overrides(platform: EditorExportPlatform) -> Dictionary:
	var template: String = _get_small_template()
	if platform.get_os_name() != "Linux" or template.is_empty():
		return { }
	return { "custom_template/release": template }


## Path of the smaller engine, or "" if it hasn't been built for this version of Godot
func _get_small_template() -> String:
	var version: Dictionary = Engine.get_version_info()
	var number: String = "%d.%d" % [version.major, version.minor] + (".%d" % version.patch if version.patch else "")
	var path: String = SMALL_TEMPLATE % "%s-%s" % [number, version.status]
	return ProjectSettings.globalize_path(path) if FileAccess.file_exists(path) else ""


func _export_begin(features: PackedStringArray, is_debug: bool, _path: String, _flags: int) -> void:
	_used.clear()
	_skipped_count = 0
	if features.has("linux") and not is_debug:
		if _get_small_template():
			print("Export Used Assets: using the small engine from Tools/build_export_template.sh")
		else:
			print("Export Used Assets: using the normal engine; Tools/build_export_template.sh makes a much smaller one")
	var to_scan: Array[String] = ["res://project.godot"]
	_list_files("res://", to_scan)
	for path in ALWAYS_KEEP:
		_add_reference(path, true, to_scan)
	while not to_scan.is_empty():
		_scan(to_scan.pop_back(), to_scan)


func _export_file(path: String, _type: String, _features: PackedStringArray) -> void:
	if path.begins_with(FILTERED_DIR) and not _used.has(path):
		_skipped_count += 1
		skip()


func _export_end() -> void:
	print("Export Used Assets: kept %d files in %s, left out %d unused" % [_used.size(), FILTERED_DIR, _skipped_count])


## Add all files in a folder and its subfolders, other than FILTERED_DIR and hidden/ignored ones
func _list_files(dir: String, files: Array[String]) -> void:
	if FileAccess.file_exists(dir + ".gdignore"):
		return
	for file in DirAccess.get_files_at(dir):
		files.append(dir + file)
	for subdir in DirAccess.get_directories_at(dir):
		if not subdir.begins_with(".") and dir + subdir + "/" != FILTERED_DIR:
			_list_files(dir + subdir + "/", files)


## Find the files that this one refers to
func _scan(path: String, to_scan: Array[String]) -> void:
	var extension: String = path.get_extension().to_lower()
	if extension in BINARY_EXTENSIONS:
		for dependency in ResourceLoader.get_dependencies(path):
			for part in dependency.split("::"): # "uid::type::path", or just the path
				_add_reference(part, false, to_scan)
	elif extension in TEXT_EXTENSIONS or extension == "import":
		var text: String = FileAccess.get_file_as_string(path)
		if path == "res://project.godot":
			text = _remove_editor_sections(text)
		for found in _reference_regex.search_all(text):
			_add_reference(found.get_string(1), extension == "gd", to_scan)


## Mark a file as used, if it's a file in FILTERED_DIR
func _add_reference(reference: String, allow_folder: bool, to_scan: Array[String]) -> void:
	var path: String = reference.get_slice("::", 0) # without a sub-resource
	if path.begins_with("uid://"):
		var id: int = ResourceUID.text_to_id(path)
		if not ResourceUID.has_id(id):
			return
		path = ResourceUID.get_id_path(id)
	if not path.begins_with(FILTERED_DIR) or path == FILTERED_DIR or _used.has(path):
		return
	if path.ends_with("/"):
		if allow_folder:
			for file in DirAccess.get_files_at(path):
				if file.get_extension() not in ["import", "uid"]:
					_add_reference(path + file, false, to_scan)
			if path in ALWAYS_KEEP:
				for subdir in DirAccess.get_directories_at(path):
					_keep_folder(path + subdir + "/", to_scan)
	elif FileAccess.file_exists(path):
		_used[path] = true
		to_scan.append(path)
		if FileAccess.file_exists(path + ".import"):
			to_scan.append(path + ".import") # e.g. fallbacks of a font


func _keep_folder(dir: String, to_scan: Array[String]) -> void:
	_add_reference(dir, true, to_scan)
	for subdir in DirAccess.get_directories_at(dir):
		_keep_folder(dir + subdir + "/", to_scan)


func _remove_editor_sections(text: String) -> String:
	var out := PackedStringArray()
	var keep: bool = true
	for line in text.split("\n"):
		if line.begins_with("[") and line.strip_edges().ends_with("]"):
			keep = line.strip_edges() not in EDITOR_SECTIONS
		if keep:
			out.append(line)
	return "\n".join(out)
