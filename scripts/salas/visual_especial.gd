extends Node2D

const Materiais = preload("res://scripts/salas/visual_setor.gd")
const Fundos := {
	"inicio": [preload("res://assets/salas/especiais/inicio.png")],
	"breakpoint": [preload("res://assets/salas/especiais/breakpoint_1.png"), preload("res://assets/salas/especiais/breakpoint_2.png"), preload("res://assets/salas/especiais/breakpoint_3.png")],
	"exception": [preload("res://assets/salas/especiais/exception_1.png"), preload("res://assets/salas/especiais/exception_2.png"), preload("res://assets/salas/especiais/exception_3.png")],
	"boss1": [preload("res://assets/salas/especiais/boss_1.png")],
	"boss2": [preload("res://assets/salas/especiais/boss_2.png")],
	"boss3": [preload("res://assets/salas/especiais/boss_3.png")],
	"bloqueio_pulo": [preload("res://assets/salas/especiais/pulo_duplo.png")],
	"bloqueio_dash": [preload("res://assets/salas/especiais/dash.png")],
	"final": [preload("res://assets/salas/especiais/final.png")],
}
const ALTAR_RETURN = preload("res://assets/salas/especiais/altar_return.png")
const Terminais := [preload("res://assets/salas/especiais/terminal_1.png"), preload("res://assets/salas/especiais/terminal_2.png"), preload("res://assets/salas/especiais/terminal_3.png")]
const Altares := [preload("res://assets/salas/especiais/altar_1.png"), preload("res://assets/salas/especiais/altar_2.png"), preload("res://assets/salas/especiais/altar_3.png")]
const ESTRUTURAS_EXCEPTION = preload("res://assets/salas/especiais/estruturas_exception.png")

var _tipo: String
var _setor: int
var _mascara: int
var _cor: Color
var _tempo := 0.0
var _rotacao := 0.0
var _overclock := false
var _quadro_ambiental := 0
var _estado_exception := 0
var _status: Label
var _saida_esquerda_y := 493.0
var _saida_direita_y := 493.0


static func setor_da_sala(tipo: String, setor: int) -> int:
	match tipo:
		"inicio", "boss1", "bloqueio_pulo": return 1
		"boss2": return 2
		"boss3", "bloqueio_dash", "final": return 3
	return clampi(setor, 1, 3)


static func aplicar(sala: Node2D, tipo: String, setor: int, mascara: int) -> void:
	if not Fundos.has(tipo):
		return
	sala.get_node("Fundo").color = Color.TRANSPARENT
	sala.get_node("Decoracao").hide()
	criar_fundo(sala, tipo, setor, mascara)
	var grupos := [sala.get_node("Contorno"), sala.get_node("Plataformas")]
	if tipo == "bloqueio_pulo":
		grupos.append(sala.get_node("Fundo"))
		var espinhos := sala.get_node_or_null("Espinhos")
		if espinhos != null:
			espinhos.ambientar_espinhos(1)
	if tipo == "bloqueio_dash":
		var fundo_antigo := sala.get_node_or_null("Fundo/Visual")
		if fundo_antigo != null:
			fundo_antigo.hide()
	if tipo == "final":
		var altar := sala.get_node("Pontos/Altar") as Marker2D
		var sprite := dispositivo(sala.get_node("Conteudo"), ALTAR_RETURN, Vector2.ZERO)
		sprite.global_position = altar.global_position + Vector2(-51, -44)
	for grupo in grupos:
		for visual in grupo.find_children("Visual", "ColorRect", true, false):
			var nome := String(visual.get_parent().name)
			var perfil := 0
			if nome.begins_with("Piso") or nome == "BloqueioBaixo":
				perfil = 3
			elif nome.begins_with("Teto") or nome == "BloqueioCima":
				perfil = 2
			elif visual.size.y > visual.size.x:
				perfil = 1
			if tipo == "bloqueio_dash":
				var colisao := visual.get_parent().get_node_or_null("CollisionShape2D") as CollisionShape2D
				if colisao != null and colisao.shape is RectangleShape2D:
					var tamanho: Vector2 = colisao.shape.size
					visual.position = colisao.position - tamanho * 0.5
					visual.size = tamanho
			var setor_material := setor
			if (tipo == "bloqueio_pulo" and "2" in nome) or (tipo == "bloqueio_dash" and "Esq" in nome):
				setor_material = 2
			vestir_superficie(visual, setor_material, perfil, nome == "ComportaGrapple" or nome == "Divisor")
	for terminal in sala.get_node("Conteudo").get_children():
		if terminal.has_method("ambientar_terminal"):
			terminal.ambientar_terminal(setor, tipo == "breakpoint")


static func criar_fundo(arena: Node2D, tipo: String, setor: int, mascara: int = 0) -> Node2D:
	var ambiente := new()
	ambiente.name = "AmbienteEspecial"
	ambiente._tipo = tipo
	ambiente._setor = setor
	ambiente._mascara = mascara
	ambiente._cor = Materiais.PALETAS[setor - 1][6]
	if tipo == "bloqueio_pulo":
		ambiente._saida_direita_y = 48.0
	elif tipo == "bloqueio_dash" and arena.scene_file_path.get_file() == "sala_17.tscn":
		ambiente._saida_esquerda_y = 423.0
		ambiente._saida_direita_y = 49.0
	arena.add_child(ambiente)
	return ambiente


static func espinhos_do_poco(area: Area2D, altura: int, face_direita: bool) -> void:
	var textura := preload("res://assets/salas/espinhos/infraestrutura.png")
	for y in range(0, altura, 25):
		var sprite := Sprite2D.new()
		sprite.texture = textura
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite.region_enabled = true
		sprite.region_rect = Rect2(0, 0, mini(25, altura - y), 14)
		sprite.rotation = PI * 0.5 if face_direita else -PI * 0.5
		sprite.position = Vector2(7, y + sprite.region_rect.size.x * 0.5)
		area.add_child(sprite)


static func vestir_superficie(visual: ColorRect, setor: int, perfil: int, bloqueio := false) -> void:
	var paleta: Array = Materiais.PALETAS[setor - 1]
	var material := ShaderMaterial.new()
	material.shader = Materiais.SUPERFICIE
	material.set_shader_parameter("dimensoes", visual.size)
	material.set_shader_parameter("setor", setor)
	material.set_shader_parameter("perfil", perfil)
	material.set_shader_parameter("estrutura", bloqueio)
	material.set_shader_parameter("metal", paleta[3])
	material.set_shader_parameter("sombra", paleta[4])
	material.set_shader_parameter("luz", paleta[5])
	var energia: Color = paleta[6]
	material.set_shader_parameter("energia", energia.lerp(Color("#ff526f"), 0.60) if bloqueio else energia)
	visual.material = material
	visual.color = Color.WHITE


static func superficie(pai: Node2D, origem: Vector2, tamanho: Vector2, setor: int, perfil: int, bloqueio := false) -> void:
	var visual := ColorRect.new()
	visual.name = "Visual"
	visual.position = origem
	visual.size = tamanho
	visual.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vestir_superficie(visual, setor, perfil, bloqueio)
	pai.add_child(visual)


static func dispositivo(pai: Node2D, textura: Texture2D, origem: Vector2) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.texture = textura
	sprite.centered = false
	sprite.position = origem
	sprite.scale = Vector2(2, 2)
	pai.add_child(sprite)
	return sprite


static func estrutura_exception(pai: Node2D, tamanho: Vector2, setor: int, porta: bool) -> void:
	var textura := AtlasTexture.new()
	textura.atlas = ESTRUTURAS_EXCEPTION
	var origem := Vector2(120 + (setor - 1) * 10, 0) if porta else Vector2(0, (setor - 1) * 16 + (8 if tamanho.x == 210 else 0))
	textura.region = Rect2(origem, tamanho * 0.5)
	textura.filter_clip = true
	var sprite := dispositivo(pai, textura, -tamanho * 0.5)
	sprite.name = "Visual"


func _ready() -> void:
	z_index = -2
	process_mode = Node.PROCESS_MODE_PAUSABLE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var variantes: Array = Fundos[_tipo]
	dispositivo(self, variantes[0 if variantes.size() == 1 else _setor - 1], Vector2.ZERO)
	# As marcas são desenhadas acima do fundo e abaixo das superfícies físicas.
	var detalhes := Node2D.new()
	detalhes.draw.connect(_desenhar_detalhes.bind(detalhes))
	add_child(detalhes)
	_detalhes = detalhes
	match _tipo:
		"inicio":
			_texto(Vector2(356, 188), "boot.exe", 32, Color("#85f5f3"))
			_texto(Vector2(356, 259), "> Inicializando…\n> Sistema: STACK OVERFLOW\n> Status: ERRO", 22, Color("#80cfdb"))
			_texto(Vector2(356, 358), "> despertar()", 25, Color("#ed83bd"))
		"breakpoint":
			_texto(Vector2(402, 191), "// BREAKPOINT", 26, Color("#91e8df"))
			_texto(Vector2(402, 237), "EXECUÇÃO PAUSADA", 18, Color("#9cb5bc"))
			_texto(Vector2(402, 281), "[G] Recuperar HP\n[H] Viajar", 25, Color("#a5f8e3"))
		"exception":
			_status = _texto(Vector2(332, 163) if _setor == 1 else (Vector2(403, 184) if _setor == 2 else Vector2(442, 461)), "", 19, _cor)
			exception_estado(0)
		"boss3":
			_texto(Vector2(274, 166), "ANÁLISE DE ALGORITMOS", 26, Color("#d69cd9"))
			_texto(Vector2(278, 215), "O(1)\nO(log n)\nO(n)\nO(n log n)\nO(n²)\nO(2ⁿ)", 18, Color("#b4accc"))
			_texto(Vector2(422, 395), "Bubble Sort (pior caso)   Tempo O(n²)   Espaço auxiliar O(1)", 14, Color("#ad8ab5"))
			_texto(Vector2(771, 213), "CUSTO × n", 15, Color("#b4accc"))
		"final":
			_texto(Vector2(241, 225), "Return();", 64, Color("#a7f6ff"))
			_status = _texto(Vector2(244, 326), "// AWAITING RETURN", 19, Color("#9b8fbf"))
	set_process(_tipo != "boss1" and _tipo != "boss3")


var _detalhes: Node2D


func _texto(origem: Vector2, mensagem: String, tamanho: int, cor: Color) -> Label:
	var rotulo := Label.new()
	var fonte := SystemFont.new()
	fonte.font_names = PackedStringArray(["Consolas", "DejaVu Sans Mono", "monospace"])
	rotulo.add_theme_font_override("font", fonte)
	rotulo.add_theme_color_override("font_color", cor)
	rotulo.add_theme_font_size_override("font_size", tamanho)
	rotulo.position = origem
	rotulo.text = mensagem
	rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rotulo)
	return rotulo


func exception_estado(estado: int) -> void:
	_estado_exception = estado
	if _status == null or not is_instance_valid(_status):
		return
	var titulo: String = ["TRACE ANALYSIS", "EXCEPTION CONTAINMENT", "NÚCLEO DE ANOMALIAS"][_setor - 1]
	var estado_texto: String = ["PRONTO", "COMBATE", "ESTABILIZANDO", "ESTÁVEL", "FALHA"][estado]
	_status.text = "%s  /  %s" % [titulo, estado_texto] if _setor != 2 else "%s\n%s" % [titulo, estado_texto]
	_status.modulate = Color("#a7ffe2") if estado == 2 or estado == 3 else Color.WHITE
	_detalhes.queue_redraw()


func definir_fase(fase: int) -> void:
	_overclock = fase == 2


func concluir_execucao() -> void:
	_status.text = "// EXECUTION COMPLETE"
	_status.modulate = Color("#a9ffdf")


func _process(delta: float) -> void:
	_tempo += delta
	_rotacao = fposmod(_rotacao + delta * (0.88 if _overclock else 0.36), TAU)
	var quadro := floori(_tempo * 12.0)
	if quadro != _quadro_ambiental:
		_quadro_ambiental = quadro
		_detalhes.queue_redraw()


func _desenhar_detalhes(tela: Node2D) -> void:
	for lado in [-1, 1]:
		var bit := 1 if lado < 0 else 2
		if (_mascara & bit) != 0:
			var x := 28 if lado < 0 else 1124
			var y := _saida_esquerda_y if lado < 0 else _saida_direita_y
			var pontos := PackedVector2Array([Vector2(x, y), Vector2(x + lado * -18, y), Vector2(x + lado * -32, y + 14), Vector2(x + lado * -32, y + 99)])
			tela.draw_polyline(pontos, Color("#101725"), 11.0)
			tela.draw_polyline(pontos, _cor.darkened(0.18), 4.0)
	for bit in [4, 8]:
		if (_mascara & bit) != 0:
			var y := 27 if bit == 4 else 597
			for x in [502, 643]:
				tela.draw_rect(Rect2(x, y, 8, 5), _cor)
	var tempo := _quadro_ambiental / 12.0
	match _tipo:
		"inicio":
			if floori(tempo * 2.0) % 2 == 0:
				tela.draw_rect(Rect2(571, 380, 14, 4), Color("#ff9dd5"))
			for i in 8:
				var y := 186 + (i * 23 + _quadro_ambiental * 2) % 252
				tela.draw_rect(Rect2(129 + 888 * (i % 2), y, 4, 3), _cor.darkened(0.22))
		"breakpoint":
			var pulso := 0.55 + sin(tempo * 2.4) * 0.09
			for x in [467, 486, 647, 666]:
				tela.draw_rect(Rect2(x, 550, 9, 3), Color("#6bebbe").darkened(pulso))
		"exception":
			_desenhar_exception(tela, tempo)
		"boss2":
			_desenhar_processador(tela, tempo)
		"boss3":
			_desenhar_algoritmos(tela)
		"bloqueio_pulo":
			for i in range(7):
				var y := 133 + (_quadro_ambiental * 3 + i * 47) % 360
				tela.draw_rect(Rect2(113 + i * 147, y, 8, 3), Color("#62dce4"))
		"bloqueio_dash":
			for i in range(24):
				var pos := Vector2(162 + (i * 117) % 912, 636 - (_quadro_ambiental * (2 + i % 3) + 29 * i) % 109)
				var cor := Color("#b4498f") if i % 3 == 0 else Color("#643253")
				tela.draw_rect(Rect2(pos, Vector2(3 + i % 7, 3)), cor)
		"final":
			tela.draw_rect(Rect2(246, 362, 42 + (_quadro_ambiental % 20) * 3, 3), Color("#62a8ca"))


func _desenhar_exception(tela: Node2D, tempo: float) -> void:
	var cor := _cor
	match _estado_exception:
		1: cor = _cor.lightened(0.25)
		2, 3: cor = Color("#81ecc4")
		4: cor = Color("#aa475d")
	if _setor != 3:
		for i in 7:
			var x := 410 + i * 44
			var ativo := _estado_exception == 1 and (i + (_quadro_ambiental >> 1)) % 7 < 4
			tela.draw_rect(Rect2(x, 400, 30, 3), cor.darkened(0.18 if ativo else 0.57))
		return
	var centro := Vector2(576, 308)
	var intensidade := 0.63 if _estado_exception == 1 else 0.38
	var brilho := cor.lerp(Color("#f4c6fa"), intensidade + sin(tempo * 2.4) * 0.05)
	var vertices := PackedVector2Array([Vector2(0, -65), Vector2(56, -34), Vector2(56, 32), Vector2(0, 66), Vector2(-56, 32), Vector2(-56, -34), Vector2(0, -65)])
	for i in vertices.size():
		vertices[i] += centro
	tela.draw_colored_polygon(vertices.slice(0, 6), Color(cor, 0.12))
	tela.draw_polyline(vertices, brilho, 3)
	for ponto in [Vector2(-56, -34), Vector2(56, -34), Vector2(0, 66)]:
		tela.draw_line(centro, centro + ponto, brilho, 3)
	for i in 7:
		var velocidade := 0.46 if _estado_exception == 1 else 0.19
		var angulo := tempo * velocidade * (-1 if _estado_exception == 3 else 1) + i * TAU / 7
		tela.draw_arc(centro, 159, angulo, angulo + 0.19, 12, cor, 3)
		var pos := (centro + Vector2.from_angle(-angulo * 0.84) * (92 + (i % 3) * 13)).snapped(Vector2(2, 2))
		tela.draw_rect(Rect2(pos, Vector2(5, 3)), cor.darkened(0.20))


func _desenhar_processador(tela: Node2D, tempo: float) -> void:
	for x in [310, 842]:
		var centro := Vector2(x, 288)
		for i in 7:
			var angulo := i * TAU / 7 + _rotacao
			var pontos := PackedVector2Array()
			for ponto in [Vector2(7, 0), Vector2(48, -12), Vector2(92, 3), Vector2(87, 25), Vector2(70, 37), Vector2(32, 23), Vector2(8, 13)]:
				pontos.append((centro + ponto.rotated(angulo)).snapped(Vector2(2, 2)))
			tela.draw_colored_polygon(pontos, Color("#624239"))
			tela.draw_line(pontos[2], pontos[3], Color("#b5734b"), 3)
		tela.draw_circle(centro, 19, Color("#1f1722"))
		tela.draw_circle(centro, 11, Color("#96582d"))
		tela.draw_rect(Rect2(centro - Vector2(3, 3), Vector2(6, 6)), _cor)
	var luz := Color("#f4a25e").darkened((0.24 if _overclock else 0.57) + sin(tempo * 2.3) * 0.07)
	tela.draw_rect(Rect2(544, 276, 64, 45), luz, false, 3)
	for i in 3:
		var avanco := fposmod(tempo * (90.0 if _overclock else 60.0) + i * 41, 104.0)
		for lado in [-1, 1]:
			var deslocamento := minf(avanco, 53.0)
			var pos := Vector2(576 + lado * (95.0 + deslocamento), 432.0 + deslocamento + maxf(0, avanco - 53))
			tela.draw_rect(Rect2(pos.snapped(Vector2(2, 2)), Vector2(6, 3)), luz)


func _desenhar_algoritmos(tela: Node2D) -> void:
	var arvore := [Vector2(478, 225), Vector2(437, 270), Vector2(519, 270), Vector2(418, 315), Vector2(456, 315), Vector2(500, 315), Vector2(538, 315)]
	for i in range(1, arvore.size()):
		tela.draw_line(arvore[floori((i - 1) / 2.0)], arvore[i], Color("#92729e"), 2)
	for ponto in arvore:
		tela.draw_circle(ponto, 7, Color("#bd8ac8"))
		tela.draw_circle(ponto, 5, Color("#212039"))
	var grafo := [Vector2(592, 245), Vector2(651, 224), Vector2(699, 259), Vector2(684, 310), Vector2(620, 323), Vector2(644, 272)]
	for aresta in [[0,1], [1,2], [2,3], [3,4], [4,0], [0,5], [2,5], [4,5], [1,5]]:
		tela.draw_line(grafo[aresta[0]], grafo[aresta[1]], Color("#947eaa"), 2)
	for ponto in grafo:
		tela.draw_circle(ponto, 6, Color("#bda1d4"))
		tela.draw_circle(ponto, 4, Color("#292037"))
	var origem := Vector2(758, 368)
	tela.draw_polyline(PackedVector2Array([origem + Vector2(0, -122), origem, origem + Vector2(124, 0)]), Color("#988aab"), 2)
	var cores := [Color("#a19ba9"), Color("#5aa3bd"), Color("#5989a8"), Color("#d970bd")]
	for curva in 4:
		var pontos := PackedVector2Array()
		# n de 1 a 10; todas as funções compartilham a mesma escala vertical.
		for i in range(1, 31):
			var n := 1.0 + 9.0 * (i - 1) / 29.0
			var valores := [1.0, log(n) / log(2.0), n, n * n]
			pontos.append((origem + Vector2(12.7 * (n - 1), -2.0 - 1.14 * valores[curva])).round())
		tela.draw_polyline(pontos, cores[curva], 2)
