class_name PremiumUpgrade
extends Resource
## Jedno ulepszenie premium (kafelek w zakładce Premium).
## Nowe ulepszenie = nowy plik .tres tego typu + wpis w PremiumConfig.upgrades.
## Liczba poziomów = długość `costs` (cena każdego kolejnego poziomu w złotych monetach).

enum Kind {
	STAT, ## trwały bonus % do statystyki, liczony na samym końcu (PremiumSystem.apply_final)
	FEATURE, ## jednorazowa funkcja (QoL), sprawdzana przez PremiumSystem.has(id)
	BACKPACK_COLUMNS, ## każdy poziom dodaje kolumnę do plecaka (kolumna * liczba wierszy slotów)
}

@export var id: StringName
@export var display_name: String
## Opis w podpowiedzi i (dla funkcji) na kafelku.
@export_multiline var description: String
## Ikona kafelka; bez niej kafelek pokazuje `glyph` (placeholder do czasu grafik).
@export var icon: Texture2D
@export var glyph: String = "?"
## Krótki opis na kafelku funkcji (kafelki statystyk pokazują wartość bonusu).
@export var short_text: String = ""
@export var kind: Kind = Kind.STAT
## Dla STAT: damage, max_hp, armor, attack_speed, hp_regen, block_rating, dodge_rating, loot.
@export var stat: StringName
## STAT: ułamek na poziom (0.02 = +2%). BACKPACK_COLUMNS: kolumn na poziom.
@export var per_level: float = 0.02
@export var costs: PackedInt32Array = PackedInt32Array([5, 5, 5, 5, 5])


func max_level() -> int:
	return costs.size()
