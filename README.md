# MeshSketch

**English** · [Русский](README.ru.md) · [Français](README.fr.md) · [Español](README.es.md)

Build a level in the Godot 4.8 editor. Pick from 13 shape thumbnails, adjust dimensions with sliders, then edit vertices, edges and faces in the 3D viewport.

[**Download the plugin**](https://github.com/hlophlopgaming/godot-mesh-sketch/releases/download/v1.0.0/MeshSketch-1.0.0.zip) · [Demo video · 35 s](https://github.com/hlophlopgaming/godot-mesh-sketch/releases/download/v1.0.0/MeshSketch-demo.mp4) · [MIT](LICENSE)

[![Shape gallery and a stepped pedestal in the Godot editor](docs/preview.jpg)](https://github.com/hlophlopgaming/godot-mesh-sketch/releases/download/v1.0.0/MeshSketch-demo.mp4)

1. Extract the ZIP into your project root. Enable **MeshSketch** under **Project Settings → Plugins**. To follow the video, open this repository’s `project.godot` and `demo.tscn`.
2. Open a scene with a **Node3D** root. Click **MeshSketch → New Shape → Cylinder** and click the grid. Adjust **Height** and **Sides**.
3. In **Face** mode, select the top face and click **Inset**, then **Extrude**. Repeat to add another step.
4. In **New Shape**, drag `beacon.tscn` or your own 3D scene or mesh from **FileSystem** onto **Scene / Mesh**. Click to place its origin. Instanced scenes stay linked to their source.
