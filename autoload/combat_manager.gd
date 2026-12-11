extends Node
## Menedżer walki. Jako autoload działa też wtedy, gdy zakładka Walka jest ukryta (idle).
## Nie zna UI – informuje o wszystkim przez EventBus.
##
## Stany:
##   FIGHTING – obie strony atakują według szybkości ataku
##   PAUSED   – przerwa po zabiciu potwora / śmierci gracza / porażce z bossem,
##              potem automatycznie rusza nowa walka
## HP gracza przenosi się między potworami (bez automatycznego leczenia). Pełne HP wraca
## po śmierci, porażce z bossem, zmianie poziomu lub zmianie ekwipunku. Poza tym leczy
## tylko regeneracja z przedmiotów (ciągła, także w przerwach).

enum State { PAUSED, FIGHTING }

var state: State = State.PAUSED
var player: Combatant
var monster: Combatant
var monster_def: MonsterDefinition
var zone_def: ZoneDefinition
var is_boss_fight: bool = false
var boss_time_left: float = 0.0

## Śmierci z rzędu bez zabicia potwora. 3 = cofnięcie o poziom.
var consecutive_deaths: int = 0:
	set(value):
		consecutive_deaths = value
		EventBus.deaths_changed.emit(value, GameConfig.combat.deaths_before_demotion)

## Zabójstwa na bieżącym poziomie. Postęp trzyma GameState.level_kills (jest zapisywany).
var kills_on_level: int:
	get: return int(GameState.level_kills.get(GameState.current_level, 0))
var _pause_left: float = 0.0
var _last_pause_reason: StringName = &""
var _internal_level_change: bool = false


func _ready() -> void:
	EventBus.level_changed.connect(_on_level_changed)
	EventBus.equipment_changed.connect(_on_equipment_changed)
	EventBus.item_changed.connect(_on_item_changed)
	EventBus.premium_changed.connect(_on_premium_changed)
	_begin_fight.call_deferred()


func _process(delta: float) -> void:
	_regenerate_player(minf(delta, GameConfig.combat.max_frame_step))
	match state:
		State.PAUSED:
			_pause_left -= delta
			if _pause_left <= 0.0:
				_begin_fight(_last_pause_reason != &"killed")
		State.FIGHTING:
			_process_fight(minf(delta, GameConfig.combat.max_frame_step))


## Wywoływane po wczytaniu zapisu lub nowej grze: stan walki nie jest zapisywany, więc
## zaczynamy od zera (pełne HP, zero śmierci z rzędu).
func restart_session() -> void:
	player = null
	consecutive_deaths = 0
	set_process(true)
	_begin_fight()


## W menu głównym walka stoi.
func set_active(active: bool) -> void:
	set_process(active)


## UI wywołuje to po załadowaniu, żeby dostać aktualny stan walki.
func request_snapshot() -> void:
	if player == null or monster == null:
		return
	EventBus.fight_started.emit(_build_info())
	EventBus.deaths_changed.emit(consecutive_deaths, GameConfig.combat.deaths_before_demotion)
	if state == State.PAUSED:
		EventBus.fight_paused.emit(_last_pause_reason, maxf(_pause_left, 0.0))


# ---------- Przebieg walki ----------

## reset_player = true: gracz startuje z pełnym HP (nowy Combatant).
## false: ten sam gracz idzie dalej z obecnym HP – po zabiciu potwora nie ma regeneracji.
func _begin_fight(reset_player: bool = true) -> void:
	var cfg := GameConfig.combat
	var level := GameState.current_level
	is_boss_fight = LevelScaling.is_boss_level(level, cfg)
	zone_def = cfg.get_zone(LevelScaling.zone_index(level, cfg))
	monster_def = _pick_monster(zone_def)
	if monster_def == null:
		push_error("CombatManager: no monster/zone for level %d (check combat_config.tres)." % level)
		state = State.PAUSED
		_pause_left = 1.0
		return

	if reset_player or player == null:
		player = Combatant.new(StatCalculator.player_stats(cfg))
	monster = Combatant.new(LevelScaling.monster_stats(level, cfg, is_boss_fight))
	boss_time_left = cfg.boss_time_limit
	state = State.FIGHTING
	EventBus.fight_started.emit(_build_info())


func _process_fight(step: float) -> void:
	var cfg := GameConfig.combat

	if is_boss_fight:
		boss_time_left = maxf(boss_time_left - step, 0.0)
		EventBus.boss_time_changed.emit(boss_time_left, cfg.boss_time_limit)

	# Gracz atakuje pierwszy; zabity potwór już nie oddaje w tej klatce.
	for i in player.advance(step):
		_resolve_hit(player, monster, false)
		if not monster.is_alive():
			_on_monster_killed()
			return

	for i in monster.advance(step):
		_resolve_hit(monster, player, true)
		if not player.is_alive():
			_on_player_died()
			return

	if is_boss_fight and boss_time_left <= 0.0:
		_on_boss_timeout()


## Jedno trafienie: unik, blok (całkowite anulowanie) albo obrażenia (kryt, bonus na bossa)
## zredukowane pancerzem obrońcy. Kradzież życia leczy atakującego z zadanych obrażeń.
func _resolve_hit(attacker: Combatant, defender: Combatant, defender_is_player: bool) -> void:
	var cfg := GameConfig.combat
	var zone := DamageCalc.zone_number(GameState.current_level, cfg)
	var dodge := DamageCalc.effective_dodge_chance(defender.dodge_rating, zone, cfg)
	if dodge > 0.0 and randf() < dodge:
		EventBus.attack_dodged.emit(defender_is_player)
		return
	var hit := attacker.roll_damage()
	var crit := DamageCalc.effective_crit_chance(attacker.crit_chance, cfg)
	if crit > 0.0 and randf() < crit:
		hit *= attacker.crit_multiplier
	if is_boss_fight and not defender_is_player:
		hit *= 1.0 + attacker.boss_damage
	# Blok zmniejsza trafienie (domyślnie o połowę) PRZED pancerzem.
	var block := DamageCalc.effective_block_chance(defender.block_rating, zone, cfg)
	if block > 0.0 and randf() < block:
		hit = DamageCalc.after_block(hit, cfg)
		EventBus.attack_blocked.emit(defender_is_player)
	var amount := DamageCalc.mitigated(hit, defender.armor, cfg)
	defender.take_damage(amount)
	EventBus.damage_dealt.emit(defender_is_player, amount)
	EventBus.hp_changed.emit(defender_is_player, defender.hp, defender.max_hp)
	if attacker.life_leech > 0.0 and attacker.hp < attacker.max_hp:
		attacker.heal(amount * attacker.life_leech)
		EventBus.hp_changed.emit(not defender_is_player, attacker.hp, attacker.max_hp)


## Regeneracja gracza działa cały czas: w walce i w przerwach (ale nie po śmierci).
func _regenerate_player(step: float) -> void:
	if player == null or not player.is_alive() or player.hp_regen <= 0.0 or player.hp >= player.max_hp:
		return
	player.heal(player.hp_regen * step)
	EventBus.hp_changed.emit(true, player.hp, player.max_hp)


func _on_monster_killed() -> void:
	var cfg := GameConfig.combat
	var level := GameState.current_level
	consecutive_deaths = 0

	var loot := LevelScaling.loot_for(zone_def, level, cfg, is_boss_fight)
	if player.loot_bonus > 0.0:
		for id in loot:
			loot[id] = roundi(float(loot[id]) * (1.0 + player.loot_bonus))
	for id in loot:
		GameState.add_material(id, loot[id])

	EventBus.monster_killed.emit(level, loot)

	var needed := kills_needed(level)
	var kills := int(GameState.level_kills.get(level, 0)) + 1
	if kills >= needed:
		_complete_level(level)
	else:
		GameState.level_kills[level] = kills
		EventBus.kills_changed.emit(kills, needed)
	_start_pause(&"killed")


## Ile zabójstw kończy poziom: boss i poziom już ukończony = jedno, nowy zwykły poziom = kills_per_level.
func kills_needed(level: int) -> int:
	var cfg := GameConfig.combat
	if LevelScaling.is_boss_level(level, cfg) or level < GameState.highest_unlocked_level:
		return 1
	return maxi(cfg.kills_per_level, 1)


## Poziom ukończony: odblokowania (schematy, funkcje), następny poziom i ewentualny awans.
func _complete_level(level: int) -> void:
	var cfg := GameConfig.combat
	if cfg.schematic_unlocks.has(level):
		for schematic_id in cfg.schematic_unlocks[level]:
			GameState.unlock_schematic(str(schematic_id))
	if cfg.feature_unlocks.has(level):
		for feature_id in cfg.feature_unlocks[level]:
			GameState.unlock_feature(str(feature_id))
	GameState.level_kills.erase(level)
	GameState.unlock_level(level + 1)
	_advance_if_auto_progress(level)
	EventBus.kills_changed.emit(kills_on_level, kills_needed(GameState.current_level))


func _on_player_died() -> void:
	var cfg := GameConfig.combat
	if is_boss_fight:
		# Przegrana z bossem zawsze cofa o poziom, bez czekania na licznik śmierci.
		EventBus.player_died.emit(consecutive_deaths)
		EventBus.boss_failed.emit(GameState.current_level)
		if not _boss_retry_enabled():
			_demote(&"boss_death")
		_start_pause(&"died")
		return
	consecutive_deaths += 1
	EventBus.player_died.emit(consecutive_deaths)
	if consecutive_deaths >= cfg.deaths_before_demotion:
		_demote(&"deaths")
	_start_pause(&"died")


func _on_boss_timeout() -> void:
	EventBus.boss_failed.emit(GameState.current_level)
	if not _boss_retry_enabled():
		_demote(&"boss_timeout")
	_start_pause(&"boss_timeout")


func _start_pause(reason: StringName) -> void:
	state = State.PAUSED
	_last_pause_reason = reason
	_pause_left = GameConfig.combat.pause_seconds
	if reason == &"killed" and player != null:
		_pause_left /= 1.0 + player.move_speed ## movement speed skraca tylko pauzę po zabiciu
	EventBus.fight_paused.emit(reason, _pause_left)


# ---------- Progresja ----------

func _advance_if_auto_progress(from_level: int) -> void:
	if not GameState.auto_progress:
		return
	var cfg := GameConfig.combat
	var next_level := from_level + 1
	var may_enter_boss := cfg.auto_progress_enters_boss or PremiumSystem.has(PremiumSystem.AUTO_BOSS)
	if LevelScaling.is_boss_level(next_level, cfg) and not may_enter_boss:
		return # gracz musi wejść do bossa świadomie (przycisk w UI)
	_set_level_internal(next_level)


## Ulepszenie Premium "Boss Retry": przy włączonym auto-progresie przegrany boss nie cofa
## o poziom – po przerwie walka z nim startuje od nowa.
func _boss_retry_enabled() -> bool:
	return GameState.auto_progress and PremiumSystem.has(PremiumSystem.AUTO_RETRY)


func _demote(reason: StringName) -> void:
	var from_level := GameState.current_level
	if from_level <= 1:
		consecutive_deaths = 0
		return
	_set_level_internal(from_level - 1)
	EventBus.level_demoted.emit(from_level, from_level - 1, reason)


## Zmiana poziomu: postęp zostaje w GameState, UI tylko dostaje aktualny stan.
func _reset_kills() -> void:
	EventBus.kills_changed.emit(kills_on_level, kills_needed(GameState.current_level))


## Zmiana poziomu zainicjowana przez samą walkę – bez natychmiastowego resetu,
## bo nowa walka i tak ruszy po przerwie.
func _set_level_internal(level: int) -> void:
	_internal_level_change = true
	GameState.set_level(level)
	_internal_level_change = false
	consecutive_deaths = 0
	_reset_kills()


# ---------- Reakcje na zdarzenia z zewnątrz ----------

## Gracz zmienił poziom (przyciski w UI): reset walki.
func _on_level_changed(_level: int) -> void:
	if _internal_level_change:
		return
	consecutive_deaths = 0
	_reset_kills()
	_begin_fight()


## Zmiana ekwipunku: reset HP obu stron i czasu bossa.
func _on_equipment_changed() -> void:
	_begin_fight()


## Ulepszenie/enchant założonego przedmiotu (także downgrade): statystyki odświeżają się
## na żywo, bez resetu walki. Następny atak (gracza lub potwora) ma już nowe wartości.
func _on_item_changed(uid: int) -> void:
	if player == null or monster == null or not GameState.equipment.values().has(uid):
		return
	player.update_stats(StatCalculator.player_stats(GameConfig.combat))
	EventBus.player_stats_changed.emit(_build_info())
	EventBus.hp_changed.emit(true, player.hp, player.max_hp)


## Zakup w Premium: statystyki odświeżają się na żywo, bez resetu walki.
func _on_premium_changed() -> void:
	if player == null or monster == null:
		return
	player.update_stats(StatCalculator.player_stats(GameConfig.combat))
	EventBus.player_stats_changed.emit(_build_info())
	EventBus.hp_changed.emit(true, player.hp, player.max_hp)


## Kod testowy (klawisz K): zabija aktualnego potwora, jakby zginął w walce.
func cheat_kill_monster() -> void:
	if state != State.FIGHTING or monster == null:
		return
	monster.take_damage(monster.hp)
	EventBus.hp_changed.emit(false, monster.hp, monster.max_hp)
	_on_monster_killed()


# ---------- Pomocnicze ----------

## Poziomy X1-X9 to potwór strefy, poziom X0 to boss strefy.
func _pick_monster(zone: ZoneDefinition) -> MonsterDefinition:
	if zone == null:
		return null
	return zone.boss if is_boss_fight else zone.monster


func _build_info() -> Dictionary:
	var cfg := GameConfig.combat
	var level := GameState.current_level
	var zone := DamageCalc.zone_number(level, cfg)
	return {
		"level": level,
		"zone_index": LevelScaling.zone_index(level, cfg),
		"is_boss": is_boss_fight,
		"monster_name": monster_def.display_name,
		"monster_tint": monster_def.placeholder_color,
		"monster_texture": monster_def.get_texture(),
		"player_texture": cfg.get_player_texture(),
		"player_tint": cfg.player_placeholder_color,
		"zone_background": zone_def.get_background() if zone_def else null,
		"player_hp": player.hp,
		"player_max_hp": player.max_hp,
		"player_damage_min": player.damage_min,
		"player_damage_max": player.damage_max,
		"player_attack_speed": player.attack_speed,
		"player_armor": player.armor,
		"player_block_rating": player.block_rating,
		"player_block_chance": DamageCalc.effective_block_chance(player.block_rating, zone, cfg),
		"player_armor_reduction": DamageCalc.armor_reduction(player.armor, monster.damage_max, cfg),
		"player_regen": player.hp_regen,
		"player_crit": player.crit_chance,
		"player_dodge_rating": player.dodge_rating,
		"player_dodge_chance": DamageCalc.effective_dodge_chance(player.dodge_rating, zone, cfg),
		"monster_hp": monster.hp,
		"monster_max_hp": monster.max_hp,
		"monster_damage_min": monster.damage_min,
		"monster_damage_max": monster.damage_max,
		"monster_attack_speed": monster.attack_speed,
		"boss_time_left": boss_time_left,
		"boss_time_limit": cfg.boss_time_limit,
	}
