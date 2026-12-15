extends SceneTree
# Prova da vista de cidade (scripts/construcao.gd): todo id do catálogo tem arquétipo, as seis
# malhas geradas em código cabem no teto por prédio, a cidade cheia cabe no teto por cidade,
# a lista de prédios respeita população e lugares, montar() desenha o que predios() promete,
# o material é um só por cidade, a praça é cacheada por dono e nenhum lugar sai do tampo.
# Nenhum número de triângulos fica escrito aqui: tudo sai de get_faces() da própria malha.
# A seção 11 é da regra da simulação, não da vista: desbloqueio de edifício por pesquisa e
# unidade naval só em cidade costeira, dirigindo jogo.gd sem tela pela mesma disponibilidade()
# que o painel usa.
# Console 100% ASCII. Exit 0 só com zero falhas.
# Rodar: Godot --headless --path . --script tools/teste_construcao.gd --quit

const CONSTRUCAO := preload("res://scripts/construcao.gd")
const JOGO := preload("res://scripts/sim/jogo.gd")
const CAMINHO_EDIFICIOS := "res://data/sim/edificios.json"

# Os seis arquétipos que a vista sabe desenhar. A casa é o padrão quando o id não tem mapa.
const ARQUETIPOS := ["casa", "torre", "muro", "mercado", "oficina", "estudo"]

# Comprimento XZ máximo de um lugar para caber no tampo hexagonal da casa.
const TAMANHO_DO_TAMPO := 0.5

# Total esperado de provas: o N é um contrato, não um acidente da máquina.
# Uma prova que aborta antes de contar (SCRIPT ERROR na avaliação do argumento
# do _ok, por exemplo) não soma em provas nem em falhas, então só o total
# entrega o aborto.
const TOTAL_ESPERADO := 134

var falhas := 0
var provas := 0
var vista = CONSTRUCAO.new()


func _initialize() -> void:
	print("== teste da vista de cidade ==")
	_conferir_arquetipos()
	_conferir_malhas()
	_conferir_teto_da_cidade_cheia()
	_conferir_predios_por_populacao()
	_conferir_cidade_vazia()
	_conferir_estabilidade()
	_conferir_montagem()
	_conferir_material_unico()
	_conferir_praca()
	_conferir_lugares_dentro_do_tampo()
	_conferir_desbloqueio_e_costa()
	_conferir_arranjo()
	print("")
	if provas != TOTAL_ESPERADO:
		print("FALHOU: TESTE DA VISTA DE CIDADE: contou %d provas, esperava %d" % [provas, TOTAL_ESPERADO])
		falhas += 1
	print("provas: %d | falhas: %d" % [provas, falhas])
	if falhas > 0:
		print("TESTE DA VISTA DE CIDADE FALHOU")
		quit(1)
	else:
		print("TESTE DA VISTA DE CIDADE OK")
		quit(0)


func _ok(condicao: bool, texto: String) -> void:
	provas += 1
	if not condicao:
		falhas += 1
		print("FALHA: " + texto)


# ------------------------------------------------------------------ leitura dos dados

func _ler_catalogo() -> Array:
	var texto := FileAccess.get_file_as_string(CAMINHO_EDIFICIOS)
	if texto.is_empty():
		return []
	var dados = JSON.parse_string(texto)
	if dados is Array:
		return dados
	return []


func _ids_do_catalogo() -> Array:
	var ids := []
	for item in _ler_catalogo():
		ids.append(String(item.get("id", "")))
	return ids


# ------------------------------------------------------------------ cidade de prova

# Cidade no mesmo formato que a simulação guarda: id, dono, nome, tile, população e edifícios.
func _cidade(id: int, populacao: int, edificios: Array) -> Dictionary:
	return {
		"id": id, "dono": 1 + id % 2, "nome": "Prova", "tile": Vector2i(3, 4),
		"populacao": populacao, "edificios": edificios,
	}


func _arquetipos(lista: Array) -> Array:
	var saida := []
	for p in lista:
		saida.append(String(p.get("arquetipo", "")))
	return saida


func _casas(lista: Array) -> int:
	var total := 0
	for arquetipo in _arquetipos(lista):
		if String(arquetipo) == "casa":
			total += 1
	return total


func _texto_da_lista(lista: Array) -> String:
	var partes := PackedStringArray()
	for item in lista:
		partes.append(String(item))
	return ", ".join(partes)


func _comprimento_xz(ponto: Vector3) -> float:
	return Vector2(ponto.x, ponto.z).length()


# ------------------------------------------------------------------ 1. arquétipos

func _conferir_arquetipos() -> void:
	var catalogo := _ler_catalogo()
	_ok(catalogo.size() > 0, "o catalogo de edificios foi lido de " + CAMINHO_EDIFICIOS)
	# Todo id que o catálogo oferece tem que saber virar desenho.
	var sem_entrada := []
	for item in catalogo:
		var id := String(item.get("id", ""))
		if not CONSTRUCAO.ARQUETIPO.has(id):
			sem_entrada.append(id)
	_ok(sem_entrada.is_empty(),
		"todo id do catalogo tem entrada em ARQUETIPO, sem entrada: [%s]" % _texto_da_lista(sem_entrada))
	# E todo valor mapeado tem que ser um dos seis arquétipos que a malha sabe montar.
	var desconhecidos := []
	for id in CONSTRUCAO.ARQUETIPO:
		var arquetipo := String(CONSTRUCAO.ARQUETIPO[id])
		if not ARQUETIPOS.has(arquetipo):
			desconhecidos.append("%s=%s" % [String(id), arquetipo])
	_ok(desconhecidos.is_empty(),
		"todo valor de ARQUETIPO e um dos seis arquetipos, fora: [%s]" % _texto_da_lista(desconhecidos))
	# Do outro lado, o mapa não pode apontar para id que o catálogo não tem.
	var inventados := []
	for id in CONSTRUCAO.ARQUETIPO:
		if not _ids_do_catalogo().has(String(id)):
			inventados.append(String(id))
	_ok(inventados.is_empty(),
		"ARQUETIPO nao aponta id que o catalogo nao tem, sobrando: [%s]" % _texto_da_lista(inventados))


# ------------------------------------------------------------------ 2. malhas e teto por prédio

func _conferir_malhas() -> void:
	for arquetipo in ARQUETIPOS:
		# A contagem sai da malha montada de verdade, não de uma tabela no teste.
		var desenho: ArrayMesh = vista.malha(arquetipo, Color.WHITE)
		var medida := 0
		if desenho != null:
			medida = desenho.get_faces().size() / 3
		_ok(desenho != null, "a malha do arquetipo %s existe" % arquetipo)
		_ok(desenho != null and medida >= 6 and medida <= CONSTRUCAO.TETO_POR_PREDIO,
			"a malha de %s tem %d triangulos, fora da faixa 6..%d"
				% [arquetipo, medida, CONSTRUCAO.TETO_POR_PREDIO])
		_ok(medida > 0 and vista.triangulos_do_predio(arquetipo, Color.WHITE) == medida,
			"triangulos_do_predio de %s da %d e a malha mede %d"
				% [arquetipo, vista.triangulos_do_predio(arquetipo, Color.WHITE), medida])
	# Malha é cara de montar: a mesma combinação de arquétipo e cor tem que vir do cache.
	_ok(vista.malha("casa", Color.WHITE) == vista.malha("casa", Color.WHITE),
		"a malha do mesmo arquetipo e cor vem do cache")


# ------------------------------------------------------------------ 3. teto por cidade

func _conferir_teto_da_cidade_cheia() -> void:
	var catalogo := _ids_do_catalogo()
	# Os edifícios mais caros em triângulos, medidos na própria malha: este é o pior caso.
	var por_custo := []
	for id in catalogo:
		var arquetipo := String(CONSTRUCAO.ARQUETIPO.get(id, "casa"))
		por_custo.append({"id": id, "custo": vista.triangulos_do_predio(arquetipo, Color.WHITE)})
	por_custo.sort_custom(func(a, b): return int(a["custo"]) > int(b["custo"]))
	var piores := []
	for i in range(mini(CONSTRUCAO.MAXIMO_EDIFICIOS, por_custo.size())):
		piores.append(String(por_custo[i]["id"]))
	var cor := Color(0.70, 0.22, 0.16)
	var cheia := _cidade(1, 5, piores)
	var medida := vista.triangulos(cheia, cor)
	_ok(medida <= CONSTRUCAO.TETO_TRIANGULOS,
		"a cidade cheia com %s custa %d triangulos, passa do teto %d"
			% [_texto_da_lista(piores), medida, CONSTRUCAO.TETO_TRIANGULOS])
	# O orçamento é a soma das malhas desenhadas, e não um número escrito à mão.
	var soma := 0
	for p in vista.predios(cheia):
		soma += vista.triangulos_do_predio(String(p["arquetipo"]), cor)
	_ok(soma == medida, "triangulos() da %d e a soma das malhas da %d" % [medida, soma])
	# A cor do dono entra por vértice, então o gasto em faces não pode mudar com o dono.
	_ok(vista.triangulos(cheia, Color(0.20, 0.38, 0.85)) == medida,
		"o custo em triangulos nao depende da cor do dono")
	# Cidade de mistura: um edifício de cada arquétipo que o catálogo tem.
	var mistura := []
	for arquetipo in ARQUETIPOS:
		for id in catalogo:
			if String(CONSTRUCAO.ARQUETIPO.get(id, "casa")) == String(arquetipo):
				mistura.append(id)
				break
	var tipica := _cidade(2, 5, mistura)
	_ok(vista.triangulos(tipica) <= CONSTRUCAO.TETO_TRIANGULOS,
		"a cidade de mistura custa %d triangulos, passa do teto %d"
			% [vista.triangulos(tipica), CONSTRUCAO.TETO_TRIANGULOS])


# ------------------------------------------------------------------ 4. população e edifícios

func _conferir_predios_por_populacao() -> void:
	# População 1 desenha 1 casa, 2 desenha 2, 3 ou mais desenha o teto de casas.
	for populacao in range(1, 6):
		var lista := vista.predios(_cidade(5, populacao, []))
		var esperado := mini(populacao, CONSTRUCAO.CASAS_POR_POPULACAO)
		_ok(_casas(lista) == esperado,
			"populacao %d desenha %d casas, veio %d" % [populacao, esperado, _casas(lista)])
	_ok(vista.predios({}).size() >= 1, "dicionario vazio ainda desenha a casa principal")
	# O catálogo inteiro estoura de propósito o máximo: só MAXIMO_EDIFICIOS pode aparecer.
	var catalogo := _ids_do_catalogo()
	var cheia := _cidade(5, 5, catalogo)
	var lista_cheia := vista.predios(cheia)
	var alem_das_casas := lista_cheia.size() - _casas(lista_cheia)
	_ok(alem_das_casas <= CONSTRUCAO.MAXIMO_EDIFICIOS,
		"com %d edificios no dicionario saem %d predios alem das casas, o maximo e %d"
			% [catalogo.size(), alem_das_casas, CONSTRUCAO.MAXIMO_EDIFICIOS])
	_ok(lista_cheia.size() <= CONSTRUCAO.LUGARES.size(),
		"a cidade cheia desenha %d predios e ha %d lugares"
			% [lista_cheia.size(), CONSTRUCAO.LUGARES.size()])
	# Nenhuma combinação de id, população e tamanho de lista pode passar dos lugares.
	var estouros := 0
	for id in range(0, 8):
		for populacao in range(0, 7):
			for quantidade in [0, 1, 3, 6, 20]:
				var cidade := _cidade(id, populacao, catalogo.slice(0, mini(int(quantidade), catalogo.size())))
				if vista.predios(cidade).size() > CONSTRUCAO.LUGARES.size():
					estouros += 1
	_ok(estouros == 0, "%d combinacoes de id, populacao e edificios passaram de LUGARES.size()" % estouros)
	# Id que não está no mapa cai na casa, que é o arquétipo padrão.
	var fora_do_catalogo := _arquetipos(vista.predios(_cidade(0, 1, ["id_que_nao_existe"])))
	_ok(fora_do_catalogo == ["casa", "casa"],
		"id fora do catalogo vira casa, veio [%s]" % _texto_da_lista(fora_do_catalogo))


# ------------------------------------------------------------------ 5. dicionário vazio

func _conferir_cidade_vazia() -> void:
	var lista := vista.predios({})
	_ok(lista.size() >= 1, "predios() de dicionario vazio devolve pelo menos 1 predio, veio %d" % lista.size())
	_ok(vista.triangulos({}) > 0,
		"triangulos() de dicionario vazio conta a casa principal, veio %d" % vista.triangulos({}))


# ------------------------------------------------------------------ 6. estabilidade

func _conferir_estabilidade() -> void:
	var cidade := _cidade(7, 4, _ids_do_catalogo())
	var primeira := _arquetipos(vista.predios(cidade))
	var segunda := _arquetipos(vista.predios(cidade))
	_ok(_texto_da_lista(primeira) == _texto_da_lista(segunda),
		"duas chamadas na mesma cidade dao a mesma sequencia: [%s] e [%s]"
			% [_texto_da_lista(primeira), _texto_da_lista(segunda)])
	var outras = CONSTRUCAO.new()
	_ok(_texto_da_lista(_arquetipos(outras.predios(cidade))) == _texto_da_lista(primeira),
		"outra instancia da vista desenha a mesma sequencia")
	var lugares_1 := []
	for p in vista.predios(cidade):
		lugares_1.append(str(p["lugar"]))
	var lugares_2 := []
	for p in vista.predios(cidade):
		lugares_2.append(str(p["lugar"]))
	_ok(_texto_da_lista(lugares_1) == _texto_da_lista(lugares_2),
		"os lugares tambem sao estaveis entre duas chamadas")
	# O giro usa o id: cidades de mesmo tamanho e ids diferentes não caem no mesmo lugar.
	var vistos := {}
	for id in range(0, CONSTRUCAO.LUGARES.size()):
		var chave := ""
		for p in vista.predios(_cidade(id, 1, [])):
			chave += str(p["lugar"])
		vistos[chave] = true
	_ok(vistos.size() > 1,
		"ids diferentes espalham a casa em lugares diferentes, lugares distintos: %d" % vistos.size())


# ------------------------------------------------------------------ 7. montagem da cena

func _conferir_montagem() -> void:
	var cidade := _cidade(9, 5, _ids_do_catalogo())
	var cor := Color(0.65, 0.25, 0.20)
	var pai := Node3D.new()
	root.add_child(pai)
	# montar() tem que criar um MeshInstance3D por prédio e devolver o mesmo que triangulos().
	var total := vista.montar(pai, cidade, cor)
	var lista := vista.predios(cidade)
	var filhos := 0
	var sem_malha := 0
	var outro_material := 0
	var material := vista.material_unico()
	for filho in pai.get_children():
		if filho is MeshInstance3D:
			filhos += 1
			if filho.mesh == null:
				sem_malha += 1
			if filho.material_override != material:
				outro_material += 1
	_ok(filhos == lista.size(),
		"montar cria %d MeshInstance3D e predios() lista %d" % [filhos, lista.size()])
	_ok(sem_malha == 0, "%d predios montados sem malha" % sem_malha)
	_ok(outro_material == 0, "%d predios montados sem o material unico" % outro_material)
	_ok(total == vista.triangulos(cidade, cor),
		"montar devolve %d triangulos e triangulos() da %d" % [total, vista.triangulos(cidade, cor)])
	# Montar de novo noutro pai não muda a conta e não mexe na primeira montagem.
	var outro := Node3D.new()
	root.add_child(outro)
	var segundo := vista.montar(outro, cidade, cor)
	_ok(segundo == total, "montar duas vezes da o mesmo total: %d e %d" % [total, segundo])
	_ok(outro.get_child_count() == lista.size(),
		"a segunda montagem tambem cria %d filhos, veio %d" % [lista.size(), outro.get_child_count()])
	pai.free()
	outro.free()
	var vazio_pai := Node3D.new()
	root.add_child(vazio_pai)
	var total_vazio := vista.montar(vazio_pai, {}, Color.WHITE)
	_ok(vazio_pai.get_child_count() >= 1 and total_vazio > 0,
		"montar de dicionario vazio desenha %d filhos e %d triangulos"
			% [vazio_pai.get_child_count(), total_vazio])
	vazio_pai.free()


# ------------------------------------------------------------------ 8. material único

func _conferir_material_unico() -> void:
	var primeiro := vista.material_unico()
	var segundo := vista.material_unico()
	_ok(primeiro == segundo, "material_unico devolve o mesmo objeto nas duas chamadas")
	_ok(primeiro is StandardMaterial3D, "o material unico e StandardMaterial3D")
	# A cor de cada face vem do vértice, então o material não pode ser por dono.
	_ok(primeiro != null and primeiro.vertex_color_use_as_albedo,
		"o material unico usa a cor do vertice como albedo")


# ------------------------------------------------------------------ 9. praça

func _conferir_praca() -> void:
	var dono_a := Color(0.85, 0.25, 0.22)
	var dono_b := Color(0.22, 0.32, 0.85)
	var praca_a: ArrayMesh = vista.praca(dono_a)
	var praca_b: ArrayMesh = vista.praca(dono_b)
	_ok(praca_a != null and praca_b != null, "as pracas dos dois donos existem")
	_ok(praca_a != praca_b, "donos diferentes desenham pracas diferentes")
	_ok(vista.praca(dono_a) == praca_a, "a praca do mesmo dono vem do cache")
	var triangulos_a := 0
	var triangulos_b := 0
	if praca_a != null:
		triangulos_a = praca_a.get_faces().size() / 3
	if praca_b != null:
		triangulos_b = praca_b.get_faces().size() / 3
	_ok(triangulos_a >= 6, "a praca tem %d triangulos contados pela face" % triangulos_a)
	_ok(triangulos_a == triangulos_b,
		"a praca gasta o mesmo em triangulos para os dois donos: %d e %d" % [triangulos_a, triangulos_b])


# ------------------------------------------------------------------ 10. lugares dentro do tampo

func _conferir_lugares_dentro_do_tampo() -> void:
	var catalogo := _ids_do_catalogo()
	var medidos := 0
	var fora := 0
	var maior := 0.0
	for id in range(0, 8):
		for populacao in range(0, 7):
			for quantidade in [0, 2, 6]:
				var cidade := _cidade(id, populacao, catalogo.slice(0, mini(int(quantidade), catalogo.size())))
				# O lugar é o deslocamento em XZ a partir do centro do tampo da casa.
				for p in vista.predios(cidade):
					var comprimento := _comprimento_xz(p["lugar"])
					medidos += 1
					maior = maxf(maior, comprimento)
					if comprimento >= TAMANHO_DO_TAMPO:
						fora += 1
	_ok(medidos > 0 and fora == 0,
		"%d de %d lugares sairam do tampo (limite %.2f), o maior mede %.3f"
			% [fora, medidos, TAMANHO_DO_TAMPO, maior])
	var vazios := 0
	for p in vista.predios({}):
		if _comprimento_xz(p["lugar"]) >= TAMANHO_DO_TAMPO:
			vazios += 1
	_ok(vazios == 0, "os lugares do dicionario vazio tambem ficam no tampo, fora: %d" % vazios)


# ---------------------------------------- 11. desbloqueio por pesquisa e cidade costeira

# Seção nova da fase 17, que não é da vista e sim da regra da simulação: a mesma
# disponibilidade() que o painel da cidade usa. O que se prova aqui é que o bloqueio de
# edifício sai do campo "requer_tecnologia" do próprio edifício (e não da lista "desbloqueia"
# da tecnologia, onde os edifícios da Antiguidade aparecem) e que unidade naval só é oferecida
# em cidade com água encostada. Por isso esta seção monta uma simulação de verdade e a dirige
# sem tela, como as outras provas de simulação; a vista não entra nela.

func _simulacao(semente: int = 20261217):
	var j = JOGO.new()
	var ok: bool = j.iniciar(semente, 34, 24)
	if not ok:
		print("FALHA: nao consegui iniciar a simulacao da secao de desbloqueio")
		quit(1)
	_ok(ok, "iniciar a simulacao para a prova de desbloqueio")
	return j


# Funda a cidade do dono na casa pedida, movendo o colono dele para lá: o cenário da prova
# precisa da casa (costa ou interior), e não da casa em que o colono nasceu.
func _fundar_em(j, dono: int, casa: Vector2i) -> int:
	var colono := {}
	for u in j.unidades:
		if String(u.tipo) == "colono" and int(u.dono) == dono:
			colono = u
			break
	if colono.is_empty():
		return -1
	colono.tile = casa
	var resultado: Dictionary = j.executar({"tipo": "fundar", "unidade": int(colono.id), "jogador": dono})
	if not bool(resultado.ok):
		return -1
	var cidade: Dictionary = j.cidade_no_tile(casa)
	if cidade.is_empty():
		return -1
	return int(cidade.id)


# Primeira casa de terra passável, livre de unidade e de cidade, que encosta em água.
func _casa_de_costa(j) -> Vector2i:
	for y in range(j.mapa.altura):
		for x in range(j.mapa.largura):
			var casa := Vector2i(x, y)
			if String(j.mapa.tipo(casa)) == "água" or not j.mapa.passavel(casa):
				continue
			if not j.unidade_no_tile(casa).is_empty() or not j.cidade_no_tile(casa).is_empty():
				continue
			var tem_agua := false
			for vizinha_bruta in j.mapa.vizinhos(casa):
				var vizinha: Vector2i = vizinha_bruta
				if String(j.mapa.tipo(vizinha)) == "água":
					tem_agua = true
			if tem_agua:
				return casa
	return Vector2i(-9999, -9999)


# Primeira casa de terra passável, livre, sem água em nenhuma vizinha (cidade do interior).
func _casa_do_interior(j) -> Vector2i:
	for y in range(j.mapa.altura):
		for x in range(j.mapa.largura):
			var casa := Vector2i(x, y)
			if String(j.mapa.tipo(casa)) == "água" or not j.mapa.passavel(casa):
				continue
			if not j.unidade_no_tile(casa).is_empty() or not j.cidade_no_tile(casa).is_empty():
				continue
			var tem_agua := false
			for vizinha_bruta in j.mapa.vizinhos(casa):
				var vizinha: Vector2i = vizinha_bruta
				if String(j.mapa.tipo(vizinha)) == "água":
					tem_agua = true
			if not tem_agua:
				return casa
	return Vector2i(-9999, -9999)


# Um edifício aparece na lista "desbloqueia" de alguma tecnologia?
func _listado_em_desbloqueia(j, edificio_id: String) -> bool:
	for chave in j.tecnologias.keys():
		var no: Dictionary = j.tecnologias[chave]
		for bruto in no.get("desbloqueia", []):
			if String(bruto) == edificio_id:
				return true
	return false


func _linha_da_lista(lista: Array, item_id: String) -> Dictionary:
	for bruto in lista:
		var linha: Dictionary = bruto
		if String(linha.get("id", "")) == item_id:
			return linha
	return {}


func _conferir_desbloqueio_e_costa() -> void:
	# O campo do dado é a regra: "requer_tecnologia" no edifício, "precisa_costa" na unidade.
	var j = _simulacao()
	_ok(int(j.catalogo_edificios.get("banco", {}).get("requer_tecnologia", "") != ""),
		"o banco declara requer_tecnologia no dado")
	_ok(String(j.catalogo_edificios["banco"].requer_tecnologia) == "banca",
		"o banco exige a tecnologia banca, veio %s" % String(j.catalogo_edificios["banco"].requer_tecnologia))
	_ok(bool(j.catalogo_unidades.get("trirreme", {}).get("precisa_costa", false)),
		"o trirreme declara precisa_costa no dado")
	_ok(not bool(j.catalogo_unidades.get("guerreiro", {}).get("precisa_costa", false)),
		"o guerreiro nao declara precisa_costa")

	var interior := _casa_do_interior(j)
	_ok(interior != Vector2i(-9999, -9999), "o mapa tem casa do interior livre")
	if interior == Vector2i(-9999, -9999):
		return
	var cid_interior := _fundar_em(j, 0, interior)
	_ok(cid_interior > 0, "existe cidade do interior para a prova de desbloqueio, veio %d" % cid_interior)
	if cid_interior <= 0:
		return

	# Sem a tecnologia, o banco não pode e o motivo é o nome dela em português.
	var nome_da_banca := String(j.tecnologias["banca"].nome)
	var banco_antes: Dictionary = j.disponibilidade(cid_interior, "banco")
	_ok(not bool(banco_antes.pode), "o banco nao pode ser construido sem a tecnologia")
	_ok(String(banco_antes.motivo) == "exige a tecnologia %s" % nome_da_banca,
		"o motivo do banco sem tecnologia e \"exige a tecnologia %s\", veio \"%s\"" % [
			nome_da_banca, String(banco_antes.motivo),
		])
	var produzir_banco: Dictionary = j.executar({"tipo": "produzir", "cidade": cid_interior, "item": "banco"})
	_ok(not bool(produzir_banco.ok), "produzir o banco sem tecnologia e recusado pela mesma regra")
	_ok(String(j.cidade_por_id(cid_interior).fila) != "banco",
		"a cidade nao fica com o banco na fila depois da recusa")

	# Com a tecnologia concluída, o banco passa. O caminho real seria pesquisar; aqui a
	# concluída entra direto no retrato do dono, que é o que a regra lê.
	j.pesquisa[0].concluidas.append("banca")
	_ok(j.tecnologias_concluidas(0).has("banca"), "a tecnologia banca entra nas concluidas do dono")
	var banco_depois: Dictionary = j.disponibilidade(cid_interior, "banco")
	_ok(bool(banco_depois.pode) and String(banco_depois.motivo) == "",
		"com a tecnologia o banco pode e o motivo fica vazio, veio \"%s\"" % String(banco_depois.motivo))

	# Já construído: o mesmo id deixa de poder, com o motivo próprio.
	j.cidade_por_id(cid_interior).edificios.append("banco")
	var banco_erguido: Dictionary = j.disponibilidade(cid_interior, "banco")
	_ok(not bool(banco_erguido.pode) and String(banco_erguido.motivo) == "já construído",
		"edificio ja erguido e recusado como ja construido, veio \"%s\"" % String(banco_erguido.motivo))

	# A regra lê o campo do edifício, não a lista da tecnologia. A prova é dupla: o conjunto sem
	# tecnologia no campo é exatamente o de largada, e nenhum deles aparece em "desbloqueia",
	# porque carta que promete o que já se ergue no turno 1 é mentira. Decisão do dono no turno
	# 54: Granja passou a exigir Agricultura e Muralha exige Alvenaria, então a largada encolheu
	# para Monumento e Celeiro. Seguem gateados também Mina de Ouro, Olaria, Escola de Escribas
	# e Biblioteca, do turno 52.
	var livres: Array = []
	for chave in j.catalogo_edificios.keys():
		var edificio: Dictionary = j.catalogo_edificios[chave]
		# A Utopia tambem nao tem tecnologia, mas nao e de largada: o portao dela e a
		# influencia, e ela fica fora desta lista pelo mesmo motivo que fica em teste_conteudo.
		if String(edificio.get("requer_tecnologia", "")) != "" or String(edificio.get("requisito_vitoria", "")) != "":
			continue
		livres.append(String(edificio.id))
	livres.sort()
	_ok(livres == ["celeiro", "monumento"],
		"os edificios sem tecnologia no campo sao os dois de largada, veio %s" % str(livres))
	var prometidos: Array = []
	for ed_id in livres:
		if _listado_em_desbloqueia(j, String(ed_id)):
			prometidos.append(ed_id)
	_ok(prometidos.is_empty(),
		"nenhum edificio de largada aparece em desbloqueia: a carta nao promete o que ja se ergue no turno 1, veio %s" % str(prometidos))
	var todos_livres := true
	for ed_id in livres:
		if not bool(j.disponibilidade(cid_interior, String(ed_id)).pode):
			todos_livres = false
	_ok(todos_livres, "todo edificio de largada pode ser construido no turno 1")
	# As duas que saíram da largada no turno 54: recusa pelo nome da tecnologia, e liberação com ela.
	for par in [["granja", "agricultura"], ["muralha", "alvenaria"]]:
		var ed_gate := String(par[0])
		var tech_gate := String(par[1])
		var nome_gate := String(j.tecnologias[tech_gate].nome)
		var fechado_gate: Dictionary = j.disponibilidade(cid_interior, ed_gate)
		_ok(not bool(fechado_gate.pode) and String(fechado_gate.motivo) == "exige a tecnologia %s" % nome_gate,
			"a %s sem tecnologia e recusada por \"exige a tecnologia %s\", veio \"%s\""
			% [ed_gate, nome_gate, String(fechado_gate.motivo)])
	_ok(bool(j.disponibilidade(cid_interior, "celeiro").pode), "o celeiro pode ser construido na largada")
	_ok(j.tecnologias_concluidas(0).has("banca") and not j.tecnologias_concluidas(0).has("agricultura"),
		"o celeiro pode sem agricultura concluida, porque a regra le o campo do edificio")

	# Os quatro da decisão do turno 52: recusa pelo nome da tecnologia, e liberação com ela.
	for par in [["mina_ouro", "mineracao"], ["olaria", "ceramica"], ["escola_escribas", "escrita"], ["biblioteca", "escrita"]]:
		var ed_do_par := String(par[0])
		var tech_do_par := String(par[1])
		var nome_da_tech := String(j.tecnologias[tech_do_par].nome)
		var fechado: Dictionary = j.disponibilidade(cid_interior, ed_do_par)
		_ok(not bool(fechado.pode) and String(fechado.motivo) == "exige a tecnologia %s" % nome_da_tech,
			"A %s sem tecnologia e recusada por \"exige a tecnologia %s\", veio \"%s\""
			% [ed_do_par, nome_da_tech, String(fechado.motivo)])
	var produzir_mina: Dictionary = j.executar({"tipo": "produzir", "cidade": cid_interior, "item": "mina_ouro"})
	_ok(not bool(produzir_mina.ok), "produzir a mina de ouro sem tecnologia e recusado pela mesma regra")
	j.pesquisa[0].concluidas.append("mineracao")
	_ok(bool(j.disponibilidade(cid_interior, "mina_ouro").pode),
		"com mineracao concluida a mina de ouro pode")

	# A unidade naval também é liberada por tecnologia: a prova da costa só faz sentido com a
	# tecnologia na mão. Antes desta regra a unidade não pedia tecnologia nenhuma, e era por
	# isso que o mosqueteiro aparecia no turno 1 do painel.
	var trirreme_bruto: Dictionary = j.disponibilidade(cid_interior, "trirreme")
	_ok(not bool(trirreme_bruto.pode), "sem a tecnologia o trirreme nao pode")
	_ok(String(trirreme_bruto.motivo) == "exige a tecnologia %s" % String(j.tecnologias["navegacao"].nome),
		"o motivo do trirreme sem navegacao e o da tecnologia, veio \"%s\"" % String(trirreme_bruto.motivo))
	j.pesquisa[0].concluidas.append("navegacao")

	# Unidade naval: só em cidade com água encostada.
	var trirreme_interior: Dictionary = j.disponibilidade(cid_interior, "trirreme")
	_ok(not bool(trirreme_interior.pode), "a cidade sem costa nao oferece o trirreme")
	_ok(String(trirreme_interior.motivo) == "exige cidade costeira",
		"o motivo do trirreme no interior e \"exige cidade costeira\", veio \"%s\"" % String(trirreme_interior.motivo))
	_ok(bool(j.disponibilidade(cid_interior, "guerreiro").pode), "unidade de terra continua liberada no interior")
	# As três unidades de largada são as que não aparecem em nenhuma lista "desbloqueia": elas
	# não esperam tecnologia, e é isso que deixa o jogador repor a guerra e a expansão no turno 1.
	for id_largada in ["guerreiro", "colono", "batedor"]:
		_ok(bool(j.disponibilidade(cid_interior, String(id_largada)).pode),
			"a unidade de largada %s pode no turno 1, motivo \"%s\""
			% [String(id_largada), String(j.disponibilidade(cid_interior, String(id_largada)).motivo)])

	# A exclusiva de um povo herda a tecnologia da base que ela substitui. Sem a herança, a
	# unidade exclusiva não estaria em nenhuma lista e voltaria a nascer liberada no turno 1.
	var heranca_ok := true
	for nacao in j.exclusivas_por_povo.keys():
		var tabela: Dictionary = j.exclusivas_por_povo[nacao]
		for base in tabela.keys():
			var exclusiva := String(tabela[base])
			if String(j.tecnologia_da_unidade.get(exclusiva, "")) \
					!= String(j.tecnologia_da_unidade.get(String(base), "")):
				heranca_ok = false
	_ok(heranca_ok, "toda unidade exclusiva herda a tecnologia da base que substitui")

	var j2 = _simulacao(20261218)
	var costa := _casa_de_costa(j2)
	_ok(costa != Vector2i(-9999, -9999), "o mapa tem casa de terra encostada em agua, veio %s" % str(costa))
	if costa == Vector2i(-9999, -9999):
		return
	var cid_costa := _fundar_em(j2, 0, costa)
	_ok(cid_costa > 0, "existe cidade costeira para a prova do trirreme, veio %d" % cid_costa)
	if cid_costa <= 0:
		return
	# A navegação entra direto nas concluídas: o que a regra da costa lê é a tecnologia, e sem
	# ela o motivo que vem primeiro é o da tecnologia, não o da casa.
	j2.pesquisa[0].concluidas.append("navegacao")
	_ok(bool(j2.disponibilidade(cid_costa, "trirreme").pode),
		"a cidade costeira oferece o trirreme, motivo \"%s\"" % String(j2.disponibilidade(cid_costa, "trirreme").motivo))
	_ok(String(j2.disponibilidade(cid_costa, "trirreme").motivo) == "",
		"na cidade costeira o motivo do trirreme fica vazio")

	# Motivos das bordas: cidade e alvo que não existem.
	_ok(String(j2.disponibilidade(99999, "banco").motivo) == "cidade inexistente",
		"disponibilidade de cidade inexistente diz cidade inexistente")
	_ok(String(j2.disponibilidade(cid_costa, "predio_fantasma").motivo) == "alvo inexistente",
		"disponibilidade de alvo desconhecido diz alvo inexistente")

	# A lista que o painel da cidade desenha vem da consulta, linha por linha.
	var lista: Array = j2.opcoes_da_cidade(cid_costa)
	_ok(not lista.is_empty(), "a cidade costeira tem lista de opcoes, veio %d" % lista.size())
	var todas_da_consulta := true
	for bruto in lista:
		var linha: Dictionary = bruto
		var d: Dictionary = j2.disponibilidade(cid_costa, String(linha.id))
		if String(linha.get("bloqueio", "")) != String(d.motivo):
			todas_da_consulta = false
	_ok(todas_da_consulta, "todo bloqueio da lista da cidade e o motivo de disponibilidade()")
	var linha_trirreme := _linha_da_lista(lista, "trirreme")
	_ok(not linha_trirreme.is_empty() and String(linha_trirreme.get("bloqueio", "")) == "",
		"a linha do trirreme na cidade costeira sai sem bloqueio")
	var linha_banco := _linha_da_lista(lista, "banco")
	_ok(not linha_banco.is_empty() and String(linha_banco.get("bloqueio", "")) != "",
		"a linha do banco sai com o motivo, e nao some da lista")
	_ok(String(linha_banco.get("bloqueio", "")) == "exige a tecnologia %s" % nome_da_banca,
		"a linha do banco repetem o motivo da consulta, veio \"%s\"" % String(linha_banco.get("bloqueio", "")))
	var lista_interior: Array = j.opcoes_da_cidade(cid_interior)
	var linha_trirreme_interior := _linha_da_lista(lista_interior, "trirreme")
	_ok(String(linha_trirreme_interior.get("bloqueio", "")) == "exige cidade costeira",
		"a linha do trirreme no interior traz o motivo da costa, veio \"%s\"" % String(linha_trirreme_interior.get("bloqueio", "")))

	# A lista geral do dono também passa pela mesma parte da regra (tecnologia), mesmo sem a
	# regra da casa, que é da cidade. Aqui a cidade costeira não ergueu o banco, então o que
	# aparece é só o bloqueio da tecnologia.
	var geral: Array = j2.opcoes_producao(0)
	# A unidade também passa por essa parte da regra, e é o caminho que a IA usa para escolher o
	# que enfileirar: o mosqueteiro da era renascentista não pode estar livre no turno 1.
	var mosqueteiro_geral := _linha_da_lista(geral, "mosqueteiro")
	_ok(String(mosqueteiro_geral.get("bloqueio", "")) == "exige a tecnologia %s" % String(j2.tecnologias["polvora"].nome),
		"na lista do dono o mosqueteiro espera a polvora, veio \"%s\""
		% String(mosqueteiro_geral.get("bloqueio", "")))
	var banco_geral := _linha_da_lista(geral, "banco")
	_ok(String(banco_geral.get("bloqueio", "")) == "exige a tecnologia %s" % nome_da_banca,
		"na lista do dono o banco bloqueado traz o motivo da tecnologia, veio \"%s\"" % String(banco_geral.get("bloqueio", "")))
	j2.pesquisa[0].concluidas.append("banca")
	var banco_geral_depois := _linha_da_lista(j2.opcoes_producao(0), "banco")
	_ok(String(banco_geral_depois.get("bloqueio", "")) == "",
		"na lista do dono o banco ja liberado pela tecnologia sai sem bloqueio, veio \"%s\"" % String(banco_geral_depois.get("bloqueio", "")))

	# A escada científica: a Nave é o último degrau e só existe depois de a base estar erguida
	# na partida. Roda no fim da seção porque ergue a biblioteca, e as provas acima conferem a
	# largada limpa. A escada é lida pela mesma disponibilidade() que o painel usa.
	_ok(String(j.catalogo_edificios.get("nave", {}).get("requer_tecnologia", "")) == "matematica",
		"a nave exige a tecnologia matematica no dado, veio \"%s\""
		% String(j.catalogo_edificios.get("nave", {}).get("requer_tecnologia", "")))
	var exige_da_nave: Array = j.catalogo_edificios.get("nave", {}).get("requer_edificios", [])
	_ok(exige_da_nave == ["biblioteca", "academia"],
		"a nave exige a biblioteca e a academia no dado, veio %s" % str(exige_da_nave))
	j.pesquisa[0].concluidas.append("matematica")
	var nave_sem_base: Dictionary = j.disponibilidade(cid_interior, "nave")
	_ok(not bool(nave_sem_base.pode), "com a matematica e sem a base erguida a nave ainda nao pode")
	_ok(String(nave_sem_base.motivo) == "exige Biblioteca e Academia",
		"o motivo da nave sem base cita as duas obras em portugues, veio \"%s\"" % String(nave_sem_base.motivo))
	var produzir_nave_cedo: Dictionary = j.executar({"tipo": "produzir", "cidade": cid_interior, "item": "nave"})
	_ok(not bool(produzir_nave_cedo.ok), "produzir a nave sem a base e recusado pela mesma regra")
	_ok(String(j.cidade_por_id(cid_interior).fila) != "nave",
		"a cidade nao fica com a nave na fila depois da recusa")
	j.cidade_por_id(cid_interior).edificios.append("biblioteca")
	_ok(String(j.disponibilidade(cid_interior, "nave").motivo) == "exige Academia",
		"com a biblioteca erguida ainda falta a academia, veio \"%s\""
		% String(j.disponibilidade(cid_interior, "nave").motivo))
	var outra_cidade := -1
	for c in j.cidades:
		if int(c.dono) == 0 and int(c.id) != cid_interior:
			outra_cidade = int(c.id)
			break
	if outra_cidade > 0:
		j.cidade_por_id(outra_cidade).edificios.append("academia")
	else:
		j.cidade_por_id(cid_interior).edificios.append("academia")
	# Item 7 do doc 100: a Nave e da era industrial no dado, e o motor passou a cobrar isso.
	# Sem uma tecnologia industrial o portao de era vem antes de "pode", mesmo com a base erguida.
	var nave_sem_era: Dictionary = j.disponibilidade(cid_interior, "nave")
	_ok(not bool(nave_sem_era.pode), "com a base erguida e sem era industrial a nave ainda nao pode")
	_ok(String(nave_sem_era.motivo) == "exige a era Industrial",
		"o motivo da nave sem era industrial e o da era, veio \"%s\"" % String(nave_sem_era.motivo))
	j.pesquisa[0].concluidas.append("ferrovia")
	_ok(j.era_do_dono(0) == "industrial",
		"a tecnologia industrial leva o dono para a era Industrial, veio \"%s\"" % j.era_do_dono(0))
	var nave_com_base: Dictionary = j.disponibilidade(cid_interior, "nave")
	_ok(bool(nave_com_base.pode) and String(nave_com_base.motivo) == "",
		"com a base erguida e a era industrial a nave pode e o motivo fica vazio, veio \"%s\"" % String(nave_com_base.motivo))
	if outra_cidade > 0:
		_ok(j.cidade_por_id(outra_cidade).edificios.has("academia")
				and not j.cidade_por_id(cid_interior).edificios.has("academia"),
			"a academia erguida so na outra cidade do dono ja libera a nave, porque a obra e da civilizacao")
	var custo_da_nave := int(j.catalogo_edificios.get("nave", {}).get("custo", 0))
	var custo_da_base := 0
	for base_bruta in exige_da_nave:
		custo_da_base = maxi(custo_da_base,
			int(j.catalogo_edificios.get(String(base_bruta), {}).get("custo", 0)))
	_ok(custo_da_nave > custo_da_base,
		"a nave custa mais que qualquer degrau que ela exige, %d contra %d" % [custo_da_nave, custo_da_base])
	var sem_rendimento := true
	var rendimento_da_nave: Dictionary = j.catalogo_edificios.get("nave", {}).get("rendimento", {})
	for chave in rendimento_da_nave.keys():
		if int(rendimento_da_nave[chave]) != 0:
			sem_rendimento = false
	_ok(sem_rendimento, "a nave nao rende nada, porque ela existe para fechar a partida e nao para pagar o custo")
	_ok(bool(j.catalogo_edificios.get("nave", {}).get("peca_unica", false)),
		"a nave e peca unica no dado, porque existe uma por dono")
	# Peça única é da civilização: erguida numa cidade, sai da lista das outras. A prova ergue
	# a nave aqui e pergunta de novo, em vez de confiar na leitura do campo.
	j.cidade_por_id(cid_interior).edificios.append("nave")
	var nave_repetida: Dictionary = j.disponibilidade(outra_cidade if outra_cidade > 0 else cid_interior, "nave")
	_ok(not bool(nave_repetida.pode) and String(nave_repetida.motivo) == "já construído",
		"com a nave erguida numa cidade, a nave sai da lista do dono inteiro, veio \"%s\""
		% String(nave_repetida.motivo))
	if outra_cidade > 0:
		var biblioteca_depois: Dictionary = j.disponibilidade(outra_cidade, "biblioteca")
		_ok(String(biblioteca_depois.motivo) != "já construído",
			"a marca de peca unica nao vale para edificacao comum: a biblioteca segue a regra da cidade, veio \"%s\""
			% String(biblioteca_depois.motivo))


# ---------------------------------------------- 12. arranjo da vila e origem da malha

# Seção nova, de 05/12/2026. Duas perguntas que ninguém estava medindo: a geometria que aparece na
# tela vem do .glb do Blender ou da malha em código do plano B, e os prédios de uma cidade ficam um
# ao lado do outro ou dentro um do outro. As duas respostas saem de número: a origem pela malha que
# _peca_do_arquivo() devolve, o arranjo pela caixa de cada peça contra o raio da praça e a distância
# entre os lugares.
func _conferir_arranjo() -> void:
	# 1. Origem da malha: sem arquivo faltando e com as seis peças carregadas do disco, nada cai no
	# plano B. O plano B continua existindo para o caso de arquivo corrompido, não para uso normal.
	var faltando := []
	for arquetipo in ARQUETIPOS:
		if vista._peca_do_arquivo(arquetipo) == null:
			faltando.append(arquetipo)
	_ok(faltando.is_empty(), "as seis pecas vem do .glb, faltaram: %s" % str(faltando))
	_ok(vista._sem_arquivo.is_empty(),
		"nenhum arquetipo caiu na malha em codigo, caíram: %s" % str(vista._sem_arquivo.keys()))
	var sem_caminho := []
	for arquetipo in ARQUETIPOS:
		var caminho := "res://assets/modelos/construcao/%s.glb" % arquetipo
		if not ResourceLoader.exists(caminho):
			sem_caminho.append(caminho)
	_ok(sem_caminho.is_empty(), "os seis arquivos existem no projeto, faltaram: %s" % str(sem_caminho))

	# A malha pintada da cena é a do arquivo, não a de código: o número de triângulos tem que bater
	# com o do .glb. É o que separa "carregou o arquivo" de "carregou o arquivo e o descartou".
	var divergentes := []
	for arquetipo in ARQUETIPOS:
		var do_arquivo: Mesh = vista._peca_do_arquivo(arquetipo)
		var pintada := vista.malha(arquetipo, Color.WHITE)
		if do_arquivo == null or pintada == null:
			divergentes.append("%s sem malha" % arquetipo)
			continue
		var tri_arquivo: int = do_arquivo.get_faces().size() / 3
		var tri_pintada: int = pintada.get_faces().size() / 3
		if tri_arquivo != tri_pintada:
			divergentes.append("%s %d != %d" % [arquetipo, tri_arquivo, tri_pintada])
	_ok(divergentes.is_empty(), "a malha da cena tem os triangulos do arquivo, divergiram: %s" % str(divergentes))

	# 2. Arranjo: para cada combinação de id, população e edifícios, nenhum prédio passa da borda da
	# praça e nenhum par se atravessa. O raio de cada prédio sai da caixa da peça vezes a escala que
	# montar() aplica, então o número é o do desenho e não uma tabela paralela.
	var catalogo := _ids_do_catalogo()
	var fora_da_praca := 0
	var atravessados := 0
	var combinacoes := 0
	var maior_borda := 0.0
	var menor_folga := 999.0
	for id in range(0, 8):
		for populacao in range(0, 7):
			for quantidade in [0, 2, 6]:
				var cidade := _cidade(id, populacao, catalogo.slice(0, mini(int(quantidade), catalogo.size())))
				var lista: Array = vista.predios(cidade)
				combinacoes += 1
				var raios := []
				var lugares := []
				for p in lista:
					var arquetipo := String(p["arquetipo"])
					var peca: Mesh = vista._peca_do_arquivo(arquetipo)
					if peca == null:
						continue
					var caixa: AABB = peca.get_aabb()
					var raio: float = maxf(maxf(absf(caixa.position.x), absf(caixa.end.x)),
						maxf(absf(caixa.position.z), absf(caixa.end.z)))
					raio *= float(p["escala"]) * CONSTRUCAO.ESCALA_DA_VILA
					var lugar: Vector3 = p["lugar"]
					raios.append(raio)
					lugares.append(lugar)
					var borda := Vector2(lugar.x, lugar.z).length() + raio
					maior_borda = maxf(maior_borda, borda)
					if borda > CONSTRUCAO.PRACA_RAIO:
						fora_da_praca += 1
				for i in range(lugares.size()):
					for k in range(i + 1, lugares.size()):
						var a: Vector3 = lugares[i]
						var b: Vector3 = lugares[k]
						var distancia := Vector2(a.x - b.x, a.z - b.z).length()
						var folga := distancia - float(raios[i]) - float(raios[k])
						menor_folga = minf(menor_folga, folga)
						if folga < 0.0:
							atravessados += 1
	_ok(combinacoes > 0 and fora_da_praca == 0,
		"%d predios sairam da praca em %d combinacoes (borda maior %.3f, praca %.2f)"
			% [fora_da_praca, combinacoes, maior_borda, CONSTRUCAO.PRACA_RAIO])
	_ok(atravessados == 0,
		"%d pares de predios se atravessam em %d combinacoes (menor folga %.3f)"
			% [atravessados, combinacoes, menor_folga])

	# 3. O lugar também não pode ficar colado no centro: com todos os prédios no mesmo ponto, a
	# cidade volta a ser um casarão só. A prova exige que a cidade cheia ocupe o anel inteiro.
	var cidade_cheia := _cidade(0, 6, catalogo.slice(0, 6))
	var lista_cheia: Array = vista.predios(cidade_cheia)
	var longe := 0
	for p in lista_cheia:
		var lugar: Vector3 = p["lugar"]
		if Vector2(lugar.x, lugar.z).length() >= CONSTRUCAO.PRACA_RAIO * 0.5:
			longe += 1
	_ok(longe >= lista_cheia.size() - 1,
		"%d de %d predios sentam no anel, nao no centro" % [longe, lista_cheia.size()])

