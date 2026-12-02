extends SceneTree
# Prova da cidade: cancelamento de fila, painel de detalhe, rendimento e defesa.
# Roda sem tela: Godot --headless --path . --script tools/teste_cidade.gd --quit

const JOGO := preload("res://scripts/sim/jogo.gd")
const COMBATE := preload("res://scripts/sim/combate.gd")
const TERRITORIO := preload("res://scripts/sim/territorio.gd")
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
	_conferir_teto_de_unidades()
	_conferir_detalhe_chaves()
	_conferir_rendimento_edificios()
	_conferir_defesa_edificios()
	_conferir_edificio_desconhecido()
	_conferir_defesa_sem_cidade()
	_conferir_rendimento_por_populacao()
	_conferir_territorio_por_compra()
	_conferir_rendimento_soma_das_melhores()
	_conferir_terreno_melhor_rende_mais()
	_conferir_edificio_soma_no_tile()
	_conferir_piso_de_um()
	_conferir_determinismo_do_rendimento()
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


# A soma das cinco chaves é o rendimento total que as provas de crescimento comparam.
func _soma(rend: Dictionary) -> int:
	var total := 0
	for chave: String in TERRITORIO.CHAVES:
		total += int(rend.get(chave, 0))
	return total


# Leitura pela tabela do módulo puro: é assim que o teste escolhe qual casa comprar.
func _renda_do_tile(mapa, p: Vector2i) -> Dictionary:
	var tipo: String = String(mapa.tipo(p))
	var renda: Dictionary = TERRITORIO.rendimento_do_tile(tipo)
	return renda


# Mesmo desempate de territorio.gd, reescrito aqui para a prova não depender do módulo.
func _melhor_que(a: Dictionary, b: Dictionary) -> bool:
	for chave: String in TERRITORIO.CHAVES:
		var valor_a := int(a.get(chave, 0))
		var valor_b := int(b.get(chave, 0))
		if valor_a != valor_b:
			return valor_a > valor_b
	return false


func _distancia_hex(a: Vector2i, b: Vector2i) -> int:
	var dq := b.x - a.x
	var dr := b.y - a.y
	return int((absi(dq) + absi(dr) + absi(dq + dr)) / 2)


# Casas livres na borda de um raio, na ordem do raio, para a escolha da compra ser estável.
func _casas_livres_do_raio(j, cid: int, raio: int) -> Array:
	var cidade: Dictionary = j.cidade_por_id(cid)
	var centro: Vector2i = cidade.tile
	var livres := []
	for casa_bruta in TERRITORIO.tiles_validos(j.mapa, centro, raio):
		var casa: Vector2i = casa_bruta
		if int(j.cidade_do_tile(casa)) >= 0:
			continue
		if _distancia_hex(centro, casa) != raio:
			continue
		livres.append(casa)
	return livres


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
	# O multiplicador de ciência do balance é outro assunto: aqui a prova é o que o edifício
	# soma, então a partida roda com o multiplicador neutro.
	j.multiplicador_de_ciencia = 1.0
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
	_ok(int(j.catalogo_edificios.get("muralha", {}).get("defesa", -1)) == 3,
		"a defesa da muralha vem do dado e e 3, veio %d" % int(j.catalogo_edificios.get("muralha", {}).get("defesa", -1)))
	_ok(int(j.catalogo_edificios.get("quartel", {}).get("defesa", -1)) == 2,
		"a defesa do quartel vem do dado e e 2, veio %d" % int(j.catalogo_edificios.get("quartel", {}).get("defesa", -1)))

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


# ------------------------------------------------------------------ 10: populacao e rendimento

func _conferir_rendimento_por_populacao() -> void:
	var j = _novo()
	var cid := _fundar(j, 0)
	_ok(cid > 0, "existe cidade do jogador para o teste de populacao, veio %d" % cid)
	if cid <= 0:
		return
	var cidade: Dictionary = j.cidade_por_id(cid)
	var centro: Vector2i = cidade.tile
	var casas_antes: Array = j.tiles_da_cidade(cid)
	_ok(int(cidade.get("populacao", 0)) == 1,
		"a cidade nasce com populacao 1, veio %d" % int(cidade.get("populacao", 0)))
	_ok(casas_antes.size() == 7, "a cidade nasce com as 7 casas do raio 1, veio %d" % casas_antes.size())

	# Mesma cidade, mesmo tile e mesmo territorio: só a populacao muda, direto no dicionario.
	cidade.populacao = 1
	var de_um: Dictionary = j.rendimento_da_cidade(cid)
	cidade.populacao = 5
	var de_cinco: Dictionary = j.rendimento_da_cidade(cid)
	_ok(_soma(de_cinco) > _soma(de_um),
		"populacao 5 rende mais que populacao 1 na mesma cidade, veio %d contra %d" % [
			_soma(de_cinco), _soma(de_um),
		])
	var nenhuma_cai := true
	for chave: String in TERRITORIO.CHAVES:
		if int(de_cinco.get(chave, 0)) < int(de_um.get(chave, 0)):
			nenhuma_cai = false
	_ok(nenhuma_cai, "nenhuma das cinco chaves cai quando a populacao cresce, antes %s e depois %s" % [
		str(de_um), str(de_cinco),
	])
	_ok(j.cidade_por_id(cid).tile == centro, "a populacao cresce na mesma casa, centro " + str(centro))
	_ok(j.tiles_da_cidade(cid) == casas_antes, "a populacao cresce sem mexer no territorio")

	# Cada passo de populacao libera mais uma casa trabalhada, e o total sempre sobe.
	var anterior := 0
	var sempre_sobe := true
	for pop: int in [1, 2, 3, 4, 5]:
		cidade.populacao = pop
		var renda: Dictionary = j.rendimento_da_cidade(cid)
		if _soma(renda) <= anterior:
			sempre_sobe = false
		anterior = _soma(renda)
	_ok(sempre_sobe, "cada passo de populacao de 1 a 5 sobe o rendimento, o ultimo deu %d" % anterior)
	var trabalhadas_um: Array = TERRITORIO.melhor_conjunto(j.mapa, centro, 1, 2)
	var trabalhadas_cinco: Array = TERRITORIO.melhor_conjunto(j.mapa, centro, 1, 6)
	_ok(trabalhadas_um.size() == 2, "populacao 1 trabalha 2 casas, veio %d" % trabalhadas_um.size())
	_ok(trabalhadas_cinco.size() == 6, "populacao 5 trabalha 6 casas, veio %d" % trabalhadas_cinco.size())


# Acha uma partida em que a cidade do dono tenha uma casa fraca trabalhada no raio 1 e uma casa
# melhor livre no raio 2. Sem isso a prova de compra não tem o que medir.
func _vila_de_casa_fraca(dono: int) -> Dictionary:
	for semente: int in [SEMENTE, 1, 7, 12345, 20261129, 20261202, 99999, 424242, 555]:
		var j = JOGO.new()
		if not bool(j.iniciar(semente, 34, 24)):
			continue
		var cid := _fundar(j, dono)
		if cid <= 0:
			continue
		var cidade: Dictionary = j.cidade_por_id(cid)
		var centro: Vector2i = cidade.tile
		var raio := int(cidade.get("raio", TERRITORIO.RAIO_INICIAL))
		cidade.populacao = 5
		var trabalhadas: Array = TERRITORIO.melhor_conjunto(j.mapa, centro, raio, 6)
		if trabalhadas.size() != 6:
			continue
		var pior: Vector2i = trabalhadas[trabalhadas.size() - 1]
		var soma_pior := _soma(_renda_do_tile(j.mapa, pior))
		var soma_centro := _soma(_renda_do_tile(j.mapa, centro))
		var melhor_livre := -1
		for casa_bruta in _casas_livres_do_raio(j, cid, raio + 1):
			var casa: Vector2i = casa_bruta
			melhor_livre = maxi(melhor_livre, int(_soma(_renda_do_tile(j.mapa, casa))))
		if soma_pior < soma_centro and melhor_livre > soma_pior:
			return {"jogo": j, "cidade": cid, "semente": semente}
	return {}
# ------------------------------------------------------------------ 11: crescer o territorio

func _conferir_territorio_por_compra() -> void:
	# Comprar uma casa melhor que a pior trabalhada só mostra o rendimento subir quando a pior
	# trabalhada é fraca (água ou montanha rendem menos que terra). Com o continente maior isso
	# deixou de ser verdade em toda semente, então a vila é procurada na lista de sementes.
	var escolha := _vila_de_casa_fraca(1)
	_ok(not escolha.is_empty(), "existe vila com casa fraca no raio 1 para a prova de compra")
	if escolha.is_empty():
		return
	var j = escolha["jogo"]
	var cid: int = int(escolha["cidade"])
	if cid <= 0:
		return
	var cidade: Dictionary = j.cidade_por_id(cid)
	var centro: Vector2i = cidade.tile
	var raio := int(cidade.get("raio", TERRITORIO.RAIO_INICIAL))
	_ok(raio == TERRITORIO.RAIO_INICIAL, "a cidade nasce com raio 1, veio %d" % raio)
	_ok(j.tiles_da_cidade(cid).size() == 7, "a cidade nasce com 7 casas, veio %d" % j.tiles_da_cidade(cid).size())

	cidade.populacao = 5
	var trabalhadas: Array = TERRITORIO.melhor_conjunto(j.mapa, centro, raio, int(cidade.get("populacao", 1)) + 1)
	_ok(trabalhadas.size() == 6, "populacao 5 trabalha 6 casas, veio %d" % trabalhadas.size())
	var pior_bruta = trabalhadas[trabalhadas.size() - 1]
	var pior: Vector2i = pior_bruta
	var renda_pior: Dictionary = _renda_do_tile(j.mapa, pior)
	_ok(_soma(renda_pior) < _soma(_renda_do_tile(j.mapa, centro)),
		"a pior casa trabalhada rende menos que o centro, %s contra %s" % [
			str(renda_pior), str(_renda_do_tile(j.mapa, centro)),
		])

	# A casa a comprar sai da tabela: a melhor entre as livres do raio 2, que fazem o
	# alcance crescer e passam a concorrer ao conjunto das melhores.
	var livres: Array = _casas_livres_do_raio(j, cid, raio + 1)
	_ok(not livres.is_empty(), "existe casa livre no raio 2, veio %d" % livres.size())
	var comprada := Vector2i(-1, -1)
	var renda_comprada := {}
	for casa_bruta in livres:
		var casa: Vector2i = casa_bruta
		var renda: Dictionary = _renda_do_tile(j.mapa, casa)
		if renda_comprada.is_empty() or _melhor_que(renda, renda_comprada):
			comprada = casa
			renda_comprada = renda
	_ok(comprada.x >= 0, "a casa a comprar foi escolhida pela tabela, veio " + str(comprada))
	if comprada.x < 0:
		return
	_ok(_melhor_que(renda_comprada, renda_pior),
		"a casa escolhida rende mais que a pior casa do raio 1, %s contra %s" % [
			str(renda_comprada), str(renda_pior),
		])
	_ok(_soma(renda_comprada) > _soma(renda_pior),
		"a casa escolhida tambem soma mais que a pior casa do raio 1, %d contra %d" % [
			_soma(renda_comprada), _soma(renda_pior),
		])

	var rend_antes: Dictionary = j.rendimento_da_cidade(cid)
	# Com 7 casas a proxima custa 78 de ouro (8 + 3n + n*n): o teste abastece o dono para
	# isolar a prova do territorio da prova do ouro.
	var rival: Dictionary = j.jogador(1)
	rival.ouro = 100
	var ouro_antes := int(rival.get("ouro", 0))
	var preco: int = int(j.preco_do_tile(cid))
	_ok(preco == TERRITORIO.custo_de_compra_de_tile(7),
		"o preco da proxima casa e o da tabela para 7 casas, veio %d" % preco)
	var r: Dictionary = j.executar({"tipo": "comprar_tile", "cidade": cid, "alvo": comprada, "jogador": 1})
	_ok(bool(r.ok), "a compra da casa melhor e aceita: " + String(r.get("motivo", "")))
	if not bool(r.ok):
		return
	var rival_depois: Dictionary = j.jogador(1)
	_ok(int(rival_depois.get("ouro", 0)) == ouro_antes - preco,
		"a compra cobra %d de ouro, antes %d e depois %d" % [
			preco, ouro_antes, int(rival_depois.get("ouro", 0)),
		])
	_ok(j.tiles_da_cidade(cid).size() == 8,
		"o territorio cresce para 8 casas, veio %d" % j.tiles_da_cidade(cid).size())
	var cidade_depois: Dictionary = j.cidade_por_id(cid)
	_ok(int(cidade_depois.get("raio", 0)) == raio + 1,
		"o alcance cresce para 2 com a casa de borda, veio %d" % int(cidade_depois.get("raio", 0)))
	_ok(int(j.cidade_do_tile(comprada)) == cid,
		"a casa comprada passa a pertencer a cidade, veio %d" % int(j.cidade_do_tile(comprada)))

	var rend_depois: Dictionary = j.rendimento_da_cidade(cid)
	_ok(_soma(rend_depois) >= _soma(rend_antes),
		"crescer o territorio nao derruba o rendimento total, antes %d e depois %d" % [
			_soma(rend_antes), _soma(rend_depois),
		])
	_ok(_soma(rend_depois) > _soma(rend_antes),
		"crescer o territorio sobe o rendimento quando a casa comprada e melhor que a pior trabalhada, antes %d e depois %d" % [
			_soma(rend_antes), _soma(rend_depois),
		])
	var populacao_depois := int(cidade_depois.get("populacao", 1))
	var novas: Array = TERRITORIO.melhor_conjunto(j.mapa, centro, raio + 1, populacao_depois + 1)
	_ok(novas.has(comprada), "a casa comprada entra no conjunto das melhores do territorio")
	# A troca não é neutra por moeda: a água rendia ouro e sai do conjunto ao entrar a planície.
	print("  compra em %s: total %d -> %d, ouro %d -> %d (a casa de agua sai das melhores)" % [
		str(comprada), _soma(rend_antes), _soma(rend_depois),
		int(rend_antes.get("ouro", 0)), int(rend_depois.get("ouro", 0)),
	])


# ------------------------------------------------------------------ 12: soma das melhores

func _conferir_rendimento_soma_das_melhores() -> void:
	var j = _novo()
	var cid := _fundar(j, 0)
	_ok(cid > 0, "existe cidade do jogador para a soma das melhores, veio %d" % cid)
	if cid <= 0:
		return
	var cidade: Dictionary = j.cidade_por_id(cid)
	var centro: Vector2i = cidade.tile
	var raio := int(cidade.get("raio", TERRITORIO.RAIO_INICIAL))
	cidade.populacao = 1
	var casas: Array = TERRITORIO.melhor_conjunto(j.mapa, centro, raio, int(cidade.get("populacao", 1)) + 1)
	_ok(casas.size() == 2, "a populacao 1 trabalha 2 casas, veio %d" % casas.size())
	if casas.size() != 2:
		return
	var primeira: Vector2i = casas[0]
	var segunda: Vector2i = casas[1]
	var manual := {"comida": 0, "producao": 0, "ouro": 0, "ciencia": 0, "cultura": 0}
	for casa_bruta in casas:
		var casa: Vector2i = casa_bruta
		var renda: Dictionary = _renda_do_tile(j.mapa, casa)
		for chave: String in TERRITORIO.CHAVES:
			manual[chave] = int(manual[chave]) + int(renda.get(chave, 0))
	var da_cidade: Dictionary = j.rendimento_da_cidade(cid)
	_ok(da_cidade == manual,
		"o rendimento da cidade e a soma das 2 melhores casas, veio %s e esperava %s" % [
			str(da_cidade), str(manual),
		])
	_ok(not _melhor_que(_renda_do_tile(j.mapa, segunda), _renda_do_tile(j.mapa, primeira)),
		"a primeira casa escolhida nao e pior que a segunda, veio " + str(casas))
	var territorio: Array = j.tiles_da_cidade(cid)
	_ok(territorio.size() == 7, "o territorio tem 7 casas, veio %d" % territorio.size())
	_ok(territorio.has(primeira) and territorio.has(segunda),
		"as duas casas trabalhadas estao no territorio da cidade")
	var total_do_territorio := 0
	for casa_bruta in territorio:
		var casa: Vector2i = casa_bruta
		total_do_territorio += _soma(_renda_do_tile(j.mapa, casa))
	_ok(total_do_territorio > _soma(da_cidade),
		"a cidade nao soma todas as casas: todas dariam %d e a cidade entrega %d" % [
			total_do_territorio, _soma(da_cidade),
		])
	_ok(j.comida_da_cidade(cid) == int(da_cidade.get("comida", 0)),
		"a comida da cidade acompanha a comida das casas, veio %d e casas %d" % [
			j.comida_da_cidade(cid), int(da_cidade.get("comida", 0)),
		])


# ------------------------------------------------------------------ 13: terreno melhor rende mais

func _conferir_terreno_melhor_rende_mais() -> void:
	# A semente 20261201 já traz planície, campo e floresta na cidade do jogador e água na
	# vila costeira do rival, então não foi preciso trocar de semente para achar diversidade.
	var tabela: Dictionary = TERRITORIO.RENDIMENTO_POR_TIPO
	_ok(int(Dictionary(tabela.get("colina", {})).get("producao", 0)) == 3,
		"a colina e a maior producao da tabela, veio %d" % int(Dictionary(tabela.get("colina", {})).get("producao", 0)))
	var maior_producao := 0
	var maior_comida := 0
	var tipos_com_ouro := 0
	for tipo_bruto in tabela.keys():
		var renda: Dictionary = TERRITORIO.rendimento_do_tile(String(tipo_bruto))
		maior_producao = maxi(maior_producao, int(renda.get("producao", 0)))
		maior_comida = maxi(maior_comida, int(renda.get("comida", 0)))
		if int(renda.get("ouro", 0)) > 0:
			tipos_com_ouro += 1
	_ok(maior_producao == 3, "a maior producao da tabela e 3, veio %d" % maior_producao)
	_ok(maior_comida == 2, "a maior comida da tabela e 2, veio %d" % maior_comida)
	_ok(tipos_com_ouro == 1, "so a agua da ouro na tabela, veio %d tipo com ouro" % tipos_com_ouro)

	# Na cidade do jogador, campo e planície disputam produção contra comida.
	var j = _novo()
	var cid := _fundar(j, 0)
	var campo := Vector2i(-1, -1)
	var planicie := Vector2i(-1, -1)
	for casa_bruta in j.tiles_da_cidade(cid):
		var casa: Vector2i = casa_bruta
		var tipo: String = String(j.mapa.tipo(casa))
		if tipo == "campo" and campo.x < 0:
			campo = casa
		if tipo == "planície" and planicie.x < 0:
			planicie = casa
	_ok(campo.x >= 0 and planicie.x >= 0,
		"a cidade do jogador tem campo e planicie, campo %s e planicie %s" % [str(campo), str(planicie)])
	if campo.x < 0 or planicie.x < 0:
		return
	var dados_campo: Dictionary = j.dados_da_casa(campo, 0)
	var dados_planicie: Dictionary = j.dados_da_casa(planicie, 0)
	var renda_campo: Dictionary = dados_campo.get("rendimento", {})
	var renda_planicie: Dictionary = dados_planicie.get("rendimento", {})
	_ok(int(renda_campo.get("producao", 0)) > int(renda_planicie.get("producao", 0)),
		"o campo produz mais que a planicie na mesma cidade, %d contra %d" % [
			int(renda_campo.get("producao", 0)), int(renda_planicie.get("producao", 0)),
		])
	_ok(int(renda_planicie.get("comida", 0)) > int(renda_campo.get("comida", 0)),
		"a planicie alimenta mais que o campo na mesma cidade, %d contra %d" % [
			int(renda_planicie.get("comida", 0)), int(renda_campo.get("comida", 0)),
		])
	_ok(int(renda_campo.get("producao", 0)) == int(TERRITORIO.rendimento_do_tile("campo").get("producao", 0)),
		"dados_da_casa entrega a producao da tabela para o campo")
	print("  terreno: campo producao %d contra planicie producao %d; planicie comida %d contra campo comida %d" % [
		int(renda_campo.get("producao", 0)), int(renda_planicie.get("producao", 0)),
		int(renda_planicie.get("comida", 0)), int(renda_campo.get("comida", 0)),
	])

	# Na vila costeira do rival, agua e planície se comparam por ouro e comida.
	var j2 = _novo()
	var cid_rival := _fundar(j2, 1)
	var agua := Vector2i(-1, -1)
	var planicie_rival := Vector2i(-1, -1)
	for casa_bruta in j2.tiles_da_cidade(cid_rival):
		var casa: Vector2i = casa_bruta
		var tipo: String = String(j2.mapa.tipo(casa))
		if tipo == "água" and agua.x < 0:
			agua = casa
		if tipo == "planície" and planicie_rival.x < 0:
			planicie_rival = casa
	_ok(agua.x >= 0, "a vila do rival e costeira, agua " + str(agua))
	_ok(planicie_rival.x >= 0, "a vila do rival tambem tem planicie, planicie " + str(planicie_rival))
	if agua.x < 0 or planicie_rival.x < 0:
		return
	var dados_agua: Dictionary = j2.dados_da_casa(agua, 0)
	var dados_planicie_rival: Dictionary = j2.dados_da_casa(planicie_rival, 0)
	var renda_agua: Dictionary = dados_agua.get("rendimento", {})
	var renda_plana: Dictionary = dados_planicie_rival.get("rendimento", {})
	_ok(int(renda_agua.get("ouro", 0)) > int(renda_plana.get("ouro", 0)),
		"a agua rende ouro e a planicie nao, %d contra %d" % [
			int(renda_agua.get("ouro", 0)), int(renda_plana.get("ouro", 0)),
		])
	_ok(int(renda_plana.get("comida", 0)) > int(renda_agua.get("comida", 0)),
		"a planicie alimenta mais que a agua, %d contra %d" % [
			int(renda_plana.get("comida", 0)), int(renda_agua.get("comida", 0)),
		])
	print("  terreno: agua ouro %d contra planicie ouro %d; planicie comida %d contra agua comida %d" % [
		int(renda_agua.get("ouro", 0)), int(renda_plana.get("ouro", 0)),
		int(renda_plana.get("comida", 0)), int(renda_agua.get("comida", 0)),
	])


# ------------------------------------------------------------------ 14: edificio soma no tile

func _conferir_edificio_soma_no_tile() -> void:
	var j = _novo()
	var cid := _fundar(j, 0)
	_ok(cid > 0, "existe cidade do jogador para o teste do edificio, veio %d" % cid)
	if cid <= 0:
		return
	var cidade: Dictionary = j.cidade_por_id(cid)
	cidade.populacao = 1
	var casas_um: Dictionary = j.rendimento_da_cidade(cid)
	var base_um := j.producao_turno(cid)
	_ok(base_um == int(casas_um.get("producao", 0)),
		"sem edificio a producao do turno e a das casas, veio %d e casas %d" % [
			base_um, int(casas_um.get("producao", 0)),
		])

	# O edifício entra pelo mesmo caminho que o arquivo já usava, direto na lista da cidade.
	var celeiro: Dictionary = j.catalogo_edificios.get("celeiro", {})
	var ganho_celeiro := int(Dictionary(celeiro.get("rendimento", {})).get("producao", 0))
	_ok(ganho_celeiro == 1, "o celeiro rende 1 de producao no catalogo, veio %d" % ganho_celeiro)
	_erguer(cidade, "celeiro")
	var com_celeiro := j.producao_turno(cid)
	_ok(com_celeiro == base_um + ganho_celeiro,
		"o celeiro soma em cima das casas, veio %d e esperava %d" % [com_celeiro, base_um + ganho_celeiro])
	_ok(com_celeiro > int(j.rendimento_da_cidade(cid).get("producao", 0)),
		"o edificio nao substitui o rendimento das casas, veio %d com casas %d" % [
			com_celeiro, int(j.rendimento_da_cidade(cid).get("producao", 0)),
		])

	# Com populacao 5 a conta continua sendo as casas mais o edifício, sem fórmula por populacao.
	cidade.populacao = 5
	var casas_cinco: Dictionary = j.rendimento_da_cidade(cid)
	var producao_cinco := j.producao_turno(cid)
	_ok(producao_cinco == int(casas_cinco.get("producao", 0)) + ganho_celeiro,
		"com populacao 5 a producao e as casas mais o celeiro, veio %d e esperava %d" % [
			producao_cinco, int(casas_cinco.get("producao", 0)) + ganho_celeiro,
		])
	_ok(producao_cinco - com_celeiro == int(casas_cinco.get("producao", 0)) - int(casas_um.get("producao", 0)),
		"a diferenca de populacao entra pelas casas, %d contra %d" % [
			producao_cinco - com_celeiro, int(casas_cinco.get("producao", 0)) - int(casas_um.get("producao", 0)),
		])
	var oficina: Dictionary = j.catalogo_edificios.get("oficina", {})
	var ganho_oficina := int(Dictionary(oficina.get("rendimento", {})).get("producao", 0))
	_erguer(cidade, "oficina")
	_ok(j.producao_turno(cid) == producao_cinco + ganho_oficina,
		"cada edificio de producao soma o proprio ganho, veio %d e esperava %d" % [
			j.producao_turno(cid), producao_cinco + ganho_oficina,
		])
	print("  edificio: casas %d, celeiro +%d, oficina +%d, producao do turno %d" % [
		int(casas_cinco.get("producao", 0)), ganho_celeiro, ganho_oficina, j.producao_turno(cid),
	])


# ------------------------------------------------------------------ 15: piso de um

# Mapa falso só de leitura, para provar o piso sem depender do relevo da semente.
class MapaFalso extends RefCounted:
	var tipos := {}

	func existe(p: Vector2i) -> bool:
		return tipos.has(p)

	func tipo(p: Vector2i) -> String:
		return String(tipos.get(p, ""))


func _conferir_piso_de_um() -> void:
	# O piso existe porque a tabela de terreno não dá ciência em tipo nenhum: sem ele, cidade
	# de montanha pararia a pesquisa e não teria comida nem produção para crescer.
	var tabela: Dictionary = TERRITORIO.RENDIMENTO_POR_TIPO
	var algum_ciencia := false
	for tipo_bruto in tabela.keys():
		if int(Dictionary(tabela[tipo_bruto]).get("ciencia", 0)) > 0:
			algum_ciencia = true
	_ok(not algum_ciencia, "a tabela de terreno nao da ciencia em tipo nenhum, e por isso o piso existe")

	var j = _novo()
	var cid := _fundar(j, 0)
	_ok(cid > 0, "existe cidade do jogador para o teste do piso, veio %d" % cid)
	if cid <= 0:
		return
	var cidade: Dictionary = j.cidade_por_id(cid)
	var centro: Vector2i = cidade.tile
	var falso := MapaFalso.new()
	for casa_bruta in TERRITORIO.tiles_do_raio(centro, TERRITORIO.RAIO_MAXIMO):
		var casa: Vector2i = casa_bruta
		falso.tipos[casa] = "montanha"
	j.mapa = falso
	var casas: Dictionary = j.rendimento_da_cidade(cid)
	var zeradas := true
	for chave: String in TERRITORIO.CHAVES:
		if int(casas.get(chave, -1)) != 0:
			zeradas = false
	_ok(zeradas, "cidade cercada de montanha tem rendimento de casas zerado, veio " + str(casas))
	_ok(j.comida_da_cidade(cid) == 1, "a comida da cidade de montanha tem piso 1, veio %d" % j.comida_da_cidade(cid))
	_ok(j.producao_turno(cid) == 1, "a producao da cidade de montanha tem piso 1, veio %d" % j.producao_turno(cid))
	# A prova é o piso do rendimento, não o multiplicador do balance: ciência neutra aqui.
	j.multiplicador_de_ciencia = 1.0
	var do_dono: Dictionary = j.rendimento(0)
	_ok(int(do_dono.get("ouro", 0)) == int(JOGO.OURO_BASE) + 1,
		"o ouro da cidade de montanha tem piso 1, veio %d" % int(do_dono.get("ouro", 0)))
	_ok(int(do_dono.get("ciencia", 0)) == int(JOGO.CIENCIA_BASE) + 1,
		"a ciencia da cidade de montanha tem piso 1, veio %d" % int(do_dono.get("ciencia", 0)))
	_ok(int(do_dono.get("cultura", 0)) == int(JOGO.CULTURA_BASE) + 1,
		"a cultura da cidade de montanha tem piso 1, veio %d" % int(do_dono.get("cultura", 0)))
	_ok(int(do_dono.get("producao", 0)) == 1,
		"a producao do dono com cidade de montanha e 1, veio %d" % int(do_dono.get("producao", 0)))

	# No mapa real, de terra, a ciencia das casas também é zero e a ciencia do dono vem do piso.
	var j2 = _novo()
	j2.multiplicador_de_ciencia = 1.0
	var cid_real := _fundar(j2, 0)
	_ok(int(j2.rendimento_da_cidade(cid_real).get("ciencia", -1)) == 0,
		"as casas do mapa real nao dao ciencia, veio %d" % int(j2.rendimento_da_cidade(cid_real).get("ciencia", -1)))
	var do_dono_real: Dictionary = j2.rendimento(0)
	_ok(int(do_dono_real.get("ciencia", 0)) == int(JOGO.CIENCIA_BASE) + 1,
		"no mapa real a ciencia do dono tambem fica no piso, veio %d" % int(do_dono_real.get("ciencia", 0)))


# ------------------------------------------------------------------ 16: determinismo

func _conferir_determinismo_do_rendimento() -> void:
	var j = _novo()
	var cid := _fundar(j, 0)
	_ok(cid > 0, "existe cidade do jogador para o teste de determinismo, veio %d" % cid)
	if cid <= 0:
		return
	var cidade: Dictionary = j.cidade_por_id(cid)
	var centro: Vector2i = cidade.tile
	var raio := int(cidade.get("raio", TERRITORIO.RAIO_INICIAL))
	cidade.populacao = 3
	var antes := String(j.assinatura())
	var renda_do_dono: Dictionary = j.rendimento(0)
	var primeira: Dictionary = j.rendimento_da_cidade(cid)
	var casas_primeira: Array = TERRITORIO.melhor_conjunto(j.mapa, centro, raio, 4)
	var segunda: Dictionary = j.rendimento_da_cidade(cid)
	var casas_segunda: Array = TERRITORIO.melhor_conjunto(j.mapa, centro, raio, 4)
	var depois := String(j.assinatura())
	_ok(primeira == segunda,
		"duas chamadas seguidas de rendimento_da_cidade devolvem o mesmo, veio %s e %s" % [
			str(primeira), str(segunda),
		])
	_ok(primeira.keys() == segunda.keys(), "a ordem das cinco chaves nao muda entre chamadas")
	_ok(casas_primeira == casas_segunda,
		"as mesmas casas sao escolhidas em duas chamadas seguidas, veio %s e %s" % [
			str(casas_primeira), str(casas_segunda),
		])
	_ok(casas_primeira.size() == 4, "populacao 3 trabalha 4 casas, veio %d" % casas_primeira.size())
	_ok(antes == depois, "ler o rendimento nao muda o estado, a assinatura continua a mesma")
	var ordem_ok := true
	for indice: int in range(casas_primeira.size() - 1):
		var esta: Vector2i = casas_primeira[indice]
		var seguinte: Vector2i = casas_primeira[indice + 1]
		if _melhor_que(_renda_do_tile(j.mapa, seguinte), _renda_do_tile(j.mapa, esta)):
			ordem_ok = false
	_ok(ordem_ok, "a ordem das casas escolhidas vai da melhor para a pior")
	_ok(j.rendimento(0) == renda_do_dono,
		"o rendimento do dono tambem e o mesmo depois de ler o rendimento da cidade")

# ------------------------------------------------------------------ 4b: teto de unidades

func _primeira_unidade_do_catalogo(j) -> Dictionary:
	for opcao in j.opcoes_da_cidade(int(j.cidades[0].id)):
		if String(opcao.get("tipo", "")) == "unidade":
			return opcao
	return {}


func _conferir_teto_de_unidades() -> void:
	# O teto por cidade segura a espiral de unidades: a unidade pronta nao nasce e a cidade
	# fica travada com o motivo escrito, do mesmo jeito que a falta de casa livre.
	var j = _novo()
	var cid := _fundar(j, 0)
	_ok(cid > 0, "existe cidade do jogador para o teste do teto, veio %d" % cid)
	if cid <= 0:
		return
	# De fábrica o teto é 4 por cidade, que é o número fixado na fase 10.
	_ok(j.teto_de_unidades(0) == 4, "de fabrica o teto e 4 por cidade, veio %d" % j.teto_de_unidades(0))
	j.teto_por_cidade = 0
	_ok(j.teto_de_unidades(0) == 0, "com a alavanca em zero o teto nao limita")
	j.teto_por_cidade = 4
	var unidade: Dictionary = _primeira_unidade_do_catalogo(j)
	_ok(not unidade.is_empty(), "o catalogo tem unidade para enfileirar")
	if unidade.is_empty():
		return
	var custo := int(unidade.get("custo", 0))
	var antes := j.unidades_do_dono(0)
	_ok(antes >= 1, "o jogador tem guerra no tabuleiro depois de fundar, veio %d" % antes)

	j.teto_por_cidade = 1
	_ok(j.teto_de_unidades(0) == 1, "teto por cidade 1 com uma cidade da 1, veio %d" % j.teto_de_unidades(0))
	var cidade: Dictionary = j.cidade_por_id(cid)
	j.executar({"tipo": "produzir", "cidade": cid, "item": String(unidade.get("id", ""))})
	cidade.progresso = custo
	j.avancar_turno()
	_ok(j.unidades_do_dono(0) == antes, "no teto a unidade nao nasce, veio %d" % j.unidades_do_dono(0))
	var segurada: Dictionary = j.cidade_detalhe(cid)
	_ok(bool(segurada.get("travada", false)), "a cidade fica travada no teto")
	var motivo := String(segurada.get("motivo_travada", ""))
	_ok(motivo.begins_with("Teto de unidades"), "o motivo fala do teto, veio \"%s\"" % motivo)
	_ok(motivo.contains("de 1"), "o motivo mostra o teto, veio \"%s\"" % motivo)
	_ok(int(segurada.get("progresso", -1)) == custo,
		"o progresso para no custo, veio %d" % int(segurada.get("progresso", -1)))
	var avisou := false
	for evento in j.eventos:
		if String(evento.get("tipo", "")) == "cidade" and String(evento.get("texto", "")).contains("Teto de unidades"):
			avisou = true
	_ok(avisou, "o aviso do teto entra nos eventos da cidade")

	j.teto_por_cidade = 0
	j.avancar_turno()
	_ok(j.unidades_do_dono(0) == antes + 1, "sem teto a unidade segurada nasce no turno seguinte, veio %d" % j.unidades_do_dono(0))
	_ok(not bool(j.cidade_detalhe(cid).get("travada", true)), "e a cidade destrava")

	# Teto por populacao: a conta e 2 por ponto, e a soma e das cidades do dono.
	var outro = _novo()
	var cid2 := _fundar(outro, 0)
	_ok(cid2 > 0, "existe cidade para o teste do teto por populacao, veio %d" % cid2)
	outro.teto_por_populacao = 2
	var populacao := 0
	for c in outro.cidades:
		if int(c.dono) == 0:
			populacao += int(c.populacao)
	_ok(outro.teto_de_unidades(0) == 2 * populacao,
		"teto por populacao 2 com pop %d da %d, veio %d" % [populacao, 2 * populacao, outro.teto_de_unidades(0)])
	outro.teto_por_populacao = 0
	outro.teto_por_cidade = 3
	_ok(outro.teto_de_unidades(0) == 3, "com as duas contas ligadas vale a por cidade, veio %d" % outro.teto_de_unidades(0))
