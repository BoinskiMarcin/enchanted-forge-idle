class_name StatCalculator
extends RefCounted
## Jedno miejsce, w którym liczone są statystyki gracza.
## Statystyki to słownik: "max_hp", "damage", "attack_speed".
## Ekwipunek i enchanty dojdą tutaj jako kolejne składniki – walka się nie zmieni.


static func player_stats(cfg: CombatConfig) -> Dictionary:
	var stats := {
		"max_hp": cfg.player_base_hp,
		"damage": cfg.player_base_damage,
		"attack_speed": cfg.player_base_attack_speed,
	}
	# TODO (etap ekwipunku): dodać bonusy z założonych przedmiotów i enchantów.
	return stats
