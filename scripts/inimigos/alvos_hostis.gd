extends RefCounted

# Camada 20: somente os ataques hostis consultam a Area2D da isca.
const CAMADA_ISCA: int = 1 << 19
const TOLERANCIA: float = 10.0


static func isca_ativa(alvo: Variant) -> bool:
	return is_instance_valid(alvo) and not alvo.is_queued_for_deletion() and alvo.is_in_group("iscas_fork")


static func escolher(origem: Node2D, jogador: Variant, anterior: Variant, pode_alcancar: Callable = Callable()) -> Node2D:
	if not is_instance_valid(jogador) or jogador.vida_atual <= 0:
		return null
	if _disponivel(origem, anterior, TOLERANCIA, pode_alcancar):
		return anterior
	var melhor: Node2D = jogador
	var distancia: float = INF
	for no in origem.get_tree().get_nodes_in_group("iscas_fork"):
		if not _disponivel(origem, no, 0.0, pode_alcancar):
			continue
		var atual: float = origem.global_position.distance_squared_to(no.global_position)
		if atual < distancia:
			distancia = atual
			melhor = no
	return melhor


static func _disponivel(origem: Node2D, isca: Variant, tolerancia: float, filtro: Callable) -> bool:
	return isca_ativa(isca) and origem.global_position.distance_to(isca.global_position) <= float(isca.get("alcance_aggro")) + tolerancia and (not filtro.is_valid() or filtro.call(isca))


static func centro(alvo: Node2D) -> Vector2:
	return alvo.global_position + (Vector2(20, 20) if alvo is Jogador else Vector2.ZERO)


static func ferir(alvo: Node2D, dano: int, origem: Vector2) -> void:
	if alvo is Jogador:
		alvo.receber_dano(dano, origem)
	elif isca_ativa(alvo):
		alvo.call("receber_impacto", dano)


static func caminho_livre(origem: Node2D, inicio: Vector2, fim: Vector2, excluir: Array[RID]) -> bool:
	if inicio.is_equal_approx(fim):
		return true
	var raio := PhysicsRayQueryParameters2D.create(inicio, fim, 1, excluir)
	return origem.get_world_2d().direct_space_state.intersect_ray(raio).is_empty()
