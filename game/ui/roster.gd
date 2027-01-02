extends RefCounted
## Only presentation data belongs here. Slots, locks and durations come from the game.

const Skill := preload("res://combat/signature_skill.gd")
const MODES := {
	&"receipts": ["Team Deathmatch", "16 kills", "16 kills", "2:00"],
	&"left_on_read": ["Free For All", "8 kills", "8 kills", "1:30"],
	&"hotspot": ["King of the Hill", "35 points", "35 points", "2:00"],
}
# Role, signature, short instructions, accent. No final portraits required.
const CAST := {
	&"ibrahim": ["Recon", "Ping", "Mark the nearest enemy within 20 m. Your team hears three pings.", Color("#53e5ea")],
	&"akeel": ["Duelist", "Credit Limit", "Block frontal shots for 2 seconds, then launch the gold card.", Color("#ffce50")],
	&"bajunaid": ["Close burst", "Warranty Void", "Hit and push enemies in a narrow cone ahead.", Color("#b7e369")],
	&"omar": ["Sustain", "Hot Sauce", "Coat throws for 6s to burn enemies and leave a trail of sauce.", Color("#ffa569")],
	&"weezly": ["Combo", "Pop Off", "Pop every pouch you’ve stuck to enemies for 16 damage each.", Color("#ff6398")],
	&"muath": ["Rescue", "Trust Me, Bro", "Restore up to 35 HP to a nearby ally or 22 HP to yourself.", Color("#63e2aa")],
	&"adham": ["Area control", "Ayran Spill", "Spill ayran ahead. Enemies slip and move 30% slower for up to 4 s.", Color("#ff812b")],
	&"osama": ["Misdirection", "Outfit Change", "Blink forward up to 5 metres and leave a decoy behind.", Color("#c79aff")],
	&"meshari": ["Displacement", "Parking Assist", "Charge straight ahead, damaging and pushing enemies aside.", Color("#79b7ff")],
	&"abdulaziz": ["Zone burst", "Voice Note", "Mark an area ahead. After a short delay, blast enemies inside.", Color("#d2ec67")],
}


# Short names for the melee slot.
const GEAR := {
	&"ibrahim": "KEYBOARD", &"akeel": "CARD DECLINED", &"bajunaid": "TAPE ROLL",
	&"omar": "BUCKET", &"weezly": "DOUBLE SLAP", &"muath": "MED BAG",
	&"adham": "SKEWER SWEEP", &"osama": "FOLDING FAN", &"meshari": "WHEEL", &"abdulaziz": "MIC",
}


static func name_for(kit: StringName) -> String:
	return "Omer" if kit == &"omar" else str(kit).capitalize()


static func cooldown(kit: StringName) -> float:
	return Skill.KITS.get(kit, {}).get("cooldown", 0.0)
