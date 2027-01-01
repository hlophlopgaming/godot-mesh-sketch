@tool
extends Node3D

@export_range(0.0, 2.0, 0.05, "suffix:m") var lift := 0.0:
	set(value):
		lift = value
		if is_node_ready():
			_update_height()


func _ready() -> void:
	_update_height()


func _update_height() -> void:
	$Crown.position.y = 0.96 + lift
	$Tip.position.y = 0.46 + lift
