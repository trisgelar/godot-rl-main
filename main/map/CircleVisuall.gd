extends Node2D

@export var radius: float = 20.0
@export var color: Color = Color.DEEP_SKY_BLUE

func _ready():
	queue_redraw()

func _draw():
	draw_circle(Vector2.ZERO, radius, color)
