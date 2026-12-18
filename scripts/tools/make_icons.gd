extends SceneTree
## Génère les icônes PNG de l'application à partir de icon.svg (lancer avec --headless --script).


func _save(svg: String, size: int, path: String) -> void:
	var img := Image.new()
	var err := img.load_svg_from_string(svg, float(size) / 512.0)
	if err != OK:
		print("ERREUR SVG ", path, " err=", err)
		return
	img.convert(Image.FORMAT_RGBA8)
	var serr := img.save_png(path)
	print("ICONE ", path, " ", img.get_width(), "x", img.get_height(), " err=", serr)


func _initialize() -> void:
	var svg := FileAccess.get_file_as_string("res://icon.svg")
	_save(svg, 192, "res://icon_192.png")
	_save(svg, 432, "res://icon_432.png")
	_save(svg, 512, "res://icon_512.png")

	# Avant-plan adaptatif : sans fond arrondi, contenu réduit dans la zone sûre.
	var fg := svg.replace("<rect x=\"0\" y=\"0\" width=\"512\" height=\"512\" rx=\"108\" fill=\"url(#bg)\"/>", "")
	fg = fg.replace("</defs>", "</defs>\n<g transform=\"translate(76.8,76.8) scale(0.7)\">")
	fg = fg.replace("</svg>", "</g>\n</svg>")
	_save(fg, 432, "res://icon_fg_432.png")

	# Arrière-plan adaptatif : dégradé radial sombre.
	var bg := "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"512\" height=\"512\" viewBox=\"0 0 512 512\"><defs><radialGradient id=\"bg\" cx=\"50%\" cy=\"38%\" r=\"78%\"><stop offset=\"0\" stop-color=\"#1d3166\"/><stop offset=\"0.55\" stop-color=\"#0b1538\"/><stop offset=\"1\" stop-color=\"#040817\"/></radialGradient></defs><rect width=\"512\" height=\"512\" fill=\"url(#bg)\"/></svg>"
	_save(bg, 432, "res://icon_bg_432.png")
	quit(0)
