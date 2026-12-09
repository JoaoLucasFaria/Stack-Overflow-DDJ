extends Node2D

const ARTE = preload("res://scripts/bosses/visual_woodbreaker.gd")
const DURACAO: float = 0.85
const FAIXA: int = 4
var lado: int = 1
var fase_dois: bool = false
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
	var fase: float = _tempo / DURACAO
	var dispersao: float = smoothstep(0.18, 1.0, fase)
	var fonte: Vector2 = ARTE.regiao(ARTE.Pose.DERROTA).position
	var atlas: Texture2D = ARTE.OVERCLOCK if fase_dois else ARTE.ATLAS
	var corte: int = floori(ARTE.QUADRO.y * dispersao)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(lado, 1))
	for y in range(corte, int(ARTE.QUADRO.y), FAIXA):
		var altura: float = minf(FAIXA, ARTE.QUADRO.y - y)
		var area := Rect2(fonte + Vector2(0, y), Vector2(ARTE.QUADRO.x, altura))
		var desvio: float = roundf(sin(y * 1.7) * dispersao * 12.0)
		var destino := Rect2((Vector2(desvio, y) - ARTE.PIVO) * ARTE.ESCALA, area.size * ARTE.ESCALA)
		draw_texture_rect_region(atlas, destino, area, Color(1.0, 0.9, 0.94, 1.0 - dispersao))
	draw_set_transform(Vector2.ZERO)
	for i in 25:
		var x: float = (i * 71) % 95 - 47
		var y: float = -156.0 + (i * 37) % 145
		var ponto := Vector2(x + signf(x) * dispersao * (12.0 + i % 12), y - dispersao * 40.0)
		var cor := Color("#ff469c") if i % 3 else Color("#ffad71")
		draw_rect(Rect2(ponto.round(), Vector2(2 + i % 4, 2)), Color(cor, sin(fase * PI)))
