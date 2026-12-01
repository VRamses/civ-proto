extends SceneTree
# Prova da cidade: cancelamento de fila, painel de detalhe, rendimento e defesa.
# Roda sem tela: Godot --headless --path . --script tools/teste_cidade.gd --quit

const JOGO := preload("res://scripts/sim/jogo.gd")
const COMBATE := preload("res://scripts/sim/combate.gd")
const SEMENTE := 20261201
const TURNO_LIMITE_DOCUMENTADO := 300

var falhas := 0
var provas := 0


func _initialize() -> void:
	print("== teste da cidade ==")
	_conferir_cancelar_com_fila()
	_conferir_cancelar_rival()
	_conferir_cancelar_fila_vazia()
	_conferir_detalhe_travada()
	_conferir_detalhe_chaves()
	_conferir_rendimento_edificios()
	_conferir_defesa_edificios()
	_conferir_edificio_desconhecido()
	_conferir_defesa_sem_cidade()
	print("")
	print("provas: %d | falhas: %d" % [provas, falhas])
	if falhas > 0:
		print("TESTE DA CIDADE FALHOU")
		quit(1)
	else:
		print("TESTE DA CIDADE OK")
		quit(0)


func _ok(condicao: bool, texto: String) -> void:
	provas += 1
	if not condicao:
		falhas += 1
		print("FALHA: " + texto)


func _novo(semente := SEMENTE):
	var j = JOGO.new()
	var ok: bool = j.iniciar(semente, 34, 24)
	if not ok:
		print("FALHA: nao consegui iniciar a simulacao")
		quit(1)
	_ok(ok, "iniciar com a semente %d" % semente)
	return j


func _fundar(j, dono: int) -> int:
	# Funda a cidade do dono no tile do colono dele e devolve o id, ou -1.
	var colono := {}
	for u in j.unidades:
		if String(u.tipo) == "colono" and int(u.dono) == dono:
			colono = u
			break
	if colono.is_empty():
		return -1
	var p: Vector2i = colono.tile
	var r: Dictionary = j.executar({"tipo": "fundar", "unidade": int(colono.id), "jogador": dono})
	if not bool(r.ok):
		return -1
	var c: Dictionary = j.cidade_no_tile(p)
	if c.is_empty():
		return -1
	return int(c.id)


func _erguer(cidade: Dictionary, ed_id: String) -> void:
	# Soma o edifício direto na lista, sem passar pela fila: o teste isola rendimento e defesa.
	var lista: Array = cidade.get("edificios", [])
	lista.append(ed_id)
	cidade["edificios"] = lista


func _edificios(cidade: Dictionary) -> Array:
	var lista = cidade.get("edificios", [])
	if lista == null:
		return []
	return lista


func _mesmo_rendimento(a: Dictionary, b: Dictionary) -> bool:
	for chave in ["ouro", "ciencia", "cultura", "producao"]:
		if int(a.get(chave, -9999)) != int(b.get(chave, -9999)):
			return false
	return true


# ------------------------------------------------------------------ 1: cancelar com fila

func _conferir_cancelar_com_fila() -> void:
	var j = _novo()
	var cid := _fundar(j, 0)
	_ok(cid > 0, "existe cidade do jogador para o teste de cancelamento, veio %d" % cid)
	if cid <= 0:
		return
	var cidade: Dictionary = j.cidade_por_id(cid)

	# Enfileira pelo comando real e depois fixa progresso e travada em valores conhecidos.
	var r: Dictionary = j.executar({"tipo": "produzir", "cidade": cid, "item": "monumento"})
	_ok(bool(r.ok), "o jogador enfileira monumento: " + String(r.get("motivo", "")))
	_ok(String(cidade.get("fila", "x")) == "monumento",
		"a fila guarda o monumento, veio \"%s\"" % String(cidade.get("fila", "")))
	cidade.progresso = 7
	cidade.travada = true

	var res: Dictionary = j.executar({"tipo": "cancelar", "cidade": cid})
	_ok(bool(res.ok), "cancelar cidade do jogador com fila e aceito: " + String(res.get("motivo", "")))
	_ok(String(cidade.get("fila", "x")) == "",
		"o cancelamento limpa a fila, veio \"%s\"" % String(cidade.get("fila", "")))
	_ok(int(cidade.get("progresso", -1)) == 0,
		"o cancelamento zera o progresso, veio %d" % int(cidade.get("progresso", -1)))
	_ok(not bool(cidade.get("travada", true)), "o cancelamento desliga a travada")


# ------------------------------------------------------------------ 2: cancelar do rival

func _conferir_cancelar_rival() -> void:
	var j = _novo()
	var cid := _fundar(j, 1)
	_ok(cid > 0, "o rival funda cidade para o teste de cancelamento, veio %d" % cid)
	if cid <= 0:
		return
	var rival: Dictionary = j.cidade_por_id(cid)
	var rp: Dictionary = j.executar({"tipo": "produzir", "cidade": cid, "item": "monumento", "jogador": 1})
	_ok(bool(rp.ok), "o rival enfileira o monumento: " + String(rp.get("motivo", "")))
	var fila_antes := String(rival.get("fila", "x"))
	_ok(fila_antes == "monumento", "a fila do rival tem o monumento, veio \"%s\"" % fila_antes)

	var res: Dictionary = j.executar({"tipo": "cancelar", "cidade": cid})
	_ok(not bool(res.ok), "cancelar a cidade do rival e recusado")
	var motivo := String(res.get("motivo", ""))
	_ok(motivo != "", "a recusa da cidade do rival traz motivo, veio \"%s\"" % motivo)
	_ok(motivo == "cidade invalida", "a recusa da cidade do rival e cidade invalida, veio \"%s\"" % motivo)
	_ok(String(rival.get("fila", "x")) == fila_antes,
		"a fila do rival nao muda, veio \"%s\"" % String(rival.get("fila", "")))
	_ok(int(rival.get("dono", -1)) == 1, "a cidade continua do rival, dono %d" % int(rival.get("dono", -1)))


# ------------------------------------------------------------------ 3: cancelar fila vazia

func _conferir_cancelar_fila_vazia() -> void:
	var j = _novo()
	var cid := _fundar(j, 0)
	_ok(cid > 0, "existe cidade do jogador para o teste de fila vazia, veio %d" % cid)
	if cid <= 0:
		return
	var cidade: Dictionary = j.cidade_por_id(cid)
	_ok(String(cidade.get("fila", "x")) == "",
		"a cidade nova nasce sem fila, veio \"%s\"" % String(cidade.get("fila", "")))
	_ok(int(cidade.get("progresso", -1)) == 0,
		"a cidade nova nasce com progresso 0, veio %d" % int(cidade.get("progresso", -1)))

	var res: Dictionary = j.executar({"tipo": "cancelar", "cidade": cid})
	_ok(not bool(res.ok), "cancelar cidade do jogador com fila vazia e recusado")
	var motivo := String(res.get("motivo", ""))
	_ok(motivo == "nada na fila", "a recusa por fila vazia e nada na fila, veio \"%s\"" % motivo)
	_ok(String(cidade.get("fila", "x")) == "", "a recusa por fila vazia nao mexe na fila")
	_ok(int(cidade.get("progresso", -1)) == 0, "a recusa por fila vazia nao mexe no progresso")


# ------------------------------------------------------------------ 4: travada no detalhe

func _conferir_detalhe_travada() -> void:
	var j = _novo()
	var cid := _fundar(j, 0)
	_ok(cid > 0, "existe cidade do jogador para o teste de travada, veio %d" % cid)
	if cid <= 0:
		return
	var cidade: Dictionary = j.cidade_por_id(cid)
	var normal: Dictionary = j.cidade_detalhe(cid)
	_ok(normal.has("travada"), "cidade_detalhe entrega a chave travada")
	_ok(normal.has("motivo_travada"), "cidade_detalhe entrega a chave motivo_travada")
	_ok(not bool(normal.get("travada", true)),
		"cidade normal vem com travada false, veio %s" % str(normal.get("travada", null)))
	var motivo_normal := String(normal.get("motivo_travada", "x"))
	_ok(motivo_normal == "", "cidade normal vem com motivo_travada vazio, veio \"%s\"" % motivo_normal)

	cidade.travada = true
	var travado: Dictionary = j.cidade_detalhe(cid)
	_ok(bool(travado.get("travada", false)), "com travada forcada o detalhe diz travada true")
	var motivo := String(travado.get("motivo_travada", ""))
	_ok(motivo != "", "com travada forcada o motivo_travada vem preenchido")
	print("  motivo_travada real: \"%s\"" % motivo)

	cidade.travada = false
	var solto: Dictionary = j.cidade_detalhe(cid)
	_ok(not bool(solto.get("travada", true)), "devolver travada para false reflete no detalhe")
	_ok(String(solto.get("motivo_travada", "x")) == "",
		"devolver travada para false limpa o motivo, veio \"%s\"" % String(solto.get("motivo_travada", "")))


# ------------------------------------------------------------------ 5: chaves antigas

func _conferir_detalhe_chaves() -> void:
	var j = _novo()
	var cid := _fundar(j, 0)
	_ok(cid > 0, "existe cidade do jogador para o teste das chaves, veio %d" % cid)
	if cid <= 0:
		return
	var cidade: Dictionary = j.cidade_por_id(cid)

	# Sem fila: custo e turnos_restantes ficam zerados, e as opções vêm preenchidas.
	var vazio: Dictionary = j.cidade_detalhe(cid)
	var chaves := ["fila", "progresso", "custo", "turnos_restantes", "opcoes"]
	for chave in chaves:
		_ok(vazio.has(chave), "cidade_detalhe entrega a chave antiga " + chave)
	_ok(int(vazio.get("id", -1)) == cid, "o detalhe e da cidade pedida, veio %d" % int(vazio.get("id", -1)))
	_ok(String(vazio.get("fila", "x")) == "", "sem fila o detalhe traz fila vazia")
	_ok(int(vazio.get("custo", -1)) == 0, "sem fila o detalhe traz custo 0, veio %d" % int(vazio.get("custo", -1)))
	_ok(int(vazio.get("turnos_restantes", -1)) == 0,
		"sem fila o detalhe traz turnos_restantes 0, veio %d" % int(vazio.get("turnos_restantes", -1)))
	var opcoes_vazias: Array = vazio.get("opcoes", [])
	_ok(vazio.get("opcoes", []) is Array and not opcoes_vazias.is_empty(),
		"o detalhe traz opcoes de producao, veio %d" % opcoes_vazias.size())

	# Com fila e progresso: custo e turnos_restantes acompanham a conta de produção do turno.
	j.executar({"tipo": "produzir", "cidade": cid, "item": "monumento"})
	cidade.progresso = 5
	var d: Dictionary = j.cidade_detalhe(cid)
	_ok(String(d.get("fila", "x")) == "monumento",
		"com fila o detalhe traz o item, veio \"%s\"" % String(d.get("fila", "")))
	_ok(int(d.get("progresso", -1)) == 5, "com fila o detalhe traz o progresso, veio %d" % int(d.get("progresso", -1)))
	var custo := int(d.get("custo", -1))
	_ok(custo == 20, "o custo do monumento e 20, veio %d" % custo)
	var prod := j.producao_turno(cid)
	var esperado := ceili(float(custo - 5) / float(maxi(prod, 1)))
	_ok(int(d.get("turnos_restantes", -1)) == esperado,
		"turnos_restantes bate com a conta, veio %d e esperava %d com producao %d" % [
			int(d.get("turnos_restantes", -1)), esperado, prod,
		])

	var opcoes: Array = d.get("opcoes", [])
	var achou := false
	for op in opcoes:
		if op is Dictionary and String(op.get("id", "")) == "monumento":
			achou = true
	_ok(achou, "as opcoes listam o monumento que esta na fila")


# ------------------------------------------------------------------ 6: rendimento dos edifícios

func _conferir_rendimento_edificios() -> void:
	var j = _novo()
	var cid := _fundar(j, 0)
	_ok(cid > 0, "existe cidade do jogador para o teste de rendimento, veio %d" % cid)
	if cid <= 0:
		return
	var cidade: Dictionary = j.cidade_por_id(cid)
	var base: Dictionary = j.rendimento(0)

	_erguer(cidade, "monumento")
	var com_monumento: Dictionary = j.rendimento(0)
	_ok(int(com_monumento.get("cultura", -99)) == int(base.get("cultura", -99)) + 2,
		"monumento soma 2 de cultura, veio %d e antes %d" % [
			int(com_monumento.get("cultura", -99)), int(base.get("cultura", -99)),
		])
	_ok(int(com_monumento.get("ouro", -99)) == int(base.get("ouro", -99)),
		"monumento nao mexe no ouro, veio %d e antes %d" % [
			int(com_monumento.get("ouro", -99)), int(base.get("ouro", -99)),
		])
	_ok(int(com_monumento.get("ciencia", -99)) == int(base.get("ciencia", -99)),
		"monumento nao mexe na ciencia, veio %d e antes %d" % [
			int(com_monumento.get("ciencia", -99)), int(base.get("ciencia", -99)),
		])
	_ok(int(com_monumento.get("producao", -99)) == int(base.get("producao", -99)),
		"monumento nao mexe na producao, veio %d e antes %d" % [
			int(com_monumento.get("producao", -99)), int(base.get("producao", -99)),
		])

	_erguer(cidade, "mercado")
	var com_mercado: Dictionary = j.rendimento(0)
	_ok(int(com_mercado.get("ouro", -99)) == int(com_monumento.get("ouro", -99)) + 3,
		"mercado soma 3 de ouro, veio %d e antes %d" % [
			int(com_mercado.get("ouro", -99)), int(com_monumento.get("ouro", -99)),
		])
	_ok(int(com_mercado.get("cultura", -99)) == int(com_monumento.get("cultura", -99)),
		"mercado nao mexe na cultura, veio %d e antes %d" % [
			int(com_mercado.get("cultura", -99)), int(com_monumento.get("cultura", -99)),
		])
	_ok(int(com_mercado.get("ciencia", -99)) == int(com_monumento.get("ciencia", -99)),
		"mercado nao mexe na ciencia, veio %d e antes %d" % [
			int(com_mercado.get("ciencia", -99)), int(com_monumento.get("ciencia", -99)),
		])

	_erguer(cidade, "biblioteca")
	var com_biblioteca: Dictionary = j.rendimento(0)
	_ok(int(com_biblioteca.get("ciencia", -99)) == int(com_mercado.get("ciencia", -99)) + 2,
		"biblioteca soma 2 de ciencia, veio %d e antes %d" % [
			int(com_biblioteca.get("ciencia", -99)), int(com_mercado.get("ciencia", -99)),
		])
	_ok(int(com_biblioteca.get("ouro", -99)) == int(com_mercado.get("ouro", -99)),
		"biblioteca nao mexe no ouro, veio %d e antes %d" % [
			int(com_biblioteca.get("ouro", -99)), int(com_mercado.get("ouro", -99)),
		])
	_ok(int(com_biblioteca.get("cultura", -99)) == int(com_mercado.get("cultura", -99)),
		"biblioteca nao mexe na cultura, veio %d e antes %d" % [
			int(com_biblioteca.get("cultura", -99)), int(com_mercado.get("cultura", -99)),
		])

	# Muralha tem todos os rendimentos zerados: nenhuma das quatro chaves pode mudar.
	var antes_muralha: Dictionary = j.rendimento(0)
	_erguer(cidade, "muralha")
	var com_muralha: Dictionary = j.rendimento(0)
	for chave in ["ouro", "ciencia", "cultura", "producao"]:
		_ok(int(com_muralha.get(chave, -99)) == int(antes_muralha.get(chave, -99)),
			"muralha de rendimento zerado nao muda " + chave + ", veio %d e antes %d" % [
				int(com_muralha.get(chave, -99)), int(antes_muralha.get(chave, -99)),
			])


# ------------------------------------------------------------------ 7: defesa dos edifícios

func _conferir_defesa_edificios() -> void:
	var j = _novo()
	var cid := _fundar(j, 0)
	_ok(cid > 0, "existe cidade do jogador para o teste de defesa, veio %d" % cid)
	if cid <= 0:
		return
	var cidade: Dictionary = j.cidade_por_id(cid)
	_ok(int(JOGO.BONUS_DEFESA.get("muralha", -1)) == 3,
		"BONUS_DEFESA da muralha e 3, veio %d" % int(JOGO.BONUS_DEFESA.get("muralha", -1)))
	_ok(int(JOGO.BONUS_DEFESA.get("quartel", -1)) == 2,
		"BONUS_DEFESA do quartel e 2, veio %d" % int(JOGO.BONUS_DEFESA.get("quartel", -1)))

	var pop := int(cidade.populacao)
	var base := j.defesa_da_cidade(cid)
	_ok(base == COMBATE.defesa_de_cidade(pop),
		"a defesa base e a do contrato de combate, veio %d e esperava %d" % [base, COMBATE.defesa_de_cidade(pop)])
	_ok(base == 6 + pop, "a defesa base e 6 mais a populacao, veio %d com pop %d" % [base, pop])

	_erguer(cidade, "muralha")
	var com_muralha := j.defesa_da_cidade(cid)
	_ok(com_muralha == base + 3, "a muralha soma 3 de defesa, veio %d e antes %d" % [com_muralha, base])

	_erguer(cidade, "quartel")
	var com_quartel := j.defesa_da_cidade(cid)
	_ok(com_quartel == com_muralha + 2, "o quartel soma 2 a mais sobre a muralha, veio %d e antes %d" % [
		com_quartel, com_muralha,
	])
	_ok(com_quartel == base + 5, "muralha e quartel somam 5 a base, veio %d e base %d" % [com_quartel, base])


# ------------------------------------------------------------------ 8: edifício desconhecido

func _conferir_edificio_desconhecido() -> void:
	var j = _novo()
	var cid := _fundar(j, 0)
	_ok(cid > 0, "existe cidade do jogador para o teste de id desconhecido, veio %d" % cid)
	if cid <= 0:
		return
	var cidade: Dictionary = j.cidade_por_id(cid)
	# Começa com um edifício real para provar que o id estranho não apaga o bônus da muralha.
	_erguer(cidade, "muralha")
	var rend_antes: Dictionary = j.rendimento(0)
	var def_antes := j.defesa_da_cidade(cid)

	_erguer(cidade, "predio_fantasma")
	_ok(_edificios(cidade).has("predio_fantasma"),
		"o id desconhecido ficou na lista da cidade, edificios %s" % str(_edificios(cidade)))
	var rend_depois: Dictionary = j.rendimento(0)
	var def_depois := j.defesa_da_cidade(cid)
	_ok(_mesmo_rendimento(rend_antes, rend_depois),
		"rendimento com id desconhecido e igual ao de antes, antes %s e depois %s" % [
			str(rend_antes), str(rend_depois),
		])
	_ok(def_depois == def_antes,
		"defesa com id desconhecido e igual ao de antes, veio %d e antes %d" % [def_depois, def_antes])
	_ok(rend_depois.has("ouro") and rend_depois.has("ciencia") and rend_depois.has("cultura")
		and rend_depois.has("producao"),
		"rendimento nao quebrou as chaves com id desconhecido, veio %s" % str(rend_depois))


# ------------------------------------------------------------------ 9: defesa sem cidade

func _conferir_defesa_sem_cidade() -> void:
	# A implementação busca a cidade por id e não filtra dono: id inexistente devolve 0,
	# cidade de outro dono devolve a conta normal de população e edifícios.
	var j = _novo()
	_ok(j.cidades.is_empty(), "a partida comeca sem cidade nenhuma, veio %d" % j.cidades.size())
	_ok(int(j.defesa_da_cidade(9999)) == 0,
		"defesa de id inexistente devolve 0, veio %d" % int(j.defesa_da_cidade(9999)))
	_ok(int(j.defesa_da_cidade(1)) == 0,
		"defesa do id 1 sem cidade devolve 0, veio %d" % int(j.defesa_da_cidade(1)))

	var cid_rival := _fundar(j, 1)
	_ok(cid_rival > 0, "o rival funda cidade para o teste de dono, veio %d" % cid_rival)
	if cid_rival <= 0:
		return
	var rival: Dictionary = j.cidade_por_id(cid_rival)
	var pop := int(rival.populacao)
	var valor_rival := int(j.defesa_da_cidade(cid_rival))
	_ok(valor_rival == COMBATE.defesa_de_cidade(pop),
		"cidade do rival devolve a defesa calculada, veio %d e esperava %d" % [valor_rival, COMBATE.defesa_de_cidade(pop)])
	_ok(valor_rival == 6 + pop, "sem edificio a cidade do rival defende 6 mais pop, veio %d com pop %d" % [
		valor_rival, pop,
	])
	_ok(valor_rival > 0, "a funcao nao devolve 0 so por a cidade ser de outro dono, veio %d" % valor_rival)

	# Com cidade do jogador no mapa o número da cidade do rival continua o mesmo.
	var cid_jogador := _fundar(j, 0)
	_ok(cid_jogador > 0, "o jogador tambem funda cidade nesse cenario, veio %d" % cid_jogador)
	_ok(int(j.defesa_da_cidade(cid_rival)) == valor_rival,
		"a defesa da cidade do rival nao depende de o jogador ter cidade, veio %d e antes %d" % [
			int(j.defesa_da_cidade(cid_rival)), valor_rival,
		])
	_ok(int(JOGO.TURNO_LIMITE) == TURNO_LIMITE_DOCUMENTADO,
		"TURNO_LIMITE continua documentado em %d, veio %d" % [TURNO_LIMITE_DOCUMENTADO, int(JOGO.TURNO_LIMITE)])
