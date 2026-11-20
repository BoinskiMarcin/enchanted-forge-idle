class_name ZoneDefinition
extends Resource
## Strefa = levels_per_zone kolejnych poziomów (domyślnie 10).
## Poziomy X1-X9 to `monster`, poziom X0 to `boss`. Każda strefa ma własną parę.

@export var id: String
@export var display_name: String
## Tło areny walki (opcjonalne).
@export var background: Texture2D
@export var monster: MonsterDefinition
@export var boss: MonsterDefinition
## id materiału -> ilość na poziomie 1 (skalowana mnożnikiem lootu, boss dodatkowo mnożnikiem bossa).
@export var base_loot: Dictionary = {}


func get_background() -> Texture2D:
	return background
