// (30/12) sub e 6x9 do trio goiano: desenho, relevo e brilho de ferramentas/falante_arte.py. COLOR.r diz quanto cada ponto anda:
// cone e miolo = 1, borda de borracha vai de 1 a 0 (estica junto), aro = 0
shader_type spatial;
render_mode cull_disabled;

uniform sampler2D cor : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D orm : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D relevo : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float anda = 0.0;                  // metros
uniform vec3 rumo = vec3(0.0, 1.0, 0.0);

void vertex() {
	VERTEX += rumo * anda * COLOR.r;
}

void fragment() {
	vec3 o = texture(orm, UV).rgb;
	ALBEDO = texture(cor, UV).rgb;
	NORMAL_MAP = texture(relevo, UV).rgb;
	NORMAL_MAP_DEPTH = 1.0;
	AO = o.r;
	AO_LIGHT_AFFECT = 0.6;
	ROUGHNESS = o.g;
	METALLIC = o.b;
	SPECULAR = 0.45;
}
