extends RefCounted

const Recursos = preload("res://scripts/documentation/recursos.gd")

# ID, origem e efeito em jogo.
const EQUIPAMENTOS = [
	["syntax_error", "Syntax Error", "Fortalece o alcance e o dano do próximo ataque básico."],
	["null_pointer", "Null Pointer", "Arma no chão uma armadilha que causa dano e teletransporta a vítima para trás."],
	["memory_leak", "Memory Leak", "Absorve uma instância de dano e repele inimigos móveis próximos."],
	["segmentation_fault", "Segmentation Fault", "Dispara um projétil horizontal na direção em que o jogador está virado."],
	["fork_bomb", "Fork Bomb", "Cria uma isca combatível que atrai inimigos comuns próximos."],
	["race_condition", "Race Condition", "Imobiliza inimigos comuns e desacelera chefes temporariamente."],
	["deadlock", "Deadlock", "Interrompe ataques, inclusive os ataques elegíveis de chefes."],
	["out_of_bounds", "Out of Bounds", "Cria uma região temporária. Cada inimigo que cruza seus limites para fora pode sofrer dano uma vez. Chefes na área desaceleram."]
]
const PARAMETROS = {
	"custo_overflow": ["Custo de Stack", ""],
	"recarga_segundos": ["Recarga", " s"],
	"dano": ["Dano", ""],
	"dano_adicional": ["Dano adicional", ""],
	"alcance_adicional": ["Alcance adicional", " px"],
	"distancia_maxima": ["Alcance máximo", " px"],
	"distancia_teleporte": ["Distância de teleporte", " px"],
	"duracao_maxima": ["Duração máxima", " s"],
	"duracao": ["Duração", " s"],
	"vida_maxima": ["Vida da isca", " HP"],
	"alcance_aggro": ["Alcance da atração", " px"],
	"alcance_empurrao": ["Alcance do recuo", " px"],
	"duracao_empurrao": ["Duração do recuo", " s"],
	"raio": ["Raio", " px"],
	"duracao_inimigos": ["Imobilização", " s"],
	"duracao_lentidao_boss": ["Lentidão de chefes", " s"],
	"duracao_interrupcao": ["Interrupção", " s"],
	"largura": ["Largura", " px"],
	"altura": ["Altura", " px"]
}

static func criar() -> Array[Dictionary]:
	var entradas: Array[Dictionary] = []
	for dados in EQUIPAMENTOS:
		var id := StringName(dados[0])
		var parametros := PackedStringArray()
		for chave in PARAMETROS:
			var valor: Variant = Recursos.propriedade(EquipamentosAtivos.CENAS[id], chave)
			if valor != null:
				parametros.append("%s %s%s" % [PARAMETROS[chave][0], str(valor).replace(".", ","), PARAMETROS[chave][1]])
		entradas.append({
			"id": id, "nome": EquipamentosAtivos.NOMES[id], "categoria": "EQUIPMENTS",
			"sprite": IconesEquipamentos.obter(id), "mecanica": " · ".join(parametros),
			"origem": dados[1], "jogo": dados[2],
		})
	for id in InventarioUtilitarios.ITENS:
		entradas.append({
			"id": id, "nome": InventarioUtilitarios.NOMES[id], "categoria": "DATA CACHE",
			"sprite": IconesUtilitarios.obter(id), "origem": "Data Cache",
			"jogo": InventarioUtilitarios.DESCRICOES[id],
		})
	var sprites: SpriteFrames = preload("res://assets/jogador/broken_code.tres")
	entradas.append({
		"id": &"recovery_flask", "nome": "Recovery Flask / restore()", "categoria": "RECOVERY",
		"sprite": sprites.get_frame_texture(&"restore", 1), "origem": "Recurso inicial do jogador",
		"mecanica": "[C] · %d cargas · %d%% da vida máxima por uso · %s s de preparação" % [
			Jogador.RECOVERY_FLASK_CAPACIDADE, roundi(Jogador.RECOVERY_FLASK_FRACAO_CURA * 100),
			str(Jogador.RECOVERY_FLASK_DURACAO).replace(".", ",")],
		"jogo": "Restaura vida se houver uma carga e o jogador estiver ferido. Descansar em um BREAKPOINT repõe as cargas. Sofrer dano interrompe a preparação.",
		"conceito": "A recuperação de estado pode restaurar apenas parte de um sistema. Aqui a vida aumenta até o limite, sem reiniciar o processo inteiro.",
		"linguagem": "Pseudocódigo do jogo", "codigo": "se há_carga e vida < vida_máxima:\n    vida = mínimo(vida_máxima, vida + cura)\n    consumir_carga()",
	})
	return entradas
