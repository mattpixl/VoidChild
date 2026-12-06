extends Control
const DoorScript := preload("res://Scripts/door.gd")
@export_file("*.tscn") var first_level: String   # pick your first level in the Inspector

@export var start_button: Button
@export var quit_button: Button

func _ready() -> void:
	add_to_group("title_screen")
	if start_button == null or quit_button == null:
		push_error("TitleScreen: assign Start Button and Quit Button in the Inspector")
		return
	start_button.pressed.connect(_on_start_pressed)
	quit_button.pressed.connect(get_tree().quit)
	start_button.grab_focus()
	
func _on_start_pressed() -> void:
	# New game: re-lock all abilities.
	DoorScript.reset_progress()
	if first_level == "":
		push_warning("TitleScreen has no first_level set")
		return
	get_tree().change_scene_to_file(first_level)
