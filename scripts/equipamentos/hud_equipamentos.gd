extends CanvasLayer

## HUD independente da HUDMatriz (nao altera o minimapa nem a UI do Lustosa).
var inventario: EquipamentosAtivos
var titulo: Label
var slot_um: Label
var slot_dois: Label
var icone_q: TextureRect
var icone_e: TextureRect
var status: Label


func _ready() -> void:
	layer = 3
	var fundo: PanelContainer = PanelContainer.new()
	fundo.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	# Fixo abaixo da linha de status/comandos do canto superior esquerdo.
	# Y=112 evita sobrepor as mensagens centradas no topo (HUDMatriz).
	fundo.set_anchors_preset(Control.PRESET_TOP_LEFT)
	fundo.offset_left = 45.0
	fundo.offset_right = 420.0
	fundo.offset_top = 93.0
	fundo.offset_bottom = 5.0
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fundo)
	var coluna: VBoxContainer = VBoxContainer.new()
	coluna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fundo.add_child(coluna)
	titulo = _criar_label(coluna, 14)
	var linha_q := HBoxContainer.new()
	var linha_e := HBoxContainer.new()
	coluna.add_child(linha_q)
	coluna.add_child(linha_e)
	icone_q = IconesEquipamentos.criar_icone(20.0)
	icone_e = IconesEquipamentos.criar_icone(20.0)
	linha_q.add_child(icone_q)
	linha_e.add_child(icone_e)
	slot_um = _criar_label(linha_q, 13)
	slot_dois = _criar_label(linha_e, 13)
	status = _criar_label(coluna, 12)


func _criar_label(pai: Container, tamanho: int) -> Label:
	var l: Label = Label.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", tamanho)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	pai.add_child(l)
	return l


func _process(_delta: float) -> void:
	if not is_instance_valid(inventario):
		return
	icone_q.texture = IconesEquipamentos.obter(inventario.slots[0])
	icone_e.texture = IconesEquipamentos.obter(inventario.slots[1])
	icone_q.visible = icone_q.texture != null
	icone_e.visible = icone_e.texture != null
	titulo.text = "EQUIPAMENTOS  |  F coletar"
	slot_um.text = "[Q] %s  %s" % [inventario.nome_slot(0), _recarga(0)]
	slot_dois.text = "[E] %s  %s" % [inventario.nome_slot(1), _recarga(1)]
	var escudo: String = "ESCUDO " if is_instance_valid(inventario.escudo_ativo) else ""
	var bonus: String = "GOLPE+ " if is_instance_valid(inventario.golpe_preparado) else ""
	var alerta: String = "OVERFLOW! TRAVADO" if inventario.jogador.esta_travado_por_overflow() else ("OVERFLOW MAX! Q/E BLOQUEADOS" if inventario.jogador.overflow_atual >= inventario.jogador.overflow_maximo else "")
	status.text = "STACK %.0f/%.0f  %s%s%s" % [inventario.jogador.overflow_atual, inventario.jogador.overflow_maximo, escudo, bonus, alerta]


func _recarga(indice: int) -> String:
	var tempo: float = inventario.recarga_slot(indice)
	return "(%.1fs)" % tempo if tempo > 0.0 else "(pronto)"
