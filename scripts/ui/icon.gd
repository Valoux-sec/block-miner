class_name AuroreIcon
extends Control
## Contrôle léger qui dessine une icône vectorielle.

var icon_name := "shard":
	set(value):
		icon_name = value
		queue_redraw()
var tint := Color.WHITE:
	set(value):
		tint = value
		queue_redraw()
var secondary := Color(0, 0, 0, 0):
	set(value):
		secondary = value
		queue_redraw()


func _init(p_icon: String = "shard", p_tint: Color = Color.WHITE, p_size: float = 48.0) -> void:
	icon_name = p_icon
	tint = p_tint
	custom_minimum_size = Vector2(p_size, p_size)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	IconDraw.draw_icon(self, icon_name, Rect2(Vector2.ZERO, size), tint, secondary)
