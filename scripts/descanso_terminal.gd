extends Area2D

## BREAKPOINT: G recupera HP; H abre viagem para terminais conhecidos.
signal descansou
signal teleporte_solicitado
const Visual = preload("res://scripts/salas/visual_especial.gd")
var _sprite: Sprite2D
var _pulso: Tween
var jogador_proximo: bool = false


func _ready() -> void:
	add_to_group("terminais_breakpoint")
	collision_layer = 0
	collision_mask = 1
	body_entered.connect(_ao_entrar)
	body_exited.connect(_ao_sair)
	$Mensagem.visible = false
	_sprite = Visual.dispositivo(self, Visual.Terminais[0], Vector2(-34, -84))


func ambientar_terminal(setor: int, com_monitor: bool = false) -> void:
	_sprite.texture = Visual.Terminais[setor - 1]
	if com_monitor:
		$Mensagem.text = "Terminal de manutenção"


func pulsar_recuperacao() -> void:
	if _pulso != null:
		_pulso.kill()
	_sprite.modulate = Color(0.62, 1.38, 1.12)
	_pulso = create_tween()
	_pulso.tween_property(_sprite, "modulate", Color.WHITE, 0.52)


func _process(_delta: float) -> void:
	if not jogador_proximo:
		return
	if Input.is_action_just_pressed("descansar"):
		descansou.emit()
	elif Input.is_action_just_pressed("teleportar_breakpoint"):
		teleporte_solicitado.emit()


func _ao_entrar(corpo: Node2D) -> void:
	if corpo.is_in_group("jogador"):
		jogador_proximo = true
		$Mensagem.visible = true


func _ao_sair(corpo: Node2D) -> void:
	if corpo.is_in_group("jogador"):
		jogador_proximo = false
		$Mensagem.visible = false
