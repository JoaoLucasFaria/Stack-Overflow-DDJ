extends InimigoBase

## Bomba de processos: fixa no teto/plataforma, ate tres filhos vivos.
const CENA_FILHO: PackedScene = preload("res://cenas/inimigos/child_process.tscn")
const FOLGA_TETO: float = 6.0
const FOLGA_LATERAL: float = 2.0

@export_category("Colmeia de processos")
@export_range(1, 6, 1) var maximo_filhos: int = 3
@export_range(0.1, 5.0, 0.05) var atraso_primeiro_spawn: float = 0.8
@export_range(1.5, 12.0, 0.25) var intervalo_spawn: float = 2.5
@export_range(80.0, 1000.0, 10.0) var alcance_ativacao: float = 630.0
@export_range(90.0, 520.0, 10.0) var alcance_fixacao: float = 425.0
var filhos: Array[InimigoBase] = []
var relogio: float = 0.0
var _tempo_spawn_visual: float = 0.0
var _pulso_visual: float = 0.0
var preso: bool = false


func _ready() -> void:
	fixo_no_cenario = true
	relogio = atraso_primeiro_spawn
	super._ready()
	var sprite: VisualInimigo = $Visual
	sprite.draw.connect(_desenhar_terminais.bind(sprite))
	call_deferred("_ancorar")


func _ancorar() -> void:
	# O Main atribui a posicao do marcador apos add_child, por isso o defer.
	if not is_inside_tree() or encerrado:
		return
	var colisao: CollisionShape2D = $CollisionShape2D
	var forma_relativa: Transform2D = colisao.global_transform
	forma_relativa.origin -= global_position
	var limites: Rect2 = forma_relativa * colisao.shape.get_rect()
	var afastamento: float = FOLGA_TETO - limites.position.y
	var teste := PhysicsShapeQueryParameters2D.new()
	teste.shape = colisao.shape
	teste.collision_mask = collision_mask
	teste.exclude = [get_rid()]
	var espaco: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	var melhor: Vector2 = Vector2.ZERO
	var melhor_distancia: float = INF
	for deslocamento in [0.0, -90.0, 90.0, -175.0, 175.0, -265.0, 265.0]:
		var origem_raio: Vector2 = global_position + Vector2(deslocamento, -8.0)
		var fim: Vector2 = origem_raio + Vector2(0, -alcance_fixacao)
		var consulta: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(origem_raio, fim, 1)
		consulta.exclude = [get_rid()]
		var hit: Dictionary = espaco.intersect_ray(consulta)
		if hit.is_empty():
			continue
		var normal: Vector2 = hit.get("normal", Vector2.ZERO)
		if normal.y < 0.6:
			continue
		var ponto: Vector2 = hit.get("position", origem_raio)
		var candidato: Vector2 = ponto + Vector2(0, afastamento)
		teste.transform = forma_relativa.translated(candidato)
		if not espaco.intersect_shape(teste, 1).is_empty():
			continue
		var distancia: float = global_position.distance_to(candidato)
		if distancia < melhor_distancia:
			melhor_distancia = distancia
			melhor = candidato
	if melhor_distancia == INF:
		# Raycasts ascendentes podem ignorar plataformas one-way. Inspeciona
		# retangulos manuais de StaticBody2D, inclusive plataformas atravessaveis.
		var cenario: Node = get_parent().get_parent() if get_parent().get_parent() != null else get_parent()
		for col in cenario.find_children("*", "CollisionShape2D", true, false):
			var forma: CollisionShape2D = col as CollisionShape2D
			var suporte: StaticBody2D = forma.get_parent() as StaticBody2D
			if forma.disabled or suporte == null or (suporte.collision_layer & collision_mask) == 0:
				continue
			var retangulo: RectangleShape2D = forma.shape as RectangleShape2D
			if retangulo == null:
				continue
			var plataforma: Rect2 = forma.global_transform * retangulo.get_rect()
			var baixo: float = plataforma.end.y
			if baixo >= global_position.y - 25.0 or global_position.y - baixo > alcance_fixacao:
				continue
			var esquerda: float = plataforma.position.x - limites.position.x + FOLGA_LATERAL
			var direita: float = plataforma.end.x - limites.end.x - FOLGA_LATERAL
			if esquerda > direita:
				continue
			var candidato := Vector2(clampf(global_position.x, esquerda, direita), baixo + afastamento)
			teste.transform = forma_relativa.translated(candidato)
			if espaco.intersect_shape(teste, 1).is_empty():
				var distancia: float = global_position.distance_to(candidato)
				if distancia < melhor_distancia:
					melhor_distancia = distancia
					melhor = candidato
	if melhor_distancia < INF:
		global_position = melhor
		preso = true
	else:
		# Nao gera uma colmeia no chao em salas sem teto alcancavel.
		queue_free()


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if encerrado:
		return
	var sprite: VisualInimigo = $Visual
	_tempo_spawn_visual = maxf(0.0, _tempo_spawn_visual - delta)
	_pulso_visual += delta
	if _tempo_spawn_visual > 0.16:
		sprite.posar(3, Color(1.60, 0.94, 1.16) if tempo_flash > 0.0 else Color(1.28, 1.06, 1.16))
	elif tempo_flash > 0.0:
		sprite.posar(4, Color(1.6, 0.94, 1.16))
	elif _tempo_spawn_visual > 0.0:
		sprite.posar(4)
	elif (
		preso and is_instance_valid(jogador) and jogador.vida_atual > 0
		and interrupcao_restante <= 0.0 and filhos.size() < maximo_filhos
		and global_position.distance_to(jogador.global_position) <= alcance_ativacao
		and relogio < 0.70
	):
		sprite.posar(2 if relogio < 0.26 else 1)
	else:
		sprite.posar(0, Color(1.07 + sin(_pulso_visual * 4.0) * 0.13, 1.0, 1.1))


func _desenhar_terminais(sprite: VisualInimigo) -> void:
	for indice in 3:
		var fase: float = fposmod(_pulso_visual * 0.75 + indice * 0.34, 1.0)
		var x: float = -10.0 + indice * 7.0 + floorf(fase * 3.0)
		var y: float = 10.0 + floorf(fase * 13.0)
		var cor := Color("#ffc3d1")
		cor.a = sin(fase * PI) * (0.78 if _tempo_spawn_visual > 0.0 else 0.56)
		sprite.draw_rect(Rect2(x, y, 2, 1), cor)
		sprite.draw_rect(Rect2(x + 2.0, y + 2.0, 2, 1), cor)


func _pensar(delta: float) -> void:
	velocity = Vector2.ZERO
	if not preso or not is_instance_valid(jogador) or jogador.vida_atual <= 0:
		return
	if global_position.distance_to(jogador.global_position) > alcance_ativacao:
		return
	for i in range(filhos.size() - 1, -1, -1):
		if not is_instance_valid(filhos[i]) or filhos[i].is_queued_for_deletion():
			filhos.remove_at(i)
	if filhos.size() >= maximo_filhos:
		return
	relogio -= delta
	if relogio <= 0.0001:
		call_deferred("_criar_filho")
		relogio = intervalo_spawn


func _criar_filho() -> void:
	if encerrado or not is_inside_tree() or filhos.size() >= maximo_filhos:
		return
	var processo: InimigoBase = CENA_FILHO.instantiate() as InimigoBase
	processo.configurar(jogador)
	var pai: Node = get_parent()
	pai.add_child(processo)
	processo.global_position = global_position + Vector2(randf_range(-14.0, 14.0), 35)
	filhos.append(processo)
	_tempo_spawn_visual = 0.40
	var sprite: VisualInimigo = $Visual
	sprite.frame = 3
	sprite.posar(3, Color(1.28, 1.06, 1.16))


func _iniciar_ataque() -> void:
	pass


func _executar_ataque() -> void:
	pass


func _morrer() -> void:
	# Filhos vivos sao destruídos com a colmeia; nao geram drops.
	for filho in filhos:
		if is_instance_valid(filho) and not filho.is_queued_for_deletion():
			var sprite: VisualInimigo = filho.get_node("Visual")
			sprite.fragmentar(sprite.quadro_morte)
			filho.queue_free()
	filhos.clear()
	super._morrer()
