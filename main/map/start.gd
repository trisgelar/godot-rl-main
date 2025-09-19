extends Node2D
func get_center() -> Vector2:
	return global_position

func _ready():
	queue_redraw()

func _draw():
	draw_circle(Vector2.ZERO, 5, Color.GREEN)
	draw_arc(Vector2.ZERO, 50, 0, 2 * PI, 64, Color.GREEN, 2.0)
