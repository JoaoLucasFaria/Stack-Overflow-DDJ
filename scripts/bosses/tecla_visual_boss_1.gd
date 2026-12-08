extends Node2D

const TECLAS = preload("res://assets/bosses/boss_1/teclas.png")
var cor: Color = Color("#fa5dc6")
var _quadro: int = 0
var _idade: float = 0.0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_quadro = posmod(get_instance_id(), 8)
	z_index = 2


func _process(delta: float) -> void:
	_idade += delta
	queue_redraw()


func _draw() -> void:
	var direcao: Vector2 = get_parent().get("direcao")
	var fase: int = floori(_idade * 42.0)
	draw_set_transform(Vector2.ZERO, direcao.angle())
	draw_rect(Rect2(-17, -2, 14, 4), Color(cor, 0.48))
	draw_rect(Rect2(-12, -1, 10, 2), Color(cor.lightened(0.45), 0.92))
	for i in 5:
		var x: float = -8.0 - posmod(i * 7 + fase * 3, 16)
		var y: float = posmod(i * 3 + fase, 9) - 4
		draw_rect(Rect2(x, y, 2 + i % 2, 1), Color(cor, 0.30 + i * 0.12))
	draw_set_transform(Vector2.ZERO)
	draw_texture_rect_region(TECLAS, Rect2(-8, -8, 16, 16), Rect2(_quadro * 32, 0, 32, 32))
