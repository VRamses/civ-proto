extends RefCounted
# Decisão do rival para um turno, contra docs/estudio/08-contrato-combate-ia.md, seção 2.
#
# Entrada: a visão que a partida monta (grade com dono, terreno e melhoria de cada
# casa, vizinhos, unidades, cidades, produção disponível, tecnologias concluídas
# e a tabela de melhorias). Saída: a lista de comandos do turno. Sem estado, sem
# sorteio, sem relógio, sem arquivo e sem ler o jogo.
#
# A visão é a única fonte de verdade: a IA não conhece a regra de vizinhança do
# hexágono nem tabela de custo. Distância de alcance é contada em passos de
# "vizinhos"; orçamento de movimento é contado no "custo" de entrada da grade.
#
# O segundo argumento de planejar escolhe a dificuldade (branda, normal, dura). Cada nível é
# um conjunto de números nesta cabeceira, não um texto espalhado pelo plano: sem o argumento
# vale o normal, que foi o comportamento da partida antes do seletor. A regra do batedor, que
# é reconhecimento e não tropa, vale para os três níveis e também mudou o plano do normal.

const MAX_CIDADES := 4
const MAX_TRABALHADORES := 2
# O batedor é reconhecimento, não tropa: um por dono. O teto vale para o batedor vivo, para o
# que está na fila de alguma cidade e para o que este plano já pediu, então duas cidades com
# fila vazia não pedem um cada uma no mesmo turno. Morto o batedor, a próxima cidade sem fila o
# repõe. Carro de guerra não entra nesta conta: é a exclusiva egípcia que substitui o batedor e
# luta como tropa normal.
const MAX_BATEDORES := 1
const RAIO_AMEACA := 4
const RAIO_GUARNICAO := 3
# Tropa que o rival mantém antes de gastar produção na obra que fecha a corrida. A Utopia e as
# obras da vitória por construção entram na lista de produção cedo (a Utopia aparece para quem
# já é Dominante, e a faixa de influência é fácil de alcançar contra rival sem cultura), e sem
# esta guarnição o rival parava de fazer tropa no turno 20 e ficava com zero unidade até o fim:
# medido na sonda do mapa pequeno, zero unidade do turno 20 ao 60 e cidade só pagando a obra.
const GUARNICAO_DA_CORRIDA := 3
const VIDA_PARA_ATACAR := 60
const VIDA_DO_ALVO_FRACO := 40
const DISTANCIA_ENTRE_CIDADES := 2
const LONGE := 9999
# Teto da memória de passos que a partida entrega na visão: passando dele a memória é descartada
# inteira, que é seguro porque ela é só memória. O mapa maior tem 1.320 casas, então o teto cobre
# com folga as origens de um turno cheio e não deixa a memória crescer sem fim.
const TETO_DA_MEMORIA_DE_PASSOS := 600
# Desempate por casa em ordem de (y, x): a casa vira um inteiro com a coluna nos bits baixos e
# a linha nos altos, e aí a ordenação é a nativa do Array. A coluna cabe em 16 bits com folga
# (o mapa maior tem 44 casas de largura), e o mapa só nasce com coluna e linha não negativas.
const BITS_DA_COLUNA := 16
const MASCARA_DA_COLUNA := 65535
const CHAVE_DA_COLUNA := 65536


# --------------------------------------------------------------- dificuldade

# Três níveis, e cada um é um conjunto de quatro números que a partida sente: quanto o rival
# investe em tropa (o raio em que ele enxerga ameaça e o piso de tropa da corrida), com que
# rapidez ele parte para a guerra (a janela de tranquilidade em turnos) e quanto ele aceita de
# paz (a opinião mínima para largar a guerra). O normal é o comportamento que a partida já
# jogava antes do seletor, e planejar(visao) sem segundo argumento ainda é o normal; o que ele
# não promete mais é o plano bit a bit de antes do item 9 do doc 100, porque o batedor deixou de
# ser tropa e de atacar nos três níveis. A ressalva 2 do dono, "todos começam em paz", é o
# tamanho da janela da branda: enquanto ela corre, o rival não emite ataque, e como a guerra
# nasce do primeiro golpe no motor, é a janela que segura a guerra.
const DIFICULDADE_BRANDA := "branda"
const DIFICULDADE_NORMAL := "normal"
const DIFICULDADE_DURA := "dura"
const DIFICULDADES := [DIFICULDADE_BRANDA, DIFICULDADE_NORMAL, DIFICULDADE_DURA]
const DIFICULDADE_PADRAO := DIFICULDADE_NORMAL

# Turno a partir do qual o rival pode atacar de novo. A branda começa a guerra no turno 40; zero
# é o comportamento de sempre, em que o rival ataca no primeiro contato, e é o que o normal e a
# dura usam. O turno vem da própria visão, então a janela não precisa de campo novo para existir.
const JANELA_DE_TRANQUILIDADE := {
	DIFICULDADE_BRANDA: 40,
	DIFICULDADE_NORMAL: 0,
	DIFICULDADE_DURA: 0,
}

# Vida mínima para atacar qualquer alvo. Abaixo do limiar a peça só ataca alvo já ferido, com
# vida menor que VIDA_DO_ALVO_FRACO, então limiar menor é rival mais agressivo. O 60 é o de antes.
const LIMIAR_DE_ATAQUE := {
	DIFICULDADE_BRANDA: 100,
	DIFICULDADE_NORMAL: VIDA_PARA_ATACAR,
	DIFICULDADE_DURA: 40,
}

# Raio em passos em que a cidade passa a ver ameaça e troca a produção por tropa. Quem enxerga
# inimigo mais longe se arma mais cedo e com mais frequência; o 4 é o de antes. O raio do campo
# de inimigo é o maior entre este e o da guarnição, então a casa que cada fase lê continua a
# mesma do normal e a que fica de fora responde LONGE, como antes.
const RAIO_DE_AMEACA_POR_DIFICULDADE := {
	DIFICULDADE_BRANDA: 2,
	DIFICULDADE_NORMAL: RAIO_AMEACA,
	DIFICULDADE_DURA: 6,
}

# Tropas por cidade que a dura quer antes de entregar a produção à obra que fecha a corrida.
# Zero é o comportamento de antes: a corrida entra assim que a guarnição mínima existe. Na dura
# o exército cresce primeiro, então o ataque chega com mais peça do que no normal.
const PISO_DE_TROPAS_NA_CORRIDA := {
	DIFICULDADE_BRANDA: 0,
	DIFICULDADE_NORMAL: 0,
	DIFICULDADE_DURA: 2,
}

# Opinião mínima para aceitar a paz. Quem aceita com opinião baixa larga a guerra antes, então o
# limiar alto é o rival duro. A proposta e a recusa da paz são da diplomacia; este número é a
# régua do rival, exposta para ela e para a partida consultarem sem repetir a tabela.
const LIMIAR_DE_PAZ := {
	DIFICULDADE_BRANDA: 40,
	DIFICULDADE_NORMAL: 55,
	DIFICULDADE_DURA: 70,
}


# Traduz a string da configuração da partida para o id interno, tolerante a valor vazio e a
# valor desconhecido: a chave ausente, "" ou um texto que não é nível nenhum jogam o normal, que
# é o comportamento de antes. Aceita espaço nas pontas e qualquer caixa porque o valor pode vir
# da tela, do save ou de uma ferramenta, e a partida não pode trocar de nível por causa disso.
static func dificuldade_de_configuracao(valor) -> String:
	var pedido := str(valor).strip_edges().to_lower()
	for nivel in DIFICULDADES:
		if pedido == String(nivel):
			return String(nivel)
	return DIFICULDADE_PADRAO


static func janela_de_tranquilidade(dificuldade := DIFICULDADE_NORMAL) -> int:
	return int(JANELA_DE_TRANQUILIDADE.get(dificuldade_de_configuracao(dificuldade), 0))


static func limiar_de_ataque(dificuldade := DIFICULDADE_NORMAL) -> int:
	return int(LIMIAR_DE_ATAQUE.get(dificuldade_de_configuracao(dificuldade), VIDA_PARA_ATACAR))


static func raio_de_ameaca(dificuldade := DIFICULDADE_NORMAL) -> int:
	return int(RAIO_DE_AMEACA_POR_DIFICULDADE.get(dificuldade_de_configuracao(dificuldade), RAIO_AMEACA))


static func piso_de_tropas(dificuldade := DIFICULDADE_NORMAL) -> int:
	return int(PISO_DE_TROPAS_NA_CORRIDA.get(dificuldade_de_configuracao(dificuldade), 0))


static func limiar_de_paz(dificuldade := DIFICULDADE_NORMAL) -> int:
	return int(LIMIAR_DE_PAZ.get(dificuldade_de_configuracao(dificuldade), LIMIAR_DE_PAZ[DIFICULDADE_NORMAL]))


# A janela segura o primeiro golpe, e não a defesa: rival que já está em guerra, que a visão
# opcional "guerra" informa, responde no mesmo turno. Sem essa porta a branda ficaria de saco de
# pancada até o turno 40, que é pior para o dono do que a agressividade que ele reclamou.
static func pode_declarar_guerra(turno: int, dificuldade := DIFICULDADE_NORMAL, em_guerra := false) -> bool:
	if em_guerra:
		return true
	return turno >= janela_de_tranquilidade(dificuldade)


static func aceita_paz(opiniao: int, dificuldade := DIFICULDADE_NORMAL) -> bool:
	return opiniao >= limiar_de_paz(dificuldade)


# Retrato numérico do nível, para a tela de opções e para a prova lerem os quatro números de uma
# vez sem conhecer as tabelas por dentro. Devolve o id já normalizado, então quem chama com
# texto vazio ou desconhecido recebe o retrato do normal.
static func ajustes(dificuldade := DIFICULDADE_NORMAL) -> Dictionary:
	var nivel := dificuldade_de_configuracao(dificuldade)
	return {
		"dificuldade": nivel,
		"janela_de_tranquilidade": janela_de_tranquilidade(nivel),
		"limiar_de_ataque": limiar_de_ataque(nivel),
		"raio_de_ameaca": raio_de_ameaca(nivel),
		"piso_de_tropas": piso_de_tropas(nivel),
		"limiar_de_paz": limiar_de_paz(nivel),
	}


static func planejar(visao: Dictionary, dificuldade := DIFICULDADE_NORMAL) -> Array:
	var nivel := dificuldade_de_configuracao(dificuldade)
	var dono := int(visao.get("dono", 1))
	var cidades: Array = _do_dono(visao.get("cidades", []), dono)
	var unidades: Array = _do_dono(visao.get("unidades", []), dono)
	var cidades_inimigas: Array = _de_outros(visao.get("cidades", []), dono)
	var inimigos: Array = _de_outros(visao.get("unidades", []), dono)
	var usados := {}
	var saida: Array = []
	# Memória dos passos deste plano: a mesma peça e o mesmo alvo são consultados por mais de
	# uma fase, e a busca em passos é a conta que domina o turno. A memória morre no fim do
	# plano, então a IA continua sem estado entre turnos e entre partidas.
	var passos := {}
	# Um campo só de cidades para a fundação e a caminhada: as duas perguntam a distância em
	# passos até a cidade mais próxima, do mesmo conjunto de cidades. Antes a fundação pagava
	# uma busca na grade inteira por colono, e a caminhada pagava a sua.
	var todas: Array = []
	todas.append_array(cidades)
	todas.append_array(cidades_inimigas)
	# O censo vem pronto da visão quando ele foi montado pelo jogo, que o guarda por versão da
	# geometria: os cinco donos do turno perguntam a mesma coisa, e a busca é cara. Visão montada
	# à mão, como a das ferramentas, não traz o campo e cai na conta de sempre.
	var mapa_cidades: Dictionary = visao.get("mapa_de_cidades", {})
	if mapa_cidades.is_empty():
		mapa_cidades = _mapa_multi(visao, _tiles_de(todas))
	# Duas perguntas que a produção e a marcha fazem com a mesma resposta no plano inteiro: o censo
	# de casas que aceitam obra é do dono e não muda entre fases, e "perto de inimigo" é a distância
	# até a peça inimiga mais próxima, que serve tanto ao limite de ameaça da cidade quanto ao de
	# guarnição da peça. As duas eram refeitas dentro das fases: o censo uma vez na produção e mais
	# uma por trabalhador, o campo de inimigo uma vez em cada fase. O raio do campo é o maior dos
	# dois limites, então a casa que cada fase lê continua a mesma e a que fica de fora responde
	# LONGE, como antes.
	var casas_de_obra := _casas_de_obra(visao)
	# O raio de ameaça é do nível: o normal devolve o 4 de antes, a branda enxerga mais perto (e
	# por isso se arma menos) e a dura enxerga mais longe (e por isso se arma mais). O campo é
	# montado com o maior raio entre o da ameaça e o da guarnição, que é o mesmo 4 do normal.
	var raio := raio_de_ameaca(nivel)
	var perto_de_inimigo := _mapa_multi(visao, _tiles_de(inimigos), maxi(raio, RAIO_GUARNICAO))
	saida.append_array(_producao(visao, cidades, unidades, casas_de_obra, perto_de_inimigo, nivel))
	# Tratado em vigor fecha o ataque para os dois lados no motor: planejar ataque agora só
	# produziria ordem recusada, que aparece na tela como IA desalinhada. A janela de
	# tranquilidade é o segundo cadeado, e só a branda tem janela maior que zero.
	if not bool(visao.get("tratado", false)) and pode_declarar_guerra(int(visao.get("turno", 1)), nivel, bool(visao.get("guerra", false))):
		saida.append_array(_ataques(visao, unidades, cidades_inimigas, inimigos, usados, limiar_de_ataque(nivel)))
	saida.append_array(_fundacoes(visao, unidades, cidades, cidades_inimigas, usados, mapa_cidades))
	saida.append_array(_caminhadas(visao, unidades, cidades, cidades_inimigas, usados, mapa_cidades))
	# Obra de terreno vem antes da marcha: é a marcha que levava o trabalhador embora da casa e
	# cancelava a obra no turno seguinte, então quem ganha obra neste turno não anda neste turno.
	saida.append_array(_melhorias(visao, unidades, usados))
	saida.append_array(_marchas(visao, unidades, cidades, cidades_inimigas, inimigos, usados, passos, casas_de_obra, perto_de_inimigo))
	saida = _uma_casa_por_movimento(saida)
	var pesquisa := _pesquisa(visao, dono)
	if not pesquisa.is_empty():
		saida.append(pesquisa)
	return saida


# ------------------------------------------------------------------ casa única

static func _uma_casa_por_movimento(comandos: Array) -> Array:
	# Uma casa por unidade no fim do turno. Duas ordens de mover para o mesmo tile seriam a
	# segunda recusada pelo jogo, e a recusa vira aviso na tela do jogador. Fica a primeira,
	# que é a da fase de maior prioridade (colono antes de militar), e o resto do plano não muda.
	var reservadas := {}
	var saida: Array = []
	for bruto in comandos:
		if typeof(bruto) != TYPE_DICTIONARY or String(bruto.get("tipo", "")) != "mover":
			saida.append(bruto)
			continue
		var destino: Vector2i = bruto.get("destino", Vector2i(-1, -1))
		if reservadas.has(destino):
			continue
		reservadas[destino] = true
		saida.append(bruto)
	return saida


# ------------------------------------------------------------------ produção

static func _producao(visao: Dictionary, cidades: Array, unidades: Array, casas_de_obra: Dictionary, perto_de_inimigo: Dictionary, dificuldade := DIFICULDADE_NORMAL) -> Array:
	var opcoes: Dictionary = visao.get("producao_disponivel", {})
	var raio := raio_de_ameaca(dificuldade)
	var piso := piso_de_tropas(dificuldade)
	var dono := int(visao.get("dono", -1))
	var teto := int(visao.get("teto_unidades", 0))
	var minhas := 0
	var colono_vivo := false
	var trabalhadores := 0
	var militares := 0
	var batedores := 0
	# O batedor é contado à parte e não entra em `militares`: ele tem classe militar e força 5,
	# então contava como tropa, era o mais barato da lista e virava exército de reconhecimento no
	# ataque, que é o scout rush. Carro de guerra não é batedor e continua em `militares`.
	for bruto in unidades:
		var u: Dictionary = bruto
		if dono >= 0 and int(u.get("dono", dono)) != dono:
			continue
		minhas += 1
		if String(u.get("tipo", "")) == "colono":
			colono_vivo = true
		if String(u.get("tipo", "")) == "trabalhador":
			trabalhadores += 1
		if _e_batedor(u):
			batedores += 1
		elif String(u.get("classe", "")) == "militar":
			militares += 1
	# Trabalhador na fila conta como vivo: a cidade leva vários turnos para pagar os 25 de custo, e
	# sem esta conta cada cidade com fila vazia pedia o seu no mesmo turno e o teto de dois virava
	# cinco vivos. Medido na sonda de 60 turnos antes desta linha.
	for bruto in cidades:
		var fila := String((bruto as Dictionary).get("fila", ""))
		if fila == "trabalhador":
			trabalhadores += 1
		# Batedor na fila também conta: a cidade vizinha não pode pedir um segundo enquanto o
		# primeiro ainda não saiu, que era o outro caminho do scout rush.
		if fila == "batedor":
			batedores += 1
	# Decisão do dono: o rival constrói melhoria como o jogador. Para isso precisa de trabalhador, e
	# trabalhador só é pedido quando existe obra para ele: casa do próprio dono, fora do centro,
	# ainda limpa, com terreno e tecnologia que aceitam alguma melhoria da tabela. Sem essa conta a
	# cidade gastava produção num civil parado na praça. Teto: um por cidade, no máximo dois vivos.
	# O censo e o campo de inimigo chegam prontos do plano, que os calcula uma vez para as duas fases.
	var teto_trabalhadores := mini(cidades.size(), MAX_TRABALHADORES)
	# Teto zero quer dizer sem teto: o espaço livre fica grande em vez de virar caso especial.
	var livre := LONGE
	if teto > 0:
		livre = teto - minhas
	# A maravilha que o dono pode erguer neste turno, por id: a linha dela chega na mesma lista da
	# unidade e do edifício e o jogo já tirou a bloqueada, então o conjunto é o que a cidade pode
	# de fato enfileirar. O id da maravilha é global, e é ele que reconhece a obra que já está na
	# fila de alguma cidade do dono.
	var maravilhas: Dictionary = _ids_das_maravilhas(opcoes)
	var maravilha_em_jogo: String = _maravilha_na_fila(cidades, maravilhas)
	var saida: Array = []
	for bruto in cidades:
		var cidade: Dictionary = bruto
		if String(cidade.get("fila", "")) != "":
			continue
		var id := int(cidade.get("id", -1))
		if not opcoes.has(id):
			continue
		var itens: Array = opcoes[id]
		if itens.is_empty():
			continue
		var tile: Vector2i = cidade.get("tile", Vector2i(-1, -1))
		var ameaca := int(perto_de_inimigo.get(tile, LONGE)) <= raio
		var item := ""
		if ameaca:
			item = _mais_barato(itens, "militar")
		# Piso de tropa em tempo de paz da dura: o exército cresce antes de qualquer outra coisa,
		# então o ataque chega com mais peça. Zero no normal e na branda deixa a cadeia de antes
		# intacta, e a corrida de obras do normal continua entrando na frente como sempre entrou.
		# O `livre > 0` é o teto de unidades: sem ele a cidade no teto pedia tropa que a regra ia
		# recusar, e a produção se perdia.
		if item == "" and livre > 0 and militares < piso * cidades.size():
			item = _mais_barato(itens, "militar")
		# A corrida de obras da vitória por construção entra antes do crescimento: obra que falta
		# é o que fecha a partida, e a lista chega vazia no modo de tecnologias, então o caminho
		# de antes continua idêntico. Obra ainda bloqueada não está em `itens`, e aí a escolha
		# segue a cadeia de sempre. A guarnição vem antes da obra: enquanto a tropa não chega ao
		# piso, a cidade faz tropa, e só depois entrega a produção inteira à obra que fecha a
		# corrida. Sem esse piso o rival que alcançava a faixa Dominante trocava o exército por
		# uma obra de custo alto e passava a partida inteira parado.
		if item == "" and militares >= maxi(GUARNICAO_DA_CORRIDA, cidades.size() + 1):
			item = _obra_da_corrida(itens, visao.get("vitoria_obras", []))
		# Cidade infeliz compra felicidade antes de qualquer outra coisa, e cidade sem espaço
		# para unidade compra edifício. Era o que faltava: o pedido de unidade no teto era
		# recusado e a produção da cidade se perdia, então a IA terminava com zero edifício.
		if item == "" and int(cidade.get("felicidade", 4)) <= 0:
			item = _melhor_edificio(itens, true)
		# A maravilha é a obra que o rival faz com a produção sobrando: entra só na cidade sem
		# vaga de tropa, nunca com inimigo perto e nunca com outra já na fila ou já pedida neste
		# plano. Assim ela disputa a vez com o edifício de verdade, mas não come a vaga da tropa
		# quando o rival está sob ataque, que é a hora de gastar produção em defesa.
		if item == "" and livre <= 0 and not ameaca and maravilha_em_jogo == "":
			item = _maravilha_da_vez(itens)
			if item != "":
				maravilha_em_jogo = item
		if item == "" and livre <= 0:
			item = _melhor_edificio(itens, false)
		if item == "" and cidades.size() < MAX_CIDADES and not colono_vivo:
			item = _por_id(itens, "colono")
		# Trabalhador entra depois do colono e antes do mais barato: sem obra para fazer, a cidade
		# continua escolhendo a peça mais barata como sempre escolheu.
		if item == "" and livre > 0 and trabalhadores < teto_trabalhadores and not casas_de_obra.is_empty():
			item = _por_id(itens, "trabalhador")
		# O batedor entra como reconhecimento e antes do mais barato: sem este passo explícito ele
		# voltava a ser escolhido pelo mais barato (custa o mesmo que o guerreiro e vence no
		# desempate por nome), que era o scout rush. Um por dono, vivo ou na fila; depois disso o
		# passo do mais barato escolhe tropa de verdade.
		if item == "" and livre > 0 and batedores < MAX_BATEDORES:
			item = _por_id(itens, "batedor")
		if item == "" and livre > 0:
			# Com uma maravilha já em jogo, o passo do mais barato não abre a segunda: a obra
			# única sai da lista e a cidade escolhe entre o que sobrou.
			if maravilha_em_jogo == "":
				item = _mais_barato(itens, "")
			else:
				item = _mais_barato_sem_maravilha(itens)
			if maravilhas.has(item):
				maravilha_em_jogo = item
		if item == "":
			# Sem edifício disponível e sem espaço, a unidade fica na fila e espera o teto
			# abrir: o progresso para no custo, então nada se perde.
			item = _melhor_edificio(itens, false)
		if item == "":
			item = _mais_barato(itens, "militar")
		if item == "":
			continue
		saida.append({"tipo": "produzir", "cidade": id, "item": item})
		if item == "colono":
			colono_vivo = true
		# O teto de trabalhador vale para o que já existe e para o que este plano pediu: sem esta
		# linha quatro cidades com fila vazia pediam trabalhador no mesmo turno e o teto de dois
		# virava quatro vivos. Medido na sonda de 60 turnos: 5 trabalhadores vivos com teto 2.
		if item == "trabalhador":
			trabalhadores += 1
		# O batedor pedido neste plano também ocupa o teto, pela mesma razão do trabalhador: sem
		# esta linha a segunda cidade sem fila pedia o dela no mesmo turno.
		if item == "batedor":
			batedores += 1
	return saida


# Edifício mais barato da lista, com a opção de exigir que ele dê felicidade. A escolha olha
# o `tipo` e não a `classe`, porque edifício não tem classe: é o que separa esta função de
# _mais_barato, que filtra unidade por classe militar ou civil.
static func _melhor_edificio(itens: Array, exigir_felicidade: bool) -> String:
	var melhor := ""
	var melhor_custo := LONGE
	for bruto in itens:
		var item: Dictionary = bruto
		if String(item.get("tipo", "")) != "edificio":
			continue
		if exigir_felicidade and int(item.get("felicidade", 0)) <= 0:
			continue
		var custo := int(item.get("custo", LONGE))
		var id := String(item.get("id", ""))
		if custo < melhor_custo or (custo == melhor_custo and _antes_texto(id, melhor)):
			melhor_custo = custo
			melhor = id
	return melhor


# Obra da corrida que a cidade pode erguer agora: a mais barata entre as que ainda faltam ao
# dono. Lista vazia (modo de tecnologias, ou corrida completa) devolve "", e a escolha segue a
# cadeia de sempre. Obra bloqueada por tecnologia nem chega aqui: o jogo já a tirou de `itens`.
static func _obra_da_corrida(itens: Array, faltam: Array) -> String:
	var melhor := ""
	var melhor_custo := LONGE
	for bruto in itens:
		var item: Dictionary = bruto
		var id := String(item.get("id", ""))
		if not faltam.has(id):
			continue
		var custo := int(item.get("custo", LONGE))
		if custo < melhor_custo or (custo == melhor_custo and _antes_texto(id, melhor)):
			melhor_custo = custo
			melhor = id
	return melhor


# Ids da maravilha que o dono pode erguer agora: a linha da maravilha vem na mesma lista da
# unidade e do edifício, e o jogo já tirou dela a obra bloqueada por tecnologia ou já erguida,
# então o conjunto é o que a cidade pode de fato enfileirar. O id da maravilha é global, e é ele
# que reconhece a obra que já está na fila de qualquer cidade do dono.
static func _ids_das_maravilhas(opcoes: Dictionary) -> Dictionary:
	var maravilhas := {}
	for chave in opcoes.keys():
		var itens: Array = opcoes[chave]
		for bruto in itens:
			var item: Dictionary = bruto
			if String(item.get("tipo", "")) != "maravilha":
				continue
			# A guarda repete a regra do bloqueio, para linha com motivo nunca virar obra pedida.
			if String(item.get("bloqueio", "")) != "":
				continue
			maravilhas[String(item.get("id", ""))] = true
	return maravilhas


# A maravilha que já está na fila de alguma cidade do dono, ou "" quando a corrida está livre. A
# fila guarda o id do item, e o conjunto de ids de maravilha diz qual deles é obra única: é o
# mesmo cuidado do trabalhador na fila, que conta como vivo.
static func _maravilha_na_fila(cidades: Array, maravilhas: Dictionary) -> String:
	for bruto in cidades:
		var cidade: Dictionary = bruto
		var na_fila := String(cidade.get("fila", ""))
		if maravilhas.has(na_fila):
			return na_fila
	return ""


# A maravilha mais barata que a cidade pode começar agora, com o id desempatando como no resto do
# arquivo. A barata é a que a cidade paga em menos turnos e a que perde a corrida para outro povo
# mais tarde: o Legado da obra sai do custo, então a barata também é a que rende mais cedo.
static func _maravilha_da_vez(itens: Array) -> String:
	var melhor := ""
	var melhor_custo := LONGE
	for bruto in itens:
		var item: Dictionary = bruto
		if String(item.get("tipo", "")) != "maravilha":
			continue
		if String(item.get("bloqueio", "")) != "":
			continue
		var custo := int(item.get("custo", LONGE))
		var id := String(item.get("id", ""))
		if custo < melhor_custo or (custo == melhor_custo and _antes_texto(id, melhor)):
			melhor_custo = custo
			melhor = id
	return melhor


# O item mais barato da lista sem nenhuma maravilha, para o passo que escolhe entre o que sobrou
# quando o plano já tem uma obra única em jogo e não pode abrir a segunda. Lista só de maravilha
# devolve "", e a cadeia cai no edifício como cai quando a lista está vazia.
static func _mais_barato_sem_maravilha(itens: Array) -> String:
	var melhor := ""
	var melhor_custo := LONGE
	for bruto in itens:
		var item: Dictionary = bruto
		if String(item.get("tipo", "")) == "maravilha":
			continue
		# O batedor tem passo próprio na produção: aqui ele seria o mais barato da vez e
		# consumiria a vaga de tropa ou de edifício sem fazer o trabalho de nenhum dos dois.
		if _e_batedor(item):
			continue
		var custo := int(item.get("custo", LONGE))
		var id := String(item.get("id", ""))
		if custo < melhor_custo or (custo == melhor_custo and _antes_texto(id, melhor)):
			melhor_custo = custo
			melhor = id
	return melhor


static func _mais_barato(itens: Array, classe: String) -> String:
	# O batedor nunca é o mais barato da vez, nem como tropa nem como escolha geral: ele tem
	# classe militar e custa o mesmo que o guerreiro, então venceria o desempate por nome e
	# voltaria a ser o exército. O passo dele na produção é o único que o pede.
	var melhor := ""
	var melhor_custo := LONGE
	for bruto in itens:
		var item: Dictionary = bruto
		if _e_batedor(item):
			continue
		if classe != "" and String(item.get("classe", "")) != classe:
			continue
		var custo := int(item.get("custo", LONGE))
		var id := String(item.get("id", ""))
		if custo < melhor_custo or (custo == melhor_custo and _antes_texto(id, melhor)):
			melhor_custo = custo
			melhor = id
	return melhor


static func _por_id(itens: Array, procurado: String) -> String:
	for bruto in itens:
		var item: Dictionary = bruto
		if String(item.get("id", "")) == procurado:
			return procurado
	return ""


static func _antes_texto(a: String, b: String) -> bool:
	if b == "":
		return true
	return a < b


# O batedor é a peça que a produção, o ataque e a marcha tratam fora da classe militar. A
# pergunta olha os dois campos porque serve à unidade da visão, onde o tipo da peça mora em
# `tipo`, e ao item de produção, onde `tipo` é a categoria ("unidade") e o id do catálogo mora
# em `id`. Carro de guerra tem id e tipo próprios: ele substitui o batedor, mas luta como tropa.
static func _e_batedor(entrada: Dictionary) -> bool:
	return str(entrada.get("tipo", "")) == "batedor" or str(entrada.get("id", "")) == "batedor"


# ------------------------------------------------------------------- combate

static func _ataques(visao: Dictionary, unidades: Array, cidades_inimigas: Array, inimigos: Array, usados: Dictionary, limiar_de_vida := VIDA_PARA_ATACAR) -> Array:
	var saida: Array = []
	# O jogo aplica as ordens em sequencia: o alvo de um ataque pode morrer antes do proximo,
	# e o tile vazio faz a segunda ordem ser recusada e virar aviso na tela do jogador. A IA
	# planeja o turno inteiro de uma vez, entao considera o tile atacado consumido e nunca
	# emite segundo ataque para o mesmo alvo, do mesmo jeito que _uma_casa_por_movimento
	# reserva uma casa por unidade.
	var alvos_consumidos := {}
	for bruto in unidades:
		var u: Dictionary = bruto
		var id := int(u.get("id", -1))
		if usados.has(id):
			continue
		if int(u.get("movimentos", 0)) <= 0:
			continue
		if int(u.get("forca", 0)) <= 0:
			continue
		# O batedor não recebe ordem de atacar em nenhum nível: ele é reconhecimento, e o ataque
		# dele era o scout rush que o item 9 do doc 100 reclamou. Quem ataca é a tropa.
		if _e_batedor(u):
			continue
		var origem: Vector2i = u.get("tile", Vector2i(-1, -1))
		# A fase de ataque só pergunta se o alvo está dentro do alcance da peça, então a busca
		# para no anel do alcance em vez de varrer a grade inteira. A resposta é a mesma: casa
		# fora do alcance continua fora do dicionário, e quem pergunta já lia a ausência como
		# LONGE, que é maior que o alcance.
		var da_peca := _passos_ate(visao, origem, int(u.get("alcance", 1)))
		var alvo := _escolher_alvo(u, da_peca, cidades_inimigas, inimigos, alvos_consumidos, limiar_de_vida)
		if alvo.x < 0:
			continue
		saida.append({"tipo": "atacar", "unidade": id, "alvo": alvo})
		alvos_consumidos[alvo] = true
		usados[id] = true
	return saida


static func _escolher_alvo(u: Dictionary, passos: Dictionary, cidades_inimigas: Array, inimigos: Array, alvos_consumidos: Dictionary, limiar_de_vida := VIDA_PARA_ATACAR) -> Vector2i:
	var vida := int(u.get("vida", 0))
	var alcance := int(u.get("alcance", 1))
	var escolhido := {}
	for bruto in inimigos:
		var inimigo: Dictionary = bruto
		var tile: Vector2i = inimigo.get("tile", Vector2i(-1, -1))
		if alvos_consumidos.has(tile):
			continue
		var dist := int(passos.get(tile, LONGE))
		if dist > alcance:
			continue
		var candidato := {"tile": tile, "vida": int(inimigo.get("vida", 100)), "cidade": false, "dist": dist}
		if not _pode_atacar(vida, candidato, limiar_de_vida):
			continue
		if escolhido.is_empty() or _alvo_melhor(candidato, escolhido):
			escolhido = candidato
	for bruto in cidades_inimigas:
		var cidade: Dictionary = bruto
		var tile: Vector2i = cidade.get("tile", Vector2i(-1, -1))
		if alvos_consumidos.has(tile):
			continue
		var dist := int(passos.get(tile, LONGE))
		if dist > alcance:
			continue
		var candidato := {"tile": tile, "vida": int(cidade.get("vida", 100)), "cidade": true, "dist": dist}
		if not _pode_atacar(vida, candidato, limiar_de_vida):
			continue
		if escolhido.is_empty() or _alvo_melhor(candidato, escolhido):
			escolhido = candidato
	if escolhido.is_empty():
		return Vector2i(-1, -1)
	return escolhido.get("tile", Vector2i(-1, -1))


static func _pode_atacar(vida: int, alvo: Dictionary, limiar_de_vida := VIDA_PARA_ATACAR) -> bool:
	var vida_do_alvo := int(alvo.get("vida", 100))
	if vida >= limiar_de_vida:
		return true
	if vida_do_alvo >= VIDA_DO_ALVO_FRACO:
		return false
	return true


static func _nota_do_alvo(alvo: Dictionary) -> int:
	# Cidade inimiga já caída é o alvo número um quando está adjacente.
	if bool(alvo.get("cidade", false)) and int(alvo.get("vida", 100)) < VIDA_DO_ALVO_FRACO and int(alvo.get("dist", LONGE)) <= 1:
		return 0
	return 1


static func _alvo_melhor(candidato: Dictionary, atual: Dictionary) -> bool:
	var nota := _nota_do_alvo(candidato)
	var nota_atual := _nota_do_alvo(atual)
	if nota != nota_atual:
		return nota < nota_atual
	var vida := int(candidato.get("vida", 100))
	var vida_atual := int(atual.get("vida", 100))
	if vida != vida_atual:
		return vida < vida_atual
	var dist := int(candidato.get("dist", LONGE))
	var dist_atual := int(atual.get("dist", LONGE))
	if dist != dist_atual:
		return dist < dist_atual
	return _antes(candidato.get("tile", Vector2i(-1, -1)), atual.get("tile", Vector2i(-1, -1)))


# ----------------------------------------------------------------- fundação

static func _fundacoes(visao: Dictionary, unidades: Array, cidades: Array, cidades_inimigas: Array, usados: Dictionary, mapa_cidades: Dictionary) -> Array:
	var saida: Array = []
	if cidades.size() >= MAX_CIDADES:
		return saida
	var todas: Array = []
	todas.append_array(cidades)
	todas.append_array(cidades_inimigas)
	for bruto in unidades:
		var u: Dictionary = bruto
		var id := int(u.get("id", -1))
		if usados.has(id):
			continue
		if String(u.get("tipo", "")) != "colono":
			continue
		var tile: Vector2i = u.get("tile", Vector2i(-1, -1))
		if not _cidade_em(todas, tile).is_empty():
			continue
		if _unidade_vizinha(visao, id, tile, int(visao.get("dono", 1))):
			continue
		if not _espaco_para_cidade(mapa_cidades, tile):
			continue
		saida.append({"tipo": "fundar", "unidade": id})
		usados[id] = true
	return saida


static func _unidade_vizinha(visao: Dictionary, id: int, tile: Vector2i, dono: int) -> bool:
	# Olha a visão inteira, e não a lista de unidades do dono: unidade do próprio lado não
	# impede fundar, ela é a guarnição natural da cidade. Só a do outro lado pesa, porque
	# cidade fundada ao lado de tropa inimiga nasce sitiada. A guarda antiga olhava as duas,
	# e aí o colono ficava travado para sempre quando o guerreiro inicial parava na casa
	# vizinha e não tinha para onde sair: as duas unidades se esperavam no lugar até o
	# turno 300, e a partida terminava sem ninguém ter fundado cidade.
	var vizinhos: Array = _vizinhos(visao, tile)
	for bruto in visao.get("unidades", []):
		var outra: Dictionary = bruto
		if int(outra.get("id", -1)) == id:
			continue
		if int(outra.get("dono", -1)) == dono:
			continue
		if vizinhos.has(outra.get("tile", Vector2i(-1, -1))):
			return true
	return false


static func _espaco_para_cidade(mapa_cidades: Dictionary, tile: Vector2i) -> bool:
	# `mapa_cidades` é a distância em passos até a cidade mais próxima do conjunto todo, meu e
	# inimigo, o mesmo campo que a caminhada usa. Duas casas de distância é a regra de espaço.
	return int(mapa_cidades.get(tile, LONGE)) >= DISTANCIA_ENTRE_CIDADES


# ---------------------------------------------------------- colono sem alvo

static func _caminhadas(visao: Dictionary, unidades: Array, cidades: Array, cidades_inimigas: Array, usados: Dictionary, mapa_cidades: Dictionary) -> Array:
	var saida: Array = []
	var ocupados := _tiles_ocupados(cidades, cidades_inimigas, unidades)
	for bruto in unidades:
		var u: Dictionary = bruto
		var id := int(u.get("id", -1))
		if usados.has(id):
			continue
		if String(u.get("tipo", "")) != "colono":
			continue
		var movimentos := int(u.get("movimentos", 0))
		if movimentos <= 0:
			continue
		var pos: Vector2i = u.get("tile", Vector2i(-1, -1))
		var alcancaveis := _distancias(visao, pos, movimentos)
		var melhor := pos
		var melhor_nota := int(mapa_cidades.get(pos, LONGE))
		for chave in alcancaveis.keys():
			var p: Vector2i = chave
			if p == pos:
				continue
			if int(alcancaveis[p]) > movimentos:
				continue
			if ocupados.has(p):
				continue
			# Espaço entre cidades: `mapa_cidades` é a distância em passos até a cidade mais
			# próxima, a mesma conta que `_espaco_para_cidade` fazia com uma busca inteira por
			# casa candidata, então a regra de duas casas de distância continua a mesma e a
			# distância já está na mão.
			var nota := int(mapa_cidades.get(p, LONGE))
			if nota < DISTANCIA_ENTRE_CIDADES:
				continue
			# Empate não se desempata: vence a primeira casa de nota máxima na ordem em que
			# `_distancias` descobriu as casas, que é a ordem do dicionário antigo. A comparação é
			# estrita de propósito, igual à do plano de antes dos baldes: qualquer critério a mais
			# aqui troca a casa escolhida e muda a partida inteira.
			if nota > melhor_nota:
				melhor_nota = nota
				melhor = p
		if melhor != pos:
			saida.append({"tipo": "mover", "unidade": id, "destino": melhor})
			usados[id] = true
	return saida


# ---------------------------------------------------------------- melhorias

static func _melhorias(visao: Dictionary, unidades: Array, usados: Dictionary) -> Array:
	# Obra de terreno é ordem de uma casa só: o trabalhador ergue a melhoria na casa em que está,
	# e o motor não deixa ele escolher outra. Por isso o passo olha a casa da peça, e não o mapa:
	# trabalhador parado em casa que a regra não aceita não recebe ordem de obra, e a marcha o leva
	# até uma casa que aceita (decisão do dono: o rival constrói melhoria como o jogador). O que a
	# regra aceita vem do catálogo que a visão carrega, e não de uma tabela escrita de novo aqui.
	var saida: Array = []
	var catalogo: Dictionary = visao.get("melhorias", {})
	if catalogo.is_empty():
		return saida
	var dono := int(visao.get("dono", 1))
	var grade: Dictionary = visao.get("grade", {})
	var concluidas: Array = visao.get("tecnologias_concluidas", [])
	for bruto in unidades:
		var u: Dictionary = bruto
		var id := int(u.get("id", -1))
		if usados.has(id):
			continue
		if String(u.get("tipo", "")) != "trabalhador":
			continue
		# Obra em curso ocupa a peça: sair da casa cancela o trabalho, então o turno dela é
		# ficar parada. Sem esta marca a marcha levava o trabalhador embora e a obra morria todo
		# turno, que era o trabalhador andando e dormindo sem erguer nada.
		if not String(u.get("obra_id", "")).is_empty():
			usados[id] = true
			continue
		var casa: Vector2i = u.get("tile", Vector2i(-1, -1))
		var info: Dictionary = grade.get(casa, {})
		# Casa de outro dono e centro de cidade são recusa do motor: nem chega a pedir.
		if int(info.get("dono", -1)) != dono:
			continue
		if bool(info.get("centro", false)):
			continue
		var melhoria := _obra_que_cabe(catalogo, String(info.get("tipo", "")), concluidas,
			String(info.get("melhoria", "")), _encosta_na_agua_na_visao(grade, casa))
		if melhoria.is_empty():
			continue
		saida.append({"tipo": "melhorar", "unidade": id, "melhoria": melhoria})
		usados[id] = true
	return saida


static func _obra_que_cabe(catalogo: Dictionary, tipo: String, concluidas: Array, melhoria_da_casa: String, encosta_na_agua: bool = false) -> String:
	# A mesma resposta de MELHORIAS.pode_construir, montada com os campos que a visão carrega:
	# a visão traz o que cada melhoria exige (`requer`), onde cabe (`onde`), quanto demora
	# (`turnos`) e se ela só cabe na costa (`costa`), e o estado da casa vem na grade. A regra
	# continua numa versão só, a do módulo de melhorias; a prova compara as duas respostas em
	# toda combinação de melhoria, terreno e tecnologia, então divergência aqui vira falha de
	# prova e não ordem recusada no jogo. Água e montanha caem sozinhas: não estão no `onde` de
	# melhoria nenhuma, e o porto cai pela costa quando a casa não encosta em água.
	if not melhoria_da_casa.is_empty():
		return ""
	# Regra de escolha, nesta ordem: obra que rende primeiro, obra mais curta depois, id desempata.
	# A estrada da fatia 11 não soma rendimento nenhum, ela só corta o custo de movimento, então
	# ela nunca tira o lugar da mina na colina: sem essa ordem o rival gastaria os turnos dele
	# asfaltando a casa em vez de produzindo. A estrada continua sendo a escolha quando é a única
	# que cabe, que é o caso da casa cuja tecnologia abre estrada e não abre rendimento.
	var melhor := ""
	var melhor_rende := false
	var melhor_turnos := LONGE
	for chave in catalogo.keys():
		var no_variante: Variant = catalogo[chave]
		if typeof(no_variante) != TYPE_DICTIONARY:
			continue
		var no: Dictionary = no_variante
		var onde: Array = no.get("onde", [])
		if not onde.has(tipo):
			continue
		if bool(no.get("costa", false)) and not encosta_na_agua:
			continue
		var tecnologia := String(no.get("requer", ""))
		if not tecnologia.is_empty() and not concluidas.has(tecnologia):
			continue
		var id := String(no.get("id", chave))
		var turnos := int(no.get("turnos", 0))
		var rende := false
		var rendimento: Variant = no.get("rendimento", {})
		if typeof(rendimento) == TYPE_DICTIONARY:
			for chave_de_renda in (rendimento as Dictionary).keys():
				if int((rendimento as Dictionary)[chave_de_renda]) > 0:
					rende = true
					break
		var ganha := false
		if melhor.is_empty() or (rende and not melhor_rende):
			ganha = true
		elif rende == melhor_rende:
			ganha = turnos < melhor_turnos or (turnos == melhor_turnos and _antes_texto(id, melhor))
		if ganha:
			melhor = id
			melhor_rende = rende
			melhor_turnos = turnos
	return melhor


static func _casas_de_obra(visao: Dictionary) -> Dictionary:
	# Censo das casas do próprio dono que aceitam obra: fora do centro, ainda limpas, com terreno e
	# tecnologia que aceitam alguma melhoria da tabela que a visão carrega. Serve a duas decisões,
	# a produção do trabalhador (peça sem obra para fazer não se pede) e o destino dele na marcha.
	var casas := {}
	var catalogo: Dictionary = visao.get("melhorias", {})
	if catalogo.is_empty():
		return casas
	var dono := int(visao.get("dono", 1))
	var concluidas: Array = visao.get("tecnologias_concluidas", [])
	var grade: Dictionary = visao.get("grade", {})
	# A pergunta por casa é só "algum item da tabela cabe neste terreno com a tecnologia de hoje",
	# então a tabela é varrida uma vez e vira o conjunto de terrenos que aceitam obra. Antes cada
	# casa pagava a varredura inteira da tabela de novo, e o censo roda mais de uma vez no plano.
	var aceitam := {}
	var aceitam_na_costa := {}
	for chave in catalogo.keys():
		var no_variante: Variant = catalogo[chave]
		if typeof(no_variante) != TYPE_DICTIONARY:
			continue
		var no: Dictionary = no_variante
		var tecnologia := String(no.get("requer", ""))
		if not tecnologia.is_empty() and not concluidas.has(tecnologia):
			continue
		var destino := aceitam_na_costa if bool(no.get("costa", false)) else aceitam
		for tipo_bruto in no.get("onde", []):
			destino[String(tipo_bruto)] = true
	if aceitam.is_empty() and aceitam_na_costa.is_empty():
		return casas
	for chave in grade.keys():
		var p: Vector2i = chave
		var info: Dictionary = grade[p]
		if int(info.get("dono", -1)) != dono:
			continue
		if bool(info.get("centro", false)):
			continue
		if not String(info.get("melhoria", "")).is_empty():
			continue
		var tipo_da_casa := String(info.get("tipo", ""))
		var serve := aceitam.has(tipo_da_casa)
		if not serve and aceitam_na_costa.has(tipo_da_casa):
			serve = _encosta_na_agua_na_visao(grade, p)
		if not serve:
			continue
		casas[p] = true
	return casas


static func _encosta_na_agua_na_visao(grade: Dictionary, casa: Vector2i) -> bool:
	# Vizinho que a visão não carrega conta como seco: a IA não inventa água que não viu, e o
	# porto dela continua sendo escolha de costa conhecida. Os seis passos são os mesmos de
	# mapa.DIRS, escritos aqui porque a IA só enxerga a grade que a visão entregou.
	for passo in [Vector2i(1, 0), Vector2i(1, -1), Vector2i(0, -1),
			Vector2i(-1, 0), Vector2i(-1, 1), Vector2i(0, 1)]:
		var vizinho: Dictionary = grade.get(casa + passo, {})
		if String(vizinho.get("tipo", "")) == "água":
			return true
	return false


static func _casa_de_obra_mais_proxima(visao: Dictionary, pos: Vector2i, ocupados: Dictionary, casas_de_obra: Dictionary) -> Vector2i:
	# A casa que aceita obra mais perto da peça, contada em passos. Casa com unidade em cima ou já
	# reservada por outra peça neste turno não entra: duas peças não disputam a mesma obra. A busca
	# por anel devolve a mesma casa da grade inteira, com o mesmo desempate por (y, x). O censo
	# chega pronto do plano, que o calcula uma vez só em vez de uma vez por trabalhador.
	var livres := {}
	for chave in casas_de_obra.keys():
		var p: Vector2i = chave
		if ocupados.has(p):
			continue
		livres[p] = true
	var achado := _mais_perto_por_anel(visao, pos, livres)
	if achado.is_empty():
		return Vector2i(-1, -1)
	return achado.get("tile", Vector2i(-1, -1))


static func _caminho_ate_casa(visao: Dictionary, pos: Vector2i, casa: Vector2i, movimentos: int, ocupados: Dictionary, passos: Dictionary) -> Vector2i:
	# Caminhada até a casa da obra: o último passo entra na casa, então a reserva que está em
	# `ocupados` não fecha a porta para a peça que chega primeiro, e só ela.
	var passos_da_casa := _passos(visao, casa, passos)
	var atual := int(passos_da_casa.get(pos, LONGE))
	if atual <= 0 or atual >= LONGE:
		return pos
	var alcancaveis := _distancias(visao, pos, movimentos)
	var melhor := pos
	var melhor_dist := atual
	for chave in alcancaveis.keys():
		var p: Vector2i = chave
		if p == pos:
			continue
		if int(alcancaveis[p]) > movimentos:
			continue
		if ocupados.has(p) and p != casa:
			continue
		var d := int(passos_da_casa.get(p, LONGE))
		if d < melhor_dist:
			melhor_dist = d
			melhor = p
	return melhor


# ------------------------------------------------------------------- marcha

static func _marchas(visao: Dictionary, unidades: Array, cidades: Array, cidades_inimigas: Array, inimigos: Array, usados: Dictionary, passos: Dictionary, casas_de_obra: Dictionary, perto_de_inimigo: Dictionary) -> Array:
	var saida: Array = []
	var ocupados := _tiles_ocupados(cidades, cidades_inimigas, unidades)
	# Casa de inimigo também está ocupada: entrar nela é atacar, e atacar é a fase de ataque.
	# Sem isto a marcha escolhia o tile do alvo, o jogo recusava o movimento e a unidade ficava
	# parada ali para sempre, tentando de novo todo turno.
	for bruto in inimigos:
		var inimigo: Dictionary = bruto
		ocupados[Vector2i(inimigo.get("tile", Vector2i(-1, -1)))] = true
	# "Esta cidade está sob ameaça" é a distância até a peça inimiga mais próxima, e todas as
	# cidades do plano fazem a mesma pergunta: o plano já montou esse campo uma vez, com o raio
	# dele que cobre o limite da guarnição, e a marcha lê daqui em vez de refazer a busca.
	for bruto in unidades:
		var u: Dictionary = bruto
		var id := int(u.get("id", -1))
		if usados.has(id):
			continue
		if String(u.get("tipo", "")) == "colono":
			continue
		# Navio planeja no mar e a busca de rota da IA é de terra: mandar trirreme pela grade de
		# terra faria o jogo recusar a ordem todo turno. Enquanto não existe plano naval, a peça
		# fica na água e o turno dela é não pedir nada, que é melhor que pedir o impossível.
		if String(u.get("classe", "")) == "naval":
			continue
		var movimentos := int(u.get("movimentos", 0))
		if movimentos <= 0:
			continue
		var pos: Vector2i = u.get("tile", Vector2i(-1, -1))
		var alvo := Vector2i(-1, -1)
		var destino := pos
		if _e_batedor(u):
			# O batedor não persegue alvo nem guarnição: ele anda para o escuro, que aqui é a
			# casa alcançável mais longe da cidade própria, sem entrar no raio de tropa inimiga
			# e sem encostar em cidade de outro dono.
			destino = _destino_do_batedor(visao, pos, cidades, cidades_inimigas, movimentos, ocupados, passos, perto_de_inimigo)
		elif String(u.get("classe", "")) == "militar":
			var guarnicao := _cidade_ameacada(visao, pos, cidades, perto_de_inimigo)
			alvo = _alvo_da_marcha(visao, pos, cidades, cidades_inimigas, inimigos, guarnicao)
			if alvo.x < 0:
				continue
			destino = _aproximar(visao, pos, alvo, movimentos, ocupados, passos)
		else:
			# Civil fora do colono: o trabalhador vai para a casa própria que aceita obra, e o
			# civil sem casa para trabalhar volta para a cidade mais próxima, que é o de antes.
			destino = _destino_do_civil(visao, u, pos, cidades, movimentos, ocupados, passos, casas_de_obra)
		if destino == pos:
			continue
		saida.append({"tipo": "mover", "unidade": id, "destino": destino})
		usados[id] = true
	return saida


static func _destino_do_civil(visao: Dictionary, u: Dictionary, pos: Vector2i, cidades: Array, movimentos: int, ocupados: Dictionary, passos: Dictionary, casas_de_obra: Dictionary) -> Vector2i:
	# Decisão do dono: o rival constrói melhoria como o jogador. O trabalhador sem obra e sem casa
	# boa debaixo dele anda até a casa própria mais próxima que ainda aceita obra, em vez de
	# recolher para a cidade. A casa entra na mesma marca de ocupação da marcha (`ocupados`), então
	# duas peças não reservam a mesma obra no turno; a que sobra sem casa recolhe como antes.
	if String(u.get("tipo", "")) == "trabalhador":
		var casa := _casa_de_obra_mais_proxima(visao, pos, ocupados, casas_de_obra)
		if casa.x >= 0:
			ocupados[casa] = true
			return _caminho_ate_casa(visao, pos, casa, movimentos, ocupados, passos)
	var alvo := _mais_proximo(visao, pos, cidades)
	if alvo.x < 0:
		return pos
	return _aproximar(visao, pos, alvo, movimentos, ocupados, passos)


static func _cidade_ameacada(visao: Dictionary, pos: Vector2i, cidades: Array, perto_de_inimigo: Dictionary) -> Vector2i:
	# Guarnecer a própria cidade ameaçada mais próxima desta unidade. A busca por anel responde
	# a mesma casa que a grade inteira de distâncias da peça respondia, com o mesmo desempate.
	if cidades.is_empty() or perto_de_inimigo.is_empty():
		return Vector2i(-1, -1)
	var ameacadas := {}
	for bruto in cidades:
		var tile: Vector2i = (bruto as Dictionary).get("tile", Vector2i(-1, -1))
		if _cidade_sob_ameaca(perto_de_inimigo, tile):
			ameacadas[tile] = true
	var achado := _mais_perto_por_anel(visao, pos, ameacadas)
	if achado.is_empty():
		return Vector2i(-1, -1)
	return achado.get("tile", Vector2i(-1, -1))


static func _cidade_sob_ameaca(perto_de_inimigo: Dictionary, tile: Vector2i) -> bool:
	return int(perto_de_inimigo.get(tile, LONGE)) <= RAIO_GUARNICAO


static func _alvo_da_marcha(visao: Dictionary, pos: Vector2i, cidades: Array, cidades_inimigas: Array, inimigos: Array, guarnicao: Vector2i) -> Vector2i:
	if guarnicao.x >= 0:
		return guarnicao
	if not cidades_inimigas.is_empty():
		return _mais_proximo(visao, pos, cidades_inimigas)
	if not inimigos.is_empty():
		return _mais_proximo(visao, pos, inimigos)
	if not cidades.is_empty():
		return _mais_proximo(visao, pos, cidades)
	return Vector2i(-1, -1)


static func _aproximar(visao: Dictionary, pos: Vector2i, alvo: Vector2i, movimentos: int, ocupados: Dictionary, passos: Dictionary) -> Vector2i:
	var passos_do_alvo := _passos(visao, alvo, passos)
	var atual := int(passos_do_alvo.get(pos, LONGE))
	if atual <= 1:
		return pos
	var alcancaveis := _distancias(visao, pos, movimentos)
	var melhor := pos
	var melhor_dist := atual
	for chave in alcancaveis.keys():
		var p: Vector2i = chave
		if p == pos:
			continue
		if int(alcancaveis[p]) > movimentos:
			continue
		if ocupados.has(p):
			continue
		var d := int(passos_do_alvo.get(p, LONGE))
		# Empate não se desempata: vence a primeira casa de menor distância na ordem em que
		# `_distancias` descobriu as casas, que é a ordem do dicionário antigo. Comparação
		# estrita, igual à de antes dos baldes, para a peça parar na mesma casa de sempre.
		if d < melhor_dist:
			melhor_dist = d
			melhor = p
	return melhor


static func _destino_do_batedor(visao: Dictionary, pos: Vector2i, cidades: Array, cidades_inimigas: Array, movimentos: int, ocupados: Dictionary, passos: Dictionary, perto_de_inimigo: Dictionary) -> Vector2i:
	# O batedor não persegue alvo: o destino é a casa alcançável mais longe da cidade própria,
	# medida em passos, e ele só anda se afastar de casa. Comparação estrita com a distância
	# atual faz a peça parar quando chega ao limite do mapa, em vez de tremer entre duas casas
	# no turno seguinte. O raio de guarnição vale para ele como limite, e a vizinhança de cidade
	# de outro dono também: encostar ali é entrar na defesa sem ter tropa para trocar.
	# O destino sai na ordem em que `_distancias` descobre as casas, que é determinística, então
	# a mesma visão devolve o mesmo plano.
	if cidades.is_empty():
		return pos
	var atual := _distancia_do_lar(visao, pos, cidades, passos)
	if atual >= LONGE:
		return pos
	var alcancaveis := _distancias(visao, pos, movimentos)
	var melhor := pos
	var melhor_dist := atual
	for chave in alcancaveis.keys():
		var p: Vector2i = chave
		if p == pos:
			continue
		if int(alcancaveis[p]) > movimentos:
			continue
		if ocupados.has(p):
			continue
		if int(perto_de_inimigo.get(p, LONGE)) <= RAIO_GUARNICAO:
			continue
		if _perto_de_cidade_inimiga(visao, p, cidades_inimigas):
			continue
		var d := _distancia_do_lar(visao, p, cidades, passos)
		if d > melhor_dist:
			melhor_dist = d
			melhor = p
	return melhor


static func _distancia_do_lar(visao: Dictionary, casa: Vector2i, cidades: Array, passos: Dictionary) -> int:
	# Distância em passos até a cidade própria mais próxima. `_passos` guarda a busca na memória
	# do plano e da partida, então a mesma cidade não é explorada de novo para cada candidato.
	var menor := LONGE
	for bruto in cidades:
		var tile: Vector2i = (bruto as Dictionary).get("tile", Vector2i(-1, -1))
		var da_cidade := _passos(visao, tile, passos)
		var d := int(da_cidade.get(casa, LONGE))
		if d < menor:
			menor = d
	return menor


static func _perto_de_cidade_inimiga(visao: Dictionary, casa: Vector2i, cidades_inimigas: Array) -> bool:
	# A casa da cidade inimiga já está em `ocupados`; esta pergunta cobre a vizinhança, que é de
	# onde a guarnição e a muralha alcançam. `_vizinhos` só devolve casa passável, e o candidato
	# do batedor também é passável, então a comparação não perde a casa por causa da lista.
	for bruto in cidades_inimigas:
		var tile: Vector2i = (bruto as Dictionary).get("tile", Vector2i(-1, -1))
		if casa == tile:
			return true
		if _vizinhos(visao, tile).has(casa):
			return true
	return false


static func _mais_proximo(visao: Dictionary, pos: Vector2i, alvos: Array) -> Vector2i:
	# O alvo mais perto em passos, com empate por (y, x). Antes isto era a grade inteira de
	# distâncias da peça, e a peça só precisava da casa mais perto: a busca por anel para no
	# primeiro anel que tem alvo e devolve a mesma casa, porque a ordem é a mesma.
	var tiles := {}
	for bruto in alvos:
		tiles[Vector2i((bruto as Dictionary).get("tile", Vector2i(-1, -1)))] = true
	var achado := _mais_perto_por_anel(visao, pos, tiles)
	if achado.is_empty():
		return Vector2i(-1, -1)
	return achado.get("tile", Vector2i(-1, -1))


static func _mais_perto_por_anel(visao: Dictionary, pos: Vector2i, alvos: Dictionary) -> Dictionary:
	# Casa mais perto da peça entre as candidatas, andando anel por anel a partir dela. Para no
	# primeiro anel que tem candidata e desempata por (y, x), que é o mesmo critério da varredura
	# da grade inteira: a distância em passos é a mesma e o anel corta antes de visitar o mapa.
	# Resposta vazia quer dizer que nenhuma candidata é alcançável, do mesmo jeito que antes a
	# varredura devolvia (-1, -1) quando todas ficavam em LONGE.
	if alvos.is_empty():
		return {}
	if alvos.has(pos):
		return {"tile": pos, "dist": 0}
	# Uma fila só, com o fim do anel marcado por índice, em vez de uma lista nova por anel: era a
	# alocação das listas que pesava, não a caminhada. A ordem de visita é a mesma, e o empate
	# continua resolvido no fim do anel inteiro, nunca no meio dele.
	var vizinhos: Dictionary = visao.get("vizinhos", {})
	var visto := {pos: true}
	var fila: Array = [pos]
	var inicio := 0
	var fim := 1
	var nivel := 0
	while inicio < fila.size():
		var melhor := Vector2i(-1, -1)
		while inicio < fim:
			var casa: Vector2i = fila[inicio]
			inicio += 1
			if alvos.has(casa):
				if melhor.x < 0 or _antes(casa, melhor):
					melhor = casa
			for vizinho_bruto in vizinhos.get(casa, []):
				var vizinho: Vector2i = vizinho_bruto
				if visto.has(vizinho):
					continue
				visto[vizinho] = true
				fila.append(vizinho)
		if melhor.x >= 0:
			return {"tile": melhor, "dist": nivel}
		fim = fila.size()
		nivel += 1
	return {}


# ------------------------------------------------------------------ pesquisa

static func _pesquisa(visao: Dictionary, dono: int) -> Dictionary:
	if String(visao.get("pesquisa_atual", "")) != "":
		return {}
	var tecnologias: Array = visao.get("tecnologias", [])
	if tecnologias.is_empty():
		return {}
	return {"tipo": "pesquisar", "jogador": dono, "tecnologia": String(tecnologias[0])}


# ------------------------------------------------------------------ suporte

static func _do_dono(lista: Array, dono: int) -> Array:
	var saida: Array = []
	for bruto in lista:
		if typeof(bruto) != TYPE_DICTIONARY:
			continue
		var registro: Dictionary = bruto
		if int(registro.get("dono", -1)) == dono:
			saida.append(registro)
	return saida


static func _de_outros(lista: Array, dono: int) -> Array:
	var saida: Array = []
	for bruto in lista:
		if typeof(bruto) != TYPE_DICTIONARY:
			continue
		var registro: Dictionary = bruto
		if int(registro.get("dono", -1)) != dono:
			saida.append(registro)
	return saida


static func _antes(a: Vector2i, b: Vector2i) -> bool:
	if a.y != b.y:
		return a.y < b.y
	return a.x < b.x


static func _vizinhos(visao: Dictionary, tile: Vector2i) -> Array:
	var vizinhos: Dictionary = visao.get("vizinhos", {})
	var lista: Array = vizinhos.get(tile, [])
	return lista


static func _custo(visao: Dictionary, tile: Vector2i) -> int:
	var grade: Dictionary = visao.get("grade", {})
	if not grade.has(tile):
		return -1
	var info: Dictionary = grade[tile]
	if not bool(info.get("passavel", false)):
		return -1
	return int(info.get("custo", 1))


static func _cidade_em(cidades: Array, tile: Vector2i) -> Dictionary:
	for bruto in cidades:
		var cidade: Dictionary = bruto
		if Vector2i(cidade.get("tile", Vector2i(-1, -1))) == tile:
			return cidade
	return {}


static func _tiles_de(registros: Array) -> Array:
	var saida: Array = []
	for bruto in registros:
		var registro: Dictionary = bruto
		saida.append(Vector2i(registro.get("tile", Vector2i(-1, -1))))
	return saida


static func _tiles_ocupados(cidades: Array, cidades_inimigas: Array, unidades: Array) -> Dictionary:
	var ocupados := {}
	for bruto in cidades:
		var cidade: Dictionary = bruto
		ocupados[Vector2i(cidade.get("tile", Vector2i(-1, -1)))] = true
	for bruto in cidades_inimigas:
		var cidade: Dictionary = bruto
		ocupados[Vector2i(cidade.get("tile", Vector2i(-1, -1)))] = true
	for bruto in unidades:
		var unidade: Dictionary = bruto
		ocupados[Vector2i(unidade.get("tile", Vector2i(-1, -1)))] = true
	return ocupados


static func _passos_ate(visao: Dictionary, origem: Vector2i, raio: int) -> Dictionary:
	# Distância em passos só até o anel `raio`, que é a pergunta da fase de ataque: ela compara
	# com o alcance da peça e descarta o resto. A busca para no último anel em vez de varrer a
	# grade inteira, e a resposta é a mesma porque a casa fora do alcance não entra no
	# dicionário, do mesmo jeito que antes ela ficava de fora da grade lida por inteiro.
	# Memória não entra aqui: a peça que ataca tem origem própria neste turno, e o campo curto
	# não serve para as fases seguintes, que perguntam distância de grade inteira.
	var vizinhos: Dictionary = visao.get("vizinhos", {})
	var dist := {}
	dist[origem] = 0
	if raio <= 0:
		return dist
	var fila: Array = [origem]
	var i := 0
	while i < fila.size():
		var atual: Vector2i = fila[i]
		i += 1
		var daqui := int(dist[atual])
		if daqui >= raio:
			continue
		for bruto in vizinhos.get(atual, []):
			var proximo: Vector2i = bruto
			if dist.has(proximo):
				continue
			dist[proximo] = daqui + 1
			fila.append(proximo)
	return dist


static func _passos(visao: Dictionary, origem: Vector2i, passos: Dictionary) -> Dictionary:
	# Distância em passos de vizinhança, exatamente a lista que a visão entrega.
	# A memória é do plano inteiro, e não da chamada: a mesma peça consulta a mesma origem na
	# fase de ataque, na de fundação e na de marcha, e a busca é a conta cara do turno. O
	# dicionário de entrada nunca é alterado: quem chama recebe a resposta guardada.
	var guardado: Variant = passos.get(origem)
	if typeof(guardado) == TYPE_DICTIONARY:
		return guardado
	# A resposta só depende da topologia do mapa, e não do turno nem de quem pergunta: a partida
	# guarda a distância por casa de origem e entrega a memória na visão, então a peça parada, a
	# cidade de sempre e o alvo de marcha repetido não pagam a busca outra vez. A memória é
	# somente leitura para quem chama, como o resto do retrato.
	var do_mapa: Dictionary = visao.get("passos_do_mapa", {})
	var achado: Variant = do_mapa.get(origem)
	if typeof(achado) == TYPE_DICTIONARY:
		passos[origem] = achado
		return achado
	# A lista de vizinhos sai do dicionário da visão uma vez só, e não a cada casa visitada.
	var vizinhos: Dictionary = visao.get("vizinhos", {})
	var dist := {}
	dist[origem] = 0
	var fila: Array = [origem]
	var i := 0
	while i < fila.size():
		var atual: Vector2i = fila[i]
		i += 1
		for bruto in vizinhos.get(atual, []):
			var proximo: Vector2i = bruto
			if dist.has(proximo):
				continue
			dist[proximo] = int(dist[atual]) + 1
			fila.append(proximo)
	passos[origem] = dist
	# A memória da partida tem teto: passando dele ela é descartada inteira, que é barato e não
	# muda resposta nenhuma, porque o que se perde é só a busca já feita.
	if not do_mapa.is_empty() and do_mapa.size() < TETO_DA_MEMORIA_DE_PASSOS:
		do_mapa[origem] = dist
	return dist


static func _distancias(visao: Dictionary, origem: Vector2i, raio := 0) -> Dictionary:
	# Custo de entrada de cada tile alcançável, com Dijkstra (custo vem da visão).
	# `raio` maior que zero corta a busca nos níveis de custo abaixo dele: quem chama só compara
	# com `movimentos` e descarta o resto, então a casa com custo acima do raio responderia
	# exatamente o mesmo veredito que a ausência dela. O corte não muda a ordem de descoberta das
	# casas que ficam, e é essa ordem que decide os empates das fases seguintes: os níveis menores
	# são processados como antes, e uma casa de custo até o raio só pode ser descoberta de um nível
	# menor que o raio, que continua sendo processado. Antes cada marcha pagava a grade inteira,
	# com o mapa 44 por 30, para olhar duas ou três casas de distância.
	# O custo de cada passo é inteiro de 1 a 3, então a fila de prioridade é por baldes (Dial):
	# um balde por custo, e o balde do custo menor é o próximo a sair. A ordem antiga era
	# (custo, casa), com a casa desempatada por y e depois x; dentro do balde a ordenação por
	# (y, x) devolve exatamente essa ordem, o que mantém idêntica a ordem de descoberta dos
	# tiles, que é o que decide os empates das fases seguintes.
	# A ordenação do balde usa a casa empacotada em inteiro, coluna nos bits baixos: chave
	# inteira a ordenação é a nativa do Array, sem um comparador de script por par comparado,
	# que era o custo dominante daqui. `grade` e `vizinhos` saem do dicionário da visão uma vez
	# só, fora do laço: a leitura por casa e por vizinho era o segundo custo.
	var grade: Dictionary = visao.get("grade", {})
	var vizinhos: Dictionary = visao.get("vizinhos", {})
	var custos := {}
	custos[origem] = 0
	var baldes := {0: [origem]}
	var nivel := 0
	var maior := 0
	while nivel <= maior:
		if raio > 0 and nivel >= raio:
			break
		var do_nivel: Array = baldes.get(nivel, [])
		baldes.erase(nivel)
		if do_nivel.is_empty():
			nivel += 1
			continue
		var ordenadas: Array = []
		for entrada in do_nivel:
			var casa: Vector2i = entrada
			ordenadas.append(casa.y * CHAVE_DA_COLUNA + casa.x)
		ordenadas.sort()
		for chave in ordenadas:
			var atual := Vector2i(int(chave) & MASCARA_DA_COLUNA, int(chave) >> BITS_DA_COLUNA)
			# Entrada velha: o tile foi relaxado para um custo menor depois de entrar neste
			# balde, e quem paga o custo novo é o balde novo. A entrada antiga não relaxa nada.
			if int(custos.get(atual, LONGE)) != nivel:
				continue
			for bruto in vizinhos.get(atual, []):
				var proximo: Vector2i = bruto
				var info: Dictionary = grade.get(proximo, {})
				if not bool(info.get("passavel", false)):
					continue
				var custo := int(info.get("custo", 1))
				if custo <= 0:
					continue
				var novo := nivel + custo
				if custos.has(proximo) and int(custos[proximo]) <= novo:
					continue
				custos[proximo] = novo
				if not baldes.has(novo):
					baldes[novo] = []
				baldes[novo].append(proximo)
				if novo > maior:
					maior = novo
		nivel += 1
	return custos


static func _mapa_multi(visao: Dictionary, origens: Array, raio := 0) -> Dictionary:
	# Distância mínima em passos até qualquer origem, para o colono se afastar.
	# `raio` maior que zero corta a busca nessa profundidade, para quem só compara com um limite
	# até ali: a casa que ficou de fora responde LONGE, que é a resposta de antes, e o campo
	# custa punhado de casas em vez da grade inteira.
	var vizinhos: Dictionary = visao.get("vizinhos", {})
	var dist := {}
	var fila: Array = []
	for bruto in origens:
		var p: Vector2i = bruto
		if dist.has(p):
			continue
		dist[p] = 0
		fila.append(p)
	var i := 0
	while i < fila.size():
		var atual: Vector2i = fila[i]
		i += 1
		var daqui := int(dist[atual])
		if raio > 0 and daqui >= raio:
			continue
		for bruto in vizinhos.get(atual, []):
			var proximo: Vector2i = bruto
			if dist.has(proximo):
				continue
			dist[proximo] = daqui + 1
			fila.append(proximo)
	return dist
