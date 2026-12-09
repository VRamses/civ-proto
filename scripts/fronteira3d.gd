extends RefCounted
# Fronteira do território: arestas entre casas de donos diferentes, desenhadas como
# faixas finas em SurfaceTool apoiadas no topo do hexágono.
# A parte pura (arestas, posses, cor) não toca em nó de cena e roda no headless.
# A parte 3D é um controlador: construir(pai, grade) cria o MeshInstance3D filho de pai
# e atualizar(jogo, grade) reconstrói a malha inteira de uma vez. O controlador não é nó
# de cena, então quem usa instancia com FRONTEIRA.new() e guarda a referência.
#
# O dicionário de posses é o mapa conhecido: só casa presente nele participa de aresta,
# e o valor -1 marca casa sem dono. Por isso duas casas vizinhas de donos diferentes dão
# exatamente uma aresta. Para a fronteira externa do território aparecer no mapa, o
# atualizar completa as casas da grade com -1 antes de calcular as arestas.
#
# Escolha de cor: uma malha só, material próprio sem shader novo, cor por dono gravada
# em cada vértice (vertex_color_use_as_albedo), convertida de sRGB para linear porque
# a cor de vértice no Godot já é espaço linear (mesma conta de scripts/hex_grid.gd).

const R := 1.0
# Vizinhos na axial, na mesma ordem de scripts/hex_grid.gd.
const DIRS := [
	Vector2i(1, 0), Vector2i(1, -1), Vector2i(0, -1),
	Vector2i(-1, 0), Vector2i(-1, 1), Vector2i(0, 1),
]
# DIRS[i] aponta para a casa vizinha que compartilha a aresta entre o canto i e o
# canto i + 1 do hexágono (canto m em 60 * m - 30 graus, como em _corner do hex_grid).
# LADOS[i] traduz a direção do vizinho para o índice dessa aresta.
const LADOS := [0, 5, 4, 3, 2, 1]

# Largura da faixa: 0.07 do raio do hexágono, dentro da faixa pedida de 0.05 a 0.09.
const LARGURA_FAIXA := R * 0.07
# Quanto acima do topo do hexágono a faixa fica. O projeto não tem offset próprio de
# peça; o menor valor usado nos marcadores do main.gd é 0.05 e o do tampo é 0.02,
# então vale o 0.02 do contrato.
const DESLOCAMENTO_Y := 0.02

# Cor fixa por dono, documentada: 0 é verde claro, 1 é vermelho claro, 2 azul, 3 ocre, 4 roxo
# e 5 turquesa, uma para cada um dos seis jogadores que o motor aceita (MAX_JOGADORES em
# scripts/sim/jogo.gd).
# Todas opacas (alfa 1.0), bem acima do mínimo de 0.75 para não sumirem no terreno. A distância
# mínima entre dois destes seis, em CIE76, é 31,8 (azul contra roxo): acima do 20 que já separa
# duas cores com folga.
const CORES_DONO := [
	Color(0.35, 0.78, 0.42),
	Color(0.88, 0.38, 0.36),
	Color(0.42, 0.62, 0.88),
	Color(0.86, 0.70, 0.34),
	Color(0.68, 0.50, 0.82),
	Color(0.38, 0.76, 0.74),
]
const COR_NEUTRA := Color(0.72, 0.72, 0.72)
# Papel da interface (scripts/ui/tokens.gd, CINZA_2). Serve para baixar a saturação da faixa
# na variante de tinta, sem inventar uma cor nova no projeto.
const COR_DO_PAPEL := Color(0.9608, 0.9333, 0.8784)

var _malha: MeshInstance3D
var _material: StandardMaterial3D
var _grade


# --- parte pura -------------------------------------------------------------

func arestas_de_fronteira(posses: Dictionary) -> Array:
	# Uma entrada por aresta de hexágono que separa dois donos diferentes, incluindo
	# a aresta entre território e casa sem dono. O dicionário é o mapa conhecido: só
	# casa presente nele participa de aresta, então duas casas vizinhas de donos
	# diferentes dão exatamente uma aresta. Casa com -1 é casa sem dono; casa ausente
	# fica fora do mapa e não gera aresta.
	var saida := []
	var vistas := {}
	for chave in posses.keys():
		if not (chave is Vector2i):
			continue
		var p: Vector2i = chave
		var dono_p := int(posses[p])
		if dono_p < 0:
			continue
		for i in range(DIRS.size()):
			var d: Vector2i = DIRS[i]
			var vizinho: Vector2i = p + d
			if not posses.has(vizinho):
				continue
			if int(posses[vizinho]) == dono_p:
				continue
			# O par é sempre o mesmo, independente de qual lado foi visitado primeiro.
			var de: Vector2i = p
			var para: Vector2i = vizinho
			if _antes(vizinho, p):
				de = vizinho
				para = p
			var marca := "%d,%d|%d,%d" % [de.x, de.y, para.x, para.y]
			if vistas.has(marca):
				continue
			vistas[marca] = true
			var dono := int(posses.get(de, -1))
			if dono < 0:
				dono = int(posses.get(para, -1))
			saida.append({"de": de, "para": para, "dono": dono})
	saida.sort_custom(_ordem_da_aresta)
	return saida


func posses_do_jogo(jogo) -> Dictionary:
	# Monta {Vector2i: int} a partir de jogo.cidades. Cidade de índice i tem id
	# jogo.cidades[i].id. Casa em duas cidades fica com a primeira em ordem de id de
	# cidade. Cidade sem tiles, sem dono ou com tiles que não são Array não estoura,
	# só não marca casa nenhuma.
	var posses := {}
	if jogo == null:
		return posses
	var cidades = jogo.get("cidades")
	if cidades == null or not (cidades is Array):
		return posses
	var ids := []
	for i in range(cidades.size()):
		var entrada = cidades[i]
		if not (entrada is Dictionary):
			continue
		var cidade: Dictionary = entrada
		ids.append(int(cidade.get("id", i)))
	ids.sort()
	for id_cidade in ids:
		for i in range(cidades.size()):
			var entrada = cidades[i]
			if not (entrada is Dictionary):
				continue
			var cidade: Dictionary = entrada
			if int(cidade.get("id", i)) != int(id_cidade):
				continue
			_marcar_cidade(posses, cidade)
			break
	return posses


func cor_do_dono(dono: int) -> Color:
	# Cor fixa por dono: 0 verde claro, 1 vermelho claro, outros cinza claro.
	if dono >= 0 and dono < CORES_DONO.size():
		var cor: Color = CORES_DONO[dono]
		return cor
	return COR_NEUTRA


# R3 de docs/estudio/31-sistema-de-arte.md. A variante de tinta não inventa paleta nova: ela
# escurece a cor que já existe, para a faixa cair entre 60 e 75 de valor, a mesma faixa da
# peça. Liga só pela linha de comando, com --tinta, para o antes e depois sair da mesma
# captura; o jogo que o jogador recebe continua com o material sem luz até a direção ser
# aprovada.
static func estilo_de_tinta() -> bool:
	for arg in OS.get_cmdline_args():
		if arg == "--tinta":
			return true
	return false


func cor_da_faixa(dono: int) -> Color:
	var cor := cor_do_dono(dono)
	if estilo_de_tinta():
		# A faixa de hoje é a cor crua do dono, com saturação 122: a coisa mais gritante do
		# mapa. Lavar 45% de papel derruba a saturação para a casa de 70 e deixa a faixa
		# abaixo do cartão de papel em valor, sem escurecer até virar vala.
		cor = cor.lerp(COR_DO_PAPEL, 0.45)
	return cor


# --- parte 3D ---------------------------------------------------------------

func construir(pai: Node3D, grade = null, jogo = null) -> void:
	# Cria o MeshInstance3D filho de pai, com material próprio, e guarda a referência.
	# Chamar de novo não duplica o nó. Aceita construir(pai, grade), da tarefa, e
	# construir(pai, jogo, grade), do doc 18: com o terceiro argumento preenchido, o
	# segundo é o jogo e o terceiro é a grade.
	_grade = jogo if jogo != null else grade
	if pai == null:
		return
	if _malha == null:
		_malha = MeshInstance3D.new()
		_malha.name = "Fronteira"
		# Faixa fina apoiada no terreno não precisa projetar sombra.
		_malha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pai.add_child(_malha)
	if _material == null:
		_material = StandardMaterial3D.new()
		if estilo_de_tinta():
			# R3 de docs/estudio/31-sistema-de-arte.md: a faixa recebe o mesmo sol do
			# tabuleiro. Material sem luz vira fonte de luz própria e passa na frente do
			# que ela delimita; com luz, ela desce para a faixa de valor da peça.
			_material.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
			_material.roughness = 1.0
			_material.metallic = 0.0
			_material.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT
		else:
			_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_material.vertex_color_use_as_albedo = true
		# Sem descarte de face: a faixa é visível de qualquer ângulo da câmera fixa.
		_material.cull_mode = BaseMaterial3D.CULL_DISABLED
		_malha.material_override = _material
	_limpar()


func atualizar(jogo, grade = null, conhecidas = null) -> void:
	# Reconstrói a malha inteira de uma vez. Sem fronteira, a malha fica vazia.
	# A grade pode vir aqui ou ter vindo antes no construir.
	# `conhecidas`, quando vem preenchido, é o conjunto de casas que o jogador já viu:
	# casa fora dele fica fora do mapa de posses e não desenha faixa, para a fronteira
	# do rival não aparecer através da névoa.
	if _malha == null:
		return
	if grade == null:
		grade = _grade
	if grade == null:
		_limpar()
		return
	# Guarda a grade para a próxima chamada poder vir só com o jogo.
	_grade = grade

	var posses := posses_do_jogo(jogo)
	# A fronteira externa do território só aparece se as casas sem dono da grade
	# entrarem no dicionário como -1: a parte pura só compara casas presentes.
	var mapa := _com_mapa(posses, grade, conhecidas)
	var arestas := arestas_de_fronteira(mapa)
	if arestas.is_empty():
		_limpar()
		return

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for aresta in arestas:
		var dados: Dictionary = aresta
		var de: Vector2i = dados.get("de", Vector2i.ZERO)
		var para: Vector2i = dados.get("para", Vector2i.ZERO)
		var dono := int(dados.get("dono", -1))
		# A geometria sai da casa dona da aresta; ela pode ser a de ou a para.
		var base: Vector2i = de
		var outro: Vector2i = para
		if int(posses.get(base, -1)) < 0:
			base = para
			outro = de
		var lado := _lado_para(outro - base)
		if lado < 0:
			continue
		var centro: Vector3 = grade.tile_to_world(base.x, base.y)
		var outro_centro: Vector3 = grade.tile_to_world(outro.x, outro.y)
		# A faixa fica acima do topo mais alto das duas casas para não afundar no lado
		# mais alto; o topo da casa dona é o piso mínimo.
		var topo := maxf(float(grade.tile_top(base)), float(grade.tile_top(outro)))
		var altura := topo + DESLOCAMENTO_Y
		# Sentido da casa dona para a vizinha, usado para dar largura à faixa.
		var u := Vector3(outro_centro.x - centro.x, 0.0, outro_centro.z - centro.z).normalized()
		var meio := u * (LARGURA_FAIXA * 0.5)
		var a := _canto(centro, lado)
		var b := _canto(centro, lado + 1)
		var cor: Color = cor_da_faixa(dono).srgb_to_linear()
		# Dois triângulos no sentido que o Godot aceita para face virada para cima,
		# com normal +Y explícita em todos os vértices.
		_vertice(st, Vector3(a.x - meio.x, altura, a.z - meio.z), cor)
		_vertice(st, Vector3(b.x - meio.x, altura, b.z - meio.z), cor)
		_vertice(st, Vector3(a.x + meio.x, altura, a.z + meio.z), cor)
		_vertice(st, Vector3(b.x - meio.x, altura, b.z - meio.z), cor)
		_vertice(st, Vector3(b.x + meio.x, altura, b.z + meio.z), cor)
		_vertice(st, Vector3(a.x + meio.x, altura, a.z + meio.z), cor)
	_malha.mesh = st.commit()
	_malha.visible = true


# --- apoio ------------------------------------------------------------------

func _com_mapa(posses: Dictionary, grade, conhecidas = null) -> Dictionary:
	# Completa as casas da grade com -1 (sem dono) e por cima aplica as posses. Assim a
	# borda externa do território contra terra sem dono é desenhada, e o miolo do mapa
	# não inventa casa onde a grade não tem.
	# Com `conhecidas` preenchido, só casa já vista entra no mapa: é o que impede a
	# fronteira do rival de atravessar a névoa.
	if grade == null or not grade.has_method("has_tile"):
		return posses
	var largura := int(grade.get("width"))
	var altura := int(grade.get("height"))
	if largura <= 0 or altura <= 0:
		return posses
	var mapa := {}
	for linha in range(altura):
		for coluna in range(largura):
			var p := Vector2i(coluna, linha)
			if not bool(grade.has_tile(p)):
				continue
			if conhecidas != null and not conhecidas.has(p):
				continue
			mapa[p] = -1
	for chave in posses.keys():
		if not (chave is Vector2i):
			continue
		var casa: Vector2i = chave
		if conhecidas != null and not conhecidas.has(casa):
			continue
		mapa[casa] = int(posses[casa])
	return mapa


func _marcar_cidade(posses: Dictionary, cidade: Dictionary) -> void:
	var dono := int(cidade.get("dono", -1))
	if dono < 0:
		return
	var casas = cidade.get("tiles", [])
	if casas == null or not (casas is Array):
		return
	for casa in casas:
		if not (casa is Vector2i):
			continue
		var p: Vector2i = casa
		if posses.has(p):
			continue
		posses[p] = dono


func _antes(a: Vector2i, b: Vector2i) -> bool:
	if a.y != b.y:
		return a.y < b.y
	return a.x < b.x


func _ordem_da_aresta(a: Dictionary, b: Dictionary) -> bool:
	var de_a: Vector2i = a["de"]
	var de_b: Vector2i = b["de"]
	if de_a.y != de_b.y:
		return de_a.y < de_b.y
	if de_a.x != de_b.x:
		return de_a.x < de_b.x
	var para_a: Vector2i = a["para"]
	var para_b: Vector2i = b["para"]
	if para_a.x != para_b.x:
		return para_a.x < para_b.x
	return para_a.y < para_b.y


func _lado_para(diferenca: Vector2i) -> int:
	# Índice da aresta do hexágono que encosta no vizinho, ou -1 se não for vizinho.
	for i in range(DIRS.size()):
		var d: Vector2i = DIRS[i]
		if d == diferenca:
			return int(LADOS[i])
	return -1


func _canto(centro: Vector3, i: int) -> Vector3:
	# Mesma matemática de _corner em scripts/hex_grid.gd: canto a cada 60 graus,
	# começando em -30, para casar com o topo pontudo.
	var angulo := deg_to_rad(60.0 * float(i) - 30.0)
	return Vector3(centro.x + R * cos(angulo), 0.0, centro.z + R * sin(angulo))


func _vertice(st: SurfaceTool, posicao: Vector3, cor: Color) -> void:
	st.set_normal(Vector3.UP)
	st.set_color(cor)
	st.add_vertex(posicao)


func _limpar() -> void:
	if _malha == null:
		return
	_malha.mesh = ArrayMesh.new()
	_malha.visible = false
