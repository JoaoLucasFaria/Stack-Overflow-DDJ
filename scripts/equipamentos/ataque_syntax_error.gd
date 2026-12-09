extends Node2D

## Fortalece o PROXIMO ataque basico, horizontal ou vertical.
## Toda logica do bonus pertence a este item, nao ao script do jogador.
@export var custo_overflow: float = 20.0
@export var recarga_segundos: float = 5.0
@export var acompanha_jogador: bool = true
@export_range(1, 20, 1) var dano_adicional: int = 2
@export var alcance_adicional: float = 95.0

var controle: EquipamentosAtivos
var _corpo: AnimatedSprite2D
var _tempo_visual: float = 0.0

# Coordenadas na textura de 112 px, relativas ao centro do quadro.
# Cada par marca as maos na pose original voltada para a direita.
const MAOS := {
	&"idle": [[Vector2(-20, -3), Vector2(21, 2)], [Vector2(-20, -1), Vector2(20, 2)]],
	&"run": [[Vector2(-18, -10), Vector2(22, -14)], [Vector2(-20, -3), Vector2(21, 2)],
		[Vector2(-19, -12), Vector2(22, -13)], [Vector2(-20, -3), Vector2(21, 2)]],
	&"jump": [[Vector2(-19, -13), Vector2(21, -12)], [Vector2(-23, -12), Vector2(12, -13)]],
	&"fall": [[Vector2(-27, -12), Vector2(27, -10)], [Vector2(-23, -14), Vector2(29, -13)]],
	&"dash": [[Vector2(-21, -5), Vector2(16, 5)]],
	&"wall_slide": [[Vector2(-17, -9), Vector2(28, -27)]],
	&"grapple": [[Vector2(-18, -14), Vector2(38, -41)]],
	&"double_jump": [[Vector2(-18, -14), Vector2(22, -20)], [Vector2(-17, -13), Vector2(25, -16)]],
	&"restore": [[Vector2(-19, -9), Vector2(3, -8)]],
}


func ativar(alvo: Jogador, inventario: EquipamentosAtivos) -> bool:
	if is_instance_valid(inventario.golpe_preparado):
		inventario.aviso.emit("Golpe Syntax Error ja esta preparado.")
		return false
	controle = inventario
	_corpo = alvo.get_node("Visual") as AnimatedSprite2D
	inventario.golpe_preparado = self
	position = Vector2(20.0, 20.0)
	queue_redraw()
	return true


func consumir() -> Dictionary:
	if controle == null or controle.golpe_preparado != self:
		return {}
	controle.golpe_preparado = null
	hide()
	controle.equipamentos_alterados.emit()
	var bonus: Dictionary = {"dano_extra": dano_adicional, "alcance_extra": alcance_adicional, "aprimorado": true}
	queue_free()
	return bonus


func _process(delta: float) -> void:
	_tempo_visual += delta
	queue_redraw()


func _draw() -> void:
	if not is_instance_valid(controle) or controle.golpe_preparado != self:
		return
	var poses: Array = MAOS.get(_corpo.animation, MAOS[&"idle"])
	var maos: Array = poses[mini(_corpo.frame, poses.size() - 1)]
	var lado: float = -1.0 if _corpo.flip_h else 1.0
	for i in maos.size():
		var mao: Vector2 = maos[i]
		mao.x *= lado
		var centro: Vector2 = to_local(_corpo.to_global(mao + _corpo.offset)).round()
		_desenhar_carga(centro, lado, _tempo_visual + i * 0.23)


func _desenhar_carga(centro: Vector2, lado: float, tempo: float) -> void:
	var pulso: float = (sin(tempo * TAU * 1.7) + 1.0) * 0.5
	draw_rect(Rect2(centro - Vector2(7, 4), Vector2(14, 8)), Color(0.98, 0.06, 0.37, 0.22 + pulso * 0.18))
	draw_rect(Rect2(centro - Vector2(5, 2), Vector2(10, 4)), Color(1.0, 0.21, 0.18, 0.55 + pulso * 0.22))
	draw_rect(Rect2(centro - Vector2(3, 1), Vector2(6, 2)), Color(1.0, 0.70, 0.29, 0.74 + pulso * 0.20))
	for i in 4:
		var fase: float = fposmod(tempo * 3.2 + i * 0.29, 1.0)
		var desvio := Vector2(lado * (float(i) - 1.5) * (4.0 + fase * 3.0), -3.0 - fase * 8.0 + (i % 2) * 7.0)
		var cor := Color(1.0, 0.18, 0.52, 0.92 * (1.0 - fase))
		draw_rect(Rect2((centro + desvio).round(), Vector2(3 - i % 2, 2)), cor)
