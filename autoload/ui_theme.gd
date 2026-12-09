extends Node
## Wygląd interfejsu: aktualna paleta, styl ramek i akcent. Buduje Theme z palety
## (UiThemeBuilder) i ustawia go na oknie głównym, więc zmiana ustawień od razu zmienia
## całą grę. Kolory w kodzie pobieramy stąd (np. UiTheme.palette.negative), nigdy Color(...).
## Ustawienia są częścią pliku zapisu (personalizacja gracza): to_save_data / apply_save_data.

## Zmiana motywu (paleta, ramki, ustawienia) – przebudowuje się cały interfejs.
signal changed
## Zmiana motywu samej zawartości zakładki (akcent zakładki).
signal tab_theme_changed

const CONFIG_PATH := "res://data/ui/ui_config.tres"

var config: UiConfig
var palette: UiPalette
var frame_style: int = UiThemeBuilder.Frame.THIN
var per_tab_accent: bool = true
## Kolor akcentu motywu: używany wszędzie poza zawartością zakładek (menu, ustawienia,
## ekwipunek, pasek boczny, podpowiedzi).
var accent: Color = Color.WHITE
## Motyw zawartości aktywnej zakładki z jej własnym akcentem. null = bez różnicy względem
## motywu głównego (akcent per zakładka wyłączony albo zakładka nie ma własnego koloru).
var tab_theme: Theme = null

var _active_tab: StringName = &""


func _ready() -> void:
	config = load(CONFIG_PATH) as UiConfig
	palette = config.default_palette
	frame_style = config.default_frame_style
	per_tab_accent = config.default_per_tab_accent
	_apply()


func set_palette(id: StringName) -> void:
	for p in config.palettes:
		if p.id == id:
			palette = p
			_apply()
			return


func set_frame_style(style: int) -> void:
	frame_style = clampi(style, 0, UiThemeBuilder.FRAME_NAMES.size() - 1)
	_apply()


func set_per_tab_accent(enabled: bool) -> void:
	per_tab_accent = enabled
	_apply()


func to_save_data() -> Dictionary:
	return {"palette": str(palette.id), "frame_style": frame_style, "per_tab_accent": per_tab_accent}


## Brakujące lub nieznane wartości zostają bez zmian.
func apply_save_data(data: Dictionary) -> void:
	for p in config.palettes:
		if str(p.id) == str(data.get("palette", "")):
			palette = p
	frame_style = clampi(int(data.get("frame_style", frame_style)), 0, UiThemeBuilder.FRAME_NAMES.size() - 1)
	per_tab_accent = bool(data.get("per_tab_accent", per_tab_accent))
	_apply()


## Wołane przez główną scenę przy zmianie zakładki.
func set_active_tab(id: StringName) -> void:
	_active_tab = id
	_rebuild_tab_theme()


## Motyw dla przycisku zakładki w pasku bocznym (jej kolor w trybie "per tab") albo null.
func tab_button_theme(id: StringName) -> Theme:
	if not per_tab_accent:
		return null
	var tab_accent := palette.accent_for(id)
	if tab_accent == palette.accent:
		return null
	return UiThemeBuilder.build_tab_button_theme(palette, frame_style, tab_accent)


## Kolor akcentu danej zakładki (w trybie "One color" zawsze akcent motywu).
func accent_of(id: StringName) -> Color:
	return palette.accent_for(id) if per_tab_accent else palette.accent


func _tab_accent() -> Color:
	return palette.accent_for(_active_tab) if per_tab_accent else palette.accent


## Akcent zakładki dotyczy tylko jej zawartości: dostaje własny Theme, reszta gry ma motyw główny.
func _rebuild_tab_theme() -> void:
	var tab_accent := _tab_accent()
	if tab_accent == palette.accent:
		tab_theme = null
	else:
		tab_theme = UiThemeBuilder.build(palette, frame_style, tab_accent)
	tab_theme_changed.emit()


func _apply() -> void:
	accent = palette.accent
	get_tree().root.theme = UiThemeBuilder.build(palette, frame_style, accent)
	RenderingServer.set_default_clear_color(palette.background)
	_rebuild_tab_theme()
	changed.emit()
