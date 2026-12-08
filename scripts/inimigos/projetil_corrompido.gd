extends Area2D

const ALVOS = preload("res://scripts/inimigos/alvos_hostis.gd")
@export var velocidade: float = 300.0
@export var duracao: float = 7.0
var direcao: Vector2 = Vector2.LEFT
var dano: int = 1


func configurar(nova_direcao: Vector2, novo_dano: int) -> void:
	direcao = nova_direcao.normalized() if not nova_direcao.is_zero_approx() else Vector2.LEFT
	dano = novo_dano
	queue_redraw()


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1 | ALVOS.CAMADA_ISCA
	body_entered.connect(_ao_tocar_corpo)
	area_entered.connect(_ao_tocar_isca)


func _physics_process(delta: float) -> void:
	var destino: Vector2 = global_position + direcao * velocidade * delta
	var raio := PhysicsRayQueryParameters2D.create(global_position, destino, 1)
	var batida: Dictionary = get_world_2d().direct_space_state.intersect_ray(raio)
	if not batida.is_empty():
		_ao_tocar_corpo(batida["collider"])
		return
	global_position = destino
	duracao -= delta
	if duracao <= 0.0:
		queue_free()


func _ao_tocar_corpo(corpo: Node2D) -> void:
	if is_queued_for_deletion():
		return
	queue_free()
	if corpo.has_method("receber_dano"):
		corpo.call("receber_dano", dano)


func _ao_tocar_isca(area: Area2D) -> void:
	var isca := area.get_parent() as Node2D
	if is_queued_for_deletion() or not ALVOS.isca_ativa(isca):
		return
	if not ALVOS.caminho_livre(self, global_position, isca.global_position, []):
		return
	queue_free()
	ALVOS.ferir(isca, dano, global_position)


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, direcao.angle())
	draw_colored_polygon(
		PackedVector2Array([Vector2(-9, -5), Vector2(3, -5), Vector2(8, 0), Vector2(3, 5), Vector2(-9, 5)]),
		Color("#a32b52")
	)
	draw_rect(Rect2(-8, -3, 10, 6), Color("#ff4864"))
	draw_line(Vector2(-8, 0), Vector2(5, 0), Color("#ffe6be"), 2.0)
	draw_rect(Rect2(-16, -2, 6, 1), Color("#f84b5d"))
	draw_rect(Rect2(-13, 3, 4, 1), Color("#852040"))
