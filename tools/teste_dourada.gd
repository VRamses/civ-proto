extends SceneTree

# Prova do contrato da era dourada: as constantes da nota 84, o gatilho no limite exato, a recarga,
# a escalada do limiar, a duracao e o decremento sem negativo, o bonus de 20 por cento so no ouro e
# na producao com o arredondamento para baixo, o mais 1 de cultura e felicidade por cidade, o aviso
# dos ultimos 3 turnos e o formato do proprio modulo (TAB, UTF-8 sem BOM, LF, sem travessao).
# A prova negativa e de verdade: as mesmas funcoes estaticas que o jogo chama recebem o valor logo
# abaixo do limite e devolvem falso, e nao uma copia da regra escrita aqui dentro.
# Nao abre janela, nao altera arquivo nenhum e imprime so ASCII.
# Rodar: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tools/teste_dourada.gd

const DOURADA := preload("res://scripts/sim/dourada.gd")
const CAMINHO_DO_MODULO := "res://scripts/sim/dourada.gd"
# O travessao entra por codigo para este arquivo nao carregar o caractere proibido.
const TRAVESSAO := "\u2014"
const TOTAL_ESPERADO := 59

var provas := 0
var falhas := 0


func _initialize() -> void:
	print("== teste da era dourada ==")
	_conferir_constantes()
	_conferir_gatilho()
	_conferir_escalada()
	_conferir_duracao()
	_conferir_bonus_de_rendimento()
	_conferir_bonus_plano()
	_conferir_aviso()
	_conferir_formato()
	quit(0 if _relatorio() else 1)


# ------------------------------------------------------------------ saida

func _ok(condicao: bool, frase: String, motivo: String = "") -> void:
	provas += 1
	if condicao:
		print("ok    %s" % frase)
	else:
		falhas += 1
		print("FALHOU %s%s" % [frase, (" (" + motivo + ")") if not motivo.is_empty() else ""])


func _relatorio() -> bool:
	# O rodador de suites procura estas duas linhas: a contagem de provas e a de falhas. Sem elas a
	# suite passa aqui e reprova no rodar_testes.cmd, que e onde o portao 1 olha.
	print("provas: %d | falhas: %d" % [provas, falhas])
	if provas != TOTAL_ESPERADO:
		print("FALHOU: a suite rodou %d provas, esperava %d; alguma prova saiu do fluxo" % [provas, TOTAL_ESPERADO])
		return false
	if falhas == 0:
		print("DOURADA OK: %d provas" % provas)
		return true
	print("FALHOU: %d de %d provas" % [falhas, provas])
	return false


# O console desta suite e ASCII: mensagem de falha com texto do modulo passa por aqui antes de sair.
func _ascii(texto: String) -> String:
	var saida := ""
	for i in texto.length():
		saida += (texto[i] if texto.unicode_at(i) < 128 else "?")
	return saida


# ------------------------------------------------------------------ constantes

func _conferir_constantes() -> void:
	_ok(DOURADA.FELICIDADE_MINIMA == 8, "o gatilho da primeira era dourada e felicidade 8, como a nota", "veio %d" % DOURADA.FELICIDADE_MINIMA)
	_ok(DOURADA.TURNOS == 10, "a era dourada dura 10 turnos fixos", "veio %d" % DOURADA.TURNOS)
	_ok(DOURADA.BONUS_PCT == 20, "o bonus de ouro e producao e de 20 por cento", "veio %d" % DOURADA.BONUS_PCT)
	_ok(DOURADA.INTERVALO_MINIMO == 15, "a recarga entre eras douradas e de 15 turnos", "veio %d" % DOURADA.INTERVALO_MINIMO)
	_ok(DOURADA.TURNOS_DE_AVISO == 3 and DOURADA.BONUS_PLANO == 1, "o aviso de fim e 3 turnos antes e o bonus fixo por cidade e 1", "aviso=%d plano=%d" % [DOURADA.TURNOS_DE_AVISO, DOURADA.BONUS_PLANO])
	var pct_ok: bool = DOURADA.CHAVES_COM_BONUS_PCT.size() == 2 and DOURADA.CHAVES_COM_BONUS_PCT.has("ouro") and DOURADA.CHAVES_COM_BONUS_PCT.has("producao")
	_ok(pct_ok, "so ouro e producao levam o percentual, e nenhuma outra chave", _ascii(str(DOURADA.CHAVES_COM_BONUS_PCT)))
	var plano_ok: bool = DOURADA.CHAVES_COM_BONUS_PLANO.size() == 2 and DOURADA.CHAVES_COM_BONUS_PLANO.has("cultura") and DOURADA.CHAVES_COM_BONUS_PLANO.has("felicidade")
	_ok(plano_ok, "so cultura e felicidade levam o bonus fixo por cidade", _ascii(str(DOURADA.CHAVES_COM_BONUS_PLANO)))


# ------------------------------------------------------------------ gatilho

func _conferir_gatilho() -> void:
	_ok(not DOURADA.deve_comecar(7, false, 0, -1), "com felicidade 7 a era dourada nao comeca: o limite e 8", "")
	_ok(DOURADA.deve_comecar(8, false, 0, -1), "com felicidade exatamente 8 a era dourada comeca", "")
	_ok(DOURADA.deve_comecar(9, false, 0, -1), "com felicidade 9 a era dourada comeca", "")
	_ok(not DOURADA.deve_comecar(8, true, 0, -1), "com era dourada em curso a mesma felicidade 8 nao comeca outra", "")
	_ok(not DOURADA.deve_comecar(9, true, 5, 99), "era dourada em curso com turnos restantes tambem nao comeca outra", "")
	_ok(not DOURADA.deve_comecar(9, false, 3, 99), "turnos restantes maior que zero bloqueiam o gatilho mesmo sem a marca em dourada", "")
	_ok(not DOURADA.deve_comecar(8, false, 0, 14), "com 14 turnos desde a ultima era dourada a recarga ainda nao pagou", "")
	_ok(DOURADA.deve_comecar(8, false, 0, 15), "com 15 turnos desde a ultima era dourada a recarga pagou e o gatilho libera", "")
	_ok(not DOURADA.deve_comecar(8, false, 0, 0), "zero turno desde a ultima era dourada e recarga no primeiro turno e nao comeca", "")
	_ok(not DOURADA.deve_comecar(-3, false, 0, -1), "felicidade negativa na soma nao comeca era dourada", "")
	_ok(not DOURADA.deve_comecar(0, false, 0, -1), "felicidade zero nao comeca era dourada", "")


# ------------------------------------------------------------------ escalada

func _conferir_escalada() -> void:
	_ok(DOURADA.limiar(0) == 8, "o limiar da primeira era dourada e 8", "veio %d" % DOURADA.limiar(0))
	var serie_ok := DOURADA.limiar(1) == 11 and DOURADA.limiar(2) == 14 and DOURADA.limiar(3) == 17 and DOURADA.limiar(4) == 20
	_ok(serie_ok, "o limiar escala de 3 em 3: 8, 11, 14, 17, 20, como a linha da nota", "%d, %d, %d, %d" % [DOURADA.limiar(1), DOURADA.limiar(2), DOURADA.limiar(3), DOURADA.limiar(4)])
	_ok(DOURADA.limiar(-2) == 8, "numero negativo de eras douradas nao abaixa o limiar da primeira", "veio %d" % DOURADA.limiar(-2))
	_ok(not DOURADA.deve_comecar_no_limiar(10, false, 0, 99, 11), "na segunda era dourada, felicidade 10 nao basta para o limiar 11", "")
	_ok(DOURADA.deve_comecar_no_limiar(11, false, 0, 99, 11), "na segunda era dourada, felicidade 11 alcanca o limiar 11", "")
	_ok(not DOURADA.deve_comecar_no_limiar(8, false, 0, 99, 11), "a soma de 8 que servia na primeira era nao comeca a segunda", "")


# ------------------------------------------------------------------ duracao

func _conferir_duracao() -> void:
	_ok(DOURADA.comecar() == 10, "comecar devolve a duracao de 10 turnos", "veio %d" % DOURADA.comecar())
	_ok(DOURADA.avancar(10) == 9, "avancar de 10 desce para 9", "veio %d" % DOURADA.avancar(10))
	_ok(DOURADA.avancar(1) == 0, "avancar de 1 fecha em zero", "veio %d" % DOURADA.avancar(1))
	_ok(DOURADA.avancar(0) == 0, "avancar de zero nao fica negativo", "veio %d" % DOURADA.avancar(0))
	_ok(DOURADA.avancar(-3) == 0, "avancar de contador negativo tambem fecha em zero", "veio %d" % DOURADA.avancar(-3))
	var restantes := DOURADA.comecar()
	var menor := restantes
	for _passo in DOURADA.TURNOS:
		restantes = DOURADA.avancar(restantes)
		menor = mini(menor, restantes)
	_ok(restantes == 0 and menor == 0, "dez passos de avancar levam de 10 a zero sem passar por baixo", "final=%d menor=%d" % [restantes, menor])
	_ok(DOURADA.em_curso(1) and not DOURADA.em_curso(0), "em_curso vale com 1 turno restante e nao vale com zero", "")


# ------------------------------------------------------------------ bonus de rendimento

func _conferir_bonus_de_rendimento() -> void:
	_ok(DOURADA.rendimento_com_dourada(10, "ouro", true) == 12, "ouro 10 vira 12 na era dourada", "veio %d" % DOURADA.rendimento_com_dourada(10, "ouro", true))
	_ok(DOURADA.rendimento_com_dourada(5, "producao", true) == 6, "producao 5 vira 6 na era dourada", "veio %d" % DOURADA.rendimento_com_dourada(5, "producao", true))
	_ok(DOURADA.rendimento_com_dourada(7, "ouro", true) == 8, "ouro 7 vira 8: 1,4 arredonda para baixo, e nao para 2", "veio %d" % DOURADA.rendimento_com_dourada(7, "ouro", true))
	_ok(DOURADA.rendimento_com_dourada(3, "producao", true) == 3, "producao 3 fica em 3: 0,6 arredonda para baixo ate zero", "veio %d" % DOURADA.rendimento_com_dourada(3, "producao", true))
	var fora_ok := DOURADA.rendimento_com_dourada(10, "ouro", false) == 10 and DOURADA.rendimento_com_dourada(5, "producao", false) == 5
	_ok(fora_ok, "sem era dourada o ouro e a producao devolvem o valor base", "")
	_ok(DOURADA.rendimento_com_dourada(4, "ciencia", true) == 4, "ciencia nao leva percentual e devolve o base 4", "veio %d" % DOURADA.rendimento_com_dourada(4, "ciencia", true))
	var plano_ok := DOURADA.rendimento_com_dourada(4, "cultura", true) == 4 and DOURADA.rendimento_com_dourada(4, "felicidade", true) == 4
	_ok(plano_ok, "cultura e felicidade tambem nao levam percentual, e recebem o base", "")
	_ok(DOURADA.rendimento_com_dourada(9, "comida", true) == 9, "chave fora do contrato devolve o base, sem inventar bonus", "veio %d" % DOURADA.rendimento_com_dourada(9, "comida", true))
	_ok(DOURADA.rendimento_com_dourada(0, "ouro", true) == 0, "base zero continua zero na era dourada", "veio %d" % DOURADA.rendimento_com_dourada(0, "ouro", true))
	_ok(DOURADA.rendimento_com_dourada(-4, "ouro", true) == -4, "base negativa devolve a propria base: era dourada nao e penalidade", "veio %d" % DOURADA.rendimento_com_dourada(-4, "ouro", true))


# ------------------------------------------------------------------ bonus fixo

func _conferir_bonus_plano() -> void:
	_ok(DOURADA.bonus_plano("cultura", true) == 1, "a era dourada da 1 de cultura em cada cidade", "veio %d" % DOURADA.bonus_plano("cultura", true))
	_ok(DOURADA.bonus_plano("felicidade", true) == 1, "a era dourada da 1 de felicidade em cada cidade", "veio %d" % DOURADA.bonus_plano("felicidade", true))
	_ok(DOURADA.bonus_plano("ouro", true) == 0 and DOURADA.bonus_plano("cultura", false) == 0, "bonus fixo e zero no ouro e zero fora da era dourada", "")


# ------------------------------------------------------------------ aviso

func _conferir_aviso() -> void:
	_ok(DOURADA.texto_do_aviso(10) == "Era dourada: 10 turnos", "o aviso de uma era dourada recem-comecada diz 10 turnos", _ascii(DOURADA.texto_do_aviso(10)))
	_ok(DOURADA.texto_do_aviso(4) == "Era dourada: 4 turnos", "com 4 turnos restantes o aviso ainda e o normal", _ascii(DOURADA.texto_do_aviso(4)))
	_ok(DOURADA.texto_do_aviso(3) == "Era dourada: termina em 3 turnos", "com 3 turnos restantes o aviso ja e o de fim", _ascii(DOURADA.texto_do_aviso(3)))
	_ok(DOURADA.texto_do_aviso(1) == "Era dourada: termina em 1 turno", "com 1 turno restante o aviso fica no singular", _ascii(DOURADA.texto_do_aviso(1)))
	_ok(DOURADA.texto_do_aviso(0) == "Era dourada: terminou", "com zero turnos restantes o aviso diz que terminou", _ascii(DOURADA.texto_do_aviso(0)))
	_ok(DOURADA.texto_do_aviso(-2) == "Era dourada: terminou", "contador negativo tambem diz que terminou, sem numero negativo na tela", _ascii(DOURADA.texto_do_aviso(-2)))
	var acabando_ok := DOURADA.acabando(3) and not DOURADA.acabando(4) and not DOURADA.acabando(0)
	_ok(acabando_ok, "acabando vale com 3 turnos restantes, nao vale com 4 e nao vale com zero", "")
	var barra_ok := DOURADA.texto_da_barra(7) == "Dourada 7/10" and DOURADA.texto_da_barra(0) == "Dourada 0/10" and DOURADA.texto_da_barra(14) == "Dourada 10/10"
	_ok(barra_ok, "a barra mostra restantes de 10 e segura o contador entre zero e a duracao", "")
	_ok(DOURADA.texto_da_barra(12, 15) == "Dourada 12/15" and DOURADA.texto_da_barra(12, 0) == "Dourada 1/1", "a barra aceita a duracao do momento e nao divide por zero quando ela vem vazia", _ascii(DOURADA.texto_da_barra(12, 15)))
	var textos_ok := true
	for valor in [10, 4, 3, 1, 0, -2]:
		var texto := DOURADA.texto_do_aviso(int(valor))
		if texto.is_empty() or texto.contains(TRAVESSAO):
			textos_ok = false
	_ok(textos_ok, "todo aviso tem texto e nenhum carrega travessao", "")


# ------------------------------------------------------------------ formato

func _conferir_formato() -> void:
	var arquivo := FileAccess.open(CAMINHO_DO_MODULO, FileAccess.READ)
	var sem_bom := false
	var inicio := PackedByteArray()
	if arquivo != null:
		inicio = arquivo.get_buffer(3)
		arquivo.close()
	var texto := FileAccess.get_file_as_string(CAMINHO_DO_MODULO)
	if inicio.size() < 3:
		sem_bom = not texto.is_empty()
	else:
		sem_bom = not (inicio[0] == 0xEF and inicio[1] == 0xBB and inicio[2] == 0xBF)
	_ok(sem_bom, "o modulo e UTF-8 sem BOM", "")
	_ok(not texto.contains("\r"), "o modulo usa fim de linha LF, sem CR", "")
	var estrutura_ok := texto.begins_with("extends RefCounted") and texto.contains("static func ") and not texto.contains("class_name")
	_ok(estrutura_ok, "o modulo e RefCounted estatico, sem class_name e sem no", "")
	_ok(not texto.contains(TRAVESSAO), "o modulo nao carrega travessao em comentario nem em texto", "")
	var tem_tab := false
	for linha in texto.split("\n"):
		if String(linha).begins_with("\t"):
			tem_tab = true
	_ok(tem_tab, "o modulo usa TAB na indentacao", "")
