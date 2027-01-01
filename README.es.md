# MeshSketch

[English](README.md) · [Русский](README.ru.md) · [Français](README.fr.md) · **Español**

Crea niveles en el editor de Godot 4.8. Elige una de las 13 formas por su miniatura, ajusta las dimensiones con los deslizadores y edita vértices, aristas y caras en la vista 3D.

[**Descargar el complemento**](https://github.com/hlophlopgaming/godot-mesh-sketch/releases/download/v1.0.2/MeshSketch-1.0.2.zip) · [Vídeo · 35 s](https://github.com/hlophlopgaming/godot-mesh-sketch/releases/download/v1.0.0/MeshSketch-demo.mp4) · [MIT](LICENSE)

[![Galería de formas y pedestal escalonado en Godot](docs/preview.jpg)](https://github.com/hlophlopgaming/godot-mesh-sketch/releases/download/v1.0.0/MeshSketch-demo.mp4)

1. Descomprime el ZIP en la raíz del proyecto. Activa **MeshSketch** en **Ajustes del proyecto → Complementos**. Para seguir el vídeo, abre `project.godot` y luego `demo.tscn` desde el repositorio.
2. En una escena con un nodo raíz **Node3D**, pulsa **MeshSketch → New Shape → Cylinder** y haz clic en la cuadrícula. Ajusta la altura **Height** y el número de lados **Sides**.
3. En el modo **Face**, selecciona la cara superior. Pulsa **Inset** y luego **Extrude**. Repite la operación para añadir otro escalón.
4. En **New Shape**, arrastra `beacon.tscn`, tu escena 3D o una malla desde **FileSystem** hasta **Scene / Mesh**. Haz clic para colocar el origen del objeto. La escena mantiene el vínculo con el archivo original.
