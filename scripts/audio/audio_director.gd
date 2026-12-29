class_name AudioDirector
extends Node
## Signal-ready audio player with looping room ambience and pitch-varied one-shots.

const DEFAULT_AMBIENCE_HUM: String = "res://assets/audio/lofi_horror/OGG/ambience/amb_fluorescent_hum_loop.ogg"
const DEFAULT_AMBIENCE_DRONE: String = "res://assets/audio/lofi_horror/OGG/ambience/amb_low_drone_loop.ogg"
const DEFAULT_SHOT_BLANK: String = "res://assets/audio/lofi_horror/OGG/objects/light_switch_click.ogg"
const DEFAULT_SHELL_EJECT: String = "res://assets/audio/lofi_horror/OGG/objects/metal_clank.ogg"
const DEFAULT_ITEM_USE: String = "res://assets/audio/lofi_horror/OGG/ui/ui_item_pickup.ogg"
const DEFAULT_HURT: String = "res://assets/audio/lofi_horror/OGG/stingers/stinger_hit_low_01.ogg"
const DEFAULT_CUFF: String = "res://assets/audio/lofi_horror/OGG/objects/chain_rattle.ogg"
const DEFAULT_HEARTBEAT: String = "res://assets/audio/lofi_horror/OGG/presence/heartbeat_fast_single.ogg"

## Specific gun Foley slots left unassigned until dedicated shotgun rack/blast SFX are added.
@export var sfx_rack: AudioStream
@export var sfx_shot_live: AudioStream

@export var sfx_shot_blank: AudioStream
@export var sfx_shell_eject: AudioStream
@export var sfx_item_use: AudioStream
@export var sfx_hurt: AudioStream
@export var sfx_cuff: AudioStream
@export var sfx_heartbeat: AudioStream
@export var ambience_hum: AudioStream
@export var ambience_drone: AudioStream

var _players: Array[AudioStreamPlayer] = []
var _next_idx: int = 0
var _hum_player: AudioStreamPlayer
var _drone_player: AudioStreamPlayer
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_resolve_default_streams()

	for i in 6:
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		p.name = "SFX_%d" % i
		add_child(p)
		_players.append(p)

	_hum_player = _create_loop_player("AmbienceHum", ambience_hum, -16.0)
	_drone_player = _create_loop_player("AmbienceDrone", ambience_drone, -20.0)


func play_rack() -> void:
	_play_stream(sfx_rack, false, -2.0)


func play_shot_live() -> void:
	_play_stream(sfx_shot_live, false, 0.0)


func play_shot_blank() -> void:
	_play_stream(sfx_shot_blank, true, -3.0)


func play_shell_eject() -> void:
	_play_stream(sfx_shell_eject, true, -4.0)


func play_item_use() -> void:
	_play_stream(sfx_item_use, true, -4.0)


func play_hurt() -> void:
	_play_stream(sfx_hurt, false, -2.0)


func play_cuff() -> void:
	_play_stream(sfx_cuff, true, -4.0)


func play_heartbeat() -> void:
	_play_stream(sfx_heartbeat, false, -3.0)


func _resolve_default_streams() -> void:
	if sfx_shot_blank == null:
		sfx_shot_blank = load(DEFAULT_SHOT_BLANK) as AudioStream
	if sfx_shell_eject == null:
		sfx_shell_eject = load(DEFAULT_SHELL_EJECT) as AudioStream
	if sfx_item_use == null:
		sfx_item_use = load(DEFAULT_ITEM_USE) as AudioStream
	if sfx_hurt == null:
		sfx_hurt = load(DEFAULT_HURT) as AudioStream
	if sfx_cuff == null:
		sfx_cuff = load(DEFAULT_CUFF) as AudioStream
	if sfx_heartbeat == null:
		sfx_heartbeat = load(DEFAULT_HEARTBEAT) as AudioStream
	if ambience_hum == null:
		ambience_hum = load(DEFAULT_AMBIENCE_HUM) as AudioStream
	if ambience_drone == null:
		ambience_drone = load(DEFAULT_AMBIENCE_DRONE) as AudioStream


func _create_loop_player(node_name: String, stream: AudioStream, volume_db: float) -> AudioStreamPlayer:
	var p: AudioStreamPlayer = AudioStreamPlayer.new()
	p.name = node_name
	p.volume_db = volume_db
	add_child(p)
	if stream != null:
		if stream is AudioStreamOggVorbis:
			(stream as AudioStreamOggVorbis).loop = true
		p.stream = stream
		p.play()
	return p


func _play_stream(stream: AudioStream, pitch_jitter: bool, volume_db: float) -> void:
	if stream == null or _players.is_empty():
		return
	var p: AudioStreamPlayer = _players[_next_idx]
	_next_idx = (_next_idx + 1) % _players.size()
	p.stream = stream
	p.volume_db = volume_db
	p.pitch_scale = _rng.randf_range(0.94, 1.07) if pitch_jitter else 1.0
	p.play()
