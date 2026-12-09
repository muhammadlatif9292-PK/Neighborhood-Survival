class_name VaultObstacle
extends Node

@export var profile: VaultObstacleProfile = null


func get_profile() -> VaultObstacleProfile:
	return profile


static func find_on(node: Node) -> VaultObstacle:
	if node == null:
		return null
	for child in node.get_children():
		if child is VaultObstacle:
			return child as VaultObstacle
	return null
