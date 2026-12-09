extends CanvasLayer

const Tema = preload("res://scripts/ui/tema_recompensas.gd")

var _painel: PanelContainer
var titulo_item: Label
var efeito_item: Label
var icone_item: TextureRect
var _origem: Label
var _slots: HBoxContainer
var _cartoes: Array[Button] = []
var _itens: Array[StringName] = []
var _selecionado := -1


func _ready() -> void:
	var fundo := ColorRect.new()
	fundo.color = Tema.FUNDO
	fundo.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(fundo)
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var centro := CenterContainer.new()
	fundo.add_child(centro)
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_painel = PanelContainer.new()
	_painel.custom_minimum_size.x = 740
	_painel.add_theme_stylebox_override("panel", Tema.estilo(Tema.PAINEL, Tema.BORDA, 2, 22))
	centro.add_child(_painel)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 12)
	_painel.add_child(coluna)
	coluna.add_child(Tema.texto("// NOVO EQUIPAMENTO DETECTADO", 14, Tema.CIANO))
	coluna.add_child(Tema.divisor())
	var identidade := HBoxContainer.new()
	identidade.add_theme_constant_override("separation", 18)
	coluna.add_child(identidade)
	var moldura := Tema.moldura(null, 76)
	identidade.add_child(moldura)
	icone_item = moldura.get_child(0)
	var titulo := VBoxContainer.new()
	titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titulo.alignment = BoxContainer.ALIGNMENT_CENTER
	identidade.add_child(titulo)
	titulo_item = Tema.texto("", 26)
	titulo.add_child(titulo_item)
	_origem = Tema.texto("", 14, Tema.SECUNDARIO)
	titulo.add_child(_origem)
	efeito_item = Tema.texto("", 17)
	coluna.add_child(efeito_item)
	coluna.add_child(Tema.divisor())
	coluna.add_child(Tema.texto("ESCOLHA UM SLOT", 13, Tema.MAGENTA))
	_slots = HBoxContainer.new()
	_slots.add_theme_constant_override("separation", 12)
	coluna.add_child(_slots)
	coluna.add_child(Tema.texto("TAB  Alternar       F  Confirmar       ESC  Cancelar", 15, Tema.VERDE))
	visibility_changed.connect(_ao_alternar_visibilidade)


func mostrar_item(nome: String, efeito: String, id: StringName, itens: Array[StringName], nomes: Array[String], selecionado: int, textura: Texture2D) -> void:
	icone_item.texture = textura
	titulo_item.text = nome
	_origem.text = "Origem · " + String(id).capitalize()
	efeito_item.text = efeito
	if _cartoes.is_empty() or itens != _itens:
		_itens = itens.duplicate()
		_montar_slots(nomes)
	for i in _cartoes.size():
		Tema.marcar(_cartoes[i], i == selecionado)
	if visible and _selecionado != selecionado:
		Tema.entrada(_cartoes[selecionado])
	_selecionado = selecionado


func _montar_slots(nomes: Array[String]) -> void:
	for antigo in _cartoes:
		_slots.remove_child(antigo)
		antigo.queue_free()
	_cartoes.clear()
	for i in _itens.size():
		var id := _itens[i]
		var vazio := id.is_empty()
		var nome := "Slot vazio" if vazio else nomes[i]
		var cartao := Tema.cartao(IconesEquipamentos.obter(id), "SLOT " + ["Q", "E"][i], nome,
			"Equipar neste slot" if vazio else "Substituir equipamento atual", 98)
		cartao.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cartao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_slots.add_child(cartao)
		_cartoes.append(cartao)


func _ao_alternar_visibilidade() -> void:
	if visible:
		Tema.entrada(_painel)
