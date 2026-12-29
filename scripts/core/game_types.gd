class_name GameTypes
extends RefCounted
## Core enums, constants, and round configuration helpers for tabletop horror roulette.

enum TurnOwner {
	PLAYER = 0,
	DEALER = 1,
}

enum ShellType {
	BLANK = 0,
	LIVE = 1,
}

enum ItemType {
	MAGNIFYING_GLASS = 0,
	HANDCUFFS = 1,
	HAND_SAW = 2,
	BEER = 3,
	CIGARETTES = 4,
}

enum ShootTarget {
	PLAYER = 0,
	DEALER = 1,
}

enum RoundPhase {
	IDLE = 0,
	SHELL_REVEAL = 1,
	PLAYER_TURN = 2,
	DEALER_TURN = 3,
	ACTION_LOCKED = 4,
	ROUND_OVER = 5,
	MATCH_OVER = 6,
}

enum MatchResult {
	NONE = 0,
	PLAYER_WIN = 1,
	PLAYER_LOSS = 2,
}

const MAX_ITEMS_PER_SIDE: int = 8
const SUDDEN_DEATH_THRESHOLD: int = 2
const TOTAL_ROUNDS: int = 3


static func other_owner(actor: TurnOwner) -> TurnOwner:
	return TurnOwner.DEALER if actor == TurnOwner.PLAYER else TurnOwner.PLAYER


static func target_to_owner(target: ShootTarget) -> TurnOwner:
	return TurnOwner.PLAYER if target == ShootTarget.PLAYER else TurnOwner.DEALER


static func owner_to_target(actor: TurnOwner) -> ShootTarget:
	return ShootTarget.PLAYER if actor == TurnOwner.PLAYER else ShootTarget.DEALER


static func get_round_config(round_number: int) -> Dictionary:
	match round_number:
		1:
			return {
				"round": 1,
				"max_hp": 2,
				"items_per_load": 0,
				"has_sudden_death": false,
			}
		2:
			return {
				"round": 2,
				"max_hp": 4,
				"items_per_load": 2,
				"has_sudden_death": false,
			}
		_:
			return {
				"round": 3,
				"max_hp": 6,
				"items_per_load": 4,
				"has_sudden_death": true,
			}


static func all_item_types() -> Array[ItemType]:
	return [
		ItemType.MAGNIFYING_GLASS,
		ItemType.HANDCUFFS,
		ItemType.HAND_SAW,
		ItemType.BEER,
		ItemType.CIGARETTES,
	]


static func item_display_name(item: ItemType) -> String:
	match item:
		ItemType.MAGNIFYING_GLASS:
			return "Magnifying Glass"
		ItemType.HANDCUFFS:
			return "Handcuffs"
		ItemType.HAND_SAW:
			return "Hand Saw"
		ItemType.BEER:
			return "Beer"
		ItemType.CIGARETTES:
			return "Cigarettes"
	return "Unknown"


static func item_description(item: ItemType) -> String:
	match item:
		ItemType.MAGNIFYING_GLASS:
			return "Peek at the current shell in the chamber."
		ItemType.HANDCUFFS:
			return "Skip the opponent's next turn."
		ItemType.HAND_SAW:
			return "Deal 2 damage on the next shot."
		ItemType.BEER:
			return "Rack and eject the current shell."
		ItemType.CIGARETTES:
			return "Restore 1 charge (disabled in sudden death)."
	return ""
