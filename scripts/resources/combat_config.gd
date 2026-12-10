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
@export var player_placeholder_color: Color = Color(0.3, 0.5, 0.85)

@export_group("Potwory (bazowe statystyki na poziomie 1, wspólne dla wszystkich)")
@export var monster_base_hp: float = 40.0
@export var monster_base_damage: float = 5.0
@export var monster_base_attack_speed: float = 1.0 ## ataków na sekundę

@export_group("Skalowanie poziomów: mnożnik^(poziom-1)")
@export var hp_multiplier: float = 1.04
@export var damage_multiplier: float = 1.027
@export var loot_multiplier: float = 1.045

@export_group("Strefy i bossowie")
@export var levels_per_zone: int = 10 ## boss = poziom podzielny przez tę liczbę
## Ile potworów trzeba zabić, by ukończyć zwykły poziom (boss: zawsze jedno zabicie).
@export var kills_per_level: int = 5
@export var boss_hp_factor: float = 5.0
@export var boss_damage_factor: float = 1.5
@export var boss_loot_factor: float = 5.0
@export var boss_time_limit: float = 30.0
## Czy auto-progress sam wchodzi do bossa. Przyszłe ulepszenie może to zmienić
## (ulepszenie Premium "auto_boss").
@export var auto_progress_enters_boss: bool = false

@export_group("Przebieg walki")
@export var pause_seconds: float = 2.0 ## po zabiciu potwora, śmierci gracza i porażce z bossem
@export var deaths_before_demotion: int = 3
@export var max_frame_step: float = 0.25 ## ochrona przed lagiem (maks. krok czasu na klatkę)

@export_group("Pancerz i blok")
## Redukcja obrażeń = pancerz / (pancerz + stała * obrażenia trafienia), jak w Path of Exile.
@export var armor_constant: float = 5.0
@export var max_armor_reduction: float = 0.9
## Blok i unik to "ratingi" (liczby jak pancerz), a szansa spada z numerem strefy:
##   szansa = rating / (rating + stała * wzrost^(numer_strefy - 1))
## Strefa 1 przy stałej 90: rating 10 = ok. 10% szansy. Granica strefy = boss, więc szansa
## spada tuż po jego pokonaniu. Każdy z nich ma własne parametry.
@export var block_base_constant: float = 90.0
@export var block_zone_growth: float = 1.5
@export var dodge_base_constant: float = 90.0
@export var dodge_zone_growth: float = 1.5
## Ułamek obrażeń trafienia, który blok usuwa (liczone przed pancerzem).
@export var block_damage_reduction: float = 0.5
## Twarde limity szansy (zabezpieczenie; sam wzór nigdy nie daje 100%).
@export var max_block_chance: float = 0.75
## Unik całkowicie omija atak (sprawdzany przed blokiem).
@export var max_dodge_chance: float = 0.75
@export var max_crit_chance: float = 1.0

@export_group("Schematy i odblokowania")
## poziom -> lista id schematów (= id przedmiotów, np. "iron_sword") odblokowywanych za zabicie potwora na tym poziomie
@export var schematic_unlocks: Dictionary = {}
## poziom -> lista id funkcji (np. "upgrading") odblokowywanych za zabicie potwora na tym poziomie
@export var feature_unlocks: Dictionary = {}

@export_group("Zawartość")
## Lista ZoneDefinition w kolejności stref. Strefa o indeksie większym niż lista używa ostatniej z listy.
@export var zones: Array = []
## Wszystkie materiały i schematy (nazwy, ikony do wyświetlania).
@export var materials: Array = []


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


func get_player_texture() -> Texture2D:
	return player_texture
