extends SceneTree
# Prova da cidade: cancelamento de fila, painel de detalhe, rendimento e defesa.
# Roda sem tela: Godot --headless --path . --script tools/teste_cidade.gd --quit

const JOGO := preload("res://scripts/sim/jogo.gd")
const COMBATE := preload("res://scripts/sim/combate.gd")
const TERRITORIO := preload("res://scripts/sim/territorio.gd")
const SEMENTE := 20261201
const TURNO_LIMITE_DOCUMENTADO := 300

# Total esperado de provas: o N é um contrato, não um acidente da máquina.
# Uma prova que aborta antes de contar (SCRIPT ERROR na avaliação do argumento
# do _ok, por exemplo) não soma em provas nem em falhas, então só o total
# entrega o aborto.
const TOTAL_ESPERADO := 567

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
	_conferir_ataque_da_cidade()
	_conferir_renomear()
	_conferir_nome_de_cidade_unico()
	_conferir_nomes_por_povo()
	_conferir_fundar_so_colono()
	print("")
	if provas != TOTAL_ESPERADO:
		print("FALHOU: TESTE DA CIDADE: contou %d provas, esperava %d" % [provas, TOTAL_ESPERADO])
		falhas += 1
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
	# A conta usa producao_efetiva, que e a mesma que cidade_detalhe usa e a mesma que acumula
	# na fila: cidade contente entrega 1,25 vez a base e cidade infeliz 0,75, e desde a fatia A1
	# a cidade nova ja pode nascer contente com luxo no raio.
	var prod := j.producao_efetiva(cid)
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
	# O painel da cidade abre a mesma conta casa a casa. A lista tem de bater com a seleção
	# que a simulação já faz e somar exatamente o rendimento que ela entrega.
	var trabalhadas: Array = TERRITORIO.casas_trabalhadas(
		j.mapa, centro, raio, int(cidade.get("populacao", 1)), j._extras_das_casas())
	_ok(trabalhadas.size() == 2, "a lista aberta tem as 2 casas trabalhadas, veio %d" % trabalhadas.size())
	var mesma_ordem := trabalhadas.size() == casas.size()
	var soma_das_casas := {"comida": 0, "producao": 0, "ouro": 0, "ciencia": 0, "cultura": 0}
	for posicao in range(trabalhadas.size()):
		var item: Dictionary = trabalhadas[posicao]
		if mesma_ordem and item["casa"] != casas[posicao]:
			mesma_ordem = false
		var renda_da_casa: Dictionary = item["rendimento"]
		for chave: String in TERRITORIO.CHAVES:
			soma_das_casas[chave] = int(soma_das_casas[chave]) + int(renda_da_casa.get(chave, 0))
	_ok(mesma_ordem, "a lista aberta respeita a ordem da selecao da cidade")
	_ok(soma_das_casas == da_cidade,
		"a lista aberta soma o rendimento da cidade, veio %s e esperava %s" % [
			str(soma_das_casas), str(da_cidade),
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

# Mapa falso só de leitura, para provar o piso sem depender do relevo da semente. Ele responde
# também a camada de recurso: num mundo só de montanha não há recurso nenhum, porque montanha é
# o terreno sem recurso em scripts/sim/recursos.gd (TERRENO_SEM_RECURSO).
class MapaFalso extends RefCounted:
	var tipos := {}

	func existe(p: Vector2i) -> bool:
		return tipos.has(p)

	func tipo(p: Vector2i) -> String:
		return String(tipos.get(p, ""))

	func casas_com_recurso() -> Dictionary:
		return {}

	func recurso(_p: Vector2i) -> String:
		return ""

	func nome_do_recurso(_p: Vector2i) -> String:
		return ""

	func rendimento_do_recurso(_p: Vector2i) -> Dictionary:
		return {}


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


# ------------------------------------------------------------------ 18: ataque da cidade

# A fase 17 deu à cidade um ataque no começo do turno do dono: um alvo só, o inimigo encostado
# de menor vida, com dano igual à defesa que a cidade já tinha. As provas abaixo leem o campo
# "ataques_de_cidade" que avancar_turno devolve, e por isso provam o número do dano e não só
# que a unidade levou dano.

# Casas vizinhas do centro sem unidade e sem outra cidade em cima: onde o alvo pode ficar.
func _casas_livres_encostadas(j, cidade_id: int) -> Array:
	var saida := []
	var cidade: Dictionary = j.cidade_por_id(cidade_id)
	if cidade.is_empty():
		return saida
	for casa_bruta in j.mapa.vizinhos(cidade.tile):
		var casa: Vector2i = casa_bruta
		if not j.mapa.passavel(casa):
			continue
		if not j.unidade_no_tile(casa).is_empty():
			continue
		if not j.cidade_no_tile(casa).is_empty():
			continue
		saida.append(casa)
	return saida


# Casa passável e livre a dois passos do centro, para provar que a cidade não alcança quem
# não está encostado. Devolve (-9999,-9999) quando o mapa não dá.
func _casa_a_dois_passos(j, cidade_id: int) -> Vector2i:
	var cidade: Dictionary = j.cidade_por_id(cidade_id)
	if cidade.is_empty():
		return Vector2i(-9999, -9999)
	var centro: Vector2i = cidade.tile
	for primeira_bruta in j.mapa.vizinhos(centro):
		var primeira: Vector2i = primeira_bruta
		for segunda_bruta in j.mapa.vizinhos(primeira):
			var segunda: Vector2i = segunda_bruta
			if segunda == centro or j.mapa.vizinhos(centro).has(segunda):
				continue
			if not j.mapa.passavel(segunda):
				continue
			if not j.unidade_no_tile(segunda).is_empty():
				continue
			if not j.cidade_no_tile(segunda).is_empty():
				continue
			return segunda
	return Vector2i(-9999, -9999)


func _ataques_da_cidade(resultado: Dictionary, cidade_id: int) -> Array:
	var saida := []
	for bruto in resultado.get("ataques_de_cidade", []):
		var ataque: Dictionary = bruto
		if int(ataque.get("cidade", -1)) == cidade_id:
			saida.append(ataque)
	return saida


func _ataque_da_cidade(resultado: Dictionary, cidade_id: int) -> Dictionary:
	var lista := _ataques_da_cidade(resultado, cidade_id)
	if lista.is_empty():
		return {}
	return lista[0]


func _conferir_ataque_da_cidade() -> void:
	# Dano, alvo e alcance: um inimigo encostado leva a defesa da cidade, um a dois passos
	# não é tocado, e o ataque acontece no começo do turno do dono da cidade.
	var j = _novo()
	var cid := _fundar(j, 0)
	_ok(cid > 0, "existe cidade do jogador para o teste do ataque, veio %d" % cid)
	if cid <= 0:
		return
	var cidade: Dictionary = j.cidade_por_id(cid)
	var casas: Array = _casas_livres_encostadas(j, cid)
	_ok(casas.size() >= 1, "a cidade tem casa livre encostada, veio %d" % casas.size())
	if casas.is_empty():
		return
	# Regra de 10/12/2026: cidade sem Muralha e sem unidade de combate na propria casa nao
	# ataca. A prova negativa vem antes da Muralha, no jogo proprio, para nao depender do que
	# a IA do rival faz com o guerreiro encostado no turno dela.
	var sem_muralha = _novo()
	var cid_sem: int = _fundar(sem_muralha, 0)
	if cid_sem <= 0:
		_ok(false, "existe cidade para a prova do ataque sem muralha")
	else:
		var casas_sem: Array = _casas_livres_encostadas(sem_muralha, cid_sem)
		if casas_sem.is_empty():
			_ok(false, "sem casa livre encostada para a prova do ataque sem muralha")
		else:
			sem_muralha._criar_unidade(1, "guerreiro", casas_sem[0], 2)
			var sem_ataque: Dictionary = sem_muralha.executar({"tipo": "turno"})
			_ok(_ataque_da_cidade(sem_ataque, cid_sem).is_empty(),
				"cidade sem muralha e sem guarnicao nao ataca o inimigo encostado")
	var populacao := int(cidade.populacao)
	var defesa := int(j.defesa_da_cidade(cid))
	_ok(defesa == 6 + populacao, "a defesa da cidade e 6 mais populacao, veio %d com pop %d" % [defesa, populacao])
	# A Muralha e o que da a esta cidade o direito de responder, e os 3 dela entram no dano.
	_ok(not bool(j.cidade_se_defende(cid)), "a cidade da prova comeca sem se defender")
	cidade["edificios"] = ["muralha"]
	_ok(bool(j.cidade_se_defende(cid)), "com muralha a cidade se defende")
	defesa = int(j.defesa_da_cidade(cid))
	_ok(defesa == 6 + populacao + 3, "a muralha soma 3 na defesa da cidade, veio %d" % defesa)
	var alvo := int(j._criar_unidade(1, "guerreiro", casas[0], 2))
	var longe_em: Vector2i = _casa_a_dois_passos(j, cid)
	var distante := -1
	if longe_em != Vector2i(-9999, -9999):
		distante = int(j._criar_unidade(1, "guerreiro", longe_em, 2))
	var resultado: Dictionary = j.executar({"tipo": "turno"})
	var registro := _ataque_da_cidade(resultado, cid)
	_ok(not registro.is_empty(), "a cidade ataca o inimigo encostado no comeco do turno")
	if registro.is_empty():
		return
	_ok(int(registro.dano) == defesa, "o dano e a defesa da cidade (%d), veio %d" % [defesa, int(registro.dano)])
	_ok(int(registro.alvo) == alvo, "o alvo e o inimigo encostado, veio %d e esperava %d" % [int(registro.alvo), alvo])
	_ok(int(registro.vida) == COMBATE.VIDA_MAX - defesa,
		"restam %d de vida no alvo, veio %d" % [COMBATE.VIDA_MAX - defesa, int(registro.vida)])
	_ok(not bool(registro.derrubou), "com vida cheia o ataque nao derruba")
	_ok(String(registro.tipo_alvo) == "guerreiro", "o registro diz o tipo do alvo, veio %s" % String(registro.tipo_alvo))
	_ok(resultado.eventos.has("combate"), "o canal de combate entra nos eventos do turno")
	var avisou := false
	var nome_da_cidade := String(cidade.nome)
	for evento in j.eventos:
		if String(evento.get("tipo", "")) != "combate":
			continue
		var texto := String(evento.get("texto", ""))
		if texto.contains(nome_da_cidade) and texto.contains("acertou"):
			avisou = true
	_ok(avisou, "o ataque da cidade deixa evento no canal combate, com cidade e dano")
	if distante > 0:
		_ok(int(j.unidade_por_id(distante).get("vida", -1)) == COMBATE.VIDA_MAX,
			"o inimigo a dois passos nao e tocado, vida %d" % int(j.unidade_por_id(distante).get("vida", -1)))
		var tocado := false
		for ataque_variante in resultado.get("ataques_de_cidade", []):
			var ataque: Dictionary = ataque_variante
			if int(ataque.alvo) == distante:
				tocado = true
		_ok(not tocado, "nenhum registro de ataque aponta para quem nao esta encostado")

	# Menor vida, empate pelo menor id e um alvo só por turno.
	var j2 = _novo()
	var cid2 := _fundar(j2, 0)
	_ok(cid2 > 0, "existe cidade do jogador para o teste de alvo, veio %d" % cid2)
	if cid2 <= 0:
		return
	var casas2: Array = _casas_livres_encostadas(j2, cid2)
	_ok(casas2.size() >= 3, "a cidade tem tres casas livres encostadas, veio %d" % casas2.size())
	if casas2.size() < 3:
		return
	# Regra de 10/12/2026: sem muralha e sem guarnicao a cidade nao ataca, entao o cenario de
	# escolha de alvo ergue a Muralha antes do turno que dispara o ataque.
	_erguer(j2.cidade_por_id(cid2), "muralha")
	var cheio := int(j2._criar_unidade(1, "guerreiro", casas2[0], 2))
	var baixo_a := int(j2._criar_unidade(1, "guerreiro", casas2[1], 2))
	var baixo_b := int(j2._criar_unidade(1, "guerreiro", casas2[2], 2))
	j2.unidade_por_id(cheio).vida = 90
	j2.unidade_por_id(baixo_a).vida = 40
	j2.unidade_por_id(baixo_b).vida = 40
	var defesa2 := int(j2.defesa_da_cidade(cid2))
	var resultado2: Dictionary = j2.executar({"tipo": "turno"})
	var registro2 := _ataque_da_cidade(resultado2, cid2)
	_ok(not registro2.is_empty(), "a cidade escolhe um alvo entre tres encostados")
	_ok(int(registro2.get("alvo", -1)) == baixo_a,
		"o alvo e o de menor vida e, no empate, o de menor id (%d), veio %d" % [baixo_a, int(registro2.get("alvo", -1))])
	_ok(int(registro2.get("vida", -1)) == 40 - defesa2,
		"o alvo de 40 perde a defesa da cidade (%d), veio %d" % [defesa2, int(registro2.get("vida", -1))])
	_ok(_ataques_da_cidade(resultado2, cid2).size() == 1,
		"a cidade bate num alvo so por turno, veio %d" % _ataques_da_cidade(resultado2, cid2).size())
	# A vida do terceiro não entra nesta prova porque o combate de unidade do turno do rival
	# também mexe nela; o que a cidade escolhe é o que o registro diz, e esse é o alvo de baixo.
	var acertou_o_cheio := false
	for ataque_variante in resultado2.get("ataques_de_cidade", []):
		var ataque: Dictionary = ataque_variante
		if int(ataque.alvo) == cheio:
			acertou_o_cheio = true
	_ok(not acertou_o_cheio, "o encostado de vida alta nao e o alvo do ataque da cidade")

	# Edifício de defesa aumenta o ataque, porque o dano e a mesma defesa que o painel mostra.
	var j3 = _novo()
	var cid3 := _fundar(j3, 0)
	_ok(cid3 > 0, "existe cidade do jogador para o teste de edificio, veio %d" % cid3)
	if cid3 <= 0:
		return
	var cidade3: Dictionary = j3.cidade_por_id(cid3)
	var base3 := int(j3.defesa_da_cidade(cid3))
	_erguer(cidade3, "muralha")
	_erguer(cidade3, "quartel")
	var com3 := int(j3.defesa_da_cidade(cid3))
	_ok(com3 == base3 + 5, "muralha e quartel somam 5 de defesa, veio %d e base %d" % [com3, base3])
	var casas3: Array = _casas_livres_encostadas(j3, cid3)
	_ok(casas3.size() >= 1, "a cidade com edificio tem casa livre encostada, veio %d" % casas3.size())
	if casas3.is_empty():
		return
	var alvo3 := int(j3._criar_unidade(1, "guerreiro", casas3[0], 2))
	var resultado3: Dictionary = j3.executar({"tipo": "turno"})
	var registro3 := _ataque_da_cidade(resultado3, cid3)
	_ok(int(registro3.get("dano", -1)) == com3,
		"com muralha e quartel o dano sobe para %d, veio %d" % [com3, int(registro3.get("dano", -1))])
	_ok(int(registro3.get("alvo", -1)) == alvo3, "o alvo com edificio continua sendo o encostado")

	# Vida zerada: a unidade sai do mapa e o evento fala que a cidade derrubou.
	var j4 = _novo()
	var cid4 := _fundar(j4, 0)
	_ok(cid4 > 0, "existe cidade do jogador para o teste de derrubar, veio %d" % cid4)
	if cid4 <= 0:
		return
	var casas4: Array = _casas_livres_encostadas(j4, cid4)
	_ok(casas4.size() >= 1, "a cidade do teste de derrubar tem casa livre, veio %d" % casas4.size())
	if casas4.is_empty():
		return
	_erguer(j4.cidade_por_id(cid4), "muralha")
	var morto := int(j4._criar_unidade(1, "guerreiro", casas4[0], 2))
	j4.unidade_por_id(morto).vida = 5
	var resultado4: Dictionary = j4.executar({"tipo": "turno"})
	var registro4 := _ataque_da_cidade(resultado4, cid4)
	_ok(not registro4.is_empty() and bool(registro4.get("derrubou", false)),
		"unidade com vida menor que o dano e derrubada")
	_ok(int(registro4.get("vida", -1)) == 0, "a vida do derrubado fica em zero, veio %d" % int(registro4.get("vida", -1)))
	_ok(j4.unidade_por_id(morto).is_empty(), "a unidade zerada sai da lista de unidades")
	var derrubou_no_evento := false
	for evento in j4.eventos:
		if String(evento.get("tipo", "")) == "combate" and String(evento.get("texto", "")).contains("derrubou"):
			derrubou_no_evento = true
	_ok(derrubou_no_evento, "o evento do canal combate conta que a cidade derrubou a unidade")

	# Sem inimigo encostado não há ataque nem registro.
	var j5 = _novo()
	var cid5 := _fundar(j5, 0)
	_ok(cid5 > 0, "existe cidade do jogador para o teste sem alvo, veio %d" % cid5)
	if cid5 <= 0:
		return
	var resultado5: Dictionary = j5.executar({"tipo": "turno"})
	_ok(_ataques_da_cidade(resultado5, cid5).is_empty(), "sem inimigo encostado a cidade nao ataca")
	_ok(int(j5.cidade_por_id(cid5).vida) > 0, "a cidade sem alvo continua de pe")

	# A cidade do rival também ataca, no começo do bloco dele.
	var j6 = _novo()
	var cid_rival := _fundar(j6, 1)
	_ok(cid_rival > 0, "o rival funda cidade para o teste do ataque dele, veio %d" % cid_rival)
	if cid_rival <= 0:
		return
	var casas6: Array = _casas_livres_encostadas(j6, cid_rival)
	_ok(casas6.size() >= 1, "a cidade do rival tem casa livre encostada, veio %d" % casas6.size())
	if casas6.is_empty():
		return
	_erguer(j6.cidade_por_id(cid_rival), "muralha")
	var nosso := int(j6._criar_unidade(0, "guerreiro", casas6[0], 2))
	var defesa6 := int(j6.defesa_da_cidade(cid_rival))
	var resultado6: Dictionary = j6.executar({"tipo": "turno"})
	var registro6 := _ataque_da_cidade(resultado6, cid_rival)
	_ok(not registro6.is_empty(), "a cidade do rival tambem ataca no comeco do bloco dele")
	_ok(int(registro6.get("alvo", -1)) == nosso, "o alvo do rival e a unidade encostada do jogador")
	_ok(int(registro6.get("dano", -1)) == defesa6,
		"o rival bate a defesa da cidade dele (%d), veio %d" % [defesa6, int(registro6.get("dano", -1))])


# ------------------------------------------------------------------ 19: renomear cidade

# O nome é escolha do dono: a ordem "renomear" aceita acento e até 24 caracteres, recusa cidade
# que não existe, cidade de outro jogador, nome vazio ou só de espaços e nome comprido, e o nome
# novo é o que o painel lê e o que o save guarda.
func _conferir_renomear() -> void:
	var j = _novo()
	var cid := _fundar(j, 0)
	_ok(cid > 0, "existe cidade do jogador para o teste de renomear, veio %d" % cid)
	if cid <= 0:
		return
	var limite := int(JOGO.LIMITE_NOME_DE_CIDADE)
	_ok(limite == 24, "o limite de nome de cidade e 24, veio %d" % limite)
	var bom := "Mênfis do Nilo Acima"
	_ok(bom.length() <= limite, "o nome de prova cabe no limite, tem %d" % bom.length())

	var resultado: Dictionary = j.executar({"tipo": "renomear", "cidade": cid, "nome": bom})
	_ok(bool(resultado.ok), "renomear cidade do jogador e aceito: " + String(resultado.motivo))
	_ok(String(j.cidade_por_id(cid).nome) == bom, "o nome gravado e o nome pedido, com acento")
	_ok(String(j.cidade_detalhe(cid).get("nome", "")) == bom, "o painel da cidade le o nome novo")
	_ok(resultado.eventos.has("cidade"), "o renomear avisa no canal cidade")

	# Nome vazio ou só de espaços é recusado e não muda o que estava gravado.
	var vazio: Dictionary = j.executar({"tipo": "renomear", "cidade": cid, "nome": "   "})
	_ok(not bool(vazio.ok) and String(vazio.motivo) == "nome vazio",
		"nome so de espacos e recusado como vazio, veio \"%s\"" % String(vazio.motivo))
	_ok(String(j.cidade_por_id(cid).nome) == bom, "a recusa de nome vazio nao muda o nome")

	# Um caractere a mais que o limite é recusado; exatamente no limite é aceito.
	var comprido := "A".repeat(limite + 1)
	var longo: Dictionary = j.executar({"tipo": "renomear", "cidade": cid, "nome": comprido})
	_ok(not bool(longo.ok) and String(longo.motivo) == "nome longo demais",
		"nome com %d caracteres e recusado como longo, veio \"%s\"" % [comprido.length(), String(longo.motivo)])
	_ok(String(j.cidade_por_id(cid).nome) == bom, "a recusa de nome longo nao muda o nome")
	var no_limite := "B".repeat(limite)
	var aceito_no_limite: Dictionary = j.executar({"tipo": "renomear", "cidade": cid, "nome": no_limite})
	_ok(bool(aceito_no_limite.ok) and String(j.cidade_por_id(cid).nome) == no_limite,
		"nome com exatamente %d caracteres e aceito" % limite)

	# Cidade que não existe e cidade de outro jogador, cada uma com o motivo dela.
	var inexistente: Dictionary = j.executar({"tipo": "renomear", "cidade": 99999, "nome": "Vila Nada"})
	_ok(not bool(inexistente.ok) and String(inexistente.motivo) == "cidade inexistente",
		"cidade inexistente e recusada, veio \"%s\"" % String(inexistente.motivo))
	var cid_rival := _fundar(j, 1)
	_ok(cid_rival > 0, "o rival funda cidade para o teste de dono, veio %d" % cid_rival)
	if cid_rival > 0:
		var alheia: Dictionary = j.executar({"tipo": "renomear", "cidade": cid_rival, "nome": "Vila Alheia"})
		_ok(not bool(alheia.ok) and String(alheia.motivo) == "cidade de outro jogador",
			"cidade de outro jogador e recusada, veio \"%s\"" % String(alheia.motivo))
		_ok(String(j.cidade_por_id(cid_rival).nome) != "Vila Alheia", "a cidade do rival nao foi renomeada")

	# O nome sobrevive ao save: é o campo que o retrato leva e o que o carregar devolve.
	j.executar({"tipo": "renomear", "cidade": cid, "nome": "Ácido Nilo Azul"})
	var nome_final := String(j.cidade_por_id(cid).nome)
	_ok(nome_final == "Ácido Nilo Azul", "o segundo renomear tambem grava, veio %s" % nome_final)
	var retrato: Dictionary = j.retrato_para_arquivo()
	var guardado := ""
	for cidade_bruta in retrato.get("cidades", []):
		var cidade_do_retrato: Dictionary = cidade_bruta
		if int(cidade_do_retrato.get("id", -1)) == cid:
			guardado = String(cidade_do_retrato.get("nome", ""))
	_ok(guardado == nome_final, "o retrato guarda o nome novo, veio %s" % guardado)
	var carregado = JOGO.new()
	_ok(bool(carregado.carregar_retrato(retrato)), "o retrato da cidade renomeada carrega")
	_ok(String(carregado.cidade_por_id(cid).get("nome", "")) == nome_final,
		"o nome da cidade sobrevive ao save, veio %s" % String(carregado.cidade_por_id(cid).get("nome", "")))
	_ok(String(carregado.cidade_detalhe(cid).get("nome", "")) == nome_final,
		"depois de carregar, o painel continua lendo o nome novo")


# Segunda cidade do mesmo dono, fundada por um colono criado para a prova: as regras do nome valem
# por dono, então a prova do nome repetido precisa de duas cidades do jogador.
func _fundar_extra(j, dono: int) -> int:
	var peca := {"tipo": "colono", "dono": dono}
	for linha in range(int(j.mapa.altura)):
		for coluna in range(int(j.mapa.largura)):
			var p := Vector2i(coluna, linha)
			if not j.cidade_no_tile(p).is_empty() or not j.unidade_no_tile(p).is_empty():
				continue
			if not j.passavel_pela_unidade(peca, p):
				continue
			var colono: int = j._criar_unidade(dono, "colono", p, 3)
			var r: Dictionary = j.executar({"tipo": "fundar", "unidade": colono, "jogador": dono})
			if bool(r.ok):
				return int(j.cidade_no_tile(p).get("id", -1))
	return -1


# O nome da cidade é único por dono e só aceita letra, número, espaço, hífen e apóstrofo, com espaço
# repetido e de ponta normalizado. Antes da fase 18 o renomear aceitava nome repetido e emoji, e o
# painel mostrava duas cidades iguais ou um nome que não cabia na linha.
func _conferir_nome_de_cidade_unico() -> void:
	var j = _novo()
	var primeira := _fundar(j, 0)
	_ok(primeira > 0, "existe cidade do jogador para a prova do nome único, veio %d" % primeira)
	if primeira <= 0:
		return
	var segunda := _fundar_extra(j, 0)
	_ok(segunda > 0 and segunda != primeira, "existe segunda cidade do mesmo dono, veio %d" % segunda)
	if segunda <= 0 or segunda == primeira:
		return
	var nome_da_primeira := String(j.cidade_por_id(primeira).nome)
	var nome_da_segunda := String(j.cidade_por_id(segunda).nome)
	var repetido: Dictionary = j.executar({"tipo": "renomear", "cidade": primeira, "nome": nome_da_segunda})
	_ok(not bool(repetido.ok) and String(repetido.motivo) == "já existe cidade com esse nome",
		"nome igual ao de outra cidade do jogador é recusado, veio \"%s\"" % String(repetido.motivo))
	_ok(String(j.cidade_por_id(primeira).nome) == nome_da_primeira, "a recusa do nome repetido não muda o nome")
	# Maiúscula diferente é o mesmo nome: o painel não tem duas cidades iguais.
	var repetido_em_caixa: Dictionary = j.executar({
		"tipo": "renomear", "cidade": primeira, "nome": nome_da_segunda.to_upper()})
	_ok(not bool(repetido_em_caixa.ok) and String(repetido_em_caixa.motivo) == "já existe cidade com esse nome",
		"nome repetido com maiúscula diferente é recusado, veio \"%s\"" % String(repetido_em_caixa.motivo))
	# Emoji não é letra, número, espaço, hífen nem apóstrofo, e a recusa diz qual regra falhou.
	var com_emoji: Dictionary = j.executar({"tipo": "renomear", "cidade": primeira, "nome": "Roma assim 🔥"})
	_ok(not bool(com_emoji.ok) and String(com_emoji.motivo) == "o nome só aceita letra, número, espaço, hífen e apóstrofo",
		"caractere fora da lista é recusado com a regra certa, veio \"%s\"" % String(com_emoji.motivo))
	_ok(String(j.cidade_por_id(primeira).nome) == nome_da_primeira, "a recusa do caractere não muda o nome")
	# Hífen e apóstrofo são permitidos, e espaço repetido ou de ponta é normalizado antes de gravar.
	var espaçado := "  São  João-d'Ávila   do   Sul "
	var normalizado: Dictionary = j.executar({"tipo": "renomear", "cidade": primeira, "nome": espaçado})
	var esperado := "São João-d'Ávila do Sul"
	_ok(bool(normalizado.ok), "hífen e apóstrofo são aceitos no nome, veio \"%s\"" % String(normalizado.motivo))
	_ok(String(j.cidade_por_id(primeira).nome) == esperado,
		"o nome é normalizado no espaço repetido e na ponta, veio \"%s\"" % String(j.cidade_por_id(primeira).nome))
	# A própria cidade pode ser renomeada para o nome que ela já tem: "outra cidade" é outra, não ela.
	var proprio: Dictionary = j.executar({"tipo": "renomear", "cidade": primeira, "nome": esperado})
	_ok(bool(proprio.ok), "renomear a cidade com o próprio nome é aceito, veio \"%s\"" % String(proprio.motivo))


# Fundar é ordem do colono: guerreiro e trabalhador não fundam cidade, e a recusa não mexe no mapa.
# A regra já existia no modelo; a prova passa a medir o texto e o efeito.
func _conferir_fundar_so_colono() -> void:
	var j = _novo()
	var cidades_antes: int = j.cidades.size()
	for bruto in j.unidades:
		var unidade: Dictionary = bruto
		if int(unidade.dono) != 0 or String(unidade.tipo) == "colono":
			continue
		var r: Dictionary = j.executar({"tipo": "fundar", "unidade": int(unidade.id)})
		_ok(not bool(r.ok) and String(r.motivo) == "só o colono funda cidade",
			"%s não funda cidade, veio \"%s\"" % [String(unidade.tipo), String(r.motivo)])
		_ok(j.cidades.size() == cidades_antes, "a recusa de %s não cria cidade" % String(unidade.tipo))
	var colono := -1
	for u in j.unidades:
		if int(u.dono) == 0 and String(u.tipo) == "colono":
			colono = int(u.id)
			break
	_ok(colono > 0, "existe colono do jogador para fundar, veio %d" % colono)
	if colono > 0:
		var fundou: Dictionary = j.executar({"tipo": "fundar", "unidade": colono})
		_ok(bool(fundou.ok) and j.cidades.size() == cidades_antes + 1,
			"o colono funda cidade e a lista cresce, veio \"%s\"" % String(fundou.motivo))


# Cada povo batiza as cidades com nomes da própria história, e a lista do arquivo é a fonte.
# Antes havia uma lista única de doze cidades da Antiguidade, e o Brasil fundava Roma. A prova lê
# o arquivo, funda cidades de dois povos diferentes e confere a ordem, a capital no primeiro nome
# e o que acontece quando a lista acaba.
func _conferir_nomes_por_povo() -> void:
	var bruto := FileAccess.get_file_as_string(JOGO.ARQUIVO_POVOS)
	_ok(bruto != "", "o arquivo de povos abre para a prova dos nomes de cidade")
	if bruto == "":
		return
	var lido: Variant = JSON.parse_string(bruto)
	_ok(typeof(lido) == TYPE_ARRAY, "o arquivo de povos é uma lista")
	if typeof(lido) != TYPE_ARRAY:
		return
	var lista_dos_povos: Array = lido
	_ok(lista_dos_povos.size() == 8, "o arquivo de povos traz as oito nações, veio %d" % lista_dos_povos.size())
	var nomes_por_povo := {}
	for bruto_povo in lista_dos_povos:
		var povo: Dictionary = bruto_povo
		var id := String(povo.get("id", ""))
		var cidades: Variant = povo.get("cidades", null)
		_ok(typeof(cidades) == TYPE_ARRAY, "o povo %s tem lista de cidades" % id)
		if typeof(cidades) != TYPE_ARRAY:
			continue
		var nomes: Array = cidades
		_ok(nomes.size() >= 8, "o povo %s tem pelo menos oito nomes de cidade, veio %d" % [id, nomes.size()])
		var vistos := {}
		for bruto_nome in nomes:
			var nome := String(bruto_nome).strip_edges()
			_ok(nome != "", "o povo %s não tem nome de cidade vazio" % id)
			_ok(not vistos.has(nome.to_lower()), "o povo %s não repete o nome %s" % [id, nome])
			vistos[nome.to_lower()] = true
		nomes_por_povo[id] = vistos
	# Nome de cidade de um povo não aparece no de outro: é o que impede o Brasil de fundar Roma
	# mesmo quando todas as cidades dele já foram fundadas.
	for id_a in nomes_por_povo:
		for id_b in nomes_por_povo:
			if String(id_a) == String(id_b):
				continue
			var comuns := []
			for nome in nomes_por_povo[id_a]:
				if nomes_por_povo[id_b].has(nome):
					comuns.append(nome)
			_ok(comuns.is_empty(), "os povos %s e %s não dividem nome de cidade, veio %s" % [
				String(id_a), String(id_b), str(comuns)])

	# A partida de verdade: Brasil contra Roma e Egito, fundando na ordem em que nascem.
	var j = JOGO.new()
	var ok: bool = j.iniciar(SEMENTE, 34, 24, {"povo_jogador": "brasil", "oponentes": ["roma", "egito"]})
	_ok(ok, "iniciar uma partida de Brasil contra Roma e Egito")
	if not ok:
		return
	var capital := _fundar(j, 0)
	_ok(capital > 0, "o Brasil funda a primeira cidade, veio %d" % capital)
	if capital <= 0:
		return
	_ok(String(j.cidade_por_id(capital).nome) == "Rio de Janeiro",
		"a primeira cidade do Brasil é Rio de Janeiro, veio \"%s\"" % String(j.cidade_por_id(capital).nome))
	var segunda := _fundar_extra(j, 0)
	_ok(String(j.cidade_por_id(segunda).nome) == "São Paulo",
		"a segunda cidade do Brasil é São Paulo, veio \"%s\"" % String(j.cidade_por_id(segunda).nome))
	var romana := _fundar(j, 1)
	_ok(String(j.cidade_por_id(romana).nome) == "Roma",
		"a primeira cidade de Roma é Roma, veio \"%s\"" % String(j.cidade_por_id(romana).nome))
	var egipcia := _fundar(j, 2)
	_ok(String(j.cidade_por_id(egipcia).nome) == "Mênfis",
		"a primeira cidade do Egito é Mênfis, veio \"%s\"" % String(j.cidade_por_id(egipcia).nome))
	var nomes_romanos: Dictionary = nomes_por_povo.get("roma", {})
	var do_brasil := []
	for c in j.cidades:
		if int(c.dono) != 0:
			continue
		do_brasil.append(String(c.nome))
		_ok(not nomes_romanos.has(String(c.nome).to_lower()),
			"a cidade %s do Brasil não tem nome romano" % String(c.nome))
	_ok(not do_brasil.has("Roma"), "o Brasil não funda Roma, as cidades dele são %s" % str(do_brasil))
	_ok(j.nomes_do_povo("egito").size() >= 8, "o Egito responde a lista dele pelo catálogo de povos")

	# Lista esgotada: nome neutro, nunca emprestado de outra cultura.
	j.povos["brasil"]["cidades"] = ["Rio de Janeiro", "São Paulo"]
	var sem_lista: String = j._proximo_nome(0)
	_ok(sem_lista.begins_with("Cidade "), "com a lista do povo esgotada o nome é neutro, veio \"%s\"" % sem_lista)
	_ok(not nomes_romanos.has(sem_lista.to_lower()), "o nome neutro não é romano, veio \"%s\"" % sem_lista)
	# Dado antigo, sem lista nenhuma: cai na reserva de sempre em vez de ficar sem nome.
	j.povos["antigo"] = {"nome": "Antigo"}
	_ok(j.nomes_do_povo("antigo") == JOGO.NOMES, "povo sem lista no arquivo usa a reserva antiga")
