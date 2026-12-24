shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// (23/12) tênis do DROPS: pinta o cabedal e deixa a sola e o cadarço claros como no original.
uniform sampler2D foto : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 cor : source_color = vec3(0.42);
void fragment() {
	vec3 t = texture(foto, UV).rgb;
	float l = dot(t, vec3(0.3, 0.59, 0.11));
	float sola = smoothstep(0.38, 0.55, l);
	ALBEDO = mix(cor * clamp(l / 0.11, 0.0, 1.7), t, sola);
	ROUGHNESS = mix(0.62, 0.8, sola);
	SPECULAR = 0.4;
}
