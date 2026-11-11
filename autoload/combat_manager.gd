extends Node
## Menedżer walki. Jako autoload działa też wtedy, gdy zakładka Walka jest ukryta (idle).
## Nie zna UI – informuje o wszystkim przez EventBus.
##
## Stany:
##   FIGHTING – obie strony atakują według szybkości ataku
##   PAUSED   – przerwa po zabiciu potwora / śmierci gracza / porażce z bossem,
##              potem automatycznie rusza nowa walka
## HP gracza przenosi się między potworami (brak regeneracji). Pełne HP wraca dopiero
## po śmierci, porażce z bossem, zmianie poziomu lub zmianie ekwipunku.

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

var _pause_left: float = 0.0
var _last_pause_reason: StringName = &""
var _internal_level_change: bool = false


func _ready() -> void:
	EventBus.level_changed.connect(_on_level_changed)
	EventBus.equipment_changed.connect(_on_equipment_changed)
	_begin_fight.call_deferred()


func _process(delta: float) -> void:
	match state:
		State.PAUSED:
			_pause_left -= delta
			if _pause_left <= 0.0:
				_begin_fight(_last_pause_reason != &"killed")
		State.FIGHTING:
			_process_fight(minf(delta, GameConfig.combat.max_frame_step))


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
		monster.take_damage(player.damage)
		EventBus.damage_dealt.emit(false, player.damage)
		EventBus.hp_changed.emit(false, monster.hp, monster.max_hp)
		if not monster.is_alive():
			_on_monster_killed()
			return

	for i in monster.advance(step):
		player.take_damage(monster.damage)
		EventBus.damage_dealt.emit(true, monster.damage)
		EventBus.hp_changed.emit(true, player.hp, player.max_hp)
		if not player.is_alive():
			_on_player_died()
			return

	if is_boss_fight and boss_time_left <= 0.0:
		_on_boss_timeout()


func _on_monster_killed() -> void:
	var cfg := GameConfig.combat
	var level := GameState.current_level
	consecutive_deaths = 0

	var loot := LevelScaling.loot_for(zone_def, level, cfg, is_boss_fight)
	for id in loot:
		GameState.add_material(id, loot[id])

	# Schematy gwarantowane za zabicie potwora na danym poziomie.
	if cfg.schematic_unlocks.has(level):
		for schematic_id in cfg.schematic_unlocks[level]:
			GameState.unlock_schematic(str(schematic_id))

	EventBus.monster_killed.emit(level, loot)

	GameState.unlock_level(level + 1)
	_advance_if_auto_progress(level)
	_start_pause(&"killed")


func _on_player_died() -> void:
	var cfg := GameConfig.combat
	if is_boss_fight:
		# Przegrana z bossem zawsze cofa o poziom, bez czekania na licznik śmierci.
		EventBus.player_died.emit(consecutive_deaths)
		EventBus.boss_failed.emit(GameState.current_level)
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
	_demote(&"boss_timeout")
	_start_pause(&"boss_timeout")


func _start_pause(reason: StringName) -> void:
	state = State.PAUSED
	_last_pause_reason = reason
	_pause_left = GameConfig.combat.pause_seconds
	EventBus.fight_paused.emit(reason, _pause_left)


# ---------- Progresja ----------

func _advance_if_auto_progress(from_level: int) -> void:
	if not GameState.auto_progress:
		return
	var cfg := GameConfig.combat
	var next_level := from_level + 1
	var may_enter_boss := cfg.auto_progress_enters_boss or GameState.auto_boss_unlocked
	if LevelScaling.is_boss_level(next_level, cfg) and not may_enter_boss:
		return # gracz musi wejść do bossa świadomie (przycisk w UI)
	_set_level_internal(next_level)


func _demote(reason: StringName) -> void:
	var from_level := GameState.current_level
	if from_level <= 1:
		consecutive_deaths = 0
		return
	_set_level_internal(from_level - 1)
	EventBus.level_demoted.emit(from_level, from_level - 1, reason)


## Zmiana poziomu zainicjowana przez samą walkę – bez natychmiastowego resetu,
## bo nowa walka i tak ruszy po przerwie.
func _set_level_internal(level: int) -> void:
	_internal_level_change = true
	GameState.set_level(level)
	_internal_level_change = false
	consecutive_deaths = 0


# ---------- Reakcje na zdarzenia z zewnątrz ----------

## Gracz zmienił poziom (przyciski w UI): reset walki.
func _on_level_changed(_level: int) -> void:
	if _internal_level_change:
		return
	consecutive_deaths = 0
	_begin_fight()


## Zmiana ekwipunku: reset HP obu stron i czasu bossa.
func _on_equipment_changed() -> void:
	_begin_fight()


# ---------- Pomocnicze ----------

## Poziomy X1-X9 to potwór strefy, poziom X0 to boss strefy.
func _pick_monster(zone: ZoneDefinition) -> MonsterDefinition:
	if zone == null:
		return null
	return zone.boss if is_boss_fight else zone.monster


func _build_info() -> Dictionary:
	var cfg := GameConfig.combat
	var level := GameState.current_level
	return {
		"level": level,
		"zone_index": LevelScaling.zone_index(level, cfg),
		"is_boss": is_boss_fight,
		"monster_name": monster_def.display_name,
		"monster_tint": monster_def.placeholder_color,
		"monster_texture": monster_def.texture,
		"player_hp": player.hp,
		"player_max_hp": player.max_hp,
		"player_damage": player.damage,
		"player_attack_speed": player.attack_speed,
		"monster_hp": monster.hp,
		"monster_max_hp": monster.max_hp,
		"monster_damage": monster.damage,
		"monster_attack_speed": monster.attack_speed,
		"boss_time_left": boss_time_left,
		"boss_time_limit": cfg.boss_time_limit,
	}
