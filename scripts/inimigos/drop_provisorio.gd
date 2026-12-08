extends Area2D

## Cada drop representa um equipamento.
## Coleta manual por F, administrada pelo EquipamentosAtivos (um item por tecla).
signal coletado(item_id: StringName)

const DISTANCIA_BUSCA_PISO: float = 648.0

var item_id: StringName = &"syntax_error"
const NOMES: Dictionary = {
    &"syntax_error": "Syntax Error",
    &"null_pointer": "Null Pointer",
    &"memory_leak": "Memory Leak",
    &"segmentation_fault": "Segmentation Fault",
    &"fork_bomb": "Fork Bomb",
    &"race_condition": "Race Condition",
    &"deadlock": "Deadlock",
    &"out_of_bounds": "Out of Bounds"
}
const CORES: Dictionary = {
    &"syntax_error": Color("f27a63"),
    &"null_pointer": Color("b887ee"),
    &"memory_leak": Color("70d599"),
    &"segmentation_fault": Color("f0c768"),
    &"fork_bomb": Color("bf72fb"),
    &"race_condition": Color("49dcf5"),
    &"deadlock": Color("f79a56"),
    &"out_of_bounds": Color("f34ace")
}


func configurar(id: StringName) -> void:
    item_id = id


func _ready() -> void:
    add_to_group("drops_provisorios")
    collision_layer = 0
    collision_mask = 1
    var textura: Texture2D = IconesEquipamentos.obter(item_id)
    $Visual.visible = textura == null
    $Visual.color = CORES.get(item_id, Color.WHITE)
    $SpriteItem.texture = textura
    if textura != null:
        $SpriteItem.position.y = -3.0
        var flutuacao: Tween = create_tween().set_loops().set_trans(Tween.TRANS_SINE)
        flutuacao.tween_property($SpriteItem, "position:y", -6.0, 0.7)
        flutuacao.tween_property($SpriteItem, "position:y", -3.0, 0.7)
        $Nome.position.y -= 8.0
    $Nome.text = "[F] " + str(NOMES.get(item_id, str(item_id)))


func posicionar_apos_derrota(origem: Vector2, altura_original: float) -> void:
    if item_id != &"out_of_bounds":
        global_position = origem - Vector2(0, altura_original)
        return

    global_position = origem
    var espaco: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
    var excluir: Array[RID] = []
    for no in get_tree().get_nodes_in_group("jogador"):
        if no is Jogador:
            excluir.append(no.get_rid())
    var retangulo := RectangleShape2D.new()
    retangulo.size = $Visual.size
    var teste := PhysicsShapeQueryParameters2D.new()
    teste.shape = retangulo
    teste.collision_mask = 1
    teste.exclude = excluir

    # Prioriza o piso diretamente abaixo do inimigo suspenso.
    for dx: float in [0.0, -20.0, 20.0, -40.0, 40.0]:
        var partida: Vector2 = origem + Vector2(dx, 0)
        teste.transform = Transform2D(0.0, partida)
        if not espaco.intersect_shape(teste, 1).is_empty():
            continue
        var raio := PhysicsRayQueryParameters2D.create(partida, partida + Vector2(0, DISTANCIA_BUSCA_PISO), 1)
        raio.exclude = excluir
        var solo: Dictionary = espaco.intersect_ray(raio)
        if solo.is_empty() or (solo["normal"] as Vector2).y > -0.5:
            continue
        var candidato: Vector2 = solo["position"] - Vector2(0, retangulo.size.y * 0.5 + 2.0)
        teste.transform = Transform2D(0.0, candidato)
        if espaco.intersect_shape(teste, 1).is_empty():
            global_position = candidato
            return


func coletar(jogador: Jogador) -> void:
    if is_queued_for_deletion() or not is_instance_valid(jogador):
        return
    if (jogador.global_position + Vector2(20.0, 20.0)).distance_to(global_position) > 62.0:
        return
    coletado.emit(item_id)
    queue_free()
