class_name UiConfig
extends Resource
## Lista skórek (palet) dostępnych w grze i domyślne ustawienia wyglądu.
## Plik: data/ui/ui_config.tres.

@export var palettes: Array[UiPalette] = []
@export var default_palette: UiPalette
## Styl ramek: 0 = Thin, 1 = Raised, 2 = Heavy (UiThemeBuilder.Frame).
@export_enum("Thin", "Raised", "Heavy") var default_frame_style: int = 0
## Czy aktywna zakładka zmienia kolor akcentu (np. kuźnia bursztynowa, enchanting fioletowy).
@export var default_per_tab_accent: bool = true


# ---------- Menu główne ----------
## Tło menu (16:9, najlepiej 2560×1440). Wypełnia ekran bez zniekształceń (przycina brzegi).
## Puste = kolor tła z motywu.
@export var menu_background: Texture2D
## Logo nad przyciskami (przezroczysty PNG). Puste = tytuł jako tekst.
@export var menu_logo: Texture2D
## Szerokość logo w pikselach bazowego ekranu 1280×720 (wysokość wynika z proporcji, max 220 px).
@export var menu_logo_width: int = 520
## Przyciemnienie tła (0 = brak, 1 = czarne), żeby przyciski były czytelne.
@export_range(0.0, 1.0, 0.05) var menu_dim: float = 0.3
## Siła winiety (ciemniejsze brzegi), 0 = brak.
@export_range(0.0, 1.0, 0.05) var menu_vignette: float = 0.5
## Dodatkowy odstęp między logo a przyciskami (przycisków w dół), w pikselach.
@export var menu_buttons_offset: int = 40
## Szerokość kolumny przycisków.
@export var menu_button_width: int = 340
## Panel pod przyciskami: bez panelu, półprzezroczysty albo nieprzezroczysty.
@export_enum("None", "Translucent", "Opaque") var menu_panel_mode: int = 1
