extends StaticBody2D

@export var map_size: Vector2 = Vector2(1000, 1000)

func _ready():
	var collision = CollisionPolygon2D.new()
	collision.polygon = [
		Vector2(0, 0),
		Vector2(map_size.x, 0),
		Vector2(map_size.x, map_size.y),
		Vector2(0, map_size.y),
	]
	add_child(collision)
