extends SceneTree
# Prova da floresta de modelo: as três peças do forma (folhosa, pinheiro e baixa) existem com a base
# em y = 0 e dentro do teto de cenário, e o módulo `scripts/arvores.gd` monta um MultiMesh por peça
# só em casa de floresta seca, com toda árvore dentro do hexágono dela, altura presa ao tampo da casa
# e sorteio que repete igual em duas montagens.
# Roda sem tela:
# Godot --headless --path . --script tools/teste_arvores.gd --quit

const ARVORES := preload("res://scripts/arvores.gd")
const GRADE := preload("res://scripts/hex_grid.gd")
const MODELOS := preload("res://scripts/modelos3d.gd")

const SEMENTE := 20261208
const LARGURA := 20
const ALTURA := 14

# Régua de cenário de `modelos3d.gd`: a árvore entra na mesma faixa de altura, no mesmo envelope e
# no mesmo teto de triângulos que a pedra, e a suíte lê os números do jogo em vez de copiar, senão o
# modelo novo estoura o orçamento do cenário sem ninguém ver.
const RAIO_DO_HEXAGONO := 1.0
const FOLGA := 0.001
const FOLGA_DA_COR := 0.008

# Total esperado de provas: o N é um contrato, não um acidente da máquina. Uma prova que aborta
# antes de contar (SCRIPT ERROR na avaliação do argumento do _ok, por exemplo) não soma em provas
# nem em falhas, então só o total entrega o aborto.
const TOTAL_ESPERADO := 92

var provas := 0
var falhas := 0


func _initialize() -> void:
	print("== teste das arvores ==")
	var grade = GRADE.new()
	grade.generate(SEMENTE, LARGURA, ALTURA)
	var pai := Node3D.new()
	pai.name = "Cenario"
	root.add_child(pai)
	var arvores = ARVORES.montar(grade, pai)
	_conferir_pecas(arvores)
	_conferir_montagem(grade, pai, arvores)
	_conferir_dentro_do_hexagono(grade, arvores)
	_conferir_determinismo(grade, arvores)
	_conferir_chao(grade, arvores)
	_conferir_altura(grade, arvores)
	_conferir_pintura(arvores)
	_conferir_custo(arvores)
	# Devolve a cena antes de sair: sem isso o Godot reclama de RID de malha e de material vazando na
	# saída, e o log da suíte fica sujo de erro que não é falha de prova.
	pai.free()
	grade.free()
	print("")
	if provas != TOTAL_ESPERADO:
		print("FALHOU: TESTE DAS ARVORES: contou %d provas, esperava %d" % [provas, TOTAL_ESPERADO])
		falhas += 1
	print("provas: %d | falhas: %d" % [provas, falhas])
	if falhas > 0:
		print("TESTE DAS ARVORES FALHOU")
		quit(1)
	else:
		print("TESTE DAS ARVORES OK")
		quit(0)


# ------------------------------------------------------------------ instrumentos

func _ok(condicao: bool, texto: String) -> void:
	provas += 1
	if not condicao:
		falhas += 1
		print("FALHA: " + texto)


func _igual(esperado: Variant, veio: Variant, texto: String) -> void:
	_ok(esperado == veio, "%s, esperado %s e veio %s" % [texto, str(esperado), str(veio)])


func _entre(valor: int, minimo: int, maximo: int, texto: String) -> void:
	_ok(valor >= minimo and valor <= maximo, "%s, veio %d" % [texto, valor])


func _perto(esperado: float, veio: float, folga: float, texto: String) -> void:
	_ok(absf(esperado - veio) <= folga, "%s, esperado %.4f e veio %.4f" % [texto, esperado, veio])


# ------------------------------------------------------------------ peças

func _conferir_pecas(arvores) -> void:
	# Cada peça é um contrato com `ferramentas/forma/LEIA.md`: base em z = 0 no forma (y = 0 depois
	# do import), dentro do envelope de cenário e abaixo do teto de 60 triângulos.
	for peca in ARVORES.PECAS:
		var caminho: String = ARVORES.PASTA + String(peca) + ".glb"
		_ok(ResourceLoader.exists(caminho), "o modelo %s existe em %s" % [peca, caminho])
		var malha := _malha_de(caminho)
		_ok(malha != null and malha.get_surface_count() > 0, "o modelo %s carrega com malha" % peca)
		if malha == null:
			continue
		var faixa: Vector2 = MODELOS.FAIXA_DE_ALTURA["cenario"]
		var envelope: Vector2 = MODELOS.ENVELOPE["cenario"]
		var caixa := malha.get_aabb()
		_perto(0.0, caixa.position.y, 0.002, "%s com base em y = 0" % peca)
		_ok(caixa.size.y >= faixa.x - FOLGA and caixa.size.y <= faixa.y + FOLGA,
				"%s com altura dentro da faixa de cenário, veio %.3f" % [peca, caixa.size.y])
		_ok(caixa.size.x <= envelope.x + FOLGA and caixa.size.z <= envelope.y + FOLGA,
				"%s dentro do envelope de cenário, veio %.3f por %.3f" % [peca, caixa.size.x, caixa.size.z])
		var triangulos := int(_vertices_da(malha).size() / 3)
		_entre(triangulos, 6, ARVORES.TETO_DE_TRIANGULOS, "%s com triângulos abaixo do teto da árvore" % peca)
	var nos: Array = arvores.nos()
	_igual(ARVORES.PECAS.size(), nos.size(), "um MultiMesh por peça, todos com árvore no mapa")
	for no_mm in nos:
		var mm: MultiMesh = no_mm.multimesh
		_ok(mm != null and mm.mesh != null, "o nó %s tem MultiMesh com malha" % no_mm.name)
		if mm == null or mm.mesh == null:
			continue
		_perto(0.0, mm.mesh.get_aabb().position.y, 0.0005, "a malha pintada de %s tem base em y = 0" % no_mm.name)
		_ok(mm.use_colors, "o nó %s leva cor por instância" % no_mm.name)
		_ok(no_mm.material_override == arvores.material, "o nó %s usa o material da floresta" % no_mm.name)
		_ok(mm.instance_count > 0, "o nó %s tem instância" % no_mm.name)


func _malha_de(caminho: String) -> ArrayMesh:
	if not ResourceLoader.exists(caminho):
		return null
	var recurso = load(caminho)
	if recurso is PackedScene:
		var raiz: Node = (recurso as PackedScene).instantiate()
		var malha := _malha_dentro(raiz)
		raiz.free()
		return malha
	if recurso is ArrayMesh:
		return recurso as ArrayMesh
	return null


func _malha_dentro(raiz: Node) -> ArrayMesh:
	var fila: Array[Node] = [raiz]
	while not fila.is_empty():
		var no: Node = fila.pop_front()
		if no is MeshInstance3D:
			var mi := no as MeshInstance3D
			if mi.mesh is ArrayMesh and (mi.mesh as ArrayMesh).get_surface_count() > 0:
				return mi.mesh as ArrayMesh
		for filho in no.get_children():
			fila.push_back(filho)
	return null


func _vertices_da(malha: ArrayMesh) -> PackedVector3Array:
	if malha == null or malha.get_surface_count() == 0:
		return PackedVector3Array()
	var arrays := malha.surface_get_arrays(0)
	var vertices = arrays[Mesh.ARRAY_VERTEX]
	if vertices == null:
		return PackedVector3Array()
	return vertices


# ------------------------------------------------------------------ montagem

func _conferir_montagem(grade, pai: Node3D, arvores) -> void:
	_ok(arvores != null, "montar devolve o nó da floresta")
	if arvores == null:
		return
	_ok(arvores.get_parent() == pai, "o nó nasce pendurado no pai que o chamador passou")
	_igual("Arvores", String(arvores.name), "o nó leva o nome que o cenário procura")
	_ok(arvores.material != null, "sem material do chamador o módulo monta um material de apoio")
	var postos: Array = arvores.postos()
	_igual(postos.size(), arvores.instancias(), "instâncias contadas batem com a lista de postos")
	var florestas := _casas_de(grade, "floresta")
	_igual(florestas, arvores.casas(), "toda casa de floresta recebe árvore")
	_ok(arvores.casas() >= 5, "o mapa de prova tem floresta suficiente, veio %d casas" % arvores.casas())
	# A contagem é a prova do contrato: casas de floresta vezes a faixa por casa.
	_entre(arvores.instancias(), florestas * ARVORES.ARVORES_MIN, florestas * ARVORES.ARVORES_MAX,
			"instâncias entre casas de floresta vezes a faixa por casa")
	var por_casa := _por_casa(postos)
	var menor := 99
	var maior := 0
	var soma := 0
	for p in por_casa:
		menor = mini(menor, int(por_casa[p]))
		maior = maxi(maior, int(por_casa[p]))
		soma += int(por_casa[p])
	_entre(menor, ARVORES.ARVORES_MIN, ARVORES.ARVORES_MAX, "menor número de árvores numa casa")
	_entre(maior, ARVORES.ARVORES_MIN, ARVORES.ARVORES_MAX, "maior número de árvores numa casa")
	_igual(postos.size(), soma, "a soma por casa fecha com o total de postos")
	_igual(por_casa.size(), arvores.casas(), "nenhuma casa fora da lista aparece nos postos")
	# Só floresta: a mata não pode nascer em planície, campo, colina, montanha nem água.
	var fora := 0
	var molhadas := 0
	for posto in postos:
		var casa: Dictionary = grade.tile_at(posto["casa"])
		if str(casa.get("type", "")) != "floresta":
			fora += 1
		if bool(casa.get("water", false)):
			molhadas += 1
	_igual(0, fora, "posto em casa que não é floresta")
	_igual(0, molhadas, "posto em casa de água")
	# As três peças entram de fato: três silhuetas na mesma mata.
	var usadas := {}
	for posto in postos:
		usadas[int(posto["peca"])] = true
	_igual(ARVORES.PECAS.size(), usadas.size(), "as três peças aparecem na floresta")
	# Remontar troca a mata e não empilha duas.
	var outra = ARVORES.montar(grade, pai)
	var homonimos := 0
	for filho in pai.get_children():
		if String(filho.name) == "Arvores":
			homonimos += 1
	_igual(1, homonimos, "remontar no mesmo pai deixa um nó só")
	_igual(arvores.instancias(), outra.instancias(), "remontar no mesmo pai refaz a mesma mata")
	outra.free()


# ------------------------------------------------------------------ dentro do hexágono

func _conferir_dentro_do_hexagono(grade, arvores) -> void:
	var postos: Array = arvores.postos()
	_ok(ARVORES.RAIO_DO_BOSQUE < GRADE.SQRT3 * 0.5 * RAIO_DO_HEXAGONO,
			"o raio do bosque cabe no disco inscrito do hexágono")
	var fora := 0
	var maior := 0.0
	for posto in postos:
		var p: Vector2i = posto["casa"]
		var centro: Vector3 = grade.tile_to_world(p.x, p.y)
		var posicao: Vector3 = posto["posicao"]
		var raio := Vector2(posicao.x - centro.x, posicao.z - centro.z).length()
		maior = maxf(maior, raio)
		if raio > ARVORES.RAIO_DO_BOSQUE + FOLGA:
			fora += 1
	_igual(0, fora, "árvore fora do raio da casa")
	_ok(maior <= ARVORES.RAIO_DO_BOSQUE + FOLGA, "maior distância ao centro veio %.3f" % maior)
	_ok(maior > ARVORES.RAIO_DO_BOSQUE * 0.5, "as copas chegam à borda do lote, veio %.3f" % maior)
	# Duas árvores da mesma casa não podem cair no mesmo ponto: a copa de uma esconderia o tronco da
	# outra. O módulo tenta oito lugares por árvore antes de aceitar o melhor que achou.
	var coincidentes := 0
	var grupos := _postos_por_casa(postos)
	for p in grupos:
		var lista: Array = grupos[p]
		for i in range(lista.size()):
			for j in range(i + 1, lista.size()):
				var a: Vector3 = lista[i]["posicao"]
				var b: Vector3 = lista[j]["posicao"]
				if Vector2(a.x - b.x, a.z - b.z).length() < 0.05:
					coincidentes += 1
	_igual(0, coincidentes, "par de árvores no mesmo ponto dentro da casa")


# ------------------------------------------------------------------ determinismo

func _conferir_determinismo(grade, arvores) -> void:
	var outro_pai := Node3D.new()
	root.add_child(outro_pai)
	var outra = ARVORES.montar(grade, outro_pai)
	_igual(arvores.instancias(), outra.instancias(),
			"duas montagens com a mesma semente têm a mesma quantidade de árvores")
	var a := _retrato(arvores)
	var b := _retrato(outra)
	_ok(a.size() > 0, "o retrato da floresta tem árvore")
	_ok(a == b, "duas montagens com a mesma semente têm a mesma lista de transformações")
	_igual(ARVORES.semente_da_casa(Vector2i(3, 4)), ARVORES.semente_da_casa(Vector2i(3, 4)),
			"a semente da casa não muda entre chamadas")
	_ok(ARVORES.semente_da_casa(Vector2i(0, 0)) != ARVORES.semente_da_casa(Vector2i(1, 0)),
			"casas vizinhas sorteiam sementes diferentes")
	_ok(ARVORES.semente_da_casa(Vector2i(7, 9)) >= 0, "a semente da casa é positiva")
	# A posição não depende da ordem de varredura: o sorteio é da casa, não da cena. A lista por casa
	# guarda todas as árvores dela, porque comparar só um posto por casa falharia em toda casa com
	# mais de uma árvore.
	_ok(_posicoes_por_casa(arvores) == _posicoes_por_casa(outra),
			"a mesma casa cai no mesmo lugar nas duas montagens")
	outra.free()
	outro_pai.free()


func _posicoes_por_casa(arvores) -> Dictionary:
	var mapa := {}
	for posto in arvores.postos():
		var p: Vector2i = posto["casa"]
		if not mapa.has(p):
			mapa[p] = []
		mapa[p].append(posto["posicao"])
	for p in mapa:
		mapa[p].sort()
	return mapa


func _retrato(arvores) -> Array:
	# Retrato das transformações no formato que a suíte compara: casa, peça, posição, escala e giro.
	var lista: Array = []
	for posto in arvores.postos():
		var posicao: Vector3 = posto["posicao"]
		lista.append("%d,%d|%d|%.5f,%.5f,%.5f|%.5f|%.5f" % [
			int(posto["casa"].x), int(posto["casa"].y), int(posto["peca"]),
			posicao.x, posicao.y, posicao.z, float(posto["escala"]), float(posto["giro"])])
	lista.sort()
	return lista


# ------------------------------------------------------------------ chão

func _conferir_chao(grade, arvores) -> void:
	var postos: Array = arvores.postos()
	var flutuando := 0
	var molhadas := 0
	for posto in postos:
		var p: Vector2i = posto["casa"]
		var posicao: Vector3 = posto["posicao"]
		if absf(posicao.y - grade.tile_top(p)) > FOLGA:
			flutuando += 1
		if bool(grade.tile_at(p).get("water", false)):
			molhadas += 1
	_igual(0, flutuando, "árvore fora do tampo da casa")
	_igual(0, molhadas, "árvore em casa de água")
	# O filtro de água precisa ter o que filtrar, senão a prova acima é vazia.
	_ok(_casas_de(grade, "água") > 0, "o mapa de prova tem água para o filtro exercitar")
	_ok(_casas_de(grade, "planície") > 0, "o mapa de prova tem planície para o filtro exercitar")
	var em_planicie := 0
	for posto in postos:
		if str(grade.tile_at(posto["casa"]).get("type", "")) == "planície":
			em_planicie += 1
	_igual(0, em_planicie, "árvore em planície")


# ------------------------------------------------------------------ altura

func _conferir_altura(grade, arvores) -> void:
	var postos: Array = arvores.postos()
	# A altura da árvore é proporcional à altura da casa: a escala cresce com o tampo e trava nas
	# pontas, para a mata de planície não virar arbusto nem a de serra virar torre.
	_ok(ARVORES.escala_da_altura(0.10) < ARVORES.escala_da_altura(0.55),
			"a escala cresce quando o tampo sobe")
	_ok(ARVORES.escala_da_altura(0.55) < ARVORES.escala_da_altura(1.90),
			"a escala continua crescendo no degrau alto")
	_perto(ARVORES.ESCALA_MIN, ARVORES.escala_da_altura(0.0), 0.0001,
			"a escala trava no mínimo abaixo do chão")
	_perto(ARVORES.ESCALA_MAX, ARVORES.escala_da_altura(99.0), 0.0001,
			"a escala trava no máximo acima da serra")
	_perto(1.0, ARVORES.escala_da_altura(ARVORES.ALTURA_DA_CASA), 0.005,
			"a casa de floresta usa escala 1,00")
	_igual(ARVORES.escala_da_altura(0.55), ARVORES.escala_da_altura(0.55),
			"a escala da altura é a mesma toda vez")
	var erradas := 0
	var baixas := 0
	var altas := 0
	for posto in postos:
		var da_casa: float = ARVORES.escala_da_altura(float(posto["altura_da_casa"]))
		var razao: float = float(posto["escala"]) / da_casa
		if razao < ARVORES.SORTEIO_MIN - FOLGA or razao > ARVORES.SORTEIO_MAX + FOLGA:
			erradas += 1
		# Altura final da peça mais alta (0,48 do pinheiro) vezes a escala: tem que caber no olho e
		# no teto de cenário, que é o que impede a árvore de virar torre.
		var final := 0.48 * float(posto["escala"])
		if final < 0.15:
			baixas += 1
		if final > 0.70:
			altas += 1
	_igual(0, erradas, "escala fora do sorteio em cima da escala da casa")
	_igual(0, baixas, "árvore baixa demais para ler como árvore")
	_igual(0, altas, "árvore alta demais para o cenário")
	# A árvore de floresta é mais alta que a de planície: é o que faz a mata ter silhueta própria.
	_ok(0.40 * ARVORES.escala_da_altura(0.55) > 0.40 * ARVORES.escala_da_altura(0.10),
			"a árvore da casa alta passa a da casa baixa")


func _conferir_pintura(arvores) -> void:
	# A peça vem do forma só com geometria: quem pinta tronco e copa é o módulo. A prova é a tinta
	# contra a paleta do próprio módulo: seis combinações (tronco e copa, cada um com faceta de topo,
	# de lado e de fundo), já convertidas para linear. Isso pega paleta trocada, cor de vértice que
	# esqueceu a conversão sRGB e árvore pintada de uma cor só. A folga cobre a compressão de cor de
	# vértice do Godot, que guarda o canal em oito bits e erra mais no canal escuro.
	var paleta := _paleta()
	for no_mm in arvores.nos():
		var mm: MultiMesh = no_mm.multimesh
		if mm == null or mm.mesh == null:
			continue
		var malha := mm.mesh as ArrayMesh
		var cores := _cores_da(malha)
		var marrons := 0
		var verdes := 0
		var fora := 0
		for cor in cores:
			var achou := ""
			for entrada in paleta:
				if _mesma_cor(entrada["cor"], cor):
					achou = String(entrada["tinta"])
					break
			if achou == "":
				fora += 1
			elif achou == "tronco":
				marrons += 1
			else:
				verdes += 1
		_ok(marrons > 0 and verdes > 0,
				"%s tem tronco marrom e copa verde, veio %d marrom e %d verde" % [
					no_mm.name, marrons, verdes])
		_igual(0, fora, "cor de vértice fora da paleta em %s" % no_mm.name)
		_igual(_vertices_da(malha).size(), cores.size(), "uma cor por vértice em %s" % no_mm.name)


func _paleta() -> Array:
	# Paleta na forma final, em linear, com o nome da tinta: o módulo pinta tronco ou copa e
	# multiplica pelo fator da faceta, então só existem estas seis cores na malha.
	var paleta: Array = []
	var fatores := {
		"topo": ARVORES.FATOR_DE_TOPO,
		"lado": ARVORES.FATOR_DE_LADO,
		"fundo": ARVORES.FATOR_DE_FUNDO,
	}
	for par in [["tronco", ARVORES.COR_TRONCO], ["copa", ARVORES.COR_COPA]]:
		var tinta: Color = par[1]
		for nome in fatores:
			var f: float = fatores[nome]
			paleta.append({
				"tinta": String(par[0]),
				"faceta": String(nome),
				"cor": Color(tinta.r * f, tinta.g * f, tinta.b * f).srgb_to_linear(),
			})
	return paleta


func _mesma_cor(a: Color, b: Color) -> bool:
	# Comparação por canal com folga de poucas unidades de oito bits: a cor de vértice é comprimida e
	# volta arredondada, e o erro relativo estoura no canal escuro do fundo da copa.
	return absf(a.r - b.r) <= FOLGA_DA_COR and absf(a.g - b.g) <= FOLGA_DA_COR \
			and absf(a.b - b.b) <= FOLGA_DA_COR


func _cores_da(malha: ArrayMesh) -> PackedColorArray:
	if malha == null or malha.get_surface_count() == 0:
		return PackedColorArray()
	var arrays := malha.surface_get_arrays(0)
	var cores = arrays[Mesh.ARRAY_COLOR]
	if cores == null:
		return PackedColorArray()
	return cores


# ------------------------------------------------------------------ custo

func _conferir_custo(arvores) -> void:
	var postos: Array = arvores.postos()
	_ok(arvores.triangulos() > 0, "a floresta conta triângulo")
	_ok(arvores.triangulos() <= postos.size() * ARVORES.TETO_DE_TRIANGULOS,
			"a floresta fica abaixo do teto de triângulos por peça, veio %d" % arvores.triangulos())
	_ok(arvores.triangulos() >= postos.size() * 6,
			"a floresta conta ao menos o mínimo por peça, veio %d" % arvores.triangulos())
	var soma := 0
	var nos: Array = arvores.nos()
	for no_mm in nos:
		var mm: MultiMesh = no_mm.multimesh
		if mm == null or mm.mesh == null:
			continue
		soma += int(_vertices_da(mm.mesh as ArrayMesh).size() / 3) * mm.instance_count
	_igual(soma, arvores.triangulos(), "o total de triângulos fecha com as instâncias das malhas")
	_igual(postos.size(), _soma_das_instancias(nos), "as instâncias dos nós fecham com os postos")


# ------------------------------------------------------------------ varredura

func _casas_de(grade, tipo: String) -> int:
	var n := 0
	for y in range(int(grade.height)):
		for x in range(int(grade.width)):
			if str(grade.tile_at(Vector2i(x, y)).get("type", "")) == tipo:
				n += 1
	return n


func _por_casa(postos: Array) -> Dictionary:
	var mapa := {}
	for posto in postos:
		var p: Vector2i = posto["casa"]
		mapa[p] = int(mapa.get(p, 0)) + 1
	return mapa


func _postos_por_casa(postos: Array) -> Dictionary:
	var mapa := {}
	for posto in postos:
		var p: Vector2i = posto["casa"]
		if not mapa.has(p):
			mapa[p] = []
		mapa[p].append(posto)
	return mapa


func _soma_das_instancias(nos: Array) -> int:
	var n := 0
	for no_mm in nos:
		var mm: MultiMesh = no_mm.multimesh
		if mm != null:
			n += mm.instance_count
	return n
