extends CanvasLayer

## Painel de escolha temporario. A logica de coleta pertence ao controlador.
@onready var titulo_item: Label = %TituloItem
@onready var efeito_item: Label = %EfeitoItem
@onready var opcao_q: Label = %OpcaoQ
@onready var opcao_e: Label = %OpcaoE
@onready var icone_item: TextureRect = %IconeItem


func mostrar_item(nome: String, efeito: String, item_q: String, item_e: String, selecionado: int, textura: Texture2D) -> void:
    icone_item.texture = textura
    icone_item.visible = textura != null
    titulo_item.text = nome.to_upper()
    efeito_item.text = "EFEITO  |  " + efeito
    opcao_q.text = (">  " if selecionado == 0 else "    ") + "[Q] " + item_q
    opcao_e.text = (">  " if selecionado == 1 else "    ") + "[E] " + item_e
    opcao_q.modulate = Color(0.4, 1.0, 0.85, 1.0) if selecionado == 0 else Color(0.8, 0.85, 0.92, 1.0)
    opcao_e.modulate = Color(0.4, 1.0, 0.85, 1.0) if selecionado == 1 else Color(0.8, 0.85, 0.92, 1.0)
