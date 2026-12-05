extends SceneTree
# Prova de que a lista de produção do painel da cidade agrupa por tipo: unidades primeiro,
# edifícios depois, cada bloco com seu cabeçalho, nenhuma linha de um bloco no meio do outro,
# e a ordem de dentro do bloco igual à que a simulação mandou. Também prova que o painel não
# mexe na lista que recebeu, porque quem lê a mesma lista é a IA.
# Roda sem tela: Godot --headless --path . --script tools/teste_painel_cidade.gd --quit

const HUD := preload("res://scripts/hud.gd")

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
