extends Node2D

## fork(): um processo falso atrai perseguidores comuns, sem causar dano.
@export var custo_overflow: float = 25.0
@export var recarga_segundos: float = 14.0
@export var acompanha_jogador: bool = false
@export var duracao: float = 5.0
@export var alcance_aggro: float = 350.0
@export_range(1, 20, 1) var vida_maxima: int = 4

const FRAGMENTOS = preload("res://scripts/equipamentos/fragmentos_equipamento.gd")
const ALVOS = preload("res://scripts/inimigos/alvos_hostis.gd")
const MATERIALIZACAO: float = 0.18
var vida_atual: int
var _tempo_visual: float = 0.0
var _flash: float = 0.0
var _controle: EquipamentosAtivos

@onready var _visual: Sprite2D = $Visual


func ativar(alvo: Jogador, controle: EquipamentosAtivos) -> bool:
	_controle = controle
	alvo.tree_exiting.connect(queue_free)
	vida_atual = vida_maxima
	global_position = alvo.global_position + Vector2(20, 20)
	add_to_group("iscas_fork")
	var area := Area2D.new()
	area.collision_layer = ALVOS.CAMADA_ISCA
	area.collision_mask = 0
	area.monitoring = false
	var forma := CollisionShape2D.new()
	var retangulo := RectangleShape2D.new()
	retangulo.size = Vector2(24, 32)
	forma.shape = retangulo
	area.add_child(forma)
	add_child(area)
	controle.aviso.emit("fork(): isca criada.")
	var particulas = FRAGMENTOS.new()
	particulas.cor = Color("#fd55d0")
	particulas.duracao = MATERIALIZACAO
	particulas.raio = 24.0
	particulas.reunindo = true
	add_child(particulas)
	return true


func _physics_process(delta: float) -> void:
	duracao -= delta
	if duracao <= 0.0:
		_desmaterializar()


func receber_impacto(dano: int) -> void:
	if dano <= 0 or not ALVOS.isca_ativa(self):
		return
	vida_atual = maxi(0, vida_atual - dano)
	if vida_atual == 0:
		_desmaterializar()
		return
	_flash = 0.14
	_fragmentar_dano.call_deferred()


func _fragmentar_dano() -> void:
	if not ALVOS.isca_ativa(self):
		return
	var particulas = FRAGMENTOS.new()
	particulas.cor = Color("#ff65dd")
	particulas.duracao = 0.14
	particulas.raio = 15.0
	add_child(particulas)


func _process(delta: float) -> void:
	_tempo_visual += delta
	_flash = maxf(0.0, _flash - delta)
	_visual.frame = floori(_tempo_visual * 8.0) % _visual.hframes
	var formacao: float = smoothstep(0.0, MATERIALIZACAO, _tempo_visual)
	var instavel: float = 0.12 * sin(_tempo_visual * TAU * 11.0) if vida_atual == 1 else 0.0
	var brilho: float = _flash * 4.0
	_visual.self_modulate = Color(1.0 + brilho, 1.0, 1.0 + brilho, formacao * (0.84 + instavel + 0.09 * sin(_tempo_visual * TAU * 1.6)))
	queue_redraw()


func _draw() -> void:
	if not ALVOS.isca_ativa(self):
		return
	var inicio: float = -vida_maxima * 3.0
	draw_rect(Rect2(inicio - 2, -25, vida_maxima * 6 + 3, 6), Color("#231329"))
	for i in vida_maxima:
		var cor := Color("#ff55cd") if i < vida_atual else Color("#563550")
		draw_rect(Rect2(inicio + i * 6, -24, 5, 4), cor)


func _desmaterializar() -> void:
	if is_queued_for_deletion():
		return
	remove_from_group("iscas_fork")
	_dissipar_visual.call_deferred()
	queue_free()


func _dissipar_visual() -> void:
	if not is_inside_tree() or get_parent().is_queued_for_deletion():
		return
	var efeito = FRAGMENTOS.new()
	efeito.cor = Color("#fb4ed0")
	efeito.duracao = 0.22
	efeito.raio = 23.0
	get_parent().add_child(efeito)
	efeito.global_position = global_position
	_visual.reparent(efeito)
	if is_instance_valid(_controle):
		_controle.efeitos_de_sala.append(efeito)
