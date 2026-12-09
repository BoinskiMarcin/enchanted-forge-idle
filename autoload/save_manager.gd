extends Node
## Zapis i wczytywanie gry. Slot = katalog z wieloma plikami (zapisy ręczne i automatyczne),
## "Continue" wczytuje najnowszy. Dysk obsługuje SaveStore, format SaveFormat; stan gry
## serializuje GameState (postęp) i UiTheme (personalizacja gracza – jest częścią zapisu).
## Stan walki nie jest zapisywany.

signal saved(kind: String)
signal session_changed

const CONFIG_PATH := "res://data/save/save_config.tres"
const GAME_SCENE := "res://scenes/main/main.tscn"
const MENU_SCENE := "res://scenes/menu/main_menu.tscn"

var config: SaveConfig
## Czy trwa gra (zapisy i dialog wyjścia działają tylko wtedy).
var session_active: bool = false
var active_slot: int = 0
## Czas systemowy ostatniego zapisu w tej sesji (0 = jeszcze nie zapisano).
var last_save_unix: float = 0.0

var _since_autosave: float = 0.0
var _layer: CanvasLayer
var _toast: Label


func _ready() -> void:
	config = load(CONFIG_PATH) as SaveConfig
	get_tree().auto_accept_quit = false
	_layer = CanvasLayer.new()
	_layer.layer = 110
	add_child(_layer)
	_toast = Label.new()
	_toast.theme_type_variation = &"HeaderLabel"
	_toast.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_toast.position = Vector2(-260, 12)
	_toast.modulate.a = 0.0
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_toast)
	EventBus.premium_coins_earned.connect(func(amount: int, _boss_level: int) -> void:
		show_toast(tr("Boss defeated: +%d gold coins") % amount))


func _process(delta: float) -> void:
	if not session_active:
		return
	GameState.play_time_sec += delta
	if config.autosave_interval_sec <= 0.0:
		return
	_since_autosave += delta
	if _since_autosave >= config.autosave_interval_sec:
		save_game(SaveFormat.KIND_AUTO)


# ---------- Sloty ----------

func slot_path(slot: int) -> String:
	return SaveStore.slot_dir(config.save_root, slot)


func list_saves(slot: int) -> Array[Dictionary]:
	return SaveStore.list_saves(slot_path(slot))


func slot_is_empty(slot: int) -> bool:
	return SaveStore.is_empty(slot_path(slot))


# ---------- Rozpoczynanie gry ----------

## Nowa gra w slocie (wywołujący pyta o potwierdzenie, jeśli slot nie jest pusty).
func start_new(slot: int) -> void:
	SaveStore.clear_slot(slot_path(slot))
	GameState.reset()
	_begin_session(slot)
	save_game(SaveFormat.KIND_AUTO)


## Wczytuje konkretny zapis. Zwraca "" albo komunikat błędu (gra się wtedy nie zaczyna).
func start_load(slot: int, path: String) -> String:
	var parsed := SaveFormat.parse(FileAccess.get_file_as_string(path))
	if not parsed["ok"]:
		return parsed["error"]
	var data: Dictionary = parsed["data"]
	for warning in GameState.apply_save_data(data["game"]):
		push_warning("Save: " + warning)
	UiTheme.apply_save_data(data.get("settings", {}))
	_begin_session(slot)
	last_save_unix = float(data.get("saved_at", 0.0))
	return ""


## "Continue": najnowszy poprawny zapis slotu.
func continue_slot(slot: int) -> String:
	var newest := SaveStore.newest_valid(slot_path(slot))
	if newest.is_empty():
		return "There is no valid save in this slot."
	return start_load(slot, newest["path"])


func _begin_session(slot: int) -> void:
	active_slot = slot
	session_active = true
	_since_autosave = 0.0
	last_save_unix = Time.get_unix_time_from_system()
	CombatManager.restart_session()
	session_changed.emit()
	get_tree().change_scene_to_file(GAME_SCENE)


func end_session() -> void:
	session_active = false
	CombatManager.set_active(false)
	session_changed.emit()
	get_tree().change_scene_to_file(MENU_SCENE)


# ---------- Zapisywanie ----------

## Zapisuje bieżący stan w aktywnym slocie. Zapis ręczny ma nazwę; `overwrite_path` podmienia
## istniejący zapis (nowy plik powstaje najpierw, stary jest usuwany dopiero po sukcesie).
func save_game(kind: String = SaveFormat.KIND_MANUAL, save_name: String = "", overwrite_path: String = "") -> bool:
	if not session_active or active_slot <= 0:
		return false
	var dir := slot_path(active_slot)
	if kind == SaveFormat.KIND_MANUAL and overwrite_path == "" and config.manual_keep > 0 \
			and SaveStore.count_kind(dir, kind) >= config.manual_keep:
		_show_toast(tr("Manual save limit reached. Overwrite or delete an old save."))
		return false
	var now := Time.get_unix_time_from_system()
	var data := SaveFormat.build(GameState.to_save_data(), UiTheme.to_save_data(), kind, _summary(), now, save_name)
	var path := SaveStore.write(dir, data)
	_since_autosave = 0.0
	if path.is_empty():
		_show_toast(tr("Saving failed!"))
		push_error("SaveManager: could not write a save to %s" % dir)
		return false
	if overwrite_path != "" and overwrite_path != path:
		SaveStore.delete_save(overwrite_path)
	last_save_unix = now
	if kind == SaveFormat.KIND_AUTO:
		SaveStore.prune(dir, kind, config.autosave_keep)
	_show_toast(tr("Game saved") if kind == SaveFormat.KIND_MANUAL else tr("Autosaved"))
	saved.emit(kind)
	return true


## Okno ręcznego zapisu: nowy zapis z nazwą albo nadpisanie istniejącego. `on_saved` po sukcesie.
func open_save_dialog(host: Node, on_saved: Callable = Callable()) -> SlotScreen:
	var screen := SlotScreen.new().setup(SlotScreen.Mode.SAVE, active_slot)
	if on_saved.is_valid():
		screen.saved.connect(on_saved)
	host.add_child(screen)
	return screen


## Lista wszystkich zapisów aktywnego slotu (wczytywanie z poziomu gry).
func open_load_dialog(host: Node) -> SlotScreen:
	var screen := SlotScreen.new().setup(SlotScreen.Mode.SAVES, active_slot)
	host.add_child(screen)
	return screen


func seconds_since_save() -> float:
	return Time.get_unix_time_from_system() - last_save_unix


func _summary() -> Dictionary:
	return {
		"level": GameState.current_level,
		"highest_level": GameState.highest_unlocked_level,
		"zone": DamageCalc.zone_number(GameState.current_level, GameConfig.combat),
		"play_time_sec": GameState.play_time_sec,
	}


# ---------- Wyjście z gry / powrót do menu ----------

func _notification(what: int) -> void:
	if what != NOTIFICATION_WM_CLOSE_REQUEST:
		return
	if not session_active:
		get_tree().quit()
		return
	ask_leave(tr("Quit the game?"), tr("Save and quit"), tr("Quit without saving"),
		func() -> void: get_tree().quit())


## Pytanie o opuszczenie gry (wyjście albo powrót do menu): informuje o możliwej utracie postępu
## i czasie od ostatniego zapisu. `leave` wykonuje się po zapisie lub odrzuceniu zapisu.
func ask_leave(title: String, save_text: String, discard_text: String, leave: Callable) -> void:
	var message := tr("Progress made since your last save may be lost.") + "\n" \
		+ tr("Last saved: %s ago.") % SaveFormat.duration_text(seconds_since_save())
	ConfirmDialog.ask(_layer, title, message, [
		{"text": save_text, "style": &"ActionButton", "action": func() -> void:
			open_save_dialog(_layer, leave)},
		{"text": discard_text, "action": leave},
		{"text": tr("Cancel"), "cancel": true},
	])


# ---------- Komunikat ----------

## Węzeł na całe okno, w którym otwieramy okna dialogowe (nad całym interfejsem).
func dialog_host() -> Node:
	return _layer


## Krótki komunikat w prawym górnym rogu (też dla innych systemów, np. Premium).
func show_toast(text: String) -> void:
	_show_toast(text)


func _show_toast(text: String) -> void:
	_toast.text = text
	_toast.modulate.a = 1.0
	var tween := create_tween()
	tween.tween_interval(1.6)
	tween.tween_property(_toast, "modulate:a", 0.0, 0.5)
