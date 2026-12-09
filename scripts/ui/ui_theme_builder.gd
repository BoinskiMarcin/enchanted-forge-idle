class_name UiThemeBuilder
extends RefCounted
## Buduje cały motyw interfejsu (Theme) z palety. Jedyne miejsce, które wie, jak wyglądają
## przyciski, panele, zakładki, paski itd. Nie zależy od autoloadów, więc można go użyć
## także w narzędziu tools/bake_theme.gd (zapis do assets/ui/ui_theme.tres).
##
## Warianty typów (theme_type_variation) używane w scenach:
##   PanelContainer: CardPanel, InsetPanel, TranslucentPanel, ItemSlotPanel,
##                   SidebarPanel, TopBarPanel, BottomBarPanel,
##                   UnitCardPlayer/Enemy/Boss, UnitNameBarPlayer/Enemy/Boss
##   Button:         ActionButton, PremiumButton, TabButton, SecondaryButton, SegmentButton, ToggleButton,
##                   PremiumTile (szara ramka), PremiumTileOwned (ramka w kolorze akcentu)
##   ProgressBar:    HpBar, EnemyBar, BossBar
##   Label:          TitleLabel, HeaderLabel, DimLabel, PositiveLabel, NegativeLabel, WarningLabel

## Styl ramek: Thin = cienki obrys, Raised = "wypukłe" przyciski z grubszym dołem,
## Heavy = gruby ciemny obrys (jak w NGU Idle).
enum Frame { THIN, RAISED, HEAVY }
const FRAME_NAMES: Array[String] = ["Thin", "Raised", "Heavy"]

const RADIUS := 4
const FONT_SIZE := 16


static func build(p: UiPalette, frame: int, accent: Color) -> Theme:
	var t := Theme.new()
	t.default_font_size = FONT_SIZE
	_labels(t, p, accent)
	_panels(t, p, frame)
	_buttons(t, p, frame, accent)
	_tabs(t, p, frame, accent)
	_premium_tiles(t, p, frame, accent)
	_bars(t, p, frame)
	_scroll_and_misc(t, p, frame, accent)
	return t


# ---------- Pomocnicze ----------

static func _edge(p: UiPalette, frame: int) -> Color:
	return p.border_strong if frame == Frame.HEAVY else p.border


## Podstawowy prostokąt. opts: raised, pressed (tylko styl Raised), margins (Vector4 l,t,r,b),
## sides (Vector4i szerokości obrysu l,t,r,b), radius.
static func _box(bg: Color, border: Color, frame: int, opts: Dictionary = {}) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(2 if frame == Frame.HEAVY else 1)
	s.set_corner_radius_all(opts.get("radius", 3 if frame == Frame.HEAVY else RADIUS))
	var m: Vector4 = opts.get("margins", Vector4(12, 6, 12, 6))
	if opts.get("raised", false) and frame == Frame.RAISED:
		s.border_width_bottom = 1 if opts.get("pressed", false) else 3
		if opts.get("pressed", false):
			m.y += 1.0
			m.w -= 1.0
	if opts.has("sides"):
		var w: Vector4i = opts["sides"]
		s.border_width_left = w.x
		s.border_width_top = w.y
		s.border_width_right = w.z
		s.border_width_bottom = w.w
	s.content_margin_left = m.x
	s.content_margin_top = m.y
	s.content_margin_right = m.z
	s.content_margin_bottom = m.w
	return s


## Przycisk zakładki w bocznym pasku: zawsze widoczna ramka, najechany ma ramkę w akcencie,
## aktywny jest podświetlony (akcentowa ramka i wypełnienie).
static func _tab_button(t: Theme, p: UiPalette, frame: int, accent: Color) -> void:
	var edge := _edge(p, frame)
	var margins := Vector4(14, 8, 10, 8)
	_variation(t, &"TabButton", &"Button")
	var normal := _box(Color(p.panel_inset, 0.7), edge, frame, {"radius": 3, "margins": margins})
	var hover := _box(p.panel, Color(accent, 0.7), frame, {"radius": 3, "margins": margins})
	var active := _box(Color(accent, 0.28), accent, frame, {"radius": 3, "sides": Vector4i(2, 2, 2, 2), "margins": margins})
	_button_styles(t, "TabButton", normal, hover, active, normal)
	t.set_stylebox("hover_pressed", "TabButton", _box(Color(accent, 0.36), accent, frame, {"radius": 3, "sides": Vector4i(2, 2, 2, 2), "margins": margins}))
	_button_colors(t, "TabButton", p.text_dim, p.text, p.text, Color(p.text_dim, 0.5))
	t.set_constant("h_separation", "TabButton", 10)
	t.set_constant("icon_max_width", "TabButton", 32)


## Kafelki ulepszeń Premium: nieulepszony ma szarą ramkę, ulepszony (dowolny poziom) ramkę w akcencie.
static func _premium_tiles(t: Theme, p: UiPalette, frame: int, accent: Color) -> void:
	var m := Vector4(10, 8, 10, 8)
	var sides := Vector4i(2, 2, 2, 2)
	_variation(t, &"PremiumTile", &"Button")
	var grey := p.border_strong.lerp(p.text_dim, 0.35)
	_button_styles(t, "PremiumTile",
		_box(p.panel_inset, grey, frame, {"sides": sides, "margins": m}),
		_box(p.panel, p.text_dim, frame, {"sides": sides, "margins": m}),
		_box(p.panel, p.text_dim, frame, {"sides": sides, "margins": m}),
		_box(p.panel_inset, grey, frame, {"sides": sides, "margins": m}))
	_button_colors(t, "PremiumTile", p.text, p.text, p.text, p.text_dim)
	_variation(t, &"PremiumTileOwned", &"Button")
	_button_styles(t, "PremiumTileOwned",
		_box(Color(accent, 0.12).blend(Color(p.panel_inset, 0.9)), accent, frame, {"sides": sides, "margins": m}),
		_box(Color(accent, 0.2).blend(Color(p.panel, 0.9)), accent.lightened(0.25), frame, {"sides": sides, "margins": m}),
		_box(Color(accent, 0.2).blend(Color(p.panel, 0.9)), accent.lightened(0.25), frame, {"sides": sides, "margins": m}),
		_box(p.panel_inset, accent, frame, {"sides": sides, "margins": m}))
	_button_colors(t, "PremiumTileOwned", p.text, p.text, p.text, p.text_dim)


## Motyw z samym wariantem TabButton w innym akcencie – dla pojedynczego przycisku zakładki
## (akcent per zakładka); reszta wyglądu dziedziczy z motywu głównego.
static func build_tab_button_theme(p: UiPalette, frame: int, accent: Color) -> Theme:
	var t := Theme.new()
	_tab_button(t, p, frame, accent)
	return t


const SCROLL_WIDTH: int = 12


## Stylebox paska przewijania o szerokości SCROLL_WIDTH; inset zmniejsza rysowany prostokąt
## (uchwyt węższy od ścieżki). Minimalna długość uchwytu to 40 px.
static func _scroll_box(color: Color, inset: int, min_len: float = 0.0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(SCROLL_WIDTH / 2 - inset)
	s.content_margin_left = SCROLL_WIDTH / 2.0
	s.content_margin_right = SCROLL_WIDTH / 2.0
	s.content_margin_top = min_len / 2.0
	s.content_margin_bottom = min_len / 2.0
	s.expand_margin_left = -inset
	s.expand_margin_right = -inset
	s.expand_margin_top = -inset
	s.expand_margin_bottom = -inset
	return s


static func _variation(t: Theme, name: StringName, base: StringName) -> void:
	t.set_type_variation(name, base)


static func _button_styles(t: Theme, type: StringName, normal: StyleBox, hover: StyleBox,
		pressed: StyleBox, disabled: StyleBox) -> void:
	t.set_stylebox("normal", type, normal)
	t.set_stylebox("hover", type, hover)
	t.set_stylebox("pressed", type, pressed)
	t.set_stylebox("hover_pressed", type, pressed)
	t.set_stylebox("disabled", type, disabled)
	t.set_stylebox("focus", type, StyleBoxEmpty.new())


static func _button_colors(t: Theme, type: StringName, normal: Color, hover: Color,
		pressed: Color, disabled: Color) -> void:
	t.set_color("font_color", type, normal)
	t.set_color("font_focus_color", type, normal)
	t.set_color("font_hover_color", type, hover)
	t.set_color("font_pressed_color", type, pressed)
	t.set_color("font_hover_pressed_color", type, pressed)
	t.set_color("font_disabled_color", type, disabled)


# ---------- Etykiety ----------

static func _labels(t: Theme, p: UiPalette, accent: Color) -> void:
	t.set_color("font_color", "Label", p.text)
	t.set_color("default_color", "RichTextLabel", p.text)
	for pair in [[&"DimLabel", p.text_dim], [&"PositiveLabel", p.positive],
			[&"NegativeLabel", p.negative], [&"WarningLabel", p.warning]]:
		_variation(t, pair[0], &"Label")
		t.set_color("font_color", pair[0], pair[1])
	_variation(t, &"TitleLabel", &"Label")
	t.set_font_size("font_size", "TitleLabel", 22)
	_variation(t, &"HeaderLabel", &"Label")
	t.set_font_size("font_size", "HeaderLabel", 14)
	t.set_color("font_color", "HeaderLabel", accent)


# ---------- Panele ----------

static func _panels(t: Theme, p: UiPalette, frame: int) -> void:
	var edge := _edge(p, frame)
	var base := _box(p.panel, edge, frame, {"margins": Vector4(10, 8, 10, 8)})
	t.set_stylebox("panel", "PanelContainer", base)
	t.set_stylebox("panel", "Panel", base)

	_variation(t, &"CardPanel", &"PanelContainer")
	t.set_stylebox("panel", "CardPanel", base)

	_variation(t, &"InsetPanel", &"PanelContainer")
	t.set_stylebox("panel", "InsetPanel", _box(p.panel_inset, edge, frame, {"margins": Vector4(8, 6, 8, 6)}))

	# Karty postaci w walce: ciemne, nieprzezroczyste tło o stałym rozmiarze, obwódka wg roli
	# (gracz zielona, wróg czerwona, boss złota) i pasek z nazwą u góry.
	var roles := {&"Player": p.positive, &"Enemy": p.negative, &"Boss": p.warning}
	for role in roles:
		var color: Color = roles[role]
		var width := 3 if role == &"Boss" else 2
		var card_name := StringName("UnitCard" + role)
		_variation(t, card_name, &"PanelContainer")
		t.set_stylebox("panel", card_name, _box(p.panel_inset.darkened(0.1), color.darkened(0.15), frame,
			{"sides": Vector4i(width, width, width, width), "margins": Vector4(width, width, width, width), "radius": 5}))
		var bar_name := StringName("UnitNameBar" + role)
		_variation(t, bar_name, &"PanelContainer")
		t.set_stylebox("panel", bar_name, _box(color.darkened(0.65), Color(0, 0, 0, 0), frame,
			{"sides": Vector4i(0, 0, 0, 0), "margins": Vector4(8, 5, 8, 5), "radius": 2}))

	# Panel na tle sceny (walka, kuźnia): półprzezroczysty, żeby tło prześwitywało.
	_variation(t, &"TranslucentPanel", &"PanelContainer")
	t.set_stylebox("panel", "TranslucentPanel", _box(Color(p.background, 0.72), Color(edge, 0.9), frame, {"margins": Vector4(10, 8, 10, 8)}))

	_variation(t, &"ItemSlotPanel", &"PanelContainer")
	t.set_stylebox("panel", "ItemSlotPanel", _box(p.panel_inset, edge, frame, {"margins": Vector4(1, 1, 1, 1), "radius": 3}))

	# Pasy przy krawędziach okna: obrys tylko od strony treści.
	_variation(t, &"SidebarPanel", &"PanelContainer")
	t.set_stylebox("panel", "SidebarPanel", _box(p.panel_inset, edge, frame, {"radius": 0, "sides": Vector4i(0, 0, 2 if frame == Frame.HEAVY else 1, 0), "margins": Vector4(8, 8, 8, 8)}))
	_variation(t, &"TopBarPanel", &"PanelContainer")
	t.set_stylebox("panel", "TopBarPanel", _box(p.panel, edge, frame, {"radius": 0, "sides": Vector4i(0, 0, 0, 2 if frame == Frame.HEAVY else 1), "margins": Vector4(12, 5, 12, 5)}))
	_variation(t, &"BottomBarPanel", &"PanelContainer")
	t.set_stylebox("panel", "BottomBarPanel", _box(p.panel, edge, frame, {"radius": 0, "sides": Vector4i(0, 2 if frame == Frame.HEAVY else 1, 0, 0), "margins": Vector4(0, 0, 0, 0)}))


# ---------- Przyciski ----------

static func _buttons(t: Theme, p: UiPalette, frame: int, accent: Color) -> void:
	var edge := _edge(p, frame)
	var raised := p.panel_raised
	# Zwykły przycisk.
	_button_styles(t, "Button",
		_box(raised, edge, frame, {"raised": true}),
		_box(raised.lightened(0.08), accent, frame, {"raised": true}),
		_box(p.panel_inset, accent, frame, {"raised": true, "pressed": true}),
		_box(p.panel, edge, frame))
	_button_colors(t, "Button", p.text, p.text, p.text, Color(p.text_dim, 0.6))

	# Przycisk akcji: wypełniony akcentem.
	_variation(t, &"ActionButton", &"Button")
	var dark := accent.darkened(0.4)
	_button_styles(t, "ActionButton",
		_box(accent, dark, frame, {"raised": true}),
		_box(accent.lightened(0.12), dark, frame, {"raised": true}),
		_box(accent.darkened(0.15), dark, frame, {"raised": true, "pressed": true}),
		_box(p.panel_raised, edge, frame))
	_button_colors(t, "ActionButton", p.text_on_accent, p.text_on_accent, p.text_on_accent, Color(p.text_dim, 0.7))

	# Premium: złoty obrys i ciemne złote wypełnienie.
	_variation(t, &"PremiumButton", &"Button")
	var gold := p.warning
	_button_styles(t, "PremiumButton",
		_box(gold.darkened(0.7), gold, frame, {"raised": true}),
		_box(gold.darkened(0.55), gold.lightened(0.15), frame, {"raised": true}),
		_box(gold.darkened(0.8), gold, frame, {"raised": true, "pressed": true}),
		_box(p.panel, edge, frame))
	_button_colors(t, "PremiumButton", gold.lightened(0.25), gold.lightened(0.4), gold.lightened(0.4), Color(p.text_dim, 0.6))
	t.set_constant("h_separation", "PremiumButton", 10)
	t.set_constant("icon_max_width", "PremiumButton", 32)

	_tab_button(t, p, frame, accent)

	# Przycisk pomocniczy (menu, listy zapisów, okna): zawsze widoczna ramka, po najechaniu akcent.
	_variation(t, &"SecondaryButton", &"Button")
	var menu_m := Vector4(16, 8, 16, 8)
	_button_styles(t, "SecondaryButton",
		_box(p.panel_raised, edge, frame, {"margins": menu_m}),
		_box(p.panel_raised, accent, frame, {"margins": menu_m}),
		_box(Color(accent, 0.3), accent, frame, {"margins": menu_m}),
		_box(p.panel, edge, frame, {"margins": menu_m}))
	_button_colors(t, "SecondaryButton", p.text, p.text, p.text, Color(p.text_dim, 0.5))

	# Segment (wybór jednej opcji z kilku): wybrany ma ciemne wypełnienie w barwie akcentu i obrys.
	_variation(t, &"SegmentButton", &"Button")
	var seg_m := Vector4(14, 8, 14, 8)
	_button_styles(t, "SegmentButton",
		_box(p.panel_inset, edge, frame, {"margins": seg_m}),
		_box(p.panel_raised, edge, frame, {"margins": seg_m}),
		_box(Color(accent, 0.22), accent, frame, {"margins": seg_m}),
		_box(p.panel, edge, frame, {"margins": seg_m}))
	t.set_stylebox("hover_pressed", "SegmentButton", _box(Color(accent, 0.3), accent, frame, {"margins": seg_m}))
	_button_colors(t, "SegmentButton", p.text_dim, p.text, p.text, Color(p.text_dim, 0.5))

	# Przełącznik (włącz/wyłącz): włączony świeci pełnym akcentem.
	_variation(t, &"ToggleButton", &"Button")
	_button_styles(t, "ToggleButton",
		_box(p.panel_inset, edge, frame, {"margins": seg_m}),
		_box(p.panel_raised, accent, frame, {"margins": seg_m}),
		_box(accent, accent.lightened(0.25), frame, {"margins": seg_m}),
		_box(p.panel, edge, frame, {"margins": seg_m}))
	t.set_stylebox("hover_pressed", "ToggleButton", _box(accent.lightened(0.1), accent.lightened(0.25), frame, {"margins": seg_m}))
	_button_colors(t, "ToggleButton", p.text_dim, p.text, p.text_on_accent, Color(p.text_dim, 0.5))
	t.set_color("font_hover_pressed_color", "ToggleButton", p.text_on_accent)

	# CheckButton: bez ramki przycisku (ikona przełącznika z domyślnego motywu).
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		t.set_stylebox(state, "CheckButton", StyleBoxEmpty.new())
	_button_colors(t, "CheckButton", p.text, p.text, p.text, Color(p.text_dim, 0.6))


# ---------- Zakładki (TabContainer) ----------

static func _tabs(t: Theme, p: UiPalette, frame: int, accent: Color) -> void:
	var edge := _edge(p, frame)
	t.set_stylebox("panel", "TabContainer", _box(Color(p.panel_inset, 0.55), edge, frame, {"margins": Vector4(10, 10, 10, 10)}))
	var margins := Vector4(16, 6, 16, 6)
	t.set_stylebox("tab_selected", "TabContainer", _box(p.panel_raised, accent, frame, {"radius": 3, "sides": Vector4i(0, 3, 0, 0), "margins": margins}))
	t.set_stylebox("tab_unselected", "TabContainer", _box(p.panel, edge, frame, {"radius": 3, "margins": margins}))
	t.set_stylebox("tab_hovered", "TabContainer", _box(p.panel_raised.lightened(0.05), edge, frame, {"radius": 3, "margins": margins}))
	t.set_stylebox("tab_disabled", "TabContainer", _box(p.panel, edge, frame, {"radius": 3, "margins": margins}))
	t.set_stylebox("tabbar_background", "TabContainer", StyleBoxEmpty.new())
	t.set_color("font_selected_color", "TabContainer", p.text)
	t.set_color("font_unselected_color", "TabContainer", p.text_dim)
	t.set_color("font_hovered_color", "TabContainer", p.text)
	t.set_color("font_disabled_color", "TabContainer", Color(p.text_dim, 0.5))
	t.set_constant("side_margin", "TabContainer", 0)


# ---------- Paski ----------

static func _bars(t: Theme, p: UiPalette, frame: int) -> void:
	var edge := _edge(p, frame)
	_bar(t, "ProgressBar", p, edge, frame, p.info)
	for pair in [[&"HpBar", p.positive], [&"EnemyBar", p.negative], [&"BossBar", p.warning]]:
		_variation(t, pair[0], &"ProgressBar")
		_bar(t, pair[0], p, edge, frame, pair[1])


static func _bar(t: Theme, type: StringName, p: UiPalette, edge: Color, frame: int, fill: Color) -> void:
	t.set_stylebox("background", type, _box(p.panel_inset, edge, frame, {"margins": Vector4(0, 0, 0, 0), "radius": 3}))
	var f := _box(fill, fill.darkened(0.45), frame, {"margins": Vector4(0, 0, 0, 0), "radius": 3})
	t.set_stylebox("fill", type, f)
	t.set_color("font_color", type, p.text)
	t.set_color("font_outline_color", type, Color(0, 0, 0, 0.8))
	t.set_constant("outline_size", type, 3)


# ---------- Suwaki, separatory, menu rozwijane ----------

static func _scroll_and_misc(t: Theme, p: UiPalette, frame: int, accent: Color) -> void:
	var edge := _edge(p, frame)
	# Pasek przewijania: 12 px, ciemna wklęsła ścieżka i zaokrąglony uchwyt w barwie akcentu.
	# Szerokość wynika z marginesów styli (min. rozmiar), uchwyt jest węższy od ścieżki.
	var track := _scroll_box(Color(p.panel_inset.darkened(0.25), 0.95), 0)
	var grab_colors := {
		"grabber": accent.darkened(0.35),
		"grabber_highlight": accent,
		"grabber_pressed": accent.lightened(0.2)}
	for type in ["VScrollBar", "HScrollBar"]:
		t.set_stylebox("scroll", type, track)
		t.set_stylebox("scroll_focus", type, track)
		for key in grab_colors:
			t.set_stylebox(key, type, _scroll_box(grab_colors[key], 2, 40.0))
	for pair in [["HSeparator", false], ["VSeparator", true]]:
		var line := StyleBoxLine.new()
		line.color = edge
		line.thickness = 1
		line.vertical = pair[1]
		t.set_stylebox("separator", pair[0], line)
		t.set_constant("separation", pair[0], 8)
	# Menu rozwijane (OptionButton).
	t.set_stylebox("panel", "PopupMenu", _box(p.panel_raised, accent, frame, {"margins": Vector4(4, 4, 4, 4)}))
	t.set_stylebox("hover", "PopupMenu", _box(Color(accent, 0.28), Color(0, 0, 0, 0), frame, {"sides": Vector4i(0, 0, 0, 0), "margins": Vector4(6, 3, 6, 3), "radius": 3}))
	t.set_color("font_color", "PopupMenu", p.text)
	t.set_color("font_hover_color", "PopupMenu", p.text)
	t.set_color("font_separator_color", "PopupMenu", p.text_dim)
	t.set_constant("v_separation", "PopupMenu", 6)
