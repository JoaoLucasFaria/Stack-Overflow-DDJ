extends StaticBody2D

## Nucleo destrutivel da sala 19. O ataque basico atinge camada fisica 2.
## Persistencia: flag na Dictionary de dados da sala, mantida pelo mapa na run.
@export_range(1, 8, 1) var golpes_para_romper: int = 3
var golpes_restantes: int = 3
var rompido: bool = false
var _sala: SalaMatriz
@onready var _texto: Label = $Mensagem
@onready var _visual: Sprite2D = $Visual
const SETOR = preload("res://scripts/salas/visual_setor.gd")
const FISSURAS := [
	[Vector2i(4, 3), Vector2i(4, 5), Vector2i(6, 5), Vector2i(6, 8), Vector2i(9, 8)],
	[Vector2i(23, 18), Vector2i(20, 18), Vector2i(20, 16), Vector2i(17, 16), Vector2i(17, 14)],
	[Vector2i(19, 3), Vector2i(19, 6), Vector2i(16, 6), Vector2i(16, 9), Vector2i(14, 9), Vector2i(14, 12)]
]
var _energia: Color
var _pulso: Tween
var _impacto: Tween

func _ready() -> void:
	collision_layer = 2
	collision_mask = 0
	golpes_restantes = golpes_para_romper
	_sala = get_parent().get_parent() as SalaMatriz
	var setor := int(_sala.dados.get("setor_visual", _sala.setor_teste)) if _sala else 1
	_energia = SETOR.PALETAS[setor - 1][6]
	_visual.draw.connect(_desenhar_circuito)
	_pulso = create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	_pulso.tween_property(_visual, "modulate", Color(1.25, 1.25, 1.25), 0.65)
	_pulso.tween_property(_visual, "modulate", Color.WHITE, 0.65)
	if _sala != null and bool(_sala.dados.get("nucleo_cache_rompido", false)):
		rompido = true
		golpes_restantes = 0
		call_deferred("_desativar_barreira")
	_atualizar_visual()

func receber_dano(quantidade: int) -> void:
	if quantidade <= 0 or rompido:
		return
	golpes_restantes = maxi(0, golpes_restantes - 1)
	if golpes_restantes == 0:
		rompido = true
		if _sala != null:
			_sala.dados["nucleo_cache_rompido"] = true
		# Nunca destruir colisores diretamente durante o intersect_shape do ataque.
		call_deferred("_desativar_barreira")
	_atualizar_visual()
	if _impacto:
		_impacto.kill()
	_visual.self_modulate = Color(2.8, 2.8, 2.8)
	_impacto = create_tween()
	_impacto.tween_property(_visual, "self_modulate", Color.WHITE, 0.18)

func _desativar_barreira() -> void:
	var barreira: StaticBody2D = get_parent().get_node_or_null("BarreiraCache") as StaticBody2D
	if barreira != null:
		barreira.collision_layer = 0
		barreira.visible = false
		for filho in barreira.get_children():
			var colisor: CollisionShape2D = filho as CollisionShape2D
			if colisor != null:
				colisor.disabled = true
	collision_layer = 0

func _atualizar_visual() -> void:
	if rompido:
		_pulso.kill()
		_visual.modulate = Color(0.65, 0.68, 0.73)
	_visual.queue_redraw()
	_texto.text = "CORE LIBERADO" if rompido else "CORE %d/%d [J]" % [golpes_para_romper - golpes_restantes, golpes_para_romper]


func _desenhar_circuito() -> void:
	# A grade de 27 x 27 coincide com os pixels duplos da carcaça.
	_visual.draw_set_transform(Vector2(-27, -27), 0, Vector2(2, 2))
	var apagado := Color("#354157")
	var luz := apagado if rompido else _energia
	var brilho := apagado if rompido else luz.lerp(Color.WHITE, 0.75)
	for i in 3:
		var x := 6 + 5 * i
		_visual.draw_rect(Rect2(x, 20, 4, 2), luz if i < golpes_restantes else apagado)
		if i < golpes_restantes:
			_visual.draw_rect(Rect2(x, 20, 4, 1), brilho)
	for y in range(-4, 5):
		var raio := 4 - absi(y)
		_visual.draw_rect(Rect2(13 - raio, 12 + y, 2 * raio + 1, 1), luz)
	_visual.draw_rect(Rect2(12, 11, 3, 3), brilho)
	for i in mini(golpes_para_romper - golpes_restantes, FISSURAS.size()):
		var trilha: Array = FISSURAS[i]
		for j in range(1, trilha.size()):
			var a: Vector2i = trilha[j - 1]
			var b: Vector2i = trilha[j]
			_visual.draw_rect(Rect2i(a.min(b), (a - b).abs() + Vector2i.ONE), Color("#060a13"))
