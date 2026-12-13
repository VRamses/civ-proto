extends RefCounted
# Camada das grandes pessoas: os três tipos, o PGP que a cidade junta por turno, o nascimento no
# limiar e o que cada tipo entrega quando é usado.
#
# Vive separado de jogo.gd pelo mesmo motivo de maravilhas.gd e dourada.gd: é conta pura sobre ficha
# que o jogo já carrega. O módulo não guarda estado, não sorteia e não lê relógio; quem guarda o PGP
# acumulado por cidade e por tipo, o número de grandes pessoas já nascidas e a sequência do rodízio é
# o jogo, e ele chama estas funções quando fecha o turno.
# Carregado por preload: const GRANDES := preload("res://scripts/sim/grandes_pessoas.gd")
#
# Tabela da nota 84 (seção 5, "Adaptado à nossa escala"), sem número inventado:
# tipos            cientista, general e artista
# primeira do tipo na cidade   60 PGP
# seguintes do mesmo tipo      120, 240, 480, 960 (dobra a cada uma)
# teto             5 do mesmo tipo por cidade, e a quinta custa 960
# PGP por turno    metade do rendimento do edifício, arredondado para baixo, mínimo 1: cultura dá
#                  artista e ciência dá cientista
# general          1 PGP por XP de combate, somado no império, sem prédio
# ação do cientista  Academia de +5 de ciência por turno ou pesquisa de 6 turnos de ciência
# ação do general    Cidadela de +100% de defesa e 20 de dano ou aura de +15% de força num raio de 2
# ação do artista    Marco de +4 de cultura por turno ou era dourada de 10 turnos
#
# Decisões que valem escrita:
#
# 1. A tabela da nota tem 15 linhas com o PGP já calculado, e a regra escrita é "metade do
#    rendimento, arredondado para baixo, mínimo 1". A conta fecha em 13 linhas e diverge em três
#    pontos, todos provados na suíte: escola_tecnica e laboratorio têm cultura 1, que o mínimo 1
#    transforma em 1 de artista, e a tabela lista só a ciência; e utopia, peça única de vitória com
#    cultura 2, não aparece na tabela e pela regra rende 1 de artista. O módulo segue a regra
#    escrita, que é a que a nota declara e a que o mínimo de 1 existe para garantir: prédio com
#    rendimento na chave sempre gera alguma grande pessoa. Lista fechada de 15 seria dado, e não
#    código: enquanto o JSON não disser isso, a regra lê o rendimento de toda ficha.
# 2. A maravilha entra na mesma conta e não ganhou coluna na tabela. O Civ V lista maravilha como
#    fonte de PGP, a ficha da maravilha (data/sim/maravilhas.json) tem as mesmas chaves de cultura e
#    ciência, e a nota não dá outro número: a metade com mínimo 1 se aplica igual, sem campo novo e
#    sem lista escondida de maravilha que rende.
# 3. Nenhuma unidade de grande pessoa existe em data/sim/unidades.json: são 26 unidades e nenhuma é
#    general, cientista ou artista. `unidade_do_tipo` devolve string vazia de propósito, em vez de
#    inventar um id que a tabela não tem; quando o wiring criar a unidade no dado, a constante
#    UNIDADES é o único lugar a mudar.
# 4. O general não desaparece com a aura, e o bônus dele é o único com `consome` falso. Cientista e
#    artista fazem uma ação e saem, como a nota fecha.
# 5. O PGP não mora em campo novo de ficha: sai do rendimento que o edifício e a maravilha já têm,
#    que é a regra da nota ("o PGP vem do rendimento do prédio, não de população alocada"). Se o
#    wiring algum dia quiser override por ficha, o nome explícito seria pontos_de_grande_pessoa, e
#    este é o único ponto do arquivo que precisaria mudar.
# 6. O limiar dobra por tipo e por cidade, e o teto de 5 mora em `limiar`, que é conta pura sobre
#    quantas do tipo já nasceram. O excedente do nascimento zera, como o Civ VI faz com o ponto de
#    era acima do limiar e como a assinatura de `acumular` manda.

# O "10" da era dourada do artista é o mesmo da duração, e mora em dourada.gd: um número só.
const DOURADA := preload("res://scripts/sim/dourada.gd")

# Ordem do rodízio: cientista, general e artista, nessa ordem, como a nota lista as ações.
const TIPOS: Array[String] = ["cientista", "general", "artista"]

# PGP da primeira grande pessoa de um tipo numa cidade; as seguintes dobram, até o teto de 5.
const PONTOS_POR_CIDADE := 60

# Quanto o limiar dobra a cada grande pessoa do mesmo tipo na mesma cidade: 60, 120, 240, 480, 960.
const DOBRA_DO_LIMIAR := 2

# Teto de grandes pessoas do mesmo tipo por cidade; a quinta custa 960 PGP.
const LIMITE_POR_TIPO := 5

# As duas chaves de rendimento que geram PGP: cultura dá artista e ciência dá cientista.
const CHAVES_DE_PONTO: Array[String] = ["cultura", "ciencia"]

# Qual tipo cada chave de rendimento alimenta. É o mapa que impede lista escondida de edifício.
const PONTO_DA_CHAVE := {"cultura": "artista", "ciencia": "cientista"}

# A metade do rendimento é a regra da nota, com piso de 1 para prédio que rende na chave.
const DIVISOR_DO_RENDIMENTO := 2
const PONTO_MINIMO := 1

# A pesquisa do cientista vale 6 turnos do rendimento de ciência do império, a tradução do "8" do
# Civ V para uma partida mais curta, como a nota 84 fecha.
const CIENTISTA_TURNOS_DE_CIENCIA := 6

# A aura do general: +15% de força a unidade terrestre num raio de 2 hexágonos, e não acumula.
const GENERAL_FORCA_PCT := 15
const GENERAL_RAIO := 2

# O id da unidade de cada tipo, vazio porque data/sim/unidades.json não tem grande pessoa: a prova
# confere a ausência em vez de aceitar id inventado.
const UNIDADES := {"cientista": "", "general": "", "artista": ""}

# As chaves fechadas do bônus de consumo, na ordem em que todo dicionário sai deste módulo.
const CHAVES_DO_BONUS: Array[String] = ["tipo", "chave", "valor", "raio", "consome"]


# O limiar da próxima grande pessoa do tipo na cidade: 60 e dobrando, com teto na quinta.
static func limiar(quantas_do_tipo: int) -> int:
	var quantas := clampi(quantas_do_tipo, 0, LIMITE_POR_TIPO - 1)
	var valor := PONTOS_POR_CIDADE
	for _passo in quantas:
		valor *= DOBRA_DO_LIMIAR
	return valor


# O PGP que uma ficha rende por turno, por tipo: metade do rendimento, para baixo, com piso de 1.
static func pontos_da_ficha(ficha: Dictionary) -> Dictionary:
	var artista := 0
	var cientista := 0
	var bruto_renda = ficha.get("rendimento", {})
	if typeof(bruto_renda) != TYPE_DICTIONARY:
		return {"artista": 0, "cientista": 0}
	var rendimento: Dictionary = bruto_renda
	for chave_variante in CHAVES_DE_PONTO:
		var chave := String(chave_variante)
		var valor := int(rendimento.get(chave, 0))
		if valor <= 0:
			continue
		var gerados := maxi(PONTO_MINIMO, floori(float(valor) / float(DIVISOR_DO_RENDIMENTO)))
		if String(PONTO_DA_CHAVE.get(chave, "")) == "artista":
			artista += gerados
		else:
			cientista += gerados
	return {"artista": artista, "cientista": cientista}


# O PGP de uma cidade no turno, separado por tipo, com o general sempre em zero porque não tem prédio.
static func pontos_do_turno_por_tipo(edificios: Array, maravilhas: Array) -> Dictionary:
	var artista := 0
	var cientista := 0
	for lista in [edificios, maravilhas]:
		var itens: Array = lista
		for bruto in itens:
			if typeof(bruto) != TYPE_DICTIONARY:
				continue
			var ficha: Dictionary = bruto
			var pontos := pontos_da_ficha(ficha)
			artista += int(pontos.get("artista", 0))
			cientista += int(pontos.get("cientista", 0))
	return {"artista": artista, "cientista": cientista, "general": 0}


# O total de PGP que a cidade junta no turno somando edifícios e maravilhas erguidas.
static func pontos_do_turno(edificios: Array, maravilhas: Array) -> int:
	var por_tipo := pontos_do_turno_por_tipo(edificios, maravilhas)
	return int(por_tipo.get("artista", 0)) + int(por_tipo.get("cientista", 0))


# O general não tem prédio: 1 PGP por XP de combate ganho, somado no império.
static func pontos_do_general(xp_de_combate: int) -> int:
	return maxi(0, xp_de_combate)


# O acumulado do turno: alcançado o limiar, nasce a pessoa e o excedente zera, como a nota manda.
static func acumular(pontos: int, gerados: int) -> Dictionary:
	return acumular_com_limiar(pontos, gerados, PONTOS_POR_CIDADE)


# A mesma conta com o limiar da vez: a segunda do tipo na cidade precisa de 120, e não de 60.
static func acumular_com_limiar(pontos: int, gerados: int, limiar_do_momento: int) -> Dictionary:
	var total := maxi(0, pontos) + maxi(0, gerados)
	if limiar_do_momento > 0 and total >= limiar_do_momento:
		return {"pontos": 0, "nasceu": true}
	return {"pontos": total, "nasceu": false}


# O tipo da grande pessoa que nasce agora, no rodízio determinístico de três tipos.
static func tipo_da_vez(sequencia: int) -> String:
	if TIPOS.is_empty():
		return ""
	return String(TIPOS[posmod(sequencia, TIPOS.size())])


# O id da unidade que nasce do tipo, vazio enquanto o dado não tiver unidade de grande pessoa.
static func unidade_do_tipo(tipo: String) -> String:
	return String(UNIDADES.get(tipo, ""))


# O efeito de usar a pessoa, com as cinco chaves fechadas: cientista e artista consomem, o general não.
static func bonus_do_consumo(tipo: String) -> Dictionary:
	if tipo == "cientista":
		return {"tipo": "pesquisa", "chave": "ciencia", "valor": CIENTISTA_TURNOS_DE_CIENCIA, "raio": 0, "consome": true}
	if tipo == "general":
		return {"tipo": "aura", "chave": "forca", "valor": GENERAL_FORCA_PCT, "raio": GENERAL_RAIO, "consome": false}
	if tipo == "artista":
		return {"tipo": "era_dourada", "chave": "", "valor": DOURADA.TURNOS, "raio": 0, "consome": true}
	return {}


# O texto do nascimento para o HUD, e vazio em tipo que não existe, para não inventar frase.
static func texto_do_nascimento(tipo: String) -> String:
	if not TIPOS.has(tipo):
		return ""
	return "Nasceu um grande " + tipo
