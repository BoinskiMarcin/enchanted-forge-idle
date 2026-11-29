class_name ItemDefinition
extends Resource
## Definicja przedmiotu = typ + materiał + bazowe statystyki (+0). Jeden plik na każdą parę.
## Konkretny przedmiot gracza to ItemInstance (uid, id tej definicji, poziom ulepszenia).
## Na później (enchanty): maks. liczba prefixów/suffixów i maks. tier wynikną z materiału.

@export var id: String ## np. "copper_sword" – nie zmieniać po wydaniu (zapis gry się do niego odwołuje)
## Pełna nazwa po angielsku, np. "Copper Sword" (klucz tłumaczenia). Zapisana jawnie,
## bo składanie "materiał + typ" psuje się przy tłumaczeniu (szyk i odmiana).
@export var display_name: String
## Jeden z ItemTypes: sword, shield, helmet, armor, pants, boots, amulet, ring.
@export var type: String
## Materiał, z którego jest zrobiony. W nim płaci się za crafting i ulepszanie.
@export var material_id: String = "copper_ore"
## Ikona. Opcjonalna – bez niej kolorowy placeholder.
@export var icon: Texture2D
@export var placeholder_color: Color = Color.GRAY

## Statystyki bazowe na +0. Klucze:
## damage_min, damage_max, attack_speed (miecz), armor, block_rating (liczba; szansa zależy od strefy),
## max_hp, hp_regen (HP na sekundę).
@export var stats: Dictionary = {}
## Statystyki, które NIE rosną z ulepszeniami (np. szybkość ataku miecza).
@export var unscaled_stats: PackedStringArray = PackedStringArray()


func get_icon() -> Texture2D:
	return icon
