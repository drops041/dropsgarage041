// (18/12) interior repintado: a cor escolhida com o desenho (claro/escuro) da textura original por baixo,
// pra banco de tecido continuar parecendo tecido e o painel continuar com os detalhes
shader_type spatial;
render_mode cull_disabled;

uniform vec3 cor : source_color = vec3(0.2);
uniform sampler2D tex : source_color, hint_default_white, filter_linear_mipmap_anisotropic;
uniform bool tem_tex = false;

void fragment() {
	float l = 0.5;
	if (tem_tex) {
		vec3 t = texture(tex, UV).rgb;
		l = dot(t, vec3(0.299, 0.587, 0.114));
	}
	ALBEDO = cor * (0.55 + 0.9 * l);
	ROUGHNESS = 0.78;
	SPECULAR = 0.3;
}
