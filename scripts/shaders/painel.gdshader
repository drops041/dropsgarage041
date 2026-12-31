// (30/12) painel do carro: mostradores (com ponteiro que mexe), rádio, ar e saída de ar. A arte vem de ferramentas/painel_arte.py:
// "cor" é o que se vê com luz, "luz" é o que acende sozinho com o carro ligado (mais forte à noite)
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

global uniform float noite;
uniform sampler2D cor : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D luz : source_color, hint_default_black, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec2 tam = vec2(1.0);              // tamanho da arte em pontos
uniform vec4 r1 = vec4(0.0);               // ponteiro do giro: x, y, tamanho, 1 = tem
uniform vec4 r2 = vec4(0.0);               // ponteiro da velocidade
uniform vec4 arco = vec4(-135.0, 135.0, -135.0, 135.0);     // de onde até onde cada ponteiro anda (graus, 0 = pra cima)
uniform vec2 comeco = vec2(-0.2);           // de onde o ponteiro sai (fração do tamanho); acima de zero não desenha o miolo
uniform vec3 cor_ponteiro : source_color = vec3(1.0, 0.16, 0.06);
uniform float giro = 0.0;                  // 0 a 1
uniform float vel = 0.0;
uniform float ligado = 0.0;
uniform float brilho = 1.0;
varying float aa;

float ponteiro(vec2 p, vec4 r, float grau, float g, float ini, out float eixo) {
	vec2 q = p - r.xy;
	float a = radians(grau);
	vec2 d = vec2(sin(a), -cos(a));
	float l = dot(q, d);
	float s = abs(dot(q, vec2(-d.y, d.x)));
	float larg = mix(0.034, 0.014, clamp(l / r.z, 0.0, 1.0)) * r.z;
	float f = (1.0 - smoothstep(larg - g, larg + g, s)) * step(ini * r.z, l) * (1.0 - smoothstep(0.90 * r.z - g, 0.90 * r.z + g, l));
	eixo = (1.0 - smoothstep(0.12 * r.z - g, 0.12 * r.z + g, length(q))) * r.w * step(ini, 0.0);
	return f * r.w;
}

void fragment() {
	vec4 c = texture(cor, UV);
	vec3 e = texture(luz, UV).rgb;
	vec3 al = c.rgb;
	if (r1.w + r2.w > 0.0) {
		vec2 p = UV * tam;
		float g = max(length(fwidth(p)) * 0.6, 0.6);
		float e1; float e2;
		float f = ponteiro(p, r1, mix(arco.x, arco.y, giro), g, comeco.x, e1) + ponteiro(p, r2, mix(arco.z, arco.w, vel), g, comeco.y, e2);
		f = clamp(f, 0.0, 1.0);
		al = mix(al, cor_ponteiro, f);
		e = mix(e, cor_ponteiro * 1.25, f);
		float x = clamp(e1 + e2, 0.0, 1.0);
		al = mix(al, vec3(0.03), x);
		e *= 1.0 - x;
	}
	ALBEDO = al;
	EMISSION = e * ligado * brilho * mix(0.55, 0.85, noite);
	ROUGHNESS = 0.45;
	SPECULAR = 0.35;
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
