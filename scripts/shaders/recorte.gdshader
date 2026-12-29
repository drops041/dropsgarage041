shader_type spatial;
// (29/12) grade e plaquinha dos blocos: recorte com discard. Com ALPHA, tudo que encosta na luz global da oficina (VoxelGI)
// perdia a luz do céu e ficava PRETO na sombra (era o defeito das árvores e das grades perto da Drops)
render_mode cull_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
void fragment() {
	vec4 c = texture(tex, UV);
	vec2 px = UV * vec2(textureSize(tex, 0));
	float m = 0.5 * log2(max(dot(dFdx(px), dFdx(px)), dot(dFdy(px), dFdy(px))));
	if (c.a * COLOR.a * (1.0 + max(m, 0.0) * 0.3) < 0.45) {
		discard;
	}
	ALBEDO = c.rgb * COLOR.rgb;
	ROUGHNESS = 0.7;
	SPECULAR = 0.35;
}
