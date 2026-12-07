extends SceneTree
# Prova da camada 1: os cinco passos do tutorial, avanco por evento certo, evento errado,
# evento repetido, textos, progresso, estado malformado e pureza do modulo.
# Roda sem tela: Godot --headless --path . --script tools/teste_tutorial.gd --quit

const TUTORIAL := preload("res://scripts/sim/tutorial.gd")

# Total esperado de provas: o N é um contrato, não um acidente da máquina.
# Uma prova que aborta antes de contar (SCRIPT ERROR na avaliação do argumento
# do _ok, por exemplo) não soma em provas nem em falhas, então só o total
# entrega o aborto.
const TOTAL_ESPERADO := 113

var provas := 0
var falhas := 0


func _initialize() -> void:
	print("== teste do tutorial ==")
	_conferir_passos()
	_conferir_caminho_feliz()
	_conferir_evento_errado()
	_conferir_depois_do_fim()
	_conferir_textos()
	_conferir_malformado()
	_conferir_pureza()
	print("")
	if provas != TOTAL_ESPERADO:
		print("FALHOU: TESTE DO TUTORIAL: contou %d provas, esperava %d" % [provas, TOTAL_ESPERADO])
		falhas += 1
	print("provas: %d | falhas: %d" % [provas, falhas])
	if falhas > 0:
		print("TESTE DO TUTORIAL FALHOU")
		quit(1)
	else:
		print("TESTE DO TUTORIAL OK")
		quit(0)


func _ok(condicao: bool, texto: String) -> void:
	provas += 1
	if not condicao:
		falhas += 1
		print("FALHA: " + texto)


# ------------------------------------------------------------------ 1: tabela

func _conferir_passos() -> void:
	var lista: Array = TUTORIAL.passos()
	_ok(lista.size() == 5, "sao cinco passos")
	_ok(String(lista[0]["chave"]) == TUTORIAL.SELECIONAR_COLONO, "o primeiro passo pede o colono")
	_ok(String(lista[1]["chave"]) == TUTORIAL.FUNDAR, "o segundo passo pede fundar")
	_ok(String(lista[2]["chave"]) == TUTORIAL.ABRIR_CIDADE, "o terceiro passo pede abrir a cidade")
	_ok(String(lista[3]["chave"]) == TUTORIAL.ESCOLHER_PRODUCAO, "o quarto passo pede a producao")
	_ok(String(lista[4]["chave"]) == TUTORIAL.VIRAR_TURNO, "o quinto passo pede virar o turno")

	var chaves := []
	var indices_ok := true
	var titulo_curto := true
	var texto_com_acao := true
	for bruto in lista:
		var passo: Dictionary = bruto
		chaves.append(String(passo["chave"]))
		if int(passo["indice"]) != chaves.size() - 1:
			indices_ok = false
		if String(passo["titulo"]).length() > 30:
			titulo_curto = false
		var texto := String(passo["texto"])
		if not (texto.contains("Clique") or texto.contains("aperte") or texto.contains("Aperte")):
			texto_com_acao = false
	_ok(indices_ok, "o indice de cada passo bate com a posicao")
	_ok(chaves.size() == 5, "cada passo tem chave")
	_ok(_distintos(chaves), "as chaves nao se repetem")
	_ok(titulo_curto, "todo titulo cabe em 30 caracteres")
	_ok(texto_com_acao, "todo texto diz o que fazer com o mouse ou com a tecla")

	var primeiro: Dictionary = lista[0]
	_ok(primeiro.has("indice") and primeiro.has("chave") and primeiro.has("titulo") and primeiro.has("texto"),
		"o passo carrega as quatro chaves")
	_ok(TUTORIAL.passos().size() == TUTORIAL.passos().size(), "a tabela e estavel entre chamadas")
	_ok(String(TUTORIAL.passos()[0]["chave"]) == String(TUTORIAL.passos()[0]["chave"]), "a tabela nao muda sozinha")


func _distintos(lista: Array) -> bool:
	var vistos := []
	for item in lista:
		if vistos.has(item):
			return false
		vistos.append(item)
	return true


# ------------------------------------------------------------------ 2: caminho feliz

func _conferir_caminho_feliz() -> void:
	var estado: Dictionary = TUTORIAL.inicial()
	_ok(int(estado["indice"]) == 0, "o tutorial comeca no passo zero")
	_ok(not bool(estado["concluido"]), "e nao esta concluido")
	_ok(not TUTORIAL.concluido(estado), "concluido responde falso no inicio")
	_ok(TUTORIAL.chave_atual(estado) == TUTORIAL.SELECIONAR_COLONO, "a chave atual e a do colono")
	_ok(TUTORIAL.progresso(estado) == "0 de 5", "o progresso comeca em zero de cinco")

	estado = TUTORIAL.avancar(estado, TUTORIAL.SELECIONAR_COLONO)
	_ok(int(estado["indice"]) == 1, "selecionar o colono leva ao passo um")
	_ok(TUTORIAL.progresso(estado) == "1 de 5", "o progresso vai para um de cinco")
	_ok(TUTORIAL.chave_atual(estado) == TUTORIAL.FUNDAR, "agora a chave atual pede fundar")

	estado = TUTORIAL.avancar(estado, TUTORIAL.FUNDAR)
	_ok(int(estado["indice"]) == 2, "fundar leva ao passo dois")
	_ok(TUTORIAL.progresso(estado) == "2 de 5", "o progresso vai para dois de cinco")

	estado = TUTORIAL.avancar(estado, TUTORIAL.ABRIR_CIDADE)
	_ok(int(estado["indice"]) == 3, "abrir a cidade leva ao passo tres")
	_ok(TUTORIAL.progresso(estado) == "3 de 5", "o progresso vai para tres de cinco")

	estado = TUTORIAL.avancar(estado, TUTORIAL.ESCOLHER_PRODUCAO)
	_ok(int(estado["indice"]) == 4, "escolher a producao leva ao passo quatro")
	_ok(TUTORIAL.progresso(estado) == "4 de 5", "o progresso vai para quatro de cinco")
	_ok(not TUTORIAL.concluido(estado), "quatro passos ainda nao concluem")

	estado = TUTORIAL.avancar(estado, TUTORIAL.VIRAR_TURNO)
	_ok(bool(estado["concluido"]), "virar o turno conclui o tutorial")
	_ok(TUTORIAL.concluido(estado), "concluido responde verdadeiro no fim")
	_ok(TUTORIAL.progresso(estado) == "5 de 5", "o progresso fecha em cinco de cinco")
	_ok(TUTORIAL.chave_atual(estado) == "", "sem passo atual depois do fim")


# ------------------------------------------------------------------ 3: evento errado

func _conferir_evento_errado() -> void:
	var inicio: Dictionary = TUTORIAL.inicial()
	var depois: Dictionary = TUTORIAL.avancar(inicio, TUTORIAL.FUNDAR)
	_ok(int(depois["indice"]) == 0, "evento fora de ordem nao avanca")
	_ok(not bool(depois["concluido"]), "evento fora de ordem nao conclui")
	_ok(int(inicio["indice"]) == 0 and int(inicio["concluido"]) == 0, "avancar com evento errado nao mexe no estado recebido")

	var lixo: Dictionary = TUTORIAL.avancar(inicio, "evento_que_nao_existe")
	_ok(int(lixo["indice"]) == 0, "evento desconhecido nao avanca")
	_ok(TUTORIAL.progresso(lixo) == "0 de 5", "evento desconhecido nao mexe no progresso")

	var vazio: Dictionary = TUTORIAL.avancar(inicio, "")
	_ok(int(vazio["indice"]) == 0, "evento vazio nao avanca")

	var meio: Dictionary = TUTORIAL.avancar(inicio, TUTORIAL.SELECIONAR_COLONO)
	var volta: Dictionary = TUTORIAL.avancar(meio, TUTORIAL.SELECIONAR_COLONO)
	_ok(int(volta["indice"]) == 1, "repetir o evento do passo anterior nao volta nem avanca")
	var salto: Dictionary = TUTORIAL.avancar(meio, TUTORIAL.VIRAR_TURNO)
	_ok(int(salto["indice"]) == 1, "evento de passo futuro nao avanca")


# ------------------------------------------------------------------ 4: depois do fim

func _conferir_depois_do_fim() -> void:
	var estado: Dictionary = TUTORIAL.inicial()
	for chave in [TUTORIAL.SELECIONAR_COLONO, TUTORIAL.FUNDAR, TUTORIAL.ABRIR_CIDADE,
			TUTORIAL.ESCOLHER_PRODUCAO, TUTORIAL.VIRAR_TURNO]:
		estado = TUTORIAL.avancar(estado, String(chave))
	_ok(bool(estado["concluido"]), "chegou ao fim")
	var repetido: Dictionary = TUTORIAL.avancar(estado, TUTORIAL.VIRAR_TURNO)
	_ok(bool(repetido["concluido"]), "evento repetido depois do fim continua concluido")
	_ok(int(repetido["indice"]) == 5, "e o indice nao passa de cinco")
	_ok(TUTORIAL.progresso(repetido) == "5 de 5", "o progresso nao vira seis de cinco")
	var intruso: Dictionary = TUTORIAL.avancar(estado, "qualquer_coisa")
	_ok(bool(intruso["concluido"]), "evento estranho depois do fim nao desfaz a conclusao")
	_ok(TUTORIAL.texto(intruso) == TUTORIAL.TEXTO_FINAL, "depois do fim o texto e o de conclusao")
	_ok(TUTORIAL.titulo(intruso) == "Tutorial concluído", "depois do fim o titulo e o de conclusao")


# ------------------------------------------------------------------ 5: textos

func _conferir_textos() -> void:
	var estado: Dictionary = TUTORIAL.inicial()
	var vistos := []
	var acentuado := false
	var com_travessao := false
	for passo_bruto in TUTORIAL.passos():
		var passo: Dictionary = passo_bruto
		var texto: String = TUTORIAL.texto(estado)
		var titulo: String = TUTORIAL.titulo(estado)
		_ok(texto == String(passo["texto"]), "o texto do passo %d vem da tabela" % int(passo["indice"]))
		_ok(titulo == String(passo["titulo"]), "o titulo do passo %d vem da tabela" % int(passo["indice"]))
		_ok(texto.length() > 20, "o texto do passo %d e uma frase inteira" % int(passo["indice"]))
		_ok(texto.ends_with("."), "o texto do passo %d fecha com ponto" % int(passo["indice"]))
		_ok(not vistos.has(texto), "o texto do passo %d nao repete outro" % int(passo["indice"]))
		vistos.append(texto)
		if texto.contains("á") or texto.contains("ã") or texto.contains("é") or texto.contains("í") or texto.contains("ú") or texto.contains("ê") or texto.contains("ç"):
			acentuado = true
		if texto.contains(String(char(0x2014))) or titulo.contains(String(char(0x2014))):
			com_travessao = true
		estado = TUTORIAL.avancar(estado, String(passo["chave"]))
	_ok(acentuado, "os textos usam acento, como o resto do jogo")
	_ok(not com_travessao, "nenhum texto usa travessao")
	_ok(vistos.size() == 5, "cinco textos distintos")
	_ok(TUTORIAL.texto(estado) == TUTORIAL.TEXTO_FINAL, "o texto final existe e e proprio")
	_ok(TUTORIAL.TEXTO_FINAL.length() > 40, "o texto final e uma frase inteira")
	_ok(not TUTORIAL.TEXTO_FINAL.contains(String(char(0x2014))), "o texto final nao usa travessao")
	_ok(not vistos.has(TUTORIAL.TEXTO_FINAL), "o texto final nao repete um passo")


# ------------------------------------------------------------------ 6: malformado

func _conferir_malformado() -> void:
	var vazio: Dictionary = TUTORIAL.avancar({}, TUTORIAL.SELECIONAR_COLONO)
	_ok(int(vazio["indice"]) == 1, "estado vazio comeca no passo zero e avanca")
	_ok(not TUTORIAL.concluido({}), "estado vazio nao esta concluido")
	_ok(TUTORIAL.progresso({}) == "0 de 5", "estado vazio mostra zero de cinco")
	_ok(TUTORIAL.texto({}) != "", "estado vazio ainda tem texto")
	_ok(TUTORIAL.chave_atual({}) == TUTORIAL.SELECIONAR_COLONO, "estado vazio pede o colono")

	var negativo: Dictionary = {"indice": -3, "concluido": false}
	_ok(int(TUTORIAL.avancar(negativo, TUTORIAL.SELECIONAR_COLONO)["indice"]) == 1, "indice negativo cai no zero")

	var passado: Dictionary = {"indice": 99, "concluido": false}
	_ok(TUTORIAL.concluido(passado), "indice acima do fim conta como concluido")
	_ok(TUTORIAL.progresso(passado) == "5 de 5", "indice acima do fim mostra cinco de cinco")
	_ok(TUTORIAL.texto(passado) == TUTORIAL.TEXTO_FINAL, "indice acima do fim mostra o texto final")
	_ok(TUTORIAL.chave_atual(passado) == "", "indice acima do fim nao tem chave")

	var texto_no_indice: Dictionary = {"indice": "dois", "concluido": false}
	_ok(int(TUTORIAL.avancar(texto_no_indice, TUTORIAL.SELECIONAR_COLONO)["indice"]) == 1, "indice em texto cai no zero")

	var concluido_mentiroso: Dictionary = {"indice": 2, "concluido": true}
	_ok(TUTORIAL.concluido(concluido_mentiroso), "concluido verdadeiro vence o indice")
	_ok(TUTORIAL.texto(concluido_mentiroso) == TUTORIAL.TEXTO_FINAL, "estado concluido mostra o texto final")
	_ok(int(TUTORIAL.avancar(concluido_mentiroso, TUTORIAL.ABRIR_CIDADE)["indice"]) == 5, "estado concluido ja vem no fim")


# ------------------------------------------------------------------ 7: pureza

func _conferir_pureza() -> void:
	var estado: Dictionary = TUTORIAL.inicial()
	var antes := str(estado)
	var um: Dictionary = TUTORIAL.avancar(estado, TUTORIAL.SELECIONAR_COLONO)
	var dois: Dictionary = TUTORIAL.avancar(estado, TUTORIAL.SELECIONAR_COLONO)
	_ok(str(um) == str(dois), "avancar e deterministico")
	_ok(str(estado) == antes, "avancar nao muta o estado recebido")
	_ok(str(TUTORIAL.texto(estado)) == str(TUTORIAL.texto(estado)), "texto e deterministico")
	_ok(str(estado) == antes, "texto nao muta o estado recebido")
	_ok(str(TUTORIAL.passos()) == str(TUTORIAL.passos()), "passos devolve a mesma tabela")

	var tabela: Array = TUTORIAL.passos()
	tabela.clear()
	_ok(TUTORIAL.passos().size() == 5, "limpar a lista devolvida nao apaga a tabela interna")

	var fonte := FileAccess.get_file_as_string("res://scripts/sim/tutorial.gd")
	_ok(fonte.length() > 1000, "consegui ler o fonte do modulo")
	_ok(not fonte.contains("randi("), "o modulo nao usa randi")
	_ok(not fonte.contains("randf("), "o modulo nao usa randf")
	_ok(not fonte.contains("RandomNumberGenerator"), "o modulo nao cria gerador de numero")
	_ok(not fonte.contains("print("), "o modulo nao imprime")
	_ok(not fonte.contains("Time."), "o modulo nao le relogio")
	_ok(not fonte.contains("get_ticks"), "o modulo nao le ticks")
	_ok(not fonte.contains("preload("), "o modulo nao carrega nenhum outro script")
	_ok(fonte.contains("class_name Tutorial"), "o modulo declara a classe Tutorial")
	_ok(fonte.contains("static func passos"), "o modulo expoe passos como static")
	_ok(fonte.contains("static func avancar"), "o modulo expoe avancar como static")
	_ok(not fonte.contains(String(char(0x2014))), "o fonte nao tem travessao")
	_ok(not fonte.contains("var provas"), "o modulo nao carrega contador de prova")
