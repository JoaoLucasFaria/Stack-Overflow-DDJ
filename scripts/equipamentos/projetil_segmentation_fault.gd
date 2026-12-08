extends Area2D

## Tiro independente; segue apenas a direcao horizontal do ultimo movimento.
@export var custo_overflow: float = 15.0
@export var recarga_segundos: float = 2.0
@export var acompanha_jogador: bool = false
@export var velocidade: float = 620.0
@export_range(1, 15, 1) var dano: int = 2
@export var distancia_maxima: float = 1150.0

var jogador: Jogador
var direcao: int = 1
var distancia: float = 0.0
var _controle: EquipamentosAtivos
var _tempo_visual: float = 0.0
const FRAGMENTOS = preload("res://scripts/equipamentos/fragmentos_equipamento.gd")

@onready var _visual: Sprite2D = $Visual


func ativar(alvo: Jogador, controle: EquipamentosAtivos) -> bool:
    jogador = alvo
    _controle = controle
    direcao = -1 if alvo.direcao_olhar < 0 else 1
    global_position = alvo.global_position + Vector2(20.0 + direcao * 39.0, 20.0)
    rotation = 0.0
    _visual.flip_h = direcao < 0
    _visual.position.x = -12.0 * direcao
    return true


func _physics_process(delta: float) -> void:
    if not is_instance_valid(jogador):
        queue_free()
        return
    var origem: Vector2 = global_position
    var destino: Vector2 = origem + Vector2(float(direcao) * velocidade * delta, 0.0)
    # Raycast evita atravessar inimigos finos por causa da velocidade alta.
    var consulta: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(origem, destino, 3)
    consulta.exclude = [jogador.get_rid()]
    var colisao: Dictionary = get_world_2d().direct_space_state.intersect_ray(consulta)
    if not colisao.is_empty():
        _dissipar(colisao["position"], 15.0)
        var alvo: Object = colisao.get("collider")
        if alvo != null and alvo.has_method("receber_dano"):
            alvo.call("receber_dano", dano)
        queue_free()
        return
    global_position = destino
    distancia += velocidade * delta
    if distancia >= distancia_maxima:
        _dissipar(global_position, 9.0)
        queue_free()


func _process(delta: float) -> void:
    _tempo_visual += delta
    _visual.frame = floori(_tempo_visual * 20.0) % _visual.hframes


func _dissipar(ponto: Vector2, raio_visual: float) -> void:
    var efeito = FRAGMENTOS.new()
    efeito.cor = Color("#ff426a")
    efeito.duracao = 0.14
    efeito.raio = raio_visual
    get_parent().add_child(efeito)
    efeito.global_position = ponto
    if is_instance_valid(_controle):
        _controle.efeitos_de_sala.append(efeito)
