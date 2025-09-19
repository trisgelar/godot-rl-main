extends Node2D

var complexities = [
	{
		"code" : "L",
		"name" : "Low",
		"iteration" : 50,
		"seeds" : [7,8,9,10]
	},
	{
		"code" : "M",
		"name" : "Medium",
		"iteration" : 50,
		"seeds" : [7,8,9,10]
	},
	{
		"code" : "H",
		"name" : "High",
		"iteration" : 50,
		"seeds" : [5,6]
	},
]

var current_complexity_index := 0
var current_seed_index := 0
var current_swarm_sizes_index = 0
var model_name = "1f"
var current_map := ""
var swarm_sizes = [5,15,25]
var map : Node2D
var swarm : Node2D
var GODOT_RL_PORT = 7001
var repeat_count := -1
var is_finished := false

func reload_map(complexity, seed_number):
	# Clean up old map if it exists
	if swarm and swarm.is_inside_tree():
		swarm.queue_free()
		swarm = null
	if map and map.is_inside_tree():
		map.queue_free()
		map = null  # Reset reference
	current_map = complexity["code"] + "_" + str(seed_number)
	var map_target =  current_map + ".tscn"
	var map_folder = complexity["name"]
	var map_scene = load("res://map/%s/%s" % [map_folder, map_target])
	if map_scene is PackedScene:
		map = map_scene.instantiate()
		add_child(map)
		if map.swarm:
			swarm = map.swarm
			swarm.write_report = true
			swarm.is_auto_run = false
			swarm.current_map = current_map
			swarm.model_name = model_name
			swarm.number_of_particles = swarm_sizes[current_swarm_sizes_index]
			swarm.spawn_particles()

func reset_environment():
	if is_finished and repeat_count == 50:
		get_tree().quit()
	else:
		if repeat_count in [-1, 51]:
			var complexity = complexities[current_complexity_index]
			var seed_number = complexity["seeds"][current_seed_index]
			reload_map(complexity,seed_number)
			# Update indices for next iteration
			current_seed_index += 1
			if current_seed_index >= complexity["seeds"].size():
				current_seed_index = 0
				current_complexity_index += 1
			if current_complexity_index >= complexities.size():
				current_complexity_index = 0  # Optionally stop here or wrap
				current_swarm_sizes_index += 1
			if current_swarm_sizes_index >= swarm_sizes.size():
				current_swarm_sizes_index = 0
				is_finished = true
			print("map : %s %d" % [complexity["code"],seed_number])
			repeat_count = 0
		else:
			repeat_count += 1
			print("iteration : %d" % [repeat_count+1])

func init_channel():
	TcpChannel.start_server(GODOT_RL_PORT)
	TcpChannel.connect("received_json", Callable(self, "_on_received_json"))

func _on_received_json(data: Dictionary):
	if data.has("reset"):
		reset_environment()
		TcpChannel.send_json(swarm.get_observation())
		swarm.spawn_particles()
	elif data.has("action"):
		var result = swarm.set_action(data)
		TcpChannel.send_json(result)

func _ready() -> void:
	print("model used : %s" % [model_name])
	randomize()
	init_channel()
	#swarm_sizes = [25]
#	complexities = [{
#		"code" : "L",
#		"name" : "Low",
#		"iteration" : 50,
#		"seeds" : [10]
#	}]
#	complexities = [{
#		"code" : "M",
#		"name" : "Medium",
#		"iteration" : 50,
#		"seeds" : [7]
#	}]
#	complexities =	[{
#		"code" : "H",
#		"name" : "High",
#		"iteration" : 50,
#		"seeds" : [6]
#	}]
	complexities = [
		{
		"code" : "M",
		"name" : "Medium",
		"iteration" : 50,
		"seeds" : [10]
		}
	]
	swarm_sizes = [15]


func _process(delta: float) -> void:
	TcpChannel.poll()
