extends RefCounted
# Camada da era dourada: quando ela começa, quanto dura, como recarrega e o que muda no rendimento.
#
# Vive separado de jogo.gd pelo mesmo motivo de maravilhas.gd e recursos.gd: aqui é conta pura sobre
# número que o estado do mundo já tem. O módulo não guarda estado, não sorteia e não lê relógio; quem
# guarda a felicidade somada, os turnos restantes e a data da última era dourada é o jogo, e ele
# chama estas funções no fim do turno, que é a verificação que a nota 84 fixa.
# Carregado por preload: const DOURADA := preload("res://scripts/sim/dourada.gd")
#
# Tabela da nota 84 (seção 4, "Adaptado à nossa escala"), sem número inventado:
# gatilho          soma da felicidade das cidades maior ou igual a 8, sem cidade abaixo de zero
# verificação      uma vez por turno, no fim do turno
# escalada         +3 no limiar por era dourada já ocorrida: 8, 11, 14, 17, 20
# duração          10 turnos, fixos, sem variação por fonte
# recarga          15 turnos entre o fim de uma era dourada e a contagem da próxima
# efeito           +20% no ouro e na produção, +1 de cultura e +1 de felicidade em cada cidade
# aviso de fim     3 turnos antes
# grande artista   começa uma era dourada de 10 turnos na hora, mesmo no meio da recarga
#
# Decisões que valem escrita:
#
# 1. A cidade com felicidade negativa não cabe na assinatura de `deve_comecar`, que recebe a soma. A
#    nota exige as duas coisas: soma maior ou igual a 8 e nenhuma cidade abaixo de zero. Quem soma é
#    o jogo, e ele só oferece o número quando todas as cidades estão em zero ou acima; o lado que
#    este módulo decide é o da soma, e o outro fica dito aqui para o wiring não esquecer.
# 2. A escalada de +3 no limiar é função própria (`limiar`), porque `deve_comecar` não recebe o
#    número de eras douradas já ocorridas. O jogo chama `limiar(eras)` e entrega o resultado a
#    `deve_comecar_no_limiar`; `deve_comecar` é a primeira era, com o limiar de 8.
# 3. A recarga conta turnos desde o FIM da última era dourada. Antes da primeira não há recarga a
#    cumprir, e o jogo passa -1, o sentinela de "nunca houve"; zero é o turno em que a última acabou
#    e ainda não deixa começar a próxima.
# 4. A era dourada do grande artista não passa por `deve_comecar`: a nota manda começar na hora,
#    mesmo no meio da recarga, então o wiring chama `comecar()` direto. Este módulo só guarda a
#    duração; ignorar a recarga é decisão de quem chama.
# 5. O bônus fixo de cultura e felicidade por cidade ficou em `bonus_plano`, separado do percentual:
#    a assinatura de `rendimento_com_dourada` só devolve a mesma chave que recebeu, e misturar um +1
#    numa conta percentual de ouro seria mentira sobre o que a nota manda.
# 6. O "+5 turnos de duração" de uma das 6 maravilhas (nota, seção 4) contradiz o "sem duração
#    variável por fonte" do fecho da mesma seção, e maravilhas.json não tem campo de duração nem diz
#    qual das 6 ganha o bônus. Fica de fora: `comecar()` devolve a duração base de 10 e
#    `texto_da_barra` recebe a duração do momento por parâmetro, para o dia em que o dado existir a
#    barra não mentir com 12 de 10.

# Soma da felicidade das cidades na primeira era dourada; a nota fixa 8 e a escalada sobe de 3 em 3.
const FELICIDADE_MINIMA := 8

# Quanto o limiar sobe por era dourada já ocorrida: 8, 11, 14, 17, 20.
const PASSO_DA_ESCALADA := 3

# Duração fixa de toda era dourada, sem variação por fonte, como a nota fecha em 10 turnos.
const TURNOS := 10

# Turnos de recarga entre o fim de uma era dourada e a contagem da próxima.
const INTERVALO_MINIMO := 15

# Bônus percentual da era dourada, aplicado só no ouro e na produção.
const BONUS_PCT := 20

# Bônus fixo por cidade, em cultura e felicidade, que não passa pela conta percentual.
const BONUS_PLANO := 1

# Turnos finais em que o HUD avisa que a era dourada está acabando.
const TURNOS_DE_AVISO := 3

# As duas chaves de rendimento que levam o percentual; as outras devolvem o valor base.
const CHAVES_COM_BONUS_PCT: Array[String] = ["ouro", "producao"]

# As duas chaves que levam o bônus fixo por cidade, em vez do percentual.
const CHAVES_COM_BONUS_PLANO: Array[String] = ["cultura", "felicidade"]


# O limiar da próxima era dourada: 8 na primeira e +3 a cada uma que já ocorreu.
static func limiar(eras_douradas: int) -> int:
	return FELICIDADE_MINIMA + PASSO_DA_ESCALADA * maxi(0, eras_douradas)


# A regra do gatilho na primeira era: felicidade no limiar, nada em curso e a recarga paga.
static func deve_comecar(felicidade: int, em_dourada: bool, turnos_restantes: int, turnos_desde_a_ultima: int) -> bool:
	return deve_comecar_no_limiar(felicidade, em_dourada, turnos_restantes, turnos_desde_a_ultima, FELICIDADE_MINIMA)


# A mesma regra com o limiar da vez, para a segunda era dourada em diante.
static func deve_comecar_no_limiar(felicidade: int, em_dourada: bool, turnos_restantes: int, turnos_desde_a_ultima: int, limiar_do_momento: int) -> bool:
	if em_dourada or turnos_restantes > 0:
		return false
	if turnos_desde_a_ultima >= 0 and turnos_desde_a_ultima < INTERVALO_MINIMO:
		return false
	return felicidade >= limiar_do_momento


# A duração da era dourada que começa agora: o artista usa este mesmo número na hora.
static func comecar() -> int:
	return TURNOS


# Um turno a menos, sem passar de zero: o contador do save nunca fica negativo.
static func avancar(turnos_restantes: int) -> int:
	return maxi(0, turnos_restantes - 1)


# Se a era dourada está valendo neste turno.
static func em_curso(turnos_restantes: int) -> bool:
	return turnos_restantes > 0


# Se o HUD já deve avisar que a era dourada está nos últimos turnos.
static func acabando(turnos_restantes: int) -> bool:
	return turnos_restantes > 0 and turnos_restantes <= TURNOS_DE_AVISO


# O rendimento com o bônus: 20 por cento para baixo no ouro e na produção, base nas outras chaves.
static func rendimento_com_dourada(base: int, chave: String, em_dourada: bool) -> int:
	if not em_dourada or base <= 0:
		return base
	if not CHAVES_COM_BONUS_PCT.has(chave):
		return base
	return base + floori(float(base) * float(BONUS_PCT) / 100.0)


# O bônus fixo por cidade: 1 de cultura e 1 de felicidade, zero nas outras chaves.
static func bonus_plano(chave: String, em_dourada: bool) -> int:
	if not em_dourada:
		return 0
	if not CHAVES_COM_BONUS_PLANO.has(chave):
		return 0
	return BONUS_PLANO


# O texto do aviso do HUD, com a frase curta dos últimos 3 turnos e a de encerrada no zero.
static func texto_do_aviso(turnos_restantes: int) -> String:
	if turnos_restantes <= 0:
		return "Era dourada: terminou"
	if turnos_restantes == 1:
		return "Era dourada: termina em 1 turno"
	if turnos_restantes <= TURNOS_DE_AVISO:
		return "Era dourada: termina em %d turnos" % turnos_restantes
	return "Era dourada: %d turnos" % turnos_restantes


# O texto da barra de duração: os turnos que restam de quanto. A duração do momento entra por
# parâmetro porque o +5 de maravilha da nota ainda não tem dado; sem ele, o denominador é o base de 10.
static func texto_da_barra(turnos_restantes: int, duracao_total: int = TURNOS) -> String:
	var total := maxi(1, duracao_total)
	return "Dourada %d/%d" % [clampi(turnos_restantes, 0, total), total]
