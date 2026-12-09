extends Control
## Zakładka Premium: kafelki ulepszeń za złote monety i pokazowy sklep monet.
## Kafelek bez ulepszenia ma szarą ramkę, ulepszony (dowolny poziom) ramkę w kolorze akcentu.
## Ulepszenia z poziomami mają poziome kreski: szare, a kupione poziomy w kolorze akcentu.
## Dane ulepszeń: data/premium/ (PremiumConfig + PremiumUpgrade), logika: PremiumSystem.

const TILE_SIZE := Vector2(190, 132)
const SEGMENT_HEIGHT := 6

@onready var _sections: VBoxContainer = %Sections
@onready var _coin_box: HBoxContainer = %CoinBox
@onready var _buy_coins: Button = %BuyCoins
@onready var _notice: Label = %Notice

var _coin_label: Label
var _notice_token: int = 0
var _content_box: VBoxContainer


func _ready() -> void:
	_buy_coins.text = tr("Buy coins")
	_buy_coins.pressed.connect(_open_shop)
	_coin_box.add_child(CoinIcon.new(24.0))
	_coin_label = Label.new()
	_coin_label.theme_type_variation = &"HeaderLabel"
	_coin_box.add_child(_coin_label)
	HoverTooltip.attach_text(_coin_box, tr("Gold coins. You get 10 for defeating each boss for the first time."))
	_coin_box.mouse_filter = Control.MOUSE_FILTER_STOP
	var scroll := PaddedScroll.new()
	scroll.name = "Scroll"
	var content := VBoxContainer.new()
	content.name = "Content"
	content.add_theme_constant_override("separation", 10)
	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_right", PaddedScroll.PAD_RIGHT)
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(pad)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_child(content)
	_sections.add_child(scroll)
	_content_box = content
	EventBus.premium_changed.connect(_refresh)
	UiTheme.changed.connect(_refresh)
	UiTheme.tab_theme_changed.connect(_refresh)
	_refresh()


## Buduje kafelki od nowa (jest ich kilkanaście, więc to tanie).
func _refresh() -> void:
	_coin_label.text = str(GameState.premium_coins)
	var content := _content_box
	for child in content.get_children():
		content.remove_child(child)
		child.queue_free()
	var stats := _flow()
	var qol := _flow()
	for entry in PremiumSystem.all():
		var def := entry as PremiumUpgrade
		if def == null:
			continue
		(stats if def.kind == PremiumUpgrade.Kind.STAT else qol).add_child(_make_tile(def))
	content.add_child(_section_label(tr("Stat bonuses")))
	content.add_child(stats)
	content.add_child(_section_label(tr("Quality of life")))
	content.add_child(qol)


func _flow() -> HFlowContainer:
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 10)
	flow.add_theme_constant_override("v_separation", 10)
	return flow


func _section_label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = &"DimLabel"
	return label


func _make_tile(def: PremiumUpgrade) -> Button:
	var palette := UiTheme.palette
	var accent := UiTheme.accent_of(&"premium")
	var level := PremiumSystem.level_of(def)
	var maxed := PremiumSystem.is_maxed(def)
	var tile := Button.new()
	tile.name = "Tile_%s" % def.id
	tile.custom_minimum_size = TILE_SIZE
	tile.focus_mode = Control.FOCUS_NONE
	tile.theme_type_variation = &"PremiumTileOwned" if level > 0 else &"PremiumTile"
	tile.set_meta("upgrade_id", def.id)
	tile.pressed.connect(_on_tile_pressed.bind(def))
	HoverTooltip.attach_text(tile, tr(def.description))

	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 10)
	box.offset_top = 8
	box.offset_bottom = -8
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 4)
	tile.add_child(box)

	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_theme_constant_override("separation", 8)
	box.add_child(top)
	top.add_child(_icon_box(def))
	var name_label := Label.new()
	name_label.text = tr(def.display_name)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	name_label.clip_text = true
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(name_label)

	var effect := Label.new()
	effect.theme_type_variation = &"DimLabel"
	effect.text = PremiumSystem.effect_text(def) if def.kind != PremiumUpgrade.Kind.FEATURE else tr(def.short_text)
	effect.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	effect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(effect)

	var filler := Control.new()
	filler.size_flags_vertical = Control.SIZE_EXPAND_FILL
	filler.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(filler)

	if def.max_level() > 1:
		var segments := HBoxContainer.new()
		segments.name = "Segments"
		segments.mouse_filter = Control.MOUSE_FILTER_IGNORE
		segments.add_theme_constant_override("separation", 4)
		box.add_child(segments)
		var grey := palette.border_strong.lerp(palette.text_dim, 0.35)
		for i in def.max_level():
			var bar := ColorRect.new()
			bar.custom_minimum_size = Vector2(0, SEGMENT_HEIGHT)
			bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
			bar.color = accent if i < level else grey
			segments.add_child(bar)

	var price := HBoxContainer.new()
	price.name = "Price"
	price.mouse_filter = Control.MOUSE_FILTER_IGNORE
	price.alignment = BoxContainer.ALIGNMENT_CENTER
	price.add_theme_constant_override("separation", 6)
	box.add_child(price)
	var price_label := Label.new()
	price_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if maxed:
		price_label.text = tr("MAX") if def.max_level() > 1 else tr("Purchased")
		price_label.add_theme_color_override("font_color", accent)
		price.add_child(price_label)
	else:
		var cost := PremiumSystem.next_cost(def)
		price.add_child(CoinIcon.new(16.0))
		price_label.text = str(cost)
		if not PremiumSystem.can_buy(def):
			price_label.add_theme_color_override("font_color", palette.negative.lightened(0.2))
		price.add_child(price_label)
	return tile


## Ikona ulepszenia: tekstura, a bez niej litera w ramce (placeholder do czasu grafik).
func _icon_box(def: PremiumUpgrade) -> Control:
	var frame := PanelContainer.new()
	frame.theme_type_variation = &"ItemSlotPanel"
	frame.custom_minimum_size = Vector2(34, 34)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if def.icon != null:
		var rect := TextureRect.new()
		rect.texture = def.icon
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_child(rect)
	else:
		var glyph := Label.new()
		glyph.text = def.glyph
		glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		glyph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		glyph.add_theme_color_override("font_color", UiTheme.accent_of(&"premium"))
		glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_child(glyph)
	return frame


# ---------- Zakup ----------

func _on_tile_pressed(def: PremiumUpgrade) -> void:
	if PremiumSystem.is_maxed(def):
		_show_notice(tr("Already at the maximum level."))
		return
	if not PremiumSystem.can_buy(def):
		_show_notice(tr("Not enough gold coins."))
		return
	var cost := PremiumSystem.next_cost(def)
	var message := tr(def.description)
	var effect := PremiumSystem.effect_text(def)
	if not effect.is_empty():
		message = "%s\n%s" % [tr("Now: %s") % effect, message]
	ConfirmDialog.ask(SaveManager.dialog_host(), tr("Buy %s?") % tr(def.display_name), message, [
		{"text": tr("Buy for %d coins") % cost, "style": &"ActionButton", "action": func() -> void:
			PremiumSystem.buy(def.id)},
		{"text": tr("Cancel"), "cancel": true},
	])


func _show_notice(text: String) -> void:
	_notice.text = text
	_notice_token += 1
	var token := _notice_token
	await get_tree().create_timer(2.0).timeout
	if token == _notice_token:
		_notice.text = ""


# ---------- Pokazowy sklep ----------

## Sklep na razie tylko pokazowy: bez cen, przycisk po prostu dodaje monety.
func _open_shop() -> void:
	var options: Array = []
	for amount in GameConfig.premium.shop_packs:
		options.append({"text": tr("+%d coins") % amount, "style": &"ActionButton", "height": 96, "row": 0, "action": func() -> void:
			GameState.add_coins(amount)
			SaveManager.show_toast(tr("+%d gold coins") % amount)})
	options.append({"text": tr("Close"), "row": 1, "cancel": true})
	ConfirmDialog.ask(SaveManager.dialog_host(), tr("Buy coins"),
		tr("Demo shop: pick a pack and the coins are added right away."), options)
