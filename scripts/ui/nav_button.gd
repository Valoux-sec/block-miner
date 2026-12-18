class_name NavButton
extends Button
## Onglet de navigation inférieur, dessiné vectoriellement.

const FONT_SEMI = preload("res://assets/fonts/Barlow-SemiBold.ttf")

var icon_name := "pickaxe"
var label_text := "Mine"
var active := false
var badge := false
var _down := false
var _active_style: StyleBoxFlat


func _init(p_icon: String = "pickaxe", p_label: String = "Mine") -> void:
	icon_name = p_icon
	label_text = p_label
	text = ""
	_update_accessibility()
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	custom_minimum_size = Vector2(0, UiKit.TOUCH_MIN)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_stylebox_override("normal", UiKit.box(Color(0, 0, 0, 0), 26, Color(0, 0, 0, 0), 0, 0, 0))
	add_theme_stylebox_override("hover", UiKit.box(Color(1, 1, 1, 0.045), 26, Color(0, 0, 0, 0), 0, 0, 0))
	add_theme_stylebox_override("pressed", UiKit.box(Color(1, 1, 1, 0.08), 26, Color(0, 0, 0, 0), 0, 0, 0))
	add_theme_stylebox_override("disabled", UiKit.box(Color(0, 0, 0, 0), 26, Color(0, 0, 0, 0), 0, 0, 0))
	add_theme_stylebox_override("focus", UiKit.box(Color(0, 0, 0, 0), 26, Color(1, 1, 1, 0.55), 3, 0, 0))
	_active_style = UiKit.box(Color(1, 1, 1, 0.075), 26, Color(1.0, 0.827, 0.416, 0.34), 2, 0, 0)
	button_down.connect(_on_down)
	button_up.connect(_on_up)
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)


func _on_down() -> void:
	_down = true
	queue_redraw()


func _on_up() -> void:
	_down = false
	queue_redraw()


func set_state(is_active: bool, has_badge: bool) -> void:
	if active != is_active or badge != has_badge:
		active = is_active
		badge = has_badge
		_update_accessibility()
		queue_redraw()


func _update_accessibility() -> void:
	accessibility_name = label_text
	if active and badge:
		accessibility_description = "Onglet actif, action disponible"
	elif active:
		accessibility_description = "Onglet actif"
	elif badge:
		accessibility_description = "Action disponible"
	else:
		accessibility_description = ""


func _draw() -> void:
	var w := size.x
	var h := size.y
	if active:
		draw_style_box(_active_style, Rect2(8, 8, w - 16, h - 16))
		# Petit trait lumineux en haut de l'onglet actif.
		var bar := Rect2(w * 0.5 - 24.0, 12.0, 48.0, 6.0)
		draw_colored_polygon(PackedVector2Array([
			Vector2(bar.position.x + 3, bar.position.y), Vector2(bar.end.x - 3, bar.position.y),
			Vector2(bar.end.x, bar.end.y), Vector2(bar.position.x, bar.end.y)
		]), Color("#FFD36A"))
	var hovered := is_hovered()
	var tint := Color("#FFD36A") if active else Color("#9EADC9")
	if hovered and not active:
		tint = Color("#DCE5F5")
	if _down:
		tint = tint.lightened(0.18)
	var icon_size := 52.0
	var icon_rect := Rect2(w * 0.5 - icon_size * 0.5, 30.0, icon_size, icon_size)
	IconDraw.draw_icon(self, icon_name, icon_rect, tint)
	if badge:
		var bx := w * 0.5 + 21.0
		var by := 34.0
		draw_circle(Vector2(bx, by), 11.0, Color("#FF6B7A"))
		draw_circle(Vector2(bx, by), 5.0, Color("#FFF3E8"))
	var label_col := Color("#FFE08F") if active else Color("#9EADC9")
	if hovered and not active:
		label_col = Color("#DCE5F5")
	draw_string(FONT_SEMI, Vector2(0, 118.0), label_text, HORIZONTAL_ALIGNMENT_CENTER, w, 30, label_col)
