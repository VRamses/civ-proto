extends SceneTree

# Relatório de balanceamento da fase 9.
#
# Joga 20 partidas inteiras com a mesma IA que comanda o rival, só que agora nos dois
# lados, e imprime o que interessa para ajustar número: em que turno a partida fecha, por
# qual condição, com quantas cidades, tecnologias e população cada lado chega lá.
#
# Uso:
#   Godot_v4.7.2-stable_win64_console.exe --headless --path . --script tools/balance.gd --quit
#
# Sem argumento roda com o padrão do jogo, que é o que interessa comparar. Para isolar uma
# alavanca, sobrescreva só ela: `--teto-cidade=0` desliga o teto por cidade, `--meta=0` usa
# a árvore inteira, `--ciencia=1` tira o multiplicador, `--sem-legado` desliga o fim
# imediato por Legado. Também aceita `--partidas=`, `--sementes=`, `--teto=` e `--legado`.
# A vitória por construção tem duas alavancas próprias: `--construcao` liga o modo e
# `--sem-construcao` desliga, e `--obras=universidade,observatorio` troca a lista de obras
# da corrida, que já liga o modo por conta própria.
#
# A saída é ASCII para caber no console do Windows; o arquivo em docs/estudio leva acento.

const JOGO := preload("res://scripts/sim/jogo.gd")
const IA := preload("res://scripts/sim/ia_rival.gd")
const VITORIA := preload("res://scripts/sim/vitoria.gd")

const PARTIDAS := 20
const SEMENTE_BASE := 20261201
const TURNO_LIMITE := 300
const ARQUIVO := "res://docs/estudio/21-relatorio-balance.md"

var linhas := []
var falhas := 0
var partidas := PARTIDAS
var sementes := []
# Alavancas de diagnóstico. O padrão é -1 em todas, que quer dizer "não mexe": o lote
# roda com o que a partida já traz de fábrica, e aí o número medido é o número do jogo.
# Zero desliga a alavanca; valor positivo sobrescreve.
var teto := -1
var teto_cidade := -1
var meta := -1
var ciencia := -1.0
var legado_imediato := -1
var construcao := -1
var obras: Array = []


func _initialize() -> void:
	_ler_argumentos()
	print("balance: %d partidas, semente base %d" % [partidas, SEMENTE_BASE])
	print("configuracao: %s" % _texto_da_configuracao())
	_gravar_progresso("inicio com %d partidas" % partidas)
	var inicio := Time.get_ticks_msec()
	for i in range(partidas):
		var semente := SEMENTE_BASE + i * 7
		if i < sementes.size():
			semente = int(sementes[i])
		var antes := Time.get_ticks_msec()
		var r := _jogar(semente)
		if r.is_empty():
			falhas += 1
			print("FALHOU: partida %d (semente %d) nao comecou" % [i + 1, semente])
			_gravar_progresso("partida %d falhou" % (i + 1))
			continue
		linhas.append(r)
		var gasto_partida := Time.get_ticks_msec() - antes
		print(_linha_de_texto(r))
		print("  partida %d de %d em %d ms" % [i + 1, partidas, gasto_partida])
		_gravar_progresso("%s | %d ms" % [_linha_de_texto(r), gasto_partida])
	var gasto := Time.get_ticks_msec() - inicio
	_resumo(gasto)
	if falhas == 0:
		print("BALANCE OK")
	_gravar_progresso("fim: %d partidas em %d ms" % [partidas, gasto])
	quit(0 if falhas == 0 else 1)


func _ler_argumentos() -> void:
	# Os argumentos chegam em duas listas: os que o Godot consome e os que ficam depois de
	# `--`. Ler as duas evita a armadilha de passar `--sementes=` sem o separador e o lote
	# rodar as 20 sementes padrão em silêncio.
	var todos: Array = []
	todos.append_array(OS.get_cmdline_args())
	todos.append_array(OS.get_cmdline_user_args())
	for arg in todos:
		var texto := String(arg)
		if texto.begins_with("--partidas="):
			partidas = maxi(1, int(texto.substr(11)))
		elif texto.begins_with("--sementes="):
			for pedaco in texto.substr(11).split(","):
				if String(pedaco).strip_edges().is_valid_int():
					sementes.append(int(pedaco))
		elif texto.begins_with("--teto="):
			teto = maxi(0, int(texto.substr(7)))
		elif texto.begins_with("--teto-cidade="):
			teto_cidade = maxi(0, int(texto.substr(14)))
		elif texto.begins_with("--meta="):
			meta = maxi(0, int(texto.substr(7)))
		elif texto.begins_with("--ciencia="):
			ciencia = maxf(1.0, float(texto.substr(10)))
		elif texto == "--legado":
			legado_imediato = 1
		elif texto == "--sem-legado":
			legado_imediato = 0
		elif texto == "--construcao":
			construcao = 1
		elif texto == "--sem-construcao":
			construcao = 0
		elif texto.begins_with("--obras="):
			# Lista vazia volta ao padrão do jogo; lista com nome desconhecido é descartada
			# na partida, que só aceita id que existe no catálogo de edifícios.
			obras = []
			for pedaco in texto.substr(8).split(","):
				var id := String(pedaco).strip_edges()
				if id != "" and not obras.has(id):
					obras.append(id)
			if not obras.is_empty():
				construcao = 1
	if not sementes.is_empty() and partidas == PARTIDAS:
		partidas = sementes.size()


# Valores de fábrica da partida, lidos da própria classe: o texto de configuração não
# repete número nenhum, e trocar o padrão no jogo não deixa o relatório mentindo.
func _padroes() -> Dictionary:
	var modelo = JOGO.new()
	return {
		"teto": int(modelo.teto_por_populacao),
		"teto_cidade": int(modelo.teto_por_cidade),
		"meta": int(modelo.meta_de_ciencia),
		"ciencia": float(modelo.multiplicador_de_ciencia),
		"legado": bool(modelo.fim_imediato_por_legado),
		"construcao": bool(modelo.vitoria_por_construcao),
	}


func _texto_da_configuracao() -> String:
	# A configuração entra na saída e no nome do arquivo de progresso: sem isso, dois lotes
	# com alavancas diferentes gravavam no mesmo lugar e a comparação virava adivinhação.
	var padrao := _padroes()
	var pedacos := []
	pedacos.append("teto por populacao: " + _texto_do_teto(teto, int(padrao["teto"])))
	pedacos.append("teto por cidade: " + _texto_do_teto(teto_cidade, int(padrao["teto_cidade"])))
	pedacos.append("meta de ciencia: " + _texto_da_meta(meta, int(padrao["meta"])))
	pedacos.append("ciencia por turno: x" + _texto_do_multiplicador(ciencia if ciencia > 0.0 else float(padrao["ciencia"]), ciencia <= 0.0))
	pedacos.append("fim por legado sem cidade: " + _texto_do_legado(legado_imediato, bool(padrao["legado"])))
	pedacos.append("vitoria por construcao: " + _texto_da_construcao(construcao, bool(padrao["construcao"])))
	if not obras.is_empty():
		pedacos.append("obras: " + ",".join(obras))
	return " | ".join(pedacos)


func _texto_da_construcao(valor: int, padrao: bool) -> String:
	if valor < 0:
		return ("ligada (padrao)" if padrao else "desligada (padrao)")
	return "ligada" if valor == 1 else "desligada"


func _texto_do_teto(valor: int, padrao: int) -> String:
	if valor < 0:
		return ("%d (padrao)" % padrao) if padrao > 0 else "desligado (padrao)"
	return str(valor) if valor > 0 else "desligado"


func _texto_da_meta(valor: int, padrao: int) -> String:
	if valor < 0:
		return ("%d (padrao)" % padrao) if padrao > 0 else "a da arvore (padrao)"
	return str(valor) if valor > 0 else "a da arvore"


func _texto_do_legado(valor: int, padrao: bool) -> String:
	if valor < 0:
		return ("sim (padrao)" if padrao else "nao (padrao)")
	return "sim" if valor == 1 else "nao"


func _texto_do_multiplicador(valor: float, eh_padrao: bool) -> String:
	# 1 e 2 saem sem casa decimal, 1.5 sai como 1.5: o mesmo numero que a linha de comando
	# aceitou, para o relatorio nao mentir sobre o que foi medido.
	var texto := str(int(roundf(valor))) if is_equal_approx(valor, roundf(valor)) else String.num(valor, 1)
	return texto + (" (padrao)" if eh_padrao else "")


func _apelido_da_configuracao() -> String:
	# Só o que foi mexido entra no apelido: a leva padrão se chama `padrao`, e as outras
	# dizem em uma palavra o que mudaram.
	var pedacos := []
	if teto >= 0:
		pedacos.append("teto%d" % teto)
	if teto_cidade >= 0:
		pedacos.append("cid%d" % teto_cidade)
	if meta >= 0:
		pedacos.append("meta%d" % meta)
	if ciencia > 0.0:
		pedacos.append("cie" + _texto_do_multiplicador(ciencia, false).replace(".", ""))
	if legado_imediato == 1:
		pedacos.append("legado")
	elif legado_imediato == 0:
		pedacos.append("semlegado")
	if construcao == 1:
		pedacos.append("obras")
	elif construcao == 0:
		pedacos.append("semobras")
	if pedacos.is_empty():
		return "padrao"
	return "-".join(pedacos)


func _gravar_progresso(texto: String) -> void:
	# Arquivo de progresso: a saída do console fica presa no buffer do pipe e não serve
	# para acompanhar um lote de meia hora. Um arquivo por leva, porque o lote roda em
	# vários processos ao mesmo tempo, um por faixa de sementes.
	var arquivo := FileAccess.open(_arquivo_de_progresso(), FileAccess.READ_WRITE if FileAccess.file_exists(_arquivo_de_progresso()) else FileAccess.WRITE)
	if arquivo == null:
		return
	if arquivo.get_length() > 0:
		arquivo.seek_end()
	arquivo.store_line(texto)
	arquivo.close()


func _arquivo_de_progresso() -> String:
	if sementes.is_empty():
		return "res://docs/estudio/balance-progresso-%s.txt" % _apelido_da_configuracao()
	return "res://docs/estudio/balance-progresso-%s-%d.txt" % [_apelido_da_configuracao(), int(sementes[0])]



func _jogar(semente: int) -> Dictionary:
	var jogo := JOGO.new()
	# Alavanca em -1 não encosta no padrão do jogo.
	if teto >= 0:
		jogo.teto_por_populacao = teto
	if teto_cidade >= 0:
		jogo.teto_por_cidade = teto_cidade
	if meta >= 0:
		jogo.meta_de_ciencia = meta
	if ciencia > 0.0:
		jogo.multiplicador_de_ciencia = ciencia
	if legado_imediato >= 0:
		jogo.fim_imediato_por_legado = legado_imediato == 1
	# A lista de obras entra antes de `iniciar`, que é quem valida id contra o catálogo.
	if not obras.is_empty():
		jogo.obras_da_vitoria = obras.duplicate()
	if construcao >= 0:
		jogo.vitoria_por_construcao = construcao == 1
	if not jogo.iniciar(semente, 34, 24):
		return {}
	var turnos := 1
	var ultimo := {}
	while turnos <= TURNO_LIMITE:
		# O jogador humano joga com a mesma IA do rival: a conta de balance mede a regra,
		# não a habilidade de quem está do teclado.
		if turnos % 20 == 0:
			_gravar_progresso("  semente %d turno %d" % [semente, turnos])
		_aplicar(jogo, 0)
		jogo.avancar_turno()
		turnos += 1
		ultimo = jogo.estado_partida()
		if String(ultimo.get("fase", "jogando")) != "jogando":
			break
	if ultimo.is_empty():
		ultimo = jogo.estado_partida()
	var resumo: Dictionary = jogo.resumo_de_vitoria()
	var progresso: Dictionary = resumo.get("progresso", {})
	var retrato: Dictionary = jogo.estado_para_vitoria()
	# `resumo_de_vitoria` devolve o Legado como número por lado, e não como dicionário: ele é
	# a porta curta que o cartão de canto usa, diferente do `legado` de `estado_partida`.
	var legado_0 := int(resumo.get("legado", 0))
	var legado_1 := int(resumo.get("legado_rival", 0))
	return {
		"semente": semente,
		"turno": turnos,
		"fase": String(ultimo.get("fase", "")),
		"tipo": String(ultimo.get("tipo", "")),
		"vencedor": int(ultimo.get("vencedor", -1)),
		"motivo": String(ultimo.get("motivo", "")),
		"cidades_0": _contar(jogo.cidades, 0),
		"cidades_1": _contar(jogo.cidades, 1),
		"unidades_0": _contar(jogo.unidades, 0),
		"unidades_1": _contar(jogo.unidades, 1),
		"edificios_0": _edificios(jogo.cidades, 0),
		"edificios_1": _edificios(jogo.cidades, 1),
		"populacao_0": _populacao(jogo.cidades, 0),
		"populacao_1": _populacao(jogo.cidades, 1),
		"tecnologias_0": _tecnologias(jogo, 0),
		"tecnologias_1": _tecnologias(jogo, 1),
		"cultura_0": _campo(jogo.jogadores, 0, "cultura"),
		"cultura_1": _campo(jogo.jogadores, 1, "cultura"),
		"cultura_total_0": _campo(jogo.jogadores, 0, "cultura_total"),
		"cultura_total_1": _campo(jogo.jogadores, 1, "cultura_total"),
		"legado_0": legado_0,
		"legado_1": legado_1,
		"obras_0": VITORIA.obras_do_dono(retrato, 0).size(),
		"obras_1": VITORIA.obras_do_dono(retrato, 1).size(),
		"progresso": progresso,
	}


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


func _edificios(lista: Array, dono: int) -> int:
	# Edifício passou a custar ouro na fase 11, então a contagem por lado entra na linha: é
	# ela que mostra se a manutenção de edifício está mordendo ou se ninguém constrói.
	var total := 0
	for item in lista:
		if typeof(item) != TYPE_DICTIONARY or int(item.get("dono", -1)) != dono:
			continue
		var construidos = item.get("edificios", [])
		if typeof(construidos) == TYPE_ARRAY:
			total += (construidos as Array).size()
	return total


func _populacao(lista: Array, dono: int) -> int:
	var total := 0
	for item in lista:
		if typeof(item) == TYPE_DICTIONARY and int(item.get("dono", -1)) == dono:
			total += int(item.get("populacao", 0))
	return total


func _tecnologias(jogo, dono: int) -> int:
	# As tecnologias concluídas ficam no bloco `pesquisa` da partida, por dono, e não no
	# dicionário do jogador: ler o lugar errado devolvia zero em toda partida.
	var bloco = jogo.pesquisa.get(dono, {})
	if typeof(bloco) != TYPE_DICTIONARY:
		return 0
	var concluidas = (bloco as Dictionary).get("concluidas", [])
	if typeof(concluidas) == TYPE_ARRAY:
		return (concluidas as Array).size()
	return 0


func _campo(lista: Array, dono: int, campo: String) -> int:
	for item in lista:
		if typeof(item) == TYPE_DICTIONARY and int(item.get("id", -1)) == dono:
			return int(item.get(campo, 0))
	return 0


func _linha_de_texto(r: Dictionary) -> String:
	return "semente %d | turno %3d | %-8s %-9s | cidades %d/%d | unid %d/%d | ed %d/%d | pop %d/%d | tech %d/%d | obras %d/%d | placar %d/%d | legado %d/%d" % [
		int(r.semente), int(r.turno), String(r.fase), String(r.tipo),
		int(r.cidades_0), int(r.cidades_1), int(r.unidades_0), int(r.unidades_1),
		int(r.edificios_0), int(r.edificios_1),
		int(r.populacao_0), int(r.populacao_1), int(r.tecnologias_0), int(r.tecnologias_1),
		int(r.get("obras_0", 0)), int(r.get("obras_1", 0)),
		int(r.cultura_total_0), int(r.cultura_total_1), int(r.legado_0), int(r.legado_1),
	]


func _resumo(gasto_ms: int) -> void:
	if linhas.is_empty():
		print("nenhuma partida terminou")
		return
	var turnos := []
	var por_tipo := {}
	var vitorias_0 := 0
	var vitorias_1 := 0
	var sem_fim := 0
	for r in linhas:
		turnos.append(int(r.turno))
		if String(r.fase) == "jogando":
			sem_fim += 1
			continue
		var chave := String(r.fase) + "/" + String(r.tipo)
		por_tipo[chave] = int(por_tipo.get(chave, 0)) + 1
		if int(r.vencedor) == 0:
			vitorias_0 += 1
		elif int(r.vencedor) == 1:
			vitorias_1 += 1
	turnos.sort()
	var soma := 0
	for t in turnos:
		soma += int(t)
	var media := float(soma) / float(turnos.size())
	print("---")
	print("turno: menor %d, mediana %d, media %.1f, maior %d" % [
		int(turnos[0]), int(turnos[turnos.size() / 2]), media, int(turnos[turnos.size() - 1])])
	print("vitorias do jogador 0: %d | do rival: %d | partidas sem fim: %d" % [vitorias_0, vitorias_1, sem_fim])
	for chave in por_tipo.keys():
		print("  %s: %d" % [String(chave), int(por_tipo[chave])])
	print("tempo: %d ms" % gasto_ms)
	# A contagem de tecnologia do vencedor diz se a partida fecha por ciência cedo demais.
	var techs := []
	var culturas := []
	var edificios := []
	for r in linhas:
		techs.append(int(r.tecnologias_0))
		culturas.append(int(r.cultura_total_0))
		edificios.append(int(r.get("edificios_0", 0)))
	techs.sort()
	culturas.sort()
	edificios.sort()
	print("tecnologias do jogador 0 no fim: menor %d, mediana %d, maior %d" % [
		int(techs[0]), int(techs[techs.size() / 2]), int(techs[techs.size() - 1])])
	print("placar de cultura do jogador 0 no fim: menor %d, mediana %d, maior %d" % [
		int(culturas[0]), int(culturas[culturas.size() / 2]), int(culturas[culturas.size() - 1])])
	print("edificios do jogador 0 no fim: menor %d, mediana %d, maior %d" % [
		int(edificios[0]), int(edificios[edificios.size() / 2]), int(edificios[edificios.size() - 1])])
	# A contagem de obras da corrida só tem sentido no modo construção, mas sai sempre: zero
	# em toda partida é a prova de que o modo está desligado, e não de que ninguém construiu.
	var obras_0 := []
	for r in linhas:
		obras_0.append(int(r.get("obras_0", 0)))
	obras_0.sort()
	print("obras da corrida do jogador 0 no fim: menor %d, mediana %d, maior %d" % [
		int(obras_0[0]), int(obras_0[obras_0.size() / 2]), int(obras_0[obras_0.size() - 1])])