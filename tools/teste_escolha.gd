extends SceneTree
# Prova da tela de Partida nova (T17): a escolha de nação, de líder e das adversárias.
#
# A tela não tinha suíte própria, e por isso a coluna das adversárias ficou dois dias com as
# oito linhas sem nome: só a caixa e o emblema, sem dizer qual nação o jogador estava marcando.
# Esta suíte fecha esse buraco com medida, não com impressão.
#
# O que é provado aqui, com número:
#   1. o catálogo que a tela recebe: 8 nações, 2 líderes em cada, 16 ids de líder distintos;
#   2. toda linha de adversária escreve o nome da nação, e o nome cabe na largura do rótulo,
#      medido com a fonte do tema e não a olho;
#   3. a nação do jogador sai da lista: linha desabilitada, caixa escrita "eu", clique não marca;
#   4. marcar e desmarcar mexem no estado, na caixa e na nota com o número de jogadores;
#   5. o teto vem do mapa: 5 adversárias no normal, 3 no pequeno, e o excesso é cortado;
#   6. a coluna de líderes mostra os dois da nação, com nome, título e eixo preenchidos;
#   7. o resumo cabe na linha em todas as oito nações;
#   8. Começar entrega o pedido inteiro no sinal, e Esc emite voltar;
#   9. nenhum cartão de líder corta texto nas oito nações: a altura do rótulo cabe as duas
#      linhas do autowrap e o Label desenha todas as linhas que o texto ocupa.
#  10. a regra da partida (vitória por obras) nasce ligada, o clique desliga e religa, a nota
#      acompanha as duas posições e o pedido leva as opções; reabrir a tela volta ao padrão.
#  11. o cartão tem altura para as nove linhas de nação (Sortear e oito povos) e o bloco de
#      dificuldade cabe abaixo da última sem encostar nela, no divisor ou no rodapé; a altura
#      do cartão ainda cabe na altura lógica mínima que a escala da interface garante.
#
# O que NÃO é provado aqui: acerto de mouse e ordem de Tab. Esses moram na bateria com janela
# (--autotest), que clica de verdade; aqui o clique é o sinal `pressed`, que é o que o botão
# emite depois do acerto, então o que se prova é a ligação e o efeito, não a hitbox.
#
# Uso:
#   Godot --headless --path . --script res://tools/teste_escolha.gd --quit
#
# Sai com 0 quando todas as provas passam e 1 quando alguma falha.

const ESCOLHA := preload("res://scripts/ui/escolha_de_partida.gd")
const ESCALA := preload("res://scripts/ui/escala.gd")
const SIM := preload("res://scripts/sim/jogo.gd")
const VITORIA := preload("res://scripts/sim/vitoria.gd")
const IA_RIVAL := preload("res://scripts/sim/ia_rival.gd")
const RETRATO := preload("res://scripts/ui/retrato.gd")
const T := preload("res://scripts/ui/tokens.gd")

const SEMENTE := 147011
const NAOES := 8
const LIDERES_POR_NAO := 2
const LIDERES := NAOES * LIDERES_POR_NAO
# Teto por mapa, lido de Jogo.maximo_de_donos sobre as medidas de TAMANHOS_DE_MAPA:
# 24x18 = 432 casas < 700, então 4 donos e 3 adversárias; 34x24 = 816 e 44x30 = 1320
# ficam com MAX_JOGADORES = 6, então 5 adversárias.
const TETO_NORMAL := 5
const TETO_PEQUENO := 3

# Total esperado de provas: o N é um contrato, não um acidente da máquina.
# Uma prova que aborta antes de contar (SCRIPT ERROR na avaliação do argumento
# do _ok, por exemplo) não soma em provas nem em falhas, então só o total
# entrega o aborto.
const TOTAL_ESPERADO := 344

var provas := 0
var falhas := 0
var _pedidos: Array = []
var _voltas := 0


func _initialize() -> void:
	_rodar.call_deferred()


func _rodar() -> void:
	await process_frame
	var povos := _conferir_catalogo()
	_conferir_nomes_das_adversarias(povos)
	_conferir_escolha_e_lideres(povos)
	_conferir_teto(povos)
	_conferir_resumo_e_pedido(povos)
	_conferir_cartoes(povos)
	_conferir_encaixe(povos)
	_conferir_previa_do_sorteio(povos)
	if provas != TOTAL_ESPERADO:
		print("FALHOU: ESCOLHA: contou %d provas, esperava %d" % [provas, TOTAL_ESPERADO])
		falhas += 1
	print("provas: %d | falhas: %d" % [provas, falhas])
	quit(0 if falhas == 0 else 1)


# ------------------------------------------------------------------ o catálogo


func _conferir_catalogo() -> Array:
	var j = SIM.new()
	var povos: Array = j.povos_para_escolha()
	_ok(povos.size() == NAOES, "o catálogo traz %d nações, achou %d" % [NAOES, povos.size()])
	var ids_de_lider := {}
	for p in povos:
		var povo: Dictionary = p
		var nome := String(povo.get("nome", ""))
		var lideres: Array = povo.get("lideres", [])
		_ok(lideres.size() == LIDERES_POR_NAO,
				"%s tem %d líderes, achou %d" % [nome, LIDERES_POR_NAO, lideres.size()])
		_ok(String(povo.get("cor", "")) != "" and String(povo.get("emblema", "")) != "",
				"%s traz cor e emblema para a linha" % nome)
		_ok(String(povo.get("exclusiva", "")) != "", "%s traz a unidade exclusiva" % nome)
		for l in lideres:
			var lider: Dictionary = l
			var id := String(lider.get("id", ""))
			ids_de_lider[id] = true
			_ok(id != "" and String(lider.get("titulo", "")) != "",
					"o líder de %s tem id e título" % nome)
			var eixos = lider.get("eixos", {})
			_ok(eixos is Dictionary and (eixos as Dictionary).size() == 8,
					"o líder %s declara os oito eixos" % id)
	_ok(ids_de_lider.size() == LIDERES,
			"os %d líderes do catálogo têm id distinto, achou %d" % [LIDERES, ids_de_lider.size()])
	return povos


# ------------------------------------------------------------------ as adversárias


func _tela(povos: Array):
	var camada := CanvasLayer.new()
	camada.name = "EscolhaDaProva"
	camada.layer = 7
	get_root().add_child(camada)
	var tela = ESCOLHA.new()
	camada.add_child(tela)
	tela.mostrar(povos, SEMENTE)
	return tela


func _rotulo_de(b: Button, nome: String) -> String:
	var l: Label = b.get_node_or_null(nome) as Label
	return "" if l == null else String(l.text)


func _cabe(b: Button, nome: String) -> bool:
	return _cabe_rotulo(b.get_node_or_null(nome) as Label)


func _cabe_rotulo(l: Label) -> bool:
	if l == null:
		return false
	var fonte := l.get_theme_font("font")
	var tamanho := l.get_theme_font_size("font_size")
	var largura: float = fonte.get_string_size(String(l.text), HORIZONTAL_ALIGNMENT_LEFT, -1,
		tamanho).x
	return largura <= l.size.x + 0.5


func _conferir_nomes_das_adversarias(povos: Array) -> void:
	var tela = _tela(povos)
	_ok(tela.em_exibicao(), "a tela de partida nova monta e aparece")
	_ok(tela.botao_da_nacao(0) != null and _rotulo_de(tela.botao_da_nacao(0), "Rotulo")
			.ends_with("Sortear pela semente"),
			"a primeira linha de nação é o sorteio pela semente")
	_ok(tela.botao_da_nacao(NAOES) != null and tela.botao_da_nacao(NAOES + 1) == null,
			"a coluna de nações tem o sorteio mais %d nações" % NAOES)
	# A coluna da direita é de slots de jogador, um por vaga, e não uma lista de nações: é a
	# regra que o dono pediu, com o slot humano separado das vagas de IA.
	_ok(tela.botao_da_adversaria(5) != null and tela.botao_da_adversaria(6) == null,
			"a coluna de jogadores tem os seis slots")
	_ok(tela.slots().size() == 6, "a tela guarda seis slots, achou %d" % tela.slots().size())
	_ok(tela.slot_ativo() == 0, "a tela abre com o slot 1 ativo, achou %d" % tela.slot_ativo())
	var proprio: Button = tela.botao_da_adversaria(0)
	_ok(_rotulo_de(proprio, "Rotulo") == "Sortear pela semente",
			"o slot 1 escreve o sorteio enquanto a nação não foi escolhida: %s"
			% _rotulo_de(proprio, "Rotulo"))
	_ok(_rotulo_de(proprio, "Estado") == "VOCÊ", "o slot 1 se identifica como o seu")
	_ok(not proprio.disabled, "o slot 1 sempre pode ser escolhido")
	# O mapa normal abre com as cinco vagas ocupadas: chegar ao mapa sem oponente exigiria
	# apagar todas, e a partida não começa sem uma.
	_ok(tela.oponentes().size() == TETO_NORMAL,
			"a tela abre com as %d vagas do mapa ocupadas, achou %d"
			% [TETO_NORMAL, tela.oponentes().size()])
	var vistos := {}
	for i in range(1, TETO_NORMAL + 1):
		var b: Button = tela.botao_da_adversaria(i)
		var escrito := _rotulo_de(b, "Rotulo")
		_ok(escrito != "" and escrito != "Vaga livre",
				"o slot %d escreve a nação que o ocupa: %s" % [i + 1, escrito])
		_ok(_rotulo_de(b, "Estado") == "IA", "o slot %d se identifica como IA" % (i + 1))
		_ok(_cabe(b, "Rotulo"),
				"o nome %s cabe nos %.0f px do rótulo do slot"
				% [escrito, (b.get_node("Rotulo") as Label).size.x])
		_ok(String(b.get_meta("rotulo", "")).begins_with("%d " % (i + 1)),
				"o texto de foco do slot %d começa pelo número da vaga: %s"
				% [i + 1, String(b.get_meta("rotulo", ""))])
		_ok(b.get_node_or_null("Numero") != null and b.get_node_or_null("Estado") != null,
				"o slot %d traz número e estado" % (i + 1))
		vistos[escrito] = true
	_ok(vistos.size() == TETO_NORMAL,
			"as %d vagas têm nações distintas, achou %d" % [TETO_NORMAL, vistos.size()])
	# A nação do jogador sai da coluna das vagas.
	var ultima := String((povos[NAOES - 1] as Dictionary).get("id", ""))
	tela.botao_da_nacao(NAOES).pressed.emit()
	_ok(tela.povo() == ultima, "o slot 1 recebe a nação escolhida: %s" % tela.povo())
	_ok(tela.slots()[0] == ultima, "e o slot 1 guarda o id dela: %s" % str(tela.slots()))
	_ok(not tela.oponentes().has(ultima),
			"a nação do jogador não fica também numa vaga de IA")
	for i in NAOES:
		var b: Button = tela.botao_da_nacao(i + 1)
		_ok(_cabe(b, "Rotulo"), "o nome da nação %d cabe no rótulo da coluna esquerda" % i)
	tela.esconder()
	_ok(not tela.em_exibicao(), "esconder tira a tela da exibição")



# ------------------------------------------------------------------ escolha e líderes


func _conferir_escolha_e_lideres(povos: Array) -> void:
	var tela = _tela(povos)
	# A vaga de IA se escolhe pelo slot: clicar no slot 2 aponta a coluna das nações para ele.
	var vaga: Button = tela.botao_da_adversaria(1)
	var ocupante := _rotulo_de(vaga, "Rotulo")
	vaga.pressed.emit()
	_ok(tela.slot_ativo() == 1, "clicar no slot 2 faz dele o slot ativo, achou %d" % tela.slot_ativo())
	_ok(_rotulo_de(vaga, "Rotulo") == ocupante,
			"apontar o slot 2 não troca a nação dele: %s" % _rotulo_de(vaga, "Rotulo"))
	var terceira := String((povos[2] as Dictionary).get("id", ""))
	tela.botao_da_nacao(3).pressed.emit()
	_ok(tela.slots()[1] == terceira, "a nação da linha 3 senta no slot 2: %s" % str(tela.slots()))
	_ok(tela.oponentes().has(terceira), "e entra na lista que a partida recebe")
	_ok(_rotulo_de(tela.botao_da_adversaria(1), "Rotulo") != ocupante,
			"o slot 2 passa a escrever a nação nova: %s" % _rotulo_de(tela.botao_da_adversaria(1), "Rotulo"))
	# A linha de sorteio, com vaga de IA ativa, fecha a vaga.
	tela.botao_da_nacao(0).pressed.emit()
	_ok(tela.slots()[1] == "" and tela.oponentes().size() == TETO_NORMAL - 1,
			"a linha de sorteio fecha a vaga de IA: %s" % str(tela.slots()))
	_ok(_rotulo_de(tela.botao_da_adversaria(1), "Rotulo") == "Vaga livre",
			"a vaga fechada escreve Vaga livre")
	# Escolher a nação para você passa pelo slot 1.
	tela.botao_da_adversaria(0).pressed.emit()
	tela.botao_da_nacao(1).pressed.emit()
	_ok(tela.slots()[0] == tela.povo() and tela.povo() != "",
			"a sua nação ocupa o slot 1: %s" % str(tela.slots()))
	# A nação sua não senta numa vaga de IA, e a tela diz o motivo.
	var sua := tela.povo()
	tela.botao_da_adversaria(1).pressed.emit()
	var linha_sua: Button = null
	for i in NAOES:
		var b: Button = tela.botao_da_nacao(i + 1)
		if String(b.get_meta("id", "")) == sua:
			linha_sua = b
	_ok(linha_sua != null and linha_sua.disabled,
			"com a sua nação escolhida, a linha dela fica bloqueada nas vagas de IA")
	if linha_sua != null:
		linha_sua.pressed.emit()
	_ok(tela.slots()[1] == "", "apertar mesmo assim não senta a sua nação na vaga")
	_ok(tela.nota_das_adversarias().contains("slot 1"),
			"a nota diz por que a vaga recusou: %s" % tela.nota_das_adversarias())

	# Os líderes da nação escolhida.
	_ok(tela.botao_do_lider(0) != null and tela.botao_do_lider(1) != null,
			"a coluna de líderes mostra os dois líderes da nação")
	_ok(tela.botao_do_lider(LIDERES_POR_NAO) == null,
			"a coluna de líderes não mostra um terceiro cartão")
	var lideres: Array = (povos[0] as Dictionary).get("lideres", [])
	var id_do_primeiro := String((lideres[0] as Dictionary).get("id", ""))
	_ok(tela.lider() == id_do_primeiro, "a nação escolhida já vem com o primeiro líder: %s"
			% tela.lider())
	for i in LIDERES_POR_NAO:
		var cartao: Button = tela.botao_do_lider(i)
		_ok(_rotulo_de(cartao, "Nome") != "", "o cartão %d tem nome de líder" % i)
		_ok(_rotulo_de(cartao, "Titulo") != "", "o cartão %d tem título" % i)
		_ok(_rotulo_de(cartao, "Eixo") != "", "o cartão %d tem eixo forte" % i)
		_ok(_cabe(cartao, "Nome"), "o nome do cartão %d cabe na largura do cartão" % i)
	_ok(_rotulo_de(tela.botao_do_lider(0), "Nome").begins_with("[x]"),
			"o cartão do líder em uso fica marcado")
	_ok(not _rotulo_de(tela.botao_do_lider(1), "Nome").begins_with("[x]"),
			"o outro cartão fica sem marca")

	# Trocar de líder.
	var id_do_segundo := String((lideres[1] as Dictionary).get("id", ""))
	tela.botao_do_lider(1).pressed.emit()
	_ok(tela.lider() == id_do_segundo, "escolher o segundo cartão troca o líder para %s" % id_do_segundo)
	_ok(_rotulo_de(tela.botao_do_lider(1), "Nome").begins_with("[x]"),
			"o segundo cartão passa a marcado")
	_ok(not _rotulo_de(tela.botao_do_lider(0), "Nome").begins_with("[x]"),
			"o primeiro cartão perde a marca")

	# O sorteio limpa a sua nação e o líder, e o slot 1 volta a escrever o sorteio.
	tela.botao_da_adversaria(0).pressed.emit()
	tela.botao_da_nacao(0).pressed.emit()
	_ok(tela.povo() == "" and tela.lider() == "", "o sorteio limpa nação e líder")
	_ok(tela.botao_do_lider(0) == null, "sem nação a coluna de líderes não tem cartão")
	_ok(_rotulo_de(tela.botao_da_adversaria(0), "Rotulo") == "Sortear pela semente",
			"o slot 1 volta a escrever o sorteio pela semente")
	tela.esconder()



# ------------------------------------------------------------------ o teto do mapa


func _conferir_teto(povos: Array) -> void:
	var tela = _tela(povos)
	_ok(tela.tamanho() == "normal", "a tela abre no mapa normal")
	# O mapa normal tem seis donos: você e cinco vagas, e nenhuma fica fechada.
	var abertas := 0
	for i in 6:
		if not tela.botao_da_adversaria(i).disabled:
			abertas += 1
	_ok(abertas == 6, "no mapa normal os seis slots estão abertos, achou %d" % abertas)
	_ok(tela.oponentes().size() == TETO_NORMAL,
			"e as %d vagas de IA abrem ocupadas, achou %d" % [TETO_NORMAL, tela.oponentes().size()])
	# O mapa pequeno tem quatro donos: as duas últimas vagas fecham e as adversárias do fim
	# saem da lista, sem o jogador precisar apagar nada.
	tela.botao_do_mapa("pequeno").pressed.emit()
	_ok(tela.tamanho() == "pequeno", "o botão do mapa pequeno troca o tamanho")
	_ok(tela.oponentes().size() == TETO_PEQUENO,
			"o mapa pequeno corta a lista para %d adversárias, sobrou %d"
			% [TETO_PEQUENO, tela.oponentes().size()])
	var bloqueadas := 0
	for i in 6:
		var b: Button = tela.botao_da_adversaria(i)
		if b.disabled:
			bloqueadas += 1
			_ok(_rotulo_de(b, "Rotulo") == "Fechado pelo mapa",
					"o slot fechado diz por quê: %s" % _rotulo_de(b, "Rotulo"))
	_ok(bloqueadas == 6 - (TETO_PEQUENO + 1),
			"no mapa pequeno %d slots fecham, achou %d" % [6 - TETO_PEQUENO - 1, bloqueadas])
	# Encher a última vaga do mapa pequeno não passa do teto.
	tela.botao_da_adversaria(TETO_PEQUENO).pressed.emit()
	tela.botao_da_nacao(5).pressed.emit()
	_ok(tela.oponentes().size() == TETO_PEQUENO,
			"encher a última vaga do mapa pequeno não passa de %d adversárias" % TETO_PEQUENO)
	tela.esconder()



# ------------------------------------------------------------------ resumo e pedido


func _conferir_resumo_e_pedido(povos: Array) -> void:
	var tela = _tela(povos)
	_ok(tela.semente() == SEMENTE, "a semente recebida é a que a tela guarda: %d" % tela.semente())
	_ok(tela.resumo().contains("semente %d" % SEMENTE),
			"o resumo escreve a semente: %s" % tela.resumo())
	# A tela abre com as vagas ocupadas e a partida pode começar: é o oposto do buraco que o
	# dono apontou, em que dava para cair no mapa sem nenhum oponente.
	_ok(tela.oponentes().size() == TETO_NORMAL,
			"a tela abre com %d adversárias" % tela.oponentes().size())
	_ok(tela.pode_comecar(), "e o Começar abre habilitado")
	_ok(not tela.botao_do_comecar().disabled, "o botão do Começar não está desabilitado")
	# "rival" é o nome que a simulação usa por dentro. A tela é a primeira coisa que o
	# jogador lê, e em 04/12/2026 o resumo e a nota trocaram a palavra por "adversária".
	_ok(not tela.resumo().to_lower().contains("rival"),
			"o resumo não usa a palavra interna rival: %s" % tela.resumo())
	_ok(tela.resumo().contains("contra %d" % tela.oponentes().size()),
			"o resumo conta as adversárias dos slots: %s" % tela.resumo())
	_ok(not tela.resumo().contains("adversária sorteada"),
			"o resumo não promete adversária sorteada: %s" % tela.resumo())
	var textos_com_rival: Array = []
	for texto in _textos(tela):
		if String(texto).to_lower().contains("rival"):
			textos_com_rival.append(String(texto))
	_ok(textos_com_rival.is_empty(),
			"nenhum texto visível da tela usa rival: %s" % ", ".join(textos_com_rival))

	# Sem nenhuma adversária a partida não começa: o botão desabilita e a nota diz o motivo.
	for i in range(1, TETO_NORMAL + 1):
		tela.botao_da_adversaria(i).pressed.emit()
		tela.botao_da_nacao(0).pressed.emit()
	_ok(tela.oponentes().is_empty(),
			"apagar as vagas deixa zero adversárias, achou %d" % tela.oponentes().size())
	_ok(not tela.pode_comecar(), "sem adversária a tela recusa começar")
	_ok(tela.botao_do_comecar().disabled, "e o botão do Começar fica desabilitado")
	_ok(tela.nota_das_adversarias().contains("ao menos uma"),
			"a nota pede ao menos uma adversária: %s" % tela.nota_das_adversarias())
	_ok(tela.nota_cabe_na_caixa(),
			"a nota do vazio cabe nas duas linhas da caixa: %s" % tela.nota_das_adversarias())
	tela.comecar.connect(_ao_comecar)
	tela.voltar.connect(_ao_voltar)
	tela.botao_do_comecar().pressed.emit()
	_ok(_pedidos.is_empty(), "o Começar desabilitado não emite pedido, achou %d" % _pedidos.size())
	_ok(tela.nota_das_adversarias().contains("antes de começar"),
			"e a nota diz que falta adversária antes de começar: %s" % tela.nota_das_adversarias())

	# Uma vaga basta para começar, e o pedido leva exatamente o que a tela mostra.
	tela.botao_da_adversaria(1).pressed.emit()
	tela.botao_da_nacao(2).pressed.emit()
	_ok(tela.oponentes().size() == 1 and tela.pode_comecar(),
			"uma vaga com adversária já habilita a partida: %s" % str(tela.oponentes()))
	var propria := String((povos[0] as Dictionary).get("id", ""))
	tela.botao_da_adversaria(0).pressed.emit()
	tela.botao_da_nacao(1).pressed.emit()
	_ok(tela.povo() == propria, "a sua nação ocupa o slot 1 antes do pedido: %s" % tela.povo())
	# O resumo mais longo é o de uma nação com líder escolhido e a vaga cheia.
	_ok(tela.resumo_cabe_na_linha(), "o resumo cabe na linha: %s" % tela.resumo())
	tela.botao_do_comecar().pressed.emit()
	_ok(_pedidos.size() == 1, "Começar emite o pedido uma vez, achou %d" % _pedidos.size())
	if _pedidos.size() == 1:
		var pedido: Array = _pedidos[0]
		var medida: Vector2i = SIM.TAMANHOS_DE_MAPA.get(tela.tamanho(), Vector2i.ZERO)
		_ok(int(pedido[0]) == SEMENTE, "o pedido leva a semente %d" % int(pedido[0]))
		_ok(int(pedido[1]) == medida.x and int(pedido[2]) == medida.y,
				"o pedido leva o mapa %dx%d" % [medida.x, medida.y])
		_ok(String(pedido[3]) == tela.povo() and String(pedido[3]) != "",
				"o pedido leva a nação %s" % String(pedido[3]))
		_ok(String(pedido[4]) != "", "o pedido leva o líder %s" % String(pedido[4]))
		_ok((pedido[5] as Array) == tela.oponentes(),
				"o pedido leva exatamente as adversárias dos slots: %s" % str(pedido[5]))
		_ok((pedido[5] as Array).size() == 1, "e é uma, a que o jogador sentou")
		_ok(pedido.size() == 7 and bool((pedido[6] as Dictionary).get(
				"vitoria_construcao", false))
				and String((pedido[6] as Dictionary).get("modelo_vitoria", "")) == VITORIA.MODELO_INFLUENCIA,
				"o pedido leva a regra da vitória por obras e o modelo de cultura: %s" % str(pedido[6]))

	# A regra da partida: nasce ligada, o clique desliga, a nota acompanha e o pedido leva.
	# Os números saem do módulo de vitória, não desta prova, pela mesma razão da tela.
	_ok(tela.vitoria_por_construcao(), "a tela abre com a vitória por obras ligada")
	_ok(bool(tela.opcoes().get("vitoria_construcao", false)),
			"as opções da tela abrem com a regra ligada: %s" % str(tela.opcoes()))
	var rotulo_da_regra := tela.botao_da_construcao().get_node_or_null("Rotulo") as Label
	_ok(rotulo_da_regra != null and rotulo_da_regra.text.begins_with("[x] "),
			"a regra ligada escreve a marca [x]: %s" % ("" if rotulo_da_regra == null else rotulo_da_regra.text))
	_ok(tela.nota_das_regras().contains("obras da corrida"),
			"ligada, a nota explica a corrida de obras: %s" % tela.nota_das_regras())
	_ok(tela.nota_das_regras().contains(str(VITORIA.OBRAS_DA_CORRIDA.size())),
			"ligada, a nota diz quantas obras a corrida tem: %s" % tela.nota_das_regras())
	tela.botao_da_construcao().pressed.emit()
	_ok(not tela.vitoria_por_construcao(), "o clique desliga a vitória por obras")
	_ok(not bool(tela.opcoes().get("vitoria_construcao", true)),
			"desligada, as opções levam a regra desligada: %s" % str(tela.opcoes()))
	_ok(rotulo_da_regra != null and rotulo_da_regra.text.begins_with("[ ] "),
			"desligada, a marca vira [ ]: %s" % ("" if rotulo_da_regra == null else rotulo_da_regra.text))
	_ok(tela.nota_das_regras().contains("%d tecnologias" % VITORIA.META_DE_CIENCIA),
			"desligada, a nota diz a meta de tecnologias: %s" % tela.nota_das_regras())
	tela.botao_da_construcao().pressed.emit()
	_ok(tela.vitoria_por_construcao(), "o segundo clique religa a regra")

	# A regra da cultura não tem interruptor nesta tela: a caixa de notas já está cheia com a
	# da ciência. O que a tela faz é levar o modelo ligado no JSON para a partida, para o
	# motor não ter de adivinhar qual vale.
	_ok(String(tela.opcoes().get("modelo_vitoria", "")) == VITORIA.MODELO_INFLUENCIA,
			"as opções levam o modelo de cultura ligado no JSON: %s" % str(tela.opcoes()))
	_ok(VITORIA.modelo_ativo({}) == VITORIA.MODELO_INFLUENCIA,
			"e o modelo ligado no JSON é o de influência por rival")

	# Esc fecha a tela.
	var evento := InputEventAction.new()
	evento.action = "ui_cancel"
	evento.pressed = true
	tela._input(evento)
	_ok(_voltas == 1, "Esc emite voltar uma vez, achou %d" % _voltas)

	# A regra é da partida, não do jogo: desligada numa partida, reabrir a tela volta ao padrão
	# ligado. A prova vem depois do pedido porque `mostrar` zera nação e líder, como deve.
	tela.botao_da_construcao().pressed.emit()
	_ok(not tela.vitoria_por_construcao(), "a regra fica desligada até a tela reabrir")
	tela.mostrar(povos, SEMENTE)
	_ok(tela.vitoria_por_construcao(), "reabrir a tela volta a regra para ligada")
	_ok((tela.botao_da_construcao().get_node_or_null("Rotulo") as Label).text.begins_with("[x] "),
			"e a marca visível volta a [x] junto com ela")



func _ao_comecar(semente: int, largura: int, altura: int, povo: String, lider: String,
		oponentes: Array, opcoes: Dictionary) -> void:
	_pedidos.append([semente, largura, altura, povo, lider, Array(oponentes),
		Dictionary(opcoes).duplicate()])


func _ao_voltar() -> void:
	_voltas += 1


# ------------------------------------------------------------------ cartões
#
# 9. O cartão de líder não corta texto. Em 04/12/2026 o nome saía cortado no meio da palavra
#    ("Gamal Abdel" no lugar de "Gamal Abdel Nasser"): o autowrap criava duas linhas e a altura
#    do rótulo só cabia uma, então o Label desenhava a primeira e escondia o resto. A prova é
#    geométrica, medida com a fonte do tema: a altura do rótulo cabe as duas linhas, nenhuma
#    palavra do nome é mais larga que o rótulo, e o epíteto cabe em duas linhas por largura.
#    Vale para as oito nações e para os dois líderes de cada uma, não só para a que abre a tela.
#
#    A medição não usa Label.get_line_count: a suíte roda em um quadro só (nenhuma outra suíte
#    da casa espera quadro, e --quit encerra o processo no primeiro), e o Label só conta linha
#    quando desenha. Altura, largura de palavra e largura de texto saem da fonte, que não
#    depende de quadro nenhum.
func _conferir_cartoes(povos: Array) -> void:
	var tela = _tela(povos)
	for i in NAOES:
		var linha: Button = tela.botao_da_nacao(i + 1)
		if linha == null:
			_ok(false, "a coluna das nações tem a linha %d" % i)
			continue
		linha.pressed.emit()
		var nacao := String((povos[i] as Dictionary).get("nome", ""))
		var lideres: Array = (povos[i] as Dictionary).get("lideres", [])
		for j in LIDERES_POR_NAO:
			var cartao: Button = tela.botao_do_lider(j)
			if cartao == null:
				_ok(false, "o cartão %d de %s existe" % [j, nacao])
				continue
			var nome := cartao.get_node_or_null("Nome") as Label
			var titulo := cartao.get_node_or_null("Titulo") as Label
			var eixo := cartao.get_node_or_null("Eixo") as Label
			if nome == null or titulo == null or eixo == null:
				_ok(false, "o cartão %d de %s tem nome, título e eixo" % [j, nacao])
				continue
			for rotulo in [nome, titulo]:
				var fonte: Font = rotulo.get_theme_font("font")
				var tamanho: int = rotulo.get_theme_font_size("font_size")
				var passo: float = fonte.get_height(tamanho) \
						+ float(rotulo.get_theme_constant("line_spacing"))
				_ok(rotulo.size.y >= 2.0 * passo,
						"o rótulo %s do cartão %d de %s cabe duas linhas (%.1f px para %.1f)"
						% [rotulo.name, j, nacao, rotulo.size.y, 2.0 * passo])
			# Nenhuma palavra do nome pode ser mais larga que o rótulo: o autowrap quebraria
			# por caractere e o Label cortaria o resto em silêncio.
			var fonte_do_nome: Font = nome.get_theme_font("font")
			var tamanho_do_nome: int = nome.get_theme_font_size("font_size")
			var maior_palavra := 0.0
			for palavra in nome.text.split(" "):
				maior_palavra = maxf(maior_palavra, fonte_do_nome.get_string_size(String(palavra),
						HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho_do_nome).x)
			_ok(maior_palavra <= nome.size.x,
					"a maior palavra do nome do cartão %d de %s cabe no rótulo (%.1f de %.1f)"
					% [j, nacao, maior_palavra, nome.size.x])
			# A segunda linha do cartão é o epíteto, que cabe em duas linhas por largura.
			var fonte_do_titulo: Font = titulo.get_theme_font("font")
			var tamanho_do_titulo: int = titulo.get_theme_font_size("font_size")
			var largura_do_titulo: float = fonte_do_titulo.get_string_size(titulo.text,
					HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho_do_titulo).x
			_ok(largura_do_titulo <= 2.0 * titulo.size.x,
					"o epíteto do cartão %d de %s cabe em duas linhas (%.1f de %.1f)"
					% [j, nacao, largura_do_titulo, 2.0 * titulo.size.x])
			# E o epíteto não repete o nome que já está na linha de cima.
			var inteiro := String((lideres[j] as Dictionary).get("titulo", ""))
			var nome_curto := nome.text.replace("[x] ", "").replace("[ ] ", "")
			if inteiro.contains(","):
				_ok(not titulo.text.contains(nome_curto),
						"o título do cartão %d de %s não repete o nome (%s)"
						% [j, nacao, titulo.text])
			var fonte_do_eixo: Font = eixo.get_theme_font("font")
			var tamanho_do_eixo: int = eixo.get_theme_font_size("font_size")
			var largura_do_eixo: float = fonte_do_eixo.get_string_size(eixo.text,
					HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho_do_eixo).x
			_ok(largura_do_eixo <= eixo.size.x,
					"o eixo do cartão %d de %s cabe no rótulo (%.1f de %.1f)"
					% [j, nacao, largura_do_eixo, eixo.size.x])


# ------------------------------------------------------------------ o encaixe do cartão
#
# 11. O cartão nasceu para sete linhas (Sortear e seis povos) e o oitavo povo entrou sem que a
#     altura crescesse: a nona linha passou a dividir espaço com o bloco de dificuldade. Esta
#     prova mede os retângulos de verdade, não os comentários: as nove linhas terminam acima do
#     rótulo de dificuldade, o bloco inteiro cabe abaixo delas e o rodapé cabe dentro do cartão,
#     que por sua vez cabe na altura lógica mínima que a escala da interface garante.
func _conferir_encaixe(povos: Array) -> void:
	var tela = _tela(povos)
	var cartao: Panel = tela.cartao()
	var rotulo: Label = tela.rotulo_da_dificuldade()
	var nota: Label = tela.caixa_da_nota_da_dificuldade()
	var divisor: Panel = tela.divisor_do_rodape()
	var dica: Label = tela.dica_de_teclado()
	if cartao == null or rotulo == null or nota == null or divisor == null or dica == null:
		_ok(false, "a tela expõe cartão, rótulo, nota, divisor e dica para medir o encaixe")
		tela.esconder()
		return
	_ok(true, "a tela expõe cartão, rótulo, nota, divisor e dica para medir o encaixe")
	var caixa: Rect2 = cartao.get_global_rect()
	_ok(is_equal_approx(cartao.size.y, ESCOLHA.ALTURA_CARTAO),
			"o cartão mede a altura declarada (%.0f de %.0f)" % [cartao.size.y, ESCOLHA.ALTURA_CARTAO])
	_ok(ESCOLHA.ALTURA_CARTAO <= ESCALA.ALTURA_NECESSARIA,
			"o cartão de %.0f cabe na altura lógica mínima de %.0f"
			% [ESCOLHA.ALTURA_CARTAO, ESCALA.ALTURA_NECESSARIA])
	_ok(caixa.position.y >= -0.5 and caixa.end.y <= tela.size.y + 0.5,
			"o cartão inteiro cabe no quadro (topo %.1f, base %.1f de %.1f)"
			% [caixa.position.y, caixa.end.y, tela.size.y])
	_ok(ESCOLHA.X_NAO + ESCOLHA.COLUNA_NAO <= ESCOLHA.X_LIDER
			and ESCOLHA.X_LIDER + ESCOLHA.COLUNA_LIDER <= ESCOLHA.X_ADVERSARIA
			and ESCOLHA.X_ADVERSARIA + ESCOLHA.COLUNA_ADVERSARIA <= ESCOLHA.LARGURA_CARTAO,
			"as três colunas não se sobrepõem e cabem na largura do cartão")
	var linhas: Array = []
	var linhas_ok := true
	for i in NAOES + 1:
		var linha: Button = tela.botao_da_nacao(i)
		if linha == null:
			linhas_ok = false
		else:
			linhas.append(linha)
	_ok(linhas_ok and linhas.size() == NAOES + 1,
			"as nove linhas (Sortear e %d povos) estão montadas" % NAOES)
	if not linhas_ok or linhas.size() != NAOES + 1:
		tela.esconder()
		return
	var topo_do_rotulo: float = rotulo.get_global_rect().position.y
	for i in linhas.size():
		var linha: Button = linhas[i]
		var retangulo: Rect2 = linha.get_global_rect()
		var nome := String(linha.get_meta("nome", "Sortear"))
		_ok(retangulo.end.y <= topo_do_rotulo + 0.5,
				"a linha %d (%s) termina acima do rótulo de dificuldade (%.1f de %.1f)"
				% [i + 1, nome, retangulo.end.y, topo_do_rotulo])
	var sem_sobreposicao := true
	var dentro_do_cartao := true
	for i in linhas.size():
		var retangulo: Rect2 = (linhas[i] as Button).get_global_rect()
		if retangulo.position.x < caixa.position.x - 0.5 or retangulo.end.x > caixa.end.x + 0.5 \
				or retangulo.position.y < caixa.position.y - 0.5 or retangulo.end.y > caixa.end.y + 0.5:
			dentro_do_cartao = false
		if i > 0:
			var anterior: Rect2 = (linhas[i - 1] as Button).get_global_rect()
			if anterior.end.y > retangulo.position.y + 0.5:
				sem_sobreposicao = false
	_ok(sem_sobreposicao, "as nove linhas ficam uma abaixo da outra, sem se sobrepor")
	_ok(dentro_do_cartao, "as nove linhas ficam inteiras dentro do cartão")
	var botoes: Array = []
	for nivel in IA_RIVAL.DIFICULDADES:
		var b: Button = tela.botao_da_dificuldade(String(nivel))
		if b != null:
			botoes.append(b)
	_ok(botoes.size() == IA_RIVAL.DIFICULDADES.size(),
			"os três níveis de dificuldade estão montados")
	if botoes.size() != IA_RIVAL.DIFICULDADES.size():
		tela.esconder()
		return
	var topo_dos_botoes: float = (botoes[0] as Button).get_global_rect().position.y
	var base_dos_botoes := 0.0
	var lado_a_lado := true
	for i in botoes.size():
		var retangulo: Rect2 = (botoes[i] as Button).get_global_rect()
		base_dos_botoes = maxf(base_dos_botoes, retangulo.end.y)
		if retangulo.position.x < caixa.position.x - 0.5 or retangulo.end.x > caixa.end.x + 0.5 \
				or retangulo.position.y < caixa.position.y - 0.5 or retangulo.end.y > caixa.end.y + 0.5:
			lado_a_lado = false
		if i > 0:
			var anterior: Rect2 = (botoes[i - 1] as Button).get_global_rect()
			if anterior.end.x > retangulo.position.x + 0.5 \
					or not is_equal_approx(anterior.position.y, retangulo.position.y):
				lado_a_lado = false
	_ok(rotulo.get_global_rect().end.y <= topo_dos_botoes + 0.5,
			"o rótulo de dificuldade termina acima dos botões (%.1f de %.1f)"
			% [rotulo.get_global_rect().end.y, topo_dos_botoes])
	_ok(lado_a_lado, "os três níveis ficam lado a lado, dentro do cartão")
	_ok(base_dos_botoes <= nota.get_global_rect().position.y + 0.5,
			"os botões de dificuldade terminam acima da nota (%.1f de %.1f)"
			% [base_dos_botoes, nota.get_global_rect().position.y])
	var fim_da_nota: float = nota.get_global_rect().end.y
	var retangulo_do_divisor: Rect2 = divisor.get_global_rect()
	_ok(fim_da_nota <= retangulo_do_divisor.position.y + 0.5,
			"a nota de dificuldade termina acima do divisor (%.1f de %.1f)"
			% [fim_da_nota, retangulo_do_divisor.position.y])
	var rodape: Array = []
	for mapa in ESCOLHA.MAPAS:
		var botao_do_mapa: Button = tela.botao_do_mapa(String(mapa))
		if botao_do_mapa != null:
			rodape.append(botao_do_mapa)
	rodape.append(tela.botao_do_voltar())
	rodape.append(tela.botao_do_comecar())
	var topo_do_rodape := INF
	var base_do_rodape := 0.0
	var rodape_ok := true
	for item in rodape:
		if item == null:
			rodape_ok = false
			continue
		var retangulo: Rect2 = (item as Button).get_global_rect()
		topo_do_rodape = minf(topo_do_rodape, retangulo.position.y)
		base_do_rodape = maxf(base_do_rodape, retangulo.end.y)
		if retangulo.position.x < caixa.position.x - 0.5 or retangulo.end.x > caixa.end.x + 0.5 \
				or retangulo.position.y < caixa.position.y - 0.5 or retangulo.end.y > caixa.end.y + 0.5:
			rodape_ok = false
	_ok(rodape_ok and base_do_rodape <= dica.get_global_rect().position.y + 0.5
			and topo_do_rodape >= retangulo_do_divisor.end.y - 0.5,
			"mapas, Voltar e Começar ficam entre o divisor e a dica, dentro do cartão")
	var retangulo_da_dica: Rect2 = dica.get_global_rect()
	_ok(retangulo_da_dica.position.y >= caixa.position.y - 0.5
			and retangulo_da_dica.end.y <= caixa.end.y + 0.5,
			"a dica de teclado termina dentro do cartão (base %.1f de %.1f)"
			% [retangulo_da_dica.end.y, caixa.end.y])
	tela.esconder()


# ------------------------------------------------------------------ o cartão do sorteio
#
# 12. O gancho do retrato por semente não tinha consumidor: `Retrato.por_semente` só era
#     chamado pela prova dele mesmo. Agora a tela mostra, antes de o jogador escolher a nação,
#     o líder que a semente sorteia. A regra do sorteio mora no motor (`Jogo.povo_do_sorteio`)
#     e a tela chama essa função, então a prova confere os dois lados: o que o cartão diz e a
#     nação em que uma partida da mesma semente realmente cai. Com uma cópia da conta em cada
#     lado, o cartão poderia mostrar um líder e a partida começar com outro.
#
#     A face vem do catálogo quando o líder existe. Quando a nação sorteada não tem líder, ela
#     vem de `Retrato.por_semente`, e a prova de catálogo sintético confere as quatro peças do
#     rosto contra a própria função: é a reserva do gancho, e ela não pode ficar só no papel.
func _conferir_previa_do_sorteio(povos: Array) -> void:
	var tela = _tela(povos)
	var ids: Array[String] = []
	for p in povos:
		ids.append(String((p as Dictionary).get("id", "")))
	var previa: Dictionary = tela.previa_do_sorteio()
	_ok(not previa.is_empty(), "sem nação escolhida a tela sabe o líder que a semente sorteia")
	if previa.is_empty():
		return
	var esperado := SIM.povo_do_sorteio(ids, SEMENTE)
	_ok(String(previa.get("povo", "")) == esperado,
			"o sorteio do cartão é o da regra do motor: esperado %s, achou %s"
			% [esperado, String(previa.get("povo", ""))])
	_ok(ids.has(esperado), "e a nação sorteada existe no catálogo da tela (%s)" % esperado)
	_ok(tela.povo() == "" and tela.lider() == "",
			"o cartão do sorteio não escolhe nação nem líder")
	_ok(tela.botao_do_lider(0) == null, "e ele não entra na lista de cartões de líder")

	# A regra do motor e a partida de verdade, com a mesma semente.
	var partida = SIM.new()
	_ok(partida.iniciar(SEMENTE, 34, 24), "a partida de prova da semente %d inicia" % SEMENTE)
	_ok(String(partida.povo_jogador) == esperado,
			"a partida da mesma semente cai na nação que o cartão mostrou: esperado %s, achou %s"
			% [esperado, String(partida.povo_jogador)])
	_ok(String(previa.get("lider", "")) == String(partida.lider_jogador),
			"e no mesmo líder que o cartão desenhou: esperado %s, achou %s"
			% [String(partida.lider_jogador), String(previa.get("lider", ""))])

	# O cartão ocupa o lugar do cartão de líder, com o retrato e as três linhas.
	var cartao: Panel = tela.cartao_da_previa()
	_ok(cartao != null, "a coluna do líder mostra o cartão do sorteio")
	if cartao == null:
		return
	_ok(is_equal_approx(cartao.position.x, ESCOLHA.X_LIDER)
			and is_equal_approx(cartao.size.x, ESCOLHA.COLUNA_LIDER)
			and is_equal_approx(cartao.position.y, ESCOLHA.Y_LINHAS),
			"o cartão do sorteio ocupa a coluna do líder em (%.0f, %.0f)"
			% [cartao.position.x, cartao.position.y])
	_ok(is_equal_approx(cartao.size.y, ESCOLHA.ALTURA_CARTAO_LIDER),
			"e tem a altura de um cartão de líder (%.0f)" % cartao.size.y)
	_ok(cartao.focus_mode == Control.FOCUS_NONE,
			"o cartão do sorteio fica fora da ordem de Tab, porque não é escolha")
	_ok(cartao.mouse_filter != Control.MOUSE_FILTER_STOP,
			"e não responde a clique, para não parecer uma terceira opção")
	var nome_da_previa := cartao.get_node_or_null("Nome") as Label
	var titulo_da_previa := cartao.get_node_or_null("Titulo") as Label
	var eixo_da_previa := cartao.get_node_or_null("Eixo") as Label
	_ok(nome_da_previa != null and nome_da_previa.text != "",
			"o cartão do sorteio escreve o nome: %s" % ("" if nome_da_previa == null else nome_da_previa.text))
	_ok(titulo_da_previa != null and titulo_da_previa.text != "",
			"o cartão do sorteio escreve o título: %s" % ("" if titulo_da_previa == null else titulo_da_previa.text))
	_ok(eixo_da_previa != null and eixo_da_previa.text != "",
			"o cartão do sorteio escreve o eixo: %s" % ("" if eixo_da_previa == null else eixo_da_previa.text))
	_ok(_cabe_rotulo(nome_da_previa), "o nome do sorteio cabe no cartão")
	_ok(_cabe_rotulo(titulo_da_previa), "e o título também")
	_ok(nome_da_previa != null and (nome_da_previa.text == String(previa.get("nome_do_lider", ""))),
			"o nome é o do líder que o sorteio devolveu")
	var lideres_da_sorteada: Array = (povos[ids.find(esperado)] as Dictionary).get("lideres", [])
	_ok(String(previa.get("lider", "")) == String((lideres_da_sorteada[0] as Dictionary).get("id", "")),
			"o líder do cartão é o primeiro da nação sorteada, que é o que a partida usa")
	_ok(String(previa.get("face", "")) == "catalogo",
			"com líder no catálogo a face vem do catálogo (%s)" % String(previa.get("face", "")))

	# A nota do sorteio desce para baixo do cartão e não encosta na chave da regra.
	_ok(tela.nota_do_lider().contains("semente"),
			"a nota do sorteio explica de onde vem o líder: %s" % tela.nota_do_lider())
	_ok(tela.nota_do_lider_cabe(),
			"e ela cabe em duas linhas acima da chave da regra: %s" % tela.nota_do_lider())
	_ok(cartao.position.y + cartao.size.y <= tela.botao_da_construcao().position.y,
			"o cartão do sorteio termina acima da chave da regra")

	# Trocar a semente troca o cartão. A conta da vizinha sai do próprio motor, não do teste.
	var outra := SEMENTE + 1
	var tentativas := 0
	while SIM.povo_do_sorteio(ids, outra) == esperado and tentativas < ids.size():
		outra += 1
		tentativas += 1
	_ok(SIM.povo_do_sorteio(ids, outra) != esperado,
			"há semente vizinha que sorteia outra nação (%d)" % outra)
	tela.campo().text = str(outra)
	tela.campo().text_changed.emit(str(outra))
	_ok(tela.semente() == outra, "digitar a semente nova atualiza o estado (%d)" % tela.semente())
	var previa_nova: Dictionary = tela.previa_do_sorteio()
	_ok(String(previa_nova.get("povo", "")) == SIM.povo_do_sorteio(ids, outra),
			"e o cartão passa a mostrar a nação da semente nova (%s)"
			% String(previa_nova.get("povo", "")))
	_ok(String(previa_nova.get("povo", "")) != esperado,
			"que é uma nação diferente da anterior")
	tela.esconder()

	# A reserva: catálogo sintético com as mesmas nações e sem líder nenhum. A face então sai
	# da semente, e não de um líder que não existe.
	var sem_lider: Array = []
	for p in povos:
		var copia: Dictionary = (p as Dictionary).duplicate(true)
		copia["lideres"] = []
		sem_lider.append(copia)
	var tela_sem = _tela(sem_lider)
	var previa_sem: Dictionary = tela_sem.previa_do_sorteio()
	_ok(String(previa_sem.get("face", "")) == "semente",
			"sem líder no catálogo a face vem da semente (%s)" % String(previa_sem.get("face", "")))
	_ok(String(previa_sem.get("lider", "")) == "",
			"e o cartão não inventa id de líder para uma nação sem líder")
	var face := RETRATO.por_semente(SEMENTE)
	_ok(String(previa_sem.get("adorno", "")) == String(face["adorno"]),
			"o adorno do rosto é o que a semente desenha: %s" % String(previa_sem.get("adorno", "")))
	_ok(String(previa_sem.get("silhueta", "")) == String(face["silhueta"]),
			"a silhueta também: %s" % String(previa_sem.get("silhueta", "")))
	_ok(String(previa_sem.get("emblema", "")) == String(face["emblema"]),
			"e o emblema: %s" % String(previa_sem.get("emblema", "")))
	_ok(String(previa_sem.get("povo", "")) == SIM.povo_do_sorteio(ids, SEMENTE),
			"a nação sorteada não muda quando o catálogo está sem líder")
	_ok(tela_sem.cartao_da_previa() != null, "e o cartão continua sendo desenhado")
	_ok(tela_sem.nota_do_lider_cabe(), "com a nota do sorteio cabendo na caixa")
	tela_sem.esconder()


# ------------------------------------------------------------------ utilidade


func _textos(no: Node) -> Array:
	var achados: Array = []
	_coletar_textos(no, achados)
	return achados


func _coletar_textos(no: Node, achados: Array) -> void:
	if no is Control and not (no as Control).is_visible_in_tree():
		return
	if no is Label:
		achados.append(String((no as Label).text))
	elif no is Button and String((no as Button).text) != "":
		achados.append(String((no as Button).text))
	for filho in no.get_children():
		_coletar_textos(filho, achados)


func _ok(condicao: bool, texto: String) -> void:
	provas += 1
	if condicao:
		return
	falhas += 1
	print("FALHA: ", texto)
