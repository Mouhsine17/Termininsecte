extends Area2D

@export var vitesse: float = 180.0
@export var duree_alerte: float = 1.0
@export var duree_croissance: float = 0.8

const LARGEUR: float = 120.0
const HAUTEUR_BASE: float = 180.0

var temps: float = 0.0
var croissance: float = 0.0
var taille_image: Vector2

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var collision: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	body_entered.connect(_on_body_entered)

	var texture: Texture2D = sprite.sprite_frames.get_frame_texture(
		"epines", 0
	)
	taille_image = texture.get_size()

	# Ancrer l'image par sa base pour pousser vers le haut.
	sprite.centered = false
	sprite.offset = Vector2(
		-taille_image.x / 2.0,
		-taille_image.y
	)
	sprite.position = Vector2.ZERO
	sprite.hide()
	sprite.play("epines")

	# Une forme indépendante pour chaque plante.
	collision.shape = RectangleShape2D.new()
	collision.shape.size = Vector2(LARGEUR, 1.0)
	collision.position = Vector2(0.0, -0.5)
	collision.set_deferred("disabled", true)

	$Polygon2D.hide()


func _physics_process(delta: float) -> void:
	position.x -= vitesse * delta
	temps += delta

	if temps < duree_alerte:
		# Afficher uniquement l'avertissement.
		queue_redraw()
	else:
		if not sprite.visible:
			sprite.show()
			collision.set_deferred("disabled", false)

		croissance = clampf(
			(temps - duree_alerte) / duree_croissance,
			0.0,
			1.0
		)

		# La plante et sa collision poussent ensemble.
		var hauteur: float = maxf(
			1.0, HAUTEUR_BASE * croissance
		)

		sprite.scale = Vector2(
			LARGEUR / taille_image.x,
			hauteur / taille_image.y
		)

		collision.shape.size = Vector2(LARGEUR, hauteur)
		collision.position = Vector2(0.0, -hauteur / 2.0)

		queue_redraw()

	if position.x < -200.0:
		queue_free()


func _draw() -> void:
	if temps >= duree_alerte:
		return

	# Une ligne orange clignotante annonce la sortie du sol.
	var intensite: float = (
		0.5 + 0.5 * sin(temps * 18.0)
	)
	var couleur := Color(1.0, 0.45, 0.05, intensite)

	draw_line(
		Vector2(-LARGEUR / 2.0, -8.0),
		Vector2(LARGEUR / 2.0, -8.0),
		couleur,
		8.0
	)


func _on_body_entered(corps: Node2D) -> void:
	if corps.has_method("recevoir_degats"):
		corps.recevoir_degats()
