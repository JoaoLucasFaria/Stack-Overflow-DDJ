extends Node2D

## Independente do sistema futuro de equipamentos. Ataque permanente do jogador.
const PUNHO_NORMAL: Texture2D = preload("res://assets/combate/punho_digital.png")
const PUNHO_SYNTAX: Texture2D = preload("res://assets/combate/punho_digital_syntax.png")
const DURACAO_CORPO: float = 0.28
const DURACAO_PUNHO: float = 0.20
# Sockets relativos ao jogador. Cada variante reaproveita o mesmo tronco.
const MAO_HORIZONTAL: Array[Vector2] = [Vector2(56, 6), Vector2(63, 4), Vector2(61, 4), Vector2(49, 7), Vector2(41, 10)]
const MAO_UPPERCUT: Array[Vector2] = [Vector2(45, -15), Vector2(39, -32), Vector2(41, -29), Vector2(45, -15), Vector2(35, 5)]
@export_range(1, 50, 1) var dano: int = 1
@export var alcance_horizontal: float = 100.0
@export var altura_ataque: float = 72.0
@export_range(0.05, 5.0, 0.05) var cooldown: float = 0.38
@export var alcance_vertical: float = 100.0
@export_range(0.0, 100.0, 1.0) var stack_reduzido_por_acerto: float = 10.0

var ataque_para_cima: bool = false
var jogador: Jogador
var recarga: float = 0.0
var _duracao_visual: float = DURACAO_CORPO
var _visual_restante: float = 0.0
var sentido_flash: float = 1.0
var largura_flash: float = 0.0
var altura_flash: float = 0.0
var aprimorado_flash: bool = false


func _ready() -> void:
	jogador = get_parent() as Jogador
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _physics_process(delta: float) -> void:
	recarga = maxf(0.0, recarga - delta)
	var estava_desenhando: bool = apresentando_ataque()
	_visual_restante = maxf(0.0, _visual_restante - delta)
	# Cliques no mapa M servem para arrastar, nunca para atacar.
	# A simulacao continua ativa enquanto o jogador consulta o mapa.
	var mapa_aberto: bool = not get_tree().get_nodes_in_group("mapa_exploracao_aberto").is_empty()
	if Input.is_action_just_pressed("ataque_basico") and recarga <= 0.0 and not mapa_aberto:
		_atacar()
	if estava_desenhando:
		queue_redraw()


func _atacar() -> void:
	if not is_instance_valid(jogador) or jogador.vida_atual <= 0 or jogador.grapple_em_curso or jogador.dash_component.esta_dashing or jogador.esta_travado_por_overflow() or jogador.tempo_bloqueio_ataque > 0.0:
		return
	if jogador.usando_recovery_flask():
		return

	var patches: GerenciadorPatches = jogador.patches
	recarga = cooldown / (patches.multiplicador_ataque() if is_instance_valid(patches) else 1.0)
	_duracao_visual = minf(DURACAO_CORPO, recarga)
	_visual_restante = _duracao_visual
	sentido_flash = float(jogador.direcao_olhar)

	# A cena Syntax Error altera apenas este golpe; nao muda os valores base.
	var modificadores: Dictionary = {}
	var equipamentos: EquipamentosAtivos = jogador.get_node_or_null("EquipamentosAtivos") as EquipamentosAtivos
	if equipamentos != null:
		modificadores = equipamentos.consumir_modificador_ataque()
	var dano_sem_critico: int = dano + int(modificadores.get("dano_extra", 0))
	if is_instance_valid(patches):
		dano_sem_critico += patches.bonus_dano_proximo_ataque()
	var dano_golpe: int = dano_sem_critico
	if is_instance_valid(patches):
		dano_golpe += patches.dano_critico_extra(dano_sem_critico)
	var alcance_extra: float = float(modificadores.get("alcance_extra", 0.0))
	var alcance_horizontal_golpe: float = alcance_horizontal + alcance_extra
	var alcance_vertical_golpe: float = alcance_vertical + alcance_extra
	var aprimorado: bool = bool(modificadores.get("aprimorado", false))

	# W pressionado: ataque vertical.
	ataque_para_cima = Input.is_action_pressed("ui_up")
	largura_flash = alcance_horizontal_golpe
	altura_flash = alcance_vertical_golpe
	aprimorado_flash = aprimorado

	queue_redraw()

	var forma: RectangleShape2D = RectangleShape2D.new()
	var centro: Vector2

	if ataque_para_cima:
		forma.size = Vector2(altura_ataque, alcance_vertical_golpe)

		# Hitbox acima da cabeça do jogador.
		centro = jogador.global_position + Vector2(
			20.0,
			4.0 - alcance_vertical_golpe * 0.5
		)
	else:
		forma.size = Vector2(alcance_horizontal_golpe, altura_ataque)

		# Hitbox horizontal original.
		centro = jogador.global_position + Vector2(
			20.0 + sentido_flash * (20.0 + alcance_horizontal_golpe * 0.5),
			20.0
		)

	var consulta: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	consulta.shape = forma
	consulta.transform = Transform2D(0.0, centro)
	consulta.collide_with_bodies = true
	consulta.collide_with_areas = true  # Correntes Deadlock sao zonas atravessaveis de 1 HP.
	consulta.collision_mask = 2
	consulta.exclude = [jogador.get_rid()]

	var atingidos: Dictionary = {}
	var registrou_patch_acerto: bool = false

	for resultado in get_world_2d().direct_space_state.intersect_shape(consulta, 24):
		var alvo: Object = resultado.get("collider")

		if alvo != null and alvo.has_method("receber_dano"):
			# Race Condition possui uma copia com HP compartilhado; um golpe
			# que encontra as duas hitboxes deve registrar um unico acerto.
			var alvo_unico: Object = alvo.call("alvo_compartilhado") if alvo.has_method("alvo_compartilhado") else alvo
			if atingidos.has(alvo_unico):
				continue
			atingidos[alvo_unico] = true
			# Nao recupera STACK se o golpe for bloqueado pelo escudo do
			# Boss 1. Apenas dano realmente aplicado conta como acerto.
			# O nucleo do Boss 1 recebe golpes, mas nao possui vida_atual.
			# Nao converta null para int; STACK diminui somente com dano real.
			var vida_antes: Variant = alvo_unico.get("vida_atual") if is_instance_valid(alvo_unico) else null
			alvo.call("receber_dano", dano_golpe)
			if vida_antes != null and is_instance_valid(alvo_unico):
				var vida_depois: Variant = alvo_unico.get("vida_atual")
				if vida_depois != null and vida_depois < vida_antes and (alvo_unico is InimigoBase or alvo_unico is BossBase):
					jogador.reduzir_overflow(stack_reduzido_por_acerto)
					if is_instance_valid(patches) and not registrou_patch_acerto:
						registrou_patch_acerto = true
						patches.registrar_acerto_basico(alvo_unico, dano_sem_critico)


func apresentando_ataque() -> bool:
	return _visual_restante > 0.0


func cancelar_apresentacao() -> void:
	if apresentando_ataque():
		_visual_restante = 0.0
		queue_redraw()


func quadro_corporal() -> int:
	var tempo: float = _tempo_visual_padrao()
	if tempo < 0.035:
		return 0
	if tempo < 0.090:
		return 1
	if tempo < 0.180:
		return 2
	if tempo < 0.235:
		return 3
	return 4


func _tempo_visual_padrao() -> float:
	return DURACAO_CORPO * (1.0 - _visual_restante / _duracao_visual)


func _draw() -> void:
	if not apresentando_ataque():
		return
	var tempo: float = _tempo_visual_padrao()
	if tempo >= DURACAO_PUNHO:
		return

	var quadro: int = quadro_corporal()
	var mao: Vector2 = MAO_UPPERCUT[quadro] if ataque_para_cima else MAO_HORIZONTAL[quadro]
	var origem: Vector2 = Vector2(20.0 + (mao.x - 20.0) * sentido_flash, mao.y)
	var alcance: float
	var textura: Texture2D = PUNHO_SYNTAX if aprimorado_flash else PUNHO_NORMAL
	var largura: float = minf(altura_ataque, textura.get_height())
	if ataque_para_cima:
		alcance = origem.y - (4.0 - altura_flash)
		largura = minf(largura, altura_ataque - 2.0 * absf(origem.x - 20.0))
	else:
		alcance = largura_flash + 20.0 - absf(origem.x - 20.0)
		largura = minf(largura, altura_ataque - 2.0 * absf(origem.y - 20.0))
	if alcance <= 0.0 or largura <= 0.0:
		return

	# Expande no impacto, sustenta no limite e dissipa sem outra consulta de dano.
	var impulso: float = smoothstep(0.0, 0.035, tempo)
	var extensao: float = roundf(alcance * lerpf(0.78, 1.0, impulso))
	var espessura: float = roundf(largura * lerpf(0.78, 1.0, impulso))
	var alfa: float = 1.0 - smoothstep(0.115, DURACAO_PUNHO, tempo)
	if ataque_para_cima:
		draw_set_transform(origem, -PI * 0.5)
	else:
		draw_set_transform(origem, 0.0, Vector2(sentido_flash, 1))
	draw_texture_rect(textura, Rect2(0.0, -floorf(espessura * 0.5), extensao, espessura), false, Color(1, 1, 1, alfa))
	draw_set_transform(Vector2.ZERO)
