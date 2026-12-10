class_name ItemConfig
extends Resource
## Liczby balansu ekwipunku, craftingu i ulepszania w jednym miejscu.
## Edytowane w Inspektorze: data/config/item_config.tres

@export_group("Plecak")
@export var backpack_columns: int = 10
@export var backpack_rows: int = 4

@export_group("Wygląd slotów")
## Bok slotu w pikselach. Ikona w środku ma stały rozmiar, więc większy slot = większy odstęp od krawędzi.
@export var slot_size: int = 52
## Odstęp między slotami (poziomo i pionowo).
@export var slot_spacing: int = 2

@export_group("Crafting")
## typ przedmiotu -> koszt na +0 w materiale przedmiotu (przed współczynnikiem materiału).
@export var craft_base_costs: Dictionary = {}

@export_group("Ulepszanie")
@export var max_upgrade_level: int = 10
## Bonus do statystyk bazowych za każdy poziom (addytywnie: +10 = +100%).
@export var upgrade_bonus_per_level: float = 0.1
## Koszt ulepszenia = koszt craftingu * factor * multiplier^(aktualny poziom ulepszenia).
@export var upgrade_cost_factor: float = 0.5
@export var upgrade_cost_multiplier: float = 1.3
## Szansa sukcesu przy próbie ulepszenia Z danego poziomu (indeks = poziom: +0->+1, +1->+2...).
@export var upgrade_success_chances: PackedFloat32Array = PackedFloat32Array([1.0, 0.9, 0.8, 0.7, 0.6, 0.5, 0.4, 0.3, 0.2, 0.1])
## Od tego poziomu nieudane ulepszenie może obniżyć poziom o 1.
@export var downgrade_from_level: int = 7
@export var downgrade_chance: float = 0.5
## Opcjonalne wzmocnienia ulepszania (odblokowane funkcją "upgrade_boosts", poziom w combat_config).
## Wzmocnienie szansy: dodaje punkty procentowe do szansy sukcesu (max 100%).
@export var boost_chance_bonus: float = 0.2
@export var boost_chance_cost_mult: float = 1.5
## Ochrona przed downgrade: szansa na obniżenie poziomu mnożona przez ten czynnik (0.5 = połowa).
@export var boost_downgrade_factor: float = 0.5
@export var boost_downgrade_cost_mult: float = 1.25

@export_group("Puste sloty")
## Podpowiedź w pustym slocie założonym: typ przedmiotu (sword, shield, helmet, armor, pants,
## boots, amulet, ring) -> Texture2D. Bez wpisu slot pokazuje skrót tekstowy.
@export var empty_slot_icons: Dictionary = {}

@export_group("Enchanting")
## Materiał, którym płaci się za enchanting. Zmiana = podmiana id (i pliku w data/materials/).
@export var enchant_material_id: String = "arcane_dust"
## Koszt dodania jednego affixa. Przelosowanie kompletu kosztuje: ten koszt * liczba affixów.
@export var enchant_add_cost: int = 5
## Opcje przelosowania (funkcja "enchant_options"): działają tylko przy losowaniu kompletu.
## Mnożniki kosztu (łączą się mnożeniem).
@export var enchant_side_cost_mult: float = 2.0
@export var enchant_skip_tier_cost_mult: float = 1.5
## Najniższy tier przy włączonym "skip lowest tier" (2 = wykluczony T1).
@export var enchant_skip_tier_min: int = 2

@export_group("Salvage")
## Jaka część łącznego kosztu przedmiotu wraca po jego rozbiciu (0.5 = 50%, zaokrąglone w dół).
@export_range(0.0, 1.0, 0.05) var salvage_refund: float = 0.5

@export_group("Zawartość")
## Wszystkie definicje przedmiotów (ItemDefinition).
@export var items: Array = []


## Wszystkie definicje affixów (AffixDefinition, data/affixes/).
@export var affixes: Array = []


func get_affix(id: String) -> AffixDefinition:
	for entry in affixes:
		var affix := entry as AffixDefinition
		if affix != null and affix.id == id:
			return affix
	return null


func backpack_capacity() -> int:
	return backpack_columns * backpack_rows


func get_item(id: String) -> ItemDefinition:
	for entry in items:
		var def := entry as ItemDefinition
		if def != null and def.id == id:
			return def
	return null
