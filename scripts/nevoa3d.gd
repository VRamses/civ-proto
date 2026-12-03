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
# 3 % de sobra no raio da malha: sem ela o encontro entre dois hexágonos da névoa abre um
# risco claro, da cor do terreno, e a camada parece furada.
const SOBRA := 1.03
# Fica acima do tampo e abaixo do marcador de seleção. O topo da casa já é o bisel, então o
# 0.03 é a única folga entre a tinta e o terreno.
const DESLOCAMENTO_Y := 0.03

# As duas tintas entram como fração de luz, direto, sem srgb_to_linear como em
# scripts/hex_grid.gd e scripts/fronteira3d.gd: com BLEND_MODE_MUL o valor multiplica a luz
# que já está no buffer, e o contrato pede 10 % e 62 % da luz, não um tom sRGB a reproduzir.
# 10 %: a casa some sem virar preto absoluto.
const COR_DESCONHECIDA := Color(0.10, 0.11, 0.13)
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
		var centro: Vector3 = grade.tile_to_world(p.x, p.y)
		# Translação pura: a casa já é desenhada no plano XZ e o raio com a sobra já está na
		# malha, então escala e giro aqui seriam conta repetida.
		var origem := Vector3(centro.x, float(grade.tile_top(p)) + DESLOCAMENTO_Y, centro.z)
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, origem))
		mm.set_instance_color(i, cor_da_casa(explorado.has(p), visivel.has(p)))
	_no.multimesh = mm
	_no.visible = not casas.is_empty()


func contar_por_tinta() -> Dictionary:
	# Contagem da última atualizar: casa da grade em visão, casa explorada fora de visão e casa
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
	# Hexágono cheio apoiado no plano XZ: leque de seis triângulos do centro para os cantos,
	# com a mesma matemática de canto de scripts/hex_grid.gd (canto m em 60 * m - 30 graus,
	# topo pontudo) e raio R * SOBRA, um pouco maior que o da casa.
	if _malha != null:
		return _malha
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var raio := R * SOBRA
	for m in range(6):
		_vertice(st, Vector3.ZERO)
		_vertice(st, _canto(m, raio))
		_vertice(st, _canto(m + 1, raio))
	# Junta os vértices repetidos do leque: sete vértices e seis triângulos numa malha só.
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
