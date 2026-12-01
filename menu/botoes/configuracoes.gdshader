shader_type canvas_item;

uniform bool selecionado = false;

void fragment() {
	if (selecionado) {
		// Limites do botão em pixels na arte original.
		vec2 ponto = UV / TEXTURE_PIXEL_SIZE;
		float esquerda = max(48.0 + (677.0 - ponto.y) * 0.59, 48.0 + (ponto.y - 677.0) * 0.65);
		float direita = min(483.0 + (ponto.y - 633.0) * 0.75, 483.0 - (ponto.y - 633.0) * 0.59);
		float borda = min(min(ponto.x - esquerda, direita - ponto.x),
			min(ponto.y - 621.0, 690.0 - ponto.y));
		COLOR.rgb = mix(vec3(1.0, 0.77, 0.12), COLOR.rgb * 1.16, smoothstep(-0.5, 1.5, borda));
	}
}
