class_name Musica
extends Node

# A música nasce do código: nenhum arquivo de áudio entra no projeto.
#
# Quatro coisas decidem o que toca: o povo do jogador (o modo, que é o sabor), a época (o tamanho da
# frase), o clima (quatro degraus de tensão, do sossego ao cerco) e a cena (partida, menu ou
# carregamento). Trocar qualquer uma delas não corta o som: o nó guarda o estado antigo e mistura
# dois blocos na passagem, em `COMPASSOS_DE_PASSAGEM`.
#
# A trilha é de estratégia, não de ação. O dono ouviu a versão anterior e disse que era irritante e
# que não parecia música de jogo de estratégia; o problema era o pulso, não o volume:
#
#   - tempo: a versão antiga não tinha BPM nenhum, empilhava de quatro a dezesseis notas dentro de
#     meio segundo, ou seja, até trinta e duas notas por segundo, e o ouvido lia aquilo como boneco
#     mecânico. Agora são 60 BPM, um tempo por segundo, e a época mais densa tem uma nota por
#     segundo.
#   - nota longa: a nota de melodia durava uma subdivisão, de 31 a 125 ms. Agora dura de 1,0 a 3,8 s
#     e atravessa a emenda dos blocos de meio segundo que o tocador consome, sem recomeçar a fase.
#   - ataque e cauda: o ataque era de 4 a 10 ms e a cauda sumia em 0,4 s. Agora o ataque vai de
#     0,35 a 1,2 s e a cauda decai em segundos, com rampa de saída, então não existe estalo.
#   - timbre: saiu a percussão de ruído, que era a parte irritante, e a melodia ficou em seno puro,
#     que é o que soa redondo. O baixo guarda só a oitava fraca por cima da fundamental, e esse corpo
#     cresce um quarto por época: é assim que a última era soa mais cheia sem ficar mais rápida.
#   - dinâmica: as amplitudes caíram todas (melodia de 0,18 para 0,09, baixo de 0,22 para 0,15) e a
#     soma de tudo que soa junto fica abaixo de 0,40, longe do teto de 0,80.
#   - harmonia: uma fundamental por compasso musical, numa volta de quatro compassos que sai e volta
#     para casa, com a quinta pura por cima. Sem acorde por nota, sem arpejo.
#
# Continua determinístico: o mesmo pedido devolve o mesmo PCM, amostra por amostra.
const TAXA := 22050
const VOZES := 4
# O bloco que o tocador consome tem meio segundo. Ele não é o compasso musical: é o pedaço de PCM
# que o gerador pede de cada vez, e é por isso que a nota longa precisa atravessar a emenda.
const AMOSTRAS_POR_COMPASSO := 11025
const BARRA := "musica"
# -12 dB: a trilha fica atrás dos efeitos, e o barramento próprio deixa o jogador regular só ela.
const VOLUME_DB := -12.0

const CENA_PARTIDA := "partida"
const CENA_MENU := "menu"
const CENA_CARREGAMENTO := "carregamento"
const CENAS := [CENA_PARTIDA, CENA_MENU, CENA_CARREGAMENTO]

# Povo sem tema cai no padrão, que é o mesmo que a suíte sempre mediu: assim uma chamada antiga
# continua devolvendo a mesma música.
const POVO_PADRAO := "roma"

# Modo de cada povo. O dórico é o chão do jogo; o sabor vem da terça e da sexta. São sete graus ou
# cinco, e o gerador lê só os graus que existem, então modo de cinco notas não estoura a matriz.
const MODOS := {
	"egito": [0, 1, 4, 5, 7, 8, 11],
	"roma": [0, 2, 4, 5, 7, 9, 11],
	"maias": [0, 3, 5, 7, 10],
	"estados_unidos": [0, 2, 4, 7, 9],
	"portugal": [0, 2, 3, 5, 7, 9, 10],
	"india": [0, 1, 3, 5, 7, 8, 10],
	"inglaterra": [0, 2, 3, 5, 7, 8, 10],
	"brasil": [0, 2, 4, 6, 7, 9, 11],
}

# Fundamental do povo, em hertz. Roma fica em 110 Hz porque é o povo padrão e a suíte mede o baixo
# nessa frequência; os outros povos andam no entorno dela, sem sair do registro grave.
const BASES := {
	"egito": 103.83,
	"roma": 110.0,
	"maias": 116.54,
	"estados_unidos": 98.0,
	"portugal": 123.47,
	"india": 130.81,
	"inglaterra": 138.59,
	"brasil": 146.83,
}

# A trilha anda a 60 BPM: um tempo por segundo, que são 22050 amostras, e quatro tempos por compasso
# musical, que são quatro segundos e oito blocos de render. O bloco de meio segundo continua sendo
# a unidade que o tocador pede; o compasso musical é a unidade em que a música é pensada.
const BPM := 60
const AMOSTRAS_POR_TEMPO := 22050
const TEMPOS_POR_COMPASSO := 4
const AMOSTRAS_POR_COMPASSO_MUSICAL := 88200
const BLOCOS_POR_COMPASSO_MUSICAL := 8

# A frase de cada época, em tempos: `ataques` é quando a nota entra e `duracoes` é quanto ela fica.
# A época mais densa tem uma nota por tempo, que é o teto da trilha: nada de arpejo nem de nota
# picada, e a última nota sempre alcança o fim do compasso para a frase não morrer no meio.
const MELODIA_DA_EPOCA := [
	{"ataques": [0.0], "duracoes": [3.8]},
	{"ataques": [0.0, 2.0], "duracoes": [2.6, 1.9]},
	{"ataques": [0.0, 1.5, 3.0], "duracoes": [2.4, 2.0, 1.0]},
	{"ataques": [0.0, 1.0, 2.0, 3.0], "duracoes": [1.6, 1.2, 1.6, 1.0]},
]

# A volta harmônica do chão: tônica, quinta, terça, tônica. Uma fundamental por compasso musical, e
# o baixo muda só na virada do compasso, então a harmonia não corre atrás da melodia.
const GRAUS_DO_CHAO := [0, 4, 2, 0]

# O corpo do chão cresce de era em era: o peso da oitava do baixo sobe um quarto por época. É o que
# deixa a última era mais cheia sem tocar no tempo nem na densidade, e sem pôr brilho na melodia,
# que fica em seno puro porque é o timbre mais redondo que existe.
const CRESCIMENTO_DO_CORPO := 0.25

# Cortes de tensão em quatro degraus. A tensão 0,5 cai no degrau 1, que é o que a suíte mede, e a
# tensão 1,0 cai no degrau 3, o cerco.
const CORTES_DA_TENSAO := [0.40, 0.70, 0.90]

# Nome dos degraus, para quem monta o clima não escrever número solto no main.
const CLIMA_CALMA := 0
const CLIMA_ATENTO := 1
const CLIMA_GUERRA := 2
const CLIMA_CERCO := 3

# Um degrau por clima. `pulso` é quantas vezes o grave marca o compasso musical, e `amp_pulso` é o
# peso dessa marca: ela é um seno grave de ataque lento, não um golpe de ruído. `segunda` é o peso da
# oitava do baixo, que dá corpo; `quinta` é o peso da quinta pura, que abre o chão; `ganho` é o
# volume do degrau. Nenhum degrau tem percussão, então o que aperta é o grave, não o ataque.
const CLIMAS := [
	{
		"nome": "calma", "pulso": 0, "amp_pulso": 0.0,
		"baixo_oitava": false, "segunda": 0.16, "quinta": 0.9, "ganho": 0.92,
	},
	{
		"nome": "atento", "pulso": 0, "amp_pulso": 0.0,
		"baixo_oitava": false, "segunda": 0.14, "quinta": 1.0, "ganho": 1.0,
	},
	{
		"nome": "guerra", "pulso": 1, "amp_pulso": 0.045,
		"baixo_oitava": true, "segunda": 0.18, "quinta": 1.1, "ganho": 1.0,
	},
	{
		"nome": "cerco", "pulso": 2, "amp_pulso": 0.050,
		"baixo_oitava": true, "segunda": 0.22, "quinta": 1.2, "ganho": 1.0,
	},
]

# Quantos blocos a passagem entre dois estados leva. Dois já basta para o ouvido não ouvir corte, e
# um valor maior embolaria a chegada da cena nova.
const COMPASSOS_DE_PASSAGEM := 2

# Passo de segunda domina e o fim da frase puxa de volta ao grau 0.
const PESOS := [
	[1, 9, 4, 1, 0, 0, 0],
	[7, 1, 8, 2, 0, 0, 0],
	[2, 7, 1, 9, 2, 0, 0],
	[0, 2, 8, 1, 8, 2, 0],
	[0, 0, 2, 9, 1, 8, 2],
	[0, 0, 0, 2, 9, 1, 8],
	[9, 0, 0, 0, 3, 8, 1],
]

# Amplitudes. A soma de tudo que soa junto fica abaixo de 0,40, então não existe pico de camada, e o
# teto de 0,80 do fim do arquivo é só rede de segurança.
const AMP_BAIXO := 0.15
const AMP_QUINTA := 0.05
const AMP_MELODIA := 0.09

# Ataques longos: a nota entra como corda abafada, não como tecla. A cauda decai em segundos, e a
# rampa de saída tira o degrau seco no fim da nota, que é o que estala.
const ATAQUE_DO_BAIXO := 0.5
const ATAQUE_DA_QUINTA := 1.2
const ATAQUE_DA_MELODIA := 0.35
const ATAQUE_DO_PULSO := 0.06
const DECAIMENTO_DO_BAIXO := 0.25
const DECAIMENTO_DA_QUINTA := 0.22
const DECAIMENTO_DA_MELODIA := 0.5
const DECAIMENTO_DO_PULSO := 1.1
const SOLTURA := 0.45
# O chão cobre o compasso musical inteiro menos a respiração do fim: 3,9 s de 4 s.
const DURACAO_DO_BAIXO := 3.9
const DURACAO_DO_PULSO := 0.9

var povo := POVO_PADRAO
var epoca := 0
var tensao := 0.5
var clima := 1
var cena := CENA_PARTIDA
var ligada := false
var compasso_atual := 0
var semente_da_partida := 0
var playback: AudioStreamGeneratorPlayback = null

var _player: AudioStreamPlayer = null
var _gerador: AudioStreamGenerator = null
var _estado_anterior := {}
var _transicao_restante := 0


func _ready() -> void:
	# O barramento próprio deixa o lead abaixar a música sem mexer no resto.
	var indice := AudioServer.get_bus_index(BARRA)
	if indice == -1:
		AudioServer.add_bus()
		indice = AudioServer.bus_count - 1
		AudioServer.set_bus_name(indice, BARRA)
		AudioServer.set_bus_volume_db(indice, VOLUME_DB)
	_gerador = AudioStreamGenerator.new()
	_gerador.mix_rate = TAXA
	_gerador.buffer_length = 0.5
	_player = AudioStreamPlayer.new()
	_player.stream = _gerador
	_player.bus = BARRA
	add_child(_player)
	# Nasce calada para a trilha entrar no momento escolhido pela cena.
	ligada = false
	playback = null


func definir_povo(id: String) -> void:
	var novo := id if MODOS.has(id) else POVO_PADRAO
	if novo == povo:
		return
	var velho := estado_atual()
	povo = novo
	_trocar_de(velho)


func definir_epoca(n: int) -> void:
	var seguro := clampi(n, 0, MELODIA_DA_EPOCA.size() - 1)
	if seguro == epoca:
		return
	var velho := estado_atual()
	epoca = seguro
	_trocar_de(velho)


func definir_clima(n: int) -> void:
	var seguro := clampi(n, 0, CLIMAS.size() - 1)
	if seguro == clima:
		return
	var velho := estado_atual()
	clima = seguro
	_trocar_de(velho)


func definir_cena(id: String) -> void:
	var seguro := id if CENAS.has(id) else CENA_PARTIDA
	if seguro == cena:
		return
	var velho := estado_atual()
	cena = seguro
	_trocar_de(velho)


func definir_tensao(v: float) -> void:
	tensao = clampf(v, 0.0, 1.0)
	definir_clima(clima_da_tensao(tensao))


func estado_atual() -> Dictionary:
	return {"povo": povo, "epoca": epoca, "clima": clima, "cena": cena}


func ligar() -> void:
	if ligada:
		return
	if _player == null:
		return
	_player.stream_paused = false
	if not _player.playing:
		_player.play()
	playback = _player.get_stream_playback() as AudioStreamGeneratorPlayback
	ligada = true


func desligar() -> void:
	if _player != null:
		_player.stop()
	playback = null
	ligada = false
	_estado_anterior = {}
	_transicao_restante = 0


func esta_ligada() -> bool:
	return ligada


func em_transicao() -> bool:
	return _transicao_restante > 0


# Entrega o próximo bloco e anda o contador. Fica público porque é o que a suíte chama para provar a
# passagem sem depender de tocador nem de quadro.
func proximo_compasso() -> PackedFloat32Array:
	var atual := pcm_do_estado(povo, epoca, clima, cena, compasso_atual, semente_da_partida)
	if _transicao_restante > 0:
		var passo := COMPASSOS_DE_PASSAGEM - _transicao_restante
		var peso := float(passo + 1) / float(COMPASSOS_DE_PASSAGEM + 1)
		var velho := pcm_do_estado(
			String(_estado_anterior.get("povo", POVO_PADRAO)),
			int(_estado_anterior.get("epoca", 0)),
			int(_estado_anterior.get("clima", 1)),
			String(_estado_anterior.get("cena", CENA_PARTIDA)),
			compasso_atual, semente_da_partida)
		atual = misturar(velho, atual, peso)
		_transicao_restante -= 1
		if _transicao_restante == 0:
			_estado_anterior = {}
	compasso_atual += 1
	return atual


func _trocar_de(velho: Dictionary) -> void:
	if not ligada:
		return
	# Trocar de estado no meio do compasso cortaria o som; a passagem começa no bloco seguinte.
	_estado_anterior = velho
	_transicao_restante = COMPASSOS_DE_PASSAGEM


func _process(_delta: float) -> void:
	if not ligada or playback == null:
		return
	var gerados := 0
	# O bloco inteiro vai de uma vez para o buffer não oscilar.
	while playback.get_frames_available() >= AMOSTRAS_POR_COMPASSO and gerados < 4:
		var mono := proximo_compasso()
		# O gerador trabalha em estéreo, então a amostra mono vai para os dois lados.
		var vetor := PackedVector2Array()
		vetor.resize(mono.size())
		for i in range(mono.size()):
			vetor[i] = Vector2(mono[i], mono[i])
		playback.push_buffer(vetor)
		gerados += 1


static func clima_da_tensao(valor: float) -> int:
	var seguro := clampf(valor, 0.0, 1.0)
	for degrau in range(CORTES_DA_TENSAO.size()):
		if seguro <= float(CORTES_DA_TENSAO[degrau]):
			return degrau
	return CLIMAS.size() - 1


static func misturar(a: PackedFloat32Array, b: PackedFloat32Array, peso: float) -> PackedFloat32Array:
	# Passagem suave: os dois blocos soam juntos e o peso anda do antigo para o novo. Sem isso a
	# troca de clima seria um corte seco no meio da frase.
	var quanto := clampf(peso, 0.0, 1.0)
	if a.size() != b.size():
		return b
	var saida := PackedFloat32Array()
	saida.resize(b.size())
	for i in range(b.size()):
		saida[i] = a[i] * (1.0 - quanto) + b[i] * quanto
	return saida


static func pcm_do_compasso(epoca_pedida: int, compasso: int, semente: int) -> PackedFloat32Array:
	# A chamada curta existe para quem só quer o clima padrão da época.
	return pcm_do_compasso_com_tensao(epoca_pedida, compasso, semente, 0.5)


static func pcm_do_compasso_com_tensao(epoca_pedida: int, compasso: int, semente: int, valor_tensao: float) -> PackedFloat32Array:
	return pcm_do_estado(
		POVO_PADRAO, epoca_pedida, clima_da_tensao(valor_tensao), CENA_PARTIDA, compasso, semente)


static func pcm_do_estado(id_povo: String, epoca_pedida: int, clima_pedido: int, cena_pedida: String, compasso: int, semente: int) -> PackedFloat32Array:
	var povo_seguro := id_povo if MODOS.has(id_povo) else POVO_PADRAO
	var epoca_segura := clampi(epoca_pedida, 0, MELODIA_DA_EPOCA.size() - 1)
	var clima_seguro := clampi(clima_pedido, 0, CLIMAS.size() - 1)
	var cena_segura := cena_pedida if CENAS.has(cena_pedida) else CENA_PARTIDA
	var total := AMOSTRAS_POR_COMPASSO
	var saida := PackedFloat32Array()
	# `resize` já entrega as amostras em zero, então não há varredura de limpeza: são 11025 amostras
	# por bloco e a trilha é gerada várias vezes por segundo.
	saida.resize(total)

	# O bloco tem meio segundo, mas a música pensa em compassos de quatro segundos. Quem anda no
	# tempo absoluto é a barra, e cada bloco é uma janela dentro dela: assim uma nota de 3,8 s
	# atravessa oito blocos sem recomeçar a fase, e a emenda entre dois blocos não estala.
	var barra := int(floor(float(compasso) / float(BLOCOS_POR_COMPASSO_MUSICAL)))
	var inicio_do_compasso := barra * AMOSTRAS_POR_COMPASSO_MUSICAL
	var bloco_inicio := compasso * total
	var janela_fim := bloco_inicio + total

	# Só o rng local sorteia, então o mesmo pedido devolve o mesmo bloco. A semente usa os eixos já
	# limitados: pedir época 9 tem de dar exatamente a época 3, e não uma melodia parecida com outro
	# sorteio. Ela carrega a barra e não o bloco porque a frase é composta por compasso musical: se
	# dependesse do bloco, a mesma nota mudaria de altura na emenda, e o corte apareceria no meio
	# da nota longa.
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([
		CENAS.find(cena_segura), epoca_segura, clima_seguro, barra, semente,
		POVO_PADRAO.hash() if povo_seguro == POVO_PADRAO else povo_seguro.hash(),
	])

	var graus: Array = MODOS[povo_seguro]
	var base := float(BASES[povo_seguro])
	var dados: Dictionary = CLIMAS[clima_seguro]
	var na_partida := cena_segura == CENA_PARTIDA
	var carregando := cena_segura == CENA_CARREGAMENTO
	var ganho := float(dados["ganho"])
	var fator_cena := 1.0
	if cena_segura == CENA_MENU:
		fator_cena = 0.85
	elif carregando:
		# O carregamento é o esqueleto: fica só o chão, sem quinta e sem melodia.
		fator_cena = 0.70

	# Cada voz é um evento com começo, duração e envelope próprios, no tempo absoluto da barra. A
	# lista é montada por compasso musical, então as notas se sobrepõem como numa partitura, e não
	# como uma sequência de golpes.
	var eventos: Array = []
	var n := graus.size()
	# O primeiro grau sai da semente da partida: cada partida tem o seu tema, e a conta vale em
	# qualquer povo, com cinco ou sete notas no modo. O 3 é primo de 5 e de 7, então sementes
	# diferentes nunca abrem no mesmo grau.
	var grau := posmod(semente * 3 + barra * 2, n)
	var grau_do_chao: int = int(GRAUS_DO_CHAO[posmod(barra, GRAUS_DO_CHAO.size())])
	var freq_do_chao := base * pow(2.0, float(graus[grau_do_chao]) / 12.0)
	var freq_do_baixo := freq_do_chao
	# Do degrau de guerra em diante o chão cai uma oitava, que é o que engrossa e escurece.
	if bool(dados["baixo_oitava"]):
		freq_do_baixo = freq_do_chao / 2.0

	# O chão: a fundamental, a oitava fraca (corpo) e a quinta pura (abertura).
	var amp_baixo := AMP_BAIXO * ganho
	var corpo := amp_baixo * float(dados["segunda"]) * (1.0 + CRESCIMENTO_DO_CORPO * float(epoca_segura))
	eventos.append([
		inicio_do_compasso, DURACAO_DO_BAIXO, freq_do_baixo, amp_baixo,
		ATAQUE_DO_BAIXO, DECAIMENTO_DO_BAIXO, corpo,
	])
	if not carregando:
		eventos.append([
			inicio_do_compasso, DURACAO_DO_BAIXO, freq_do_baixo * 1.5,
			AMP_QUINTA * float(dados["quinta"]) * ganho,
			ATAQUE_DA_QUINTA, DECAIMENTO_DA_QUINTA, 0.0,
		])

	# A melodia: uma nota por tempo no máximo, cada uma com o seu ataque lento e a sua cauda. A
	# caminhada usa os pesos do modo, então a frase anda de vizinho em vizinho e não salta. A nota é
	# seno puro, sem segundo harmônico: é o que soa redondo e não cansa depois de meia hora.
	if not carregando:
		var tabela: Dictionary = MELODIA_DA_EPOCA[epoca_segura]
		var ataques: Array = tabela["ataques"]
		var duracoes: Array = tabela["duracoes"]
		var quantas := ataques.size()
		if not na_partida:
			# No menu a frase perde a última nota: mesma música, mais espaço entre as notas.
			quantas = maxi(1, quantas - 1)
		for nota in range(quantas):
			var semitom: int = graus[grau]
			var freq := base * 2.0 * pow(2.0, float(semitom) / 12.0)
			var espera := float(ataques[nota])
			var inicio := inicio_do_compasso + int(espera * float(AMOSTRAS_POR_TEMPO))
			var duracao := minf(float(duracoes[nota]), float(TEMPOS_POR_COMPASSO) - espera)
			eventos.append([
				inicio, duracao, freq, AMP_MELODIA * ganho,
				ATAQUE_DA_MELODIA, DECAIMENTO_DA_MELODIA, 0.0,
			])
			if nota < quantas - 1:
				grau = _proximo_grau(grau, n, rng)

	# A marca do grave nos degraus de cima: dois pulsos no cerco, um na guerra, nenhum na paz. É um
	# seno de ataque lento, então o ouvido lê como peso, não como batida.
	if na_partida:
		var pulsos := int(dados["pulso"])
		var amp_pulso := float(dados["amp_pulso"])
		for pulso in range(pulsos):
			eventos.append([
				inicio_do_compasso + pulso * 2 * AMOSTRAS_POR_TEMPO, DURACAO_DO_PULSO,
				freq_do_baixo, amp_pulso, ATAQUE_DO_PULSO, DECAIMENTO_DO_PULSO, 0.0,
			])

	# Renderização: para cada voz, só a janela que cai dentro deste bloco. O avanço de fase é
	# contínuo a partir do começo absoluto da nota, e a fase não reinicia na borda do bloco: é isso
	# que faz a nota longa soar inteira em vez de pulsar a cada meio segundo.
	var inv := 1.0 / float(TAXA)
	for evento in eventos:
		var linha: Array = evento
		var amp := float(linha[3])
		var harmonico := float(linha[6])
		if amp <= 0.0 and harmonico <= 0.0:
			continue
		var inicio: int = int(linha[0])
		var duracao: float = float(linha[1])
		var freq: float = float(linha[2])
		var ataque: float = float(linha[4])
		var decaimento: float = float(linha[5])
		var fim := inicio + int(duracao * float(TAXA))
		var primeiro := maxi(inicio, bloco_inicio)
		var ultimo := mini(fim, janela_fim)
		if ultimo <= primeiro:
			continue
		var passo := TAU * freq * inv
		var t := float(primeiro - inicio) * inv
		var fase := passo * float(primeiro - inicio)
		var cauda := exp(-decaimento * t)
		var queda := 1.0 - decaimento * inv
		var ataque_inv := 1.0 / ataque
		var soltura_inv := 1.0 / SOLTURA
		var tem_harmonico := harmonico > 0.0
		for j in range(primeiro - bloco_inicio, ultimo - bloco_inicio):
			var env := cauda
			if t < ataque:
				env *= t * ataque_inv
			var resta := duracao - t
			if resta < SOLTURA:
				env *= resta * soltura_inv
			var valor := sin(fase) * amp
			if tem_harmonico:
				valor += sin(fase + fase) * harmonico
			saida[j] += valor * env
			fase += passo
			t += inv
			cauda *= queda

	if fator_cena != 1.0:
		for i in range(total):
			saida[i] *= fator_cena

	# O teto evita estouro no mixer quando as camadas se somam.
	var pico := 0.0
	for i in range(total):
		var v := saida[i]
		if v < 0.0:
			v = -v
		if v > pico:
			pico = v
	if pico >= 0.80:
		var fator := 0.80 / pico
		for i in range(total):
			saida[i] = clampf(saida[i] * fator, -0.7999, 0.7999)
	return saida


# Caminhada de grau em grau: soma os pesos da linha, sorteia um alvo e anda até achar a coluna. Fica
# fora do laço de render porque só a montagem da frase precisa dela.
static func _proximo_grau(grau_atual: int, notas_do_modo: int, rng: RandomNumberGenerator) -> int:
	var linha: Array = PESOS[grau_atual]
	var soma := 0
	for coluna in range(notas_do_modo):
		soma += int(linha[coluna])
	if soma <= 0:
		return 0
	var alvo := rng.randi_range(0, soma - 1)
	var acumulado := 0
	for coluna in range(notas_do_modo):
		acumulado += int(linha[coluna])
		if alvo < acumulado:
			return coluna
	return 0
