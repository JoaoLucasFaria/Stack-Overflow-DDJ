extends RefCounted

const ENTRADAS = {
	"ENEMIES": {
		"syntax_error": [
			{
				"titulo": "Conceito",
				"texto": "erro de sintaxe\n\nUm Syntax Error ocorre quando o código não respeita as regras gramaticais da linguagem de programação. Assim como uma frase pode ser escrita incorretamente, uma instrução de código pode possuir símbolos ausentes, estruturas incompletas ou palavras utilizadas de maneira inválida."
			},
			{
				"titulo": "Exemplo incorreto",
				"linguagem": "Python",
				"codigo": "def calcular_media(notas):\n    soma = 0\n\n    for nota in notas\n        soma += nota\n\n    media = soma / len(notas)\n\n    if media >= 60\n        print(\"Aprovado\")\n    else:\n        print(\"Reprovado\")\n\ncalcular_media([70, 80, 90])"
			},
			{
				"titulo": "O que está errado?",
				"texto": "As instruções `for` e `if` precisam terminar com dois-pontos em Python.\n\nSem esses símbolos, o interpretador não consegue compreender corretamente a estrutura do programa e gera um SyntaxError antes de executar suas instruções."
			},
			{
				"titulo": "Exemplo corrigido",
				"linguagem": "Python",
				"codigo": "def calcular_media(notas):\n    if not notas:\n        return\n\n    soma = 0\n\n    for nota in notas:\n        soma += nota\n\n    media = soma / len(notas)\n\n    print(f\"Media: {media:.2f}\")\n\n    if media >= 60:\n        print(\"Aprovado\")\n    else:\n        print(\"Reprovado\")\n\ncalcular_media([70, 80, 90])"
			},
			{
				"titulo": "Como evitar?",
				"texto": "- Utilize editores com destaque de sintaxe.\n- Verifique parênteses, chaves e delimitadores.\n- Respeite as regras de indentação da linguagem.\n- Leia a mensagem de erro apresentada pelo interpretador ou compilador.\n\nO exemplo corrigido também verifica se existem notas antes de calcular a média, evitando uma divisão por zero."
			}
		],
		"null_pointer": [
			{
				"titulo": "Conceito",
				"texto": "ponteiro nulo\n\nUm ponteiro armazena um endereço de memória. Quando seu valor é NULL, ele não aponta para um objeto válido.\n\nTentar acessar os dados através de um ponteiro nulo pode provocar comportamento indefinido, falhas ou encerramento inesperado do programa."
			},
			{
				"titulo": "Exemplo incorreto",
				"linguagem": "C",
				"codigo": "#include <stdio.h>\n#include <stddef.h>\n\ntypedef struct {\n    int vida;\n    int nivel;\n} Jogador;\n\nvoid exibir_jogador(Jogador *jogador) {\n    printf(\"Vida: %d\\n\", jogador->vida);\n    printf(\"Nivel: %d\\n\", jogador->nivel);\n}\n\nint main(void) {\n    Jogador *jogador = NULL;\n\n    exibir_jogador(jogador);\n\n    return 0;\n}"
			},
			{
				"titulo": "O que está errado?",
				"texto": "A função recebe um ponteiro nulo e tenta acessar os atributos `vida` e `nivel`.\n\nComo nenhum objeto válido está associado ao ponteiro, esse acesso é inválido."
			},
			{
				"titulo": "Exemplo corrigido",
				"linguagem": "C",
				"codigo": "#include <stdio.h>\n#include <stddef.h>\n\ntypedef struct {\n    int vida;\n    int nivel;\n} Jogador;\n\nvoid exibir_jogador(Jogador *jogador) {\n    if (jogador == NULL) {\n        printf(\"Jogador nao encontrado.\\n\");\n        return;\n    }\n\n    printf(\"Vida: %d\\n\", jogador->vida);\n    printf(\"Nivel: %d\\n\", jogador->nivel);\n}\n\nint main(void) {\n    Jogador personagem = {100, 1};\n\n    exibir_jogador(NULL);\n    exibir_jogador(&personagem);\n\n    return 0;\n}"
			},
			{
				"titulo": "Como evitar?",
				"texto": "Inicialize os ponteiros corretamente e verifique se possuem um endereço válido antes de acessar seus dados.\n\nA verificação contra NULL é importante, mas não garante sozinha que qualquer ponteiro diferente de NULL seja seguro. Também é necessário respeitar o tempo de vida do objeto apontado."
			}
		],
		"memory_leak": [
			{
				"titulo": "Conceito",
				"texto": "vazamento de memória\n\nUm Memory Leak ocorre quando um programa reserva memória, deixa de precisar dela, mas não a libera nem mantém uma referência que permita recuperá-la.\n\nQuando isso acontece repetidamente, o consumo de memória pode crescer progressivamente e comprometer o desempenho do sistema."
			},
			{
				"titulo": "Exemplo incorreto",
				"linguagem": "C",
				"codigo": "#include <stdio.h>\n#include <stdlib.h>\n\nvoid processar_dados(void) {\n    int *dados = malloc(100 * sizeof(int));\n\n    if (dados == NULL) {\n        return;\n    }\n\n    for (int i = 0; i < 100; i++) {\n        dados[i] = i * 2;\n    }\n\n    printf(\"Dados processados.\\n\");\n\n    // A memoria nao foi liberada.\n}\n\nint main(void) {\n    for (int i = 0; i < 10; i++) {\n        processar_dados();\n    }\n\n    return 0;\n}"
			},
			{
				"titulo": "O que está errado?",
				"texto": "Cada chamada de `processar_dados()` reserva memória utilizando `malloc()`.\n\nQuando a função termina, o ponteiro local deixa de existir, mas a região de memória continua alocada.\n\nO programa perde a referência necessária para liberá-la."
			},
			{
				"titulo": "Exemplo corrigido",
				"linguagem": "C",
				"codigo": "#include <stdio.h>\n#include <stdlib.h>\n\nvoid processar_dados(void) {\n    int *dados = malloc(100 * sizeof(int));\n\n    if (dados == NULL) {\n        return;\n    }\n\n    for (int i = 0; i < 100; i++) {\n        dados[i] = i * 2;\n    }\n\n    printf(\"Dados processados.\\n\");\n\n    free(dados);\n    dados = NULL;\n}\n\nint main(void) {\n    for (int i = 0; i < 10; i++) {\n        processar_dados();\n    }\n\n    return 0;\n}"
			},
			{
				"titulo": "Como evitar?",
				"texto": "- Libere a memória alocada quando ela não for mais necessária.\n- Defina claramente quem é responsável por cada recurso.\n- Utilize ferramentas como Valgrind e LeakSanitizer.\n- Em C++, considere ponteiros inteligentes e gerenciamento automático de recursos.\n\nO crescimento progressivo do Memory Leak dentro do jogo representa visualmente o consumo crescente de memória provocado por esse erro."
			}
		],
		"segmentation_fault": [
			{
				"titulo": "Conceito",
				"texto": "acesso inválido à memória\n\nUma Segmentation Fault pode ocorrer quando um programa tenta acessar uma região de memória inválida ou para a qual não possui permissão.\n\nEntre suas possíveis causas estão ponteiros nulos, acessos fora dos limites e utilização de memória que já foi liberada."
			},
			{
				"titulo": "Exemplo incorreto",
				"linguagem": "C",
				"codigo": "#include <stdio.h>\n#include <stdlib.h>\n\nint main(void) {\n    int *pontuacao = malloc(sizeof(int));\n\n    if (pontuacao == NULL) {\n        return 1;\n    }\n\n    *pontuacao = 100;\n\n    free(pontuacao);\n\n    // A memoria ja foi liberada.\n    *pontuacao += 50;\n\n    printf(\"%d\\n\", *pontuacao);\n\n    return 0;\n}"
			},
			{
				"titulo": "O que está errado?",
				"texto": "O programa utiliza a memória depois de liberá-la com `free()`.\n\nEsse problema é conhecido como **use-after-free**.\n\nO endereço ainda pode estar armazenado no ponteiro, mas o programa não possui mais o direito de utilizar aquela região.\n\nO comportamento é indefinido e pode resultar em uma Segmentation Fault."
			},
			{
				"titulo": "Exemplo corrigido",
				"linguagem": "C",
				"codigo": "#include <stdio.h>\n#include <stdlib.h>\n\nint main(void) {\n    int *pontuacao = malloc(sizeof(int));\n\n    if (pontuacao == NULL) {\n        return 1;\n    }\n\n    *pontuacao = 100;\n    *pontuacao += 50;\n\n    printf(\"Pontos: %d\\n\", *pontuacao);\n\n    free(pontuacao);\n    pontuacao = NULL;\n\n    return 0;\n}"
			},
			{
				"titulo": "Como evitar?",
				"texto": "Respeite o tempo de vida das regiões de memória e nunca utilize um ponteiro depois que o objeto correspondente for liberado.\n\nFerramentas como GDB e AddressSanitizer ajudam a localizar acessos inválidos.\n\nUma Segmentation Fault não é um erro específico de sintaxe, mas uma possível consequência de uma falha durante a execução."
			}
		],
		"fork_bomb": [
			{
				"titulo": "Conceito",
				"texto": "criação descontrolada de processos\n\nUma Fork Bomb ocorre quando processos começam a criar novos processos sem um mecanismo adequado de limitação.\n\nComo os processos criados também podem gerar outros processos, o crescimento pode ocorrer de maneira exponencial, consumindo memória, capacidade de processamento e recursos do sistema operacional."
			},
			{
				"titulo": "Exemplo conceitual",
				"linguagem": "Pseudocódigo não executável",
				"codigo": "Processo inicial: P0\n\nGeracao 1:\n    P0 produz novos processos.\n\nGeracao 2:\n    Os processos anteriores\n    produzem outros processos.\n\nGeracao 3:\n    A quantidade continua crescendo.\n\nProblema:\n    Nenhum limite de processos.\n    Nenhum controle de encerramento.\n    Nenhum gerenciamento de recursos."
			},
			{
				"titulo": "Exemplo seguro",
				"linguagem": "Python",
				"codigo": "import subprocess\nimport sys\n\nMAX_PROCESSOS = 3\n\ndef executar_tarefas():\n    processos = []\n\n    for numero in range(MAX_PROCESSOS):\n        processo = subprocess.Popen([\n            sys.executable,\n            \"-c\",\n            f\"print('Tarefa {numero} concluida')\"\n        ])\n\n        processos.append(processo)\n\n    for processo in processos:\n        processo.wait()\n\n    print(\"Todos os processos terminaram.\")\n\nexecutar_tarefas()"
			},
			{
				"titulo": "Como evitar?",
				"texto": "O exemplo seguro estabelece um limite de três processos e aguarda o encerramento de todos eles.\n\nEm aplicações reais, também podem ser utilizados limites do sistema operacional, filas de tarefas e pools de trabalhadores.\n\nO problema não está simplesmente em criar processos, mas em permitir que sua quantidade cresça sem controle."
			}
		],
		"child_process": [
			{
				"titulo": "Conceito",
				"texto": "processo filho\n\nUm processo filho é uma execução criada por outro processo, chamado processo pai.\n\nA criação de processos filhos é uma operação normal dos sistemas operacionais e pode ser utilizada para executar tarefas independentes."
			},
			{
				"titulo": "Exemplo",
				"linguagem": "Python",
				"codigo": "import subprocess\nimport sys\nimport os\n\nprint(\"Processo pai:\", os.getpid())\n\ncodigo_filho = \"\"\"\nimport os\n\nprint(\"Processo filho:\", os.getpid())\nprint(\"Executando uma tarefa independente.\")\n\"\"\"\n\nprocesso = subprocess.Popen([\n    sys.executable,\n    \"-c\",\n    codigo_filho\n])\n\nprint(\"Filho criado:\", processo.pid)\n\ncodigo_saida = processo.wait()\n\nprint(\"Codigo de saida:\", codigo_saida)\nprint(\"Processo pai continua executando.\")"
			},
			{
				"titulo": "Como funciona?",
				"texto": "O processo pai cria um processo filho que executa uma tarefa independente.\n\nCada processo possui seu próprio identificador, chamado PID.\n\nA chamada `wait()` permite que o pai aguarde o encerramento do filho e obtenha seu código de saída."
			},
			{
				"titulo": "Relação com o jogo",
				"texto": "Os Child Processes são criados pelo Fork Bomb e representam execuções secundárias originadas de um processo principal.\n\nUm Child Process não é necessariamente um erro de programação. O problema surge quando sua criação ou utilização deixa de ser controlada."
			}
		],
		"race_condition": [
			{
				"titulo": "Conceito",
				"texto": "condição de corrida\n\nUma Race Condition ocorre quando o resultado de uma operação depende da ordem ou do momento em que diferentes execuções acessam recursos compartilhados.\n\nSem sincronização adequada, duas execuções podem interferir uma na outra."
			},
			{
				"titulo": "Exemplo incorreto",
				"linguagem": "C++",
				"codigo": "#include <iostream>\n#include <thread>\n\nint contador = 0;\n\nvoid incrementar() {\n    for (int i = 0; i < 1000; i++) {\n        contador++;\n    }\n}\n\nint main() {\n    std::thread tarefa1(incrementar);\n    std::thread tarefa2(incrementar);\n\n    tarefa1.join();\n    tarefa2.join();\n\n    std::cout << contador << '\\n';\n}"
			},
			{
				"titulo": "O que está errado?",
				"texto": "As duas threads modificam a mesma variável sem sincronização.\n\nA operação `contador++` envolve ler, incrementar e escrever um valor.\n\nAs threads podem interferir entre si durante essas etapas.\n\nEm C++, esse acesso concorrente não sincronizado constitui uma data race e provoca comportamento indefinido. Não existe garantia de que o resultado será 2000."
			},
			{
				"titulo": "Exemplo corrigido",
				"linguagem": "C++",
				"codigo": "#include <iostream>\n#include <thread>\n#include <mutex>\n\nint contador = 0;\nstd::mutex bloqueio;\n\nvoid incrementar() {\n    for (int i = 0; i < 1000; i++) {\n        std::lock_guard<std::mutex> guarda(\n            bloqueio\n        );\n\n        contador++;\n    }\n}\n\nint main() {\n    std::thread tarefa1(incrementar);\n    std::thread tarefa2(incrementar);\n\n    tarefa1.join();\n    tarefa2.join();\n\n    std::cout << contador << '\\n';\n}"
			},
			{
				"titulo": "Como evitar?",
				"texto": "Um mutex permite proteger uma região crítica para que apenas uma thread por vez execute determinada operação.\n\nO `std::lock_guard` adquire o mutex e o libera automaticamente ao sair de seu escopo.\n\nPara operações simples, também existem tipos atômicos."
			}
		],
		"race_echo": [
			{
				"titulo": "Conceito",
				"texto": "execuções concorrentes\n\nRace Echo é uma representação fictícia criada para Stack Overflow.\n\nEle representa uma segunda execução associada a um processo principal, atuando simultaneamente com ele.\n\nNão é o nome de um erro formal de programação."
			},
			{
				"titulo": "Exemplo",
				"linguagem": "Python",
				"codigo": "from concurrent.futures import ThreadPoolExecutor\n\ndef calcular_dano(ataque):\n    return ataque[\"forca\"] * ataque[\"bonus\"]\n\nataques = [\n    {\"forca\": 10, \"bonus\": 2},\n    {\"forca\": 15, \"bonus\": 3}\n]\n\nwith ThreadPoolExecutor(max_workers=2) as executor:\n    resultados = list(\n        executor.map(calcular_dano, ataques)\n    )\n\ntotal = sum(resultados)\n\nprint(\"Resultados:\", resultados)\nprint(\"Dano total:\", total)"
			},
			{
				"titulo": "Como funciona?",
				"texto": "Duas tarefas podem ser processadas concorrentemente.\n\nCada tarefa recebe seus próprios dados e produz um resultado independente.\n\nDepois que os resultados estão disponíveis, a execução principal reúne seus valores.\n\nEssa abordagem reduz a necessidade de modificar diretamente uma variável compartilhada durante o processamento."
			},
			{
				"titulo": "Relação com o jogo",
				"texto": "Race Condition e Race Echo representam execuções que atuam em conjunto e compartilham seu estado de vida.\n\nEm programas reais, compartilhar estados exige cuidados adicionais com sincronização."
			}
		],
		"deadlock": [
			{
				"titulo": "Conceito",
				"texto": "bloqueio mútuo\n\nUm Deadlock ocorre quando duas ou mais execuções ficam esperando recursos que estão sendo mantidos umas pelas outras, impedindo que qualquer uma delas continue."
			},
			{
				"titulo": "Exemplo incorreto",
				"linguagem": "Pseudocódigo",
				"codigo": "THREAD A:\n\n    bloquear(recurso_A)\n\n    // Recurso A foi adquirido.\n    bloquear(recurso_B)\n\n    executar_tarefa()\n\n    liberar(recurso_B)\n    liberar(recurso_A)\n\n\nTHREAD B:\n\n    bloquear(recurso_B)\n\n    // Recurso B foi adquirido.\n    bloquear(recurso_A)\n\n    executar_tarefa()\n\n    liberar(recurso_A)\n    liberar(recurso_B)"
			},
			{
				"titulo": "O que está errado?",
				"texto": "Se a Thread A adquirir o recurso A enquanto a Thread B adquirir o recurso B, ambas poderão ficar esperando indefinidamente.\n\nA Thread A precisa de B para continuar.\n\nA Thread B precisa de A para continuar.\n\nNenhuma consegue liberar seu recurso porque ambas estão bloqueadas."
			},
			{
				"titulo": "Exemplo corrigido",
				"linguagem": "C++17",
				"codigo": "#include <iostream>\n#include <mutex>\n#include <thread>\n\nstd::mutex recursoA;\nstd::mutex recursoB;\n\nvoid executar_tarefa(int id) {\n    std::scoped_lock guarda(\n        recursoA,\n        recursoB\n    );\n\n    std::cout << \"Tarefa \" << id\n              << \" executada.\\n\";\n}\n\nint main() {\n    std::thread tarefa1(executar_tarefa, 1);\n    std::thread tarefa2(executar_tarefa, 2);\n\n    tarefa1.join();\n    tarefa2.join();\n}"
			},
			{
				"titulo": "Como evitar?",
				"texto": "Uma estratégia é estabelecer uma ordem consistente de aquisição de recursos.\n\nOutra alternativa é utilizar mecanismos como `std::scoped_lock`, que permitem adquirir múltiplos mutexes com um algoritmo de prevenção de deadlock entre eles.\n\nDeadlocks podem ocorrer em threads, bancos de dados, sistemas operacionais e aplicações distribuídas.\n\nAs correntes do Deadlock representam visualmente recursos e execuções presos em uma dependência circular."
			}
		],
		"out_of_bounds": [
			{
				"titulo": "Conceito",
				"texto": "acesso fora dos limites\n\nUm acesso Out of Bounds acontece quando um programa tenta utilizar uma posição que não pertence aos limites válidos de uma estrutura de dados.\n\nEm um array de cinco elementos na linguagem C, os índices válidos vão de 0 a 4."
			},
			{
				"titulo": "Exemplo incorreto",
				"linguagem": "C",
				"codigo": "#include <stdio.h>\n\nint main(void) {\n    int inventario[5] = {\n        10, 20, 30, 40, 50\n    };\n\n    int indice = 5;\n\n    printf(\n        \"Item: %d\\n\",\n        inventario[indice]\n    );\n\n    return 0;\n}"
			},
			{
				"titulo": "O que está errado?",
				"texto": "O array possui cinco elementos, mas sua última posição válida é 4.\n\nA tentativa de acessar `inventario[5]` ultrapassa os limites reservados para a estrutura.\n\nEm C, esse acesso provoca comportamento indefinido."
			},
			{
				"titulo": "Exemplo corrigido",
				"linguagem": "C",
				"codigo": "#include <stdio.h>\n\n#define TAMANHO 5\n\nvoid consultar_item(int itens[], int indice) {\n    if (indice < 0 || indice >= TAMANHO) {\n        printf(\"Indice invalido: %d\\n\", indice);\n        return;\n    }\n\n    printf(\"Item: %d\\n\", itens[indice]);\n}\n\nint main(void) {\n    int inventario[TAMANHO] = {\n        10, 20, 30, 40, 50\n    };\n\n    consultar_item(inventario, 2);\n    consultar_item(inventario, 5);\n    consultar_item(inventario, -1);\n\n    return 0;\n}"
			},
			{
				"titulo": "Como evitar?",
				"texto": "Verifique os limites inferior e superior antes de acessar uma estrutura.\n\nTenha cuidado especial com índices provenientes de usuários, arquivos, redes ou outras fontes externas.\n\nAlgumas linguagens realizam verificações automaticamente e geram exceções quando os limites são violados."
			}
		]
	},
	"EQUIPMENTS": {
		"syntax_error": [
			{
				"titulo": "Conceito",
				"texto": "análise e validação de sintaxe."
			},
			{
				"titulo": "Exemplo",
				"linguagem": "Python",
				"codigo": "import ast\n\ndef validar_codigo(codigo):\n    try:\n        ast.parse(codigo)\n        print(\"Sintaxe valida.\")\n        return True\n\n    except SyntaxError as erro:\n        print(\"Erro encontrado!\")\n        print(\"Linha:\", erro.lineno)\n        print(\"Mensagem:\", erro.msg)\n        return False\n\ncodigo = \"\"\"\ndef atacar():\n    dano = 10\n    return dano\n\"\"\"\n\nvalidar_codigo(codigo)"
			},
			{
				"titulo": "Explicação",
				"texto": "O módulo `ast` permite analisar a estrutura sintática de um código Python.\n\nA função `ast.parse()` verifica se o texto pode ser convertido em uma árvore sintática, sem executar suas instruções.\n\nSe a estrutura for inválida, uma exceção SyntaxError será gerada.\n\nEssa análise não garante que o programa esteja livre de erros lógicos ou de execução."
			}
		],
		"null_pointer": [
			{
				"titulo": "Conceito",
				"texto": "validação de referências."
			},
			{
				"titulo": "Exemplo",
				"linguagem": "Python",
				"codigo": "jogadores = {\n    \"player1\": {\n        \"nome\": \"Broken Code\",\n        \"vida\": 100\n    }\n}\n\ndef aplicar_dano(identificador, dano):\n    alvo = jogadores.get(identificador)\n\n    if alvo is None:\n        print(\"Alvo nao encontrado.\")\n        return False\n\n    alvo[\"vida\"] = max(\n        0,\n        alvo[\"vida\"] - dano\n    )\n\n    print(\"Vida restante:\", alvo[\"vida\"])\n    return True\n\naplicar_dano(\"player1\", 20)\naplicar_dano(\"player2\", 20)"
			},
			{
				"titulo": "Explicação",
				"texto": "O método `get()` retorna None quando a chave não existe no dicionário.\n\nAntes de modificar os atributos do alvo, o programa verifica se ele realmente foi encontrado.\n\nEssa validação evita a tentativa de acessar uma referência inexistente.\n\nNone em Python é um objeto especial que representa ausência de valor, não um ponteiro de memória diretamente manipulável como NULL em C."
			}
		],
		"memory_leak": [
			{
				"titulo": "Conceito",
				"texto": "gerenciamento automático de recursos."
			},
			{
				"titulo": "Exemplo",
				"linguagem": "Python",
				"codigo": "def salvar_registro(mensagem):\n    try:\n        with open(\n            \"registro.txt\",\n            \"a\",\n            encoding=\"utf-8\"\n        ) as arquivo:\n\n            arquivo.write(mensagem + \"\\n\")\n\n        print(\"Registro salvo.\")\n\n    except OSError as erro:\n        print(\"Falha ao salvar:\", erro)\n\nsalvar_registro(\"Sistema iniciado.\")\nsalvar_registro(\"Processamento concluido.\")"
			},
			{
				"titulo": "Explicação",
				"texto": "Arquivos são recursos do sistema operacional e precisam ser fechados quando deixam de ser necessários.\n\nA instrução `with` utiliza um gerenciador de contexto, garantindo o fechamento do arquivo mesmo quando ocorre uma exceção dentro do bloco.\n\nEsse padrão representa uma forma de proteção contra o gerenciamento incorreto de recursos."
			}
		],
		"segmentation_fault": [
			{
				"titulo": "Conceito",
				"texto": "operações seguras sobre regiões de memória."
			},
			{
				"titulo": "Exemplo",
				"linguagem": "C",
				"codigo": "#include <stdio.h>\n#include <string.h>\n\nint copiar_texto(\n    char *destino,\n    size_t capacidade,\n    const char *origem\n) {\n    if (destino == NULL || origem == NULL) {\n        return 0;\n    }\n\n    size_t tamanho = strlen(origem);\n\n    if (tamanho >= capacidade) {\n        return 0;\n    }\n\n    memcpy(destino, origem, tamanho + 1);\n\n    return 1;\n}\n\nint main(void) {\n    char mensagem[16];\n\n    if (copiar_texto(\n        mensagem, sizeof(mensagem), \"0xDEAD\"\n    )) {\n        printf(\"%s\\n\", mensagem);\n    }\n\n    return 0;\n}"
			},
			{
				"titulo": "Explicação",
				"texto": "Ao copiar dados para uma região de memória, é necessário conhecer sua capacidade.\n\nA função verifica se os ponteiros não são nulos e se o texto cabe no destino, incluindo o caractere terminador.\n\nO exemplo pressupõe que a origem seja uma string válida e que a capacidade informada corresponda ao espaço realmente disponível.\n\nEsses cuidados ajudam a prevenir acessos inválidos e corrupção de memória."
			}
		],
		"fork_bomb": [
			{
				"titulo": "Conceito",
				"texto": "duplicação controlada de processos."
			},
			{
				"titulo": "Exemplo",
				"linguagem": "Python em Linux/POSIX",
				"codigo": "import os\n\nprint(\"Processo original:\", os.getpid(), flush=True)\n\npid = os.fork()\n\nif pid == 0:\n    print(\n        \"Processo filho:\",\n        os.getpid(),\n        flush=True\n    )\n\n    print(\"Executando tarefa secundaria.\", flush=True)\n    os._exit(0)\n\nelse:\n    print(\"Filho criado:\", pid)\n\n    os.waitpid(pid, 0)\n\n    print(\"Processo filho encerrado.\")\n    print(\"Processo original continua.\")"
			},
			{
				"titulo": "Explicação",
				"texto": "A função `fork()` cria um novo processo a partir do processo atual.\n\nNo filho, o valor retornado é zero.\n\nNo pai, o valor retornado é o identificador do filho.\n\nO exemplo cria apenas um processo filho, sem repetição ou recursão, e aguarda seu encerramento utilizando `waitpid()`.\n\nEssa função está disponível em sistemas POSIX, como Linux, mas não é oferecida diretamente pelo Python no Windows.\n\nA isca do jogo representa uma interpretação fictícia dessa duplicação de processos."
			}
		],
		"race_condition": [
			{
				"titulo": "Conceito",
				"texto": "proteção de recursos compartilhados."
			},
			{
				"titulo": "Exemplo",
				"linguagem": "C++",
				"codigo": "#include <iostream>\n#include <mutex>\n#include <thread>\n\nstd::mutex bloqueio;\nint saldo = 100;\n\nvoid depositar(int valor) {\n    std::lock_guard<std::mutex> guarda(\n        bloqueio\n    );\n\n    saldo += valor;\n\n    std::cout << \"Deposito: \" << valor\n              << \" | Saldo: \" << saldo\n              << '\\n';\n}\n\nint main() {\n    std::thread tarefa1(depositar, 50);\n    std::thread tarefa2(depositar, 25);\n\n    tarefa1.join();\n    tarefa2.join();\n\n    std::cout << \"Saldo final: \"\n              << saldo << '\\n';\n}"
			},
			{
				"titulo": "Explicação",
				"texto": "Um mutex impede que múltiplas threads acessem simultaneamente uma região crítica protegida pelo mesmo bloqueio.\n\nA operação `lock()` adquire o bloqueio, enquanto `unlock()` o libera.\n\nNo exemplo, `std::lock_guard` realiza essas operações automaticamente, reduzindo o risco de esquecer de liberar o mutex.\n\nO saldo final será 175, independentemente da ordem dos depósitos.\n\nUm mutex real protege recursos compartilhados; ele não paralisa arbitrariamente outros processos como o equipamento do jogo."
			}
		],
		"deadlock": [
			{
				"titulo": "Conceito",
				"texto": "cancelamento cooperativo de tarefas."
			},
			{
				"titulo": "Exemplo",
				"linguagem": "Python",
				"codigo": "import threading\nimport time\n\ncancelamento = threading.Event()\n\ndef executar_tarefa():\n    while not cancelamento.wait(0.5):\n        print(\"Processando dados...\")\n\n    print(\"Cancelamento recebido.\")\n    print(\"Encerrando tarefa com seguranca.\")\n\ntarefa = threading.Thread(\n    target=executar_tarefa\n)\n\ntarefa.start()\n\ntime.sleep(2)\n\nprint(\"Solicitando interrupcao.\")\n\ncancelamento.set()\ntarefa.join()\n\nprint(\"Tarefa encerrada.\")"
			},
			{
				"titulo": "Explicação",
				"texto": "Em vez de encerrar uma thread abruptamente, o programa utiliza um evento para solicitar seu cancelamento.\n\nA tarefa verifica periodicamente se recebeu essa solicitação.\n\nIsso permite que ela finalize suas operações de maneira controlada.\n\nInterromper uma execução de forma abrupta pode deixar arquivos, conexões ou recursos em estados inconsistentes.\n\nO nome `interrupt()` representa o equipamento do jogo, não uma função universal de cancelamento."
			}
		],
		"out_of_bounds": [
			{
				"titulo": "Conceito",
				"texto": "validação de coordenadas e limites."
			},
			{
				"titulo": "Exemplo",
				"linguagem": "Python",
				"codigo": "LARGURA = 10\nALTURA = 8\n\ndef validar_posicao(x, y):\n    dentro_x = 0 <= x < LARGURA\n    dentro_y = 0 <= y < ALTURA\n\n    return dentro_x and dentro_y\n\ndef mover_entidade(x, y):\n    if not validar_posicao(x, y):\n        print(\"OUT OF BOUNDS!\")\n        print(\"Movimento rejeitado.\")\n        return False\n\n    print(f\"Movimento permitido: ({x}, {y})\")\n    return True\n\nmover_entidade(4, 3)\nmover_entidade(9, 7)\nmover_entidade(10, 4)\nmover_entidade(-1, 2)"
			},
			{
				"titulo": "Explicação",
				"texto": "O programa define uma região válida utilizando limites horizontais e verticais.\n\nAntes de movimentar uma entidade, verifica se as coordenadas pertencem a essa região.\n\nEsse conceito é utilizado em jogos, matrizes, imagens, interfaces e sistemas que trabalham com posições espaciais.\n\nA validação evita que operações utilizem posições inexistentes.\n\nO equipamento bounds.check() transforma esse conceito em uma região que pune inimigos quando seus limites são violados."
			}
		]
	},
	"DATA CACHE": {
		"restore_point": [
			{
				"titulo": "Conceito",
				"texto": "snapshots e pontos de recuperação."
			},
			{
				"titulo": "Exemplo",
				"linguagem": "Python",
				"codigo": "from copy import deepcopy\n\nsistema = {\n    \"vida\": 100,\n    \"nivel\": 3,\n    \"configuracoes\": {\n        \"volume\": 80\n    }\n}\n\nponto_restauracao = deepcopy(sistema)\n\nsistema[\"vida\"] = 25\nsistema[\"nivel\"] = 4\nsistema[\"configuracoes\"][\"volume\"] = 10\n\nprint(\"Estado alterado:\", sistema)\n\nsistema = deepcopy(ponto_restauracao)\n\nprint(\"Estado restaurado:\", sistema)"
			},
			{
				"titulo": "Explicação",
				"texto": "Um snapshot registra o estado de um sistema em determinado momento.\n\nEsse registro pode ser utilizado posteriormente para recuperar informações anteriores.\n\nO método `deepcopy()` cria uma cópia independente, incluindo estruturas internas como dicionários aninhados.\n\nSem essa cópia, alterações nos dados originais poderiam afetar também o ponto de restauração.\n\nNo jogo, restore_point() representa a recuperação de parte da vida do jogador."
			}
		],
		"system_restore": [
			{
				"titulo": "Conceito",
				"texto": "recuperação após falhas."
			},
			{
				"titulo": "Exemplo",
				"linguagem": "Python",
				"codigo": "from copy import deepcopy\n\nestado = {\n    \"saldo\": 100,\n    \"operacoes\": []\n}\n\ncheckpoint = deepcopy(estado)\n\ndef realizar_compra(valor):\n    estado[\"saldo\"] -= valor\n    estado[\"operacoes\"].append(valor)\n\n    if estado[\"saldo\"] < 0:\n        raise ValueError(\"Saldo insuficiente\")\n\ntry:\n    realizar_compra(150)\n\nexcept ValueError as erro:\n    print(\"Falha detectada:\", erro)\n\n    estado = deepcopy(checkpoint)\n\n    print(\"Estado anterior recuperado.\")\n\nprint(\"Saldo:\", estado[\"saldo\"])\nprint(\"Operacoes:\", estado[\"operacoes\"])"
			},
			{
				"titulo": "Explicação",
				"texto": "Antes de realizar uma operação que pode falhar, o programa armazena seu estado atual.\n\nCaso uma exceção aconteça, restaura o estado anterior.\n\nEsse conceito é conhecido como rollback e está presente em bancos de dados, sistemas transacionais e mecanismos de recuperação.\n\nO exemplo representa uma recuperação simplificada em memória. Sistemas reais podem exigir registros persistentes, transações e backups.\n\nNo jogo, system.restore() permite recuperar o processo do jogador após sua derrota."
			}
		],
		"patch_reroll": [
			{
				"titulo": "Conceito",
				"texto": "seleção aleatória sem repetição."
			},
			{
				"titulo": "Exemplo",
				"linguagem": "Python",
				"codigo": "import random\n\npatches = [\n    \"stack_compression\",\n    \"overclock\",\n    \"cache_hit\",\n    \"parallel_execution\",\n    \"memory_pool\"\n]\n\ndef sortear_recompensas():\n    return random.sample(patches, 3)\n\nopcoes = sortear_recompensas()\n\nprint(\"Opcoes iniciais:\")\n\nfor patch in opcoes:\n    print(\"-\", patch)\n\nnovas_opcoes = sortear_recompensas()\n\nprint(\"\\nNovas opcoes:\")\n\nfor patch in novas_opcoes:\n    print(\"-\", patch)"
			},
			{
				"titulo": "Explicação",
				"texto": "A função `random.sample()` seleciona elementos aleatórios de uma coleção sem repetir uma mesma posição dentro do sorteio.\n\nNesse exemplo, três alternativas são apresentadas ao usuário.\n\nUm novo sorteio gera outra seleção, embora alguns elementos do primeiro sorteio possam aparecer novamente.\n\nEsse conceito é utilizado em geração procedural, sistemas de recompensas e seleção aleatória de dados.\n\nOs nomes apresentados no código são ilustrativos."
			}
		],
		"fast_travel": [
			{
				"titulo": "Conceito",
				"texto": "mapeamento de identificadores e recuperação de posições."
			},
			{
				"titulo": "Exemplo",
				"linguagem": "Python",
				"codigo": "breakpoints = {\n    \"inicio\": (0, 0),\n    \"setor_1\": (120, 450),\n    \"setor_2\": (800, 200)\n}\n\ndescobertos = {\n    \"inicio\",\n    \"setor_1\"\n}\n\ndef viajar(destino):\n    if destino not in breakpoints:\n        print(\"Destino inexistente.\")\n        return None\n\n    if destino not in descobertos:\n        print(\"Destino nao descoberto.\")\n        return None\n\n    posicao = breakpoints[destino]\n\n    print(\"Viajando para:\", destino)\n    print(\"Coordenadas:\", posicao)\n\n    return posicao\n\nviajar(\"setor_1\")\nviajar(\"setor_2\")"
			},
			{
				"titulo": "Explicação",
				"texto": "Um dicionário associa identificadores a valores.\n\nNesse exemplo, cada identificador representa uma localização e está associado às suas coordenadas.\n\nO programa também utiliza um conjunto para registrar os destinos descobertos.\n\nAntes de recuperar uma posição, verifica se o destino existe e se está disponível.\n\nEsse padrão é utilizado em sistemas de navegação, mapas, registros de objetos e tabelas de busca.\n\nNo jogo, fast.travel() permite viajar para um Breakpoint previamente descoberto."
			}
		],
		"patch_refactor": [
			{
				"titulo": "Conceito",
				"texto": "refatoração de código."
			},
			{
				"titulo": "Código original",
				"linguagem": "Python",
				"codigo": "def exibir_personagem(nome, vida, nivel):\n    print(\"================\")\n    print(\"Nome:\", nome)\n    print(\"Vida:\", vida)\n    print(\"Nivel:\", nivel)\n    print(\"================\")\n\ndef exibir_inimigo(nome, vida, nivel):\n    print(\"================\")\n    print(\"Nome:\", nome)\n    print(\"Vida:\", vida)\n    print(\"Nivel:\", nivel)\n    print(\"================\")\n\nexibir_personagem(\"Broken Code\", 100, 1)\nexibir_inimigo(\"Syntax Error\", 3, 1)"
			},
			{
				"titulo": "Problema estrutural",
				"texto": "As duas funções realizam exatamente a mesma operação.\n\nIsso não impede o programa de funcionar, mas cria duplicação de código e dificulta sua manutenção.\n\nCaso seja necessário alterar a apresentação das informações, ambas as funções precisarão ser modificadas."
			},
			{
				"titulo": "Código refatorado",
				"linguagem": "Python",
				"codigo": "def exibir_entidade(nome, vida, nivel):\n    print(\"================\")\n    print(\"Nome:\", nome)\n    print(\"Vida:\", vida)\n    print(\"Nivel:\", nivel)\n    print(\"================\")\n\ndef exibir_personagem(nome, vida, nivel):\n    exibir_entidade(nome, vida, nivel)\n\ndef exibir_inimigo(nome, vida, nivel):\n    exibir_entidade(nome, vida, nivel)\n\nexibir_personagem(\"Broken Code\", 100, 1)\nexibir_inimigo(\"Syntax Error\", 3, 1)"
			},
			{
				"titulo": "Explicação",
				"texto": "A refatoração procura melhorar a organização interna do código sem alterar seu comportamento externo.\n\nNesse exemplo, a lógica duplicada foi extraída para uma função reutilizável.\n\nAs funções originais continuam disponíveis e produzem os mesmos resultados.\n\nBenefícios:\n\n- Menor duplicação.\n- Melhor manutenção.\n- Maior reutilização.\n- Menor chance de inconsistências.\n- Código mais organizado.\n\nNo jogo, patch.refactor() utiliza uma interpretação fictícia desse conceito para modificar os Patches da build."
			}
		]
	}
}
