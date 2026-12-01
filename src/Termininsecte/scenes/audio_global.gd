extends Node

var son_clic: AudioStreamPlayer

var sons_impacts: Dictionary = {}
func _ready() -> void:
	configurer_menus_arcade()
	process_mode = Node.PROCESS_MODE_ALWAYS

	# Lecteur commun à tous les menus.
	son_clic = AudioStreamPlayer.new()
	son_clic.bus = "Effets"
	son_clic.volume_db = -6.0
	son_clic.max_polyphony = 4
	son_clic.stream = creer_son_clic()
	add_child(son_clic)

	# Détecter les nouveaux boutons.
	get_tree().node_added.connect(_sur_noeud_ajoute)

	# Connecter également les boutons déjà présents.
	for noeud in get_tree().root.find_children(
		"*", "BaseButton", true, false
	):
		connecter_bouton(noeud)


func _sur_noeud_ajoute(noeud: Node) -> void:
	if noeud is BaseButton:
		connecter_bouton(noeud)


func connecter_bouton(noeud: Node) -> void:
	var bouton := noeud as BaseButton

	if bouton == null:
		return

	if not bouton.pressed.is_connected(jouer_clic):
		bouton.pressed.connect(jouer_clic)


func jouer_clic() -> void:
	son_clic.play()


func creer_son_clic() -> AudioStreamWAV:
	# Fabriquer un court son de bouton.
	var frequence: int = 44100
	var duree: float = 0.04
	var nombre: int = int(frequence * duree)

	var donnees := PackedByteArray()
	donnees.resize(nombre * 2)

	for i in range(nombre):
		var temps: float = float(i) / float(frequence)

		# Attaque courte et disparition progressive.
		var enveloppe: float = (
			minf(temps / 0.001, 1.0)
			* exp(-temps * 100.0)
			* (1.0 - temps / duree)
		)

		var onde: float = (
			sin(TAU * 1000.0 * temps) * 0.7
			+ sin(TAU * 1800.0 * temps) * 0.3
		)

		var valeur: int = int(
			onde * enveloppe * 0.6 * 32767.0
		)

		# Échantillon audio sur 16 bits.
		donnees[i * 2] = valeur & 255
		donnees[i * 2 + 1] = (valeur >> 8) & 255

	var son := AudioStreamWAV.new()
	son.format = AudioStreamWAV.FORMAT_16_BITS
	son.mix_rate = frequence
	son.stereo = false
	son.data = donnees

	return son


func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		if event.pressed and not event.echo:
			if event.ctrl_pressed and event.physical_keycode == KEY_M:
				var bus := AudioServer.get_bus_index("Master")
				var muet := AudioServer.is_bus_mute(bus)

				AudioServer.set_bus_mute(bus, not muet)
				print("Sourdine : ", not muet)

				get_viewport().set_input_as_handled()


func jouer_degats() -> void:
	jouer_impact("degats")


func jouer_destruction() -> void:
	jouer_impact("destruction")


func jouer_impact(type_son: String) -> void:
	# Fabriquer chaque son une seule fois.
	if not sons_impacts.has(type_son):
		sons_impacts[type_son] = creer_impact(
			type_son == "destruction"
		)

	# Le lecteur reste dans AudioGlobal pendant tout le son.
	var lecteur := AudioStreamPlayer.new()
	lecteur.stream = sons_impacts[type_son]
	lecteur.bus = "Effets"
	lecteur.volume_db = -3.0
	lecteur.pitch_scale = randf_range(0.95, 1.05)

	add_child(lecteur)

	# Supprimer le lecteur après la lecture.
	lecteur.finished.connect(lecteur.queue_free)
	lecteur.play()


func creer_impact(destruction: bool) -> AudioStreamWAV:
	var frequence: int = 44100
	var duree: float = 0.16
	var debut: float = 260.0
	var fin: float = 100.0

	if destruction:
		duree = 0.24
		debut = 600.0
		fin = 60.0

	var nombre: int = int(frequence * duree)
	var pente: float = (fin - debut) / duree

	var donnees := PackedByteArray()
	donnees.resize(nombre * 2)

	for i in range(nombre):
		var temps: float = float(i) / float(frequence)

		# Un son descendant avec un peu de bruit.
		var phase: float = TAU * (
			debut * temps
			+ 0.5 * pente * temps * temps
		)

		var enveloppe: float = (
			minf(temps / 0.002, 1.0)
			* pow(1.0 - temps / duree, 3.0)
		)

		var onde: float = (
			sin(phase) * 0.65
			+ randf_range(-1.0, 1.0) * 0.35
		)

		var valeur: int = int(
			onde * enveloppe * 0.6 * 32767.0
		)

		donnees[i * 2] = valeur & 255
		donnees[i * 2 + 1] = (valeur >> 8) & 255

	var son := AudioStreamWAV.new()
	son.format = AudioStreamWAV.FORMAT_16_BITS
	son.mix_rate = frequence
	son.stereo = false
	son.data = donnees

	return son


func is_on_arcade() -> bool:
	return OS.get_executable_path().to_lower().contains("/home/prof/")


func manage_end_game() -> void:
	if is_on_arcade():
		if (
			Input.is_action_pressed("hotkey")
			and Input.is_action_pressed("quit")
		):
			get_tree().quit()
	else:
		if Input.is_action_just_pressed("quit"):
			get_tree().quit()


func _process(_delta: float) -> void:
	manage_end_game()
	
func configurer_menus_arcade() -> void:
	ajouter_axe_menu("ui_left", JOY_AXIS_LEFT_X, -1.0)
	ajouter_axe_menu("ui_right", JOY_AXIS_LEFT_X, 1.0)
	ajouter_axe_menu("ui_up", JOY_AXIS_LEFT_Y, -1.0)
	ajouter_axe_menu("ui_down", JOY_AXIS_LEFT_Y, 1.0)

	# Index 3 : bouton A de la borne, selon le tableau du prof.
	ajouter_bouton_menu("ui_accept", JOY_BUTTON_Y)

	# Index 1 : bouton B de la borne.
	ajouter_bouton_menu("ui_cancel", JOY_BUTTON_B)


func ajouter_axe_menu(
	action: String,
	axe: JoyAxis,
	direction: float
) -> void:
	var evenement := InputEventJoypadMotion.new()
	evenement.device = -1
	evenement.axis = axe
	evenement.axis_value = direction

	InputMap.action_set_deadzone(action, 0.4)

	if not InputMap.action_has_event(action, evenement):
		InputMap.action_add_event(action, evenement)


func ajouter_bouton_menu(
	action: String,
	bouton: JoyButton
) -> void:
	var evenement := InputEventJoypadButton.new()
	evenement.device = -1
	evenement.button_index = bouton

	if not InputMap.action_has_event(action, evenement):
		InputMap.action_add_event(action, evenement)
