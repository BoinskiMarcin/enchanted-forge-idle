extends Control
## UI zakładki Walka. Bez własnej logiki – wyświetla to, o czym informuje EventBus,
## a przyciski zmieniają tylko GameState.
## Teksty: źródłem jest angielski; wszystkie napisy z liczbami idą przez tr().

@onready var _prev_button: Button = %PrevButton
@onready var _next_button: Button = %NextButton
@onready var _boss_button: Button = %BossButton
@onready var _level_label: Label = %LevelLabel
@onready var _deaths_label: Label = %DeathsLabel
@onready var _auto_check: CheckButton = %AutoCheck

@onready var _background: TextureRect = %Background
@onready var _player_portrait: ColorRect = %PlayerPortrait
@onready var _player_sprite: TextureRect = %PlayerSprite
@onready var _player_hp_bar: ProgressBar = %PlayerHpBar
@onready var _player_hp_label: Label = %PlayerHpLabel
@onready var _player_stats_label: Label = %PlayerStatsLabel

@onready var _monster_name_label: Label = %MonsterNameLabel
@onready var _monster_portrait: ColorRect = %MonsterPortrait
@onready var _monster_sprite: TextureRect = %MonsterSprite
@onready var _monster_hp_bar: ProgressBar = %MonsterHpBar
@onready var _monster_hp_label: Label = %MonsterHpLabel
@onready var _monster_stats_label: Label = %MonsterStatsLabel

@onready var _status_label: Label = %StatusLabel
@onready var _boss_timer_box: VBoxContainer = %BossTimerBox
@onready var _boss_timer_label: Label = %BossTimerLabel
@onready var _boss_timer_bar: ProgressBar = %BossTimerBar

## Dopisek o cofnięciu poziomu, pokazywany w statusie razem z przerwą po porażce.
var _demotion_note: String = ""


## Kolory pasków: wypełnienie i tło (tymczasowo w kodzie; docelowo do ui_theme.tres).
const BAR_COLORS := {
	"player": Color(0.30, 0.72, 0.38),
	"monster": Color(0.82, 0.28, 0.25),
	"boss_timer": Color(0.90, 0.68, 0.22),
}
const BAR_BACKGROUND := Color(0.08, 0.08, 0.1, 0.85)


func _style_bar(bar: ProgressBar, fill: Color) -> void:
	for pair in [["fill", fill], ["background", BAR_BACKGROUND]]:
		var box := StyleBoxFlat.new()
		box.bg_color = pair[1]
		box.set_corner_radius_all(3)
		box.set_border_width_all(1)
		box.border_color = Color(0, 0, 0, 0.6)
		bar.add_theme_stylebox_override(pair[0], box)


func _ready() -> void:
	_style_bar(_player_hp_bar, BAR_COLORS["player"])
	_style_bar(_monster_hp_bar, BAR_COLORS["monster"])
	_style_bar(_boss_timer_bar, BAR_COLORS["boss_timer"])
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
	EventBus.attack_blocked.connect(_on_attack_blocked)
	EventBus.attack_dodged.connect(_on_attack_dodged)
	EventBus.player_stats_changed.connect(_on_player_stats_changed)
	EventBus.boss_time_changed.connect(_on_boss_time_changed)
	EventBus.fight_paused.connect(_on_fight_paused)
	EventBus.deaths_changed.connect(_on_deaths_changed)

	_refresh_level()
	CombatManager.request_snapshot()


# ---------- Poziomy ----------

func _refresh_level() -> void:
	var cfg := GameConfig.combat
	var level := GameState.current_level
	var is_boss := LevelScaling.is_boss_level(level, cfg)
	var text := tr("Level %d  ·  Zone %d  ·  Best %d") % [
		level, LevelScaling.zone_index(level, cfg) + 1, GameState.highest_unlocked_level]
	if is_boss:
		text += "  ·  " + tr("BOSS")
	_level_label.text = text

	_prev_button.disabled = level <= 1
	_next_button.disabled = level >= GameState.highest_unlocked_level

	var boss_level := LevelScaling.next_boss_level(level, cfg)
	# Przycisk zostaje w układzie (tylko niewidoczny), żeby pasek nie zmieniał wysokości.
	_boss_button.modulate.a = 0.0 if is_boss else 1.0
	_boss_button.mouse_filter = Control.MOUSE_FILTER_IGNORE if is_boss else Control.MOUSE_FILTER_STOP
	_boss_button.focus_mode = Control.FOCUS_NONE if is_boss else Control.FOCUS_ALL
	_boss_button.text = tr("Fight boss (level %d)") % boss_level
	_boss_button.disabled = GameState.highest_unlocked_level < boss_level


func _on_boss_pressed() -> void:
	var cfg := GameConfig.combat
	GameState.set_level(LevelScaling.next_boss_level(GameState.current_level, cfg))


func _on_level_changed(_level: int) -> void:
	_refresh_level()


func _on_level_demoted(_from_level: int, to_level: int, reason: StringName) -> void:
	var why := ""
	match reason:
		&"deaths": why = tr("Defeated too many times in a row.")
		&"boss_death": why = tr("The boss defeated you.")
		_: why = tr("Time ran out.")
	_demotion_note = "%s\n%s" % [why, tr("Moved back to level %d.") % to_level]


# ---------- Walka ----------

func _on_fight_started(info: Dictionary) -> void:
	_demotion_note = ""
	var monster_name := tr(info["monster_name"])
	_monster_name_label.text = tr("%s (BOSS)") % monster_name if info["is_boss"] else monster_name
	_set_monster_visual(info["monster_texture"], info["monster_tint"])
	_set_player_visual(info["player_texture"], info["player_tint"])
	_set_attack_textures(info["player_attack_texture"], info["monster_attack_texture"])
	_background.texture = info["zone_background"]
	_player_stats_label.text = _format_player_stats(info)
	_monster_stats_label.text = "\n".join(_format_stats(
		info["monster_damage_min"], info["monster_damage_max"], info["monster_attack_speed"]))
	_set_hp(true, info["player_hp"], info["player_max_hp"])
	_set_hp(false, info["monster_hp"], info["monster_max_hp"])
	_boss_timer_box.visible = info["is_boss"]
	if info["is_boss"]:
		_on_boss_time_changed(info["boss_time_left"], info["boss_time_limit"])
	_status_label.text = ""


## Grafika potwora, a dopóki jej nie ma – kolorowy placeholder.
## Poza ataku pokazuje się na chwilę przy każdym ataku (jeśli grafika ją ma).
const ATTACK_POSE_SECONDS := 0.25
var _idle_textures := {true: null, false: null}
var _attack_textures := {true: null, false: null}
var _pose_tokens := {true: 0, false: 0}


func _set_attack_textures(player_attack: Texture2D, monster_attack: Texture2D) -> void:
	_attack_textures[true] = player_attack
	_attack_textures[false] = monster_attack
	_pose_tokens[true] += 1
	_pose_tokens[false] += 1


func _play_attack_pose(attacker_is_player: bool) -> void:
	var attack := _attack_textures[attacker_is_player] as Texture2D
	if attack == null:
		return
	var sprite := _player_sprite if attacker_is_player else _monster_sprite
	sprite.texture = attack
	_pose_tokens[attacker_is_player] += 1
	var token: int = _pose_tokens[attacker_is_player]
	await get_tree().create_timer(ATTACK_POSE_SECONDS).timeout
	if token == _pose_tokens[attacker_is_player]:
		sprite.texture = _idle_textures[attacker_is_player]


func _on_player_stats_changed(info: Dictionary) -> void:
	_player_stats_label.text = _format_player_stats(info)
	_set_hp(true, info["player_hp"], info["player_max_hp"])


func _set_monster_visual(texture: Texture2D, tint: Color) -> void:
	_idle_textures[false] = texture
	_monster_sprite.texture = texture
	_monster_portrait.color = tint if texture == null else Color.TRANSPARENT


## Grafika gracza, a dopóki jej nie ma – kolorowy placeholder.
func _set_player_visual(texture: Texture2D, tint: Color) -> void:
	_idle_textures[true] = texture
	_player_sprite.texture = texture
	_player_portrait.color = tint if texture == null else Color.TRANSPARENT


func _on_hp_changed(is_player: bool, hp: float, max_hp: float) -> void:
	_set_hp(is_player, hp, max_hp)


func _set_hp(is_player: bool, hp: float, max_hp: float) -> void:
	var bar := _player_hp_bar if is_player else _monster_hp_bar
	var label := _player_hp_label if is_player else _monster_hp_label
	bar.value = hp / max_hp if max_hp > 0.0 else 0.0
	label.text = "%s / %s" % [NumberFormat.short(ceilf(hp)), NumberFormat.short(ceilf(max_hp))]


func _on_damage_dealt(to_player: bool, _amount: float) -> void:
	_play_attack_pose(not to_player)
	# Krótkie mignięcie portretu trafionej strony: gracz na czerwono, potwór na jasno.
	var portrait := _player_portrait if to_player else _monster_portrait
	portrait.modulate = Color(1.8, 0.6, 0.6) if to_player else Color(1.8, 1.8, 1.8)
	create_tween().tween_property(portrait, "modulate", Color.WHITE, 0.15)


func _on_attack_blocked(to_player: bool) -> void:
	_play_attack_pose(not to_player)
	var portrait := _player_portrait if to_player else _monster_portrait
	portrait.modulate = Color(0.6, 0.8, 2.0)
	create_tween().tween_property(portrait, "modulate", Color.WHITE, 0.15)


func _on_attack_dodged(to_player: bool) -> void:
	_play_attack_pose(not to_player)
	var portrait := _player_portrait if to_player else _monster_portrait
	portrait.modulate = Color(1, 1, 1, 0.35)
	create_tween().tween_property(portrait, "modulate", Color.WHITE, 0.2)


func _on_boss_time_changed(time_left: float, time_limit: float) -> void:
	_boss_timer_label.text = tr("Boss: %d s") % ceili(time_left)
	_boss_timer_bar.value = time_left / time_limit if time_limit > 0.0 else 0.0


func _on_fight_paused(reason: StringName, duration: float) -> void:
	var seconds := ceili(duration)
	var text := ""
	match reason:
		&"killed":
			text = tr("Monster defeated!") + "\n" + tr("Next one in %d s") % seconds
		&"died":
			text = tr("You died!") + "\n" + tr("Back to the fight in %d s") % seconds
		&"boss_timeout":
			text = tr("The boss was too strong!") + "\n" + tr("Back to the fight in %d s") % seconds
	if not _demotion_note.is_empty():
		text += "\n\n" + _demotion_note
	_status_label.text = text


func _on_deaths_changed(count: int, limit: int) -> void:
	_deaths_label.text = tr("Deaths in a row: %d/%d") % [count, limit]


func _format_stats(damage_min: float, damage_max: float, attack_speed: float) -> PackedStringArray:
	var damage := NumberFormat.short(damage_min)
	if damage_max > damage_min:
		damage += "–" + NumberFormat.short(damage_max)
	return PackedStringArray([tr("Damage") + " " + damage, tr("Speed") + " %.2f/s" % attack_speed])


## Każda statystyka w osobnej linii; dodatkowe (pancerz, blok...) tylko, gdy gracz je ma.
func _format_player_stats(info: Dictionary) -> String:
	var lines := _format_stats(info["player_damage_min"], info["player_damage_max"], info["player_attack_speed"])
	if info["player_armor"] > 0.0:
		lines.append(tr("Armor") + " " + NumberFormat.short(info["player_armor"]))
	if info["player_block"] > 0.0:
		lines.append(tr("Block") + " %d%%" % roundi(info["player_block"] * 100.0))
	if info["player_crit"] > 0.0:
		lines.append(tr("Crit") + " %s%%" % ItemStats._n(info["player_crit"] * 100.0))
	if info["player_dodge"] > 0.0:
		lines.append(tr("Dodge") + " %s%%" % ItemStats._n(info["player_dodge"] * 100.0))
	if info["player_regen"] > 0.0:
		lines.append(tr("Regen") + " " + NumberFormat.short(info["player_regen"]) + "/s")
	return "\n".join(lines)
