extends SceneTree
# Prova da partida inteira: combate, captura de cidade, fim de jogo e rival jogando sozinho.
# Roda sem tela: Godot --headless --path . --script tools/teste_partida.gd --quit

const JOGO := preload("res://scripts/sim/jogo.gd")
const COMBATE := preload("res://scripts/sim/combate.gd")
const SEMENTE := 20261129

var falhas := 0
var provas := 0


func _initialize() -> void:
	print("== teste da partida ==")
	_conferir_campos()
	_conferir_recusas()
	_conferir_dano()
	_conferir_morte()
	_conferir_cidade()
	_conferir_tiro_a_distancia()
	_conferir_captura()
	_conferir_fim()
	_conferir_rival_sem_recusa()
	_conferir_rival_joga()
	_conferir_determinismo()
	print("")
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


func _unidade_do(j, dono: int, tipo: String) -> Dictionary:
	for u in j.unidades:
		if int(u.dono) == dono and String(u.tipo) == tipo:
			return u
	return {}


# ------------------------------------------------------------------ provas

func _conferir_campos() -> void:
	var j = _novo()
	var total := 0
	for u in j.unidades:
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

	var antes := j.assinatura()
	var r: Dictionary = j.executar({"tipo": "atacar", "unidade": atacante, "alvo": b})
	_ok(bool(r.get("ok", false)), "o ataque e aceito")
	_ok(int(r.dano_no_alvo) == int(previa.dano_no_alvo), "o dano aplicado e o mesmo da previa")
	_ok(int(r.dano_no_atacante) == int(previa.dano_no_atacante), "o dano sofrido e o mesmo da previa")
	_ok(j.assinatura() != antes, "o ataque muda a assinatura")

	var d: Dictionary = j.unidade_por_id(defensor)
	var at: Dictionary = j.unidade_por_id(atacante)
	_ok(int(d.vida) == 50, "o defensor ficou com 50 de vida, veio %d" % int(d.vida))
	_ok(int(at.vida) == 50, "o atacante ficou com 50 de vida, veio %d" % int(at.vida))
	_ok(int(at.movimentos) == 1, "atacar custa um movimento, sobraram %d" % int(at.movimentos))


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
	_ok(int(previa.dano_no_atacante) == 0, "cidade nao retalia no mesmo instante")
	var vida_antes := int(cidade.vida)
	var r: Dictionary = j.executar({"tipo": "atacar", "unidade": atacante, "alvo": tiles[0]})
	_ok(bool(r.get("ok", false)), "o ataque a cidade e aceito")
	_ok(int(cidade.vida) == vida_antes - int(r.dano_no_alvo), "a cidade perdeu exatamente o dano previsto")
	_ok(not bool(r.capturou), "com a cidade de pe nao ha captura")

	# A cidade vizinha bate de volta em quem esta encostado nela, no fim do turno.
	var antes_unidade := int(j.unidade_por_id(atacante).vida)
	j.avancar_turno()
	var depois_unidade := int(j.unidade_por_id(atacante).get("vida", 0)) if not j.unidade_por_id(atacante).is_empty() else 0
	_ok(depois_unidade <= antes_unidade, "a cidade machuca quem esta encostado nela, %d para %d" % [antes_unidade, depois_unidade])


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
	_ok(turnos >= 20, "o teste do rival sem recusa rodou turnos suficientes, rodou %d" % turnos)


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
