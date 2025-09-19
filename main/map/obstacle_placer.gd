extends Node2D

@export var obstacle_scene: PackedScene
@export var square_obstacle_scene: PackedScene
@export var circle_obstacle_scene: PackedScene
var swarm : Node2D
# Wave 1 parameters
var wave1 := {
	"container": null,
	"mirror": false,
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
	"mirror": true,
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

	_connect_mirror_ui()

	# Initialize wave type labels
	_update_wave_type_label(1, wave1["wave_type"])
	_update_wave_type_label(2, wave2["wave_type"])

	# Default to square shape if scene name matches "M_<number>"
	var scene_name = get_name()
	var re = RegEx.new()
	re.compile("^M_\\d+$")
	if re.search(scene_name):
		wave1["shape_type"] = "square"
		wave2["shape_type"] = "square"

	# Initialize shape type labels (ensure visibility from start)
	_update_shape_type_label(1, wave1["shape_type"])
	_update_shape_type_label(2, wave2["shape_type"])

	_generate_wave(wave1)
	_generate_wave(wave2)
	var reset_swarm_node = self.find_child("ResetSwarm")
	var vbox_panel_2_container = reset_swarm_node.get_parent() if reset_swarm_node else null
	if vbox_panel_2_container:
		var monitor_scene = load("res://utils/MonitorLabels.tscn")
		var monitor_node = monitor_scene.instantiate()
		for child in monitor_node.get_children():
				# Remove from the original parent before reparenting
				monitor_node.remove_child(child)
				vbox_panel_2_container.add_child(child)
	var map_bound_node = get_node_or_null("MapBounds")
	if map_bound_node:
		var swarm_scene = load("res://Swarm/Swarm.tscn")
		swarm = swarm_scene.instantiate()
		map_bound_node.add_child(swarm)

	else:
		print("no map bound detected")




# Connect wave type UI slider to update the wave type and label
func _connect_wave_type_ui():
	var wave1_dropdown = $UI/Panel/VBoxContainer/Wave1Container/WaveTypeDropdown
	var wave2_dropdown = $UI/Panel2/VBoxContainer/Wave2Container/WaveTypeDropdown

	# Populate dropdowns
	var wave_types = ["sin", "cos", "tan"]
	for t in wave_types:
		wave1_dropdown.add_item(t)
		wave2_dropdown.add_item(t)

	# Set initial selections
	wave1_dropdown.selected = wave_types.find(wave1["wave_type"])
	wave2_dropdown.selected = wave_types.find(wave2["wave_type"])

	# Connect Wave 1 dropdown
	wave1_dropdown.item_selected.connect(func(index):
		wave1["wave_type"] = wave_types[index]
		_generate_wave(wave1)
		_update_wave_type_label(1, wave1["wave_type"])
	)

	# Connect Wave 2 dropdown
	wave2_dropdown.item_selected.connect(func(index):
		wave2["wave_type"] = wave_types[index]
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
	var wave_type_label = get_node("UI/Panel/VBoxContainer/Wave1Container/WaveTypeLabel") if wave_number == 1 else get_node("UI/Panel2/VBoxContainer/Wave2Container/WaveTypeLabel")
	wave_type_label.text = "Wave Type: %s" % wave_type

# Update the label based on the selected shape type
# Update the label based on the selected shape type
func _update_shape_type_label(wave_number: int, shape_type: String):
	var shape_type_label = get_node("UI/Panel/VBoxContainer/Wave1Container/ShapeTypeLabel") if wave_number == 1 else get_node("UI/Panel2/VBoxContainer/Wave2Container/ShapeTypeLabel")
	shape_type_label.text = "Shape Type: %s" % shape_type
	shape_type_label.visible = true  # Ensure the label is visible

# Connect wave UI sliders for count, radius, etc.
func _connect_wave_ui(wave_number: int, wave_data: Dictionary):
	var base_path = "UI/Panel/VBoxContainer/Wave1Container/" if wave_number == 1 else "UI/Panel2/VBoxContainer/Wave2Container/"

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
		var hbox_path = "%sH%sContainer" % [base_path, slider_name]
		var slider: Slider = get_node("%s/%sSlider" % [hbox_path, slider_name])
		var spinbox: SpinBox = get_node("%s/%sInput" % [hbox_path, slider_name])
		var label: Label = get_node("%s%sLabel" % [base_path, slider_name])

		# Setup initial values
		var current_value = slider.value
		wave_data[key] = current_value if key != "count" else int(current_value)
		label.text = "%s: %s" % [slider_name, "%d" % current_value if typeof(current_value) == TYPE_FLOAT else str(int(current_value))]
		spinbox.value = current_value

		# --- Sync Slider -> SpinBox + Label + Data
		slider.value_changed.connect(func(value):
			wave_data[key] = value if key != "count" else int(value)
			label.text = "%s: %s" % [slider_name, "%d" % value if typeof(value) == TYPE_FLOAT else str(int(value))]
			spinbox.value = value
			_generate_wave(wave_data)
		)

		# --- Sync SpinBox -> Slider (and indirectly everything else)
		spinbox.value_changed.connect(func(value):
			slider.value = value
		)
# Connect shape type UI slider to update the shape type
func _connect_shape_type_ui():
	var wave1_dropdown = $UI/Panel/VBoxContainer/Wave1Container/ShapeTypeDropdown
	var wave2_dropdown = $UI/Panel2/VBoxContainer/Wave2Container/ShapeTypeDropdown

	# Populate dropdowns
	var shape_types = ["circle", "square"]
	for t in shape_types:
		wave1_dropdown.add_item(t)
		wave2_dropdown.add_item(t)

	# Set initial selections
	wave1_dropdown.selected = shape_types.find(wave1["shape_type"])
	wave2_dropdown.selected = shape_types.find(wave2["shape_type"])

	# Connect Wave 1 dropdown
	wave1_dropdown.item_selected.connect(func(index):
		wave1["shape_type"] = shape_types[index]
		_generate_wave(wave1)
		_update_shape_type_label(1, wave1["shape_type"])
	)

	# Connect Wave 2 dropdown
	wave2_dropdown.item_selected.connect(func(index):
		wave2["shape_type"] = shape_types[index]
		_generate_wave(wave2)
		_update_shape_type_label(2, wave2["shape_type"])
	)

func _connect_mirror_ui():
	var mirror1_checkbox = $UI/Panel/VBoxContainer/Wave1Container/MirrorCheckBox
	var mirror2_checkbox = $UI/Panel2/VBoxContainer/Wave2Container/MirrorCheckBox

	# Set initial state (optional)
	mirror1_checkbox.button_pressed = wave1["mirror"]
	mirror2_checkbox.button_pressed = wave2["mirror"]

	# Connect Wave 1 checkbox
	mirror1_checkbox.toggled.connect(func(pressed: bool):
		wave1["mirror"] = pressed
		_generate_wave(wave1)
	)

	# Connect Wave 2 checkbox
	mirror2_checkbox.toggled.connect(func(pressed: bool):
		wave2["mirror"] = pressed
		_generate_wave(wave2)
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
		var x = i * wave_data.x_step
		if wave_data["mirror"]:
			x = -x  # Flip the x position if mirrored
			x += ( wave_data.offset_x * 4 )
		else:
			x += wave_data.offset_x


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
			if wave_data["shape_type"] == "square" and shape_node.shape is RectangleShape2D:
				shape_node.shape.extents = Vector2(wave_data.radius, wave_data.radius)  # Make square shape with adjusted radius

		# Set visual radius or size (circle or square)
		var visual = obstacle.get_node_or_null("CircleVisual")
		if visual and wave_data["shape_type"] == "circle":
			visual.radius = wave_data.radius
			visual.queue_redraw()

		var visual_square = obstacle.get_node_or_null("SquareVisual")
		if visual_square and wave_data["shape_type"] == "square":
			visual_square.size = wave_data.radius * 2  # full width/height
			visual_square.queue_redraw()  # ✅ Match RectangleShape2D extents  # Use the adjusted radius for square visual

		# Add obstacle to container
		
		wave_data.container.add_child(obstacle)
		
