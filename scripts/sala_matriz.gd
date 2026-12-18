class_name SalaMatriz
extends Node2D

## Cada cena herdada de sala_base.tscn possui TODA a geometria editável.
## Este script gerencia somente transições físicas, chefes e eventos especiais.
## Os bits do Inspector precisam corresponder exatamente às conexões do mapa:
## esquerda=1, direita=2, cima=4, baixo=8.
signal boss_derrotado(identificador: int)
signal altar_ativado


const CENA_JOGADOR_TESTE: PackedScene = preload("res://cenas/player.tscn") # ajuste se o .tscn do player tiver outro nome na pasta cenas/
const CENAS_INIMIGOS_TESTE: Dictionary = {
	"syntax_error": preload("res://cenas/inimigos/inimigo_syntax_error.tscn"),
	"null_pointer": preload("res://cenas/inimigos/inimigo_null_pointer.tscn"),
	"memory_leak": preload("res://cenas/inimigos/inimigo_memory_leak.tscn"),
	"segmentation_fault": preload("res://cenas/inimigos/inimigo_segmentation_fault.tscn"),
}



const LARGURA: float = 1152.0
const ALTURA: float = 648.0
const PISO_Y: float = 600.0
const VAO_TOPO_X: float = 514.0
const VAO_TOPO_L: float = 124.0
const CENA_BOSS = preload("res://scripts/boss_provisorio.gd")
const CENA_ENCONTRO_BOSS_1 = preload("res://scripts/bosses/encontro_boss_1.gd")
const CENA_ENCONTRO_BOSS_2 = preload("res://scripts/bosses/encontro_boss_2.gd")
const CENA_ENCONTRO_BOSS_3 = preload("res://scripts/bosses/encontro_boss_3.gd")
const CENA_TERMINAL_APOS_BOSS: PackedScene = preload("res://cenas/descanso/terminal_breakpoint.tscn")
const VISUAL_ESPECIAL = preload("res://scripts/salas/visual_especial.gd")
const GRAPPLE_FINAL = preload("res://scripts/salas/grapple_final.gd")
const AMBIENTACAO = preload("res://scripts/salas/visual_setor.gd")

@export_category("Conexoes do modulo")
@export_flags("Esquerda", "Direita", "Cima", "Baixo") var mascara_saidas: int = 0

@export_category("Teste isolado (F6)")
@export_range(1, 3) var setor_teste: int = 1

var coordenada: Vector2i = Vector2i.ZERO
var dados: Dictionary = {}
var jogador: Jogador
var chefes_derrotados: Dictionary = {}
var grapple_realizado: bool = false
var final_ativado: bool = false
var ponto_retorno_abismo: Vector2 = Vector2(100, 540)
## Trava fisica das saidas dos bosses. Nao afeta salas comuns.
var saidas_boss_bloqueadas: bool = false
var portas_boss: Array[StaticBody2D] = []


func configurar(posicao: Vector2i, informacoes: Dictionary, alvo: Jogador, derrotados: Dictionary) -> void:
	coordenada = posicao
	dados = informacoes
	jogador = alvo
	chefes_derrotados = derrotados


func _ambientar(tipo: String, setor: int) -> void:
	if tipo == "normal":
		AMBIENTACAO.aplicar(self, setor)
	else:
		VISUAL_ESPECIAL.aplicar(self, tipo, VISUAL_ESPECIAL.setor_da_sala(tipo, setor), mascara_saidas)


func _ready() -> void:
	# MODO DE TESTE ISOLADO (F6): roda apenas quando você abre a sala sozinha no editor
	if dados.is_empty():
		var especial = MapaMatriz.ESPECIAIS.find_key(scene_file_path)
		var tipo_teste: String = especial if especial != null else "normal"
		var setor := 2 if scene_file_path.ends_with("/sala_22.tscn") else setor_teste
		# Algumas salas ocupam 648 dos 720 pixels da janela de teste.
		var margem := ColorRect.new()
		margem.z_index = -3
		margem.mouse_filter = Control.MOUSE_FILTER_IGNORE
		margem.color = AMBIENTACAO.PALETAS[VISUAL_ESPECIAL.setor_da_sala(tipo_teste, setor) - 1][0]
		margem.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(margem)
		_ambientar(tipo_teste, setor)
		_iniciar_teste_isolado_f6()
		return

	var mascara_necessaria: int = MapaMatriz.mascara_das_conexoes(dados.get("conexoes", {}))
	if mascara_saidas != mascara_necessaria:
		push_error("Modelo de sala com saídas incompatíveis: %s. Tem %d, precisa %d." % [scene_file_path, mascara_saidas, mascara_necessaria])

	var tipo: String = dados.get("tipo", "normal")
	_ambientar(tipo, int(dados.get("setor_visual", 1)))
	if tipo == "final" and is_instance_valid(jogador):
		var gancho := GRAPPLE_FINAL.new()
		gancho.name = "GrappleFinal"
		gancho.jogador = jogador
		gancho.ancora = _marcador("AncoraGrapple")
		gancho.destino = _marcador("DestinoGrapple")
		gancho.passagem = _marcador("PassagemGrapple")
		gancho.barreira = $Contorno/ComportaGrapple
		gancho.travessia_concluida.connect(func() -> void: grapple_realizado = true)
		add_child(gancho)
	if tipo.begins_with("boss"):
		var identificador: int = tipo.substr(4).to_int()
		# A cada visita, um chefe ja derrotado da run mantem seu BREAKPOINT.
		if chefes_derrotados.has(identificador):
			_criar_breakpoint_apos_boss()
		if identificador == 2 or identificador == 3:
			# Arenas livres durante a luta. As plataformas da cena
			# voltam depois da derrota, preservando o layout editavel.
			_configurar_plataformas_de_arena(chefes_derrotados.has(identificador))
		if not chefes_derrotados.has(identificador):
			_fechar_portas_boss()
			if identificador == 1:
				var encontro: Node2D = CENA_ENCONTRO_BOSS_1.new() as Node2D
				encontro.call("configurar", jogador, self)
				encontro.connect("derrotado", _ao_derrotar_boss)
				$Conteudo.add_child(encontro)
			elif identificador == 2:
				var encontro: Node2D = CENA_ENCONTRO_BOSS_2.new() as Node2D
				encontro.call("configurar", jogador, self)
				encontro.connect("derrotado", _ao_derrotar_boss)
				$Conteudo.add_child(encontro)
			elif identificador == 3:
				var encontro: Node2D = CENA_ENCONTRO_BOSS_3.new() as Node2D
				encontro.call("configurar", jogador, self)
				encontro.connect("derrotado", _ao_derrotar_boss)
				$Conteudo.add_child(encontro)



func _criar_breakpoint_apos_boss() -> void:
	# Reaproveita o terminal existente: G descansa, sem resetar itens ou STACK.
	# Posicao editavel individualmente em cada cena da sala de chefe.
	var conteudo: Node2D = get_node_or_null("Conteudo") as Node2D
	var marcador: Marker2D = get_node_or_null("Pontos/PosicaoBreakpointBoss") as Marker2D
	if conteudo == null or marcador == null:
		push_warning("Sala de chefe sem Conteudo ou PosicaoBreakpointBoss.")
		return
	if conteudo.has_node("TerminalBreakpointAposBoss"):
		return
	var terminal: Area2D = CENA_TERMINAL_APOS_BOSS.instantiate() as Area2D
	terminal.name = "TerminalBreakpointAposBoss"
	conteudo.add_child(terminal)
	terminal.global_position = marcador.global_position
	terminal.ambientar_terminal(VISUAL_ESPECIAL.setor_da_sala(dados.get("tipo", ""), 1))


func _configurar_plataformas_de_arena(ativas: bool) -> void:
	# Preserva a escada editavel na cena para o Lustosa. Durante a luta,
	# fica invisivel e sem colisao, como na arena de testes F6.
	var plataformas: Node2D = get_node_or_null("Plataformas") as Node2D
	if plataformas == null:
		return
	plataformas.visible = ativas
	for filho in plataformas.get_children():
		var corpo: StaticBody2D = filho as StaticBody2D
		if corpo == null:
			continue
		# Desabilita a camada imediatamente e a forma fora do passo fisico.
		corpo.set_deferred("collision_layer", 1 if ativas else 0)
		for neto in corpo.get_children():
			var hitbox: CollisionShape2D = neto as CollisionShape2D
			if hitbox != null:
				hitbox.set_deferred("disabled", not ativas)


func _fechar_portas_boss() -> void:
	# As cenas especiais ja definem exatamente quais passagens existem.
	# A porta surge dentro da borda, sem bloquear o spawn de entrada.
	saidas_boss_bloqueadas = true
	var conexoes: Dictionary = dados.get("conexoes", {})
	for direcao in conexoes:
		_criar_porta_boss(direcao)


func _criar_porta_boss(direcao: Vector2i) -> void:
	var centro: Vector2 = Vector2.ZERO
	var tamanho: Vector2 = Vector2.ZERO
	match direcao:
		Vector2i.LEFT:
			centro = Vector2(37.0, 548.0)
			tamanho = Vector2(22.0, 104.0)
		Vector2i.RIGHT:
			centro = Vector2(LARGURA - 37.0, 548.0)
			tamanho = Vector2(22.0, 104.0)
		Vector2i.UP:
			centro = Vector2(576.0, 42.0)
			tamanho = Vector2(124.0, 30.0)
		Vector2i.DOWN:
			centro = Vector2(576.0, ALTURA - 42.0)
			tamanho = Vector2(124.0, 30.0)
		_:
			return
	var porta: StaticBody2D = StaticBody2D.new()
	porta.name = "PortaBoss_%s" % str(direcao)
	porta.position = centro
	porta.collision_layer = 1
	porta.collision_mask = 0
	$Contorno.add_child(porta)
	var forma: RectangleShape2D = RectangleShape2D.new()
	forma.size = tamanho
	var colisao: CollisionShape2D = CollisionShape2D.new()
	colisao.shape = forma
	porta.add_child(colisao)
	var setor := VISUAL_ESPECIAL.setor_da_sala(dados.get("tipo", ""), 1)
	VISUAL_ESPECIAL.superficie(porta, -tamanho * 0.5, tamanho, setor, 1 if tamanho.y > tamanho.x else 0, true)
	portas_boss.append(porta)


func _abrir_portas_boss() -> void:
	saidas_boss_bloqueadas = false
	for porta in portas_boss:
		if is_instance_valid(porta):
			# Remove a colisao imediatamente, antes do queue_free.
			porta.collision_layer = 0
			porta.queue_free()
	portas_boss.clear()

func _marcador(nome: String) -> Marker2D:
	return get_node("Pontos/" + nome) as Marker2D



func direcao_de_passagem_confirmada(alvo: Jogador) -> Vector2i:
	if not is_instance_valid(alvo) or saidas_boss_bloqueadas:
		return Vector2i.ZERO

	var colisao: CollisionShape2D = alvo.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if colisao == null:
		return Vector2i.ZERO

	var centro: Vector2 = to_local(colisao.global_position)
	var conexoes: Dictionary = dados.get("conexoes", {})

	# Detecta toda a extensao de cada borda com conexao real no grafo.
	# Nao exige velocidade nem limita a coordenada perpendicular: assim,
	# atravessar o canto de uma passagem nao faz o Main recuperar o spawn.
	# Preserva a prioridade horizontal em cruzamentos de cantos.
	if centro.x < 0.0 and conexoes.has(Vector2i.LEFT):
		return Vector2i.LEFT
	if centro.x > LARGURA and conexoes.has(Vector2i.RIGHT):
		return Vector2i.RIGHT
	if centro.y < 0.0 and conexoes.has(Vector2i.UP):
		return Vector2i.UP
	if centro.y > ALTURA and conexoes.has(Vector2i.DOWN):
		return Vector2i.DOWN

	return Vector2i.ZERO


func spawn_para_entrada(direcao_movimento: Vector2i) -> Vector2:
	var nome: String = "SpawnInicio"
	if direcao_movimento == Vector2i.LEFT:
		nome = "SpawnDireita"
	elif direcao_movimento == Vector2i.RIGHT:
		nome = "SpawnEsquerda"
	elif direcao_movimento == Vector2i.UP:
		nome = "SpawnCima"
	elif direcao_movimento == Vector2i.DOWN:
		nome = "SpawnBaixo"
	var posicao: Vector2 = _marcador(nome).global_position
	if dados.get("tipo", "") == "bloqueio_dash":
		ponto_retorno_abismo = _marcador("RetornoAbismoDireita").global_position if direcao_movimento == Vector2i.LEFT else _marcador("RetornoAbismoEsquerda").global_position
	return posicao


func _physics_process(_delta: float) -> void:
	if not is_instance_valid(jogador):
		return
	var tipo: String = dados.get("tipo", "")
	if tipo == "bloqueio_dash":
		if jogador.global_position.y > ALTURA + global_position.y + 45.0:
			jogador.preparar_para_nova_sala()
			jogador.global_position = ponto_retorno_abismo
	elif tipo == "final" and grapple_realizado and not final_ativado:
		if not jogador.grapple_em_curso and jogador.vida_atual > 0 and jogador.global_position.distance_to(_marcador("Altar").global_position) <= 90.0:
			final_ativado = true
			$AmbienteEspecial.concluir_execucao()
			altar_ativado.emit()


func _ao_derrotar_boss(identificador: int) -> void:
	_abrir_portas_boss()
	if identificador == 2 or identificador == 3:
		_configurar_plataformas_de_arena(true)
	# Derrotas podem ocorrer durante uma consulta fisica (ataque basico).
	# Cria o Area2D fora do passo de fisica para evitar alterar colisores ali.
	call_deferred("_criar_breakpoint_apos_boss")
	boss_derrotado.emit(identificador)


func _iniciar_teste_isolado_f6() -> void:
	# 1. Usa o jogador se já houver um na cena, ou cria um temporário no SpawnInicio
	jogador = get_tree().get_first_node_in_group("jogador") as Jogador
	if jogador == null:
		var spawn: Marker2D = get_node_or_null("Pontos/SpawnInicio") as Marker2D
		if CENA_JOGADOR_TESTE != null and spawn != null:
			jogador = CENA_JOGADOR_TESTE.instantiate() as Jogador
			add_child(jogador)
			jogador.global_position = spawn.global_position

	if is_instance_valid(jogador):
		jogador.pulo_duplo_liberado = true
		if jogador.get("dash_component") != null:
			jogador.dash_component.dash_desbloqueado = true
		jogador.grapple_liberado = true

	# 2. Lê todos os PontoSpawnInimigo dentro de Conteudo/SpawnsInimigos e spawna os inimigos
	var pasta_spawns: Node2D = get_node_or_null("Conteudo/SpawnsInimigos") as Node2D
	if pasta_spawns == null:
		return
	for filho in pasta_spawns.get_children():
		if filho is PontoSpawnInimigo:
			var tipo_sorteado: String = filho.sortear_tipo()
			var inimigo: InimigoBase = _criar_inimigo_teste(tipo_sorteado)
			if inimigo != null:
				inimigo.configurar(jogador)
				pasta_spawns.add_child(inimigo)
				inimigo.global_position = filho.global_position


func _criar_inimigo_teste(tipo: String) -> InimigoBase:
	var cena: PackedScene = CENAS_INIMIGOS_TESTE.get(tipo)
	if cena == null:
		return null
	var corpo: CharacterBody2D = CharacterBody2D.new()
	var modelo := cena.instantiate()
	corpo.set_script(modelo.get_script())

	var colisao: CollisionShape2D = CollisionShape2D.new()
	colisao.name = "CollisionShape2D"
	var forma: RectangleShape2D = RectangleShape2D.new()
	forma.size = Vector2(32, 36)
	colisao.shape = forma
	corpo.add_child(colisao)

	# Reutiliza a arte da campanha mantendo o corpo de teste e sua colisao.
	for nome in ["Visual", "Nome"]:
		var parte := modelo.get_node(nome)
		parte.owner = null
		parte.reparent(corpo, false)
	modelo.free()
	return corpo as InimigoBase