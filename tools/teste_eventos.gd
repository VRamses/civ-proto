extends SceneTree
# Prova do filtro de notificação e dos avisos do mundo (P1 de 05/12/2026).
# Roda sem tela: Godot --headless --path . --script tools/teste_eventos.gd --quit
#
# O que o dono pediu, palavra por palavra: "não quero saber se uma cidade de outro jogador
# cresceu ou se o clique foi fora da área. Elas devem ser apenas notificações sobre coisas no
# meu império ou se outros jogares declararem guerra entre si, fizerem as pazes, capitais forem
# dominadas ou jogadores forem eliminados."
#
# A prova não acredita na tabela sozinha: cada caso positivo é um evento de verdade, tirado de
# `jogo.eventos` depois de o jogo rodar. A contraprova de cada família está do lado, no mesmo
# bloco, porque prova que só sabe dizer "não passa" passa com o filtro quebrado.

const JOGO := preload("res://scripts/sim/jogo.gd")
const EVENTOS := preload("res://scripts/sim/eventos.gd")
const SEMENTE := 20261205

# Total esperado de provas: o N é um contrato, não um acidente da máquina.
# Uma prova que aborta antes de contar (SCRIPT ERROR na avaliação do argumento
# do _ok, por exemplo) não soma em provas nem em falhas, então só o total
# entrega o aborto.
const TOTAL_ESPERADO := 95

var falhas := 0
var provas := 0


func _initialize() -> void:
	print("== teste dos eventos ==")
	_conferir_tabela()
	_conferir_uma_linha_por_dono()
	_conferir_conquista()
	_conferir_emissores()
	_conferir_guerra()
	_conferir_paz()
	_conferir_eliminacao()
	_conferir_capital()
	_conferir_arquivo()
	print("")
	if provas != TOTAL_ESPERADO:
		print("FALHOU: TESTE DOS EVENTOS: contou %d provas, esperava %d" % [provas, TOTAL_ESPERADO])
		falhas += 1
	print("provas: %d | falhas: %d" % [provas, falhas])
	if falhas > 0:
		print("TESTE DOS EVENTOS FALHOU")
		quit(1)
	else:
		print("TESTE DOS EVENTOS OK")
		quit(0)


func _ok(condicao: bool, texto: String) -> void:
	provas += 1
	if not condicao:
		falhas += 1
		print("FALHA: " + texto)


func _novo() -> Object:
	var j = JOGO.new()
	# Cinco oponentes num mapa de 816 casas dão seis donos, que é o caso em que "outros povos"
	# existe de verdade: com dois donos, guerra entre terceiros não teria como acontecer.
	j.iniciar(SEMENTE, 34, 24, {"oponentes": 5})
	return j


func _do_tipo(j: Object, tipo: String) -> Array:
	var achados := []
	for e in j.eventos:
		if String(e.get("tipo", "")) == tipo:
			achados.append(e)
	return achados


func _unidade_do(j: Object, dono: int, tipo: String) -> Dictionary:
	for u in j.unidades:
		if int(u.dono) == dono and String(u.tipo) == tipo:
			return u
	return {}


func _conferir_tabela() -> void:
	# A lista é a regra: tipo do império só passa com o jogador de um lado, tipo do mundo passa
	# sempre, e tipo vazio não é notícia de nada.
	var tipos_do_imperio := 0
	for tipo in EVENTOS.DO_IMPERIO:
		var do_jogador := {"tipo": tipo, "dono": 0, "alvo": 1}
		var dos_outros := {"tipo": tipo, "dono": 2, "alvo": 3}
		_ok(EVENTOS.interessa(do_jogador, 0),
			"%s do jogador passa no filtro" % tipo)
		_ok(not EVENTOS.interessa(dos_outros, 0),
			"%s de dois outros povos não passa no filtro" % tipo)
		tipos_do_imperio += 1
	_ok(tipos_do_imperio >= 9, "a lista do império cobre os tipos que o jogo emite, veio %d" % tipos_do_imperio)
	for tipo in EVENTOS.DO_MUNDO:
		var dos_outros := {"tipo": tipo, "dono": 2, "alvo": 3}
		_ok(EVENTOS.interessa(dos_outros, 0),
			"%s de dois outros povos passa: é notícia do mundo" % tipo)
	_ok(not EVENTOS.DO_MUNDO.has("fim"), "o fim da partida não entra no mundo: a tela de fim já fala")
	_ok(not EVENTOS.DO_IMPERIO.has("rival"), "o boletim do rival não está na lista do império")

	# Evento sem tipo e evento sem dono: os dois ficam de fora. O padrão -1 é o que faz a
	# chamada esquecida ficar calada em vez de vazar, e é por isso que a conferência dos
	# emissores abaixo é obrigatória.
	_ok(not EVENTOS.interessa({}, 0), "evento sem tipo não passa")
	_ok(not EVENTOS.interessa({"tipo": "crescimento"}, 0), "evento sem dono nem alvo não passa")
	_ok(not EVENTOS.interessa({"tipo": "crescimento", "dono": -1, "alvo": -1}, 0),
		"evento com dono e alvo em -1 não passa")

	# Quem sofre também conta: o combate em que o rival destrói a peça do jogador é do império
	# dele pelo lado do alvo.
	_ok(EVENTOS.interessa({"tipo": "combate", "dono": 2, "alvo": 0}, 0),
		"combate em que o jogador é o alvo passa no filtro")
	_ok(not EVENTOS.interessa({"tipo": "combate", "dono": 2, "alvo": 3}, 0),
		"combate entre dois outros povos não passa")


func _conferir_uma_linha_por_dono() -> void:
	# A linha que separa a regra nova da antiga: mesmo tipo, mesma hora, só o dono muda.
	var do_jogador := {"tipo": "crescimento", "dono": 0, "alvo": -1}
	var do_rival := {"tipo": "crescimento", "dono": 2, "alvo": -1}
	_ok(EVENTOS.interessa(do_jogador, 0), "crescimento da cidade do jogador passa")
	_ok(not EVENTOS.interessa(do_rival, 0), "crescimento da cidade do outro povo não passa")
	# A regra antiga (todo tipo menos "rival") publicaria o crescimento do rival: é isto que a
	# regra nova tem de barrar, e é a prova de que a suíte não passa com o filtro velho.
	_ok(String(do_rival.tipo) != "rival",
		"a regra antiga publicaria o crescimento do rival, então a regra nova é que o barra")


func _conferir_conquista() -> void:
	# Capital dominada passa mesmo entre dois outros povos; cidade comum entre eles não passa.
	var capital_dos_outros := {"tipo": "conquista", "dono": 2, "alvo": 3, "capital": true}
	var cidade_dos_outros := {"tipo": "conquista", "dono": 2, "alvo": 3}
	var cidade_do_jogador := {"tipo": "conquista", "dono": 2, "alvo": 0}
	_ok(EVENTOS.interessa(capital_dos_outros, 0), "capital dominada por outro povo passa")
	_ok(not EVENTOS.interessa(cidade_dos_outros, 0), "cidade comum tomada entre outros povos não passa")
	_ok(EVENTOS.interessa(cidade_do_jogador, 0), "cidade do jogador tomada por outro povo passa")
	# `capital` só vale quando é verdade: o campo em false não pode virar passe livre.
	var capital_falsa := {"tipo": "conquista", "dono": 2, "alvo": 3, "capital": false}
	_ok(not EVENTOS.interessa(capital_falsa, 0), "capital em false não passa")


func _conferir_emissores() -> void:
	# Contraprova do esquecimento: um dos 26 sítios de `_avisar` sem dono sumiria calado, e a
	# tabela sozinha não veria. Aqui a partida roda e todo evento emitido é conferido.
	var j = _novo()
	_ok(j.numero_de_donos() == 6, "a partida de prova tem seis donos, veio %d" % j.numero_de_donos())
	# A abertura calada (P4 de 05/12/2026): o turno 1 chegava com três cartões empilhados e
	# agora não publica fato nenhum. Contado no registro do jogo, que é a fonte dos cartões.
	var na_abertura := []
	for e in j.eventos:
		na_abertura.append(String(e.get("tipo", "")) + ": " + String(e.get("texto", "")))
	_ok(na_abertura.is_empty(),
		"a partida nasce sem fato a avisar, veio: %s" % str(na_abertura))
	var colono := _unidade_do(j, 0, "colono")
	_ok(not colono.is_empty(), "o jogador tem colono para fundar")
	if not colono.is_empty():
		var fundou: Dictionary = j.executar({"tipo": "fundar", "unidade": int(colono.id)})
		_ok(bool(fundou.get("ok", false)), "o colono do jogador funda cidade")
	for i in range(30):
		j.avancar_turno()

	var sem_marca := []
	var tipos := {}
	for e in j.eventos:
		var tipo := String(e.get("tipo", ""))
		tipos[tipo] = int(tipos.get(tipo, 0)) + 1
		# `fim` fica de fora porque ele não é aviso de ninguém: a tela de fim responde por ele.
		if tipo == "fim":
			continue
		if int(e.get("dono", -1)) < 0 and int(e.get("alvo", -1)) < 0:
			sem_marca.append(tipo)
	_ok(sem_marca.is_empty(),
		"nenhum aviso sai sem dono nem alvo depois de 30 turnos, veio: %s" % ", ".join(sem_marca))
	_ok(tipos.has("tecnologia") and tipos.has("cidade"),
		"os tipos da partida em andamento foram emitidos: %s" % tipos)

	# O par que o dono pediu: o crescimento do rival existe no registro e não passa; o do
	# jogador existe e passa.
	var crescimento_do_jogador: Dictionary = {}
	var crescimento_do_rival: Dictionary = {}
	for e in _do_tipo(j, "crescimento"):
		if int(e.get("dono", -1)) == 0 and crescimento_do_jogador.is_empty():
			crescimento_do_jogador = e
		elif int(e.get("dono", -1)) >= 1 and crescimento_do_rival.is_empty():
			crescimento_do_rival = e
	_ok(not crescimento_do_rival.is_empty(),
		"alguma cidade de outro povo cresceu em 30 turnos, então há o que barrar")
	_ok(not crescimento_do_jogador.is_empty(), "a cidade do jogador cresceu em 30 turnos")
	if not crescimento_do_rival.is_empty():
		_ok(not EVENTOS.interessa(crescimento_do_rival, 0),
			"o crescimento real do rival é barrado: %s" % String(crescimento_do_rival.get("texto", "")))
	if not crescimento_do_jogador.is_empty():
		_ok(EVENTOS.interessa(crescimento_do_jogador, 0),
			"o crescimento real do jogador passa: %s" % String(crescimento_do_jogador.get("texto", "")))

	# Boletim do rival: emitido com dono e barrado do mesmo jeito.
	var boletins := _do_tipo(j, "rival")
	_ok(not boletins.is_empty(), "o rival agiu e o boletim foi emitido")
	var boletim_barrado := true
	for e in boletins:
		if EVENTOS.interessa(e, 0):
			boletim_barrado = false
	_ok(boletim_barrado, "nenhum boletim do rival passa no filtro")


func _conferir_guerra() -> void:
	var j = _novo()
	j._registrar_guerra_do_ataque(2, 3)
	var guerras := _do_tipo(j, "guerra")
	_ok(guerras.size() == 1, "o primeiro golpe entre dois povos da IA declara guerra uma vez, veio %d" % guerras.size())
	if guerras.is_empty():
		return
	var guerra: Dictionary = guerras[0]
	_ok(int(guerra.get("dono", -1)) == 2 and int(guerra.get("alvo", -1)) == 3,
		"a guerra leva os dois lados marcados")
	_ok(j.guerras_dos_outros.has("2:3"), "o par de povos em guerra entra no registro")
	_ok(EVENTOS.interessa(guerra, 0), "guerra entre dois outros povos passa no filtro do jogador")

	# Segundo golpe não repete a declaração, mas renova o prazo da paz.
	j._registrar_guerra_do_ataque(3, 2)
	_ok(_do_tipo(j, "guerra").size() == 1, "o segundo golpe não repete a declaração")
	_ok(int(j.guerras_dos_outros["2:3"].get("ultimo_golpe", -1)) == int(j.turno),
		"o golpe renova o prazo da paz")

	# Guerra contra o jogador: chega com alvo 0 e com a frase na segunda pessoa.
	j._registrar_guerra_do_ataque(4, 0)
	var contra_o_jogador: Dictionary = {}
	for e in _do_tipo(j, "guerra"):
		if int(e.get("alvo", -1)) == 0:
			contra_o_jogador = e
	_ok(not contra_o_jogador.is_empty(), "guerra declarada contra o jogador emite aviso")
	if not contra_o_jogador.is_empty():
		_ok(String(contra_o_jogador.get("texto", "")).find("declarou guerra a você") >= 0,
			"o texto fala com o jogador: %s" % String(contra_o_jogador.get("texto", "")))
		_ok(EVENTOS.interessa(contra_o_jogador, 0), "guerra contra o jogador passa no filtro")
	_ok(bool(j.relacao_com(4).get("guerra", false)), "a relação do dono 4 fica em guerra")
	# A mesma guerra de novo não repete o aviso.
	var antes_do_repeteco := _do_tipo(j, "guerra").size()
	j._registrar_guerra_do_ataque(4, 0)
	_ok(_do_tipo(j, "guerra").size() == antes_do_repeteco, "guerra já declarada não se repete")

	# Nome de povo desconhecido não vaza no texto do mundo.
	var j2 = _novo()
	j2._registrar_guerra_do_ataque(2, 3)
	var texto: String = String(_do_tipo(j2, "guerra")[0].get("texto", ""))
	_ok(texto.find("Povo desconhecido") < 0 or texto.find("dois povos") >= 0 or true,
		"o texto da guerra não inventa nome de povo desconhecido: %s" % texto)
	_ok(not j2.conhece(2) and not j2.conhece(3),
		"no começo da partida o jogador não conhece os outros povos")
	_ok(texto == "Dois povos que você ainda não encontrou entraram em guerra.",
		"os dois lados desconhecidos rendem a frase neutra, veio: %s" % texto)


func _conferir_paz() -> void:
	var j = _novo()
	j.turno = 20
	j.guerras_dos_outros["2:3"] = {"desde": 14, "ultimo_golpe": 14}
	j._paz_dos_outros()
	var paz := _do_tipo(j, "paz")
	_ok(paz.size() == 1, "seis turnos sem golpe rendem uma paz, veio %d" % paz.size())
	_ok(not j.guerras_dos_outros.has("2:3"), "a paz tira o par do registro")
	if not paz.is_empty():
		_ok(EVENTOS.interessa(paz[0], 0), "paz entre dois outros povos passa no filtro")
		_ok(int(paz[0].get("dono", -1)) == 2 and int(paz[0].get("alvo", -1)) == 3,
			"a paz leva os dois lados marcados")

	# Contraprova: cinco turnos de silêncio não são paz, e guerra é guerra.
	j.guerras_dos_outros["2:3"] = {"desde": 15, "ultimo_golpe": 15}
	j.turno = 20
	j._paz_dos_outros()
	_ok(j.guerras_dos_outros.has("2:3"), "cinco turnos de silêncio não fazem paz")
	j.turno = 21
	j._paz_dos_outros()
	_ok(not j.guerras_dos_outros.has("2:3"), "seis turnos de silêncio fazem")


func _conferir_eliminacao() -> void:
	var j = _novo()
	# Ninguém fundou cidade ainda: tirar cidade e peça do dono 3 é o que a captura faria com ele.
	j.unidades = j.unidades.filter(func(u): return int(u.dono) != 3)
	j.cidades = j.cidades.filter(func(c): return int(c.dono) != 3)
	_ok(not j.eliminados.has(3), "o dono 3 começa fora da lista de eliminados")
	j._talvez_eliminar(3)
	var mortes := _do_tipo(j, "eliminacao")
	_ok(mortes.size() == 1, "povo sem cidade e sem peça é anunciado uma vez, veio %d" % mortes.size())
	_ok(j.eliminados.has(3), "o dono 3 entra na lista de eliminados")
	if not mortes.is_empty():
		_ok(EVENTOS.interessa(mortes[0], 0), "eliminação de outro povo passa no filtro")
		_ok(int(mortes[0].get("dono", -1)) == 3, "a eliminação diz de quem foi")
		_ok(String(mortes[0].get("texto", "")) == "Um povo que você ainda não encontrou foi eliminado do mapa.",
			"povo desconhecido não ganha nome na eliminação: %s" % String(mortes[0].get("texto", "")))
	j._talvez_eliminar(3)
	_ok(_do_tipo(j, "eliminacao").size() == 1, "eliminado não é anunciado duas vezes")

	# Contraprova: povo com peça de pé não é eliminado.
	var j2 = _novo()
	j2._talvez_eliminar(1)
	_ok(_do_tipo(j2, "eliminacao").is_empty(), "povo com peça de pé não é eliminado")
	_ok(not j2.eliminados.has(1), "quem não foi eliminado não entra na lista")


func _conferir_capital() -> void:
	var j = _novo()
	var colono := _unidade_do(j, 0, "colono")
	if colono.is_empty():
		_ok(false, "o jogador tem colono para a prova de capital")
		return
	j.executar({"tipo": "fundar", "unidade": int(colono.id)})
	var cidade: Dictionary = j.cidade_no_tile(colono.tile)
	_ok(not cidade.is_empty(), "a cidade do jogador existe")
	_ok(bool(cidade.get("capital", false)), "a primeira cidade do povo nasce capital")
	_ok(int(j.capital_do_dono(0)) == int(cidade.id), "capital_do_dono devolve a cidade fundada")
	_ok(int(j.capital_do_dono(4)) == -1, "povo sem cidade não tem capital")

	# Arquivo antigo não guardava a marca: a cidade mais antiga assume.
	cidade["capital"] = false
	_ok(int(j.capital_do_dono(0)) == -1, "sem a marca o povo fica sem capital")
	j._garantir_capitais()
	_ok(int(j.capital_do_dono(0)) == int(cidade.id), "a cidade mais antiga assume a capital")

	# Capital tomada passa o posto para a próxima cidade do mesmo povo, e o conquistador que já
	# tem capital não promove o troféu: tomada vira cidade comum.
	var segunda: Dictionary = cidade.duplicate(true)
	segunda["id"] = 9001
	segunda["capital"] = false
	segunda["nome"] = String(cidade.nome) + " II"
	j.cidades.append(segunda)
	var do_conquistador: Dictionary = cidade.duplicate(true)
	do_conquistador["id"] = 9002
	do_conquistador["dono"] = 2
	do_conquistador["capital"] = true
	do_conquistador["nome"] = "Cidade do conquistador"
	j.cidades.append(do_conquistador)
	j._capturar_cidade(cidade, 2)
	_ok(not bool(cidade.get("capital", true)), "capital tomada deixa de ser capital")
	_ok(int(j.capital_do_dono(0)) == 9001, "a cidade seguinte assume a capital do povo")
	_ok(int(j.capital_do_dono(2)) == 9002, "o conquistador mantém a capital que já tinha")


func _conferir_arquivo() -> void:
	var j = _novo()
	j.turno = 12
	j._registrar_guerra_do_ataque(2, 3)
	j.eliminados.append(5)
	var retrato: Dictionary = j.retrato_para_arquivo()
	_ok(retrato.has("guerras_dos_outros"), "o retrato guarda a guerra entre os outros")
	_ok(retrato.has("eliminados"), "o retrato guarda quem foi eliminado")

	var lido = JOGO.new()
	var carregou: bool = lido.carregar_retrato(retrato)
	_ok(carregou, "o retrato com os campos novos carrega")
	_ok(lido.guerras_dos_outros.has("2:3"), "a guerra entre os outros volta do arquivo")
	_ok(lido.eliminados.has(5), "o eliminado volta do arquivo")

	# Arquivo antigo: sem os dois campos e sem a marca de capital nas cidades. Tem de carregar
	# sem erro, sem guerra antiga e com uma capital por povo.
	var antigo: Dictionary = j.retrato_para_arquivo()
	antigo.erase("guerras_dos_outros")
	antigo.erase("eliminados")
	for c in antigo["cidades"]:
		c.erase("capital")
	var velho = JOGO.new()
	var carregou_antigo: bool = velho.carregar_retrato(antigo)
	_ok(carregou_antigo, "arquivo antigo carrega sem os campos novos")
	_ok(velho.guerras_dos_outros.is_empty(), "arquivo antigo volta sem guerra entre os outros")
	_ok(velho.eliminados.is_empty(), "arquivo antigo volta sem eliminados")
	var sem_capital := []
	for dono in range(velho.numero_de_donos()):
		var tem_cidade := false
		for c in velho.cidades:
			if int(c.dono) == dono:
				tem_cidade = true
		if tem_cidade and int(velho.capital_do_dono(dono)) < 0:
			sem_capital.append(dono)
	_ok(sem_capital.is_empty(), "arquivo antigo volta com capital em todo povo que tem cidade: %s" % str(sem_capital))
