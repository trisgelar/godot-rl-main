extends Node2D

@export var obstacle_scene: PackedScene
@export var square_obstacle_scene: PackedScene
@export var circle_obstacle_scene: PackedScene

# Wave 1 parameters
var wave1 := {
	"container": null,
	"count": 10,
	"radius": 20.0,
	"x_step": 100.0,
	"amplitude": 100.0,
	"frequency": 0.05,
	"offset_x": 0.0,
	"offset_y": 0.0,
	"wave_type": "sin",  # Default to sine wave
	"shape_type": "circle"  # Default to circle
}

# Wave 2 parameters
var wave2 := {
	"container": null,
	"count": 10,
	"radius": 20.0,
	"x_step": 100.0,
	"amplitude": 100.0,
	"frequency": 0.05,
	"offset_x": 0.0,
	"offset_y": 0.0,
	"wave_type": "sin",  # Default to sine wave
	"shape_type": "circle"  # Default to circle
}

func _ready():
	# Assign container nodes
	wave1.container = $Wave1Container
	wave2.container = $Wave2Container

	# Connect UI sliders for both waves
	_connect_wave_ui(1, wave1)
	_connect_wave_ui(2, wave2)

	# Connect wave type selector slider
	_connect_wave_type_ui()

	# Connect shape type selector slider
	_connect_shape_type_ui()

	# Initialize wave type labels
	_update_wave_type_label(1, wave1["wave_type"])
	_update_wave_type_label(2, wave2["wave_type"])

	# Initialize shape type labels (ensure visibility from start)
	_update_shape_type_label(1, wave1["shape_type"])
	_update_shape_type_label(2, wave2["shape_type"])

	_generate_wave(wave1)
	_generate_wave(wave2)

# Connect wave type UI slider to update the wave type and label
func _connect_wave_type_ui():
	var wave1_type_slider = $UI/Panel/VBoxContainer/Wave1Container/WaveTypeSlider
	var wave2_type_slider = $UI/Panel/VBoxContainer/Wave2Container/WaveTypeSlider

	# Update wave type for Wave 1
	wave1_type_slider.value_changed.connect(func(value):
		wave1["wave_type"] = _get_wave_type_from_slider(value)
		_generate_wave(wave1)
		_update_wave_type_label(1, wave1["wave_type"])
	)

	# Update wave type for Wave 2
	wave2_type_slider.value_changed.connect(func(value):
		wave2["wave_type"] = _get_wave_type_from_slider(value)
		_generate_wave(wave2)
		_update_wave_type_label(2, wave2["wave_type"])
	)

# Convert slider value to wave type string (sin, cos, tan)
func _get_wave_type_from_slider(value: float) -> String:
	if value < 0.33:
		return "sin"
	elif value < 0.66:
		return "cos"
	else:
		return "tan"

# Update the label based on the selected wave type
func _update_wave_type_label(wave_number: int, wave_type: String):
	var wave_type_label = get_node("UI/Panel/VBoxContainer/Wave%dContainer/WaveTypeLabel" % wave_number)
	wave_type_label.text = "Wave Type: %s" % wave_type

# Update the label based on the selected shape type
func _update_shape_type_label(wave_number: int, shape_type: String):
	var shape_type_label = get_node("UI/Panel/VBoxContainer/Wave%dContainer/ShapeTypeLabel" % wave_number)
	shape_type_label.text = "Shape Type: %s" % shape_type
	shape_type_label.visible = true  # Ensure the label is visible

# Connect wave UI sliders for count, radius, etc.
func _connect_wave_ui(wave_number: int, wave_data: Dictionary):
	var path = "UI/Panel/VBoxContainer/Wave%dContainer/" % wave_number

	var slider_pairs = {
		"Count": "count",
		"Radius": "radius",
		"Spacing": "x_step",
		"Amplitude": "amplitude",
		"Frequency": "frequency",
		"OffsetX": "offset_x",
		"OffsetY": "offset_y"
	}

	for slider_name in slider_pairs.keys():
		var key = slider_pairs[slider_name]
		var slider: Slider = get_node("%s%sSlider" % [path, slider_name])
		var label: Label = get_node("%s%sLabel" % [path, slider_name])

		# Connect slider change to update wave and label
		slider.value_changed.connect(func(value):
			wave_data[key] = value if key != "count" else int(value)
			label.text = "%s: %s" % [slider_name, "%.3f" % value if typeof(value) == TYPE_FLOAT else str(int(value))]
			_generate_wave(wave_data)
		)

		# Initialize values on load
		var current_value = slider.value
		wave_data[key] = current_value if key != "count" else int(current_value)
		label.text = "%s: %s" % [slider_name, "%.3f" % current_value if typeof(current_value) == TYPE_FLOAT else str(int(current_value))]

# Connect shape type UI slider to update the shape type
func _connect_shape_type_ui():
	var wave1_shape_slider = $UI/Panel/VBoxContainer/Wave1Container/ShapeTypeSlider
	var wave2_shape_slider = $UI/Panel/VBoxContainer/Wave2Container/ShapeTypeSlider

	# Update shape type for Wave 1
	wave1_shape_slider.value_changed.connect(func(value):
		wave1["shape_type"] = _get_shape_type_from_slider(value)
		_generate_wave(wave1)
		_update_shape_type_label(1, wave1["shape_type"])
	)

	# Update shape type for Wave 2
	wave2_shape_slider.value_changed.connect(func(value):
		wave2["shape_type"] = _get_shape_type_from_slider(value)
		_generate_wave(wave2)
		_update_shape_type_label(2, wave2["shape_type"])
	)

# Convert slider value to shape type (circle, square)
func _get_shape_type_from_slider(value: float) -> String:
	if value < 0.5:
		return "circle"
	else:
		return "square"

# Generate wave function (sin, cos, tan)
# Generate wave function (sin, cos, tan)
func _generate_wave(wave_data: Dictionary):
	# Clear existing obstacles
	for child in wave_data.container.get_children():
		child.queue_free()

	# Choose the correct obstacle scene based on the shape type
	var obstacle_scene_to_use: PackedScene
	if wave_data["shape_type"] == "circle":
		obstacle_scene_to_use = circle_obstacle_scene
	elif wave_data["shape_type"] == "square":
		obstacle_scene_to_use = square_obstacle_scene

	# Generate obstacles
	for i in range(wave_data.count):
		var obstacle = obstacle_scene_to_use.instantiate()  # Instantiate the correct shape
		obstacle.name = "Obstacle_%d" % i

		# Calculate x position
		var x = i * wave_data.x_step + wave_data.offset_x

		# Calculate y position based on selected wave type
		var y = 0.0
		match wave_data["wave_type"]:
			"sin":
				y = wave_data.amplitude * sin(wave_data.frequency * i * wave_data.x_step) + i * wave_data.x_step + wave_data.offset_y
			"cos":
				y = wave_data.amplitude * cos(wave_data.frequency * i * wave_data.x_step) + i * wave_data.x_step + wave_data.offset_y
			"tan":
				y = wave_data.amplitude * tan(wave_data.frequency * i * wave_data.x_step) + i * wave_data.x_step + wave_data.offset_y

		# Set obstacle position
		obstacle.position = Vector2(x, y)

		# Adjust radius for square shape
		var effective_radius = wave_data.radius
		if wave_data["shape_type"] == "square":
			effective_radius = wave_data.radius + 15  # Add 15 to radius if shape is square

		# Set collision radius or size (circle or square)
		var shape_node = obstacle.get_node_or_null("CollisionShape2D")
		if shape_node:
			if wave_data["shape_type"] == "circle" and shape_node.shape is CircleShape2D:
				shape_node.shape.radius = wave_data.radius
			elif wave_data["shape_type"] == "square" and shape_node.shape is RectangleShape2D:
				shape_node.shape.extents = Vector2(effective_radius, effective_radius)  # Make square shape with adjusted radius

		# Set visual radius or size (circle or square)
		var visual = obstacle.get_node_or_null("CircleVisual")
		if visual and wave_data["shape_type"] == "circle":
			visual.radius = wave_data.radius
			visual.queue_redraw()

		var visual_square = obstacle.get_node_or_null("SquareVisual")
		if visual_square and wave_data["shape_type"] == "square":
			visual_square.size = effective_radius  # Use the adjusted radius for square visual

		# Add obstacle to container
		wave_data.container.add_child(obstacle)
