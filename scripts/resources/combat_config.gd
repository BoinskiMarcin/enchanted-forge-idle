class_name CombatConfig
extends Resource
## Wszystkie liczby balansu walki i progresji w jednym miejscu.
## Edytowane w Inspektorze: data/config/combat_config.tres

@export_group("Gracz (bazowe statystyki bez ekwipunku)")
@export var player_base_hp: float = 100.0
@export var player_base_damage: float = 5.0
@export var player_base_attack_speed: float = 1.0 ## ataków na sekundę
## Bazowy mnożnik obrażeń krytycznych (2.0 = +100%). Szansę na kryt daje miecz.
@export var player_base_crit_multiplier: float = 2.0
## Grafika gracza (opcjonalna – bez niej niebieski placeholder).
@export var player_texture: Texture2D
## Poza ataku gracza (opcjonalna): pokazuje się na chwilę w momencie ataku.
@export var player_attack_texture: Texture2D
@export var player_placeholder_color: Color = Color(0.3, 0.5, 0.85)

@export_group("Potwory (bazowe statystyki na poziomie 1, wspólne dla wszystkich)")
@export var monster_base_hp: float = 20.0
@export var monster_base_damage: float = 2.0
@export var monster_base_attack_speed: float = 1.0 ## ataków na sekundę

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

@export_group("Pancerz i blok")
## Redukcja obrażeń = pancerz / (pancerz + stała * obrażenia trafienia), jak w Path of Exile.
@export var armor_constant: float = 5.0
@export var max_armor_reduction: float = 0.9
## Blok całkowicie anuluje trafienie.
@export var max_block_chance: float = 0.75
## Unik całkowicie omija atak (sprawdzany przed blokiem).
@export var max_dodge_chance: float = 0.75
@export var max_crit_chance: float = 1.0

@export_group("Schematy i odblokowania")
## poziom -> lista id schematów odblokowywanych za zabicie potwora na tym poziomie
@export var schematic_unlocks: Dictionary = {}
## poziom -> lista id funkcji (np. "upgrading") odblokowywanych za zabicie potwora na tym poziomie
@export var feature_unlocks: Dictionary = {}

@export_group("Zawartość")
## Lista ZoneDefinition w kolejności stref. Strefa o indeksie większym niż lista używa ostatniej z listy.
@export var zones: Array = []
## Wszystkie materiały i schematy (nazwy, ikony do wyświetlania).
@export var materials: Array = []
@export var schematics: Array = []


func get_zone(zone_index: int) -> ZoneDefinition:
	if zones.is_empty():
		return null
	return zones[mini(zone_index, zones.size() - 1)] as ZoneDefinition


func get_material(id: String) -> MaterialDefinition:
	for entry in materials:
		var def := entry as MaterialDefinition
		if def != null and def.id == id:
			return def
	return null


func get_schematic(id: String) -> SchematicDefinition:
	for entry in schematics:
		var def := entry as SchematicDefinition
		if def != null and def.id == id:
			return def
	return null


func get_player_texture() -> Texture2D:
	return player_texture
