class_name SalvageSystem
extends RefCounted
## Rozbijanie przedmiotów z plecaka na materiały (zapobiega zapełnieniu ekwipunku).
##
## Zwrot = ItemConfig.salvage_refund (50%) łącznego kosztu przedmiotu, na który składa się:
##   - pełny koszt craftingu,
##   - koszt każdego ulepszenia tak, jakby poszło za pierwszym razem (+5 = pięć kosztów:
##     z +0, +1, +2, +3 i +4), bez nieudanych prób,
##   - koszt dodania affixa * liczba affixów (materiał enchantingu).
## Przedmiotów założonych nie da się rozbić.


## Łączny koszt przedmiotu (id materiału -> ilość), zanim zastosujemy procent zwrotu.
static func total_cost(inst: ItemInstance) -> Dictionary:
	var cfg := GameConfig.items
	var def := inst.get_definition()
	var total := CraftingSystem.craft_cost(def).duplicate()
	for level in inst.upgrade_level:
		var cost := UpgradeSystem.upgrade_cost_at(def, level)
		for id in cost:
			total[id] = int(total.get(id, 0)) + int(cost[id])
	if not inst.affixes.is_empty():
		total[cfg.enchant_material_id] = int(total.get(cfg.enchant_material_id, 0)) + cfg.enchant_add_cost * inst.affixes.size()
	return total


## Co gracz dostanie za rozbicie (bez materiałów, z których wyszło 0).
static func refund(inst: ItemInstance) -> Dictionary:
	var result := {}
	var total := total_cost(inst)
	for id in total:
		var amount := floori(float(total[id]) * GameConfig.items.salvage_refund)
		if amount > 0:
			result[id] = amount
	return result


## Czy przedmiot ma ulepszenia albo affixy (UI prosi wtedy o potwierdzenie).
static func is_invested(inst: ItemInstance) -> bool:
	return inst.upgrade_level > 0 or not inst.affixes.is_empty()


## &"ok", &"unknown" albo &"equipped".
static func check(uid: int) -> StringName:
	if GameState.get_item(uid) == null:
		return &"unknown"
	if InventorySystem.is_equipped(uid):
		return &"equipped"
	return &"ok"


## Rozbija przedmiot. Zwraca {"result": &"ok" | kod błędu, "refund": Dictionary}.
static func salvage(uid: int) -> Dictionary:
	var status := check(uid)
	if status != &"ok":
		return {"result": status, "refund": {}}
	var inst := GameState.get_item(uid)
	var gained := refund(inst)
	var index := GameState.backpack.find(uid)
	if index >= 0:
		GameState.backpack[index] = 0
	GameState.items.erase(uid)
	for id in gained:
		GameState.add_material(id, int(gained[id]))
	if GameState.selected_item_uid == uid:
		GameState.selected_item_uid = 0
		EventBus.item_selected.emit(0)
	EventBus.inventory_changed.emit()
	EventBus.item_salvaged.emit(uid, gained)
	return {"result": &"ok", "refund": gained}
