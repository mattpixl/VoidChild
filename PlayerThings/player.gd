extends CharacterBody2D

const DoorScript = preload("res://Scripts/door.gd")
# Values are px/s for a 320x180 view, based on Celeste's own numbers.
@export_group("Run")
@export var max_run: float = 90.0
@export var run_accel: float = 1000.0
@export var run_reduce: float = 400.0     # slowing down when over max speed (e.g. after a dash)
@export var air_mult: float = 0.65        # less control in the air

@export_group("Jump")
@export var gravity: float = 900.0
@export var max_fall: float = 160.0
@export var half_grav_threshold: float = 40.0  # floaty hang time near the jump apex (while holding jump)
@export var jump_speed: float = -105.0
@export var var_jump_time: float = 0.2    # hold jump up to this long for a higher jump
@export var jump_h_boost: float = 100.0    # small horizontal kick when jumping
@export var coyote_time: float = 0.1
@export var jump_buffer_time: float = 0.1
@export var boost_decay: float = 500.0
@export var jump_v_boost: float = 100.0    # extra upward speed at takeoff
@export var v_boost_decay: float = 400.0  # how fast that extra upward speed bleeds off

@export_group("Dash")
@export var dash_speed: float = 240.0
@export var dash_time: float = 0.15
@export var dash_end_speed: float = 160.0

@export_group("Reveal")
@export var hidden_sprite_1: Sprite2D
@export var radius_1: float = 40.0
@export var offset_1 := Vector2(1, 4)
@export var bob_delay_1: float = 0        # seconds to shift sprite 1's bob

@export var hidden_sprite_2: Sprite2D
@export var radius_2: float = 70.0
@export var offset_2 := Vector2(1, 4)
@export var bob_delay_2: float = 0

@export var hidden_sprite_3: Sprite2D
@export var radius_3: float = 100.0
@export var offset_3 := Vector2(1, 4)
@export var bob_delay_3: float = 0

@export var bob_pixels: float = 1.0       # how far each bob step moves

@export_group("Camera")
@export var camera_lerp: float = 8.0
@export var cam_dead_zone := Vector2(20.0, 10.0)
var _cam_pos := Vector2.ZERO

@export_group("Phase")
@export var phase_layer := 3                  # the physics layer number your phase walls use
@export var phase_time := 1.0                 # how long you can pass through walls
@export var phase_cooldown := 0.5
@export var phase_tint := Color(1, 1, 1, 0.5) # sprite look while phasing

@export_group("Sound")
@export var jump_sound: AudioStream
@export var dash_sound: AudioStream
@export var sfx_volume_db := -4.0

var _coyote_timer := 0.0
var _jump_buffer_timer := 0.0
var _var_jump_timer := 0.0
var _dash_timer := 0.0
var _dash_dir := Vector2.ZERO
var _can_dash := true
var _facing := 1.0
var _air_jump_available := true
var _phasing := false
var _phase_timer := 0.0
var _phase_cd := 0.0
var _jump_sfx: AudioStreamPlayer
var _dash_sfx: AudioStreamPlayer

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var camera: Camera2D = $Camera2D

func _ready() -> void:
	# Only adds actions that don't already exist, so the Input Map can override these.
	_ensure_action("move_left",  [KEY_A, KEY_LEFT])
	_ensure_action("move_right", [KEY_D, KEY_RIGHT])
	_ensure_action("move_up",    [KEY_W, KEY_UP])
	_ensure_action("move_down",  [KEY_S, KEY_DOWN])
	_ensure_action("jump",       [KEY_SPACE, KEY_W, KEY_UP])
	_ensure_action("dash",       [KEY_SHIFT, KEY_K])
	_ensure_action("phase", [KEY_Q, KEY_L])
	camera.position_smoothing_enabled = false
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	camera.top_level = true
	_cam_pos = global_position
	camera.global_position = _cam_pos.round()
	for s in [hidden_sprite_1, hidden_sprite_2, hidden_sprite_3]:
		if s and s.material:
			s.material = s.material.duplicate()
	if Door.pending_spawn != "":
		_apply_pending_spawn.call_deferred()
	_jump_sfx = _make_sfx(jump_sound)
	_dash_sfx = _make_sfx(dash_sound)
	

func _ensure_action(action: StringName, keys: Array) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	for key in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = key
		InputMap.action_add_event(action, ev)

func teleport_to(pos: Vector2) -> void:
	global_position = pos
	velocity = Vector2.ZERO
	_cam_pos = pos                          # snap the camera so it doesn't slide
	camera.global_position = _cam_pos.round()

func _apply_pending_spawn() -> void:
	var marker := get_tree().current_scene.find_child(Door.pending_spawn, true, false)
	Door.pending_spawn = ""
	if marker:
		teleport_to(marker.global_position)

func _physics_process(delta: float) -> void:
	_update_phase(delta)
	_move(delta)
	_update_camera()
	_update_reveal(hidden_sprite_1, radius_1, (global_position + offset_1 + _bob_offset(bob_delay_1)).round())
	_update_reveal(hidden_sprite_2, radius_2, (global_position + offset_2 + _bob_offset(bob_delay_2)).round())
	_update_reveal(hidden_sprite_3, radius_3, (global_position + offset_3 + _bob_offset(bob_delay_3)).round())

func _bob_offset(delay: float) -> Vector2:
	if sprite.animation != "idle":
		return Vector2.ZERO                     # walking, jumping, falling: no bob
	var fps := sprite.sprite_frames.get_animation_speed("idle") * sprite.speed_scale
	var phase := float(sprite.frame) + sprite.frame_progress + delay * fps
	var tall := posmod(floori(phase), 2) == 0   # even = frame 0, the taller frame
	var y := 0.0
	if tall:
		y = -bob_pixels
	return Vector2(0.0, y)

func _update_reveal(target: Sprite2D, radius: float, center: Vector2) -> void:
	if target == null:
		return
	var mat := target.material as ShaderMaterial
	if mat:
		mat.set_shader_parameter("center", center)
		mat.set_shader_parameter("radius", radius)

func _update_camera() -> void:
	var diff := global_position - _cam_pos
	if absf(diff.x) > cam_dead_zone.x:
		_cam_pos.x = global_position.x - signf(diff.x) * cam_dead_zone.x
	if absf(diff.y) > cam_dead_zone.y:
		_cam_pos.y = global_position.y - signf(diff.y) * cam_dead_zone.y
	camera.global_position = _cam_pos.round()

func _move(delta: float) -> void:
	var input_x := Input.get_axis("move_left", "move_right")
	if input_x != 0.0:
		_facing = signf(input_x)

	# Timers
	if is_on_floor():
		_coyote_timer = coyote_time
		_air_jump_available = true
		if _dash_timer <= 0.0:
			_can_dash = true
	else:
		_coyote_timer = maxf(_coyote_timer - delta, 0.0)

	if Input.is_action_just_pressed("jump"):
		_jump_buffer_timer = jump_buffer_time
	else:
		_jump_buffer_timer = maxf(_jump_buffer_timer - delta, 0.0)

	# Dash start
	if Door.dash_unlocked and Input.is_action_just_pressed("dash") and _can_dash and _dash_timer <= 0.0:
		var aim := Input.get_vector("move_left", "move_right", "move_up", "move_down")
		_dash_dir = aim.normalized() if aim != Vector2.ZERO else Vector2(_facing, 0.0)
		_dash_timer = dash_time
		_can_dash = false
		_play_sfx(_dash_sfx)

	# Dashing overrides everything else
	if _dash_timer > 0.0:
		_dash_timer -= delta
		velocity = _dash_dir * dash_speed
		if _dash_timer <= 0.0:
			velocity = _dash_dir * dash_end_speed
			if velocity.y < 0.0:
				velocity.y *= 0.75
		move_and_slide()
		_update_animation(input_x)
		return

	# Horizontal: snappy accel, fast decay of boost speed
	var mult := 1.0 if is_on_floor() else air_mult
	var over_speed := absf(velocity.x) > max_run and signf(velocity.x) == input_x
	if over_speed:
		var decay := run_reduce if is_on_floor() else boost_decay
		velocity.x = move_toward(velocity.x, max_run * input_x, decay * delta)
	else:
		velocity.x = move_toward(velocity.x, max_run * input_x, run_accel * mult * delta)

	# Gravity: half strength at the apex while jump is held, capped fall speed
	if not is_on_floor():
		var g := gravity
		if absf(velocity.y) < half_grav_threshold and Input.is_action_pressed("jump"):
			g *= 0.5
		velocity.y = move_toward(velocity.y, max_fall, g * delta)

	# ---- VARIABLE JUMP BLOCK ----
	if _var_jump_timer > 0.0:
		# Bleed off the takeoff burst toward the normal jump speed
		if velocity.y < jump_speed:
			velocity.y = move_toward(velocity.y, jump_speed, v_boost_decay * delta)
		if Input.is_action_pressed("jump"):
			velocity.y = minf(velocity.y, jump_speed)
		else:
			_var_jump_timer = 0.0
		_var_jump_timer = maxf(_var_jump_timer - delta, 0.0)

	# ---- JUMP BLOCK ----
	if _jump_buffer_timer > 0.0 and _coyote_timer > 0.0:
		velocity.y = jump_speed - jump_v_boost
		velocity.x += jump_h_boost * input_x
		_var_jump_timer = var_jump_time
		_jump_buffer_timer = 0.0
		_coyote_timer = 0.0
		_play_sfx(_jump_sfx)
	elif _jump_buffer_timer > 0.0 and _air_jump_available and Door.double_jump_unlocked:
		velocity.y = jump_speed - jump_v_boost
		velocity.x += jump_h_boost * input_x
		_var_jump_timer = var_jump_time
		_jump_buffer_timer = 0.0
		_air_jump_available = false
		_play_sfx(_jump_sfx)

	move_and_slide()
	_update_animation(input_x)

func _update_animation(input_x: float) -> void:
	var anim := "idle"
	if _dash_timer > 0.0:
		anim = "dash"
	elif not is_on_floor():
		anim = "jump" if velocity.y < 0.0 else "fall"
	elif input_x != 0.0:
		anim = "run"

	sprite.flip_h = _facing < 0.0
	sprite.offset.x = 2.0 if _facing < 0.0 else 0.0

	if sprite.sprite_frames and sprite.sprite_frames.has_animation(anim):
		if sprite.animation != anim:
			sprite.play(anim)

func _update_phase(delta: float) -> void:
	_phase_cd = maxf(_phase_cd - delta, 0.0)

	if Door.phase_unlocked and Input.is_action_just_pressed("phase") \
			and not _phasing and _phase_cd <= 0.0:
		_phasing = true
		_phase_timer = phase_time
		set_collision_mask_value(phase_layer, false)
		sprite.modulate = phase_tint

	if _phasing:
		_phase_timer -= delta
		if _phase_timer <= 0.0:
			_try_end_phase()

func _try_end_phase() -> void:
	# Only turn the walls back on if we're not standing inside one.
	var saved := collision_mask
	collision_mask = 1 << (phase_layer - 1)   # test against the phase layer only
	var stuck := test_move(global_transform, Vector2.ZERO, null, 0.001, true)
	collision_mask = saved
	if stuck:
		return                                # still inside a wall, keep phasing and retry next frame
	set_collision_mask_value(phase_layer, true)
	_phasing = false
	_phase_cd = phase_cooldown
	sprite.modulate = Color.WHITE

func _make_sfx(stream: AudioStream) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = sfx_volume_db
	add_child(p)
	return p

func _play_sfx(p: AudioStreamPlayer) -> void:
	if p and p.stream:
		p.play()
