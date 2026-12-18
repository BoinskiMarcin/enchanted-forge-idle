# Grafiki – gdzie co podpiąć

Grafikę wrzucasz do `assets/...` (PNG/WebP/JPG), a potem przeciągasz ją w pole w Inspektorze
odpowiedniego pliku `.tres`. Brak grafiki = kolorowy placeholder (nic się nie psuje).

| Co | Plik z danymi | Pole |
|---|---|---|
| Przedmiot (slot, tooltip, lista craftingu) | `data/items/*.tres` | `icon` |
| Materiał (chipy z liczbą) | `data/materials/*.tres` | `icon` |
| Schemat | `data/schematics/*.tres` | `icon` |
| Potwór / boss | `data/monsters/*.tres` | `texture` |
| Gracz | `data/config/combat_config.tres` | `player_texture` |
| Tło areny strefy | `data/zones/*.tres` | `background` |
| Ikona zakładki | `data/tabs/*.tres` | `icon` |
| Tło menu głównego | `data/ui/ui_config.tres` | `menu_background` |
| Logo menu głównego | `data/ui/ui_config.tres` | `menu_logo` |
| Moneta premium | `data/premium/premium_config.tres` | `coin_icon` |

Kolory placeholderów to pola `placeholder_color` w tych samych plikach.

Foldery w `assets/` (items, materials, schematics, monsters, characters, backgrounds, icons, ui, fx, audio)
to tylko porządek – gra nie szuka w nich nic sama.

Wygląd przycisków, paneli i czcionek: patrz `assets/ui/README.md`.
