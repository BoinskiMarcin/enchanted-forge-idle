class_name MonsterDefinition
extends Resource
## Potwór to tylko nazwa i grafika. Statystyki (HP, obrażenia, szybkość ataku) są wspólne
## i pochodzą z CombatConfig, skalowane poziomem (patrz LevelScaling).

## Nazwa po angielsku (klucz tłumaczenia).
@export var display_name: String
## Grafika. Opcjonalna – bez niej kolorowy placeholder.
@export var texture: Texture2D
## Poza ataku (opcjonalna): pokazuje się na chwilę w momencie ataku potwora.
@export var attack_texture: Texture2D
## Kolor zastępczy pokazywany, dopóki nie ma grafiki.
@export var placeholder_color: Color = Color.WHITE


func get_texture() -> Texture2D:
	return texture
