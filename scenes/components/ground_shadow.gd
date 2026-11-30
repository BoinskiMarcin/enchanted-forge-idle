extends Control
## Miękki cień-elipsa pod postacią, żeby "stała" na karcie. Rysowany z kilku warstw.


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func _draw() -> void:
	var center := Vector2(size.x * 0.5, size.y - 22.0)
	for layer in 3:
		var scale_x := 0.34 - layer * 0.07
		var scale_y := 11.0 - layer * 3.0
		_ellipse(center, size.x * scale_x, scale_y, Color(0, 0, 0, 0.16 + layer * 0.08))


func _ellipse(center: Vector2, rx: float, ry: float, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 28:
		var angle := TAU * i / 28.0
		points.append(center + Vector2(cos(angle) * rx, sin(angle) * ry))
	draw_colored_polygon(points, color)
