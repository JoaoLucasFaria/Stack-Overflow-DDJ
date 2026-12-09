extends SceneTree

## Godot 4.4.1: --headless --path . --script res://scripts/testes/teste_grapple_final.gd
const TESTE = preload("res://cenas/testes/teste_altar_final.tscn")
const DT := 1.0 / 60.0

var _falhas := 0
var _arena: Node2D
var _jogador: Jogador
var _gancho: Node2D


func _initialize() -> void:
	_executar.call_deferred()


func _checar(condicao: bool, mensagem: String) -> void:
	if not condicao:
		_falhas += 1
		printerr("FALHA: ", mensagem)


func _executar() -> void:
	_arena = TESTE.instantiate()
	root.add_child(_arena)
	current_scene = _arena
	_jogador = _arena.jogador
	_gancho = _arena.sala.get_node("GrappleFinal")
	_jogador.set_physics_process(false)
	_gancho.set_physics_process(false)
	await physics_frame
	await physics_frame

	var g := _jogador.get_gravity().y
	print("gravidade=", g, " salto=", _jogador.JUMP_VELOCITY, " wall=", _jogador.impulso_wall_jump_y)
	_jogador.global_position = Vector2(545, 401)
	_checar(not _gancho.tentar_disparar(), "gancho bloqueado")
	_arena._configurar(5)
	_checar(is_equal_approx(_jogador.patches.multiplicador_velocidade(), 1.48), "patches e bônus máximos")
	_jogador.global_position = Vector2(125, 550)
	_checar(not _gancho.tentar_disparar(), "fora de alcance")

	# Varreduras com o corpo real, superiores às velocidades possíveis.
	# A união de comporta, teto, patamar e parede impede tanto arcos de
	# salto quanto o acúmulo de altura por wall jumps.
	for x in range(700, 1086, 7):
		_jogador.global_position = Vector2(x, 263)
		var choque := _jogador.move_and_collide(Vector2(0, -150))
		_checar(choque != null and _jogador.global_position.y >= 261.0, "patamar sólido em x=%d" % x)
	for y in range(66, 167, 4):
		_jogador.global_position = Vector2(600, y)
		var choque := _jogador.move_and_collide(Vector2(170, 0))
		_checar(choque != null and _jogador.global_position.x <= 635.0, "comporta sólida em y=%d" % y)
	_jogador.global_position = Vector2(640, 248)
	_checar(_jogador.move_and_collide(Vector2(160, -160)) != null, "canto abaixo da comporta")
	_jogador.global_position = Vector2(1084, 265)
	_checar(_jogador.move_and_collide(Vector2(60, -180)) != null, "wall jump no canto direito")
	_checar(not _arena.sala.grapple_realizado and not _arena.sala.final_ativado, "saltar não libera a saída")

	await _simular_movimentos()

	for modo in ["pausa", "obstáculo", "interrupção na comporta", "sucesso"]:
		var posicao := Vector2(545, 401)
		_jogador.global_position = posicao
		_checar(_gancho.tentar_disparar(), "preflight válido: " + modo)
		_checar(_jogador.global_position == posicao and not _arena.sala.grapple_realizado, "disparo sem teleporte ou autorização")
		_jogador.vida_atual = 9
		_checar(not _jogador.iniciar_recovery_flask(), "flask bloqueado")
		if modo == "pausa":
			paused = true
			_checar(not _jogador.grapple_em_curso and not _arena.sala.grapple_realizado, "pausa cancela")
			paused = false
			continue
		var obstaculo: StaticBody2D
		if modo == "obstáculo":
			obstaculo = StaticBody2D.new()
			var forma := RectangleShape2D.new()
			forma.size = Vector2(80, 15)
			var col := CollisionShape2D.new()
			col.shape = forma
			obstaculo.add_child(col)
			obstaculo.position = Vector2(580, 285)
			_arena.add_child(obstaculo)
			await physics_frame
			await physics_frame
		var avancos := 0
		var poses := {}
		for i in range(100):
			var anterior := _jogador.global_position
			_gancho._physics_process(DT)
			var deslocamento := anterior.distance_to(_jogador.global_position)
			if deslocamento > 0.1:
				avancos += 1
			poses["%s:%d" % [_jogador.visual.animation, _jogador.visual.frame]] = true
			if modo == "interrupção na comporta" and _jogador.global_position.x > 666:
				_gancho.cancelar()
				break
			if not _jogador.grapple_em_curso:
				break
		if modo != "sucesso":
			_checar(not _jogador.grapple_em_curso and not _arena.sala.grapple_realizado, modo + " cancela a autorização")
			_checar(_gancho.barreira.collision_layer == 1 and _jogador.get_collision_exceptions().is_empty(), modo + " restaura a comporta")
			if is_instance_valid(obstaculo):
				obstaculo.queue_free()
				await physics_frame
				await physics_frame
			continue
		_checar(avancos >= 20 and poses.size() >= 15, "tração em passos físicos e poses progressivas")
		_checar(_arena.sala.grapple_realizado and not _jogador.grapple_em_curso, "travessia confirmada e controle restaurado")
		_checar(_jogador.global_position.distance_to(Vector2(743, 166)) < 2.0, "chegada na plataforma")
		_checar(not _arena.sala.final_ativado, "chegar não ativa altar à distância")
		await physics_frame
		_checar(_gancho.barreira.collision_layer == 0, "comporta liberada após chegada")
		_jogador.move_and_collide(Vector2(280, 0))
		_arena.sala._physics_process(DT)
		_checar(_arena.sala.final_ativado, "aproximação local conclui altar")
	print("Grapple final: %d falha(s)." % _falhas)
	quit(0 if _falhas == 0 else 1)


func _simular_movimentos() -> void:
	var casos := [
		["pulo simples", 0, Vector2(517, 401), [5], []],
		["pulo duplo", 1, Vector2(517, 401), [5, 37], []],
		["pulo duplo e dash", 2, Vector2(517, 401), [5, 37], [64]],
		["dash e pulo duplo", 2, Vector2(480, 557), [24, 53], [5]],
		["dash no ápice", 2, Vector2(517, 401), [5], [37]],
		["wall jumps", 1, Vector2(1084, 555), [5, 22, 40, 60], []],
		["wall jump, pulo duplo e dash com patches e bônus", 5, Vector2(1084, 555), [5, 23, 44, 65], [49]],
		["borda do patamar com patches e bônus", 5, Vector2(550, 401), [5, 35, 55], [41]],
	]
	for caso in casos:
		_arena._configurar(maxi(1, caso[1]))
		_jogador.pulo_duplo_liberado = caso[1] > 0
		_jogador.preparar_para_nova_sala()
		_jogador.global_position = caso[2]
		_jogador.dash_component.tempo_cooldown_atual = 0.0
		_jogador.dash_component.ja_usou_dash_no_ar = false
		var pulos := 0
		var dashes := 0
		for i in range(100):
			await physics_frame
			if i >= 5:
				Input.action_press("ui_right")
			if i in caso[3]:
				Input.action_press("ui_accept")
			elif (i + 1) in caso[3] or (i - 24) in caso[3]:
				Input.action_release("ui_accept")
			if i in caso[4]:
				Input.action_press("dash")
			elif (i - 1) in caso[4]:
				Input.action_release("dash")
			var subida_anterior := _jogador.velocity.y
			var dash_anterior := _jogador.dash_component.esta_dashing
			_jogador._physics_process(DT)
			if _jogador.velocity.y < -200.0 and _jogador.velocity.y < subida_anterior - 200.0:
				pulos += 1
			if _jogador.dash_component.esta_dashing and not dash_anterior:
				dashes += 1
			var p := _jogador.global_position
			_checar(p.x < 695.0 or p.y > 166.0, "região final inacessível: " + caso[0])
		Input.action_release("ui_right")
		Input.action_release("ui_accept")
		Input.action_release("dash")
		print(caso[0], ": ", pulos, " impulsos detectados, ", dashes, " dashes")
	_arena._configurar(5)
	_jogador.preparar_para_nova_sala()
