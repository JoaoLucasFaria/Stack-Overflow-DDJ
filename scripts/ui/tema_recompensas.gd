extends RefCounted

const FUNDO := Color("#090e19ed")
const PAINEL := Color("#111a29")
const CARTAO := Color("#192332")
const BORDA := Color("#354355")
const CIANO := Color("#66dcea")
const MAGENTA := Color("#ec55c4")
const TEXTO := Color("#e6f0fa")
const SECUNDARIO := Color("#91a9be")
const VERDE := Color("#60dfaa")

static func estilo(cor: Color, borda: Color, largura: int = 1, margem: int = 0) -> StyleBoxFlat:
	var fundo := StyleBoxFlat.new()
	fundo.bg_color = cor
	fundo.border_color = borda
	fundo.set_border_width_all(largura)
	fundo.set_corner_radius_all(5)
	fundo.set_content_margin_all(margem)
	return fundo

static func texto(valor: String, tamanho: int, cor: Color = TEXTO) -> Label:
	var rotulo := Label.new()
	rotulo.text = valor
	rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rotulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rotulo.add_theme_font_size_override("font_size", tamanho)
	rotulo.add_theme_color_override("font_color", cor)
	return rotulo

static func divisor() -> ColorRect:
	var linha := ColorRect.new()
	linha.color = BORDA
	linha.custom_minimum_size.y = 1
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return linha

static func moldura(tex: Texture2D, lado: int) -> PanelContainer:
	var painel := PanelContainer.new()
	painel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	painel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	painel.add_theme_stylebox_override("panel", estilo(FUNDO, BORDA, 1, 8))
	var icone := IconesEquipamentos.criar_icone(lado)
	icone.texture = tex
	painel.add_child(icone)
	if tex == null and lado == 34:
		var vazio := texto("—", 18, SECUNDARIO)
		vazio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vazio.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		painel.add_child(vazio)
	return painel

static func marcar(cartao: Button, selecionado: bool) -> void:
	var cor := Color("#193442") if selecionado else CARTAO
	var borda := CIANO if selecionado else BORDA
	cartao.add_theme_stylebox_override("normal", estilo(cor, borda, 2))
	cartao.add_theme_stylebox_override("hover", estilo(cor.lightened(0.055), borda, 2))
	cartao.add_theme_stylebox_override("pressed", estilo(cor.lightened(0.08), CIANO, 2))
	var marca := cartao.get_node("Conteudo/Marca") as ColorRect
	marca.color = CIANO if selecionado else BORDA
	var quadro := cartao.get_node("Conteudo/Quadro") as PanelContainer
	quadro.add_theme_stylebox_override("panel", estilo(FUNDO, borda, 1, 8))

static func cartao(icone: Texture2D, estado: String, nome: String, detalhe: String, altura: float) -> Button:
	var botao := Button.new()
	botao.focus_mode = Control.FOCUS_NONE
	botao.custom_minimum_size.y = altura
	var linha := HBoxContainer.new()
	linha.name = "Conteudo"
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	botao.add_child(linha)
	linha.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	linha.offset_left = 10
	linha.offset_right = -12
	linha.offset_top = 8
	linha.offset_bottom = -8
	linha.add_theme_constant_override("separation", 12)
	var marca := ColorRect.new()
	marca.name = "Marca"
	marca.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marca.custom_minimum_size.x = 3
	linha.add_child(marca)
	var quadro := moldura(icone, 34)
	quadro.name = "Quadro"
	linha.add_child(quadro)
	var corpo := VBoxContainer.new()
	corpo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	corpo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	corpo.alignment = BoxContainer.ALIGNMENT_CENTER
	corpo.add_theme_constant_override("separation", 2)
	linha.add_child(corpo)
	corpo.add_child(texto(estado, 12, CIANO))
	corpo.add_child(texto(nome, 18))
	corpo.add_child(texto(detalhe, 14, SECUNDARIO))
	linha.minimum_size_changed.connect(func() -> void:
		botao.custom_minimum_size.y = maxf(altura, linha.get_combined_minimum_size().y + 16.0)
	)
	marcar(botao, false)
	return botao

static func entrada(alvo: Control) -> void:
	alvo.modulate.a = 0.65
	var tween := alvo.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(alvo, "modulate:a", 1.0, 0.14)
