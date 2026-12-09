extends StaticBody2D

const CENA_PROJETIL: PackedScene = preload("res://cenas/TrapProjectileType1.tscn")
enum Quadro { OCIOSO, CARGA, DISPARO }

@export var projectile_direction: Vector2 = Vector2.RIGHT
@export_range(0.1, 30.0, 0.1) var shoot_interval: float = 2.0
@export_range(0.0, 30.0, 0.05) var atraso_primeiro_disparo: float = 0.0

@onready var spawn_point: Marker2D = $Marker2D
@onready var timer: Timer = $Timer
@onready var visual: Sprite2D = $Visual

var _flash_restante: float = 0.0
var _deslocamento_boca: Vector2


func _ready() -> void:
	_deslocamento_boca = spawn_point.position - visual.position
	_orientar_emissor()
	timer.stop()
	timer.one_shot = true
	timer.timeout.connect(_atirar)
	timer.start(shoot_interval + atraso_primeiro_disparo)


func _orientar_emissor() -> Vector2:
	var direcao := projectile_direction.normalized()
	if direcao.is_zero_approx():
		direcao = Vector2.RIGHT
	# Converte a mira global para a orientação local, inclusive em cenas espelhadas.
	var local := global_transform.affine_inverse().basis_xform(direcao)
	visual.rotation = local.angle()
	spawn_point.position = visual.position + _deslocamento_boca.rotated(visual.rotation)
	return direcao


func _process(delta: float) -> void:
	_flash_restante = maxf(0.0, _flash_restante - delta)
	var aviso := minf(0.35, shoot_interval * 0.36)
	if _flash_restante > 0.0:
		visual.frame = Quadro.DISPARO
	elif timer.time_left <= aviso:
		visual.frame = Quadro.CARGA
	else:
		visual.frame = Quadro.OCIOSO


func _atirar() -> void:
	timer.start(shoot_interval)
	var direcao := _orientar_emissor()
	var projetil := CENA_PROJETIL.instantiate() as CharacterBody2D
	# Projéteis pertencem à sala e saem junto com ela na transição.
	get_parent().add_child(projetil)
	projetil.global_position = spawn_point.global_position
	projetil.add_collision_exception_with(self)
	projetil.set_direction(direcao)
	_flash_restante = minf(0.10, shoot_interval * 0.30)
	visual.frame = Quadro.DISPARO
