extends SceneTree

# Suíte de acessibilidade da fase 9.
#
# Não olha o código por fora: monta o HUD de verdade numa árvore de cena headless e mede
# o que o jogador recebe. Três famílias de prova:
#   1. contraste WCAG do texto contra o fundo real do cartão onde ele mora;
#   2. tamanho mínimo de texto e de alvo de clique;
#   3. toda ação tem tecla, e o menu anda por teclado com foco visível.
#
# Uso:
#   Godot_v4.7.2-stable_win64_console.exe --headless --path . --script tools/teste_acessibilidade.gd --quit

const HUD := preload("res://scripts/hud.gd")
const JOGO := preload("res://scripts/sim/jogo.gd")
const VITORIA := preload("res://scripts/sim/vitoria.gd")

const TELA := Vector2(1600.0, 900.0)
const TEXTO_MINIMO := 12
const ALVO_MINIMO := 32.0
const CONTRASTE_TEXTO := 4.5
const CONTRASTE_GRANDE := 3.0
const CONTRASTE_GRAFICO := 3.0

var provas := 0
var falhas := 0
var hud: CanvasLayer
var rotulos := []
var botoes := []
var paineis := []


func _initialize() -> void:
	# O HUD só entra na árvore de verdade depois do primeiro quadro: sem isso
	# get_viewport() é nulo e o foco de teclado não pode ser provado.
	_rodar.call_deferred()


func _rodar() -> void:
	await process_frame
	hud = HUD.new()
	get_root().add_child(hud)
	hud.montar()
	hud.mostrar_menu(false)
	_ok(hud.is_inside_tree(), "o HUD entrou na árvore de cena")
	_ok(hud.get_viewport() != null, "o HUD enxerga o viewport para as provas de foco")
	_conferir_paleta()
	_conferir_contraste_dos_rotulos()
	_conferir_tamanhos()
	_conferir_texto_cortado()
	_conferir_alvos()
	_conferir_limites()
	_conferir_foco_do_menu()
	_conferir_teclas_da_barra()
	_conferir_teclas_das_acoes_novas()
	_conferir_barra_de_cultura()
	print("provas: %d | falhas: %d" % [provas, falhas])
	if falhas == 0:
		print("ACESSIBILIDADE OK")
	quit(0 if falhas == 0 else 1)


func _ok(condicao: bool, texto: String) -> bool:
	provas += 1
	if condicao:
		return true
	falhas += 1
	print("FALHOU: " + texto)
	return false


# ------------------------------------------------------------------ paleta

func _luminancia(c: Color) -> float:
	# Fórmula WCAG 2.x sobre sRGB.
	var canais := [c.r, c.g, c.b]
	var linear := []
	for v in canais:
		var x := float(v)
		linear.append(x / 12.92 if x <= 0.03928 else pow((x + 0.055) / 1.055, 2.4))
	return 0.2126 * float(linear[0]) + 0.7152 * float(linear[1]) + 0.0722 * float(linear[2])


func _contraste(a: Color, b: Color) -> float:
	var la := _luminancia(a)
	var lb := _luminancia(b)
	var claro := maxf(la, lb)
	var escuro := minf(la, lb)
	return (claro + 0.05) / (escuro + 0.05)


func _sobre(c: Color, fundo: Color) -> Color:
	# Texto com alfa é composto sobre o fundo: o contraste que o olho vê é o do resultado.
	var a := c.a
	return Color(
		c.r * a + fundo.r * (1.0 - a),
		c.g * a + fundo.g * (1.0 - a),
		c.b * a + fundo.b * (1.0 - a),
		1.0)


func _fundo_da_arvore(n: Node) -> Color:
	var atual := n.get_parent()
	while atual != null:
		if atual is Panel:
			var caixa = (atual as Panel).get_theme_stylebox("panel")
			if caixa is StyleBoxFlat:
				return _sobre((caixa as StyleBoxFlat).bg_color, Color(0.0, 0.0, 0.0))
		if atual is Button:
			var estilo = (atual as Button).get_theme_stylebox("normal")
			if estilo is StyleBoxFlat:
				return _sobre((estilo as StyleBoxFlat).bg_color, Color(0.0, 0.0, 0.0))
		atual = atual.get_parent()
	return Color(0.0, 0.0, 0.0)


func _conferir_paleta() -> void:
	# A paleta é o contrato: cada par que aparece na tela tem que passar no mínimo dele.
	var pares := [
		[hud.TEXTO, hud.CARTAO, CONTRASTE_TEXTO, "TEXTO sobre CARTAO"],
		[hud.TEXTO, hud.FUNDO, CONTRASTE_TEXTO, "TEXTO sobre FUNDO"],
		[hud.SECUNDARIO, hud.CARTAO, CONTRASTE_TEXTO, "SECUNDARIO sobre CARTAO"],
		[hud.SECUNDARIO, hud.FUNDO, CONTRASTE_TEXTO, "SECUNDARIO sobre FUNDO"],
		[hud.FRACO, hud.CARTAO, CONTRASTE_TEXTO, "FRACO sobre CARTAO"],
		[hud.AMBAR, hud.CARTAO, CONTRASTE_TEXTO, "AMBAR sobre CARTAO"],
		[hud.VERDE, hud.CARTAO, CONTRASTE_TEXTO, "VERDE sobre CARTAO"],
		[hud.VERMELHO, hud.CARTAO, CONTRASTE_TEXTO, "VERMELHO sobre CARTAO"],
		[hud.TEXTO, hud.CONTROLE, CONTRASTE_TEXTO, "TEXTO sobre CONTROLE"],
	]
	for par in pares:
		var frente: Color = _sobre(par[0], Color(0.0, 0.0, 0.0))
		var fundo: Color = _sobre(par[1], Color(0.0, 0.0, 0.0))
		var r := _contraste(frente, fundo)
		_ok(r >= float(par[2]), "%s tem contraste %.2f, abaixo de %.1f" % [String(par[3]), r, float(par[2])])
	# O pior caso: cartão translúcido sobre mapa branco, onde ele fica mais claro.
	var carta_branca := _sobre(hud.CARTAO, Color(1.0, 1.0, 1.0))
	var fraco_branco := _contraste(_sobre(hud.FRACO, carta_branca), carta_branca)
	_ok(fraco_branco >= CONTRASTE_TEXTO, "FRACO sobre cartão em mapa claro tem %.2f" % fraco_branco)
	var secundario_branco := _contraste(_sobre(hud.SECUNDARIO, carta_branca), carta_branca)
	_ok(secundario_branco >= CONTRASTE_TEXTO, "SECUNDARIO sobre cartão em mapa claro tem %.2f" % secundario_branco)
	# Cor nunca sozinha: os três avisos de estado têm texto além da cor.
	_ok(hud.VERDE != hud.VERMELHO and hud.AMBAR != hud.VERDE, "as cores de estado são distintas entre si")


# ------------------------------------------------------------------ coleta

func _coletar(n: Node) -> void:
	for filho in n.get_children():
		if filho is Label:
			rotulos.append(filho)
		elif filho is Button:
			botoes.append(filho)
		elif filho is Panel:
			paineis.append(filho)
		_coletar(filho)


func _preparar() -> void:
	if not rotulos.is_empty():
		return
	_coletar(hud)
	_ok(rotulos.size() >= 40, "o HUD monta pelo menos 40 rótulos, achou %d" % rotulos.size())
	_ok(botoes.size() >= 8, "o HUD monta pelo menos 8 botões, achou %d" % botoes.size())
	_ok(paineis.size() >= 8, "o HUD monta pelo menos 8 painéis, achou %d" % paineis.size())


func _conferir_contraste_dos_rotulos() -> void:
	_preparar()
	var piores := []
	for r in rotulos:
		var rotulo: Label = r
		if String(rotulo.text).strip_edges() == "":
			continue
		var tamanho := rotulo.get_theme_font_size("font_size")
		var cor := rotulo.get_theme_color("font_color")
		var fundo := _fundo_da_arvore(rotulo)
		var r_contraste := _contraste(_sobre(cor, fundo), fundo)
		var exigido := CONTRASTE_TEXTO
		if tamanho >= 24:
			exigido = CONTRASTE_GRANDE
		if r_contraste < exigido:
			piores.append("%s %dpx = %.2f" % [String(rotulo.text).substr(0, 24), tamanho, r_contraste])
			_ok(false, "rótulo %s a %dpx tem contraste %.2f, abaixo de %.1f" % [
				String(rotulo.text).substr(0, 30), tamanho, r_contraste, exigido])
	_ok(piores.is_empty(), "todo rótulo visível passa no contraste, %d abaixo: %s" % [piores.size(), ", ".join(piores)])


func _conferir_tamanhos() -> void:
	_preparar()
	var menor := 99
	var quantos := 0
	for r in rotulos:
		var rotulo: Label = r
		if String(rotulo.text).strip_edges() == "":
			continue
		quantos += 1
		var tamanho := rotulo.get_theme_font_size("font_size")
		menor = mini(menor, tamanho)
		if tamanho < TEXTO_MINIMO:
			_ok(false, "rótulo %s usa %dpx, abaixo do mínimo de %d" % [
				String(rotulo.text).substr(0, 30), tamanho, TEXTO_MINIMO])
	_ok(menor >= TEXTO_MINIMO, "o menor texto do HUD tem %dpx" % menor)
	_ok(quantos >= 30, "a conferência de tamanho cobriu %d rótulos com texto" % quantos)


func _conferir_texto_cortado() -> void:
	# "Nenhum texto cortado": rótulo que não corta precisa caber na largura que tem; rótulo
	# que corta precisa mostrar reticências, para o corte ser visível e não um pedaço de palavra.
	_preparar()
	var sem_corte := 0
	var com_corte := 0
	for r in rotulos:
		var rotulo: Label = r
		var texto := String(rotulo.text)
		if texto.strip_edges() == "":
			continue
		if rotulo.size.x <= 1.0:
			continue
		if rotulo.clip_text:
			com_corte += 1
			_ok(rotulo.text_overrun_behavior != TextServer.OVERRUN_NO_TRIMMING,
				"rótulo com corte %s mostra reticências" % texto.substr(0, 30))
			continue
		if rotulo.autowrap_mode != TextServer.AUTOWRAP_OFF:
			continue
		sem_corte += 1
		var fonte: Font = rotulo.get_theme_font("font")
		var tamanho := rotulo.get_theme_font_size("font_size")
		var largura := fonte.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x
		_ok(largura <= rotulo.size.x + 1.0, "rótulo %s cabe: %.0f de texto em %.0f de largura" % [
			texto.substr(0, 30), largura, rotulo.size.x])
	_ok(sem_corte >= 20, "a conferência de corte mediu %d rótulos que não cortam" % sem_corte)
	_ok(com_corte >= 1, "a conferência de corte achou %d rótulos que cortam com reticências" % com_corte)


func _conferir_alvos() -> void:
	_preparar()
	for b in botoes:
		var botao: Button = b
		if String(botao.text).strip_edges() == "":
			continue
		var altura := botao.size.y if botao.size.y > 0.0 else botao.custom_minimum_size.y
		_ok(altura >= ALVO_MINIMO, "botão %s tem alvo de altura %.0f, abaixo de %.0f" % [
			String(botao.text), altura, ALVO_MINIMO])
		var fonte := botao.get_theme_font_size("font_size")
		_ok(fonte >= TEXTO_MINIMO, "botão %s usa fonte de %dpx" % [String(botao.text), fonte])
		# Botão habilitado entra na roda do teclado; desabilitado sai dela de propósito.
		if botao.disabled:
			_ok(botao.focus_mode == Control.FOCUS_NONE, "botão desabilitado %s fica fora do teclado" % String(botao.text))
		else:
			_ok(botao.focus_mode == Control.FOCUS_ALL, "botão %s aceita foco de teclado" % String(botao.text))


func _conferir_limites() -> void:
	_preparar()
	var fora := 0
	for p in paineis:
		var painel: Panel = p
		var r := Rect2(painel.position, painel.size)
		if r.size == Vector2.ZERO:
			continue
		if r.position.x < 0.0 or r.position.y < 0.0 or r.end.x > TELA.x + 0.5 or r.end.y > TELA.y + 0.5:
			fora += 1
			_ok(false, "painel %s sai da tela: %s" % [String(painel.name), str(r)])
	_ok(fora == 0, "todo painel cabe em 1600x900, %d ficaram fora" % fora)


# ------------------------------------------------------------------ teclado

func _botoes_do_menu() -> Array:
	# A lista vem do próprio HUD: os botões do menu têm geometria igual à de outros
	# controles altos da tela, então filtrar por tamanho pegaria o botão de turno junto.
	_preparar()
	var saida := []
	for item in hud.lista_do_menu():
		var botao: Button = item
		saida.append(botao)
	return saida

func _conferir_foco_do_menu() -> void:
	_ok(hud.menu_em_exibicao(), "o menu está em exibição para a prova de foco")
	_ok(hud.botoes_do_menu() == 5, "o menu tem 5 botões, achou %d" % hud.botoes_do_menu())
	# Ação principal do menu tem alvo maior que o mínimo do resto da tela.
	var do_menu := _botoes_do_menu()
	_ok(do_menu.size() == 5, "a varredura achou os 5 botões do menu, achou %d" % do_menu.size())
	for item in do_menu:
		var botao: Button = item
		_ok(botao.size.y >= 40.0, "o botão %s do menu tem %.0f px de altura" % [String(botao.text), botao.size.y])
	# Sem arquivo salvo o botão de carregar fica desabilitado, e o foco pula por cima dele.
	_ok(not hud.menu_pode_carregar(), "sem jogo salvo o botão de carregar está desabilitado")
	_ok(hud.botao_do_menu_com_foco() == "Continuar", "o foco do menu cai em Continuar, caiu em %s" % hud.botao_do_menu_com_foco())
	var dono := hud.get_viewport().gui_get_focus_owner()
	_ok(dono != null and dono is Button, "há um botão com foco para a prova das setas")
	if dono is Button:
		var proximo: Control = (dono as Button).find_next_valid_focus()
		_ok(proximo != null and String(proximo.get("text")) == "Tela cheia",
			"com carregar desabilitado a seta para baixo vai de Continuar para Tela cheia, foi para %s" % ("" if proximo == null else String(proximo.get("text"))))
		var anterior: Control = (dono as Button).find_prev_valid_focus()
		_ok(anterior != null and String(anterior.get("text")) == "Nova partida",
			"seta para cima vai de Continuar para Nova partida, foi para %s" % ("" if anterior == null else String(anterior.get("text"))))
	# O foco tem que ser visível: o estilo de foco não pode ser igual ao normal.
	var b: Button = dono if dono is Button else null
	if b != null:
		var normal: StyleBox = b.get_theme_stylebox("normal")
		var foco: StyleBox = b.get_theme_stylebox("focus")
		_ok(foco is StyleBoxFlat, "o botão %s tem estilo de foco próprio" % String(b.text))
		if foco is StyleBoxFlat and normal is StyleBoxFlat:
			var cor_normal := (normal as StyleBoxFlat).border_color
			var cor_foco := (foco as StyleBoxFlat).border_color
			var largura_foco := (foco as StyleBoxFlat).border_width_top
			_ok(cor_foco != cor_normal or largura_foco > (normal as StyleBoxFlat).border_width_top,
				"o foco do botão %s se distingue do normal" % String(b.text))
	# Com arquivo salvo o carregar habilita e entra na roda das setas.
	hud.mostrar_menu(true)
	_ok(hud.menu_pode_carregar(), "com arquivo salvo o botão de carregar habilita")
	var dono2 := hud.get_viewport().gui_get_focus_owner()
	if dono2 is Button:
		var proximo2: Control = (dono2 as Button).find_next_valid_focus()
		_ok(proximo2 != null and String(proximo2.get("text")) == "Carregar jogo salvo",
			"com arquivo salvo a seta para baixo vai de Continuar para Carregar, foi para %s" % ("" if proximo2 == null else String(proximo2.get("text"))))
	var versao: String = hud.versao_em_exibicao()
	_ok(versao.begins_with("v1.0.0"), "a versão na tela começa em v1.0.0: %s" % versao)
	_ok(versao.contains("build"), "a versão na tela traz o build: %s" % versao)
	hud.esconder_menu()
	_ok(not hud.menu_em_exibicao(), "esconder o menu fecha o painel")
	_ok(hud.botao_do_menu_com_foco() == "", "com o menu fechado não fica botão com foco")


func _ler_fonte(caminho: String) -> String:
	var f := FileAccess.open(caminho, FileAccess.READ)
	if f == null:
		return ""
	return f.get_as_text()


func _conferir_teclas_da_barra() -> void:
	var hud_texto := _ler_fonte("res://scripts/hud.gd")
	var main_texto := _ler_fonte("res://scripts/main.gd")
	_ok(hud_texto.length() > 1000 and main_texto.length() > 1000, "as duas fontes foram lidas para a prova de teclas")
	# O que a barra promete ao jogador tem que existir no tratamento de tecla da cena.
	var prometidas := {
		"F1 dica": "KEY_F1",
		"F10 menu": "KEY_F10",
		"F5 salva": "KEY_F5",
		"F9 carrega": "KEY_F9",
		"R recomeça": "KEY_R",
		"N turno": "KEY_N",
		"B funda": "KEY_B",
		"C abre a cidade": "KEY_C",
		"I casa": "KEY_I",
		"T pesquisa": "KEY_T",
		"P para a rota": "KEY_P",
		"F2 renomeia": "KEY_F2",
		"G grade": "KEY_G",
		"Esc fecha": "KEY_ESCAPE",
	}
	for promessa in prometidas.keys():
		_ok(hud_texto.contains(String(promessa)), "a barra do topo anuncia %s" % String(promessa))
		_ok(main_texto.contains(String(prometidas[promessa])), "%s corresponde a %s no main.gd" % [
			String(promessa), String(prometidas[promessa])])
	# Toda ação de mouse da HUD tem tecla: os sinais que o jogador aperta estão nesta lista.
	var acoes_de_mouse := {
		"pedido_turno": "N",
		"pedido_fundar": "B",
		"pedido_cancelar": "Esc",
		"pedido_pesquisar": "tecnologia",
		"pedido_abrir_tecnologia": "T",
		"pedido_renomear": "F2",
		"pedido_parar": "P",
		"pedido_nova_partida": "R",
		"pedido_menu_nova": "menu",
		"pedido_menu_continuar": "menu",
		"pedido_menu_carregar": "menu",
		"pedido_menu_tela": "menu",
		"pedido_menu_sair": "menu",
	}
	for sinal in acoes_de_mouse.keys():
		_ok(hud_texto.contains("signal " + String(sinal)), "o sinal %s existe para a conferência de tecla" % String(sinal))
	# O menu cobre as quatro ações com teclado: setas, Enter, Esc e F10.
	_ok(hud_texto.contains("focus_neighbor_bottom"), "o menu liga os vizinhos de foco para as setas")
	_ok(hud_texto.contains("grab_focus"), "o menu entrega o foco ao abrir")
	_ok(main_texto.contains("hud.menu_em_exibicao()"), "a cena barra o mapa enquanto o menu está aberto")
	_ok(main_texto.contains("KEY_F10"), "F10 reabre o menu durante a partida")


func _conferir_teclas_das_acoes_novas() -> void:
	# Escolher a pesquisa, renomear a cidade e parar a rota são ações que o jogador decide.
	# Cada uma precisa de controle visível com a tecla escrita e do pedido certo: tecla
	# escondida não é acessível, e um botão que não avisa a cena não serve para nada.
	_ok(String(hud._btn_pesquisa.text).contains("T"),
		"o botão da pesquisa escreve a tecla T: %s" % String(hud._btn_pesquisa.text))
	var pedidos_da_tela := []
	hud.pedido_abrir_tecnologia.connect(func() -> void: pedidos_da_tela.append(true))
	hud._btn_pesquisa.pressed.emit()
	_ok(pedidos_da_tela.size() == 1, "o botão da pesquisa pede a tela de tecnologia uma vez")
	_ok(String(hud._btn_renomear.text).contains("F2"),
		"o botão de renomear escreve a tecla F2: %s" % String(hud._btn_renomear.text))

	# O cartão da unidade só mostra o Parar com rota agendada, e o pedido leva o id do
	# cartão: quem sabe se a rota ainda existe é a simulação, não a tela.
	var paradas := []
	hud.pedido_parar.connect(func(unidade: int) -> void: paradas.append(unidade))
	var unidade := {"id": 12, "nome": "Legião", "vida": 70, "forca": 6,
		"movimentos": 1, "movimentos_max": 3}
	unidade["tem_rota"] = false
	hud.mostrar_unidade(unidade)
	_ok(not hud._btn_parar.visible, "sem rota o cartão da unidade esconde o Parar")
	unidade["tem_rota"] = true
	hud.mostrar_unidade(unidade)
	_ok(hud._btn_parar.visible, "com rota o cartão da unidade mostra o Parar")
	_ok(String(hud._btn_parar.text).contains("P"),
		"o botão de parar escreve a tecla P: %s" % String(hud._btn_parar.text))
	hud._btn_parar.pressed.emit()
	_ok(paradas.size() == 1 and int(paradas[0]) == 12,
		"o Parar pede a parada da unidade do cartão, pediu %s" % str(paradas))
	hud.esconder_unidade()
	_ok(not hud._btn_parar.visible, "sem unidade selecionada o Parar some de novo")
	for alvo in [hud._btn_parar, hud._btn_renomear, hud._btn_pesquisa]:
		var botao: Button = alvo
		_ok(botao.size.x >= ALVO_MINIMO and botao.size.y >= ALVO_MINIMO,
			"o alvo de %s passa do mínimo de %.0f px" % [String(botao.text), ALVO_MINIMO])

	# O campo de renomear abre com o nome de hoje e já com o foco: quem joga de teclado não
	# precisa clicar no campo nem redigitar o nome inteiro para trocar uma letra.
	hud.abrir_renomeio("AURORA")
	_ok(hud.renomeando(), "renomear abre o modo de edição do nome")
	_ok(String(hud._campo_nome.text) == "AURORA", "o campo abre com o nome atual: %s" % String(hud._campo_nome.text))
	_ok(hud._campo_nome.visible and hud._campo_nome.has_focus(),
		"o campo do nome aparece e fica com o foco do teclado")
	_ok(hud._btn_salvar_nome.visible and not hud._btn_renomear.visible,
		"o rodapé troca o Renomear por OK e Cancelar")
	hud.fechar_renomeio()
	_ok(not hud.renomeando() and not hud._campo_nome.visible,
		"fechar o renomeio devolve o painel ao estado de antes")


# ------------------------------------------------------------------ barra de cultura

func _conferir_barra_de_cultura() -> void:
	# A vitória por cultura lê o placar acumulado. Se a barra mostrasse o saldo, que a
	# expansão de território gasta, o jogador veria o progresso andar para trás: a barra
	# tem que mostrar o placar contra a meta, e a meta tem que ser a mesma do módulo.
	_preparar()
	var jogo = JOGO.new()
	_ok(jogo.iniciar(20261201, 34, 24), "o jogo da partida de prova começou para a barra de cultura")
	jogo.jogadores[0]["cultura"] = 7
	jogo.jogadores[0]["cultura_total"] = 700
	hud.atualizar(jogo, {})
	var texto: String = hud.texto_da_cultura()
	var meta := int(VITORIA.CULTURA_PARA_VITORIA)
	_ok(texto.contains("700"), "a barra mostra o placar acumulado de 700, mostrou %s" % texto)
	_ok(texto.contains("/%d" % meta), "a barra mostra a meta de %d ao lado do placar, mostrou %s" % [meta, texto])
	_ok(not texto.contains("  7 "), "a barra não mostra o saldo do jogador, mostrou %s" % texto)
	# Placar no teto: a barra tem que refletir o número final, não o saldo zerado.
	jogo.jogadores[0]["cultura"] = 0
	jogo.jogadores[0]["cultura_total"] = meta
	hud.atualizar(jogo, {})
	var cheio: String = hud.texto_da_cultura()
	_ok(cheio.contains("%d/%d" % [meta, meta]), "com o placar na meta a barra mostra %d/%d, mostrou %s" % [meta, meta, cheio])
	# Sem o campo novo, o HUD cai no saldo em vez de quebrar: partida antiga e save v1.
	jogo.jogadores[0].erase("cultura_total")
	jogo.jogadores[0]["cultura"] = 3
	hud.atualizar(jogo, {})
	var antigo: String = hud.texto_da_cultura()
	_ok(antigo.contains("3/%d" % meta), "sem o placar acumulado a barra usa o saldo, mostrou %s" % antigo)
