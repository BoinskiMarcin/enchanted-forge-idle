class_name CombatConfig
extends Resource
## Wszystkie liczby balansu walki i progresji w jednym miejscu.
## Edytowane w Inspektorze: data/config/combat_config.tres

@export_group("Gracz (bazowe statystyki bez ekwipunku)")
@export var player_base_hp: float = 100.0
@export var player_base_damage: float = 5.0
@export var player_base_attack_speed: float = 1.0 ## ataków na sekundę

@export_group("Skalowanie poziomów: mnożnik^(poziom-1)")
@export var hp_multiplier: float = 1.08
@export var damage_multiplier: float = 1.06
@export var loot_multiplier: float = 1.08

@export_group("Strefy i bossowie")
@export var levels_per_zone: int = 10 ## boss = poziom podzielny przez tę liczbę
@export var boss_hp_factor: float = 5.0
@export var boss_damage_factor: float = 1.5
@export var boss_loot_factor: float = 5.0
@export var boss_time_limit: float = 30.0
## Czy auto-progress sam wchodzi do bossa. Przyszłe ulepszenie może to zmienić
## (GameState.auto_boss_unlocked).
@export var auto_progress_enters_boss: bool = false

@export_group("Przebieg walki")
@export var pause_seconds: float = 2.0 ## po zabiciu potwora, śmierci gracza i porażce z bossem
@export var deaths_before_demotion: int = 3
@export var max_frame_step: float = 0.25 ## ochrona przed lagiem (maks. krok czasu na klatkę)

@export_group("Schematy")
## poziom -> lista id schematów odblokowywanych za zabicie potwora na tym poziomie
@export var schematic_unlocks: Dictionary = {}

@export_group("Strefy")
## Lista ZoneDefinition. Strefa o indeksie większym niż lista używa ostatniej z listy.
@export var zones: Array = []


func get_zone(zone_index: int) -> ZoneDefinition:
	if zones.is_empty():
		return null
	return zones[mini(zone_index, zones.size() - 1)] as ZoneDefinition
