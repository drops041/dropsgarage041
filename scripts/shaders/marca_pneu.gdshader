shader_type spatial;
// (31/12) borracha no asfalto. Só ESCURECE o que está embaixo (multiplica), então serve de dia, de noite e no molhado.
// INSTANCE_CUSTOM: x = força, y = 1 quando é a mancha redonda de quem queimou parado
render_mode unshaded, blend_mul, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
varying vec4 dado;
varying float longe;
void vertex() {
	dado = INSTANCE_CUSTOM;
	vec3 v = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	longe = -v.z;
	v *= 1.0 - min(0.006, 0.03 / max(longe, 0.1));                 // um tiquinho mais perto da câmera: não briga com o asfalto
	POSITION = PROJECTION_MATRIX * vec4(v, 1.0);
}
void fragment() {
	float x = abs(UV.x - 0.5) * 2.0;
	float a = smoothstep(1.0, 0.72, x) * (0.72 + 0.28 * smoothstep(0.1, 0.5, x));                 // o ombro do pneu marca mais
	a *= 1.0 - 0.35 * smoothstep(0.86, 1.0, abs(cos(UV.x * 12.566)));                             // sulcos
	float y = abs(UV.y - 0.5) * 2.0;
	a *= mix(1.0, smoothstep(1.0, 0.25, y), dado.y);
	a *= dado.x * smoothstep(140.0, 60.0, longe);
	ALBEDO = vec3(1.0 - a * 0.82);
}
