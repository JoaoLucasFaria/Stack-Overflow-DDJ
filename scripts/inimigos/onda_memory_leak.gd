extends Area2D

## Onda bilateral do Memory Leak. Cresce de uma onda pequena ate o
## retangulo de 34 x 54 da onda do Woodbreaker, com alcance proporcional.
const CAMADA_CENARIO_E_JOGADOR: int = 1
const FOLGA_PISO: float = 1.0
const DURACAO_DISSIPACAO: float = 0.16
const ALVOS = preload("res://scripts/inimigos/alvos_hostis.gd")

var iscas_atingidas: Dictionary = {}

var _forma_obstaculos := RectangleShape2D.new()
var _forma_percurso := RectangleShape2D.new()
var _tempo_dissipacao: float = 0.0

var direcao: int = 1
var velocidade: float = 285.0
var dano: int = 1
var tamanho: Vector2 = Vector2(20.0, 18.0)
var distancia_maxima: float = 165.0
var distancia_percorrida: float = 0.0


func configurar(nova_direcao: int, nova_velocidade: float, novo_dano: int, novo_tamanho: Vector2, novo_alcance: float) -> void:
	direcao = 1 if nova_direcao >= 0 else -1
	velocidade = nova_velocidade
	dano = novo_dano
	tamanho = novo_tamanho
	distancia_maxima = novo_alcance


func _ready() -> void:
	collision_layer = 0
	collision_mask = CAMADA_CENARIO_E_JOGADOR
	monitoring = false

	var forma := RectangleShape2D.new()
	forma.size = tamanho
	var colisao := CollisionShape2D.new()
	colisao.shape = forma
	add_child(colisao)
	_forma_obstaculos.size = Vector2(tamanho.x, tamanho.y - FOLGA_PISO)


func _physics_process(delta: float) -> void:
	if _tempo_dissipacao > 0.0:
		_tempo_dissipacao -= delta
		if _tempo_dissipacao <= 0.0:
			queue_free()
		queue_redraw()
		return

	var movimento := Vector2(direcao * velocidade * delta, 0.0)
	var espaco: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	var fracao_livre: float = _fracao_livre(espaco, movimento)
	var avanco: Vector2 = movimento * fracao_livre
	var alvo: Node2D = _alvo_no_percurso(espaco, avanco) if fracao_livre > 0.0 else null

	global_position += avanco
	distancia_percorrida += absf(avanco.x)
	queue_redraw()
	if is_instance_valid(alvo):
		if ALVOS.isca_ativa(alvo):
			iscas_atingidas[alvo.get_instance_id()] = true
		ALVOS.ferir(alvo, dano, global_position)
		queue_free()
	elif fracao_livre < 1.0:
		_tempo_dissipacao = DURACAO_DISSIPACAO
	elif distancia_percorrida >= distancia_maxima or global_position.x < -40.0 or global_position.x > 1192.0:
		queue_free()


func _fracao_livre(espaco: PhysicsDirectSpaceState2D, movimento: Vector2) -> float:
	# Retira apenas uma faixa da base da consulta. A area de dano fica inteira.
	var consulta := PhysicsShapeQueryParameters2D.new()
	consulta.shape = _forma_obstaculos
	consulta.transform = Transform2D(0.0, global_position - Vector2(0.0, FOLGA_PISO * 0.5))
	consulta.collision_mask = CAMADA_CENARIO_E_JOGADOR
	var excluir: Array[RID] = []
	for no in get_tree().get_nodes_in_group("jogador"):
		if no is Jogador:
			excluir.append(no.get_rid())
	consulta.exclude = excluir

	# cast_motion ignora formas que ja se sobrepoem, inclusive na origem do disparo.
	if not espaco.intersect_shape(consulta, 1).is_empty():
		return 0.0
	consulta.motion = movimento
	return espaco.cast_motion(consulta)[0]


func _alvo_no_percurso(espaco: PhysicsDirectSpaceState2D, avanco: Vector2) -> Node2D:
	# A uniao do retangulo ao longo de um movimento horizontal e outro retangulo.
	_forma_percurso.size = tamanho + Vector2(absf(avanco.x), 0.0)
	var consulta := PhysicsShapeQueryParameters2D.new()
	consulta.shape = _forma_percurso
	consulta.transform = Transform2D(0.0, global_position + avanco * 0.5)
	consulta.collision_mask = CAMADA_CENARIO_E_JOGADOR | ALVOS.CAMADA_ISCA
	consulta.collide_with_areas = true
	var alvo: Node2D
	var menor_distancia: float = INF
	for contato in espaco.intersect_shape(consulta):
		var candidato := contato.collider as Node2D
		if candidato is Area2D:
			candidato = candidato.get_parent() as Node2D
		if not candidato is Jogador and (not ALVOS.isca_ativa(candidato) or iscas_atingidas.has(candidato.get_instance_id())):
			continue
		var distancia: float = global_position.distance_squared_to(ALVOS.centro(candidato))
		if distancia < menor_distancia:
			menor_distancia = distancia
			alvo = candidato
	return alvo


func _draw() -> void:
	var chao: float = floorf(tamanho.y * 0.5)
	var frente: float = floorf(tamanho.x * 0.5)
	var largura: float = floorf(tamanho.x)
	var bloco: int = clampi(roundi(largura * 0.22), 4, 8)
	var rastro: int = bloco * 2
	var fase: float = floorf(distancia_percorrida * 0.25)
	var limite_esquerdo: float = frente - largura - rastro
	if _tempo_dissipacao > 0.0:
		_desenhar_dissipacao(frente, chao)
		return

	# Faixas no piso e blocos que sobem na frente e se quebram na cauda.
	_desenhar_retangulo(frente - largura - rastro, chao - 2.0, largura + rastro, 2.0, Color("#12635d"))
	_desenhar_retangulo(frente - largura, chao - 3.0, largura, 2.0, Color("#24dfbc"))
	# Um leito de tiles sobrepostos da volume a onda mesmo na escala inicial.
	var tiles: int = ceili((largura + rastro) / bloco)
	for indice in tiles:
		var x: float = frente - (indice + 1) * bloco
		var ruido: int = posmod(indice + int(fase), 3)
		var altura: float = maxi(2, bloco - floori(indice * 0.6) + ruido)
		var y: float = chao - altura
		_desenhar_retangulo(x, y, bloco - 1, altura, Color("#1caf91"))
		_desenhar_retangulo(x, y, bloco - 1, 1.0, Color("#68ffdb"))
		if altura >= 4.0:
			_desenhar_retangulo(x + 1.0, y + 2.0, bloco - 3, altura - 3.0, Color("#175c60"))
		# Pixels de dados circulam no interior dos tiles.
		var bit_x: float = x + 1.0 + posmod(int(fase) + indice * 3, bloco - 3)
		_desenhar_retangulo(bit_x, y + 1.0, 1.0, 1.0, Color("#a5ffe1"))
	for indice in 14:
		var passo: float = fposmod(fase + indice * 11, 64.0) / 64.0
		var lado_bloco: int = maxi(3, bloco - indice % 3)
		var x: float = frente - lado_bloco - floorf(passo * (largura + rastro - lado_bloco))
		var altura: float = floorf(4.0 * passo * (1.0 - passo) * bloco * (1 + indice % 3))
		var y: float = maxf(chao - floorf(tamanho.y), chao - lado_bloco - altura)
		var opacidade: float = 1.0 - passo * 0.62
		_desenhar_retangulo(x, y, lado_bloco, lado_bloco, Color(0.06, 0.38, 0.37, opacidade))
		_desenhar_retangulo(x + 1.0, y + 1.0, lado_bloco - 1, 1.0, Color(0.38, 1.0, 0.81, opacidade))
		_desenhar_retangulo(x + lado_bloco - 2, y + 2.0, 1.0, lado_bloco - 2, Color(0.07, 0.65, 0.60, opacidade))
		if lado_bloco >= 5:
			_desenhar_retangulo(x + 1.0, y + 3.0, 2.0, 1.0, Color(0.59, 1.0, 0.94, opacidade))

	# Os fragmentos acima da massa sinalizam a altura de contato da onda maior.
	for indice in 4:
		var passo: float = fposmod(fase + indice * 13, 52.0) / 52.0
		var x: float = frente - 2.0 - floorf(largura * passo)
		var y: float = chao - 2.0 - floorf(sin(passo * PI) * (tamanho.y - 2.0))
		_desenhar_retangulo(x, y, 2.0, 2.0, Color(0.35, 1.0, 0.85, 0.7 * (1.0 - passo)))

	# Lascas minusculas se desprendem e apagam dentro da cauda existente.
	for indice in 9:
		var passo: float = fposmod(fase + indice * 9, 32.0) / 32.0
		var x: float = maxf(limite_esquerdo, frente - 2.0 - floorf((largura + rastro - 2.0) * passo))
		var y: float = chao - 2.0 - floorf(sin(passo * PI) * (3.0 + indice % 5))
		var alfa: float = (1.0 - passo) * (1.0 - passo)
		_desenhar_retangulo(x, y, 1.0 + indice % 2, 1.0 + indice % 2, Color(0.36, 1.0, 0.70, alfa))


func _desenhar_dissipacao(frente: float, chao: float) -> void:
	var vida: float = clampf(_tempo_dissipacao / DURACAO_DISSIPACAO, 0.0, 1.0)
	var progresso: float = 1.0 - vida
	for indice in 14:
		var lado: int = 1 + indice % 3
		var x: float = frente - lado - floorf(indice % 5 + progresso * (5.0 + indice))
		var altura: float = minf(tamanho.y - lado, 2.0 + indice % 7 + progresso * (4.0 + indice % 8))
		var y: float = chao - lado - floorf(altura)
		_desenhar_retangulo(x, y, lado, lado, Color(0.30, 1.0, 0.77, vida * vida))


func _desenhar_retangulo(x: float, y: float, largura: float, altura: float, cor: Color) -> void:
	var esquerda: float = x if direcao > 0 else -x - largura
	draw_rect(Rect2(esquerda, y, largura, altura), cor)
