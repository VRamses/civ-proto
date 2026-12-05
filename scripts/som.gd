extends Node
class_name Som

# Som do jogo gerado em código, sem arquivo de áudio no repositório: a decisão está em
# `docs/estudio/decisoes/002-som-gerado-em-codigo.md`. Cada evento é uma receita de segmentos
# (frequência de entrada, frequência de saída, duração, ruído e ganho) e o PCM é montado aqui,
# mono, 22.050 Hz, 16 bits. Nada de amostra de terceiro, nada de arquivo binário para versionar,
# e o mesmo nome devolve sempre a mesma onda, então a prova headless compara byte a byte.
#
# O nó toca: quatro vozes em paralelo para o clique de um botão não cortar o som do turno, e o
# mudo desliga a voz e a mixagem de uma vez (`AudioServer`), em vez de zerar volume e continuar
# gastando CPU com o que ninguém ouve.

const TAXA := 22050
const VOZES := 4
const ATAQUE := 0.004          # 4 ms: sem estalo no começo, curto o bastante para o som não atrasar
const SAIDA := 0.008           # 8 ms de queda no fim: a onda termina em zero, sem clique
const CANAL_MESTRE := "Master"

# Uma receita por evento. `freq_fim` ausente mantém a frequência; `silencio` é pausa em segundos;
# `rasca` é a fração de ruído somada à senoide (percussão), `ganho` é o pico antes do envelope.
const RECEITAS := {
	"clique": [
		{"freq": 880.0, "dur": 0.055, "ganho": 0.30},
	],
	"mover": [
		{"freq": 494.0, "freq_fim": 587.0, "dur": 0.13, "ganho": 0.30},
	],
	"ordem_recusada": [
		{"freq": 330.0, "freq_fim": 262.0, "dur": 0.07, "ganho": 0.26},
		{"silencio": 0.02},
		{"freq": 262.0, "freq_fim": 208.0, "dur": 0.09, "ganho": 0.26},
	],
	"turno": [
		{"freq": 392.0, "dur": 0.09, "ganho": 0.24},
		{"freq": 523.25, "dur": 0.16, "ganho": 0.26},
	],
	"fundar": [
		{"freq": 523.25, "dur": 0.10, "ganho": 0.24},
		{"freq": 659.25, "dur": 0.10, "ganho": 0.24},
		{"freq": 783.99, "dur": 0.18, "ganho": 0.26},
	],
	"producao": [
		{"freq": 698.46, "freq_fim": 880.0, "dur": 0.15, "ganho": 0.26},
	],
	"pesquisa": [
		{"freq": 783.99, "dur": 0.08, "ganho": 0.22},
		{"freq": 1174.66, "dur": 0.20, "ganho": 0.24},
	],
	"combate": [
		{"freq": 147.0, "freq_fim": 110.0, "dur": 0.10, "rasca": 0.55, "ganho": 0.34},
		{"freq": 110.0, "dur": 0.12, "rasca": 0.30, "ganho": 0.28},
	],
	"aviso": [
		{"freq": 1174.66, "dur": 0.05, "ganho": 0.20},
		{"silencio": 0.03},
		{"freq": 1174.66, "dur": 0.05, "ganho": 0.20},
	],
}

var _vozes: Array[AudioStreamPlayer] = []
var _cache := {}
var _mudo := false
var _toques := 0


func _ready() -> void:
	_montar_vozes()


# Nomes de evento que existem. A prova headless percorre esta lista e exige som em todos.
static func nomes() -> Array[String]:
	var lista: Array[String] = []
	for chave in RECEITAS.keys():
		lista.append(String(chave))
	lista.sort()
	return lista


static func existe(nome: String) -> bool:
	return RECEITAS.has(nome)


# Duração em segundos, somando os segmentos e as pausas.
static func duracao(nome: String) -> float:
	if not RECEITAS.has(nome):
		return 0.0
	var total := 0.0
	for parte in RECEITAS[nome]:
		total += float(parte.get("silencio", parte.get("dur", 0.0)))
	return total


# Onda do evento, pronta para o `AudioStreamPlayer`. `nome` desconhecido devolve um fluxo vazio
# em vez de estourar: som é enfeite, e um nome errado não pode derrubar a partida.
static func gerar(nome: String) -> AudioStreamWAV:
	var fluxo := AudioStreamWAV.new()
	fluxo.format = AudioStreamWAV.FORMAT_16_BITS
	fluxo.mix_rate = TAXA
	fluxo.stereo = false
	fluxo.loop_mode = AudioStreamWAV.LOOP_DISABLED
	if not RECEITAS.has(nome):
		fluxo.data = PackedByteArray()
		return fluxo
	var amostras := PackedFloat32Array()
	var semente := 7919 + nome.length() * 131
	for parte in RECEITAS[nome]:
		if parte.has("silencio"):
			var mudas := int(round(float(parte["silencio"]) * TAXA))
			for i in mudas:
				amostras.append(0.0)
			continue
		var freq := float(parte.get("freq", 440.0))
		var freq_fim := float(parte.get("freq_fim", freq))
		var dur := float(parte.get("dur", 0.1))
		var ganho := float(parte.get("ganho", 0.25))
		var rasca := float(parte.get("rasca", 0.0))
		var total := int(round(dur * TAXA))
		var fase := 0.0
		for i in total:
			var t := float(i) / TAXA
			var fracao := float(i) / maxf(1.0, float(total - 1))
			var f := lerpf(freq, freq_fim, fracao)
			fase += TAU * f / TAXA
			var env := _envelope(t, dur)
			var onda := sin(fase) + 0.32 * sin(fase * 2.0)
			if rasca > 0.0:
				semente = (semente * 1103515245 + 12345) & 0x7fffffff
				var ruido := float(semente) / float(0x7fffffff) * 2.0 - 1.0
				onda = lerpf(onda, ruido + 0.25 * sin(fase), rasca)
			amostras.append(clampf(onda * env * ganho, -1.0, 1.0))
	var dados := PackedByteArray()
	dados.resize(amostras.size() * 2)
	for i in amostras.size():
		dados.encode_s16(i * 2, int(round(amostras[i] * 32767.0)))
	fluxo.data = dados
	return fluxo


# Ataque linear curto, queda exponencial e os últimos 8 ms indo a zero: é o que separa um som
# seco de um estalo digital.
static func _envelope(t: float, dur: float) -> float:
	var env := 1.0
	if t < ATAQUE:
		env = t / ATAQUE
	var queda := exp(-t / maxf(0.02, dur * 0.35))
	env *= queda
	if dur - t < SAIDA:
		env *= maxf(0.0, (dur - t) / SAIDA)
	return env


# Pico absoluto da onda, de 0 a 1. Serve à prova que exige som audível e sem estouro.
static func pico(nome: String) -> float:
	var fluxo := gerar(nome)
	var dados := fluxo.data
	var maior := 0.0
	var i := 0
	while i + 1 < dados.size():
		var valor := absf(float(dados.decode_s16(i)) / 32767.0)
		maior = maxf(maior, valor)
		i += 2
	return maior


func _montar_vozes() -> void:
	if not _vozes.is_empty():
		return
	for i in VOZES:
		var voz := AudioStreamPlayer.new()
		voz.name = "Voz%d" % i
		voz.bus = CANAL_MESTRE
		add_child(voz)
		_vozes.append(voz)


# Toca um evento e devolve se alguma voz recebeu o som. Fora da árvore nada toca (o
# AudioStreamPlayer só reproduz depois de entrar na cena, e o autoteste cria o nó antes disso):
# o guarda evita o erro do motor em vez de engolir o som no jogo, onde o nó está sempre na cena.
# Com o mudo ligado nada é tocado e o contador não sobe, então a prova consegue separar "pediu"
# de "saiu som".
func tocar(nome: String, volume_db := 0.0) -> bool:
	if _mudo or not RECEITAS.has(nome) or not is_inside_tree():
		return false
	_montar_vozes()
	if not _cache.has(nome):
		_cache[nome] = gerar(nome)
	var escolhida: AudioStreamPlayer = null
	for voz in _vozes:
		if not voz.playing:
			escolhida = voz
			break
	if escolhida == null:
		escolhida = _vozes[_toques % _vozes.size()]
	escolhida.stream = _cache[nome]
	escolhida.volume_db = volume_db
	escolhida.play()
	_toques += 1
	return true


func definir_mudo(mudo: bool) -> void:
	_mudo = mudo
	var indice := AudioServer.get_bus_index(CANAL_MESTRE)
	if indice >= 0:
		AudioServer.set_bus_mute(indice, mudo)
	if mudo:
		for voz in _vozes:
			voz.stop()


func esta_mudo() -> bool:
	return _mudo


func toques() -> int:
	return _toques


func quantas_vozes() -> int:
	_montar_vozes()
	return _vozes.size()


func preaquecer() -> void:
	for nome in nomes():
		_cache[nome] = gerar(nome)


func tem_cache(nome: String) -> bool:
	return _cache.has(nome)
