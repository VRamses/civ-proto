extends RefCounted
# Decisão do rival para um turno, contra docs/estudio/08-contrato-combate-ia.md, seção 2.
#
# Entrada: a visão que a partida monta (grade, vizinhos, unidades, cidades,
# produção disponível, tecnologias e pesquisa atual). Saída: a lista de comandos
# do turno. Sem estado, sem sorteio, sem relógio, sem arquivo e sem ler o jogo.
#
# A visão é a única fonte de verdade: a IA não conhece a regra de vizinhança do
# hexágono nem tabela de custo. Distância de alcance é contada em passos de
# "vizinhos"; orçamento de movimento é contado no "custo" de entrada da grade.

const MAX_CIDADES := 4
const RAIO_AMEACA := 4
const RAIO_GUARNICAO := 3
const VIDA_PARA_ATACAR := 60
const VIDA_DO_ALVO_FRACO := 40
const DISTANCIA_ENTRE_CIDADES := 2
const LONGE := 9999


static func planejar(visao: Dictionary) -> Array:
	var dono := int(visao.get("dono", 1))
	var cidades: Array = _do_dono(visao.get("cidades", []), dono)
	var unidades: Array = _do_dono(visao.get("unidades", []), dono)
	var cidades_inimigas: Array = _de_outros(visao.get("cidades", []), dono)
	var inimigos: Array = _de_outros(visao.get("unidades", []), dono)
	var usados := {}
	var saida: Array = []
	saida.append_array(_producao(visao, cidades, unidades, inimigos))
	# Tratado em vigor fecha o ataque para os dois lados no motor: planejar ataque agora só
	# produziria ordem recusada, que aparece na tela como IA desalinhada.
	if not bool(visao.get("tratado", false)):
		saida.append_array(_ataques(visao, unidades, cidades_inimigas, inimigos, usados))
	saida.append_array(_fundacoes(visao, unidades, cidades, cidades_inimigas, usados))
	saida.append_array(_caminhadas(visao, unidades, cidades, cidades_inimigas, usados))
	saida.append_array(_marchas(visao, unidades, cidades, cidades_inimigas, inimigos, usados))
	saida = _uma_casa_por_movimento(saida)
	var pesquisa := _pesquisa(visao, dono)
	if not pesquisa.is_empty():
		saida.append(pesquisa)
	return saida


# ------------------------------------------------------------------ casa única

static func _uma_casa_por_movimento(comandos: Array) -> Array:
	# Uma casa por unidade no fim do turno. Duas ordens de mover para o mesmo tile seriam a
	# segunda recusada pelo jogo, e a recusa vira aviso na tela do jogador. Fica a primeira,
	# que é a da fase de maior prioridade (colono antes de militar), e o resto do plano não muda.
	var reservadas := {}
	var saida: Array = []
	for bruto in comandos:
		if typeof(bruto) != TYPE_DICTIONARY or String(bruto.get("tipo", "")) != "mover":
			saida.append(bruto)
			continue
		var destino: Vector2i = bruto.get("destino", Vector2i(-1, -1))
		if reservadas.has(destino):
			continue
		reservadas[destino] = true
		saida.append(bruto)
	return saida


# ------------------------------------------------------------------ produção

static func _producao(visao: Dictionary, cidades: Array, unidades: Array, inimigos: Array) -> Array:
	var opcoes: Dictionary = visao.get("producao_disponivel", {})
	var dono := int(visao.get("dono", -1))
	var teto := int(visao.get("teto_unidades", 0))
	var minhas := 0
	var colono_vivo := false
	for bruto in unidades:
		var u: Dictionary = bruto
		if dono >= 0 and int(u.get("dono", dono)) != dono:
			continue
		minhas += 1
		if String(u.get("tipo", "")) == "colono":
			colono_vivo = true
	# Teto zero quer dizer sem teto: o espaço livre fica grande em vez de virar caso especial.
	var livre := LONGE
	if teto > 0:
		livre = teto - minhas
	var saida: Array = []
	for bruto in cidades:
		var cidade: Dictionary = bruto
		if String(cidade.get("fila", "")) != "":
			continue
		var id := int(cidade.get("id", -1))
		if not opcoes.has(id):
			continue
		var itens: Array = opcoes[id]
		if itens.is_empty():
			continue
		var tile: Vector2i = cidade.get("tile", Vector2i(-1, -1))
		var passos := _passos(visao, tile)
		var ameaca := false
		for inimigo_bruto in inimigos:
			var inimigo: Dictionary = inimigo_bruto
			var alvo: Vector2i = inimigo.get("tile", Vector2i(-1, -1))
			if int(passos.get(alvo, LONGE)) <= RAIO_AMEACA:
				ameaca = true
				break
		var item := ""
		if ameaca:
			item = _mais_barato(itens, "militar")
		# A corrida de obras da vitória por construção entra antes do crescimento: obra que falta
		# é o que fecha a partida, e a lista chega vazia no modo de tecnologias, então o caminho
		# de antes continua idêntico. Obra ainda bloqueada não está em `itens`, e aí a escolha
		# segue a cadeia de sempre.
		if item == "":
			item = _obra_da_corrida(itens, visao.get("vitoria_obras", []))
		# Cidade infeliz compra felicidade antes de qualquer outra coisa, e cidade sem espaço
		# para unidade compra edifício. Era o que faltava: o pedido de unidade no teto era
		# recusado e a produção da cidade se perdia, então a IA terminava com zero edifício.
		if item == "" and int(cidade.get("felicidade", 4)) <= 0:
			item = _melhor_edificio(itens, true)
		if item == "" and livre <= 0:
			item = _melhor_edificio(itens, false)
		if item == "" and cidades.size() < MAX_CIDADES and not colono_vivo:
			item = _por_id(itens, "colono")
		if item == "" and livre > 0:
			item = _mais_barato(itens, "")
		if item == "":
			# Sem edifício disponível e sem espaço, a unidade fica na fila e espera o teto
			# abrir: o progresso para no custo, então nada se perde.
			item = _melhor_edificio(itens, false)
		if item == "":
			item = _mais_barato(itens, "militar")
		if item == "":
			continue
		saida.append({"tipo": "produzir", "cidade": id, "item": item})
		if item == "colono":
			colono_vivo = true
	return saida


# Edifício mais barato da lista, com a opção de exigir que ele dê felicidade. A escolha olha
# o `tipo` e não a `classe`, porque edifício não tem classe: é o que separa esta função de
# _mais_barato, que filtra unidade por classe militar ou civil.
static func _melhor_edificio(itens: Array, exigir_felicidade: bool) -> String:
	var melhor := ""
	var melhor_custo := LONGE
	for bruto in itens:
		var item: Dictionary = bruto
		if String(item.get("tipo", "")) != "edificio":
			continue
		if exigir_felicidade and int(item.get("felicidade", 0)) <= 0:
			continue
		var custo := int(item.get("custo", LONGE))
		var id := String(item.get("id", ""))
		if custo < melhor_custo or (custo == melhor_custo and _antes_texto(id, melhor)):
			melhor_custo = custo
			melhor = id
	return melhor


# Obra da corrida que a cidade pode erguer agora: a mais barata entre as que ainda faltam ao
# dono. Lista vazia (modo de tecnologias, ou corrida completa) devolve "", e a escolha segue a
# cadeia de sempre. Obra bloqueada por tecnologia nem chega aqui: o jogo já a tirou de `itens`.
static func _obra_da_corrida(itens: Array, faltam: Array) -> String:
	var melhor := ""
	var melhor_custo := LONGE
	for bruto in itens:
		var item: Dictionary = bruto
		var id := String(item.get("id", ""))
		if not faltam.has(id):
			continue
		var custo := int(item.get("custo", LONGE))
		if custo < melhor_custo or (custo == melhor_custo and _antes_texto(id, melhor)):
			melhor_custo = custo
			melhor = id
	return melhor


static func _mais_barato(itens: Array, classe: String) -> String:
	var melhor := ""
	var melhor_custo := LONGE
	for bruto in itens:
		var item: Dictionary = bruto
		if classe != "" and String(item.get("classe", "")) != classe:
			continue
		var custo := int(item.get("custo", LONGE))
		var id := String(item.get("id", ""))
		if custo < melhor_custo or (custo == melhor_custo and _antes_texto(id, melhor)):
			melhor_custo = custo
			melhor = id
	return melhor


static func _por_id(itens: Array, procurado: String) -> String:
	for bruto in itens:
		var item: Dictionary = bruto
		if String(item.get("id", "")) == procurado:
			return procurado
	return ""


static func _antes_texto(a: String, b: String) -> bool:
	if b == "":
		return true
	return a < b


# ------------------------------------------------------------------- combate

static func _ataques(visao: Dictionary, unidades: Array, cidades_inimigas: Array, inimigos: Array, usados: Dictionary) -> Array:
	var saida: Array = []
	# O jogo aplica as ordens em sequencia: o alvo de um ataque pode morrer antes do proximo,
	# e o tile vazio faz a segunda ordem ser recusada e virar aviso na tela do jogador. A IA
	# planeja o turno inteiro de uma vez, entao considera o tile atacado consumido e nunca
	# emite segundo ataque para o mesmo alvo, do mesmo jeito que _uma_casa_por_movimento
	# reserva uma casa por unidade.
	var alvos_consumidos := {}
	for bruto in unidades:
		var u: Dictionary = bruto
		var id := int(u.get("id", -1))
		if usados.has(id):
			continue
		if int(u.get("movimentos", 0)) <= 0:
			continue
		if int(u.get("forca", 0)) <= 0:
			continue
		var origem: Vector2i = u.get("tile", Vector2i(-1, -1))
		var passos := _passos(visao, origem)
		var alvo := _escolher_alvo(u, passos, cidades_inimigas, inimigos, alvos_consumidos)
		if alvo.x < 0:
			continue
		saida.append({"tipo": "atacar", "unidade": id, "alvo": alvo})
		alvos_consumidos[alvo] = true
		usados[id] = true
	return saida


static func _escolher_alvo(u: Dictionary, passos: Dictionary, cidades_inimigas: Array, inimigos: Array, alvos_consumidos: Dictionary) -> Vector2i:
	var vida := int(u.get("vida", 0))
	var alcance := int(u.get("alcance", 1))
	var escolhido := {}
	for bruto in inimigos:
		var inimigo: Dictionary = bruto
		var tile: Vector2i = inimigo.get("tile", Vector2i(-1, -1))
		if alvos_consumidos.has(tile):
			continue
		var dist := int(passos.get(tile, LONGE))
		if dist > alcance:
			continue
		var candidato := {"tile": tile, "vida": int(inimigo.get("vida", 100)), "cidade": false, "dist": dist}
		if not _pode_atacar(vida, candidato):
			continue
		if escolhido.is_empty() or _alvo_melhor(candidato, escolhido):
			escolhido = candidato
	for bruto in cidades_inimigas:
		var cidade: Dictionary = bruto
		var tile: Vector2i = cidade.get("tile", Vector2i(-1, -1))
		if alvos_consumidos.has(tile):
			continue
		var dist := int(passos.get(tile, LONGE))
		if dist > alcance:
			continue
		var candidato := {"tile": tile, "vida": int(cidade.get("vida", 100)), "cidade": true, "dist": dist}
		if not _pode_atacar(vida, candidato):
			continue
		if escolhido.is_empty() or _alvo_melhor(candidato, escolhido):
			escolhido = candidato
	if escolhido.is_empty():
		return Vector2i(-1, -1)
	return escolhido.get("tile", Vector2i(-1, -1))


static func _pode_atacar(vida: int, alvo: Dictionary) -> bool:
	var vida_do_alvo := int(alvo.get("vida", 100))
	if vida >= VIDA_PARA_ATACAR:
		return true
	if vida_do_alvo >= VIDA_DO_ALVO_FRACO:
		return false
	return true


static func _nota_do_alvo(alvo: Dictionary) -> int:
	# Cidade inimiga já caída é o alvo número um quando está adjacente.
	if bool(alvo.get("cidade", false)) and int(alvo.get("vida", 100)) < VIDA_DO_ALVO_FRACO and int(alvo.get("dist", LONGE)) <= 1:
		return 0
	return 1


static func _alvo_melhor(candidato: Dictionary, atual: Dictionary) -> bool:
	var nota := _nota_do_alvo(candidato)
	var nota_atual := _nota_do_alvo(atual)
	if nota != nota_atual:
		return nota < nota_atual
	var vida := int(candidato.get("vida", 100))
	var vida_atual := int(atual.get("vida", 100))
	if vida != vida_atual:
		return vida < vida_atual
	var dist := int(candidato.get("dist", LONGE))
	var dist_atual := int(atual.get("dist", LONGE))
	if dist != dist_atual:
		return dist < dist_atual
	return _antes(candidato.get("tile", Vector2i(-1, -1)), atual.get("tile", Vector2i(-1, -1)))


# ----------------------------------------------------------------- fundação

static func _fundacoes(visao: Dictionary, unidades: Array, cidades: Array, cidades_inimigas: Array, usados: Dictionary) -> Array:
	var saida: Array = []
	if cidades.size() >= MAX_CIDADES:
		return saida
	var todas: Array = []
	todas.append_array(cidades)
	todas.append_array(cidades_inimigas)
	for bruto in unidades:
		var u: Dictionary = bruto
		var id := int(u.get("id", -1))
		if usados.has(id):
			continue
		if String(u.get("tipo", "")) != "colono":
			continue
		var tile: Vector2i = u.get("tile", Vector2i(-1, -1))
		if not _cidade_em(todas, tile).is_empty():
			continue
		if _unidade_vizinha(visao, id, tile, int(visao.get("dono", 1))):
			continue
		if not _espaco_para_cidade(visao, tile, todas):
			continue
		saida.append({"tipo": "fundar", "unidade": id})
		usados[id] = true
	return saida


static func _unidade_vizinha(visao: Dictionary, id: int, tile: Vector2i, dono: int) -> bool:
	# Olha a visão inteira, e não a lista de unidades do dono: unidade do próprio lado não
	# impede fundar, ela é a guarnição natural da cidade. Só a do outro lado pesa, porque
	# cidade fundada ao lado de tropa inimiga nasce sitiada. A guarda antiga olhava as duas,
	# e aí o colono ficava travado para sempre quando o guerreiro inicial parava na casa
	# vizinha e não tinha para onde sair: as duas unidades se esperavam no lugar até o
	# turno 300, e a partida terminava sem ninguém ter fundado cidade.
	var vizinhos: Array = _vizinhos(visao, tile)
	for bruto in visao.get("unidades", []):
		var outra: Dictionary = bruto
		if int(outra.get("id", -1)) == id:
			continue
		if int(outra.get("dono", -1)) == dono:
			continue
		if vizinhos.has(outra.get("tile", Vector2i(-1, -1))):
			return true
	return false


static func _espaco_para_cidade(visao: Dictionary, tile: Vector2i, cidades: Array) -> bool:
	var passos := _passos(visao, tile)
	for bruto in cidades:
		var cidade: Dictionary = bruto
		var outro: Vector2i = cidade.get("tile", Vector2i(-1, -1))
		if int(passos.get(outro, LONGE)) < DISTANCIA_ENTRE_CIDADES:
			return false
	return true


# ---------------------------------------------------------- colono sem alvo

static func _caminhadas(visao: Dictionary, unidades: Array, cidades: Array, cidades_inimigas: Array, usados: Dictionary) -> Array:
	var saida: Array = []
	var todas: Array = []
	todas.append_array(cidades)
	todas.append_array(cidades_inimigas)
	var ocupados := _tiles_ocupados(cidades, cidades_inimigas, unidades)
	var mapa_cidades := _mapa_multi(visao, _tiles_de(todas))
	for bruto in unidades:
		var u: Dictionary = bruto
		var id := int(u.get("id", -1))
		if usados.has(id):
			continue
		if String(u.get("tipo", "")) != "colono":
			continue
		var movimentos := int(u.get("movimentos", 0))
		if movimentos <= 0:
			continue
		var pos: Vector2i = u.get("tile", Vector2i(-1, -1))
		var alcancaveis := _distancias(visao, pos)
		var melhor := pos
		var melhor_nota := int(mapa_cidades.get(pos, LONGE))
		for chave in alcancaveis.keys():
			var p: Vector2i = chave
			if p == pos:
				continue
			if int(alcancaveis[p]) > movimentos:
				continue
			if ocupados.has(p):
				continue
			if not _espaco_para_cidade(visao, p, todas):
				continue
			var nota := int(mapa_cidades.get(p, LONGE))
			if nota > melhor_nota:
				melhor_nota = nota
				melhor = p
		if melhor != pos:
			saida.append({"tipo": "mover", "unidade": id, "destino": melhor})
			usados[id] = true
	return saida


# ------------------------------------------------------------------- marcha

static func _marchas(visao: Dictionary, unidades: Array, cidades: Array, cidades_inimigas: Array, inimigos: Array, usados: Dictionary) -> Array:
	var saida: Array = []
	var ocupados := _tiles_ocupados(cidades, cidades_inimigas, unidades)
	# Casa de inimigo também está ocupada: entrar nela é atacar, e atacar é a fase de ataque.
	# Sem isto a marcha escolhia o tile do alvo, o jogo recusava o movimento e a unidade ficava
	# parada ali para sempre, tentando de novo todo turno.
	for bruto in inimigos:
		var inimigo: Dictionary = bruto
		ocupados[Vector2i(inimigo.get("tile", Vector2i(-1, -1)))] = true
	for bruto in unidades:
		var u: Dictionary = bruto
		var id := int(u.get("id", -1))
		if usados.has(id):
			continue
		if String(u.get("tipo", "")) == "colono":
			continue
		# Navio planeja no mar e a busca de rota da IA é de terra: mandar trirreme pela grade de
		# terra faria o jogo recusar a ordem todo turno. Enquanto não existe plano naval, a peça
		# fica na água e o turno dela é não pedir nada, que é melhor que pedir o impossível.
		if String(u.get("classe", "")) == "naval":
			continue
		var movimentos := int(u.get("movimentos", 0))
		if movimentos <= 0:
			continue
		var pos: Vector2i = u.get("tile", Vector2i(-1, -1))
		var alvo := Vector2i(-1, -1)
		if String(u.get("classe", "")) == "militar":
			var guarnicao := _cidade_ameacada(visao, pos, cidades, inimigos)
			alvo = _alvo_da_marcha(visao, pos, cidades, cidades_inimigas, inimigos, guarnicao)
		else:
			# Civil fora do colono (trabalhador) não combate: volta para a cidade mais próxima.
			alvo = _mais_proximo(visao, pos, cidades)
		if alvo.x < 0:
			continue
		var destino := _aproximar(visao, pos, alvo, movimentos, ocupados)
		if destino == pos:
			continue
		saida.append({"tipo": "mover", "unidade": id, "destino": destino})
		usados[id] = true
	return saida


static func _cidade_ameacada(visao: Dictionary, pos: Vector2i, cidades: Array, inimigos: Array) -> Vector2i:
	# Guarnecer a própria cidade ameaçada mais próxima desta unidade.
	if inimigos.is_empty() or cidades.is_empty():
		return Vector2i(-1, -1)
	var passos_da_unidade := _passos(visao, pos)
	var melhor := Vector2i(-1, -1)
	var melhor_dist := LONGE
	for bruto in cidades:
		var cidade: Dictionary = bruto
		var tile: Vector2i = cidade.get("tile", Vector2i(-1, -1))
		if not _cidade_sob_ameaca(visao, tile, inimigos):
			continue
		var d := int(passos_da_unidade.get(tile, LONGE))
		if d < melhor_dist or (d == melhor_dist and _antes(tile, melhor)):
			melhor_dist = d
			melhor = tile
	return melhor


static func _cidade_sob_ameaca(visao: Dictionary, tile: Vector2i, inimigos: Array) -> bool:
	var passos := _passos(visao, tile)
	for bruto in inimigos:
		var inimigo: Dictionary = bruto
		var outro: Vector2i = inimigo.get("tile", Vector2i(-1, -1))
		if int(passos.get(outro, LONGE)) <= RAIO_GUARNICAO:
			return true
	return false


static func _alvo_da_marcha(visao: Dictionary, pos: Vector2i, cidades: Array, cidades_inimigas: Array, inimigos: Array, guarnicao: Vector2i) -> Vector2i:
	if guarnicao.x >= 0:
		return guarnicao
	if not cidades_inimigas.is_empty():
		return _mais_proximo(visao, pos, cidades_inimigas)
	if not inimigos.is_empty():
		return _mais_proximo(visao, pos, inimigos)
	if not cidades.is_empty():
		return _mais_proximo(visao, pos, cidades)
	return Vector2i(-1, -1)


static func _aproximar(visao: Dictionary, pos: Vector2i, alvo: Vector2i, movimentos: int, ocupados: Dictionary) -> Vector2i:
	var passos_do_alvo := _passos(visao, alvo)
	var atual := int(passos_do_alvo.get(pos, LONGE))
	if atual <= 1:
		return pos
	var alcancaveis := _distancias(visao, pos)
	var melhor := pos
	var melhor_dist := atual
	for chave in alcancaveis.keys():
		var p: Vector2i = chave
		if p == pos:
			continue
		if int(alcancaveis[p]) > movimentos:
			continue
		if ocupados.has(p):
			continue
		var d := int(passos_do_alvo.get(p, LONGE))
		if d < melhor_dist:
			melhor_dist = d
			melhor = p
	return melhor


static func _mais_proximo(visao: Dictionary, pos: Vector2i, alvos: Array) -> Vector2i:
	var passos := _passos(visao, pos)
	var melhor := Vector2i(-1, -1)
	var melhor_dist := LONGE
	for bruto in alvos:
		var alvo: Dictionary = bruto
		var tile: Vector2i = alvo.get("tile", Vector2i(-1, -1))
		var d := int(passos.get(tile, LONGE))
		if d < melhor_dist or (d == melhor_dist and _antes(tile, melhor)):
			melhor_dist = d
			melhor = tile
	return melhor


# ------------------------------------------------------------------ pesquisa

static func _pesquisa(visao: Dictionary, dono: int) -> Dictionary:
	if String(visao.get("pesquisa_atual", "")) != "":
		return {}
	var tecnologias: Array = visao.get("tecnologias", [])
	if tecnologias.is_empty():
		return {}
	return {"tipo": "pesquisar", "jogador": dono, "tecnologia": String(tecnologias[0])}


# ------------------------------------------------------------------ suporte

static func _do_dono(lista: Array, dono: int) -> Array:
	var saida: Array = []
	for bruto in lista:
		if typeof(bruto) != TYPE_DICTIONARY:
			continue
		var registro: Dictionary = bruto
		if int(registro.get("dono", -1)) == dono:
			saida.append(registro)
	return saida


static func _de_outros(lista: Array, dono: int) -> Array:
	var saida: Array = []
	for bruto in lista:
		if typeof(bruto) != TYPE_DICTIONARY:
			continue
		var registro: Dictionary = bruto
		if int(registro.get("dono", -1)) != dono:
			saida.append(registro)
	return saida


static func _antes(a: Vector2i, b: Vector2i) -> bool:
	if a.y != b.y:
		return a.y < b.y
	return a.x < b.x


static func _vizinhos(visao: Dictionary, tile: Vector2i) -> Array:
	var vizinhos: Dictionary = visao.get("vizinhos", {})
	var lista: Array = vizinhos.get(tile, [])
	return lista


static func _custo(visao: Dictionary, tile: Vector2i) -> int:
	var grade: Dictionary = visao.get("grade", {})
	if not grade.has(tile):
		return -1
	var info: Dictionary = grade[tile]
	if not bool(info.get("passavel", false)):
		return -1
	return int(info.get("custo", 1))


static func _cidade_em(cidades: Array, tile: Vector2i) -> Dictionary:
	for bruto in cidades:
		var cidade: Dictionary = bruto
		if Vector2i(cidade.get("tile", Vector2i(-1, -1))) == tile:
			return cidade
	return {}


static func _tiles_de(registros: Array) -> Array:
	var saida: Array = []
	for bruto in registros:
		var registro: Dictionary = bruto
		saida.append(Vector2i(registro.get("tile", Vector2i(-1, -1))))
	return saida


static func _tiles_ocupados(cidades: Array, cidades_inimigas: Array, unidades: Array) -> Dictionary:
	var ocupados := {}
	for bruto in cidades:
		var cidade: Dictionary = bruto
		ocupados[Vector2i(cidade.get("tile", Vector2i(-1, -1)))] = true
	for bruto in cidades_inimigas:
		var cidade: Dictionary = bruto
		ocupados[Vector2i(cidade.get("tile", Vector2i(-1, -1)))] = true
	for bruto in unidades:
		var unidade: Dictionary = bruto
		ocupados[Vector2i(unidade.get("tile", Vector2i(-1, -1)))] = true
	return ocupados


static func _passos(visao: Dictionary, origem: Vector2i) -> Dictionary:
	# Distância em passos de vizinhança, exatamente a lista que a visão entrega.
	var dist := {}
	dist[origem] = 0
	var fila: Array = [origem]
	var i := 0
	while i < fila.size():
		var atual: Vector2i = fila[i]
		i += 1
		for bruto in _vizinhos(visao, atual):
			var proximo: Vector2i = bruto
			if dist.has(proximo):
				continue
			dist[proximo] = int(dist[atual]) + 1
			fila.append(proximo)
	return dist


static func _distancias(visao: Dictionary, origem: Vector2i) -> Dictionary:
	# Custo de entrada de cada tile alcançável, com Dijkstra (custo vem da visão).
	var custos := {}
	custos[origem] = 0
	var abertos: Array = [origem]
	while not abertos.is_empty():
		var escolhido := 0
		for i in range(1, abertos.size()):
			var p: Vector2i = abertos[i]
			var q: Vector2i = abertos[escolhido]
			var custo_p := int(custos.get(p, LONGE))
			var custo_q := int(custos.get(q, LONGE))
			if custo_p < custo_q or (custo_p == custo_q and _antes(p, q)):
				escolhido = i
		var atual: Vector2i = abertos[escolhido]
		abertos.remove_at(escolhido)
		for bruto in _vizinhos(visao, atual):
			var proximo: Vector2i = bruto
			var custo := _custo(visao, proximo)
			if custo <= 0:
				continue
			var novo := int(custos[atual]) + custo
			if custos.has(proximo) and int(custos[proximo]) <= novo:
				continue
			custos[proximo] = novo
			abertos.append(proximo)
	return custos


static func _mapa_multi(visao: Dictionary, origens: Array) -> Dictionary:
	# Distância mínima em passos até qualquer origem, para o colono se afastar.
	var dist := {}
	var fila: Array = []
	for bruto in origens:
		var p: Vector2i = bruto
		if dist.has(p):
			continue
		dist[p] = 0
		fila.append(p)
	var i := 0
	while i < fila.size():
		var atual: Vector2i = fila[i]
		i += 1
		for bruto in _vizinhos(visao, atual):
			var proximo: Vector2i = bruto
			if dist.has(proximo):
				continue
			dist[proximo] = int(dist[atual]) + 1
			fila.append(proximo)
	return dist
