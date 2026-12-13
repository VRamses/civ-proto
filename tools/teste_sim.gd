extends SceneTree
# Prova automatizada da camada de simulação: determinismo, regras e recusas.
# Roda sem tela: Godot --headless --path . --script tools/teste_sim.gd

const JOGO := preload("res://scripts/sim/jogo.gd")
const MAPA := preload("res://scripts/sim/mapa.gd")
const GRADE := preload("res://scripts/hex_grid.gd")
const TERRITORIO := preload("res://scripts/sim/territorio.gd")
const VISAO := preload("res://scripts/sim/visao.gd")
const SEMENTE := 20261129
# Semente fixa das provas de território: duas partidas com ela têm de acabar na mesma assinatura.
const SEMENTE_TERRITORIO := 20261202
const ROTEIRO := [
	{"tipo": "turno"}, {"tipo": "turno"}, {"tipo": "turno"},
	{"tipo": "turno"}, {"tipo": "turno"}, {"tipo": "turno"},
]

# Total esperado de provas: o N é um contrato, não um acidente da máquina.
# Uma prova que aborta antes de contar (SCRIPT ERROR na avaliação do argumento
# do _ok, por exemplo) não soma em provas nem em falhas, então só o total
# entrega o aborto.
const TOTAL_ESPERADO := 901

var falhas := 0
var provas := 0


func _initialize() -> void:
	print("== teste da simulação ==")
	_conferir_determinismo()
	_conferir_sementes_diferentes()
	_conferir_turnos()
	_conferir_movimento()
	_conferir_rota_agendada()
	_conferir_rota_substituida()
	_conferir_rota_da_unidade()
	_conferir_casa()
	_conferir_fundacao()
	_conferir_rota_cortada_pela_cidade()
	_conferir_pesquisa()
	_conferir_producao()
	_conferir_territorio_fundacao()
	_conferir_tiles_da_cidade()
	_conferir_compra_de_casa()
	_conferir_compra_outra_cidade()
	_conferir_compra_sem_ouro()
	_conferir_compra_rival()
	_conferir_cultura_expansao()
	_conferir_cultura_sem_expansao()
	_conferir_casas_unicas()
	_conferir_territorio_determinismo()
	_conferir_texto()
	_conferir_view_igual()
	_conferir_relevo()
	_conferir_nevoa_nasce()
	_conferir_nevoa_ao_andar()
	_conferir_nevoa_memoria()
	_conferir_nevoa_fundacao()
	_conferir_nevoa_turno()
	_conferir_nevoa_batedor()
	_conferir_nevoa_captura()
	_conferir_nevoa_determinismo()
	_conferir_nevoa_borda_do_mapa()
	_conferir_nevoa_no_caminho()
	_conferir_nevoa_no_destino()
	_conferir_rival_planeja_com_mapa_inteiro()
	_conferir_ataque_fora_de_vista()
	_conferir_ataque_rival_sem_nevoa()
	_conferir_unidade_nova_visao()
	_conferir_tamanhos_de_mapa()
	_conferir_inicios_dos_tamanhos()
	_conferir_lider_pedido()
	_conferir_lider_sorteado()
	_conferir_donos_do_mapa()
	_conferir_nome_do_tamanho()
	_conferir_tamanho_minimo()
	_conferir_caminho_mais_barato()
	_conferir_dominio_da_unidade()
	_conferir_previa_concorda_com_comando()
	_conferir_previa_com_rota_agendada()
	_conferir_rota_revalidada()
	_conferir_cidade_na_rota()
	_conferir_impasse_na_rota()
	_conferir_agendamento_sem_movimentos()
	_conferir_rota_agendada_chega()
	_conferir_destino_impossivel_recusa()
	_conferir_parar_cancela_rota()
	print("")
	if provas != TOTAL_ESPERADO:
		print("FALHOU: SIM: contou %d provas, esperava %d" % [provas, TOTAL_ESPERADO])
		falhas += 1
	print("provas: %d | falhas: %d" % [provas, falhas])
	if falhas > 0:
		print("TESTE DA SIMULAÇÃO FALHOU")
		quit(1)
	else:
		print("TESTE DA SIMULAÇÃO OK")
		quit(0)


func _vizinha_livre_para(j, alvo: Vector2i, evitar: Array) -> Vector2i:
	# Vizinho passável, sem unidade e sem cidade, com custo que a peça de prova alcança no turno.
	for bruta in j.mapa.vizinhos(alvo):
		var p: Vector2i = bruta
		if evitar.has(p):
			continue
		if not j.mapa.passavel(p):
			continue
		if j.mapa.custo_movimento(p) > 3:
			continue
		if not j.unidades_no_tile(p).is_empty() or not j.cidade_no_tile(p).is_empty():
			continue
		return p
	return Vector2i(-1, -1)


func _ok(condicao: bool, texto: String) -> void:
	provas += 1
	if not condicao:
		falhas += 1
		print("FALHA: " + texto)


func _novo(semente := SEMENTE):
	var j = JOGO.new()
	var ok: bool = j.iniciar(semente, 34, 24)
	if not ok:
		print("FALHA: não consegui iniciar a simulação")
		quit(1)
	_ok(ok, "iniciar com a semente %d" % semente)
	return j


# Abre o mapa inteiro para o dono da vez. É o contrário da regra do jogo de propósito: serve só às
# provas de planejamento que não são sobre a névoa (orçamento de movimento, rota longa agendada),
# porque desde a fatia 12 a rota do jogador só pisa em casa que ele já viu. A visão do turno não é
# mexida: o que se abre é a memória, que é o que a busca de caminho consulta.
func _revelar_mapa(j) -> void:
	var todas := {}
	for linha in range(j.mapa.altura):
		for coluna in range(j.mapa.largura):
			todas[Vector2i(coluna, linha)] = true
	j.explorado_do_jogador = todas


func _conferir_texto() -> void:
	# Regra de tom de voz: evento no passado, com número, sem exclamação e sem travessão.
	var j = _novo(20261201)
	var colono := -1
	for u in j.unidades:
		if String(u.tipo) == "colono" and int(u.dono) == 0:
			colono = int(u.id)
	_ok(colono >= 0, "o jogador começa com colono para o teste de texto")
	var fundou: Dictionary = j.executar({"tipo": "fundar", "unidade": colono})
	_ok(bool(fundou.ok), "o colono funda cidade antes do teste de texto")
	for i in range(24):
		j.executar({"tipo": "turno"})
	_ok(j.eventos.size() > 6, "24 turnos com cidade geram eventos de sobra, vieram %d" % j.eventos.size())
	var sem_exclamacao := true
	var sem_travessao := true
	var com_ponto := true
	var com_tipo := true
	var curto := true
	for e in j.eventos:
		var t := String(e.texto)
		if t.contains("!"):
			sem_exclamacao = false
		if t.contains("\u2014"):
			sem_travessao = false
		if not t.ends_with("."):
			com_ponto = false
		if String(e.tipo).is_empty() or int(e.turno) <= 0:
			com_tipo = false
		if t.length() > 90:
			curto = false
	_ok(sem_exclamacao, "nenhum evento usa exclamação")
	_ok(sem_travessao, "nenhum evento usa travessão")
	_ok(com_ponto, "todo evento termina em ponto")
	_ok(com_tipo, "todo evento traz turno e tipo preenchidos")
	_ok(curto, "nenhum evento passa de 90 caracteres")


func _conferir_determinismo() -> void:
	var a = _novo()
	var b = _novo()
	_ok(a.assinatura() == b.assinatura(), "dois jogos com a mesma semente começam iguais")
	for cmd in ROTEIRO:
		a.executar(cmd)
		b.executar(cmd)
	_ok(a.assinatura() == b.assinatura(), "mesma semente e mesmos comandos dão a mesma assinatura")
	_ok(a.turno == 7, "seis comandos de turno levam do turno 1 ao 7, veio %d" % a.turno)

	# Replay: um terceiro jogo que repete o roteiro do zero tem que chegar no mesmo ponto.
	var c = _novo()
	for cmd in ROTEIRO:
		c.executar(cmd)
	_ok(c.assinatura() == a.assinatura(), "replay do roteiro no zero reproduz a assinatura")


func _conferir_sementes_diferentes() -> void:
	var a = _novo(SEMENTE)
	var b = _novo(SEMENTE + 1)
	_ok(a.mapa.assinatura() != b.mapa.assinatura(), "sementes diferentes geram terrenos diferentes")
	_ok(a.unidades[0].tile != b.unidades[0].tile or a.unidades[1].tile != b.unidades[1].tile,
		"sementes diferentes mudam pelo menos uma posição inicial")


func _conferir_turnos() -> void:
	var j = _novo()
	var ouro_antes: int = int(j.jogadores[0].ouro)
	var ciencia_antes: int = int(j.jogadores[0].ciencia)
	# O multiplicador de ciência do balance fica de fora desta prova: aqui o que se mede é
	# o rendimento base, sem cidade, e ele é uma constante do jogo.
	j.multiplicador_de_ciencia = 1.0
	var r: Dictionary = j.rendimento(0)
	_ok(int(r.ouro) == 2 + 0 and int(r.ciencia) == 2,
		"sem cidade o rendimento é o base, veio ouro=%d ciência=%d" % [int(r.ouro), int(r.ciencia)])
	j.multiplicador_de_ciencia = 1.5
	_ok(int(j.rendimento(0).ciencia) == 3,
		"com o multiplicador do jogo a ciência base 2 vira 3")
	j.multiplicador_de_ciencia = 1.0
	j.executar({"tipo": "turno"})
	_ok(int(j.jogadores[0].ouro) == ouro_antes + int(r.ouro), "o ouro soma o rendimento do turno")
	_ok(int(j.jogadores[0].ciencia) == ciencia_antes, "a ciência por turno é taxa, não estoque")
	# A fase 17 tirou o sorteio automático de pesquisa: quem escolhe é o jogador. A prova cobra
	# as duas metades da regra nova, sem escolha não acumula e com escolha acumula.
	_ok(String(j.pesquisa_atual(0)) == "", "a partida nasce sem tecnologia escolhida")
	_ok(int(j.pesquisa[0].acumulado) == 0, "sem escolha a pesquisa não acumula ciência no turno")
	var escolhida: Dictionary = j.executar({"tipo": "pesquisar", "jogador": 0,
		"tecnologia": String(j.tecnologias_disponiveis(0)[0])})
	_ok(bool(escolhida.get("ok", false)),
		"o jogador escolhe a pesquisa pela ordem pesquisar: " + String(escolhida.get("motivo", "")))
	j.executar({"tipo": "turno"})
	_ok(int(j.pesquisa[0].acumulado) > 0, "com escolha a pesquisa acumula ciência no fim do turno")
	_ok(String(j.pesquisa[0].atual) != "", "há uma tecnologia em pesquisa depois da escolha")

	# 60 turnos de pesquisa precisam produzir tecnologias concluídas. A escolha é feita antes de
	# cada turno, na ordem da árvore, que é a mesma que o painel desenha; antes da fase 17 o
	# sorteio era automático e é por isso que esta laço tem a linha de "pesquisar".
	var k = _novo()
	for i in range(60):
		if String(k.pesquisa_atual(0)) == "":
			var lista: Array = k.tecnologias_disponiveis(0)
			if not lista.is_empty():
				k.executar({"tipo": "pesquisar", "jogador": 0, "tecnologia": String(lista[0])})
		k.executar({"tipo": "turno"})
	var concluidas: Array = k.pesquisa[0].concluidas
	_ok(concluidas.size() >= 3, "60 turnos concluem ao menos 3 tecnologias, veio %d" % concluidas.size())
	var fechado := true
	for tec_id in concluidas:
		for req in k.tecnologias[tec_id].requer:
			if not concluidas.has(req):
				fechado = false
	_ok(fechado, "toda tecnologia concluída tinha os pré-requisitos concluídos")
	_ok(k.turno == 61, "60 turnos terminam no turno 61, veio %d" % k.turno)


func _conferir_movimento() -> void:
	var j = _novo()
	var u: Dictionary = j.unidades[0]
	var origem: Vector2i = u.tile
	var mov_antes: int = int(u.movimentos)
	var destino := Vector2i(-9999, -9999)
	for n in j.mapa.vizinhos(origem):
		if j.mapa.passavel(n) and j.unidade_no_tile(n).is_empty():
			destino = n
			break
	_ok(destino != Vector2i(-9999, -9999), "existe vizinho livre para testar o movimento")
	if destino == Vector2i(-9999, -9999):
		return

	var antes := j.assinatura()
	var res: Dictionary = j.executar({"tipo": "mover", "unidade": int(u.id), "destino": destino})
	_ok(bool(res.ok), "mover para vizinho passável é aceito: " + String(res.motivo))
	_ok(j.unidade_por_id(int(u.id)).tile == destino, "a unidade chega no destino")
	_ok(int(j.unidade_por_id(int(u.id)).movimentos) < mov_antes, "o movimento gasta movimento")

	# Recusas: cada uma tem que deixar a assinatura idêntica.
	var agua := _achar(j, "água")
	var montanha := _achar(j, "montanha")
	var vizinhos_destino: Array = j.mapa.vizinhos(destino)
	var depois := j.assinatura()
	var recusas := [
		{"tipo": "mover", "unidade": 9999, "destino": vizinhos_destino[0]},
		{"tipo": "mover", "unidade": int(u.id), "destino": destino},
		{"tipo": "mover", "unidade": int(u.id), "destino": agua},
		{"tipo": "mover", "unidade": int(u.id), "destino": montanha},
		{"tipo": "mover", "unidade": int(u.id), "destino": Vector2i(5000, 5000)},
		{"tipo": "voar", "unidade": int(u.id)},
	]
	for cmd in recusas:
		var r: Dictionary = j.executar(cmd)
		_ok(not bool(r.ok), "comando recusado: %s" % String(cmd.get("tipo", "")))
		_ok(j.assinatura() == depois, "estado intacto depois de recusa de %s" % String(cmd.get("tipo", "")))


func _conferir_casa() -> void:
	# Casa é de uma unidade só. Duas no mesmo tile escondiam a de baixo do clique e do ataque,
	# porque a busca por tile devolve só a primeira da lista.
	var j = _novo()
	var casas := {}
	var repetida := false
	for u in j.unidades:
		if casas.has(u.tile):
			repetida = true
		casas[u.tile] = true
	_ok(not repetida, "nenhuma casa começa com duas unidades, casas %d" % casas.size())
	_ok(casas.size() == j.unidades.size(),
		"cada unidade começa na própria casa, casas %d e unidades %d" % [casas.size(), j.unidades.size()])

	# A lei da casa mudou em 10/12/2026: uma peça de combate e uma civil dividem a casa, e só a
	# segunda peça da mesma família é recusada. A casa da prova é montada à mão para não depender
	# do mapa que a semente sorteou.
	var colono: Dictionary = {}
	var outro: Dictionary = {}
	for u in j.unidades:
		if int(u.dono) != 0:
			continue
		if String(u.tipo) == "colono":
			colono = u
		elif j.unidade_e_de_combate(String(u.tipo)):
			outro = u
	_ok(not colono.is_empty() and not outro.is_empty(),
		"o jogador tem colono e uma unidade de combate")
	if colono.is_empty() or outro.is_empty():
		return
	var ancora: Vector2i = Vector2i(outro.tile)
	var vizinha := _vizinha_livre_para(j, ancora, [])
	var vizinha_b := _vizinha_livre_para(j, ancora, [vizinha])
	_ok(vizinha.x >= 0 and vizinha_b.x >= 0,
		"há duas casas vizinhas livres para a prova da casa ocupada")
	if vizinha.x < 0 or vizinha_b.x < 0:
		return
	# O civil entra na casa do militar: a peça de outra família divide o tile.
	var civil_novo: int = j._criar_unidade(0, "colono", vizinha, 3)
	var r_civil: Dictionary = j.executar({"tipo": "mover", "unidade": civil_novo, "destino": ancora})
	_ok(bool(r_civil.get("ok", false)),
		"o civil entra na casa onde já está o militar, motivo \"%s\"" % String(r_civil.get("motivo", "")))
	_ok(j.unidades_no_tile(ancora).size() == 2,
		"a casa passa a ter as duas peças, uma de cada família")
	# A peça da mesma família é recusada, e a recusa não mexe no estado.
	var combate_novo: int = j._criar_unidade(0, "guerreiro", vizinha_b, 3)
	var antes_recusa := j.assinatura()
	var r: Dictionary = j.executar({"tipo": "mover", "unidade": combate_novo, "destino": ancora})
	_ok(not bool(r.ok), "mover para casa ocupada por unidade da mesma família é recusado")
	_ok(String(r.get("motivo", "")) == "casa ocupada",
		"casa ocupada falha com motivo casa ocupada, veio \"%s\"" % String(r.get("motivo", "")))
	_ok(j.assinatura() == antes_recusa, "estado intacto depois da recusa de casa ocupada")
	# Ocupante de outro dono nunca divide a casa, nem sendo da outra família: a casa com peça
	# adversária se ataca, não se entra.
	var vizinha_c := _vizinha_livre_para(j, ancora, [vizinha, vizinha_b])
	_ok(vizinha_c.x >= 0, "há uma terceira casa vizinha livre para a prova do dono")
	if vizinha_c.x < 0:
		return
	var rival_novo: int = j._criar_unidade(1, "colono", vizinha_c, 3)
	var r_rival: Dictionary = j.executar({"tipo": "mover", "unidade": combate_novo, "destino": vizinha_c})
	_ok(not bool(r_rival.ok) and String(r_rival.get("motivo", "")) == "casa ocupada",
		"a casa com peça de outro dono não é entrada, mesmo da outra família, motivo \"%s\"" % String(r_rival.get("motivo", "")))
	_ok(Vector2i(j.unidade_por_id(combate_novo).tile) == vizinha_b,
		"o guerreiro fica onde estava na recusa por peça de outro dono")

	# A unidade produzida nasce com o movimento do catálogo, não com o padrão de 2.
	var k = _novo()
	var cid := _fundar_cidade(k, 0)
	_ok(cid > 0, "existe cidade do jogador para o teste de movimento do catálogo, veio %d" % cid)
	if cid <= 0:
		return
	var escolhida: Dictionary = {}
	for op in k.opcoes_producao(0):
		if String(op.get("tipo", "")) != "unidade" or not _livre(op):
			continue
		if int(k.catalogo_unidades.get(String(op.id), {}).get("movimento", 2)) != 2:
			escolhida = op
			break
	_ok(not escolhida.is_empty(), "há unidade com movimento diferente de 2 disponível")
	if escolhida.is_empty():
		return
	var rp: Dictionary = k.executar({"tipo": "produzir", "cidade": cid, "item": String(escolhida.id)})
	_ok(bool(rp.ok), "enfileirar a unidade de movimento próprio é aceito: " + String(rp.motivo))
	var cidade: Dictionary = k.cidade_por_id(cid)
	cidade.progresso = int(escolhida.custo)
	var antes_ids := {}
	for u in k.unidades:
		antes_ids[int(u.id)] = true
	k.avancar_turno()
	var criada: Dictionary = {}
	for u in k.unidades:
		if antes_ids.has(int(u.id)) or int(u.dono) != 0:
			continue
		if String(u.tipo) == String(escolhida.id):
			criada = u
	_ok(not criada.is_empty(), "a unidade de movimento próprio saiu da fila")
	var esperado: int = int(k.catalogo_unidades.get(String(escolhida.id), {}).get("movimento", 2))
	if not criada.is_empty():
		_ok(int(criada.movimentos_max) == esperado,
			"a unidade nasce com %d movimentos do catálogo, veio %d" % [esperado, int(criada.movimentos_max)])
		_ok(int(criada.movimentos) == esperado,
			"a unidade nasce com os movimentos cheios, veio %d" % int(criada.movimentos))


func _conferir_view_igual() -> void:
	# A view ainda tem a própria cópia da fórmula do terreno; este teste garante que as duas concordam.
	var m = MAPA.new()
	m.gerar(SEMENTE, 34, 24)
	var g = GRADE.new()
	g.generate(SEMENTE, 34, 24)
	var tipos_diferentes := 0
	var alturas_diferentes := 0
	for linha in range(m.altura):
		for coluna in range(m.largura):
			var p := Vector2i(coluna, linha)
			var t: Dictionary = g.tile_at(p)
			if String(t.get("type", "")) != m.tipo(p):
				tipos_diferentes += 1
			if absf(float(t.get("height", 0.0)) - m.altura_relativa(p)) > 0.0001:
				alturas_diferentes += 1
	_ok(tipos_diferentes == 0, "mapa e view concordam no tipo em todos os tiles, diferenças: %d" % tipos_diferentes)
	_ok(alturas_diferentes == 0, "mapa e view concordam na altura em todos os tiles, diferenças: %d" % alturas_diferentes)
	g.free()

func _conferir_relevo() -> void:
	# Relevo em degraus: a altura é sempre chão mais nível vezes passo, e o nível sobe com o bioma.
	var m = MAPA.new()
	m.gerar(SEMENTE, 34, 24)
	var fora_da_formula := 0
	var agua_fora_do_zero := 0
	var fora_da_faixa := 0
	var no_degrau_do_bioma := 0
	var com_empurrao := 0
	var casas := 0
	var por_tipo := {}
	var vizinhos_em_degrau_diferente := 0
	var terra := 0
	for linha in range(m.altura):
		for coluna in range(m.largura):
			var p := Vector2i(coluna, linha)
			var t := m.tipo(p)
			var n := m.nivel(p)
			var h := m.altura_relativa(p)
			if n < 0 or n > MAPA.NIVEL_MAX:
				fora_da_faixa += 1
			if t == "água":
				if n != 0 or h != 0.0:
					agua_fora_do_zero += 1
				continue
			if absf(h - (MAPA.ALTURA_DO_CHAO + float(n) * MAPA.PASSO_DE_NIVEL)) > 0.0001:
				fora_da_formula += 1
			casas += 1
			terra += 1
			if n == int(MAPA.NIVEL_DO_TIPO.get(t, 0)):
				no_degrau_do_bioma += 1
			else:
				com_empurrao += 1
			if not por_tipo.has(t):
				por_tipo[t] = [0, 0]
			por_tipo[t][0] = int(por_tipo[t][0]) + n
			por_tipo[t][1] = int(por_tipo[t][1]) + 1
			for v in m.vizinhos(p):
				if m.tipo(v) != "água" and m.nivel(v) != n:
					vizinhos_em_degrau_diferente += 1
					break
	_ok(fora_da_faixa == 0, "todo nível fica entre 0 e %d, fora da faixa: %d" % [MAPA.NIVEL_MAX, fora_da_faixa])
	_ok(agua_fora_do_zero == 0, "água é sempre nível 0 e altura 0, fora: %d" % agua_fora_do_zero)
	_ok(fora_da_formula == 0, "toda altura de terra é chão mais nível vezes passo, fora: %d" % fora_da_formula)
	_ok(com_empurrao > 0, "o ruído de relevo move casas para fora do degrau do bioma, casas: %d" % com_empurrao)
	_ok(no_degrau_do_bioma > 0, "a maioria das casas segue o degrau do bioma, casas: %d" % no_degrau_do_bioma)
	# A escarpa só existe onde vizinhos de terra estão em degraus diferentes.
	_ok(vizinhos_em_degrau_diferente > terra / 10,
		"pelo menos um em dez telhados de terra faz fronteira com um degrau diferente, com degrau: %d de %d" % [vizinhos_em_degrau_diferente, terra])
	# A ordem dos biomas tem de subir: planície mais baixa que campo, campo mais alto que floresta? Não:
	# floresta e campo dividem o mesmo degrau de partida de propósito, e a prova é a ordem ampla.
	var media := func(tipo: String) -> float:
		if not por_tipo.has(tipo):
			return -1.0
		return float(por_tipo[tipo][0]) / float(maxi(int(por_tipo[tipo][1]), 1))
	_ok(media.call("planície") < media.call("colina"), "colina fica acima da planície em média")
	_ok(media.call("colina") < media.call("montanha"), "montanha fica acima da colina em média")
	_ok(media.call("planície") <= media.call("floresta"), "floresta não fica abaixo da planície em média")

# ------------------------------------------------------------------ névoa de guerra
# Fase 15: a visão sai da posição das peças, o explorado só cresce e o turno não inventa
# visão. As provas olham o conjunto inteiro das casas, nunca só a contagem.

func _conferir_nevoa_nasce() -> void:
	var j = _novo()
	_ok(j.casas_visiveis(0) > 0, "a visao nasce com casas visiveis, veio %d" % j.casas_visiveis(0))
	_ok(j.casas_exploradas(0) == j.casas_visiveis(0),
		"no comeco o explorado e igual ao visivel: %d e %d" % [j.casas_exploradas(0), j.casas_visiveis(0)])
	var visiveis: Array = j.tiles_visiveis(0)
	_ok(_mesmas_casas(visiveis, j.tiles_explorados(0)), "toda casa visivel tambem esta em tiles_explorados")
	var fora := 0
	for casa_bruta in visiveis:
		var casa: Vector2i = casa_bruta
		if not j.explorado_por(0, casa):
			fora += 1
	_ok(fora == 0, "explorado_por confirma cada casa visivel, ficaram %d fora" % fora)
	# A visão do turno 1 é exatamente o alcance das unidades iniciais, com o raio que o
	# módulo manda para o tipo e o relevo da casa de cada uma.
	var origens := _origens_da_visao(j)
	var pecas_visiveis := true
	for u in j.unidades:
		if int(u.dono) != 0:
			continue
		if not j.visivel_para(0, u.tile):
			pecas_visiveis = false
	_ok(pecas_visiveis, "a casa de toda unidade do jogador nasce visivel")
	_ok(_mesmo_conjunto(VISAO.visivel(origens), _conjunto_de(visiveis)),
		"a visao inicial e a uniao do alcance das unidades iniciais, %d casas" % visiveis.size())


func _conferir_nevoa_ao_andar() -> void:
	# Um passo para uma casa passável e livre não pode apagar memória e tem que abrir casa
	# nova: o destino fica longe do resto do exército de propósito, para a conta fechar.
	var j = _novo()
	var passo := _passo_para_longe(j)
	_ok(not passo.is_empty(), "ha um passo livre para a unidade do jogador no comeco")
	if passo.is_empty():
		return
	var destino: Vector2i = passo.destino
	_ok(int(passo.distancia) >= 2, "o passo escolhido afasta a unidade do resto, distancia minima %d" % int(passo.distancia))
	var antes: Dictionary = _conjunto_de(j.tiles_explorados(0))
	var visiveis_antes: Array = j.tiles_visiveis(0)
	var unidade: Dictionary = j.unidade_por_id(int(passo.unidade))
	var origem: Vector2i = unidade.tile
	var r: Dictionary = j.executar({"tipo": "mover", "unidade": int(passo.unidade), "destino": destino})
	_ok(bool(r.ok), "o passo para a vizinha livre e aceito: " + String(r.motivo))
	if not bool(r.ok):
		return
	var depois: Dictionary = _conjunto_de(j.tiles_explorados(0))
	var perdidas := 0
	for casa_bruta in antes.keys():
		if not depois.has(casa_bruta):
			perdidas += 1
	_ok(perdidas == 0, "nenhuma casa ja explorada sai do conjunto depois do passo, sairam %d" % perdidas)
	_ok(j.casas_exploradas(0) > antes.size(),
		"o passo revelou casas novas: %d para %d" % [antes.size(), j.casas_exploradas(0)])
	_ok(not _mesmas_casas(visiveis_antes, j.tiles_visiveis(0)), "o conjunto de casas visiveis mudou com o passo")
	_ok(j.visivel_para(0, destino) and j.explorado_por(0, destino), "a casa de destino esta visivel e explorada")
	# O raio que o módulo manda para o tipo e para o relevo da casa de destino abre inteiro:
	# prova que a visão nova sai do módulo, e não de um raio fixo.
	var raio := VISAO.raio_de(String(unidade.tipo), j.mapa.nivel(destino))
	var abertas := 0
	for casa_bruta in VISAO.alcance(destino, raio):
		if not depois.has(casa_bruta):
			abertas += 1
	_ok(abertas == 0,
		"o alcance inteiro do destino entrou no explorado, raio %d, faltaram %d casas" % [raio, abertas])
	_ok(depois.has(origem) and j.explorado_por(0, origem), "a casa que a unidade deixou continua no explorado")
	# O outro lado da presença: casa a raio mais um do destino, fora de todo raio do
	# jogador, não pode estar visível. Sem isto a prova só diria que dentro aparece.
	var origens_do_jogador := _origens_da_visao(j)
	var testemunha := Vector2i(-9999, -9999)
	for linha in range(int(j.mapa.altura)):
		for coluna in range(int(j.mapa.largura)):
			var candidata := Vector2i(coluna, linha)
			if VISAO.distancia(destino, candidata) != raio + 1:
				continue
			var coberta := false
			for origem_da_visao in origens_do_jogador:
				if VISAO.distancia(origem_da_visao.tile, candidata) <= int(origem_da_visao.raio):
					coberta = true
					break
			if not coberta:
				testemunha = candidata
				break
		if testemunha != Vector2i(-9999, -9999):
			break
	_ok(testemunha != Vector2i(-9999, -9999) and not j.visivel_para(0, testemunha),
		"casa a %d casas do destino e fora de todo raio do jogador nao esta visivel" % (raio + 1))


func _conferir_nevoa_memoria() -> void:
	# O que já foi visto não some: cidade fundada, guerreiro levado para longe e turno virado.
	var j = _novo()
	var cidade := _fundar_cidade(j, 0)
	_ok(cidade > 0, "existe cidade do jogador para o teste da memoria, veio %d" % cidade)
	if cidade <= 0:
		return
	var centro: Vector2i = j.cidade_por_id(cidade).tile
	var guerreiro := _unidade_do_jogador(j, "guerreiro")
	_ok(not guerreiro.is_empty(), "existe guerreiro do jogador para andar para longe")
	if guerreiro.is_empty():
		return
	var visiveis_do_inicio: Dictionary = _conjunto_de(j.tiles_visiveis(0))
	var passos := 0
	for volta in range(3):
		passos += _afastar(j, int(guerreiro.id), centro, 2)
		j.executar({"tipo": "turno"})
	var fim: Dictionary = j.unidade_por_id(int(guerreiro.id))
	_ok(not fim.is_empty(), "o guerreiro sobrevive aos tres turnos")
	if fim.is_empty():
		return
	_ok(passos >= 3, "o guerreiro andou para longe da cidade, %d passos aceitos" % passos)
	_ok(_distancia_hex(fim.tile, centro) >= 3,
		"o guerreiro terminou a %d casas da cidade" % _distancia_hex(fim.tile, centro))
	_ok(j.casas_exploradas(0) > j.casas_visiveis(0),
		"depois de andar e virar turno sobra casa explorada fora da visao: %d e %d" % [j.casas_exploradas(0), j.casas_visiveis(0)])
	var memoria := Vector2i(-9999, -9999)
	for casa_bruta in j.tiles_explorados(0):
		var casa: Vector2i = casa_bruta
		if j.visivel_para(0, casa):
			continue
		if not visiveis_do_inicio.has(casa):
			continue
		memoria = casa
		break
	_ok(memoria != Vector2i(-9999, -9999), "ha casa que ja esteve na visao e agora nao esta")
	if memoria == Vector2i(-9999, -9999):
		return
	_ok(j.explorado_por(0, memoria), "a casa da memoria responde verdadeiro em explorado_por")
	_ok(j.tiles_explorados(0).has(memoria), "a casa da memoria continua na lista de explorados")
	j.executar({"tipo": "turno"})
	_ok(not j.visivel_para(0, memoria), "a casa da memoria continua fora da visao no turno seguinte")
	_ok(j.tiles_explorados(0).has(memoria), "virar o turno de novo nao apaga a casa da memoria")


func _conferir_nevoa_fundacao() -> void:
	# Fundar põe a cidade na visão e no explorado, e o território dela nunca fica no escuro.
	var j = _novo()
	var antes_visiveis: Array = j.tiles_visiveis(0)
	var antes_exploradas: Array = j.tiles_explorados(0)
	var colono := _unidade_do_jogador(j, "colono")
	_ok(not colono.is_empty(), "o jogador comeca com colono para o teste da fundacao")
	if colono.is_empty():
		return
	var nivel: int = j.mapa.nivel(colono.tile)
	var cidade := _fundar_cidade(j, 0)
	_ok(cidade > 0, "a cidade do jogador e fundada para o teste da nevoa, veio %d" % cidade)
	if cidade <= 0:
		return
	var centro: Vector2i = j.cidade_por_id(cidade).tile
	_ok(j.visivel_para(0, centro), "a casa da cidade fundada esta na visao")
	_ok(j.tiles_visiveis(0).has(centro), "a casa da cidade fundada aparece em tiles_visiveis")
	_ok(j.explorado_por(0, centro), "a casa da cidade fundada esta no explorado")
	var territorio := j.tiles_da_cidade(cidade)
	var territorio_visivel := 0
	for casa_bruta in territorio:
		if j.visivel_para(0, casa_bruta):
			territorio_visivel += 1
	_ok(territorio_visivel == territorio.size(),
		"as %d casas do territorio da cidade nascem visiveis, visiveis %d" % [territorio.size(), territorio_visivel])
	_ok(_contem_todas(j.tiles_explorados(0), antes_exploradas), "fundar nao tira casa do explorado")
	_ok(_contem_todas(j.tiles_visiveis(0), antes_visiveis), "fundar nao tira casa da visao")
	# O contrato pedia o conjunto maior ao fundar, e ele não cresce: colono e cidade têm o
	# mesmo raio na mesma casa, então a fundação troca uma origem por outra igual. O número
	# fica provado para a divergência não virar suposição.
	_ok(VISAO.raio_de("colono", nivel) == VISAO.raio_da_cidade(nivel),
		"colono e cidade tem o mesmo raio na casa da fundacao: %d e %d" % [VISAO.raio_de("colono", nivel), VISAO.raio_da_cidade(nivel)])
	_ok(j.casas_visiveis(0) == antes_visiveis.size(),
		"fundar no tile do colono mantem o total de casas visiveis em %d" % j.casas_visiveis(0))
	_ok(_mesmo_conjunto(_conjunto_de(j.tiles_visiveis(0)), _conjunto_de(antes_visiveis)),
		"fundar no tile do colono nao muda uma casa sequer da visao")


func _conferir_nevoa_turno() -> void:
	# Virar turno recalcula a visão, e o recálculo não pode depender do número do turno.
	var j = _novo()
	var visiveis: Array = j.tiles_visiveis(0)
	var exploradas: Array = j.tiles_explorados(0)
	var pecas := _pecas_do_jogador(j)
	j.executar({"tipo": "turno"})
	_ok(_pecas_do_jogador(j) == pecas, "o turno nao mexeu nas pecas do jogador")
	_ok(j.tiles_visiveis(0) == visiveis, "a visao do turno seguinte e a mesma com o tabuleiro parado")
	_ok(j.tiles_explorados(0) == exploradas, "o explorado do turno seguinte e o mesmo com o tabuleiro parado")
	var k = _novo()
	var visiveis_do_inicio: Array = k.tiles_visiveis(0)
	var pecas_do_inicio := _pecas_do_jogador(k)
	for i in range(5):
		k.executar({"tipo": "turno"})
	_ok(_pecas_do_jogador(k) == pecas_do_inicio, "cinco turnos parados nao mexem nas pecas do jogador")
	_ok(k.tiles_visiveis(0) == visiveis_do_inicio,
		"a visao do sexto turno e a mesma do primeiro com as mesmas pecas")


func _conferir_nevoa_batedor() -> void:
	# O batedor é a unidade de reconhecimento: o raio dele é um a mais no mesmo nível.
	var maior_em_todos := true
	for nivel in range(0, MAPA.NIVEL_MAX + 1):
		if VISAO.raio_de("batedor", nivel) <= VISAO.raio_de("guerreiro", nivel):
			maior_em_todos = false
	_ok(maior_em_todos, "o batedor enxerga mais longe que o guerreiro em todo nivel de relevo")
	_ok(VISAO.raio_de("batedor", MAPA.NIVEL_MAX) - VISAO.raio_de("guerreiro", MAPA.NIVEL_MAX) == VISAO.BONUS_DO_BATEDOR,
		"a vantagem do batedor e o bonus dele, %d casa" % VISAO.BONUS_DO_BATEDOR)
	# Mesma casa e mesma partida: a única diferença entre os dois jogos é o tipo plantado,
	# longe das peças para o disco novo não se confundir com a visão que já existia.
	var plano = _novo()
	var comum = _novo()
	var batedor = _novo()
	var casas: Array = _casas_das_pecas(plano)
	var casa := _casa_vazia_longe(plano, casas, 8)
	_ok(casa != Vector2i(-9999, -9999), "ha casa vazia a oito casas das pecas para o teste do batedor")
	if casa == Vector2i(-9999, -9999):
		return
	comum._criar_unidade(0, "guerreiro", casa, 2)
	comum._recalcular_visao()
	batedor._criar_unidade(0, "batedor", casa, 2)
	batedor._recalcular_visao()
	_ok(batedor.casas_visiveis(0) > comum.casas_visiveis(0),
		"na mesma casa o batedor revela mais que o guerreiro: %d contra %d" % [batedor.casas_visiveis(0), comum.casas_visiveis(0)])
	_ok(_contem_todas(batedor.tiles_visiveis(0), comum.tiles_visiveis(0)),
		"a visao do batedor contem tudo o que o guerreiro veria na mesma casa")
	# No alto o batedor soma o bônus de altitude: quatro casas de raio contra três do guerreiro.
	var alto := _casa_alta(plano, casas, 8)
	_ok(alto != Vector2i(-9999, -9999), "ha casa passavel de relevo alto longe das pecas para a altitude")
	if alto == Vector2i(-9999, -9999):
		return
	var alto_guerreiro = _novo()
	var alto_batedor = _novo()
	alto_guerreiro._criar_unidade(0, "guerreiro", alto, 2)
	alto_guerreiro._recalcular_visao()
	alto_batedor._criar_unidade(0, "batedor", alto, 2)
	alto_batedor._recalcular_visao()
	_ok(alto_batedor.casas_visiveis(0) > alto_guerreiro.casas_visiveis(0),
		"no alto o batedor soma batedor e altitude: %d contra %d casas" % [alto_batedor.casas_visiveis(0), alto_guerreiro.casas_visiveis(0)])
	# A conta do módulo, casa por casa: o que a unidade no alto revela é o alcance do raio
	# com altitude, e é mais do que ela revelaria com o raio do chão.
	var visiveis_do_plano: Dictionary = _conjunto_de(plano.tiles_visiveis(0))
	var nivel_alto: int = plano.mapa.nivel(alto)
	var raio_com_bonus := VISAO.raio_de("guerreiro", nivel_alto)
	var raio_do_chao := VISAO.raio_de("guerreiro", nivel_alto - VISAO.BONUS_DA_ALTITUDE)
	var ganho: Dictionary = {}
	for casa_bruta in alto_guerreiro.tiles_visiveis(0):
		if not visiveis_do_plano.has(casa_bruta):
			ganho[casa_bruta] = true
	var esperado := _so_novas(VISAO.alcance(alto, raio_com_bonus), visiveis_do_plano)
	var no_chao := _so_novas(VISAO.alcance(alto, raio_do_chao), visiveis_do_plano)
	_ok(_mesmo_conjunto(ganho, esperado),
		"o que a unidade no alto revela e o alcance com altitude, %d casas" % ganho.size())
	_ok(ganho.size() > no_chao.size(),
		"com altitude a mesma unidade revela mais: %d contra %d casas no chao" % [ganho.size(), no_chao.size()])


func _conferir_nevoa_captura() -> void:
	# Cidade do rival capturada: a casa dela e a visão dela passam para o jogador.
	var j = _novo()
	var centro := _casa_vazia_longe(j, _casas_das_pecas(j), 6)
	_ok(centro != Vector2i(-9999, -9999), "ha casa vazia longe para a cidade do rival")
	if centro == Vector2i(-9999, -9999):
		return
	# Antes de qualquer atacante: a casa escolhida está na névoa, e fundar cidade do rival
	# longe não abre nada para o jogador.
	_ok(not j.visivel_para(0, centro), "a casa escolhida para a cidade do rival esta na nevoa")
	var colono_do_rival: int = j._criar_unidade(1, "colono", centro, 2)
	var fundou: Dictionary = j.executar({"tipo": "fundar", "unidade": colono_do_rival, "jogador": 1})
	_ok(bool(fundou.ok), "a cidade do rival e fundada longe: " + String(fundou.motivo))
	var cidade: Dictionary = j.cidade_no_tile(centro)
	_ok(not cidade.is_empty() and int(cidade.dono) == 1, "a cidade plantada pertence ao rival")
	if cidade.is_empty() or int(cidade.dono) != 1:
		return
	_ok(not j.visivel_para(0, centro), "a cidade do rival fundada longe continua escondida")
	_ok(not j.tiles_visiveis(0).has(centro), "a casa da cidade escondida nao entra em tiles_visiveis")
	# A cidade cai no próximo golpe: vida 1 e guerreiro encostado, para a prova medir a
	# captura e não o combate.
	var atacante_em := _vizinha_do_centro(j, centro)
	_ok(atacante_em != Vector2i(-9999, -9999), "ha vizinha livre do centro para o atacante")
	if atacante_em == Vector2i(-9999, -9999):
		return
	var atacante: int = j._criar_unidade(0, "guerreiro", atacante_em, 2)
	cidade.vida = 1
	j._recalcular_visao()
	var ataque: Dictionary = j.executar({"tipo": "atacar", "unidade": atacante, "alvo": centro})
	_ok(bool(ataque.ok), "o ataque a cidade do rival e aceito: " + String(ataque.motivo))
	_ok(bool(ataque.get("capturou", false)), "o golpe de corpo a corpo com a defesa zerada captura a cidade")
	var tomada: Dictionary = j.cidade_no_tile(centro)
	_ok(not tomada.is_empty() and int(tomada.dono) == 0, "a cidade capturada passa para o jogador")
	_ok(j.visivel_para(0, centro), "a casa da cidade capturada esta na visao do jogador")
	_ok(j.tiles_visiveis(0).has(centro), "a casa da cidade capturada aparece em tiles_visiveis")
	_ok(j.explorado_por(0, centro), "a casa da cidade capturada esta no explorado")
	_ok(j.tiles_explorados(0).has(centro), "a casa da cidade capturada entra na lista de explorados")
	# Quem captura fica em cima da casa da cidade, e o raio da unidade (2) é o mesmo da
	# cidade (2): o total visível não cresce, então a prova de que a cidade passou a ser
	# origem da visão é o guerreiro sair de cima dela e a casa continuar visível.
	var raio := VISAO.raio_da_cidade(j.mapa.nivel(centro))
	var saida := 0
	for volta in range(2):
		j.executar({"tipo": "turno"})
		saida += _afastar(j, atacante, centro, 2)
	var fim: Dictionary = j.unidade_por_id(atacante)
	_ok(not fim.is_empty() and saida >= 1, "o guerreiro saiu de cima da cidade, %d passos" % saida)
	if fim.is_empty() or saida < 1:
		return
	_ok(fim.tile != centro and _distancia_hex(fim.tile, centro) >= 2,
		"o guerreiro ficou a %d casas da cidade que tomou" % _distancia_hex(fim.tile, centro))
	_ok(j.visivel_para(0, centro), "a casa da cidade capturada continua visivel depois que o guerreiro sai")
	var visiveis: Dictionary = _conjunto_de(j.tiles_visiveis(0))
	var longe_do_guerreiro := 0
	var faltando := 0
	for casa_bruta in VISAO.alcance(centro, raio):
		var casa: Vector2i = casa_bruta
		# O alcance puro passa da borda do mapa; a visao do jogo so guarda casa que existe,
		# entao a comparacao aqui e contra o alcance dentro da grade.
		if not j.mapa.existe(casa):
			continue
		if not visiveis.has(casa):
			faltando += 1
		if _distancia_hex(casa, fim.tile) > VISAO.raio_de(String(fim.tipo), j.mapa.nivel(fim.tile)):
			longe_do_guerreiro += 1
	_ok(faltando == 0,
		"a visao da cidade capturada entra inteira, raio %d, faltaram %d casas" % [raio, faltando])
	_ok(longe_do_guerreiro > 0,
		"a visao da cidade capturada alcanca casa fora do raio do guerreiro que a tomou, casas: %d" % longe_do_guerreiro)


func _conferir_nevoa_determinismo() -> void:
	var a = _novo()
	var b = _novo()
	for i in range(3):
		a.executar({"tipo": "turno"})
		b.executar({"tipo": "turno"})
	_ok(a.tiles_explorados(0) == b.tiles_explorados(0),
		"mesma semente e mesmos comandos dao o mesmo explorado, %d e %d casas" % [a.casas_exploradas(0), b.casas_exploradas(0)])
	_ok(a.tiles_visiveis(0) == b.tiles_visiveis(0),
		"mesma semente e mesmos comandos dao a mesma visao, %d e %d casas" % [a.casas_visiveis(0), b.casas_visiveis(0)])
	var c = _novo(SEMENTE + 1)
	for i in range(3):
		c.executar({"tipo": "turno"})
	_ok(c.tiles_explorados(0) != a.tiles_explorados(0), "semente diferente da outro explorado")


func _conferir_nevoa_borda_do_mapa() -> void:
	# A visão não conhece a grade: o alcance de uma peça na borda passa do mapa. Casa que não
	# existe não pode entrar em nenhum dos dois conjuntos do jogador, e a prova compara com o
	# conjunto bruto do módulo para mostrar que o filtro tirou exatamente as casas de fora.
	var j = _novo()
	var borda := _borda_livre(j)
	_ok(borda != Vector2i(-9999, -9999), "ha casa passavel e livre na borda do mapa")
	if borda == Vector2i(-9999, -9999):
		return
	var unidade: int = j._criar_unidade(0, "guerreiro", borda, 2)
	_ok(unidade > 0, "o guerreiro nasce na casa de borda %s" % str(borda))
	_ok(j.visivel_para(0, borda), "a casa de borda da peca nova esta na visao")
	# A vizinha que sai do mapa é a casa inexistente mais próxima da peça: nem visão nem
	# memória podem respondê-la.
	var vizinha_fora := Vector2i(-9999, -9999)
	for d in MAPA.DIRS:
		var vizinha: Vector2i = borda + d
		if not j.mapa.existe(vizinha):
			vizinha_fora = vizinha
			break
	_ok(vizinha_fora != Vector2i(-9999, -9999)
		and not j.visivel_para(0, vizinha_fora) and not j.explorado_por(0, vizinha_fora),
		"a vizinha %s da casa de borda nao existe e nao entra na visao nem no explorado" % str(vizinha_fora))
	var raio := VISAO.raio_de("guerreiro", j.mapa.nivel(borda))
	var fora_do_mapa := 0
	for casa_bruta in VISAO.alcance(borda, raio):
		var casa: Vector2i = casa_bruta
		if not j.mapa.existe(casa):
			fora_do_mapa += 1
	_ok(fora_do_mapa > 0,
		"o alcance bruto da peca na borda passa do mapa, raio %d, casas fora %d" % [raio, fora_do_mapa])
	# O conjunto bruto do módulo tem casa inexistente; o conjunto do jogo não pode ter nenhuma,
	# e nenhuma casa existente do alcance bruto pode ficar de fora.
	var visiveis: Array = j.tiles_visiveis(0)
	var exploradas: Array = j.tiles_explorados(0)
	var visiveis_conjunto: Dictionary = _conjunto_de(visiveis)
	var brutas: Dictionary = VISAO.visivel(_origens_da_visao(j))
	var brutas_fora := 0
	var faltando := 0
	var inexistente := Vector2i(-9999, -9999)
	for casa_bruta in brutas.keys():
		var casa: Vector2i = casa_bruta
		if not j.mapa.existe(casa):
			brutas_fora += 1
			if inexistente == Vector2i(-9999, -9999):
				inexistente = casa
			continue
		if not visiveis_conjunto.has(casa):
			faltando += 1
	_ok(brutas_fora >= fora_do_mapa and brutas.size() - visiveis.size() == brutas_fora,
		"o filtro tirou do visivel exatamente as %d casas fora do mapa, tirou %d" % [
			brutas_fora, brutas.size() - visiveis.size()])
	var fora_visivel := 0
	var fora_explorado := 0
	for casa_bruta in visiveis:
		if not j.mapa.existe(casa_bruta):
			fora_visivel += 1
	for casa_bruta in exploradas:
		if not j.mapa.existe(casa_bruta):
			fora_explorado += 1
	_ok(fora_visivel == 0, "nenhuma casa inexistente entra em tiles_visiveis, entraram %d" % fora_visivel)
	_ok(fora_explorado == 0, "nenhuma casa inexistente entra em tiles_explorados, entraram %d" % fora_explorado)
	_ok(faltando == 0, "toda casa existente do alcance bruto esta na visao, faltaram %d" % faltando)
	_ok(j.casas_visiveis(0) == visiveis.size(),
		"casas_visiveis conta o conjunto filtrado: %d e %d" % [j.casas_visiveis(0), visiveis.size()])
	_ok(j.casas_exploradas(0) == exploradas.size(),
		"casas_exploradas conta o conjunto filtrado: %d e %d" % [j.casas_exploradas(0), exploradas.size()])
	_ok(inexistente != Vector2i(-9999, -9999)
		and not j.visivel_para(0, inexistente) and not j.explorado_por(0, inexistente),
		"visivel_para e explorado_por respondem falso para a casa %s fora do mapa" % str(inexistente))


# Fatia 12: a prévia de movimento respeita a névoa. A rota do jogador é calculada só com o que ele
# já viu, então o pedaço visível da linha não carrega desvio escolhido em terreno escondido.
func _conferir_nevoa_no_caminho() -> void:
	var j = _novo()
	var u := _unidade_do_jogador(j)
	_ok(not u.is_empty(), "ha unidade do jogador para a prova da rota na nevoa")
	if u.is_empty():
		return
	var origem: Vector2i = u.tile
	var alcance := 1 << 20
	var rotas := 0
	var fora := 0
	var exemplo_fora := ""
	for peca in j.unidades:
		if int(peca.dono) != 0:
			continue
		var de: Vector2i = peca.tile
		for casa_bruta in j.tiles_explorados(0):
			var destino: Vector2i = casa_bruta
			if destino == de or not j.mapa.passavel(destino):
				continue
			var rota: Array = j.caminho(de, destino, alcance, peca)
			if rota.is_empty():
				continue
			rotas += 1
			for passo_bruto in rota:
				if not j.explorado_por(0, passo_bruto):
					fora += 1
					if exemplo_fora == "":
						exemplo_fora = str(passo_bruto)
	_ok(rotas >= 30, "a conferencia de rota na nevoa mediu %d rotas do jogador" % rotas)
	_ok(fora == 0, "nenhuma rota do jogador pisa em casa desconhecida, %d fora (%s)" % [fora, exemplo_fora])
	# O contraste que mostra que a diferença vem do conhecimento, e não do mapa: a mesma peça,
	# com dono que enxerga tudo, acha rota para a casa que o jogador não alcança hoje.
	var vidente: Dictionary = u.duplicate(true)
	vidente.dono = 1
	var escura := Vector2i(-9999, -9999)
	var aberta: Array = []
	for linha in range(j.mapa.altura):
		for coluna in range(j.mapa.largura):
			var casa := Vector2i(coluna, linha)
			if casa == origem or j.explorado_por(0, casa) or not j.mapa.passavel(casa):
				continue
			var rota_vidente: Array = j.caminho(origem, casa, alcance, vidente)
			if rota_vidente.is_empty():
				continue
			escura = casa
			aberta = rota_vidente
			break
		if escura != Vector2i(-9999, -9999):
			break
	_ok(escura != Vector2i(-9999, -9999), "o mapa tem casa passavel fora do explorado do jogador")
	if escura != Vector2i(-9999, -9999):
		var cega: Array = j.caminho(origem, escura, alcance, u)
		_ok(cega.is_empty(), "a rota do jogador para a casa %s na nevoa volta vazia" % str(escura))
		_ok(not aberta.is_empty(),
			"quem enxerga tudo acha a rota para a mesma casa, %d passos" % aberta.size())
	# Mesma informação, mesma conta: quando a rota que enxerga tudo não sai do explorado, o
	# jogador tem de pagar exatamente o mesmo custo. Onde as duas divergem, a economia do que vê
	# tudo é atalho por terreno escondido, e é essa diferença que a fatia 12 tirou da tela.
	var iguais := 0
	var caras := 0
	var economias := 0
	for casa_bruta in j.tiles_explorados(0):
		var destino: Vector2i = casa_bruta
		if destino == origem or not j.mapa.passavel(destino):
			continue
		var rota := j.caminho(origem, destino, alcance, u)
		var rota_vidente := j.caminho(origem, destino, alcance, vidente)
		if rota_vidente.is_empty() or rota.is_empty():
			continue
		var tudo_visto := true
		for passo_bruto in rota_vidente:
			if not j.explorado_por(0, passo_bruto):
				tudo_visto = false
		var custo_jogador := _custo_da_rota(j, u, rota)
		var custo_vidente := _custo_da_rota(j, vidente, rota_vidente)
		if tudo_visto:
			iguais += 1
			if custo_jogador > custo_vidente:
				caras += 1
		elif custo_jogador > custo_vidente:
			economias += 1
	print("rotas na nevoa: %d medidas, %d com tudo visto, %d atalhos do que enxerga tudo" % [
		rotas, iguais, economias])
	_ok(caras == 0, "com o caminho todo explorado o jogador paga o mesmo custo, %d mais caras" % caras)


# A recusa da ordem, e não só o desenho: pedir marcha para casa que o jogador não viu é exploração,
# Marcha para o escuro: pedir destino que o jogador não viu continua aceito, mas o plano para na
# borda do conhecido, e a rota devolvida é toda de casa já vista. A prova mede a prévia, a ordem, a
# rota agendada e o passo seguinte, que abre a névoa e deixa o resto da marcha para o turno.
func _conferir_nevoa_no_destino() -> void:
	var j = _novo()
	var u := _unidade_do_jogador(j)
	if u.is_empty():
		_ok(false, "ha unidade do jogador para a prova da ordem na nevoa")
		return
	var escura := Vector2i(-9999, -9999)
	for linha in range(j.mapa.altura):
		for coluna in range(j.mapa.largura):
			var casa := Vector2i(coluna, linha)
			if j.explorado_por(0, casa) or not j.mapa.passavel(casa):
				continue
			escura = casa
			break
		if escura != Vector2i(-9999, -9999):
			break
	_ok(escura != Vector2i(-9999, -9999), "ha casa desconhecida e passavel para a marcha no escuro")
	if escura == Vector2i(-9999, -9999):
		return
	var previa: Dictionary = j.previsao_de_movimento(int(u.id), escura, 0)
	_ok(bool(previa.get("ok", false)),
		"a previa da ordem para a nevoa e aceita: '%s'" % String(previa.get("motivo", "")))
	_ok(bool(previa.get("parcial", false)) and String(previa.get("motivo", "x")) == "",
		"a previa da nevoa se anuncia parcial e sem motivo de recusa")
	var rota_previa: Array = previa.get("rota", [])
	var fora := 0
	for passo_bruto in rota_previa:
		if not j.explorado_por(0, passo_bruto):
			fora += 1
	_ok(not rota_previa.is_empty() and fora == 0,
		"a rota da previa na nevoa nao pisa em casa desconhecida, %d passos, %d fora" % [
			rota_previa.size(), fora])
	var parada: Vector2i = Vector2i(rota_previa[rota_previa.size() - 1]) if not rota_previa.is_empty() else escura
	_ok(parada != escura and _encosta_no_escuro(j, parada),
		"a rota parcial para na borda do conhecido, na casa %s" % str(parada))
	var antes: Vector2i = Vector2i(u.tile)
	var r: Dictionary = j.executar({"tipo": "mover", "unidade": int(u.id), "destino": escura})
	_ok(bool(r.ok) and bool(r.get("parcial", false)),
		"a ordem de marchar para a nevoa e aceita e volta parcial: '%s'" % String(r.motivo))
	var rota_da_ordem: Array = j.rota_da_unidade(int(u.id))
	var na_rota_fora := 0
	for passo_bruto in rota_da_ordem:
		if not j.explorado_por(0, passo_bruto):
			na_rota_fora += 1
	_ok(na_rota_fora == 0, "a rota agendada da marcha no escuro e toda conhecida, %d fora" % na_rota_fora)
	_ok(Vector2i(j.unidade_por_id(int(u.id)).tile) != antes or rota_da_ordem.size() > 1,
		"a peca saiu do lugar ou ficou com o resto da marcha agendado")
	# Destino que o jogador já viu continua sendo destino inteiro: a fatia não encurtou a marcha
	# normal, só tirou dela o pedaço que dependia de mapa que o jogador não tem.
	var conhecido := Vector2i(-9999, -9999)
	for casa_bruta in j.tiles_explorados(0):
		var destino: Vector2i = casa_bruta
		if destino == Vector2i(j.unidade_por_id(int(u.id)).tile) or not j.mapa.passavel(destino):
			continue
		if j.caminho(Vector2i(j.unidade_por_id(int(u.id)).tile), destino, 1 << 20, u).is_empty():
			continue
		conhecido = destino
		break
	_ok(conhecido != Vector2i(-9999, -9999), "ha destino explorado com rota para a prova do outro lado")
	if conhecido == Vector2i(-9999, -9999):
		return
	var previa_boa: Dictionary = j.previsao_de_movimento(int(u.id), conhecido, 0)
	_ok(bool(previa_boa.get("ok", false)) and not bool(previa_boa.get("parcial", true)),
		"destino explorado nao e parcial: '%s'" % String(previa_boa.get("motivo", "")))
	var rota_boa: Array = previa_boa.get("rota", [])
	_ok(not rota_boa.is_empty() and Vector2i(rota_boa[rota_boa.size() - 1]) == conhecido,
		"a rota do destino explorado termina na casa pedida")
	var soma := 0
	for passo_bruto in rota_boa:
		soma += int(j.custo_do_passo(u, passo_bruto))
	_ok(soma == int(previa_boa.get("custo", -1)),
		"o custo da previa e a soma do custo de cada passo: %d e %d" % [soma, int(previa_boa.get("custo", -1))])


# Casa conhecida que encosta em casa desconhecida: é a borda do que o jogador conhece, e é onde a
# marcha para o escuro tem de parar.
func _encosta_no_escuro(j, casa: Vector2i) -> bool:
	for d in MAPA.DIRS:
		var vizinha: Vector2i = casa + d
		if j.mapa.existe(vizinha) and not j.explorado_por(0, vizinha):
			return true
	return false


# A decisão escrita da névoa continua de pé: o rival enxerga tudo de propósito, então a guarda nova
# não aperta o caminho dele. É esta prova que impede alguém de "consertar" a névoa do rival depois.
func _conferir_rival_planeja_com_mapa_inteiro() -> void:
	var j = _novo()
	var rival := {}
	var escura := Vector2i(-9999, -9999)
	var rota_aberta := []
	for u in j.unidades:
		if int(u.dono) == 0:
			continue
		for linha in range(j.mapa.altura):
			for coluna in range(j.mapa.largura):
				var casa := Vector2i(coluna, linha)
				if j.explorado_por(0, casa) or not j.mapa.passavel(casa):
					continue
				var tentativa: Array = j.caminho(Vector2i(u.tile), casa, 1 << 20, u)
				if tentativa.is_empty():
					continue
				rival = u
				escura = casa
				rota_aberta = tentativa
				break
			if not rival.is_empty():
				break
		if not rival.is_empty():
			break
	_ok(not rival.is_empty() and escura != Vector2i(-9999, -9999),
		"ha peca do rival com rota para casa que o jogador nao explorou")
	if rival.is_empty() or escura == Vector2i(-9999, -9999):
		return
	_ok(j.explorado_por(1, escura) and not j.explorado_por(0, escura),
		"explorado_por vale para o rival e nao vale para o jogador na casa %s" % str(escura))
	_ok(not rota_aberta.is_empty(), "o caminho do rival para essa casa existe, %d passos" % rota_aberta.size())
	var r: Dictionary = j.executar({"tipo": "mover", "unidade": int(rival.id),
		"destino": escura, "jogador": int(rival.dono), "aguardar": true})
	_ok(bool(r.ok), "a ordem do rival para a mesma casa e aceita: '%s'" % String(r.motivo))
	var fora := 0
	for passo_bruto in j.rota_da_unidade(int(rival.id)):
		if not j.explorado_por(0, passo_bruto):
			fora += 1
	_ok(fora > 0, "a rota do rival usa casa que o jogador nao viu, %d casas" % fora)


# Custo da rota do jeito que a regra cobra: passo por passo, com a peça que anda.
func _custo_da_rota(j, unidade: Dictionary, rota: Array) -> int:
	var total := 0
	for passo_bruto in rota:
		total += int(j.custo_do_passo(unidade, passo_bruto))
	return total


func _conferir_ataque_fora_de_vista() -> void:
	# Atacar depende de ver, e a recusa nova vem depois das recusas de sempre. A visão de cada
	# unidade cobre o alcance de ataque dela, então a recusa só aparece para quem atira mais
	# longe do que enxerga: no catálogo só a artilharia (alcance 3, raio 2 no chão). A prova
	# mede o catálogo, arma o cenário com ela e confere a recusa, a prioridade e a aceitação.
	var j = _novo()
	var cegas := []
	for tipo_bruto in j.catalogo_unidades.keys():
		var tipo := String(tipo_bruto)
		var alcance := int(j.catalogo_unidades[tipo].get("alcance", 1))
		var cobre := true
		for nivel in range(0, MAPA.NIVEL_MAX + 1):
			if VISAO.raio_de(tipo, nivel) < alcance:
				cobre = false
		if not cobre:
			cegas.append(tipo)
	_ok(cegas.size() == 1 and String(cegas[0]) == "artilharia",
		"so a artilharia atira mais longe do que enxerga, veio %s" % str(cegas))
	# Guerreiro e arqueiro são os tipos que o pedido nomeia: em nenhum relevo o raio de visão
	# deles fica menor que o alcance de ataque, então um alvo dentro do alcance é sempre visto
	# e a recusa nova não os alcança. A conta é no catálogo, tipo por tipo.
	var curto_cobre := true
	for tipo in ["guerreiro", "arqueiro"]:
		var alcance := int(j.catalogo_unidades[tipo].get("alcance", 1))
		for nivel in range(0, MAPA.NIVEL_MAX + 1):
			if VISAO.raio_de(tipo, nivel) < alcance:
				curto_cobre = false
	_ok(curto_cobre,
		"guerreiro e arqueiro enxergam todo o alcance de ataque em qualquer relevo")
	_ok(int(j.catalogo_unidades["artilharia"].get("alcance", 0)) == 3
		and VISAO.raio_de("artilharia", 0) == 2,
		"a artilharia atira a 3 casas e enxerga a 2 no chao")
	# O cenário é varrido no mapa: alvo longe das peças, posto que vê o alvo a duas casas,
	# posto que não vê a três casas no chão e posto vizinho do segundo que vê de novo.
	var cenario := _cenario_fora_de_vista(j)
	_ok(not cenario.is_empty(), "ha cenario de alvo explorado, fora da vista e dentro do alcance")
	if cenario.is_empty():
		return
	var alvo: Vector2i = cenario["alvo"]
	var perto: Vector2i = cenario["perto"]
	var longe: Vector2i = cenario["longe"]
	var volta: Vector2i = cenario["volta"]
	var artilharia: int = j._criar_unidade(0, "artilharia", perto, 2)
	_ok(j.visivel_para(0, alvo) and j.explorado_por(0, alvo),
		"a artilharia no primeiro posto enxerga o alvo a %d casas" % _distancia_hex(perto, alvo))
	var recuo: Dictionary = j.executar({"tipo": "mover", "unidade": artilharia, "destino": longe})
	_ok(bool(recuo.ok), "a artilharia vai para a casa de onde nao ve o alvo: " + String(recuo.motivo))
	if not bool(recuo.ok):
		return
	_ok(j.explorado_por(0, alvo) and not j.visivel_para(0, alvo),
		"o alvo continua explorado e sai da visao a %d casas do atirador" % _distancia_hex(longe, alvo))
	var rival: int = j._criar_unidade(1, "guerreiro", alvo, 2)
	_ok(rival > 0 and not j.visivel_para(0, alvo),
		"o rival plantado no alvo nao entra na visao do jogador")
	_ok(int(j.unidade_por_id(rival).dono) == 1
		and _distancia_hex(longe, alvo) <= int(j.unidade_por_id(artilharia).alcance),
		"o alvo e inimigo e esta dentro do alcance da artilharia")
	# A recusa nova vem depois de "sem movimento": repor o movimento isola a vista, que é o
	# que esta prova mede. Sem isso o motivo medido seria outro.
	j.unidade_por_id(artilharia).movimentos = int(j.unidade_por_id(artilharia).movimentos_max)
	var ataque := {"tipo": "atacar", "unidade": artilharia, "alvo": alvo}
	var recusa: Dictionary = j.executar(ataque)
	_ok(not bool(recusa.ok) and String(recusa.motivo) == "alvo fora de vista",
		"o ataque ao alvo fora de vista e recusado com o motivo novo: ok=%s motivo=%s" % [
			str(recusa.ok), String(recusa.motivo)])
	# Prioridade: alvo fora de alcance e também fora de vista responde pelo motivo antigo.
	var fora := _casa_livre_fora_de_vista(j, longe, int(j.unidade_por_id(artilharia).alcance) + 1)
	_ok(fora != Vector2i(-9999, -9999),
		"ha casa livre fora de alcance e fora de vista para a prioridade dos motivos")
	if fora != Vector2i(-9999, -9999):
		j._criar_unidade(1, "guerreiro", fora, 0)
		j.unidade_por_id(artilharia).movimentos = int(j.unidade_por_id(artilharia).movimentos_max)
		var antigo: Dictionary = j.executar({"tipo": "atacar", "unidade": artilharia, "alvo": fora})
		_ok(not bool(antigo.ok) and String(antigo.motivo) == "alvo fora de alcance",
			"alvo fora de alcance e tambem fora de vista responde pelo motivo antigo, veio %s" % String(antigo.motivo))
	j.unidade_por_id(artilharia).movimentos = int(j.unidade_por_id(artilharia).movimentos_max)
	var aproxima: Dictionary = j.executar({"tipo": "mover", "unidade": artilharia, "destino": volta})
	_ok(bool(aproxima.ok), "a artilharia se aproxima do alvo: " + String(aproxima.motivo))
	if not bool(aproxima.ok):
		return
	_ok(j.visivel_para(0, alvo),
		"com a artilharia a %d casas o alvo entra na visao" % _distancia_hex(volta, alvo))
	_ok(_distancia_hex(volta, alvo) <= int(j.unidade_por_id(artilharia).alcance),
		"o alvo continua dentro do alcance depois da aproximacao")
	j.unidade_por_id(artilharia).movimentos = int(j.unidade_por_id(artilharia).movimentos_max)
	var aceito: Dictionary = j.executar(ataque)
	_ok(bool(aceito.ok), "o mesmo comando de ataque e aceito com o alvo na visao: " + String(aceito.motivo))


func _conferir_ataque_rival_sem_nevoa() -> void:
	# A névoa é só do jogador: o rival responde visível para qualquer casa. O cenário pedido
	# não existe no modelo, porque toda peça do jogador é origem da visão dele, então a casa
	# dela está sempre visível. A prova mede as duas coisas e mede o ataque do rival aceito.
	var j = _novo()
	var escondida := _casa_vazia_longe(j, _casas_das_pecas(j), 8)
	_ok(escondida != Vector2i(-9999, -9999), "ha casa longe das pecas para a prova do rival")
	if escondida == Vector2i(-9999, -9999):
		return
	_ok(not j.visivel_para(0, escondida) and not j.explorado_por(0, escondida),
		"a casa escolhida esta fora da visao e do explorado do jogador")
	_ok(j.visivel_para(1, escondida), "o rival responde visivel para a casa que o jogador nunca viu")
	var pecas_visiveis := true
	for u in j.unidades:
		if int(u.dono) != 0:
			continue
		if not j.visivel_para(0, u.tile):
			pecas_visiveis = false
	_ok(pecas_visiveis, "toda peca do jogador esta na visao do proprio jogador")
	# A peça do jogador plantada na casa antes escondida já nasce visível para ele; mesmo
	# assim o rival ataca a casa dela, porque a regra nova não olha a névoa do rival.
	var alvo: int = j._criar_unidade(0, "guerreiro", escondida, 2)
	_ok(alvo > 0 and j.visivel_para(0, escondida),
		"a peca do jogador criada na casa antes escondida ja nasce visivel para ele")
	var atacante_em := _vizinha_do_centro(j, escondida)
	_ok(atacante_em != Vector2i(-9999, -9999), "ha vizinha livre para o atacante do rival")
	if atacante_em == Vector2i(-9999, -9999):
		return
	var atacante: int = j._criar_unidade(1, "guerreiro", atacante_em, 2)
	_ok(j.visivel_para(1, escondida), "o rival ve a casa do alvo, a nevoa e so do jogador")
	var ataque: Dictionary = j.executar({"tipo": "atacar", "unidade": atacante, "alvo": escondida, "jogador": 1})
	_ok(bool(ataque.ok), "o ataque do rival contra a unidade do jogador e aceito: " + String(ataque.motivo))


func _conferir_unidade_nova_visao() -> void:
	# _criar_unidade roda fora do turno (produção e cenário): a peça nova precisa ser origem de
	# visão na hora, sem virada de turno no meio e sem apagar o que já estava aberto.
	var j = _novo()
	var casa := _casa_vazia_longe(j, _casas_das_pecas(j), 8)
	_ok(casa != Vector2i(-9999, -9999), "ha casa vazia e longe das pecas para a unidade nova")
	if casa == Vector2i(-9999, -9999):
		return
	_ok(not j.visivel_para(0, casa) and not j.explorado_por(0, casa),
		"a casa escolhida esta fora da visao e do explorado antes da criacao")
	var turno_antes: int = j.turno
	var visiveis_antes: Array = j.tiles_visiveis(0)
	var exploradas_antes: Array = j.tiles_explorados(0)
	var unidade: int = j._criar_unidade(0, "guerreiro", casa, 2)
	_ok(unidade > 0, "a unidade do jogador e criada na casa escolhida")
	_ok(j.turno == turno_antes, "a visao nova nao veio de virada de turno, o turno continua %d" % j.turno)
	_ok(j.visivel_para(0, casa), "a casa da unidade nova esta na visao na hora da criacao")
	_ok(j.tiles_visiveis(0).has(casa), "a casa da unidade nova entra em tiles_visiveis sem turno no meio")
	_ok(j.explorado_por(0, casa) and j.tiles_explorados(0).has(casa),
		"a casa da unidade nova entra no explorado na hora da criacao")
	_ok(j.tiles_visiveis(0).size() > visiveis_antes.size(),
		"a visao cresceu com a unidade nova: %d para %d" % [visiveis_antes.size(), j.tiles_visiveis(0).size()])
	_ok(j.tiles_explorados(0).size() > exploradas_antes.size(),
		"o explorado cresceu com a unidade nova: %d para %d" % [exploradas_antes.size(), j.tiles_explorados(0).size()])
	_ok(_contem_todas(j.tiles_visiveis(0), visiveis_antes), "a unidade nova nao apaga casa que ja estava na visao")
	_ok(_contem_todas(j.tiles_explorados(0), exploradas_antes), "a unidade nova nao apaga casa que ja estava no explorado")
	# A conta do módulo, casa por casa: o raio da peça nova no relevo onde ela nasceu abre
	# inteiro no mesmo instante, e o alcance bruto dela passa do mapa sem sujar o conjunto.
	var raio := VISAO.raio_de("guerreiro", j.mapa.nivel(casa))
	var faltando := 0
	for casa_bruta in VISAO.alcance(casa, raio):
		var vizinha: Vector2i = casa_bruta
		if j.mapa.existe(vizinha) and not j.visivel_para(0, vizinha):
			faltando += 1
	_ok(faltando == 0,
		"o alcance inteiro da unidade nova entra na visao na hora, raio %d, faltaram %d" % [raio, faltando])


# ------------------------------------------------------------------ partida nova

# Os três tamanhos da tela de partida nova, na ordem em que ela oferece.
const TAMANHOS_DA_TELA := ["pequeno", "normal", "grande"]
# Semente própria das provas desta fase. As provas antigas não usam este número, então o
# bloco novo mede o modelo da fase 16 sem mexer no resultado de nenhuma prova anterior.
const SEMENTE_PARTIDA_NOVA := 20261203
# Sementes de endurecimento dos inícios: a semente decide o terreno, e o mapa pequeno é onde
# dois inícios correm risco de nascer perto. O contrato pede pelo menos 6 casas em qualquer uma.
const SEMENTES_DE_INICIO := [20261203, 20261204, 20261205, 20261206, 1234, 0, -7]
# Semente da prova de partida longa, a mesma de tools/teste_partida.gd: foi nesse mapa grande
# que a IA do rival repetia ordem de movimento recusada, então a prova da rota também passa nele.
const SEMENTE_DA_PARTIDA := 20261129


# Inícios reais da partida: a casa de cada colono é a casa que `_inicios` devolveu. A lista
# percorre todos os donos, e não só os dois de antes: numa partida de seis, cada um tem de
# ter inícios distintos a seis casas dos outros.
func _inicios_da_partida(j) -> Array:
	var saida := []
	for dono in range(j.numero_de_donos()):
		var casa := Vector2i(-9999, -9999)
		for u in j.unidades:
			if int(u.dono) == dono and String(u.tipo) == "colono":
				casa = u.tile
				break
		saida.append(casa)
	return saida


# A fórmula de distância do contrato, escrita como o contrato pede:
# int((|dq| + |dr| + |dq + dr|) / 2), com dq := b.x - a.x e dr := b.y - a.y.
func _distancia_da_formula(a: Vector2i, b: Vector2i) -> int:
	var dq := b.x - a.x
	var dr := b.y - a.y
	return int((absi(dq) + absi(dr) + absi(dq + dr)) / 2)


# Requisito 1: `iniciar` aceita os três tamanhos e o mapa nasce com a largura e a altura pedidas.
func _conferir_tamanhos_de_mapa() -> void:
	for nome in TAMANHOS_DA_TELA:
		var alvo: Vector2i = JOGO.TAMANHOS_DE_MAPA[nome]
		var j = JOGO.new()
		var ok: bool = j.iniciar(SEMENTE_PARTIDA_NOVA, alvo.x, alvo.y)
		_ok(ok, "iniciar devolve true no tamanho %s %dx%d" % [nome, alvo.x, alvo.y])
		_ok(int(j.mapa.largura) == alvo.x and int(j.mapa.altura) == alvo.y,
			"o mapa %s tem %dx%d, veio %dx%d" % [nome, alvo.x, alvo.y, int(j.mapa.largura), int(j.mapa.altura)])
		# Quatro peças: colono e guerreiro de cada lado. Peça em casa inválida ou duas peças
		# na mesma casa quebram o primeiro clique da partida em qualquer tamanho. A guarnição de
		# cidade-estado (dono negativo, C7) não entra na conta: ela é do mapa, não de um povo.
		var pecas := 0
		for u in j.unidades:
			if int(u.dono) >= 0:
				pecas += 1
		_ok(pecas == 4, "o mapa %s nasce com quatro peças, vieram %d" % [nome, pecas])
		var casas_validas := true
		var casas_distintas := true
		var ocupadas := {}
		for u in j.unidades:
			if not j.mapa.passavel(u.tile):
				casas_validas = false
			if ocupadas.has(u.tile):
				casas_distintas = false
			ocupadas[u.tile] = true
		_ok(casas_validas, "toda peça inicial do mapa %s nasce em casa passável" % nome)
		_ok(casas_distintas, "nenhuma peça inicial do mapa %s nasce na casa de outra" % nome)


# Requisito 2: dois inícios distintos, passáveis e a pelo menos 6 casas de distância.
# Endurecido em SEMENTES_DE_INICIO, porque o tamanho novo muda o terreno de cada semente.
func _conferir_inicios_dos_tamanhos() -> void:
	for nome in TAMANHOS_DA_TELA:
		var alvo: Vector2i = JOGO.TAMANHOS_DE_MAPA[nome]
		var j = JOGO.new()
		var ok: bool = j.iniciar(SEMENTE_PARTIDA_NOVA, alvo.x, alvo.y)
		_ok(ok, "iniciar para medir os inícios do mapa %s" % nome)
		var inicios := _inicios_da_partida(j)
		var achou := inicios.size() == 2
		for casa_bruta in inicios:
			var casa: Vector2i = casa_bruta
			if casa == Vector2i(-9999, -9999):
				achou = false
		_ok(achou, "o mapa %s tem os dois inícios, vieram %s" % [nome, str(inicios)])
		if not achou:
			continue
		var a: Vector2i = inicios[0]
		var b: Vector2i = inicios[1]
		_ok(a != b, "os dois inícios do mapa %s são casas diferentes" % nome)
		_ok(j.mapa.passavel(a) and j.mapa.passavel(b),
			"os dois inícios do mapa %s são passáveis, %s e %s" % [nome, str(a), str(b)])
		var d := _distancia_da_formula(a, b)
		var minimo := int(JOGO.DISTANCIA_MINIMA_DOS_INICIOS)
		_ok(d >= minimo, "os inícios do mapa %s ficam a %d casas, mínimo %d" % [nome, d, minimo])
		# A conta do contrato e a max(|dq|, |dr|, |dq + dr|) que o projeto já usa são a mesma.
		_ok(d == _distancia_hex(a, b),
			"a fórmula do contrato bate com a distância do projeto no mapa %s" % nome)

		var menor := 999
		var todas_boas := true
		for semente in SEMENTES_DE_INICIO:
			var k = JOGO.new()
			if not k.iniciar(int(semente), alvo.x, alvo.y):
				todas_boas = false
				continue
			var par := _inicios_da_partida(k)
			if par.size() != 2 or par[0] == Vector2i(-9999, -9999) or par[1] == Vector2i(-9999, -9999):
				todas_boas = false
				continue
			var casa_a: Vector2i = par[0]
			var casa_b: Vector2i = par[1]
			var dk := _distancia_da_formula(casa_a, casa_b)
			menor = mini(menor, dk)
			if casa_a == casa_b or not k.mapa.passavel(casa_a) or not k.mapa.passavel(casa_b) or dk < minimo:
				todas_boas = false
		_ok(todas_boas, "os inícios do mapa %s ficam a %d casas ou mais em %d sementes, menor %d" % [
			nome, minimo, SEMENTES_DE_INICIO.size(), menor])


# Requisito 3: povo e líder são duas escolhas. O catálogo oferece oito NAÇÕES, cada uma com os
# líderes dela, e o pedido de nação escolhe o povo e o líder padrão; o pedido de líder escolhe a
# nação dele. Antes desta fase a lista vinha indexada por líder, com um líder por povo: a prova
# de oito itens continua valendo, agora com oito nações e dezesseis líderes.
func _conferir_lider_pedido() -> void:
	var base = JOGO.new()
	_ok(base.iniciar(SEMENTE_PARTIDA_NOVA, 34, 24), "iniciar para ler a lista de povos")
	var lista: Array = base.povos_para_escolha()
	_ok(lista.size() == 8, "o catálogo oferece oito povos para escolha, veio %d" % lista.size())
	_ok(base.lideres_para_escolha_ids().size() == lista.size(),
		"a lista de ids tem o mesmo tamanho da lista de povos")
	var ordenada := true
	var anterior := ""
	for item in lista:
		var id := String(item.get("id", ""))
		if anterior != "" and id <= anterior:
			ordenada = false
		anterior = id
	_ok(ordenada, "a lista de povos vem em ordem de id")
	var total_de_lideres := 0
	for item in lista:
		var nacao := String(item.get("id", ""))
		var nome_esperado := String(item.get("nome", ""))
		var lideres_da_lista: Array = item.get("lideres", [])
		total_de_lideres += lideres_da_lista.size()
		_ok(not lideres_da_lista.is_empty(),
			"o povo %s oferece pelo menos um líder" % nacao)
		if lideres_da_lista.is_empty():
			continue
		var primeiro: Dictionary = lideres_da_lista[0]
		for bruto_lider in lideres_da_lista:
			var l: Dictionary = bruto_lider
			_ok(String(base.povo_do_lider(String(l.get("id", "")))) == nacao,
				"o líder %s da lista do povo %s é mesmo dessa nação" % [String(l.get("id", "")), nacao])
		# Pedido de NAÇÃO: escolhe o povo e, sem pedido de líder, o líder padrão dele. O outro
		# lado é sorteado pela semente e nunca é o mesmo povo, senão nasceriam dois iguais.
		var j = JOGO.new()
		var ok: bool = j.iniciar(SEMENTE_PARTIDA_NOVA, 34, 24, {"povo_jogador": nacao})
		_ok(ok, "iniciar com o povo %s devolve true" % nacao)
		_ok(String(j.povo_jogador) == nacao,
			"o povo pedido %s é o do jogador, veio \"%s\"" % [nacao, String(j.povo_jogador)])
		_ok(String(j.lider_jogador) == String(primeiro.get("id", "")),
			"sem pedido de líder, o povo %s joga com o líder padrão %s, veio \"%s\"" % [
				nacao, String(primeiro.get("id", "")), String(j.lider_jogador)])
		_ok(String(j.povo_do_dono(1)) != nacao,
			"o outro povo não repete o povo do jogador %s, veio \"%s\"" % [
				nacao, String(j.povo_do_dono(1))])
		_ok(j.nome_do_povo(nacao) == nome_esperado,
			"o nome do povo %s é \"%s\", veio \"%s\"" % [nacao, nome_esperado, j.nome_do_povo(nacao)])
		_ok(String(j.jogador(0).get("nome", "")) == nome_esperado,
			"o jogador 0 se chama \"%s\", veio \"%s\"" % [
				nome_esperado, String(j.jogador(0).get("nome", ""))])
		var do_lider: Dictionary = base.lideres.get(String(j.lider_jogador), {})
		_ok(j.titulo_do_dono(0) != "" and j.titulo_do_dono(0) == String(do_lider.get("titulo", "")),
			"o título do dono 0 é o do líder %s, veio \"%s\"" % [
				String(j.lider_jogador), j.titulo_do_dono(0)])
		# A escolha chega na diplomacia pelo estado, não pelo texto do primeiro turno: quem é o
		# outro povo é descoberta do mapa, e o evento de início não pode entregar o nome.
		_ok(j.contatos.is_empty(),
			"no primeiro turno o jogador ainda não encontrou ninguém, contatos veio \"%s\"" % str(j.contatos))
		_ok(not _tem_evento(j, "diplomacia", j.nome_do_povo(j.povo_do_dono(1))),
			"o evento de início não anuncia o outro povo (%s)" % j.nome_do_povo(j.povo_do_dono(1)))
		# A abertura não publica aviso de diplomacia nenhum: o "há outro povo no mapa" virou uma
		# linha do rodapé do cartão do tutorial, que é onde o jogador lê os primeiros passos. A
		# prova conta os eventos do tipo em vez de procurar um trecho, porque texto ausente por
		# mudança de redação e texto que nunca existiu dariam o mesmo resultado.
		var avisos_de_diplomacia := 0
		for e in j.eventos:
			var evento: Dictionary = e
			if String(evento.get("tipo", "")) == "diplomacia":
				avisos_de_diplomacia += 1
		_ok(avisos_de_diplomacia == 0,
			"a abertura não publica aviso de diplomacia, publicou %d" % avisos_de_diplomacia)
		_ok(String(j.relacao.get("lider", "")) == String(j.lider_atual),
			"a relação da partida nasce com o outro povo, veio \"%s\"" % String(j.relacao.get("lider", "")))
		# Pedido de LÍDER: escolhe a nação dele, e é o caminho da tela quando o jogador troca o
		# líder mantendo a nação.
		var id_lider := String(primeiro.get("id", ""))
		var k = JOGO.new()
		var ok_lider: bool = k.iniciar(SEMENTE_PARTIDA_NOVA, 34, 24, {"lider": id_lider})
		_ok(ok_lider, "iniciar com o líder %s devolve true" % id_lider)
		_ok(String(k.povo_jogador) == nacao and String(k.lider_jogador) == id_lider,
			"o líder pedido %s joga pela nação %s, veio líder \"%s\" e nação \"%s\"" % [
				id_lider, nacao, String(k.lider_jogador), String(k.povo_jogador)])
	_ok(total_de_lideres == 16,
		"as oito nações somam os dezesseis líderes do catálogo, vieram %d" % total_de_lideres)


# Requisito 4: id inválido e config vazia caem no sorteio pela semente, com o mesmo resultado
# da chamada antiga de três argumentos. A partir desta fase o sorteio devolve NAÇÃO, e o líder
# dela é o padrão: `lider_atual` deixou de ser o id sorteado e virou o líder do dono 1.
func _conferir_lider_sorteado() -> void:
	var base = JOGO.new()
	var ok_base: bool = base.iniciar(SEMENTE_PARTIDA_NOVA, 34, 24)
	_ok(ok_base, "iniciar com três argumentos para o sorteio do líder")
	var ids: Array = base.lideres_para_escolha_ids()
	var nacao_sorteada := String(ids[absi(SEMENTE_PARTIDA_NOVA) % ids.size()])
	_ok(String(base.povo_do_dono(1)) == nacao_sorteada,
		"a chamada de três argumentos sorteia a nação pela semente, veio \"%s\" e esperava \"%s\"" % [
			String(base.povo_do_dono(1)), nacao_sorteada])
	_ok(base.numero_de_donos() == 2 and base.oponentes.size() == 1
		and String(base.oponentes[0]) == nacao_sorteada,
		"sem pedido a partida tem dois donos e um oponente, veio %d donos e %s" % [
			base.numero_de_donos(), str(base.oponentes)])
	# O líder do dono 1 é o padrão da nação sorteada, na ordem do arquivo de líderes.
	var da_nacao: Array = base.lideres_da_nacao(nacao_sorteada)
	_ok(not da_nacao.is_empty() and String(base.lider_atual) == String(da_nacao[0].get("id", "")),
		"o líder sorteado é o padrão da nação %s, veio \"%s\"" % [nacao_sorteada, String(base.lider_atual)])
	_ok(String(base.povo_do_lider(String(base.lider_atual))) == nacao_sorteada,
		"o líder do dono 1 pertence à nação sorteada %s" % nacao_sorteada)
	_ok(String(base.lider_atual) == String(base.lider_do_dono(1)),
		"lider_atual e lider_do_dono(1) são o mesmo líder depois do sorteio")
	# Sem pedido, o povo do jogador é o vizinho do sorteado na lista: ninguém joga contra si.
	var vizinho := String(ids[(absi(SEMENTE_PARTIDA_NOVA) + 1) % ids.size()])
	_ok(String(base.povo_jogador) == vizinho,
		"sem pedido o povo do jogador é o vizinho do sorteado, veio \"%s\" e esperava \"%s\"" % [
			String(base.povo_jogador), vizinho])
	_ok(String(base.povo_jogador) != String(base.povo_do_dono(1)),
		"o povo do jogador e o outro povo nunca são o mesmo")
	_ok(String(base.relacao.get("lider", "")) == String(base.lider_atual),
		"a relação do dono 1 é a mesma que lider_atual")

	var invalido = JOGO.new()
	var ok_invalido: bool = invalido.iniciar(SEMENTE_PARTIDA_NOVA, 34, 24, {"lider": "nao_existe"})
	_ok(ok_invalido, "iniciar com líder inexistente ainda começa a partida")
	_ok(String(invalido.lider_atual) == String(base.lider_atual),
		"líder inexistente cai no sorteio, veio \"%s\" e o sorteio deu \"%s\"" % [
			String(invalido.lider_atual), String(base.lider_atual)])
	_ok(invalido.assinatura() == base.assinatura(),
		"líder inexistente produz a mesma partida da chamada de três argumentos")

	var vazio = JOGO.new()
	var ok_vazio: bool = vazio.iniciar(SEMENTE_PARTIDA_NOVA, 34, 24, {})
	_ok(ok_vazio, "iniciar com configuração vazia ainda começa a partida")
	_ok(String(vazio.lider_atual) == String(base.lider_atual),
		"configuração vazia cai no sorteio, veio \"%s\" e o sorteio deu \"%s\"" % [
			String(vazio.lider_atual), String(base.lider_atual)])
	_ok(vazio.assinatura() == base.assinatura(),
		"configuração vazia produz a mesma partida da chamada de três argumentos")

	# Os dois pedidos juntos só valem quando o líder é da nação pedida. Brigando, a nação vence:
	# é a escolha primária da tela, e arquivo salvo com líder de outra nação não pode trocar o
	# povo do jogador pelas costas.
	var brigando = JOGO.new()
	var outra_nacao := String(ids[1]) if String(ids[1]) != String(ids[0]) else String(ids[2])
	var lista_outra: Array = base.lideres_da_nacao(outra_nacao)
	var lider_de_outra := ""
	if not lista_outra.is_empty():
		lider_de_outra = String(lista_outra[0].get("id", ""))
	var ok_briga: bool = brigando.iniciar(SEMENTE_PARTIDA_NOVA, 34, 24,
		{"povo_jogador": String(ids[0]), "lider": lider_de_outra})
	_ok(ok_briga and lider_de_outra != "" and String(brigando.povo_jogador) == String(ids[0]),
		"líder de outra nação não troca a nação pedida, veio \"%s\"" % String(brigando.povo_jogador))
	var padrao_da_pedida: Array = brigando.lideres_da_nacao(String(ids[0]))
	_ok(not padrao_da_pedida.is_empty()
		and String(brigando.lider_jogador) == String(padrao_da_pedida[0].get("id", "")),
		"líder que briga com a nação cai no líder padrão dela, veio \"%s\"" % String(brigando.lider_jogador))

	# Semente negativa também é sorteio: a conta do projeto usa absi, e o mapa e o povo têm
	# de sair da mesma semente com o sinal trocado de propósito.
	var negativa = JOGO.new()
	var ok_negativa: bool = negativa.iniciar(-SEMENTE_PARTIDA_NOVA, 34, 24)
	_ok(ok_negativa, "iniciar com semente negativa devolve true")
	var esperado_negativa := String(ids[absi(-SEMENTE_PARTIDA_NOVA) % ids.size()])
	_ok(String(negativa.povo_do_dono(1)) == esperado_negativa,
		"semente negativa sorteia pelo valor absoluto, veio \"%s\" e esperava \"%s\"" % [
			String(negativa.povo_do_dono(1)), esperado_negativa])

	# Recomeço no mesmo objeto, que é o que a tecla R faz: a configuração de cada chamada vale
	# só para ela, e povo pedido numa chamada não pode grudar na chamada seguinte.
	var reuso = JOGO.new()
	_ok(reuso.iniciar(SEMENTE_PARTIDA_NOVA, 34, 24, {"povo_jogador": String(ids[0])}),
		"iniciar com povo pedido prepara o teste de recomeço")
	_ok(reuso.iniciar(SEMENTE_PARTIDA_NOVA, 34, 24), "recomeçar no mesmo objeto devolve true")
	_ok(String(reuso.povo_do_dono(1)) == nacao_sorteada,
		"recomeçar sem configuração volta ao sorteio, veio \"%s\" e esperava \"%s\"" % [
			String(reuso.povo_do_dono(1)), nacao_sorteada])
	_ok(reuso.assinatura() == base.assinatura(),
		"recomeçar no mesmo objeto produz a mesma partida de um objeto novo")
	var outro := String(ids[ids.size() - 1])
	_ok(reuso.iniciar(SEMENTE_PARTIDA_NOVA, 34, 24, {"povo_jogador": outro}),
		"trocar de povo no mesmo objeto devolve true")
	_ok(String(reuso.povo_jogador) == outro,
		"a configuração mais nova vence a anterior, veio \"%s\" e esperava \"%s\"" % [
			String(reuso.povo_jogador), outro])


# Requisito 6: mais donos por mapa. O teto sai da área (4 no pequeno, 6 no normal e no grande),
# e o pedido de 3 a 5 oponentes vira uma partida de 4 a 6 donos com inícios distintos a seis
# casas. O pedido acima do teto é recusado antes de apagar a partida anterior: a tela não pode
# pedir seis donos num mapa que não cabe.
func _conferir_donos_do_mapa() -> void:
	_ok(JOGO.MAX_JOGADORES == 6, "o contrato permite até seis donos, veio %d" % JOGO.MAX_JOGADORES)
	var tetos := {"pequeno": 4, "normal": 6, "grande": 6}
	for nome in TAMANHOS_DA_TELA:
		var t: Vector2i = JOGO.TAMANHOS_DE_MAPA[nome]
		var teto: int = JOGO.maximo_de_donos(t.x, t.y)
		_ok(teto == int(tetos[nome]),
			"o teto de donos do mapa %s %dx%d é %d, veio %d" % [nome, t.x, t.y, int(tetos[nome]), teto])
	_ok(JOGO.maximo_de_donos(12, 10) == 4,
		"o mapa mínimo 12x10 aceita quatro donos, veio %d" % JOGO.maximo_de_donos(12, 10))

	# Seis donos no mapa normal, com a lista de oponentes mandando nos nomes e na ordem.
	var normal: Vector2i = JOGO.TAMANHOS_DE_MAPA["normal"]
	var pedidos := ["roma", "maias", "estados_unidos", "portugal", "india"]
	var j = JOGO.new()
	var ok: bool = j.iniciar(SEMENTE_PARTIDA_NOVA, normal.x, normal.y, {"oponentes": pedidos})
	_ok(ok, "iniciar com cinco oponentes nomeados devolve true no mapa normal")
	_ok(j.numero_de_donos() == 6, "a partida tem seis donos, veio %d" % j.numero_de_donos())
	_ok(j.donos() == [0, 1, 2, 3, 4, 5], "os donos são 0 a 5, veio %s" % str(j.donos()))
	_ok(str(j.oponentes) == str(pedidos),
		"os oponentes são os cinco pedidos, na ordem pedida, veio %s" % str(j.oponentes))
	_ok(String(j.povo_jogador) != "" and not pedidos.has(String(j.povo_jogador)),
		"o povo do jogador fica fora da lista de oponentes, veio \"%s\"" % String(j.povo_jogador))
	_ok(String(j.povo_do_dono(1)) == "roma" and String(j.povo_do_dono(5)) == "india",
		"o oponente do dono 1 é roma e o do dono 5 é india, veio \"%s\" e \"%s\"" % [
			String(j.povo_do_dono(1)), String(j.povo_do_dono(5))])
	var nacos := {}
	var lideres_da_partida := {}
	var nomes := {}
	for dono in range(j.numero_de_donos()):
		nacos[String(j.povo_do_dono(dono))] = true
		lideres_da_partida[String(j.lider_do_dono(dono))] = true
		nomes[j.nome_do_dono(dono)] = true
		_ok(j.titulo_do_dono(dono) != "",
			"o dono %d tem título de líder, veio \"%s\"" % [dono, j.titulo_do_dono(dono)])
		# Só o dono 0 não tem relação: não se negocia consigo mesmo. Os outros cinco têm, e é
		# essa relação que a diplomacia por dono lê.
		_ok(j.relacao_com(dono).is_empty() == (dono == 0),
			"o dono %d tem relação de diplomacia própria" % dono)
		if dono > 0:
			_ok(String(j.relacao_com(dono).get("lider", "")) == String(j.lider_do_dono(dono)),
				"a relação do dono %d nasce com o líder dele, veio \"%s\"" % [
					dono, String(j.relacao_com(dono).get("lider", ""))])
	_ok(nacos.size() == 6, "as seis nações da partida são distintas, vieram %d" % nacos.size())
	_ok(lideres_da_partida.size() == 6,
		"os seis líderes da partida são distintos, vieram %d" % lideres_da_partida.size())
	_ok(nomes.size() == 6, "os seis nomes escritos na tela são distintos, vieram %d" % nomes.size())
	_ok(String(j.relacao.get("lider", "")) == String(j.lider_atual),
		"a relação do dono 1 continua sendo o campo `relacao` de sempre")

	var inicios := _inicios_da_partida(j)
	var achou := inicios.size() == 6
	for casa_bruta in inicios:
		var casa: Vector2i = casa_bruta
		if casa == Vector2i(-9999, -9999):
			achou = false
	_ok(achou, "cada um dos seis donos tem colono no mapa, vieram %s" % str(inicios))
	if achou:
		var menor := 999
		var casas := {}
		var passaveis := true
		for i in range(inicios.size()):
			var casa_do_inicio := Vector2i(inicios[i])
			passaveis = passaveis and j.mapa.passavel(casa_do_inicio)
			casas[casa_do_inicio] = true
			for k in range(i + 1, inicios.size()):
				menor = mini(menor, _distancia_da_formula(casa_do_inicio, Vector2i(inicios[k])))
		_ok(casas.size() == 6, "os seis inícios são casas distintas, vieram %d" % casas.size())
		_ok(passaveis, "os seis inícios nascem em casa passável")
		_ok(menor >= 6, "os seis inícios ficam a %d casas um do outro, mínimo 6" % menor)
		# A guarnição de cidade-estado (dono negativo) fica de fora: a prova é das peças dos seis
		# povos, e o C7 acrescenta oito peças que não pertencem a nenhum deles.
		var pecas_dos_povos := 0
		for u in j.unidades:
			if int(u.dono) >= 0:
				pecas_dos_povos += 1
		_ok(pecas_dos_povos == 12,
			"cada um dos seis donos nasce com colono e guerreiro, peças: %d" % pecas_dos_povos)

	# Todos os donos da IA jogam: cada um tem colono e guerreiro no turno 1, e a IA funda com o
	# colono. A ordem de cada dono sai com o `jogador` dele, e o dono 0 nunca aparece.
	var aplicados: Array = j.jogar_rival()
	var com_ordem := {}
	var fundou_por_dono := {}
	for cmd in aplicados:
		var d := int(cmd.get("jogador", -1))
		com_ordem[d] = true
		if String(cmd.get("tipo", "")) == "fundar":
			fundou_por_dono[d] = true
	_ok(not com_ordem.has(0), "a IA não manda ordem em nome do jogador 0, donos: %s" % str(com_ordem.keys()))
	_ok(com_ordem.size() == 5,
		"os cinco donos da IA jogaram no primeiro turno, jogaram: %s" % str(com_ordem.keys()))
	_ok(fundou_por_dono.size() == 5,
		"os cinco donos da IA fundaram cidade no primeiro turno, fundaram: %s" % str(fundou_por_dono.keys()))
	# Só a IA jogou até aqui: as cinco cidades no mapa são as cinco da IA, e o colono do jogador
	# continua de pé. Contar seis neste ponto era contar a cidade que o jogador ainda não fundou.
	_ok(j.cidades.size() == 5,
		"as cinco cidades da IA nascem no mapa, veio %d" % j.cidades.size())
	var donos_com_cidade := {}
	for c in j.cidades:
		donos_com_cidade[int(c.dono)] = true
	_ok(donos_com_cidade.size() == 5 and not donos_com_cidade.has(0),
		"cada dono da IA tem uma cidade e o jogador ainda não tem, donos: %s" % str(donos_com_cidade.keys()))
	# A sexta cidade é a do jogador, fundada pelo mesmo caminho que a tela usa.
	var colono_do_jogador := -1
	for u in j.unidades:
		if int(u.dono) == 0 and String(u.tipo) == "colono":
			colono_do_jogador = int(u.id)
			break
	_ok(colono_do_jogador >= 0, "o colono do jogador está no mapa para fundar a sexta cidade")
	var fundou_o_jogador: Dictionary = j.executar({"tipo": "fundar", "unidade": colono_do_jogador})
	_ok(bool(fundou_o_jogador.get("ok", false)),
		"o jogador funda a cidade dele no mapa de seis donos, resposta: %s" % str(fundou_o_jogador))
	_ok(j.cidades.size() == 6, "as seis cidades ficam no mapa, veio %d" % j.cidades.size())

	var avancou: Dictionary = j.avancar_turno()
	_ok(bool(avancou.get("ok", false)) and j.turno == 2,
		"o turno avança com seis donos, turno: %d" % j.turno)
	_ok(String(j.estado_partida().get("fase", "")) == "jogando",
		"a partida de seis donos continua jogando no turno 2")

	# Pedido por NÚMERO: a tela pede cinco adversários e deixa os nomes para o sorteio.
	var por_numero = JOGO.new()
	_ok(por_numero.iniciar(SEMENTE_PARTIDA_NOVA, normal.x, normal.y, {"oponentes": 5}),
		"iniciar com cinco oponentes por número devolve true")
	_ok(por_numero.numero_de_donos() == 6 and por_numero.oponentes.size() == 5,
		"o número de oponentes vira seis donos, veio %d donos e %d oponentes" % [
			por_numero.numero_de_donos(), por_numero.oponentes.size()])
	var sorteados := {}
	for nacao_bruta in por_numero.oponentes:
		sorteados[String(nacao_bruta)] = true
	_ok(sorteados.size() == 5 and not sorteados.has(String(por_numero.povo_jogador)),
		"o sorteio não repete oponente nem sorteia o povo do jogador, veio %s" % str(por_numero.oponentes))
	var gemea = JOGO.new()
	_ok(gemea.iniciar(SEMENTE_PARTIDA_NOVA, normal.x, normal.y, {"oponentes": 5})
		and gemea.assinatura() == por_numero.assinatura(),
		"a partida de seis donos sai igual em duas instâncias com a mesma semente e o mesmo pedido")
	# A assinatura é o que compara duas partidas e o que viaja no arquivo salvo: ela precisa
	# enxergar os donos além do rival, senão salvar e carregar uma partida de seis não prova nada.
	var dois_na_mesma_semente = JOGO.new()
	_ok(dois_na_mesma_semente.iniciar(SEMENTE_PARTIDA_NOVA, normal.x, normal.y),
		"partida de dois donos na mesma semente, para comparar a assinatura")
	_ok(dois_na_mesma_semente.assinatura() != por_numero.assinatura(),
		"a assinatura distingue a partida de seis donos da de dois com a mesma semente")

	# Mapa pequeno: quatro donos cabem, seis não. O pedido impossível é recusado antes de apagar
	# a partida anterior, então o que estava em memória continua inteiro.
	var pequeno: Vector2i = JOGO.TAMANHOS_DE_MAPA["pequeno"]
	var quatro = JOGO.new()
	_ok(quatro.iniciar(SEMENTE_PARTIDA_NOVA, pequeno.x, pequeno.y, {"oponentes": 3}),
		"o mapa pequeno aceita quatro donos")
	_ok(quatro.numero_de_donos() == 4 and quatro.oponentes.size() == 3,
		"o mapa pequeno com três oponentes tem quatro donos, veio %d" % quatro.numero_de_donos())
	var inicios_pequeno := _inicios_da_partida(quatro)
	_ok(inicios_pequeno.size() == 4, "o mapa pequeno com quatro donos tem quatro inícios, veio %d" %
		inicios_pequeno.size())
	if inicios_pequeno.size() == 4:
		var menor_pequeno := 999
		for i in range(4):
			for k in range(i + 1, 4):
				menor_pequeno = mini(menor_pequeno, _distancia_da_formula(
					Vector2i(inicios_pequeno[i]), Vector2i(inicios_pequeno[k])))
		_ok(menor_pequeno >= 6,
			"os quatro inícios do mapa pequeno ficam a %d casas, mínimo 6" % menor_pequeno)
	var antes: String = quatro.assinatura()
	_ok(not quatro.iniciar(SEMENTE_PARTIDA_NOVA, pequeno.x, pequeno.y, {"oponentes": 5}),
		"o mapa pequeno recusa seis donos")
	_ok(quatro.assinatura() == antes,
		"o pedido recusado não apaga a partida que estava em memória")
	_ok(quatro.numero_de_donos() == 4,
		"o pedido recusado deixa os quatro donos de antes, veio %d" % quatro.numero_de_donos())
	_ok(not quatro.iniciar(SEMENTE_PARTIDA_NOVA, normal.x, normal.y, {"oponentes": 6}),
		"sete donos é recusado em qualquer mapa, o teto do contrato é seis")

	# Oponente que não existe, repetido ou igual ao povo do jogador não derruba a partida: o que
	# falta para a contagem sai do sorteio, e o resultado continua sem repetição.
	var teimoso = JOGO.new()
	_ok(teimoso.iniciar(SEMENTE_PARTIDA_NOVA, normal.x, normal.y,
		{"povo_jogador": "egito", "oponentes": ["egito", "roma", "roma", "nao_existe"]}),
		"pedido de oponente repetido ou inexistente ainda começa a partida")
	_ok(teimoso.povo_jogador == "egito" and not teimoso.oponentes.has("egito"),
		"o povo do jogador não entra na lista de oponentes")
	var vistos := {}
	for nacao_bruta in teimoso.oponentes:
		vistos[String(nacao_bruta)] = true
	# O povo do jogador fora da lista e o id inexistente somem na leitura do pedido; a contagem
	# de donos é a que o pedido pedia, então quem falta entra pelo sorteio.
	_ok(teimoso.numero_de_donos() == 3 and teimoso.oponentes.size() == 2,
		"o pedido de quatro oponentes vira três donos, veio %d donos e %d oponentes" % [
			teimoso.numero_de_donos(), teimoso.oponentes.size()])
	_ok(vistos.size() == 2 and String(teimoso.oponentes[0]) == "roma",
		"o oponente pedido entra uma vez só e o resto sai do sorteio, veio %s" % str(teimoso.oponentes))


# Requisito 5: nome do tamanho para a tela, com o par fora dos três tamanhos em número.
func _conferir_nome_do_tamanho() -> void:
	_ok(JOGO.TAMANHOS_DE_MAPA["pequeno"] == Vector2i(24, 18),
		"o tamanho pequeno do contrato é 24x18, veio %s" % str(JOGO.TAMANHOS_DE_MAPA["pequeno"]))
	_ok(JOGO.TAMANHOS_DE_MAPA["normal"] == Vector2i(34, 24),
		"o tamanho normal do contrato é 34x24, veio %s" % str(JOGO.TAMANHOS_DE_MAPA["normal"]))
	_ok(JOGO.TAMANHOS_DE_MAPA["grande"] == Vector2i(44, 30),
		"o tamanho grande do contrato é 44x30, veio %s" % str(JOGO.TAMANHOS_DE_MAPA["grande"]))
	_ok(JOGO.nome_do_tamanho(24, 18) == "pequeno",
		"nome_do_tamanho(24, 18) devolve pequeno, veio \"%s\"" % JOGO.nome_do_tamanho(24, 18))
	_ok(JOGO.nome_do_tamanho(34, 24) == "normal",
		"nome_do_tamanho(34, 24) devolve normal, veio \"%s\"" % JOGO.nome_do_tamanho(34, 24))
	_ok(JOGO.nome_do_tamanho(44, 30) == "grande",
		"nome_do_tamanho(44, 30) devolve grande, veio \"%s\"" % JOGO.nome_do_tamanho(44, 30))
	_ok(JOGO.nome_do_tamanho(30, 20) == "30x20",
		"nome_do_tamanho(30, 20) devolve 30x20, veio \"%s\"" % JOGO.nome_do_tamanho(30, 20))
	for nome in TAMANHOS_DA_TELA:
		var t: Vector2i = JOGO.TAMANHOS_DE_MAPA[nome]
		_ok(JOGO.nome_do_tamanho(t.x, t.y) == nome,
			"nome_do_tamanho fecha a volta com o tamanho %s" % nome)


# O contrato prende largura em no mínimo 12 e altura em no mínimo 10. Abaixo disso o mapa
# não tem espaço para dois inícios, e a tela não pode pedir um mapa que a simulação recusa.
func _conferir_tamanho_minimo() -> void:
	var j = JOGO.new()
	var ok: bool = j.iniciar(SEMENTE_PARTIDA_NOVA, 8, 6)
	_ok(ok, "iniciar abaixo do tamanho mínimo devolve true em vez de falhar")
	_ok(int(j.mapa.largura) == 12 and int(j.mapa.altura) == 10,
		"o mapa prende o tamanho em 12x10, veio %dx%d" % [int(j.mapa.largura), int(j.mapa.altura)])
	var inicios := _inicios_da_partida(j)
	var achou := inicios.size() == 2
	for casa_bruta in inicios:
		var casa: Vector2i = casa_bruta
		if casa == Vector2i(-9999, -9999):
			achou = false
	_ok(achou, "o mapa no tamanho mínimo ainda tem os dois inícios, vieram %s" % str(inicios))
	if achou:
		var a: Vector2i = inicios[0]
		var b: Vector2i = inicios[1]
		_ok(a != b and j.mapa.passavel(a) and j.mapa.passavel(b),
			"os dois inícios do tamanho mínimo são casas passáveis e distintas")


# A ordem de movimento vale para o destino inteiro, e não só para o que cabe no movimento do
# turno: o que sobra fica agendado e a unidade anda sozinha nos turnos seguintes, até chegar.
func _conferir_rota_agendada() -> void:
	var j = _novo()
	_revelar_mapa(j)
	# Só as peças do jogador: a caminhada não pode ser interrompida pela peça do rival, que anda
	# no fim de cada turno e pode parar em cima do caminho.
	j.unidades = j.unidades.filter(func(x): return int(x.dono) == 0)
	j._recalcular_visao()
	var u: Dictionary = _unidade_do_jogador(j, "guerreiro")
	_ok(not u.is_empty(), "existe guerreiro do jogador para a prova de rota agendada")
	if u.is_empty():
		return
	var id := int(u.id)
	var origem: Vector2i = u.tile
	var destino: Vector2i = _destino_a_distancia(j, origem, 5)
	_ok(destino.x >= 0, "existe destino livre a cinco casas ou mais, veio " + str(destino))
	if destino.x < 0:
		return
	var caminho_longo: Array = j.caminho(origem, destino, 1 << 30)
	_ok(not caminho_longo.is_empty(), "o mapa tem rota ate o destino longe")
	if caminho_longo.is_empty():
		return
	var custo := _custo_dos_passos(j, caminho_longo)
	var mov_max := int(u.movimentos_max)
	_ok(custo > mov_max, "a rota custa %d e o turno paga %d, nao cabe num turno so" % [custo, mov_max])
	_ok(j.rota_da_unidade(id).is_empty(), "unidade parada nao tem rota")

	var r: Dictionary = j.executar({"tipo": "mover", "unidade": id, "destino": destino})
	_ok(bool(r.ok), "mover para destino mais longe que o movimento e aceito, motivo: " + String(r.motivo))
	if not bool(r.ok):
		return
	var esperado := _caminhada_simulada(j, caminho_longo, mov_max)
	_ok(int(r.get("gasto", -1)) == int(esperado.gasto_primeiro),
		"o primeiro turno gastou %d de movimento, esperado %d" % [int(r.get("gasto", -1)), int(esperado.gasto_primeiro)])
	var rota_da_ordem: Array = j.rota_da_unidade(id)
	var passo_atual: Vector2i = j.unidade_por_id(id).tile
	_ok(not rota_da_ordem.is_empty(), "a sobra da ordem ficou agendada na unidade")
	_ok(not rota_da_ordem.is_empty() and (rota_da_ordem[0] as Vector2i) == passo_atual,
		"a rota agendada comeca na casa em que a unidade esta")
	_ok(rota_da_ordem.size() > 1 and (rota_da_ordem[rota_da_ordem.size() - 1] as Vector2i) == destino,
		"a rota agendada termina no destino pedido")

	var voltas := 0
	var gasto_total := int(r.get("gasto", 0))
	while not j.rota_da_unidade(id).is_empty() and voltas < 40:
		var rota_antes: Array = j.rota_da_unidade(id)
		var restante_antes := _custo_dos_passos(j, rota_antes.slice(1))
		var turno_feito: Dictionary = j.executar({"tipo": "turno"})
		_ok(bool(turno_feito.get("ok", false)), "o turno %d da caminhada e aceito" % (voltas + 1))
		voltas += 1
		var rota_depois: Array = j.rota_da_unidade(id)
		var restante_depois := _custo_dos_passos(j, rota_depois.slice(1))
		var gasto_da_volta := restante_antes - restante_depois
		_ok(gasto_da_volta > 0, "no turno %d a unidade continuou andando sem ordem nova, gasto %d" % [voltas, gasto_da_volta])
		_ok(gasto_da_volta <= mov_max, "no turno %d a unidade gastou %d, teto do turno %d" % [voltas, gasto_da_volta, mov_max])
		_ok(rota_depois.is_empty() or rota_depois.size() < rota_antes.size(),
			"a rota encurtou no turno %d, de %d para %d casas" % [voltas, rota_antes.size(), rota_depois.size()])
		gasto_total += gasto_da_volta
	_ok(voltas == int(esperado.voltas) - 1, "a caminhada andou em %d viradas de turno, esperado %d" % [
		voltas, int(esperado.voltas) - 1])
	_ok(j.rota_da_unidade(id).is_empty(), "ao chegar a rota fica vazia")
	var chegada: Dictionary = j.unidade_por_id(id)
	_ok(not chegada.is_empty() and chegada.tile == destino, "a unidade chegou no destino longe")
	_ok(gasto_total == custo, "a caminhada inteira gastou o custo da rota, %d de %d" % [gasto_total, custo])

	# Chegou e não recebeu ordem nova: fica parada, não anda sozinha para lugar nenhum.
	for _i in range(3):
		j.executar({"tipo": "turno"})
	var parada: Dictionary = j.unidade_por_id(id)
	_ok(not parada.is_empty() and parada.tile == destino, "sem rota a unidade fica parada depois de chegar")


# Ordem nova vence a ordem velha, parar deixa a unidade parada e atacar também cancela a rota.
func _conferir_rota_substituida() -> void:
	var j = _novo()
	_revelar_mapa(j)
	j.unidades = j.unidades.filter(func(x): return int(x.dono) == 0)
	j._recalcular_visao()
	var u: Dictionary = _unidade_do_jogador(j, "guerreiro")
	var id := int(u.id)
	var origem: Vector2i = u.tile
	var destino: Vector2i = _destino_a_distancia(j, origem, 5)
	var caminho_longo: Array = j.caminho(origem, destino, 1 << 30)
	_ok(not caminho_longo.is_empty(), "existe rota longa para a prova de substituicao")
	if caminho_longo.is_empty():
		return
	var r: Dictionary = j.executar({"tipo": "mover", "unidade": id, "destino": destino})
	_ok(bool(r.ok), "a ordem longa e aceita: " + String(r.motivo))
	_ok(not j.rota_da_unidade(id).is_empty(), "a ordem longa deixou rota agendada")

	var parou: Dictionary = j.executar({"tipo": "parar", "unidade": id})
	_ok(bool(parou.ok), "parar e aceito: " + String(parou.motivo))
	_ok(j.rota_da_unidade(id).is_empty(), "parar cancela a rota agendada")
	var casa_parada: Vector2i = j.unidade_por_id(id).tile
	var assinatura_parada: String = j.assinatura()
	var parou_de_novo: Dictionary = j.executar({"tipo": "parar", "unidade": id})
	_ok(bool(parou_de_novo.ok), "parar quem ja esta parado e aceito")
	_ok(j.assinatura() == assinatura_parada, "parar unidade ja parada nao mexe no estado")
	for _i in range(3):
		j.executar({"tipo": "turno"})
	var depois_parada: Dictionary = j.unidade_por_id(id)
	_ok(not depois_parada.is_empty() and depois_parada.tile == casa_parada,
		"depois de parar a unidade fica na casa em que estava")
	_ok(j.rota_da_unidade(id).is_empty(), "depois de parar nao sobra rota")

	# Ordem nova vence a antiga, inclusive com o movimento do turno já gasto: a rota nova
	# começa a ser andada no próximo turno e a velha não volta.
	var casa_atual: Vector2i = j.unidade_por_id(id).tile
	var outro_longe: Vector2i = _destino_a_distancia(j, casa_atual, 5)
	_ok(outro_longe.x >= 0, "existe segundo destino longe, veio " + str(outro_longe))
	if outro_longe.x < 0:
		return
	var r_longa: Dictionary = j.executar({"tipo": "mover", "unidade": id, "destino": outro_longe})
	_ok(bool(r_longa.ok), "a segunda ordem longa e aceita: " + String(r_longa.motivo))
	_ok(not j.rota_da_unidade(id).is_empty(), "a segunda ordem longa deixou rota agendada")
	var vizinha: Vector2i = _vizinho_livre(j, j.unidade_por_id(id).tile)
	_ok(vizinha.x >= 0, "existe vizinha livre para a ordem curta")
	if vizinha.x < 0:
		return
	var curta: Dictionary = j.executar({"tipo": "mover", "unidade": id, "destino": vizinha})
	_ok(bool(curta.ok), "a ordem curta e aceita: " + String(curta.motivo))
	var rota_curta: Array = j.rota_da_unidade(id)
	_ok(rota_curta.is_empty() or (rota_curta[rota_curta.size() - 1] as Vector2i) == vizinha,
		"a rota de agora termina na vizinha, nao no destino velho")
	var chegou_na_vizinha := false
	for _i in range(4):
		j.executar({"tipo": "turno"})
		var agora: Dictionary = j.unidade_por_id(id)
		if agora.is_empty():
			break
		if agora.tile == vizinha:
			chegou_na_vizinha = true
			break
	_ok(chegou_na_vizinha, "com a rota nova a unidade chega na vizinha e nao retoma o destino velho")

	# Recusas da ordem de parar: unidade que não existe e unidade de outro jogador.
	var sem_unidade: Dictionary = j.executar({"tipo": "parar", "unidade": 9999})
	_ok(not bool(sem_unidade.ok), "parar unidade inexistente e recusado")
	_ok(String(sem_unidade.get("motivo", "")) == "unidade inexistente", "o motivo de parar diz unidade inexistente")
	var longe_do_conflito: Vector2i = _destino_a_distancia(j, j.unidade_por_id(id).tile, 8)
	var id_do_rival := -1
	if longe_do_conflito.x >= 0:
		id_do_rival = j._criar_unidade(1, "guerreiro", longe_do_conflito, 2)
	var de_outro: Dictionary = j.executar({"tipo": "parar", "unidade": id_do_rival})
	_ok(not bool(de_outro.ok), "parar unidade do rival e recusado")
	_ok(String(de_outro.get("motivo", "")) == "unidade de outro jogador",
		"o motivo de parar diz unidade de outro jogador, veio \"%s\"" % String(de_outro.get("motivo", "")))

	# Atacar também vence a rota: quem bateu não sai andando no fim do turno com a ordem velha.
	var ataque_jogo = _novo()
	var atacante: Dictionary = _unidade_do_jogador(ataque_jogo, "guerreiro")
	var alvo_casa: Vector2i = _vizinho_livre(ataque_jogo, atacante.tile)
	_ok(alvo_casa.x >= 0, "existe vizinha livre para o alvo do ataque")
	if alvo_casa.x < 0:
		return
	ataque_jogo._criar_unidade(1, "guerreiro", alvo_casa, 2)
	var rota_velha: Array = ataque_jogo.caminho(atacante.tile, _destino_a_distancia(ataque_jogo, atacante.tile, 5), 1 << 30)
	atacante.rota = rota_velha.duplicate()
	var atacou: Dictionary = ataque_jogo.executar({"tipo": "atacar", "unidade": int(atacante.id), "alvo": alvo_casa})
	_ok(bool(atacou.ok), "atacar com rota guardada e aceito: " + String(atacou.motivo))
	_ok(ataque_jogo.rota_da_unidade(int(atacante.id)).is_empty(), "atacar cancela a rota agendada")


# Leitura da rota pela interface: função pura, começando pela casa atual e vazia quando não há
# caminhada. A linha tracejada do front sai daqui, então ela não pode gasta movimento nem visão.
func _conferir_rota_da_unidade() -> void:
	var j = _novo()
	_revelar_mapa(j)
	var u: Dictionary = _unidade_do_jogador(j, "guerreiro")
	var id := int(u.id)
	_ok(j.rota_da_unidade(9999).is_empty(), "rota de unidade inexistente e vazia")
	_ok(j.rota_da_unidade(id).is_empty(), "rota de unidade parada e vazia")
	var tipo_do_retorno: int = typeof(j.rota_da_unidade(id))
	_ok(tipo_do_retorno == TYPE_ARRAY, "rota_da_unidade devolve lista tipada, veio %d" % tipo_do_retorno)

	var origem: Vector2i = u.tile
	var destino: Vector2i = _destino_a_distancia(j, origem, 5)
	_ok(destino.x >= 0, "existe destino para a prova de leitura da rota")
	if destino.x < 0:
		return
	var r: Dictionary = j.executar({"tipo": "mover", "unidade": id, "destino": destino})
	_ok(bool(r.ok), "a ordem para a prova de leitura e aceita: " + String(r.motivo))
	if not bool(r.ok):
		return
	var assinatura: String = j.assinatura()
	var rota: Array[Vector2i] = j.rota_da_unidade(id)
	_ok(not rota.is_empty(), "com ordem a rota devolvida nao e vazia")
	_ok((rota[0] as Vector2i) == j.unidade_por_id(id).tile, "a rota devolvida comeca na casa atual")
	_ok((rota[rota.size() - 1] as Vector2i) == destino, "a rota devolvida termina no destino")
	var restante: Array = j.caminho(j.unidade_por_id(id).tile, destino, 1 << 30)
	var igual := restante.size() + 1 == rota.size()
	if igual:
		for indice in range(restante.size()):
			if (rota[indice + 1] as Vector2i) != (restante[indice] as Vector2i):
				igual = false
	_ok(igual, "a rota devolvida e a caminhada que falta, casa por casa")
	_ok(j.assinatura() == assinatura, "ler a rota nao mexe no estado")
	# Cópia: mexer no que a interface recebeu não pode mexer na unidade.
	while not rota.is_empty():
		rota.remove_at(0)
	_ok(not j.rota_da_unidade(id).is_empty(), "a rota devolvida e copia, nao a rota da unidade")

	# A rota guardada entra na assinatura: duas partidas iguais divergem quando uma tem ordem.
	var a = _novo()
	var b = _novo()
	var ub: Dictionary = _unidade_do_jogador(b, "guerreiro")
	var vizinha: Vector2i = _vizinho_livre(b, ub.tile)
	_ok(vizinha.x >= 0, "existe vizinha livre para a prova de assinatura da rota")
	if vizinha.x < 0:
		return
	var assinatura_a: String = a.assinatura()
	_ok(a.assinatura() == b.assinatura(), "duas partidas iguais comecam com a mesma assinatura")
	ub.rota = [vizinha]
	_ok(b.assinatura() != assinatura_a, "rota guardada muda a assinatura com a unidade na mesma casa")


# Custo de um trecho de rota em movimento, somando o custo de cada casa.
func _custo_dos_passos(j, passos: Array) -> int:
	var total := 0
	for passo_bruto in passos:
		var passo: Vector2i = passo_bruto
		total += int(j.mapa.custo_movimento(passo))
	return total


# Andada prevista da caminhada inteira: o primeiro turno gasta o que cabe no movimento, e cada
# virada de turno começa com o movimento cheio de novo. É a regra que _andar_pela_rota aplica.
func _caminhada_simulada(j, caminho: Array, mov_max: int) -> Dictionary:
	var mov := mov_max
	var voltas := 1
	var gasto_primeiro := 0
	var gasto_total := 0
	for passo_bruto in caminho:
		var passo: Vector2i = passo_bruto
		var custo := int(j.mapa.custo_movimento(passo))
		if custo > mov_max:
			break
		while custo > mov:
			mov = mov_max
			voltas += 1
		mov -= custo
		gasto_total += custo
		if voltas == 1:
			gasto_primeiro += custo
	return {"gasto_primeiro": gasto_primeiro, "voltas": voltas, "gasto_total": gasto_total}


# Primeira casa livre a pelo menos essa distância hexagonal: o destino da caminhada longa, sem
# depender de coordenada fixa que um ajuste de terreno ou de mapa invalidaria.
func _destino_a_distancia(j, origem: Vector2i, distancia: int) -> Vector2i:
	for linha in range(int(j.mapa.altura)):
		for coluna in range(int(j.mapa.largura)):
			var p := Vector2i(coluna, linha)
			if _distancia_hex(origem, p) >= distancia and _livre_para_peca(j, p):
				return p
	return Vector2i(-9999, -9999)


# Primeira vizinha passável e vazia, na ordem do mapa: a casa curta da ordem que vence a longa.
func _vizinho_livre(j, casa: Vector2i) -> Vector2i:
	var achadas := []
	for vizinha_bruta in j.mapa.vizinhos(casa):
		var vizinha: Vector2i = vizinha_bruta
		if _livre_para_peca(j, vizinha):
			achadas.append(vizinha)
	achadas.sort_custom(func(a, b): return a.y < b.y or (a.y == b.y and a.x < b.x))
	return achadas[0] if not achadas.is_empty() else Vector2i(-9999, -9999)


# A rota que a simulação devolve tem de ser a mais barata dentro do alcance, não a primeira
# que o BFS encontra. Era isso que recusava movimento no mapa grande: a rota de menos passos
# pode custar mais caro que uma rota mais longa, e a unidade repetia a ordem recusada.
func _conferir_caminho_mais_barato() -> void:
	var alcance := 8
	var conferidos := 0
	var fundos := 0
	var divergentes := ""
	for semente in [SEMENTE_PARTIDA_NOVA, SEMENTE_DA_PARTIDA]:
		var j = JOGO.new()
		j.iniciar(semente, 44, 30)
		for origem_bruta in _origens_de_rota(j.mapa):
			var origem: Vector2i = origem_bruta
			var custos := _custos_ate(j.mapa, origem, alcance)
			for linha in range(j.mapa.altura):
				for coluna in range(j.mapa.largura):
					var destino := Vector2i(coluna, linha)
					if destino == origem or not j.mapa.passavel(destino):
						continue
					var minimo := int(custos.get(destino, -1))
					var caminho: Array = j.caminho(origem, destino, alcance)
					if minimo < 0 or minimo > alcance:
						if not caminho.is_empty():
							divergentes = "rota além do alcance %s -> %s" % [str(origem), str(destino)]
						continue
					if caminho.is_empty():
						divergentes = "sem rota dentro do alcance %s -> %s custo %d" % [
							str(origem), str(destino), minimo]
						continue
					var total := 0
					var anterior: Vector2i = origem
					for passo_bruto in caminho:
						var passo: Vector2i = passo_bruto
						if not j.mapa.passavel(passo) or not j.mapa.vizinhos(anterior).has(passo):
							divergentes = "rota quebrada %s -> %s" % [str(origem), str(destino)]
						total += int(j.mapa.custo_movimento(passo))
						anterior = passo
					if total != minimo:
						divergentes = "rota cara %s -> %s total %d minimo %d" % [
							str(origem), str(destino), total, minimo]
						continue
					if minimo >= 3:
						fundos += 1
					conferidos += 1
	print("rotas conferidas no mapa grande: %d, com custo 3 ou mais: %d" % [conferidos, fundos])
	_ok(conferidos >= 240, "a conferência de rota comparou %d caminhos no mapa grande" % conferidos)
	_ok(fundos >= 40, "a conferência de rota cobriu %d destinos de custo 3 ou mais" % fundos)
	_ok(divergentes == "", "toda rota devolvida é a mais barata dentro do alcance: %s" % divergentes)


# Uma origem por canto do mapa, na casa passável mais perto do canto: assim a conferência
# cobre o mapa inteiro sem depender de coordenada fixa que um ajuste de terreno invalidaria.
func _origens_de_rota(mapa) -> Array:
	var alvos := [Vector2(0.12, 0.12), Vector2(0.88, 0.15), Vector2(0.2, 0.85), Vector2(0.8, 0.8)]
	var saida := []
	for alvo_bruto in alvos:
		var alvo: Vector2 = alvo_bruto
		var melhor := Vector2i(-1, -1)
		var melhor_dist := 1 << 30
		for linha in range(mapa.altura):
			for coluna in range(mapa.largura):
				var p := Vector2i(coluna, linha)
				if not mapa.passavel(p):
					continue
				var dx := float(p.x) / float(mapa.largura) - alvo.x
				var dy := float(p.y) / float(mapa.altura) - alvo.y
				var dist := int(round((dx * dx + dy * dy) * 1000000.0))
				if dist < melhor_dist:
					melhor_dist = dist
					melhor = p
		if melhor.x >= 0:
			saida.append(melhor)
	return saida


# Custo mínimo por relaxação repetida (Bellman-Ford simples), de propósito diferente do
# Dijkstra que a simulação usa: a prova não pode repetir o mesmo algoritmo que está provando.
func _custos_ate(mapa, origem: Vector2i, teto: int) -> Dictionary:
	var custo := {origem: 0}
	for _rodada in range(teto):
		for linha in range(mapa.altura):
			for coluna in range(mapa.largura):
				var p := Vector2i(coluna, linha)
				if not custo.has(p):
					continue
				for n in mapa.vizinhos(p):
					if not mapa.passavel(n):
						continue
					var novo: int = int(custo[p]) + int(mapa.custo_movimento(n))
					if novo > teto:
						continue
					if not custo.has(n) or novo < int(custo[n]):
						custo[n] = novo
	return custo


func _achar(j, tipo: String) -> Vector2i:
	for linha in range(j.mapa.altura):
		for coluna in range(j.mapa.largura):
			var p := Vector2i(coluna, linha)
			if j.mapa.tipo(p) == tipo:
				return p
	return Vector2i(-9999, -9999)


func _conferir_fundacao() -> void:
	var j = _novo()
	var colono: Dictionary = {}
	for u in j.unidades:
		if u.tipo == "colono" and int(u.dono) == 0:
			colono = u
			break
	_ok(not colono.is_empty(), "o jogador começa com um colono")
	if colono.is_empty():
		return

	var guerra := {}
	for u in j.unidades:
		if u.tipo == "guerreiro" and int(u.dono) == 0:
			guerra = u
	_ok(not guerra.is_empty(), "o jogador começa com um guerreiro")
	if not guerra.is_empty():
		var r_guerra: Dictionary = j.executar({"tipo": "fundar", "unidade": int(guerra.id)})
		_ok(not bool(r_guerra.ok), "guerreiro não funda cidade")

	var antes_unidades: int = j.unidades.size()
	var r: Dictionary = j.executar({"tipo": "fundar", "unidade": int(colono.id)})
	_ok(bool(r.ok), "o colono funda cidade: " + String(r.motivo))
	_ok(j.cidades.size() == 1, "existe uma cidade")
	_ok(j.unidades.size() == antes_unidades - 1, "o colono sai do mapa ao fundar")
	_ok(j.cidade_no_tile(colono.tile).size() > 0, "a cidade fica no tile do colono")

	var r2: Dictionary = j.executar({"tipo": "fundar", "unidade": int(colono.id)})
	_ok(not bool(r2.ok), "fundar de novo com a mesma unidade é recusado")

	var rend: Dictionary = j.rendimento(0)
	_ok(int(rend.ouro) > 2, "a cidade aumenta o ouro por turno, veio %d" % int(rend.ouro))
	_ok(int(rend.cultura) == 2, "a cidade soma cultura, veio %d" % int(rend.cultura))

	# Crescimento: 12 turnos com população 1 precisam subir a população.
	for i in range(12):
		j.executar({"tipo": "turno"})
	_ok(int(j.cidades[0].populacao) >= 2, "a cidade cresce em 12 turnos, população %d" % int(j.cidades[0].populacao))


func _conferir_rota_cortada_pela_cidade() -> void:
	# Cidade nova fecha a casa para quem não é dono dela. Em 13/12/2026 a rota de um saqueador
	# bárbaro continuava atravessando a cidade fundada por cima dela, e a partida salva voltava
	# com a rota cortada: a assinatura guardava uma cauda que nunca podia ser andada.
	var j = _novo()
	var colono: Dictionary = {}
	for u in j.unidades:
		if u.tipo == "colono" and int(u.dono) == 0:
			colono = u
			break
	if colono.is_empty():
		_ok(false, "há colono do jogador para a prova da rota cortada")
		return
	var casa: Vector2i = colono.tile
	var rival: Dictionary = {}
	var meu: Dictionary = {}
	for u in j.unidades:
		if int(u.get("dono", -1)) == 1 and rival.is_empty():
			rival = u
		if int(u.get("dono", -1)) == 0 and String(u.get("tipo", "")) == "guerreiro":
			meu = u
	_ok(not rival.is_empty() and not meu.is_empty(),
		"há peça do rival e guerreiro do jogador para a prova da rota cortada")
	if rival.is_empty() or meu.is_empty():
		return
	var vizinha_rival: Vector2i = j.mapa.vizinhos(casa)[0]
	rival.rota = [casa, vizinha_rival]
	meu.rota = [casa, vizinha_rival]
	var r: Dictionary = j.executar({"tipo": "fundar", "unidade": int(colono.id)})
	_ok(bool(r.ok), "o colono funda a cidade da prova da rota cortada")
	var rota_rival: Array = rival.rota
	var rota_minha: Array = meu.rota
	_ok(rota_rival.is_empty(), "a cidade nova corta a rota de quem não é dono dela, sobrou %d" % rota_rival.size())
	_ok(rota_minha.size() == 2, "a rota do dono passa pela própria cidade sem corte, ficou %d" % rota_minha.size())
	if j.cidades.is_empty():
		return
	j._capturar_cidade(j.cidades[0], 1)
	var rota_depois: Array = meu.rota
	_ok(rota_depois.is_empty(), "a cidade tomada corta a rota de quem perdeu, sobrou %d" % rota_depois.size())


func _conferir_pesquisa() -> void:
	var j = _novo()
	var disp: Array = j.disponiveis(0)
	_ok(disp.has("agricultura"), "agricultura começa disponível")
	_ok(not disp.has("escrita"), "escrita começa bloqueada")

	var r: Dictionary = j.executar({"tipo": "pesquisar", "jogador": 0, "tecnologia": "escrita"})
	_ok(not bool(r.ok), "pesquisar tecnologia bloqueada é recusado")

	var r2: Dictionary = j.executar({"tipo": "pesquisar", "jogador": 0, "tecnologia": "mineracao"})
	_ok(bool(r2.ok), "pesquisar tecnologia disponível é aceito: " + String(r2.motivo))
	_ok(String(j.pesquisa[0].atual) == "mineracao", "a pesquisa atual muda para mineração")
	_ok(int(j.pesquisa[0].acumulado) == 0, "trocar de pesquisa zera o acumulado")

	var r3: Dictionary = j.executar({"tipo": "pesquisar", "jogador": 0, "tecnologia": "inexistente"})
	_ok(not bool(r3.ok), "tecnologia inexistente é recusada")


func _conferir_producao() -> void:
	# Fila de produção: a cidade enfileira, acumula por turno e entrega unidade ou edifício.
	var predio_prod := _producao_dos_edificios()
	var j = _novo()
	var cid := _fundar_cidade(j, 0)
	_ok(cid > 0, "existe cidade do jogador para o teste de produção, veio %d" % cid)
	if cid <= 0:
		return
	var cidade: Dictionary = j.cidade_por_id(cid)
	var eds = cidade.get("edificios", [])
	var quantos := -1
	if eds != null:
		quantos = eds.size()
	var fila_inicial := _fila_da(cidade)
	_ok(fila_inicial.is_empty(), "cidade nova nasce com fila vazia, veio \"%s\"" % fila_inicial)
	_ok(int(cidade.get("progresso", -1)) == 0,
		"cidade nova nasce com progresso 0, veio %d" % int(cidade.get("progresso", -1)))
	_ok(quantos == 0, "cidade nova nasce sem edifícios, veio %d" % quantos)

	var opcoes: Array = j.opcoes_producao(0)
	_ok(not opcoes.is_empty(), "o jogador tem opções de produção, veio %d" % opcoes.size())
	if opcoes.is_empty():
		return
	var barata := _opcao_barata(opcoes, "unidade")
	_ok(not barata.is_empty(), "há unidade desbloqueada para a fila, veio %d opções" % opcoes.size())
	if barata.is_empty():
		return

	# Item válido entra na fila e o progresso antigo é descartado.
	var r: Dictionary = j.executar({"tipo": "produzir", "cidade": cid, "item": String(barata.id)})
	_ok(bool(r.ok), "produzir item válido é aceito: " + String(r.motivo))
	_ok(_fila_da(cidade) == String(barata.id), "a fila guarda o item produzido, veio \"%s\"" % _fila_da(cidade))
	j.executar({"tipo": "turno"})
	_ok(int(cidade.progresso) > 0, "um turno acumula progresso na fila, veio %d" % int(cidade.progresso))
	var outra := _opcao_cara(opcoes)
	_ok(not outra.is_empty(), "há item caro para trocar a fila, veio %d opções" % opcoes.size())
	if outra.is_empty():
		return
	var r2: Dictionary = j.executar({"tipo": "produzir", "cidade": cid, "item": String(outra.id)})
	_ok(bool(r2.ok), "trocar a produção é aceito: " + String(r2.motivo))
	_ok(int(cidade.progresso) == 0, "trocar a produção zera o progresso, veio %d" % int(cidade.progresso))
	_ok(_fila_da(cidade) == String(outra.id), "a fila passa a ter o item novo, veio \"%s\"" % _fila_da(cidade))

	# Recusas: item fora do catálogo e cidade que não é do jogador da vez.
	var r3: Dictionary = j.executar({"tipo": "produzir", "cidade": cid, "item": "nao_existe"})
	_ok(not bool(r3.ok), "produzir item inexistente é recusado")
	_ok(String(r3.get("motivo", "")) == "item invalido",
		"item inexistente falha com motivo item invalido, veio \"%s\"" % String(r3.get("motivo", "")))
	# O rival joga sozinho a cada turno, então ele pode já ter fundado a cidade dele.
	var cid_rival := _cidade_do(j, 1)
	if cid_rival < 0:
		cid_rival = _fundar_cidade(j, 1)
	_ok(cid_rival > 0, "existe cidade do rival para o teste de produção, veio %d" % cid_rival)
	if cid_rival > 0:
		var rival: Dictionary = j.cidade_por_id(cid_rival)
		var r4: Dictionary = j.executar({"tipo": "produzir", "cidade": cid_rival, "item": String(barata.id)})
		_ok(not bool(r4.ok), "produzir numa cidade do rival é recusado: " + String(r4.motivo))
		_ok(_fila_da(rival).is_empty(), "a cidade do rival fica com a fila vazia, veio \"%s\"" % _fila_da(rival))

	# Acúmulo: cada turno soma exatamente producao_turno e turnos_restantes acompanha a conta.
	var custo := int(outra.get("custo", 0))
	var detalhe: Dictionary = j.cidade_detalhe(cid)
	_ok(int(detalhe.get("custo", -1)) == custo,
		"cidade_detalhe informa o custo do item, veio %d e esperava %d" % [int(detalhe.get("custo", -1)), custo])
	var soma_ok := true
	var soma_obtida := 0
	var soma_esperada := 0
	var turnos_ok := true
	var turnos_obtido := -1
	var turnos_esperado := -1
	var turnos_feitos := 0
	while turnos_feitos < 3:
		# A fila acumula producao_efetiva, e nao producao_turno: cidade contente entrega 1,25 vez a
		# base e cidade infeliz entrega 0,75, e a prova tem de comparar com o que o turno entrega de
		# verdade. Com a felicidade dos luxos da fatia A1 a cidade nova ja pode nascer contente.
		var prod_antes: int = j.producao_efetiva(cid)
		var prog_antes := int(cidade.progresso)
		if prod_antes <= 0 or prog_antes + prod_antes >= custo:
			break
		j.executar({"tipo": "turno"})
		turnos_feitos += 1
		var prog_agora := int(cidade.progresso)
		# A cidade cresce antes de somar a produção, então o valor do turno é o do fim dele.
		var prod_turno: int = j.producao_efetiva(cid)
		if prog_agora != prog_antes + prod_turno:
			soma_ok = false
			soma_obtida = prog_agora
			soma_esperada = prog_antes + prod_turno
		var d: Dictionary = j.cidade_detalhe(cid)
		turnos_obtido = int(d.get("turnos_restantes", -1))
		turnos_esperado = _turnos_para(custo - prog_agora, prod_turno)
		if turnos_obtido != turnos_esperado:
			turnos_ok = false
	_ok(soma_ok, "o progresso soma producao_turno por turno, veio %d e esperava %d" % [soma_obtida, soma_esperada])
	_ok(turnos_ok, "turnos_restantes bate com a conta, veio %d e esperava %d" % [turnos_obtido, turnos_esperado])
	_ok(turnos_feitos >= 2, "o acúmulo rodou ao menos dois turnos, rodou %d" % turnos_feitos)

	# Conclusão de unidade: a mais barata sai da fila e aparece no tile da cidade ou num vizinho.
	var antes_ids := {}
	for u in j.unidades:
		antes_ids[int(u.id)] = true
	var r5: Dictionary = j.executar({"tipo": "produzir", "cidade": cid, "item": String(barata.id)})
	_ok(bool(r5.ok), "enfileirar a unidade mais barata é aceito: " + String(r5.motivo))
	var entregou := false
	var voltas := 0
	while voltas < 80:
		j.executar({"tipo": "turno"})
		voltas += 1
		if _fila_da(cidade).is_empty():
			entregou = true
			break
	_ok(entregou, "a unidade mais barata conclui, fila \"%s\" com progresso %d" % [_fila_da(cidade), int(cidade.progresso)])
	var novas: Array = []
	for u in j.unidades:
		if not antes_ids.has(int(u.id)):
			novas.append(u)
	_ok(novas.size() >= 1, "a conclusão põe uma unidade nova no mapa, veio %d" % novas.size())
	var no_lugar := false
	var tile_novo := Vector2i(-9999, -9999)
	for u in novas:
		if String(u.tipo) != String(barata.id) or int(u.dono) != 0:
			continue
		tile_novo = u.tile
		if u.tile == cidade.tile or j.mapa.vizinhos(cidade.tile).has(u.tile):
			no_lugar = true
	_ok(no_lugar, "a unidade nova fica no tile da cidade ou num vizinho, veio %s" % str(tile_novo))

	# Conclusão de edifício: entra na cidade e sobe producao_turno pelo rendimento dele.
	var k = _novo()
	var cid2 := _fundar_cidade(k, 0)
	_ok(cid2 > 0, "existe cidade do jogador para o teste de edifício, veio %d" % cid2)
	if cid2 <= 0:
		return
	var cidade2: Dictionary = k.cidade_por_id(cid2)
	var ops2: Array = k.opcoes_producao(0)
	var predio := _predio_barato(ops2, predio_prod)
	_ok(not predio.is_empty(), "há edifício com produção na lista, opções %d" % ops2.size())
	if predio.is_empty():
		return
	var prod_base := k.producao_turno(cid2)
	var r6: Dictionary = k.executar({"tipo": "produzir", "cidade": cid2, "item": String(predio.id)})
	_ok(bool(r6.ok), "enfileirar o edifício é aceito: " + String(r6.motivo))
	var pronto := false
	var voltas_predio := 0
	while voltas_predio < 80:
		k.executar({"tipo": "turno"})
		voltas_predio += 1
		if _fila_da(cidade2).is_empty():
			pronto = true
			break
	var eds2 = cidade2.get("edificios", [])
	var quantos2 := -1
	if eds2 != null:
		quantos2 = eds2.size()
	_ok(pronto, "o edifício conclui, fila \"%s\" com %d edifícios" % [_fila_da(cidade2), quantos2])
	var entrou: bool = eds2 != null and eds2.has(String(predio.id))
	_ok(entrou, "o edifício entra na cidade, edifícios %s" % str(eds2))
	var prod_depois := k.producao_turno(cid2)
	var ganho := int(predio_prod.get(String(predio.id), 0))
	# A produção da cidade passou a sair das casas trabalhadas, então a prova isola a
	# composição em vez da fórmula antiga por população: casas + edifício.
	var casas_depois := int(k.rendimento_da_cidade(cid2).get("producao", 0))
	var esperado := maxi(1, casas_depois) + ganho
	_ok(prod_depois == esperado,
		"producao_turno soma o rendimento do edifício, veio %d e esperava %d" % [prod_depois, esperado])
	_ok(prod_depois >= prod_base + ganho,
		"produção não cai com o edifício pronto, veio %d contra base %d mais %d" % [prod_depois, prod_base, ganho])
	var opcao_erguida := _achar_opcao(k.opcoes_producao(0), String(predio.id))
	_ok(not opcao_erguida.is_empty() and not _livre(opcao_erguida),
		"o edifício erguido aparece bloqueado na lista, bloqueio \"%s\"" % String(opcao_erguida.get("bloqueio", "")))
	var r7: Dictionary = k.executar({"tipo": "produzir", "cidade": cid2, "item": String(predio.id)})
	_ok(not bool(r7.ok), "produzir edifício já erguido é recusado")
	# O motivo da recusa é o motivo real do bloqueio, e não um texto genérico: a recusa lê a mesma
	# consulta que o painel usa, então o jogador sabe o que fazer para desbloquear.
	_ok(String(r7.get("motivo", "")) == "já construído",
		"edifício já erguido falha com o motivo real, veio \"%s\"" % String(r7.get("motivo", "")))
	_ok(String(r7.get("motivo", "")) == String(k.disponibilidade(cid2, String(predio.id)).get("motivo", "")),
		"o motivo da recusa é o de disponibilidade, veio \"%s\"" % String(r7.get("motivo", "")))
	# A outra regra de bloqueio, a tecnologia que falta, também chega inteira na recusa.
	var travado := {}
	for opcao_bruta in k.opcoes_producao(0):
		var opcao_travada: Dictionary = opcao_bruta
		if String(opcao_travada.get("bloqueio", "")).begins_with("exige a tecnologia"):
			travado = opcao_travada
			break
	_ok(not travado.is_empty(), "existe item travado por tecnologia no catálogo do jogador")
	if not travado.is_empty():
		var r8: Dictionary = k.executar({"tipo": "produzir", "cidade": cid2, "item": String(travado.id)})
		_ok(not bool(r8.ok), "produzir item travado por tecnologia é recusado")
		_ok(String(r8.get("motivo", "")) == String(travado.get("bloqueio", "")),
			"a recusa da tecnologia repete o bloqueio do painel, veio \"%s\"" % String(r8.get("motivo", "")))


# ------------------------------------------------------------------ território

func _conferir_territorio_fundacao() -> void:
	var j = _novo()
	var cid := _fundar_cidade(j, 0)
	_ok(cid > 0, "existe cidade do jogador para o teste de territorio, veio %d" % cid)
	if cid <= 0:
		return
	var cidade: Dictionary = j.cidade_por_id(cid)
	var centro: Vector2i = cidade.tile
	var casas: Array = j.tiles_da_cidade(cid)
	_ok(casas.size() == 7, "fundar cria exatamente 7 casas, veio %d" % casas.size())
	# As 7 casas são o centro (distância 0) mais as 6 vizinhas (distância 1).
	var dist_max := 0
	var vizinhas := 0
	for casa_bruta in casas:
		var casa: Vector2i = casa_bruta
		var d := _distancia_hex(centro, casa)
		dist_max = maxi(dist_max, d)
		if d == 1:
			vizinhas += 1
	_ok(dist_max <= 1, "nenhuma casa passa da distancia 1 do centro, maior %d" % dist_max)
	_ok(vizinhas == 6, "as 6 casas em volta do centro ficam a distancia 1, vieram %d" % vizinhas)
	_ok(casas.has(centro), "o centro entra no territorio da cidade")
	_ok(int(cidade.get("raio", -1)) == 1, "cidade nova tem raio 1, veio %d" % int(cidade.get("raio", -1)))
	_ok(int(cidade.get("cultura_gasta", -1)) == 0,
		"cidade nova nao gastou cultura, veio %d" % int(cidade.get("cultura_gasta", -1)))

	# Consultas por casa: dono e cidade saem da mesma tabela que a compra usa.
	var vizinha := Vector2i(-9999, -9999)
	for casa_bruta in casas:
		var casa: Vector2i = casa_bruta
		if casa != centro:
			vizinha = casa
			break
	_ok(vizinha != Vector2i(-9999, -9999), "ha casa de raio 1 fora do centro")
	if vizinha != Vector2i(-9999, -9999):
		_ok(j.cidade_do_tile(vizinha) == cid,
			"cidade_do_tile na casa do raio 1 devolve a mesma cidade, veio %d" % j.cidade_do_tile(vizinha))
		_ok(j.dono_do_tile(vizinha) == 0,
			"dono_do_tile na casa do raio 1 devolve o dono, veio %d" % j.dono_do_tile(vizinha))
	_ok(j.cidade_do_tile(centro) == cid,
		"cidade_do_tile no centro devolve a cidade, veio %d" % j.cidade_do_tile(centro))
	_ok(j.dono_do_tile(centro) == 0,
		"dono_do_tile no centro devolve o jogador, veio %d" % j.dono_do_tile(centro))
	var livre := _casa_livre_a_distancia(j, centro, 2)
	_ok(livre != Vector2i(-9999, -9999), "existe casa livre no raio 2")
	if livre != Vector2i(-9999, -9999):
		_ok(j.dono_do_tile(livre) == -1,
			"dono_do_tile em casa livre do raio 2 devolve -1, veio %d" % j.dono_do_tile(livre))
		_ok(j.cidade_do_tile(livre) == -1,
			"cidade_do_tile em casa livre do raio 2 devolve -1, veio %d" % j.cidade_do_tile(livre))


func _conferir_tiles_da_cidade() -> void:
	var j = _novo()
	var cid := _fundar_cidade(j, 0)
	_ok(cid > 0, "existe cidade do jogador para o teste de tiles_da_cidade, veio %d" % cid)
	if cid <= 0:
		return
	var cidade: Dictionary = j.cidade_por_id(cid)
	var do_campo: Array = cidade.get("tiles", [])
	var devolvidas: Array = j.tiles_da_cidade(cid)
	_ok(_mesmas_casas(do_campo, devolvidas), "tiles_da_cidade bate com o campo tiles da cidade")
	# O array devolvido é cópia: mutar não pode mexer no território guardado na cidade.
	devolvidas.clear()
	_ok(j.tiles_da_cidade(cid).size() == 7,
		"limpar o array devolvido nao esvazia a cidade, veio %d" % j.tiles_da_cidade(cid).size())
	_ok(int(j.cidade_por_id(cid).get("tiles", []).size()) == 7,
		"o campo tiles da cidade continua com 7 casas, veio %d" % int(j.cidade_por_id(cid).get("tiles", []).size()))
	_ok(j.tiles_da_cidade(9999).is_empty(), "tiles_da_cidade de cidade inexistente devolve lista vazia")


func _conferir_compra_de_casa() -> void:
	var j = _novo()
	var cid := _fundar_cidade(j, 0)
	_ok(cid > 0, "existe cidade do jogador para o teste de compra, veio %d" % cid)
	if cid <= 0:
		return
	var cidade: Dictionary = j.cidade_por_id(cid)
	var preco_inicial: int = j.preco_do_tile(cid)
	# O preço sai de custo_de_compra_de_tile com n = casas possuídas. A cidade nasce com 7,
	# então a primeira compra custa 8 + 3*7 + 7*7 = 78, e não os 8 do caso n = 0.
	var esperado_inicial: int = TERRITORIO.custo_de_compra_de_tile(7)
	_ok(preco_inicial == esperado_inicial,
		"o preco da primeira compra segue o modulo, veio %d e esperava %d" % [preco_inicial, esperado_inicial])
	_ok(preco_inicial == 78, "a primeira compra numa cidade nova custa 78, veio %d" % preco_inicial)

	# Tesouro provido: os 20 de ouro do início não pagam 78, e a prova precisa de ouro suficiente.
	var ouro_antes := preco_inicial + 40
	var jog: Dictionary = j.jogador(0)
	jog.ouro = ouro_antes
	var alvo := _vizinha_livre(j, cid)
	_ok(alvo != Vector2i(-9999, -9999), "ha casa livre encostada no territorio para comprar")
	if alvo == Vector2i(-9999, -9999):
		return
	var casas_antes := int(cidade.get("tiles", []).size())
	var r: Dictionary = j.executar({"tipo": "comprar_tile", "cidade": cid, "alvo": alvo, "jogador": 0})
	_ok(bool(r.ok), "compra com ouro suficiente e aceita: " + String(r.motivo))
	_ok(int(j.jogador(0).ouro) == ouro_antes - preco_inicial,
		"o ouro cai exatamente o preco, veio %d e esperava %d" % [int(j.jogador(0).ouro), ouro_antes - preco_inicial])
	_ok(j.cidade_do_tile(alvo) == cid,
		"a casa comprada passa a responder cidade_do_tile, veio %d" % j.cidade_do_tile(alvo))
	_ok(int(cidade.get("tiles", []).size()) == casas_antes + 1,
		"o territorio cresce em 1, veio %d" % int(cidade.get("tiles", []).size()))
	var preco_depois: int = j.preco_do_tile(cid)
	_ok(preco_depois > preco_inicial,
		"o preco sobe depois de uma compra, veio %d contra %d" % [preco_depois, preco_inicial])
	_ok(preco_depois == TERRITORIO.custo_de_compra_de_tile(casas_antes + 1),
		"o preco depois da compra segue o modulo, veio %d e esperava %d" % [preco_depois, TERRITORIO.custo_de_compra_de_tile(casas_antes + 1)])

	# Comprar a mesma casa duas vezes: a segunda é recusada.
	var casas_agora := int(cidade.get("tiles", []).size())
	var r2: Dictionary = j.executar({"tipo": "comprar_tile", "cidade": cid, "alvo": alvo, "jogador": 0})
	_ok(not bool(r2.ok), "comprar de novo a mesma casa e recusado")
	_ok(not String(r2.get("motivo", "")).is_empty(),
		"a recusa da segunda compra traz motivo, veio \"%s\"" % String(r2.get("motivo", "")))
	_ok(int(cidade.get("tiles", []).size()) == casas_agora,
		"a recusa nao muda o territorio, veio %d" % int(cidade.get("tiles", []).size()))

	# Casa a distância 3, livre e sem encostar em nada: recusada por não encostar.
	var longe := _casa_livre_sem_encosto(j, cid, 3)
	_ok(longe != Vector2i(-9999, -9999), "existe casa livre a distancia 3 sem encostar no territorio")
	if longe != Vector2i(-9999, -9999):
		var ouro_guardado := int(j.jogador(0).ouro)
		var r3: Dictionary = j.executar({"tipo": "comprar_tile", "cidade": cid, "alvo": longe, "jogador": 0})
		_ok(not bool(r3.ok), "comprar casa que nao encosta no territorio e recusado")
		_ok(String(r3.get("motivo", "")) == "casa não encosta no território",
			"a recusa de casa longe traz o motivo certo, veio \"%s\"" % String(r3.get("motivo", "")))
		_ok(int(j.jogador(0).ouro) == ouro_guardado, "a recusa de casa longe nao cobra ouro")


func _conferir_compra_outra_cidade() -> void:
	var j = _novo()
	var cid_a := _fundar_cidade(j, 0)
	_ok(cid_a > 0, "existe a primeira cidade para a disputa de casa, veio %d" % cid_a)
	if cid_a <= 0:
		return
	var cidade_a: Dictionary = j.cidade_por_id(cid_a)
	var par: Dictionary = _par_de_cidades(j, cidade_a.tile)
	_ok(not par.is_empty(), "existe segundo centro a distancia 4 com casa encostada nas duas cidades")
	if par.is_empty():
		return
	var centro_b: Vector2i = par.get("centro", Vector2i(-9999, -9999))
	var casa: Vector2i = par.get("casa", Vector2i(-9999, -9999))
	# A partida começa com um colono só. Em vez de gastar trinta turnos de produção, o teste
	# usa o próprio construtor de unidade da simulação para pôr o colono na casa escolhida.
	var id_colono := int(j._criar_unidade(0, "colono", centro_b, 2))
	var fundou: Dictionary = j.executar({"tipo": "fundar", "unidade": id_colono, "jogador": 0})
	_ok(bool(fundou.ok), "a segunda cidade do mesmo jogador e fundada: " + String(fundou.motivo))
	var cidade_b: Dictionary = j.cidade_no_tile(centro_b)
	_ok(not cidade_b.is_empty(), "a segunda cidade aparece no mapa")
	if cidade_b.is_empty():
		return
	var cid_b := int(cidade_b.id)
	_ok(_encosta(j, cid_a, casa), "a casa disputada encosta no territorio da primeira cidade")
	_ok(_encosta(j, cid_b, casa), "a casa disputada encosta no territorio da segunda cidade")
	var jog: Dictionary = j.jogador(0)
	jog.ouro = 500
	var r: Dictionary = j.executar({"tipo": "comprar_tile", "cidade": cid_a, "alvo": casa, "jogador": 0})
	_ok(bool(r.ok), "a primeira cidade compra a casa disputada: " + String(r.motivo))
	_ok(j.cidade_do_tile(casa) == cid_a,
		"a casa comprada pertence a primeira cidade, veio %d" % j.cidade_do_tile(casa))
	var r2: Dictionary = j.executar({"tipo": "comprar_tile", "cidade": cid_b, "alvo": casa, "jogador": 0})
	_ok(not bool(r2.ok), "a segunda cidade nao compra a casa que ja e da primeira")
	_ok(String(r2.get("motivo", "")) == "casa já tem dono",
		"a recusa de casa de outra cidade traz o motivo certo, veio \"%s\"" % String(r2.get("motivo", "")))


func _conferir_compra_sem_ouro() -> void:
	var j = _novo()
	var cid := _fundar_cidade(j, 0)
	_ok(cid > 0, "existe cidade do jogador para o teste de ouro curto, veio %d" % cid)
	if cid <= 0:
		return
	var cidade: Dictionary = j.cidade_por_id(cid)
	var ouro_antes := int(j.jogador(0).ouro)
	var preco: int = j.preco_do_tile(cid)
	_ok(ouro_antes < preco, "o ouro inicial nao paga a primeira casa, %d contra %d" % [ouro_antes, preco])
	var alvo := _vizinha_livre(j, cid)
	_ok(alvo != Vector2i(-9999, -9999), "ha casa livre encostada para a compra sem ouro")
	if alvo == Vector2i(-9999, -9999):
		return
	var casas_antes := int(cidade.get("tiles", []).size())
	var r: Dictionary = j.executar({"tipo": "comprar_tile", "cidade": cid, "alvo": alvo, "jogador": 0})
	_ok(not bool(r.ok), "compra com ouro insuficiente e recusada")
	_ok(String(r.get("motivo", "")) == "ouro insuficiente",
		"a recusa por ouro traz o motivo certo, veio \"%s\"" % String(r.get("motivo", "")))
	_ok(int(j.jogador(0).ouro) == ouro_antes,
		"a recusa por ouro nao mexe no tesouro, veio %d" % int(j.jogador(0).ouro))
	_ok(int(cidade.get("tiles", []).size()) == casas_antes,
		"a recusa por ouro nao mexe no territorio, veio %d" % int(cidade.get("tiles", []).size()))


func _conferir_compra_rival() -> void:
	var j = _novo()
	var cid := _fundar_cidade(j, 1)
	_ok(cid > 0, "existe cidade do rival para o teste de compra, veio %d" % cid)
	if cid <= 0:
		return
	var cidade: Dictionary = j.cidade_por_id(cid)
	var centro: Vector2i = cidade.tile
	var alvo := _casa_livre_a_distancia(j, centro, 2)
	_ok(alvo != Vector2i(-9999, -9999), "ha casa livre no raio 2 da cidade rival")
	if alvo == Vector2i(-9999, -9999):
		return
	var casas_antes := int(cidade.get("tiles", []).size())
	var r: Dictionary = j.executar({"tipo": "comprar_tile", "cidade": cid, "alvo": alvo, "jogador": 0})
	_ok(not bool(r.ok), "compra numa cidade do rival e recusada")
	_ok(String(r.get("motivo", "")) == "cidade de outro jogador",
		"a recusa em cidade do rival traz o motivo certo, veio \"%s\"" % String(r.get("motivo", "")))
	_ok(int(cidade.get("tiles", []).size()) == casas_antes,
		"a recusa em cidade do rival nao mexe no territorio dela, veio %d" % int(cidade.get("tiles", []).size()))


func _conferir_cultura_expansao() -> void:
	# Cultura compra casa sozinha no turno, com preço próprio e contabilidade em cultura_gasta.
	var j = _novo()
	var cid := _fundar_cidade(j, 0)
	_ok(cid > 0, "existe cidade do jogador para o teste de cultura, veio %d" % cid)
	if cid <= 0:
		return
	var cidade: Dictionary = j.cidade_por_id(cid)
	var casas_antes := int(cidade.get("tiles", []).size())
	var custo: int = j.cultura_para_expandir(cid)
	var esperado: int = TERRITORIO.custo_de_expansao_de_cultura(casas_antes)
	_ok(custo == esperado,
		"o custo da expansao segue o modulo, veio %d e esperava %d" % [custo, esperado])
	var cultura_gasta_antes := int(cidade.get("cultura_gasta", -1))
	var renda: Dictionary = j.rendimento(0)
	var cultura_turno := int(renda.cultura)
	var jog: Dictionary = j.jogador(0)
	jog.cultura = custo
	j.executar({"tipo": "turno"})
	_ok(int(cidade.get("tiles", []).size()) == casas_antes + 1,
		"a expansao por cultura cresce o territorio em 1, veio %d" % int(cidade.get("tiles", []).size()))
	_ok(int(jog.cultura) == cultura_turno,
		"a cultura cai pelo custo e sobra o rendimento do turno, veio %d e esperava %d" % [int(jog.cultura), cultura_turno])
	_ok(int(cidade.get("cultura_gasta", -1)) == cultura_gasta_antes + custo,
		"cultura_gasta soma o custo, veio %d" % int(cidade.get("cultura_gasta", -1)))
	_ok(_tem_evento(j, "fronteira", String(cidade.nome)), "o turno avisa a fronteira da cidade")
	_ok(_raio_bate_com_as_casas(j, cid), "o raio acompanha a casa mais distante do territorio")


func _conferir_cultura_sem_expansao() -> void:
	var j = _novo()
	var cid := _fundar_cidade(j, 0)
	_ok(cid > 0, "existe cidade do jogador para o teste de cultura curta, veio %d" % cid)
	if cid <= 0:
		return
	var cidade: Dictionary = j.cidade_por_id(cid)
	var casas_antes := int(cidade.get("tiles", []).size())
	var custo: int = j.cultura_para_expandir(cid)
	var renda: Dictionary = j.rendimento(0)
	var cultura_turno := int(renda.cultura)
	_ok(cultura_turno < custo,
		"o rendimento do turno nao paga a expansao, %d contra %d" % [cultura_turno, custo])
	var jog: Dictionary = j.jogador(0)
	jog.cultura = 0
	j.executar({"tipo": "turno"})
	_ok(int(cidade.get("tiles", []).size()) == casas_antes,
		"sem cultura a fronteira nao cresce, veio %d" % int(cidade.get("tiles", []).size()))
	_ok(int(jog.cultura) == cultura_turno,
		"sem expansao a cultura so soma o rendimento, veio %d e esperava %d" % [int(jog.cultura), cultura_turno])
	_ok(int(cidade.get("cultura_gasta", -1)) == 0,
		"sem expansao cultura_gasta continua zero, veio %d" % int(cidade.get("cultura_gasta", -1)))
	_ok(not _tem_evento(j, "fronteira", String(cidade.nome)),
		"sem cultura nenhum aviso de fronteira para a cidade")


func _conferir_casas_unicas() -> void:
	# Depois de compras e expansões, nenhuma casa pode aparecer em duas cidades.
	var j = _novo()
	var cid_a := _fundar_cidade(j, 0)
	_ok(cid_a > 0, "existe a primeira cidade do teste de casa unica, veio %d" % cid_a)
	if cid_a <= 0:
		return
	var cidade_a: Dictionary = j.cidade_por_id(cid_a)
	var par: Dictionary = _par_de_cidades(j, cidade_a.tile)
	_ok(not par.is_empty(), "existe segundo centro a distancia 4 para a prova de casa unica")
	if par.is_empty():
		return
	var centro_b: Vector2i = par.get("centro", Vector2i(-9999, -9999))
	var id_colono := int(j._criar_unidade(0, "colono", centro_b, 2))
	var fundou: Dictionary = j.executar({"tipo": "fundar", "unidade": id_colono, "jogador": 0})
	_ok(bool(fundou.ok), "a segunda cidade do mesmo jogador e fundada para a prova: " + String(fundou.motivo))
	var cidade_b: Dictionary = j.cidade_no_tile(centro_b)
	_ok(not cidade_b.is_empty(), "a segunda cidade da prova aparece no mapa")
	if cidade_b.is_empty():
		return
	var cid_b := int(cidade_b.id)
	var jog: Dictionary = j.jogador(0)
	jog.ouro = 500
	var compra_a: Dictionary = j.executar({"tipo": "comprar_tile", "cidade": cid_a, "alvo": _vizinha_livre(j, cid_a), "jogador": 0})
	var compra_b: Dictionary = j.executar({"tipo": "comprar_tile", "cidade": cid_b, "alvo": _vizinha_livre(j, cid_b), "jogador": 0})
	_ok(bool(compra_a.ok) and bool(compra_b.ok),
		"as duas cidades compram uma casa cada: %s %s" % [String(compra_a.motivo), String(compra_b.motivo)])
	jog.cultura = 500
	j.executar({"tipo": "turno"})
	j.executar({"tipo": "turno"})
	var dona := {}
	var repetida := Vector2i(-9999, -9999)
	var total := 0
	for c in j.cidades:
		var cidade: Dictionary = c
		for casa_bruta in j.tiles_da_cidade(int(cidade.id)):
			var casa: Vector2i = casa_bruta
			if dona.has(casa):
				repetida = casa
			dona[casa] = int(cidade.id)
			total += 1
	_ok(repetida == Vector2i(-9999, -9999), "nenhuma casa esta em duas cidades, repetida %s" % str(repetida))
	_ok(total == dona.size(), "o total de casas bate com as casas distintas, %d e %d" % [total, dona.size()])
	_ok(j.tiles_da_cidade(cid_a).size() > 7 or j.tiles_da_cidade(cid_b).size() > 7,
		"a prova tem expansao de verdade, casas %d e %d" % [j.tiles_da_cidade(cid_a).size(), j.tiles_da_cidade(cid_b).size()])
	var consulta_ok := true
	for c in j.cidades:
		var cidade: Dictionary = c
		for casa_bruta in j.tiles_da_cidade(int(cidade.id)):
			var casa: Vector2i = casa_bruta
			if j.cidade_do_tile(casa) != int(cidade.id):
				consulta_ok = false
	_ok(consulta_ok, "cidade_do_tile confirma a cidade dona de cada casa")


func _conferir_territorio_determinismo() -> void:
	# Duas partidas da mesma semente, com os mesmos comandos, terminam na mesma assinatura.
	var a = _novo(SEMENTE_TERRITORIO)
	var b = _novo(SEMENTE_TERRITORIO)
	var colono := _id_do_colono(a, 0)
	_ok(colono > 0, "o jogador comeca com colono na semente %d" % SEMENTE_TERRITORIO)
	if colono <= 0:
		return
	var fundou_a: Dictionary = a.executar({"tipo": "fundar", "unidade": colono})
	var fundou_b: Dictionary = b.executar({"tipo": "fundar", "unidade": colono})
	_ok(bool(fundou_a.ok) and bool(fundou_b.ok), "as duas partidas fundam a cidade")
	a.executar({"tipo": "turno"})
	b.executar({"tipo": "turno"})
	_ok(a.assinatura() == b.assinatura(), "mesma semente e mesmos comandos dao a mesma assinatura")
	var cid := _cidade_do(a, 0)
	var alvo := _vizinha_livre(a, cid)
	_ok(alvo != Vector2i(-9999, -9999), "ha casa livre para a compra deterministica")
	if alvo == Vector2i(-9999, -9999):
		return
	var jog_a: Dictionary = a.jogador(0)
	var jog_b: Dictionary = b.jogador(0)
	jog_a.ouro = 500
	jog_b.ouro = 500
	var antes_b := b.assinatura()
	var compra_a: Dictionary = a.executar({"tipo": "comprar_tile", "cidade": cid, "alvo": alvo, "jogador": 0})
	var compra_b: Dictionary = b.executar({"tipo": "comprar_tile", "cidade": cid, "alvo": alvo, "jogador": 0})
	_ok(bool(compra_a.ok) and bool(compra_b.ok), "as duas partidas compram a mesma casa")
	_ok(a.assinatura() == b.assinatura(), "comprar a mesma casa nas duas partidas mantem a assinatura igual")
	_ok(a.assinatura() != antes_b, "trocar o dono de uma casa muda a assinatura")


func _fundar_cidade(j, dono: int) -> int:
	var colono := {}
	for u in j.unidades:
		if String(u.tipo) == "colono" and int(u.dono) == dono:
			colono = u
			break
	if colono.is_empty():
		return -1
	var p: Vector2i = colono.tile
	var r: Dictionary = j.executar({"tipo": "fundar", "unidade": int(colono.id), "jogador": dono})
	if not bool(r.ok):
		return -1
	var c: Dictionary = j.cidade_no_tile(p)
	if c.is_empty():
		return -1
	return int(c.id)


func _cidade_do(j, dono: int) -> int:
	for c in j.cidades:
		if int(c.dono) == dono:
			return int(c.id)
	return -1


# Distância hexagonal na axial, a mesma regra de territorio.tiles_do_raio:
# max(|dx|, |dy|, |dx + dy|).
func _distancia_hex(a: Vector2i, b: Vector2i) -> int:
	var dx := b.x - a.x
	var dy := b.y - a.y
	return maxi(absi(dx), maxi(absi(dy), absi(dx + dy)))


# Primeira casa do mapa a essa distância do centro que ainda não tem dono, na ordem y e x.
func _casa_livre_a_distancia(j, centro: Vector2i, distancia: int) -> Vector2i:
	for linha in range(int(j.mapa.altura)):
		for coluna in range(int(j.mapa.largura)):
			var p := Vector2i(coluna, linha)
			if _distancia_hex(centro, p) == distancia and j.cidade_do_tile(p) < 0:
				return p
	return Vector2i(-9999, -9999)


# Casa livre a essa distância que também não encosta em nenhuma casa da cidade.
func _casa_livre_sem_encosto(j, cidade_id: int, distancia: int) -> Vector2i:
	var cidade: Dictionary = j.cidade_por_id(cidade_id)
	if cidade.is_empty():
		return Vector2i(-9999, -9999)
	var centro: Vector2i = cidade.tile
	for linha in range(int(j.mapa.altura)):
		for coluna in range(int(j.mapa.largura)):
			var p := Vector2i(coluna, linha)
			if _distancia_hex(centro, p) != distancia:
				continue
			if j.cidade_do_tile(p) >= 0:
				continue
			if _encosta(j, cidade_id, p):
				continue
			return p
	return Vector2i(-9999, -9999)


# Primeira casa livre vizinha do território, na ordem em que o território foi montado.
func _vizinha_livre(j, cidade_id: int) -> Vector2i:
	for casa_bruta in j.tiles_da_cidade(cidade_id):
		var casa: Vector2i = casa_bruta
		for vizinha_bruta in j.mapa.vizinhos(casa):
			var vizinha: Vector2i = vizinha_bruta
			if j.cidade_do_tile(vizinha) < 0:
				return vizinha
	return Vector2i(-9999, -9999)


func _encosta(j, cidade_id: int, p: Vector2i) -> bool:
	for casa_bruta in j.tiles_da_cidade(cidade_id):
		var casa: Vector2i = casa_bruta
		if j.mapa.vizinhos(casa).has(p):
			return true
	return false


# Par de centros a distância 4 com uma casa a distância 2 dos dois: essa casa encosta nos
# dois territórios de raio 1 e serve para provar a disputa entre cidades.
func _par_de_cidades(j, centro_a: Vector2i) -> Dictionary:
	for linha in range(int(j.mapa.altura)):
		for coluna in range(int(j.mapa.largura)):
			var centro_b := Vector2i(coluna, linha)
			if _distancia_hex(centro_a, centro_b) != 4:
				continue
			if not bool(j.mapa.passavel(centro_b)):
				continue
			if not j.cidade_no_tile(centro_b).is_empty():
				continue
			if not j.unidade_no_tile(centro_b).is_empty():
				continue
			var casa := _casa_entre(j, centro_a, centro_b)
			if casa.x >= 0:
				return {"centro": centro_b, "casa": casa}
	return {}


func _casa_entre(j, a: Vector2i, b: Vector2i) -> Vector2i:
	for linha in range(int(j.mapa.altura)):
		for coluna in range(int(j.mapa.largura)):
			var p := Vector2i(coluna, linha)
			if _distancia_hex(a, p) != 2 or _distancia_hex(b, p) != 2:
				continue
			if j.cidade_do_tile(p) >= 0:
				continue
			return p
	return Vector2i(-1, -1)


func _mesmas_casas(a: Array, b: Array) -> bool:
	if a.size() != b.size():
		return false
	var vistas := {}
	for casa_bruta in a:
		vistas[casa_bruta] = true
	for casa_bruta in b:
		if not vistas.has(casa_bruta):
			return false
	return true


func _id_do_colono(j, dono: int) -> int:
	for u in j.unidades:
		var unidade: Dictionary = u
		if String(unidade.tipo) == "colono" and int(unidade.dono) == dono:
			return int(unidade.id)
	return -1


func _tem_evento(j, tipo: String, trecho: String) -> bool:
	for e in j.eventos:
		var evento: Dictionary = e
		if String(evento.get("tipo", "")) == tipo and String(evento.get("texto", "")).contains(trecho):
			return true
	return false


# O raio guardado na cidade é o da casa mais distante, com piso 1 para a cidade nova.
func _raio_bate_com_as_casas(j, cidade_id: int) -> bool:
	var cidade: Dictionary = j.cidade_por_id(cidade_id)
	if cidade.is_empty():
		return false
	var centro: Vector2i = cidade.tile
	var maior := 1
	for casa_bruta in j.tiles_da_cidade(cidade_id):
		var casa: Vector2i = casa_bruta
		maior = maxi(maior, _distancia_hex(centro, casa))
	return int(cidade.get("raio", -1)) == maior


func _fila_da(cidade: Dictionary) -> String:
	var f = cidade.get("fila", "")
	if f == null:
		return ""
	if f is Array:
		if f.is_empty():
			return ""
		var primeiro = f[0]
		if primeiro is Dictionary:
			return String(primeiro.get("id", ""))
		return String(primeiro)
	return String(f)


func _livre(op: Dictionary) -> bool:
	var b = op.get("bloqueio", "")
	if b == null:
		return true
	if b is bool:
		return not bool(b)
	return String(b).is_empty()


func _achar_opcao(opcoes: Array, item: String) -> Dictionary:
	for op in opcoes:
		if op is Dictionary and String(op.get("id", "")) == item:
			return op
	return {}


func _opcao_barata(opcoes: Array, tipo: String) -> Dictionary:
	var melhor := {}
	for op in opcoes:
		if not (op is Dictionary) or not _livre(op):
			continue
		if tipo != "" and String(op.get("tipo", "")) != tipo:
			continue
		if melhor.is_empty() or int(melhor.get("custo", 0)) > int(op.get("custo", 0)):
			melhor = op
	return melhor


func _opcao_cara(opcoes: Array) -> Dictionary:
	var melhor := {}
	for op in opcoes:
		if not (op is Dictionary) or not _livre(op):
			continue
		if melhor.is_empty() or int(melhor.get("custo", 0)) < int(op.get("custo", 0)):
			melhor = op
	return melhor


func _predio_barato(opcoes: Array, producao: Dictionary) -> Dictionary:
	var melhor := {}
	for op in opcoes:
		if not (op is Dictionary) or not _livre(op):
			continue
		if String(op.get("tipo", "")) != "edificio":
			continue
		if int(producao.get(String(op.get("id", "")), 0)) <= 0:
			continue
		if melhor.is_empty() or int(melhor.get("custo", 0)) > int(op.get("custo", 0)):
			melhor = op
	return melhor


func _producao_dos_edificios() -> Dictionary:
	var saida := {}
	var bruto := FileAccess.get_file_as_string("res://data/sim/edificios.json")
	var lista = JSON.parse_string(bruto)
	if lista is Array:
		for item in lista:
			if not (item is Dictionary):
				continue
			var rend: Dictionary = item.get("rendimento", {})
			saida[String(item.get("id", ""))] = int(rend.get("producao", 0))
	return saida


func _turnos_para(falta: int, prod: int) -> int:
	if falta <= 0:
		return 0
	if prod <= 0:
		return -1
	return int(ceil(float(falta) / float(prod)))


# ------------------------------------------------------------------ ajuda da névoa de guerra

# As origens que o jogo usa no cálculo da visão do jogador, com o raio de cada uma: a
# unidade pelo tipo e pelo relevo da casa dela, a cidade pelo relevo do centro, e cada casa
# do território com raio zero. Escrito aqui de propósito para a prova não chamar a conta
# que está provando.
func _origens_da_visao(j) -> Array:
	var origens := []
	for u in j.unidades:
		if int(u.dono) != 0:
			continue
		origens.append({"tile": u.tile, "raio": VISAO.raio_de(String(u.tipo), j.mapa.nivel(u.tile))})
	for c in j.cidades:
		if int(c.dono) != 0:
			continue
		origens.append({"tile": c.tile, "raio": VISAO.raio_da_cidade(j.mapa.nivel(c.tile))})
		for casa_bruta in c.tiles:
			origens.append({"tile": casa_bruta, "raio": 0})
	return origens


# Conjunto de casas no mesmo formato que o módulo da visão usa: Vector2i como chave.
func _conjunto_de(casas: Array) -> Dictionary:
	var conjunto := {}
	for casa_bruta in casas:
		conjunto[casa_bruta] = true
	return conjunto


func _mesmo_conjunto(a: Dictionary, b: Dictionary) -> bool:
	if a.size() != b.size():
		return false
	for casa_bruta in a.keys():
		if not b.has(casa_bruta):
			return false
	return true


# Toda casa da segunda lista continua na primeira: é a prova de que nada saiu do conjunto.
func _contem_todas(depois: Array, antes: Array) -> bool:
	var conjunto := _conjunto_de(depois)
	for casa_bruta in antes:
		if not conjunto.has(casa_bruta):
			return false
	return true


# Só as casas da lista que ainda não estavam no conjunto conhecido.
func _so_novas(casas: Array, conhecidas: Dictionary) -> Dictionary:
	var novas := {}
	for casa_bruta in casas:
		if not conhecidas.has(casa_bruta):
			novas[casa_bruta] = true
	return novas


# Primeira unidade do jogador, filtrada pelo tipo quando o tipo é dito.
func _unidade_do_jogador(j, tipo := "") -> Dictionary:
	for u in j.unidades:
		if int(u.dono) != 0:
			continue
		if tipo != "" and String(u.tipo) != tipo:
			continue
		return u
	return {}


# Casa de cada peça do jogo, unidade e cidade, na ordem em que estão nas listas. Sem dono pedido,
# a lista é a das peças dos povos: guarnição de cidade-estado e bárbaro (dono negativo, C7 e C8)
# ficam de fora, porque a prova que usa esta lista procura casa longe das peças de quem joga.
func _casas_das_pecas(j, dono := -1) -> Array:
	var casas := []
	for u in j.unidades:
		if (dono < 0 and int(u.dono) >= 0) or int(u.dono) == dono:
			casas.append(u.tile)
	for c in j.cidades:
		if (dono < 0 and int(c.dono) >= 0) or int(c.dono) == dono:
			casas.append(c.tile)
	return casas


# Retrato das peças do jogador: prova que o turno não mexeu no tabuleiro dele.
func _pecas_do_jogador(j) -> String:
	var partes := PackedStringArray()
	for u in j.unidades:
		if int(u.dono) == 0:
			partes.append("%d:%s:%d,%d" % [int(u.id), String(u.tipo), int(u.tile.x), int(u.tile.y)])
	for c in j.cidades:
		if int(c.dono) == 0:
			partes.append("cidade:%d:%d,%d" % [int(c.id), int(c.tile.x), int(c.tile.y)])
	return "|".join(partes)


# Casa onde uma peça pode entrar: passável, sem unidade e sem cidade em cima.
func _livre_para_peca(j, p: Vector2i) -> bool:
	return j.mapa.passavel(p) and j.unidade_no_tile(p).is_empty() and j.cidade_no_tile(p).is_empty()


# A melhor jogada de um passo para longe do resto do exército: a unidade e a vizinha que
# deixam a maior distância mínima até as outras peças do jogador.
func _passo_para_longe(j) -> Dictionary:
	var melhor := {}
	var melhor_distancia := -1
	for u in j.unidades:
		if int(u.dono) != 0 or int(u.movimentos) <= 0:
			continue
		var alvos := []
		for outra in j.unidades:
			if int(outra.dono) == 0 and int(outra.id) != int(u.id):
				alvos.append(outra.tile)
		for c in j.cidades:
			if int(c.dono) == 0:
				alvos.append(c.tile)
		for vizinha_bruta in j.mapa.vizinhos(u.tile):
			var vizinha: Vector2i = vizinha_bruta
			if not _livre_para_peca(j, vizinha):
				continue
			var menor := 99
			for alvo_bruto in alvos:
				var alvo: Vector2i = alvo_bruto
				menor = mini(menor, _distancia_hex(vizinha, alvo))
			if menor > melhor_distancia:
				melhor_distancia = menor
				melhor = {"unidade": int(u.id), "destino": vizinha, "distancia": menor}
	return melhor


# Vizinha passável e livre que fica mais longe de todas as casas da lista.
func _vizinha_mais_longe(j, origem: Vector2i, alvos: Array) -> Vector2i:
	var melhor := Vector2i(-9999, -9999)
	var melhor_distancia := -1
	for vizinha_bruta in j.mapa.vizinhos(origem):
		var vizinha: Vector2i = vizinha_bruta
		if not _livre_para_peca(j, vizinha):
			continue
		var menor := 99
		for alvo_bruto in alvos:
			var alvo: Vector2i = alvo_bruto
			menor = mini(menor, _distancia_hex(vizinha, alvo))
		if menor > melhor_distancia:
			melhor_distancia = menor
			melhor = vizinha
	return melhor


# Anda até o limite de passos, sempre para a vizinha que mais afasta a unidade do alvo.
# Devolve quantos passos foram aceitos.
func _afastar(j, unidade_id: int, alvo: Vector2i, passos: int) -> int:
	var aceitos := 0
	for i in range(passos):
		var u: Dictionary = j.unidade_por_id(unidade_id)
		if u.is_empty() or int(u.movimentos) <= 0:
			break
		var atual: Vector2i = u.tile
		var melhor := _vizinha_mais_longe(j, atual, [alvo])
		if melhor == Vector2i(-9999, -9999):
			break
		if _distancia_hex(melhor, alvo) <= _distancia_hex(atual, alvo):
			break
		var r: Dictionary = j.executar({"tipo": "mover", "unidade": unidade_id, "destino": melhor})
		if not bool(r.ok):
			break
		aceitos += 1
	return aceitos


# Primeira casa passável, sem unidade e sem cidade a distância mínima de todas as casas da
# lista, na ordem do mapa. A sentinela avisa quando não existe.
func _casa_vazia_longe(j, origens: Array, minimo: int) -> Vector2i:
	for linha in range(int(j.mapa.altura)):
		for coluna in range(int(j.mapa.largura)):
			var p := Vector2i(coluna, linha)
			if not _livre_para_peca(j, p):
				continue
			var longe := true
			for origem_bruta in origens:
				var origem: Vector2i = origem_bruta
				if _distancia_hex(origem, p) < minimo:
					longe = false
					break
			if longe:
				return p
	return Vector2i(-9999, -9999)


# Primeira casa passável de relevo alto o bastante para o bônus de altitude da visão que
# também fique longe das casas da lista, na ordem do mapa.
func _casa_alta(j, longe_de := [], minimo := 0) -> Vector2i:
	for linha in range(int(j.mapa.altura)):
		for coluna in range(int(j.mapa.largura)):
			var p := Vector2i(coluna, linha)
			if not j.mapa.passavel(p) or j.mapa.nivel(p) < VISAO.NIVEL_QUE_AUMENTA:
				continue
			var longe := true
			for origem_bruta in longe_de:
				var origem: Vector2i = origem_bruta
				if _distancia_hex(origem, p) < minimo:
					longe = false
					break
			if longe:
				return p
	return Vector2i(-9999, -9999)


# Primeira vizinha do centro passável e livre, para encostar o atacante na cidade.
func _vizinha_do_centro(j, centro: Vector2i) -> Vector2i:
	for vizinha_bruta in j.mapa.vizinhos(centro):
		var vizinha: Vector2i = vizinha_bruta
		if _livre_para_peca(j, vizinha):
			return vizinha
	return Vector2i(-9999, -9999)


# ------------------------------------------------------------------ ajuda das regras da névoa
# Varreduras do mapa para as provas que dependem da borda, do relevo e da vista de agora.
# Nenhuma coordenada fixa: a sentinela avisa quando o cenário não existe no mapa.

# Primeira casa passável e livre na borda do mapa cujo alcance bruto passa do mapa. A borda é
# varrida no mapa, sem coordenada fixa, e o raio é o do guerreiro, que é o tipo que a prova
# da borda planta na casa.
func _borda_livre(j) -> Vector2i:
	for linha in range(int(j.mapa.altura)):
		for coluna in range(int(j.mapa.largura)):
			var p := Vector2i(coluna, linha)
			var eh_borda := p.x == 0 or p.y == 0 \
				or p.x == int(j.mapa.largura) - 1 or p.y == int(j.mapa.altura) - 1
			if not eh_borda or not _livre_para_peca(j, p):
				continue
			var raio := VISAO.raio_de("guerreiro", j.mapa.nivel(p))
			for casa_bruta in VISAO.alcance(p, raio):
				if not j.mapa.existe(casa_bruta):
					return p
	return Vector2i(-9999, -9999)


# Menor distância hexagonal de uma casa até as casas da lista.
func _distancia_minima(p: Vector2i, casas: Array) -> int:
	var menor := 9999
	for casa_bruta in casas:
		menor = mini(menor, _distancia_hex(p, casa_bruta))
	return menor


# Cenário do ataque a alvo explorado e fora da vista: a casa do alvo, o posto de onde a
# artilharia vê o alvo a duas casas, o posto de onde ela não vê a três casas (no chão, para
# o raio ser dois) e o posto vizinho do segundo de onde ela volta a ver. Tudo varrido no
# mapa, sem coordenada fixa.
func _cenario_fora_de_vista(j) -> Dictionary:
	var casas: Array = _casas_das_pecas(j)
	for linha in range(int(j.mapa.altura)):
		for coluna in range(int(j.mapa.largura)):
			var alvo := Vector2i(coluna, linha)
			if not _livre_para_peca(j, alvo) or _distancia_minima(alvo, casas) < 10:
				continue
			for perto_bruto in VISAO.alcance(alvo, 2):
				var perto: Vector2i = perto_bruto
				if _distancia_hex(alvo, perto) != 2:
					continue
				if not _livre_para_peca(j, perto) or _distancia_minima(perto, casas) < 8:
					continue
				for longe_bruto in j.mapa.vizinhos(perto):
					var longe: Vector2i = longe_bruto
					if _distancia_hex(alvo, longe) != 3:
						continue
					if j.mapa.nivel(longe) >= VISAO.NIVEL_QUE_AUMENTA:
						continue
					if not _livre_para_peca(j, longe) or _distancia_minima(longe, casas) < 8:
						continue
					for volta_bruta in j.mapa.vizinhos(longe):
						var volta: Vector2i = volta_bruta
						if volta == perto or _distancia_hex(alvo, volta) != 2:
							continue
						if not _livre_para_peca(j, volta):
							continue
						return {"alvo": alvo, "perto": perto, "longe": longe, "volta": volta}
	return {}


# Primeira casa livre a essa distância exata do centro que o jogador não vê, para o alvo que
# responde pelo motivo antigo antes do motivo novo.
func _casa_livre_fora_de_vista(j, centro: Vector2i, distancia: int) -> Vector2i:
	for linha in range(int(j.mapa.altura)):
		for coluna in range(int(j.mapa.largura)):
			var p := Vector2i(coluna, linha)
			if not _livre_para_peca(j, p) or _distancia_hex(centro, p) != distancia:
				continue
			if j.visivel_para(0, p):
				continue
			return p
	return Vector2i(-9999, -9999)


# ------------------------------------------------------------------ domínio da unidade

# Primeira casa de água encostada numa casa de terra passável que também tem uma segunda água
# vizinha livre. Devolve [água do navio, terra da praia, água do passo] ou [].
func _agua_e_terra_vizinhas(j) -> Array:
	for linha in range(int(j.mapa.altura)):
		for coluna in range(int(j.mapa.largura)):
			var agua := Vector2i(coluna, linha)
			if String(j.mapa.tipo(agua)) != "água":
				continue
			for terra_bruta in j.mapa.vizinhos(agua):
				var terra: Vector2i = terra_bruta
				if not _livre_para_peca(j, terra):
					continue
				for passo_bruto in j.mapa.vizinhos(terra):
					var passo: Vector2i = passo_bruto
					if passo != agua and String(j.mapa.tipo(passo)) == "água":
						return [agua, terra, passo]
	return []


# Primeira casa de água livre do mapa: o passo que uma peça de terra não pode dar.
func _primeira_agua(j) -> Vector2i:
	for linha in range(int(j.mapa.altura)):
		for coluna in range(int(j.mapa.largura)):
			var p := Vector2i(coluna, linha)
			if String(j.mapa.tipo(p)) != "água":
				continue
			if j.unidade_no_tile(p).is_empty() and j.cidade_no_tile(p).is_empty():
				return p
	return Vector2i(-1, -1)


# Id do guerreiro do jogador da vez, ou -1: a peça de terra das provas de rota e de domínio.
func _guerreiro_do_jogador(j) -> int:
	for u in j.unidades:
		if int(u.dono) == 0 and String(u.tipo) == "guerreiro":
			return int(u.id)
	return -1


# A parte do turno que as provas de rota medem: o movimento volta cheio e as rotas agendadas
# continuam sozinhas. O turno inteiro também roda a IA rival, que poderia mover as peças da prova
# por conta própria e esconder o que se quer medir; aqui a medida é só a da continuação da rota.
func _continuar_as_rotas(j) -> void:
	for u in j.unidades:
		u.movimentos = int(u.movimentos_max)
	j._continuar_rotas()


# O domínio do movimento é a classe da peça: navio só anda na água, peça de terra não entra na
# água. Antes da fase 18 toda checagem perguntava só mapa.passavel(), e o trirreme atravessava
# campo e floresta. A prova mede a função do domínio, o comando, a prévia e o caminho.
func _conferir_dominio_da_unidade() -> void:
	var j = _novo()
	var casas := _agua_e_terra_vizinhas(j)
	_ok(casas.size() == 3, "existe água encostada em terra para a prova do domínio, veio %d casas" % casas.size())
	if casas.size() != 3:
		return
	var agua: Vector2i = casas[0]
	var terra: Vector2i = casas[1]
	var agua_do_passo: Vector2i = casas[2]
	var navio := int(j._criar_unidade(0, "trirreme", agua, 4))
	var do_navio: Dictionary = j.unidade_por_id(navio)
	_ok(String(j._classe_de("trirreme")) == "naval", "o trirreme é de classe naval no catálogo")
	_ok(j.passavel_pela_unidade(do_navio, agua), "o navio aceita a casa de água onde está")
	_ok(not j.passavel_pela_unidade(do_navio, terra), "o navio recusa a casa de terra vizinha")
	var recusa: Dictionary = j.executar({"tipo": "mover", "unidade": navio, "destino": terra})
	_ok(not bool(recusa.ok) and String(recusa.motivo) == "destino inválido",
		"navio não entra em casa de terra, veio \"%s\"" % String(recusa.get("motivo", "")))
	_ok(j.unidade_por_id(navio).tile == agua, "a recusa do navio não tira a peça da água")

	var passo: Dictionary = j.executar({"tipo": "mover", "unidade": navio, "destino": agua_do_passo})
	_ok(bool(passo.ok) and j.unidade_por_id(navio).tile == agua_do_passo,
		"o trirreme anda na água, veio ok=%s e casa %s" % [str(passo.ok), str(j.unidade_por_id(navio).tile)])

	# Peça de terra na praia: a água vizinha é recusada com o mesmo motivo, e a praia continua sendo
	# casa dela.
	var guerra := int(j._criar_unidade(0, "guerreiro", terra, 2))
	var soldado: Dictionary = j.unidade_por_id(guerra)
	_ok(not j.passavel_pela_unidade(soldado, agua), "o guerreiro recusa a casa de água")
	var recusa_terra: Dictionary = j.executar({"tipo": "mover", "unidade": guerra, "destino": agua})
	_ok(not bool(recusa_terra.ok) and String(recusa_terra.motivo) == "destino inválido",
		"unidade de terra não entra na água, veio \"%s\"" % String(recusa_terra.get("motivo", "")))
	_ok(j.unidade_por_id(guerra).tile == terra, "a recusa da peça de terra não move a peça")

	# A prévia do ponteiro pergunta para a mesma regra: a casa recusada não é destacada. Antes da
	# fase 18 a prévia era mapa.passavel() puro e acendia terra para o trirreme.
	var previa_terra: Dictionary = j.previsao_de_movimento(navio, terra)
	_ok(not bool(previa_terra.ok) and String(previa_terra.motivo) == "destino inválido",
		"a prévia do navio não destaca terra, veio \"%s\"" % String(previa_terra.get("motivo", "")))
	var previa_agua: Dictionary = j.previsao_de_movimento(navio, agua)
	_ok(bool(previa_agua.ok), "a prévia do navio destaca água, veio \"%s\"" % String(previa_agua.get("motivo", "")))

	# caminho() sabe de quem é o caminho: com a unidade, o navio não enxerga terra; sem unidade, a
	# chamada antiga de três argumentos continua sendo o caminho de mapa que a interface usava.
	var rota_do_navio: Array = j.caminho(agua, terra, 99, do_navio)
	_ok(rota_do_navio.is_empty(), "o caminho do navio não passa por terra, veio %s" % str(rota_do_navio))
	var rota_de_mapa: Array = j.caminho(agua, terra, 99)
	_ok(not rota_de_mapa.is_empty(), "o caminho sem unidade continua sendo o de mapa, veio %s" % str(rota_de_mapa))


# A casa destacada tem de ser exatamente a casa que aceita a ordem. A prova pergunta à prévia na
# partida e manda a ordem numa cópia do mesmo estado, para comparar as duas respostas sem o primeiro
# comando mexer na partida que a prévia leu.
func _conferir_previa_concorda_com_comando() -> void:
	var j = _novo()
	var casas := _agua_e_terra_vizinhas(j)
	_ok(casas.size() == 3, "existe água e terra para a prova da prévia, veio %d casas" % casas.size())
	if casas.size() != 3:
		return
	var agua: Vector2i = casas[0]
	var terra: Vector2i = casas[1]
	var agua_do_passo: Vector2i = casas[2]
	var navio := int(j._criar_unidade(0, "trirreme", agua, 4))
	var guerra := int(j._criar_unidade(0, "guerreiro", terra, 2))
	var casos := [
		{"unidade": navio, "destino": terra},
		{"unidade": navio, "destino": agua_do_passo},
		{"unidade": guerra, "destino": agua},
		{"unidade": guerra, "destino": terra},
	]
	for bruto in casos:
		var caso: Dictionary = bruto
		var id := int(caso.unidade)
		var destino: Vector2i = caso.destino
		var previa: Dictionary = j.previsao_de_movimento(id, destino)
		var copia = JOGO.new()
		var estado: Dictionary = j.retrato_para_arquivo()
		_ok(bool(copia.carregar_retrato(estado)), "a cópia da partida carrega para a prévia em %s" % str(destino))
		var ordem: Dictionary = copia.executar({"tipo": "mover", "unidade": id, "destino": destino})
		_ok(bool(previa.ok) == bool(ordem.ok),
			"a prévia e a ordem concordam em %s, prévia %s e ordem %s" % [str(destino), str(previa.ok), str(ordem.ok)])
		_ok(String(previa.motivo) == String(ordem.get("motivo", "")),
			"o motivo da prévia e o da ordem coincidem em %s, \"%s\" e \"%s\"" % [
				str(destino), String(previa.get("motivo", "")), String(ordem.get("motivo", ""))])


# A rota é desenho; a prévia do ponteiro continua sendo pergunta. Antes da fase 18 a unidade com
# rota agendada fazia a prévia emudecer, e o jogador não via a casa que o clique aceitaria.
func _conferir_previa_com_rota_agendada() -> void:
	var j = _novo()
	_revelar_mapa(j)
	var guerra := _guerreiro_do_jogador(j)
	_ok(guerra > 0, "existe guerreiro do jogador para a prévia com rota, veio %d" % guerra)
	if guerra <= 0:
		return
	var origem: Vector2i = j.unidade_por_id(guerra).tile
	var destino := _destino_a_distancia(j, origem, 3)
	_ok(destino.x > -9999, "existe destino a três casas para a prévia com rota, veio " + str(destino))
	if destino.x <= -9999:
		return
	j.unidade_por_id(guerra).movimentos = 1
	j.unidade_por_id(guerra).movimentos_max = 1
	var ordem: Dictionary = j.executar({"tipo": "mover", "unidade": guerra, "destino": destino})
	_ok(bool(ordem.ok), "a ordem longa com um movimento é aceita, veio \"%s\"" % String(ordem.get("motivo", "")))
	var rota: Array[Vector2i] = j.rota_da_unidade(guerra)
	_ok(rota.size() >= 2, "a unidade fica com rota agendada, %d casas" % rota.size())
	var antes: Array[Vector2i] = j.rota_da_unidade(guerra)
	var casa: Vector2i = j.unidade_por_id(guerra).tile
	var vizinha := _vizinho_livre(j, casa)
	_ok(vizinha.x > -9999, "existe vizinha livre para a prévia com rota agendada, veio " + str(vizinha))
	if vizinha.x > -9999:
		var previa: Dictionary = j.previsao_de_movimento(guerra, vizinha)
		var rota_da_previa: Array = previa.get("rota", [])
		_ok(bool(previa.ok) and rota_da_previa.size() == 1,
			"a prévia responde com rota agendada, ok=%s e rota %s" % [str(previa.ok), str(rota_da_previa)])
	var depois: Array[Vector2i] = j.rota_da_unidade(guerra)
	_ok(depois.size() == antes.size(), "a prévia não come a rota agendada, %d casas antes e %d depois" % [
		antes.size(), depois.size()])
	var previa_agua: Dictionary = j.previsao_de_movimento(guerra, _primeira_agua(j))
	_ok(not bool(previa_agua.ok), "a prévia com rota agendada ainda recusa casa onde a peça não entra, veio \"%s\"" % String(previa_agua.get("motivo", "")))


# A rota guardada vale para o mapa do dia do clique. Quando o próximo passo deixa de ser casa que a
# unidade alcança, a caminhada tem de ser refeita na hora de andar, e não descartada em silêncio:
# antes da fase 18 a rota sumia calada no primeiro passo impossível e a ordem do jogador se perdia.
func _conferir_rota_revalidada() -> void:
	var j = _novo()
	_revelar_mapa(j)
	var guerra := _guerreiro_do_jogador(j)
	_ok(guerra > 0, "existe guerreiro do jogador para a rota revalidada, veio %d" % guerra)
	if guerra <= 0:
		return
	var origem: Vector2i = j.unidade_por_id(guerra).tile
	var destino := _destino_a_distancia(j, origem, 4)
	_ok(destino.x > -9999, "existe destino a quatro casas para a rota revalidada, veio " + str(destino))
	if destino.x <= -9999:
		return
	j.unidade_por_id(guerra).movimentos = 1
	j.unidade_por_id(guerra).movimentos_max = 1
	var ordem: Dictionary = j.executar({"tipo": "mover", "unidade": guerra, "destino": destino})
	_ok(bool(ordem.ok), "a ordem longa é aceita antes da mudança de mapa, veio \"%s\"" % String(ordem.get("motivo", "")))
	var guardada: Array = j.unidade_por_id(guerra).get("rota", [])
	_ok(guardada.size() >= 2, "a rota longa fica guardada, %d casas" % guardada.size())
	if guardada.size() < 2:
		return
	var casa_depois: Vector2i = j.unidade_por_id(guerra).tile
	# O mapa muda debaixo da rota: o próximo passo vira casa de água, que esta peça não alcança.
	var agua := _primeira_agua(j)
	_ok(agua.x >= 0, "existe água no mapa para estragar a rota agendada")
	if agua.x < 0:
		return
	var estragada: Array = [agua]
	for indice in range(1, guardada.size()):
		estragada.append(guardada[indice])
	j.unidade_por_id(guerra).rota = estragada
	_continuar_as_rotas(j)
	_ok(j.motivo_da_parada(guerra) == "",
		"a rota refeita não é parada com motivo, veio \"%s\"" % j.motivo_da_parada(guerra))
	_ok(j.unidade_por_id(guerra).tile != casa_depois,
		"a unidade anda no turno seguinte pelo desvio em vez de perder a ordem")
	var restante: Array[Vector2i] = j.rota_da_unidade(guerra)
	_ok(restante.is_empty() or restante[restante.size() - 1] == destino,
		"a caminhada refeita continua indo para o destino original, rota %s" % str(restante))


# Cidade erguida no destino da caminhada: a rota guardada não serve mais, e a unidade para com
# motivo em vez de perder a ordem sem aviso. Era o defeito da cidade no caminho: a rota sumia calada.
func _conferir_cidade_na_rota() -> void:
	var j = _novo()
	_revelar_mapa(j)
	var guerra := _guerreiro_do_jogador(j)
	_ok(guerra > 0, "existe guerreiro do jogador para a cidade na rota, veio %d" % guerra)
	if guerra <= 0:
		return
	var origem: Vector2i = j.unidade_por_id(guerra).tile
	var destino := _destino_a_distancia(j, origem, 2)
	_ok(destino.x > -9999, "existe destino a duas casas para a cidade na rota, veio " + str(destino))
	if destino.x <= -9999:
		return
	j.unidade_por_id(guerra).movimentos = 1
	j.unidade_por_id(guerra).movimentos_max = 1
	var ordem: Dictionary = j.executar({"tipo": "mover", "unidade": guerra, "destino": destino})
	_ok(bool(ordem.ok), "a ordem para o destino é aceita, veio \"%s\"" % String(ordem.get("motivo", "")))
	var rota: Array[Vector2i] = j.rota_da_unidade(guerra)
	_ok(rota.size() >= 2, "a caminhada fica agendada antes de a cidade nascer, %d casas" % rota.size())
	if rota.size() < 2:
		return
	var colono := int(j._criar_unidade(1, "colono", destino, 2))
	var fundou: Dictionary = j.executar({"tipo": "fundar", "unidade": colono, "jogador": 1})
	_ok(bool(fundou.ok), "o rival funda cidade no destino da caminhada, veio \"%s\"" % String(fundou.get("motivo", "")))
	if not bool(fundou.ok):
		return
	_continuar_as_rotas(j)
	_ok(j.rota_da_unidade(guerra).is_empty(), "a rota para a cidade alheia não fica guardada, veio %s" % str(j.rota_da_unidade(guerra)))
	_ok(j.motivo_da_parada(guerra) == "o destino virou cidade de outro jogador",
		"a parada diz que o destino virou cidade alheia, veio \"%s\"" % j.motivo_da_parada(guerra))
	var avisou := false
	for bruto in j.eventos:
		var aviso: Dictionary = bruto
		if String(aviso.get("tipo", "")) == "rota" and String(aviso.get("texto", "")).contains("parou"):
			avisou = true
	_ok(avisou, "a parada da caminhada entra no diário do jogador")


# Duas peças encostadas, cada uma com a casa da outra na frente da própria rota: cada passo está
# ocupado por quem também não anda, e as duas esperariam para sempre. A saída é trocar de casa no
# turno, cada uma pagando o seu passo.
#
# O estado é montado escrevendo a rota na mão de propósito: a ordem de mover recusa destino ocupado
# ("casa ocupada"), então o impasse nasce de rotas agendadas em turnos diferentes, e é essa lista
# guardada que a prova precisa ter na mão. O que se mede é o turno, que é onde o impasse se resolve.
func _conferir_impasse_na_rota() -> void:
	var j = _novo()
	var achado := {}
	for linha in range(int(j.mapa.altura)):
		for coluna in range(int(j.mapa.largura)):
			var a := Vector2i(coluna, linha)
			if not _livre_para_peca(j, a):
				continue
			for b_bruto in j.mapa.vizinhos(a):
				var b: Vector2i = b_bruto
				if _livre_para_peca(j, b):
					achado = {"a": a, "b": b}
					break
			if not achado.is_empty():
				break
		if not achado.is_empty():
			break
	_ok(not achado.is_empty(), "existe par de casas de terra vizinhas para a prova do impasse")
	if achado.is_empty():
		return
	var a: Vector2i = achado.a
	var b: Vector2i = achado.b
	# Movimento cheio de propósito: o custo do passo não pode ser o que interrompe a caminhada, e a
	# única coisa parada tem de ser a casa ocupada.
	var primeira := int(j._criar_unidade(0, "guerreiro", a, 4))
	var segunda := int(j._criar_unidade(0, "guerreiro", b, 4))
	j.unidade_por_id(primeira).rota = [b]
	j.unidade_por_id(segunda).rota = [a]
	_ok(j.unidade_por_id(primeira).tile == a and j.unidade_por_id(segunda).tile == b,
		"antes do turno as duas peças estão na casa de origem")
	var apenas_uma: Dictionary = j.executar({"tipo": "mover", "unidade": primeira, "destino": b})
	_ok(not bool(apenas_uma.ok) and String(apenas_uma.motivo) == "casa ocupada",
		"a ordem para a casa da outra peça é recusada com motivo, veio \"%s\"" % String(apenas_uma.get("motivo", "")))
	_continuar_as_rotas(j)
	var casa_da_primeira: Vector2i = j.unidade_por_id(primeira).tile
	var casa_da_segunda: Vector2i = j.unidade_por_id(segunda).tile
	_ok(casa_da_primeira == b and casa_da_segunda == a,
		"o impasse é trocado no turno: primeira em %s e segunda em %s" % [str(casa_da_primeira), str(casa_da_segunda)])
	_ok(j.motivo_da_parada(primeira) == "" and j.motivo_da_parada(segunda) == "",
		"a troca não é parada com motivo, veio \"%s\" e \"%s\"" % [j.motivo_da_parada(primeira), j.motivo_da_parada(segunda)])
	_ok(j.rota_da_unidade(primeira).is_empty() and j.rota_da_unidade(segunda).is_empty(),
		"a troca consome o passo das duas rotas e nenhuma fica esperando para sempre")
	# Troca entre peças do mesmo dono, uma naval e outra de terra, não acontece: o navio não entra na
	# terra e o soldado não entra na água, então não há passo a pagar.
	var casas := _agua_e_terra_vizinhas(j)
	_ok(casas.size() == 3, "existe água e terra vizinhas para o cruzamento impossível")
	if casas.size() == 3:
		var agua: Vector2i = casas[0]
		var terra: Vector2i = casas[1]
		var navio := int(j._criar_unidade(0, "trirreme", agua, 4))
		var soldado := int(j._criar_unidade(0, "guerreiro", terra, 4))
		j.unidade_por_id(navio).rota = [terra]
		j.unidade_por_id(soldado).rota = [agua]
		_continuar_as_rotas(j)
		_ok(j.unidade_por_id(navio).tile == agua and j.unidade_por_id(soldado).tile == terra,
			"o cruzamento entre navio e peça de terra não troca as casas")


# ------------------------------------------------------------------ agendamento de rota

# Primeira casa livre cuja rota a partir da unidade não tem nenhuma peça parada no caminho: o
# destino das provas de agendamento, que precisam de uma caminhada sem espera para medir o turno.
func _destino_livre_no_caminho(j, unidade: Dictionary, minimo: int, maximo: int) -> Vector2i:
	for linha in range(int(j.mapa.altura)):
		for coluna in range(int(j.mapa.largura)):
			var p := Vector2i(coluna, linha)
			if not _livre_para_peca(j, p):
				continue
			var distancia := _distancia_hex(unidade.tile, p)
			if distancia < minimo or distancia > maximo:
				continue
			var rota: Array = j.caminho(unidade.tile, p, JOGO.ALCANCE_DA_ROTA, unidade)
			if rota.is_empty():
				continue
			var livre := true
			for passo_bruto in rota:
				var passo: Vector2i = passo_bruto
				if not j.unidade_no_tile(passo).is_empty():
					livre = false
					break
			if livre:
				return p
	return Vector2i(-1, -1)


# O colono com "0 de 2 movimentos" é o caso que o autor mandou na captura: o clique no destino tem
# de agendar a rota e desenhar a linha, e não empilhar "Movimento recusado: unidade sem movimentos".
# Antes da fase 18 a checagem de movimento vinha antes do agendamento e cortava a ordem.
func _conferir_agendamento_sem_movimentos() -> void:
	var j = _novo()
	var colono := -1
	for u in j.unidades:
		if int(u.dono) == 0 and String(u.tipo) == "colono":
			colono = int(u.id)
			break
	_ok(colono > 0, "existe colono do jogador para a prova do agendamento, veio %d" % colono)
	if colono <= 0:
		return
	var unidade: Dictionary = j.unidade_por_id(colono)
	var destino := _destino_livre_no_caminho(j, unidade, 2, 5)
	_ok(destino.x >= 0, "existe destino com caminho livre para o colono, veio " + str(destino))
	if destino.x < 0:
		return
	unidade.movimentos = 0
	var casa_antes: Vector2i = unidade.tile
	var previsao: Dictionary = j.previsao_de_movimento(colono, destino)
	_ok(bool(previsao.ok), "a prévia responde para o colono sem movimentos, veio \"%s\"" % String(previsao.get("motivo", "")))
	var rota_da_previsao: Array = previsao.get("rota", [])
	_ok(not rota_da_previsao.is_empty(), "a prévia do colono sem movimentos mostra a rota agendada, veio %d casas" % rota_da_previsao.size())
	var ordem: Dictionary = j.executar({"tipo": "mover", "unidade": colono, "destino": destino})
	_ok(bool(ordem.ok), "colono sem movimentos agenda a rota em vez de ser recusado, veio \"%s\"" % String(ordem.get("motivo", "")))
	if not bool(ordem.ok):
		return
	_ok(int(j.unidade_por_id(colono).movimentos) == 0, "o colono continua sem movimentos neste turno")
	_ok(j.unidade_por_id(colono).tile == casa_antes, "o colono sem movimentos não anda no mesmo turno da ordem")
	var rota: Array[Vector2i] = j.rota_da_unidade(colono)
	_ok(rota.size() >= 2, "a rota agendada fica guardada na unidade, %d casas" % rota.size())
	_ok(rota[rota.size() - 1] == destino, "a rota agendada termina no destino pedido, veio " + str(rota[rota.size() - 1]))
	# A linha que a interface desenha sai de rota_da_unidade: com a rota guardada ela existe, e é
	# isso que faz o pontilhado aparecer no mapa.
	_ok(int(ordem.get("gasto", -1)) == 0, "a ordem sem movimentos não gasta movimento, veio %s" % str(ordem.get("gasto", -1)))
	# No turno seguinte o movimento volta e a unidade começa a andar sozinha.
	_continuar_as_rotas(j)
	_ok(j.unidade_por_id(colono).tile != casa_antes, "o colono anda no turno seguinte, quando o movimento volta")


# A caminhada agendada termina: cada turno gasta o que o movimento paga e a rota encolhe até
# esvaziar na casa pedida, com o motivo da parada limpo.
func _conferir_rota_agendada_chega() -> void:
	var j = _novo()
	var colono := -1
	for u in j.unidades:
		if int(u.dono) == 0 and String(u.tipo) == "colono":
			colono = int(u.id)
			break
	_ok(colono > 0, "existe colono do jogador para a rota que chega, veio %d" % colono)
	if colono <= 0:
		return
	var destino := _destino_livre_no_caminho(j, j.unidade_por_id(colono), 2, 4)
	_ok(destino.x >= 0, "existe destino com caminho livre para a rota que chega, veio " + str(destino))
	if destino.x < 0:
		return
	j.unidade_por_id(colono).movimentos = 0
	var ordem: Dictionary = j.executar({"tipo": "mover", "unidade": colono, "destino": destino})
	_ok(bool(ordem.ok), "a rota do colono sem movimentos é aceita, veio \"%s\"" % String(ordem.get("motivo", "")))
	if not bool(ordem.ok):
		return
	var voltas := 0
	while not j.rota_da_unidade(colono).is_empty() and voltas < 16:
		_continuar_as_rotas(j)
		voltas += 1
	_ok(voltas < 16, "a rota agendada termina em menos de 16 turnos, andou %d" % voltas)
	_ok(j.unidade_por_id(colono).tile == destino,
		"a rota agendada chega ao destino %s, veio %s" % [str(destino), str(j.unidade_por_id(colono).tile)])
	_ok(j.rota_da_unidade(colono).is_empty(), "a rota agendada limpa a rota ao chegar, veio %s" % str(j.rota_da_unidade(colono)))
	_ok(j.motivo_da_parada(colono) == "", "a chegada não deixa motivo de parada, veio \"%s\"" % j.motivo_da_parada(colono))


# Destino que nenhum turno resolve continua sendo recusa, com motivo: a falta de movimento deixou de
# ser desculpa, o impossível não. E a recusa vale igual para quem está sem movimento.
func _conferir_destino_impossivel_recusa() -> void:
	var j = _novo()
	var colono := -1
	for u in j.unidades:
		if int(u.dono) == 0 and String(u.tipo) == "colono":
			colono = int(u.id)
			break
	_ok(colono > 0, "existe colono do jogador para a recusa do destino impossível, veio %d" % colono)
	if colono <= 0:
		return
	j.unidade_por_id(colono).movimentos = 0
	var agua := _primeira_agua(j)
	_ok(agua.x >= 0, "existe casa de água para a recusa do destino impossível")
	var recusa_agua: Dictionary = j.executar({"tipo": "mover", "unidade": colono, "destino": agua})
	_ok(not bool(recusa_agua.ok) and String(recusa_agua.motivo) == "destino inválido",
		"destino impossível ainda recusa com motivo, veio \"%s\"" % String(recusa_agua.get("motivo", "")))
	_ok(j.rota_da_unidade(colono).is_empty(), "a recusa do destino impossível não guarda rota")
	var fora := Vector2i(-3, -3)
	var recusa_fora: Dictionary = j.executar({"tipo": "mover", "unidade": colono, "destino": fora})
	_ok(not bool(recusa_fora.ok) and String(recusa_fora.motivo) == "destino inválido",
		"destino fora do mapa recusa com motivo, veio \"%s\"" % String(recusa_fora.get("motivo", "")))
	var casa: Vector2i = j.unidade_por_id(colono).tile
	var recusa_propria: Dictionary = j.executar({"tipo": "mover", "unidade": colono, "destino": casa})
	_ok(not bool(recusa_propria.ok) and String(recusa_propria.motivo) == "destino igual à origem",
		"destino igual à origem recusa com motivo, veio \"%s\"" % String(recusa_propria.get("motivo", "")))
	_ok(j.rota_da_unidade(colono).is_empty(), "nenhuma recusa deixa rota guardada")


# Desistir da rota é ordem explícita: "parar" cancela a caminhada agendada, inclusive a que foi
# agendada sem movimento nenhum, e no turno seguinte a unidade fica onde está.
func _conferir_parar_cancela_rota() -> void:
	var j = _novo()
	var colono := -1
	for u in j.unidades:
		if int(u.dono) == 0 and String(u.tipo) == "colono":
			colono = int(u.id)
			break
	_ok(colono > 0, "existe colono do jogador para o cancelamento da rota, veio %d" % colono)
	if colono <= 0:
		return
	var destino := _destino_livre_no_caminho(j, j.unidade_por_id(colono), 2, 5)
	_ok(destino.x >= 0, "existe destino com caminho livre para o cancelamento, veio " + str(destino))
	if destino.x < 0:
		return
	j.unidade_por_id(colono).movimentos = 0
	var ordem: Dictionary = j.executar({"tipo": "mover", "unidade": colono, "destino": destino})
	_ok(bool(ordem.ok), "a rota é agendada antes do cancelamento, veio \"%s\"" % String(ordem.get("motivo", "")))
	_ok(not j.rota_da_unidade(colono).is_empty(), "a rota existe antes do cancelamento")
	var casa: Vector2i = j.unidade_por_id(colono).tile
	var parar: Dictionary = j.executar({"tipo": "parar", "unidade": colono})
	_ok(bool(parar.ok), "parar é aceito para a unidade com rota agendada, veio \"%s\"" % String(parar.get("motivo", "")))
	_ok(j.rota_da_unidade(colono).is_empty(), "parar cancela a rota agendada, veio %s" % str(j.rota_da_unidade(colono)))
	_ok(j.motivo_da_parada(colono) == "", "parar por ordem não é parada com motivo, veio \"%s\"" % j.motivo_da_parada(colono))
	_continuar_as_rotas(j)
	_ok(j.unidade_por_id(colono).tile == casa, "depois de parar a unidade fica na casa em que estava")

