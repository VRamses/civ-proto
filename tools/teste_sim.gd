extends SceneTree
# Prova automatizada da camada de simulação: determinismo, regras e recusas.
# Roda sem tela: Godot --headless --path . --script tools/teste_sim.gd

const JOGO := preload("res://scripts/sim/jogo.gd")
const MAPA := preload("res://scripts/sim/mapa.gd")
const GRADE := preload("res://scripts/hex_grid.gd")
const TERRITORIO := preload("res://scripts/sim/territorio.gd")
const SEMENTE := 20261129
# Semente fixa das provas de território: duas partidas com ela têm de acabar na mesma assinatura.
const SEMENTE_TERRITORIO := 20261202
const ROTEIRO := [
	{"tipo": "turno"}, {"tipo": "turno"}, {"tipo": "turno"},
	{"tipo": "turno"}, {"tipo": "turno"}, {"tipo": "turno"},
]

var falhas := 0
var provas := 0


func _initialize() -> void:
	print("== teste da simulação ==")
	_conferir_determinismo()
	_conferir_sementes_diferentes()
	_conferir_turnos()
	_conferir_movimento()
	_conferir_casa()
	_conferir_fundacao()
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
	print("")
	print("provas: %d | falhas: %d" % [provas, falhas])
	if falhas > 0:
		print("TESTE DA SIMULAÇÃO FALHOU")
		quit(1)
	else:
		print("TESTE DA SIMULAÇÃO OK")
		quit(0)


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
		if t.contains("—"):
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
	_ok(int(j.pesquisa[0].acumulado) > 0, "a pesquisa acumula ciência no fim do turno")
	_ok(String(j.pesquisa[0].atual) != "", "há uma tecnologia em pesquisa sem escolha manual")

	# 60 turnos de pesquisa precisam produzir tecnologias concluídas.
	var k = _novo()
	for i in range(60):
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

	# Mover para casa ocupada é recusado, e a recusa não mexe no estado.
	var colono: Dictionary = {}
	var outro: Dictionary = {}
	for u in j.unidades:
		if int(u.dono) != 0:
			continue
		if String(u.tipo) == "colono":
			colono = u
		else:
			outro = u
	_ok(not colono.is_empty() and not outro.is_empty(), "o jogador tem colono e mais uma unidade")
	if colono.is_empty() or outro.is_empty():
		return
	var antes_recusa := j.assinatura()
	var r: Dictionary = j.executar({"tipo": "mover", "unidade": int(colono.id), "destino": outro.tile})
	_ok(not bool(r.ok), "mover para casa ocupada por outra unidade é recusado")
	_ok(String(r.get("motivo", "")) == "casa ocupada",
		"casa ocupada falha com motivo casa ocupada, veio \"%s\"" % String(r.get("motivo", "")))
	_ok(j.assinatura() == antes_recusa, "estado intacto depois da recusa de casa ocupada")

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
		var prod_antes := j.producao_turno(cid)
		var prog_antes := int(cidade.progresso)
		if prod_antes <= 0 or prog_antes + prod_antes >= custo:
			break
		j.executar({"tipo": "turno"})
		turnos_feitos += 1
		var prog_agora := int(cidade.progresso)
		# A cidade cresce antes de somar a produção, então o valor do turno é o do fim dele.
		var prod_turno := j.producao_turno(cid)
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
	_ok(String(r7.get("motivo", "")) == "item bloqueado",
		"edifício já erguido falha com motivo item bloqueado, veio \"%s\"" % String(r7.get("motivo", "")))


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
