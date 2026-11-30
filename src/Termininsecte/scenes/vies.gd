extends Label

var coeurs: Array[Label] = []
var vies_affichees: int = 3


func _ready() -> void:
	# Permettre au dernier cœur de clignoter même après la défaite.
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Retirer l'ancien texte.
	text = ""

	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 6)
	add_child(ligne)

	for i in range(3):
		var coeur := Label.new()
		coeur.text = "♥"
		coeur.mouse_filter = Control.MOUSE_FILTER_IGNORE

		coeur.add_theme_font_size_override("font_size", 32)
		coeur.add_theme_color_override(
			"font_color", Color("#EF3340")
		)
		coeur.add_theme_color_override(
			"font_outline_color", Color("#5B131A")
		)
		coeur.add_theme_constant_override("outline_size", 3)

		ligne.add_child(coeur)
		coeurs.append(coeur)


func mettre_a_jour(nombre: int) -> void:
	var nouvelles_vies: int = clampi(nombre, 0, coeurs.size())

	# Animer uniquement les cœurs qui viennent d'être perdus.
	for index in range(nouvelles_vies, vies_affichees):
		animer_perte(coeurs[index])

	vies_affichees = nouvelles_vies


func animer_perte(coeur: Label) -> void:
	var animation := create_tween()

	# Trois clignotements, puis disparition.
	for i in range(3):
		animation.tween_property(
			coeur, "modulate:a", 0.15, 0.10
		)
		animation.tween_property(
			coeur, "modulate:a", 1.0, 0.10
		)

	animation.tween_callback(coeur.hide)
