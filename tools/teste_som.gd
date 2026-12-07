extends SceneTree
# Prova do som gerado em código: a receita de cada evento, o PCM que sai dela (taxa, bits, mono,
# envelope, pausa, pico sem estouro), o mesmo nome dando sempre a mesma onda, o nó com as quatro
# vozes, o mudo desligando a mixagem e o repositório sem arquivo de áudio de terceiro.
# Roda sem tela: Godot --headless --path . --script tools/teste_som.gd --quit

const SOM := preload("res://scripts/som.gd")

const ESPERADOS := [
	"aviso", "clique", "combate", "fundar", "mover",
	"ordem_recusada", "pesquisa", "producao", "turno",
]
const EXTENSOES_DE_AUDIO := [".wav", ".ogg", ".mp3", ".flac"]

# Total esperado de provas: o N é um contrato, não um acidente da máquina.
# Uma prova que aborta antes de contar (SCRIPT ERROR na avaliação do argumento
# do _ok, por exemplo) não soma em provas nem em falhas, então só o total
# entrega o aborto.
const TOTAL_ESPERADO := 35

var falhas := 0
var provas := 0
var som: Som


func _initialize() -> void:
	print("== teste do som ==")
	_conferir_contrato()
	_conferir_pcm()
	_conferir_receitas()
	_conferir_no()
	_conferir_mudo()
	_conferir_sem_arquivo()
	print("")
	if provas != TOTAL_ESPERADO:
		print("FALHOU: TESTE DO SOM: contou %d provas, esperava %d" % [provas, TOTAL_ESPERADO])
		falhas += 1
	print("provas: %d | falhas: %d" % [provas, falhas])
	if falhas > 0:
		print("TESTE DO SOM FALHOU")
		quit(1)
	else:
		print("TESTE DO SOM OK")
		quit(0)


func _ok(condicao: bool, texto: String) -> void:
	provas += 1
	if not condicao:
		falhas += 1
		print("FALHOU: ", texto)


func _conferir_contrato() -> void:
	var nomes := SOM.nomes()
	_ok(nomes.size() == ESPERADOS.size(),
		"o som tem os %d eventos da tabela, e não %d" % [ESPERADOS.size(), nomes.size()])
	var faltando: Array[String] = []
	for nome in ESPERADOS:
		if not nomes.has(nome):
			faltando.append(nome)
	_ok(faltando.is_empty(), "faltou evento na tabela: %s" % [", ".join(faltando)])
	_ok(SOM.existe("clique"), "clique existe")
	_ok(not SOM.existe("nao_existe"), "evento inventado não existe")
	_ok(SOM.TAXA == 22050, "a taxa é 22.050 Hz")
	_ok(SOM.VOZES == 4, "são quatro vozes em paralelo")


func _conferir_pcm() -> void:
	var vazios: Array[String] = []
	var estourados: Array[String] = []
	var baixos: Array[String] = []
	var cortados: Array[String] = []
	var formatos: Array[String] = []
	var canais: Array[String] = []
	for nome in SOM.nomes():
		var fluxo: AudioStreamWAV = SOM.gerar(nome)
		if fluxo.data.is_empty():
			vazios.append(nome)
			continue
		var esperado := int(round(SOM.duracao(nome) * SOM.TAXA)) * 2
		if absi(fluxo.data.size() - esperado) > 4:
			cortados.append("%s (%d de %d bytes)" % [nome, fluxo.data.size(), esperado])
		if fluxo.format != AudioStreamWAV.FORMAT_16_BITS:
			formatos.append(nome)
		if fluxo.stereo:
			canais.append(nome)
		if fluxo.mix_rate != SOM.TAXA:
			formatos.append(nome)
		var pico: float = SOM.pico(nome)
		if pico > 0.98:
			estourados.append("%s (%.2f)" % [nome, pico])
		if pico < 0.10:
			baixos.append("%s (%.2f)" % [nome, pico])
		var dados: PackedByteArray = fluxo.data
		var primeira := absi(dados.decode_s16(0))
		var ultima := absi(dados.decode_s16(dados.size() - 2))
		if primeira > 700:
			cortados.append("%s começa em %d" % [nome, primeira])
		if ultima > 700:
			cortados.append("%s termina em %d" % [nome, ultima])
	_ok(vazios.is_empty(), "todo evento tem onda, e estes não têm: %s" % [", ".join(vazios)])
	_ok(formatos.is_empty(), "todo evento é 16 bits em 22.050 Hz, e estes não são: %s" % [", ".join(formatos)])
	_ok(canais.is_empty(), "todo evento é mono, e estes não são: %s" % [", ".join(canais)])
	_ok(cortados.is_empty(), "todo evento tem o tamanho da receita e começa e termina em zero: %s" % [", ".join(cortados)])
	_ok(estourados.is_empty(), "nenhum evento estoura o teto de 1,0: %s" % [", ".join(estourados)])
	_ok(baixos.is_empty(), "todo evento é audível (pico de 0,10 para cima): %s" % [", ".join(baixos)])


func _conferir_receitas() -> void:
	var a: PackedByteArray = SOM.gerar("turno").data
	var b: PackedByteArray = SOM.gerar("turno").data
	_ok(a == b, "o mesmo evento dá byte a byte a mesma onda")
	var iguais: Array[String] = []
	var nomes := SOM.nomes()
	for i in nomes.size():
		for j in range(i + 1, nomes.size()):
			if SOM.gerar(nomes[i]).data == SOM.gerar(nomes[j]).data:
				iguais.append("%s = %s" % [nomes[i], nomes[j]])
	_ok(iguais.is_empty(), "dois eventos não soam igual: %s" % [", ".join(iguais)])
	var vazio: AudioStreamWAV = SOM.gerar("nao_existe")
	_ok(vazio.data.is_empty(), "evento inventado devolve onda vazia em vez de estourar")
	_ok(SOM.pico("nao_existe") == 0.0, "evento inventado não tem pico")
	# A pausa de 30 ms do aviso tem que aparecer no PCM, senão a receita não é obedecida.
	var aviso: PackedByteArray = SOM.gerar("aviso").data
	var corrida := 0
	var maior_corrida := 0
	var i := 0
	while i + 1 < aviso.size():
		if aviso.decode_s16(i) == 0:
			corrida += 1
			maior_corrida = maxi(maior_corrida, corrida)
		else:
			corrida = 0
		i += 2
	_ok(maior_corrida >= 600, "a pausa da receita do aviso aparece na onda (%d amostras)" % maior_corrida)
	# O envelope tem ataque no começo e queda depois: o pico fica no primeiro terço.
	var mover: PackedByteArray = SOM.gerar("mover").data
	var indice_do_pico := 0
	var maior := 0
	var k := 0
	while k + 1 < mover.size():
		var valor := absi(mover.decode_s16(k))
		if valor > maior:
			maior = valor
			indice_do_pico = k / 2
		k += 2
	var amostras := mover.size() / 2
	_ok(float(indice_do_pico) < float(amostras) * 0.40,
		"o pico do mover está no ataque (%d de %d amostras)" % [indice_do_pico, amostras])
	var duracoes: Array[String] = []
	for nome in nomes:
		var d: float = SOM.duracao(nome)
		if d < 0.04 or d > 0.45:
			duracoes.append("%s (%.3f s)" % [nome, d])
	_ok(duracoes.is_empty(), "todo evento dura entre 40 e 450 ms: %s" % [", ".join(duracoes)])


func _conferir_no() -> void:
	som = Som.new()
	_ok(som.quantas_vozes() == 4, "o nó monta quatro vozes")
	var todas_no_canal := true
	for filho in som.get_children():
		if not (filho is AudioStreamPlayer) or String(filho.bus) != "Master":
			todas_no_canal = false
	_ok(todas_no_canal, "toda voz é AudioStreamPlayer no canal Master")
	_ok(not som.esta_mudo(), "o nó nasce com som")
	_ok(som.toques() == 0, "o nó nasce sem toque")
	# O `tools` roda antes de a árvore começar a iterar, então este nó não está na cena: o
	# contrato aqui é o guarda, que devolve falso em vez de deixar o motor reclamar. Quem prova
	# o caminho de verdade é o `--autotest`, com o nó na cena e o clique do jogador.
	_ok(not som.tocar("clique"), "fora da árvore o nó não tenta tocar")
	_ok(som.toques() == 0, "fora da árvore nenhum toque é contado")
	som.preaquecer()
	var sem_cache: Array[String] = []
	for nome in SOM.nomes():
		if not som.tem_cache(nome):
			sem_cache.append(nome)
	_ok(sem_cache.is_empty(), "o preaquecimento guarda todos os eventos: faltou %s" % [", ".join(sem_cache)])
	_ok(not som.tocar("nao_existe"), "evento inventado não sai nem com o nó pronto")
	som.queue_free()


func _conferir_mudo() -> void:
	var indice := AudioServer.get_bus_index("Master")
	_ok(indice >= 0, "o canal Master existe na mixagem")
	som.definir_mudo(true)
	_ok(som.esta_mudo(), "o nó fica mudo")
	_ok(AudioServer.is_bus_mute(indice), "o canal Master é silenciado na mixagem")
	_ok(not som.tocar("clique"), "com o mudo ligado não sai som")
	_ok(som.toques() == 0, "com o mudo ligado nada é contado")
	som.definir_mudo(false)
	_ok(not som.esta_mudo(), "o nó volta a soar")
	_ok(not AudioServer.is_bus_mute(indice), "o canal Master volta a soar na mixagem")
	som.queue_free()


# A decisão 002 manda o som nascer em código: se aparecer arquivo de áudio em `res://`, a prova
# falha e a decisão foi quebrada em silêncio.
func _conferir_sem_arquivo() -> void:
	var achados: Array[String] = []
	_varrer(achados, "res://")
	_ok(achados.is_empty(), "o repositório não tem arquivo de áudio: %s" % [", ".join(achados)])


func _varrer(achados: Array[String], caminho: String) -> void:
	var pasta := DirAccess.open(caminho)
	if pasta == null:
		return
	pasta.list_dir_begin()
	var nome := pasta.get_next()
	while nome != "":
		if nome.begins_with("."):
			nome = pasta.get_next()
			continue
		var completo := caminho.path_join(nome)
		if pasta.current_is_dir():
			_varrer(achados, completo)
		else:
			for extensao in EXTENSOES_DE_AUDIO:
				if nome.to_lower().ends_with(extensao):
					achados.append(completo.trim_prefix("res://"))
					break
		nome = pasta.get_next()
	pasta.list_dir_end()
