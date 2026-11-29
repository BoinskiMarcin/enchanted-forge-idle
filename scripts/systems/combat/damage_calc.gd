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


## Numer strefy (od 1) dla poziomu; granica strefy to boss.
static func zone_number(level: int, cfg: CombatConfig) -> int:
	return LevelScaling.zone_index(level, cfg) + 1


## rating / (rating + stała * wzrost^(strefa - 1)); rating <= 0 -> 0.
static func rating_chance(rating: float, constant: float, growth: float, zone: int) -> float:
	if rating <= 0.0:
		return 0.0
	return rating / (rating + constant * pow(growth, zone - 1))


static func effective_block_chance(rating: float, zone: int, cfg: CombatConfig) -> float:
	return minf(rating_chance(rating, cfg.block_base_constant, cfg.block_zone_growth, zone), cfg.max_block_chance)


static func effective_dodge_chance(rating: float, zone: int, cfg: CombatConfig) -> float:
	return minf(rating_chance(rating, cfg.dodge_base_constant, cfg.dodge_zone_growth, zone), cfg.max_dodge_chance)


## Trafienie po bloku (przed pancerzem).
static func after_block(hit: float, cfg: CombatConfig) -> float:
	return hit * (1.0 - cfg.block_damage_reduction)


static func effective_crit_chance(crit_chance: float, cfg: CombatConfig) -> float:
	return clampf(crit_chance, 0.0, cfg.max_crit_chance)
