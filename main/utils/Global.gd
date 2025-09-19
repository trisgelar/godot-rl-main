extends Node


func _print_tree_structure(node: Node, indent: String = ""):
	print(indent + node.name)
	for child in node.get_children():
		_print_tree_structure(child, indent + "  ")

# 🔍 Recursively find the node and return its full path from the given starting node
func find_node_path_by_name(current_node: Node, target_name: String) -> String:
	if current_node.name == target_name:
		return current_node.get_path()

	for child in current_node.get_children():
		var result = find_node_path_by_name(child, target_name)
		if result != "":
			return result
	
	return ""  # Not found
