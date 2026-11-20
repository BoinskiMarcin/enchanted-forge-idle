class_name MaterialDefinition
extends Resource
## Materiał z potworów (crafting, enchanting). W grze to tylko liczba w GameState.

@export var id: String
## Nazwa po angielsku (klucz tłumaczenia).
@export var display_name: String
## Ikona. Opcjonalna – bez niej kolorowy placeholder.
@export var icon: Texture2D
## Kolor kwadratu pokazywanego, dopóki nie ma ikony.
@export var placeholder_color: Color = Color.GRAY
## Mnożnik kosztu craftingu przedmiotów z tego materiału (lepsze materiały = drożej).
@export var item_cost_factor: float = 1.0


func get_icon() -> Texture2D:
	return icon
