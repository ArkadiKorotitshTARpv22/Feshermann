extends Node

var buy_sound: AudioStream
var fish_nom_sound: AudioStream
var game_end_sound: AudioStream
var hook_water_sound: AudioStream
var new_discovery_sound: AudioStream

func _ready() -> void:
	buy_sound = load("res://assets/sounds/buy.mp3")
	fish_nom_sound = load("res://assets/sounds/fish_nom.mp3")
	game_end_sound = load("res://assets/sounds/game_end.mp3")
	hook_water_sound = load("res://assets/sounds/hook_water.mp3")
	new_discovery_sound = load("res://assets/sounds/new_discovery.mp3")

func play_sound(sound_name: String) -> void:
	var audio_player := AudioStreamPlayer.new()
	add_child(audio_player)
	
	match sound_name:
		"buy":
			if buy_sound:
				audio_player.stream = buy_sound
		"fish_nom":
			if fish_nom_sound:
				audio_player.stream = fish_nom_sound
		"game_end":
			if game_end_sound:
				audio_player.stream = game_end_sound
		"hook_water":
			if hook_water_sound:
				audio_player.stream = hook_water_sound
		"new_discovery":
			if new_discovery_sound:
				audio_player.stream = new_discovery_sound
	
	if audio_player.stream:
		audio_player.play()
		audio_player.finished.connect(func(): audio_player.queue_free())
	else:
		audio_player.queue_free()
