shader_type canvas_item;
render_mode unshaded;

uniform float tempo_animacao = 0.0;

float brilho_local(vec2 uv, vec2 centro, vec2 raio) {
	return 1.0 - smoothstep(0.0, 1.0, length((uv - centro) / raio));
}

float aleatorio(vec2 valor) {
	return fract(sin(dot(valor, vec2(127.1, 311.7))) * 43758.5453);
}

float flash_plateia(vec2 uv) {
	vec2 grade = vec2(28.0, 16.0);
	vec2 setor = floor(uv * grade);
	vec2 deslocamento = vec2(aleatorio(setor), aleatorio(setor.yx + 17.0));
	vec2 origem = (setor + mix(vec2(0.25), vec2(0.75), deslocamento)) / grade;

	// As primeiras fileiras ficam abaixo do telão; as laterais contornam as bandeiras.
	float lateral = min(origem.x, 1.0 - origem.x);
	float altura_lateral = origem.y - lateral * 0.55;
	bool na_lateral = lateral < 0.22 && altura_lateral > 0.43 && altura_lateral < 0.68;
	bool embaixo = origem.y > 0.735 && origem.y < 0.935;
	if (!na_lateral && !embaixo) {
		return 0.0;
	}

	// Cada setor tem seu próprio relógio e sorteia se dispara a cada ciclo.
	float tempo = tempo_animacao / 2.8 + aleatorio(setor + 37.0);
	float sorteio = aleatorio(setor + floor(tempo) * vec2(13.0, 7.0));
	if (sorteio > 0.42) {
		return 0.0;
	}

	float idade = fract(tempo) * 2.8;
	float pulso = smoothstep(0.0, 0.025, idade) * (1.0 - smoothstep(0.025, 0.18, idade));
	float halo = brilho_local(uv, origem, vec2(0.0085, 0.015));
	float nucleo = brilho_local(uv, origem, vec2(0.0025, 0.0045));
	return pulso * (0.30 * halo + 0.95 * nucleo);
}

void fragment() {
	vec2 uv = UV;
	vec4 fundo = texture(TEXTURE, uv);

	float esquerda = brilho_local(uv, vec2(0.188, 0.37), vec2(0.11, 0.19));
	float direita = brilho_local(uv, vec2(0.83, 0.37), vec2(0.11, 0.19));
	float pulso_esquerda = 0.5 + 0.5 * sin(tempo_animacao * 2.0);
	float pulso_direita = 0.5 + 0.5 * sin(tempo_animacao * 2.0 + 2.0);
	float refletores = esquerda * pulso_esquerda + direita * pulso_direita;

	fundo.rgb += vec3(0.29, 0.10, 0.47) * refletores;
	fundo.rgb += vec3(0.87, 0.83, 1.0) * flash_plateia(uv);
	COLOR = fundo;
}
