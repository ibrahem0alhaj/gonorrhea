shader_type spatial;
uniform sampler2D panels : source_color, filter_linear_mipmap_anisotropic;
varying vec2 sheet;
void vertex() {
	sheet = clamp(VERTEX.xy * vec2(2.56,-2.85) + .5,0.,1.)*.47 + .515;
}
void fragment() {
	ALBEDO = texture(panels,sheet).rgb * 1.2;
	METALLIC = .32;
	ROUGHNESS = .55;
}
