extends RefCounted
# Névoa de guerra no estilo do Civ V: a casa que o jogador nunca viu fica tapada por um hexágono
# chapado e opaco, e a casa já vista que saiu de visão continua escurecida por multiplicação.
#
# Três estados de casa, como em docs/estudio/28-contrato-fase-15.md, seção 4: casa em visão não
# leva tinta, casa explorada fica escurecida e casa desconhecida fica coberta. Contrato desta
# rodada:
#
# - casa desconhecida: hexágono PLANO, opaco, sem luz e sem relevo nenhum atrás. O plano pousa
#   acima de tudo que a casa pode ter (tampo, bisel e cume da serra), então nada da casa
#   atravessa a tinta. A leitura do mosaico fica por conta do anel de contorno mais claro, que
#   viaja na cor do vértice, e de uma variação pequena de tom por casa, que viaja na cor da
#   instância.
# - casa explorada fora de visão: continua multiplicando a cor do terreno, com o mesmo material
#   de antes, para o relevo que o jogador já conhece continuar legível.
#
# A parte pura (cor_da_casa, jitter_da_casa) não toca em nó de cena e roda no headless. A parte 3D
# é um controlador, do mesmo jeito de scripts/fronteira3d.gd: construir(pai, grade) cria os nós
# filhos de pai e atualizar(grade, visivel, explorado) reconstrói as duas MultiMesh de uma vez,
# quando a visão muda. O controlador não é nó de cena, então quem usa instancia com NEVOA.new() e
# guarda a referência.
#
# Por que duas MultiMesh e não uma: um MultiMeshInstance3D desenha com um material só, e as duas
# tintas pedem misturas diferentes. A de cobertura é opaca e chapada, para apagar a casa; a de
# memória é multiplicação, para escurecer o terreno sem escondê-lo.

const TERRENO := preload("res://scripts/hex_grid.gd")

const R := 1.0
# Raio da casa. O hexágono da tinta fecha exatamente neste raio: o tampo encosta no da vizinha sem
# sobreposição, e cada pixel da emenda é pintado uma vez só pela regra de preenchimento.
const RAIO_DA_CASA := R
# Onde o corpo chapado termina e o anel de contorno começa. O anel é a única coisa que separa uma
# casa coberta da vizinha, então ele mora na borda: 1,5 % do raio, uns 1,3 pixel no zoom de perto.
const RAIO_DO_MIOLO := R * 0.985
# A sobra que a saia tinha no fundo morreu com a saia. O plano chapado fecha no raio exato da casa,
# então a sobra vale 1,0 e a tinta não avança para dentro da vizinha. O nome fica porque é o
# múltiplo que a prova de cena lê, e ele agora diz o contrário do que dizia: não há sobra nenhuma.
const SOBRA := 1.0
# Folga da tinta acima do ponto mais alto da casa. A conta fecha com as constantes do terreno, e
# não com um número escolhido aqui: o ponto mais alto de qualquer casa é o ápice do cume de uma
# serra, que sobe CUME_ALTO sobre o miolo do tampo, e o miolo sobe BISEL_ALTURA sobre o nível da
# casa. A neve entra na conta valendo zero, porque ela é cor de vértice e não geometria (ver
# scripts/hex_grid.gd: NEVE não desloca nenhum vértice). DESLOCAMENTO_Y é a margem para o plano
# não brigar com o ápice no mesmo pixel.
const SOBRA_DA_NEVE := 0.0
const DESLOCAMENTO_Y := 0.06
const ALTURA_DA_TINTA := TERRENO.BISEL_ALTURA + TERRENO.CUME_ALTO + SOBRA_DA_NEVE + DESLOCAMENTO_Y
# Abaixo disto o plano da tinta cortaria o miolo do tampo e não sobraria tinta no anel do bisel.
#
# O plano sobe ALTURA_DA_TINTA e a câmera olha de cima e do norte, então um plano levantado aparece
# no quadro deslocado para o norte. Para ele pousar de novo sobre a própria casa, e não sobre a
# vizinha de cima, o plano avança para o sul (z positivo) no mesmo tanto em que a altura o desloca:
# é a cotangente da inclinação da câmera fixa, a mesma de scripts/camera_rig.gd (pitch_deg = 52).
# Sem este avanço a tinta cobria só a faixa norte da casa e a faixa sul ficava com a parede do
# degrau e a borda do relevo à mostra, que era o vazamento medido em build/.
const INCLINACAO_DA_CAMERA := 52.0
const AVANCO_DO_PLANO := ALTURA_DA_TINTA / tan(deg_to_rad(INCLINACAO_DA_CAMERA))

# A cor viaja em luz linear, direto no albedo, porque a tinta de cobertura não recebe sol: o que
# chega ao quadro é o valor do albedo. Medido em build/sonda_tonemap.gd com o ambiente da partida:
# o quadro guarda 255 * luz linear, então 1,5 % de luz vira pixel 4 de 255 e continua sendo a
# mancha mais escura do mapa, como a tinta de antes (que media 5). Subir isto clareia a cobertura
# e traz de volta o relevo, que é o defeito que a rodada corrige.
const COR_DESCONHECIDA := Color(0.015, 0.0165, 0.0195)
# O anel é o mesmo tom multiplicado. Em 4 de 255 um anel de 1,6 ficaria em 6 e não se leria: com
# 2,6 ele mede 12, que é a diferença que faz o mosaico aparecer sem clarear o corpo da tinta.
const FATOR_DO_ANEL := 2.6
const COR_DO_ANEL := Color(0.039, 0.0429, 0.0507)
# 62 %: lê-se o terreno, mas o relevo não compete com o que está em visão.
const COR_EXPLORADA := Color(0.62, 0.64, 0.68)
# Variação de tom por casa coberta, em fração do próprio tom. Sem ela o mapa coberto era uma chapa
# única; com ela cada casa sai um pouco diferente da vizinha. Como o tom é escuro, 2 % mexem menos
# de um nível de 255: o que faz o mosaico ler é o anel, e o jitter só tira a uniformidade perfeita.
const JITTER_MAXIMO := 0.02

var _no: MultiMeshInstance3D
var _no_explorada: MultiMeshInstance3D
var _material: StandardMaterial3D
var _material_explorada: StandardMaterial3D
var _malha: ArrayMesh
var _malha_explorada: ArrayMesh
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


static func jitter_da_casa(p: Vector2i) -> float:
	# Tom da casa coberta, em fração do tom do corpo: sai de uma conta com as coordenadas, sem
	# estado e sem sorteio, então a mesma casa devolve sempre o mesmo tom em qualquer execução. É
	# o que a cor da instância do MultiMesh carrega, e ela multiplica a cor do vértice.
	var n := (p.x * 73856093) ^ (p.y * 19349663)
	n = (n ^ (n >> 13)) * 1274126177
	n = n ^ (n >> 16)
	var fracao := float(n & 0xffff) / 65535.0
	return (fracao * 2.0 - 1.0) * JITTER_MAXIMO


static func tom_da_casa(p: Vector2i) -> Color:
	# A cor da instância: um cinza em volta do branco, que multiplica a cor do vértice sem mudar a
	# matiz nem o alfa. Alfa 1,0 porque a tinta de cobertura é opaca.
	var j := 1.0 + jitter_da_casa(p)
	return Color(j, j, j, 1.0)


# --- parte 3D ---------------------------------------------------------------

func construir(pai: Node3D, grade) -> void:
	# Cria os dois MultiMeshInstance3D filhos de pai, cada um com o material dele. Chamar de novo
	# não duplica nó: o que já existe é reaproveitado, e só muda de pai se o pai pedido for outro.
	_grade = grade
	if _no == null:
		_no = MultiMeshInstance3D.new()
		_no.name = "Nevoa"
		# Tinta chapada por cima do terreno não projeta sombra.
		_no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if _no_explorada == null:
		_no_explorada = MultiMeshInstance3D.new()
		_no_explorada.name = "NevoaExplorada"
		_no_explorada.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_no.material_override = material()
	_no_explorada.material_override = material_da_explorada()
	if pai == null:
		return
	for no in [_no, _no_explorada]:
		if no.get_parent() != pai:
			if no.get_parent() != null:
				no.get_parent().remove_child(no)
			pai.add_child(no)


func atualizar(grade, visivel: Dictionary, explorado: Dictionary) -> void:
	# Reconstrói as duas MultiMesh de uma vez: uma instância por casa da grade que não está em
	# visão, na camada do estado dela. A contagem por tinta sai da mesma varredura, então ela
	# nunca discorda do que foi desenhado.
	if grade == null:
		grade = _grade
	if grade == null:
		_limpar()
		return
	_grade = grade

	var desconhecidas: Array[Vector2i] = []
	var exploradas: Array[Vector2i] = []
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
				exploradas.append(p)
			else:
				contagem["desconhecida"] += 1
				desconhecidas.append(p)
	_contagem = contagem
	if _no == null and _no_explorada == null:
		# Sem nó montado a contagem ainda sai: é o que deixa a prova headless medir a tinta
		# sem abrir cena.
		return
	_montar(_no, malha_do_hex(), desconhecidas, true)
	_montar(_no_explorada, malha_da_explorada(), exploradas, false)


func origem_da_casa(grade, p: Vector2i) -> Vector3:
	# Onde o plano da tinta de cobertura pousa. É a mesma altura para toda casa desconhecida, de
	# propósito: um plano só acima do pior relevo do mapa vale para a planície e para a serra, e
	# não existe mais conta por casa para o fundo da tinta. O avanço para o sul é o mesmo para toda
	# casa e existe para o plano coberto cair sobre a projeção da própria casa, e não sobre a
	# vizinha de cima (ver AVANCO_DO_PLANO).
	var centro := Vector3.ZERO
	if grade != null and grade.has_method("tile_to_world"):
		centro = grade.tile_to_world(p.x, p.y)
	return Vector3(centro.x, altura_da_casa(grade, p), centro.z + AVANCO_DO_PLANO)


func altura_da_casa(grade, p: Vector2i) -> float:
	# Altura do plano da tinta acima do zero do mapa. Sai do tampo da casa mais a soma de
	# constantes do terreno em ALTURA_DA_TINTA.
	return _tampo(grade, p) + ALTURA_DA_TINTA


func origem_da_explorada(grade, p: Vector2i) -> Vector3:
	# A camada da memória não é chapada nem opaca: ela multiplica o terreno que já era conhecido,
	# então o plano pousa logo acima do relevo da própria casa, como antes, e o relevo continua
	# desenhando por baixo dela.
	var centro := Vector3.ZERO
	if grade != null and grade.has_method("tile_to_world"):
		centro = grade.tile_to_world(p.x, p.y)
	return Vector3(centro.x, altura_da_explorada(grade, p), centro.z)


func altura_da_explorada(grade, p: Vector2i) -> float:
	# Tampo mais relevo da casa mais a folga: mesmo plano de antes, agora sem a saia que descia
	# pela parede do degrau (a parede continua à vista, multiplicada pelo plano da casa vizinha e
	# pelo dela mesma quando a parede pertence a ela).
	var relevo := 0.0
	if grade != null and grade.has_method("altura_do_relevo"):
		relevo = float(grade.altura_do_relevo(p))
	return _tampo(grade, p) + relevo + DESLOCAMENTO_Y


func contar_por_tinta() -> Dictionary:
	# Contagem da última atualizar: casa da grade em visão, casa explorada fora de visão e casa
	# nunca vista. Antes da primeira atualizar as três saem zeradas.
	return _contagem.duplicate()


func material() -> StandardMaterial3D:
	# Material da tinta de cobertura: opaco, sem luz e com mistura comum. Opaco é o que resolve o
	# defeito: o que está atrás do plano não aparece mais, então o cume da serra não pode mais
	# atravessar a névoa como uma cúpula cinza. A cor de cada casa chega pela cor da instância e a
	# separação entre corpo e anel chega pela cor do vértice.
	if _material == null:
		_material = StandardMaterial3D.new()
		_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_material.vertex_color_use_as_albedo = true
		_material.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
		_material.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
		_material.albedo_color = Color.WHITE
		# Sem descarte de face: a camada precisa valer vista de qualquer ângulo da câmera.
		_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _material


func material_da_explorada() -> StandardMaterial3D:
	# Material da memória: multiplica a cor do terreno, com alfa, como a tinta de antes.
	if _material_explorada == null:
		_material_explorada = StandardMaterial3D.new()
		_material_explorada.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_material_explorada.vertex_color_use_as_albedo = true
		_material_explorada.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_material_explorada.blend_mode = BaseMaterial3D.BLEND_MODE_MUL
		_material_explorada.albedo_color = Color.WHITE
		_material_explorada.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _material_explorada


func malha_do_hex() -> ArrayMesh:
	# Hexágono plano da tinta de cobertura, sem nada abaixo do plano: leque de seis triângulos do
	# centro até RAIO_DO_MIOLO, mais um anel de doze triângulos de RAIO_DO_MIOLO até RAIO_DA_CASA.
	# A matemática de canto é a mesma de scripts/hex_grid.gd (canto m em 60 * m - 30 graus).
	#
	# A cor sai no vértice: o corpo leva COR_DESCONHECIDA e o anel leva COR_DO_ANEL. O anel tem
	# vértice na mesma posição do canto do corpo com cor diferente, e é por isso que ele não se
	# junta no index(): são dois anéis de cor, e não uma emenda.
	if _malha != null:
		return _malha
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for m in range(6):
		_vertice(st, Vector3.ZERO, COR_DESCONHECIDA)
		_vertice(st, _canto(m, RAIO_DO_MIOLO), COR_DESCONHECIDA)
		_vertice(st, _canto(m + 1, RAIO_DO_MIOLO), COR_DESCONHECIDA)
	for m in range(6):
		var a_miolo := _canto(m, RAIO_DO_MIOLO)
		var b_miolo := _canto(m + 1, RAIO_DO_MIOLO)
		var a_borda := _canto(m, RAIO_DA_CASA)
		var b_borda := _canto(m + 1, RAIO_DA_CASA)
		_vertice(st, a_miolo, COR_DO_ANEL)
		_vertice(st, b_miolo, COR_DO_ANEL)
		_vertice(st, b_borda, COR_DO_ANEL)
		_vertice(st, a_miolo, COR_DO_ANEL)
		_vertice(st, b_borda, COR_DO_ANEL)
		_vertice(st, a_borda, COR_DO_ANEL)
	st.index()
	_malha = st.commit()
	return _malha


func malha_da_explorada() -> ArrayMesh:
	# Hexágono plano da memória: leque de seis triângulos, sem anel e sem vértice abaixo do plano.
	# A cor do vértice é a tinta de memória, e a cor da instância multiplica por branco.
	if _malha_explorada != null:
		return _malha_explorada
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for m in range(6):
		_vertice(st, Vector3.ZERO, COR_EXPLORADA)
		_vertice(st, _canto(m, RAIO_DA_CASA), COR_EXPLORADA)
		_vertice(st, _canto(m + 1, RAIO_DA_CASA), COR_EXPLORADA)
	st.index()
	_malha_explorada = st.commit()
	return _malha_explorada


# --- apoio ------------------------------------------------------------------

func _montar(no: MultiMeshInstance3D, malha: ArrayMesh, casas: Array[Vector2i],
		com_jitter: bool) -> void:
	# Uma MultiMesh por camada, com uma instância por casa da lista. Casa em visão não entra em
	# lista nenhuma, então ela não recebe tinta.
	if no == null:
		return
	if casas.is_empty():
		no.multimesh = null
		no.visible = false
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = malha
	mm.instance_count = casas.size()
	for i in range(casas.size()):
		var p: Vector2i = casas[i]
		var origem := origem_da_casa(_grade, p) if com_jitter else origem_da_explorada(_grade, p)
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, origem))
		mm.set_instance_color(i, tom_da_casa(p) if com_jitter else Color.WHITE)
	no.multimesh = mm
	no.visible = true


func _limpar() -> void:
	# Sem grade não existe casa para pintar: as duas camadas somem e a contagem volta a zero.
	_contagem = {"desconhecida": 0, "explorada": 0, "visivel": 0}
	for no in [_no, _no_explorada]:
		if no == null:
			continue
		no.multimesh = null
		no.visible = false


func _tampo(grade, p: Vector2i) -> float:
	if grade != null and grade.has_method("tile_top"):
		return float(grade.tile_top(p))
	return 0.0


func _canto(m: int, raio: float) -> Vector3:
	# Mesma matemática de _corner em scripts/hex_grid.gd: canto a cada 60 graus, começando em
	# -30, para casar com o topo pontudo do hexágono da casa.
	var angulo := deg_to_rad(60.0 * float(m) - 30.0)
	return Vector3(cos(angulo) * raio, 0.0, sin(angulo) * raio)


func _vertice(st: SurfaceTool, posicao: Vector3, cor: Color) -> void:
	# Normal para cima, mesmo sem luz no material, e a cor da peça: corpo ou anel na cobertura,
	# tinta de memória no hexágono da explorada.
	st.set_normal(Vector3.UP)
	st.set_color(cor)
	st.add_vertex(posicao)
