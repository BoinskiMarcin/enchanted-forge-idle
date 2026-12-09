class_name ConfirmDialog
extends Control
## Okno z pytaniem i kilkoma przyciskami. Użycie:
##   ConfirmDialog.ask(host, "Title", "Message", [
##       {"text": "Yes", "style": &"ActionButton", "action": func(): ...},
##       {"text": "Cancel", "cancel": true}])
## Opcjonalnie: "row" (numer wiersza przycisków, domyślnie 0) i "height" (wysokość przycisku, domyślnie 40).
## Opcja z "cancel": true jest też wywoływana klawiszem Esc. Kliknięcie w tło niczego nie robi.

var _cancel_action: Callable = Callable()
var _has_cancel: bool = false


static func ask(host: Node, title: String, message: String, options: Array) -> ConfirmDialog:
	var dialog := ConfirmDialog.new()
	host.add_child(dialog)
	dialog._build(title, message, options)
	return dialog


func _build(title_text: String, message: String, options: Array) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.65)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var panel := PanelContainer.new()
	panel.theme_type_variation = &"CardPanel"
	panel.custom_minimum_size = Vector2(520, 0)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	var title := Label.new()
	title.text = title_text
	title.theme_type_variation = &"TitleLabel"
	box.add_child(title)
	var body := Label.new()
	body.text = message
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(body)
	var rows: Dictionary = {}
	for option in options:
		var row_index: int = option.get("row", 0)
		if not rows.has(row_index):
			var new_row := HBoxContainer.new()
			new_row.add_theme_constant_override("separation", 8)
			rows[row_index] = new_row
		var row: HBoxContainer = rows[row_index]
		var button := Button.new()
		button.text = option.get("text", "")
		button.theme_type_variation = option.get("style", &"SecondaryButton")
		button.custom_minimum_size = Vector2(0, option.get("height", 40))
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var action: Callable = option.get("action", Callable())
		button.pressed.connect(func() -> void:
			queue_free()
			if action.is_valid():
				action.call())
		row.add_child(button)
		if option.get("cancel", false):
			_has_cancel = true
			_cancel_action = action
	var row_keys := rows.keys()
	row_keys.sort()
	for key in row_keys:
		box.add_child(rows[key])


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and _has_cancel:
		get_viewport().set_input_as_handled()
		queue_free()
		if _cancel_action.is_valid():
			_cancel_action.call()
