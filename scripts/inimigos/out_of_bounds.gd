extends InimigoBase

## Criatura de teto: somente faces INFERIORES de tetos/plataformas.
## Apos a investida, lanca uma teia visivel e percorre o fio ate outro apoio.
## Nao se teleporta, nao gruda em paredes e ignora correntes do Deadlock.
enum Estado { RASTEJANDO, AVISANDO, INVESTINDO, VULNERAVEL, TECENDO, PUXANDO }

@export_category("Movimentacao")
@export var velocidade_rastejo: float = 78.0
@export var velocidade_investida: float = 600.0
@export var velocidade_teia: float = 610.0
@export var alcance_fixacao: float = 750.0
@export var alcance_deteccao_investida: float = 820.0
@export var tolerancia_horizontal_investida: float = 230.0
@export var janela_vulneravel: float = 0.62
@export var aviso_investida: float = 0.42
@export var aviso_teia: float = 0.35
@export var intervalo_proxima_investida: float = 0.65

var estado: Estado = Estado.VULNERAVEL
var relogio: float = 0.35
var sentido_rastejo: float = 1.0
var direcao_investida: Vector2 = Vector2.DOWN
var tempo_investida: float = 0.0
var ponto_teia: Vector2 = Vector2.ZERO
var ponto_teia_valido: bool = false
var apoio_atual: StaticBody2D
var apoio_destino: StaticBody2D
var limite_esquerdo: float = 0.0
var limite_direito: float = 0.0
var teto_y: float = 0.0
var limites_destino: Vector2 = Vector2.ZERO
var teto_destino_y: float = 0.0
var recarga_investida: float = 0.0
var _passo_visual: float = 0.0
var _tempo_visual: float = 0.0
var _fio_visivel: Vector2 = Vector2.ZERO
var _retracao: float = 0.0
var _isca_investida: Node2D

const BRACOS: Texture2D = preload("res://assets/inimigos/bracos_out_of_bounds.png")
const ENGATE: Texture2D = preload("res://assets/inimigos/engate_out_of_bounds.png")
const TEMPO_RETRACAO_VISUAL: float = 0.14


func _ready() -> void:
	fixo_no_cenario = true
	super._ready()
	call_deferred("_buscar_apoio")


func _physics_process(delta: float) -> void:
	var anterior: Vector2 = global_position
	var tinha_fio: bool = ponto_teia_valido
	var destino_anterior: Vector2 = ponto_teia
	super._physics_process(delta)
	if encerrado:
		return
	_tempo_visual += delta
	_passo_visual += global_position.x - anterior.x if estado == Estado.RASTEJANDO else 0.0
	if ponto_teia_valido:
		_fio_visivel = ponto_teia
		_retracao = 0.0
	elif tinha_fio:
		_fio_visivel = destino_anterior
		_retracao = TEMPO_RETRACAO_VISUAL
	else:
		_retracao = maxf(0.0, _retracao - delta)
	var sprite: VisualInimigo = $Visual
	if tempo_flash > 0.0:
		sprite.posar(6 if _esta_apoiado() else 4, Color(1.55, 1.1, 1.32))
	elif _esta_apoiado():
		sprite.posar(7 if estado == Estado.AVISANDO else 6)
	else:
		match estado:
			Estado.INVESTINDO, Estado.PUXANDO:
				sprite.posar(3)
			Estado.TECENDO:
				sprite.posar(2 if relogio < aviso_teia * 0.65 else 1)
			_:
				sprite.posar(0 if int(_tempo_visual * 6.0) % 3 == 0 else 1)
	queue_redraw()


func _esta_apoiado() -> bool:
	return is_instance_valid(apoio_atual) and (estado == Estado.RASTEJANDO or estado == Estado.AVISANDO)


func _forma_livre(posicao: Vector2) -> bool:
	var consulta: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	consulta.shape = $CollisionShape2D.shape
	consulta.transform = Transform2D(0.0, posicao)
	consulta.collision_mask = 1
	consulta.exclude = [get_rid()]
	return get_world_2d().direct_space_state.intersect_shape(consulta, 1).is_empty()


func _buscar_apoio() -> void:
	if encerrado or not is_inside_tree():
		return
	# Usamos a geometria REAL das plataformas manuais: nenhuma ancoragem
	# em superficies verticais ou nos corpos temporarios do Deadlock.
	var cenario: Node = get_parent().get_parent() if get_parent().get_parent() != null else get_parent()
	var melhor_pontuacao: float = INF
	var melhor: Vector2 = Vector2.ZERO
	var melhor_apoio: StaticBody2D
	var melhor_limites: Vector2
	var melhor_teto: float = 0.0
	var referencia: Vector2 = jogador.global_position + Vector2(20, 20) if is_instance_valid(jogador) else global_position
	for col in cenario.find_children("*", "CollisionShape2D", true, false):
		var forma: CollisionShape2D = col as CollisionShape2D
		if forma == null or not (forma.get_parent() is StaticBody2D):
			continue
		var corpo: StaticBody2D = forma.get_parent() as StaticBody2D
		if corpo.is_in_group("barreiras_deadlock") or (corpo.collision_layer & 1) == 0:
			continue
		var retangulo: RectangleShape2D = forma.shape as RectangleShape2D
		if retangulo == null or retangulo.size.x < 90.0:
			continue
		if absf(forma.global_rotation) > 0.05:
			continue # Nunca usar parede ou superficie inclinada.
		var centro: Vector2 = forma.global_position
		var metade: Vector2 = retangulo.size * 0.5
		var baixo: float = centro.y + metade.y
		var y: float = baixo + 14.0 + 4.0  # Centro a 4px da face inferior.
		# Nao usar a face inferior do piso principal como 'teto'.
		if y > referencia.y + 8.0:
			continue
		var esquerda: float = centro.x - metade.x + 21.0
		var direita: float = centro.x + metade.x - 21.0
		if direita <= esquerda:
			continue
		for tentativa_x in [global_position.x, referencia.x, global_position.x - 180.0, global_position.x + 180.0, referencia.x - 125.0, referencia.x + 125.0, esquerda, direita]:
			var x: float = clampf(float(tentativa_x), esquerda, direita)
			var candidato: Vector2 = Vector2(x, y)
			var distancia: float = global_position.distance_to(candidato)
			if distancia > alcance_fixacao or (ponto_teia_valido and distancia < 65.0):
				continue
			if not _forma_livre(candidato):
				continue
			# A linha deve ser percorrivel: nenhum salto atraves de plataforma.
			var raio: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(global_position, candidato, 1)
			raio.exclude = [get_rid(), jogador.get_rid()] if is_instance_valid(jogador) else [get_rid()]
			if not get_world_2d().direct_space_state.intersect_ray(raio).is_empty():
				continue
			var pontuacao: float = absf(x - referencia.x) * 0.5 + distancia * 0.28
			if is_instance_valid(apoio_atual) and apoio_atual == corpo and distancia < 70.0:
				pontuacao += 150.0
			if pontuacao < melhor_pontuacao:
				melhor_pontuacao = pontuacao
				melhor = candidato
				melhor_apoio = corpo
				melhor_limites = Vector2(esquerda, direita)
				melhor_teto = y
	if melhor_pontuacao == INF:
		# Nao move o corpo magicamente para outro lugar. Tenta de novo.
		estado = Estado.VULNERAVEL
		relogio = 0.55
		ponto_teia_valido = false
		return
	ponto_teia = melhor
	ponto_teia_valido = true
	apoio_destino = melhor_apoio
	limites_destino = melhor_limites
	teto_destino_y = melhor_teto
	estado = Estado.TECENDO
	relogio = aviso_teia
	queue_redraw()


func _visada_livre(alvo: Vector2) -> bool:
	# Raycasts contra o cenario (camada 1), inclusive plataformas.
	# Se existir teto/plataforma entre a criatura e o jogador, o ataque
	# nem entra no aviso. O mesmo teste ocorre antes de disparar.
	var espaco: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	for deslocamento_x in [-9.0, 0.0, 9.0]:
		var ajuste: Vector2 = Vector2(deslocamento_x, 0.0)
		var consulta: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(global_position + ajuste, alvo + ajuste, 1)
		consulta.exclude = [get_rid(), jogador.get_rid()]
		if not espaco.intersect_ray(consulta).is_empty():
			return false
	return true


func _pode_mirar_isca(isca: Node2D) -> bool:
	return _pode_investir(isca)


func _pode_investir(destino: Node2D) -> bool:
	if not is_instance_valid(destino):
		return false
	var alvo: Vector2 = ALVOS.centro(destino)
	return (
		absf(alvo.x - global_position.x) <= tolerancia_horizontal_investida
		and global_position.distance_to(alvo) <= alcance_deteccao_investida
		and _visada_livre(alvo)
	)


func _pensar(delta: float) -> void:
	velocity = Vector2.ZERO
	if not is_instance_valid(jogador) or jogador.vida_atual <= 0:
		return
	recarga_investida = maxf(0.0, recarga_investida - delta)
	match estado:
		Estado.RASTEJANDO:
			if not is_instance_valid(apoio_atual):
				_buscar_apoio()
				return
			var dx: float = sentido_rastejo * velocidade_rastejo * delta
			var proximo_x: float = global_position.x + dx
			if proximo_x < limite_esquerdo or proximo_x > limite_direito:
				sentido_rastejo *= -1.0
			else:
				var batida: KinematicCollision2D = move_and_collide(Vector2(dx, 0))
				if batida != null:
					sentido_rastejo *= -1.0
			if recarga_investida <= 0.0 and _pode_investir(_alvo_da_ia()):
				estado = Estado.AVISANDO
				relogio = aviso_investida
		Estado.AVISANDO:
			relogio -= delta
			if relogio <= 0.0:
				# O jogador pode ter mudado de andar durante o aviso.
				var destino: Node2D = _alvo_da_ia()
				if not _pode_investir(destino):
					estado = Estado.RASTEJANDO
					recarga_investida = 0.35
				else:
					_isca_investida = destino if ALVOS.isca_ativa(destino) else null
					var alvo: Vector2 = ALVOS.centro(destino)
					direcao_investida = (alvo - global_position).normalized()
					estado = Estado.INVESTINDO
					# Mantem a investida tempo bastante para cruzar a distancia
					# do teto ate o jogador, sem ficar voando apos alcançá-lo.
					tempo_investida = clampf(global_position.distance_to(alvo) / velocidade_investida + 0.12, 0.22, 1.25)
		Estado.INVESTINDO:
			tempo_investida -= delta
			var batida: KinematicCollision2D = move_and_collide(direcao_investida * velocidade_investida * delta)
			if ALVOS.isca_ativa(_isca_investida) and global_position.distance_to(_isca_investida.global_position) <= 26.0:
				if _ferir_alvo(_isca_investida):
					_isca_investida = null
			if tempo_investida <= 0.0 or batida != null:
				estado = Estado.VULNERAVEL
				relogio = janela_vulneravel
				recarga_investida = intervalo_proxima_investida
		Estado.VULNERAVEL:
			relogio -= delta
			if relogio <= 0.0:
				_buscar_apoio()
		Estado.TECENDO:
			relogio -= delta
			if relogio <= 0.0:
				estado = Estado.PUXANDO
		Estado.PUXANDO:
			var diferenca: Vector2 = ponto_teia - global_position
			var restante: float = diferenca.length()
			if restante <= 4.0:
				_terminar_teia()
			else:
				var movimento: Vector2 = diferenca.normalized() * minf(restante, velocidade_teia * delta)
				var batida: KinematicCollision2D = move_and_collide(movimento)
				if batida != null:
					# Se o caminho foi obstruido, nao teleporta atraves do obstaculo.
					estado = Estado.VULNERAVEL
					relogio = 0.45
					ponto_teia_valido = false
				elif global_position.distance_to(ponto_teia) <= 4.0:
					_terminar_teia()
	queue_redraw()


func _terminar_teia() -> void:
	ponto_teia_valido = false
	apoio_atual = apoio_destino
	limite_esquerdo = limites_destino.x
	limite_direito = limites_destino.y
	teto_y = teto_destino_y
	estado = Estado.RASTEJANDO
	recarga_investida = intervalo_proxima_investida


func _iniciar_ataque() -> void:
	pass


func interromper_ataques(duracao: float = 1.0) -> bool:
	if not super.interromper_ataques(duracao):
		return false
	estado = Estado.VULNERAVEL
	relogio = maxf(relogio, janela_vulneravel)
	if ponto_teia_valido:
		_fio_visivel = ponto_teia
		_retracao = TEMPO_RETRACAO_VISUAL
	ponto_teia_valido = false
	return true


func _draw() -> void:
	if _esta_apoiado():
		_desenhar_bracos()
	if estado == Estado.AVISANDO:
		var carga: float = clampf(1.0 - relogio / maxf(aviso_investida, 0.01), 0.0, 1.0)
		for indice in 5:
			var x: float = (indice - 2) * 7.0
			draw_rect(Rect2(x, 16.0 + indice % 2 * 4.0, 3, 1), Color(1.0, 0.22, 0.45, carga))
	if ponto_teia_valido or _retracao > 0.0:
		_desenhar_fio()


func _desenhar_bracos() -> void:
	# A face inferior esta 18 px acima do centro definido pela IA.
	var superficie: float = to_local(Vector2(global_position.x, teto_y - 18.0)).y
	var cor: Color = Color(1.55, 1.10, 1.32) if tempo_flash > 0.0 else Color.WHITE
	for indice in 2:
		var lado: float = -1.0 if indice == 0 else 1.0
		var fase: float = fposmod(_passo_visual / 30.0 + indice * 0.5, 1.0)
		var alcance: float = 8.0 - fase * 30.0
		var levantar: float = 0.0
		if fase > 0.55:
			var retorno: float = (fase - 0.55) / 0.45
			alcance += 30.0 * retorno
			levantar = sin(retorno * PI) * 7.0

		var ombro := Vector2(lado * 10.0, -1.0)
		var garra := Vector2(lado * 19.0 + alcance - 4.0, superficie + 2.0 + levantar).round()
		# Os pivos seguem a junta e a ponta da garra recortadas da pose original.
		var pivo_ombro := Vector2(10, 22) if indice == 0 else Vector2(9, 22)
		var pivo_garra := Vector2(11, 1) if indice == 0 else Vector2(8, 1)
		var vetor_sprite: Vector2 = pivo_garra - pivo_ombro
		var vetor_apoio: Vector2 = garra - ombro
		var angulo: float = vetor_sprite.angle_to(vetor_apoio)
		var escala: float = vetor_apoio.length() / vetor_sprite.length()
		draw_set_transform(ombro, angulo, Vector2.ONE * escala)
		draw_texture_rect_region(
			BRACOS,
			Rect2(-pivo_ombro, Vector2(20, 26)),
			Rect2(indice * 20, 0, 20, 26),
			cor
		)
	draw_set_transform(Vector2.ZERO)


func _desenhar_fio() -> void:
	var alvo: Vector2 = to_local(_fio_visivel)
	var origem: Vector2 = alvo.normalized() * minf(12.0, alvo.length() * 0.65)
	var fracao: float = 1.0
	if estado == Estado.TECENDO and ponto_teia_valido:
		fracao = clampf(1.0 - relogio / maxf(aviso_teia, 0.01), 0.0, 1.0)
	elif not ponto_teia_valido:
		fracao = _retracao / TEMPO_RETRACAO_VISUAL
	var ponta: Vector2 = origem.lerp(alvo, fracao)
	if origem.distance_squared_to(ponta) < 1.0:
		return
	var folga: float = 0.0 if estado == Estado.PUXANDO else minf(origem.distance_to(ponta) * 0.12, 12.0)
	var meio: Vector2 = ((origem + ponta) * 0.5 + Vector2(0, folga)).round()
	var cabo := PackedVector2Array([origem, meio, ponta.round()])
	draw_polyline(cabo, Color("#28162e"), 4.0)
	draw_polyline(cabo, Color("#ae456b"), 2.0)
	draw_line(origem.lerp(meio, 0.32), origem.lerp(meio, 0.55), Color("#83e4ed"), 1.0)
	draw_texture(ENGATE, ponta.round() - ENGATE.get_size() * 0.5)
