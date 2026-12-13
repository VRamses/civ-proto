extends SceneTree
# Prova da camada de dado das melhorias de terreno: o arquivo que carrega, o que cada
# melhoria soma, em que terreno cabe, qual tecnologia abre e a regra única que o painel e a
# simulação vão consultar. Nada aqui conhece trabalhador, turno ou save: é só a tabela.
# Roda sem tela: Godot --headless --path . --script tools/teste_melhoria.gd --quit

const MELHORIAS := preload("res://scripts/sim/melhorias.gd")
const TERRITORIO := preload("res://scripts/sim/territorio.gd")
const TECNOLOGIAS := preload("res://scripts/sim/tecnologias.gd")
const JOGO := preload("res://scripts/sim/jogo.gd")
const SALVAR := preload("res://scripts/sim/salvar.gd")

const SEMENTE := 20261205
# Qual melhoria cabe no terreno, para a prova de simulação montar o cenário sem chutar:
# é a mesma tabela de melhorias.json, lida aqui por tipo de casa.
const MELHORIA_DO_TIPO := {
	"planície": "fazenda", "campo": "fazenda", "colina": "mina", "floresta": "serraria",
}

const IDS_ESPERADOS := ["fazenda", "mina", "serraria", "pasto", "estrada", "porto"]
const ONDE_ESPERADO := {
	"fazenda": ["planície", "campo"],
	"mina": ["colina"],
	"serraria": ["floresta"],
	"pasto": ["planície", "campo"],
	"estrada": ["planície", "campo", "colina", "floresta"],
	"porto": ["planície", "campo", "colina"],
}

# Total esperado de provas: o N é um contrato, não um acidente da máquina.
# Uma prova que aborta antes de contar (SCRIPT ERROR na avaliação do argumento
# do _ok, por exemplo) não soma em provas nem em falhas, então só o total
# entrega o aborto.
const TOTAL_ESPERADO := 118

var falhas := 0
var provas := 0
var melhorias: Dictionary = {}


func _initialize() -> void:
	print("== teste das melhorias ==")
	_conferir_arquivo()
	_conferir_terrenos()
	_conferir_rendimento()
	_conferir_textos()
	_conferir_pode_construir()
	_conferir_simulacao()
	_conferir_rival_constroi()
	print("")
	if provas != TOTAL_ESPERADO:
		print("FALHOU: TESTE DAS MELHORIAS: contou %d provas, esperava %d" % [provas, TOTAL_ESPERADO])
		falhas += 1
	print("provas: %d | falhas: %d" % [provas, falhas])
	if falhas > 0:
		print("TESTE DAS MELHORIAS FALHOU")
		quit(1)
	else:
		print("TESTE DAS MELHORIAS OK")
		quit(0)


func _ok(condicao: bool, texto: String) -> void:
	provas += 1
	if not condicao:
		falhas += 1
		print("FALHOU: ", texto)


func _conferir_arquivo() -> void:
	melhorias = MELHORIAS.carregar()
	_ok(melhorias.size() == IDS_ESPERADOS.size(),
		"o arquivo tem as %d melhorias da tabela, e não %d" % [IDS_ESPERADOS.size(), melhorias.size()])
	var ordem := MELHORIAS.ids(melhorias)
	_ok(ordem == IDS_ESPERADOS, "os ids saem na ordem do arquivo, veio %s" % str(ordem))
	var sem_nome: Array = []
	for melhoria_id in IDS_ESPERADOS:
		if MELHORIAS.nome(melhorias, melhoria_id).strip_edges().is_empty():
			sem_nome.append(melhoria_id)
	_ok(sem_nome.is_empty(), "toda melhoria tem nome de tela, faltou em %s" % str(sem_nome))

	# A melhoria não nasce solta: cada uma é o prêmio de uma tecnologia, e a tecnologia tem
	# que existir no arquivo de tecnologias, senão a melhoria fica inalcançável para sempre.
	var tecnologias := TECNOLOGIAS.carregar(TECNOLOGIAS.TECNOLOGIAS)
	var sem_tecnologia: Array = []
	var tecnologia_fantasma: Array = []
	for melhoria_id in IDS_ESPERADOS:
		var requer := MELHORIAS.requer(melhorias, melhoria_id)
		if requer.is_empty():
			sem_tecnologia.append(melhoria_id)
		elif not tecnologias.has(requer):
			tecnologia_fantasma.append("%s -> %s" % [melhoria_id, requer])
	_ok(sem_tecnologia.is_empty(), "toda melhoria exige uma tecnologia, faltou em %s" % str(sem_tecnologia))
	_ok(tecnologia_fantasma.is_empty(),
		"toda tecnologia exigida existe na árvore, sobrou %s" % str(tecnologia_fantasma))

	# Carregar de novo tem que dar exatamente o mesmo dicionário: nada de ordem de chave
	# mudando entre chamadas, porque o painel lista na ordem que sai daqui.
	var outra_vez := MELHORIAS.carregar()
	_ok(str(outra_vez) == str(melhorias), "carregar duas vezes devolve o mesmo dicionário")
	# Caminho que não existe devolve vazio em vez de estourar: quem chama trata vazio.
	_ok(MELHORIAS.carregar_de("res://data/sim/nao_existe.json").is_empty(),
		"arquivo inexistente devolve dicionário vazio")
	_ok(MELHORIAS.carregar_de("").is_empty(), "caminho vazio devolve dicionário vazio")


func _conferir_terrenos() -> void:
	var terrenos_da_tabela: Array = TERRITORIO.RENDIMENTO_POR_TIPO.keys()
	var fora_da_tabela: Array = []
	var terreno_proibido: Array = []
	for melhoria_id in IDS_ESPERADOS:
		var lista := MELHORIAS.onde(melhorias, melhoria_id)
		for tipo in lista:
			if not terrenos_da_tabela.has(String(tipo)):
				fora_da_tabela.append("%s -> %s" % [melhoria_id, String(tipo)])
			# Água e montanha não recebem obra: a água é do porto e a montanha não se trabalha.
			if String(tipo) == "água" or String(tipo) == "montanha":
				terreno_proibido.append("%s -> %s" % [melhoria_id, String(tipo)])
	_ok(fora_da_tabela.is_empty(),
		"todo terreno citado existe na tabela de rendimento, sobrou %s" % str(fora_da_tabela))
	_ok(terreno_proibido.is_empty(),
		"nenhuma melhoria cabe em água ou montanha, sobrou %s" % str(terreno_proibido))
	for melhoria_id in IDS_ESPERADOS:
		var lista := MELHORIAS.onde(melhorias, melhoria_id)
		var esperado: Array = ONDE_ESPERADO[melhoria_id]
		_ok(lista == esperado, "%s cabe em %s, veio %s" % [melhoria_id, str(esperado), str(lista)])

	# da_casa é a lista que o painel mostra: precisa casar com onde(), terreno por terreno.
	for tipo in terrenos_da_tabela:
		var da_casa := MELHORIAS.da_casa(melhorias, String(tipo))
		var esperado := []
		for melhoria_id in IDS_ESPERADOS:
			if (ONDE_ESPERADO[melhoria_id] as Array).has(String(tipo)):
				esperado.append(melhoria_id)
		_ok(da_casa == esperado, "as melhorias de %s são %s, veio %s" % [String(tipo), str(esperado), str(da_casa)])

	_ok(MELHORIAS.da_casa(melhorias, "montanha").is_empty(), "montanha não oferece melhoria nenhuma")
	_ok(MELHORIAS.da_casa(melhorias, "água").is_empty(), "água não oferece melhoria nenhuma")


func _conferir_rendimento() -> void:
	# A conta que o jogador vê: base do terreno mais o delta, chave por chave.
	var fazenda_em_planicie := MELHORIAS.rendimento_do_tile(melhorias, "planície", "fazenda")
	_ok(int(fazenda_em_planicie.comida) == 3 and int(fazenda_em_planicie.producao) == 1,
		"fazenda em planície leva a comida de 2 para 3 e mantém a produção em 1, veio %d/%d" % [
			int(fazenda_em_planicie.comida), int(fazenda_em_planicie.producao)])

	var mina_em_colina := MELHORIAS.rendimento_do_tile(melhorias, "colina", "mina")
	_ok(int(mina_em_colina.comida) == 0 and int(mina_em_colina.producao) == 4,
		"mina em colina leva a produção de 3 para 4, veio %d/%d" % [
			int(mina_em_colina.comida), int(mina_em_colina.producao)])

	var serraria_em_floresta := MELHORIAS.rendimento_do_tile(melhorias, "floresta", "serraria")
	_ok(int(serraria_em_floresta.producao) == 3 and int(serraria_em_floresta.cultura) == 1,
		"serraria em floresta soma produção e não mexe na cultura, veio %d/%d" % [
			int(serraria_em_floresta.producao), int(serraria_em_floresta.cultura)])

	# Casa sem melhoria devolve a base intacta, então o jogo pode chamar sempre a mesma função.
	var base_planicie := TERRITORIO.rendimento_do_tile("planície")
	var sem_melhoria := MELHORIAS.rendimento_do_tile(melhorias, "planície", "")
	_ok(str(sem_melhoria) == str(base_planicie),
		"casa sem melhoria devolve a base do terreno, veio %s" % str(sem_melhoria))
	var id_desconhecido := MELHORIAS.rendimento_do_tile(melhorias, "planície", "pirâmide")
	_ok(str(id_desconhecido) == str(base_planicie),
		"melhoria desconhecida devolve a base do terreno, veio %s" % str(id_desconhecido))

	# Chamar com melhoria não pode estragar a tabela do terreno: é leitura pura.
	var base_depois := TERRITORIO.rendimento_do_tile("planície")
	_ok(str(base_depois) == str(base_planicie), "a tabela do terreno não muda ao somar melhoria")

	# Delta positivo sempre: melhoria que não muda a conta da casa é enfeite. A estrada é a
	# exceção escrita na fatia 11: ela não soma rendimento nenhum, ela corta o custo de movimento,
	# então a prova aceita as duas maneiras de mudar a casa e recusa quem não muda nada.
	var zeradas: Array = []
	var negativas: Array = []
	for melhoria_id in IDS_ESPERADOS:
		var delta := MELHORIAS.rendimento(melhorias, melhoria_id)
		var soma := 0
		for chave in MELHORIAS.CHAVES:
			var valor := int(delta.get(chave, 0))
			soma += valor
			if valor < 0:
				negativas.append("%s %s" % [melhoria_id, chave])
		if soma <= 0 and MELHORIAS.custo_de_movimento(melhorias, melhoria_id) <= 0:
			zeradas.append(melhoria_id)
	_ok(negativas.is_empty(), "nenhuma melhoria tira rendimento, sobrou %s" % str(negativas))
	_ok(zeradas.is_empty(),
		"toda melhoria muda a casa, somando rendimento ou cortando o movimento, sobrou %s" % str(zeradas))
	_ok(MELHORIAS.custo_de_movimento(melhorias, "estrada") == 1,
		"a estrada cobra 1 de movimento na casa, veio %d" % MELHORIAS.custo_de_movimento(melhorias, "estrada"))
	_ok(MELHORIAS.custo_de_movimento(melhorias, "fazenda") == 0
			and not MELHORIAS.exige_costa(melhorias, "fazenda"),
		"só a estrada corta movimento e só o porto pede costa")

	var delta_fazenda := MELHORIAS.rendimento(melhorias, "fazenda")
	var chaves_faltando: Array = []
	for chave in MELHORIAS.CHAVES:
		if not delta_fazenda.has(chave):
			chaves_faltando.append(chave)
	_ok(chaves_faltando.is_empty(), "o delta tem as cinco chaves, faltou %s" % str(chaves_faltando))
	_ok(int(delta_fazenda.comida) == 1 and int(delta_fazenda.producao) == 0,
		"a fazenda soma 1 de comida e nada de produção, veio %d/%d" % [
			int(delta_fazenda.comida), int(delta_fazenda.producao)])


func _conferir_textos() -> void:
	var fora_do_piso: Array = []
	var fora_do_teto: Array = []
	for melhoria_id in IDS_ESPERADOS:
		var turnos := MELHORIAS.turnos(melhorias, melhoria_id)
		if turnos < MELHORIAS.TURNOS_MINIMO:
			fora_do_piso.append("%s %d" % [melhoria_id, turnos])
		if turnos > MELHORIAS.TURNOS_MAXIMO:
			fora_do_teto.append("%s %d" % [melhoria_id, turnos])
	_ok(fora_do_piso.is_empty(), "nenhuma obra sai de graça, sobrou %s" % str(fora_do_piso))
	_ok(fora_do_teto.is_empty(), "nenhuma obra passa do teto de turnos, sobrou %s" % str(fora_do_teto))

	# Id que não existe não pode virar nome inventado nem turno negativo.
	_ok(MELHORIAS.nome(melhorias, "pirâmide").is_empty(), "melhoria desconhecida não tem nome")
	_ok(MELHORIAS.turnos(melhorias, "pirâmide") == 0, "melhoria desconhecida não tem turnos")
	_ok(MELHORIAS.requer(melhorias, "pirâmide").is_empty(), "melhoria desconhecida não exige tecnologia")
	_ok(MELHORIAS.rendimento(melhorias, "pirâmide").size() == MELHORIAS.CHAVES.size(),
		"melhoria desconhecida devolve as cinco chaves zeradas")
	_ok(not MELHORIAS.tem(melhorias, "pirâmide"), "melhoria desconhecida não existe na tabela")


func _conferir_pode_construir() -> void:
	var com_agricultura := ["agricultura"]

	var ok_planicie := MELHORIAS.pode_construir(melhorias, "fazenda", "planície", com_agricultura)
	_ok(bool(ok_planicie.pode) and String(ok_planicie.motivo).is_empty(),
		"fazenda com agricultura em planície é aceita, veio %s" % str(ok_planicie))

	var sem_tecnologia := MELHORIAS.pode_construir(melhorias, "fazenda", "planície", [])
	_ok(not bool(sem_tecnologia.pode) and String(sem_tecnologia.motivo).contains("agricultura"),
		"sem a tecnologia a fazenda é recusada citando a tecnologia, veio %s" % str(sem_tecnologia))

	var terreno_errado := MELHORIAS.pode_construir(melhorias, "fazenda", "colina", com_agricultura)
	_ok(not bool(terreno_errado.pode) and String(terreno_errado.motivo).contains("Fazenda"),
		"fazenda em colina é recusada citando a melhoria, veio %s" % str(terreno_errado))

	var na_agua := MELHORIAS.pode_construir(melhorias, "mina", "água", ["mineracao"])
	_ok(not bool(na_agua.pode) and String(na_agua.motivo).contains("água"),
		"mina na água é recusada com o motivo da água, veio %s" % str(na_agua))

	var na_montanha := MELHORIAS.pode_construir(melhorias, "serraria", "montanha", ["alvenaria"])
	_ok(not bool(na_montanha.pode) and not String(na_montanha.motivo).is_empty(),
		"serraria em montanha é recusada com motivo escrito, veio %s" % str(na_montanha))

	var ja_tem := MELHORIAS.pode_construir(melhorias, "fazenda", "planície", com_agricultura, "fazenda")
	_ok(not bool(ja_tem.pode) and String(ja_tem.motivo).contains("Fazenda"),
		"casa que já tem fazenda recusa outra fazenda, veio %s" % str(ja_tem))

	var casa_ocupada := MELHORIAS.pode_construir(melhorias, "fazenda", "campo", com_agricultura, "mina")
	_ok(not bool(casa_ocupada.pode) and String(casa_ocupada.motivo).contains("Mina"),
		"casa com mina recusa fazenda citando a mina, veio %s" % str(casa_ocupada))

	var inexistente := MELHORIAS.pode_construir(melhorias, "pirâmide", "planície", com_agricultura)
	_ok(not bool(inexistente.pode) and String(inexistente.motivo) == "melhoria inexistente",
		"melhoria desconhecida é recusada como inexistente, veio %s" % str(inexistente))

	# Aceita em toda casa da tabela, com a tecnologia na mão: se uma combinação boa for
	# recusada, o jogador fica sem o botão sem entender por quê. A obra de costa (porto) é a
	# exceção: ela leva `encosta_na_agua` verdadeiro na combinação aceita e tem de ser recusada
	# na casa seca, senão o porto nasceria no meio do continente.
	var recusadas: Array = []
	var secas_aceitas: Array = []
	for melhoria_id in IDS_ESPERADOS:
		var tecnologia := MELHORIAS.requer(melhorias, melhoria_id)
		var pede_costa := MELHORIAS.exige_costa(melhorias, melhoria_id)
		for tipo in MELHORIAS.onde(melhorias, melhoria_id):
			var resposta := MELHORIAS.pode_construir(
				melhorias, melhoria_id, String(tipo), [tecnologia], "", pede_costa)
			if not bool(resposta.pode):
				recusadas.append("%s em %s: %s" % [melhoria_id, String(tipo), String(resposta.motivo)])
			if pede_costa:
				var sem_costa := MELHORIAS.pode_construir(melhorias, melhoria_id, String(tipo), [tecnologia])
				if bool(sem_costa.pode) or not String(sem_costa.motivo).contains("água"):
					secas_aceitas.append("%s em %s: %s" % [
						melhoria_id, String(tipo), String(sem_costa.motivo)])
	_ok(recusadas.is_empty(), "toda combinação da tabela é aceita com a tecnologia, sobrou %s" % str(recusadas))
	_ok(secas_aceitas.is_empty(),
		"a obra de costa é recusada em casa seca citando a água, sobrou %s" % str(secas_aceitas))


# ------------------------------------------------------------------ simulação
# Daqui para baixo a prova é de jogo, não de tabela: a ordem "melhorar", o turno de obra, o
# rendimento que passa a contar na cidade, o cancelamento por saída, o save e a migração.
# A tabela já foi provada acima, então uma falha aqui é da ligação, não do dado.


func _nova_partida():
	var j = JOGO.new()
	var ok: bool = j.iniciar(SEMENTE, 34, 24)
	if not ok:
		print("FALHOU: não consegui iniciar a simulação da semente %d" % SEMENTE)
		quit(1)
	_ok(ok, "iniciar a simulação da semente %d" % SEMENTE)
	return j


func _fundar(j) -> Dictionary:
	# Melhoria precisa de casa no território do dono, e território nasce com cidade.
	var colono := -1
	for u in j.unidades:
		if String(u.tipo) == "colono" and int(u.dono) == 0:
			colono = int(u.id)
			break
	_ok(colono >= 0, "o jogador começa com colono para fundar a cidade da prova")
	if colono < 0:
		return {}
	var fundou: Dictionary = j.executar({"tipo": "fundar", "unidade": colono})
	_ok(bool(fundou.ok), "o colono funda a cidade da prova de melhoria")
	for c in j.cidades:
		if int(c.dono) == 0:
			return c
	return {}


func _casa_util(j, cidade: Dictionary, evitar: Array) -> Vector2i:
	# Primeira casa do território onde cabe alguma melhoria: sem centro de cidade, sem melhoria
	# já erguida e fora das casas que a prova já usou. Se o território da cidade ainda não tiver
	# casa de lavoura, a prova cresce o território pelo raio, que é o caminho da expansão do
	# jogo: a casa escolhida fica sempre dentro do território do dono.
	for raio in range(TERRITORIO.RAIO_INICIAL, TERRITORIO.RAIO_MAXIMO + 1):
		var conjunto := TERRITORIO.tiles_validos(j.mapa, cidade.tile, raio)
		for bruta in conjunto:
			var casa: Vector2i = bruta
			if casa == cidade.tile or evitar.has(casa):
				continue
			if not String(j.melhoria_da_casa(casa)).is_empty():
				continue
			if MELHORIA_DO_TIPO.has(String(j.mapa.tipo(casa))):
				cidade.tiles = conjunto
				# O alcance cresce junto com a lista, como no jogo: a conta da cidade soma as casas
				# do raio, então casa de raio 2 posta sem raio 2 não renderia nada.
				cidade.raio = maxi(int(cidade.get("raio", TERRITORIO.RAIO_INICIAL)), raio)
				return casa
	return Vector2i(-1, -1)


func _conferir_simulacao() -> void:
	var j = _nova_partida()
	var cidade: Dictionary = _fundar(j)
	_ok(not cidade.is_empty(), "a cidade da prova de melhoria existe")
	if cidade.is_empty():
		return
	var casa := _casa_util(j, cidade, [])
	_ok(casa.x >= 0, "o território da cidade tem casa onde cabe melhoria")
	if casa.x < 0:
		return
	_ok(int(j.dono_do_tile(casa)) == 0, "a casa da obra está no território do jogador")

	var tipo := String(j.mapa.tipo(casa))
	var melhoria := String(MELHORIA_DO_TIPO.get(tipo, ""))
	var tecnologia := MELHORIAS.requer(melhorias, melhoria)
	_ok(not tecnologia.is_empty(), "a melhoria de %s exige tecnologia conhecida" % tipo)
	var turnos := MELHORIAS.turnos(melhorias, melhoria)

	var trabalhador: int = j._criar_unidade(0, "trabalhador", casa, 3)
	_ok(trabalhador >= 0, "o trabalhador nasce na casa da obra")

	# Recusas antes de qualquer coisa dar certo: tecnologia, classe e território.
	var sem_tecnologia: Dictionary = j.executar({"tipo": "melhorar", "unidade": trabalhador, "melhoria": melhoria})
	_ok(not bool(sem_tecnologia.ok) and String(sem_tecnologia.motivo).contains(tecnologia),
		"sem a tecnologia a obra é recusada citando a tecnologia, veio %s" % str(sem_tecnologia))

	var guerreiro: int = j._criar_unidade(0, "guerreiro", cidade.tile, 3)
	var militar: Dictionary = j.executar({"tipo": "melhorar", "unidade": guerreiro, "melhoria": melhoria})
	_ok(not bool(militar.ok) and String(militar.motivo) == "so o trabalhador ergue melhoria",
		"quem não é trabalhador não ergue melhoria, veio %s" % str(militar))

	# O centro da cidade não recebe melhoria: ali fica a cidade, não a lavoura.
	var no_centro: int = j._criar_unidade(0, "trabalhador", cidade.tile, 3)
	var centro_recusa: Dictionary = j.executar({"tipo": "melhorar", "unidade": no_centro, "melhoria": melhoria})
	_ok(not bool(centro_recusa.ok) and String(centro_recusa.motivo) == "nao se constroi no centro da cidade",
		"obra no centro da cidade é recusada com o motivo do centro, veio %s" % str(centro_recusa))
	j.unidades = j.unidades.filter(func(u): return int(u.id) != no_centro)

	# Fora do território: casa de outro dono ou terra de ninguém, procurada no mapa inteiro.
	var fora := Vector2i(-1, -1)
	for y in range(j.mapa.altura):
		for x in range(j.mapa.largura):
			var p := Vector2i(x, y)
			if int(j.dono_do_tile(p)) == 0:
				continue
			if not MELHORIA_DO_TIPO.has(String(j.mapa.tipo(p))):
				continue
			fora = p
			break
		if fora.x >= 0:
			break
	_ok(fora.x >= 0, "o mapa tem casa fora do território para a prova da recusa")
	if fora.x >= 0:
		var de_fora: int = j._criar_unidade(0, "trabalhador", fora, 3)
		var fora_recusa: Dictionary = j.executar({"tipo": "melhorar", "unidade": de_fora, "melhoria": melhoria})
		_ok(not bool(fora_recusa.ok) and String(fora_recusa.motivo) == "casa fora do territorio",
			"obra fora do território é recusada com o motivo do território, veio %s" % str(fora_recusa))
		j.unidades = j.unidades.filter(func(u): return int(u.id) != de_fora)

	# Com a tecnologia na mão, a obra passa: custa o movimento do turno e fica na unidade.
	j.pesquisa[0]["concluidas"].append(tecnologia)
	var aceitou: Dictionary = j.executar({"tipo": "melhorar", "unidade": trabalhador, "melhoria": melhoria})
	_ok(bool(aceitou.ok), "com a tecnologia a obra é aceita, veio %s" % str(aceitou))
	_ok(aceitou.eventos.has("obra"), "a ordem aceita avisa o evento de obra, veio %s" % str(aceitou.eventos))
	var em_obra: Dictionary = j.unidade_por_id(trabalhador)
	_ok(String(em_obra.obra_id) == melhoria, "a unidade guarda o id da obra, veio %s" % String(em_obra.obra_id))
	_ok(int(em_obra.obra_turnos) == turnos, "a obra guarda os %d turnos da tabela, veio %d" % [turnos, int(em_obra.obra_turnos)])
	_ok(em_obra.obra_casa == casa, "a obra guarda a casa onde começou")
	_ok(int(em_obra.movimentos) == 0, "começar obra gasta o movimento do turno")
	_ok(j.melhorias_erguidas() == 0, "obra em curso não conta como melhoria erguida")
	var repetida: Dictionary = j.executar({"tipo": "melhorar", "unidade": trabalhador, "melhoria": melhoria})
	_ok(not bool(repetida.ok) and String(repetida.motivo) == "o trabalhador ja esta em obra",
		"segunda ordem de obra é recusada enquanto a primeira existe, veio %s" % str(repetida))

	# Turno a turno: enquanto falta turno a casa não muda, e no último a melhoria entra.
	for i in range(turnos - 1):
		j.avancar_turno()
	_ok(String(j.melhoria_da_casa(casa)).is_empty(), "a casa continua vazia enquanto a obra não termina")
	_ok(String(j.unidade_por_id(trabalhador).obra_id) == melhoria, "a obra continua na unidade a um turno do fim")
	var virada: Dictionary = j.avancar_turno()
	_ok(String(j.melhoria_da_casa(casa)) == melhoria, "o último turno ergue a melhoria na casa")
	_ok(String(j.unidade_por_id(trabalhador).obra_id) == "", "terminada a obra a unidade fica livre")
	_ok(int(j.unidade_por_id(trabalhador).obra_turnos) == 0, "terminada a obra não sobra turno na unidade")
	_ok(virada.eventos.has("obra"), "o turno que termina a obra avisa o evento, veio %s" % str(virada.eventos))
	_ok(j.melhorias_erguidas() == 1, "a melhoria erguida entra na conta do dono, veio %d" % j.melhorias_erguidas())

	# O painel da casa e a conta da cidade leem a mesma melhoria: a casa rende a base do
	# terreno mais o delta da tabela, e a cidade enxerga a diferença na mesma virada.
	var painel: Dictionary = j.dados_da_casa(casa, 0)
	_ok(String(painel.melhoria) == melhoria, "o painel da casa mostra a melhoria erguida, veio %s" % String(painel.melhoria))
	var base := TERRITORIO.rendimento_do_tile(String(painel.terreno))
	_ok(int(painel.rendimento.comida) == int(base.comida) + int(MELHORIAS.rendimento(melhorias, melhoria).comida),
		"o painel soma o delta da melhoria na comida da casa")
	var com_melhoria: Dictionary = j.rendimento_da_cidade(int(cidade.id))
	var guardada := String(j.melhorias_das_casas[casa])
	j.melhorias_das_casas.erase(casa)
	var sem_melhoria: Dictionary = j.rendimento_da_cidade(int(cidade.id))
	j.melhorias_das_casas[casa] = guardada
	_ok(int(com_melhoria.comida) > int(sem_melhoria.comida),
		"a melhoria erguida soma comida na conta da cidade, veio %d e sem ela %d" % [
			int(com_melhoria.comida), int(sem_melhoria.comida)])
	_ok(str(j.rendimento_da_cidade(int(cidade.id))) == str(com_melhoria),
		"a conta da cidade volta ao mesmo quando a casa volta a ter melhoria")
	_ok(j.melhorias_em_texto().has("%d,%d:%s" % [casa.x, casa.y, melhoria]),
		"a lista de melhorias erguidas sai no formato casa:id, veio %s" % str(j.melhorias_em_texto()))

	# Sair da casa cancela a obra: melhoria se ergue parada, e o turno já gasto não volta.
	var outra := _casa_util(j, cidade, [casa])
	_ok(outra.x >= 0, "o território tem outra casa livre para a prova do cancelamento")
	if outra.x >= 0:
		var melhoria_outra := String(MELHORIA_DO_TIPO.get(String(j.mapa.tipo(outra)), ""))
		var tecnologia_outra := MELHORIAS.requer(melhorias, melhoria_outra)
		if not j.tecnologias_concluidas(0).has(tecnologia_outra):
			j.pesquisa[0]["concluidas"].append(tecnologia_outra)
		var segundo: int = j._criar_unidade(0, "trabalhador", outra, 3)
		var comecou: Dictionary = j.executar({"tipo": "melhorar", "unidade": segundo, "melhoria": melhoria_outra})
		_ok(bool(comecou.ok), "a segunda obra começa na outra casa, veio %s" % str(comecou))
		# Começar obra gasta o movimento do turno: sem virar o turno o trabalhador não teria como
		# sair da casa, e a prova do cancelamento mediria a falta de movimento, não a saída.
		j.avancar_turno()
		# O destino pode estar fora do território: a ordem é sair da casa, e qualquer passo
		# possível serve. A varredura vai de raio em raio até achar casa livre e passável.
		var destino := Vector2i(-1, -1)
		for raio in range(1, TERRITORIO.RAIO_MAXIMO + 1):
			for bruta in TERRITORIO.tiles_validos(j.mapa, outra, raio):
				var candidata: Vector2i = bruta
				if candidata == outra:
					continue
				if bool(j.previsao_de_movimento(segundo, candidata).ok):
					destino = candidata
					break
			if destino.x >= 0:
				break
		_ok(destino.x >= 0, "existe destino para provar que a saída cancela a obra")
		if destino.x >= 0:
			var saiu: Dictionary = j.executar({"tipo": "mover", "unidade": segundo, "destino": destino})
			_ok(bool(saiu.ok), "a ordem de sair da casa é aceita, veio %s" % str(saiu))
			_ok(String(j.unidade_por_id(segundo).obra_id) == "", "sair da casa cancela a obra antes do fim")
			_ok(String(j.melhoria_da_casa(outra)).is_empty(), "a casa da obra cancelada continua sem melhoria")

	# Obra em curso no save: a unidade e a casa voltam do retrato, então a obra não recomeça
	# do zero nem entra no mundo sem ter terminado.
	var terceira := _casa_util(j, cidade, [casa, outra])
	var terceiro := -1
	if terceira.x >= 0:
		var melhoria_terceira := String(MELHORIA_DO_TIPO.get(String(j.mapa.tipo(terceira)), ""))
		var tecnologia_terceira := MELHORIAS.requer(melhorias, melhoria_terceira)
		if not j.tecnologias_concluidas(0).has(tecnologia_terceira):
			j.pesquisa[0]["concluidas"].append(tecnologia_terceira)
		terceiro = j._criar_unidade(0, "trabalhador", terceira, 3)
		var partiu: Dictionary = j.executar({"tipo": "melhorar", "unidade": terceiro, "melhoria": melhoria_terceira})
		_ok(bool(partiu.ok), "a obra em curso do save começa, veio %s" % str(partiu))
	var volta = JOGO.new()
	_ok(bool(volta.carregar_retrato(j.retrato_para_arquivo())),
		"a partida com melhoria erguida volta do retrato")
	_ok(String(volta.melhoria_da_casa(casa)) == melhoria, "a melhoria erguida volta na casa certa")
	_ok(volta.melhorias_em_texto() == j.melhorias_em_texto(), "a lista de melhorias volta igual do retrato")
	_ok(volta.assinatura() == j.assinatura(), "a partida com melhoria volta com a mesma assinatura")
	if terceiro >= 0:
		var obra_volta: Dictionary = volta.unidade_por_id(terceiro)
		_ok(String(obra_volta.get("obra_id", "")) == String(j.unidade_por_id(terceiro).obra_id)
			and int(obra_volta.get("obra_turnos", -1)) == int(j.unidade_por_id(terceiro).obra_turnos),
			"a obra em curso volta com o mesmo id e os mesmos turnos")
		_ok(obra_volta.get("obra_casa", Vector2i(-1, -1)) == terceira, "a casa da obra em curso volta igual")

	# Migração: arquivo v4 não tem melhoria nem obra, e ganha as chaves vazias sem inventar
	# nada. O estado recebido não é alterado, porque quem migra não é dono do dicionário.
	var antigo := {"unidades": [{"tile": {"x": 3, "y": 4}, "rota": []}], "cidades": []}
	var migrado: Dictionary = SALVAR.migrar(antigo, 4)
	_ok(migrado.has("melhorias") and (migrado["melhorias"] as Array).is_empty(),
		"arquivo v4 migrado ganha lista de melhorias vazia")
	var unidade_migrada: Dictionary = (migrado["unidades"] as Array)[0]
	_ok(String(unidade_migrada.get("obra_id", "?")) == "" and int(unidade_migrada.get("obra_turnos", -1)) == 0,
		"arquivo v4 migrado ganha unidade sem obra")
	_ok(migrado["unidades"][0].has("obra_casa"), "arquivo v4 migrado ganha a casa da obra marcada")
	_ok(not (antigo["unidades"] as Array)[0].has("obra_id"), "migrar não altera o estado recebido")
	_ok(SALVAR.versao() >= 5, "a versão do save não voltou atrás depois da melhoria, veio %d" % SALVAR.versao())
	_ok(SALVAR._melhoria_em_texto("3,4:fazenda"), "a conferência aceita a forma casa:id")
	_ok(not SALVAR._melhoria_em_texto("3,4"), "a conferência recusa melhoria sem id")
	_ok(not SALVAR._melhoria_em_texto("a,b:fazenda"), "a conferência recusa casa sem número")


func _fundar_rival(j) -> Dictionary:
	# Cidade do rival pelo mesmo comando do dono 0, com o jogador dito: é assim que a prova de
	# partida já joga pelos outros donos, e o motor lê o dono do próprio comando.
	var colono := -1
	for u in j.unidades:
		if String(u.tipo) == "colono" and int(u.dono) == 1:
			colono = int(u.id)
			break
	_ok(colono >= 0, "o rival começa com colono para fundar a cidade da obra automática")
	if colono < 0:
		return {}
	var fundou: Dictionary = j.executar({"tipo": "fundar", "unidade": colono, "jogador": 1})
	_ok(bool(fundou.ok), "o colono do rival funda a cidade da obra automática, veio %s" % str(fundou))
	for c in j.cidades:
		if int(c.dono) == 1:
			return c
	return {}


func _conferir_rival_constroi() -> void:
	# A ponta que faltava: o rival ergue melhoria sozinho. Nenhuma ordem de IA é escrita aqui; a
	# prova é só virada de turno, e o que entra na casa é o que o planejador do rival pediu.
	var j = _nova_partida()
	var cidade: Dictionary = _fundar_rival(j)
	_ok(not cidade.is_empty(), "a cidade do rival existe na prova da obra automática")
	if cidade.is_empty():
		return
	var casa := _casa_util(j, cidade, [])
	_ok(casa.x >= 0, "o território do rival tem casa onde cabe melhoria")
	if casa.x < 0:
		return
	_ok(int(j.dono_do_tile(casa)) == 1, "a casa da obra automática está no território do rival")
	var tipo := String(j.mapa.tipo(casa))
	var melhoria := String(MELHORIA_DO_TIPO.get(tipo, ""))
	var tecnologia := MELHORIAS.requer(melhorias, melhoria)
	_ok(not tecnologia.is_empty(), "a melhoria de %s exige tecnologia na tabela" % tipo)
	# A tecnologia entra pelo mesmo campo que a pesquisa do rival usa. A prova é da obra, não da
	# escolha de pesquisa, então não se espera o rival pesquisar a árvore inteira.
	if not j.tecnologias_concluidas(1).has(tecnologia):
		j.pesquisa[1]["concluidas"].append(tecnologia)
	var trabalhador: int = j._criar_unidade(1, "trabalhador", casa, 3)
	_ok(trabalhador >= 0, "o trabalhador do rival nasce na casa da obra")
	var comida_antes := int(j.rendimento_da_cidade(int(cidade.id)).comida)
	j.avancar_turno()
	_ok(String(j.unidade_por_id(trabalhador).obra_id) == melhoria,
		"a virada de turno põe o trabalhador do rival em obra, veio '%s'" % String(j.unidade_por_id(trabalhador).obra_id))
	var turnos := MELHORIAS.turnos(melhorias, melhoria)
	for i in range(turnos + 1):
		if not String(j.melhoria_da_casa(casa)).is_empty():
			break
		j.avancar_turno()
	_ok(String(j.melhoria_da_casa(casa)) == melhoria,
		"a virada de turno termina a obra do rival, e a casa ficou '%s'" % String(j.melhoria_da_casa(casa)))
	# A conta da cidade é a outra ponta da prova: melhoria erguida tem que aparecer no rendimento,
	# senão o rival trabalha e não colhe.
	var comida_depois := int(j.rendimento_da_cidade(int(cidade.id)).comida)
	_ok(comida_depois > comida_antes,
		"a cidade do rival rende mais comida com a melhoria erguida, veio %d e antes %d" % [
			comida_depois, comida_antes])
