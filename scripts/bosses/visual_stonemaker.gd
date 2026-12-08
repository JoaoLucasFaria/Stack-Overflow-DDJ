extends Sprite2D

enum Pose {
	PASSO_CONTATO_A, PASSO_PESO_A, PASSO_PASSAGEM_A, PASSO_IMPULSO_A,
	PASSO_CONTATO_B, PASSO_PESO_B, PASSO_PASSAGEM_B, PASSO_IMPULSO_B,
	GUARDA, GUARDA_FLEXAO, GUARDA_PESO, GUARDA_RESPIRO,
	GUARDA_AJUSTE, GUARDA_RETORNO, NEUTRO, RECUPERACAO,
	RECUAR_GIZ, CARREGAR_ESTOCADA, ESTOCAR, RETRAIR_GIZ,
	PREPARAR_ASCENDENTE, ASCENDENTE, RETORNO_ALTO, FINALIZAR,
	PREPARAR_INVESTIDA, INVESTIR, PASSO_INVESTIDA, FREAR,
	ARREMESSAR, PROJETAR_GIZ, FINTAR, AJOELHAR,
	PREPARAR_SALTO, MERGULHAR, ESTENDER_MERGULHO, POUSAR,
	PREPARAR_QUEDA, CAIR, ATERRISSAR_GIZ, ABSORVER_QUEDA,
	CRUZAR, ENCERRAR_CORTE, APOIAR_GIZ, DERROTA,
}

const COLUNAS: int = 8
const LINHAS: int = 6
const QUADRO := Vector2(168, 144)
const PIVO := Vector2(84, 121)
const ESCALA: float = 1.0
const DISTANCIA_PASSADA: float = 112.0
const QUADROS_PASSADA: int = 8
const FPS_GUARDA: float = 8.0
const FPS_INVESTIDA: float = 18.0
const ATLAS = preload("res://assets/bosses/stonemaker/corpo.png")
const EXECUCAO = preload("res://assets/bosses/stonemaker/execucao.png")
const SOBRECARGA = preload("res://assets/bosses/stonemaker/sobrecarga.png")


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	hframes = COLUNAS
	vframes = LINHAS
	centered = false
	offset = -PIVO


static func regiao(pose: int) -> Rect2:
	return Rect2(Vector2(pose % COLUNAS, floori(float(pose) / COLUNAS)) * QUADRO, QUADRO)


func posar(pose: int, lado: int, fase: int, cor: Color) -> void:
	var atlas: Texture2D = [ATLAS, EXECUCAO, SOBRECARGA][fase - 1]
	if texture != atlas:
		texture = atlas
	frame = pose
	flip_h = lado < 0
	self_modulate = cor
