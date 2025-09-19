extends Node2D

@export var size: float = 20.0  # Size of the square
@export var color: Color = Color.BLUE  # Color of the square

func _ready():
	queue_redraw()

func _draw():
	var half_size = size / 2
	draw_rect(Rect2(Vector2(-half_size, -half_size), Vector2(size, size)), color)
