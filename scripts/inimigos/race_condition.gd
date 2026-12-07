extends InimigoBase

## Duas execucoes concorrentes compartilham um HP; so atacam em conjunto.
const CENA_ECO: PackedScene = preload("res://cenas/inimigos/race_echo.tscn")
enum Estado { PROCURANDO, AVISO, DIVIDIDOS, ABERTURA }

@export var tempo_divididos: float = 2.7
@export var tempo_abertura: float = 2.0
@export var altura_eco: float = 110.0
var estado: Estado = Estado.PROCURANDO
var relogio: float = 0.8
var eco: CharacterBody2D
var tempo_animacao: float = 0.0


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if encerrado:
		return
	var sprite: VisualInimigo = $Visual
	rotulo.visible = estado != Estado.DIVIDIDOS
	sprite.flip_h = direcao < 0.0
	if tempo_flash > 0.0:
		sprite.posar(3, Color(1.55, 1.15, 1.4))
	else:
		match estado:
			Estado.AVISO:
				sprite.posar(3, Color(1.35, 1.12, 1.28))
			Estado.DIVIDIDOS:
				var cor: Color = Color(1.25, 1.2, 1.3) if tempo_animacao < 0.26 else Color.WHITE
				sprite.posar(4, cor)
			Estado.ABERTURA:
				var reunindo: bool = relogio > tempo_abertura - 0.25
				sprite.posar(4 if reunindo else 0)
			_:
				var pulso: float = sin(Time.get_ticks_msec() * 0.006) * 0.13
				sprite.posar(0, Color(1.1 + pulso, 1.1 - pulso, 1.15), absf(velocity.x) > 2.0)
	queue_redraw()


func _draw() -> void:
	if estado != Estado.DIVIDIDOS or tempo_animacao > 0.26 or not is_instance_valid(eco):
		return
	var inicio := Vector2(0, -12)
	var fim: Vector2 = to_local(eco.global_position)
	for indice in 9:
		var t: float = fposmod(float(indice) / 9.0 + tempo_animacao * 3.0, 1.0)
		var ponto: Vector2 = inicio.lerp(fim, t) + Vector2(indice % 3 * 4 - 4, 0)
		var cor := Color("#a2fff6") if indice % 2 == 0 else Color("#ee60b6")
		cor.a = 1.0 - tempo_animacao / 0.26
		draw_rect(Rect2(ponto.round(), Vector2(2 + indice % 3, 2)), cor)


func _pensar(delta: float) -> void:
	var alvo: Node2D = _alvo_da_ia()
	if not is_instance_valid(alvo):
		velocity.x = 0.0
		return
	if estado == Estado.PROCURANDO:
		_patrulhar_ou_perseguir()
		if global_position.distance_to(alvo.global_position) < 245.0:
			estado = Estado.AVISO
			relogio = 0.42
	elif estado == Estado.AVISO:
		velocity.x = 0.0
		relogio -= delta
		if relogio <= 0.0:
			_dividir()
	elif estado == Estado.DIVIDIDOS:
		tempo_animacao += delta
		relogio -= delta
		var diferenca: float = alvo.global_position.x - global_position.x
		direcao = signf(diferenca) if absf(diferenca) > 10.0 else direcao
		velocity.x = direcao * velocidade * 1.25 if _pode_caminhar(direcao) else 0.0
		# O clone gerencia sua propria perseguicao e investida em race_echo.gd.
		if relogio <= 0.0:
			_reunir()
	elif estado == Estado.ABERTURA:
		velocity.x = 0.0
		relogio -= delta
		if relogio <= 0.0:
			estado = Estado.PROCURANDO
			relogio = 0.0


func _iniciar_ataque() -> void:
	# O golpe coordenado ocorre pela perseguicao e pelo contato do eco.
	pass


func _dividir() -> void:
	estado = Estado.DIVIDIDOS
	relogio = tempo_divididos
	tempo_animacao = 0.0
	if not is_instance_valid(eco):
		call_deferred("_criar_eco")


func _criar_eco() -> void:
	if encerrado or not is_inside_tree() or estado != Estado.DIVIDIDOS or is_instance_valid(eco):
		return
	eco = CENA_ECO.instantiate() as CharacterBody2D
	eco.set("fonte", self)
	get_parent().add_child(eco)
	eco.global_position = global_position + Vector2(0, -65)


func _reunir() -> void:
	if is_instance_valid(eco):
		eco.call("fragmentar_visual", global_position + Vector2(0, -9))
		eco.queue_free()
		eco = null
	estado = Estado.ABERTURA
	relogio = tempo_abertura


func interromper_ataques(duracao: float = 1.0) -> bool:
	if not super.interromper_ataques(duracao):
		return false
	_reunir()
	return true


func _morrer() -> void:
	if is_instance_valid(eco):
		eco.call("fragmentar_visual")
		eco.queue_free()
	super._morrer()
