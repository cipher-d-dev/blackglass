class_name Health
extends Node
## Hit points with a short invulnerability window after each hit.
## Owners call damage(); listeners react to the signals.

signal damaged(amount: int, remaining: int)
signal died
signal restored(value: int)

@export var max_hp: int = 3
@export var invulnerable_time: float = 1.0

var hp: int
var _invuln: float = 0.0
var _since_hit: float = INF


func _ready() -> void:
	hp = max_hp


func _physics_process(delta: float) -> void:
	_invuln = maxf(_invuln - delta, 0.0)
	_since_hit += delta


func is_invulnerable() -> bool:
	return _invuln > 0.0


func is_dead() -> bool:
	return hp <= 0


## Returns true if the hit landed.
func damage(amount: int = 1) -> bool:
	if amount <= 0 or is_dead() or is_invulnerable():
		return false
	hp = maxi(hp - amount, 0)
	_invuln = invulnerable_time
	_since_hit = 0.0
	damaged.emit(amount, hp)
	if hp == 0:
		died.emit()
	return true


## A fall (medium / hard): always costs a life, whatever the invulnerability.
## Returns true if it was the last one.
func fall_damage() -> bool:
	if is_dead():
		return true
	hp = maxi(hp - 1, 0)
	_since_hit = 0.0
	damaged.emit(1, hp)
	if hp == 0:
		died.emit()
		return true
	return false


## True during the post-hit invulnerability window (for the hurt blink),
## not during invulnerability granted by tricks or respawns.
func recently_hit() -> bool:
	return _since_hit < invulnerable_time


func restore() -> void:
	hp = max_hp
	_invuln = 0.0
	_since_hit = INF
	restored.emit(hp)


## Give back `amount` hit points (capped at max_hp).
func heal(amount: int = 1) -> void:
	if hp >= max_hp:
		return
	hp = mini(hp + amount, max_hp)
	restored.emit(hp)


## Grace period with no damage (e.g. right after a respawn).
func grant_invulnerability(seconds: float) -> void:
	_invuln = maxf(_invuln, seconds)
