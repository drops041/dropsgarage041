// (30/12) tábua da caçamba do trio goiano: a estampa cai de cima e os furos dos subs são recortados aqui (o cone fica pra dentro)
shader_type spatial;
render_mode cull_disabled;

uniform sampler2D estampa : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2 cobre = vec2(1.3, 0.65);
uniform vec4 furos[40];                    // x, z, raio
uniform int quantos = 0;
varying vec3 p;
varying float lado;

void vertex() {
	p = VERTEX;
	lado = abs(NORMAL.y);
}

void fragment() {
	if (lado > 0.5) {
		for (int i = 0; i < quantos; i++) {
			if (distance(p.xz, furos[i].xy) < furos[i].z) {
				discard;
			}
		}
		ALBEDO = texture(estampa, -p.xz / cobre + 0.5).rgb;
		ROUGHNESS = 0.3;
	} else {
		ALBEDO = vec3(0.02);
		ROUGHNESS = 0.5;
	}
	SPECULAR = 0.45;
}
