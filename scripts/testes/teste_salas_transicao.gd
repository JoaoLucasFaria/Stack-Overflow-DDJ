extends Node2D

enum Modulo { PULO_DUPLO, DASH, ALTAR }
const CENAS := [
	preload("res://cenas/salas/sala_pulo_duplo.tscn"),
	preload("res://cenas/salas/sala_17.tscn"),
	preload("res://cenas/salas/sala_altar_final.tscn"),
]
const TIPOS := ["bloqueio_pulo", "bloqueio_dash", "final"]
const PLAYER = preload("res://cenas/player.tscn")

@export var modulo := Modulo.PULO_DUPLO
var jogador: Jogador
var sala: SalaMatriz
var _info: Label
var _concluido := false


func _ready() -> void:
	jogador = PLAYER.instantiate()
	add_child(jogador)
	sala = CENAS[modulo].instantiate()
	var conexoes := {Vector2i.LEFT: Vector2i.LEFT}
	if modulo != Modulo.ALTAR:
		conexoes[Vector2i.RIGHT] = Vector2i.RIGHT
	sala.configurar(Vector2i.ZERO, {"tipo": TIPOS[modulo], "conexoes": conexoes}, jogador, {})
	add_child(sala)
	jogador.global_position = sala.spawn_para_entrada(Vector2i.RIGHT)
	sala.altar_ativado.connect(func() -> void:
		_concluido = true
		_atualizar_texto()
	)
	var camera := Camera2D.new()
	camera.position = Vector2(576, 324)
	add_child(camera)
	camera.make_current()
	var hud := CanvasLayer.new()
	add_child(hud)
	_info = Label.new()
	_info.position = Vector2(190, 12)
	_info.add_theme_color_override("font_outline_color", Color("#080e1a"))
	_info.add_theme_constant_override("outline_size", 5)
	hud.add_child(_info)
	_configurar(1)


func _physics_process(_delta: float) -> void:
	if Input.is_action_just_pressed("reiniciar_partida"):
		get_tree().reload_current_scene()
		return
	var direcao := sala.direcao_de_passagem_confirmada(jogador)
	if direcao != Vector2i.ZERO:
		jogador.preparar_para_nova_sala()
		jogador.global_position = sala.spawn_para_entrada(-direcao)


func _unhandled_key_input(evento: InputEvent) -> void:
	if not evento.pressed or evento.echo:
		return
	match evento.physical_keycode:
		KEY_1: _configurar(1)
		KEY_2: _configurar(2)
		KEY_3: _configurar(3)
		KEY_4: _configurar(4)
		KEY_5: _configurar(5)


func _configurar(modo: int) -> void:
	if jogador.grapple_em_curso or _concluido:
		return
	var limite := 5 if modulo == Modulo.ALTAR else 2
	if modo > limite:
		return
	jogador.pulo_duplo_liberado = modulo != Modulo.PULO_DUPLO or modo == 2
	jogador.dash_component.dash_desbloqueado = modulo != Modulo.PULO_DUPLO and modo >= 2
	jogador.grapple_liberado = modulo == Modulo.ALTAR and modo >= 3
	for id in [&"branch_prediction", &"memory_cache"]:
		while modo >= 4 and jogador.patches.nivel(id) < 5:
			if not jogador.patches.instalar_patch(id):
				break
		if modo < 4:
			jogador.patches.niveis.erase(id)
	jogador.patches.tempo_memory_cache = 3600.0 if modo == 5 else 0.0
	_atualizar_texto()


func _atualizar_texto() -> void:
	var estado := "Pulo duplo %s | Dash %s | Grapple %s" % [
		"SIM" if jogador.pulo_duplo_liberado else "NÃO",
		"SIM" if jogador.dash_component.dash_desbloqueado else "NÃO",
		"SIM" if jogador.grapple_liberado else "NÃO",
	]
	var ajuda := "1/2 alternar habilidade • R reiniciar"
	if modulo == Modulo.ALTAR:
		ajuda = "1/2/3 habilidades • 4 patches Lv. 5 • 5 bônus ativo • G gancho • R reiniciar"
	if _concluido:
		ajuda = "EXECUTION COMPLETE • R reiniciar"
	_info.text = estado + "\n" + ajuda
