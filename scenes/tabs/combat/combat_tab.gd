extends Control
## UI zakładki Walka. Bez własnej logiki – wyświetla to, o czym informuje EventBus,
## a przyciski zmieniają tylko GameState.

const LOG_LINES := 6

@onready var _prev_button: Button = %PrevButton
@onready var _next_button: Button = %NextButton
@onready var _boss_button: Button = %BossButton
@onready var _level_label: Label = %LevelLabel
@onready var _deaths_label: Label = %DeathsLabel
@onready var _auto_check: CheckButton = %AutoCheck

@onready var _player_portrait: ColorRect = %PlayerPortrait
@onready var _player_hp_bar: ProgressBar = %PlayerHpBar
@onready var _player_hp_label: Label = %PlayerHpLabel
@onready var _player_stats_label: Label = %PlayerStatsLabel

@onready var _monster_name_label: Label = %MonsterNameLabel
@onready var _monster_portrait: ColorRect = %MonsterPortrait
@onready var _monster_hp_bar: ProgressBar = %MonsterHpBar
@onready var _monster_hp_label: Label = %MonsterHpLabel
@onready var _monster_stats_label: Label = %MonsterStatsLabel

@onready var _status_label: Label = %StatusLabel
@onready var _boss_timer_box: VBoxContainer = %BossTimerBox
@onready var _boss_timer_label: Label = %BossTimerLabel
@onready var _boss_timer_bar: ProgressBar = %BossTimerBar

@onready var _materials_label: Label = %MaterialsLabel
@onready var _schematics_label: Label = %SchematicsLabel
@onready var _log_label: Label = %LogLabel

var _log_lines: PackedStringArray = []


func _ready() -> void:
	_prev_button.pressed.connect(func() -> void: GameState.set_level(GameState.current_level - 1))
	_next_button.pressed.connect(func() -> void: GameState.set_level(GameState.current_level + 1))
	_boss_button.pressed.connect(_on_boss_pressed)
	_auto_check.set_pressed_no_signal(GameState.auto_progress)
	_auto_check.toggled.connect(GameState.set_auto_progress)

	EventBus.level_changed.connect(_on_level_changed)
	EventBus.highest_level_unlocked.connect(_on_level_changed)
	EventBus.level_demoted.connect(_on_level_demoted)
	EventBus.fight_started.connect(_on_fight_started)
	EventBus.hp_changed.connect(_on_hp_changed)
	EventBus.damage_dealt.connect(_on_damage_dealt)
	EventBus.boss_time_changed.connect(_on_boss_time_changed)
	EventBus.fight_paused.connect(_on_fight_paused)
	EventBus.monster_killed.connect(_on_monster_killed)
	EventBus.player_died.connect(_on_player_died)
	EventBus.boss_failed.connect(_on_boss_failed)
	EventBus.deaths_changed.connect(_on_deaths_changed)
	EventBus.materials_changed.connect(_on_materials_changed)
	EventBus.schematic_unlocked.connect(_on_schematic_unlocked)

	_refresh_level()
	_refresh_materials()
	_refresh_schematics()
	CombatManager.request_snapshot()


# ---------- Poziomy ----------

func _refresh_level() -> void:
	var cfg := GameConfig.combat
	var level := GameState.current_level
	var is_boss := LevelScaling.is_boss_level(level, cfg)
	var text := "Poziom %d  ·  Strefa %d  ·  najwyższy %d" % [
		level, LevelScaling.zone_index(level, cfg) + 1, GameState.highest_unlocked_level]
	if is_boss:
		text += "  ·  BOSS"
	_level_label.text = text

	_prev_button.disabled = level <= 1
	_next_button.disabled = level >= GameState.highest_unlocked_level

	var boss_level := LevelScaling.next_boss_level(level, cfg)
	_boss_button.visible = not is_boss
	_boss_button.text = "Walcz z bossem (poz. %d)" % boss_level
	_boss_button.disabled = GameState.highest_unlocked_level < boss_level


func _on_boss_pressed() -> void:
	var cfg := GameConfig.combat
	GameState.set_level(LevelScaling.next_boss_level(GameState.current_level, cfg))


func _on_level_changed(_level: int) -> void:
	_refresh_level()


func _on_level_demoted(from_level: int, to_level: int, reason: StringName) -> void:
	var why := "3 śmierci z rzędu" if reason == &"deaths" else "przekroczono czas bossa"
	_add_log("Cofnięcie z poziomu %d na %d (%s)." % [from_level, to_level, why])


# ---------- Walka ----------

func _on_fight_started(info: Dictionary) -> void:
	_monster_name_label.text = info["monster_name"] + (" (BOSS)" if info["is_boss"] else "")
	_monster_portrait.color = info["monster_tint"]
	_player_stats_label.text = _format_stats(info["player_damage"], info["player_attack_speed"])
	_monster_stats_label.text = _format_stats(info["monster_damage"], info["monster_attack_speed"])
	_set_hp(true, info["player_hp"], info["player_max_hp"])
	_set_hp(false, info["monster_hp"], info["monster_max_hp"])
	_boss_timer_box.visible = info["is_boss"]
	if info["is_boss"]:
		_on_boss_time_changed(info["boss_time_left"], info["boss_time_limit"])
	_status_label.text = ""


func _on_hp_changed(is_player: bool, hp: float, max_hp: float) -> void:
	_set_hp(is_player, hp, max_hp)


func _set_hp(is_player: bool, hp: float, max_hp: float) -> void:
	var bar := _player_hp_bar if is_player else _monster_hp_bar
	var label := _player_hp_label if is_player else _monster_hp_label
	bar.value = hp / max_hp if max_hp > 0.0 else 0.0
	label.text = "%s / %s" % [NumberFormat.short(ceilf(hp)), NumberFormat.short(ceilf(max_hp))]


func _on_damage_dealt(to_player: bool, _amount: float) -> void:
	# Krótkie mignięcie portretu trafionej strony: gracz na czerwono, potwór na jasno.
	var portrait := _player_portrait if to_player else _monster_portrait
	portrait.modulate = Color(1.8, 0.6, 0.6) if to_player else Color(1.8, 1.8, 1.8)
	create_tween().tween_property(portrait, "modulate", Color.WHITE, 0.15)


func _on_boss_time_changed(time_left: float, time_limit: float) -> void:
	_boss_timer_label.text = "Boss: %.0f s" % ceilf(time_left)
	_boss_timer_bar.value = time_left / time_limit if time_limit > 0.0 else 0.0


func _on_fight_paused(reason: StringName, duration: float) -> void:
	match reason:
		&"killed":
			_status_label.text = "Potwór pokonany!\nNastępny za %.0f s" % duration
		&"died":
			_status_label.text = "Zginąłeś!\nPowrót do walki za %.0f s" % duration
		&"boss_timeout":
			_status_label.text = "Boss był za szybki!\nPowrót za %.0f s" % duration


func _on_deaths_changed(count: int, limit: int) -> void:
	_deaths_label.text = "Śmierci z rzędu: %d/%d" % [count, limit]


# ---------- Log i zasoby ----------

func _on_monster_killed(level: int, loot: Dictionary) -> void:
	var parts: PackedStringArray = []
	for id in loot:
		parts.append("%d× %s" % [loot[id], id])
	_add_log("Poziom %d: potwór pokonany (+%s)." % [level, ", ".join(parts)])


func _on_player_died(count: int) -> void:
	_add_log("Zginąłeś (%d z rzędu)." % count)


func _on_boss_failed(level: int) -> void:
	_add_log("Boss poziomu %d: przekroczono czas." % level)


func _on_schematic_unlocked(id: String) -> void:
	_add_log("Odblokowano schemat: %s!" % id)
	_refresh_schematics()


func _on_materials_changed(_id: String, _amount: int) -> void:
	_refresh_materials()


func _refresh_materials() -> void:
	if GameState.materials.is_empty():
		_materials_label.text = "Materiały: –"
		return
	var parts: PackedStringArray = []
	for id in GameState.materials:
		parts.append("%s: %s" % [id, NumberFormat.short(float(GameState.materials[id]))])
	_materials_label.text = "Materiały:  " + "   ".join(parts)


func _refresh_schematics() -> void:
	if GameState.unlocked_schematics.is_empty():
		_schematics_label.text = "Schematy: –"
		return
	_schematics_label.text = "Schematy:  " + ", ".join(PackedStringArray(GameState.unlocked_schematics.keys()))


func _add_log(line: String) -> void:
	_log_lines.append(line)
	while _log_lines.size() > LOG_LINES:
		_log_lines.remove_at(0)
	_log_label.text = "\n".join(_log_lines)


func _format_stats(damage: float, attack_speed: float) -> String:
	return "DMG %s · %.2f/s" % [NumberFormat.short(damage), attack_speed]
