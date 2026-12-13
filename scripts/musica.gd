class_name Musica
extends Node

# A música nasce do código: nenhum arquivo de áudio entra no projeto.
#
# Quatro coisas decidem o que toca: o povo do jogador (o modo, que é o sabor), a época (a densidade
# de notas, que é o tamanho da frase), o clima (quatro degraus de tensão, do sossego ao cerco) e a
# cena (partida, menu ou carregamento). Trocar qualquer uma delas não corta o som: o nó guarda o
# estado antigo e mistura dois compassos na passagem, em `COMPASSOS_DE_PASSAGEM`.
const TAXA := 22050
const VOZES := 4
const AMOSTRAS_POR_COMPASSO := 11025
const BARRA := "musica"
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

# Notas por compasso em cada época: a frase cresce de quatro para dezesseis, uma por subdivisão.
const NOTAS_DA_EPOCA := [4, 8, 12, 16]

# Cortes de tensão em quatro degraus. A tensão 0,5 cai no degrau 1, que é o que a suíte mede, e a
# tensão 1,0 cai no degrau 3, o cerco.
const CORTES_DA_TENSAO := [0.40, 0.70, 0.90]

# Nome dos degraus, para quem monta o clima não escrever número solto no main.
const CLIMA_CALMA := 0
const CLIMA_ATENTO := 1
const CLIMA_GUERRA := 2
const CLIMA_CERCO := 3

# Um degrau por clima. `golpes` é quantos tempos do compasso levam percussão certa; `segunda` é o
# peso do harmônico do baixo; `dissonante` acrescenta uma voz de segunda menor, que é o que faz o
# clima de guerra doer sem virar ruído.
const CLIMAS := [
	{
		"nome": "calma", "golpes": 1, "amp_percussao": 0.05, "probabilidade": 0.15,
		"baixo_oitava": false, "segunda": 0.20, "dissonante": 0.0,
	},
	{
		"nome": "atento", "golpes": 2, "amp_percussao": 0.10, "probabilidade": 0.35,
		"baixo_oitava": false, "segunda": 0.30, "dissonante": 0.0,
	},
	{
		"nome": "guerra", "golpes": 3, "amp_percussao": 0.16, "probabilidade": 0.55,
		"baixo_oitava": true, "segunda": 0.35, "dissonante": 0.06,
	},
	{
		"nome": "cerco", "golpes": 4, "amp_percussao": 0.20, "probabilidade": 0.75,
		"baixo_oitava": true, "segunda": 0.45, "dissonante": 0.09,
	},
]

# Quantos compassos a passagem entre dois estados leva. Dois já basta para o ouvido não ouvir corte,
# e um valor maior embolaria a chegada da cena nova.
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
	var seguro := clampi(n, 0, 3)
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


# Entrega o próximo compasso e anda o contador. Fica público porque é o que a suíte chama para
# provar a passagem sem depender de tocador nem de quadro.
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
	# Trocar de estado no meio do compasso cortaria o som; a passagem começa no compasso seguinte.
	_estado_anterior = velho
	_transicao_restante = COMPASSOS_DE_PASSAGEM


func _process(_delta: float) -> void:
	if not ligada or playback == null:
		return
	var gerados := 0
	# O compasso inteiro vai de uma vez para o buffer não oscilar.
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
	# Passagem suave: os dois compassos soam juntos e o peso anda do antigo para o novo. Sem isso a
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
	var epoca_segura := clampi(epoca_pedida, 0, 3)
	var clima_seguro := clampi(clima_pedido, 0, CLIMAS.size() - 1)
	var cena_segura := cena_pedida if CENAS.has(cena_pedida) else CENA_PARTIDA
	var total := AMOSTRAS_POR_COMPASSO
	var saida := PackedFloat32Array()
	saida.resize(total)
	for i in range(total):
		saida[i] = 0.0

	# Só o rng local sorteia, então o mesmo pedido devolve o mesmo compasso. A semente usa os quatro
	# eixos já limitados: pedir época 9 tem de dar exatamente a época 3, e não uma melodia parecida
	# com outro sorteio.
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([
		CENAS.find(cena_segura), epoca_segura, clima_seguro, compasso, semente,
		POVO_PADRAO.hash() if povo_seguro == POVO_PADRAO else povo_seguro.hash(),
	])

	var graus: Array = MODOS[povo_seguro]
	var base := float(BASES[povo_seguro])
	var dados: Dictionary = CLIMAS[clima_seguro]
	var na_partida := cena_segura == CENA_PARTIDA
	# Menu e carregamento são a mesma música em versão menor: metade das notas, sem percussão, e o
	# carregamento abre mão também da segunda voz, que é o que deixa o baixo sozinho.
	var notas := int(NOTAS_DA_EPOCA[epoca_segura])
	if not na_partida:
		notas = maxi(2, notas / 2)
	var fator_cena := 1.0
	if cena_segura == CENA_MENU:
		fator_cena = 0.85
	elif cena_segura == CENA_CARREGAMENTO:
		fator_cena = 0.70
	var carregando := cena_segura == CENA_CARREGAMENTO

	var n := graus.size()
	var grau := 0
	if compasso % 4 != 0:
		grau = rng.randi_range(0, n - 1)

	# Uma nota por subdivisão do compasso, com o ângulo somando em vez de multiplicar freq por t a
	# cada amostra: tirar a multiplicação de dentro do laço foi o que sobrou de uma tentativa de
	# trocar sin() por tabela, que saiu mais cara (14,97 ms contra 5,91 ms) e foi desfeita.
	var passo := int(AMOSTRAS_POR_COMPASSO / notas)
	var amp_melodia := 0.18
	for nota in range(notas):
		var semitom: int = graus[grau]
		var freq := base * 2.0 * pow(2.0, float(semitom) / 12.0)
		var inicio := nota * passo
		var fim := mini(inicio + passo, total)
		var passo_angulo := TAU * freq / float(TAXA)
		var angulo := 0.0
		for j in range(inicio, fim):
			var t := float(j - inicio) / float(TAXA)
			var ataque := minf(1.0, t / 0.004)
			var envelope := ataque * exp(-t * 6.0)
			saida[j] += sin(angulo) * envelope * amp_melodia
			angulo += passo_angulo
		# Passo vizinho mantém a frase cantável e evita saltos sem motivo.
		if nota < notas - 1:
			var linha: Array = PESOS[grau]
			var soma := 0
			for c in range(n):
				soma += int(linha[c])
			var alvo := rng.randi_range(0, soma - 1)
			var acumulado := 0
			var escolhido := 0
			for c in range(n):
				acumulado += int(linha[c])
				if alvo < acumulado:
					escolhido = c
					break
			grau = escolhido

	# Do degrau de guerra em diante o baixo cai uma oitava, que é o que engrossa o chão.
	var freq_baixo := base
	if bool(dados["baixo_oitava"]):
		freq_baixo = base / 2.0
	var amp_baixo := 0.22
	var passo_baixo := TAU * freq_baixo / float(TAXA)
	var angulo_baixo := 0.0
	var peso_segunda := float(dados["segunda"])
	for j in range(total):
		var t := float(j) / float(TAXA)
		var ataque := minf(1.0, t / 0.01)
		var fundamental := sin(angulo_baixo)
		var segunda_voz := 0.0
		if not carregando:
			segunda_voz = peso_segunda * sin(angulo_baixo * 2.0)
		saida[j] += (fundamental + segunda_voz) * ataque * amp_baixo
		angulo_baixo += passo_baixo

	# A segunda menor é a dissonância que o ouvido lê como perigo: fica fora da melodia e só entra
	# nos dois degraus de cima.
	var peso_dissonante := float(dados["dissonante"])
	if peso_dissonante > 0.0 and not carregando:
		var freq_dissonante := (base / 2.0 if bool(dados["baixo_oitava"]) else base) * pow(2.0, 1.0 / 12.0)
		var passo_dissonante := TAU * freq_dissonante / float(TAXA)
		var angulo_dissonante := 0.0
		for j in range(total):
			var t := float(j) / float(TAXA)
			var ataque := minf(1.0, t / 0.05)
			saida[j] += sin(angulo_dissonante) * ataque * peso_dissonante
			angulo_dissonante += passo_dissonante

	# O ruído curto marca o pulso sem competir com a melodia. Na tela de menu e no carregamento ele
	# não entra: percussão ali prometeria uma partida que ainda não começou.
	if na_partida:
		var amp_percussao := float(dados["amp_percussao"])
		var probabilidade := float(dados["probabilidade"])
		var golpes := [true, false, false, false]
		var certos := int(dados["golpes"]) - 1
		for tempo in range(1, 4):
			if certos <= 0:
				break
			golpes[tempo] = true
			certos -= 1
		for tempo in range(4):
			if not golpes[tempo] and rng.randf() < probabilidade:
				golpes[tempo] = true
		var passo_tempo := int(AMOSTRAS_POR_COMPASSO / 4)
		var duracao_golpe := int(0.03 * TAXA)
		for tempo in range(4):
			if not golpes[tempo]:
				continue
			var inicio := tempo * passo_tempo
			for j in range(duracao_golpe):
				var idx := inicio + j
				if idx >= total:
					break
				var t := float(j) / float(TAXA)
				var envelope := exp(-t * 60.0)
				saida[idx] += rng.randf_range(-1.0, 1.0) * envelope * amp_percussao

	if fator_cena != 1.0:
		for i in range(total):
			saida[i] *= fator_cena

	# O teto evita estouro no mixer quando as camadas se somam.
	var pico := 0.0
	for i in range(total):
		pico = maxf(pico, absf(saida[i]))
	if pico >= 0.80:
		var fator := 0.80 / pico
		for i in range(total):
			saida[i] = clampf(saida[i] * fator, -0.7999, 0.7999)
	return saida
