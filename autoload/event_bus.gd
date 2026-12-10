extends Node
## Globalna szyna zdarzeń. Tylko sygnały, bez żadnej logiki.
## Systemy emitują, UI i inne systemy nasłuchują – nie znają się nawzajem.

# --- Progresja ---
@warning_ignore("unused_signal")
signal level_changed(level: int)
@warning_ignore("unused_signal")
signal highest_level_unlocked(level: int)
## kills = zabójstwa na bieżącym poziomie, needed = ile trzeba do ukończenia poziomu.
@warning_ignore("unused_signal")
signal kills_changed(kills: int, needed: int)
@warning_ignore("unused_signal")
signal level_demoted(from_level: int, to_level: int, reason: StringName)
@warning_ignore("unused_signal")
signal auto_progress_changed(enabled: bool)

# --- Walka ---
## info: słownik z danymi walki (patrz CombatManager._build_info).
@warning_ignore("unused_signal")
signal fight_started(info: Dictionary)
@warning_ignore("unused_signal")
signal hp_changed(is_player: bool, hp: float, max_hp: float)
@warning_ignore("unused_signal")
signal damage_dealt(to_player: bool, amount: float)
@warning_ignore("unused_signal")
signal boss_time_changed(time_left: float, time_limit: float)
## reason: &"killed", &"died" lub &"boss_timeout"
@warning_ignore("unused_signal")
signal fight_paused(reason: StringName, duration: float)
@warning_ignore("unused_signal")
signal monster_killed(level: int, loot: Dictionary)
@warning_ignore("unused_signal")
signal player_died(consecutive_deaths: int)
@warning_ignore("unused_signal")
signal deaths_changed(count: int, limit: int)
@warning_ignore("unused_signal")
signal boss_failed(level: int)

# --- Zasoby i odblokowania ---
@warning_ignore("unused_signal")
signal materials_changed(id: String, amount: int)
@warning_ignore("unused_signal")
signal schematic_unlocked(id: String)

@warning_ignore("unused_signal")
signal feature_unlocked(id: String)
## Gracz zmienił opcje craftingu (wzmocnienia ulepszania / opcje enchantingu).
signal craft_options_changed
## Zmiana stanu Premium (monety albo poziomy ulepszeń).
@warning_ignore("unused_signal")
signal premium_changed
## Gracz dostał monety za pierwszego bossa: amount, poziom bossa.
@warning_ignore("unused_signal")
signal premium_coins_earned(amount: int, boss_level: int)
## Plecak zmienił rozmiar (kolumny Premium) – pasek ekwipunku buduje siatkę od nowa.
@warning_ignore("unused_signal")
signal backpack_resized

# --- Ekwipunek ---
## Zmienił się zestaw ZAŁOŻONYCH przedmiotów. Walka resetuje się po tym sygnale.
@warning_ignore("unused_signal")
signal equipment_changed()
## Zmieniło się cokolwiek w plecaku lub slotach (UI odświeża sloty).
@warning_ignore("unused_signal")
signal inventory_changed()
## Zmienił się konkretny przedmiot (np. poziom ulepszenia).
@warning_ignore("unused_signal")
signal item_changed(uid: int)
@warning_ignore("unused_signal")
signal item_crafted(uid: int)
## result: &"success", &"failed" lub &"downgraded"
@warning_ignore("unused_signal")
signal item_upgraded(uid: int, result: StringName, new_level: int)
@warning_ignore("unused_signal")
signal item_enchanted(uid: int, rerolled: bool)
@warning_ignore("unused_signal")
signal item_salvaged(uid: int, refund: Dictionary)
@warning_ignore("unused_signal")
signal player_stats_changed(info: Dictionary)
## Komunikat dla gracza o nieudanej operacji (&"backpack_full", &"wrong_slot").
@warning_ignore("unused_signal")
signal inventory_notice(code: StringName)

# --- Interfejs ---
@warning_ignore("unused_signal")
signal active_tab_changed(id: StringName)
## Gracz kliknął przedmiot na pasku ekwipunku (0 = zaznaczenie wyczyszczone).
@warning_ignore("unused_signal")
signal item_selected(uid: int)
@warning_ignore("unused_signal")
signal attack_blocked(to_player: bool)
@warning_ignore("unused_signal")
signal attack_dodged(to_player: bool)
