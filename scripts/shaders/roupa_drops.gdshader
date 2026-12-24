shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// (23/12) moletom e calça do DROPS: a cor vem do guarda-roupa, a logo é a de verdade (nítida de perto) e o pano tem malha.
uniform sampler2D mascara : filter_linear_mipmap_anisotropic, repeat_enable;   // R calça  G detalhe  B canelado  A recorte
uniform sampler2D malha : filter_linear_mipmap_anisotropic, repeat_enable;     // RGB relevo do fio  A altura
uniform sampler2D dobras : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D logo : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 cor_moletom : source_color = vec3(0.1);
uniform vec3 cor_calca : source_color = vec3(0.12);
uniform vec3 cor_detalhe : source_color = vec3(1.0, 0.83, 0.0);
const vec3 FRENTE = vec3(182.0, 392.0, 74.0);   // centro e largura da logo, na folha de 490 x 490
const vec3 COSTAS = vec3(186.0, 224.0, 104.0);

vec4 estampa(vec2 p, vec3 r, vec2 dx, vec2 dy, float contorno) {
	vec2 t = vec2(r.z, r.z * 750.0 / 1050.0);
	vec2 u = (p - r.xy) / t + 0.5;
	if (any(lessThan(u, vec2(-0.05))) || any(greaterThan(u, vec2(1.05)))) return vec4(0.0);
	dx = dx * 490.0 / t; dy = dy * 490.0 / t;
	vec4 c = textureGrad(logo, u, dx, dy);
	if (contorno > 0.01) {
		float a = c.a;
		vec2 o = vec2(0.014, 0.0196);
		for (int i = 0; i < 8; i++) {
			float g = float(i) * 0.7853982;
			a = max(a, textureGrad(logo, u + vec2(cos(g), sin(g)) * o, dx, dy).a);
		}
		c = vec4(mix(vec3(0.012), c.rgb, c.a), max(c.a, a * contorno));
	}
	return c;
}

void fragment() {
	vec4 m = texture(mascara, UV);
	if (m.a < 0.5) discard;
	vec2 f = fract(UV);
	float cal = smoothstep(0.35, 0.65, m.r);
	float det = smoothstep(0.35, 0.65, m.g) * (1.0 - cal);
	float can = smoothstep(0.35, 0.65, m.b) * (1.0 - cal);
	vec3 cor = mix(mix(cor_moletom, cor_calca, cal), cor_detalhe, det);
	// malha do moletom; na calça o fio é mais fino e deitado (sarja)
	vec2 uv_m = mix(UV * 34.0, vec2(UV.x + UV.y, UV.y - UV.x * 0.35) * 46.0, cal);
	vec4 fio = texture(malha, uv_m);
	vec2 rel = (fio.xy * 2.0 - 1.0) * mix(0.75, 0.55, cal);
	// canelado do punho, da barra e da gola
	float lado = UV.x * 490.0 * 1.15;
	float perto = 1.0 - smoothstep(0.25, 0.7, fwidth(lado));
	rel.x += cos(lado * 6.2831853) * 0.7 * can * perto;
	float sulco = mix(1.0, 0.72 + 0.28 * (0.5 + 0.5 * sin(lado * 6.2831853)), can * perto);
	cor *= mix(0.80, 1.10, fio.a) * sulco * mix(1.0, 0.9, can);
	// a logo por cima do pano (contorno preto só quando a roupa é clara)
	float claro = smoothstep(0.10, 0.30, dot(cor_moletom, vec3(0.3, 0.59, 0.11)));
	vec2 p = f * 490.0;
	vec2 dx = dFdx(UV);
	vec2 dy = dFdy(UV);
	vec4 e = estampa(p, FRENTE, dx, dy, claro);
	vec4 e2 = estampa(p, COSTAS, dx, dy, claro);
	e = e.a > e2.a ? e : e2;
	e.a *= 1.0 - cal;
	cor = mix(cor, e.rgb * 0.86 * mix(0.93, 1.02, fio.a), e.a);
	ALBEDO = cor;
	vec3 n = texture(dobras, UV).xyz * 2.0 - 1.0;
	n.xy += rel * (1.0 - 0.6 * e.a);
	NORMAL_MAP = normalize(vec3(n.xy, max(n.z, 0.3))) * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 0.9;
	ROUGHNESS = mix(0.95, 0.72, e.a);
	SPECULAR = 0.28;
	METALLIC = 0.0;
	RIM = 0.22 * (1.0 - e.a);
	RIM_TINT = 0.7;
}
