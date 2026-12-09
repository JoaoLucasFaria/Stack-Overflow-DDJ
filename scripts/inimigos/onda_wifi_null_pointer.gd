extends Area2D

const ALVOS = preload("res://scripts/inimigos/alvos_hostis.gd")
## Cursor de referencia invalida que atravessa paredes e plataformas.
const CONTORNO_CURSOR: PackedVector2Array = [
	Vector2(21, 0), Vector2(-12, -14), Vector2(-7, -3), Vector2(-16, 3),
	Vector2(-12, 10), Vector2(-3, 5), Vector2(1, 13), Vector2(21, 0),
]

var direcao: Vector2 = Vector2.LEFT
var velocidade: float = 330.0
var dano: int = 1
var alcance_maximo: float = 470.0
var percorrido: float = 0.0


func configurar(nova_direcao: Vector2, nova_velocidade: float, novo_dano: int, novo_alcance: float) -> void:
	direcao = nova_direcao.normalized() if not nova_direcao.is_zero_approx() else Vector2.LEFT
	velocidade = nova_velocidade
	dano = novo_dano
	alcance_maximo = novo_alcance


func _ready() -> void:
	# O cursor passa atraves de paredes e plataformas.
	collision_layer = 0
	collision_mask = 1 | ALVOS.CAMADA_ISCA
	monitoring = true
	var formato: CircleShape2D = CircleShape2D.new()
	formato.radius = 23.0
	var colisao: CollisionShape2D = CollisionShape2D.new()
	colisao.shape = formato
	add_child(colisao)
	body_entered.connect(_ao_tocar_corpo)
	area_entered.connect(_ao_tocar_isca)
	queue_redraw()


func _physics_process(delta: float) -> void:
	var passo: float = velocidade * delta
	global_position += direcao * passo
	percorrido += passo
	queue_redraw()
	if percorrido >= alcance_maximo:
		queue_free()


func _ao_tocar_corpo(corpo: Node2D) -> void:
	if corpo is Jogador and not is_queued_for_deletion():
		queue_free()
		ALVOS.ferir(corpo, dano, global_position)


func _ao_tocar_isca(area: Area2D) -> void:
	var isca := area.get_parent() as Node2D
	if not is_queued_for_deletion() and ALVOS.isca_ativa(isca):
		queue_free()
		ALVOS.ferir(isca, dano, global_position)


func _draw() -> void:
	# O bico aponta na direcao da trajetoria, sem girar a forma de colisao.
	draw_set_transform(Vector2.ZERO, direcao.angle())
	var fase: int = floori(percorrido / 5.0)
	for indice in 7:
		var x: float = -22.0 - posmod(fase * 3 + indice * 7, 14)
		var y: float = posmod(fase + indice * 5, 17) - 8.0
		var cor := Color("#df58ea") if indice % 2 == 0 else Color("#51ddea")
		cor.a = 0.24 + 0.45 * (x + 36.0) / 14.0
		draw_rect(Rect2(Vector2(x, y), Vector2(2.0 + indice % 3, 1.0 + indice % 2)), cor)

	draw_colored_polygon(CONTORNO_CURSOR.slice(0, -1), Color("#1a1237"))
	draw_polyline(CONTORNO_CURSOR, Color("#59e7fa"), 2.0)
	draw_polyline(PackedVector2Array([Vector2(-10, -11), Vector2(16, 0), Vector2(3, 9)]), Color("#d1fbff"), 1.5)
	draw_line(Vector2(-13, 5), Vector2(-5, 1), Color("#f762d5"), 2.0)
	draw_rect(Rect2(Vector2(-4.0 + fase % 4, -2.0), Vector2(4, 1)), Color("#bf67ee"))
