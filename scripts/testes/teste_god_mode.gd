extends SceneTree

var falhas := 0


func _initialize() -> void:
	_executar.call_deferred()


func _verificar(ok: bool, caso: String) -> void:
	if not ok:
		falhas += 1
		push_error(caso)


func _executar() -> void:
	var campanha = preload("res://cenas/main.tscn").instantiate()
	campanha.semente_fixa = 1
	root.add_child(campanha)
	var j: Jogador = campanha.jogador
	var menu = j.patches.menu
	var camadas := Vector2i(j.collision_layer, j.collision_mask)
	_verificar(not j.god_mode, "Nova run deve iniciar em OFF")
	j.vida_atual = 6
	for ativo in [true, false]:
		menu.abrir()
		menu.botao_god_mode.button_pressed = ativo
		_verificar(j.god_mode == ativo and j.vida_atual == 6, "Alternar sem curar")
		menu.fechar()
		for pos in campanha.mapa.salas:
			if campanha.mapa.obter(pos)["tipo"] == "bloqueio_dash":
				campanha._entrar_sala(pos, Vector2i.RIGHT)
				break
		var sala = campanha.sala_atual
		_verificar(sala.dados.tipo == "bloqueio_dash" and campanha.jogador.god_mode == ativo, "Transicao")
		_verificar(camadas == Vector2i(j.collision_layer, j.collision_mask), "Camadas e mascaras")
		j.global_position.y = sala.global_position.y + 1000
		sala._physics_process(0.016)
		_verificar(j.global_position == sala.ponto_retorno_abismo and j.vida_atual == (6 if ativo else 6 - sala.dano_queda), "Abismo")
		j.vida_atual = 6
		j.tempo_iframes = 0
		var inimigo := InimigoBase.new()
		inimigo._ao_encostar_no_jogador(j)
		inimigo.free()
		_verificar(j.tempo_knockback > 0 and j.vida_atual == (6 if ativo else 5), "Contato e recuo")
		j.tempo_iframes = 0
		var boss = preload("res://scripts/bosses/woodbreaker.gd").new()
		boss.jogador = j
		boss._causar_dano_em_area(Rect2(j.global_position, Vector2(60, 60)), 2)
		boss.free()
		_verificar(j.vida_atual == (6 if ativo else 3), "Ataque do Woodbreaker")
		j.tempo_iframes = 0
		var tiro = preload("res://cenas/bosses/projetil_boss_1.tscn").instantiate()
		root.add_child(tiro)
		tiro._ao_tocar_corpo(j)
		_verificar(tiro.is_queued_for_deletion() and j.vida_atual == (6 if ativo else 2), "Projetil")
		j.vida_atual = 6
		j.zerar_overflow()
		j.adicionar_overflow(j.overflow_maximo)
		_verificar(j.esta_travado_por_overflow() and j.overflow_atual == j.overflow_maximo, "Travamento")
		_verificar(j.vida_atual == (6 if ativo else 6 - j.dano_ao_estourar_overflow), "HP no overflow")
		j.tempo_travamento_overflow_restante = 0
		j.zerar_overflow()
		j.vida_atual = 6
		if ativo:
			_testar_protecoes(j)
	campanha.free()
	for ativo in [true, false]:
		var alvo: Jogador = preload("res://cenas/player.tscn").instantiate()
		root.add_child(alvo)
		alvo.set_physics_process(false)
		alvo.god_mode = ativo
		var espinhos := preload("res://cenas/salas/componentes/espinhos.gd").new()
		root.add_child(espinhos)
		await physics_frame
		await physics_frame
		await physics_frame
		_verificar(espinhos.overlaps_body(alvo) and alvo.tempo_knockback > 0, "Contato fisico com espinhos")
		_verificar(alvo.vida_atual == alvo.vida_maxima - (0 if ativo else 1), "HP nos espinhos")
		espinhos.free()
		alvo.free()
	print("God Mode: %d falha(s)." % falhas)
	quit(1 if falhas else 0)


func _testar_protecoes(j: Jogador) -> void:
	var equipamentos = j.get_node("EquipamentosAtivos")
	var escudo = preload("res://cenas/equipamentos/escudo_memory_leak.tscn").instantiate()
	j.add_child(escudo)
	escudo.ativar(j, equipamentos)
	j.tempo_iframes = 0
	j.receber_dano(20)
	_verificar(equipamentos.escudo_ativo == escudo, "Preservar Memory Leak")
	equipamentos.escudo_ativo = null
	escudo.free()
	j.patches.instalar_patch(&"try_catch")
	j.utilitarios.coletar(InventarioUtilitarios.REVIVE)
	j.tempo_iframes = 0
	j.receber_dano(20)
	_verificar(j.patches.nivel(&"try_catch") > 0 and j.patches.tempo_try_catch == 0, "Preservar try_catch")
	_verificar(j.vida_atual == 6 and j.utilitarios.quantidade(InventarioUtilitarios.REVIVE) == 1, "Preservar revive")
	j.patches.tempo_try_catch = 10
