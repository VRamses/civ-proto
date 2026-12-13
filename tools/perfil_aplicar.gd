extends SceneTree
# Perfil do que a IA manda o motor fazer: mede a montagem da visão, o plano e cada `executar`,
# com o nome do tipo do comando. É a conta que aponta o pedaço caro do turno do rival.
#
# Rodar: godot --headless --path . --script res://tools/perfil_aplicar.gd --quit-after 900
# Argumentos opcionais, depois de `--`: --semente N, --tamanho LxA, --turnos N.

const JOGO := preload("res://scripts/sim/jogo.gd")
const IA_RIVAL := preload("res://scripts/sim/ia_rival.gd")
const OPONENTES := ["roma", "maias", "estados_unidos", "portugal", "india"]
const SEMENTE_PADRAO := 20261211
const LARGURA_PADRAO := 44
const ALTURA_PADRAO := 30
const TURNOS_PADRAO := 120
const TURNOS_MEDIDOS := 10


func _initialize() -> void:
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

	var jogo = JOGO.new()
	if not jogo.iniciar(semente, largura, altura, {"oponentes": OPONENTES}):
		print("FALHA: nao consegui iniciar a simulacao")
		quit(1)
		return
	for i in range(turnos):
		jogo.avancar_turno()
	print("== perfil de aplicar ==")
	print("turno %d | cidades %d | unidades %d" % [int(jogo.turno), jogo.cidades.size(), jogo.unidades.size()])

	var ms_visao := 0.0
	var ms_plano := 0.0
	var ms_abre := 0.0
	var ms_fecha := 0.0
	var ms_por_tipo := {}
	var vezes_por_tipo := {}
	var ms_recusa := 0.0
	for rodada in range(TURNOS_MEDIDOS):
		var antes := Time.get_ticks_usec()
		var abertura: Dictionary = jogo.abrir_turno()
		ms_abre += float(Time.get_ticks_usec() - antes) / 1000.0
		for dono in range(1, jogo.numero_de_donos()):
			antes = Time.get_ticks_usec()
			var visao: Dictionary = jogo.visao_rival(int(dono))
			ms_visao += float(Time.get_ticks_usec() - antes) / 1000.0
			antes = Time.get_ticks_usec()
			var plano: Array = IA_RIVAL.planejar(visao)
			ms_plano += float(Time.get_ticks_usec() - antes) / 1000.0
			for cmd in plano:
				if typeof(cmd) != TYPE_DICTIONARY:
					continue
				var pedido: Dictionary = cmd.duplicate()
				pedido["jogador"] = int(dono)
				var tipo := String(pedido.get("tipo", ""))
				antes = Time.get_ticks_usec()
				var res: Dictionary = jogo.executar(pedido)
				var gasto := float(Time.get_ticks_usec() - antes) / 1000.0
				if bool(res.get("ok", false)):
					ms_por_tipo[tipo] = float(ms_por_tipo.get(tipo, 0.0)) + gasto
					vezes_por_tipo[tipo] = int(vezes_por_tipo.get(tipo, 0)) + 1
				else:
					ms_recusa += gasto
			jogo._adotar_escolhas_da_ia(int(dono))
		antes = Time.get_ticks_usec()
		jogo.fechar_turno(abertura["avisos"], abertura["ataques"])
		ms_fecha += float(Time.get_ticks_usec() - antes) / 1000.0

	var rodadas := float(TURNOS_MEDIDOS)
	print("")
	print("por turno (media de %d):" % TURNOS_MEDIDOS)
	print("  abertura              %8.2f ms" % (ms_abre / rodadas))
	print("  visao dos 5 rivais    %8.2f ms" % (ms_visao / rodadas))
	print("  plano dos 5 rivais    %8.2f ms" % (ms_plano / rodadas))
	print("  fechamento            %8.2f ms" % (ms_fecha / rodadas))
	print("  ordem recusada        %8.2f ms" % (ms_recusa / rodadas))
	var total_ordens := 0.0
	var chaves: Array = ms_por_tipo.keys()
	chaves.sort()
	print("")
	print("executar por tipo:")
	for chave in chaves:
		var gasto := float(ms_por_tipo[chave])
		var vezes := int(vezes_por_tipo[chave])
		total_ordens += gasto
		print("  %-14s %8.2f ms por turno | %6.1f ordens por turno | %6.3f ms por ordem" % [
			String(chave), gasto / rodadas, float(vezes) / rodadas, gasto / float(maxi(1, vezes))])
	print("  %-14s %8.2f ms por turno" % ["TOTAL", total_ordens / rodadas])
	quit(0)


func _argumentos() -> PackedStringArray:
	var todos := PackedStringArray()
	todos.append_array(OS.get_cmdline_user_args())
	todos.append_array(OS.get_cmdline_args())
	return todos


func _texto(nome: String, padrao: String) -> String:
	var args := _argumentos()
	for i in range(args.size() - 1):
		if String(args[i]) == nome:
			return String(args[i + 1])
	return padrao


func _inteiro(nome: String, padrao: int) -> int:
	var bruto := _texto(nome, "")
	if bruto.is_empty():
		return padrao
	return int(bruto)
