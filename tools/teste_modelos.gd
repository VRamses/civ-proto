extends SceneTree
# Prova das peças de modelo: o conversor de GLB do forma, a cor por regra, o cache, os tetos e a
# degradação quando falta peça. Não monta cena: mede a malha que o módulo devolve.
# Roda sem tela: Godot --headless --path . --script tools/teste_modelos.gd --quit

const Modelos := preload("res://scripts/modelos3d.gd")
const CAMINHO_UNIDADES := "res://data/sim/unidades.json"
const PASTA := "res://assets/modelos/%s.glb"

# Os sete arquétipos de unidade e as duas peças de cenário, na ordem em que o módulo os trata.
const DE_UNIDADE := ["guerreiro", "lanceiro", "arqueiro", "civil", "montado", "cerco", "barco"]
const DE_CENARIO := ["arvore", "rocha"]

const DONO_A := Color(0.18, 0.45, 0.22)
const DONO_B := Color(0.62, 0.18, 0.16)

# Total esperado de provas: o N é um contrato, não um acidente da máquina.
# Uma prova que aborta antes de contar (SCRIPT ERROR na avaliação do argumento
# do _ok, por exemplo) não soma em provas nem em falhas, então só o total
# entrega o aborto.
const TOTAL_ESPERADO := 65

var falhas := 0
var provas := 0


func _initialize() -> void:
	print("== teste das peças de modelo ==")
	_conferir_catalogo()
	_conferir_carga()
	_conferir_cor_por_normal()
	_conferir_cache_e_material()
	_conferir_cor_do_dono()
	_conferir_peca_ausente()
	_conferir_cenario()
	_conferir_envelope()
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
	var arquivo := FileAccess.open(CAMINHO_UNIDADES, FileAccess.READ)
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
	_ok(usados.size() == DE_UNIDADE.size(),
		"os vinte e seis ids cabem em sete arquétipos (contados %d)" % usados.size())
	var fora: Array = []
	for arquetipo in usados.keys():
		if not DE_UNIDADE.has(String(arquetipo)):
			fora.append(arquetipo)
	_ok(fora.is_empty(), "nenhum id cai em arquétipo inventado%s" % _lista(" fora %s", fora))
	_ok(String(m.arquetipo_de("id_que_nao_existe")) == "",
		"id fora do catálogo devolve arquétipo vazio em vez de chutar um")


# 2. Cada GLB carrega, vira uma superfície com cor de vértice e cabe no teto do papel.
func _conferir_carga() -> void:
	var m = _modelos()
	var sem_cor: Array = []
	var multi_superficie: Array = []
	var fora_do_teto: Array = []
	for arquetipo in DE_UNIDADE + DE_CENARIO:
		var malha: ArrayMesh = m.malha(String(arquetipo), Color.WHITE)
		var triangulos: int = malha.get_faces().size() / 3
		var teto: int = Modelos.TETO_CENARIO if DE_CENARIO.has(arquetipo) else Modelos.TETO_POR_UNIDADE
		if malha.get_surface_count() != 1:
			multi_superficie.append("%s=%d" % [arquetipo, malha.get_surface_count()])
		if triangulos < 6 or triangulos > teto:
			fora_do_teto.append("%s=%d/%d" % [arquetipo, triangulos, teto])
		if not _tem_cor(malha):
			sem_cor.append(arquetipo)
	_ok(multi_superficie.is_empty(), "toda peça vira uma superfície só%s" % _lista(" fora %s", multi_superficie))
	_ok(fora_do_teto.is_empty(), "toda peça cabe no teto de triângulo do papel%s" % _lista(" estourou %s", fora_do_teto))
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
# fundo. A conta é feita nas nove peças juntas para ter face de fundo em quantidade.
func _conferir_cor_por_normal() -> void:
	var m = _modelos()
	var soma_topo := Vector3.ZERO
	var soma_lateral := Vector3.ZERO
	var soma_fundo := Vector3.ZERO
	var n_topo := 0
	var n_lateral := 0
	var n_fundo := 0
	for arquetipo in DE_UNIDADE + DE_CENARIO:
		var malha: ArrayMesh = m.malha(String(arquetipo), Color.WHITE)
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
	_ok(n_topo > 0 and n_lateral > 0 and n_fundo > 0, "as nove peças têm face de tampo, de lateral e de fundo")
	var topo := _luminancia(soma_topo / maxf(1.0, float(n_topo)))
	var lateral := _luminancia(soma_lateral / maxf(1.0, float(n_lateral)))
	var fundo := _luminancia(soma_fundo / maxf(1.0, float(n_fundo)))
	_ok(topo > lateral, "tampo mais claro que lateral (%.4f contra %.4f)" % [topo, lateral])
	_ok(lateral > fundo, "lateral mais clara que fundo (%.4f contra %.4f)" % [lateral, fundo])
	# O fator é o do módulo, não um número solto na prova: se ele mudar, a prova acompanha.
	_ok(is_equal_approx(Modelos.FATOR_DE_TOPO, 1.45) and is_equal_approx(Modelos.FATOR_DE_FUNDO, 0.42),
		"os fatores da regra de cor continuam sendo tampo 1.45 e fundo 0.42")


# 4. Cache e material único: a segunda chamada devolve a mesma malha e o material é um só para
# toda a cena, compartilhado com a cidade.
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
	var no = m.montar(Node3D.new(), "guerreiro", DONO_A, 0.92)
	_ok(no.material_override == material, "a peça montada usa o material único")
	_ok(is_equal_approx(no.scale.x, 0.92), "a peça montada respeita a escala pedida")
	no.get_parent().free()


# 5. A cor do dono muda a peça de time e não muda cenário.
func _conferir_cor_do_dono() -> void:
	var m = _modelos()
	var a := _cor_media(m.malha("guerreiro", DONO_A))
	var b := _cor_media(m.malha("guerreiro", DONO_B))
	var distancia := absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b)
	_ok(distancia > 0.01, "dono diferente muda a cor da unidade (%.4f de diferença)" % distancia)
	_ok(m.tem_faixa_de_time("guerreiro") and not m.tem_faixa_de_time("arvore"),
		"unidade tem faixa de time e árvore não")
	for peca in DE_CENARIO:
		var c1 := _cor_media(m.malha(String(peca), DONO_A))
		var c2 := _cor_media(m.malha(String(peca), DONO_B))
		_ok(c1.is_equal_approx(c2), "cenário %s não muda de cor com o dono" % String(peca))
	# A faixa de time tem de ficar no alto da peça, não no meio dos pés.
	var alto := _cor_media_faixa(m.malha("guerreiro", DONO_A), 0.75, 1.0)
	var baixo := _cor_media_faixa(m.malha("guerreiro", DONO_A), 0.0, 0.25)
	var contraste := absf(alto.r - baixo.r) + absf(alto.g - baixo.g) + absf(alto.b - baixo.b)
	_ok(contraste > 0.01, "o alto da unidade é mais de time que a base (%.4f de diferença)" % contraste)


# 6. Peça ausente não derruba: malha vazia, contagem zero e o módulo segue utilizável.
func _conferir_peca_ausente() -> void:
	var m = _modelos()
	var vazia: ArrayMesh = m.malha("peca_que_nao_existe", Color.WHITE)
	_ok(vazia != null and vazia.get_surface_count() == 0, "peça ausente devolve malha vazia")
	_ok(m.triangulos("peca_que_nao_existe") == 0, "peça ausente conta zero triângulo")
	_ok(is_equal_approx(m.altura("peca_que_nao_existe"), 0.0), "peça ausente tem altura zero")
	var depois: ArrayMesh = m.malha("guerreiro", DONO_A)
	_ok(depois.get_surface_count() == 1, "o módulo continua servindo peça boa depois da ausente")


# 7. Cenário: árvore e rocha dentro do teto próprio e com altura de enfeite, não de unidade.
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


# 8. Envelope: a peça cabe no hexágono e a unidade tem altura de unidade, assentada em y=0.
func _conferir_envelope() -> void:
	var m = _modelos()
	for arquetipo in DE_UNIDADE:
		var nome := String(arquetipo)
		var caixa: AABB = m.malha(nome, Color.WHITE).get_aabb()
		_ok(caixa.size.x <= Modelos.LARGURA_MAXIMA,
			"unidade %s tem largura dentro do envelope (%.3f)" % [nome, caixa.size.x])
		_ok(caixa.size.z <= Modelos.PROFUNDIDADE_MAXIMA,
			"unidade %s tem profundidade dentro do envelope (%.3f)" % [nome, caixa.size.z])
		_ok(caixa.end.y >= Modelos.ALTURA_MINIMA and caixa.end.y <= Modelos.ALTURA_MAXIMA,
			"unidade %s tem altura de unidade (%.3f)" % [nome, caixa.end.y])
		_ok(absf(caixa.position.y) < 0.002,
			"unidade %s tem a base em y=0 para assentar no tampo (%.4f)" % [nome, caixa.position.y])
	for peca in DE_CENARIO:
		var nome := String(peca)
		var caixa: AABB = m.malha(nome, Color.WHITE).get_aabb()
		_ok(absf(caixa.position.y) < 0.002 and caixa.size.x <= 0.45,
			"cenário %s assenta em y=0 e cabe no tile (base %.4f, largura %.3f)" % [nome, caixa.position.y, caixa.size.x])


func _tem_cor(malha: ArrayMesh) -> bool:
	if malha.get_surface_count() == 0:
		return false
	var arrays := malha.surface_get_arrays(0)
	if arrays[Mesh.ARRAY_COLOR] == null:
		return false
	var cores: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	return cores.size() > 0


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
