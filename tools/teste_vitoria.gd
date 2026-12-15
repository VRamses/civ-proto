extends SceneTree
# Prova da camada 1: condicoes de vitoria por dominacao, ciencia e cultura, os dois modelos
# de cultura com a influencia sobre cada rival, prioridade entre as condicoes, pontuacao de
# Legado, progresso para o HUD, textos de motivo e pureza do modulo. Roda sem tela:
# Godot --headless --path . --script tools/teste_vitoria.gd --quit

const VITORIA := preload("res://scripts/sim/vitoria.gd")
const JOGO := preload("res://scripts/sim/jogo.gd")

# Total esperado de provas: o N é um contrato, não um acidente da máquina.
# Uma prova que aborta antes de contar (SCRIPT ERROR na avaliação do argumento
# do _ok, por exemplo) não soma em provas nem em falhas, então só o total
# entrega o aborto.
const TOTAL_ESPERADO := 368

var provas := 0
var falhas := 0


func _initialize() -> void:
	print("== teste da vitoria ==")
	_conferir_constantes()
	_conferir_dominacao()
	_conferir_ciencia()
	_conferir_cultura()
	_conferir_configuracao()
	_conferir_influencia()
	_conferir_prioridade()
	_conferir_legado()
	_conferir_progresso()
	_conferir_textos()
	_conferir_bordas()
	_conferir_integracao()
	_conferir_meta_de_ciencia()
	_conferir_fim_sem_cidade()
	_conferir_construcao()
	_conferir_pureza()
	print("")
	if provas != TOTAL_ESPERADO:
		print("FALHOU: TESTE DA VITORIA: contou %d provas, esperava %d" % [provas, TOTAL_ESPERADO])
		falhas += 1
	print("provas: %d | falhas: %d" % [provas, falhas])
	if falhas > 0:
		print("TESTE DA VITORIA FALHOU")
		quit(1)
	else:
		print("TESTE DA VITORIA OK")
		quit(0)


func _ok(condicao: bool, texto: String) -> void:
	provas += 1
	if not condicao:
		falhas += 1
		print("FALHA: " + texto)


func _erro(texto: String, veio: Variant) -> void:
	_ok(false, "%s, veio %s" % [texto, str(veio)])


# ------------------------------------------------------------------ montagem

func _jogador(id: int, nome: String, cultura: int = 0, ouro: int = 0) -> Dictionary:
	return {"id": id, "nome": nome, "cor": "verde", "ouro": ouro, "ciencia": 1, "cultura": cultura}


func _cidade(dono: int, populacao: int = 2, casas: int = 7, nome: String = "Cidade") -> Dictionary:
	var tiles := []
	for i in casas:
		tiles.append(Vector2i(i, 0))
	return {"id": 100 + dono, "dono": dono, "nome": nome, "populacao": populacao, "tiles": tiles}


func _unidade(dono: int) -> Dictionary:
	return {"id": 500 + dono, "dono": dono, "tipo": "colono", "tile": Vector2i(1, 1)}


func _tecnologias(quantidade: int) -> Array:
	var saida := []
	for i in quantidade:
		saida.append("tec_%02d" % i)
	return saida


# Partida de dois jogadores com cidade e unidade de cada lado: ninguem fechou nada. O modelo
# vai preso no retrato porque o estado neutro e o mundo do modelo de 900 de cultura, e e sobre
# ele que dominacao, ciencia, legado e textos foram escritos; o mundo novo tem construtor
# proprio, `_estado_da_influencia`.
func _estado_neutro() -> Dictionary:
	return {
		"turno": 10,
		"modelo": VITORIA.MODELO_CULTURA_900,
		"jogadores": [_jogador(0, "Jogador", 20, 20), _jogador(1, "Rival", 10, 10)],
		"cidades": [_cidade(0, 2, 7, "Cidade do jogador"), _cidade(1, 2, 7, "Cidade do rival")],
		"unidades": [_unidade(0), _unidade(1)],
		"pesquisa": {0: {"concluidas": []}, 1: {"concluidas": []}},
	}


# Partida do modelo novo: uma cultura acumulada por jogador, na ordem dos ids, com cidade e
# unidade de cada lado para ninguem perder por dominacao no meio da prova. A chave `modelo`
# pede o modelo de influencia sem ligar a partida.
func _estado_da_influencia(culturas: Array) -> Dictionary:
	var jogadores := []
	var cidades := []
	var unidades := []
	for i in culturas.size():
		var jogador := _jogador(i, "Povo %d" % i)
		jogador["cultura_total"] = int(culturas[i])
		jogadores.append(jogador)
		cidades.append(_cidade(i))
		unidades.append(_unidade(i))
	return {
		"turno": 120,
		"modelo": VITORIA.MODELO_INFLUENCIA,
		"jogadores": jogadores,
		"cidades": cidades,
		"unidades": unidades,
		"pesquisa": {},
	}


# ------------------------------------------------------------------ 1: constantes

func _conferir_constantes() -> void:
	_ok(VITORIA.TOTAL_DE_TECNOLOGIAS == 48, "a arvore tem 48 tecnologias")
	_ok(VITORIA.CULTURA_PARA_VITORIA == 900, "a vitoria cultural pede 900 de cultura")
	_ok(VITORIA.PONTOS_POR_CIDADE == 100, "cidade vale 100 de legado")
	_ok(VITORIA.PONTOS_POR_TECNOLOGIA == 40, "tecnologia vale 40 de legado")
	_ok(VITORIA.PONTOS_POR_POPULACAO == 5, "populacao vale 5 de legado")
	_ok(VITORIA.PONTOS_POR_TILE == 2, "casa vale 2 de legado")
	_ok(VITORIA.PONTOS_POR_CULTURA == 10, "cultura vale 1 de legado a cada 10")
	_ok(VITORIA.PONTOS_POR_OURO == 5, "ouro vale 1 de legado a cada 5")
	_ok(VITORIA.tipos() == ["dominacao", "ciencia", "cultura"], "a ordem de prioridade e dominacao, ciencia, cultura")
	_ok(VITORIA.DOMINACAO == "dominacao", "constante de dominacao")
	_ok(VITORIA.CIENCIA == "ciencia", "constante de ciencia")
	_ok(VITORIA.CULTURA == "cultura", "constante de cultura")


# ------------------------------------------------------------------ 2: dominacao

func _conferir_dominacao() -> void:
	var estado := _estado_neutro()
	var sem_rival := estado.duplicate(true)
	sem_rival["cidades"] = [_cidade(0, 2, 7, "Cidade do jogador")]
	sem_rival["unidades"] = [_unidade(0)]
	var r: Dictionary = VITORIA.avaliar(sem_rival)
	_ok(bool(r.get("fim", false)), "rival sem cidade e sem unidade fecha a partida")
	_ok(String(r.get("tipo", "")) == "dominacao", "a condicao e dominacao")
	_ok(int(r.get("vencedor", -1)) == 0, "quem venceu foi o jogador de id 0")
	_ok(String(r.get("motivo", "")).contains("dominação"), "o motivo diz dominacao")

	var rival_com_cidade := estado.duplicate(true)
	rival_com_cidade["unidades"] = [_unidade(0)]
	r = VITORIA.avaliar(rival_com_cidade)
	_ok(not bool(r.get("fim", true)), "rival ainda com cidade nao perde por dominacao")
	_ok(String(r.get("tipo", "x")) == "", "sem vitoria o tipo fica vazio")
	_ok(int(r.get("vencedor", 0)) == -1, "sem vitoria o vencedor e -1")

	var rival_com_unidade := estado.duplicate(true)
	rival_com_unidade["cidades"] = [_cidade(0, 2, 7, "Cidade do jogador")]
	r = VITORIA.avaliar(rival_com_unidade)
	_ok(not bool(r.get("fim", true)), "rival ainda com unidade nao perde por dominacao")

	var sem_adversario := {
		"turno": 5,
		"jogadores": [_jogador(0, "Jogador")],
		"cidades": [_cidade(0)],
		"unidades": [_unidade(0)],
		"pesquisa": {},
	}
	r = VITORIA.avaliar(sem_adversario)
	_ok(not bool(r.get("fim", true)), "partida de um jogador so nao da vitoria de graca")
	_ok(VITORIA.condicao_do_dono(sem_adversario, 0) == "", "sem adversario nenhuma condicao fecha")

	var rival := estado.duplicate(true)
	rival["cidades"] = [_cidade(1, 2, 7, "Cidade do rival")]
	rival["unidades"] = [_unidade(1)]
	r = VITORIA.avaliar(rival)
	_ok(bool(r.get("fim", false)), "jogador sem nada perde por dominacao, e a vitoria vai para o rival")
	_ok(int(r.get("vencedor", 0)) == 1, "com o jogador zerado, o rival venceu por dominacao")
	_ok(String(r.get("motivo", "")).contains("Rival"), "o motivo usa o nome do rival do estado")

	var do_dono: String = VITORIA.condicao_do_dono(_estado_neutro(), 0)
	_ok(do_dono == "", "condicao do dono fica vazia na partida neutra")
	_ok(VITORIA.condicao_do_dono(rival, 1) == "dominacao", "condicao do dono acha a dominacao do rival")
	_ok(VITORIA.condicao_do_dono(rival, 7) == "", "dono inexistente nao tem condicao")


# ------------------------------------------------------------------ 3: ciencia

func _conferir_ciencia() -> void:
	var estado := _estado_neutro()
	var pronta := estado.duplicate(true)
	pronta["pesquisa"] = {0: {"concluidas": _tecnologias(VITORIA.META_DE_CIENCIA)}, 1: {"concluidas": []}}
	var r: Dictionary = VITORIA.avaliar(pronta)
	_ok(bool(r.get("fim", false)), "a meta de tecnologias fecha a partida")
	_ok(String(r.get("tipo", "")) == "ciencia", "a condicao e ciencia")
	_ok(int(r.get("vencedor", -1)) == 0, "quem venceu foi quem pesquisou")
	_ok(String(r.get("motivo", "")).contains("ciência"), "o motivo diz ciencia")
	_ok(String(r.get("motivo", "")).contains(str(VITORIA.TOTAL_DE_TECNOLOGIAS)),
		"o motivo cita o tamanho da arvore")

	var quase := estado.duplicate(true)
	quase["pesquisa"] = {0: {"concluidas": _tecnologias(VITORIA.META_DE_CIENCIA - 1)}, 1: {"concluidas": []}}
	_ok(not bool(VITORIA.avaliar(quase).get("fim", true)), "uma tecnologia abaixo da meta ainda nao vence")
	_ok(int(VITORIA.progresso(quase, 0)["ciencia"]["falta"]) == 1, "falta 1 tecnologia para vencer")

	var repetidas := estado.duplicate(true)
	var lista: Array = _tecnologias(VITORIA.META_DE_CIENCIA - 1)
	lista.append("tec_00")
	repetidas["pesquisa"] = {0: {"concluidas": lista}, 1: {"concluidas": []}}
	_ok(not bool(VITORIA.avaliar(repetidas).get("fim", true)), "id repetido nao conta duas vezes")
	_ok(int(VITORIA.progresso(repetidas, 0)["ciencia"]["tem"]) == VITORIA.META_DE_CIENCIA - 1, "a contagem por id unico respeita a meta")

	var por_jogador := estado.duplicate(true)
	por_jogador["jogadores"] = [
		{"id": 0, "nome": "Jogador", "ouro": 0, "cultura": 0, "tecnologias": _tecnologias(VITORIA.META_DE_CIENCIA)},
		{"id": 1, "nome": "Rival", "ouro": 0, "cultura": 0},
	]
	por_jogador["pesquisa"] = {}
	r = VITORIA.avaliar(por_jogador)
	_ok(bool(r.get("fim", false)), "a lista de tecnologias no proprio jogador tambem vale")
	_ok(String(r.get("tipo", "")) == "ciencia", "e conta como ciencia")

	var chave_texto := estado.duplicate(true)
	chave_texto["pesquisa"] = {"0": {"concluidas": _tecnologias(VITORIA.META_DE_CIENCIA)}}
	r = VITORIA.avaliar(chave_texto)
	_ok(bool(r.get("fim", false)), "chave de jogador em texto, como volta do JSON, tambem vale")
	_ok(int(r.get("vencedor", -1)) == 0, "o vencedor continua 0")
	_ok(VITORIA.condicao_do_dono(pronta, 0) == "ciencia", "condicao do dono acha a ciencia")
	_ok(int(VITORIA.progresso(pronta, 0)["ciencia"]["falta"]) == 0, "quem bateu a meta nao tem nada faltando")
	_ok(int(VITORIA.legado(pronta)[0]) >= 40 * VITORIA.META_DE_CIENCIA, "a meta de tecnologias ja vale legado so nelas")


# ------------------------------------------------------------------ 4: cultura

func _conferir_cultura() -> void:
	var estado := _estado_neutro()
	var pronto := estado.duplicate(true)
	pronto["jogadores"] = [_jogador(0, "Jogador", 900, 20), _jogador(1, "Rival", 10, 10)]
	var r: Dictionary = VITORIA.avaliar(pronto)
	_ok(bool(r.get("fim", false)), "900 de cultura fecham a partida")
	_ok(String(r.get("tipo", "")) == "cultura", "a condicao e cultura")
	_ok(int(r.get("vencedor", -1)) == 0, "quem venceu foi o culto")
	_ok(String(r.get("motivo", "")).contains("cultura"), "o motivo diz cultura")
	_ok(String(r.get("motivo", "")).contains("900"), "o motivo cita os 900")

	var quase := estado.duplicate(true)
	quase["jogadores"] = [_jogador(0, "Jogador", 899, 20), _jogador(1, "Rival", 10, 10)]
	_ok(not bool(VITORIA.avaliar(quase).get("fim", true)), "899 de cultura ainda nao vencem")
	_ok(int(VITORIA.progresso(quase, 0)["cultura"]["falta"]) == 1, "falta 1 de cultura para vencer")

	var rival_culto := estado.duplicate(true)
	rival_culto["jogadores"] = [_jogador(0, "Jogador", 10, 20), _jogador(1, "Rival", 1200, 10)]
	_ok(int(VITORIA.avaliar(rival_culto).get("vencedor", -1)) == 1, "o rival tambem pode vencer por cultura")
	_ok(VITORIA.condicao_do_dono(rival_culto, 1) == "cultura", "condicao do dono acha a cultura do rival")
	_ok(VITORIA.condicao_do_dono(rival_culto, 0) == "", "o jogador com 10 de cultura nao tem condicao")

	var sem_jogador := estado.duplicate(true)
	sem_jogador["jogadores"] = []
	_ok(not bool(VITORIA.avaliar(sem_jogador).get("fim", true)), "estado sem jogador nao fecha")
	_ok(int(VITORIA.progresso(estado, 99)["cultura"]["tem"]) == 0, "dono inexistente tem zero de cultura")


# ------------------------------------------------------------------ 5: modelos

# A configuracao dos dois modelos, e a garantia de que o modelo ligado e o de influencia.
func _conferir_configuracao() -> void:
	var conf: Dictionary = VITORIA.carregar_de("res://data/sim/vitoria.json")
	_ok(not conf.is_empty(), "o JSON da vitoria carrega")
	_ok(String(conf.get("modelo", "")) == VITORIA.MODELO_INFLUENCIA,
			"o modelo ligado no JSON e o de influencia por rival: %s" % String(conf.get("modelo", "")))
	_ok(conf.has("cultura_900"), "o JSON traz o bloco do modelo antigo")
	_ok(conf.has("influencia_por_rival"), "o JSON traz o bloco do modelo novo")
	_ok(VITORIA.modelo_ativo() == VITORIA.MODELO_INFLUENCIA, "sem pedido no retrato vale o modelo ligado")
	_ok(VITORIA.modelo_ativo({"modelo": VITORIA.MODELO_INFLUENCIA}) == VITORIA.MODELO_INFLUENCIA,
			"o retrato pode pedir o modelo novo")
	_ok(VITORIA.modelo_ativo({"modelo": VITORIA.MODELO_CULTURA_900}) == VITORIA.MODELO_CULTURA_900,
			"o retrato tambem pode pedir o modelo antigo de 900")
	_ok(VITORIA.modelo_ativo({"modelo": "nao_existe"}) == VITORIA.MODELO_INFLUENCIA,
			"modelo desconhecido cai no ligado")
	_ok(VITORIA.MODELO_INFLUENCIA in VITORIA.MODELOS_CONHECIDOS
			and VITORIA.MODELO_CULTURA_900 in VITORIA.MODELOS_CONHECIDOS
			and VITORIA.MODELOS_CONHECIDOS.size() == 2,
			"o modulo conhece exatamente os dois modelos do JSON")
	_ok(VITORIA.cultura_para_vitoria() == 900, "o numero do modelo antigo no JSON e 900")
	_ok(VITORIA.carregar_de("").is_empty(), "caminho vazio devolve configuracao vazia")
	_ok(VITORIA.carregar_de("res://project.godot").is_empty(), "arquivo que nao e .json devolve vazio")
	_ok(VITORIA.carregar_de("res://data/sim/nao_existe.json").is_empty(), "arquivo ausente devolve vazio")
	_ok(not VITORIA.configuracao().is_empty(), "a configuracao guardada devolve os dois modelos")

	var copia: Dictionary = VITORIA.configuracao()
	copia["modelo"] = "troca_por_engano"
	_ok(VITORIA.modelo_ativo() == VITORIA.MODELO_INFLUENCIA,
			"a configuracao devolvida e copia: mexer nela nao troca o modelo")

	var faixas: Array = VITORIA.faixas_da_influencia()
	_ok(faixas.size() == 4, "quatro faixas de influencia")
	_ok(String((faixas[0] as Dictionary).get("id", "")) == VITORIA.FAIXA_DOMINANTE,
			"a faixa do topo e a dominante")
	_ok(is_equal_approx(float((faixas[0] as Dictionary).get("fator", 0.0)), VITORIA.FATOR_DOMINANTE),
			"dominar pede 150 por cento da cultura do rival")
	_ok(is_equal_approx(float((faixas[1] as Dictionary).get("fator", 0.0)), VITORIA.FATOR_INFLUENTE),
			"influenciar pede 100 por cento")
	_ok(is_equal_approx(float((faixas[2] as Dictionary).get("fator", 0.0)), VITORIA.FATOR_CONHECIDO),
			"conhecer pede 50 por cento")
	_ok(String((faixas[3] as Dictionary).get("id", "")) == VITORIA.FAIXA_DESCONHECIDO,
			"a ultima faixa e a de desconhecido")

	var dois := _estado_da_influencia([100, 100])
	_ok(VITORIA.rivais_para_dominar(dois, 0) == VITORIA.RIVAIS_PARA_DOMINAR,
			"com dois jogadores o proprio rival e o unico a dominar")
	var quatro := _estado_da_influencia([100, 100, 100, 100])
	_ok(VITORIA.rivais_para_dominar(quatro, 0) == VITORIA.RIVAIS_PARA_DOMINAR,
			"o N do JSON vale tambem com mais rivais")
	var pedido := quatro.duplicate(true)
	pedido["rivais_para_dominar"] = 2
	_ok(VITORIA.rivais_para_dominar(pedido, 0) == 2, "o retrato pode pedir dois rivais")
	var pedido_demais := dois.duplicate(true)
	pedido_demais["rivais_para_dominar"] = 2
	_ok(VITORIA.rivais_para_dominar(pedido_demais, 0) == 1,
			"o modulo nunca pede mais rivais do que existem")

	var utopia: Dictionary = VITORIA.obra_da_utopia()
	_ok(String(utopia.get("id", "")) == VITORIA.OBRA_DA_UTOPIA, "a obra se chama utopia no id")
	_ok(String(utopia.get("nome", "")) == VITORIA.NOME_DA_UTOPIA, "e Utopia no nome de tela")
	_ok(int(utopia.get("custo", 0)) == VITORIA.CUSTO_DA_UTOPIA, "a Utopia custa 600 de producao")
	_ok(String(utopia.get("requisito", "")) == VITORIA.REQUISITO_DOMINANTE_EM_TODOS,
			"o requisito dela e a faixa influente em todos os rivais")


# ------------------------------------------------------------------ 6: influencia

# A influencia sobre cada rival, faixa por faixa, e a condicao de vitoria do modelo novo:
# dominar N rivais e concluir a Utopia, com cada metade provando falta sozinha.
func _conferir_influencia() -> void:
	var inf: Dictionary = VITORIA.influencia(_estado_da_influencia([249, 500]), 0, 1)
	_ok(int(inf.get("por_cento", -1)) == 49, "249 contra 500 e 49 por cento")
	_ok(String(inf.get("faixa", "")) == VITORIA.FAIXA_DESCONHECIDO, "abaixo de 50 por cento e desconhecido")
	_ok(not bool(inf.get("dominado", true)), "desconhecido nao domina")
	_ok(int(inf.get("cultura", -1)) == 249, "a influencia leva a cultura do dono")
	_ok(int(inf.get("cultura_do_rival", -1)) == 500, "e a do rival")
	_ok(String(inf.get("nome", "")) == "Povo 1", "e o nome do rival")

	inf = VITORIA.influencia(_estado_da_influencia([250, 500]), 0, 1)
	_ok(int(inf.get("por_cento", -1)) == 50, "250 contra 500 e 50 por cento")
	_ok(String(inf.get("faixa", "")) == VITORIA.FAIXA_CONHECIDO, "na borda dos 50 por cento ja e conhecido")

	inf = VITORIA.influencia(_estado_da_influencia([499, 500]), 0, 1)
	_ok(int(inf.get("por_cento", -1)) == 99, "499 contra 500 e 99 por cento, sem arredondar para 100")
	_ok(String(inf.get("faixa", "")) == VITORIA.FAIXA_CONHECIDO, "499 contra 500 ainda e conhecido")

	inf = VITORIA.influencia(_estado_da_influencia([500, 500]), 0, 1)
	_ok(int(inf.get("por_cento", -1)) == 100, "500 contra 500 e 100 por cento")
	_ok(String(inf.get("faixa", "")) == VITORIA.FAIXA_INFLUENTE, "na borda dos 100 por cento ja e influente")
	_ok(not bool(inf.get("dominado", true)), "influente ainda nao domina")

	inf = VITORIA.influencia(_estado_da_influencia([749, 500]), 0, 1)
	_ok(String(inf.get("faixa", "")) == VITORIA.FAIXA_INFLUENTE, "749 contra 500 ainda e influente")

	inf = VITORIA.influencia(_estado_da_influencia([750, 500]), 0, 1)
	_ok(int(inf.get("por_cento", -1)) == 150, "750 contra 500 e 150 por cento")
	_ok(String(inf.get("faixa", "")) == VITORIA.FAIXA_DOMINANTE, "na borda dos 150 por cento ja domina")
	_ok(bool(inf.get("dominado", false)), "dominante domina")

	inf = VITORIA.influencia(_estado_da_influencia([1000, 500]), 0, 1)
	_ok(int(inf.get("por_cento", -1)) == 200, "1000 contra 500 e 200 por cento")
	_ok(String(inf.get("faixa", "")) == VITORIA.FAIXA_DOMINANTE, "200 por cento continua dominante")

	inf = VITORIA.influencia(_estado_da_influencia([995, 500]), 0, 1)
	_ok(int(inf.get("por_cento", -1)) == 199, "995 contra 500 e 199 por cento, sem arredondar para 200")
	_ok(String(inf.get("faixa", "")) == VITORIA.FAIXA_DOMINANTE, "199 por cento ja domina")

	# Rival sem cultura acumulada nao divide por zero.
	inf = VITORIA.influencia(_estado_da_influencia([0, 0]), 0, 1)
	_ok(int(inf.get("por_cento", -1)) == 0, "zero contra zero e zero por cento")
	inf = VITORIA.influencia(_estado_da_influencia([1, 0]), 0, 1)
	_ok(int(inf.get("por_cento", -1)) == 100, "1 contra rival zerado vale 100 por cento")
	_ok(String(inf.get("faixa", "")) == VITORIA.FAIXA_INFLUENTE, "e cai na faixa influente")

	# A lista por rival e a contagem de dominados.
	var tres := _estado_da_influencia([600, 300, 900])
	var lista: Array = VITORIA.influencias(tres, 0)
	_ok(lista.size() == 2, "com tres jogadores o dono tem dois rivais")
	_ok(int((lista[0] as Dictionary).get("rival", -1)) == 1
			and int((lista[1] as Dictionary).get("rival", -1)) == 2,
			"a lista vem na ordem dos ids do retrato")
	_ok(VITORIA.rivais_dominados(tres, 0) == 1, "600 contra 300 domina, 600 contra 900 nao")
	_ok(VITORIA.rivais_dominados(tres, 2) == 2, "quem esta acima dos dois domina os dois")

	# A vitoria do modelo novo: dominar N rivais e concluir a Utopia, e cada metade falta sozinha.
	var vitoria := _estado_da_influencia([750, 500])
	vitoria["utopia_concluida"] = [0]
	var r: Dictionary = VITORIA.avaliar(vitoria)
	_ok(bool(r.get("fim", false)), "dominante com a Utopia fecha a partida")
	_ok(String(r.get("tipo", "")) == "cultura", "a condicao e cultura")
	_ok(int(r.get("vencedor", -1)) == 0, "e vence quem dominou")
	_ok(String(r.get("motivo", "")).contains("Utopia"), "o motivo cita a Utopia")

	var sem_utopia := _estado_da_influencia([750, 500])
	_ok(not bool(VITORIA.avaliar(sem_utopia).get("fim", true)), "dominante sem a Utopia nao fecha")
	_ok(VITORIA.condicao_do_dono(sem_utopia, 0) == "", "e o dono nao tem condicao sem ela")

	var utopia_do_rival := _estado_da_influencia([750, 500])
	utopia_do_rival["utopia_concluida"] = [1]
	_ok(not bool(VITORIA.avaliar(utopia_do_rival).get("fim", true)), "a Utopia de outro dono nao vence a minha")

	var sem_dominar := _estado_da_influencia([500, 500])
	sem_dominar["utopia_concluida"] = [0]
	_ok(not bool(VITORIA.avaliar(sem_dominar).get("fim", true)), "a Utopia sem dominar o rival nao fecha")

	var quase := _estado_da_influencia([749, 500])
	quase["utopia_concluida"] = [0]
	_ok(not bool(VITORIA.avaliar(quase).get("fim", true)), "149 por cento com a Utopia ainda nao fecha")

	var sozinho := _estado_da_influencia([750])
	sozinho["utopia_concluida"] = [0]
	_ok(not bool(VITORIA.avaliar(sozinho).get("fim", true)),
			"partida de um jogador so nao fecha por cultura no modelo novo")

	# A Utopia erguida na cidade do dono vale pela mesma via da corrida de ciencia.
	var na_cidade := _estado_da_influencia([750, 500])
	((na_cidade["cidades"] as Array)[0] as Dictionary)["edificios"] = [VITORIA.OBRA_DA_UTOPIA]
	_ok(bool(VITORIA.avaliar(na_cidade).get("fim", false)), "a Utopia em edificio de cidade tambem fecha")

	var obra: Dictionary = VITORIA.utopia_do_dono(vitoria, 0)
	_ok(bool(obra.get("concluida", false)), "a Utopia do dono se diz concluida")
	_ok(bool(obra.get("listada", false)) and not bool(obra.get("na_cidade", true)),
			"e diz por qual via: a lista do retrato, nao a cidade")
	_ok(bool(obra.get("requisito_cumprido", false)), "com 150 por cento o requisito dela esta cumprido")
	_ok(String(obra.get("requisito_texto", "")) == VITORIA.REQUISITO_DA_UTOPIA,
			"e o texto do requisito vem do JSON")
	_ok(int(obra.get("custo", 0)) == VITORIA.CUSTO_DA_UTOPIA, "e o custo vem do JSON")

	_ok(not VITORIA.requisito_da_utopia(_estado_da_influencia([499, 500]), 0),
			"abaixo de influente o requisito da Utopia nao esta cumprido")
	_ok(not VITORIA.requisito_da_utopia(_estado_da_influencia([750, 500, 1000]), 0),
			"influente com um rival e conhecido com outro nao cumpre o requisito")
	_ok(not VITORIA.requisito_da_utopia(_estado_da_influencia([750]), 0),
			"sem rival nenhum o requisito nao se cumpre")

	# O progresso do modelo novo conta rival, e nao ponto de cultura.
	var p: Dictionary = VITORIA.progresso(vitoria, 0)
	_ok(p.size() == 3, "o progresso continua com as tres condicoes")
	var pc: Dictionary = p["cultura"]
	_ok(String(pc.get("modelo", "")) == VITORIA.MODELO_INFLUENCIA,
			"o progresso da cultura se identifica no modelo novo")
	_ok(int(pc.get("tem", -1)) == 1, "o progresso conta o rival dominado")
	_ok(int(pc.get("falta", -1)) == 0, "e nada falta com a Utopia erguida")
	_ok((pc.get("rivais", []) as Array).size() == 1, "o progresso leva a lista de rivais")
	_ok(bool((pc.get("utopia", {}) as Dictionary).get("concluida", false)), "e leva a Utopia")

	var texto := VITORIA.texto_do_motivo("cultura", "Povo 0", 0, vitoria)
	_ok(texto.contains("Utopia"), "o texto do motivo novo cita a Utopia")
	_ok(texto.contains("1 de 1 rival"), "e diz quantos rivais foram dominados")

	# A influencia, a lista e a Utopia nao mexem no estado que recebem.
	var antes := str(vitoria)
	VITORIA.influencia(vitoria, 0, 1)
	VITORIA.influencias(vitoria, 0)
	VITORIA.utopia_do_dono(vitoria, 0)
	_ok(str(vitoria) == antes, "influencia, influencias e utopia nao mutam o estado")

	# O modelo antigo continua vencendo com 900 de cultura, e o novo nao. O retrato desta vez
	# pede o modelo de 900 na mao, porque o ligado no JSON deixou de ser ele em 08/12/2026.
	var antigo := _estado_da_influencia([900, 10])
	antigo["modelo"] = VITORIA.MODELO_CULTURA_900
	_ok(bool(VITORIA.avaliar(antigo).get("fim", false)), "pedindo o modelo antigo, 900 de cultura fecham")
	_ok(String(VITORIA.avaliar(antigo).get("tipo", "")) == "cultura", "e continua sendo cultura")
	var antigo_quase := _estado_da_influencia([899, 10])
	antigo_quase["modelo"] = VITORIA.MODELO_CULTURA_900
	_ok(not bool(VITORIA.avaliar(antigo_quase).get("fim", true)), "e 899 ainda nao vencem")
	var novo_com_900 := _estado_da_influencia([900, 10])
	_ok(not bool(VITORIA.avaliar(novo_com_900).get("fim", true)),
			"no modelo novo 900 de cultura sozinho nao fecha")

	# O retrato que a simulacao publica alimenta o modelo ligado, que agora e o de influencia:
	# 900 de cultura nao basta, e com a Utopia na cidade do jogador e o rival dominado a
	# partida fecha pelo caminho real.
	var jogo = JOGO.new()
	jogo.iniciar(20261202, 34, 24)
	var colono: Dictionary = {}
	for u in jogo.unidades:
		if String(u.tipo) == "colono" and int(u.dono) == 0:
			colono = u
			break
	_ok(not colono.is_empty(), "a prova acha o colono do jogador para o modelo novo")
	jogo.executar({"tipo": "fundar", "unidade": int(colono.id), "jogador": 0})
	jogo.jogadores[0]["cultura_total"] = 900
	var retrato: Dictionary = jogo.estado_para_vitoria()
	_ok(String(retrato.get("modelo", "")) == VITORIA.MODELO_INFLUENCIA,
			"a simulacao publica no retrato o modelo ligado, o de influencia")
	_ok(not bool(VITORIA.avaliar(retrato).get("fim", true)),
			"o retrato real nao fecha com 900 de cultura no modelo de influencia")
	retrato["modelo"] = VITORIA.MODELO_CULTURA_900
	_ok(bool(VITORIA.avaliar(retrato).get("fim", false)),
			"o mesmo retrato pedindo o modelo antigo fecha com 900 de cultura")
	retrato["modelo"] = VITORIA.MODELO_INFLUENCIA
	retrato["jogadores"][0]["cultura_total"] = 750
	retrato["jogadores"][1]["cultura_total"] = 500
	var cidade_do_retrato: Dictionary = {}
	for bruto in retrato["cidades"]:
		if int((bruto as Dictionary).get("dono", -1)) == 0:
			cidade_do_retrato = bruto
			break
	_ok(not cidade_do_retrato.is_empty(), "o retrato real traz a cidade do jogador")
	if not cidade_do_retrato.is_empty():
		var edificios: Array = []
		if cidade_do_retrato.get("edificios", []) is Array:
			edificios = cidade_do_retrato["edificios"]
		edificios.append(VITORIA.OBRA_DA_UTOPIA)
		cidade_do_retrato["edificios"] = edificios
	var r_real: Dictionary = VITORIA.avaliar(retrato)
	_ok(bool(r_real.get("fim", false)), "com a Utopia na cidade do retrato real a partida fecha")
	_ok(int(r_real.get("vencedor", -1)) == 0, "e o vencedor e o jogador")
	_ok(String(r_real.get("motivo", "")).contains("Utopia"), "e o motivo cita a Utopia")


# ------------------------------------------------------------------ 7: prioridade

func _conferir_prioridade() -> void:
	var estado := _estado_neutro()
	var tudo := estado.duplicate(true)
	tudo["jogadores"] = [_jogador(0, "Jogador", 1000, 20), _jogador(1, "Rival", 10, 10)]
	tudo["cidades"] = [_cidade(0)]
	tudo["unidades"] = [_unidade(0)]
	tudo["pesquisa"] = {0: {"concluidas": _tecnologias(30)}}
	var r: Dictionary = VITORIA.avaliar(tudo)
	_ok(String(r.get("tipo", "")) == "dominacao", "dominacao vence ciencia e cultura na mesma rodada")
	_ok(VITORIA.condicao_do_dono(tudo, 0) == "dominacao", "condicao do dono respeita a prioridade")

	var ciencia_e_cultura := estado.duplicate(true)
	ciencia_e_cultura["jogadores"] = [_jogador(0, "Jogador", 1000, 20), _jogador(1, "Rival", 10, 10)]
	ciencia_e_cultura["pesquisa"] = {0: {"concluidas": _tecnologias(30)}}
	r = VITORIA.avaliar(ciencia_e_cultura)
	_ok(String(r.get("tipo", "")) == "ciencia", "ciencia vence cultura na mesma rodada")

	var dois_vencedores := estado.duplicate(true)
	dois_vencedores["jogadores"] = [_jogador(0, "Jogador", 1000, 20), _jogador(1, "Rival", 1000, 10)]
	r = VITORIA.avaliar(dois_vencedores)
	_ok(int(r.get("vencedor", -1)) == 0, "empatados na mesma condicao, vence o de menor id")
	_ok(VITORIA.condicao_do_dono(dois_vencedores, 1) == "cultura", "o segundo tambem fechou cultura")

	var so_rival := estado.duplicate(true)
	so_rival["jogadores"] = [_jogador(0, "Jogador", 0, 20), _jogador(1, "Rival", 1000, 10)]
	_ok(int(VITORIA.avaliar(so_rival).get("vencedor", -1)) == 1, "so o rival com condicao vence")
	_ok(VITORIA.condicao_do_dono(so_rival, 0) == "", "e o jogador sem condicao continua vazio")

	var legado_sempre: Dictionary = VITORIA.avaliar(estado)
	_ok(legado_sempre.has("legado"), "o avaliar devolve legado mesmo sem vencedor")
	_ok((legado_sempre["legado"] as Dictionary).size() == 2, "o legado tem uma entrada por jogador")


# ------------------------------------------------------------------ 8: legado

func _conferir_legado() -> void:
	var estado := {
		"turno": 20,
		"jogadores": [_jogador(0, "Jogador", 100, 50), _jogador(1, "Rival", 0, 0)],
		"cidades": [_cidade(0, 3, 7, "Cidade")],
		"unidades": [],
		"pesquisa": {0: {"concluidas": ["a", "b"]}},
	}
	# 100 de cidade + 80 de duas tecnologias + 15 de populacao + 14 de sete casas
	# + 10 de cultura + 10 de ouro = 229.
	_ok(VITORIA.legado_do_dono(estado, 0) == 229, "o legado soma os seis pesos, veio %d" % VITORIA.legado_do_dono(estado, 0))
	_ok(VITORIA.legado_do_dono(estado, 1) == 0, "jogador sem nada tem legado zero")
	_ok(int((VITORIA.legado(estado) as Dictionary)[0]) == 229, "o mapa de legado traz o valor do jogador")
	_ok(int((VITORIA.legado(estado) as Dictionary)[1]) == 0, "o mapa de legado traz o zero do rival")

	var sem_cidade := estado.duplicate(true)
	sem_cidade["cidades"] = []
	_ok(VITORIA.legado_do_dono(sem_cidade, 0) == 100, "sem cidade sobram tecnologia, cultura e ouro, veio %d" % VITORIA.legado_do_dono(sem_cidade, 0))

	var duas_cidades := estado.duplicate(true)
	duas_cidades["cidades"] = [_cidade(0, 3, 7, "A"), _cidade(0, 3, 7, "B")]
	_ok(VITORIA.legado_do_dono(duas_cidades, 0) == 229 + 100 + 15 + 14, "cada cidade soma cidade, populacao e casas")
	_ok(VITORIA.legado_do_dono(duas_cidades, 0) > VITORIA.legado_do_dono(estado, 0), "mais cidade sempre da mais legado")

	var rico := estado.duplicate(true)
	rico["jogadores"] = [_jogador(0, "Jogador", 100, 500), _jogador(1, "Rival", 0, 0)]
	_ok(VITORIA.legado_do_dono(rico, 0) == 229 - 10 + 100, "ouro entra dividido por 5, veio %d" % VITORIA.legado_do_dono(rico, 0))

	var negativo := estado.duplicate(true)
	negativo["jogadores"] = [_jogador(0, "Jogador", -50, -50), _jogador(1, "Rival", 0, 0)]
	_ok(VITORIA.legado_do_dono(negativo, 0) == 229 - 10 - 10, "cultura e ouro negativos contam como zero, veio %d" % VITORIA.legado_do_dono(negativo, 0))

	var casa_sem_lista := {
		"turno": 1,
		"jogadores": [_jogador(0, "Jogador", 0, 0)],
		"cidades": [{"id": 1, "dono": 0, "nome": "Sem casas", "populacao": 1}],
		"unidades": [],
		"pesquisa": {},
	}
	_ok(VITORIA.legado_do_dono(casa_sem_lista, 0) == 105, "cidade sem lista de casas nao quebra a conta, veio %d" % VITORIA.legado_do_dono(casa_sem_lista, 0))

	var monstro := {
		"turno": 3,
		"jogadores": [_jogador(0, "Jogador", 0, 0)],
		"cidades": [
			{"id": 1, "dono": 0, "populacao": 4, "tiles": []},
			{"id": 2, "dono": 1, "populacao": 9, "tiles": []},
			{"id": 3, "dono": 0, "populacao": 0, "tiles": []},
		],
		"unidades": [_unidade(1), _unidade(1)],
		"pesquisa": {},
	}
	_ok(VITORIA.legado_do_dono(monstro, 0) == 220, "so as cidades do dono entram na conta, veio %d" % VITORIA.legado_do_dono(monstro, 0))
	_ok(VITORIA.legado_do_dono(monstro, 1) == 145, "a cidade do rival conta para o rival, veio %d" % VITORIA.legado_do_dono(monstro, 1))
	_ok(not (VITORIA.legado(monstro) as Dictionary).has(9), "dono sem jogador no estado nao aparece no legado")
	_ok(VITORIA.legado_do_dono(monstro, 9) == 0, "dono inexistente tem legado zero")
	_ok(VITORIA.legado(estado).size() == 2, "o legado tem uma chave por jogador do estado")
	_ok(VITORIA.legado({}) == {}, "estado vazio devolve legado vazio")


# ------------------------------------------------------------------ 9: progresso

func _conferir_progresso() -> void:
	var estado := _estado_neutro()
	var p: Dictionary = VITORIA.progresso(estado, 0)
	_ok((p as Dictionary).size() == 3, "o progresso traz as tres condicoes")
	_ok(int(p["ciencia"]["tem"]) == 0, "nenhuma tecnologia no inicio")
	_ok(int(p["ciencia"]["falta"]) == VITORIA.META_DE_CIENCIA, "no inicio faltam as tecnologias da meta")
	_ok(int(p["cultura"]["tem"]) == 20, "a cultura do jogador vem do estado")
	_ok(int(p["cultura"]["falta"]) == 880, "faltam 880 de cultura no inicio")
	_ok(int(p["dominacao"]["tem"]) == 1 + 1, "o rival comeca com uma cidade e uma unidade")
	_ok(int(p["dominacao"]["falta"]) == 2, "e falta zerar as duas para dominar")

	var sem_rival := estado.duplicate(true)
	sem_rival["cidades"] = [_cidade(0)]
	sem_rival["unidades"] = [_unidade(0)]
	p = VITORIA.progresso(sem_rival, 0)
	_ok(int(p["dominacao"]["falta"]) == 0, "sem rival nada falta para dominar")
	_ok(int(p["dominacao"]["tem"]) == 0, "e nao restou nada ao rival")
	_ok(int(VITORIA.progresso(sem_rival, 1)["dominacao"]["tem"]) == 2, "o rival ve a cidade e a unidade do jogador")
	_ok(int(VITORIA.progresso(estado, 42)["ciencia"]["falta"]) == VITORIA.META_DE_CIENCIA, "dono inexistente tem tudo faltando")
	_ok(not VITORIA.progresso(estado, 0).is_empty(), "o progresso nunca volta vazio")
	_ok(int(VITORIA.progresso(estado, 0)["cultura"]["tem"]) != int(VITORIA.progresso(estado, 1)["cultura"]["tem"]), "cada jogador ve a propria cultura")


# ------------------------------------------------------------------ 10: textos

func _conferir_textos() -> void:
	var dominacao: String = VITORIA.texto_do_motivo("dominacao", "Jogador")
	var ciencia: String = VITORIA.texto_do_motivo("ciencia", "Jogador")
	var cultura: String = VITORIA.texto_do_motivo("cultura", "Rival")
	_ok(dominacao.contains("Jogador"), "o texto de dominacao usa o nome recebido")
	_ok(ciencia.contains("Jogador"), "o texto de ciencia usa o nome recebido")
	_ok(cultura.contains("Rival"), "o texto de cultura usa o nome recebido")
	_ok(dominacao.ends_with("."), "o texto de dominacao fecha com ponto")
	_ok(ciencia.ends_with("."), "o texto de ciencia fecha com ponto")
	_ok(cultura.ends_with("."), "o texto de cultura fecha com ponto")
	_ok(not dominacao.contains("  "), "o texto nao tem espaco duplo")
	_ok(not ciencia.contains("  "), "o texto de ciencia nao tem espaco duplo")
	_ok(not cultura.contains("  "), "o texto de cultura nao tem espaco duplo")
	_ok(VITORIA.texto_do_motivo("", "Jogador") == "", "tipo desconhecido devolve texto vazio")
	_ok(VITORIA.texto_do_motivo("dominacao", "") != "", "nome vazio ainda gera frase")
	_ok(not dominacao.contains("dominacao"), "o texto usa acento, nao o identificador seco")
	_ok(VITORIA.nome_do_dono(_estado_neutro(), 1) == "Rival", "nome do dono vem do estado")
	_ok(VITORIA.nome_do_dono(_estado_neutro(), 9) == "Jogador 9", "dono sem cadastro ganha nome de reserva")
	_ok(VITORIA.nome_do_dono({"jogadores": [{"id": 3, "nome": ""}]}, 3) == "Jogador 3", "nome vazio cai no nome de reserva")


# ------------------------------------------------------------------ 11: bordas

func _conferir_bordas() -> void:
	var vazio: Dictionary = VITORIA.avaliar({})
	_ok(not bool(vazio.get("fim", true)), "estado vazio nao fecha")
	_ok(String(vazio.get("tipo", "x")) == "", "estado vazio sem tipo")
	_ok(int(vazio.get("vencedor", 0)) == -1, "estado vazio sem vencedor")
	_ok(String(vazio.get("motivo", "x")) == "", "estado vazio sem motivo")
	_ok((vazio["legado"] as Dictionary).is_empty(), "estado vazio com legado vazio")

	var sem_chaves := {"jogadores": [{"id": 0}]}
	_ok(not bool(VITORIA.avaliar(sem_chaves).get("fim", true)), "estado sem cidades e sem unidades nao fecha sozinho")
	_ok(VITORIA.legado_do_dono(sem_chaves, 0) == 0, "jogador sem nada tem zero")

	var dono_fora := _estado_neutro()
	dono_fora["cidades"] = [_cidade(7, 2, 7, "Fantasma")]
	_ok(VITORIA.legado_do_dono(dono_fora, 0) == 6, "cidade de dono fora do estado nao entra no legado do jogador, veio %d" % VITORIA.legado_do_dono(dono_fora, 0))
	_ok(VITORIA.legado_do_dono(dono_fora, 7) == 124, "mas entra no legado do dono 7, veio %d" % VITORIA.legado_do_dono(dono_fora, 7))

	var jogador_repetido := {
		"jogadores": [{"id": 0, "nome": "A"}, {"id": 0, "nome": "B"}],
		"cidades": [],
		"unidades": [],
	}
	_ok((VITORIA.legado(jogador_repetido) as Dictionary).size() == 1, "id repetido nao duplica o legado")

	var sem_tiles_em_cidade := {
		"jogadores": [{"id": 0, "nome": "A"}],
		"cidades": [{"dono": 0, "populacao": 0, "tiles": []}, {"dono": 0, "populacao": 0}],
		"unidades": [],
	}
	_ok(VITORIA.legado_do_dono(sem_tiles_em_cidade, 0) == 200, "duas cidades sem casas valem 200, veio %d" % VITORIA.legado_do_dono(sem_tiles_em_cidade, 0))

	var pesquisa_quebrada := _estado_neutro()
	pesquisa_quebrada["pesquisa"] = {0: "lixo", 1: {"concluidas": "lixo"}}
	_ok(not bool(VITORIA.avaliar(pesquisa_quebrada).get("fim", true)), "pesquisa malformada nao derruba a avaliacao")
	_ok(int(VITORIA.progresso(pesquisa_quebrada, 0)["ciencia"]["tem"]) == 0, "pesquisa malformada conta zero tecnologia")

	var cidades_quebradas := _estado_neutro()
	cidades_quebradas["cidades"] = ["lixo", 7, {"dono": 0}]
	_ok(not bool(VITORIA.avaliar(cidades_quebradas).get("fim", true)), "cidade malformada nao derruba a avaliacao")


# ------------------------------------------------------------------ 12: integração

# A partida de verdade também passa pelo módulo: estado_partida() tem que trazer fase,
# tipo, legado e progresso, e a vitória por ciência e por cultura tem que fechar pelo
# caminho da simulação, não só pelo dicionário montado à mão.
func _conferir_integracao() -> void:
	var jogo = JOGO.new()
	_ok(bool(jogo.iniciar(20261202, 34, 24)), "a simulação inicia para a prova de integração")
	var inicial: Dictionary = jogo.estado_partida()
	_ok(String(inicial.get("fase", "")) == "jogando", "a partida nova começa jogando")
	_ok(String(inicial.get("motivo", "x")) == "", "partida em andamento não tem motivo")
	_ok(int(inicial.get("vencedor", 0)) == -1, "partida em andamento não tem vencedor")
	_ok((inicial.get("progresso", {}) as Dictionary).has("ciencia"), "o progresso traz ciência")
	_ok((inicial.get("progresso", {}) as Dictionary).has("cultura"), "o progresso traz cultura")
	_ok((inicial.get("progresso", {}) as Dictionary).has("dominacao"), "o progresso traz dominação")
	_ok((inicial.get("legado", {}) as Dictionary).size() == 2, "o legado traz os dois lados")
	_ok(int((inicial.get("legado", {}) as Dictionary).get(0, -1)) >= 0, "o jogador tem legado maior ou igual a zero")

	var resumo: Dictionary = jogo.resumo_de_vitoria()
	_ok(int(resumo.get("legado", -1)) == int((inicial.get("legado", {}) as Dictionary).get(0, -2)),
		"o resumo e o estado de partida contam o mesmo legado")
	_ok(int(resumo.get("legado_rival", -1)) == int((inicial.get("legado", {}) as Dictionary).get(1, -2)),
		"o legado do rival também bate")
	_ok(str(resumo.get("progresso", {})) == str(inicial.get("progresso", {})),
		"o resumo e o estado de partida contam o mesmo progresso")

	# No modelo de influência a cultura acumulada sozinha não fecha a partida: o placar serve
	# para medir a influência sobre cada rival, e a Utopia é que fecha a corrida. O caminho
	# real é fundar a cidade, passar o rival em cultura acumulada e erguer a Utopia nela.
	var culto = JOGO.new()
	culto.iniciar(20261202, 34, 24)
	culto.jogadores[0]["cultura_total"] = VITORIA.CULTURA_PARA_VITORIA
	var por_cultura: Dictionary = culto.estado_partida()
	_ok(String(por_cultura.get("fase", "")) == "jogando",
		"900 de cultura não vence no modelo de influência")
	_ok(not bool(((por_cultura.get("progresso", {}) as Dictionary)["cultura"] as Dictionary)
			.get("utopia", {}).get("concluida", true)),
		"e sem a Utopia a corrida da cultura continua aberta")
	var colono_do_culto: Dictionary = {}
	for u in culto.unidades:
		if String(u.tipo) == "colono" and int(u.dono) == 0:
			colono_do_culto = u
			break
	_ok(not colono_do_culto.is_empty(), "a prova acha o colono do jogador para fundar a cidade")
	culto.executar({"tipo": "fundar", "unidade": int(colono_do_culto.get("id", 0)), "jogador": 0})
	culto.jogadores[0]["cultura_total"] = 750
	culto.jogadores[1]["cultura_total"] = 500
	for cidade_do_culto: Dictionary in culto.cidades:
		if int(cidade_do_culto.get("dono", -1)) == 0:
			var feitos: Array = []
			if cidade_do_culto.get("edificios", []) is Array:
				feitos = cidade_do_culto["edificios"]
			feitos.append(VITORIA.OBRA_DA_UTOPIA)
			cidade_do_culto["edificios"] = feitos
			break
	var dominando: Dictionary = culto.estado_partida()
	_ok(String(dominando.get("fase", "")) == "vitoria",
		"dominante com a Utopia vence pela simulação")
	_ok(String(dominando.get("tipo", "")) == "cultura", "e o tipo é cultura")
	_ok(String(dominando.get("motivo", "")).contains("Utopia"), "e o motivo fala da Utopia")
	_ok(int(dominando.get("vencedor", -1)) == 0, "e o vencedor é o jogador")
	_ok(int((dominando.get("progresso", {}) as Dictionary)["cultura"]["tem"]) == 1,
		"e o progresso conta o rival dominado")

	# Saldo alto não conta para a corrida: é o placar que mede a influência, e o saldo a
	# expansão gasta. Com placar zerado o rival não é dominado, por mais ouro cultural que
	# exista no saldo.
	var so_saldo = JOGO.new()
	so_saldo.iniciar(20261202, 34, 24)
	so_saldo.jogadores[0]["cultura"] = VITORIA.CULTURA_PARA_VITORIA * 2
	so_saldo.jogadores[0]["cultura_total"] = 0
	var com_saldo: Dictionary = so_saldo.estado_partida()
	_ok(String(com_saldo.get("fase", "")) == "jogando", "saldo alto com placar zerado não vence")
	_ok(int((com_saldo.get("progresso", {}) as Dictionary)["cultura"]["tem"]) == 0,
		"e o progresso da cultura conta rival dominado, não o saldo")

	# O placar só cresce: mesmo gastando cultura na expansão, o acumulado não cai.
	var acumulando = JOGO.new()
	acumulando.iniciar(20261202, 34, 24)
	var placar := int(acumulando.jogadores[0].get("cultura_total", 0))
	var subiu := true
	for i in range(5):
		acumulando.avancar_turno()
		var agora := int(acumulando.jogadores[0].get("cultura_total", 0))
		if agora < placar:
			subiu = false
		placar = agora
	_ok(subiu, "o placar de cultura nunca cai de um turno para o outro")
	_ok(placar > 5, "e sobe com o rendimento das cidades, veio %d" % placar)

	# Ciência: todas as tecnologias da árvore carregada.
	var cientista = JOGO.new()
	cientista.iniciar(20261202, 34, 24)
	var todas: Array = cientista.tecnologias.keys()
	cientista.pesquisa[0] = {"concluidas": todas, "atual": "", "acumulado": 0}
	var por_ciencia: Dictionary = cientista.estado_partida()
	_ok(todas.size() == VITORIA.TOTAL_DE_TECNOLOGIAS,
		"a árvore do jogo tem exatamente as %d tecnologias do módulo, veio %d" % [VITORIA.TOTAL_DE_TECNOLOGIAS, todas.size()])
	_ok(String(por_ciencia.get("fase", "")) == "vitoria", "ciência completa vence pela simulação")
	_ok(String(por_ciencia.get("tipo", "")) == "ciencia", "e o tipo é ciência")

	# Dominação: o rival sem cidade e sem unidade.
	var dominador = JOGO.new()
	dominador.iniciar(20261202, 34, 24)
	dominador.cidades = dominador.cidades.filter(func(c): return int(c.dono) != 1)
	dominador.unidades = dominador.unidades.filter(func(u): return int(u.dono) != 1)
	var por_dominacao: Dictionary = dominador.estado_partida()
	_ok(String(por_dominacao.get("fase", "")) == "vitoria", "rival zerado vence pela simulação")
	_ok(String(por_dominacao.get("tipo", "")) == "dominacao", "e o tipo é dominação")
	_ok(String(por_dominacao.get("motivo", "")).contains("dominação"), "e o motivo fala de dominação")

	# O jogador sem nada perde, e a fase não vira vitória.
	var perdido = JOGO.new()
	perdido.iniciar(20261202, 34, 24)
	perdido.cidades = perdido.cidades.filter(func(c): return int(c.dono) != 0)
	perdido.unidades = perdido.unidades.filter(func(u): return int(u.dono) != 0)
	_ok(String(perdido.estado_partida().get("fase", "")) == "derrota", "jogador zerado perde pela simulação")

	# Limite de turnos: quem tem mais Legado leva, para a partida nunca terminar sem
	# vencedor. A partida de teste está viva dos dois lados, só o turno passa do limite.
	var no_limite = JOGO.new()
	no_limite.iniciar(20261202, 34, 24)
	no_limite.turno = JOGO.TURNO_LIMITE + 1
	no_limite.jogadores[0]["ouro"] = 9000
	var limite_a_favor: Dictionary = no_limite.estado_partida()
	_ok(String(limite_a_favor.get("fase", "")) == "vitoria", "no limite de turnos, mais Legado vence")
	_ok(String(limite_a_favor.get("tipo", "")) == "legado", "e o tipo é legado")
	_ok(String(limite_a_favor.get("motivo", "")).contains("Legado"), "e o motivo fala de Legado")
	_ok(int(limite_a_favor.get("vencedor", -1)) == 0, "e o vencedor é quem somou mais")

	var no_limite_atras = JOGO.new()
	no_limite_atras.iniciar(20261202, 34, 24)
	no_limite_atras.turno = JOGO.TURNO_LIMITE + 1
	no_limite_atras.jogadores[1]["ouro"] = 9000
	var limite_contra: Dictionary = no_limite_atras.estado_partida()
	_ok(String(limite_contra.get("fase", "")) == "derrota", "no limite, menos Legado perde")
	_ok(int(limite_contra.get("vencedor", -1)) == 1, "e o vencedor é o outro povo")
	# O motivo nomeia o vencedor pelo nome do povo, como a barra e a cidade já fazem. A prova
	# compara com o nome que a própria partida publica, e não com uma palavra fixa: era assim
	# que o "Rival" escrito à mão sobrevivia aqui depois de sair de todas as telas.
	var nome_do_vencedor: String = no_limite_atras.nome_do_dono(1)
	var motivo_do_limite := String(limite_contra.get("motivo", ""))
	_ok(nome_do_vencedor != "" and motivo_do_limite.begins_with(nome_do_vencedor + " "),
		"e o motivo começa com o nome do vencedor (%s), veio %s" % [nome_do_vencedor, motivo_do_limite])
	_ok(nome_do_vencedor == no_limite_atras.nome_do_povo(no_limite_atras.povo_do_dono(1)),
		"e esse nome é o do povo que ocupa o lugar do outro lado")
	_ok(not motivo_do_limite.to_lower().contains("rival"),
		"o motivo não chama o outro lado de rival: %s" % motivo_do_limite)

	# Estado para o módulo: formato que ele lê, sem objeto de cidade no meio.
	var para_vitoria: Dictionary = dominador.estado_para_vitoria()
	_ok((para_vitoria.get("jogadores", []) as Array).size() == 2, "o retrato de vitória traz os dois jogadores")
	_ok(not bool(VITORIA.avaliar(para_vitoria).get("fim", true)) == false, "o retrato de vitória fecha a avaliação de dominação")
	_ok(String(dominador.estado_partida().get("fase", "")) == "vitoria", "e a simulação concorda")


# ------------------------------------------------------------------ 13: pureza

func _conferir_pureza() -> void:
	var estado := _estado_neutro()
	var antes := str(estado)
	var um: Dictionary = VITORIA.avaliar(estado)
	var dois: Dictionary = VITORIA.avaliar(estado)
	_ok(str(um) == str(dois), "avaliar devolve o mesmo resultado com o mesmo estado")
	_ok(str(estado) == antes, "avaliar nao muta o estado recebido")
	_ok(str(VITORIA.progresso(estado, 0)) == str(VITORIA.progresso(estado, 0)), "progresso e deterministico")
	_ok(str(estado) == antes, "progresso nao muta o estado recebido")
	_ok(VITORIA.legado_do_dono(estado, 0) == VITORIA.legado_do_dono(estado, 0), "legado e deterministico")

	var fonte := FileAccess.get_file_as_string("res://scripts/sim/vitoria.gd")
	_ok(fonte.length() > 1000, "consegui ler o fonte do modulo")
	_ok(not fonte.contains("randi("), "o modulo nao usa randi")
	_ok(not fonte.contains("randf("), "o modulo nao usa randf")
	_ok(not fonte.contains("RandomNumberGenerator"), "o modulo nao cria gerador de numero")
	_ok(not fonte.contains("print("), "o modulo nao imprime")
	_ok(not fonte.contains("Time."), "o modulo nao le relogio")
	_ok(not fonte.contains("get_ticks"), "o modulo nao le ticks")
	_ok(not fonte.contains("preload("), "o modulo nao carrega nenhum outro script")
	_ok(fonte.contains("class_name Vitoria"), "o modulo declara a classe Vitoria")
	_ok(fonte.contains("static func avaliar"), "o modulo expoe avaliar como static")
	_ok(fonte.contains("static func legado"), "o modulo expoe legado como static")
	_ok(fonte.contains("static func progresso"), "o modulo expoe progresso como static")
	_ok(not fonte.contains(String(char(0x2014))), "o fonte nao tem travessao")
	_ok(not fonte.contains("var provas"), "o modulo nao carrega contador de prova")

# ------------------------------------------------------------------ 14: meta de ciencia

func _conferir_meta_de_ciencia() -> void:
	# A meta vem no retrato para a ferramenta de balance medir antes de fixar. Sem a
	# chave, vale a constante do modulo, entao partida antiga continua valendo as 30.
	_ok(VITORIA.meta_de_ciencia({}) == VITORIA.META_DE_CIENCIA, "sem a chave a meta e a constante do modulo")
	_ok(VITORIA.meta_de_ciencia({"meta_ciencia": 0}) == VITORIA.META_DE_CIENCIA, "meta zero cai na constante")
	_ok(VITORIA.meta_de_ciencia({"meta_ciencia": 14}) == 14, "meta 14 vem do retrato")

	var estado := _estado_neutro()
	estado["meta_ciencia"] = 14
	var quatorze := estado.duplicate(true)
	quatorze["pesquisa"] = {0: {"concluidas": _tecnologias(14)}, 1: {"concluidas": []}}
	var r: Dictionary = VITORIA.avaliar(quatorze)
	_ok(bool(r.get("fim", false)), "com meta 14, quatorze tecnologias fecham a partida")
	_ok(String(r.get("tipo", "")) == "ciencia", "e a condicao e ciencia")
	_ok(int(r.get("vencedor", -1)) == 0, "e quem venceu foi quem pesquisou")
	var motivo := String(r.get("motivo", ""))
	_ok(motivo.contains("meta de 14"), "o motivo diz a meta cumprida, veio \"%s\"" % motivo)
	_ok(int(VITORIA.progresso(quatorze, 0)["ciencia"]["falta"]) == 0, "com 14 a falta zera")

	var treze := estado.duplicate(true)
	treze["pesquisa"] = {0: {"concluidas": _tecnologias(13)}, 1: {"concluidas": []}}
	_ok(not bool(VITORIA.avaliar(treze).get("fim", true)), "com 13 ainda nao fecha")
	_ok(int(VITORIA.progresso(treze, 0)["ciencia"]["falta"]) == 1, "e falta 1 tecnologia")

	# Sem a chave no retrato, vale a constante do modulo, que passou a ser 14 na fase 10.
	var padrao := treze.duplicate(true)
	padrao.erase("meta_ciencia")
	_ok(not bool(VITORIA.avaliar(padrao).get("fim", true)), "sem a chave, 13 tecnologias nao vencem")

	var jogo = JOGO.new()
	jogo.iniciar(20261202, 34, 24)
	jogo.meta_de_ciencia = 14
	_ok(int(jogo.estado_para_vitoria().get("meta_ciencia", -1)) == 14, "o retrato leva a meta da partida")
	var sem_meta = JOGO.new()
	sem_meta.iniciar(20261202, 34, 24)
	_ok(int(sem_meta.estado_para_vitoria().get("meta_ciencia", -1)) == 14, "sem alavanca o retrato leva a meta do jogo")


# ------------------------------------------------------------------ 15: fim por falta de cidade

func _sem_colonos(j) -> void:
	j.unidades = j.unidades.filter(func(u): return String(u.tipo) != "colono")


func _conferir_fim_sem_cidade() -> void:
	# Ninguem tem cidade e ninguem pode fundar outra: sem esta regra a partida arrastava
	# ate o turno 301 so para o Legado decidir. A regra vem ligada de fabrica na fase 10;
	# desligar a alavanca e o que faz a partida seguir jogando.
	var jogo = JOGO.new()
	jogo.iniciar(20261202, 34, 24)
	jogo.cidades = []
	_sem_colonos(jogo)
	jogo.fim_imediato_por_legado = false
	var sem_regra: Dictionary = jogo.estado_partida()
	_ok(String(sem_regra.get("fase", "")) == "jogando", "sem a alavanca a partida sem cidade continua jogando")

	jogo.fim_imediato_por_legado = true
	jogo.jogadores[0]["ouro"] = 9000
	var com_regra: Dictionary = jogo.estado_partida()
	_ok(String(com_regra.get("fase", "")) != "jogando", "com a alavanca a partida sem cidade fecha na hora")
	_ok(String(com_regra.get("tipo", "")) == "legado", "e o tipo e legado")
	_ok(int(com_regra.get("vencedor", -1)) == 0, "e quem tem mais Legado leva")
	var motivo := String(com_regra.get("motivo", ""))
	_ok(motivo.contains("nenhum dos dois lados ficou com cidade"),
		"o motivo explica que nao sobrou cidade, veio \"%s\"" % motivo)

	# Colono no mapa adia a regra: ele ainda e uma cidade em potencial. Sem este cuidado a
	# partida fechava no turno 2, antes de qualquer cidade existir.
	var com_colono = JOGO.new()
	com_colono.iniciar(20261202, 34, 24)
	com_colono.fim_imediato_por_legado = true
	com_colono.cidades = []
	_ok(String(com_colono.estado_partida().get("fase", "")) == "jogando",
		"com colono no mapa a regra nao dispara, senao a partida acaba no turno 2")

	# Cidade de um lado tambem adia: ainda da para produzir e virar.
	var com_cidade = JOGO.new()
	com_cidade.iniciar(20261202, 34, 24)
	com_cidade.fim_imediato_por_legado = true
	var colono := {}
	for u in com_cidade.unidades:
		if String(u.tipo) == "colono" and int(u.dono) == 0:
			colono = u
			break
	var fundou: Dictionary = com_cidade.executar({"tipo": "fundar", "unidade": int(colono.id), "jogador": 0})
	_ok(bool(fundou.get("ok", false)), "a prova funda uma cidade para a borda da regra")
	_ok(String(com_cidade.estado_partida().get("fase", "")) == "jogando", "com cidade no mapa a regra nao dispara")

	# Sem a alavanca o limite de turnos continua decidindo do jeito antigo.
	var no_limite = JOGO.new()
	no_limite.iniciar(20261202, 34, 24)
	no_limite.turno = JOGO.TURNO_LIMITE + 1
	no_limite.jogadores[0]["ouro"] = 9000
	var limite: Dictionary = no_limite.estado_partida()
	_ok(String(limite.get("tipo", "")) == "legado", "sem a alavanca, quem decide e o limite de turnos")
	_ok(String(limite.get("motivo", "")).contains("limite de %d turnos" % JOGO.TURNO_LIMITE),
		"e o motivo fala do limite")


# ------------------------------------------------------------------ 16: vitoria por construcao

# Cidade de prova com os edificios dados: a corrida e de cidade, entao a obra mora aqui.
func _cidade_com_obras(dono: int, edificios: Array, numero: int = 0) -> Dictionary:
	var c := _cidade(dono, 2, 7, "Cidade %d do dono %d" % [numero, dono])
	c["id"] = 100 + dono + numero * 10
	c["edificios"] = edificios
	return c


# Estado do modo construcao com as obras que o dono ergueu e, quando ela precisa ser outra,
# a corrida que vale. A corrida vai junto de proposito: prova que depende da constante do
# modulo quebra toda vez que a constante muda, e o conjunto padrao e decisao de balance,
# nao de regra (docs/estudio/52).
func _estado_da_corrida(obras: Array, corrida: Array = []) -> Dictionary:
	var estado := _estado_neutro()
	estado["vitoria_construcao"] = true
	estado["obras_da_corrida"] = corrida if not corrida.is_empty() else obras
	estado["cidades"] = [_cidade_com_obras(0, obras), _cidade_com_obras(1, [])]
	return estado


# Conclui uma cadeia de tecnologias na ordem dada, conferindo que cada requisito ja esta nas
# concluidas antes de a tecnologia entrar. E o estado que a pesquisa real deixa no dono, sem
# gastar os turnos de ciencia da prova: a prova mede o que a era destrava, nao quanto custa
# pesquisa-la. A ordem da lista e a da arvore, entao cada passo e um caminho que o jogo aceita.
func _concluir_caminho(j, dono: int, tecnologias_em_ordem: Array) -> bool:
	if not j.pesquisa.has(dono):
		return false
	var do_dono: Dictionary = j.pesquisa[dono]
	var concluidas: Array = do_dono.get("concluidas", [])
	for tec_bruta in tecnologias_em_ordem:
		var tec := String(tec_bruta)
		if not j.tecnologias.has(tec):
			return false
		for req_bruto in j.tecnologias[tec].get("requer", []):
			if not concluidas.has(String(req_bruto)):
				return false
		if not concluidas.has(tec):
			concluidas.append(tec)
	do_dono["concluidas"] = concluidas
	return true


# Ergue um edificio pelo caminho do painel: o comando entra na fila, o progresso e adiantado ao
# custo e a producao do turno conclui. O atalho evita dezenas de turnos, mas nao pulou a
# disponibilidade nem a conclusao, que e o que a corrida precisa provar que ainda funciona.
func _erguer_pela_producao(j, cidade_id: int, item: String) -> bool:
	var resposta: Dictionary = j.executar({"tipo": "produzir", "cidade": cidade_id,
		"item": item, "jogador": 0})
	if not bool(resposta.get("ok", false)):
		return false
	var c: Dictionary = j.cidade_por_id(cidade_id)
	if c.is_empty():
		return false
	var ficha: Dictionary = j._item_do_catalogo(item, int(c.dono))
	if ficha.is_empty():
		return false
	c["progresso"] = int(ficha.get("custo", 0))
	j._produzir_cidade(c, [])
	var feitos: Array = c.get("edificios", [])
	return feitos.has(item)


func _conferir_construcao() -> void:
	# A chave manda: sem ela a partida e a de tecnologias, que e o que faz arquivo antigo
	# abrir com o mesmo fim que ele tinha.
	_ok(not VITORIA.usa_construcao({}), "sem a chave a partida nao e de construcao")
	_ok(VITORIA.usa_construcao({"vitoria_construcao": true}), "a chave liga a construcao")
	_ok(not VITORIA.usa_construcao({"vitoria_construcao": false}), "a chave desligada desliga")

	# A corrida padrao e a escada cientifica: comeca no predio barato e termina na nave. As
	# duas afirmacoes sao de desenho, e nao de balance: o tamanho do conjunto e o custo da
	# nave podem mudar, a ordem da escada e a peca final, nao.
	var padrao: Array = VITORIA.obras_da_corrida({})
	_ok(padrao.size() == VITORIA.OBRAS_DA_CORRIDA.size(),
			"sem lista a corrida e a padrao, com %d obras" % VITORIA.OBRAS_DA_CORRIDA.size())
	_ok(padrao == VITORIA.OBRAS_DA_CORRIDA, "e a padrao e exatamente a constante do modulo")
	_ok(String(padrao[padrao.size() - 1]) == "nave",
			"a corrida padrao termina na nave, o ultimo degrau: %s" % str(padrao))
	var pedida: Array = VITORIA.obras_da_corrida({"obras_da_corrida": ["universidade"]})
	_ok(pedida == ["universidade"], "a lista pedida substitui a padrao: %s" % str(pedida))
	var repetida: Array = VITORIA.obras_da_corrida({
		"obras_da_corrida": ["universidade", "universidade"]})
	_ok(repetida.size() == 1, "id repetido na lista conta uma vez, veio %d" % repetida.size())
	var com_nome: Array = VITORIA.obras_da_corrida({
		"obras_da_corrida": [{"id": "observatorio", "nome": "Observatório"}]})
	_ok(com_nome == ["observatorio"], "a lista em dicionario com nome tambem vale: %s" % str(com_nome))
	_ok(VITORIA.obras_da_corrida({"obras_da_corrida": []}) == padrao,
			"lista vazia cai na corrida padrao")

	# A contagem e por id unico no conjunto do dono: duas cidades com a mesma obra contam uma.
	var duas_cidades := _estado_da_corrida([], ["universidade", "observatorio"])
	duas_cidades["cidades"] = [
		_cidade_com_obras(0, ["universidade"], 0),
		_cidade_com_obras(0, ["universidade", "observatorio"], 1),
		_cidade_com_obras(1, []),
	]
	var do_dono: Array = VITORIA.obras_do_dono(duas_cidades, 0)
	_ok(do_dono.size() == 2, "duas cidades com a mesma obra contam duas obras distintas, veio %d"
			% do_dono.size())
	_ok(do_dono == ["observatorio", "universidade"], "a lista sai ordenada: %s" % str(do_dono))
	var fora_da_corrida := _estado_da_corrida([], ["universidade"])
	fora_da_corrida["cidades"] = [
		_cidade_com_obras(0, ["monumento", "universidade"], 0), _cidade_com_obras(1, [])]
	_ok(VITORIA.obras_do_dono(fora_da_corrida, 0) == ["universidade"],
			"edificio fora da corrida nao conta como obra")
	_ok(VITORIA.obras_do_dono(duas_cidades, 1).is_empty(), "o rival sem obra nao tem nenhuma")

	# Fecha com o conjunto inteiro, e o motivo cita as obras e o nome de tela.
	var completa := _estado_da_corrida(VITORIA.OBRAS_DA_CORRIDA.duplicate())
	var r: Dictionary = VITORIA.avaliar(completa)
	_ok(bool(r.get("fim", false)), "as obras da corrida fecham a partida")
	_ok(String(r.get("tipo", "")) == "ciencia", "e a condicao e ciencia")
	_ok(int(r.get("vencedor", -1)) == 0, "e vence quem ergueu as obras")
	var motivo := String(r.get("motivo", ""))
	_ok(motivo.contains("obras da corrida"), "o motivo fala da corrida de obras: %s" % motivo)
	# Nome de tela lido da constante, e nao escrito aqui: o conjunto de obras e decisao de
	# balance e muda; o que a prova garante e que o motivo cita o nome e nao o id cru.
	var primeira := String(VITORIA.OBRAS_DA_CORRIDA[0])
	var nome_de_tela := String(VITORIA.NOMES_DAS_OBRAS.get(primeira, primeira))
	_ok(motivo.contains(nome_de_tela),
			"o motivo cita o nome de tela das obras: %s" % motivo)
	_ok(not motivo.contains("tecnologias"), "o motivo nao fala de tecnologias no modo construcao")

	# Tres obras nao fecham, nem com a arvore de tecnologia inteira: e o que separa este modo
	# da contagem de tecnologias, e o que a troca de regra tem de provar.
	var tres := _estado_da_corrida(["universidade", "observatorio", "fabrica"],
			["universidade", "observatorio", "fabrica", "estacao_ferroviaria"])
	tres["pesquisa"] = {0: {"concluidas": _tecnologias(VITORIA.TOTAL_DE_TECNOLOGIAS)},
		1: {"concluidas": []}}
	_ok(not bool(VITORIA.avaliar(tres).get("fim", true)),
			"no modo construcao a arvore inteira de tecnologia nao vence sozinha")
	_ok(VITORIA.condicao_do_dono(tres, 0) == "", "e o dono nao tem condicao fechada")
	var tres_com_meta: Dictionary = tres.duplicate(true)
	tres_com_meta["meta_ciencia"] = 2
	_ok(not bool(VITORIA.avaliar(tres_com_meta).get("fim", true)),
			"nem a meta de tecnologia pedida fecha no modo construcao")

	# O progresso do modo construcao conta obra, e nao tecnologia.
	var progresso: Dictionary = VITORIA.progresso(tres, 0)["ciencia"]
	_ok(bool(progresso.get("construcao", false)), "o progresso do modo construcao se identifica")
	_ok(int(progresso.get("obras", 0)) == 4, "o progresso diz quantas obras a corrida tem")
	_ok(int(progresso.get("tem", -1)) == 3, "e quantas o dono ja ergueu: %d" % int(progresso.get("tem", -1)))
	_ok(int(progresso.get("falta", -1)) == 1, "e quantas faltam: %d" % int(progresso.get("falta", -1)))
	_ok((progresso.get("feitas", []) as Array).size() == 3, "e a lista das feitas vem no progresso")
	_ok(not bool(VITORIA.progresso(_estado_neutro(), 0)["ciencia"].get("construcao", true)),
			"no modo de tecnologias o progresso continua marcado como o antigo")

	# O mesmo estado sem a chave e a partida de sempre: as obras nao vencem, e a meta de
	# tecnologias vence. E a compatibilidade nas duas direcoes.
	var sem_chave := _estado_da_corrida(VITORIA.OBRAS_DA_CORRIDA.duplicate())
	sem_chave.erase("vitoria_construcao")
	_ok(not bool(VITORIA.avaliar(sem_chave).get("fim", true)),
			"sem a chave as obras nao vencem: o modo antigo nao olha edificio")
	var sem_chave_com_meta := sem_chave.duplicate(true)
	sem_chave_com_meta["meta_ciencia"] = 3
	sem_chave_com_meta["pesquisa"] = {0: {"concluidas": _tecnologias(3)}, 1: {"concluidas": []}}
	_ok(bool(VITORIA.avaliar(sem_chave_com_meta).get("fim", false)),
			"e sem a chave a meta de tecnologias continua vencendo")

	# A simulacao passa a regra adiante: config da partida, retrato e corrida resolvida.
	var jogo = JOGO.new()
	_ok(bool(jogo.iniciar(20261202, 34, 24, {"vitoria_construcao": true})),
			"a simulacao inicia no modo construcao")
	_ok(jogo.vitoria_por_construcao, "a partida guarda a regra ligada")
	_ok(jogo.estado_para_vitoria().get("vitoria_construcao", false),
			"o retrato de vitoria leva a regra")
	_ok(jogo.obras_da_corrida().size() == VITORIA.OBRAS_DA_CORRIDA.size(),
			"e a corrida resolvida tem as obras da padrao")
	var retrato_obras: Array = jogo.estado_para_vitoria().get("obras_da_corrida", [])
	_ok(retrato_obras.size() == VITORIA.OBRAS_DA_CORRIDA.size(),
			"o retrato leva as obras da corrida com nome")
	_ok(retrato_obras.size() == VITORIA.OBRAS_DA_CORRIDA.size()
			and String((retrato_obras[0] as Dictionary).get("nome", "")) != "",
			"cada obra do retrato tem nome de tela")
	_ok(jogo.retrato_para_arquivo().get("vitoria_construcao", false),
			"o retrato de arquivo leva a regra, para a partida salva nao trocar de modo")
	var sem_chave_jogo = JOGO.new()
	sem_chave_jogo.iniciar(20261202, 34, 24)
	_ok(not sem_chave_jogo.vitoria_por_construcao, "sem a chave a simulacao nasce no modo de tecnologias")
	_ok(not sem_chave_jogo.retrato_para_arquivo().get("vitoria_construcao", true),
			"e o retrato de arquivo dela diz que a regra esta desligada")

	# Corrida pedida na config: id fora do catalogo nao entra, para a partida nao exigir obra
	# que nao existe.
	var pedido = JOGO.new()
	pedido.iniciar(20261202, 34, 24, {"vitoria_construcao": true,
		"obras_da_vitoria": ["universidade", "nao_existe", "universidade"]})
	_ok(pedido.obras_da_vitoria == ["universidade"],
			"a config da partida perde id fora do catalogo e repetido: %s" % str(pedido.obras_da_vitoria))
	_ok(pedido.obras_da_corrida().size() == 1, "e a corrida passa a ter so a obra pedida")

	# A vitoria fecha pelo caminho real da simulacao, e nao so pelo dicionario montado a mao.
	var vencedor = JOGO.new()
	vencedor.iniciar(20261202, 34, 24, {"vitoria_construcao": true})
	_ok(String(vencedor.estado_partida().get("fase", "")) == "jogando",
			"a partida no modo construcao comeca jogando")
	# A cidade nasce do colono inicial: a corrida e de cidade, e sem fundar nao ha onde erguer.
	var colono_do_jogador: Dictionary = {}
	for u in vencedor.unidades:
		if String(u.tipo) == "colono" and int(u.dono) == 0:
			colono_do_jogador = u
			break
	_ok(not colono_do_jogador.is_empty(), "a prova acha o colono do jogador")
	var fundou: Dictionary = vencedor.executar({"tipo": "fundar",
		"unidade": int(colono_do_jogador.id), "jogador": 0})
	_ok(bool(fundou.get("ok", false)), "a prova funda a cidade do jogador")
	var cidade_do_jogador: Dictionary = {}
	for bruto in vencedor.cidades:
		var c: Dictionary = bruto
		if int(c.get("dono", -1)) == 0:
			cidade_do_jogador = c
			break
	_ok(not cidade_do_jogador.is_empty(), "a prova acha a cidade do jogador")
	var cidade_id := int(cidade_do_jogador.get("id", -1))
	# A era sobe pelo caminho do jogo: primeiro a cadeia classica que libera a biblioteca, a
	# academia e a matematica; depois a cadeia que leva a maquina a vapor, a primeira
	# tecnologia industrial. As tecnologias entram nas concluidas do dono, que e a fonte que
	# era_do_dono() e disponibilidade() leem, e a prova confere os requisitos de cada passo.
	var caminho_classico := ["agricultura", "ceramica", "escrita", "mineracao", "alvenaria",
		"filosofia", "matematica"]
	_ok(_concluir_caminho(vencedor, 0, caminho_classico),
		"a prova conclui a cadeia classica que libera a base e a matematica")
	_ok(String(vencedor.era_do_dono(0)) == "classica",
		"com a cadeia classica o dono ainda esta na era classica, veio \"%s\""
		% String(vencedor.era_do_dono(0)))
	_ok(_erguer_pela_producao(vencedor, cidade_id, "biblioteca"),
		"a biblioteca sai pelo caminho real da producao")
	_ok(_erguer_pela_producao(vencedor, cidade_id, "academia"),
		"a academia sai pelo caminho real da producao")
	var nave_classica: Dictionary = vencedor.disponibilidade(cidade_id, "nave")
	_ok(not bool(nave_classica.pode),
		"com a base pronta e a matematica concluida, a nave ainda nao pode na era classica")
	_ok(String(nave_classica.motivo) == "exige a era Industrial",
		"e o motivo da nave na era classica e a era industrial, veio \"%s\""
		% String(nave_classica.motivo))
	var pedido_cedo: Dictionary = vencedor.executar({"tipo": "produzir", "cidade": cidade_id,
		"item": "nave", "jogador": 0})
	_ok(not bool(pedido_cedo.ok), "o pedido de produzir a nave na era classica e recusado")
	_ok(String(vencedor.cidade_por_id(cidade_id).fila) != "nave",
		"e a nave nao fica na fila depois da recusa por era")
	var caminho_industrial := ["metalurgia", "engenharia", "mecanica", "polvora",
		"maquina_a_vapor"]
	_ok(_concluir_caminho(vencedor, 0, caminho_industrial),
		"a prova conclui a cadeia real que leva a maquina a vapor")
	_ok(String(vencedor.era_do_dono(0)) == "industrial",
		"com a maquina a vapor o dono chega a era industrial, veio \"%s\""
		% String(vencedor.era_do_dono(0)))
	var nave_industrial: Dictionary = vencedor.disponibilidade(cidade_id, "nave")
	_ok(bool(nave_industrial.pode) and String(nave_industrial.motivo) == "",
		"na era industrial, com a base pronta, a nave pode e o motivo fica vazio, veio \"%s\""
		% String(nave_industrial.motivo))
	_ok(_erguer_pela_producao(vencedor, cidade_id, "nave"),
		"a nave fecha a corrida pelo caminho real da producao")
	var por_obras: Dictionary = vencedor.estado_partida()
	_ok(String(por_obras.get("fase", "")) == "vitoria", "as obras da corrida vencem pela simulacao")
	_ok(String(por_obras.get("tipo", "")) == "ciencia", "e o tipo e ciencia")
	_ok(int(por_obras.get("vencedor", -1)) == 0, "e o vencedor e o jogador")
	_ok(String(por_obras.get("motivo", "")).contains("obras da corrida"),
			"e o motivo da simulacao fala da corrida: %s" % String(por_obras.get("motivo", "")))
	# O progresso da simulacao conta as tres obras erguidas, e nao so a lista da corrida.
	_ok(int((vencedor.estado_partida().get("progresso", {}) as Dictionary)["ciencia"]["tem"]) == VITORIA.OBRAS_DA_CORRIDA.size(),
		"o progresso da simulacao conta as obras erguidas")
