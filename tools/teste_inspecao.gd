extends SceneTree
# Prova da classificação da casa e do cartão de inspeção que aparece no hover: cada casa do
# mapa vira texto, o texto bate com o grid, e o cartão desenha esse texto sem passar do teto
# de linhas, sem campo vazio, sem pegar o mouse do mapa e com contraste de leitura.
# Roda sem tela: Godot --headless --path . --script tools/teste_inspecao.gd --quit-after 900

const HEX_GRID := preload("res://scripts/hex_grid.gd")
const INFO := preload("res://scripts/tile_info.gd")
const INSPECAO := preload("res://scripts/ui/inspecao.gd")
const TERRITORIO := preload("res://scripts/sim/territorio.gd")
const T := preload("res://scripts/ui/tokens.gd")

const SEMENTE := 20261201
const LARGURA := 34
const ALTURA := 24
const CASAS := LARGURA * ALTURA
const TIPOS := ["água", "planície", "campo", "floresta", "colina", "montanha"]

# As tabelas de espera são literais de propósito: se a prova lesse as mesmas constantes de
# tile_info.gd, ela provaria que o arquivo concorda consigo mesmo, e não que ele diz o que o
# grid mostra.
const BIOMA_ESPERADO := {
	"água": "Água",
	"planície": "Planície",
	"campo": "Campo",
	"floresta": "Floresta",
	"colina": "Colina",
	"montanha": "Montanha",
}
const RELEVO_ESPERADO := {
	"água": "Plano",
	"colina": "Domo",
	"montanha": "Serra",
}
const RELEVO_CHAPADO := "Chapado"
const NOME_DO_RENDIMENTO := {
	"comida": "Comida",
	"producao": "Produção",
	"ouro": "Ouro",
	"ciencia": "Ciência",
	"cultura": "Cultura",
}
const SEM_RENDIMENTO := "Sem rendimento"

# Mínimo de leitura para texto pequeno sobre o cartão: o projeto usa 4,5:1 para corpo de texto
# e 3:1 só para texto grande. O cartão é corpo, então a régua aqui é a de 4,5:1.
const CONTRASTE_MINIMO := 4.5

# Provas fixas: as sete por casa contam o mapa inteiro e viram CASAS * PROVAS_POR_CASA. O
# resto são as provas de contexto, de cartão e de contraste, que não dependem do tamanho do
# mapa. As duas constantes existem para o número abaixo ser conta, e não um número mágico.
const PROVAS_POR_CASA := 7
const PROVAS_FIXAS := 67

# Total esperado de provas: o N é um contrato, não um acidente da máquina. Uma prova que
# aborta antes de contar (SCRIPT ERROR na avaliação do argumento do _ok, por exemplo) não
# soma em provas nem em falhas, então só o total entrega o aborto.
const TOTAL_ESPERADO := CASAS * PROVAS_POR_CASA + PROVAS_FIXAS

var falhas := 0
var provas := 0


func _initialize() -> void:
	# Um quadro antes de montar o cartão: sem isso o nó entra na árvore mas o _ready, que é
	# quem aplica o tema do projeto, ainda não rodou, e a prova estaria medindo uma tela que
	# nunca existe no jogo.
	await process_frame
	print("== teste INSPECAO ==")
	var g = HEX_GRID.new()
	g.generate(SEMENTE, LARGURA, ALTURA)
	_conferir_mapa(g)
	_conferir_classificacao(g)
	_conferir_contexto(g)
	_conferir_cartao(g)
	_conferir_contraste()
	g.free()
	print("")
	if provas != TOTAL_ESPERADO:
		print("FALHOU: INSPECAO: contou %d provas, esperava %d" % [provas, TOTAL_ESPERADO])
		falhas += 1
	print("provas: %d | falhas: %d" % [provas, falhas])
	if falhas > 0:
		print("TESTE INSPECAO FALHOU")
		quit(1)
	else:
		print("TESTE INSPECAO OK")
		quit(0)


func _ok(condicao: bool, texto: String) -> void:
	provas += 1
	if condicao:
		return
	falhas += 1
	print("FALHA: " + texto)


# ---------------------------------------------------------------- mapa da prova

func _conferir_mapa(g) -> void:
	_ok(g.tiles.size() == CASAS, "o mapa da prova tem %d casas, contou %d" % [CASAS, g.tiles.size()])
	for tipo in TIPOS:
		var quantas := 0
		for p in g.tiles:
			var tile: Dictionary = g.tiles[p]
			if String(tile.get("type", "")) == String(tipo):
				quantas += 1
		_ok(quantas > 0, "o mapa tem casa do tipo %s: %d" % [String(tipo), quantas])


# ------------------------------------------------- classificação contra o grid

func _conferir_classificacao(g) -> void:
	var vistas := 0
	var chaves := {}
	for p in g.tiles:
		var tile: Dictionary = g.tiles[p]
		var tipo := String(tile.get("type", ""))
		var nivel := int(tile.get("level", 0))
		var agua := bool(tile.get("water", false))
		var onde := "casa %d, %d" % [p.x, p.y]
		var dados: Dictionary = INFO.classificar(tile)

		_ok(String(dados.get("bioma", "")) == String(BIOMA_ESPERADO.get(tipo, "")),
			"%s: bioma do tipo %s" % [onde, tipo])
		_ok(String(dados.get("camada", "")) == "Nível %d" % nivel,
			"%s: camada bate com o nível %d do grid" % [onde, nivel])
		_ok(String(dados.get("margem", "")) == ("Água" if agua else "Terra firme"),
			"%s: margem bate com water=%s do grid" % [onde, str(agua)])
		_ok(String(dados.get("relevo", "")) == _relevo_esperado(tipo),
			"%s: relevo do tipo %s" % [onde, tipo])
		_ok(String(dados.get("chave", "")) == "casa:%d:%d" % [p.x, p.y],
			"%s: chave estável da casa" % onde)

		# Nenhum campo vazio e nenhum campo faltando: a casa inteira tem que chegar à tela.
		var campos := 0
		var vazios := []
		for chave in INFO.CHAVES:
			if not dados.has(String(chave)):
				continue
			campos += 1
			if String(dados[String(chave)]).strip_edges().is_empty():
				vazios.append(String(chave))
		_ok(campos >= 8 and vazios.is_empty(),
			"%s: %d campos, %d vazios (%s)" % [onde, campos, vazios.size(), ", ".join(vazios)])

		var rendimento := String(dados.get("rendimento", ""))
		_ok(_rendimento_confere(rendimento, tipo),
			"%s: rendimento \"%s\" bate com a tabela de territorio.gd" % [onde, rendimento])

		vistas += 1
		chaves[String(dados.get("chave", ""))] = true

	_ok(vistas == CASAS, "a classificação passou por %d casas, esperava %d" % [vistas, CASAS])
	_ok(chaves.size() == vistas, "cada casa tem chave própria: %d chaves para %d casas" % [chaves.size(), vistas])

	# Classificar duas vezes a mesma casa não pode dar texto diferente, senão o hover pisca.
	var amostra: Dictionary = g.tiles[Vector2i(7, 5)] if g.tiles.has(Vector2i(7, 5)) else g.tiles[g.tiles.keys()[0]]
	_ok(INFO.classificar(amostra) == INFO.classificar(amostra),
		"classificar a mesma casa duas vezes dá o mesmo texto")


func _relevo_esperado(tipo: String) -> String:
	if RELEVO_ESPERADO.has(tipo):
		return String(RELEVO_ESPERADO[tipo])
	return RELEVO_CHAPADO


func _rendimento_confere(texto: String, tipo: String) -> bool:
	# O esperado é montado aqui, a partir da tabela pública de territorio.gd, com os nomes em
	# português escritos nesta prova. Assim o texto do cartão é conferido contra a regra do
	# jogo, e não contra a fala de tile_info.gd.
	var renda: Dictionary = TERRITORIO.rendimento_do_tile(tipo)
	var partes := []
	for chave in TERRITORIO.CHAVES:
		var valor := int(renda.get(chave, 0))
		if valor <= 0:
			continue
		if partes.size() >= INFO.MAXIMO_POR_LISTA:
			break
		partes.append("%s %d" % [String(NOME_DO_RENDIMENTO.get(chave, chave)), valor])
	var esperado := SEM_RENDIMENTO if partes.is_empty() else ", ".join(partes)
	if texto != esperado:
		return false
	# Teto de itens por lista, o mesmo do cartão: lista comprida é lista que ninguém lê.
	return texto.split(", ", false).size() <= INFO.MAXIMO_POR_LISTA


# ------------------------------------------------------- contexto da partida

func _conferir_contexto(g) -> void:
	var divergencias := 0
	var livres := 0
	var bloqueadas := 0
	for p in g.tiles:
		var tile: Dictionary = g.tiles[p]
		var passavel: bool = g.is_passable(p)
		if passavel:
			livres += 1
		else:
			bloqueadas += 1
		var esperado := "Passável" if passavel else "Intransponível"
		var dados: Dictionary = INFO.classificar(tile, {"passavel": passavel})
		if String(dados.get("passagem", "")) != esperado:
			divergencias += 1
	_ok(divergencias == 0, "a passagem de todas as casas bate com grid.is_passable: %d divergências" % divergencias)
	_ok(livres > 0, "a prova da passagem cobriu casa passável: %d" % livres)
	_ok(bloqueadas > 0, "a prova da passagem cobriu casa bloqueada: %d" % bloqueadas)

	var terra: Dictionary = _casa_de(g, false)
	var sem: Dictionary = INFO.classificar(terra)
	_ok(not sem.has("passagem"), "sem contexto a classificação não inventa passagem")
	_ok(not sem.has("dono"), "sem contexto a classificação não inventa dono")
	_ok(not sem.has("unidade"), "sem contexto a classificação não inventa unidade")
	_ok(not sem.has("melhoria"), "sem contexto a classificação não inventa melhoria")
	_ok(not sem.has("recurso"), "sem contexto a classificação não inventa recurso")

	var vazio: Dictionary = INFO.classificar(terra, {"passavel": true, "dono": "", "unidade": "", "melhoria": "", "recurso": ""})
	_ok(String(vazio.get("dono", "")) == "Sem dono", "dono vazio vira a frase que diz que não há")
	_ok(String(vazio.get("unidade", "")) == "Sem unidade", "unidade vazia vira a frase que diz que não há")
	_ok(String(vazio.get("melhoria", "")) == "Sem melhoria", "melhoria vazia vira a frase que diz que não há")
	_ok(String(vazio.get("recurso", "")) == "Sem recurso", "recurso vazio vira a frase que diz que não há")
	_ok(String(vazio.get("passagem", "")) == "Passável", "casa passável se diz passável")

	var cheio: Dictionary = INFO.classificar(terra, {
		"passavel": false, "dono": "Roma", "unidade": "Guerreiro", "melhoria": "Fazenda",
		"recurso": "Trigo", "recurso_renda": {"comida": 1},
	})
	_ok(String(cheio.get("dono", "")) == "Roma", "o nome do dono vem do contexto")
	_ok(String(cheio.get("unidade", "")) == "Guerreiro", "o nome da unidade vem do contexto")
	_ok(String(cheio.get("melhoria", "")) == "Fazenda", "o nome da melhoria vem do contexto")
	_ok(String(cheio.get("passagem", "")) == "Intransponível", "casa bloqueada se diz intransponível")
	_ok(String(cheio.get("recurso", "")) == "Trigo (Comida +1)",
		"o recurso sai com o que ele soma: %s" % String(cheio.get("recurso", "")))
	# Recurso de luxo é o único que soma felicidade, e é a parcela que o cartão precisa saber
	# escrever sem inventar número: a renda chega pronta do mapa.
	var com_luxo: Dictionary = INFO.classificar(terra, {"recurso": "Especiarias", "recurso_renda": {"felicidade": 1}})
	_ok(String(com_luxo.get("recurso", "")) == "Especiarias (Felicidade +1)",
		"recurso de luxo escreve a felicidade: %s" % String(com_luxo.get("recurso", "")))
	_ok(INFO.texto_do_recurso("Pedra", {}) == "Pedra", "recurso sem renda sai só com o nome")

	var manchado: Dictionary = INFO.classificar(terra, {"dono": "  Roma  "})
	_ok(String(manchado.get("dono", "")) == "Roma", "espaço em volta do nome não chega na tela")


# ------------------------------------------------------------------- o cartão

func _conferir_cartao(g) -> void:
	var terra: Dictionary = _casa_de(g, false)
	var agua: Dictionary = _casa_de(g, true)
	_ok(not terra.is_empty() and not agua.is_empty(), "o mapa tem casa de terra e casa de água para o cartão mostrar")

	var cartao = INSPECAO.new()
	root.add_child(cartao)

	_ok(not cartao.aberto(), "o cartão nasce fechado")
	_ok(cartao.linhas().is_empty(), "cartão fechado não desenha linha")
	_ok(cartao.rotulos_do_cartao().size() >= 10,
		"o cartão tem título, classe, cabeçalho e itens: %d rótulos" % cartao.rotulos_do_cartao().size())
	_ok(_sem_fonte_do_projeto(cartao), "o tema do projeto chega em todos os rótulos do cartão")

	cartao.mostrar(terra)
	var linhas_chapadas: Array = cartao.linhas()
	_ok(cartao.aberto(), "mostrar abre o cartão")
	_ok(linhas_chapadas.size() == 7,
		"sem contexto o cartão escreve 7 linhas, contou %d" % linhas_chapadas.size())
	var pos_da_terra: Vector2i = terra.get("pos", Vector2i.ZERO)
	_ok(not linhas_chapadas.is_empty() and String(linhas_chapadas[0]) == "Casa %d, %d" % [pos_da_terra.x, pos_da_terra.y],
		"a primeira linha diz qual casa é: %s" % (String(linhas_chapadas[0]) if not linhas_chapadas.is_empty() else "nada"))
	var tipo_da_terra := String(terra.get("type", ""))
	var nivel_da_terra := int(terra.get("level", 0))
	var classe_esperada := "%s, nível %d" % [String(BIOMA_ESPERADO.get(tipo_da_terra, "")), nivel_da_terra]
	_ok(linhas_chapadas.size() >= 2 and String(linhas_chapadas[1]) == classe_esperada,
		"a segunda linha é a classe da casa: %s" % classe_esperada)

	var contexto := {
		"passavel": g.is_passable(pos_da_terra),
		"dono": "Roma",
		"unidade": "Guerreiro",
		"melhoria": "Fazenda",
		"recurso": "Trigo",
		"recurso_renda": {"comida": 1},
	}
	cartao.mostrar(terra, contexto)
	var linhas: Array = cartao.linhas()
	_ok(linhas.size() == cartao.limite_de_linhas(),
		"com contexto cheio o cartão chega ao teto de %d linhas, contou %d" % [cartao.limite_de_linhas(), linhas.size()])
	_ok(linhas.size() <= cartao.limite_de_linhas(), "o cartão nunca passa do próprio teto")
	_ok(_sem_rotulo_vazio(cartao), "nenhum rótulo visível do cartão sai sem texto")
	_ok(_tem_linha(linhas, "Dono: Roma"), "o cartão escreve o dono do contexto")
	_ok(_tem_linha(linhas, "Unidade: Guerreiro"), "o cartão escreve a unidade do contexto")
	_ok(_tem_linha(linhas, "Melhoria: Fazenda"), "o cartão escreve a melhoria do contexto")
	_ok(_tem_linha(linhas, "Recurso: Trigo (Comida +1)"), "o cartão escreve o recurso do contexto")
	_ok(_tem_linha(linhas, "TERRENO") and _tem_linha(linhas, "RENDIMENTO") and _tem_linha(linhas, "OCUPAÇÃO"),
		"as três seções aparecem quando têm o que mostrar")
	_ok(_tem_linha(linhas, "Passagem: Passável") == g.is_passable(pos_da_terra),
		"a linha de passagem segue o grid, e não o gosto de quem chamou")
	var linha_da_passagem := "Passagem: Passável" if g.is_passable(pos_da_terra) else "Passagem: Intransponível"
	_ok(_tem_linha(linhas, linha_da_passagem), "a passagem escrita é a do grid: %s" % linha_da_passagem)
	_ok(_sem_texto_cortado(cartao), "todo rótulo visível tem clip_text ligado")
	_ok(_sem_reticencia(cartao), "todo rótulo visível usa OVERRUN_TRIM_ELLIPSIS")
	_ok(_sem_fonte_pequena(cartao), "nenhum rótulo visível desce abaixo de %d px" % T.TEXTO_1)
	_ok(_sem_mouse_no_cartao(cartao), "nenhum Control do cartão pega o mouse do mapa")
	_ok(_secoes_cabem_no_teto(), "nenhuma seção pede mais de %d itens" % INFO.MAXIMO_POR_LISTA)

	cartao.esconder()
	_ok(not cartao.aberto(), "esconder fecha o cartão")
	_ok(cartao.linhas().is_empty(), "cartão escondido não desenha linha")

	cartao.mostrar(agua)
	_ok(cartao.aberto(), "mostrar de novo reabre o cartão")
	var linhas_da_agua: Array = cartao.linhas()
	_ok(not linhas_da_agua.is_empty() and String(linhas_da_agua[0]) != String(linhas[0]),
		"o título muda quando a casa muda")
	_ok(_tem_linha(linhas_da_agua, "Margem: Água"), "a casa de água se diz água")

	var antes: Array = cartao.linhas()
	cartao.mostrar(agua)
	_ok(cartao.linhas() == antes, "repetir a mesma casa não reescreve o cartão")

	var tela := root.get_visible_rect().size
	cartao.posicionar_em(Vector2(-500.0, -500.0))
	var canto: Rect2 = cartao.retangulo_do_cartao()
	_ok(canto.position.x >= 0.0 and canto.position.y >= 0.0,
		"o cartão não vaza pela borda de cima e da esquerda: %s" % canto)
	cartao.posicionar_em(tela * 2.0)
	var fundo: Rect2 = cartao.retangulo_do_cartao()
	_ok(fundo.end.x <= tela.x and fundo.end.y <= tela.y,
		"o cartão não vaza pela borda de baixo e da direita: %s" % fundo)
	_ok(fundo.size.x > 0.0 and fundo.size.y > 0.0, "o cartão tem largura e altura: %s" % fundo)

	cartao.free()


func _casa_de(g, agua: bool) -> Dictionary:
	for p in g.tiles:
		var tile: Dictionary = g.tiles[p]
		if bool(tile.get("water", false)) == agua:
			return tile
	return {}


func _tem_linha(linhas: Array, texto: String) -> bool:
	for bruto in linhas:
		if String(bruto) == texto:
			return true
	return false


func _sem_rotulo_vazio(cartao) -> bool:
	for bruto in cartao.rotulos_do_cartao():
		var rotulo: Label = bruto
		if rotulo.visible and String(rotulo.text).strip_edges().is_empty():
			return false
	return true


func _sem_fonte_do_projeto(cartao) -> bool:
	for bruto in cartao.rotulos_do_cartao():
		var rotulo: Label = bruto
		if not rotulo.has_theme_font_override("font"):
			return false
	return true


func _sem_texto_cortado(cartao) -> bool:
	for bruto in cartao.rotulos_na_tela():
		var rotulo: Label = bruto
		if not rotulo.clip_text:
			return false
	return true


func _sem_reticencia(cartao) -> bool:
	for bruto in cartao.rotulos_na_tela():
		var rotulo: Label = bruto
		if rotulo.text_overrun_behavior != TextServer.OVERRUN_TRIM_ELLIPSIS:
			return false
	return true


func _sem_fonte_pequena(cartao) -> bool:
	for bruto in cartao.rotulos_na_tela():
		var rotulo: Label = bruto
		if rotulo.get_theme_font_size("font_size") < T.TEXTO_1:
			return false
	return true


func _sem_mouse_no_cartao(cartao) -> bool:
	for bruto in cartao.controles():
		var ctl: Control = bruto
		if ctl.mouse_filter != Control.MOUSE_FILTER_IGNORE:
			return false
	return true


func _secoes_cabem_no_teto() -> bool:
	for secao in INSPECAO.SECOES:
		var chaves: Array = secao["chaves"]
		if chaves.size() > INFO.MAXIMO_POR_LISTA:
			return false
	return true


# --------------------------------------------------------------- contraste

func _conferir_contraste() -> void:
	var pares := [
		["texto do cartão", T.TEXTO],
		["cabeçalho de seção", T.FRACO],
		["classe da casa", T.AMBAR],
	]
	for par in pares:
		var cor: Color = par[1]
		var razao := _contraste(cor, T.CARTAO)
		_ok(razao >= CONTRASTE_MINIMO,
			"%s: %.2f:1 sobre o cartão, mínimo %.1f:1" % [String(par[0]), razao, CONTRASTE_MINIMO])


func _luminancia(c: Color) -> float:
	var canais := [c.r, c.g, c.b]
	var linear := []
	for bruto in canais:
		var x := float(bruto)
		linear.append(x / 12.92 if x <= 0.03928 else pow((x + 0.055) / 1.055, 2.4))
	return 0.2126 * float(linear[0]) + 0.7152 * float(linear[1]) + 0.0722 * float(linear[2])


func _contraste(a: Color, b: Color) -> float:
	var la := _luminancia(a)
	var lb := _luminancia(b)
	var claro := maxf(la, lb)
	var escuro := minf(la, lb)
	return (claro + 0.05) / (escuro + 0.05)
