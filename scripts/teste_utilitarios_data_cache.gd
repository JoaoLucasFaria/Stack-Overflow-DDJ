extends Node2D

const CENA_JOGADOR: PackedScene = preload("res://cenas/player.tscn")
const CENA_CACHE: PackedScene = preload("res://cenas/salas/componentes/data_cache.tscn")

var jogador: Jogador
var sala: SalaMatriz
var _estado_caches: Dictionary = {}


func _ready() -> void:
	jogador = CENA_JOGADOR.instantiate() as Jogador
	jogador.position = Vector2(120, 540)
	add_child(jogador)
	jogador.vida_atual = maxi(1, floori(jogador.vida_maxima * 0.5))
	jogador.patches.instalar_patch(&"try_catch")
	for id in InventarioUtilitarios.ITENS:
		var chave: String = "data_cache_v16_" + String(id)
		_estado_caches[chave + "_aberto"] = true
		_estado_caches[chave + "_item"] = String(id)
	_criar_sala()


func _unhandled_key_input(evento: InputEvent) -> void:
	var tecla := evento as InputEventKey
	if tecla == null or not tecla.pressed or tecla.echo:
		return
	if tecla.physical_keycode == KEY_R:
		get_tree().reload_current_scene()
	elif tecla.physical_keycode == KEY_T:
		remove_child(sala)
		sala.queue_free()
		_criar_sala()


func _criar_sala() -> void:
	sala = SalaMatriz.new()
	sala.configurar(Vector2i.ZERO, _estado_caches, jogador, {})
	for indice in InventarioUtilitarios.ITENS.size():
		var id: StringName = InventarioUtilitarios.ITENS[indice]
		var cache: Area2D = CENA_CACHE.instantiate() as Area2D
		cache.set("identificador", String(id))
		cache.position = Vector2(185 + 200 * indice, 600)
		sala.add_child(cache)
	add_child(sala)
