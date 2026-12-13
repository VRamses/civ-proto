extends SceneTree
# Micro-perfil da montagem da visão do rival: mede cada pedaço de `visao_rival` no meio de uma
# partida real, com cidade e unidade já no mapa. Serve para escolher o que otimizar sem chutar:
# o que for barato fica, o que for caro ganha cache.
#
# Rodar: godot --headless --path . --script res://tools/perfil_visao.gd --quit-after 900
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
	print("== micro-perfil da visao ==")
	print("turno %d | cidades %d | unidades %d | dono medido %d" % [
		int(jogo.turno), jogo.cidades.size(), jogo.unidades.size(), dono])

	var ids: Array = []
	for c in jogo.cidades:
		ids.append(int(c.id))

	var t_felicidade := 0.0
	var t_defesa := 0.0
	var t_opcoes := 0.0
	var t_disponiveis := 0.0
	var t_concluidas := 0.0
	var t_teto := 0.0
	var t_grade := 0.0
	var t_visao := 0.0
	var t_visao_por_dono := 0.0
	var t_custo := 0.0
	var t_rendimento := 0.0
	var t_na_lista := 0.0
	var t_erguidos := 0.0
	var t_prontas := 0.0
	var t_maravilha := 0.0
	var t_influencia := 0.0
	var t_recalc := 0.0
	var t_casas_obra := 0.0
	var t_distancias := 0.0
	var t_passos_ate := 0.0
	var t_partes := 0.0
	var t_escolhas := 0.0
	var t_luxos := 0.0
	var t_maravilhas_cidade := 0.0
	var t_dourada := 0.0
	var t_por_id := 0.0
	for repeticao in range(REPETICOES):
		var antes := Time.get_ticks_usec()
		for id in ids:
			jogo.felicidade_da_cidade(int(id))
		t_felicidade += float(Time.get_ticks_usec() - antes) / 1000.0

		antes = Time.get_ticks_usec()
		for c in jogo.cidades:
			jogo._defesa_do_alvo(c)
		t_defesa += float(Time.get_ticks_usec() - antes) / 1000.0

		antes = Time.get_ticks_usec()
		for id in ids:
			jogo.opcoes_da_cidade(int(id))
		t_opcoes += float(Time.get_ticks_usec() - antes) / 1000.0

		antes = Time.get_ticks_usec()
		jogo.disponiveis(dono)
		t_disponiveis += float(Time.get_ticks_usec() - antes) / 1000.0

		antes = Time.get_ticks_usec()
		jogo.tecnologias_concluidas(dono)
		t_concluidas += float(Time.get_ticks_usec() - antes) / 1000.0

		antes = Time.get_ticks_usec()
		jogo.teto_de_unidades(dono)
		t_teto += float(Time.get_ticks_usec() - antes) / 1000.0

		antes = Time.get_ticks_usec()
		jogo._grade_da_visao()
		t_grade += float(Time.get_ticks_usec() - antes) / 1000.0

		antes = Time.get_ticks_usec()
		jogo.visao_rival(dono)
		t_visao += float(Time.get_ticks_usec() - antes) / 1000.0

		# Pedaços de uma lista de cidade: o preço de cada unidade, o rendimento de cada edifício,
		# a pergunta de povo e os dois conjuntos que a lista monta uma vez só.
		var povo := jogo.povo_do_dono(dono)
		var cidade := jogo.cidade_por_id(int(ids[0]))
		antes = Time.get_ticks_usec()
		for chave in jogo.catalogo_unidades.keys():
			jogo.custo_de_unidade(String(chave), dono)
		t_custo += float(Time.get_ticks_usec() - antes) / 1000.0

		antes = Time.get_ticks_usec()
		for chave in jogo.catalogo_edificios.keys():
			jogo._rendimento_do_edificio(String(chave), "felicidade")
		t_rendimento += float(Time.get_ticks_usec() - antes) / 1000.0

		antes = Time.get_ticks_usec()
		for chave in jogo.catalogo_unidades.keys():
			jogo.unidade_na_lista(povo, String(chave))
		t_na_lista += float(Time.get_ticks_usec() - antes) / 1000.0

		antes = Time.get_ticks_usec()
		jogo._edificios_do_dono(dono)
		t_erguidos += float(Time.get_ticks_usec() - antes) / 1000.0

		antes = Time.get_ticks_usec()
		jogo._tecnologias_do_dono(dono)
		t_prontas += float(Time.get_ticks_usec() - antes) / 1000.0

		antes = Time.get_ticks_usec()
		var construidos := {}
		for ed_id in cidade.get("edificios", []):
			construidos[String(ed_id)] = true
		for chave in jogo.catalogo_maravilhas.keys():
			jogo._linha_da_maravilha(dono, String(chave), construidos, {})
		t_maravilha += float(Time.get_ticks_usec() - antes) / 1000.0

		antes = Time.get_ticks_usec()
		jogo._retrato_da_influencia()
		t_influencia += float(Time.get_ticks_usec() - antes) / 1000.0

		# A visão do jogador é recalculada a cada ordem de mover, e o plano do rival passa por
		# busca em largura: os dois entram aqui porque são os outros dois suspeitos do turno.
		antes = Time.get_ticks_usec()
		jogo._recalcular_visao()
		t_recalc += float(Time.get_ticks_usec() - antes) / 1000.0

		var visao: Dictionary = jogo.visao_rival(dono)
		antes = Time.get_ticks_usec()
		IA_RIVAL._casas_de_obra(visao)
		t_casas_obra += float(Time.get_ticks_usec() - antes) / 1000.0

		antes = Time.get_ticks_usec()
		var dono_unidades := 0
		for unidade in jogo.unidades:
			if int(unidade.dono) != dono:
				continue
			IA_RIVAL._distancias(visao, unidade.tile, 0)
			dono_unidades += 1
		t_distancias += float(Time.get_ticks_usec() - antes) / 1000.0

		antes = Time.get_ticks_usec()
		for unidade in jogo.unidades:
			if int(unidade.dono) != dono:
				continue
			IA_RIVAL._passos_ate(visao, unidade.tile, int(unidade.movimentos))
		t_passos_ate += float(Time.get_ticks_usec() - antes) / 1000.0

		# A conta da felicidade cidade por cidade: as partes dela, o bônus de escolha do dono,
		# os luxos do raio, a maravilha da cidade e a era dourada.
		antes = Time.get_ticks_usec()
		for id in ids:
			jogo._partes_da_felicidade(int(id))
		t_partes += float(Time.get_ticks_usec() - antes) / 1000.0

		antes = Time.get_ticks_usec()
		for id in ids:
			jogo.bonus_das_escolhas(dono)
		t_escolhas += float(Time.get_ticks_usec() - antes) / 1000.0

		antes = Time.get_ticks_usec()
		for c in jogo.cidades:
			jogo._luxos_da_cidade(c)
		t_luxos += float(Time.get_ticks_usec() - antes) / 1000.0

		antes = Time.get_ticks_usec()
		for c in jogo.cidades:
			var soma: int = jogo.MARAVILHAS.soma(jogo.MARAVILHAS.da_cidade(jogo.maravilhas, int(c.id)), jogo.catalogo_maravilhas, "felicidade")
			if soma < 0:
				print("")
		t_maravilhas_cidade += float(Time.get_ticks_usec() - antes) / 1000.0

		antes = Time.get_ticks_usec()
		for c in jogo.cidades:
			jogo.DOURADA.bonus_plano("felicidade", jogo.dourada_em_curso(int(c.dono)))
		t_dourada += float(Time.get_ticks_usec() - antes) / 1000.0

		antes = Time.get_ticks_usec()
		for id in ids:
			for outro in ids:
				jogo.cidade_por_id(int(outro))
		t_por_id += float(Time.get_ticks_usec() - antes) / 1000.0

	var cidades := float(ids.size())
	print("")
	print("por rodada (media de %d, todas as cidades):" % REPETICOES)
	print("  felicidade de todas as cidades %8.2f ms  (%6.2f ms por cidade)" % [t_felicidade / REPETICOES, t_felicidade / REPETICOES / maxf(1.0, cidades)])
	print("  defesa do alvo, todas           %8.2f ms  (%6.2f ms por cidade)" % [t_defesa / REPETICOES, t_defesa / REPETICOES / maxf(1.0, cidades)])
	print("  opcoes de todas as cidades      %8.2f ms  (%6.2f ms por cidade)" % [t_opcoes / REPETICOES, t_opcoes / REPETICOES / maxf(1.0, cidades)])
	print("  disponiveis(dono)               %8.3f ms" % (t_disponiveis / REPETICOES))
	print("  tecnologias_concluidas(dono)    %8.3f ms" % (t_concluidas / REPETICOES))
	print("  teto_de_unidades(dono)          %8.3f ms" % (t_teto / REPETICOES))
	print("  grade da visao (memoria)        %8.3f ms" % (t_grade / REPETICOES))
	print("  visao_rival(dono) inteira       %8.2f ms" % (t_visao / REPETICOES))
	print("")
	print("pedacos de uma lista de cidade (media de %d):" % REPETICOES)
	print("  custo de todas as unidades      %8.2f ms" % (t_custo / REPETICOES))
	print("  rendimento de todos os edificios%9.2f ms" % (t_rendimento / REPETICOES))
	print("  povo de todas as unidades       %8.2f ms" % (t_na_lista / REPETICOES))
	print("  edificios erguidos do dono      %8.2f ms" % (t_erguidos / REPETICOES))
	print("  tecnologias prontas do dono     %8.2f ms" % (t_prontas / REPETICOES))
	print("  linhas de maravilha             %8.2f ms" % (t_maravilha / REPETICOES))
	print("  retrato da influencia           %8.2f ms" % (t_influencia / REPETICOES))
	print("")
	print("suspeitos do turno (media de %d):" % REPETICOES)
	print("  visao do jogador, uma vez       %8.2f ms" % (t_recalc / REPETICOES))
	print("  casas de obra do rival          %8.2f ms" % (t_casas_obra / REPETICOES))
	print("  distancias de todas as unidades %8.2f ms" % (t_distancias / REPETICOES))
	print("  passos ate, todas as unidades   %8.2f ms" % (t_passos_ate / REPETICOES))
	print("")
	print("pedacos da felicidade (media de %d):" % REPETICOES)
	print("  _partes_da_felicidade, todas    %8.2f ms  (%6.3f ms por cidade)" % [t_partes / REPETICOES, t_partes / REPETICOES / maxf(1.0, cidades)])
	print("  bonus_das_escolhas, por cidade  %8.2f ms  (%6.3f ms por chamada)" % [t_escolhas / REPETICOES, t_escolhas / REPETICOES / maxf(1.0, cidades)])
	print("  _luxos_da_cidade, todas         %8.2f ms" % (t_luxos / REPETICOES))
	print("  maravilha da cidade, todas      %8.2f ms" % (t_maravilhas_cidade / REPETICOES))
	print("  dourada, todas                  %8.2f ms" % (t_dourada / REPETICOES))
	print("  cidade_por_id, todas x todas    %8.2f ms" % (t_por_id / REPETICOES))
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
