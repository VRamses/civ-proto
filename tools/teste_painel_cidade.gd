extends SceneTree
# Prova de que a lista de produção do painel da cidade agrupa por tipo: unidades primeiro,
# edifícios depois, cada bloco com seu cabeçalho, nenhuma linha de um bloco no meio do outro,
# e a ordem de dentro do bloco igual à que a simulação mandou. Também prova que o painel não
# mexe na lista que recebeu, porque quem lê a mesma lista é a IA.
# Roda sem tela: Godot --headless --path . --script tools/teste_painel_cidade.gd --quit

const HUD := preload("res://scripts/hud.gd")
const TEMA := preload("res://scripts/ui/tema.gd")
const T := preload("res://scripts/ui/tokens.gd")

var provas := 0
var falhas := 0
var hud: CanvasLayer


func _initialize() -> void:
	# O HUD só monta de verdade dentro da árvore e depois do primeiro quadro.
	_rodar.call_deferred()


func _rodar() -> void:
	await process_frame
	hud = HUD.new()
	get_root().add_child(hud)
	hud.montar()
	_conferir_dois_blocos()
	_conferir_bloco_unico()
	_conferir_tudo_bloqueado()
	_conferir_lista_intacta()
	_conferir_cabecalho_nao_clicavel()
	_conferir_cabecalho_como_titulo()
	print("provas: %d | falhas: %d" % [provas, falhas])
	if falhas == 0:
		print("PAINEL DA CIDADE OK")
		quit(0)
	else:
		print("PAINEL DA CIDADE FALHOU")
		quit(1)


func _ok(condicao: bool, texto: String) -> bool:
	provas += 1
	if condicao:
		return true
	falhas += 1
	print("FALHOU: " + texto)
	return false


# ------------------------------------------------------------------ ajudantes

func _detalhe(opcoes: Array, fila: String = "") -> Dictionary:
	return {
		"id": 1, "nome": "Roma", "pop": 1, "felicidade": 2,
		"faixa_felicidade": "neutra", "multiplicador_producao": 1.0,
		"producao": 1, "progresso": 0, "fila": fila,
		"dono": 0, "opcoes": opcoes,
	}


func _opcao(id: String, tipo: String, custo: int, motivo: String = "") -> Dictionary:
	return {"id": id, "nome": id.capitalize(), "tipo": tipo, "custo": custo, "bloqueio": motivo}


## Percorre a lista desenhada e devolve, na ordem da tela, o que cada filho é:
## {"tipo": "grupo", "texto": "UNIDADES"} ou {"tipo": "linha", "id": "batedor"}.
func _na_tela() -> Array:
	var saida := []
	for filho in hud._lista_cidade.get_children():
		var cabecalho := _texto_do_grupo(filho)
		if cabecalho != "":
			saida.append({"tipo": "grupo", "texto": cabecalho})
		elif filho is Button and filho.has_meta("item_id"):
			saida.append({"tipo": "linha", "id": String(filho.get_meta("item_id"))})
		else:
			saida.append({"tipo": "nota"})
	return saida


func _texto_do_grupo(no: Node) -> String:
	# O cabeçalho é a caixa com margem que tem dentro um rótulo marcado como "grupo".
	for neto in no.find_children("*", "Label", true, false):
		if String(neto.get_meta("papel", "")) == "grupo":
			return String(neto.text)
	return ""


func _label_do_grupo() -> Label:
	for filho in hud._lista_cidade.get_children():
		for neto in filho.find_children("*", "Label", true, false):
			if String(neto.get_meta("papel", "")) == "grupo":
				return neto as Label
	return null


func _so_linhas(na_tela: Array) -> Array:
	var ids := []
	for item in na_tela:
		if String(item.tipo) == "linha":
			ids.append(String(item.id))
	return ids


func _so_grupos(na_tela: Array) -> Array:
	var textos := []
	for item in na_tela:
		if String(item.tipo) == "grupo":
			textos.append(String(item.texto))
	return textos


func _primeiro_indice(na_tela: Array, id: String) -> int:
	for i in na_tela.size():
		if String(na_tela[i].tipo) == "linha" and String(na_tela[i].id) == id:
			return i
	return -1


# ------------------------------------------------------------------ provas

func _conferir_dois_blocos() -> void:
	# Lista na ordem crua da simulação: por custo, com unidade e edifício intercalados.
	var opcoes := [
		_opcao("batedor", "unidade", 15),
		_opcao("guerreiro", "unidade", 15),
		_opcao("monumento", "edificio", 20),
		_opcao("fundibulario", "unidade", 25),
		_opcao("trabalhador", "unidade", 25),
		_opcao("granja", "edificio", 30),
		_opcao("arqueiro", "unidade", 40),
		_opcao("celeiro", "edificio", 40),
	]
	hud.mostrar_cidade(_detalhe(opcoes))
	var na_tela := _na_tela()
	_ok(_so_grupos(na_tela) == ["UNIDADES", "EDIFÍCIOS"],
		"os dois cabeçalhos aparecem nesta ordem: %s" % [str(_so_grupos(na_tela))])

	var linhas := _so_linhas(na_tela)
	_ok(linhas.size() == opcoes.size(),
		"toda opção visível vira linha, e são %d: %s" % [opcoes.size(), str(linhas)])
	# Todos os edifícios ficam depois da última unidade, sem exceção.
	var ultima_unidade := -1
	var primeiro_edificio := 1 << 20
	for i in na_tela.size():
		if String(na_tela[i].tipo) != "linha":
			continue
		var id := String(na_tela[i].id)
		var eh_unidade := id in ["batedor", "guerreiro", "fundibulario", "trabalhador", "arqueiro"]
		if eh_unidade:
			ultima_unidade = maxi(ultima_unidade, i)
		else:
			primeiro_edificio = mini(primeiro_edificio, i)
	_ok(ultima_unidade < primeiro_edificio,
		"nenhum edifício antes da última unidade, última unidade em %d e primeiro edifício em %d"
			% [ultima_unidade, primeiro_edificio])

	# O cabeçalho de edifícios fica entre os dois blocos, não no fim nem no começo.
	var indice_cabecalho := -1
	for i in na_tela.size():
		if String(na_tela[i].tipo) == "grupo" and String(na_tela[i].texto) == "EDIFÍCIOS":
			indice_cabecalho = i
	_ok(indice_cabecalho > ultima_unidade and indice_cabecalho < primeiro_edificio,
		"o cabeçalho de edifícios fica entre os blocos, veio em %d" % indice_cabecalho)

	# Dentro de cada bloco a ordem continua sendo a da simulação: custo crescente.
	var unidades := linhas.slice(0, 5)
	_ok(unidades == ["batedor", "guerreiro", "fundibulario", "trabalhador", "arqueiro"],
		"a ordem das unidades é a que veio: %s" % [str(unidades)])
	var edificios := linhas.slice(5)
	_ok(edificios == ["monumento", "granja", "celeiro"],
		"a ordem dos edifícios é a que veio: %s" % [str(edificios)])


func _conferir_bloco_unico() -> void:
	# Cidade que só tem unidade para oferecer não ganha cabeçalho de bloco vazio.
	hud.mostrar_cidade(_detalhe([
		_opcao("batedor", "unidade", 15),
		_opcao("guerreiro", "unidade", 15),
	]))
	_ok(_so_grupos(_na_tela()) == ["UNIDADES"],
		"só com unidades, só o cabeçalho de unidades: %s" % [str(_so_grupos(_na_tela()))])

	# E o contrário também: só edifício, só o cabeçalho de edifícios.
	hud.mostrar_cidade(_detalhe([
		_opcao("monumento", "edificio", 20),
		_opcao("granja", "edificio", 30),
	]))
	_ok(_so_grupos(_na_tela()) == ["EDIFÍCIOS"],
		"só com edifícios, só o cabeçalho de edifícios: %s" % [str(_so_grupos(_na_tela()))])


func _conferir_tudo_bloqueado() -> void:
	# Bloqueado não vira linha nem cabeçalho: a lista diz que não há nada e resume o motivo.
	hud.mostrar_cidade(_detalhe([
		_opcao("batedor", "unidade", 15, "exige a tecnologia Bronze"),
		_opcao("monumento", "edificio", 20, "exige a tecnologia Alvenaria"),
	]))
	var na_tela := _na_tela()
	_ok(_so_linhas(na_tela).is_empty(), "nenhuma linha clicável quando tudo está bloqueado")
	_ok(_so_grupos(na_tela).is_empty(), "nenhum cabeçalho de bloco vazio")
	var notas := 0
	for item in na_tela:
		if String(item.tipo) == "nota":
			notas += 1
	_ok(notas == 2, "sobram as duas notas do fim da lista, e não %d" % notas)

	# Um bloco visível com o outro todo bloqueado: o cabeçalho do bloqueado não aparece.
	hud.mostrar_cidade(_detalhe([
		_opcao("batedor", "unidade", 15),
		_opcao("monumento", "edificio", 20, "exige a tecnologia Alvenaria"),
	]))
	_ok(_so_grupos(_na_tela()) == ["UNIDADES"],
		"bloco sem opção visível não ganha cabeçalho: %s" % [str(_so_grupos(_na_tela()))])


func _conferir_lista_intacta() -> void:
	# A IA lê a mesma lista da simulação: se o painel ordenasse no lugar, a ordem da IA
	# mudaria por causa de um desenho de tela.
	var opcoes := [
		_opcao("batedor", "unidade", 15),
		_opcao("monumento", "edificio", 20),
		_opcao("guerreiro", "unidade", 15),
	]
	var antes := opcoes.duplicate(true)
	hud.mostrar_cidade(_detalhe(opcoes))
	_ok(opcoes == antes, "o painel não reordena nem mexe na lista que recebeu")
	_ok(String(antes[1].id) == "monumento" and String(antes[2].id) == "guerreiro",
		"a lista do chamador continua na ordem de custo, com edifício no meio")


func _conferir_cabecalho_nao_clicavel() -> void:
	hud.mostrar_cidade(_detalhe([
		_opcao("batedor", "unidade", 15),
		_opcao("monumento", "edificio", 20),
	]))
	var cabecalhos := 0
	var clicaveis := 0
	for filho in hud._lista_cidade.get_children():
		if _texto_do_grupo(filho) == "":
			continue
		cabecalhos += 1
		if filho is Button:
			clicaveis += 1
		if filho.mouse_filter != Control.MOUSE_FILTER_IGNORE:
			clicaveis += 1
	_ok(cabecalhos == 2, "os dois cabeçalhos estão na lista, e não %d" % cabecalhos)
	_ok(clicaveis == 0, "cabeçalho não é botão nem rouba o clique da linha")


func _conferir_cabecalho_como_titulo() -> void:
	# O dono leu "UNIDADES" e "EDIFÍCIOS" como legenda do item seguinte: eram 11 px em tinta
	# fraca, menores e mais claros que a legenda do topo e que o nome de cada item. Agora o
	# cabeçalho é H1: 13 px, tinta cheia, peso 600 e 1 px de espaço entre letras. O que a
	# prova mede é isso, e não "parece melhor".
	hud.mostrar_cidade(_detalhe([
		_opcao("batedor", "unidade", 15),
		_opcao("monumento", "edificio", 20),
	]))
	# A prova não aplica o tema por fora: mostrar_cidade() já o aplica depois de desenhar a
	# lista (hud.gd:2184), porque os rótulos nascem a cada abertura. Se a fonte do H1 não
	# estivesse valendo pelo caminho do jogo, esta prova falharia.
	var cabecalho := _label_do_grupo()
	if not _ok(cabecalho != null, "a lista tem rótulo de cabeçalho"):
		return
	var tamanho := cabecalho.get_theme_font_size("font_size")
	_ok(tamanho == 13, "o cabeçalho é 13 px, veio %d" % tamanho)
	var tinta: Color = cabecalho.get_theme_color("font_color")
	_ok(tinta == T.TEXTO, "o cabeçalho usa a tinta cheia TEXTO, veio %s" % str(tinta))
	_ok(tinta != T.FRACO, "o cabeçalho não está mais na tinta fraca")
	var fonte := cabecalho.get_theme_font("font")
	var variacao := fonte as FontVariation
	if not _ok(variacao != null, "a fonte do cabeçalho é uma variação, veio %s" % str(fonte)):
		return
	_ok(variacao.spacing_glyph == 1, "1 px de espaço entre letras, veio %d" % variacao.spacing_glyph)
	var base := variacao.base_font as FontVariation
	var peso := 0
	if base != null:
		peso = int((base.variation_opentype as Dictionary).get("wght", 0))
	_ok(peso == TEMA.PESO_FORTE, "o cabeçalho pesa 600, veio %d" % peso)

	# O respiro mudou junto: 14 px de margem lateral alinha o H1 com o texto do painel, e
	# 3 px embaixo separam o título do primeiro item.
	var caixa: MarginContainer = hud._lista_cidade.get_child(0) as MarginContainer
	if not _ok(caixa != null, "o primeiro filho da lista é a caixa do cabeçalho"):
		return
	_ok(caixa.get_theme_constant("margin_left") == 14,
		"margem esquerda de 14 px, veio %d" % caixa.get_theme_constant("margin_left"))
	_ok(caixa.get_theme_constant("margin_bottom") == 3,
		"margem de baixo de 3 px, veio %d" % caixa.get_theme_constant("margin_bottom"))

	# Números de contraste sobre o papel da lista: era isso que fazia o bloco sumir.
	var contraste_do_h1 := _contraste(tinta, T.CARTAO)
	var contraste_da_legenda_antiga := _contraste(T.FRACO, T.CARTAO)
	_ok(contraste_do_h1 > contraste_da_legenda_antiga,
		"o H1 mede mais contraste que a tinta fraca: %.2f contra %.2f"
			% [contraste_do_h1, contraste_da_legenda_antiga])

	# A legenda do topo continua sendo legenda: nomeia o painel, não um assunto, e por isso
	# fica em SECUNDARIO. Ela só não pode continuar em FRACO, senão é o texto mais apagado
	# de um painel que agora tem título no meio.
	var legenda := _label_com_texto("PRODUÇÃO DISPONÍVEL")
	if _ok(legenda != null, "a legenda do topo da lista existe"):
		_ok(legenda.get_theme_color("font_color") == T.TEXTO_SECUNDARIO,
			"a legenda do topo saiu do FRACO para SECUNDARIO")


func _label_com_texto(texto: String) -> Label:
	for no in hud._painel_cidade.find_children("*", "Label", true, false):
		var l := no as Label
		if l != null and l.text == texto:
			return l
	return null


func _luminancia(c: Color) -> float:
	return 0.2126 * pow(c.r, 2.2) + 0.7152 * pow(c.g, 2.2) + 0.0722 * pow(c.b, 2.2)


func _contraste(a: Color, b: Color) -> float:
	# Razão de contraste da WCAG, a mesma conta que a suíte de acessibilidade usa.
	var la := _luminancia(a)
	var lb := _luminancia(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)
