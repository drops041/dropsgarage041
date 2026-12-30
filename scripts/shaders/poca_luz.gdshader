shader_type spatial;
// (30/12) clarão no chão embaixo dos postes de longe (os de perto têm luz de verdade: some quando a câmera chega)
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
global uniform float noite;
varying float longe;
void vertex() { longe = length((MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz); }
void fragment() {
	float d = length(UV - 0.5) * 2.0;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	ALBEDO = vec3(1.0, 0.70, 0.42) * pow(max(1.0 - d, 0.0), 1.3) * 0.17 * noite * smoothstep(520.0, 380.0, longe);     // aqui a luz de verdade não chega no asfalto
#else
	ALBEDO = vec3(1.0, 0.66, 0.36) * pow(max(1.0 - d, 0.0), 1.6) * 0.085 * noite * smoothstep(62.0, 95.0, longe) * smoothstep(520.0, 380.0, longe);
#endif
}
