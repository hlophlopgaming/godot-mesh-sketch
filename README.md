# MeshSketch

**English** · [Русский](README.ru.md) · [Français](README.fr.md) · [Español](README.es.md)

Model meshes and build rooms in Godot 4.8. Add your own 3D scenes to **Maps** and edit each instance in the Inspector.

[**Download the plugin**](https://github.com/hlophlopgaming/godot-mesh-sketch/releases/download/v1.2.0/MeshSketch-1.2.0.zip) · [Scene buttons · MP4](https://github.com/hlophlopgaming/godot-mesh-sketch/releases/download/v1.2.0/MeshSketch-Scene-Buttons.mp4) · [Stacking rooms · MP4](https://github.com/hlophlopgaming/godot-mesh-sketch/releases/download/v1.2.0/MeshSketch-Stacking.mp4) · [MIT](LICENSE)

Extract the ZIP into your project root. Enable **MeshSketch** under **Project Settings → Plugins**. Open a scene with a **Node3D** root. To follow the clips, open [playground.tscn](playground.tscn) in the repository project.

## Scene buttons

Choose **Maps → + Scene Button**. Load `beacon.tscn`, name the button, pick `beacon.svg` and add a hover comment. Press **Add**, then **Beacon** and click the platform. Try **Lift** in the Inspector. The pencil edits or removes the button. Placed instances stay linked. Share `mesh_sketch.cfg` with your team.

[![Scene buttons](docs/scene-buttons.gif)](https://github.com/hlophlopgaming/godot-mesh-sketch/releases/download/v1.2.0/MeshSketch-Scene-Buttons.mp4)

## Stacking rooms

Choose **Room**, click a surface, then click the room to stack another floor. Hold **Shift** to work inside. Aim **Stairs** or **Ramp** at a block edge to fit the height. **Ctrl** uses the base plane. **Esc** cancels.

[![Stacking rooms](docs/stacking.gif)](https://github.com/hlophlopgaming/godot-mesh-sketch/releases/download/v1.2.0/MeshSketch-Stacking.mp4)

In **MeshSketch → New Shape**, pick one of 13 thumbnails. Adjust the sliders, edit vertices, edges or faces, then apply a material or texture. [Demo video · 35 s](https://github.com/hlophlopgaming/godot-mesh-sketch/releases/download/v1.0.0/MeshSketch-demo.mp4)
