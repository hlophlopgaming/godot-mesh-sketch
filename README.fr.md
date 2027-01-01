# MeshSketch

[English](README.md) · [Русский](README.ru.md) · **Français** · [Español](README.es.md)

Créez vos niveaux dans Godot 4.8. Choisissez une forme parmi 13 vignettes, ajustez ses dimensions avec les curseurs et modifiez les sommets, les arêtes et les faces dans la vue 3D.

[**Télécharger le module**](https://github.com/hlophlopgaming/godot-mesh-sketch/releases/download/v1.0.2/MeshSketch-1.0.2.zip) · [Vidéo · 35 s](https://github.com/hlophlopgaming/godot-mesh-sketch/releases/download/v1.0.0/MeshSketch-demo.mp4) · [MIT](LICENSE)

[![Galerie de formes et socle à gradins dans Godot](docs/preview.jpg)](https://github.com/hlophlopgaming/godot-mesh-sketch/releases/download/v1.0.0/MeshSketch-demo.mp4)

1. Décompressez le ZIP à la racine du projet. Activez **MeshSketch** dans **Paramètres du projet → Extensions**. Pour suivre la vidéo, ouvrez `project.godot` puis `demo.tscn` dans le dépôt.
2. Dans une scène dont la racine est un **Node3D**, cliquez sur **MeshSketch → New Shape → Cylinder**, puis sur la grille. Réglez la hauteur **Height** et le nombre de côtés **Sides**.
3. En mode **Face**, sélectionnez la face supérieure. Cliquez sur **Inset**, puis sur **Extrude**. Répétez ces opérations pour ajouter un gradin.
4. Dans **New Shape**, faites glisser `beacon.tscn`, votre scène 3D ou un maillage depuis **FileSystem** vers **Scene / Mesh**. Cliquez pour placer son origine. La scène reste liée au fichier source.
