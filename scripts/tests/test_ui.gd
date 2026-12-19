extends Node
## Test de fumée de l'interface : charge la scène principale et exerce onglets, achats, modales et entrées.

var _ok := 0
var _fail := 0


func _check(cond: bool, name: String) -> void:
	if cond:
		_ok += 1
		print("  [OK] " + name)
	else:
		_fail += 1
		print("  [ÉCHEC] " + name)


func _node_has_text(node: Node, needle: String) -> bool:
	if node is Label and (node as Label).text.contains(needle):
		return true
	for child in node.get_children():
		if _node_has_text(child, needle):
			return true
	return false


func _find_scroll(node: Node) -> ScrollContainer:
	if node is ScrollContainer:
		return node as ScrollContainer
	for child in node.get_children():
		var found := _find_scroll(child)
		if found != null:
			return found
	return null


func _panel_scroll(main) -> int:
	var scroll := _find_scroll(main.panels_root)
	return int(scroll.scroll_vertical) if scroll != null else -1


func _touch_drag(pos: Vector2, delta: Vector2, steps: int = 8) -> void:
	var vp := get_viewport()
	var down := InputEventScreenTouch.new()
	down.index = 0
	down.pressed = true
	down.position = pos
	vp.push_input(down, true)
	await get_tree().process_frame
	for i in steps:
		var drag := InputEventScreenDrag.new()
		drag.index = 0
		drag.position = pos + delta * float(i + 1) / float(steps)
		drag.relative = delta / float(steps)
		vp.push_input(drag, true)
		await get_tree().process_frame
	var up := InputEventScreenTouch.new()
	up.index = 0
	up.pressed = false
	up.position = pos + delta
	vp.push_input(up, true)
	await get_tree().process_frame
	await get_tree().process_frame


func _find_label_containing(node: Node, needle: String) -> Label:
	if node is Label and (node as Label).text.contains(needle):
		return node as Label
	for child in node.get_children():
		var found := _find_label_containing(child, needle)
		if found != null:
			return found
	return null


func _font_size_of(node: Node, needle: String) -> int:
	var l := _find_label_containing(node, needle)
	return l.get_theme_font_size("font_size") if l != null else -1


func _send_key(keycode: Key, shift: bool = false) -> void:
	var down := InputEventKey.new()
	down.keycode = keycode
	down.physical_keycode = keycode
	down.pressed = true
	down.shift_pressed = shift
	get_viewport().push_input(down)
	var up := InputEventKey.new()
	up.keycode = keycode
	up.physical_keycode = keycode
	up.pressed = false
	up.shift_pressed = shift
	get_viewport().push_input(up)


func _find_button(node: Node, label: String) -> Button:
	if node is Button and (node as Button).text == label:
		return node as Button
	for child in node.get_children():
		var found := _find_button(child, label)
		if found != null:
			return found
	return null


func _find_named_button(node: Node, a11y_name: String) -> Button:
	if node is Button and String((node as Button).accessibility_name) == a11y_name:
		return node as Button
	for child in node.get_children():
		var found := _find_named_button(child, a11y_name)
		if found != null:
			return found
	return null


func _find_button_named_prefix(node: Node, prefix: String) -> Button:
	if node is Button and String((node as Button).accessibility_name).begins_with(prefix):
		return node as Button
	for child in node.get_children():
		var found := _find_button_named_prefix(child, prefix)
		if found != null:
			return found
	return null


func _collect_buttons(node: Node, out: Array) -> void:
	if node is Button:
		out.append(node)
	for child in node.get_children():
		_collect_buttons(child, out)


func _clear_toasts(main) -> void:
	for child in main.toast_layer.get_children():
		main.toast_layer.remove_child(child)
		child.queue_free()
	if main.has_method("_update_toast_backdrop"):
		main._update_toast_backdrop()


func _test_recommend_destinations(main) -> void:
	print("• Recommandation : destinations directes")
	# Maîtrise réclamable -> modale Sanctuaires.
	var st: Dictionary = Game.logic.new_state(1000.0, "2026-12-17", "2026-12-16")
	st["onboarding_skipped"] = true
	st.biome_mastery[0].blocks = 25
	Game.replace_state_for_debug(st)
	main.show_tab("mine")
	main._refresh_hud(true)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(String(Game.logic.recommended_action_info(Game.state).get("modal", "")) == "biomes" and main._recommend_btn.is_visible_in_tree(), "recommandation maîtrise : texte et modale Sanctuaires")
	main._recommend_btn.pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(main._modal_open and _node_has_text(main.modal_layer, "Sanctuaires & Profondeurs"), "toucher la recommandation de maîtrise ouvre la modale Sanctuaires")
	main.close_modal()
	await get_tree().process_frame
	# Renaissance possible -> Étoiles / Renaissance, même après Doctrines.
	st = Game.logic.new_state(1000.0, "2026-12-17", "2026-12-16")
	st["onboarding_skipped"] = true
	st.run_shards_earned = Game.logic.prestige_threshold(st)
	Game.replace_state_for_debug(st)
	main._stars_subtab = "doctrines"
	main.show_tab("mine")
	main._refresh_hud(true)
	await get_tree().process_frame
	await get_tree().process_frame
	main._recommend_btn.pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(main._current_tab == "stars" and main._stars_subtab == "renaissance" and _find_button(main.panels_root, "Renaître") != null, "toucher la recommandation de Renaissance ouvre Étoiles sur Renaissance")
	# Contrats sans principal -> Défis / Objectifs.
	st = Game.logic.new_state(1000.0, "2026-12-17", "2026-12-16")
	st["onboarding_skipped"] = true
	st.machines["drill"] = 1
	Game.replace_state_for_debug(st)
	main.show_tab("mine")
	main._refresh_hud(true)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(main._recommend_label.text.contains("contrat principal"), "recommandation : contrat principal sans titulaire signalé")
	main._recommend_btn.pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(main._current_tab == "quests" and main._quests_subtab == "objectives" and _node_has_text(main.panels_root, "CONTRATS D'EXPLOITATION"), "toucher la recommandation de contrat ouvre Défis sur Objectifs")
	# Stock transformable -> Empire / Atelier.
	var common_ore := ""
	for o in GameData.ORES:
		if GameData.ore_category(o) == "commun":
			common_ore = String(o.id)
			break
	Game.logic.set_active_contract(Game.state, "veines")
	Game.logic._add_ore_stock(Game.state, common_ore, 12)
	main._refresh_hud(true)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(String(Game.logic.recommended_action_info(Game.state).get("subtab", "")) == "atelier", "recommandation : stock transformable orienté vers l'atelier")
	main._recommend_btn.pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(main._current_tab == "empire" and main._empire_subtab == "atelier" and _node_has_text(main.panels_root, "RECETTES DE RAFFINAGE"), "toucher la recommandation d'atelier ouvre Empire sur Atelier")
	# Faille accessible -> Défis / Activités.
	Game.state.ore_stock = {}
	Game.state.biomes_unlocked[5] = true
	Game.state.seals["eveil_faille"] = 1
	main.show_tab("mine")
	main._refresh_hud(true)
	await get_tree().process_frame
	await get_tree().process_frame
	main._recommend_btn.pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(main._current_tab == "quests" and main._quests_subtab == "activities" and _node_has_text(main.panels_root, "Expéditions disponibles"), "toucher la recommandation d'expédition ouvre Défis sur Activités")


func _test_onboarding_ui(main) -> void:
	print("• Onboarding progressif (UI)")
	Game.replace_state_for_debug(Game.logic.new_state(1000.0, "2026-12-17", "2026-12-16"))
	main.show_tab("mine")
	await get_tree().process_frame
	await get_tree().process_frame
	_clear_toasts(main)
	var hud_base: float = UiKit.HUD_HEIGHT + main._safe_top
	var hud_without_rec: float = UiKit.HUD_HEIGHT - UiKit.TOUCH_MIN + main._safe_top
	_check(main._onboarding_card != null and main._onboarding_card.visible and main._hud_height > hud_without_rec + 150.0 and main.mine_view.hud_height == main._hud_height, "onboarding : carte HUD visible et hauteur du HUD étendue")
	var card_rect: Rect2 = main._onboarding_card.get_global_rect()
	_check(card_rect.position.y >= hud_without_rec and card_rect.end.y <= main._hud_height + 1.0, "onboarding : carte sous les actions sans chevauchement, bandeau de recommandation masqué")
	_check(_node_has_text(main._onboarding_card, "ÉTAPE 1 SUR 5") and _node_has_text(main._onboarding_card, "Première frappe") and _node_has_text(main._onboarding_card, "Touche le cristal"), "onboarding : contenu de l'étape 1")
	var cta = main._onboarding_cta_btn
	var skip = main._onboarding_skip_btn
	_check(cta != null and cta.text == "Frapper le cristal" and cta.custom_minimum_size.y >= UiKit.TOUCH_MIN and String(cta.accessibility_name) == "Frapper le cristal", "onboarding : CTA étape 1 nommé et cible tactile 48 dp")
	_check(skip != null and skip.text == "Passer" and skip.custom_minimum_size.y >= UiKit.TOUCH_MIN and String(skip.accessibility_name) == "Passer le guide de démarrage", "onboarding : bouton Passer nommé et cible tactile 48 dp")
	# Focus clavier : les boutons du guide sont focalisables et le focus survit aux rafraîchissements.
	cta.grab_focus()
	await get_tree().process_frame
	var cta_focus_ref = main._onboarding_cta_btn
	main._refresh_hud(true)
	await get_tree().process_frame
	Game.state.shards = 5
	Game._mark_changed()
	await get_tree().process_frame
	_check(cta_focus_ref != null and main._onboarding_cta_btn == cta_focus_ref and cta_focus_ref.has_focus() and cta_focus_ref.focus_mode == Control.FOCUS_ALL and skip.focus_mode == Control.FOCUS_ALL, "onboarding : CTA et Passer focalisables, focus conservé au rafraîchissement sans changement d'étape")
	# Une frappe tactile réelle dans la zone de minage valide l'étape 1.
	_clear_toasts(main)
	var touch := InputEventScreenTouch.new()
	touch.index = 0
	touch.pressed = true
	touch.position = Vector2(540, 900)
	main._unhandled_input(touch)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(int(Game.state.stats.taps) == 1 and int(Game.state.onboarding_step) == 1 and _node_has_text(main._onboarding_card, "ÉTAPE 2 SUR 5") and _node_has_text(main.toast_layer, "Étape validée"), "onboarding : frappe tactile directe → étape 2 et toast")
	# CTA de l'étape 1 depuis un autre onglet : retour à la Mine et frappe.
	Game.replace_state_for_debug(Game.logic.new_state(1000.0, "2026-12-17", "2026-12-16"))
	main.show_tab("forge")
	await get_tree().process_frame
	await get_tree().process_frame
	_clear_toasts(main)
	_check(main._current_tab == "forge" and main._onboarding_card.visible and is_equal_approx(main.panels_root.offset_top, main._hud_height), "onboarding : carte visible sur les panneaux, panneau poussé sous le HUD")
	main._onboarding_cta_btn.pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(main._current_tab == "mine" and int(Game.state.stats.taps) == 1 and int(Game.state.onboarding_step) == 1, "onboarding : CTA étape 1 ramène sur la Mine et frappe le cristal")
	_check(main._onboarding_cta_btn != null and main._onboarding_cta_btn.text == "Ouvrir la Forge" and _node_has_text(main._onboarding_card, "ÉTAPE 2 SUR 5") and _node_has_text(main._onboarding_card, "Première amélioration"), "onboarding : étape 2 affichée après la première frappe")
	_check(_node_has_text(main.toast_layer, "Étape validée") and _node_has_text(main.toast_layer, "Première amélioration"), "onboarding : toast de progression à l'étape validée")
	main._onboarding_cta_btn.pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(main._current_tab == "forge", "onboarding : CTA étape 2 ouvre la Forge")
	_clear_toasts(main)
	main._onboarding_cta_btn.pressed.emit()
	await get_tree().process_frame
	_check(main._current_tab == "forge" and _node_has_text(main.toast_layer, "Améliore le Pic d'Aurore"), "onboarding : CTA déjà sur le bon onglet donne un retour visuel")
	Game.state.shards = 100000
	main._on_buy_upgrade("pickaxe")
	await get_tree().process_frame
	await get_tree().process_frame
	_check(int(Game.state.onboarding_step) == 2 and _node_has_text(main._onboarding_card, "ÉTAPE 3 SUR 5") and _node_has_text(main._onboarding_card, "Sentinelle") and main._onboarding_cta_btn.text == "Ouvrir la Forge", "onboarding : première amélioration → étape Sentinelle")
	main._on_buy_upgrade("sentinel")
	await get_tree().process_frame
	await get_tree().process_frame
	_check(int(Game.state.onboarding_step) == 3 and _node_has_text(main._onboarding_card, "ÉTAPE 4 SUR 5") and _node_has_text(main._onboarding_card, "Empire minier") and main._onboarding_cta_btn.text == "Ouvrir l'Empire", "onboarding : Sentinelle → étape Empire")
	main._empire_subtab = "techs"
	main._onboarding_cta_btn.pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(main._current_tab == "empire" and main._empire_subtab == "machines" and _find_named_button(main.panels_root, "Construire Foreuse sismique") != null, "onboarding : CTA étape 4 ouvre l'Empire sur Installations, même après un autre sous-onglet")
	main._on_buy_machine("drill")
	await get_tree().process_frame
	await get_tree().process_frame
	_check(int(Game.state.onboarding_step) == 4 and _node_has_text(main._onboarding_card, "ÉTAPE 5 SUR 5") and _node_has_text(main._onboarding_card, "Renaissance") and main._onboarding_cta_btn.text == "Ouvrir les Étoiles", "onboarding : installation construite → étape Renaissance")
	main._stars_subtab = "doctrines"
	main._onboarding_cta_btn.pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(main._current_tab == "stars" and main._stars_subtab == "renaissance" and _find_button(main.panels_root, "Renaître") != null, "onboarding : CTA étape 5 ouvre les Étoiles sur Renaissance, même après Doctrines")
	main._stars_subtab = "sceaux"
	main.show_tab("stars")
	await get_tree().process_frame
	await get_tree().process_frame
	main._on_onboarding_cta()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(main._stars_subtab == "renaissance" and _find_button(main.panels_root, "Renaître") != null, "onboarding : CTA déjà sur les Étoiles ramène au sous-onglet Renaissance")
	main.show_tab("stars")
	await get_tree().process_frame
	_clear_toasts(main)
	_clear_toasts(main)
	Game.state.run_shards_earned = Game.logic.prestige_threshold(Game.state)
	main._on_prestige_pressed()
	await get_tree().process_frame
	main._confirm_prestige()
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	_check(int(Game.state.stats.prestiges) == 1 and int(Game.state.onboarding_step) == 5 and Game.logic.onboarding_completed(Game.state), "onboarding : Renaissance valide la dernière étape")
	_check(not main._onboarding_card.visible and is_equal_approx(main._hud_height, hud_base), "onboarding : carte masquée et HUD rétabli à la fin du guide")
	_check(_node_has_text(main.toast_layer, "Guide terminé") and _node_has_text(main.toast_layer, "5 étapes"), "onboarding : toast de fin du guide")
	# Passer / Reprendre et guide dynamique dans les Réglages.
	var s2: Dictionary = Game.logic.new_state(1000.0, "2026-12-17", "2026-12-16")
	s2.stats.taps = 5
	s2.stats.upgrades_bought = 1
	s2.upgrades.pickaxe = 1
	Game.replace_state_for_debug(s2)
	main.show_tab("mine")
	await get_tree().process_frame
	await get_tree().process_frame
	_clear_toasts(main)
	_check(int(Game.state.onboarding_step) == 2 and main._onboarding_card.visible and _node_has_text(main._onboarding_card, "ÉTAPE 3 SUR 5") and _node_has_text(main._onboarding_card, "Sentinelle"), "onboarding : reprise à l'étape 3 (Sentinelle)")
	var full_hud: float = main._hud_height
	main._onboarding_skip_btn.pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(bool(Game.state.onboarding_skipped) and not main._onboarding_card.visible and is_equal_approx(main._hud_height, hud_base), "onboarding : Passer masque la carte et rétablit le HUD")
	_check(_node_has_text(main.toast_layer, "Guide masqué"), "onboarding : toast après Passer")
	main._open_modal("settings")
	await get_tree().process_frame
	await get_tree().process_frame
	_check(_node_has_text(main.modal_layer, "Guide de démarrage") and not _node_has_text(main.modal_layer, "Comment jouer") and not _node_has_text(main.modal_layer, "Touche le cristal pour frapper"), "réglages : guide dynamique à la place de l'ancienne carte statique")
	_check(_node_has_text(main.modal_layer, "Masqué à l'étape 3 sur 5") and _node_has_text(main.modal_layer, "Validée") and _node_has_text(main.modal_layer, "Masquée") and _node_has_text(main.modal_layer, "À venir"), "réglages : états du guide masqué (validée, masquée, à venir)")
	var resume_btn = _find_named_button(main.modal_layer, "Reprendre le guide de démarrage")
	_check(resume_btn != null and resume_btn.text == "Reprendre le guide" and resume_btn.custom_minimum_size.y >= UiKit.TOUCH_MIN, "réglages : bouton Reprendre le guide nommé et cible tactile 48 dp")
	if resume_btn != null:
		resume_btn.pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(not main._modal_open and not bool(Game.state.onboarding_skipped) and main._onboarding_card.visible and is_equal_approx(main._hud_height, full_hud), "onboarding : Reprendre ferme les réglages et restaure la carte")
	_check(_node_has_text(main.toast_layer, "Guide de démarrage repris"), "onboarding : toast après Reprendre")
	main._open_modal("settings")
	await get_tree().process_frame
	await get_tree().process_frame
	_check(_node_has_text(main.modal_layer, "Étape 3 sur 5 : Sentinelle.") and _node_has_text(main.modal_layer, "En cours") and _node_has_text(main.modal_layer, "Validée") and _node_has_text(main.modal_layer, "À venir"), "réglages : guide actif avec états mêlés")
	_check(_find_named_button(main.modal_layer, "Reprendre le guide de démarrage") == null, "réglages : pas de bouton Reprendre quand le guide est actif")
	main.close_modal()
	await get_tree().process_frame
	var done_state: Dictionary = Game.logic.new_state(1000.0, "2026-12-17", "2026-12-16")
	done_state.stats.taps = 10
	done_state.stats.prestiges = 1
	done_state.onboarding_step = 5
	Game.replace_state_for_debug(done_state)
	await get_tree().process_frame
	main._open_modal("settings")
	await get_tree().process_frame
	await get_tree().process_frame
	_check(_node_has_text(main.modal_layer, "Terminé : les 5 étapes sont validées.") and _find_named_button(main.modal_layer, "Reprendre le guide de démarrage") == null, "réglages : guide terminé")
	main.close_modal()
	await get_tree().process_frame
	# Espace vertical extrême : la carte se replie pour ne rien chevaucher.
	Game.replace_state_for_debug(Game.logic.new_state(1000.0, "2026-12-17", "2026-12-16"))
	main.show_tab("mine")
	await get_tree().process_frame
	await get_tree().process_frame
	main.debug_set_safe_insets(0.0, 144.0, 0.0, 144.0)
	await get_tree().process_frame
	_check(not main._onboarding_card.visible and not main._recommend_btn.visible and is_equal_approx(main._hud_height, UiKit.HUD_HEIGHT - UiKit.TOUCH_MIN + 144.0), "onboarding : carte repliée sous forte contrainte verticale")
	var combo_x: Rect2 = main.mine_view._combo_rect()
	var sentinel_x: Rect2 = main.mine_view._sentinel_rect()
	_check(combo_x.end.y <= sentinel_x.position.y - 8.0 and sentinel_x.end.y <= 1920.0 - main._nav_height - 4.0, "onboarding : Combo et Sentinelle sans chevauchement sous forte contrainte")
	main.debug_set_safe_insets(0.0, 0.0, 0.0, 0.0)
	await get_tree().process_frame
	_check(main._onboarding_card.visible and main._hud_height > hud_without_rec + 150.0, "onboarding : carte restaurée quand l'espace revient")


func _test_touch_scroll(main) -> void:
	print("• Défilement tactile depuis boutons et cartes")
	var st: Dictionary = Game.logic.new_state(1000.0, "2026-12-17", "2026-12-16")
	st.onboarding_step = 5
	st.shards = 500000
	Game.replace_state_for_debug(st)
	await get_tree().process_frame
	main.show_tab("forge")
	await get_tree().process_frame
	await get_tree().process_frame
	var scroll := _find_scroll(main.panels_root)
	_check(scroll != null, "défilement tactile : panneau Forge avec ScrollContainer")
	if scroll == null:
		return
	var btn := _find_button(main.panels_root, "Améliorer")
	_check(btn != null and scroll.scroll_deadzone == UiKit.SCROLL_DEADZONE, "défilement tactile : bouton Forge présent et zone morte configurée")
	if btn == null:
		return
	# Un glissement commencé sur un bouton fait défiler le panneau sans déclencher l'achat.
	scroll.scroll_vertical = 0
	await get_tree().process_frame
	var center: Vector2 = btn.get_global_rect().get_center()
	var pickaxe_before: int = Game.logic.upgrade_level(Game.state, "pickaxe")
	await _touch_drag(center, Vector2(0, -300))
	_check(scroll.scroll_vertical > 0, "glissement tactile depuis un bouton : le panneau défile")
	_check(Game.logic.upgrade_level(Game.state, "pickaxe") == pickaxe_before, "glissement tactile depuis un bouton : aucun achat déclenché")
	# Un glissement commencé sur une carte (hors bouton) fait aussi défiler le panneau.
	scroll.scroll_vertical = 0
	await get_tree().process_frame
	await get_tree().process_frame
	var card_pos := Vector2(scroll.get_global_rect().position.x + 200.0, center.y)
	await _touch_drag(card_pos, Vector2(0, -300))
	_check(scroll.scroll_vertical > 0, "glissement tactile depuis une carte : le panneau défile")
	# Un tap avec une légère secousse reste un clic et ne fait pas défiler.
	scroll.scroll_vertical = 0
	await get_tree().process_frame
	await get_tree().process_frame
	btn = _find_button(main.panels_root, "Améliorer")
	var tap_center: Vector2 = btn.get_global_rect().get_center()
	var tap_before: int = Game.logic.upgrade_level(Game.state, "pickaxe")
	await _touch_drag(tap_center, Vector2(6, 0), 1)
	await get_tree().process_frame
	await get_tree().process_frame
	var scroll_after_tap := _find_scroll(main.panels_root)
	_check(Game.logic.upgrade_level(Game.state, "pickaxe") == tap_before + 1 and scroll_after_tap != null and scroll_after_tap.scroll_vertical == 0, "tap sur bouton dans une zone défilante : achat déclenché sans défilement")
	# Modale des sanctuaires : glissement depuis un bouton de la liste.
	Game.state.shards = 100000
	main._open_modal("biomes")
	await get_tree().process_frame
	await get_tree().process_frame
	var mscroll := _find_scroll(main.modal_layer)
	var mbtn := _find_named_button(main.modal_layer, "Profondeur Galeries de quartz")
	_check(mscroll != null and mbtn != null and not mbtn.disabled, "défilement tactile : modale des sanctuaires avec bouton actif")
	if mscroll != null and mbtn != null:
		mscroll.scroll_vertical = 0
		await get_tree().process_frame
		await _touch_drag(mbtn.get_global_rect().get_center(), Vector2(0, -300))
		_check(mscroll.scroll_vertical > 0 and main._modal_open and int(Game.state.current_biome) == 0 and int(Game.state.current_depth) == 0 and not Game.logic.depth_unlocked(Game.state, 0, 1), "modale des sanctuaires : glissement depuis un bouton actif défile sans déclencher son action")
	main.close_modal()
	await get_tree().process_frame
	main.show_tab("mine")
	await get_tree().process_frame


func _test_off_tab_aging(main) -> void:
	# Vieillissement des effets hors onglet Mine (secousse, effets, impacts).
	var mv = main.mine_view
	var prev_sentinel: int = int(Game.state.upgrades.get("sentinel", 0))
	var prev_hp: float = float(Game.state.block.hp)
	var prev_max_hp: float = float(Game.state.block.max_hp)
	var prev_auto: float = float(Game.state.auto_timer)
	var prev_fever: float = float(Game.state.fever_meter)
	main.show_tab("mine")
	await get_tree().process_frame
	Game.state.upgrades.sentinel = maxi(1, prev_sentinel)
	Game.state.auto_timer = -100000.0
	Game.state.block.hp = 1.0e12
	Game.state.block.max_hp = 1.0e12
	mv.fx.clear_all()
	mv._shake_power = 0.0
	mv._combo_pulse = 0.0
	mv._swing_t = 1.0
	main.show_tab("forge")
	await get_tree().process_frame
	# Une frappe de la Sentinelle arrive pendant que l'onglet Forge est affiché.
	Game.state.auto_timer = Game.logic.sentinel_interval(Game.state)
	mv._combo_pulse = 1.0
	mv.fx.flash(Color.WHITE, 0.45, 0.2)
	await get_tree().process_frame
	await get_tree().process_frame
	Game.state.auto_timer = -100000.0
	_check(not mv.is_visible_in_tree() and not mv.fx.is_visible_in_tree() and not mv.block_view.is_visible_in_tree(), "onglet Forge : Mine, effets et cristal cachés")
	_check(mv.fx._beams.size() >= 1 and mv.fx._particles.size() > 0 and mv.fx._rings.size() >= 1 and mv.fx._texts.size() >= 1 and mv.fx._flash_life > 0.0, "frappe automatique hors onglet : faisceau, éclats, anneau, texte et flash créés")
	_check(mv._shake_power > 0.0 and mv.block_view.hit_flash > 0.0 and mv.block_view.hit_shake > 0.0 and mv._combo_pulse > 0.0, "frappe automatique hors onglet : secousse, impact et impulsion actifs")
	var shake0: float = mv._shake_power
	var pulse0: float = mv._combo_pulse
	var hit_flash0: float = mv.block_view.hit_flash
	var hit_shake0: float = mv.block_view.hit_shake
	var fx_flash0: float = mv.fx._flash_life
	var particles0: int = mv.fx._particles.size()
	mv.block_view.appear_t = 0.0
	mv.block_view.modulate.a = 0.0
	await get_tree().create_timer(0.25).timeout
	_check(mv._shake_power < shake0 and mv._combo_pulse < pulse0 and mv.block_view.hit_flash < hit_flash0 and mv.block_view.hit_shake < hit_shake0 and mv.fx._flash_life < fx_flash0 and mv.fx._particles.size() <= particles0 and mv.block_view.appear_t > 0.5, "hors onglet Mine : secousse, impulsion, impact, flash et apparition vieillissent")
	await get_tree().create_timer(1.15).timeout
	_check(mv.fx._particles.is_empty() and mv.fx._rings.is_empty() and mv.fx._texts.is_empty() and mv.fx._beams.is_empty() and mv.fx._flash_life == 0.0 and not mv.fx.is_processing(), "hors onglet Mine : particules, anneaux, textes, faisceaux et flash éteints, traitement arrêté")
	_check(mv._shake_power == 0.0 and mv._combo_pulse == 0.0 and mv.block_view.hit_flash == 0.0 and mv.block_view.hit_shake == 0.0 and mv.block_view.appear_t >= 1.0 and mv.block_view.modulate.a >= 0.99, "hors onglet Mine : secousse, impulsion, impact et apparition terminés")
	main.show_tab("mine")
	await get_tree().process_frame
	_check(mv.is_visible_in_tree() and mv.fx._particles.is_empty() and mv.fx._rings.is_empty() and mv.fx._texts.is_empty() and mv.fx._beams.is_empty() and mv.fx._flash_life == 0.0 and not mv.fx.is_processing() and mv._shake_power == 0.0 and mv.block_view.hit_flash == 0.0 and mv.block_view.hit_shake == 0.0 and mv.block_view.modulate.a >= 0.99, "retour sur la Mine : aucune rafale ni secousse rejouée, cristal visible")
	Game.state.upgrades.sentinel = prev_sentinel
	Game.state.block.hp = prev_hp
	Game.state.block.max_hp = prev_max_hp
	Game.state.auto_timer = prev_auto
	Game.state.fever_meter = prev_fever
	mv.set_visual_tiers(VisualTiers.tiers_for_state(Game.state))
	await get_tree().process_frame


func _test_sfx_music_gating() -> void:
	# Synthèse audio conditionnée à la musique : démarrage musique coupée, Renaissance à la demande, réactivation.
	var sfx_script = load("res://scripts/sfx.gd")
	var sfx = sfx_script.new()
	add_child(sfx)
	# Même ordre qu'au démarrage réel : apply_settings (musique coupée) avant l'appel différé de synthèse.
	sfx.apply_settings({"sfx": true, "music": false})
	await get_tree().process_frame
	_check(bool(sfx._ready_done) and bool(sfx._streams.has("hit")) and not sfx._streams.has("music") and not sfx._streams.has("prestige") and not bool(sfx._music_started) and sfx._music_thread == null and sfx._music_player.stream == null and not bool(sfx._music_player.playing), "musique coupée au démarrage : effets courts prêts, musique et Renaissance non synthétisées")
	sfx.play("prestige")
	var prestige_stream = sfx._streams.get("prestige", null)
	var prestige_played := false
	for p in sfx._players:
		if bool(p.playing) and p.stream == prestige_stream:
			prestige_played = true
	_check(prestige_stream is AudioStreamWAV and (prestige_stream as AudioStreamWAV).data.size() > 0 and prestige_played and not sfx._streams.has("music") and not bool(sfx._music_started) and sfx._music_thread == null, "son de Renaissance synthétisé à la demande et joué, sans lancer la musique")
	sfx.play("prestige")
	_check(sfx._streams.get("prestige", null) == prestige_stream, "son de Renaissance réutilisé sans nouvelle synthèse")
	sfx.apply_settings({"sfx": true, "music": true})
	_check(bool(sfx._music_started) and sfx._music_thread != null, "réactivation de la musique : synthèse lancée en arrière-plan")
	var deadline: int = Time.get_ticks_msec() + 10000
	while sfx._music_thread != null and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	var music_stream = sfx._streams.get("music", null)
	_check(sfx._music_thread == null and music_stream is AudioStreamWAV and (music_stream as AudioStreamWAV).loop_mode == AudioStreamWAV.LOOP_FORWARD and (music_stream as AudioStreamWAV).mix_rate == 11025 and (music_stream as AudioStreamWAV).data.size() > 0 and sfx._streams.get("prestige", null) == prestige_stream, "musique synthétisée en arrière-plan (boucle 11 025 Hz), son de Renaissance conservé")
	_check(sfx._music_player.stream == music_stream and bool(sfx._music_player.playing) and not bool(sfx._music_player.stream_paused), "lecteur de musique prêt et en lecture après réactivation")
	sfx.apply_settings({"sfx": true, "music": false})
	var stopped_off: bool = not bool(sfx._music_player.playing)
	sfx.apply_settings({"sfx": true, "music": true})
	_check(stopped_off and bool(sfx._music_player.playing) and sfx._music_player.stream == music_stream and sfx._music_thread == null, "coupure puis réactivation : lecture reprise sans nouvelle synthèse")
	sfx.apply_settings({"sfx": false, "music": false})
	remove_child(sfx)
	sfx.queue_free()
	await get_tree().process_frame


func _test_autoload_music_toggle(main) -> void:
	# Réglage Musique de l'interface : coupure et réactivation du lecteur de l'autoload Sfx.
	var deadline: int = Time.get_ticks_msec() + 8000
	while Sfx._music_thread != null and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	_check(Sfx._music_thread == null and Sfx._streams.has("music") and bool(Sfx._music_player.playing), "musique de l'autoload prête et en lecture")
	main._on_setting("music", false)
	await get_tree().process_frame
	_check(not bool(Game.state.settings.music) and not bool(Sfx._music_on) and not bool(Sfx._music_player.playing), "réglage Musique coupé : lecteur arrêté")
	main._on_setting("music", true)
	await get_tree().process_frame
	_check(bool(Game.state.settings.music) and bool(Sfx._music_on) and bool(Sfx._music_player.playing) and Sfx._music_thread == null, "réglage Musique réactivé : lecture reprise sans nouvelle synthèse")


func _ready() -> void:
	call_deferred("_run")


func _run() -> void:
	print("=== Test UI Block Miner ===")
	Game.persist_enabled = false
	var fresh: Dictionary = Game.logic.new_state(1000.0, "2026-12-17", "2026-12-16")
	Game.replace_state_for_debug(fresh)
	Game.load_note = "Sauvegarde de secours restaurée."

	var scene: PackedScene = load("res://scenes/main.tscn")
	_check(scene != null, "scène main.tscn chargée")
	if scene == null:
		get_tree().quit(1)
		return
	var main = scene.instantiate()
	add_child(main)
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame

	_check(main.mine_view != null, "MineView instanciée")
	_check(main.background != null, "AuroreBackground instanciée")
	_check(main.background._shader_rect.get_index() == 0, "shader du ciel dessiné en premier, sous le décor")
	_check(main.background._rays_layer.get_index() < main.background._static_layer.get_index() and main.background._static_layer.get_index() < main.background._fx_layer.get_index() and main.background._fx_layer.get_index() < main.background._fade_layer.get_index(), "calques vectoriels ordonnés : rayons, décor fixe, effets, voile de bas")
	_check(main.mine_view._static_bg_layer.get_index() < main.mine_view._dynamic_layer.get_index() and main.mine_view._dynamic_layer.get_index() < main.mine_view._static_fg_layer.get_index() and main.mine_view._static_fg_layer.get_index() < main.mine_view.block_view.get_index() and main.mine_view.block_view.get_index() < main.mine_view.fx.get_index(), "calques MineView ordonnés : décor fixe, éléments animés, textes fixes, cristal, effets")
	var crystal = main.mine_view.block_view
	crystal._resolve_palette()
	var facet_ok: bool = crystal._verts.size() > 0 and crystal._facet_pts.size() == crystal._verts.size() * 3 and crystal._facet_idx.size() == crystal._verts.size() * 3 and crystal._facet_vcols.size() == crystal._verts.size() * 3 and crystal._diamond_buf.size() == 4 and crystal._sparkle_buf.size() == 8
	_check(facet_ok, "facettes du cristal précalculées en triangles et tampons réutilisés")
	_check(main.nav_buttons.size() == 6, "6 onglets de navigation")
	_check(main._current_tab == "mine", "onglet initial = Mine")
	_check(main._hud_labels.has("shards") and main._hud_labels.has("crystals") and main._hud_labels.has("stardust"), "pastilles HUD présentes")
	_check(main._hud_pills.has("shards") and main._hud_pills["shards"].visible and main._hud_pills.has("crystals") and not main._hud_pills["crystals"].visible and main._hud_pills.has("stardust") and not main._hud_pills["stardust"].visible, "HUD : seuls les éclats sont visibles au départ (divulgation progressive)")
	_check(main._recommend_btn != null and not main._recommend_btn.visible and main._onboarding_card.visible, "HUD : la recommandation laisse la place au guide de démarrage")
	_check(main.toast_layer.get_child_count() >= 1 and Game.load_note == "", "note de restauration affichée au démarrage")

	# Accessibilité : noms des onglets et boutons icône, tailles HUD.
	var expected_tabs := ["Mine", "Forge", "Empire", "Reliques", "Étoiles", "Défis"]
	var tabs_named := true
	for i in main.nav_buttons.size():
		if String(main.nav_buttons[i].accessibility_name) != String(expected_tabs[i]):
			tabs_named = false
	_check(tabs_named, "les 6 onglets ont un nom accessible")
	_check(main._settings_btn != null and main._settings_btn.accessibility_name == "Réglages", "bouton icône Réglages nommé")
	_check(main._biome_btn != null and String(main._biome_btn.accessibility_name).begins_with("Sanctuaire"), "bouton HUD Sanctuaire nommé")
	_check(main._ritual_btn != null and main._ritual_btn.accessibility_name == "Rituel du jour", "bouton HUD Rituel du jour nommé")
	_check(_font_size_of(main.hud, "ÉCLATS") == 24 and _font_size_of(main.hud, "SANCTUAIRE") == 24, "légendes du HUD agrandies à 24 px")
	_check(main.hud.get_index() < main.panels_root.get_index() and main.panels_root.get_index() < main.nav_bar.get_index() \
			and main.nav_bar.get_index() < main.modal_layer.get_index() and main.modal_layer.get_index() < main.toast_layer.get_index(), "ordre de lecture HUD, panneaux, onglets, modales, toasts")
	_check(main.hud.z_index == 1 and main.modal_layer.z_index == 2 and main.toast_layer.z_index == 3, "ordre de dessin d'origine conservé par z_index")
	_check(main.hud.get("a11y_hidden") == false and main.nav_bar.get("a11y_hidden") == false and main.panels_root.get("a11y_hidden") == false, "arrière-plan exposé aux lecteurs d'écran hors modale")

	# Frappes.
	for i in 6:
		main.debug_tap()
	await get_tree().process_frame
	_check(int(Game.state.stats.taps) == 6, "6 frappes enregistrées")
	_check(int(Game.state.shards) > 0, "éclats gagnés après frappes")

	# Onglets.
	var bg_layers_hidden := true
	var bg_fade_visible := true
	var bg_shader_frozen := true
	for tab in ["forge", "empire", "relics", "stars", "quests"]:
		main.show_tab(tab)
		await get_tree().process_frame
		await get_tree().process_frame
		_check(main._current_tab == tab and main.panels_root.visible and main.panels_root.get_child_count() >= 2, "onglet %s construit" % tab)
		var bg: AuroreBackground = main.background
		if bg._fx_layer.visible or bg._rays_layer.visible or bg.is_processing():
			bg_layers_hidden = false
		if not bg._fade_layer.visible:
			bg_fade_visible = false
		var shader_t := float(bg._mat.get_shader_parameter("shader_time"))
		await get_tree().process_frame
		await get_tree().process_frame
		if not is_equal_approx(float(bg._mat.get_shader_parameter("shader_time")), shader_t):
			bg_shader_frozen = false
		var tab_buttons: Array = []
		_collect_buttons(main, tab_buttons)
		var unnamed := 0
		for b in tab_buttons:
			var btn := b as Button
			if btn.is_visible_in_tree() and btn.text == "" and String(btn.accessibility_name) == "":
				unnamed += 1
		_check(unnamed == 0, "boutons visibles nommés pour TalkBack (onglet %s)" % tab)
	_check(bg_layers_hidden and bg_fade_visible, "calques animés du fond masqués, voile de bas conservé et script arrêté hors onglet Mine")
	_check(bg_shader_frozen, "temps du shader du fond figé hors onglet Mine")
	main.show_tab("mine")
	await get_tree().process_frame
	_check(main._current_tab == "mine" and not main.panels_root.visible and main.mine_view.visible, "retour à l'onglet Mine")
	Game.state.combo = 0
	await get_tree().process_frame
	await get_tree().process_frame
	var mine_v = main.mine_view
	var bg_paints0: int = mine_v._redraw_static_bg_count
	var fg_paints0: int = mine_v._redraw_static_fg_count
	var dyn_paints0: int = mine_v._redraw_dynamic_count
	await get_tree().create_timer(0.15).timeout
	_check(mine_v._redraw_static_bg_count == bg_paints0 and mine_v._redraw_static_fg_count == fg_paints0 and mine_v._redraw_dynamic_count > dyn_paints0, "au repos, les calques fixes de MineView restent en cache (seul le calque animé se met à jour)")
	_check(main.background._fx_layer.visible and main.background._rays_layer.visible and main.background._fade_layer.visible and main.background.is_processing(), "calques animés du fond réaffichés sur l'onglet Mine")
	var bg_t0 := float(main.background._mat.get_shader_parameter("shader_time"))
	await get_tree().process_frame
	await get_tree().process_frame
	_check(float(main.background._mat.get_shader_parameter("shader_time")) > bg_t0, "temps du shader du fond relancé sur l'onglet Mine")

	# Forge.
	Game.state.shards = 500000
	main.show_tab("forge")
	await get_tree().process_frame
	main._on_buy_upgrade("pickaxe")
	await get_tree().process_frame
	_check(Game.logic.upgrade_level(Game.state, "pickaxe") == 1, "achat Pic d'Aurore")
	main._on_buy_upgrade("sentinel")
	await get_tree().process_frame
	_check(Game.logic.sentinel_active(Game.state), "achat Sentinelle")
	main._on_buy_upgrade("fortune")
	await get_tree().process_frame
	_check(Game.logic.upgrade_level(Game.state, "fortune") == 1, "achat Veine dorée")

	# Reliques.
	Game.state.relics["plume"] = 1
	Game.state.crystals = 100
	main.show_tab("relics")
	await get_tree().process_frame
	_check(main._hud_pills["crystals"].visible and not main._hud_pills["stardust"].visible, "HUD : les cristaux apparaissent dès la première relique, pas la poussière")
	_check(_font_size_of(main.panels_root, "Cristaux") == 27, "libellé Cristaux agrandi à 27 px")
	_check(_font_size_of(main.panels_root, "Prochain niveau") == 28, "texte Prochain niveau agrandi à 28 px")
	main._on_refine_relic("plume")
	await get_tree().process_frame
	_check(Game.logic.relic_level(Game.state, "plume") == 2, "affinage Plume de Phénix")

	# Empire : installations, technologies et énergie.
	Game.state.shards = 500000
	Game.state.research = 200
	Game.state.cores = 20
	main.show_tab("empire")
	await get_tree().process_frame
	await get_tree().process_frame
	_check(main._current_tab == "empire" and _node_has_text(main.panels_root, "EMPIRE MINIER") and _find_button(main.panels_root, "Installations") != null, "onglet Empire construit")
	var has_ore: bool = Game.logic.collection_count(Game.state) > 0 or Game.logic.ore_stock_total(Game.state) > 0
	_check(_find_button(main.panels_root, "Éternité") == null and (_find_button(main.panels_root, "Atelier") != null) == has_ore, "Empire : Éternité masquée et Atelier montré seulement avec du minerai")
	_check(_node_has_text(main.panels_root, "Foreuse sismique") and _node_has_text(main.panels_root, "Énergie"), "installations et énergie affichées")
	_check(not _node_has_text(main.panels_root, "BILAN ÉNERGÉTIQUE") and _find_named_button(main.panels_root, "Mode de Foreuse sismique") == null, "Empire : pas de bouton Mode ni de bilan énergétique avant la première machine")
	_check(_find_named_button(main.panels_root, "Construire Foreuse sismique") != null and _find_button(main.panels_root, "Construire") != null, "Empire : bouton Construire nommé avec la machine")
	main._on_buy_machine("drill")
	await get_tree().process_frame
	_check(Game.logic.machine_level(Game.state, "drill") == 1 and Game.logic.drill_active(Game.state), "achat d'une foreuse depuis l'Empire")
	_check(_find_named_button(main.panels_root, "Améliorer Foreuse sismique") != null and not _node_has_text(main.panels_root, "Frappe le filon automatiquement"), "Empire : le bouton devient Améliorer et la description de découverte disparaît")
	_check(_find_named_button(main.panels_root, "Mode de Foreuse sismique") != null and _find_named_button(main.panels_root, "Installer un module sur Foreuse sismique") == null and _node_has_text(main.panels_root, "BILAN ÉNERGÉTIQUE"), "Empire : Mode et bilan affichés après construction, module masqué sans kit")
	main._on_switch_empire_subtab("techs")
	await get_tree().process_frame
	await get_tree().process_frame
	_check(main._empire_subtab == "techs" and _node_has_text(main.panels_root, "Frappe affûtée") and _node_has_text(main.panels_root, "DESTRUCTION"), "arbre technologique affiché")
	main._on_buy_tech("frappe")
	await get_tree().process_frame
	_check(Game.logic.tech_level(Game.state, "frappe") == 1, "technologie étudiée depuis l'Empire")
	main._on_switch_empire_subtab("machines")
	await get_tree().process_frame

	# Éternité : sous-onglet masqué sans l'Éveil de la Faille, puis Forge primordiale achetable et au maximum.
	Game.state.seals.erase("eveil_faille")
	Game.state.cores = 1000
	Game.state.research = 100000
	main._rebuild_panel(false)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(main._empire_subtab == "machines" and _find_button(main.panels_root, "Éternité") == null, "sous-onglet Éternité masqué sans l'Éveil de la Faille")
	main._on_switch_empire_subtab("eternity")
	await get_tree().process_frame
	_check(main._empire_subtab == "machines", "sous-onglet Éternité inaccessible tant qu'il est verrouillé")
	Game.state.seals["eveil_faille"] = 1
	main._rebuild_panel(false)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(_find_button(main.panels_root, "Éternité") != null, "sous-onglet Éternité révélé par l'Éveil de la Faille")
	main._on_switch_empire_subtab("eternity")
	await get_tree().process_frame
	await get_tree().process_frame
	_check(main._empire_subtab == "eternity" and _node_has_text(main.panels_root, "FORGE PRIMORDIALE") and _node_has_text(main.panels_root, "Noyau primordial") and _find_button(main.panels_root, "Fondre") != null, "sous-onglet Éternité affiché après l'Éveil de la Faille")
	var forge_before: int = Game.logic.eternal_level(Game.state)
	main._on_buy_eternal()
	await get_tree().process_frame
	_check(Game.logic.eternal_level(Game.state) == forge_before + 1 and _node_has_text(main.panels_root, "Niv. %d" % (forge_before + 1)), "Forge primordiale fondue depuis l'Empire")
	Game.state.eternal_level = GameData.ETERNAL_MAX_LEVEL
	main._rebuild_panel(false)
	await get_tree().process_frame
	_check(_node_has_text(main.panels_root, "Niveau max") and _find_button(main.panels_root, "Fondre") == null, "Forge primordiale au niveau maximum")
	Game.state.eternal_level = forge_before + 1
	main._on_switch_empire_subtab("machines")
	await get_tree().process_frame

	# Défilement : conservé pendant les reconstructions, remis en haut au changement d'onglet/sous-onglet.
	var empire_scroll := _find_scroll(main.panels_root)
	_check(empire_scroll != null, "panneau Empire défilable")
	if empire_scroll != null:
		empire_scroll.scroll_vertical = 420
		await get_tree().process_frame
	main.show_tab("forge")
	await get_tree().process_frame
	await get_tree().process_frame
	_check(_panel_scroll(main) == 0, "changement d'onglet : défilement remis en haut")
	main.show_tab("empire")
	await get_tree().process_frame
	await get_tree().process_frame
	var scroll2 := _find_scroll(main.panels_root)
	if scroll2 != null:
		scroll2.scroll_vertical = 500
		await get_tree().process_frame
	main._on_switch_empire_subtab("techs")
	await get_tree().process_frame
	await get_tree().process_frame
	_check(_panel_scroll(main) == 0 and main._empire_subtab == "techs", "changement de sous-onglet : défilement remis en haut")
	main._on_switch_empire_subtab("machines")
	await get_tree().process_frame

	# Toasts : sous le HUD sur la Mine, au-dessus de la barre d'onglets sur les panneaux.
	main.show_tab("mine")
	await get_tree().process_frame
	_check(main.toast_layer.anchor_top == 0.0 and main.toast_layer.anchor_bottom == 0.0, "toasts sous le HUD sur la Mine")
	main.show_tab("forge")
	await get_tree().process_frame
	_check(main.toast_layer.anchor_top == 1.0 and main.toast_layer.offset_bottom <= -main._nav_height, "toasts au-dessus de la barre d'onglets sur les panneaux")
	for old_toast in main.toast_layer.get_children():
		main.toast_layer.remove_child(old_toast)
		old_toast.queue_free()
	main._update_toast_backdrop()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(main.toast_backdrop != null and not main.toast_backdrop.visible, "bandeau de toast masqué sans notification")
	# Isole le test des toasts automatiques du jeu (indices, événements) pendant l'attente.
	Game.set_process(false)
	main.set_process(false)
	main._toast("Toast de test", "info", 0.05)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(main.toast_backdrop.visible, "bandeau opaque affiché derrière un toast sur un panneau")
	await get_tree().create_timer(0.9).timeout
	await get_tree().process_frame
	_check(not main.toast_backdrop.visible, "bandeau masqué après disparition du toast")
	main.set_process(true)
	Game.set_process(true)

	# Codex dans l'onglet Reliques.
	Game.state.collection["aube_0_0"] = 1
	main.show_tab("relics")
	await get_tree().process_frame
	main._on_switch_relics_subtab("collection")
	await get_tree().process_frame
	await get_tree().process_frame
	_check(main._relics_subtab == "collection" and _find_button(main.panels_root, "Codex") != null and _find_button(main.panels_root, "Collection") == null and _node_has_text(main.panels_root, "Codex des minerais") and _node_has_text(main.panels_root, "Cristal d'aube") and _node_has_text(main.panels_root, "???"), "codex des minerais affiché sous son vrai nom")
	main._on_switch_relics_subtab("relics")
	await get_tree().process_frame

	# Constellation.
	Game.state.stardust = 20
	main.show_tab("stars")
	await get_tree().process_frame
	_check(main._hud_pills["stardust"].visible, "HUD : la poussière stellaire apparaît avec la première Renaissance")
	main._on_switch_stars_subtab("constellations")
	await get_tree().process_frame
	main._on_buy_constellation("clarte")
	await get_tree().process_frame
	_check(Game.logic.constellation_level(Game.state, "clarte") == 1, "éveil Clarté")

	# Défis.
	Game.state.daily.taps = 150
	Game.state.stats.blocks_broken = 1
	main.show_tab("quests")
	await get_tree().process_frame
	_check(Game.logic.is_quest_claimable(Game.state, 0), "quête 0 terminée")
	main._on_claim_quest(0)
	await get_tree().process_frame
	_check(bool(Game.state.quests.claimed[0]), "quête 0 réclamée")
	main._on_claim_blessing()
	await get_tree().process_frame
	_check(String(Game.state.blessing.last_date) == Game.today(), "rituel du jour réclamé")
	main._on_claim_achievement("first_break")
	await get_tree().process_frame
	_check(bool(Game.state.achievements_claimed.get("first_break", false)), "exploit réclamé")
	Game.state.stats.rare_blocks = 3
	main.show_tab("quests")
	await get_tree().process_frame
	await get_tree().process_frame
	_check(_node_has_text(main.panels_root, "QUÊTES DU JOUR") and not _node_has_text(main.panels_root, "CHRONIQUES DE L'EMPIRE") and not _node_has_text(main.panels_root, "TABLEAU DE BORD"), "Défis : l'onglet Aujourd'hui montre seulement le rituel et les quêtes")
	main._on_switch_quests_subtab("objectives")
	await get_tree().process_frame
	await get_tree().process_frame
	_check(main._quests_subtab == "objectives" and _node_has_text(main.panels_root, "CHRONIQUES DE L'EMPIRE") and _node_has_text(main.panels_root, "Le filon rare") and _node_has_text(main.panels_root, "EXPLOITS"), "chroniques et exploits affichés dans Objectifs")
	main._on_claim_milestone("m_rare")
	await get_tree().process_frame
	_check(bool(Game.state.milestones_claimed.get("m_rare", false)), "chronique réclamée depuis les Défis")

	# Défis de rendement : sous-onglet Activités masqué sans l'Éveil de la Faille, puis répétables et bornés.
	Game.state.challenge_tier = 0
	Game.state.run_shards_earned = 5000000
	Game.state.cores = 0
	Game.state.research = 0
	Game.state.seals.erase("eveil_faille")
	main._rebuild_panel(false)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(_find_button(main.panels_root, "Activités") == null and not _node_has_text(main.panels_root, "DÉFIS DE RENDEMENT") and _find_named_button(main.panels_root, "Défi de rendement") == null, "activités et défis de rendement masqués sans l'Éveil de la Faille")
	Game.state.seals["eveil_faille"] = 1
	main._rebuild_panel(false)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(_find_button(main.panels_root, "Activités") != null, "sous-onglet Activités révélé par l'Éveil de la Faille")
	main._on_switch_quests_subtab("activities")
	await get_tree().process_frame
	await get_tree().process_frame
	_check(main._quests_subtab == "activities" and _node_has_text(main.panels_root, "Moisson de l'ère") and _node_has_text(main.panels_root, "Palier suivant : Cadence hors-ligne"), "défi de rendement affiché dans Activités")
	main._on_claim_challenge()
	await get_tree().process_frame
	_check(Game.logic.challenge_tier(Game.state) == 1 and int(Game.state.cores) == 6 and int(Game.state.research) == 120 and _node_has_text(main.panels_root, "Cadence hors-ligne"), "défi de rendement réclamé")
	Game.state.challenge_tier = GameData.CHALLENGE_MAX_TIER
	main._rebuild_panel(false)
	await get_tree().process_frame
	_check(_node_has_text(main.panels_root, "Tous les paliers de rendement sont terminés") and _find_button(main.panels_root, "Terminé") != null, "défis de rendement au palier maximum")
	Game.state.seals.erase("eveil_faille")
	Game.state.challenge_tier = 0
	main._rebuild_panel(false)
	await get_tree().process_frame

	# Modale des sanctuaires.
	Game.state.shards = 10000
	main._open_modal("biomes")
	await get_tree().process_frame
	await get_tree().process_frame
	_check(main._modal_open and main._modal_kind == "biomes", "modale sanctuaires ouverte")
	_check(_font_size_of(main.modal_layer, "Dureté") == 28, "stats de biome agrandies à 28 px")
	_check(main._modal_close_btn.has_focus() and main.nav_buttons[0].get_focus_mode_with_override() == Control.FOCUS_NONE, "focus piégé dans la modale des sanctuaires")
	main._on_unlock_biome(1)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(bool(Game.state.biomes_unlocked[1]) and int(Game.state.current_biome) == 1, "Canopée de Jade débloquée et visitée")
	_check(not main._modal_open and main._current_tab == "mine", "modale fermée après déblocage")
	# Profondeurs dans la modale des sanctuaires.
	Game.state.shards = 18000
	main._open_modal("biomes")
	await get_tree().process_frame
	await get_tree().process_frame
	_check(_node_has_text(main.modal_layer, "Sanctuaires & Profondeurs") and _node_has_text(main.modal_layer, "Racines profondes") and _node_has_text(main.modal_layer, "Sceau requis"), "profondeurs et Faille scellée affichées")
	var depth_btn := _find_named_button(main.modal_layer, "Profondeur Racines profondes")
	_check(depth_btn != null and not depth_btn.disabled, "bouton de déblocage de profondeur disponible")
	if depth_btn != null:
		depth_btn.pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(Game.logic.depth_unlocked(Game.state, 1, 1) and int(Game.state.current_depth) == 1 and not main._modal_open, "profondeur débloquée et visitée")

	# Réglages.
	main._open_modal("settings")
	await get_tree().process_frame
	await get_tree().process_frame
	_check(main._modal_open and main._modal_kind == "settings", "modale réglages ouverte")
	_check(main._modal_close_btn != null and main._modal_close_btn.custom_minimum_size.y >= UiKit.TOUCH_MIN, "croix de modale à la cible tactile 48 dp")
	_check(main._modal_close_btn.accessibility_name == "Fermer" and main._modal_close_btn.accessibility_description == "Fermer la fenêtre", "bouton icône Fermer nommé")
	_check(main._modal_close_btn.has_focus(), "focus initial sur la croix de la modale")
	_check(main.hud.focus_behavior_recursive == Control.FOCUS_BEHAVIOR_DISABLED and main.nav_bar.focus_behavior_recursive == Control.FOCUS_BEHAVIOR_DISABLED and main.panels_root.focus_behavior_recursive == Control.FOCUS_BEHAVIOR_DISABLED, "arrière-plan retiré du focus pendant la modale")
	_check(bool(main.hud.get("a11y_hidden")) and bool(main.nav_bar.get("a11y_hidden")) and bool(main.panels_root.get("a11y_hidden")), "arrière-plan masqué aux lecteurs d'écran pendant la modale")
	_check(main.nav_buttons[0].get_focus_mode_with_override() == Control.FOCUS_NONE and main._settings_btn.get_focus_mode_with_override() == Control.FOCUS_NONE, "contrôles d'arrière-plan non focalisables pendant la modale")
	var cur: Control = main._modal_close_btn
	var trapped := true
	var returned := false
	for step in 12:
		var next_path: NodePath = cur.focus_next
		var nxt: Node = cur.get_node_or_null(next_path)
		if nxt == null or not (nxt is Control) or not main.modal_layer.is_ancestor_of(nxt):
			trapped = false
			break
		cur = nxt as Control
		if step >= 2 and cur == main._modal_close_btn:
			returned = true
			break
	_check(trapped and returned, "focus circulaire piégé dans la modale")
	_check(_font_size_of(main.modal_layer, "Coups, cristaux") == 28, "description de réglage agrandie à 28 px")
	_check(_node_has_text(main.modal_layer, "Guide de démarrage") and _node_has_text(main.modal_layer, "Étape 5 sur 5 : Renaissance.") and _node_has_text(main.modal_layer, "En cours") and not _node_has_text(main.modal_layer, "Comment jouer"), "guide dynamique dans les réglages (actif à l'étape Renaissance)")
	_check(_font_size_of(main.modal_layer, "Guide de démarrage") == 34 and _font_size_of(main.modal_layer, "Validée") == 23, "guide de démarrage : titre 34 px et statuts 23 px")
	_check(_font_size_of(main.modal_layer, "sauvegarde automatique") == 26, "pied de page des réglages agrandi à 26 px")
	var toggle_btn := _find_button(main.modal_layer, "Activé")
	_check(toggle_btn != null and toggle_btn.custom_minimum_size.y >= UiKit.TOUCH_MIN, "interrupteur à la cible tactile 48 dp")
	var sfx_toggle := _find_named_button(main.modal_layer, "Effets sonores")
	_check(sfx_toggle != null and sfx_toggle.text == "Activé" and String(sfx_toggle.accessibility_description) == "", "interrupteur Effets sonores nommé sans description dupliquée")
	_check(_find_named_button(main.modal_layer, "Musique") != null and _find_named_button(main.modal_layer, "Vibrations") != null, "interrupteurs Musique et Vibrations nommés")
	# Vrais événements clavier : Tab, Maj+Tab et flèches restent dans la modale.
	_send_key(KEY_TAB)
	await get_tree().process_frame
	var focus_after_tab: Control = get_viewport().gui_get_focus_owner()
	_check(focus_after_tab != null and focus_after_tab != main._modal_close_btn and main.modal_layer.is_ancestor_of(focus_after_tab), "Tab déplace le focus dans la modale")
	_check(focus_after_tab is Button and (focus_after_tab as Button).text == "Activé", "Tab atteint le premier interrupteur")
	_send_key(KEY_TAB, true)
	await get_tree().process_frame
	_check(get_viewport().gui_get_focus_owner() == main._modal_close_btn, "Maj+Tab revient à la croix")
	_send_key(KEY_TAB, true)
	await get_tree().process_frame
	var focus_prev: Control = get_viewport().gui_get_focus_owner()
	_check(focus_prev != null and main.modal_layer.is_ancestor_of(focus_prev), "Maj+Tab depuis la croix boucle dans la modale")
	_send_key(KEY_TAB)
	await get_tree().process_frame
	_check(get_viewport().gui_get_focus_owner() == main._modal_close_btn, "Tab boucle après le dernier contrôle")
	var arrows_trapped := true
	for arrow in [KEY_DOWN, KEY_RIGHT, KEY_UP, KEY_LEFT]:
		_send_key(arrow)
		await get_tree().process_frame
		var focus_arrow: Control = get_viewport().gui_get_focus_owner()
		if focus_arrow == null or not main.modal_layer.is_ancestor_of(focus_arrow):
			arrows_trapped = false
	_check(arrows_trapped, "les flèches ne sortent pas de la modale")
	# Le focus reste sur l'interrupteur après reconstruction de la modale.
	toggle_btn.grab_focus()
	main._on_setting("sfx", false)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(not bool(Game.state.settings.sfx), "option SFX modifiée")
	var toggled_btn := _find_button(main.modal_layer, "Désactivé")
	_check(toggled_btn != null and toggled_btn.has_focus(), "focus conservé sur l'interrupteur modifié")
	_check(toggled_btn != null and toggled_btn.accessibility_name == "Effets sonores", "nom accessible conservé après bascule")
	# Modale imbriquée : réglages → confirmation de réinitialisation.
	var reset_btn := _find_button(main.modal_layer, "Réinitialiser la partie")
	_check(reset_btn != null, "bouton Réinitialiser présent dans les réglages")
	if reset_btn != null:
		reset_btn.pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(main._modal_open and main._modal_kind == "reset_confirm", "confirmation ouverte depuis les réglages")
	_check(main._modal_close_btn.has_focus() and main.hud.focus_behavior_recursive == Control.FOCUS_BEHAVIOR_DISABLED, "focus piégé dans la modale imbriquée")
	main.close_modal()
	await get_tree().process_frame
	_check(not main._modal_open, "modale réglages fermée")
	_check(not bool(main.hud.get("a11y_hidden")) and not bool(main.nav_bar.get("a11y_hidden")) and not bool(main.panels_root.get("a11y_hidden")), "arrière-plan réexposé aux lecteurs d'écran après la modale")
	_check(main.hud.focus_behavior_recursive == Control.FOCUS_BEHAVIOR_INHERITED and main.nav_bar.focus_behavior_recursive == Control.FOCUS_BEHAVIOR_INHERITED and main.panels_root.focus_behavior_recursive == Control.FOCUS_BEHAVIOR_INHERITED, "focus de l'arrière-plan restauré après la modale")
	_check(main.nav_buttons[0].get_focus_mode_with_override() != Control.FOCUS_NONE, "onglets focalisables après la modale")
	_check(main.nav_buttons[0].has_focus(), "focus rendu à l'onglet actif après la modale")

	# Renaissance.
	Game.state.run_shards_earned = Game.logic.prestige_threshold(Game.state)
	main.show_tab("stars")
	await get_tree().process_frame
	main._on_prestige_pressed()
	await get_tree().process_frame
	_check(main._modal_open and main._modal_kind == "prestige_confirm", "confirmation Renaissance ouverte")
	_check(main._modal_close_btn.has_focus() and main.panels_root.focus_behavior_recursive == Control.FOCUS_BEHAVIOR_DISABLED, "modale Renaissance depuis Étoiles : arrière-plan neutralisé")
	main._confirm_prestige()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(int(Game.state.stats.prestiges) == 1 and int(Game.state.stardust) >= 20, "Renaissance effectuée")
	_check(main._current_tab == "mine", "retour à la Mine après Renaissance")
	_check(main.panels_root.focus_behavior_recursive == Control.FOCUS_BEHAVIOR_INHERITED and main.nav_buttons[0].has_focus(), "focus restauré sur Mine après Renaissance")

	# Renaissance assistée : verrouillée, débloquée par Boucle maîtrisée, réglable, confirmation puis automatique.
	Game.state.run_shards_earned = 0
	Game.state.stardust = 0
	main.show_tab("stars")
	await get_tree().process_frame
	main._on_switch_stars_subtab("renaissance")
	await get_tree().process_frame
	await get_tree().process_frame
	_check(main._stars_subtab == "renaissance" and not _node_has_text(main.panels_root, "RENAISSANCE ASSISTÉE") and _find_named_button(main.panels_root, "Renaissance assistée") == null, "Renaissance assistée masquée sans Boucle maîtrisée")
	Game.state.stardust = 6
	main.show_tab("stars")
	await get_tree().process_frame
	main._on_buy_constellation("assistance")
	await get_tree().process_frame
	_check(Game.logic.assisted_prestige_unlocked(Game.state) and Game.logic.constellation_level(Game.state, "assistance") == 1 and int(Game.state.stardust) == 0, "Boucle maîtrisée achetée depuis les Étoiles")
	main._rebuild_panel(false)
	await get_tree().process_frame
	await get_tree().process_frame
	var assist_btn := _find_named_button(main.panels_root, "Renaissance assistée")
	_check(assist_btn != null and assist_btn.text == "Assistance : Désactivée" and _node_has_text(main.panels_root, "Seuil : 100 %"), "Renaissance assistée débloquée avec seuil par défaut")
	var confirm_btn := _find_named_button(main.panels_root, "Confirmation avant la Renaissance assistée")
	_check(confirm_btn != null and confirm_btn.text == "Confirmation : Activée", "confirmation de Renaissance assistée activée par défaut")
	if assist_btn != null:
		assist_btn.pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(Game.logic.assisted_prestige_enabled(Game.state) and _find_named_button(main.panels_root, "Renaissance assistée").text == "Assistance : Activée", "Renaissance assistée activée depuis l'onglet Étoiles")
	var plus_btn := _find_named_button(main.panels_root, "Monter le seuil de Renaissance assistée")
	_check(plus_btn != null and not plus_btn.disabled, "bouton Monter le seuil disponible")
	if plus_btn != null:
		plus_btn.grab_focus()
		plus_btn.pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(Game.logic.assisted_prestige_threshold_pct(Game.state) == 125 and _node_has_text(main.panels_root, "Seuil : 125 %"), "seuil de Renaissance assistée relevé à 125 %")
	var plus_after := _find_named_button(main.panels_root, "Monter le seuil de Renaissance assistée")
	_check(plus_after != null and plus_after.has_focus(), "focus conservé sur le réglage du seuil après reconstruction")
	Game.state.run_shards_earned = Game.logic.assisted_prestige_target(Game.state)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(main._modal_open and main._modal_kind == "prestige_assist_confirm" and _node_has_text(main.modal_layer, "Seuil atteint") and _node_has_text(main.modal_layer, "Poussière stellaire +"), "confirmation de Renaissance assistée ouverte au seuil")
	var prestiges_before := int(Game.state.stats.prestiges)
	var later_btn := _find_button(main.modal_layer, "Plus tard")
	_check(later_btn != null, "bouton Plus tard présent dans la confirmation assistée")
	if later_btn != null:
		later_btn.pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(not main._modal_open and int(Game.state.stats.prestiges) == prestiges_before, "Renaissance assistée reportée sans relance")
	main._on_assisted_confirm()
	await get_tree().process_frame
	_check(not Game.logic.assisted_prestige_confirm(Game.state), "confirmation désactivée depuis l'onglet Étoiles")
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	_check(int(Game.state.stats.prestiges) == prestiges_before + 1 and int(Game.state.run_shards_earned) == 0 and Game.logic.assisted_prestige_enabled(Game.state), "Renaissance assistée automatique au seuil sans confirmation")
	_check(_node_has_text(main.toast_layer, "Renaissance assistée"), "toast de Renaissance assistée affiché")
	main._open_modal("settings")
	Game.state.run_shards_earned = Game.logic.assisted_prestige_target(Game.state)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(main._modal_open and int(Game.state.stats.prestiges) == prestiges_before + 1 and int(Game.state.run_shards_earned) > 0, "pas de Renaissance assistée automatique pendant une modale")
	main.close_modal()
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	_check(int(Game.state.stats.prestiges) == prestiges_before + 2 and int(Game.state.run_shards_earned) == 0, "Renaissance assistée automatique après fermeture de la modale")
	main._on_assisted_toggle()
	await get_tree().process_frame
	_check(not Game.logic.assisted_prestige_enabled(Game.state), "Renaissance assistée désactivée depuis l'onglet Étoiles")

	# Sceaux d'éternité dans l'onglet Étoiles (sous-onglet dédié).
	Game.state.stardust = 20
	main.show_tab("stars")
	await get_tree().process_frame
	main._on_switch_stars_subtab("seals")
	await get_tree().process_frame
	await get_tree().process_frame
	_check(main._stars_subtab == "seals" and _node_has_text(main.panels_root, "SCEAUX D'ÉTERNITÉ") and _node_has_text(main.panels_root, "Voie de la Destruction"), "sceaux d'éternité affichés")
	_check(not _node_has_text(main.panels_root, "PUITS DE POUSSIÈRE STELLAIRE") and _find_named_button(main.panels_root, "Puits de poussière stellaire") == null, "puits stellaire masqué avant la fin des sceaux et constellations")
	main._on_buy_seal("voie_destruction")
	await get_tree().process_frame
	_check(Game.logic.seal_level(Game.state, "voie_destruction") == 1, "sceau gravé depuis l'onglet Étoiles")
	# Puits de poussière stellaire : masqué tant que sceaux ou constellations ne sont pas complets.
	main._rebuild_panel(false)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(not _node_has_text(main.panels_root, "PUITS DE POUSSIÈRE STELLAIRE") and _find_named_button(main.panels_root, "Puits de poussière stellaire") == null, "puits stellaire encore masqué avant la fin des sceaux et constellations")
	for cdef in GameData.CONSTELLATIONS:
		Game.state.constellations[String(cdef.id)] = int(cdef.max_level)
	for sdef in GameData.SEALS:
		Game.state.seals[String(sdef.id)] = int(sdef.max_level)
	Game.state.stardust = 0
	main._rebuild_panel(false)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(_node_has_text(main.panels_root, "PUITS DE POUSSIÈRE STELLAIRE") and _node_has_text(main.panels_root, "Niv. 0 / %d" % GameData.STARDUST_WELL_MAX_LEVEL) and _find_button(main.panels_root, "Puiser") != null, "puits stellaire révélé une fois les sceaux et constellations terminés")
	var poor_btn := _find_named_button(main.panels_root, "Puits de poussière stellaire")
	_check(poor_btn != null and poor_btn.disabled, "bouton du puits stellaire désactivé sans poussière")
	Game.state.stardust = 8
	main._rebuild_panel(false)
	await get_tree().process_frame
	await get_tree().process_frame
	var well_btn := _find_named_button(main.panels_root, "Puits de poussière stellaire")
	_check(well_btn != null and not well_btn.disabled, "bouton du puits stellaire disponible")
	if well_btn != null:
		well_btn.pressed.emit()
	await get_tree().process_frame
	_check(Game.logic.stardust_well_level(Game.state) == 1 and int(Game.state.stardust) == 0, "puits stellaire acheté depuis l'onglet Étoiles")
	# Coût formaté et bouton désactivé à haut niveau.
	Game.state.stardust_well_level = 60
	Game.state.stardust = 0
	main._rebuild_panel(false)
	await get_tree().process_frame
	await get_tree().process_frame
	var cost_txt := GameData.format_number(int(Game.logic.stardust_well_cost_info(Game.state).cost)) + " poussière"
	var high_btn := _find_named_button(main.panels_root, "Puits de poussière stellaire")
	_check(_node_has_text(main.panels_root, cost_txt) and high_btn != null and high_btn.disabled, "coût du puits stellaire formaté à haut niveau")
	Game.state.stardust_well_level = GameData.STARDUST_WELL_MAX_LEVEL
	main._rebuild_panel(false)
	await get_tree().process_frame
	_check(_node_has_text(main.panels_root, "Niveau max") and _find_button(main.panels_root, "Puiser") == null, "puits stellaire au niveau maximum")
	main.show_tab("mine")
	await get_tree().process_frame

	# Butin hors-ligne.
	main._open_offline_modal({"seconds": 3600, "shards": 1234, "rate": 0.34, "research": 120, "cores": 4, "cap_seconds": 43200})
	await get_tree().process_frame
	await get_tree().process_frame
	_check(main._modal_open and main._modal_kind == "offline", "modale hors-ligne ouverte")
	_check(_node_has_text(main.modal_layer, "Savoir +120") and _node_has_text(main.modal_layer, "Noyaux +4") and _node_has_text(main.modal_layer, "Limite : 12 h"), "butin hors-ligne enrichi affiché")
	main.close_modal()
	await get_tree().process_frame

	# V4 : ventilation du butin hors-ligne et contrats d'exploitation.
	main._open_offline_modal({"seconds": 3600, "shards": 1500, "rate": 0.4, "research": 30, "cores": 2, "cap_seconds": 43200, "breakdown": {"shards_strikes": 1000, "shards_extractor": 500, "research_drones": 10, "research_breaks": 20, "cores_refinery": 1, "cores_breaks": 1}})
	await get_tree().process_frame
	await get_tree().process_frame
	_check(_node_has_text(main.modal_layer, "Extracteur +500") and _node_has_text(main.modal_layer, "Frappes auto +1") and _node_has_text(main.modal_layer, "Drones +10") and _node_has_text(main.modal_layer, "Fractures +20") and _node_has_text(main.modal_layer, "Raffinerie +1") and _node_has_text(main.modal_layer, "ne sont pas crédités hors-ligne"), "ventilation et limites du butin hors-ligne affichées")
	main.close_modal()
	await get_tree().process_frame
	Game.replace_state_for_debug(Game.logic.new_state(1000.0, "2026-12-17", "2026-12-16"))
	main.show_tab("quests")
	await get_tree().process_frame
	await get_tree().process_frame
	_check(main._quests_subtab == "today" and _node_has_text(main.panels_root, "QUÊTES DU JOUR") and not _node_has_text(main.panels_root, "CONTRATS D'EXPLOITATION"), "Défis : Aujourd'hui par défaut, sans contrats")
	main._on_switch_quests_subtab("objectives")
	await get_tree().process_frame
	await get_tree().process_frame
	_check(main._quests_subtab == "objectives" and not _node_has_text(main.panels_root, "CONTRATS D'EXPLOITATION") and _node_has_text(main.panels_root, "CHRONIQUES DE L'EMPIRE") and _find_named_button(main.panels_root, "Contrat Moisson de veines : Réclamer") == null, "contrats masqués sans installation")
	Game.state.machines["extractor"] = 1
	main._rebuild_panel(false)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(_node_has_text(main.panels_root, "CONTRATS D'EXPLOITATION") and _node_has_text(main.panels_root, "Aucun contrat principal sélectionné") and _node_has_text(main.panels_root, "Moisson de veines") and _node_has_text(main.panels_root, "Palier 0 / 8"), "contrats d'exploitation affichés avec paliers et rappel du contrat principal")
	var pick_btn := _find_named_button(main.panels_root, "Définir Moisson de veines comme contrat principal")
	_check(pick_btn != null and not pick_btn.disabled and pick_btn.custom_minimum_size.y >= UiKit.TOUCH_MIN, "sélection du contrat principal disponible")
	if pick_btn != null:
		pick_btn.pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(String(Game.state.contracts.active) == "veines" and _node_has_text(main.panels_root, "Principal") and _node_has_text(main.toast_layer, "Contrat principal : Moisson de veines"), "contrat principal choisi depuis l'interface")
	var active_btn_c := _find_named_button(main.panels_root, "Contrat principal : Moisson de veines")
	_check(active_btn_c != null and active_btn_c.disabled and _find_named_button(main.panels_root, "Définir Moisson de veines comme contrat principal") == null, "bouton du contrat principal nommé et désactivé")
	var claim_c := _find_named_button(main.panels_root, "Contrat Moisson de veines : En cours")
	_check(claim_c != null and claim_c.disabled and claim_c.text == "En cours", "contrat en cours non réclamable")
	Game.state.contracts.progress["veines"] = Game.logic.contract_target(GameData.contract("veines"), 0)
	main._rebuild_panel(false)
	await get_tree().process_frame
	await get_tree().process_frame
	claim_c = _find_named_button(main.panels_root, "Contrat Moisson de veines : Réclamer")
	_check(claim_c != null and not claim_c.disabled and claim_c.text == "Réclamer", "contrat terminé prêt à réclamer")
	var crystals_before_c := int(Game.state.crystals)
	if claim_c != null:
		claim_c.pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(Game.logic.contract_tier(Game.state, "veines") == 1 and int(Game.state.crystals) > crystals_before_c and _node_has_text(main.toast_layer, "Contrat réclamé : Moisson de veines (palier 1)") and _node_has_text(main.panels_root, "Palier 1 / 8"), "contrat réclamé depuis l'interface")
	Game.state.contracts.tiers["veines"] = int(GameData.CONTRACT_MAX_TIERS)
	Game.state.contracts.progress["veines"] = 0
	main._rebuild_panel(false)
	await get_tree().process_frame
	await get_tree().process_frame
	claim_c = _find_named_button(main.panels_root, "Contrat Moisson de veines : Maîtrisé")
	_check(claim_c != null and claim_c.disabled and claim_c.text == "Maîtrisé" and _node_has_text(main.panels_root, "Moisson de veines") and _node_has_text(main.panels_root, "Contrats à venir"), "contrat maîtrisé et contrats à venir affichés")

	# V3 : atelier, modes et modules des machines, spécialisations éternelles.
	Game.replace_state_for_debug(Game.logic.new_state(1000.0, "2026-12-17", "2026-12-16"))
	await get_tree().process_frame
	await get_tree().process_frame
	_check(main._recommend_btn != null and not main._recommend_btn.visible and main._onboarding_card.visible, "guide actif : la barre de recommandation reste masquée")
	main._on_onboarding_skip()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(main._recommend_btn.is_visible_in_tree() and main._recommend_label.text == Game.logic.recommended_action(Game.state) and main._recommend_label.text != "", "recommandation contextuelle affichée dans le HUD après le guide")
	Game.state.shards = 500
	Game.state.research = 100000
	Game.state.cores = 1000
	main._refresh_hud(true)
	await get_tree().process_frame
	_check(main._recommend_btn.is_visible_in_tree() and main._recommend_label.text == Game.logic.recommended_action(Game.state) and main._recommend_label.text.contains("Forge"), "recommandation actualisée quand une amélioration est abordable")
	_check(main._recommend_btn.custom_minimum_size.y >= UiKit.TOUCH_MIN, "recommandation : cible tactile 48 dp")
	_check(String(main._recommend_btn.accessibility_name).begins_with("Recommandation : ") and String(main._recommend_btn.accessibility_description).contains("Forge"), "recommandation nommée et destination annoncée pour TalkBack")
	main._recommend_btn.pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(main._current_tab == "forge", "toucher la recommandation ouvre directement l'onglet Forge")
	Game.state.upgrades["sentinel"] = 2
	Game.state.techs["lien"] = 3
	var preview_state: Dictionary = Game.state.duplicate(true)
	preview_state.upgrades["sentinel"] = 3
	var preview_txt: String = PanelBuilders._upgrade_preview(Game.state, "sentinel")
	_check(preview_txt.contains("Dégâts auto") and preview_txt.contains(GameData.format_decimal(Game.logic.sentinel_damage(Game.state), 1) + " → " + GameData.format_decimal(Game.logic.sentinel_damage(preview_state), 1)) and preview_txt.contains(GameData.format_decimal(Game.logic.sentinel_interval(preview_state), 2)), "aperçu Sentinelle de la Forge : niveau suivant calculé avec les vrais multiplicateurs")
	Game.state.machines["drill"] = 2
	Game.state.machines["reactor"] = 12
	Game.state.module_kits = 1
	for o in GameData.ORES:
		if GameData.ore_category(o) == "commun":
			Game.logic._add_ore_stock(Game.state, String(o.id), 30)
	main.show_tab("empire")
	await get_tree().process_frame
	await get_tree().process_frame
	main._on_switch_empire_subtab("machines")
	await get_tree().process_frame
	await get_tree().process_frame
	var mode_btn := _find_named_button(main.panels_root, "Mode de Foreuse sismique")
	_check(mode_btn != null and mode_btn.text == "Mode : Perforation" and not mode_btn.disabled and mode_btn.custom_minimum_size.y >= UiKit.TOUCH_MIN, "mode de machine affiché et actionnable")
	_check(_node_has_text(main.panels_root, "BILAN ÉNERGÉTIQUE") and _node_has_text(main.panels_root, "Foreuse sismique Niv. 2") and _node_has_text(main.panels_root, "énergie"), "bilan énergétique détaillé par machine")
	if mode_btn != null:
		mode_btn.pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(Game.logic.machine_mode(Game.state, "drill") == "brise_armure" and _node_has_text(main.panels_root, "Mode · Brise-armure :"), "cycle de mode depuis l'Empire")
	var mod_btn := _find_named_button(main.panels_root, "Installer un module sur Foreuse sismique")
	_check(mod_btn != null and not mod_btn.disabled, "bouton d'installation de module disponible")
	if mod_btn != null:
		mod_btn.pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(Game.logic.machine_has_module(Game.state, "drill") and int(Game.state.module_kits) == 0 and _node_has_text(main.panels_root, "Module d'optimisation installé") and _node_has_text(main.panels_root, "Module installé"), "module installé depuis l'interface")
	main._on_switch_empire_subtab("atelier")
	await get_tree().process_frame
	await get_tree().process_frame
	_check(_node_has_text(main.panels_root, "STOCK DE MINERAIS") and _node_has_text(main.panels_root, "RECETTES DE RAFFINAGE") and _node_has_text(main.panels_root, "Cristaux communs"), "atelier de raffinage affiché")
	var locked_recipe := _find_named_button(main.panels_root, "Recette Concentration de savoir")
	_check(locked_recipe != null and locked_recipe.disabled and _node_has_text(main.panels_root, "Verrouillée"), "recette verrouillée avant découverte d'un minerai rare")
	var refine_btn := _find_named_button(main.panels_root, "Recette Fonte d'éclats")
	var stock_before: int = Game.logic.ore_category_stock(Game.state, "commun")
	var shards_before := int(Game.state.shards)
	_check(refine_btn != null and not refine_btn.disabled and refine_btn.custom_minimum_size.y >= UiKit.TOUCH_MIN, "bouton de raffinage disponible")
	if refine_btn != null:
		refine_btn.pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(int(Game.state.shards) > shards_before and Game.logic.ore_category_stock(Game.state, "commun") == stock_before - 12 and int(Game.state.stats.ores_refined) == 1, "fonte d'éclats réalisée depuis l'atelier")
	_check(_node_has_text(main.toast_layer, "Fonte d'éclats : +"), "toast de raffinage affiché")
	_check(_find_button(main.panels_root, "Atelier") != null and _find_button(main.panels_root, "Éternité") == null, "Empire : Atelier révélé par les minerais, Éternité encore masquée")
	main._on_switch_empire_subtab("eternity")
	await get_tree().process_frame
	_check(main._empire_subtab == "atelier", "sous-onglet Éternité inaccessible avant l'Éveil de la Faille")
	Game.state.seals["eveil_faille"] = 1
	main._rebuild_panel(false)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(_find_button(main.panels_root, "Éternité") != null, "sous-onglet Éternité révélé par l'Éveil de la Faille dans l'Atelier")
	main._on_switch_empire_subtab("eternity")
	await get_tree().process_frame
	await get_tree().process_frame
	_check(main._empire_subtab == "eternity" and _node_has_text(main.panels_root, "SPÉCIALISATIONS ÉTERNELLES") and _node_has_text(main.panels_root, "Spécialisations verrouillées") and _find_named_button(main.panels_root, "Spécialisation Origine") == null, "spécialisations verrouillées avant la Forge primordiale")
	main._on_buy_eternal()
	await get_tree().process_frame
	await get_tree().process_frame
	var spec_btn := _find_named_button(main.panels_root, "Spécialisation Origine")
	_check(Game.logic.eternal_level(Game.state) == 1 and spec_btn != null and not spec_btn.disabled, "spécialisation achetable après la Forge niveau 1")
	if spec_btn != null:
		spec_btn.pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(Game.logic.eternal_spec_level(Game.state, "origine") == 1 and _node_has_text(main.panels_root, "1 / 3"), "spécialisation Origine achetée depuis l'interface")
	var respec_btn := _find_named_button(main.panels_root, "Réinitialiser les spécialisations éternelles")
	_check(respec_btn != null and not respec_btn.disabled, "réinitialisation des spécialisations disponible")
	if respec_btn != null:
		respec_btn.pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(Game.logic.eternal_spec_level(Game.state, "origine") == 0 and _node_has_text(main.toast_layer, "Spécialisations éternelles réinitialisées"), "spécialisations réinitialisées depuis l'interface")
	Game.state.eternal_specs["origine"] = int(GameData.eternal_spec("origine").max_level)
	Game.state.cores = 1000
	main._rebuild_panel(false)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(_node_has_text(main.panels_root, "Niveau max") and _find_named_button(main.panels_root, "Spécialisation Origine") == null, "spécialisation au niveau maximum")

	# V3 : doctrines dans les Étoiles et au moment de la Renaissance.
	Game.replace_state_for_debug(Game.logic.new_state(1000.0, "2026-12-17", "2026-12-16"))
	await get_tree().process_frame
	await get_tree().process_frame
	main.show_tab("stars")
	await get_tree().process_frame
	main._on_switch_stars_subtab("renaissance")
	await get_tree().process_frame
	await get_tree().process_frame
	_check(main._stars_subtab == "renaissance" and not _node_has_text(main.panels_root, "DOCTRINES DE L'EMPIRE") and _find_button(main.panels_root, "Renaître") != null, "Étoiles : Renaissance par défaut, doctrines dans leur sous-onglet")
	var star_tab_fit := true
	var star_tab_prev_x := -1.0
	for star_lbl in ["Renaissance", "Doctrines", "Constellations", "Sceaux"]:
		var star_tb := _find_button(main.panels_root, star_lbl)
		if star_tb == null:
			star_tab_fit = false
			continue
		var star_r: Rect2 = star_tb.get_global_rect()
		if star_r.position.x < -0.5 or star_r.end.x > main.size.x + 0.5 or star_r.position.x < star_tab_prev_x - 0.5:
			star_tab_fit = false
		star_tab_prev_x = star_r.end.x
	_check(star_tab_fit, "Étoiles : les quatre sous-onglets tiennent à l'écran sans chevauchement")
	var constel_tab := _find_button(main.panels_root, "Constellations")
	var same_star_size := constel_tab != null and constel_tab.get_theme_font_size("font_size") == 28
	for star_label in ["Renaissance", "Doctrines", "Sceaux"]:
		var sb := _find_button(main.panels_root, star_label)
		if sb == null or sb.get_theme_font_size("font_size") != 28:
			same_star_size = false
	_check(same_star_size, "Étoiles : les quatre sous-onglets partagent la même taille de police (28 px) pour ne pas être tronqués")
	main._on_switch_stars_subtab("doctrines")
	await get_tree().process_frame
	await get_tree().process_frame
	_check(main._stars_subtab == "doctrines" and _node_has_text(main.panels_root, "DOCTRINES DE L'EMPIRE") and _node_has_text(main.panels_root, "Cycle neutre"), "doctrines affichées dans leur sous-onglet")
	var doc_btn := _find_named_button(main.panels_root, "Doctrine Destructeur")
	_check(doc_btn != null and not doc_btn.disabled and doc_btn.custom_minimum_size.y >= UiKit.TOUCH_MIN, "bouton de doctrine actionnable")
	if doc_btn != null:
		doc_btn.pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(String(Game.state.doctrine) == "destructeur" and _node_has_text(main.panels_root, "Active : Doctrine du Destructeur") and _node_has_text(main.toast_layer, "Doctrine appliquée"), "doctrine appliquée avant la première Renaissance")
	Game.state.stats.prestiges = 1
	Game.state.run_shards_earned = Game.logic.prestige_threshold(Game.state)
	main._on_prestige_pressed()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(main._modal_open and main._modal_kind == "prestige_confirm" and _node_has_text(main.modal_layer, "Doctrine du prochain cycle"), "choix de doctrine proposé dans la confirmation de Renaissance")
	var modal_doc_btn := _find_named_button(main.modal_layer, "Doctrine Industriel")
	_check(modal_doc_btn != null and not modal_doc_btn.disabled, "doctrine du prochain cycle sélectionnable dans la modale")
	if modal_doc_btn != null:
		modal_doc_btn.pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(String(Game.state.next_doctrine) == "industriel" and String(Game.state.doctrine) == "destructeur" and _node_has_text(main.modal_layer, "Doctrine du prochain cycle : Doctrine de l'Industriel") and main._modal_open, "doctrine suivante choisie sans casser le cycle actif")
	main.close_modal()
	await get_tree().process_frame
	main._rebuild_panel(false)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(_node_has_text(main.panels_root, "Prochaine Renaissance : Doctrine de l'Industriel") and _find_button(main.panels_root, "Revenir au cycle neutre") != null, "prochaine doctrine et retour au cycle neutre affichés")

	# V3 : tableau de bord, expéditions (verrou, partie complète, abandon), passif de biome, point faible.
	Game.replace_state_for_debug(Game.logic.new_state(1000.0, "2026-12-17", "2026-12-16"))
	await get_tree().process_frame
	await get_tree().process_frame
	main.show_tab("quests")
	await get_tree().process_frame
	main._on_switch_quests_subtab("today")
	await get_tree().process_frame
	await get_tree().process_frame
	_check(main._quests_subtab == "today" and _find_button(main.panels_root, "Activités") == null and not _node_has_text(main.panels_root, "EXPÉDITIONS DE LA FAILLE") and _find_named_button(main.panels_root, "Expéditions de la Faille") == null, "Défis : expéditions masquées avant l'Éveil de la Faille")
	main._on_switch_quests_subtab("profile")
	await get_tree().process_frame
	await get_tree().process_frame
	_check(main._quests_subtab == "profile" and _node_has_text(main.panels_root, "TABLEAU DE BORD") and _node_has_text(main.panels_root, "Sanctuaires") and _node_has_text(main.panels_root, "Codex") and not _node_has_text(main.panels_root, "QUÊTES DU JOUR"), "Défis : le Bilan regroupe les statistiques sans les quêtes")
	Game.state.biomes_unlocked[5] = true
	Game.state.seals["eveil_faille"] = 1
	main._rebuild_panel(false)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(_find_button(main.panels_root, "Activités") != null, "sous-onglet Activités révélé par l'Éveil de la Faille")
	main._on_switch_quests_subtab("activities")
	await get_tree().process_frame
	await get_tree().process_frame
	var exp_open := _find_named_button(main.panels_root, "Expéditions de la Faille")
	_check(main._quests_subtab == "activities" and _node_has_text(main.panels_root, "Expéditions disponibles") and exp_open != null and exp_open.custom_minimum_size.y >= UiKit.TOUCH_MIN, "expéditions ouvertes après l'Éveil de la Faille")
	if exp_open != null:
		exp_open.pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	var locked_exp := _find_named_button(main.modal_layer, "Lancer l'expédition " + String(GameData.expedition_difficulty(2).name))
	_check(main._modal_open and main._modal_kind == "expedition" and _node_has_text(main.modal_layer, "Exploration") and _node_has_text(main.modal_layer, "5 salles") and _node_has_text(main.modal_layer, "minerais rares") and locked_exp != null and locked_exp.disabled, "modale des expéditions : Exploration ouverte, minerais rares, difficulté suivante verrouillée")
	var exp_start := _find_named_button(main.modal_layer, "Lancer l'expédition Exploration")
	_check(exp_start != null and not exp_start.disabled, "bouton de lancement d'expédition disponible")
	if exp_start != null:
		exp_start.pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	var strike_btn := _find_named_button(main.modal_layer, "Frapper la salle d'expédition")
	_check(not Game.logic.expedition_active(Game.state).is_empty() and main._modal_open and _node_has_text(main.modal_layer, "Salle 1 / 5") and strike_btn != null and strike_btn.custom_minimum_size.y >= UiKit.TOUCH_MIN and _find_named_button(main.modal_layer, "Abandonner l'expédition") != null, "première salle d'expédition affichée")
	var exp_guard := 0
	var exp_buff_seen := false
	var exp_strike_pressed := false
	while exp_guard < 300 and not Game.logic.expedition_active(Game.state).is_empty() and main._modal_open:
		exp_guard += 1
		var exp_act: Dictionary = Game.logic.expedition_active(Game.state)
		if String(exp_act.get("phase", "")) == "buff":
			if not exp_buff_seen:
				exp_buff_seen = true
				var buff_btn := _find_button_named_prefix(main.modal_layer, "Bonus ")
				_check(buff_btn != null and (exp_act.get("buff_options", []) as Array).size() == 3, "trois bonus temporaires proposés dans la modale")
				if buff_btn != null:
					buff_btn.pressed.emit()
			else:
				main._on_expedition_buff(0)
		else:
			if not exp_strike_pressed:
				exp_strike_pressed = true
				var cur_strike := _find_named_button(main.modal_layer, "Frapper la salle d'expédition")
				if cur_strike != null:
					cur_strike.pressed.emit()
			else:
				main._on_expedition_strike()
	_check(exp_buff_seen and exp_strike_pressed and exp_guard < 300 and Game.logic.expedition_active(Game.state).is_empty() and not main._modal_open and Game.logic.expedition_wins(Game.state) == 1, "expédition Exploration terminée de bout en bout depuis l'interface")
	_check(_node_has_text(main.toast_layer, "Expédition terminée"), "toast de fin d'expédition affiché")
	main._rebuild_panel(false)
	await get_tree().process_frame
	await get_tree().process_frame
	exp_open = _find_named_button(main.panels_root, "Expéditions de la Faille")
	_check(_node_has_text(main.panels_root, "Victoires : 1") and exp_open != null, "victoire d'expédition visible dans les Défis")
	if exp_open != null:
		exp_open.pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	var exp_start2 := _find_named_button(main.modal_layer, "Lancer l'expédition Exploration")
	if exp_start2 != null:
		exp_start2.pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	var strike_btn2 := _find_named_button(main.modal_layer, "Frapper la salle d'expédition")
	if strike_btn2 != null:
		strike_btn2.pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	var abandon_btn := _find_named_button(main.modal_layer, "Abandonner l'expédition")
	if abandon_btn != null:
		abandon_btn.pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(Game.logic.expedition_active(Game.state).is_empty() and Game.logic.expedition_wins(Game.state) == 1 and main._modal_open and _find_named_button(main.modal_layer, "Lancer l'expédition Exploration") != null and _node_has_text(main.toast_layer, "Expédition abandonnée"), "expédition abandonnée depuis la modale, victoires conservées")
	main.close_modal()
	await get_tree().process_frame
	main._open_modal("biomes")
	await get_tree().process_frame
	await get_tree().process_frame
	_check(_node_has_text(main.modal_layer, "Passif · Résonance solaire") and _node_has_text(main.modal_layer, "Minerais +15 %"), "passif du sanctuaire affiché dans la carte")
	main.close_modal()
	await get_tree().process_frame
	main.show_tab("mine")
	await get_tree().process_frame
	await get_tree().process_frame
	main.set_process(false)
	Game.state.block = Game.logic._make_block(0, "boss", 1, 0)
	Game.state.block.hp = float(Game.state.block.max_hp)
	main.mine_view.current_time = 10.5
	main.mine_view._process(0.016)
	await get_tree().process_frame
	_check(main.mine_view._weak_label.visible and _node_has_text(main.mine_view, "✦ POINT FAIBLE · ×1,6 ✦"), "indicateur de point faible visible pendant la fenêtre dorée")
	main.mine_view.current_time = 5.0
	main.mine_view._process(0.016)
	await get_tree().process_frame
	_check(not main.mine_view._weak_label.visible, "indicateur de point faible masqué hors fenêtre")
	main.set_process(true)
	await get_tree().process_frame

	# V3 : maîtrise par biome et défis éternels à modificateurs.
	Game.replace_state_for_debug(Game.logic.new_state(1000.0, "2026-12-17", "2026-12-16"))
	main.show_tab("quests")
	await get_tree().process_frame
	await get_tree().process_frame
	_check(main._quests_subtab == "today" and _find_button(main.panels_root, "Activités") == null and not _node_has_text(main.panels_root, "DÉFIS ÉTERNELS À MODIFICATEURS") and _find_named_button(main.panels_root, "Lancer le défi éternel Marée de Ruée") == null, "défis éternels masqués sans l'Éveil de la Faille")
	Game.state.seals["eveil_faille"] = 1
	Game.state.biomes_unlocked[5] = true
	main._rebuild_panel(false)
	await get_tree().process_frame
	main._on_switch_quests_subtab("activities")
	await get_tree().process_frame
	await get_tree().process_frame
	_check(main._quests_subtab == "activities" and _node_has_text(main.panels_root, "DÉFIS ÉTERNELS À MODIFICATEURS"), "défis éternels affichés dans Activités")
	var start_fureur := _find_named_button(main.panels_root, "Lancer le défi éternel Marée de Ruée")
	_check(start_fureur != null and not start_fureur.disabled and start_fureur.custom_minimum_size.y >= UiKit.TOUCH_MIN and _node_has_text(main.panels_root, "Modificateur :") and _node_has_text(main.panels_root, "Rang 1"), "défis éternels ouverts après l'Éveil de la Faille avec modificateurs et rangs")
	if start_fureur != null:
		start_fureur.pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(Game.logic.eternal_challenge_active_id(Game.state) == "fureur" and _node_has_text(main.toast_layer, "Défi éternel lancé : Marée de Ruée") and _find_named_button(main.panels_root, "Abandonner le défi éternel Marée de Ruée") != null, "défi éternel lancé depuis l'interface")
	var start_chasse := _find_named_button(main.panels_root, "Lancer le défi éternel Chasse aux gardiens")
	_check(start_chasse != null and start_chasse.disabled, "les autres défis éternels sont bloqués pendant qu'un défi est actif")
	Game.logic._eternal_challenge_add(Game.state, "fevers", 3.0)
	main._rebuild_panel(false)
	await get_tree().process_frame
	await get_tree().process_frame
	var claim_fureur := _find_named_button(main.panels_root, "Défi éternel Marée de Ruée")
	_check(claim_fureur != null and not claim_fureur.disabled and claim_fureur.custom_minimum_size.y >= UiKit.TOUCH_MIN and _node_has_text(main.panels_root, "3 / 3"), "défi éternel prêt : progression et bouton Réclamer affichés")
	var cores_before := int(Game.state.cores)
	if claim_fureur != null:
		claim_fureur.pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(Game.logic.eternal_challenge_rank(Game.state, "fureur") == 1 and Game.logic.eternal_challenge_active_id(Game.state) == "" and int(Game.state.cores) == cores_before + 8 and _node_has_text(main.toast_layer, "Défi éternel terminé : Marée de Ruée"), "défi éternel réclamé depuis l'interface : rang et récompenses")
	var start_disette := _find_named_button(main.panels_root, "Lancer le défi éternel Serment de disette")
	if start_disette != null:
		start_disette.pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	var ec_abandon_btn := _find_named_button(main.panels_root, "Abandonner le défi éternel Serment de disette")
	_check(ec_abandon_btn != null and ec_abandon_btn.custom_minimum_size.y >= UiKit.TOUCH_MIN, "bouton Abandonner accessible pour le défi actif")
	if ec_abandon_btn != null:
		ec_abandon_btn.pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(Game.logic.eternal_challenge_active_id(Game.state) == "" and _node_has_text(main.toast_layer, "Défi éternel abandonné"), "défi éternel abandonné depuis l'interface")

	# Maîtrise par biome dans la carte des sanctuaires.
	Game.state.biome_mastery[0].blocks = 30
	main._rebuild_panel(false)
	main._open_modal("biomes")
	await get_tree().process_frame
	await get_tree().process_frame
	var m_btn := _find_named_button(main.modal_layer, "Maîtrise Aube")
	_check(_node_has_text(main.modal_layer, "Maîtrise · Aube") and _node_has_text(main.modal_layer, "Palier 0 / 5") and _node_has_text(main.modal_layer, "30 / 25 pts") and _node_has_text(main.modal_layer, "+2 noyaux • +2 cristaux") and _node_has_text(main.modal_layer, "+40 savoir") and m_btn != null and not m_btn.disabled and m_btn.custom_minimum_size.y >= UiKit.TOUCH_MIN, "maîtrise du sanctuaire affichée avec progression, seuil, trois récompenses et bouton Réclamer")
	var cry_before := int(Game.state.crystals)
	var core_before := int(Game.state.cores)
	if m_btn != null:
		m_btn.pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(Game.logic.mastery_tier(Game.state, 0) == 1 and int(Game.state.crystals) == cry_before + 2 and int(Game.state.cores) == core_before + 2 and main._modal_open and main._modal_kind == "biomes" and _node_has_text(main.modal_layer, "Palier 1 / 5") and _node_has_text(main.modal_layer, "bonus actuel +3 % éclats et Savoir") and _node_has_text(main.toast_layer, "Maîtrise Aube 1/5"), "palier de maîtrise réclamé depuis la modale : récompenses et bonus affichés")
	var m_btn2 := _find_named_button(main.modal_layer, "Maîtrise Aube")
	_check(m_btn2 != null and m_btn2.disabled, "bouton de maîtrise verrouillé avant le palier suivant")
	main.close_modal()
	await get_tree().process_frame
	Game.state.biome_mastery[1] = {"blocks": 1500, "bosses": 0, "tier": 5}
	main._open_modal("biomes")
	await get_tree().process_frame
	await get_tree().process_frame
	_check(_node_has_text(main.modal_layer, "Maîtrise · Jade") and _node_has_text(main.modal_layer, "1 500 pts cumulés") and _node_has_text(main.modal_layer, "Maîtrise maximale") and _node_has_text(main.modal_layer, "Max") and _find_named_button(main.modal_layer, "Maîtrise Jade") == null, "maîtrise maximale : points cumulés et pastille Max affichés sans bouton")
	main.close_modal()
	await get_tree().process_frame

	# Réinitialisation.
	main._open_modal("reset_confirm")
	await get_tree().process_frame
	main._on_reset_confirm()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(int(Game.state.stats.taps) == 0 and int(Game.state.stats.prestiges) == 0, "réinitialisation complète")

	# Entrée tactile simulée sur la zone de minage.
	var ev := InputEventScreenTouch.new()
	ev.index = 0
	ev.pressed = true
	ev.position = Vector2(540, 900)
	main._unhandled_input(ev)
	await get_tree().process_frame
	_check(int(Game.state.stats.taps) == 1, "toucher simulé dans la zone de minage")

	# Pastilles Forge, Reliques et Sanctuaire (cache réel de _refresh_hud).
	_check(not main.nav_buttons[1].badge and not main.nav_buttons[2].badge and not main.nav_buttons[3].badge, "Forge, Empire et Reliques sans pastille au départ")
	_check(main._biome_badge != null and not main._biome_badge.visible, "Sanctuaire sans pastille au départ")
	_check(main.nav_buttons[1].accessibility_name == "Forge" and main.nav_buttons[1].accessibility_description == "", "onglet Forge nommé pour les lecteurs d'écran")
	Game.state.shards = 24
	main._refresh_hud()
	_check(not main.nav_buttons[1].badge, "pastille Forge masquée à un éclat près")
	Game.state.shards = 25
	main._refresh_hud()
	_check(main.nav_buttons[1].badge, "pastille Forge visible quand une amélioration est achetable")
	_check(main.nav_buttons[1].accessibility_description == "Action disponible", "pastille Forge annoncée aux lecteurs d'écran")
	main._on_buy_upgrade("pickaxe")
	await get_tree().process_frame
	_check(not main.nav_buttons[1].badge and int(Game.state.shards) == 0, "pastille Forge disparue après l'achat")
	Game.state.shards = 600
	main._refresh_hud()
	_check(main.nav_buttons[2].badge, "pastille Empire visible quand une installation est abordable")
	main._on_buy_machine("drill")
	await get_tree().process_frame
	_check(not main.nav_buttons[2].badge and int(Game.state.shards) == 0, "pastille Empire disparue après la construction")
	Game.state.relics["plume"] = 1
	Game.state.crystals = 7
	main._refresh_hud()
	_check(not main.nav_buttons[3].badge, "pastille Reliques masquée si cristaux insuffisants")
	Game.state.crystals = 8
	main._refresh_hud()
	_check(main.nav_buttons[3].badge, "pastille Reliques visible quand un affinage est possible")
	main._on_refine_relic("plume")
	await get_tree().process_frame
	_check(not main.nav_buttons[3].badge and int(Game.state.crystals) == 0, "pastille Reliques disparue après l'affinage")
	Game.state.shards = int(GameData.biome(1).unlock_cost) - 1
	main._refresh_hud()
	_check(not main._biome_badge.visible, "pastille Sanctuaire masquée à un éclat près")
	Game.state.shards = int(GameData.biome(1).unlock_cost)
	main._refresh_hud()
	_check(main._biome_badge.visible, "pastille Sanctuaire visible quand un biome est achetable")
	_check(main._biome_btn.accessibility_description == "Nouveau sanctuaire abordable", "pastille Sanctuaire annoncée aux lecteurs d'écran")
	main._on_unlock_biome(1)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(not main._modal_open and main._current_tab == "mine", "retour à la Mine après déblocage")
	_check(not main._biome_badge.visible, "pastille Sanctuaire disparue après le déblocage")
	Game.replace_state_for_debug(Game.logic.new_state(1000.0, "2026-12-17", "2026-12-16"))
	await get_tree().process_frame

	# Indices après le premier filon et la première relique.
	_check(not bool(Game.state.hint_forge_seen) and not bool(Game.state.hint_relic_seen), "indices non vus au départ")
	Game.state.block.hp = 1.0
	main.debug_tap()
	await get_tree().process_frame
	_check(bool(Game.state.hint_forge_seen) and int(Game.state.stats.blocks_broken) == 1, "indice Forge déclenché après le premier filon")
	_check(_node_has_text(main.toast_layer, "éclats pour améliorer ton pic dans la Forge"), "seuil d'éclats affiché dans l'indice Forge")
	main.debug_tap()
	await get_tree().process_frame
	var forge_hint_toasts := 0
	for child in main.toast_layer.get_children():
		if _node_has_text(child, "éclats pour améliorer ton pic dans la Forge") and not child.is_queued_for_deletion():
			forge_hint_toasts += 1
	_check(forge_hint_toasts == 1, "indice Forge affiché une seule fois")
	Game.state.block.kind = "boss"
	Game.state.block.hp = 1.0
	Game.state.relics = {}
	Game.state.per_biome[0].bosses = 0
	main.debug_tap()
	await get_tree().process_frame
	var plume_lvl: int = Game.logic.relic_level(Game.state, "plume")
	_check(plume_lvl == 1, "première relique obtenue")
	_check(bool(Game.state.hint_relic_seen), "indice Reliques déclenché après la première relique")
	_check(_node_has_text(main.toast_layer, "cristaux pour affiner ta relique dans l'onglet Reliques"), "seuil de cristaux affiché dans l'indice Reliques")

	# Indice déclenché par la Sentinelle (chemin _process).
	Game.replace_state_for_debug(Game.logic.new_state(1000.0, "2026-12-17", "2026-12-16"))
	await get_tree().process_frame
	Game.state.upgrades.sentinel = 1
	Game.state.auto_timer = Game.logic.sentinel_interval(Game.state) - 0.01
	Game.state.block.hp = 1.0
	await get_tree().process_frame
	await get_tree().process_frame
	_check(bool(Game.state.hint_forge_seen) and int(Game.state.stats.blocks_broken) == 1, "indice Forge déclenché par la Sentinelle")

	# Paliers visuels : seuils, noms, couleurs et helpers.
	_check(VisualTiers.tier_for_level(0) == 1 and VisualTiers.tier_for_level(1) == 1 and VisualTiers.tier_for_level(2) == 2 and VisualTiers.tier_for_level(5) == 3 and VisualTiers.tier_for_level(9) == 4 and VisualTiers.tier_for_level(14) == 5 and VisualTiers.tier_for_level(99) == 5, "seuils de palier par amélioration")
	_check(VisualTiers.tier_for_level(13) == 4 and VisualTiers.tier_for_level(14) == 5, "bornes 13/14 du palier d'amélioration")
	_check(VisualTiers.global_tier({"upgrades": {"pickaxe": 29}}) == 3 and VisualTiers.global_tier({"upgrades": {"pickaxe": 30}}) == 4 and VisualTiers.global_tier({"upgrades": {"pickaxe": 49}}) == 4 and VisualTiers.global_tier({"upgrades": {"pickaxe": 50}}) == 5, "bornes 29/30 et 49/50 du palier d'aurore")
	_check(VisualTiers.upgrade_name("pickaxe", 1) == "Bois d'aube" and VisualTiers.upgrade_name("pickaxe", 5) == "Lame stellaire" and VisualTiers.aurore_name(3) == "Cœur prismatique", "noms des paliers")
	_check(VisualTiers.upgrade_color("fortune", 3) == Color("#FFE6A8") and VisualTiers.aurore_color(5) == Color("#FFF3C8"), "couleurs des paliers")
	var tier_state := {"upgrades": {"pickaxe": 2, "resonance": 2, "sentinel": 1, "fortune": 1}, "relics": {"plume": 2, "graine": 1}}
	_check(VisualTiers.global_tier(tier_state) == 2 and int(VisualTiers.global_summary(tier_state).tier) == 2 and is_equal_approx(float(VisualTiers.global_summary(tier_state).progress), 0.0), "palier d'aurore global au seuil de 6 niveaux")
	tier_state.upgrades.sentinel = 14
	var tier_map := VisualTiers.tiers_for_state(tier_state)
	_check(VisualTiers.global_tier(tier_state) == 3 and int(tier_map.pickaxe) == 2 and int(tier_map.resonance) == 2 and int(tier_map.sentinel) == 5 and int(tier_map.fortune) == 1 and int(tier_map.aurore) == 3, "tiers_for_state complet")
	_check(int(tier_map.relic_total) == 3 and (tier_map.relic_colors as Array).size() == 2, "gemmes de reliques comptées dans les paliers")
	var fp_base := VisualTiers.fingerprint({"upgrades": {"pickaxe": 2}, "relics": {}})
	var fp_same := VisualTiers.fingerprint({"upgrades": {"pickaxe": 4}, "relics": {}})
	var fp_tier := VisualTiers.fingerprint({"upgrades": {"pickaxe": 2, "fortune": 4}, "relics": {}})
	var fp_relic := VisualTiers.fingerprint({"upgrades": {"pickaxe": 2}, "relics": {"plume": 1}})
	_check(fp_base == fp_same and fp_base != fp_tier and fp_base != fp_relic, "empreinte numérique des paliers (mêmes paliers, changement de palier ou de relique)")

	# Paliers visuels : intégration Mine, décor, Forge, toasts et bannière.
	Game.replace_state_for_debug(Game.logic.new_state(1000.0, "2026-12-17", "2026-12-16"))
	main.mine_view.clear_banner_queue()
	main.mine_view._banner_t = 0.0
	await get_tree().process_frame
	await get_tree().process_frame
	_check(main.mine_view.visual_tier("pickaxe") == 1 and main.mine_view.visual_tier("aurore") == 1 and main.background.aurore_tier == 1 and main.background.fortune_tier == 1, "paliers visuels au niveau 1 au départ")
	_check(main.mine_view.block_view.fortune_tier == 1 and main.mine_view.block_view.relic_glints == 0, "cristal sans effets de palier au départ")
	Game.state.shards = 5000000
	main.show_tab("forge")
	await get_tree().process_frame
	_check(_node_has_text(main.panels_root, "PALIER D'AURORE 1 / 5") and _node_has_text(main.panels_root, "Aurore naissante"), "carte Palier d'aurore affichée dans la Forge")
	_check(_node_has_text(main.panels_root, "Palier 1 • Bois d'aube") and _node_has_text(main.panels_root, "Palier 1 • Écho"), "ligne de palier sur les cartes d'amélioration")
	main._on_buy_upgrade("pickaxe")
	await get_tree().process_frame
	_check(Game.logic.upgrade_level(Game.state, "pickaxe") == 1 and main.mine_view.visual_tier("pickaxe") == 1, "palier 1 conservé au niveau 1")
	main._on_buy_upgrade("pickaxe")
	await get_tree().process_frame
	_check(main.mine_view.visual_tier("pickaxe") == 2, "pickaxe passe au palier 2 au niveau 2")
	_check(_node_has_text(main.toast_layer, "Palier 2 : Acier du matin"), "toast de montée de palier d'amélioration")
	_check(_node_has_text(main.panels_root, "Palier 2 • Acier du matin"), "carte Forge mise à jour au palier 2")
	Game.state.upgrades = {"pickaxe": 4, "resonance": 4, "sentinel": 3, "fortune": 4}
	main._refresh_hud(true)
	await get_tree().process_frame
	_check(VisualTiers.total_upgrade_levels(Game.state) == 15 and main.mine_view.visual_tier("aurore") == 2 and main.background.aurore_tier == 2, "palier d'aurore 2 à 15 niveaux")
	main.show_tab("forge")
	await get_tree().process_frame
	main._on_buy_upgrade("fortune")
	await get_tree().process_frame
	_check(main.mine_view.visual_tier("fortune") == 3 and main.mine_view.block_view.fortune_tier == 3, "Fortune passe au palier 3 et dore le cristal")
	_check(main.mine_view.visual_tier("aurore") == 3 and main.background.aurore_tier == 3, "palier d'aurore 3 atteint au niveau total 16")
	_check(_node_has_text(main.toast_layer, "Palier 3 : Fil d'or") and _node_has_text(main.toast_layer, "Palier d'aurore 3 : Cœur prismatique"), "toasts de montée de palier Fortune et Aurore")
	_check(int(main._pending_aurore_tier) == 3, "bannière d'aurore en attente au retour à la Mine")
	main.show_tab("mine")
	await get_tree().process_frame
	_check(int(main._pending_aurore_tier) == 0 and main.mine_view._banner_title == "PALIER D'AURORE 3" and main.mine_view._banner_sub == "Cœur prismatique", "bannière de palier d'aurore affichée dans la Mine")
	# Affinage réel d'une relique : une gemme de plus en orbite autour du cristal.
	Game.state.relics = {}
	Game.state.relics["plume"] = 1
	Game.state.crystals = 1000
	main.show_tab("relics")
	await get_tree().process_frame
	main._on_refine_relic("plume")
	await get_tree().process_frame
	_check(Game.logic.relic_level(Game.state, "plume") == 2 and main.mine_view.block_view.relic_glints == 2 and (main.mine_view.block_view.relic_colors as Array).size() == 1, "affinage réel d'une relique ajoute des gemmes en orbite")
	Game.state.relics = {"plume": 2, "graine": 2, "boussole": 2, "comete": 2, "oeil": 2}
	main._refresh_hud(true)
	await get_tree().process_frame
	_check(main.mine_view.block_view.relic_glints == 10 and (main.mine_view.block_view.relic_colors as Array).size() == 5, "gemmes de reliques en orbite sur le cristal")
	Game.state.upgrades = {"pickaxe": 14, "resonance": 14, "sentinel": 14, "fortune": 14}
	main._refresh_hud(true)
	await get_tree().process_frame
	_check(main.mine_view.visual_tier("pickaxe") == 5 and main.mine_view.visual_tier("aurore") == 5 and main.background.aurore_tier == 5 and main.background.fortune_tier == 5 and main.mine_view.block_view.fortune_tier == 5, "paliers 5 appliqués à la Mine, au décor et au cristal")
	# Pioche : les 5 paliers sont couverts et la branche critique est exercée.
	var tier_levels := [0, 2, 5, 9, 14]
	for i in 5:
		var lvl: int = int(tier_levels[i])
		main.mine_view.set_visual_tiers({"pickaxe": VisualTiers.tier_for_level(lvl), "resonance": 1, "sentinel": 1, "fortune": 1, "aurore": 1, "relic_total": 0, "relic_colors": []})
		await get_tree().process_frame
		_check(main.mine_view.visual_tier("pickaxe") == i + 1 and main.mine_view.pickaxe._mats.size() == 5 and main.mine_view.pickaxe._star_buf.size() == 8, "pioche : palier %d prêt à dessiner" % (i + 1))
	main.mine_view._swing_t = 1.0
	main.mine_view.play_tap({"damage": 12.0, "crit": true, "broke": false})
	await get_tree().process_frame
	_check(main.mine_view._swing_crit and main.mine_view._swing_t < 1.0, "pioche : frappe critique avec traînée renforcée")
	main.mine_view.play_tap({"damage": 12.0, "crit": false, "broke": false})
	await get_tree().process_frame
	_check(not main.mine_view._swing_crit, "pioche : frappe normale sans éclat critique")
	main.mine_view._swing_t = 1.0
	main.mine_view._swing_crit = false
	main.mine_view.fx.clear_all()
	main.mine_view._shake_power = 0.0
	main.mine_view.set_visual_tiers(VisualTiers.tiers_for_state(Game.state))
	await get_tree().process_frame

	# Effets de combo : montée et maximum, intensité liée au palier de Résonance.
	var mv = main.mine_view
	_check(int(mv.combo_fx_params("rise", 5).sparks) > int(mv.combo_fx_params("rise", 1).sparks) and float(mv.combo_fx_params("rise", 5).radius) > float(mv.combo_fx_params("rise", 1).radius) and int(mv.combo_fx_params("rise", 5).rings) > int(mv.combo_fx_params("rise", 1).rings), "montée de combo : paramètres croissants avec la Résonance")
	_check(int(mv.combo_fx_params("max", 5).rings) > int(mv.combo_fx_params("max", 1).rings) and int(mv.combo_fx_params("max", 5).burst) > int(mv.combo_fx_params("max", 1).burst) and float(mv.combo_fx_params("max", 5).flash) > float(mv.combo_fx_params("max", 1).flash) and float(mv.combo_fx_params("max", 5).shake) > float(mv.combo_fx_params("max", 1).shake) and int(mv.combo_fx_params("max", 5).text_size) > int(mv.combo_fx_params("max", 1).text_size), "combo maximal : paramètres croissants avec la Résonance")
	_check(int(mv.combo_fx_params("hold", 5).sparks) > int(mv.combo_fx_params("hold", 1).sparks) and float(mv.combo_fx_params("hold", 5).radius) > float(mv.combo_fx_params("hold", 1).radius) and int(mv.combo_fx_params("rise", 99).sparks) == int(mv.combo_fx_params("rise", 5).sparks) and int(mv.combo_fx_params("rise", 0).sparks) == int(mv.combo_fx_params("rise", 1).sparks) and (mv.combo_fx_params("inconnu", 3) as Dictionary).is_empty(), "maximum maintenu, palier borné et type inconnu sans effet")
	var count_text := func(needle: String) -> int:
		var n := 0
		for t in mv.fx._texts:
			if String(t.text) == needle:
				n += 1
		return n
	var tier_tiers := func(tier: int) -> Dictionary:
		return {"pickaxe": 1, "resonance": tier, "sentinel": 1, "fortune": 1, "aurore": 1, "relic_total": 0, "relic_colors": []}
	var rise_probe := func(tier: int, combo: int) -> Dictionary:
		mv.fx.clear_all()
		mv._combo_pulse = 0.0
		mv._shake_power = 0.0
		mv._swing_t = 1.0
		mv.set_visual_tiers(tier_tiers.call(tier))
		mv.play_tap({"damage": 10.0, "crit": false, "broke": false, "combo": combo, "combo_prev": combo - 1, "combo_raised": true, "combo_max": 40, "combo_maxed": false})
		var max_r := 0.0
		for r in mv.fx._rings:
			max_r = maxf(max_r, float(r.max_radius))
		return {"pulse": float(mv._combo_pulse), "rings": mv.fx._rings.size(), "particles": mv.fx._particles.size(), "radius": max_r, "text": int(count_text.call("COMBO %d" % combo)) > 0}
	var rise_lo: Dictionary = rise_probe.call(1, 13)
	var rise_hi: Dictionary = rise_probe.call(5, 15)
	_check(float(rise_hi.pulse) > float(rise_lo.pulse) and int(rise_hi.rings) > int(rise_lo.rings) and int(rise_hi.particles) > int(rise_lo.particles) and float(rise_hi.radius) > float(rise_lo.radius) and bool(rise_hi.text) and not bool(rise_lo.text), "montée de combo : anneaux, éclats et impulsion renforcés du palier 1 au palier 5, jalon « COMBO 15 »")
	var max_probe := func(tier: int) -> Dictionary:
		mv.fx.clear_all()
		mv._combo_pulse = 0.0
		mv._shake_power = 0.0
		mv._swing_t = 1.0
		mv.set_visual_tiers(tier_tiers.call(tier))
		mv.play_tap({"damage": 10.0, "crit": false, "broke": false, "combo": 40, "combo_prev": 39, "combo_raised": true, "combo_max": 40, "combo_maxed": true})
		var max_r := 0.0
		for r in mv.fx._rings:
			max_r = maxf(max_r, float(r.max_radius))
		return {"pulse": float(mv._combo_pulse), "rings": mv.fx._rings.size(), "particles": mv.fx._particles.size(), "radius": max_r, "flash": float(mv.fx._flash_life), "shake": float(mv._shake_power), "text": int(count_text.call("COMBO MAX")) > 0}
	var max_lo: Dictionary = max_probe.call(1)
	var max_mid: Dictionary = max_probe.call(3)
	var max_hi: Dictionary = max_probe.call(5)
	_check(bool(max_lo.text) and bool(max_hi.text) and float(max_hi.pulse) > float(max_mid.pulse) and float(max_mid.pulse) > float(max_lo.pulse) and int(max_hi.rings) > int(max_mid.rings) and int(max_mid.rings) > int(max_lo.rings) and int(max_hi.particles) > int(max_lo.particles) and float(max_hi.radius) > float(max_lo.radius) and float(max_hi.flash) > float(max_lo.flash) and float(max_hi.shake) > float(max_lo.shake), "combo maximal : ondes, gerbe, texte « COMBO MAX », flash et secousse croissants avec la Résonance")
	mv.fx.clear_all()
	mv._combo_pulse = 0.0
	mv._shake_power = 0.0
	mv._swing_t = 1.0
	mv.set_visual_tiers(tier_tiers.call(3))
	mv.play_tap({"damage": 10.0, "crit": false, "broke": false, "combo": 40, "combo_prev": 40, "combo_raised": false, "combo_max": 40, "combo_maxed": true})
	_check(int(count_text.call("COMBO MAX")) == 0 and mv.fx._texts.size() == 1 and mv.fx._rings.size() == 2 and mv.fx._particles.size() < int(max_lo.particles) and float(mv._combo_pulse) > 0.0 and mv.fx._flash_life <= 0.0, "maximum maintenu : écho discret sans texte ni flash")
	# Chaîne réelle : deux taps consécutifs font monter le combo et déclenchent l'impulsion.
	main.show_tab("mine")
	await get_tree().process_frame
	mv.set_visual_tiers(VisualTiers.tiers_for_state(Game.state))
	mv.fx.clear_all()
	mv._combo_pulse = 0.0
	mv._shake_power = 0.0
	mv._swing_t = 1.0
	Game.state.combo = 0
	Game.state.last_hit_time = -1000.0
	Game.state.block.hp = 1.0e12
	Game.state.block.max_hp = 1.0e12
	Game.state.fever_meter = 0.0
	Game.state.fever_end = Game.now() + 60.0
	main.debug_tap()
	var pulse_first: float = float(mv._combo_pulse)
	main.debug_tap()
	_check(int(Game.state.combo) == 2 and is_equal_approx(pulse_first, 0.0) and float(mv._combo_pulse) > 0.0 and mv.fx._rings.size() >= 4, "taps réels : la montée de combo déclenche l'impulsion de la carte")
	# Poursuite réelle jusqu'au maximum (Résonance 14 : 40 + 6 × 14 = 124).
	for i in 122:
		main.debug_tap()
	var max_count := int(count_text.call("COMBO MAX"))
	_check(int(Game.state.combo) == 124 and float(mv._combo_pulse) > 1.0 and mv.fx._flash_life > 0.0 and float(mv._shake_power) >= 20.0 and max_count >= 1, "taps réels : la chaîne jusqu'au combo maximum déclenche ondes, flash et secousse")
	main.debug_tap()
	_check(int(Game.state.combo) == 124 and int(count_text.call("COMBO MAX")) == max_count, "taps réels : le maximum maintenu n'ajoute pas de second « COMBO MAX »")
	await get_tree().create_timer(0.15).timeout
	_check(float(mv._combo_pulse) < 1.7 and float(mv._combo_pulse) > 0.0, "impulsion de combo : décroissance progressive après le coup")
	await get_tree().process_frame
	mv.fx.clear_all()
	mv._combo_pulse = 0.0
	mv._shake_power = 0.0
	mv._swing_t = 1.0
	mv.clear_banner_queue()
	mv._banner_t = 0.0
	Game.state.combo = 0
	Game.state.last_hit_time = -1000.0
	Game.state.fever_end = 0.0
	Game.state.fever_meter = 0.0
	mv.set_visual_tiers(VisualTiers.tiers_for_state(Game.state))
	await get_tree().process_frame

	await _test_off_tab_aging(main)
	main.show_tab("forge")
	await get_tree().process_frame
	_check(_node_has_text(main.panels_root, "PALIER D'AURORE 5 / 5") and _node_has_text(main.panels_root, "Éclat céleste"), "Forge affiche le palier d'aurore maximal")
	_check(_node_has_text(main.panels_root, "Palier 5 • Lame stellaire") and _node_has_text(main.panels_root, "Palier 5 • Trésor céleste"), "Forge affiche les paliers d'amélioration maximaux")
	# Shader du ciel allégé : deux octaves de bruit et chaleur de la Ruée à un seul échantillon.
	var sky_code: String = (main.background._mat.shader as Shader).code
	var fbm_start := sky_code.find("float fbm(")
	var fbm_end := sky_code.find("\n}", fbm_start)
	var fbm_body := sky_code.substr(fbm_start, fbm_end - fbm_start)
	_check(fbm_start >= 0 and fbm_body.count("vnoise(") == 2 and not fbm_body.contains("for ("), "shader du ciel : bruit à deux octaves sans boucle")
	var heat_start := sky_code.find("if (energy > 0.004)")
	var heat_end := sky_code.find("\n\t}", heat_start)
	var heat_body := sky_code.substr(heat_start, heat_end - heat_start)
	_check(heat_start >= 0 and heat_body.count("vnoise(") == 1 and not heat_body.contains("fbm("), "shader du ciel : onde de chaleur de la Ruée à un seul échantillon de bruit")
	# Uniform réel du shader d'aurore.
	main.background.set_visual_tiers(4, 2, true)
	_check(is_equal_approx(float(main.background._mat.get_shader_parameter("tier")), 3.0), "uniform tier du shader à 3 pour Aurore 4")
	main.background.set_visual_tiers(5, 5, true)
	_check(is_equal_approx(float(main.background._mat.get_shader_parameter("tier")), 4.0), "uniform tier du shader à 4 pour Aurore 5")

	# Bannière d'aurore mise en file derrière une bannière de sanctuaire.
	Game.state.shards = int(GameData.biome(1).unlock_cost) + 100
	Game.state.biomes_unlocked[1] = false
	Game.state.current_biome = 0
	main._refresh_hud(true)
	main._pending_aurore_tier = 2
	main._on_unlock_biome(1)
	await get_tree().process_frame
	_check(main.mine_view._banner_title == "NOUVEAU SANCTUAIRE" and int(main._pending_aurore_tier) == 0 and main.mine_view._banner_queue.size() == 1, "bannière d'aurore mise en file derrière celle du sanctuaire")
	main.mine_view._banner_t = 0.01
	await get_tree().process_frame
	await get_tree().process_frame
	_check(main.mine_view._banner_title == "PALIER D'AURORE 2" and main.mine_view._banner_sub == "Voile d'opale", "bannière d'aurore affichée après celle du sanctuaire")

	# Renaissance : retour aux paliers 1 et file de bannières vidée.
	Game.state.run_shards_earned = Game.logic.prestige_threshold(Game.state)
	main.show_tab("stars")
	await get_tree().process_frame
	main._on_prestige_pressed()
	await get_tree().process_frame
	main._pending_aurore_tier = 3
	main.mine_view.queue_banner("Test", "Test", Color.WHITE)
	main._confirm_prestige()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(VisualTiers.total_upgrade_levels(Game.state) == 0 and main.mine_view.visual_tier("pickaxe") == 1 and main.mine_view.visual_tier("aurore") == 1 and main.background.aurore_tier == 1 and main.background.fortune_tier == 1 and main.mine_view.block_view.fortune_tier == 1, "Renaissance ramène les paliers visuels au niveau 1")
	_check(int(main._pending_aurore_tier) == 0 and main.mine_view._banner_queue.is_empty(), "Renaissance vide la bannière d'aurore en attente")

	# Réinitialisation : paliers, gemmes et bannière remis à zéro.
	main._pending_aurore_tier = 4
	main._open_modal("reset_confirm")
	await get_tree().process_frame
	main._on_reset_confirm()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(int(main._pending_aurore_tier) == 0 and main.mine_view._banner_queue.is_empty() and int(Game.state.stats.prestiges) == 0, "réinitialisation vide la bannière en attente")
	_check(main.mine_view.visual_tier("pickaxe") == 1 and main.mine_view.visual_tier("aurore") == 1 and main.mine_view.block_view.fortune_tier == 1 and main.mine_view.block_view.relic_glints == 0 and (main.mine_view.block_view.relic_colors as Array).is_empty() and main.background.aurore_tier == 1 and main.background.fortune_tier == 1, "réinitialisation ramène les paliers et effets au niveau 1")

	# Cibles tactiles : 48 dp (144 px logiques sur les écrans mobiles 2× à 3×).
	main.show_tab("forge")
	await get_tree().process_frame
	await get_tree().process_frame
	var forge_btn := _find_button(main.panels_root, "Améliorer")
	_check(forge_btn != null and forge_btn.custom_minimum_size.y >= UiKit.TOUCH_MIN, "boutons de panneau à la cible tactile 48 dp")
	_check(_font_size_of(main.panels_root, "Dégâts du pic") == 27, "libellé de statistique agrandi à 27 px")
	_check(main.nav_buttons[0].custom_minimum_size.y >= UiKit.TOUCH_MIN, "onglets de navigation à la cible tactile 48 dp")
	main.show_tab("mine")
	await get_tree().process_frame

	# Zone sûre simulée : encoche en haut (96 px) et barre de gestes en bas (48 px).
	var base_hud: float = main._hud_height
	var base_nav: float = main._nav_height
	var base_block_y: float = main.background._block_y
	var insets: Dictionary = main._insets_from_safe_rect(Rect2i(0, 96, 1080, 1776), Vector2i(1080, 1920), Vector2(1080, 1920))
	_check(is_equal_approx(float(insets.top), 96.0) and is_equal_approx(float(insets.bottom), 48.0), "conversion de la zone sûre")
	main.debug_set_safe_insets(0.0, float(insets.top), 0.0, float(insets.bottom))
	await get_tree().process_frame
	_check(is_equal_approx(main._hud_height, base_hud + 96.0), "marge sûre haute appliquée au HUD")
	_check(is_equal_approx(main._nav_height, base_nav + 48.0), "marge sûre basse appliquée à la navigation")
	_check(is_equal_approx(float(main.mine_view.hud_height), main._hud_height) and is_equal_approx(float(main.mine_view.nav_height), main._nav_height), "MineView utilise les hauteurs sûres")
	_check(is_equal_approx(main.background._block_y, main.background._compute_block_y(main.background.size.y)) and not is_equal_approx(main.background._block_y, base_block_y), "décor du fond recentré après changement des zones sûres")
	_check(main._is_in_mine_area(Vector2(540.0, main._hud_height + 20.0)) and not main._is_in_mine_area(Vector2(540.0, main._hud_height - 20.0)), "zone de minage sous la zone sûre haute")

	# Cas extrême : 144 px en haut et en bas (grande encoche + grande barre de gestes).
	main.debug_set_safe_insets(0.0, 144.0, 0.0, 144.0)
	await get_tree().process_frame
	var combo: Rect2 = main.mine_view._combo_rect()
	var sentinel: Rect2 = main.mine_view._sentinel_rect()
	_check(combo.end.y <= sentinel.position.y - 8.0, "grandes zones sûres : Combo et Sentinelle sans chevauchement")
	_check(sentinel.end.y <= 1920.0 - main._nav_height - 4.0, "grandes zones sûres : Sentinelle au-dessus de la navigation")
	main.debug_set_safe_insets(0.0, 0.0, 0.0, 0.0)
	await get_tree().process_frame
	_check(is_equal_approx(main._hud_height, base_hud) and is_equal_approx(main._nav_height, base_nav), "marges sûres réinitialisées")

	await _test_touch_scroll(main)
	await _test_recommend_destinations(main)
	await _test_onboarding_ui(main)
	await _test_sfx_music_gating()
	await _test_autoload_music_toggle(main)

	print("RÉSULTAT UI: %d réussis, %d échoués" % [_ok, _fail])
	get_tree().quit(0 if _fail == 0 else 1)
