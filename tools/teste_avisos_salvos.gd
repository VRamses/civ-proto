extends SceneTree
# Prova das marcas de aviso no save: teto de unidades da cidade e missao de recurso da
# cidade-estado nao repetem o aviso quando a partida e carregada.
# Roda sem tela: Godot --headless --path . --script tools/teste_avisos_salvos.gd --quit
#
# Cobre: o formato v7 grava e le "motivo_travada" e "conectados"; um save v6 sem essas marcas
# carrega, infere o motivo do teto e usa o conjunto conectado de agora como base da missao,
# sem inventar aviso nem pagar influencia; e o jogo continua depois de carregar.

const JOGO := preload("res://scripts/sim/jogo.gd")
const SALVAR := preload("res://scripts/sim/salvar.gd")
const SEMENTE := 20261201
# Total esperado de provas: o numero e contrato, nao acidente da maquina.
const TOTAL_ESPERADO := 64
const DONO := 0
const PASTA := "user://teste_avisos_salvos"
const ARQ_TETO := PASTA + "/teto.json"
const ARQ_MISSAO := PASTA + "/missao.json"
const ARQ_ANTIGO := PASTA + "/antigo.json"

var falhas := 0
var provas := 0


func _initialize() -> void:
	print("== teste dos avisos salvos ==")
	_limpar()
	_conferir_formato()
	_conferir_teto()
	_conferir_missao()
	_conferir_save_antigo()
	_limpar()
	print("")
	if _relatorio():
		quit(0)
	else:
		quit(1)


func _limpar() -> void:
	for caminho in [ARQ_TETO, ARQ_MISSAO, ARQ_ANTIGO]:
		for alvo in [caminho, SALVAR.caminho_anterior(caminho)]:
			if FileAccess.file_exists(alvo):
				DirAccess.remove_absolute(alvo)


func _novo():
	var j = JOGO.new()
	var ok: bool = j.iniciar(SEMENTE, 34, 24)
	if not ok:
		print("FALHA: nao consegui iniciar a simulacao")
		quit(1)
	_ok(ok, "iniciar com a semente %d" % SEMENTE)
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


func _ok(condicao: bool, texto: String, motivo: String = "") -> void:
	provas += 1
	if condicao:
		print("ok    " + texto)
	else:
		falhas += 1
		if motivo.is_empty():
			print("FALHOU " + texto)
		else:
			print("FALHOU " + texto + " [" + motivo + "]")


func _relatorio() -> bool:
	var contagem_ok := provas == TOTAL_ESPERADO
	if not contagem_ok:
		print("FALHOU: a suite rodou %d provas, esperava %d; alguma prova saiu do fluxo" % [provas, TOTAL_ESPERADO])
	if falhas > 0:
		print("FALHOU: %d de %d provas" % [falhas, provas])
	print("provas: %d | falhas: %d" % [provas, falhas])
	if not contagem_ok or falhas > 0:
		return false
	print("TESTE DOS AVISOS SALVOS OK: %d provas" % provas)
	return true


func _conferir_formato() -> void:
	var j = _novo()
	var cid := _fundar(j, DONO)
	_ok(cid > 0, "existe cidade do jogador para a prova do formato")
	if cid <= 0:
		return
	# O retrato em memoria ainda traz PackedStringArray em "melhorias"; a conferencia roda no
	# estado que veio do arquivo, onde JSON ja virou Array. Passa pelo mesmo texto do save.
	var estado: Dictionary = JSON.parse_string(JSON.stringify(j.retrato_para_arquivo()))
	_ok(SALVAR.versao() == 7, "o formato atual e o 7, veio %d" % SALVAR.versao())
	var envelope: Dictionary = SALVAR.montar(estado)
	_ok(int(envelope.get("versao", 0)) == 7,
		"o envelope montado leva a versao 7, veio %d" % int(envelope.get("versao", 0)))
	var cidade: Dictionary = _cidade_do_estado(estado, cid)
	cidade["travada"] = true
	cidade["motivo_travada"] = "teto"
	estado["ce_missoes"] = {
		"1": {"tipo": "recurso", "progresso": 0, "concluida": false, "conectados": {"trigo": true}},
	}
	var valido: Dictionary = SALVAR.conferir(estado)
	_ok(bool(valido.get("ok", false)),
		"a conferencia aceita motivo_travada teto e conectados da v7", String(valido.get("motivo", "")))
	var motivo_invalido: Dictionary = estado.duplicate(true)
	var cidade_invalida: Dictionary = _cidade_do_estado(motivo_invalido, cid)
	cidade_invalida["motivo_travada"] = "buraco"
	var r_motivo: Dictionary = SALVAR.conferir(motivo_invalido)
	_ok(not bool(r_motivo.get("ok", true))
			and String(r_motivo.get("motivo", "")).contains("motivo_travada"),
		"a conferencia recusa motivo_travada fora de teto e espaco", String(r_motivo.get("motivo", "")))
	var conectados_invalido: Dictionary = estado.duplicate(true)
	var missoes_invalidas: Dictionary = conectados_invalido.get("ce_missoes", {})
	var missao_invalida: Dictionary = missoes_invalidas.get("1", {})
	missao_invalida["conectados"] = ["trigo"]
	var r_conectados: Dictionary = SALVAR.conferir(conectados_invalido)
	_ok(not bool(r_conectados.get("ok", true))
			and String(r_conectados.get("motivo", "")).contains("conectados"),
		"a conferencia recusa conectados que nao e objeto de recurso para booleano",
		String(r_conectados.get("motivo", "")))


func _conferir_teto() -> void:
	var j = _novo()
	var cid := _fundar(j, DONO)
	_ok(cid > 0, "existe cidade do jogador para a prova do teto")
	if cid <= 0:
		return
	var preparo: Dictionary = _preparar_cidade_no_teto(j, cid)
	_ok(bool(preparo.get("ok", false)),
		"a cidade do jogador chega ao teto de 4 com unidades no tabuleiro")
	if not bool(preparo.get("ok", false)):
		return
	var nome := String(j.cidade_por_id(cid).get("nome", ""))
	var avisos_antes := _contar_avisos(j.eventos, "Teto de unidades em %s:" % nome)
	_ok(j.unidades_do_dono(DONO) == 4,
		"o teto de fabrica segura a quinta unidade, veio %d no tabuleiro" % j.unidades_do_dono(DONO))
	var cidade: Dictionary = j.cidade_por_id(cid)
	_ok(bool(cidade.get("travada", false)) and String(cidade.get("motivo_travada", "")) == "teto",
		"a cidade fica travada com motivo teto antes de salvar")
	_ok(avisos_antes == 1, "o aviso do teto sai uma vez so antes de salvar, saiu %d" % avisos_antes)
	var estado: Dictionary = j.retrato_para_arquivo()
	var cidade_salva: Dictionary = _cidade_do_estado(estado, cid)
	_ok(String(cidade_salva.get("motivo_travada", "")) == "teto",
		"o retrato da v7 leva o motivo_travada da cidade")
	var gravado: Dictionary = SALVAR.gravar(ARQ_TETO, SALVAR.montar(estado))
	_ok(bool(gravado.get("ok", false)), "o save do teto grava", String(gravado.get("motivo", "")))
	var lido: Dictionary = SALVAR.ler(ARQ_TETO)
	_ok(bool(lido.get("ok", false)), "o save do teto le de volta", String(lido.get("motivo", "")))
	if not bool(lido.get("ok", false)):
		return
	var conferido: Dictionary = SALVAR.conferir(lido.get("estado", {}), int(lido.get("versao_origem", SALVAR.versao())))
	_ok(bool(conferido.get("ok", false)), "o save do teto passa na conferencia", String(conferido.get("motivo", "")))
	var carga = JOGO.new()
	_ok(carga.carregar_retrato(lido.get("estado", {})), "a cidade travada volta num Jogo novo")
	if carga.cidade_por_id(cid).is_empty():
		return
	var cidade_carga: Dictionary = carga.cidade_por_id(cid)
	_ok(bool(cidade_carga.get("travada", false)) and String(cidade_carga.get("motivo_travada", "")) == "teto",
		"a cidade carregada continua travada com motivo teto")
	_ok(String(carga.cidade_detalhe(cid).get("motivo_travada", "")).begins_with("Teto de unidades"),
		"o painel carregado continua mostrando o teto")
	var avisos_carregados := _contar_avisos(carga.eventos, "Teto de unidades em %s:" % nome)
	_ok(avisos_carregados == avisos_antes,
		"o aviso antigo do teto veio no arquivo (antes %d, carregado %d)" % [avisos_antes, avisos_carregados])
	carga.avancar_turno()
	var avisos_depois := _contar_avisos(carga.eventos, "Teto de unidades em %s:" % nome)
	_ok(avisos_depois == avisos_carregados,
		"o primeiro turno depois de carregar nao repete o aviso do teto (antes %d, depois %d)" % [
			avisos_carregados, avisos_depois])
	_ok(carga.unidades_do_dono(DONO) == 4,
		"no teto a unidade segurada continua sem nascer depois de carregar")
	_ok(bool(carga.cidade_por_id(cid).get("travada", false)),
		"a cidade carregada segue travada no teto")
	carga.teto_por_cidade = 0
	carga.avancar_turno()
	_ok(carga.unidades_do_dono(DONO) == 5,
		"sem teto a unidade segurada nasce depois de carregar, veio %d" % carga.unidades_do_dono(DONO))
	_ok(not bool(carga.cidade_por_id(cid).get("travada", true)),
		"e a cidade carregada destrava")


func _conferir_missao() -> void:
	var j = _novo()
	var cid := _fundar(j, DONO)
	_ok(cid > 0, "existe cidade do jogador para a prova da missao")
	if cid <= 0:
		return
	var missao: Dictionary = _preparar_missao_de_recurso(j, cid)
	_ok(not missao.is_empty(), "a cidade-estado de recurso nasce com missao e recurso conectado")
	if missao.is_empty():
		return
	var ce_id := int(missao.get("ce_id", -1))
	var nome_ce := String(missao.get("nome", ""))
	var base: Dictionary = missao.get("base", {})
	_ok(not base.is_empty(), "a missao de recurso nasce com o conjunto conectado da revelacao")
	j.avancar_turno()
	_ok(not bool(j.ce_missoes.get(ce_id, {}).get("concluida", true)),
		"a missao com recurso ja conectado nao conclui no turno antes de salvar")
	_ok(_avisos_de_missao(j.eventos, nome_ce) == 0,
		"e nenhum aviso de missao cumprida sai antes de salvar")
	var estado: Dictionary = j.retrato_para_arquivo()
	var missao_salva: Dictionary = _missao_do_estado(estado, ce_id)
	_ok(_mesmas_chaves(missao_salva.get("conectados", {}), base),
		"o retrato da v7 leva o conjunto conectado da missao")
	var gravado: Dictionary = SALVAR.gravar(ARQ_MISSAO, SALVAR.montar(estado))
	_ok(bool(gravado.get("ok", false)), "o save da missao grava", String(gravado.get("motivo", "")))
	var lido: Dictionary = SALVAR.ler(ARQ_MISSAO)
	_ok(bool(lido.get("ok", false)), "o save da missao le de volta", String(lido.get("motivo", "")))
	if not bool(lido.get("ok", false)):
		return
	var conferido: Dictionary = SALVAR.conferir(lido.get("estado", {}), int(lido.get("versao_origem", SALVAR.versao())))
	_ok(bool(conferido.get("ok", false)), "o save da missao passa na conferencia", String(conferido.get("motivo", "")))
	var carga = JOGO.new()
	_ok(carga.carregar_retrato(lido.get("estado", {})), "a missao de recurso volta num Jogo novo")
	if carga.cidade_por_id(cid).is_empty():
		return
	var missao_carga: Dictionary = carga.ce_missoes.get(ce_id, {})
	_ok(String(missao_carga.get("tipo", "")) == "recurso"
			and _mesmas_chaves(missao_carga.get("conectados", {}), base)
			and not bool(missao_carga.get("concluida", true)),
		"a missao carregada guarda o mesmo conjunto conectado e segue em aberto")
	var infl_antes := carga._influencia_da_ce(DONO, ce_id)
	var avisos_antes := _avisos_de_missao(carga.eventos, nome_ce)
	carga.avancar_turno()
	_ok(_avisos_de_missao(carga.eventos, nome_ce) == avisos_antes,
		"o primeiro turno depois de carregar nao repete o aviso da missao")
	_ok(not bool(carga.ce_missoes.get(ce_id, {}).get("concluida", true)),
		"e a missao carregada nao conclui sozinha no primeiro turno")
	_ok(carga._influencia_da_ce(DONO, ce_id) <= infl_antes,
		"e a carga nao paga os +8 de influencia sem recurso novo (antes %.1f, depois %.1f)" % [
			infl_antes, carga._influencia_da_ce(DONO, ce_id)])
	var casa_nova := _conectar_recurso(carga, carga.cidade_por_id(cid), base)
	_ok(casa_nova != Vector2i(-1, -1), "existe recurso novo para conectar depois de carregar")
	if casa_nova == Vector2i(-1, -1):
		return
	var infl_antes_do_recurso := carga._influencia_da_ce(DONO, ce_id)
	carga.avancar_turno()
	_ok(bool(carga.ce_missoes.get(ce_id, {}).get("concluida", false)),
		"com o recurso novo a missao conclui no turno")
	_ok(_avisos_de_missao(carga.eventos, nome_ce) == 1,
		"e o aviso de missao cumprida sai uma vez so no total, saiu %d" % _avisos_de_missao(carga.eventos, nome_ce))
	_ok(carga._influencia_da_ce(DONO, ce_id) > infl_antes_do_recurso,
		"e a conclusao paga os +8 de influencia (antes %.1f, depois %.1f)" % [
			infl_antes_do_recurso, carga._influencia_da_ce(DONO, ce_id)])


func _conferir_save_antigo() -> void:
	var j = _novo()
	var cid := _fundar(j, DONO)
	_ok(cid > 0, "existe cidade do jogador para a prova do save antigo")
	if cid <= 0:
		return
	var preparo: Dictionary = _preparar_cidade_no_teto(j, cid)
	_ok(bool(preparo.get("ok", false)),
		"a cidade do jogador chega ao teto antes de gravar o arquivo antigo")
	if not bool(preparo.get("ok", false)):
		return
	var missao: Dictionary = _preparar_missao_de_recurso(j, cid)
	_ok(not missao.is_empty(), "a cidade-estado de recurso tem missao aberta antes de gravar o arquivo antigo")
	if missao.is_empty():
		return
	var ce_id := int(missao.get("ce_id", -1))
	var nome_ce := String(missao.get("nome", ""))
	var nome := String(j.cidade_por_id(cid).get("nome", ""))
	var estado: Dictionary = j.retrato_para_arquivo()
	var cidade_salva: Dictionary = _cidade_do_estado(estado, cid)
	_ok(String(cidade_salva.get("motivo_travada", "")) == "teto",
		"o retrato atual leva motivo_travada, que sera apagado para imitar o arquivo antigo")
	var missao_salva: Dictionary = _missao_do_estado(estado, ce_id)
	_ok(not Dictionary(missao_salva.get("conectados", {})).is_empty(),
		"o retrato atual leva conectados, que sera apagado para imitar o arquivo antigo")
	for cidade_bruta in estado.get("cidades", []):
		if typeof(cidade_bruta) == TYPE_DICTIONARY:
			cidade_bruta.erase("motivo_travada")
	var missoes: Dictionary = estado.get("ce_missoes", {})
	for chave in missoes.keys():
		if typeof(missoes[chave]) == TYPE_DICTIONARY:
			missoes[chave].erase("conectados")
	var envelope: Dictionary = SALVAR.montar(estado)
	envelope["versao"] = 6
	var gravado: Dictionary = SALVAR.gravar(ARQ_ANTIGO, envelope)
	_ok(bool(gravado.get("ok", false)), "o arquivo v6 sem as marcas grava", String(gravado.get("motivo", "")))
	var lido: Dictionary = SALVAR.ler(ARQ_ANTIGO)
	_ok(bool(lido.get("ok", false)) and int(lido.get("versao_origem", 0)) == 6,
		"o arquivo v6 sem as marcas le de volta como versao 6", String(lido.get("motivo", "")))
	if not bool(lido.get("ok", false)):
		return
	var conferido: Dictionary = SALVAR.conferir(lido.get("estado", {}), int(lido.get("versao_origem", SALVAR.versao())))
	_ok(bool(conferido.get("ok", false)), "o arquivo antigo sem as marcas passa na conferencia",
		String(conferido.get("motivo", "")))
	var carga = JOGO.new()
	_ok(carga.carregar_retrato(lido.get("estado", {})), "o arquivo antigo sem as marcas carrega num Jogo novo")
	if carga.cidade_por_id(cid).is_empty():
		return
	var cidade_carga: Dictionary = carga.cidade_por_id(cid)
	_ok(bool(cidade_carga.get("travada", false)) and String(cidade_carga.get("motivo_travada", "")) == "teto",
		"o carregamento infere motivo_travada teto pela cidade e pelas unidades do arquivo")
	var missao_carga: Dictionary = carga.ce_missoes.get(ce_id, {})
	var conectados_carga: Dictionary = missao_carga.get("conectados", {})
	_ok(not conectados_carga.is_empty()
			and _mesmas_chaves(conectados_carga, carga._recursos_conectados(DONO)),
		"o carregamento da missao antiga usa o conjunto conectado de agora como base")
	var infl_antes := carga._influencia_da_ce(DONO, ce_id)
	var avisos_teto_antes := _contar_avisos(carga.eventos, "Teto de unidades em %s:" % nome)
	var avisos_missao_antes := _avisos_de_missao(carga.eventos, nome_ce)
	carga.avancar_turno()
	_ok(_contar_avisos(carga.eventos, "Teto de unidades em %s:" % nome) == avisos_teto_antes,
		"o arquivo antigo nao repete o aviso do teto no primeiro turno carregado")
	_ok(_avisos_de_missao(carga.eventos, nome_ce) == avisos_missao_antes,
		"o arquivo antigo nao repete o aviso da missao no primeiro turno carregado")
	_ok(not bool(carga.ce_missoes.get(ce_id, {}).get("concluida", true)),
		"e a missao antiga nao conclui sozinha no primeiro turno carregado")
	_ok(carga._influencia_da_ce(DONO, ce_id) <= infl_antes,
		"e o arquivo antigo nao paga os +8 de influencia sem recurso novo")
	_ok(carga.unidades_do_dono(DONO) == 4 and bool(carga.cidade_por_id(cid).get("travada", false)),
		"a cidade antiga continua travada no teto depois do primeiro turno carregado")
	var turno_antes := int(carga.turno)
	carga.avancar_turno()
	_ok(int(carga.turno) == turno_antes + 1,
		"o arquivo antigo continua jogando: o turno avanca de %d para %d" % [turno_antes, int(carga.turno)])
	carga.teto_por_cidade = 0
	carga.avancar_turno()
	_ok(carga.unidades_do_dono(DONO) == 5,
		"e a producao presa no teto sai depois de liberar o teto, veio %d" % carga.unidades_do_dono(DONO))


# ---------------------------------------------------------------- apoios


func _contar_avisos(eventos: Array, trecho: String) -> int:
	var total := 0
	for evento in eventos:
		if typeof(evento) == TYPE_DICTIONARY and String(evento.get("texto", "")).contains(trecho):
			total += 1
	return total


func _avisos_de_missao(eventos: Array, nome_ce: String) -> int:
	# A frase do aviso e "Missao de <nome> cumprida: +8 de influencia." com acentos no texto real;
	# o tipo e o nome bastam para achar so a conclusao da cidade-estado da prova.
	var total := 0
	for evento in eventos:
		if typeof(evento) != TYPE_DICTIONARY:
			continue
		if String(evento.get("tipo", "")) != "cidade_estado":
			continue
		var texto := String(evento.get("texto", ""))
		if texto.contains(nome_ce) and texto.contains("cumprida"):
			total += 1
	return total


func _chaves(dicionario: Dictionary) -> Array:
	var chaves := []
	for chave in dicionario.keys():
		chaves.append(String(chave))
	chaves.sort()
	return chaves


func _mesmas_chaves(a: Variant, b: Variant) -> bool:
	if typeof(a) != TYPE_DICTIONARY or typeof(b) != TYPE_DICTIONARY:
		return false
	return _chaves(a) == _chaves(b)


func _cidade_do_estado(estado: Dictionary, cid: int) -> Dictionary:
	for cidade_bruta in estado.get("cidades", []):
		if typeof(cidade_bruta) == TYPE_DICTIONARY and int(cidade_bruta.get("id", -1)) == cid:
			return cidade_bruta
	return {}


func _missao_do_estado(estado: Dictionary, ce_id: int) -> Dictionary:
	var missoes: Dictionary = estado.get("ce_missoes", {})
	for chave in missoes.keys():
		if int(str(chave)) == ce_id and typeof(missoes[chave]) == TYPE_DICTIONARY:
			return missoes[chave]
	return {}


func _unidade_disponivel(j, cid: int, preferida: String) -> Dictionary:
	# A opcao tem de estar desbloqueada: povo com unidade exclusiva tira a base da lista, entao
	# a prova nao pode depender de "colono" ou "guerreiro" existirem para todo povo.
	var primeira := {}
	for opcao in j.opcoes_da_cidade(cid):
		if String(opcao.get("tipo", "")) != "unidade" or String(opcao.get("bloqueio", "")) != "":
			continue
		if preferida != "" and String(opcao.get("id", "")) == preferida:
			return opcao
		if primeira.is_empty():
			primeira = opcao
	if preferida == "":
		return primeira
	return {}


func _unidade_para_encher(j, cid: int) -> Dictionary:
	for preferida in ["colono", "trabalhador"]:
		var opcao: Dictionary = _unidade_disponivel(j, cid, preferida)
		if not opcao.is_empty():
			return opcao
	return _unidade_disponivel(j, cid, "")


func _preparar_cidade_no_teto(j, cid: int) -> Dictionary:
	# Enche a cidade ate o teto de fabrica (4) com o teto desligado, depois liga o teto e enfileira
	# uma unidade que nao cabe. O progresso para no custo e a cidade trava com motivo "teto".
	var unidade_para_encher: Dictionary = _unidade_para_encher(j, cid)
	var unidade_para_segurar: Dictionary = _unidade_disponivel(j, cid, "guerreiro")
	if unidade_para_segurar.is_empty():
		unidade_para_segurar = _unidade_disponivel(j, cid, "")
	if unidade_para_encher.is_empty() or unidade_para_segurar.is_empty():
		return {"ok": false}
	var id_para_encher := String(unidade_para_encher.get("id", ""))
	var custo_para_encher := int(unidade_para_encher.get("custo", 0))
	var id_para_segurar := String(unidade_para_segurar.get("id", ""))
	var custo_para_segurar := int(unidade_para_segurar.get("custo", 0))
	j.teto_por_cidade = 0
	var voltas := 0
	while j.unidades_do_dono(DONO) < 4 and voltas < 10:
		voltas += 1
		var r: Dictionary = j.executar({"tipo": "produzir", "cidade": cid, "item": id_para_encher})
		if not bool(r.get("ok", false)):
			return {"ok": false}
		var cidade: Dictionary = j.cidade_por_id(cid)
		if cidade.is_empty():
			return {"ok": false}
		cidade.progresso = custo_para_encher
		j.avancar_turno()
	if j.unidades_do_dono(DONO) < 4:
		return {"ok": false}
	j.teto_por_cidade = 4
	var r_guerra: Dictionary = j.executar({"tipo": "produzir", "cidade": cid, "item": id_para_segurar})
	if not bool(r_guerra.get("ok", false)):
		return {"ok": false}
	var cidade_final: Dictionary = j.cidade_por_id(cid)
	if cidade_final.is_empty():
		return {"ok": false}
	cidade_final.progresso = custo_para_segurar
	j.avancar_turno()
	var cidade_depois: Dictionary = j.cidade_por_id(cid)
	if cidade_depois.is_empty():
		return {"ok": false}
	var bloqueou := (bool(cidade_depois.get("travada", false))
		and String(cidade_depois.get("motivo_travada", "")) == "teto")
	return {"ok": bloqueou, "unidades": j.unidades_do_dono(DONO)}


func _conectar_recurso(j, cidade: Dictionary, evitar: Dictionary) -> Vector2i:
	# O teste conecta um recurso somando a casa a cidade, sem esperar fronteira: a missao so olha
	# as casas de cidade. Escolhe a casa de recurso mais perto que ainda nao esta na cidade e cujo
	# id nao esta em "evitar". Devolve (-1,-1) quando nao ha recurso novo.
	var centro: Vector2i = cidade.get("tile", Vector2i.ZERO)
	var tiles: Array = cidade.get("tiles", [])
	var melhor := Vector2i(-1, -1)
	var melhor_distancia := 1 << 30
	for casa_bruta in j.mapa.casas_com_recurso().keys():
		var casa: Vector2i = casa_bruta
		var recurso_id := String(j.mapa.recurso(casa))
		if recurso_id.is_empty() or evitar.has(recurso_id) or tiles.has(casa):
			continue
		var distancia: int = abs(casa.x - centro.x) + abs(casa.y - centro.y)
		if distancia < melhor_distancia:
			melhor_distancia = distancia
			melhor = casa
	if melhor == Vector2i(-1, -1):
		return melhor
	tiles.append(melhor)
	cidade["tiles"] = tiles
	return melhor


func _preparar_missao_de_recurso(j, cid: int) -> Dictionary:
	# Escolhe uma cidade-estado cujo id da missao de recurso (id % 3 == 1), conecta um recurso e
	# recria a missao com o conjunto de agora como base da revelacao.
	var ce := {}
	for ce_bruto in j.cidades_estado:
		if typeof(ce_bruto) == TYPE_DICTIONARY and int(ce_bruto.get("id", -1)) % 3 == 1:
			ce = ce_bruto
			break
	if ce.is_empty():
		return {}
	var ce_id := int(ce.get("id", -1))
	var cidade: Dictionary = j.cidade_por_id(cid)
	if cidade.is_empty():
		return {}
	var casa := _conectar_recurso(j, cidade, {})
	if casa == Vector2i(-1, -1):
		return {}
	j.ce_conhecidas[ce_id] = true
	j._mudar_influencia_da_ce(DONO, ce_id, 0.0)
	j.ce_missoes.erase(ce_id)
	j._criar_missao_da_ce(ce_id)
	var missao: Dictionary = j.ce_missoes.get(ce_id, {})
	if missao.is_empty():
		return {}
	var base: Dictionary = Dictionary(missao.get("conectados", {})).duplicate(true)
	if base.is_empty():
		return {}
	return {"ce_id": ce_id, "nome": String(ce.get("nome", "")), "base": base, "casa": casa}
