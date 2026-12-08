extends Node2D

var cor: Color
var duracao: float
var raio: float
var tempo: float = 0.0
var reunindo: bool = false


func _process(delta: float) -> void:
	tempo += delta
	var progresso: float = clampf(tempo / duracao, 0.0, 1.0)
	var silhueta := get_child(0) as Sprite2D if get_child_count() > 0 else null
	if silhueta != null:
		silhueta.self_modulate.a = 0.8 * (1.0 - progresso)
	if progresso >= 1.0:
		queue_free()
	else:
		queue_redraw()


func _draw() -> void:
	var progresso: float = clampf(tempo / duracao, 0.0, 1.0)
	var dispersao: float = 1.0 - progresso if reunindo else progresso
	for i in 14:
		var sentido: Vector2 = Vector2.from_angle(i * TAU / 14.0)
		var ponto: Vector2 = sentido * raio * (0.18 + dispersao * (0.55 + (i % 4) * 0.17))
		var tinta: Color = Color(cor, 0.9 * (1.0 - progresso))
		draw_rect(Rect2(ponto.round(), Vector2(2 + i % 3, 2)), tinta)
