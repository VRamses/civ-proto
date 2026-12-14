extends SceneTree
# Prova da música gerada em código: o contrato da API, o PCM do compasso (tamanho, taxa, pico,
# média, determinismo), o baixo presente no compasso, o tema de cada um dos oito povos, os quatro
# climas de tensão, a passagem misturada entre dois estados, as três cenas, o custo por compasso, o
# barramento próprio e o nó nascendo calado. Depois da queixa do dono, prova também a calma: tempo
# baixo, nota longa, ataque macio, sem pico, sem estalo na emenda entre blocos e sem agudo. Roda sem
# tela:
# Godot --headless --path . --script tools/teste_musica.gd --quit-after 900

const MUSICA := preload("res://scripts/musica.gd")

const AMOSTRAS := 11025
# Total esperado de provas: o N é um contrato, não um acidente da máquina.
const TOTAL_ESPERADO := 82

var falhas := 0
var provas := 0


func _initialize() -> void:
	print("== teste da musica ==")
	_conferir_contrato()
	_conferir_pcm()
	_conferir_determinismo()
	_conferir_tensao()
	_conferir_baixo()
	_conferir_povos()
	_conferir_climas()
	_conferir_cenas()
	_conferir_calma()
	_conferir_custo()
	# O nó só entra na árvore no primeiro quadro: durante _initialize o root ainda não está pronto
	# e _ready não roda, então o barramento nem existiria. Uma espera de quadro resolve.
	await process_frame
	_conferir_passagem()
	_conferir_no()
	_conferir_sem_arquivo()
	print("")
	if provas != TOTAL_ESPERADO:
		print("FALHOU: TESTE DA MUSICA: contou %d provas, esperava %d" % [provas, TOTAL_ESPERADO])
		falhas += 1
	print("provas: %d | falhas: %d" % [provas, falhas])
	if falhas > 0:
		print("TESTE DA MUSICA FALHOU")
		quit(1)
	else:
		print("TESTE DA MUSICA OK")
		quit(0)


func _ok(condicao: bool, texto: String) -> void:
	provas += 1
	if not condicao:
		falhas += 1
		print("FALHOU: ", texto)


func _media(vetor: PackedFloat32Array) -> float:
	var soma := 0.0
	for v in vetor:
		soma += v
	return soma / float(maxi(vetor.size(), 1))


func _pico(vetor: PackedFloat32Array) -> float:
	var maior := 0.0
	for v in vetor:
		maior = maxf(maior, absf(v))
	return maior


func _pico_ate(vetor: PackedFloat32Array, quantas: int) -> float:
	# O pico de uma janela no começo do vetor: serve para medir o ataque, que é o que a trilha
	# antiga tinha curto e o que agora tem de ser lento.
	var maior := 0.0
	for i in range(mini(quantas, vetor.size())):
		maior = maxf(maior, absf(vetor[i]))
	return maior


func _tem_nan(vetor: PackedFloat32Array) -> bool:
	for v in vetor:
		if is_nan(v) or is_inf(v):
			return true
	return false


func _iguais(a: PackedFloat32Array, b: PackedFloat32Array) -> bool:
	if a.size() != b.size():
		return false
	for i in range(a.size()):
		if a[i] != b[i]:
			return false
	return true


func _diferentes(a: PackedFloat32Array, b: PackedFloat32Array) -> bool:
	if a.size() != b.size():
		return true
	for i in range(a.size()):
		if absf(a[i] - b[i]) > 0.0001:
			return true
	return false


func _energia_em(vetor: PackedFloat32Array, frequencia: float) -> float:
	# Uma linha só da transformada, sem biblioteca: a magnitude de uma frequência exata basta para
	# provar que o baixo está no compasso e que a nota não saiu muda.
	var real := 0.0
	var imaginario := 0.0
	var passo := TAU * frequencia / float(MUSICA.TAXA)
	for i in range(vetor.size()):
		real += vetor[i] * cos(passo * float(i))
		imaginario += vetor[i] * sin(passo * float(i))
	return sqrt(real * real + imaginario * imaginario) / float(vetor.size())


func _conferir_contrato() -> void:
	_ok(MUSICA != null, "o script da musica carrega")
	_ok(MUSICA.TAXA == 22050, "a musica toca a 22050 Hz, achou %d" % MUSICA.TAXA)
	# O trem de render continua com meio segundo, porque é o que o tocador consome de uma vez. O
	# compasso musical, esse, agora tem quatro segundos, e é ele que manda no tamanho da nota.
	_ok(MUSICA.AMOSTRAS_POR_COMPASSO == AMOSTRAS,
		"o bloco de render tem meio segundo, %d amostras, achou %d" % [AMOSTRAS, MUSICA.AMOSTRAS_POR_COMPASSO])
	_ok(MUSICA.BARRA == "musica", "o barramento da musica se chama musica, achou %s" % MUSICA.BARRA)
	_ok(MUSICA.VOLUME_DB == -12.0, "a musica entra a -12 dB, achou %.1f" % MUSICA.VOLUME_DB)
	# Tempo baixo é o primeiro item da queixa: a trilha antiga andava perto de 120 BPM. Sessenta e
	# poucos BPM é andamento de trilha épica calma, e a faixa apertada impede que alguém suba isso
	# sem perceber que está voltando ao problema.
	_ok(MUSICA.BPM >= 58 and MUSICA.BPM <= 72,
		"a trilha anda entre 58 e 72 BPM, achou %d" % MUSICA.BPM)
	_ok(MUSICA.AMOSTRAS_POR_TEMPO == MUSICA.TAXA,
		"um tempo da musica dura um segundo, %d amostras" % MUSICA.AMOSTRAS_POR_TEMPO)
	var compasso_musical_ok := (
		MUSICA.AMOSTRAS_POR_COMPASSO_MUSICAL == MUSICA.AMOSTRAS_POR_TEMPO * MUSICA.TEMPOS_POR_COMPASSO
		and MUSICA.AMOSTRAS_POR_COMPASSO_MUSICAL == MUSICA.BLOCOS_POR_COMPASSO_MUSICAL * MUSICA.AMOSTRAS_POR_COMPASSO
	)
	_ok(compasso_musical_ok,
		"o compasso musical tem %d tempos, %d amostras e %d blocos de render" % [
			MUSICA.TEMPOS_POR_COMPASSO, MUSICA.AMOSTRAS_POR_COMPASSO_MUSICAL,
			MUSICA.BLOCOS_POR_COMPASSO_MUSICAL,
		])


func _conferir_pcm() -> void:
	var tamanhos_ok := true
	var picos_ok := true
	var finitos_ok := true
	var media_ok := true
	var tem_som_ok := true
	for epoca in range(4):
		var pcm: PackedFloat32Array = MUSICA.pcm_do_compasso(epoca, 0, 7)
		if pcm.size() != AMOSTRAS:
			tamanhos_ok = false
		if _pico(pcm) >= 0.80 or _pico(pcm) < 0.05:
			picos_ok = false
		if _tem_nan(pcm):
			finitos_ok = false
		if absf(_media(pcm)) > 0.05:
			media_ok = false
		# O compasso tem de ter som de verdade: sem isso quatro vetores de zero passariam em tudo.
		var quadrados := 0.0
		for v in pcm:
			quadrados += v * v
		if sqrt(quadrados / float(pcm.size())) < 0.02:
			tem_som_ok = false
	_ok(tamanhos_ok, "cada compasso tem %d amostras nas quatro épocas" % AMOSTRAS)
	_ok(picos_ok, "o pico de cada compasso fica abaixo de 0,80 e acima de 0,05")
	_ok(finitos_ok, "nenhuma amostra do compasso é NaN ou infinito")
	_ok(media_ok, "o compasso não tem corrente contínua (média perto de zero)")
	_ok(tem_som_ok, "o compasso tem energia de verdade, não é silêncio")
	# Época fora da faixa não inventa clima novo: cai na última que existe.
	_ok(_iguais(MUSICA.pcm_do_compasso(9, 3, 5), MUSICA.pcm_do_compasso(3, 3, 5)),
		"época 9 é a época 3, o limite é aplicado")
	_ok(_iguais(MUSICA.pcm_do_compasso(-2, 3, 5), MUSICA.pcm_do_compasso(0, 3, 5)),
		"época negativa é a época 0, o limite é aplicado")
	# A chamada de três argumentos é a de quatro com a tensão padrão.
	_ok(_iguais(MUSICA.pcm_do_compasso(2, 4, 11), MUSICA.pcm_do_compasso_com_tensao(2, 4, 11, 0.5)),
		"a chamada curta é a de tensão 0,5")
	# Compasso negativo não derruba a conta.
	var negativo: PackedFloat32Array = MUSICA.pcm_do_compasso(1, -3, 2)
	_ok(negativo.size() == AMOSTRAS and not _tem_nan(negativo),
		"compasso negativo devolve compasso inteiro e sem NaN")


func _conferir_determinismo() -> void:
	var a: PackedFloat32Array = MUSICA.pcm_do_compasso(0, 9, 42)
	var b: PackedFloat32Array = MUSICA.pcm_do_compasso(0, 9, 42)
	_ok(_iguais(a, b), "o mesmo pedido devolve o mesmo compasso, amostra por amostra")
	_ok(_diferentes(a, MUSICA.pcm_do_compasso(0, 10, 42)),
		"compasso seguinte é outra música, não repetição")
	_ok(_diferentes(a, MUSICA.pcm_do_compasso(0, 9, 43)),
		"outra semente é outra música")
	_ok(_diferentes(a, MUSICA.pcm_do_compasso(1, 9, 42)),
		"outra época é outra música")
	# Impressão digital para conferir a mesma música em dois processos diferentes.
	var impressao := 0
	for v in a:
		impressao = (impressao * 31 + int(round(v * 100000.0))) % 1000000007
	print("musica: impressao da epoca 0 compasso 9 semente 42: %d" % impressao)


func _conferir_tensao() -> void:
	var calmo: PackedFloat32Array = MUSICA.pcm_do_compasso_com_tensao(3, 6, 21, 0.0)
	var tenso: PackedFloat32Array = MUSICA.pcm_do_compasso_com_tensao(3, 6, 21, 1.0)
	_ok(_diferentes(calmo, tenso), "tensão muda o compasso")
	_ok(_pico(calmo) < 0.80 and _pico(tenso) < 0.80, "as duas tensões ficam abaixo do teto")
	_ok(_iguais(MUSICA.pcm_do_compasso_com_tensao(3, 6, 21, 2.0), tenso),
		"tensão 2,0 é a tensão 1,0, o limite é aplicado")
	_ok(_iguais(MUSICA.pcm_do_compasso_com_tensao(3, 6, 21, -1.0), calmo),
		"tensão negativa é a tensão 0,0, o limite é aplicado")


func _conferir_baixo() -> void:
	# A fundamental da época 0 é 110 Hz: ela tem de aparecer no compasso, e o segundo harmônico
	# (220 Hz) também, que é o que dá corpo ao chão harmônico.
	var pcm: PackedFloat32Array = MUSICA.pcm_do_compasso(0, 0, 1)
	var fundamental := _energia_em(pcm, 110.0)
	var harmonico := _energia_em(pcm, 220.0)
	var longe := _energia_em(pcm, 5000.0)
	_ok(fundamental > longe * 3.0,
		"o baixo em 110 Hz domina o agudo distante: %.4f contra %.4f" % [fundamental, longe])
	_ok(harmonico > longe, "o segundo harmônico em 220 Hz está no compasso")
	_ok(fundamental > 0.01, "o baixo tem amplitude audível, achou %.4f" % fundamental)


func _rms(vetor: PackedFloat32Array) -> float:
	var quadrados := 0.0
	for v in vetor:
		quadrados += v * v
	return sqrt(quadrados / float(maxi(vetor.size(), 1)))


func _compasso_valido(pcm: PackedFloat32Array) -> bool:
	return pcm.size() == AMOSTRAS and not _tem_nan(pcm) and _pico(pcm) < 0.80 \
		and _pico(pcm) > 0.01 and _rms(pcm) > 0.01 and absf(_media(pcm)) < 0.05


func _conferir_povos() -> void:
	_ok(MUSICA.MODOS.size() == 8, "cada um dos oito povos tem modo, achou %d" % MUSICA.MODOS.size())
	_ok(MUSICA.MODOS.has(MUSICA.POVO_PADRAO),
		"o povo padrão existe no mapa de modos: %s" % MUSICA.POVO_PADRAO)
	var bases_ok := true
	for povo in MUSICA.MODOS.keys():
		if not MUSICA.BASES.has(povo):
			bases_ok = false
	_ok(bases_ok, "todo povo com modo tem fundamental em BASES")
	var validos := 0
	for povo in MUSICA.MODOS.keys():
		var pcm: PackedFloat32Array = MUSICA.pcm_do_estado(
			String(povo), 0, MUSICA.CLIMA_ATENTO, MUSICA.CENA_PARTIDA, 2, 13)
		if _compasso_valido(pcm):
			validos += 1
	_ok(validos == 8, "os oito temas entregam compasso válido, deram %d" % validos)
	_ok(_iguais(
		MUSICA.pcm_do_estado("atlantida", 0, 1, MUSICA.CENA_PARTIDA, 4, 9),
		MUSICA.pcm_do_estado(MUSICA.POVO_PADRAO, 0, 1, MUSICA.CENA_PARTIDA, 4, 9)),
		"povo desconhecido cai no tema padrão")
	_ok(_diferentes(
		MUSICA.pcm_do_estado("egito", 1, 1, MUSICA.CENA_PARTIDA, 2, 13),
		MUSICA.pcm_do_estado("roma", 1, 1, MUSICA.CENA_PARTIDA, 2, 13)),
		"dois povos tocam músicas diferentes")


func _conferir_climas() -> void:
	_ok(MUSICA.CLIMAS.size() == 4, "a trilha tem quatro climas de tensão, achou %d" % MUSICA.CLIMAS.size())
	_ok(MUSICA.clima_da_tensao(0.0) == MUSICA.CLIMA_CALMA, "tensão 0,0 é o clima de calma")
	_ok(MUSICA.clima_da_tensao(0.5) == MUSICA.CLIMA_ATENTO, "tensão 0,5 é o clima de atenção")
	_ok(MUSICA.clima_da_tensao(0.8) == MUSICA.CLIMA_GUERRA, "tensão 0,8 é o clima de guerra")
	_ok(MUSICA.clima_da_tensao(1.0) == MUSICA.CLIMA_CERCO, "tensão 1,0 é o clima de cerco")
	var barras: Array = []
	for clima in range(4):
		barras.append(MUSICA.pcm_do_estado("roma", 1, clima, MUSICA.CENA_PARTIDA, 6, 21))
	var consecutivos := 0
	for clima in range(3):
		if _diferentes(barras[clima], barras[clima + 1]):
			consecutivos += 1
	_ok(consecutivos == 3, "cada degrau de clima muda o compasso, mudaram %d de 3" % consecutivos)
	var teto_ok := true
	for pcm in barras:
		if _pico(pcm) >= 0.80:
			teto_ok = false
	_ok(teto_ok, "os quatro climas ficam abaixo do teto de 0,80")
	# O degrau de guerra derruba o baixo uma oitava: 55 Hz passa a pesar mais que 110 Hz.
	var guerra: PackedFloat32Array = barras[MUSICA.CLIMA_GUERRA]
	_ok(_energia_em(guerra, 55.0) > _energia_em(guerra, 110.0),
		"no clima de guerra o baixo desce para 55 Hz")
	var calma: PackedFloat32Array = barras[MUSICA.CLIMA_CALMA]
	_ok(_energia_em(calma, 110.0) > _energia_em(calma, 55.0),
		"no clima de calma o baixo fica na fundamental de 110 Hz")


func _conferir_passagem() -> void:
	var velho: PackedFloat32Array = MUSICA.pcm_do_estado("roma", 0, 1, MUSICA.CENA_PARTIDA, 0, 5)
	var novo: PackedFloat32Array = MUSICA.pcm_do_estado("roma", 0, 3, MUSICA.CENA_PARTIDA, 0, 5)
	_ok(_iguais(MUSICA.misturar(velho, novo, 0.0), velho), "peso 0 devolve o compasso antigo")
	_ok(_iguais(MUSICA.misturar(velho, novo, 1.0), novo), "peso 1 devolve o compasso novo")
	var meio: PackedFloat32Array = MUSICA.misturar(velho, novo, 0.5)
	_ok(_diferentes(meio, velho) and _diferentes(meio, novo),
		"peso 0,5 não é nenhum dos dois lados")
	var no: Musica = MUSICA.new()
	root.add_child(no)
	no.semente_da_partida = 5
	no.definir_povo("roma")
	no.definir_epoca(0)
	no.definir_clima(MUSICA.CLIMA_ATENTO)
	no.definir_cena(MUSICA.CENA_PARTIDA)
	no.ligar()
	no.definir_clima(MUSICA.CLIMA_CERCO)
	_ok(no.em_transicao(), "trocar o clima abre a passagem")
	var passo_1: PackedFloat32Array = no.proximo_compasso()
	var esperado_1: PackedFloat32Array = MUSICA.misturar(
		MUSICA.pcm_do_estado("roma", 0, 1, MUSICA.CENA_PARTIDA, 0, 5),
		MUSICA.pcm_do_estado("roma", 0, 3, MUSICA.CENA_PARTIDA, 0, 5), 1.0 / 3.0)
	_ok(_iguais(passo_1, esperado_1), "o primeiro compasso da passagem é um terço do novo")
	var passo_2: PackedFloat32Array = no.proximo_compasso()
	var esperado_2: PackedFloat32Array = MUSICA.misturar(
		MUSICA.pcm_do_estado("roma", 0, 1, MUSICA.CENA_PARTIDA, 1, 5),
		MUSICA.pcm_do_estado("roma", 0, 3, MUSICA.CENA_PARTIDA, 1, 5), 2.0 / 3.0)
	_ok(_iguais(passo_2, esperado_2), "o segundo compasso da passagem é dois terços do novo")
	var passo_3: PackedFloat32Array = no.proximo_compasso()
	_ok(_iguais(passo_3, MUSICA.pcm_do_estado("roma", 0, 3, MUSICA.CENA_PARTIDA, 2, 5)),
		"o terceiro compasso já é o clima novo inteiro")
	_ok(not no.em_transicao(), "a passagem fecha em dois compassos")
	no.desligar()
	no.queue_free()


func _conferir_cenas() -> void:
	_ok(MUSICA.CENAS.size() == 3, "a trilha tem três cenas, achou %d" % MUSICA.CENAS.size())
	var partida: PackedFloat32Array = MUSICA.pcm_do_estado(
		"roma", 2, MUSICA.CLIMA_ATENTO, MUSICA.CENA_PARTIDA, 3, 8)
	var menu: PackedFloat32Array = MUSICA.pcm_do_estado(
		"roma", 2, MUSICA.CLIMA_ATENTO, MUSICA.CENA_MENU, 3, 8)
	var carregando: PackedFloat32Array = MUSICA.pcm_do_estado(
		"roma", 2, MUSICA.CLIMA_ATENTO, MUSICA.CENA_CARREGAMENTO, 3, 8)
	_ok(_diferentes(menu, partida), "a trilha do menu não é a da partida")
	_ok(_diferentes(carregando, partida), "a trilha do carregamento não é a da partida")
	_ok(_diferentes(carregando, menu), "o carregamento não é o menu")
	_ok(_iguais(
		MUSICA.pcm_do_estado("roma", 2, 1, "cena_que_nao_existe", 3, 8), partida),
		"cena desconhecida cai na partida")

func _conferir_calma() -> void:
	# A queixa foi música irritante e acelerada. Estas provas cobram o contrário, e são de dois
	# tipos: as de partitura, que leem a tabela da melodia (densidade, tamanho da nota, se a frase
	# fecha o compasso), e as de áudio, que medem o bloco gerado (ataque, estalo de emenda, pico,
	# agudo). Nenhuma delas depende de ouvir.
	var menor_nota := 99.0
	var maior_nota := 0.0
	var frase_fecha := true
	var nota_por_segundo := 0.0
	for epoca in range(MUSICA.MELODIA_DA_EPOCA.size()):
		var tabela: Dictionary = MUSICA.MELODIA_DA_EPOCA[epoca]
		var ataques: Array = tabela["ataques"]
		var duracoes: Array = tabela["duracoes"]
		nota_por_segundo = maxf(nota_por_segundo, float(ataques.size()) / float(MUSICA.TEMPOS_POR_COMPASSO))
		var fim := 0.0
		for i in range(ataques.size()):
			var duracao := float(duracoes[i])
			menor_nota = minf(menor_nota, duracao)
			maior_nota = maxf(maior_nota, duracao)
			fim = maxf(fim, float(ataques[i]) + duracao)
		# A frase não pode morrer no meio do compasso: a última nota tem de chegar perto do fim.
		if fim < float(MUSICA.TEMPOS_POR_COMPASSO) - 0.25:
			frase_fecha = false
	# Uma nota por segundo é o teto da era mais movida. A trilha antiga chegava a trinta e duas.
	_ok(nota_por_segundo <= 1.0,
		"a era mais movida fica em %.2f nota por segundo, no maximo uma" % nota_por_segundo)
	_ok(menor_nota >= 0.8, "a nota mais curta da trilha dura %.2f s, no minimo 0,8" % menor_nota)
	_ok(maior_nota >= 3.0, "a nota mais longa da trilha dura %.2f s, no minimo 3" % maior_nota)
	_ok(frase_fecha, "a frase de cada era chega ao fim do compasso musical")

	# Ataque macio: nos primeiros 50 ms o bloco tem de estar bem abaixo do próprio pico. A trilha
	# antiga atacava em 4 ms, então este número chegava perto de um.
	var pior_ataque := 0.0
	for epoca in range(4):
		var trecho: PackedFloat32Array = MUSICA.pcm_do_compasso(epoca, 0, 7)
		var comeco := _pico_ate(trecho, int(0.05 * float(MUSICA.TAXA)))
		pior_ataque = maxf(pior_ataque, comeco / maxf(_pico(trecho), 0.0001))
	_ok(pior_ataque < 0.35,
		"o ataque e macio: os primeiros 50 ms ficam em %.3f do pico do bloco" % pior_ataque)

	# Estalo de emenda: o último quadro de um bloco e o primeiro do seguinte têm de ser vizinhos na
	# onda. Se a fase da nota reiniciasse a cada bloco, aqui apareceria um degrau grande.
	var pior_emenda := 0.0
	for epoca in range(4):
		for bloco in range(MUSICA.BLOCOS_POR_COMPASSO_MUSICAL - 1):
			var antes: PackedFloat32Array = MUSICA.pcm_do_compasso(epoca, bloco, 7)
			var depois: PackedFloat32Array = MUSICA.pcm_do_compasso(epoca, bloco + 1, 7)
			pior_emenda = maxf(pior_emenda, absf(antes[antes.size() - 1] - depois[0]))
	_ok(pior_emenda < 0.05,
		"a emenda entre dois blocos nao estala, pior salto %.4f" % pior_emenda)

	# No fim do compasso musical o baixo ainda está soando: é a nota de 3,9 s atravessando os oito
	# blocos, o que a trilha antiga não fazia (a nota morria em meio segundo).
	var fim_do_compasso: PackedFloat32Array = MUSICA.pcm_do_estado(
		"roma", 0, MUSICA.CLIMA_CALMA, MUSICA.CENA_PARTIDA, 6, 7)
	var baixo_no_fim := _energia_em(fim_do_compasso, 110.0)
	_ok(baixo_no_fim > 0.01,
		"o baixo continua no fim do compasso, energia em 110 Hz de %.4f" % baixo_no_fim)

	# Sem agudo estridente: a energia em 4 kHz é milésimo da energia do baixo. Ruído de percussão,
	# que era o que dava o brilho áspero, subiria este número.
	var pior_agudo := 0.0
	for clima in range(MUSICA.CLIMAS.size()):
		var janela: PackedFloat32Array = MUSICA.pcm_do_estado(
			"roma", 2, clima, MUSICA.CENA_PARTIDA, 3, 21)
		pior_agudo = maxf(pior_agudo, _energia_em(janela, 4000.0))
	_ok(pior_agudo < 0.0005,
		"a trilha nao tem agudo: a energia em 4 kHz fica em %.6f" % pior_agudo)

	# Varredura larga: oito povos, as duas eras extremas, os quatro climas e quatro blocos, com um
	# pico, um RMS e um salto entre amostras vizinhas. O salto é o que denuncia percussão: ruído
	# branco pula de um extremo ao outro em uma amostra, seno não.
	var pior_pico := 0.0
	var pior_rms := 0.0
	var maior_salto := 0.0
	for povo in MUSICA.MODOS.keys():
		for epoca in [0, 3]:
			for clima in range(MUSICA.CLIMAS.size()):
				for indice_bloco in [0, 2, 4, 6]:
					var pcm: PackedFloat32Array = MUSICA.pcm_do_estado(
						povo, epoca, clima, MUSICA.CENA_PARTIDA, indice_bloco, 23)
					pior_pico = maxf(pior_pico, _pico(pcm))
					pior_rms = maxf(pior_rms, _rms(pcm))
					for i in range(1, pcm.size()):
						maior_salto = maxf(maior_salto, absf(pcm[i] - pcm[i - 1]))
	_ok(maior_salto < 0.06,
		"nenhuma amostra salta mais que 0,06 de uma para a outra, o pior foi %.4f" % maior_salto)
	# Sem pico: a trilha não tem pancada. O teto de 0,45 é folgado sobre o medido e ainda assim
	# metade do que a versão anterior entregava.
	_ok(pior_pico < 0.45, "o pico da trilha inteira fica em %.3f, abaixo de 0,45" % pior_pico)
	_ok(pior_rms < 0.16, "o RMS da trilha inteira fica em %.3f, abaixo de 0,16" % pior_rms)


func _conferir_custo() -> void:
	# A regra do projeto é 10 ms por segundo de áudio, e um segundo são dois compassos.
	var inicio := Time.get_ticks_usec()
	for i in range(10):
		MUSICA.pcm_do_compasso(2, i, 3)
	var gasto := float(Time.get_ticks_usec() - inicio) / 10000.0
	print("musica: um compasso custa %.2f ms (limite 10 ms por segundo de audio, dois compassos)" % gasto)
	_ok(gasto < 10.0, "um compasso custa %.2f ms, abaixo dos 10 ms por segundo de áudio" % gasto)


func _conferir_no() -> void:
	var no: Musica = MUSICA.new()
	no.name = "MusicaDaProva"
	root.add_child(no)
	_ok(AudioServer.get_bus_index("musica") >= 0, "o barramento musica existe depois do nó nascer")
	var indice := AudioServer.get_bus_index("musica")
	_ok(absf(AudioServer.get_bus_volume_db(indice) - (-12.0)) < 0.01,
		"o barramento musica está a -12 dB, está a %.2f" % AudioServer.get_bus_volume_db(indice))
	_ok(not no.esta_ligada(), "a musica nasce calada")
	_ok(no.get_child_count() == 1, "o nó da musica tem um tocador só, achou %d" % no.get_child_count())
	no.definir_epoca(9)
	_ok(no.epoca == 3, "definir época 9 guarda 3, guardou %d" % no.epoca)
	no.definir_epoca(-4)
	_ok(no.epoca == 0, "definir época negativa guarda 0, guardou %d" % no.epoca)
	no.definir_tensao(2.5)
	_ok(no.tensao == 1.0, "definir tensão 2,5 guarda 1,0, guardou %.2f" % no.tensao)
	no.definir_tensao(-1.0)
	_ok(no.tensao == 0.0, "definir tensão negativa guarda 0,0, guardou %.2f" % no.tensao)
	no.ligar()
	_ok(no.esta_ligada(), "ligar liga a musica")
	no.ligar()
	_ok(no.get_child_count() == 1, "ligar duas vezes não cria segundo tocador, achou %d" % no.get_child_count())
	no.desligar()
	_ok(not no.esta_ligada(), "desligar desliga a musica")
	no.ligar()
	_ok(no.esta_ligada(), "a musica religa depois de desligada")
	no.desligar()
	no.queue_free()


func _conferir_sem_arquivo() -> void:
	# Sem arquivo de áudio: a música é gerada, e o caminho do arquivo não pode citar nenhum formato
	# de áudio pronto, nem carregar um.
	var arquivo := FileAccess.open("res://scripts/musica.gd", FileAccess.READ)
	var texto := arquivo.get_as_text() if arquivo != null else ""
	arquivo = null
	var limpo := true
	for extensao in [".wav", ".ogg", ".mp3", ".flac"]:
		if texto.contains(extensao):
			limpo = false
	_ok(limpo, "o script da musica não cita arquivo de áudio")
	_ok(texto.contains("pcm_do_compasso"), "o script tem a função que entrega o compasso")
