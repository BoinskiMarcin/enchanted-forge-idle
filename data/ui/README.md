# Wygląd interfejsu

- `palettes/*.tres` – skórki kolorystyczne (typ UiPalette). Kolory mają nazwy znaczeniowe
  (accent, positive, negative, magic…); kod gry nigdy nie wpisuje kolorów na sztywno,
  tylko czyta `UiTheme.palette.<nazwa>`.
- `ui_config.tres` – lista skórek dostępnych w grze i ustawienia domyślne
  (skórka, styl ramek, akcent per zakładka).
- Nowa skórka: skopiuj istniejący plik palety, zmień kolory i `id`, dodaj do `palettes`
  w `ui_config.tres`. Pojawi się w Settings.
- Wygląd przycisków, paneli, zakładek i pasków definiuje jedno miejsce:
  `scripts/ui/ui_theme_builder.gd`. Zmiana stylu (np. promień rogów) zmienia całą grę.
- Po zmianie buildera albo domyślnej palety uruchom, żeby edytor pokazywał ten sam wygląd:
  `godot --headless --path . -s tools/bake_theme.gd` (zapisuje assets/ui/ui_theme.tres).

## Menu główne (tło, logo, panel)
Wszystko w `data/ui/ui_config.tres` (sekcja "Menu główne" w Inspektorze):
- `menu_background` – tło 16:9 (najlepiej 2560×1440), wypełnia ekran bez zniekształceń (przycina brzegi).
  Ważne elementy trzymaj w środkowej części kadru. Obecnie tymczasowo `assets/scenes/forest.png`.
- `menu_logo` – przezroczysty PNG nad przyciskami (np. `assets/ui/menu_logo.png`). Puste = tytuł tekstem.
  `menu_logo_width` to szerokość w pikselach ekranu 1280×720 (wysokość max 220 px).
- `menu_dim` (przyciemnienie tła) i `menu_vignette` (ciemniejsze brzegi) – czytelność przycisków.
- `menu_buttons_offset` – dodatkowy odstęp między logo a przyciskami (przyciski niżej).
- `menu_button_width` – szerokość kolumny przycisków.
- `menu_panel_mode` – panel pod przyciskami: 0 = brak, 1 = półprzezroczysty, 2 = nieprzezroczysty.
