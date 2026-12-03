# Termininsecte

**Termininsecte** est un jeu d’action en 2D à défilement horizontal, inspiré de _Jetpack Joyride_ et réalisé sur le thème des insectes. Le joueur contrôle un insecte ailé équipé d’un blaster dans une forêt peuplée de plantes carnivores et de tiges épineuses.

**Auteur :** Mouhsine Abiola Adjao ACHAMOU  
**Formation :** Techniques de l’informatique, Cégep de Shawinigan  
**Cours :** Programmation jeux et multimédias — 420-0SW  
**Technologies :** Godot 4.7.2 et GDScript  
**Plateforme cible :** borne arcade sous Linux

## Objectif et règles

L’objectif est d’atteindre **2 000 mètres** en conservant au moins un cœur.

- Le joueur commence avec **trois cœurs rouges**.
- Un contact avec une plante carnivore ou une tige épineuse retire un cœur.
- Le cœur perdu clignote avant de disparaître. L’insecte clignote également pendant sa courte période d’invincibilité.
- Les plantes carnivores volantes peuvent être détruites avec le blaster ou esquivées. Une plante rouge annonce une charge.
- Les tiges épineuses alternent entre le sol et le plafond. Un avertissement orange annonce leur apparition, puis elles poussent dans la zone de jeu. Elles résistent aux tirs.
- Chaque plante volante détruite rapporte **100 points**. La distance est affichée séparément du score.
- Tous les **200 mètres**, un nouveau niveau augmente la vitesse et la fréquence des dangers, jusqu’aux limites définies dans le jeu.
- Atteindre 2 000 mètres déclenche la victoire. Perdre les trois cœurs déclenche la défaite.

Le joueur reste près du bord gauche tandis que le décor et les dangers défilent vers la gauche. Le fond forestier défile en boucle et change progressivement de teinte selon le niveau. L’insecte bat des ailes, les plantes animent leur bouche et les obstacles possèdent une animation de feuilles.

## Commandes

| Commande        | Action                                                       |
| --------------- | ------------------------------------------------------------ |
| Espace maintenu | Monter                                                       |
| Espace relâché  | Descendre sous l’effet de la gravité                         |
| X maintenu      | Tirer en continu vers l’avant                                |
| P               | Ouvrir la pause ou reprendre la partie                       |
| Ctrl + M        | Activer ou désactiver la sourdine générale                   |
| Souris          | Utiliser les boutons et les réglages des menus               |
| F10             | Atteindre directement la fin gagnante pour une démonstration |
| F12             | Afficher ou masquer les données de débogage                  |

**Exemples :** monter pour éviter une tige qui sort du sol ; descendre pour passer sous une tige du plafond ; changer de direction lorsqu’une plante devient rouge pour esquiver sa charge.

## Menus et interface

Le menu principal propose **Jouer**, **Règles du jeu**, **Options**, **Meilleurs scores** et **Quitter**.

Le menu de pause propose **Reprendre**, **Audio**, **Menu principal** et **Quitter**. La partie est suspendue pendant la pause et les commandes du menu restent utilisables.

Les réglages audio permettent d’ajuster indépendamment le volume de la **musique** et des **effets sonores**, ainsi que d’activer la sourdine. Le jeu comprend une musique de fond en boucle, le son du blaster, les impacts, la destruction des plantes et les clics des boutons.

Pendant la partie, le HUD affiche les cœurs, la distance, le niveau et le score. L’écran de fin affiche la victoire ou la défaite, le score et la distance, puis propose **Rejouer**, **Menu principal** et **Quitter**.

## Algorithmes

### 1. Attaque prédictive des plantes carnivores

Les plantes utilisent une machine à états : **approche**, **préparation** et **charge**.

1. La plante avance jusqu’à sa distance de détection.
2. Elle estime une position future de l’insecte à partir de sa position, de sa vitesse et d’une durée d’anticipation.
3. La cible estimée est limitée à la zone de vol.
4. La plante ralentit et devient rouge pour annoncer l’attaque.
5. Elle calcule une direction vers la cible mémorisée, puis charge dans cette direction.

Le principe de prédiction est : `position future estimée = position actuelle + vitesse × temps`.

La cible reste verrouillée pendant la charge. Le joueur peut donc déjouer la prédiction en changeant de direction après l’avertissement.

**Implémentation :** `plante.gd`.

### 2. Génération d’obstacles avec recherche de trajectoires

Avant d’ajouter une tige, le jeu construit un placement candidat puis recherche une trajectoire qui évite les obstacles.

1. Il choisit une hauteur aléatoire et alterne le côté d’apparition entre sol et plafond après chaque création réussie.
2. Il rassemble les obstacles existants et ajoute le candidat à la simulation.
3. À partir de la position et de la vitesse actuelles du joueur, il simule les commandes « voler » et « relâcher », avec la gravité, la force de montée et les limites de vol.
4. Il élimine les trajectoires qui croisent les obstacles, en tenant compte de leur déplacement, de leurs dimensions finales et d’une marge de sécurité.
5. Il regroupe les états similaires et conserve au maximum **120 états** pour limiter le coût du calcul.
6. S’il reste une trajectoire dans cette simulation, le placement est accepté. Sinon, le jeu essaie une autre hauteur, jusqu’à cinq propositions, puis reporte l’apparition si nécessaire.

La simulation avance par pas de **1/30 de seconde**. Il s’agit d’une recherche approchée portant sur les obstacles ; les plantes volantes restent des ennemis à combattre ou à esquiver.

**Implémentation :** `creer_obstacle()` et `passage_possible()` dans `jeu.gd`.

Ces deux comportements sont écrits en GDScript à partir de calculs et de règles propres au projet, sans bibliothèque externe d’intelligence artificielle ou de recherche de chemin.

## Données de débogage

La touche **F12** affiche ou masque :

- le nombre d’images par seconde, ou FPS ;
- la mémoire suivie par Godot en Mio, avec son minimum et son maximum depuis le début de la partie ;
- les formes de collision circulaires et rectangulaires en cyan ;
- une flèche jaune représentant la direction et la vitesse de l’insecte.

L’affichage reste activable pendant la pause. La mémoire affichée correspond aux allocations suivies par Godot, et non à toute la mémoire du processus.

## Sauvegarde des scores

Les **cinq meilleurs scores** sont enregistrés localement à la fin des parties et consultables depuis le menu principal. Ils sont conservés entre deux lancements grâce au fichier `user://meilleurs_scores.cfg`, dans le répertoire de données utilisateur géré par Godot.

**Implémentation :** autoload `ScoresGlobal`, dans `scores_global.gd`.

## Lancer le projet

1. Télécharger ou cloner le dépôt GitHub.
2. Ouvrir **Godot 4.7.2**.
3. Cliquer sur **Importer** et sélectionner le fichier `project.godot` du projet situé sous `src/`.
4. Ouvrir le projet et appuyer sur **F5** pour lancer le menu principal.
5. Cliquer sur **Jouer** pour commencer une partie.

La scène principale est `menu_principal.tscn`.

## Organisation du projet

Le fichier `README.md` se trouve à la racine du dépôt. Le dossier `src/` contient le projet Godot, ses scènes, ses scripts et ses ressources.

| Fichier ou élément                           | Rôle                                                               |
| -------------------------------------------- | ------------------------------------------------------------------ |
| `menu_principal.tscn` et `menu_principal.gd` | Accueil, règles, options et classement                             |
| `jeu.tscn` et `jeu.gd`                       | Progression, apparitions, simulation des passages et fin de partie |
| `insecte.tscn` et `insecte.gd`               | Vol, tirs, dégâts et invincibilité                                 |
| `plante.tscn` et `plante.gd`                 | Plantes carnivores et attaque prédictive                           |
| `projectile.tscn` et `projectile.gd`         | Déplacement des tirs et destruction des plantes                    |
| `obstacle_sol.tscn` et `obstacle_sol.gd`     | Tiges du sol et du plafond, avertissement et croissance            |
| `menu_pause.gd`                              | Pause, reprise et réglages audio pendant la partie                 |
| `vies.gd`                                    | Cœurs et animation de perte de vie                                 |
| `audio_global.gd`                            | Clics, impacts et raccourci de sourdine                            |
| `scores_global.gd`                           | Chargement et sauvegarde du classement                             |
| `debogage.gd`                                | Informations techniques et visualisation F12                       |
| `assets/`                                    | Illustrations, feuilles de sprites, musique et effets sonores      |

## Suivi du projet

Le suivi utilise un Kanban GitHub avec les colonnes **Backlog**, **To do**, **In progress** et **Done**.

- **Backlog** : tâches envisagées.
- **To do** : tâches à réaliser prochainement.
- **In progress** : tâches commencées.
- **Done** : tâches terminées.

## Crédits

- **Musique :** [Iremos Forest Theme Loop — OpenGameArt](https://opengameart.org/content/iremos-forest-theme-loop), sous licence CC0.
- **Son du blaster :** pack [Sci-fi Sounds — Kenney](https://kenney.nl/assets/sci-fi-sounds), sous licence CC0.
- **Clics et impacts :** sons générés par le code GDScript du projet.
- **Illustrations et feuilles de sprites :** générées avec ChatGPT, puis intégrées et animées dans Godot.
- **Accompagnement technique et rédaction :** assistance de ChatGPT pendant le développement.
- **Inspiration du principe de jeu :** Jetpack Joyride.

## Aperçu du jeu

### Menu principal

![Menu principal de Termininsecte](docs/images/menu.png)

### Partie en cours

![L’insecte face aux plantes carnivores et aux obstacles](docs/images/gameplay.png)

### Écran de fin

![Résultat de la partie](docs/images/fin.png)
