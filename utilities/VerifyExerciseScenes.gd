extends SceneTree

# Checks the exercise scenes of both languages. Run with:
#   godot --headless --path . --script res://utilities/VerifyExerciseScenes.gd
# Prints one line per problem and exits with code 1 if any was found.

const EXERCISES_ROOT := "res://exercises-lists"
# Language folder -> prefix of the exercise folders (Exercicio1, Exercise1, ...).
const LANGUAGES := {
	"pt-br": "Exercicio",
	"en": "Exercise"
}
# Scripts that EN scenes may share with the PT-BR ones on purpose.
const SHARED_PT_BR_SCRIPTS := [
	"res://exercises-lists/pt-br/Lista4/Exercicio1/Tarefa/TarefaButton.gd"
]
# Scene properties that are not real node properties and cannot be checked.
const IGNORED_PROPERTIES := ["script", "unique_name_in_owner", "anchors_preset", "metadata"]

var problems: Array[String] = []


func _init() -> void:
	var all_scenes: Array[String] = []

	for language in LANGUAGES:
		var prefix: String = LANGUAGES[language]
		var language_root := "%s/%s" % [EXERCISES_ROOT, language]
		all_scenes.append_array(_list_files(language_root, "tscn"))

		for list_name in _list_dirs(language_root):
			for exercise_name in _list_dirs("%s/%s" % [language_root, list_name]):
				if exercise_name.begins_with(prefix):
					_check_exercise(language, "%s/%s/%s" % [language_root, list_name, exercise_name], exercise_name)

	for scene_path in all_scenes:
		_check_resources(scene_path)
	_check_unique_uids(all_scenes + _list_files(EXERCISES_ROOT, "gd"))

	problems.sort()
	for problem in problems:
		print(problem)
	print("Checked %d scene file(s) and the scripts' uids: %d problem(s) found." % [all_scenes.size(), problems.size()])
	quit(1 if not problems.is_empty() else 0)


# Checks 1, 2, 5, 6 and 7 for one exercise folder.
func _check_exercise(language: String, folder: String, exercise_name: String) -> void:
	var script_path := "%s/%s.gd" % [folder, exercise_name]
	var scene_path := "%s/%s.tscn" % [folder, exercise_name]

	if not FileAccess.file_exists(script_path):
		_report(folder, "no script named %s.gd" % exercise_name)
		return
	if not FileAccess.file_exists(scene_path):
		_report(scene_path, "missing scene (the folder has %s.gd)" % exercise_name)
		return

	var packed := load(scene_path) as PackedScene
	var root: Node = packed.instantiate() if packed != null else null
	if root == null:
		_report(scene_path, "scene does not load or instantiate")
		return

	var root_script := root.get_script() as Script
	if root_script == null:
		_report(scene_path, "root node has no script (expected %s)" % script_path)
	elif root_script.resource_path != script_path:
		_report(scene_path, "root script is %s (expected %s)" % [root_script.resource_path, script_path])

	_check_connections(scene_path, packed, root)
	_check_node_references(scene_path, script_path, root)
	_check_properties(scene_path, root)

	root.free()


# Checks 3 and 4 (resource part) for one scene file.
func _check_resources(scene_path: String) -> void:
	var is_en := scene_path.begins_with(EXERCISES_ROOT + "/en/")
	var text := FileAccess.get_file_as_string(scene_path)
	var regex := RegEx.create_from_string('\\[ext_resource type="(\\w+)"(?: uid="([^"]*)")? path="([^"]*)"')

	for found in regex.search_all(text):
		var type := found.get_string(1)
		var uid := found.get_string(2)
		var path := found.get_string(3)

		if path.begins_with("res://solutions/"):
			_report(scene_path, "points to a solution: %s" % path)
		if is_en and path.begins_with(EXERCISES_ROOT + "/pt-br/") and not path in SHARED_PT_BR_SCRIPTS:
			_report(scene_path, "EN scene points to PT-BR resource: %s" % path)

		if type != "Script" and type != "PackedScene":
			continue
		var expected_uid := _uid_of(path)
		if expected_uid.is_empty():
			_report(scene_path, "cannot read the uid of %s" % path)
		elif uid != expected_uid:
			_report(scene_path, "ext_resource uid %s does not match %s (%s)" % [uid, path, expected_uid])


# Check 4 (uniqueness of the uid in each scene header and script .uid file).
func _check_unique_uids(files: Array[String]) -> void:
	var owners := {}
	for scene_path in files:
		var uid := _uid_of(scene_path)
		if uid.is_empty():
			_report(scene_path, "has no uid (scene header or .uid file)")
		elif owners.has(uid):
			_report(scene_path, "uid %s is also used by %s" % [uid, owners[uid]])
		else:
			owners[uid] = scene_path


# Check 5: every connected method exists on the receiving node.
func _check_connections(scene_path: String, packed: PackedScene, root: Node) -> void:
	var state := packed.get_state()
	for i in state.get_connection_count():
		var target := root.get_node_or_null(state.get_connection_target(i))
		var method := state.get_connection_method(i)
		var description := "%s -> %s::%s" % [state.get_connection_signal(i), state.get_connection_target(i), method]
		if target == null:
			_report(scene_path, "connection target not found: %s" % description)
		elif not target.has_method(method):
			_report(scene_path, "connection method does not exist: %s" % description)


# Check 6: %Name and $Path references of the root script resolve in the scene.
func _check_node_references(scene_path: String, script_path: String, root: Node) -> void:
	var code := _code_without_noise(FileAccess.get_file_as_string(script_path))
	var regex := RegEx.create_from_string('([$%])(?:"([^"]+)"|([A-Za-z_][\\w/]*))')

	for found in regex.search_all(code):
		var is_unique := found.get_string(1) == "%"
		if is_unique and _follows_operand(code, found.get_start()):
			continue  # modulo operator, not a unique node reference
		var node_name := found.get_string(2) + found.get_string(3)
		if root.get_node_or_null(("%" if is_unique else "") + node_name) == null:
			_report(scene_path, "script references %s%s, which is not in the scene" % [found.get_string(1), node_name])


# Check 7: properties set in the .tscn on scripted nodes exist on the node.
func _check_properties(scene_path: String, root: Node) -> void:
	var node_path := "."
	var node: Node = null
	var section := RegEx.create_from_string('^\\[node name="([^"]*)"(?: type="[^"]*")?(?: parent="([^"]*)")?')
	var property := RegEx.create_from_string('^([A-Za-z_][\\w]*(?:/[\\w/]*)?) = ')

	for line in FileAccess.get_file_as_string(scene_path).split("\n"):
		if line.begins_with("["):
			node = null
			var header := section.search(line)
			if header != null:
				var parent := header.get_string(2)
				if header.get_string(2).is_empty():
					node_path = "."
				else:
					node_path = header.get_string(1) if parent == "." else "%s/%s" % [parent, header.get_string(1)]
				node = root.get_node_or_null(node_path)
			continue

		var key := property.search(line)
		if node == null or key == null or node.get_script() == null:
			continue
		var name := key.get_string(1)
		if "/" in name or name in IGNORED_PROPERTIES:
			continue
		var known := false
		for info in node.get_property_list():
			if info.name == name:
				known = true
				break
		if not known:
			_report(scene_path, "node %s sets property '%s', which does not exist in its script or class" % [node_path, name])


# Removes comments and string contents, keeping only quoted node paths ($"A/B", %"A").
func _code_without_noise(source: String) -> String:
	var result := ""
	var i := 0
	while i < source.length():
		var c := source[i]
		if c == "#":
			while i < source.length() and source[i] != "\n":
				i += 1
			continue
		if c == '"' or c == "'":
			var quote_start := i
			var triple := source.substr(i, 3) == c.repeat(3)
			var delimiter := c.repeat(3) if triple else c
			i += delimiter.length()
			while i < source.length() and source.substr(i, delimiter.length()) != delimiter:
				if source[i] == "\\":
					i += 1
				elif source[i] == "\n" and not triple:
					break
				i += 1
			var content := source.substr(quote_start + delimiter.length(), i - quote_start - delimiter.length())
			i += delimiter.length()
			var is_node_path := c == '"' and (result.ends_with("$") or result.ends_with("%"))
			result += '"%s"' % content if is_node_path else '""'
			continue
		result += c
		i += 1
	return result


# True when the code just before the position ends an operand (so a % is a modulo).
func _follows_operand(code: String, position: int) -> bool:
	var before := code.substr(0, position).strip_edges(false, true)
	return not before.is_empty() and (before[-1] == ")" or before[-1] == "]" or before[-1] == '"' or before[-1] == "_" or before[-1].is_valid_identifier() or before[-1].is_valid_int())


func _uid_of(path: String) -> String:
	var uid_path := path + ".uid" if path.ends_with(".gd") else path
	if not FileAccess.file_exists(uid_path):
		return ""
	var text := FileAccess.get_file_as_string(uid_path)
	if path.ends_with(".gd"):
		return text.strip_edges()
	var found := RegEx.create_from_string('^\\[gd_scene[^\\]]*uid="([^"]*)"').search(text)
	return found.get_string(1) if found != null else ""


func _list_files(root: String, extension: String) -> Array[String]:
	var files: Array[String] = []
	for file_name in DirAccess.get_files_at(root):
		if file_name.get_extension() == extension:
			files.append("%s/%s" % [root, file_name])
	for dir_name in DirAccess.get_directories_at(root):
		files.append_array(_list_files("%s/%s" % [root, dir_name], extension))
	return files


func _list_dirs(root: String) -> PackedStringArray:
	var dirs := DirAccess.get_directories_at(root)
	dirs.sort()
	return dirs


func _report(path: String, message: String) -> void:
	problems.append("%s: %s" % [path.trim_prefix(EXERCISES_ROOT + "/"), message])
