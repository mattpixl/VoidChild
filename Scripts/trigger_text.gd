extends Area2D

@export_multiline var text := "Hello!"
@export var texture: Texture2D                 # optional, overrides the Sprite2D's texture
@export var typewriter := true                 # letters appear one by one
@export var chars_per_second := 30.0

@onready var sprite: Sprite2D = get_node_or_null("Sprite2D")
@onready var box: Control = get_node_or_null("TextBox")
@onready var label: Label = get_node_or_null("TextBox/Label")

var _tween: Tween

func _ready() -> void:
	if sprite:
		sprite.visible = false
		if texture:
			sprite.texture = texture
	if box:
		box.visible = false
	if label:
		label.text = text
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _on_body_entered(body: Node2D) -> void:
	if not body is CharacterBody2D:
		return
	if sprite:
		sprite.visible = true
	if box:
		box.visible = true
	if label and typewriter:
		label.visible_characters = 0
		if _tween:
			_tween.kill()
		_tween = create_tween()
		_tween.tween_property(label, "visible_characters", text.length(), text.length() / chars_per_second)
	elif label:
		label.visible_characters = -1

func _on_body_exited(body: Node2D) -> void:
	if not body is CharacterBody2D:
		return
	if _tween:
		_tween.kill()
	if sprite:
		sprite.visible = false
	if box:
		box.visible = false
