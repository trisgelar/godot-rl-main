extends Node2D

func _ready():
	queue_redraw()

func _draw():
	draw_circle(Vector2.ZERO, 5, Color.RED)
	draw_arc(Vector2.ZERO, 200, 0, 2 * PI, 64, Color.RED, 2.0)
