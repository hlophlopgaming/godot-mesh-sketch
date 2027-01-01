# MeshSketch

[English](README.md) · [Русский](README.ru.md) · [Français](README.fr.md) · **Español**

Crea niveles en Godot 4.8. Añade tus escenas 3D a **Maps** y configura cada instancia en el inspector.

[**Descargar el complemento**](https://github.com/hlophlopgaming/godot-mesh-sketch/releases/download/v1.2.0/MeshSketch-1.2.0.zip) · [Botones de escena · MP4](https://github.com/hlophlopgaming/godot-mesh-sketch/releases/download/v1.2.0/MeshSketch-Scene-Buttons.mp4) · [Plantas y escaleras · MP4](https://github.com/hlophlopgaming/godot-mesh-sketch/releases/download/v1.2.0/MeshSketch-Stacking.mp4) · [MIT](LICENSE)

Descomprime el ZIP en la raíz del proyecto. Activa **MeshSketch** en **Ajustes del proyecto → Complementos**. Abre una escena con raíz **Node3D**. Para seguir los vídeos, abre [playground.tscn](playground.tscn) en el proyecto del repositorio.

## Botones de escena

Pulsa **Maps → + Scene Button**. Elige `beacon.tscn`, un nombre, el icono `beacon.svg` y un comentario que aparecerá al pasar el cursor. Pulsa **Add**, luego **Beacon** y haz clic en la plataforma. Cambia **Lift** en el inspector. El lápiz permite editar o quitar el botón. Las instancias siguen vinculadas a la escena. Comparte `mesh_sketch.cfg` con tu equipo.

[![Botones de escena](docs/scene-buttons.gif)](https://github.com/hlophlopgaming/godot-mesh-sketch/releases/download/v1.2.0/MeshSketch-Scene-Buttons.mp4)

## Plantas y escaleras

Elige **Room** y haz clic en una superficie. Haz clic en la habitación para añadir otra planta. Mantén **Mayús** para trabajar dentro. Apunta al borde de un bloque con **Stairs** o **Ramp** para ajustar la altura. **Ctrl** usa el plano base. **Esc** cancela la acción.

[![Plantas y escaleras](docs/stacking.gif)](https://github.com/hlophlopgaming/godot-mesh-sketch/releases/download/v1.2.0/MeshSketch-Stacking.mp4)

En **MeshSketch → New Shape**, elige una de las 13 formas. Ajusta las dimensiones con los deslizadores, edita vértices, aristas o caras y aplica un material o una textura. [Vídeo · 35 s](https://github.com/hlophlopgaming/godot-mesh-sketch/releases/download/v1.0.0/MeshSketch-demo.mp4)
