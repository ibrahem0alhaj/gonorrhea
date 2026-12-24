shader_type spatial;
render_mode specular_disabled;

void fragment() {
    ALBEDO = COLOR.rgb;
    ROUGHNESS = 1.0;
}

void light() {
    float band = smoothstep(0.40, 0.43, dot(NORMAL, LIGHT));
    DIFFUSE_LIGHT += mix(0.26, 1.0, band) * LIGHT_COLOR * ATTENUATION / PI;
}
