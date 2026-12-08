extends Node2D

const ESMERALDA := Color("#26d97b")
const VERDE := Color("#60ff98")
const CLARO := Color("#b5ffca")
const LUZ := Color("#edfff2")
const PALETA := [CLARO, ESMERALDA, VERDE, CLARO, VERDE, ESMERALDA, VERDE, LUZ]
const LIMITE_PARTICULAS := 24
const DURACAO_BRILHO := 0.32
const DURACAO_PULSO := 0.40

class Fragmento:
	var origem: Vector2
	var velocidade: Vector2
	var idade := 0.0
	var duracao: float
	var lado: int
	var adicao: bool
	var cor: Color

var _corpo: AnimatedSprite2D
var _brilho: Sprite2D
var _material: ShaderMaterial
var _vida_anterior: int
var _tempo := 0.0
var _intensidade := 0.0
var _fragmentos: Array[Fragmento] = []
var _sorteio := RandomNumberGenerator.new()

func configurar(corpo: AnimatedSprite2D, vida_inicial: int) -> void:
	_corpo = corpo
	_vida_anterior = vida_inicial

func _ready() -> void:
	_brilho = $Brilho
	_material = _brilho.material
	_brilho.hide()
	set_process(false)
	RenderingServer.frame_pre_draw.connect(_sincronizar_pose)

func registrar_vida(atual: int, _maxima: int) -> void:
	var curado := atual - _vida_anterior
	var reviveu := _vida_anterior == 0 and atual > 0
	_vida_anterior = atual
	if curado > 0:
		_emitir(curado, reviveu)

func _emitir(curado: int, reviveu: bool) -> void:
	_tempo = 0.0
	_intensidade = 1.12 if reviveu else lerpf(0.72, 1.0, clampf(float(curado - 1) / 5.0, 0.0, 1.0))
	var quantidade := 14 if reviveu else mini(8 + curado - 1, 12)
	var centro := _corpo.to_global(Vector2(0, -10))
	for i in quantidade:
		var fragmento := Fragmento.new()
		fragmento.origem = centro + Vector2(_sorteio.randf_range(-17, 17), _sorteio.randf_range(-9, 19))
		fragmento.velocidade = Vector2(_sorteio.randf_range(-15, 15), _sorteio.randf_range(-64, -35))
		fragmento.duracao = _sorteio.randf_range(0.60, 0.90)
		fragmento.lado = 1 if i % 3 == 0 else 2
		fragmento.adicao = i % 4 == 0
		fragmento.cor = PALETA[i % PALETA.size()]
		if _fragmentos.size() == LIMITE_PARTICULAS:
			_fragmentos.pop_front()
		_fragmentos.append(fragmento)
	set_process(true)
	_sincronizar_pose()
	queue_redraw()

func _process(delta: float) -> void:
	_tempo += delta
	for i in range(_fragmentos.size() - 1, -1, -1):
		var fragmento := _fragmentos[i]
		fragmento.idade += delta
		if fragmento.idade >= fragmento.duracao:
			_fragmentos.remove_at(i)
	queue_redraw()
	if _tempo >= DURACAO_PULSO:
		_brilho.hide()
		if _fragmentos.is_empty():
			set_process(false)

func _sincronizar_pose() -> void:
	if not is_processing():
		return
	if _tempo >= DURACAO_PULSO or not _corpo.is_visible_in_tree():
		_brilho.hide()
		return
	var quadro := _corpo.sprite_frames.get_frame_texture(_corpo.animation, _corpo.frame)
	if _brilho.texture != quadro:
		_brilho.texture = quadro
		var limite := Rect2(Vector2.ZERO, Vector2.ONE)
		if quadro is AtlasTexture:
			var tamanho: Vector2 = quadro.atlas.get_size()
			limite = Rect2(quadro.region.position / tamanho, quadro.region.size / tamanho)
		_material.set_shader_parameter("quadro_uv", Vector4(limite.position.x, limite.position.y, limite.end.x, limite.end.y))
	_brilho.transform = _corpo.transform
	_brilho.offset = _corpo.offset
	_brilho.centered = _corpo.centered
	_brilho.flip_h = _corpo.flip_h
	_brilho.flip_v = _corpo.flip_v
	_material.set_shader_parameter("brilho", (1.0 - smoothstep(0.04, DURACAO_BRILHO, _tempo)) * _intensidade)
	_material.set_shader_parameter("pulso", _tempo / DURACAO_PULSO)
	_material.set_shader_parameter("forca_pulso", _intensidade)
	_material.set_shader_parameter("opacidade_corpo", _corpo.modulate.a * _corpo.self_modulate.a)
	_brilho.show()

func _draw() -> void:
	for fragmento in _fragmentos:
		var idade := fragmento.idade / fragmento.duracao
		var pos := to_local((fragmento.origem + fragmento.velocidade * fragmento.idade).round())
		var cor := fragmento.cor
		cor.a = 0.92 * (1.0 - smoothstep(0.14, 1.0, idade))
		if fragmento.adicao:
			draw_rect(Rect2(pos + Vector2(-2, 0), Vector2(5, 1)), cor)
			draw_rect(Rect2(pos + Vector2(0, -2), Vector2(1, 5)), cor)
		else:
			draw_rect(Rect2(pos, Vector2.ONE * fragmento.lado), cor)

func limpar() -> void:
	_fragmentos.clear()
	_brilho.hide()
	set_process(false)
	queue_redraw()
