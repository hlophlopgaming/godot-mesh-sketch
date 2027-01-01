@tool
extends RefCounted

const CUBE = "M3 7L13 2L23 7V19L13 24L3 19ZM3 7L13 12L23 7M13 12V24"
const TOP = "M3 7L13 2L23 7L13 12Z"
const FRONT = "M3 7L13 12V24L3 19Z"
const ICONS = {
	"Object": [CUBE, CUBE],
	"Vertex": [CUBE, "M3 4v6M13 9v6M23 4v6M13 20v5"],
	"Edge": [CUBE, "M3 7L13 12L23 7M13 12V23"],
	"Face": [CUBE, TOP],
	"New Shape": [CUBE, "M18 17H26M22 13V21"],
	"Poly Shape": ["M2 12L8 5L18 10L24 7V18L15 23L2 19ZM2 12L15 16L24 7M15 16V23", "M2 12L8 5L18 10L24 7"],
	"Convert CSG": [CUBE, "M3 19L13 12L23 19M13 2V12"],
	"Grow": ["M4 4H22V22H4ZM4 13H22M13 4V22", "M4 4H13V13H4ZM13 13H22V22H13Z"],
	"Shrink": ["M3 3H23V23H3ZM3 13H23M13 3V23", "M8 8H18V18H8Z"],
	"Loop": [CUBE, "M8 5V21L18 16V4"],
	"Ring": [CUBE, "M3 13L13 18L23 13M3 7L13 12L23 7"],
	"Invert": [CUBE, FRONT],
	"All": [CUBE, TOP + FRONT],
	"Clear": ["M3 3H23V23H3Z", "M7 7L19 19M19 7L7 19"],
	"Extrude":
	[
		"M3 12L13 7L23 12V19L13 24L3 19ZM3 12L13 17L23 12M13 17V24",
		"M6 10V5L13 2L20 5V10L13 14ZM6 5L13 9L20 5M13 9V14"
	],
	"Inset": ["M3 4H23V22H3ZM3 4L23 22M3 22L23 4", "M8 8H18V18H8Z"],
	"Delete": [CUBE, "M4 6L22 22M4 22L22 6"],
	"Split": [CUBE, "M8 5L18 10V21M3 13L13 18L23 13"],
	"Triangulate": [CUBE, "M3 7L23 7L13 24L3 7"],
	"Flip": [CUBE, "M8 15V3M4 7L8 3L12 7M19 11V23M15 19L19 23L23 19"],
	"Merge": [CUBE, "M3 7L13 12L13 24L3 19Z"],
	"Weld": ["M3 6L13 13L22 6M3 20L13 13L22 20", "M10 10H16V16H10Z"],
	"Connect": ["M3 5H23V21H3Z", "M3 5L23 21M3 3V7M23 19V23"],
	"Bridge": ["M2 5H8V22H2ZM18 2H24V19H18Z", "M8 9L18 6V14L8 17Z"],
	"Fill": ["M2 3H24V23H2ZM2 3L24 23M2 23L24 3", "M7 8H19V18H7Z"],
	"Mirror": ["M2 20L9 6V20ZM24 20L17 6V20Z", "M13 2V24"],
	"Center Pivot": [CUBE, "M6 14H20M13 7V21"],
	"Move": [CUBE, "M4 14H22L18 10M22 14L18 18"],
	"Rotate": ["M4 15A9 9 0 1 0 7 6", "M6 2L6 9H13"],
	"Scale": ["M3 11H15V23H3ZM3 3H23V23", "M11 15L22 4M15 4H22V11"],
	"Paint": ["M2 19L9 12L14 17L7 24H2ZM9 12L19 2L24 7L14 17", "M2 19L9 12L14 17L7 24H2Z"],
	"UV Editor": ["M3 3H23V23H3ZM3 13H23M13 3V23", "M6 19L10 6L21 9L17 20Z"],
	"Smooth": ["M3 17Q13 -7 23 17L13 24Z", "M3 17Q13 3 23 17"],
	"Hard": ["M3 17L13 3L23 17L13 24Z", "M3 17L13 3L23 17"],
	"Export OBJ": ["M4 13V22H22V13", "M13 18V3M7 9L13 3L19 9"],
	"Duplicate": ["M3 8H17V22H3Z", "M9 3H23V17H9Z"],
	"Detach": [CUBE, "M13 3L23 3V12H13Z"],
	"Bevel": ["M3 9L12 4L23 9V19L13 24L3 19Z", "M3 9L13 14L23 9V13L13 18L3 13Z"],
	"Collapse": ["M3 4H23V22H3Z", "M3 4L13 13L23 4M3 22L13 13L23 22"],
	"Match Color": [CUBE, TOP + FRONT],
	"Cut Loop": [CUBE, "M3 13L13 18L23 13L13 8Z"]
}


static func icon(title, color = "#ff9d32"):
	var paths = ICONS[title]
	var svg = (
		'<svg xmlns="http://www.w3.org/2000/svg" width="28" height="28" viewBox="-1 -1 28 28"><g stroke-linejoin="round"><path d="%s" fill="#454952" stroke="#e3e6eb" stroke-width="1.45"/><path d="%s" fill="%s" fill-opacity="0.78" stroke="%s" stroke-width="2.4"/></g></svg>'
		% [paths[0], paths[1], color, color]
	)
	var img = Image.new()
	img.load_svg_from_string(svg, 0.78 * EditorInterface.get_editor_scale())
	return ImageTexture.create_from_image(img)


static func button(title, accent, tip, callback):
	var b = Button.new()
	b.icon = icon(title, accent)
	b.tooltip_text = title + "\n" + tip
	b.accessibility_name = title
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.custom_minimum_size = Vector2(32, 30) * EditorInterface.get_editor_scale()
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(callback)
	style_button(b, accent)
	return b


static func style_button(b, accent):
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var style = StyleBoxFlat.new()
		style.bg_color = (
			Color("404044") if state in ["normal", "disabled"] else Color("58595e") if state == "hover" else Color("345f89")
		)
		style.set_corner_radius_all(2)
		style.set_content_margin_all(2)
		style.border_width_top = 2
		style.border_color = Color(accent).darkened(0.24)
		b.add_theme_stylebox_override(state, style)


static func slider_for(box: SpinBox, title: String, accent: Color) -> HSlider:
	var slider = HSlider.new()
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.custom_minimum_size.x = 40 * EditorInterface.get_editor_scale()
	slider.scrollable = false
	slider.accessibility_name = title
	slider.tooltip_text = title
	var fill = StyleBoxFlat.new()
	fill.bg_color = accent
	fill.set_corner_radius_all(2)
	fill.content_margin_top = 2
	fill.content_margin_bottom = 2
	slider.add_theme_stylebox_override("grabber_area", fill)
	slider.add_theme_stylebox_override("grabber_area_highlight", fill)
	box.share(slider)
	return slider


static func add_map_slider(box: SpinBox):
	var slider = slider_for(box, box.prefix, Color("64ead6"))
	box.get_parent().add_child(slider)
	box.visibility_changed.connect(func(): slider.visible = box.visible)
	slider.visible = box.visible
