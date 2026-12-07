class_name SegmentedControl
extends HBoxContainer
## Rząd przycisków-segmentów: wybrany jest podświetlony (zamiast listy rozwijanej z kropkami).
## Opcjonalnie pod nazwą pokazuje próbki kolorów (np. podgląd palety).

signal selected(index: int)

var _group := ButtonGroup.new()
var _buttons: Array[Button] = []


func _init() -> void:
	add_theme_constant_override("separation", 6)


## labels: napisy segmentów; swatches: opcjonalnie tablica tablic kolorów (po jednej na segment).
func setup(labels: Array, swatches: Array = []) -> SegmentedControl:
	for i in labels.size():
		var button := Button.new()
		button.theme_type_variation = &"SegmentButton"
		button.toggle_mode = true
		button.button_group = _group
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.focus_mode = Control.FOCUS_NONE
		if swatches.size() > i:
			_add_swatches(button, str(labels[i]), swatches[i])
		else:
			button.text = str(labels[i])
		button.pressed.connect(func() -> void: selected.emit(i))
		add_child(button)
		_buttons.append(button)
	return self


func select(index: int) -> void:
	# set_pressed_no_signal nie odznacza reszty grupy, więc robimy to ręcznie.
	for i in _buttons.size():
		_buttons[i].set_pressed_no_signal(i == index)


## Próbki nad nazwą; przycisk ma wtedy pustą treść, a zawartość rysują dzieci (myszy nie łapią).
func _add_swatches(button: Button, text: String, colors: Array) -> void:
	button.custom_minimum_size = Vector2(0, 62)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 6)
	button.add_child(box)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 3)
	box.add_child(row)
	for color in colors:
		var chip := ColorRect.new()
		chip.color = color
		chip.custom_minimum_size = Vector2(18, 10)
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(chip)
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(label)


## Wygasza segment (np. opcja chwilowo nie działa). Wybór zostaje, można go też kliknąć.
func set_dimmed(index: int, dimmed: bool) -> void:
	if index >= 0 and index < _buttons.size():
		_buttons[index].modulate = Color(1, 1, 1, 0.5) if dimmed else Color.WHITE
