// Reflection fetches are restricted to the mesh outside the mirror camera.
uniform sampler2D planar_view : source_color, filter_linear, repeat_disable;
uniform bool has_planar_view = false;

vec3 reflected_scene(vec2 uv, float blur) {
	vec2 texel = blur / vec2(textureSize(planar_view, 0));
	vec2 p = vec2(uv.x, 1.0 - uv.y);
	return .25 * (texture(planar_view,p + texel).rgb + texture(planar_view,p - texel).rgb
		+ texture(planar_view,p + vec2(texel.x,-texel.y)).rgb
		+ texture(planar_view,p + vec2(-texel.x,texel.y)).rgb);
}
