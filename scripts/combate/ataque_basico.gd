extends Node2D

## Independente do sistema futuro de equipamentos. Ataque permanente do jogador.
const PUNHO_NORMAL: Texture2D = preload("res://assets/combate/punho_digital.png")
const PUNHO_SYNTAX: Texture2D = preload("res://assets/combate/punho_digital_syntax.png")
const DURACAO_FLASH: float = 0.12
# Coordenadas da mao na pose voltada para a direita, relativas ao jogador.
const MAO_UPPERCUT: Array[Vector2] = [Vector2(35, 5), Vector2(45, -15), Vector2(39, -32), Vector2(41, -29)]
@export_range(1, 50, 1) var dano: int = 1
@export var alcance_horizontal: float = 100.0
@export var altura_ataque: float = 72.0
@export_range(0.05, 5.0, 0.05) var cooldown: float = 0.38
@export var alcance_vertical: float = 100.0
@export_range(0.0, 100.0, 1.0) var stack_reduzido_por_acerto: float = 10.0

var ataque_para_cima: bool = false
var jogador: Jogador
var recarga: float = 0.0
var flash_ataque: float = 0.0
var sentido_flash: float = 1.0
var largura_flash: float = 0.0
var altura_flash: float = 0.0
var aprimorado_flash: bool = false


func _ready() -> void:
	jogador = get_parent() as Jogador
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _physics_process(delta: float) -> void:
	recarga = maxf(0.0, recarga - delta)
	var estava_desenhando: bool = flash_ataque > 0.0
	flash_ataque = maxf(0.0, flash_ataque - delta)
	# Cliques no mapa M servem para arrastar, nunca para atacar.
	# A simulacao continua ativa enquanto o jogador consulta o mapa.
	var mapa_aberto: bool = not get_tree().get_nodes_in_group("mapa_exploracao_aberto").is_empty()
	if Input.is_action_just_pressed("ataque_basico") and recarga <= 0.0 and not mapa_aberto:
		_atacar()
	if estava_desenhando or flash_ataque > 0.0:
		queue_redraw()


func _atacar() -> void:
	if not is_instance_valid(jogador) or jogador.vida_atual <= 0 or jogador.dash_component.esta_dashing or jogador.esta_travado_por_overflow() or jogador.tempo_bloqueio_ataque > 0.0:
		return
	if jogador.usando_recovery_flask():
		return

	var patches: GerenciadorPatches = jogador.patches
	recarga = cooldown / (patches.multiplicador_ataque() if is_instance_valid(patches) else 1.0)
	flash_ataque = DURACAO_FLASH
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


func quadro_uppercut() -> int:
	var decorrido: float = DURACAO_FLASH - flash_ataque
	if decorrido < 0.020:
		return 0
	if decorrido < 0.040:
		return 1
	if decorrido < 0.080:
		return 2
	return 3


func _draw() -> void:
	if flash_ataque <= 0.0:
		return

	var textura: Texture2D = PUNHO_SYNTAX if aprimorado_flash else PUNHO_NORMAL
	if ataque_para_cima:
		_desenhar_punho_uppercut(textura)
		return
	var alcance: float = largura_flash
	if alcance <= 0.0:
		return

	# O mesmo desenho aponta para os tres lados e cresce dentro do alcance do golpe.
	var progresso: float = 1.0 - flash_ataque / DURACAO_FLASH
	var impulso: float = ease(clampf(progresso / 0.56, 0.0, 1.0), 0.38)
	var extensao: float = maxf(1.0, roundf(alcance * lerpf(0.55, 1.0, impulso)))
	var altura: float = maxf(1.0, roundf(minf(altura_ataque, textura.get_height()) * lerpf(0.72, 1.0, impulso)))
	var opacidade: float = 1.0 - smoothstep(0.55, 1.0, progresso)
	var origem_x: float = 40.0 if sentido_flash > 0.0 else 0.0
	draw_set_transform(Vector2(origem_x, 16), 0.0, Vector2(sentido_flash, 1))
	draw_texture_rect(textura, Rect2(0.0, -floorf(altura * 0.5), extensao, altura), false, Color(1, 1, 1, opacidade))
	draw_set_transform(Vector2.ZERO)


func _desenhar_punho_uppercut(textura: Texture2D) -> void:
	var quadro: int = quadro_uppercut()
	if quadro == 0:
		return
	var origem: Vector2 = MAO_UPPERCUT[quadro]
	origem.x = 20.0 + (origem.x - 20.0) * sentido_flash
	var alcance_visivel: float = origem.y - (4.0 - altura_flash)
	var largura_visivel: float = minf(textura.get_height(), altura_ataque - 2.0 * absf(origem.x - 20.0))
	if alcance_visivel <= 0.0 or largura_visivel <= 0.0:
		return
	var progresso: float = 1.0 - flash_ataque / DURACAO_FLASH
	var extensao: float = roundf(alcance_visivel * (0.65 if quadro == 1 else 1.0))
	var largura: float = roundf(largura_visivel * (0.80 if quadro == 1 else 1.0))
	var alfa: float = 1.0 - smoothstep(0.60, 1.0, progresso)
	draw_set_transform(origem, -PI * 0.5)
	draw_texture_rect(textura, Rect2(0.0, -floorf(largura * 0.5), extensao, largura), false, Color(1, 1, 1, alfa))
	draw_set_transform(Vector2.ZERO)
