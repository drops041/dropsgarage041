// (17/12) Drops com cara de verdade: as superfícies do prédio (feitas com cor por vértice) ganham foto PBR
// (cor, aspereza e relevo) sem mudar o tom que já tinham: a foto é "normalizada" pela média dela.
// Chão (face virada pra cima) e parede usam fotos diferentes. "so_escuro": só mexe onde a cor do vértice é
// quase preta (paredes e teto pretos da oficina) e pinta de grafite com a textura de concreto.
// UV da malha = metros / uvs (o gerador da Drops faz UV planar em metros), então não precisa de triplanar.
shader_type spatial;
render_mode cull_back;

uniform sampler2D tex_chao : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D arm_chao : filter_linear_mipmap, repeat_enable;
uniform sampler2D nor_chao : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec3 media_chao = vec3(0.1);
uniform float m_chao = 3.0;
uniform float rug_chao = 1.0;
uniform sampler2D tex_par : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D arm_par : filter_linear_mipmap, repeat_enable;
uniform sampler2D nor_par : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec3 media_par = vec3(0.35);
uniform float m_par = 2.5;
uniform float rug_par = 1.0;
uniform vec2 uvs = vec2(1.0);
uniform bool so_escuro = false;
uniform vec3 cor_escuro = vec3(0.018);
uniform float contraste = 1.0;     // quanto a foto muda o tom (0 = só relevo/aspereza)
uniform float relevo = 1.0;
uniform vec3 tom = vec3(1.0);       // média da textura antiga (o tom final fica igual ao de antes)

varying float chao;

void vertex() {
	chao = step(0.7, NORMAL.y);
}

void fragment() {
	vec2 m = UV * uvs;
	vec3 vc = COLOR.rgb;
	float k = so_escuro ? 1.0 - smoothstep(0.02, 0.06, max(vc.r, max(vc.g, vc.b))) : 1.0;
	vec2 uc = m / m_chao;
	vec2 up = m / m_par;
	vec3 tc = texture(tex_chao, uc).rgb / media_chao;
	vec3 tp = texture(tex_par, up).rgb / media_par;
	vec3 ac = texture(arm_chao, uc).rgb;
	vec3 ap = texture(arm_par, up).rgb;
	vec3 nc = texture(nor_chao, uc).rgb;
	vec3 np = texture(nor_par, up).rgb;
	vec3 t = mix(tp, tc, chao);
	vec3 a = mix(ap, ac, chao);
	vec3 base = so_escuro ? cor_escuro : vc * tom;
	ALBEDO = mix(vc * tom, base * mix(vec3(1.0), t, contraste), k);
	ROUGHNESS = mix(0.8, clamp(a.g * mix(rug_par, rug_chao, chao), 0.05, 1.0), k);
	AO = mix(1.0, a.r, k);
	AO_LIGHT_AFFECT = 0.25;
	NORMAL_MAP = mix(np, nc, chao);
	NORMAL_MAP_DEPTH = relevo * k;
}
