extends Node2D


var model_name = "1f"
var map : Node2D
var swarm : Node2D
var GODOT_RL_PORT = 7001
@export var swarm_sizes := 25
func reload_map():
	# Clean up old map if it exists
	if swarm and swarm.is_inside_tree():
		swarm.queue_free()
		swarm = null
	if map and map.is_inside_tree():
		map.queue_free()
		map = null  # Reset reference
	var temp_map = "res://map/Medium/M_6.tscn"
	var obstacle_placer = "res://map/Medium/M_6.tscn"
	var map_scene = load(temp_map)
	if map_scene is PackedScene:
		map = map_scene.instantiate()
		add_child(map)
		if map.swarm:
			swarm = map.swarm
			swarm.write_report = false
			swarm.is_auto_run = true
			swarm.current_map = "obstacle_placer"
			swarm.use_model = false
			swarm.number_of_particles = swarm_sizes
			swarm.spawn_particles()

func reset_environment():
	reload_map()
	

func _ready() -> void:
	print("model used : %s" % [model_name])
	randomize()
	reload_map()

func _process(delta: float) -> void:
	if swarm and swarm.number_of_particles != swarm_sizes:
		reload_map()
