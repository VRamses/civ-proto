extends SceneTree
# Prova da fronteira: arestas puras, posses do jogo e cor por dono.
# Toda prova daqui e da parte pura, sem cena e sem tela.
# Roda sem tela: Godot --headless --path . --script tools/teste_fronteira.gd --quit

const FRONTEIRA := preload("res://scripts/fronteira3d.gd")
const JOGO := preload("res://scripts/sim/jogo.gd")
const DIRS := [
	Vector2i(1, 0), Vector2i(1, -1), Vector2i(0, -1),
	Vector2i(-1, 0), Vector2i(-1, 1), Vector2i(0, 1),
]

# Total esperado de provas: o N é um contrato, não um acidente da máquina.
# Uma prova que aborta antes de contar (SCRIPT ERROR na avaliação do argumento
# do _ok, por exemplo) não soma em provas nem em falhas, então só o total
# entrega o aborto.
const TOTAL_ESPERADO := 60

var falhas := 0
var provas := 0
var fronteira


func _initialize() -> void:
	print("== teste da fronteira ==")
	fronteira = FRONTEIRA.new()
	_conferir_vizinhas_donos_diferentes()
	_conferir_vizinhas_mesmo_dono()
	_conferir_casa_sem_dono()
	_conferir_uma_vez_por_aresta()
	_conferir_ordem_deterministica()
	_conferir_ordem_das_chaves()
	_conferir_dicionario_vazio()
	_conferir_seis_lados()
	_conferir_posses_duas_cidades()
	_conferir_posses_cidade_sem_tiles()
	_conferir_posses_casa_repetida()
	_conferir_posses_sem_cidades()
	_conferir_posses_jogo_de_verdade()
	_conferir_cores_do_dono()
	print("")
	if provas != TOTAL_ESPERADO:
		print("FALHOU: TESTE DA FRONTEIRA: contou %d provas, esperava %d" % [provas, TOTAL_ESPERADO])
		falhas += 1
	print("provas: %d | falhas: %d" % [provas, falhas])
	if falhas > 0:
		print("TESTE DA FRONTEIRA FALHOU")
		quit(1)
	else:
		print("TESTE DA FRONTEIRA OK")
		quit(0)


func _ok(condicao: bool, texto: String) -> void:
	provas += 1
	if not condicao:
		falhas += 1
		print("FALHA: " + texto)


func _mesmo(a, b, texto: String) -> void:
	provas += 1
	if a != b:
		falhas += 1
		print("FALHA: %s | veio %s e esperava %s" % [texto, str(a), str(b)])


# --- 1: duas casas vizinhas de donos diferentes ---------------------------------

func _conferir_vizinhas_donos_diferentes() -> void:
	# Mapa com as duas casas: so existe a aresta que separa os dois donos.
	var posses := {Vector2i(0, 0): 0, Vector2i(1, 0): 1}
	var arestas: Array = fronteira.arestas_de_fronteira(posses)
	_mesmo(arestas.size(), 1, "duas casas vizinhas de donos diferentes dao uma aresta")
	if arestas.size() != 1:
		return
	var aresta: Dictionary = arestas[0]
	var de: Vector2i = aresta["de"]
	var para: Vector2i = aresta["para"]
	_ok((de == Vector2i(0, 0) and para == Vector2i(1, 0))
		or (de == Vector2i(1, 0) and para == Vector2i(0, 0)),
		"a aresta e formada pelas duas casas vizinhas, veio %s e %s" % [str(de), str(para)])
	_ok(_sao_vizinhas(de, para), "de e para compartilham a aresta do hexagono, veio %s e %s" % [str(de), str(para)])
	var dono_de := int(posses.get(de, -1))
	var esperado := dono_de if dono_de >= 0 else int(posses.get(para, -1))
	_mesmo(int(aresta["dono"]), esperado, "o dono e o dono de de, ou o de para quando de nao tem dono")


# --- 2: duas casas vizinhas do mesmo dono ---------------------------------------

func _conferir_vizinhas_mesmo_dono() -> void:
	var posses := {Vector2i(0, 0): 0, Vector2i(1, 0): 0}
	_mesmo(fronteira.arestas_de_fronteira(posses).size(), 0, "duas casas vizinhas do mesmo dono dao zero aresta")
	var tres := {Vector2i(0, 0): 1, Vector2i(1, 0): 1, Vector2i(1, -1): 1}
	_mesmo(fronteira.arestas_de_fronteira(tres).size(), 0, "tres casas vizinhas do mesmo dono dao zero aresta")


# --- 3: casa sem dono ----------------------------------------------------------

func _conferir_casa_sem_dono() -> void:
	# Uma casa so tem seis vizinhas, todas sem dono: seis arestas de fronteira.
	var cercada := {Vector2i(2, 2): 1}
	for d in DIRS:
		var dv: Vector2i = d
		cercada[Vector2i(2, 2) + dv] = -1
	var arestas: Array = fronteira.arestas_de_fronteira(cercada)
	_mesmo(arestas.size(), 6, "casa com dono cercada de casas -1 da seis arestas")
	if not arestas.is_empty():
		var aresta: Dictionary = arestas[0]
		_mesmo(int(aresta["dono"]), 1, "a aresta contra casa -1 pertence ao dono da casa com dono")

	var explicitas := {Vector2i(0, 0): 0, Vector2i(1, 0): -1}
	var uma: Array = fronteira.arestas_de_fronteira(explicitas)
	_mesmo(uma.size(), 1, "casa sem dono -1 encostada em casa com dono da aresta")
	if uma.size() == 1:
		var e: Dictionary = uma[0]
		_mesmo(int(e["dono"]), 0, "a aresta entre casa com dono e casa -1 e do dono da casa com dono")

	# Aqui a casa sem dono vem primeiro na ordem do par: o dono tem de sair da outra.
	var invertida := {Vector2i(1, 0): 0, Vector2i(0, 0): -1}
	var duas: Array = fronteira.arestas_de_fronteira(invertida)
	_mesmo(duas.size(), 1, "a mesma aresta vista da casa sem dono tambem da uma aresta")
	if duas.size() == 1:
		var e2: Dictionary = duas[0]
		_mesmo(int(e2["dono"]), 0, "quando de nao tem dono a aresta fica com o dono de para")

	var duas_sem_dono := {Vector2i(0, 0): -1, Vector2i(1, 0): -1}
	_mesmo(fronteira.arestas_de_fronteira(duas_sem_dono).size(), 0,
		"duas casas vizinhas sem dono nao dao aresta")

	# Casa ausente do dicionario esta fora do mapa conhecido: nao vira aresta.
	var sozinha := {Vector2i(0, 0): 0}
	_mesmo(fronteira.arestas_de_fronteira(sozinha).size(), 0,
		"casa sozinha no dicionario nao tem vizinha no mapa, entao nao da aresta")


# --- 4: uma vez por aresta -----------------------------------------------------

func _conferir_uma_vez_por_aresta() -> void:
	# A casa do jogador encosta em duas casas do rival; as duas do rival sao vizinhas entre si.
	var posses := {Vector2i(0, 0): 0, Vector2i(1, 0): 1, Vector2i(1, -1): 1}
	var arestas: Array = fronteira.arestas_de_fronteira(posses)
	_mesmo(arestas.size(), 2, "duas arestas entre o jogador e o rival, veio %d" % arestas.size())
	var conjunto := _conjunto(arestas)
	_mesmo(conjunto.size(), arestas.size(),
		"cada aresta aparece uma vez so, %d entradas e %d arestas" % [conjunto.size(), arestas.size()])
	var trocado := _invertido(posses)
	_mesmo(_assinatura(fronteira.arestas_de_fronteira(trocado)), _assinatura(arestas),
		"a ordem de insercao do dicionario nao muda as arestas")


# --- 5: ordem deterministica ---------------------------------------------------

func _conferir_ordem_deterministica() -> void:
	var posses := _posses_da_grade()
	var primeira: Array = fronteira.arestas_de_fronteira(posses)
	var segunda: Array = fronteira.arestas_de_fronteira(posses)
	_mesmo(_assinatura(segunda), _assinatura(primeira), "duas chamadas com o mesmo dicionario dao a mesma fronteira")
	_mesmo(primeira.size(), 14, "a grade 4x4 da quatorze arestas de fronteira")
	var terceira: Array = fronteira.arestas_de_fronteira(_invertido(posses))
	_mesmo(_assinatura(terceira), _assinatura(primeira), "a ordem de insercao nao muda a ordem da fronteira")
	var por_dono_zero := 0
	for aresta in primeira:
		var dados: Dictionary = aresta
		if int(dados["dono"]) == 0:
			por_dono_zero += 1
	_mesmo(por_dono_zero, 7, "sete arestas do lado do jogador encaram o corredor sem dono")


# --- 6: ordem das chaves -------------------------------------------------------

func _conferir_ordem_das_chaves() -> void:
	var arestas: Array = fronteira.arestas_de_fronteira(_posses_da_grade())
	_ok(_ordenada(arestas), "as arestas saem ordenadas por de.y, de.x, para.x, para.y")
	_ok(_pares_unicos(arestas), "nenhum par de casas aparece duas vezes na lista")
	var todas_vizinhas := true
	for aresta in arestas:
		var dados: Dictionary = aresta
		var de: Vector2i = dados["de"]
		var para: Vector2i = dados["para"]
		if not _sao_vizinhas(de, para):
			todas_vizinhas = false
	_ok(todas_vizinhas, "toda aresta liga duas casas vizinhas de verdade")


# --- 7: dicionario vazio -------------------------------------------------------

func _conferir_dicionario_vazio() -> void:
	var vazio := {}
	_mesmo(fronteira.arestas_de_fronteira(vazio).size(), 0, "dicionario vazio da zero aresta")


# --- 8: os seis lados ----------------------------------------------------------

func _conferir_seis_lados() -> void:
	var centro := Vector2i(5, 5)
	var posses := {centro: 0}
	for d in DIRS:
		var dv: Vector2i = d
		posses[centro + dv] = 1
	var arestas: Array = fronteira.arestas_de_fronteira(posses)
	_mesmo(arestas.size(), 6, "uma casa cercada pelos seis lados do rival da seis arestas")
	var lados_vistos := {}
	var todas_do_centro := true
	for aresta in arestas:
		var dados: Dictionary = aresta
		var de: Vector2i = dados["de"]
		var para: Vector2i = dados["para"]
		if not (de == centro or para == centro):
			todas_do_centro = false
		var outro: Vector2i = para
		if de != centro:
			outro = de
		var lado := outro - centro
		lados_vistos["%d,%d" % [lado.x, lado.y]] = true
	_mesmo(lados_vistos.size(), 6, "os seis lados do hexagono foram visitados uma vez cada")
	_ok(todas_do_centro, "toda aresta do cerco encosta na casa central")


# --- 9: posses_do_jogo com duas cidades ----------------------------------------

func _conferir_posses_duas_cidades() -> void:
	var jogo := {
		"cidades": [
			{"id": 4, "dono": 0, "tiles": [Vector2i(0, 0), Vector2i(1, 0)]},
			{"id": 9, "dono": 1, "tiles": [Vector2i(2, 0)]},
		],
	}
	var posses: Dictionary = fronteira.posses_do_jogo(jogo)
	_mesmo(posses.size(), 3, "posses_do_jogo junta as casas das duas cidades")
	_mesmo(int(posses.get(Vector2i(0, 0), -9)), 0, "a casa da primeira cidade fica com o dono dela")
	_mesmo(int(posses.get(Vector2i(2, 0), -9)), 1, "a casa da segunda cidade fica com o dono dela")
	# Ida e volta completa: as posses do jogo viram a fronteira entre as duas cidades.
	var arestas: Array = fronteira.arestas_de_fronteira(posses)
	_mesmo(arestas.size(), 1, "as duas cidades de tiles vizinhos dao uma aresta, veio %d" % arestas.size())


# --- 10: cidade sem tiles ------------------------------------------------------

func _conferir_posses_cidade_sem_tiles() -> void:
	var sem_campo := {"cidades": [{"id": 1, "dono": 0}]}
	_mesmo(fronteira.posses_do_jogo(sem_campo).size(), 0, "cidade sem o campo tiles nao marca casa nenhuma")
	var lista_vazia := {"cidades": [{"id": 1, "dono": 0, "tiles": []}]}
	_mesmo(fronteira.posses_do_jogo(lista_vazia).size(), 0, "cidade com tiles vazio nao marca casa nenhuma")
	var sem_dono := {"cidades": [{"id": 1, "tiles": [Vector2i(0, 0)]}]}
	_mesmo(fronteira.posses_do_jogo(sem_dono).size(), 0, "cidade sem dono nao marca territorio")


# --- 11: casa repetida em duas cidades -----------------------------------------

func _conferir_posses_casa_repetida() -> void:
	var jogo := {
		"cidades": [
			{"id": 7, "dono": 1, "tiles": [Vector2i(3, 3)]},
			{"id": 3, "dono": 0, "tiles": [Vector2i(3, 3), Vector2i(4, 3)]},
		],
	}
	var posses: Dictionary = fronteira.posses_do_jogo(jogo)
	_mesmo(int(posses.get(Vector2i(3, 3), -9)), 0, "casa repetida em duas cidades fica com o menor id de cidade")
	_mesmo(int(posses.get(Vector2i(4, 3), -9)), 0, "as outras casas da cidade menor continuam com ela")
	_mesmo(posses.size(), 2, "a casa repetida entra uma vez so no dicionario")
	# A ordem do array nao pode decidir o dono da casa disputada.
	var virado := {
		"cidades": [
			{"id": 3, "dono": 0, "tiles": [Vector2i(3, 3), Vector2i(4, 3)]},
			{"id": 7, "dono": 1, "tiles": [Vector2i(3, 3)]},
		],
	}
	var posses_virado: Dictionary = fronteira.posses_do_jogo(virado)
	_mesmo(int(posses_virado.get(Vector2i(3, 3), -9)), 0, "o dono da casa disputada nao depende da ordem do array")


# --- 12: jogo sem cidades ------------------------------------------------------

func _conferir_posses_sem_cidades() -> void:
	var sem_campo := {}
	_mesmo(fronteira.posses_do_jogo(sem_campo).size(), 0, "jogo sem o campo cidades nao estoura e da zero")
	var nulo = null
	_mesmo(fronteira.posses_do_jogo(nulo).size(), 0, "jogo nulo nao estoura e da zero")
	var cidades_nulas := {"cidades": null}
	_mesmo(fronteira.posses_do_jogo(cidades_nulas).size(), 0, "cidades nulas nao estouram e dao zero")
	var entrada_estranha := {"cidades": [null, {"id": 1, "dono": 0, "tiles": [Vector2i(0, 0)]}]}
	_mesmo(fronteira.posses_do_jogo(entrada_estranha).size(), 1,
		"cidade nula no meio do array nao estoura nem some com a outra")


# --- 13: jogo de verdade -------------------------------------------------------

func _conferir_posses_jogo_de_verdade() -> void:
	var j = JOGO.new()
	_mesmo(fronteira.posses_do_jogo(j).size(), 0, "jogo recem criado nao tem territorio")
	j.cidades.append({"id": 2, "dono": 0})
	_mesmo(fronteira.posses_do_jogo(j).size(), 0, "cidade sem tiles num jogo de verdade nao marca casa")
	j.cidades[0]["tiles"] = [Vector2i(0, 0), Vector2i(0, 1)]
	var posses: Dictionary = fronteira.posses_do_jogo(j)
	_mesmo(posses.size(), 2, "cidade com tiles num jogo de verdade marca as casas")
	_mesmo(int(posses.get(Vector2i(0, 1), -9)), 0, "a casa marcada no jogo de verdade fica com o dono da cidade")


# --- 14: cor por dono ----------------------------------------------------------

func _conferir_cores_do_dono() -> void:
	# A partida vai até seis donos, e cada um tem cor própria na tabela. Dono fora da tabela
	# (número maior que o último jogador) cai no cinza neutro, e é isso que a prova antiga
	# media com o dono 2, que hoje é o terceiro jogador e tem cor de verdade.
	var total: int = fronteira.CORES_DONO.size()
	_mesmo(total, 6, "a tabela de cor por dono cobre os seis jogadores")
	var verde: Color = fronteira.cor_do_dono(0)
	var verde_de_novo: Color = fronteira.cor_do_dono(0)
	var vermelho: Color = fronteira.cor_do_dono(1)
	var cinza: Color = fronteira.cor_do_dono(total)
	var cinza_longe: Color = fronteira.cor_do_dono(9)
	var sem_dono: Color = fronteira.cor_do_dono(-1)
	_ok(verde == verde_de_novo, "cor_do_dono devolve a mesma cor para o mesmo dono")
	_ok(verde != vermelho, "o dono 0 e o dono 1 tem cores diferentes")
	_ok(verde != cinza, "o dono 0 e um dono desconhecido tem cores diferentes")
	_ok(vermelho != cinza, "o dono 1 e um dono desconhecido tem cores diferentes")
	_ok(cinza == cinza_longe, "donos desconhecidos compartilham o mesmo cinza claro")
	# Cinco jogadores na mesma tela só se leem se nenhuma cor se repete: a proximidade entre
	# duas cores iguais apagaria a fronteira entre dois territórios vizinhos.
	var distintas := 0
	for i in range(total):
		var unica := true
		for k in range(i):
			if fronteira.cor_do_dono(i) == fronteira.cor_do_dono(k):
				unica = false
		if unica:
			distintas += 1
	_mesmo(distintas, total, "as seis cores de dono são todas diferentes entre si")
	_ok(verde.a >= 0.75, "o verde do dono 0 nao some no terreno, alfa %.2f" % verde.a)
	_ok(vermelho.a >= 0.75, "o vermelho do dono 1 nao some no terreno, alfa %.2f" % vermelho.a)
	_ok(cinza.a >= 0.75, "o cinza do dono desconhecido nao some no terreno, alfa %.2f" % cinza.a)
	_ok(sem_dono.a >= 0.75, "a cor de sem dono nao some no terreno, alfa %.2f" % sem_dono.a)
	_ok(verde.g > verde.r and verde.g > verde.b, "o dono 0 e verde claro de verdade")
	_ok(vermelho.r > vermelho.g and vermelho.r > vermelho.b, "o dono 1 e vermelho claro de verdade")


# --- apoio ---------------------------------------------------------------------

func _sao_vizinhas(a: Vector2i, b: Vector2i) -> bool:
	var diferenca := b - a
	for d in DIRS:
		var dv: Vector2i = d
		if dv == diferenca:
			return true
	return false


func _vem_antes(a: Vector2i, b: Vector2i) -> bool:
	if a.y != b.y:
		return a.y < b.y
	return a.x < b.x


func _conjunto(arestas: Array) -> Dictionary:
	# Conjunto de pares normalizados: o par invertido cai na mesma chave.
	var conjunto := {}
	for aresta in arestas:
		var dados: Dictionary = aresta
		var de: Vector2i = dados["de"]
		var para: Vector2i = dados["para"]
		if not _vem_antes(de, para):
			var troca: Vector2i = de
			de = para
			para = troca
		conjunto["%d,%d|%d,%d" % [de.x, de.y, para.x, para.y]] = true
	return conjunto


func _pares_unicos(arestas: Array) -> bool:
	var vistos := {}
	for aresta in arestas:
		var dados: Dictionary = aresta
		var de: Vector2i = dados["de"]
		var para: Vector2i = dados["para"]
		var chave := "%d,%d|%d,%d" % [de.x, de.y, para.x, para.y]
		if vistos.has(chave):
			return false
		vistos[chave] = true
	return true


func _assinatura(arestas: Array) -> String:
	var partes := PackedStringArray()
	for aresta in arestas:
		var dados: Dictionary = aresta
		var de: Vector2i = dados["de"]
		var para: Vector2i = dados["para"]
		partes.append("%d,%d>%d,%d:%d" % [de.x, de.y, para.x, para.y, int(dados["dono"])])
	return "\n".join(partes)


func _ordenada(arestas: Array) -> bool:
	for i in range(1, arestas.size()):
		var antes: Dictionary = arestas[i - 1]
		var agora: Dictionary = arestas[i]
		var de_antes: Vector2i = antes["de"]
		var de_agora: Vector2i = agora["de"]
		var para_antes: Vector2i = antes["para"]
		var para_agora: Vector2i = agora["para"]
		if _vem_antes(de_agora, de_antes):
			return false
		if de_agora == de_antes:
			if para_agora.x < para_antes.x:
				return false
			if para_agora.x == para_antes.x and para_agora.y < para_antes.y:
				return false
	return true


func _invertido(posses: Dictionary) -> Dictionary:
	var chaves := posses.keys()
	var saida := {}
	for i in range(chaves.size() - 1, -1, -1):
		var p: Vector2i = chaves[i]
		saida[p] = int(posses[p])
	return saida


func _posses_da_grade() -> Dictionary:
	# 4x4 casas: coluna 0 e 1 do jogador, coluna 2 sem dono, coluna 3 do rival.
	var posses := {}
	for y in range(4):
		for x in range(4):
			var p := Vector2i(x, y)
			var dono := -1
			if x < 2:
				dono = 0
			elif x > 2:
				dono = 1
			posses[p] = dono
	return posses
