class_name ItemInstance
extends RefCounted
## Konkretny przedmiot gracza. Przechowuje tylko to, czego nie da się odtworzyć:
## unikalne uid, id definicji i poziom ulepszenia (później też wylosowane enchanty).
## Statystyki zawsze liczy ItemStats.

var uid: int
var definition_id: String
var upgrade_level: int = 0
## Wylosowane affixy: [{"id": String, "tier": int, "value": float}]. Wartość zapisujemy,
## żeby późniejszy balans nie zmieniał istniejących przedmiotów.
var affixes: Array[Dictionary] = []


func _init(p_uid: int = 0, p_definition_id: String = "", p_upgrade_level: int = 0) -> void:
	uid = p_uid
	definition_id = p_definition_id
	upgrade_level = p_upgrade_level


func get_definition() -> ItemDefinition:
	return GameConfig.items.get_item(definition_id)


func to_dict() -> Dictionary:
	return {"uid": uid, "definition_id": definition_id, "upgrade_level": upgrade_level, "affixes": affixes.duplicate(true)}


static func from_dict(data: Dictionary) -> ItemInstance:
	var inst := ItemInstance.new(int(data["uid"]), str(data["definition_id"]), int(data.get("upgrade_level", 0)))
	for affix in data.get("affixes", []):
		inst.affixes.append({"id": str(affix["id"]), "tier": int(affix["tier"]), "value": float(affix["value"])})
	return inst
