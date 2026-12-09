extends SceneTree

## Godot 4.4.1: --headless --path . --script res://scripts/testes/teste_geracao_v14_2.gd
## Opcional: -- <script do gerador anterior sem class_name> para comparar as mesmas sementes.
const AMOSTRA := 500

var _falhas := 0
var _mascaras: Dictionary = {}
var _anterior: Script


func _initialize() -> void:
	_executar.call_deferred()


func _executar() -> void:
	var argumentos := OS.get_cmdline_user_args()
	if not argumentos.is_empty():
		_anterior = load(argumentos[0]) as Script
	var nova := _metricas_vazias()
	var antiga := _metricas_vazias()
	for semente in range(1, AMOSTRA + 1):
		var mapa := MapaMatriz.new()
		var valido := mapa.gerar(23, semente)
		_checar(valido, semente, "geracao padrao")
		if valido:
			_verificar(mapa, semente, 7, 23, 3, 4)
			_registrar(nova, mapa, mapa.diagnostico["tempo_ms"], mapa.diagnostico["fallback"])
		if _anterior != null:
			var anterior = _anterior.new()
			var inicio := Time.get_ticks_usec()
			anterior.gerar(23, semente)
			_registrar(antiga, anterior, float(Time.get_ticks_usec() - inicio) / 1000.0, bool(anterior.get("usou_fallback")))
	for limite in [4, 5, 6, 7, 8, 18]:
		for indice in 5:
			var semente := 701 + indice
			var extras := 0 if indice == 0 else 50
			var tentativas := 0 if indice == 1 else MapaMatriz.TENTATIVAS_TRILHAS
			var breakpoints := 0 if indice == 1 else 12
			var exceptions := 0 if indice == 2 else 5
			var mapa := MapaMatriz.new()
			var valido := mapa.gerar(extras, semente, 18, 18, 18, breakpoints, 5, exceptions, limite, tentativas)
			_checar(valido, semente, "configuracao limite %d extras %d" % [limite, extras])
			if valido:
				_verificar(mapa, semente, mini(limite, 7), extras, exceptions, maxi(3, breakpoints))
				if tentativas == 0:
					_checar(mapa.diagnostico["fallback"], semente, "fallback forcado")
	var a := MapaMatriz.new()
	var b := MapaMatriz.new()
	a.gerar(23, 118037)
	b.gerar(23, 118037)
	_checar(a.salas == b.salas, 118037, "determinismo da semente")
	var antes: int = a.salas[Vector2i.ZERO]["profundidade_setor"]
	a.salas[Vector2i.ZERO]["profundidade_setor"] = 8
	_checar(not a.validar_mapa().is_empty(), 118037, "mapa acima do limite rejeitado")
	a.salas[Vector2i.ZERO]["profundidade_setor"] = antes
	for posicao in a.salas:
		var info := a.obter(posicao)
		if info["tipo"] == "breakpoint" and info["setor_visual"] == 3:
			info["tipo"] = "normal"
			info["modelo"] = MapaMatriz.MODELOS[info["mascara"]][0]
	_checar("Boss 3 sem descanso acessivel" in a.validar_mapa(), 118037, "descanso apos o chefe nao pode substituir o anterior")
	_mostrar("NOVO", nova)
	if _anterior != null:
		_mostrar("ANTERIOR", antiga)
	print("[TESTE] %d sementes padrao + 30 configuracoes de estresse, incluindo seis fallbacks forcados. %d falhas." % [AMOSTRA, _falhas])
	quit(0 if _falhas == 0 else 1)


func _verificar(mapa: MapaMatriz, semente: int, limite: int, extras: int, max_exceptions: int, max_breakpoints: int) -> void:
	_checar(mapa.validar_mapa().is_empty(), semente, "validador de producao")
	var setores := _distancias_setoriais(mapa)
	var sem_pulo := mapa.alcancaveis(false, false, false)
	var sem_dash := mapa.alcancaveis(true, false, false)
	var sem_grapple := mapa.alcancaveis(true, true, false)
	_checar(mapa.alcancaveis(true, true, true).size() == mapa.salas.size(), semente, "conectividade")
	var chefes: Array[int] = [0, 0, 0]
	var exceptions: Array[int] = [0, 0, 0]
	var cache := 0
	var ramos := 0
	var breakpoints := 0
	for posicao: Vector2i in mapa.salas:
		var info := mapa.obter(posicao)
		var tipo: String = info["tipo"]
		var setor := 1 if sem_pulo.has(posicao) else (2 if sem_dash.has(posicao) else 3)
		var profundidade: int = setores[setor - 1].get(posicao, -1)
		var mascara := MapaMatriz.mascara_das_conexoes(info["conexoes"])
		_checar(info["setor_visual"] == setor and profundidade == info["profundidade_setor"] and profundidade >= 0 and profundidade <= limite, semente, "setor/profundidade em %s" % posicao)
		_checar(mascara == info["mascara"] and (tipo == "breakpoint" or _mascara_real(info["modelo"]) == mascara), semente, "mascara real em %s" % posicao)
		if tipo.begins_with("boss"):
			chefes[setor - 1] += 1
			_checar(mascara == [2, 5, 3][setor - 1], semente, "mascara obrigatoria do chefe")
			var distancia := _descanso_antes_do_chefe(mapa, posicao, setor)
			_checar(distancia >= 1 and distancia <= 3 and distancia == mapa.diagnostico["distancias_breakpoints_chefes"][setor - 1], semente, "descanso acessivel antes do chefe")
		elif tipo == "exception":
			exceptions[setor - 1] += 1
			var origem: Vector2i = info["origem_exception"]
			_checar(mapa.obter(origem)["setor_visual"] == setor and setores[setor - 1][origem] + 2 <= limite, semente, "rota opcional dentro do setor")
		elif tipo == "final":
			_checar(not sem_grapple.has(posicao), semente, "altar exige grapple")
		elif tipo == "breakpoint":
			breakpoints += 1
		if info.get("reservada_bau", false):
			cache += 1
			_checar(setor == 2 and mascara == 1 and info["modelo"] == info["modelo_fixo"] and String(info["modelo"]).ends_with("/sala_22.tscn"), semente, "cache reservado")
		if info["conexoes"].size() > 2:
			ramos += 1
	_checar(chefes == [1, 1, 1] and cache <= 1, semente, "chefes e cache unicos")
	_checar(breakpoints <= max_breakpoints and exceptions.max() <= max_exceptions, semente, "limites de salas especiais")
	_checar(mapa.diagnostico["extras"] <= extras and (extras == 0 or ramos > 0), semente, "ramificacoes validas")
	_checar(mapa.diagnostico["repeticoes"] >= mapa.diagnostico["repeticoes_inevitaveis"], semente, "contagem de repeticoes")
	for entrada in mapa.entradas_setores.values():
		_checar(mapa.obter(entrada)["profundidade_setor"] == 0, semente, "reinicio na entrada")


func _descanso_antes_do_chefe(mapa: MapaMatriz, boss: Vector2i, setor: int) -> int:
	var acessiveis := {Vector2i.ZERO: true}
	var fila: Array[Vector2i] = [Vector2i.ZERO]
	while not fila.is_empty():
		var atual: Vector2i = fila.pop_front()
		for proximo: Vector2i in mapa.salas[atual]["conexoes"].values():
			var tipo: String = mapa.salas[proximo]["tipo"]
			if tipo.begins_with("boss") and tipo.substr(4).to_int() >= setor:
				continue
			if not acessiveis.has(proximo) and mapa.pode_atravessar(atual, proximo, setor >= 2, setor >= 3, false):
				acessiveis[proximo] = true
				fila.append(proximo)
	var distancias: Dictionary = {boss: 0}
	fila.append(boss)
	while not fila.is_empty():
		var atual: Vector2i = fila.pop_front()
		if mapa.salas[atual]["tipo"] == "breakpoint":
			return distancias[atual]
		for proximo: Vector2i in mapa.salas[atual]["conexoes"].values():
			if acessiveis.has(proximo) and not distancias.has(proximo) and mapa.salas[proximo]["setor_visual"] == setor:
				distancias[proximo] = int(distancias[atual]) + 1
				fila.append(proximo)
	return -1


func _distancias_setoriais(mapa) -> Array[Dictionary]:
	var entradas: Array[Vector2i] = [Vector2i.ZERO, Vector2i.ZERO, Vector2i.ZERO]
	for posicao: Vector2i in mapa.salas:
		match mapa.salas[posicao]["tipo"]:
			"bloqueio_pulo": entradas[1] = mapa.vizinho(posicao, Vector2i.RIGHT)
			"bloqueio_dash": entradas[2] = mapa.vizinho(posicao, Vector2i.RIGHT)
	var resultado: Array[Dictionary] = []
	for indice in 3:
		var origem := entradas[indice]
		var distancias: Dictionary = {origem: 0}
		var fila: Array[Vector2i] = [origem]
		while not fila.is_empty():
			var atual: Vector2i = fila.pop_front()
			for vizinho in mapa.salas[atual]["conexoes"].values():
				if not distancias.has(vizinho) and mapa.salas[vizinho]["setor_visual"] == indice + 1:
					distancias[vizinho] = distancias[atual] + 1
					fila.append(vizinho)
		resultado.append(distancias)
	return resultado


func _mascara_real(caminho: String) -> int:
	if not _mascaras.has(caminho):
		var cena := load(caminho) as PackedScene
		var estado := cena.get_state()
		for i in estado.get_node_property_count(0):
			if estado.get_node_property_name(0, i) == &"mascara_saidas":
				_mascaras[caminho] = int(estado.get_node_property_value(0, i))
				break
	return int(_mascaras.get(caminho, -1))


func _metricas_vazias() -> Dictionary:
	return {"mapas": 0, "salas": 0, "repeticoes": 0, "bosses": Vector3.ZERO, "exceptions": Vector3.ZERO,
		"breakpoints": 0, "cache22": 0, "profundidade_maxima": 0, "profundidade_setores": Vector3i.ZERO,
		"tempo_ms": 0.0, "fallback": 0, "extras": 0, "inevitaveis": 0, "descanso_mais_distante": 0, "tentativas_invalidas": 0}


func _registrar(total: Dictionary, mapa, tempo_ms: float, fallback: bool) -> void:
	var distancias := _distancias_setoriais(mapa)
	var vistos := {}
	total["mapas"] += 1
	total["salas"] += mapa.salas.size()
	total["tempo_ms"] += tempo_ms
	total["fallback"] += int(fallback)
	if mapa is MapaMatriz:
		total["extras"] += mapa.diagnostico["extras"]
		total["inevitaveis"] += mapa.diagnostico["repeticoes_inevitaveis"]
		total["descanso_mais_distante"] = maxi(total["descanso_mais_distante"], mapa.diagnostico["distancias_breakpoints_chefes"].max())
		total["tentativas_invalidas"] += mapa.diagnostico["tentativas_invalidas"]
	elif mapa.get("extras_geradas") != null:
		total["extras"] += mapa.get("extras_geradas")
	for posicao in mapa.salas:
		var info: Dictionary = mapa.salas[posicao]
		var indice := int(info["setor_visual"]) - 1
		var p: int = distancias[indice][posicao]
		total["profundidade_maxima"] = maxi(total["profundidade_maxima"], p)
		total["profundidade_setores"][indice] = maxi(total["profundidade_setores"][indice], p)
		var tipo: String = info["tipo"]
		if tipo.begins_with("boss"):
			total["bosses"][indice] += p
		elif tipo == "exception":
			total["exceptions"][indice] += 1
		elif tipo == "breakpoint":
			total["breakpoints"] += 1
		if info.get("reservada_bau", false):
			total["cache22"] += 1
		for vizinho in info["conexoes"].values():
			if vistos.has(vizinho) and mapa.salas[vizinho]["modelo"] == info["modelo"]:
				total["repeticoes"] += 1
		vistos[posicao] = true


func _mostrar(nome: String, total: Dictionary) -> void:
	var n := float(total["mapas"])
	if n == 0:
		return
	var medias := total.duplicate()
	for chave in ["salas", "bosses", "exceptions", "breakpoints", "tempo_ms", "extras"]:
		medias[chave] /= n
	print("[%s] %s" % [nome, medias])


func _checar(ok: bool, semente: int, descricao: String) -> void:
	if not ok:
		_falhas += 1
		push_error("Seed %d: %s" % [semente, descricao])
