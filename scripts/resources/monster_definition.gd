class_name MonsterDefinition
extends Resource
## Potwór to tylko nazwa i grafika. Statystyki (HP, obrażenia, szybkość ataku) są wspólne
## i pochodzą z CombatConfig, skalowane poziomem (patrz LevelScaling).

## Nazwa po angielsku (klucz tłumaczenia).
@export var display_name: String
@export var texture: Texture2D
## Kolor zastępczy pokazywany, dopóki nie ma grafiki.
@export var placeholder_color: Color = Color.WHITE
