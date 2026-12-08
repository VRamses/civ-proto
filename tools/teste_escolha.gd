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
const SIM := preload("res://scripts/sim/jogo.gd")
const VITORIA := preload("res://scripts/sim/vitoria.gd")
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
const TOTAL_ESPERADO := 330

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
	_ok(tela.botao_da_adversaria(NAOES - 1) != null and tela.botao_da_adversaria(NAOES) == null,
			"a coluna de adversárias tem %d linhas" % NAOES)

	# A regressão: linha de adversária sem nome. Cada linha precisa dizer a nação que marca.
	for i in NAOES:
		var b: Button = tela.botao_da_adversaria(i)
		var esperado := String((povos[i] as Dictionary).get("nome", ""))
		var escrito := _rotulo_de(b, "Rotulo")
		_ok(escrito == esperado,
				"a linha %d de adversária escreve o nome da nação: esperado %s, achou %s"
				% [i, esperado, escrito])
		_ok(_rotulo_de(b, "Caixa") == "[ ]", "a linha %s começa desmarcada" % esperado)
		_ok(not b.disabled, "a linha %s aceita marcação" % esperado)
		_ok(_cabe(b, "Rotulo"),
				"o nome %s cabe nos %.0f px do rótulo" % [esperado, (b.get_node("Rotulo") as Label).size.x])
		_ok(String(b.get_meta("rotulo", "")) == "[ ] " + esperado,
				"o texto de foco da linha %s repete a marca e o nome" % esperado)
		_ok(b.get_node_or_null("Emblema") != null or b.get_child_count() >= 3,
				"a linha %s traz emblema e nome" % esperado)
	for i in NAOES:
		var b: Button = tela.botao_da_nacao(i + 1)
		_ok(_cabe(b, "Rotulo"), "o nome da nação %d cabe no rótulo da coluna esquerda" % i)
	tela.esconder()
	_ok(not tela.em_exibicao(), "esconder tira a tela da exibição")


# ------------------------------------------------------------------ escolha e líderes


func _conferir_escolha_e_lideres(povos: Array) -> void:
	var tela = _tela(povos)
	var primeira := String((povos[0] as Dictionary).get("id", ""))
	var segunda := String((povos[1] as Dictionary).get("id", ""))

	# Marcar e desmarcar.
	var alvo: Button = tela.botao_da_adversaria(1)
	alvo.pressed.emit()
	_ok(tela.oponentes() == [String((povos[1] as Dictionary).get("id", ""))],
			"marcar a segunda linha põe aquela nação na lista, achou %s" % str(tela.oponentes()))
	_ok(_rotulo_de(alvo, "Caixa") == "[x]", "a linha marcada escreve [x] na caixa")
	alvo.pressed.emit()
	_ok(tela.oponentes().is_empty(), "clicar de novo desmarca a linha")

	# A nação do jogador sai da lista.
	var nacao: Button = tela.botao_da_nacao(1)
	nacao.pressed.emit()
	_ok(tela.povo() == primeira, "escolher a primeira nação põe %s no estado" % primeira)
	var propria: Button = tela.botao_da_adversaria(0)
	_ok(propria.disabled, "a linha da própria nação fica desabilitada")
	_ok(_rotulo_de(propria, "Caixa") == "eu", "a linha da própria nação escreve eu na caixa")
	_ok(String(propria.tooltip_text) != "", "a linha da própria nação explica por que não entra")
	propria.pressed.emit()
	_ok(tela.oponentes().is_empty(), "clicar na própria nação não marca nada")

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

	# A nação sorteada é a segunda, e a primeira volta a poder ser adversária.
	tela.botao_da_nacao(0).pressed.emit()
	_ok(tela.povo() == "" and tela.lider() == "", "o sorteio limpa nação e líder")
	_ok(tela.botao_do_lider(0) == null, "sem nação a coluna de líderes não tem cartão")
	_ok(not tela.botao_da_adversaria(0).disabled,
			"com a nação sorteada, a primeira linha volta a aceitar marcação")
	_ok(tela.botao_da_adversaria(1).disabled == false, "e a segunda também")
	var _nao_usado := segunda
	tela.esconder()


# ------------------------------------------------------------------ o teto do mapa


func _conferir_teto(povos: Array) -> void:
	var tela = _tela(povos)
	_ok(tela.tamanho() == "normal", "a tela abre no mapa normal")
	var marcadas := 0
	for i in NAOES:
		var b: Button = tela.botao_da_adversaria(i)
		if b.disabled:
			continue
		b.pressed.emit()
		marcadas += 1
	_ok(tela.oponentes().size() == TETO_NORMAL,
			"o mapa normal aceita %d adversárias, achou %d" % [TETO_NORMAL, tela.oponentes().size()])
	var livres := 0
	for i in NAOES:
		if not tela.botao_da_adversaria(i).disabled and not tela.oponentes().has(
				String(tela.botao_da_adversaria(i).get_meta("id", ""))):
			livres += 1
	_ok(livres == 0, "com o teto cheio nenhuma linha desmarcada continua clicável, sobraram %d" % livres)
	_ok(marcadas == TETO_NORMAL, "só %d cliques marcaram, os outros foram recusados pelo teto"
			% TETO_NORMAL)

	# O mapa pequeno tem teto menor, e o excesso é cortado sem o jogador pedir.
	tela.botao_do_mapa("pequeno").pressed.emit()
	_ok(tela.tamanho() == "pequeno", "o botão do mapa pequeno troca o tamanho")
	_ok(tela.oponentes().size() == TETO_PEQUENO,
			"o mapa pequeno corta a lista para %d adversárias, sobrou %d"
			% [TETO_PEQUENO, tela.oponentes().size()])
	var bloqueadas := 0
	for i in NAOES:
		if tela.botao_da_adversaria(i).disabled:
			bloqueadas += 1
	_ok(bloqueadas >= NAOES - TETO_PEQUENO,
			"no mapa pequeno %d linhas ficam bloqueadas" % bloqueadas)
	tela.esconder()


# ------------------------------------------------------------------ resumo e pedido


func _conferir_resumo_e_pedido(povos: Array) -> void:
	var tela = _tela(povos)
	_ok(tela.semente() == SEMENTE, "a semente recebida é a que a tela guarda: %d" % tela.semente())
	_ok(tela.resumo().contains("semente %d" % SEMENTE),
			"o resumo escreve a semente: %s" % tela.resumo())
	_ok(tela.oponentes().is_empty(), "a tela abre sem adversária marcada")
	# "rival" é o nome que a simulação usa por dentro. A tela é a primeira coisa que o
	# jogador lê, e em 04/12/2026 o resumo e a nota trocaram a palavra por "adversária".
	_ok(not tela.resumo().to_lower().contains("rival"),
			"o resumo não usa a palavra interna rival: %s" % tela.resumo())
	_ok(tela.resumo().contains("adversária sorteada"),
			"sem nação escolhida o resumo diz que a adversária é sorteada: %s" % tela.resumo())
	var textos_com_rival: Array = []
	for texto in _textos(tela):
		if String(texto).to_lower().contains("rival"):
			textos_com_rival.append(String(texto))
	_ok(textos_com_rival.is_empty(),
			"nenhum texto visível da tela usa rival: %s" % ", ".join(textos_com_rival))
	var notas: Array = []
	for texto in _textos(tela):
		if String(texto).begins_with("Nenhuma marcada"):
			notas.append(String(texto))
	_ok(notas.size() == 1, "a nota das adversárias aparece uma vez, achou %d" % notas.size())
	if notas.size() == 1:
		_ok(String(notas[0]).contains("sorteia uma adversária"),
				"a nota diz o que acontece sem marcação: %s" % String(notas[0]))
		_ok(tela.nota_cabe_na_caixa(),
				"sem marcação a nota cabe nas duas linhas da caixa: %s" % tela.nota_das_adversarias())
	tela.botao_da_nacao(1).pressed.emit()
	_ok(tela.resumo().contains("adversária sorteada"),
			"com nação escolhida e sem marcação a adversária continua sorteada: %s" % tela.resumo())
	tela.botao_da_nacao(0).pressed.emit()

	# O resumo mais longo é o de uma nação com líder escolhido e o teto cheio de adversárias.
	for i in NAOES:
		tela.botao_da_nacao(i + 1).pressed.emit()
		tela.botao_do_lider(1).pressed.emit()
		_ok(tela.resumo_cabe_na_linha(),
				"o resumo de %s cabe na linha: %s" % [String((povos[i] as Dictionary)
				.get("nome", "")), tela.resumo()])
	for i in NAOES:
		var b: Button = tela.botao_da_adversaria(i)
		if not b.disabled:
			b.pressed.emit()
	_ok(tela.resumo_cabe_na_linha(), "com o teto cheio o resumo ainda cabe na linha: %s"
			% tela.resumo())
	_ok(tela.resumo().contains("contra %d" % tela.oponentes().size()),
			"o resumo conta as adversárias marcadas: %s" % tela.resumo())
	# A nota do teto cheio é a mais longa das três: se ela cabe em duas linhas, as outras cabem.
	_ok(tela.nota_cabe_na_caixa(),
			"com o teto cheio a nota ainda cabe nas duas linhas da caixa: %s"
			% tela.nota_das_adversarias())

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

	# O pedido inteiro no sinal.
	tela.comecar.connect(_ao_comecar)
	tela.voltar.connect(_ao_voltar)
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
		_ok((pedido[5] as Array).size() == tela.oponentes().size(),
				"o pedido leva as %d adversárias" % (pedido[5] as Array).size())
		_ok(pedido.size() == 7 and bool((pedido[6] as Dictionary).get(
				"vitoria_construcao", false))
				and String((pedido[6] as Dictionary).get("modelo_vitoria", "")) == VITORIA.MODELO_INFLUENCIA,
				"o pedido leva a regra da vitória por obras e o modelo de cultura: %s" % str(pedido[6]))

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


# ------------------------------------------------------------------ o cartão do sorteio
#
# 11. O gancho do retrato por semente não tinha consumidor: `Retrato.por_semente` só era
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
