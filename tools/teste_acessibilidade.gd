extends SceneTree

# Suíte de acessibilidade da fase 9.
#
# Não olha o código por fora: monta o HUD de verdade numa árvore de cena headless e mede
# o que o jogador recebe. Cinco famílias de prova:
#   1. contraste WCAG do texto contra o fundo real do cartão onde ele mora;
#   2. tamanho mínimo de texto e de alvo de clique;
#   3. toda ação tem tecla, e o menu anda por teclado com foco visível;
#   4. a linha de ações do cartão da unidade: botão que não vale para a unidade sai da
#      linha, o que sobra encosta no primeiro e o cartão encolhe sem deixar vão vazio.
#   5. a coluna de avisos: nasce e volta para a margem direita, medida pela largura lógica do
#      momento, e se muda para a esquerda do painel da cidade quando ele abre.
#
# Uso:
#   Godot_v4.7.2-stable_win64_console.exe --headless --path . --script tools/teste_acessibilidade.gd --quit

const HUD := preload("res://scripts/hud.gd")
const JOGO := preload("res://scripts/sim/jogo.gd")
const VITORIA := preload("res://scripts/sim/vitoria.gd")
const DIPLOMACIA := preload("res://scripts/sim/diplomacia.gd")
const T := preload("res://scripts/ui/tokens.gd")
const CONFIG := preload("res://scripts/ui/config.gd")
const TEMA := preload("res://scripts/ui/tema.gd")

const TELA := Vector2(1600.0, 900.0)
const TEXTO_MINIMO := 12
const ALVO_MINIMO := 32.0
const CONTRASTE_TEXTO := 4.5
const CONTRASTE_GRANDE := 3.0
const CONTRASTE_GRAFICO := 3.0

# Total esperado de provas: o N é um contrato, não um acidente da máquina.
# Uma prova que aborta antes de contar (SCRIPT ERROR na avaliação do argumento
# do _ok, por exemplo) não soma em provas nem em falhas, então só o total
# entrega o aborto.
const TOTAL_ESPERADO := 988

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
	# O objeto de configurações é do main, e a tela de Configurações lê dele: aqui ele nasce
	# vazio, sem tocar em user://config.cfg, para a prova não depender do arquivo do jogador.
	hud.config = CONFIG.new()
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
	await _conferir_busca_dos_atalhos()
	_conferir_barra_de_cultura()
	_conferir_faixa()
	_conferir_avisos_repetidos()
	await _conferir_fila_de_avisos()
	_conferir_aviso_que_leva_ao_lugar()
	_conferir_cartao_de_pesquisa()
	_conferir_arvore_sob_o_ponteiro()
	_conferir_custo_da_previa()
	_conferir_limite_do_turno()
	_conferir_aviso_no_botao_do_turno()
	_conferir_estados_do_botao()
	_conferir_fechares()
	_conferir_perigo()
	_conferir_acoes_da_diplomacia()
	_conferir_fichas_do_turno()
	_conferir_um_cartao_por_vez()
	await _conferir_avisos_na_borda()
	await _conferir_texto_que_nao_vaza()
	await _conferir_dica_do_ponteiro()
	if provas != TOTAL_ESPERADO:
		print("FALHOU: ACESSIBILIDADE: contou %d provas, esperava %d" % [provas, TOTAL_ESPERADO])
		falhas += 1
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
	[T.FELICIDADE_DO_TOPO, hud.FUNDO, CONTRASTE_TEXTO, "FELICIDADE_DO_TOPO sobre FUNDO"],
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
			_ok(depois != null and String(depois.get("text")) == "Configurações",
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
	_ok(versao.begins_with("v" + String(ProjectSettings.get_setting("application/config/version"))),
		"a versão do build começa na versão do project.godot: %s" % versao)
	_ok(versao.contains("build"), "a versão do build traz o build: %s" % versao)
	# A abertura não escreve a versão nem o nome do jogo: ela escreve os seis itens, e mais
	# nada. Esta prova é o cadeado da decisão de 04/12/2026, que tirou da tela o nome, a frase
	# de venda, o rodapé de atalhos e o número de versão.
	var escritos: Array[String] = hud.textos_do_menu()
	_ok(escritos == ["Continuar", "Salvar", "Carregar jogo salvo", "Configurações", "Menu principal", "Sair"],
		"o menu escreve só os seis itens, escreveu %s" % str(escritos))
	# A tela de Configurações é uma tela do próprio menu: com ela aberta a coluna some, e o que
	# fica escrito é a tela inteira. Fechar devolve a coluna com o foco no item que a abriu.
	hud.abrir_configuracoes()
	_ok(hud.configuracoes_abertas(), "o item Configurações abre a tela")
	var tela = hud.tela_de_configuracoes()
	_ok(tela != null, "o menu tem a tela de Configurações montada")
	if tela != null:
		_ok(tela.chaves_da_tela().size() == 10,
			"a tela desenha os dez ajustes, desenhou %d" % tela.chaves_da_tela().size())
		_ok(tela.linhas_construidas() == 10,
			"e cada um tem a sua linha, construiu %d" % tela.linhas_construidas())
		_ok(tela.texto_de("som_volume") == "80%",
			"o volume começa em 80%%, escreveu %s" % tela.texto_de("som_volume"))
		_ok(tela.texto_de("tela_resolucao") == "1600 × 900",
			"a resolução começa em 1600 × 900, escreveu %s" % tela.texto_de("tela_resolucao"))
		_ok(tela.texto_de("som_mudo") == "Desligado",
			"o silêncio começa desligado, escreveu %s" % tela.texto_de("som_mudo"))
		_ok(hud.textos_do_menu().is_empty(),
			"com a tela aberta a coluna não escreve nada, escreveu %s" % str(hud.textos_do_menu()))
		# Cada linha tem os dois botões de passo, com o alvo de clique que o desenho promete:
		# 26 por 28 pixels, que é o menor alvo que a tela usa.
		var menos: Button = tela.botao_de("som_volume", -1)
		var mais: Button = tela.botao_de("som_volume", 1)
		_ok(menos != null and mais != null, "a linha do volume tem os dois botões de passo")
		if menos != null and mais != null:
			_ok(menos.size == Vector2(28, 32) and mais.size == Vector2(28, 32),
				"os dois botões medem 28x32, mediram %s e %s" % [str(menos.size), str(mais.size)])
			_ok(menos.focus_mode == Control.FOCUS_ALL and mais.focus_mode == Control.FOCUS_ALL,
				"os dois entram na roda do teclado")
		# O passo muda o desenho e volta: 80 -> 90 -> 80.
		_ok(tela.passo("som_volume", 1) and tela.texto_de("som_volume") == "90%",
			"um passo para cima leva o volume a 90%%, escreveu %s" % tela.texto_de("som_volume"))
		_ok(tela.passo("som_volume", -1) and tela.texto_de("som_volume") == "80%",
			"um passo para baixo devolve o volume a 80%%, escreveu %s" % tela.texto_de("som_volume"))
		# Esc fecha a tela e devolve a coluna: a prova aperta a tecla de verdade.
		var atalho := InputEventKey.new()
		atalho.keycode = KEY_ESCAPE
		atalho.pressed = true
		tela._input(atalho)
	hud.fechar_configuracoes()
	_ok(not hud.configuracoes_abertas(), "fechar a tela devolve o menu")
	_ok(hud.botao_do_menu_com_foco() == "Configurações",
		"e o foco volta para o item que abriu a tela, foi para %s" % hud.botao_do_menu_com_foco())
	hud.esconder_menu()
	_ok(not hud.menu_em_exibicao(), "esconder o menu fecha o painel")
	_ok(not hud.hud_escondido_pelo_menu(), "o HUD volta quando o menu fecha")
	_ok(hud.botao_do_menu_com_foco() == "", "com o menu fechado não fica botão com foco")


func _ler_fonte(caminho: String) -> String:
	var f := FileAccess.open(caminho, FileAccess.READ)
	if f == null:
		return ""
	return f.get_as_text()


func _ler_fonte_do_hud() -> String:
	# A HUD mora em cinco arquivos desde a fatia 6 do doc 96: a fachada (hud.gd) e as quatro
	# camadas (hud/faixa.gd, hud/cartao.gd, hud/telas.gd e hud/atalhos.gd). As provas de texto
	# abaixo valem para o HUD inteiro, então leem os cinco juntos.
	var partes := ["res://scripts/hud.gd", "res://scripts/hud/faixa.gd",
		"res://scripts/hud/cartao.gd", "res://scripts/hud/telas.gd",
		"res://scripts/hud/atalhos.gd"]
	var texto := ""
	for caminho in partes:
		texto += _ler_fonte(caminho) + "\n"
	return texto


func _conferir_teclas_da_barra() -> void:
	var hud_texto := _ler_fonte_do_hud()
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
	_ok(String(hud._btn_atacar.text).ends_with("A"),
		"o Atacar do cartão escreve a tecla A no rótulo: %s" % String(hud._btn_atacar.text))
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
		"pedido_configuracao": "menu",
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
	# A grade de ações é a tabela da simulação desenhada: o colono leva Fundar, Dormir e Remover;
	# o guerreiro leva Atacar, Fortificar, Dormir e Remover em duas fileiras; o trabalhador leva
	# Dormir e Remover e a ajuda diz o que ele ainda não tem. A prova passa pelo caminho da cena
	# (atualizar com a unidade de verdade), que é quem entrega o veredito de cada ação.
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
	var atacar: Button = hud._btn_atacar
	var parar: Button = hud._btn_parar
	var ajuda: Label = hud._lbl_unid_ajuda
	var cartao: Panel = hud._cartao_unidade
	var grade: float = hud.UNIDADE_LARGURA_DA_GRADE
	var passo: float = hud.UNIDADE_PASSO_DA_FILEIRA
	var respiro: float = hud.T.ESPACO_2
	var margem: float = hud.T.MARGEM_CARTAO

	# Colono: três ações numa fileira só. Ocupam a largura interna inteira, na ordem da tabela,
	# sem buraco no meio e sem botão mais largo que a coluna.
	hud.atualizar(jogo, colono)
	_ok(fundar.visible and not fundar.disabled,
		"com colono o Fundar entra na grade e fica habilitado")
	_ok(hud._btn_dormir.visible and hud._btn_desbandar.visible,
		"o colono também tem Dormir e Remover")
	_ok(not atacar.visible and not hud._btn_fortificar.visible and not hud._btn_explorar.visible,
		"o colono não ganha Atacar, Fortificar nem Explorar")
	_ok(not parar.visible, "colono sem rota não mostra o Parar")
	_ok(cartao.size.y == 150.0, "o cartão com uma fileira mede 150 px, mede %.0f" % cartao.size.y)
	_ok(is_equal_approx(ajuda.position.y, 122.0),
		"a ajuda fica abaixo da fileira de ações, em %.0f" % ajuda.position.y)
	_ok(is_equal_approx(fundar.position.x, margem) and is_equal_approx(fundar.position.y, 78.0),
		"o Fundar começa na margem do cartão, em %s" % str(fundar.position))
	_ok(is_equal_approx(grade * 3.0 + respiro * 2.0, hud.UNIDADE_INTERNA),
		"três colunas e dois respiros preenchem a largura interna: %.1f px em %.1f" % [
			grade * 3.0 + respiro * 2.0, float(hud.UNIDADE_INTERNA)])
	_ok(is_equal_approx(fundar.size.x, grade) and is_equal_approx(fundar.size.y, 36.0),
		"o botão tem a coluna da grade: %s" % str(fundar.size))
	_ok(is_equal_approx(hud._btn_dormir.position.x, margem + grade + respiro)
		and is_equal_approx(hud._btn_desbandar.position.x, margem + 2.0 * (grade + respiro)),
		"a fileira segue da esquerda para a direita na ordem da tabela: %.1f e %.1f" % [
			hud._btn_dormir.position.x, hud._btn_desbandar.position.x])
	var larguras := {}
	for nome in ["_btn_fundar", "_btn_dormir", "_btn_desbandar"]:
		var botao: Button = hud.get(nome)
		larguras[snappedf(botao.size.x, 0.1)] = true
	_ok(larguras.size() == 1, "as três ações do colono têm a mesma largura, medidas %s" % str(larguras.keys()))
	var fonte: Font = fundar.get_theme_font("font")
	var corpo := int(fundar.get_theme_font_size("font_size"))
	var texto_do_botao := fonte.get_string_size(String(fundar.text), HORIZONTAL_ALIGNMENT_LEFT, -1, corpo).x
	_ok(texto_do_botao <= fundar.size.x - 2.0 * 12.0,
		"o rótulo do Fundar cabe no respiro do botão: %.0f px de texto em %.0f px de folga" % [
			texto_do_botao, fundar.size.x - 2.0 * 12.0])
	_ok(corpo == hud.T.TEXTO_ACAO, "a ação usa a tipografia de ação, %d px" % corpo)
	_ok(is_equal_approx(fundar.position.y + fundar.size.y + respiro, ajuda.position.y),
		"a fileira e a ajuda guardam o respiro de 8 px entre si")
	_ok(hud._cartao_previa.get_parent() == cartao,
		"a prévia do combate mora dentro do cartão da unidade, e não num segundo cartão solto")
	_ok(is_equal_approx(hud._cartao_previa.position.x, 0.0)
			and is_equal_approx(hud._cartao_previa.position.y, hud.UNIDADE_PREVIA_Y)
			and is_equal_approx(hud._cartao_previa.size.x, hud.UNIDADE_LARGURA),
		"e ocupa a largura do cartão logo abaixo do detalhe: %s" % str(hud._cartao_previa.position))

	# Guerreiro: cinco ações, duas fileiras. O Fundar sai de vez porque não é colono; o Atacar
	# entra no primeiro slot apagado com o motivo escrito, o Promover entra apagado porque a peça
	# crua não tem XP de combate, e a segunda fileira só ocupa as colunas que têm ação.
	hud.atualizar(jogo, outro)
	_ok(not fundar.visible, "o Fundar do colono sai da grade de quem não é colono")
	_ok(atacar.visible and atacar.disabled,
		"guerreiro sem alvo ao alcance mostra o Atacar apagado")
	_ok(hud._btn_fortificar.visible and hud._btn_dormir.visible and hud._btn_desbandar.visible,
		"o guerreiro tem Fortificar, Dormir e Remover")
	_ok(hud._btn_promover.visible and hud._btn_promover.disabled,
		"o guerreiro sem XP de combate mostra o Promover apagado")
	_ok(not hud._btn_explorar.visible, "o guerreiro não ganha Explorar, que é de batedor e navio")
	_ok(String(ajuda.text).contains("Nenhum alvo"),
		"a ajuda escreve o motivo do Atacar: %s" % String(ajuda.text))
	_ok(cartao.size.y == 194.0, "com duas fileiras o cartão cresce para 194 px, mede %.0f" % cartao.size.y)
	_ok(is_equal_approx(ajuda.position.y, 122.0 + passo),
		"a ajuda desce uma fileira inteira, para %.0f" % ajuda.position.y)
	_ok(is_equal_approx(cartao.position.y + cartao.size.y, 900.0 - margem),
		"o cartão alto continua inteiro dentro da tela, base em %.0f" % (cartao.position.y + cartao.size.y))
	_ok(is_equal_approx(hud._btn_fortificar.position.x, margem + grade + respiro)
		and is_equal_approx(hud._btn_promover.position.x, margem + 2.0 * (grade + respiro)),
		"a primeira fileira do guerreiro é Atacar, Fortificar, Promover")
	_ok(is_equal_approx(hud._btn_dormir.position.x, margem)
		and is_equal_approx(hud._btn_dormir.position.y, 122.0),
		"a quarta ação abre a segunda fileira na margem, em %s" % str(hud._btn_dormir.position))
	var terceira_da_segunda := 0
	for nome in ["_btn_fundar", "_btn_atacar", "_btn_explorar", "_btn_fortificar", "_btn_promover", "_btn_dormir", "_btn_parar", "_btn_desbandar"]:
		var botao: Button = hud.get(nome)
		if botao.visible and is_equal_approx(botao.position.y, 122.0) and is_equal_approx(botao.position.x, margem + 2.0 * (grade + respiro)):
			terceira_da_segunda += 1
	_ok(terceira_da_segunda == 0, "a segunda fileira não deixa botão na coluna que não tem ação")

	# Trabalhador: Construir, Dormir e Remover. O Construir nasce apagado quando o terreno não
	# aceita obra, e o cartão avisa sem acusar o jogador: nota neutra de 13 px, texto secundário.
	var classe_civil := String(jogo.catalogo_unidades["trabalhador"]["classe"])
	var civil := {"id": 33, "tipo": "trabalhador", "nome": "Trabalhador 33", "vida": 20,
		"forca": 0, "movimentos": 1, "movimentos_max": 2, "casa": Vector2i(0, 0),
		"classe": classe_civil, "tem_rota": false, "pode_fundar": false,
		"motivo_do_fundar": "", "pode_atacar": false,
		"alvo_do_ataque": Vector2i(-1, -1), "motivo_do_ataque": ""}
	hud.mostrar_unidade(civil)
	_ok(hud._btn_melhorar.visible and hud._btn_dormir.visible and hud._btn_desbandar.visible,
		"o trabalhador fica com Construir, Dormir e Remover")
	_ok(hud._btn_melhorar.disabled,
		"sem veredito do terreno o Construir nasce apagado")
	_ok(not atacar.visible and not fundar.visible and not hud._btn_explorar.visible
		and not hud._btn_fortificar.visible and not parar.visible,
		"o trabalhador não ganha ação de classe nenhuma")
	_ok(not String(ajuda.text).contains("Melhoria de terreno"),
		"a ajuda do trabalhador não repete que a melhoria não existe: %s" % String(ajuda.text))
	_ok(ajuda.get_theme_color("font_color") == hud.SECUNDARIO,
		"a nota do trabalhador é texto secundário, não vermelho de recusa")
	_ok(ajuda.get_theme_font_size("font_size") == hud.T.TEXTO_NOTA,
		"a nota fica nos 13 px da nota, em %d" % ajuda.get_theme_font_size("font_size"))
	_ok(cartao.size.y == 150.0, "duas ações cabem numa fileira e o cartão fica em 150 px")
	_ok(not hud._lbl_unid_ajuda.text.contains("Só o colono"),
		"o cartão não acusa mais a condição de classe do colono")

	# Navio sem força: Explorar entra apagado com o motivo (não há escuro por perto), Dormir e
	# Remover ficam acesos. Marinha não fortifica e não tem Atacar sem força.
	var navio := civil.duplicate()
	navio["tipo"] = "trirreme"
	navio["classe"] = String(jogo.catalogo_unidades["trirreme"]["classe"])
	hud.mostrar_unidade(navio)
	_ok(hud._btn_explorar.visible and hud._btn_explorar.disabled,
		"o navio ganha Explorar apagado quando não há escuro alcançável")
	_ok(String(ajuda.text) == "Nada a revelar por perto",
		"o motivo do Explorar é escrito na ajuda: %s" % String(ajuda.text))
	_ok(not atacar.visible and not hud._btn_fortificar.visible,
		"o navio sem força não ataca e a marinha não fortifica")

	# Batedor: seis ações, a única unidade que enche duas fileiras inteiras, sem coluna vazia.
	var batedor := civil.duplicate()
	batedor["tipo"] = "batedor"
	batedor["classe"] = String(jogo.catalogo_unidades["batedor"]["classe"])
	batedor["forca"] = 5
	batedor["movimentos"] = 3
	batedor["tem_escuro"] = true
	hud.mostrar_unidade(batedor)
	_ok(atacar.visible and hud._btn_explorar.visible and hud._btn_fortificar.visible
		and hud._btn_promover.visible and hud._btn_dormir.visible and hud._btn_desbandar.visible,
		"o batedor tem as seis ações da tabela")
	_ok(not hud._btn_explorar.disabled,
		"com escuro alcançável o Explorar acende")
	_ok(cartao.size.y == 194.0, "seis ações também pedem as duas fileiras, em %.0f px" % cartao.size.y)
	_ok(is_equal_approx(hud._btn_promover.position.x, margem)
		and is_equal_approx(hud._btn_dormir.position.x, margem + grade + respiro)
		and is_equal_approx(hud._btn_desbandar.position.x, margem + 2.0 * (grade + respiro)),
		"as três últimas ações do batedor ocupam as três colunas da segunda fileira")

	# Colono com rota: o Parar entra na quarta posição, que é a ordem da tabela (a rota é lida
	# antes do Remover).
	hud.atualizar(jogo, colono)
	var com_rota: Dictionary = colono.duplicate()
	com_rota["tem_rota"] = true
	hud.mostrar_unidade(com_rota)
	_ok(parar.visible, "com rota o Parar entra na grade")
	_ok(is_equal_approx(parar.position.x, margem + 2.0 * (grade + respiro))
		and is_equal_approx(parar.position.y, 78.0),
		"o Parar fica na terceira coluna da primeira fileira, em %s" % str(parar.position))
	_ok(is_equal_approx(hud._btn_desbandar.position.x, margem)
		and is_equal_approx(hud._btn_desbandar.position.y, 122.0),
		"com quatro ações o Remover passa para a segunda fileira")
	_ok(cartao.size.y == 194.0, "com quatro ações o cartão cresce para 194 px, mede %.0f" % cartao.size.y)
	var estilo_fundar: StyleBox = fundar.get_theme_stylebox("normal")
	var estilo_parar: StyleBox = parar.get_theme_stylebox("normal")
	_ok(estilo_fundar is StyleBoxFlat and estilo_parar is StyleBoxFlat
		and (estilo_fundar as StyleBoxFlat).corner_radius_top_left == (estilo_parar as StyleBoxFlat).corner_radius_top_left,
		"as ações usam o mesmo raio de canto")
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

	# Ressalva 1 do dono ("muito verboso e muita informação condensada"): a fita deixou de
	# escrever atalho. As duas linhas acima continuam existindo como fonte medida, mas quem
	# mostra a lista é o cartão do F1, e é ele que as provas daqui para baixo medem.
	_ok(not bool(hud._lbl_dica.visible),
		"a fita não desenha a legenda de teclas: a dica ficou só como fonte medida")
	var cartao: Rect2 = hud.retangulo_do_cartao_de_atalhos()
	_ok(cartao.size.x > 0.0 and cartao.position.x >= 0.0 and cartao.position.y >= 0.0
			and cartao.end.x <= hud.largura_da_tela() and cartao.end.y <= hud.altura_da_tela(),
		"o cartão dos atalhos cabe na tela: %.0f x %.0f em %.0f,%.0f" % [
			cartao.size.x, cartao.size.y, cartao.position.x, cartao.position.y])
	var lista: Array = hud.atalhos_do_painel()
	_ok(lista.size() == 27, "o cartão lista os 27 atalhos, listou %d" % lista.size())
	var caixas: Array = hud.caixa_de_cada_atalho()
	var fora_do_cartao := 0
	for caixa in caixas:
		if not cartao.encloses(caixa):
			fora_do_cartao += 1
	_ok(caixas.size() == lista.size() and fora_do_cartao == 0,
		"cada uma das %d teclas do cartão cai dentro dele (fora=%d)" % [
			caixas.size(), fora_do_cartao])
	var teclas := {}
	var vazios := 0
	for item in lista:
		var tecla := String(item["tecla"])
		if tecla.is_empty() or String(item["acao"]).is_empty():
			vazios += 1
		teclas[tecla] = true
	_ok(vazios == 0 and teclas.size() == lista.size(),
		"todo atalho tem tecla e frase, sem tecla repetida (%d teclas distintas)" % teclas.size())
	# As 13 promessas da fita antiga continuam na lista: nenhuma tecla sumiu na troca. As setas e
	# o WASD entraram na frente 12 do doc 100, quando voltaram a mover a câmera.
	for promessa in ["Meio", "Direito", "Setas", "WASD", "I", "G", "T", "Esc", "F1", "D", "F2",
			"F5", "F9", "F10", "R"]:
		_ok(teclas.has(promessa), "o cartão dos atalhos ainda anuncia a tecla %s" % promessa)
	var antes_do_f1: bool = hud.legenda_em_exibicao()
	hud.alternar_legenda()
	var com_f1: bool = hud.legenda_em_exibicao()
	hud.alternar_legenda()
	_ok(not antes_do_f1 and com_f1 and not hud.legenda_em_exibicao(),
		"o F1 abre e fecha o cartão dos atalhos")
	_ok(hud.atalhos_em_exibicao() == hud.legenda_em_exibicao(),
		"o main e o HUD leem o mesmo estado do F1")


# --------------------------------------------------------------- busca dos atalhos (fatia 5)
#
# A busca do F1 nasce dormente: com os 27 atalhos de hoje o cartão é o de duas colunas que o dono
# aprovou, 672 x 454, sem campo. Do 31º atalho em diante o mesmo cartão ganha campo, contador e
# três colunas, e é esse estado que a prova mede, com uma lista sintética de 36. No fim o catálogo
# volta, para as provas seguintes medirem o cartão de verdade.
func _conferir_busca_dos_atalhos() -> void:
	var catalogo: Array = hud.atalhos_do_catalogo()
	_ok(catalogo.size() == 27, "o catalogo dos atalhos tem 27 itens, tem %d" % catalogo.size())
	_ok(not hud.busca_em_exibicao(),
		"com os 27 atalhos o cartao nao mostra campo de busca")
	var sem_busca: Rect2 = hud.retangulo_do_cartao_de_atalhos()
	_ok(int(sem_busca.size.x) == 672 and int(sem_busca.size.y) == 454,
		"sem busca o cartao mede 672 x 454, mediu %.0f x %.0f" % [
			sem_busca.size.x, sem_busca.size.y])

	# A fronteira da régua: 30 linhas ainda é o cartão sem campo, e a coluna da esquerda
	# (16 de mapa) chega à 16ª fileira; sem o cartão crescer, essa linha cairia 14 px abaixo
	# do fundo em 420 (454 agora). O catálogo tem 27, então esta prova monta a lista no limite
	# na mão.
	var trinta: Array = []
	for i in 30:
		trinta.append({"tecla": "F%d" % (i + 1), "acao": "Atalho de prova numero %d" % (i + 1)})
	hud.montar_atalhos(trinta)
	await process_frame
	var cartao_trinta: Rect2 = hud.retangulo_do_cartao_de_atalhos()
	var caixas_trinta: Array = hud.caixa_de_cada_atalho()
	var dentro_trinta := 0
	for caixa in caixas_trinta:
		if cartao_trinta.encloses(caixa):
			dentro_trinta += 1
	_ok(hud.atalhos_do_painel().size() == 30 and not hud.busca_em_exibicao(),
		"com 30 atalhos o cartao ainda nao mostra busca (linhas=%d)" % hud.atalhos_do_painel().size())
	_ok(int(cartao_trinta.size.x) == 672 and cartao_trinta.size.y > 420.0
			and cartao_trinta.end.y <= hud.altura_da_tela(),
		"com 30 linhas o cartao cresce para caber em vez de derramar (%.0f x %.0f)" % [
			cartao_trinta.size.x, cartao_trinta.size.y])
	_ok(caixas_trinta.size() == 30 and dentro_trinta == 30,
		"as 30 linhas caem dentro do cartao crescido (caixas=%d, dentro=%d)" % [
			caixas_trinta.size(), dentro_trinta])
	var trinta_e_um: Array = trinta.duplicate()
	trinta_e_um.append({"tecla": "F12", "acao": "Atalho de prova numero 31"})
	hud.montar_atalhos(trinta_e_um)
	await process_frame
	var cartao_trinta_e_um: Rect2 = hud.retangulo_do_cartao_de_atalhos()
	_ok(hud.busca_em_exibicao() and hud.atalhos_do_painel().size() == 31
			and int(cartao_trinta_e_um.size.x) == 980,
		"na 31a linha o modo busca entra e o cartao alarga para %.0f (linhas=%d)" % [
			cartao_trinta_e_um.size.x, hud.atalhos_do_painel().size()])

	var muitos: Array = []
	for item in catalogo:
		muitos.append(item.duplicate())
	for i in 9:
		muitos.append({"tecla": "F%d" % (i + 3), "acao": "Atalho de prova numero %d" % (i + 1)})
	hud.montar_atalhos(muitos)
	await process_frame
	var cartao: Rect2 = hud.retangulo_do_cartao_de_atalhos()
	_ok(hud.busca_em_exibicao() and hud.atalhos_do_painel().size() == 36,
		"com 36 atalhos o cartao abre a busca e lista os 36 (busca=%s, linhas=%d)" % [
			str(hud.busca_em_exibicao()), hud.atalhos_do_painel().size()])
	_ok(cartao.size.x > sem_busca.size.x and cartao.position.x >= 0.0
			and cartao.position.y >= 0.0 and cartao.end.x <= hud.largura_da_tela()
			and cartao.end.y <= hud.altura_da_tela(),
		"com busca o cartao alarga (%.0f x %.0f) e continua dentro da tela" % [
			cartao.size.x, cartao.size.y])
	var campo: Rect2 = hud.caixa_da_busca()
	_ok(campo.size.x >= 400.0 and cartao.encloses(campo),
		"o campo de busca tem largura de digitar e cabe no cartao (%.0f px)" % campo.size.x)

	var caixas: Array = hud.caixa_de_cada_atalho(true)
	var fora := 0
	var cruzam := 0
	for i in caixas.size():
		var caixa: Rect2 = caixas[i]
		if not cartao.encloses(caixa):
			fora += 1
		for j in range(i + 1, caixas.size()):
			if caixa.intersects(caixas[j]):
				cruzam += 1
	var visiveis: Array = hud.atalhos_visiveis()
	_ok(visiveis.size() == 36 and caixas.size() == 36 and fora == 0,
		"as 36 teclas aparecem e caem dentro do cartao (caixas=%d, fora=%d)" % [
			caixas.size(), fora])
	_ok(cruzam == 0, "as teclas nao se cruzam nas tres colunas (cruzamentos=%d)" % cruzam)
	# Em três colunas a frase não pode invadir a coluna do lado: o rótulo de cada linha termina
	# antes do fim da coluna em que a tecla dele começa.
	var longas := 0
	for linha in hud._linhas_atalhos:
		var rotulo: Label = linha["rotulo"]
		var caixa: Control = linha["caixa"]
		if rotulo == null or caixa == null or not bool(rotulo.visible):
			continue
		if rotulo.position.x + rotulo.size.x > caixa.position.x + hud.ATALHOS_COLUNA + 0.5:
			longas += 1
	_ok(longas == 0, "as frases do modo busca cabem na propria coluna (longas=%d)" % longas)
	_ok(hud.contador_da_busca() == "36 de 36",
		"o contador diz 36 de 36 sem filtro, disse %s" % hud.contador_da_busca())

	hud.buscar_atalhos("salva")
	await process_frame
	var por_frase: Array = hud.atalhos_visiveis()
	_ok(por_frase.size() == 1 and String(por_frase[0]["tecla"]) == "F5"
			and hud.contador_da_busca() == "1 de 36",
		"a busca por frase acha o F5 e conta 1 de 36 (achou=%d, contador=%s)" % [
			por_frase.size(), hud.contador_da_busca()])
	hud.buscar_atalhos("esc")
	await process_frame
	var por_tecla: Array = hud.atalhos_visiveis()
	_ok(por_tecla.size() == 1 and String(por_tecla[0]["acao"]).contains("Fecha"),
		"a busca pela tecla Esc acha a linha dela (achou=%d)" % por_tecla.size())
	hud.buscar_atalhos("cidade")
	await process_frame
	_ok(hud.atalhos_visiveis().size() == 3,
		"a busca por cidade acha as tres linhas de cidade (achou=%d)" % hud.atalhos_visiveis().size())
	hud.buscar_atalhos("promocao")
	await process_frame
	var sem_acento: Array = hud.atalhos_visiveis()
	_ok(sem_acento.size() == 1 and String(sem_acento[0]["tecla"]) == "V",
		"a busca sem acento acha Promocao da unidade pelo V (achou=%d)" % sem_acento.size())
	hud.buscar_atalhos("zzz")
	await process_frame
	_ok(hud.atalhos_visiveis().is_empty() and hud.mensagem_dos_atalhos() != ""
			and hud.contador_da_busca() == "0 de 36",
		"busca sem resultado mostra a frase propria e conta 0 de 36 (frase=%s, contador=%s)" % [
			hud.mensagem_dos_atalhos(), hud.contador_da_busca()])
	hud.buscar_atalhos("")
	await process_frame
	_ok(hud.atalhos_visiveis().size() == 36 and hud.mensagem_dos_atalhos() == "",
		"limpar a busca devolve os 36 atalhos e esconde a frase de vazio (visiveis=%d)" % [
			hud.atalhos_visiveis().size()])

	hud.montar_atalhos(catalogo)
	await process_frame
	var voltou: Rect2 = hud.retangulo_do_cartao_de_atalhos()
	_ok(hud.atalhos_visiveis().size() == 27 and not hud.busca_em_exibicao()
			and int(voltou.size.x) == 672 and int(voltou.size.y) == 454
			and hud.contador_da_busca() == "" and hud.mensagem_dos_atalhos() == "",
		"o catalogo de volta e o cartao de 27, sem busca e do mesmo tamanho (linhas=%d, %.0f x %.0f)" % [
			hud.atalhos_visiveis().size(), voltou.size.x, voltou.size.y])
	_ok(hud.caixa_de_cada_atalho().size() == 27 and hud.caixa_de_cada_atalho(true).size() == 27,
		"remontar o cartao apagou as 36 linhas antigas: sobraram %d caixas" % hud.caixa_de_cada_atalho().size())

	# Lista curta: a coluna da esquerda não pode pedir os 16 do catálogo se só há 5. O cartão
	# continua o de 672 x 420, com as cinco linhas e sem campo.
	var curta: Array = []
	for i in 5:
		curta.append({"tecla": "F%d" % (i + 1), "acao": "Atalho curto numero %d" % (i + 1)})
	hud.montar_atalhos(curta)
	await process_frame
	var cartao_curto: Rect2 = hud.retangulo_do_cartao_de_atalhos()
	_ok(hud.atalhos_do_painel().size() == 5 and hud.caixa_de_cada_atalho().size() == 5
			and not hud.busca_em_exibicao() and int(cartao_curto.size.x) == 672
			and int(cartao_curto.size.y) == 420,
		"lista curta de 5 desenha as 5 e nao estoura o indice das colunas (linhas=%d, %.0f x %.0f)" % [
			hud.atalhos_do_painel().size(), cartao_curto.size.x, cartao_curto.size.y])
	hud.montar_atalhos(catalogo)
	await process_frame


# ------------------------------------------------------------------ barra de cultura

func _conferir_barra_de_cultura() -> void:
	# A vitória por cultura lê o placar acumulado no modelo de 900. Se a barra mostrasse o
	# saldo, que a expansão de território gasta, o jogador veria o progresso andar para trás:
	# a barra tem que mostrar o placar contra a meta, e a meta tem que ser a mesma do módulo.
	_preparar()
	var jogo = JOGO.new()
	_ok(jogo.iniciar(20261201, 34, 24), "o jogo da partida de prova começou para a barra de cultura")
	jogo.modelo_de_vitoria = VITORIA.MODELO_CULTURA_900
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

	# No modelo de influência a barra troca a régua de 900 pelo par rival dominado contra
	# rival pedido, e o percentual de cada rival vai para a dica, que é onde ele cabe.
	var influente = JOGO.new()
	_ok(influente.iniciar(20261201, 34, 24), "o jogo do modelo de influência começou para a barra")
	_ok(influente.modelo_de_vitoria == VITORIA.MODELO_INFLUENCIA,
		"a partida nova prende o modelo de influência que está ligado no JSON")
	influente.jogadores[0]["cultura"] = 40
	influente.jogadores[0]["cultura_total"] = 140
	influente.jogadores[1]["cultura_total"] = 100
	hud.atualizar(influente, {})
	var barra_nova: String = hud.texto_da_cultura()
	var precisa: int = maxi(1, int(VITORIA.rivais_para_dominar(influente.estado_para_vitoria(), 0)))
	_ok(barra_nova.contains("0/%d" % precisa),
		"no modelo de influência a barra conta rival dominado sobre rival pedido, mostrou %s" % barra_nova)
	_ok(not barra_nova.contains("/%d" % meta),
		"e não mostra mais a régua de %d do modelo antigo, mostrou %s" % [meta, barra_nova])
	_ok(barra_nova.contains("+"), "a barra continua anunciando o ganho do turno, mostrou %s" % barra_nova)
	var dica: String = hud.dica_da_cultura()
	_ok(dica.contains("Influência"),
		"a dica da barra diz o percentual de influência sobre o rival, mostrou %s" % dica)
	_ok(dica.contains("Utopia"),
		"a dica da barra diz em que pé está a Utopia, mostrou %s" % dica)


# ------------------------------------------------------------------ faixa do topo

# A faixa do topo depois da fatia 1 do rework: uma linha só, era escrita por extenso, felicidade
# somada do império e nenhum rótulo comprido. As provas medem a tela, não a intenção: o texto que
# está na faixa, a ordem dos quatro números, o encaixe dentro dos 56 px da fita e a cor que o
# número infeliz assume.
func _conferir_faixa() -> void:
	_preparar()
	var jogo = JOGO.new()
	_ok(jogo.iniciar(20261201, 34, 24), "o jogo da partida de prova começou para a faixa do topo")
	# A partida nasce sem cidade: a prova funda a do colono para a faixa ter felicidade a somar
	# de verdade, e não um zero que passaria mesmo que a conta estivesse errada.
	var colono := -1
	for u in jogo.unidades:
		if String(u.tipo) == "colono" and int(u.dono) == 0:
			colono = int(u.id)
			break
	_ok(colono >= 0, "a partida de prova tem colono do dono para fundar cidade")
	if colono >= 0:
		var fundou: Dictionary = jogo.executar({"tipo": "fundar", "unidade": colono, "jogador": 0})
		_ok(bool(fundou.get("ok", false)), "a cidade do dono foi fundada para a prova da faixa")
	hud.atualizar(jogo, {})
	var barra: Rect2 = hud.retangulo_da_barra()
	_ok(is_equal_approx(barra.size.y, 56.0), "a faixa continua com 56 px de altura, mediu %.1f" % barra.size.y)

	# A era: o nome que o modelo dá, em caixa alta na faixa. Se a faixa inventasse um nome
	# próprio, o jogador leria "Idade Média" na fita e "Medieval" na tela de tecnologia.
	var era_do_modelo: String = Tecnologias.nome_da_era(jogo.era_do_dono(0))
	_ok(era_do_modelo != "", "o modelo responde o nome da era do dono, veio vazio")
	_ok(hud.texto_da_era() == era_do_modelo.to_upper(),
		"a faixa escreve a era do modelo em caixa alta, mostrou '%s'" % hud.texto_da_era())

	# Os quatro números, na ordem que o jogador lê: ouro, ciência, cultura, felicidade.
	var caixas: Array = hud.caixas_da_faixa()
	_ok(caixas.size() == 4, "a faixa tem quatro números, tem %d" % caixas.size())
	if caixas.size() == 4:
		var ordem_ok := true
		var dentro_ok := true
		var sem_sobreposicao := true
		for i in caixas.size():
			var caixa: Dictionary = caixas[i]
			if i > 0:
				var antes: Dictionary = caixas[i - 1]
				if float(caixa["icone"].position.x) <= float(antes["valor"].position.x):
					ordem_ok = false
				if float(antes["extra_caixa"].end.x) > float(caixa["icone"].position.x):
					sem_sobreposicao = false
			for chave in ["icone", "valor", "extra_caixa"]:
				# Extra vazio não tem largura para medir: ele existe na faixa, mas o texto ""
				# não é um dado que o jogador lê, então não entra na conta de encaixe.
				if chave == "extra_caixa" and String(caixa["extra"]) == "":
					continue
				var r: Rect2 = caixa[chave]
				if r.size.x <= 0.0:
					dentro_ok = false
					continue
				if r.position.x < barra.position.x - 1.0 or r.end.x > barra.end.x + 1.0:
					dentro_ok = false
				if r.position.y < barra.position.y - 1.0 or r.end.y > barra.end.y + 1.0:
					dentro_ok = false
		_ok(ordem_ok, "os números estão na ordem ouro, ciência, cultura, felicidade")
		_ok(dentro_ok, "todo glifo, número e conta da faixa cabe dentro dos 56 px da fita")
		_ok(sem_sobreposicao, "nenhum número invade o grupo seguinte da faixa")

		# A ordem só vale se for a ordem dos assuntos: o ouro abre a faixa e a felicidade fecha.
		_ok(float(caixas[0]["icone"].position.x) < float(caixas[3]["icone"].position.x),
			"o ouro abre a faixa e a felicidade fecha")

		# Felicidade: a faixa soma o que o modelo soma para as cidades do dono.
		var soma := 0
		for c in jogo.cidades:
			if int(c.get("dono", -1)) == 0:
				soma += int(jogo.felicidade_da_cidade(int(c.id)))
		_ok(String(caixas[3]["texto"]) == str(soma),
			"a faixa mostra a soma da felicidade das cidades (%d), mostrou %s" % [soma, caixas[3]["texto"]])

		# Cidade infeliz muda a cor e o extra: é o único número da faixa que fica vermelho por
		# conteúdo, e não por dívida.
		if jogo.cidades.size() > 0:
			for c in jogo.cidades:
				if int(c.get("dono", -1)) == 0:
					c["populacao"] = 60
					break
			hud.atualizar(jogo, {})
			var depois: Array = hud.caixas_da_faixa()
			var feliz: Dictionary = depois[3]
			var cor_infeliz: Color = feliz["cor"]
			_ok(cor_infeliz == hud.VERMELHO,
				"com cidade infeliz o número da felicidade fica vermelho, cor %s" % [str(cor_infeliz)])
			_ok(String(feliz["extra"]).contains("infeliz"),
				"com cidade infeliz o extra da faixa conta quantas são, mostrou '%s'" % [String(feliz["extra"])])

	# A faixa não repete o que tem cartão próprio: cidades e pesquisa saíram na fatia 1.
	var textos := []
	for caixa in caixas:
		textos.append(String(caixa["texto"]))
	_ok(not textos.has("CIDADES") and not textos.has("PESQUISA"),
		"a faixa não repete a legenda de cidades nem a de pesquisa, mostrou %s" % ", ".join(textos))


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


func _conferir_cartao_de_pesquisa() -> void:
	# P4 de 05/12/2026: o estado vazio do cartão dizia a mesma coisa cinco vezes (legenda,
	# "nenhuma pesquisa escolhida", "aperte T para escolher", um trilho de 328 px em 0% e o
	# botão). A prova conta as linhas visíveis de verdade e mede o medidor escondido, em vez
	# de acreditar no texto do código.
	_preparar()
	var jogo = JOGO.new()
	_ok(jogo.iniciar(20261206, 34, 24), "o jogo da partida de prova começou para o cartão de pesquisa")
	hud.atualizar(jogo, {})
	var cartao: Node = hud._lbl_pesq_nome.get_parent()
	# A legenda "PESQUISA" fica: ela nomeia o cartão e não é linha de estado. O que a prova
	# conta são as linhas de estado e as ações, que é o que o jogador lê para decidir.
	_ok(hud._lbl_pesq_rotulo.text == "PESQUISA",
		"a legenda do cartão continua nomeando o bloco: %s" % hud._lbl_pesq_rotulo.text)
	var linhas: Array = []
	for no in cartao.get_children():
		if no is Label and no != hud._lbl_pesq_rotulo and (no as Label).visible \
				and not String((no as Label).text).is_empty():
			linhas.append(String((no as Label).text))
	_ok(linhas.size() == 2, "o cartão vazio fala em duas linhas de estado, veio: %s" % str(linhas))
	_ok(hud._lbl_pesq_nome.text == "Nenhuma pesquisa escolhida",
		"a primeira linha diz o estado: %s" % hud._lbl_pesq_nome.text)
	_ok(hud._lbl_pesq_valor.text == "Sem pesquisa, a ciência não se acumula.",
		"a segunda linha diz o preço de não decidir: %s" % hud._lbl_pesq_valor.text)
	_ok(not linhas.has("Aperte T para escolher"),
		"e a linha que repetia o botão saiu de vez: %s" % str(linhas))
	var acoes: Array = []
	for no in cartao.get_children():
		if no is Button and (no as Button).visible:
			acoes.append(String((no as Button).text))
	_ok(acoes.size() == 1, "o cartão vazio oferece uma ação só, veio: %s" % str(acoes))
	_ok(not hud._trilho_pesquisa.visible,
		"sem pesquisa escolhida o trilho do medidor some, em vez de ficar vazio na tela")
	_ok(not hud._barra_pesquisa.visible, "e o preenchimento do medidor some junto")

	# Com pesquisa em andamento o medidor volta, com o trilho e a conta no texto: o medidor
	# sumido é do estado vazio, não de todos os estados.
	var disponiveis: Array = jogo.tecnologias_disponiveis(0)
	_ok(disponiveis.size() > 0, "a partida de prova nasce com tecnologia para pesquisar")
	if disponiveis.size() > 0:
		var alvo := String(disponiveis[0])
		var escolha: Dictionary = jogo.executar({"tipo": "pesquisar", "jogador": 0, "tecnologia": alvo})
		_ok(bool(escolha.get("ok", false)), "a ordem de pesquisar passa na simulação: %s" % str(escolha))
		hud.atualizar(jogo, {})
		_ok(hud._trilho_pesquisa.visible, "com pesquisa escolhida o trilho volta")
		_ok(hud._barra_pesquisa.visible, "e o preenchimento do medidor volta com ele")
		_ok(hud._lbl_pesq_valor.text.contains("/"),
			"e a linha passa a mostrar a conta de acumulado por custo: %s" % hud._lbl_pesq_valor.text)


func _conferir_arvore_sob_o_ponteiro() -> void:
	# Item do juiz: passar o ponteiro num nó da árvore trocava o fundo da caixa pelo fundo de
	# controle, e o âmbar do custo caía para 1,81:1 e o verde da concluída para 1,97:1. A prova
	# mede a caixa de verdade do grafo, no estado de repouso e sob o ponteiro, nos três grupos.
	_preparar()
	var fluxo = hud._fluxo_tec
	_ok(fluxo != null, "o grafo da árvore de tecnologia existe para a prova do ponteiro")
	if fluxo == null:
		return
	var dados := {
		"ciencia": 3,
		"disponiveis": ["alvo"],
		"eras": [{"nome": "Antiguidade", "tecnologias": [
			{"id": "raiz", "nome": "Raiz", "estado": "concluida", "custo": 10, "turnos": 0},
			{"id": "alvo", "nome": "Alvo", "estado": "disponivel", "custo": 20, "turnos": 7},
			{"id": "futuro", "nome": "Futuro", "estado": "bloqueada", "custo": 40,
				"turnos": 14, "motivo": "Requer Alvo"},
		]}],
	}
	var catalogo := {"alvo": {"requer": ["raiz"]}, "futuro": {"requer": ["alvo"]}}
	fluxo.definir_tecnologias(dados, catalogo)
	_ok(fluxo.total_de_nos() == 3, "o grafo da prova montou os três nós: %d" % fluxo.total_de_nos())
	for estado in ["concluida", "disponivel", "bloqueada"]:
		var repouso: StyleBoxFlat = fluxo._caixa(estado, false)
		var aceso: StyleBoxFlat = fluxo._caixa(estado, true)
		var fundo: Color = repouso.bg_color
		_ok(aceso.bg_color == fundo,
			"o ponteiro não mexe no fundo do nó %s: repouso %s, aceso %s" % [
				estado, fundo.to_html(false), aceso.bg_color.to_html(false)])
		_ok(aceso.border_color != repouso.border_color,
			"o ponteiro muda a cor da borda do nó %s: %s para %s" % [
				estado, repouso.border_color.to_html(false), aceso.border_color.to_html(false)])
		# A borda acesa é a do estado um degrau mais escura, não a tinta de texto: em tinta o
		# nó disponível perdia o âmbar e ficava igual ao nó com o anel de foco.
		if estado == "bloqueada":
			_ok(aceso.border_color == T.TEXTO,
				"o nó bloqueado acende na tinta, porque a borda fraca não chega a 3:1")
		else:
			_ok(aceso.border_color != T.TEXTO,
				"o nó %s aceso guarda a cor do estado em vez de virar tinta" % estado)
		_ok(aceso.border_width_top > repouso.border_width_top,
			"e a borda acesa do nó %s engorda de %d para %d px" % [
				estado, repouso.border_width_top, aceso.border_width_top])
		var contraste := _contraste(_sobre(aceso.border_color, fundo), fundo)
		_ok(contraste >= CONTRASTE_GRAFICO,
			"a borda acesa do nó %s mede %.2f:1 contra o fundo, piso %.1f" % [
				estado, contraste, CONTRASTE_GRAFICO])
	# O nó bloqueado é o único com borda fraca: os textos dele sobre o fundo do cartão têm de
	# continuar legíveis, então o piso é o de texto, não o de gráfico.
	for par in [
		[T.TEXTO, "TEXTO"], [T.TEXTO_SECUNDARIO, "TEXTO_SECUNDARIO"],
		[T.AMBAR, "AMBAR"], [T.VERDE, "VERDE"], [T.FRACO, "FRACO"],
	]:
		var cor: Color = par[0]
		var sobre_o_cartao := _contraste(_sobre(cor, T.CARTAO), T.CARTAO)
		_ok(sobre_o_cartao >= CONTRASTE_TEXTO,
			"o nó aceso mantém %s em %.2f:1 sobre o cartão" % [par[1], sobre_o_cartao])
	# A aresta que chega a um nó bloqueado é a futura, e ela tem de ser vista como linha.
	var futura := _sobre(Color(T.AMBAR, fluxo.ALFA_DA_ARESTA_FUTURA), T.CARTAO)
	var contraste_futura := _contraste(futura, T.CARTAO)
	_ok(contraste_futura >= CONTRASTE_GRAFICO,
		"a aresta futura mede %.2f:1 sobre o cartão, piso %.1f" % [
			contraste_futura, CONTRASTE_GRAFICO])
	_ok(fluxo.ALFA_DA_ARESTA_FUTURA > T.APAGADO,
		"o alfa da aresta futura é maior que o alfa de recuo dos tokens: %.2f contra %.2f" % [
			fluxo.ALFA_DA_ARESTA_FUTURA, T.APAGADO])
	hud.esconder_tecnologia()


func _conferir_custo_da_previa() -> void:
	# O cartão da prévia do ataque passou a escrever o preço em movimento. A prova usa o cartão
	# de verdade do HUD, com o dicionário que a simulação entrega, e mede o texto e o contraste
	# da linha nova contra o fundo do cartão.
	_preparar()
	var cartao: Control = hud._cartao_previa
	_ok(cartao != null, "o cartão da prévia existe para a prova do custo")
	if cartao == null:
		return
	# A prévia acompanha o cartão da unidade: sem unidade no cartão ela não aparece, então a
	# prova monta o cartão antes, como o main faz a cada atualização do HUD.
	hud.mostrar_unidade({"id": 12, "nome": "Legião", "vida": 70, "forca": 6,
		"movimentos": 1, "movimentos_max": 3, "tem_rota": false})
	hud.mostrar_previsao({
		"ok": true, "motivo": "", "dano_no_alvo": 34, "dano_no_atacante": 12,
		"mata": false, "movimentos": 2, "custo": 2,
	})
	_ok(cartao.visible, "a prévia aceita abre o cartão")
	_ok(String(hud._lbl_prev_custo.text) == "Custa 2 de 2 movimentos",
		"a prévia escreve o preço do ataque: '%s'" % String(hud._lbl_prev_custo.text))
	_ok(hud._lbl_prev_custo.visible, "a linha do custo aparece junto com os números")
	var cor_do_custo: Color = hud._lbl_prev_custo.get_theme_color("font_color")
	var contraste := _contraste(_sobre(cor_do_custo, T.CARTAO), T.CARTAO)
	_ok(contraste >= CONTRASTE_TEXTO,
		"a linha do custo mede %.2f:1 sobre o cartão, piso %.1f" % [contraste, CONTRASTE_TEXTO])
	# Um movimento só: o texto continua dizendo quantos são, sem inventar plural trocado.
	hud.mostrar_previsao({
		"ok": true, "motivo": "", "dano_no_alvo": 34, "dano_no_atacante": 12,
		"mata": false, "movimentos": 1, "custo": 1,
	})
	_ok(String(hud._lbl_prev_custo.text) == "Custa 1 de 1 movimento",
		"com um movimento o texto vai para o singular: '%s'" % String(hud._lbl_prev_custo.text))
	# Recusada por falta de movimento: o motivo ocupa o cartão e a linha do custo sai.
	hud.mostrar_previsao({"ok": false, "motivo": "sem movimento", "movimentos": 0, "custo": 0})
	_ok(hud._lbl_prev_motivo.visible and String(hud._lbl_prev_motivo.text) == "Sem movimento neste turno",
		"a prévia sem movimento escreve o motivo traduzido: '%s'" % String(hud._lbl_prev_motivo.text))
	_ok(not hud._lbl_prev_custo.visible and String(hud._lbl_prev_custo.text) == "",
		"a prévia recusada não deixa preço escrito no cartão")
	hud.esconder_previsao()


func _conferir_limite_do_turno() -> void:
	# A placa do turno passou a dizer contra o que o jogador corre. A prova usa a partida de
	# verdade, lê o número e o teto da placa e mede o encaixe dos dois dentro da placa, no
	# pior caso (o turno do teto, com três dígitos).
	var jogo = JOGO.new()
	_ok(jogo.iniciar(20261206, 34, 24), "a partida da prova do limite de turnos começou")
	hud.atualizar(jogo, {})
	_ok(String(hud._lbl_turno.text) == str(int(jogo.turno)),
		"a placa escreve o turno da simulação: '%s'" % String(hud._lbl_turno.text))
	_ok(String(hud._lbl_turno_limite.text) == "/%d" % int(JOGO.TURNO_LIMITE),
		"a placa escreve o teto da partida: '%s'" % String(hud._lbl_turno_limite.text))
	var largura_do_numero: float = hud._largura_do_texto(hud._lbl_turno)
	_ok(hud._lbl_turno_limite.position.x >= hud._lbl_turno.position.x + largura_do_numero,
		"o sufixo começa depois do número: %.0f px contra %.0f px de número" % [
			hud._lbl_turno_limite.position.x, hud._lbl_turno.position.x + largura_do_numero])
	jogo.turno = JOGO.TURNO_LIMITE
	hud.atualizar(jogo, {})
	var fim: float = hud._lbl_turno_limite.position.x + hud._largura_do_texto(hud._lbl_turno_limite)
	_ok(fim <= hud.BARRA_PLACA,
		"no turno do teto o sufixo termina em %.0f px, dentro dos %.0f px da placa" % [
			fim, hud.BARRA_PLACA])
	# O contraste é medido no fundo real da placa, não no palpite de quem escreveu.
	var fundo: Color = _fundo_da_arvore(hud._lbl_turno_limite)
	var cor: Color = hud._lbl_turno_limite.get_theme_color("font_color")
	var c := _contraste(_sobre(cor, fundo), fundo)
	_ok(c >= CONTRASTE_TEXTO, "o teto do turno mede %.2f:1 sobre a placa, piso %.1f" % [c, CONTRASTE_TEXTO])


func _conferir_aviso_no_botao_do_turno() -> void:
	# O botão do turno gasta o turno inteiro, então ele diz antes do clique quantas unidades
	# do jogador ainda podem agir. A prova mede o texto na fonte de ação contra o espaço
	# que o botão reserva: nos 280 px de largura do botão, o corpo de 14 px fica com 238 px
	# de área de texto, porque 32 px são da seta à esquerda e 10 px do recheio da direita.
	hud.mostrar_pendentes(0)
	_ok(hud.texto_do_turno() == "Próximo turno  N",
		"sem unidade pendente o botão diz só a ação: '%s'" % hud.texto_do_turno())
	hud.mostrar_pendentes(2)
	var com_pendentes: String = String(hud.texto_do_turno())
	_ok(com_pendentes == "2 podem agir  ·  Próximo turno  N",
		"com duas unidades o botão avisa antes do clique: '%s'" % com_pendentes)
	_ok(hud.texto_do_turno().contains("N"),
		"o aviso não engole a tecla do atalho: '%s'" % com_pendentes)
	var fonte: Font = hud._btn_turno.get_theme_font("font")
	var px: int = hud._btn_turno.get_theme_font_size("font_size")
	if fonte == null or fonte == ThemeDB.fallback_font:
		fonte = TEMA.fonte_para(px)
	var medida: float = fonte.get_string_size(com_pendentes, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var roupa := hud._btn_turno.get_theme_stylebox("normal") as StyleBoxFlat
	var livre: float = hud._btn_turno.offset_right - hud._btn_turno.offset_left - roupa.content_margin_left - roupa.content_margin_right
	_ok(medida <= livre, "o rótulo com aviso mede %.0f px e cabe nos %.0f px do botão" % [medida, livre])
	# Cancelar o "Virar mesmo?" devolve o rótulo com o mesmo aviso, não o texto antigo.
	hud.armar_turno(2)
	_ok(hud.texto_do_turno().begins_with("Virar mesmo?"),
		"armado, o botão pede confirmação: '%s'" % hud.texto_do_turno())
	hud.desarmar_turno()
	_ok(hud.texto_do_turno() == com_pendentes,
		"desarmar devolve o aviso com as duas unidades: '%s'" % hud.texto_do_turno())
	var cor: Color = hud._btn_turno.get_theme_color("font_color")
	var fundo: Color = roupa.bg_color
	var c := _contraste(_sobre(cor, fundo), fundo)
	_ok(c >= CONTRASTE_TEXTO, "o rótulo do turno mede %.2f:1 sobre o âmbar, piso %.1f" % [c, CONTRASTE_TEXTO])
	hud.mostrar_pendentes(0)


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


func _conferir_aviso_que_leva_ao_lugar() -> void:
	# Ressalva 7 do dono: o aviso dizia o que aconteceu e não onde, e o jogador tinha de caçar o
	# lugar no mapa. O cartão passa a guardar a casa do evento, e o clique esquerdo pede a câmera
	# lá. A prova mede o sinal que sai, o cartão que fica, o aviso sem casa que não pede nada e o
	# clique direito, que continua sendo o de fechar.
	var pilha: VBoxContainer = hud._pilha_avisos
	_ok(pilha != null, "o HUD tem a pilha de avisos para a prova do aviso com lugar")
	if pilha == null:
		return
	_limpar_avisos(pilha)
	var recebidos := []
	hud.pedido_centro.connect(func(posicao: Vector2) -> void: recebidos.append(posicao))
	var casa := Vector2i(4, 7)
	hud.avisar_em("Combate perto da capital", casa)
	var cartao := pilha.get_child(0) as PanelContainer
	_ok(cartao != null and cartao.has_meta("casa") and Vector2i(cartao.get_meta("casa")) == casa,
		"o aviso nascido com casa guarda o lugar no cartão")
	_ok(cartao != null and cartao.mouse_default_cursor_shape == Control.CURSOR_POINTING_HAND,
		"o cartão com lugar muda o cursor, senão ninguém descobre que dá para clicar")
	var clique := InputEventMouseButton.new()
	clique.button_index = MOUSE_BUTTON_LEFT
	clique.pressed = true
	if cartao != null:
		cartao.gui_input.emit(clique)
	_ok(recebidos.size() == 1 and recebidos[0] == Vector2(casa),
		"o clique esquerdo pede a câmera na casa do aviso, veio %s" % str(recebidos))
	_ok(pilha.get_child_count() == 1 and cartao != null and cartao.get_parent() == pilha,
		"o clique que leva ao lugar não fecha o cartão")
	hud.avisar("Pesquisa concluída")
	var sem_lugar := pilha.get_child(pilha.get_child_count() - 1) as PanelContainer
	_ok(sem_lugar != null and not sem_lugar.has_meta("casa"),
		"aviso sem lugar no mapa continua sendo só texto")
	var antes := recebidos.size()
	if sem_lugar != null:
		sem_lugar.gui_input.emit(clique)
	_ok(recebidos.size() == antes,
		"clique esquerdo em aviso sem lugar não pede câmera nenhuma")
	var clique_direito := InputEventMouseButton.new()
	clique_direito.button_index = MOUSE_BUTTON_RIGHT
	clique_direito.pressed = true
	if cartao != null:
		cartao.gui_input.emit(clique_direito)
	_ok(recebidos.size() == antes and cartao != null and cartao.get_parent() == null,
		"clique direito continua tirando o cartão, sem mexer na câmera")
	_limpar_avisos(pilha)


# ------------------------------------------------------------------ um cartão por vez

# Fatia 2 da nota 96. O defeito medido: o cartão da unidade e a prévia do combate apareciam juntos,
# um em 16 e o outro em 412, e o painel da cidade abria por cima dos dois. A regra é um cartão por
# vez, com o painel de leitura na frente: abrir cidade ou casa fecha o cartão do momento, fechar
# devolve o cartão da unidade que estava selecionada, e a prévia vira uma faixa com o mesmo pé do
# cartão, ao lado dele, em vez de nascer solta no mapa ou de esconder os botões. A prova mede o
# pixel do canto e a contagem de cartões a vista.
func _conferir_um_cartao_por_vez() -> void:
	var unidade := {"id": 12, "nome": "Legião", "vida": 70, "forca": 6,
		"movimentos": 1, "movimentos_max": 3, "tem_rota": false}
	var cidade := {"id": 7, "nome": "Roma", "pop": 3, "producao": 4, "producao_base": 4,
		"felicidade": 1, "faixa_felicidade": "contente", "multiplicador_producao": 1.0,
		"opcoes": []}
	var previa := {"ok": true, "motivo": "", "dano_no_alvo": 34, "dano_no_atacante": 12,
		"mata": false, "movimentos": 2, "custo": 2}
	var casa := {"existe": true, "alvo": Vector2i(4, 4), "terreno": "planicie",
		"rendimento": {"comida": 2}, "cidade_nome": "Roma", "cidade": 7, "dono": 0,
		"dono_nome": "Brasil"}
	var pe: float = HUD.UNIDADE_Y + HUD.UNIDADE_ALTURA

	hud.mostrar_unidade(unidade)
	_ok(hud.cartao_em_exibicao() == "unidade" and hud._cartao_unidade.visible,
		"com uma unidade selecionada o cartao dela e o cartao do momento: %s"
			% hud.cartao_em_exibicao())

	# 1) A prévia do combate não é um segundo cartão: é uma faixa dentro do cartão da unidade,
	# entre o detalhe e a grade de ações. O cartão cresce para cima e os botões continuam
	# visíveis e clicáveis abaixo da prévia, porque ela fica aberta enquanto o jogador pensa no
	# ataque e os botões são o que ele usa depois de ler o número.
	var cartao_antes: Rect2 = hud._cartao_unidade.get_global_rect()
	hud.mostrar_previsao(previa)
	var cartao: Rect2 = hud._cartao_unidade.get_global_rect()
	var faixa: Rect2 = hud._cartao_previa.get_global_rect()
	_ok(hud.cartao_em_exibicao() == "previa", "com a previa na tela o cartao do momento e a previa")
	_ok(hud._cartao_previa.visible and hud._cartao_unidade.visible,
		"a previa aparece dentro do cartao da unidade, e nao no lugar dele")
	_ok(is_equal_approx(faixa.position.x, cartao.position.x)
			and is_equal_approx(faixa.size.x, HUD.UNIDADE_LARGURA),
		"a faixa da previa ocupa a mesma coluna do cartao, em %.0f com %.0f px"
			% [faixa.position.x, faixa.size.x])
	_ok(faixa.position.y >= cartao.position.y
			and faixa.position.y + faixa.size.y <= cartao.position.y + cartao.size.y,
		"e fica inteira dentro do cartao: faixa de %.0f a %.0f, cartao de %.0f a %.0f"
			% [faixa.position.y, faixa.position.y + faixa.size.y,
				cartao.position.y, cartao.position.y + cartao.size.y])
	_ok(is_equal_approx(cartao.position.x, 1600.0 - 16.0 - HUD.UNIDADE_LARGURA)
			and is_equal_approx(cartao.position.x + cartao.size.x, 1600.0 - 16.0),
		"o cartao unico fica no canto inferior direito, de %.0f a %.0f"
			% [cartao.position.x, cartao.position.x + cartao.size.x])
	_ok(is_equal_approx(cartao.position.y + cartao.size.y, pe),
		"com a previa o pe do cartao nao sai do canto: base em %.0f, esperada em %.0f"
			% [cartao.position.y + cartao.size.y, pe])
	_ok(is_equal_approx(cartao_antes.position.y - cartao.position.y,
			HUD.UNIDADE_PREVIA_ALTURA + HUD.UNIDADE_PREVIA_VAO)
			and is_equal_approx(cartao.size.y - cartao_antes.size.y,
				HUD.UNIDADE_PREVIA_ALTURA + HUD.UNIDADE_PREVIA_VAO),
		"o cartao cresce para cima o tamanho exato da faixa: %.0f px" % (cartao.size.y - cartao_antes.size.y))
	# Nenhum botão visível pode ficar debaixo da prévia: o primeiro deles começa depois do fim
	# da faixa, e todos continuam visíveis enquanto ela é lida.
	var primeiro_botao := 9999.0
	var botoes_visiveis := 0
	for nome in ["_btn_fundar", "_btn_atacar", "_btn_explorar", "_btn_fortificar", "_btn_promover",
			"_btn_dormir", "_btn_parar", "_btn_desbandar", "_btn_melhorar"]:
		var botao: Button = hud.get(nome)
		if botao.visible:
			botoes_visiveis += 1
			primeiro_botao = minf(primeiro_botao, botao.position.y)
	_ok(botoes_visiveis > 0 and primeiro_botao >= faixa.position.y - cartao.position.y + faixa.size.y,
		"os %d botoes visiveis ficam todos abaixo da previa: primeiro em %.0f, faixa termina em %.0f"
			% [botoes_visiveis, primeiro_botao, faixa.position.y - cartao.position.y + faixa.size.y])

	# 2) Fechar a prévia tira a faixa e deixa o cartão onde estava, e não um vão vazio.
	hud.esconder_previsao()
	_ok(hud.cartao_em_exibicao() == "unidade" and hud._cartao_unidade.visible,
		"ao sair da previa o cartao da unidade continua no lugar")
	_ok(not hud._cartao_previa.visible, "e a faixa da previa sai de cena")
	var cartao_fechado: Rect2 = hud._cartao_unidade.get_global_rect()
	_ok(is_equal_approx(cartao_fechado.size.y, cartao_antes.size.y)
			and is_equal_approx(cartao_fechado.position.y, cartao_antes.position.y),
		"e o cartao encolhe de volta para a altura de antes, %.0f px" % cartao_fechado.size.y)

	# 3) O painel da cidade é leitura, então ele ganha a vez: o cartão da unidade sai.
	hud.mostrar_cidade(cidade)
	_ok(hud.cartao_em_exibicao() == "cidade" and hud._painel_cidade.visible,
		"com a cidade aberta o cartao do momento e o painel da cidade")
	_ok(not hud._cartao_unidade.visible and not hud._cartao_previa.visible,
		"o painel da cidade abre sem cartao de unidade e sem previa a vista")
	hud.mostrar_previsao(previa)
	_ok(hud.cartao_em_exibicao() == "cidade" and not hud._cartao_previa.visible,
		"com a cidade aberta a previa nao rouba a vez do painel: o cartao do momento continua cidade")

	# 4) Fechar a cidade devolve o cartão da unidade, com a mesma unidade guardada: quem manda no
	# cartão é a simulação, e zerar o id aqui deixaria o main com uma peça selecionada e sem cartão.
	hud.esconder_cidade()
	_ok(hud.cartao_em_exibicao() == "unidade" and hud._cartao_unidade.visible,
		"ao fechar a cidade o cartao da unidade volta")
	_ok(hud._unidade_em_exibicao == 12,
		"e a unidade guardada continua a mesma, id %d" % hud._unidade_em_exibicao)

	# 5) A mesma regra para a casa: ela fecha a prévia e devolve o cartão quando sai.
	hud.mostrar_previsao(previa)
	hud.mostrar_casa(casa)
	_ok(hud.cartao_em_exibicao() == "casa" and hud._painel_casa.visible,
		"com a casa aberta o cartao do momento e a casa")
	_ok(not hud._cartao_previa.visible and not hud._cartao_unidade.visible,
		"e a previa que estava na tela sai junto, sem cartao nenhum atras do painel")
	hud.esconder_casa()
	_ok(hud.cartao_em_exibicao() == "previa" and hud._cartao_unidade.visible
			and hud._cartao_previa.visible,
		"ao fechar a casa voltam o cartao da unidade e a faixa da previa que estava na tela")
	_ok(is_equal_approx(hud._cartao_unidade.position.x, HUD.UNIDADE_X)
			and is_equal_approx(hud._cartao_unidade.position.y + hud._cartao_unidade.size.y, pe),
		"e volta no mesmo canto: esquerda em %.0f e pe em %.0f" % [hud._cartao_unidade.position.x,
			hud._cartao_unidade.position.y + hud._cartao_unidade.size.y])

	# 6) O main chama mostrar_unidade a cada atualização do HUD, com a casa aberta inclusive. Esse
	# chamado não pode furar a regra e desenhar um segundo cartão por cima do painel de leitura.
	hud.mostrar_casa(casa)
	hud.mostrar_unidade(unidade)
	_ok(hud.cartao_em_exibicao() == "casa" and not hud._cartao_unidade.visible,
		"mostrar_unidade com a casa aberta nao poe um segundo cartao na tela")
	hud.esconder_casa()
	hud.esconder_unidade()
	_ok(hud.cartao_em_exibicao() == "" and not hud._cartao_unidade.visible
			and not hud._cartao_previa.visible,
		"sem unidade e sem painel nenhum nao sobra cartao a vista")


# ------------------------------------------------------------------ avisos na borda

# A coluna de avisos mora encostada na margem direita, com 360 de largura, e o x dela sai da
# largura lógica do momento. Era um número fixo: 1040 quando a coluna tinha 544 px, e 628 (o
# 1040 de antes movido para a esquerda do painel da cidade) na abertura do painel. Em tela larga
# o 1040 ficava a 200 px da borda e, ao fechar a cidade, esconder_cidade gravava o 1040 de novo:
# a coluna voltava 184 px para a esquerda de onde o HUD a montou. A prova abre e fecha o painel
# pelo método de verdade e mede o pixel em que a coluna cai.
func _conferir_avisos_na_borda() -> void:
	var pilha: VBoxContainer = hud._pilha_avisos
	_ok(pilha != null, "o HUD tem a pilha de avisos para a prova da borda")
	if pilha == null:
		return
	_limpar_avisos(pilha)
	var largura: float = hud.largura_da_tela()
	var margem: float = T.MARGEM_TELA
	# 1) A âncora é a direita: redimensionar a janela leva a coluna junto com a borda, sem
	# depender de ninguém reescrever o x.
	var coluna: VBoxContainer = hud._coluna_avisos
	_ok(coluna != null and is_equal_approx(coluna.anchor_left, 1.0)
		and is_equal_approx(coluna.anchor_right, 1.0),
		"a coluna de avisos esta ancorada na direita: ancoras %.1f e %.1f"
			% [coluna.anchor_left if coluna != null else -1.0,
				coluna.anchor_right if coluna != null else -1.0])
	# 2) O x do nascimento é a largura menos a coluna e a margem: 1600 - 360 - 16 = 1224.
	var montado: float = hud.x_dos_avisos(largura, false)
	var nascimento: Rect2 = pilha.get_global_rect()
	_ok(is_equal_approx(nascimento.position.x, montado),
		"a coluna monta no x que a largura manda: %.0f no lugar de %.0f"
			% [nascimento.position.x, montado])
	_ok(is_equal_approx(montado, largura - HUD.AVISOS_LARGURA - margem),
		"e o x e a largura menos os 360 da coluna e os 16 da margem: %.0f para %.0f"
			% [montado, largura])
	_ok(is_equal_approx(nascimento.position.x, 1224.0),
		"em 1600 de largura a coluna nasce no 1224: %.0f" % nascimento.position.x)
	_ok(is_equal_approx(nascimento.position.y, HUD.AVISOS_Y),
		"e no y de 72, o mesmo topo do cartao de pesquisa: %.0f" % nascimento.position.y)
	_ok(is_equal_approx(nascimento.position.x + nascimento.size.x, largura - margem),
		"a borda direita da coluna encosta na margem de 16: termina em %.0f de %.0f"
			% [nascimento.position.x + nascimento.size.x, largura])
	# 3) A conta acompanha a largura, que é o que conserta a tela larga: a mesma regra em quatro
	# larguras de tela de verdade, sem tocar no viewport do headless.
	var recuo_fechada := HUD.AVISOS_LARGURA + margem
	var recuo_aberta := recuo_fechada + HUD.LARGURA_CIDADE + margem
	var erros := 0.0
	for largura_teste in [1600.0, 2006.0, 2560.0, 3440.0]:
		erros = maxf(erros, absf(hud.x_dos_avisos(largura_teste, false) - (largura_teste - recuo_fechada)))
		erros = maxf(erros, absf(hud.x_dos_avisos(largura_teste, true) - (largura_teste - recuo_aberta)))
	_ok(erros <= 0.01,
		"nas larguras 1600, 2006, 2560 e 3440 o x sai sempre da largura, com erro de %.2f px" % erros)
	_ok(is_equal_approx(hud.x_dos_avisos(1600.0, true), 828.0),
		"com o painel da cidade aberto, em 1600, a coluna vai para o 828: %.0f"
			% hud.x_dos_avisos(1600.0, true))
	_ok(is_equal_approx(recuo_aberta, 772.0),
		"e o recuo com o painel aberto e de 772: 360 da coluna, 16 da margem, 380 do painel e 16 do vao: %.0f"
			% recuo_aberta)
	# 4) Abrir a cidade de verdade: o painel fica com a coluna e a coluna se muda para a esquerda
	# dele, sem sumir da tela.
	hud.mostrar_cidade({
		"id": 7, "nome": "Roma", "pop": 3, "producao": 4, "producao_base": 4,
		"felicidade": 1, "faixa_felicidade": "contente", "multiplicador_producao": 1.0,
		"opcoes": [],
	})
	await process_frame
	_ok(hud.cidade_em_exibicao() == 7 and hud._painel_cidade.visible,
		"o painel da cidade abriu para a prova da borda: id %d" % hud.cidade_em_exibicao())
	var aberta: Rect2 = pilha.get_global_rect()
	var painel: Rect2 = hud._painel_cidade.get_global_rect()
	_ok(is_equal_approx(aberta.position.x, hud.x_dos_avisos(largura, true)),
		"com a cidade aberta a coluna vai para o x com painel, %.0f: %.0f"
			% [hud.x_dos_avisos(largura, true), aberta.position.x])
	_ok(is_equal_approx(aberta.position.x, 828.0),
		"em 1600 o x com o painel aberto e 828: %.0f" % aberta.position.x)
	# O vao de 16 entre a coluna e o painel é o que impede o aviso de nascer em cima do painel.
	var vao: float = painel.position.x - (aberta.position.x + aberta.size.x)
	_ok(absf(vao - margem) <= 0.5,
		"a coluna para 16 px antes do painel: vao de %.1f px, painel em %.0f e coluna terminando em %.0f"
			% [vao, painel.position.x, aberta.position.x + aberta.size.x])
	_ok(pilha.visible,
		"a coluna continua visivel com o painel aberto, para o aviso de producao aparecer")
	# 5) Fechar devolve a coluna exatamente ao pixel de nascimento, e nao ao 1040 fixo de antes.
	hud.esconder_cidade()
	await process_frame
	var fechada_rect: Rect2 = pilha.get_global_rect()
	_ok(hud.cidade_em_exibicao() == -1 and not hud._painel_cidade.visible,
		"o painel da cidade fechou para a prova da borda")
	_ok(is_equal_approx(fechada_rect.position.x, montado),
		"ao fechar a cidade a coluna volta ao mesmo x de quando o HUD montou: %.0f no lugar de %.0f"
			% [fechada_rect.position.x, montado])
	_ok(is_equal_approx(fechada_rect.position.x, 1224.0),
		"que em 1600 e o 1224, nao o 1040 fixo que o esconder_cidade gravava: %.0f"
			% fechada_rect.position.x)
	_ok(not is_equal_approx(fechada_rect.position.x, 1040.0)
		and not is_equal_approx(fechada_rect.position.x, 628.0),
		"e o x atual nao e nenhum dos dois numeros velhos, 1040 ou 628: %.0f"
			% fechada_rect.position.x)
	_ok(is_equal_approx(fechada_rect.position.x + fechada_rect.size.x, largura - margem),
		"com a coluna fechada a borda direita volta a encostar na margem de 16: %.0f de %.0f"
			% [fechada_rect.position.x + fechada_rect.size.x, largura])
	_limpar_avisos(pilha)
	# O aviso do topo continua sendo escrito depois de tudo isso: a coluna movida não pode ter
	# quebrado o caminho normal do aviso.
	hud.avisar("Turno encerrado", hud.TEXTO)
	_ok(pilha.get_child_count() == 1
		and is_equal_approx(pilha.get_global_rect().position.x, 1224.0),
		"o aviso novo entra na coluna de volta ao 1224: %d cartao em %.0f"
			% [pilha.get_child_count(), pilha.get_global_rect().position.x])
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
	var hud_texto := _ler_fonte_do_hud()
	_ok(not hud_texto.contains("Só o colono funda cidade"),
		"a linha vermelha do colono não existe mais no HUD")
	var main_texto := _ler_fonte("res://scripts/main.gd")
	_ok(not main_texto.contains("Color(0.85, 0.70, 0.40)"),
		"as cores de aviso da cena vêm dos tokens, não de literal")
	# Frente 12 do doc 100: as setas e o WASD movem a câmera. W e S andam direto. A e D têm dois
	# papéis: um toque curto ataca (A) ou abre a diplomacia (D), e segurar além de ESPERA_DO_PAN
	# move a câmera. A guarda que separa os dois é o estado `_pan_pela_letra`, não a tecla: por
	# isso a prova procura o mecanismo, e a prova de comportamento fica no autoteste, que segura
	# a tecla de verdade e mede a câmera e o ataque.
	for letra in ["KEY_W", "KEY_S"]:
		_ok(main_texto.contains("Input.is_key_pressed(%s)" % letra),
			"a tecla %s move a câmera" % letra.trim_prefix("KEY_"))
	for seta in ["KEY_UP", "KEY_DOWN", "KEY_LEFT", "KEY_RIGHT"]:
		_ok(main_texto.contains("Input.is_key_pressed(%s)" % seta),
			"a seta %s continua movendo a câmera" % seta.trim_prefix("KEY_"))
	_ok(main_texto.count("_apertar_letra_de_comando(event.keycode)") >= 3
			and main_texto.contains("if _letra_de_comando != 0 and event.keycode == _letra_de_comando:"),
		"A e D (e o D da partida encerrada) entram pelo caminho que separa toque de segurar")
	_ok(main_texto.contains("_pan_pela_letra and _letra_de_comando == KEY_A")
			and main_texto.contains("_pan_pela_letra and _letra_de_comando == KEY_D"),
		"segurar A ou D move a câmera depois do limiar")
	_ok(main_texto.contains("Input.is_key_pressed(_letra_de_comando)"),
		"o estado da letra consulta o teclado para resolver o soltar")
	var catalogo_atalhos: Array = hud.atalhos_do_catalogo()
	var teclas_do_cartao: Array = []
	for item in catalogo_atalhos:
		teclas_do_cartao.append(String(item["tecla"]))
	_ok(teclas_do_cartao.has("Setas") and teclas_do_cartao.has("WASD"),
		"o cartão do F1 anuncia Setas e WASD entre os atalhos de mapa")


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


func _conferir_acoes_da_diplomacia() -> void:
	# P4 de 05/12/2026: a placa de ações tinha seis linhas sempre, e duas delas ("Recusar
	# promessa" e "Denunciar tratado") passavam a maior parte da partida apagadas dizendo
	# "não há o que recusar": 382 px de placa para quatro ações possíveis. A prova mede a
	# placa nos dois estados, com as duas linhas voltando pelo caminho da simulação, e
	# confere que o Esc está escrito uma vez só no cartão.
	_preparar()
	var jogo = JOGO.new()
	_ok(jogo.iniciar(20261207, 34, 24), "o jogo da partida de prova começou para a placa da diplomacia")
	var visao: Dictionary = jogo.visao_diplomacia()
	_ok(bool(visao.get("ok", false)), "a simulação entrega o dossiê da diplomacia: %s" % str(visao.get("motivo", "")))
	hud.mostrar_diplomacia(visao)

	_ok(_linhas_da_placa() == 4, "com nada a recusar nem a denunciar a placa tem quatro ações, tem %d" % _linhas_da_placa())
	_ok(hud.estado_do_botao_diplomacia(DIPLOMACIA.RECUSAR) == "oculta",
		"Recusar promessa fica fora da placa sem promessa pendente: %s" % hud.estado_do_botao_diplomacia(DIPLOMACIA.RECUSAR))
	_ok(hud.estado_do_botao_diplomacia(DIPLOMACIA.DENUNCIA) == "oculta",
		"Denunciar tratado fica fora da placa sem tratado em pé: %s" % hud.estado_do_botao_diplomacia(DIPLOMACIA.DENUNCIA))
	_ok(is_equal_approx(hud._placa_dip.size.y, 278.0),
		"a placa com quatro ações mede 278 px, mediu %.0f" % hud._placa_dip.size.y)
	_empilhar_na_placa()

	# O cartão nasce sempre no mesmo y: centrado, ele subia 77 px na captura de 2560 quando a
	# relação mudava, e a placa do líder ia junto. Agora o dossiê cresce para baixo.
	var topo_do_cartao: float = hud._cartao_dip.position.y
	var altura_do_cartao: float = hud._cartao_dip.size.y
	_ok(is_equal_approx(topo_do_cartao, 156.0),
		"o dossiê começa em 156 px do topo, começou em %.0f" % topo_do_cartao)

	# O Esc aparecia duas vezes: escrito no botão Fechar e repetido na dica do rodapé.
	_ok(_vezes_no_cartao("Esc") == 1,
		"o Esc aparece uma vez no cartão da diplomacia, apareceu %d vez(es)" % _vezes_no_cartao("Esc"))
	_ok(_vezes_no_cartao("também fecha") == 0,
		"e a dica que repetia o Esc saiu do rodapé")
	var cartao: Control = hud._cartao_dip
	_ok(cartao.position.y >= 0.0 and cartao.position.y + cartao.size.y <= hud.altura_da_tela(),
		"o cartão cabe na tela: começa em %.0f e termina em %.0f de %.0f" % [
			cartao.position.y, cartao.position.y + cartao.size.y, hud.altura_da_tela()])
	# O rodapé não pode passar por baixo do Fechar nem sair do cartão.
	_ok(hud._lbl_dip_aviso.position.x + hud._lbl_dip_aviso.size.x <= hud._btn_dip_fechar.position.x,
		"o aviso do rodapé termina antes de o Fechar começar, em %.0f e %.0f" % [
			hud._lbl_dip_aviso.position.x + hud._lbl_dip_aviso.size.x,
			hud._btn_dip_fechar.position.x])
	_ok(hud._btn_dip_fechar.position.y + hud._btn_dip_fechar.size.y <= cartao.size.y,
		"e o Fechar cabe dentro do cartão: termina em %.0f de %.0f" % [
			hud._btn_dip_fechar.position.y + hud._btn_dip_fechar.size.y, cartao.size.y])

	# As duas linhas voltam quando a simulação passa a permitir: o tratado em pé libera
	# denunciar, e a promessa correndo libera recusar.
	var tratado: Dictionary = jogo.executar_diplomacia(DIPLOMACIA.TRATADO)
	_ok(bool(tratado.get("ok", false)), "a prova assina o tratado na simulação: %s" % str(tratado.get("motivo", "")))
	var promessa: Dictionary = jogo.executar_diplomacia(DIPLOMACIA.PROMETER)
	_ok(bool(promessa.get("ok", false)), "a prova aceita a promessa na simulação: %s" % str(promessa.get("motivo", "")))
	hud.mostrar_diplomacia(jogo.visao_diplomacia())
	_ok(_linhas_da_placa() == 6, "com promessa e tratado a placa volta a ter seis ações, tem %d" % _linhas_da_placa())
	_ok(hud.estado_do_botao_diplomacia(DIPLOMACIA.RECUSAR) != "oculta",
		"Recusar promessa volta quando há promessa pendente: %s" % hud.estado_do_botao_diplomacia(DIPLOMACIA.RECUSAR))
	_ok(hud.estado_do_botao_diplomacia(DIPLOMACIA.DENUNCIA) != "oculta",
		"Denunciar tratado volta quando há tratado em pé: %s" % hud.estado_do_botao_diplomacia(DIPLOMACIA.DENUNCIA))
	_ok(is_equal_approx(hud._placa_dip.size.y, 382.0),
		"e a placa volta aos 382 px do pior caso, mediu %.0f" % hud._placa_dip.size.y)
	_ok(is_equal_approx(hud._cartao_dip.position.y, topo_do_cartao),
		"o topo do cartão não anda com promessa e tratado: %.0f, antes %.0f" % [
			hud._cartao_dip.position.y, topo_do_cartao])
	_ok(hud._cartao_dip.size.y > altura_do_cartao,
		"e a altura cresce para baixo: %.0f px, antes %.0f" % [
			hud._cartao_dip.size.y, altura_do_cartao])
	_empilhar_na_placa()


func _linhas_da_placa() -> int:
	var total := 0
	for acao in hud._linhas_dip.keys():
		var linha: Control = hud._linhas_dip[acao]
		if linha != null and linha.visible:
			total += 1
	return total


func _empilhar_na_placa() -> void:
	# Cada linha visível começa 52 px depois da anterior e morre dentro da placa: linha fora
	# da placa é ação inalcançável, e ação por cima da outra é clique no vizinho errado.
	var anterior := -1.0
	for acao in hud._ordem_das_acoes():
		var linha: Control = hud._linhas_dip.get(acao)
		if linha == null or not linha.visible:
			continue
		var topo: float = linha.position.y
		_ok(topo >= anterior - 0.5, "a linha de %s começa onde a anterior terminou: %.0f depois de %.0f" % [acao, topo, anterior])
		anterior = topo + linha.size.y
		_ok(anterior <= hud._placa_dip.size.y + 0.5,
			"a linha de %s termina dentro da placa: %.0f de %.0f" % [acao, anterior, hud._placa_dip.size.y])


func _vezes_no_cartao(procurado: String) -> int:
	var achados := [0]
	_contar_texto(hud._cartao_dip, procurado, achados)
	return int(achados[0])


func _contar_texto(no: Node, procurado: String, achados: Array) -> void:
	if no is Label and String((no as Label).text).contains(procurado):
		achados[0] = int(achados[0]) + 1
	elif no is Button and String((no as Button).text).contains(procurado):
		achados[0] = int(achados[0]) + 1
	for filho in no.get_children():
		_contar_texto(filho, procurado, achados)


func _conferir_fila_de_avisos() -> void:
	# Fatia 3 do documento 96: os avisos do turno viram fila. Até 14/12/2026 a quarta nota
	# empurrava a primeira para fora e não contava nada, então sete avisos no mesmo turno
	# viravam três e quatro sumiam sem o jogador saber que existiram. A regra que entrou: o
	# aviso que acabou de chegar entra na tela na hora, porque ele é a resposta da última ação
	# do jogador, e quem espera é o cartão mais antigo. A prova mede a coluna, o contador «+N»,
	# a ordem em que a fila anda e que nada se perde no caminho.
	var pilha: VBoxContainer = hud._pilha_avisos
	_ok(pilha != null, "o HUD tem a coluna de avisos para a prova da fila")
	if pilha == null:
		return
	hud.limpar_avisos()
	var textos := ["Aviso de fila 0", "Aviso de fila 1", "Aviso de fila 2", "Aviso de fila 3",
		"Aviso de fila 4", "Aviso de fila 5", "Aviso de fila 6"]
	for frase in textos:
		hud.avisar(frase, hud.TEXTO)
	await process_frame
	await process_frame
	_ok(hud.avisos_na_tela() == 3,
		"sete avisos no mesmo turno mostram tres na tela, veio %d" % hud.avisos_na_tela())
	_ok(hud.avisos_na_fila() == 4,
		"e os outros quatro esperam na fila, veio %d" % hud.avisos_na_fila())
	_ok(hud.texto_do_contador_de_avisos() == "+4",
		"o contador logo abaixo da coluna diz «+4», veio '%s'" % hud.texto_do_contador_de_avisos())
	var na_tela := []
	for indice in range(pilha.get_child_count()):
		var rotulo_do_cartao := pilha.get_child(indice).get_child(0) as Label
		na_tela.append(rotulo_do_cartao.text if rotulo_do_cartao != null else "")
	_ok(na_tela.size() == 3 and na_tela[0] == textos[4] and na_tela[2] == textos[6],
		"a coluna mostra as tres ultimas na ordem em que chegaram: %s" % str(na_tela))
	var ultima_da_coluna := pilha.get_child(pilha.get_child_count() - 1).get_child(0) as Label
	_ok(ultima_da_coluna != null and ultima_da_coluna.text == textos[6],
		"e o setimo aviso, o que acabou de chegar, e o ultimo da coluna: %s"
			% (ultima_da_coluna.text if ultima_da_coluna != null else ""))
	var rotulo_mais: Label = hud._lbl_mais_avisos
	_ok(rotulo_mais != null and rotulo_mais.visible,
		"o contador está na tela enquanto há fila")
	var coluna_do_contador: VBoxContainer = hud._coluna_avisos
	_ok(coluna_do_contador != null
		and int(coluna_do_contador.get_theme_constant("separation")) == int(T.ESPACO_2),
		"o contador mora na mesma caixa dos cartões, com o respiro de 8 px entre um e outro")
	var retangulo_da_pilha := pilha.get_global_rect()
	var abaixo_do_ultimo := retangulo_da_pilha.position.y + retangulo_da_pilha.size.y + T.ESPACO_2
	_ok(rotulo_mais != null and is_equal_approx(rotulo_mais.get_global_rect().position.y, abaixo_do_ultimo),
		"o contador fica 8 px abaixo do último cartão: %.1f contra %.1f" % [
			rotulo_mais.get_global_rect().position.y if rotulo_mais != null else -1.0,
			abaixo_do_ultimo])
	var fila_textos := []
	for item in hud._fila_avisos:
		fila_textos.append(String(item.get("texto", "")))
	_ok(fila_textos.size() == 4 and fila_textos[0] == textos[0] and fila_textos[3] == textos[3],
		"a fila guarda os quatro mais antigos na ordem, sem perder o primeiro: %s" % str(fila_textos))
	# O aviso é do momento e sai sozinho: cada cartão leva um relógio de leitura, e quem espera
	# na fila não tem relógio nenhum, então nada se perde antes de aparecer.
	var relogio: Timer = null
	for filho in pilha.get_child(0).get_children():
		if filho is Timer:
			relogio = filho
	_ok(relogio != null and is_equal_approx(relogio.wait_time, hud.segundos_do_aviso),
		"cada cartão leva o relógio do tempo de leitura do HUD")
	_ok(relogio != null and relogio.one_shot, "e o relógio é de uma vez só, não um laço")
	# A fila anda: venceu o relógio do mais antigo, entra o quarto e o contador desce um.
	hud.expirar_aviso_do_topo()
	await process_frame
	await process_frame
	_ok(hud.avisos_na_tela() == 3,
		"saiu um cartão e a coluna continua cheia, veio %d" % hud.avisos_na_tela())
	_ok(hud.avisos_na_fila() == 3 and hud.texto_do_contador_de_avisos() == "+3",
		"o contador desce para «+3», veio '%s'" % hud.texto_do_contador_de_avisos())
	var pe_da_coluna := pilha.get_child(pilha.get_child_count() - 1).get_child(0) as Label
	_ok(pe_da_coluna != null and pe_da_coluna.text == textos[0],
		"e o mais antigo da fila entra no pé da coluna: %s" % (pe_da_coluna.text if pe_da_coluna != null else ""))
	for passo in range(6):
		hud.expirar_aviso_do_topo()
		await process_frame
	_ok(hud.avisos_na_fila() == 0, "drenada a fila, ninguém fica esperando, veio %d" % hud.avisos_na_fila())
	_ok(hud.texto_do_contador_de_avisos() == "" and not rotulo_mais.visible,
		"sem fila o contador some em vez de ficar em «+0»")
	_ok(hud.avisos_na_tela() == 0, "e a coluna esvazia, veio %d" % hud.avisos_na_tela())
	# O clique direito também puxa o próximo: a janela de três continua cheia enquanto houver
	# quem esperar, e o jogador não perde a nota seguinte por ter fechado a anterior.
	hud.limpar_avisos()
	for indice in range(4):
		hud.avisar("Aviso curto %d" % indice, hud.TEXTO)
	await process_frame
	await process_frame
	_ok(hud.avisos_na_tela() == 3 and hud.avisos_na_fila() == 1,
		"quatro avisos deixam tres na tela e um na fila")
	var alvo := pilha.get_child(0) as PanelContainer
	var clique := InputEventMouseButton.new()
	clique.button_index = MOUSE_BUTTON_RIGHT
	clique.pressed = true
	alvo.gui_input.emit(clique)
	await process_frame
	await process_frame
	_ok(hud.avisos_na_tela() == 3 and hud.avisos_na_fila() == 0,
		"o clique direito no cartão puxa o da fila no lugar dele: %d na tela, %d na fila" % [
			hud.avisos_na_tela(), hud.avisos_na_fila()])
	_ok(hud.texto_do_contador_de_avisos() == "", "e o contador some junto com a última espera")
	var ultimo_da_coluna := pilha.get_child(pilha.get_child_count() - 1).get_child(0) as Label
	_ok(ultimo_da_coluna != null and ultimo_da_coluna.text == "Aviso curto 0",
		"o aviso que esperava é o que entrou: %s" % (ultimo_da_coluna.text if ultimo_da_coluna != null else ""))
	hud.limpar_avisos()
	_ok(pilha.get_child_count() == 0 and hud.avisos_na_fila() == 0,
		"limpar_avisos zera a coluna e a fila de uma vez")


func _limpar_avisos(pilha: VBoxContainer) -> void:
	# Desde a fatia 3 do documento 96 os avisos que nao cabem esperam numa fila: limpar so os
	# cartoes visiveis deixaria a fila antiga entrando na prova seguinte.
	hud.limpar_avisos()
	while pilha.get_child_count() > 0:
		var velho := pilha.get_child(0)
		pilha.remove_child(velho)
		velho.queue_free()


# ------------------------------------------------------------------ fichas do turno

func _conferir_fichas_do_turno() -> void:
	# P2 de 05/12/2026: o dono pediu "um indicativo de qual jogador está realizando a ação
	# daquele turno" quando aperta Próximo turno. A fita agora tem uma ficha por povo, com o
	# nome e o que aquele povo fez no último avanço. A prova mede três coisas que uma captura
	# sozinha não prova: quem aparece, o que a ficha diz depois de o rival jogar, e que a
	# faixa das fichas não invade a dica nem o resumo (e volta quando o F1 fecha).
	_preparar()
	var jogo = JOGO.new()
	_ok(jogo.iniciar(20261208, 34, 24), "o jogo da partida de prova começou para as fichas do turno")
	hud.atualizar(jogo, {})

	var fichas: Array = hud.fichas_do_turno()
	_ok(hud.fichas_construidas() == hud.FICHAS_MAX,
		"a fita monta %d fichas, uma por povo possível, montou %d" % [hud.FICHAS_MAX, hud.fichas_construidas()])
	_ok(fichas.size() == hud.FICHAS_MAX,
		"e o acesso da prova enxerga as %d, para poder conferir as que estão fora" % fichas.size())
	var minha: Dictionary = fichas[0]
	_ok(bool(minha["visivel"]), "a ficha do jogador aparece no primeiro turno")
	_ok(String(minha["nome"]) == String(jogo.jogador(0).get("nome", "")),
		"a ficha do jogador tem o nome do povo dele: %s" % String(minha["nome"]))
	_ok(String(minha["feito"]) == "sua vez",
		"a ficha de quem age agora diz que a vez é dele: %s" % String(minha["feito"]))
	# O filete de ouro na base é a marca de quem age: dois pixels de OURO_DO_TOPO, e só nela.
	_ok(int(minha["filete"]) == 2 and (minha["cor_do_filete"] as Color).is_equal_approx(T.OURO_DO_TOPO),
		"a ficha de quem age tem o filete de 2 px na cor de ouro da fita, filete %d px" % int(minha["filete"]))

	# Antes do primeiro contato o outro povo não tem ficha: o nome dele é o que o mapa entrega.
	var rival: Dictionary = fichas[1]
	_ok(not bool(rival["visivel"]),
		"a ficha do outro povo fica fora da fita antes do primeiro contato")
	_ok(hud.texto_do_rival() == "",
		"e a fita não diz nada dele antes do encontro, nem no canto: '%s'" % hud.texto_do_rival())
	_ok(hud.retangulo_do_rival() == Rect2(),
		"nem reserva caixa para ele na fita: %s" % hud.retangulo_do_rival())

	# Geometria: a ficha do jogador cabe na fita, não encosta na dica e não invade o resumo.
	var barra: Rect2 = hud.retangulo_da_barra()
	var caixa: Rect2 = minha["rect"]
	_ok(caixa.position.y >= 0.0 and caixa.position.y + caixa.size.y <= barra.size.y,
		"a ficha do jogador cabe na altura da fita: termina em %.0f de %.0f" % [
			caixa.position.y + caixa.size.y, barra.size.y])
	_ok(is_equal_approx(caixa.size.y, barra.size.y),
		"e ocupa a altura inteira da fita, como a placa do turno: %.0f px de %.0f" % [
			caixa.size.y, barra.size.y])
	var dica: Rect2 = hud.retangulo_da_dica()
	_ok(caixa.position.x >= dica.position.x + dica.size.x,
		"a faixa das fichas começa depois da dica: a dica termina em %.0f e a ficha começa em %.0f" % [
			dica.position.x + dica.size.x, caixa.position.x])

	# Primeiro contato: a ficha do rival entra, com o resumo dele ao lado, e a fita continua
	# sem sobreposição: a ficha termina onde o resumo começa.
	_ok(jogo.marcar_contato(1), "a simulação marcou o primeiro contato para a prova das fichas")
	hud.atualizar(jogo, {})
	fichas = hud.fichas_do_turno()
	# A caixa do jogador muda quando a ficha do outro povo entra e empurra a faixa: sem reler,
	# a prova compararia a posição do turno anterior com a de agora e acusaria ordem invertida.
	caixa = fichas[0]["rect"]
	rival = fichas[1]
	_ok(bool(rival["visivel"]), "a ficha do outro povo entra depois do primeiro contato")
	_ok(String(rival["nome"]) == String(jogo.jogador(1).get("nome", "")),
		"com o nome do povo dele: %s" % String(rival["nome"]))
	_ok(String(rival["feito"]) == "ainda não agiu",
		"e sem feito inventado antes de ele jogar: %s" % String(rival["feito"]))
	_ok(int(rival["filete"]) == 1, "a ficha de quem não age tem filete de 1 px, não o de ouro")
	var caixa_do_rival: Rect2 = rival["rect"]
	# A ordem da fita é a dos donos: você primeiro, os outros povos depois. A ficha do outro
	# povo entra à direita e a faixa fica encostada na borda direita da fita, como a placa do
	# turno encosta na esquerda.
	_ok(caixa.position.x < caixa_do_rival.position.x,
		"a ficha do jogador fica à esquerda da do outro povo: %.0f e %.0f (minha %s, rival %s, barra %s)" % [
			caixa.position.x, caixa_do_rival.position.x, caixa.size, caixa_do_rival.size, barra])
	_ok(is_equal_approx(caixa_do_rival.position.x + caixa_do_rival.size.x, barra.size.x),
		"e a última ficha encosta na borda direita da fita: termina em %.0f de %.0f" % [
			caixa_do_rival.position.x + caixa_do_rival.size.x, barra.size.x])
	# Folga à direita: a ficha mede o texto que o Label pede, então o nome e o feito terminam
	# antes da borda da placa. Sem esta prova, texto colado na borda passa por "cabe".
	var texto_do_rival_x: float = float(hud.FICHA_MARGEM) + hud.FICHA_GLIFO + hud.FICHA_RECUO
	var linha_do_rival: float = maxf(hud._minimo_do_rotulo(hud._fichas[1]["nome"]),
		hud._minimo_do_rotulo(hud._fichas[1]["feito"]))
	_ok(texto_do_rival_x + linha_do_rival + float(hud.FICHA_MARGEM) <= caixa_do_rival.size.x + 0.5,
		"o texto da ficha do outro povo termina antes da borda: %.0f de %.0f px" % [
			texto_do_rival_x + linha_do_rival, caixa_do_rival.size.x])
	# O resumo solto que morava à esquerda das fichas saiu da fita. O acesso que a cena usa para
	# provar sobreposição passou a devolver a caixa da ficha do outro povo, e não uma caixa vazia
	# que faria a prova passar sem medir nada.
	var resumo: Rect2 = hud.retangulo_do_rival()
	_ok(resumo.position.is_equal_approx(caixa_do_rival.position) and is_equal_approx(resumo.size.x, caixa_do_rival.size.x),
		"a caixa do outro povo é a ficha dele: %s em %s" % [resumo, caixa_do_rival])
	_ok(caixa_do_rival.position.x + caixa_do_rival.size.x <= barra.size.x,
		"e a ficha do outro povo cabe na fita: termina em %.0f de %.0f" % [
			caixa_do_rival.position.x + caixa_do_rival.size.x, barra.size.x])
	_ok(resumo.position.x >= dica.position.x + dica.size.x or not hud._lbl_dica.visible,
		"com a ficha do outro povo na fita, a dica visível continua sem passar por baixo dela")

	# O turno passa: o rival joga, e a ficha dele passa a dizer o que ele fez. É essa a
	# pergunta do dono, e é aqui que ela vira prova.
	var resultado: Dictionary = jogo.avancar_turno()
	_ok(bool(resultado.get("ok", false)), "a simulação avançou um turno para a prova das fichas")
	hud.atualizar(jogo, {})
	fichas = hud.fichas_do_turno()
	var feito_do_rival := String(fichas[1]["feito"])
	_ok(feito_do_rival != "ainda não agiu",
		"depois de o outro povo jogar, a ficha dele diz o que ele fez: %s" % feito_do_rival)
	var algum_verbo := false
	for verbo in ["atacou", "fundou", "produziu", "pesquisou", "moveu", "não agiu nada"]:
		if feito_do_rival.contains(verbo):
			algum_verbo = true
	_ok(algum_verbo, "e o feito usa um verbo do turno, não uma frase solta: %s" % feito_do_rival)
	_ok(String(fichas[0]["feito"]) == "sua vez",
		"e a ficha do jogador continua dizendo que a vez é dele")
	_ok(hud.texto_do_rival() != "",
		"a ficha do outro povo passou a dizer o nome e o feito: %s" % hud.texto_do_rival())

	# A dica da barra na legenda aberta devolve a faixa: as fichas saem, a dica cresce e as
	# duas linhas continuam cabendo. Fechar o F1 traz as fichas de volta no mesmo turno.
	var largura_com_fichas: float = hud.retangulo_da_dica().size.x
	_ok(hud.alternar_legenda(), "o F1 abriu a legenda da barra")
	for ficha in hud.fichas_do_turno():
		if bool(ficha["visivel"]):
			_ok(false, "com a legenda aberta a ficha do dono %d continuou na fita" % int(ficha["dono"]))
	_ok(hud.retangulo_da_dica().size.x > largura_com_fichas,
		"com a legenda aberta a dica ganha a faixa das fichas: %.0f px contra %.0f" % [
			hud.retangulo_da_dica().size.x, largura_com_fichas])
	var linhas: PackedStringArray = hud.linhas_da_dica()
	var larguras: PackedFloat32Array = hud.largura_das_linhas_da_dica()
	for indice in range(linhas.size()):
		_ok(larguras[indice] <= hud.retangulo_da_dica().size.x - 4.0,
			"a linha %d da dica cabe com as fichas fora: %.0f px em %.0f" % [
				indice, larguras[indice], hud.retangulo_da_dica().size.x - 4.0])
	_ok(not hud.alternar_legenda(), "o F1 fechou a legenda da barra")
	_ok(bool(hud.fichas_do_turno()[0]["visivel"]),
		"e a ficha do jogador voltou na hora, sem esperar o próximo turno")
	_ok(is_equal_approx(hud.retangulo_da_dica().size.x, largura_com_fichas),
		"com a fita no estado normal a dica volta à largura de antes: %.0f px" % hud.retangulo_da_dica().size.x)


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


func _nomes_do_catalogo() -> Dictionary:
	# O nome mais longo sai do arquivo, não do teste: se o catálogo mudar, a prova acompanha.
	var maior_cidade := ""
	var itens := []
	for caminho in ["res://data/sim/povos.json", "res://data/sim/maravilhas.json",
			"res://data/sim/edificios.json", "res://data/sim/unidades.json",
			"res://data/sim/unidades-exclusivas.json", "res://data/sim/tecnologias.json",
			"res://data/sim/melhorias.json", "res://data/sim/lideres.json"]:
		var dados = JSON.parse_string(FileAccess.get_file_as_string(caminho))
		for registro in _registros_do_json(dados):
			for chave in ["nome", "nome_jogador"]:
				var nome := String(registro.get(chave, ""))
				if nome != "":
					itens.append(nome)
			for cidade in registro.get("cidades", []):
				var nome_da_cidade := String(cidade)
				if nome_da_cidade.length() > maior_cidade.length():
					maior_cidade = nome_da_cidade
	itens.sort_custom(func(a, b): return String(a).length() > String(b).length())
	return {"cidade": maior_cidade, "itens": itens.slice(0, 3)}


func _registros_do_json(dados) -> Array:
	if dados is Array:
		return dados
	var achados := []
	if dados is Dictionary:
		for chave in dados:
			if dados[chave] is Array:
				for registro in dados[chave]:
					if registro is Dictionary:
						achados.append(registro)
	return achados


func _rotulos_fora_do(painel: Control) -> int:
	var caixa := painel.get_global_rect()
	var fora := 0
	for no in painel.find_children("*", "Label", true, false):
		var rotulo := no as Label
		if not rotulo.is_visible_in_tree() or String(rotulo.text).strip_edges() == "":
			continue
		if not caixa.encloses(rotulo.get_global_rect()):
			fora += 1
	return fora


func _conferir_texto_que_nao_vaza() -> void:
	# Fatia 4 do documento 96: texto que não vaza. A regra mora num lugar só, _por_texto:
	# passou do teto de linhas do cartão, o rótulo corta com reticências e a dica do ponteiro
	# guarda a frase inteira, e o cartão nunca cresce sem teto. A prova mede o caso pedido
	# pela fatia (o painel da cidade estrangeira com o nome mais longo do catálogo) e força
	# o corte nos outros cartões, porque é no corte que a regra existe.
	var nomes := _nomes_do_catalogo()
	var cidade_longa := String(nomes["cidade"])
	var itens: Array = nomes["itens"]
	_ok(cidade_longa.length() >= 10, "o nome de cidade mais longo do catálogo é %s" % cidade_longa)
	_ok(itens.size() == 3 and String(itens[0]).length() >= 15,
		"os três nomes de item mais longos do catálogo: %s" % str(itens))
	_ok(hud.LINHAS_DO_TETO == 2, "o teto do corpo de cartão é de duas linhas, veio %d" % hud.LINHAS_DO_TETO)
	_ok(hud.LINHAS_DA_NOTA == 3, "a nota do turno aceita três linhas, veio %d" % hud.LINHAS_DA_NOTA)
	hud.esconder_menu()
	hud.limpar_avisos()
	hud.esconder_cidade()
	hud.esconder_diplomacia()
	hud.esconder_previsao()
	await process_frame

	# 1. Três avisos reais de três linhas: nenhum corta e os três cabem nos 300 px da coluna.
	var tech := "Inteligência Artificial"
	var pilha: VBoxContainer = hud._pilha_avisos
	var coluna: Control = hud._coluna_avisos
	hud.avisar("Trocar para %s guarda os 120 acumulados em %s: clique de novo para confirmar." % [tech, tech])
	hud.avisar("Trocar para %s guarda os 121 acumulados em %s: clique de novo para confirmar." % [tech, tech])
	hud.avisar("Trocar para %s guarda os 122 acumulados em %s: clique de novo para confirmar." % [tech, tech])
	await process_frame
	await process_frame
	_ok(pilha.get_child_count() == 3,
		"três avisos diferentes abrem três cartões, veio %d" % pilha.get_child_count())
	var aviso_mais_longo := 0
	var cortados := 0
	for filho in pilha.get_children():
		var rotulo = hud._rotulo_do_aviso(filho as Control)
		aviso_mais_longo = maxi(aviso_mais_longo, rotulo.get_line_count())
		if rotulo.get_visible_line_count() != rotulo.get_line_count():
			cortados += 1
	_ok(aviso_mais_longo == 3, "o aviso real mais longo mede três linhas, mediu %d" % aviso_mais_longo)
	_ok(cortados == 0, "os três avisos reais aparecem inteiros, %d cortados" % cortados)
	_ok(pilha.get_global_rect().end.y <= coluna.get_global_rect().end.y,
		"a pilha de três avisos fecha em %.0f, dentro da coluna que fecha em %.0f" % [
			pilha.get_global_rect().end.y, coluna.get_global_rect().end.y])

	# 2. Aviso de 475 letras: corta em três linhas visíveis, a dica guarda as onze, o cartão para.
	hud.limpar_avisos()
	await process_frame
	var longo := "Trocar para Inteligência Artificial guarda os 120 acumulados em Universidade de Oxford: clique de novo para confirmar. "
	longo = (longo + longo + longo + longo).strip_edges()
	hud.avisar(longo)
	await process_frame
	await process_frame
	var cartao := pilha.get_child(0) as Control
	var rotulo_do_aviso = hud._rotulo_do_aviso(cartao)
	_ok(rotulo_do_aviso.get_line_count() > 3,
		"o aviso de %d letras quebra em %d linhas" % [longo.length(), rotulo_do_aviso.get_line_count()])
	_ok(rotulo_do_aviso.get_visible_line_count() == 3,
		"e o cartão mostra três, veio %d" % rotulo_do_aviso.get_visible_line_count())
	_ok(String(rotulo_do_aviso.tooltip_text) == longo,
		"a dica do aviso guarda as %d letras inteiras" % longo.length())
	_ok(cartao.size.y <= 105.0, "o cartão do aviso longo para em %.0f px" % cartao.size.y)
	_ok(cartao.get_global_rect().encloses(rotulo_do_aviso.get_global_rect()),
		"o rótulo do aviso fica dentro do cartão")
	hud.limpar_avisos()
	await process_frame

	# 3. O painel da cidade estrangeira com o nome mais longo do catálogo.
	var opcoes := []
	for i in itens.size():
		opcoes.append({"id": "item_%d" % i, "nome": String(itens[i]), "tipo": "maravilha",
			"custo": 300, "legado": 2, "felicidade": 1})
	var maravilhas := []
	for i in 2:
		maravilhas.append({"id": "item_%d" % i, "dono": 3, "cidade": 7, "turno": 40 + i})
	hud.mostrar_cidade({
		"id": 7, "nome": cidade_longa, "pop": 12, "felicidade": 4,
		"faixa_felicidade": "Crescendo", "multiplicador_producao": 1.1,
		"producao": 9, "producao_base": 8, "progresso": 120, "custo": 300,
		"turnos_restantes": 20, "dono": 3, "dono_nome": "Estados Unidos",
		"fila": {"id": "item_0", "nome": String(itens[0])},
		"opcoes": opcoes, "maravilhas": maravilhas,
	})
	await process_frame
	await process_frame
	var painel: Control = hud._painel_cidade
	_ok(painel.size.x == 380.0 and painel.size.y == 700.0,
		"o painel da cidade estrangeira fica nos 380 x 700 de sempre, mediu %.0f x %.0f" % [
			painel.size.x, painel.size.y])
	_ok(String(hud._lbl_cid_nome.text) == cidade_longa
		and String(hud._lbl_cid_nome.tooltip_text) == cidade_longa,
		"o nome mais longo do catálogo aparece inteiro e a dica repete o nome: %s" % cidade_longa)
	_ok(hud._lbl_cid_nome.clip_text
		and hud._lbl_cid_nome.text_overrun_behavior != TextServer.OVERRUN_NO_TRIMMING,
		"e o nome corta com reticências se um dia não couber")
	var fora := _rotulos_fora_do(painel)
	_ok(fora == 0, "o painel da cidade mais longa não deixa %d rótulo fora" % fora)
	_ok(String(hud._lbl_cid_fila_nome.text) == String(itens[0])
		and String(hud._lbl_cid_fila_nome.tooltip_text) == String(itens[0]),
		"a fila escreve o item mais longo do catálogo e a dica guarda o nome: %s" % String(itens[0]))
	var linhas := 0
	var sem_dica := 0
	var sem_reticencias := 0
	for no in painel.find_children("*", "Button", true, false):
		var botao := no as Button
		var item_id := String(botao.get_meta("item_id", ""))
		if item_id == "":
			continue
		linhas += 1
		for filho in botao.get_children():
			var rotulo := filho as Label
			if rotulo == null or String(rotulo.text) == "":
				continue
			var papel := String(rotulo.get_meta("papel", ""))
			if papel != "" and papel != "detalhe":
				continue
			if String(rotulo.tooltip_text) != String(rotulo.text):
				sem_dica += 1
			if not rotulo.clip_text or rotulo.text_overrun_behavior == TextServer.OVERRUN_NO_TRIMMING:
				sem_reticencias += 1
	_ok(linhas == itens.size(), "as %d linhas de opção abrem nome e conta, veio %d" % [
		itens.size(), linhas])
	_ok(sem_dica == 0, "toda linha de opção guarda o texto inteiro na dica, %d sem" % sem_dica)
	_ok(sem_reticencias == 0, "e toda linha de opção corta com reticências em vez de vazar, %d sem" % sem_reticencias)
	var notas := 0
	var notas_sem_teto := 0
	for no in painel.find_children("*", "Label", true, false):
		var rotulo := no as Label
		if rotulo.get_parent() is MarginContainer and String(rotulo.text).strip_edges() != "":
			notas += 1
			if rotulo.max_lines_visible != 2 or String(rotulo.tooltip_text) != String(rotulo.text) \
					or rotulo.get_visible_line_count() > 2:
				notas_sem_teto += 1
	_ok(notas >= 1 and notas_sem_teto == 0,
		"as %d notas da lista param em duas linhas com a dica inteira, %d sem" % [notas, notas_sem_teto])
	# O mesmo painel com um nome de 68 letras: o corte tem de aparecer com reticências e dica.
	var nome_absurdo := "Piedras Negras do Sul, a cidade que virou capital do império inteiro"
	hud.mostrar_cidade({
		"id": 7, "nome": nome_absurdo, "pop": 12, "felicidade": 4,
		"faixa_felicidade": "Crescendo", "multiplicador_producao": 1.1,
		"producao": 9, "producao_base": 8, "progresso": 120, "custo": 300,
		"turnos_restantes": 20, "dono": 3, "dono_nome": "Estados Unidos",
		"fila": {"id": "item_0", "nome": String(itens[0])},
		"opcoes": opcoes, "maravilhas": maravilhas,
	})
	await process_frame
	await process_frame
	_ok(String(hud._lbl_cid_nome.text) == nome_absurdo
		and String(hud._lbl_cid_nome.tooltip_text) == nome_absurdo,
		"o nome de %d letras fica inteiro no texto e na dica" % nome_absurdo.length())
	_ok(hud._lbl_cid_nome.get_visible_line_count() == 1
		and hud._lbl_cid_nome.text_overrun_behavior != TextServer.OVERRUN_NO_TRIMMING,
		"e o rótulo de uma linha corta com reticências em vez de crescer")
	fora = _rotulos_fora_do(painel)
	_ok(fora == 0, "com o nome de %d letras o painel também não deixa %d rótulo fora" % [
		nome_absurdo.length(), fora])
	hud.esconder_cidade()
	await process_frame

	# 4. A promessa da diplomacia: 149 letras em duas linhas, com dica, e o bloco de baixo sobe.
	var proposta := "não atacar Roma por dez turnos e entregar 40 de ouro se o outro povo declarar guerra primeiro, com o tratado valendo até o fim da era atual"
	hud.mostrar_diplomacia({
		"id": 2, "nome": "Estados Unidos", "dono_nome": "Estados Unidos",
		"lider": "Gamal Abdel Nasser, o Senhor do Canal",
		"estado": "paz", "promessa": {"estado": "nenhuma"},
		"promessa_proposta": proposta, "acoes": {}, "motivos": [],
	})
	await process_frame
	await process_frame
	var promessa: Label = hud._lbl_dip_promessa
	_ok(promessa.get_line_count() == 2 and promessa.get_visible_line_count() == 2,
		"a promessa de %d letras cabe em duas linhas e aparece inteira" % String(promessa.text).length())
	_ok(String(promessa.tooltip_text) == String(promessa.text),
		"a dica da promessa guarda a frase inteira, %d letras" % String(promessa.text).length())
	_ok(promessa.size.y <= 40.0 and hud._altura_do_texto_da_promessa() <= 40.0,
		"o rótulo para em %.0f px e a altura que o cartão reserva, em %.0f" % [
			promessa.size.y, hud._altura_do_texto_da_promessa()])
	hud.esconder_diplomacia()
	await process_frame
	# A mesma promessa em dobro, 299 letras e quatro linhas: o corte tem de morder e o bloco
	# de baixo (PROMESSA, tratado, segredo) sobe junto, sem sobreposição.
	hud.mostrar_diplomacia({
		"id": 2, "nome": "Estados Unidos", "dono_nome": "Estados Unidos",
		"lider": "Gamal Abdel Nasser, o Senhor do Canal",
		"estado": "paz", "promessa": {"estado": "nenhuma"},
		"promessa_proposta": proposta + ", " + proposta, "acoes": {}, "motivos": [],
	})
	await process_frame
	await process_frame
	_ok(promessa.get_line_count() > 2 and promessa.get_visible_line_count() == 2,
		"a promessa de %d letras quebra em %d linhas e mostra duas" % [
			String(promessa.text).length(), promessa.get_line_count()])
	_ok(promessa.size.y <= 40.0 and hud._altura_do_texto_da_promessa() <= 40.0,
		"com o corte o rótulo para em %.0f px e o cartão reserva %.0f" % [
			promessa.size.y, hud._altura_do_texto_da_promessa()])
	_ok(String(promessa.tooltip_text) == String(promessa.text),
		"a dica guarda as %d letras inteiras" % String(promessa.text).length())
	_ok(hud._lbl_dip_promessa_rotulo.position.y >= promessa.position.y + promessa.size.y,
		"o rótulo PROMESSA começa em %.0f, depois do texto que fecha em %.0f" % [
			hud._lbl_dip_promessa_rotulo.position.y, promessa.position.y + promessa.size.y])
	hud.esconder_diplomacia()
	await process_frame

	# 5. O texto do progresso: nove linhas viram quatro, o cartão para em 132 px e a dica fica.
	var linhas_do_progresso := []
	for i in 9:
		linhas_do_progresso.append("Linha %d do caminho da vitória com texto comprido para medir o teto" % i)
	var texto_do_progresso: String = "\n".join(linhas_do_progresso)
	hud.mostrar_tutorial({"progresso": "1 de 5", "texto": texto_do_progresso})
	await process_frame
	await process_frame
	var prog: Control = hud._painel_prog
	var rotulo_prog: Label = hud._lbl_prog_texto
	_ok(rotulo_prog.get_line_count() > 4 and rotulo_prog.get_visible_line_count() == 4,
		"o progresso de %d linhas mostra quatro, veio %d" % [
			rotulo_prog.get_line_count(), rotulo_prog.get_visible_line_count()])
	_ok(prog.size.y <= 132.0 and prog.get_global_rect().end.y <= 600.0,
		"o cartão do progresso para em %.0f px e fecha em %.0f, abaixo do cartão da unidade" % [
			prog.size.y, prog.get_global_rect().end.y])
	_ok(String(rotulo_prog.tooltip_text) == texto_do_progresso,
		"a dica do progresso guarda as %d linhas inteiras" % linhas_do_progresso.size())

	# 6. O cartão do fim: o texto real tem quatro linhas e não corta; o absurdo corta em sete.
	hud.mostrar_fim("derrota", "Estados Unidos venceu por dominação", {
		"legado": {0: 10, 1: 4},
		"progresso": {"ciencia": {"tem": 3, "falta": 2}, "cultura": {"tem": 9, "falta": 3}},
	})
	await process_frame
	await process_frame
	var fim: Label = hud._lbl_fim_motivo
	_ok(fim.get_line_count() == 4 and fim.get_visible_line_count() == 4,
		"o texto real do fim tem quatro linhas e aparece inteiro, veio %d de %d" % [
			fim.get_visible_line_count(), fim.get_line_count()])
	_ok(fim.get_line_count() <= hud.LINHAS_DO_FIM,
		"que cabem no teto de %d linhas da caixa do cartão" % hud.LINHAS_DO_FIM)
	var motivo_absurdo := ""
	for i in 30:
		motivo_absurdo += "Estados Unidos venceu por dominação "
	motivo_absurdo = motivo_absurdo.strip_edges()
	hud.mostrar_fim("derrota", motivo_absurdo, {
		"legado": {0: 10, 1: 4},
		"progresso": {"ciencia": {"tem": 3, "falta": 2}, "cultura": {"tem": 9, "falta": 3}},
	})
	await process_frame
	await process_frame
	_ok(fim.get_line_count() > hud.LINHAS_DO_FIM and fim.get_visible_line_count() == hud.LINHAS_DO_FIM,
		"o motivo de %d letras corta em %d linhas visíveis de %d" % [
			motivo_absurdo.length(), fim.get_visible_line_count(), fim.get_line_count()])
	_ok(fim.size.y <= 148.0, "e o rótulo do fim para em %.0f px dos 148 da caixa" % fim.size.y)
	_ok(String(fim.tooltip_text) == String(fim.text),
		"a dica do fim guarda o texto inteiro, %d letras" % String(fim.text).length())
	_ok(hud._painel_fim.get_child(0).get_global_rect().encloses(fim.get_global_rect()),
		"o rótulo do fim fica dentro do cartão de 520 x 340")
	hud.esconder_fim()
	await process_frame

	# 7. Os outros cartões da HUD: o corte com dica não é privilégio do corpo do cartão da
	# cidade. A casa recebe o nome de 68 letras que o HUD aceita (o campo não tem teto de
	# tamanho; quem recusa nome longo é a simulação, em 24), a unidade e a pesquisa levam a
	# dica no nome e no detalhe, e o aviso do renomeio leva a frase inteira.
	hud.esconder_progresso()
	hud.mostrar_cidade({
		"id": 7, "nome": nome_absurdo, "pop": 12, "felicidade": 4,
		"faixa_felicidade": "Crescendo", "multiplicador_producao": 1.1,
		"producao": 9, "producao_base": 8, "progresso": 120, "custo": 300,
		"turnos_restantes": 20, "dono": 0, "dono_nome": "Você",
		"fila": {"id": "item_0", "nome": String(itens[0])},
		"opcoes": opcoes, "maravilhas": [],
	})
	await process_frame
	hud.abrir_renomeio(nome_absurdo)
	await process_frame
	var aviso: Label = hud._lbl_cid_aviso
	_ok(aviso.visible and String(aviso.tooltip_text) == "Enter confirma, Esc cancela"
		and aviso.mouse_filter == Control.MOUSE_FILTER_PASS,
		"o aviso do renomeio leva a frase na dica e aceita o ponteiro")
	hud.recusar_renomeio("Nome recusado: nome longo demais")
	await process_frame
	_ok(String(aviso.text) == "Nome recusado: nome longo demais"
		and String(aviso.tooltip_text) == String(aviso.text)
		and aviso.get_visible_line_count() == 1,
		"a recusa do renomeio fica inteira no texto e na dica")
	hud.fechar_renomeio()
	hud.esconder_cidade()
	await process_frame

	var casa_do_teste := {"existe": true, "alvo": Vector2i(4, 4), "terreno": "planicie",
		"rendimento": {"comida": 2}, "cidade_nome": nome_absurdo, "cidade": 7, "dono": -1,
		"pode_comprar": true, "preco": 0, "motivo": ""}
	hud.mostrar_casa(casa_do_teste)
	await process_frame
	var motivo_da_casa: Label = hud._lbl_casa_motivo
	var largura_do_motivo: float = hud._largura_do_texto(motivo_da_casa)
	_ok(largura_do_motivo > motivo_da_casa.size.x and motivo_da_casa.clip_text
		and motivo_da_casa.text_overrun_behavior != TextServer.OVERRUN_NO_TRIMMING,
		"o motivo da casa com o nome de %d letras mede %.0f px nos %d do rótulo e corta com reticências" % [
			nome_absurdo.length(), largura_do_motivo, int(motivo_da_casa.size.x)])
	_ok(String(motivo_da_casa.tooltip_text) == String(motivo_da_casa.text)
		and motivo_da_casa.mouse_filter == Control.MOUSE_FILTER_PASS,
		"e a dica da casa guarda as %d letras do motivo, com o rótulo aceitando o ponteiro" % String(
			motivo_da_casa.text).length())
	_ok(hud._painel_casa.get_global_rect().encloses(motivo_da_casa.get_global_rect())
		and String(hud._lbl_casa_titulo.tooltip_text) == String(hud._lbl_casa_titulo.text),
		"o motivo fica dentro do cartão da casa e o título também leva dica")
	hud.esconder_casa()
	await process_frame

	hud.mostrar_unidade({"id": 12, "nome": "Trabalhador", "vida": 10, "forca": 0,
		"movimentos": 1, "movimentos_max": 2, "dano": 0})
	await process_frame
	_ok(String(hud._lbl_unid_nome.tooltip_text) == "Trabalhador"
		and hud._lbl_unid_nome.mouse_filter == Control.MOUSE_FILTER_PASS,
		"o nome da unidade no cartão leva dica e aceita o ponteiro")
	_ok(String(hud._lbl_unid_detalhe.tooltip_text) == String(hud._lbl_unid_detalhe.text)
		and String(hud._lbl_unid_detalhe.text).contains("movimentos"),
		"o detalhe da unidade leva a frase inteira na dica")
	hud.esconder_unidade()
	await process_frame

	_ok(String(hud._lbl_pesq_nome.text) != ""
		and String(hud._lbl_pesq_nome.tooltip_text) == String(hud._lbl_pesq_nome.text),
		"o nome da pesquisa no cartão leva a dica junto: %s" % String(hud._lbl_pesq_nome.text))


# ------------------------------------------------------------------ a dica chega ao ponteiro

# Percorre os rótulos com dica do HUD e devolve quantos são e quais não recebem o ponteiro.
# A dica do Godot só abre para o controle que está sob o ponteiro: um Label com
# MOUSE_FILTER_IGNORE nunca recebe o hover, e a dica morre calada. A regra da fatia 4 é
# dupla: rótulo solto carrega a dica com PASS; a linha de opção, que mora dentro de um botão,
# entrega a dica ao botão e segue IGNORE, para o realce e o clique da linha inteira
# continuarem valendo. Então "alcança" é: o próprio rótulo aceita o ponteiro, ou um
# BaseButton acima dele carrega a mesma dica.
func _dicas_que_nao_alcancam() -> Dictionary:
	var com_dica := 0
	var problemas := []
	for n in hud.find_children("*", "Label", true, false):
		var rotulo := n as Label
		var texto := String(rotulo.tooltip_text)
		if texto == "":
			continue
		com_dica += 1
		if rotulo.mouse_filter != Control.MOUSE_FILTER_IGNORE:
			continue
		var coberto := false
		var pai := rotulo.get_parent()
		while pai != null:
			if pai is BaseButton and String((pai as BaseButton).tooltip_text).contains(texto):
				coberto = true
				break
			pai = pai.get_parent()
		if not coberto:
			problemas.append("%s (%d letras)" % [str(rotulo.get_path()), texto.length()])
	return {"com_dica": com_dica, "problemas": problemas}


func _conferir_dica_do_ponteiro() -> void:
	# Fatia 4 do doc 96, o outro lado do corte: reticências sem dica escondem a frase. A
	# varredura pergunta a todo rótulo com dica, em cada estado do HUD, se ele recebe o
	# ponteiro; a linha de opção entrega a dica ao botão; e o ouro, o número que todo turno
	# se confere, tem dica em dia e em dívida.
	var nomes := _nomes_do_catalogo()
	var cidade_longa := String(nomes["cidade"])
	var itens: Array = nomes["itens"]
	var nome_do_item := String(itens[0])
	hud.esconder_menu()
	hud.limpar_avisos()
	hud.esconder_cidade()
	hud.esconder_diplomacia()
	hud.esconder_previsao()
	hud.esconder_fim()
	hud.esconder_progresso()
	await process_frame

	# 1. Menu aberto.
	hud.mostrar_menu(false)
	await process_frame
	var v := _dicas_que_nao_alcancam()
	var problemas: Array = v["problemas"]
	_ok(problemas.is_empty() and int(v["com_dica"]) >= 8,
		"no menu, %d rótulos com dica e %d sem ponteiro" % [int(v["com_dica"]), problemas.size()])
	hud.esconder_menu()

	# 2. Cidade com o nome mais longo do catálogo, fila longa e a linha de opção longa.
	var opcoes := [{"id": "item_0", "nome": nome_do_item, "tipo": "maravilha",
		"custo": 300, "legado": 2, "felicidade": 1}]
	hud.mostrar_cidade({
		"id": 7, "nome": cidade_longa, "pop": 12, "felicidade": 4,
		"faixa_felicidade": "Crescendo", "multiplicador_producao": 1.1,
		"producao": 9, "producao_base": 8, "progresso": 120, "custo": 300,
		"turnos_restantes": 20, "dono": 0, "dono_nome": "Você",
		"fila": {"id": "item_0", "nome": nome_do_item},
		"opcoes": opcoes, "maravilhas": [],
	})
	await process_frame
	await process_frame
	v = _dicas_que_nao_alcancam()
	problemas = v["problemas"]
	_ok(problemas.is_empty() and int(v["com_dica"]) >= 12,
		"na cidade, %d rótulos com dica e %d sem ponteiro" % [int(v["com_dica"]), problemas.size()])

	# A linha de opção: o nome e o detalhe ficam IGNORE, e o botão junta as duas dicas na ordem.
	var painel: Control = hud._painel_cidade
	var rotulo_da_linha: Label = null
	var detalhe_da_linha: Label = null
	for n in painel.find_children("*", "Label", true, false):
		var rotulo := n as Label
		if String(rotulo.text) == nome_do_item and rotulo.mouse_filter == Control.MOUSE_FILTER_IGNORE:
			rotulo_da_linha = rotulo
	if rotulo_da_linha != null:
		for n in rotulo_da_linha.get_parent().get_children():
			if n is Label and String(n.get_meta("papel", "")) == "detalhe":
				detalhe_da_linha = n as Label
	_ok(rotulo_da_linha != null and detalhe_da_linha != null,
		"a linha de opção %s tem nome e detalhe" % nome_do_item)
	var botao_da_linha: BaseButton = null
	if rotulo_da_linha != null:
		botao_da_linha = hud._botao_que_contem(rotulo_da_linha)
	_ok(botao_da_linha != null and botao_da_linha.mouse_filter != Control.MOUSE_FILTER_IGNORE,
		"o botão da linha aceita o ponteiro e é quem carrega a dica")
	if botao_da_linha != null and rotulo_da_linha != null and detalhe_da_linha != null:
		_ok(rotulo_da_linha.mouse_filter == Control.MOUSE_FILTER_IGNORE
			and detalhe_da_linha.mouse_filter == Control.MOUSE_FILTER_IGNORE,
			"o nome e o detalhe da linha seguem IGNORE, para o realce e o clique valerem na linha inteira")
		var esperada := String(rotulo_da_linha.text) + "\n" + String(detalhe_da_linha.text)
		_ok(String(botao_da_linha.tooltip_text) == esperada,
			"o botão da linha traz nome e detalhe na dica: %s" % String(botao_da_linha.tooltip_text).replace("\n", " | "))
		_ok(botao_da_linha.focus_mode == Control.FOCUS_ALL,
			"e a linha continua na ordem do teclado")
	else:
		_ok(false, "a linha de opção não montou; as três provas do botão da linha não rodaram")
	hud.esconder_cidade()
	await process_frame

	# 3. Diplomacia, fim e tutorial: os outros três estados com texto comprido.
	hud.mostrar_diplomacia({
		"id": 2, "nome": "Estados Unidos", "dono_nome": "Estados Unidos",
		"lider": "Gamal Abdel Nasser, o Senhor do Canal",
		"estado": "paz", "promessa": {"estado": "nenhuma"},
		"promessa_proposta": "não atacar Roma por dez turnos",
		"acoes": {}, "motivos": [],
	})
	await process_frame
	await process_frame
	v = _dicas_que_nao_alcancam()
	problemas = v["problemas"]
	_ok(problemas.is_empty() and int(v["com_dica"]) >= 15,
		"na diplomacia, %d rótulos com dica e %d sem ponteiro" % [int(v["com_dica"]), problemas.size()])
	hud.esconder_diplomacia()
	hud.mostrar_fim("derrota", "Estados Unidos venceu por dominação", {
		"legado": {0: 10, 1: 4},
		"progresso": {"ciencia": {"tem": 3, "falta": 2}, "cultura": {"tem": 9, "falta": 3}},
	})
	await process_frame
	await process_frame
	v = _dicas_que_nao_alcancam()
	problemas = v["problemas"]
	_ok(problemas.is_empty() and int(v["com_dica"]) >= 18,
		"no fim, %d rótulos com dica e %d sem ponteiro" % [int(v["com_dica"]), problemas.size()])
	hud.esconder_fim()
	hud.mostrar_tutorial({"progresso": "1 de 5", "texto": "Dica."})
	await process_frame
	await process_frame
	v = _dicas_que_nao_alcancam()
	problemas = v["problemas"]
	_ok(problemas.is_empty() and int(v["com_dica"]) >= 18,
		"no tutorial, %d rótulos com dica e %d sem ponteiro" % [int(v["com_dica"]), problemas.size()])
	hud.esconder_progresso()
	await process_frame

	# 4. O ouro, o número que todo turno se confere: em dia a dica é a frase do grupo; em
	# dívida, a conta por extenso. O else de atualizar zerava as duas e o ouro, o único grupo
	# que o jogador confere todo turno, ficava sem dica nenhuma em partida normal.
	var jogo = JOGO.new()
	_ok(jogo.iniciar(20261201, 34, 24), "a partida de prova começou para a dica do ouro")
	var colono := -1
	for u in jogo.unidades:
		if String(u.tipo) == "colono" and int(u.dono) == 0:
			colono = int(u.id)
			break
	if colono >= 0:
		jogo.executar({"tipo": "fundar", "unidade": colono, "jogador": 0})
	hud.atualizar(jogo, {})
	await process_frame
	var extra_do_ouro: Label = hud._grupos[0]["extra"]
	_ok(String(hud._lbl_ouro.tooltip_text) == hud.DICA_DO_OURO
		and String(extra_do_ouro.tooltip_text) == hud.DICA_DO_OURO
		and String(hud.DICA_DO_OURO) != "",
		"em dia, o ouro e o saldo carregam a frase do grupo na dica: %s" % String(hud._lbl_ouro.tooltip_text))
	v = _dicas_que_nao_alcancam()
	problemas = v["problemas"]
	_ok(problemas.is_empty() and int(v["com_dica"]) >= 18,
		"na barra do topo, %d rótulos com dica e %d sem ponteiro" % [int(v["com_dica"]), problemas.size()])

	# Dívida: a manutenção morde. A mesma partida ganha cópias de uma unidade militar até o
	# saldo ficar negativo; o número do ouro fica vermelho e a dica vira a conta por extenso.
	var modelo_militar: Dictionary = {}
	for u in jogo.unidades:
		if int(u.dono) == 0 and String(u.tipo) != "colono":
			if int(jogo.catalogo_unidades.get(String(u.tipo), {}).get("manutencao", 0)) > 0:
				modelo_militar = u.duplicate(true)
				break
	if not modelo_militar.is_empty():
		for i in 60:
			var copia: Dictionary = modelo_militar.duplicate(true)
			copia["id"] = 9000 + i
			jogo.unidades.append(copia)
	hud.atualizar(jogo, {})
	await process_frame
	var manutencao := int(jogo.manutencao_do_dono(0))
	var liquido := int(jogo.rendimento(0).ouro) - manutencao
	_ok(liquido < 0, "com %d unidades o saldo da prova fica negativo: %d por turno" % [
		jogo.unidades.size(), liquido])
	var conta := "Manutenção de %d por turno: sobram %d de ouro." % [manutencao, liquido]
	_ok(String(hud._lbl_ouro.tooltip_text) == conta and String(extra_do_ouro.tooltip_text) == conta,
		"em dívida, a dica do ouro traz a conta por extenso: %s" % String(hud._lbl_ouro.tooltip_text))
	v = _dicas_que_nao_alcancam()
	_ok((v["problemas"] as Array).is_empty(),
		"em dívida, os %d rótulos com dica continuam alcançando o ponteiro" % int(v["com_dica"]))

