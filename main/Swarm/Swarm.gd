extends Node2D
@export var number_of_particles := 3
@export var target  := Vector2(500, 250)
@export var max_iteration := 50
@export var write_report := false
@export var is_auto_run := true
@export var use_model := true
@export var time_limit := 15.0
var model_name := ""
var current_map := ""
var inertia_weight : float = 1.1
var coefficient_cognitive : float = 1
var coefficient_social : float = 1

var is_done : bool
var is_truncated : bool
var is_terminated : bool
var evaluator = preload("res://evaluator/var_evaluator.gd")
var mouse_disabled := true
var particle_array = []
var best_in_swarm_fitness := 10000
var best_in_swarm
var iter_no_improve := 0.0

var start_node : Node2D
var end_node : Node2D
var position_min_particle = Vector2(500,600)
var position_max_particle = Vector2(600,600)

# research variables
var final_objective_val = 0
var diversity_val : float
var mean_velocity : float
var finish_ratio : float
var diversity_values : Array[float] = []
var start_time : float
var is_convergen : bool
var data_json = []

var frameLabel : Label
var diversityLabel : Label
var timeLabel : Label
var iWLabel : Label
var cCLabel : Label
var cSLabel : Label
var mVLabel : Label
var fRLabel : Label

var reward = 0
func get_time_now():
	return Time.get_ticks_msec() / 1000.0

func is_labels_exist():
	return frameLabel and diversityLabel and timeLabel

func init_util_nodes():
	var parent = get_parent().get_parent()
	frameLabel =  parent.find_child("LabelFPS")
	diversityLabel =  parent.find_child("LabelDV")
	timeLabel =  parent.find_child("LabelTime")
	iWLabel =  parent.find_child("LabelParamIW")
	cCLabel =  parent.find_child("LabelParamCC")
	cSLabel =  parent.find_child("LabelParamCS")
	mVLabel =  parent.find_child("LabelParamMV")
	fRLabel =  parent.find_child("LabelParamFR")
	var reset_swarm_button = parent.find_child("ResetSwarm")
	if reset_swarm_button and reset_swarm_button is Button:
		reset_swarm_button.connect("pressed",Callable(self,"spawn_particles"))
	else:
		print("ResetSwarm button not found.")
	start_node = parent.find_child("start")
	end_node = parent.find_child("end")
	if end_node:
		#print("target detected")
		target = end_node.global_position 
	else:
		#print("target not detected")
		target = Vector2(500,600)

func generate_observation_values():
	return [
		clamp(diversity_val / 32 if 32 else 0.0, 0.0, 1.0),
		clamp(iter_no_improve / 50 , 0.0, 1.0),
		clamp(mean_velocity / 300, 0.0, 1.0),
		clamp(finish_ratio / 100 if finish_ratio else 0.0, 0.0, 1.0)
	]
func get_observation():
	return {
		"obs" : generate_observation_values(),
		"info" : {
				"convergen_speed": (get_time_now() - start_time) if is_convergen else 15.0,
				"diversity_values_mean": get_mean(diversity_values),
				"final_objective_val": best_in_swarm_fitness,
				"map" : current_map
		}
	}
func set_action(data : Dictionary):
	inertia_weight = data["action"][0]
	coefficient_cognitive = data["action"][1]
	coefficient_social = data["action"][2]
	var json_result = {
			"obs" : generate_observation_values(),
			"reward" : reward + ( 100000.0 / (get_time_now() - start_time) if is_convergen else 0.0 ),
			"done" : is_terminated or is_truncated,
			"info" : {
				"convergen_speed": (get_time_now() - start_time) if is_convergen else 16.0,
				"diversity_values_mean": get_mean(diversity_values),
				"final_objective_val": best_in_swarm_fitness,
				"map" : current_map
		}
	}
	reward = 0
	return json_result

func _ready():
	init_util_nodes()
	if number_of_particles <= 0:
		number_of_particles = 1
	spawn_particles()

func get_mean(numbers: Array[float]) -> float:
	if numbers.is_empty():
		return 0.0  # Avoid division by zero
	var sum = 0.0
	for number in numbers:
		sum += number
	return sum / numbers.size()

func generate_report_json():
	var particles_finished_time = []
	var diversity_val_mean = get_mean(diversity_values)
	for particle in particle_array:
		if particle.finished_time:
			particles_finished_time.append(particle.finished_time)
		else:
			particles_finished_time.append(15.0)
	var end_time = particles_finished_time.max()
	if is_truncated or is_terminated:
		var json = {
			"convergen_speed": end_time,
			"is_convergen" : is_convergen,
			"diversity_values_mean": get_mean(diversity_values),
			"final_objective_val": best_in_swarm_fitness,
			"particles_finished_time" : particles_finished_time
		}
		data_json.append(json)
		print("Convergence Speed:", json["convergen_speed"])
		print("Diversity Value Mean:", json["diversity_values_mean"])
		print("Final Objective Value:", json["final_objective_val"])
	if data_json.size() == max_iteration:
		evaluator.save_data_to_json( 
			str(number_of_particles) 
			+ "/" + ("model_" + model_name if use_model else "no-model") 
			+ "/" + current_map,data_json
			)
		data_json = []

func reset_states():
	# Clear old particles
	diversity_values = []
	start_time = get_time_now()
	is_convergen = false
	is_done = false
	is_truncated = false
	is_terminated = false
	iter_no_improve = 0
	reward = 0
	mean_velocity = 0
	finish_ratio = 0
	best_in_swarm_fitness = 10000
	best_in_swarm = Vector2.ZERO
	for particle in particle_array:
		if is_instance_valid(particle):
			particle.queue_free()
	particle_array.clear()

func spawn_particles() -> void:
	if write_report:
		generate_report_json()
	reset_states()
	var sum_x = 0
	var sum_y = 0
	# Spawn new particles
	for i in range(number_of_particles):
		var scene = load("res://Swarm/Particle.tscn")
		var particle = scene.instantiate()
		particle.name = "particle_%d" % i
		particle.position_max = Vector2(600, 600)
		particle.position_min = Vector2(550, 600)
		particle.velocity_max = Vector2(200, 200)
		particle.update_target(target)
		if start_node:
			#print("start node detected")
			# Place near the start node with a small random offset
			var offset := Vector2(randf_range(0, 3), randf_range(0, 3))
			particle.global_position = start_node.global_position + offset
		else:
			print("start node not detected")
			# Fall back to random position between position_min and position_max
			var new_x = position_min_particle.x + randf() * (position_max_particle.x - position_min_particle.x)
			var new_y = position_min_particle.y + randf() * (position_max_particle.y - position_min_particle.y)
			particle.global_position = Vector2(new_x,new_y)
		sum_x += particle.position.x
		sum_y += particle.position.y
		add_child(particle)
		particle_array.append(particle)
	var mean_x = sum_x / number_of_particles
	var mean_y = sum_y / number_of_particles
	var sum_total = 0
	for particle in particle_array:
		sum_total += sqrt(abs(particle.position.x - mean_x) + abs(particle.position.y - mean_y))
	diversity_val = sum_total / number_of_particles


# Main Loooooop
func _process(_delta):
	is_terminated =  (get_time_now() - start_time) > time_limit
	is_truncated = is_convergen
	if  is_auto_run and (is_truncated or is_terminated or number_of_particles != particle_array.size()):
		spawn_particles()
	var position_particles :Array[Vector2] = []
	var is_convergen_local = true
	var sum_x = 0
	var sum_y = 0
	for i in range(0, number_of_particles):
		var particle = particle_array[i]
		sum_x += particle.position.x
		sum_y += particle.position.y
	var mean_x = sum_x / number_of_particles
	var mean_y = sum_y / number_of_particles
	var sum_total = 0
	var sum_velocity = 0
	var total_particle_finished = 0.0
	for i in range(0, number_of_particles):
		var particle = particle_array[i]
		var is_particle_finished = particle.is_within_radius()
		sum_velocity += particle.velocity.length() if !is_particle_finished else 0
		sum_total += sqrt(abs(particle.position.x - mean_x) + abs(particle.position.y - mean_y))
		position_particles.append(particle.global_position)
		var new_fitness = particle.evaluate_position()
		if best_in_swarm_fitness > new_fitness:
			best_in_swarm_fitness = new_fitness
			best_in_swarm = particle.position
			iter_no_improve = 0
			reward += 10
		else:
			iter_no_improve += 1
			reward += -5
		if particle.particle_best_fitness > new_fitness:
			particle.particle_best_fitness = new_fitness
			particle.particle_best = particle.position
			reward += 3
		else:
			reward -= 2
		if particle.is_stuck() and not particle.is_within_radius():
			reward -= 5
		if !is_particle_finished:
			is_convergen_local = false
		else:
			total_particle_finished += 1
			reward += 2
	is_convergen = is_convergen_local
	diversity_val = sum_total / number_of_particles
	var mean_velocity_before = mean_velocity
	mean_velocity = sum_velocity / number_of_particles
	if mean_velocity > mean_velocity_before:
		reward += 2
	finish_ratio = (total_particle_finished / number_of_particles) * 100
	if is_labels_exist():
		update_label_val()
	diversity_values.append(diversity_val)
	for i in range(0, number_of_particles):
		var particle = particle_array[i]
		particle.update_best_particle_in_swarm(best_in_swarm)

func update_label_val():
		frameLabel.text = "FPS: %d" % Engine.get_frames_per_second()
		timeLabel.text = "Time(s): %.3f" % (get_time_now() - start_time)
		diversityLabel.text = "Diversity value: %.5f" % diversity_val
		iWLabel.text = "Inertia Weight : %.5f" % inertia_weight
		cCLabel.text = "Coefficient Cognitive : %.5f" % coefficient_cognitive
		cSLabel.text = "Coefficient Social : %.5f" % coefficient_social
		mVLabel.text = "Mean Velocity : %.2f" % mean_velocity
		fRLabel.text = "Finish Percentage : %.2f" % finish_ratio

var target_circle  # Reference to the circle node

func _input(event):
	if event is InputEventMouseButton and event.pressed and mouse_disabled != true:
		print("Mouse Click at: ", event.position)
		target = event.position
		best_in_swarm_fitness = 10000
		
		# Update or create the target circle
		if target_circle:
			target_circle.position = target
		else:
			target_circle = create_target_circle(target)
			add_child(target_circle)
		
		# Update the target for particles
		for particle in particle_array:
			particle.update_target(target)

func create_target_circle(new_position):
	var circle = Node2D.new()
	circle.position = new_position
	
	# Create a red circle texture
	var texture = ImageTexture.new()
	var image = Image.create(20, 20, false, Image.FORMAT_RGBA8)  # Create an empty image
	image.fill(Color(1, 0, 0, 1))  # Fill with red color
	texture.set_image(image)  # Assign the image to the texture

	# Create a sprite to display the texture
	var sprite = Sprite2D.new()
	sprite.texture = texture
	sprite.centered = true
	circle.add_child(sprite)
	
