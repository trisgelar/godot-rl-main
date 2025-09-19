static func calculate_diversity(vectors: Array[Vector2]) -> float:
	var n_s = vectors.size()
	if n_s == 0:
		return 0.0
	
	# Step 1: Calculate mean vector
	var mean = Vector2.ZERO
	for v in vectors:
		mean += v
	mean /= n_s

	# Step 2: For each vector, calculate sqrt of sum of squared differences
	var total = 0.0
	for v in vectors:
		var diff_x = v.x - mean.x
		var diff_y = v.y - mean.y
		var sum_diff_squared = pow(diff_x, 2) + pow(diff_y, 2)
		total += sqrt(sum_diff_squared)
	
	# Step 3: Average the result
	var diversity = total / n_s
	return diversity

static func save_data_to_json(header_name: String, data: Variant) -> void:
	var json_text = JSON.stringify(data, "\t")  # Pretty-printed JSON

	var now = Time.get_datetime_dict_from_system()
	var formatted_time = "%02d%02d%02d_%02d-%02d-%02d" % [
		now.day,
		now.month,
		now.year % 100,
		now.hour,
		now.minute,
		now.second
	]

	var base_dir = "res://data"  # Use "user://" for writable path
	var full_dir = base_dir + "/" + header_name
	var filename = "%s/%s.json" % [full_dir, formatted_time]

	# Create all needed subdirectories
	if not DirAccess.dir_exists_absolute(full_dir):
		var err = DirAccess.make_dir_recursive_absolute(full_dir)
		if err != OK:
			print("Failed to create directory:", full_dir, "Error:", err)
			return

	# Write JSON to file
	var file = FileAccess.open(filename, FileAccess.WRITE)
	if file == null:
		print("Failed to open file for writing:", filename)
		return

	file.store_string(json_text)
	file.close()
	print("Saved data to", filename)
