shader_type spatial;
// (29/12) tinta de rua gasta (faixa de pedestre, PARE, linha do meio): some onde o pneu passa, racha com o asfalto
// opaca com discard: com ALPHA a luz global da oficina (VoxelGI) apagava a luz do céu e a tinta ficava preta na sombra
render_mode cull_back;
#include "res://scripts/shaders/molhado.gdshaderinc"
uniform sampler2D sujo : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D asfalto : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D foto : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform bool tem_foto = false;
varying vec3 w;
void vertex() {
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec4 f = tem_foto ? texture(foto, UV) : vec4(1.0);
	vec3 c = COLOR.rgb * f.rgb;
	float a = dot(texture(asfalto, w.xz / 1.3).rgb, vec3(0.333)) / 0.107;
	float g = texture(sujo, w.xz * 0.21).r * 0.6 + texture(sujo, w.xz * 0.83 + vec2(0.3, 0.7)).b * 0.4;
	float fica = smoothstep(0.18, 0.62, g + (a - 1.0) * 0.28);
	vec3 chao = vec3(0.175, 0.168, 0.155) * mix(1.0, a, 0.6);
	ALBEDO = mix(chao, c * mix(0.62, 0.85, g) * mix(0.8, 1.05, clamp(a, 0.4, 1.4) * 0.7), 0.25 + 0.65 * fica);
	if (f.a * smoothstep(0.10, 0.30, fica) < 0.5) {
		discard;
	}
	float asp = 0.8;
	float esp = 0.3;
	vec3 cm = ALBEDO;
	vec3 n = NORMAL;
	molhar(w.xz, 1.0, 0.6, normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz), cm, asp, esp, n);
	ALBEDO = cm;
	NORMAL = n;
	ROUGHNESS = asp;
	SPECULAR = esp;
}
