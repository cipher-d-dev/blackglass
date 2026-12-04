class_name Store
extends RefCounted
## The courier's DATA wallet and what it buys: trick skills, gear, styles.
##
## Earning: a data shard pays 1 DATA the first time it is ever collected
## (shards already taken show as ghosts and pay nothing, so no farming);
## a level's first clear pays CLEAR_BONUS and its first S rank S_BONUS.
## Spending: in the store, or in the field: attempting a locked trick in its
## zone buys it on the spot. A REQUIRED trick the courier cannot afford is
## unlocked anyway ("field unlock"), so the story can never be blocked.
## Saved in Progress.SAVE_PATH; cached here so per-frame checks are cheap.

const CLEAR_BONUS := 3
const S_BONUS := 5

## id -> {name, kind ("skill" | "gear" | "style"), price, blurb, ...}
const ITEMS := {
	"skill_speed_vault": {"name": "SPEED VAULT", "kind": "skill", "price": 0, "trick": 0, "card": "speed_vault",
		"blurb": "Clear low cover without losing speed."},
	"skill_dive_roll": {"name": "DIVE ROLL", "kind": "skill", "price": 0, "trick": 2, "card": "dive_roll",
		"blurb": "Dive through narrow windows and roll out."},
	"skill_bar_swing": {"name": "BAR SWING", "kind": "skill", "price": 3, "trick": 3, "card": "bar_swing",
		"blurb": "Swing across gaps on overhead bars."},
	"skill_rail_grind": {"name": "RAIL GRIND", "kind": "skill", "price": 6, "trick": 4, "card": "rail_grind",
		"blurb": "Ride a rail at full speed."},
	"skill_wall_flip": {"name": "WALL FLIP", "kind": "skill", "price": 10, "trick": 1, "card": "wall_flip",
		"blurb": "Kick off a wall into a flip."},
	"gear_kinetic_boots": {"name": "KINETIC BOOTS", "kind": "gear", "price": 30, "icon": "boots",
		"blurb": "Jump again in mid-air."},
	"gear_jet_pack": {"name": "JET PACK", "kind": "gear", "price": 45, "icon": "jet",
		"blurb": "In the air, press and hold JUMP to thrust. Refuels on landing."},
	"gear_pulse_gauntlet": {"name": "PULSE GAUNTLET", "kind": "gear", "price": 20, "icon": "gauntlet",
		"blurb": "Pulse recharges faster and reaches further. Doubles kick damage in the fight with Hale."},
	"gear_shard_magnet": {"name": "SHARD MAGNET", "kind": "gear", "price": 15, "icon": "magnet",
		"blurb": "Data shards nearby fly to you."},
	"gear_jacket": {"name": "REINFORCED JACKET", "kind": "gear", "price": 25, "icon": "jacket",
		"blurb": "Take one more hit, in every level and the fight with Hale."},
	"style_shadow": {"name": "SHADOW", "kind": "style", "price": 0, "rim": Color(0.55, 0.85, 1.0, 0.0),
		"blurb": "Pure silhouette."},
	"style_cyan": {"name": "CYAN EDGE", "kind": "style", "price": 8, "rim": Color(0.45, 0.92, 1.0, 0.75),
		"blurb": "A cold rim of light."},
	"style_ember": {"name": "EMBER EDGE", "kind": "style", "price": 8, "rim": Color(1.0, 0.5, 0.25, 0.75),
		"blurb": "The foundry's glow."},
	"style_violet": {"name": "VIOLET EDGE", "kind": "style", "price": 8, "rim": Color(0.72, 0.5, 1.0, 0.75),
		"blurb": "Expressway neon."},
	"style_gold": {"name": "GOLD EDGE", "kind": "style", "price": 20, "rim": Color(1.0, 0.82, 0.4, 0.85),
		"blurb": "For couriers who never miss."},
}
const ORDER := ["skill_speed_vault", "skill_dive_roll", "skill_bar_swing", "skill_rail_grind", "skill_wall_flip",
	"gear_kinetic_boots", "gear_jet_pack", "gear_pulse_gauntlet", "gear_shard_magnet", "gear_jacket",
	"style_shadow", "style_cyan", "style_ember", "style_violet", "style_gold"]

## Tests and tools: treat everything as owned (and never write the save).
static var unlock_all: bool = false
## True while the Level 1 training run is coaching: every skill is free to
## use (nothing is granted or saved). Locks start once the player graduates.
static var training: bool = false

static var _loaded: bool = false
static var _balance: int = 0
static var _owned: Dictionary = {}
static var _off: Dictionary = {}       ## gear switched off in the store
static var _shards: Dictionary = {}    ## "level_id/ShardName" -> true
static var _bonus: Dictionary = {}     ## "level_id/clear", "level_id/S" -> true
static var _style: String = "style_shadow"


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	var cfg := ConfigFile.new()
	cfg.load(Progress.SAVE_PATH)
	_balance = int(cfg.get_value("store", "balance", 0))
	_owned = cfg.get_value("store", "owned", {})
	_off = cfg.get_value("store", "off", {})
	_shards = cfg.get_value("store", "shards", {})
	_bonus = cfg.get_value("store", "bonus", {})
	_style = str(cfg.get_value("store", "style", "style_shadow"))


static func _save() -> void:
	if unlock_all:
		return
	var cfg := ConfigFile.new()
	cfg.load(Progress.SAVE_PATH)
	cfg.set_value("store", "balance", _balance)
	cfg.set_value("store", "owned", _owned)
	cfg.set_value("store", "off", _off)
	cfg.set_value("store", "shards", _shards)
	cfg.set_value("store", "bonus", _bonus)
	cfg.set_value("store", "style", _style)
	cfg.save(Progress.SAVE_PATH)


## Forget the cache (after the save file is deleted, e.g. by tests).
static func reload() -> void:
	_loaded = false
	_load()


## The item's description, with how to use gear spelled out for the
## controls this device actually has.
static func blurb(id: String) -> String:
	var it: Dictionary = ITEMS.get(id, {})
	var touch := DisplayServer.is_touchscreen_available() or OS.has_feature("mobile")
	var buttons := GameSettings.control_scheme == "buttons"
	var jump := "press JUMP" if (buttons or not touch) else "swipe up"
	match id:
		"gear_jet_pack":
			return "Fly. Jump, then in the air %s again and keep %s to thrust. Refuels on landing. Lifts you over Hale's lasers and shockwaves." % [
				jump, "holding it" if (buttons or not touch) else "your finger down"]
		"gear_kinetic_boots":
			return "Jump again in mid-air: jump, then %s a second time." % jump
		"gear_pulse_gauntlet":
			return "Always on once bought. Pulse recharges faster and reaches further, and your kicks do double damage to Hale."
		"gear_jacket":
			return "Always on once bought. Take one more hit, in every level and the fight with Hale."
		"gear_shard_magnet":
			return "Always on once bought. Data shards nearby fly to you."
	return String(it.get("blurb", ""))


static func balance() -> int:
	_load()
	return _balance


static func price(id: String) -> int:
	return int(ITEMS.get(id, {}).get("price", 0))


static func owns(id: String) -> bool:
	_load()
	return unlock_all or (training and id.begins_with("skill_")) or price(id) == 0 or _owned.has(id)


## Owned gear that the courier has switched on.
## Tests only: force gear on or off without touching the save.
static var debug_equip: Dictionary = {}


static func equipped(id: String) -> bool:
	if debug_equip.has(id):
		return bool(debug_equip[id])
	return owns(id) and not _off.has(id)


static func set_equipped(id: String, on: bool) -> void:
	_load()
	if on:
		_off.erase(id)
	else:
		_off[id] = true
	_save()


static func can_afford(id: String) -> bool:
	return balance() >= price(id)


## Buy from the store. Returns true if it is now owned.
static func buy(id: String) -> bool:
	_load()
	if owns(id):
		return true
	if _balance < price(id):
		return false
	_balance -= price(id)
	_owned[id] = true
	_save()
	return true


## Unlock without paying (a required trick the courier couldn't afford).
static func grant(id: String) -> void:
	_load()
	_owned[id] = true
	_save()


static func skill_for_trick(trick: int) -> String:
	for id in ITEMS:
		if ITEMS[id].kind == "skill" and int(ITEMS[id].trick) == trick:
			return id
	return ""


## Field purchase when a locked trick is attempted. Returns "bought",
## "field" (required, unaffordable: granted free), or "need" (optional,
## unaffordable: nothing happens).
static func field_unlock(id: String, required: bool) -> String:
	if owns(id):
		return "owned"
	if buy(id):
		return "bought"
	if required:
		grant(id)
		return "field"
	return "need"


## A shard was collected. Pays (and returns) 1 the first time ever.
static func collect_shard(level_id: String, shard: String) -> int:
	_load()
	var key := level_id + "/" + shard
	if _shards.has(key):
		return 0
	_shards[key] = true
	_balance += 1
	_save()
	return 1


static func shard_known(level_id: String, shard: String) -> bool:
	_load()
	return _shards.has(level_id + "/" + shard)


## Level finished: first-clear and first-S bonuses. Returns DATA paid.
static func reward_level(level_id: String, rank: String) -> int:
	_load()
	var paid := 0
	if not _bonus.has(level_id + "/clear"):
		_bonus[level_id + "/clear"] = true
		paid += CLEAR_BONUS
	# First clear on medium / hard pays extra.
	var dk := level_id + "/clear_" + GameSettings.difficulty
	if GameSettings.difficulty != "easy" and not _bonus.has(dk):
		_bonus[dk] = true
		paid += 2 if GameSettings.difficulty == "medium" else 5
	if rank == "S" and not _bonus.has(level_id + "/S"):
		_bonus[level_id + "/S"] = true
		paid += S_BONUS
	_balance += paid
	_save()
	return paid


static func style() -> String:
	_load()
	return _style if owns(_style) else "style_shadow"


static func set_style(id: String) -> void:
	_load()
	if owns(id) and ITEMS.get(id, {}).get("kind", "") == "style":
		_style = id
		_save()


static func rim_color() -> Color:
	return ITEMS[style()].rim
