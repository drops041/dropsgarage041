// Pintura do carro: cor base + segunda cor na lateral (pérola / camaleão), flocos metálicos e verniz refletindo o ambiente
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;
#include "res://scripts/shaders/reflexo.gdshaderinc"
#include "res://scripts/shaders/lampadas.gdshaderinc"

uniform vec3 cor : source_color = vec3(0.9);
uniform vec3 cor2 : source_color = vec3(0.6, 0.4, 0.9);
uniform float flip : hint_range(0.0, 1.0) = 0.0;      // quanto a 2ª cor aparece de lado
uniform float metal : hint_range(0.0, 1.0) = 0.5;
uniform float aspereza : hint_range(0.0, 1.0) = 0.25;
uniform float verniz : hint_range(0.0, 1.0) = 1.0;
uniform float flocos : hint_range(0.0, 1.0) = 0.6;
// (fase 2) desgaste: carro velho. 0 = novo. Cada peça pode ter o seu (semente muda o desenho)
uniform float ferrugem : hint_range(0.0, 1.0) = 0.0;
uniform float sujeira : hint_range(0.0, 1.0) = 0.0;
uniform float amassado : hint_range(0.0, 1.0) = 0.0;
uniform vec3 semente = vec3(0.0);
// (19/12) REFORMA: tinta velha (queimada de sol, sem brilho, verniz descascando) e AMASSADOS de verdade:
// até 12 pontos no espaço do corpo do carro (xyz = centro, w = raio em m) com a fundura (m) de cada um.
// Valem igual pra lataria e pras peças (todas usam o mesmo espaço do corpo), em qualquer carro.
uniform float velha : hint_range(0.0, 1.0) = 0.0;
uniform int n_dentes = 0;
uniform vec4 dentes[12];
uniform float dentes_fundo[12];
uniform bool mostrar_dentes = false;   // martelinho na mão: contorno amarelo em volta de cada amassado
// lixa: grade 3D igual à da tinta (R = quanto foi lixado, 0..1)
uniform bool tem_lixa = false;
uniform sampler3D lixa : filter_linear, repeat_disable;
uniform vec3 lixa_min = vec3(0.0);
uniform vec3 lixa_tam = vec3(1.0);
// (23/12) POLIMENTO: tinta que acabou de sair da pistola fica com "casca de laranja" e meio opaca (fosca = 1, ou a
// própria tinta da grade). Só fica lisa e espelhada depois da politriz: grade 'polir' (A = quanto já poliu) ou polido
uniform float fosca : hint_range(0.0, 1.0) = 0.0;
uniform float pele_tinta : hint_range(0.0, 1.0) = 1.0;   // casca da tinta que está saindo da pistola (nível do pintor)
uniform bool polido = false;
uniform bool tem_polir = false;
uniform sampler3D polir : filter_linear, repeat_disable;
uniform vec3 polir_min = vec3(0.0);
uniform vec3 polir_tam = vec3(1.0);
// (23/12) LAVAGEM com a WAP: onde a água já passou (A = quanto) a sujeira some
uniform bool tem_lavada = false;
uniform sampler3D lavada : filter_linear, repeat_disable;
uniform vec3 lavada_min = vec3(0.0);
uniform vec3 lavada_tam = vec3(1.0);
// (visual 2, padrão CSR) PBR de verdade: o motor faz o reflexo (céu HDR do estúdio / sonda da rua) com fresnel,
// verniz por cima e oclusão. Ligado por carro (carros.json "visual": 2); os outros seguem no modo antigo.
uniform bool pbr = false;
// (18/12) SIMULADOR DE PINTURA: tinta da pistola (scripts/camada_tinta.gd), uma grade 3D em volta do carro.
// RGB = cor (sRGB), A = espessura (0,5 = uma demão). Posição no espaço do corpo do carro com as peças fechadas
// (rep0..rep2 = linhas da matriz malha -> carro, uma por malha), então porta aberta continua no lugar certo.
uniform bool tem_camada = false;
uniform sampler3D camada : filter_linear, repeat_disable;
uniform vec3 camada_min = vec3(0.0);
uniform vec3 camada_tam = vec3(1.0);
instance uniform vec4 rep0 = vec4(1.0, 0.0, 0.0, 0.0);
instance uniform vec4 rep1 = vec4(0.0, 1.0, 0.0, 0.0);
instance uniform vec4 rep2 = vec4(0.0, 0.0, 1.0, 0.0);

varying vec3 p_local;
varying vec3 p_carro;

float h3(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

// ruído suave 3D (valor) e fbm: manchas de ferrugem, sujeira e amassados
float ruido(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

float fbm(vec3 p) {
	float s = 0.0;
	float a = 0.5;
	for (int k = 0; k < 4; k++) {
		s += a * ruido(p);
		p = p * 2.03 + vec3(1.7, 9.2, 3.1);
		a *= 0.5;
	}
	return s;
}

// (19/12) gira a cor no círculo das cores (pérola/camaleão: a tinta muda de tom conforme o ângulo)
vec3 gira_matiz(vec3 c, float a) {
	const vec3 k = vec3(0.57735);
	float ca = cos(a * 6.2831853);
	float sa = sin(a * 6.2831853);
	return max(c * ca + cross(k, c) * sa + k * dot(k, c) * (1.0 - ca), vec3(0.0));
}

// amassado: "buracos" suaves espalhados (0 = liso, 1 = fundo do amassado)
float campo_amassado(vec3 p) {
	// (21/11) menos manchas e mais espalhadas: antes parecia a lataria toda enrugada
	return smoothstep(0.55, 0.74, fbm(p * 1.35 + semente * 3.7));
}

// amassados de verdade: soma das "covas" (m pra dentro). anel = contorno pra mostrar onde bater
float campo_dentes(vec3 p, out float anel) {
	float h = 0.0;
	anel = 0.0;
	for (int i = 0; i < 12; i++) {
		if (i >= n_dentes) break;
		float r = dentes[i].w;
		float d = distance(p, dentes[i].xyz) / r;
		if (d < 1.0) {
			float k = 1.0 - d * d;
			// cova lisa no meio + um vinco (dobra) perto da borda, como lata amassada de verdade
			h += (k * k + 0.18 * sin(d * 9.0) * k) * dentes_fundo[i];
			anel = max(anel, smoothstep(0.8, 0.9, d) * (1.0 - smoothstep(0.96, 1.0, d)) * step(0.002, dentes_fundo[i]));
		}
	}
	return h;
}

// (30i) a mesma cova, lisa por dentro e com a beirada um pouco levantada, já com a inclinação dela (g) em cada ponto.
// Antes a inclinação vinha da diferença entre pontos vizinhos da tela: saía em quadradinhos, a tinta pontilhada nos amassados
float campo_dentes_liso(vec3 p, out float anel, out vec3 g) {
	float h = 0.0;
	anel = 0.0;
	g = vec3(0.0);
	for (int i = 0; i < 12; i++) {
		if (i >= n_dentes) break;
		float r = dentes[i].w;
		vec3 v = p - dentes[i].xyz;
		float d = length(v) / r;
		if (d < 1.0) {
			float k = 1.0 - d * d;
			float c = (d - 0.74) / 0.16;
			float b = 0.16 * exp(-c * c);
			h += (k * k - b * k) * dentes_fundo[i];
			float df = -4.0 * d * k + b * (2.0 * c / 0.16 * k + 2.0 * d);
			g += v * (df * dentes_fundo[i] / max(d * r * r, 1e-5));
			anel = max(anel, smoothstep(0.8, 0.9, d) * (1.0 - smoothstep(0.96, 1.0, d)) * step(0.002, dentes_fundo[i]));
		}
	}
	return h;
}

// (30i) ruído com conta de número inteiro: o ruido() de cima erra um tiquinho na divisa de cada quadradinho, e na inclinação
// isso vira uma risca (desenho de tijolinho). Este dá sempre o mesmo valor dos dois lados
float hi(ivec3 c) {
	uvec3 v = uvec3(c + ivec3(4096)) * 1664525u + 1013904223u;
	v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
	v ^= v >> 16u;
	v.x += v.y * v.z;
	return float(v.x >> 8u) / 16777215.0;
}

float ruido_liso(vec3 p) {
	ivec3 i = ivec3(floor(p));
	vec3 f = fract(p);
	f = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	return mix(mix(mix(hi(i), hi(i + ivec3(1, 0, 0)), f.x), mix(hi(i + ivec3(0, 1, 0)), hi(i + ivec3(1, 1, 0)), f.x), f.y),
		mix(mix(hi(i + ivec3(0, 0, 1)), hi(i + ivec3(1, 0, 1)), f.x), mix(hi(i + ivec3(0, 1, 1)), hi(i + ivec3(1, 1, 1)), f.x), f.y), f.z);
}

// amassado geral nos carros de perto: ondas largas de lata batida (30 a 60 cm)
float campo_amassado_liso(vec3 p) {
	vec3 q = p * 2.1 + semente * 3.7;
	mat3 gira = mat3(vec3(0.8, 0.36, -0.48), vec3(-0.6, 0.48, -0.64), vec3(0.0, 0.8, 0.6));      // torce o desenho: sem linha reta
	return smoothstep(0.42, 0.8, ruido_liso(gira * q) * 0.7 + ruido_liso(gira * gira * q * 1.9 + vec3(5.3)) * 0.3);
}

// (30i) casca de laranja nos carros de perto: só a onda maior (a fina dava menos de 3 pontos da tela e virava quadriculado)
float onda_verniz(vec3 p, float fraca, float forte) {
	float h = fraca > 0.001 ? ruido_liso(p * 150.0) * fraca : 0.0;
	if (forte > 0.001) h += (ruido_liso(p * 85.0) + 0.45 * ruido_liso(p * 190.0 + vec3(1.7))) * forte;
	return h;
}

void vertex() {
	vec4 v4 = vec4(VERTEX, 1.0);
	p_carro = vec3(dot(rep0, v4), dot(rep1, v4), dot(rep2, v4));
	// (30i) a medida de dentro de alguns modelos não é metro (Saveiro G5): as manchas saíam miudinhas e o amassado virava um pontilhado
	p_local = de_perto ? p_carro : VERTEX;
	if (amassado > 0.001) {
		if (de_perto) VERTEX -= NORMAL * campo_amassado_liso(p_local) * amassado * 0.008 / max(length(vec3(rep0.x, rep1.x, rep2.x)), 1e-4);   // 8 mm: mais que isso abre a emenda das chapas
		else VERTEX -= NORMAL * campo_amassado(p_local) * amassado * 0.045;   // até 4,5 cm pra dentro
	}
	if (n_dentes > 0) {
		float an;
		vec3 g;
		VERTEX -= NORMAL * (de_perto ? campo_dentes_liso(p_carro, an, g) : campo_dentes(p_carro, an));
	}
}

void fragment() {
	float suj = sujeira;
	if (tem_lavada) suj *= 1.0 - smoothstep(0.08, 0.6, texture(lavada, (p_carro - lavada_min) / lavada_tam).a * 2.0);
	// (19/12) alguns modelos (Hilux, ...) têm a normal virada pra dentro em partes da lataria: a tinta ficava
	// preta/manchada (o metal refletia o chão) e o pérola mudava de cor olhando de frente. Desvira pela face real
	vec3 ng = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	if (dot(ng, VIEW) < 0.0) ng = -ng;
	if (dot(NORMAL, ng) < -0.05) NORMAL = -NORMAL;
	// amassado: entorta a normal (a luz mostra o amassado mesmo onde a malha é pouco detalhada)
	if (amassado > 0.001) {
		float h = (de_perto ? campo_amassado_liso(p_local) * 0.16 : campo_amassado(p_local)) * amassado;
		vec3 dpdx = dFdx(VERTEX);
		vec3 dpdy = dFdy(VERTEX);
		vec3 r1 = cross(dpdy, NORMAL);
		vec3 r2 = cross(NORMAL, dpdx);
		float det = dot(dpdx, r1);
		if (abs(det) > 1e-9) {
			float hx = de_perto ? campo_amassado_liso(p_local + dFdx(p_local)) * 0.16 * amassado - h : dFdx(h);
			float hy = de_perto ? campo_amassado_liso(p_local + dFdy(p_local)) * 0.16 * amassado - h : dFdy(h);
			vec3 grad = (hx * r1 + hy * r2) / det;
			NORMAL = normalize(NORMAL - grad * 0.22);
		}
	}
	// amassados de verdade: a luz mostra a cova (a malha do carro nem sempre tem detalhe pra afundar)
	float anel_dente = 0.0;
	float h_dente = 0.0;
	if (n_dentes > 0) {
		vec3 g_dente = vec3(0.0);
		if (de_perto) h_dente = campo_dentes_liso(p_carro, anel_dente, g_dente);
		else h_dente = campo_dentes(p_carro, anel_dente);
		vec3 dpdx = dFdx(VERTEX);
		vec3 dpdy = dFdy(VERTEX);
		vec3 r1 = cross(dpdy, NORMAL);
		vec3 r2 = cross(NORMAL, dpdx);
		float det = dot(dpdx, r1);
		if (abs(det) > 1e-12) {
			float hx = de_perto ? -dot(g_dente, dFdx(p_carro)) : dFdx(-h_dente);
			float hy = de_perto ? -dot(g_dente, dFdy(p_carro)) : dFdy(-h_dente);
			vec3 grad = (hx * r1 + hy * r2) / det;
			NORMAL = normalize(NORMAL - grad * 2.5);   // exagera um pouco: amassado de 1-2 cm aparece bem
		}
	}
	vec3 n_m = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 v_m = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	float nv = dot(NORMAL, VIEW);
	float lado = pow(1.0 - clamp(nv, 0.0, 1.0), 1.6);
	// (19/12) pérola/camaleão: de frente a cor 1, virando de lado vai pra cor 2 e, no camaleão, ainda passa
	// pra um 3º tom (a cor 2 girada) bem no contorno — como a tinta "flip-flop" de verdade
	float ang = 1.0 - clamp(nv, 0.0, 1.0);
	float t1 = smoothstep(0.08, 0.78, ang) * flip;
	vec3 base = mix(cor, cor2, t1);
	float cama = smoothstep(0.7, 1.0, flip);
	if (cama > 0.0) {
		base = mix(base, gira_matiz(cor2, 0.14), smoothstep(0.62, 0.98, ang) * cama * 0.85);
	}
	// flocos: pontinhos que brilham quando chegam perto (somem de longe pra não serrilhar)
	vec3 cel = floor(p_local * 900.0);
	float perto = 1.0 - smoothstep(0.0006, 0.0025, length(fwidth(p_local)));
	float floco = step(0.95, h3(cel)) * perto * flocos * metal;
	vec3 r_m = reflect(-v_m, n_m);
	vec3 amb_borrado = amostra_reflexo(r_m, clamp(aspereza * 1.6, 0.25, 1.0));
	vec3 amb_nitido = amostra_reflexo(r_m, 0.0);
	float f = fresnel(0.045, nv);
	// (fase 2) desgaste: ferrugem (mais embaixo e nas bordas das manchas), sujeira (embaixo) e tinta desbotada
	float baixo = 1.0 - clamp((p_local.y - 0.15) / 0.9, 0.0, 1.0);
	float m_fer = 0.0;
	float m_suj = 0.0;
	vec3 cor_fer = vec3(0.0);
	if (ferrugem > 0.001) {
		float n = fbm(p_local * 5.5 + semente);
		float alvo = n * 0.75 + baixo * 0.45;
		float lim = 1.32 - ferrugem * 0.55;          // ferrugem 0,7 -> só as manchas mais fortes, quase sempre embaixo
		m_fer = smoothstep(lim, lim + 0.04, alvo);
		float borda = smoothstep(lim - 0.08, lim, alvo) - m_fer;   // tinta estufada em volta
		cor_fer = mix(vec3(0.20, 0.07, 0.025), vec3(0.52, 0.21, 0.06), fbm(p_local * 23.0 + semente));
		base = mix(base, base * 0.55 + vec3(0.12, 0.05, 0.0), clamp(borda, 0.0, 1.0) * 0.8);
	}
	if (suj > 0.001) {
		float n = fbm(p_local * 2.6 + semente * 1.3 + vec3(5.0));
		m_suj = clamp(suj * (0.35 + 0.65 * baixo) * smoothstep(0.25, 0.75, n + baixo * 0.3), 0.0, 0.85);
		base = mix(base, base * 0.75 + vec3(0.05), suj * 0.45);   // tinta queimada de sol
	}
	vec3 suj_cor = vec3(0.30, 0.26, 0.20);
	// tinta velha: desbota (fica clara e sem cor), perde o brilho e o verniz descasca em placas em cima
	float n_m_y = n_m.y;
	float casca = 0.0;
	if (velha > 0.001) {
		float lumv = dot(base, vec3(0.299, 0.587, 0.114));
		vec3 desb = mix(vec3(lumv), base, 0.5) * 0.85 + vec3(0.09);
		base = mix(base, desb, velha * 0.75);
		float topo = smoothstep(0.35, 0.85, n_m_y);
		casca = smoothstep(0.62, 0.66, fbm(p_carro * 4.0 + semente) + topo * 0.25 * velha) * velha;
		base = mix(base, base * 0.85 + vec3(0.12), casca);   // verniz descascado: mancha esbranquiçada
	}
	// amassado: a tinta trinca e esfola no fundo da cova
	if (h_dente > 0.004) {
		// (30i) nos carros de perto o esfolado é risco comprido, não bolinha
		float esf = smoothstep(0.004, 0.02, h_dente) * (de_perto ? 0.6 * smoothstep(0.5, 0.75, fbm(p_carro * vec3(16.0, 85.0, 16.0)))
			: smoothstep(0.45, 0.7, ruido(p_carro * 160.0)));
		base = mix(base, base * 0.55 + vec3(0.06), esf * 0.6);
	}
	// lixa: tira o brilho e a tinta velha; onde tinha ferrugem chega no metal
	float lx = 0.0;
	if (tem_lixa) {
		float l = texture(lixa, (p_carro - lixa_min) / lixa_tam).a * 2.0;   // A: 0,5 = uma passada
		lx = smoothstep(0.12, 0.75, l + (ruido(p_carro * 220.0) - 0.5) * 0.25);
		float lumv = dot(base, vec3(0.299, 0.587, 0.114));
		vec3 lixada = mix(vec3(lumv) * 0.7 + vec3(0.2), vec3(0.58, 0.59, 0.6), m_fer);   // tinta fosca / aço
		base = mix(base, lixada, lx);
		m_fer *= 1.0 - lx;
		m_suj *= 1.0 - lx;
		casca *= 1.0 - lx;
	}
	// (18/12) tinta da pistola por cima: fina deixa falha (manchado), na medida cobre liso (23/12: não escorre mais)
	float tinta = 0.0;
	if (tem_camada) {
		vec4 t = texture(camada, (p_carro - camada_min) / camada_tam);
		float esp = t.a * 2.0;                                   // em demãos (1,0 = certinho)
		// granulado fino (névoa seca, 2-3 mm) + manchas médias: a falha parece tinta de verdade, não a grade
		float grao = (ruido(p_carro * 380.0) - 0.5) * 0.45 + (ruido(p_carro * 95.0) - 0.5) * 0.2;
		float fina = 1.0 - smoothstep(0.4, 0.7, esp);            // só a tinta fina fica manchada
		tinta = smoothstep(0.1, 0.6, esp + grao * 0.6 * fina);   // (23/12) o que parece coberto É o que conta como coberto
		vec3 cor_t = pow(t.rgb, vec3(2.2));                       // sRGB -> linear
		// (19/12) o acabamento escolhido (pérola/camaleão) vale também pra tinta da pistola: a cor nova é a "de
		// frente" e vira pra cor 2 de lado. Antes só a cor de baixo (do menu) mudava de tom
		vec3 cor_tf = mix(cor_t, cor2, t1);
		if (cama > 0.0) {
			cor_tf = mix(cor_tf, gira_matiz(cor2, 0.14), smoothstep(0.62, 0.98, ang) * cama * 0.85);
		}
		base = mix(base, cor_tf, tinta);
		m_fer *= 1.0 - tinta;
		m_suj *= 1.0 - tinta;
		lx *= 1.0 - tinta;
		casca *= 1.0 - tinta;
	}
	// (23/12) quanto da tinta ainda está sem polir aqui (0 = lisa)
	float pol = polido ? 1.0 : 0.0;
	if (tem_polir && !polido) {
		pol = smoothstep(0.1, 0.65, texture(polir, (p_carro - polir_min) / polir_tam).a * 2.0);
	}
	float pele = max(fosca, tinta * pele_tinta) * (1.0 - pol);
	float gasta = clamp(velha * (1.0 - lx) * (1.0 - tinta) * 0.85 + lx, 0.0, 1.0);   // 1 = sem verniz nenhum
	float lisa = (1.0 - m_fer) * (1.0 - m_suj);   // onde a tinta ainda está boa (brilho, verniz e reflexo)
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
	if (pbr) {
		// tinta: base colorida (metálica de verdade) + verniz liso por cima. Sem brilho próprio (EMISSION):
		// quem reflete é o ambiente, então embaixo do carro e nas frestas fica escuro como na vida real.
		// flocos: cada pontinho é um "espelhinho" (mais metálico e mais liso) -> brilha quando pega luz
		vec3 celf = floor(p_local * 1400.0);
		float fl = h3(celf);
		float brilho_floco = smoothstep(0.82, 1.0, fl) * perto * flocos * metal;
		// (19/12) cada floco é um espelhinho torto: entorta a normal só nele, então cada um brilha num ângulo
		// diferente (cintila quando a câmera ou a luz mexe), em vez de todos acenderem juntos
		if (brilho_floco > 0.001) {
			vec3 rnd = vec3(h3(celf + 1.3), h3(celf + 7.1), h3(celf + 3.7)) * 2.0 - 1.0;
			NORMAL = normalize(NORMAL + rnd * 0.45 * brilho_floco * lisa);
		}
		// (19/12) casca de laranja: ondinha fina do verniz (a tinta de verdade nunca é um espelho perfeito).
		// Só de perto (de longe vira chiado) e bem fraca: aparece no reflexo das lâmpadas
		float perto2 = 1.0 - smoothstep(0.0008, 0.003, length(fwidth(p_local)));
		// (23/12) sem polir: ondas maiores e bem mais fortes (o reflexo da lâmpada fica todo tremido); polida: espelho
		float perto3 = 1.0 - smoothstep(0.0022, 0.008, length(fwidth(p_carro)));
		if (de_perto) perto2 = 1.0 - smoothstep(0.0005, 0.0014, length(fwidth(p_carro)));
		if ((perto2 > 0.001 || pele * perto3 > 0.001) && verniz > 0.0) {
			float hcx = 0.0;
			float hcy = 0.0;
			if (de_perto) {
				// diferença medida em cada ponto, não de 2 em 2: era isso que desenhava o quadriculado na porta do uno
				float fr = perto2 * (1.0 - pol);
				float fo = pele * perto3 * 13.0;
				float h0 = onda_verniz(p_carro, fr, fo);
				hcx = onda_verniz(p_carro + dFdx(p_carro), fr, fo) - h0;
				hcy = onda_verniz(p_carro + dFdy(p_carro), fr, fo) - h0;
			} else {
				float hc = (ruido(p_local * 150.0) + 0.5 * ruido(p_local * 310.0 + vec3(3.1))) * perto2 * (1.0 - pol)
					+ (ruido(p_carro * 85.0) + 0.45 * ruido(p_carro * 190.0 + vec3(1.7))) * pele * perto3 * 13.0;
				hcx = dFdx(hc);
				hcy = dFdy(hc);
			}
			vec3 dx2 = dFdx(VERTEX);
			vec3 dy2 = dFdy(VERTEX);
			vec3 q1 = cross(dy2, NORMAL);
			vec3 q2 = cross(NORMAL, dx2);
			float dt2 = dot(dx2, q1);
			if (abs(dt2) > 1e-12) {
				vec3 g2 = (hcx * q1 + hcy * q2) / dt2;
				NORMAL = normalize(NORMAL - g2 * 0.00006 * verniz * lisa);
			}
		}
		vec3 alb2 = base * (1.0 - metal * 0.2);
		alb2 = mix(alb2, suj_cor, m_suj);
		alb2 = mix(alb2, cor_fer, m_fer);
		ALBEDO = alb2;
		// cor clara (branco, prata pérola) é pouco metálica de verdade: o metal escurece a base e deixa cinza
		float lum = dot(base, vec3(0.299, 0.587, 0.114));
		// (19/12) era até 0,85: cor escura/forte ficava quase só reflexo e, embaixo do paralama (que reflete o
		// chão escuro), virava mancha preta. Tinta metálica de verdade é cor + flocos + verniz por cima
		float met = metal >= 0.97 ? 1.0 : metal * mix(0.5, 0.2, smoothstep(0.35, 0.85, lum));   // cromado continua espelho
		METALLIC = clamp(met + brilho_floco * 0.6, 0.0, 1.0) * lisa * (1.0 - gasta * 0.6);
		ROUGHNESS = mix(clamp(mix(0.42, 0.24, metal) + aspereza * 0.3 - brilho_floco * 0.25, 0.08, 1.0), 0.92, 1.0 - lisa);
		ROUGHNESS = mix(ROUGHNESS, 0.75, gasta);
		ROUGHNESS = mix(ROUGHNESS, max(ROUGHNESS, 0.5), pele);
		SPECULAR = 0.5;
		CLEARCOAT = verniz * lisa * (1.0 - suj * 0.6) * (1.0 - gasta) * (1.0 - casca) * (1.0 - pele * 0.45);
		CLEARCOAT_ROUGHNESS = clamp((0.02 + aspereza * 0.15) * (1.0 - pol * 0.85) + suj * 0.3 + pele * 0.3, 0.0, 1.0);
		EMISSION = vec3(1.0, 0.82, 0.1) * anel_dente * (mostrar_dentes ? 1.5 : 0.0);
		if (de_perto) {
			// (30i) as lâmpadas da oficina no verniz: risco nítido (verniz) + clarão macio (tinta por baixo)
			vec3 n_v = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
			vec3 r_v = reflect(-v_m, n_v);
			float abre = 0.004 + CLEARCOAT_ROUGHNESS * 0.10 + pele * 0.05 + length(fwidth(r_v)) * 0.6;
			vec2 lamp = reflexo_lampadas((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, r_v, abre);
			float fv = fresnel(0.045, dot(NORMAL, VIEW));
			EMISSION += vec3(0.95, 0.98, 1.0) * lamp.x * (0.75 + fv * 9.0) * CLEARCOAT;
			EMISSION += mix(base, vec3(1.0), 0.25) * lamp.y * (0.10 + 0.5 * fv) * lisa * (1.0 - gasta * 0.6);
		}
	} else {
#endif
	// a luz da cena faz o difuso e o brilho das lâmpadas; o "metal" de verdade vem do reflexo (EMISSION)
	vec3 alb = base * (1.0 - metal * 0.35);
	alb = mix(alb, suj_cor, m_suj);
	alb = mix(alb, cor_fer, m_fer);
	ALBEDO = alb;
	METALLIC = metal * 0.25 * lisa;
	ROUGHNESS = mix(mix(mix(aspereza, 0.92, 1.0 - lisa), 0.75, gasta), 0.5, pele);
	CLEARCOAT = verniz * lisa * (1.0 - suj * 0.6) * (1.0 - gasta) * (1.0 - casca) * (1.0 - pele * 0.45);
	CLEARCOAT_ROUGHNESS = 0.04 * (1.0 - pol * 0.7) + suj * 0.3 + pele * 0.3;
	vec3 cor_metal = amb_borrado * base * metal * (0.6 + floco * 1.2);
	vec3 brilho_verniz = mix(amb_nitido, amb_borrado * 0.6, pele) * (1.0 + pol * 0.2) * f * verniz * (1.0 - suj * 0.7) * (1.0 - gasta) * (1.0 - casca);
	EMISSION = (cor_metal * (1.0 - gasta * 0.7) + brilho_verniz + amb_borrado * base * 0.05) * forca_reflexo * lisa;
	EMISSION += vec3(1.0, 0.82, 0.1) * anel_dente * (mostrar_dentes ? 1.5 : 0.0);
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
	}
#endif
}
