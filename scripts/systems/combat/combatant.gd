class_name Combatant
extends RefCounted
## Jedna strona walki (gracz lub potwór). Nie zna UI ani EventBus –
## tylko liczy HP i własny cooldown ataku.
## Statystyki: max_hp, damage_min, damage_max, attack_speed oraz opcjonalnie
## armor, block_rating, dodge_rating i hp_regen (HP/s).

var max_hp: float
var hp: float
var damage_min: float
var damage_max: float
var attack_speed: float
var armor: float
var block_rating: float
var hp_regen: float
var crit_chance: float
var crit_multiplier: float
var dodge_rating: float
var life_leech: float
var boss_damage: float
var move_speed: float
var loot_bonus: float

var _cooldown: float
var _rng := RandomNumberGenerator.new()


func _init(stats: Dictionary) -> void:
	_apply_stats(stats)
	hp = max_hp
	_cooldown = 1.0 / attack_speed ## pierwszy atak po pełnym cyklu


## Zmiana statystyk w trakcie walki (np. ulepszenie założonego przedmiotu). Aktualne HP:
## przy większym maksimum bez zmian, przy mniejszym przycięte do nowego maksimum.
## Cooldown ataku nie jest resetowany – kolejny atak użyje już nowych wartości.
func update_stats(stats: Dictionary) -> void:
	_apply_stats(stats)
	hp = minf(hp, max_hp)


func _apply_stats(stats: Dictionary) -> void:
	max_hp = stats["max_hp"]
	damage_min = stats["damage_min"]
	damage_max = maxf(stats["damage_max"], damage_min)
	attack_speed = maxf(stats["attack_speed"], 0.01)
	armor = stats.get("armor", 0.0)
	block_rating = stats.get("block_rating", 0.0)
	hp_regen = stats.get("hp_regen", 0.0)
	crit_chance = stats.get("crit_chance", 0.0)
	crit_multiplier = stats.get("crit_multiplier", 1.0)
	dodge_rating = stats.get("dodge_rating", 0.0)
	life_leech = stats.get("life_leech", 0.0)
	boss_damage = stats.get("boss_damage", 0.0)
	move_speed = stats.get("move_speed", 0.0)
	loot_bonus = stats.get("loot_bonus", 0.0)


func is_alive() -> bool:
	return hp > 0.0


func average_damage() -> float:
	return (damage_min + damage_max) * 0.5


## Losuje obrażenia pojedynczego ataku z widełek.
func roll_damage() -> float:
	return _rng.randf_range(damage_min, damage_max) if damage_max > damage_min else damage_min


func take_damage(amount: float) -> void:
	hp = maxf(hp - amount, 0.0)


func heal(amount: float) -> void:
	hp = minf(hp + amount, max_hp)


## Dolicza czas i zwraca, ile ataków ma teraz nastąpić.
func advance(delta: float) -> int:
	_cooldown -= delta
	var attacks := 0
	while _cooldown <= 0.0 and attacks < 10:
		attacks += 1
		_cooldown += 1.0 / attack_speed
	return attacks
