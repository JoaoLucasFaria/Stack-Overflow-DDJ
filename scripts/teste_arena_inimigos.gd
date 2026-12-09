extends Node2D

## Cena isolada: abra cenas/testes/arena_inimigos.tscn e use F6.
const CENA_JOGADOR: PackedScene = preload("res://cenas/player.tscn")
const CENA_TERMINAL: PackedScene = preload("res://cenas/descanso/terminal_breakpoint.tscn")
const CENA_DROP: PackedScene = preload("res://cenas/inimigos/drop_provisorio.tscn")
const TIPOS: Array[PackedScene] = [
	preload("res://cenas/inimigos/inimigo_syntax_error.tscn"),
	preload("res://cenas/inimigos/inimigo_null_pointer.tscn"),
	preload("res://cenas/inimigos/inimigo_memory_leak.tscn"),
	preload("res://cenas/inimigos/inimigo_segmentation_fault.tscn")
]
const ULTIMOS: Array[PackedScene] = [
	preload("res://cenas/inimigos/inimigo_deadlock.tscn"),
	preload("res://cenas/inimigos/inimigo_out_of_bounds.tscn"),
]

@export var testar_deadlock_e_out_of_bounds: bool = false
@export var incluir_segmentation_fault: bool = true

var jogador: Jogador
var rotulo: Label


func _ready() -> void:
	jogador = CENA_JOGADOR.instantiate() as Jogador
	add_child(jogador)
	jogador.position = Vector2(75, 540)
	jogador.pulo_duplo_liberado = true
	jogador.desbloquear_dash()
	if testar_deadlock_e_out_of_bounds:
		jogador.vida_maxima = 30
		jogador.vida_atual = 30
	var terminal: Area2D = CENA_TERMINAL.instantiate() as Area2D
	add_child(terminal)
	terminal.position = Vector2(165, 600)
	terminal.connect("descansou", _ao_descansar)
	rotulo = Label.new()
	rotulo.position = Vector2(30, 26)
	rotulo.add_theme_font_size_override("font_size", 18)
	add_child(rotulo)
	_criar_inimigos()


func _unhandled_key_input(evento: InputEvent) -> void:
	if not testar_deadlock_e_out_of_bounds:
		return
	var tecla := evento as InputEventKey
	if tecla == null or not tecla.pressed or tecla.echo or tecla.physical_keycode not in [KEY_1, KEY_2]:
		return
	var item: StringName = &"deadlock" if tecla.physical_keycode == KEY_1 else &"out_of_bounds"
	for inimigo in get_tree().get_nodes_in_group("inimigos"):
		if inimigo.item_id == item:
			inimigo.receber_dano(inimigo.vida_atual)


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("reiniciar_partida"):
		get_tree().reload_current_scene()
		return
	if not is_instance_valid(jogador):
		rotulo.text = "PROCESSO ENCERRADO — pressione R para reiniciar"
		return
	if Input.is_action_just_pressed("overflow_teste"):
		jogador.adicionar_overflow(25.0)
	rotulo.text = "TESTE | J: atacar | F: coletar | Q/E: usar | TAB: escolher na coleta | G: descansar | R: reiniciar\nHP %d/%d | STACK %.0f/%.0f | Drops: 35%% por inimigo (ajuste na cena)" % [jogador.vida_atual, jogador.vida_maxima, jogador.overflow_atual, jogador.overflow_maximo]
	if testar_deadlock_e_out_of_bounds:
		rotulo.text += "\n1: morte do Deadlock | 2: morte do Out of Bounds"


func _criar_inimigos() -> void:
	if testar_deadlock_e_out_of_bounds:
		_criar_inimigo(ULTIMOS[0], Vector2(395, 555))
		_criar_inimigo(ULTIMOS[1], Vector2(755, 535))
		return
	var quantidade: int = TIPOS.size() if incluir_segmentation_fault else TIPOS.size() - 1
	for indice in quantidade:
		_criar_inimigo(TIPOS[indice], Vector2(345 + indice * 215, 568))


func _criar_inimigo(cena: PackedScene, ponto: Vector2) -> void:
	var inimigo: InimigoBase = cena.instantiate() as InimigoBase
	inimigo.configurar(jogador)
	add_child(inimigo)
	inimigo.position = ponto
	inimigo.derrotado.connect(_ao_derrotado)



func _ao_derrotado(posicao: Vector2, item_id: StringName, caiu: bool) -> void:
	if not caiu:
		return
	var drop: Area2D = CENA_DROP.instantiate() as Area2D
	drop.call("configurar", item_id)
	add_child(drop)
	drop.call("posicionar_apos_derrota", posicao, 30.0)
	drop.coletado.connect(_ao_coletar_drop)


func _ao_coletar_drop(item_id: StringName) -> void:
	if not is_instance_valid(jogador):
		return
	var controle: EquipamentosAtivos = jogador.get_node("EquipamentosAtivos") as EquipamentosAtivos
	print("[ITEM] ", controle.equipar(item_id))


func _ao_descansar() -> void:
	jogador.descansar()
	for inimigo in get_tree().get_nodes_in_group("inimigos"):
		inimigo.queue_free()
	for drop in get_tree().get_nodes_in_group("drops_provisorios"):
		drop.queue_free()
	call_deferred("_criar_inimigos")
