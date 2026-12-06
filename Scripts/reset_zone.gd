extends Area2D

@export_file("*.tscn") var title_scene: String   # pick your title screen scene here

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node2D) -> void:
	if not body is CharacterBody2D:
		return
	if title_scene == "":
		push_warning("ResetZone '%s' has no title_scene set" % name)
		return
	Door.reset_progress()
	get_tree().change_scene_to_file.call_deferred(title_scene)
