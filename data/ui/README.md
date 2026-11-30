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
