class_name SaveStore
extends RefCounted
## Dysk: sloty jako katalogi z wieloma plikami zapisu. Funkcje przyjmują ścieżkę katalogu slotu,
## więc testy mogą użyć katalogu tymczasowego. Zapis jest atomowy (plik .tmp, potem podmiana).

const EXT := ".json"


static func slot_dir(root: String, slot: int) -> String:
	return "%s/slot_%d" % [root, slot]


## Lista zapisów slotu, od najnowszego. Wpis: {path, valid, error, saved_at, kind, summary}.
static func list_saves(dir: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var access := DirAccess.open(dir)
	if access == null:
		return result
	for file in access.get_files():
		if not file.ends_with(EXT):
			continue
		var path := dir.path_join(file)
		var entry := {"path": path, "file": file, "valid": false, "error": "", "saved_at": 0.0, "kind": "", "name": "", "summary": {}}
		var text := FileAccess.get_file_as_string(path)
		var parsed := SaveFormat.parse(text)
		if parsed["ok"]:
			var data: Dictionary = parsed["data"]
			entry["valid"] = true
			entry["saved_at"] = float(data.get("saved_at", 0.0))
			entry["kind"] = str(data.get("kind", SaveFormat.KIND_MANUAL))
			entry["name"] = str(data.get("name", ""))
			entry["summary"] = data.get("summary", {})
		else:
			entry["error"] = parsed["error"]
			entry["saved_at"] = float(FileAccess.get_modified_time(path))
		result.append(entry)
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a["saved_at"] != b["saved_at"]:
			return a["saved_at"] > b["saved_at"]
		return a["file"] > b["file"])
	return result


## Najnowszy poprawny zapis albo pusty słownik.
static func newest_valid(dir: String) -> Dictionary:
	for entry in list_saves(dir):
		if entry["valid"]:
			return entry
	return {}


static func is_empty(dir: String) -> bool:
	return list_saves(dir).is_empty()


## Zapisuje atomowo. Zwraca ścieżkę pliku albo "" przy błędzie.
static func write(dir: String, data: Dictionary) -> String:
	if DirAccess.make_dir_recursive_absolute(dir) != OK and not DirAccess.dir_exists_absolute(dir):
		return ""
	var kind := str(data.get("kind", SaveFormat.KIND_MANUAL))
	var stamp := int(float(data.get("saved_at", 0.0)) * 1000.0)
	var path := _unique_path(dir, "save_%d_%s" % [stamp, kind])
	var tmp := path + ".tmp"
	var file := FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		return ""
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	if FileAccess.get_open_error() != OK or DirAccess.rename_absolute(tmp, path) != OK:
		DirAccess.remove_absolute(tmp)
		return ""
	return path


## Usuwa najstarsze zapisy danego rodzaju ponad limit (limit <= 0 = bez usuwania).
static func prune(dir: String, kind: String, keep: int) -> void:
	if keep <= 0:
		return
	var matching: Array[Dictionary] = []
	for entry in list_saves(dir):
		if entry["valid"] and entry["kind"] == kind:
			matching.append(entry)
	for i in range(keep, matching.size()):
		DirAccess.remove_absolute(matching[i]["path"])


static func count_kind(dir: String, kind: String) -> int:
	var count := 0
	for entry in list_saves(dir):
		if entry["valid"] and entry["kind"] == kind:
			count += 1
	return count


static func delete_save(path: String) -> bool:
	return DirAccess.remove_absolute(path) == OK


static func clear_slot(dir: String) -> void:
	var access := DirAccess.open(dir)
	if access == null:
		return
	for file in access.get_files():
		DirAccess.remove_absolute(dir.path_join(file))


## Eksport: kopia pliku zapisu pod wskazaną ścieżką. Zwraca true przy sukcesie.
static func export_to(path: String, target: String) -> bool:
	var text := FileAccess.get_file_as_string(path)
	if text.is_empty():
		return false
	var file := FileAccess.open(target, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(text)
	file.close()
	return true


## Import: wczytuje plik spoza gry, sprawdza go i dodaje do slotu jako zapis ręczny
## (oryginalna data zapisu zostaje). Wynik: {"ok": bool, "error": String, "path": String}.
static func import_from(source: String, dir: String) -> Dictionary:
	if not FileAccess.file_exists(source):
		return {"ok": false, "error": "The file does not exist.", "path": ""}
	var parsed := SaveFormat.parse(FileAccess.get_file_as_string(source))
	if not parsed["ok"]:
		return {"ok": false, "error": parsed["error"], "path": ""}
	var data: Dictionary = parsed["data"]
	data["kind"] = SaveFormat.KIND_MANUAL
	var path := write(dir, data)
	if path.is_empty():
		return {"ok": false, "error": "Could not write the save.", "path": ""}
	return {"ok": true, "error": "", "path": path}


static func _unique_path(dir: String, base: String) -> String:
	var path := dir.path_join(base + EXT)
	var n := 2
	while FileAccess.file_exists(path):
		path = dir.path_join("%s_%d%s" % [base, n, EXT])
		n += 1
	return path
