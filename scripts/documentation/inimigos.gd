extends RefCounted

# ID e comportamento. Chefes incluem a descricao conceitual ja existente.
const ENTRADAS = [
	["syntax_error", "Prepara um bote e avança contra o alvo."],
	["null_pointer", "Mantém distância, teletransporta-se e dispara ondas de sinal."],
	["memory_leak", "Cresce com o tempo, salta e lança ondas no impacto."],
	["segmentation_fault", "Fixa-se à parede e dispara contra o alvo."],
	["fork_bomb", "Permanece sob uma superfície e cria Child Processes até o limite simultâneo indicado."],
	["child_process", "É criado pela Fork Bomb e persegue o jogador."],
	["race_condition", "Atua em conjunto com Race Echo e compartilha vida com ele."],
	["race_echo", "Eco humanoide que atua junto à Race Condition e faz investidas."],
	["deadlock", "Controla espaço com correntes que desaceleram o jogador."],
	["out_of_bounds", "Locomove-se pelas superfícies e realiza investidas."],
	["boss_1", "Programa sob a proteção do núcleo Linux. Desativar o núcleo abre uma janela de vulnerabilidade.", "Linux é um núcleo de sistema operacional. Entre suas funções estão gerenciar processos e mediar o acesso à memória e a outros recursos. O escudo do combate é uma representação fictícia de proteção."],
	["woodbreaker", "Usa golpes pesados de teclado e muda para OVERCLOCK durante a luta.", "Overclock é operar hardware a uma frequência acima da especificação nominal. Pode aumentar o desempenho, a temperatura e o consumo, além de comprometer a estabilidade."],
	["stonemaker", "Alterna fases com ataques ágeis de giz e Dash Clash.", "Uma máquina de estados descreve condições como preparação, ataque e recuperação, com regras explícitas para passar de uma a outra. Dash Clash é uma mecânica fictícia do chefe."]
]

static func criar() -> Array[Dictionary]:
	var entradas: Array[Dictionary] = []
	for dados in ENTRADAS:
		var id: String = dados[0]
		var chefe: bool = id in ["boss_1", "woodbreaker", "stonemaker"]
		var arquivo: String = id if chefe or id in ["race_echo", "child_process"] else "inimigo_" + id
		var pasta := "bosses" if chefe else "inimigos"
		var cena := load("res://cenas/%s/%s.tscn" % [pasta, arquivo]) as PackedScene
		var nome := str(Catalogo.propriedade(cena, "nome_exibicao" if chefe else "nome_visivel"))
		var chave_hp: String = {"woodbreaker": "hp_woodbreaker", "stonemaker": "hp_stonemaker"}.get(id, "vida_maxima")
		var hp: Variant = Catalogo.propriedade(cena, chave_hp)
		var mecanica := "%s HP" % hp
		var textura: Texture2D
		match id:
			"boss_1":
				textura = Catalogo.quadro(preload("res://assets/bosses/boss_1/professor.png"), 5, 4, 11)
			"woodbreaker":
				nome = "WOODBREAKER"
				textura = Catalogo.quadro(preload("res://assets/bosses/woodbreaker/corpo.png"), 4, 5, 0)
			"stonemaker":
				nome = "STONEMAKER"
				textura = Catalogo.quadro(preload("res://assets/bosses/stonemaker/corpo.png"), 8, 6, 8)
			_:
				var folha: Texture2D = Catalogo.propriedade(cena, "texture", "Visual")
				var colunas := maxi(1, int(str(Catalogo.propriedade(cena, "hframes", "Visual"))))
				var linhas := maxi(1, int(str(Catalogo.propriedade(cena, "vframes", "Visual"))))
				textura = Catalogo.quadro(folha, colunas, linhas, int(str(Catalogo.propriedade(cena, "frame", "Visual"))))
		match id:
			"memory_leak":
				mecanica = "%s HP iniciais · %s HP no crescimento máximo" % [hp, int(hp) + int(Catalogo.propriedade(cena, "vida_extra_no_maximo"))]
			"fork_bomb":
				mecanica += " · Até %s filhos simultâneos" % Catalogo.propriedade(cena, "maximo_filhos")
			"child_process":
				mecanica += " · Sem drop próprio"
			"race_echo":
				nome = "Race Echo"
				mecanica = "Vida compartilhada com Race Condition · Sem drop próprio"
		entradas.append({
			"id": id, "nome": nome, "categoria": "BOSSES" if chefe else "ENEMIES",
			"sprite": textura, "mecanica": mecanica, "jogo": dados[1],
			"conceito": dados[2] if chefe else "",
		})
	return entradas

const Catalogo = preload("res://scripts/documentation/recursos.gd")
