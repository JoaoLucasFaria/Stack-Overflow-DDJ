extends Node2D

const SUPERFICIE = preload("res://scripts/salas/superficie_setor.gdshader")
# Fundo, estrutura distante, painel próximo, metal, sombra, borda e energia.
const PALETAS := [
	[Color("#101d2c"), Color("#192c40"), Color("#233c50"), Color("#36556a"), Color("#101c2b"), Color("#759aaf"), Color("#36cbd1")],
	[Color("#211822"), Color("#35242a"), Color("#493331"), Color("#694b42"), Color("#291c25"), Color("#be8a66"), Color("#f2a14c")],
	[Color("#170f24"), Color("#291937"), Color("#392346"), Color("#563864"), Color("#221426"), Color("#a37ba9"), Color("#de69cb")]
]

# Pontos de conexão no verso das plataformas, em coordenadas da sala.
var _conexoes: Array[Rect2] = []
var _setor: int
var _modelo: String
var _tamanho: Vector2
var _paleta: Array
var _fundo: Color
var _distante: Color
var _proximo: Color
var _metal: Color
var _energia: Color

static func aplicar(sala: Node2D, setor: int) -> void:
	var modelo := sala.scene_file_path.get_file().get_basename()
	if setor < 1 or setor > 3:
		return
	var fundo := sala.get_node_or_null("Fundo") as ColorRect
	if fundo == null:
		return
	var visual := new()
	visual.name = "AmbienteSetor"
	visual.z_index = -2
	visual.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visual._setor = setor
	visual._modelo = modelo
	visual._tamanho = fundo.size
	visual._paleta = PALETAS[setor - 1]
	visual._fundo = visual._paleta[0]
	visual._distante = visual._paleta[1]
	visual._proximo = visual._paleta[2]
	visual._metal = visual._paleta[3]
	visual._energia = visual._paleta[6]
	# O Fundo pode conter objetos de gameplay, como o Data Cache da sala 24.
	fundo.color = Color.TRANSPARENT
	sala.add_child(visual)
	for area in sala.find_children("*", "Area2D", true, false):
		if area.has_method("ambientar_espinhos"):
			area.ambientar_espinhos(setor)
	for caminho in ["Contorno", "Plataformas"]:
		var grupo := sala.get_node_or_null(caminho)
		if grupo == null:
			continue
		for no in grupo.find_children("Visual", "ColorRect", true, false):
			visual._vestir_superficie(no)
	var decoracao := sala.get_node_or_null("Decoracao")
	if decoracao != null:
		for no in decoracao.get_children():
			if no is ColorRect:
				visual._colorir_decoracao(no)

func _vestir_superficie(retangulo: ColorRect) -> void:
	var rotulo := String(retangulo.get_parent().name)
	var destaque := false
	match _modelo:
		"sala_12": destaque = rotulo.begins_with("PlatTopo") or rotulo.begins_with("PlatEntrada")
		"sala_13": destaque = rotulo.begins_with("Barreira")
		"sala_14": destaque = rotulo == "PlatAcessoTeto"
		"sala_15": destaque = rotulo.begins_with("PlatSubida") or rotulo == "PlatCentroMeio"
		"sala_22": destaque = rotulo == "PisoDataCache" or rotulo == "TetoCaixa"
	if destaque:
		_conexoes.append(get_global_transform().affine_inverse() * retangulo.get_global_rect())
	var perfil := 0
	if rotulo.begins_with("Teto"):
		perfil = 2
	elif rotulo.begins_with("Piso"):
		perfil = 3
	elif retangulo.size.y > retangulo.size.x:
		perfil = 1
	var material_setor := ShaderMaterial.new()
	material_setor.shader = SUPERFICIE
	material_setor.set_shader_parameter("dimensoes", retangulo.size)
	material_setor.set_shader_parameter("setor", _setor)
	material_setor.set_shader_parameter("perfil", perfil)
	material_setor.set_shader_parameter("metal", _metal)
	material_setor.set_shader_parameter("sombra", _paleta[4])
	material_setor.set_shader_parameter("luz", _paleta[5])
	material_setor.set_shader_parameter("energia", _energia)
	var estrutura := (_modelo == "sala_03" and "Candelabro" in rotulo) or "Firewall" in rotulo or "Piramide" in rotulo or "Orbita" in rotulo
	material_setor.set_shader_parameter("estrutura", estrutura or destaque)
	retangulo.material = material_setor

func _colorir_decoracao(retangulo: ColorRect) -> void:
	var rotulo := String(retangulo.name)
	var cor := _proximo
	if rotulo.begins_with("Borda"):
		cor = _metal.lerp(_energia, 0.22)
	elif rotulo.begins_with("Chama"):
		cor = _energia.lerp(Color.WHITE, 0.18)
	elif rotulo.begins_with("Vela") or rotulo.begins_with("Filete"):
		cor = _metal.lerp(_energia, 0.31)
	elif _modelo == "sala_24" and (rotulo.begins_with("Olho") or rotulo.begins_with("Nariz")):
		# As órbitas novas ocupam a mesma região, atrás das plataformas.
		retangulo.color = Color.TRANSPARENT
		return
	elif rotulo.begins_with("Dente"):
		cor = _metal
	cor.a = retangulo.color.a
	retangulo.color = cor

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, _tamanho), _fundo)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(_modelo)
	_estrutura_distante(rng)
	_modulos_proximos(rng)
	for area in _conexoes:
		_suportes(area)
	match _modelo:
		"sala_03": _distribuidor()
		"sala_18": _firewall()
		"sala_19": _monumento()
		"sala_24": _memoria_caveira()

func _suportes(area: Rect2) -> void:
	# Trilhas duplas saem das extremidades da peça e terminam em conectores.
	var vertical := area.size.y > area.size.x
	var eixo := Vector2.DOWN if vertical else Vector2.RIGHT
	var normal := Vector2.RIGHT if vertical else Vector2.DOWN
	if area.get_center().dot(normal) > _tamanho.dot(normal) * 0.5:
		normal = -normal
	for lado: int in [-1, 1]:
		var inicio := area.get_center() + eixo * lado * area.size.dot(eixo) * 0.36
		var curva := inicio + normal * (area.size.dot(normal) * 0.5 + 18.0)
		var fim := curva + normal * 22.0 - eixo * lado * 22.0
		var linha := PackedVector2Array([inicio, curva, fim])
		draw_polyline(linha, _distante, 12.0)
		draw_polyline(linha, _metal, 4.0)
		_painel(Rect2(fim - Vector2(8, 8), Vector2(16, 16)), _distante, _metal)
		draw_rect(Rect2(fim - Vector2(3, 3), Vector2(6, 6)), _energia.lerp(_fundo, 0.45))


func _estrutura_distante(rng: RandomNumberGenerator) -> void:
	for x in range(44, int(_tamanho.x) - 64, 130):
		var y := rng.randi_range(64, 172)
		var altura := _tamanho.y - y - 64.0
		_retangulo(x, y, 94, altura, _distante.darkened(0.25))
		_retangulo(x, y, 4, altura, _distante)
		_retangulo(x + 88, y + 18, 4, altura - 18, _distante.lightened(0.06))
		for r in range(y + 26, int(_tamanho.y) - 80, 28):
			_retangulo(x + 12, r, 67, 2, _distante)
			_retangulo(x + 68, r + 5, 5, 3, _proximo)
	for y in [47, 516]:
		_retangulo(26, y, _tamanho.x - 52, 13, _distante)
		_retangulo(26, y + 2, _tamanho.x - 52, 2, _proximo)
		for x in range(39, int(_tamanho.x) - 32, 96):
			_retangulo(x, y + 7, 28, 3, _fundo)

func _modulos_proximos(rng: RandomNumberGenerator) -> void:
	for i in 5:
		var x := 73 + i * 217 + rng.randi_range(-18, 18)
		var y := 78 + rng.randi_range(0, 46)
		var base := Vector2(x, y)
		match _setor:
			1:
				_servidor(base)
				_trilha(base + Vector2(14, 151), PackedVector2Array([Vector2(0, 0), Vector2(0, 38), Vector2(24, 62), Vector2(64, 62), Vector2(81, 79)]), _proximo)
			2:
				_ventoinha(base + Vector2(62, 58), 48)
				_dissipador(Rect2(base + Vector2(0, 135), Vector2(126, 91)))
			3:
				_memoria(base, 125)
				_memoria(base + Vector2(18, 104), 95)
				_trilha(base + Vector2(10, 66), PackedVector2Array([Vector2.ZERO, Vector2(0, 62), Vector2(26, 88), Vector2(51, 88)]), _proximo)
		_conduite(base.x + 18, 428 + rng.randi_range(-23, 23))

func _servidor(origem: Vector2) -> void:
	_painel(Rect2(origem, Vector2(96, 155)), _distante, _proximo)
	_retangulo(origem.x + 12, origem.y + 12, 72, 14, _fundo)
	for i in 5:
		var y := origem.y + 35 + i * 21
		_retangulo(origem.x + 11, y, 74, 15, _fundo)
		_retangulo(origem.x + 13, y + 2, 68, 2, _proximo)
		_retangulo(origem.x + 19, y + 7, 34, 2, _distante)
		_retangulo(origem.x + 68, y + 6, 4, 3, _proximo.lerp(_energia, 0.45))
		_retangulo(origem.x + 76, y + 6, 3, 3, _metal)

func _ventoinha(centro: Vector2, raio: float) -> void:
	var borda := _octogono(centro, raio + 9)
	draw_colored_polygon(borda, _proximo)
	draw_colored_polygon(_octogono(centro, raio + 5), _fundo)
	draw_colored_polygon(_octogono(centro, raio), _distante)
	for i in 6:
		var angulo := i * TAU / 6.0
		var pa := PackedVector2Array()
		for ponto in [Vector2(5, 4), Vector2(raio - 20, 8), Vector2(raio - 7, 20), Vector2(raio - 8, 28), Vector2(raio - 17, 32), Vector2(7, 16)]:
			pa.append((centro + ponto.rotated(angulo)).round())
		draw_colored_polygon(pa, _proximo)
	draw_colored_polygon(_octogono(centro, 14), _metal.darkened(0.24))
	draw_colored_polygon(_octogono(centro, 8), _fundo)
	_retangulo(centro.x - 2, centro.y - 2, 4, 4, _metal)

func _dissipador(area: Rect2) -> void:
	_painel(area, _distante, _proximo)
	for x in range(9, int(area.size.x) - 8, 9):
		_retangulo(area.position.x + x, area.position.y + 12, 5, area.size.y - 24, _fundo)
		_retangulo(area.position.x + x + 1, area.position.y + 13, 2, area.size.y - 28, _proximo)
	_retangulo(area.position.x + 10, area.end.y - 9, area.size.x - 20, 2, _proximo.lerp(_energia, 0.34))

func _memoria(origem: Vector2, largura: float) -> void:
	_painel(Rect2(origem, Vector2(largura, 54)), _distante, _proximo)
	for i in 5:
		var x := origem.x + 10 + i * (largura - 22) / 5
		var y := origem.y + 9 + (8 if i == 3 else 0)
		_retangulo(x, y, 11, 28, _fundo)
		_retangulo(x + 2, y + 3, 6, 3, _metal)
		_retangulo(x + 3, y + 23, 5, 2, _proximo.lerp(_energia, 0.43))
	_retangulo(origem.x + largura - 51, origem.y + 58, 28, 3, _proximo)
	_retangulo(origem.x + largura - 11, origem.y + 66, 12, 4, _metal)
	_retangulo(origem.x - 8, origem.y + 24, 18, 3, _proximo)

func _conduite(x: float, y: float) -> void:
	var cor := _proximo
	_trilha(Vector2(x, y), PackedVector2Array([Vector2(0, -42), Vector2(0, 0), Vector2(20, 20), Vector2(98, 20), Vector2(120, -2), Vector2(120, -45)]), cor, 6)
	for i in 4:
		_retangulo(x + 23 + i * 17, y + 16, 6, 10, _metal.darkened(0.20))

func _distribuidor() -> void:
	# Preserva a travessa e os braços do candelabro como barramento do setor.
	_painel(Rect2(529, 93, 94, 285), _distante, _proximo)
	for i in 4:
		var y := 119 + i * 49
		_painel(Rect2(545, y, 62, 33), _fundo, _proximo)
		for x in [555, 568, 581, 594]:
			_retangulo(x, y + 9, 5, 14, _proximo.lerp(_energia, 0.55))
	for lado in [-1, 1]:
		var centro := Vector2(576 + 211 * lado, 258)
		_trilha(centro, PackedVector2Array([Vector2(0, 68), Vector2(0, 0), Vector2(-30 * lado, -30), Vector2(-127 * lado, -30)]), _metal, 6)
		_painel(Rect2(centro - Vector2(37, 39), Vector2(74, 74)), _distante, _metal)
		draw_colored_polygon(_octogono(centro, 22), _fundo)
		draw_colored_polygon(_octogono(centro, 12), _proximo.lerp(_energia, 0.65))

func _firewall() -> void:
	# Matriz segmentada no fundo, alinhada ao firewall jogável no piso.
	_painel(Rect2(453, 146, 246, 334), _distante, _metal)
	_retangulo(473, 165, 206, 296, _fundo)
	for y in range(180, 451, 23):
		for x in range(483, 665, 20):
			var ativo := absi(x * 3 + y * 7) % 9 < 4
			_retangulo(x, y, 13, 12, _proximo.lerp(_energia, 0.35) if ativo else _distante)
	for x in [433, 703]:
		_retangulo(x, 196, 14, 224, _proximo)
		for y in range(209, 411, 23):
			_retangulo(x + 2, y, 10, 3, _metal)

func _monumento() -> void:
	# Três circuitos escalonados enquadram o monumento sem redesenhar seus degraus.
	for i in 3:
		var x := 281 + i * 61
		var y := 467 - i * 97
		var largura := 590 - i * 122
		_painel(Rect2(x, y, largura, 103), _distante, _proximo)
		for j in range(x + 12, x + largura - 12, 24):
			_retangulo(j, y + 24, 15, 3, _metal)
			_retangulo(j, y + 34, 7, 3, _proximo.lerp(_energia, 0.45))
	_trilha(Vector2(576, 119), PackedVector2Array([Vector2(0, 18), Vector2(36, 54), Vector2(0, 90), Vector2(-36, 54), Vector2(0, 18)]), _metal, 5)
	draw_colored_polygon(_octogono(Vector2(576, 173), 15), _proximo.lerp(_energia, 0.52))

func _memoria_caveira() -> void:
	# Placa craniana atrás das plataformas. As órbitas e dentes originais continuam no primeiro plano.
	var cranio := PackedVector2Array([Vector2(282, 212), Vector2(346, 116), Vector2(460, 82), Vector2(692, 82), Vector2(806, 116), Vector2(870, 212), Vector2(870, 319), Vector2(777, 417), Vector2(720, 417), Vector2(720, 508), Vector2(432, 508), Vector2(432, 417), Vector2(375, 417), Vector2(282, 319)])
	draw_colored_polygon(cranio, _distante)
	cranio.append(cranio[0])
	draw_polyline(cranio, _proximo, 6.0)
	for x in [390, 762]:
		var centro := Vector2(x, 192)
		draw_colored_polygon(_octogono(centro, 62), _metal)
		draw_colored_polygon(_octogono(centro, 55), _fundo)
		draw_colored_polygon(_octogono(centro, 32), _proximo)
		draw_colored_polygon(_octogono(centro, 15), _proximo.lerp(_energia, 0.56))
		_retangulo(x - 7, 184, 14, 16, _fundo)
	var nariz := PackedVector2Array([Vector2(576, 305), Vector2(606, 364), Vector2(594, 381), Vector2(558, 381), Vector2(546, 364)])
	draw_colored_polygon(nariz, _fundo)
	for lado in [-1, 1]:
		var base := Vector2(576 + lado * 92, 288)
		_trilha(base, PackedVector2Array([Vector2.ZERO, Vector2(40 * lado, 0), Vector2(74 * lado, 34), Vector2(74 * lado, 76), Vector2(51 * lado, 99)]), _metal, 5)
		_painel(Rect2(576 + lado * 160 - 35, 336, 70, 33), _proximo, _metal)
		for i in 4:
			_retangulo(576 + lado * 160 - 23 + i * 13, 349, 7, 3, _metal.lerp(_energia, 0.30))
	_retangulo(439, 436, 274, 61, _fundo)
	for x in range(450, 711, 32):
		_painel(Rect2(x, 446, 25, 45), _proximo, _metal)
		_retangulo(x + 6, 454, 12, 4, _proximo.lerp(_energia, 0.36))

func _retangulo(x: float, y: float, largura: float, altura: float, cor: Color) -> void:
	draw_rect(Rect2(x, y, largura, altura), cor)

func _painel(area: Rect2, base: Color, borda: Color) -> void:
	draw_rect(area, base)
	draw_rect(area, borda, false, 2.0)
	_retangulo(area.position.x + 4, area.position.y + 4, 4, 4, borda)
	_retangulo(area.end.x - 8, area.end.y - 8, 4, 4, borda)

func _trilha(origem: Vector2, rota: PackedVector2Array, cor: Color, largura: float = 3.0) -> void:
	var pontos := PackedVector2Array()
	for deslocamento in rota:
		pontos.append(origem + deslocamento)
	draw_polyline(pontos, cor, largura)

func _octogono(centro: Vector2, raio: float) -> PackedVector2Array:
	var pontos := PackedVector2Array()
	for i in 8:
		pontos.append((centro + Vector2.from_angle((i + 0.5) * TAU / 8.0) * raio).round())
	return pontos
