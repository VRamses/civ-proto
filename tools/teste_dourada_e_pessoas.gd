extends SceneTree

# Prova da era dourada e das grandes pessoas dentro da partida: os dois modulos ligados no jogo.gd,
# do gatilho ao numero que o painel le.
# As suites teste_dourada.gd e teste_grandes_pessoas.gd provam os modulos sozinhos, contra as tabelas
# da nota 84. Esta prova nao repete tabela: ela pergunta a partida. A felicidade soma no limiar e
# comeca a era, o ouro e a producao sobem vinte por cento, a cultura e a felicidade ganham um por
# cidade, a era termina, a recarga barra a proxima, o predio e o combate geram ponto, o artista
# comeca a era, o cientista fecha pesquisa e o general da aura de defesa; a assinatura e o retrato
# levam o estado dos dois.
# Sobe partidas pequenas de 24x18 com JOGO.new(): nada de tela, nada de esperar quadro, nenhum
# arquivo escrito. Imprime so ASCII.
# Rodar: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tools/teste_dourada_e_pessoas.gd

const JOGO := preload("res://scripts/sim/jogo.gd")
const DOURADA := preload("res://scripts/sim/dourada.gd")
const GRANDES := preload("res://scripts/sim/grandes_pessoas.gd")

const SEMENTE := 20261213
const LARGURA := 24
const ALTURA := 18
const DONO := 0
const RIVAL := 1
const TOTAL_ESPERADO := 86

var provas := 0
var falhas := 0


func _initialize() -> void:
	print("== teste da era dourada e das grandes pessoas: na partida ==")
	_nascimento()
	_gatilho()
	_efeito()
	_fim_e_recarga()
	_pessoas_por_predio()
	_pessoas_por_maravilha()
	_artista()
	_cientista()
	_general()
	_assinatura()
	_catalogo()
	_retrato()
	quit(0 if _relatorio() else 1)


# ------------------------------------------------------------------ nascimento

func _nascimento() -> void:
	var j = _nova()
	_ok(j.jogadores.size() == 2, "a partida da prova nasce com dois donos")
	_ok(j.douradas.is_empty() and j.grandes.is_empty(),
		"a partida nasce sem era dourada e sem grande pessoa")
	_ok(j.turnos_da_dourada(DONO) == 0, "o dono sem cidade nasce com zero turno de era dourada")
	_ok(not j.dourada_em_curso(DONO), "o dono sem cidade nasce fora de era dourada")
	_ok(j.texto_da_dourada(DONO).is_empty(), "o texto da era dourada e vazio sem era em curso")
	_ok(j.felicidade_do_imperio(DONO) == -1, "dono sem cidade nao tem felicidade de imperio")


# ------------------------------------------------------------------ gatilho da felicidade

func _gatilho() -> void:
	var j = _nova()
	var id := _fundar(j, DONO)
	_edificar(j, id, ["templo", "aqueduto", "catedral"])
	var felicidade: int = j.felicidade_da_cidade(id)
	_ok(felicidade >= DOURADA.limiar(0),
		"a capital da prova chega ao limiar da primeira era dourada",
		"felicidade %d contra limiar %d" % [felicidade, DOURADA.limiar(0)])
	_ok(j.felicidade_do_imperio(DONO) == felicidade,
		"a felicidade do imperio e a soma das cidades do dono")
	_ok(not j.dourada_em_curso(DONO), "a era dourada nao comeca no mesmo turno em que a cidade nasce")
	j.avancar_turno()
	_ok(j.dourada_em_curso(DONO), "a era dourada comeca no fim do turno em que o limiar foi atingido")
	_ok(j.turnos_da_dourada(DONO) == DOURADA.TURNOS,
		"a era dourada comeca com dez turnos inteiros",
		"veio %d" % j.turnos_da_dourada(DONO))
	_ok(j.eras_douradas_do_dono(DONO) == 1, "o dono conta uma era dourada na vida")
	_ok(j.texto_da_dourada(DONO) == DOURADA.texto_do_aviso(DOURADA.TURNOS),
		"o texto da era dourada sai do modulo, com os turnos que faltam")


# ------------------------------------------------------------------ efeito no turno

func _efeito() -> void:
	var j = _nova()
	var id := _fundar(j, DONO)
	# Cidade grande e com mercado de proposito: com cidade de tamanho um o ganho de vinte por cento
	# cai no piso e vira zero, e a prova do "rende mais" nao diria nada.
	_edificar(j, id, ["templo", "aqueduto", "catedral", "domo", "mercado", "oficina"])
	var ficha: Dictionary = j.cidade_por_id(id)
	if not ficha.is_empty():
		ficha["populacao"] = 6
	j.avancar_turno()
	if not j.dourada_em_curso(DONO):
		# Sem era em curso nao ha numero para comparar, e a prova falha dizendo isso.
		_ok(false, "a era dourada da prova de efeito nao comecou")
		return
	# O numero sem a era e o mesmo rendimento lido com o estado zerado e devolvido em seguida: e a
	# unica forma de comparar as duas contas no mesmo turno, com o mesmo mapa e a mesma cidade.
	var estado: Dictionary = j._estado_da_dourada(DONO)
	var guardado := int(estado["turnos"])
	estado["turnos"] = 0
	var sem: Dictionary = j.rendimento(DONO)
	var felicidade_sem: int = j.felicidade_da_cidade(id)
	var producao_sem: int = j.producao_efetiva(id)
	estado["turnos"] = guardado
	var com: Dictionary = j.rendimento(DONO)

	_ok(int(com.ouro) == DOURADA.rendimento_com_dourada(int(sem.ouro), "ouro", true),
		"o ouro da era dourada e o ouro sem ela mais vinte por cento",
		"sem %d, com %d" % [int(sem.ouro), int(com.ouro)])
	_ok(int(com.ouro) > int(sem.ouro), "a era dourada rende mais ouro do que o turno sem ela")
	_ok(int(com.cultura) == int(sem.cultura) + DOURADA.bonus_plano("cultura", true),
		"a cultura da era dourada ganha um ponto por cidade",
		"sem %d, com %d" % [int(sem.cultura), int(com.cultura)])
	_ok(int(com.ciencia) == int(sem.ciencia), "a era dourada nao mexe na ciencia")
	_ok(j.felicidade_da_cidade(id) == felicidade_sem + DOURADA.bonus_plano("felicidade", true),
		"a cidade ganha um ponto de felicidade na era dourada")
	_ok(int(j._partes_da_felicidade(id).get("dourada", 0)) == DOURADA.bonus_plano("felicidade", true),
		"o painel da cidade mostra a felicidade da era dourada como parcela propria")
	_ok(j.producao_efetiva(id) >= DOURADA.rendimento_com_dourada(producao_sem, "producao", true),
		"a producao da cidade sobe pelo menos vinte por cento na era dourada",
		"sem %d, com %d" % [producao_sem, j.producao_efetiva(id)])
	_ok(j.producao_efetiva(id) > producao_sem, "a era dourada rende mais producao por cidade")


# ------------------------------------------------------------------ fim e recarga

func _fim_e_recarga() -> void:
	var j = _nova()
	var id := _fundar(j, DONO)
	# Prédios que levam a felicidade acima do limiar da SEGUNDA era dourada (onze): sem isso a prova
	# da recarga nao diria nada, porque a era nunca voltaria por falta de felicidade.
	_edificar(j, id, ["templo", "aqueduto", "catedral", "domo", "hospital"])
	j.avancar_turno()
	if not j.dourada_em_curso(DONO):
		_ok(false, "a era dourada da prova de fim nao comecou")
		return
	while j.turnos_da_dourada(DONO) > DOURADA.TURNOS_DE_AVISO:
		j.avancar_turno()
	_ok(j.texto_da_dourada(DONO).contains("termina em"),
		"o aviso da era dourada aparece nos ultimos tres turnos",
		"texto: %s" % j.texto_da_dourada(DONO))
	while j.turnos_da_dourada(DONO) > 0:
		j.avancar_turno()
	_ok(j.turnos_da_dourada(DONO) == 0, "a era dourada termina depois dos dez turnos")
	_ok(not j.dourada_em_curso(DONO), "o dono sai da era dourada quando ela termina")
	_ok(j.texto_da_dourada(DONO).is_empty(), "o texto da era dourada volta a ser vazio no fim")
	_ok(j.eras_douradas_do_dono(DONO) == 1, "a era que terminou continua contada na vida do dono")
	j.avancar_turno()
	_ok(not j.dourada_em_curso(DONO), "a recarga barra a era dourada no turno seguinte ao fim")
	# A recarga e de quinze turnos: com um a menos que isso, a era ainda nao pode ter voltado, mesmo
	# com a felicidade acima do limiar da segunda.
	for _i in range(DOURADA.INTERVALO_MINIMO - 2):
		j.avancar_turno()
	_ok(not j.dourada_em_curso(DONO), "a era dourada nao volta antes da recarga de quinze turnos")


# ------------------------------------------------------------------ grandes pessoas por predio

func _pessoas_por_predio() -> void:
	var j = _nova()
	var id := _fundar(j, DONO)
	_edificar(j, id, ["monumento"])
	j.avancar_turno()
	_ok(int(j.pontos_de_grande_pessoa(DONO).get("artista", 0)) > 0,
		"o monumento de pe gera ponto de artista no turno",
		"pontos: %d" % int(j.pontos_de_grande_pessoa(DONO).get("artista", 0)))
	_ok(j.grandes_pessoas_disponiveis(DONO).is_empty(),
		"um turno de predio nao faz nascer ninguem: o limiar e sessenta")
	j._somar_pontos_de_pessoas(DONO, {"artista": GRANDES.limiar(0)}, [])
	var maos: Array = j.grandes_pessoas_disponiveis(DONO)
	_ok(maos.size() == 1, "o pintor nasce quando o ponto de artista cruza o limiar",
		"na mao: %d" % maos.size())
	_ok(not maos.is_empty() and String(maos[0].get("tipo", "")) == "artista",
		"quem nasce do ponto de cultura e o artista")
	_ok(int(j.grandes_pessoas_disponiveis(DONO).size()) == 1
		and int(j.pontos_de_grande_pessoa(DONO).get("artista", 0)) == 0,
		"o ponto gasto no nascimento volta a zero")
	j._somar_pontos_de_pessoas(DONO, {"cientista": GRANDES.limiar(0)}, [])
	_ok(j.grandes_pessoas_disponiveis(DONO).size() == 2,
		"o cientista nasce pelo ponto de ciencia, na mesma mao do artista")
	_ok(j.texto_das_grandes_pessoas(DONO).contains("grande artista"),
		"o resumo da tela nomeia a pessoa que espera uso")
	# O limiar dobra a cada pessoa do mesmo tipo: com uma artista nascida, o proximo precisa de 120.
	j._somar_pontos_de_pessoas(DONO, {"artista": GRANDES.limiar(0)}, [])
	_ok(j.grandes_pessoas_disponiveis(DONO).size() == 2,
		"a segunda artista nao nasce com o limiar da primeira: ele dobrou")
	j._somar_pontos_de_pessoas(DONO, {"artista": GRANDES.limiar(0)}, [])
	_ok(j.grandes_pessoas_disponiveis(DONO).size() == 3,
		"a segunda artista nasce ao cruzar o limiar dobrado")


# ------------------------------------------------------------------ ponto por maravilha

# Esta seção existe por um defeito de verdade: `_fichas_da_cidade` lia a lista do mundo de maravilha
# como se fosse lista de id, e a entrada é dicionário `{id, dono, cidade, turno}`. Toda cidade com
# obra erguida estourava na hora de contar ponto de grande pessoa, e o erro só apareceu no medidor de
# 200 turnos, porque nenhuma prova anterior tinha cidade com maravilha e grande pessoa ao mesmo tempo.
func _pessoas_por_maravilha() -> void:
	var j = _nova()
	var id := _fundar(j, DONO)
	var cidade: Dictionary = {}
	for c in j.cidades:
		if int(c.get("id", -1)) == id:
			cidade = c
	_ok(not cidade.is_empty(), "a cidade da prova da maravilha existe na lista do mundo")
	var antes: Dictionary = j._pontos_de_grandes_do_dono(DONO)
	# A entrada entra direto na lista do mundo, sem passar pela fila de produção: a prova é do leitor
	# do ponto, e erguer a obra de 350 custaria vinte turnos para provar a mesma linha.
	j.maravilhas.append({"id": "maquina_antikythera", "dono": DONO, "cidade": id, "turno": 1})
	var fichas: Dictionary = j._fichas_da_cidade(cidade)
	var obras: Array = fichas.get("maravilhas", [])
	_ok(obras.size() == 1, "a cidade com obra erguida entrega a ficha da maravilha",
		"fichas de obra: %d" % obras.size())
	_ok(not obras.is_empty() and Dictionary(obras[0]).has("rendimento"),
		"a ficha da maravilha tem a mesma chave de rendimento que a do edificio")
	var depois: Dictionary = j._pontos_de_grandes_do_dono(DONO)
	_ok(int(depois.get("cientista", 0)) == int(antes.get("cientista", 0)) + 1,
		"a maquina de antikythera rende um ponto de cientista por turno",
		"antes %d, depois %d" % [int(antes.get("cientista", 0)), int(depois.get("cientista", 0))])
	j.avancar_turno()
	_ok(int(j.pontos_de_grande_pessoa(DONO).get("cientista", 0)) > 0,
		"o turno inteiro soma o ponto da maravilha sem estourar a contagem",
		"pontos: %d" % int(j.pontos_de_grande_pessoa(DONO).get("cientista", 0)))


# ------------------------------------------------------------------ uso do artista

func _artista() -> void:
	var j = _nova()
	var id := _fundar(j, DONO)
	_edificar(j, id, ["monumento"])
	_ok(j.texto_da_dourada(DONO).is_empty(), "o dono da prova do artista comeca sem era dourada")
	j._somar_pontos_de_pessoas(DONO, {"artista": GRANDES.limiar(0)}, [])
	var resposta: Dictionary = j.executar({"tipo": "usar_grande_pessoa", "jogador": DONO, "pessoa": "artista"})
	_ok(bool(resposta.get("ok", false)), "usar o grande artista e aceito pelo comando")
	_ok(String(resposta.get("tipo", "")) == "artista", "o comando diz qual pessoa usou")
	_ok(j.dourada_em_curso(DONO) and j.turnos_da_dourada(DONO) == DOURADA.TURNOS,
		"o grande artista comeca uma era dourada de dez turnos na hora")
	_ok(j.eras_douradas_do_dono(DONO) == 1, "a era do artista entra na conta de eras do dono")
	_ok(j.grandes_pessoas_disponiveis(DONO).is_empty(), "o artista sai da mao depois de usar")
	var vazio: Dictionary = j.executar({"tipo": "usar_grande_pessoa", "jogador": DONO})
	_ok(not bool(vazio.get("ok", false))
		and String(vazio.get("motivo", "")) == "nenhuma grande pessoa disponivel",
		"usar sem ninguem na mao e recusado com o motivo do jogo")


# ------------------------------------------------------------------ uso do cientista

func _cientista() -> void:
	var j = _nova()
	var id := _fundar(j, DONO)
	_edificar(j, id, ["biblioteca"])
	var tecnologia := _tecnologia_mais_cara(j, DONO)
	if tecnologia == "":
		_ok(false, "o catalogo da prova do cientista nao tem tecnologia")
		return
	var ciencia := int(j.rendimento(DONO).get("ciencia", 0))
	var custo: int = j.custo_pesquisa(tecnologia, DONO)
	j.pesquisa[DONO]["atual"] = tecnologia
	j.pesquisa[DONO]["acumulado"] = 0
	_ok(int(j.pesquisa[DONO].get("acumulado", -1)) == 0, "a pesquisa do dono comeca zerada na prova")
	j._somar_pontos_de_pessoas(DONO, {"cientista": GRANDES.limiar(0)}, [])
	var resposta: Dictionary = j.executar({"tipo": "usar_grande_pessoa", "jogador": DONO})
	_ok(bool(resposta.get("ok", false)) and String(resposta.get("tipo", "")) == "cientista",
		"usar sem tipo pega o grande cientista que esta na mao")
	_ok(custo > GRANDES.CIENTISTA_TURNOS_DE_CIENCIA * ciencia,
		"a tecnologia mais cara do catalogo nao fecha com a ciencia do cientista")
	_ok(int(j.pesquisa[DONO].get("acumulado", 0)) == GRANDES.CIENTISTA_TURNOS_DE_CIENCIA * ciencia,
		"o cientista soma seis turnos da ciencia do imperio na pesquisa",
		"acumulado %d, ciencia %d" % [int(j.pesquisa[DONO].get("acumulado", 0)), ciencia])
	_ok(not j.pesquisa[DONO].get("concluidas", []).has(tecnologia),
		"a tecnologia nao fecha quando a ciencia extra nao chega ao custo")
	_ok(j.grandes_pessoas_disponiveis(DONO).is_empty(), "o cientista sai da mao depois de usar")


# ------------------------------------------------------------------ general e aura

func _general() -> void:
	var j = _nova()
	var id := _fundar(j, DONO)
	var capital: Dictionary = j.cidade_por_id(id)
	if capital.is_empty():
		_ok(false, "a prova do general nao conseguiu a capital")
		return
	var casa: Vector2i = capital.tile
	var perto: int = j._criar_unidade(DONO, "guerreiro", casa, 2)
	var longe: int = j._criar_unidade(DONO, "guerreiro", _casa_longe(j, casa), 2)
	j._somar_pontos_do_general(DONO, GRANDES.limiar(0))
	_ok(j.generais_do_dono(DONO).size() == 1, "o general nasce ao cruzar o limiar de experiencia")
	_ok(int(j._estado_das_pessoas(DONO)["nascidos"].get("general", 0)) == 1,
		"o general entra na conta de nascidos do tipo")
	_ok(j.grandes_pessoas_disponiveis(DONO).is_empty(), "o general nao entra na mao: ele fica no mapa")
	var da_aura := _forca(j, perto)
	var guardados: Array = j.grandes[DONO]["generais"]
	j.grandes[DONO]["generais"] = []
	var sem_aura := _forca(j, perto)
	j.grandes[DONO]["generais"] = guardados
	_ok(sem_aura > 0, "a peca de terra da prova tem forca de defesa propria")
	_ok(da_aura == roundi(float(sem_aura) * (1.0 + float(GRANDES.GENERAL_FORCA_PCT) / 100.0)),
		"a peca de terra perto do general se defende quinze por cento melhor",
		"com aura %d, sem aura %d" % [da_aura, sem_aura])
	var longe_com := _forca(j, longe)
	j.grandes[DONO]["generais"] = []
	var longe_sem := _forca(j, longe)
	j.grandes[DONO]["generais"] = guardados
	_ok(longe_com == longe_sem, "a peca longe do general nao recebe a aura")
	j._somar_pontos_do_general(DONO, GRANDES.limiar(1) - 1)
	_ok(j.generais_do_dono(DONO).size() == 1, "o segundo general nao nasce antes do limiar dobrado")
	j._somar_pontos_do_general(DONO, 1)
	_ok(j.generais_do_dono(DONO).size() == 2, "o segundo general nasce ao cruzar o limiar dobrado")


# ------------------------------------------------------------------ assinatura

func _assinatura() -> void:
	var j = _nova()
	var limpa: String = j.assinatura()
	_ok(not limpa.contains("d0:") and not limpa.contains("g0:"),
		"a partida sem era dourada e sem grande pessoa nao assina nenhuma das duas linhas")
	var id := _fundar(j, DONO)
	j._comecar_dourada(DONO, [])
	var com_era: String = j.assinatura()
	_ok(com_era.contains("d0:"), "a era dourada entra na assinatura da partida")
	j._somar_pontos_do_general(DONO, GRANDES.limiar(0))
	var com_pessoa: String = j.assinatura()
	_ok(com_pessoa.contains("g0:"), "a grande pessoa entra na assinatura da partida")
	_ok(com_pessoa != com_era and com_era != limpa,
		"era dourada e grande pessoa mudam a assinatura, cada uma na sua linha")
	var outra = _nova()
	var espelho: String = outra.assinatura()
	_ok(espelho == limpa, "duas partidas com a mesma semente assinam igual")


# ------------------------------------------------------------------ catalogo da tela

# A tela das grandes pessoas lê o catálogo da simulação, e não uma cópia no HUD: as provas daqui
# medem a forma que a placa desenha (id, nome, estado, efeito) sem abrir a tela.
func _catalogo() -> void:
	var j = _nova()
	_fundar(j, DONO)
	var vazio: Dictionary = j.catalogo_de_pessoas(DONO)
	_ok(String(vazio.get("titulo", "")) == "Grandes pessoas",
		"o catalogo da tela de grandes pessoas tem titulo proprio")
	var secoes_vazias: Array = vazio.get("secoes", [])
	_ok(secoes_vazias.size() == 1, "sem ninguem na mao o catalogo tem uma secao so",
		"secoes: %d" % secoes_vazias.size())
	var primeiro: Dictionary = {}
	if not secoes_vazias.is_empty():
		var itens_vazios: Array = Dictionary(secoes_vazias[0]).get("itens", [])
		if not itens_vazios.is_empty():
			primeiro = Dictionary(itens_vazios[0])
	_ok(String(primeiro.get("estado", "")) == "bloqueada"
		and not String(primeiro.get("motivo", "")).is_empty(),
		"sem grande pessoa o item da secao vem bloqueado e com o motivo escrito")
	_ok(String(vazio.get("saldo", "")).contains("artista 0/%d" % GRANDES.limiar(0)),
		"o saldo da tela mostra o ponto de cada tipo contra o limiar",
		"saldo: " + String(vazio.get("saldo", "")))
	_ok(String(vazio.get("rodape", "")).contains("Esc fecha"),
		"o rodape do catalogo ensina a sair da tela")
	j._somar_pontos_de_pessoas(DONO, {"artista": GRANDES.limiar(0)}, [])
	var com_artista: Dictionary = j.catalogo_de_pessoas(DONO)
	var secoes_com: Array = com_artista.get("secoes", [])
	var artista: Dictionary = {}
	if not secoes_com.is_empty():
		var itens_com: Array = Dictionary(secoes_com[0]).get("itens", [])
		if not itens_com.is_empty():
			artista = Dictionary(itens_com[0])
	_ok(String(artista.get("id", "")) == "artista" and String(artista.get("estado", "")) == "livre",
		"a grande pessoa na mao entra no catalogo como item livre, com o tipo no id")
	_ok(String(artista.get("efeito", "")).contains("era dourada"),
		"o efeito do artista na tela diz que ele comeca uma era dourada")
	var usou: Dictionary = j.executar({
		"tipo": "usar_grande_pessoa", "jogador": DONO, "pessoa": "artista"})
	_ok(bool(usou.get("ok", false)), "o id do catalogo usa a grande pessoa pelo comando",
		String(usou.get("motivo", "")))
	_ok(j.grandes_pessoas_disponiveis(DONO).is_empty() and j.turnos_da_dourada(DONO) > 0,
		"usar o artista pelo catalogo gasta a pessoa e comeca a era dourada")
	j._somar_pontos_do_general(DONO, GRANDES.limiar(0))
	var com_general: Dictionary = j.catalogo_de_pessoas(DONO)
	var secoes_do_general: Array = com_general.get("secoes", [])
	var no_mapa: Dictionary = {}
	if secoes_do_general.size() > 1:
		var itens_mapa: Array = Dictionary(secoes_do_general[1]).get("itens", [])
		if not itens_mapa.is_empty():
			no_mapa = Dictionary(itens_mapa[0])
	_ok(String(no_mapa.get("motivo", "")) == "fica no mapa",
		"o general aparece na secao do mapa e nao se usa")
	_ok(String(com_general.get("saldo", "")).contains("Dourada"),
		"com era dourada em curso o saldo da tela mostra a barra dela")


# ------------------------------------------------------------------ retrato

func _retrato() -> void:
	var j = _nova()
	var id := _fundar(j, DONO)
	j._comecar_dourada(DONO, [])
	j._somar_pontos_do_general(DONO, GRANDES.limiar(0))
	j._somar_pontos_de_pessoas(DONO, {"artista": GRANDES.limiar(0)}, [])
	var retrato: Dictionary = j.retrato()
	retrato["largura"] = LARGURA
	retrato["altura"] = ALTURA
	var douradas: Dictionary = retrato.get("douradas", {})
	_ok(douradas.has("0"), "o retrato guarda a era dourada por dono em chave de texto")
	_ok(retrato.has("grandes") and Dictionary(retrato.get("grandes", {})).has("0"),
		"o retrato guarda as grandes pessoas por dono")
	var carregado = JOGO.new()
	_ok(bool(carregado.carregar_retrato(retrato)), "o retrato com era dourada e grande pessoa carrega")
	_ok(carregado.turnos_da_dourada(DONO) == j.turnos_da_dourada(DONO),
		"carregar a partida devolve a era dourada com os turnos que faltavam")
	_ok(carregado.grandes_pessoas_disponiveis(DONO).size()
		== j.grandes_pessoas_disponiveis(DONO).size(),
		"carregar a partida devolve a grande pessoa que esperava uso")
	_ok(carregado.generais_do_dono(DONO).size() == j.generais_do_dono(DONO).size(),
		"carregar a partida devolve o general que dava aura")
	_ok(carregado.assinatura() == j.assinatura(), "a partida carregada assina igual a original")


# ------------------------------------------------------------------ apoio

func _nova():
	var j = JOGO.new()
	var iniciou: bool = j.iniciar(SEMENTE, LARGURA, ALTURA)
	if not iniciou:
		print("FALHOU a partida de %dx%d da prova nao iniciou" % [LARGURA, ALTURA])
	return j


func _fundar(j, dono: int) -> int:
	var colono: Dictionary = {}
	for bruto in j.unidades:
		var unidade: Dictionary = bruto
		if String(unidade.get("tipo", "")) == "colono" and int(unidade.get("dono", -1)) == dono:
			colono = unidade
			break
	if colono.is_empty():
		return -1
	var casa: Vector2i = colono.tile
	var resposta: Dictionary = j.executar({"tipo": "fundar", "unidade": int(colono.id), "jogador": dono})
	if not bool(resposta.get("ok", false)):
		return -1
	var c: Dictionary = j.cidade_no_tile(casa)
	if c.is_empty():
		return -1
	return int(c.id)


# Predio erguido direto na ficha da cidade: a fila custaria dezenas de turnos e o que esta prova mede
# e o efeito de um predio de pe, nao o caminho da producao, que teste_cidade ja cobre.
func _edificar(j, cidade_id: int, ids: Array) -> void:
	var c: Dictionary = j.cidade_por_id(cidade_id)
	if c.is_empty():
		return
	var eds: Array = c.get("edificios", [])
	for bruto in ids:
		var ed := String(bruto)
		if not eds.has(ed):
			eds.append(ed)
	c["edificios"] = eds


# A tecnologia mais cara do catalogo para o dono: a ciencia extra do cientista nao pode fechar uma
# tecnologia sem querer, senao a prova do acumulado mediria outra coisa.
func _tecnologia_mais_cara(j, dono: int) -> String:
	var melhor := ""
	var maior := -1
	for chave in j.tecnologias.keys():
		var tec := String(chave)
		var custo: int = j.custo_pesquisa(tec, dono)
		if custo > maior:
			maior = custo
			melhor = tec
	return melhor


# Casa passavel de terra a mais de duas casas da capital, para a peca que fica fora da aura do
# general. A mais proxima serve: peca longe demais poderia sair do mapa util do dono.
func _casa_longe(j, centro: Vector2i) -> Vector2i:
	var escolhida := centro
	var melhor := -1
	for y in range(ALTURA):
		for x in range(LARGURA):
			var casa := Vector2i(x, y)
			if not bool(j.mapa.existe(casa)) or not bool(j.mapa.passavel(casa)):
				continue
			if not j.cidade_no_tile(casa).is_empty():
				continue
			var distancia: int = j._distancia_hex(centro, casa)
			if distancia <= GRANDES.GENERAL_RAIO:
				continue
			if melhor < 0 or distancia < melhor:
				melhor = distancia
				escolhida = casa
	return escolhida


func _unidade(j, id_unidade: int) -> Dictionary:
	for bruto in j.unidades:
		var unidade: Dictionary = bruto
		if int(unidade.get("id", -1)) == id_unidade:
			return unidade
	return {}


func _forca(j, id_unidade: int) -> int:
	var unidade := _unidade(j, id_unidade)
	if unidade.is_empty():
		return -1
	return j._forca_de_defesa(unidade)


func _ok(condicao: bool, frase: String, motivo: String = "") -> void:
	provas += 1
	if condicao:
		print("ok    %s" % frase)
	else:
		falhas += 1
		print("FALHOU %s%s" % [frase, (" (" + motivo + ")") if not motivo.is_empty() else ""])


func _relatorio() -> bool:
	print("provas: %d | falhas: %d" % [provas, falhas])
	if provas != TOTAL_ESPERADO:
		print("FALHOU: a suite rodou %d provas, esperava %d; alguma prova saiu do fluxo" % [provas, TOTAL_ESPERADO])
		return false
	if falhas == 0:
		print("DOURADA E PESSOAS OK: %d provas" % provas)
		return true
	print("FALHOU: %d de %d provas" % [falhas, provas])
	return false
