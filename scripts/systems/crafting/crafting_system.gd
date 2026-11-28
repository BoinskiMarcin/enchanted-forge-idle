class_name CraftingSystem
extends RefCounted
## Tworzenie przedmiotów ze schematów i materiałów.


## Przedmioty, które gracz może już tworzyć: odblokowany schemat tego przedmiotu
## (id przedmiotu = id schematu) i materiał przynajmniej raz zdobyty.
static func craftable_items() -> Array[ItemDefinition]:
	var result: Array[ItemDefinition] = []
	for entry in GameConfig.items.items:
		var def := entry as ItemDefinition
		if def != null and GameState.has_schematic(def.id) and GameState.materials.has(def.material_id):
			result.append(def)
	return result


## Koszt na +0: bazowa cena typu * współczynnik materiału (id materiału -> ilość).
static func craft_cost(def: ItemDefinition) -> Dictionary:
	var base := float(GameConfig.items.craft_base_costs.get(def.type, 0))
	var material := GameConfig.combat.get_material(def.material_id)
	var factor := material.item_cost_factor if material != null else 1.0
	return {def.material_id: maxi(1, ceili(base * factor))}


## &"ok", &"unknown", &"locked", &"backpack_full" albo &"not_enough".
static func check(def: ItemDefinition) -> StringName:
	if def == null:
		return &"unknown"
	if not GameState.has_schematic(def.id):
		return &"locked"
	if InventorySystem.free_slots() == 0:
		return &"backpack_full"
	if not GameState.can_afford(craft_cost(def)):
		return &"not_enough"
	return &"ok"


static func craft(definition_id: String) -> StringName:
	var def := GameConfig.items.get_item(definition_id)
	var status := check(def)
	if status != &"ok":
		return status
	if not GameState.spend(craft_cost(def)):
		return &"not_enough"
	var uid := InventorySystem.create_item(definition_id)
	EventBus.item_crafted.emit(uid)
	return &"ok"
