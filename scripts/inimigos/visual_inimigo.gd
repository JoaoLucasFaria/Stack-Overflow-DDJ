class_name VisualInimigo
extends Sprite2D

const DISSOLUCAO: Shader = preload("res://scripts/inimigos/fragmentacao_inimigo.gdshader")

@export var cor_dados: Color = Color("#ff486c")
@export var quadro_morte: int = 5
@export var flutua: bool = false
@export var vaza_dados: bool = false

var brilho: float = 1.0
var _tempo: float = 0.0
var _quadro_base: int = 0
var _em_movimento: bool = false
var _cor: Color = Color.WHITE


func posar(quadro: int, cor: Color = Color.WHITE, em_movimento: bool = false) -> void:
	_quadro_base = quadro
	_cor = cor
	_em_movimento = em_movimento


func _process(delta: float) -> void:
	_tempo += delta
	frame = _quadro_base
	if _em_movimento:
		var cadencia: float = 8.0 if vaza_dados else 13.0
		frame = [1, 0, 2, 0][int(_tempo * cadencia) % 4]
	position.y = roundf(sin(_tempo * 5.0) * 2.0) if flutua else 0.0
	self_modulate = _cor
	queue_redraw()


func _draw() -> void:
	# Pixeis locais. O giro dos fragmentos flutuantes nao afeta a hitbox.
	for indice in range(4 + int(5.0 * (brilho - 1.0))):
		var fase: float = fposmod(_tempo * 1.8 + indice * 0.217, 1.0)
		var ponto: Vector2
		if flutua:
			var angulo: float = fase * TAU
			ponto = Vector2(cos(angulo) * 21.0, sin(angulo) * 20.0)
		elif vaza_dados:
			var lado: float = -1.0 if indice % 2 == 0 else 1.0
			ponto = Vector2(lado * (12.0 + (indice % 4) * 4.0), lerpf(-23.0, 12.0, fase * fase))
		else:
			var sentido: float = -1.0 if flip_h else 1.0
			ponto = Vector2(sentido * (-6.0 - fase * 18.0), -13.0 - indice * 2.0 - fase * 6.0)
		var cor: Color = cor_dados
		cor.a = (1.0 - fase) * minf(1.0, 0.70 * brilho)
		draw_rect(Rect2(ponto.round(), Vector2(2, 1 + indice % 2)), cor)


func fragmentar(quadro: int, destino: Vector2 = Vector2.INF) -> void:
	# O efeito dura mais que o corpo. A morte e os drops continuam imediatos.
	var resto := Sprite2D.new()
	resto.texture = texture
	resto.hframes = hframes
	resto.vframes = vframes
	resto.frame = quadro
	resto.offset = offset
	resto.flip_h = flip_h
	resto.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var material_fragmentos := ShaderMaterial.new()
	material_fragmentos.shader = DISSOLUCAO
	resto.material = material_fragmentos
	var transformacao: Transform2D = global_transform
	var sala: Node = get_parent().get_parent()
	sala.add_child.call_deferred(resto)
	resto.set_deferred("global_transform", transformacao)
	# Este Tween pertence a sala, pois o inimigo encerra no mesmo frame.
	var dissipacao: Tween = sala.create_tween()
	dissipacao.tween_method(func(valor: float) -> void:
		material_fragmentos.set_shader_parameter("dissolucao", valor), 0.0, 1.0, 0.34)
	if destino.is_finite():
		dissipacao.parallel().tween_property(resto, "global_position", destino, 0.34).from(transformacao.origin)
	dissipacao.tween_callback(resto.queue_free)
