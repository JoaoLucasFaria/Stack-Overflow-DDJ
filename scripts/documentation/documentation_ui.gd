extends CanvasLayer

const Inimigos = preload("res://scripts/documentation/inimigos.gd")
const Itens = preload("res://scripts/documentation/itens.gd")
const Conteudo = preload("res://scripts/documentation/conteudo_educativo.gd")
const TEXTO := Color("#dce4f3")
const CIANO := Color("#7ee6ec")
const MAGENTA := Color("#ff88bc")
const VIOLETA := Color("#bdabf5")
const MUTED := Color("#aab7ce")
const PALAVRAS_CHAVE := [
	"and", "as", "auto", "bool", "break", "case", "catch", "char", "class", "const",
	"def", "else", "elif", "except", "False", "float", "for", "from", "if", "import",
	"in", "int", "is", "None", "not", "NULL", "nullptr", "or", "raise", "return",
	"sizeof", "static", "struct", "True", "try", "typedef", "void", "while", "with",
	"se", "senão", "enquanto"
]

var _modal: ColorRect
var _atalho: Button
var _lista: ItemList
var _rolagem: ScrollContainer
var _detalhes: VBoxContainer
var _abas: ButtonGroup
var _catalogos: Array = []
var _entradas: Array[Dictionary] = []
var _selecoes: Array[int] = [1, 1]
var _aba := 0
var _pausa_anterior := false
var _fechando := false
var _foco_anterior: Control
var _mono: SystemFont
var _tokens := RegEx.new()

func _ready() -> void:
	_mono = SystemFont.new()
	_mono.font_names = PackedStringArray(["Consolas", "DejaVu Sans Mono", "monospace"])
	_tokens.compile("""(?m)(?<diretiva>^[ 	]*#include[^\\n]*)|(?<comentario>\\#[^\\n]*|//[^\\n]*)|(?<string>"{3}[\\s\\S]*?"{3}|'(?:[^'\\\\\\n]|\\\\.)*'|"(?:[^"\\\\\\n]|\\\\.)*")|(?<numero>\\b[0-9]+(?:\\.[0-9]+)?)|[\\p{L}_][\\p{L}_0-9]*""")
	_criar_interface()

func bloqueando() -> bool:
	return _fechando or (_modal != null and _modal.visible)

func _process(_delta: float) -> void:
	_atalho.visible = not bloqueando() and _disponivel(null)

func _disponivel(build: Node) -> bool:
	var jogador := get_tree().get_first_node_in_group("jogador") as Jogador
	if jogador == null or jogador.vida_atual <= 0:
		return false
	var equipamentos := jogador.get_node_or_null("EquipamentosAtivos") as EquipamentosAtivos
	if equipamentos != null and equipamentos.coleta_aberta:
		return false
	var campanha := get_tree().get_first_node_in_group("main_campanha")
	if campanha != null and (campanha.em_transicao or campanha.partida_terminou or campanha.teleporte_item_ativo):
		return false
	if get_tree().get_first_node_in_group("mapa_exploracao_aberto") != null:
		return false
	if build != null:
		return get_tree().paused and build.visible and not build.pausa_antes_do_menu and not build.painel_refactor.visible
	return not get_tree().paused

func abrir(build: Node = null) -> bool:
	if bloqueando() or not _disponivel(build):
		return false
	if _catalogos.is_empty():
		_catalogos = [Inimigos.criar(), Itens.criar()]
		_selecionar_aba(0)
	_foco_anterior = get_viewport().gui_get_focus_owner() if build != null else null
	_pausa_anterior = get_tree().paused
	get_tree().paused = true
	_atalho.hide()
	_modal.show()
	_lista.grab_focus()
	return true

func fechar() -> void:
	if not _modal.visible:
		return
	_fechando = true
	_modal.hide()
	await get_tree().process_frame
	_restaurar_pausa.call_deferred()

func _restaurar_pausa() -> void:
	get_tree().paused = _pausa_anterior
	if is_instance_valid(_foco_anterior) and _foco_anterior.is_visible_in_tree():
		_foco_anterior.grab_focus()
	_foco_anterior = null
	_fechando = false

func _input(evento: InputEvent) -> void:
	if evento.is_action_pressed("alternar_documentation"):
		if _modal.visible:
			fechar()
			get_viewport().set_input_as_handled()
		elif abrir():
			get_viewport().set_input_as_handled()
	elif bloqueando() and evento.is_action_pressed("ui_cancel"):
		fechar()
		get_viewport().set_input_as_handled()
	elif _modal.visible and evento is InputEventKey and evento.pressed:
		if evento.keycode in [KEY_PAGEUP, KEY_PAGEDOWN] and not _lista.has_focus():
			var direcao := 1 if evento.keycode == KEY_PAGEDOWN else -1
			_rolagem.scroll_vertical += direcao * int(_rolagem.size.y * 0.85)
			get_viewport().set_input_as_handled()

func _criar_interface() -> void:
	_atalho = Button.new()
	_atalho.text = "[I] Documentation"
	_atalho.focus_mode = Control.FOCUS_NONE
	_atalho.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	_atalho.add_theme_font_size_override("font_size", 14)
	add_child(_atalho)
	_atalho.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_atalho.offset_left = -166
	_atalho.offset_top = -37
	_atalho.offset_right = -14
	_atalho.offset_bottom = -10
	_atalho.hide()
	_atalho.pressed.connect(func(): abrir())

	_modal = ColorRect.new()
	_modal.color = Color(0.013, 0.018, 0.035, 0.95)
	add_child(_modal)
	_modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal.hide()

	var margem := MarginContainer.new()
	_modal.add_child(margem)
	margem.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for lado in ["left", "right", "top", "bottom"]:
		margem.add_theme_constant_override("margin_" + lado, 24)
	var painel := PanelContainer.new()
	painel.add_theme_stylebox_override("panel", _estilo(Color("#111828"), Color("#3b4163"), 16))
	margem.add_child(painel)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 12)
	painel.add_child(coluna)
	var topo := HBoxContainer.new()
	coluna.add_child(topo)
	var titulo := _rotulo("DOCUMENTATION", 28, CIANO)
	titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topo.add_child(titulo)
	var fechar_botao := Button.new()
	fechar_botao.text = "Fechar  [Esc]"
	fechar_botao.pressed.connect(fechar)
	topo.add_child(fechar_botao)

	var navegacao := HBoxContainer.new()
	coluna.add_child(navegacao)
	_abas = ButtonGroup.new()
	for i in 2:
		var aba := Button.new()
		aba.text = ["ENEMIES", "ITEMS"][i]
		aba.custom_minimum_size = Vector2(132, 36)
		aba.toggle_mode = true
		aba.button_group = _abas
		aba.button_pressed = i == 0
		aba.add_theme_color_override("font_pressed_color", CIANO)
		aba.pressed.connect(_selecionar_aba.bind(i))
		navegacao.add_child(aba)

	var corpo := HBoxContainer.new()
	corpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	corpo.add_theme_constant_override("separation", 16)
	coluna.add_child(corpo)
	_lista = ItemList.new()
	_lista.custom_minimum_size.x = 282
	_lista.fixed_icon_size = Vector2i(34, 34)
	_lista.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_lista.add_theme_constant_override("v_separation", 8)
	_lista.add_theme_stylebox_override("panel", _estilo(Color("#0c1220"), Color("#313b57"), 8))
	_lista.add_theme_stylebox_override("selected", _estilo(Color("#253651"), CIANO, 0))
	_lista.add_theme_stylebox_override("selected_focus", _estilo(Color("#253651"), CIANO, 0))
	_lista.item_selected.connect(_selecionar_entrada)
	corpo.add_child(_lista)

	_rolagem = ScrollContainer.new()
	_rolagem.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_rolagem.focus_mode = Control.FOCUS_ALL
	corpo.add_child(_rolagem)
	_detalhes = VBoxContainer.new()
	_detalhes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detalhes.add_theme_constant_override("separation", 9)
	_rolagem.add_child(_detalhes)

func _selecionar_aba(aba: int) -> void:
	_aba = aba
	_abas.get_buttons()[aba].set_pressed_no_signal(true)
	_entradas.clear()
	_lista.clear()
	var categoria := ""
	for entrada: Dictionary in _catalogos[aba]:
		if entrada.categoria != categoria:
			categoria = entrada.categoria
			var secao := _lista.add_item(categoria, null, false)
			_lista.set_item_custom_fg_color(secao, VIOLETA)
			_entradas.append({})
		var nome_lista: String = entrada.nome.split(" | ", true, 1)[0].split(" - ", true, 1)[0]
		var linha := _lista.add_item(nome_lista, entrada.sprite)
		_lista.set_item_tooltip(linha, entrada.nome)
		_entradas.append(entrada)
	_lista.select(_selecoes[aba])
	if _selecoes[aba] == 1:
		_lista.get_v_scroll_bar().set_deferred("value", 0.0)
	else:
		_lista.ensure_current_is_visible.call_deferred()
	_selecionar_entrada(_selecoes[aba])

func _selecionar_entrada(indice: int) -> void:
	var entrada := _entradas[indice]
	if entrada.is_empty():
		return
	_selecoes[_aba] = indice
	for filho in _detalhes.get_children():
		_detalhes.remove_child(filho)
		filho.queue_free()

	var identidade := HBoxContainer.new()
	identidade.add_theme_constant_override("separation", 16)
	_detalhes.add_child(identidade)
	var sprite := IconesEquipamentos.criar_icone(116)
	sprite.texture = entrada.sprite
	identidade.add_child(sprite)
	var resumo := VBoxContainer.new()
	resumo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	resumo.alignment = BoxContainer.ALIGNMENT_CENTER
	identidade.add_child(resumo)
	resumo.add_child(_rotulo(entrada.categoria, 13, VIOLETA))
	resumo.add_child(_rotulo(entrada.nome, 25, TEXTO))
	if entrada.has("origem"):
		resumo.add_child(_rotulo("Origem · " + entrada.origem, 15, MUTED))
	if entrada.has("mecanica"):
		resumo.add_child(_rotulo(entrada.mecanica, 15, CIANO))
	var categoria: Dictionary = Conteudo.ENTRADAS.get(entrada.categoria, {})
	var secoes: Array = categoria.get(String(entrada.id), [])
	var titulo_jogo := "Funcionalidade" if entrada.has("origem") else "Comportamento no jogo"
	_secao(titulo_jogo, entrada.jogo)
	for secao: Dictionary in secoes:
		var titulo: String = secao.titulo
		if secao.has("codigo"):
			var cor := MAGENTA if titulo == "Exemplo incorreto" else CIANO
			_codigo(titulo, secao.linguagem, secao.codigo, cor)
		else:
			if titulo == "Conceito" and entrada.has("origem"):
				titulo = "Conceito computacional"
			_secao(titulo, secao.texto)
	var conceito: String = entrada.get("conceito", "")
	if not conceito.is_empty():
		_secao("Conceito de programação", conceito)
	if entrada.has("codigo"):
		_codigo("Exemplo de uso", entrada.linguagem, entrada.codigo, CIANO)
	_rolagem.set_deferred("scroll_vertical", 0)

func _secao(titulo: String, descricao: String) -> void:
	_detalhes.add_child(_rotulo(titulo, 17, VIOLETA))
	_detalhes.add_child(_rotulo(descricao.replace("`", "").replace("**", ""), 16, TEXTO))

func _codigo(titulo: String, linguagem: String, fonte: String, cor: Color) -> void:
	_detalhes.add_child(_rotulo(titulo + " · " + linguagem, 15, cor))
	var painel := PanelContainer.new()
	painel.add_theme_stylebox_override("panel", _estilo(Color("#090f1b"), Color("#313b57"), 10))
	_detalhes.add_child(painel)
	var rolagem_codigo := ScrollContainer.new()
	rolagem_codigo.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	rolagem_codigo.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rolagem_codigo.focus_mode = Control.FOCUS_ALL
	painel.add_child(rolagem_codigo)

	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 14)
	rolagem_codigo.add_child(linha)
	var linhas := fonte.split("\n")
	var largura_codigo := 0.0
	var numeros := PackedStringArray()
	for i in linhas.size():
		numeros.append("%2d" % (i + 1))
		largura_codigo = maxf(largura_codigo, _mono.get_string_size(linhas[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x)
	var margem := _texto_codigo(MUTED)
	margem.custom_minimum_size.x = ceilf(_mono.get_string_size("00", HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x) + 4
	margem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha.add_child(margem)
	margem.add_text("\n".join(numeros))

	var codigo := _texto_codigo(TEXTO)
	codigo.custom_minimum_size.x = ceilf(largura_codigo) + 4
	codigo.selection_enabled = true
	linha.add_child(codigo)
	var cursor := 0
	for trecho in _tokens.search_all(fonte):
		codigo.add_text(fonte.substr(cursor, trecho.get_start() - cursor))
		var palavra := trecho.get_string()
		var destaque := TEXTO
		if not trecho.get_string("diretiva").is_empty():
			destaque = VIOLETA
		elif not trecho.get_string("comentario").is_empty():
			destaque = MUTED
		elif not trecho.get_string("string").is_empty() or not trecho.get_string("numero").is_empty():
			destaque = CIANO
		elif palavra in PALAVRAS_CHAVE:
			destaque = VIOLETA
		codigo.push_color(destaque)
		codigo.add_text(palavra)
		codigo.pop()
		cursor = trecho.get_end()
	codigo.add_text(fonte.substr(cursor))

func _texto_codigo(cor: Color) -> RichTextLabel:
	var texto := RichTextLabel.new()
	texto.bbcode_enabled = false
	texto.autowrap_mode = TextServer.AUTOWRAP_OFF
	texto.fit_content = true
	texto.scroll_active = false
	texto.add_theme_font_override("normal_font", _mono)
	texto.add_theme_font_size_override("normal_font_size", 16)
	texto.add_theme_color_override("default_color", cor)
	return texto

func _rotulo(texto: String, tamanho: int, cor: Color) -> Label:
	var rotulo := Label.new()
	rotulo.text = texto
	rotulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rotulo.add_theme_font_size_override("font_size", tamanho)
	rotulo.add_theme_color_override("font_color", cor)
	return rotulo

func _estilo(fundo: Color, borda: Color, margem: int) -> StyleBoxFlat:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = fundo
	estilo.border_color = borda
	estilo.set_border_width_all(1)
	estilo.set_corner_radius_all(5)
	estilo.set_content_margin_all(margem)
	return estilo
