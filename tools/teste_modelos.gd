extends SceneTree
# Prova das peças de modelo: o conversor de GLB do forma, a cor por regra, o cache, as medidas de
# escala e assentamento, os tetos e a degradação quando falta peça. Não monta cena: mede a malha
# que o módulo devolve, e a tabela medida sai no log para alimentar docs/estudio/60-modelos-3d.md.
# Roda sem tela: Godot --headless --path . --script tools/teste_modelos.gd --quit

const Modelos := preload("res://scripts/modelos3d.gd")
const CAMINHO_UNIDADES := "res://data/sim/unidades.json"
const CAMINHO_EXCLUSIVAS := "res://data/sim/unidades-exclusivas.json"
const CAMINHO_MELHORIAS := "res://data/sim/melhorias.json"
const PASTA := "res://assets/modelos/%s.glb"

# Os arquétipos de unidade e as oito peças de cenário, na ordem em que o módulo os trata: a
# árvore, a rocha e as seis melhorias de terreno que a casa erguida desenha no mapa (as três da
# fase 17 e as três da fatia 11: pasto, estrada e porto).
const DE_UNIDADE := ["guerreiro", "lanceiro", "arqueiro", "civil", "colono", "montado", "cavalo_leve", "cerco", "galera", "aereo", "helice", "drone", "blindado", "elefante", "carro", "mecha", "canhao", "veleiro", "mosquete", "espadachim", "batedor", "fundibulario", "piqueiro", "legiao", "besteiro", "arqueiro_longo", "atlatlista", "fuzileiro"]
const DE_CENARIO := ["arvore", "rocha", "fazenda", "mina", "serraria", "pasto", "estrada", "porto"]

# As classes de altura que o módulo cobra. As três unidades aéreas ganharam peça própria em
# 08/12/2026 (jato e drone no aéreo, helicóptero na hélice) e a dívida declarada virou prova de
# cobertura: o mapeamento é conferido contra o esperado, e não mais contra o arqueiro emprestado.
const CLASSES_DE_UNIDADE := ["aereo", "blindado", "canhao", "carro", "cercado", "civil", "combate", "elefante", "mecha", "montado", "naval"]
const AEREAS := ["drone_de_combate", "helicoptero", "jato"]

const DONO_A := Color(0.18, 0.45, 0.22)
const DONO_B := Color(0.62, 0.18, 0.16)

# O catálogo medido na árvore: as 26 unidades de data/sim/unidades.json mais as 8 de
# unidades-exclusivas.json dão 34, e as 34 têm peça própria. As duas que a doc registrava sem peça
# hoje desenham: o hussardo usa o cavalo_leve e a infantaria usa o mosquete. O número é contrato, e
# não resto: unidade nova sem peça cai na prova da marca, e catálogo que cresce de propósito obriga a
# revisar esta constante em vez de passar calado.
const UNIDADES_DO_CATALOGO := 34

# A cor do vértice não volta da malha igual ao produto exato: o vértice guarda a cor em 8 bits por
# canal, então um valor pedido de 0.261 pode voltar até um degrau de 1/255 longe. A prova do tampo do
# prato compara canal por canal dentro desse degrau, e imprime o desvio medido do lado do esperado:
# arredondamento de 8 bits fica na casa de 0.002, e fator de tampo faltando erra 0.08, quarenta vezes
# a folga. Se o desvio passar da folga, a cor está errada de verdade e a prova cai com o número na mão.
const TOLERANCIA_DE_COR_DA_MALHA := 1.0 / 255.0

# Total esperado de provas: o N é um contrato, não um acidente da máquina.
# Uma prova que aborta antes de contar (SCRIPT ERROR na avaliação do argumento
# do _ok, por exemplo) não soma em provas nem em falhas, então só o total
# entrega o aborto.
# 301 = os 275 anteriores mais as sete provas do colono, as dezoito do prato de posse e a do prato
# ausente.
const TOTAL_ESPERADO := 316

var falhas := 0
var provas := 0


func _initialize() -> void:
	print("== teste das peças de modelo ==")
	_medir()
	_conferir_catalogo()
	_conferir_carga()
	_conferir_cor_por_normal()
	_conferir_cache_e_material()
	_conferir_cor_do_dono()
	_conferir_cor_autoral()
	_conferir_peca_ausente()
	_conferir_cenario()
	_conferir_arquivo()
	_conferir_classe()
	_conferir_escala()
	_conferir_envelope()
	_conferir_leitura_de_lado()
	_conferir_voo()
	_conferir_sombra()
	_conferir_melhoria()
	_conferir_colono()
	_conferir_base()
	print("")
	if provas != TOTAL_ESPERADO:
		print("FALHOU: MODELOS: contou %d provas, esperava %d" % [provas, TOTAL_ESPERADO])
		falhas += 1
	print("provas: %d | falhas: %d" % [provas, falhas])
	if falhas > 0:
		print("TESTE DAS PEÇAS FALHOU")
		quit(1)
	else:
		print("TESTE DAS PEÇAS OK")
		quit(0)


func _ok(condicao: bool, texto: String) -> void:
	provas += 1
	if not condicao:
		falhas += 1
		print("FALHA: " + texto)


func _modelos():
	return Modelos.new()


func _ids_do_catalogo() -> Array:
	return _ids_do_arquivo(CAMINHO_UNIDADES)


func _ids_das_exclusivas() -> Array:
	return _ids_do_arquivo(CAMINHO_EXCLUSIVAS)


func _ids_do_arquivo(caminho: String) -> Array:
	var arquivo := FileAccess.open(caminho, FileAccess.READ)
	if arquivo == null:
		return []
	var texto := arquivo.get_as_text()
	arquivo.close()
	var dados = JSON.parse_string(texto)
	if dados == null:
		return []
	var lista: Array = []
	if dados is Dictionary:
		for chave in dados.keys():
			var valor = dados[chave]
			if valor is Dictionary and valor.has("id"):
				lista.append(String(valor["id"]))
	elif dados is Array:
		for item in dados:
			if item is Dictionary and (item as Dictionary).has("id"):
				lista.append(String((item as Dictionary)["id"]))
	return lista


# 1. Cobertura do catálogo: todo id de data/sim/unidades.json cai num arquétipo que existe de
# verdade em assets/modelos/, e nenhum arquétipo mapeado fica sem peça.
func _conferir_catalogo() -> void:
	var m = _modelos()
	var ids := _ids_do_catalogo()
	_ok(ids.size() == 26, "o catálogo tem os vinte e seis ids de unidade (contados %d)" % ids.size())
	var sem_arquetipo: Array = []
	var sem_peca: Array = []
	for id in ids:
		var arquetipo: String = m.arquetipo_de(String(id))
		if arquetipo == "":
			sem_arquetipo.append(id)
		elif not ResourceLoader.exists(PASTA % arquetipo):
			sem_peca.append("%s=%s" % [id, arquetipo])
	_ok(sem_arquetipo.is_empty(), "todo id do catálogo tem arquétipo%s" % _lista("sem %s", sem_arquetipo))
	_ok(sem_peca.is_empty(), "todo arquétipo do catálogo tem GLB em assets/modelos%s" % _lista("sem %s", sem_peca))
	var usados := {}
	for id in ids:
		usados[m.arquetipo_de(String(id))] = true
	# Os ids da base usam vinte e dois arquétipos desde 10/12/2026. O arqueiro longo é unidade
	# exclusiva da Inglaterra (substitui o besteiro) e por isso não entra nesta conta: a peça
	# dele é testada pela lista DE_UNIDADE, e a contagem daqui só olha data/sim/unidades.json.
	# Antes eram vinte e um, quando o colono ganhou peça
	# própria no lugar de repetir o trabalhador: o dono pediu modelos diferentes para os dois. Antes
	# disso, desde 08/12/2026, eram vinte: o mecha e o canhão saíram do cerco, a
	# caravela saiu do barco, que a galera substituiu, o mosqueteiro e a infantaria saíram do arqueiro e
	# do guerreiro, o hussardo saiu do guerreiro para o cavalo leve, o drone de combate saiu do jato para
	# a peça própria, e o espadachim, o batedor, o fundibulário e o piqueiro ganharam peça própria no
	# lugar de repetir o guerreiro. Esta prova existe para travar
	# fragmentação acidental: arquétipo novo só entra quando uma peça nova entra junto.
	_ok(usados.size() == 22,
		"os ids do catálogo cabem nos vinte e dois arquétipos da base (contados %d)" % usados.size())
	var fora: Array = []
	for arquetipo in usados.keys():
		if not DE_UNIDADE.has(String(arquetipo)):
			fora.append(arquetipo)
	_ok(fora.is_empty(), "nenhum id cai em arquétipo inventado%s" % _lista(" fora %s", fora))
	_ok(String(m.arquetipo_de("id_que_nao_existe")) == "",
		"id fora do catálogo devolve arquétipo vazio em vez de chutar um")
	# A cobertura vale para o mapeamento inteiro, e não só para os vinte e seis da base: as oito
	# exclusivas também desenham peça, e nenhuma delas pode cair em arquétipo que não existe.
	var exclusivas := _ids_das_exclusivas()
	_ok(exclusivas.size() == 8,
		"as oito unidades exclusivas do catálogo entram no mapeamento (contadas %d)" % exclusivas.size())
	var sem_peca_geral: Array = []
	var arquivo_inventado: Array = []
	var usados_gerais := {}
	for id in m.ARQUETIPO.keys():
		var arquetipo: String = m.arquetipo_de(String(id))
		usados_gerais[arquetipo] = true
		if arquetipo == "" or not ResourceLoader.exists(PASTA % arquetipo):
			sem_peca_geral.append("%s=%s" % [id, arquetipo])
		if not DE_UNIDADE.has(arquetipo):
			arquivo_inventado.append("%s=%s" % [id, arquetipo])
	_ok(sem_peca_geral.is_empty(),
		"todo id de ARQUETIPO, inclusive as oito exclusivas, tem GLB em assets/modelos%s" % _lista(" sem %s", sem_peca_geral))
	_ok(arquivo_inventado.is_empty(),
		"todo id de ARQUETIPO cai num dos %d arquétipos com peça%s" % [DE_UNIDADE.size(), _lista(" inventou %s", arquivo_inventado)])
	# O elefante de guerra é a primeira exclusiva que não se contenta com o arquétipo da base: ele
	# sai do cavalo e ganha peça própria em 08/12/2026. O carro de guerra faz o mesmo, a nau sai do
	# barco, que a galera substituiu, junto com a caravela, e o guarda imperial sai do guerreiro junto
	# com o hussardo. Por isso o mapeamento inteiro usa vinte e quatro arquétipos, três a mais que os
	# vinte e um que os vinte e seis ids da base usam agora que o canhão, o veleiro, o mosquete, o
	# cavalo leve, o drone, o espadachim, o batedor, o fundibulário, o piqueiro, a legião e o colono
	# entraram.
	_ok(usados_gerais.size() == DE_UNIDADE.size(),
		"o mapeamento inteiro usa os %d arquétipos com peça (contados %d)" % [DE_UNIDADE.size(), usados_gerais.size()])
	# O drone de combate e o jato chegaram iguais no mapa ate 08/12/2026, porque os dois desenhavam a
	# peca aerea do jato. A peca propria do drone e a asa reta, e as duas malhas nao podem voltar a ser
	# a mesma sem que alguem apague o arquetipo novo sem perceber.
	_ok(m.arquetipo_de("drone_de_combate") != m.arquetipo_de("jato"),
		"o drone de combate nao desenha mais a peca do jato (drone em %s, jato em %s)" % [
			m.arquetipo_de("drone_de_combate"), m.arquetipo_de("jato")])
	var caixa_drone: AABB = m.malha_do_corpo("drone", Color.WHITE).get_aabb()
	var caixa_jato: AABB = m.malha_do_corpo("aereo", Color.WHITE).get_aabb()
	_ok(not is_equal_approx(caixa_drone.size.z, caixa_jato.size.z),
		"as duas pecas aereas tem envergadura propria (drone %.3f contra jato %.3f)" % [
			caixa_drone.size.z, caixa_jato.size.z])


# 2. Cada GLB carrega, vira uma superfície com cor de vértice e cabe no teto do papel.
func _conferir_carga() -> void:
	var m = _modelos()
	var sem_cor: Array = []
	var multi_superficie: Array = []
	var fora_do_teto: Array = []
	for arquetipo in DE_UNIDADE + DE_CENARIO:
		var malha: ArrayMesh = m.malha(String(arquetipo), Color.WHITE)
		var triangulos: int = malha.get_faces().size() / 3
		var teto: int = Modelos.TETO_CENARIO if DE_CENARIO.has(arquetipo) else Modelos.teto_da_peca(String(arquetipo))
		if malha.get_surface_count() != 1:
			multi_superficie.append("%s=%d" % [arquetipo, malha.get_surface_count()])
		if triangulos < 6 or triangulos > teto:
			fora_do_teto.append("%s=%d/%d" % [arquetipo, triangulos, teto])
		if not _tem_cor(malha):
			sem_cor.append(arquetipo)
	_ok(multi_superficie.is_empty(), "toda peça vira uma superfície só%s" % _lista(" fora %s", multi_superficie))
	_ok(fora_do_teto.is_empty(), "toda peça cabe no teto de triângulo do papel%s" % _lista(" estourou %s", fora_do_teto))
	var teto_infantaria: int = Modelos.teto_da_peca("espadachim")
	var teto_do_resto: int = Modelos.teto_da_peca("galera")
	_ok(teto_infantaria == Modelos.TETO_DE_INFANTARIA and teto_do_resto == Modelos.TETO_POR_UNIDADE,
		"o teto de 2.500 vale só para a infantaria e o de 1.200 continua no resto (%d e %d)" % [
			teto_infantaria, teto_do_resto])
	_ok(sem_cor.is_empty(), "toda peça chega com cor de vértice%s" % _lista(" sem %s", sem_cor))
	var cores_iguais_ao_vertice := true
	for arquetipo in DE_UNIDADE + DE_CENARIO:
		var malha: ArrayMesh = m.malha(String(arquetipo), Color.WHITE)
		var arrays := malha.surface_get_arrays(0)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var cores: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		if cores.size() != vertices.size():
			cores_iguais_ao_vertice = false
	_ok(cores_iguais_ao_vertice, "a cor tem um valor por vértice em toda peça")
	_ok(m.triangulos("guerreiro") > 0 and m.triangulos_do_id("guerreiro") == m.triangulos("guerreiro"),
		"a contagem por id bate com a contagem por arquétipo")


# 3. A cor sai da normal medida na malha: tampo mais claro que lateral, lateral mais claro que
# fundo. A conta é feita nas dez peças juntas para ter face de fundo em quantidade.
func _conferir_cor_por_normal() -> void:
	var m = _modelos()
	var soma_topo := Vector3.ZERO
	var soma_lateral := Vector3.ZERO
	var soma_fundo := Vector3.ZERO
	var n_topo := 0
	var n_lateral := 0
	var n_fundo := 0
	for arquetipo in DE_UNIDADE + DE_CENARIO:
		var malha: ArrayMesh = m.malha_do_corpo(String(arquetipo), Color.WHITE)
		var arrays := malha.surface_get_arrays(0)
		var normais: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var cores: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		for i in range(cores.size()):
			var normal: Vector3 = normais[i]
			var cor: Color = cores[i]
			var linear := Vector3(cor.r, cor.g, cor.b)
			if normal.y > 0.7:
				soma_topo += linear
				n_topo += 1
			elif normal.y < -0.5:
				soma_fundo += linear
				n_fundo += 1
			else:
				soma_lateral += linear
				n_lateral += 1
	_ok(n_topo > 0 and n_lateral > 0 and n_fundo > 0,
		"as %d peças têm face de tampo, de lateral e de fundo" % (DE_UNIDADE.size() + DE_CENARIO.size()))
	var topo := _luminancia(soma_topo / maxf(1.0, float(n_topo)))
	var lateral := _luminancia(soma_lateral / maxf(1.0, float(n_lateral)))
	var fundo := _luminancia(soma_fundo / maxf(1.0, float(n_fundo)))
	_ok(topo > lateral, "tampo mais claro que lateral (%.4f contra %.4f)" % [topo, lateral])
	_ok(lateral > fundo, "lateral mais clara que fundo (%.4f contra %.4f)" % [lateral, fundo])
	# O fator é o do módulo, não um número solto na prova: se ele mudar, a prova acompanha.
	_ok(is_equal_approx(Modelos.FATOR_DE_TOPO, 1.45) and is_equal_approx(Modelos.FATOR_DE_FUNDO, 0.42),
		"os fatores da regra de cor continuam sendo tampo 1.45 e fundo 0.42")


# 4. A cor autoral da peça modelada no Blender sobrevive à conversão. A legião chega com matiz
# por parte (aço, pele, túnica, ouro) e a peça de forma continua de matiz único, porque a cor dela
# toda sai da tinta da classe. O arqueiro é a referência de peça de forma: em 09/12/2026 o
# guerreiro, o espadachim, o batedor, o fundibulário, o piqueiro e a legião já eram os seis
# soldadinhos do Blender, e o lanceiro virou o sétimo, então a referência de forma passou para o
# arqueiro, que segue desenhado pelo forma e continua de matiz único.
func _conferir_cor_autoral() -> void:
	var m = _modelos()
	var legiao := _matizes(m.malha_do_corpo("legiao", Color.WHITE))
	var forma := _matizes(m.malha_do_corpo("arqueiro", Color.WHITE))
	_ok(legiao >= 5, "a legião carrega pelo menos cinco matizes autorais (mediu %d)" % legiao)
	# Margem de um matiz, nao de tres: a legiao perdeu o escudo vermelho de cinema em 09/12/2026 e
	# ficou com 14 matizes contra 13 do arqueiro. A regra e contra peca monocromatica, e o que ela
	# nao pode e empatar com a peca de tinta unica.
	_ok(legiao >= forma + 1,
		"a legião tem mais matiz que a peça de tinta só, o arqueiro (%d contra %d)" % [legiao, forma])
	# A faixa de time na peça autoral tem de aparecer no alto e não pintar o corpo inteiro: o topo
	# fica mais perto da cor do dono que o pé, nas duas cores de dono.
	var perto_a := _distancia_da_cor(m.malha_do_corpo("legiao", DONO_A), DONO_A, 0.85, 1.0)
	var longe_a := _distancia_da_cor(m.malha_do_corpo("legiao", DONO_A), DONO_A, 0.0, 0.25)
	var perto_b := _distancia_da_cor(m.malha_do_corpo("legiao", DONO_B), DONO_B, 0.85, 1.0)
	var longe_b := _distancia_da_cor(m.malha_do_corpo("legiao", DONO_B), DONO_B, 0.0, 0.25)
	_ok(perto_a < longe_a and perto_b < longe_b,
		"na legião o alto chega mais perto da cor do dono que o pé (%.3f/%.3f e %.3f/%.3f)"
		% [perto_a, longe_a, perto_b, longe_b])


func _distancia_da_cor(malha: ArrayMesh, alvo: Color, de: float, ate: float) -> float:
	# Distância media entre a cor do dono e a cor media da faixa de altura pedida. Serve para provar
	# que a faixa de time pega no alto da peca e nao no corpo inteiro.
	var media := _cor_media_faixa(malha, de, ate)
	return Vector3(media.r - alvo.r * Modelos.ESCALA_DE_TIME, media.g - alvo.g * Modelos.ESCALA_DE_TIME,
		media.b - alvo.b * Modelos.ESCALA_DE_TIME).length()


func _matizes(malha: ArrayMesh) -> int:
	# Conta assinaturas de matiz distintas na malha pintada: a proporção de cada canal dentro da soma
	# dos três, arredondada em quarenta degraus. O fator de tampo e de lateral muda o brilho e não a
	# proporção, então peça de tinta única dá uma assinatura só, e peça autoral multicolorida dá
	# várias.
	var vistas := {}
	if malha.get_surface_count() == 0:
		return 0
	var cores: PackedColorArray = malha.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	for i in range(cores.size()):
		var c: Color = cores[i]
		var soma := c.r + c.g + c.b
		if soma < 0.0001:
			continue
		var chave := "%d-%d-%d" % [
			int(round(c.r / soma * 40.0)), int(round(c.g / soma * 40.0)), int(round(c.b / soma * 40.0))]
		vistas[chave] = true
	return vistas.size()


# 4. Cache e material único: a segunda chamada devolve a mesma malha e o material é um só para as
# 24 peças de unidade, com uma textura só, gerada em memória.
func _conferir_cache_e_material() -> void:
	var m = _modelos()
	var primeira: ArrayMesh = m.malha("guerreiro", DONO_A)
	var segunda: ArrayMesh = m.malha("guerreiro", DONO_A)
	_ok(primeira == segunda, "a segunda chamada devolve a mesma malha (cache por arquétipo e dono)")
	var outra: ArrayMesh = m.malha("guerreiro", DONO_B)
	_ok(outra != primeira, "dono diferente é chave diferente no cache")
	var material = m.material_unico()
	_ok(material != null and material == m.material_unico(), "material único devolve sempre o mesmo objeto")
	_ok(material.vertex_color_use_as_albedo, "o material único usa a cor de vértice como albedo")
	var textura: ImageTexture = m.textura_compartilhada()
	_ok(material.albedo_texture == textura and textura == m.textura_compartilhada(),
		"o material das unidades carrega a textura compartilhada, e é sempre a mesma imagem")
	_ok(material.uv1_triplanar and material.uv1_scale.x > 1.0,
		"a textura cai em triplanar, porque nenhuma peça de unidade traz UV no GLB")
	var img := textura.get_image()
	# A cadeia de mip e a correcao do "soldadinho preto" de 09/12/2026: o Image.create com mipmap
	# ligado nasce com os niveis de baixo em preto, e a peca a 40 px pedia mip alto e lia preta. O
	# modulo chama generate_mipmaps, e as duas provas abaixo seguram a correcao pela raiz: a cadeia
	# existe inteira, nivel de 1x1 incluido, e o ultimo nivel carrega a media da imagem em vez de
	# zero. Medido em 09/12/2026: 8 niveis abaixo do base, 349524 bytes de dados e o 1x1 em 235.
	var nivel := img.get_width()
	var cadeia := 0
	while nivel >= 1:
		cadeia += nivel * nivel * 4
		nivel = nivel >> 1
	var dados := img.get_data()
	_ok(img.has_mipmaps() and dados.size() == cadeia,
		"a textura traz a cadeia de mip inteira (%d bytes contra %d do nivel zero)" % [
			dados.size(), img.get_width() * img.get_height() * 4])
	var ultimo := dados.slice(maxi(0, dados.size() - 4), dados.size())
	_ok(ultimo.size() == 4 and ultimo[0] > 40 and ultimo[1] > 40 and ultimo[2] > 40,
		"o nivel de 1x1 da cadeia e a media da imagem, nao preto (R %d, G %d, B %d)" % [
			ultimo[0], ultimo[1], ultimo[2]])
	# A emenda do tile: a coluna 0 encosta na última quando o grão repete, e a diferença entre as
	# duas tem que caber no passo entre colunas vizinhas. Se não couber, o grão vira risco na peça.
	var emenda := 0.0
	var passo := 0.0
	for i in img.get_height():
		var borda_esq := img.get_pixel(0, i).r
		var borda_dir := img.get_pixel(img.get_width() - 1, i).r
		emenda = maxf(emenda, absf(borda_esq - borda_dir))
		passo = maxf(passo, absf(img.get_pixel(1, i).r - borda_esq))
	_ok(emenda <= passo + Modelos.TEXTURA_ENCONTRO,
		"o grão fecha no tile em x (emenda %.3f contra passo %.3f)" % [emenda, passo])
	# O grão escurece a cor do vértice e nunca apaga: o menor valor da imagem tem que ficar longe do
	# preto, e a média longe do branco, senão o material lava ou come a peça.
	var menor := 1.0
	var soma := 0.0
	for i in img.get_width():
		var v := img.get_pixel(i, i).r
		menor = minf(menor, v)
		soma += v
	var media := soma / float(img.get_width())
	_ok(menor > 0.60 and media < 0.95,
		"o grão escurece sem apagar (menor %.3f, média %.3f)" % [menor, media])
	# Cenário e melhoria erguida não recebem o grão: a mata inteira manchada foi o que o dono viu em
	# 09/12/2026, na primeira versão desta frente.
	_ok(m.material_do_cenario() != material and m.material_do_cenario().albedo_texture == null,
		"o material do cenário é o chapado da cidade, sem o grão das unidades")
	_ok(m.material_da_peca("arvore") == m.material_do_cenario()
			and m.material_da_peca("fazenda") == m.material_do_cenario()
			and m.material_da_peca("legiao") == material,
		"montar escolhe o material pelo arquétipo: terreno chapado, unidade com grão")
	var no = m.montar(Node3D.new(), "guerreiro", DONO_A, 0.92)
	_ok(no.material_override == material, "a peça montada usa o material único")
	_ok(is_equal_approx(no.scale.x, 0.92), "a peça montada respeita a escala pedida")
	no.get_parent().free()


# 5. A cor do dono muda a peça de time e não muda cenário.
func _conferir_cor_do_dono() -> void:
	var m = _modelos()
	var a := _cor_media(m.malha_do_corpo("guerreiro", DONO_A))
	var b := _cor_media(m.malha_do_corpo("guerreiro", DONO_B))
	var distancia := absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b)
	_ok(distancia > 0.01, "dono diferente muda a cor da unidade (%.4f de diferença)" % distancia)
	_ok(m.tem_faixa_de_time("guerreiro") and not m.tem_faixa_de_time("arvore"),
		"unidade tem faixa de time e árvore não")
	for peca in DE_CENARIO:
		var c1 := _cor_media(m.malha_do_corpo(String(peca), DONO_A))
		var c2 := _cor_media(m.malha_do_corpo(String(peca), DONO_B))
		_ok(c1.is_equal_approx(c2), "cenário %s não muda de cor com o dono" % String(peca))
	# A faixa de time tem de ficar no alto da peça, não no meio dos pés.
	var alto := _cor_media_faixa(m.malha_do_corpo("guerreiro", DONO_A), 0.75, 1.0)
	var baixo := _cor_media_faixa(m.malha_do_corpo("guerreiro", DONO_A), 0.0, 0.25)
	var contraste := absf(alto.r - baixo.r) + absf(alto.g - baixo.g) + absf(alto.b - baixo.b)
	_ok(contraste > 0.01, "o alto da unidade é mais de time que a base (%.4f de diferença)" % contraste)


# 6. Peça ausente não derruba: malha vazia, contagem zero e o módulo segue utilizável.
func _conferir_peca_ausente() -> void:
	var m = _modelos()
	var vazia: ArrayMesh = m.malha("peca_que_nao_existe", Color.WHITE)
	_ok(vazia != null and vazia.get_surface_count() == 0, "peça ausente devolve malha vazia")
	_ok(m.triangulos("peca_que_nao_existe") == 0, "peça ausente conta zero triângulo")
	_ok(m.malha_do_corpo("peca_que_nao_existe", Color.WHITE).get_surface_count() == 0
			and m.malha_da_base("peca_que_nao_existe", Color.WHITE).get_surface_count() == 0,
		"peça ausente também não ganha corpo nem prato de posse")
	_ok(is_equal_approx(m.altura("peca_que_nao_existe"), 0.0), "peça ausente tem altura zero")
	var depois: ArrayMesh = m.malha("guerreiro", DONO_A)
	_ok(depois.get_surface_count() == 1, "o módulo continua servindo peça boa depois da ausente")


# 7. Cenário: a árvore, a rocha e as três melhorias de terreno dentro do teto próprio e com altura
# de enfeite, não de unidade.
func _conferir_cenario() -> void:
	var m = _modelos()
	for peca in DE_CENARIO:
		var nome := String(peca)
		var triangulos: int = m.triangulos(nome)
		var altura: float = m.altura(nome)
		_ok(triangulos > 0 and triangulos <= Modelos.TETO_CENARIO,
			"cenário %s cabe no teto de cenário (medido %d)" % [nome, triangulos])
		_ok(altura >= 0.1 and altura <= 0.6, "cenário %s tem altura de enfeite (%.3f)" % [nome, altura])
	_ok(m.altura("arvore") > m.altura("rocha"), "árvore é mais alta que rocha")


# 8. O arquivo antes da pintura: base em y=0 no GLB, um nó de desenho só, nome uniforme e nenhum
# GLB duplicado com nome trocado. A prova roda no arquivo, não na malha já convertida, porque a
# conversão do módulo também baixa a base e poderia esconder um arquivo modelado fora do chão.
func _conferir_arquivo() -> void:
	var hashes := {}
	var assinaturas := {}
	var base_fora: Array = []
	var pecas: Array = DE_UNIDADE + DE_CENARIO
	for arquetipo in pecas:
		var nome := String(arquetipo)
		var caminho := PASTA % nome
		if not ResourceLoader.exists(caminho):
			continue
		hashes[FileAccess.get_md5(caminho)] = true
		var medida := _do_arquivo(nome)
		var caixa: AABB = medida["caixa"]
		if absf(caixa.position.y) >= 0.002:
			base_fora.append("%s=%.4f" % [nome, caixa.position.y])
		var chave := "%d|%s" % [int(medida["malhas"]), ", ".join(medida["nomes"])]
		assinaturas[chave] = true
	_ok(hashes.size() == pecas.size(),
		"as %d peças são arquivos distintos, sem GLB duplicado com nome trocado (md5 únicos: %d)" % [pecas.size(), hashes.size()])
	_ok(base_fora.is_empty(),
		"todo GLB já vem com a base do AABB em y=0, sem peça flutuando ou enterrada no arquivo%s" % _lista(" fora %s", base_fora))
	_ok(assinaturas.size() == 1,
		"todo GLB entrega um nó de desenho só, com o mesmo nome nas %d peças%s" % [pecas.size(), _lista(" fora %s", assinaturas.keys())])
	var pintada: ArrayMesh = _modelos().malha("guerreiro", DONO_A)
	var sem_material := pintada.get_surface_count() > 0 and pintada.surface_get_material(0) == null
	_ok(sem_material, "a malha pintada não carrega material embutido: o material é um só, da cena")


# 9. Classe das peças: toda peça tem classe declarada, e as unidades usam as sete classes de
# altura. Classe sem faixa ou sem envelope seria prova que não cobra nada.
func _conferir_classe() -> void:
	var sem_classe: Array = []
	var das_unidades := {}
	var do_cenario := {}
	for arquetipo in DE_UNIDADE + DE_CENARIO:
		var nome := String(arquetipo)
		if not Modelos.CLASSE.has(nome):
			sem_classe.append(nome)
			continue
		var classe := String(Modelos.CLASSE[nome])
		if DE_UNIDADE.has(nome):
			das_unidades[classe] = true
		else:
			do_cenario[classe] = true
	_ok(sem_classe.is_empty(), "todo arquétipo tem classe declarada%s" % _lista(" faltou %s", sem_classe))
	var classes_das_unidades: Array = das_unidades.keys()
	classes_das_unidades.sort()
	_ok(classes_das_unidades == CLASSES_DE_UNIDADE,
		"as unidades usam as %d classes de altura (achadas %s)" % [CLASSES_DE_UNIDADE.size(), ", ".join(classes_das_unidades)])
	_ok(do_cenario.keys() == ["cenario"], "as %d peças de cenário usam a classe cenário" % DE_CENARIO.size())
	var sem_faixa: Array = []
	for classe in classes_das_unidades + ["cenario"]:
		if not Modelos.FAIXA_DE_ALTURA.has(String(classe)) or not Modelos.ENVELOPE.has(String(classe)):
			sem_faixa.append(String(classe))
	_ok(sem_faixa.is_empty(), "toda classe tem faixa de altura e envelope%s" % _lista(" faltou %s", sem_faixa))


# 10. Proporção entre peças parecidas: soldado a pé não pode passar a montaria, casco não pode ser
# do tamanho de um homem, e a máquina de cerco fica baixa sem virar enfeite. É a medida que a
# escala por arquétipo do módulo existe para satisfazer.
func _conferir_escala() -> void:
	var m = _modelos()
	# A lista é das peças cuja caixa é o corpo. O piqueiro e, desde 09/12/2026, o lanceiro ficam de
	# fora porque carregam arma comprida: a haste domina a caixa e a comparação passaria a medir a arma,
	# não o soldado. Com o lanceiro dentro, a caixa dele dava 0,1412 e derrubava a regra da galera.
	# O guerreiro saiu em 09/12/2026, quando ganhou escudo: a caixa dele foi de 0,345 para 0,441 e
	# passou a medir o escudo, nao o corpo. Ficam as duas pecas de caixa limpa, arqueiro e mosquete.
	var infantaria := ["arqueiro", "mosquete"]
	var mais_alto := 0.0
	var mais_largo := 0.0
	var maior_volume := 0.0
	var alturas: Array = []
	for arquetipo in infantaria:
		var caixa: AABB = m.malha_do_corpo(String(arquetipo), Color.WHITE).get_aabb()
		mais_alto = maxf(mais_alto, caixa.size.y)
		mais_largo = maxf(mais_largo, caixa.size.x)
		maior_volume = maxf(maior_volume, caixa.size.x * caixa.size.y * caixa.size.z)
		alturas.append(caixa.size.y)
	var montado: AABB = m.malha_do_corpo("montado", Color.WHITE).get_aabb()
	_ok(montado.size.y >= 1.10 * mais_alto,
		"a montaria é pelo menos 10%% mais alta que o soldado a pé mais alto (%.3f contra %.3f)" % [montado.size.y, mais_alto])
	var galera: AABB = m.malha_do_corpo("galera", Color.WHITE).get_aabb()
	_ok(galera.size.x >= 1.15 * mais_largo,
		"a galera é pelo menos 15%% mais larga que o soldado mais largo (%.3f contra %.3f)" % [galera.size.x, mais_largo])
	_ok(galera.size.x * galera.size.y * galera.size.z >= 1.5 * maior_volume,
		"a caixa da galera é pelo menos 50%% maior em volume que a do soldado mais volume (%.4f contra %.4f)" % [
			galera.size.x * galera.size.y * galera.size.z, maior_volume])
	_ok(float(alturas.max()) / maxf(0.0001, float(alturas.min())) <= 1.05,
		"os quatro soldados a pé têm altura dentro de 5%% (%.3f a %.3f)" % [alturas.min(), alturas.max()])
	_ok(m.altura("civil") <= mais_alto and m.altura("civil") >= 0.90 * mais_alto,
		"o civil tem altura de gente, abaixo do soldado e acima de 90%% dele (%.3f contra %.3f)" % [m.altura("civil"), mais_alto])
	_ok(m.altura("cerco") <= 0.75 * mais_alto and m.altura("cerco") >= 0.50 * mais_alto,
		"a máquina de cerco é baixa, entre metade e três quartos do soldado (%.3f contra %.3f)" % [m.altura("cerco"), mais_alto])
	var aereas: Array = []
	for id in AEREAS:
		aereas.append("%s->%s" % [String(id), m.arquetipo_de(String(id))])
	aereas.sort()
	_ok(aereas == ["drone_de_combate->drone", "helicoptero->helice", "jato->aereo"],
		"as três unidades aéreas desenham peça aérea própria: o jato no aéreo, o drone no drone e o helicóptero na hélice (achado %s)" % ", ".join(aereas))
	# A unidade aérea é o contrário do soldado: baixa e larga, e é essa diferença que a faz ler no
	# mapa, onde a altura do infante é o que chama a atenção. Medido em 08/12/2026: jato 0.30 de
	# altura por 0.55 de largura, hélice 0.31 por 0.59, drone 0.30 por 0.56, contra 0.80 por 0.29 do
	# soldado.
	var altas: Array = []
	var largas: Array = []
	for nome in ["aereo", "helice", "drone"]:
		var caixa: AABB = m.malha_do_corpo(String(nome), Color.WHITE).get_aabb()
		altas.append(caixa.size.y)
		largas.append(caixa.size.x)
	_ok(float(altas.max()) <= 0.55 * mais_alto,
		"as três peças aéreas ficam abaixo de 55%% do soldado (%.3f e %.3f contra %.3f)" % [
			altas.min(), altas.max(), mais_alto])
	_ok(float(largas.min()) >= 1.50 * mais_largo,
		"as três peças aéreas são pelo menos 50%% mais largas que o soldado (%.3f e %.3f contra %.3f)" % [
			largas.min(), largas.max(), mais_largo])
	# O blindado é veículo, não montaria: baixo e comprido. Até 08/12/2026 ele desenhava o cavalo, e
	# era a mentira mais visível do catálogo, porque é unidade comum na era contemporânea.
	var blindado: AABB = m.malha_do_corpo("blindado", Color.WHITE).get_aabb()
	_ok(m.arquetipo_de("blindado") == "blindado",
		"o blindado desenha peça própria em vez do cavalo (achado %s)" % m.arquetipo_de("blindado"))
	_ok(blindado.size.y <= 0.55 * mais_alto,
		"o blindado é baixo como veículo (%.3f contra %.3f do soldado)" % [blindado.size.y, mais_alto])
	_ok(blindado.size.x >= 1.50 * mais_largo,
		"o blindado é comprido como veículo (%.3f contra %.3f do soldado)" % [blindado.size.x, mais_largo])
	# O elefante é o contrário do blindado: alto e pesado. Até 08/12/2026 o elefante de guerra
	# desenhava o mesmo cavalo do cavaleiro, e a única coisa que o distinguia era o custo. Medido
	# em 08/12/2026: 0.924 de altura contra 0.800 do soldado e 0.922 do cavalo, 0.814 de
	# comprimento contra 0.708.
	var elefante: AABB = m.malha_do_corpo("elefante", Color.WHITE).get_aabb()
	_ok(m.arquetipo_de("elefante_de_guerra") == "elefante",
		"o elefante de guerra desenha peça própria em vez do cavalo (achado %s)" % m.arquetipo_de("elefante_de_guerra"))
	_ok(elefante.size.y >= 1.10 * mais_alto,
		"o elefante é pelo menos 10%% mais alto que o soldado a pé (%.3f contra %.3f)" % [elefante.size.y, mais_alto])
	_ok(elefante.size.x >= 1.10 * montado.size.x,
		"o elefante é mais comprido que o cavalo (%.3f contra %.3f)" % [elefante.size.x, montado.size.x])
	# O carro de guerra é a terceira silhueta emprestada a sair do cavalo, depois do blindado e do
	# elefante. Ele é veículo leve: passa a máquina de cerco em altura (0.55) e fica abaixo do
	# soldado (0.80), e é mais comprido que o cavalo porque o animal e o caixote somam no eixo da
	# tela. Medido em 08/12/2026: 0.700 de altura por 0.850 de comprimento e 0.288 de profundidade.
	var carro: AABB = m.malha_do_corpo("carro", Color.WHITE).get_aabb()
	_ok(m.arquetipo_de("carro_de_guerra") == "carro",
		"o carro de guerra desenha peça própria em vez do cavalo (achado %s)" % m.arquetipo_de("carro_de_guerra"))
	_ok(carro.size.y > m.altura("cerco") and carro.size.y < mais_alto,
		"o carro é mais alto que a máquina de cerco e mais baixo que o soldado (%.3f entre %.3f e %.3f)" % [carro.size.y, m.altura("cerco"), mais_alto])
	_ok(carro.size.x >= 1.10 * montado.size.x,
		"o carro é mais comprido que o cavalo (%.3f contra %.3f)" % [carro.size.x, montado.size.x])

	# O mecha é a quarta silhueta emprestada a ganhar peça própria e a primeira a sair do cerco: o
	# blindado, o elefante e o carro de guerra saíram do cavalo, e até 08/12/2026 o mecha desenhava a
	# catapulta. Duas coisas o separam das outras
	# peças: ele é vertical (mais alto que largo, ao contrário da máquina de cerco, que é deitada no
	# eixo da tela) e passa o soldado a pé em altura. Medido em 08/12/2026: 0.900 de altura contra
	# 0.480 de largura, 0.380 de profundidade e 0.800 do soldado.
	var mecha: AABB = m.malha_do_corpo("mecha", Color.WHITE).get_aabb()
	_ok(m.arquetipo_de("mecha") == "mecha",
		"o mecha desenha peça própria em vez da máquina de cerco (achado %s)" % m.arquetipo_de("mecha"))
	_ok(mecha.size.y >= 1.10 * mais_alto,
		"o mecha é pelo menos 10%% mais alto que o soldado a pé (%.3f contra %.3f)" % [mecha.size.y, mais_alto])
	_ok(mecha.size.y >= 1.50 * mecha.size.x,
		"o mecha é vertical, mais alto que largo, e não deitado no eixo da tela (%.3f de altura contra %.3f de largura)" % [mecha.size.y, mecha.size.x])

	# O canhão é a sexta família a ganhar peça própria e a segunda a sair do cerco: até 08/12/2026 a
	# bombarda e a artilharia desenhavam a catapulta, que é a peça de braço. A peça de tubo é o
	# contrário do mecha, baixa e deitada no eixo da tela, e o que a separa da catapulta é o tubo
	# comprido com a boca reforçada em uma ponta e o eixo com as duas rodas na outra. Medido em
	# 08/12/2026: 0.536 de altura, 0.730 de comprimento e 0.385 de profundidade, contra 0.468 por 0.381
	# da catapulta.
	var canhao: AABB = m.malha_do_corpo("canhao", Color.WHITE).get_aabb()
	var canhao_de: Array = [m.arquetipo_de("bombarda"), m.arquetipo_de("artilharia")]
	_ok(canhao_de == ["canhao", "canhao"],
		"a bombarda e a artilharia desenham a peça de tubo em vez da catapulta (achado %s)" % ", ".join(canhao_de))
	var cerco_largo := m.malha_do_corpo("cerco", Color.WHITE).get_aabb().size.x
	_ok(canhao.size.x >= 1.20 * cerco_largo,
		"o canhão é pelo menos 20%% mais comprido que a máquina de cerco (%.3f contra %.3f)" % [canhao.size.x, cerco_largo])
	_ok(canhao.size.y > m.altura("blindado") and canhao.size.y < mais_alto,
		"o canhão é mais alto que o blindado e mais baixo que o soldado (%.3f entre %.3f e %.3f)" % [
			canhao.size.y, m.altura("blindado"), mais_alto])

	# O veleiro é a sétima família a ganhar peça própria e a primeira a sair do barco: até 08/12/2026
	# a caravela e a nau, as duas navais de vela redonda, desenhavam o barco, que tem escudo na borda
	# e um mastro só. O veleiro é aquele casco com convoo, castelo de popa e dois mastros com duas velas,
	# e a boca estreita deixa os dois panos aparecerem de cima. Medido em 08/12/2026: 0.794 de altura,
	# 0.510 de comprimento e 0.214 de profundidade, contra 0.740 por 0.538 por 0.341 da galera.
	var veleiro: AABB = m.malha_do_corpo("veleiro", Color.WHITE).get_aabb()
	var veleiro_de: Array = [m.arquetipo_de("caravela"), m.arquetipo_de("nau")]
	_ok(veleiro_de == ["veleiro", "veleiro"],
		"a caravela e a nau desenham o veleiro em vez da galera (achado %s)" % ", ".join(veleiro_de))
	var galera_caixa: AABB = m.malha_do_corpo("galera", Color.WHITE).get_aabb()
	_ok(veleiro.size.y >= 1.02 * galera_caixa.size.y,
		"o veleiro é mais alto que a galera, e a altura separa as duas peças navais na tela (%.3f contra %.3f)" % [veleiro.size.y, galera_caixa.size.y])
	_ok(veleiro.size.z <= 0.80 * galera_caixa.size.z,
		"o veleiro tem boca mais estreita que a galera, então de cima os dois panos aparecem ao longo do casco (%.3f contra %.3f)" % [veleiro.size.z, galera_caixa.size.z])

	# O mosqueteiro e a infantaria desenhavam o arqueiro e o guerreiro até 08/12/2026: a infantaria de
	# arma de fogo aparecia no mapa com arco recurvo ou com escudo e lança. O mosquete entra como
	# décima sexta peça e se separa pela silhueta: o fuzil fica em pé ao lado do corpo, com as duas
	# mãos fechadas nele, postura dos soldadinhos de brinquedo.
	# O fuzileiro, exclusiva dos Estados Unidos, saía do mosquete até 10/12/2026 e agora tem peça
	# própria, com o fuzil apoiado no ombro: a prova abaixo cobre só os dois que continuam juntos.
	# As duas provas de caixa que ficavam aqui mediam o fuzil atravessado no peito, que era o desenho
	# até 09/12/2026. Com o fuzil em pé a caixa do mosquete deixa de ser mais funda que a do guerreiro,
	# então a prova passou a ser de posição da arma, não de profundidade.
	_ok(m.arquetipo_de("mosqueteiro") == "mosquete" and m.arquetipo_de("infantaria") == "mosquete",
		"o mosqueteiro e a infantaria desenham o mosquete")
	_ok(m.arquetipo_de("fuzileiro") == "fuzileiro",
		"o fuzileiro saiu do mosquete e desenha a peça dele")
	var mosquete_caixa: AABB = m.malha_do_corpo("mosquete", Color.WHITE).get_aabb()
	var guerreiro_caixa: AABB = m.malha_do_corpo("guerreiro", Color.WHITE).get_aabb()
	# O fuzil em pé passa da altura do chapéu? Não: a arma vai até a altura do ombro, então o que a
	# prova ainda consegue medir com número é que o mosquete não ficou mais largo que o guerreiro,
	# isto é, a arma não virou asa. A leitura da pose fica com a conferência de imagem.
	_ok(mosquete_caixa.size.x <= 1.05 * guerreiro_caixa.size.x,
		"o mosquete não é mais largo que o guerreiro, porque o fuzil fica colado no corpo em vez de abrir asa (%.3f contra %.3f)" % [
			mosquete_caixa.size.x, guerreiro_caixa.size.x])

	# O hussardo e o guarda imperial desenhavam o guerreiro até 08/12/2026, então as duas unidades
	# montadas apareciam no mapa como soldado a pé com escudo. O cavalo leve entra como décima
	# sétima peça e sai do montado: mesmo cavalo de perfil, com manta curta, shako alto no lugar do
	# elmo e o sabre erguido na diagonal para trás. A leitura que separa as duas peças montadas não é
	# a altura bruta, e sim a proporção: o cavalo do hussardo é mais estreito, e mais comprido em
	# relação à própria largura, que o cavalo de armadura. Medido em 08/12/2026.
	_ok(m.arquetipo_de("hussardo") == "cavalo_leve" and m.arquetipo_de("guarda_imperial") == "cavalo_leve",
		"o hussardo e o guarda imperial desenham o cavalo leve em vez do guerreiro")
	var cavalo_leve: AABB = m.malha_do_corpo("cavalo_leve", Color.WHITE).get_aabb()
	var montado_caixa: AABB = m.malha_do_corpo("montado", Color.WHITE).get_aabb()
	_ok(cavalo_leve.size.y >= 1.10 * guerreiro_caixa.size.y,
		"o cavalo leve passa o soldado a pé em pelo menos 10%% de altura (%.3f contra %.3f)" % [
			cavalo_leve.size.y, guerreiro_caixa.size.y])
	_ok(cavalo_leve.size.z <= 0.92 * montado_caixa.size.z,
		"o cavalo do hussardo é mais estreito que o do cavaleiro, que é o que se lê como montaria leve (%.3f contra %.3f)" % [
			cavalo_leve.size.z, montado_caixa.size.z])
	var folga_hussardo: float = cavalo_leve.size.x / maxf(0.0001, cavalo_leve.size.z)
	var folga_cavaleiro: float = montado_caixa.size.x / maxf(0.0001, montado_caixa.size.z)
	_ok(folga_hussardo >= 1.08 * folga_cavaleiro,
		"o hussardo é mais comprido em relação à própria largura que o cavaleiro (%.2fx contra %.2fx)" % [
			folga_hussardo, folga_cavaleiro])

	# O espadachim, o batedor, o fundibulário, o piqueiro e a legião desenhavam o guerreiro até
	# 08/12/2026, então a infantaria antiga inteira aparecia igual no mapa: escudo redondo e lança para
	# todo lado. Cada uma ganhou peça própria, e o piqueiro, que chegou a repetir o lanceiro, ganhou a
	# pica deitada. A prova é a de sempre: arquétipo próprio, e caixa que se distingue da do guerreiro e
	# das outras em pelo menos 3% numa das dimensões, senão a peça nova é só um nome.
	_ok(m.arquetipo_de("espadachim") == "espadachim" and m.arquetipo_de("batedor") == "batedor"
			and m.arquetipo_de("fundibulario") == "fundibulario" and m.arquetipo_de("piqueiro") == "piqueiro",
		"o espadachim, o batedor, o fundibulário e o piqueiro desenham peça própria em vez do guerreiro")
	_ok(m.arquetipo_de("legiao") == "legiao",
		"a legião fecha a conta e desenha peça própria, então nenhuma unidade da infantaria antiga empresta malha (achado %s)" % m.arquetipo_de("legiao"))
	var infantaria_antiga: Array = ["guerreiro", "espadachim", "batedor", "fundibulario", "piqueiro", "legiao"]
	var menor_separacao := 1.0
	var par_mais_junto := ""
	for i in range(infantaria_antiga.size()):
		for j in range(i + 1, infantaria_antiga.size()):
			var a: AABB = m.malha_do_corpo(String(infantaria_antiga[i]), Color.WHITE).get_aabb()
			var b: AABB = m.malha_do_corpo(String(infantaria_antiga[j]), Color.WHITE).get_aabb()
			var maior := 0.0
			for eixo in range(3):
				var va: float = a.size[eixo]
				var vb: float = b.size[eixo]
				var base := maxf(0.0001, maxf(va, vb))
				maior = maxf(maior, absf(va - vb) / base)
			if maior < menor_separacao:
				menor_separacao = maior
				par_mais_junto = "%s e %s" % [infantaria_antiga[i], infantaria_antiga[j]]
	_ok(menor_separacao >= 0.03,
		"as seis peças de infantaria antiga se separam por pelo menos 3%% numa dimensão, e o par mais junto é %s (%.3f)" % [
			par_mais_junto, menor_separacao])

	# A galera é a primeira peça que substitui outra em vez de sair dela: até 08/12/2026 o trirreme e
	# a galera desenhavam o barco, que tinha escudo na borda, um pano só e nenhum remo. O barco saiu
	# do catálogo e a galera entra como décima oitava peça, com o casco mais baixo que o veleiro e a
	# boca mais larga, que é o banco de remos atravessado. É o par que separa as duas peças navais de
	# longe: a antiga lê baixa e larga, a de vela redonda lê alta e estreita. Medido em 08/12/2026.
	_ok(m.arquetipo_de("trirreme") == "galera" and m.arquetipo_de("galera") == "galera",
		"o trirreme e a galera desenham a galera em vez do barco")
	_ok(galera_caixa.size.y <= 0.96 * veleiro.size.y,
		"a galera é mais baixa que o veleiro, e o casco de convoo baixo é o que se lê como peça antiga (%.3f contra %.3f)" % [
			galera_caixa.size.y, veleiro.size.y])
	_ok(galera_caixa.size.z >= 1.30 * veleiro.size.z,
		"a galera tem boca pelo menos 30%% mais larga que a do veleiro, que é o banco de remos atravessado (%.3f contra %.3f)" % [
			galera_caixa.size.z, veleiro.size.z])

# 11. Envelope: a peça cabe no hexágono, tem altura na faixa da própria classe e assenta em y=0.
func _conferir_envelope() -> void:
	var m = _modelos()
	for arquetipo in DE_UNIDADE:
		var nome := String(arquetipo)
		var classe := String(Modelos.CLASSE[nome])
		var caixa: AABB = m.malha_do_corpo(nome, Color.WHITE).get_aabb()
		var envelope: Vector2 = Modelos.ENVELOPE[classe]
		var faixa: Vector2 = Modelos.FAIXA_DE_ALTURA[classe]
		_ok(caixa.size.x <= envelope.x,
			"unidade %s tem largura de %s dentro do envelope (%.3f de %.3f)" % [nome, classe, caixa.size.x, envelope.x])
		_ok(caixa.size.z <= envelope.y,
			"unidade %s tem profundidade de %s dentro do envelope (%.3f de %.3f)" % [nome, classe, caixa.size.z, envelope.y])
		_ok(caixa.end.y >= faixa.x and caixa.end.y <= faixa.y,
			"unidade %s tem altura na faixa de %s (%.3f entre %.2f e %.2f)" % [nome, classe, caixa.end.y, faixa.x, faixa.y])
		_ok(absf(caixa.position.y) < 0.002,
			"unidade %s tem a base em y=0 para assentar no tampo (%.4f)" % [nome, caixa.position.y])
	for peca in DE_CENARIO:
		var nome := String(peca)
		var caixa: AABB = m.malha_do_corpo(nome, Color.WHITE).get_aabb()
		var envelope: Vector2 = Modelos.ENVELOPE["cenario"]
		var faixa: Vector2 = Modelos.FAIXA_DE_ALTURA["cenario"]
		_ok(absf(caixa.position.y) < 0.002 and caixa.size.x <= envelope.x and caixa.size.z <= envelope.y,
			"cenário %s assenta em y=0 e cabe no tile (base %.4f, largura %.3f, profundidade %.3f)" % [nome, caixa.position.y, caixa.size.x, caixa.size.z])
		_ok(caixa.end.y >= faixa.x and caixa.end.y <= faixa.y,
			"cenário %s tem altura na faixa de cenário (%.3f entre %.2f e %.2f)" % [nome, caixa.end.y, faixa.x, faixa.y])


# 12. Leitura de lado: as peças compridas (montaria, cerco, navio, jato e hélice) são deitadas no
# eixo x da tela, e não no eixo z, porque a câmera olha do sul com giro zero. Peça comprida em z
# chega de proa: o cavalo lê como soldado gordo e o casco lê como balde. A folga é o mínimo de
# largura sobre profundidade por peça, medido em 08/12/2026 nas capturas do jogo.
const FOLGA_DE_LADO := {
	"aereo": 1.2,
	"galera": 1.5,
	"veleiro": 1.5,
	"blindado": 1.2,
	"cerco": 1.2,
	"carro": 2.0,
	"canhao": 1.8,
	"elefante": 1.6,
	"helice": 1.5,
	"montado": 2.0,
	"cavalo_leve": 2.0,
}


func _conferir_leitura_de_lado() -> void:
	var m = _modelos()
	var nomes: Array = FOLGA_DE_LADO.keys()
	nomes.sort()
	for arquetipo in nomes:
		var nome := String(arquetipo)
		var caixa: AABB = m.malha_do_corpo(nome, Color.WHITE).get_aabb()
		var razao := caixa.size.x / maxf(0.0001, caixa.size.z)
		_ok(razao >= float(FOLGA_DE_LADO[nome]),
			"%s chega de lado na tela, largura sobre profundidade (%.3f sobre %.3f = %.2fx, minimo %.2fx)" % [
				nome, caixa.size.x, caixa.size.z, razao, float(FOLGA_DE_LADO[nome])])


# 13. Voo da peça aérea. Até 08/12/2026 o jato e o helicóptero assentavam no tampo como o barco, e o
# limite estava escrito na seção 9.7 do doc: dar altitude exigia uma constante nova de deslocamento
# consumida pela vista. Agora ela existe (`DESLOCAMENTO_AEREO` em modelos3d.gd) e a prova cobra as
# duas pontas: o módulo devolve o voo só para a classe aérea, e a vista do main.gd pergunta o número
# ao módulo em vez de repetir 0.20, nas duas chamadas que posicionam peça e no anel.
func _conferir_voo() -> void:
	var m = _modelos()
	var por_id: Array = []
	var baixas := 0
	for id in AEREAS:
		var nome := String(id)
		var voo: float = m.deslocamento(m.arquetipo_de(nome))
		por_id.append("%s=%.2f" % [nome, voo])
		if voo <= 0.0:
			baixas += 1
	_ok(baixas == 0,
		"as três unidades aéreas sobem do tampo (achado %s)" % ", ".join(por_id))
	var levantadas: Array = []
	for nome in ["aereo", "helice", "drone"]:
		levantadas.append(m.deslocamento(String(nome)))
	_ok(float(levantadas.min()) > 0.0,
		"as três famílias aéreas têm voo positivo (%.3f a %.3f)" % [
			float(levantadas.min()), float(levantadas.max())])
	_ok(absf(float(levantadas.min()) - Modelos.DESLOCAMENTO_AEREO) < 0.0001
			and absf(float(levantadas.max()) - Modelos.DESLOCAMENTO_AEREO) < 0.0001,
		"as três famílias aéreas usam o mesmo voo de %.3f" % Modelos.DESLOCAMENTO_AEREO)
	var presas: Array = []
	for arquetipo in DE_UNIDADE:
		if String(Modelos.CLASSE.get(String(arquetipo), "")) == "aereo":
			continue
		if absf(m.deslocamento(String(arquetipo))) > 0.0001:
			presas.append(String(arquetipo))
	for peca in DE_CENARIO:
		if absf(m.deslocamento(String(peca))) > 0.0001:
			presas.append(String(peca))
	_ok(presas.is_empty(),
		"só a classe aérea voa: %s" % ("nenhuma outra levantada" if presas.is_empty() else "levantadas " + ", ".join(presas)))
	# O voo não é decoração: ele tem de ser metade da altura da própria peça, senão o aviso de vida
	# espreme a peça no tampo, mas não pode passar de meia altura de soldado, senão a peça sai da
	# faixa de altura do tile e passa a brigar com a copa da árvore na leitura do mapa.
	var altura_do_jato: float = m.altura("aereo")
	var soldado: float = m.altura("guerreiro")
	_ok(Modelos.DESLOCAMENTO_AEREO >= altura_do_jato * 0.5,
		"o voo é pelo menos metade da altura da peça aérea (%.3f contra %.3f)" % [
			Modelos.DESLOCAMENTO_AEREO, altura_do_jato])
	_ok(Modelos.DESLOCAMENTO_AEREO < soldado * 0.5,
		"o voo fica abaixo de meia altura de soldado (%.3f contra %.3f)" % [
			Modelos.DESLOCAMENTO_AEREO, soldado])
	var fonte := _ler_fonte("res://scripts/main.gd")
	_ok(fonte.contains("modelos.deslocamento("),
		"a vista pergunta o voo ao módulo em vez de repetir o número")
	_ok(fonte.count("_posicao_da_peca(u)") >= 3,
		"as três chamadas que montam peça passam pela posição com voo (achei %d)" % fonte.count("_posicao_da_peca(u)"))
	_ok(fonte.contains("ALTURA_DO_ANEL - voo / ESCALA_DA_UNIDADE"),
		"o anel de gasto desconta o voo e continua marcando a casa")


func _tem_cor(malha: ArrayMesh) -> bool:
	if malha.get_surface_count() == 0:
		return false
	var arrays := malha.surface_get_arrays(0)
	if arrays[Mesh.ARRAY_COLOR] == null:
		return false
	var cores: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	return cores.size() > 0


# 14. Sombra no tampo da peça aérea. O sol da cena não desenha sombra de unidade (medido nas
# capturas do cavaleiro e do jato: o tampo fica limpo embaixo da peça), então o disco escuro que a
# vista monta é o segundo sinal de que a peça está no ar. A prova cobra o disco em si: plano,
# redondo, dentro do envelope da classe, escuro mas discreto, montado uma vez só e usado pela vista
# apenas para quem voa.
func _conferir_sombra() -> void:
	var m = _modelos()
	var com_sombra := 0
	for id in AEREAS:
		if m.tem_sombra(m.arquetipo_de(String(id))):
			com_sombra += 1
	_ok(com_sombra == AEREAS.size(),
		"as três unidades aéreas ganham sombra no tampo (%d de %d)" % [com_sombra, AEREAS.size()])
	var marcadas: Array = []
	for arquetipo in DE_UNIDADE:
		if m.tem_sombra(String(arquetipo)):
			marcadas.append(String(arquetipo))
	_ok(marcadas.size() == 3 and marcadas.has("aereo") and marcadas.has("helice") and marcadas.has("drone"),
		"só as três famílias aéreas ganham sombra (achei %s)" % ", ".join(marcadas))
	var disco: ArrayMesh = m.malha_da_sombra()
	var caixa: AABB = disco.get_aabb()
	var vertices: PackedVector3Array = disco.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var cores: PackedColorArray = disco.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	var lados: int = Modelos.SOMBRA_LADOS
	_ok(vertices.size() == lados * 9 and cores.size() == vertices.size() and absf(caixa.size.y) < 0.001,
		"a sombra é um disco plano de duas coroas (%d vértices, %d triângulos, altura %.4f)" % [
			vertices.size(), lados * 3, caixa.size.y])
	# A coroa de fora cai para alfa zero: é o que tira o contorno duro de adesivo, e sem essa queda a
	# borda do disco aparece como um recorte colado no tile.
	var transparentes := 0
	var cheios := 0
	for i in range(cores.size()):
		if cores[i].a < 0.05:
			transparentes += 1
		elif cores[i].a > 0.95:
			cheios += 1
	_ok(transparentes == lados * 3 and cheios == lados * 6,
		"a borda da sombra dissolve por alfa de vértice (%d vértices apagados, %d cheios)" % [
			transparentes, cheios])
	var jato: AABB = m.malha_do_corpo("aereo", Color.WHITE).get_aabb()
	_ok(caixa.size.x >= jato.size.x and caixa.size.z >= jato.size.z,
		"o disco cobre a silhueta da peça e sobra sombra em volta (%.2f por %.2f contra %.2f por %.2f)" % [
			caixa.size.x, caixa.size.z, jato.size.x, jato.size.z])
	# O disco já foi um hexágono, e o canto reto aparecia na tela e lia como adesivo colado no tile.
	# A prova mede a área do contorno de fora contra a da elipse que o mesmo raio desenharia: com 6
	# lados o contorno perde 17% da área, com 24 perde menos de 1%.
	var area := 0.0
	var borda: Array[Vector2] = []
	var raio_do_meio := Modelos.SOMBRA_RAIO * 0.99
	for i in range(vertices.size()):
		var plano := Vector2(vertices[i].x, vertices[i].z)
		# O disco é achatado em z, então o raio que vale é o do círculo antes do achatamento.
		if Vector2(plano.x, plano.y / Modelos.SOMBRA_ACHATADA).length() > raio_do_meio \
				and not borda.has(plano):
			borda.append(plano)
	for i in range(borda.size()):
		var a := borda[i]
		var b := borda[(i + 1) % borda.size()]
		area += a.x * b.y - b.x * a.y
	area = absf(area) * 0.5
	var area_da_elipse := PI * Modelos.SOMBRA_RAIO * Modelos.SOMBRA_RAIO * Modelos.SOMBRA_ACHATADA
	_ok(area > area_da_elipse * 0.98 and borda.size() == lados,
		"o contorno da sombra já lê como círculo, sem canto de polígono (área %.4f contra %.4f, %d de borda)" % [
			area, area_da_elipse, borda.size()])
	var material: StandardMaterial3D = m.material_da_sombra()
	_ok(material.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED
			and material.vertex_color_use_as_albedo
			and material.albedo_color.a > 0.30 and material.albedo_color.a < 0.55,
		"a sombra é sem luz, escura o bastante e obedece o alfa do vértice (alfa %.2f)" %
				material.albedo_color.a)
	# O tile também é transparente, e sem prioridade de desenho ele saía depois do disco e cobria
	# quase todo o disco. A prioridade 1 é o que põe a sombra na frente do tampo.
	_ok(material.render_priority == 1,
		"a sombra é desenhada depois do tampo do tile (prioridade %d)" % material.render_priority)
	_ok(m.material_da_sombra() == material,
		"o material da sombra é montado uma vez e reaproveitado por todas as peças")
	var fonte := _ler_fonte("res://scripts/main.gd")
	_ok(fonte.contains("modelos.malha_da_sombra()") and fonte.contains("modelos.tem_sombra("),
		"a vista monta a sombra só para a peça que voa")
	# O disco deixou de ficar debaixo dos pés em 08/12/2026: centrado, ele lia como peça pousada mais
	# alta no tile, e não como peça no ar. O disco anda no sentido em que a luz caminha, e só a parte
	# horizontal da luz conta, porque o disco está no plano do chão.
	var luz := Vector3(0.412, -0.743, -0.527)
	var deslocamento: Vector3 = m.deslocamento_da_sombra(luz)
	_ok(absf(deslocamento.y) < 0.001,
		"o disco anda no plano do chão, sem subir nem descer (y %.3f)" % deslocamento.y)
	_ok(absf(deslocamento.length() - Modelos.SOMBRA_DESLOCAMENTO) < 0.001,
		"o disco anda %.2f do pé da peça (andou %.2f)" % [
			Modelos.SOMBRA_DESLOCAMENTO, deslocamento.length()])
	_ok(deslocamento.x > 0.0 and deslocamento.z < 0.0,
		"o disco sai para o lado escuro, e não para o lado do sol (%.2f, %.2f)" % [
			deslocamento.x, deslocamento.z])
	var sol_a_leste: Vector3 = m.deslocamento_da_sombra(Vector3(1.0, -0.35, 0.0))
	_ok(absf(sol_a_leste.x - Modelos.SOMBRA_DESLOCAMENTO) < 0.001 and absf(sol_a_leste.z) < 0.001,
		"com o sol a leste o disco anda só em x, seguindo a luz (%.2f, %.2f)" % [
			sol_a_leste.x, sol_a_leste.z])
	_ok(m.deslocamento_da_sombra(Vector3(0.0, -1.0, 0.0)) == Vector3.ZERO,
		"sol a pino não desloca o disco: sem lado, não há sombra caída")
	var alcance := Vector2(caixa.size.x, caixa.size.z).length() / 2.0 + Modelos.SOMBRA_DESLOCAMENTO
	_ok(alcance < 0.87,
		"o disco deslocado continua dentro da casa (%.2f de alcance contra 0.87 de apótema)" % alcance)
	_ok(fonte.contains("modelos.deslocamento_da_sombra(") and fonte.contains("func _direcao_do_sol(")
			and fonte.contains("-sun.global_transform.basis.z"),
		"a vista posiciona o disco pela direção em que o sol da cena caminha")


# 15. Melhoria de terreno na casa: o id de data/sim/melhorias.json escolhe a peça pela tabela do
# módulo, e a vista pergunta o arquétipo ao módulo em vez de repetir nome de peça. As seis peças
# (três da fase 17 e as três da fatia 11: pasto, estrada e porto) entram em DE_CENARIO, então as
# provas de cenário já cobram base em y=0, teto e envelope; aqui fica a costura que os dados sozinhos
# não provam.
func _conferir_melhoria() -> void:
	var m = _modelos()
	var ids := _ids_do_arquivo(CAMINHO_MELHORIAS)
	_ok(ids.size() == 6, "o catálogo de melhorias tem as seis obras de terreno (contadas %d)" % ids.size())
	var sem_peca: Array = []
	var pecas := {}
	for id in ids:
		var arquetipo: String = m.arquetipo_da_melhoria(String(id))
		pecas[arquetipo] = true
		if not DE_CENARIO.has(arquetipo):
			sem_peca.append("%s=%s" % [id, arquetipo])
	_ok(sem_peca.is_empty(),
		"toda melhoria do catálogo escolhe uma peça de cenário com GLB%s" % _lista(" sem %s", sem_peca))
	_ok(pecas.size() == ids.size() and not pecas.has(""),
		"cada melhoria desenha peça própria, sem cair na árvore nem na rocha (achadas %d)" % pecas.size())
	_ok(String(m.arquetipo_da_melhoria("casa_limpa")) == "",
		"melhoria fora do catálogo devolve peça vazia em vez de chutar uma")
	var quebradas: Array = []
	for chave in Modelos.PECA_DA_MELHORIA.keys():
		var alvo := String(Modelos.PECA_DA_MELHORIA[chave])
		if not DE_CENARIO.has(alvo) or m.triangulos(alvo) <= 0:
			quebradas.append("%s->%s" % [chave, alvo])
	_ok(quebradas.is_empty(),
		"toda peça apontada pela tabela existe, carrega e tem triângulo%s" % _lista(" quebrou %s", quebradas))
	# A vista não pode ter segunda tabela nem posicionar a peça no centro da cidade: ela pergunta o
	# arquétipo ao módulo e usa o ponto do tampo da casa, com o nó da melhoria como `top_level`.
	var fonte := _ler_fonte("res://scripts/main.gd")
	_ok(fonte.contains("modelos.arquetipo_da_melhoria(") and fonte.contains("func _montar_melhorias(")
			and fonte.contains("peca.top_level = true"),
		"a cena monta a peça da melhoria pela tabela do módulo, no tampo da casa")


# 18. Colono: o arquétipo dele existe no mapeamento e a tinta também. Antes disso o colono tinha
# arquétipo e não tinha tinta, então caía no default claro do módulo (0.24, 0.22, 0.19) e saía quase
# o dobro de um soldado. A palha do povo de trabalho não repinta o corpo: ela só puxa a faixa de
# time, que é a coroa da peça.
func _conferir_colono() -> void:
	var m = _modelos()
	_ok(m.arquetipo_de("colono") == "colono",
		"o colono desenha a peça própria dele, e não a do trabalhador (%s)" % m.arquetipo_de("colono"))
	_ok(m.TINTA.has("colono"),
		"o colono tem tinta na tabela, em vez de cair no default claro do módulo")
	var tinta_colono: Color = m.TINTA.get("colono", Color.WHITE)
	var tinta_civil: Color = m.TINTA.get("civil", Color.WHITE)
	var l_colono := _luminancia(Vector3(tinta_colono.r, tinta_colono.g, tinta_colono.b))
	var l_civil := _luminancia(Vector3(tinta_civil.r, tinta_civil.g, tinta_civil.b))
	_ok(l_colono >= 0.03 and l_colono <= 0.13,
		"a tinta do colono cai na faixa útil de brilho da tabela, de 0.03 a 0.13 (mediu %.3f)" % l_colono)
	# O default claro tem 0.22 de brilho: contra os 0.117 do civil ele dá razão 1.88 e estoura o
	# limite. A prova pega justamente a regressão que o colono tinha.
	var razao := l_colono / maxf(0.0001, l_civil)
	_ok(razao <= 1.5,
		"a tinta do colono acompanha a do civil, e não o default claro (razão %.3f contra o limite 1.5)" % razao)
	_ok(is_equal_approx(float(m.PESO_DA_PALHA.get("colono", 0.0)), 0.45)
			and is_equal_approx(float(m.PESO_DA_PALHA.get("civil", 0.0)), 0.0),
		"o peso da palha é 0.45 no colono e 0.0 no civil, porque a vista ainda banha o civil")
	var banda_colono := _cor_media_faixa(m.malha_do_corpo("colono", DONO_A), 0.9, 1.0)
	var banda_civil := _cor_media_faixa(m.malha_do_corpo("civil", DONO_A), 0.9, 1.0)
	var d_colono := _distancia_entre(banda_colono, Modelos.PALHA)
	var d_civil := _distancia_entre(banda_civil, Modelos.PALHA)
	_ok(d_colono < d_civil,
		"a faixa de time do colono puxa para a palha e a do civil não (%.3f contra %.3f)" % [d_colono, d_civil])
	var brilho_colono := _luminancia(Vector3(banda_colono.r, banda_colono.g, banda_colono.b))
	var brilho_civil := _luminancia(Vector3(banda_civil.r, banda_civil.g, banda_civil.b))
	_ok(brilho_colono > brilho_civil,
		"a coroa do colono chega mais clara que a do civil (%.3f contra %.3f)" % [brilho_colono, brilho_civil])


# 19. Prato de posse e de classe: cada unidade carrega, na mesma malha e na mesma superfície do
# corpo, um prato que diz de quem é (a cor do dono, inteira) e o que é (a forma da classe). O limite
# honesto está provado aqui e não só comentado: atlatlista e besteiro saem com a marca igual, e
# mosquete e fuzileiro saem com a marca do corpo porque o alcance dos dois no json é 1.
func _conferir_base() -> void:
	var m = _modelos()
	var sem_marca: Array = []
	for arquetipo in DE_UNIDADE:
		if m.marca_de(String(arquetipo)).is_empty():
			sem_marca.append(arquetipo)
	_ok(sem_marca.is_empty() and m.MARCA_POR_ARQUETIPO.size() == DE_UNIDADE.size(),
		"toda peça de unidade tem marca de classe (%d de %d)%s" % [
			m.MARCA_POR_ARQUETIPO.size(), DE_UNIDADE.size(), _lista(" sem %s", sem_marca)])
	var com_prato: Array = []
	for arquetipo in DE_CENARIO:
		if not m.marca_de(String(arquetipo)).is_empty():
			com_prato.append(arquetipo)
	_ok(com_prato.is_empty(), "peça de cenário não ganha prato de dono%s" % _lista(" ganhou %s", com_prato))
	var marcas := {}
	for arquetipo in DE_UNIDADE:
		marcas[m.marca_de(String(arquetipo))] = true
	_ok(marcas.size() == 7,
		"as sete formas de classe aparecem na tabela (%s)" % ", ".join(marcas.keys()))
	# A regra refeita a partir dos dois json de unidade, e não lida da tabela: classe da peça mais o
	# alcance do catálogo têm de chegar na mesma marca que a tabela guarda, unidade por unidade.
	var divergentes: Array = []
	var cobertos := 0
	var sem_peca: Array = []
	for par in _unidades_com_alcance(CAMINHO_UNIDADES) + _unidades_com_alcance(CAMINHO_EXCLUSIVAS):
		var id := String(par[0])
		var arquetipo: String = m.arquetipo_de(id)
		if arquetipo.is_empty():
			sem_peca.append(id)
			continue
		cobertos += 1
		var da_tabela := m.marca_de(arquetipo)
		var da_regra := m.marca_da_unidade(
			String(par[1]), String(m.CLASSE.get(arquetipo, "")), int(par[2]))
		if da_regra != da_tabela:
			divergentes.append("%s=%s/%s" % [id, da_regra, da_tabela])
	_ok(divergentes.is_empty(),
		"a regra de classe refeita dos dois json bate com a tabela de marca nas %d unidades cobertas%s"
		% [cobertos, _lista(" divergiu %s", divergentes)])
	_ok(cobertos == UNIDADES_DO_CATALOGO and sem_peca.is_empty(),
		"as %d unidades dos dois catálogos têm peça e entram na conta da marca (contadas %d)%s" % [
			UNIDADES_DO_CATALOGO, cobertos, _lista(" sem peça %s", sem_peca)])
	var hussardo := m.arquetipo_de("hussardo")
	var infantaria := m.arquetipo_de("infantaria")
	_ok(not hussardo.is_empty() and not m.marca_de(hussardo).is_empty()
			and not infantaria.is_empty() and not m.marca_de(infantaria).is_empty(),
		"o hussardo e a infantaria, que não têm GLB próprio e desenham cavalo_leve e mosquete, chegam ao prato pela marca de classe (hussardo por %s em %s, infantaria por %s em %s)" % [
			hussardo, m.marca_de(hussardo), infantaria, m.marca_de(infantaria)])
	# O limite declarado, medido: as duas armas de arremesso caem na mesma marca, e as duas armas de
	# fogo também, porque o alcance do json é 1. Se alguém mudar a regra, a prova cai e obriga o
	# comentário do módulo e o relatório a mudarem junto.
	_ok(m.marca_de("atlatlista") == m.marca_de("besteiro") and m.marca_de("atlatlista") == "distancia",
		"o limite declarado é medido: atlatlista e besteiro saem com a mesma marca de distância")
	_ok(m.marca_de("mosquete") == m.marca_de("guerreiro") and m.marca_de("fuzileiro") == "corpo",
		"o limite declarado é medido: mosquete e fuzileiro saem com a marca de corpo, igual à do guerreiro")
	# Contorno: fechado, com raio que cabe longe do anel de gasto (0.56 de raio de dentro, medido na
	# vista; a peça anda 1.28 vezes) e com o sentido de giro que dá face de topo para cima.
	var sem_geometria: Array = []
	var giro_errado: Array = []
	var maior_raio := 0.0
	var menor_raio := 100.0
	for marca in marcas.keys():
		var contorno: PackedVector2Array = m.contorno_da_marca(String(marca))
		if contorno.size() < 3:
			sem_geometria.append(marca)
			continue
		if _area_do_contorno(contorno) >= 0.0:
			giro_errado.append(marca)
		for ponto in contorno:
			maior_raio = maxf(maior_raio, ponto.length())
			menor_raio = minf(menor_raio, ponto.length())
	_ok(sem_geometria.is_empty(),
		"toda marca tem contorno fechado de pelo menos três pontos%s" % _lista(" sem %s", sem_geometria))
	_ok(maior_raio <= 0.41 and menor_raio >= 0.10,
		"nenhuma base passa do raio 0.41 e nenhuma encolhe abaixo de 0.10 (maior %.3f, menor %.3f)" % [
			maior_raio, menor_raio])
	_ok(giro_errado.is_empty(),
		"todo contorno gira no sentido que dá face de topo para cima%s" % _lista(" invertido %s", giro_errado))
	# A malha que a vista desenha é o corpo mais o prato, sem triângulo a mais: é a prova de que o
	# prato entra na mesma superfície, e não num nó novo.
	var soma_errada: Array = []
	var sem_prato: Array = []
	var maior_prato := 0
	for arquetipo in DE_UNIDADE + DE_CENARIO:
		var nome := String(arquetipo)
		var da_base := m.triangulos_da_base(nome, DONO_A)
		var da_peca := m.triangulos(nome)
		var so_corpo := m.triangulos_do_corpo(nome)
		if da_peca != so_corpo + da_base:
			soma_errada.append("%s=%d/%d" % [nome, da_peca, so_corpo + da_base])
		if DE_UNIDADE.has(nome):
			maior_prato = maxi(maior_prato, da_base)
			if da_base <= 0:
				sem_prato.append(nome)
	_ok(soma_errada.is_empty(),
		"a malha do jogo é o corpo mais o prato, com uma superfície só%s" % _lista(" fora %s", soma_errada))
	_ok(sem_prato.is_empty(), "toda peça de unidade sai com o prato emitido%s" % _lista(" sem %s", sem_prato))
	# A cor do prato é a do dono inteira, com o mesmo fator de tampo do corpo: é isso que faz o dono
	# se ler a 40 px. Aqui a conta é feita nos dois donos de referência da suíte; a distância entre
	# os seis donos de CORES_DONO é medida na ferramenta de leitura, com a luz da cena.
	var erradas: Array = []
	var pior_desvio := 0.0
	for dono in [DONO_A, DONO_B]:
		var esperado := _esperado_do_tampo(dono)
		for arquetipo in ["guerreiro", "civil", "galera", "aereo"]:
			var cor := _cor_do_topo_da_base(m.malha_da_base(String(arquetipo), dono))
			var desvio := _desvio_por_canal(cor, esperado)
			pior_desvio = maxf(pior_desvio, desvio)
			if desvio > TOLERANCIA_DE_COR_DA_MALHA:
				erradas.append("%s/%s=%.4f" % [arquetipo, dono.to_html(false), desvio])
	_ok(erradas.is_empty(),
		"o tampo do prato sai na cor do dono com o fator de tampo do corpo, dentro do degrau de 8 bits da malha (pior desvio %.4f de %.4f)%s" % [
			pior_desvio, TOLERANCIA_DE_COR_DA_MALHA, _lista(" fora %s", erradas)])
	# O par esperado e obtido de uma entrada só, impresso em toda rodada: sem ele a falha acima só
	# dizia quem estava fora, e não quanto. O desvio é o número que separa arredondamento de cor errada.
	var medido_exemplo := _cor_do_topo_da_base(m.malha_da_base("guerreiro", DONO_A))
	var esperado_exemplo := _esperado_do_tampo(DONO_A)
	print("tampo do prato guerreiro/%s: esperado (%.4f, %.4f, %.4f), medido (%.4f, %.4f, %.4f), desvio %.4f de %.4f" % [
		DONO_A.to_html(false), esperado_exemplo.r, esperado_exemplo.g, esperado_exemplo.b,
		medido_exemplo.r, medido_exemplo.g, medido_exemplo.b,
		_desvio_por_canal(medido_exemplo, esperado_exemplo), TOLERANCIA_DE_COR_DA_MALHA])
	# O mesmo par na conta de 8 bits por canal, que é como o vértice guarda a cor: se os dois lados
	# caírem no mesmo inteiro, o que sobrou de diferença é o arredondamento da malha e não cor errada.
	print("tampo do prato em 8 bits: esperado (%d, %d, %d) de 255, medido (%d, %d, %d)" % [
		int(round(esperado_exemplo.r * 255.0)), int(round(esperado_exemplo.g * 255.0)),
		int(round(esperado_exemplo.b * 255.0)), int(round(medido_exemplo.r * 255.0)),
		int(round(medido_exemplo.g * 255.0)), int(round(medido_exemplo.b * 255.0))])
	var topo_a := _cor_do_topo_da_base(m.malha_da_base("guerreiro", DONO_A))
	var topo_b := _cor_do_topo_da_base(m.malha_da_base("guerreiro", DONO_B))
	_ok(not topo_a.is_equal_approx(topo_b),
		"dono diferente muda a cor do prato e a malha não é cacheada por engano")
	# O prato não pode mexer no número que a doc publica: ele assenta no chão, com o topo abaixo da
	# peça mais baixa, então altura e caixa continuam as do corpo.
	var desvios: Array = []
	var flutuando: Array = []
	for arquetipo in DE_UNIDADE:
		var nome := String(arquetipo)
		var do_corpo := m.malha_do_corpo(nome, Color.WHITE).get_aabb()
		var cheia := m.altura(nome)
		if do_corpo.size.y > 0.0001 and absf(cheia - do_corpo.size.y) / do_corpo.size.y > 0.01:
			desvios.append("%s=%.4f/%.4f" % [nome, cheia, do_corpo.size.y])
		var no_chao := m.malha(nome, DONO_A).get_aabb().position.y
		if absf(no_chao) > 0.001:
			flutuando.append("%s=%.4f" % [nome, no_chao])
	_ok(desvios.is_empty(),
		"o prato não muda a altura da peça que a doc publica (variação máxima de um por cento)%s"
		% _lista(" fora %s", desvios))
	_ok(flutuando.is_empty(), "o prato assenta no chão da peça, sem afundar nem flutuar%s" % _lista(" fora %s", flutuando))
	# O pior custo de triângulo com o prato, medido e impresso: número que o relatório cita.
	var pior := ""
	var pior_custo := 0
	for arquetipo in DE_UNIDADE:
		var custo := m.triangulos(String(arquetipo))
		if custo > pior_custo:
			pior_custo = custo
			pior = String(arquetipo)
	_ok(pior_custo <= Modelos.teto_da_peca(pior),
		"a peça mais cara com o prato continua no teto (%s com %d de %d)" % [
			pior, pior_custo, Modelos.teto_da_peca(pior)])
	print("prato: pior peca com prato %s com %d triangulos de %d; prato mais caro custa %d" % [
		pior, pior_custo, Modelos.teto_da_peca(pior), maior_prato])


func _cor_do_topo_da_base(malha: ArrayMesh) -> Color:
	# Cor média dos vértices do tampo do prato, escolhidos pela normal e não pela altura: a parede
	# tem vértice na mesma altura do tampo, então faixa de altura pegaria os dois.
	if malha.get_surface_count() == 0:
		return Color.BLACK
	var arrays := malha.surface_get_arrays(0)
	var normais: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var cores: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var soma := Color(0.0, 0.0, 0.0, 0.0)
	var n := 0
	for i in range(cores.size()):
		if normais[i].y <= 0.7:
			continue
		soma.r += cores[i].r
		soma.g += cores[i].g
		soma.b += cores[i].b
		n += 1
	if n == 0:
		return Color.BLACK
	return Color(soma.r / n, soma.g / n, soma.b / n)


func _esperado_do_tampo(dono: Color) -> Color:
	# A regra do módulo, escrita com as constantes dele: a cor do dono inteira vezes o fator de tampo
	# do corpo. O clamp existe porque o fator passa de 1 e dono claro pode estourar o canal.
	return Color(
		minf(1.0, dono.r * Modelos.FATOR_DE_TOPO),
		minf(1.0, dono.g * Modelos.FATOR_DE_TOPO),
		minf(1.0, dono.b * Modelos.FATOR_DE_TOPO))


func _desvio_por_canal(a: Color, b: Color) -> float:
	# Maior diferença por canal, e não a soma dos três: o arredondamento da cor do vértice vive em
	# cada canal, então somar os canais só inflaria a folga sem medir nada a mais.
	return maxf(absf(a.r - b.r), maxf(absf(a.g - b.g), absf(a.b - b.b)))


func _area_do_contorno(contorno: PackedVector2Array) -> float:
	# Área assinada em xz. Negativa é o sentido que faz o leque de topo nascer com (b - a) x (c - a)
	# apontando para +Y, que é a face de cima que o material de cull back desenha.
	var soma := 0.0
	var n := contorno.size()
	if n < 3:
		return 0.0
	for i in range(n):
		var j := (i + 1) % n
		soma += contorno[i].x * contorno[j].y - contorno[j].x * contorno[i].y
	return soma * 0.5


func _distancia_entre(a: Color, b: Color) -> float:
	return absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b)


func _unidades_com_alcance(caminho: String) -> Array:
	# [id, classe, alcance] por unidade do json. A prova da marca lê o catálogo por conta própria,
	# em vez de importar a tabela do módulo, para a conta ser independente do que ela cobra.
	var texto := _ler_fonte(caminho)
	if texto.is_empty():
		return []
	var dados = JSON.parse_string(texto)
	if dados == null:
		return []
	var itens: Array = []
	if dados is Dictionary:
		for chave in dados.keys():
			if dados[chave] is Dictionary:
				itens.append(dados[chave])
	elif dados is Array:
		for item in dados:
			if item is Dictionary:
				itens.append(item)
	var lista: Array = []
	for item in itens:
		var unidade: Dictionary = item
		if not unidade.has("id") or not unidade.has("alcance"):
			continue
		lista.append([String(unidade["id"]), String(unidade.get("classe", "")), int(unidade["alcance"])])
	return lista


func _ler_fonte(caminho: String) -> String:
	var arquivo := FileAccess.open(caminho, FileAccess.READ)
	if arquivo == null:
		return ""
	var texto := arquivo.get_as_text()
	arquivo.close()
	return texto


func _cor_media(malha: ArrayMesh) -> Color:
	return _cor_media_faixa(malha, 0.0, 1.0)


func _cor_media_faixa(malha: ArrayMesh, de: float, ate: float) -> Color:
	# Média das cores dos vértices que caem na faixa de altura pedida, medida na malha pintada.
	if malha.get_surface_count() == 0:
		return Color.BLACK
	var arrays := malha.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var cores: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var caixa := malha.get_aabb()
	var vao: float = maxf(0.0001, caixa.size.y)
	var soma := Color(0.0, 0.0, 0.0, 0.0)
	var n := 0
	for i in range(vertices.size()):
		var relativo: float = clampf((vertices[i].y - caixa.position.y) / vao, 0.0, 1.0)
		if relativo < de or relativo > ate:
			continue
		soma.r += cores[i].r
		soma.g += cores[i].g
		soma.b += cores[i].b
		n += 1
	if n == 0:
		return Color.BLACK
	return Color(soma.r / n, soma.g / n, soma.b / n)


func _luminancia(v: Vector3) -> float:
	return v.x * 0.2126 + v.y * 0.7152 + v.z * 0.0722


func _lista(modelo: String, itens: Array) -> String:
	if itens.is_empty():
		return ""
	return " " + (modelo % ", ".join(itens))


# Tabela de medidas que alimenta docs/estudio/60-modelos-3d.md. "arquivo" é o GLB como veio do
# forma e "jogo" é a malha pintada com a escala relativa do módulo. Sai no log da suíte de
# propósito, para o número da doc ter comando que o reproduz. A tabela mede o CORPO da peça, sem o
# prato de posse: o prato é chão de leitura e não forma, e somá-lo aqui mudaria todo número já
# publicado na doc. O prato tem teto próprio, cobrado em _conferir_base.
func _medir() -> void:
	var m = _modelos()
	print("peca      arquivo x/y/z          jogo x/y/z             base   tri  vert  sup classe")
	for arquetipo in DE_UNIDADE + DE_CENARIO:
		var nome := String(arquetipo)
		var medida := _do_arquivo(nome)
		var do_arquivo: AABB = medida["caixa"]
		var malha: ArrayMesh = m.malha_do_corpo(nome, Color.WHITE)
		var caixa: AABB = malha.get_aabb()
		var vertices := 0
		for superficie in range(malha.get_surface_count()):
			vertices += (malha.surface_get_arrays(superficie)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		print("%-9s %.3f/%.3f/%.3f      %.3f/%.3f/%.3f     %.4f  %3d  %3d   %d   %s" % [
			nome,
			do_arquivo.size.x, do_arquivo.size.y, do_arquivo.size.z,
			caixa.size.x, caixa.size.y, caixa.size.z, caixa.position.y,
			m.triangulos_do_corpo(nome), vertices, malha.get_surface_count(),
			String(Modelos.CLASSE[nome])])


# Mede o GLB sem passar pelo módulo: caixa no espaço do arquivo, número de malhas, nome dos nós e
# custo. É a medida que prova o pivô do arquivo e a unicidade do desenho.
func _do_arquivo(arquetipo: String) -> Dictionary:
	var medida := {"caixa": AABB(), "malhas": 0, "nomes": [], "vertices": 0, "triangulos": 0}
	var caminho := PASTA % arquetipo
	if not ResourceLoader.exists(caminho):
		return medida
	var recurso = load(caminho)
	if recurso == null or not (recurso is PackedScene):
		return medida
	var raiz = (recurso as PackedScene).instantiate()
	if raiz == null:
		return medida
	var fila: Array = [[raiz, Transform3D.IDENTITY]]
	var caixa := AABB()
	var achou := false
	while not fila.is_empty():
		var par: Array = fila.pop_back()
		var no: Node = par[0]
		var de: Transform3D = par[1]
		var aqui := de
		if no is Node3D:
			aqui = de * (no as Node3D).transform
		if no is MeshInstance3D:
			var mi := no as MeshInstance3D
			if mi.mesh is ArrayMesh and (mi.mesh as ArrayMesh).get_surface_count() > 0:
				var malha := mi.mesh as ArrayMesh
				medida["malhas"] = int(medida["malhas"]) + 1
				(medida["nomes"] as Array).append(String(no.name))
				for superficie in range(malha.get_surface_count()):
					var arrays := malha.surface_get_arrays(superficie)
					var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
					medida["vertices"] = int(medida["vertices"]) + vertices.size()
					var indices = arrays[Mesh.ARRAY_INDEX]
					if indices == null:
						medida["triangulos"] = int(medida["triangulos"]) + vertices.size() / 3
					else:
						medida["triangulos"] = int(medida["triangulos"]) + (indices as PackedInt32Array).size() / 3
				var c: AABB = aqui * malha.get_aabb()
				caixa = c if not achou else caixa.merge(c)
				achou = true
		for filho in no.get_children():
			fila.push_back([filho, aqui])
	raiz.free()
	if achou:
		medida["caixa"] = caixa
	return medida
