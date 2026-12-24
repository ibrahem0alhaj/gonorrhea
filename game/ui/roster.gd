extends RefCounted
## Only presentation data belongs here. Slots, locks and durations come from the game.

const Skill := preload("res://combat/signature_skill.gd")
const MODES := {
	&"receipts": ["Receipts", "Team kills", "16 kills", "2:00"],
	&"left_on_read": ["Left on Read", "Free-for-all", "8 kills", "1:30"],
	&"hotspot": ["Hotspot", "Zone control", "35 points", "2:00"],
}
# Role, signature, short instructions, accent. No final portraits required.
const CAST := {
	&"ibrahim": ["Recon", "Ping", "Mark the nearest enemy within 20 m. Your team hears three sonar pings.", Color("#53e5ea")],
	&"akeel": ["Defense", "Credit Limit", "Gain a 30 HP shield for 3.5 seconds.", Color("#ffce50")],
	&"bajunaid": ["Close burst", "Warranty Void", "Hit and push enemies in a narrow cone ahead.", Color("#b7e369")],
	&"omar": ["Sustain", "Family Meal", "Heal up to 40 HP over 4 seconds. Taking a hit interrupts the meal.", Color("#ffa569")],
	&"weezly": ["Chase", "Sole Mate", "Run faster for 3 seconds. Your first shove pushes farther.", Color("#ff91c4")],
	&"muath": ["Rescue", "Trust Me, Bro", "Restore up to 35 HP to a nearby ally or 22 HP to yourself.", Color("#63e2aa")],
	&"adham": ["Area control", "Ayran Spill", "Spill a slowing puddle ahead of you. It lasts 4 seconds.", Color("#ff967e")],
	&"osama": ["Misdirection", "Outfit Change", "Blink forward up to 5 metres and leave a decoy behind.", Color("#c79aff")],
	&"meshari": ["Displacement", "Parking Assist", "Charge straight ahead, damaging and pushing enemies aside.", Color("#79b7ff")],
	&"abdulaziz": ["Zone burst", "Voice Note", "Mark an area ahead. After a short delay, blast enemies inside.", Color("#d2ec67")],
}


# Each visual prop uses the same shove action and reach.
const GEAR := {
	&"ibrahim": "KEYBOARD", &"akeel": "GOLD CARD", &"bajunaid": "TAPE ROLL",
	&"omar": "DRUMSTICK", &"weezly": "HIGH-TOP", &"muath": "MED BAG",
	&"adham": "KEBAB", &"osama": "FOLDING FAN", &"meshari": "WHEEL", &"abdulaziz": "MIC",
}


static func cooldown(kit: StringName) -> float:
	return Skill.KITS.get(kit, {}).get("cooldown", 0.0)
