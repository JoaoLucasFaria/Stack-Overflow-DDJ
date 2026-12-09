extends Node2D

signal travessia_concluida

enum Estado { OCIOSO, PREPARANDO, DISPARANDO, CONECTADO, ELEVANDO, CRUZANDO, CHEGANDO }

const ALCANCE := 285.0
const PREPARACAO := 0.10
const DISPARO := 0.13
const CONEXAO := 0.05
const CHEGADA := 0.18
const ANCORA = preload("res://assets/efeitos/grapple/ancora.png")
const CABECA = preload("res://assets/efeitos/grapple/cabeca.png")
const EMISSOR = preload("res://assets/efeitos/grapple/emissor.png")

var jogador: Jogador
var ancora: Marker2D
var passagem: Marker2D
var destino: Marker2D
var barreira: StaticBody2D
var estado := Estado.OCIOSO
var concluido := false

var _tempo := 0.0
var _duracao := 0.0
var _inicio := Vector2.ZERO
var _seguro := Vector2.ZERO
var _lado := 1.0
var _ignora_barreira := false
var _ancora_visual: Sprite2D


func _ready() -> void:
	z_index = 3
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ancora_visual = Sprite2D.new()
	_ancora_visual.texture = ANCORA
	add_child(_ancora_visual)
	_ancora_visual.global_position = ancora.global_position + Vector2(0, 2)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(jogador):
		cancelar()
		return
	if estado == Estado.OCIOSO:
		var disponivel := _disponivel()
		_ancora_visual.modulate = Color("#a5ffff") if disponivel else Color("#779cad")
		if concluido:
			_ancora_visual.modulate = Color("#79d8c7")
		if disponivel and Input.is_action_just_pressed("grapple_final"):
			tentar_disparar()
		return
	if jogador.vida_atual <= 0 or jogador.esta_travado_por_overflow() or jogador.tempo_knockback > 0.0:
		cancelar()
		return
	if not concluido and Input.is_action_just_pressed("grapple_final"):
		cancelar()
		return
	_tempo += delta
	match estado:
		Estado.PREPARANDO:
			_pose(&"grapple_start")
			if _tempo >= _duracao:
				_fase(Estado.DISPARANDO, DISPARO)
		Estado.DISPARANDO:
			_pose(&"grapple_fire")
			if _tempo >= _duracao:
				if not _linha_livre():
					cancelar()
					return
				_fase(Estado.CONECTADO, CONEXAO)
		Estado.CONECTADO:
			if _tempo >= _duracao:
				_inicio = jogador.global_position
				_fase(Estado.ELEVANDO, clampf(_inicio.distance_to(passagem.global_position) / 710.0, 0.09, 0.43))
		Estado.ELEVANDO:
			_tracionar(passagem.global_position)
			if estado == Estado.ELEVANDO and _tempo >= _duracao:
				_seguro = jogador.global_position
				jogador.add_collision_exception_with(barreira)
				_ignora_barreira = true
				barreira.get_node("Visual").modulate.a = 0.22
				_inicio = jogador.global_position
				_fase(Estado.CRUZANDO, 0.19)
		Estado.CRUZANDO:
			_tracionar(destino.global_position)
			if estado == Estado.CRUZANDO and _tempo >= _duracao:
				if jogador.global_position.distance_to(destino.global_position) > 1.0:
					cancelar()
					return
				concluido = true
				barreira.set_deferred("collision_layer", 0)
				barreira.get_node("Visual").hide()
				_remover_excecao()
				travessia_concluida.emit()
				_fase(Estado.CHEGANDO, CHEGADA)
		Estado.CHEGANDO:
			_pose(&"grapple_land")
			jogador.move_and_collide(Vector2(0, 90.0 * delta))
			if _tempo >= _duracao:
				cancelar()
	_ancora_visual.modulate = Color(1.25, 1.45, 1.45) if estado == Estado.CONECTADO else Color.WHITE
	queue_redraw()


func _disponivel() -> bool:
	return (
		not concluido and jogador.grapple_liberado and jogador.vida_atual > 0
		and not jogador.grapple_em_curso and not jogador.usando_recovery_flask()
		and not jogador.dash_component.esta_dashing and not jogador.esta_travado_por_overflow()
		and jogador.tempo_knockback <= 0.0 and jogador.tempo_bloqueio_ataque <= 0.0
		and not jogador._mapa_aberto() and not jogador.get_node("AtaqueBasico").apresentando_ataque()
		and jogador.global_position.x <= passagem.global_position.x
		and jogador.global_position.distance_to(ancora.global_position) <= ALCANCE
	)


func tentar_disparar() -> bool:
	if not is_instance_valid(jogador) or not can_process() or not _disponivel():
		return false
	if (
		not _linha_livre()
		or not _segmento_livre(jogador.global_position, passagem.global_position, false)
		or not _segmento_livre(passagem.global_position, destino.global_position, true)
	):
		return false
	_lado = -1.0 if ancora.global_position.x < jogador.global_position.x else 1.0
	jogador.grapple_em_curso = true
	jogador.velocity = Vector2.ZERO
	jogador.visual.evento = &""
	_fase(Estado.PREPARANDO, PREPARACAO)
	_pose(&"grapple_start")
	return true


func _linha_livre() -> bool:
	var origem := jogador.global_position + Vector2(20, -8)
	var raio := PhysicsRayQueryParameters2D.create(origem, ancora.global_position, 1, [jogador.get_rid()])
	return get_world_2d().direct_space_state.intersect_ray(raio).is_empty()


func _segmento_livre(origem: Vector2, alvo: Vector2, atravessar_barreira: bool) -> bool:
	var teste := PhysicsTestMotionParameters2D.new()
	teste.from = Transform2D(jogador.global_transform.x, jogador.global_transform.y, origem)
	teste.motion = alvo - origem
	teste.margin = jogador.safe_margin
	if atravessar_barreira:
		teste.exclude_bodies = [barreira.get_rid()]
	return not PhysicsServer2D.body_test_motion(jogador.get_rid(), teste)


func _fase(nova: Estado, duracao: float) -> void:
	estado = nova
	_tempo = 0.0
	_duracao = duracao


func _progresso() -> float:
	return clampf(_tempo / _duracao, 0.0, 1.0)


func _pose(nome: StringName) -> void:
	jogador.visual.posar_grapple(nome, _progresso(), _lado)


func _tracionar(alvo: Vector2) -> void:
	var parte := _progresso()
	var ponto := _inicio.lerp(alvo, smoothstep(0.0, 1.0, parte))
	if jogador.move_and_collide(ponto - jogador.global_position) != null:
		cancelar()
		return
	var progresso_pose := parte * 0.65 if estado == Estado.ELEVANDO else 0.65 + parte * 0.35
	if estado == Estado.CRUZANDO and jogador.global_position.x > ancora.global_position.x + 25.0:
		_lado = -1.0
	jogador.visual.posar_grapple(&"grapple_pull", progresso_pose, _lado)


func _remover_excecao() -> void:
	if _ignora_barreira and is_instance_valid(jogador) and is_instance_valid(barreira):
		jogador.remove_collision_exception_with(barreira)
	_ignora_barreira = false


func cancelar() -> void:
	if estado == Estado.OCIOSO:
		return
	if is_instance_valid(jogador):
		if _ignora_barreira and not concluido and jogador.is_inside_tree() and jogador.vida_atual > 0:
			# Se a passagem foi interrompida, retire o corpo da comporta
			# antes de reativar sua colisão para este jogador.
			jogador.move_and_collide(_seguro - jogador.global_position)
			if jogador.global_position.distance_to(_seguro) > 1.0:
				jogador.global_position = _seguro
		jogador.grapple_em_curso = false
		jogador.visual.encerrar_grapple()
	_remover_excecao()
	if is_instance_valid(barreira) and not concluido:
		barreira.get_node("Visual").modulate.a = 1.0
	estado = Estado.OCIOSO
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED:
		cancelar()


func _exit_tree() -> void:
	cancelar()


func _draw() -> void:
	if estado == Estado.OCIOSO or not is_instance_valid(jogador):
		return
	var saida := to_local(jogador.visual.posicao_emissor_grapple())
	var alvo := to_local(ancora.global_position)
	var vetor := alvo - saida
	var angulo := vetor.angle()
	draw_set_transform(saida, angulo)
	draw_texture(EMISSOR, -EMISSOR.get_size() * 0.5)
	draw_set_transform(Vector2.ZERO)
	if estado == Estado.PREPARANDO or (estado == Estado.CHEGANDO and _progresso() >= 0.45):
		return
	var ponta := alvo
	if estado == Estado.DISPARANDO:
		ponta = saida.lerp(alvo, _progresso())
	elif estado == Estado.CHEGANDO:
		ponta = alvo.lerp(saida, _progresso() / 0.45)
	draw_line(saida, ponta, Color("#091220"), 5.0)
	draw_line(saida, ponta, Color("#3382ad"), 3.0)
	draw_line(saida, ponta, Color("#70f2ed"), 1.0)
	for i in range(4):
		var ponto := saida.lerp(ponta, fposmod(float(i) / 4.0 + _tempo * 2.8, 1.0)).round()
		draw_rect(Rect2(ponto - Vector2.ONE, Vector2(4, 2)), Color("#c4fffa"))
	if estado == Estado.CONECTADO:
		for i in range(6):
			var ponto := alvo + Vector2.from_angle(i * TAU / 6.0) * (14.0 + _progresso() * 12.0)
			draw_rect(Rect2(ponto.round(), Vector2(3, 3)), Color("#ff84c6") if i % 2 == 0 else Color("#85fff2"))
	draw_set_transform(ponta, angulo)
	draw_texture(CABECA, -CABECA.get_size() * 0.5)
	draw_set_transform(Vector2.ZERO)
