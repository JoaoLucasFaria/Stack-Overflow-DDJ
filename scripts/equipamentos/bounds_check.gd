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
const TEMPO_FORMACAO: float = 0.18
const MAGENTA: Color = Color("#ff3a91")
const ROSA: Color = Color("#ff83bf")
const GLIFOS_OOB: Array[String] = [
	"111101101101111", "111101101101111", "110101110101110", "010010010000010",
]

class Falha:
	var borda: Vector2
	var ponto_alvo: Vector2
	var corpo: WeakRef
	var restante: float = DURACAO_FALHA
	var causou_dano: bool = false

var _dentro: Dictionary = {}
var _afetados: Dictionary = {}
var _falhas: Array[Falha] = []
var _chefes_contidos: Array[BossBase] = []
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
	_chefes_contidos.clear()
	for grupo: StringName in [&"inimigos", &"chefes", &"ecos_race"]:
		for corpo: Node2D in get_tree().get_nodes_in_group(grupo):
			var alvo: Node2D = corpo.call("alvo_compartilhado") as Node2D if corpo.has_method("alvo_compartilhado") else corpo
			if corpo.is_queued_for_deletion() or not _alvo_vivo(alvo):
				continue
			var posicao: Vector2 = to_local(_centro_hitbox(corpo))
			var dentro: bool = _limites.has_point(posicao)
			if dentro and alvo is BossBase:
				alvo.fonte_contencao_bounds = self
				_chefes_contidos.append(alvo)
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
	var idade: float = duracao - _restante
	var formacao: float = clampf(idade / TEMPO_FORMACAO, 0.0, 1.0)
	var intensidade: float = lerpf(0.16, 1.0, clampf(_restante / 0.8, 0.0, 1.0))
	intensidade *= 0.91 + 0.09 * sin(idade * TAU * 1.25)
	_desenhar_regiao(formacao, intensidade, idade)
	for chefe in _chefes_contidos:
		if _contencao_visivel(chefe):
			_marcar_contencao(chefe, idade)
	for falha in _falhas:
		_desenhar_falha(falha)


func _desenhar_regiao(formacao: float, intensidade: float, idade: float) -> void:
	draw_rect(_limites, Color(0.82, 0.06, 0.40, 0.045 * intensidade * formacao))
	var a: Vector2 = _limites.position
	var b: Vector2 = _limites.end
	var cantos := PackedVector2Array([a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)])
	var braco: float = minf(20.0, minf(_limites.size.x, _limites.size.y) * 0.25)
	for i in 4:
		var inicio: Vector2 = cantos[i]
		var fim: Vector2 = cantos[(i + 1) % 4]
		var lado: Vector2 = inicio.direction_to(fim)
		var distancia: float = inicio.distance_to(fim)
		for intervalo in range(ceili(maxf(0.0, distancia - 2.0 * braco) / 20.0)):
			var ponto: float = braco + intervalo * 20.0
			var comprimento: float = minf(11.0, distancia - braco - ponto)
			var atraso: float = absf((ponto + comprimento * 0.5) / distancia - 0.5)
			var visivel: float = smoothstep(0.55 - atraso, 0.82 - atraso, formacao)
			draw_line(inicio + lado * ponto, inicio + lado * (ponto + comprimento), Color(MAGENTA, visivel * intensidade * 0.78), 2.0)
		var anterior: Vector2 = inicio.direction_to(cantos[(i + 3) % 4])
		var limite := PackedVector2Array([inicio + anterior * braco, inicio, inicio + lado * braco])
		draw_polyline(limite, Color(MAGENTA, intensidade * (0.68 + 0.30 * formacao)), 5.0)
		draw_polyline(limite, Color(ROSA, intensidade * 0.7), 1.0)

	for i in 8:
		var fase: float = fposmod(idade * 1.2 + i * 0.271, 1.0)
		var relativo := Vector2(fposmod(i * 0.37 + 0.13, 1.0), fposmod(i * 0.63 + 0.09, 1.0))
		var ponto: Vector2 = (_limites.position + _limites.size * relativo).round()
		var opacidade: float = pow(sin(fase * PI), 5.0) * intensidade * formacao * 0.24
		var comprimento: float = minf(5 + (i % 4) * 4, _limites.end.x - ponto.x)
		if comprimento > 0.0 and ponto.y < _limites.end.y:
			draw_rect(Rect2(ponto, Vector2(comprimento, minf(2.0, _limites.end.y - ponto.y))), Color(MAGENTA, opacidade))


func _contencao_visivel(chefe: Variant) -> bool:
	# O fator mais forte prevalece e uma interrupcao suspende o movimento.
	return (
		is_instance_valid(chefe) and not chefe.encerrado and not chefe.is_queued_for_deletion()
		and chefe.fonte_contencao_bounds == self and chefe.protecao_fase_restante <= 0.0
		and chefe.interrupcao_restante <= 0.0 and chefe._pode_ser_interrompido()
		and (chefe.lentidao_mutex_restante <= 0.0 or chefe.fator_lentidao_mutex > FATOR_CONTENCAO)
		and fator_contencao(chefe) < 1.0
	)


func _marcar_contencao(chefe: BossBase, idade: float) -> void:
	var centro: Vector2 = to_local(_centro_hitbox(chefe))
	var forma := chefe.get_node_or_null("CollisionShape2D") as CollisionShape2D
	var largura_corpo: float = 32.0
	if forma != null and forma.shape != null:
		largura_corpo = (forma.global_transform * forma.shape.get_rect()).size.x
	var alfa: float = 0.45 + 0.18 * sin(idade * TAU * 0.8)
	for lado in [-1, 1]:
		var inicio: Vector2 = (centro + Vector2(lado * (largura_corpo * 0.5 + 5.0), -6.0)).round()
		for i in 3:
			draw_rect(Rect2(inicio + Vector2(lado * i * 2.0, i * 5.0), Vector2(3, 2)), Color(MAGENTA, alfa * (1.0 - i * 0.17)))


func _desenhar_falha(falha: Falha) -> void:
	var alfa: float = falha.restante / DURACAO_FALHA
	var ponto: Vector2 = falha.borda
	var pulso := Color(MAGENTA, alfa) if falha.causou_dano else Color(ROSA, alfa * 0.38)
	var tangente: Vector2 = Vector2.DOWN if minf(absf(ponto.x - _limites.position.x), absf(ponto.x - _limites.end.x)) < 0.5 else Vector2.RIGHT
	var extensao: float = lerpf(10.0, 23.0, 1.0 - alfa) if falha.causou_dano else 7.0
	draw_line(ponto - tangente * extensao, ponto + tangente * extensao, pulso, 4.0 if falha.causou_dano else 2.0)
	if not falha.causou_dano:
		return
	draw_line(ponto - tangente * 9.0, ponto + tangente * 9.0, Color(ROSA, alfa), 2.0)
	var corpo := falha.corpo.get_ref() as Node2D
	var centro: Vector2 = to_local(_centro_hitbox(corpo)) if is_instance_valid(corpo) else falha.ponto_alvo
	var rumo: Vector2 = ponto.direction_to(falha.ponto_alvo)
	for i in 8:
		var deslocamento: Vector2 = rumo * (4.0 + (1.0 - alfa) * (12.0 + i * 2.0)) + tangente * (i % 4 * 6.0 - 9.0)
		draw_rect(Rect2((ponto + deslocamento).round(), Vector2(2 + i % 3, 2)), pulso)
	for i in 4:
		var glitch := Vector2((i * 7) % 27 - 13, i * 6 - 9)
		draw_rect(Rect2((centro + glitch).round(), Vector2(8 - i, 2)), Color(MAGENTA, alfa * 0.72))
	var rotulo: Vector2 = (centro + Vector2(12, -26 - 7 * (1.0 - alfa))).round()
	_desenhar_oob(rotulo, alfa)


func _desenhar_oob(origem: Vector2, alfa: float) -> void:
	var placa := Rect2(origem - Vector2(3, 3), Vector2(27, 13))
	draw_rect(placa, Color("#321023", alfa * 0.9))
	draw_rect(placa, Color(MAGENTA, alfa), false, 1.0)
	draw_line(origem + Vector2(0, 10), origem + Vector2(-4, 13), Color(MAGENTA, alfa), 1.0)
	for i in GLIFOS_OOB.size():
		for pixel in 15:
			if GLIFOS_OOB[i][pixel] == "1":
				var ponto := origem + Vector2(i * 5 + pixel % 3, floori(pixel / 3.0))
				draw_rect(Rect2(ponto, Vector2.ONE), Color(ROSA, alfa))
