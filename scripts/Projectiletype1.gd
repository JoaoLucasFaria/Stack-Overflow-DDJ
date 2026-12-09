extends CharacterBody2D

@export var speed: float = 300.0
@export var dano: int = 2
@export_range(0.1, 30.0, 0.1) var tempo_de_vida: float = 6.0

var direction: Vector2 = Vector2.RIGHT
var tempo_restante: float = 0.0


func _ready() -> void:
	tempo_restante = tempo_de_vida


func set_direction(new_direction: Vector2) -> void:
	if not new_direction.is_zero_approx():
		direction = new_direction.normalized()
	$Sprite2D.rotation = direction.angle()


func _physics_process(delta: float) -> void:
	var deslocamento := direction * speed * minf(delta, tempo_restante)
	var impacto := move_and_collide(deslocamento, false, 0.08, true)
	if impacto != null:
		var alvo := impacto.get_collider()
		if alvo != null and alvo.has_method("receber_dano"):
			alvo.call("receber_dano", dano)
		queue_free()
		return

	tempo_restante -= delta
	if tempo_restante <= 0.0:
		queue_free()
