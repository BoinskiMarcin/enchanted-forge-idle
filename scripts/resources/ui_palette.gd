class_name UiPalette
extends Resource
## Paleta kolorów interfejsu. Cała gra używa nazw (np. "accent", "negative"), nigdy
## konkretnych wartości, więc zmiana palety zmienia wygląd całego UI.
## Nowa skórka = nowy plik .tres tego typu + wpis w data/ui/ui_config.tres.

@export var id: StringName
@export var display_name: String = ""

@export_group("Powierzchnie")
## Tło okna (za wszystkim).
@export var background: Color = Color("14161B")
## Zwykły panel / karta.
@export var panel: Color = Color("1C1F26")
## Podniesiony element (przyciski, aktywne zakładki).
@export var panel_raised: Color = Color("252932")
## Wklęsły element (sloty, paski, boczny pasek).
@export var panel_inset: Color = Color("101217")
@export var border: Color = Color("3A3F4B")
## Obrys w stylu "Heavy" (prawie czarny).
@export var border_strong: Color = Color("0A0B0E")

@export_group("Tekst")
@export var text: Color = Color("E6E2D6")
@export var text_dim: Color = Color("9A9684")
## Tekst na tle koloru akcentu (przyciski akcji).
@export var text_on_accent: Color = Color("1A1408")

@export_group("Akcent")
@export var accent: Color = Color("E0A43A")
## Akcent dla konkretnych zakładek (id zakładki -> kolor); brak wpisu = zwykły akcent.
@export var tab_accents: Dictionary = {}

@export_group("Kolory znaczeniowe")
## Gracz, sukces, wystarczające środki.
@export var positive: Color = Color("4FB36A")
## Wróg, porażka, brak środków.
@export var negative: Color = Color("D9534F")
## Boss, ostrzeżenie, premium.
@export var warning: Color = Color("EBC04B")
@export var info: Color = Color("4A90D9")
## Magia: enchanting, affixy.
@export var magic: Color = Color("8A6BD6")


func accent_for(tab_id: StringName) -> Color:
	return tab_accents.get(tab_id, accent)
