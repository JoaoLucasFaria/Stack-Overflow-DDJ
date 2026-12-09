shader_type canvas_item;
render_mode unshaded;

uniform vec4 quadro_uv = vec4(0.0, 0.0, 1.0, 1.0);
uniform float brilho;
uniform float pulso;
uniform float forca_pulso;
uniform float opacidade_corpo = 1.0;

float opacidade_no_quadro(vec2 uv, float alfa) {
	vec2 dentro = step(quadro_uv.xy, uv) * (1.0 - step(quadro_uv.zw, uv));
	return dentro.x * dentro.y * alfa;
}

void fragment() {
	vec2 pixel = TEXTURE_PIXEL_SIZE;
	vec2 direita = UV + vec2(pixel.x, 0.0);
	vec2 esquerda = UV - vec2(pixel.x, 0.0);
	vec2 baixo = UV + vec2(0.0, pixel.y);
	vec2 cima = UV - vec2(0.0, pixel.y);
	float corpo = opacidade_no_quadro(UV, texture(TEXTURE, UV).a);
	float minimo = min(opacidade_no_quadro(direita, texture(TEXTURE, direita).a),
		opacidade_no_quadro(esquerda, texture(TEXTURE, esquerda).a));
	minimo = min(minimo, opacidade_no_quadro(baixo, texture(TEXTURE, baixo).a));
	minimo = min(minimo, opacidade_no_quadro(cima, texture(TEXTURE, cima).a));
	float contorno = max(0.0, corpo - minimo);

	float altura = (quadro_uv.w - UV.y) / (quadro_uv.w - quadro_uv.y);
	float faixa = 1.0 - smoothstep(0.025, 0.085, abs(altura - mix(0.1, 0.93, pulso)));
	float energia = faixa * (1.0 - smoothstep(0.72, 1.0, pulso)) * forca_pulso;
	vec3 verde = mix(vec3(0.15, 0.85, 0.48), vec3(0.71, 1.0, 0.79), max(contorno, faixa));
	float alfa = corpo * (0.19 * brilho + 0.37 * brilho * contorno + 0.34 * energia);
	COLOR = vec4(verde, min(0.72, alfa) * opacidade_corpo);
}
