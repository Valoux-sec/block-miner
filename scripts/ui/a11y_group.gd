extends Control
## Groupe masqué aux lecteurs d'écran (TalkBack) sans changer son rendu ni son focus clavier.
## Utilisé pour le HUD, les panneaux et la barre d'onglets pendant qu'une modale est ouverte.

var a11y_hidden := false:
	set(value):
		if a11y_hidden == value:
			return
		a11y_hidden = value
		queue_accessibility_update()


func _notification(what: int) -> void:
	if what == NOTIFICATION_ACCESSIBILITY_UPDATE:
		var element: RID = get_accessibility_element()
		if element.is_valid():
			AccessibilityServer.update_set_flag(element, AccessibilityServer.FLAG_HIDDEN, a11y_hidden)
