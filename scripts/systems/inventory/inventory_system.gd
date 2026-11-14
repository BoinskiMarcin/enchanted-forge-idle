class_name InventorySystem
extends RefCounted
## Operacje na ekwipunku. Stan żyje w GameState; ta klasa go tylko zmienia i emituje sygnały.
##
## Miejsce przedmiotu opisuje "ref":
##   {"kind": "backpack", "index": 3}   albo   {"kind": "equip", "slot": "sword"}
## Kody wyników: &"ok", &"empty", &"wrong_slot", &"backpack_full".


static func ref_backpack(index: int) -> Dictionary:
	return {"kind": "backpack", "index": index}


static func ref_equip(slot: String) -> Dictionary:
	return {"kind": "equip", "slot": slot}


static func is_equip(ref: Dictionary) -> bool:
	return ref["kind"] == "equip"


static func get_uid(ref: Dictionary) -> int:
	if is_equip(ref):
		return int(GameState.equipment.get(ref["slot"], 0))
	return int(GameState.backpack[ref["index"]])


static func _set_uid(ref: Dictionary, uid: int) -> void:
	if is_equip(ref):
		if uid == 0:
			GameState.equipment.erase(ref["slot"])
		else:
			GameState.equipment[ref["slot"]] = uid
	else:
		GameState.backpack[ref["index"]] = uid


## Czy przedmiot o danym uid (0 = brak) może leżeć w tym miejscu.
static func can_place(ref: Dictionary, uid: int) -> bool:
	if uid == 0 or not is_equip(ref):
		return true
	var inst := GameState.get_item(uid)
	if inst == null:
		return false
	var def := inst.get_definition()
	return def != null and def.type == ItemTypes.type_for_slot(ref["slot"])


static func can_move(src: Dictionary, dst: Dictionary) -> bool:
	if src == dst:
		return false
	var a := get_uid(src)
	if a == 0:
		return false
	return can_place(dst, a) and can_place(src, get_uid(dst))


## Przenosi przedmiot z src do dst; jeśli dst jest zajęte, zamienia je miejscami.
static func move(src: Dictionary, dst: Dictionary) -> StringName:
	if src == dst:
		return &"empty"
	var a := get_uid(src)
	if a == 0:
		return &"empty"
	var b := get_uid(dst)
	if not can_place(dst, a) or not can_place(src, b):
		return &"wrong_slot"
	_set_uid(dst, a)
	_set_uid(src, b)
	EventBus.inventory_changed.emit()
	# Walka resetuje się tylko, gdy zmienił się zestaw ZAŁOŻONYCH przedmiotów
	# (zamiana dwóch pierścieni między slotami nic nie zmienia).
	if is_equip(src) != is_equip(dst):
		EventBus.equipment_changed.emit()
	return &"ok"


## Prawy przycisk / dwuklik: plecak -> odpowiedni slot, slot -> pierwsze wolne miejsce w plecaku.
static func quick_action(ref: Dictionary) -> StringName:
	if is_equip(ref):
		return quick_unequip(ref["slot"])
	return quick_equip(int(ref["index"]))


static func quick_equip(backpack_index: int) -> StringName:
	var uid := int(GameState.backpack[backpack_index])
	if uid == 0:
		return &"empty"
	var def := GameState.get_item(uid).get_definition()
	var slots := ItemTypes.slots_for_type(def.type)
	# Wolny slot ma pierwszeństwo; przy pełnych pierścieniach nadpisujemy naprzemiennie.
	var target := ""
	for slot in slots:
		if not GameState.equipment.has(slot):
			target = slot
			break
	if target == "":
		target = slots[GameState.ring_swap_index % slots.size()]
	var result := move(ref_backpack(backpack_index), ref_equip(target))
	if result == &"ok" and slots.size() > 1:
		GameState.ring_swap_index = (slots.find(target) + 1) % slots.size()
	return result


static func quick_unequip(slot: String) -> StringName:
	if not GameState.equipment.has(slot):
		return &"empty"
	var index := first_free_index()
	if index < 0:
		return &"backpack_full"
	return move(ref_equip(slot), ref_backpack(index))


static func first_free_index() -> int:
	for i in GameState.backpack.size():
		if int(GameState.backpack[i]) == 0:
			return i
	return -1


static func free_slots() -> int:
	var count := 0
	for uid in GameState.backpack:
		if int(uid) == 0:
			count += 1
	return count


static func is_equipped(uid: int) -> bool:
	return GameState.equipment.values().has(uid)


## Tworzy nowy przedmiot w pierwszym wolnym miejscu plecaka. Zwraca uid albo 0, gdy brak miejsca.
static func create_item(definition_id: String, upgrade_level: int = 0) -> int:
	var index := first_free_index()
	if index < 0 or GameConfig.items.get_item(definition_id) == null:
		return 0
	var uid := GameState.next_item_uid
	GameState.next_item_uid += 1
	GameState.items[uid] = ItemInstance.new(uid, definition_id, upgrade_level)
	GameState.backpack[index] = uid
	EventBus.inventory_changed.emit()
	return uid
