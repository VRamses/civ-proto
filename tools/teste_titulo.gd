extends SceneTree
# Prova da tela de título (tarefa 46) e do menu de dentro da partida, com medidas de verdade:
# geometria da marca nos dois tamanhos em uso, forma distinta das oito do emblema, gradiente e
# vinheta calculados, os cinco itens do menu centrados na tela, "Continuar" desabilitado sem save
# e sem motivo escrito, ausência por nó da régua, do nome do jogo, do rodapé e da dica, transição
# de 240 ms medida em quadros, e a cena real abrindo sem partida, com Esc abrindo o menu da HUD
# e F10 abrindo o mesmo menu. Na cena real, o fim do turno grava o arquivo automático sem tocar no
# save do F5, "Continuar" escolhe o mais novo dos dois, a lista mostra "Automático, turno N" e
# arquivo corrompido não custa a partida em andamento.
#
# Uso:
#   Godot --headless --path . --script res://tools/teste_titulo.gd --quit
#
# Sai com 0 quando todas as provas passam e 1 quando alguma falha. A saída de console é só
# ASCII; os comentários e os nomes dos métodos ficam em português acentuado.
#
# A suíte inteira roda dentro de um quadro, como as outras vinte e uma: o `--quit` do Godot sai
# depois da primeira iteração, então prova que espera quadro não roda. O que precisaria de tempo
# real é medido em chamada direta: a transição avança por avancar_transicao(), a deriva da
# câmera por deriva_em(), e a montagem da partida acontece na callback do meio da cortina.
#
# Duas famílias de prova, de propósito:
#   A. a tela sozinha, montada num CanvasLayer da raiz, com estado controlado (tem e não tem
#      save), para medir layout, foco, textos e a transição sem depender da máquina;
#   B. a cena real (scripts/main.gd) instanciada como o jogo instancia, para provar que o
#      título abre sem jogo, sem HUD e sem névoa, e que a partida só nasce no meio da
#      transição, quando o jogador escolhe "Nova partida".

const TITULO := preload("res://scripts/ui/titulo.gd")
const T := preload("res://scripts/ui/tokens.gd")
const CFG := preload("res://scripts/ui/config.gd")
const MARCA := preload("res://scripts/ui/marca.gd")
const EMBLEMA := preload("res://scripts/ui/emblema.gd")
const MAIN := preload("res://scripts/main.gd")
const EVENTOS := preload("res://scripts/sim/eventos.gd")
const GRADE := preload("res://scripts/hex_grid.gd")
const SALVAR := preload("res://scripts/sim/salvar.gd")
const JOGO := preload("res://scripts/sim/jogo.gd")

# O viewport lógico do projeto: 1600x900 com stretch "canvas_items". O autoload Escala força
# este tamanho quando o servidor é headless, que é o caso desta suíte.
const TELA := Vector2(1600.0, 900.0)
const CAMINHO_DO_SAVE := "user://partida.json"
# A cena de prova grava no fim de cada turno: os dois caminhos de salvamento dela apontam para
# esta pasta, para a suíte não escrever no user:// do jogador.
const PASTA_DA_PROVA := "user://teste_titulo_salvos"
const ARQ_DA_PROVA := PASTA_DA_PROVA + "/partida.json"
const ARQ_AUTOMATICO := PASTA_DA_PROVA + "/autosave.json"
# Um quadro a 60 Hz: a transição de 240 ms tem 15 quadros e o meio cai entre o sétimo e o oitavo.
const QUADRO := 1.0 / 60.0

# A assinatura das oito formas de scripts/ui/emblema.gd, contada no desenho de cada uma:
# elementos, fechados, abertos, cheios. A marca do jogo precisa ser diferente de todas.
const ASSINATURAS_DOS_EMBLEMAS := {
	"losango_vazado": [1, 1, 0, 0],
	"chevron_duplo": [2, 0, 2, 0],
	"triangulo_duplo": [2, 2, 0, 0],
	"cruz_grega": [1, 1, 0, 1],
	"barra_e_ponto": [5, 5, 0, 5],
	"estrela_de_quatro": [1, 1, 0, 1],
	"circulo_cortado": [2, 0, 2, 0],
	"roda_de_quatro": [6, 1, 5, 1],
}

# Total esperado de provas: o N é um contrato, não um acidente da máquina.
# Uma prova que aborta antes de contar (SCRIPT ERROR na avaliação do argumento
# do _ok, por exemplo) não soma em provas nem em falhas, então só o total
# entrega o aborto.
const TOTAL_ESPERADO := 330

var provas := 0
var falhas := 0

# Contadores das callbacks da transição. Ficam na instância porque lambda em GDScript captura
# por valor: contador dentro de lambda não voltaria para cá.
var _meio_feito := 0
var _fim_feito := 0
var _ordens_da_linha := 0


func _initialize() -> void:
	_rodar.call_deferred()


func _rodar() -> void:
	await process_frame
	_conferir_marca()
	_conferir_forma_distinta()
	_conferir_fundo_em_codigo()
	_conferir_tela()
	_conferir_transicao()
	_conferir_mundo_de_abertura()
	await _conferir_cena()
	if provas != TOTAL_ESPERADO:
		print("FALHOU: TITULO: contou %d provas, esperava %d" % [provas, TOTAL_ESPERADO])
		falhas += 1
	print("provas: %d | falhas: %d" % [provas, falhas])
	quit(0 if falhas == 0 else 1)


# ------------------------------------------------------------------ a marca


func _conferir_marca() -> void:
	_ok(MARCA.TAMANHOS == [64, 96], "a marca declara os dois tamanhos em uso: 64 e 96")
	_ok(MARCA.FORMA == "hexagono_duplo_eixo", "a forma da marca tem nome proprio")
	var anterior := 0.0
	for t in MARCA.TAMANHOS:
		var lado := float(t)
		var g := MARCA.geometria(lado)
		var contorno: PackedVector2Array = g["contorno"]
		var interno: PackedVector2Array = g["interno"]
		var eixo: PackedVector2Array = g["eixo"]
		var raio := float(g["raio"])
		var traco := float(g["traco"])
		_ok(is_equal_approx(float(g["lado"]), lado), "geometria(%d) devolve lado %d" % [t, t])
		_ok(int(g["vertices"]) == 6 and contorno.size() == 7 and interno.size() == 7,
				"a marca de %d px tem dois hexagonos fechados de seis vertices" % t)
		_ok(contorno[0].is_equal_approx(contorno[6]), "o contorno de %d px fecha no primeiro ponto" % t)
		_ok(eixo.size() == 2, "o eixo de %d px e um segmento de dois pontos" % t)
		_ok(is_equal_approx(traco, maxf(1.0, lado * MARCA.TRACO)),
				"o traco de %d px e proporcional ao lado: %.2f px" % [t, traco])
		_ok(is_equal_approx(float(g["altura"]), lado), "a marca de %d px ocupa a altura do lado" % t)
		var largura := float(g["largura"])
		_ok(is_equal_approx(largura, raio * sqrt(3.0) + traco),
				"a largura de %d px e a do hexagono de ponta para cima: %.2f px" % [t, largura])
		_ok(largura > anterior, "a marca cresce com o tamanho (%.2f > %.2f px)" % [largura, anterior])
		anterior = largura
		var centro: Vector2 = g["centro"]
		var distancia_interna := (interno[0] - centro).length()
		_ok(is_equal_approx(distancia_interna / raio, MARCA.RAIO_INTERNO),
				"o anel de dentro de %d px fica a %.2f do raio" % [t, distancia_interna / raio])
		_ok(eixo[0].y < centro.y and eixo[1].y > centro.y,
				"o eixo de %d px cruza o hexagono de cima a baixo" % t)
	_ok(is_equal_approx(float(MARCA.geometria(256.0)["traco"]) / float(MARCA.geometria(64.0)["traco"]), 4.0),
			"o traco de 256 px e quatro vezes o de 64 px")

	var assinatura := MARCA.assinatura()
	_ok(int(assinatura["elementos"]) == 3, "a marca tem tres elementos")
	_ok(int(assinatura["fechados"]) == 2 and int(assinatura["abertos"]) == 1,
			"dois elementos fechados e um aberto")
	_ok(int(assinatura["cheios"]) == 0, "nenhum elemento cheio: a marca e vazada")
	_ok(int(assinatura["vertices"]) == 6, "as figuras fechadas tem seis vertices")
	_ok(int(assinatura["elementos"]) == int(assinatura["fechados"])
			+ int(assinatura["abertos"]) + int(assinatura["cheios"]),
			"a contagem de elementos fecha com fechados, abertos e cheios")

	# A régua desenhada com a marca no vão: 576 px de largura e 128 px de marca, como no layout
	# de 1600x900. As duas pontas somam 465,92 px e o vão mede 110,08 px.
	var r := MARCA.regua(Vector2(800.0, 157.5), 576.0, 128.0)
	var esquerda: PackedVector2Array = r["esquerda"]
	var direita: PackedVector2Array = r["direita"]
	var tiques: Array = r["tiques"]
	_ok(is_equal_approx(float(r["largura"]), 576.0), "a regua mede 576 px de largura")
	_ok(is_equal_approx(float(r["vao"]), 110.08), "o vao da regua mede 110,08 px")
	_ok(is_equal_approx(esquerda[0].x, 512.0) and is_equal_approx(direita[1].x, 1088.0),
			"a regua vai de 512 a 1088 px, centrada na tela")
	_ok(is_equal_approx(direita[1].x - esquerda[0].x, 576.0), "as duas pontas somam a largura da regua")
	_ok(tiques.size() == 2, "a regua tem um tique em cada ponta")
	var tique: PackedVector2Array = tiques[0]
	_ok(is_equal_approx(tique[1].y - tique[0].y, 20.48), "o tique mede 20,48 px de altura")
	_ok(is_equal_approx(esquerda[1].x - esquerda[0].x, 232.96),
			"cada lado da regua mede 232,96 px, descontado o vao")


func _conferir_forma_distinta() -> void:
	_ok(EMBLEMA.FORMAS.size() == 8 and ASSINATURAS_DOS_EMBLEMAS.size() == 8,
			"as oito formas de lider estao cobertas pela tabela de assinaturas")
	_ok(not EMBLEMA.FORMAS.has(MARCA.FORMA), "o nome da marca nao esta no vocabulario dos lideres")
	_ok(EMBLEMA.validar(MARCA.FORMA) == false, "emblema.validar recusa a forma da marca")
	var minha := MARCA.assinatura()
	var assinatura_da_marca := [int(minha["elementos"]), int(minha["fechados"]),
			int(minha["abertos"]), int(minha["cheios"])]
	var iguais := 0
	var com_tres := 0
	for nome in EMBLEMA.FORMAS:
		var outra: Array = ASSINATURAS_DOS_EMBLEMAS[nome]
		if assinatura_da_marca == outra:
			iguais += 1
		if int(outra[0]) == 3:
			com_tres += 1
	_ok(iguais == 0, "a marca nao repete nenhuma das oito assinaturas de emblema")
	_ok(com_tres == 0, "nenhum dos oito emblemas tem tres elementos, como a marca")
	_ok(assinatura_da_marca == [3, 2, 1, 0],
			"a assinatura medida da marca e 3 elementos, 2 fechados, 1 aberto, 0 cheio")


# ------------------------------------------------------------------ fundo em código


func _conferir_fundo_em_codigo() -> void:
	# O fonte da própria tela, lido do disco: é a prova de que o fundo é desenhado e de que
	# nenhuma imagem entra na tela de título.
	var fonte := FileAccess.get_file_as_string("res://scripts/ui/titulo.gd")
	_ok(fonte.length() > 5000, "o fonte da tela de titulo foi lido do disco, com %d bytes" % fonte.length())
	_ok(fonte.contains("draw_polygon"), "o gradiente e a vinheta saem de draw_polygon, em codigo")
	_ok(fonte.contains("_desenhar_gradiente") and fonte.contains("_desenhar_vinheta"),
			"a tela tem as duas funcoes de desenho do fundo")
	_ok(not fonte.contains("TextureRect"), "o titulo nao usa TextureRect")
	_ok(not fonte.contains("Texture2D"), "o titulo nao carrega Texture2D")
	_ok(not fonte.contains(".png") and not fonte.contains(".jpg") and not fonte.contains(".webp"),
			"o titulo nao aponta para arquivo de imagem")
	_ok(not fonte.contains("res://assets"), "o titulo nao carrega nenhum asset do projeto")
	_ok(int(TITULO.BANDAS_DO_GRADIENTE) == 72, "o gradiente e desenhado em 72 bandas")
	_ok(TITULO.CELULAS_DA_VINHETA == Vector2i(48, 27), "a vinheta e desenhada em 48 por 27 celulas")

	_ok(is_equal_approx(TITULO.alfa_do_gradiente(0.0), 0.92), "o gradiente comeca em 0,92 no topo")
	_ok(is_equal_approx(TITULO.alfa_do_gradiente(TITULO.PARADA_DO_MEIO), 0.74),
			"o gradiente chega a 0,74 na parada do meio")
	# A parada do meio não pode ser fraca: com 0,30 as linhas de sobreposição do mapa
	# atravessavam a coluna do menu e apareciam por baixo do texto.
	_ok(TITULO.alfa_do_gradiente(TITULO.PARADA_DO_MEIO) >= 0.7,
			"a parada do meio cobre o mapa o bastante para o menu ficar limpo")
	_ok(is_equal_approx(TITULO.alfa_do_gradiente(1.0), 0.96), "o gradiente fecha em 0,96 no pe")
	_ok(is_equal_approx(TITULO.PARADA_DO_MEIO, 0.56), "a parada do meio fica a 56% da altura")
	var desce := true
	var anterior := TITULO.alfa_do_gradiente(0.0)
	for i in range(1, 57):
		var valor := TITULO.alfa_do_gradiente(float(i) / 100.0)
		if valor > anterior + 0.0001:
			desce = false
		anterior = valor
	_ok(desce, "do topo ate a parada do meio o gradiente so escurece")
	_ok(TITULO.alfa_do_gradiente(-1.0) == 0.92 and TITULO.alfa_do_gradiente(2.0) == 0.96,
			"o gradiente trava nas pontas em vez de extrapolar")

	_ok(TITULO.alfa_da_vinheta(TELA * 0.5, TELA) == 0.0, "a vinheta nao escurece o centro")
	var canto := TITULO.alfa_da_vinheta(Vector2.ZERO, TELA)
	_ok(is_equal_approx(canto, 1.0), "no canto a vinheta fecha em 1")
	for ponto in [Vector2(TELA.x, 0.0), Vector2(0.0, TELA.y), TELA]:
		_ok(is_equal_approx(TITULO.alfa_da_vinheta(ponto, TELA), canto),
				"os quatro cantos medem o mesmo escurecimento")
	var meio_da_borda := TITULO.alfa_da_vinheta(Vector2(TELA.x * 0.5, 0.0), TELA)
	_ok(absf(meio_da_borda - 0.467) < 0.005, "no meio da borda de cima a vinheta vale 0,467")
	_ok(meio_da_borda < canto, "a vinheta e mais fraca na borda do meio do que no canto")
	_ok(TITULO.alfa_da_vinheta(Vector2(TELA.x * 0.25, TELA.y * 0.5), TELA) < meio_da_borda,
			"a vinheta cresce do centro para a borda")


# ------------------------------------------------------------------ a tela sozinha


func _conferir_tela() -> void:
	var camada := CanvasLayer.new()
	camada.name = "TituloDaProva"
	camada.layer = 6
	get_root().add_child(camada)
	var tela = TITULO.new()
	tela.modo = TITULO.MODO_TITULO
	camada.add_child(tela)
	tela.montar()
	tela.mostrar_sem_salvamento(CAMINHO_DO_SAVE)

	_ok(tela.is_inside_tree() and tela.em_exibicao(), "a tela de titulo monta e aparece")
	_ok(tela.size == TELA, "a tela ocupa o viewport logico 1600x900")
	_ok(tela.get_viewport_rect().size == tela.size,
			"o tamanho da tela de titulo vem do viewport, nao de um 1600 fixo")

	# Os cinco itens, na ordem do pedido.
	var lista: Array = tela.lista_do_menu()
	var textos: Array = []
	for b in lista:
		textos.append(String((b as Button).text))
	var esperados: Array = []
	for item in TITULO.ITENS_DO_MENU:
		esperados.append(String(item))
	_ok(lista.size() == 5 and tela.botoes_do_menu() == 5, "o menu do titulo tem cinco itens")
	_ok(textos == esperados, "os cinco itens sao Nova partida, Continuar, Opcoes, Creditos e Sair")
	for b in lista:
		var botao: Button = b
		_ok(botao.size.y >= 40.0, "o item %s mede %.1f px de altura, acima de 40" % [botao.text, botao.size.y])
		_ok(botao.focus_mode == Control.FOCUS_ALL, "o item %s aceita foco de teclado" % botao.text)

	# O "Continuar" desabilitado. Em 04/12/2026 o motivo escrito ao lado do botao saiu da tela:
	# sem save o item apenas fica apagado, e quem explica o que falta e o tooltip.
	var continuar: Button = tela.botao_por_texto("Continuar")
	_ok(continuar != null and continuar.disabled, "sem save, o Continuar nasce desabilitado")
	_ok(tela.motivo_do_continuar() == "sem partida salva",
			"o motivo do Continuar diz o que falta, sem nome de arquivo")
	_ok(not tela.motivo_do_continuar().contains("user://")
			and not tela.motivo_do_continuar().contains("/"),
			"o motivo do Continuar nao mostra caminho de arquivo")
	_ok(tela.caminho_do_salvo == CAMINHO_DO_SAVE,
			"o caminho do save continua na folha, em campo proprio, fora da tela")
	_ok(continuar.tooltip_text == tela.motivo_do_continuar(),
			"o tooltip do Continuar repete o motivo, sem caminho")
	_ok(tela.find_child("MotivoDoContinuar", true, false) == null,
			"o motivo nao vira rotulo na tela: quem nao tem save ve o item apagado")
	_ok(tela.botao_do_menu_com_foco() == "Nova partida",
			"com o Continuar desabilitado o foco cai no Nova partida, e nao num item morto")

	# Com save, o Continuar habilita e o motivo fica vazio: a prova de que a palavra nao e
	# decoracao. Nada aparece na tela em nenhum dos dois estados.
	tela.mostrar(true, CAMINHO_DO_SAVE)
	_ok(not continuar.disabled and tela.motivo_do_continuar() == "",
			"com save o Continuar habilita e o motivo fica vazio")
	_ok(continuar.tooltip_text == "", "com save o tooltip do Continuar fica vazio")
	_ok(tela.botao_do_menu_com_foco() == "Continuar", "com save o foco cai no Continuar")
	tela.mostrar_sem_salvamento(CAMINHO_DO_SAVE)

	# Os cinco elementos que o dono do projeto mandou tirar em 04/12/2026 nao existem nesta
	# tela, em nenhum estado. A prova e por ausencia de no, nao por opacidade.
	var removidos: Array = ["Regua", "MarcaGrande", "MotivoDoContinuar", "Rodape", "Dica"]
	var ainda_na_tela: Array = []
	for nome_do_no in removidos:
		if tela.find_child(String(nome_do_no), true, false) != null:
			ainda_na_tela.append(String(nome_do_no))
	_ok(ainda_na_tela.is_empty(), "a tela nao tem regua, marca grande, motivo, rodape nem dica: %s"
			% ", ".join(ainda_na_tela))
	var textos_de_versao := _textos_visiveis(tela)
	var com_versao: Array = []
	for par in textos_de_versao:
		var texto_na_tela := String(par[0])
		if texto_na_tela.contains("build") or texto_na_tela.begins_with("v1.") \
				or texto_na_tela.contains("Setas escolhem") or texto_na_tela.contains("sem partida salva"):
			com_versao.append(texto_na_tela)
	_ok(com_versao.is_empty(), "nenhum texto de versao, atalho ou motivo sobrou na tela: %s"
			% ", ".join(com_versao))

	# A tela tem cinco textos e so cinco: os cinco itens do menu. Nenhuma palavra solta, nenhum
	# rotulo de decoracao, e nenhum nome do jogo escrito: a abertura sem palavra escrita e a
	# decisao do dono do projeto.
	var visiveis := _textos_visiveis(tela)
	_ok(visiveis.size() == 5, "a tela tem cinco textos visiveis: os cinco itens (tem %d)"
			% visiveis.size())
	var fora_do_titulo: Array = []
	var permitidos: Array = esperados.duplicate()
	var mais_alto := ""
	var y_mais_alto := TELA.y * 2.0
	for par in visiveis:
		var texto := String(par[0])
		var caixa: Rect2 = par[1]
		if caixa.position.y < y_mais_alto:
			y_mais_alto = caixa.position.y
			mais_alto = texto
		if not permitidos.has(texto):
			fora_do_titulo.append(texto)
	_ok(mais_alto == "Nova partida",
			"o texto mais alto da tela e o primeiro item do menu, em %.1f px (e %s)"
			% [y_mais_alto, mais_alto])
	_ok(fora_do_titulo.is_empty(), "todo rotulo visivel pertence ao titulo: %s" % ", ".join(fora_do_titulo))
	# Nenhum rotulo do título mostra endereço de arquivo: caminho interno é assunto do código.
	var com_caminho: Array = []
	for par in visiveis:
		var texto_visivel := String(par[0])
		for marca_de_caminho in ["res://", "user://", "assets/", ".ttf", ".json", ".md"]:
			if texto_visivel.contains(marca_de_caminho):
				com_caminho.append("%s em %s" % [marca_de_caminho, texto_visivel])
	_ok(com_caminho.is_empty(), "nenhum rotulo visivel tem caminho de arquivo: %s" % ", ".join(com_caminho))
	_ok(not _tem_texto(tela, "Turno"), "a tela de titulo nao tem a palavra Turno")
	# Nenhuma textura pintada na tela: o único TextureRect da árvore é o desenho interno da barra
	# de rolagem do ScrollContainer dos créditos, que o próprio Godot cria (nome começando por @)
	# e que não carrega arquivo nenhum do projeto.
	var texturas := tela.find_children("*", "TextureRect", true, false)
	var externos: Array = []
	var de_arquivo: Array = []
	for no in texturas:
		var tr := no as TextureRect
		if not String(tr.name).begins_with("@"):
			externos.append(String(tr.get_path()))
		if tr.texture != null and String(tr.texture.resource_path).begins_with("res://"):
			de_arquivo.append(String(tr.texture.resource_path))
	_ok(externos.is_empty(), "a tela de titulo nao tem TextureRect de tela: %s" % ", ".join(externos))
	_ok(de_arquivo.is_empty(), "nenhuma textura da tela vem de arquivo do projeto: %s" % ", ".join(de_arquivo))

	# A marca do jogo fica no alto, centrada, e nenhuma palavra a acompanha: o nome escrito saiu em
	# 04/12/2026. A marca é a mesma que vai ser o ícone do executável, então ela é prova de
	# presença, e o nome é prova de ausência.
	var marca := tela.find_child("Marca", true, false) as Control
	_ok(marca != null and marca.visible, "a marca do alto existe e esta visivel")
	_ok(marca != null and is_equal_approx(marca.size.x, TITULO.MARCA_DO_TOPO)
			and is_equal_approx(marca.size.y, TITULO.MARCA_DO_TOPO),
			"a marca do alto mede %.0f por %.0f px" % [TITULO.MARCA_DO_TOPO, TITULO.MARCA_DO_TOPO])
	var caixa_da_marca: Rect2 = marca.get_global_rect()
	_ok(is_equal_approx(caixa_da_marca.get_center().x, TELA.x * 0.5),
			"a marca fica centrada na horizontal, em %.1f px" % caixa_da_marca.get_center().x)
	_ok(caixa_da_marca.get_center().y < TELA.y * 0.25,
			"a marca fica no alto da tela (centro em %.1f px)" % caixa_da_marca.get_center().y)
	_ok(tela.find_child("NomeDoJogo", true, false) == null,
			"a tela de abertura nao escreve o nome do jogo em lugar nenhum")
	_ok(caixa_da_marca.end.y < (lista[0] as Button).get_global_rect().position.y,
			"a marca termina acima do primeiro item, sem encostar no menu")
	var marca_dos_creditos := tela.find_child("MarcaDosCreditos", true, false) as Control
	_ok(marca_dos_creditos != null and is_equal_approx(marca_dos_creditos.size.x, 64.0),
			"a marca dos creditos usa o tamanho de 64 px")
	# O bloco dos cinco itens fica centrado na vertical: a sobra de cima e a de baixo sao iguais,
	# com tolerancia de meio pixel, e a sobra de cima e maior que a altura de um item.
	var primeiro_item: Button = lista[0] as Button
	var ultimo_item: Button = lista[lista.size() - 1] as Button
	var sobra_de_cima := primeiro_item.get_global_rect().position.y
	var sobra_de_baixo := TELA.y - ultimo_item.get_global_rect().end.y
	_ok(absf(sobra_de_cima - sobra_de_baixo) <= 0.5,
			"o bloco dos cinco itens fica centrado na vertical (%.1f acima, %.1f abaixo)"
			% [sobra_de_cima, sobra_de_baixo])
	_ok(sobra_de_cima > primeiro_item.size.y,
			"sobra mais de uma altura de item no alto (%.1f px), e nao um menu colado na borda"
			% sobra_de_cima)
	# A coluna do menu e centrada e todos os cinco itens tem a mesma largura e o mesmo eixo.
	var eixos: Array = []
	var esquerdas: Array = []
	for b in lista:
		var caixa_do_item: Rect2 = (b as Button).get_global_rect()
		eixos.append(caixa_do_item.get_center().x)
		esquerdas.append(caixa_do_item.position.x)
	var eixo_do_menu: float = eixos[0]
	var desalinhados: Array = []
	for i in eixos.size():
		if absf(float(eixos[i]) - TELA.x * 0.5) > 1.0:
			desalinhados.append("%s em %.1f" % [(lista[i] as Button).text, float(eixos[i])])
	_ok(desalinhados.is_empty(), "os cinco itens ficam centrados na tela, eixo em %.1f px: %s"
			% [TELA.x * 0.5, ", ".join(desalinhados)])
	_ok(is_equal_approx(eixo_do_menu, TELA.x * 0.5),
			"o primeiro item ja nasce no eixo da tela, sem margem a esquerda")
	_ok(float(esquerdas[0]) > TELA.x * 0.25,
			"o menu nao encosta na margem esquerda: comeca em %.1f px" % float(esquerdas[0]))
	var larguras: Array = []
	for b in lista:
		larguras.append((b as Button).size.x)
	_ok(is_equal_approx(float(larguras[0]), float(tela.layout_para(TELA)["coluna"])),
			"os cinco itens tem a largura da coluna, %.1f px" % float(larguras[0]))

	# Créditos: o texto da tela e o CREDITOS.md do repositório contam a mesma história.
	tela.mostrar_creditos()
	_ok(tela.creditos_em_exibicao(), "Creditos abre em painel proprio")
	var creditos := tela.texto_dos_creditos()
	for trecho in ["Inter 4.001", "Source Serif 4 4.004", "SIL OFL 1.1", "03/12/2026",
			"github.com/google/fonts/tree/main/ofl/inter", "Blender 5.3.0", "Godot Engine 4.7.2"]:
		_ok(creditos.contains(trecho), "os creditos na tela citam %s" % trecho)
	_ok(not creditos.contains("Kenney"),
			"os creditos nao citam mais o kit recusado")
	# A tela de créditos credita autor, versão, licença e link de origem, sem endereço de arquivo.
	_ok(not creditos.contains("assets/") and not creditos.contains(".ttf"),
			"os creditos na tela nao mostram caminho de arquivo de fonte")
	_ok(not creditos.contains("res://") and not creditos.contains("user://"),
			"os creditos na tela nao tem caminho interno")
	_ok(creditos.contains("github.com/google/fonts"),
			"os creditos mantem o link de origem das duas fontes")
	var arquivo := FileAccess.open("res://CREDITOS.md", FileAccess.READ)
	_ok(arquivo != null, "o CREDITOS.md do repositorio abre para a conferencia")
	if arquivo != null:
		var markdown := arquivo.get_as_text()
		arquivo.close()
		for trecho in ["Inter 4.001", "Source Serif 4 4.004", "SIL OFL 1.1", "03/12/2026",
				"github.com/google/fonts/tree/main/ofl/inter"]:
			_ok(markdown.contains(trecho), "o CREDITOS.md cita %s" % trecho)
		_ok(not markdown.contains(String.chr(0x2014)), "o CREDITOS.md nao usa travessao")
	_ok(not creditos.contains(String.chr(0x2014)), "o texto dos creditos na tela nao usa travessao")
	tela._unhandled_input(_tecla(KEY_ESCAPE))
	_ok(not tela.creditos_em_exibicao(), "Esc fecha os creditos e volta ao menu")

	# Opções: a tela de Configurações de verdade, a mesma que a partida abre. Até 06/12/2026 aqui
	# havia um cartão com um botão de tela cheia e um parágrafo listando o que faltava, e o dono
	# do projeto leu isso como promessa não cumprida: som e gráfico não existiam no título.
	var ajustes_pedidos := []
	var sons_pedidos := []
	tela.pedido_configuracao.connect(func(chave: String, valor: Variant) -> void:
		ajustes_pedidos.append([chave, valor]))
	tela.pedido_som.connect(func(evento: String) -> void: sons_pedidos.append(evento))
	tela.mostrar_opcoes()
	_ok(tela.opcoes_em_exibicao(), "Opcoes abre a tela de configuracoes")
	_ok(not tela.creditos_em_exibicao(), "abrir Opcoes fecha os Creditos")
	var opcoes = tela.tela_de_configuracoes()
	_ok(opcoes != null, "a tela de opcoes e uma tela propria, nao um cartao de um botao")
	_ok(opcoes.linhas_construidas() == CFG.ajustes().size(),
			"a tela desenha uma linha por ajuste da tabela (%d linhas, %d ajustes)"
			% [opcoes.linhas_construidas(), CFG.ajustes().size()])
	_ok(opcoes.chaves_da_tela() == CFG.chaves(),
			"as chaves da tela sao as da tabela unica de ajustes")
	var grupos_na_tabela := {}
	for item in CFG.ajustes():
		grupos_na_tabela[String(item["grupo"])] = true
	for grupo in CFG.GRUPOS:
		_ok(grupos_na_tabela.has(String(grupo)), "a tabela tem ajuste no grupo %s" % String(grupo))
	_ok(opcoes.texto_de("tela_modo") != "", "a tela cheia continua na tela, como linha do grupo Tela")
	_ok(opcoes.texto_de("som_volume") != "", "o volume geral tem linha propria")
	_ok(opcoes.texto_de("graficos_msaa") != "", "o antisserrilhado tem linha propria")
	# O clique de verdade, no mesmo alvo que o jogador clica: o valor anda, a tela redesenha e o
	# titulo pede ao main que aplique e grave.
	var volume_antes: String = opcoes.texto_de("som_volume")
	var passo_deu_certo: bool = opcoes.passo("som_volume", -1)
	_ok(passo_deu_certo and opcoes.texto_de("som_volume") != volume_antes,
			"o passo do volume muda o valor mostrado (%s para %s)"
			% [volume_antes, opcoes.texto_de("som_volume")])
	_ok(ajustes_pedidos.size() == 1 and String(ajustes_pedidos[0][0]) == "som_volume",
			"mudar um ajuste pede ao main para aplicar a chave que mudou")
	_ok(sons_pedidos.size() == 1 and String(sons_pedidos[0]) == "clique",
			"mudar um ajuste soa o clique, depois de o main aplicar o volume novo")
	opcoes.restaurar_padroes()
	_ok(ajustes_pedidos.size() == 2 and String(ajustes_pedidos[1][0]) == "",
			"restaurar padroes pede uma reaplicacao so, com chave vazia")
	_ok(int(opcoes.config.quantos_fora_do_padrao()) == 0,
			"depois de restaurar, nenhum ajuste fica fora do padrao")
	var carta: Panel = opcoes._carta
	_ok(_perto(carta.position.x, 254.0) and _perto(carta.position.y, 252.0)
			and _perto(carta.size.x, 1092.0) and _perto(carta.size.y, 396.0),
			"a carta de configuracoes mede 1092 por 396 px, em 254, 252")
	tela._unhandled_input(_tecla(KEY_ESCAPE))
	_ok(not tela.opcoes_em_exibicao(), "Esc fecha as opcoes")
	_ok(tela.botao_do_menu_com_foco() == "Opções", "ao fechar as opcoes o foco volta ao item Opcoes")

	# No título, Esc não abre nada nem fecha a tela: quem sai é o item "Sair".
	tela._unhandled_input(_tecla(KEY_ESCAPE))
	_ok(tela.em_exibicao(), "Esc no titulo nao fecha a tela de titulo")

	# As medidas do layout de 1600x900 que o documento cita, conferidas na função que as calcula.
	var l: Dictionary = tela.layout_para(TELA)
	_ok(_perto(float(l["coluna"]), 384.0), "o layout de 1600x900 usa coluna de 384 px")
	_ok(_perto(float(l["altura_botao"]), 46.8) and _perto(float(l["passo"]), 59.4),
			"cada item mede 46,8 px de altura e o passo entre eles e 59,4 px")
	var botoes_do_layout: Array = l["botoes"]
	var primeiro: Rect2 = botoes_do_layout[0]
	var quinto: Rect2 = botoes_do_layout[4]
	_ok(_perto(primeiro.position.x, 608.0) and _perto(primeiro.position.y, 307.8),
			"o menu comeca em 608, 307,8: centrado nos dois eixos, e nao encostado na margem")
	_ok(_perto(quinto.position.y, 545.4),
			"o quinto item comeca em y 545,4 (medido %.1f)" % quinto.position.y)
	_ok(_perto(primeiro.position.x + primeiro.size.x * 0.5, TELA.x * 0.5),
			"a coluna do menu fica no eixo da tela")
	_ok(_perto(primeiro.size.x, 384.0) and _perto(primeiro.size.y, 46.8),
			"o item do menu ocupa a coluna inteira de 384 px")
	# O bloco é centrado: a sobra de cima é igual à de baixo, e o layout declara o topo por essa
	# conta, não por uma fração fixa da altura.
	var sobra_acima: float = primeiro.position.y
	var sobra_abaixo: float = float(l["tela"].y) - (quinto.position.y + quinto.size.y)
	_ok(_perto(sobra_acima, sobra_abaixo),
			"a sobra acima e abaixo do bloco e a mesma (%.1f e %.1f px)" % [sobra_acima, sobra_abaixo])
	_ok(_perto(float(l["topo"]), sobra_acima), "a chave topo e a posicao do primeiro item")
	# A marca tem caixa própria no layout, no alto e no eixo da tela; o nome não tem mais caixa
	# nenhuma, e o pé continua sem chaves.
	var marca_do_layout: Rect2 = l["marca"]
	_ok(_perto(marca_do_layout.position.x, 752.0) and _perto(marca_do_layout.position.y, 90.0)
			and _perto(marca_do_layout.size.x, 96.0) and _perto(marca_do_layout.size.y, 96.0),
			"a marca fica em 752, 90, com 96 por 96 px")
	_ok(_perto(marca_do_layout.end.y, 186.0)
			and marca_do_layout.end.y < primeiro.position.y,
			"a marca termina em y 186, bem acima do primeiro item")
	for chave in ["nome", "rodape", "dica", "motivo", "regua", "marca_grande", "margem"]:
		_ok(not l.has(String(chave)), "o layout nao tem mais a chave %s" % String(chave))
	var fundo_do_menu: float = quinto.position.y + quinto.size.y
	_ok(fundo_do_menu < TELA.y * 0.7,
			"o menu termina em %.1f px, deixando o pe da tela livre" % fundo_do_menu)
	var painel_do_layout: Dictionary = tela._layout_do_painel(TELA)
	var painel: Rect2 = painel_do_layout["painel"]
	_ok(_perto(painel.position.x, 320.0) and _perto(painel.position.y, 120.0)
			and _perto(painel.size.x, 960.0) and _perto(painel.size.y, 660.0),
			"o painel de creditos mede 960 por 660 px, em 320, 120")

	camada.free()


func _conferir_transicao() -> void:
	_meio_feito = 0
	_fim_feito = 0
	var camada := CanvasLayer.new()
	camada.name = "TituloDaTransicao"
	camada.layer = 6
	get_root().add_child(camada)
	var tela = TITULO.new()
	tela.modo = TITULO.MODO_TITULO
	camada.add_child(tela)
	tela.montar()
	tela.mostrar_sem_salvamento(CAMINHO_DO_SAVE)

	_ok(is_equal_approx(TITULO.TRANSICAO_S, 0.24), "a transicao dura 0,24 s")
	_ok(tela.duracao_da_transicao_ms() == 240, "a transicao medida em codigo da 240 ms")
	_ok(TITULO.alfa_da_transicao(0.0) == 0.0 and TITULO.alfa_da_transicao(0.5) == 1.0
			and TITULO.alfa_da_transicao(1.0) == 0.0, "a cortina sobe a 1 no meio e volta a 0 no fim")
	_ok(is_equal_approx(TITULO.alfa_da_transicao(0.25), 0.5)
			and is_equal_approx(TITULO.alfa_da_transicao(0.75), 0.5),
			"a cortina e um triangulo simetrico")

	tela.iniciar_transicao(_ao_meio, _ao_fim)
	_ok(tela.transicao_em_curso(), "a transicao comeca")
	_ok(tela.cortina_alfa() == 0.0, "a cortina comeca transparente")
	for i in 7:
		tela.avancar_transicao(QUADRO)
	_ok(_meio_feito == 0, "no setimo quadro a partida ainda nao nasceu")
	_ok(tela._conteudo.visible, "no setimo quadro o titulo ainda esta visivel")
	_ok(absf(tela.progresso_da_transicao() - 0.4861) < 0.002,
			"no setimo quadro o progresso e 0,486, antes do meio")
	tela.avancar_transicao(QUADRO)
	_ok(_meio_feito == 1, "no oitavo quadro a partida nasce, no meio da transicao")
	_ok(not tela._conteudo.visible, "no oitavo quadro o titulo ja saiu da frente")
	_ok(absf(tela.cortina_alfa() - 0.8889) < 0.002,
			"no oitavo quadro a cortina esta em 0,889, ainda quase opaca")
	for i in 6:
		tela.avancar_transicao(QUADRO)
	_ok(tela.transicao_em_curso() and _fim_feito == 0, "no quadro 14 a transicao ainda nao acabou")
	tela.avancar_transicao(QUADRO)
	_ok(not tela.transicao_em_curso() and _fim_feito == 1, "no quadro 15, aos 250 ms, a transicao acaba")
	_ok(tela.cortina_alfa() == 0.0, "no fim a cortina volta a zero e libera a partida")
	_ok(tela.duracao_da_transicao_ms() == 240 and _fim_feito == 1,
			"a transicao inteira cabe em 15 quadros de 60 Hz")

	# A tela de título não esquece o estado depois da cortina: fechar volta a esconder.
	tela.abrir()
	_ok(tela.em_exibicao(), "abrir devolve a tela de titulo")
	tela.fechar()
	_ok(not tela.em_exibicao(), "fechar esconde a tela de titulo")

	camada.free()


# ------------------------------------------------------------------ mundo de abertura


func _conferir_mundo_de_abertura() -> void:
	_ok(MAIN.SEMENTE_DA_ABERTURA == 20261203, "a abertura usa a semente fixa 20261203")
	_ok(is_equal_approx(MAIN.DISTANCIA_DA_ABERTURA, 30.0), "a abertura ve o mapa a distancia 30")
	_ok(is_equal_approx(MAIN.DERIVA_AMPLITUDE.x, 3.6) and is_equal_approx(MAIN.DERIVA_AMPLITUDE.y, 2.4),
			"a deriva anda 3,6 por 2,4 unidades em torno do centro")
	_ok(is_equal_approx(MAIN.DERIVA_PERIODO.x, 74.0) and is_equal_approx(MAIN.DERIVA_PERIODO.y, 101.4),
			"a deriva tem periodos de 74 s e 101,4 s, entao nao repete")
	_ok(MAIN.deriva_em(0.0) == Vector2.ZERO, "a deriva comeca exatamente no centro, sem salto")
	var velocidade := (MAIN.deriva_em(0.0001) - MAIN.deriva_em(0.0)) / 0.0001
	_ok(absf(velocidade.length() - 0.340) < 0.003,
			"a velocidade de pico da deriva e %.3f unidade por segundo" % velocidade.length())
	var meia_volta: Vector2 = MAIN.deriva_em(MAIN.DERIVA_PERIODO.x * 0.5)
	_ok(absf(meia_volta.x) < 0.001 and absf(meia_volta.y) > 1.0,
			"em meia volta do eixo x a deriva ja andou no eixo z")

	# Determinismo do gerador: mesma semente, mesmo mapa; semente vizinha, mapa diferente.
	var a = GRADE.new()
	var b = GRADE.new()
	a.generate(MAIN.SEMENTE_DA_ABERTURA, 12, 10)
	b.generate(MAIN.SEMENTE_DA_ABERTURA, 12, 10)
	var impressao_a := _impressao(a)
	_ok(impressao_a == _impressao(b), "a mesma semente gera o mesmo mapa duas vezes")
	b.generate(MAIN.SEMENTE_DA_ABERTURA + 1, 12, 10)
	_ok(impressao_a != _impressao(b), "a semente vizinha gera outro mapa")

	var referencia = GRADE.new()
	referencia.generate(MAIN.SEMENTE_DA_ABERTURA, 34, 24)
	_ok(int(referencia.width) == 34 and int(referencia.height) == 24, "o mapa de referencia tem 34 por 24")
	referencia.free()
	a.free()
	b.free()


func _impressao(grade) -> String:
	# Impressão digital do mapa: tipo e nível de cada casa, na ordem das colunas e linhas.
	var partes: Array = []
	for y in int(grade.height):
		for x in int(grade.width):
			var casa: Dictionary = grade.tile_at(Vector2i(x, y))
			partes.append("%s%d" % [String(casa["type"]), int(casa["level"])])
	return ",".join(partes)


# ------------------------------------------------------------------ a cena real


func _conferir_cena() -> void:
	# A cena é a de verdade e grava no fim de cada turno: os dois caminhos de salvamento dela
	# apontam para a pasta da prova, senão a suíte escreveria no user:// do jogador.
	_limpar_pasta_da_prova()
	DirAccess.make_dir_recursive_absolute(PASTA_DA_PROVA)
	var bytes_do_save_do_jogador_antes := _bytes_do_arquivo(CAMINHO_DO_SAVE)
	var bytes_do_autosave_antes := _bytes_do_arquivo(MAIN.CAMINHO_AUTOMATICO)
	var cena = MAIN.new()
	cena.caminho_salvo = ARQ_DA_PROVA
	cena.caminho_automatico = ARQ_AUTOMATICO
	get_root().add_child(cena)

	# O título abre sem partida: nada da partida existe por trás, nem escondido.
	_ok(bool(cena._no_titulo), "a cena normal abre na tela de titulo")
	_ok(cena.jogo == null, "no titulo nao existe simulacao")
	_ok(cena.hud == null, "no titulo nao existe HUD: sem barra de turno e sem cartao de unidade")
	_ok(cena.nevoa == null, "no titulo nao existe nevoa de partida")
	_ok(cena.fronteira == null, "no titulo nao existe fronteira de partida")
	_ok(cena.tela_de_titulo != null and cena.tela_de_titulo.em_exibicao(),
			"a tela de titulo esta em exibicao sobre o mundo de abertura")
	var camadas := _camadas(cena)
	_ok(camadas == [6], "no titulo so existe uma camada de interface, a 6 do titulo: %s" % str(camadas))
	_ok(not _tem_texto(cena, "Turno"), "no titulo nao existe o rotulo de turno")
	_ok(cena.grid != null and int(cena.grid.width) == 34 and int(cena.grid.height) == 24,
			"o titulo desenha a grade 34 por 24 atras da vinheta")
	_ok(cena.rig != null and is_equal_approx(float(cena.rig.distance), 30.0),
			"a camera da abertura fica a distancia 30")
	var referencia = GRADE.new()
	referencia.generate(MAIN.SEMENTE_DA_ABERTURA, 34, 24)
	_ok(_impressao(cena.grid) == _impressao(referencia),
			"o mundo atras do titulo e o mapa da semente fixa 20261203")
	referencia.free()

	# A câmera deriva devagar, sem corte: o alvo anda, o resto do rig só acompanha.
	var antes: Vector3 = cena.rig.target
	cena._deriva_da_abertura(0.5)
	var depois: Vector3 = cena.rig.target
	_ok(depois != antes, "a camera da abertura anda sozinha depois de meio segundo")
	_ok(is_equal_approx(depois.y, antes.y), "a deriva nao muda a altura do alvo")
	_ok(absf(depois.x - antes.x) < 0.2 and absf(depois.z - antes.z) < 0.2,
			"em meio segundo a deriva anda menos de 0,2 unidade, sem corte")
	_ok(bool(cena._deriva_ativa), "a deriva esta ligada enquanto o titulo esta na frente")

	# Modo captura: a deriva congela em t = 0, para a foto sair igual em toda rodada.
	cena._deriva_t = 0.0
	cena.rig.target = cena._centro_da_deriva
	cena.titulo_na_captura = true
	for i in 30:
		cena._process(QUADRO)
	_ok(is_equal_approx(float(cena._deriva_t), 0.0),
			"no modo captura 30 quadros nao andam a deriva: t continua em 0")
	_ok(cena.rig.target == cena._centro_da_deriva,
			"no modo captura o alvo da camera fica no centro do mundo de abertura")
	cena.titulo_na_captura = false
	cena._deriva_da_abertura(0.5)
	_ok(cena.rig.target != cena._centro_da_deriva,
			"fora da captura a deriva volta a andar depois de meio segundo")

	# Além da deriva, a foto para o relógio do motor: é o TIME do shader da água que fazia a
	# imagem mudar de uma captura para a outra mesmo com a câmera parada.
	var fonte_da_cena := FileAccess.get_file_as_string("res://scripts/main.gd")
	var marco := fonte_da_cena.find("Engine.time_scale = 0.0")
	_ok(marco > 0, "o modo captura zera o relogio do motor para o TIME do shader nao andar")
	var ramo := fonte_da_cena.find('if titulo_na_captura and shot_path != "":')
	_ok(ramo > 0 and marco > ramo and marco - ramo < 420,
			"quem zera o relogio e o ramo da captura, logo antes de fotografar")
	_ok(fonte_da_cena.contains("create_timer(1.2, true, false, true)"),
			"a espera da foto ignora o time_scale, senao nunca venceria com o relogio parado")

	# A partida só nasce quando o jogador escolhe "Nova partida", e nasce no meio da transição.
	var duracao: int = int(cena.tela_de_titulo.duracao_da_transicao_ms())
	_ok(duracao == 240, "a transicao da cena real tambem mede 240 ms")
	cena._pedido_nova_partida()
	var titulo = cena.tela_de_titulo
	_ok(cena.jogo == null, "no clique o mapa ainda nao foi gerado: a partida nasce no meio da cortina")
	_ok(titulo != null and titulo.transicao_em_curso(), "o clique comeca a transicao de 240 ms")
	for i in 7:
		titulo.avancar_transicao(QUADRO)
	_ok(cena.jogo == null and titulo._conteudo.visible,
			"no setimo quadro o titulo ainda cobre a cena e nao ha partida")
	titulo.avancar_transicao(QUADRO)
	_ok(cena.jogo != null and cena.hud != null,
			"no oitavo quadro a partida nasce com a cortina tapando a troca")
	_ok(not titulo._conteudo.visible, "no oitavo quadro o titulo ja saiu da frente")
	for i in 7:
		titulo.avancar_transicao(QUADRO)
	_ok(not titulo.transicao_em_curso(), "a transicao acaba em 15 quadros de 60 Hz")
	_ok(cena.tela_de_titulo == null, "a tela de titulo e descartada no fim da transicao")
	_ok(not bool(cena._no_titulo) and not bool(cena._deriva_ativa),
			"depois da transicao a cena sai do modo titulo e a deriva para")
	var seis: Node = null
	for no in cena.find_children("*", "CanvasLayer", true, false):
		if int((no as CanvasLayer).layer) == 6:
			seis = no
	_ok(seis == null or seis.is_queued_for_deletion(),
			"a camada 6 do titulo sai da arvore no fim da transicao")
	_ok(cena.hud.partida_nova_em_exibicao(),
			"Nova partida abre a tela de partida nova em vez de reiniciar o mapa no susto")
	_ok(_tem_texto(cena, "Turno"), "com a partida montada a barra de turno existe de verdade")

	_esconder_paineis(cena)

	# Esc com peça selecionada solta a peça, como sempre fez, e não abre menu nenhum.
	_ok(not cena.hud.menu_em_exibicao(), "antes da prova de Esc nao existe menu aberto")
	cena._select(int(cena.jogo.unidades[0].id))
	_ok(cena.selecionada >= 0, "a prova deixa uma unidade de verdade selecionada")
	cena._unhandled_input(_tecla(KEY_ESCAPE))
	_ok(cena.selecionada < 0, "Esc com unidade selecionada solta a peca, como antes")
	_ok(not cena.hud.menu_em_exibicao(), "Esc com unidade selecionada nao abre o menu")

	# Fatia 2 da nota 96 pelo teclado, na cena de verdade: com a unidade selecionada e a cidade
	# aberta, o cartão da unidade dá a vez ao painel; o Esc do jogo fecha o painel e o cartão
	# volta sozinho, com a mesma peça, sem passar por clique nenhum. O Esc seguinte solta a peça,
	# que é o comportamento antigo e continua valendo. O conteúdo do painel é um detalhe de
	# cidade da prova, porque a partida desta suíte ainda está no turno 1 e não fundou cidade:
	# quem está sendo provado aqui é a ligação tecla -> painel -> cartão, não o conteúdo.
	cena._select(int(cena.jogo.unidades[0].id))
	var id_selecionado := int(cena.selecionada)
	cena.hud.mostrar_cidade({"id": 7, "nome": "Roma", "pop": 3, "producao": 4,
		"producao_base": 4, "felicidade": 1, "faixa_felicidade": "contente",
		"multiplicador_producao": 1.0, "opcoes": []})
	_ok(cena.hud.cidade_em_exibicao() >= 0 and not cena.hud._cartao_unidade.visible,
		"com a cidade aberta pela prova o cartao da unidade sai de cena")
	_ok(cena.hud.cartao_em_exibicao() == "cidade",
		"e o cartao do momento passa a ser o painel da cidade: %s" % cena.hud.cartao_em_exibicao())
	cena._unhandled_input(_tecla(KEY_ESCAPE))
	_ok(cena.hud.cidade_em_exibicao() == -1, "o Esc do jogo fecha o painel da cidade")
	_ok(cena.hud._cartao_unidade.visible and cena.hud.cartao_em_exibicao() == "unidade",
		"e o cartao da unidade volta sozinho, sem clique no mapa")
	_ok(int(cena.selecionada) == id_selecionado,
		"com a mesma unidade selecionada de antes: id %d" % int(cena.selecionada))
	cena._unhandled_input(_tecla(KEY_ESCAPE))
	_ok(cena.selecionada < 0 and not cena.hud._cartao_unidade.visible,
		"o Esc seguinte solta a peca e o cartao some, como antes da fatia")

	# Esc sem nada aberto abre o menu da HUD, que é a única pausa do jogo: continuar, salvar,
	# carregar, opções, menu principal e sair. A tela de pausa separada não existe mais.
	cena._unhandled_input(_tecla(KEY_ESCAPE))
	_ok(cena.hud.menu_em_exibicao(), "Esc na partida abre o menu da HUD")
	_ok(cena.tela_de_titulo == null, "e o menu nao e a tela de titulo")
	var textos_do_menu: Array = []
	for b in cena.hud.lista_do_menu():
		textos_do_menu.append(String((b as Button).text))
	_ok(textos_do_menu == ["Continuar", "Salvar", "Carregar jogo salvo", "Configurações",
			"Menu principal", "Sair"], "o menu da partida tem os seis itens, veio %s" % str(textos_do_menu))
	_ok(_camadas(cena).has(1), "o menu vive na camada 1, junto da HUD")
	_ok(cena.hud.hud_escondido_pelo_menu(), "o HUD some atras do menu")

	cena._unhandled_input(_tecla(KEY_ESCAPE))
	_ok(not cena.hud.menu_em_exibicao(), "Esc de novo fecha o menu e volta ao jogo")
	_ok(not bool(cena._no_titulo) and cena.jogo != null, "a partida continua atras do menu")

	# F10 abre o mesmo menu da HUD, como a dica promete.
	cena._unhandled_input(_tecla(KEY_F10))
	_ok(cena.hud.menu_em_exibicao(), "F10 abre o menu da HUD")
	_ok(cena.tela_de_titulo == null, "F10 nao abre o titulo")
	_esconder_paineis(cena)

	# P4 de 05/12/2026: a abertura não estica cartão de aviso. O turno 1 chegava com três
	# cartões empilhados ("outro povo", "você começa com", "escolha uma pesquisa"), todos
	# sobre coisas que o jogador ainda não tinha feito. O "outro povo" virou uma linha no
	# rodapé do cartão do tutorial; os outros dois saíram. A prova anda pelo caminho de
	# verdade, o mesmo da tecla N e do botão Turno, e conta cartões de verdade.
	var pilha: VBoxContainer = cena.hud._pilha_avisos
	_ok(pilha != null, "o HUD da partida tem a pilha de avisos")
	if pilha != null:
		_ok(pilha.get_child_count() == 0,
			"o turno 1 abre com zero cartões de aviso, veio %d: %s" % [pilha.get_child_count(),
				_texto_do_topo(pilha)])
		for i in 3:
			cena._next_turn()
		var eventos_no_turno_4: int = cena.jogo.eventos.size()
		_ok(eventos_no_turno_4 > 0,
			"em três turnos a simulação registrou fatos, então há o que filtrar: %d" % eventos_no_turno_4)
		_ok(cena.eventos_vistos == eventos_no_turno_4,
			"a HUD leu todos os fatos registrados: %d de %d" % [cena.eventos_vistos, eventos_no_turno_4])
		var barrados := 0
		for e in cena.jogo.eventos:
			if not EVENTOS.interessa(e, 0):
				barrados += 1
		_ok(barrados > 0,
			"algum fato dos outros povos foi barrado no caminho, então a contagem não é vazia: %d" % barrados)
		_ok(pilha.get_child_count() == 0,
			"até o quarto turno a pilha continua vazia, veio %d cartões" % pilha.get_child_count())

	# Fatia 3 do doc 96: a fila não pode custar o teclado. Sete avisos no mesmo turno deixam três
	# cartões na tela e um «+4» no pé da coluna, e a tecla F10 continua chegando na cena. É o
	# risco real de uma coluna de cartões por cima do mapa: a HUD não tem tecla nova nesta fatia,
	# então o que se prova é que ela não tomou nenhuma.
	for i in 7:
		cena.hud.avisar("Fila de teclado %d" % (i + 1), cena.hud.TEXTO)
	_ok(pilha.get_child_count() == 3,
		"sete avisos no mesmo turno deixam três cartões na tela, ficaram %d" % pilha.get_child_count())
	_ok(cena.hud.texto_do_contador_de_avisos() == "+4",
		"e o contador da coluna diz «+4», diz «%s»" % cena.hud.texto_do_contador_de_avisos())
	var contador: Label = cena.hud._lbl_mais_avisos
	_ok(contador != null and contador.focus_mode == Control.FOCUS_NONE,
		"o contador «+N» não entra na ordem de foco do teclado")
	var com_foco := 0
	for filho in pilha.get_children():
		if (filho as Control).focus_mode != Control.FOCUS_NONE:
			com_foco += 1
	_ok(com_foco == 0,
		"nenhum dos três cartões toma o foco do teclado: %d em %d" % [com_foco, pilha.get_child_count()])
	cena._unhandled_input(_tecla(KEY_F10))
	_ok(cena.hud.menu_em_exibicao(),
		"com a coluna cheia, F10 continua chegando na cena e abrindo o menu")
	cena._unhandled_input(_tecla(KEY_ESCAPE))
	_ok(not cena.hud.menu_em_exibicao() and pilha.get_child_count() == 3,
		"Esc fecha o menu e a coluna continua com os três cartões e a fila")
	cena.hud.limpar_avisos()
	_ok(pilha.get_child_count() == 0 and cena.hud.texto_do_contador_de_avisos() == "",
		"a limpeza esvazia a coluna e apaga o contador, sem sobrar «+0» na tela")

	# Fatia 4 do doc 96 pelo teclado: o corte com reticências e a dica que o acompanha não
	# podem custar tecla nenhuma. Com o painel da cidade aberto e o texto comprido, a dica do
	# rótulo solto mora no próprio rótulo e a da linha de opção mora no botão que a contém; o
	# rótulo da linha segue IGNORE. Nenhum dos dois entra na ordem do Tab, a linha continua
	# FOCUS_ALL e o Enter com foco nela percorre o caminho inteiro: botão, sinal do HUD,
	# simulação, aviso de recusa. O F10 fecha o painel para abrir o menu, e o Esc fecha o menu.
	cena.hud.mostrar_cidade({"id": 7, "nome": "Piedras Negras do Vale do Rio das Amazonas",
		"pop": 3, "producao": 4, "producao_base": 4, "felicidade": 1,
		"faixa_felicidade": "contente", "multiplicador_producao": 1.0,
		"dono": 0, "dono_nome": "Você",
		"fila": {"id": "item_0", "nome": "Universidade de Oxford"},
		"opcoes": [{"id": "item_0", "nome": "Universidade de Oxford", "tipo": "maravilha",
			"custo": 300, "legado": 2, "felicidade": 1}],
		"maravilhas": []})
	await process_frame
	await process_frame
	var painel_da_cidade: Control = cena.hud._painel_cidade
	var rotulos_com_dica := 0
	var dicas_focaveis := 0
	for n in painel_da_cidade.find_children("*", "Label", true, false):
		var rotulo := n as Label
		if String(rotulo.tooltip_text) == "":
			continue
		rotulos_com_dica += 1
		if rotulo.focus_mode != Control.FOCUS_NONE:
			dicas_focaveis += 1
	_ok(rotulos_com_dica >= 3 and dicas_focaveis == 0,
		"o painel de texto comprido tem %d rótulos com dica e %d deles parada do Tab" % [
			rotulos_com_dica, dicas_focaveis])
	var rotulo_da_linha: Label = null
	var detalhe_da_linha: Label = null
	for n in painel_da_cidade.find_children("*", "Label", true, false):
		var rotulo := n as Label
		if String(rotulo.text) == "Universidade de Oxford" \
				and rotulo.mouse_filter == Control.MOUSE_FILTER_IGNORE:
			rotulo_da_linha = rotulo
	if rotulo_da_linha != null:
		for n in rotulo_da_linha.get_parent().get_children():
			if n is Label and String(n.get_meta("papel", "")) == "detalhe":
				detalhe_da_linha = n as Label
	_ok(rotulo_da_linha != null and detalhe_da_linha != null,
		"a linha de opção comprida está no painel com nome e detalhe")
	var botao_da_linha: BaseButton = null
	if rotulo_da_linha != null:
		botao_da_linha = cena.hud._botao_que_contem(rotulo_da_linha)
	_ok(botao_da_linha != null and botao_da_linha.focus_mode == Control.FOCUS_ALL
			and botao_da_linha.mouse_filter != Control.MOUSE_FILTER_IGNORE,
		"o botão que carrega a dica da linha segue FOCUS_ALL e aceita o ponteiro")
	if botao_da_linha != null and rotulo_da_linha != null and detalhe_da_linha != null:
		_ok(rotulo_da_linha.mouse_filter == Control.MOUSE_FILTER_IGNORE
				and detalhe_da_linha.mouse_filter == Control.MOUSE_FILTER_IGNORE,
			"o nome e o detalhe da linha seguem IGNORE, para o realce e o clique valerem na linha inteira")
		_ok(String(botao_da_linha.tooltip_text) == String(rotulo_da_linha.text) + "\n"
				+ String(detalhe_da_linha.text),
			"e a dica do botão traz nome e detalhe na ordem: %s" % String(botao_da_linha.tooltip_text).replace("\n", " | "))
	else:
		_ok(false, "a linha comprida não montou; as duas provas do botão não rodaram")
	_ok(String(cena.hud._lbl_cid_nome.text) == "Piedras Negras do Vale do Rio das Amazonas"
			and String(cena.hud._lbl_cid_nome.tooltip_text) == "Piedras Negras do Vale do Rio das Amazonas",
		"o nome comprido chega inteiro ao rótulo e à dica; o corte fica só no desenho")
	cena._unhandled_input(_tecla(KEY_F10))
	_ok(cena.hud.menu_em_exibicao(),
		"com o painel de texto comprido aberto, F10 continua chegando na cena e abrindo o menu")
	_ok(cena.hud.cidade_em_exibicao() == -1,
		"e o painel da cidade sai de cena quando o menu abre, sem ficar atrás dele")
	cena._unhandled_input(_tecla(KEY_ESCAPE))
	_ok(not cena.hud.menu_em_exibicao(), "Esc fecha o menu, como antes da fatia")
	_esconder_paineis(cena)
	cena.hud.mostrar_cidade({"id": 7, "nome": "Piedras Negras do Vale do Rio das Amazonas",
		"pop": 3, "producao": 4, "producao_base": 4, "felicidade": 1,
		"faixa_felicidade": "contente", "multiplicador_producao": 1.0,
		"dono": 0, "dono_nome": "Você",
		"fila": {"id": "item_0", "nome": "Universidade de Oxford"},
		"opcoes": [{"id": "item_0", "nome": "Universidade de Oxford", "tipo": "maravilha",
			"custo": 300, "legado": 2, "felicidade": 1}],
		"maravilhas": []})
	await process_frame
	await process_frame
	rotulo_da_linha = null
	for n in cena.hud._painel_cidade.find_children("*", "Label", true, false):
		var rotulo := n as Label
		if String(rotulo.text) == "Universidade de Oxford" \
				and rotulo.mouse_filter == Control.MOUSE_FILTER_IGNORE:
			rotulo_da_linha = rotulo
	botao_da_linha = null
	if rotulo_da_linha != null:
		botao_da_linha = cena.hud._botao_que_contem(rotulo_da_linha)
	cena.hud.pedido_produzir.connect(_contar_ordem)
	if botao_da_linha != null:
		botao_da_linha.grab_focus()
		await process_frame
		_ok(cena.hud.get_viewport().gui_get_focus_owner() == botao_da_linha,
			"o foco do teclado chega ao botão da linha: %s" % str(cena.hud.get_viewport().gui_get_focus_owner()))
		for pressionado in [true, false]:
			var e := InputEventKey.new()
			e.keycode = KEY_ENTER
			e.physical_keycode = KEY_ENTER
			e.pressed = pressionado
			e.echo = false
			get_root().push_input(e)
			await process_frame
		_ok(_ordens_da_linha == 1,
			"Enter com foco na linha dá a mesma ordem do clique: %d pedido(s) no sinal" % _ordens_da_linha)
	else:
		_ok(false, "sem botão da linha, o Enter não foi provado")
	_ok(pilha.get_child_count() >= 1 and _tem_texto(pilha, "Produção recusada"),
		"a ordem sai do botão e chega à simulação: a cidade 7 é da prova, e o jogo responde que recusou")
	cena.hud.limpar_avisos()
	_ok(cena.hud.cidade_em_exibicao() == -1,
		"e a recusa atualiza o painel: a cidade 7 não existe na partida, então o painel da prova sai de cena")
	_esconder_paineis(cena)

	# A outra origem da tela: o painel de fim de uma partida ja montada. Ali o Voltar continua
	# devolvendo o menu da partida, porque o jogo e do jogador e a tela so passou por cima.
	cena._nova_partida()
	_ok(cena.hud.partida_nova_em_exibicao(), "o painel de fim abre a tela de partida nova")
	var turno_antes_do_voltar: int = int(cena.jogo.turno)
	var semente_antes_do_voltar: int = int(cena.jogo.semente)
	cena._voltar_da_partida_nova()
	_ok(cena.hud != null and cena.hud.menu_em_exibicao(),
			"Voltar vindo do painel de fim devolve o menu da partida")
	_ok(cena.jogo != null and int(cena.jogo.turno) == turno_antes_do_voltar
			and int(cena.jogo.semente) == semente_antes_do_voltar,
			"e a partida continua no mesmo turno e na mesma semente (%d, %d)"
				% [cena.jogo.turno, cena.jogo.semente])
	cena.hud.esconder_menu()

	# T2 de 11/12/2026: autosave do fim do turno, "Continuar" abrindo o mais novo dos dois
	# arquivos e carga que não custa a partida em andamento. A prova anda pelos caminhos de
	# verdade da cena: os três turnos acima já passaram pelo fim do turno.
	var bytes_do_save_do_jogador := _bytes_do_arquivo(cena.caminho_salvo)
	_ok(bytes_do_save_do_jogador.is_empty(),
		"sem F5 nenhum turno escreveu o save do jogador: a pasta da prova não tem partida.json")
	var autosave_apos_tres: Dictionary = SALVAR.ler(cena.caminho_automatico)
	_ok(bool(autosave_apos_tres.get("ok", false)),
		"o fim do turno gravou o autosave na pasta da prova")
	_ok(int(autosave_apos_tres.get("estado", {}).get("turno", -1)) == int(cena.jogo.turno),
		"o autosave tem o turno da partida, %d" % int(cena.jogo.turno))
	_ok(int(autosave_apos_tres.get("versao_origem", -1)) == SALVAR.versao(),
		"e o autosave é um arquivo na versão de hoje, a mesma que a leitura aceita")
	cena._salvar_partida()
	var bytes_do_f5 := _bytes_do_arquivo(cena.caminho_salvo)
	_ok(not bytes_do_f5.is_empty(), "F5 grava o save do jogador na pasta da prova")
	var turno_do_f5: int = int(cena.jogo.turno)
	for i in 2:
		cena._next_turn()
	_ok(_bytes_do_arquivo(cena.caminho_salvo) == bytes_do_f5,
		"dois turnos depois o save do jogador está byte por byte igual, sem F5 no meio")
	var autosave_apos_dois: Dictionary = SALVAR.ler(cena.caminho_automatico)
	_ok(int(autosave_apos_dois.get("estado", {}).get("turno", -1)) == int(cena.jogo.turno),
		"e o autosave andou junto, no turno %d" % int(cena.jogo.turno))
	_ok(int(autosave_apos_dois.get("estado", {}).get("turno", -1)) > turno_do_f5,
		"o autosave ficou mais novo que o save gravado à mão")
	# A escolha do Continuar não depende do relógio da prova: as datas entram escritas à mão, uma
	# antiga e uma nova, e a cena tem de abrir a nova. O que se prova é que a cena delega a decisão
	# ao Salvar, e não uma regra própria que poderia divergir da lista de F9.
	var estado_para_escolha: Dictionary = cena.jogo.retrato_para_arquivo()
	var gravou_manual: bool = bool(SALVAR.gravar(cena.caminho_salvo,
		_envelope_com_data(estado_para_escolha, "2026-12-04T18:00:00Z")).get("ok", false))
	var gravou_automatico: bool = bool(SALVAR.gravar(cena.caminho_automatico,
		_envelope_com_data(estado_para_escolha, "2026-12-04T19:00:00Z")).get("ok", false))
	_ok(gravou_manual and gravou_automatico,
		"os dois arquivos da escolha do Continuar estão gravados com data declarada")
	_ok(cena._caminho_mais_novo() == cena.caminho_automatico,
		"Continuar escolhe o autosave, que é o mais novo dos dois")
	_ok(bool(SALVAR.gravar(cena.caminho_salvo,
			_envelope_com_data(estado_para_escolha, "2026-12-04T20:00:00Z")).get("ok", false))
			and cena._caminho_mais_novo() == cena.caminho_salvo,
		"gravado à mão depois, o F5 passa a ser o mais novo")
	_ok(cena._tem_jogo_salvo(), "com os dois arquivos a abertura libera o Continuar")
	_ok(cena._caminho_mais_novo() == SALVAR.mais_novo_entre(cena.caminho_salvo,
			cena.caminho_automatico),
		"e quem decide é a mesma função do Salvar, sem regra duplicada na cena")
	# A linha da lista: o autosave não aparece como "autosave", aparece com o turno dele.
	var item_automatico: Dictionary = {"caminho": cena.caminho_automatico, "nome": "autosave",
		"valido": true, "turno": int(cena.jogo.turno)}
	_ok(cena.salvamentos._nome_do_item(item_automatico)
			== "Automático, turno %d" % int(cena.jogo.turno),
		"a lista nomeia o autosave como Automático com o turno dele")
	_ok(cena.salvamentos._nome_do_item({"caminho": cena.caminho_salvo, "nome": "partida",
			"valido": true}) == "partida", "o save gravado à mão continua com o nome do arquivo")
	_ok(cena.salvamentos._nome_do_item({"caminho": cena.caminho_automatico, "nome": "autosave",
			"valido": false}) == "Automático  ·  inválido",
		"autosave inválido não promete turno nenhum")
	cena._abrir_lista_de_salvamentos(false)
	var linha_do_automatico := ""
	var linhas_da_lista: int = cena.salvamentos.quantidade()
	for i in linhas_da_lista:
		if String(cena.salvamentos.texto_da_linha(i)).begins_with("Automático, turno"):
			linha_do_automatico = String(cena.salvamentos.texto_da_linha(i))
	_ok(linhas_da_lista == 2 and linha_do_automatico != "",
		"a lista de F9 mostra os dois arquivos, e a linha do autosave diz o turno: %s"
			% linha_do_automatico)
	cena.salvamentos.fechar()

	# Quatro jeitos de estragar o mesmo save mais o texto cortado no meio: nenhum deles pode
	# custar a partida em andamento, que antes era aplicada no jogo vivo e voltava pela metade.
	var assinatura_da_partida: String = cena.jogo.assinatura()
	var jogo_da_partida = cena.jogo
	var estado_bom: Dictionary = cena.jogo.retrato_para_arquivo()
	var tortos: Array = []
	var sem_largura: Dictionary = estado_bom.duplicate(true)
	sem_largura.erase("largura")
	tortos.append(["sem largura", sem_largura])
	var jogadores_como_texto: Dictionary = estado_bom.duplicate(true)
	jogadores_como_texto["jogadores"] = "Jogador e Rival"
	tortos.append(["jogadores como texto", jogadores_como_texto])
	var tile_torto: Dictionary = estado_bom.duplicate(true)
	var unidades_tortas: Array = (tile_torto.get("unidades", []) as Array).duplicate(true)
	if not unidades_tortas.is_empty():
		var primeira: Dictionary = unidades_tortas[0]
		primeira["tile"] = {"x": 3}
	tile_torto["unidades"] = unidades_tortas
	tortos.append(["casa sem o segundo número", tile_torto])
	var sem_semente: Dictionary = estado_bom.duplicate(true)
	sem_semente.erase("semente")
	tortos.append(["sem semente", sem_semente])
	var indice_do_torto := 0
	for torto in tortos:
		indice_do_torto += 1
		var caminho_torto: String = PASTA_DA_PROVA + "/torto_%d.json" % indice_do_torto
		var gravou_torto: Dictionary = SALVAR.gravar(caminho_torto, SALVAR.montar(torto[1]))
		_ok(bool(gravou_torto.get("ok", false)),
			"o arquivo torto %d foi gravado no disco" % indice_do_torto)
		_ok(not cena._carregar_partida(caminho_torto),
			"a cena recusa o arquivo %s" % String(torto[0]))
		_ok(cena.jogo == jogo_da_partida and cena.jogo.assinatura() == assinatura_da_partida,
			"a partida em andamento fica idêntica depois do arquivo %s" % String(torto[0]))
	var texto_bom: String = FileAccess.get_file_as_string(cena.caminho_salvo)
	var caminho_truncado: String = PASTA_DA_PROVA + "/torto_5.json"
	_escrever(caminho_truncado, texto_bom.substr(0, texto_bom.length() / 2))
	_ok(not cena._carregar_partida(caminho_truncado),
		"a cena recusa o texto cortado no meio")
	_ok(cena.jogo == jogo_da_partida and cena.jogo.assinatura() == assinatura_da_partida,
		"e a partida em andamento continua idêntica depois do truncado")

	# O autosave do turno 20 volta exatamente como foi gravado, e num Jogo novo.
	var estado_20: Dictionary = cena.jogo.retrato_para_arquivo()
	estado_20["turno"] = 20
	_ok(bool(SALVAR.gravar(cena.caminho_automatico, SALVAR.montar(estado_20)).get("ok", false)),
		"o autosave do turno 20 foi gravado no arquivo automático")
	var referencia_do_autosave = JOGO.new()
	_ok(referencia_do_autosave.carregar_retrato(
			SALVAR.ler(cena.caminho_automatico).get("estado", {})),
		"o arquivo do turno 20 abre sozinho na simulação")
	_ok(cena._carregar_partida(cena.caminho_automatico),
		"a cena carrega o autosave do turno 20")
	_ok(cena.jogo != jogo_da_partida and int(cena.jogo.turno) == 20,
		"a partida veio num Jogo novo, no turno 20")
	_ok(cena.jogo.assinatura() == referencia_do_autosave.assinatura(),
		"o autosave do turno 20 devolve exatamente a partida que foi gravada")
	_ok(int(cena.jogo.semente) == int(estado_20.get("semente", 0)),
		"a semente da partida carregada é a do arquivo")
	_ok(cena.grid != null and int(cena.grid.width) == int(estado_20.get("largura", 0))
			and int(cena.grid.height) == int(estado_20.get("altura", 0)),
		"a grade da cena volta com o tamanho do mapa do arquivo")

	# P4 de 07/12/2026, com o print na mao: no caminho do titulo o Voltar da tela de
	# partida nova caia no menu da partida, com Continuar e Salvar de um jogo que o jogador
	# nao escolheu comecar e que ele nunca viu. A prova anda o caminho inteiro, do jogo para a
	# abertura e de volta pela tela, e confere onde o Voltar para.
	cena._menu_principal()
	_ok(cena.tela_de_titulo != null and cena.jogo == null and cena.hud == null,
			"Menu principal desmonta a partida e devolve a abertura")
	cena._pedido_nova_partida()
	var titulo_do_retorno = cena.tela_de_titulo
	_ok(titulo_do_retorno != null and titulo_do_retorno.transicao_em_curso(),
			"Nova partida no titulo comeca a transicao de 240 ms")
	for i in 8:
		titulo_do_retorno.avancar_transicao(QUADRO)
	_ok(cena.jogo != null and cena.hud != null and cena.hud.partida_nova_em_exibicao(),
			"no oitavo quadro a partida nasce e a tela de partida nova abre por cima")
	for i in 7:
		titulo_do_retorno.avancar_transicao(QUADRO)
	_ok(cena.tela_de_titulo == null, "e a abertura sai da arvore no fim da transicao")
	var hud_da_tela = cena.hud
	hud_da_tela.pedido_partida_nova_voltar.emit()
	_ok(not hud_da_tela.partida_nova_em_exibicao(), "Voltar fecha a tela de partida nova")
	_ok(cena.tela_de_titulo != null and cena.tela_de_titulo.em_exibicao(),
			"e devolve a abertura de onde a tela veio, nao o menu da partida")
	_ok(cena.hud == null and cena.jogo == null,
			"com a partida desmontada atras: sem Continuar nem Salvar de um jogo que ninguem comecou")
	_ok(bool(cena._no_titulo), "e a cena volta ao modo titulo")

	get_root().remove_child(cena)
	cena.free()

	# A suíte abre a cena de verdade com a partida viva e ela grava no fim de cada turno: o
	# user:// do jogador tem de sair daqui exatamente como entrou.
	_ok(_bytes_do_arquivo(CAMINHO_DO_SAVE) == bytes_do_save_do_jogador_antes,
		"a suíte não tocou no save do jogador: user://partida.json está como estava")
	_ok(_bytes_do_arquivo(MAIN.CAMINHO_AUTOMATICO) == bytes_do_autosave_antes,
		"e o autosave da prova não caiu no user://autosave.json do jogador")
	_limpar_pasta_da_prova()
	_ok(not DirAccess.dir_exists_absolute(PASTA_DA_PROVA),
		"a pasta de salvamentos da prova foi apagada no fim")


func _texto_do_topo(pilha: VBoxContainer) -> String:
	if pilha == null or pilha.get_child_count() == 0:
		return ""
	var cartao := pilha.get_child(pilha.get_child_count() - 1)
	if cartao.get_child_count() == 0:
		return ""
	var rotulo := cartao.get_child(0) as Label
	return "" if rotulo == null else rotulo.text


func _esconder_paineis(cena) -> void:
	# Fecha tudo o que a partida pode ter aberto, para o próximo Esc chegar ao menu de pausa.
	if cena.hud == null:
		return
	cena.hud.esconder_menu()
	cena.hud.esconder_partida_nova()
	cena.hud.esconder_cidade()
	cena.hud.esconder_casa()
	cena.hud.esconder_tecnologia()
	cena.hud.esconder_diplomacia()
	cena.hud.esconder_unidade()
	cena.hud.esconder_previsao()
	cena.hud.esconder_progresso()


# ------------------------------------------------------------------ utilidades


func _bytes_do_arquivo(caminho: String) -> PackedByteArray:
	# Bytes crus, não texto: a prova de "o save do jogador não mudou" tem de ser byte por byte.
	if not FileAccess.file_exists(caminho):
		return PackedByteArray()
	return FileAccess.get_file_as_bytes(caminho)


func _escrever(caminho: String, texto: String) -> void:
	var arquivo := FileAccess.open(caminho, FileAccess.WRITE)
	if arquivo == null:
		return
	arquivo.store_string(texto)
	arquivo.close()


# Envelope com data declarada: a prova da escolha do mais novo não pode depender do relógio da
# máquina, senão dois arquivos gravados no mesmo segundo empatam e a prova vira sorte.
func _envelope_com_data(estado: Dictionary, data: String) -> Dictionary:
	return {"versao": SALVAR.versao(), "gravado_em": data, "estado": estado.duplicate(true)}


func _limpar_pasta_da_prova() -> void:
	if not DirAccess.dir_exists_absolute(PASTA_DA_PROVA):
		return
	for nome in DirAccess.get_files_at(PASTA_DA_PROVA):
		DirAccess.remove_absolute(PASTA_DA_PROVA + "/" + String(nome))
	DirAccess.remove_absolute(PASTA_DA_PROVA)


func _ao_meio() -> void:
	_meio_feito += 1


func _ao_fim() -> void:
	_fim_feito += 1


func _tecla(codigo: int) -> InputEventKey:
	var evento := InputEventKey.new()
	evento.keycode = codigo
	evento.pressed = true
	evento.echo = false
	return evento


func _camadas(raiz: Node) -> Array:
	var lista: Array = []
	for no in raiz.find_children("*", "CanvasLayer", true, false):
		lista.append(int((no as CanvasLayer).layer))
	lista.sort()
	return lista


func _textos_visiveis(raiz: Node) -> Array:
	var achados: Array = []
	_coletar_textos(raiz, achados)
	return achados


func _coletar_textos(no: Node, achados: Array) -> void:
	if no is Control and not (no as Control).is_visible_in_tree():
		return
	var texto := ""
	if no is Label:
		texto = String((no as Label).text)
	elif no is RichTextLabel:
		texto = String((no as RichTextLabel).get_parsed_text())
	elif no is Button:
		texto = String((no as Button).text)
	if texto.strip_edges() != "":
		achados.append([texto, (no as Control).get_global_rect()])
	for filho in no.get_children():
		_coletar_textos(filho, achados)


func _tem_texto(raiz: Node, trecho: String) -> bool:
	var alvo := trecho.to_lower()
	for par in _textos_visiveis(raiz):
		if String(par[0]).to_lower().contains(alvo):
			return true
	return false


func _contar_ordem(_cidade: int, _item: String) -> void:
	_ordens_da_linha += 1


func _perto(a: float, b: float, tolerancia := 0.01) -> bool:
	return absf(a - b) <= tolerancia


func _ok(condicao: bool, texto: String) -> void:
	provas += 1
	if condicao:
		return
	falhas += 1
	print("FALHA: ", texto)
