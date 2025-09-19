extends CharacterBody2D

@export var position_max = Vector2(-1, -1)
@export var position_min = Vector2(-1, -1)
@export var velocity_max = Vector2(5, 5)

var radius_target = 200
var swarm_best = Vector2(0, 0)
var particle_best  = Vector2(0, 0)
var particle_best_fitness = 100000
var parent_node : Node
var random1
var random2
var iter_no_change := 0
var position_before : Vector2
var target = Vector2(0, 0)
var finished_time : float
func _draw():
	draw_circle(Vector2.ZERO, 5, Color.BLUE)
	if velocity.length() > 0:
		var direction := velocity.normalized()
		var line_length := 7.0
		var end_point := direction * line_length
		draw_line(Vector2.ZERO, end_point, Color.RED, 3.0)

func get_time_now():
	return Time.get_ticks_msec() / 1000.0

func _ready():
	randomize()
	parent_node = get_parent()
	swarm_best = position
	particle_best = position
	floor_stop_on_slope = false
	
func is_stuck():
	return iter_no_change > 20

func _physics_process(_delta: float) -> void:
	queue_redraw()
	if global_position.x < 3 or global_position.y < 3:
		global_position = Vector2(50,50)
	var _collision := move_and_slide()
	var collided_with_segment := false

	for i in range(get_slide_collision_count()):
		var collision = get_slide_collision(i)
		var shape = collision.get_collider_shape()
		if shape is SegmentShape2D:
			collided_with_segment = true
			break
#	if position and position.distance_to(position_before) < 3 and not is_within_radius() and not collided_with_segment:
#		iter_no_change += 1
#	else:
#		iter_no_change = 0
	position_before = position
	if is_within_radius() and not finished_time:
		finished_time = get_time_now() - parent_node.start_time
	update_velocity()

func initialize_velocity():
	var random_number = randf()
	var new_x = (-1 * (position_max.x - position_min.x)/2) + random_number * position_min.x
	random_number = randf()
	var new_y = (-1 * (position_max.y - position_min.y)/2) + random_number * position_min.y
	var new_velocity = Vector2(new_x, new_y)
	if new_velocity.length() > velocity_max.length():
		new_velocity = new_velocity.normalized() * velocity_max.length()
	return new_velocity
	
func evaluate_position():
	return position.distance_to(target)
	
func is_within_radius() -> bool:
	return evaluate_position() <= radius_target

func update_velocity():
	# Gradually reduce speed as the particle gets closer to the target (within a 100px radius)
	if evaluate_position() < 40.0:
		velocity *= 0.8
	else:
		var random_number1 = randf()
		var random_number2 = randf()
		if is_stuck():
			var noise_strength = 30
			var noise = Vector2(randf_range(-1, 1), randf_range(-1, 1)).normalized() * noise_strength
			velocity = (
				(velocity * parent_node.inertia_weight)
				+ noise
			)
		else:
			# Calculate the normal velocity update
			velocity = (
				(velocity * parent_node.inertia_weight)
				+ (random_number1 * parent_node.coefficient_cognitive * (particle_best - position))
				+ (random_number2 * parent_node.coefficient_social * (swarm_best - position))
			)

		 # Limit velocity per axis using velocity_max
		if velocity.length() > velocity_max.length():
			velocity = velocity.normalized() * velocity_max.length()
	
func update_best_particle(new_best):
	particle_best = new_best
	
func update_best_particle_in_swarm(new_best):
	swarm_best = new_best
	
func update_target(new_target):
	particle_best_fitness = 100000
	target = new_target
