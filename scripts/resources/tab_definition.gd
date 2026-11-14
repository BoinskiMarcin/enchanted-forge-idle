class_name TabDefinition
extends Resource
## Definicja jednej zakładki w pasku bocznym.
## Nowa zakładka = nowa scena + nowy plik .tres tego typu + wpis w TabRegistry.

@export var id: StringName
@export var title: String
@export var icon: Texture2D
@export var scene: PackedScene
## true = przycisk ląduje na dole paska (np. zakładka premium).
@export var at_bottom: bool = false
## false = pasek materiałów i ekwipunku na dole jest ukryty na tej zakładce (np. Premium).
@export var show_inventory: bool = true
