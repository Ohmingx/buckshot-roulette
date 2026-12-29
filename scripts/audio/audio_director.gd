class_name AudioDirector
extends Node
## Signal-ready audio hook player; silent no-op while AudioStream slots are unassigned.

@export var sfx_rack: AudioStream
@export var sfx_shot_live: AudioStream
@export var sfx_shot_blank: AudioStream
@export var sfx_shell_eject: AudioStream
@export var sfx_item_use: AudioStream
@export var sfx_hurt: AudioStream
@export var sfx_cuff: AudioStream
@export var sfx_heartbeat: AudioStream

var _players: Array[AudioStreamPlayer] = []
var _next_idx: int = 0


func _ready() -> void:
	for i in 6:
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		p.name = "SFX_%d" % i
		add_child(p)
		_players.append(p)


func play_rack() -> void:
	_play_stream(sfx_rack)


func play_shot_live() -> void:
	_play_stream(sfx_shot_live)


func play_shot_blank() -> void:
	_play_stream(sfx_shot_blank)


func play_shell_eject() -> void:
	_play_stream(sfx_shell_eject)


func play_item_use() -> void:
	_play_stream(sfx_item_use)


func play_hurt() -> void:
	_play_stream(sfx_hurt)


func play_cuff() -> void:
	_play_stream(sfx_cuff)


func play_heartbeat() -> void:
	_play_stream(sfx_heartbeat)


func _play_stream(stream: AudioStream) -> void:
	if stream == null or _players.is_empty():
		return
	var p: AudioStreamPlayer = _players[_next_idx]
	_next_idx = (_next_idx + 1) % _players.size()
	p.stream = stream
	p.play()
