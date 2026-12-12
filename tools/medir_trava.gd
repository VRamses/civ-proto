extends SceneTree

# Mede quanto a janela trava no clique de virar o turno, na janela de verdade: monta a partida
# grande (44x30, seis povos), deixa a cena parada e chama o mesmo `_next_turn` que o botao e a
# tecla N chamam, medindo duas coisas por turno:
#
# - bloco: o tempo de relogio de dentro da chamada, que e a simulacao mais a sincronizacao das
#   pecas mais o autosave. E o tempo que o motor nao desenha nada.
# - quadro: o intervalo entre o sinal de quadro anterior e o seguinte. E o que o dono ve: o bloco
#   mais o desenho do quadro que veio depois dele.
#
# A linha de base vem antes: quarenta quadros parados, sem virar turno, na mesma carga da maquina.
# Sem essa base um p95 de 30 ms pareceria travamento so porque a maquina estava ocupada.
#
# Roda com janela, porque --headless nao desenha e o congelamento e do desenho:
#   Godot_v4.7.2-stable_win64_console.exe --path . --windowed --script res://tools/medir_trava.gd
#
# Argumentos opcionais, depois de `--`: --turnos N (padrao 60), --semente N, --tamanho LxA.
# Sai com codigo 1 se o p95 do quadro do turno passar de 100 ms ou o pior quadro passar de 200 ms.

const SEMENTE_PADRAO := 20261211
const LARGURA_PADRAO := 44
const ALTURA_PADRAO := 30
const TURNOS_PADRAO := 60
const QUADROS_OCIOSOS := 40
const OPONENTES := ["roma", "maias", "estados_unidos", "portugal", "india"]
const LIMITE_P95 := 100.0
const LIMITE_MAXIMO := 200.0

var cena: Node
var falhas := 0


func _initialize() -> void:
	# A cena precisa de um quadro antes de existir viewport de verdade.
	_rodar.call_deferred()


func _rodar() -> void:
	await process_frame
	var packed: PackedScene = load("res://main.tscn")
	if packed == null:
		print("trava: nao carreguei a cena principal")
		quit(1)
		return
	cena = packed.instantiate()
	get_root().add_child(cena)
	await process_frame
	# O jogo normal abre na tela de titulo, sem partida montada: aqui a partida e montada pelo
	# mesmo caminho da transicao do titulo. Antes esta linha pedia a flag de captura por nome, mas
	# ela e local do _ready e nao membro, entao o pedido sumia calado e a cena ficava no titulo.
	if cena.get("jogo") == null:
		cena.call("_montar_partida", false)
		await process_frame
	if cena.get("jogo") == null:
		print("trava: a cena nao abriu partida nenhuma")
		quit(1)
		return

	var semente := _inteiro("--semente", SEMENTE_PADRAO)
	var largura := LARGURA_PADRAO
	var altura := ALTURA_PADRAO
	var tamanho := _texto("--tamanho", "")
	if tamanho.contains("x"):
		var partes := tamanho.split("x")
		if partes.size() == 2:
			largura = int(partes[0])
			altura = int(partes[1])
	var turnos := _inteiro("--turnos", TURNOS_PADRAO)

	# A partida que a cena montou sozinha e 34x24 sem oponentes escolhidos: a medida que interessa
	# e a do mapa maior com seis povos, entao a partida e trocada aqui pelo mesmo caminho da tela
	# de partida nova. Texto vazio quer dizer "sorteia pela semente", igual ao caminho de quem
	# nunca abriu a tela.
	await cena.call("_comecar_partida_nova", semente, largura, altura, "", "", OPONENTES)
	if not await _esperar_cena_parada(900):
		print("trava: a cena nunca ficou parada depois de trocar a partida")
		quit(1)
		return

	var jogo = cena.get("jogo")
	# O caminho padrao da medida e o de um passo so, para o bloco continuar comparavel com a serie
	# de 11 e 12/12/2026. Com --fatiado a cena faz o turno em pedacos, um dono por quadro, que e o
	# caminho do jogo de verdade: ali o que vale e o pior quadro do meio, e nao o tempo de dentro
	# da chamada, porque a chamada volta no primeiro await.
	var fatiado := _tem_flag("--fatiado")
	cena.set("fatiar_turno", fatiado)
	if fatiado:
		print("trava: turno fatiado, um dono por quadro")
	# A partida foi montada pelo atalho da captura, que desliga a nevoa para a imagem sair igual. O
	# jogo do dono tem nevoa: com --com-nevoa ela volta antes da medida, porque a nevoa muda o
	# custo do turno (ela e uma das caudas do _sincronizar_pecas).
	if _tem_flag("--com-nevoa"):
		cena.set("sem_nevoa", false)
		cena.call("_atualizar_nevoa", true)
		cena.call("_atualizar_cenario")
		print("trava: nevoa ligada, como na partida do dono")
	print("trava: janela %s, vsync %s, donos %s, semente %s" % [
		str(DisplayServer.window_get_size()), str(DisplayServer.window_get_vsync_mode()),
		str(jogo.call("numero_de_donos")), str(semente)])
	print("trava: turno inicial %s, limite p95 %.0f ms e pior quadro %.0f ms" % [
		str(jogo.get("turno")), LIMITE_P95, LIMITE_MAXIMO])
	# O turno do comeco e barato e o do meio da partida nao e: com --pular a medida comeca depois
	# de N turnos, que e o unico jeito de ver o custo do turno 60 sem esperar a partida chegar la.
	var pular := _inteiro("--pular", 0)
	if pular > 0:
		print("trava: pulando %d turnos antes de medir" % pular)
		for i in range(pular):
			if bool(cena.get("partida_encerrada")):
				break
			if not await _esperar_cena_parada(300):
				break
			cena.call("_next_turn")
			await process_frame
		print("trava: medida comeca no turno %s" % str(jogo.get("turno")))
	if _tem_flag("--fases"):
		await _medir_fases(turnos)
		return

	# Base ociosa: quarenta quadros sem virar turno, na mesma carga.
	var ociosos: Array = []
	for i in range(QUADROS_OCIOSOS):
		var antes := Time.get_ticks_usec()
		await process_frame
		ociosos.append(float(Time.get_ticks_usec() - antes) / 1000.0)
	var base := _resumo(ociosos)
	print("trava: ocioso %d quadros p50 %.2f p95 %.2f pior %.2f ms" % [
		QUADROS_OCIOSOS, base["p50"], base["p95"], base["pior"]])

	var blocos: Array = []
	var quadros: Array = []
	var acima_33 := 0
	var acima_50 := 0
	var acima_100 := 0
	for i in range(turnos):
		if bool(cena.get("partida_encerrada")):
			print("trava: a partida acabou no turno %d, medindo menos turnos" % i)
			break
		if not await _esperar_cena_parada(300):
			print("trava: a cena ficou ocupada no meio da medida, parando no turno %d" % i)
			break
		var comeco := Time.get_ticks_usec()
		# Duas portas: o `_next_turn` roda o turno num passo so e volta com tudo pronto; a porta do
		# jogador fatia o turno entre donos e volta no primeiro quadro. Medir a errada daria numero
		# bonito e falso, entao a porta segue o modo pedido.
		if fatiado:
			cena.call("_virar_turno_do_jogador")
		else:
			cena.call("_next_turn")
		var bloco := 0.0
		var quadro := 0.0
		if fatiado:
			# O turno fatiado volta no primeiro await, com `busy` ligado: o bloco e o tempo todo
			# do turno e o quadro e o pior intervalo de quadro do meio, que e o que o dono ve
			# travado. Medir so o primeiro pedaco daria um numero bonito e falso.
			var anterior := comeco
			var guarda := 0
			while bool(cena.get("busy")) and guarda < 900:
				guarda += 1
				await process_frame
				var agora := Time.get_ticks_usec()
				quadro = maxf(quadro, float(agora - anterior) / 1000.0)
				anterior = agora
			bloco = float(Time.get_ticks_usec() - comeco) / 1000.0
			await process_frame
		else:
			bloco = float(Time.get_ticks_usec() - comeco) / 1000.0
			await process_frame
			quadro = float(Time.get_ticks_usec() - comeco) / 1000.0
		blocos.append(bloco)
		quadros.append(quadro)
		if quadro > 33.0:
			acima_33 += 1
		if quadro > 50.0:
			acima_50 += 1
		if quadro > 100.0:
			acima_100 += 1
		print("trava: turno %2d bloco %7.2f ms quadro %7.2f ms" % [i + 1, bloco, quadro])

	if quadros.is_empty():
		print("trava: nenhum turno medido")
		quit(1)
		return
	var do_bloco := _resumo(blocos)
	var do_quadro := _resumo(quadros)
	print("trava: turnos %d | bloco p50 %.2f p95 %.2f pior %.2f ms | quadro p50 %.2f p95 %.2f pior %.2f ms" % [
		quadros.size(), do_bloco["p50"], do_bloco["p95"], do_bloco["pior"],
		do_quadro["p50"], do_quadro["p95"], do_quadro["pior"]])
	print("trava: quadros acima de 33 ms %d, de 50 ms %d, de 100 ms %d, de %d turnos" % [
		acima_33, acima_50, acima_100, quadros.size()])
	# A base ociosa serve para ler o numero do quadro: o p95 do turno tem de ser comparado com ele,
	# nao com zero, porque a maquina ja gasta um tempo por quadro so para desenhar a cena.
	print("trava: o quadro do turno custa %.1f vezes o quadro ocioso no p50 e %.1f no p95" % [
		float(do_quadro["p50"]) / maxf(float(base["p50"]), 0.001),
		float(do_quadro["p95"]) / maxf(float(base["p95"]), 0.001)])

	if float(do_quadro["p95"]) > LIMITE_P95:
		print("trava: p95 do quadro %.2f ms passou de %.0f ms" % [do_quadro["p95"], LIMITE_P95])
		falhas += 1
	if float(do_quadro["pior"]) > LIMITE_MAXIMO:
		print("trava: pior quadro %.2f ms passou de %.0f ms" % [do_quadro["pior"], LIMITE_MAXIMO])
		falhas += 1
	if falhas == 0:
		print("RESULTADO: ok")
	else:
		print("RESULTADO: falha")
	quit(0 if falhas == 0 else 1)


# A conta que o total esconde: refaz o turno passo por passo, na mesma ordem do `_next_turn`, e
# cronometra cada passo. Serve para saber quanto do travamento e simulacao e quanto e cena (pecas,
# avisos, autosave), que e onde da para cortar sem tocar em regra de jogo.
func _medir_fases(turnos: int) -> void:
	var jogo = cena.get("jogo")
	var nomes := ["sim", "tocar", "avisos", "pecas", "nevoa", "cenario", "marcador", "hud", "placas",
			"fim", "pesquisa", "autosave"]
	var acumulado := {}
	for nome in nomes:
		acumulado[nome] = []
	for i in range(turnos):
		if bool(cena.get("partida_encerrada")):
			break
		if not await _esperar_cena_parada(300):
			break
		acumulado["sim"].append(_cronometrar(func() -> void: jogo.executar({"tipo": "turno"})))
		acumulado["tocar"].append(_cronometrar(func() -> void: cena.call("_tocar", "turno")))
		acumulado["avisos"].append(_cronometrar(func() -> void: cena.call("_publicar_avisos")))
		acumulado["pecas"].append(_cronometrar(func() -> void: cena.call("_sincronizar_pecas")))
		# As quatro caudas do _sincronizar_pecas sao cronometradas de novo, uma a uma: e a unica
		# forma de saber qual delas carrega o travamento sem editar o main.gd.
		acumulado["nevoa"].append(_cronometrar(func() -> void: cena.call("_atualizar_nevoa")))
		acumulado["cenario"].append(_cronometrar(func() -> void: cena.call("_atualizar_cenario")))
		acumulado["marcador"].append(_cronometrar(func() -> void: cena.call("_atualizar_marcador")))
		acumulado["hud"].append(_cronometrar(func() -> void: cena.call("_update_hud")))
		acumulado["placas"].append(_cronometrar(func() -> void: cena.call("_atualizar_dados_das_placas")))
		acumulado["fim"].append(_cronometrar(func() -> void: cena.call("_verificar_fim")))
		acumulado["pesquisa"].append(_cronometrar(func() -> void: cena.call("_talvez_abrir_pesquisa")))
		acumulado["autosave"].append(_cronometrar(func() -> void: cena.call("_salvar_automatico")))
		await process_frame
	var total := 0.0
	for nome in nomes:
		var r := _resumo(acumulado[nome])
		total += float(r["p50"])
		print("trava: fase %-9s p50 %7.2f p95 %7.2f pior %7.2f ms" % [
			nome, r["p50"], r["p95"], r["pior"]])
	print("trava: soma do p50 das fases %.2f ms em %d turnos" % [total, acumulado["sim"].size()])
	quit(0)


func _cronometrar(passo: Callable) -> float:
	var comeco := Time.get_ticks_usec()
	passo.call()
	return float(Time.get_ticks_usec() - comeco) / 1000.0


func _tem_flag(nome: String) -> bool:
	return _argumentos().has(nome)


# Os argumentos da ferramenta vem depois de `--`, que o motor separa em get_cmdline_user_args:
# ler so get_cmdline_args fazia o --fases e o --turnos serem ignorados em silencio.
func _argumentos() -> PackedStringArray:
	var todos := PackedStringArray()
	todos.append_array(OS.get_cmdline_args())
	todos.append_array(OS.get_cmdline_user_args())
	return todos


# A cena fica ocupada durante a animacao de turno e durante a cortina de carregamento: virar o
# turno nesse instante nao faz nada e a medida sairia de graca. Espera o `busy` cair.
func _esperar_cena_parada(quadros: int) -> bool:
	for i in range(quadros):
		if not bool(cena.get("busy")):
			return true
		await process_frame
	return false


func _resumo(valores: Array) -> Dictionary:
	var ordenados: Array = valores.duplicate()
	ordenados.sort()
	var n := ordenados.size()
	var p50: float = ordenados[int(floor(float(n - 1) * 0.5))]
	var p95: float = ordenados[int(floor(float(n - 1) * 0.95))]
	var pior: float = ordenados[n - 1]
	return {"p50": p50, "p95": p95, "pior": pior}


func _inteiro(nome: String, padrao: int) -> int:
	var texto := _texto(nome, "")
	if texto == "":
		return padrao
	return int(texto)


func _texto(nome: String, padrao: String) -> String:
	var argumentos := _argumentos()
	for i in range(argumentos.size()):
		if argumentos[i] == nome and i + 1 < argumentos.size():
			return argumentos[i + 1]
	return padrao
