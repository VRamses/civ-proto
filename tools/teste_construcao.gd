extends SceneTree
# Prova da vista de cidade (scripts/construcao.gd): todo id do catálogo tem arquétipo, as seis
# malhas geradas em código cabem no teto por prédio, a cidade cheia cabe no teto por cidade,
# a lista de prédios respeita população e lugares, montar() desenha o que predios() promete,
# o material é um só por cidade, a praça é cacheada por dono e nenhum lugar sai do tampo.
# Nenhum número de triângulos fica escrito aqui: tudo sai de get_faces() da própria malha.
# Console 100% ASCII. Exit 0 só com zero falhas.
# Rodar: Godot --headless --path . --script tools/teste_construcao.gd --quit

const CONSTRUCAO := preload("res://scripts/construcao.gd")
const CAMINHO_EDIFICIOS := "res://data/sim/edificios.json"

# Os seis arquétipos que a vista sabe desenhar. A casa é o padrão quando o id não tem mapa.
const ARQUETIPOS := ["casa", "torre", "muro", "mercado", "oficina", "estudo"]

# Comprimento XZ máximo de um lugar para caber no tampo hexagonal da casa.
const TAMANHO_DO_TAMPO := 0.5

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
	print("")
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
