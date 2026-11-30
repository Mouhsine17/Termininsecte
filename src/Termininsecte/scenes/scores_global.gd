extends Node

const CHEMIN: String = "user://meilleurs_scores.cfg"

var classement: Array[int] = []


func _ready() -> void:
	var fichier := ConfigFile.new()

	if fichier.load(CHEMIN) == OK:
		var scores = fichier.get_value("scores", "classement", [])

		for valeur in scores:
			classement.append(int(valeur))

		trier_classement()


func enregistrer_score(points: int) -> void:
	classement.append(points)
	trier_classement()

	var fichier := ConfigFile.new()
	fichier.set_value("scores", "classement", classement)

	var erreur: Error = fichier.save(CHEMIN)

	if erreur != OK:
		push_error("Impossible de sauvegarder les meilleurs scores.")


func trier_classement() -> void:
	classement.sort()
	classement.reverse()

	# Conserver uniquement les cinq meilleurs.
	if classement.size() > 5:
		classement.resize(5)


func obtenir_texte() -> String:
	if classement.is_empty():
		return "Aucune partie enregistrée."

	var texte: String = ""

	for i in range(classement.size()):
		texte += "%d. %d points\n" % [
			i + 1,
			classement[i]
		]

	return texte
