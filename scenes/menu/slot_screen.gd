class_name SlotScreen
extends Control
## Wybór slotu: tryb NEW (nowa gra, z potwierdzeniem nadpisania) albo LOAD (Continue = najnowszy
## zapis, Load save = lista wszystkich zapisów slotu, Import = dodanie pliku do slotu).
## Z listy zapisów można też wczytać, wyeksportować i usunąć pojedynczy zapis.

## NEW/LOAD – wybór slotu z menu głównego. SAVE – ręczny zapis w aktywnym slocie (nowy z nazwą
## albo nadpisanie). SAVES – lista zapisów aktywnego slotu do wczytania w trakcie gry.
enum Mode { NEW, LOAD, SAVE, SAVES }

## Zapis ręczny został wykonany (okno zamyka się samo).
signal saved

var mode: int = Mode.NEW
var target_slot: int = 0
var _name_edit: LineEdit
var _primary: Button
var _default_name: String = ""
var _selected_path: String = ""
var _row_buttons: Dictionary = {}
var _body: VBoxContainer
var _status: Label
var _file_dialog: FileDialog
var _pending_slot: int = 0
var _pending_save_path: String = ""


func setup(p_mode: int, p_slot: int = 0) -> SlotScreen:
	mode = p_mode
	target_slot = p_slot
	return self


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.7)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var panel := PanelContainer.new()
	panel.theme_type_variation = &"CardPanel"
	panel.custom_minimum_size = Vector2(820, 0)
	center.add_child(panel)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 10)
	panel.add_child(_body)

	_file_dialog = FileDialog.new()
	_file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_file_dialog.use_native_dialog = true
	_file_dialog.add_filter("*.json", tr("Save files"))
	_file_dialog.file_selected.connect(_on_file_chosen)
	add_child(_file_dialog)
	match mode:
		Mode.SAVE:
			_show_save_dialog()
		Mode.SAVES:
			_show_saves(target_slot)
		_:
			_show_slots()


## Komunikat pod listą (ukryty, dopóki nic nie ma do powiedzenia).
func _say(text: String) -> void:
	_status.text = text
	_status.visible = text != ""


# ---------- Widok slotów ----------

func _clear() -> void:
	for child in _body.get_children():
		_body.remove_child(child)
		child.queue_free()


func _title(text: String) -> void:
	var title := Label.new()
	title.text = text
	title.theme_type_variation = &"TitleLabel"
	_body.add_child(title)
	_body.add_child(HSeparator.new())


func _footer(back_text: String, back_action: Callable) -> void:
	_body.add_child(HSeparator.new())
	_status = Label.new()
	_status.theme_type_variation = &"WarningLabel"
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.visible = false
	_body.add_child(_status)
	var back := Button.new()
	back.text = back_text
	back.custom_minimum_size = Vector2(0, 40)
	back.theme_type_variation = &"SecondaryButton"
	back.pressed.connect(back_action)
	_body.add_child(back)


func _show_slots() -> void:
	_clear()
	_title(tr("New game: choose a slot") if mode == Mode.NEW else tr("Load game: choose a slot"))
	for slot in range(1, SaveManager.config.slot_count + 1):
		_body.add_child(_slot_row(slot))
	_footer(tr("Back"), queue_free)


func _slot_row(slot: int) -> Control:
	var saves := SaveManager.list_saves(slot)
	var panel := PanelContainer.new()
	panel.theme_type_variation = &"InsetPanel"
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	panel.add_child(row)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)
	var name_label := Label.new()
	name_label.text = tr("Slot %d") % slot
	name_label.theme_type_variation = &"HeaderLabel"
	info.add_child(name_label)
	var detail := Label.new()
	detail.theme_type_variation = &"DimLabel"
	var newest := SaveStore.newest_valid(SaveManager.slot_path(slot))
	if saves.is_empty():
		detail.text = tr("Empty")
	elif newest.is_empty():
		detail.text = tr("%d save(s), none readable") % saves.size()
	else:
		detail.text = "%s  ·  %s" % [_summary_text(newest), tr("%d save(s)") % saves.size()]
	info.add_child(detail)

	if mode == Mode.NEW:
		row.add_child(_button(tr("Start here"), &"ActionButton", func() -> void: _on_new(slot, saves.is_empty())))
	else:
		var cont := _button(tr("Continue"), &"ActionButton", func() -> void: _on_continue(slot))
		cont.disabled = newest.is_empty()
		row.add_child(cont)
		var list := _button(tr("Load save"), &"SecondaryButton", func() -> void: _show_saves(slot))
		list.disabled = saves.is_empty()
		row.add_child(list)
		row.add_child(_button(tr("Import"), &"SecondaryButton", func() -> void: _begin_import(slot)))
	return panel


func _button(text: String, style: StringName, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.theme_type_variation = style
	button.custom_minimum_size = Vector2(130, 44)
	button.pressed.connect(action)
	return button


func _save_title(entry: Dictionary) -> String:
	if not entry["valid"]:
		return tr("Damaged file")
	if entry["kind"] == SaveFormat.KIND_AUTO:
		return tr("Autosave")
	return entry["name"] if entry["name"] != "" else tr("Manual save")


## "Level 12 · Zone 2 · 1 h 4 min · saved 2026-12-01 17:20"
func _summary_text(entry: Dictionary) -> String:
	var summary: Dictionary = entry["summary"]
	return tr("Level %d") % int(summary.get("level", 1)) \
		+ "  ·  " + tr("Zone %d") % int(summary.get("zone", 1)) \
		+ "  ·  " + SaveFormat.duration_text(float(summary.get("play_time_sec", 0.0))) \
		+ "  ·  " + tr("saved %s") % SaveFormat.local_datetime(float(entry["saved_at"]))


# ---------- Akcje na slotach ----------

func _on_new(slot: int, is_empty: bool) -> void:
	if is_empty:
		SaveManager.start_new(slot)
		return
	ConfirmDialog.ask(self, tr("Overwrite slot %d?") % slot,
		tr("This slot already contains saves. Starting a new game deletes all of them."), [
		{"text": tr("Delete and start"), "style": &"ActionButton",
			"action": func() -> void: SaveManager.start_new(slot)},
		{"text": tr("Cancel"), "cancel": true},
	])


func _on_continue(slot: int) -> void:
	var error := SaveManager.continue_slot(slot)
	if error != "":
		_say(error)


func _begin_import(slot: int) -> void:
	_pending_slot = slot
	_pending_save_path = ""
	_file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_file_dialog.title = tr("Import a save file")
	_file_dialog.popup_centered(Vector2i(900, 560))


# ---------- Lista zapisów slotu ----------

func _show_saves(slot: int) -> void:
	_clear()
	_title(tr("Slot %d: saves") % slot)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 6)
	var scroll := PaddedScroll.wrap(list)
	scroll.custom_minimum_size = Vector2(0, 340)
	_body.add_child(scroll)
	for entry in SaveManager.list_saves(slot):
		list.add_child(_save_row(slot, entry))
	_footer(tr("Back"), queue_free if mode == Mode.SAVES else _show_slots)


func _save_row(slot: int, entry: Dictionary) -> Control:
	var panel := PanelContainer.new()
	panel.theme_type_variation = &"InsetPanel"
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	panel.add_child(row)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)
	var title := Label.new()
	title.theme_type_variation = &"HeaderLabel"
	title.text = _save_title(entry)
	info.add_child(title)
	var detail := Label.new()
	detail.theme_type_variation = &"DimLabel"
	detail.text = _summary_text(entry) if entry["valid"] else str(entry["error"])
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(detail)
	var path: String = entry["path"]
	var load_button := _button(tr("Load"), &"ActionButton", func() -> void: _on_load(slot, path))
	load_button.custom_minimum_size = Vector2(90, 40)
	load_button.disabled = not entry["valid"]
	row.add_child(load_button)
	var export_button := _button(tr("Export"), &"SecondaryButton", func() -> void: _begin_export(path))
	export_button.custom_minimum_size = Vector2(90, 40)
	export_button.disabled = not entry["valid"]
	row.add_child(export_button)
	var delete_button := _button(tr("Delete"), &"SecondaryButton", func() -> void: _on_delete(slot, path))
	delete_button.custom_minimum_size = Vector2(90, 40)
	row.add_child(delete_button)
	return panel


func _on_load(slot_id: int, path: String) -> void:
	if not SaveManager.session_active:
		_load_now(slot_id, path)
		return
	# W trakcie gry wczytanie porzuca niezapisany postęp.
	ConfirmDialog.ask(self, tr("Load this save?"),
		tr("Progress since your last save will be lost.") + "\n"
		+ tr("Last saved: %s ago.") % SaveFormat.duration_text(SaveManager.seconds_since_save()), [
		{"text": tr("Load"), "style": &"ActionButton", "action": func() -> void: _load_now(slot_id, path)},
		{"text": tr("Cancel"), "cancel": true},
	])


func _load_now(slot_id: int, path: String) -> void:
	var error := SaveManager.start_load(slot_id, path)
	if error != "":
		_say(error)


func _on_delete(slot: int, path: String) -> void:
	ConfirmDialog.ask(self, tr("Delete this save?"), tr("This cannot be undone."), [
		{"text": tr("Delete"), "style": &"ActionButton", "action": func() -> void:
			SaveStore.delete_save(path)
			if SaveManager.list_saves(slot).is_empty():
				if mode == Mode.SAVES:
					queue_free()
				else:
					_show_slots()
			else:
				_show_saves(slot)},
		{"text": tr("Cancel"), "cancel": true},
	])


func _begin_export(path: String) -> void:
	_pending_save_path = path
	_file_dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE
	_file_dialog.title = tr("Export save")
	_file_dialog.current_file = path.get_file()
	_file_dialog.popup_centered(Vector2i(900, 560))


func _on_file_chosen(target: String) -> void:
	if _pending_save_path != "":
		if SaveStore.export_to(_pending_save_path, target):
			_say(tr("Exported to %s") % target)
		else:
			_say(tr("Export failed."))
		return
	var result := SaveStore.import_from(target, SaveManager.slot_path(_pending_slot))
	if result["ok"]:
		_show_slots()
		_say(tr("Save imported into slot %d.") % _pending_slot)
	else:
		_say(tr(result["error"]))


# ---------- Ręczny zapis ----------

func _manual_saves() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for entry in SaveManager.list_saves(target_slot):
		if entry["valid"] and entry["kind"] == SaveFormat.KIND_MANUAL:
			result.append(entry)
	return result


func _show_save_dialog() -> void:
	_clear()
	_selected_path = ""
	_row_buttons.clear()
	_title(tr("Save game: slot %d") % target_slot)
	var manual := _manual_saves()
	_default_name = tr("Save %d") % (manual.size() + 1)

	var name_label := Label.new()
	name_label.text = tr("Save name")
	name_label.theme_type_variation = &"DimLabel"
	_body.add_child(name_label)
	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 8)
	_body.add_child(name_row)
	_name_edit = LineEdit.new()
	_name_edit.max_length = 40
	_name_edit.placeholder_text = tr("Save name")
	_name_edit.text = _default_name
	_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_edit.custom_minimum_size = Vector2(0, 44)
	_name_edit.text_submitted.connect(func(_text: String) -> void: _on_primary())
	name_row.add_child(_name_edit)
	# Jeden przycisk: "Save" (nowy zapis) albo "Overwrite" (wybrany zapis); stała szerokość.
	_primary = _button(tr("Save"), &"ActionButton", _on_primary)
	_primary.custom_minimum_size = Vector2(150, 44)
	name_row.add_child(_primary)
	_name_edit.select_all.call_deferred()
	_name_edit.grab_focus.call_deferred()

	var over_label := Label.new()
	over_label.text = tr("Select an existing save to overwrite it")
	over_label.theme_type_variation = &"DimLabel"
	_body.add_child(over_label)
	if manual.is_empty():
		var none := Label.new()
		none.text = tr("No manual saves yet.")
		none.theme_type_variation = &"DimLabel"
		_body.add_child(none)
	else:
		var list := VBoxContainer.new()
		list.add_theme_constant_override("separation", 6)
		var scroll := PaddedScroll.wrap(list)
		scroll.custom_minimum_size = Vector2(0, 220)
		_body.add_child(scroll)
		for entry in manual:
			list.add_child(_selectable_row(entry))
	_footer(tr("Cancel"), queue_free)


## Wiersz zapisu do wybrania kliknięciem (przełącznik); wybrany jest podświetlony.
func _selectable_row(entry: Dictionary) -> Control:
	var button := Button.new()
	button.theme_type_variation = &"SegmentButton"
	button.toggle_mode = true
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(0, 62)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(box)
	var title := Label.new()
	title.theme_type_variation = &"HeaderLabel"
	title.text = _save_title(entry)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(title)
	var detail := Label.new()
	detail.theme_type_variation = &"DimLabel"
	detail.text = _summary_text(entry)
	detail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(detail)
	var path: String = entry["path"]
	var save_name := str(entry["name"])
	_row_buttons[path] = button
	# Klik w niewybrany zapis wybiera go, klik w wybrany odznacza (stan trzymamy sami).
	button.pressed.connect(func() -> void:
		_select_save(path, save_name, _selected_path != path))
	return button


## Wybór zapisu do nadpisania (on) albo powrót do nowego zapisu (kliknięcie wybranego ponownie).
func _select_save(path: String, save_name: String, on: bool) -> void:
	for other in _row_buttons:
		(_row_buttons[other] as Button).set_pressed_no_signal(on and other == path)
	_selected_path = path if on else ""
	_primary.text = tr("Overwrite") if on else tr("Save")
	if on:
		_name_edit.text = save_name if save_name != "" else tr("Manual save")
	else:
		_name_edit.text = _default_name
	_name_edit.select_all()


func _on_primary() -> void:
	var save_name := _name_edit.text.strip_edges()
	if save_name == "":
		save_name = _default_name
	if _selected_path == "":
		_finish_save(save_name, "")
	else:
		_confirm_overwrite(_selected_path, save_name)


func _confirm_overwrite(path: String, save_name: String) -> void:
	ConfirmDialog.ask(self, tr("Overwrite this save?"),
		tr("The selected save will be replaced with your current progress and saved as \"%s\".") % save_name, [
		{"text": tr("Overwrite"), "style": &"ActionButton", "action": func() -> void: _finish_save(save_name, path)},
		{"text": tr("Cancel"), "cancel": true},
	])


func _finish_save(save_name: String, overwrite_path: String) -> void:
	if SaveManager.save_game(SaveFormat.KIND_MANUAL, save_name, overwrite_path):
		saved.emit()
		queue_free()
	else:
		_say(tr("Saving failed."))


## Klik gdziekolwiek poza zapisami, polem nazwy i przyciskami odznacza wybrany zapis.
func _input(event: InputEvent) -> void:
	if mode != Mode.SAVE or _selected_path == "" or _primary == null:
		return
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_LEFT:
		return
	for child in get_children():
		if child is ConfirmDialog:
			return
	var point := click.position
	if _name_edit.get_global_rect().has_point(point):
		return
	for button in find_children("*", "Button", true, false):
		if (button as Button).is_visible_in_tree() and (button as Button).get_global_rect().has_point(point):
			return
	_select_save(_selected_path, "", false)
