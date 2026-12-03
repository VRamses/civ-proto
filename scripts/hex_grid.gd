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
	var quantos := CUMES_MIN + (1 if n2 > 0.44 else 0)
	quantos = mini(quantos, CUMES_MAX)
	# A crista segue um dos três eixos do hexágono (0, 60 ou 120 graus): os cumes de casas vizinhas
	# alinham e a serra lê como cordilheira, em vez de fileira de cones soltos.
	var angulo := deg_to_rad(60.0 * float(int(n3 * 2.999)))
	var dir := Vector3(cos(angulo), 0.0, sin(angulo))
	var perp := Vector3(-dir.z, 0.0, dir.x)
	var altura_alta := CUME_BAIXO + (CUME_ALTO - CUME_BAIXO) * (0.55 + 0.45 * n1)
	var meio := float(quantos - 1) * 0.5
	var principal := int(round(meio))
	for k in range(quantos):
		# Semente própria de cada cume: altura, raio, giro e desvio do ápice não podem andar juntos,
		# senão os três cumes da mesma casa ficam idênticos e a serra volta a parecer carimbo.
		var semente := absf(sin(float(k) * 12.9898 + n3 * 78.233 + c.x * 3.7 + c.z * 5.1))
		var deslocamento := (float(k) - meio) * PASSO_DO_CUME
		var fora := (n3 - 0.5) * 0.10 * (float(k) - meio)
		var centro := c + dir * deslocamento + perp * fora
		var altura := altura_alta
		if k != principal:
			altura = altura_alta * (0.64 + 0.22 * semente)
		cumes.append({
			"centro": centro,
			"altura": altura,
			"raio": RAIO_DO_CUME * (0.86 + 0.26 * semente),
			"giro": n1 * TAU + float(k) * 0.7,
			"desvio": perp * ((semente - 0.5) * 2.0 * DESVIO_DO_APICE),
		})
	return cumes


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
const TEXTURA_CONTRASTE := 1.60
const TEXTURA_LONGE := 0.30
const ONDULACAO := 0.16
# Falso relevo: o gradiente de um grão de luz entra no albedo e o topo plano do hexágono ganha sombra
# e brilho de terreno acidentado. É o que dá forma ao mapa enquanto não existe altura por casa.
const RELEVO := 0.30
const RELEVO_ESCALA := 4.2
# Diferença de brilho entre hexágonos vizinhos: identidade de cada casa, sem virar xadrez colorido.
const VARIACAO_TOM := 0.08
# Diferença de brilho em escala de província, uns 18 hexágonos de diâmetro.
const MANCHA_REGIONAL := 0.06
# Exposição da rampa de luz do terreno. Com 1.0 a captura de abertura media planície em 69% de valor;
# com 0.45 a mesma casa cai para 53%, que é a faixa de Civilization V e a que 02-arte.md pede no render.
const EXPOSICAO := 0.45
# Enchimento quente nas faces viradas para longe do sol: sem ele a face na sombra fica azul-céu.
const PISO_DE_LUZ := 0.55
# Escurecimento das duas faces da parede lateral do hexágono, em fração da cor do topo.
const BISEL_ALTURA := 0.03          # quanto o miolo do tampo sobe em relação à borda da casa
const BISEL_RAIO := 0.88            # raio do miolo, em fração do raio do hexágono
const ESCURECE_BISEL := 0.0         # a face do bisel entra com a cor do miolo: quem separa é a luz, não o tom
const ESCURECE_LATERAL := 0.0
const ESCURECE_LATERAL2 := 0.0

# Serra. Cada casa de montanha desenha dois ou três cumes numa crista curta, em vez de um cone só.
# A leitura de serra em Civilization V não vem da cor do pico, vem da silhueta: vários cumes
# alinhados, uma face iluminada contra uma face na sombra, e o cinza da rocha escurecendo só na base.
# O cone único de antes lia como "tenda pálida com parede preta", que foi o defeito apontado.
const CUMES_MIN := 2                # cumes por casa de montanha, no mínimo
const CUMES_MAX := 3                # e no máximo, para a casa não virar formigueiro de picos
const PASSO_DO_CUME := 0.30         # distância entre dois cumes, em raio de casa: as bases se sobrepõem
const RAIO_DO_CUME := 0.48          # raio da base de um cume, em raio de casa
const LADOS_DO_CUME := 5            # cinco lados: cada face pega um ângulo de luz próprio
const OMBRO_DO_CUME := 0.54         # raio do ombro, em fração do raio da base
const ALTURA_DO_OMBRO := 0.52       # altura do ombro, em fração da altura do cume
const CUME_BAIXO := 0.40            # altura do cume mais baixo, acima do tampo da casa
const CUME_ALTO := 1.06             # altura do cume mais alto: base larga e cume baixo lê como serra, não como espeto
const DESVIO_DO_APICE := 0.09       # o ápice sai do eixo do cume, para a serra não virar fileira de tendas
const ROCHA_BAIXA := 0.42           # escurecimento da base do cume, em fração da cor da casa
const ROCHA_ALTA := 0.16            # clareamento do ápice: a rocha é cinza, não é preta
const ESCURECE_MONTANHA := 0.45     # o tampo da casa de montanha é rocha, não é o cinza claro do mapa
const NIVEL_DA_NEVE := 4            # só a montanha de nível 4 ganha neve, senão vira bolo de açúcar
const NEVE := Color(0.82, 0.86, 0.92)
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

	# Pico no centro: montanha vira cone, colina vira domo suave. O pico da montanha é baixo de
	# propósito: com 0,85 a 1,55 por cima do nível 3 a serra ficava com 2,9 de altura, o dobro do
	# degrau, e a silhueta deixava de dizer qual casa é nível 3 e qual é nível 4. Agora a altura de
	# uma montanha é quase toda o nível dela, e o miolo desconta as encostas.
	# Pico no centro: colina vira domo suave. Montanha deixou de ser pico único: o tampo dela é plano
	# e a serra nasce dos cumes desenhados no fim desta função, para a casa ter crista e não tenda.
	var peak := 0.0
	if tile.type == "colina":
		peak = 0.14
	var desvio := Vector3.ZERO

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
		st.add_vertex(Vector3(c.x + desvio.x, y_centro, c.z + desvio.z))
		st.set_uv(casa)
		st.set_uv2(uv)
		st.set_color(top)
		st.add_vertex(a)
		st.set_uv(casa)
		st.set_uv2(uv)
		st.set_color(top)
		st.add_vertex(b)

	# Serra da casa: dois ou três cumes sobre o tampo plano, cada um com base, ombro e ápice, e com
	# cor própria por altura. A base pousa no plano do miolo (y_anel), então a casa continua fechada
	# e o cume não precisa de fundo.
	if tile.type == "montanha":
		_desenhar_cumes(st, tile, y_anel, uv, casa, top)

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
	var neve := int(tile.get("level", 3)) >= NIVEL_DA_NEVE
	var cor_base: Color = top.darkened(ROCHA_BAIXA)
	var cor_ombro: Color = top.darkened(ROCHA_BAIXA * 0.4)
	var cor_topo: Color = top.lightened(ROCHA_ALTA)
	for cume in cumes:
		var centro: Vector3 = cume["centro"]
		var altura: float = float(cume["altura"])
		var raio: float = float(cume["raio"])
		var giro: float = float(cume["giro"])
		var desvio: Vector3 = cume["desvio"]
		var apice := Vector3(centro.x + desvio.x, y_anel + altura, centro.z + desvio.z)
		# Neve só no cume mais alto das casas de nível alto: no resto a rocha fica cinza, porque neve
		# em toda montanha vira bolo de açúcar e apaga a diferença entre nível 3 e nível 4.
		var cor_do_apice := cor_topo
		if neve and absf(altura - maior) < 0.02:
			# Alfa zero de propósito: o canal alfa da cor do vértice é a marca de água do terreno, e a
			# neve entrava com alfa 1, então o cume nevado saía com o tom do mar em vez de branco.
			cor_do_apice = NEVE.srgb_to_linear()
			cor_do_apice.a = 0.0
		for i in range(LADOS_DO_CUME):
			var a0 := _ponto_do_cume(centro, raio, giro, i, y_anel)
			var b0 := _ponto_do_cume(centro, raio, giro, i + 1, y_anel)
			var a1 := _ponto_do_cume(centro, raio * OMBRO_DO_CUME, giro, i,
				y_anel + altura * ALTURA_DO_OMBRO)
			var b1 := _ponto_do_cume(centro, raio * OMBRO_DO_CUME, giro, i + 1,
				y_anel + altura * ALTURA_DO_OMBRO)
			# Encosta: base escura embaixo, ombro médio em cima. O gradiente de cor por altura é o
			# que deixa a altitude legível sem contar casa por casa, e a face fica com normal própria
			# para a rampa de três bandas separar o lado iluminado do lado na sombra.
			_face(st, uv, casa, [a0, b0, b1], [cor_base, cor_base, cor_ombro])
			_face(st, uv, casa, [a0, b1, a1], [cor_base, cor_ombro, cor_ombro])
			_face(st, uv, casa, [a1, b1, apice], [cor_ombro, cor_ombro, cor_do_apice])


func _ponto_do_cume(centro: Vector3, raio: float, giro: float, i: int, y: float) -> Vector3:
	var angulo := giro + TAU * float(i) / float(LADOS_DO_CUME)
	return Vector3(centro.x + raio * cos(angulo), y, centro.z + raio * sin(angulo))


func _face(st: SurfaceTool, uv: Vector2, casa: Vector2, pontos: Array, cores: Array) -> void:
	for i in range(3):
		st.set_uv(casa)
		st.set_uv2(uv)
		st.set_color(cores[i])
		st.add_vertex(pontos[i])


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
