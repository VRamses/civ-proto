extends SceneTree

# Suíte headless do minimapa: a tinta do custo de movimento, a casa intransponível, a cidade
# ociosa e o estado do interruptor de névoa, tudo sem abrir janela e sem depender de desenho.
#
# O minimapa monta a imagem da caixa só quando a assinatura muda, e essa imagem é assunto da
# prova de retrato. Aqui o alvo é o contrato que a imagem consome:
#   1. a tinta de cada degrau de custo, e a ordem de escurecimento entre os degraus;
#   2. a casa que o exército não atravessa, que é a marca da diagonal;
#   3. a cidade sem fila, que o desenho pinta de âmbar;
#   4. o interruptor de névoa e a contagem de imagens, lidos na instância fora da árvore;
#   5. a caixa fixa de 280 por 190, que não pode encolher sem o canto da tela quebrar.
#
# A instância nasce com load do caminho res:// e não entra na árvore de cena: nenhuma prova daqui
# depende de tema, de viewport ou de pixel desenhado.
#
# Roda sem tela: Godot --headless --path . --script tools/teste_minimapa.gd --quit

const MINIMAPA := preload("res://scripts/ui/minimapa.gd")
const CAMINHO := "res://scripts/ui/minimapa.gd"
# Tom de campo aberto, recebido do mesmo jeito que o minimapa o recebe: um Color qualquer, sem
# partida montada, porque a tinta não pergunta nada ao jogo.
const TOM := Color(0.42, 0.55, 0.34)
const CUSTO_LEVE_DOCUMENTADO := 1

# Total esperado de provas: o N é um contrato, não um acidente da máquina.
# Uma prova que aborta antes de contar (SCRIPT ERROR na avaliação do argumento
# do _ok, por exemplo) não soma em provas nem em falhas, então só o total
# entrega o aborto.
const TOTAL_ESPERADO := 35

var provas := 0
var falhas := 0


func _initialize() -> void:
	print("== teste do minimapa ==")
	_conferir_tinta_do_custo()
	_conferir_monotonia()
	_conferir_casa_intransponivel()
	_conferir_cidade_ociosa()
	# A instância fica fora da árvore: a suíte não abre janela, não monta tema e não desenha.
	var carregado = load(CAMINHO)
	var minimapa = carregado.new() if carregado != null else null
	_conferir_instancia(carregado, minimapa)
	_conferir_nevoa(minimapa)
	_conferir_caixa()
	_conferir_versao_da_imagem(minimapa)
	if minimapa != null:
		minimapa.free()
	print("")
	if provas != TOTAL_ESPERADO:
		print("FALHOU: TESTE DO MINIMAPA: contou %d provas, esperava %d" % [provas, TOTAL_ESPERADO])
		falhas += 1
	print("provas: %d | falhas: %d" % [provas, falhas])
	if falhas > 0:
		print("RESULTADO: TESTE DO MINIMAPA FALHOU")
		quit(1)
	else:
		print("RESULTADO: TESTE DO MINIMAPA OK")
		quit(0)


func _ok(condicao: bool, texto: String) -> bool:
	provas += 1
	if condicao:
		return true
	falhas += 1
	print("FALHOU: " + texto)
	return false


# ------------------------------------------------------------------ medida de luminância

# A média dos três canais é a luminância que a prova de ordem usa: escurecer multiplica os três
# pelo mesmo fator, então a média cai junto com o tom. O canal mais claro é a segunda régua,
# porque é ele que o olho compara no minimapa, onde a casa tem poucos pixels.
func _media_dos_canais(c: Color) -> float:
	return (c.r + c.g + c.b) / 3.0


func _canal_mais_claro(c: Color) -> float:
	return maxf(c.r, maxf(c.g, c.b))


# ------------------------------------------------------------------ 1: tinta do custo

func _conferir_tinta_do_custo() -> void:
	# O contrato tem quatro degraus: custo leve devolve o mesmo tom, custo 2 escurece um pouco,
	# custo 3 ou mais escurece mais, e custo 0 ou negativo é a casa que ninguém atravessa.
	_ok(int(MINIMAPA.CUSTO_LEVE) == CUSTO_LEVE_DOCUMENTADO,
		"o degrau leve continua em %d, veio %d" % [CUSTO_LEVE_DOCUMENTADO, int(MINIMAPA.CUSTO_LEVE)])
	var leve: Color = MINIMAPA.tinta_do_custo(TOM, CUSTO_LEVE_DOCUMENTADO)
	_ok(leve.is_equal_approx(TOM),
		"custo %d devolve o mesmo tom, veio %s" % [CUSTO_LEVE_DOCUMENTADO, leve.to_html(false)])
	# O parâmetro é int, então "abaixo de 1 e positivo" não existe no tipo: o degrau leve é
	# provado no limite 1, e o primeiro custo que não é leve é o 0, provado logo abaixo.
	var pesado: Color = MINIMAPA.tinta_do_custo(TOM, 2)
	_ok(pesado.is_equal_approx(TOM.darkened(0.18)),
		"custo 2 escurece o tom em 18 por cento, veio %s" % pesado.to_html(false))
	var muito: Color = MINIMAPA.tinta_do_custo(TOM, 3)
	_ok(muito.is_equal_approx(TOM.darkened(0.34)),
		"custo 3 escurece o tom em 34 por cento, veio %s" % muito.to_html(false))
	var quatro: Color = MINIMAPA.tinta_do_custo(TOM, 4)
	_ok(quatro.is_equal_approx(muito),
		"custo 4 repete a tinta do custo 3, veio %s" % quatro.to_html(false))
	var bloqueado: Color = MINIMAPA.tinta_do_custo(TOM, 0)
	_ok(bloqueado.is_equal_approx(TOM.darkened(0.55)),
		"custo 0 cai no tom mais escuro de todos, veio %s" % bloqueado.to_html(false))
	var negativo: Color = MINIMAPA.tinta_do_custo(TOM, -7)
	_ok(negativo.is_equal_approx(bloqueado),
		"custo negativo usa a mesma tinta do custo 0, veio %s" % negativo.to_html(false))


# ------------------------------------------------------------------ 2: ordem de escurecimento

func _conferir_monotonia() -> void:
	# Ordem escrita como comparação estrita e igualdade como is_equal_approx: a prova não aceita
	# degrau empatado nem ordem frouxa.
	var leve: Color = MINIMAPA.tinta_do_custo(TOM, 1)
	var pesado: Color = MINIMAPA.tinta_do_custo(TOM, 2)
	var muito: Color = MINIMAPA.tinta_do_custo(TOM, 3)
	var bloqueado: Color = MINIMAPA.tinta_do_custo(TOM, 0)
	var media_leve := _media_dos_canais(leve)
	var media_pesado := _media_dos_canais(pesado)
	var media_muito := _media_dos_canais(muito)
	_ok(media_leve > media_pesado,
		"a media dos canais do custo 1 e maior que a do custo 2: %.4f contra %.4f" % [media_leve, media_pesado])
	_ok(media_pesado > media_muito,
		"a media dos canais do custo 2 e maior que a do custo 3: %.4f contra %.4f" % [media_pesado, media_muito])
	_ok(media_muito > _media_dos_canais(bloqueado),
		"a media dos canais do custo 3 ainda e maior que a do custo 0: %.4f contra %.4f" % [
			media_muito, _media_dos_canais(bloqueado)])
	var claro_leve := _canal_mais_claro(leve)
	var claro_pesado := _canal_mais_claro(pesado)
	var claro_muito := _canal_mais_claro(muito)
	_ok(claro_leve > claro_pesado,
		"o canal mais claro do custo 1 e maior que o do custo 2: %.4f contra %.4f" % [claro_leve, claro_pesado])
	_ok(claro_pesado > claro_muito,
		"o canal mais claro do custo 2 e maior que o do custo 3: %.4f contra %.4f" % [claro_pesado, claro_muito])


# ------------------------------------------------------------------ 3: casa intransponível

func _conferir_casa_intransponivel() -> void:
	# A casa intransponível é a marca da diagonal: só a de custo 0, que é água, montanha e casa
	# fora do mapa, é barreira. Um degrau a mais já é atravessável.
	_ok(MINIMAPA.casa_intransponivel(0), "custo 0 e casa intransponivel")
	_ok(MINIMAPA.casa_intransponivel(-1), "custo negativo e casa intransponivel")
	_ok(MINIMAPA.casa_intransponivel(-9), "custo bem negativo tambem e casa intransponivel")
	for custo: int in [1, 2, 3, 4, 5]:
		_ok(not MINIMAPA.casa_intransponivel(custo),
			"custo %d e casa atravessavel, a barreira e so do custo 0" % custo)


# ------------------------------------------------------------------ 4: cidade ociosa

func _conferir_cidade_ociosa() -> void:
	# A fila vazia é o que o desenho pinta de âmbar: a cidade não tem produção escolhida. Campo
	# ausente conta como vazio, que é o estado da cidade recém-fundada.
	_ok(MINIMAPA.cidade_ociosa({"fila": ""}), "cidade com fila vazia e ociosa")
	_ok(not MINIMAPA.cidade_ociosa({"fila": "guerreiro"}),
		"cidade com guerreiro na fila nao e ociosa")
	_ok(MINIMAPA.cidade_ociosa({}), "cidade sem a chave fila e ociosa")


# ------------------------------------------------------------------ 5: instância fora da árvore

func _conferir_instancia(carregado, minimapa) -> void:
	# O script vem pelo caminho res://, do mesmo jeito que a cena o carrega, e a instância não
	# entra na árvore: nenhuma prova daqui abre janela nem depende de desenho.
	_ok(carregado != null, "o caminho " + CAMINHO + " carrega o script do minimapa")
	_ok(minimapa is Control, "a instancia do minimapa e um Control")
	_ok(minimapa != null and not minimapa.is_inside_tree(),
		"a instancia do minimapa ficou fora da arvore de cena")


# ------------------------------------------------------------------ 6: interruptor de névoa

func _conferir_nevoa(minimapa) -> void:
	# Instância nula significa que o script do minimapa não carregou, e aí o total esperado é
	# quem entrega o aborto: as provas desta seção não somam e a contagem fecha diferente.
	if minimapa == null:
		return
	# O interruptor começa desligado, e definir duas vezes o mesmo valor não derruba nada: a
	# segunda chamada é a que o jogador produz ao insistir na mesma opção.
	_ok(not minimapa.sem_nevoa_ligado(), "a nevoa comeca ligada, ou seja, o interruptor comeca falso")
	minimapa.definir_sem_nevoa(true)
	_ok(minimapa.sem_nevoa_ligado(), "depois de definir_sem_nevoa(true) o interruptor fica verdadeiro")
	minimapa.definir_sem_nevoa(true)
	_ok(minimapa.sem_nevoa_ligado(), "definir duas vezes o mesmo valor nao derruba: continua verdadeiro")
	minimapa.definir_sem_nevoa(false)
	_ok(not minimapa.sem_nevoa_ligado(), "depois de definir_sem_nevoa(false) o interruptor volta a falso")
	minimapa.definir_sem_nevoa(false)
	_ok(not minimapa.sem_nevoa_ligado(), "definir duas vezes o mesmo valor nao derruba: continua falso")


# ------------------------------------------------------------------ 7: caixa fixa

func _conferir_caixa() -> void:
	# A caixa é fixa em 280 por 190 e é a mesma largura do botão de turno acima dela: se ela
	# encolher, o canto inferior direito da tela perde o desenho.
	_ok(is_equal_approx(float(MINIMAPA.LARGURA), 280.0),
		"a largura da caixa continua 280, veio %.1f" % float(MINIMAPA.LARGURA))
	_ok(is_equal_approx(float(MINIMAPA.ALTURA), 190.0),
		"a altura da caixa continua 190, veio %.1f" % float(MINIMAPA.ALTURA))


# ------------------------------------------------------------------ 8: contagem de imagens

func _conferir_versao_da_imagem(minimapa) -> void:
	# Sem partida configurada a imagem pode nunca ser montada, então aqui não se prova desenho
	# nenhum: só que o método existe e devolve inteiro, que é o que a prova de retrato usa para
	# contar quantas imagens nasceram. Nada nesta função chama desenho.
	if minimapa == null:
		return
	_ok(minimapa.has_method("versao_da_imagem"), "o minimapa expoe versao_da_imagem")
	var versao = minimapa.versao_da_imagem()
	_ok(typeof(versao) == TYPE_INT,
		"versao_da_imagem devolve inteiro sem imagem montada, veio %s" % str(versao))
