class_name SaveConfig
extends Resource
## Ustawienia systemu zapisu (data/save/save_config.tres). Cała konfiguracja w jednym miejscu.

## Katalog z zapisami; każdy slot to podkatalog slot_1, slot_2...
@export var save_root: String = "user://saves"
@export var slot_count: int = 3
## Co ile sekund gra zapisuje się automatycznie (0 = wyłączone).
@export var autosave_interval_sec: float = 60.0
## Ile automatycznych zapisów zostaje w slocie (starsze są usuwane, ręczne nigdy).
@export var autosave_keep: int = 5
## Limit ręcznych zapisów w slocie (0 = bez limitu). Po przekroczeniu zapis jest blokowany.
@export var manual_keep: int = 0
