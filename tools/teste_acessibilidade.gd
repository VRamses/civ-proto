extends SceneTree

# Suíte de acessibilidade da fase 9.
#
# Não olha o código por fora: monta o HUD de verdade numa árvore de cena headless e mede
# o que o jogador recebe. Quatro famílias de prova:
#   1. contraste WCAG do texto contra o fundo real do cartão onde ele mora;
#   2. tamanho mínimo de texto e de alvo de clique;
#   3. toda ação tem tecla, e o menu anda por teclado com foco visível;
#   4. a linha de ações do cartão da unidade: botão que não vale para a unidade sai da
#      linha, o que sobra encosta no primeiro e o cartão encolhe sem deixar vão vazio.
#
# Uso:
#   Godot_v4.7.2-stable_win64_console.exe --headless --path . --script tools/teste_acessibilidade.gd --quit

const HUD := preload("res://scripts/hud.gd")
const JOGO := preload("res://scripts/sim/jogo.gd")
const VITORIA := preload("res://scripts/sim/vitoria.gd")
const T := preload("res://scripts/ui/tokens.gd")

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
	_conferir_acoes_do_cartao()
	_conferir_dica_da_barra()
	_conferir_barra_de_cultura()
	_conferir_avisos_repetidos()
	_conferir_estados_do_botao()
	_conferir_fechares()
	_conferir_perigo()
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
	# Na direção de papel (B) o texto do jogo não mora sobre o fundo escuro: ele mora no cartão
	# claro, e sobre o fundo escuro só existem as tintas próprias da barra do topo. As duas
	# linhas antigas de TEXTO e SECUNDARIO sobre FUNDO mediam um par que a tela não desenha, e
	# por isso foram trocadas pelas tintas que a barra de fato usa (medidas em
	# docs/estudio/41-linguagem-visual.md, seção do contraste: 15,41:1 e 13,53:1).
	var pares := [
		[hud.TEXTO, hud.CARTAO, CONTRASTE_TEXTO, "TEXTO sobre CARTAO"],
		[T.TINTA_DO_TOPO, hud.FUNDO, CONTRASTE_TEXTO, "TINTA_DO_TOPO sobre FUNDO"],
		[hud.SECUNDARIO, hud.CARTAO, CONTRASTE_TEXTO, "SECUNDARIO sobre CARTAO"],
		[T.TINTA_SECUNDARIA_DO_TOPO, hud.FUNDO, CONTRASTE_TEXTO, "TINTA_SECUNDARIA_DO_TOPO sobre FUNDO"],
		[T.TINTA_FRACA_DO_TOPO, hud.FUNDO, CONTRASTE_TEXTO, "TINTA_FRACA_DO_TOPO sobre FUNDO"],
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
	# A tela de referencia e a tela logica do momento, nao 1600x900 fixo: com stretch
	# em canvas_items e aspecto expand, a janela quadrada do headless entrega
	# 1600x1600, e um painel ancorado na tela inteira mede 1600x1600 sem sair de
	# lugar nenhum. O que precisa valer sempre e o piso do desenho.
	var tela := root.get_visible_rect().size
	_ok(tela.x >= TELA.x - 0.5 and tela.y >= TELA.y - 0.5,
		"tela logica nao fica menor que o desenho 1600x900: %s" % str(tela))
	var fora := 0
	for p in paineis:
		var painel: Panel = p
		var r := Rect2(painel.position, painel.size)
		if r.size == Vector2.ZERO:
			continue
		if r.position.x < -0.5 or r.position.y < -0.5 or r.end.x > tela.x + 0.5 or r.end.y > tela.y + 0.5:
			fora += 1
			_ok(false, "painel %s sai da tela %s: %s" % [String(painel.name), str(tela), str(r)])
	_ok(fora == 0, "todo painel cabe na tela logica %s, %d ficaram fora" % [str(tela), fora])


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
	_ok(hud.botoes_do_menu() == 6, "o menu tem 6 botões, achou %d" % hud.botoes_do_menu())
	# Ação principal do menu tem alvo maior que o mínimo do resto da tela.
	var do_menu := _botoes_do_menu()
	_ok(do_menu.size() == 6, "a varredura achou os 6 botões do menu, achou %d" % do_menu.size())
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
		_ok(proximo != null and String(proximo.get("text")) == "Salvar",
			"a seta para baixo vai de Continuar para Salvar, foi para %s" % ("" if proximo == null else String(proximo.get("text"))))
		# Com o carregar apagado a roda pula por cima dele e segue para Opções.
		if proximo != null:
			var depois: Control = proximo.find_next_valid_focus()
			_ok(depois != null and String(depois.get("text")) == "Opções",
				"com carregar desabilitado o foco vai de Salvar para Opções, foi para %s" % ("" if depois == null else String(depois.get("text"))))
		var anterior: Control = (dono as Button).find_prev_valid_focus()
		_ok(anterior != null and String(anterior.get("text")) == "Sair",
			"seta para cima vai de Continuar para Sair, foi para %s" % ("" if anterior == null else String(anterior.get("text"))))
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
	# O HUD inteiro some atrás da abertura: se ficasse, a barra de turno e os avisos
	# apareceriam por baixo da cortina. E volta quando o menu fecha.
	_ok(hud.hud_escondido_pelo_menu(), "o HUD some enquanto o menu está aberto")
	var dono2 := hud.get_viewport().gui_get_focus_owner()
	if dono2 is Button:
		var proximo2: Control = (dono2 as Button).find_next_valid_focus()
		_ok(proximo2 != null and String(proximo2.get("text")) == "Salvar",
			"com arquivo salvo a seta para baixo vai de Continuar para Salvar, foi para %s" % ("" if proximo2 == null else String(proximo2.get("text"))))
		if proximo2 != null:
			var proximo3: Control = proximo2.find_next_valid_focus()
			_ok(proximo3 != null and String(proximo3.get("text")) == "Carregar jogo salvo",
				"e de Salvar para Carregar jogo salvo, foi para %s" % ("" if proximo3 == null else String(proximo3.get("text"))))
	var versao: String = hud.texto_da_versao()
	_ok(versao.begins_with("v1.0.0"), "a versão do build começa em v1.0.0: %s" % versao)
	_ok(versao.contains("build"), "a versão do build traz o build: %s" % versao)
	# A abertura não escreve a versão nem o nome do jogo: ela escreve os seis itens, e mais
	# nada. Esta prova é o cadeado da decisão de 04/12/2026, que tirou da tela o nome, a frase
	# de venda, o rodapé de atalhos e o número de versão.
	var escritos: Array[String] = hud.textos_do_menu()
	_ok(escritos == ["Continuar", "Salvar", "Carregar jogo salvo", "Opções", "Menu principal", "Sair"],
		"o menu escreve só os seis itens, escreveu %s" % str(escritos))
	# O cartão de opções é uma tela do próprio menu: com ele aberto a coluna some, e o que
	# fica escrito é só o cartão. Fechar devolve a coluna com o foco em Salvar.
	hud.abrir_opcoes_do_menu()
	_ok(hud.opcoes_do_menu_abertas(), "o cartão de opções do menu abre")
	var do_cartao: Array[String] = hud.textos_do_menu()
	_ok(do_cartao == ["Opções", "O que dá para mudar sem sair da partida.", "Alternar tela cheia",
			"Agora: janela", "Alternar som", "Agora: som ligado", "Voltar"],
		"com o cartão aberto o menu escreve só o cartão, escreveu %s" % str(do_cartao))
	_ok(hud.botao_do_menu_com_foco() == "Alternar tela cheia",
		"o foco do cartão cai em Alternar tela cheia, caiu em %s" % hud.botao_do_menu_com_foco())
	# O segundo interruptor do cartão é o som, e ele escreve o estado ao lado como a tela cheia:
	# um botão "Alternar som" sozinho não diz em que pé o jogo está.
	_ok(_ler_fonte("res://scripts/hud.gd").contains("signal pedido_menu_som"),
		"o cartão de opções pede o som pelo sinal")
	_ok(hud.rotulo_do_som() == "Agora: som ligado",
		"o cartão escreve o estado do som, escreveu %s" % hud.rotulo_do_som())
	hud.mostrar_estado_do_som(false)
	_ok(hud.rotulo_do_som() == "Agora: som desligado",
		"o rótulo do som vira desligado, escreveu %s" % hud.rotulo_do_som())
	hud.mostrar_estado_do_som(true)
	_ok(hud.rotulo_do_som() == "Agora: som ligado",
		"e volta para ligado quando o jogo volta a tocar, escreveu %s" % hud.rotulo_do_som())
	hud.fechar_opcoes_do_menu()
	_ok(not hud.opcoes_do_menu_abertas(), "fechar o cartão desliga o cartão")
	_ok(hud.botao_do_menu_com_foco() == "Salvar",
		"e o foco volta para a coluna, em Salvar (foi para %s)" % hud.botao_do_menu_com_foco())
	hud.esconder_menu()
	_ok(not hud.menu_em_exibicao(), "esconder o menu fecha o painel")
	_ok(not hud.hud_escondido_pelo_menu(), "o HUD volta quando o menu fecha")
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
	# A dica da barra anuncia só a tecla que não está escrita em botão nenhum. As três que
	# moram num controle visível (Fundar, Próximo turno, Fechar a cidade) saíram da dica
	# para ela não virar parede de atalho: a promessa passou a ser a do próprio botão. O
	# Esc é a exceção conhecida: o botão Fechar o escreve, mas a dica o promete de novo
	# porque a prova da cena exige a promessa, e ele fica aqui enquanto isso for verdade.
	var prometidas := {
		"Meio arrasta": "MOUSE_BUTTON_MIDDLE",
		"Direito move": "MOUSE_BUTTON_RIGHT",
		"F1 dica": "KEY_F1",
		"F10 menu": "KEY_F10",
		"F5 salva": "KEY_F5",
		"F9 carrega": "KEY_F9",
		"R recomeça": "KEY_R",
		"I casa": "KEY_I",
		"T pesquisa": "KEY_T",
		"F2 renomeia": "KEY_F2",
		"G grade": "KEY_G",
		"D diplomacia": "KEY_D",
		"Esc fecha": "KEY_ESCAPE",
	}
	for promessa in prometidas.keys():
		_ok(hud_texto.contains(String(promessa)), "a barra do topo anuncia %s" % String(promessa))
		_ok(main_texto.contains(String(prometidas[promessa])), "%s corresponde a %s no main.gd" % [
			String(promessa), String(prometidas[promessa])])
	# P saiu da dica nesta rodada: o Parar já tem botão com a tecla escrita, e tecla com
	# controle visível não ocupa a barra.
	_ok(not hud_texto.contains("P para a rota"),
		"a dica não repete a tecla P, que tem botão no cartão")
	_ok(hud_texto.contains("Atacar  A"), "o Atacar do cartão escreve a tecla A no rótulo")
	# Tecla que mora num botão tem de estar escrita no rótulo dele, senão o jogador que só
	# usa o mouse não descobre que existe tecla.
	var no_controle := {
		"B funda": ["KEY_B", "_btn_fundar"],
		"N turno": ["KEY_N", "_btn_turno"],
		"C abre a cidade": ["KEY_C", "_btn_fechar_rodape"],
		"A ataca": ["KEY_A", "_btn_atacar"],
	}
	for promessa in no_controle.keys():
		var dados: Array = no_controle[promessa]
		var tecla := String(promessa).substr(0, 1)
		_ok(main_texto.contains(String(dados[0])), "%s corresponde a %s no main.gd" % [
			String(promessa), String(dados[0])])
		var alvo = hud.get(String(dados[1]))
		var rotulo := String(alvo.text) if alvo is Button else ""
		_ok(rotulo.contains(tecla), "o controle %s escreve a tecla %s no rótulo: %s" % [
			String(dados[1]), tecla, rotulo])
	# Toda ação de mouse da HUD tem tecla: os sinais que o jogador aperta estão nesta lista.
	var acoes_de_mouse := {
		"pedido_turno": "N",
		"pedido_fundar": "B",
		"pedido_cancelar": "Esc",
		"pedido_pesquisar": "tecnologia",
		"pedido_abrir_tecnologia": "T",
		"pedido_renomear": "F2",
		"pedido_parar": "P",
		"pedido_atacar": "A",
		"pedido_nova_partida": "R",
		"pedido_menu_continuar": "menu",
		"pedido_menu_carregar": "menu",
		"pedido_menu_tela": "menu",
		"pedido_menu_som": "menu",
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

	# O Atacar é a primeira ação de classe de quem tem força: nasce no primeiro slot, e sem
	# alvo único nasce apagado com o motivo escrito, nunca com ataque no escuro.
	var ataques := []
	hud.pedido_atacar.connect(func(alvo: Vector2i) -> void: ataques.append(alvo))
	var com_forca := {"id": 21, "nome": "Legião", "vida": 70, "forca": 6,
		"movimentos": 1, "movimentos_max": 3, "tipo": "legionario", "classe": "militar",
		"casa": Vector2i(4, 4), "tem_rota": false, "pode_atacar": false,
		"alvo_do_ataque": Vector2i(-1, -1),
		"motivo_do_ataque": hud.traduzir_motivo("alvo fora de alcance")}
	hud.mostrar_unidade(com_forca)
	_ok(hud._btn_atacar.visible, "unidade com força nasce com o Atacar no cartão")
	_ok(hud._btn_atacar.disabled, "sem alvo único o Atacar nasce desabilitado")
	_ok(hud._btn_atacar.focus_mode == Control.FOCUS_NONE,
		"o Atacar desabilitado não recebe foco do teclado")
	_ok(is_equal_approx(hud._btn_atacar.position.x, 16.0),
		"o Atacar ocupa o primeiro slot da linha de ações, em %.0f" % hud._btn_atacar.position.x)
	_ok(String(hud._lbl_unid_ajuda.text).contains("Alvo fora de alcance"),
		"o motivo do Atacar fica escrito ao lado do botão: %s" % String(hud._lbl_unid_ajuda.text))
	_ok(hud._lbl_unid_ajuda.get_theme_color("font_color") == hud.SECUNDARIO,
		"o motivo é texto secundário, não vermelho de recusa")
	_ok(hud.alvo_do_ataque() == Vector2i(-1, -1), "sem alvo o cartão não oferece alvo nenhum")
	hud._btn_atacar.pressed.emit()
	_ok(ataques.is_empty(), "o Atacar apagado não emite pedido de ataque")
	com_forca["pode_atacar"] = true
	com_forca["alvo_do_ataque"] = Vector2i(5, 6)
	com_forca["motivo_do_ataque"] = ""
	hud.mostrar_unidade(com_forca)
	_ok(not hud._btn_atacar.disabled and hud._btn_atacar.focus_mode == Control.FOCUS_ALL,
		"com um alvo o Atacar habilita e aceita foco")
	_ok(hud.alvo_do_ataque() == Vector2i(5, 6), "o cartão entrega o alvo que a simulação aceitou")
	hud._btn_atacar.pressed.emit()
	_ok(ataques.size() == 1 and ataques[0] == Vector2i(5, 6),
		"o Atacar pede o ataque do alvo do cartão, pediu %s" % str(ataques))
	hud.esconder_unidade()
	_ok(not hud._btn_atacar.visible and hud.alvo_do_ataque() == Vector2i(-1, -1),
		"sem unidade o Atacar some e o alvo guardado é limpo")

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


# ------------------------------------------------------------------ ações do cartão

func _conferir_acoes_do_cartao() -> void:
	# A linha de ações só mostra o que o modelo aceita hoje: o Fundar do colono e o Parar de
	# quem tem rota. A prova passa pelo caminho da cena (atualizar com a unidade de verdade),
	# porque é ele que marca o Fundar como fora do alcance de quem não é colono.
	var jogo = JOGO.new()
	_ok(jogo.iniciar(20261202, 34, 24), "o jogo da partida de prova começou para a linha de ações")
	var colono := {}
	var outro := {}
	for bruta in jogo.unidades:
		var unidade: Dictionary = bruta
		if int(unidade.get("dono", -1)) != 0:
			continue
		if String(unidade.get("tipo", "")) == "colono":
			colono = unidade
		elif outro.is_empty():
			outro = unidade
	_ok(not colono.is_empty() and not outro.is_empty(),
		"a partida de prova tem um colono e outra unidade do jogador")
	if colono.is_empty() or outro.is_empty():
		return

	var fundar: Button = hud._btn_fundar
	var parar: Button = hud._btn_parar
	var ajuda: Label = hud._lbl_unid_ajuda
	var cartao: Panel = hud._cartao_unidade

	hud.atualizar(jogo, colono)
	_ok(fundar.visible and not fundar.disabled,
		"com colono o Fundar entra na linha e fica habilitado")
	_ok(not parar.visible, "colono sem rota não mostra o Parar")
	_ok(cartao.size.y == 150.0, "o cartão com uma ação mantém os 150 px de altura, tem %.0f" % cartao.size.y)
	_ok(is_equal_approx(ajuda.position.y, 122.0),
		"a ajuda fica abaixo da linha de ações, em %.0f" % ajuda.position.y)
	_ok(is_equal_approx(fundar.position.x, 16.0) and is_equal_approx(fundar.position.y, 78.0),
		"o Fundar começa na margem do cartão, em %s" % str(fundar.position))
	_ok(is_equal_approx(fundar.size.x, 168.0) and is_equal_approx(fundar.size.y, 36.0),
		"o Fundar tem a medida da coluna de ação: %s" % str(fundar.size))
	_ok(is_equal_approx(fundar.size.x * 2.0 + 12.0, cartao.size.x - 2.0 * 16.0),
		"duas ações mais o respiro preenchem a largura interna do cartão sem buraco")
	var fonte: Font = fundar.get_theme_font("font")
	var corpo := int(fundar.get_theme_font_size("font_size"))
	var texto_do_botao := fonte.get_string_size(String(fundar.text), HORIZONTAL_ALIGNMENT_LEFT, -1, corpo).x
	_ok(texto_do_botao <= fundar.size.x - 2.0 * 12.0,
		"o rótulo do Fundar cabe no respiro do botão: %.0f px de texto em %.0f px de folga" % [
			texto_do_botao, fundar.size.x - 2.0 * 12.0])
	_ok(corpo == hud.T.TEXTO_ACAO, "a ação usa a tipografia de ação, %d px" % corpo)
	_ok(is_equal_approx(fundar.position.y + fundar.size.y + 8.0, ajuda.position.y),
		"a linha de ações e a ajuda guardam o respiro de 8 px entre si")

	# Guerreiro, que tem força: o Fundar sai da linha porque não é colono, e o Atacar entra no
	# primeiro slot apagado, com o motivo escrito. Botão apagado com motivo não é o mesmo que
	# botão apagado sem explicação: o cartão diz por que não dá.
	hud.atualizar(jogo, outro)
	_ok(fundar.disabled, "para a unidade que não é colono a cena desabilita o Fundar")
	_ok(not fundar.visible, "o Fundar desabilitado sai da linha em vez de virar botão apagado")
	_ok(not parar.visible, "unidade sem rota não mostra o Parar")
	_ok(hud._btn_atacar.visible and hud._btn_atacar.disabled,
		"guerreiro sem alvo ao alcance mostra o Atacar apagado")
	_ok(String(ajuda.text).contains("Nenhum alvo"),
		"a ajuda escreve o motivo do Atacar: %s" % String(ajuda.text))
	_ok(cartao.size.y == 150.0,
		"com o Atacar o cartão mantém a linha de ações, em %.0f px" % cartao.size.y)
	_ok(is_equal_approx(ajuda.position.y, 122.0),
		"a ajuda do Atacar fica abaixo da linha, em %.0f" % ajuda.position.y)

	# Unidade civil sem força (o trabalhador): não ataca nem funda, então não ganha botão
	# nenhum. É estado vazio, não erro do jogador: frase neutra, 13 px, sem vermelho, e o
	# cartão encolhe para a linha da ajuda.
	var classe_civil := String(jogo.catalogo_unidades["trabalhador"]["classe"])
	var civil := {"id": 33, "tipo": "trabalhador", "nome": "Trabalhador 33", "vida": 20,
		"forca": 0, "movimentos": 1, "movimentos_max": 2, "casa": Vector2i(0, 0),
		"classe": classe_civil, "tem_rota": false, "pode_fundar": false,
		"motivo_do_fundar": "", "pode_atacar": false,
		"alvo_do_ataque": Vector2i(-1, -1), "motivo_do_ataque": ""}
	hud.mostrar_unidade(civil)
	_ok(not hud._btn_atacar.visible, "unidade sem força não ganha Atacar")
	_ok(not fundar.visible and not parar.visible, "unidade civil sem rota não ganha botão nenhum")
	var visiveis := 0
	for filho in cartao.get_children():
		if filho is Button and (filho as Button).visible:
			visiveis += 1
	_ok(visiveis == 0, "no estado vazio o cartão não deixa botão visível, deixou %d" % visiveis)
	_ok(cartao.size.y == 106.0, "sem ação o cartão encolhe para 106 px, tem %.0f" % cartao.size.y)
	_ok(is_equal_approx(ajuda.position.y, 78.0),
		"sem ação a ajuda sobe para a linha dos botões, em %.0f" % ajuda.position.y)
	_ok(String(ajuda.text) == "Sem ordem agora · mover com o botão direito",
		"o estado vazio escreve a frase neutra, sem acusar o jogador: %s" % String(ajuda.text))
	_ok(ajuda.get_theme_color("font_color") == hud.SECUNDARIO,
		"a frase do estado vazio é texto secundário, não vermelho")
	_ok(ajuda.get_theme_font_size("font_size") == hud.T.TEXTO_NOTA,
		"a frase do estado vazio fica nos 13 px da nota, em %d" % ajuda.get_theme_font_size("font_size"))
	_ok(not hud._lbl_unid_ajuda.text.contains("Só o colono"),
		"o cartão não acusa mais a condição de classe do colono")
	_ok(is_equal_approx(cartao.position.y, hud._cartao_previa.position.y),
		"o cartão encolhe pela altura e mantém o topo alinhado ao cartão da prévia")

	# A frase do estado vazio muda quando a classe muda: o navio sem força não ataca, e a
	# frase diz isso em vez de repetir a genérica.
	var navio := civil.duplicate()
	navio["tipo"] = "trirreme"
	navio["classe"] = String(jogo.catalogo_unidades["trirreme"]["classe"])
	hud.mostrar_unidade(navio)
	_ok(String(ajuda.text).contains("Não ataca"),
		"o navio sem força escreve a frase da classe: %s" % String(ajuda.text))

	# Botão que some reflui: unidade civil sem força e com rota mostra só o Parar, e ele
	# encosta na margem esquerda em vez de ficar no lugar vazio de um botão que não existe.
	var sem_forca_com_rota := civil.duplicate()
	sem_forca_com_rota["tem_rota"] = true
	hud.mostrar_unidade(sem_forca_com_rota)
	_ok(not fundar.visible and parar.visible,
		"unidade sem força e com rota mostra só o Parar")
	_ok(is_equal_approx(parar.position.x, 16.0),
		"o Parar sozinho encosta na margem do cartão, em %.0f" % parar.position.x)
	_ok(cartao.size.y == 150.0, "com uma ação o cartão volta a ter a linha de ações")

	# Colono com rota: os dois botões entram e o Parar encosta no Fundar, na coluna seguinte.
	hud.atualizar(jogo, colono)
	var com_rota: Dictionary = colono.duplicate()
	com_rota["tem_rota"] = true
	hud.mostrar_unidade(com_rota)
	_ok(parar.visible, "com rota o Parar entra na linha")
	_ok(is_equal_approx(parar.position.x, fundar.position.x + fundar.size.x + 12.0),
		"o Parar encosta no Fundar com um respiro de 12 px, em %.0f" % parar.position.x)
	_ok(is_equal_approx(parar.position.y, fundar.position.y) and parar.size == fundar.size,
		"as duas ações dividem a mesma linha e a mesma medida: %s e %s" % [str(parar.position), str(parar.size)])
	_ok(cartao.size.y == 150.0, "com duas ações o cartão volta aos 150 px, tem %.0f" % cartao.size.y)
	var estilo_fundar: StyleBox = fundar.get_theme_stylebox("normal")
	var estilo_parar: StyleBox = parar.get_theme_stylebox("normal")
	_ok(estilo_fundar is StyleBoxFlat and estilo_parar is StyleBoxFlat
		and (estilo_fundar as StyleBoxFlat).corner_radius_top_left == (estilo_parar as StyleBoxFlat).corner_radius_top_left,
		"as duas ações usam o mesmo raio de canto")
	hud.esconder_unidade()
	_ok(not parar.visible and not cartao.visible,
		"sem unidade selecionada o cartão e o Parar somem de novo")


# ------------------------------------------------------------------ dica da barra

func _conferir_dica_da_barra() -> void:
	# A dica promete 12 teclas e 2 gestos de mouse em duas linhas. Se uma linha passa da
	# largura que a barra reserva, o autowrap quebra em três e a terceira sai do fundo da
	# barra: a prova mede cada linha na fonte do tema contra o retângulo real da dica.
	var jogo = JOGO.new()
	_ok(jogo.iniciar(20261205, 34, 24), "o jogo da partida de prova começou para a dica da barra")
	hud.atualizar(jogo, {})
	var linhas: PackedStringArray = hud.linhas_da_dica()
	_ok(linhas.size() == 2, "a dica da barra tem duas linhas, tem %d" % linhas.size())
	var larguras: PackedFloat32Array = hud.largura_das_linhas_da_dica()
	var dica: Rect2 = hud.retangulo_da_dica()
	_ok(dica.size.x > 0.0, "a prova da dica mediu a largura reservada: %.0f px" % dica.size.x)
	for indice in range(linhas.size()):
		_ok(larguras[indice] <= dica.size.x - 4.0,
			"a linha %d da dica cabe na barra: %.0f px de texto em %.0f px de espaço" % [
				indice, larguras[indice], dica.size.x - 4.0])
	_ok(hud.altura_minima_da_dica() <= dica.size.y,
		"as duas linhas cabem na altura reservada: %.0f px em %.0f" % [
			hud.altura_minima_da_dica(), dica.size.y])
	_ok(linhas[0].contains("Meio arrasta") and linhas[0].contains("Direito move"),
		"a dica anuncia os dois gestos de mouse: %s" % linhas[0])
	_ok(linhas[1].contains("D diplomacia"), "a dica anuncia a tecla da diplomacia: %s" % linhas[1])
	var itens := 0
	for linha in linhas:
		itens += String(linha).split(" · ").size()
	_ok(itens == 13, "a dica anuncia 13 itens entre teclas e gestos, anunciou %d" % itens)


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


# ------------------------------------------------------------------ avisos repetidos

# Texto do cartao que esta no topo da pilha. A cena le o aviso do mesmo jeito, pelo
# primeiro filho do cartao, entao a prova usa o caminho do jogador e nao um campo interno.
func _texto_do_cartao(pilha: VBoxContainer) -> String:
	if pilha == null or pilha.get_child_count() == 0:
		return ""
	var cartao := pilha.get_child(pilha.get_child_count() - 1)
	if cartao.get_child_count() == 0:
		return ""
	var rotulo := cartao.get_child(0) as Label
	return "" if rotulo == null else rotulo.text


func _conferir_avisos_repetidos() -> void:
	# O aviso do topo tem cartao proprio, e repetir o mesmo texto nao pode empilhar copia:
	# era assim que apertar B sem casa livre enfileirava quatro cartoes iguais e comia um
	# terco da altura da tela. A prova conta cartoes de verdade, nao olha a captura.
	var pilha: VBoxContainer = hud._pilha_avisos
	_ok(pilha != null, "o HUD tem a pilha de avisos para a prova de repeticao")
	if pilha == null:
		return
	_limpar_avisos(pilha)
	var frase := "Movimento recusado: unidade sem movimentos"
	hud.avisar(frase, hud.VERMELHO)
	_ok(pilha.get_child_count() == 1, "o primeiro aviso abre um cartao")
	hud.avisar(frase, hud.VERMELHO)
	_ok(pilha.get_child_count() == 1, "aviso repetido nao empilha dois cartoes iguais")
	_ok(hud.repeticoes_do_ultimo_aviso() == 2,
		"e a contagem do cartao vai para 2, veio %d" % hud.repeticoes_do_ultimo_aviso())
	var repetido := _texto_do_cartao(pilha)
	_ok(repetido.contains("(2x)"), "o cartao do topo mostra a contagem no proprio texto: %s" % repetido)
	_ok(repetido.contains(frase), "sem perder o motivo que o jogador precisa ler: %s" % repetido)
	hud.avisar(frase, hud.VERMELHO)
	_ok(pilha.get_child_count() == 1 and _texto_do_cartao(pilha).contains("(3x)"),
		"tres repeticoes mostram 3x no mesmo cartao: %s" % _texto_do_cartao(pilha))
	hud.avisar(frase, hud.VERMELHO)
	_ok(pilha.get_child_count() == 1 and _texto_do_cartao(pilha).contains("(4x)"),
		"quatro repeticoes continuam num cartao so, com 4x: %s" % _texto_do_cartao(pilha))
	# Aviso de outro assunto encerra a serie: o mesmo texto depois dele volta a ser cartao
	# novo, com contagem propria, porque ai o jogador ja leu outra coisa no meio.
	hud.avisar("Turno encerrado", hud.TEXTO)
	_ok(pilha.get_child_count() == 2, "aviso de outro assunto entra como cartao novo")
	hud.avisar(frase, hud.VERMELHO)
	_ok(pilha.get_child_count() == 3 and hud.repeticoes_do_ultimo_aviso() == 1,
		"depois de outro assunto o mesmo texto recomeca a contagem, veio %d" % hud.repeticoes_do_ultimo_aviso())
	# O teto de tres cartoes vale para avisos distintos: cada um abre o seu, e a pilha para
	# de crescer em tres em vez de comer a altura da tela.
	for indice in range(6):
		hud.avisar("Aviso de enxurrada %d" % indice, hud.TEXTO)
	_ok(pilha.get_child_count() == 3,
		"a pilha fica limitada a tres cartoes, veio %d" % pilha.get_child_count())
	_limpar_avisos(pilha)

	# O cartao recebe o clique direito e sai na hora; a pilha continua atravessavel para o
	# mapa, so o retangulo do cartao para o evento.
	hud.avisar(frase, hud.VERMELHO)
	hud.avisar(frase, hud.VERMELHO)
	_ok(pilha.get_child_count() == 1, "a prova do clique direito parte de um cartao com 2x")
	var cartao := pilha.get_child(0) as PanelContainer
	_ok(cartao != null and cartao.mouse_filter == Control.MOUSE_FILTER_STOP
		and pilha.mouse_filter == Control.MOUSE_FILTER_IGNORE,
		"o cartao para o clique e a pilha deixa o mapa clicar por baixo")
	var antes_do_clique := pilha.get_child_count()
	var clique_direito := InputEventMouseButton.new()
	clique_direito.button_index = MOUSE_BUTTON_RIGHT
	clique_direito.pressed = true
	cartao.gui_input.emit(clique_direito)
	_ok(pilha.get_child_count() == antes_do_clique - 1,
		"clique direito no cartao tira um cartao da pilha: %d para %d" % [
			antes_do_clique, pilha.get_child_count()])
	_ok(cartao.get_parent() == null, "o cartao removido sai da pilha no mesmo quadro")
	# Removido o cartao que guardava a serie, a mesma frase volta como cartao novo, sem 2x.
	hud.avisar(frase, hud.VERMELHO)
	_ok(pilha.get_child_count() == 1 and hud.repeticoes_do_ultimo_aviso() == 1
		and not _texto_do_cartao(pilha).contains("(2x)"),
		"depois de remover o topo a mesma frase recomeca em 1x: %s" % _texto_do_cartao(pilha))
	_limpar_avisos(pilha)


# ------------------------------------------------------------------ estados do componente

func _conferir_estados_do_botao() -> void:
	# O botão de ação é um componente só: mesma tipografia, mesmo anel de foco e mesmo
	# apagado em qualquer classe. A prova olha o estilo real do controle, não o texto do
	# arquivo, porque é o estilo que o jogador vê.
	var botao: Button = hud._btn_turno
	_ok(botao != null, "o botão de ação existe para a prova de estado")
	if botao == null:
		return
	_ok(int(botao.get_theme_font_size("font_size")) == int(hud.T.TEXTO_ACAO),
		"a ação usa os %d px da tipografia de ação, usa %d" % [
			int(hud.T.TEXTO_ACAO), int(botao.get_theme_font_size("font_size"))])
	var foco := botao.get_theme_stylebox("focus") as StyleBoxFlat
	_ok(foco != null, "o botão de ação tem estilo de foco próprio")
	if foco != null:
		_ok(int(foco.border_width_left) == int(hud.T.ANEL_DE_FOCO)
			and int(foco.border_width_top) == int(hud.T.ANEL_DE_FOCO),
			"o anel de foco tem %d px de espessura" % int(hud.T.ANEL_DE_FOCO))
		_ok(foco.bg_color.a == 0.0, "o anel de foco não pinta fundo, só contorno")
		_ok(is_equal_approx(foco.expand_margin_left, hud.T.ESPACO_2 * 0.25),
			"o anel cresce %.1f px para fora do botão e não cobre o rótulo" % foco.expand_margin_left)
		_ok(foco.corner_radius_top_left == int(hud.T.RAIO_ACAO),
			"o anel tem o mesmo canto do botão, %d px" % foco.corner_radius_top_left)

	# Apagado não pode apagar o rótulo: 50% de opacidade no controle inteiro levava a tinta a
	# 2,41:1, abaixo do mínimo, justamente no botão cujo motivo precisa ser lido. O sinal de
	# que o controle não responde é a falta de borda, de cursor e de foco, não o texto sumir.
	hud._apagar_controle(botao, true)
	_ok(botao.disabled, "o apagado desabilita o controle")
	_ok(botao.focus_mode == Control.FOCUS_NONE, "o apagado sai da ordem de foco do teclado")
	_ok(is_equal_approx(botao.modulate.a, 1.0),
		"o apagado não apaga o controle inteiro, a opacidade fica em %.2f" % botao.modulate.a)
	var tinta_apagada := botao.get_theme_color("font_disabled_color")
	var r_apagada := _contraste(_sobre(tinta_apagada, hud.T.CARTAO), hud.T.CARTAO)
	_ok(r_apagada >= CONTRASTE_TEXTO,
		"o rótulo apagado continua em %.2f de contraste, o mínimo é %.1f" % [r_apagada, CONTRASTE_TEXTO])
	var estilo_apagado := botao.get_theme_stylebox("disabled") as StyleBoxFlat
	_ok(estilo_apagado != null and int(estilo_apagado.border_width_top) == 0,
		"o apagado perde a borda, que é o sinal de clique, e mantém o rótulo")
	hud._apagar_controle(botao, false)
	_ok(not botao.disabled and botao.focus_mode == Control.FOCUS_ALL,
		"o mesmo controle volta ao normal com o mesmo chamado")

	# O motivo que a simulação escreve em ASCII aparece acentuado na tela, e nenhuma frase
	# do cartão acusa o jogador pela condição de classe.
	_ok(hud.traduzir_motivo("sem movimento") == "Sem movimento neste turno",
		"o motivo de movimento sai acentuado: %s" % hud.traduzir_motivo("sem movimento"))
	_ok(hud.traduzir_motivo("unidade civil nao ataca") == "Esta unidade não ataca: força 0",
		"o motivo da unidade civil sai em português de tela")
	_ok(hud.traduzir_motivo("alvo fora de alcance") == "Alvo fora de alcance",
		"o motivo de alcance sai acentuado")
	_ok(not hud.traduzir_motivo("alvo invalido").contains("invalido"),
		"nenhum motivo chega cru à tela")
	var hud_texto := _ler_fonte("res://scripts/hud.gd")
	_ok(not hud_texto.contains("Só o colono funda cidade"),
		"a linha vermelha do colono não existe mais no HUD")
	var main_texto := _ler_fonte("res://scripts/main.gd")
	_ok(not main_texto.contains("Color(0.85, 0.70, 0.40)"),
		"as cores de aviso da cena vêm dos tokens, não de literal")
	# A tecla A ataca; se ela também empurrasse a câmera, o jogador veria o mapa andar de
	# lado a cada ataque. As quatro letras do WASD saíram do pan da câmera de uma vez, porque
	# tirar só o A deixaria D andando e A atacando, e o grupo ficaria torto. O mapa anda
	# pelas setas e pelo arrasto do meio, que são os gestos anunciados na dica.
	for letra in ["KEY_A", "KEY_W", "KEY_S", "KEY_D"]:
		_ok(not main_texto.contains("Input.is_key_pressed(%s)" % letra),
			"a tecla %s não move a câmera, porque é tecla de comando" % letra.trim_prefix("KEY_"))
	for seta in ["KEY_UP", "KEY_DOWN", "KEY_LEFT", "KEY_RIGHT"]:
		_ok(main_texto.contains("Input.is_key_pressed(%s)" % seta),
			"a seta %s continua movendo a câmera" % seta.trim_prefix("KEY_"))


# ------------------------------------------------------------------ fechares das telas

func _conferir_fechares() -> void:
	# Uma tela, um fechar: mesma medida, mesmo canto, no rodapé direito, com a tecla escrita.
	# Antes eram quatro medidas diferentes e a casa tinha o fechar no topo sem tecla.
	var telas := {
		"cidade": [hud._btn_fechar_rodape, hud.CIDADE_MARGEM],
		"tecnologia": [hud._btn_tec_fechar, hud.TEC_MARGEM],
		"diplomacia": [hud._btn_dip_fechar, hud.DIP_MARGEM],
		"casa": [hud._btn_casa_fechar, hud.CASA_MARGEM],
	}
	var teclas := {"cidade": "C", "tecnologia": "T", "diplomacia": "D", "casa": "I"}
	_ok(hud.get("_btn_fechar_topo") == null,
		"a cidade não tem mais um segundo fechar no topo do painel")
	for nome in telas.keys():
		var par: Array = telas[nome]
		var botao: Button = par[0]
		var margem := float(par[1])
		_ok(botao != null, "a tela %s tem botão de fechar" % String(nome))
		if botao == null:
			continue
		_ok(is_equal_approx(botao.size.x, hud.LARGURA_DO_FECHAR)
			and is_equal_approx(botao.size.y, hud.ALTURA_DO_FECHAR),
			"o fechar da %s tem %.0f x %.0f: %s" % [
				String(nome), hud.LARGURA_DO_FECHAR, hud.ALTURA_DO_FECHAR, str(botao.size)])
		_ok(String(botao.text) == "Fechar  Esc  " + String(teclas[nome]),
			"o fechar da %s escreve a tecla no rótulo: %s" % [String(nome), String(botao.text)])
		var pai: Control = botao.get_parent()
		_ok(is_equal_approx(botao.position.x + botao.size.x, pai.size.x - margem),
			"o fechar da %s encosta na margem direita do painel, em %.0f" % [
				String(nome), botao.position.x + botao.size.x])
		_ok(pai.size.y - (botao.position.y + botao.size.y) <= 64.0,
			"o fechar da %s mora no rodapé, %.0f px do fim do painel" % [
				String(nome), pai.size.y - (botao.position.y + botao.size.y)])
		var fechares := 0
		for filho in pai.get_children():
			if filho is Button and String((filho as Button).text).begins_with("Fechar"):
				fechares += 1
		_ok(fechares == 1, "a tela %s tem um fechar só, tem %d" % [String(nome), fechares])
		# Rodapé apertado não pode virar dois botões um por cima do outro: a prova cruza o
		# retângulo do fechar com o de todo outro botão visível do mesmo painel.
		var sobrepostos := 0
		for filho in pai.get_children():
			if not (filho is Button) or filho == botao or not (filho as Button).visible:
				continue
			var outro: Control = filho
			if outro.get_rect().intersects(botao.get_rect()):
				sobrepostos += 1
		_ok(sobrepostos == 0,
			"nenhum botão da %s passa por baixo do fechar, %d passam" % [String(nome), sobrepostos])

	# O rodapé da cidade tem três botões na mesma linha: cada rótulo cabe no próprio botão,
	# medido na fonte de verdade, e o Cancelar da fila não encosta no Renomear.
	var corpo_acao := int(hud.T.TEXTO_ACAO)
	var fonte_acao: Font = hud._btn_renomear.get_theme_font("font")
	for par in [[hud._btn_renomear, "Renomear  F2"], [hud._btn_cancelar_fila, "Cancelar"],
			[hud._btn_fechar_rodape, "Fechar  Esc  C"]]:
		var controle: Button = par[0]
		var texto: String = par[1]
		var largura_do_texto := fonte_acao.get_string_size(texto,
			HORIZONTAL_ALIGNMENT_LEFT, -1, corpo_acao).x
		_ok(largura_do_texto + 2.0 * hud.T.PADDING_ACAO <= controle.size.x,
			"o rótulo %s cabe nos %.0f px do botão: %.0f px de texto" % [
				texto, controle.size.x, largura_do_texto])
	_ok(hud._btn_cancelar_fila.position.x + hud._btn_cancelar_fila.size.x <= hud._btn_renomear.position.x,
		"o Cancelar da fila termina antes de o Renomear começar, em %.0f e %.0f" % [
			hud._btn_cancelar_fila.position.x + hud._btn_cancelar_fila.size.x,
			hud._btn_renomear.position.x])
	_ok(hud._btn_renomear.position.x + hud._btn_renomear.size.x <= hud._btn_fechar_rodape.position.x,
		"o Renomear termina antes de o Fechar começar, em %.0f e %.0f" % [
			hud._btn_renomear.position.x + hud._btn_renomear.size.x,
			hud._btn_fechar_rodape.position.x])

	# O rodapé da tecnologia tem três peças na mesma linha: a dica, o contador de concluídas e
	# o fechar. O contador já foi desenhado por cima do fechar uma vez, então a prova cruza os
	# retângulos dos dois rótulos com o do botão.
	for rotulo in [hud._lbl_tec_teclas, hud._lbl_tec_rodape]:
		var peca: Control = rotulo
		_ok(not peca.get_rect().intersects(hud._btn_tec_fechar.get_rect()),
			"o rótulo do rodapé da tecnologia não passa por baixo do fechar: ele termina em %.0f e o botão começa em %.0f" % [
				peca.position.x + peca.size.x, hud._btn_tec_fechar.position.x])
	_ok(hud._lbl_tec_teclas.position.x + hud._lbl_tec_teclas.size.x <= hud._lbl_tec_rodape.position.x,
		"a dica da tecnologia termina antes de o contador começar, em %.0f e %.0f" % [
			hud._lbl_tec_teclas.position.x + hud._lbl_tec_teclas.size.x,
			hud._lbl_tec_rodape.position.x])


func _limpar_avisos(pilha: VBoxContainer) -> void:
	while pilha.get_child_count() > 0:
		var velho := pilha.get_child(0)
		pilha.remove_child(velho)
		velho.queue_free()


# ------------------------------------------------------------------ perigo

func _conferir_perigo() -> void:
	# Uma ação de perigo no jogo inteiro, Declarar guerra, e ela não é âmbar: âmbar recomenda,
	# e guerra não é recomendação. Antes ela era o botão primário da diplomacia, a mesma cor do
	# Próximo turno, o que fazia a tela recomendar a guerra.
	var guerra: Button = null
	for acao in hud._botoes_dip.keys():
		var b: Button = hud._botoes_dip[acao]
		if String(b.text) == "Declarar guerra":
			guerra = b
	_ok(guerra != null, "o painel da diplomacia tem o botão Declarar guerra")
	if guerra == null:
		return
	var tinta := guerra.get_theme_color("font_color")
	_ok(tinta.is_equal_approx(hud.VERMELHO),
		"Declarar guerra escreve em vermelho, o token de perigo")
	_ok(not tinta.is_equal_approx(hud.AMBAR),
		"Declarar guerra não usa a tinta da ação primária")
	var caixa: StyleBox = guerra.get_theme_stylebox("normal")
	_ok(caixa is StyleBoxFlat
		and is_equal_approx((caixa as StyleBoxFlat).bg_color.a, hud.T.FUNDO_DE_PERIGO),
		"o fundo do Declarar guerra é o vermelho a %.0f%% sobre o cartão" % (
			hud.T.FUNDO_DE_PERIGO * 100.0))
	_ok((caixa as StyleBoxFlat).bg_color.a < 0.5,
		"o fundo do perigo é tingido, não um botão vermelho cheio")
	# Nenhum outro botão do HUD inteiro usa a tinta de perigo: o vermelho é uma exceção, e
	# exceção que se repete deixa de ser exceção.
	var outros := []
	for b in botoes:
		var botao: Button = b
		if botao == guerra:
			continue
		if botao.get_theme_color("font_color").is_equal_approx(hud.VERMELHO):
			outros.append(String(botao.text))
	_ok(outros.is_empty(),
		"nenhum outro botão do HUD fala em vermelho, achei %d: %s" % [outros.size(),
			", ".join(outros)])
