extends AnimatedSprite2D

@onready var jogador: Jogador = get_parent() as Jogador
@onready var ataque = $"../AtaqueBasico"
@onready var offset_original: Vector2 = offset

var deslizando: bool = false
var evento: StringName = &""
var direcao_evento: float = 0.0
var _fase_corrida: float = 0.0

const CICLO_CORRIDA: float = 4.0
const FPS_CORRIDA: float = 11.0


func _ready() -> void:
	animation_finished.connect(_encerrar_evento)
	RenderingServer.frame_pre_draw.connect(_alinhar_pixels)
	play(&"idle")


func _alinhar_pixels() -> void:
	# Ajusta apenas o desenho do sprite depois que a camera atualiza.
	var para_tela: Transform2D = get_screen_transform()
	var ancora: Vector2 = para_tela * offset_original
	offset = para_tela.affine_inverse() * ancora.round()


func _process(delta: float) -> void:
	if jogador.usando_recovery_flask():
		ataque.cancelar_apresentacao()
		_atualizar_restore()
		return
	if evento == &"grapple" or jogador.dash_component.esta_dashing or jogador.tempo_knockback > 0.0 or jogador.esta_travado_por_overflow() or jogador.tempo_bloqueio_ataque > 0.0 or jogador.vida_atual <= 0:
		ataque.cancelar_apresentacao()

	var correndo: bool = jogador.is_on_floor() and absf(jogador.velocity.x) > 1.0
	if correndo:
		if animation == &"run":
			_fase_corrida = float(frame) + frame_progress
		else:
			_fase_corrida = fposmod(_fase_corrida + delta * FPS_CORRIDA, CICLO_CORRIDA)

	var direcao: float = jogador.direcao_olhar
	var proxima: StringName = &"idle"
	if evento == &"double_jump" and (jogador.is_on_floor() or deslizando or jogador.dash_component.esta_dashing or ataque.apresentando_ataque()):
		evento = &""
	if evento == &"grapple":
		proxima = evento
		direcao = direcao_evento
	elif jogador.dash_component.esta_dashing:
		proxima = &"dash"
		direcao = jogador.dash_component.direcao_dash
	elif ataque.apresentando_ataque():
		_posar_ataque(correndo)
		return
	elif evento == &"double_jump":
		proxima = evento
	elif deslizando:
		proxima = &"wall_slide"
	elif not jogador.is_on_floor():
		proxima = &"jump" if jogador.velocity.y < 0.0 else &"fall"
	elif correndo:
		proxima = &"run"

	flip_h = direcao < 0.0
	if proxima != animation:
		var retomando_corrida: bool = proxima == &"run" and String(animation).begins_with("basic_attack")
		play(proxima)
		if retomando_corrida:
			set_frame_and_progress(floori(_fase_corrida), fposmod(_fase_corrida, 1.0))


func _posar_ataque(correndo: bool) -> void:
	var nome: String = "basic_attack_up" if ataque.ataque_para_cima else "basic_attack"
	var quadro: int = ataque.quadro_corporal()
	if not jogador.is_on_floor():
		nome += "_air"
		quadro = quadro * 2 + (0 if jogador.velocity.y < 0.0 else 1)
	elif correndo:
		nome += "_run"
		var passada: int = floori(_fase_corrida)
		if jogador.velocity.x * ataque.sentido_flash < 0.0:
			passada = 3 - passada
		quadro = quadro * 4 + passada

	flip_h = ataque.sentido_flash < 0.0
	if animation != StringName(nome):
		animation = StringName(nome)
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
	deslizando = false
	evento = &""
	play(&"idle")


func _encerrar_evento() -> void:
	if animation == evento:
		evento = &""

