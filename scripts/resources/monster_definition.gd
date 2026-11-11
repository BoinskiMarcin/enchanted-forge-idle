class_name MonsterDefinition
extends Resource
## Wartości BAZOWE potwora (poziom 1). Skalowanie z poziomem liczy LevelScaling.

@export var id: String
@export var display_name: String
## Opcjonalna grafika. Bez niej UI pokazuje kolorowy placeholder (tint).
@export var texture: Texture2D
@export var tint: Color = Color.WHITE
@export var base_hp: float = 20.0
@export var base_damage: float = 2.0
@export var base_attack_speed: float = 1.0
## id materiału -> ilość na poziomie 1 (skalowana mnożnikiem lootu).
@export var base_loot: Dictionary = {}
