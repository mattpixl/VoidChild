extends Control

@export var continue_button: Button
@export var quit_button: Button

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS    # keeps running while the game is paused
	visible = false
	if continue_button == null or quit_button == null:
		push_error("PauseMenu: assign Continue Button and Quit Button in the Inspector")
		return
	continue_button.pressed.connect(resume)
	quit_button.pressed.connect(get_tree().quit)

func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):    # Esc by default
		return
	if get_tree().paused:
		resume()
		get_viewport().set_input_as_handled()
	elif not _on_title_screen():
		pause()
		get_viewport().set_input_as_handled()

func pause() -> void:
	get_tree().paused = true
	visible = true
	continue_button.grab_focus()

func resume() -> void:
	get_tree().paused = false
	visible = false

func _on_title_screen() -> bool:
	return get_tree().get_first_node_in_group("title_screen") != null
