extends InimigoBase

## Syntax Error: prepara, salta baixo e avanca como um quadrupede dando um bote.
## Mantem os sprites e o controlador visual do Parser Glitch.
const DISTANCIA_INICIO_BOTE: float = 95.0
const DISTANCIA_INVESTIDA: float = 90.0
const VELOCIDADE_INVESTIDA: float = 360.0
const IMPULSO_VERTICAL_BOTE: float = -85.0
const ALCANCE_ACERTO_BOTE: float = 42.0
const ALTURA_ACERTO_BOTE: float = 60.0
const TEMPO_RECUPERACAO: float = 0.18
const DURACAO_POSE_GOLPE: float = 0.43

var _lado_golpe: float = -1.0
var _distancia_restante: float = 0.0
var _tempo_golpe_visual: float = 0.0
var _tempo_recuperacao: float = 0.0
var _inicio_golpe_x: float = 0.0
var _bote_ativo: bool = false
var _acertou_neste_bote: bool = false


func _physics_process(delta: float) -> void:
	# Interrupcoes e empurroes tem prioridade sobre a investida.
	if interrupcao_restante > 0.0 or tempo_empurrao > 0.0:
		_cancelar_bote()

	_tempo_recuperacao = maxf(0.0, _tempo_recuperacao - delta)
	var estava_avancando: bool = _bote_ativo
	var x_anterior: float = global_position.x

	# A classe base continua responsavel pela gravidade e pelo move_and_slide.
	super._physics_process(delta)
	if encerrado:
		return

	if estava_avancando and _bote_ativo:
		var deslocamento: float = maxf(0.0, (global_position.x - x_anterior) * _lado_golpe)
		_distancia_restante = maxf(0.0, _distancia_restante - deslocamento)
		_tentar_acertar_bote()

		# Nunca atravessa paredes nem continua empurrando uma colisao.
		if _distancia_restante <= 0.01 or deslocamento <= 0.01 or is_on_wall():
			_encerrar_bote()

	_atualizar_visual(delta)


func _pensar(delta: float) -> void:
	if _bote_ativo:
		# Ao tocar o solo, respeita a deteccao de bordas do inimigo base.
		if is_on_floor() and not _pode_caminhar(_lado_golpe):
			_encerrar_bote()
			return
		velocity.x = _lado_golpe * minf(
			VELOCIDADE_INVESTIDA,
			_distancia_restante / maxf(delta, 0.001)
		)
		return

	if _tempo_recuperacao > 0.0:
		velocity.x = 0.0
		return

	# O bote inicia um pouco antes de o inimigo chegar ao corpo do jogador.
	# Nao modifica o alcance de ataque de nenhum outro inimigo.
	if is_on_floor() and tempo_ate_ataque <= 0.0 and _alvo_proximo(DISTANCIA_INICIO_BOTE):
		_iniciar_ataque()
		return

	super._pensar(delta)


func _executar_ataque() -> void:
	# Chamado pela classe base ao terminar o aviso amarelo.
	if encerrado or interrupcao_restante > 0.0:
		return

	_lado_golpe = -1.0 if direcao < 0.0 else 1.0
	var alvo: Node2D = _alvo_da_ia()
	if is_instance_valid(alvo):
		var diferenca_x: float = alvo.global_position.x - global_position.x
		if absf(diferenca_x) > 0.01:
			_lado_golpe = signf(diferenca_x)

	# Nao inicia investida no ar ou diretamente para um abismo.
	if not is_on_floor() or not _pode_caminhar(_lado_golpe):
		return

	_inicio_golpe_x = global_position.x
	_distancia_restante = DISTANCIA_INVESTIDA
	_tempo_golpe_visual = DURACAO_POSE_GOLPE
	_tempo_recuperacao = 0.0
	_acertou_neste_bote = false
	_bote_ativo = true

	# Salto discreto: parece um bote, nao um pulo alto.
	if is_on_floor():
		velocity.y = IMPULSO_VERTICAL_BOTE


func _tentar_acertar_bote(alvo_direto: Node2D = null) -> void:
	if not _bote_ativo or _acertou_neste_bote:
		return

	var alvo: Node2D = alvo_direto if is_instance_valid(alvo_direto) else _alvo_da_ia()
	if not is_instance_valid(alvo):
		return
	if alvo == jogador and jogador.vida_atual <= 0:
		return

	var centro_alvo: Vector2 = alvo.global_position
	if alvo == jogador:
		# O pivot do jogador nao coincide necessariamente com o centro da colisao.
		var forma_jogador: CollisionShape2D = jogador.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if forma_jogador != null:
			centro_alvo = forma_jogador.global_position

	var diferenca: Vector2 = centro_alvo - global_position
	if diferenca.x * _lado_golpe < -12.0:
		return
	if absf(diferenca.x) > ALCANCE_ACERTO_BOTE or absf(diferenca.y) > ALTURA_ACERTO_BOTE:
		return

	# Um unico acerto por bote; evita duplicar dano de contato e da investida.
	_acertou_neste_bote = true
	if alvo != jogador and alvo.has_method("receber_impacto"):
		alvo.call("receber_impacto")
	elif alvo == jogador:
		jogador.receber_dano(dano, global_position)


func _ao_encostar_no_jogador(corpo: Node2D) -> void:
	if _bote_ativo:
		if corpo is Jogador:
			_tentar_acertar_bote(corpo)
		return
	super._ao_encostar_no_jogador(corpo)


func _encerrar_bote() -> void:
	_bote_ativo = false
	_distancia_restante = 0.0
	velocity.x = 0.0
	_tempo_recuperacao = TEMPO_RECUPERACAO


func _cancelar_bote() -> void:
	_bote_ativo = false
	_distancia_restante = 0.0
	_tempo_golpe_visual = 0.0
	_tempo_recuperacao = 0.0


func interromper_ataques(duracao: float = 1.0) -> bool:
	var interrompeu: bool = super.interromper_ataques(duracao)
	if interrompeu:
		_cancelar_bote()
	return interrompeu


func aplicar_empurrao(origem: Vector2, forca: float = 480.0, duracao: float = 0.22) -> void:
	super.aplicar_empurrao(origem, forca, duracao)
	if tempo_empurrao > 0.0:
		_cancelar_bote()


func _atualizar_visual(delta: float) -> void:
	var sprite: VisualInimigo = $Visual
	_tempo_golpe_visual = maxf(0.0, _tempo_golpe_visual - delta)
	sprite.flip_h = (_lado_golpe if _tempo_golpe_visual > 0.0 else direcao) < 0.0
	if tempo_flash > 0.0:
		sprite.posar(4, Color(1.55, 0.92, 1.0))
	elif _tempo_golpe_visual > 0.0:
		sprite.posar(3, Color(1.23, 1.04, 1.10))
	elif preparando_ataque:
		sprite.posar(0, Color(1.4, 0.85, 0.75))
	else:
		sprite.posar(0, Color.WHITE, absf(velocity.x) > 2.0)
	queue_redraw()


func _draw() -> void:
	if _tempo_golpe_visual <= 0.0:
		return
	var extensao: float = clampf(
			(global_position.x - _inicio_golpe_x) * _lado_golpe,
			0.0,
			DISTANCIA_INVESTIDA
	)
	if extensao < 1.0:
		return
	var brilho: float = _tempo_golpe_visual / DURACAO_POSE_GOLPE
	for faixa in 3:
		var fim: Vector2 = Vector2(-_lado_golpe * (18.0 + faixa * 3.0), -15.0 + faixa * 6.0)
		var inicio: Vector2 = fim - Vector2(_lado_golpe * extensao * (1.2 - faixa * 0.2), 0.0)
		var cor: Color = Color(1.0, 0.18 + faixa * 0.09, 0.42 + faixa * 0.13, brilho)
		draw_line(inicio.round(), fim.round(), cor, 2.0)
