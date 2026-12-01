extends AnimatedSprite2D

@onready var jogador: Jogador = get_parent() as Jogador
@onready var ataque = $"../AtaqueBasico"

var deslizando: bool = false
var evento: StringName = &""
var direcao_evento: float = 0.0


func _ready() -> void:
	animation_finished.connect(_encerrar_evento)
	play(&"idle")


func _process(_delta: float) -> void:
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
		proxima = &"basic_attack"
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
	if proxima != animation:
		play(proxima)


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

