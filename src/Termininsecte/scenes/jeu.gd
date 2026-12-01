extends Node2D

const DISTANCE_VICTOIRE: float = 2000.0
const PLANTE = preload("res://scenes/plante.tscn")
const OBSTACLE_SOL = preload("res://obstacle_sol.tscn")

# Dimensions utilisées pour vérifier les passages.
const MARGE_VOL: float = 85.0
const RAYON_SECURITE: float = 45.0
const DEMI_LARGEUR_OBSTACLE: float = 60.0

# Précision et limite de la simulation.
const PAS_SIMULATION: float = 1.0 / 30.0
const MAX_TRAJECTOIRES: int = 120

var distance: float = 0.0
var score: int = 0
var niveau: int = 1

var delai_plante: float = 1.0
var delai_obstacle: float = 3.0
var nombre_plantes: int = 0

# Le premier obstacle vient du plafond.
var prochain_obstacle_au_sol: bool = false

@onready var texte_distance: Label = $Interface/Distance


func _ready() -> void:
	$Interface/Defaite.hide()
	$Interface/Defaite.process_mode = Node.PROCESS_MODE_ALWAYS

	$Interface/Defaite/Rejouer.pressed.connect(rejouer)
	$Interface/Defaite/MenuPrincipal.pressed.connect(retour_menu)
	$Interface/Defaite/Quitter.pressed.connect(quitter)


func _process(delta: float) -> void:
	# Faire avancer la distance : un niveau toutes les 16 secondes.
	distance += 12.5 * delta
	niveau = int(distance / 200.0) + 1

	# Régler la vitesse une seule fois.
	$Decor.vitesse = minf(
		650.0 + (niveau - 1) * 75.0,
		1000.0
	)

	texte_distance.text = "Distance : %d m | Niveau %d" % [
		int(distance), niveau
	]

	# Vérifier la victoire.
	if distance >= DISTANCE_VICTOIRE:
		terminer_partie(true)
		return

	# Apparition des plantes volantes.
	delai_plante -= delta

	if delai_plante <= 0.0:
		creer_plante()

		delai_plante = maxf(
			0.45,
			1.05 - (niveau - 1) * 0.10
		)

	# Apparition des obstacles.
	delai_obstacle -= delta

	if delai_obstacle <= 0.0:
		if creer_obstacle():
			delai_obstacle = maxf(
				0.85,
				1.4 - (niveau - 1) * 0.10
			)
		else:
			delai_obstacle = 0.25

func creer_plante() -> void:
	var plante = PLANTE.instantiate()
	var taille: Vector2 = get_viewport_rect().size

	nombre_plantes += 1

	var hauteur: float = randf_range(
		20.0,
		taille.y - 20.0
	)

	# Une plante sur deux apparaît à la hauteur du joueur.
	if nombre_plantes % 2 == 0:
		hauteur = clampf(
			$Insecte.position.y,
			20.0,
			taille.y - 20.0
		)

	plante.position = Vector2(
		taille.x + 60.0,
		hauteur
	)

	plante.vitesse = minf(
		700.0 + (niveau - 1) * 80.0,
		1300.0
	)

	add_child(plante)


func creer_obstacle() -> bool:
	var taille: Vector2 = get_viewport_rect().size

	var hauteur_max: float = minf(
		240.0 + (niveau - 1) * 15.0,
		320.0
	)

	# Apparition dans l'écran pour voir l'avertissement.
	var position_x: float = taille.x - 100.0

	# Le côté est fixé pour cette apparition.
	var au_sol: bool = prochain_obstacle_au_sol

	for tentative in range(5):
		var hauteur: float = randf_range(
			160.0,
			hauteur_max
		)

		# Limites d'un obstacle venant du plafond.
		var haut: float = 0.0
		var bas: float = hauteur
		var position_y: float = 0.0

		# Limites d'un obstacle venant du sol.
		if au_sol:
			haut = taille.y - hauteur
			bas = taille.y
			position_y = taille.y

		var candidat: Dictionary = {
			"x": position_x,
			"haut": haut,
			"bas": bas,
			"vitesse": float($Decor.vitesse)
		}

		if not passage_possible(candidat):
			continue

		var obstacle = OBSTACLE_SOL.instantiate()

		obstacle.position = Vector2(
			position_x,
			position_y
		)

		obstacle.scale.y = hauteur / 180.0
		obstacle.vitesse = $Decor.vitesse

		# Croissance adaptée au nouveau rythme.
		obstacle.duree_alerte = 0.25
		obstacle.duree_croissance = 0.35

		# Retourner la plante du plafond.
		if not au_sol:
			obstacle.rotation = PI

		# Conserver les dimensions finales pour la simulation.
		obstacle.set_meta("haut", haut)
		obstacle.set_meta("bas", bas)
		obstacle.add_to_group("obstacles")

		add_child(obstacle)

		# Alterner uniquement après une apparition réussie.
		prochain_obstacle_au_sol = not prochain_obstacle_au_sol

		return true

	return false


func passage_possible(candidat: Dictionary) -> bool:
	var obstacles: Array[Dictionary] = []

	# Inclure les obstacles déjà présents.
	for obstacle in get_tree().get_nodes_in_group("obstacles"):
		if obstacle.is_queued_for_deletion():
			continue

		obstacles.append({
			"x": float(obstacle.position.x),
			"haut": float(obstacle.get_meta("haut")),
			"bas": float(obstacle.get_meta("bas")),
			"vitesse": float(obstacle.vitesse)
		})

	# Inclure l'obstacle qu'on souhaite créer.
	obstacles.append(candidat)

	var joueur = $Insecte
	var hauteur_ecran: float = get_viewport_rect().size.y

	var limite_x: float = (
		DEMI_LARGEUR_OBSTACLE + RAYON_SECURITE
	)

	# Calculer jusqu'à quand il faut simuler.
	var duree: float = 0.0

	for obstacle in obstacles:
		var temps_passage: float = (
			float(obstacle["x"])
			- joueur.position.x
			+ limite_x
		) / float(obstacle["vitesse"])

		duree = maxf(duree, temps_passage)

	# Un état contient :
	# x = hauteur du joueur, y = vitesse verticale.
	var etats: Array[Vector2] = [
		Vector2(joueur.position.y, joueur.velocity.y)
	]

	var temps: float = 0.0

	while temps < duree:
		var suivants: Array[Vector2] = []
		var deja_vus: Dictionary = {}

		# Obstacles qui croisent le joueur pendant ce pas.
		var dangers: Array[Dictionary] = []

		for obstacle in obstacles:
			var x_debut: float = (
				float(obstacle["x"])
				- float(obstacle["vitesse"]) * temps
			)

			var x_fin: float = (
				x_debut
				- float(obstacle["vitesse"]) * PAS_SIMULATION
			)

			if (
				x_fin <= joueur.position.x + limite_x
				and x_debut >= joueur.position.x - limite_x
			):
				dangers.append(obstacle)

		for etat in etats:
			# Tester les deux commandes : relâcher et voler.
			for voler in [false, true]:
				var vitesse_y: float = (
					etat.y
					+ joueur.gravite * PAS_SIMULATION
				)

				if voler:
					vitesse_y -= (
						joueur.force_montee * PAS_SIMULATION
					)

				vitesse_y = clampf(
					vitesse_y,
					-joueur.vitesse_max,
					joueur.vitesse_max
				)

				var y: float = (
					etat.x + vitesse_y * PAS_SIMULATION
				)

				# Reproduire les limites de vol du joueur.
				if y < MARGE_VOL:
					y = MARGE_VOL
					vitesse_y = 0.0

				elif y > hauteur_ecran - MARGE_VOL:
					y = hauteur_ecran - MARGE_VOL
					vitesse_y = 0.0

				var touche: bool = false

				for obstacle in dangers:
					# Vérifier le trajet entre les deux positions.
					if (
						maxf(etat.x, y) + RAYON_SECURITE
						>= float(obstacle["haut"])
						and minf(etat.x, y) - RAYON_SECURITE
						<= float(obstacle["bas"])
					):
						touche = true
						break

				if touche:
					continue

				# Regrouper les trajectoires très similaires.
				var cle := Vector2i(
					int(y / 12.0),
					int(vitesse_y / 40.0)
				)

				if not deja_vus.has(cle):
					deja_vus[cle] = true
					suivants.append(Vector2(y, vitesse_y))

		# Aucune trajectoire conservée ne passe.
		if suivants.is_empty():
			return false

		# Limiter le coût de la simulation.
		if suivants.size() > MAX_TRAJECTOIRES:
			var selection: Array[Vector2] = []

			for i in range(MAX_TRAJECTOIRES):
				var indice: int = int(
					float(i) * suivants.size()
					/ MAX_TRAJECTOIRES
				)

				selection.append(suivants[indice])

			suivants = selection

		etats = suivants
		temps += PAS_SIMULATION

	# Une trajectoire passe dans cette simulation.
	return true


func ajouter_points(points: int) -> void:
	score += points
	$Interface/Score.text = "Score : " + str(score)


func terminer_partie(victoire: bool = false) -> void:
	
	if $Interface/Defaite.visible:
		return
	ScoresGlobal.enregistrer_score(score)

	var titre: String = "Partie terminée !"

	if victoire:
		titre = "Victoire !"

	$Interface/Defaite/Titre.text = (
		"%s\nScore : %d\nDistance : %d m"
		% [titre, score, int(distance)]
	)

	$Interface/Defaite.show()
	$Interface/Defaite/Rejouer.grab_focus()
	get_tree().paused = true

func rejouer() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func retour_menu() -> void:
	get_tree().paused = false

	get_tree().change_scene_to_file(
		"res://scenes/menu_principal.tscn"
	)


func quitter() -> void:
	get_tree().quit()

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey:
		if not event.pressed or event.echo:
			return

		if $Interface/Defaite.visible:
			return

		match event.physical_keycode:
			KEY_F9:
				$Insecte.vies = 0
				$Interface/Vies.mettre_a_jour(0)
				terminer_partie(false)
				get_viewport().set_input_as_handled()

			KEY_F10:
				terminer_partie(true)
				get_viewport().set_input_as_handled()
