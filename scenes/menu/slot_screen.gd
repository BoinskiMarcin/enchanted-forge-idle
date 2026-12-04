class_name SlotScreen
extends Control
## Wybór slotu: tryb NEW (nowa gra, z potwierdzeniem nadpisania) albo LOAD (Continue = najnowszy
## zapis, Load save = lista wszystkich zapisów slotu, Import = dodanie pliku do slotu).
## Z listy zapisów można też wczytać, wyeksportować i usunąć pojedynczy zapis.

enum Mode { NEW, LOAD }

var mode: int = Mode.NEW
var _body: VBoxContainer
var _status: Label
var _file_dialog: FileDialog
var _pending_slot: int = 0
var _pending_save_path: String = ""


func setup(p_mode: int) -> SlotScreen:
	mode = p_mode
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
	back.theme_type_variation = &"TabButton"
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
		var list := _button(tr("Load save"), &"TabButton", func() -> void: _show_saves(slot))
		list.disabled = saves.is_empty()
		row.add_child(list)
		row.add_child(_button(tr("Import"), &"TabButton", func() -> void: _begin_import(slot)))
	return panel


func _button(text: String, style: StringName, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.theme_type_variation = style
	button.custom_minimum_size = Vector2(130, 44)
	button.pressed.connect(action)
	return button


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
	_footer(tr("Back"), _show_slots)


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
	title.text = (tr("Autosave") if entry["kind"] == SaveFormat.KIND_AUTO else tr("Manual save")) \
		if entry["valid"] else tr("Damaged file")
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
	var export_button := _button(tr("Export"), &"TabButton", func() -> void: _begin_export(path))
	export_button.custom_minimum_size = Vector2(90, 40)
	export_button.disabled = not entry["valid"]
	row.add_child(export_button)
	var delete_button := _button(tr("Delete"), &"TabButton", func() -> void: _on_delete(slot, path))
	delete_button.custom_minimum_size = Vector2(90, 40)
	row.add_child(delete_button)
	return panel


func _on_load(slot: int, path: String) -> void:
	var error := SaveManager.start_load(slot, path)
	if error != "":
		_say(error)


func _on_delete(slot: int, path: String) -> void:
	ConfirmDialog.ask(self, tr("Delete this save?"), tr("This cannot be undone."), [
		{"text": tr("Delete"), "style": &"ActionButton", "action": func() -> void:
			SaveStore.delete_save(path)
			if SaveManager.list_saves(slot).is_empty():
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
