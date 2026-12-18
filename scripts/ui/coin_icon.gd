class_name CoinIcon
extends Control
## Złota moneta: grafika z PremiumConfig.coin_icon, a bez niej rysowana w kodzie.

const FILL := Color("E8B923")
const RIM := Color("9C7410")
const SHINE := Color("FFE27A")


func _init(icon_size: float = 18.0) -> void:
	custom_minimum_size = Vector2.ONE * icon_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_vertical = Control.SIZE_SHRINK_CENTER


func _draw() -> void:
	var texture: Texture2D = GameConfig.premium.coin_icon if GameConfig.premium != null else null
	if texture != null:
		var side := minf(size.x, size.y)
		draw_texture_rect(texture, Rect2((size - Vector2.ONE * side) / 2.0, Vector2.ONE * side), false)
		return
	var center := size / 2.0
	var radius := minf(size.x, size.y) / 2.0 - 0.5
	draw_circle(center, radius, RIM)
	draw_circle(center, radius * 0.82, FILL)
	draw_arc(center, radius * 0.55, 0.0, TAU, 24, SHINE, maxf(radius * 0.14, 1.0), true)
