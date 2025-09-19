extends Camera2D

func _ready():
	var map_size = Vector2(1000, 1000)
	var screen_size = get_viewport_rect().size

	var zoom_factor = map_size / screen_size
	var final_zoom = max(zoom_factor.x, zoom_factor.y)
	zoom = Vector2(final_zoom, final_zoom)

func _unhandled_input(event):
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_WHEEL_UP:
		zoom *= 0.9
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		zoom *= 1.1
