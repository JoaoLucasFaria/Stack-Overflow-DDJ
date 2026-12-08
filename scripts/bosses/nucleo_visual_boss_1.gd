extends Node2D

const CARCACA = preload("res://assets/bosses/boss_1/nucleo_linux.png")
var restantes: int = 3
var total: int = 3
var flash: float = 0.0
var idade: float = 0.0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _draw() -> void:
	var aceso: bool = restantes > 0
	draw_texture(CARCACA, Vector2(-21,-21), Color.WHITE if aceso else Color(0.46, 0.48, 0.61))
	if not aceso:
		draw_rect(Rect2(-13,-12,26,25), Color("#12192e"))
		draw_line(Vector2(-8,-6), Vector2(7,-6), Color("#4b3555"), 1)
	var largura: float = 27.0 / float(maxi(1,total))
	for i in total:
		var cor := Color("#60fff1") if i < restantes else Color("#573255")
		draw_rect(Rect2(-13.0 + i * largura,15,maxf(1.0,largura-2),2),cor)
	if aceso and restantes < total:
		draw_polyline(PackedVector2Array([Vector2(12,-12), Vector2(8,-8), Vector2(10,-6), Vector2(5,-4)]), Color("#ff85d7"), 1.0)
		if restantes == 1:
			draw_polyline(PackedVector2Array([Vector2(-13,5), Vector2(-7,2), Vector2(-4,6), Vector2(2,4)]), Color("#b9f4ff"), 1.0)
		var y: float = -9 + posmod(floori(idade * 18.0), 19)
		draw_rect(Rect2(-11,y,22,1), Color(0.7, 0.3, 0.9, 0.37))
	if flash > 0.0:
		draw_rect(Rect2(-19,-19,38,38), Color(0.65, 0.96, 1.0, flash * 0.33), false, 2)
