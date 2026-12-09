extends Node2D

const CODIGO: Array[String] = ["while(true) { spawn_keys(); }", "return launch_keys();", "if core.online: exec()", "</>  sync();  0xDEAD", "void attack() { flush(); }"]
var tamanho: Vector2
var ativo: bool = false
var tempo: float = 0.0
var energia: float = 1.0


func mostrar(disparando: bool, brilho: float) -> void:
	ativo = disparando
	energia = brilho
	show()
	queue_redraw()


func _draw() -> void:
	var caixa := Rect2(-tamanho * 0.5, tamanho)
	var fase: float = 0.72 + 0.28 * sin(tempo * TAU * 5.0)
	var principal := Color("#51edff") if ativo else Color("#ffbc45")
	var contraste := Color("#ff5cdb") if ativo else Color("#e06b32")
	var alfa: float = energia if ativo else fase
	draw_rect(caixa, Color("#192b55", 0.86 * alfa) if ativo else Color("#863d15", 0.24 * alfa))
	draw_rect(Rect2(caixa.position, Vector2(tamanho.x, 2)), Color(principal, alfa))
	draw_rect(Rect2(Vector2(caixa.position.x, caixa.end.y - 2), Vector2(tamanho.x, 2)), Color(contraste, alfa))
	var largura: int = maxi(1, floori(tamanho.x))
	var texto_fps: float = 130.0 if ativo else 40.0
	for i in ceili(tamanho.x / 42.0):
		var x: float = caixa.position.x + posmod(i * 42 + floori(tempo * texto_fps), largura)
		var l: float = minf(13.0 + i % 4 * 4.0, caixa.end.x - x)
		var y: float = caixa.position.y + clampf(3.0 + posmod(i * 7, 21), 3.0, tamanho.y - 3.0)
		draw_rect(Rect2(x, y, l, 1), Color(contraste if i % 3 == 0 else principal, alfa * 0.42))
	if tamanho.y < 18.0:
		return
	var fonte: Font = ThemeDB.fallback_font
	var passo: int = 213
	var deslocamento: int = posmod(floori(tempo * texto_fps), passo)
	var inicio: int = deslocamento - passo
	for coluna in range(inicio, largura, passo):
		var indice: int = posmod(floori(float(coluna - deslocamento) / passo), CODIGO.size())
		var codigo: String = CODIGO[indice] if ativo else CODIGO[indice].left(10)
		var x: float = caixa.position.x + coluna
		if x < caixa.position.x + 4 or x + 140 > caixa.end.x:
			continue
		draw_string(fonte, Vector2(x, 4), codigo, HORIZONTAL_ALIGNMENT_LEFT, 163, 11, Color(principal.lightened(0.36), alfa * (1.0 if ativo else 0.76)))
