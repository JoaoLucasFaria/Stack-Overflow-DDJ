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
const COLUNAS := 8
const LINHAS := 8
const ATLAS = preload("res://assets/bosses/woodbreaker/corpo_animado.png")
const OVERCLOCK = preload("res://assets/bosses/woodbreaker/overclock_animado.png")
const CAMINHADA := 18
const QUADROS_CAMINHADA := 12
const DISTANCIA_CICLO := 96.0
const GUARDA := 30
const QUADROS_GUARDA := 8
const PREPARAR_MARRETADA := [38, 39, Pose.ERGUER, 40]
const PREPARAR_SALTO := [Pose.AGACHAR, 42, Pose.SUBIR, 43, 44, Pose.DESCER]
const PREPARAR_DASH := [Pose.PREPARAR_CORRIDA, 46, 49]
const DIGITACAO := [56, Pose.DIGITAR_ESQUERDA, 57, Pose.DIGITAR_DIREITA, 58, 59]
const INVESTIDA := [47, 48, 49, 50, 51, Pose.CORRER]
const DISTANCIA_INVESTIDA := 156.0
const RECUPERACAO := [Pose.RECUPERACAO, 54, 55, GUARDA]
const RETORNO_PAREDE := [52, Pose.PAREDE, 53, 54, 55]
const RETORNO_INVESTIDA := [62, Pose.RECUPERACAO, 54, 55]
const RETORNO_SALTO := [Pose.ATERRISSAR, 45, Pose.AGACHAR, 54, 55]


func _ready() -> void:
	texture = ATLAS
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	hframes = COLUNAS
	vframes = LINHAS
	centered = false
	position = Vector2.ZERO


func posar(pose: int, lado: int, cor: Color, fase_dois: bool) -> void:
	var atlas: Texture2D = OVERCLOCK if fase_dois else ATLAS
	if texture != atlas:
		texture = atlas
	frame = pose
	flip_h = lado < 0
	offset = Vector2(-(QUADRO.x - PIVO.x) if flip_h else -PIVO.x, -PIVO.y)
	scale = Vector2.ONE * ESCALA
	self_modulate = cor


static func regiao(pose: int) -> Rect2:
	return Rect2(Vector2(pose % COLUNAS, floori(float(pose) / COLUNAS)) * QUADRO, QUADRO)


static func amostrar(poses: Array, progresso: float) -> int:
	return poses[clampi(floori(progresso * poses.size()), 0, poses.size() - 1)]
