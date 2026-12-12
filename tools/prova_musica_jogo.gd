extends SceneTree

# Prova que a trilha toca dentro do jogo de verdade, e nao so na suite: monta a cena principal na
# janela, deixa a partida rodar alguns quadros e confere que o no da musica existe, esta ligado,
# esta no barramento "musica", o tocador esta tocando e o gerador esta entregando compasso (o
# contador de compasso sobe). A suite prova a sintese; esta prova e a ligacao com a cena.
#
# Roda com janela, porque o driver de audio do --headless e o de mentira:
#   Godot_v4.7.2-stable_win64_console.exe --path . --windowed --script res://tools/prova_musica_jogo.gd
#
# Sai com codigo 1 quando alguma prova falha.

const QUADROS_ESPERA := 45

var provas := 0
var falhas := 0


func _initialize() -> void:
	# A cena precisa de um quadro antes de existir viewport de verdade.
	_rodar.call_deferred()


func _rodar() -> void:
	await process_frame
	var packed: PackedScene = load("res://main.tscn")
	if packed == null:
		print("musica no jogo: nao carreguei a cena principal")
		quit(1)
		return
	cena_principal = packed.instantiate()
	get_root().add_child(cena_principal)
	await process_frame
	await process_frame

	# A cena abre no titulo, sem jogo: a partida entra pelo mesmo `_montar_partida` que o titulo
	# chama depois da transicao. Aqui a chamada e direta, porque nao ha transicao para esperar.
	cena_principal.set("sem_nevoa_na_captura", true)
	cena_principal.call("_montar_partida", false)
	await process_frame
	await process_frame

	var musica: Node = cena_principal.get("_musica")
	_ok(musica != null, "a cena principal criou o no da musica")
	if musica == null:
		_fechar()
		return
	_ok(String(musica.name) == "Musica", "o no se chama Musica")
	_ok(bool(musica.call("esta_ligada")), "a trilha esta ligada com a partida montada")

	var player: AudioStreamPlayer = musica.get("_player")
	_ok(player != null, "o tocador existe")
	if player != null:
		_ok(player.playing, "o tocador esta tocando")
		_ok(player.bus == "musica", "o tocador esta no barramento musica")

	var indice := AudioServer.get_bus_index("musica")
	_ok(indice >= 0, "o barramento musica existe no AudioServer")
	if indice >= 0:
		var volume := AudioServer.get_bus_volume_db(indice)
		_ok(absf(volume - (-12.0)) < 0.01, "o barramento musica esta em -12 dB")

	# Deixa o gerador rodar: ele so entrega compasso quando o tocador pede quadro.
	var antes := int(musica.get("compasso_atual"))
	for _i in range(QUADROS_ESPERA):
		await process_frame
	var depois := int(musica.get("compasso_atual"))
	_ok(depois > antes, "o gerador entregou compasso durante a espera (%d -> %d)" % [antes, depois])
	_ok(player != null and player.playing, "o tocador continua tocando depois da espera")

	if player != null:
		_ok(player.get_stream_playback() != null, "o tocador tem playback de gerador")

	_fechar()


func _ok(condicao: bool, frase: String) -> void:
	provas += 1
	if condicao:
		print("ok    %s" % frase)
	else:
		falhas += 1
		print("FALHOU %s" % frase)


func _fechar() -> void:
	print("provas: %d | falhas: %d" % [provas, falhas])
	if falhas == 0:
		print("MUSICA NO JOGO OK")
	else:
		print("MUSICA NO JOGO FALHOU")
	quit(0 if falhas == 0 else 1)


var cena_principal: Node
