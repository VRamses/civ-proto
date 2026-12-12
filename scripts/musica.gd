class_name Musica
extends Node

# A música nasce do código: nenhum arquivo de áudio entra no projeto.
const TAXA := 22050
const VOZES := 4
const AMOSTRAS_POR_COMPASSO := 11025
const BARRA := "musica"
const VOLUME_DB := -12.0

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

var epoca := 0
var tensao := 0.5
var ligada := false
var compasso_atual := 0
var semente_da_partida := 0
var playback: AudioStreamGeneratorPlayback = null

var _player: AudioStreamPlayer = null
var _gerador: AudioStreamGenerator = null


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


func definir_epoca(n: int) -> void:
	epoca = clampi(n, 0, 3)


func definir_tensao(v: float) -> void:
	tensao = clampf(v, 0.0, 1.0)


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


func esta_ligada() -> bool:
	return ligada


func _process(_delta: float) -> void:
	if not ligada or playback == null:
		return
	var gerados := 0
	# O compasso inteiro vai de uma vez para o buffer não oscilar.
	while playback.get_frames_available() >= AMOSTRAS_POR_COMPASSO and gerados < 4:
		var mono := pcm_do_compasso_com_tensao(epoca, compasso_atual, semente_da_partida, tensao)
		# O gerador trabalha em estéreo, então a amostra mono vai para os dois lados.
		var vetor := PackedVector2Array()
		vetor.resize(mono.size())
		for i in range(mono.size()):
			vetor[i] = Vector2(mono[i], mono[i])
		playback.push_buffer(vetor)
		compasso_atual += 1
		gerados += 1


static func pcm_do_compasso(epoca: int, compasso: int, semente: int) -> PackedFloat32Array:
	# A chamada curta existe para quem só quer o clima padrão da época.
	return pcm_do_compasso_com_tensao(epoca, compasso, semente, 0.5)


static func pcm_do_compasso_com_tensao(epoca: int, compasso: int, semente: int, tensao: float) -> PackedFloat32Array:
	var epoca_segura := clampi(epoca, 0, 3)
	var tensao_segura := clampf(tensao, 0.0, 1.0)
	var total := AMOSTRAS_POR_COMPASSO
	var saida := PackedFloat32Array()
	saida.resize(total)
	for i in range(total):
		saida[i] = 0.0

	# Só o rng local sorteia, então o mesmo pedido devolve o mesmo compasso. A semente usa a época
	# e a tensão já limitadas: pedir época 9 tem de dar exatamente a época 3, e não uma melodia
	# parecida com outro sorteio.
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([epoca_segura, compasso, semente, int(tensao_segura * 1000.0)])

	# O dórico e o frígio devem o clima à terceira menor do modo.
	var graus: Array = [0, 2, 3, 5, 7, 9, 10]
	var base := 110.0
	match epoca_segura:
		1:
			graus = [0, 2, 4, 7, 9]
			base = 98.0
		2:
			graus = [0, 3, 5, 7, 10]
		3:
			graus = [0, 1, 3, 5, 7, 8, 10]
			base = 123.47

	var n := graus.size()
	var grau := 0
	if compasso % 4 != 0:
		grau = rng.randi_range(0, n - 1)

	# Oito notas por compasso, uma por meio tempo. O ângulo anda somando em vez de multiplicar freq
	# por t a cada amostra: tirar a multiplicação de dentro do laço foi o que sobrou de uma tentativa
	# de trocar sin() por tabela, que saiu mais cara (14,97 ms contra 5,91 ms) e foi desfeita.
	var passo := int(AMOSTRAS_POR_COMPASSO / 8)
	var amp_melodia := 0.18
	for nota in range(8):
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
		if nota < 7:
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

	# Tensão alta derruba o baixo uma oitava e aperta o chão harmônico.
	var freq_baixo := base
	if tensao_segura > 0.7:
		freq_baixo = base / 2.0
	var amp_baixo := 0.22
	var passo_baixo := TAU * freq_baixo / float(TAXA)
	var angulo_baixo := 0.0
	for j in range(total):
		var t := float(j) / float(TAXA)
		var ataque := minf(1.0, t / 0.01)
		var fundamental := sin(angulo_baixo)
		var segundo := 0.3 * sin(angulo_baixo * 2.0)
		saida[j] += (fundamental + segundo) * ataque * amp_baixo
		angulo_baixo += passo_baixo

	# O ruído curto marca o pulso sem competir com a melodia.
	var amp_percussao := 0.10 + 0.20 * tensao_segura
	var probabilidade := 0.25 + 0.5 * tensao_segura
	var golpes := [true, false, false, false]
	for tempo in range(1, 4):
		if rng.randf() < probabilidade:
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

	# O teto evita estouro no mixer quando as três camadas se somam.
	var pico := 0.0
	for i in range(total):
		pico = maxf(pico, absf(saida[i]))
	if pico >= 0.80:
		var fator := 0.80 / pico
		for i in range(total):
			saida[i] = clampf(saida[i] * fator, -0.7999, 0.7999)
	return saida
