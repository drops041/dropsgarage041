shader_type sky;
// (30/12) noite de cidade: azul escuro em cima, clarão laranja das luzes no horizonte, estrela, lua e nuvem fina
uniform vec3 alto : source_color = vec3(0.020, 0.030, 0.075);
uniform vec3 meio : source_color = vec3(0.060, 0.065, 0.120);
uniform vec3 clarao : source_color = vec3(0.42, 0.25, 0.15);
uniform float estrelas = 1.0;
uniform float nuvens = 0.6;
float ac(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(ac(vec3(i, 1.0)), ac(vec3(i + vec2(1, 0), 1.0)), f.x), mix(ac(vec3(i + vec2(0, 1), 1.0)), ac(vec3(i + vec2(1, 1), 1.0)), f.x), f.y);
}
void sky() {
	float y = EYEDIR.y;
	float h = max(y, 0.0);
	vec3 c = mix(meio, alto, smoothstep(0.0, 0.55, h));
	float lado = 0.65 + 0.35 * sin(atan(EYEDIR.x, EYEDIR.z) * 1.0 + 0.8);         // o centro da cidade clareia mais um lado
	c += clarao * exp(-h * 7.5) * 0.42 * lado;
	// nuvem fina, clareada por baixo pela cidade
	if (y > 0.02) {
		vec2 p = EYEDIR.xz / (y + 0.18) * 1.1;
		float n = vn(p * 1.3) * 0.55 + vn(p * 3.1 + 4.0) * 0.3 + vn(p * 7.0) * 0.15;
		float nu = smoothstep(0.42, 0.78, n) * nuvens * smoothstep(0.02, 0.22, y);
		c = mix(c, vec3(0.050, 0.044, 0.056) + clarao * 0.10 * (1.0 - h), nu * 0.75);
		if (!AT_CUBEMAP_PASS) {
			vec3 d = EYEDIR * 330.0;
			vec3 q = floor(d);
			float e = ac(q);
			float s = smoothstep(0.9965, 1.0, e) * smoothstep(0.62, 0.05, length(fract(d) - 0.5) * 1.6);
			c += vec3(0.85, 0.9, 1.0) * s * estrelas * smoothstep(0.08, 0.45, y) * (1.0 - nu) * 1.4;
		}
	}
	if (LIGHT0_ENABLED) {
		float a = acos(clamp(dot(EYEDIR, LIGHT0_DIRECTION), -1.0, 1.0));
		float disco = smoothstep(0.022, 0.019, a);
		vec2 m = (EYEDIR.xy - LIGHT0_DIRECTION.xy) * 90.0;
		c += vec3(1.0, 0.96, 0.86) * disco * (0.9 + 0.5 * vn(m * 1.6 + 9.0));
		c += vec3(0.30, 0.34, 0.45) * exp(-a * 16.0) * 0.35;
	}
	if (y < 0.0) {
		c = mix(c, vec3(0.012, 0.012, 0.016), smoothstep(0.0, -0.12, y));
	}
	COLOR = c;
}
