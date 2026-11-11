class_name Combatant
extends RefCounted
## Jedna strona walki (gracz lub potwór). Nie zna UI ani EventBus –
## tylko liczy HP i własny cooldown ataku.

var max_hp: float
var hp: float
var damage: float
var attack_speed: float

var _cooldown: float


func _init(stats: Dictionary) -> void:
	max_hp = stats["max_hp"]
	hp = max_hp
	damage = stats["damage"]
	attack_speed = maxf(stats["attack_speed"], 0.01)
	_cooldown = 1.0 / attack_speed ## pierwszy atak po pełnym cyklu


func is_alive() -> bool:
	return hp > 0.0


func take_damage(amount: float) -> void:
	hp = maxf(hp - amount, 0.0)


## Dolicza czas i zwraca, ile ataków ma teraz nastąpić.
func advance(delta: float) -> int:
	_cooldown -= delta
	var attacks := 0
	while _cooldown <= 0.0 and attacks < 10:
		attacks += 1
		_cooldown += 1.0 / attack_speed
	return attacks
