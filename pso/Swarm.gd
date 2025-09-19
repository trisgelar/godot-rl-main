extends Node2D
@export var number_of_particles := 3
@export var target  = Vector2(500, 250)
var particle_array = []
var best_in_swarm_fitness = 10000
var best_in_swarm

func _ready():
	if number_of_particles <= 0:
		number_of_particles = 1
	spawn_particles()
func spawn_particles() -> void:
	# Clear old particles
	for particle in particle_array:
		if is_instance_valid(particle):
			particle.queue_free()
	particle_array.clear()

	# Spawn new particles
	for i in range(number_of_particles):
		var scene = load("res://Particle.tscn")
		var particle = scene.instantiate()
		particle.name = "particle_%d" % i
		particle.position_max = Vector2(500, 600)
		particle.position_min = Vector2(500, 600)
		particle.velocity_max = Vector2(400, 400)
		particle.target = target
		add_child(particle)
		particle_array.append(particle)
		print(particle.swarm_best)



func _process(delta):
	if number_of_particles != particle_array.size():
		spawn_particles()
	for i in range(0, number_of_particles):
		var particle = particle_array[i]
		if best_in_swarm_fitness > particle.evaluate_position():
			best_in_swarm_fitness = particle.evaluate_position()
			best_in_swarm = particle.position
		if particle.particle_best_fitness > particle.evaluate_position():
			particle.particle_best_fitness = particle.evaluate_position()
			particle.particle_best = particle.position
			
	for i in range(0, number_of_particles):
		var particle = particle_array[i]
		particle.update_best_particle_in_swarm(best_in_swarm)
		
var target_circle  # Reference to the circle node

func _input(event):
	if event is InputEventMouseButton and event.pressed:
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

func create_target_circle(position):
	var circle = Node2D.new()
	circle.position = position
	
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
	
	return circle
