class_name SchematicDefinition
extends Resource
## Schemat odblokowywany za osiągnięcie poziomu. W grze to tylko flaga w GameState.

@export var id: String
## Nazwa po angielsku (klucz tłumaczenia).
@export var display_name: String
## Ikona. Opcjonalna – bez niej kolorowy placeholder.
@export var icon: Texture2D
## Kolor kwadratu pokazywanego, dopóki nie ma ikony.
@export var placeholder_color: Color = Color.GRAY


func get_icon() -> Texture2D:
	return icon
