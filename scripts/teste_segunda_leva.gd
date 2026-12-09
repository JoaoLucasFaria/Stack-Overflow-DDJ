extends Node2D

const CENA_JOGADOR: PackedScene = preload("res://cenas/player.tscn")
const CENAS: Array[PackedScene] = [
	preload("res://cenas/inimigos/inimigo_segmentation_fault.tscn"),
	preload("res://cenas/inimigos/inimigo_race_condition.tscn"),
	preload("res://cenas/inimigos/inimigo_fork_bomb.tscn"),
]
const POSICOES: Array[Vector2] = [Vector2(265, 531), Vector2(620, 584), Vector2(900, 455)]

var _inimigos: Array[InimigoBase] = []
var _selecionado: int = 0
var _status: Label


func _ready() -> void:
	var jogador: Jogador = CENA_JOGADOR.instantiate()
	jogador.position = Vector2(430, 545)
	add_child(jogador)
	jogador.vida_maxima = 50
	jogador.vida_atual = 50
	jogador.desbloquear_pulo_duplo()
	jogador.desbloquear_dash()
	for indice in CENAS.size():
		var inimigo: InimigoBase = CENAS[indice].instantiate()
		inimigo.configurar(jogador)
		inimigo.position = POSICOES[indice]
		add_child(inimigo)
		_inimigos.append(inimigo)
	_status = Label.new()
	_status.position = Vector2(26, 24)
	_status.add_theme_font_size_override("font_size", 17)
	add_child(_status)
	_atualizar_status()


func _unhandled_key_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("reiniciar_partida"):
		get_tree().reload_current_scene()
		return
	var tecla := evento as InputEventKey
	if tecla == null or not tecla.pressed or tecla.echo:
		return
	match tecla.physical_keycode:
		KEY_1, KEY_2, KEY_3:
			_selecionado = tecla.physical_keycode - KEY_1
		KEY_I:
			if is_instance_valid(_inimigos[_selecionado]):
				_inimigos[_selecionado].interromper_ataques(1.5)
		KEY_K:
			if is_instance_valid(_inimigos[_selecionado]):
				_inimigos[_selecionado].receber_dano(_inimigos[_selecionado].vida_atual)
		_:
			return
	_atualizar_status()


func _atualizar_status() -> void:
	var escolhido: InimigoBase = _inimigos[_selecionado]
	var nome: String = escolhido.nome_visivel if is_instance_valid(escolhido) else "encerrado"
	_status.text = "1/2/3: selecionar  |  I: interromper  |  K: encerrar  |  R: reiniciar\nSelecionado: %s" % nome
