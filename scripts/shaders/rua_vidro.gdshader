shader_type spatial;
// (28/12) vidro das casas: reflete a rua e, por trás, um cômodo escuro com cortina (falso, por paralaxe).
// COLOR.rgb = cor da cortina, COLOR.a = 1 se tem cortina. UV = 0..1 na janela; UV2 = tamanho em metros.
render_mode cull_back;
global uniform float noite;
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float acaso(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec3 v = normalize(VIEW);
	vec3 vt = vec3(dot(v, TANGENT), dot(v, BINORMAL), max(dot(v, NORMAL), 0.12));
	vec2 fundo = UV - vt.xy / vt.z * 0.10 / max(UV2, vec2(0.3));
	float id = acaso(floor(wpos.xz * 0.7));
	float x = abs(fundo.x - 0.5) * 2.0;
	float aberta = mix(0.15, 0.75, id);
	float dobra = 0.72 + 0.28 * sin(fundo.x * UV2.x * 42.0 + id * 20.0);
	float cort = COLOR.a * smoothstep(aberta - 0.02, aberta + 0.02, x);
	vec3 dentro = vec3(0.018, 0.019, 0.022) * (0.6 + 0.8 * (1.0 - UV.y));
	ALBEDO = mix(dentro, COLOR.rgb * 0.42 * dobra, cort);
	// (30/12) à noite: luz acesa atrás da cortina em parte das casas (casa inteira junto: id sai da posição a cada ~6 m)
	float casa = acaso(floor(wpos.xz / 6.0) + 3.0);
	float acesa = step(0.52, casa) * step(0.25, acaso(floor(wpos.xz * 0.9) + 8.0)) * noite;
	vec3 lamp = mix(vec3(1.0, 0.60, 0.28), vec3(0.85, 0.92, 1.0), step(0.86, fract(casa * 5.3)));
	EMISSION = lamp * acesa * mix(0.55 * (0.5 + 0.5 * (1.0 - UV.y)), 0.95 * dobra, cort);
	ROUGHNESS = 0.06 + 0.05 * id;
	SPECULAR = 0.65;
	METALLIC = 0.0;
}
