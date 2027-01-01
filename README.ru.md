# MeshSketch

[English](README.md) · **Русский** · [Français](README.fr.md) · [Español](README.es.md)

Создавайте уровни прямо в редакторе Godot 4.8. Выберите одну из 13 фигур по миниатюре, настройте размеры ползунками и редактируйте вершины, рёбра и грани в окне 3D.

[**Скачать плагин**](https://github.com/hlophlopgaming/godot-mesh-sketch/releases/download/v1.0.0/MeshSketch-1.0.0.zip) · [Видео · 35 s](https://github.com/hlophlopgaming/godot-mesh-sketch/releases/download/v1.0.0/MeshSketch-demo.mp4) · [MIT](LICENSE)

[![Галерея фигур и ступенчатый постамент в Godot](docs/preview.jpg)](https://github.com/hlophlopgaming/godot-mesh-sketch/releases/download/v1.0.0/MeshSketch-demo.mp4)

1. Распакуйте ZIP в корень проекта. Включите **MeshSketch** в **Настройки проекта → Плагины**. Чтобы повторить пример из видео, откройте `project.godot` и `demo.tscn` из репозитория.
2. В сцене с корневым узлом **Node3D** нажмите **MeshSketch → New Shape → Cylinder** и щёлкните по сетке. Настройте высоту **Height** и число сторон **Sides**.
3. В режиме **Face** выберите верхнюю грань. Нажмите **Inset**, затем **Extrude**. Повторите для следующей ступени.
4. В **New Shape** перетащите `beacon.tscn`, свою 3D-сцену или меш из **FileSystem** в поле **Scene / Mesh**. Щёлкните в месте, где должно оказаться начало координат объекта. Сцена сохранит связь с исходным файлом.
