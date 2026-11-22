class_name DamageCalc
extends RefCounted
## Czysta matematyka obrażeń (bez stanu), osobno, żeby łatwo ją testować i stroić.


## Ułamek obrażeń zredukowany pancerzem: pancerz / (pancerz + stała * trafienie), z limitem.
## Stała "rośnie" z trafieniem, więc pancerz skaluje się razem z obrażeniami potworów.
static func armor_reduction(armor: float, hit: float, cfg: CombatConfig) -> float:
	if armor <= 0.0 or hit <= 0.0:
		return 0.0
	return minf(cfg.max_armor_reduction, armor / (armor + cfg.armor_constant * hit))


static func mitigated(hit: float, armor: float, cfg: CombatConfig) -> float:
	return hit * (1.0 - armor_reduction(armor, hit, cfg))


static func effective_block_chance(block_chance: float, cfg: CombatConfig) -> float:
	return clampf(block_chance, 0.0, cfg.max_block_chance)


static func effective_dodge_chance(dodge: float, cfg: CombatConfig) -> float:
	return clampf(dodge, 0.0, cfg.max_dodge_chance)


static func effective_crit_chance(crit_chance: float, cfg: CombatConfig) -> float:
	return clampf(crit_chance, 0.0, cfg.max_crit_chance)
