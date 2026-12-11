extends SceneTree

# Mede, resolucao por resolucao, o que o stretch do projeto e a camera entregam de verdade:
# altura da barra superior e o quanto ela e da tela, passo do hexe em pixels da janela, quantos
# centros de casa caem dentro da tela e o vaivem do clique (tela -> raio -> casa -> tela).
# Salva uma captura por resolucao em build/escala-<largura>x<altura>.png.
#
# Roda na janela de verdade: --headless nao desenha nem captura.
#   Godot_v4.7.2-stable_win64_console.exe --path . --script tools/medir_escala.gd --medir-escala
#
# A coluna de referencia e 1600x900, a base do projeto: a contagem de hexes das outras
# resolucoes tem que ficar dentro de 8% dela. No fim ele alterna para tela cheia e volta para a
# base, para provar que o fator de escala nao fica errado depois da troca. Sai com codigo 1 se
# estourar.
#
# Desde a rodada do fator de interface as colunas do fim medem o que o fator fez com o 2D: o
# quadro logico antes e depois, o fator que o rig mandou e o que o motor aplicou, a altura
# logica que sobra contra a altura que os paineis fixos do HUD precisam, e a relacao hexe/barra.
# Quatro condicoes derrubam a medicao: o motor nao aplicar o fator que o rig mandou, o fator passar
# do que os paineis fixos deixam, algum painel estourar a borda de baixo, e a relacao sair de 1,68
# em mais de 5%. A ultima e a que denuncia o teto do fator quando ele segura a interface: antes
# desta rodada, em 3166x1323, o mundo crescia 1,140 e o cartao de tecnologia de 840 px so deixava a
# interface crescer 1,071, entao a relacao ficava em 1,787 e a linha falhava. Com o cartao adaptativo
# e o teto em 900/780 = 1,1538 a interface cresce 1,1395 e a relacao volta a 1,68.
#
# A coluna escala_img e a regua da imagem, nao do motor: a largura do ambar do botao de turno
# medida pixel a pixel, dividida pelos 278 logicos de dentro da borda. E as colunas botao_* levam
# a comparacao pedida pelo dono: os quatro cantos do ambar medidos na captura contra os mesmos
# quatro cantos segundo a caixa que o motor declara para o botao (get_global_rect), em px da
# janela. Erro acima de 3 px em qualquer borda derruba a linha, com o numero na mensagem.
#
# Com --ponteiro ele tambem move o cursor do sistema por cinco pontos fisicos da janela e imprime
# a casa que o proprio jogo escolhe, para comparar antes e depois do fator.
#
# Com --calibrar, antes da tabela, varre o fov em 3166x1323 e imprime a contagem de hexes de
# cada valor: e assim que se acha a regra do enquadramento em camera_rig.gd por medicao.
# Com --so-calibrar ele para depois da varredura.

const RESOLUCOES := [
	# Abaixo do piso de janela de scripts/ui/escala.gd de propósito: é a linha que mostra o que o
	# piso evita (o texto de 12 unidades cai para 4,8 px físicos). A ferramenta desfaz o piso antes
	# de pedir o tamanho, senão o pedido sairia 1280x720.
	Vector2i(640, 360),
	Vector2i(1280, 720),
	Vector2i(1600, 900),
	Vector2i(1920, 1080),
	Vector2i(2560, 1440),
	Vector2i(3166, 1323),
	Vector2i(3840, 2160),
]
# Resolucoes do relato do dono, medidas a parte para a conversa com ele.
const EXTRAS := [
	Vector2i(2410, 1439),
]
const BASE := Vector2i(1600, 900)
const PASTA := "res://build/"
const TOLERANCIA := 8.0
# Relacao entre o passo do hexe e a altura da barra na base 1600x900 (94,3 / 56,0 = 1,68). E a
# relacao que o fator de interface tem que manter em qualquer resolucao: se a interface cresce
# menos que o mundo, o texto e os cartoes encolhem aos olhos do dono.
const ALVO_HEX_POR_BARRA := 1.68
const TOLERANCIA_HEX_POR_BARRA := 0.05
# Paineis do HUD que precisam caber inteiros no quadro logico: cartoes com ancora fixa, que
# crescem para baixo. Os que sao cortina de tela cheia (_painel_fim, _painel_pn e _painel_menu,
# com PRESET_FULL_RECT) ficam de fora porque por desenho ocupam o quadro todo, e os dois ancorados
# no rodape (_cartao_unidade e _cartao_previa) tambem, porque a borda deles anda com a tela. O da
# diplomacia cresce por medida (numero de civilizacoes), entao ele e aberto antes de ser lido.
# O _painel_menu entrou nesta lista em 11/12/2026: ele e PRESET_FULL_RECT como as outras duas
# cortinas, e enquanto ficou na lista era ele que o teste 2 media, com 900 de altura na base e
# 790,3 na tela cheia, ou seja, sempre a altura da janela. A capacidade virava altura da janela
# dividida pela altura da janela e o teste 2 nao podia reprovar nada. Quem segura o fator e o
# painel da cidade, 772.
const CARTOES := [
	"_cartao_tec",
	"_cartao_dip",
	"_painel_cidade",
	"_painel_casa",
	"_painel_prog",
]
# Piso do menor texto do HUD, em unidades lógicas: 12, o mesmo número que o TEXTO_MINIMO de
# tools/teste_acessibilidade.gd confere. O menor token de scripts/ui/tokens.gd é TEXTO_1 = 13, então
# medir pelo piso é o caso pior. A coluna texto_px multiplica este valor pela escala medida do 2D,
# que é o px físico por unidade lógica.
const TEXTO_MINIMO_LOGICO := 12.0
# Largura logica do botao de turno, a regua do fator medido na imagem: scripts/hud.gd posiciona o
# botao com 280 px de offset_left a offset_right, entao 280 e a caixa que o motor escalou. O ambar
# que a captura mostra e a caixa menos a borda clara de 1 px de cada lado, entao a regua da largura
# do ambar e 278 e a do meio de cada borda e a borda do retangulo mais 1.
const LARGURA_DO_BOTAO := 280.0
const BORDA_DO_BOTAO := 1.0
# Tolerancia entre o ambar medido na imagem e a caixa que o motor declara, em px da janela: 3 px
# cobrem o canto arredondado (raio 4) e o antisserrilhado da beirada. Era 0,02 no fator, que em
# 2560x1440 valia 5,6 px: dava para errar uma borda inteira sem a ferramenta reclamar.
const TOLERANCIA_DO_BOTAO_PX := 3.0

var cena: Node
var rig
var hud
var grid
var calibrando := false
var falhas := 0
var hexes_da_base := 0
var linha_da_base := {}
# Piso de janela lido do jogo (scripts/ui/escala.gd), antes de a ferramenta desfazê-lo.
var piso_da_janela := Vector2i.ZERO


func _initialize() -> void:
	# A cena precisa do primeiro quadro para ter viewport, camera e HUD de verdade.
	_rodar.call_deferred()


func _rodar() -> void:
	calibrando = OS.get_cmdline_args().has("--calibrar")
	await process_frame
	var packed: PackedScene = load("res://main.tscn")
	cena = packed.instantiate()
	get_root().add_child(cena)
	await process_frame
	rig = cena.get("rig")
	hud = cena.get("hud")
	grid = cena.get("grid")
	if rig == null or grid == null:
		print("escala: a cena nao entregou camera nem grade")
		quit(1)
		return

	print("escala: base 1600x900, tolerancia %.0f%% na contagem de hexes" % TOLERANCIA)
	if calibrando:
		await _calibrar()
		if OS.get_cmdline_args().has("--so-calibrar"):
			quit(0)
			return

	print("pedida;janela;aspecto;logico;escala;barra_logica;barra_px;barra_pct;barra_largura_logica;barra_largura_pct;hex_px;hex_px_por_altura;hexes;desvio_hexes;fov;fator;vaivem;vaivem_vizinhos;vaivem_longe;vaivem_px;escala_img;barra_img_px;botao_motor_px;botao_img_px;botao_erro_px;botao_esq_motor_px;botao_esq_img_px;botao_dir_motor_px;botao_dir_img_px;captura;imagem;fator_interface;largura_antes;altura_antes;largura_logica;altura_logica;escala_do_motor;escala_da_interface;altura_necessaria;altura_disponivel;folga;cartao_mais_alto;hex_por_barra;texto_px")
	# Metro do fator de escala medido na imagem: a régua é a largura lógica do âmbar do botão de
	# turno, que é LARGURA_DO_BOTAO menos a borda clara de 1 px de cada lado. Assim cada linha da
	# tabela compara o fator que a captura mostra com o fator que o motor diz, sem depender de a
	# janela caber na base, e as colunas botao_* comparam borda por borda, em px da janela, o
	# âmbar medido com a caixa que o motor declara para o mesmo botão.
	# O modo janela é forçado antes de redimensionar porque o jogo abre em tela cheia nesta máquina
	# e, cheio, o window_set_size não muda nada: as oito linhas saíam todas em 3440x1440 e a tabela
	# media a mesma tela oito vezes. É o que _conferir_tela_cheia já faz ao voltar.
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(BASE)
	for i in range(8):
		await process_frame

	var linhas := []
	for resolucao in RESOLUCOES:
		var linha := await _medir(resolucao, "", true)
		if resolucao == BASE:
			hexes_da_base = int(linha["hexes"])
			linha_da_base = linha
		linhas.append(linha)
	for resolucao in EXTRAS:
		linhas.append(await _medir(resolucao, "-janela-do-dono", true))

	for linha in linhas:
		var desvio := 0.0
		if hexes_da_base > 0:
			desvio = 100.0 * (float(linha["hexes"]) - float(hexes_da_base)) / float(hexes_da_base)
		linha["desvio"] = desvio
		_imprimir_linha(linha)
		if absf(desvio) > TOLERANCIA:
			falhas += 1

	await _conferir_tela_cheia(linhas)
	if OS.get_cmdline_args().has("--ponteiro"):
		await _conferir_ponteiro()

	print("hexes na base 1600x900: %d" % hexes_da_base)
	print("falhas: %d" % falhas)
	if falhas == 0:
		print("RESULTADO: ok")
	else:
		print("RESULTADO: falha")
	quit(0 if falhas == 0 else 1)


# Varre o fov com a camera parada (sem o _process do rig reescrever o fov) e imprime a contagem
# de hexes de cada valor. Serve para escolher a regra do enquadramento em camera_rig.gd.
func _calibrar() -> void:
	DisplayServer.window_set_size(Vector2i(3166, 1323))
	for i in range(12):
		await process_frame
	rig.set_process(false)
	var logico := get_root().get_visible_rect().size
	print("calibragem em %dx%d, logico %.0fx%.0f, base 275 hexes" % [DisplayServer.window_get_size().x, DisplayServer.window_get_size().y, logico.x, logico.y])
	for grau in [33.0, 33.2, 33.4, 33.6, 33.8, 34.0, 34.5, 35.0, 36.0, 37.0, 38.0]:
		rig.cam.fov = grau
		await process_frame
		await process_frame
		print("calibragem: fov %.1f hexes %d" % [grau, _contar_hexes(logico)])
	rig.set_process(true)


func _medir(pedida: Vector2i, sufixo: String, redimensionar: bool) -> Dictionary:
	# O piso de janela de escala.gd é regra para o jogador, e a ferramenta mede tamanho pequeno de
	# propósito: lê o piso do próprio jogo (para a conta do texto mínimo, sem repetir o número) e o
	# desfaz antes de pedir o tamanho. Sem isso o pedido de 640x360 sairia 1280x720 e a medida
	# mentiria.
	if piso_da_janela == Vector2i.ZERO:
		piso_da_janela = get_root().min_size
		print("escala: piso de janela lido do jogo: %dx%d (texto minimo %.1f px fisicos nele)" % [
			piso_da_janela.x, piso_da_janela.y,
			TEXTO_MINIMO_LOGICO * minf(float(piso_da_janela.x) / float(BASE.x),
				float(piso_da_janela.y) / float(BASE.y))])
	get_root().min_size = Vector2i(64, 64)
	if redimensionar:
		DisplayServer.window_set_size(pedida)
	# A troca de tamanho chega ao viewport no quadro seguinte, e a camera reajusta o fov no
	# _process do rig: a captura sai depois de alguns quadros, para nao pegar o meio da troca.
	for i in range(12):
		await process_frame
	# Nenhuma cortina de painel pode estar aberta na hora da medida: a captura sairia escura e a
	# barra e o botao de turno ficariam escondidos atras dela.
	if hud != null and hud.has_method("esconder_tecnologia"):
		hud.call("esconder_tecnologia")
	if hud != null and hud.has_method("esconder_diplomacia"):
		hud.call("esconder_diplomacia")
	for i in range(2):
		await process_frame

	var janela := DisplayServer.window_get_size()
	var logico := get_root().get_visible_rect().size
	var escala := float(janela.y) / maxf(logico.y, 1.0)
	var fov := float(rig.cam.fov)
	var dados := {
		"pedida": pedida,
		"janela": janela,
		"aspecto": float(janela.x) / maxf(float(janela.y), 1.0),
		"logico": logico,
		"escala": escala,
		"barra_logica": 0.0,
		"barra_px": 0.0,
		"barra_largura": 0.0,
		"barra_largura_pct": 0.0,
		"hex_px": 0.0,
		"hexes": 0,
		"vaivem": "",
		"vaivem_vizinhos": 0,
		"vaivem_longe": 0,
		"vaivem_px": 0.0,
		"fov": fov,
		"fator": float(rig.fator_de_enquadramento()),
		"captura": "",
		"imagem": Vector2i.ZERO,
		"escala_img": 0.0,
		"barra_img": 0.0,
		"botao_motor_px": 0.0,
		"botao_img_px": 0.0,
		"botao_erro_px": 0.0,
		"botao_esq_motor_px": 0.0,
		"botao_esq_img_px": 0.0,
		"botao_dir_motor_px": 0.0,
		"botao_dir_img_px": 0.0,
	}
	if hud != null and hud.has_method("retangulo_da_barra"):
		var barra: Rect2 = hud.retangulo_da_barra()
		dados["barra_logica"] = barra.size.y
		dados["barra_px"] = barra.size.y * escala
		# A largura da barra tem de ser a largura logica inteira: e a coluna que prova que a
		# barra nao para mais no meio da tela em resolucao larga.
		dados["barra_largura"] = barra.size.x
		dados["barra_largura_pct"] = 100.0 * barra.size.x / maxf(logico.x, 1.0)
		if dados["barra_largura_pct"] < 99.5:
			print("escala: em %dx%d a barra mede %.1f de %.1f logicos (%.2f%%)" % [
				pedida.x, pedida.y, barra.size.x, logico.x, dados["barra_largura_pct"]])
			falhas += 1
	dados["hex_px"] = _passo_dos_hexes() * escala
	dados["hexes"] = _contar_hexes(logico)
	var vaivem := _vaivem_do_clique(logico)
	dados["vaivem"] = "%d/%d" % [vaivem["acertos"], vaivem["total"]]
	dados["vaivem_vizinhos"] = vaivem["vizinhos"]
	dados["vaivem_longe"] = vaivem["longe"]
	dados["vaivem_px"] = vaivem["pior"]
	if int(vaivem["longe"]) > 0:
		print("escala: %d cliques de %dx%d caíram em casa que não é nem vizinha: o ponteiro e o quadro discordam" % [vaivem["longe"], pedida.x, pedida.y])
		falhas += 1

	var caminho := "%sescala-%dx%d%s.png" % [PASTA, pedida.x, pedida.y, sufixo]
	var imagem := await _capturar(caminho)
	dados["captura"] = caminho
	if imagem != null:
		dados["imagem"] = imagem.get_size()
		var ambar := _medir_o_botao(imagem)
		var largura_botao := int(ambar["largura"])
		if largura_botao > 0:
			var escala_img := float(largura_botao) / (LARGURA_DO_BOTAO - 2.0 * BORDA_DO_BOTAO)
			dados["escala_img"] = escala_img
			dados["barra_img"] = float(dados["barra_logica"]) * escala_img
			# A conferencia do dono: a caixa que o motor declara para o botao, convertida para a
			# janela pelo transform final do viewport, contra o ambar medido na captura. Erro de
			# mais de 3 px em qualquer borda e falha, com as duas medidas na mensagem.
			var conferencia := _conferir_o_botao(ambar)
			dados["botao_motor_px"] = conferencia["motor"]
			dados["botao_img_px"] = conferencia["img"]
			dados["botao_erro_px"] = conferencia["erro"]
			dados["botao_esq_motor_px"] = conferencia["esq_motor"]
			dados["botao_esq_img_px"] = conferencia["esq_img"]
			dados["botao_dir_motor_px"] = conferencia["dir_motor"]
			dados["botao_dir_img_px"] = conferencia["dir_img"]
			if float(conferencia["erro"]) > TOLERANCIA_DO_BOTAO_PX:
				print("escala: em %dx%d o ambar do botao de turno mede %.1f px (de %.1f a %.1f) e a caixa do motor mede %.1f px (de %.1f a %.1f): erro %.1f px acima de %.0f" % [
					pedida.x, pedida.y,
					conferencia["img"], conferencia["esq_img"], conferencia["dir_img"],
					conferencia["motor"], conferencia["esq_motor"], conferencia["dir_motor"],
					conferencia["erro"], TOLERANCIA_DO_BOTAO_PX])
				falhas += 1
		else:
			print("escala: o botao de turno nao foi achado na captura de %dx%d, entao o fator medido na imagem nao saiu" % [pedida.x, pedida.y])
			falhas += 1
		var esperado := Vector2i(janela)
		if imagem.get_size() != esperado:
			print("escala: captura de %s saiu %s, esperado %s" % [caminho, imagem.get_size(), esperado])
			falhas += 1

	# Fator de interface: o numero que o rig mandou, o quanto o 2D realmente cresceu (medido no
	# quadro logico, sem perguntar a Escala) e o que o painel fixo mais alto deixa aplicar.
	var fator_interface := _fator_da_interface()
	# A escala que o motor usaria sem fator nenhum e a regra do stretch "canvas_items": a menor
	# entre largura/1600 e altura/900. Dividindo a escala total do quadro por ela sai o quanto o
	# content_scale_factor cresceu o 2D: e medida, nao conta repetida da mesma fonte.
	var escala_do_motor := minf(float(janela.x) / float(BASE.x), float(janela.y) / float(BASE.y))
	var altura_antes := float(janela.y) / maxf(escala_do_motor, 0.0001)
	var cartoes: Dictionary = await _medir_cartoes()
	dados["fator_interface"] = fator_interface
	dados["largura_antes"] = float(janela.x) / maxf(escala_do_motor, 0.0001)
	dados["altura_antes"] = altura_antes
	dados["largura_logica"] = logico.x
	dados["altura_logica"] = logico.y
	dados["escala_do_motor"] = escala_do_motor
	dados["escala_da_interface"] = escala / maxf(escala_do_motor, 0.0001)
	# A coluna da altura necessaria e o numero que scripts/ui/escala.gd guarda em
	# ALTURA_NECESSARIA: 772 (a cidade, 72 + 700) mais 8 de folga, 780. O cartao de tecnologia nao
	# entra aqui porque encolhe com a tela; a folga de baixo sim, ela conta todos os paineis.
	dados["altura_necessaria"] = cartoes["fixa"]
	dados["altura_disponivel"] = logico.y
	dados["folga"] = logico.y - float(cartoes["altura"])
	dados["cartao_mais_alto"] = cartoes["nome"]
	dados["hex_por_barra"] = float(dados["hex_px"]) / maxf(float(dados["barra_px"]), 0.0001)
	# Texto mínimo em px físicos: 12 unidades lógicas vezes a escala medida do 2D (px por unidade).
	# É a coluna que mostra o que o piso de janela protege, e quanto.
	dados["texto_px"] = TEXTO_MINIMO_LOGICO * escala

	# 1) O motor aplicou o fator que o rig mandou? A conta sai do quadro logico medido.
	if absf(float(dados["escala_da_interface"]) - fator_interface) > 0.004:
		print("escala: em %dx%d o rig mandou fator %.4f e o quadro logico mostra %.4f: o content_scale_factor nao chegou" % [
			pedida.x, pedida.y, fator_interface, dados["escala_da_interface"]])
		falhas += 1
	# 2) O fator passou do que o painel fixo mais alto comporta? O teto e a altura logica sem fator
	# dividida pelo que o painel precisa: 900/772 nas telas de 16:9 e em 3166x1323 e em 3440x1440 de
	# tela cheia, 955/772 em 2410x1439. A conta era 900/840 porque o cartao de tecnologia tinha 840
	# de borda fixa: era ele que segurava a interface em 1,0714 e deixava a relacao hexe/barra em
	# 1,79. Agora o cartao encolhe, o painel mais alto e a cidade em 772, e escala.gd usa 780 para
	# caber a borda do painel com 8 px de folga.
	var capacidade := altura_antes / maxf(float(cartoes["fixa"]), 1.0)
	if fator_interface > capacidade + 0.004:
		print("escala: em %dx%d o fator da interface e %.4f, mas o painel %s termina em %.1f e so deixa %.4f (%.1f/%.1f)" % [
			pedida.x, pedida.y, fator_interface, cartoes["nome_fixa"], cartoes["fixa"],
			capacidade, altura_antes, cartoes["fixa"]])
		falhas += 1
	# 3) Algum cartao estourou a borda de baixo do quadro logico?
	if float(dados["folga"]) < -0.5:
		print("escala: em %dx%d o cartao %s termina em %.1f e a altura logica e %.1f: estoura %.1f" % [
			pedida.x, pedida.y, cartoes["nome"], cartoes["altura"], logico.y, -float(dados["folga"])])
		falhas += 1
	# 4) A relacao hexe/barra voltou para a da base? Se o teto do fator segura a interface, ela
	# sobe, e a mensagem diz exatamente quanto cada lado cresceu.
	if absf(float(dados["hex_por_barra"]) - ALVO_HEX_POR_BARRA) > ALVO_HEX_POR_BARRA * TOLERANCIA_HEX_POR_BARRA:
		print("escala: em %dx%d o hexe mede %.3f barras (alvo %.2f, tolerancia %.0f%%): o mundo cresceu %.4f e a interface %.4f" % [
			pedida.x, pedida.y, dados["hex_por_barra"], ALVO_HEX_POR_BARRA,
			100.0 * TOLERANCIA_HEX_POR_BARRA, float(dados["fator"]), fator_interface])
		falhas += 1
	return dados


func _imprimir_linha(linha: Dictionary) -> void:
	var janela: Vector2i = linha["janela"]
	var logico: Vector2 = linha["logico"]
	var barra_px: float = linha["barra_px"]
	var imagem: Vector2i = linha["imagem"]
	# hex_px_por_altura: passo do hexe dividido pela altura da janela, corrigido pelo fov. Se o
	# enquadramento so depende do aspecto, esta coluna fica constante em todas as resolucoes.
	var por_altura := float(linha["hex_px"]) * tan(deg_to_rad(float(linha["fov"])) * 0.5) / maxf(float(janela.y), 1.0)
	print("%dx%d;%dx%d;%.3f;%.0fx%.0f;%.4f;%.1f;%.1f;%.2f;%.1f;%.2f;%.1f;%.5f;%d;%.1f;%.2f;%.3f;%s;%d;%d;%.2f;%.3f;%.1f;%.1f;%.1f;%.1f;%.1f;%.1f;%.1f;%.1f;%s;%dx%d;%.4f;%.1f;%.1f;%.1f;%.1f;%.4f;%.4f;%.1f;%.1f;%.1f;%s;%.3f;%.2f" % [
		linha["pedida"].x, linha["pedida"].y,
		janela.x, janela.y,
		linha["aspecto"],
		logico.x, logico.y,
		linha["escala"],
		linha["barra_logica"], barra_px,
		100.0 * barra_px / maxf(float(janela.y), 1.0),
		linha["barra_largura"], linha["barra_largura_pct"],
		linha["hex_px"], por_altura, linha["hexes"], linha["desvio"],
		linha["fov"], linha["fator"],
		linha["vaivem"], linha["vaivem_vizinhos"], linha["vaivem_longe"], linha["vaivem_px"],
		linha["escala_img"], linha["barra_img"],
		linha["botao_motor_px"], linha["botao_img_px"], linha["botao_erro_px"],
		linha["botao_esq_motor_px"], linha["botao_esq_img_px"],
		linha["botao_dir_motor_px"], linha["botao_dir_img_px"],
		linha["captura"], imagem.x, imagem.y,
		linha["fator_interface"],
		linha["largura_antes"], linha["altura_antes"],
		linha["largura_logica"], linha["altura_logica"],
		linha["escala_do_motor"], linha["escala_da_interface"],
		linha["altura_necessaria"], linha["altura_disponivel"], linha["folga"],
		linha["cartao_mais_alto"], linha["hex_por_barra"], linha["texto_px"],
	])


# O fator que a Escala diz estar aplicando ao 2D. Antes da rodada do fator de interface ela nao
# tinha esse metodo, e a coluna lia 1,0, que era a verdade daquele binario.
func _fator_da_interface() -> float:
	var escala := get_root().get_node_or_null("Escala")
	if escala != null and escala.has_method("fator"):
		return float(escala.call("fator"))
	return 1.0


# Altura logica que o HUD precisa: a maior borda de baixo entre os cartoes que crescem para baixo
# a partir de uma ancora fixa, com os paineis abertos, porque um cartao fechado nao tem tamanho
# de verdade. Os dois ancorados no rodape (_cartao_unidade e _cartao_previa) ficam de fora: a
# borda deles anda com a tela, entao nunca sao eles que limitam o fator.
#
# O cartao de tecnologia entrou noutra familia: desde a rodada do slot tela-larga ele encolhe com
# o quadro logico (scripts/hud.gd, altura_do_cartao_tec), entao a borda dele acompanha a altura da
# tela e nao e ele que limita o fator. Por isso a conta sai duas: "altura" e a maior borda de
# todos os paineis, a que prova que nada estoura a borda de baixo, e "fixa" e a maior entre os de
# ancora fixa, a que o fator tem de respeitar. Em 1600x900 as duas sao 780 e 772; em 3166x1323 sao
# 773,8 e 772.
func _medir_cartoes() -> Dictionary:
	if hud == null:
		return {"altura": 0.0, "nome": "nenhum", "fixa": 0.0, "nome_fixa": "nenhum"}
	var alvo: Vector3 = rig.target
	var distancia: float = rig.distance
	# Abre pelos metodos do HUD, com os dados que o proprio main monta, e fecha no fim com
	# esconder_*: alternar depende do estado e ja deixou cortina aberta na captura seguinte.
	if cena.has_method("_dados_da_tecnologia") and hud.has_method("mostrar_tecnologia"):
		hud.call("mostrar_tecnologia", cena.call("_dados_da_tecnologia"))
	if cena.has_method("_dados_da_diplomacia") and hud.has_method("mostrar_diplomacia"):
		hud.call("mostrar_diplomacia", cena.call("_dados_da_diplomacia"))
	for i in range(4):
		await process_frame
	var altura := 0.0
	var nome := "nenhum"
	var fixa := 0.0
	var nome_fixa := "nenhum"
	var bordas := PackedStringArray()
	for chave in CARTOES:
		if chave == "_cartao_unidade" or chave == "_cartao_previa":
			continue
		var painel = hud.get(chave)
		if painel == null or not (painel is Control):
			continue
		var controle := painel as Control
		var tamanho := controle.size
		if tamanho.y < 100.0 or tamanho.x < 100.0:
			continue
		var fundo := controle.get_global_rect().end.y
		var marcacao := ""
		if chave == "_cartao_tec":
			marcacao = " (adaptativo)"
		bordas.append("%s=%.1f%s" % [chave, fundo, marcacao])
		if fundo > altura:
			altura = fundo
			nome = chave
		if chave != "_cartao_tec" and fundo > fixa:
			fixa = fundo
			nome_fixa = chave
	print("cartoes: " + ", ".join(bordas) + "; necessario fixo %.1f (%s)" % [fixa, nome_fixa])
	if hud.has_method("esconder_tecnologia"):
		hud.call("esconder_tecnologia")
	if hud.has_method("esconder_diplomacia"):
		hud.call("esconder_diplomacia")
	rig.target = alvo
	rig.distance = distancia
	return {"altura": altura, "nome": nome, "fixa": fixa, "nome_fixa": nome_fixa}


# Ponteiro: move o cursor do sistema para cinco pontos fisicos da janela e le a casa que o
# proprio jogo escolhe em main.gd:_update_hover. A lista tem de ser identica antes e depois do
# fator de interface: o raio sai do ponto logico e o quadro logico mudou de tamanho, entao se as
# duas contas nao se cancelarem a casa muda. No fim prova que um botao 2D responde no ponto em
# que ele e desenhado.
func _conferir_ponteiro() -> void:
	DisplayServer.window_set_size(Vector2i(3166, 1323))
	# O cursor do sistema para na borda da tela: com a janela no canto de cima, qualquer ponto
	# dela pode ser alcancado (a tela do dono mede 3440x1440).
	DisplayServer.window_set_position(Vector2i(0, 0))
	for i in range(14):
		await process_frame
	var janela := DisplayServer.window_get_size()
	var logico := get_root().get_visible_rect().size
	print("ponteiro: janela %dx%d em %s, logico %.1fx%.1f, fator da interface %.4f" % [
		janela.x, janela.y, str(DisplayServer.window_get_position()),
		logico.x, logico.y, _fator_da_interface()])
	var fracoes := [
		Vector2(0.12, 0.20),
		Vector2(0.30, 0.35),
		Vector2(0.50, 0.50),
		Vector2(0.70, 0.72),
		Vector2(0.86, 0.28),
	]
	for fracao in fracoes:
		var fisico: Vector2 = Vector2(janela) * fracao
		Input.warp_mouse(fisico)
		for i in range(4):
			await process_frame
		var lido := get_root().get_mouse_position()
		var casa := _casa_do_ponteiro()
		print("ponteiro: fisico=(%.0f,%.0f) lido=(%.2f,%.2f) casa=(%d,%d)" % [
			fisico.x, fisico.y, lido.x, lido.y, casa.x, casa.y])
	var botao := hud.get("_btn_turno") as Control
	if botao != null:
		var centro: Vector2 = botao.get_global_rect().get_center()
		var alvo: Vector2 = get_root().get_final_transform() * centro
		Input.warp_mouse(alvo)
		# warp_mouse move o cursor do sistema, mas o HUD so acende com um evento de movimento:
		# o evento entra em coordenada fisica, como o que vem do sistema operacional.
		var movimento := InputEventMouseMotion.new()
		movimento.position = alvo
		movimento.global_position = alvo
		Input.parse_input_event(movimento)
		for i in range(4):
			await process_frame
		var lido := get_root().get_mouse_position()
		var sob := get_root().gui_get_hovered_control()
		var nome := "nenhum"
		if sob != null:
			nome = String(sob.name)
		print("ponteiro: botao de turno em (%.1f,%.1f) logicos = (%.0f,%.0f) fisicos, cursor lido em (%.1f,%.1f), hovered=%s, sob=%s" % [
			centro.x, centro.y, alvo.x, alvo.y, lido.x, lido.y,
			str(botao.is_hovered()), nome])


# A casa que o jogo escolhe para o cursor: chama o _update_hover do main e le o hovered dele. Se
# a cena nao tiver o marcador (tela de titulo), faz o mesmo raio na grade, sem o realce.
func _casa_do_ponteiro() -> Vector2i:
	if cena.has_method("_update_hover") and cena.get("hover_marker") != null:
		cena.call("_update_hover")
		return cena.get("hovered")
	var mouse := get_root().get_mouse_position()
	var raio: Array = rig.ray_from_screen(mouse)
	return grid.tile_at_ray(raio[0], raio[1])


# Passo do hexe: distancia entre o centro de duas casas vizinhas projetadas na tela. Pega a casa
# mais perto do centro da tela e um vizinho dela que caiba na tela, para o numero nao depender de
# casa sorteada nem de casa cortada na borda.
func _passo_dos_hexes() -> float:
	var cam: Camera3D = rig.cam
	var logico := get_root().get_visible_rect().size
	var centro := logico * 0.5
	var quadro := Rect2(Vector2.ZERO, logico)
	var melhor := Vector2i(-999, -999)
	var melhor_d := INF
	for chave in grid.tiles.keys():
		var casa: Vector2i = chave
		var tela := cam.unproject_position(grid.tile_to_world(casa.x, casa.y))
		var d := tela.distance_squared_to(centro)
		if d < melhor_d:
			melhor_d = d
			melhor = casa
	if melhor.x == -999:
		return 0.0
	var origem := cam.unproject_position(grid.tile_to_world(melhor.x, melhor.y))
	for vizinho in grid.neighbors(melhor):
		var tela: Vector2 = cam.unproject_position(grid.tile_to_world(vizinho.x, vizinho.y))
		if quadro.has_point(tela):
			return origem.distance_to(tela)
	return 0.0


# Quantos centros de casa caem dentro da tela. A barra superior cobre a faixa de cima, mas a
# conta vale igual para todas as resolucoes, entao a comparacao entre elas continua justa.
func _contar_hexes(logico: Vector2) -> int:
	var quadro := Rect2(Vector2.ZERO, logico)
	var cam: Camera3D = rig.cam
	var total := 0
	for chave in grid.tiles.keys():
		var casa: Vector2i = chave
		if quadro.has_point(cam.unproject_position(grid.tile_to_world(casa.x, casa.y))):
			total += 1
	return total


# Vaivem do clique: o jogo converte o ponteiro (espaco logico do viewport) em raio com
# project_ray_origin e escolhe a casa com tile_at_ray. Aqui cada casa sorteada e projetada na
# tela, o raio sai desse ponto e a casa devolvida e comparada com a que foi projetada: acerto
# exato, vizinha (o tampo mais alto de uma casa na frente tapa o centro da de tras, o que e
# certo e nao erro de escala) ou longe (aí sim o ponteiro e o quadro discordam). Se o stretch
# desalinhar o espaco do ponteiro do espaco do quadro, o erro aparece como "longe".
func _vaivem_do_clique(logico: Vector2) -> Dictionary:
	var cam: Camera3D = rig.cam
	var quadro := Rect2(Vector2.ZERO, logico).grow(-logico.x * 0.1)
	var acertos := 0
	var vizinhos := 0
	var longe := 0
	var total := 0
	var pior := 0.0
	for chave in grid.tiles.keys():
		if total >= 40:
			break
		var casa: Vector2i = chave
		var tela := cam.unproject_position(grid.tile_to_world(casa.x, casa.y))
		if not quadro.has_point(tela):
			continue
		total += 1
		var raio: Array = rig.ray_from_screen(tela)
		if raio.size() != 2:
			continue
		var achada: Vector2i = grid.tile_at_ray(raio[0], raio[1])
		if achada == casa:
			acertos += 1
		elif achada.x == -999:
			longe += 1
		elif grid.neighbors(casa).has(achada):
			vizinhos += 1
			pior = maxf(pior, tela.distance_to(cam.unproject_position(grid.tile_to_world(achada.x, achada.y))))
		else:
			longe += 1
			pior = maxf(pior, tela.distance_to(cam.unproject_position(grid.tile_to_world(achada.x, achada.y))))
	return {"acertos": acertos, "total": total, "vizinhos": vizinhos, "longe": longe, "pior": pior}


# Fator de escala medido na imagem, por fora do motor: largura do ambar do botao de turno em
# pixels da janela dividida pelos 278 logicos de dentro da borda. O botao de turno e o unico ambar
# forte no canto de baixo a direita, 0,518 por 0,333 por 0,059 no token, e os limiares abaixo
# sairam da cor medida na captura: areia e terra ficam com g menos b abaixo de 0,2 e o botao passa
# de 0,2 com folga. Depois da rodada 77 ele ocupa a faixa de 0,70 a 0,76 da altura da tela, porque
# subiu 34 px para pousar 8 px acima do minimapa, e mede 280 px logico de largura por 52 de altura.
# A regua e a largura, e o divisor e 278 e nao 280 porque a captura mostra a area de dentro da
# borda clara de 1 px do botao: nas pontas o ambar cede 1 px logico de cada lado, o que em 3840x2160
# da 2,4 px e nao pode entrar na conta como erro do motor.
func _medir_o_botao(imagem: Image) -> Dictionary:
	# Passo 1 e nada somado no fim: a varredura antiga era de 5 em 5 px e somava um passo na
	# largura, entao media 441 px em 2560x1440 onde o ambar tem 444, e 3 px de erro de amostragem
	# entravam na conta como se fossem erro do motor.
	var largura := imagem.get_width()
	var altura := imagem.get_height()
	var esquerda := largura
	var direita := -1
	for y in range(int(altura * 0.70), int(altura * 0.76), 2):
		for x in range(int(largura * 0.6), largura):
			var cor := imagem.get_pixel(x, y)
			if cor.r > 0.4 and cor.g - cor.b > 0.2 and cor.r - cor.b > 0.35 and cor.b < 0.2:
				esquerda = mini(esquerda, x)
				direita = maxi(direita, x)
	var achada := 0.0
	var e := 0.0
	var d := 0.0
	if direita >= 0:
		achada = float(direita - esquerda + 1)
		e = float(esquerda)
		d = float(direita)
	return {"largura": achada, "esquerda": e, "direita": d}


# A caixa que o motor declara para o botao de turno, em unidade logica, ja descontada a borda
# clara de 1 px de cada lado: e essa a area que a captura mostra em ambar.
func _retangulo_do_botao() -> Rect2:
	if hud == null:
		return Rect2()
	var bruto = hud.get("_btn_turno")
	if bruto == null or not (bruto is Control):
		return Rect2()
	var caixa: Rect2 = (bruto as Control).get_global_rect()
	return caixa.grow(-BORDA_DO_BOTAO)


# Compara o ambar medido na captura com a caixa do motor, as duas em px da janela: as bordas
# esquerda e direita saem do mesmo transform final do viewport que o resto da ferramenta usa para
# converter logico em fisico. Sem o controle na cena nao ha caixa do motor para comparar, e a
# conferencia cai nas duas pontas da propria imagem com um aviso no console, em vez de reprovar a
# resolucao por um motivo que nao e do motor.
func _conferir_o_botao(ambar: Dictionary) -> Dictionary:
	var retangulo := _retangulo_do_botao()
	var esq_motor := float(ambar["esquerda"])
	var dir_motor := float(ambar["direita"])
	if retangulo.size.x > 0.0:
		var transformacao := get_root().get_final_transform()
		esq_motor = (transformacao * retangulo.position).x
		dir_motor = (transformacao * retangulo.end).x
	else:
		print("escala: o botao de turno nao esta na cena, entao a conferencia das bordas usa a propria medida da imagem")
	var erro := maxf(absf(float(ambar["esquerda"]) - esq_motor), absf(float(ambar["direita"]) - dir_motor))
	return {
		"motor": dir_motor - esq_motor,
		"img": float(ambar["largura"]),
		"erro": erro,
		"esq_motor": esq_motor,
		"esq_img": float(ambar["esquerda"]),
		"dir_motor": dir_motor,
		"dir_img": float(ambar["direita"]),
	}


func _capturar(caminho: String) -> Image:
	await RenderingServer.frame_post_draw
	var imagem := get_root().get_texture().get_image()
	var erro := imagem.save_png(caminho)
	print("captura: %s %dx%d erro=%d" % [caminho, imagem.get_width(), imagem.get_height(), erro])
	if erro != OK:
		falhas += 1
		return null
	return imagem


# Tela cheia de verdade: mede, salva a captura, volta para a base 1600x900 e mede de novo. O que
# se prova aqui e que a troca de modo nao deixa fator de escala errado: barra, passo do hexe e
# contagem tem que voltar exatamente aos numeros da base.
func _conferir_tela_cheia(linhas: Array) -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	for i in range(20):
		await process_frame
	var cheia := await _medir(DisplayServer.window_get_size(), "-tela-cheia", false)
	var desvio := 100.0 * (float(cheia["hexes"]) - float(hexes_da_base)) / maxf(float(hexes_da_base), 1.0)
	print("tela cheia: janela %dx%d logico %.0fx%.0f escala %.4f (na imagem %.3f) barra %.1f px (%.2f%% da tela) hex_px %.1f hexes %d (desvio %.1f%%) fov %.2f" % [
		cheia["janela"].x, cheia["janela"].y,
		cheia["logico"].x, cheia["logico"].y,
		cheia["escala"], cheia["escala_img"],
		cheia["barra_px"], 100.0 * float(cheia["barra_px"]) / maxf(float(cheia["janela"].y), 1.0),
		cheia["hex_px"], cheia["hexes"], desvio, cheia["fov"],
	])
	if absf(desvio) > TOLERANCIA:
		falhas += 1
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(BASE)
	for i in range(20):
		await process_frame
	var volta := await _medir(BASE, "-volta", false)
	print("volta para a base: janela %dx%d escala %.4f (na imagem %.3f) barra %.1f px (na base %.1f) hex_px %.1f (na base %.1f) hexes %d (na base %d) fov %.2f (na base %.2f)" % [
		volta["janela"].x, volta["janela"].y, volta["escala"], volta["escala_img"],
		volta["barra_px"], linha_da_base["barra_px"],
		volta["hex_px"], linha_da_base["hex_px"],
		volta["hexes"], hexes_da_base,
		volta["fov"], linha_da_base["fov"],
	])
	if absf(float(volta["barra_px"]) - float(linha_da_base["barra_px"])) > 0.5:
		print("volta para a base: a barra nao voltou ao mesmo tamanho")
		falhas += 1
	if absf(float(volta["hex_px"]) - float(linha_da_base["hex_px"])) > 1.0:
		print("volta para a base: o passo do hexe nao voltou ao mesmo tamanho")
		falhas += 1
	if int(volta["hexes"]) != hexes_da_base:
		print("volta para a base: a contagem de hexes nao voltou")
		falhas += 1
