class_name PaddedScroll
extends ScrollContainer
## Wspólna przewijana lista: bez przewijania poziomego, z zapasem po prawej, żeby pasek
## przewijania nie dotykał przycisków. Minimalna wysokość to 0, więc lista nigdy nie
## rozpycha rodzica – przewija się sama.

## Zapas po prawej = szerokość paska (patrz UiThemeBuilder) + odstęp.
const PAD_RIGHT: int = 16


func _init() -> void:
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	size_flags_vertical = Control.SIZE_EXPAND_FILL


func _ready() -> void:
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED


## Tworzy listę z zawartością w środku (zawartość dostaje zapas po prawej).
static func wrap(content: Control) -> PaddedScroll:
	var scroll := PaddedScroll.new()
	var pad := MarginContainer.new()
	pad.name = "Pad"
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_right", PAD_RIGHT)
	scroll.add_child(pad)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_child(content)
	return scroll
