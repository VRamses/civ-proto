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
	# Rocha quente, e nao cinza-azulada. Medido na captura de 09/12/2026: o cinza neutro saia com
	# matiz 212 graus e saturacao 0,06 na tela, porque o ambiente do ceu pinta de azul toda face que
	# nao pega sol direto, e a serra ficava com a mesma luz e o mesmo tom do cascalho da planicie.
	# O R acima do G e o B bem abaixo e que devolvem pedra a ela.
	"montanha": Color(0.50, 0.455, 0.375),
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
var _picos := []                     # centro (Vector2), raio e altura de cada pico da serra
var _faixas_da_serra := []           # [primeiro vertice, quantos] de cada casa de serra na malha
var _normais_da_serra := []          # normal analitica de cada vertice de serra, na ordem da malha
var _conta_vertices := 0             # quantos vertices ja entraram no SurfaceTool desta reconstrucao
var _borda := []                     # centros de quem não é serra: a altura desce até o plano ali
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
	_preparar_serra()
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
		# A serra é uma superfície contínua sobre o mapa inteiro, não um cone por casa: a altura que
		# sobe acima do tampo só existe depois que os picos de todo o mapa estão levantados, então quem
		# preenche este número é _preparar_serra(), com as mesmas funções que desenham.
		return float(t.get("relief", 0.0))
	if String(t.type) == "colina":
		# O domo da colina é o mesmo pico suave de antes.
		return BISEL_ALTURA + 0.14 + 0.02
	return BISEL_ALTURA + 0.02


func _preparar_serra() -> void:
	# Os picos nascem uma vez por mapa, e não por casa: a altura do topo tem que ser a mesma função da
	# posição vista de qualquer casa, senão a aresta dividida ganha degrau e a serra racha em placas.
	_picos.clear()
	_borda.clear()
	var casas := []
	for tile in tiles.values():
		if String(tile.type) == "montanha":
			casas.append(tile)
	if casas.is_empty():
		return
	for tile in casas:
		var c: Vector3 = tile.center
		var n1 := absf(detail.get_noise_2d(c.x * 1.7 + 13.0, c.z * 1.7 - 5.0))
		var n2 := absf(detail.get_noise_2d(c.x * 3.3 - 29.0, c.z * 3.3 + 11.0))
		var n3 := absf(detail.get_noise_2d(c.x * 5.9 + 47.0, c.z * 5.9 - 37.0))
		if n1 > CUME_COLO:
			continue
		var angulo := TAU * n2
		var desvio := Vector3(cos(angulo), 0.0, sin(angulo)) * (CUME_PASSO * n3)
		# Quanto menor o n2, mais larga a encosta: pico estreito demais vira agulha, largo demais vira
		# lomba. A altura anda com o n1, então pico alto é pico estreito, que é a serra de verdade.
		_picos.append({
			"centro": Vector2(c.x + desvio.x, c.z + desvio.z),
			"raio": lerpf(CUME_RAIO_MAX, CUME_RAIO_MIN, n2),
			"altura": lerpf(CUME_BAIXO, CUME_ALTO * 0.94, n1 / CUME_COLO),
		})
	# Casa de serra que ficou longe de todo pico ganha um ombro baixo. Sem isso ela virava laje plana no
	# meio da cordilheira, com quatro arestas vivas em volta, que é o mesmo defeito em outra roupa.
	for tile in casas:
		var c: Vector3 = tile.center
		var q := Vector2(c.x, c.z)
		var perto := false
		for pico in _picos:
			if q.distance_to(pico["centro"]) <= CUME_OMBRO:
				perto = true
				break
		if perto:
			continue
		var n := absf(detail.get_noise_2d(c.x * 2.9 - 61.0, c.z * 2.9 + 23.0))
		_picos.append({
			"centro": q,
			"raio": lerpf(CUME_RAIO_MIN, CUME_RAIO_MAX, n),
			"altura": lerpf(CUME_BAIXO * 0.55, CUME_BAIXO, n) * CUME_OMBRO_ALTURA,
		})
	# A borda é onde a serra encosta em quem não é serra: ali a altura desce até o plano da casa, e é
	# isso que fecha a cordilheira sem parede de pedra caindo na planície.
	for tile in casas:
		var p: Vector2i = tile.pos
		for d in DIRS:
			var viz: Vector2i = p + d
			var t = tiles.get(viz)
			if t != null and String(t.type) == "montanha":
				continue
			var centro_do_viz: Vector3 = tile_to_world(viz.x, viz.y)
			_borda.append(Vector2(centro_do_viz.x, centro_do_viz.z))
	for tile in casas:
		var maior := 0.0
		for ponto in _pontos_da_serra(tile):
			maior = maxf(maior, (ponto as Vector3).y - float(tile.height))
		tile["relief"] = maior


func _borda_da_serra(q: Vector2) -> float:
	# Fator de 0 a 1 que apaga a serra perto de quem não é serra. Só depende da posição, então as duas
	# casas de uma divisa concordam nele. Em 0,90 casa o fator já é zero: a aresta dividida com a
	# planície fica exatamente no plano da casa de serra e não abre degrau na malha.
	if _borda.is_empty():
		return 1.0
	var longe := 99.0
	for b in _borda:
		longe = minf(longe, q.distance_to(b))
	var f := (longe - SERRA_BORDA_PASSO) / SERRA_BORDA_RAIO
	return clampf(1.0 - exp(-f * f), 0.0, 1.0)


func _crista(q: Vector2) -> float:
	# Aspereza em cristas e não em ruído redondo: soma de três oitavas de |ruído|, para a pedra ter
	# ombro e ranhura de profundidade diferente. É contínua na posição, então não abre emenda entre
	# casas. Quem tira o viés da soma de módulo é o piso de 0,35 em altura_no_ponto, não esta função.
	var s := 0.0
	var peso := 0.62
	var escala := SERRA_ASPERO_ESCALA
	for o in range(3):
		var desloc := 17.0 * float(o)
		s += absf(detail.get_noise_2d(q.x * escala + desloc, q.y * escala - desloc)) * peso
		escala *= 2.1
		peso *= 0.5
	return clampf(s, 0.0, 1.0)


func _massa_da_serra(q: Vector2) -> float:
	# Campo contínuo na posição, de 0 a 1: lomba larga, crista média e grão fino. Não consulta casa
	# nenhuma, então duas casas vizinhas concordam na divisa e a serra continua sendo uma superfície só.
	var largo := detail.get_noise_2d(q.x * SERRA_MASSA_ESCALA + 3.0, q.y * SERRA_MASSA_ESCALA - 11.0)
	var medio := absf(detail.get_noise_2d(q.x * SERRA_MASSA_ESCALA * 2.3 - 23.0,
			q.y * SERRA_MASSA_ESCALA * 2.3 + 7.0))
	var fino := absf(detail.get_noise_2d(q.x * SERRA_MASSA_ESCALA * 5.1 + 41.0,
			q.y * SERRA_MASSA_ESCALA * 5.1 - 29.0))
	return clampf((largo * 0.5 + 0.5) * 0.70 + medio * 0.30 + fino * SERRA_BASE_VARIACAO, 0.0, 1.0)


func altura_no_ponto(ponto: Vector3, y_topo: float) -> float:
	# Altura do topo da serra num ponto do mundo, acima do plano da casa. Só depende da posição e do
	# plano, nunca do índice da casa: é essa assinatura que garante a aresta dividida sem degrau.
	# Público porque a prova headless confere com ele que casa vizinha concorda na divisa.
	if _picos.is_empty():
		return y_topo
	var q := Vector2(ponto.x, ponto.z)
	var maior := 0.0
	for pico in _picos:
		var raio: float = pico["raio"]
		var d: float = q.distance_to(pico["centro"])
		if d >= raio:
			continue
		maior = maxf(maior, float(pico["altura"]) * pow(1.0 - d / raio, CUME_QUEDA))
	# Massa da cordilheira: lomba larga de duas a três casas somada a uma linha de cume de uma casa.
	# A laje plana que o autor viu em 09/12/2026 nascia aqui: o piso era quase constante (0,20 a 0,34),
	# então a maior parte da serra era tabuleiro e só os picos se levantavam. Agora a massa vai do piso
	# até SERRA_BASE + SERRA_MASSA, e é ela que desenha a silhueta.
	var base := SERRA_BASE + SERRA_MASSA * _massa_da_serra(q)
	maior = maxf(maior, base)
	var aspereza := (_crista(q) - 0.35) * maior * SERRA_ASPERO
	# Agulha: um espinho estreito no meio de cada pico, somado sobre a massa. Sem ele a cordilheira
	# era um domo com rugas, e domo não lê como montanha por mais sombreamento que leve: quem
	# desenha montanha é a silhueta contra o chão, e ela precisa de ponta. O raio fica dentro do
	# apótema da casa, então a agulha nunca chega na divisa e não abre emenda.
	var agulha := 0.0
	for pico in _picos:
		var alcance: float = minf(float(pico["raio"]), CUME_AGULHA_RAIO)
		var d2: float = q.distance_to(pico["centro"])
		if d2 >= alcance:
			continue
		agulha = maxf(agulha, float(pico["altura"]) * CUME_AGULHA
				* pow(1.0 - d2 / alcance, CUME_AGULHA_QUEDA))
	var alto := maxf(maior + aspereza + agulha, 0.0) * _borda_da_serra(q)
	return y_topo + minf(alto, CUME_ALTO)


func _raio_do_contorno(angulo: float) -> float:
	# Raio do hexágono na direção do ângulo: no canto vale R, no meio da aresta vale o apótema, e entre
	# os dois o valor sai do próprio lado. Assim o contorno cai sempre na aresta, nem em círculo
	# inscrito nem em círculo circunscrito, e a casa vizinha chega aos mesmos pontos.
	var passo := TAU / 6.0
	var desvio := angulo - roundf(angulo / passo) * passo
	return (R * SQRT3 * 0.5) / cos(desvio)


func _raios_dos_aneis() -> Array:
	# Raio de cada anel, do contorno para o centro. O primeiro anel de dentro abre em
	# SERRA_ANEL_EXTERNO e o último fecha em SERRA_ANEL_INTERNO, com os do meio dividindo a diferença:
	# a lista escrita à mão só servia para três anéis e estourava assim que entrasse o quarto.
	var raios := [1.0, SERRA_ANEL_EXTERNO]
	var passo := (SERRA_ANEL_EXTERNO - SERRA_ANEL_INTERNO) / float(maxi(1, SERRA_ANEIS - 2))
	for anel in range(2, SERRA_ANEIS):
		raios.append(SERRA_ANEL_EXTERNO - passo * float(anel - 1))
	raios.resize(SERRA_ANEIS)
	return raios


func _pontos_da_serra(tile: Dictionary) -> Array:
	# SERRA_PONTOS pontos: SERRA_ANEIS anéis de SERRA_LADOS mais o centro. Os do contorno caem
	# exatamente na aresta dividida, então a casa vizinha calcula a mesma altura naqueles pontos e as
	# duas malhas se encontram sem fenda. Com doze pontos por anel a serra tinha facetas de meia casa,
	# que leem como pirâmide de papel; com três anéis de vinte e quatro o campo de altura ainda
	# aparecia como mancha larga, e o que separa a rocha da nuvem é a frequência do relevo.
	var c: Vector3 = tile.center
	var h := float(tile.height)
	var raios := _raios_dos_aneis()
	var pontos := []
	for anel in range(SERRA_ANEIS):
		for i in range(SERRA_LADOS):
			var angulo := TAU * float(i) / float(SERRA_LADOS) - deg_to_rad(30.0)
			var raio := _raio_do_contorno(angulo) if anel == 0 else R * float(raios[anel])
			var x := c.x + raio * cos(angulo)
			var z := c.z + raio * sin(angulo)
			pontos.append(Vector3(x, altura_no_ponto(Vector3(x, 0.0, z), h), z))
	pontos.append(Vector3(c.x, altura_no_ponto(c, h), c.z))
	return pontos

func _rebuild_meshes() -> void:
	if land_mesh == null:
		land_mesh = MeshInstance3D.new()
		land_mesh.name = "Terreno"
		add_child(land_mesh)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_faixas_da_serra.clear()
	_normais_da_serra.clear()
	_conta_vertices = 0
	_medir_faixas_da_agua()
	for tile in tiles.values():
		_add_tile_geometry(st, tile)
	st.generate_normals()
	land_mesh.mesh = _com_normais_da_serra(st.commit())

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
# Serra. Até 08/12/2026 cada casa de montanha levantava o próprio cone com o pé no contorno dela. A
# captura daquele dia mostrou o defeito dessa ideia: onze domos do mesmo tamanho enfileirados, com um
# vinco escuro em cada aresta dividida, porque cone por casa sempre fecha no contorno da casa. Agora o
# topo da serra é uma função da posição no mundo, e não um objeto por hexágono: um punhado de picos
# espalhados pelo mapa levanta uma superfície só, que atravessa as casas sem emenda. Duas casas
# vizinhas chegam à aresta dividida com a mesma altura por construção, e a cordilheira lê como massa
# contínua. Quem faz a silhueta é a diferença de altura entre picos, não o número de faces.
# O teto era 1,17 e era ele o achatamento: toda ponta que o campo pedia acima disso saía cortada no
# mesmo plano, e numa cordilheira de 83 casas o resultado era um platô de bolinhas. O tampo da casa de
# nível 4 fica em 1,90 de altura, então 2,60 aqui já dá 4,50 de mundo, que é a silhueta que faltava.
const CUME_BAIXO := 0.98            # altura do pico mais baixo, acima do tampo da casa
const CUME_ALTO := 2.60             # teto de altura: nenhum ponto do topo passa disto acima do tampo
const CUME_RAIO_MIN := 1.45         # raio do pico menor: uma casa e um quarto, cume de encosta curta
const CUME_RAIO_MAX := 2.90         # raio do pico maior: quase tres casas, para o cume ter saia larga
const CUME_QUEDA := 1.65            # expoente da encosta: alto perto do apice, saia larga no pe
const CUME_PASSO := 0.55            # o pico sai do centro da casa, para a serra nao ficar em tabuleiro
const CUME_COLO := 0.50             # acima disto a casa e colo e nao cume: serra precisa de vale entre picos
const CUME_OMBRO := 1.30            # distancia em casa abaixo da qual a casa sem pico ganha um ombro baixo
const CUME_OMBRO_ALTURA := 0.46     # quanto o ombro levanta do pico que ele substitui
const SERRA_BASE := 0.14            # altura minima da massa entre dois picos, acima do tampo da casa
const SERRA_NORMAL_PASSO := 0.06    # passo da diferenca finita que mede o gradiente do campo
const SERRA_NORMAL_LIMITE := 2.20   # teto do gradiente: sem ele a quina da casa vira espelho
const SERRA_MASSA := 0.62           # quanto a massa sobe acima do piso: e ela que faz a silhueta da serra
const SERRA_MASSA_ESCALA := 0.55    # frequencia da massa, em casa: lomba de duas a tres casas
const SERRA_BASE_VARIACAO := 0.14   # grao fino da massa, para a pedra nao ficar lisa
const SERRA_ASPERO := 0.34          # aspereza relativa do topo, o que impede a pedra de ser domo liso
const SERRA_ASPERO_ESCALA := 0.85   # frequencia da aspereza, em casa: ranhura mais estreita que a casa
const SERRA_ANEL_EXTERNO := 0.78    # raio do primeiro anel interno, em fracao do raio da casa
const SERRA_ANEL_INTERNO := 0.44    # raio do segundo anel, ja no miolo da casa
const CUME_AGULHA := 0.44         # quanto do pico vira espinho acima da massa, em fracao da altura
const CUME_AGULHA_RAIO := 0.34      # raio do espinho, em casa: dentro do apotema, nunca toca a divisa
const CUME_AGULHA_QUEDA := 1.70     # expoente da queda do espinho: alto na ponta, curto na base
const SERRA_ANEIS := 4              # contorno, tres aneis internos e o centro: ver _pontos_da_serra
const SERRA_PONTOS := SERRA_LADOS * SERRA_ANEIS + 1  # os aneis de SERRA_LADOS mais o centro
const SERRA_BORDA_PASSO := 0.90     # onde a serra comeca a descer ate o plano da casa, em casa
const SERRA_BORDA_RAIO := 1.05      # largura da faixa de descida, em casa
const SERRA_LADOS := 36             # pontos por anel: seis por aresta, canto e meio de aresta incluidos
const SERRA_FACES := SERRA_LADOS * (SERRA_ANEIS * 2 - 1)  # uma faixa por par de aneis mais o leque
const ROCHA_BAIXA := 0.30           # escurecimento do pé da serra, em fração da cor da casa
const ROCHA_ALTA := 0.12            # clareamento do alto: a rocha é cinza, não é branca
# O tampo da serra tem de ficar mais escuro que o cascalho da planície, senão a montanha some no
# chão: medido em 09/12/2026, a razão de luz entre os dois era 0,97, ou seja, a mesma laje clara.
const ESCURECE_MONTANHA := 0.30
# A parede do degrau de serra é o pano vertical que sobra da casa de nível 4 até o vizinho. Ela
# ficava com a mesma cor do tampo e por isso lia como cortina lisa: aqui ela escurece, e só na
# montanha, para o pé da cordilheira ter peso sem sujar o degrau de planície e de colina.
const ESCURECE_PAREDE_DA_SERRA := 0.24
const NIVEL_DA_NEVE := 4            # só a montanha de nível 4 ganha neve, senão vira bolo de açúcar
# Neve só no alto, e num branco puxado para o cinza: com o branco puro do começo o que aparecia na
# captura era um gorro liso e claro, e a neve virava o elemento mais forte do quadro.
const NEVE := Color(0.88, 0.90, 0.92)
const NEVE_FAIXA := 0.34            # largura da faixa de neve: gorro de ponta, não manto
const NEVE_ALTURA_MINIMA := 1.85    # acima disto o topo já é dos mais altos: só esses ganham neve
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

	# Miolo do tampo. Colina vira domo suave; a montanha não tem tampo, porque o pé do cume é o próprio
	# contorno da casa. Até 08/12/2026 a montanha tinha tampo plano com o cone no meio, e a faixa plana
	# e escura em volta do cone era a bandeja hexagonal que o autor rejeitou na captura. Levantar o
	# miolo dela também já foi tentado e dava hexágono claro em relevo com um pico no meio, placa com
	# dente. Nenhum pico daqui pode passar de CUME_ALTO, senão a casa de nível 3 e a de nível 4 empatam
	# na silhueta.
	var e_montanha := String(tile.type) == "montanha"
	if e_montanha:
		# A parede da montanha e o pano vertical que sobra do nivel alto ate o vizinho mais baixo, e
		# ela e alta demais para ter a cor do tampo: sem este degrau de tom o pe da cordilheira lia
		# como cortina lisa, com 0,88 da luz do topo.
		side = side.darkened(ESCURECE_PAREDE_DA_SERRA)
	var peak := 0.0
	if tile.type == "colina":
		peak = 0.14

	# Tampo com bisel: o miolo sobe BISEL_ALTURA e o anel da borda fica no nível da casa, então cada
	# um dos seis lados do tampo ganha normal inclinada própria. Sem o bisel todo topo é horizontal,
	# cai na mesma banda de luz e a rampa de três bandas não tem o que quantizar: o mapa inteiro vira
	# um plano de placas planas. A água fica sem bisel de propósito, para a superfície ser um plano.
	var bisel := 0.0 if (tile.water or e_montanha) else BISEL_ALTURA
	var raio_miolo := 1.0 if (tile.water or e_montanha) else BISEL_RAIO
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
			_v(st, a)
			st.set_uv(casa)
			st.set_uv2(uv)
			st.set_color(cor_bisel)
			_v(st, b)
			st.set_uv(casa)
			st.set_uv2(uv)
			st.set_color(cor_bisel)
			_v(st, bi)
			st.set_uv(casa)
			st.set_uv2(uv)
			st.set_color(cor_bisel)
			_v(st, a)
			st.set_uv(casa)
			st.set_uv2(uv)
			st.set_color(cor_bisel)
			_v(st, bi)
			st.set_uv(casa)
			st.set_uv2(uv)
			st.set_color(cor_bisel)
			_v(st, ai)
	# Miolo do tampo: leque de seis triângulos do centro até o anel de cima. A montanha não tem leque,
	# porque o pé do cume já vai do centro até a aresta.
	for i in range(0 if e_montanha else 6):
		var a := _corner(c, i, R * raio_miolo) + Vector3(0.0, y_anel, 0.0)
		var b := _corner(c, i + 1, R * raio_miolo) + Vector3(0.0, y_anel, 0.0)
		st.set_uv(casa)
		st.set_uv2(uv)
		st.set_color(top)
		_v(st, Vector3(c.x, y_centro, c.z))
		st.set_uv(casa)
		st.set_uv2(uv)
		st.set_color(top)
		_v(st, a)
		st.set_uv(casa)
		st.set_uv2(uv)
		st.set_color(top)
		_v(st, b)

	# Serra da casa: o topo é uma superfície contínua sobre o mapa todo, e não um cone preso dentro da
	# casa. Vinte e cinco vértices por casa de serra, com o anel do contorno caindo na aresta dividida,
	# de modo que a casa vizinha calcule ali a mesma altura. O topo começa no plano da casa (y_anel),
	# então a casa continua fechada e a serra não precisa de fundo.
	if e_montanha:
		_desenhar_serra(st, tile, uv, casa, top)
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
		_v(st, a1)
		st.set_uv(casa)
		st.set_uv2(uv)
		st.set_color(cor_topo)
		_v(st, b1)
		st.set_uv(casa)
		st.set_uv2(uv)
		st.set_color(cor_pe)
		_v(st, b0)
		st.set_uv(casa)
		st.set_uv2(uv)
		st.set_color(cor_topo)
		_v(st, a1)
		st.set_uv(casa)
		st.set_uv2(uv)
		st.set_color(cor_pe)
		_v(st, b0)
		st.set_uv(casa)
		st.set_uv2(uv)
		st.set_color(cor_pe)
		_v(st, a0)


func normal_da_serra(ponto: Vector3, y_topo: float) -> Vector3:
	# Normal do campo de altura, e não a normal plana do triângulo. A normal plana transformava a
	# pedra em vidro quebrado na captura de 09/12/2026: cada triângulo pegava um tom de luz próprio e
	# a encosta virava caleidoscópio. O gradiente é contínuo na posição, então duas casas vizinhas
	# concordam tambem na luz e a montanha le como pedra esculpida.
	# Público porque a prova headless compara com esta função a normal que chegou à malha.
	var dx := (altura_no_ponto(ponto + Vector3(SERRA_NORMAL_PASSO, 0.0, 0.0), y_topo)
			- altura_no_ponto(ponto - Vector3(SERRA_NORMAL_PASSO, 0.0, 0.0), y_topo))
	dx /= 2.0 * SERRA_NORMAL_PASSO
	var dz := (altura_no_ponto(ponto + Vector3(0.0, 0.0, SERRA_NORMAL_PASSO), y_topo)
			- altura_no_ponto(ponto - Vector3(0.0, 0.0, SERRA_NORMAL_PASSO), y_topo))
	dz /= 2.0 * SERRA_NORMAL_PASSO
	# Na aresta da casa o campo cai a pique e o gradiente estoura: limitado para a encosta não virar
	# espelho preto.
	dx = clampf(dx, -SERRA_NORMAL_LIMITE, SERRA_NORMAL_LIMITE)
	dz = clampf(dz, -SERRA_NORMAL_LIMITE, SERRA_NORMAL_LIMITE)
	var n := Vector3(-dx, 1.0, -dz).normalized()
	if n.y < 0.15:
		return Vector3.UP
	return n


func _face_da_serra(st: SurfaceTool, uv: Vector2, casa: Vector2, pontos: Array, cores: Array,
		normais: Array) -> void:
	# Igual ao _face, mas cada vértice leva a normal do campo em vez da normal do triângulo. As
	# normais ficam guardadas na ordem em que entram na malha, para o remendo depois do commit.
	for i in range(3):
		st.set_uv(casa)
		st.set_uv2(uv)
		st.set_color(cores[i])
		st.set_normal(normais[i])
		_v(st, pontos[i])
		_normais_da_serra.append(normais[i])


func _com_normais_da_serra(malha: ArrayMesh) -> ArrayMesh:
	# O generate_normals do SurfaceTool media a normal de cada triângulo e sobrescrevia a do campo.
	# Aqui as normais da serra voltam por cima, nas faixas de vértice que o _desenhar_serra anotou.
	if _faixas_da_serra.is_empty() or malha == null or malha.get_surface_count() == 0:
		return malha
	var dados := malha.surface_get_arrays(0)
	var normais: PackedVector3Array = dados[Mesh.ARRAY_NORMAL]
	var prontas: PackedVector3Array = normais.duplicate()
	var k := 0
	for faixa in _faixas_da_serra:
		var inicio: int = int(faixa[0])
		var quantos: int = int(faixa[1])
		for i in range(quantos):
			if k >= _normais_da_serra.size():
				break
			prontas[inicio + i] = _normais_da_serra[k]
			k += 1
	dados[Mesh.ARRAY_NORMAL] = prontas
	var nova := ArrayMesh.new()
	nova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dados)
	return nova


func _desenhar_serra(st: SurfaceTool, tile: Dictionary, uv: Vector2, casa: Vector2,
		 top: Color) -> void:
	var pontos := _pontos_da_serra(tile)
	if pontos.is_empty():
		return
	var h := float(tile.height)
	var nivel := int(tile.get("level", 3))
	var cores := []
	var normais := []
	for ponto in pontos:
		cores.append(cor_da_serra(top, (ponto as Vector3).y - h, nivel))
		normais.append(normal_da_serra(ponto, h))
	var inicio: int = _conta_vertices
	# Uma faixa por par de anéis: do contorno para o primeiro anel, e do primeiro para o segundo. Cada
	# quadrilátero sai em dois triângulos, e agora cada vértice leva a normal do campo, então a divisa
	# entre eles não aparece nem no tom.
	for faixa in range(SERRA_ANEIS - 1):
		var fora := SERRA_LADOS * faixa
		var dentro := SERRA_LADOS * (faixa + 1)
		for i in range(SERRA_LADOS):
			var j := (i + 1) % SERRA_LADOS
			var b0: Vector3 = pontos[fora + i]
			var b1: Vector3 = pontos[fora + j]
			var a0: Vector3 = pontos[dentro + i]
			var a1: Vector3 = pontos[dentro + j]
			_face_da_serra(st, uv, casa, [b0, b1, a1],
					[cores[fora + i], cores[fora + j], cores[dentro + j]],
					[normais[fora + i], normais[fora + j], normais[dentro + j]])
			_face_da_serra(st, uv, casa, [b0, a1, a0],
					[cores[fora + i], cores[dentro + j], cores[dentro + i]],
					[normais[fora + i], normais[dentro + j], normais[dentro + i]])
	# Leque do anel interno até o centro: o anel é convexo, então nenhum triângulo sai virado.
	var ultimo := SERRA_LADOS * (SERRA_ANEIS - 1)
	var indice_do_centro := SERRA_PONTOS - 1
	var centro: Vector3 = pontos[indice_do_centro]
	var cor_centro: Color = cores[indice_do_centro]
	for i in range(SERRA_LADOS):
		var j := (i + 1) % SERRA_LADOS
		_face_da_serra(st, uv, casa, [pontos[ultimo + i], pontos[ultimo + j], centro],
				[cores[ultimo + i], cores[ultimo + j], cor_centro],
				[normais[ultimo + i], normais[ultimo + j], normais[indice_do_centro]])
	_faixas_da_serra.append([inicio, _conta_vertices - inicio])


func cor_da_serra(top: Color, acima: float, nivel: int) -> Color:
	# A rocha escurece no pé e clareia no alto: é a altura que dá volume à encosta, porque a rampa de
	# luz do shader só separa faces. Alfa zero porque esse canal é a marca de água do terreno.
	var f := clampf(acima / CUME_ALTO, 0.0, 1.0)
	var cor: Color = top.darkened(ROCHA_BAIXA).lerp(top.lightened(ROCHA_ALTA), pow(f, 0.75))
	if nivel >= NIVEL_DA_NEVE and acima >= NEVE_ALTURA_MINIMA:
		var neve := NEVE.srgb_to_linear()
		cor = cor.lerp(neve, clampf((acima - NEVE_ALTURA_MINIMA) / NEVE_FAIXA, 0.0, 1.0))
	cor.a = 0.0
	return cor
func _v(st: SurfaceTool, ponto: Vector3) -> void:
	# O canal de normal é decidido no primeiro vértice da malha. Sem esta linha o set_normal da
	# encosta é recusado sempre que a primeira casa do mapa não passa pelo _face, que é o caso da água.
	if _conta_vertices == 0:
		st.set_normal(Vector3.UP)
	# Todo vértice do terreno entra por aqui para a malha saber em que índice de vértice cada peça
	# começa. O SurfaceTool não devolve a contagem, e sem a contagem o remendo das normais da serra não
	# acha o lugar certo na malha pronta.
	st.add_vertex(ponto)
	_conta_vertices += 1


func _face(st: SurfaceTool, uv: Vector2, casa: Vector2, pontos: Array, cores: Array) -> void:
	# A normal geométrica entra aqui para a malha abrir o canal de normal já no primeiro vértice: sem
	# isso o set_normal da encosta é recusado pelo SurfaceTool. O generate_normals recalcula esta mesma
	# normal depois, então o valor daqui só serve de marcador.
	var a: Vector3 = pontos[0]
	var b: Vector3 = pontos[1]
	var c: Vector3 = pontos[2]
	var n: Vector3 = (b - a).cross(c - a)
	n = n.normalized() if n.length() > 0.000001 else Vector3.UP
	for i in range(3):
		st.set_uv(casa)
		st.set_uv2(uv)
		st.set_color(cores[i])
		st.set_normal(n)
		_v(st, pontos[i])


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


func pontos_da_serra(p: Vector2i) -> Array:
	# Os SERRA_PONTOS vértices do topo de uma casa de serra, já com a altura calculada. Vazio para
	# qualquer outro bioma. Serve à prova headless, que confere altura, emenda e contagem de triângulos
	# sem reconstruir a malha.
	var t = tiles.get(p)
	if t == null or String(t.type) != "montanha":
		return []
	return _pontos_da_serra(t)


func faces_da_serra() -> int:
	# Cada casa de serra custa duas faixas de anel e o leque do centro, SERRA_FACES no total.
	return SERRA_FACES


func faixas_da_serra() -> Array:
	# Onde cada casa de serra entrou na malha, em vértice: a prova usa isso para separar as faces
	# de terra, que continuam com normal plana, das faces de encosta, que levam normal do campo.
	return _faixas_da_serra


func picos_da_serra() -> int:
	# Quantos picos o mapa levantou. A prova usa para garantir que a serra não ficou chata.
	return _picos.size()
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
