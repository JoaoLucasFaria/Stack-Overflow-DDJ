extends Node2D

@export var custo_overflow: float = 30.0
@export var recarga_segundos: float = 14.0
@export var acompanha_jogador: bool = false
@export_range(1.0, 1200.0, 1.0) var largura: float = 300.0
@export_range(1.0, 1200.0, 1.0) var altura: float = 220.0
@export_range(0.1, 60.0, 0.1) var duracao: float = 7.0
@export_range(1, 50, 1) var dano: int = 3

const GRUPO: StringName = &"regioes_bounds_check"
const DURACAO_FALHA: float = 0.32
const FATOR_CONTENCAO: float = 0.90

class Falha:
	var borda: Vector2
	var ponto_alvo: Vector2
	var corpo: WeakRef
	var restante: float = DURACAO_FALHA
	var causou_dano: bool = false

var _dentro: Dictionary = {}
var _afetados: Dictionary = {}
var _falhas: Array[Falha] = []
var _restante: float = 0.0
var _limites: Rect2
var _jogador: Jogador
var _campanha: Node


func ativar(alvo: Jogador, controle: EquipamentosAtivos) -> bool:
	for regiao in get_tree().get_nodes_in_group(GRUPO):
		if not regiao.is_queued_for_deletion() and regiao._jogador == alvo:
			controle.aviso.emit("bounds.check(): ja existe uma regiao ativa.")
			return false
	_jogador = alvo
	_campanha = get_tree().get_first_node_in_group("main_campanha")
	# Usa o centro do jogador, como os outros equipamentos do cenario.
	global_position = alvo.global_position + Vector2(20, 20)
	var tamanho := Vector2(largura, altura)
	_limites = Rect2(-tamanho * 0.5, tamanho)
	_restante = duracao
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 1
	add_to_group(GRUPO)
	alvo.morreu.connect(queue_free)
	alvo.tree_exiting.connect(queue_free)
	_observar_alvos()
	queue_redraw()
	return true


func _physics_process(delta: float) -> void:
	if is_queued_for_deletion():
		return
	_restante -= delta
	if _restante <= 0.0 or not is_instance_valid(_jogador) or _jogador.vida_atual <= 0 or (is_instance_valid(_campanha) and _campanha.partida_terminou):
		queue_free()
		return
	for i in range(_falhas.size() - 1, -1, -1):
		_falhas[i].restante -= delta
		if _falhas[i].restante <= 0.0:
			_falhas.remove_at(i)
	_observar_alvos()
	queue_redraw()


func fator_contencao(chefe: BossBase) -> float:
	if not is_inside_tree() or is_queued_for_deletion() or _restante <= 0.0:
		return 1.0
	return FATOR_CONTENCAO if _limites.has_point(to_local(_centro_hitbox(chefe))) else 1.0


func _centro_hitbox(corpo: Node2D) -> Vector2:
	var forma := corpo.get_node_or_null("CollisionShape2D") as CollisionShape2D
	return forma.global_position if forma != null else corpo.global_position


func _observar_alvos() -> void:
	var observados: Dictionary = {}
	for grupo: StringName in [&"inimigos", &"chefes", &"ecos_race"]:
		for corpo: Node2D in get_tree().get_nodes_in_group(grupo):
			var alvo: Node2D = corpo.call("alvo_compartilhado") as Node2D if corpo.has_method("alvo_compartilhado") else corpo
			if corpo.is_queued_for_deletion() or not _alvo_vivo(alvo):
				continue
			var posicao: Vector2 = to_local(_centro_hitbox(corpo))
			var dentro: bool = _limites.has_point(posicao)
			if dentro and alvo is BossBase:
				alvo.fonte_contencao_bounds = self
			if _afetados.has(alvo.get_instance_id()):
				continue
			var id: int = corpo.get_instance_id()
			if dentro:
				observados[id] = posicao
			elif _dentro.has(id):
				_violacao(alvo, corpo, _dentro[id], posicao)
	_dentro = observados


func _alvo_vivo(alvo: Node2D) -> bool:
	if not is_instance_valid(alvo) or not alvo.is_inside_tree() or alvo.is_queued_for_deletion():
		return false
	if alvo is InimigoBase or alvo is BossBase:
		return not alvo.encerrado and alvo.vida_atual > 0
	return false


func _violacao(alvo: Node2D, corpo: Node2D, origem: Vector2, destino: Vector2) -> void:
	# Gasta a tentativa inclusive quando o chefe bloqueia o dano.
	_afetados[alvo.get_instance_id()] = true
	var deslocamento: Vector2 = destino - origem
	var fracao: float = 1.0
	if deslocamento.x > 0.0:
		fracao = minf(fracao, (_limites.end.x - origem.x) / deslocamento.x)
	elif deslocamento.x < 0.0:
		fracao = minf(fracao, (_limites.position.x - origem.x) / deslocamento.x)
	if deslocamento.y > 0.0:
		fracao = minf(fracao, (_limites.end.y - origem.y) / deslocamento.y)
	elif deslocamento.y < 0.0:
		fracao = minf(fracao, (_limites.position.y - origem.y) / deslocamento.y)
	var falha := Falha.new()
	falha.borda = origem.lerp(destino, fracao)
	falha.ponto_alvo = destino
	falha.corpo = weakref(corpo)
	_falhas.append(falha)
	if alvo is BossBase and alvo.protecao_fase_restante > 0.0:
		return
	var vida_antes: int = alvo.vida_atual
	alvo.call("receber_dano", dano)
	falha.causou_dano = is_instance_valid(alvo) and alvo.vida_atual < vida_antes


func _draw() -> void:
	if _restante <= 0.0:
		return
	var intensidade: float = lerpf(0.2, 1.0, clampf(_restante / 0.8, 0.0, 1.0))
	var cor := Color(0.94, 0.35, 1.0, 0.85 * intensidade)
	draw_rect(_limites, Color(0.60, 0.13, 0.82, 0.10 * intensidade))
	var a: Vector2 = _limites.position
	var b: Vector2 = _limites.end
	var tracos := PackedVector2Array([a, Vector2(b.x, a.y), b, Vector2(a.x, b.y), a])
	for i in 4:
		var inicio: Vector2 = tracos[i]
		var fim: Vector2 = tracos[i + 1]
		draw_dashed_line(inicio, fim, cor, 2.0, 9.0)
		draw_line(inicio, inicio.move_toward(fim, 12.0), cor, 3.0)
		draw_line(fim.move_toward(inicio, 12.0), fim, cor, 3.0)
	for falha in _falhas:
		_desenhar_falha(falha)


func _desenhar_falha(falha: Falha) -> void:
	var alfa: float = falha.restante / DURACAO_FALHA
	var ponto: Vector2 = falha.borda
	var pulso := Color(1.0, 0.19, 0.43, alfa) if falha.causou_dano else Color(0.75, 0.45, 0.86, alfa * 0.65)
	var tangente: Vector2 = Vector2.DOWN if absf(absf(ponto.x) - largura * 0.5) < 1.0 else Vector2.RIGHT
	draw_line(ponto - tangente * 16.0, ponto + tangente * 16.0, pulso, 4.0)
	if not falha.causou_dano:
		return

	var corpo := falha.corpo.get_ref() as Node2D
	var centro: Vector2 = to_local(_centro_hitbox(corpo)) if is_instance_valid(corpo) else falha.ponto_alvo
	var expansao: float = 1.0 + (1.0 - alfa) * 1.25
	for i in 7:
		var pixel: Vector2 = centro + Vector2((i * 13) % 37 - 18, (i * 17) % 31 - 15) * expansao
		draw_rect(Rect2(pixel.round(), Vector2(3 + i % 3, 2)), pulso)
	var texto: Vector2 = centro + Vector2(-13, -23 - 8 * (1.0 - alfa))
	draw_string(ThemeDB.fallback_font, texto.round() + Vector2(1, 1), "OOB!", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 13, Color(0.14, 0.02, 0.12, alfa))
	draw_string(ThemeDB.fallback_font, texto.round(), "OOB!", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 13, Color(1.0, 0.77, 0.90, alfa))
