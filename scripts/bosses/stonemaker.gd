class_name Stonemaker
extends BossBase

## Boss 3: duelista de lança. Protótipo isolado para testar a luta antes
## de integrar à campanha. Pulo duplo + dash SIM, grapple NÃO.
const CENA_LANCA: PackedScene = preload("res://cenas/bosses/lanca_energia_stonemaker.tscn")
const ARTE = preload("res://scripts/bosses/visual_stonemaker.gd")
const CENA_DERROTA_VISUAL = preload("res://scripts/bosses/derrota_visual_stonemaker.gd")
const GIZ_CLARO := Color("#fff2df")
const MAGENTA := Color("#ff439b")
const CIANO := Color("#5cf1ff")
const AMBAR := Color("#ffcf52")

enum Estado { PERSEGUINDO, AVISANDO, EXECUTANDO, RECUPERANDO, ATORDOADO }
enum Ataque { ESTOCADA, DANCA_LAMINAS, INVESTIDA, CACADA_AEREA, LANCA_RETORNANTE, QUEDA_CELESTIAL, CORTE_CRUZADO, FINTA }

signal impacto(intensidade: float)
signal dash_clash

@export_category("Vida e dano")
@export_range(15, 150, 1) var hp_stonemaker: int = 43
@export_range(1, 5, 1) var dano_comum: int = 1
@export_range(1, 5, 1) var dano_pesado: int = 2
@export_range(1, 5, 1) var dano_contato: int = 1

@export_category("Movimentacao")
@export var velocidade_fase_1: float = 239.0
@export var velocidade_fase_2: float = 287.0
@export var velocidade_fase_3: float = 297.0
@export var velocidade_investida_fase_1: float = 680.0
@export var velocidade_investida_fase_2: float = 820.0
@export var velocidade_investida_fase_3: float = 900.0
@export var limite_esquerdo: float = 85.0
@export var limite_direito: float = 1065.0
@export var linha_do_chao: float = 600.0

@export_category("Ritmo")
@export_range(0.2, 1.5, 0.05) var aviso_fase_1: float = 0.50
@export_range(0.2, 1.5, 0.05) var aviso_fase_2: float = 0.42
@export_range(0.2, 1.5, 0.05) var aviso_fase_3: float = 0.38
@export_range(0.1, 2.0, 0.05) var recuperacao_fase_1: float = 0.75
@export_range(0.1, 2.0, 0.05) var recuperacao_fase_2: float = 0.52
@export_range(0.1, 2.0, 0.05) var recuperacao_fase_3: float = 0.38
@export_range(0.5, 3.0, 0.05) var atordoamento_dash_clash: float = 3.0
@export_range(0.1, 0.9, 0.05) var limiar_terceira_fase: float = 0.3

var estado: int = Estado.PERSEGUINDO
var ataque_atual: int = Ataque.ESTOCADA
var ultimo_ataque: int = -1
var direcao: int = -1
var temporizador: float = 1.15
var duracao_aviso: float = 0.58
var tempo_contato: float = 0.0
var tempo_flash: float = 0.0
var tempo_hit_visual: float = 0.0
var area_hit_visual: Rect2 = Rect2()
var texto_estado: String = "OBSERVANDO O ALVO..."
var ataques_restantes_na_sequencia: int = 0
var etapa_ataque: int = 0
var progresso_movimento: float = 0.0
var duracao_movimento: float = 0.48
var origem_movimento: Vector2 = Vector2.ZERO
var destino_movimento: Vector2 = Vector2.ZERO
var alvo_x_travado: float = 0.0
var cooldown_golpe_movimento: float = 0.0
var ameacas: Array[Area2D] = []

var _relogio_visual: float = 0.0
var _passos_visuais: float = 0.0
var _em_movimento_visual: bool = false
var _assentar_passada: float = 0.0
var _inicio_investida_visual: float = 0.0
var _pose_pouso: int = ARTE.Pose.POUSAR
var _pose_impacto: int = ARTE.Pose.ESTOCAR
var _lado_impacto: int = 1
var _contra_ataque_visual: bool = false
var _pulso_clash: float = 0.0
var _pulso_fase: float = 0.0
var _po_pouso: float = 0.0
var _pulso_salto: float = 0.0
var _ponto_saida: Vector2
var _ponto_chegada: Vector2
var _recuperando_clash: bool = false

@onready var corpo_visual: Sprite2D = $CorpoVisual
@onready var rotulo: Label = $Rotulo
@onready var area_dano_contato: Area2D = $AreaDanoContato


func _ready() -> void:
	identificador = 3
	nome_exibicao = "STONEMAKER"
	vida_maxima = hp_stonemaker
	limiar_segunda_fase = 0.65
	super._ready()
	global_position.y = linha_do_chao
	_atualizar_visual()


func _physics_process(delta: float) -> void:
	if encerrado or not is_instance_valid(jogador) or jogador.vida_atual <= 0:
		return
	if _processar_interrupcao(delta):
		_atualizar_visual()
		queue_redraw()
		return
	delta = _tempo_com_lentidao(delta)
	var x_anterior: float = global_position.x
	_relogio_visual += delta
	_pulso_clash = maxf(0.0, _pulso_clash - delta)
	_pulso_fase = maxf(0.0, _pulso_fase - delta)
	_po_pouso = maxf(0.0, _po_pouso - delta)
	_pulso_salto = maxf(0.0, _pulso_salto - delta)
	temporizador -= delta
	tempo_contato = maxf(0.0, tempo_contato - delta)
	tempo_flash = maxf(0.0, tempo_flash - delta)
	tempo_hit_visual = maxf(0.0, tempo_hit_visual - delta)
	cooldown_golpe_movimento = maxf(0.0, cooldown_golpe_movimento - delta)

	match estado:
		Estado.PERSEGUINDO:
			_perseguir(delta)
		Estado.AVISANDO:
			if temporizador <= 0.0:
				_executar_ataque()
		Estado.EXECUTANDO:
			_processar_ataque(delta)
		Estado.RECUPERANDO:
			if temporizador <= 0.0:
				estado = Estado.PERSEGUINDO
				temporizador = 0.17 if fase_atual == 3 else 0.28
				texto_estado = "PERSEGUINDO..."
		Estado.ATORDOADO:
			if temporizador <= 0.0:
				_iniciar_recuperacao(0.30)

	# O corpo é atravessável, mas possui uma Area2D própria para dano de contato.
	# O Jogador controla os seus i-frames, inclusive durante o dash.
	if estado != Estado.ATORDOADO and tempo_contato <= 0.0 and area_dano_contato.overlaps_body(jogador):
		jogador.receber_dano(dano_contato, global_position)
		tempo_contato = 0.60

	var passo: float = absf(global_position.x - x_anterior)
	var andando: bool = estado == Estado.PERSEGUINDO and passo > 0.01
	if andando:
		_passos_visuais = fposmod(_passos_visuais + passo, ARTE.DISTANCIA_PASSADA)
		_assentar_passada = 0.0
	elif _em_movimento_visual and estado == Estado.PERSEGUINDO:
		_assentar_passada = 0.10
	else:
		_assentar_passada = maxf(0.0, _assentar_passada - delta)
	_em_movimento_visual = andando
	_atualizar_visual()
	queue_redraw()


func _cancelar_ataque_para_interrupcao() -> void:
	for ameaca in ameacas:
		if is_instance_valid(ameaca):
			ameaca.queue_free()
	ameacas.clear()
	tempo_hit_visual = 0.0
	_pulso_salto = 0.0
	_pulso_clash = 0.0
	_po_pouso = 0.0
	_passos_visuais = 0.0
	_em_movimento_visual = false
	_assentar_passada = 0.0
	_recuperando_clash = false
	ataques_restantes_na_sequencia = 0
	estado = Estado.PERSEGUINDO
	temporizador = 0.0
	global_position.y = linha_do_chao
	global_position.x = clampf(global_position.x, limite_esquerdo, limite_direito)
	texto_estado = "INTERRUPT() - 1s SEM ATAQUE"
	_atualizar_visual()
	queue_redraw()


func _perseguir(delta: float) -> void:
	global_position.y = linha_do_chao
	var dist_x: float = jogador.global_position.x + 20.0 - global_position.x
	if absf(dist_x) > 118.0:
		direcao = 1 if dist_x > 0.0 else -1
		var velocidade: float = velocidade_fase_1
		if fase_atual == 2:
			velocidade = velocidade_fase_2
		elif fase_atual == 3:
			velocidade = velocidade_fase_3
		global_position.x = clampf(global_position.x + float(direcao) * velocidade * delta, limite_esquerdo, limite_direito)
	if temporizador <= 0.0:
		ataques_restantes_na_sequencia = fase_atual
		_preparar_ataque()


func _escolher_ataque() -> int:
	var distancia: float = absf(jogador.global_position.x + 20.0 - global_position.x)
	var jogador_alto: bool = jogador.global_position.y < linha_do_chao - 145.0
	var candidatos: Array[int] = []
	if distancia > 390.0:
		candidatos = [Ataque.INVESTIDA, Ataque.CACADA_AEREA, Ataque.LANCA_RETORNANTE, Ataque.CORTE_CRUZADO]
	elif distancia < 170.0:
		candidatos = [Ataque.ESTOCADA, Ataque.DANCA_LAMINAS, Ataque.FINTA, Ataque.QUEDA_CELESTIAL]
	else:
		candidatos = [Ataque.ESTOCADA, Ataque.DANCA_LAMINAS, Ataque.INVESTIDA, Ataque.CACADA_AEREA, Ataque.LANCA_RETORNANTE, Ataque.QUEDA_CELESTIAL, Ataque.CORTE_CRUZADO, Ataque.FINTA]
	if jogador_alto:
		candidatos.append(Ataque.CACADA_AEREA)
		candidatos.append(Ataque.QUEDA_CELESTIAL)
	candidatos.erase(ultimo_ataque)
	if candidatos.is_empty():
		return Ataque.ESTOCADA
	return candidatos[randi_range(0, candidatos.size() - 1)]


func _preparar_ataque(encadeado: bool = false) -> void:
	_recuperando_clash = false
	ataque_atual = _escolher_ataque()
	ultimo_ataque = ataque_atual
	direcao = 1 if jogador.global_position.x + 20.0 >= global_position.x else -1
	estado = Estado.AVISANDO
	duracao_aviso = aviso_fase_1
	if fase_atual == 2:
		duracao_aviso = aviso_fase_2
	elif fase_atual == 3:
		duracao_aviso = aviso_fase_3
	if encadeado:
		duracao_aviso *= 0.88
	if ataque_atual == Ataque.FINTA:
		duracao_aviso = maxf(duracao_aviso, 0.55)
	if ataque_atual == Ataque.CORTE_CRUZADO:
		duracao_aviso = maxf(duracao_aviso, 0.45)
	if ataque_atual == Ataque.LANCA_RETORNANTE:
		duracao_aviso = maxf(duracao_aviso, 1.0)
	temporizador = duracao_aviso
	etapa_ataque = 0
	match ataque_atual:
		Ataque.ESTOCADA:
			texto_estado = "AVISO: ESTOCADA RELAMPAGO"
		Ataque.DANCA_LAMINAS:
			texto_estado = "AVISO: DANCA DAS LAMINAS"
		Ataque.INVESTIDA:
			texto_estado = "AVISO: INVESTIDA | DASH CLASH!"
		Ataque.CACADA_AEREA:
			texto_estado = "AVISO: CACADA AEREA"
		Ataque.LANCA_RETORNANTE:
			texto_estado = "AVISO: LANCA RETORNANTE"
		Ataque.QUEDA_CELESTIAL:
			texto_estado = "AVISO: QUEDA CELESTIAL"
		Ataque.CORTE_CRUZADO:
			texto_estado = "AVISO: CORTE CRUZADO"
		Ataque.FINTA:
			texto_estado = "FINTA: POSTURA DIFERENTE!"
	if ataque_atual == Ataque.QUEDA_CELESTIAL:
		alvo_x_travado = clampf(jogador.global_position.x + 20.0, limite_esquerdo, limite_direito)


func _executar_ataque() -> void:
	estado = Estado.EXECUTANDO
	match ataque_atual:
		Ataque.ESTOCADA:
			_estocada(false)
			_finalizar_ataque()
		Ataque.DANCA_LAMINAS:
			_danca_passo()
			etapa_ataque = 1
			temporizador = 0.28 if fase_atual == 1 else 0.23
		Ataque.INVESTIDA:
			_inicio_investida_visual = _relogio_visual
			temporizador = 0.72
			texto_estado = "INVESTIDA! INTERCEPTE COM DASH!"
		Ataque.CACADA_AEREA:
			var saida_visual: Vector2 = global_position
			global_position = Vector2(limite_esquerdo if direcao > 0 else limite_direito, 168.0)
			_registrar_salto_visual(saida_visual)
			origem_movimento = global_position
			destino_movimento = Vector2(clampf(jogador.global_position.x + 20.0, limite_esquerdo, limite_direito), linha_do_chao)
			progresso_movimento = 0.0
			duracao_movimento = 0.55 if fase_atual == 1 else 0.44
			texto_estado = "CACADA AEREA!"
		Ataque.LANCA_RETORNANTE:
			_arremessar_lanca()
			temporizador = 0.27
			texto_estado = "LANCA: CUIDADO COM A VOLTA!"
		Ataque.QUEDA_CELESTIAL:
			var saida_visual: Vector2 = global_position
			global_position = Vector2(alvo_x_travado, 105.0)
			_registrar_salto_visual(saida_visual)
			origem_movimento = global_position
			destino_movimento = Vector2(alvo_x_travado, linha_do_chao)
			progresso_movimento = 0.0
			duracao_movimento = 0.43 if fase_atual == 1 else 0.34
			texto_estado = "QUEDA CELESTIAL!"
		Ataque.CORTE_CRUZADO:
			_preparar_corte_cruzado(0)
			texto_estado = "CORTE CRUZADO!"
		Ataque.FINTA:
			temporizador = 0.43
			texto_estado = "ABERTURA? CUIDADO COM A FINTA!"


func _processar_ataque(delta: float) -> void:
	match ataque_atual:
		Ataque.DANCA_LAMINAS:
			if temporizador <= 0.0:
				_danca_passo()
				etapa_ataque += 1
				if etapa_ataque >= 3:
					_finalizar_ataque()
				else:
					temporizador = 0.28 if fase_atual == 1 else 0.23
		Ataque.INVESTIDA:
			var velocidade: float = velocidade_investida_fase_1
			if fase_atual == 2:
				velocidade = velocidade_investida_fase_2
			elif fase_atual == 3:
				velocidade = velocidade_investida_fase_3
			global_position.x += float(direcao) * velocidade * delta
			if _tentar_dash_clash():
				return
			_dano_em_movimento(dano_pesado)
			var encontrou_parede: bool = global_position.x <= limite_esquerdo or global_position.x >= limite_direito
			global_position.x = clampf(global_position.x, limite_esquerdo, limite_direito)
			if encontrou_parede or temporizador <= 0.0:
				_finalizar_ataque()
		Ataque.CACADA_AEREA, Ataque.QUEDA_CELESTIAL:
			progresso_movimento = minf(1.0, progresso_movimento + delta / duracao_movimento)
			global_position = origem_movimento.lerp(destino_movimento, progresso_movimento)
			_dano_em_movimento(dano_pesado)
			if progresso_movimento >= 1.0:
				_pose_pouso = ARTE.Pose.ABSORVER_QUEDA if ataque_atual == Ataque.QUEDA_CELESTIAL else ARTE.Pose.POUSAR
				_po_pouso = 0.19
				impacto.emit(6.0 if ataque_atual == Ataque.QUEDA_CELESTIAL else 3.0)
				_finalizar_ataque()
		Ataque.LANCA_RETORNANTE:
			if temporizador <= 0.0:
				_finalizar_ataque()
		Ataque.CORTE_CRUZADO:
			progresso_movimento = minf(1.0, progresso_movimento + delta / duracao_movimento)
			global_position = origem_movimento.lerp(destino_movimento, progresso_movimento)
			_dano_em_movimento(dano_pesado)
			if progresso_movimento >= 1.0:
				if etapa_ataque == 0:
					_preparar_corte_cruzado(1)
				else:
					_pose_pouso = ARTE.Pose.ENCERRAR_CORTE
					_po_pouso = 0.14
					_finalizar_ataque()
		Ataque.FINTA:
			if temporizador <= 0.0:
				if jogador.global_position.distance_to(global_position) < 185.0:
					texto_estado = "CONTRAESTOCADA!"
					_estocada(true)
				_finalizar_ataque()


func _danca_passo() -> void:
	_pose_impacto = [ARTE.Pose.ESTOCAR, ARTE.Pose.ASCENDENTE, ARTE.Pose.FINALIZAR][mini(etapa_ataque, 2)]
	_lado_impacto = direcao
	_contra_ataque_visual = false
	var area: Rect2
	match etapa_ataque:
		0:
			area = Rect2(global_position + Vector2(35.0 if direcao > 0 else -189.0, -92.0), Vector2(154.0, 77.0))
			texto_estado = "DANCA: ESTOCADA!"
		1:
			area = Rect2(global_position + Vector2(-56.0, -197.0), Vector2(112.0, 190.0))
			texto_estado = "DANCA: CORTE ASCENDENTE!"
		_:
			area = Rect2(global_position + Vector2(8.0 if direcao > 0 else -160.0, -168.0), Vector2(152.0, 168.0))
			texto_estado = "DANCA: FINALIZACAO!"
	_causar_dano_em_area(area, dano_comum)


func _estocada(pesada: bool) -> void:
	_pose_impacto = ARTE.Pose.ESTOCAR
	_lado_impacto = direcao
	_contra_ataque_visual = pesada
	var inicio_x: float = 36.0 if direcao > 0 else -218.0
	var area: Rect2 = Rect2(global_position + Vector2(inicio_x, -99.0), Vector2(182.0, 75.0))
	_causar_dano_em_area(area, dano_pesado if pesada else dano_comum)


func _arremessar_lanca() -> void:
	var lanca: Area2D = CENA_LANCA.instantiate() as Area2D
	lanca.call("configurar", self, direcao, dano_comum, 730.0 if fase_atual == 1 else 880.0)
	var pai: Node2D = get_parent() as Node2D
	var altura_alvo: float = jogador.global_position.y + 20.0
	altura_alvo = clampf(altura_alvo, 42.0, linha_do_chao - 18.0)
	lanca.position = pai.to_local(
		Vector2(global_position.x + float(direcao) * 57.0, altura_alvo))
	lanca.scale.x = float(direcao)
	pai.add_child(lanca)
	ameacas.append(lanca)

func _preparar_corte_cruzado(etapa: int) -> void:
	var saida_visual: Vector2 = global_position
	etapa_ataque = etapa
	origem_movimento = Vector2(limite_esquerdo if etapa == 0 else limite_direito, 150.0)
	destino_movimento = Vector2(limite_direito if etapa == 0 else limite_esquerdo, 550.0)
	global_position = origem_movimento
	_registrar_salto_visual(saida_visual)
	direcao = 1 if etapa == 0 else -1
	progresso_movimento = 0.0
	duracao_movimento = 0.58 if fase_atual == 1 else (0.46 if fase_atual == 2 else 0.37)


func _tentar_dash_clash() -> bool:
	if not jogador.dash_component.esta_dashing:
		return false
	if jogador.dash_component.direcao_dash != -direcao:
		return false
	var delta_x: float = jogador.global_position.x + 20.0 - global_position.x
	var delta_y: float = jogador.global_position.y + 20.0 - (global_position.y - 47.0)
	if absf(delta_x) > 83.0 or absf(delta_y) > 65.0:
		return false
	# Impede um clash ao atingir as costas do chefe.
	if delta_x * float(direcao) < -18.0:
		return false
	estado = Estado.ATORDOADO
	_pulso_clash = 0.26
	_recuperando_clash = true
	ataques_restantes_na_sequencia = 0
	temporizador = atordoamento_dash_clash
	global_position.y = linha_do_chao
	texto_estado = "DASH CLASH PERFEITO! ATAQUE!"
	impacto.emit(9.0)
	dash_clash.emit()
	_atualizar_visual()
	queue_redraw()
	return true


func _dano_em_movimento(dano: int) -> void:
	if cooldown_golpe_movimento > 0.0:
		return
	var area: Rect2 = Rect2(global_position + Vector2(-40.0, -112.0), Vector2(80.0, 112.0))
	var corpo: Rect2 = Rect2(jogador.global_position, Vector2(40.0, 40.0))
	if area.intersects(corpo):
		jogador.receber_dano(dano, global_position)
		cooldown_golpe_movimento = 0.55


func _causar_dano_em_area(area: Rect2, dano: int) -> void:
	area_hit_visual = area
	tempo_hit_visual = 0.18
	var corpo: Rect2 = Rect2(jogador.global_position, Vector2(40.0, 40.0))
	if area.intersects(corpo):
		jogador.receber_dano(dano, global_position)


func _finalizar_ataque() -> void:
	global_position.y = linha_do_chao
	global_position.x = clampf(global_position.x, limite_esquerdo, limite_direito)
	ataques_restantes_na_sequencia -= 1
	if ataques_restantes_na_sequencia > 0:
		_preparar_ataque(true)
	else:
		_iniciar_recuperacao()


func _iniciar_recuperacao(tempo_especial: float = -1.0) -> void:
	estado = Estado.RECUPERANDO
	global_position.y = linha_do_chao
	var t: float = recuperacao_fase_1
	if fase_atual == 2:
		t = recuperacao_fase_2
	elif fase_atual == 3:
		t = recuperacao_fase_3
	temporizador = tempo_especial if tempo_especial >= 0.0 else t
	texto_estado = "ABERTURA: ATAQUE AGORA!"


func _ao_receber_dano(_quantidade: int) -> void:
	tempo_flash = 0.12
	if fase_atual < 3 and vida_atual > 0 and float(vida_atual) <= float(vida_maxima) * limiar_terceira_fase:
		_pulso_fase = 0.36
		fase_atual = 3
		bloquear_interrupt_na_transicao(0.9)
		texto_estado = "FASE 3: SOBRECARGA CRITICA!"
		impacto.emit(11.0)
		fase_alterada.emit(3)
	_atualizar_visual()
	queue_redraw()


func _ao_segunda_fase() -> void:
	_pulso_fase = 0.36
	texto_estado = "FASE 2: EXECUCAO PERFEITA!"
	_atualizar_visual()
	queue_redraw()
	impacto.emit(8.0)


func _ao_derrota() -> void:
	for ameaca in ameacas:
		if is_instance_valid(ameaca):
			ameaca.queue_free()
	ameacas.clear()
	var derrota = CENA_DERROTA_VISUAL.new()
	derrota.lado = direcao
	get_parent().add_child(derrota)
	derrota.global_position = Vector2(global_position.x, linha_do_chao)
	corpo_visual.hide()
	impacto.emit(8.0)


func _registrar_salto_visual(saida: Vector2) -> void:
	_ponto_saida = saida
	_ponto_chegada = global_position
	_pulso_salto = 0.18


func _atualizar_visual() -> void:
	if corpo_visual == null:
		return
	var pose: int = _pose_visual()
	var lado: int = _lado_impacto if tempo_hit_visual > 0.065 else direcao
	var cor := Color.WHITE
	if tempo_flash > 0.0 and interrupcao_restante <= 0.0:
		var flash: float = tempo_flash / 0.12
		cor = Color(1.0 + flash * 0.18, 1.0 + flash * 0.08, 1.0 + flash * 0.13)
	if estado == Estado.AVISANDO and ataque_atual in [Ataque.CACADA_AEREA, Ataque.QUEDA_CELESTIAL, Ataque.CORTE_CRUZADO]:
		cor.a = lerpf(0.35, 1.0, smoothstep(0.0, 0.09, temporizador))
	corpo_visual.call("posar", pose, lado, fase_atual, cor)
	rotulo.text = "STONEMAKER | %d/%d | FASE %d" % [vida_atual, vida_maxima, fase_atual]


func _pose_visual() -> int:
	if interrupcao_restante > 0.0:
		return ARTE.Pose.NEUTRO
	if estado == Estado.ATORDOADO:
		return ARTE.Pose.APOIAR_GIZ if _pulso_clash > 0.16 else ARTE.Pose.AJOELHAR
	if tempo_hit_visual > 0.065:
		return _pose_do_impacto()
	if _po_pouso > 0.07:
		return _pose_pouso
	match estado:
		Estado.PERSEGUINDO:
			if _em_movimento_visual:
				return ARTE.Pose.PASSO_CONTATO_A + floori(_passos_visuais * ARTE.QUADROS_PASSADA / ARTE.DISTANCIA_PASSADA)
			if _assentar_passada > 0.0:
				return ARTE.Pose.GUARDA_FLEXAO
			return ARTE.Pose.GUARDA + floori(_relogio_visual * ARTE.FPS_GUARDA) % 6
		Estado.AVISANDO:
			return _pose_de_aviso(1.0 - temporizador / maxf(duracao_aviso, 0.001))
		Estado.EXECUTANDO:
			return _pose_em_execucao()
		Estado.RECUPERANDO:
			if _recuperando_clash:
				return ARTE.Pose.GUARDA if temporizador < 0.13 else ARTE.Pose.APOIAR_GIZ
			if ataque_atual == Ataque.INVESTIDA and temporizador > 0.22:
				return ARTE.Pose.FREAR
			return ARTE.Pose.NEUTRO if temporizador < 0.10 else ARTE.Pose.RECUPERACAO
	return ARTE.Pose.RECUPERACAO


func _pose_do_impacto() -> int:
	if tempo_hit_visual > 0.128:
		return _pose_impacto
	match _pose_impacto:
		ARTE.Pose.ESTOCAR:
			return ARTE.Pose.RETRAIR_GIZ
		ARTE.Pose.ASCENDENTE:
			return ARTE.Pose.RETORNO_ALTO
		ARTE.Pose.FINALIZAR:
			return ARTE.Pose.FREAR
	return _pose_impacto


func _pose_de_aviso(progresso: float) -> int:
	match ataque_atual:
		Ataque.ESTOCADA, Ataque.DANCA_LAMINAS:
			return _pose_em_fase([ARTE.Pose.GUARDA_AJUSTE, ARTE.Pose.RECUAR_GIZ, ARTE.Pose.CARREGAR_ESTOCADA], progresso)
		Ataque.INVESTIDA:
			return _pose_em_fase([ARTE.Pose.GUARDA_FLEXAO, ARTE.Pose.PREPARAR_INVESTIDA, ARTE.Pose.PREPARAR_INVESTIDA], progresso)
		Ataque.CACADA_AEREA:
			return _pose_em_fase([ARTE.Pose.GUARDA_PESO, ARTE.Pose.PREPARAR_INVESTIDA, ARTE.Pose.PREPARAR_SALTO], progresso)
		Ataque.LANCA_RETORNANTE:
			return _pose_em_fase([ARTE.Pose.RECUAR_GIZ, ARTE.Pose.ARREMESSAR, ARTE.Pose.ARREMESSAR], progresso)
		Ataque.QUEDA_CELESTIAL:
			return _pose_em_fase([ARTE.Pose.PREPARAR_ASCENDENTE, ARTE.Pose.RETORNO_ALTO, ARTE.Pose.PREPARAR_QUEDA], progresso)
		Ataque.CORTE_CRUZADO:
			return _pose_em_fase([ARTE.Pose.ARREMESSAR, ARTE.Pose.RECUAR_GIZ, ARTE.Pose.PREPARAR_SALTO], progresso)
		Ataque.FINTA:
			return _pose_em_fase([ARTE.Pose.NEUTRO, ARTE.Pose.FINTAR, ARTE.Pose.FINTAR], progresso)
	return ARTE.Pose.GUARDA


func _pose_em_execucao() -> int:
	match ataque_atual:
		Ataque.DANCA_LAMINAS:
			if etapa_ataque == 1:
				return ARTE.Pose.PREPARAR_ASCENDENTE if temporizador < 0.10 else ARTE.Pose.RETRAIR_GIZ
			return ARTE.Pose.PREPARAR_QUEDA if temporizador < 0.07 else ARTE.Pose.RETORNO_ALTO
		Ataque.INVESTIDA:
			var passada: int = floori((_relogio_visual - _inicio_investida_visual) * ARTE.FPS_INVESTIDA) % 4
			return [ARTE.Pose.INVESTIR, ARTE.Pose.PREPARAR_INVESTIDA, ARTE.Pose.PASSO_INVESTIDA, ARTE.Pose.PREPARAR_INVESTIDA][passada]
		Ataque.CACADA_AEREA:
			return _pose_em_fase([ARTE.Pose.MERGULHAR, ARTE.Pose.ESTENDER_MERGULHO, ARTE.Pose.POUSAR], progresso_movimento)
		Ataque.LANCA_RETORNANTE:
			return _pose_em_fase([ARTE.Pose.PROJETAR_GIZ, ARTE.Pose.RETRAIR_GIZ, ARTE.Pose.RECUPERACAO], 1.0 - temporizador / 0.27)
		Ataque.QUEDA_CELESTIAL:
			return _pose_em_fase([ARTE.Pose.CAIR, ARTE.Pose.ATERRISSAR_GIZ, ARTE.Pose.ATERRISSAR_GIZ], progresso_movimento)
		Ataque.CORTE_CRUZADO:
			if etapa_ataque == 0:
				return _pose_em_fase([ARTE.Pose.MERGULHAR, ARTE.Pose.ESTENDER_MERGULHO, ARTE.Pose.ENCERRAR_CORTE], progresso_movimento)
			return _pose_em_fase([ARTE.Pose.CRUZAR, ARTE.Pose.ENCERRAR_CORTE, ARTE.Pose.FINALIZAR], progresso_movimento)
		Ataque.FINTA:
			return ARTE.Pose.FINTAR
	return ARTE.Pose.GUARDA


func _pose_em_fase(poses: Array[int], progresso: float) -> int:
	return poses[clampi(floori(progresso * poses.size()), 0, poses.size() - 1)]


func _draw() -> void:
	if estado == Estado.AVISANDO:
		var cor_aviso: Color = Color(1.0, 0.21, 0.16, 0.32)
		match ataque_atual:
			Ataque.ESTOCADA, Ataque.DANCA_LAMINAS, Ataque.FINTA:
				var x: float = 35.0 if direcao > 0 else -218.0
				_aviso_area(Rect2(x, -112.0, 183.0, 108.0), Color("#ff935a") if ataque_atual == Ataque.FINTA else cor_aviso)
			Ataque.INVESTIDA:
				var borda: float = limite_direito - global_position.x if direcao > 0 else global_position.x - limite_esquerdo
				var inicio_x: float = 0.0 if direcao > 0 else -borda
				_aviso_area(Rect2(inicio_x, -100.0, borda, 100.0), AMBAR)
				for i in 3:
					var distancia: float = 61.0 + 21.0 * i
					if distancia >= borda:
						break
					var ponta := Vector2(direcao * distancia, -68)
					draw_polyline(PackedVector2Array([ponta + Vector2(-10 * direcao, -8), ponta, ponta + Vector2(-10 * direcao, 8)]), AMBAR, 2.0)
			Ataque.CACADA_AEREA:
				var origem_aviso: Vector2 = Vector2(limite_esquerdo if direcao > 0 else limite_direito, 168.0) - global_position
				var destino_aviso: Vector2 = Vector2(clampf(jogador.global_position.x + 20.0, limite_esquerdo, limite_direito), linha_do_chao) - global_position
				draw_line(origem_aviso, destino_aviso, Color(1.0, 0.28, 0.18, 0.48), 9.0)
			Ataque.LANCA_RETORNANTE:
				var altura_alvo: float = jogador.global_position.y + 20.0
				altura_alvo = clampf(altura_alvo, 42.0, linha_do_chao - 18.0)
				var altura_local: float = altura_alvo - global_position.y
				_aviso_area(Rect2(-510.0, altura_local - 13.0, 1020.0, 26.0), CIANO)
			Ataque.QUEDA_CELESTIAL:
				var centro: float = alvo_x_travado - global_position.x
				_aviso_area(Rect2(centro - 42.0, -530.0, 84.0, 530.0), Color("#ff7342"))
			Ataque.CORTE_CRUZADO:
				draw_line(Vector2(limite_esquerdo, 140.0) - global_position, Vector2(limite_direito, 550.0) - global_position, Color(1.0, 0.19, 0.32, 0.45), 13.0)
				draw_line(Vector2(limite_direito, 140.0) - global_position, Vector2(limite_esquerdo, 550.0) - global_position, Color(1.0, 0.19, 0.32, 0.45), 13.0)
	if estado == Estado.ATORDOADO:
		for i in 3:
			var ponto := Vector2(-23 + 23 * i, -91 + roundf(sin(_relogio_visual * 11.0 + i) * 3.0))
			draw_rect(Rect2(ponto - Vector2(4, 1), Vector2(9, 3)), Color(CIANO, 0.85))
			draw_rect(Rect2(ponto - Vector2(1, 4), Vector2(3, 9)), Color(CIANO, 0.85))
	if _pulso_clash > 0.0:
		var resta: float = _pulso_clash / 0.26
		var centro := Vector2(35 * direcao, -55)
		_pulso(centro, 29.0 + (1.0 - resta) * 69.0, CIANO, resta)
		var claridade: float = smoothstep(0.60, 1.0, resta)
		draw_rect(Rect2(centro - Vector2(21, 2), Vector2(42, 4)), Color(GIZ_CLARO, claridade))
		draw_rect(Rect2(centro - Vector2(2, 19), Vector2(4, 38)), Color(CIANO, claridade))
		_po(centro + Vector2(0, 23), 56.0, 48.0, CIANO, resta, 22)
	if tempo_hit_visual > 0.0:
		_rastro_golpe()
	if _pulso_salto > 0.0:
		_po(_ponto_saida - global_position + Vector2(0,-28), 26.0, 83.0, MAGENTA, _pulso_salto / 0.18, 14)
		_po(_ponto_chegada - global_position + Vector2(0,-28), 26.0, 83.0, CIANO, _pulso_salto / 0.18, 14)
	if _po_pouso > 0.0:
		_po(Vector2(0, -5), 34.0, 25.0, MAGENTA, _po_pouso / 0.19, 13)
	if estado == Estado.EXECUTANDO:
		_desenhar_movimento()
	if _pulso_fase > 0.0:
		var resta: float = _pulso_fase / 0.36
		_pulso(Vector2(0, -58), 28.0 + (1.0 - resta) * 63.0, CIANO if fase_atual == 2 else MAGENTA, resta)
	if fase_atual > 1 or tempo_flash > 0.0:
		var cor: Color = CIANO if fase_atual == 2 else MAGENTA
		_po(Vector2(0, -49), 30.0, 43.0, cor, 0.56 if tempo_flash > 0.0 else 0.26, 5)
	elif estado == Estado.PERSEGUINDO:
		_po(Vector2(19 * direcao, -49), 25.0, 11.0, CIANO, 0.21, 2)


func _aviso_area(area: Rect2, cor: Color) -> void:
	var brilho: float = 0.72 + 0.28 * sin(_relogio_visual * TAU * 4.0)
	draw_rect(area, Color(cor, 0.14 * brilho))
	draw_rect(area, Color(cor, 0.63 * brilho), false, 2.0)
	if area.size.y > area.size.x:
		draw_dashed_line(Vector2(area.get_center().x, area.position.y), Vector2(area.get_center().x, area.end.y), Color(cor, 0.7), 2.0, 10.0)
	else:
		draw_dashed_line(Vector2(area.position.x, area.end.y - 3), area.end - Vector2(0, 3), Color(cor, 0.78), 2.0, 10.0)


func _rastro_golpe() -> void:
	var a: Rect2 = Rect2(area_hit_visual.position - global_position, area_hit_visual.size)
	var alfa: float = tempo_hit_visual / 0.18
	var lado: int = _lado_impacto
	var pontos := PackedVector2Array()
	match _pose_impacto:
		ARTE.Pose.ASCENDENTE:
			pontos = PackedVector2Array([Vector2(-18 * lado, a.end.y - 12), Vector2(38 * lado, a.get_center().y), Vector2(9 * lado, a.position.y + 7)])
		ARTE.Pose.FINALIZAR:
			pontos = PackedVector2Array([
				Vector2(22 * lado, a.position.y + 12), Vector2(101 * lado, a.position.y + 36),
				Vector2(140 * lado, a.get_center().y), Vector2(108 * lado, a.end.y - 20),
				Vector2(55 * lado, a.end.y - 10),
			])
		_:
			var inicio_x: float = a.position.x if lado > 0 else a.end.x
			var fim_x: float = a.end.x if lado > 0 else a.position.x
			var y: float = a.get_center().y
			pontos = PackedVector2Array([Vector2(inicio_x, y + 5), Vector2(lerpf(inicio_x, fim_x, 0.70), y), Vector2(fim_x - 4 * lado, y - 3)])
	draw_polyline(pontos, Color(MAGENTA, alfa * 0.74), 11.0 if _contra_ataque_visual else 7.0)
	draw_polyline(pontos, Color(GIZ_CLARO, alfa), 4.0 if _contra_ataque_visual else 2.5)
	_po(a.get_center(), minf(a.size.x * 0.44, 73.0), minf(a.size.y * 0.38, 49.0), MAGENTA, alfa, 11)


func _desenhar_movimento() -> void:
	if ataque_atual == Ataque.INVESTIDA:
		_po(Vector2(-44 * direcao, -31), 43.0, 29.0, AMBAR, 0.80, 13)
	elif ataque_atual in [Ataque.CACADA_AEREA, Ataque.QUEDA_CELESTIAL, Ataque.CORTE_CRUZADO]:
		var atraso: float = maxf(0.0, progresso_movimento - 0.16)
		var anterior: Vector2 = origem_movimento.lerp(destino_movimento, atraso) - global_position + Vector2(0, -54)
		draw_line(anterior, Vector2(0, -54), Color(MAGENTA, 0.37), 9.0)
		draw_dashed_line(anterior, Vector2(0, -54), Color(GIZ_CLARO, 0.73), 2.0, 9.0)
		_po(anterior * 0.6 + Vector2(0, -19), 19.0, 30.0, MAGENTA, 0.82, 10)
	elif ataque_atual == Ataque.LANCA_RETORNANTE and temporizador > 0.16:
		_po(Vector2(53 * direcao, -51), 13.0, 22.0, CIANO, (temporizador - 0.16) / 0.11, 12)
	elif ataque_atual == Ataque.FINTA:
		_po(Vector2(29 * direcao, -29), 15.0, 16.0, AMBAR, 0.58, 5)


func _pulso(centro: Vector2, raio: float, cor: Color, alfa: float) -> void:
	for i in 8:
		var inicio: float = i * TAU / 8.0
		draw_arc(centro, raio, inicio, inicio + 0.47, 10, Color(cor, alfa * 0.68), 3.0)
		draw_arc(centro, raio - 3, inicio + 0.08, inicio + 0.33, 7, Color(GIZ_CLARO, alfa * 0.63), 1.0)


func _po(centro: Vector2, largura: float, altura: float, cor: Color, alfa: float, total: int) -> void:
	var frame_po: int = floori(_relogio_visual * 23.0)
	for i in total:
		var x: float = lerpf(-largura, largura, float(posmod(i * 19 - frame_po * 4, 61)) / 60.0)
		var y: float = -altura * float(posmod(i * 13 + frame_po * 5, 53)) / 52.0
		var tinta: Color = cor if i % 3 == 0 else GIZ_CLARO
		draw_rect(Rect2((centro + Vector2(x, y)).round(), Vector2(2 + i % 4, 1 + i % 2)), Color(tinta, clampf(alfa, 0.0, 1.0)))
