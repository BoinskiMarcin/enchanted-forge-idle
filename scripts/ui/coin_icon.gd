class_name CoinIcon
extends Control
## Złota moneta rysowana w kodzie (placeholder do czasu własnej grafiki).

const FILL := Color("E8B923")
const RIM := Color("9C7410")
const SHINE := Color("FFE27A")


func _init(icon_size: float = 18.0) -> void:
	custom_minimum_size = Vector2.ONE * icon_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_vertical = Control.SIZE_SHRINK_CENTER


func _draw() -> void:
	var center := size / 2.0
	var radius := minf(size.x, size.y) / 2.0 - 0.5
	draw_circle(center, radius, RIM)
	draw_circle(center, radius * 0.82, FILL)
	draw_arc(center, radius * 0.55, 0.0, TAU, 24, SHINE, maxf(radius * 0.14, 1.0), true)
