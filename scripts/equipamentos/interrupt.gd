extends Node2D

## Interrompe ataques em preparacao/execucao por 1s, inclusive chefes.
## NAO provoca dano e NAO cancela transicoes de fase.
@export var custo_overflow: float = 25.0
@export var recarga_segundos: float = 40.0
@export var acompanha_jogador: bool = false
@export var raio: float = 460.0
@export var duracao_interrupcao: float = 1.0
const TEMPO_PULSO: float = 0.30
const AMBAR: Color = Color("#ffad35")
const CLARAO: Color = Color("#fff0a7")

var _tempo: float = 0.0
var _ativado: bool = false
var _alvos: Array[Node2D] = []


func ativar(alvo: Jogador, controle: EquipamentosAtivos) -> bool:
	global_position = alvo.global_position + Vector2(20, 20)
	var chefe_em_transicao: bool = false
	for nodo in get_tree().get_nodes_in_group("chefes"):
		var chefe: BossBase = nodo as BossBase
		if chefe != null and not chefe.encerrado and global_position.distance_to(chefe.global_position) <= raio:
			if chefe.interromper_ataques(duracao_interrupcao):
				_alvos.append(chefe)
			else:
				chefe_em_transicao = true
	for nodo in get_tree().get_nodes_in_group("inimigos"):
		var inimigo: InimigoBase = nodo as InimigoBase
		if inimigo != null and global_position.distance_to(inimigo.global_position) <= raio:
			if inimigo.interromper_ataques(duracao_interrupcao):
				_alvos.append(inimigo)
	if _alvos.is_empty():
		controle.aviso.emit("interrupt(): boss protegido por fase ou nenhum ataque ao alcance." if chefe_em_transicao else "interrupt(): nenhum alvo ao alcance.")
		return false
	_ativado = true
	controle.aviso.emit("interrupt(): %d alvos interrompidos por 1 segundo." % _alvos.size())
	queue_redraw()
	return true


func _physics_process(delta: float) -> void:
	_tempo += delta
	for i in range(_alvos.size() - 1, -1, -1):
		if not _continua_interrompido(_alvos[i]):
			_alvos.remove_at(i)
	if _tempo >= TEMPO_PULSO and (_tempo >= duracao_interrupcao or _alvos.is_empty()):
		queue_free()
	queue_redraw()


func _continua_interrompido(alvo: Variant) -> bool:
	return is_instance_valid(alvo) and not alvo.is_queued_for_deletion() and not alvo.encerrado and alvo.interrupcao_restante > 0.0


func _draw() -> void:
	if not _ativado:
		return
	if _tempo < TEMPO_PULSO:
		_desenhar_pulso()
	if _tempo < duracao_interrupcao:
		for alvo in _alvos:
			if _continua_interrompido(alvo):
				_marcar(alvo)


func _desenhar_pulso() -> void:
	var fase: float = _tempo / TEMPO_PULSO
	var frente: float = lerpf(20.0, raio, ease(minf(fase / 0.76, 1.0), 0.48))
	var alfa: float = 1.0 - smoothstep(0.55, 1.0, fase)
	for i in 12:
		var angulo: float = i * TAU / 12.0 - fase * 0.18
		var arco: float = 0.19 if i % 3 == 0 else 0.41
		draw_arc(Vector2.ZERO, frente, angulo, angulo + arco, 20, Color(AMBAR, alfa * 0.8), 5.0)
		draw_arc(Vector2.ZERO, frente * 0.77, angulo + 0.20, angulo + 0.43, 14, Color("#b5521c", alfa * 0.75), 3.0)
		var pixel: Vector2 = (Vector2.from_angle(angulo + 0.46) * (frente - 8.0)).round()
		draw_rect(Rect2(pixel, Vector2(4 + i % 4, 3)), Color(CLARAO, alfa))
	_desenhar_x(Vector2.ZERO, 18.0 - fase * 5.0, alfa)


func _marcar(alvo: Node2D) -> void:
	var forma := alvo.get_node_or_null("CollisionShape2D") as CollisionShape2D
	var caixa := Rect2(to_local(alvo.global_position) - Vector2(16, 16), Vector2(32, 32))
	if forma != null and forma.shape != null:
		caixa = (global_transform.affine_inverse() * forma.global_transform) * forma.shape.get_rect()
	# Fora dos cantos e acima dos simbolos do mutex, que ficam junto a hitbox.
	caixa = caixa.grow(13.0)
	var alcance: float = clampf(roundf(minf(caixa.size.x, caixa.size.y) * 0.22), 7.0, 19.0)
	var impacto: float = 1.0 - smoothstep(0.0, 0.18, _tempo)
	var cor: Color = AMBAR.lerp(CLARAO, impacto)
	for i in 4:
		var lado := Vector2(1 if i % 2 == 0 else -1, 1 if i < 2 else -1)
		var ponto: Vector2 = (caixa.get_center() - caixa.size * 0.5 * lado).round()
		var linha := PackedVector2Array([ponto + Vector2(lado.x * alcance, 0), ponto, ponto + Vector2(0, lado.y * alcance)])
		draw_polyline(linha, Color("#422426"), 5.0)
		draw_polyline(linha, cor, 3.0)
		if impacto > 0.0:
			draw_rect(Rect2(ponto - lado * (3.0 + _tempo * 35.0), Vector2(3, 2)), Color(CLARAO, impacto))
	var altura: float = caixa.position.y - 19.0
	var rotulo := alvo.get_node_or_null("Rotulo") as Label
	if rotulo != null and rotulo.is_visible_in_tree():
		altura = minf(altura, to_local(rotulo.global_position).y - 9.0)
	_desenhar_x(Vector2(caixa.get_center().x, altura).round(), 5.0, 1.0)


func _desenhar_x(centro: Vector2, lado: float, alfa: float) -> void:
	for sentido in [-1, 1]:
		var desvio := Vector2(lado, lado * sentido)
		draw_line(centro - desvio, centro + desvio, Color(AMBAR, alfa * 0.65), 7.0 if lado > 6.0 else 5.0)
		draw_line(centro - desvio, centro + desvio, Color(CLARAO, alfa), 3.0 if lado > 6.0 else 2.0)
