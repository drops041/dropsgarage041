shader_type spatial;
// (30/12) brilho da lâmpada à noite (de frente pra câmera). INSTANCE_CUSTOM.rgb = cor, a = força
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
global uniform float noite;
varying vec4 cor;
varying float longe;
void vertex() {
	cor = INSTANCE_CUSTOM;
	vec4 c = VIEW_MATRIX * MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0);
	longe = -c.z;
	float t = length(MODEL_MATRIX[0].xyz) * (1.0 + clamp(longe / 160.0, 0.0, 2.2));     // de longe não pode sumir num ponto só
	c.xyz += normalize(-c.xyz) * min(0.35, longe * 0.2);                                  // sai de dentro da luminária
	POSITION = PROJECTION_MATRIX * (c + vec4(VERTEX.xy * t, 0.0, 0.0));
}
void fragment() {
	float d = length(UV - 0.5) * 2.0;
	float a = pow(max(1.0 - d, 0.0), 2.6) * 0.16 + exp(-d * d * 90.0) * 1.6;
	ALBEDO = cor.rgb * a * cor.a * noite * smoothstep(1500.0, 700.0, longe) * smoothstep(0.4, 2.0, longe);
}
