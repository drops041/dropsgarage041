shader_type spatial;
// (30/12) neon embaixo do carro: a luz sai dos tubos em volta do assoalho (contorno) e o chão molhado espelha o tubo
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://scripts/shaders/molhado.gdshaderinc"
uniform vec3 cor : source_color = vec3(0.6, 0.1, 1.0);
uniform vec2 quadro = vec2(3.2, 5.0);      // tamanho do quadrado (m)
uniform vec2 tubo = vec2(0.72, 1.5);       // metade do contorno dos tubos (m)
uniform float grave = 0.0;
varying vec2 w;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; }
void fragment() {
	vec2 p = abs((UV - 0.5) * quadro);
	vec2 q = p - tubo;
	float fora = length(max(q, 0.0));
	float dd = fora + min(max(q.x, q.y), 0.0);
	float luz = dd > 0.0 ? exp(-dd * 4.6) : mix(0.55, 1.0, exp(dd * 5.0));
	vec2 b = quadro * 0.5 - p;
	luz *= smoothstep(0.0, 0.45, min(b.x, b.y));
	float onda = (mancha(w * 14.0) - 0.5) * 0.10 + (mancha(w * 41.0) - 0.5) * 0.05;
	float risco = exp(-pow((dd + onda) / 0.045, 2.0)) + 0.45 * exp(-pow((dd - 0.10 + onda * 2.0) / 0.10, 2.0));
	ALBEDO = cor * (luz * mix(0.62, 0.85, noite) + risco * molhado * 1.7) * (1.0 + grave * 0.9) + vec3(0.35) * risco * risco * molhado * 0.5;
}
