// (23/12) espuma da WAP grudada no carro, tipo chantilly. São muitos "suspiros" que se juntam: a luz usa quase a direção
// da lataria (e não a da bolinha) e as dobras vêm de um ruído contínuo no carro todo, então vira um creme só, sem parecer
// bolinha de isopor
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

varying float alto;
varying vec3 pm;
varying vec3 n_sup;

float h(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float ru(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h(i), h(i + vec3(1,0,0)), f.x), mix(h(i + vec3(0,1,0)), h(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(h(i + vec3(0,0,1)), h(i + vec3(1,0,1)), f.x), mix(h(i + vec3(0,1,1)), h(i + vec3(1,1,1)), f.x), f.y), f.z);
}

void vertex() {
	vec3 v = VERTEX;                                  // esfera de raio 1; +Y = pra fora da lataria
	float sem = float(INSTANCE_ID % 977);
	float y = max(v.y, 0.0);
	float a = atan(v.z, v.x);
	v.xz *= 1.0 - 0.2 * y * y + 0.06 * sin(a * 3.0 + y * 4.0 + sem);
	v.y *= 0.9 + 0.35 * y * y;                         // pontinha mole
	vec3 w = (MODEL_MATRIX * vec4(v, 1.0)).xyz;
	v *= 0.8 + 0.45 * ru(w * 9.0);                     // montinhos contínuos (o mesmo ruído pros vizinhos)
	alto = v.y;
	pm = (MODEL_MATRIX * vec4(v, 1.0)).xyz;
	n_sup = normalize((MODELVIEW_MATRIX * vec4(INSTANCE_CUSTOM.xyz, 0.0)).xyz);
	VERTEX = v;
}

float creme(vec3 p) {
	vec3 q = p + 0.05 * vec3(ru(p * 11.0), ru(p * 11.0 + 7.0), ru(p * 11.0 + 13.0));
	return ru(q * 13.0) * 0.72 + ru(q * 30.0) * 0.28;
}

void fragment() {
	vec3 n = normalize(mix(normalize(NORMAL), normalize(n_sup), 0.84));
	float c = creme(pm);
	vec3 dx = dFdx(VERTEX); vec3 dy = dFdy(VERTEX);
	vec3 r1 = cross(dy, n); vec3 r2 = cross(n, dx);
	float det = dot(dx, r1);
	if (abs(det) > 1e-12) {
		vec3 g = (dFdx(c) * r1 + dFdy(c) * r2) / det;
		n = normalize(n - g * 0.021);
	}
	NORMAL = n;
	float fundo = mix(1.0, smoothstep(-0.3, 0.3, alto), 0.3) * (0.62 + 0.38 * smoothstep(0.22, 0.6, c));   // dobra funda = sombra azulada
	ALBEDO = mix(vec3(0.66, 0.74, 0.83), vec3(0.9, 0.915, 0.93), fundo);
	ROUGHNESS = 0.62;
	SPECULAR = 0.35;
}
