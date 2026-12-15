extends SceneTree
# Prova de que a lista de produção do painel da cidade agrupa por tipo: unidades primeiro,
# edifícios depois, maravilhas por último, cada bloco com seu cabeçalho, nenhuma linha de um
# bloco no meio do outro, e a ordem de dentro do bloco igual à que a simulação mandou. Também
# prova que o painel não mexe na lista que recebeu, porque quem lê a mesma lista é a IA.
# O cabeçalho de cada bloco é o controle que esconde e mostra as linhas do bloco: ele é botão,
# tem alvo de 32 px, guarda a contagem do que está escondido e sobrevive à remontagem do painel,
# que acontece a cada ordem de produção.
# A maravilha é o único bloco cuja linha carrega dois números a mais, o que a obra rende e o
# Legado que ela vale: a prova confere os dois na linha e confere a quinta parcela da conta da
# felicidade na dica da linha de informação, que só aparece quando existe maravilha erguida.
# O edifício comum ganhou a linha do que rende e a descrição na dica; a cidade ganhou a seção
# das casas trabalhadas, com a regra escrita, uma linha por casa e o total da simulação.
# Roda sem tela: Godot --headless --path . --script tools/teste_painel_cidade.gd --quit

const HUD := preload("res://scripts/hud.gd")
const TEMA := preload("res://scripts/ui/tema.gd")
const T := preload("res://scripts/ui/tokens.gd")

# Total esperado de provas: o N é um contrato, não um acidente da máquina.
# Uma prova que aborta antes de contar (SCRIPT ERROR na avaliação do argumento
# do _ok, por exemplo) não soma em provas nem em falhas, então só o total
# entrega o aborto.
const TOTAL_ESPERADO := 158

var provas := 0
var falhas := 0
var hud: CanvasLayer


## Jogo de mentira para o painel ler catálogo, cidades e mapa sem subir a simulação. Só os
## métodos que o painel chama existem: cidade_por_id e _extras_das_casas.
class JogoFalso:
	var mapa = null
	var catalogo_edificios := {}
	var cidades := {}
	var extras := {}

	func cidade_por_id(id: int) -> Dictionary:
		var bruto = cidades.get(id, {})
		if bruto is Dictionary:
			return bruto
		return {}

	func _extras_das_casas() -> Dictionary:
		return extras


## Mapa de mentira: só as casas listadas existem e todas são planície (2 comida, 1 produção).
## Assim a ordem da seção é a ordem do raio, sem sorteio nem terreno especial.
class MapaFalso:
	var casas := []

	func existe(casa: Vector2i) -> bool:
		return casas.has(casa)

	func tipo(_casa: Vector2i) -> String:
		return "planície"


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
	_conferir_cabecalho_clicavel()
	_conferir_recolher_bloco()
	_conferir_cabecalho_como_titulo()
	_conferir_lombada_e_sombra()
	_conferir_cancelar_em_dois_cliques()
	_conferir_bloco_de_maravilhas()
	_conferir_felicidade_e_obra_erguida()
	_conferir_renda_e_descricao()
	_conferir_casas_trabalhadas()
	await _conferir_rolagem_e_foco()
	if provas != TOTAL_ESPERADO:
		print("FALHOU: PAINEL DA CIDADE: contou %d provas, esperava %d" % [provas, TOTAL_ESPERADO])
		falhas += 1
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


## Cidade com item em produção e acumulado próprio: é o estado em que o Cancelar aparece, e
## o acumulado é o número que o botão armado tem de escrever.
func _detalhe_com_fila(custo: int, progresso: int) -> Dictionary:
	var d := _detalhe([_opcao("monumento", "edificio", custo)])
	d["fila"] = {"id": "monumento", "nome": "Monumento"}
	d["custo"] = custo
	d["progresso"] = progresso
	d["producao"] = 4
	return d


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


func _conferir_cabecalho_clicavel() -> void:
	# O cabeçalho deixou de ser legenda e virou o controle que abre e fecha o bloco. Ele é
	# botão, entra na ordem de foco do teclado, tem 32 px de altura (o alvo mínimo que a
	# acessibilidade do projeto exige) e continua não sendo item da lista: nada de meta de
	# item, nada de entrar na conta das opções.
	hud._blocos_fechados[0] = false
	hud._blocos_fechados[1] = false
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
		if not (filho is Button):
			continue
		var botao := filho as Button
		clicaveis += 1
		_ok(botao.has_meta("bloco"), "o cabeçalho carrega o bloco que ele abre")
		_ok(botao.focus_mode == Control.FOCUS_ALL, "o cabeçalho é alcançável pelo teclado")
		_ok(botao.custom_minimum_size.y >= 32.0,
			"o alvo do cabeçalho tem %.0f px de altura, o mínimo é 32"
				% botao.custom_minimum_size.y)
		_ok(botao.mouse_default_cursor_shape == Control.CURSOR_POINTING_HAND,
			"o cursor vira mão sobre o cabeçalho")
		_ok(not botao.has_meta("item_id"), "o cabeçalho não finge ser item da produção")
	_ok(cabecalhos == 2, "os dois cabeçalhos estão na lista, e não %d" % cabecalhos)
	_ok(clicaveis == 2, "os dois cabeçalhos são clicáveis, e não %d" % clicaveis)


func _conferir_recolher_bloco() -> void:
	# O dono pediu para esconder e mostrar a lista clicando no título do bloco. O que a prova
	# mede é o que o clique faz: as linhas do bloco saem, o cabeçalho fica com a contagem do
	# que está escondido, o outro bloco não é tocado, e o segundo clique devolve as linhas na
	# mesma ordem. O estado também tem de sobreviver à remontagem do painel, porque cada ordem
	# de produção refaz a lista inteira.
	var opcoes := [
		_opcao("batedor", "unidade", 15),
		_opcao("guerreiro", "unidade", 15),
		_opcao("arqueiro", "unidade", 40),
		_opcao("monumento", "edificio", 20),
		_opcao("granja", "edificio", 30),
	]
	var todas := ["batedor", "guerreiro", "arqueiro", "monumento", "granja"]
	hud._blocos_fechados[0] = false
	hud._blocos_fechados[1] = false
	hud.mostrar_cidade(_detalhe(opcoes))
	_ok(_so_linhas(_na_tela()) == todas,
		"a lista começa aberta: %s" % [str(_so_linhas(_na_tela()))])

	var cabecalho := _cabecalho_da_lista(0)
	if not _ok(cabecalho != null, "o cabeçalho de UNIDADES está na lista"):
		return
	_ok(_contagem_do_cabecalho(cabecalho) == "3",
		"o cabeçalho aberto mostra quantas unidades existem, veio %s"
			% _contagem_do_cabecalho(cabecalho))
	cabecalho.emit_signal("pressed")

	_ok(_so_grupos(_na_tela()) == ["UNIDADES", "EDIFÍCIOS"],
		"com UNIDADES fechado os dois cabeçalhos continuam: %s"
			% [str(_so_grupos(_na_tela()))])
	_ok(_so_linhas(_na_tela()) == ["monumento", "granja"],
		"fechar UNIDADES esconde só as unidades: %s" % [str(_so_linhas(_na_tela()))])
	var fechado := _cabecalho_da_lista(0)
	if _ok(fechado != null, "o cabeçalho de UNIDADES sobrevive ao próprio clique"):
		_ok(_contagem_do_cabecalho(fechado) == "3",
			"fechado, o cabeçalho ainda diz que 3 itens estão escondidos, veio %s"
				% _contagem_do_cabecalho(fechado))

	# Abrir de novo devolve as linhas na mesma ordem, e não noutra ordem qualquer.
	fechado.emit_signal("pressed")
	_ok(_so_linhas(_na_tela()) == todas,
		"o segundo clique traz as unidades de volta na mesma ordem: %s"
			% [str(_so_linhas(_na_tela()))])

	# O estado mora no HUD e não nos nós, então a ordem de produção não reabre o bloco que o
	# jogador fechou: o painel refaz a lista a cada clique de Produzir.
	var edificios := _cabecalho_da_lista(1)
	if _ok(edificios != null, "o cabeçalho de EDIFÍCIOS está na lista"):
		edificios.emit_signal("pressed")
	_ok(_so_linhas(_na_tela()) == ["batedor", "guerreiro", "arqueiro"],
		"fechar EDIFÍCIOS esconde só os edifícios: %s" % [str(_so_linhas(_na_tela()))])
	hud.mostrar_cidade(_detalhe(opcoes, "batedor"))
	_ok(_so_linhas(_na_tela()) == ["batedor", "guerreiro", "arqueiro"],
		"a remontagem do painel não reabre o bloco fechado: %s"
			% [str(_so_linhas(_na_tela()))])

	# Os dois blocos fechados: sobram os dois cabeçalhos e nenhuma nota de "nada disponível",
	# que seria mentira, porque há cinco itens ali, escondidos pelo jogador.
	hud._blocos_fechados[0] = true
	hud._blocos_fechados[1] = true
	hud.mostrar_cidade(_detalhe(opcoes))
	var na_tela := _na_tela()
	_ok(na_tela.size() == 2,
		"com os dois blocos fechados sobram os dois cabeçalhos, e não %d itens" % na_tela.size())
	_ok(_so_grupos(na_tela) == ["UNIDADES", "EDIFÍCIOS"],
		"e os dois continuam na tela para poder abrir: %s" % [str(_so_grupos(na_tela))])

	# Teclado: o cabeçalho é alcançável, aceita o foco e o Enter o aciona como qualquer botão.
	# A tecla entra pelo viewport, que é o caminho de verdade do jogo, e não por um sinal
	# emitido à mão: o que se prova aqui é a ligação tecla -> botão, não o toggle.
	hud._blocos_fechados[0] = false
	hud._blocos_fechados[1] = false
	hud.mostrar_cidade(_detalhe(opcoes))
	var alvo := _cabecalho_da_lista(0)
	if not _ok(alvo != null, "cabeçalho para a prova de teclado"):
		return
	alvo.grab_focus()
	_ok(alvo.has_focus(), "o cabeçalho aceita o foco do teclado")
	var aperta := InputEventKey.new()
	aperta.keycode = KEY_ENTER
	aperta.physical_keycode = KEY_ENTER
	aperta.pressed = true
	get_root().push_input(aperta)
	var solta := InputEventKey.new()
	solta.keycode = KEY_ENTER
	solta.physical_keycode = KEY_ENTER
	solta.pressed = false
	get_root().push_input(solta)
	_ok(_so_linhas(_na_tela()) == ["monumento", "granja"],
		"o Enter no cabeçalho esconde as unidades: %s" % [str(_so_linhas(_na_tela()))])
	_ok(get_root().gui_get_focus_owner() == _cabecalho_da_lista(0),
		"depois do Enter o foco fica no mesmo cabeçalho, agora com a lista refeita")
	hud._blocos_fechados[0] = false
	hud._blocos_fechados[1] = false


func _conferir_cabecalho_como_titulo() -> void:
	# O dono leu "UNIDADES" e "EDIFÍCIOS" como legenda do item seguinte: eram 11 px em tinta
	# fraca, menores e mais claros que a legenda do topo e que o nome de cada item. Agora o
	# cabeçalho é H1 numa medida da própria escala (TEXTO_CORPO, 17 px), tinta cheia, peso
	# 600 e 1 px de espaço entre letras. O que a prova mede é isso, e não "parece melhor".
	hud.mostrar_cidade(_detalhe([
		_opcao("batedor", "unidade", 15),
		_opcao("monumento", "edificio", 20),
	]))
	# A prova não aplica o tema por fora: mostrar_cidade() já o aplica depois de desenhar a
	# lista (hud.mostrar_cidade), porque os rótulos nascem a cada abertura. Se a fonte do H1 não
	# estivesse valendo pelo caminho do jogo, esta prova falharia.
	var cabecalho := _label_do_grupo()
	if not _ok(cabecalho != null, "a lista tem rótulo de cabeçalho"):
		return
	var tamanho := cabecalho.get_theme_font_size("font_size")
	_ok(tamanho == T.TEXTO_CORPO,
		"o cabeçalho usa a medida TEXTO_CORPO da escala (%d px), veio %d" % [T.TEXTO_CORPO, tamanho])
	# O título vence o nome do item por tamanho, e não só por peso: em 13 px o cabeçalho era
	# 9 px de tinta contra 11 px do nome logo abaixo, e o bloco voltava a ser legenda.
	var nome_do_item := _label_do_item("batedor")
	if _ok(nome_do_item != null, "o nome do primeiro item está na lista"):
		var tamanho_do_item := nome_do_item.get_theme_font_size("font_size")
		_ok(tamanho > tamanho_do_item,
			"o cabeçalho é maior que o nome do item: %d contra %d" % [tamanho, tamanho_do_item])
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

	# O primeiro filho da lista é o botão do cabeçalho; a caixa com margem é o filho dele, e é
	# ela que dá o recuo do título dentro da faixa clicável. As margens de cima e de baixo caíram
	# para 7 e 2 px, que é o que paga o cabeçalho maior sem tirar um item da lista.
	var botao_do_topo := hud._lista_cidade.get_child(0) as Button
	if not _ok(botao_do_topo != null, "o primeiro filho da lista é o botão do cabeçalho"):
		return
	var caixas := botao_do_topo.find_children("*", "MarginContainer", true, false)
	var caixa: MarginContainer = caixas[0] as MarginContainer if not caixas.is_empty() else null
	if not _ok(caixa != null, "o botão do cabeçalho tem a caixa com margem dentro"):
		return
	_ok(caixa.get_theme_constant("margin_left") == 14,
		"margem esquerda de 14 px, veio %d" % caixa.get_theme_constant("margin_left"))
	_ok(caixa.get_theme_constant("margin_top") == 7,
		"margem de cima de 7 px, veio %d" % caixa.get_theme_constant("margin_top"))
	_ok(caixa.get_theme_constant("margin_bottom") == 2,
		"margem de baixo de 2 px, veio %d" % caixa.get_theme_constant("margin_bottom"))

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


# A lombada é o gesto que diz de que família o cartão é, e a sombra dura é o que faz o papel
# pousar sobre o mapa. As duas são invisíveis para quem lê o código e foi assim que o cartão do
# tutorial ficou anos sem sombra ao lado de três cartões com sombra: ninguém olhava. Esta prova
# olha a árvore inteira do HUD, e não uma tela, então qualquer superfície nova entra na conta.
func _conferir_lombada_e_sombra() -> void:
	var paineis: Array = []
	_juntar_paineis(hud, paineis)
	var familias := {}
	var com_lombada := 0
	for painel in paineis:
		var faixa := _lombada_de(painel)
		if faixa == null:
			continue
		com_lombada += 1
		familias[_cor_do_fundo(faixa).to_html()] = true
		# Cartão de família é papel solto sobre o mapa: ou tem sombra dura, ou flutua.
		_conferir_sombra_dura(painel, "o cartão com lombada %s" % _cor_do_fundo(faixa).to_html())
	_ok(com_lombada == 3, "existem três cartões com lombada na tela, vieram %d" % com_lombada)
	_ok(familias.has(T.AMBAR.to_html()), "a pesquisa tem lombada âmbar")
	_ok(familias.has(T.VERDE.to_html()), "a unidade tem lombada verde")
	# A prévia de combate deixou de ser um quarto cartão com lombada vermelha: ela agora mora
	# dentro do cartão da unidade, numa faixa sem lombada própria. O HUD tem três cartões de
	# família (pesquisa, unidade e promoções) e duas famílias de cor.
	_ok(not familias.has(T.VERMELHO.to_html()),
		"a prévia de combate não é um quarto cartão: não existe lombada vermelha solta na tela")
	_ok(familias.size() == 2,
		"não existe terceira família de lombada, vieram %d cores" % familias.size())

	# As duas superfícies que não são família: sem lombada, e com a mesma sombra das outras.
	for par in [[hud._painel_prog, "o cartão do tutorial e da vitória"],
			[hud._painel_cidade, "o painel da cidade"]]:
		var painel = par[0]
		var quem: String = par[1]
		if not _ok(painel is Panel, "%s existe" % quem):
			continue
		_ok(_lombada_de(painel) == null, "%s não tem lombada" % quem)
		_conferir_sombra_dura(painel, quem)


func _juntar_paineis(no: Node, achados: Array) -> void:
	for filho in no.get_children():
		if filho is Panel:
			achados.append(filho)
		_juntar_paineis(filho, achados)


## A lombada de um cartão é o filho de 3 px de largura que encosta na borda esquerda. Cartão sem
## lombada devolve null; é a diferença que a prova usa para contar famílias.
func _lombada_de(cartao: Node) -> Panel:
	for filho in cartao.get_children():
		if filho is Panel and is_equal_approx((filho as Panel).size.x, 3.0) \
				and is_equal_approx((filho as Panel).position.x, 1.0):
			return filho as Panel
	return null


func _cor_do_fundo(painel: Panel) -> Color:
	var estilo := painel.get_theme_stylebox("panel")
	if estilo is StyleBoxFlat:
		return (estilo as StyleBoxFlat).bg_color
	return Color(0.0, 0.0, 0.0, 0.0)


## A sombra dura é deslocamento sem desfoque: 1 px de expansão e 3 px para baixo. Sombra difusa
# (size grande) é o que a direção de arte proíbe, então a prova a reprova pelo número.
func _conferir_sombra_dura(painel: Panel, quem: String) -> void:
	var estilo := painel.get_theme_stylebox("panel")
	if not _ok(estilo is StyleBoxFlat, "%s tem estilo próprio" % quem):
		return
	var caixa := estilo as StyleBoxFlat
	_ok(caixa.shadow_size == 1, "%s tem sombra dura de 1 px, veio %d" % [quem, caixa.shadow_size])
	_ok(is_equal_approx(caixa.shadow_offset.y, 3.0),
		"%s projeta a sombra 3 px para baixo, veio %.1f" % [quem, caixa.shadow_offset.y])
	_ok(caixa.shadow_color.a > 0.0, "%s tem sombra visível" % quem)


func _conferir_bloco_de_maravilhas() -> void:
	# Maravilha é assunto próprio: entre vinte edifícios a obra sumia. O painel ganha um terceiro
	# bloco, depois dos edifícios, e a linha da obra passa a escrever os dois números que decidem
	# a compra: o que ela rende e o Legado que vale. O resto da linha continua sendo o de sempre.
	hud._blocos_fechados[0] = false
	hud._blocos_fechados[1] = false
	hud._blocos_fechados[2] = false
	var piramides := _opcao("piramides", "maravilha", 200)
	piramides["legado"] = 10
	piramides["felicidade"] = 0
	var jardins := _opcao("jardins_suspensos", "maravilha", 300)
	jardins["legado"] = 15
	jardins["felicidade"] = 2
	var detalhe := _detalhe([
		_opcao("batedor", "unidade", 15),
		_opcao("monumento", "edificio", 20),
		piramides,
		jardins,
	])
	detalhe["producao"] = 10
	hud.mostrar_cidade(detalhe)

	var na_tela := _na_tela()
	_ok(_so_grupos(na_tela) == ["UNIDADES", "EDIFÍCIOS", "MARAVILHAS"],
		"o bloco de maravilhas vem depois dos edifícios: %s" % [str(_so_grupos(na_tela))])
	var linhas := _so_linhas(na_tela)
	_ok(linhas == ["batedor", "monumento", "piramides", "jardins_suspensos"],
		"a maravilha fica no fim da lista, na ordem que a simulação mandou: %s" % [str(linhas)])

	var linha_da_obra := _linha_da_lista("jardins_suspensos")
	if not _ok(linha_da_obra != null, "a linha da maravilha existe na lista"):
		return
	var conta := _texto_do_papel(linha_da_obra, "detalhe")
	_ok(conta.contains("300 produção") and conta.contains("30 turnos"),
		"a linha da obra mantém o custo e os turnos: %s" % conta)
	var legado := _texto_do_papel(linha_da_obra, "legado")
	_ok(legado == "Legado +15", "e escreve quanto Legado a obra vale: %s" % legado)
	var renda := _texto_do_papel(linha_da_obra, "renda")
	_ok(renda == "Felicidade +2", "e o que ela rende: %s" % renda)
	# Obra que não rende felicidade não escreve "sem rendimento": a linha diz o que sabe, e o
	# que ela sabe é o Legado. Prometer rendimento nenhum seria mentira para a obra de ciência.
	var linha_das_piramides := _linha_da_lista("piramides")
	_ok(linha_das_piramides != null
			and _texto_do_papel(linha_das_piramides, "renda") == ""
			and _texto_do_papel(linha_das_piramides, "legado") == "Legado +10",
		"sem felicidade a linha fica só com o Legado, sem inventar rendimento")

	# Fechar o bloco das maravilhas não mexe nos outros dois, e o cabeçalho continua contando
	# quantas linhas escondeu.
	var cabecalho := _cabecalho_da_lista(2)
	if not _ok(cabecalho != null, "o bloco de maravilhas tem cabeçalho próprio"):
		return
	_ok(_contagem_do_cabecalho(cabecalho) == "2",
		"o cabeçalho conta as duas obras do bloco: %s" % _contagem_do_cabecalho(cabecalho))
	cabecalho.emit_signal("pressed")
	_ok(_so_linhas(_na_tela()) == ["batedor", "monumento"],
		"fechado, o bloco das maravilhas some e os outros ficam: %s"
			% [str(_so_linhas(_na_tela()))])
	_ok(_so_grupos(_na_tela()) == ["UNIDADES", "EDIFÍCIOS", "MARAVILHAS"],
		"e o cabeçalho das maravilhas continua na tela para trazer as linhas de volta")
	hud._blocos_fechados[2] = false


func _conferir_felicidade_e_obra_erguida() -> void:
	# A conta da felicidade na dica da linha de informação ganha a quinta parcela, e só quando ela
	# existe: cidade sem maravilha continua lendo exatamente a frase de quatro parcelas.
	var sem_maravilha := _detalhe([_opcao("batedor", "unidade", 15)])
	sem_maravilha["felicidade_base"] = 2
	sem_maravilha["felicidade_populacao"] = -1
	sem_maravilha["felicidade_edificios"] = 4
	sem_maravilha["felicidade_luxos"] = 1
	hud.mostrar_cidade(sem_maravilha)
	var dica: String = hud._lbl_cid_info.tooltip_text
	_ok(dica == "Felicidade: base 2, população -1, edifícios 4, luxos 1",
		"sem maravilha a conta fica nas quatro parcelas: %s" % dica)
	_ok(not dica.contains("maravilhas"), "e não escreve a quinta parcela zerada")

	# Obra já erguida é fato da cidade, não opção: ela não vira linha de produção, entra na
	# quinta parcela da conta e aparece numa nota discreta com o nome, que é o nome da própria
	# lista de opções (a obra construída continua lá, bloqueada).
	var com_maravilha := _detalhe([
		_opcao("batedor", "unidade", 15),
		_opcao("jardins_suspensos", "maravilha", 300, "já construída nesta cidade"),
	])
	com_maravilha["felicidade_base"] = 2
	com_maravilha["felicidade_populacao"] = -1
	com_maravilha["felicidade_edificios"] = 4
	com_maravilha["felicidade_luxos"] = 1
	com_maravilha["felicidade_maravilhas"] = 3
	com_maravilha["maravilhas"] = [
		{"id": "jardins_suspensos", "dono": 0, "cidade": 1, "turno": 12},
	]
	hud.mostrar_cidade(com_maravilha)
	var conta_com_maravilha: String = hud._lbl_cid_info.tooltip_text
	_ok(conta_com_maravilha
			== "Felicidade: base 2, população -1, edifícios 4, luxos 1, maravilhas 3",
		"com maravilha a dica ganha a quinta parcela no fim: %s" % conta_com_maravilha)
	_ok(_so_grupos(_na_tela()) == ["UNIDADES"],
		"obra já erguida não vira linha nem cabeçalho de produção: %s"
			% [str(_so_grupos(_na_tela()))])
	_ok(_label_com_texto("Erguidas nesta cidade: Jardins Suspensos") != null,
		"e a lista escreve o nome da obra erguida numa linha só")
	_ok(_label_com_texto("1 oculto: 1 já construído") != null,
		"a obra construída fica no resumo dos ocultos, com o motivo")


# Cancelar joga fora o acumulado para sempre, e era um clique só. A prova cobre os dois
# cliques: o primeiro arma e escreve o número perdido sem cancelar nada, o segundo cancela,
# e um painel redesenhado volta ao repouso.
func _conferir_cancelar_em_dois_cliques() -> void:
	var cancelamentos := [0]
	hud.pedido_cancelar.connect(func(_cidade: int) -> void: cancelamentos[0] += 1)
	hud.mostrar_cidade(_detalhe_com_fila(20, 12))

	_ok(hud._btn_cancelar_fila.visible, "com fila o Cancelar aparece")
	_ok(not hud.cancelar_armado(), "o Cancelar nasce desarmado")
	_ok(hud.texto_do_cancelar() == "Cancelar",
		"em repouso o botão diz Cancelar, veio %s" % hud.texto_do_cancelar())
	var largura_em_repouso: float = hud._btn_cancelar_fila.size.x

	hud._pedir_cancelar()
	_ok(cancelamentos[0] == 0,
		"o primeiro clique não cancela nada, cancelamentos: %d" % cancelamentos[0])
	_ok(hud.cancelar_armado(), "o primeiro clique arma o botão")
	_ok(hud.texto_do_cancelar() == "Cancela 12 de 20",
		"armado, o rótulo escreve o acumulado que se perde: %s" % hud.texto_do_cancelar())
	_ok(hud.cor_do_cancelar() == T.VERMELHO,
		"armado, o rótulo vai para o vermelho de perda")
	_ok(hud.texto_da_dica_da_fila() == "Clique de novo para cancelar",
		"a dica do rodapé diz o que falta fazer: %s" % hud.texto_da_dica_da_fila())
	# A dica é o que explica o segundo clique, e ela divide a linha com o título da seção: tem
	# de caber na caixa dela, senão o aviso sai cortado justo quando o botão pede confirmação.
	var dica: Label = hud._lbl_cid_dica_fila
	var fonte_da_dica: Font = dica.get_theme_font("font")
	var tamanho_da_dica: int = dica.get_theme_font_size("font_size")
	var dica_px: float = fonte_da_dica.get_string_size(String(dica.text),
		HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho_da_dica).x
	_ok(dica_px <= dica.size.x,
		"a dica armada mede %.0f px e cabe nos %.0f px da caixa" % [dica_px, dica.size.x])
	# E a caixa dela tem de terminar na margem interna, não em cima da borda do cartão: a
	# frase longa armada já empurrou a caixa 14 px para fora uma vez.
	var fim_da_dica: float = dica.position.x + dica.size.x
	var margem_interna: float = hud.CIDADE_MARGEM + hud.CIDADE_INTERNA
	_ok(is_equal_approx(fim_da_dica, margem_interna),
		"a dica armada termina em %.0f, na margem interna de %.0f" % [fim_da_dica, margem_interna])
	_ok(not hud._btn_renomear.visible,
		"com o cancelamento armado o Renomear sai do rodapé")
	_ok(hud._btn_cancelar_fila.size.x > largura_em_repouso,
		"o botão armado cresce de %.0f para %.0f"
			% [largura_em_repouso, hud._btn_cancelar_fila.size.x])
	# O rótulo armado não pode passar por baixo do Fechar: são 204 px até a coluna dele.
	var fim: float = hud._btn_cancelar_fila.position.x + hud._btn_cancelar_fila.size.x
	_ok(fim < hud._btn_fechar_rodape.position.x,
		"o Cancelar armado termina em %.0f, antes do Fechar em %.0f"
			% [fim, hud._btn_fechar_rodape.position.x])
	# E o texto tem de caber no botão: a largura medida da fonte mais o recuo dos dois lados.
	var fonte: Font = hud._btn_cancelar_fila.get_theme_font("font")
	var tamanho_da_fonte: int = hud._btn_cancelar_fila.get_theme_font_size("font_size")
	var texto_px: float = fonte.get_string_size(String(hud._btn_cancelar_fila.text),
		HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho_da_fonte).x
	_ok(texto_px + 2.0 * T.PADDING_ACAO <= hud._btn_cancelar_fila.size.x,
		"o rótulo armado mede %.0f px e cabe nos %.0f do botão"
			% [texto_px, hud._btn_cancelar_fila.size.x])

	hud._pedir_cancelar()
	_ok(cancelamentos[0] == 1,
		"o segundo clique cancela uma vez, cancelamentos: %d" % cancelamentos[0])
	_ok(not hud.cancelar_armado(), "depois de cancelar o botão volta ao repouso")
	_ok(hud.texto_do_cancelar() == "Cancelar",
		"e volta a dizer Cancelar, veio %s" % hud.texto_do_cancelar())
	_ok(hud._btn_renomear.visible, "o Renomear volta ao rodapé")

	# Sem acumulado não há perda para escrever: o rótulo nomeia a ação em vez de dizer
	# "Cancela 0 de 20", que não informa nada.
	hud.mostrar_cidade(_detalhe_com_fila(20, 0))
	hud._pedir_cancelar()
	_ok(hud.texto_do_cancelar() == "Cancela a fila",
		"com zero acumulado o rótulo armado diz Cancela a fila: %s" % hud.texto_do_cancelar())
	hud._pedir_cancelar()
	_ok(cancelamentos[0] == 2, "o segundo clique cancela mesmo sem acumulado")
	var antes_do_redesenho: int = cancelamentos[0]

	# Confirmar com número velho seria pior do que pedir de novo: redesenhar desarma.
	hud._pedir_cancelar()
	_ok(hud.cancelar_armado(), "armou de novo para a prova seguinte")
	hud.mostrar_cidade(_detalhe_com_fila(20, 16))
	_ok(not hud.cancelar_armado(), "painel redesenhado desarma o cancelamento")
	_ok(hud.texto_do_cancelar() == "Cancelar", "e o rótulo volta ao repouso")
	_ok(cancelamentos[0] == antes_do_redesenho, "nenhum cancelamento extra saiu do redesenho")


func _catalogo_de_teste() -> Dictionary:
	return {
		"monumento": {
			"id": "monumento", "nome": "Monumento",
			"rendimento": {"comida": 0, "producao": 0, "ouro": 0, "ciencia": 0, "cultura": 2},
			"defesa": 0, "manutencao": 0,
			"descricao": "Símbolo cívico que rende 2 de cultura por turno; não dá felicidade nem cobra manutenção.",
		},
		"templo": {
			"id": "templo", "nome": "Templo",
			"rendimento": {"comida": 0, "producao": 0, "ouro": 0, "ciencia": 0, "cultura": 2, "felicidade": 2},
			"defesa": 0, "manutencao": 1,
			"descricao": "Templo que rende 2 de cultura e 2 de felicidade por turno, com 1 de ouro de manutenção.",
		},
		"muralha": {
			"id": "muralha", "nome": "Muralha",
			"rendimento": {"comida": 0, "producao": 0, "ouro": 0, "ciencia": 0, "cultura": 0},
			"defesa": 3, "manutencao": 0,
			"descricao": "Fortificação que soma 3 de defesa à cidade, sem manutenção.",
		},
		"nave": {
			"id": "nave", "nome": "Nave",
			"rendimento": {"comida": 0, "producao": 0, "ouro": 0, "ciencia": 0, "cultura": 0},
			"defesa": 0, "manutencao": 1,
			"descricao": "Obra única da corrida espacial: não rende nada por turno e custa 1 de ouro de manutenção.",
		},
		"teatro": {
			"id": "teatro", "nome": "Teatro",
			"rendimento": {"comida": 0, "producao": 0, "ouro": 0, "ciencia": 0, "cultura": 3, "felicidade": 1},
			"defesa": 0, "manutencao": 1,
			"descricao": "Casa de espetáculos que rende 3 de cultura e 1 de felicidade por turno, com 1 de ouro de manutenção.",
		},
	}


func _conferir_renda_e_descricao() -> void:
	# O edifício comum passa a dizer o que entrega na própria linha e o que é na dica do
	# ponteiro. Antes só a maravilha tinha as duas coisas, e a felicidade era o único efeito
	# que aparecia em algum lugar (e só como número somado).
	var falso := JogoFalso.new()
	falso.catalogo_edificios = _catalogo_de_teste()
	falso.cidades = {1: {"edificios": ["templo", "monumento", "teatro"]}}
	hud._jogo = falso
	var detalhe := _detalhe([
		_opcao("monumento", "edificio", 20),
		_opcao("templo", "edificio", 60),
		_opcao("muralha", "edificio", 40),
		_opcao("nave", "edificio", 500),
	])
	detalhe["felicidade_edificios"] = 3
	hud.mostrar_cidade(detalhe)

	var linha_monumento := _linha_da_lista("monumento")
	var linha_templo := _linha_da_lista("templo")
	var linha_muralha := _linha_da_lista("muralha")
	var linha_nave := _linha_da_lista("nave")
	if not _ok(linha_monumento != null and linha_templo != null
			and linha_muralha != null and linha_nave != null,
			"as quatro linhas de edifício existem na lista"):
		hud._jogo = null
		return
	_ok(_texto_do_papel(linha_monumento, "renda") == "Cultura +2",
		"o monumento escreve o que rende: %s" % _texto_do_papel(linha_monumento, "renda"))
	_ok(_texto_do_papel(linha_templo, "renda") == "Cultura +2 · Felicidade +2",
		"o templo escreve cultura e felicidade: %s" % _texto_do_papel(linha_templo, "renda"))
	_ok(_texto_do_papel(linha_muralha, "renda") == "Defesa +3",
		"a muralha escreve a defesa, que não é rendimento: %s" % _texto_do_papel(linha_muralha, "renda"))
	_ok(_texto_do_papel(linha_nave, "renda") == "Sem rendimento direto",
		"a nave sem rendimento diz isso em vez de ficar sem linha: %s"
			% _texto_do_papel(linha_nave, "renda"))
	_ok(is_equal_approx(linha_templo.custom_minimum_size.y, hud.CIDADE_LINHA + 20.0),
		"a linha com rendimento cresce para caber as três alturas, veio %.0f"
			% linha_templo.custom_minimum_size.y)
	var detalhe_da_nave := _texto_do_papel(linha_nave, "detalhe")
	_ok(detalhe_da_nave.contains("500 produção"),
		"a linha do edifício continua dizendo custo e turnos: %s" % detalhe_da_nave)
	var dica_do_templo := String(linha_templo.tooltip_text)
	var descricao_do_templo := String(_catalogo_de_teste()["templo"]["descricao"])
	_ok(dica_do_templo.ends_with(descricao_do_templo),
		"a dica do templo termina com a descrição do catálogo: %s" % dica_do_templo)
	var dica_do_monumento := String(linha_monumento.tooltip_text)
	var descricao_do_monumento := String(_catalogo_de_teste()["monumento"]["descricao"])
	_ok(dica_do_monumento.ends_with(descricao_do_monumento),
		"a dica do monumento também leva a descrição: %s" % dica_do_monumento)
	var todas_com_renda := true
	for item_id in ["monumento", "templo", "muralha", "nave"]:
		if _texto_do_papel(_linha_da_lista(item_id), "renda") == "":
			todas_com_renda = false
	_ok(todas_com_renda, "todo edifício da lista ganha uma linha de rendimento")
	_ok(String(hud._lbl_cid_info.tooltip_text)
			== "Felicidade: base 0, população 0, edifícios 3, luxos 0\nEdifícios: Templo +2, Teatro +1",
		"a dica da felicidade nomeia os edifícios que a dão: %s" % hud._lbl_cid_info.tooltip_text)
	hud._jogo = null


func _linhas_das_casas() -> Array:
	var saida := []
	for filho in hud._lista_cidade.get_children():
		if filho.has_meta("casa"):
			saida.append(filho)
	return saida


func _conferir_casas_trabalhadas() -> void:
	# A conta da produção por casa: o painel abre a seleção que a simulação faz (população + 1
	# casas do raio, as de maior rendimento), casa a casa, e fecha com o total que a simulação
	# entregou. A regra escrita é a mesma que territorio.gd aplica; o painel não a reimplementa.
	var falso := JogoFalso.new()
	falso.catalogo_edificios = _catalogo_de_teste()
	falso.cidades = {1: {"edificios": ["templo"]}}
	var mapa := MapaFalso.new()
	mapa.casas = [
		Vector2i(5, 4), Vector2i(4, 5), Vector2i(5, 5), Vector2i(6, 5),
		Vector2i(4, 6), Vector2i(5, 6), Vector2i(6, 4),
	]
	falso.mapa = mapa
	hud._jogo = falso
	var detalhe := _detalhe([_opcao("batedor", "unidade", 15)])
	detalhe["tile"] = Vector2i(5, 5)
	detalhe["raio"] = 1
	detalhe["pop"] = 1
	detalhe["rendimento"] = {"comida": 4, "producao": 2, "ouro": 0, "ciencia": 0, "cultura": 0}
	hud.mostrar_cidade(detalhe)

	_ok(_label_com_texto("CASAS TRABALHADAS") != null,
		"a seção das casas trabalhadas tem título próprio")
	_ok(_label_com_texto("Trabalha 2 casas do raio: população + 1, as de maior rendimento.") != null,
		"a regra aparece escrita por extenso na tela")
	var linhas := _linhas_das_casas()
	_ok(linhas.size() == 2, "pop 1 no raio 1 abre 2 casas, veio %d" % linhas.size())
	if linhas.size() != 2:
		hud._jogo = null
		return
	_ok(linhas[0].get_meta("casa") == Vector2i(5, 4) and linhas[1].get_meta("casa") == Vector2i(6, 4),
		"as casas saem na ordem da seleção da simulação: %s e %s"
			% [str(linhas[0].get_meta("casa")), str(linhas[1].get_meta("casa"))])
	_ok(_label_da_linha(linhas[0], "Casa 5, 4") != null,
		"a casa trabalhada é nomeada na linha")
	_ok(_label_da_linha(linhas[0], "Comida +2 · Produção +1") != null,
		"e cada casa mostra o próprio rendimento")
	_ok(_label_com_texto(
			"Total das casas: Comida +4 · Produção +2 · Ouro +0 · Ciência +0 · Cultura +0") != null,
		"a seção fecha com o total que a simulação entregou")
	_ok(String(hud._lbl_cid_info.tooltip_text).ends_with("\nEdifícios: Templo +2"),
		"a dica da felicidade também nomeia o edifício da cidade: %s" % hud._lbl_cid_info.tooltip_text)

	# Pop 0 trabalha uma casa só: a regra muda para o singular e a lista encolhe junto.
	detalhe["pop"] = 0
	detalhe["rendimento"] = {"comida": 2, "producao": 1, "ouro": 0, "ciencia": 0, "cultura": 0}
	hud.mostrar_cidade(detalhe)
	_ok(_label_com_texto("Trabalha 1 casa do raio: população + 1, as de maior rendimento.") != null,
		"com uma casa só a regra escreve o singular")
	_ok(_linhas_das_casas().size() == 1, "pop 0 abre só a melhor casa")

	# Sem jogo não há seção: o detalhe de teste antigo, sem tile nem raio, continua igual.
	hud._jogo = null
	hud.mostrar_cidade(detalhe)
	_ok(_label_com_texto("CASAS TRABALHADAS") == null,
		"detalhe sem jogo não ganha seção de casas")


func _label_da_linha(linha: Node, texto: String) -> Label:
	if linha == null:
		return null
	for neto in linha.find_children("*", "Label", true, false):
		var l := neto as Label
		if l != null and l.text == texto:
			return l
	return null


func _conferir_rolagem_e_foco() -> void:
	# O painel é remontado a cada ordem de produção. O que morria a cada remontagem era o foco
	# do teclado: a linha focada era destruída e o foco voltava para lugar nenhum, então quem
	# estava na linha 15 de 20 tinha de tabular tudo de novo. A rolagem costuma sobreviver
	# sozinha e fica aqui como guarda, para o caso de a lista encolher.
	var opcoes: Array = []
	for i in range(20):
		opcoes.append(_opcao("extra_%02d" % i, "unidade", 10 + i))
	hud.mostrar_cidade(_detalhe(opcoes))
	await process_frame
	await process_frame
	var linhas := _so_linhas(_na_tela())
	_ok(linhas.size() >= 16, "a lista da prova tem linhas para rolar, tem %d" % linhas.size())
	if linhas.size() < 16:
		return
	hud._rolo_cidade.scroll_vertical = 300
	await process_frame
	var rolagem_antes: int = hud._rolo_cidade.scroll_vertical
	_ok(rolagem_antes > 0, "a lista rolou até %d px antes da ordem" % rolagem_antes)
	var alvo := _linha_da_lista("extra_14")
	_ok(alvo != null, "a linha 15 da lista existe")
	if alvo == null:
		return
	alvo.grab_focus()
	await process_frame
	_ok(get_root().gui_get_focus_owner() == alvo,
		"o foco do teclado está na linha 15 antes da ordem")
	# A ordem de verdade: o jogador escolhe outra produção e o painel se remonta.
	hud.mostrar_cidade(_detalhe(opcoes, "extra_03"))
	await process_frame
	await process_frame
	_ok(hud._rolo_cidade.scroll_vertical == rolagem_antes,
		"a rolagem ficou nos %d px depois da ordem, ficou em %d"
			% [rolagem_antes, hud._rolo_cidade.scroll_vertical])
	var focado := get_root().gui_get_focus_owner()
	var id_focado := String(focado.get_meta("item_id", "")) if focado != null else ""
	_ok(id_focado == "extra_14", "o foco do teclado voltou para a linha 15, voltou para %s"
		% (id_focado if id_focado != "" else "nenhuma"))


func _linha_da_lista(item_id: String) -> Button:
	for filho in hud._lista_cidade.get_children():
		if not (filho is Button):
			continue
		var botao := filho as Button
		if String(botao.get_meta("item_id", "")) == item_id:
			return botao
	return null


## Cabeçalho do bloco 0 (UNIDADES), 1 (EDIFÍCIOS) ou 2 (MARAVILHAS), pelo bloco que ele carrega
## na meta.
func _cabecalho_da_lista(indice: int) -> Button:
	for filho in hud._lista_cidade.get_children():
		if not (filho is Button):
			continue
		var botao := filho as Button
		if int(botao.get_meta("bloco", -1)) == indice:
			return botao
	return null


## Contagem que o cabeçalho carrega: quantos itens o bloco tem, fechado ou aberto.
func _contagem_do_cabecalho(botao: Button) -> String:
	for neto in botao.find_children("*", "Label", true, false):
		if String(neto.get_meta("papel", "")) == "contagem":
			return String((neto as Label).text)
	return ""


## Texto do rótulo marcado com um papel dentro da linha. A linha da maravilha tem três pedaços
## de texto no mesmo botão, então "detalhe", "legado" e "renda" precisam ser lidos separados.
func _texto_do_papel(linha: Button, papel: String) -> String:
	if linha == null:
		return ""
	for neto in linha.find_children("*", "Label", true, false):
		if String(neto.get_meta("papel", "")) == papel:
			return String((neto as Label).text)
	return ""


## Nome do item dentro da linha dele. Não serve _label_com_texto aqui: o painel também escreve
## o nome do item que está em produção noutro cartão, em outra medida, e a busca solta achava
## esse primeiro e comparava o cabeçalho com ele mesmo.
func _label_do_item(item_id: String) -> Label:
	var linha := _linha_da_lista(item_id)
	if linha == null:
		return null
	for neto in linha.find_children("*", "Label", true, false):
		var l := neto as Label
		if l != null and l.text == item_id.capitalize():
			return l
	return null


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
