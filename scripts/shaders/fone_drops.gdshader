shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// (23/12) fone do DROPS: preto com o amarelo da casa (o original misturava lilás e verde-limão e tinha palavra gravada na alça)
uniform sampler2D foto : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
void fragment() {
	vec3 t = texture(foto, UV).rgb;
	float mx = max(t.r, max(t.g, t.b));
	float mn = min(t.r, min(t.g, t.b));
	float am = smoothstep(0.25, 0.5, mx - t.b) * step(t.b, t.g);
	float metal = smoothstep(0.55, 0.8, mn);
	vec3 base = mix(vec3(mx * 0.16 + 0.006), vec3(0.62), metal);
	ALBEDO = mix(base, vec3(1.0, 0.62, 0.0), am);
	METALLIC = metal * 0.85;
	ROUGHNESS = mix(mix(0.48, 0.3, metal), 0.5, am);
	SPECULAR = 0.45;
}
