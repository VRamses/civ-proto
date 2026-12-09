extends SceneTree
# Prova das Configurações: a tabela de ajustes, os padrões, a persistência em
# user://config.cfg e a tela que desenha tudo isso.
#
# O que se prova aqui mora em scripts/ui/config.gd (o estado) e em
# scripts/ui/configuracoes.gd (a tela). Nada em scripts/ é alterado pela suíte.
#
# A suíte mexe no arquivo de verdade: guarda o user://config.cfg que existia
# antes de rodar (ou a ausência dele) e o reescreve no fim, para não deixar
# sujeira em quem roda depois. O backup e a restauração são conferidos pela
# própria suíte, no último bloco.
#
# Dois ruídos do motor são esperados e não são falha: quando um campo falta no
# arquivo, o carregar() lê com get_value sem padrão e o motor registra um ERROR
# por chave ausente; quando o arquivo está corrompido, o ConfigFile registra o
# erro de parse. Nos dois casos o comportamento provado é o mesmo: o campo cai
# no padrão e a carga continua.
#
# Roda sem tela: Godot --headless --path . --script tools/teste_config.gd --quit

const CFG := preload("res://scripts/ui/config.gd")
const TELA := preload("res://scripts/ui/configuracoes.gd")

# Total esperado de provas: o N é um contrato, não um acidente da máquina.
# Uma prova que aborta antes de contar (SCRIPT ERROR na avaliação do
# argumento do _ok, por exemplo) não soma em provas nem em falhas, então só
# o total entrega o aborto. Ver _rodar.
const TOTAL_ESPERADO := 112

var provas := 0
var falhas := 0

var _tinha_arquivo := false
var _conteudo_antes := ""


func _initialize() -> void:
	_tinha_arquivo = FileAccess.file_exists(CFG.CAMINHO)
	if _tinha_arquivo:
		_conteudo_antes = FileAccess.get_file_as_string(CFG.CAMINHO)
	_rodar.call_deferred()


func _rodar() -> void:
	await process_frame
	_conferir_tabela()
	_conferir_padroes_sem_arquivo()
	_conferir_salvar_e_carregar()
	_conferir_invalido_recusado()
	_conferir_arquivo_editado()
	_conferir_campo_ausente_e_corrompido()
	_conferir_dois_salvar_seguidos()
	_conferir_passo_e_texto()
	_conferir_restaurar()
	_restaurar_arquivo()
	await _conferir_tela()
	_conferir_restauracao()
	# A diferença do total entra como falha, não como quit(1) avulso:
	# quit() não aborta a função e o último quit vence, então o quit(1)
	# da guarda era engolido pelo quit(0) do OK abaixo. Com falhas += 1
	# antes do print, a linha sai "provas: 112 | falhas: 1", o findstr do
	# rodar_testes.cmd pega, e o OK não sai.
	if provas != TOTAL_ESPERADO:
		print("TESTE DE CONFIG FALHOU: contou %d provas, esperava %d"
			% [provas, TOTAL_ESPERADO])
		falhas += 1
	print("")
	print("provas: %d | falhas: %d" % [provas, falhas])
	if falhas > 0:
		print("TESTE DE CONFIG FALHOU")
		quit(1)
	else:
		print("TESTE DE CONFIG OK")
		quit(0)


func _ok(condicao: bool, frase: String, motivo := "") -> void:
	provas += 1
	if condicao:
		return
	falhas += 1
	var texto: String = String(motivo)
	if texto.is_empty():
		texto = "condicao falsa"
	print("FALHOU: %s: %s" % [frase, texto])


func _mesmo(obtido: Variant, esperado: Variant, frase: String) -> void:
	_ok(str(obtido) == str(esperado), frase,
		"obtido %s, esperado %s" % [str(obtido), str(esperado)])


func _apagar_arquivo() -> void:
	if FileAccess.file_exists(CFG.CAMINHO):
		DirAccess.remove_absolute(CFG.CAMINHO)


func _restaurar_arquivo() -> void:
	if _tinha_arquivo:
		var f := FileAccess.open(CFG.CAMINHO, FileAccess.WRITE)
		f.store_string(_conteudo_antes)
		f.close()
	else:
		_apagar_arquivo()


# ------------------------------------------------------------------ tabela

func _conferir_tabela() -> void:
	_mesmo(CFG.CAMINHO, "user://config.cfg",
		"o caminho salvo é user://config.cfg")
	var chaves: Array[String] = CFG.chaves()
	_ok(chaves.size() == 10, "a tabela tem 10 ajustes", "tem %d" % chaves.size())
	_mesmo(str(chaves), str(["som_volume", "som_mudo", "som_interface", "som_jogo",
		"tela_modo", "tela_resolucao", "tela_vsync", "graficos_sombras",
		"graficos_msaa", "graficos_escala"]),
		"as chaves saem na ordem da tabela")
	_mesmo(str(CFG.GRUPOS), str(["Som", "Tela", "Gráficos"]),
		"os grupos saem na ordem da tela")
	_ok(CFG.chaves_do_grupo("Som").size() == 4, "o grupo Som tem 4 ajustes",
		"tem %d" % CFG.chaves_do_grupo("Som").size())
	_ok(CFG.chaves_do_grupo("Tela").size() == 3, "o grupo Tela tem 3 ajustes",
		"tem %d" % CFG.chaves_do_grupo("Tela").size())
	_ok(CFG.chaves_do_grupo("Gráficos").size() == 3,
		"o grupo Gráficos tem 3 ajustes",
		"tem %d" % CFG.chaves_do_grupo("Gráficos").size())
	var volume: Dictionary = CFG.ajuste("som_volume")
	_ok(int(volume.get("padrao", -1)) == 80
		and int(volume.get("minimo", -1)) == 0
		and int(volume.get("maximo", -1)) == 100
		and int(volume.get("passo", -1)) == 10,
		"o volume tem padrão 80 entre 0 e 100 de 10 em 10",
		str(volume))
	_ok(CFG.ajuste("nao_existe").is_empty(),
		"ajuste desconhecido devolve dicionário vazio")
	_ok(CFG.ajustes().size() == 10, "ajustes() devolve a tabela inteira",
		"devolveu %d" % CFG.ajustes().size())


# ------------------------------------------------------------------ padrões

func _conferir_padroes_sem_arquivo() -> void:
	_apagar_arquivo()
	var c = CFG.new()
	_ok(not c.arquivo_existe(), "sem arquivo, arquivo_existe() é falso")
	_ok(not c.carregar(), "sem arquivo, carregar() devolve falso")
	_ok(not c.foi_lido(), "sem arquivo, foi_lido() é falso")
	_mesmo(c.obter("som_volume"), 80, "o volume nasce em 80")
	_mesmo(c.obter("som_mudo"), "desligado", "o silêncio nasce desligado")
	_mesmo(c.obter("som_interface"), "ligado", "o som da interface nasce ligado")
	_mesmo(c.obter("som_jogo"), "ligado", "o som do jogo nasce ligado")
	_mesmo(c.obter("tela_modo"), "janela", "o modo da janela nasce em janela")
	_mesmo(c.obter("tela_resolucao"), "1600x900", "a resolução nasce em 1600x900")
	_mesmo(c.obter("tela_vsync"), "ligado", "a sincronia vertical nasce ligada")
	_mesmo(c.obter("graficos_sombras"), "ligado", "as sombras nascem ligadas")
	_mesmo(c.obter("graficos_msaa"), "2x", "o antisserrilhado nasce em 2x")
	_mesmo(c.obter("graficos_escala"), "100", "a escala nasce em 100")
	_ok(c.obter("chave_que_nao_existe") == null,
		"obter() de chave desconhecida devolve nulo")
	_ok(c.quantos_fora_do_padrao() == 0,
		"sem mexer em nada, zero ajustes fora do padrão")
	_ok(c.obter_tamanho() == Vector2i(1600, 900),
		"o tamanho da resolução padrão é 1600x900",
		str(c.obter_tamanho()))
	_ok(c.obter_booleano("som_jogo") and not c.obter_booleano("som_mudo"),
		"obter_booleano() lê ligado como verdadeiro e desligado como falso")
	_mesmo(c.obter_texto("som_volume"), "80%",
		"o texto do volume padrão é 80%")


# ------------------------------------------------------------------ disco

func _conferir_salvar_e_carregar() -> void:
	_apagar_arquivo()
	var c = CFG.new()
	_ok(c.definir("som_volume", 30), "definir volume 30 aceita")
	_ok(c.definir("som_mudo", "ligado"), "definir silêncio ligado aceita")
	_ok(c.definir("tela_modo", "cheia"), "definir tela cheia aceita")
	_ok(c.definir("tela_resolucao", "1920x1080"),
		"definir resolução 1920x1080 aceita")
	_ok(c.definir("graficos_msaa", "4x"), "definir antisserrilhado 4x aceita")
	_ok(c.definir("graficos_escala", "150"), "definir escala 150 aceita")
	_ok(c.salvar(), "salvar() devolve verdadeiro")
	_ok(c.arquivo_existe(), "depois de salvar, o arquivo existe")
	var d = CFG.new()
	_ok(d.carregar(), "carregar() devolve verdadeiro com arquivo salvo")
	_ok(d.foi_lido(), "depois de carregar, foi_lido() é verdadeiro")
	_mesmo(d.obter("som_volume"), 30, "o volume salvo volta como 30")
	_mesmo(d.obter("som_mudo"), "ligado", "o silêncio salvo volta ligado")
	_mesmo(d.obter("tela_modo"), "cheia", "o modo salvo volta como cheia")
	_mesmo(d.obter("tela_resolucao"), "1920x1080",
		"a resolução salva volta como 1920x1080")
	_mesmo(d.obter("graficos_msaa"), "4x", "o antisserrilhado salvo volta como 4x")
	_mesmo(d.obter("graficos_escala"), "150", "a escala salva volta como 150")
	_mesmo(d.obter("som_interface"), "ligado",
		"o campo que não foi mexido volta no padrão")
	_ok(d.quantos_fora_do_padrao() == 6,
		"seis ajustes fora do padrão depois de mexer em seis",
		"contou %d" % d.quantos_fora_do_padrao())


func _conferir_invalido_recusado() -> void:
	var c = CFG.new()
	_ok(not c.definir("som_volume", 101)
		and int(c.obter("som_volume")) == 80,
		"volume 101 é recusado e o valor continua 80")
	_ok(not c.definir("som_volume", -1)
		and int(c.obter("som_volume")) == 80,
		"volume -1 é recusado e o valor continua 80")
	_ok(not c.definir("som_volume", "alto")
		and int(c.obter("som_volume")) == 80,
		"volume com texto é recusado e o valor continua 80")
	_ok(not c.definir("tela_modo", "janela_grande")
		and String(c.obter("tela_modo")) == "janela",
		"modo fora da lista é recusado e o valor continua janela")
	_ok(not c.definir("tela_resolucao", "800x600")
		and String(c.obter("tela_resolucao")) == "1600x900",
		"resolução fora da lista é recusada e o valor continua 1600x900")
	_ok(not c.definir("graficos_msaa", "9x")
		and String(c.obter("graficos_msaa")) == "2x",
		"antisserrilhado fora da lista é recusado e o valor continua 2x")
	_ok(not c.definir("graficos_escala", "200")
		and String(c.obter("graficos_escala")) == "100",
		"escala fora da lista é recusada e o valor continua 100")
	_ok(not c.definir("chave_que_nao_existe", 1),
		"definir() em chave desconhecida é recusado")
	# Contraprova: o booleano é aceito nas linhas de liga e desliga, porque a
	# validação converte antes de conferir a lista.
	_ok(c.definir("som_jogo", false)
		and String(c.obter("som_jogo")) == "desligado",
		"definir som_jogo com falso aceita e guarda desligado")
	_ok(c.definir("som_jogo", true)
		and String(c.obter("som_jogo")) == "ligado",
		"definir som_jogo com verdadeiro aceita e guarda ligado")
	# Contraprova nas pontas do passo: 0 e 100 são válidos.
	_ok(c.definir("som_volume", 0) and int(c.obter("som_volume")) == 0,
		"volume 0 é aceito, é o mínimo")
	_ok(c.definir("som_volume", 100) and int(c.obter("som_volume")) == 100,
		"volume 100 é aceito, é o máximo")
	# Repetir o mesmo valor não é mudança: definir() devolve falso e nada muda.
	_ok(not c.definir("som_volume", 100),
		"definir o mesmo valor devolve falso, porque nada mudou")


func _conferir_arquivo_editado() -> void:
	# Arquivo escrito à mão, com sintaxe válida: o válido passa, o inválido cai
	# no padrão, e a carga não quebra por causa da linha ruim.
	var arq := ConfigFile.new()
	arq.set_value("som", "som_volume", 30)
	arq.set_value("som", "som_mudo", "banana")
	arq.set_value("tela", "tela_modo", "cheia")
	# A seção é o grupo em minúsculas, com acento: "Gráficos" vira "gráficos".
	arq.set_value("gráficos", "graficos_msaa", "9x")
	_ok(arq.save(CFG.CAMINHO) == OK, "o arquivo editado é gravado")
	var c = CFG.new()
	_ok(c.carregar(), "carregar() do arquivo editado devolve verdadeiro")
	_mesmo(c.obter("som_volume"), 30, "o volume 30 do arquivo passa")
	_mesmo(c.obter("som_mudo"), "desligado",
		"o silêncio banana é recusado e cai no padrão desligado")
	_mesmo(c.obter("tela_modo"), "cheia", "o modo cheia do arquivo passa")
	_mesmo(c.obter("graficos_msaa"), "2x",
		"o antisserrilhado 9x é recusado e cai no padrão 2x")
	# O passo aceita número escrito como texto no arquivo.
	arq = ConfigFile.new()
	arq.set_value("som", "som_volume", "50")
	arq.save(CFG.CAMINHO)
	var d = CFG.new()
	_ok(d.carregar() and int(d.obter("som_volume")) == 50,
		"o volume escrito como texto 50 no arquivo vira 50")
	# Fora da faixa, mesmo com sintaxe válida, cai no padrão.
	arq = ConfigFile.new()
	arq.set_value("som", "som_volume", 999)
	arq.set_value("som", "som_mudo", "ligado")
	arq.save(CFG.CAMINHO)
	var e = CFG.new()
	_ok(e.carregar() and int(e.obter("som_volume")) == 80
		and String(e.obter("som_mudo")) == "ligado",
		"o volume 999 cai no padrão 80 e o silêncio ligado passa")
	# Chave desconhecida no arquivo não quebra a carga.
	arq = ConfigFile.new()
	arq.set_value("som", "som_volume", 40)
	arq.set_value("som", "coisa_que_nao_existe", 7)
	arq.save(CFG.CAMINHO)
	var f = CFG.new()
	_ok(f.carregar() and int(f.obter("som_volume")) == 40,
		"a chave desconhecida no arquivo não quebra a carga")


func _conferir_campo_ausente_e_corrompido() -> void:
	# Campo ausente: salva tudo, apaga uma chave do arquivo e recarrega. Só
	# ela cai no padrão; o resto volta como estava.
	var c = CFG.new()
	c.definir("som_volume", 30)
	c.definir("tela_modo", "cheia")
	c.salvar()
	var arq := ConfigFile.new()
	arq.load(CFG.CAMINHO)
	arq.erase_section_key("som", "som_volume")
	arq.save(CFG.CAMINHO)
	var d = CFG.new()
	_ok(d.carregar(), "carregar() com campo ausente devolve verdadeiro")
	_mesmo(d.obter("som_volume"), 80,
		"o campo ausente cai no padrão 80")
	_mesmo(d.obter("tela_modo"), "cheia",
		"o campo presente continua como foi salvo")
	# Arquivo corrompido: a carga falha e tudo cai no padrão, sem travar.
	var f := FileAccess.open(CFG.CAMINHO, FileAccess.WRITE)
	f.store_string("isto não é um arquivo de configuração\n[som\nsom_volume=")
	f.close()
	var e = CFG.new()
	_ok(not e.carregar(), "carregar() do arquivo corrompido devolve falso")
	_ok(not e.foi_lido(), "carregar() do arquivo corrompido não marca lido")
	_mesmo(e.obter("som_volume"), 80,
		"com o arquivo corrompido o volume cai no padrão 80")
	_mesmo(e.obter("tela_modo"), "janela",
		"com o arquivo corrompido o modo cai no padrão janela")
	_ok(e.quantos_fora_do_padrao() == 0,
		"com o arquivo corrompido nada fica fora do padrão")


func _conferir_dois_salvar_seguidos() -> void:
	_apagar_arquivo()
	var c = CFG.new()
	c.definir("som_volume", 30)
	c.definir("tela_modo", "cheia")
	_ok(c.salvar(), "o primeiro salvar() devolve verdadeiro")
	_ok(c.salvar(), "o segundo salvar() devolve verdadeiro")
	var arq := ConfigFile.new()
	_ok(arq.load(CFG.CAMINHO) == OK,
		"depois de dois salvar() o arquivo continua legível")
	var d = CFG.new()
	_ok(d.carregar() and int(d.obter("som_volume")) == 30
		and String(d.obter("tela_modo")) == "cheia",
		"depois de dois salvar() os valores voltam intactos")


func _conferir_passo_e_texto() -> void:
	var c = CFG.new()
	_ok(c.passo("som_volume", 1) and int(c.obter("som_volume")) == 90,
		"um passo para a direita leva o volume de 80 para 90")
	_ok(c.passo("som_volume", 1) and int(c.obter("som_volume")) == 100,
		"o passo seguinte leva o volume para 100")
	_ok(c.passo("som_volume", 1) and int(c.obter("som_volume")) == 0,
		"no máximo o passo dá a volta para 0")
	_ok(c.passo("som_volume", -1) and int(c.obter("som_volume")) == 100,
		"no mínimo o passo para a esquerda dá a volta para 100")
	_ok(c.passo("tela_modo", 1) and String(c.obter("tela_modo")) == "cheia",
		"o passo anda o modo de janela para cheia")
	_ok(c.passo("tela_modo", 1) and String(c.obter("tela_modo")) == "sem_borda",
		"o passo seguinte anda o modo para sem borda")
	_ok(c.passo("tela_modo", 1) and String(c.obter("tela_modo")) == "janela",
		"no fim da lista o passo dá a volta para janela")
	_ok(not c.passo("chave_que_nao_existe", 1),
		"passo em chave desconhecida é recusado")
	_ok(not c.passo("som_volume", 0),
		"passo com direção zero é recusado")
	_mesmo(c.texto_do_valor("som_volume", 50), "50%",
		"o texto do volume 50 é 50%")
	_mesmo(c.texto_do_valor("tela_modo", "cheia"), "Tela cheia",
		"o texto do modo cheia é Tela cheia")
	_mesmo(c.texto_do_valor("graficos_msaa", "4x"), "4×",
		"o texto do antisserrilhado 4x é 4×")
	var d = CFG.new()
	d.definir("graficos_escala", "150")
	_ok(d.obter_numero("graficos_escala") == 150,
		"obter_numero() lê a escala 150 como número")
	d.definir("tela_resolucao", "2560x1440")
	_ok(d.obter_tamanho() == Vector2i(2560, 1440),
		"o tamanho da resolução 2560x1440 é 2560 por 1440",
		str(d.obter_tamanho()))


func _conferir_restaurar() -> void:
	var c = CFG.new()
	c.definir("som_volume", 30)
	c.definir("tela_modo", "cheia")
	c.definir("graficos_msaa", "4x")
	_ok(c.quantos_fora_do_padrao() == 3,
		"três mudanças deixam três ajustes fora do padrão",
		"contou %d" % c.quantos_fora_do_padrao())
	c.restaurar()
	_ok(c.quantos_fora_do_padrao() == 0,
		"restaurar() zera os ajustes fora do padrão")
	_mesmo(c.obter("som_volume"), 80, "restaurar() devolve o volume 80")
	_mesmo(c.obter("tela_modo"), "janela", "restaurar() devolve o modo janela")
	_mesmo(c.obter("graficos_msaa"), "2x",
		"restaurar() devolve o antisserrilhado 2x")


# ------------------------------------------------------------------ tela

func _conferir_tela() -> void:
	await process_frame
	var c = CFG.new()
	var tela = TELA.new()
	tela.config = c
	get_root().add_child(tela)
	tela.montar()
	await process_frame
	await process_frame
	_ok(tela.linhas_construidas() == 10,
		"a tela constrói uma linha por ajuste, dez linhas",
		"construiu %d" % tela.linhas_construidas())
	_mesmo(tela.chaves_da_tela(), CFG.chaves(),
		"a tela lista as mesmas chaves da tabela")
	_mesmo(tela.texto_de("som_volume"), "80%",
		"a tela escreve 80% no volume padrão")
	_ok(tela.passo("som_volume", 1)
		and str(c.obter("som_volume")) == "90"
		and tela.texto_de("som_volume") == "90%",
		"o passo pela tela muda o estado e o texto juntos")
	_ok(tela.botao_do_valor("som_volume") != null,
		"a tela tem botão de valor para o volume")
	var todos_com_botao := true
	for chave in CFG.chaves():
		if tela.botao_do_valor(String(chave)) == null:
			todos_com_botao = false
	_ok(todos_com_botao, "a tela tem botão de valor para os dez ajustes")
	var botao_passo = tela.botao_de("som_volume", -1)
	_ok(botao_passo != null and botao_passo.size == Vector2(28.0, 32.0),
		"o botão de passo mede 28 por 32, o alvo de clique prometido",
		"mediu %s" % (str(botao_passo.size) if botao_passo != null else "nulo"))
	tela.restaurar_padroes()
	_ok(int(c.obter("som_volume")) == 80
		and c.quantos_fora_do_padrao() == 0,
		"restaurar padrões pela tela devolve o volume 80 e zera fora do padrão")
	_ok(tela.texto_de("chave_que_nao_existe") == "",
		"texto_de() de chave desconhecida é vazio")
	tela.abrir()
	_ok(tela.em_exibicao(), "abrir() põe a tela em exibição")
	tela.fechar()
	_ok(not tela.em_exibicao(), "fechar() tira a tela de exibição")
	tela.queue_free()


func _conferir_restauracao() -> void:
	# O N não pode depender de a máquina ter um user://config.cfg antes da
	# suíte: antes, este bloco contava 1 prova sem arquivo e 2 com arquivo.
	# Agora são sempre 2 provas: a existência tem de bater com o antes, e o
	# conteúdo só é conferido quando havia arquivo, e a segunda prova passa
	# por vacuidade quando não havia.
	_ok(FileAccess.file_exists(CFG.CAMINHO) == _tinha_arquivo,
		"o arquivo depois existe só se existia antes",
		"tinha arquivo antes: %s, existe depois: %s" % [
			str(_tinha_arquivo), str(FileAccess.file_exists(CFG.CAMINHO))])
	_ok(not _tinha_arquivo
			or FileAccess.get_file_as_string(CFG.CAMINHO) == _conteudo_antes,
		"o arquivo de antes volta com o mesmo conteúdo, quando havia arquivo")
