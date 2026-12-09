extends Sprite2D

enum Pose {
	OCIOSO, PASSO_A, PASSO_B, RECUPERACAO,
	ERGUER, GOLPE, GOLPE_BAIXO, DIGITAR,
	AGACHAR, SUBIR, DESCER, ATERRISSAR,
	PREPARAR_CORRIDA, CORRER, PAREDE, DERROTA,
	DIGITAR_ESQUERDA, DIGITAR_DIREITA,
}

const QUADRO := Vector2(128, 112)
const PIVO := Vector2(64, 99)
const ESCALA: float = 2.0
const ATLAS = preload("res://assets/bosses/woodbreaker/corpo.png")
const OVERCLOCK = preload("res://assets/bosses/woodbreaker/overclock.png")


func _ready() -> void:
	texture = ATLAS
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	hframes = 4
	vframes = 5
	centered = false
	position = Vector2.ZERO


func posar(pose: int, lado: int, altura: float, cor: Color, fase_dois: bool) -> void:
	texture = OVERCLOCK if fase_dois else ATLAS
	frame = pose
	flip_h = lado < 0
	offset = Vector2(-(QUADRO.x - PIVO.x) if flip_h else -PIVO.x, -PIVO.y)
	scale = Vector2(ESCALA, ESCALA * altura)
	self_modulate = cor
