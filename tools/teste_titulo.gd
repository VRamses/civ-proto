extends SceneTree
# Prova da tela de título (tarefa 46) e do menu de pausa, com medidas de verdade: geometria da
# marca nos três tamanhos, forma distinta das oito do emblema, gradiente e vinheta calculados,
# itens do menu, motivo escrito do "Continuar" desabilitado, rodapé de versão, transição de
# 240 ms medida em quadros, e a cena real abrindo sem partida, com Esc abrindo a pausa e F10
# continuando a abrir o menu da HUD.
#
# Uso:
#   Godot --headless --path . --script res://tools/teste_titulo.gd --quit
#
# Sai com 0 quando todas as provas passam e 1 quando alguma falha. A saída de console é só
# ASCII; os comentários e os nomes dos métodos ficam em português acentuado.
#
# A suíte inteira roda dentro de um quadro, como as outras dezenove: o `--quit` do Godot sai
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
const MARCA := preload("res://scripts/ui/marca.gd")
const EMBLEMA := preload("res://scripts/ui/emblema.gd")
const MAIN := preload("res://scripts/main.gd")
const GRADE := preload("res://scripts/hex_grid.gd")

# O viewport lógico do projeto: 1600x900 com stretch "canvas_items". O autoload Escala força
# este tamanho quando o servidor é headless, que é o caso desta suíte.
const TELA := Vector2(1600.0, 900.0)
# Faixa do alto da tela onde nenhuma palavra pode aparecer: 10% da altura. É onde ficam a marca
# e a régua, e é a prova de que o topo não tem logotipo escrito.
const FAIXA_DO_ALTO := 90.0
const CAMINHO_DO_SAVE := "user://partida.json"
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

var provas := 0
var falhas := 0

# Contadores das callbacks da transição e do pedido de volta ao jogo. Ficam na instância porque
# lambda em GDScript captura por valor: contador dentro de lambda não voltaria para cá.
var _meio_feito := 0
var _fim_feito := 0
var _voltas_ao_jogo := 0


func _initialize() -> void:
	_rodar.call_deferred()


func _rodar() -> void:
	await process_frame
	_conferir_marca()
	_conferir_forma_distinta()
	_conferir_fundo_em_codigo()
	_conferir_tela()
	_conferir_transicao()
	_conferir_pausa()
	_conferir_mundo_de_abertura()
	_conferir_cena()
	print("provas: %d | falhas: %d" % [provas, falhas])
	quit(0 if falhas == 0 else 1)


# ------------------------------------------------------------------ a marca


func _conferir_marca() -> void:
	_ok(MARCA.TAMANHOS == [64, 128, 256], "a marca declara os tres tamanhos 64, 128 e 256")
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
	_ok(is_equal_approx(TITULO.alfa_do_gradiente(TITULO.PARADA_DO_MEIO), 0.30),
			"o gradiente chega a 0,30 na parada do meio")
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

	# O "Continuar" desabilitado com o motivo escrito ao lado, e sem endereço de arquivo na tela.
	var continuar: Button = tela.botao_por_texto("Continuar")
	_ok(continuar != null and continuar.disabled, "sem save, o Continuar nasce desabilitado")
	_ok(tela.motivo_do_continuar() == "sem partida salva",
			"o motivo escrito diz o que falta, sem nome de arquivo")
	_ok(not tela.motivo_do_continuar().contains("user://")
			and not tela.motivo_do_continuar().contains("/"),
			"o motivo do Continuar nao mostra caminho de arquivo")
	_ok(tela.caminho_do_salvo == CAMINHO_DO_SAVE,
			"o caminho do save continua na folha, em campo proprio, fora do rotulo")
	_ok(continuar.tooltip_text == tela.motivo_do_continuar(),
			"o tooltip do Continuar repete o motivo, sem caminho")
	var motivo := tela.find_child("MotivoDoContinuar", true, false) as Label
	_ok(motivo != null and motivo.visible, "o motivo do Continuar e um rotulo visivel, nao so tooltip")
	_ok(motivo != null and motivo.text == tela.motivo_do_continuar(),
			"o rotulo do motivo mostra o texto sem caminho")
	var caixa_do_botao: Rect2 = continuar.get_global_rect()
	var caixa_do_motivo: Rect2 = motivo.get_global_rect()
	_ok(caixa_do_motivo.position.x >= caixa_do_botao.end.x,
			"o motivo fica a direita do Continuar: motivo em %.1f, botao acaba em %.1f"
			% [caixa_do_motivo.position.x, caixa_do_botao.end.x])
	_ok(absf(caixa_do_motivo.get_center().y - caixa_do_botao.get_center().y)
			<= caixa_do_botao.size.y * 0.5, "o motivo fica na mesma linha do botao")
	_ok(tela.botao_do_menu_com_foco() == "Nova partida",
			"com o Continuar desabilitado o foco cai no Nova partida, e nao num item morto")

	# Com save, o Continuar habilita e o motivo some: a prova de que o rotulo nao e decoracao.
	tela.mostrar(true, CAMINHO_DO_SAVE)
	_ok(not continuar.disabled and tela.motivo_do_continuar() == "",
			"com save o Continuar habilita e o motivo fica vazio")
	_ok(not motivo.visible, "com save o rotulo do motivo some")
	_ok(tela.botao_do_menu_com_foco() == "Continuar", "com save o foco cai no Continuar")
	tela.mostrar_sem_salvamento(CAMINHO_DO_SAVE)

	# Nada de palavra no alto: a faixa dos 90 px de cima so tem marca e regua.
	var visiveis := _textos_visiveis(tela)
	_ok(visiveis.size() >= 8, "a tela tem %d rotulos visiveis para conferir" % visiveis.size())
	var no_alto: Array = []
	var fora_do_titulo: Array = []
	var permitidos: Array = esperados.duplicate()
	permitidos.append(tela.texto_do_rodape())
	permitidos.append("Setas escolhem   ·   Enter confirma   ·   Esc volta")
	permitidos.append(tela.motivo_do_continuar())
	for par in visiveis:
		var texto := String(par[0])
		var caixa: Rect2 = par[1]
		if caixa.position.y < FAIXA_DO_ALTO:
			no_alto.append(texto)
		if not permitidos.has(texto):
			fora_do_titulo.append(texto)
	_ok(no_alto.is_empty(), "nenhuma palavra na faixa de cima da tela: %s" % ", ".join(no_alto))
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

	var regua := tela.find_child("Regua", true, false) as Control
	_ok(regua != null and regua.visible, "a regua existe e esta visivel")
	var caixa_da_regua: Rect2 = regua.get_global_rect()
	_ok(is_equal_approx(regua.size.x, 576.0) and is_equal_approx(regua.size.y, 128.0),
			"a regua mede 576 por 128 px")
	_ok(is_equal_approx(caixa_da_regua.get_center().x, TELA.x * 0.5),
			"a regua fica centrada na horizontal")
	_ok(caixa_da_regua.get_center().y < FAIXA_DO_ALTO * 2.0,
			"a regua e a marca ocupam a faixa de cima (centro em %.1f px)" % caixa_da_regua.get_center().y)
	var marca_grande := tela.find_child("MarcaGrande", true, false) as Control
	_ok(marca_grande != null and is_equal_approx(marca_grande.size.x, 256.0),
			"a marca d'agua do fundo usa o tamanho de 256 px")
	var cor_da_marca_agua: Color = marca_grande.get("cor")
	_ok(cor_da_marca_agua.a < 0.2, "a marca d'agua fica discreta, abaixo de 0,2 de alfa")
	var marca_dos_creditos := tela.find_child("MarcaDosCreditos", true, false) as Control
	_ok(marca_dos_creditos != null and is_equal_approx(marca_dos_creditos.size.x, 64.0),
			"a marca dos creditos usa o tamanho de 64 px")

	# O rodapé de versão e data de build, vindo do ProjectSettings.
	var versao := String(ProjectSettings.get_setting("application/config/version", "0"))
	var build := String(ProjectSettings.get_setting("application/config/build", ""))
	if build == "":
		build = Time.get_date_string_from_system()
	_ok(tela.texto_do_rodape() == "v%s  ·  build %s" % [versao, build],
			"o rodape monta a versao e o build do ProjectSettings")
	_ok(tela.texto_do_rodape().contains("1.0.0") and tela.texto_do_rodape().contains("2026.12.02"),
			"o rodape mostra 1.0.0 e a data 2026.12.02")
	var rodape := tela.find_child("Rodape", true, false) as Label
	_ok(rodape != null and rodape.visible and rodape.get_global_rect().position.y > TELA.y * 0.9,
			"o rodape fica no pe da tela, abaixo de 810 px")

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

	# Opções: a tela cheia existente e o que ficou de fora, escrito.
	tela.mostrar_opcoes()
	_ok(tela.opcoes_em_exibicao(), "Opcoes abre em painel proprio")
	var opcoes := tela.texto_das_opcoes()
	_ok(opcoes.contains("Tela cheia"), "as opcoes anunciam a tela cheia")
	_ok(opcoes.contains("Ficaram de fora"), "as opcoes escrevem o que ficou de fora")
	_ok(not tela.creditos_em_exibicao(), "abrir Opcoes fecha os Creditos")
	tela.atualizar_tela_cheia(true)
	var painel_opcoes := tela.find_child("Opcoes", true, false)
	var alternar := painel_opcoes.find_child("Alternar", true, false) as Button
	_ok(alternar != null and String(alternar.text) == "Alternar tela cheia",
			"o botao de tela cheia tem rotulo proprio")
	tela._unhandled_input(_tecla(KEY_ESCAPE))
	_ok(not tela.opcoes_em_exibicao(), "Esc fecha as opcoes")
	_ok(tela.botao_do_menu_com_foco() == "Nova partida", "ao fechar o painel o foco volta ao menu")

	# No título, Esc não abre nada nem fecha a tela: quem sai é o item "Sair".
	tela._unhandled_input(_tecla(KEY_ESCAPE))
	_ok(tela.em_exibicao(), "Esc no titulo nao fecha a tela de titulo")

	# As medidas do layout de 1600x900 que o documento cita, conferidas na função que as calcula.
	var l: Dictionary = tela.layout_para(TELA)
	_ok(_perto(float(l["margem"]), 88.0) and _perto(float(l["coluna"]), 416.0),
			"o layout de 1600x900 usa margem de 88 px e coluna de 416 px")
	_ok(_perto(float(l["altura_botao"]), 46.8) and _perto(float(l["passo"]), 59.4),
			"cada item mede 46,8 px de altura e o passo entre eles e 59,4 px")
	var botoes_do_layout: Array = l["botoes"]
	var primeiro: Rect2 = botoes_do_layout[0]
	var quinto: Rect2 = botoes_do_layout[4]
	_ok(_perto(primeiro.position.y, 423.0) and _perto(quinto.position.y, 660.6),
			"o menu comeca em y 423 e o quinto item em y 660,6")
	_ok(_perto(primeiro.size.x, 416.0) and _perto(primeiro.size.y, 46.8),
			"o item do menu ocupa a coluna inteira de 416 px")
	var motivo_do_layout: Rect2 = l["motivo"]
	_ok(_perto(motivo_do_layout.position.x, 536.0) and _perto(motivo_do_layout.position.y, 482.4)
			and _perto(motivo_do_layout.size.x, 480.0) and _perto(motivo_do_layout.size.y, 46.8),
			"o motivo do Continuar fica em 536, 482,4, com 480 por 46,8 px")
	var regua_do_layout: Rect2 = l["regua"]
	_ok(_perto(regua_do_layout.position.x, 512.0) and _perto(regua_do_layout.position.y, 93.5)
			and _perto(regua_do_layout.size.x, 576.0) and _perto(regua_do_layout.size.y, 128.0),
			"a regua fica em 512, 93,5, com 576 por 128 px")
	_ok(_perto(float(l["rodape"].position.y), 844.2) and _perto(float(l["dica"].position.x), 800.0),
			"o rodape e a dica ficam em y 844,2, um de cada lado do centro")
	var marca_do_layout: Rect2 = l["marca_grande"]
	_ok(_perto(marca_do_layout.get_center().x, 1184.0) and _perto(marca_do_layout.get_center().y, 495.0),
			"a marca d'agua de 256 px fica centrada em 1184, 495")
	var painel_do_layout: Dictionary = tela._layout_do_painel(TELA)
	var painel: Rect2 = painel_do_layout["painel"]
	_ok(_perto(painel.position.x, 320.0) and _perto(painel.position.y, 120.0)
			and _perto(painel.size.x, 960.0) and _perto(painel.size.y, 660.0),
			"os paineis de creditos e opcoes medem 960 por 660 px, em 320, 120")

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


func _conferir_pausa() -> void:
	_voltas_ao_jogo = 0
	var camada := CanvasLayer.new()
	camada.name = "PausaDaProva"
	camada.layer = 7
	get_root().add_child(camada)
	var pausa = TITULO.new()
	pausa.modo = TITULO.MODO_PAUSA
	camada.add_child(pausa)
	pausa.montar()
	_ok(not pausa.em_exibicao(), "a pausa nasce fechada, sem piscar no primeiro quadro")
	pausa.pedido_voltar_ao_jogo.connect(_ao_voltar_ao_jogo)
	pausa.abrir()
	_ok(pausa.em_exibicao(), "a pausa abre")
	var textos: Array = []
	for b in pausa.lista_do_menu():
		textos.append(String((b as Button).text))
	var esperados: Array = []
	for item in TITULO.ITENS_DA_PAUSA:
		esperados.append(String(item))
	_ok(pausa.botoes_do_menu() == 2 and textos == esperados,
			"a pausa tem dois itens: Continuar e Sair do jogo")
	_ok(not textos.has("Creditos") and not textos.has("Opcoes"),
			"a pausa nao tem creditos nem opcoes, ela nao e a tela de titulo")
	_ok(pausa.find_child("Regua", true, false) == null
			and pausa.find_child("MarcaGrande", true, false) == null,
			"a pausa nao tem a regua nem a marca grande do titulo")
	var cartao := pausa.find_child("CartaoDaPausa", true, false) as Control
	_ok(cartao != null and cartao.visible, "a pausa desenha um cartao proprio")
	var caixa: Rect2 = cartao.get_global_rect()
	_ok(absf(caixa.get_center().x - TELA.x * 0.5) < 2.0
			and absf(caixa.get_center().y - TELA.y * 0.5) < 2.0,
			"o cartao da pausa fica centrado na tela, em %.0f por %.0f"
			% [caixa.get_center().x, caixa.get_center().y])
	_ok(_perto(caixa.size.x, 480.0) and _perto(caixa.size.y, 225.6),
			"o cartao da pausa mede 480 por 225,6 px")
	_ok(_perto(caixa.position.x, 560.0) and _perto(caixa.position.y, 337.0),
			"o cartao da pausa comeca em 560, 337")
	_ok(not _tem_texto(pausa, "Turno"), "a pausa nao e a barra de turno")
	pausa._unhandled_input(_tecla(KEY_ESCAPE))
	_ok(_voltas_ao_jogo == 1, "Esc na pausa pede volta ao jogo")
	pausa.fechar()
	_ok(not pausa.em_exibicao(), "fechar devolve o jogo")
	_ok(_voltas_ao_jogo == 1, "fechar nao pede volta ao jogo de novo")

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
	var cena = MAIN.new()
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
	_ok(cena.pausa == null or not cena.pausa.em_exibicao(),
			"antes da prova de Esc nao existe pausa aberta")
	cena._select(int(cena.jogo.unidades[0].id))
	_ok(cena.selecionada >= 0, "a prova deixa uma unidade de verdade selecionada")
	cena._unhandled_input(_tecla(KEY_ESCAPE))
	_ok(cena.selecionada < 0, "Esc com unidade selecionada solta a peca, como antes")
	_ok(cena.pausa == null or not cena.pausa.em_exibicao(),
			"Esc com unidade selecionada nao abre a pausa")

	# Esc abre a pausa, que é tela própria e não o título.
	cena._unhandled_input(_tecla(KEY_ESCAPE))
	_ok(cena.pausa != null and cena.pausa.em_exibicao(), "Esc na partida abre o menu de pausa")
	_ok(cena.tela_de_titulo == null, "a pausa nao e a tela de titulo")
	var textos_da_pausa: Array = []
	for b in cena.pausa.lista_do_menu():
		textos_da_pausa.append(String((b as Button).text))
	_ok(textos_da_pausa.size() == 2 and textos_da_pausa.has("Continuar")
			and textos_da_pausa.has("Sair do jogo"), "a pausa da cena real tem Continuar e Sair do jogo")
	_ok(cena.pausa.find_child("Creditos", true, false) == null,
			"a pausa da cena real nao tem o painel de creditos")
	_ok(_camadas(cena).has(7) and _camadas(cena).has(1),
			"a pausa vive na camada 7, sobre a HUD da camada 1")

	cena._unhandled_input(_tecla(KEY_ESCAPE))
	_ok(not cena.pausa.em_exibicao(), "Esc de novo fecha a pausa e volta ao jogo")
	_ok(not bool(cena._no_titulo) and cena.jogo != null, "a partida continua atras da pausa")

	# F10 continua abrindo o menu da HUD, como a dica promete.
	cena._unhandled_input(_tecla(KEY_F10))
	_ok(cena.hud.menu_em_exibicao(), "F10 continua abrindo o menu da HUD")
	_ok(cena.hud.lista_do_menu().size() == 5, "o menu da HUD continua com cinco botoes")
	_ok(cena.tela_de_titulo == null and not cena.pausa.em_exibicao(),
			"F10 nao abre o titulo nem a pausa")
	_esconder_paineis(cena)

	# F10 com a pausa aberta fecha a pausa e abre o menu da HUD, sem empilhar telas.
	cena._unhandled_input(_tecla(KEY_ESCAPE))
	_ok(cena.pausa.em_exibicao(), "a pausa reabre para a prova do F10")
	cena._unhandled_input(_tecla(KEY_F10))
	_ok(not cena.pausa.em_exibicao() and cena.hud.menu_em_exibicao(),
			"F10 com a pausa aberta fecha a pausa e abre o menu da HUD")
	_esconder_paineis(cena)

	get_root().remove_child(cena)
	cena.free()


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


func _ao_meio() -> void:
	_meio_feito += 1


func _ao_fim() -> void:
	_fim_feito += 1


func _ao_voltar_ao_jogo() -> void:
	_voltas_ao_jogo += 1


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


func _perto(a: float, b: float, tolerancia := 0.01) -> bool:
	return absf(a - b) <= tolerancia


func _ok(condicao: bool, texto: String) -> void:
	provas += 1
	if condicao:
		return
	falhas += 1
	print("FALHA: ", texto)
