class_name SaveFormat
extends RefCounted
## Format pliku zapisu: nagłówek, wersjonowanie i migracje. Czysta logika (bez dostępu do dysku),
## dzięki czemu da się ją testować bez uruchamiania gry.
##
## Plik JSON: {"format": int, "saved_at": float, "kind": "auto"|"manual", "name": String (ręczne), "summary": {...},
##             "game": {...stan GameState...}, "settings": {...personalizacja gracza...}}

## Aktualna wersja formatu. Zmieniając strukturę "game", podnieś ją i dopisz krok w _migrate_step.
const CURRENT_VERSION: int = 1

const KIND_AUTO := "auto"
const KIND_MANUAL := "manual"


static func build(game: Dictionary, settings: Dictionary, kind: String, summary: Dictionary, now: float,
		save_name: String = "") -> Dictionary:
	return {
		"name": save_name,
		"format": CURRENT_VERSION,
		"saved_at": now,
		"kind": kind,
		"summary": summary,
		"game": game,
		"settings": settings,
	}


## Wynik: {"ok": bool, "data": Dictionary, "error": String}. Migruje do CURRENT_VERSION.
static func parse(text: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return _fail("The file is not a valid save (damaged or not JSON).")
	return migrate(parsed)


static func migrate(data: Dictionary) -> Dictionary:
	if not data.has("format") or not data.has("game") or typeof(data["game"]) != TYPE_DICTIONARY:
		return _fail("The file is not a valid save (missing data).")
	var version := int(data["format"])
	if version > CURRENT_VERSION:
		return _fail("This save comes from a newer version of the game.")
	if version < 1:
		return _fail("The file is not a valid save (unknown version).")
	while version < CURRENT_VERSION:
		data = _migrate_step(data, version)
		version += 1
		data["format"] = version
	if typeof(data.get("settings", {})) != TYPE_DICTIONARY:
		data["settings"] = {}
	if typeof(data.get("summary", {})) != TYPE_DICTIONARY:
		data["summary"] = {}
	return {"ok": true, "data": data, "error": ""}


## Krok migracji z wersji `from` do `from + 1`. Na razie brak (pierwsza wersja formatu).
static func _migrate_step(data: Dictionary, _from: int) -> Dictionary:
	return data


static func _fail(message: String) -> Dictionary:
	return {"ok": false, "data": {}, "error": message}


# ---------- Formatowanie czasu ----------

## Data i godzina w czasie lokalnym: "2026-12-01 17:20".
static func local_datetime(unix: float) -> String:
	var bias_sec := int(Time.get_time_zone_from_system().get("bias", 0)) * 60
	var text := Time.get_datetime_string_from_unix_time(int(unix) + bias_sec, true)
	return text.substr(0, 16)


## "12 s", "5 min 12 s", "2 h 3 min".
static func duration_text(seconds: float) -> String:
	var total := maxi(int(seconds), 0)
	if total < 60:
		return "%d s" % total
	if total < 3600:
		return "%d min %d s" % [total / 60, total % 60]
	return "%d h %d min" % [total / 3600, (total % 3600) / 60]
