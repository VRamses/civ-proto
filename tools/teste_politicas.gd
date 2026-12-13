extends SceneTree
# Prova do contrato de politicas.gd: os tres ramos de seis, a curva de custo da nota 84, a fila dentro
# do ramo, o bloqueio por cultura, por repetida e por ramo completo, a soma nas oito chaves fechadas e
# o texto do painel.
# Modulo puro: nao sobe partida, nao abre janela, nao altera arquivo nenhum e imprime so ASCII.
# Rodar: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tools/teste_politicas.gd

const POLITICAS := preload("res://scripts/sim/politicas.gd")

# A curva da nota 84, na ordem de adocao, e o total fechado das dezoito politicas.
const CURVA: Array[int] = [15, 20, 30, 40, 55, 70, 85, 105, 125, 145, 170, 195, 220, 250, 280, 315, 350, 385]
const TOTAL_DAS_18 := 2855

# O travessao entra por codigo para este arquivo nao carregar o caractere proibido.
const TRAVESSAO := "\u2014"

# Total esperado de provas: o N e um contrato, nao um acidente da maquina. Uma prova que aborta antes
# de contar nao soma em provas nem em falhas, entao so o total entrega o aborto.
const TOTAL_ESPERADO := 61

var provas := 0
var falhas := 0


func _initialize() -> void:
	print("== teste das politicas sociais ==")
	_conferir_listas()
	_conferir_tabela()
	_conferir_custos()
	_conferir_fila()
	_conferir_cultura()
	_conferir_bloqueios()
	_conferir_soma()
	_conferir_textos()
	print("")
	quit(0 if _relatorio() else 1)


# ------------------------------------------------------------------ saida

func _ok(condicao: bool, frase: String, motivo: String = "") -> void:
	provas += 1
	if condicao:
		print("ok    %s" % frase)
	else:
		falhas += 1
		print("FALHOU %s%s" % [frase, (" (" + motivo + ")") if not motivo.is_empty() else ""])


func _relatorio() -> bool:
	# O rodador de suites procura estas duas linhas: a contagem de provas e a de falhas. Sem elas a
	# suite passa aqui e reprova no rodar_testes.cmd, que e onde o portao 1 olha.
	print("provas: %d | falhas: %d" % [provas, falhas])
	if provas != TOTAL_ESPERADO:
		print("FALHOU: a suite rodou %d provas, esperava %d; alguma prova saiu do fluxo" % [provas, TOTAL_ESPERADO])
		return false
	if falhas == 0:
		print("POLITICAS OK: %d provas" % provas)
		return true
	print("FALHOU: %d de %d provas" % [falhas, provas])
	return false


# O console desta suite e ASCII. A tabela carrega nome acentuado de proposito, entao o motivo de falha
# passa por aqui antes de sair.
func _ascii(texto: String) -> String:
	var saida := ""
	for i in texto.length():
		saida += (texto[i] if texto.unicode_at(i) < 128 else "?")
	return saida


func _j(achados: Array) -> String:
	var textos: Array[String] = []
	for achado in achados:
		textos.append(str(achado))
	return " | ".join(PackedStringArray(textos))


# ------------------------------------------------------------------ conferencias

func _conferir_listas() -> void:
	var ramos: Array[String] = POLITICAS.RAMOS
	_ok(ramos.size() == 3 and ramos[0] == "ordem" and ramos[1] == "fronteira" and ramos[2] == "armas", "RAMOS tem os tres ramos na ordem da nota: ordem, fronteira e armas", _ascii(str(ramos)))
	var ids: Array[String] = POLITICAS.IDS
	_ok(ids.size() == 18, "IDS tem as dezoito politicas", "size=%d" % ids.size())
	_ok(_sem_repeticoes(ids), "IDS nao repete id", _ascii(str(ids)))
	_ok(POLITICAS.TABELA.size() == 18, "a tabela tem dezoito linhas, uma por politica", "size=%d" % POLITICAS.TABELA.size())
	_ok(_ids_batem_com_tabela(ids), "todo id de IDS existe na tabela e toda linha da tabela esta em IDS", _ascii(_j(_ids_fora_da_tabela(ids))))
	_ok(_ids_em_ascii_minusculo(ids), "os dezoito ids sao ASCII minusculo com sublinhado, como o resto do dado do projeto", _ascii(str(ids)))
	var nomes := {}
	var repetidos: Array[String] = []
	for bruto in ids:
		var id := String(bruto)
		var par := "%s/%s" % [POLITICAS.ramo_de(id), POLITICAS.nome(id)]
		if nomes.has(par):
			repetidos.append(par)
		nomes[par] = true
	_ok(repetidos.is_empty(), "nenhum nome repete dentro do mesmo ramo", _ascii(_j(repetidos)))
	_ok(POLITICAS.nome_do_ramo("ordem") == "Ordem" and POLITICAS.nome_do_ramo("fronteira") == "Fronteira" and POLITICAS.nome_do_ramo("armas") == "Armas" and POLITICAS.nome_do_ramo("ramo_novo") == "Ramo Novo", "nome de ramo sai da tabela de nomes e ramo novo cai em capitalizado", _ascii(POLITICAS.nome_do_ramo("ordem") + "/" + POLITICAS.nome_do_ramo("ramo_novo")))


func _conferir_tabela() -> void:
	var problemas: Array[String] = []
	var com_travessao: Array[String] = []
	for bruto in POLITICAS.IDS:
		var id := String(bruto)
		var f := POLITICAS.ficha(id)
		if f.is_empty():
			problemas.append(id + ": ficha vazia")
			continue
		if String(f.get("id", "")) != id:
			problemas.append(id + ": id")
		if String(f.get("nome", "")).is_empty():
			problemas.append(id + ": nome")
		if not POLITICAS.RAMOS.has(String(f.get("ramo", ""))):
			problemas.append(id + ": ramo")
		if int(f.get("custo", 0)) <= 0:
			problemas.append(id + ": custo")
		if String(f.get("efeito", "")).is_empty():
			problemas.append(id + ": efeito")
		if typeof(f.get("chaves", null)) != TYPE_DICTIONARY:
			problemas.append(id + ": chaves")
		if String(f.get("nome", "")).contains(TRAVESSAO) or String(f.get("efeito", "")).contains(TRAVESSAO):
			com_travessao.append(id)
	_ok(problemas.is_empty(), "toda ficha tem id, nome, ramo da lista, custo positivo, efeito em prosa e chaves em dicionario", _ascii(_j(problemas)))
	_ok(com_travessao.is_empty(), "nenhum nome nem efeito carrega travessao, como manda a regra da casa", _ascii(_j(com_travessao)))
	var fora: Array[String] = []
	for bruto in POLITICAS.IDS:
		var f := POLITICAS.ficha(String(bruto))
		var chaves: Dictionary = f.get("chaves", {})
		for chave_variante in chaves.keys():
			if not POLITICAS.CHAVES.has(String(chave_variante)):
				fora.append("%s/%s" % [bruto, str(chave_variante)])
	_ok(fora.is_empty(), "nenhuma ficha usa chave fora das oito chaves fechadas", _ascii(_j(fora)))
	_ok(POLITICAS.ficha("nao_existe").is_empty(), "ficha de id que nao existe e dicionario vazio", _ascii(str(POLITICAS.ficha("nao_existe"))))
	var lida := POLITICAS.ficha("ordem_obras_publicas")
	var chaves_lidas: Dictionary = lida.get("chaves", {})
	chaves_lidas["producao_pct"] = 999
	var relida := POLITICAS.ficha("ordem_obras_publicas")
	var chaves_relidas: Dictionary = relida.get("chaves", {})
	_ok(int(chaves_relidas.get("producao_pct", 0)) == 25, "mutar a ficha devolvida nao risca a tabela do modulo", "producao_pct=%d" % int(chaves_relidas.get("producao_pct", 0)))


func _conferir_custos() -> void:
	var medida: Array[int] = []
	for bruto in POLITICAS.IDS:
		medida.append(POLITICAS.custo(String(bruto)))
	_ok(_mesmos_int(medida, CURVA), "o custo de cada politica segue a curva da nota 84, de 15 a 385", _ascii(str(medida)))
	var crescente := true
	for i in range(1, medida.size()):
		if medida[i] <= medida[i - 1]:
			crescente = false
	_ok(crescente, "IDS esta mesmo na ordem do barateamento: cada custo e maior que o anterior", _ascii(str(medida)))
	var problemas: Array[String] = []
	for bruto in POLITICAS.RAMOS:
		var ramo := String(bruto)
		var ids := POLITICAS.do_ramo(ramo)
		for i in range(1, ids.size()):
			if POLITICAS.custo(ids[i]) <= POLITICAS.custo(ids[i - 1]):
				problemas.append("%s: %s" % [ramo, ids[i]])
	_ok(problemas.is_empty(), "dentro de cada ramo o preco sobe da abertura para a conclusao", _ascii(_j(problemas)))
	_ok(POLITICAS.custo_do_ramo("ordem") == 820 and POLITICAS.custo_do_ramo("fronteira") == 950 and POLITICAS.custo_do_ramo("armas") == 1085, "custo do ramo fechado: 820 na Ordem, 950 na Fronteira e 1085 nas Armas", "ordem=%d fronteira=%d armas=%d" % [POLITICAS.custo_do_ramo("ordem"), POLITICAS.custo_do_ramo("fronteira"), POLITICAS.custo_do_ramo("armas")])
	var total_ramos := 0
	for bruto in POLITICAS.RAMOS:
		total_ramos += POLITICAS.custo_do_ramo(String(bruto))
	var soma_custos := 0
	for bruto in POLITICAS.IDS:
		soma_custos += POLITICAS.custo(String(bruto))
	_ok(total_ramos == TOTAL_DAS_18 and soma_custos == TOTAL_DAS_18, "a soma dos tres ramos e a soma das dezoito politicas dao o total da nota, 2.855", "ramos=%d politicas=%d" % [total_ramos, soma_custos])
	_ok(POLITICAS.custo("nao_existe") == 0, "custo de id que nao existe e zero, e nao um preco barato", "custo=%d" % POLITICAS.custo("nao_existe"))
	_ok(POLITICAS.custo_do_ramo("nao_existe") == 0, "custo de ramo que nao existe e zero", "custo=%d" % POLITICAS.custo_do_ramo("nao_existe"))


func _conferir_fila() -> void:
	var ids_ordem := POLITICAS.do_ramo("ordem")
	_ok(ids_ordem.size() == 6 and ids_ordem[0] == "ordem_abertura" and ids_ordem[5] == "ordem_conclusao", "o ramo Ordem tem seis politicas, da abertura a conclusao, na ordem da fila", _ascii(str(ids_ordem)))
	_ok(POLITICAS.do_ramo("nao_existe").is_empty(), "ramo que nao existe devolve lista vazia", _ascii(str(POLITICAS.do_ramo("nao_existe"))))
	_ok(POLITICAS.bloqueio("ordem_abertura", 1000, []).is_empty() and POLITICAS.bloqueio("fronteira_abertura", 1000, []).is_empty() and POLITICAS.bloqueio("armas_abertura", 1000, []).is_empty(), "a abertura dos tres ramos pode ser escolhida com cultura sobrando", "")
	_ok(POLITICAS.bloqueio("ordem_burocracia", 1000, []) == "a anterior deste ramo ainda nao foi escolhida", "a segunda do ramo e barrada enquanto a abertura nao foi escolhida", _ascii(POLITICAS.bloqueio("ordem_burocracia", 1000, [])))
	_ok(not POLITICAS.pode_escolher("ordem_burocracia", 1000, []), "pode_escolher diz nao para a segunda sem a abertura", "")
	_ok(POLITICAS.bloqueio("ordem_burocracia", 1000, ["ordem_abertura"]).is_empty(), "com a abertura escolhida, a segunda do ramo libera", _ascii(POLITICAS.bloqueio("ordem_burocracia", 1000, ["ordem_abertura"])))
	_ok(not POLITICAS.bloqueio("ordem_celeiro_comum", 1000, ["ordem_abertura"]).is_empty(), "a terceira continua barrada so com a abertura: e fila, e nao arvore", _ascii(POLITICAS.bloqueio("ordem_celeiro_comum", 1000, ["ordem_abertura"])))
	_ok(POLITICAS.posicao_no_ramo("ordem_abertura") == 0 and POLITICAS.posicao_no_ramo("ordem_conclusao") == 5 and POLITICAS.posicao_no_ramo("nao_existe") == -1, "a posicao no ramo vai de 0 a 5 e o id que nao existe devolve -1", "abertura=%d conclusao=%d" % [POLITICAS.posicao_no_ramo("ordem_abertura"), POLITICAS.posicao_no_ramo("ordem_conclusao")])
	_ok(POLITICAS.anterior_de("ordem_abertura") == "" and POLITICAS.anterior_de("ordem_conclusao") == "ordem_obras_publicas", "a anterior da abertura e vazio e a da conclusao e a quinta do ramo", _ascii(POLITICAS.anterior_de("ordem_abertura") + "/" + POLITICAS.anterior_de("ordem_conclusao")))
	_ok(POLITICAS.quantas_do_ramo("ordem", ["ordem_abertura", "ordem_abertura", "fronteira_abertura"]) == 1, "a contagem do ramo nao conta a mesma politica duas vezes", "ordem=%d" % POLITICAS.quantas_do_ramo("ordem", ["ordem_abertura", "ordem_abertura", "fronteira_abertura"]))


func _conferir_cultura() -> void:
	_ok(POLITICAS.bloqueio("ordem_abertura", 14, []) == "exige 15 de cultura", "com 14 de cultura a abertura da Ordem acusa o preco que falta", _ascii(POLITICAS.bloqueio("ordem_abertura", 14, [])))
	_ok(POLITICAS.bloqueio("ordem_abertura", 15, []).is_empty() and POLITICAS.pode_escolher("ordem_abertura", 15, []), "com exatamente 15 de cultura a abertura da Ordem pode", "")
	_ok(POLITICAS.gasta_disponivel(0).is_empty(), "sem cultura, o saldo nao compra nenhuma politica", _ascii(str(POLITICAS.gasta_disponivel(0))))
	_ok(POLITICAS.gasta_disponivel(14).is_empty(), "com 14 de cultura o saldo ainda nao compra a mais barata", _ascii(str(POLITICAS.gasta_disponivel(14))))
	_ok(_lista(POLITICAS.gasta_disponivel(15), ["ordem_abertura"]), "com 15 de cultura o saldo compra a mais barata e para", _ascii(str(POLITICAS.gasta_disponivel(15))))
	_ok(_lista(POLITICAS.gasta_disponivel(35), ["ordem_abertura", "fronteira_abertura"]), "com 35 de cultura o saldo compra as duas aberturas de 15 e 20", _ascii(str(POLITICAS.gasta_disponivel(35))))
	_ok(_lista(POLITICAS.gasta_disponivel(40), ["ordem_abertura", "fronteira_abertura"]), "com 40 de cultura o saldo compra duas, e nao tres: a terceira custa 30 depois de 35 gastos", _ascii(str(POLITICAS.gasta_disponivel(40))))
	_ok(_lista(POLITICAS.gasta_disponivel(2855), POLITICAS.IDS), "com o total da nota, o saldo compra as dezoito", _ascii(str(POLITICAS.gasta_disponivel(2855))))
	_ok(_lista(POLITICAS.gasta_disponivel(9999), POLITICAS.IDS), "saldo maior que o total nao inventa politica: para nas dezoito", _ascii(str(POLITICAS.gasta_disponivel(9999))))
	_ok(POLITICAS.gasta_disponivel(-5).is_empty(), "saldo negativo e lista vazia, e nao erro", _ascii(str(POLITICAS.gasta_disponivel(-5))))


func _conferir_bloqueios() -> void:
	_ok(POLITICAS.bloqueio("ordem_abertura", 1000, ["ordem_abertura"]) == "ja escolhida", "politica ja escolhida acusa repetida", _ascii(POLITICAS.bloqueio("ordem_abertura", 1000, ["ordem_abertura"])))
	_ok(not POLITICAS.pode_escolher("ordem_abertura", 1000, ["ordem_abertura"]), "pode_escolher diz nao para a repetida", "")
	var fechado := POLITICAS.do_ramo("ordem")
	_ok(POLITICAS.bloqueio("ordem_conclusao", 1000, fechado) == "ramo ja completo", "com as seis da Ordem escolhidas, a consulta acusa ramo completo", _ascii(POLITICAS.bloqueio("ordem_conclusao", 1000, fechado)))
	_ok(not POLITICAS.pode_escolher("ordem_conclusao", 1000, fechado), "pode_escolher diz nao com o ramo fechado", "")
	_ok(POLITICAS.bloqueio("fronteira_abertura", 1000, fechado).is_empty(), "fechar a Ordem nao fecha a Fronteira", _ascii(POLITICAS.bloqueio("fronteira_abertura", 1000, fechado)))
	_ok(POLITICAS.bloqueio("nao_existe", 1000, []) == "politica que nao existe", "id que nao existe acusa politica inexistente", _ascii(POLITICAS.bloqueio("nao_existe", 1000, [])))
	_ok(not POLITICAS.pode_escolher("nao_existe", 1000, []), "pode_escolher diz nao para id que nao existe", "")


func _conferir_soma() -> void:
	var zero := _zeros()
	_ok(_mesmo_efeito(POLITICAS.soma_dos_efeitos([]), zero), "escolhida vazia soma zero nas oito chaves", _ascii(str(POLITICAS.soma_dos_efeitos([]))))
	var duas := _zeros()
	duas["producao_pct"] = 25
	duas["custo_de_unidade_pct"] = -25
	_ok(_mesmo_efeito(POLITICAS.soma_dos_efeitos(["ordem_obras_publicas", "fronteira_colonizacao"]), duas), "duas politicas somam producao 25 e custo de unidade -25", _ascii(str(POLITICAS.soma_dos_efeitos(["ordem_obras_publicas", "fronteira_colonizacao"]))))
	var tres := _zeros()
	tres["producao_pct"] = 25
	tres["comida_pct"] = 15
	tres["custo_de_unidade_pct"] = -25
	_ok(_mesmo_efeito(POLITICAS.soma_dos_efeitos(["ordem_obras_publicas", "fronteira_colonizacao", "ordem_conclusao"]), tres), "tres politicas somam producao 25, comida 15 e custo de unidade -25", _ascii(str(POLITICAS.soma_dos_efeitos(["ordem_obras_publicas", "fronteira_colonizacao", "ordem_conclusao"]))))
	var custo_duplo := _zeros()
	custo_duplo["custo_de_unidade_pct"] = -50
	_ok(_mesmo_efeito(POLITICAS.soma_dos_efeitos(["fronteira_colonizacao", "armas_mobilizacao"]), custo_duplo), "duas politicas na mesma chave somam de verdade: -25 com -25 dao -50", _ascii(str(POLITICAS.soma_dos_efeitos(["fronteira_colonizacao", "armas_mobilizacao"]))))
	_ok(_mesmo_efeito(POLITICAS.soma_dos_efeitos(["armas_mobilizacao", "armas_mobilizacao"]), custo_duplo), "id repetido soma duas vezes, porque somar e somar", _ascii(str(POLITICAS.soma_dos_efeitos(["armas_mobilizacao", "armas_mobilizacao"]))))
	_ok(_mesmo_efeito(POLITICAS.soma_dos_efeitos(["nao_existe"]), zero), "id que nao existe e ignorado na soma", _ascii(str(POLITICAS.soma_dos_efeitos(["nao_existe"]))))
	var soma := POLITICAS.soma_dos_efeitos(["ordem_obras_publicas", "ordem_conclusao"])
	var fechada := true
	for bruto in POLITICAS.CHAVES:
		if not soma.has(String(bruto)):
			fechada = false
	_ok(fechada and soma.size() == POLITICAS.CHAVES.size(), "o dicionario somado traz as oito chaves fechadas, nem uma a mais", _ascii(str(soma.keys())))


func _conferir_textos() -> void:
	_ok(POLITICAS.texto_do_efeito([]) == "", "sem politica, o texto do painel e vazio", _ascii(POLITICAS.texto_do_efeito([])))
	_ok(POLITICAS.texto_do_efeito(["ordem_obras_publicas"]) == "+25% de produção", "percentual positivo sai com sinal de mais e acentuado", _ascii(POLITICAS.texto_do_efeito(["ordem_obras_publicas"])))
	_ok(POLITICAS.texto_do_efeito(["armas_mobilizacao"]) == "-25% de custo de unidade", "percentual negativo sai com sinal de menos", _ascii(POLITICAS.texto_do_efeito(["armas_mobilizacao"])))
	_ok(POLITICAS.texto_do_efeito(["ordem_obras_publicas", "ordem_conclusao"]) == "+25% de produção, +15% de comida", "duas chaves saem na ordem fechada, separadas por virgula", _ascii(POLITICAS.texto_do_efeito(["ordem_obras_publicas", "ordem_conclusao"])))
	_ok(POLITICAS.texto_do_efeito(["ordem_abertura"]) == "", "politica sem chave numerica devolve vazio: a prosa dela esta na ficha", _ascii(POLITICAS.texto_do_efeito(["ordem_abertura"])))
	_ok(POLITICAS.texto_do_efeito(["armas_mobilizacao", "armas_mobilizacao"]) == "-50% de custo de unidade", "o texto mostra a soma, e nao a ultima politica", _ascii(POLITICAS.texto_do_efeito(["armas_mobilizacao", "armas_mobilizacao"])))
	_ok(POLITICAS.texto_do_efeito(["nao_existe"]) == "", "id que nao existe nao inventa texto", _ascii(POLITICAS.texto_do_efeito(["nao_existe"])))


# ------------------------------------------------------------------ apoio

func _zeros() -> Dictionary:
	var saida := {}
	for bruto in POLITICAS.CHAVES:
		saida[String(bruto)] = 0
	return saida


func _mesmo_efeito(a: Dictionary, b: Dictionary) -> bool:
	for bruto in POLITICAS.CHAVES:
		if int(a.get(String(bruto), 0)) != int(b.get(String(bruto), 0)):
			return false
	return true


func _lista(a: Array, b: Array) -> bool:
	if a.size() != b.size():
		return false
	for i in a.size():
		if str(a[i]) != str(b[i]):
			return false
	return true


func _mesmos_int(a: Array[int], b: Array[int]) -> bool:
	if a.size() != b.size():
		return false
	for i in a.size():
		if a[i] != b[i]:
			return false
	return true


func _sem_repeticoes(ids: Array[String]) -> bool:
	var vistas := {}
	for bruto in ids:
		var id := String(bruto)
		if vistas.has(id):
			return false
		vistas[id] = true
	return true


func _ids_em_ascii_minusculo(ids: Array[String]) -> bool:
	for bruto in ids:
		var id := String(bruto)
		if id.is_empty():
			return false
		for i in id.length():
			var codigo := id.unicode_at(i)
			var letra := codigo >= 97 and codigo <= 122
			var sublinhado := codigo == 95
			if not (letra or sublinhado):
				return false
	return true


func _ids_fora_da_tabela(ids: Array[String]) -> Array[String]:
	var problemas: Array[String] = []
	for bruto in ids:
		if not POLITICAS.TABELA.has(String(bruto)):
			problemas.append(String(bruto))
	for chave in POLITICAS.TABELA.keys():
		if not ids.has(String(chave)):
			problemas.append("sobra: " + String(chave))
	return problemas


func _ids_batem_com_tabela(ids: Array[String]) -> bool:
	return _ids_fora_da_tabela(ids).is_empty()
