extends Node2D

var complexities = [
	{
		"code" : "L",
		"name" : "Low",
		"iteration" : 50,
		"seeds" : [1,2,3,4,5,6],
		"swarm_sizes" : [5,15,25]
	},
	{
		"code" : "M",
		"name" : "Medium",
		"iteration" : 50,
		"seeds" : [1,2,3,4,5,6],
		"swarm_sizes" : [5,15,25]
	},
	{
		"code" : "H",
		"name" : "High",
		"iteration" : 100,
		"seeds" : [1,2,3,4],
		"swarm_sizes" : [5,15,25]
	},
]

var is_explored := false
var current_complexity_index := 0
var current_seed_index := 0
var current_swarm_sizes_index := 0

var current_map := ""
var map : Node2D
var swarm : Node2D
var GODOT_RL_PORT = 7001
var repeat_count := -1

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
			swarm.number_of_particles = complexities[current_complexity_index]["swarm_sizes"][current_swarm_sizes_index]
			swarm.write_report = false
			swarm.is_auto_run = false
			swarm.current_map = current_map
			swarm.spawn_particles()

func reset_environment():

	if is_explored:
		current_complexity_index = randi_range(0,2)
		var complexity = complexities[current_complexity_index]
		current_seed_index = randi_range(0,complexity["seeds"].size()-1)
		current_swarm_sizes_index = randi_range(0,complexity["swarm_sizes"].size()-1)
		var seed_number = complexity["seeds"][current_seed_index]
		reload_map(complexity,seed_number)
	else: 
		var complexity = complexities[current_complexity_index]
		var seed_number = complexity["seeds"][current_seed_index]
		if repeat_count in [-1,complexity["iteration"]]:
			reload_map(complexity,seed_number)
			# Update indices for next iteration
			current_seed_index += 1
			if current_seed_index >= complexity["seeds"].size():
				current_seed_index = 0
				current_complexity_index += 1
				if current_complexity_index >= complexities.size():
					current_complexity_index = 0  # Optionally stop here or wrap
					is_explored = true
			print("map : %s %d" % [complexity["code"],seed_number])
			repeat_count = 0
		else:
			repeat_count += 1
			print("iteration : %d" % [repeat_count+1])
			current_swarm_sizes_index += 1
			if current_swarm_sizes_index >= complexity["swarm_sizes"].size():
				current_swarm_sizes_index = 0
			reload_map(complexity,seed_number)


func init_channel():
	TcpChannel.start_server(GODOT_RL_PORT)
	TcpChannel.connect("received_json",Callable(self,"_on_received_json"))

func _on_received_json(data: Dictionary):
	if data.has("reset"):
		reset_environment()
		swarm.spawn_particles()
		TcpChannel.send_json(swarm.get_observation())
	elif data.has("action"):
		var result = swarm.set_action(data)
		TcpChannel.send_json(result)

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	randomize()
	init_channel()


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	TcpChannel.poll()
