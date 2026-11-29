class_name AffixDefinition
extends Resource
## Definicja affixa (prefix/suffix) dla przedmiotów. Jeden plik .tres na affix w data/affixes/.
## Wszystkie liczby balansu są tutaj: baza, przyrost z tierem, krok zaokrąglenia, waga.
##
## Widełki tieru t: od baza * przyrost^(t-1) do tuż przed początkiem kolejnego tieru
## (baza * przyrost^t minus krok). Wartość jest losowana z tych widełek co "krok".

enum Kind { PREFIX, SUFFIX }
## LOCAL = zmienia statystykę tego przedmiotu, GLOBAL = statystykę gracza.
enum Scope { LOCAL, GLOBAL }
## ADDED = dodaje wartość (flat), INCREASED = zwiększa statystykę o % (sumuje się addytywnie).
enum Mode { ADDED, INCREASED }

@export var id: String
## Szablon tekstu (angielski, klucz tłumaczenia), %s = wartość, np. "+%s increased Item Damage".
@export var display_text: String
@export var kind: Kind = Kind.PREFIX
@export var scope: Scope = Scope.GLOBAL
@export var mode: Mode = Mode.ADDED
## Statystyka: damage (min i max naraz), attack_speed, armor, max_hp, hp_regen, block_rating,
## crit_chance, crit_multiplier, dodge_rating, life_leech, boss_damage, move_speed, loot_bonus.
@export var stat: String
## Wartość podawana w procentach (8 = 8%) i przeliczana na ułamek 0.08 przy liczeniu.
@export var value_is_percent: bool = false
## Typy przedmiotów (sword, shield, helmet, armor, pants, boots, amulet, ring), do których można dodać affix.
@export var allowed_types: PackedStringArray = PackedStringArray()

@export_group("Tiery")
## Najniższy tier, od którego affix może się pojawić.
@export var start_tier: int = 1
## Dolna granica tieru 1.
@export var base_value: float = 1.0
## Mnożnik początku kolejnego tieru.
@export var tier_growth: float = 1.5
## Granulacja wartości (0.5 = wartości co pół, 1 = całkowite).
@export var step: float = 1.0
## Waga przy losowaniu (większa = częściej).
@export var weight: float = 100.0


## Widełki wartości dla tieru (x = min, y = max).
func tier_range(tier: int) -> Vector2:
	var low := snappedf(base_value * pow(tier_growth, tier - 1), step)
	var high := snappedf(base_value * pow(tier_growth, tier), step) - step
	return Vector2(low, maxf(high, low))


## Wartość w jednostce używanej w obliczeniach (procenty -> ułamek).
func scaled(value: float) -> float:
	return value / 100.0 if value_is_percent else value


func format_value(value: float) -> String:
	var text := ("%.2f" % value).rstrip("0").rstrip(".")
	return text + "%" if value_is_percent else text


func text(value: float) -> String:
	return TranslationServer.translate(display_text) % format_value(value)


## Statystyki przedmiotu/gracza, których dotyczy affix ("damage" = minimum i maksimum).
static func stat_keys(stat_name: String) -> PackedStringArray:
	if stat_name == "damage":
		return PackedStringArray(["damage_min", "damage_max"])
	return PackedStringArray([stat_name])


## Szablon bez wartości, np. "+# increased Item Damage" (lista możliwych affixów).
func template_text() -> String:
	return TranslationServer.translate(display_text) % "#"


## Widełki dostępnych tierów, od najlepszego: ["T3 18–26%", "T2 12–17%", ...].
func range_text(max_tier: int) -> PackedStringArray:
	var parts := PackedStringArray()
	for tier in range(max_tier, start_tier - 1, -1):
		var r := tier_range(tier)
		var suffix := "%" if value_is_percent else ""
		parts.append("T%d  %s–%s%s" % [tier, _num(r.x), _num(r.y), suffix])
	return parts


static func _num(value: float) -> String:
	return ("%.2f" % value).rstrip("0").rstrip(".")
