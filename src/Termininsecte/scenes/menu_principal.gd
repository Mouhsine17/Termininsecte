extends Control


func _ready() -> void:
	$Boutons/MeilleursScores.pressed.connect(afficher_scores)
	$Boutons/Jouer.pressed.connect(jouer)
	$Boutons/Quitter.pressed.connect(quitter)
	$Boutons/Jouer.grab_focus()
	$Boutons/Regles.pressed.connect(afficher_regles)
	$Boutons/Options.pressed.connect(afficher_options)

	$OptionsJeu/Reglages/VolumeMusique.value_changed.connect(
		changer_volume_musique
	)
	$OptionsJeu/Reglages/VolumeEffets.value_changed.connect(
		changer_volume_effets
	)
	$OptionsJeu/Reglages/Sourdine.toggled.connect(changer_sourdine)


func jouer() -> void:
	get_tree().change_scene_to_file("res://scenes/jeu.tscn")


func quitter() -> void:
	get_tree().quit()

func afficher_regles() -> void:
	$ReglesJeu.popup_centered(Vector2i(650, 450))

func afficher_options() -> void:
	var bus_musique := AudioServer.get_bus_index("Musique")
	var bus_effets := AudioServer.get_bus_index("Effets")

	$OptionsJeu/Reglages/VolumeMusique.set_value_no_signal(
		AudioServer.get_bus_volume_linear(bus_musique) * 100.0
	)
	$OptionsJeu/Reglages/VolumeEffets.set_value_no_signal(
		AudioServer.get_bus_volume_linear(bus_effets) * 100.0
	)
	var bus_master := AudioServer.get_bus_index("Master")
	$OptionsJeu/Reglages/Sourdine.set_pressed_no_signal(
		AudioServer.is_bus_mute(bus_master)
	)

	$OptionsJeu.popup_centered(Vector2i(450, 250))


func changer_volume_musique(valeur: float) -> void:
	var bus := AudioServer.get_bus_index("Musique")
	AudioServer.set_bus_volume_linear(bus, valeur / 100.0)


func changer_volume_effets(valeur: float) -> void:
	var bus := AudioServer.get_bus_index("Effets")
	AudioServer.set_bus_volume_linear(bus, valeur / 100.0)
	

func changer_sourdine(active: bool) -> void:
	var bus := AudioServer.get_bus_index("Master")
	AudioServer.set_bus_mute(bus, active)

func afficher_scores() -> void:
	$FenetreScores.dialog_text = ScoresGlobal.obtenir_texte()
	$FenetreScores.popup_centered(Vector2i(450, 300))
