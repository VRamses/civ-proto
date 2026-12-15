extends SceneTree
# Prova da partida inteira: combate, captura de cidade, fim de jogo e rival jogando sozinho.
# Roda sem tela: Godot --headless --path . --script tools/teste_partida.gd --quit

const JOGO := preload("res://scripts/sim/jogo.gd")
const COMBATE := preload("res://scripts/sim/combate.gd")
const SEMENTE := 20261129
# Tamanhos da tela de partida nova, do contrato da fase 16. A partida inteira tem de rodar
# no menor e no maior mapa do menu, não só no normal que todas as provas antigas usam.
const TAMANHOS_DA_PARTIDA := [
	{"nome": "pequeno", "largura": 24, "altura": 18, "turnos": 60},
	{"nome": "grande", "largura": 44, "altura": 30, "turnos": 60},
]

# Total esperado de provas: o N é um contrato, não um acidente da máquina.
# Uma prova que aborta antes de contar (SCRIPT ERROR na avaliação do argumento
# do _ok, por exemplo) não soma em provas nem em falhas, então só o total
# entrega o aborto.
const TOTAL_ESPERADO := 248

var falhas := 0
var provas := 0


func _initialize() -> void:
	print("== teste da partida ==")
	_conferir_campos()
	_conferir_recusas()
	_conferir_dano()
	_conferir_ataque_encerra_so_o_turno_da_unidade()
	_conferir_morte()
	_conferir_cidade()
	_conferir_tiro_a_distancia()
	_conferir_captura()
	_conferir_passagem_pelo_aliado()
	_conferir_fim()
	_conferir_rival_sem_recusa()
	_conferir_rival_joga()
	_conferir_rota_na_partida()
	_conferir_numeros_da_rota()
	_conferir_partida_nos_tamanhos()
	_conferir_determinismo()
	print("")
	if provas != TOTAL_ESPERADO:
		print("FALHOU: TESTE DA PARTIDA: contou %d provas, esperava %d" % [provas, TOTAL_ESPERADO])
		falhas += 1
	print("provas: %d | falhas: %d" % [provas, falhas])
	if falhas > 0:
		print("TESTE DA PARTIDA FALHOU")
		quit(1)
	else:
		print("TESTE DA PARTIDA OK")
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
		print("FALHA: nao consegui iniciar a simulacao")
		quit(1)
	_ok(ok, "iniciar com a semente %d" % semente)
	return j


func _dois_tiles_livres(j) -> Array:
	# Dois tiles passaveis e vazios que sejam vizinhos de hexagono um do outro.
	for p in j.mapa.terrenos_passaveis():
		if not j.unidade_no_tile(p).is_empty() or not j.cidade_no_tile(p).is_empty():
			continue
		for n in j.mapa.vizinhos(p):
			if not j.mapa.passavel(n):
				continue
			if not j.unidade_no_tile(n).is_empty() or not j.cidade_no_tile(n).is_empty():
				continue
			return [p, n]
	return []


func _dois_pares_de_tiles_livres(j) -> Array:
	# Dois pares de casas vizinhas, passaveis e vazias, sem casa repetida entre os pares: e o
	# minimo para duas unidades atacarem dois alvos distintos sem uma atrapalhar a outra.
	var pares: Array = []
	var usadas := {}
	for p in j.mapa.terrenos_passaveis():
		if usadas.has(p) or not j.unidade_no_tile(p).is_empty() or not j.cidade_no_tile(p).is_empty():
			continue
		for n in j.mapa.vizinhos(p):
			var vizinha: Vector2i = n
			if usadas.has(vizinha) or not j.mapa.passavel(vizinha):
				continue
			if not j.unidade_no_tile(vizinha).is_empty() or not j.cidade_no_tile(vizinha).is_empty():
				continue
			pares.append([p, vizinha])
			usadas[p] = true
			usadas[vizinha] = true
			break
		if pares.size() >= 2:
			return pares
	return pares


func _unidade_do(j, dono: int, tipo: String) -> Dictionary:
	for u in j.unidades:
		if int(u.dono) == dono and String(u.tipo) == tipo:
			return u
	return {}


func _tres_casas_em_linha(j) -> Array:
	# Tres casas vazias e passaveis com a do meio vizinha das outras duas: e o corredor minimo
	# para provar a passagem pelo aliado, com a unidade saindo da primeira e terminando na ultima.
	for bruta in j.mapa.terrenos_passaveis():
		var meio: Vector2i = bruta
		if not j.unidade_no_tile(meio).is_empty() or not j.cidade_no_tile(meio).is_empty():
			continue
		var vizinhas: Array = []
		for n in j.mapa.vizinhos(meio):
			if not j.mapa.passavel(n):
				continue
			if not j.unidade_no_tile(n).is_empty() or not j.cidade_no_tile(n).is_empty():
				continue
			vizinhas.append(n)
		if vizinhas.size() >= 2:
			return [vizinhas[0], meio, vizinhas[1]]
	return []


# ------------------------------------------------------------------ provas

func _conferir_campos() -> void:
	var j = _novo()
	var total := 0
	for u in j.unidades:
		# Bárbaro (dono -1) e guarnição de cidade-estado (dono -2) não nascem do catálogo
		# de produção: a força deles vem do módulo de bárbaros. Esta conferência é sobre as
		# peças de abertura, então os donos negativos ficam de fora da contagem.
		if int(u.dono) < 0:
			continue
		total += 1
		_ok(int(u.get("vida", -1)) == COMBATE.VIDA_MAX, "unidade nasce com vida cheia: %s" % String(u.tipo))
		_ok(int(u.get("alcance", 0)) >= 1, "unidade tem alcance minimo 1: %s" % String(u.tipo))
		_ok(int(u.get("movimentos_max", 0)) > 0, "unidade tem movimento: %s" % String(u.tipo))
		var catalogo: Dictionary = j.catalogo_unidades.get(String(u.tipo), {})
		_ok(int(u.forca) == int(catalogo.get("forca", -1)), "forca vem do catalogo: %s" % String(u.tipo))
	_ok(total > 0, "o jogo comeca com unidades, veio %d" % total)

	var colono := _unidade_do(j, 0, "colono")
	_ok(not colono.is_empty(), "existe colono do jogador")
	if not colono.is_empty():
		var p: Vector2i = colono.tile
		var r: Dictionary = j.executar({"tipo": "fundar", "unidade": int(colono.id)})
		_ok(bool(r.get("ok", false)), "o colono funda cidade")
		var c: Dictionary = j.cidade_no_tile(p)
		_ok(not c.is_empty(), "a cidade nasceu no tile do colono")
		if not c.is_empty():
			_ok(int(c.vida) == COMBATE.vida_de_cidade(int(c.populacao)), "cidade nasce com a vida do contrato")
			_ok(int(c.vida) == 250, "cidade de populacao 1 tem 250 de vida, veio %d" % int(c.vida))


func _conferir_recusas() -> void:
	var j = _novo()
	var tiles := _dois_tiles_livres(j)
	_ok(tiles.size() == 2, "achei dois tiles vizinhos e vazios")
	if tiles.size() != 2:
		return
	var a: Vector2i = tiles[0]
	var b: Vector2i = tiles[1]

	var civil := j._criar_unidade(0, "colono", a, 2)
	var r1: Dictionary = j.executar({"tipo": "atacar", "unidade": civil, "alvo": b})
	_ok(not bool(r1.ok), "colono nao ataca")
	_ok(String(r1.motivo) == "unidade civil nao ataca", "motivo do civil: \"%s\"" % String(r1.motivo))

	var meu := j._criar_unidade(0, "guerreiro", a, 2)
	var meu2 := j._criar_unidade(0, "guerreiro", b, 2)
	var r2: Dictionary = j.executar({"tipo": "atacar", "unidade": meu, "alvo": b})
	_ok(not bool(r2.ok), "nao ataca unidade propria")
	_ok(String(r2.motivo) == "alvo invalido", "motivo do alvo proprio: \"%s\"" % String(r2.motivo))

	var longe := j._criar_unidade(1, "guerreiro", Vector2i(0, 0), 2)
	var r3: Dictionary = j.executar({"tipo": "atacar", "unidade": meu, "alvo": Vector2i(0, 0)})
	_ok(not bool(r3.ok), "nao ataca fora do alcance")
	_ok(String(r3.motivo) == "alvo fora de alcance", "motivo do alcance: \"%s\"" % String(r3.motivo))

	var rival := j._criar_unidade(1, "guerreiro", b, 2)
	var sem_mov := j.unidade_por_id(meu)
	sem_mov.movimentos = 0
	var r4: Dictionary = j.executar({"tipo": "atacar", "unidade": meu, "alvo": b})
	_ok(not bool(r4.ok), "unidade sem movimento nao ataca")
	_ok(String(r4.motivo) == "sem movimento", "motivo do movimento: \"%s\"" % String(r4.motivo))
	sem_mov.movimentos = 2

	var r5: Dictionary = j.executar({"tipo": "atacar", "unidade": 9999, "alvo": b})
	_ok(not bool(r5.ok), "atacar com unidade inexistente e recusado")

	_ok(rival > 0 and meu2 > 0 and longe > 0, "as unidades do cenario existem")


func _conferir_dano() -> void:
	var j = _novo()
	var tiles := _dois_tiles_livres(j)
	if tiles.size() != 2:
		_ok(false, "sem tiles livres para o teste de dano")
		return
	var a: Vector2i = tiles[0]
	var b: Vector2i = tiles[1]
	var atacante := j._criar_unidade(0, "guerreiro", a, 2)
	var defensor := j._criar_unidade(1, "guerreiro", b, 2)

	var previa: Dictionary = j.previsao_ataque(atacante, b)
	_ok(bool(previa.get("ok", false)), "a previa do ataque e valida")
	_ok(int(previa.dano_no_alvo) == 50, "guerreiro contra guerreiro faz 50, veio %d" % int(previa.dano_no_alvo))
	_ok(int(previa.dano_no_atacante) == 50, "a retaliacao devolve 50, veio %d" % int(previa.dano_no_atacante))
	_ok(not bool(previa.mata), "50 de dano nao mata quem tem 100")
	# O cartao de previa escreve "custa 2 de 2 movimentos": atacar gasta todo o saldo, entao o
	# custo e os movimentos vem da mesma previa, para o numero da tela nao ser uma segunda conta
	# escrita no HUD. A ressalva 13 do dono pede que atacar encerre o turno da unidade.
	_ok(int(previa.get("custo", 0)) == 2,
		"a previa anuncia o saldo inteiro como custo do ataque, veio %d" % int(previa.get("custo", 0)))
	_ok(int(previa.get("movimentos", -1)) == 2,
		"a previa traz os movimentos do atacante, veio %d" % int(previa.get("movimentos", -1)))

	var antes := j.assinatura()
	var r: Dictionary = j.executar({"tipo": "atacar", "unidade": atacante, "alvo": b})
	_ok(bool(r.get("ok", false)), "o ataque e aceito")
	_ok(int(r.dano_no_alvo) == int(previa.dano_no_alvo), "o dano aplicado e o mesmo da previa")
	_ok(int(r.dano_no_atacante) == int(previa.dano_no_atacante), "o dano sofrido e o mesmo da previa")
	_ok(int(r.get("custo", -1)) == 2, "o resultado do ataque tambem traz o custo de 2, veio %d" % int(r.get("custo", -1)))
	_ok(j.assinatura() != antes, "o ataque muda a assinatura")

	var d: Dictionary = j.unidade_por_id(defensor)
	var at: Dictionary = j.unidade_por_id(atacante)
	_ok(int(d.vida) == 50, "o defensor ficou com 50 de vida, veio %d" % int(d.vida))
	_ok(int(at.vida) == 50, "o atacante ficou com 50 de vida, veio %d" % int(at.vida))
	_ok(int(at.movimentos) == 0,
		"atacar gasta todo o movimento que sobrou, veio %d" % int(at.movimentos))

	# Sem movimento depois do ataque, a previa recusa com o motivo que a tela traduz como
	# "Sem movimento neste turno", e continua trazendo os movimentos zerados.
	var sem_gas: Dictionary = j.previsao_ataque(atacante, b)
	_ok(not bool(sem_gas.get("ok", false)), "sem movimento a previa do ataque e recusada")
	_ok(String(sem_gas.get("motivo", "")) == "sem movimento",
		"o motivo da recusa e o que a tela traduz: '%s'" % String(sem_gas.get("motivo", "")))
	_ok(int(sem_gas.get("movimentos", -1)) == 0,
		"a previa recusada tambem traz os movimentos, veio %d" % int(sem_gas.get("movimentos", -1)))
	# A ressalva 13 comeca aqui: o mesmo comando repetido no mesmo turno e recusado e o alvo nao
	# perde um segundo pedaco de vida.
	var repetido: Dictionary = j.executar({"tipo": "atacar", "unidade": atacante, "alvo": b})
	_ok(not bool(repetido.get("ok", true)), "o mesmo ataque repetido no turno e recusado")
	_ok(String(repetido.get("motivo", "")) == "sem movimento",
		"o segundo ataque do mesmo turno alega sem movimento, veio '%s'" % String(repetido.get("motivo", "")))
	_ok(int(j.unidade_por_id(defensor).vida) == 50,
		"o alvo nao perde vida com o ataque repetido, veio %d" % int(j.unidade_por_id(defensor).vida))


func _conferir_ataque_encerra_so_o_turno_da_unidade() -> void:
	# Ressalva 13 do dono: atacar encerra o turno da unidade, nao o do jogador. A peca que
	# atacou fica sem movimento e nao repete o golpe; outra peca do mesmo jogador continua
	# agindo no mesmo turno, e o numero do turno nao anda sozinho.
	var j = _novo()
	var pares := _dois_pares_de_tiles_livres(j)
	_ok(pares.size() == 2, "ha dois pares de casas livres para o ataque de duas unidades")
	if pares.size() != 2:
		return
	var a1: Vector2i = pares[0][0]
	var d1: Vector2i = pares[0][1]
	var a2: Vector2i = pares[1][0]
	var d2: Vector2i = pares[1][1]
	var atacante_1 := j._criar_unidade(0, "guerreiro", a1, 2)
	var defensor_1 := j._criar_unidade(1, "guerreiro", d1, 2)
	var atacante_2 := j._criar_unidade(0, "guerreiro", a2, 2)
	var defensor_2 := j._criar_unidade(1, "guerreiro", d2, 2)
	var turno_antes := int(j.turno)

	var primeiro: Dictionary = j.executar({"tipo": "atacar", "unidade": atacante_1, "alvo": d1})
	_ok(bool(primeiro.get("ok", false)), "a primeira unidade ataca com o turno aberto")
	_ok(int(j.unidade_por_id(atacante_1).movimentos) == 0, "e fica sem movimento depois do ataque")
	_ok(int(j.turno) == turno_antes, "o ataque nao vira o turno do jogador")
	var repetido: Dictionary = j.executar({"tipo": "atacar", "unidade": atacante_1, "alvo": d1})
	_ok(not bool(repetido.get("ok", true)), "a mesma unidade nao ataca duas vezes no mesmo turno")
	_ok(String(repetido.get("motivo", "")) == "sem movimento",
		"o ataque repetido e recusado com sem movimento, veio '%s'" % String(repetido.get("motivo", "")))
	_ok(int(j.unidade_por_id(defensor_1).vida) == 50,
		"o alvo do primeiro ataque nao leva um segundo golpe, veio %d" % int(j.unidade_por_id(defensor_1).vida))

	_ok(int(j.unidade_por_id(atacante_2).movimentos) == 2,
		"a outra unidade do jogador continua com os dois movimentos, veio %d" % int(j.unidade_por_id(atacante_2).movimentos))
	var segunda: Dictionary = j.executar({"tipo": "atacar", "unidade": atacante_2, "alvo": d2})
	_ok(bool(segunda.get("ok", false)),
		"e ataca no mesmo turno em que a primeira atacou: " + String(segunda.get("motivo", "")))
	_ok(int(j.unidade_por_id(defensor_2).vida) == 50,
		"o segundo alvo tambem perde 50 de vida, veio %d" % int(j.unidade_por_id(defensor_2).vida))
	_ok(int(j.unidade_por_id(atacante_2).movimentos) == 0, "e tambem fica sem movimento depois do ataque")
	_ok(int(j.turno) == turno_antes, "dois ataques no mesmo turno nao adiantam o numero do turno")


func _conferir_morte() -> void:
	var j = _novo()
	var tiles := _dois_tiles_livres(j)
	if tiles.size() != 2:
		_ok(false, "sem tiles livres para o teste de morte")
		return
	var atacante := j._criar_unidade(0, "guerreiro", tiles[0], 2)
	var defensor := j._criar_unidade(1, "guerreiro", tiles[1], 2)
	var alvo: Dictionary = j.unidade_por_id(defensor)
	alvo.vida = 20

	var previa: Dictionary = j.previsao_ataque(atacante, tiles[1])
	_ok(bool(previa.mata), "com 20 de vida a previa ja anuncia a morte")
	_ok(int(previa.dano_no_atacante) == 0, "quem morre nao retalia")

	var quantos: int = j.unidades.size()
	var r: Dictionary = j.executar({"tipo": "atacar", "unidade": atacante, "alvo": tiles[1]})
	_ok(bool(r.mata), "o ataque mata")
	_ok(j.unidades.size() == quantos - 1, "a unidade morta sai do mapa")
	_ok(j.unidade_por_id(defensor).is_empty(), "a unidade morta nao e mais encontrada por id")
	_ok(j.unidade_no_tile(tiles[1]).is_empty(), "o tile do morto ficou livre")


func _conferir_cidade() -> void:
	var j = _novo()
	var tiles := _dois_tiles_livres(j)
	if tiles.size() != 2:
		_ok(false, "sem tiles livres para o teste de cidade")
		return
	# Cidade do rival num tile, atacante do jogador no vizinho.
	var colono := j._criar_unidade(1, "colono", tiles[0], 2)
	var fr: Dictionary = j.executar({"tipo": "fundar", "unidade": colono, "jogador": 1})
	_ok(bool(fr.get("ok", false)), "o rival funda cidade no cenario")
	var cidade: Dictionary = j.cidade_no_tile(tiles[0])
	_ok(not cidade.is_empty(), "a cidade do rival existe")
	if cidade.is_empty():
		return
	var atacante := j._criar_unidade(0, "guerreiro", tiles[1], 2)

	var previa: Dictionary = j.previsao_ataque(atacante, tiles[0])
	_ok(bool(previa.get("ok", false)), "a previa contra cidade e valida")
	# Civ V: a cidade tem forca de combate propria, entao quem a ataca de perto leva o troco na
	# mesma batida, e a previa ja anuncia esse dano antes do clique (ressalva 12 do dono).
	var vida_antes := int(cidade.vida)
	var vida_do_atacante := int(j.unidade_por_id(atacante).vida)
	_ok(int(previa.dano_no_atacante) > 0,
		"a previa avisa que a cidade revida de perto, veio %d" % int(previa.dano_no_atacante))
	var r: Dictionary = j.executar({"tipo": "atacar", "unidade": atacante, "alvo": tiles[0]})
	_ok(bool(r.get("ok", false)), "o ataque a cidade e aceito")
	_ok(int(cidade.vida) == vida_antes - int(r.dano_no_alvo), "a cidade perdeu exatamente o dano previsto")
	_ok(not bool(r.capturou), "com a cidade de pe nao ha captura")
	_ok(int(j.unidade_por_id(atacante).vida) == vida_do_atacante - int(previa.dano_no_atacante),
		"o revide tira da unidade exatamente o que a previa anunciou, %d para %d" % [
			vida_do_atacante, int(j.unidade_por_id(atacante).vida)])

	# Um revide por turno por cidade: a mesma cidade batida de novo no mesmo turno responde nada,
	# e a previa diz isso antes do segundo golpe. A unidade ficou sem movimento ao atacar, entao
	# a prova devolve o movimento como numa virada de turno para que a segunda previa seja aceita.
	j.unidade_por_id(atacante).movimentos = 2
	var segunda_previa: Dictionary = j.previsao_ataque(atacante, tiles[0])
	_ok(bool(segunda_previa.get("ok", false)),
		"com movimento de novo a segunda previa contra a cidade e valida: " + String(segunda_previa.get("motivo", "")))
	_ok(int(segunda_previa.get("dano_no_atacante", -1)) == 0,
		"cidade ja revidada nao revida duas vezes no mesmo turno, veio %d" % int(segunda_previa.get("dano_no_atacante", -1)))

	# O ataque de fim de turno da cidade e outro golpe: pede Muralha ou guarnicao e atinge quem
	# esta encostado nela. A prova chama a fase que faz o ataque e olha a lista do turno, sem
	# depender da cura da unidade.
	var guarnicao := j._criar_unidade(1, "guerreiro", tiles[0], 2)
	_ok(guarnicao != 0, "o rival poe guarnicao na cidade")
	var cidade_id := int(j.cidade_no_tile(tiles[0]).id)
	_ok(j.cidade_se_defende(cidade_id), "com guarnicao a cidade se defende")
	var avisos: Array = []
	var ataques: Array = []
	j._defender_cidades(1, avisos, ataques)
	_ok(ataques.size() == 1, "a cidade com guarnicao entra na lista de ataques do turno, veio %d" % ataques.size())
	if ataques.size() == 1:
		_ok(int(ataques[0].dano) == j.defesa_da_cidade(cidade_id),
			"o ataque de fim de turno usa a defesa da cidade, %d contra %d" % [
				int(ataques[0].dano), j.defesa_da_cidade(cidade_id)])
		_ok(int(ataques[0].alvo) == int(atacante), "o alvo do ataque e quem esta encostado nela")
		_ok(int(j.unidade_por_id(atacante).get("vida", 0)) < vida_do_atacante,
			"e a unidade encostada perde vida com o ataque do fim de turno")


func _conferir_passagem_pelo_aliado() -> void:
	# Ressalva 9 do dono: a unidade pode passar pela casa do aliado para chegar ao destino, e a
	# regra de ocupacao continua valendo, ou seja, ninguem termina o turno dividindo casa com
	# peca da mesma familia. A caminhada e a rota montada a mao para o corredor ser o unico
	# caminho: e o mesmo trecho que a busca de destino usa quando o aliado esta no meio.
	var j = _novo()
	var casas := _tres_casas_em_linha(j)
	if casas.size() != 3:
		_ok(false, "sem corredor de tres casas para o teste da passagem")
		return
	var da_frente := j._criar_unidade(0, "guerreiro", casas[0], 2)
	var aliado := j._criar_unidade(0, "guerreiro", casas[1], 2)
	var a: Dictionary = j.unidade_por_id(da_frente)
	a.rota = [casas[1], casas[2]]
	var gasto: int = j._andar_pela_rota(a)
	_ok(a.tile == casas[2], "a unidade passa pela casa do aliado e chega na casa seguinte")
	_ok(int(j.unidade_por_id(aliado).tile.x) == casas[1].x and int(j.unidade_por_id(aliado).tile.y) == casas[1].y,
		"e o aliado fica onde estava")
	_ok(a.tile != j.unidade_por_id(aliado).tile, "ninguem termina o turno dividindo casa com peca da mesma familia")
	_ok(gasto == 2 and int(a.movimentos) == 0, "a passagem cobra os dois passos, gasto %d" % gasto)
	_ok(a.get("rota", []).is_empty(), "e a rota termina consumida")

	# Sem casa livre depois do aliado a passagem nao acontece: a unidade espera e guarda a rota
	# para o proximo turno, em vez de sumir com a ordem em silencio.
	var j2 = _novo()
	var casas_2 := _tres_casas_em_linha(j2)
	if casas_2.size() != 3:
		_ok(false, "sem corredor para o teste da espera")
		return
	var esperando := j2._criar_unidade(0, "guerreiro", casas_2[0], 2)
	var barrando := j2._criar_unidade(0, "guerreiro", casas_2[1], 2)
	var e: Dictionary = j2.unidade_por_id(esperando)
	e.rota = [casas_2[1]]
	j2._andar_pela_rota(e)
	_ok(e.tile == casas_2[0], "sem casa livre depois do aliado a unidade nao sai do lugar")
	_ok(e.get("rota", []).size() == 1, "e a rota continua guardada para o proximo turno")
	_ok(int(j2.unidade_por_id(barrando).tile.x) == casas_2[1].x, "e o aliado tambem nao sai do lugar")

	# Pagar na casa do aliado tambem nao pode: a ordem de mover para cima dele e recusada com o
	# mesmo motivo de sempre.
	var ordem: Dictionary = j2.executar({"tipo": "mover", "unidade": esperando, "destino": casas_2[1]})
	_ok(not bool(ordem.get("ok", true)), "mover para cima do aliado e recusado")
	_ok(String(ordem.get("motivo", "")) == "casa ocupada",
		"para cima do aliado o motivo e casa ocupada, veio \"%s\"" % String(ordem.get("motivo", "")))

	# Peca de outro dono nunca e atravessada: ali se ataca, nao se passa.
	var j3 = _novo()
	var casas_3 := _tres_casas_em_linha(j3)
	if casas_3.size() != 3:
		_ok(false, "sem corredor para o teste do inimigo")
		return
	var propria := j3._criar_unidade(0, "guerreiro", casas_3[0], 2)
	var inimigo := j3._criar_unidade(1, "guerreiro", casas_3[1], 0)
	var p: Dictionary = j3.unidade_por_id(propria)
	p.rota = [casas_3[1], casas_3[2]]
	j3._andar_pela_rota(p)
	_ok(p.tile == casas_3[0], "a peca de outro dono nunca e atravessada (ficou em %s, saiu de %s, inimigo %s em %s, rota %s)"
		% [str(p.tile), str(casas_3[0]), str(inimigo), str(j3.unidade_por_id(inimigo).get("tile", "nada")), str(p.get("rota", []))])


func _conferir_tiro_a_distancia() -> void:
	# Cidade nao morre: ela e tomada, e so por quem esta encostado. A previa de um arqueiro a dois
	# tiles nao pode anunciar morte, senao o numero mostrado antes do clique diverge do resultado.
	var j = _novo()
	var tiles := _dois_tiles_livres(j)
	if tiles.size() != 2:
		_ok(false, "sem tiles livres para o teste de tiro a distancia")
		return
	var colono := j._criar_unidade(1, "colono", tiles[0], 2)
	j.executar({"tipo": "fundar", "unidade": colono, "jogador": 1})
	var cidade: Dictionary = j.cidade_no_tile(tiles[0])
	if cidade.is_empty():
		_ok(false, "sem cidade do rival para o teste de tiro a distancia")
		return
	var longe := Vector2i(-9999, -9999)
	for n in j.mapa.vizinhos(tiles[0]):
		for m in j.mapa.vizinhos(n):
			if m == tiles[0] or j._distancia_hex(m, tiles[0]) != 2:
				continue
			if not j.mapa.passavel(m) or not j.unidade_no_tile(m).is_empty():
				continue
			if not j.cidade_no_tile(m).is_empty():
				continue
			longe = m
			break
		if longe != Vector2i(-9999, -9999):
			break
	_ok(longe != Vector2i(-9999, -9999), "existe tile livre a 2 de distancia da cidade")
	if longe == Vector2i(-9999, -9999):
		return

	# Mover para o tile da cidade inimiga e recusado: casa de cidade nao e casa de passagem.
	var atacante := j._criar_unidade(0, "guerreiro", tiles[1], 2)
	var rm: Dictionary = j.executar({"tipo": "mover", "unidade": atacante, "destino": tiles[0]})
	_ok(not bool(rm.ok), "mover para o tile de cidade inimiga e recusado")
	_ok(String(rm.get("motivo", "")) == "casa ocupada",
		"cidade inimiga recusa com motivo casa ocupada, veio \"%s\"" % String(rm.get("motivo", "")))

	var arqueiro := j._criar_unidade(0, "arqueiro", longe, 2)
	var arq: Dictionary = j.unidade_por_id(arqueiro)
	_ok(int(arq.get("alcance", 1)) >= 2, "o arqueiro tem alcance 2, veio %d" % int(arq.get("alcance", 1)))
	if int(arq.get("alcance", 1)) < 2:
		return
	# No Civ V quem bombardeia de duas casas nao e atingido pela cidade: o cerco e seguro para o
	# arqueiro, e so o corpo a corpo paga o troco. A previa com a cidade cheia tem de dizer zero.
	var longe_previa: Dictionary = j.previsao_ataque(arqueiro, tiles[0])
	_ok(int(longe_previa.get("dano_no_atacante", -1)) == 0,
		"quem atira de duas casas nao leva revide da cidade, veio %d" % int(longe_previa.get("dano_no_atacante", -1)))
	cidade.vida = 1
	var previa: Dictionary = j.previsao_ataque(arqueiro, tiles[0])
	_ok(bool(previa.get("ok", false)), "a previa do tiro a distancia e valida: " + String(previa.get("motivo", "")))
	_ok(not bool(previa.get("mata", true)), "a previa do tiro a distancia nao anuncia morte de cidade")
	var tiro: Dictionary = j.executar({"tipo": "atacar", "unidade": arqueiro, "alvo": tiles[0]})
	_ok(bool(tiro.get("ok", false)), "o tiro a distancia e aceito: " + String(tiro.get("motivo", "")))
	_ok(not bool(tiro.get("capturou", false)), "tiro a distancia nao captura cidade nem com 1 de vida")
	_ok(int(cidade.dono) == 1, "a cidade continua do rival depois do tiro, dono %d" % int(cidade.dono))
	_ok(int(cidade.vida) == 0, "o tiro zera a vida da cidade, veio %d" % int(cidade.vida))


func _conferir_captura() -> void:
	var j = _novo()
	var tiles := _dois_tiles_livres(j)
	if tiles.size() != 2:
		_ok(false, "sem tiles livres para o teste de captura")
		return
	var colono := j._criar_unidade(1, "colono", tiles[0], 2)
	j.executar({"tipo": "fundar", "unidade": colono, "jogador": 1})
	var cidade: Dictionary = j.cidade_no_tile(tiles[0])
	if cidade.is_empty():
		_ok(false, "sem cidade do rival para capturar")
		return
	var atacante := j._criar_unidade(0, "guerreiro", tiles[1], 2)
	cidade.vida = 1

	var r: Dictionary = j.executar({"tipo": "atacar", "unidade": atacante, "alvo": tiles[0]})
	_ok(bool(r.get("ok", false)), "o ataque final a cidade e aceito")
	_ok(bool(r.get("capturou", false)), "a cidade com 1 de vida e capturada")
	_ok(int(cidade.dono) == 0, "a cidade passou para o jogador, dono %d" % int(cidade.dono))
	_ok(int(cidade.populacao) >= 1, "a cidade capturada nao fica sem populacao")
	_ok(int(cidade.vida) >= 1, "a cidade capturada nao fica com vida zero")
	_ok(String(cidade.fila) == "", "a cidade capturada perde a fila")
	_ok(not j.cidade_no_tile(tiles[0]).is_empty(), "a capital capturada continua no mapa")


func _conferir_rival_sem_recusa() -> void:
	# Ordem recusada pelo jogo vira aviso na tela do jogador ("ordem recusada"). O plano do
	# rival tem que caber inteiro: em quarenta turnos nenhuma ordem dele pode ser recusada.
	var j = _novo()
	var turnos := 0
	while turnos < 40 and String(j.estado_partida().fase) == "jogando":
		j.avancar_turno()
		turnos += 1
	var recusas := 0
	for e in j.eventos:
		if String(e.get("texto", "")).contains("recusada"):
			recusas += 1
	_ok(recusas == 0, "nenhuma ordem do rival e recusada em %d turnos, recusas %d" % [turnos, recusas])
	# A partida pode acabar antes dos quarenta turnos: jogador parado perde a ultima peca para o
	# barbaro, que desde a fatia C8 caca de verdade em vez de vagar pelo mapa inteiro. Fim por
	# dominação e resposta certa do jogo, não falha do rival; quando ele acontece, a prova cobra
	# o fim declarado com motivo em vez de exigir sobrevida que o jogo não promete.
	if turnos >= 40:
		_ok(true, "o teste do rival sem recusa rodou os quarenta turnos, rodou %d" % turnos)
	else:
		_ok(String(j.estado_partida().motivo) != "",
			"a partida acabou no turno %d com motivo declarado: %s" % [
				turnos, String(j.estado_partida().motivo)])


func _conferir_fim() -> void:
	var j = _novo()
	_ok(String(j.estado_partida().fase) == "jogando", "a partida comeca jogando")

	var j2 = _novo()
	j2.unidades = j2.unidades.filter(func(u): return int(u.dono) != 1)
	j2.cidades = j2.cidades.filter(func(c): return int(c.dono) != 1)
	_ok(String(j2.estado_partida().fase) == "vitoria", "sem rival, a partida vira vitoria")

	var j3 = _novo()
	j3.unidades = j3.unidades.filter(func(u): return int(u.dono) != 0)
	j3.cidades = j3.cidades.filter(func(c): return int(c.dono) != 0)
	_ok(String(j3.estado_partida().fase) == "derrota", "sem jogador, a partida vira derrota")

	var j4 = _novo()
	var colono := _unidade_do(j4, 0, "colono")
	if not colono.is_empty():
		j4.executar({"tipo": "fundar", "unidade": int(colono.id)})
	_ok(not j4.cidades.is_empty(), "o jogador tem cidade para o teste de limite")
	_ok(String(j4.estado_partida().fase) == "jogando", "com cidade e unidade a partida segue")


func _conferir_rival_joga() -> void:
	# O rival precisa jogar sozinho: fundar, produzir e existir depois de 60 turnos.
	var j = _novo()
	var colono := _unidade_do(j, 0, "colono")
	if not colono.is_empty():
		j.executar({"tipo": "fundar", "unidade": int(colono.id)})
	for i in range(60):
		j.avancar_turno()

	_ok(int(j.turno) == 61, "60 turnos avancam o contador, veio %d" % int(j.turno))
	var cidades_rival := 0
	for c in j.cidades:
		if int(c.dono) == 1:
			cidades_rival += 1
	var unidades_rival := 0
	for u in j.unidades:
		if int(u.dono) == 1:
			unidades_rival += 1
	_ok(cidades_rival >= 1, "o rival fundou cidade em 60 turnos, veio %d" % cidades_rival)
	_ok(unidades_rival >= 2, "o rival tem pelo menos duas unidades em 60 turnos, veio %d" % unidades_rival)

	var tudo_em_pe := true
	for u in j.unidades:
		if int(u.vida) < 1 or int(u.vida) > COMBATE.VIDA_MAX:
			tudo_em_pe = false
	_ok(tudo_em_pe, "nenhuma unidade sobrevive com vida fora de 1 a 100")
	var fase := String(j.estado_partida().fase)
	_ok(fase == "jogando" or fase == "vitoria" or fase == "derrota", "a fase depois de 60 turnos e conhecida: " + fase)


func _conferir_partida_nos_tamanhos() -> void:
	# Contrato da fase 16: a partida inteira tem de rodar no mapa pequeno e no grande, com
	# cidade fundada e produção andando até o último turno, e o rival jogando sozinho do
	# jeito que ele joga no mapa normal.
	for tamanho in TAMANHOS_DA_PARTIDA:
		_conferir_partida_no_tamanho(String(tamanho.nome), int(tamanho.largura),
			int(tamanho.altura), int(tamanho.turnos))


func _conferir_partida_no_tamanho(nome: String, largura: int, altura: int, turnos: int) -> void:
	var j = JOGO.new()
	var ok: bool = j.iniciar(SEMENTE, largura, altura)
	_ok(ok, "iniciar a partida no mapa %s devolve true" % nome)
	_ok(int(j.mapa.largura) == largura and int(j.mapa.altura) == altura,
		"a partida do mapa %s começa em %dx%d, veio %dx%d" % [
			nome, largura, altura, int(j.mapa.largura), int(j.mapa.altura)])
	var colono := _unidade_do(j, 0, "colono")
	_ok(not colono.is_empty(), "existe colono do jogador no mapa %s" % nome)
	if colono.is_empty():
		return
	var fundou: Dictionary = j.executar({"tipo": "fundar", "unidade": int(colono.id), "jogador": 0})
	_ok(bool(fundou.get("ok", false)),
		"o colono funda cidade no mapa %s: %s" % [nome, String(fundou.get("motivo", ""))])
	var cidade: Dictionary = j.cidade_no_tile(colono.tile)
	_ok(not cidade.is_empty(), "a cidade do jogador existe no mapa %s" % nome)
	if cidade.is_empty():
		return
	var cid := int(cidade.id)

	# Produção até o fim: quando a fila está vazia, ou travada por teto de unidade, o teste
	# repõe a fila com o item mais barato que a cidade aceita, e o turno roda por `executar`.
	# A prova também pesquisa, como um jogador faria: sem tecnologia nenhuma, a cidade que bate
	# no teto de unidades ergue os quatro edifícios de largada, fica sem o que produzir e o
	# teste acusava "sem opcao de producao" por causa do cenário, não do jogo. Decisão do turno
	# 52: a era antiga tem quatro edifícios gateados, então quem não pesquisa não constrói.
	_pesquisar_o_mais_barato(j)
	var enfileirou := 0
	var concluiu := 0
	var avancos := 0
	var erro_producao := ""
	var producao_minima := 99999
	var produziu_no_ultimo := false
	# O rival é medido pelo pico, não pelo número final: no mapa pequeno ele chega antes à
	# cidade do jogador e perde a tropa atacando (a regra de ataque manda atacar com vida
	# cheia, e a defesa da cidade derruba o atacante). Isso é comportamento da IA, não falha
	# do tamanho, então a prova cobra que ele cresceu e jogou, não quanto sobrou no turno 60.
	var rival_pico := 0
	var rival_cidades_pico := 0
	var rival_moveu := 0
	var turnos_com_cidade := 0
	for i in range(turnos):
		var fase := String(j.estado_partida().fase)
		var segue := fase == "jogando" and int(cidade.get("dono", -1)) == 0
		if segue:
			turnos_com_cidade += 1
			var fila_vazia := String(cidade.get("fila", "")) == ""
			var travada := bool(cidade.get("travada", false))
			if fila_vazia or travada:
				var escolha := _escolha_de_producao(j, cidade)
				if escolha.is_empty():
					if erro_producao == "":
						erro_producao = "sem opcao de producao no turno %d" % (i + 1)
				else:
					var r: Dictionary = j.executar({
						"tipo": "produzir", "cidade": cid, "item": String(escolha.id)})
					if not bool(r.get("ok", false)):
						erro_producao = "produzir recusado no turno %d: %s" % [
							i + 1, String(r.get("motivo", ""))]
					else:
						enfileirou += 1
			producao_minima = mini(producao_minima, j.producao_efetiva(cid))
			if i == turnos - 1:
				produziu_no_ultimo = j.producao_efetiva(cid) > 0
		var fila_antes := String(cidade.get("fila", ""))
		var progresso_antes := int(cidade.get("progresso", 0))
		var eventos_antes: int = j.eventos.size()
		var turno_feito: Dictionary = j.executar({"tipo": "turno"})
		if not bool(turno_feito.get("ok", false)):
			erro_producao = "turno %d recusado: %s" % [i + 1, String(turno_feito.get("motivo", ""))]
		_pesquisar_o_mais_barato(j)
		if fila_antes != "" and String(cidade.get("fila", "")) != fila_antes:
			concluiu += 1
		elif fila_antes != "" and int(cidade.get("progresso", 0)) > progresso_antes:
			avancos += 1
		var unidades_rival_agora := 0
		var cidades_rival_agora := 0
		for u in j.unidades:
			if int(u.dono) == 1:
				unidades_rival_agora += 1
		for c in j.cidades:
			if int(c.dono) == 1:
				cidades_rival_agora += 1
		rival_pico = maxi(rival_pico, unidades_rival_agora)
		rival_cidades_pico = maxi(rival_cidades_pico, cidades_rival_agora)
		var eventos_agora: int = j.eventos.size()
		for k in range(eventos_antes, eventos_agora):
			var evento_turno: Dictionary = j.eventos[k]
			if String(evento_turno.get("tipo", "")) == "rival" \
				and String(evento_turno.get("texto", "")).contains("mover"):
				rival_moveu += 1
				break

	_ok(erro_producao == "", "a producao do mapa %s andou sem recusa em %d turnos: %s" % [
		nome, turnos, erro_producao])
	_ok(enfileirou >= 1, "a cidade do mapa %s recebeu item na fila %d vezes em %d turnos" % [
		nome, enfileirou, turnos])
	_ok(concluiu >= 1, "a cidade do mapa %s entregou ao menos um item, entregou %d" % [nome, concluiu])
	# Produção parada é cidade travada: se o progresso subiu em quase todo turno, a fila
	# nunca ficou sem andamento no meio do caminho. O divisor é o turno em que a cidade existiu:
	# jogador parado perde a capital no mapa pequeno, e cobrar produção no turno 60 de uma cidade
	# tomada seria cobrar do tamanho do mapa o que é decisão de combate.
	_ok(avancos >= turnos_com_cidade / 2, "o progresso da cidade do mapa %s subiu em %d de %d turnos" % [
		nome, avancos, turnos_com_cidade])
	if int(cidade.get("dono", -1)) == 0:
		_ok(produziu_no_ultimo, "a cidade do mapa %s ainda tem producao no ultimo turno, minima %d" % [
			nome, producao_minima])
	else:
		_ok(turnos_com_cidade >= 20 and String(j.estado_partida().motivo) != "",
			"a cidade do mapa %s caiu depois de %d turnos e o fim veio declarado: %s" % [
				nome, turnos_com_cidade, String(j.estado_partida().motivo)])
	_ok(int(j.turno) == turnos + 1, "os %d turnos do mapa %s avancam o contador, veio %d" % [
		turnos, nome, int(j.turno)])
	var fase_fim := String(j.estado_partida().fase)
	_ok(fase_fim == "jogando" or fase_fim == "vitoria" or fase_fim == "derrota",
		"a fase depois de %d turnos no mapa %s e conhecida: %s" % [turnos, nome, fase_fim])

	# O rival joga sozinho em qualquer tamanho: funda cidade, produz, anda e nenhuma ordem dele
	# é recusada, mesma regra da prova do mapa normal. O número final de unidades não entra na
	# prova: a IA ataca com vida cheia e pode perder a tropa toda contra a cidade do jogador, o
	# que é decisão de combate, não falha de configuração do tamanho.
	var cidades_rival := 0
	var unidades_rival := 0
	for c in j.cidades:
		if int(c.dono) == 1:
			cidades_rival += 1
	for u in j.unidades:
		if int(u.dono) == 1:
			unidades_rival += 1
	_ok(cidades_rival >= 1, "o rival fundou cidade no mapa %s, veio %d" % [nome, cidades_rival])
	_ok(rival_cidades_pico >= 2, "o rival expandiu para duas cidades no mapa %s, pico %d" % [
		nome, rival_cidades_pico])
	_ok(rival_pico >= 3, "o rival teve tres unidades ou mais no mapa %s, pico %d" % [nome, rival_pico])
	_ok(rival_moveu >= 1, "o rival andou com unidade no mapa %s em %d turnos" % [nome, rival_moveu])
	var recusas := 0
	for e in j.eventos:
		if String(e.get("texto", "")).contains("recusada"):
			recusas += 1
	_ok(recusas == 0, "nenhuma ordem do rival e recusada no mapa %s, recusas %d" % [nome, recusas])
	var vida_ok := true
	for u in j.unidades:
		if int(u.vida) < 1 or int(u.vida) > COMBATE.VIDA_MAX:
			vida_ok = false
	_ok(vida_ok, "nenhuma unidade do mapa %s fica com vida fora de 1 a 100" % nome)

	print("mapa %s %dx%d: %d turnos, enfileirou %d, entregou %d, avancos %d, producao minima %d, fase %s, rival cidades %d pico %d, unidades pico %d fim %d, turnos com movimento %d" % [
		nome, largura, altura, turnos, enfileirou, concluiu, avancos, producao_minima, fase_fim,
		cidades_rival, rival_cidades_pico, rival_pico, unidades_rival, rival_moveu])


# Item mais barato que a cidade aceita agora. Com a fila travada por teto de unidade, unidade
# não anda, então o teste pede edifício, que é o que o painel da cidade oferece.
# Mantém o jogador pesquisando, como um jogador de verdade faz: sempre que a pesquisa fica
# livre, escolhe a tecnologia disponível mais barata. Sem isso a partida headless acumulava
# ciência sem gastar, e a cidade que batia no teto de unidades erguia os quatro edifícios de
# largada e ficava sem o que construir, porque os outros oito da era antiga e clássica pedem
# tecnologia.
func _pesquisar_o_mais_barato(j) -> void:
	if String(j.pesquisa_atual(0)) != "":
		return
	var escolhida := ""
	var menor := 1 << 30
	for tec_id: String in j.tecnologias_disponiveis(0):
		var custo := int(j.tecnologias.get(tec_id, {}).get("custo", 0))
		if custo < menor:
			menor = custo
			escolhida = tec_id
	if escolhida != "":
		j.executar({"tipo": "pesquisar", "tecnologia": escolhida})


func _escolha_de_producao(j, cidade: Dictionary) -> Dictionary:
	# Cidade no teto de unidades compra edifício, e é essa a escolha que a prova quer ver. Quando
	# não sobra edifício para construir (tudo erguido e o que falta pede tecnologia que o jogador
	# ainda não tem), a cidade continua tendo o que enfileirar: a maravilha livre e, por último, a
	# própria unidade, que espera o teto abrir com o progresso parado no custo. Sem esse degrau a
	# prova acusava "sem opção de produção" numa cidade que o jogo de fato atende.
	var quer_predio := bool(cidade.get("travada", false)) \
		and String(cidade.get("motivo_travada", "")) == "teto"
	var predio := {}
	var maravilha := {}
	var qualquer := {}
	for bruta in j.opcoes_da_cidade(int(cidade.id)):
		var op: Dictionary = bruta
		if String(op.get("bloqueio", "")) != "":
			continue
		if qualquer.is_empty() or int(op.get("custo", 0)) < int(qualquer.get("custo", 0)):
			qualquer = op
		if String(op.get("tipo", "")) == "edificio":
			if predio.is_empty() or int(op.get("custo", 0)) < int(predio.get("custo", 0)):
				predio = op
		elif String(op.get("tipo", "")) == "maravilha":
			if maravilha.is_empty() or int(op.get("custo", 0)) < int(maravilha.get("custo", 0)):
				maravilha = op
	if not quer_predio:
		return qualquer
	if not predio.is_empty():
		return predio
	if not maravilha.is_empty():
		return maravilha
	return qualquer


# Abre a memória do mapa inteiro para o dono da vez. A rota agendada da fatia 12 só pisa em casa
# explorada; esta prova mede a caminhada inteira na partida, não a fronteira da névoa, e com a
# memória fechada o destino a cinco casas nem entra no plano. A visão do turno fica como está.
func _revelar_mapa(j) -> void:
	var todas := {}
	for linha in range(j.mapa.altura):
		for coluna in range(j.mapa.largura):
			todas[Vector2i(coluna, linha)] = true
	j.explorado_do_jogador = todas


func _conferir_rota_na_partida() -> void:
	# A ordem de movimento agendada roda dentro da partida inteira: a unidade anda sozinha nos
	# turnos seguintes, sem ordem nova, e para quando chega.
	var j = _novo()
	_revelar_mapa(j)
	var u := _unidade_do(j, 0, "guerreiro")
	_ok(not u.is_empty(), "existe guerreiro do jogador para a rota agendada na partida")
	if u.is_empty():
		return
	var origem: Vector2i = u.tile
	var destino := _destino_longe(j, origem, 5)
	_ok(destino.x >= 0, "existe destino a cinco casas ou mais na partida, veio " + str(destino))
	if destino.x < 0:
		return
	# Sem peça do rival: a caminhada não pode ser interrompida por quem anda no fim de cada turno.
	j.unidades = j.unidades.filter(func(x): return int(x.dono) == 0)
	j._recalcular_visao()
	var caminho: Array = j.caminho(origem, destino, 1 << 30)
	_ok(not caminho.is_empty(), "a partida tem caminho ate o destino longe")
	if caminho.is_empty():
		return
	var custo_total := 0
	for passo_bruto in caminho:
		var passo: Vector2i = passo_bruto
		custo_total += int(j.mapa.custo_movimento(passo))
	var mov_max := int(u.movimentos_max)
	var id := int(u.id)
	var ordem: Dictionary = j.executar({"tipo": "mover", "unidade": id, "destino": destino})
	_ok(bool(ordem.ok), "a ordem longa e aceita na partida: " + String(ordem.motivo))
	if not bool(ordem.ok):
		return
	_ok(not j.rota_da_unidade(id).is_empty(), "a partida guardou a rota agendada")
	var gasto := int(ordem.get("gasto", 0))
	var voltas := 0
	while not j.rota_da_unidade(id).is_empty() and voltas < 30:
		var restante_antes := _custo_restante(j, j.rota_da_unidade(id))
		var turno_feito: Dictionary = j.executar({"tipo": "turno"})
		_ok(bool(turno_feito.get("ok", false)), "o turno %d da caminhada na partida e aceito" % (voltas + 1))
		voltas += 1
		var restante_depois := _custo_restante(j, j.rota_da_unidade(id))
		var andou := restante_antes - restante_depois
		_ok(andou > 0 and andou <= mov_max,
			"no turno %d a unidade andou %d de movimento, teto do turno %d" % [voltas, andou, mov_max])
		gasto += andou
	_ok(j.rota_da_unidade(id).is_empty(), "a caminhada na partida terminou dentro de %d turnos" % voltas)
	var chegada: Dictionary = j.unidade_por_id(id)
	_ok(not chegada.is_empty() and chegada.tile == destino, "a unidade da partida chegou no destino")
	_ok(gasto == custo_total, "a caminhada na partida gastou o custo inteiro, %d de %d" % [gasto, custo_total])
	for _i in range(5):
		j.executar({"tipo": "turno"})
	var parada: Dictionary = j.unidade_por_id(id)
	_ok(not parada.is_empty() and parada.tile == destino, "sem ordem nova a unidade fica parada no destino")



# Os números que a interface desenha na rota: uma parada por fim de turno, contando o custo
# real de cada casa. O cenário é um corredor plano de dez passos num mapa sem cidades nem
# outras peças, para a conta ser à mão: dois de movimento por turno dão cinco números a cada
# duas casas; floresta no caminho muda o custo e os números acompanham, sem inventar parada.
func _conferir_numeros_da_rota() -> void:
	var j = _novo()
	for casa_bruta in j.mapa._formas.keys():
		j.mapa._formas[casa_bruta] = 0.40
	j.unidades = []
	j.cidades = []
	j.melhorias_das_casas = {}
	_revelar_mapa(j)
	var origem := Vector2i(2, 12)
	var destino := Vector2i(12, 12)
	var passos: Array = []
	for i in range(1, 11):
		passos.append(origem + Vector2i(i, 0))
	var id: int = j._criar_unidade(0, "guerreiro", origem, 2)
	_ok(id >= 0, "ha guerreiro para a prova dos numeros da rota")
	if id < 0:
		return
	var u: Dictionary = j.unidade_por_id(id)
	var rota: Array = j.caminho(origem, destino, 1 << 30, u)
	_ok(rota.size() == 10, "o corredor plano rende dez passos, veio %d" % rota.size())
	if rota.size() != 10:
		return

	# Turno cheio, dez passos planos, dois de movimento: os números caem a cada duas casas.
	u["rota"] = rota.duplicate()
	u["movimentos"] = 2
	var assinatura_antes: int = j.assinatura().hash()
	var eventos_antes: int = j.eventos.size()
	var paradas: Array = j.paradas_da_rota(id)
	var indices := []
	var turnos := []
	var casas_parada := []
	for parada in paradas:
		indices.append(int(parada.indice))
		turnos.append(int(parada.turno))
		casas_parada.append(Vector2i(parada.casa))
	_ok(paradas.size() == 5,
		"rota plana de dez passos com dois de movimento rende cinco numeros, veio %d" % paradas.size())
	_ok(indices == [2, 4, 6, 8, 10], "os numeros caem a cada duas casas: " + str(indices))
	_ok(turnos == [1, 2, 3, 4, 5], "os turnos sao 1 a 5: " + str(turnos))
	_ok(casas_parada == [passos[1], passos[3], passos[5], passos[7], passos[9]],
		"cada numero fica na casa em que o turno termina, e o ultimo no destino")
	_ok(Vector2i(u.tile) == origem and int(u.movimentos) == 2 and u.get("rota", []) == rota,
		"a consulta dos numeros nao mexe na unidade")
	_ok(j.assinatura().hash() == assinatura_antes, "a consulta dos numeros nao muda a assinatura")
	_ok(j.eventos.size() == eventos_antes, "a consulta dos numeros nao escreve aviso no diario")

	# Depois do gasto do turno: a unidade já andou dois passos, está sem movimento e a rota que
	# sobrou tem oito. O número 1 é onde ela para agora, na casa em que está; o 5 é o destino.
	u["tile"] = passos[1]
	u["movimentos"] = 0
	u["rota"] = rota.slice(2)
	var depois: Array = j.paradas_da_rota(id)
	var indices_depois := []
	var casas_depois := []
	for parada in depois:
		indices_depois.append(int(parada.indice))
		casas_depois.append(Vector2i(parada.casa))
	_ok(depois.size() == 5, "com o turno já gasto a rota que sobrou ainda rende cinco numeros, veio %d" % depois.size())
	_ok(indices_depois == [0, 2, 4, 6, 8], "o primeiro numero fica na casa atual e os outros a cada duas casas: " + str(indices_depois))
	_ok(not casas_depois.is_empty() and casas_depois[0] == passos[1]
		and casas_depois[casas_depois.size() - 1] == destino,
		"o numero 1 fica onde a unidade está e o ultimo no destino")
	_ok(depois.size() == 5 and int(depois[0].turno) == 1 and int(depois[4].turno) == 5,
		"os turnos continuam 1 a 5 depois do gasto")

	# Floresta em três casas do corredor: o custo real entra na conta e os números se apertam
	# onde o passo é caro. Passos 2, 3 e 6 (casas 4, 5 e 8) custam 2; a parada de cada turno cai
	# em 1, 2, 3, 5, 6, 8 e 10.
	j.mapa._formas[Vector2i(4, 12)] = 0.65
	j.mapa._formas[Vector2i(5, 12)] = 0.65
	j.mapa._formas[Vector2i(8, 12)] = 0.65
	u["tile"] = origem
	u["movimentos"] = 2
	u["rota"] = rota.duplicate()
	var eventos_do_misto: int = j.eventos.size()
	var mistas: Array = j.paradas_da_rota(id)
	var indices_mistas := []
	var casas_mistas := []
	for parada in mistas:
		indices_mistas.append(int(parada.indice))
		casas_mistas.append(Vector2i(parada.casa))
	_ok(mistas.size() == 7, "com floresta no caminho a rota rende sete numeros, veio %d" % mistas.size())
	_ok(indices_mistas == [1, 2, 3, 5, 6, 8, 10],
		"o custo real de cada casa decide onde o turno para: " + str(indices_mistas))
	_ok(casas_mistas == [passos[0], passos[1], passos[2], passos[4], passos[5], passos[7], passos[9]],
		"as casas dos numeros acompanham o custo do terreno")
	_ok(u.get("rota", []) == rota and int(u.movimentos) == 2 and Vector2i(u.tile) == origem,
		"a consulta com custo misto tambem nao mexe na unidade")
	_ok(j.eventos.size() == eventos_do_misto, "a consulta com custo misto nao escreve aviso")
	j.mapa._formas[Vector2i(4, 12)] = 0.40
	j.mapa._formas[Vector2i(5, 12)] = 0.40
	j.mapa._formas[Vector2i(8, 12)] = 0.40

	# Rota que o turno atual consome inteira não tem parada futura: nenhum número fica no mapa.
	u["tile"] = origem
	u["movimentos"] = 2
	u["rota"] = [passos[0], passos[1]]
	_ok(j.paradas_da_rota(id).is_empty(), "rota que cabe no turno atual nao rende numero")
	u["rota"] = []
	_ok(j.paradas_da_rota(id).is_empty(), "unidade sem rota nao rende numero")
	_ok(j.paradas_da_rota(999999).is_empty(), "unidade inexistente nao rende numero")

	# Rota que virou água no primeiro passo: a caminhada para com motivo, e parada interrompida
	# não ganha número. A simulação é muda, então o diário não recebe aviso de uma consulta.
	j.mapa._formas[passos[0]] = 0.20
	u["tile"] = origem
	u["movimentos"] = 2
	u["rota"] = [passos[0], passos[1]]
	var eventos_da_parada: int = j.eventos.size()
	_ok(j.paradas_da_rota(id).is_empty(), "rota interrompida com motivo nao ganha numero")
	_ok(j.eventos.size() == eventos_da_parada, "a rota interrompida na consulta nao escreve aviso")
	j.mapa._formas[passos[0]] = 0.40


# Primeira casa livre a pelo menos essa distância hexagonal da origem que é alcançável a pé:
# o mapa pode ter bolsão de terra cercado de montanha e água, e a caminhada não atravessa isso.
func _destino_longe(j, origem: Vector2i, distancia: int) -> Vector2i:
	var vistos := {origem: true}
	var fila := [origem]
	while not fila.is_empty():
		var atual: Vector2i = fila.pop_front()
		for vizinha_bruta in j.mapa.vizinhos(atual):
			var vizinha: Vector2i = vizinha_bruta
			if vistos.has(vizinha) or not j.mapa.passavel(vizinha):
				continue
			vistos[vizinha] = true
			fila.append(vizinha)
	var melhor := Vector2i(-9999, -9999)
	for casa_bruta in vistos.keys():
		var casa: Vector2i = casa_bruta
		var dx := casa.x - origem.x
		var dy := casa.y - origem.y
		if maxi(absi(dx), maxi(absi(dy), absi(dx + dy))) < distancia:
			continue
		if not j.unidade_no_tile(casa).is_empty() or not j.cidade_no_tile(casa).is_empty():
			continue
		if melhor.x < 0 or casa.y < melhor.y or (casa.y == melhor.y and casa.x < melhor.x):
			melhor = casa
	return melhor


# Custo de movimento do que ainda falta andar. A rota devolvida pela simulação começa na casa
# atual, que não se paga, por isso o primeiro passo fica de fora da soma.
func _custo_restante(j, rota: Array) -> int:
	var total := 0
	var primeiro := true
	for passo_bruto in rota:
		var passo: Vector2i = passo_bruto
		if primeiro:
			primeiro = false
			continue
		total += int(j.mapa.custo_movimento(passo))
	return total


func _conferir_determinismo() -> void:
	# Mesma semente, mesmos comandos, com a IA do rival no meio: a assinatura tem de bater.
	var a = _novo(20261201)
	var b = _novo(20261201)
	var colono_a := _unidade_do(a, 0, "colono")
	var colono_b := _unidade_do(b, 0, "colono")
	if not colono_a.is_empty():
		a.executar({"tipo": "fundar", "unidade": int(colono_a.id)})
	if not colono_b.is_empty():
		b.executar({"tipo": "fundar", "unidade": int(colono_b.id)})
	for i in range(30):
		a.avancar_turno()
		b.avancar_turno()
	_ok(a.assinatura() == b.assinatura(), "duas partidas iguais com IA continuam iguais")
	_ok(a.estado_partida() == b.estado_partida(), "as duas partidas terminam na mesma fase")

	# A rota agendada também é estado: as mesmas ordens nas duas partidas têm de dar a mesma
	# assinatura no fim da caminhada, com a IA do rival andando no meio.
	# O guerreiro do jogador pode morrer nos trinta turnos (o rival cresce e ataca), e a
	# prova da rota nao pode depender de sobrevivente: o cenario poe um guerreiro novo no
	# tile da capital, que e regiao grande o bastante para haver destino a cinco casas.
	var capital: Vector2i = Vector2i(-1, -1)
	for c in a.cidades:
		if int(c.dono) == 0:
			capital = c.tile
			break
	_ok(capital.x >= 0, "a partida do determinismo tem capital do jogador")
	if capital.x < 0:
		return
	var ua: Dictionary = a.unidade_por_id(a._criar_unidade(0, "guerreiro", capital, 2))
	var ub: Dictionary = b.unidade_por_id(b._criar_unidade(0, "guerreiro", capital, 2))
	_ok(not ua.is_empty() and not ub.is_empty(), "as duas partidas tem guerreiro para a rota longa")
	if ua.is_empty() or ub.is_empty():
		return
	var destino := _destino_longe(a, ua.tile, 5)
	_ok(destino.x >= 0, "existe destino longo depois de trinta turnos, veio " + str(destino))
	if destino.x < 0:
		return
	var ra: Dictionary = a.executar({"tipo": "mover", "unidade": int(ua.id), "destino": destino})
	var rb: Dictionary = b.executar({"tipo": "mover", "unidade": int(ub.id), "destino": destino})
	_ok(bool(ra.ok) and bool(rb.ok), "as duas partidas aceitam a mesma rota longa: \"%s\" e \"%s\"" % [
		String(ra.get("motivo", "")), String(rb.get("motivo", ""))])
	if not (bool(ra.ok) and bool(rb.ok)):
		return
	for i in range(10):
		a.avancar_turno()
		b.avancar_turno()
	_ok(a.assinatura() == b.assinatura(), "duas partidas com a mesma rota agendada continuam iguais")
