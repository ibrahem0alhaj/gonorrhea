shader_type spatial;
render_mode specular_disabled;

instance uniform vec4 team_tint : source_color = vec4(0.0);

void fragment() {
    // The C0 palette separates facial ink, trim and shell by red-channel value.
    float trim = step(0.09, COLOR.r) * (1.0 - step(0.35, COLOR.r));
    ALBEDO = mix(COLOR.rgb, team_tint.rgb, team_tint.a * trim);
    ROUGHNESS = 1.0;
}

void light() {
    float band = smoothstep(0.40, 0.43, dot(NORMAL, LIGHT));
    DIFFUSE_LIGHT += mix(0.26, 1.0, band) * LIGHT_COLOR * ATTENUATION / PI;
}
