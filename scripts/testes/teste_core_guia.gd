extends SceneTree

var falhas := 0


func _initialize() -> void:
	_executar.call_deferred()


func _verificar(ok: bool, mensagem: String) -> void:
	if not ok:
		falhas += 1
		push_error(mensagem)


func _tecla(codigo: Key) -> void:
	var tecla := InputEventKey.new()
	tecla.keycode = codigo
	tecla.physical_keycode = codigo
	tecla.pressed = true
	root.push_input(tecla)
	tecla.pressed = false
	root.push_input(tecla)


func _executar() -> void:
	var campanha = preload("res://cenas/main.tscn").instantiate()
	campanha.semente_fixa = 1
	root.add_child(campanha)
	var inicio: Vector2i = campanha.coordenada_atual
	var posicao := inicio
	for pos in campanha.mapa.salas:
		if campanha.mapa.obter(pos).modelo.ends_with("/sala_19.tscn"):
			posicao = pos
			break
	if posicao == inicio:
		push_error("Sala 19 ausente")
		quit(1)
		return
	campanha._entrar_sala(posicao, Vector2i.ZERO)
	var j: Jogador = campanha.jogador
	var conteudo: Node = campanha.sala_atual.get_node("Conteudo")
	var core = conteudo.get_node("NucleoCache")
	var barreira = conteudo.get_node("BarreiraCache")
	var ataque = j.get_node("AtaqueBasico")
	j.set_physics_process(false)
	j.global_position = core.get_node("Visual").global_position - Vector2(95, 20)
	j.direcao_olhar = 1
	await physics_frame
	await physics_frame
	for n in 4:
		if n > 0:
			ataque._atacar()
			await process_frame
		var texto := "CORE LIBERADO" if n == 3 else "CORE %d/3 [J]" % n
		_verificar(core.get_node("Mensagem").text == texto and core.golpes_restantes == 3 - n, texto)
		_verificar(barreira.visible == (n < 3) and barreira.get_node("CollisionShape2D").disabled == (n == 3), "Barreira após %d golpes" % n)
		_verificar(core.rompido == (n == 3) and (core.collision_layer == 0) == core.rompido, "Colisão do Core")
		await create_timer(0.45).timeout
	campanha._entrar_sala(inicio, Vector2i.ZERO)
	campanha._entrar_sala(posicao, Vector2i.ZERO)
	conteudo = campanha.sala_atual.get_node("Conteudo")
	_verificar(conteudo.get_node("NucleoCache").rompido, "Core persistente")
	await process_frame
	_verificar(not conteudo.get_node("BarreiraCache").visible, "Barreira persistente")
	var bau = conteudo.get_node("DataCache")
	j.global_position = bau.global_position - Vector2(20, 32)
	await create_timer(0.12).timeout
	_verificar(bau.overlaps_body(j), "Alcance do Data Cache")
	await process_frame
	Input.action_press("coletar_item")
	await process_frame
	Input.action_release("coletar_item")
	await process_frame
	_verificar(bau._aberto, "Abrir Data Cache com F")
	j.set_physics_process(true)
	var menu = j.patches.menu
	_tecla(KEY_ESCAPE)
	_verificar(menu.visible and paused, "Abrir BUILD")
	menu.botao_guia.pressed.emit()
	var guia = menu.guia
	_verificar(guia.is_visible_in_tree() and not menu.pagina_build.visible and paused, "Abrir guia")
	var origem := j.global_position
	for aba in 3:
		guia._abas.current_tab = aba
		await process_frame
	_verificar(guia._abas.get_tab_count() == 3, "Três seções")
	for tecla in [KEY_J, KEY_Q, KEY_E, KEY_C, KEY_F, KEY_M, KEY_I, KEY_R]:
		_tecla(tecla)
		await process_frame
	_verificar(paused and j.global_position == origem and ataque.recarga == 0 and not bau._coletado, "Ações bloqueadas durante a pausa")
	_tecla(KEY_ESCAPE)
	_verificar(paused and menu.pagina_build.is_visible_in_tree() and not guia.visible, "ESC volta ao BUILD")
	menu.botao_guia.pressed.emit()
	guia.find_children("*", "Button", true, false)[0].pressed.emit()
	_verificar(paused and menu.pagina_build.is_visible_in_tree(), "Voltar mantém a pausa")
	_tecla(KEY_ESCAPE)
	_verificar(not paused and not menu.visible, "Fechar BUILD")
	campanha.free()
	print("Core e Como Jogar: %d falha(s)." % falhas)
	quit(1 if falhas else 0)
