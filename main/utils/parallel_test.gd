extends Node

var open_windows_count = 0

func _ready():
	open_scene_in_window("res://Environment/Test.tscn")
	open_scene_in_window("res://Environment/NMTest.tscn")

func open_scene_in_window(scene_path: String) -> void:
	var scene = load(scene_path).instantiate()
	var viewport = SubViewport.new()
	viewport.size = Vector2(800, 600)
	viewport.add_child(scene)

	var window = Window.new()
	window.title = scene.name
	window.size = Vector2(800, 600)
	window.add_child(viewport)
	window.visible = true

	# Add window to root, not to this Node
	get_tree().root.call_deferred("add_child", window)

	open_windows_count += 1
	window.tree_exiting.connect(_on_window_closed)

func _on_window_closed() -> void:
	open_windows_count -= 1
	if open_windows_count <= 0:
		get_tree().quit()
