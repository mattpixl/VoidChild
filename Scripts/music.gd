extends Node

@export var track: AudioStream = preload("res://Sounds/Music/BGMusic.mp3")   # change to your file path
@export var volume_db := -12.0

var _player: AudioStreamPlayer

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS    # keeps playing even if the game is paused
	_player = AudioStreamPlayer.new()
	_player.stream = track
	_player.volume_db = volume_db
	_player.bus = "Master"
	add_child(_player)
	_player.finished.connect(_player.play)     # backup loop in case the file's loop flag isn't set
	_player.play()
