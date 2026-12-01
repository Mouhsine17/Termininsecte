extends Panel

var fenetre_audio: AcceptDialog


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()

	$Reprendre.pressed.connect(reprendre)
	$Audio.pressed.connect(ouvrir_audio)
	$MenuPrincipal.pressed.connect(retour_menu)
	$Quitter.pressed.connect(quitter)

	creer_options_audio()


func _input(event: InputEvent) -> void:
	if not event.is_action_pressed("pause"):
		return

	# Laisser la combinaison de sortie prioritaire.
	if Input.is_action_pressed("quit"):
		return

	# Ne pas ouvrir la pause après la fin de partie.
	if get_parent().get_node("Defaite").visible:
		return

	if visible:
		reprendre()
	else:
		ouvrir_pause()

	get_viewport().set_input_as_handled()

func ouvrir_pause() -> void:
	show()
	get_tree().paused = true
	$Reprendre.grab_focus()


func reprendre() -> void:
	fenetre_audio.hide()
	hide()
	get_tree().paused = false


func retour_menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(
		"res://scenes/menu_principal.tscn"
	)


func quitter() -> void:
	get_tree().quit()


func creer_options_audio() -> void:
	fenetre_audio = AcceptDialog.new()
	fenetre_audio.title = "Audio"
	add_child(fenetre_audio)

	var colonne := VBoxContainer.new()
	colonne.add_theme_constant_override("separation", 12)
	fenetre_audio.add_child(colonne)

	ajouter_volume(colonne, "Musique", "Musique")
	ajouter_volume(colonne, "Effets sonores", "Effets")

	var sourdine := CheckBox.new()
	sourdine.name = "Sourdine"
	sourdine.text = "Couper tous les sons"
	sourdine.toggled.connect(changer_sourdine)
	colonne.add_child(sourdine)


func ajouter_volume(
	colonne: VBoxContainer,
	titre: String,
	nom_bus: String
) -> void:
	var etiquette := Label.new()
	etiquette.text = titre
	colonne.add_child(etiquette)

	var curseur := HSlider.new()
	curseur.name = nom_bus
	curseur.min_value = 0
	curseur.max_value = 100
	curseur.step = 1
	curseur.custom_minimum_size = Vector2(350, 30)
	curseur.value_changed.connect(
		changer_volume.bind(nom_bus)
	)
	colonne.add_child(curseur)


func ouvrir_audio() -> void:
	var colonne := fenetre_audio.get_child(0)

	for nom_bus in ["Musique", "Effets"]:
		var indice := AudioServer.get_bus_index(nom_bus)

		if indice >= 0:
			var curseur := colonne.get_node(nom_bus) as HSlider
			curseur.set_value_no_signal(
				AudioServer.get_bus_volume_linear(indice) * 100.0
			)

	var master := AudioServer.get_bus_index("Master")
	var sourdine := colonne.get_node("Sourdine") as CheckBox
	sourdine.set_pressed_no_signal(
		AudioServer.is_bus_mute(master)
	)

	fenetre_audio.popup_centered(Vector2i(420, 260))


func changer_volume(valeur: float, nom_bus: String) -> void:
	var indice := AudioServer.get_bus_index(nom_bus)

	if indice >= 0:
		AudioServer.set_bus_volume_linear(
			indice, valeur / 100.0
		)


func changer_sourdine(active: bool) -> void:
	var master := AudioServer.get_bus_index("Master")
	AudioServer.set_bus_mute(master, active)
