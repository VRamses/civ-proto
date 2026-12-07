extends SceneTree
# Prova automatizada dos helpers puros da árvore de tecnologia.
# Roda sem tela: Godot --headless --path . --script tools/teste_tecnologias.gd

const TEC := preload("res://scripts/sim/tecnologias.gd")
const JOGO := preload("res://scripts/sim/jogo.gd")
const CAMINHO_TECNOLOGIAS := "res://data/sim/tecnologias.json"
const CAMINHO_EDIFICIOS := "res://data/sim/edificios.json"
const CAMINHO_UNIDADES := "res://data/sim/unidades.json"
const CAMINHO_AUSENTE := "res://data/sim/tecnologias_ausente.json"
const CAMINHO_DIRETORIO := "res://data/sim"

# Total esperado de provas: o N é um contrato, não um acidente da máquina.
# Uma prova que aborta antes de contar (SCRIPT ERROR na avaliação do argumento
# do _ok, por exemplo) não soma em provas nem em falhas, então só o total
# entrega o aborto.
const TOTAL_ESPERADO := 96

var provas := 0
var falhas := 0

var tecno: Dictionary = {}
var lista_bruta: Array = []
var ids_edificios: Array = []
var ids_unidades: Array = []


func _initialize() -> void:
	print("== teste das tecnologias ==")
	tecno = TEC.carregar(CAMINHO_TECNOLOGIAS)
	lista_bruta = _lista(CAMINHO_TECNOLOGIAS)
	ids_edificios = _ids(CAMINHO_EDIFICIOS)
	ids_unidades = _ids(CAMINHO_UNIDADES)
	_conferir_carga()
	_conferir_eras()
	_conferir_requisitos()
	_conferir_arvore()
	_conferir_disponibilidade()
	_conferir_caminho()
	_conferir_custo()
	_conferir_destrava()
	_conferir_escolha_do_jogador()
	print("")
	if provas != TOTAL_ESPERADO:
		print("FALHOU: TESTE DAS TECNOLOGIAS: contou %d provas, esperava %d" % [provas, TOTAL_ESPERADO])
		falhas += 1
	print("provas: %d | falhas: %d" % [provas, falhas])
	if falhas > 0:
		print("TESTE DAS TECNOLOGIAS FALHOU")
		quit(1)
	else:
		print("TESTE DAS TECNOLOGIAS OK")
		quit(0)


func _ok(condicao: bool, frase: String, motivo := "") -> void:
	provas += 1
	if condicao:
		print("ok: " + frase)
		return
	falhas += 1
	var texto: String = String(motivo)
	if texto.is_empty():
		texto = "condicao falsa"
	print("FALHOU: %s: %s" % [frase, texto])


func _mesmo(obtido: Variant, esperado: Variant, frase: String) -> void:
	var igual: bool = str(obtido) == str(esperado)
	_ok(igual, frase, "obtido %s, esperado %s" % [str(obtido), str(esperado)])


# ------------------------------------------------------------------ carga

func _conferir_carga() -> void:
	_ok(not tecno.is_empty(), "carregar devolve um dicionario com nos", "veio vazio")
	_ok(tecno.size() == 48, "a arvore tem 48 nos", "tem %d" % tecno.size())
	_ok(lista_bruta.size() == 48, "o json traz 48 objetos", "traz %d" % lista_bruta.size())
	_ok(tecno.size() == lista_bruta.size(), "todo objeto do json virou no", "%d nos para %d objetos" % [tecno.size(), lista_bruta.size()])

	var chave_ruim := ""
	var nome_vazio := ""
	var era_vazia := ""
	var custo_ruim := ""
	var campos_ruins := ""
	for chave_variante in tecno.keys():
		var chave: String = String(chave_variante)
		var no: Dictionary = tecno[chave]
		if String(no.get("id", "")) != chave:
			chave_ruim = chave
		if String(no.get("nome", "")).strip_edges().is_empty():
			nome_vazio = chave
		if String(no.get("era", "")).strip_edges().is_empty():
			era_vazia = chave
		if int(no.get("custo", 0)) <= 0:
			custo_ruim = chave
		if not (no.get("requer", []) is Array) or not (no.get("desbloqueia", []) is Array):
			campos_ruins = chave
	_ok(chave_ruim == "", "a chave de cada no e o proprio id", chave_ruim)
	_ok(nome_vazio == "", "todo no tem nome", nome_vazio)
	_ok(era_vazia == "", "todo no tem era", era_vazia)
	_ok(custo_ruim == "", "todo custo carregado e positivo", custo_ruim)
	_ok(campos_ruins == "", "requer e desbloqueia carregam como arrays", campos_ruins)

	var custo_nao_inteiro := ""
	var custo_bruto_ruim := ""
	for item_variante in lista_bruta:
		var item: Dictionary = item_variante
		if not _e_inteiro(item.get("custo", 0)):
			custo_nao_inteiro = String(item.get("id", ""))
		if float(item.get("custo", 0.0)) <= 0.0:
			custo_bruto_ruim = String(item.get("id", ""))
	_ok(custo_nao_inteiro == "", "todo custo no json e inteiro", custo_nao_inteiro)
	_ok(custo_bruto_ruim == "", "todo custo no json e positivo", custo_bruto_ruim)

	var ausente: Dictionary = TEC.carregar(CAMINHO_AUSENTE)
	_ok(ausente.is_empty(), "carregar caminho inexistente devolve vazio", str(ausente))
	var vazio: Dictionary = TEC.carregar("")
	_ok(vazio.is_empty(), "carregar caminho vazio devolve vazio", str(vazio))
	var diretorio: Dictionary = TEC.carregar(CAMINHO_DIRETORIO)
	_ok(diretorio.is_empty(), "carregar caminho de diretorio devolve vazio", str(diretorio))


# ------------------------------------------------------------------ eras

func _conferir_eras() -> void:
	var eras: Array = TEC.eras(tecno)
	var esperadas: Array = _eras_por_primeira_aparicao(lista_bruta)
	_ok(eras.size() == 8, "a arvore tem 8 eras", "tem %d: %s" % [eras.size(), str(eras)])
	_mesmo(eras, esperadas, "eras na ordem da primeira aparicao no json")
	_ok(TEC.eras({}).is_empty(), "eras de dicionario vazio e vazio", str(TEC.eras({})))

	var repetida := ""
	var vistas: Dictionary = {}
	for era_variante in eras:
		var era: String = String(era_variante)
		if vistas.has(era):
			repetida = era
		vistas[era] = true
	_ok(repetida == "", "eras nao se repetem", repetida)

	var era_sem_no := ""
	for era_variante in eras:
		var era: String = String(era_variante)
		var achou := false
		for chave_variante in tecno.keys():
			var no: Dictionary = tecno[chave_variante]
			if String(no.get("era", "")) == era:
				achou = true
				break
		if not achou:
			era_sem_no = era
	_ok(era_sem_no == "", "toda era tem pelo menos um no", era_sem_no)


# ------------------------------------------------------------------ requisitos

func _conferir_requisitos() -> void:
	var requer_orfao := ""
	for chave_variante in tecno.keys():
		var chave: String = String(chave_variante)
		var no: Dictionary = tecno[chave]
		for req_variante in no.get("requer", []):
			var req: String = String(req_variante)
			if not tecno.has(req):
				requer_orfao = "%s exige %s" % [chave, req]
	_ok(requer_orfao == "", "nenhum requer aponta para id inexistente", requer_orfao)

	var ciclo := ""
	var fim_errado := ""
	var ordem_errada := ""
	for chave_variante in tecno.keys():
		var chave: String = String(chave_variante)
		var caminho: Array = TEC.caminho_ate(tecno, chave)
		var posicoes: Dictionary = {}
		for posicao in caminho.size():
			var id: String = String(caminho[posicao])
			if posicoes.has(id):
				ciclo = "%s repete %s" % [chave, id]
			posicoes[id] = posicao
		if caminho.is_empty() or String(caminho[caminho.size() - 1]) != chave:
			fim_errado = chave
		var no: Dictionary = tecno[chave]
		for req_variante in no.get("requer", []):
			var req: String = String(req_variante)
			var pos_req: int = int(posicoes.get(req, -1))
			var pos_tec: int = int(posicoes.get(chave, -1))
			if pos_req < 0 or pos_req >= pos_tec:
				ordem_errada = "%s depois de %s" % [req, chave]
	_ok(ciclo == "", "nenhum no repete id no caminho ate ele", ciclo)
	_ok(fim_errado == "", "o caminho ate um no termina nele mesmo", fim_errado)
	_ok(ordem_errada == "", "pre-requisito aparece antes de quem o exige", ordem_errada)

	var fecho_errado := ""
	for chave_variante in tecno.keys():
		var chave: String = String(chave_variante)
		var esperado: Array = _ordenado(_fecho(tecno, chave))
		var obtido: Array = _ordenado(TEC.caminho_ate(tecno, chave))
		if str(esperado) != str(obtido):
			fecho_errado = chave
	_ok(fecho_errado == "", "caminho cobre toda a cadeia de pre-requisitos", fecho_errado)

	_mesmo(TEC.requisitos_faltando(tecno, "agricultura", []), [], "tecnologia raiz nao deve pre-requisito")
	_mesmo(TEC.requisitos_faltando(tecno, "escrita", []), ["ceramica"], "escrita deve ceramica no inicio")
	_mesmo(TEC.requisitos_faltando(tecno, "escrita", ["ceramica"]), [], "escrita nada deve depois de ceramica")
	_mesmo(TEC.requisitos_faltando(tecno, "navegacao", ["comercio"]), ["alvenaria"], "navegacao deve so alvenaria")
	_mesmo(TEC.requisitos_faltando(tecno, "nao_existe", []), [], "id inexistente nao tem requisito faltando")


# ------------------------------------------------------------------ arvore

func _conferir_arvore() -> void:
	var arvore: Dictionary = TEC.arvore(tecno)
	var eras: Array = TEC.eras(tecno)
	_ok(arvore.size() == 8, "arvore tem uma chave por era", "tem %d" % arvore.size())
	_mesmo(arvore.keys(), eras, "chaves da arvore na ordem cronologica")
	_mesmo(TEC.arvore({}), {}, "arvore de dicionario vazio e vazia")

	var contagem: Dictionary = {}
	var desordem := ""
	for era_variante in arvore.keys():
		var era: String = String(era_variante)
		var ids: Array = arvore[era_variante]
		var anterior: int = -1
		for id_variante in ids:
			var id: String = String(id_variante)
			contagem[id] = int(contagem.get(id, 0)) + 1
			var no: Dictionary = tecno[id]
			var custo: int = int(no.get("custo", 0))
			if custo < anterior:
				desordem = "%s em %s" % [id, era]
			anterior = custo
	_ok(contagem.size() == tecno.size(), "arvore cobre todos os ids", "%d de %d" % [contagem.size(), tecno.size()])
	var fora := ""
	for id_variante in contagem.keys():
		var id: String = String(id_variante)
		if int(contagem[id]) != 1:
			fora = id
	_ok(fora == "", "arvore cobre cada id exatamente uma vez", fora)
	_ok(desordem == "", "dentro da era os ids vem por custo crescente", desordem)

	var minimos: Array = []
	for era_variante in eras:
		var ids: Array = arvore[String(era_variante)]
		var minimo: int = 0
		var primeiro := true
		for id_variante in ids:
			var no: Dictionary = tecno[String(id_variante)]
			var custo: int = int(no.get("custo", 0))
			if primeiro or custo < minimo:
				minimo = custo
				primeiro = false
		minimos.append(minimo)
	var minimo_ok := true
	for indice in minimos.size():
		if indice > 0 and int(minimos[indice]) <= int(minimos[indice - 1]):
			minimo_ok = false
	_ok(minimo_ok, "custo minimo de cada era maior que o da anterior", str(minimos))


# ------------------------------------------------------------------ disponibilidade

func _conferir_disponibilidade() -> void:
	_ok(not TEC.disponivel(tecno, "escrita", []), "disponivel falsa com pre-requisito faltando", "escrita sem ceramica")
	_ok(TEC.disponivel(tecno, "escrita", ["ceramica"]), "disponivel verdadeira com todas concluidas", "escrita com ceramica")
	_ok(TEC.disponivel(tecno, "agricultura", []), "disponivel verdadeira para tecnologia raiz", "agricultura")
	_ok(not TEC.disponivel(tecno, "escrita", ["ceramica", "escrita"]), "disponivel falsa para tecnologia ja concluida", "escrita")
	_ok(not TEC.disponivel(tecno, "nao_existe", []), "disponivel falsa para id inexistente", "nao_existe")

	var todas: Array = tecno.keys()
	var restou := ""
	for chave_variante in todas:
		var chave: String = String(chave_variante)
		if TEC.disponivel(tecno, chave, todas):
			restou = chave
	_ok(restou == "", "com todas concluidas nenhuma fica disponivel", restou)

	var sem_propria := ""
	for chave_variante in todas:
		var chave: String = String(chave_variante)
		var outras: Array = []
		for outra_variante in todas:
			var outra: String = String(outra_variante)
			if outra != chave:
				outras.append(outra)
		if not TEC.disponivel(tecno, chave, outras):
			sem_propria = chave
	_ok(sem_propria == "", "com todo o resto concluido a tecnologia fica disponivel", sem_propria)

	var antecipada := ""
	for chave_variante in todas:
		var chave: String = String(chave_variante)
		var no: Dictionary = tecno[chave]
		var requer: Array = no.get("requer", [])
		if requer.is_empty():
			continue
		if TEC.disponivel(tecno, chave, []):
			antecipada = chave
	_ok(antecipada == "", "nenhuma tecnologia com pre-requisito nasce disponivel", antecipada)


# ------------------------------------------------------------------ caminho

func _conferir_caminho() -> void:
	_mesmo(TEC.caminho_ate(tecno, "agricultura"), ["agricultura"], "caminho de agricultura e so ela mesma")
	_mesmo(TEC.caminho_ate(tecno, "escrita"), ["agricultura", "ceramica", "escrita"], "caminho de escrita na ordem")
	_ok(TEC.caminho_ate(tecno, "nao_existe").is_empty(), "caminho de id inexistente e vazio", str(TEC.caminho_ate(tecno, "nao_existe")))

	var repetido := ""
	var sem_proprio := ""
	for chave_variante in tecno.keys():
		var chave: String = String(chave_variante)
		var caminho: Array = TEC.caminho_ate(tecno, chave)
		var vistos: Dictionary = {}
		for id_variante in caminho:
			var id: String = String(id_variante)
			if vistos.has(id):
				repetido = "%s em %s" % [id, chave]
			vistos[id] = true
		if not caminho.has(chave):
			sem_proprio = chave
	_ok(repetido == "", "nenhum caminho repete id", repetido)
	_ok(sem_proprio == "", "todo caminho contem o proprio no", sem_proprio)


# ------------------------------------------------------------------ custo

func _conferir_custo() -> void:
	var total_agricultura: int = TEC.custo_total_ate(tecno, "agricultura")
	_ok(total_agricultura == 22, "custo total de agricultura e o custo dela", str(total_agricultura))
	_ok(TEC.custo_total_ate(tecno, "nao_existe") == 0, "custo total de id inexistente e zero", str(TEC.custo_total_ate(tecno, "nao_existe")))

	var soma_errada := ""
	for chave_variante in tecno.keys():
		var chave: String = String(chave_variante)
		var soma: int = 0
		for id_variante in TEC.caminho_ate(tecno, chave):
			var no: Dictionary = tecno[String(id_variante)]
			soma += int(no.get("custo", 0))
		if soma != TEC.custo_total_ate(tecno, chave):
			soma_errada = chave
	_ok(soma_errada == "", "custo total e a soma do caminho sem repetir id", soma_errada)

	var caminho_engenharia: Array = TEC.caminho_ate(tecno, "engenharia")
	var ocorrencias := 0
	for id_variante in caminho_engenharia:
		if String(id_variante) == "alvenaria":
			ocorrencias += 1
	_ok(ocorrencias == 1, "pre-requisito compartilhado aparece uma vez no caminho", "%d vez(es)" % ocorrencias)

	var bruto: int = _soma_bruta(tecno, "engenharia")
	var unico: int = TEC.custo_total_ate(tecno, "engenharia")
	_ok(bruto > unico, "custo total nao soma pre-requisito compartilhado duas vezes", "bruto %d, unico %d" % [bruto, unico])


# ------------------------------------------------------------------ destrava

func _conferir_destrava() -> void:
	# O dono decidiu no turno 54 que Granja e Muralha voltam a ser promessa de verdade: cada uma
	# passou a exigir a tecnologia que já a listava. A prova do que sobra de largada sem carta
	# fica em teste_construcao.
	_mesmo(TEC.destrava(tecno, "agricultura"), ["granja"], "agricultura libera a granja")
	_mesmo(TEC.destrava(tecno, "alvenaria"), ["muralha"], "alvenaria libera a muralha")
	_mesmo(TEC.destrava(tecno, "matematica"), ["nave"], "matematica libera a nave")
	# A prova citava cartografia como tecnologia que nao libera nada. Ela passou a liberar a
	# caravela quando as unidades ganharam tecnologia, e fixar outro id teria o mesmo destino na
	# proxima revisao do arquivo: a prova pergunta ao proprio dado quais listas estao vazias.
	var vazias := 0
	var vazou := ""
	for chave_variante in tecno.keys():
		var chave := String(chave_variante)
		var bruto: Array = tecno[chave].get("desbloqueia", [])
		if bruto.is_empty():
			vazias += 1
			if not TEC.destrava(tecno, chave).is_empty():
				vazou = chave
	_ok(vazias > 0, "o arquivo tem tecnologia sem nada para liberar", "%d" % vazias)
	_ok(vazou == "", "toda tecnologia sem desbloqueia devolve lista vazia", vazou)
	_ok(TEC.destrava(tecno, "nao_existe").is_empty(), "destrava de id inexistente e vazio", str(TEC.destrava(tecno, "nao_existe")))

	var alvo_ruim := ""
	var repetido := ""
	var total := 0
	for chave_variante in tecno.keys():
		var chave: String = String(chave_variante)
		var alvos: Array = TEC.destrava(tecno, chave)
		total += alvos.size()
		var vistos: Dictionary = {}
		for alvo_variante in alvos:
			var alvo: String = String(alvo_variante)
			if vistos.has(alvo):
				repetido = "%s em %s" % [alvo, chave]
			vistos[alvo] = true
			if not ids_edificios.has(alvo) and not ids_unidades.has(alvo):
				alvo_ruim = alvo
	_ok(alvo_ruim == "", "todo id em desbloqueia existe em edificios ou unidades", alvo_ruim)
	_ok(repetido == "", "destrava nao repete o mesmo alvo", repetido)
	_ok(total > 0, "a arvore libera algum edificio ou unidade", str(total))


# ------------------------------------------------------------------ apoio

func _lista(caminho: String) -> Array:
	var saida: Array = []
	var bruto: String = FileAccess.get_file_as_string(caminho)
	if bruto.is_empty():
		return saida
	var dados: Variant = JSON.parse_string(bruto)
	if not (dados is Array):
		return saida
	for item_variante in dados:
		if item_variante is Dictionary:
			saida.append(item_variante)
	return saida


func _ids(caminho: String) -> Array:
	var saida: Array = []
	for item_variante in _lista(caminho):
		var item: Dictionary = item_variante
		saida.append(String(item.get("id", "")))
	return saida


func _eras_por_primeira_aparicao(lista: Array) -> Array:
	var saida: Array = []
	for item_variante in lista:
		var item: Dictionary = item_variante
		var era: String = String(item.get("era", ""))
		if era.is_empty() or saida.has(era):
			continue
		saida.append(era)
	return saida


func _fecho(tecno_arvore: Dictionary, tec_id: String) -> Array:
	var saida: Array = []
	var pilha: Array = [tec_id]
	while not pilha.is_empty():
		var atual: String = String(pilha.pop_back())
		if saida.has(atual) or not tecno_arvore.has(atual):
			continue
		saida.append(atual)
		var no: Dictionary = tecno_arvore[atual]
		for req_variante in no.get("requer", []):
			var req: String = String(req_variante)
			if not saida.has(req):
				pilha.append(req)
	return saida


func _ordenado(lista: Array) -> Array:
	var copia: Array = lista.duplicate()
	copia.sort()
	return copia


func _soma_bruta(tecno_arvore: Dictionary, tec_id: String) -> int:
	if not tecno_arvore.has(tec_id):
		return 0
	var no: Dictionary = tecno_arvore[tec_id]
	var total: int = int(no.get("custo", 0))
	for req_variante in no.get("requer", []):
		total += _soma_bruta(tecno_arvore, String(req_variante))
	return total


func _e_inteiro(valor: Variant) -> bool:
	var tipo: int = typeof(valor)
	if tipo == TYPE_INT:
		return true
	if tipo == TYPE_FLOAT:
		var numero: float = float(valor)
		return numero == floor(numero)
	return false


# ---------------------------------------------------- 8: escolha do jogador

# A fase 17 tirou o sorteio automatico: quem escolhe a tecnologia e o dono, pela ordem
# "pesquisar". Esta secao prova a lista de disponiveis, as tres recusas com motivo proprio, a
# troca que preserva o acumulado, a conclusao que devolve a escolha e o save que guarda tudo.
func _conferir_escolha_do_jogador() -> void:
	var e = JOGO.new()
	_ok(bool(e.iniciar(23, 34, 24)), "a partida inicia para a prova de escolha")
	_ok(String(e.pesquisa_atual(0)) == "", "a partida nasce sem tecnologia escolhida")
	_ok(int(e.pesquisa[0].acumulado) == 0, "sem escolha o acumulado comeca em zero")
	var disp: Array = e.tecnologias_disponiveis(0)
	_ok(not disp.is_empty(), "ha tecnologias disponiveis na largada, veio %d" % disp.size())

	# A lista e a ordem do arquivo, sem as concluidas e so com pre-requisitos cumpridos.
	var concluidas: Array = e.tecnologias_concluidas(0)
	var esperado: Array = []
	for chave in e.tecnologias.keys():
		var id_tec := String(chave)
		if concluidas.has(id_tec):
			continue
		var falta := false
		for req_variante in e.tecnologias[id_tec].get("requer", []):
			if not concluidas.has(String(req_variante)):
				falta = true
		if not falta:
			esperado.append(id_tec)
	_ok(str(disp) == str(esperado),
		"tecnologias_disponiveis segue a ordem do arquivo e os pre-requisitos, veio %s" % str(disp))
	_ok(disp.has("agricultura"), "agricultura esta na lista da largada")
	_ok(not disp.has("escrita"), "escrita nao esta na lista da largada")

	# Turno sem escolha nao acumula nada.
	e.executar({"tipo": "turno"})
	_ok(int(e.pesquisa[0].acumulado) == 0, "turno sem escolha nao acumula ciencia")

	# As tres recusas, cada uma com o motivo dela.
	var r_inexistente: Dictionary = e.executar({"tipo": "pesquisar", "jogador": 0, "tecnologia": "tecnologia_fantasma"})
	_ok(not bool(r_inexistente.ok) and String(r_inexistente.motivo) == "tecnologia inexistente",
		"tecnologia desconhecida e recusada como inexistente, veio %s" % String(r_inexistente.motivo))
	var bloqueada := ""
	for chave in e.tecnologias.keys():
		var id_tec := String(chave)
		if esperado.has(id_tec) or concluidas.has(id_tec):
			continue
		bloqueada = id_tec
		break
	_ok(bloqueada != "", "existe tecnologia fora da lista da largada, veio %s" % bloqueada)
	var r_bloqueada: Dictionary = e.executar({"tipo": "pesquisar", "jogador": 0, "tecnologia": bloqueada})
	_ok(not bool(r_bloqueada.ok) and String(r_bloqueada.motivo) == "pré-requisito não cumprido",
		"tecnologia sem pre-requisito cumprido e recusada, veio %s" % String(r_bloqueada.motivo))

	# Escolher a disponivel e aceito, e a escolha vale no turno seguinte.
	var primeira := String(esperado[0])
	var r_ok: Dictionary = e.executar({"tipo": "pesquisar", "jogador": 0, "tecnologia": primeira})
	_ok(bool(r_ok.ok), "pesquisar tecnologia disponivel e aceito: " + String(r_ok.motivo))
	_ok(String(e.pesquisa_atual(0)) == primeira, "pesquisa_atual devolve a escolha, veio %s" % String(e.pesquisa_atual(0)))
	e.executar({"tipo": "turno"})
	var acumulado := int(e.pesquisa[0].acumulado)
	_ok(acumulado > 0, "com escolha o turno acumula ciencia, veio %d" % acumulado)

	# Re-escolher a mesma tecnologia preserva o acumulado; trocar zera.
	var r_mesma: Dictionary = e.executar({"tipo": "pesquisar", "jogador": 0, "tecnologia": primeira})
	_ok(bool(r_mesma.ok) and int(e.pesquisa[0].acumulado) == acumulado,
		"re-escolher a mesma tecnologia preserva o acumulado, veio %d e antes %d" % [
			int(e.pesquisa[0].acumulado), acumulado,
		])
	var outra := String(esperado[1])
	_ok(outra != primeira, "a lista tem uma segunda tecnologia para trocar, veio %s" % outra)
	var r_troca: Dictionary = e.executar({"tipo": "pesquisar", "jogador": 0, "tecnologia": outra})
	_ok(bool(r_troca.ok) and int(e.pesquisa[0].acumulado) == 0,
		"trocar de tecnologia zera o acumulado, veio %d" % int(e.pesquisa[0].acumulado))
	_ok(String(e.pesquisa_atual(0)) == outra, "a escolha trocada fica em pesquisa_atual")

	# Conclusao: a escolha volta a vazia, o acumulado zera e o efeito de conclusao continua.
	var tecnologico = JOGO.new()
	_ok(bool(tecnologico.iniciar(17, 34, 24)), "a partida inicia para a prova de conclusao")
	var barata := ""
	for id_tec in tecnologico.tecnologias_disponiveis(0):
		if barata == "" or tecnologico.custo_pesquisa(String(id_tec)) < tecnologico.custo_pesquisa(barata):
			barata = String(id_tec)
	tecnologico.executar({"tipo": "pesquisar", "jogador": 0, "tecnologia": barata})
	var turnos := 0
	while tecnologico.tecnologias_concluidas(0).is_empty() and turnos < 60:
		tecnologico.executar({"tipo": "turno"})
		turnos += 1
	_ok(turnos < 60, "a tecnologia barata conclui em menos de 60 turnos, veio %d" % turnos)
	_ok(tecnologico.tecnologias_concluidas(0).has(barata), "a tecnologia escolhida entra em concluidas")
	_ok(String(tecnologico.pesquisa_atual(0)) == "", "ao concluir, a escolha volta a ser vazia")
	_ok(int(tecnologico.pesquisa[0].acumulado) == 0, "ao concluir, o acumulado volta a zero")
	var nome_da_tec := String(tecnologico.tecnologias[barata].nome)
	var avisou := false
	for ev in tecnologico.eventos:
		if String(ev.get("tipo", "")) == "tecnologia" and String(ev.get("texto", "")).contains(nome_da_tec):
			avisou = true
	_ok(avisou, "a conclusao avisa no canal tecnologia, com o nome da tecnologia")
	_ok(tecnologico.tecnologias_disponiveis(0).size() >= 1, "concluir abre a lista de novo")
	var r_repetida: Dictionary = tecnologico.executar({"tipo": "pesquisar", "jogador": 0, "tecnologia": barata})
	_ok(not bool(r_repetida.ok) and String(r_repetida.motivo) == "tecnologia já pesquisada",
		"tecnologia ja concluida e recusada como ja pesquisada, veio %s" % String(r_repetida.motivo))

	# A escolha entra na assinatura e sobrevive ao save.
	var a = JOGO.new()
	var b = JOGO.new()
	_ok(bool(a.iniciar(31, 20, 14)) and bool(b.iniciar(31, 20, 14)), "duas partidas com a mesma semente iniciam")
	_ok(a.assinatura() == b.assinatura(), "sem escolha, a mesma semente da a mesma assinatura")
	var tec_a := String(a.tecnologias_disponiveis(0)[0])
	var tec_b := String(b.tecnologias_disponiveis(0)[1])
	a.executar({"tipo": "pesquisar", "jogador": 0, "tecnologia": tec_a})
	b.executar({"tipo": "pesquisar", "jogador": 0, "tecnologia": tec_b})
	_ok(a.assinatura() != b.assinatura(), "a escolha de pesquisa entra na assinatura do jogo")
	a.executar({"tipo": "turno"})
	_ok(String(a.pesquisa_atual(0)) == tec_a, "a escolha continua valendo depois de um turno inteiro")
	var retrato: Dictionary = a.retrato_para_arquivo()
	var carregado = JOGO.new()
	_ok(bool(carregado.carregar_retrato(retrato)), "o retrato da partida com escolha carrega")
	_ok(String(carregado.pesquisa_atual(0)) == tec_a, "a escolha de pesquisa sobrevive ao save")
	_ok(carregado.assinatura() == a.assinatura(), "o retrato carregado devolve a mesma assinatura")
