extends Node
## A drives this node on the host, after stepping each registered pawn.

## Public skill events use kind "skill" and value {kit, phase}. Meshari also
## carries direction, duration on windup/rush, and reason on end.
signal action_event(event: GameEvent)
## Route exclusively to this slot, including a host-local caster. Never broadcast.
## scan_marker uses target and fixed world position with value.duration seconds
## from host_tick. scan_clear removes all current marks from this source.
signal private_action_event(recipient_slot: int, event: GameEvent)

const Pawn := preload("res://combat/pawn.gd")
const SignatureSkill := preload("res://combat/signature_skill.gd")
const Router := preload("res://combat/ibrahim_kit.gd")
const Chef := preload("res://combat/omar_kit.gd")
const Weezly := preload("res://combat/weezly_kit.gd")
const Adham := preload("res://combat/adham_kit.gd")
const Akeel := preload("res://combat/akeel_kit.gd")
const Aim := preload("res://combat/aim.gd")
const MAGAZINE := 18
const MAX_HP := 100.0
const FIRE_DAMAGE := 20.0
const FIRE_INTERVAL := 0.18
const FIRE_RANGE := 45.0
const RELOAD_TIME := 1.35
const MELEE_DAMAGE := 24.0
const MELEE_RANGE := 2.2
const MELEE_ARC_DOT := cos(deg_to_rad(50.0))
const MELEE_WINDUP := 0.12
const MELEE_COOLDOWN := 1.1
const MELEE_RECOVERY := 0.25
const MUZZLE_OFFSET := Vector3(0.23, 1.35, -0.20)
const TARGET_HEIGHT := Vector3(0, 0.9, 0)
const ACTIONS := InputFrame.Action.FIRE | InputFrame.Action.RELOAD | InputFrame.Action.MELEE | InputFrame.Action.SKILL | InputFrame.Action.ULTIMATE
const TRACE_MASK := GameContract.WORLD_LAYER | GameContract.PAWN_LAYER
const TIMERS: Array[StringName] = [&"fire", &"reload", &"melee", &"melee_windup", &"melee_recovery",
		&"outage", &"pinged", &"full_bars", &"no_signal", &"bloom", &"target_blocked", &"scorch"]
var practice := false
var round_entities: Node3D


class Combatant:
	var pawn: Pawn
	var skill := SignatureSkill.new()
	var last_action_sequence := -1
	var pending_actions := 0
	var firing := false
	var fan := false
	var volley := 0


class RoutedEvent:
	var event: GameEvent
	var recipient_slot: int
	var recipient: Combatant


var _combatants: Dictionary[int, Combatant] = {}
var _events: Array[RoutedEvent] = []
var _last_tick := -1
var _next_event_id := 1


static func capacity(kit: StringName) -> int:
	match kit:
		&"ibrahim": return Router.CELLS
		&"omar": return Chef.PORTIONS
		&"adham": return Adham.CAPACITY
		&"akeel": return Akeel.CAPACITY
		&"weezly": return Weezly.CAPACITY
		_: return MAGAZINE


static func reload_time(kit: StringName) -> float:
	match kit:
		&"ibrahim": return Router.RELOAD
		&"omar": return Chef.RELOAD
		&"adham": return Adham.RELOAD
		&"akeel": return Akeel.RELOAD
		&"weezly": return Weezly.RELOAD
		_: return RELOAD_TIME


func hold_fire(slot: int, held: bool, secondary := false, ultimate := false, cancel_charge := false) -> void:
	if multiplayer.is_server() and _combatants.has(slot):
		var player := _combatants[slot]
		player.firing = held
		if player.pawn._state.kit == &"akeel":
			player.fan = secondary
			player.skill.cards.holding_ultimate = ultimate
		elif player.pawn._state.kit == &"adham":
			player.skill.skewers.holding = secondary and not cancel_charge
			player.skill.skewers.abort_charge = cancel_charge


func register_pawn(pawn: Pawn) -> bool:
	if not multiplayer.is_server():
		return false
	var slot := pawn._state.slot
	if slot < 0 or slot >= GameContract.MAX_PLAYERS or _combatants.has(slot):
		return false
	var combatant := Combatant.new()
	combatant.pawn = pawn
	_combatants[slot] = combatant
	pawn.host_combat = true
	pawn._state.hp = GameContract.max_health(pawn._state.kit)
	pawn._state.ammo = capacity(pawn._state.kit)
	for timer in TIMERS:
		pawn._state.cooldowns.erase(timer)
	pawn._state.cooldowns.erase(&"shove_active")
	pawn._state.cooldowns.erase(&"shove_immunity")
	pawn._state.cooldowns.erase(&"charge_windup")
	pawn._state.cooldowns.erase(&"charge_active")
	return true


func unregister_pawn(slot: int) -> void:
	if not multiplayer.is_server() or not _combatants.has(slot):
		return
	var pawn := _combatants[slot].pawn
	if is_instance_valid(pawn):
		_combatants[slot].skill.cancel(self, pawn)
		pawn.host_combat = false
	_combatants.erase(slot)


## The caller validates peer ownership and session. Use the reliable action
## sequence, independently of InputFrame.seq used for motion snapshots.
func submit_actions(slot: int, sequence: int, pressed: int) -> bool:
	if not multiplayer.is_server() or not _combatants.has(slot):
		return false
	var combatant := _combatants[slot]
	var actions := pressed & ACTIONS
	if actions == 0 or sequence <= combatant.last_action_sequence or sequence > 2147483647:
		return false
	combatant.last_action_sequence = sequence
	combatant.pending_actions |= actions
	return true


func step(host_tick: int, delta: float) -> void:
	if not multiplayer.is_server() or host_tick <= _last_tick or delta <= 0.0:
		return
	_last_tick = host_tick
	for slot in _combatants.keys():
		var combatant := _combatants[slot]
		if not is_instance_valid(combatant.pawn):
			_combatants.erase(slot)
			continue
		_advance(combatant, delta)
	for combatant: Combatant in _combatants.values():
		_update_spill_slow(combatant.pawn, delta)
	var events := _events
	_events = []
	for routed in events:
		if routed.recipient_slot < 0:
			action_event.emit(routed.event)
		elif routed.recipient != null and _combatants.get(routed.recipient_slot) == routed.recipient:
			private_action_event.emit(routed.recipient_slot, routed.event)


func _advance(combatant: Combatant, delta: float) -> void:
	var pawn := combatant.pawn
	var state := pawn._state
	var keyboard := state.kit == &"ibrahim"
	var bucket := state.kit == &"omar"
	var pouches := state.kit == &"weezly"
	var cards := state.kit == &"akeel"
	var grill := state.kit == &"adham"
	var skewers := combatant.skill.skewers
	var chef := combatant.skill.chef
	var timers := state.cooldowns
	if timers.has(&"ult_lock"):
		timers[&"ult_lock"] = maxf(0., timers[&"ult_lock"] - delta)
	state.transmitting = false
	var pressed := combatant.pending_actions
	combatant.pending_actions = 0
	var skill_busy := combatant.skill.step(self, pawn, delta)
	if state.hp <= 0.0:
		return
	if timers.get(&"scorch", 0.) > 0.:
		timers[&"sizzle"] -= delta
		if timers[&"sizzle"] <= .00001:
			timers[&"sizzle"] += .5
			var owner: Combatant = _combatants.get(int(timers[&"chef"]))
			if owner and _is_enemy(owner.pawn, pawn):
				_damage(owner.pawn, pawn, 3., pawn.global_position + TARGET_HEIGHT)
				if state.hp <= 0.:
					return
	var buffet: bool = bucket and timers.get(&"buffet", 0.) > 0.
	var was_reloading: bool = timers.get(&"reload", 0.0) > 0.0
	var was_winding_up: bool = timers.get(&"melee_windup", 0.0) > 0.0
	for timer in TIMERS:
		var remaining := float(timers.get(timer, 0.0)) - delta
		timers[timer] = remaining if remaining > 0.00001 else 0.0
	if was_reloading and timers[&"reload"] == 0.0:
		state.ammo = capacity(state.kit)
		combatant.skill.on_refill(self, pawn)
	if was_winding_up and timers[&"melee_windup"] == 0.0:
		timers[&"melee_recovery"] = MELEE_RECOVERY
		if bucket:
			chef.finish_bucket(self, pawn)
		elif grill:
			skewers.sweep(self, pawn)
		else:
			_resolve_melee(pawn)
	if skill_busy or timers[&"melee_windup"] > 0.0 or timers[&"melee_recovery"] > 0.0:
		return
	if grill and pressed & InputFrame.Action.ULTIMATE:
		skewers.operate(self, pawn)
		return
	if cards and pressed & InputFrame.Action.ULTIMATE and combatant.skill.cards.leap(self, pawn):
		return
	if pouches and pressed & InputFrame.Action.ULTIMATE and combatant.skill.weezly.start_can(self, pawn):
		return
	if bucket and pressed & InputFrame.Action.ULTIMATE and chef.start_buffet(self, pawn):
		return
	if keyboard and pressed & InputFrame.Action.ULTIMATE and combatant.skill.router.begin_emp(self, pawn):
		return
	if pressed & InputFrame.Action.SKILL and combatant.skill.cast(self, pawn):
		if grill:
			skewers.lower(self, pawn)
		return
	if pressed & InputFrame.Action.MELEE and timers[&"melee"] == 0.0:
		if bucket:
			chef.start_bucket(self, pawn)
			return
		if keyboard:
			combatant.skill.router.contact(self, pawn, null)
		timers[&"melee"] = Weezly.SLAP_COOLDOWN if pouches else Akeel.SWIPE_COOLDOWN if cards else MELEE_COOLDOWN
		timers[&"melee_windup"] = Adham.SWEEP_WINDUP if grill else MELEE_WINDUP
		if grill:
			skewers.lower(self, pawn)
			timers[&"melee"] = Adham.SWEEP_COOLDOWN
		_record(&"melee", pawn, pawn.global_position)
	elif pressed & InputFrame.Action.RELOAD and state.ammo < capacity(state.kit) and timers[&"reload"] == 0.0:
		if grill:
			skewers.lower(self, pawn)
		_reload(combatant)
	elif grill and skewers.holding and timers[&"fire"] <= 0. and state.ammo > 0 and timers[&"reload"] == 0.:
		skewers.draw(self, pawn, delta)
	elif (pressed & InputFrame.Action.FIRE or combatant.fan or (grill and timers.has(&"skewer_charge")) \
			or ((keyboard or bucket or pouches or cards or grill) and combatant.firing)) and state.ammo > 0 and timers[&"reload"] == 0.:
		var disrupted: bool = timers.get(&"outage", 0.) > 0.
		var emit: bool = timers[&"fire"] <= 0.
		if emit:
			if not buffet:
				state.ammo -= Akeel.COST if cards else 1
			combatant.volley += 1
			var interval := Router.CELL_TIME if keyboard else FIRE_INTERVAL
			if bucket:
				interval = Chef.BUFFET_RATE if buffet else Chef.INTERVAL
			elif grill:
				interval = Adham.INTERVAL
			elif cards:
				interval = Akeel.INTERVAL
			elif pouches:
				interval = Weezly.INTERVAL
			timers[&"fire"] = interval / (Router.RATE if disrupted else 1.)
		if emit or keyboard:
			var spread := 0.
			if disrupted and timers.get(&"bloom", 0.) > 0.:
				spread = Router.SPREAD * (.6 if pawn.aiming else 1.)
			var angle := combatant.volley * 2.39996
			var offset := Vector2.from_angle(angle) * spread
			if grill:
				skewers.wind_up(self, pawn, offset)
			elif cards:
				combatant.skill.cards.deal(self, pawn, combatant.fan, offset)
			elif bucket:
				chef.toss(self, pawn, offset, buffet)
			elif pouches:
				combatant.skill.weezly.wind_up(self, pawn, offset)
			else:
				_fire(pawn, keyboard, emit, combatant, offset)
			if emit and disrupted:
				timers[&"bloom"] = .48
			# An empty hand or magazine starts the same refill as R.
			if state.ammo == 0:
				_reload(combatant)
	elif keyboard:
		combatant.skill.router.contact(self, pawn, null)


func _reload(combatant: Combatant) -> void:
	var pawn := combatant.pawn
	var state := pawn._state
	if state.kit == &"ibrahim":
		combatant.skill.router.contact(self, pawn, null)
	state.cooldowns[&"reload"] = reload_time(state.kit)
	_record(&"reload", pawn, pawn.global_position)


func _fire(pawn: Pawn, keyboard: bool, emit: bool, combatant: Combatant, spread: Vector2) -> void:
	var path := Aim.solution(pawn, Router.BEAM_RANGE if keyboard else FIRE_RANGE, spread)
	if path.blocked:
		if keyboard:
			combatant.skill.router.contact(self, pawn, null)
		else:
			_record(&"fire", pawn, path.from)
		return
	var hit: Dictionary = path.hit
	var end: Vector3 = path.end
	var target := hit.get("collider") as Pawn
	if emit and _is_enemy(pawn, target) and _blocked(target, end - path.from, hit.position):
		target = null
	if keyboard:
		pawn._state.transmitting = true
		pawn._state.beam_end = hit.get("position", end)
		if not emit:
			return
		combatant.skill.router.contact(self, pawn, target)
	else:
		_record(&"fire", pawn, hit.get("position", end))
	if _is_enemy(pawn, target):
		_damage(pawn, target, Router.DAMAGE if keyboard else FIRE_DAMAGE, hit.position)


func _resolve_melee(pawn: Pawn) -> void:
	var origin := pawn.global_position + TARGET_HEIGHT
	var closest: Pawn
	var closest_distance := MELEE_RANGE * MELEE_RANGE
	for combatant: Combatant in _combatants.values():
		var target := combatant.pawn
		if not _is_enemy(pawn, target):
			continue
		var center := target.global_position + TARGET_HEIGHT
		var offset := center - origin
		var distance := offset.length_squared()
		var horizontal := Vector3(offset.x, 0.0, offset.z).normalized()
		if distance > closest_distance or horizontal.dot(-pawn.global_basis.z) < MELEE_ARC_DOT:
			continue
		var hit := _trace(pawn, origin, center)
		if hit.get("collider") == target:
			closest = target
			closest_distance = distance
	if closest != null:
		if pawn._state.kit == &"weezly":
			_combatants[pawn._state.slot].skill.weezly.slap(self, pawn, closest)
			return
		if pawn._state.kit == &"akeel":
			closest.apply_shove(closest.global_position - pawn.global_position, Akeel.PUSH)
			_damage(pawn, closest, Akeel.SWIPE_DAMAGE, closest.global_position + TARGET_HEIGHT)
			return
		closest.apply_shove(closest.global_position - pawn.global_position)
		_damage(pawn, closest, MELEE_DAMAGE, closest.global_position + TARGET_HEIGHT)


func _is_enemy(source: Pawn, target: Pawn) -> bool:
	if not is_instance_valid(target) or target == source or target._state.hp <= 0.0:
		return false
	var slot := target._state.slot
	if not _combatants.has(slot) or _combatants[slot].pawn != target:
		return false
	return source._state.team == GameContract.TEAM_FFA or source._state.team != target._state.team


func _update_spill_slow(pawn: Pawn, delta: float) -> void:
	var timers := pawn._state.cooldowns
	timers.erase(&"ayran_slow")
	var inside := false
	for combatant: Combatant in _combatants.values():
		if _is_enemy(combatant.pawn, pawn) and combatant.skill.field.contains(pawn):
			inside = true
			break
	if not inside:
		timers.erase(&"ayran_dash_escape")
	elif pawn.dashed_this_step:
		timers[&"ayran_dash_escape"] = 1.0
	elif not timers.has(&"ayran_dash_escape"):
		# Snapshot marker, refreshed every tick while in any hostile spill.
		timers[&"ayran_slow"] = delta


# Only direct projectiles and beams call this. Melee, ground hazards and delayed
# damage keep their existing behavior behind the gold card.
func _blocked(target: Pawn, travel: Vector3, contact: Vector3) -> bool:
	return target._state.kit == &"akeel" and _combatants[target._state.slot].skill.cards.block(self, target, travel, contact)


func _damage(source: Pawn, target: Pawn, amount: float, position: Vector3, charge := true) -> void:
	_combatants[target._state.slot].skill.interrupt_meal(self, target)
	# Report only the health and shield actually lost, excluding overkill.
	var dealt := minf(amount, target._state.hp + target._state.shield)
	var absorbed := minf(target._state.shield, amount)
	target._state.shield -= absorbed
	target._state.hp = maxf(0.0, target._state.hp - (amount - absorbed))
	if charge and source._state.kit in [&"ibrahim", &"omar", &"weezly", &"akeel", &"adham"] and source._state.cooldowns.get(&"buffet", 0.) <= 0.:
		var cd := source._state.cooldowns
		cd[&"battery"] = minf(100., cd.get(&"battery", 0.) + dealt * .055)
	_record(&"hit", source, position, target._state.slot, dealt)
	if target._state.hp == 0.0:
		target._state.transmitting = false
		_combatants[target._state.slot].skill.cancel(self, target)
		_record(&"ko", source, position, target._state.slot)


# Combined hot sauce and hot skewers share a burn timer. Refresh duration
# without resetting the next tick or multiplying damage for overlapping burns.
func _burn(pawn: Pawn, target: Pawn) -> void:
	var cd := target._state.cooldowns
	if cd.get(&"scorch", 0.) <= 0.:
		cd[&"sizzle"] = .5
	cd[&"scorch"] = Chef.BURN_TIME
	cd[&"chef"] = float(pawn._state.slot)


func _clear_burn(pawn: Pawn) -> void:
	for entry in _combatants.values():
		var other: Pawn = entry.pawn
		if is_instance_valid(other) and other._state.cooldowns.get(&"chef", -1.) == pawn._state.slot:
			other._state.cooldowns.erase(&"scorch")
			other._state.cooldowns.erase(&"chef")
			other._state.cooldowns.erase(&"sizzle")


func _rescue_patient(source: Pawn, reach: float) -> Pawn:
	var best := source
	var best_missing := 0.0
	var best_distance := INF
	if source._state.team == GameContract.TEAM_FFA:
		return best
	var origin := source.global_position + TARGET_HEIGHT
	for combatant: Combatant in _combatants.values():
		var ally := combatant.pawn
		if not is_instance_valid(ally) or ally == source or ally._state.team != source._state.team:
			continue
		var missing := GameContract.max_health(ally._state.kit) - ally._state.hp
		var distance := source.global_position.distance_squared_to(ally.global_position)
		if ally._state.hp <= 0.0 or missing <= 0.0 or distance > reach * reach:
			continue
		if missing < best_missing or (missing == best_missing and distance > best_distance):
			continue
		if missing == best_missing and distance == best_distance and ally._state.slot > best._state.slot:
			continue
		if _trace(source, origin, ally.global_position + TARGET_HEIGHT).get("collider") == ally:
			best = ally
			best_missing = missing
			best_distance = distance
	return best


func _trace(pawn: Pawn, origin: Vector3, end: Vector3) -> Dictionary:
	return Aim.trace(pawn, origin, end)


func _record(kind: StringName, pawn: Pawn, position: Vector3, target: int = -1,
		value: Variant = null, recipient_slot: int = -1) -> void:
	var event := GameEvent.new()
	event.event_id = _next_event_id
	_next_event_id += 1
	event.host_tick = _last_tick
	event.kind = kind
	event.source = pawn._state.slot
	event.target = target
	event.position = position
	event.value = value
	var routed := RoutedEvent.new()
	routed.event = event
	routed.recipient_slot = recipient_slot
	if recipient_slot >= 0:
		routed.recipient = _combatants.get(recipient_slot)
	_events.append(routed)
