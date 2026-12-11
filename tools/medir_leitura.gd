extends SceneTree
# Mede, na camera de verdade do jogo, se a base de posse e de classe se le a 40 px: a area de cada
# forma de classe em px quadrados, o quanto disso sobra visivel fora da silueta do corpo, a
# distancia de Jaccard entre todo par de classes, a mesma conta com a peca girada de 15 em 15 graus
# ate 90, e a distancia de cor CIE76 entre os seis donos.
#
# A area que as provas de forma, de par e de giro cobram e a da PEGADA: so as faces de tampo, normal
# para cima, que e o desenho que se le no chao. O aro de 0.018 do prato e parede 3D vista de lado, e a
# faixa dele que sobra acima da silhueta encurta quando a peca gira, entao ele mexeria na conta de area
# e na de Jaccard sem a marca de chao ter mudado. O aro nao some por isso: a tabela imprime a area da
# malha inteira e a da pegada lado a lado, com o custo do aro em coluna propria, so como informacao.
#
# Roda na janela de verdade, em 1600x900, que e a base do projeto: a ferramenta calibra a distancia
# da camera ate o guerreiro medir ALVO_PX de altura na tela, e mede o resto nessa mesma distancia.
#   Godot_v4.7.2-stable_win64_console.exe --path . --script tools/medir_leitura.gd
#
# A projecao e a do camera_rig.gd de verdade (mesma inclinacao, mesmo fov, mesmo unproject_position),
# e a peca entra na escala que a vista usa (ESCALA_DA_UNIDADE, lida de main.gd). Cada forma e
# rasterizada a partir das faces que a malha emite, com AMOSTRAS x AMOSTRAS amostras por pixel.
# Salva a folha das formas em build/leitura_marcas.png, uma linha por classe e uma coluna por giro.
#
# Sobre o giro: a base e centrada e gira junto com a peca, entao o que a leitura cobra nao e que a
# forma volte a ser ela mesma em qualquer angulo, e sim que forma nenhuma vire a forma de outra
# classe em angulo nenhum. Das sete, so o corpo e o anel naval tem simetria continua; o aereo tem
# seis pontas, a distancia quatro, o montado e o civil duas e o cerco tres, e e por isso que a
# tabela de giro imprime a leitura propria de cada uma sem cobrar simetria que o desenho nao tem.
#
# O que a ferramenta NAO mede, para nao inventar numero:
# - luz e tonemap: a distancia de cor e a do albedo do tampo do prato (a cor que o material recebe),
#   nao o pixel que sai na tela;
# - oclusao exata: a area visivel e a cobertura do prato menos a cobertura da silueta projetada do
#   corpo, amostra por amostra, sem z-buffer, e na peca aerea o corpo flutua 0.20 acima do prato;
# - a sombra da peca aerea: ela e outro material e fica de fora desta conta;
# - diferenca de cor menor que o degrau do vertice: a cor volta da malha em 8 bits por canal, entao a
#   prova do tampo aceita ate 1/255 por canal e imprime o pior desvio medido em vez de exigir conta
#   exata que a malha nao devolve;
# - o aro dentro das provas de forma e de giro: ele e parede 3D vista de lado e muda de comprimento
#   visivel conforme a peca gira, entao fica fora da conta e aparece no log como informacao, com a
#   area da malha inteira ao lado da pegada e o custo dele em coluna propria.
#
# Sai com codigo 1 se qualquer limite estourar.

const Modelos := preload("res://scripts/modelos3d.gd")
const Rig := preload("res://scripts/camera_rig.gd")

const PASTA := "res://build/"
const NOME_DA_FOLHA := "leitura_marcas.png"
const RESOLUCAO := Vector2i(1600, 900)
# Altura de referencia da peca na tela, em px: e a escala em que o dono olha o mapa.
const ALVO_PX := 40.0
const TOLERANCIA_DA_CALIBRACAO := 0.5
# Piso do quadro medido em volta da peca e amostras por lado do pixel. O lado do quadro e calculado
# em runtime a partir da forma mais larga, entao ele nunca corta a base; QUADRO_PX e o piso, e
# LADO_DO_GRADE existe para provar que a grade declarada fecha com o quadro e as amostras.
const QUADRO_PX := 96.0
const AMOSTRAS := 4
const LADO_DO_GRADE := 96 * 4
# A normal que separa tampo de parede, e a mesma conta de _cor_do_topo: a faixa de altura nao serve
# porque a parede do prato tem vertice na altura do tampo. O tampo do prato e chato, entao a normal
# dele e (0, 1, 0) exata e a parede fica em y = 0; 0.7 e a folga para nao depender de normal normalizada.
const NORMAL_DO_TAMPO := 0.7
const GIROS := [0.0, 15.0, 30.0, 45.0, 60.0, 75.0, 90.0]
# Limites de aceitacao. A area da forma tem piso porque base menor que isso some a 40 px; a
# distancia de Jaccard minima entre classes e o que garante que a forma de uma nao se le como a da
# outra; a variacao de area sob giro garante que girar a peca nao encolhe nem incha a base; a
# distancia de cor minima entre donos e o que garante que o dono se separa do vizinho.
const AREA_MINIMA_PX := 400.0
const DISTANCIA_MINIMA_DE_JACCARD := 0.25
const VARIACAO_DE_AREA_GIRADA := 0.02
const DELTA_E_MINIMO := 20.0
const TOLERANCIA_DE_ALTURA := 0.01
# A cor do vertice nao volta da malha igual ao produto exato: o vertice guarda a cor em 8 bits por
# canal, entao um valor pedido de 0.261 pode voltar ate um degrau de 1/255 longe. A prova do tampo do
# prato compara canal por canal dentro desse degrau e imprime o pior desvio medido: arredondamento de
# 8 bits fica na casa de 0.002, e fator de tampo faltando erra 0.08, quarenta vezes a folga.
const TOLERANCIA_DA_COR_DA_MALHA := 1.0 / 255.0
# Contrato da suite: nove provas de ambiente, de calibracao e da tabela medida (a grade, o main.gd, a
# escala, a janela, a camera, o fov, a calibracao, a area e a sobra visivel), vinte e uma de par de
# classe, duas do giro, duas do dono, uma de altura, uma de teto, uma do sentido de giro do prato e
# uma da folha: 38 no total.
const TOTAL_ESPERADO := 38

# Uma peca real por forma de classe: a forma e da classe, mas a medicao le o prato que a malha da
# peca realmente emitiu, e nao o contorno que a tabela promete.
const PECAS := [
	["guerreiro", "corpo"],
	["arqueiro", "distancia"],
	["montado", "montado"],
	["cerco", "cerco"],
	["galera", "naval"],
	["aereo", "aereo"],
	["civil", "civil"],
]

var provas := 0
var falhas := 0
var modelos = Modelos.new()
var rig: Node3D = null
var cam: Camera3D = null
var escala_da_peca := 1.0
var donos: Array = []
var distancia_calibrada := 0.0
var centro_da_tela := Vector2.ZERO
var lado_do_quadro := 1
var amostras_do_lado := LADO_DO_GRADE


func _initialize() -> void:
	# A janela precisa do primeiro quadro para ter viewport e camera de verdade.
	_rodar.call_deferred()


func _rodar() -> void:
	await process_frame
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(RESOLUCAO)
	for i in range(6):
		await process_frame
	print("== medicao da leitura das bases ==")
	_ok(LADO_DO_GRADE == int(QUADRO_PX) * AMOSTRAS,
		"a grade declarada e a do quadro de %.0f px por %d amostras (%.0f x %.0f)" % [
			QUADRO_PX, AMOSTRAS, float(LADO_DO_GRADE), float(AMOSTRAS)])
	var leu := _ler_as_constantes_da_vista()
	_ok(leu, "main.gd entregou a escala da peca e os seis donos para a medicao")
	if not leu:
		_finalizar()
		return
	_ok(donos.size() == 6 and escala_da_peca > 0.0,
		"a medicao usa a escala da vista e os seis donos dela (%.2f, %d donos)" % [
			escala_da_peca, donos.size()])
	var janela := DisplayServer.window_get_size()
	_ok(janela == RESOLUCAO,
		"a janela esta em %dx%d, que e a base do projeto (mediu %dx%d)" % [
			RESOLUCAO.x, RESOLUCAO.y, janela.x, janela.y])
	var montou: bool = await _montar_a_camera()
	_ok(montou, "a camera_rig entregou a Camera3D para a medicao")
	if not montou:
		_finalizar()
		return
	_ok(absf(cam.fov - Rig.FOV_BASE) <= 0.01,
		"o enquadramento em 16 por 9 devolve o fov da base, de %.0f graus (mediu %.2f)" % [
			Rig.FOV_BASE, cam.fov])
	distancia_calibrada = await _calibrar()
	var altura_da_referencia := _altura_em_px(String(PECAS[0][0]))
	print("calibracao: %s mede %.2f px de altura com a camera a %.2f de distancia" % [
		String(PECAS[0][0]), altura_da_referencia, distancia_calibrada])
	_ok(absf(altura_da_referencia - ALVO_PX) <= TOLERANCIA_DA_CALIBRACAO,
		"a peca de referencia mede %.1f px com erro de no maximo %.1f px (mediu %.2f)" % [
			ALVO_PX, TOLERANCIA_DA_CALIBRACAO, altura_da_referencia])
	_medir_o_quadro()
	var pratos := {}
	var malhas := {}
	var corpos := {}
	for linha in range(PECAS.size()):
		var peca := String(PECAS[linha][0])
		var dono: Color = donos[linha % donos.size()]
		# A rasterizacao e a parte cara: uma linha por peca para o console mostrar que anda.
		print("medindo %s nos %d giros" % [peca, GIROS.size()])
		corpos[peca] = _mascara(_faces_da_malha(modelos.malha_do_corpo(peca, dono)), 0.0)
		var malha := modelos.malha_da_base(peca, dono)
		var pegada := _faces_da_malha(malha, true)
		# A malha inteira so entra no log, a giro 0: a prova de giro cobra a pegada, que e o desenho
		# que se le no chao, e nao a parede do aro, que some conforme a peca gira.
		malhas[peca] = _mascara(_faces_da_malha(malha), 0.0)
		for giro in GIROS:
			pratos["%s|%.0f" % [peca, float(giro)]] = _mascara(pegada, float(giro))
	print("")
	print("classe     peca       dono      pegada_px2  malha_px2  aro_px2  visivel_px2  tri_prato  tri_peca  teto  altura")
	var areas := {}
	var visiveis := {}
	var aro_min := 1000000.0
	var aro_max := 0.0
	var pequenas: Array = []
	for linha in range(PECAS.size()):
		var peca := String(PECAS[linha][0])
		var marca := String(PECAS[linha][1])
		var dono: Color = donos[linha % donos.size()]
		var prato: PackedByteArray = pratos["%s|0" % peca]
		var corpo: PackedByteArray = corpos[peca]
		var malha_inteira: PackedByteArray = malhas[peca]
		var area := _area(prato)
		var inteira := _area(malha_inteira)
		var aro := inteira - area
		aro_min = minf(aro_min, aro)
		aro_max = maxf(aro_max, aro)
		var visivel := 0.0
		for i in range(prato.size()):
			var sobra := int(prato[i]) - int(corpo[i])
			if sobra > 0:
				visivel += float(sobra)
		visivel = visivel / float(AMOSTRAS * AMOSTRAS)
		areas[marca] = area
		visiveis[marca] = visivel
		if area < AREA_MINIMA_PX:
			pequenas.append("%s=%.1f" % [marca, area])
		print("%-10s %-10s %-8s %11.1f %10.1f %8.1f %12.1f %10d %9d %5d  %.3f" % [
			marca, peca, dono.to_html(false), area, inteira, aro, visivel,
			modelos.triangulos_da_base(peca, dono), modelos.triangulos_do_corpo(peca),
			Modelos.teto_da_peca(peca), modelos.altura(peca)])
	print("aro do prato (malha inteira menos pegada): de %.1f a %.1f px2, so informacao, fora das provas de forma e de giro" % [
		aro_min, aro_max])
	_ok(pequenas.is_empty(),
		"toda forma de classe cobre pelo menos %.0f px de pegada a 40 px%s" % [AREA_MINIMA_PX, _lista(pequenas)])
	var escondidas: Array = []
	for marca in visiveis:
		if float(visiveis[marca]) <= 0.0:
			escondidas.append(String(marca))
	_ok(escondidas.is_empty(),
		"algo do prato fica visivel fora da silueta do corpo em toda classe%s" % _lista(escondidas))
	_conferir_pares(pratos)
	_conferir_giro(pratos, areas)
	_conferir_donos()
	_conferir_altura()
	_conferir_teto()
	_conferir_sentido_do_prato()
	_conferir_folha(pratos)
	_finalizar()


func _ok(condicao: bool, texto: String) -> void:
	provas += 1
	if condicao:
		return
	falhas += 1
	print("FALHA: " + texto)


func _lista(itens: Array) -> String:
	if itens.is_empty():
		return ""
	var partes: Array = []
	for item in itens:
		partes.append(String(item))
	return " (" + ", ".join(partes) + ")"


func _finalizar() -> void:
	print("")
	if provas != TOTAL_ESPERADO:
		print("FALHOU: LEITURA: contou %d provas, esperava %d" % [provas, TOTAL_ESPERADO])
		falhas += 1
	print("provas: %d | falhas: %d" % [provas, falhas])
	if falhas > 0:
		print("MEDICAO DA LEITURA FALHOU")
		quit(1)
	else:
		print("MEDICAO DA LEITURA OK")
		quit(0)


# Le a escala da peca e os seis donos de main.gd: a conta do dono tem de ser a da vista, e nao uma
# copia que envelhece. O mapa de constantes do script e o unico jeito de ler const de fora sem
# instanciar a cena inteira.
func _ler_as_constantes_da_vista() -> bool:
	var script = load("res://scripts/main.gd")
	if script == null:
		print("leitura: main.gd nao carregou")
		return false
	var mapa: Dictionary = script.get_script_constant_map()
	var faltando: Array = []
	if not mapa.has("ESCALA_DA_UNIDADE"):
		faltando.append("ESCALA_DA_UNIDADE")
	if not mapa.has("CORES_DONO"):
		faltando.append("CORES_DONO")
	if not faltando.is_empty():
		print("leitura: main.gd sem %s" % _lista(faltando))
		return false
	escala_da_peca = float(mapa["ESCALA_DA_UNIDADE"])
	donos = mapa["CORES_DONO"]
	if donos.size() != 6:
		print("leitura: CORES_DONO com %d donos, esperava 6" % donos.size())
		return false
	print("constantes da vista: escala da peca %.2f, %d donos" % [escala_da_peca, donos.size()])
	return true


func _montar_a_camera() -> bool:
	rig = Rig.new()
	get_root().add_child(rig)
	rig.set("target", Vector3.ZERO)
	rig.set_distance(30.0)
	await process_frame
	await process_frame
	cam = rig.get("cam")
	if cam == null:
		print("leitura: camera_rig nao entregou a Camera3D")
		return false
	return true


# A camera fica a uma distancia que faz a peca de referencia medir ALVO_PX. A altura projetada e
# proporcional a 1/distancia, entao cada passo divide a distancia pela razao medida.
func _calibrar() -> float:
	var distancia := 30.0
	for passo in range(12):
		rig.set_distance(distancia)
		rig.set("yaw_deg", 0.0)
		await process_frame
		var altura := _altura_em_px(String(PECAS[0][0]))
		if altura <= 0.001:
			break
		if absf(altura - ALVO_PX) <= TOLERANCIA_DA_CALIBRACAO * 0.25:
			break
		distancia = clampf(distancia * altura / ALVO_PX,
			float(rig.get("min_distance")), float(rig.get("max_distance")))
	return float(rig.get("distance"))


func _altura_em_px(peca: String) -> float:
	var caixa := modelos.malha_do_corpo(peca, Color.WHITE).get_aabb()
	var centro := caixa.get_center()
	var baixo := Vector3(centro.x, caixa.position.y, centro.z) * escala_da_peca
	var cima := Vector3(centro.x, caixa.end.y, centro.z) * escala_da_peca
	return absf(cam.unproject_position(cima).y - cam.unproject_position(baixo).y)


# O quadro e um quadrado em px de tela, centrado no ponto do alvo, grande o bastante para a forma
# mais larga em qualquer giro. Todas as mascaras usam a mesma grade: e o que faz da Jaccard entre
# classes uma conta de px contra px, e nao de forma contra forma em escalas diferentes.
func _medir_o_quadro() -> void:
	centro_da_tela = cam.unproject_position(Vector3.ZERO)
	var maior := 0.0
	var menos_pontos := 0
	var mais_pontos := 0
	for linha in range(PECAS.size()):
		var peca := String(PECAS[linha][0])
		var contorno: PackedVector2Array = modelos.contorno_da_marca(modelos.marca_de(peca))
		if menos_pontos == 0 or contorno.size() < menos_pontos:
			menos_pontos = contorno.size()
		if contorno.size() > mais_pontos:
			mais_pontos = contorno.size()
		for giro in GIROS:
			for ponto in contorno:
				var na_tela := _na_tela(Vector3(ponto.x, 0.0, ponto.y), float(giro))
				maior = maxf(maior, absf(na_tela.x - centro_da_tela.x))
				maior = maxf(maior, absf(na_tela.y - centro_da_tela.y))
	var da_marca := maior
	maior = maxf(maior, QUADRO_PX * 0.5)
	lado_do_quadro = int(ceil(2.0 * maior)) + 2
	amostras_do_lado = lado_do_quadro * AMOSTRAS
	# O piso do quadro costuma ganhar e isso nao e defeito: a 40 px de altura de peca a marca mais
	# larga mede uns 31 px de meia-largura, menos que os 48 do piso. A linha abaixo e o que separa
	# "o piso ganhou porque a forma e pequena" de "o contorno voltou vazio" num log so.
	print("quadro: marca de %d a %d pontos, meia-largura %.1f px, lado %d px (%s)" % [
		menos_pontos, mais_pontos, da_marca, lado_do_quadro,
		"piso" if da_marca * 2.0 <= QUADRO_PX else "pela marca"])


func _na_tela(local: Vector3, giro: float) -> Vector2:
	var angulo := deg_to_rad(giro)
	var c := cos(angulo)
	var s := sin(angulo)
	var girado := Vector3(local.x * c + local.z * s, local.y, -local.x * s + local.z * c)
	return cam.unproject_position(girado * escala_da_peca)


# Faces da malha como ternos de posicao. Le o indice quando existe, senao anda tres a tres: a malha
# pintada pode vir indexada ou nao, e a medicao nao pode depender disso. Com so_tampo, so entra a face
# cujos tres vertices apontam para cima: e a pegada do prato, o desenho que se le no chao, sem o aro.
func _faces_da_malha(malha: ArrayMesh, so_tampo := false) -> Array:
	var faces: Array = []
	if malha == null or malha.get_surface_count() == 0:
		return faces
	var arrays := malha.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices = arrays[Mesh.ARRAY_INDEX]
	var normais = arrays[Mesh.ARRAY_NORMAL]
	var quantos := vertices.size()
	if indices != null:
		quantos = indices.size()
	# Malha sem normal nao tem pegada: devolver vazio faz a prova de area falhar em vez de medir a
	# malha inteira escondido.
	if so_tampo and (normais == null or normais.size() < vertices.size()):
		return faces
	var i := 0
	while i + 2 < quantos:
		var ia := i
		var ib := i + 1
		var ic := i + 2
		if indices != null:
			ia = indices[i]
			ib = indices[i + 1]
			ic = indices[i + 2]
		if so_tampo and (
				normais[ia].y <= NORMAL_DO_TAMPO
				or normais[ib].y <= NORMAL_DO_TAMPO
				or normais[ic].y <= NORMAL_DO_TAMPO):
			i += 3
			continue
		faces.append([vertices[ia], vertices[ib], vertices[ic]])
		i += 3
	return faces


# Mascara de cobertura: um byte por px do quadro, com quantas das AMOSTRAS x AMOSTRAS amostras do px
# caem dentro de alguma face. Contar amostra em vez de pintar triangulo inteiro e o que deixa a area
# de uma forma fina (a barra do montado, a ponta do aereo) sair certa. A pegada vem das faces de tampo
# e a malha inteira inclui a parede do aro, que na tela e uma faixa de 0.9 px de altura.
func _mascara(faces: Array, giro: float) -> PackedByteArray:
	var mascara := PackedByteArray()
	mascara.resize(lado_do_quadro * lado_do_quadro)
	mascara.fill(0)
	var origem := centro_da_tela - Vector2(float(lado_do_quadro), float(lado_do_quadro)) * 0.5
	for face in faces:
		var a := _na_tela(face[0], giro) - origem
		var b := _na_tela(face[1], giro) - origem
		var c := _na_tela(face[2], giro) - origem
		if absf((b - a).cross(c - a)) < 0.000001:
			continue
		var y0 := maxi(0, int(floor(minf(a.y, minf(b.y, c.y)) * AMOSTRAS)))
		var y1 := mini(amostras_do_lado - 1, int(ceil(maxf(a.y, maxf(b.y, c.y)) * AMOSTRAS)))
		var x0 := maxi(0, int(floor(minf(a.x, minf(b.x, c.x)) * AMOSTRAS)))
		var x1 := mini(amostras_do_lado - 1, int(ceil(maxf(a.x, maxf(b.x, c.x)) * AMOSTRAS)))
		for y in range(y0, y1 + 1):
			var py := y / AMOSTRAS
			for x in range(x0, x1 + 1):
				var px := x / AMOSTRAS
				# A face esta em px do quadro, entao o ponto tambem tem de estar: a coluna x da
				# grade e o px x dividido por AMOSTRAS mais o centro da sub-amostra dentro do px.
				# Duas contas erradas moravam aqui e andavam juntas: dividir de novo por AMOSTRAS
				# comparava px com px sobre 4 e a mascara saia em zero, e usar o mesmo centro para
				# as 16 sub-amostras de um px amostrava um ponto so em vez de 16.
				var ponto := Vector2(
					float(px) + (float(x % AMOSTRAS) + 0.5) / float(AMOSTRAS),
					float(py) + (float(y % AMOSTRAS) + 0.5) / float(AMOSTRAS))
				var w0 := (b - a).cross(ponto - a)
				var w1 := (c - b).cross(ponto - b)
				var w2 := (a - c).cross(ponto - c)
				var dentro := (
					(w0 >= 0.0 and w1 >= 0.0 and w2 >= 0.0)
					or (w0 <= 0.0 and w1 <= 0.0 and w2 <= 0.0))
				if dentro:
					var indice := py * lado_do_quadro + px
					if indice >= 0 and indice < mascara.size():
						mascara[indice] = mascara[indice] + 1
	return mascara


func _area(mascara: PackedByteArray) -> float:
	var soma := 0
	for valor in mascara:
		soma += int(valor)
	return float(soma) / float(AMOSTRAS * AMOSTRAS)


# Distancia de Jaccard das duas formas: |A menos B| mais |B menos A| sobre |A uniao B|, na grade de px
# (a amostra conta como dentro a partir de metade do px). 0 e a mesma forma, 1 e nenhuma coincidencia.
func _distancia_de_jaccard(a: PackedByteArray, b: PackedByteArray) -> float:
	var uniao := 0
	var inter := 0
	var meio := (AMOSTRAS * AMOSTRAS) / 2
	for i in range(a.size()):
		var na := int(a[i]) >= meio
		var nb := int(b[i]) >= meio
		if na or nb:
			uniao += 1
			if na and nb:
				inter += 1
	if uniao == 0:
		return 0.0
	return 1.0 - float(inter) / float(uniao)


# Todo par de classes tem de ficar acima do limite de Jaccard, e a forma comparada e a pegada: o aro
# nao entra, porque ele e parede 3D e nao desenho de chao.
func _conferir_pares(pratos: Dictionary) -> void:
	print("")
	print("pares de classe a 40 px, giro 0 (jaccard da pegada, limite %.2f):" % DISTANCIA_MINIMA_DE_JACCARD)
	var menor := 1.0
	var pior := ""
	for i in range(PECAS.size()):
		for j in range(i + 1, PECAS.size()):
			var marca_a := String(PECAS[i][1])
			var marca_b := String(PECAS[j][1])
			var peca_a := String(PECAS[i][0])
			var peca_b := String(PECAS[j][0])
			var distancia := _distancia_de_jaccard(
				pratos["%s|0" % peca_a], pratos["%s|0" % peca_b])
			print("%-10s x %-10s %.3f" % [marca_a, marca_b, distancia])
			if distancia < menor:
				menor = distancia
				pior = "%s x %s" % [marca_a, marca_b]
			_ok(distancia >= DISTANCIA_MINIMA_DE_JACCARD,
				"a forma de %s nao se le como a de %s a 40 px (distancia %.3f)" % [
					marca_a, marca_b, distancia])
	print("pior par: %s com %.3f" % [pior, menor])


# A peca gira de 15 em 15 graus porque a vista tem rotate_step pronto atras de uma flag. Duas contas:
# a leitura propria de cada forma em cada giro (informativa, com a simetria que cada desenho tem) e a
# separacao entre classes, que e o que a leitura cobra em qualquer angulo. As duas contas usam a pegada:
# a parede do aro muda de comprimento visivel com o giro sem a marca de chao mudar de tamanho.
func _conferir_giro(pratos: Dictionary, areas: Dictionary) -> void:
	print("")
	print("giro da peca (pegada):")
	var pior_par := 1.0
	var pior_par_onde := ""
	var pior_area := 0.0
	var pior_area_onde := ""
	for linha in range(PECAS.size()):
		var peca := String(PECAS[linha][0])
		var marca := String(PECAS[linha][1])
		var proprio := 1.0
		var onde := 0.0
		for giro in GIROS:
			var leitura := 1.0 - _distancia_de_jaccard(
				pratos["%s|0" % peca], pratos["%s|%.0f" % [peca, float(giro)]])
			if leitura < proprio:
				proprio = leitura
				onde = float(giro)
			var variacao := absf(_area(pratos["%s|%.0f" % [peca, float(giro)]]) - float(areas[marca]))
			variacao = variacao / maxf(float(areas[marca]), 1.0)
			if variacao > pior_area:
				pior_area = variacao
				pior_area_onde = "%s a %.0f graus" % [marca, float(giro)]
		print("%-10s leitura propria no pior giro %.3f (a %.0f graus)" % [marca, proprio, onde])
	for linha in range(PECAS.size()):
		for outra in range(linha + 1, PECAS.size()):
			var peca_a := String(PECAS[linha][0])
			var peca_b := String(PECAS[outra][0])
			var marca_a := String(PECAS[linha][1])
			var marca_b := String(PECAS[outra][1])
			for giro in GIROS:
				var distancia := _distancia_de_jaccard(
					pratos["%s|%.0f" % [peca_a, float(giro)]],
					pratos["%s|%.0f" % [peca_b, float(giro)]])
				if distancia < pior_par:
					pior_par = distancia
					pior_par_onde = "%s x %s a %.0f graus" % [marca_a, marca_b, float(giro)]
	print("pior separacao entre classes giradas: %.3f em %s" % [pior_par, pior_par_onde])
	print("pior variacao de area girada: %.2f%% em %s" % [100.0 * pior_area, pior_area_onde])
	_ok(pior_par >= DISTANCIA_MINIMA_DE_JACCARD,
		"em nenhum giro uma classe se le como outra: pior distancia %.3f em %s" % [
			pior_par, pior_par_onde])
	_ok(pior_area <= VARIACAO_DE_AREA_GIRADA,
		"girar a peca nao encolhe nem incha a base: pior variacao da area da pegada %.2f%%" % [
			100.0 * pior_area])


# A cor do tampo do prato e a do dono inteira com o fator de tampo, e a distancia entre os seis donos
# e a CIE76 do albedo: e a conta que diz se o dono se separa do vizinho a 40 px.
func _conferir_donos() -> void:
	print("")
	print("donos no tampo do prato (delta E CIE76 do albedo, limite %.0f):" % DELTA_E_MINIMO)
	var erradas: Array = []
	var menor := 1000.0
	var pior := ""
	var pior_desvio := 0.0
	var cores: Array = []
	for linha in range(PECAS.size()):
		var peca := String(PECAS[linha][0])
		var marca := String(PECAS[linha][1])
		cores.clear()
		for dono in donos:
			var cor := _cor_do_topo(modelos.malha_da_base(peca, dono))
			cores.append(cor)
			var desvio := _desvio_por_canal(cor, _esperado_do_tampo(dono))
			pior_desvio = maxf(pior_desvio, desvio)
			if desvio > TOLERANCIA_DA_COR_DA_MALHA:
				erradas.append("%s/%s=%.4f" % [marca, dono.to_html(false), desvio])
		for i in range(cores.size()):
			for j in range(i + 1, cores.size()):
				var delta := _delta_e(cores[i], cores[j])
				if delta < menor:
					menor = delta
					pior = "%s: dono %d contra dono %d" % [marca, i + 1, j + 1]
				if linha == 0:
					print("dono %d x dono %d %.1f" % [i + 1, j + 1, delta])
	print("pior par de donos: %s com %.1f" % [pior, menor])
	print("tampo do prato: pior desvio por canal %.4f de %.4f" % [pior_desvio, TOLERANCIA_DA_COR_DA_MALHA])
	_ok(erradas.is_empty(),
		"o tampo do prato sai na cor do dono com o fator de tampo da regra, dentro do degrau de 8 bits da malha%s" % _lista(erradas))
	_ok(menor >= DELTA_E_MINIMO,
		"os seis donos se separam no tampo do prato: pior delta E %.1f em %s" % [menor, pior])


func _cor_do_topo(malha: ArrayMesh) -> Color:
	# Media dos vertices de normal para cima, com o mesmo NORMAL_DO_TAMPO da pegada: a faixa de altura
	# nao serve, porque a parede do prato tem vertice na mesma altura do tampo.
	if malha.get_surface_count() == 0:
		return Color.BLACK
	var arrays := malha.surface_get_arrays(0)
	var normais: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var cores: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var soma := Vector3.ZERO
	var n := 0
	for i in range(mini(normais.size(), cores.size())):
		if normais[i].y <= NORMAL_DO_TAMPO:
			continue
		soma += Vector3(cores[i].r, cores[i].g, cores[i].b)
		n += 1
	if n == 0:
		return Color.BLACK
	soma = soma / float(n)
	return Color(soma.x, soma.y, soma.z)


func _delta_e(a: Color, b: Color) -> float:
	return _lab(a).distance_to(_lab(b))


func _esperado_do_tampo(dono: Color) -> Color:
	# A regra do modulo: a cor do dono inteira vezes o fator de tampo do corpo. O clamp existe porque
	# o fator passa de 1 e dono claro pode estourar o canal.
	return Color(
		minf(1.0, dono.r * Modelos.FATOR_DE_TOPO),
		minf(1.0, dono.g * Modelos.FATOR_DE_TOPO),
		minf(1.0, dono.b * Modelos.FATOR_DE_TOPO))


func _desvio_por_canal(a: Color, b: Color) -> float:
	# Maior diferenca por canal, e nao a soma dos tres: o arredondamento da cor do vertice vive em cada
	# canal, entao somar os canais so inflaria a folga sem medir nada a mais.
	return maxf(absf(a.r - b.r), maxf(absf(a.g - b.g), absf(a.b - b.b)))


func _lab(cor: Color) -> Vector3:
	# Albedo linear para XYZ com o branco D65 e dai para Lab. Sem luz e sem tonemap: e o espaco de
	# cor que o material recebe, o mesmo nos seis donos.
	var x := 0.4124 * cor.r + 0.3576 * cor.g + 0.1805 * cor.b
	var y := 0.2126 * cor.r + 0.7152 * cor.g + 0.0722 * cor.b
	var z := 0.0193 * cor.r + 0.1192 * cor.g + 0.9505 * cor.b
	var fx := _curva_do_lab(x / 0.95047)
	var fy := _curva_do_lab(y)
	var fz := _curva_do_lab(z / 1.08883)
	return Vector3(116.0 * fy - 16.0, 500.0 * (fx - fy), 200.0 * (fy - fz))


func _curva_do_lab(t: float) -> float:
	if t > 0.008856:
		return pow(t, 1.0 / 3.0)
	return 7.787 * t + 16.0 / 116.0


func _conferir_altura() -> void:
	# O prato entra na malha do jogo, mas nao pode mexer na altura que a doc publica: ele assenta no
	# chao, com o tampo bem abaixo da peca mais baixa.
	var desvios: Array = []
	for linha in range(PECAS.size()):
		var peca := String(PECAS[linha][0])
		var do_corpo := modelos.malha_do_corpo(peca, Color.WHITE).get_aabb().size.y
		var cheia := modelos.altura(peca)
		if do_corpo > 0.0001 and absf(cheia - do_corpo) / do_corpo > TOLERANCIA_DE_ALTURA:
			desvios.append("%s=%.4f/%.4f" % [peca, cheia, do_corpo])
	_ok(desvios.is_empty(),
		"o prato nao muda a altura da peca dentro de um por cento%s" % _lista(desvios))


func _conferir_teto() -> void:
	var estouradas: Array = []
	for linha in range(PECAS.size()):
		var peca := String(PECAS[linha][0])
		var total := modelos.triangulos(peca)
		var teto := Modelos.teto_da_peca(peca)
		if total > teto:
			estouradas.append("%s=%d/%d" % [peca, total, teto])
	_ok(estouradas.is_empty(),
		"com o prato toda peca medida continua no teto de triangulo%s" % _lista(estouradas))


# A parede do prato foi escrita com o par de triangulo invertido de proposito no anel de dentro, e o
# material_unico culla a face de tras: giro trocado e prato invisivel no mapa, sem erro nenhum no
# console. Esta prova le o sentido de giro que cada triangulo do prato realmente emitiu e cobra que
# ele concorde com a normal declarada no vertice, que e a conta que a camera de cima enxerga.
func _conferir_sentido_do_prato() -> void:
	var trocados: Array = []
	for linha in range(PECAS.size()):
		var peca := String(PECAS[linha][0])
		var dono: Color = donos[linha % donos.size()]
		var malha := modelos.malha_da_base(peca, dono)
		if malha.get_surface_count() == 0:
			trocados.append(peca + "=sem prato")
			continue
		var arrays := malha.surface_get_arrays(0)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normais: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var indices = arrays[Mesh.ARRAY_INDEX]
		var ordem := PackedInt32Array()
		var quantos := vertices.size()
		if indices != null:
			ordem = indices
			quantos = ordem.size()
		var i := 0
		while i + 2 < quantos:
			var ia := i
			var ib := i + 1
			var ic := i + 2
			if indices != null:
				ia = ordem[i]
				ib = ordem[i + 1]
				ic = ordem[i + 2]
			var geometrica := (vertices[ib] - vertices[ia]).cross(vertices[ic] - vertices[ia])
			if geometrica.length() < 0.0000001:
				trocados.append("%s=triangulo sem area" % peca)
			elif geometrica.dot(normais[ia]) <= 0.0:
				trocados.append("%s=giro contra a normal" % peca)
			i += 3
	_ok(trocados.is_empty(),
		"o giro de todo triangulo do prato concorda com a normal declarada%s" % _lista(trocados))


# A folha sai na escala medida, sem ampliar: uma linha por classe, uma coluna por giro, o px na cor
# do dono e o resto em quase preto. Ela desenha a pegada, que e a marca de chao; o aro nao entra na
# folha porque a folha e o desenho que se le, e nao um retrato da malha. E o artefato que o relatorio
# mostra, e nao uma captura de tela.
func _conferir_folha(pratos: Dictionary) -> void:
	var colunas := GIROS.size()
	var linhas := PECAS.size()
	var largura := colunas * lado_do_quadro
	var altura := linhas * lado_do_quadro
	var imagem := Image.create_empty(largura, altura, false, Image.FORMAT_RGB8)
	var fundo := Color(0.02, 0.02, 0.03)
	imagem.fill(fundo)
	for linha in range(linhas):
		var peca := String(PECAS[linha][0])
		var dono: Color = donos[linha % donos.size()]
		var cor := _cor_do_topo(modelos.malha_da_base(peca, dono))
		var tinta := Color(_para_srgb(cor.r), _para_srgb(cor.g), _para_srgb(cor.b))
		for coluna in range(colunas):
			var giro := float(GIROS[coluna])
			var mascara: PackedByteArray = pratos["%s|%.0f" % [peca, giro]]
			var base_x := coluna * lado_do_quadro
			var base_y := linha * lado_do_quadro
			for y in range(lado_do_quadro):
				for x in range(lado_do_quadro):
					var cobertura := int(mascara[y * lado_do_quadro + x])
					if cobertura <= 0:
						continue
					var parte := float(cobertura) / float(AMOSTRAS * AMOSTRAS)
					imagem.set_pixel(base_x + x, base_y + y, fundo.lerp(tinta, parte))
			# Divisoria de 1 px no topo e a esquerda da coluna: separa as celulas sem apagar nada.
			for x in range(lado_do_quadro):
				imagem.set_pixel(base_x + x, base_y, Color(0.16, 0.16, 0.18))
			for y in range(lado_do_quadro):
				imagem.set_pixel(base_x, base_y + y, Color(0.16, 0.16, 0.18))
	var caminho := PASTA + NOME_DA_FOLHA
	var erro := imagem.save_png(caminho)
	print("")
	print("folha: %s (%dx%d, %d linhas por %d giros, celula de %d px)" % [
		caminho, largura, altura, linhas, colunas, lado_do_quadro])
	_ok(erro == OK and FileAccess.file_exists(caminho),
		"a folha das formas foi gravada em %s (erro %d)" % [caminho, erro])


func _para_srgb(valor: float) -> float:
	if valor <= 0.0031308:
		return valor * 12.92
	return 1.055 * pow(valor, 1.0 / 2.4) - 0.055
