extends Node

# Local original game theme so music starts immediately without depending on internet.
const LOCAL_THEME := preload("res://audio/bounce_back_theme.wav")
const MUSIC_VOLUME_DB := -12.0

var player: AudioStreamPlayer
var music_started := false

func _ready() -> void:
	player = AudioStreamPlayer.new()
	player.stream = LOCAL_THEME
	player.volume_db = MUSIC_VOLUME_DB
	player.autoplay = false
	player.finished.connect(_on_finished)
	add_child(player)
	start_music()

func start_music() -> void:
	if music_started and player.playing:
		return
	music_started = true
	player.stream = LOCAL_THEME
	player.play()

func _on_finished() -> void:
	if is_instance_valid(player):
		player.play()
