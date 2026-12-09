extends InimigoBase

## Filho fraco de Fork Bomb. Nao gera itens nem cria novos processos.
const DURACAO_SAIDA_VISUAL: float = 0.20
const DESLOCAMENTO_SAIDA_VISUAL: float = 15.0

var _idade_visual: float = 0.0
var _recarga_contato_isca: float = 0.0
@onready var _offset_visual_y: float = $Visual.offset.y


func _ready() -> void:
	chance_drop_percentual = 0
	super._ready()
	_atualizar_saida_visual($Visual)


func _physics_process(delta: float) -> void:
	_recarga_contato_isca = maxf(0.0, _recarga_contato_isca - delta)
	super._physics_process(delta)
	if encerrado:
		return
	_idade_visual += delta
	var sprite: VisualInimigo = $Visual
	_atualizar_saida_visual(sprite)
	sprite.flip_h = direcao < 0.0
	if tempo_flash > 0.0:
		sprite.posar(4, Color(1.5, 0.88, 1.05))
	elif _idade_visual < DURACAO_SAIDA_VISUAL:
		sprite.posar(0, Color(1.13, 0.95, 1.07, lerpf(0.55, 1.0, _idade_visual / DURACAO_SAIDA_VISUAL)))
	elif absf(velocity.x) > 2.0:
		sprite.posar(2 + int(_idade_visual * 14.0) % 2)
	else:
		sprite.posar(1)


func _atualizar_saida_visual(sprite: VisualInimigo) -> void:
	# A arte sai pela escotilha ampliada. A posicao de colisao continua igual.
	var restante: float = maxf(0.0, 1.0 - _idade_visual / DURACAO_SAIDA_VISUAL)
	sprite.offset.y = _offset_visual_y
	if not is_on_floor():
		sprite.offset.y += DESLOCAMENTO_SAIDA_VISUAL * restante / sprite.scale.y


func _pensar(_delta: float) -> void:
	# Sempre persegue, sem patrulha; 1HP e dano por contato.
	var alvo: Node2D = _alvo_da_ia()
	if not is_instance_valid(alvo) or (alvo == jogador and jogador.vida_atual <= 0):
		velocity.x = 0.0
		return
	var dist: float = alvo.global_position.x - global_position.x
	if alvo != jogador and _recarga_contato_isca <= 0.0 and global_position.distance_to(alvo.global_position) < 24.0:
		if _ferir_alvo(alvo):
			_recarga_contato_isca = jogador.duracao_iframes
	direcao = signf(dist) if absf(dist) > 3.0 else direcao
	velocity.x = direcao * velocidade if _pode_caminhar(direcao) else 0.0


func _iniciar_ataque() -> void:
	pass
