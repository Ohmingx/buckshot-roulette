class_name GameState
extends RefCounted
## Pure mutable state snapshot for a tabletop horror roulette match.

var round_number: int = 1
var phase: GameTypes.RoundPhase = GameTypes.RoundPhase.IDLE
var current_turn: GameTypes.TurnOwner = GameTypes.TurnOwner.PLAYER
var match_result: GameTypes.MatchResult = GameTypes.MatchResult.NONE

var player_hp: int = 2
var dealer_hp: int = 2
var player_max_hp: int = 2
var dealer_max_hp: int = 2
var player_sudden_death: bool = false
var dealer_sudden_death: bool = false

var player_items: Array[GameTypes.ItemType] = []
var dealer_items: Array[GameTypes.ItemType] = []

## -1 when nobody is cuffed; otherwise GameTypes.TurnOwner int value.
var cuffed_owner: int = -1
var sawed_active: bool = false

## Private peek memory from Magnifying Glass (-1 when none/cleared).
var last_peeked_owner: int = -1
var last_peeked_shell: int = -1

var chamber_live_remaining: int = 0
var chamber_blank_remaining: int = 0
var initial_live_count: int = 0
var initial_blank_count: int = 0
var load_index: int = 0


func get_hp(actor: GameTypes.TurnOwner) -> int:
	return player_hp if actor == GameTypes.TurnOwner.PLAYER else dealer_hp


func set_hp(actor: GameTypes.TurnOwner, value: int) -> void:
	if actor == GameTypes.TurnOwner.PLAYER:
		player_hp = maxi(0, mini(value, player_max_hp))
	else:
		dealer_hp = maxi(0, mini(value, dealer_max_hp))


func get_max_hp(actor: GameTypes.TurnOwner) -> int:
	return player_max_hp if actor == GameTypes.TurnOwner.PLAYER else dealer_max_hp


func is_sudden_death(actor: GameTypes.TurnOwner) -> bool:
	return player_sudden_death if actor == GameTypes.TurnOwner.PLAYER else dealer_sudden_death


func set_sudden_death(actor: GameTypes.TurnOwner, active: bool) -> void:
	if actor == GameTypes.TurnOwner.PLAYER:
		player_sudden_death = active
	else:
		dealer_sudden_death = active


func get_items(actor: GameTypes.TurnOwner) -> Array[GameTypes.ItemType]:
	return player_items if actor == GameTypes.TurnOwner.PLAYER else dealer_items


func clear_round_modifiers() -> void:
	cuffed_owner = -1
	sawed_active = false
	clear_peek()


func clear_peek() -> void:
	last_peeked_owner = -1
	last_peeked_shell = -1
