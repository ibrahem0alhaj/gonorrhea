extends RefCounted
## Explicit dependencies keep every clip resident and available in exported packs.
## Loop regions are sample-accurate WAV import settings. No runtime file scanning.

const MUSIC := {
	&"lobby": preload("res://assets/audio/music/lobby.wav"),
	&"match": preload("res://assets/audio/music/match.wav"),
	&"menu": preload("res://assets/audio/music/menu.wav"),
	&"overtime": preload("res://assets/audio/music/overtime.wav"),
	&"practice": preload("res://assets/audio/music/practice.wav"),
	&"results": preload("res://assets/audio/music/results.wav"),
}

const AMBIENCE := {
	&"arcade": preload("res://assets/audio/ambience/arcade.wav"),
	&"atrium": preload("res://assets/audio/ambience/atrium.wav"),
	&"atrium_night": preload("res://assets/audio/ambience/atrium_night.wav"),
	&"citadel": preload("res://assets/audio/ambience/citadel.wav"),
	&"library": preload("res://assets/audio/ambience/library.wav"),
	&"port_day": preload("res://assets/audio/ambience/port_day.wav"),
	&"port_night": preload("res://assets/audio/ambience/port_night.wav"),
	&"quay": preload("res://assets/audio/ambience/quay.wav"),
	&"simulation": preload("res://assets/audio/ambience/simulation.wav"),
	&"souk": preload("res://assets/audio/ambience/souk.wav"),
}

const SFX := {
	# Recorded card, coin and metal foley. See docs/AKEEL_AUDIO.txt.
	&"card_deal1": preload("res://assets/audio/sfx/akeel/deal1.wav"),
	&"card_deal2": preload("res://assets/audio/sfx/akeel/deal2.wav"),
	&"card_deal3": preload("res://assets/audio/sfx/akeel/deal3.wav"),
	&"card_fan": preload("res://assets/audio/sfx/akeel/fan.wav"),
	&"card_shuffle": preload("res://assets/audio/sfx/akeel/shuffle.wav"),
	&"card_guard": preload("res://assets/audio/sfx/akeel/guard.wav"),
	&"card_deflect": preload("res://assets/audio/sfx/akeel/deflect.wav"),
	&"card_cashback": preload("res://assets/audio/sfx/akeel/cashback.wav"),
	&"card_decline": preload("res://assets/audio/sfx/akeel/decline.wav"),
	&"card_strike": preload("res://assets/audio/sfx/akeel/strike.wav"),
	&"card_counter": preload("res://assets/audio/sfx/akeel/counter.wav"),
	&"card_royal": preload("res://assets/audio/sfx/akeel/royal.wav"),

	# Weezly's field recordings and foley. See docs/AUDIO.md for sources.
	&"flick1": preload("res://assets/audio/sfx/weezly/flick1.wav"),
	&"flick2": preload("res://assets/audio/sfx/weezly/flick2.wav"),
	&"flick3": preload("res://assets/audio/sfx/weezly/flick3.wav"),
	&"heave": preload("res://assets/audio/sfx/weezly/heave.wav"),
	&"pop_off": preload("res://assets/audio/sfx/weezly/pop_off.wav"),
	&"refill_tin": preload("res://assets/audio/sfx/weezly/refill_tin.wav"),
	&"restock": preload("res://assets/audio/sfx/weezly/restock.wav"),
	&"slap": preload("res://assets/audio/sfx/weezly/slap.wav"),
	&"spillout": preload("res://assets/audio/sfx/weezly/spillout.wav"),
	&"squeeze": preload("res://assets/audio/sfx/weezly/squeeze.wav"),
	&"stick1": preload("res://assets/audio/sfx/weezly/stick1.wav"),
	&"stick2": preload("res://assets/audio/sfx/weezly/stick2.wav"),
	&"tin_land": preload("res://assets/audio/sfx/weezly/tin_land.wav"),

	&"ability_end": preload("res://assets/audio/sfx/ability_end.wav"),
	&"aim": preload("res://assets/audio/sfx/aim.wav"),
	&"bars": preload("res://assets/audio/sfx/bars.wav"),
	&"beam": preload("res://assets/audio/sfx/beam.wav"),
	&"blink": preload("res://assets/audio/sfx/blink.wav"),
	&"board": preload("res://assets/audio/sfx/board.wav"),
	&"bonk": preload("res://assets/audio/sfx/bonk.wav"),
	&"boot": preload("res://assets/audio/sfx/boot.wav"),
	&"bucket": preload("res://assets/audio/sfx/bucket.wav"),
	&"buffet": preload("res://assets/audio/sfx/buffet.wav"),
	&"burst": preload("res://assets/audio/sfx/burst.wav"),
	&"cancel": preload("res://assets/audio/sfx/cancel.wav"),
	&"charge_rush": preload("res://assets/audio/sfx/charge_rush.wav"),
	&"charge_stop": preload("res://assets/audio/sfx/charge_stop.wav"),
	&"charge_tell": preload("res://assets/audio/sfx/charge_tell.wav"),
	&"clack": preload("res://assets/audio/sfx/clack.wav"),
	&"clock": preload("res://assets/audio/sfx/clock.wav"),
	&"countdown": preload("res://assets/audio/sfx/countdown.wav"),
	&"crunch": preload("res://assets/audio/sfx/crunch.wav"),
	&"danger": preload("res://assets/audio/sfx/danger.wav"),
	&"dash": preload("res://assets/audio/sfx/dash.wav"),
	&"decoy": preload("res://assets/audio/sfx/decoy.wav"),
	&"disrupted": preload("res://assets/audio/sfx/disrupted.wav"),
	&"down": preload("res://assets/audio/sfx/down.wav"),
	&"draw": preload("res://assets/audio/sfx/draw.wav"),
	&"dry": preload("res://assets/audio/sfx/dry.wav"),
	&"emp": preload("res://assets/audio/sfx/emp.wav"),
	&"finish": preload("res://assets/audio/sfx/finish.wav"),
	&"foam1": preload("res://assets/audio/sfx/foam1.wav"),
	&"foam2": preload("res://assets/audio/sfx/foam2.wav"),
	&"foam3": preload("res://assets/audio/sfx/foam3.wav"),
	&"glitter": preload("res://assets/audio/sfx/glitter.wav"),
	&"go": preload("res://assets/audio/sfx/go.wav"),
	&"heal": preload("res://assets/audio/sfx/heal.wav"),
	&"impact": preload("res://assets/audio/sfx/impact.wav"),
	&"join": preload("res://assets/audio/sfx/join.wav"),
	&"key_down": preload("res://assets/audio/sfx/key_down.wav"),
	&"key_up": preload("res://assets/audio/sfx/key_up.wav"),
	&"leave": preload("res://assets/audio/sfx/leave.wav"),
	&"lose_round": preload("res://assets/audio/sfx/lose_round.wav"),
	&"magazine": preload("res://assets/audio/sfx/magazine.wav"),
	&"marked": preload("res://assets/audio/sfx/marked.wav"),
	&"meal": preload("res://assets/audio/sfx/meal.wav"),
	&"no_signal": preload("res://assets/audio/sfx/no_signal.wav"),
	&"pick": preload("res://assets/audio/sfx/pick.wav"),
	&"ping": preload("res://assets/audio/sfx/ping.wav"),
	&"plug": preload("res://assets/audio/sfx/plug.wav"),
	&"pulse": preload("res://assets/audio/sfx/pulse.wav"),
	&"ready": preload("res://assets/audio/sfx/ready.wav"),
	&"ready_skill": preload("res://assets/audio/sfx/ready_skill.wav"),
	&"ready_ult": preload("res://assets/audio/sfx/ready_ult.wav"),
	&"record": preload("res://assets/audio/sfx/record.wav"),
	&"refill": preload("res://assets/audio/sfx/refill.wav"),
	&"rescue": preload("res://assets/audio/sfx/rescue.wav"),
	&"respawn": preload("res://assets/audio/sfx/respawn.wav"),
	&"rush": preload("res://assets/audio/sfx/rush.wav"),
	&"sauce": preload("res://assets/audio/sfx/sauce.wav"),
	&"scan": preload("res://assets/audio/sfx/scan.wav"),
	&"scorch": preload("res://assets/audio/sfx/scorch.wav"),
	&"score": preload("res://assets/audio/sfx/score.wav"),
	&"share": preload("res://assets/audio/sfx/share.wav"),
	&"shield": preload("res://assets/audio/sfx/shield.wav"),
	&"shield_end": preload("res://assets/audio/sfx/shield_end.wav"),
	&"shoulder": preload("res://assets/audio/sfx/shoulder.wav"),
	&"shove": preload("res://assets/audio/sfx/shove.wav"),
	&"sizzle": preload("res://assets/audio/sfx/sizzle.wav"),
	&"slow": preload("res://assets/audio/sfx/slow.wav"),
	&"spill": preload("res://assets/audio/sfx/spill.wav"),
	&"sudden": preload("res://assets/audio/sfx/sudden.wav"),
	&"tag": preload("res://assets/audio/sfx/tag.wav"),
	&"tape": preload("res://assets/audio/sfx/tape.wav"),
	&"target": preload("res://assets/audio/sfx/target.wav"),
	&"toss": preload("res://assets/audio/sfx/toss.wav"),
	&"toss2": preload("res://assets/audio/sfx/toss2.wav"),
	&"toss3": preload("res://assets/audio/sfx/toss3.wav"),
	&"ui_back": preload("res://assets/audio/sfx/ui_back.wav"),
	&"ui_confirm": preload("res://assets/audio/sfx/ui_confirm.wav"),
	&"ui_error": preload("res://assets/audio/sfx/ui_error.wav"),
	&"ui_focus": preload("res://assets/audio/sfx/ui_focus.wav"),
	&"ui_open": preload("res://assets/audio/sfx/ui_open.wav"),
	&"ui_press": preload("res://assets/audio/sfx/ui_press.wav"),
	&"ui_slider": preload("res://assets/audio/sfx/ui_slider.wav"),
	&"ui_toggle": preload("res://assets/audio/sfx/ui_toggle.wav"),
	&"win_round": preload("res://assets/audio/sfx/win_round.wav"),
	&"zone_contest": preload("res://assets/audio/sfx/zone_contest.wav"),
	&"zone_enemy": preload("res://assets/audio/sfx/zone_enemy.wav"),
	&"zone_open": preload("res://assets/audio/sfx/zone_open.wav"),
	&"zone_own": preload("res://assets/audio/sfx/zone_own.wav"),
}

const SNEAKERS := [
	preload("res://assets/audio/sfx/sneakers/sneaker1.wav"),
	preload("res://assets/audio/sfx/sneakers/sneaker2.wav"),
	preload("res://assets/audio/sfx/sneakers/sneaker3.wav"),
	preload("res://assets/audio/sfx/sneakers/sneaker4.wav"),
	preload("res://assets/audio/sfx/sneakers/sneaker5.wav"),
	preload("res://assets/audio/sfx/sneakers/sneaker6.wav"),
	preload("res://assets/audio/sfx/sneakers/sneaker7.wav"),
	preload("res://assets/audio/sfx/sneakers/sneaker8.wav"),
]

const STONE := [
	preload("res://assets/audio/sfx/motion/stone1.wav"),
	preload("res://assets/audio/sfx/motion/stone2.wav"),
	preload("res://assets/audio/sfx/motion/stone3.wav"),
	preload("res://assets/audio/sfx/motion/stone4.wav"),
	preload("res://assets/audio/sfx/motion/stone5.wav"),
	preload("res://assets/audio/sfx/motion/stone6.wav"),
	preload("res://assets/audio/sfx/motion/stone7.wav"),
	preload("res://assets/audio/sfx/motion/stone8.wav"),
]

const RUN := [
	preload("res://assets/audio/sfx/motion/run1.wav"),
	preload("res://assets/audio/sfx/motion/run2.wav"),
	preload("res://assets/audio/sfx/motion/run3.wav"),
	preload("res://assets/audio/sfx/motion/run4.wav"),
	preload("res://assets/audio/sfx/motion/run5.wav"),
	preload("res://assets/audio/sfx/motion/run6.wav"),
	preload("res://assets/audio/sfx/motion/run7.wav"),
	preload("res://assets/audio/sfx/motion/run8.wav"),
]

const SPRINT := [
	preload("res://assets/audio/sfx/motion/sprint1.wav"),
	preload("res://assets/audio/sfx/motion/sprint2.wav"),
	preload("res://assets/audio/sfx/motion/sprint3.wav"),
	preload("res://assets/audio/sfx/motion/sprint4.wav"),
	preload("res://assets/audio/sfx/motion/sprint5.wav"),
	preload("res://assets/audio/sfx/motion/sprint6.wav"),
	preload("res://assets/audio/sfx/motion/sprint7.wav"),
	preload("res://assets/audio/sfx/motion/sprint8.wav"),
]

const WOOD := [
	preload("res://assets/audio/sfx/motion/wood1.wav"),
	preload("res://assets/audio/sfx/motion/wood2.wav"),
	preload("res://assets/audio/sfx/motion/wood3.wav"),
	preload("res://assets/audio/sfx/motion/wood4.wav"),
	preload("res://assets/audio/sfx/motion/wood5.wav"),
	preload("res://assets/audio/sfx/motion/wood6.wav"),
	preload("res://assets/audio/sfx/motion/wood7.wav"),
	preload("res://assets/audio/sfx/motion/wood8.wav"),
]

const TILE := [
	preload("res://assets/audio/sfx/motion/tile1.wav"),
	preload("res://assets/audio/sfx/motion/tile2.wav"),
	preload("res://assets/audio/sfx/motion/tile3.wav"),
	preload("res://assets/audio/sfx/motion/tile4.wav"),
	preload("res://assets/audio/sfx/motion/tile5.wav"),
	preload("res://assets/audio/sfx/motion/tile6.wav"),
	preload("res://assets/audio/sfx/motion/tile7.wav"),
	preload("res://assets/audio/sfx/motion/tile8.wav"),
]

const JUMP := [
	preload("res://assets/audio/sfx/motion/jump1.wav"),
	preload("res://assets/audio/sfx/motion/jump2.wav"),
	preload("res://assets/audio/sfx/motion/jump3.wav"),
]

const LAND := [
	preload("res://assets/audio/sfx/motion/land1.wav"),
	preload("res://assets/audio/sfx/motion/land2.wav"),
	preload("res://assets/audio/sfx/motion/land3.wav"),
]

const DECK_LAND := [
	preload("res://assets/audio/sfx/motion/deck_land1.wav"),
	preload("res://assets/audio/sfx/motion/deck_land2.wav"),
]

const SLIDE := [
	preload("res://assets/audio/sfx/motion/slide1.wav"),
	preload("res://assets/audio/sfx/motion/slide2.wav"),
	preload("res://assets/audio/sfx/motion/slide3.wav"),
]
