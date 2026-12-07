extends AnimatedSprite2D

@onready var jogador: Jogador = get_parent() as Jogador
@onready var ataque = $"../AtaqueBasico"
@onready var offset_original: Vector2 = offset

var deslizando: bool = false
var evento: StringName = &""
var direcao_evento: float = 0.0


func _ready() -> void:
	animation_finished.connect(_encerrar_evento)
	RenderingServer.frame_pre_draw.connect(_alinhar_pixels)
	play(&"idle")


func _alinhar_pixels() -> void:
	# Ajusta apenas o desenho do sprite depois que a camera atualiza.
	var para_tela: Transform2D = get_screen_transform()
	var ancora: Vector2 = para_tela * offset_original
	offset = para_tela.affine_inverse() * ancora.round()


func _process(_delta: float) -> void:
	if jogador.usando_recovery_flask():
		_atualizar_restore()
		return
	var direcao: float = jogador.direcao_olhar
	var proxima: StringName = &"idle"
	if evento == &"double_jump" and (jogador.is_on_floor() or deslizando or jogador.dash_component.esta_dashing or ataque.flash_ataque > 0.0):
		evento = &""
	if evento == &"grapple":
		proxima = evento
		direcao = direcao_evento
	elif jogador.dash_component.esta_dashing:
		proxima = &"dash"
		direcao = jogador.dash_component.direcao_dash
	elif ataque.flash_ataque > 0.0:
		proxima = &"basic_attack_up" if ataque.ataque_para_cima else &"basic_attack"
		direcao = ataque.sentido_flash
	elif evento == &"double_jump":
		proxima = evento
	elif deslizando:
		proxima = &"wall_slide"
	elif not jogador.is_on_floor():
		proxima = &"jump" if jogador.velocity.y < 0.0 else &"fall"
	elif absf(jogador.velocity.x) > 1.0:
		proxima = &"run"

	flip_h = direcao < 0.0
	if proxima == &"basic_attack_up":
		animation = proxima
		pause()
		set_frame_and_progress(ataque.quadro_uppercut(), 0.0)
	elif proxima != animation:
		play(proxima)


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
	deslizando = false
	evento = &""
	play(&"idle")


func _encerrar_evento() -> void:
	if animation == evento:
		evento = &""

