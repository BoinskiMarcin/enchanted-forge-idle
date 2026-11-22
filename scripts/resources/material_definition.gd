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


@export_group("Drop poza strefami")
## Od tego poziomu (włącznie) materiał wypada z każdego potwora i bossa, niezależnie od strefy.
## 0 = brak (materiał wypada tylko ze stref, przez base_loot w ZoneDefinition).
@export var bonus_drop_from_level: int = 0
## Ilość na poziomie startowym; dalej rośnie jak reszta lootu (mnożnik loot_multiplier).
@export var bonus_drop_amount: float = 1.0

@export_group("Affixy na przedmiotach z tego materiału")
@export var max_prefixes: int = 0
@export var max_suffixes: int = 0
## Najwyższy tier affixów (np. miedź: 3).
@export var max_tier: int = 0


func get_icon() -> Texture2D:
	return icon
