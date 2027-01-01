# MeshSketch

[English](README.md) · **Русский** · [Français](README.fr.md) · [Español](README.es.md)

Собирайте уровни в Godot 4.8. Добавляйте свои 3D-сцены в **Maps** и настраивайте каждый экземпляр в инспекторе.

[**Скачать плагин**](https://github.com/hlophlopgaming/godot-mesh-sketch/releases/download/v1.2.0/MeshSketch-1.2.0.zip) · [Свои кнопки · MP4](https://github.com/hlophlopgaming/godot-mesh-sketch/releases/download/v1.2.0/MeshSketch-Scene-Buttons.mp4) · [Этажи и лестницы · MP4](https://github.com/hlophlopgaming/godot-mesh-sketch/releases/download/v1.2.0/MeshSketch-Stacking.mp4) · [MIT](LICENSE)

Распакуйте ZIP в корень проекта и включите **MeshSketch** в **Настройки проекта → Плагины**. Откройте сцену с корнем **Node3D**. Для повтора видео откройте [playground.tscn](playground.tscn) в проекте из репозитория.

## Свои кнопки

Нажмите **Maps → + Scene Button**. Выберите `beacon.tscn`, задайте название, иконку `beacon.svg` и комментарий при наведении. Нажмите **Add**, затем **Beacon** и щёлкните по платформе. Измените **Lift** в инспекторе. Карандаш позволяет изменить или убрать кнопку. Размещённые экземпляры сохраняют связь со сценой. Кнопки проекта хранятся в `mesh_sketch.cfg`.

[![Свои кнопки](docs/scene-buttons.gif)](https://github.com/hlophlopgaming/godot-mesh-sketch/releases/download/v1.2.0/MeshSketch-Scene-Buttons.mp4)

## Этажи и лестницы

Выберите **Room** и щёлкните по поверхности. Щёлкните по комнате для второго этажа. Удерживайте **Shift** для работы внутри. Наведите **Stairs** или **Ramp** на край блока для подгонки высоты. **Ctrl** выбирает плоскость основания. **Esc** отменяет действие.

[![Этажи и лестницы](docs/stacking.gif)](https://github.com/hlophlopgaming/godot-mesh-sketch/releases/download/v1.2.0/MeshSketch-Stacking.mp4)

В **MeshSketch → New Shape** выберите одну из 13 фигур. Настройте размеры ползунками, отредактируйте вершины, рёбра или грани и назначьте материал или текстуру. [Видео · 35 s](https://github.com/hlophlopgaming/godot-mesh-sketch/releases/download/v1.0.0/MeshSketch-demo.mp4)
