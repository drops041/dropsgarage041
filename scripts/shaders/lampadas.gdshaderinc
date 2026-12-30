// (30i) AS LÂMPADAS DA DROPS REFLETIDAS NA LATARIA E NO VIDRO, uma por uma, no lugar certo.
// A sonda de reflexo do salão tira a foto de 3,35 m de altura, acima das lâmpadas penduradas: na lataria elas apareciam como se
// estivessem no chão. Aqui cada tubo é uma linha (de A até B) e a conta é onde o reflexo do olho passa perto dela.
// Só nos carros de CarroVisual.DE_PERTO. Medidas no espaço da Drops (as mesmas de scripts/oficina_luz.gd): se mudar lâmpada de lugar, mude aqui.
uniform bool de_perto = false;
uniform vec4 drops0 = vec4(1.0, 0.0, 0.0, 100000.0);     // mundo -> Drops (linhas da matriz); longe = nenhuma lâmpada
uniform vec4 drops1 = vec4(0.0, 1.0, 0.0, 0.0);
uniform vec4 drops2 = vec4(0.0, 0.0, 1.0, 0.0);

const int N_SALAO = 15;
const vec3 SALAO_A[15] = {
	vec3(0.06, 2.98, 16.01), vec3(0.06, 2.98, 17.59),                                                       // X
	vec3(2.10, 2.98, 15.60), vec3(2.10, 2.98, 17.00), vec3(2.10, 2.98, 15.60), vec3(3.50, 2.98, 15.60),     // quadrado
	vec3(2.20, 2.53, 22.90), vec3(3.60, 2.53, 22.90), vec3(2.90, 2.53, 21.90),                              // triângulo
	vec3(0.60, 4.08, 24.60), vec3(0.60, 4.08, 26.80), vec3(5.20, 4.08, 21.00), vec3(5.20, 4.08, 25.50),     // tubos do teto
	vec3(4.16, 4.22, 14.25), vec3(7.28, 4.22, 14.25)
};
const vec3 SALAO_B[15] = {
	vec3(1.64, 2.98, 17.59), vec3(1.64, 2.98, 16.01),
	vec3(3.50, 2.98, 15.60), vec3(3.50, 2.98, 17.00), vec3(2.10, 2.98, 17.00), vec3(3.50, 2.98, 17.00),
	vec3(3.60, 2.53, 22.90), vec3(2.90, 2.53, 21.90), vec3(2.20, 2.53, 22.90),
	vec3(3.40, 4.08, 24.60), vec3(3.40, 4.08, 26.80), vec3(7.40, 4.08, 21.00), vec3(7.40, 4.08, 25.50),
	vec3(4.16, 4.22, 19.95), vec3(7.28, 4.22, 19.95)
};
const vec3 ARO = vec3(2.80, 2.52, 19.80);                // a "bolinha": aro de 65 cm de raio
const int N_CABINE = 14;
const vec3 CABINE_A[14] = {
	vec3(-4.35, 3.56, 15.2), vec3(-4.35, 3.56, 17.4), vec3(-4.35, 3.56, 19.6), vec3(-4.35, 3.56, 21.8),     // painéis de LED
	vec3(-5.07, 1.25, 14.7), vec3(-5.07, 1.25, 16.9), vec3(-5.07, 1.25, 19.1), vec3(-5.07, 1.25, 21.3),     // tubos em pé
	vec3(-4.10, 1.25, 13.63), vec3(-1.30, 1.25, 13.63), vec3(-3.90, 1.25, 23.37), vec3(-1.30, 1.25, 23.37),
	vec3(-0.33, 1.25, 13.95), vec3(-0.33, 1.25, 23.05)
};
const vec3 CABINE_B[14] = {
	vec3(-0.95, 3.56, 15.2), vec3(-0.95, 3.56, 17.4), vec3(-0.95, 3.56, 19.6), vec3(-0.95, 3.56, 21.8),
	vec3(-5.07, 2.85, 14.7), vec3(-5.07, 2.85, 16.9), vec3(-5.07, 2.85, 19.1), vec3(-5.07, 2.85, 21.3),
	vec3(-4.10, 2.85, 13.63), vec3(-1.30, 2.85, 13.63), vec3(-3.90, 2.85, 23.37), vec3(-1.30, 2.85, 23.37),
	vec3(-0.33, 2.85, 13.95), vec3(-0.33, 2.85, 23.05)
};

vec3 na_drops(vec3 p, float w) {
	vec4 v = vec4(p, w);
	return vec3(dot(drops0, v), dot(drops1, v), dot(drops2, v));
}

// x = lâmpada nítida (verniz), y = clarão macio em volta dela (tinta por baixo do verniz)
vec2 soma_lampada(float d, float t, float raio, float abre) {
	float bl = max(t * abre, 0.004);                                       // o quanto o reflexo borra a essa distância
	float nit = smoothstep(raio + bl, max(raio - bl, 0.0), d) * raio / max(raio, bl);
	float g = d / (0.10 + t * 0.16);
	return vec2(nit, exp(-g * g) * (0.35 + raio) / (0.6 + t * 0.35));
}

vec2 uma_lampada(vec3 p, vec3 r, vec3 a, vec3 b, float raio, float abre) {
	vec3 u = b - a;
	vec3 w = p - a;
	float ru = dot(r, u);
	float rw = dot(r, w);
	float den = dot(u, u) - ru * ru;
	float s = den > 0.0001 ? clamp((dot(u, w) - ru * rw) / den, 0.0, 1.0) : 0.5;
	float t = max(s * ru - rw, 0.0);
	return soma_lampada(length(w + r * t - u * s), t, raio, abre);
}

// p e r no mundo; abre = quanto a superfície borra o reflexo (0 = espelho)
vec2 reflexo_lampadas(vec3 p_mundo, vec3 r_mundo, float abre) {
	vec3 p = na_drops(p_mundo, 1.0);
	if (p.y < -0.5 || p.y > 4.3 || p.z < 13.4 || p.z > 28.9 || p.x < -5.2 || p.x > 8.7) return vec2(0.0);
	vec3 r = normalize(na_drops(r_mundo, 0.0));
	vec2 l = vec2(0.0);
	if (p.x < -0.34 && p.z < 23.5) {
		for (int i = 0; i < N_CABINE; i++) {
			l += uma_lampada(p, r, CABINE_A[i], CABINE_B[i], i < 4 ? 0.15 : 0.022, abre) * (i < 4 ? 0.30 : 0.5);
		}
	} else {
		for (int i = 0; i < N_SALAO; i++) {
			l += uma_lampada(p, r, SALAO_A[i], SALAO_B[i], 0.034, abre);
		}
		if (r.y > 0.03) {
			float t = (ARO.y - p.y) / r.y;
			if (t > 0.0 && t < 14.0) {
				vec2 h = p.xz + r.xz * t - ARO.xz;
				l += soma_lampada(abs(length(h) - 0.65) * max(r.y, 0.25), t, 0.034, abre);
			}
		}
	}
	return min(l, vec2(1.0, 1.6));
}
