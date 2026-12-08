extends Node3D
# Grade hexagonal de topo pontudo (como o Civ V), gerada por ruído.
# Tudo desenhado em uma única malha por tipo de superfície para não criar
# um nó por hexágono.

const R := 1.0                      # raio do hexágono (centro até vértice)
const SQRT3 := 1.7320508075688772

# A fórmula do terreno mora no modelo (sim/mapa.gd). A view só levanta o que ele calcula, em vez de
# manter uma segunda cópia dos cortes e das alturas que podia divergir em silêncio.
const MapaScript := preload("res://scripts/sim/mapa.gd")

# Cor de cada bioma. Só a view conhece cor: o modelo não sabe que existe tela.
const CORES := {
	"planície": Color(0.36, 0.44, 0.20),
	"campo": Color(0.54, 0.50, 0.28),
	"floresta": Color(0.22, 0.36, 0.17),
	"colina": Color(0.60, 0.54, 0.40),
	"montanha": Color(0.52, 0.50, 0.46),
}

# Direções dos seis vizinhos em coordenada axial.
const DIRS := [
	Vector2i(1, 0), Vector2i(1, -1), Vector2i(0, -1),
	Vector2i(-1, 0), Vector2i(-1, 1), Vector2i(0, 1),
]

var width := 32
var height := 22
var tiles := {}
var _faixas := {}                    # faixa de profundidade da água por casa, 1 na costa
var detail := FastNoiseLite.new()
var modelo                            # sim/mapa.gd: a única fonte de tipo, nível e altura

var land_mesh: MeshInstance3D
var line_mesh: MeshInstance3D

# A linha da grade nasce desligada. O bisel de cada casa já separa uma da outra pela luz,
# e a linha escura em cima de tudo virava sujeira no mapa, como o autor viu na captura de
# 03/12/2026. Quem quiser a grade de leitura liga com a tecla G; a cor é clara e fraca para
# servir de guia, não de contorno.
var mostrar_linhas := false
const COR_DA_LINHA := Color(0.93, 0.95, 0.90, 0.13)


func generate(seed_value: int, w: int, h: int) -> void:
	width = w
	height = h
	if modelo == null:
		modelo = MapaScript.new()
	modelo.gerar(seed_value, w, h)
	detail.seed = seed_value + 71
	detail.noise_type = FastNoiseLite.TYPE_SIMPLEX
	detail.frequency = 0.4

	tiles.clear()
	for row in range(height):
		for col in range(width):
			tiles[Vector2i(col, row)] = _make_tile(col, row)
	_rebuild_meshes()


func _make_tile(col: int, row: int) -> Dictionary:
	var p := Vector2i(col, row)
	var center := tile_to_world(col, row)
	# Ruído fino só para quebrar a monotonia da cor: não mexe em tipo, nível nem altura.
	var speck := detail.get_noise_2d(center.x * 4.0, center.z * 4.0)

	var tipo: String = modelo.tipo(p)
	var t := {
		"center": center,
		"pos": p,
		"type": tipo,
		"water": tipo == "água",
		"level": modelo.nivel(p),
		"height": modelo.altura_relativa(p),
	}
	if tipo == "água":
		t.color = Color(0.16, 0.26, 0.34).lerp(Color(0.11, 0.20, 0.28), absf(speck))
	else:
		t.color = CORES.get(tipo, Color(1.0, 0.0, 1.0))

	# Variação sutil de cor por hexágono, para não parecer papel de parede. Só o RGB varia: o alpha
	# fica em 1.0 para o vértice não carregar uma transparência que ninguém pediu.
	var variation := 0.92 + absf(speck) * 0.16
	t.color = Color(t.color.r * variation, t.color.g * variation, t.color.b * variation, 1.0)
	# Quanto a geometria desta casa sobe acima do tampo dela. A névoa pousa a tinta usando este
	# número, então ele precisa nascer junto com o tipo e não ser recalculado a partir da malha.
	t["relief"] = _relevo_da_casa(t)
	return t


func _relevo_da_casa(t: Dictionary) -> float:
	# Altura máxima da geometria acima do tampo da casa, em unidade de mundo.
	if bool(t.get("water", false)):
		return 0.0
	if String(t.type) == "montanha":
		var maior := 0.0
		for cume in _cumes(t):
			maior = maxf(maior, float(cume["altura"]))
		return BISEL_ALTURA + maior
	if String(t.type) == "colina":
		# O domo da colina é o mesmo pico suave de antes.
		return BISEL_ALTURA + 0.14 + 0.02
	return BISEL_ALTURA + 0.02


func _cumes(t: Dictionary) -> Array:
	# Parâmetros dos cumes de uma casa de montanha. Sai todo de ruído com semente, então a mesma
	# semente devolve a mesma serra em toda execução, e a prova headless pode conferir a conta.
	var cumes := []
	if String(t.get("type", "")) != "montanha":
		return cumes
	var c: Vector3 = t.get("center", Vector3.ZERO)
	var n1 := absf(detail.get_noise_2d(c.x * 2.0, c.z * 2.0))
	var n2 := absf(detail.get_noise_2d(c.x * 4.7 + 31.0, c.z * 4.7 - 9.0))
	var n3 := absf(detail.get_noise_2d(c.x * 6.1 - 13.0, c.z * 6.1 + 47.0))
	var quantos := 1
	if n2 > 0.55:
		quantos += 1
	if n2 > 0.82:
		quantos += 1
	quantos = mini(quantos, CUMES_MAX)
	# O eixo da serra segue um dos três eixos do hexágono (0, 60 ou 120 graus). É dele que sai o
	# lado em que nascem os contrafortes, e é o que faz duas casas vizinhas concordarem na direção
	# da cordilheira em vez de cada uma apontar para onde quis.
	var angulo := deg_to_rad(60.0 * float(int(n3 * 2.999)))
	var dir := Vector3(cos(angulo), 0.0, sin(angulo))
	var perp := Vector3(-dir.z, 0.0, dir.x)
	# A altura do cume leva uma parcela sorteada por casa além da tendência lenta do ruído. Antes ela
	# era só a tendência: o ruído de escala 2.0 muda pouco de uma casa para a vizinha, então vinte
	# casas de serra saíam com a mesma altura e a captura de 08/12/2026 mostrou um campo de capacetes
	# iguais em vez de cordilheira. A soma das três parcelas fecha em 1.0, então o cume continua
	# dentro de CUME_BAIXO e CUME_ALTO, que é o que a prova da serra confere.
	var sorteio_da_casa := absf(sin(c.x * 12.9898 + c.z * 78.233))
	var altura_alta := CUME_BAIXO + (CUME_ALTO - CUME_BAIXO) \
		* (0.18 + 0.44 * n1 + 0.38 * sorteio_da_casa)
	for k in range(quantos):
		# Semente própria de cada cume: altura, raio, giro e desvio do ápice não podem andar juntos,
		# senão toda casa de montanha vira o mesmo carimbo e a serra vira dente de serrote regular.
		var semente := absf(sin(float(k) * 12.9898 + n3 * 78.233 + c.x * 3.7 + c.z * 5.1))
		# O ombro de cada cume sai em altura diferente: com o ombro sempre no mesmo ponto do cume
		# todos os picos tinham a mesma silhueta, que é o "carimbo" apontado na revisão. O ombro baixo
		# deixa um chifre de rocha comprido em cima, o alto deixa um domo curto.
		var ombro := ALTURA_DO_OMBRO * (0.58 + 0.34 * semente)
		var centro := c
		var altura := altura_alta
		var raio := RAIO_DO_CUME * (0.66 + 0.30 * semente)
		var desvio := Vector3.ZERO
		if k == 0:
			# O ápice sai do eixo do cume: a silhueta fica assimétrica e duas casas vizinhas não
			# mostram a mesma montanha espelhada. Aqui só o ápice anda, o pé fica no miolo da casa, e
			# ele nunca anda além do anel do ombro, senão o cone tomba e a face vira para baixo.
			var giro_do_apice := n1 * TAU + n3 * 2.4
			desvio = Vector3(cos(giro_do_apice), 0.0, sin(giro_do_apice)) \
				* DESVIO_DO_APICE * (0.50 + 0.50 * semente)
		else:
			# Contraforte: menor, deitado de lado do eixo da serra e nascendo dentro do cume
			# principal. É ombro da mesma montanha, não segundo pico: cume do mesmo tamanho ao lado
			# do outro virava ouriço e a serra perdia o pico que dá a silhueta.
			var lado := 1.0 if (k % 2) == 1 else -1.0
			if n2 > 0.5:
				lado = -lado
			centro = c + perp * (PASSO_DO_CUME * lado) + dir * ((semente - 0.5) * 0.20)
			altura = altura_alta * (0.52 + 0.24 * semente)
			raio = RAIO_DO_CUME * (0.50 + 0.22 * semente)
			desvio = dir * ((semente - 0.5) * 2.0 * DESVIO_DO_APICE)
		cumes.append({
			"centro": centro,
			"altura": altura,
			"raio": raio,
			"ombro": ombro,
			"giro": n1 * TAU + float(k) * 0.9 + semente * 0.7,
			"desvio": desvio,
			"principal": k == 0,
		})
	return cumes


func _cume_principal(cumes: Array) -> Dictionary:
	# O cume mais alto é o dono do ombro: é dele que a crista sai para cada aresta dividida, e é a
	# posição dele que o miolo do tampo usa como cumeira. Empate resolve pelo primeiro, que sai da
	# mesma semente em toda execução, então as duas casas que dividem a aresta chegam ao mesmo número.
	var melhor: Dictionary = {}
	var maior := -1.0
	for cume in cumes:
		var altura := float(cume["altura"])
		if altura > maior:
			maior = altura
			melhor = cume
	return melhor


func _cristas(t: Dictionary) -> Array:
	# Uma muralha de rocha por aresta dividida com outra casa de montanha. A linha de cume corre ao
	# longo da própria aresta, uma meia-água em cada casa: as duas casas desenham a mesma cumeira no
	# mesmo lugar e a cordilheira fica contínua. A crista radial de antes saía do pico e virava uma
	# lâmina iluminada saindo da montanha: na captura de 08/12/2026 as seis lâminas faziam um
	# guarda-chuva em volta de cada cume, e ainda por cima a casa vizinha não as encontrava.
	var cristas := []
	if String(t.get("type", "")) != "montanha":
		return cristas
	var cumes := _cumes(t)
	if cumes.is_empty():
		return cristas
	var c: Vector3 = t.center
	var h := float(t.height)
	var y_anel := h + BISEL_ALTURA
	# As seis casas em volta, na ordem das arestas. Só a vizinha de montanha entra na conta: muralha
	# precisa de rocha dos dois lados da aresta, senão ela ficaria de pé sobre uma planície.
	var ao_redor := []
	for i in range(6):
		var viz = tiles.get(t.pos + Vector2i(DIRS[(6 - i) % 6]))
		if viz == null:
			ao_redor.append({})
		else:
			ao_redor.append(viz)
	# Primeiro mede o colo de cada uma das seis arestas, porque a altura do canto depende das duas
	# arestas que se encontram nele: com o canto mais alto numa e mais baixo na outra a muralha
	# ficaria com um degrau em cima do vértice do hexágono.
	var colos := {}
	for i in range(6):
		if _e_montanha(ao_redor[i]):
			colos[i] = _altura_do_colo(t, ao_redor[i])
	for i in range(6):
		if not colos.has(i):
			continue
		var a := _corner(c, i)
		var b := _corner(c, i + 1)
		var meio := Vector3((a.x + b.x) * 0.5, 0.0, (a.z + b.z) * 0.5)
		var dentro := Vector3(c.x - meio.x, 0.0, c.z - meio.z)
		if dentro.length() < 0.0001:
			continue
		dentro = dentro.normalized()
		cristas.append({
			"a": a,
			"b": b,
			"meio": meio,
			"dentro": dentro,
			"largura": MURALHA_LARGURA,
			"colo": float(colos[i]),
			"canto_a": _altura_do_canto(t, ao_redor, (i + 5) % 6, i),
			"canto_b": _altura_do_canto(t, ao_redor, i, (i + 1) % 6),
			"y_anel": y_anel,
			# O pé afunda abaixo do chão mais baixo das duas casas: no canto a cumeira desce até o
			# anel, e o pé tem de ficar abaixo disso para a água não virar de cabeça para baixo.
			"y_fim": minf(h, float(ao_redor[i].get("height", h))) - 0.06,
		})
	return cristas


func _e_montanha(t) -> bool:
	return t != null and not t.is_empty() and String(t.get("type", "")) == "montanha"


func _altura_do_colo(t: Dictionary, viz: Dictionary) -> float:
	# Altura da cumeira no colo entre duas casas de montanha. A conta é simétrica: o anel mais alto e
	# o cume mais baixo dos dois lados, então as duas casas chegam ao mesmo número e o encontro na
	# aresta não tem degrau.
	var y_anel := float(t.height) + BISEL_ALTURA
	var y_anel_v := float(viz.height) + BISEL_ALTURA
	var altura_p := float(_cume_principal(_cumes(t))["altura"])
	var altura_v := float(_cume_principal(_cumes(viz))["altura"])
	var baixo := maxf(y_anel, y_anel_v)
	var colo := baixo + SELA * minf(altura_p, altura_v)
	# O colo não pode passar do cume mais baixo dos dois, senão o passo da cordilheira ficaria mais
	# alto que a montanha de nível menor e a altura deixaria de contar o nível da casa.
	var teto := minf(y_anel + altura_p, y_anel_v + altura_v) - 0.12
	return clampf(colo, baixo + 0.10, maxf(teto, baixo + 0.10))


func _altura_do_canto(t: Dictionary, ao_redor: Array, e1: int, e2: int) -> float:
	# Altura da cumeira no vértice do hexágono onde se encontram as arestas e1 e e2. O vértice é
	# dividido por três casas, e as três calculam o mesmo trio de colos (as duas arestas desta casa
	# mais a aresta entre as duas vizinhas), então a cumeira fecha no mesmo ponto vista de qualquer
	# lado. Se uma das arestas do vértice não é de montanha a cumeira acaba ali: ela desce até o chão
	# da aresta que continua, conta simétrica das duas casas, então as duas pontas fecham juntas em
	# vez de uma ficar mais alta que a outra e o canto virar degrau.
	var n1: Dictionary = ao_redor[e1]
	var n2: Dictionary = ao_redor[e2]
	var m1 := _e_montanha(n1)
	var m2 := _e_montanha(n2)
	if m1 and m2:
		return minf(_altura_do_colo(t, n1), minf(_altura_do_colo(t, n2), _altura_do_colo(n1, n2)))
	var viz: Dictionary = n1 if m1 else n2
	return minf(float(t.height), float(viz.get("height", t.height))) + BISEL_ALTURA + 0.02


func _rebuild_meshes() -> void:
	if land_mesh == null:
		land_mesh = MeshInstance3D.new()
		land_mesh.name = "Terreno"
		add_child(land_mesh)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_medir_faixas_da_agua()
	for tile in tiles.values():
		_add_tile_geometry(st, tile)
	st.generate_normals()
	land_mesh.mesh = st.commit()

	if land_mesh.material_override == null:
		# Rampa de 3 bandas em shader próprio, decidida em docs/estudio/02-arte.md.
		# O vértice já traz cor em espaço linear, então o shader só decide a luz.
		var shader := load("res://shaders/terreno.gdshader") as Shader
		if shader != null:
			var mat := ShaderMaterial.new()
			mat.shader = shader
			land_mesh.material_override = mat
			_aplicar_textura(mat)
		else:
			var mat := StandardMaterial3D.new()
			mat.vertex_color_use_as_albedo = true
			mat.roughness = 0.95
			mat.metallic = 0.0
			# Sem descarte de face: o winding das paredes varia com a altura.
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			land_mesh.material_override = mat

	_add_grid_lines()


# Camada da textura procedural por bioma. A ordem é a mesma do shader
# (shaders/terreno.gdshader), que decide o padrão pelo primeiro componente do UV2 do vértice.
const CAMADAS := {
	"água": 0.0,
	"planície": 1.0,
	"campo": 2.0,
	"floresta": 3.0,
	"colina": 4.0,
	"montanha": 5.0,
}

# Ajuste da textura procedural do terreno. Os valores moram aqui, e não só no shader, para a prova
# headless conseguir ler o que de fato chega ao material e para o ajuste fino acontecer em um lugar só.
const TEXTURA_FORCA := 0.98
const TEXTURA_ESCALA := 1.9
# Amplitude total do albedo. 0.55 é a marca clara em 1.275 e a escura em 0.725: ±12 % de brilho em
# sRGB na captura de abertura, que é o teto de 08/12/2026. A de 03/12 era 1.60 sobre uma mancha de
# 100 px e media ±45 % de albedo: era ela a camuflagem de pântano que o autor apontou.
const TEXTURA_CONTRASTE := 0.64
const TEXTURA_LONGE := 0.30
const ONDULACAO := 0.16
# Falso relevo aposentado em 08/12/2026. O gradiente do grão virando luz somava com a marca grande e
# a mancha virava camuflagem. O uniforme é do contrato com tools/teste_textura.gd; o jogo manda zero.
const RELEVO := 0.0
const RELEVO_ESCALA := 4.2
# Diferença de brilho entre hexágonos vizinhos: identidade de cada casa, sem virar xadrez colorido.
const VARIACAO_TOM := 0.08
# Diferença de brilho em escala de província, uns 18 hexágonos de diâmetro.
const MANCHA_REGIONAL := 0.06
# Exposição da rampa de luz do terreno. Com 1.0 a captura de abertura media planície em 69% de valor;
# com 0.45 a mesma casa cai para 53%, que é a faixa de Civilization V e a que 02-arte.md pede no render.
const EXPOSICAO := 0.45
# Enchimento quente nas faces viradas para longe do sol: sem ele a face na sombra fica azul-céu. Com
# 0.20 o enchimento fecha a banda baixa em 0.54, abaixo do tampo plano em 0.80: a face na sombra da
# serra fica escura de verdade. Com 0.55 ela somava 1.05 e era mais clara que o tampo, que é o
# "chapa cinza sem face escura" apontado em 08/12/2026.
const PISO_DE_LUZ := 0.20
# Escurecimento das duas faces da parede lateral do hexágono, em fração da cor do topo.
const BISEL_ALTURA := 0.03          # quanto o miolo do tampo sobe em relação à borda da casa
const BISEL_RAIO := 0.88            # raio do miolo, em fração do raio do hexágono
const ESCURECE_BISEL := 0.0         # a face do bisel entra com a cor do miolo: quem separa é a luz, não o tom
const ESCURECE_LATERAL := 0.0
const ESCURECE_LATERAL2 := 0.0

# Serra. Cada casa de montanha desenha um cume principal e, conforme o ruído, até dois contrafortes.
# A leitura de serra em Civilization V não vem da cor do pico, vem da silhueta: vários cumes
# alinhados, uma face iluminada contra uma face na sombra, e o cinza da rocha escurecendo só na base.
# O cone único de antes lia como "tenda pálida com parede preta", que foi o defeito apontado; depois
# a casa virou fileira de tendas iguais, com o mesmo barrete de neve, que foi o defeito seguinte.
const CUMES_MIN := 1                # cumes por casa de montanha: um cume principal
const CUMES_MAX := 3                # e até dois contrafortes menores, contados pelo ruído da casa
const PASSO_DO_CUME := 0.24         # distância do contraforte ao cume, em raio de casa
# A razão entre altura e raio é o que decide se a silhueta lê como montanha ou como dente. Com raio
# 0,48 e altura 1,06 a inclinação era de 2,2 e o cume virava uma chapa cinza com facetas visíveis; com
# raio 0,34 e altura 1,18 o cume virou agulha de ouriço. Base quase do tamanho da casa (0,82, logo
# abaixo do raio inscrito 0,866) com cume de 1,17 dá inclinação 1,4: a montanha cobre a casa inteira, o
# tampo cinza some atrás dela e as bases dos cumes vizinhos quase se encostam.
const RAIO_DO_CUME := 0.82          # raio da base de um cume, em raio de casa
const LADOS_DO_CUME := 8            # oito lados: com cinco o contorno ainda mostrava facetas de tenda
const OMBRO_DO_CUME := 0.34         # raio do ombro, em fração do raio da base: largo, para ler cume de pedra
const ALTURA_DO_OMBRO := 0.70       # altura do ombro, em fração da altura do cume
# A faixa de 0,72 a 1,17 tem exatamente PASSO_DE_NIVEL (0,45) de largura: assim o cume da casa de
# nível 3 nunca alcança o pé do cume da casa de nível 4 e a altura continua contando o nível.
const CUME_BAIXO := 0.72            # altura do cume mais baixo, acima do tampo da casa
const CUME_ALTO := 1.17             # altura do cume mais alto, acima do tampo da casa
const DESVIO_DO_APICE := 0.13       # o ápice sai do eixo do cume, para a serra não virar fileira de tendas
const ROCHA_BAIXA := 0.50           # escurecimento da base do cume, em fração da cor da casa
const ROCHA_ALTA := 0.14            # clareamento do ápice: a rocha é cinza, não é branca
const ESCURECE_MONTANHA := 0.42     # o tampo da casa de montanha é rocha, não é o cinza claro do mapa
const NIVEL_DA_NEVE := 4            # só a montanha de nível 4 ganha neve, senão vira bolo de açúcar
# Neve só no cume mais alto da casa mais alta, e num branco puxado para o cinza: com o branco puro do
# começo o que aparecia na captura era um gorro liso e claro, e a neve virava o elemento mais forte
# do quadro em vez de um detalhe do topo.
const NEVE := Color(0.68, 0.72, 0.78)
const NEVE_ALTURA_MINIMA := 0.985   # acima disto o cume já é dos mais altos: só esses ganham neve
# Crista entre casas de montanha vizinhas. Sem ela cada casa desenhava a própria serra e a divisa
# ficava com um vale de chapa entre uma e outra: a cordilheira não se lia como cordilheira. Agora toda
# aresta dividida com outra montanha ganha uma linha de cume que corre sobre a própria aresta, uma
# meia-água em cada casa, e as duas casas calculam o mesmo colo: o passo que junta os dois picos. O
# colo fica alto de propósito. Com ele baixo (0,22) a serra virava fileira de domos separados, dá para
# contar casa por casa pela silhueta; com ele alto a rocha vira uma massa contínua e o que aparece é o
# pico, que é o que o autor pediu numa cadeia de montanhas.
const SELA := 0.68                  # altura da sela acima do anel mais alto, em fração da altura do cume
const CRISTA_PASSOS := 2            # dois trechos de muralha: canto, colo e canto
const MURALHA_LARGURA := 0.32       # quanto a muralha entra na casa, do fio da aresta até o pé
const ESCURECE_PE_DA_PAREDE := 0.30 # faixa de rocha escura no pé de cada degrau
const CLAREIA_TOPO_DA_PAREDE := 0.10 # aresta clara no topo do degrau: é ela que desenha o degrau
const FAIXAS_DA_AGUA := 4           # faixas de profundidade contadas a partir da costa
const COR_ESPUMA := Color(0.60, 0.70, 0.68)
const ESPUMA_NA_COSTA := 0.18       # quanto a beirada da casa de terra clareia quando toca o mar


func camada_do_tipo(tipo: String) -> float:
	# Tipo desconhecido cai em planície, que é o terreno neutro, em vez de virar buraco preto.
	return float(CAMADAS.get(tipo, 1.0))


func _aplicar_textura(mat: ShaderMaterial) -> void:
	mat.set_shader_parameter("textura_forca", TEXTURA_FORCA)
	mat.set_shader_parameter("textura_escala", TEXTURA_ESCALA)
	mat.set_shader_parameter("textura_contraste", TEXTURA_CONTRASTE)
	mat.set_shader_parameter("textura_longe", TEXTURA_LONGE)
	mat.set_shader_parameter("ondulacao", ONDULACAO)
	mat.set_shader_parameter("relevo", RELEVO)
	mat.set_shader_parameter("relevo_escala", RELEVO_ESCALA)
	mat.set_shader_parameter("variacao_tom", VARIACAO_TOM)
	mat.set_shader_parameter("mancha_regional", MANCHA_REGIONAL)
	mat.set_shader_parameter("exposicao", EXPOSICAO)
	mat.set_shader_parameter("piso_de_luz", PISO_DE_LUZ)


func ajustar_textura(forca: float) -> void:
	# Serve à captura de comparação: com forca 0 o terreno volta a ser chapado.
	var mat: ShaderMaterial = null
	if land_mesh != null:
		mat = land_mesh.material_override as ShaderMaterial
	if mat != null:
		mat.set_shader_parameter("textura_forca", clampf(forca, 0.0, 1.0))


func _variacao_do_hex(c: Vector3) -> float:
	# Tom próprio do hexágono, de 0 a 1: entra como diferença leve de brilho, não como deslocamento
	# do padrão, para a textura não cortar na divisa entre duas casas vizinhas do mesmo bioma.
	return 0.5 + 0.5 * detail.get_noise_2d(c.x * 3.1 + 41.0, c.z * 2.7 - 17.0)


func _medir_faixas_da_agua() -> void:
	# Distância em casas até a terra, em quatro faixas. Sai daqui e não do shader porque a costa é
	# vizinhança de casa, coisa que o fragmento não sabe sem mais uma textura. O número viaja no alfa
	# da cor do vértice (a terra fica em zero), então o mar ganha três tons sem um triângulo a mais.
	_faixas.clear()
	var fila: Array[Vector2i] = []
	for chave in tiles.keys():
		var p: Vector2i = chave
		if not bool(tiles[p].water) or not _toca(p, false):
			continue
		_faixas[p] = 1
		fila.append(p)
	var nivel := 1
	while nivel < FAIXAS_DA_AGUA and not fila.is_empty():
		var proxima: Array[Vector2i] = []
		for p in fila:
			for d in DIRS:
				var n: Vector2i = p + Vector2i(d)
				if not tiles.has(n) or not bool(tiles[n].water) or _faixas.has(n):
					continue
				_faixas[n] = nivel + 1
				proxima.append(n)
		fila = proxima
		nivel += 1


func _toca(p: Vector2i, agua: bool) -> bool:
	# Vizinho com o estado pedido? `agua` é a leitura do vizinho que interessa: terra para a costa,
	# água para a espuma.
	for d in DIRS:
		var n: Vector2i = p + Vector2i(d)
		if tiles.has(n) and bool(tiles[n].water) == agua:
			return true
	return false


func faixa_da_agua(p: Vector2i) -> int:
	# Zero em terra. Um é a casa que encosta na costa, quatro é mar aberto.
	return int(_faixas.get(p, FAIXAS_DA_AGUA if bool(tiles.get(p, {}).get("water", false)) else 0))


func _add_tile_geometry(st: SurfaceTool, tile: Dictionary) -> void:
	var c: Vector3 = tile.center
	var h: float = tile.height
	# Normal por face (-1 no grupo suave): sem isso o SurfaceTool suaviza a normal do vértice de
	# canto entre o tampo e a parede, e cada casa vira uma almofada com halo claro no meio.
	st.set_smooth_group(-1)
	# Cor de vértice no Godot é espaço linear: converter o sRGB escolhido acima.
	var top: Color = tile.color.srgb_to_linear()
	# Alfa zero é a marca de "terra" na cor do vértice: a água escreve a faixa de profundidade ali.
	top.a = 0.0
	# Serra é rocha escura: sem escurecer, o tampo plano de nível 4 saía quase branco na captura e os
	# cumes ficavam mais escuros que o chão, o contrário do que o olho espera de montanha.
	if tile.type == "montanha":
		top = top.darkened(ESCURECE_MONTANHA)
	var side: Color = tile.color.darkened(ESCURECE_LATERAL).srgb_to_linear()
	side.a = 0.0
	# UV2 não é coordenada de imagem aqui: x é a camada do bioma e y é o deslocamento do hexágono.
	var uv := Vector2(camada_do_tipo(str(tile.type)), _variacao_do_hex(c))
	# UV é a casa em coluna e linha, e nada mais. A névoa de guerra é pintada no fragmento do
	# próprio terreno, então o shader precisa saber a que casa o pixel pertence para amostrar o
	# estado na imagem de névoa. Os três vértices de toda face levam a casa inteira, então a
	# interpolação devolve o mesmo par em todo pixel da casa e a emenda não tem meio-termo.
	var casa := Vector2(float(tile.pos.x), float(tile.pos.y))
	# Água: a faixa de profundidade vai no alfa da cor do vértice, com a terra em zero. A casa de
	# terra que encosta no mar clareia a beirada, que é a espuma vista de cima.
	var e_agua := bool(tile.water)
	if e_agua:
		var faixa := faixa_da_agua(tile.pos)
		top.a = clampf(float(faixa) / float(FAIXAS_DA_AGUA + 1), 0.2, 0.8)

	# Miolo do tampo. Colina vira domo suave; a montanha fica com o tampo plano de propósito, porque o
	# volume dela é o cume desenhado no fim desta função. Levantar o miolo da montanha (a tentativa de
	# 08/12/2026) deixava um hexágono claro em relevo com um pico no meio: placa com dente, pior que a
	# laje que o autor reclamou. Nenhum pico daqui pode passar de CUME_ALTO, senão a casa de nível 3 e
	# a de nível 4 empatam na silhueta.
	var peak := 0.0
	if tile.type == "colina":
		peak = 0.14

	# Tampo com bisel: o miolo sobe BISEL_ALTURA e o anel da borda fica no nível da casa, então cada
	# um dos seis lados do tampo ganha normal inclinada própria. Sem o bisel todo topo é horizontal,
	# cai na mesma banda de luz e a rampa de três bandas não tem o que quantizar: o mapa inteiro vira
	# um plano de placas planas. A água fica sem bisel de propósito, para a superfície ser um plano.
	var bisel := 0.0 if tile.water else BISEL_ALTURA
	var raio_miolo := 1.0 if tile.water else BISEL_RAIO
	# Miolo acima do anel, não abaixo: com y_centro = h + 0.02 e o anel em h + 0.10 a casa virava
	# prato com borda levantada, e o olho via um hexágono dentro do outro em todo tampo de terra.
	var y_anel := h + bisel
	var y_centro := h + peak + bisel + (0.0 if tile.water else 0.02)
	var cor_bisel: Color = top if tile.water else top.darkened(ESCURECE_BISEL)
	if not e_agua and _toca(tile.pos, true):
		# Espuma na terra: o anel do bisel é a beirada da casa, então clarear ele desenha a linha da
		# costa sem vértice novo. Só na casa que toca o mar, senão a faixa vira contorno de bioma.
		cor_bisel = cor_bisel.lerp(COR_ESPUMA.srgb_to_linear(), ESPUMA_NA_COSTA)
		cor_bisel.a = 0.0
	if bisel > 0.0:
		for i in range(6):
			var a := _corner(c, i) + Vector3(0.0, h, 0.0)
			var b := _corner(c, i + 1) + Vector3(0.0, h, 0.0)
			var ai := _corner(c, i, R * raio_miolo) + Vector3(0.0, y_anel, 0.0)
			var bi := _corner(c, i + 1, R * raio_miolo) + Vector3(0.0, y_anel, 0.0)
			st.set_uv(casa)
			st.set_uv2(uv)
			st.set_color(cor_bisel)
			st.add_vertex(a)
			st.set_uv(casa)
			st.set_uv2(uv)
			st.set_color(cor_bisel)
			st.add_vertex(b)
			st.set_uv(casa)
			st.set_uv2(uv)
			st.set_color(cor_bisel)
			st.add_vertex(bi)
			st.set_uv(casa)
			st.set_uv2(uv)
			st.set_color(cor_bisel)
			st.add_vertex(a)
			st.set_uv(casa)
			st.set_uv2(uv)
			st.set_color(cor_bisel)
			st.add_vertex(bi)
			st.set_uv(casa)
			st.set_uv2(uv)
			st.set_color(cor_bisel)
			st.add_vertex(ai)
	# Miolo do tampo: leque de seis triângulos do centro até o anel de cima.
	for i in range(6):
		var a := _corner(c, i, R * raio_miolo) + Vector3(0.0, y_anel, 0.0)
		var b := _corner(c, i + 1, R * raio_miolo) + Vector3(0.0, y_anel, 0.0)
		st.set_uv(casa)
		st.set_uv2(uv)
		st.set_color(top)
		st.add_vertex(Vector3(c.x, y_centro, c.z))
		st.set_uv(casa)
		st.set_uv2(uv)
		st.set_color(top)
		st.add_vertex(a)
		st.set_uv(casa)
		st.set_uv2(uv)
		st.set_color(top)
		st.add_vertex(b)

	# Serra da casa: dois ou três cumes sobre o ombro de rocha, cada um com base, ombro e ápice, e com
	# cor própria por altura. A base pousa no plano do anel (y_anel), então a casa continua fechada e o
	# cume não precisa de fundo: o ombro do tampo enterra a base dele.
	if tile.type == "montanha":
		_desenhar_cumes(st, tile, y_anel, uv, casa, top)
		_desenhar_cristas(st, tile, uv, casa, top)

	# Paredes laterais: só onde a casa vizinha é mais baixa. Antes toda casa desenhava as seis
	# paredes desde o nível do mar, e mesmo num planalto plano as duas paredes de cada divisa
	# ficavam coplanares no mesmo lugar: o empate de profundidade virava uma linha escura em toda
	# aresta do mapa, que é a sujeira que o autor viu na captura de 03/12/2026. Agora a parede
	# nasce na altura do vizinho, então divisa de mesmo nível não gera geometria nenhuma.
	var p: Vector2i = tile.pos
	for i in range(6):
		var base := 0.0
		var vizinho := p + Vector2i(DIRS[(6 - i) % 6])
		if tiles.has(vizinho):
			base = float(tiles[vizinho].height)
			if base >= h - 0.001:
				continue
		if h - base <= 0.001:
			continue
		var a1 := _corner(c, i) + Vector3(0.0, h, 0.0)
		var b1 := _corner(c, i + 1) + Vector3(0.0, h, 0.0)
		var a0 := Vector3(a1.x, base, a1.z)
		var b0 := Vector3(b1.x, base, b1.z)
		# A parede leva faixa de rocha escura no pé e aresta clara no topo, na cor do vértice. Sem
		# isso o degrau era um retângulo de um tom só e o olho não achava onde a casa termina: com a
		# aresta clara o topo do degrau vira uma linha, e a base escura separa do chão de baixo.
		var cor_topo := side.lightened(CLAREIA_TOPO_DA_PAREDE)
		var cor_pe := side.darkened(ESCURECE_PE_DA_PAREDE)
		st.set_uv(casa)
		st.set_uv2(uv)
		st.set_color(cor_topo)
		st.add_vertex(a1)
		st.set_uv(casa)
		st.set_uv2(uv)
		st.set_color(cor_topo)
		st.add_vertex(b1)
		st.set_uv(casa)
		st.set_uv2(uv)
		st.set_color(cor_pe)
		st.add_vertex(b0)
		st.set_uv(casa)
		st.set_uv2(uv)
		st.set_color(cor_topo)
		st.add_vertex(a1)
		st.set_uv(casa)
		st.set_uv2(uv)
		st.set_color(cor_pe)
		st.add_vertex(b0)
		st.set_uv(casa)
		st.set_uv2(uv)
		st.set_color(cor_pe)
		st.add_vertex(a0)


func _desenhar_cumes(st: SurfaceTool, tile: Dictionary, y_anel: float, uv: Vector2,
		casa: Vector2, top: Color) -> void:
	var cumes := _cumes(tile)
	if cumes.is_empty():
		return
	var maior := 0.0
	for cume in cumes:
		maior = maxf(maior, float(cume["altura"]))
	var neve := int(tile.get("level", 3)) >= NIVEL_DA_NEVE and maior >= NEVE_ALTURA_MINIMA
	var cor_base: Color = top.darkened(ROCHA_BAIXA)
	var cor_ombro: Color = top.darkened(ROCHA_BAIXA * 0.4)
	var cor_topo: Color = top.lightened(ROCHA_ALTA)
	for cume in cumes:
		var centro: Vector3 = cume["centro"]
		var altura: float = float(cume["altura"])
		var raio: float = float(cume["raio"])
		var giro: float = float(cume["giro"])
		var desvio: Vector3 = cume["desvio"]
		var ombro := float(cume.get("ombro", ALTURA_DO_OMBRO))
		var apice := Vector3(centro.x + desvio.x, y_anel + altura, centro.z + desvio.z)
		# Neve só no cume mais alto das casas de nível alto: no resto a rocha fica cinza, porque neve
		# em toda montanha vira bolo de açúcar e apaga a diferença entre nível 3 e nível 4. A borda é
		# quebrada lado a lado (cada uma das oito faces entra ou não na neve) porque barrete liso
		# fazia todo pico parecer o mesmo pico com um chapéu branco.
		var neve_neste_cume := neve and absf(altura - maior) < 0.02
		var cor_do_apice: Color = cor_topo
		if neve_neste_cume:
			cor_do_apice = NEVE.srgb_to_linear()
			# Alfa zero de propósito: o canal alfa da cor do vértice é a marca de água do terreno, e a
			# neve entrava com alfa 1, então o cume nevado saía com o tom do mar em vez de branco.
			cor_do_apice.a = 0.0
		var cor_neve: Color = NEVE.srgb_to_linear()
		cor_neve.a = 0.0
		for i in range(LADOS_DO_CUME):
			var sorte := absf(sin(float(i) * 7.13 + centro.x * 3.1 + centro.z * 5.7))
			# A altura do ombro agora é do vértice, e não da face. Antes a face inteira subia junto, o
			# que deixava a coroa lisa e ainda abria uma fresta de um lado só na emenda com a face
			# vizinha, que começava naquele mesmo ponto com outra altura. Vértice a vértice a coroa sai
			# serrilhada e fechada, que é o que dá cume de pedra em vez de chapéu.
			var y_a := y_anel + altura * ombro * _onda_do_ombro(centro, i)
			var y_b := y_anel + altura * ombro * _onda_do_ombro(centro, i + 1)
			var a0 := _ponto_do_cume(centro, _raio_do_lado(raio, centro, i), giro, i, y_anel)
			var b0 := _ponto_do_cume(centro, _raio_do_lado(raio, centro, i + 1), giro, i + 1, y_anel)
			var a1 := _ponto_do_cume(centro, _raio_do_ombro(raio, centro, i), giro, i, y_a)
			var b1 := _ponto_do_cume(centro, _raio_do_ombro(raio, centro, i + 1), giro, i + 1, y_b)
			var cor_a1 := cor_ombro
			var cor_b1 := cor_ombro
			var cor_apice := cor_do_apice
			if neve_neste_cume and sorte > 0.52:
				# Neve de aresta em aresta: umas oito faces entram no manto e outras ficam na rocha,
				# então o que se vê é um gorro com a borda quebrada, e não um anel branco liso.
				cor_a1 = cor_neve
				cor_b1 = cor_neve
				cor_apice = cor_neve
			# Encosta: base escura embaixo, ombro médio em cima. O gradiente de cor por altura é o
			# que deixa a altitude legível sem contar casa por casa, e a face fica com normal própria
			# para a rampa de três bandas separar o lado iluminado do lado na sombra.
			_face(st, uv, casa, [a0, b0, b1], [cor_base, cor_base, cor_b1])
			_face(st, uv, casa, [a0, b1, a1], [cor_base, cor_b1, cor_a1])
			_face(st, uv, casa, [a1, b1, apice], [cor_a1, cor_b1, cor_apice])


func _ponto_do_cume(centro: Vector3, raio: float, giro: float, i: int, y: float) -> Vector3:
	var angulo := giro + TAU * float(i) / float(LADOS_DO_CUME)
	return Vector3(centro.x + raio * cos(angulo), y, centro.z + raio * sin(angulo))


func _onda_do_ombro(centro: Vector3, i: int) -> float:
	# Altura do ombro naquele vértice, em fração da altura do cume. O intervalo é largo de propósito:
	# com o ombro quase reto a coroa de cada cume saía igual e a serra lia como fileira de capacetes.
	var h := absf(sin(float(i) * 9.73 + centro.x * 3.1 + centro.z * 5.7))
	return 0.80 + 0.36 * h


func _raio_do_lado(raio: float, centro: Vector3, i: int) -> float:
	# O pé do cume cai um pouco para dentro do círculo em cada vértice, e nunca para fora: o pé tem de
	# caber no miolo da casa, que é o que a prova da serra confere. O contorno deixa de ser circular e
	# duas casas vizinhas param de mostrar a mesma montanha espelhada.
	var h := absf(sin(float(i) * 12.9898 + centro.x * 7.13 + centro.z * 3.71))
	return raio * (0.87 + 0.13 * h)


func _raio_do_ombro(raio: float, centro: Vector3, i: int) -> float:
	# O ombro é mais largo do que era (era 0.24 do raio da base): ombro estreito fazia ponta de tenda,
	# ombro largo faz cume de pedra. A variação por vértice deixa a coroa irregular sem abrir fresta.
	var h := absf(sin(float(i) * 5.71 + centro.x * 4.37 + centro.z * 9.13))
	return raio * OMBRO_DO_CUME * (0.80 + 0.55 * h)


func _desenhar_cristas(st: SurfaceTool, tile: Dictionary, uv: Vector2, casa: Vector2,
		top: Color) -> void:
	# Cada muralha é meia-água: sobe do pé enterrado dentro da casa até a linha de cume, que corre
	# exatamente sobre a aresta dividida. A casa vizinha desenha a outra meia-água no mesmo lugar, e
	# as duas juntas formam o telhado de rocha do colo. A normal de cada face é própria, então a rampa
	# de três bandas separa o lado iluminado do lado na sombra também aqui.
	var cristas := _cristas(tile)
	if cristas.is_empty():
		return
	var cor_pe: Color = top.darkened(ROCHA_BAIXA)
	# O fio é o mesmo cinza do ombro do cume: rocha batida, nem a base escura nem o ápice claro.
	var cor_fio: Color = top.darkened(ROCHA_BAIXA * 0.4)
	for crista in cristas:
		var a: Vector3 = crista["a"]
		var b: Vector3 = crista["b"]
		var dentro: Vector3 = crista["dentro"]
		var largura := float(crista["largura"])
		var y_fim := float(crista["y_fim"])
		var colo := float(crista["colo"])
		var altura_do_canto := [float(crista["canto_a"]), colo, float(crista["canto_b"])]
		var estacoes := []
		for k in range(CRISTA_PASSOS + 1):
			var t := float(k) / float(CRISTA_PASSOS)
			var ponto := a.lerp(b, t)
			var y_cume: float = altura_do_canto[k]
			estacoes.append({
				"cume": Vector3(ponto.x, y_cume, ponto.z),
				"pe": Vector3(ponto.x + dentro.x * largura, y_fim, ponto.z + dentro.z * largura),
			})
		for k in range(CRISTA_PASSOS):
			var p: Dictionary = estacoes[k]
			var q: Dictionary = estacoes[k + 1]
			_face_para_cima(st, uv, casa, [p["pe"], q["cume"], p["cume"]], [cor_pe, cor_fio, cor_fio])
			_face_para_cima(st, uv, casa, [p["pe"], q["pe"], q["cume"]], [cor_pe, cor_pe, cor_fio])



func _face(st: SurfaceTool, uv: Vector2, casa: Vector2, pontos: Array, cores: Array) -> void:
	for i in range(3):
		st.set_uv(casa)
		st.set_uv2(uv)
		st.set_color(cores[i])
		st.add_vertex(pontos[i])


func _face_para_cima(st: SurfaceTool, uv: Vector2, casa: Vector2, pontos: Array,
		cores: Array) -> void:
	# Triângulo de rampa: a muralha é montada com coordenadas giradas junto com a casa, então o
	# sentido do giro da aresta não é fixo e a ordem certa depende do lado. Em vez de deduzir o
	# sentido, mede a normal e troca dois vértices quando ela sai virada para baixo.
	var normal: Vector3 = (pontos[2] - pontos[0]).cross(pontos[1] - pontos[0])
	if normal.y < 0.0:
		_face(st, uv, casa, [pontos[0], pontos[2], pontos[1]], [cores[0], cores[2], cores[1]])
	else:
		_face(st, uv, casa, pontos, cores)


func _add_grid_lines() -> void:
	if line_mesh == null:
		line_mesh = MeshInstance3D.new()
		line_mesh.name = "Linhas"
		add_child(line_mesh)
	if not mostrar_linhas:
		line_mesh.mesh = null
		return
	var im := ImmediateMesh.new()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = COR_DA_LINHA
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	im.surface_begin(Mesh.PRIMITIVE_LINES, mat)
	for tile in tiles.values():
		var c: Vector3 = tile.center
		var y: float = tile.height + 0.03
		for i in range(6):
			var a := _corner(c, i)
			var b := _corner(c, i + 1)
			im.surface_add_vertex(Vector3(a.x, y, a.z))
			im.surface_add_vertex(Vector3(b.x, y, b.z))
	im.surface_end()
	line_mesh.mesh = im


# Liga e desliga a grade de leitura sem reconstruir o relevo inteiro.
func definir_linhas(ligadas: bool) -> void:
	mostrar_linhas = ligadas
	_add_grid_lines()


func _corner(center: Vector3, i: int, raio: float = R) -> Vector3:
	# Vértices a cada 60 graus, começando em -30: topo pontudo.
	var angle := deg_to_rad(60.0 * float(i) - 30.0)
	return Vector3(center.x + raio * cos(angle), 0.0, center.z + raio * sin(angle))


# --- Conversões e consultas -------------------------------------------------

func tile_to_world(col: int, row: int) -> Vector3:
	return Vector3(SQRT3 * R * (float(col) + float(row) * 0.5), 0.0, 1.5 * R * float(row))


func world_to_tile(pos: Vector3) -> Vector2i:
	var row := pos.z / (1.5 * R)
	var col := pos.x / (SQRT3 * R) - row * 0.5
	return _cube_round(col, row)


func _cube_round(qf: float, rf: float) -> Vector2i:
	var x := qf
	var z := rf
	var y := -x - z
	var rx := roundf(x)
	var ry := roundf(y)
	var rz := roundf(z)
	var dx := absf(rx - x)
	var dy := absf(ry - y)
	var dz := absf(rz - z)
	if dx > dy and dx > dz:
		rx = -ry - rz
	elif dy > dz:
		ry = -rx - rz
	else:
		rz = -rx - ry
	return Vector2i(int(rx), int(rz))


func has_tile(p: Vector2i) -> bool:
	return tiles.has(p)


func tile_at(p: Vector2i) -> Dictionary:
	return tiles.get(p, {})


func tile_top(p: Vector2i) -> float:
	var t = tiles.get(p)
	return t.height if t != null else 0.0


func altura_do_relevo(p: Vector2i) -> float:
	# Quanto a geometria desta casa sobe acima do tampo dela. A névoa usa este número para pousar a
	# tinta: com a tinta presa no tampo + 0,06, o pico de 1,05 da serra atravessava a névoa das casas
	# desconhecidas e denunciava o relevo. Número sai do mesmo lugar que desenha o cume.
	var t = tiles.get(p)
	return float(t.get("relief", 0.0)) if t != null else 0.0


func cumes_da_casa(p: Vector2i) -> Array:
	# Parâmetros dos cumes de uma casa de montanha. Vazio para qualquer outro bioma. Serve à prova
	# headless, que confere a conta de triângulos da serra sem reconstruir a malha.
	var t = tiles.get(p)
	if t == null:
		return []
	return _cumes(t)


func faces_do_cume() -> int:
	# Cada cume custa LADOS_DO_CUME faces de encosta (dois triângulos) mais LADOS_DO_CUME de ápice.
	return LADOS_DO_CUME * 3


func cristas_da_casa(p: Vector2i) -> Array:
	# Uma crista por aresta dividida com outra casa de montanha. Vazio em qualquer outro bioma e no
	# caso de montanha cercada de terra ou de mar. Serve à prova headless, que confere a conta de
	# triângulos da cordilheira sem reconstruir a malha.
	var t = tiles.get(p)
	if t == null:
		return []
	return _cristas(t)


func faces_da_crista() -> int:
	# A muralha custa CRISTA_PASSOS trechos, e cada trecho gasta dois triângulos: uma meia-água só,
	# porque a outra metade é desenhada pela casa vizinha do outro lado da aresta.
	return CRISTA_PASSOS * 2


func tile_at_ray(origem: Vector3, direcao: Vector3) -> Vector2i:
	# Escolhe a casa pela face de cima e não pelo plano do chão. Com o relevo em degraus o tampo fica
	# até 1,90 acima do mar e mirar no chão jogava o clique na casa de trás: o desvio chegava a 1,5
	# casa, mais que a meia largura de 0,75. Aqui cada candidata é testada no próprio nível do tampo e
	# vence a que o raio cruza primeiro. O disco de raio 3 em volta da casa do chão basta, porque o
	# desvio máximo é 1,5 casa.
	var chao = Plane(Vector3.UP, 0.0).intersects_ray(origem, direcao)
	if chao == null:
		return Vector2i(-999, -999)
	var central: Vector2i = world_to_tile(chao)
	if absf(direcao.y) < 0.00001:
		return central
	var melhor := central
	var melhor_t := INF
	for dq: int in range(-3, 4):
		for dr: int in range(maxi(-3, -dq - 3), mini(3, -dq + 3) + 1):
			var casa := Vector2i(central.x + dq, central.y + dr)
			if not tiles.has(casa):
				continue
			var t := (tile_top(casa) - origem.y) / direcao.y
			if t <= 0.0 or t >= melhor_t:
				continue
			var ponto := origem + direcao * t
			if world_to_tile(ponto) == casa:
				melhor_t = t
				melhor = casa
	if not tiles.has(melhor):
		return Vector2i(-999, -999)
	return melhor


func is_passable(p: Vector2i) -> bool:
	var t = tiles.get(p)
	if t == null or t.water:
		return false
	if t.type == "montanha":
		return false
	return true


func neighbors(p: Vector2i) -> Array:
	var out := []
	for d in DIRS:
		var n: Vector2i = p + d
		if tiles.has(n):
			out.append(n)
	return out


func find_path(from: Vector2i, to: Vector2i, max_steps: int) -> Array:
	if from == to or not is_passable(to):
		return []
	var frontier := [from]
	var came := {from: from}
	var depth := {from: 0}
	while not frontier.is_empty():
		var current: Vector2i = frontier.pop_front()
		if current == to:
			break
		if depth[current] >= max_steps:
			continue
		for n in neighbors(current):
			if came.has(n) or not is_passable(n):
				continue
			came[n] = current
			depth[n] = depth[current] + 1
			frontier.append(n)
	if not came.has(to):
		return []
	var path := []
	var step: Vector2i = to
	while step != from:
		path.push_front(step)
		step = came[step]
	return path


func land_tiles() -> Array:
	var out := []
	for p in tiles.keys():
		if is_passable(p):
			out.append(p)
	return out


func map_bounds() -> Array:
	var min_x := 0.0
	var max_x := 0.0
	var min_z := 0.0
	var max_z := 0.0
	for col in range(width):
		for row in range(height):
			var c := tile_to_world(col, row)
			min_x = minf(min_x, c.x - R * SQRT3)
			max_x = maxf(max_x, c.x + R * SQRT3)
			min_z = minf(min_z, c.z - R)
			max_z = maxf(max_z, c.z + R)
	return [Vector3(min_x, 0.0, min_z), Vector3(max_x, 0.0, max_z)]
