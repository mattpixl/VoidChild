class_name Door
extends Area2D

static var pending_spawn := ""
static var double_jump_unlocked := false
static var dash_unlocked := false
static var phase_unlocked := false

@export var grants_double_jump := false
@export var grants_dash := false
@export_file("*.tscn") var target_scene: String   # empty = teleport within this scene
@export var target_spawn: String                  # name of the Marker2D to land on
@export var allow_click := true                   # click the prompt with the mouse
@export var allow_key := true                     # press E
@export var grants_phase := false

@onready var prompt: Sprite2D = $Prompt
var _player_inside := false
var _player: Node2D

func _ready() -> void:
	if prompt == null:
		push_error("Door '%s': no child named 'Prompt'" % name)
		return
	prompt.visible = false
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	if not InputMap.has_action("interact"):
		InputMap.add_action("interact")
		var ev := InputEventKey.new()
		ev.physical_keycode = KEY_E
		InputMap.action_add_event("interact", ev)

func _on_body_entered(body: Node2D) -> void:
	if body is CharacterBody2D:
		_player = body
		_player_inside = true
		prompt.visible = true

func _on_body_exited(body: Node2D) -> void:
	if body is CharacterBody2D:
		_player_inside = false
		prompt.visible = false

func _unhandled_input(event: InputEvent) -> void:
	if not _player_inside:
		return
	if allow_key and event.is_action_pressed("interact"):
		_teleport()
	elif allow_click and event is InputEventMouseButton \
			and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if _mouse_on_prompt():
			_teleport()

func _mouse_on_prompt() -> bool:
	var local_mouse := prompt.to_local(get_global_mouse_position())
	return prompt.get_rect().has_point(local_mouse)

func _teleport() -> void:
	if grants_double_jump:
		double_jump_unlocked = true
	if grants_dash:
		dash_unlocked = true
	if grants_phase:
		phase_unlocked = true

	# A door with no destination just unlocks abilities.
	if target_scene == "" and target_spawn == "":
		return

	if target_scene != "":
		pending_spawn = target_spawn
		get_tree().change_scene_to_file.call_deferred(target_scene)
	else:
		var marker := get_tree().current_scene.find_child(target_spawn, true, false)
		if marker and _player and _player.has_method("teleport_to"):
			_player.teleport_to(marker.global_position)
		else:
			push_warning("Door: marker '%s' not found" % target_spawn)

static func reset_progress() -> void:
	double_jump_unlocked = false
	dash_unlocked = false
	phase_unlocked = false
	pending_spawn = ""
