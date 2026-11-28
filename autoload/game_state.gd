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
var unlocked_features: Dictionary = {} ## id (String) -> true, np. "upgrading"

# --- Ekwipunek (operacje: InventorySystem; tu tylko stan) ---
var items: Dictionary = {} ## uid (int) -> ItemInstance
## Zaznaczony przedmiot (0 = brak); wspólny dla zakładek, nie jest czyszczony przy zmianie zakładki.
var selected_item_uid: int = 0
## Stan interfejsu zakładki Forge (przeżywa przełączanie zakładek głównych).
var ui_forge_tab: int = 0 ## 0 = Crafting, 1 = Upgrade
var ui_forge_material: String = "" ## wybrana zakładka materiału w Craftingu
var next_item_uid: int = 1
var equipment: Dictionary = {} ## slot (String) -> uid (int); brak klucza = pusty slot
var backpack: Array = [] ## uid (int) albo 0 = pusty slot; długość = pojemność plecaka
## Który slot pierścienia zostanie nadpisany jako następny (0 = ring_1, 1 = ring_2).
var ring_swap_index: int = 0


func _ready() -> void:
	backpack.resize(GameConfig.items.backpack_capacity())
	backpack.fill(0)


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


# ---------- Funkcje odblokowywane za poziom ----------

func has_feature(id: String) -> bool:
	return unlocked_features.has(id)


## Zwraca true, jeśli funkcja została odblokowana teraz.
func unlock_feature(id: String) -> bool:
	if unlocked_features.has(id):
		return false
	unlocked_features[id] = true
	EventBus.feature_unlocked.emit(id)
	return true


# ---------- Przedmioty ----------

func get_item(uid: int) -> ItemInstance:
	return items.get(uid)
