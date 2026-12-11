extends Node
## Jedyne miejsce przechowujące trwały stan gry (to je będzie serializował zapis).
## Systemy z scripts/systems/ nie trzymają własnego trwałego stanu – czytają i zapisują tutaj.

# --- Progresja ---
var current_level: int = 1
var highest_unlocked_level: int = 1
## Postęp zabójstw na poziomie, którego jeszcze nie ukończono: poziom (int) -> zabójstwa (int).
## Wpis istnieje tylko dla najwyższego odblokowanego poziomu; znika po jego ukończeniu.
var level_kills: Dictionary = {}
var auto_progress: bool = true

# --- Premium (złote monety i poziomy ulepszeń; ulepszenia: PremiumSystem) ---
var premium_coins: int = 0
var premium_levels: Dictionary = {} ## id ulepszenia (String) -> poziom (int)

# --- Zasoby (waluta = materiały z potworów) ---
var materials: Dictionary = {} ## id (String) -> ilość (int)

# --- Odblokowania ---
var unlocked_schematics: Dictionary = {} ## id (String) -> true
## Opcje craftingu wybrane przez gracza (NIE są zapisywane – po starcie/wczytaniu wyłączone).
## Wybór zostaje też wtedy, gdy opcja chwilowo nie działa (np. ochrona downgrade na +3).
var opt_upgrade_chance: bool = false
var opt_upgrade_downgrade: bool = false
var opt_enchant_mode: int = 0 ## 0 = dowolne, 1 = tylko prefixy, 2 = tylko suffixy
var opt_enchant_skip_tier: bool = false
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
## Łączny czas gry w tym zapisie (sekundy); liczy go SaveManager.
var play_time_sec: float = 0.0


func _ready() -> void:
	backpack.resize(backpack_capacity())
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
	var previous := highest_unlocked_level
	highest_unlocked_level = level
	EventBus.highest_level_unlocked.emit(level)
	_reward_bosses(previous, level)


## Ile bossów leży na poziomach [from_level, to_level) (boss = poziom podzielny przez levels_per_zone).
func boss_count_between(from_level: int, to_level: int) -> int:
	var per_zone := maxi(GameConfig.combat.levels_per_zone, 1)
	return maxi((to_level - 1) / per_zone - (from_level - 1) / per_zone, 0)


## Złote monety za pierwsze pokonanie bossa: nagradzamy tylko wtedy, gdy najwyższy odblokowany
## poziom rośnie ponad poziom bossa, więc cofnięcie się i ponowne zabicie nie daje monet.
func _reward_bosses(from_level: int, to_level: int) -> void:
	var count := boss_count_between(from_level, to_level)
	if count <= 0:
		return
	var per_zone := maxi(GameConfig.combat.levels_per_zone, 1)
	var last_boss_level := ((to_level - 1) / per_zone) * per_zone
	var amount := count * GameConfig.premium.boss_reward
	premium_coins += amount
	EventBus.premium_coins_earned.emit(amount, last_boss_level)
	EventBus.premium_changed.emit()


func add_coins(amount: int) -> void:
	if amount <= 0:
		return
	premium_coins += amount
	EventBus.premium_changed.emit()


## Liczba kolumn plecaka: baza z konfiguracji + kolumny z Premium.
func backpack_columns() -> int:
	var extra := 0
	var def := PremiumSystem.get_upgrade(&"backpack")
	if def != null:
		extra = int(round(float(premium_level(&"backpack")) * def.per_level))
	return GameConfig.items.backpack_columns + extra


func backpack_capacity() -> int:
	return backpack_columns() * GameConfig.items.backpack_rows


func premium_level(id: StringName) -> int:
	return int(premium_levels.get(str(id), 0))


## Dopasowuje tablicę plecaka do liczby kolumn: sloty zostają w tych samych wierszach i
## kolumnach (nowa kolumna pojawia się po prawej), więc przedmioty nie "przeskakują".
func refit_backpack() -> void:
	var rows := GameConfig.items.backpack_rows
	var old_columns := maxi(backpack.size() / rows, 1)
	var new_columns := backpack_columns()
	if old_columns == new_columns:
		return
	var fitted: Array = []
	fitted.resize(new_columns * rows)
	fitted.fill(0)
	for i in backpack.size():
		var row := i / old_columns
		var column := i % old_columns
		if column < new_columns:
			fitted[row * new_columns + column] = backpack[i]
	backpack = fitted
	EventBus.backpack_resized.emit()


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


## Funkcje z progiem poziomu odblokowują się też po wczytaniu starego zapisu: jeśli gracz
## pokonał już potwora na danym poziomie (najwyższy odblokowany poziom jest wyższy), dostaje je.
func _sync_feature_unlocks() -> void:
	var unlocks := GameConfig.combat.feature_unlocks
	for level in unlocks:
		if highest_unlocked_level > int(level):
			for id in unlocks[level]:
				unlocked_features[str(id)] = true


## Zmiana opcji craftingu przez UI; powiadamia zakładki.
func set_option(option: StringName, value: Variant) -> void:
	match option:
		&"upgrade_chance": opt_upgrade_chance = bool(value)
		&"upgrade_downgrade": opt_upgrade_downgrade = bool(value)
		&"enchant_mode": opt_enchant_mode = clampi(int(value), 0, 2)
		&"enchant_skip_tier": opt_enchant_skip_tier = bool(value)
	EventBus.craft_options_changed.emit()


# ---------- Przedmioty ----------

func get_item(uid: int) -> ItemInstance:
	return items.get(uid)


# ---------- Zapis i wczytywanie ----------
# Stan chwilowy (walka, HP, zaznaczony przedmiot) nie jest zapisywany – po wczytaniu walka
# startuje od nowa. Do JSON-a idą tylko typy proste; klucze słowników to napisy.

## Stan początkowy nowej gry. Nie emituje sygnałów (UI buduje się dopiero po wczytaniu sceny).
func reset() -> void:
	current_level = 1
	highest_unlocked_level = 1
	level_kills = {}
	auto_progress = true
	premium_coins = 0
	premium_levels = {}
	play_time_sec = 0.0
	materials = {}
	unlocked_schematics = {}
	unlocked_features = {}
	opt_upgrade_chance = false
	opt_upgrade_downgrade = false
	opt_enchant_mode = 0
	opt_enchant_skip_tier = false
	items = {}
	selected_item_uid = 0
	ui_forge_tab = 0
	ui_forge_material = ""
	next_item_uid = 1
	equipment = {}
	ring_swap_index = 0
	backpack = []
	backpack.resize(backpack_capacity())
	backpack.fill(0)


func to_save_data() -> Dictionary:
	var item_list: Array = []
	for uid in items:
		item_list.append((items[uid] as ItemInstance).to_dict())
	return {
		"current_level": current_level,
		"highest_unlocked_level": highest_unlocked_level,
		"level_kills": {str(highest_unlocked_level): int(level_kills.get(highest_unlocked_level, 0))},
		"auto_progress": auto_progress,
		"premium": {"coins": premium_coins, "levels": premium_levels.duplicate()},
		"play_time_sec": play_time_sec,
		"materials": materials.duplicate(),
		"unlocked_schematics": unlocked_schematics.keys(),
		"unlocked_features": unlocked_features.keys(),
		"items": item_list,
		"next_item_uid": next_item_uid,
		"equipment": equipment.duplicate(),
		"backpack": backpack.duplicate(),
		"ring_swap_index": ring_swap_index,
		"ui": {"forge_tab": ui_forge_tab, "forge_material": ui_forge_material},
	}


## Wczytuje stan z zapisu, naprawiając to, czego już nie ma w grze (usunięte przedmioty, affixy,
## materiały). Zwraca listę ostrzeżeń (do logu). Nie emituje sygnałów.
func apply_save_data(data: Dictionary) -> PackedStringArray:
	var warnings := PackedStringArray()
	reset()
	highest_unlocked_level = maxi(int(data.get("highest_unlocked_level", 1)), 1)
	current_level = clampi(int(data.get("current_level", 1)), 1, highest_unlocked_level)
	_sync_feature_unlocks()
	var saved_kills = data.get("level_kills", {})
	if typeof(saved_kills) == TYPE_DICTIONARY and saved_kills.has(str(highest_unlocked_level)):
		var amount := int(saved_kills[str(highest_unlocked_level)])
		var needed := CombatManager.kills_needed(highest_unlocked_level)
		if amount > 0 and amount < needed:
			level_kills[highest_unlocked_level] = amount
	auto_progress = bool(data.get("auto_progress", true))
	_apply_premium_data(data, warnings)
	play_time_sec = maxf(float(data.get("play_time_sec", 0.0)), 0.0)
	ring_swap_index = maxi(int(data.get("ring_swap_index", 0)), 0)

	var known_materials := {}
	for entry in GameConfig.combat.materials:
		var material := entry as MaterialDefinition
		if material != null:
			known_materials[material.id] = true
	var saved_materials: Dictionary = data.get("materials", {})
	for id in saved_materials:
		if known_materials.has(str(id)):
			materials[str(id)] = maxi(int(saved_materials[id]), 0)
		else:
			warnings.append("Unknown material '%s' dropped." % id)

	for id in data.get("unlocked_schematics", []):
		if GameConfig.items.get_item(str(id)) != null:
			unlocked_schematics[str(id)] = true
		else:
			warnings.append("Unknown schematic '%s' dropped." % id)
	for id in data.get("unlocked_features", []):
		unlocked_features[str(id)] = true

	var max_uid := 0
	for raw in data.get("items", []):
		if typeof(raw) != TYPE_DICTIONARY or not raw.has("uid") or not raw.has("definition_id"):
			continue
		var inst := ItemInstance.from_dict(raw)
		if inst.get_definition() == null:
			warnings.append("Unknown item '%s' dropped." % inst.definition_id)
			continue
		_sanitize_affixes(inst, warnings)
		items[inst.uid] = inst
		max_uid = maxi(max_uid, inst.uid)
	next_item_uid = maxi(int(data.get("next_item_uid", 1)), max_uid + 1)

	var placed := {}
	var saved_equipment: Dictionary = data.get("equipment", {})
	for slot in saved_equipment:
		var uid := int(saved_equipment[slot])
		if items.has(uid) and not placed.has(uid) \
				and InventorySystem.can_place(InventorySystem.ref_equip(str(slot)), uid):
			equipment[str(slot)] = uid
			placed[uid] = true
	var overflow: Array = []
	var saved_backpack: Array = data.get("backpack", [])
	# Zapisany plecak mógł mieć inną liczbę kolumn (Premium): przenosimy sloty wiersz po wierszu.
	var rows := GameConfig.items.backpack_rows
	var saved_columns := saved_backpack.size() / rows if saved_backpack.size() % rows == 0 and not saved_backpack.is_empty() \
		else GameConfig.items.backpack_columns
	var columns := backpack_columns()
	for i in saved_backpack.size():
		var uid := int(saved_backpack[i])
		if uid == 0 or not items.has(uid) or placed.has(uid):
			continue
		placed[uid] = true
		var target := (i / saved_columns) * columns + (i % saved_columns)
		if i % saved_columns < columns and target < backpack.size():
			backpack[target] = uid
		else:
			overflow.append(uid)
	for uid in overflow:
		var free := backpack.find(0)
		if free >= 0:
			backpack[free] = uid
		else:
			items.erase(uid)
			warnings.append("Item %d did not fit in the backpack." % uid)
	# Przedmioty, których nie ma w żadnym slocie, nie istnieją.
	for uid in items.keys():
		if not placed.has(uid):
			items.erase(uid)

	var ui: Dictionary = data.get("ui", {})
	ui_forge_tab = clampi(int(ui.get("forge_tab", 0)), 0, 2)
	ui_forge_material = str(ui.get("forge_material", ""))
	return warnings


## Monety i poziomy Premium. Stary zapis (bez sekcji "premium") dostaje monety za bossów,
## których gracz już pokonał (najwyższy odblokowany poziom), żeby nic nie przepadło.
func _apply_premium_data(data: Dictionary, warnings: PackedStringArray) -> void:
	if not data.has("premium") or typeof(data["premium"]) != TYPE_DICTIONARY:
		premium_coins = boss_count_between(1, highest_unlocked_level) * GameConfig.premium.boss_reward
		return
	var premium: Dictionary = data["premium"]
	premium_coins = maxi(int(premium.get("coins", 0)), 0)
	var saved_levels = premium.get("levels", {})
	if typeof(saved_levels) != TYPE_DICTIONARY:
		return
	for id in saved_levels:
		var def := PremiumSystem.get_upgrade(StringName(str(id)))
		if def == null:
			warnings.append("Unknown premium upgrade '%s' dropped." % id)
			continue
		var level := clampi(int(saved_levels[id]), 0, def.max_level())
		if level > 0:
			premium_levels[str(id)] = level
	# Plecak z poziomem Premium ma więcej kolumn niż ten z reset().
	backpack = []
	backpack.resize(backpack_capacity())
	backpack.fill(0)


## Usuwa nieznane affixy i przycina wartości do aktualnych widełek tieru.
func _sanitize_affixes(inst: ItemInstance, warnings: PackedStringArray) -> void:
	var cleaned: Array[Dictionary] = []
	for affix in inst.affixes:
		var definition := GameConfig.items.get_affix(affix["id"])
		if definition == null:
			warnings.append("Unknown affix '%s' dropped." % affix["id"])
			continue
		var tier := maxi(int(affix["tier"]), 1)
		var range_ := definition.tier_range(tier)
		cleaned.append({"id": affix["id"], "tier": tier,
			"value": clampf(float(affix["value"]), range_.x, range_.y)})
	inst.affixes = AffixSystem.sort_affixes(cleaned)
