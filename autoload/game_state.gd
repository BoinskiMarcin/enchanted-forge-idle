extends Node
## Jedyne miejsce przechowujące trwały stan gry (to je będzie serializował zapis).
## Systemy z scripts/systems/ nie trzymają własnego trwałego stanu – czytają i zapisują tutaj.

# --- Progresja ---
var current_level: int = 1
var highest_unlocked_level: int = 1
var auto_progress: bool = true
## Przyszłe ulepszenie: auto-progress sam wchodzi do bossa.
var auto_boss_unlocked: bool = false

# --- Zasoby (waluta = materiały z potworów) ---
var materials: Dictionary = {} ## id (String) -> ilość (int)

# --- Odblokowania ---
var unlocked_schematics: Dictionary = {} ## id (String) -> true


# ---------- Poziomy ----------

## Ustawia poziom w zakresie 1..najwyższy odblokowany. Emituje sygnał tylko przy zmianie.
func set_level(level: int) -> void:
	level = clampi(level, 1, highest_unlocked_level)
	if level == current_level:
		return
	current_level = level
	EventBus.level_changed.emit(level)


func unlock_level(level: int) -> void:
	if level <= highest_unlocked_level:
		return
	highest_unlocked_level = level
	EventBus.highest_level_unlocked.emit(level)


func set_auto_progress(enabled: bool) -> void:
	if auto_progress == enabled:
		return
	auto_progress = enabled
	EventBus.auto_progress_changed.emit(enabled)


# ---------- Materiały ----------
# Wszystkie operacje na materiałach idą przez te funkcje, żeby łatwo zmienić typ liczby.

func get_material(id: String) -> int:
	return materials.get(id, 0)


func add_material(id: String, amount: int) -> void:
	if amount <= 0:
		return
	materials[id] = get_material(id) + amount
	EventBus.materials_changed.emit(id, materials[id])


func can_afford(costs: Dictionary) -> bool:
	for id in costs:
		if get_material(str(id)) < int(costs[id]):
			return false
	return true


## Sprawdza koszt i odejmuje w jednej operacji. Zwraca false, gdy brakuje materiałów.
func spend(costs: Dictionary) -> bool:
	if not can_afford(costs):
		return false
	for id in costs:
		var key := str(id)
		materials[key] = get_material(key) - int(costs[id])
		EventBus.materials_changed.emit(key, materials[key])
	return true


# ---------- Schematy ----------

func has_schematic(id: String) -> bool:
	return unlocked_schematics.has(id)


## Zwraca true, jeśli schemat został odblokowany teraz (wcześniej go nie było).
func unlock_schematic(id: String) -> bool:
	if unlocked_schematics.has(id):
		return false
	unlocked_schematics[id] = true
	EventBus.schematic_unlocked.emit(id)
	return true
