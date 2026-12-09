extends AnimatedSprite2D

@onready var jogador: Jogador = get_parent() as Jogador
@onready var ataque = $"../AtaqueBasico"
@onready var offset_original: Vector2 = offset

var deslizando: bool = false
var evento: StringName = &""
var direcao_evento: float = 0.0
var _fase_corrida: float = 0.0
var _quadros_corrida: int
var _fps_corrida: float
var _ultimo_x: float
var _medindo_corrida: bool = false
var _correndo: bool = false
var _sentido_corrida: float = 1.0


func _ready() -> void:
	_quadros_corrida = sprite_frames.get_frame_count(&"run")
	_fps_corrida = sprite_frames.get_animation_speed(&"run")
	animation_finished.connect(_encerrar_evento)
	RenderingServer.frame_pre_draw.connect(_alinhar_pixels)
	play(&"idle")


func _alinhar_pixels() -> void:
	# Ajusta apenas o desenho do sprite depois que a camera atualiza.
	var para_tela: Transform2D = get_screen_transform()
	var ancora: Vector2 = para_tela * offset_original
	offset = para_tela.affine_inverse() * ancora.round()


func _physics_process(delta: float) -> void:
	var x := jogador.global_position.x
	var deslocamento := x - _ultimo_x if _medindo_corrida else 0.0
	_ultimo_x = x
	_medindo_corrida = true
	_correndo = jogador.is_on_floor() and absf(deslocamento) > delta
	_correndo = _correndo and jogador.tempo_knockback <= 0.0 and not jogador.dash_component.esta_dashing
	_correndo = _correndo and not jogador.esta_travado_por_overflow() and not jogador.usando_recovery_flask() and not jogador.grapple_em_curso
	if _correndo:
		_sentido_corrida = signf(deslocamento)
		var quadros_por_pixel := _fps_corrida / maxf(jogador.SPEED, 1.0)
		_fase_corrida = fposmod(_fase_corrida + absf(deslocamento) * quadros_por_pixel, float(_quadros_corrida))


func _process(_delta: float) -> void:
	if jogador.grapple_em_curso:
		ataque.cancelar_apresentacao()
		return
	if jogador.usando_recovery_flask():
		ataque.cancelar_apresentacao()
		_atualizar_restore()
		return
	if jogador.dash_component.esta_dashing or jogador.tempo_knockback > 0.0 or jogador.esta_travado_por_overflow() or jogador.tempo_bloqueio_ataque > 0.0 or jogador.vida_atual <= 0:
		ataque.cancelar_apresentacao()

	var direcao: float = jogador.direcao_olhar
	var proxima: StringName = &"idle"
	if evento == &"double_jump" and (jogador.is_on_floor() or deslizando or jogador.dash_component.esta_dashing or ataque.apresentando_ataque()):
		evento = &""
	if jogador.dash_component.esta_dashing:
		proxima = &"dash"
		direcao = jogador.dash_component.direcao_dash
	elif ataque.apresentando_ataque():
		_posar_ataque()
		return
	elif evento == &"double_jump":
		proxima = evento
	elif deslizando:
		proxima = &"wall_slide"
	elif not jogador.is_on_floor():
		proxima = &"jump" if jogador.velocity.y < 0.0 else &"fall"
	elif _correndo:
		flip_h = _sentido_corrida < 0.0
		_aplicar_quadro(&"run", floori(_fase_corrida))
		return

	flip_h = direcao < 0.0
	if proxima != animation:
		play(proxima)


func posar_grapple(nome: StringName, progresso: float, lado: float) -> void:
	flip_h = lado < 0.0
	var total := sprite_frames.get_frame_count(nome)
	_aplicar_quadro(nome, mini(total - 1, floori(progresso * total)))


func posicao_emissor_grapple() -> Vector2:
	var pulso := Vector2(39, -43)
	match animation:
		&"grapple_start": pulso.y += 4 - frame * 2
		&"grapple_fire": pulso.y += [0, -1, 1][frame]
		&"grapple_land":
			pulso = [Vector2(39, -43), Vector2(25, -21), Vector2(25, -12), Vector2(19, -11)][frame]
	if flip_h:
		pulso.x *= -1
	return to_global(pulso + offset_original)


func encerrar_grapple() -> void:
	evento = &""
	_medindo_corrida = false
	_correndo = false


func _posar_ataque() -> void:
	var nome: String = "basic_attack_up" if ataque.ataque_para_cima else "basic_attack"
	var quadro: int = ataque.quadro_corporal()
	if not jogador.is_on_floor():
		nome += "_air"
		quadro = quadro * 2 + (0 if jogador.velocity.y < 0.0 else 1)
	elif _correndo:
		nome += "_run_contra" if _sentido_corrida * ataque.sentido_flash < 0.0 else "_run"
		quadro = quadro * _quadros_corrida + floori(_fase_corrida)

	flip_h = ataque.sentido_flash < 0.0
	_aplicar_quadro(StringName(nome), quadro)


func _aplicar_quadro(nome: StringName, quadro: int) -> void:
	if animation != nome:
		animation = nome
	if is_playing():
		pause()
	set_frame_and_progress(quadro, 0.0)


## A pose segue o tempo restante do Flask, inclusive ao interromper a cura.
func _atualizar_restore() -> void:
	evento = &""
	flip_h = jogador.direcao_olhar < 0
	if animation != &"restore":
		play(&"restore")
		pause()
	var total: int = sprite_frames.get_frame_count(&"restore")
	var progresso: float = 1.0 - jogador.tempo_recovery_flask / Jogador.RECOVERY_FLASK_DURACAO
	var fase: float = clampf(progresso * total, 0.0, float(total) - 0.001)
	var quadro: int = floori(fase)
	set_frame_and_progress(quadro, fase - quadro)


func tocar_evento(nome: StringName, direcao: float = 0.0) -> void:
	evento = nome
	direcao_evento = direcao
	play(nome)


func limpar_estado() -> void:
	ataque.cancelar_apresentacao()
	_fase_corrida = 0.0
	_medindo_corrida = false
	_correndo = false
	deslizando = false
	evento = &""
	play(&"idle")


func _encerrar_evento() -> void:
	if animation == evento:
		evento = &""

