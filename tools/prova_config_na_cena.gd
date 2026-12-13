extends SceneTree

# Prova que os ajustes de tela e de som saem da tela e chegam ao jogo de verdade, e que ficam
# gravados: chama a mesma porta que a tela de opções chama (_ao_mudar_configuracao), e mede o que
# o jogador veria, ou seja, o tamanho da janela, o fator de escala do viewport e o volume do
# barramento Master. Depois relê o arquivo num Config novo, para provar que o ajuste não vale só
# até fechar.
#
# Roda com janela: em --headless o servidor de vídeo é o de mentira e o tamanho de janela não
# existe. Uso:
#   Godot_v4.7.2-stable_win64_console.exe --path . --windowed --script res://tools/prova_config_na_cena.gd
#
# O arquivo do jogador (user://config.cfg) é salvo antes e devolvido no fim, byte por byte: uma
# prova não pode deixar a resolução do dono trocada.

const ConfigScript := preload("res://scripts/ui/config.gd")

var provas := 0
var falhas := 0
var cena_principal: Node
var _original: PackedByteArray
var _tinha_arquivo := false


func _initialize() -> void:
	_rodar.call_deferred()


func _rodar() -> void:
	await process_frame
	var packed: PackedScene = load("res://main.tscn")
	if packed == null:
		print("config na cena: nao carreguei a cena principal")
		quit(1)
		return
	_guardar_original()
	cena_principal = packed.instantiate()
	get_root().add_child(cena_principal)
	await process_frame
	await process_frame

	var config: ConfigScript = cena_principal.get("config")
	_ok(config != null, "a cena principal montou o config")
	if config == null:
		_fechar()
		return

	# 1. A tela de opções existe e tem os três grupos, resolucao, escala e volume entre os ajustes.
	_ok(ConfigScript.GRUPOS.size() == 3, "a tela tem tres grupos, achou %d" % ConfigScript.GRUPOS.size())
	var chaves: Array = config.chaves()
	_ok(chaves.has("tela_resolucao"), "existe o ajuste de resolucao")
	_ok(chaves.has("graficos_escala"), "existe o ajuste de escala da interface")
	_ok(chaves.has("som_volume"), "existe o ajuste de volume")
	_ok(chaves.has("tela_modo"), "existe o ajuste de modo de tela")

	# 2. Resolucao: a porta da tela aplica e a janela fica do tamanho pedido. O dono joga em tela
	# cheia, e ali o tamanho e do sistema: a prova volta para janela antes de medir, que e a regra
	# que esta no _aplicar_tela.
	_mudar(config, "tela_modo", "janela")
	await process_frame
	_mudar(config, "tela_resolucao", "1280x720")
	await process_frame
	var tamanho := DisplayServer.window_get_size()
	_ok(tamanho == Vector2i(1280, 720),
		"a resolucao 1280x720 chega na janela, a janela esta %dx%d" % [tamanho.x, tamanho.y])
	_mudar(config, "tela_resolucao", "1600x900")
	await process_frame
	tamanho = DisplayServer.window_get_size()
	_ok(tamanho == Vector2i(1600, 900),
		"a resolucao 1600x900 chega na janela, a janela esta %dx%d" % [tamanho.x, tamanho.y])
	_mudar(config, "tela_modo", "cheia")
	await process_frame
	tamanho = DisplayServer.window_get_size()
	_ok(tamanho != Vector2i(1600, 900),
		"em tela cheia o tamanho e do sistema, a janela esta %dx%d" % [tamanho.x, tamanho.y])
	_mudar(config, "tela_modo", "janela")
	await process_frame

	# 3. Escala da interface: fator do viewport, que e o que aumenta o texto e os botoes.
	_mudar(config, "graficos_escala", "125")
	await process_frame
	var fator := get_root().content_scale_factor
	_ok(absf(fator - 1.25) < 0.001, "a escala 125 deixa o fator em 1,25, ficou %.3f" % fator)
	_mudar(config, "graficos_escala", "150")
	await process_frame
	fator = get_root().content_scale_factor
	_ok(absf(fator - 1.5) < 0.001, "a escala 150 deixa o fator em 1,50, ficou %.3f" % fator)

	# 4. Volume: o ajuste e linear de 0 a 100 e o barramento Master recebe o dB equivalente.
	_mudar(config, "som_volume", 30)
	await process_frame
	var master := AudioServer.get_bus_index("Master")
	var db := AudioServer.get_bus_volume_db(master)
	var esperado := linear_to_db(0.3)
	_ok(absf(db - esperado) < 0.05,
		"volume 30 vira %.2f dB no Master, esperado %.2f" % [db, esperado])
	_mudar(config, "som_volume", 0)
	await process_frame
	db = AudioServer.get_bus_volume_db(master)
	_ok(db < -60.0, "volume 0 cala o Master, ficou em %.1f dB" % db)
	_mudar(config, "som_volume", 80)
	await process_frame

	# 5. O silencio do jogo segue o ajuste de mudo, e a trilha junto.
	_ok(bool(cena_principal.call("som_ligado")), "com som_mudo desligado o jogo toca")
	_mudar(config, "som_mudo", true)
	await process_frame
	_ok(not bool(cena_principal.call("som_ligado")), "com som_mudo ligado o jogo cala")
	_mudar(config, "som_mudo", false)
	await process_frame
	_ok(bool(cena_principal.call("som_ligado")), "desligar o mudo devolve o som")

	# 6. Gravacao: o arquivo existe e um Config novo le exatamente o que foi escolhido.
	_ok(FileAccess.file_exists(ConfigScript.CAMINHO), "o ajuste foi gravado em user://config.cfg")
	var outro: ConfigScript = ConfigScript.new()
	var leu := outro.carregar()
	_ok(leu, "um Config novo le o arquivo gravado")
	_ok(String(outro.obter("tela_resolucao")) == "1600x900",
		"a resolucao gravada e 1600x900, leu %s" % String(outro.obter("tela_resolucao")))
	_ok(int(outro.obter_numero("graficos_escala")) == 150,
		"a escala gravada e 150, leu %d" % int(outro.obter_numero("graficos_escala")))
	_ok(int(outro.obter_numero("som_volume")) == 80,
		"o volume gravado e 80, leu %d" % int(outro.obter_numero("som_volume")))
	_ok(outro.obter_tamanho() == Vector2i(1600, 900),
		"o config novo devolve o tamanho gravado")

	# 7. Restaurar padroes volta tudo de uma vez e tambem grava.
	config.restaurar()
	cena_principal.call("_ao_mudar_configuracao", "", null)
	await process_frame
	_ok(int(config.obter_numero("graficos_escala")) == 100,
		"restaurar padroes devolve a escala 100, ficou %d" % int(config.obter_numero("graficos_escala")))
	var terceiro: ConfigScript = ConfigScript.new()
	terceiro.carregar()
	_ok(int(terceiro.obter_numero("graficos_escala")) == 100,
		"o arquivo tambem volta ao padrao, leu %d" % int(terceiro.obter_numero("graficos_escala")))

	_fechar()


func _mudar(config, chave: String, valor: Variant) -> void:
	# A tela de opcoes faz dois passos: guarda o valor e avisa o main. A prova passa pela mesma
	# porta, senao mediria o ajuste antigo e daria verde por engano.
	config.definir(chave, valor)
	cena_principal.call("_ao_mudar_configuracao", chave, valor)


func _guardar_original() -> void:
	var arquivo := FileAccess.open(ConfigScript.CAMINHO, FileAccess.READ)
	if arquivo == null:
		return
	_tinha_arquivo = true
	_original = arquivo.get_buffer(arquivo.get_length())
	arquivo = null


func _devolver_original() -> void:
	if not _tinha_arquivo:
		if FileAccess.file_exists(ConfigScript.CAMINHO):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(ConfigScript.CAMINHO))
		return
	var arquivo := FileAccess.open(ConfigScript.CAMINHO, FileAccess.WRITE)
	if arquivo == null:
		return
	arquivo.store_buffer(_original)
	arquivo = null


func _ok(condicao: bool, frase: String) -> void:
	provas += 1
	if condicao:
		print("ok    %s" % frase)
	else:
		falhas += 1
		print("FALHOU %s" % frase)


func _fechar() -> void:
	_devolver_original()
	print("provas: %d | falhas: %d" % [provas, falhas])
	if falhas == 0:
		print("CONFIG NA CENA OK")
	else:
		print("CONFIG NA CENA FALHOU")
	quit(0 if falhas == 0 else 1)
