extends Node2D

const CORPO = preload("res://assets/bosses/boss_1/professor.png")
const ESTACAO = preload("res://assets/bosses/boss_1/estacao.png")
const MESA = preload("res://assets/bosses/boss_1/mesa.png")
const ESCUDO = preload("res://assets/bosses/boss_1/escudo.png")
const QUADRO := Vector2(160, 200)
const ESCALA_ENCONTRO: float = 1.15
const PIVO_PISO: float = 45.0
const MARGEM_PAREDE: float = 5.0
const FPS_DIGITACAO := [22.0, 28.0]
const CIANO := Color("#57e2ff")
const MAGENTA := Color("#ff56c7")

var quadro: int = 0
var protegido: bool = true
var digitando: bool = true
var fase: int = 1
var colapso: float = 0.0
var bloqueio: float = 0.0
var ponto_bloqueio: Vector2 = Vector2(-46,-14)
var comando: float = 0.0
var fase_flash: float = 0.0
var horas: float = 0.0
var _digitos: float = 0.0
var _exposicao: float = 0.0
var _rearme: float = 0.0
var _impacto: float = 0.0
var _interrompido: bool = false
var _ferido: float = 0.0
var _derrota: float = -1.0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func enquadrar(parede_esquerda: float, parede_direita: float) -> void:
	scale = Vector2.ONE * ESCALA_ENCONTRO
	var chefe: Vector2 = get_parent().global_position
	var folga: float = ESCUDO.get_width() * 0.5 * ESCALA_ENCONTRO + MARGEM_PAREDE
	var x: float = clampf(chefe.x, parede_esquerda + folga, parede_direita - folga)
	# Compensa o aumento em torno da linha dos pes, sem mover o corpo fisico.
	global_position = Vector2(x, chefe.y + PIVO_PISO * (1.0 - ESCALA_ENCONTRO))


func apresentar(delta: float, ativo: bool, impacto: float, cancelado: bool, fase_atual: int, dano: float, aviso: bool) -> void:
	fase = fase_atual
	horas += delta
	comando = maxf(0.0, comando - delta)
	bloqueio = maxf(0.0, bloqueio - delta)
	fase_flash = maxf(0.0, fase_flash - delta)
	colapso = maxf(0.0, colapso - delta)
	_rearme = maxf(0.0, _rearme - delta)
	if protegido and not ativo:
		_exposicao = 0.0
		colapso = 0.22
	elif not protegido and ativo:
		_rearme = 0.24
	protegido = ativo
	_impacto = impacto
	_interrompido = cancelado
	_ferido = dano
	digitando = protegido and not _interrompido and _impacto <= 0.0
	if digitando:
		var ritmo: float = FPS_DIGITACAO[fase - 1] * (1.25 if aviso or comando > 0.0 else 1.0)
		_digitos = fposmod(_digitos + delta * ritmo, 10.0)
		quadro = floori(_digitos) if _rearme < 0.13 else 10
	elif protegido:
		quadro = 10
	else:
		_exposicao += delta
		if dano > 0.0:
			quadro = 12
		elif _exposicao < 0.09:
			quadro = 10
		elif _exposicao < 0.17:
			quadro = 11
		else:
			quadro = 14 + floori((_exposicao - 0.17) * 7.0) % 6
	queue_redraw()


func encerrar() -> void:
	_derrota = 0.0
	digitando = false
	protegido = false
	colapso = 0.0
	quadro = 13
	queue_redraw()


func _process(delta: float) -> void:
	if _derrota < 0.0:
		return
	_derrota += delta
	if _derrota >= 0.94:
		queue_free()
	else:
		queue_redraw()


func _draw() -> void:
	var dissipando: float = smoothstep(0.13, 0.94, _derrota)
	var cor := Color(1, 1, 1, 1.0 - dissipando)
	_camada(ESTACAO, Rect2(-66,-57,132,102), Rect2(Vector2.ZERO, ESTACAO.get_size()), cor, dissipando)
	_telas(cor.a)
	var recorte := Rect2(Vector2(quadro % 5, floori(float(quadro) / 5.0)) * QUADRO, QUADRO)
	var brilho_dano: float = minf(0.12, _ferido) if quadro == 12 else 0.0
	_camada(CORPO, Rect2(-40,-50,80,100), recorte, Color(1 + brilho_dano, 1, 1, cor.a), dissipando)
	_camada(MESA, Rect2(-63,-1,126,46), Rect2(Vector2.ZERO, MESA.get_size()), cor, dissipando)
	_teclado()
	if protegido:
		_desenhar_escudo()
	elif colapso > 0.0:
		_pixels(Vector2(0,5), 66.0, 52.0, CIANO, colapso * 2.8, 14)
	if dissipando > 0.0:
		_pixels(Vector2(0,3), 62 + dissipando * 22, 61, MAGENTA, sin(dissipando * PI), 25)


func _camada(textura: Texture2D, destino: Rect2, fonte: Rect2, cor: Color, dissipando: float) -> void:
	if dissipando <= 0.0:
		draw_texture_rect_region(textura, destino, fonte, cor)
		return
	for i in 14:
		var fatia: float = float(i) / 14.0
		var fatia_fonte := Rect2(fonte.position + Vector2(0, fonte.size.y * fatia), Vector2(fonte.size.x, fonte.size.y / 14.0))
		var desvio: float = roundf(sin(i * 9.0) * dissipando * 17.0)
		var fatia_destino := Rect2(destino.position + Vector2(desvio, destino.size.y * fatia), Vector2(destino.size.x, destino.size.y / 14.0))
		draw_texture_rect_region(textura, fatia_destino, fatia_fonte, cor)


func _telas(visibilidade: float) -> void:
	for lado in [-1,1]:
		var x: float = -61.0 if lado < 0 else 23.0
		var cor: Color = MAGENTA if fase == 2 and lado > 0 else CIANO
		var erro: bool = _impacto > 0.0 or _interrompido or _derrota >= 0.0
		var atividade: float = 0.75 if digitando else 0.37
		var brilho: float = maxf(comando * 2.0, fase_flash * 1.5)
		var rolagem: int = floori(_digitos * (1.0 if fase == 1 else 1.4))
		for i in (6 if fase == 2 else 5):
			var linha: int = i + rolagem
			var y: float = -48.0 + i * 3.0
			var indentacao: float = posmod(linha * 3, 7)
			var largura: float = 7 + posmod(linha * 13 + lado * 17, 20)
			draw_rect(Rect2(x + indentacao, y, largura, 1), Color(cor if linha % 3 else MAGENTA, visibilidade * minf(1.0, atividade + brilho)))
		if erro:
			draw_rect(Rect2(x,-43,34,6), Color("#481b42", visibilidade))
			draw_string(ThemeDB.fallback_font, Vector2(x+3,-38), "ERR", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#ffc5ef", visibilidade))
		elif comando > 0.0:
			draw_rect(Rect2(x,-41,34,4), Color(cor, comando * 1.8))


func _teclado() -> void:
	if not digitando:
		return
	for i in 6:
		var x: float = -18 + posmod(quadro * 7 + i * 13, 36)
		var y: float = posmod(quadro + i, 4) + 1
		draw_rect(Rect2(x,y,2 + i % 2,1), Color(CIANO if i % 2 else MAGENTA, 0.58 + minf(0.4, comando * 2)))


func _desenhar_escudo() -> void:
	var intensidade: float = 0.90 + 0.10 * sin(horas * (5.0 if fase == 1 else 9.0))
	if _impacto > 0.0:
		intensidade *= 0.87 + 0.12 * sin(horas * 24.0)
	draw_texture(ESCUDO, Vector2(-73,-77), Color(1.0, 1.0, 1.0, intensidade))
	if bloqueio > 0.0:
		var centro: Vector2 = ponto_bloqueio
		draw_arc(centro, 17, 0.0, TAU, 7, Color(CIANO, bloqueio * 3.3), 2.0)
		_pixels(centro, 26, 24, CIANO, bloqueio * 2.9, 12)
	if _impacto > 0.0 or _rearme > 0.0:
		_pixels(Vector2(0,0), 66.0, 43.0, MAGENTA, maxf(_rearme * 2.7, _impacto * 0.36), 11)


func _pixels(centro: Vector2, largura: float, altura: float, cor: Color, alfa: float, total: int) -> void:
	var tempo: int = floori(horas * 24.0 + maxf(0.0,_derrota) * 50.0)
	for i in total:
		var x: float = (float(posmod(i * 17 + tempo * 3, 47)) / 46.0 * 2.0 - 1.0) * largura
		var y: float = (float(posmod(i * 23 + tempo * 5, 43)) / 42.0 * 2.0 - 1.0) * altura
		draw_rect(Rect2((centro + Vector2(x,y)).round(), Vector2(2+i%4,1)), Color(cor if i % 3 else CIANO, clampf(alfa,0.0,1.0)))
