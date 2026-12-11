extends SceneTree
# Prova do autosave sob morte brusca, a que faltava na nota 62.
#
# Modo jogar: monta a cena real (main.tscn), comeca uma partida de 30x22 com dois rivais e vira
# turno a turno. Depois de cada virada escreve no arquivo de log o turno, o tamanho do autosave em
# disco e a assinatura de estado da simulacao viva. Quem mata o processo e o script de fora, com
# taskkill /F, sem aviso nenhum ao jogo: e isso que a prova quer reproduzir.
#
# Modo reabrir: outro processo, sem nada em memoria, monta a partida, escolhe o arquivo pelo mesmo
# caminho que o botao Continuar usa (_caminho_mais_novo), confere o envelope, carrega o retrato
# num Jogo novo e imprime turno e assinatura, do arquivo e da cena. Se a assinatura for a mesma do
# ultimo turno gravado antes da morte, o arquivo sobreviveu inteiro e a partida volta no turno
# certo. O autosave da partida do dono e sobrescrito: guarde o arquivo antes de rodar.
#
# Rodar, na raiz do projeto:
#   1) Godot --path . --script res://tools/prova_autosave.gd --quit-after 9000 -- --modo=jogar
#   2) esperar o log em user://prova_autosave.txt passar do turno 20 e matar:
#      taskkill /F /PID <pid>
#   3) Godot --path . --script res://tools/prova_autosave.gd --quit-after 900 -- --modo=reabrir
#
# Desde 11/12/2026 os parametros da partida sao opcionais e vem depois de `--`, para a prova rodar
# tambem no mapa de producao do portao 2 (44x30, semente 20261211, seis donos): --semente=N,
# --tamanho=LxA, --oponentes=roma,maias,... e --turnos=N. Sem nenhum deles, a partida e a da nota 62.

const SALVAR := preload("res://scripts/sim/salvar.gd")
const JOGO := preload("res://scripts/sim/jogo.gd")

const LOG := "user://prova_autosave.txt"
const SEMENTE_PADRAO := 20261212
const LARGURA_PADRAO := 30
const ALTURA_PADRAO := 22
const OPONENTES_PADRAO := ["egito", "maias"]
const TURNOS_PADRAO := 80
const PAUSA := 0.4


func _initialize() -> void:
	# A cena precisa do primeiro quadro para ter viewport, camera e HUD de verdade.
	_rodar.call_deferred()


func _argumento(nome: String, padrao: String) -> String:
	for bruto in OS.get_cmdline_user_args():
		var texto := String(bruto)
		if texto.begins_with(nome + "="):
			return texto.substr(nome.length() + 1)
	return padrao


func _inteiro(nome: String, padrao: int) -> int:
	var texto := _argumento(nome, "")
	return int(texto) if texto != "" else padrao


func _lista(nome: String, padrao: Array) -> Array:
	var texto := _argumento(nome, "")
	if texto == "":
		return padrao
	var saida := []
	for parte in texto.split(","):
		var nome_da_civ := String(parte).strip_edges()
		if nome_da_civ != "":
			saida.append(nome_da_civ)
	return saida if saida.size() > 0 else padrao


# Configuracao da partida desta execucao: le os argumentos uma vez e devolve o que _jogar usa.
func _config() -> Dictionary:
	var largura := LARGURA_PADRAO
	var altura := ALTURA_PADRAO
	var tamanho := _argumento("--tamanho", "")
	if tamanho.contains("x"):
		var partes := tamanho.split("x")
		if partes.size() == 2:
			largura = int(partes[0])
			altura = int(partes[1])
	return {
		"semente": _inteiro("--semente", SEMENTE_PADRAO),
		"largura": largura,
		"altura": altura,
		"oponentes": _lista("--oponentes", OPONENTES_PADRAO),
		"turnos": _inteiro("--turnos", TURNOS_PADRAO),
	}


func _hash(jogo) -> String:
	return String(String(jogo.assinatura()).sha256_text()).substr(0, 16)


func _tamanho(caminho: String) -> int:
	if not FileAccess.file_exists(caminho):
		return 0
	var arquivo := FileAccess.open(caminho, FileAccess.READ)
	if arquivo == null:
		return 0
	var bytes := int(arquivo.get_length())
	arquivo.close()
	return bytes


func _rodar() -> void:
	var modo := _argumento("--modo", "jogar")
	await process_frame
	var cena = load("res://main.tscn").instantiate()
	get_root().add_child(cena)
	await process_frame
	await process_frame
	if modo == "reabrir":
		await _conferir(cena)
	else:
		await _jogar(cena)


func _jogar(cena) -> void:
	var conf := _config()
	var log := FileAccess.open(LOG, FileAccess.WRITE)
	if log == null:
		print("prova: nao consegui escrever o log em %s" % LOG)
		quit(1)
		return
	log.store_line("diretorio %s" % OS.get_user_data_dir())
	log.store_line("automatico %s" % String(cena.get("caminho_automatico")))
	log.store_line("partida semente=%d mapa=%dx%d donos=%d turnos=%d" % [
		int(conf["semente"]), int(conf["largura"]), int(conf["altura"]),
		int(conf["oponentes"].size()) + 1, int(conf["turnos"])])
	log.flush()
	print("prova: diretorio %s" % OS.get_user_data_dir())
	print("prova: automatico %s" % String(cena.get("caminho_automatico")))
	print("prova: partida semente=%d mapa=%dx%d donos=%d turnos=%d" % [
		int(conf["semente"]), int(conf["largura"]), int(conf["altura"]),
		int(conf["oponentes"].size()) + 1, int(conf["turnos"])])
	# A cena nasce no titulo: a grade, o HUD e as pecas so existem depois de a partida ser montada,
	# que e o que a transicao do botao Comecar faz antes de a tela de partida nova aparecer.
	if cena.get("tela_de_titulo") != null:
		cena._fechar_tela_de_titulo()
	cena.set("_no_titulo", false)
	cena.set("_deriva_ativa", false)
	cena._montar_partida(true)
	await process_frame
	await process_frame
	await cena._comecar_partida_nova(int(conf["semente"]), int(conf["largura"]), int(conf["altura"]),
		"roma", "", conf["oponentes"], {})
	await process_frame
	if cena.get("jogo") == null:
		log.store_line("FALHA: a partida nao montou")
		log.flush()
		print("prova: a partida nao montou")
		quit(1)
		return
	log.store_line("inicio turno=%d assinatura=%s" % [int(cena.jogo.turno), _hash(cena.jogo)])
	log.flush()
	for i in range(int(conf["turnos"])):
		if bool(cena.get("partida_encerrada")):
			log.store_line("fim partida encerrada no turno %d" % int(cena.jogo.turno))
			log.flush()
			break
		var antes := int(cena.jogo.turno)
		cena._next_turn()
		await process_frame
		log.store_line("salvo turno=%d antes=%d assinatura=%s bytes=%d" % [
			int(cena.jogo.turno), antes, _hash(cena.jogo), _tamanho(String(cena.get("caminho_automatico")))])
		log.flush()
		await create_timer(PAUSA).timeout
	print("prova: rodou %d turnos e nao foi morto" % int(conf["turnos"]))
	quit(2)


func _conferir(cena) -> void:
	# O botao Continuar monta a partida e depois carrega o arquivo mais novo: o mesmo caminho aqui,
	# para a prova nao testar um atalho que o jogador nao tem.
	if cena.get("tela_de_titulo") != null:
		cena._fechar_tela_de_titulo()
	cena.set("_no_titulo", false)
	cena.set("_deriva_ativa", false)
	cena._montar_partida(true)
	await process_frame
	await process_frame
	var alvo := String(cena._caminho_mais_novo())
	print("prova: mais novo %s" % alvo)
	var res: Dictionary = SALVAR.ler(alvo)
	if not bool(res.get("ok", false)):
		print("prova: o arquivo nao abriu: %s" % String(res.get("motivo", "")))
		quit(1)
		return
	var estado: Dictionary = res.get("estado", {})
	var conferido: Dictionary = SALVAR.conferir(estado, int(res.get("versao_origem", SALVAR.versao())))
	if not bool(conferido.get("ok", false)):
		print("prova: o arquivo nao passou na conferencia: %s" % String(conferido.get("motivo", "")))
		quit(1)
		return
	var jogo = JOGO.new()
	if not jogo.carregar_retrato(estado):
		print("prova: a partida nao voltou do retrato")
		quit(1)
		return
	print("prova: arquivo turno=%d assinatura=%s versao=%d bytes=%d" % [
		int(jogo.turno), _hash(jogo), int(res.get("versao_origem", 0)), _tamanho(alvo)])
	await cena._carregar_da_lista(alvo)
	await process_frame
	if cena.get("jogo") == null:
		print("prova: a cena ficou sem partida depois de carregar")
		quit(1)
		return
	print("prova: cena turno=%d assinatura=%s" % [int(cena.jogo.turno), _hash(cena.jogo)])
	quit(0)
