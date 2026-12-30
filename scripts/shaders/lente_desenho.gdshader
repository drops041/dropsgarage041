// (30/12) lente desenhada (ferramentas/lentes.py): por fora vidro liso (verniz), por dentro o refletor com gomos, um tanto pra
// dentro da superfície (mexendo a câmera o desenho anda diferente do vidro). A cor tinge o reflexo, como refletor atrás de lente vermelha.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, specular_schlick_ggx;
#include "res://scripts/shaders/reflexo.gdshaderinc"
global uniform float noite;
uniform sampler2D desenho : source_color, filter_linear_mipmap_anisotropic, repeat_disable;   // rgb = cor, a = o que acende
uniform sampler2D relevo : filter_linear_mipmap_anisotropic, repeat_disable;                  // rg = normal, b = metal
uniform vec3 cor_luz : source_color = vec3(1.0, 0.045, 0.03);
uniform float aceso = 0.10;
uniform float freio : hint_range(0.0, 1.0) = 0.0;
uniform float forca = 1.0;
uniform float fundo = 0.012;             // m
uniform bool dianteiro = false;

void fragment() {
	vec3 N = normalize(NORMAL);
	vec3 p1 = dFdx(VERTEX), p2 = dFdy(VERTEX);
	vec2 u1 = dFdx(UV), u2 = dFdy(UV);
	float det = u1.x * u2.y - u2.x * u1.y;
	float r = abs(det) > 1e-12 ? 1.0 / det : 0.0;
	vec3 T = (p1 * u2.y - p2 * u1.y) * r;        // metros por unidade de u
	vec3 B = (p2 * u1.x - p1 * u2.x) * r;
	vec3 dir = normalize(VERTEX);                  // da câmera pra dentro da peça
	float ent = fundo / max(-dot(dir, N), 0.35);
	vec2 uv = UV + vec2(dot(dir, T) / max(dot(T, T), 1e-4), dot(dir, B) / max(dot(B, B), 1e-4)) * ent * 0.66;
	uv = clamp(uv, vec2(0.004), vec2(0.996));
	vec4 d = texture(desenho, uv);
	vec3 m = texture(relevo, uv).rgb;
	vec2 n2 = (m.rg * 2.0 - 1.0);
	float lt = length(T), lb = length(B);
	vec3 n = N;
	if (r != 0.0 && lt > 1e-5 && lb > 1e-5) {
		n = normalize(N + (T / lt * n2.x - B / lb * n2.y) * 0.85);
	}
	NORMAL = n;
	ALBEDO = d.rgb * (dianteiro ? 0.92 : 0.86);
	METALLIC = m.b * 0.85;
	ROUGHNESS = mix(0.34, 0.16, m.b);
	SPECULAR = 0.5;
	CLEARCOAT = 1.0;
	CLEARCOAT_ROUGHNESS = 0.03;
	float luz = (dianteiro ? aceso : aceso * (1.0 + noite * 2.0) + freio * 2.4) * forca;
	EMISSION = (dianteiro ? cor_luz * (0.6 + 0.4 * d.rgb) : mix(cor_luz, d.rgb, 0.25)) * d.a * luz;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 n_m = normalize((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz);
	vec3 l_m = normalize((INV_VIEW_MATRIX * vec4(N, 0.0)).xyz);
	vec3 v_m = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	EMISSION += amostra_reflexo(reflect(-v_m, n_m), 0.25) * d.rgb * m.b * 0.7 * forca_reflexo;
	EMISSION += amostra_reflexo(reflect(-v_m, l_m), 0.03) * fresnel(0.04, abs(dot(N, VIEW))) * forca_reflexo;
#endif
}
