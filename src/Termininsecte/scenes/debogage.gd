extends Node2D

var texte: Label
var memoire_min: float = INF
var memoire_max: float = 0.0


func _ready() -> void:
	# F12 fonctionne aussi pendant la pause.
	process_mode = Node.PROCESS_MODE_ALWAYS

	texte = Label.new()
	texte.position = Vector2(20.0, 120.0)
	texte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texte.add_theme_font_size_override("font_size", 18)
	texte.add_theme_color_override("font_color", Color.WHITE)
	texte.add_theme_color_override("font_outline_color", Color.BLACK)
	texte.add_theme_constant_override("outline_size", 6)
	add_child(texte)

	hide()


func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		if event.pressed and not event.echo:
			if event.physical_keycode == KEY_F12:
				visible = not visible
				get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	# Conversion des octets en Mio.
	var memoire: float = (
		float(OS.get_static_memory_usage()) / 1048576.0
	)

	memoire_min = minf(memoire_min, memoire)
	memoire_max = maxf(memoire_max, memoire)

	if not visible:
		return

	texte.text = (
		"DÉBOGAGE — F12 pour masquer\n"
		+ "FPS : %d\n"
		+ "Mémoire Godot : %.2f Mio\n"
		+ "Minimum : %.2f Mio\n"
		+ "Maximum : %.2f Mio\n"
		+ "Cyan : collisions | Jaune : vitesse"
	) % [
		Engine.get_frames_per_second(),
		memoire,
		memoire_min,
		memoire_max
	]

	queue_redraw()


func _draw() -> void:
	var scene: Node = get_tree().current_scene

	if scene == null:
		return

	# Convertir les positions du jeu vers notre couche de débogage.
	var vers_local: Transform2D = (
		get_global_transform_with_canvas().affine_inverse()
	)

	var collisions: Array[Node] = scene.find_children(
		"*", "CollisionShape2D", true, false
	)

	for noeud in collisions:
		var collision := noeud as CollisionShape2D

		if collision.disabled or collision.shape == null:
			continue

		draw_set_transform_matrix(
			vers_local * collision.get_global_transform_with_canvas()
		)

		var forme: Shape2D = collision.shape
		var couleur := Color(0.0, 1.0, 1.0, 0.25)

		if forme is CircleShape2D:
			draw_circle(Vector2.ZERO, forme.radius, couleur)
			draw_arc(
				Vector2.ZERO,
				forme.radius,
				0.0,
				TAU,
				48,
				Color.CYAN,
				1.5
			)

		elif forme is RectangleShape2D:
			var rectangle := Rect2(
				-forme.size / 2.0,
				forme.size
			)
			draw_rect(rectangle, couleur)
			draw_rect(rectangle, Color.CYAN, false, 1.5)

	# Revenir aux coordonnées locales avant de dessiner la flèche.
	draw_set_transform_matrix(Transform2D.IDENTITY)

	var joueur := scene.get_node_or_null("Insecte") as CharacterBody2D

	if joueur == null:
		return

	var transformation: Transform2D = (
		vers_local * joueur.get_global_transform_with_canvas()
	)
	var debut: Vector2 = transformation * Vector2.ZERO
	var fin: Vector2 = transformation * (joueur.velocity * 0.25)

	if debut.distance_to(fin) > 2.0:
		draw_line(debut, fin, Color.YELLOW, 3.0)

		var direction: Vector2 = (fin - debut).normalized()
		draw_line(
			fin,
			fin - direction.rotated(0.5) * 12.0,
			Color.YELLOW,
			3.0
		)
		draw_line(
			fin,
			fin - direction.rotated(-0.5) * 12.0,
			Color.YELLOW,
			3.0
		)
