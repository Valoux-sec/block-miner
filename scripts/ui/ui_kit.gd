class_name UiKit
extends RefCounted
## Fabrique de styles et de contrôles pour une interface cohérente.

const FONT_DISPLAY = preload("res://assets/fonts/CinzelDecorative-Bold.ttf")
const FONT_BODY = preload("res://assets/fonts/Barlow-Medium.ttf")
const FONT_SEMI = preload("res://assets/fonts/Barlow-SemiBold.ttf")
const FONT_BOLD = preload("res://assets/fonts/Barlow-Bold.ttf")
const FONT_NUM = preload("res://assets/fonts/BarlowCondensed-SemiBold.ttf")

const COL_TEXT := Color("#F5F2EA")
const COL_MUTED := Color("#9EADC9")
const COL_DIM := Color("#6D7C9B")
const COL_GOLD := Color("#FFD36A")
const COL_GOLD_SOFT := Color("#FFE6A8")
const COL_TEAL := Color("#5FF3E0")
const COL_VIOLET := Color("#B8A4FF")
const COL_CORAL := Color("#FF7D8A")
const COL_GREEN := Color("#7EE6A2")
const COL_INK := Color("#07101F")
const COL_INK_DARK := Color("#0B1224")
const COL_CARD := Color(0.055, 0.092, 0.185, 0.93)
const COL_CARD_HI := Color(0.085, 0.14, 0.255, 0.96)
const COL_PANEL := Color(0.035, 0.062, 0.13, 0.97)
## Cible tactile minimale : 48 dp sur les écrans mobiles 720p/1080p (2× à 3×).
const TOUCH_MIN := 144.0
## Distance minimale du doigt avant qu'un glissement ne devienne un défilement.
const SCROLL_DEADZONE := 16
## Géométrie de base de l'écran de jeu (1080×1920).
# HUD : titre, 3 monnaies, actions, bandeau de recommandation (cible tactile 48 dp incluse).
const HUD_HEIGHT := 588.0
const NAV_HEIGHT := 176.0
## Repères de disposition de la scène de minage.
const MINE_BANNER_BOTTOM := 156.0
const MINE_BLOCK_TOP := 328.0
const MINE_COMBO_OFFSET := 292.0
const MINE_COMBO_HEIGHT := 136.0
const MINE_SENTINEL_HEIGHT := 102.0
const MINE_SENTINEL_GAP := 16.0
const MINE_SENTINEL_MIN_MARGIN := 6.0
const MINE_SENTINEL_MAX_MARGIN := 132.0
const MINE_MIN_CONTENT := MINE_BANNER_BOTTOM + MINE_BLOCK_TOP + MINE_COMBO_OFFSET + MINE_COMBO_HEIGHT + MINE_SENTINEL_GAP + MINE_SENTINEL_HEIGHT


static func font_for(weight: String) -> Font:
	match weight:
		"display":
			return FONT_DISPLAY
		"semi":
			return FONT_SEMI
		"bold":
			return FONT_BOLD
		"num":
			return FONT_NUM
		_:
			return FONT_BODY


static func box(bg: Color, radius: int = 28, border: Color = Color(0, 0, 0, 0), border_w: int = 0, pad_h: int = 24, pad_v: int = 16, shadow: bool = false, shadow_size: int = 18) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	sb.corner_detail = 12
	sb.anti_aliasing = true
	if border_w > 0:
		sb.set_border_width_all(border_w)
		sb.border_color = border
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	if shadow:
		sb.shadow_color = Color(0.0, 0.0, 0.0, 0.32)
		sb.shadow_size = shadow_size
		sb.shadow_offset = Vector2(0, 8)
	return sb


static func card_box(pad_h: int = 26, pad_v: int = 22) -> StyleBoxFlat:
	return box(COL_CARD, 28, Color(1, 1, 1, 0.085), 2, pad_h, pad_v, true, 16)


static func card_hi_box(border: Color = Color(1, 0.827, 0.416, 0.6), pad_h: int = 26, pad_v: int = 22) -> StyleBoxFlat:
	return box(COL_CARD_HI, 28, border, 2, pad_h, pad_v, true, 18)


static func make_theme() -> Theme:
	var theme := Theme.new()
	theme.default_font = FONT_BODY
	theme.default_font_size = 36
	theme.set_color("font_color", "Label", COL_TEXT)
	theme.set_font("font", "Label", FONT_BODY)
	theme.set_font_size("font_size", "Label", 36)
	theme.set_stylebox("panel", "PanelContainer", box(Color(0, 0, 0, 0), 0, Color(0, 0, 0, 0), 0, 0, 0))
	theme.set_stylebox("panel", "Panel", box(Color(0, 0, 0, 0), 0, Color(0, 0, 0, 0), 0, 0, 0))
	theme.set_stylebox("panel", "ScrollContainer", box(Color(0, 0, 0, 0), 0, Color(0, 0, 0, 0), 0, 0, 0))
	# Barres de défilement fines et discrètes.
	theme.set_stylebox("scroll", "VScrollBar", box(Color(1, 1, 1, 0.04), 5, Color(0, 0, 0, 0), 0, 0, 0))
	theme.set_stylebox("grabber", "VScrollBar", box(Color(1, 1, 1, 0.22), 5, Color(0, 0, 0, 0), 0, 0, 0))
	theme.set_stylebox("grabber_highlight", "VScrollBar", box(Color(1, 1, 1, 0.34), 5, Color(0, 0, 0, 0), 0, 0, 0))
	theme.set_stylebox("grabber_pressed", "VScrollBar", box(Color(1, 1, 1, 0.45), 5, Color(0, 0, 0, 0), 0, 0, 0))
	theme.set_constant("separation", "VBoxContainer", 0)
	theme.set_constant("separation", "HBoxContainer", 0)
	theme.set_constant("h_separation", "HBoxContainer", 0)
	return theme


static func make_label(text: String, size: int = 36, color: Color = COL_TEXT, weight: String = "medium", align: int = HORIZONTAL_ALIGNMENT_LEFT, wrap: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font_for(weight))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size_flags_horizontal = Control.SIZE_FILL
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func make_outlined_label(text: String, size: int, color: Color, weight: String = "bold", align: int = HORIZONTAL_ALIGNMENT_LEFT, outline: int = 10, outline_color: Color = Color(0.02, 0.04, 0.1, 0.9)) -> Label:
	var l := make_label(text, size, color, weight, align)
	l.add_theme_constant_override("outline_size", outline)
	l.add_theme_color_override("font_outline_color", outline_color)
	return l


static func make_button(text: String, variant: String = "primary", width: float = 0.0, font_size: int = 38, height: float = TOUCH_MIN) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.custom_minimum_size = Vector2(width, height)
	b.size_flags_horizontal = Control.SIZE_FILL if width > 0.0 else Control.SIZE_SHRINK_CENTER
	b.add_theme_font_override("font", FONT_SEMI)
	b.add_theme_font_size_override("font_size", font_size)
	b.clip_text = true
	var normal: StyleBoxFlat
	var hover: StyleBoxFlat
	var pressed: StyleBoxFlat
	var disabled: StyleBoxFlat
	var font_col := COL_INK
	var font_disabled := COL_DIM
	match variant:
		"primary":
			normal = box(COL_GOLD, 24, Color(1, 0.93, 0.72, 0.85), 2, 26, 12, true, 14)
			hover = box(Color("#FFE08F"), 24, Color(1, 1, 1, 0.9), 2, 26, 12, true, 16)
			pressed = box(Color("#E3B14B"), 24, Color(0.8, 0.58, 0.18, 0.9), 2, 26, 12, false)
			disabled = box(Color(0.12, 0.16, 0.25, 0.94), 24, Color(1, 1, 1, 0.08), 2, 26, 12, false)
		"secondary":
			normal = box(Color(0.075, 0.15, 0.285, 0.96), 24, Color(0.373, 0.953, 0.878, 0.55), 2, 26, 12, true, 12)
			hover = box(Color(0.11, 0.215, 0.38, 0.98), 24, Color(0.6, 1, 0.95, 0.85), 2, 26, 12, true, 14)
			pressed = box(Color(0.055, 0.11, 0.215, 0.98), 24, Color(0.373, 0.953, 0.878, 0.5), 2, 26, 12, false)
			disabled = box(Color(0.075, 0.1, 0.17, 0.82), 24, Color(1, 1, 1, 0.07), 2, 26, 12, false)
			font_col = Color("#D9FFFA")
		"ghost":
			normal = box(Color(1, 1, 1, 0.055), 22, Color(1, 1, 1, 0.13), 2, 22, 10, false)
			hover = box(Color(1, 1, 1, 0.11), 22, Color(1, 1, 1, 0.26), 2, 22, 10, false)
			pressed = box(Color(1, 1, 1, 0.03), 22, Color(1, 1, 1, 0.15), 2, 22, 10, false)
			disabled = box(Color(1, 1, 1, 0.025), 22, Color(1, 1, 1, 0.06), 2, 22, 10, false)
			font_col = COL_TEXT
		"danger":
			normal = box(Color(0.42, 0.11, 0.18, 0.96), 24, Color(1, 0.49, 0.54, 0.65), 2, 26, 12, true, 12)
			hover = box(Color(0.56, 0.16, 0.24, 0.98), 24, Color(1, 0.67, 0.72, 0.9), 2, 26, 12, true, 14)
			pressed = box(Color(0.32, 0.08, 0.14, 0.98), 24, Color(1, 0.49, 0.54, 0.5), 2, 26, 12, false)
			disabled = box(Color(0.15, 0.09, 0.13, 0.8), 24, Color(1, 1, 1, 0.07), 2, 26, 12, false)
			font_col = Color("#FFECE8")
		_:
			normal = box(COL_CARD, 24, Color(1, 1, 1, 0.12), 2, 26, 12)
			hover = box(COL_CARD_HI, 24, Color(1, 1, 1, 0.24), 2, 26, 12)
			pressed = box(COL_CARD, 24, Color(1, 1, 1, 0.08), 2, 26, 12)
			disabled = box(Color(0.1, 0.13, 0.21, 0.85), 24, Color(1, 1, 1, 0.06), 2, 26, 12)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("disabled", disabled)
	b.add_theme_stylebox_override("focus", box(Color(0, 0, 0, 0), 26, Color(1, 1, 1, 0.8), 3, 0, 0))
	b.add_theme_color_override("font_color", font_col)
	b.add_theme_color_override("font_hover_color", font_col)
	b.add_theme_color_override("font_pressed_color", font_col)
	b.add_theme_color_override("font_focus_color", font_col)
	b.add_theme_color_override("font_disabled_color", font_disabled)
	return b


static func mine_metrics(content_top: float, content_h: float) -> Dictionary:
	var h: float = maxf(700.0, content_h)
	var sentinel_margin: float = clampf(h - MINE_MIN_CONTENT, MINE_SENTINEL_MIN_MARGIN, MINE_SENTINEL_MAX_MARGIN)
	var sentinel_top: float = content_top + h - sentinel_margin - MINE_SENTINEL_HEIGHT
	var max_block_y: float = sentinel_top - MINE_SENTINEL_GAP - MINE_COMBO_HEIGHT - MINE_COMBO_OFFSET
	var min_block_y: float = content_top + MINE_BANNER_BOTTOM + MINE_BLOCK_TOP
	var lo: float = minf(min_block_y, max_block_y)
	var hi: float = maxf(min_block_y, max_block_y)
	var block_y: float = clampf(content_top + h * 0.41, lo, hi)
	return {"block_y": block_y, "sentinel_top": sentinel_top}


static func make_panel(style: StyleBoxFlat, min_size: Vector2 = Vector2.ZERO) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", style)
	p.custom_minimum_size = min_size
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	return p


static func make_badge(icon_name: String, color: Color, size: float = 92.0) -> PanelContainer:
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(size, size)
	p.add_theme_stylebox_override("panel", box(Color(color, 0.14), int(size * 0.3), Color(color, 0.45), 2, 0, 0))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(center)
	var ic := AuroreIcon.new(icon_name, color.lightened(0.18), size * 0.58)
	center.add_child(ic)
	return p


static func make_icon(icon_name: String, color: Color, size: float = 44.0) -> AuroreIcon:
	return AuroreIcon.new(icon_name, color, size)


static func make_pill(text: String, color: Color, font_size: int = 28) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(Color(color, 0.13), 18, Color(color, 0.38), 2, 16, 5))
	p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := make_label(text, font_size, color.lightened(0.25), "semi", HORIZONTAL_ALIGNMENT_CENTER)
	l.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	p.add_child(l)
	return p


static func make_bar(value: float, max_value: float, color: Color, height: float = 18.0) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.min_value = 0.0
	bar.max_value = maxf(1.0, max_value)
	bar.value = clampf(value, 0.0, max_value)
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, height)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_stylebox_override("background", box(Color(1, 1, 1, 0.085), int(height * 0.5), Color(0, 0, 0, 0), 0, 0, 0))
	bar.add_theme_stylebox_override("fill", box(color, int(height * 0.5), Color(1, 1, 1, 0.22), 1, 0, 0))
	return bar


static func make_separator(alpha: float = 0.08, height: float = 2.0) -> ColorRect:
	var r := ColorRect.new()
	r.color = Color(1, 1, 1, alpha)
	r.custom_minimum_size = Vector2(0, height)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


static func make_spacer(expand: bool = true, minimum: Vector2 = Vector2.ZERO) -> Control:
	var c := Control.new()
	c.custom_minimum_size = minimum
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if expand:
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return c


static func make_margin(left: int, top: int, right: int, bottom: int) -> MarginContainer:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", left)
	m.add_theme_constant_override("margin_top", top)
	m.add_theme_constant_override("margin_right", right)
	m.add_theme_constant_override("margin_bottom", bottom)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return m


static func make_row(separation: int = 16) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", separation)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return h


static func make_col(separation: int = 14) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", separation)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return v


static func clear_children(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()


## Crée une zone de défilement verticale prête pour le glissement tactile.
static func make_scroll() -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.follow_focus = true
	scroll.mouse_filter = Control.MOUSE_FILTER_STOP
	scroll.scroll_deadzone = SCROLL_DEADZONE
	scroll.ready.connect(prepare_touch_scroll.bind(scroll))
	scroll.child_entered_tree.connect(_prepare_scroll_child)
	return scroll


## Rend tout le contenu d'une zone de défilement traversable au glissement tactile :
## les boutons et les cartes laissent l'événement remonter jusqu'au ScrollContainer.
static func prepare_touch_scroll(scroll: ScrollContainer) -> void:
	if scroll == null:
		return
	scroll.scroll_deadzone = SCROLL_DEADZONE
	for child in scroll.get_children():
		_enable_scroll_passthrough(child)


static func _prepare_scroll_child(child: Node) -> void:
	_enable_scroll_passthrough(child)


static func _enable_scroll_passthrough(node: Node) -> void:
	if node is Control:
		var control := node as Control
		if control is BaseButton or control.mouse_filter == Control.MOUSE_FILTER_STOP:
			control.mouse_filter = Control.MOUSE_FILTER_PASS
	for child in node.get_children():
		_enable_scroll_passthrough(child)


static func scrim_rect(from_bottom: bool = false, height: float = 340.0, strength: float = 1.0) -> ColorRect:
	var rect := ColorRect.new()
	rect.color = Color.WHITE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.custom_minimum_size = Vector2(0, height)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/shaders/scrim.gdshader")
	mat.set_shader_parameter("from_bottom", from_bottom)
	mat.set_shader_parameter("strength", strength)
	rect.material = mat
	return rect
