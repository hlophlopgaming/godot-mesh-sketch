# MeshSketch

[English](README.md) · [Русский](README.ru.md) · **Français** · [Español](README.es.md)

Créez vos niveaux dans Godot 4.8. Choisissez une forme parmi 13 vignettes, ajustez ses dimensions avec les curseurs et modifiez les sommets, les arêtes et les faces dans la vue 3D.

[**Télécharger le module**](https://github.com/hlophlopgaming/godot-mesh-sketch/releases/download/v1.1.0/MeshSketch-1.1.0.zip) · [Vidéo · 35 s](https://github.com/hlophlopgaming/godot-mesh-sketch/releases/download/v1.0.0/MeshSketch-demo.mp4) · [MIT](LICENSE)

[![Galerie de formes et socle à gradins dans Godot](docs/preview.jpg)](https://github.com/hlophlopgaming/godot-mesh-sketch/releases/download/v1.0.0/MeshSketch-demo.mp4)

1. Décompressez le ZIP à la racine du projet. Activez **MeshSketch** dans **Paramètres du projet → Extensions**. Pour suivre la vidéo, ouvrez `project.godot` puis `demo.tscn` dans le dépôt.
2. Dans une scène dont la racine est un **Node3D**, cliquez sur **MeshSketch → New Shape → Cylinder**, puis sur la grille. Réglez la hauteur **Height** et le nombre de côtés **Sides**. Cliquez sur **Inspect** ou sélectionnez la forme dans l’arbre de la scène pour modifier ses dimensions et ses paramètres dans l’inspecteur de Godot.
3. En mode **Face**, sélectionnez la face supérieure. Cliquez sur **Inset**, puis sur **Extrude**. Répétez ces opérations pour ajouter un gradin.
4. En mode **Object**, cliquez sur **Place Scene**, choisissez une scène 3D comme `beacon.tscn`, puis cliquez dans la vue 3D. Modifiez les propriétés exportées de l’instance dans l’inspecteur. La scène reste liée à son fichier source. Vous pouvez aussi déposer une scène ou un maillage dans **New Shape → Scene / Mesh**.
