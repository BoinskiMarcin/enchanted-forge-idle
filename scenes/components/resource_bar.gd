extends HBoxContainer
## Kompaktowy pasek zasobów: po lewej materiały [ikona + liczba], po prawej odblokowane
## schematy [ikona]. Pokazuje tylko to, co gracz już zdobył. Sam wszystko aktualizuje przez
## EventBus, więc można go przenieść do dowolnej sceny (np. głównej) bez zmian w kodzie.

const CHIP_SCENE: PackedScene = preload("res://scenes/components/resource_chip.tscn")

@onready var _materials: HFlowContainer = %Materials
@onready var _schematics: HBoxContainer = %Schematics

var _material_chips: Dictionary = {}  # id -> chip
var _schematic_chips: Dictionary = {}  # id -> chip


func _ready() -> void:
	EventBus.materials_changed.connect(_set_material)
	EventBus.schematic_unlocked.connect(_add_schematic)
	for id in GameState.materials:
		_set_material(id, GameState.materials[id])
	for id in GameState.unlocked_schematics:
		_add_schematic(id)


func _set_material(id: String, amount: int) -> void:
	var chip: Node = _material_chips.get(id)
	if chip == null:
		var def := GameConfig.combat.get_material(id)
		chip = CHIP_SCENE.instantiate()
		_materials.add_child(chip)
		chip.setup(
			def.icon if def else null,
			def.placeholder_color if def else Color.GRAY,
			tr(def.display_name) if def else id)
		_material_chips[id] = chip
	chip.set_text(NumberFormat.short(float(amount)))


func _add_schematic(id: String) -> void:
	if _schematic_chips.has(id):
		return
	var def := GameConfig.combat.get_schematic(id)
	var chip: Node = CHIP_SCENE.instantiate()
	_schematics.add_child(chip)
	chip.setup(
		def.icon if def else null,
		def.placeholder_color if def else Color.GRAY,
		tr(def.display_name) if def else id)
	_schematic_chips[id] = chip
