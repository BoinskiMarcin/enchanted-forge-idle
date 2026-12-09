# Premium (złote monety)

- `premium_config.tres` – nagroda za pierwszego bossa (`boss_reward`), paczki pokazowego sklepu
  (`shop_packs`) i lista ulepszeń (`upgrades`; kolejność = kolejność kafelków w sekcji).
- `upgrades/*.tres` – jedno ulepszenie (typ `PremiumUpgrade`):
  - `kind`: STAT (bonus % na samym końcu, `stat` + `per_level`), FEATURE (QoL, jednorazowe),
    BACKPACK_COLUMNS (każdy poziom = +1 kolumna plecaka).
  - `costs`: cena każdego kolejnego poziomu; liczba pozycji = liczba poziomów.
  - `icon`: tekstura kafelka (bez niej pokazuje się `glyph`).
- Nowe ulepszenie statystyki: nowy plik .tres + wpis w `upgrades`. Nowa funkcja QoL wymaga
  jeszcze sprawdzenia `PremiumSystem.has(&"id")` w miejscu, którego dotyczy.
- Monety i poziomy są w zapisie gry (sekcja `premium`). Stary zapis dostaje monety za bossów,
  których gracz już pokonał.
