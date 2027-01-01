# MeshSketch

**English** · [Русский](README.ru.md) · [Français](README.fr.md) · [Español](README.es.md)

Build a level in the Godot 4.8 editor. Pick from 13 shape thumbnails, adjust dimensions with sliders, then edit vertices, edges and faces in the 3D viewport.

[**Download the plugin**](https://github.com/hlophlopgaming/godot-mesh-sketch/releases/download/v1.1.0/MeshSketch-1.1.0.zip) · [Demo video · 35 s](https://github.com/hlophlopgaming/godot-mesh-sketch/releases/download/v1.0.0/MeshSketch-demo.mp4) · [MIT](LICENSE)

[![Shape gallery and a stepped pedestal in the Godot editor](docs/preview.jpg)](https://github.com/hlophlopgaming/godot-mesh-sketch/releases/download/v1.0.0/MeshSketch-demo.mp4)

1. Extract the ZIP into your project root. Enable **MeshSketch** under **Project Settings → Plugins**. To follow the video, open this repository’s `project.godot` and `demo.tscn`.
2. Open a scene with a **Node3D** root. Click **MeshSketch → New Shape → Cylinder** and click the grid. Adjust **Height** and **Sides**. Click **Inspect** or select the shape in the scene tree to edit its dimensions and shape settings in Godot’s Inspector.
3. In **Face** mode, select the top face and click **Inset**, then **Extrude**. Repeat to add another step.
4. In **Object** mode, click **Place Scene**, choose a 3D scene such as `beacon.tscn` and click in the viewport. Edit the instance’s own exported properties in the Inspector. The scene stays linked to its source. You can also drag a scene or mesh onto **New Shape → Scene / Mesh**.
