shader_type spatial;
// (31/12) FUMAÇA DO BURNOUT: rolinho de fumaça sempre virado pra câmera, iluminado de verdade pelos postes, farol e lanterna (a conta
// de luz é por canto, não por pixel: leve). Encostou no chão, no carro ou na câmera, some macio.
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, vertex_lighting, diffuse_lambert_wrap, specular_disabled;
uniform sampler2D folha : filter_linear_mipmap, repeat_disable;
uniform sampler2D prof : hint_depth_texture, filter_nearest;
uniform float forte = 0.9;
uniform vec3 cor : source_color = vec3(0.86, 0.86, 0.88);
varying float some;
varying vec2 uv;
void vertex() {
	float tam = length(MODEL_MATRIX[0].xyz);
	vec4 centro = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0);
	float g = INSTANCE_CUSTOM.x;
	vec2 p = mat2(vec2(cos(g), sin(g)), vec2(-sin(g), cos(g))) * VERTEX.xy * tam;
	some = COLOR.a * smoothstep(0.7, 3.4, -centro.z);              // não tapa a câmera
	MODELVIEW_MATRIX = mat4(1.0);
	MODELVIEW_NORMAL_MATRIX = mat3(1.0);
	VERTEX = centro.xyz + vec3(p, 0.0);
	NORMAL = normalize(vec3(p / max(tam, 0.001) * 1.5, 0.8));       // redondo pra luz
	float q = floor(INSTANCE_CUSTOM.z * 3.999);
	uv = (UV + vec2(mod(q, 2.0), floor(q / 2.0))) * 0.5;
}
void fragment() {
	float d = texture(folha, uv).r;
	float a = clamp(d * 1.25, 0.0, 1.0) * some * forte;
	vec4 t = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(prof, SCREEN_UV).r, 1.0);
	a *= smoothstep(0.0, 0.45, VERTEX.z - t.z / t.w);
	ALBEDO = cor * mix(0.52, 1.12, smoothstep(0.08, 0.85, d));        // miolo claro, borda na sombra: dá volume de rolo
	ALPHA = a;
}
