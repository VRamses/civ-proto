extends SceneTree

# Mede a curva dentro de uma partida, turno a turno, em vez do retrato final.
#
# O lote de tools/balance.gd diz com quantas unidades cada lado termina a partida, mas
# nao diz quando elas aparecem: se sobem devagar a partida inteira, se disparam num
# trecho curto, ou se batem no teto e ficam paradas ate o fim. Esta ferramenta joga uma
# partida so, com a mesma montagem do balance (a mesma IA nos dois lados, o mesmo mapa
# 34x24, os mesmos limites), e imprime uma linha por turno.
#
# Uso:
#   godot --headless --path . --script tools/medir_espiral.gd
#
# A semente e uma constante, e a saida e repetivel: duas execucoes com a mesma semente
# dao a mesma saida, linha por linha, porque a simulacao e deterministica e esta
# ferramenta nao imprime tempo, nem sorteio, nem nada que dependa da maquina. Um
# `--semente=` na linha de comando troca a semente sem tocar no arquivo, para medir
# outra partida do lote com o mesmo instrumento.
#
# O que cada linha traz, por turno: unidades, populacao, ouro, teto de unidades,
# manutencao, saldo de ouro e divida de cada lado, e quantas unidades foram treinadas
# naquele turno, por lado. "Treinada" aqui e contada por id: a unidade que aparece no
# mapa durante o avancar do turno e nao estava la antes dele. E a contagem que o
# instrumento consegue ver de fora da simulacao, sem tocar em scripts/sim/. Duas
# limitacoes ficam registradas: unidade criada e morta no mesmo avancar (por exemplo,
# criada na producao e derrubada pelo rival no mesmo turno) nao aparece na contagem,
# e unidade que entra por outro caminho que nao a producao da cidade nao existe no
# jogo de hoje, entao nao ha segundo caminho para confundir a conta.
#
# A saida e ASCII para caber no console, como a do balance; o arquivo em docs/estudio
# leva acento.

const JOGO := preload("res://scripts/sim/jogo.gd")
const IA := preload("res://scripts/sim/ia_rival.gd")

const SEMENTE := 20261201
const TURNO_LIMITE := 300

var semente := SEMENTE
var linhas := []


func _initialize() -> void:
	_ler_argumentos()
	var jogo := JOGO.new()
	print("espiral: semente %d | teto por populacao: %s | teto por cidade: %d | meta de ciencia: %d | ciencia por turno: x%s | fim por legado sem cidade: %s" % [
		semente,
		("desligado" if int(jogo.teto_por_populacao) <= 0 else str(int(jogo.teto_por_populacao))),
		int(jogo.teto_por_cidade),
		int(jogo.meta_de_ciencia),
		("1.5" if is_equal_approx(float(jogo.multiplicador_de_ciencia), 1.5) else str(float(jogo.multiplicador_de_ciencia))),
		("sim" if bool(jogo.fim_imediato_por_legado) else "nao"),
	])
	if not jogo.iniciar(semente, 34, 24):
		print("FALHOU: a partida da semente %d nao comecou" % semente)
		quit(1)
		return
	print("turno | unid 0/1 | pop 0/1 | ouro 0/1 | teto 0/1 | manut 0/1 | saldo 0/1 | divida 0/1 | treinadas 0/1 | cidades 0/1")
	var turno := 1
	var fase := "jogando"
	var tipo := ""
	while turno <= TURNO_LIMITE:
		var ids_antes := _ids_por_dono(jogo)
		_aplicar(jogo, 0)
		jogo.avancar_turno()
		var treinadas := _treinadas(ids_antes, jogo)
		var estado: Dictionary = jogo.estado_partida()
		fase = String(estado.get("fase", "jogando"))
		tipo = String(estado.get("tipo", ""))
		var linha := {
			"turno": turno,
			"unidades_0": _contar(jogo.unidades, 0),
			"unidades_1": _contar(jogo.unidades, 1),
			"populacao_0": _populacao(jogo.cidades, 0),
			"populacao_1": _populacao(jogo.cidades, 1),
			"ouro_0": int(jogo.jogador(0).get("ouro", 0)),
			"ouro_1": int(jogo.jogador(1).get("ouro", 0)),
			"teto_0": int(jogo.teto_de_unidades(0)),
			"teto_1": int(jogo.teto_de_unidades(1)),
			"manutencao_0": int(jogo.manutencao_do_dono(0)),
			"manutencao_1": int(jogo.manutencao_do_dono(1)),
			"saldo_0": int(jogo.saldo_de_ouro(0)),
			"saldo_1": int(jogo.saldo_de_ouro(1)),
			"divida_0": int(jogo.divida_do_dono(0)),
			"divida_1": int(jogo.divida_do_dono(1)),
			"treinadas_0": int(treinadas[0]),
			"treinadas_1": int(treinadas[1]),
			"cidades_0": _contar(jogo.cidades, 0),
			"cidades_1": _contar(jogo.cidades, 1),
		}
		linhas.append(linha)
		print(_linha_de_texto(linha))
		turno += 1
		if fase != "jogando":
			break
	_resumo(fase, tipo)
	print("MEDIR_ESPIRAL OK")
	quit(0)


func _ler_argumentos() -> void:
	var todos: Array = []
	todos.append_array(OS.get_cmdline_args())
	todos.append_array(OS.get_cmdline_user_args())
	for arg in todos:
		var texto := String(arg)
		if texto.begins_with("--semente="):
			semente = int(texto.substr(10))


func _aplicar(jogo, dono: int) -> void:
	var visao: Dictionary = jogo.visao_rival(dono)
	for cmd in IA.planejar(visao):
		if typeof(cmd) != TYPE_DICTIONARY:
			continue
		var pedido: Dictionary = cmd.duplicate()
		pedido["jogador"] = dono
		jogo.executar(pedido)


func _contar(lista: Array, dono: int) -> int:
	var n := 0
	for item in lista:
		if typeof(item) == TYPE_DICTIONARY and int(item.get("dono", -1)) == dono:
			n += 1
	return n


func _populacao(lista: Array, dono: int) -> int:
	var total := 0
	for item in lista:
		if typeof(item) == TYPE_DICTIONARY and int(item.get("dono", -1)) == dono:
			total += int(item.get("populacao", 0))
	return total


func _ids_por_dono(jogo) -> Array:
	var por_dono := [{}, {}]
	for u in jogo.unidades:
		if typeof(u) != TYPE_DICTIONARY:
			continue
		var dono := int(u.get("dono", -1))
		if dono >= 0 and dono <= 1:
			(por_dono[dono] as Dictionary)[int(u.get("id", -1))] = true
	return por_dono


func _treinadas(ids_antes: Array, jogo) -> Array:
	var novas := [0, 0]
	for u in jogo.unidades:
		if typeof(u) != TYPE_DICTIONARY:
			continue
		var dono := int(u.get("dono", -1))
		if dono < 0 or dono > 1:
			continue
		if not (ids_antes[dono] as Dictionary).has(int(u.get("id", -1))):
			novas[dono] = int(novas[dono]) + 1
	return novas


func _linha_de_texto(r: Dictionary) -> String:
	return "turno %3d | unid %2d/%2d | pop %3d/%3d | ouro %4d/%4d | teto %2d/%2d | manut %2d/%2d | saldo %3d/%3d | divida %2d/%2d | treinadas %d/%d | cidades %d/%d" % [
		int(r.turno),
		int(r.unidades_0), int(r.unidades_1),
		int(r.populacao_0), int(r.populacao_1),
		int(r.ouro_0), int(r.ouro_1),
		int(r.teto_0), int(r.teto_1),
		int(r.manutencao_0), int(r.manutencao_1),
		int(r.saldo_0), int(r.saldo_1),
		int(r.divida_0), int(r.divida_1),
		int(r.treinadas_0), int(r.treinadas_1),
		int(r.cidades_0), int(r.cidades_1),
	]


func _primeiro_turno_com_total(limite: int) -> int:
	for r in linhas:
		if int(r.unidades_0) + int(r.unidades_1) >= limite:
			return int(r.turno)
	return -1


func _primeiro_turno_no_teto(dono: int) -> int:
	for r in linhas:
		var chave_unid := "unidades_%d" % dono
		var chave_teto := "teto_%d" % dono
		if int(r[chave_teto]) > 0 and int(r[chave_unid]) >= int(r[chave_teto]):
			return int(r.turno)
	return -1


func _resumo(fase: String, tipo: String) -> void:
	if linhas.is_empty():
		print("nenhum turno jogado")
		return
	var fim: Dictionary = linhas[linhas.size() - 1]
	var max_total := 0
	var turno_max := 0
	var treinadas_0 := 0
	var treinadas_1 := 0
	var turnos_no_teto_0 := 0
	var turnos_no_teto_1 := 0
	var turnos_em_divida_0 := 0
	var turnos_em_divida_1 := 0
	var maior_divida_0 := 0
	var maior_divida_1 := 0
	for r in linhas:
		var total := int(r.unidades_0) + int(r.unidades_1)
		if total > max_total:
			max_total = total
			turno_max = int(r.turno)
		treinadas_0 += int(r.treinadas_0)
		treinadas_1 += int(r.treinadas_1)
		if int(r.teto_0) > 0 and int(r.unidades_0) >= int(r.teto_0):
			turnos_no_teto_0 += 1
		if int(r.teto_1) > 0 and int(r.unidades_1) >= int(r.teto_1):
			turnos_no_teto_1 += 1
		if int(r.saldo_0) < 0:
			turnos_em_divida_0 += 1
		if int(r.saldo_1) < 0:
			turnos_em_divida_1 += 1
		maior_divida_0 = maxi(maior_divida_0, int(r.divida_0))
		maior_divida_1 = maxi(maior_divida_1, int(r.divida_1))
	print("---")
	print("resumo: semente %d | fim no turno %d (%s/%s) | unidades no fim %d/%d | maior total %d no turno %d" % [
		semente, int(fim.turno), fase, tipo, int(fim.unidades_0), int(fim.unidades_1), max_total, turno_max])
	print("resumo: treinadas no total %d/%d | primeiro turno com 40 unidades no total: %s | com 80: %s | com 120: %s" % [
		treinadas_0, treinadas_1,
		("turno %d" % _primeiro_turno_com_total(40)) if _primeiro_turno_com_total(40) > 0 else "nunca",
		("turno %d" % _primeiro_turno_com_total(80)) if _primeiro_turno_com_total(80) > 0 else "nunca",
		("turno %d" % _primeiro_turno_com_total(120)) if _primeiro_turno_com_total(120) > 0 else "nunca"])
	print("resumo: primeiro turno no teto: jogador 0 %s | rival %s | turnos no teto: %d/%d" % [
		("turno %d" % _primeiro_turno_no_teto(0)) if _primeiro_turno_no_teto(0) > 0 else "nunca",
		("turno %d" % _primeiro_turno_no_teto(1)) if _primeiro_turno_no_teto(1) > 0 else "nunca",
		turnos_no_teto_0, turnos_no_teto_1])
	print("resumo: turnos com saldo negativo: %d/%d | maior divida: %d/%d" % [
		turnos_em_divida_0, turnos_em_divida_1, maior_divida_0, maior_divida_1])
