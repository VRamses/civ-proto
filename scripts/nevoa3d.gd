extends RefCounted
# Névoa de guerra: a tinta por cima do terreno, um hexágono cheio por casa coberta, tudo numa
# MultiMeshInstance3D só.
#
# Três estados de casa e uma tinta para cada, como em docs/estudio/28-contrato-fase-15.md,
# seção 4: casa em visão não leva tinta, casa explorada fica escurecida e casa desconhecida
# fica coberta. A parte pura (cor_da_casa) não toca em nó de cena e roda no headless. A parte
# 3D é um controlador, do mesmo jeito de scripts/fronteira3d.gd: construir(pai, grade) cria o
# MultiMeshInstance3D filho de pai e atualizar(grade, visivel, explorado) reconstrói a
# MultiMesh inteira de uma vez, quando a visão muda. O controlador não é nó de cena, então
# quem usa instancia com NEVOA.new() e guarda a referência.
#
# Uma malha só, com use_colors ligado e cor por instância: o estado de cada casa é a cor da
# instância, e não existe um nó por casa, como o resto do mapa já faz com árvore e pedra.
#
# Por que BLEND_MODE_MUL e não alfa comum: a tinta multiplica a cor do terreno em vez de
# cobrir. Com alfa comum a casa coberta virava uma chapa chapada e levava junto o bisel do
# tampo e o degrau de relevo; multiplicando, o que está embaixo continua legível na proporção
# da tinta, então o mapa segue lendo como mapa mesmo com a névoa por cima.

const R := 1.0
# Raio do tampo da tinta. Separado de R só para o nome dizer o que ele é: o tampo encosta no
# raio da casa, sem sobra, e é a saia que abre para fora no fundo.
const RAIO_DA_CASA := R
# A sobra mora no FUNDO DA SAIA, e não no tampo. O tampo fecha no raio exato da casa: como ele
# é coplanar com os tampos vizinhos e a mistura é multiplicação, qualquer sobra no tampo faz a
# faixa de emenda receber a tinta duas vezes e virar uma linha escura em cada aresta, que é a
# sujeira que se via no mapa coberto. Encostado e sem sobra, cada pixel da emenda é coberto
# uma vez só, pela regra de preenchimento do rasterizador, então não abre risco nem escurece.
# A sobra existe na saia porque ela precisa ficar na frente da parede do degrau de relevo:
# coplanar com essa parede, a tinta brigaria com o terreno, e afastada ela cobre a parede sem
# brigar. O que a saia avança para dentro do vizinho fica escondido pelo terreno opaco dele ou
# pela tinta dele, que está por cima.
const SOBRA := 1.005
# A tinta fica ACIMA do tampo da casa, e não encostada nele: o tampo tem um miolo levantado
# (BISEL_ALTURA em scripts/hex_grid.gd), então um plano dentro dessa folga corta o miolo e
# sobra tinta só no anel do bisel, que é exatamente a borda escura que se via em cada casa.
# 0.06 passa por cima do miolo da planície, do campo e também do pico: o cume mais alto sobe
# 1,06 e a tinta pousa em relevo + 0,06, então nenhum vértice da casa fica acima dela (medido em
# tools/teste_textura.gd, que varre a malha do terreno).
const DESLOCAMENTO_Y := 0.06
# A saia desce do tampo até abaixo da parede da casa, para a face vertical também receber
# tinta: sem ela o mapa coberto ficava com riscos claros em cada degrau de relevo. O que passa
# do fundo da parede fica escondido pelo terreno da casa vizinha, que é opaco. Este é o fundo
# MÍNIMO: a serra precisa de mais, e quem calcula casa por casa é profundidade_da_casa.
const PROFUNDIDADE_DA_SAIA := 1.4
# Folga do fundo da saia para baixo do tampo da vizinha mais baixa: a parede do degrau termina
# exatamente nesse tampo, e sem folga a última faixa dela fica no limite do pixel.
const MARGEM_DA_SAIA := 0.10

# As duas tintas entram como fração de luz, direto, sem srgb_to_linear como em
# scripts/hex_grid.gd e scripts/fronteira3d.gd: com BLEND_MODE_MUL o valor multiplica a luz
# que já está no buffer, e o contrato pede uma fração da luz, não um tom sRGB a reproduzir.
#
# 1,5 %: a casa some sem virar preto absoluto. Era 10 % até esta frente, e com 10 % a serra
# aparecia antes de ser explorada: a tinta não cobria, ela escurecia, e o cume 3,5 vezes mais
# claro que o chão virava uma cúpula cinza dentro de cada casa preta (medido em build/, sob a
# tinta: mediana de 0,108 de luz e 89 % dos pixels acima de 0,06 com 10 %; 0,021 e 2,8 % com
# 1,5 %). O que ainda se lê na casa desconhecida é a aresta clara do hexágono, que é o mais claro
# do terreno e por isso a última coisa a apagar, e o tom do bioma fica de dica.
const COR_DESCONHECIDA := Color(0.015, 0.0165, 0.0195)
# 62 %: lê-se o terreno, mas o relevo não compete com o que está em visão.
const COR_EXPLORADA := Color(0.62, 0.64, 0.68)

var _no: MultiMeshInstance3D
var _material: StandardMaterial3D
var _malha: ArrayMesh
var _grade
var _contagem := {"desconhecida": 0, "explorada": 0, "visivel": 0}


# --- parte pura -------------------------------------------------------------

static func cor_da_casa(explorada: bool, visivel: bool) -> Color:
	# Casa em visão não leva tinta: branco é o neutro da multiplicação. O resto sai das duas
	# constantes do contrato. Função pura de propósito, para a prova medir a tinta sem cena.
	if visivel:
		return Color(1, 1, 1)
	if explorada:
		return COR_EXPLORADA
	return COR_DESCONHECIDA


# --- parte 3D ---------------------------------------------------------------

func construir(pai: Node3D, grade) -> void:
	# Cria o MultiMeshInstance3D filho de pai, com material próprio, e guarda a referência.
	# Chamar de novo não duplica o nó: o que já existe é reaproveitado, e só muda de pai se o
	# pai pedido for outro.
	_grade = grade
	if _no == null:
		_no = MultiMeshInstance3D.new()
		_no.name = "Nevoa"
		# Tinta chapada por cima do terreno não projeta sombra.
		_no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_no.material_override = material()
	if pai == null:
		return
	if _no.get_parent() != pai:
		if _no.get_parent() != null:
			_no.get_parent().remove_child(_no)
		pai.add_child(_no)


func atualizar(grade, visivel: Dictionary, explorado: Dictionary) -> void:
	# Reconstrói a MultiMesh inteira de uma vez: uma instância por casa da grade que não está
	# em visão, com a cor do estado dela. A contagem por tinta sai da mesma varredura, então
	# ela nunca discorda do que foi desenhado.
	if grade == null:
		grade = _grade
	if grade == null:
		_limpar()
		return
	_grade = grade

	var casas: Array[Vector2i] = []
	var contagem := {"desconhecida": 0, "explorada": 0, "visivel": 0}
	for linha in range(int(grade.height)):
		for coluna in range(int(grade.width)):
			var p := Vector2i(coluna, linha)
			if not bool(grade.has_tile(p)):
				continue
			if visivel.has(p):
				contagem["visivel"] += 1
				continue
			if explorado.has(p):
				contagem["explorada"] += 1
			else:
				contagem["desconhecida"] += 1
			casas.append(p)
	_contagem = contagem
	if _no == null:
		# Sem nó montado a contagem ainda sai: é o que deixa a prova headless medir a tinta
		# sem abrir cena.
		return

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = malha_do_hex()
	mm.instance_count = casas.size()
	for i in range(casas.size()):
		var p: Vector2i = casas[i]
		# A casa já é desenhada no plano XZ e o raio com a sobra já está na malha, então giro aqui
		# seria conta repetida. A transformação é translação pura, ou translação com estica em Y
		# quando a saia daquela casa precisa descer mais que a profundidade mínima.
		mm.set_instance_transform(i, transformacao_da_casa(grade, p))
		mm.set_instance_color(i, cor_da_casa(explorado.has(p), visivel.has(p)))
	_no.multimesh = mm
	_no.visible = not casas.is_empty()


func origem_da_casa(grade, p: Vector2i) -> Vector3:
	# Onde a tinta desta casa pousa. A tinta sobe com o relevo da própria casa, não só com o tampo:
	# o pico da serra chega a 1,05 acima do tampo e a tinta ficava presa em tampo + 0,06, então em
	# casa desconhecida o pico atravessava a névoa e o relevo aparecia antes de ser explorado. A
	# malha continua com os mesmos 19 vértices e 54 índices e o tampo no raio exato da casa: o que
	# muda é só a altura em que a instância é desenhada.
	var centro := Vector3.ZERO
	var tampo := 0.0
	var relevo := 0.0
	if grade != null:
		if grade.has_method("tile_to_world"):
			centro = grade.tile_to_world(p.x, p.y)
		if grade.has_method("tile_top"):
			tampo = float(grade.tile_top(p))
		if grade.has_method("altura_do_relevo"):
			relevo = float(grade.altura_do_relevo(p))
	return Vector3(centro.x, tampo + relevo + DESLOCAMENTO_Y, centro.z)


func profundidade_da_casa(grade, p: Vector2i) -> float:
	# A saia existe para cobrir a parede do degrau de relevo, e essa parede desce até o tampo da
	# casa vizinha mais baixa. Com a profundidade fixa de PROFUNDIDADE_DA_SAIA a conta fechava
	# para casa plana (a parede tem um degrau só) e não fechava para a serra: a tinta da serra
	# sobe 1,09 acima do tampo, então o fundo da saia ficava 1,34 abaixo do tampo e a vizinha de
	# um degrau abaixo tem o tampo 0,45 abaixo. Sobravam 0,20 de parede sem tinta, que é a faixa
	# clara que aparecia no pé de cada serra coberta.
	var origem := origem_da_casa(grade, p)
	var mais_baixo := origem.y
	var achou := false
	if grade != null and grade.has_method("neighbors"):
		for q_bruta in grade.neighbors(p):
			var q: Vector2i = q_bruta
			var topo := float(grade.tile_top(q))
			if not achou or topo < mais_baixo:
				mais_baixo = topo
				achou = true
	if not achou:
		return PROFUNDIDADE_DA_SAIA
	# Do tampo da tinta até abaixo do tampo da vizinha mais baixa, com a folga da margem.
	return maxf(PROFUNDIDADE_DA_SAIA, origem.y - mais_baixo + MARGEM_DA_SAIA)


func fundo_da_casa(grade, p: Vector2i) -> float:
	# Onde o fundo da saia pousa. A prova lê esta função, e não a matriz da instância: o renderer
	# dummy do headless descarta a transformação do MultiMesh.
	return origem_da_casa(grade, p).y - profundidade_da_casa(grade, p)


func transformacao_da_casa(grade, p: Vector2i) -> Transform3D:
	# A malha é uma só para todas as casas, então a profundidade variável sai da transformação: a
	# escala em Y estica a saia e a translação é corrigida para o alto da saia não sair do lugar,
	# que é o tampo do terreno (a aresta onde a saia encosta no tampo da tinta). O tampo da tinta
	# sobe no máximo DESLOCAMENTO_Y * (escala - 1), ou seja 5 cm no pior caso do mapa, o que só
	# aumenta a folga que ele já tem por cima do relevo. Sem esticar, a matriz é a translação pura
	# de antes, casa por casa igual ao que era.
	var origem := origem_da_casa(grade, p)
	var escala := profundidade_da_casa(grade, p) / PROFUNDIDADE_DA_SAIA
	if is_equal_approx(escala, 1.0):
		return Transform3D(Basis.IDENTITY, origem)
	var base := Basis(Vector3(1.0, 0.0, 0.0), Vector3(0.0, escala, 0.0), Vector3(0.0, 0.0, 1.0))
	var altura := origem.y - DESLOCAMENTO_Y + escala * DESLOCAMENTO_Y
	return Transform3D(base, Vector3(origem.x, altura, origem.z))


func contar_por_tinta() -> Dictionary:	# Contagem da última atualizar: casa da grade em visão, casa explorada fora de visão e casa
	# nunca vista. Antes da primeira atualizar as três saem zeradas.
	return _contagem.duplicate()


func material() -> StandardMaterial3D:
	# Material próprio, criado uma vez e sem shader novo e sem textura: é o que deixa a tinta
	# multiplicar a cor do terreno, e não cobrir.
	if _material == null:
		_material = StandardMaterial3D.new()
		# Névoa não recebe sol: tinta constante é o que faz o mapa ler como mapa.
		_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_material.vertex_color_use_as_albedo = true
		_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_material.blend_mode = BaseMaterial3D.BLEND_MODE_MUL
		_material.albedo_color = Color.WHITE
		# Sem descarte de face: a camada precisa valer vista de qualquer ângulo da câmera.
		_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _material


func malha_do_hex() -> ArrayMesh:
	# Prisma de seis lados, sem fundo: leque de seis triângulos do centro para os cantos, mais
	# uma parede por lado descendo PROFUNDIDADE_DA_SAIA. A matemática de canto é a mesma de
	# scripts/hex_grid.gd (canto m em 60 * m - 30 graus, topo pontudo).
	#
	# O tampo usa RAIO_DA_CASA, sem sobra, e a saia abre de RAIO_DA_CASA no alto até R * SOBRA no
	# fundo: é essa diferença que deixa o tampo emendado sem sobreposição (sem a linha escura da
	# tinta dupla) e ainda assim põe a saia na frente da parede do degrau, que é o que ela
	# precisa cobrir. Só a saia tem vértice no raio com sobra, e o topo dela coincide com a
	# aresta do tampo, então não sobra fresta entre os dois.
	if _malha != null:
		return _malha
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for m in range(6):
		_vertice(st, Vector3.ZERO)
		_vertice(st, _canto(m, RAIO_DA_CASA))
		_vertice(st, _canto(m + 1, RAIO_DA_CASA))
	var fundo := Vector3(0.0, -PROFUNDIDADE_DA_SAIA, 0.0)
	for m in range(6):
		# A saia começa no tampo do TERRENO, e não no plano da tinta: a faixa de 0.06 entre os
		# dois é ar, e uma parede ali leva a tinta duas vezes no mesmo pixel (a do tampo e a da
		# parede), o que vira uma linha preta em cada aresta. Começando no terreno, a saia cobre
		# a parede do degrau de relevo, que é para o que ela existe, e não sobe acima do chão.
		var a_topo := _canto(m, RAIO_DA_CASA) - Vector3(0.0, DESLOCAMENTO_Y, 0.0)
		var b_topo := _canto(m + 1, RAIO_DA_CASA) - Vector3(0.0, DESLOCAMENTO_Y, 0.0)
		var a_fundo := _canto(m, R * SOBRA) + fundo
		var b_fundo := _canto(m + 1, R * SOBRA) + fundo
		_vertice(st, a_topo)
		_vertice(st, b_topo)
		_vertice(st, b_fundo)
		_vertice(st, a_topo)
		_vertice(st, b_fundo)
		_vertice(st, a_fundo)
	# Junta os vértices repetidos do leque e do alto da saia: uma malha só, sem costura interna.
	st.index()
	_malha = st.commit()
	return _malha


# --- apoio ------------------------------------------------------------------

func _limpar() -> void:
	# Sem grade não existe casa para pintar: a camada some e a contagem volta a zero.
	_contagem = {"desconhecida": 0, "explorada": 0, "visivel": 0}
	if _no == null:
		return
	_no.multimesh = null
	_no.visible = false


func _canto(m: int, raio: float) -> Vector3:
	# Mesma matemática de _corner em scripts/hex_grid.gd: canto a cada 60 graus, começando em
	# -30, para casar com o topo pontudo do hexágono da casa.
	var angulo := deg_to_rad(60.0 * float(m) - 30.0)
	return Vector3(cos(angulo) * raio, 0.0, sin(angulo) * raio)


func _vertice(st: SurfaceTool, posicao: Vector3) -> void:
	# Normal para cima e cor branca, o neutro da multiplicação: a tinta de verdade chega pela
	# cor da instância do MultiMesh.
	st.set_normal(Vector3.UP)
	st.set_color(Color(1, 1, 1))
	st.add_vertex(posicao)
