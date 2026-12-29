extends SceneTree
## Custom block lettering. Render both sizes from the same U silhouette with
## godot --headless --script source/ui/lettering.gd -- OUTPUT_FOLDER

const U := "M0 0H23V56H41V0H64V63L50 78H14L0 63Z"
const WORD := U + " M70 78V0H92L114 36V0H136V78H115L92 41V78Z" \
	+ " M142 78V0H196L208 12V40L196 51L211 78H184L172 53H165V78Z M165 17V36H184V17Z" \
	+ " M215 78V0H273V19H238V30H267V47H238V59H273V78Z" \
	+ " M276 78L298 0H333L353 78H329L326 65H303L300 78Z M307 47H322L315 16Z" \
	+ " M357 78V0H405L423 17V60L405 78Z M380 19V59H395L400 54V24L395 19Z"
const NAVY := "#0b0925"


func _letters(path: String, dx: int, dy: int, fill: String, stroke: int) -> String:
	return '<path transform="translate(%d %d)" fill="%s" stroke="%s" stroke-width="%d" stroke-linejoin="round" d="%s"/>' % [dx, dy, fill, NAVY, stroke, path]


func _save(name: String, svg: String, scale: float) -> void:
	var image := Image.new()
	if image.load_svg_from_string(svg,scale) != OK or image.save_png(OS.get_cmdline_user_args()[0].path_join(name+".png")) != OK:
		push_error("Could not export " + name)
		quit(1)


func _initialize() -> void:
	var logo := '<svg xmlns="http://www.w3.org/2000/svg" width="474" height="158" viewBox="0 0 474 158">'
	logo += '<path d="M22 137L427 104L412 119L314 128L391 130L148 143L193 135L19 149Z" fill="#ffca16" stroke="#0b0925" stroke-width="5"/>'
	logo += '<g transform="translate(37 36) rotate(-3) skewX(-12)">'
	logo += _letters(WORD,4,15,NAVY,10) + _letters(WORD,2,9,"#2a52df",7)
	logo += _letters(WORD,1,5,"#40eced",5) + _letters(WORD,0,0,"#fffaf1",4)
	logo += '</g><path d="M13 54L2 34L25 44ZM23 33L9 9L34 22L32 33ZM42 29L44 5L60 10L52 28Z" fill="#ffda23" stroke="#0b0925" stroke-width="4" stroke-linejoin="round"/></svg>'
	_save("wordmark",logo,5)
	var icon := '<svg xmlns="http://www.w3.org/2000/svg" width="160" height="160" viewBox="0 0 160 160">'
	icon += '<path d="M22 116L7 154L51 141Q93 154 133 122Q170 84 142 45Q116 14 65 25Q7 39 8 92Q9 106 22 116Z" stroke="#0b0925" stroke-width="9" fill="#ff3848" stroke-linejoin="round"/>'
	icon += '<path d="M31 33L12 19L22 10L40 29ZM48 23L46 3L62 4L59 22ZM69 21L80 5L91 14L79 23Z" stroke="#0b0925" stroke-width="5" fill="#ffdc32"/>'
	icon += '<g transform="translate(56 45) rotate(-5) skewX(-14)">'
	icon += _letters(U,2,6,NAVY,6) + _letters(U,0,3,"#40eced",3) + _letters(U,0,0,"#fffaf1",2)
	_save("icon",icon+'</g></svg>',8)
	quit()
