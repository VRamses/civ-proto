extends SceneTree
# Prova da camada 1: condicoes de vitoria por dominacao, ciencia e cultura, prioridade
# entre elas, pontuacao de Legado, progresso para o HUD, textos de motivo e pureza do
# modulo. Roda sem tela:
# Godot --headless --path . --script tools/teste_vitoria.gd --quit

const VITORIA := preload("res://scripts/sim/vitoria.gd")
const JOGO := preload("res://scripts/sim/jogo.gd")
const ROTULO := "teste da vitoria"

var provas := 0
var falhas := 0


func _initialize() -> void:
	print("== teste da vitoria ==")
	_conferir_constantes()
	_conferir_dominacao()
	_conferir_ciencia()
	_conferir_cultura()
	_conferir_prioridade()
	_conferir_legado()
	_conferir_progresso()
	_conferir_textos()
	_conferir_bordas()
	_conferir_integracao()
	_conferir_meta_de_ciencia()
	_conferir_fim_sem_cidade()
	_conferir_pureza()
	print("")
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


# Partida de dois jogadores com cidade e unidade de cada lado: ninguem fechou nada.
func _estado_neutro() -> Dictionary:
	return {
		"turno": 10,
		"jogadores": [_jogador(0, "Jogador", 20, 20), _jogador(1, "Rival", 10, 10)],
		"cidades": [_cidade(0, 2, 7, "Cidade do jogador"), _cidade(1, 2, 7, "Cidade do rival")],
		"unidades": [_unidade(0), _unidade(1)],
		"pesquisa": {0: {"concluidas": []}, 1: {"concluidas": []}},
	}


# ------------------------------------------------------------------ 1: constantes

func _conferir_constantes() -> void:
	_ok(VITORIA.TOTAL_DE_TECNOLOGIAS == 30, "a arvore tem 30 tecnologias")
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
	_ok(String(r.get("motivo", "")).contains("30"), "o motivo cita as 30 tecnologias")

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


# ------------------------------------------------------------------ 5: prioridade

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


# ------------------------------------------------------------------ 6: legado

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


# ------------------------------------------------------------------ 7: progresso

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


# ------------------------------------------------------------------ 8: textos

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


# ------------------------------------------------------------------ 9: bordas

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


# ------------------------------------------------------------------ 10: integração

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

	# Cultura acima da meta fecha a partida pelo caminho real da simulação. O placar é a
	# cultura acumulada (cultura_total), e não o saldo (cultura), que a expansão consome.
	var culto = JOGO.new()
	culto.iniciar(20261202, 34, 24)
	culto.jogadores[0]["cultura_total"] = VITORIA.CULTURA_PARA_VITORIA
	var por_cultura: Dictionary = culto.estado_partida()
	_ok(String(por_cultura.get("fase", "")) == "vitoria", "cultura na meta vence pela simulação")
	_ok(String(por_cultura.get("tipo", "")) == "cultura", "e o tipo é cultura")
	_ok(String(por_cultura.get("motivo", "")).contains("cultura"), "e o motivo fala de cultura")
	_ok(int(por_cultura.get("vencedor", -1)) == 0, "e o vencedor é o jogador")

	# Saldo alto com placar baixo não vence: é o saldo que a expansão gasta, então ele não
	# pode ser o número da vitória, senão a barra do HUD anda para trás.
	var so_saldo = JOGO.new()
	so_saldo.iniciar(20261202, 34, 24)
	so_saldo.jogadores[0]["cultura"] = VITORIA.CULTURA_PARA_VITORIA * 2
	so_saldo.jogadores[0]["cultura_total"] = 10
	var com_saldo: Dictionary = so_saldo.estado_partida()
	_ok(String(com_saldo.get("fase", "")) == "jogando", "saldo alto com placar baixo não vence")
	_ok(int((com_saldo.get("progresso", {}) as Dictionary)["cultura"]["tem"]) == 10,
		"e o progresso conta o placar, não o saldo")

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


# ------------------------------------------------------------------ 11: pureza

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

# ------------------------------------------------------------------ 12: meta de ciencia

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


# ------------------------------------------------------------------ 13: fim por falta de cidade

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
