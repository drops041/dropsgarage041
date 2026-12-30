// (30/12) HORA DO DIA E CHÃO MOLHADO, iguais pra rua inteira (valores globais: scripts/hora.gd)
global uniform float noite;       // 0 = fim de tarde, 1 = noite
global uniform float molhado;     // 0 = seco, 1 = acabou de chover

float acaso2(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float mancha(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(acaso2(i), acaso2(i + vec2(1.0, 0.0)), f.x), mix(acaso2(i + vec2(0.0, 1.0)), acaso2(i + vec2(1.0, 1.0)), f.x), f.y);
}

// xz = posição no mundo; quanto = 1 molha, 0 não (grama, parede); poca_ok = quanto pode juntar poça (0 em ladeira)
void molhar(vec2 xz, float quanto, float poca_ok, vec3 cima, inout vec3 cor, inout float asp, inout float brilho, inout vec3 n) {
	if (molhado > 0.001 && quanto > 0.01) {
		float m = molhado * quanto;
		float b = mancha(xz * 0.19) * 0.58 + mancha(xz * 0.63 + 17.3) * 0.30 + mancha(xz * 2.3 + 5.1) * 0.12;
		float seco = smoothstep(0.30, 0.42, b);                       // uns pedaços já secaram
		float poca = smoothstep(0.615, 0.665, b) * poca_ok;
		cor *= mix(1.0, mix(0.72, 0.42, seco) * mix(1.0, 0.7, poca), m);
		asp = mix(asp, mix(mix(0.55, 0.26, seco), 0.025, poca), m);
		brilho = mix(brilho, 0.5, m);
		n = normalize(mix(n, cima, m * mix(0.35, 0.985, poca)));
	}
}

// (30/12) sujeirinha de perto: folha seca, papel e bituca no chão, óleo pingado no asfalto. Some com a distância
void sujar(vec2 xz, float dist, float quanto, float asfalto, inout vec3 cor, inout float asp) {
	float some = (1.0 - smoothstep(14.0, 26.0, dist)) * quanto;
	if (some > 0.01) {
		for (int k = 0; k < 2; k++) {
			vec2 p = xz * (k == 0 ? 3.1 : 4.7) + float(k) * 31.7;
			vec2 q = floor(p);
			float junta = smoothstep(0.50, 0.80, mancha(q * 0.045 + 7.0));            // o vento junta em montinho
			float a = acaso2(q + 3.7);
			if (a < 0.02 + junta * 0.42) {
				float g = acaso2(q + 11.1) * 6.2832;
				vec2 f = (fract(p) - 0.5 - (vec2(acaso2(q + 1.3), acaso2(q + 2.9)) - 0.5) * 0.45);
				f = vec2(cos(g) * f.x - sin(g) * f.y, sin(g) * f.x + cos(g) * f.y);
				float t = mix(0.10, 0.17, acaso2(q + 5.5));
				float lado = f.y / (0.42 * (1.0 - pow(abs(f.x / t), 1.6) * 0.95));      // folha: pontuda nas duas pontas
				float folha = step(abs(f.x), t) * step(abs(lado), t);
				float tom = acaso2(q + 8.2);
				vec3 c = mix(vec3(0.085, 0.040, 0.014), vec3(0.23, 0.125, 0.028), tom);
				c = tom > 0.9 ? vec3(0.42, 0.40, 0.36) : c;                                      // um ou outro papelzinho
				c *= 0.75 + 0.5 * smoothstep(0.012, 0.0, abs(f.y));                            // nervura
				cor = mix(cor, c * mix(1.0, 0.6, molhado), folha * some);
				asp = mix(asp, mix(0.8, 0.35, molhado), folha * some);
			}
		}
	}
	float longe = (1.0 - smoothstep(30.0, 60.0, dist)) * asfalto;
	if (longe > 0.01) {
		vec2 p = xz / 3.7;
		vec2 q = floor(p);
		if (acaso2(q + 21.0) < 0.34) {
			vec2 f = (fract(p) - 0.5 - (vec2(acaso2(q + 4.1), acaso2(q + 6.3)) - 0.5) * 0.5) * 3.7;
			float r = mix(0.10, 0.42, pow(acaso2(q + 9.4), 2.0));
			float d = length(f * vec2(1.0, 0.8)) / r + (mancha(xz * 9.0) - 0.5) * 0.7;
			float o = smoothstep(1.1, 0.55, d) * longe * 0.72;
			o = max(o, smoothstep(0.62, 0.7, mancha(xz * 21.0)) * smoothstep(2.4, 1.0, d) * longe * 0.5);   // pingos em volta
			cor *= 1.0 - 0.72 * o;
			asp = mix(asp, 0.42, o * 0.7);
			// óleo na água faz arco-íris
			vec3 iris = 0.5 + 0.5 * cos(6.2832 * (d * 1.6 + vec3(0.0, 0.33, 0.67)));
			cor += iris * 0.03 * o * molhado;
		}
	}
}
