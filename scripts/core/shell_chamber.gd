class_name ShellChamber
extends RefCounted
## Manages the randomized live/blank shell queue in the shotgun chamber.

var _shells: Array[GameTypes.ShellType] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init() -> void:
	_rng.randomize()


func set_seed(seed_value: int) -> void:
	_rng.seed = seed_value


func randomize_rng() -> void:
	_rng.randomize()


func generate_load(round_number: int, load_index: int) -> Dictionary:
	var min_total: int = 2 if round_number == 1 else 3
	var max_total: int = 4 if round_number == 1 else (6 if load_index == 1 and round_number == 2 else 8)
	var total: int = _rng.randi_range(min_total, max_total)

	# Guarantee at least 1 live and 1 blank, balanced near half live.
	var max_live: int = total - 1
	var half: int = maxi(1, total / 2)
	var live_count: int = clampi(_rng.randi_range(maxi(1, half - 1), mini(max_live, half + 1)), 1, max_live)
	var blank_count: int = total - live_count

	var pool: Array[GameTypes.ShellType] = []
	for i in live_count:
		pool.append(GameTypes.ShellType.LIVE)
	for i in blank_count:
		pool.append(GameTypes.ShellType.BLANK)

	_shuffle_array(pool)
	_shells = pool
	return get_counts()


func load_explicit(shells: Array[GameTypes.ShellType]) -> Dictionary:
	_shells = shells.duplicate()
	return get_counts()


func is_empty() -> bool:
	return _shells.is_empty()


func remaining_count() -> int:
	return _shells.size()


func count_remaining(shell_type: GameTypes.ShellType) -> int:
	var count: int = 0
	for s in _shells:
		if s == shell_type:
			count += 1
	return count


func peek_next() -> int:
	if _shells.is_empty():
		return -1
	return int(_shells[0])


func pop_next() -> int:
	if _shells.is_empty():
		return -1
	var next_shell: GameTypes.ShellType = _shells.pop_front()
	return int(next_shell)


func get_counts() -> Dictionary:
	var live_count: int = count_remaining(GameTypes.ShellType.LIVE)
	var blank_count: int = count_remaining(GameTypes.ShellType.BLANK)
	return {
		"live": live_count,
		"blank": blank_count,
		"total": _shells.size(),
	}


func _shuffle_array(items: Array[GameTypes.ShellType]) -> void:
	for i in range(items.size() - 1, 0, -1):
		var j: int = _rng.randi_range(0, i)
		var tmp: GameTypes.ShellType = items[i]
		items[i] = items[j]
		items[j] = tmp
