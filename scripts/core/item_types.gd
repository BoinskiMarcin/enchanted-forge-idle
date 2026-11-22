class_name ItemTypes
extends RefCounted
## Typy przedmiotów i sloty ekwipunku. Id typu jest też id schematu (sword, shield...),
## więc schemat odblokowuje crafting przedmiotów danego typu.

const SWORD := "sword"
const SHIELD := "shield"
const HELMET := "helmet"
const ARMOR := "armor"
const PANTS := "pants"
const BOOTS := "boots"
const AMULET := "amulet"
const RING := "ring"

const SLOT_RING_1 := "ring_1"
const SLOT_RING_2 := "ring_2"

const TYPES: Array[String] = [SWORD, SHIELD, HELMET, ARMOR, PANTS, BOOTS, AMULET, RING]
const SLOTS: Array[String] = [SWORD, SHIELD, HELMET, ARMOR, PANTS, BOOTS, AMULET, SLOT_RING_1, SLOT_RING_2]

## Statystyki, które miecz (broń) ZASTĘPUJE względem bazy gracza. Reszta się sumuje.
const WEAPON_STATS: Array[String] = ["damage_min", "damage_max", "attack_speed", "crit_chance"]


static func type_for_slot(slot: String) -> String:
	return RING if slot == SLOT_RING_1 or slot == SLOT_RING_2 else slot


static func slots_for_type(type: String) -> Array[String]:
	if type == RING:
		return [SLOT_RING_1, SLOT_RING_2]
	return [type]
