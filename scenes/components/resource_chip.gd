extends HBoxContainer
## Mały element [ikona + liczba]. Bez ikony pokazuje kolorowy kwadrat (placeholder).
## Nazwa jest w podpowiedzi (tooltip), bo na pasku zostaje tylko ikona i liczba.

@onready var _icon: TextureRect = %Icon
@onready var _swatch: ColorRect = %Swatch
@onready var _label: Label = %Label


## Wywołać po dodaniu do drzewa sceny.
func setup(icon: Texture2D, placeholder_color: Color, display_name: String, text: String = "") -> void:
	_icon.texture = icon
	_icon.visible = icon != null
	_swatch.color = placeholder_color
	_swatch.visible = icon == null
	tooltip_text = display_name
	set_text(text)


## Pusty tekst ukrywa liczbę (np. dla schematów, które się nie sumują).
func set_text(text: String) -> void:
	_label.text = text
	_label.visible = not text.is_empty()
