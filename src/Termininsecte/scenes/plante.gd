extends Area2D

enum Etat { APPROCHE, PREPARATION, CHARGE }

@export var vitesse: float = 300.0
@export var distance_detection: float = 650.0
@export var duree_preparation: float = 0.65
@export var multiplicateur_charge: float = 1.5

var etat: Etat = Etat.APPROCHE
var joueur: CharacterBody2D
var temps_preparation: float = 0.0
var direction_charge: Vector2 = Vector2.LEFT
var vitesse_charge: float = 0.0
var cible_prevue: Vector2


func _ready() -> void:
	add_to_group("plantes")
	body_entered.connect(_on_body_entered)
	$AnimatedSprite2D.play("vol")

	joueur = get_parent().get_node_or_null("Insecte") as CharacterBody2D


func _physics_process(delta: float) -> void:
	match etat:
		Etat.APPROCHE:
			position.x -= vitesse * delta

			if is_instance_valid(joueur):
				var ecart_x: float = (
					global_position.x - joueur.global_position.x
				)

				# Prépare une attaque si le joueur est devant.
				if ecart_x > 0.0 and ecart_x <= distance_detection:
					preparer_charge()

		Etat.PREPARATION:
			# La plante ralentit pendant son avertissement.
			position.x -= vitesse * 0.2 * delta
			temps_preparation -= delta

			if temps_preparation <= 0.0:
				lancer_charge()

		Etat.CHARGE:
			position += direction_charge * vitesse_charge * delta

	# Supprime aussi les plantes sorties par le haut ou le bas.
	var hauteur: float = get_viewport_rect().size.y

	if (
		position.x < -200.0
		or position.y < -200.0
		or position.y > hauteur + 200.0
	):
		queue_free()


func preparer_charge() -> void:
	etat = Etat.PREPARATION
	temps_preparation = duree_preparation
	vitesse_charge = vitesse * multiplicateur_charge

	# Estime la position de la plante à la fin de l'avertissement.
	var depart_charge: Vector2 = global_position
	depart_charge.x -= vitesse * 0.2 * duree_preparation

	# Estime le temps nécessaire pour rejoindre le joueur.
	var distance_x: float = maxf(
		depart_charge.x - joueur.global_position.x, 0.0
	)
	var temps_trajet: float = distance_x / vitesse_charge
	var temps_prediction: float = minf(
		duree_preparation + temps_trajet, 1.2
	)

	# Position future estimée = position + vitesse × temps.
	cible_prevue = (
		joueur.global_position
		+ joueur.velocity * temps_prediction
	)

	# Le joueur reste à l'intérieur des limites de vol.
	var hauteur: float = get_viewport_rect().size.y
	cible_prevue.y = clampf(cible_prevue.y, 85.0, hauteur - 85.0)

	modulate = Color("#FF6868")


func lancer_charge() -> void:
	# La cible est verrouillée : on peut encore esquiver !
	direction_charge = (
		cible_prevue - global_position
	).normalized()

	etat = Etat.CHARGE
	modulate = Color.WHITE


func _on_body_entered(corps: Node2D) -> void:
	if corps.has_method("recevoir_degats"):
		corps.recevoir_degats()
		queue_free()
