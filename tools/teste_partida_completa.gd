extends SceneTree
# Prova da partida inteira de ponta a ponta: do turno 1 ao painel de fim, sem ninguem no teclado.
#
# A IA joga pelos dois lados: `jogar_rival_de(0)` aplica no dono do jogador a mesma lista de
# comandos que os rivais recebem, com `pedido["jogador"] = 0`, entao a partida tem quem produza,
# pesquise, mova e ataque dos dois lados e chega ao fim pela regra de verdade, nao por um estado
# montado a mao.
#
# Quatro partidas: vitoria e derrota num mapa de dois donos, e vitoria e derrota no mapa grande de
# seis donos, com o que a simulacao decide e o que o painel de fim mostra em cada uma. A quinta
# parte salva uma partida no meio pelo SalvarScript, le de volta num Jogo novo e continua ate o fim,
# conferindo que o estado volta inteiro e que o fim e o mesmo. Roda sem tela:
#   Godot --headless --path . --script tools/teste_partida_completa.gd --quit

const JOGO := preload("res://scripts/sim/jogo.gd")
const HUD := preload("res://scripts/hud.gd")
const CONFIG := preload("res://scripts/ui/config.gd")
const SALVAR := preload("res://scripts/sim/salvar.gd")

# As quatro sementes foram medidas antes de virar prova, a IA comandando os dois lados na ordem do
# jogo: no 24x18 com dois donos a 7 fecha em vitoria do jogador no turno 130 e a 20261215 em derrota
# no turno 175; no 34x24 com seis donos a 14 fecha em vitoria no turno 109 e a 7 em derrota no turno
# 87. Todas por condicao de vitoria e antes do limite de 300 turnos. Trocar a semente muda o fim, e
# e por isso que ela e constante aqui: a prova nao pode depender do sorteio da maquina.
# Os turnos do 34x24 foram remedidos em 14/12/2026, na rodada do doc 100: o item 9 (batedor na IA)
# e o item 7 (Nave presa a era Industrial) mudam o plano do rival, entao o fim deixa de cair nos
# turnos 89 e 88 da medicao anterior. O tipo e o vencedor continuam os mesmos; a prova segue
# cobrindo fim por condicao, nao o numero antigo.
const SEMENTE_DA_VITORIA := 7
const SEMENTE_DA_DERROTA := 20261215
const LARGURA := 24
const ALTURA := 18
# O mapa grande e o da cena (34x24 em scripts/main.gd), com os seis donos que o mapa comporta. Nao
# e o mesmo caminho do mapa pequeno: sao seis inicios sorteados, seis IAs por turno e a mesma regra
# de fim.
const LARGURA_GRANDE := 34
const ALTURA_GRANDE := 24
const OPONENTES_GRANDES := 5
const SEMENTE_DA_VITORIA_GRANDE := 14
const SEMENTE_DA_DERROTA_GRANDE := 7
const TURNO_DA_VITORIA_GRANDE := 109
const TURNO_DA_DERROTA_GRANDE := 87
# Partida que termina no turno 1 nao prova nada: o fim por condicao precisa de turnos jogados.
const TURNOS_MINIMOS := 20
# Turno em que a partida do save no meio e salva: nem no comeco, quando quase nada aconteceu, nem
# no fim, quando o painel ja esta perto. No meio, com cidade, unidade, pesquisa e melhoria no mapa.
const TURNO_DO_SAVE := 40

# Total esperado de provas: o N e um contrato, nao um acidente da maquina.
# Uma prova que aborta antes de contar (SCRIPT ERROR na avaliacao do argumento
# do _ok, por exemplo) nao soma em provas nem em falhas, entao so o total
# entrega o aborto.
const TOTAL_ESPERADO := 80

var provas := 0
var falhas := 0
var hud: CanvasLayer
# Nome do povo do jogador e do vencedor da partida de derrota: as frases da simulacao comecam
# com eles, e a tela troca um por "Voce" e mantem o outro.
var nome_do_jogador := ""
var nome_do_vencedor_da_derrota := ""
# Estado e motivo do fim da partida de derrota: a prova de reabrir o painel usa o mesmo estado que
# fechou a partida, como o _mostrar_painel_fim do main guarda.
var estado_do_fim: Dictionary = {}
var motivo_do_fim := ""


func _initialize() -> void:
	print("== partida inteira, do turno 1 ao painel de fim ==")
	# O HUD so entra na arvore de verdade depois do primeiro quadro: sem isso o viewport e nulo.
	_rodar.call_deferred()


func _rodar() -> void:
	await process_frame
	hud = HUD.new()
	# O objeto de configuracoes e do main, e a tela le dele: aqui ele nasce vazio, sem tocar em
	# user://config.cfg, para a prova nao depender do arquivo do jogador.
	hud.config = CONFIG.new()
	get_root().add_child(hud)
	hud.montar()
	hud.mostrar_menu(false)
	_ok(hud.is_inside_tree(), "o HUD entrou na arvore de cena")
	_conferir_vitoria()
	_conferir_derrota()
	_conferir_mapa_grande()
	_conferir_determinismo()
	_conferir_save_no_meio()
	_conferir_reabrir_o_painel()
	print("")
	if provas != TOTAL_ESPERADO:
		print("FALHOU: TESTE DA PARTIDA INTEIRA: contou %d provas, esperava %d" % [provas, TOTAL_ESPERADO])
		falhas += 1
	print("provas: %d | falhas: %d" % [provas, falhas])
	if falhas > 0:
		print("TESTE DA PARTIDA INTEIRA FALHOU")
		quit(1)
	else:
		print("TESTE DA PARTIDA INTEIRA OK")
		quit(0)


# ------------------------------------------------------------------ 1: vitoria

func _conferir_vitoria() -> void:
	var j = JOGO.new()
	_ok(j.iniciar(SEMENTE_DA_VITORIA, LARGURA, ALTURA), "a partida de vitoria inicia no mapa %dx%d" % [LARGURA, ALTURA])
	nome_do_jogador = String(j.jogadores[0].nome)
	var fim := _jogar_ate_o_fim(j)
	var estado: Dictionary = fim["estado"]
	print("partida de vitoria: fase %s no turno %d, tipo %s, motivo %s" % [
		String(fim["fase"]), int(fim["turnos"]), String(estado.get("tipo", "")), String(estado.get("motivo", ""))])
	_ok(String(fim["fase"]) == "vitoria",
		"a partida jogada ate o fim termina em vitoria, terminou em %s no turno %d" % [String(fim["fase"]), int(fim["turnos"])])
	# A fase que o turno devolve e a fase que a cena le sao a mesma conta por dois caminhos: o
	# fechamento do turno chama estado_partida(), e a prova chama de novo depois.
	_ok(String(estado.get("fase", "")) == String(fim["fase"]),
		"o estado da partida devolve a mesma fase que o turno fechou (%s)" % String(estado.get("fase", "")))
	_ok(int(estado.get("vencedor", -1)) == 0, "quem venceu foi o dono do jogador, veio %d" % int(estado.get("vencedor", -1)))
	_ok(String(estado.get("tipo", "")) == "ciencia", "a vitoria foi por ciencia, veio %s" % String(estado.get("tipo", "")))
	var motivo := String(estado.get("motivo", ""))
	_ok(motivo.contains("ciência"), "o motivo da simulacao fala da ciencia: %s" % motivo)
	_ok(motivo.contains("tecnologias"), "o motivo da simulacao fala das tecnologias da meta: %s" % motivo)
	_ok(motivo.begins_with(nome_do_jogador + " "),
		"o motivo comeca com o nome do povo do jogador (%s): %s" % [nome_do_jogador, motivo])
	_ok(int(fim["turnos"]) < JOGO.TURNO_LIMITE,
		"a partida fechou por condicao antes do limite de %d turnos, no turno %d" % [JOGO.TURNO_LIMITE, int(fim["turnos"])])
	_ok(int(fim["turnos"]) > TURNOS_MINIMOS, "a partida durou %d turnos, mais que os %d minimos" % [int(fim["turnos"]), TURNOS_MINIMOS])
	# O jogador jogou de verdade: sem ordem aplicada nele, a partida seria um espectador perdendo.
	var ordens := int(fim["ordens_do_jogador"])
	_ok(ordens * 2 >= int(fim["turnos"]),
		"o dono do jogador deu ordem em %d dos %d turnos, pelo menos metade" % [ordens, int(fim["turnos"])])

	hud.mostrar_fim(String(estado.get("fase", "")), motivo, estado)
	_ok(hud.painel_fim_em_exibicao(), "o painel de fim abre na vitoria")
	_ok(hud.titulo_do_fim() == "Vitória", "o titulo do painel e Vitoria, veio %s" % hud.titulo_do_fim())
	var cor_do_titulo: Color = hud._lbl_fim_titulo.get_theme_color("font_color")
	_ok(cor_do_titulo == hud.VERDE, "o titulo da vitoria sai na cor de vitoria")
	var texto: String = hud.texto_do_fim()
	_ok(texto.begins_with("Você venceu"), "o painel diz que voce venceu: %s" % texto.split("\n")[0])
	_ok(not texto.contains(nome_do_jogador),
		"o painel nao deixa o nome do povo do jogador na frase da vitoria: %s" % texto.split("\n")[0])
	_ok(texto.contains("Legado"), "o painel lista o Legado dos dois lados")
	_ok(texto.contains("Ciência"), "o painel lista as tecnologias da partida")
	_ok(texto.contains("Cultura"), "o painel lista a cultura da partida")


# ------------------------------------------------------------------ 2: derrota

func _conferir_derrota() -> void:
	var j = JOGO.new()
	_ok(j.iniciar(SEMENTE_DA_DERROTA, LARGURA, ALTURA), "a partida de derrota inicia no mapa %dx%d" % [LARGURA, ALTURA])
	var fim := _jogar_ate_o_fim(j)
	var estado: Dictionary = fim["estado"]
	print("partida de derrota: fase %s no turno %d, tipo %s, motivo %s" % [
		String(fim["fase"]), int(fim["turnos"]), String(estado.get("tipo", "")), String(estado.get("motivo", ""))])
	_ok(String(fim["fase"]) == "derrota",
		"a partida jogada ate o fim termina em derrota, terminou em %s no turno %d" % [String(fim["fase"]), int(fim["turnos"])])
	_ok(String(estado.get("fase", "")) == String(fim["fase"]),
		"o estado da partida devolve a mesma fase que o turno fechou (%s)" % String(estado.get("fase", "")))
	var vencedor := int(estado.get("vencedor", -1))
	_ok(vencedor != 0 and vencedor > 0, "quem venceu foi outro povo, veio o dono %d" % vencedor)
	_ok(String(estado.get("tipo", "")) == "ciencia", "a derrota foi por ciencia, veio %s" % String(estado.get("tipo", "")))
	var motivo := String(estado.get("motivo", ""))
	_ok(motivo.contains("ciência"), "o motivo da simulacao fala da ciencia: %s" % motivo)
	nome_do_vencedor_da_derrota = String(j.jogadores[vencedor].nome) if vencedor > 0 else ""
	_ok(nome_do_vencedor_da_derrota != "" and motivo.begins_with(nome_do_vencedor_da_derrota + " "),
		"o motivo comeca com o nome de quem venceu (%s): %s" % [nome_do_vencedor_da_derrota, motivo])
	_ok(int(fim["turnos"]) < JOGO.TURNO_LIMITE,
		"a derrota fechou por condicao antes do limite de %d turnos, no turno %d" % [JOGO.TURNO_LIMITE, int(fim["turnos"])])
	# Perder jogando e diferente de perder parado: o dono do jogador deu ordem nos turnos dele.
	_ok(int(fim["ordens_do_jogador"]) > 0,
		"o dono do jogador deu ordem em %d turnos antes de perder" % int(fim["ordens_do_jogador"]))

	estado_do_fim = estado
	motivo_do_fim = motivo
	hud.mostrar_fim(String(estado.get("fase", "")), motivo, estado)
	_ok(hud.painel_fim_em_exibicao(), "o painel de fim abre na derrota")
	_ok(hud.titulo_do_fim() == "Derrota", "o titulo do painel e Derrota, veio %s" % hud.titulo_do_fim())
	var cor_do_titulo: Color = hud._lbl_fim_titulo.get_theme_color("font_color")
	_ok(cor_do_titulo == hud.VERMELHO, "o titulo da derrota sai na cor de derrota")
	var texto: String = hud.texto_do_fim()
	_ok(not texto.begins_with("Você venceu"), "o painel nao diz que voce venceu: %s" % texto.split("\n")[0])
	_ok(texto.contains(nome_do_vencedor_da_derrota + " venceu"),
		"o painel mantem o nome de quem venceu: %s" % texto.split("\n")[0])
	_ok(texto.contains("Legado"), "o painel da derrota lista o Legado dos dois lados")


# ------------------------------------------------------------------ 3: mapa grande, seis donos

func _conferir_mapa_grande() -> void:
	# O mapa da cena: 34x24 e seis donos. Nao e o mapa pequeno com mais gente: sao seis inicios
	# sorteados pelo distanciamento e seis IAs jogando por turno, e a partida tem de fechar pela
	# mesma regra, no mesmo limite de turnos, com o mesmo painel.
	var j = JOGO.new()
	_ok(j.iniciar(SEMENTE_DA_VITORIA_GRANDE, LARGURA_GRANDE, ALTURA_GRANDE, {"oponentes": OPONENTES_GRANDES}),
		"a partida de vitoria do mapa grande inicia no %dx%d com %d oponentes" % [LARGURA_GRANDE, ALTURA_GRANDE, OPONENTES_GRANDES])
	var donos := int(j.numero_de_donos())
	_ok(donos == 6, "o mapa grande tem seis donos, veio %d" % donos)
	var povos: Dictionary = {}
	for dono in j.jogadores:
		povos[String(dono.nome)] = true
	_ok(povos.size() == 6, "os seis donos sao seis povos diferentes, vieram %d" % povos.size())
	var nome_do_jogador_grande := String(j.jogadores[0].nome)
	var fim := _jogar_ate_o_fim(j)
	var estado: Dictionary = fim["estado"]
	print("partida de vitoria no mapa grande: fase %s no turno %d, tipo %s, motivo %s" % [
		String(fim["fase"]), int(fim["turnos"]), String(estado.get("tipo", "")), String(estado.get("motivo", ""))])
	_ok(String(fim["fase"]) == "vitoria",
		"a partida de seis donos jogada ate o fim termina em vitoria, terminou em %s no turno %d" % [String(fim["fase"]), int(fim["turnos"])])
	_ok(int(fim["turnos"]) == TURNO_DA_VITORIA_GRANDE,
		"a vitoria de seis donos fecha no turno %d, fechou no %d" % [TURNO_DA_VITORIA_GRANDE, int(fim["turnos"])])
	_ok(int(fim["turnos"]) < JOGO.TURNO_LIMITE,
		"a partida de seis donos fechou por condicao antes do limite de %d turnos" % JOGO.TURNO_LIMITE)
	_ok(int(fim["turnos"]) > TURNOS_MINIMOS, "a partida de seis donos durou %d turnos, mais que os %d minimos" % [int(fim["turnos"]), TURNOS_MINIMOS])
	_ok(String(estado.get("fase", "")) == String(fim["fase"]),
		"o estado da partida de seis donos devolve a mesma fase que o turno fechou (%s)" % String(estado.get("fase", "")))
	_ok(int(estado.get("vencedor", -1)) == 0, "quem venceu a partida de seis donos foi o dono do jogador, veio %d" % int(estado.get("vencedor", -1)))
	_ok(String(estado.get("tipo", "")) == "ciencia", "a vitoria de seis donos foi por ciencia, veio %s" % String(estado.get("tipo", "")))
	var motivo := String(estado.get("motivo", ""))
	_ok(motivo.contains("ciência"), "o motivo da vitoria de seis donos fala da ciencia: %s" % motivo)
	_ok(motivo.begins_with(nome_do_jogador_grande + " "),
		"o motivo da vitoria de seis donos comeca com o nome do povo do jogador (%s): %s" % [nome_do_jogador_grande, motivo])
	var ordens := int(fim["ordens_do_jogador"])
	_ok(ordens * 2 >= int(fim["turnos"]),
		"o dono do jogador deu ordem em %d dos %d turnos da partida de seis donos, pelo menos metade" % [ordens, int(fim["turnos"])])
	# O ultimo turno guarda um passo por dono: e a prova de que os seis jogaram, e de que o passo do
	# jogador entra por ultimo, depois dos rivais, que e a ordem do jogo.
	var passos := _donos_do_ultimo_turno(j)
	_ok(passos.size() == 6, "o ultimo turno da partida de seis donos tem um passo por dono, teve %d" % passos.size())
	var vistos: Dictionary = {}
	for dono in passos:
		vistos[int(dono)] = true
	_ok(vistos.size() == 6, "os seis donos aparecem no ultimo turno, apareceram %d" % vistos.size())
	_ok(passos.size() > 0 and int(passos[passos.size() - 1]) == 0,
		"o passo do jogador e o ultimo do turno, veio o dono %s" % str(passos))

	# A derrota no mapa grande e outra semente e outro caminho de fim: o jogador perde para um dos
	# cinco rivais, com os seis donos de pe desde o turno 1.
	var j2 = JOGO.new()
	_ok(j2.iniciar(SEMENTE_DA_DERROTA_GRANDE, LARGURA_GRANDE, ALTURA_GRANDE, {"oponentes": OPONENTES_GRANDES}),
		"a partida de derrota do mapa grande inicia com seis donos")
	_ok(int(j2.numero_de_donos()) == 6, "a partida de derrota do mapa grande tambem tem seis donos, veio %d" % int(j2.numero_de_donos()))
	var fim2 := _jogar_ate_o_fim(j2)
	var estado2: Dictionary = fim2["estado"]
	print("partida de derrota no mapa grande: fase %s no turno %d, tipo %s, motivo %s" % [
		String(fim2["fase"]), int(fim2["turnos"]), String(estado2.get("tipo", "")), String(estado2.get("motivo", ""))])
	_ok(String(fim2["fase"]) == "derrota",
		"a partida de derrota de seis donos termina em derrota, terminou em %s no turno %d" % [String(fim2["fase"]), int(fim2["turnos"])])
	_ok(int(fim2["turnos"]) == TURNO_DA_DERROTA_GRANDE,
		"a derrota de seis donos fecha no turno %d, fechou no %d" % [TURNO_DA_DERROTA_GRANDE, int(fim2["turnos"])])
	_ok(int(fim2["turnos"]) < JOGO.TURNO_LIMITE,
		"a derrota de seis donos fechou antes do limite de %d turnos" % JOGO.TURNO_LIMITE)
	var vencedor := int(estado2.get("vencedor", -1))
	_ok(vencedor > 0 and vencedor < 6, "quem venceu a derrota de seis donos foi um dos cinco rivais, veio o dono %d" % vencedor)
	_ok(String(estado2.get("tipo", "")) == "ciencia", "a derrota de seis donos foi por ciencia, veio %s" % String(estado2.get("tipo", "")))
	_ok(int(fim2["ordens_do_jogador"]) > 0,
		"o dono do jogador deu ordem em %d turnos antes de perder no mapa grande" % int(fim2["ordens_do_jogador"]))


# ------------------------------------------------------------------ 4: determinismo

func _conferir_determinismo() -> void:
	# A mesma semente com o mesmo roteiro tem de dar a mesma partida, inclusive o estado inteiro:
	# e o que permite uma prova de partida inteira valer como prova de regra.
	var j = JOGO.new()
	j.iniciar(SEMENTE_DA_VITORIA, LARGURA, ALTURA)
	var fim := _jogar_ate_o_fim(j)
	var assinatura := String(j.assinatura())
	var j2 = JOGO.new()
	j2.iniciar(SEMENTE_DA_VITORIA, LARGURA, ALTURA)
	var fim2 := _jogar_ate_o_fim(j2)
	_ok(String(fim2["fase"]) == String(fim["fase"]), "as duas partidas da mesma semente terminam na mesma fase (%s)" % String(fim["fase"]))
	_ok(int(fim2["turnos"]) == int(fim["turnos"]), "as duas terminam no mesmo turno (%d)" % int(fim["turnos"]))
	_ok(String(fim2["estado"].get("motivo", "")) == String(fim["estado"].get("motivo", "")),
		"as duas terminam com o mesmo motivo")
	_ok(String(j2.assinatura()) == assinatura, "as duas terminam com a mesma assinatura de estado (%s)" % assinatura)


# ------------------------------------------------------------------ 5: save no meio

func _conferir_save_no_meio() -> void:
	# Salvar no meio da partida e continuar: o que o F5 e o F9 fazem na cena. A prova grava o
	# retrato pelo mesmo SalvarScript que o main usa, le de volta, monta um Jogo novo pelo
	# carregar_retrato e segue a partida pelos dois lados ate o fim, conferindo que o estado volta
	# inteiro no instante do save e que o fim e o mesmo.
	#
	# Onde grava: user://teste_save_no_meio.json, um nome que ninguem mais usa. O
	# user://partida.json do dono nao e tocado, e o arquivo da prova e apagado no fim.
	var caminho := "user://teste_save_no_meio.json"
	var vivo = JOGO.new()
	_ok(vivo.iniciar(SEMENTE_DA_VITORIA, LARGURA, ALTURA), "a partida do save no meio inicia no mapa %dx%d" % [LARGURA, ALTURA])
	for turno in range(TURNO_DO_SAVE):
		vivo.jogar_rival_de(0)
		vivo.avancar_turno()
	var turno_do_save: int = int(vivo.turno)
	var assinatura_do_save: String = String(vivo.assinatura())
	_ok(turno_do_save == TURNO_DO_SAVE + 1,
		"a partida chegou ao turno %d antes de salvar" % turno_do_save)

	var gravado: Dictionary = SALVAR.gravar(caminho, SALVAR.montar(vivo.retrato_para_arquivo()))
	_ok(bool(gravado.get("ok", false)), "o retrato da partida grava no disco: %s" % String(gravado.get("motivo", "")))
	var lido: Dictionary = SALVAR.ler(caminho)
	_ok(bool(lido.get("ok", false)), "o arquivo gravado le de volta: %s" % String(lido.get("motivo", "")))
	var estado_salvo: Dictionary = lido.get("estado", {})
	var versao_do_arquivo: int = int(lido.get("versao_origem", SALVAR.versao()))
	var conferido: Dictionary = SALVAR.conferir(estado_salvo, versao_do_arquivo)
	_ok(bool(conferido.get("ok", false)), "o arquivo passa na conferencia do proprio save: %s" % String(conferido.get("motivo", "")))

	var carga = JOGO.new()
	_ok(carga.carregar_retrato(estado_salvo), "a partida volta num Jogo novo pelo carregar_retrato")
	_ok(int(carga.turno) == turno_do_save, "a partida carregada volta no turno %d, veio no %d" % [turno_do_save, int(carga.turno)])
	_ok(int(carga.semente) == SEMENTE_DA_VITORIA and int(carga.mapa.largura) == LARGURA and int(carga.mapa.altura) == ALTURA,
		"a partida carregada guarda a semente e o tamanho do mapa (%dx%d)" % [int(carga.mapa.largura), int(carga.mapa.altura)])
	# A assinatura cobre o mapa, os seis numeros de cada dono, politica, doutrina, era dourada,
	# grandes pessoas, melhorias, cidades, unidades e acampamentos: e o estado inteiro num texto so.
	_ok(String(carga.assinatura()) == assinatura_do_save,
		"o estado inteiro volta igual ao do instante do save (assinatura de %d caracteres)" % assinatura_do_save.length())

	# Agora as duas partidas seguem para o fim: a que nunca parou e a que foi salva e carregada.
	var fim_do_vivo := _jogar_ate_o_fim(vivo)
	var fim_da_carga := _jogar_ate_o_fim(carga)
	var estado_do_vivo: Dictionary = fim_do_vivo["estado"]
	var estado_da_carga: Dictionary = fim_da_carga["estado"]
	print("partida salva no turno %d: sem parar fase %s no turno %d | carregada fase %s no turno %d" % [
		turno_do_save, String(fim_do_vivo["fase"]), int(fim_do_vivo["turnos"]),
		String(fim_da_carga["fase"]), int(fim_da_carga["turnos"])])
	_ok(String(fim_da_carga["fase"]) == String(fim_do_vivo["fase"]),
		"a partida carregada termina na mesma fase da que nunca parou (%s)" % String(fim_da_carga["fase"]))
	_ok(int(fim_da_carga["turnos"]) == int(fim_do_vivo["turnos"]),
		"a partida carregada termina no mesmo turno (%d), como a que nunca parou (%d)" % [
			int(fim_da_carga["turnos"]), int(fim_do_vivo["turnos"])])
	_ok(String(estado_da_carga.get("motivo", "")) == String(estado_do_vivo.get("motivo", "")),
		"a partida carregada termina com o mesmo motivo")
	_ok(int(estado_da_carga.get("vencedor", -1)) == int(estado_do_vivo.get("vencedor", -1)),
		"a partida carregada termina com o mesmo vencedor (dono %d)" % int(estado_da_carga.get("vencedor", -1)))
	# A contagem de eventos ainda pode diferir no fim, porque carregar em silencio deixa de repetir
	# alguns avisos que a partida sem parar ja tinha dado; a nota 98 registra o achado. Os avisos
	# de teto e de missao de recurso agora viajam no save, com prova propria em
	# tools/teste_avisos_salvos.gd; o resto do estado, tirado o contador de eventos, sai identico.
	var re := RegEx.new()
	re.compile("eventos=\\d+")
	var sem_eventos_do_vivo: String = String(re.sub(String(vivo.assinatura()), "eventos=N", true))
	var sem_eventos_da_carga: String = String(re.sub(String(carga.assinatura()), "eventos=N", true))
	_ok(sem_eventos_da_carga == sem_eventos_do_vivo,
		"tirada a contagem de eventos, a partida carregada termina com o mesmo estado da que nunca parou")
	var apagado: Dictionary = SALVAR.apagar(caminho)
	_ok(bool(apagado.get("ok", true)) and not FileAccess.file_exists(caminho),
		"o arquivo da prova sai do disco no fim e nao fica no user:// do dono")


# ------------------------------------------------------------------ 6: o painel reabre

func _conferir_reabrir_o_painel() -> void:
	# Voltar para a partida encerrada reabre o painel com o mesmo texto: e o caminho
	# _mostrar_painel_fim do main, que guarda o estado do fim e chama mostrar_fim de novo.
	var texto: String = hud.texto_do_fim()
	var titulo: String = hud.titulo_do_fim()
	hud.esconder_fim()
	_ok(not hud.painel_fim_em_exibicao(), "esconder o painel fecha a sobreposicao")
	hud.mostrar_fim(String(estado_do_fim.get("fase", "")), motivo_do_fim, estado_do_fim)
	_ok(hud.painel_fim_em_exibicao() and hud.texto_do_fim() == texto and hud.titulo_do_fim() == titulo,
		"o painel reabre com o mesmo titulo e o mesmo texto")


# ------------------------------------------------------------------ motor da partida

# Joga a partida ate a fase sair de "jogando", com a IA comandando todos os donos. Devolve a fase
# que o ultimo turno fechou, o estado da partida no fim, quantos turnos rodaram e em quantos deles
# o dono do jogador teve ordem aplicada.
func _jogar_ate_o_fim(jogo) -> Dictionary:
	var turnos := 0
	var fase := "jogando"
	var ordens_do_jogador := 0
	while turnos < JOGO.TURNO_LIMITE + 5:
		# A ordem do jogador vem antes de virar o turno, como no jogo: o dono 0 decide o que fazer
		# no turno aberto e so entao aperta N. Depois o turno roda inteiro pelo avancar_turno, que
		# e a mesma chamada por tras do `{"tipo": "turno"}` da cena. A primeira versao desta suite
		# dava a ordem do jogador depois dos rivais, dentro do mesmo turno; nao e a ordem do jogo,
		# e a semente 7 fechava por cultura no turno 105 em vez de fechar por ciencia no 131.
		var antes: int = _ordem_do_jogador(jogo)
		jogo.jogar_rival_de(0)
		if _ordem_do_jogador(jogo) > antes:
			ordens_do_jogador += 1
		var fechado: Dictionary = jogo.avancar_turno()
		turnos += 1
		fase = String(fechado.get("fase", "jogando"))
		if fase != "jogando":
			break
	return {
		"turnos": turnos,
		"fase": fase,
		"estado": jogo.estado_partida(),
		"ordens_do_jogador": ordens_do_jogador,
	}


# Donos na ordem dos passos que sobraram em passos_do_turno, que depois do avancar_turno e a lista
# do turno recem fechado: um passo por dono, os rivais primeiro e o jogador por ultimo.
func _donos_do_ultimo_turno(jogo) -> Array:
	var donos: Array = []
	for passo in jogo.passos_do_turno:
		if typeof(passo) == TYPE_DICTIONARY:
			donos.append(int(passo.get("dono", -1)))
	return donos


# Quantos comandos o dono do jogador teve aplicados neste turno, lidos do passo que o proprio
# _jogar_ia registrou em passos_do_turno.
func _ordem_do_jogador(jogo) -> int:
	var total := 0
	for passo in jogo.passos_do_turno:
		if typeof(passo) != TYPE_DICTIONARY:
			continue
		if int(passo.get("dono", -1)) != 0:
			continue
		var acoes: Dictionary = passo.get("acoes", {})
		for chave in acoes.keys():
			total += int(acoes[chave])
	return total


func _ok(condicao: bool, texto: String) -> void:
	provas += 1
	if not condicao:
		falhas += 1
		print("FALHA: " + texto)
