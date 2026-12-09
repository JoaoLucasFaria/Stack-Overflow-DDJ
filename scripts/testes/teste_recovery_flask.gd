extends SceneTree

## godot --headless --path . --script res://scripts/testes/teste_recovery_flask.gd
const CAMPANHA: PackedScene = preload("res://cenas/main.tscn")
const JOGADOR: PackedScene = preload("res://cenas/player.tscn")

var falhas: int = 0


func _initialize() -> void:
	call_deferred("_verificar")


func _esperar(condicao: bool, mensagem: String) -> void:
	if not condicao:
		falhas += 1
		push_error(mensagem)


func _verificar() -> void:
	var campanha = CAMPANHA.instantiate()
	campanha.semente_fixa = 1
	root.add_child(campanha)
	var jogador: Jogador = campanha.jogador

	_esperar(jogador.cargas_recovery_flask == 2, "Nova run deve ter duas cargas.")
	_esperar(not jogador.iniciar_recovery_flask(), "HP cheio deve impedir o uso.")
	for caso in [[10, 1, 5], [12, 1, 6], [15, 1, 7], [10, 9, 10]]:
		_verificar_cura(campanha, jogador, caso)

	jogador.vida_atual = 5
	_esperar(jogador.iniciar_recovery_flask(), "Deve aceitar a ultima carga.")
	jogador._avancar_recovery_flask(0.85)
	_esperar(jogador.cargas_recovery_flask == 0, "A ultima carga deve ser consumida.")
	jogador.vida_atual = 5
	_esperar(not jogador.iniciar_recovery_flask(), "Zero cargas deve impedir o uso.")

	campanha._ao_descansar()
	_esperar(jogador.cargas_recovery_flask == 2 and jogador.vida_atual == 10, "Descansar deve restaurar HP e cargas.")
	jogador.vida_atual = 6
	_esperar(jogador.iniciar_recovery_flask(), "Deve iniciar enquanto ferido.")
	jogador.tempo_iframes = 0.2
	jogador.receber_dano(1)
	_esperar(jogador.usando_recovery_flask(), "Dano bloqueado por i-frames deve preservar o uso.")
	jogador.tempo_iframes = 0.0
	jogador.receber_dano(1)
	_esperar(not jogador.usando_recovery_flask() and jogador.cargas_recovery_flask == 2, "Dano efetivo deve cancelar sem gastar.")

	jogador.tempo_knockback = 0.0
	_esperar(jogador.iniciar_recovery_flask(), "Deve iniciar apos o knockback.")
	paused = true
	_esperar(not jogador.usando_recovery_flask() and not jogador.iniciar_recovery_flask(), "Pausa deve cancelar e impedir novos usos.")
	paused = false

	_esperar(jogador.iniciar_recovery_flask(), "Deve iniciar depois de fechar o menu.")
	jogador.adicionar_overflow(100.0)
	_esperar(not jogador.usando_recovery_flask() and jogador.cargas_recovery_flask == 2, "Dano direto de OVERFLOW deve cancelar.")
	_esperar(jogador.iniciar_recovery_flask(), "STACK cheio deve permitir uso.")
	jogador._avancar_recovery_flask(0.85)
	_esperar(jogador.cargas_recovery_flask == 1 and jogador.overflow_atual == 100.0, "Flask deve curar sem alterar STACK.")

	_esperar(jogador.iniciar_recovery_flask(), "Deve iniciar antes da transicao.")
	var vizinha: Vector2i = campanha.mapa.vizinho(Vector2i.ZERO, Vector2i.LEFT)
	campanha._entrar_sala(vizinha, Vector2i.LEFT)
	_esperar(campanha.coordenada_atual == vizinha and vizinha != Vector2i.ZERO, "Deve carregar a sala vizinha.")
	_esperar(not jogador.usando_recovery_flask() and jogador.cargas_recovery_flask == 1, "Trocar de sala cancela sem reabastecer.")
	campanha._realizar_teleporte(Vector2i.ZERO)
	_esperar(campanha.coordenada_atual == Vector2i.ZERO and jogador.cargas_recovery_flask == 1, "Teleporte ao terminal preserva as cargas.")

	_verificar_arenas(campanha, jogador)
	campanha.free()
	var novo: Jogador = JOGADOR.instantiate() as Jogador
	root.add_child(novo)
	_esperar(novo.cargas_recovery_flask == 2 and not novo.usando_recovery_flask(), "Uma nova instancia recria o estado inicial.")
	novo.free()
	print("Recovery Flask: %d falha(s)." % falhas)
	quit(0 if falhas == 0 else 1)


func _verificar_cura(campanha, jogador: Jogador, caso: Array) -> void:
	jogador.vida_maxima = caso[0]
	campanha._ao_descansar()
	jogador.vida_atual = caso[1]
	_esperar(jogador.iniciar_recovery_flask(), "Deve iniciar cura com %d HP maximos." % caso[0])
	_esperar(not jogador.iniciar_recovery_flask(), "Usos simultaneos devem ser recusados.")
	jogador._avancar_recovery_flask(0.84)
	_esperar(jogador.cargas_recovery_flask == 2 and jogador.vida_atual == caso[1], "Uso parcial nao deve curar nem gastar carga.")
	jogador._avancar_recovery_flask(0.02)
	_esperar(jogador.vida_atual == caso[2] and jogador.cargas_recovery_flask == 1, "Cura, limite ou consumo incorreto com %d HP maximos." % caso[0])


func _verificar_arenas(campanha, jogador: Jogador) -> void:
	var ataque = jogador.get_node("AtaqueBasico")
	var equipamentos: EquipamentosAtivos = jogador.get_node("EquipamentosAtivos")
	equipamentos.equipar(&"syntax_error")
	for id in range(1, 4):
		var tipo: String = "boss%d" % id
		campanha._ao_descansar()
		for coordenada in campanha.mapa.salas:
			if campanha.mapa.obter(coordenada)["tipo"] == tipo:
				campanha._entrar_sala(coordenada, Vector2i.ZERO)
				break
		_esperar(campanha.sala_atual.dados["tipo"] == tipo, "Deve carregar a arena " + tipo)
		jogador.vida_atual = 5
		jogador.zerar_overflow()
		jogador.tempo_travamento_overflow_restante = 0.0
		_esperar(jogador.iniciar_recovery_flask(), "Flask deve iniciar na arena " + tipo)
		ataque._atacar()
		equipamentos.usar_slot(0)
		_esperar(ataque.recarga == 0.0 and equipamentos.recarga_slot(0) == 0.0, "Básica e equipamento devem permanecer bloqueados.")
		jogador._avancar_recovery_flask(0.85)
		_esperar(jogador.vida_atual == 9 and jogador.cargas_recovery_flask == 1, "Flask deve curar na arena " + tipo)
