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
const DEFAULT_DOOR_SLAM: String = "res://assets/audio/lofi_horror/OGG/objects/door_slam_01.ogg"
const DEFAULT_LOCK_LATCH: String = "res://assets/audio/lofi_horror/OGG/objects/lock_latch_01.ogg"
const DEFAULT_LIGHT_BUZZ: String = "res://assets/audio/lofi_horror/OGG/objects/light_flicker_buzz.ogg"
const DEFAULT_PAPER_RUSTLE: String = "res://assets/audio/lofi_horror/OGG/objects/paper_rustle_note.ogg"
const DEFAULT_TYPE_TICK: String = "res://assets/audio/lofi_horror/OGG/ui/ui_click.ogg"
const DEFAULT_CRT_RELAY: String = "res://assets/audio/lofi_horror/OGG/ui/ui_confirm.ogg"
const DEFAULT_CRT_STATIC: String = "res://assets/audio/lofi_horror/OGG/ambience/amb_radio_static_loop.ogg"

## Specific gun Foley & custom intro Foley slots left unassigned until dedicated clips are added.
@export var sfx_rack: AudioStream
@export var sfx_shot_live: AudioStream
@export var sfx_pen_scratch: AudioStream
@export var sfx_deadbolt_heavy: AudioStream
@export var sfx_crt_startup_hum: AudioStream
@export var sfx_blood_splatter: AudioStream

@export var sfx_shot_blank: AudioStream
@export var sfx_shell_eject: AudioStream
@export var sfx_item_use: AudioStream
@export var sfx_hurt: AudioStream
@export var sfx_cuff: AudioStream
@export var sfx_heartbeat: AudioStream
@export var sfx_door_slam: AudioStream
@export var sfx_lock_latch: AudioStream
@export var sfx_light_buzz: AudioStream
@export var sfx_paper_rustle: AudioStream
@export var sfx_type_tick: AudioStream
@export var sfx_crt_relay: AudioStream
@export var ambience_static: AudioStream
@export var ambience_hum: AudioStream
@export var ambience_drone: AudioStream

var _players: Array[AudioStreamPlayer] = []
var _next_idx: int = 0
var _hum_player: AudioStreamPlayer
var _drone_player: AudioStreamPlayer
var _static_player: AudioStreamPlayer
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_resolve_default_streams()

	for i in 8:
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		p.name = "SFX_%d" % i
		add_child(p)
		_players.append(p)

	_hum_player = _create_loop_player("AmbienceHum", ambience_hum, -16.0)
	_drone_player = _create_loop_player("AmbienceDrone", ambience_drone, -20.0)
	_static_player = _create_loop_player("AmbienceCRTStatic", ambience_static, -24.0, false)


func _input(event: InputEvent) -> void:
	# Mobile browsers suspend WebAudio until the first user gesture; ensure ambience plays cleanly.
	if (event is InputEventScreenTouch or event is InputEventMouseButton or event is InputEventKey) and event.is_pressed():
		if _hum_player != null and _hum_player.stream != null and not _hum_player.playing:
			_hum_player.play()
		if _drone_player != null and _drone_player.stream != null and not _drone_player.playing:
			_drone_player.play()


func play_door_lock() -> void:
	var slam_clip: AudioStream = sfx_deadbolt_heavy if sfx_deadbolt_heavy != null else sfx_door_slam
	_play_stream(slam_clip, false, -3.0)
	get_tree().create_timer(0.24).timeout.connect(func() -> void:
		if is_inside_tree():
			_play_stream(sfx_lock_latch, false, -5.0)
	)


func play_light_flicker() -> void:
	_play_stream(sfx_light_buzz, false, -9.0)


func play_paper_rustle() -> void:
	_play_stream(sfx_paper_rustle, true, -7.0)


func play_type_tick() -> void:
	_play_stream(sfx_type_tick, true, -21.0)


func play_crt_relay() -> void:
	_play_stream(sfx_crt_relay, true, -11.0)


func play_sign_stamp() -> void:
	var scratch_clip: AudioStream = sfx_pen_scratch if sfx_pen_scratch != null else sfx_paper_rustle
	_play_stream(scratch_clip, false, -5.0)
	get_tree().create_timer(0.18).timeout.connect(func() -> void:
		if is_inside_tree():
			_play_stream(sfx_hurt, false, -7.0)
	)
	get_tree().create_timer(0.42).timeout.connect(func() -> void:
		if is_inside_tree():
			_play_stream(sfx_rack if sfx_rack != null else sfx_shell_eject, false, -6.0)
	)


func set_ambience_level(hum_db: float, drone_db: float) -> void:
	if _hum_player != null:
		_hum_player.volume_db = hum_db
	if _drone_player != null:
		_drone_player.volume_db = drone_db


func set_crt_static_active(active: bool) -> void:
	if _static_player == null:
		return
	var target_stream: AudioStream = sfx_crt_startup_hum if sfx_crt_startup_hum != null else ambience_static
	if active and target_stream != null:
		if target_stream is AudioStreamOggVorbis:
			(target_stream as AudioStreamOggVorbis).loop = true
		_static_player.stream = target_stream
		_static_player.play()
	else:
		_static_player.stop()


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


func play_blood_splatter() -> void:
	if sfx_blood_splatter != null:
		_play_stream(sfx_blood_splatter, true, -2.0)
	elif sfx_hurt != null:
		# Safe layered impact thud fallback when no dedicated splatter clip is assigned.
		var p: AudioStreamPlayer = _players[_next_idx]
		_next_idx = (_next_idx + 1) % _players.size()
		p.stream = sfx_hurt
		p.volume_db = -3.0
		p.pitch_scale = _rng.randf_range(0.72, 0.82)
		p.play()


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
	if sfx_door_slam == null:
		sfx_door_slam = load(DEFAULT_DOOR_SLAM) as AudioStream
	if sfx_lock_latch == null:
		sfx_lock_latch = load(DEFAULT_LOCK_LATCH) as AudioStream
	if sfx_light_buzz == null:
		sfx_light_buzz = load(DEFAULT_LIGHT_BUZZ) as AudioStream
	if sfx_paper_rustle == null:
		sfx_paper_rustle = load(DEFAULT_PAPER_RUSTLE) as AudioStream
	if sfx_type_tick == null:
		sfx_type_tick = load(DEFAULT_TYPE_TICK) as AudioStream
	if sfx_crt_relay == null:
		sfx_crt_relay = load(DEFAULT_CRT_RELAY) as AudioStream
	if ambience_static == null:
		ambience_static = load(DEFAULT_CRT_STATIC) as AudioStream
	if ambience_hum == null:
		ambience_hum = load(DEFAULT_AMBIENCE_HUM) as AudioStream
	if ambience_drone == null:
		ambience_drone = load(DEFAULT_AMBIENCE_DRONE) as AudioStream


func _create_loop_player(
	node_name: String,
	stream: AudioStream,
	volume_db: float,
	autoplay: bool = true
) -> AudioStreamPlayer:
	var p: AudioStreamPlayer = AudioStreamPlayer.new()
	p.name = node_name
	p.volume_db = volume_db
	add_child(p)
	if stream != null:
		if stream is AudioStreamOggVorbis:
			(stream as AudioStreamOggVorbis).loop = true
		p.stream = stream
		if autoplay:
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
