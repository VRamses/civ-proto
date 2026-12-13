extends SceneTree
# Perfil do plano do rival, fase por fase: mede `_casas_de_obra`, os dois mapas de distância e
# cada fase de `planejar` com as mesmas entradas, para achar a fase cara sem chutar.
#
# Rodar: godot --headless --path . --script res://tools/perfil_plano.gd --quit-after 900
# Argumentos opcionais, depois de `--`: --semente N, --tamanho LxA, --turnos N, --dono N.

const JOGO := preload("res://scripts/sim/jogo.gd")
const IA_RIVAL := preload("res://scripts/sim/ia_rival.gd")
const OPONENTES := ["roma", "maias", "estados_unidos", "portugal", "india"]
const SEMENTE_PADRAO := 20261211
const LARGURA_PADRAO := 44
const ALTURA_PADRAO := 30
const TURNOS_PADRAO := 120
const REPETICOES := 5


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
	var dono := _inteiro("--dono", 1)

	var jogo = JOGO.new()
	if not jogo.iniciar(semente, largura, altura, {"oponentes": OPONENTES}):
		print("FALHA: nao consegui iniciar a simulacao")
		quit(1)
		return
	for i in range(turnos):
		jogo.avancar_turno()
	print("== perfil do plano ==")
	print("turno %d | cidades %d | unidades %d | dono %d" % [
		int(jogo.turno), jogo.cidades.size(), jogo.unidades.size(), dono])

	var visao: Dictionary = jogo.visao_rival(dono)
	var cidades: Array = IA_RIVAL._do_dono(visao.get("cidades", []), dono)
	var unidades: Array = IA_RIVAL._do_dono(visao.get("unidades", []), dono)
	var cidades_inimigas: Array = IA_RIVAL._de_outros(visao.get("cidades", []), dono)
	var inimigos: Array = IA_RIVAL._de_outros(visao.get("unidades", []), dono)
	var todas: Array = []
	todas.append_array(cidades)
	todas.append_array(cidades_inimigas)

	var t_plano := 0.0
	var t_casas := 0.0
	var t_mapa_cidades := 0.0
	var t_mapa_inimigos := 0.0
	var t_producao := 0.0
	var t_ataques := 0.0
	var t_fundacoes := 0.0
	var t_caminhadas := 0.0
	var t_melhorias := 0.0
	var t_marchas := 0.0
	var t_pesquisa := 0.0
	for rodada in range(REPETICOES):
		var antes := Time.get_ticks_usec()
		IA_RIVAL.planejar(visao)
		t_plano += float(Time.get_ticks_usec() - antes) / 1000.0

		antes = Time.get_ticks_usec()
		var casas_de_obra: Dictionary = IA_RIVAL._casas_de_obra(visao)
		t_casas += float(Time.get_ticks_usec() - antes) / 1000.0

		antes = Time.get_ticks_usec()
		var mapa_cidades: Dictionary = IA_RIVAL._mapa_multi(visao, IA_RIVAL._tiles_de(todas))
		t_mapa_cidades += float(Time.get_ticks_usec() - antes) / 1000.0

		antes = Time.get_ticks_usec()
		var perto_de_inimigo: Dictionary = IA_RIVAL._mapa_multi(visao, IA_RIVAL._tiles_de(inimigos), maxi(IA_RIVAL.RAIO_AMEACA, IA_RIVAL.RAIO_GUARNICAO))
		t_mapa_inimigos += float(Time.get_ticks_usec() - antes) / 1000.0

		var usados := {}
		antes = Time.get_ticks_usec()
		IA_RIVAL._producao(visao, cidades, unidades, casas_de_obra, perto_de_inimigo)
		t_producao += float(Time.get_ticks_usec() - antes) / 1000.0

		antes = Time.get_ticks_usec()
		IA_RIVAL._ataques(visao, unidades, cidades_inimigas, inimigos, usados)
		t_ataques += float(Time.get_ticks_usec() - antes) / 1000.0

		antes = Time.get_ticks_usec()
		IA_RIVAL._fundacoes(visao, unidades, cidades, cidades_inimigas, usados, mapa_cidades)
		t_fundacoes += float(Time.get_ticks_usec() - antes) / 1000.0

		antes = Time.get_ticks_usec()
		IA_RIVAL._caminhadas(visao, unidades, cidades, cidades_inimigas, usados, mapa_cidades)
		t_caminhadas += float(Time.get_ticks_usec() - antes) / 1000.0

		antes = Time.get_ticks_usec()
		IA_RIVAL._melhorias(visao, unidades, usados)
		t_melhorias += float(Time.get_ticks_usec() - antes) / 1000.0

		antes = Time.get_ticks_usec()
		var passos := {}
		IA_RIVAL._marchas(visao, unidades, cidades, cidades_inimigas, inimigos, usados, passos, casas_de_obra, perto_de_inimigo)
		t_marchas += float(Time.get_ticks_usec() - antes) / 1000.0

		antes = Time.get_ticks_usec()
		IA_RIVAL._pesquisa(visao, dono)
		t_pesquisa += float(Time.get_ticks_usec() - antes) / 1000.0

	var rep := float(REPETICOES)
	print("")
	print("cidades do dono %d | unidades do dono %d | cidades inimigas %d | inimigos %d" % [
		cidades.size(), unidades.size(), cidades_inimigas.size(), inimigos.size()])
	print("")
	print("media de %d rodadas:" % REPETICOES)
	print("  planejar inteiro        %8.2f ms" % (t_plano / rep))
	print("  _casas_de_obra          %8.2f ms" % (t_casas / rep))
	print("  mapa de cidades         %8.2f ms" % (t_mapa_cidades / rep))
	print("  mapa de inimigos        %8.2f ms" % (t_mapa_inimigos / rep))
	print("  _producao               %8.2f ms" % (t_producao / rep))
	print("  _ataques                %8.2f ms" % (t_ataques / rep))
	print("  _fundacoes              %8.2f ms" % (t_fundacoes / rep))
	print("  _caminhadas             %8.2f ms" % (t_caminhadas / rep))
	print("  _melhorias              %8.2f ms" % (t_melhorias / rep))
	print("  _marchas                %8.2f ms" % (t_marchas / rep))
	print("  _pesquisa               %8.2f ms" % (t_pesquisa / rep))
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
