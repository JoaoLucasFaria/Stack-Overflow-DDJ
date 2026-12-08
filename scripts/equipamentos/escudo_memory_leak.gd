extends Node2D

## Escudo de uma unica instancia de dano. Nao tem duracao maxima.
@export var custo_overflow: float = 25.0
@export var recarga_segundos: float = 8.0
@export var acompanha_jogador: bool = true
@export_category("Recuo ao bloquear")
@export_range(40.0, 200.0, 5.0) var alcance_empurrao: float = 130.0
@export_range(100.0, 950.0, 10.0) var forca_empurrao: float = 480.0
@export_range(0.05, 0.7, 0.05) var duracao_empurrao: float = 0.22

var jogador: Jogador
var inventario: EquipamentosAtivos
var _tempo_visual: float = 0.0
var _quebra: float = -1.0

const DURACAO_QUEBRA: float = 0.24
const CENTRO: Vector2 = Vector2(0, -15)

@onready var _visual: Sprite2D = $Visual


func ativar(alvo: Jogador, controle: EquipamentosAtivos) -> bool:
    if is_instance_valid(controle.escudo_ativo):
        controle.aviso.emit("Escudo ja esta ativo.")
        return false
    jogador = alvo
    inventario = controle
    controle.escudo_ativo = self
    position = Vector2(20, 20)
    return true


func absorver_dano(origem_dano: Vector2 = Vector2.ZERO) -> bool:
    if inventario == null or inventario.escudo_ativo != self:
        return false
    # O escudo e consumido mesmo por ataques a distancia. O empurrao so
    # acontece se quem causou o golpe for um inimigo movel ao alcance.
    _repelir_agressor_proximo(origem_dano)
    inventario.escudo_ativo = null
    # A protecao termina agora. O no restante apenas desenha a dissipacao.
    _quebra = 0.0
    var impacto: Transform2D = global_transform
    top_level = true
    global_transform = impacto
    queue_redraw()
    inventario.equipamentos_alterados.emit()
    inventario.aviso.emit("Escudo Memory Leak absorveu um golpe!")
    return true


func _process(delta: float) -> void:
    _tempo_visual += delta
    if _quebra >= 0.0:
        _quebra += delta
        if _quebra >= DURACAO_QUEBRA:
            queue_free()
            return
        var flash: float = clampf(1.0 - _quebra / 0.075, 0.0, 1.0)
        _visual.self_modulate = Color(1.0 + flash, 1.0 + flash, 1.0 + flash, flash)
    else:
        _visual.self_modulate.a = 0.88 + 0.10 * sin(_tempo_visual * TAU * 1.25)
    queue_redraw()


func _draw() -> void:
    if _quebra < 0.0:
        for i in 8:
            var fase: float = fposmod(_tempo_visual * 1.8 + i * 0.31, 1.0)
            var ponto: Vector2 = CENTRO + Vector2.from_angle(i * TAU / 8.0 + 0.28) * (45.0 + fase * 4.0)
            draw_rect(Rect2(ponto.round(), Vector2(2, 2)), Color(0.32, 1.0, 0.83, sin(fase * PI) * 0.68))
        return
    var progresso: float = _quebra / DURACAO_QUEBRA
    for i in 28:
        var direcao: Vector2 = Vector2.from_angle(i * TAU / 28.0)
        var distancia: float = 23.0 + (i % 4) * 7.0 + progresso * (10.0 + (i % 3) * 6.0)
        var ponto: Vector2 = CENTRO + direcao * distancia
        var opacidade: float = pow(1.0 - progresso, 1.6)
        draw_rect(Rect2(ponto.round(), Vector2(2 + i % 3, 2)), Color(0.22, 1.0, 0.81, opacidade))


func _repelir_agressor_proximo(origem_dano: Vector2) -> void:
    if not is_instance_valid(jogador) or origem_dano == Vector2.ZERO:
        return
    var centro_jogador: Vector2 = jogador.global_position + Vector2(20.0, 20.0)
    var agressor: InimigoBase
    var menor_distancia_origem: float = 55.0
    for nodo in get_tree().get_nodes_in_group("inimigos"):
        var inimigo: InimigoBase = nodo as InimigoBase
        if inimigo == null or inimigo.encerrado or inimigo.fixo_no_cenario:
            continue
        # A origem do dano normalmente e a posicao do atacante. Isso evita
        # empurrar outro inimigo quando um projetil distante atinge o escudo.
        var distancia_origem: float = origem_dano.distance_to(inimigo.global_position)
        if distancia_origem > menor_distancia_origem:
            continue
        if centro_jogador.distance_to(inimigo.global_position) > alcance_empurrao:
            continue
        menor_distancia_origem = distancia_origem
        agressor = inimigo
    if is_instance_valid(agressor):
        agressor.aplicar_empurrao(centro_jogador, forca_empurrao, duracao_empurrao)
