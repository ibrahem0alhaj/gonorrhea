extends RefCounted
## Match graphics share a personal accent. Team and target signals keep
## their own meanings, regardless of which character is playing.
const UI := preload("res://ui/match_theme.gd")
const Info := preload("res://ui/roster.gd")


static func accent(kit: StringName) -> Color:
	match kit:
		&"ibrahim": return Color("40baff")
		&"omar": return Color("ff424d")
		_: return Info.CAST[kit][3] if kit in Info.CAST else UI.AQUA


## Lay out in 720p coordinates, then size glyphs and snap their baselines
## in actual window pixels. The aim point itself stays at the optical centre.
static func text(c: Control, title: String, x: float, y: float, px: int, ink := UI.PAPER,
		bold := false, align := HORIZONTAL_ALIGNMENT_LEFT, inherited_scale := 1.) -> void:
	var s := c.scale.x * inherited_scale
	c.draw_set_transform(Vector2.ZERO,0.,Vector2.ONE/s)
	UI.text(c,title,x*s,y*s,maxi(9,roundi(px*s)),ink,bold,align)
	c.draw_set_transform(Vector2.ZERO)
