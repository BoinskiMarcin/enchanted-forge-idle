class_name HoverTooltip
extends CanvasLayer
## Własny dymek podpowiedzi: pojawia się od razu po najechaniu, ma nieprzezroczyste tło
## i znika dopiero, gdy kursor opuści element (albo element zniknie). Zastępuje domyślne
## tooltipy Godota (opóźnienie, przezroczystość, samoczynne znikanie).
##
## Użycie:
##   HoverTooltip.attach_text(control, "tekst")                 # stały tekst
##   HoverTooltip.attach(control, func(): return ItemTooltip.create(uid))  # dowolna zawartość
## Element musi odbierać mysz (mouse_filter != IGNORE).

const CURSOR_OFFSET := Vector2(16, 18)

static var _instance: HoverTooltip

var _panel: PanelContainer
var _source: Control


## Podpina dymek do elementu. `builder` zwraca Control (albo null = brak dymka).
static func attach(source: Control, builder: Callable) -> void:
	source.mouse_entered.connect(func() -> void:
		var content := builder.call() as Control
		if content != null:
			show_for(source, content))


static func attach_text(source: Control, text: String) -> void:
	attach(source, func() -> Control: return make_label(text))


static func make_label(text: String) -> Control:
	var label := Label.new()
	label.text = text
	return label


static func show_for(source: Control, content: Control) -> void:
	var tip := _get_instance(source)
	tip._show(source, content)


## Źródło aktualnie wyświetlanego dymku (null, jeśli żaden nie jest widoczny).
static func current_source() -> Control:
	if _instance == null or not is_instance_valid(_instance) or not _instance._panel.visible:
		return null
	return _instance._source if is_instance_valid(_instance._source) else null


static func hide_for(source: Control) -> void:
	if _instance != null and is_instance_valid(_instance) and _instance._source == source:
		_instance._hide()


static func _get_instance(anchor: Node) -> HoverTooltip:
	if _instance == null or not is_instance_valid(_instance):
		_instance = HoverTooltip.new()
		_instance.layer = 100
		anchor.get_tree().root.add_child(_instance)
	return _instance


func _ready() -> void:
	_panel = PanelContainer.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.visible = false
	add_child(_panel)
	_restyle()
	UiTheme.changed.connect(_restyle)


## Dymek jest w osobnej warstwie, więc ma własny, nieprzezroczysty styl z aktualnej palety.
func _restyle() -> void:
	var palette := UiTheme.palette
	var style := StyleBoxFlat.new()
	style.bg_color = palette.panel_raised
	style.border_color = UiTheme.accent
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	style.set_content_margin_all(8)
	_panel.add_theme_stylebox_override("panel", style)


func _show(source: Control, content: Control) -> void:
	for child in _panel.get_children():
		_panel.remove_child(child)
		child.queue_free()
	_set_ignore_mouse(content)
	_panel.add_child(content)
	_source = source
	_panel.visible = true
	_reposition()


func _hide() -> void:
	_panel.visible = false
	_source = null


func _process(_delta: float) -> void:
	if not _panel.visible:
		return
	if not is_instance_valid(_source) or not _source.is_visible_in_tree() \
			or not _source.get_global_rect().has_point(_source.get_global_mouse_position()):
		_hide()
		return
	_reposition()


func _reposition() -> void:
	_panel.reset_size()
	var mouse := _panel.get_global_mouse_position()
	var view := _panel.get_viewport_rect().size
	var pos := mouse + CURSOR_OFFSET
	if pos.x + _panel.size.x > view.x:
		pos.x = mouse.x - CURSOR_OFFSET.x - _panel.size.x
	if pos.y + _panel.size.y > view.y:
		pos.y = mouse.y - CURSOR_OFFSET.y - _panel.size.y
	_panel.position = pos.clamp(Vector2.ZERO, (view - _panel.size).max(Vector2.ZERO))


func _set_ignore_mouse(node: Node) -> void:
	var control := node as Control
	if control != null:
		control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in node.get_children():
		_set_ignore_mouse(child)
