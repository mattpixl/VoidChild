extends Area2D

@export var respawn_point: Marker2D   # drag your Marker2D here in the Inspector

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node2D) -> void:
	if body is CharacterBody2D and body.has_method("teleport_to"):
		if respawn_point == null:
			push_warning("KillZone '%s' has no respawn_point set" % name)
			return
		body.teleport_to.call_deferred(respawn_point.global_position)
