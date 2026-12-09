extends Area2D

## Fragmento com posicao de queda avisada ANTES de soltar do teto.
const CODIGOS: Array[String] = ["NULL", "ERR", "0xDEAD", "{ }", "</>", "SEGFAULT"]
const SPRITES = preload("res://assets/bosses/woodbreaker/fragmentos.png")
var linha_do_chao: float = 600.0
var aviso_restante: float = 1.0
var velocidade: float = 670.0
var dano: int = 1
var caindo: bool = false
var marca: ColorRect
var colisao: CollisionShape2D
var _visual := Sprite2D.new()
var _tempo_queda: float = 0.0
var _duracao_aviso: float = 1.0


func configurar(x: float, y_piso: float, tempo_aviso: float, vel: float, dano_recebido: int) -> void:
	global_position = Vector2(x, -30.0)
	linha_do_chao = y_piso
	aviso_restante = tempo_aviso
	_duracao_aviso = tempo_aviso
	velocidade = vel
	dano = dano_recebido


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	monitoring = true
	var forma: RectangleShape2D = RectangleShape2D.new()
	forma.size = Vector2(48.0, 48.0)
	colisao = CollisionShape2D.new()
	colisao.shape = forma
	colisao.disabled = true
	add_child(colisao)
	_visual.texture = SPRITES
	_visual.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_visual.hframes = 4
	add_child(_visual)
	var label: Label = Label.new()
	label.text = CODIGOS.pick_random()
	label.position = Vector2(-32.0, -7.0)
	label.size = Vector2(64.0, 24.0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 9)
	label.add_theme_color_override("font_color", Color("#ffe0ee"))
	label.add_theme_color_override("font_outline_color", Color("#240d21"))
	label.add_theme_constant_override("outline_size", 2)
	add_child(label)
	marca = ColorRect.new()
	marca.position = Vector2(global_position.x - 29.0, linha_do_chao - 10.0)
	marca.size = Vector2(58.0, 10.0)
	marca.color = Color("#792039")
	marca.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for x in [0, 12, 24, 36, 48]:
		var segmento := ColorRect.new()
		segmento.position = Vector2(x, 0)
		segmento.size = Vector2(8, 2)
		segmento.color = Color("#ff577c")
		segmento.mouse_filter = Control.MOUSE_FILTER_IGNORE
		marca.add_child(segmento)
	get_parent().add_child(marca)
	body_entered.connect(_ao_tocar_corpo)


func _physics_process(delta: float) -> void:
	if not caindo:
		aviso_restante -= delta
		if is_instance_valid(marca):
			var progresso: float = 1.0 - aviso_restante / maxf(_duracao_aviso, 0.001)
			marca.modulate.a = 0.77 + 0.23 * sin(progresso * TAU * 3.0)
		if aviso_restante <= 0.0:
			caindo = true
			colisao.set_deferred("disabled", false)
			if is_instance_valid(marca):
				marca.queue_free()
		return
	global_position.y += velocidade * delta
	_tempo_queda += delta
	_visual.frame = floori(_tempo_queda * 18.0) % _visual.hframes
	if global_position.y >= linha_do_chao - 24.0:
		queue_free()


func _ao_tocar_corpo(corpo: Node2D) -> void:
	if caindo and corpo is Jogador:
		(corpo as Jogador).receber_dano(dano, global_position)


func _exit_tree() -> void:
	if is_instance_valid(marca):
		marca.queue_free()
