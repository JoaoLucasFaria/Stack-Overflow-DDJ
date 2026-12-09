shader_type canvas_item;
render_mode unshaded;

uniform vec2 dimensoes = vec2(100.0, 20.0);
uniform int setor = 1;
uniform int perfil = 0; // passarela, parede/pilar, teto, piso
uniform bool estrutura = false;
uniform vec4 metal : source_color;
uniform vec4 sombra : source_color;
uniform vec4 luz : source_color;
uniform vec4 energia : source_color;

void fragment() {
	vec2 p = floor(UV * dimensoes * 0.5) * 2.0;
	vec2 borda = min(p, dimensoes - p);
	bool vertical = perfil == 1;
	float avanco = vertical ? p.y : p.x;
	float largura = vertical ? p.x : p.y;
	float limite = vertical ? dimensoes.x : dimensoes.y;
	float trecho = mod(avanco, 96.0);
	float painel = floor(avanco / 96.0);
	float ruido = fract(sin(dot(floor(p / 2.0), vec2(25.17, 10.63))) * 811.73);
	float escovado = mod(floor(largura * 0.5), 3.0) == 0.0 ? 0.035 : 0.0;
	vec3 acabamento = mix(metal.rgb, sombra.rgb, 0.14 + 0.48 * largura / limite);
	acabamento += vec3(escovado + (ruido - 0.5) * 0.025);

	// Junções, rebaixo e cantos aparafusados no interior da peça.
	bool moldura = min(borda.x, borda.y) < 2.0;
	if (moldura || trecho < 2.0) {
		acabamento = sombra.rgb;
	}
	if (largura >= 4.0 && largura < 6.0 && trecho > 5.0 && trecho < 91.0) {
		acabamento = mix(luz.rgb, metal.rgb, vertical ? 0.52 : 0.25);
	}
	if (perfil == 2 && largura > limite - 5.0 && trecho > 6.0) {
		acabamento = luz.rgb * 0.78;
	}
	if (limite > 20.0 && largura > limite - 8.0 && largura < limite - 4.0 && (abs(trecho - 9.0) < 2.0 || abs(trecho - 86.0) < 2.0)) {
		acabamento = luz.rgb * 0.78;
	}
	float faixa = clamp(limite * 0.45, 6.0, 18.0);

	// Trilhas de circuito, grelhas de refrigeração ou blocos de memória.
	if (setor == 1 && trecho > 18.0 && trecho < 77.0 && abs(largura - faixa) < 1.0) {
		acabamento = mix(sombra.rgb, energia.rgb, 0.39);
	}
	if (setor == 1 && abs(trecho - 77.0) < 3.0 && abs(largura - faixa) < 3.0) {
		acabamento = energia.rgb * 0.78;
	}
	if (setor == 2 && trecho > 20.0 && trecho < 76.0 && abs(largura - faixa) < min(limite * 0.20, 10.0) && mod(trecho, 7.0) < 3.0) {
		acabamento = sombra.rgb;
	}
	if (setor == 2 && trecho > 25.0 && trecho < 70.0 && abs(largura - faixa - 6.0) < 1.0) {
		acabamento = energia.rgb * 0.65;
	}
	if (setor == 3 && trecho > 16.0 && trecho < 80.0 && abs(largura - faixa - mod(painel, 3.0) * 2.0) < 3.0 && mod(trecho, 15.0) < 9.0) {
		acabamento = mix(metal.rgb, energia.rgb, trecho < 42.0 ? 0.50 : 0.29);
	}
	if (estrutura && limite > 34.0 && trecho > 30.0 && trecho < 68.0 && abs(largura - limite * 0.63) < 5.0) {
		acabamento = mix(sombra.rgb, energia.rgb, mod(trecho, 10.0) < 6.0 ? 0.73 : 0.1);
	}
	COLOR = vec4(acabamento, COLOR.a);
}
