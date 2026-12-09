extends Node2D

## Exclusao mutua: prende IA comum por 1,2s; chefes apenas desaceleram.
@export var custo_overflow: float = 30.0
@export var recarga_segundos: float = 16.0
@export var acompanha_jogador: bool = false
@export var raio: float = 265.0
@export var duracao_inimigos: float = 1.2
@export var duracao_lentidao_boss: float = 1.2
const TEMPO_PULSO: float = 0.24
const CIANO: Color = Color("#39f3ff")
const MAGENTA: Color = Color("#ff386b")

var _tempo: float = 0.0
var _inimigos: Array[InimigoBase] = []
var _chefes: Array[BossBase] = []


func ativar(alvo: Jogador, controle: EquipamentosAtivos) -> bool:
	global_position = alvo.global_position + Vector2(20, 20)
	var afetados: int = 0
	for nodo in get_tree().get_nodes_in_group("inimigos"):
		var inimigo: InimigoBase = nodo as InimigoBase
		if inimigo != null and global_position.distance_to(inimigo.global_position) <= raio:
			if inimigo.interromper_ataques(duracao_inimigos):
				afetados += 1
				_inimigos.append(inimigo)
	for nodo in get_tree().get_nodes_in_group("chefes"):
		var chefe: BossBase = nodo as BossBase
		if chefe != null and global_position.distance_to(chefe.global_position) <= raio:
			chefe.aplicar_lentidao_mutex(duracao_lentidao_boss)
			afetados += 1
			if chefe.lentidao_mutex_restante > 0.0 and not chefe.encerrado:
				_chefes.append(chefe)
	controle.aviso.emit("mutex.lock(): %d alvos controlados." % afetados)
	queue_redraw()
	return true


func _physics_process(delta: float) -> void:
	_tempo += delta
	if _tempo >= TEMPO_PULSO and _tempo >= maxf(duracao_inimigos, duracao_lentidao_boss):
		queue_free()


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if _tempo < TEMPO_PULSO:
		_desenhar_pulso()
	if _tempo < duracao_inimigos:
		for inimigo in _inimigos:
			if is_instance_valid(inimigo) and not inimigo.encerrado and inimigo.interrupcao_restante > 0.0:
				_desenhar_marcadores(inimigo, false)
	if _tempo < duracao_lentidao_boss:
		for chefe in _chefes:
			if is_instance_valid(chefe) and not chefe.encerrado and chefe.lentidao_mutex_restante > 0.0:
				_desenhar_marcadores(chefe, true)


func _desenhar_pulso() -> void:
	var progresso: float = _tempo / TEMPO_PULSO
	var frente: float = lerpf(24.0, raio, ease(minf(progresso / 0.82, 1.0), 0.55))
	var alfa: float = 1.0 - smoothstep(0.62, 1.0, progresso)
	for i in 16:
		var inicio: float = i * TAU / 16.0 + progresso * 0.22
		var cor: Color = CIANO if i % 2 == 0 else MAGENTA
		draw_arc(Vector2.ZERO, frente, inicio, inicio + 0.17 + (i % 3) * 0.04, 8, Color(cor, alfa), 3.0)
		draw_arc(Vector2.ZERO, frente - 8.0, inicio + 0.09, inicio + 0.19, 4, Color(cor, alfa * 0.45), 2.0)
		var pixel: Vector2 = Vector2.from_angle(inicio + 0.30) * (frente - i % 4 * 3.0)
		draw_rect(Rect2(pixel.round(), Vector2(3, 2)), Color(cor, alfa * 0.85))


func _desenhar_marcadores(alvo: Node2D, chefe: bool) -> void:
	var colisao := alvo.get_node_or_null("CollisionShape2D") as CollisionShape2D
	var caixa: Rect2 = Rect2(to_local(alvo.global_position) - Vector2(16, 16), Vector2(32, 32))
	if colisao != null and colisao.shape != null:
		caixa = (global_transform.affine_inverse() * colisao.global_transform) * colisao.shape.get_rect()
	caixa = caixa.grow(6.0)
	var canto: float = clampf(roundf(minf(caixa.size.x, caixa.size.y) * 0.25), 5.0, 18.0)
	var alfa: float = 0.84 + 0.16 * sin(_tempo * TAU * (1.4 if chefe else 3.0))
	for i in 4:
		var lado := Vector2(1 if i % 2 == 0 else -1, 1 if i < 2 else -1)
		var ponto: Vector2 = (caixa.get_center() - caixa.size * 0.5 * lado).round()
		var cor: Color = CIANO if chefe and i % 2 == 0 else MAGENTA
		var linha := PackedVector2Array([ponto + Vector2(lado.x * canto, 0), ponto, ponto + Vector2(0, lado.y * canto)])
		draw_polyline(linha, Color("#28132d"), 4.0)
		draw_polyline(linha, Color(cor, alfa), 2.0)
	var simbolo: Vector2 = Vector2(caixa.get_center().x, caixa.position.y - 9.0).round()
	if chefe:
		draw_circle(simbolo, 6.0, Color("#28132d"))
		draw_arc(simbolo, 5.0, 0, TAU, 16, Color(CIANO, alfa), 2.0)
		draw_polyline(PackedVector2Array([simbolo - Vector2(0, 3), simbolo, simbolo + Vector2(3, 1)]), MAGENTA, 2.0)
	else:
		draw_rect(Rect2(simbolo - Vector2(7, 6), Vector2(14, 12)), Color("#28132d"))
		draw_rect(Rect2(simbolo - Vector2(5, 4), Vector2(3, 8)), Color(MAGENTA, alfa))
		draw_rect(Rect2(simbolo + Vector2(2, -4), Vector2(3, 8)), Color(MAGENTA, alfa))
