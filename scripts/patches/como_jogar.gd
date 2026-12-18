extends VBoxContainer

signal voltar

const CIANO := Color("#95eff2")
const TEXTO := Color("#dbe9f4")
const CONTROLES := [
	["A / D ou ← / →", "Mover para a esquerda ou direita."],
	["Espaço", "Pular. Após liberar o pulo duplo, pule de novo no ar."],
	["Contra a parede", "Segure a direção da parede ao cair para deslizar (wall slide)."],
	["Parede + Espaço", "Pule para longe da parede (wall jump)."],
	["S + Espaço", "Mantenha as duas teclas para descer por plataformas compatíveis."],
	["Shift / X", "Usar o dash após desbloqueá-lo."],
	["J / clique esquerdo", "Atacar à frente."],
	["W + ataque", "Segure W ou ↑ e ataque para cima."],
	["Q / E", "Usar o equipamento do primeiro ou segundo espaço."],
	["C", "Usar uma carga do Recovery Flask para recuperar HP."],
	["F", "Coletar itens, abrir Data Caches e interagir com altares."],
	["Tab", "Escolher qual equipamento substituir durante a coleta."],
	["G", "Descansar no Breakpoint ou usar o gancho onde estiver disponível."],
	["H", "Abrir o mapa de teleporte em um Breakpoint."],
	["M", "Abrir ou fechar o mapa de exploração."],
	["I", "Consultar Documentation durante a partida."],
	["ESC", "Abrir o BUILD ou voltar ao menu anterior."],
	["R", "Reiniciar a run inteira. O progresso atual será perdido."],
]

var _abas := TabContainer.new()


func _ready() -> void:
	add_theme_constant_override("separation", 14)
	var topo := HBoxContainer.new()
	add_child(topo)
	topo.add_child(_texto("COMO JOGAR", 23, CIANO))
	var botao := Button.new()
	botao.text = "Voltar  [ESC]"
	botao.pressed.connect(voltar.emit)
	topo.add_child(botao)
	_abas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_abas.add_theme_color_override("font_selected_color", CIANO)
	_abas.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	add_child(_abas)
	var controles := _pagina("Controles")
	var grade := GridContainer.new()
	grade.columns = 2
	grade.add_theme_constant_override("h_separation", 22)
	grade.add_theme_constant_override("v_separation", 8)
	controles.add_child(grade)
	var tecla := StyleBoxFlat.new()
	tecla.bg_color = Color("#18364a")
	tecla.border_color = Color("#39768a")
	tecla.border_width_bottom = 2
	tecla.set_corner_radius_all(4)
	tecla.set_content_margin_all(6)
	for comando in CONTROLES:
		var linha := HBoxContainer.new()
		linha.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		linha.add_theme_constant_override("separation", 10)
		grade.add_child(linha)
		var rotulo := _texto(comando[0], 14, CIANO)
		rotulo.custom_minimum_size.x = 154
		rotulo.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rotulo.add_theme_stylebox_override("normal", tecla)
		linha.add_child(rotulo)
		linha.add_child(_texto(comando[1], 14, TEXTO))

	var combate := _pagina("Combate e STACK")
	_cartao(combate, preload("res://assets/equipamentos/drops/syntax_error.png"), "Ataque básico",
		"Aproxime-se e ataque com J ou clique esquerdo. Segure W para atingir alvos acima. Cada acerto que tira vida de um inimigo ou guardião reduz a STACK.")
	_cartao(combate, preload("res://assets/equipamentos/drops/memory_leak.png"), "Equipamentos",
		"Inimigos derrotados podem deixar equipamentos. Use F para coletar. Se precisar trocar um deles, escolha o espaço com Tab e confirme com F.")
	_cartao(combate, preload("res://assets/equipamentos/drops/segmentation_fault.png"), "Custo de STACK",
		"Cada uso de Q ou E aumenta a barra conforme o custo do equipamento. Alterne os equipamentos com ataques básicos para manter a STACK sob controle.")
	_cartao(combate, preload("res://assets/itens/system_restore.png"), "Stack Overflow",
		"Ao atingir o limite, você perde HP, para por um instante e interrompe o dash ou a cura. A barra continua cheia. Cause dano com ataques básicos para voltar a usar equipamentos.")

	var mapa := _pagina("Exploração e progressão")
	_cartao(mapa, preload("res://assets/itens/fast_travel.png"), "Uma nova rota a cada run",
		"O jogo combina salas e passagens a cada partida. Consulte o mapa com M. Derrote os guardiões para avançar e liberar habilidades de movimento que abrem novas rotas.")
	_cartao(mapa, preload("res://assets/itens/restore_point.png"), "Breakpoints",
		"Descanse com G para restaurar o HP e recarregar o Recovery Flask. A STACK permanece e os inimigos comuns reaparecem. Use H para consultar os destinos de teleporte.")
	_cartao(mapa, preload("res://assets/salas/dispositivos/core.svg"), "Data Caches e núcleos",
		"Use F para abrir o baú e pressione F novamente para coletar o item. Se houver uma barreira com um CORE, acerte o núcleo três vezes. Cada luz indica um golpe restante.")
	_cartao(mapa, preload("res://assets/itens/patch_refactor.png"), "Exception Handlers",
		"Use F perto do altar para iniciar o desafio. Sobreviva às ondas de inimigos e escolha um Patch com as setas. Confirme com F e consulte os efeitos no BUILD.")


func abrir() -> void:
	show()
	_abas.current_tab = 0
	for pagina in _abas.get_children():
		pagina.scroll_vertical = 0
	_abas.get_tab_bar().grab_focus()


func _pagina(titulo: String) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_abas.add_child(scroll)
	_abas.set_tab_title(scroll.get_index(), titulo)
	var lista := VBoxContainer.new()
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista.add_theme_constant_override("separation", 12)
	scroll.add_child(lista)
	lista.add_child(HSeparator.new())
	return lista


func _texto(valor: String, tamanho: int, cor: Color) -> Label:
	var label := Label.new()
	label.text = valor
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_font_size_override("font_size", tamanho)
	label.add_theme_color_override("font_color", cor)
	return label


func _cartao(lista: VBoxContainer, icone: Texture2D, titulo: String, descricao: String) -> void:
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 16)
	lista.add_child(linha)
	var figura := TextureRect.new()
	figura.texture = icone
	figura.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	figura.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	figura.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	figura.custom_minimum_size = Vector2(54, 54)
	linha.add_child(figura)
	var texto := VBoxContainer.new()
	texto.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	linha.add_child(texto)
	texto.add_child(_texto(titulo, 17, CIANO))
	texto.add_child(_texto(descricao, 15, TEXTO))
	lista.add_child(HSeparator.new())
