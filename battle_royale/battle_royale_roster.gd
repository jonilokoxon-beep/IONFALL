class_name BattleRoyaleRoster
extends RefCounted
## Server-owned survival roster. Unlike arena modes, eliminated players never respawn.
## The match host calls eliminate() after authoritative combat/environment damage.

enum State { LOBBY, ACTIVE, FINISHED }

var state: int = State.LOBBY
var player_ids: Array[int] = []
var alive_ids: Dictionary = {}
var placement_by_id: Dictionary = {}
var elimination_order: Array[int] = []
var winner_id: int = 0
var started_tick: int = -1
var ended_tick: int = -1


func setup(ids: Array[int]) -> bool:
	if state != State.LOBBY or ids.size() < 2:
		return false
	var unique: Dictionary = {}
	for id: int in ids:
		if id <= 0 or unique.has(id):
			return false
		unique[id] = true
	player_ids = ids.duplicate()
	alive_ids.clear()
	placement_by_id.clear()
	elimination_order.clear()
	winner_id = 0
	for id: int in player_ids:
		alive_ids[id] = true
	return true


func start(at_tick: int) -> bool:
	if state != State.LOBBY or player_ids.size() < 2:
		return false
	state = State.ACTIVE
	started_tick = maxi(at_tick, 0)
	return true


## Returns false for unknown players, repeat eliminations or calls outside an active match.
func eliminate(player_id: int, at_tick: int) -> bool:
	if state != State.ACTIVE or not alive_ids.has(player_id) or not bool(alive_ids[player_id]):
		return false
	alive_ids[player_id] = false
	elimination_order.append(player_id)
	placement_by_id[player_id] = maxi(1, remaining_players() + 1)
	if remaining_players() <= 1:
		for id: int in player_ids:
			if bool(alive_ids.get(id, false)):
				winner_id = id
				placement_by_id[id] = 1
				break
		state = State.FINISHED
		ended_tick = maxi(at_tick, started_tick)
	return true


func remaining_players() -> int:
	var count := 0
	for id: int in player_ids:
		if bool(alive_ids.get(id, false)):
			count += 1
	return count


func results() -> Dictionary:
	return {
		"state": state,
		"winner_id": winner_id,
		"remaining": remaining_players(),
		"placements": placement_by_id.duplicate(true),
		"elimination_order": elimination_order.duplicate(),
		"started_tick": started_tick,
		"ended_tick": ended_tick,
	}
