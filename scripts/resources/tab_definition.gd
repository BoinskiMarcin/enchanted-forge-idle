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
## Styl przycisku zakładki: nazwa wariantu typu Button z assets/ui/ui_theme.tres (TabButton, PremiumButton...).
@export var button_style: StringName = &"TabButton"
## Tło obszaru zakładki (opcjonalne). Zakładka Walka ma własne tło strefy, więc go nie ustawia.
@export var background: Texture2D
