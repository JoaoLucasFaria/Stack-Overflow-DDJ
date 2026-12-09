extends Node2D

const ARTE = preload("res://scripts/bosses/visual_stonemaker.gd")
const DURACAO: float = 0.90
const PASSO: int = 4

var lado: int = 1
var _tempo: float = 0.0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _process(delta: float) -> void:
	_tempo += delta
	if _tempo >= DURACAO:
		queue_free()
	else:
		queue_redraw()


func _draw() -> void:
	var fase: float = smoothstep(0.12, 1.0, _tempo / DURACAO)
	var origem: Vector2 = ARTE.regiao(ARTE.Pose.DERROTA).position
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(lado, 1))
	for i in int(ARTE.QUADRO.y / PASSO):
		var y: float = i * PASSO
		var visivel: float = 1.0 - smoothstep(0.0, 1.0, fase + float(i % 5) * 0.15) if fase > 0.0 else 1.0
		var recorte := Rect2(origem + Vector2(0, y), Vector2(ARTE.QUADRO.x, PASSO))
		var deslocamento := Vector2(roundf(sin(i * 17.0) * fase * 12.0), y)
		draw_texture_rect_region(ARTE.ATLAS, Rect2((deslocamento - ARTE.PIVO) * ARTE.ESCALA, recorte.size * ARTE.ESCALA), recorte, Color(1, 1, 1, visivel))
	draw_set_transform(Vector2.ZERO)
	for i in 30:
		var x: float = posmod(i * 31, 73) - 36
		var y: float = -posmod(i * 19, 77)
		var posicao := Vector2(x * (1.0 + fase), y - fase * (16 + i % 12))
		var cor: Color = [Color("#fff6e6"), Color("#fa378d"), Color("#81f4ff")][i % 3]
		draw_rect(Rect2(posicao.round(), Vector2(2 + i % 4, 2)), Color(cor, sin(fase * PI)))
