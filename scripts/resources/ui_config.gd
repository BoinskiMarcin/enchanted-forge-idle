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
