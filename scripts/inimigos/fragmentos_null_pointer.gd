extends Node2D

const CORES: Array[Color] = [Color("#ff476e"), Color("#ed60e0"), Color("#ac63ef"), Color("#ffabda")]

var remontando: bool = false
var duracao: float = 0.24
var _tempo: float = 0.0


func _process(delta: float) -> void:
	_tempo += delta
	if _tempo >= duracao:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var progresso: float = clampf(_tempo / duracao, 0.0, 1.0)
	var dispersao: float = 1.0 - progresso if remontando else progresso
	for indice in 21:
		var lado: float = -1.0 if indice % 2 == 0 else 1.0
		var faixa: float = float(indice * 17 % 61) - 30.0
		var x: float = lado * (7.0 + indice % 11 + dispersao * (9.0 + indice * 7 % 19))
		var y: float = faixa * (0.60 + dispersao * 0.40)
		var cor: Color = CORES[indice % CORES.size()]
		cor.a = (1.0 - progresso) * (0.52 + 0.13 * (indice % 4))
		var largura: float = 1.0 + indice % 4
		draw_rect(Rect2(Vector2(x, y).round(), Vector2(largura, 1.0 + indice % 3)), cor)
		if indice % 5 == 0:
			draw_rect(Rect2(Vector2(x + lado * 5.0, y + 2.0).round(), Vector2(5, 1)), cor)
