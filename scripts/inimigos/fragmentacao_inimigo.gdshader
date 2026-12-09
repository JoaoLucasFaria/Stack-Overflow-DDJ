shader_type canvas_item;

uniform float dissolucao : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 bloco = floor(UV / (TEXTURE_PIXEL_SIZE * vec2(3.0, 2.0)));
	float atraso = fract(sin(dot(bloco, vec2(12.9898, 78.233))) * 43758.5453);
	COLOR.a *= step(dissolucao, atraso);
}
