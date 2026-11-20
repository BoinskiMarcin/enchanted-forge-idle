extends HBoxContainer
## Kompaktowy pasek materiałów [ikona + liczba]. Pokazuje tylko te, które gracz już zdobył.
## Sam się aktualizuje przez EventBus, więc można go przenieść do dowolnej sceny
## (np. głównej) bez zmian w kodzie.
## Schematy celowo tu nie są pokazywane – trafią do zakładki Forge.

const CHIP_SCENE: PackedScene = preload("res://scenes/components/resource_chip.tscn")

@onready var _materials: HFlowContainer = %Materials

var _material_chips: Dictionary = {}  # id -> chip


func _ready() -> void:
	EventBus.materials_changed.connect(_set_material)
	for id in GameState.materials:
		_set_material(id, GameState.materials[id])


func _set_material(id: String, amount: int) -> void:
	var chip: Node = _material_chips.get(id)
	if chip == null:
		var def := GameConfig.combat.get_material(id)
		chip = CHIP_SCENE.instantiate()
		_materials.add_child(chip)
		chip.setup(
			def.get_icon() if def else null,
			def.placeholder_color if def else Color.GRAY,
			tr(def.display_name) if def else id)
		_material_chips[id] = chip
	chip.set_text(NumberFormat.short(float(amount)))
