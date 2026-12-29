shader_type spatial;
// (29/12) copa das árvores leves: cartões com a foto do galho. A luz é redonda (normal da copa, dos dois lados), a folha
// deixa passar um pouco de sol e balança com o vento. De longe o recorte não some (compensa o mipmap).
render_mode cull_disabled, alpha_to_coverage;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 tom : source_color = vec3(1.0);
uniform float clara = 1.0;
uniform float vento = 0.07;
varying vec3 nv;
varying float dif;

void vertex() {
	nv = (MODELVIEW_NORMAL_MATRIX * NORMAL).xyz;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 c = MODEL_MATRIX[3].xz;
	dif = fract(sin(dot(c, vec2(12.9898, 78.233))) * 43758.5453);
	float f = COLOR.a * vento;
	float t = TIME + dif * 6.0;
	VERTEX.x += (sin(t * 1.1 + w.y * 0.35) * 0.9 + sin(t * 3.7 + w.x * 1.9 + w.z) * 0.35) * f;
	VERTEX.z += (sin(t * 0.9 + w.y * 0.3 + 1.7) * 0.7 + sin(t * 4.3 + w.z * 2.1) * 0.35) * f;
}

void fragment() {
	vec4 c = texture(tex, UV);
	vec2 tam = vec2(textureSize(tex, 0));
	vec2 px = UV * tam;
	float m = 0.5 * log2(max(dot(dFdx(px), dFdx(px)), dot(dFdy(px), dFdy(px))));
	ALBEDO = c.rgb * COLOR.rgb * tom * clara * mix(0.82, 1.14, dif);
	ALPHA = c.a * (1.0 + max(m, 0.0) * 0.28);
	ALPHA_SCISSOR_THRESHOLD = 0.42;
	ALPHA_ANTIALIASING_EDGE = 0.25;
	ALPHA_TEXTURE_COORDINATE = px;
	NORMAL = normalize(nv);
	ROUGHNESS = 0.8;
	SPECULAR = 0.2;
	BACKLIGHT = ALBEDO * 0.55;
}
