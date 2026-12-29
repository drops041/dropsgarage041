shader_type spatial;
// (29/12) capim de verdade em volta da câmera: cada tufo escolhe o lugar sozinho pela célula do chão (grade que anda junto),
// lê a altura do terreno e o mapa de onde nasce mato. O processador não faz nada.
render_mode cull_disabled, world_vertex_coords;
uniform sampler2D altura : filter_nearest, repeat_disable;      // terreno.bin (1 ponto a cada 2 m)
uniform sampler2D onde : filter_linear, repeat_disable;         // capim.png (1 ponto por metro)
uniform vec2 origem;
uniform vec2 centro;
uniform float passo = 0.38;
uniform int lado = 128;
uniform float raio = 24.3;
uniform float troca = 9.0;         // até aqui quem desenha é a grade de perto; daqui pra fora, a de longe
uniform bool de_longe = false;
varying float t;
varying vec3 tom;

float acaso(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}
float ponto(ivec2 i) {
	return texelFetch(altura, clamp(i, ivec2(0), textureSize(altura, 0) - ivec2(1)), 0).r;
}
// o chão desenhado tem células de 4 m cortadas na diagonal: a mesma conta aqui, senão o capim flutua
float chao(vec2 p) {
	vec2 f = (p - origem) / 4.0;
	ivec2 i = ivec2(floor(f)) * 2;
	f = fract(f);
	float b = ponto(i + ivec2(2, 0));
	float c = ponto(i + ivec2(0, 2));
	if (f.x + f.y < 1.0) {
		float a = ponto(i);
		return a + f.x * (b - a) + f.y * (c - a);
	}
	float d = ponto(i + ivec2(2, 2));
	return d + (1.0 - f.x) * (c - d) + (1.0 - f.y) * (b - d);
}
void vertex() {
	vec2 g = vec2(float(INSTANCE_ID % lado), float(INSTANCE_ID / lado)) - float(lado) * 0.5;
	vec2 cel = floor(centro / passo) + g;
	float h1 = acaso(cel);
	float h2 = acaso(cel + 17.3);
	float h3 = acaso(cel + 41.7);
	vec2 p = (cel + vec2(h1, h2)) * passo;
	float d = distance(p, centro);
	float m = textureLod(onde, (p - origem) / vec2(textureSize(onde, 0)), 0.0).r;
	float tam = (1.0 - smoothstep(raio * 0.62, raio * 0.98, d)) * step(h3 * 0.80 + 0.04, m);
	float mancha = acaso(floor(p / 3.1)) * 0.5 + acaso(floor(p / 7.7) + 5.0) * 0.5;
	tam *= mix(0.55, 1.35, h1) * mix(0.7, 1.25, mancha) * mix(0.65, 1.0, m);
	if ((d > troca + h2) != de_longe) {
		tam = 0.0;
	}
	t = COLOR.r;
	vec3 v = VERTEX;
	v.xz = UV + (v.xz - UV) * (1.0 + d * 0.10);        // de longe a folha engrossa um pouco (não vira chuvisco)
	float a = h2 * 6.2831;
	mat2 r = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
	v.xz = r * v.xz;
	float ve = (sin(TIME * 1.6 + p.x * 0.5 + p.y * 0.3) + 0.5 * sin(TIME * 4.1 + p.y * 1.7)) * 0.035 * t * t;
	v.xz += vec2(ve, ve * 0.6);
	VERTEX = vec3(p.x, chao(p) - 0.015, p.y) + v * tam;
	if (tam < 0.02) {
		VERTEX = vec3(0.0, -500.0, 0.0);
	}
	NORMAL = normalize(vec3(r * NORMAL.xz * 0.35, 1.0).xzy);
	vec3 verde = mix(vec3(0.105, 0.140, 0.040), vec3(0.170, 0.190, 0.062), h3);
	vec3 seco = vec3(0.27, 0.215, 0.115);
	tom = mix(verde, seco, clamp(0.75 - m * 0.75 + (mancha - 0.5) * 0.55 + (h1 - 0.5) * 0.35, 0.0, 0.85));
}
void fragment() {
	ALBEDO = tom * mix(0.38, 1.12, t);
	ROUGHNESS = 0.85;
	SPECULAR = 0.15;
	BACKLIGHT = tom * 0.35 * t;
	AO = mix(0.55, 1.0, t);
	AO_LIGHT_AFFECT = 0.4;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
