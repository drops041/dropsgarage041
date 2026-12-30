shader_type spatial;
// (28/12) casas das ruas reais: foto PBR tingida com a cor da tinta (vértice), sujeira subindo do chão, escorrido
// descendo do topo do muro e manchas grandes. UV em metros; UV2 = (altura do chão, distância do topo).
render_mode cull_back;
#include "res://scripts/shaders/molhado.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D arm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sujo : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 media = vec3(0.5);
uniform float metros = 2.0;
uniform float contraste = 1.0;
uniform float relevo = 1.0;
uniform float rug = 1.0;
uniform float metal = 0.0;
uniform float brilho = 0.35;
uniform float sujeira = 1.0;
uniform float escorre = 1.0;
// casas do resto do mapa (não têm UV2): UV × uv_m = metros; a altura sai do próprio V da parede
uniform bool antigo = false;
uniform vec2 uv_m = vec2(1.0);
uniform float pisado = 0.0;      // (30/12) 1 = calçada, 2 = asfalto: junta folha e óleo, e molha mais
uniform bool mundo = false;      // peça sem UV: usa a posição no mundo
uniform float vivo = 0.84;       // quanto da cor viva sobra (tinta de fachada desbota)
uniform bool tem_janela = false;
uniform sampler2D janela : source_color, filter_linear_mipmap_anisotropic, repeat_enable;   // parede com janela desenhada
varying vec3 wpos;
varying vec3 wnor;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnor = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}
void fragment() {
	// manchas grandes no espaço do mundo: nenhuma parede fica igual à outra
	vec2 wp = abs(wnor.y) > 0.6 ? wpos.xz : vec2(dot(wpos.xz, vec2(-wnor.z, wnor.x)), wpos.y);
	vec2 uv = (mundo ? wp : UV * uv_m) / metros;
	vec3 t = texture(tex, uv).rgb / media;
	t = max(mix(vec3(1.0), t, contraste), vec3(0.05));
	vec3 a = texture(arm, uv).rgb;
	vec3 c = mix(vec3(dot(COLOR.rgb, vec3(0.32, 0.55, 0.13))), COLOR.rgb, vivo) * t;
	float m1 = texture(sujo, wp * 0.09).r;
	float m2 = texture(sujo, wp * 0.31 + vec2(0.37, 0.11)).b;
	c *= mix(1.0, 0.8 + 0.4 * m1, 0.65 * sujeira);
	c = mix(c, vec3(dot(c, vec3(0.3, 0.55, 0.15))) * vec3(1.04, 1.0, 0.94), 0.22 * m2 * sujeira);   // tinta desbotada
	float parede = 1.0 - smoothstep(0.5, 0.8, abs(wnor.y));
	float h = UV2.x;
	float topo = UV2.y;
	if (antigo) {
		h = mundo ? 9.0 : mix(9.0, max((1.0 - UV.y) * uv_m.y, 0.0), parede);
		topo = 9.0;
	}
	// respingo e lodo no pé do muro
	float pe = (1.0 - smoothstep(0.0, 0.22 + 0.75 * m1, h)) * (0.35 + 0.65 * m2) * sujeira;
	vec3 terra = vec3(0.105, 0.082, 0.056);
	c = mix(c, terra * (0.7 + 0.6 * m1), pe * 0.72);
	// escorrido de chuva embaixo do topo e de peitoril
	float g = texture(sujo, vec2(wp.x * 0.33, topo * 0.05 + 0.13 * floor(wp.x * 0.1))).g;
	float esc = smoothstep(0.24, 0.8, g) * (1.0 - smoothstep(0.05, 0.6 + 1.5 * g, topo)) * parede * escorre;
	c *= 1.0 - 0.40 * esc;
	c *= 1.0 - 0.35 * (1.0 - smoothstep(0.0, 0.05, topo)) * parede * escorre;      // quina de cima sempre mais suja
	float vidro = 0.0;
	float moldura = 0.0;
	if (tem_janela) {
		// a janela desenhada na foto antiga: o vidro (azulado) vira vidro de verdade e a moldura sai da foto
		vec3 j = texture(janela, UV).rgb;
		vec3 js = pow(j, vec3(1.0 / 2.2));
		vec2 q = abs(fract(UV) - vec2(0.5, 0.46)) - vec2(0.23, 0.225);
		float dentro = 1.0 - step(0.0, max(q.x, q.y));
		float lj = dot(js, vec3(0.333));
		vidro = dentro * smoothstep(0.02, 0.05, js.b - js.r) * (1.0 - smoothstep(0.32, 0.45, lj));
		moldura = dentro * (1.0 - smoothstep(0.80, 0.87, lj)) * (1.0 - vidro);
		c = mix(c, j * 0.95, moldura);
		// cômodo escuro com um pouco de cortina, diferente em cada janela
		float id = fract(sin(dot(floor(UV) + floor(wpos.xz * 0.11), vec2(12.9898, 78.233))) * 43758.5453);
		float lado = abs(fract(UV.x) - 0.5) * 5.0;
		float cort = step(0.35, id) * smoothstep(id * 0.8, id * 0.8 + 0.05, lado);
		c = mix(c, mix(vec3(0.02, 0.022, 0.026), vec3(0.20, 0.19, 0.165) * (0.75 + 0.25 * sin(UV.x * 160.0)), cort), vidro);
		// (30/12) à noite, uma em cada três janelas com a luz acesa (amarela ou o azul da televisão)
		float acesa = step(0.66, fract(id * 7.31)) * noite * vidro;
		EMISSION = mix(vec3(1.0, 0.62, 0.30), vec3(0.42, 0.60, 1.0), step(0.8, fract(id * 3.7))) * acesa * mix(0.55, 1.1, cort) * (0.6 + 0.4 * fract(id * 13.0));
	}
	vec3 cima = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	float asp = mix(clamp(a.g * rug + 0.12 * pe, 0.08, 1.0), 0.08, vidro);
	float esp = mix(brilho, 0.6, vidro);
	float chao = smoothstep(0.95, 0.99, wnor.y);
	if (chao > 0.01 && pisado > 0.0) {
		sujar(wpos.xz, length(VERTEX), chao * pisado, chao * (pisado > 1.5 ? 1.0 : 0.0), c, asp);
	}
	ALBEDO = clamp(c, vec3(0.0), vec3(0.92));
	NORMAL_MAP = texture(nor, uv).rgb;
	NORMAL_MAP_DEPTH = mundo ? 0.0 : relevo * (1.0 - max(vidro, moldura * 0.7));
	AO = mix(1.0, a.r, 0.8);
	AO_LIGHT_AFFECT = 0.25;
	if (molhado > 0.001) {
		vec3 lisa = NORMAL;
		vec3 cm = ALBEDO;
		molhar(wpos.xz, chao * (pisado > 1.5 ? 1.0 : 0.8), pisado > 1.5 ? 0.8 : 0.45, cima, cm, asp, esp, lisa);
		ALBEDO = cm * mix(1.0, 0.82, parede * molhado * (1.0 - smoothstep(0.0, 1.2, h)));      // pé do muro escuro de umidade
		NORMAL_MAP_DEPTH *= mix(1.0, 0.45 * smoothstep(0.02, 0.3, asp), chao * molhado);
		asp = mix(asp, asp * 0.78, parede * molhado);
	}
	ROUGHNESS = asp;
	METALLIC = metal;
	SPECULAR = esp;
}
