# MeshSketch

[English](README.md) · [Русский](README.ru.md) · **Français** · [Español](README.es.md)

Créez des niveaux dans Godot 4.8. Ajoutez vos scènes 3D à **Maps** et réglez chaque instance dans l’inspecteur.

[**Télécharger le module**](https://github.com/hlophlopgaming/godot-mesh-sketch/releases/download/v1.2.0/MeshSketch-1.2.0.zip) · [Boutons de scène · MP4](https://github.com/hlophlopgaming/godot-mesh-sketch/releases/download/v1.2.0/MeshSketch-Scene-Buttons.mp4) · [Étages et escaliers · MP4](https://github.com/hlophlopgaming/godot-mesh-sketch/releases/download/v1.2.0/MeshSketch-Stacking.mp4) · [MIT](LICENSE)

Décompressez le ZIP à la racine du projet et activez **MeshSketch** dans **Paramètres du projet → Extensions**. Ouvrez une scène avec une racine **Node3D**. Pour suivre les vidéos, ouvrez [playground.tscn](playground.tscn) dans le projet du dépôt.

## Boutons de scène

Cliquez sur **Maps → + Scene Button**. Choisissez `beacon.tscn`, un nom, l’icône `beacon.svg` et un commentaire au survol. Cliquez sur **Add**, puis sur **Beacon** et sur la plateforme. Modifiez **Lift** dans l’inspecteur. Le crayon permet de modifier ou de supprimer le bouton. Les instances restent liées à la scène. Partagez `mesh_sketch.cfg` avec votre équipe.

[![Boutons de scène](docs/scene-buttons.gif)](https://github.com/hlophlopgaming/godot-mesh-sketch/releases/download/v1.2.0/MeshSketch-Scene-Buttons.mp4)

## Étages et escaliers

Choisissez **Room** et cliquez sur une surface, puis sur la pièce pour ajouter un étage. Maintenez **Maj** pour travailler à l’intérieur. Visez le bord d’un bloc avec **Stairs** ou **Ramp** pour ajuster la hauteur. **Ctrl** utilise le plan de base. **Échap** annule l’action.

[![Étages et escaliers](docs/stacking.gif)](https://github.com/hlophlopgaming/godot-mesh-sketch/releases/download/v1.2.0/MeshSketch-Stacking.mp4)

Dans **MeshSketch → New Shape**, choisissez une des 13 formes. Réglez les dimensions avec les curseurs, modifiez les sommets, les arêtes ou les faces et appliquez un matériau ou une texture. [Vidéo · 35 s](https://github.com/hlophlopgaming/godot-mesh-sketch/releases/download/v1.0.0/MeshSketch-demo.mp4)
