extends RefCounted
# Camada da política social: o preço, a fila do ramo e o efeito somado das dezoito políticas.
#
# Vive separado de jogo.gd pelo mesmo motivo de maravilhas.gd e melhorias.gd: aqui é leitura pura de
# uma tabela, sem dono, sem cidade, sem turno e sem sorteio. Os números moram em constantes deste
# arquivo, e não em data/sim/, por decisão do dono do projeto: a nota 84 já fechou os dezoito custos
# e os dezoito efeitos numa tabela só, e a família B não justifica arquivo de dado novo enquanto não
# houver mais de uma fonte. O módulo é a fonte única, e a suíte prova a tabela contra os totais
# publicados na nota.
# Carregado por preload: const POLITICAS := preload("res://scripts/sim/politicas.gd")
#
# Tabela da nota 84, por ramo e já na ordem da fila de cada ramo:
#
# ordem      abertura 15  burocracia 40  celeiro_comum 85  censo 145  obras_publicas 220  conclusao 315
# fronteira  abertura 20  colonizacao 55 oficinas 105      assentamento 170  trabalho_livre 250 conclusao 350
# armas      abertura 30  instrucao 70   saque 125         guarnicao 195  mobilizacao 280     conclusao 385
#
# O total das dezoito é 2.855 de cultura, que é o número fechado da nota. A nota escreve a curva por
# ordem de adoção (1ª custa 15, 2ª custa 20, e assim por diante); o módulo distribui essa curva entre
# os ramos de modo que a posição dentro do ramo decida o preço, e assim as três aberturas são as três
# políticas mais baratas, cada ramo tem curva crescente e a soma dos dezoito custos continua 2.855.
#
# Três decisões que valem escrita, porque a nota deixou as três em aberto:
#
# 1. A fila dentro do ramo é obrigatória. A nota diz que a árvore do Civ V "vira fila, não árvore" e
#    oferece o pré-requisito como regra opcional; o contrato deste módulo já pede o motivo "a anterior
#    deste ramo ainda nao foi escolhida", então a fila é a regra: a sexta política só abre depois das
#    cinco anteriores. Sem isso o barateamento por posição não teria como ser cobrado.
# 2. As chaves de efeito são fechadas e só representam percentual global, felicidade e movimento
#    naval. Efeito por cidade, na capital, XP, força e condicional não cabem em chave e ficam no texto
#    de `efeito` da ficha, que é a prosa da tabela da nota, sem número inventado. Duas traduções
#    valem a pena e estão confessadas: "+15% de crescimento" da conclusão da Ordem vira comida_pct 15,
#    porque no nosso jogo crescimento é a comida que sobra; e o desconto de colono da Colonização e o
#    desconto de manutenção da Mobilização entram os dois em custo_de_unidade_pct, porque a chave
#    fechada não separa compra de manutenção.
# 3. `cultura_gasta` é a cultura que o jogador tem na mão para gastar agora, e não o histórico do que
#    já gastou: o painel passa o saldo do turno, e `gasta_disponivel` e `bloqueio` leem o mesmo
#    número. `gasta_disponivel` devolve a fila que o saldo paga de ponta a ponta, do mais barato para
#    o mais caro, e não a lista de itens que cabem isoladamente: com 40 de cultura ela devolve as
#    duas primeiras, porque a terceira custa 30 depois de 15 e 20.

const RAMOS: Array[String] = ["ordem", "fronteira", "armas"]

# Nome de tela de cada ramo, para o painel não inventar uma segunda grafia do mesmo ramo.
const NOMES_DOS_RAMOS := {"ordem": "Ordem", "fronteira": "Fronteira", "armas": "Armas"}

# Seis políticas por ramo, que é o desenho da nota: a abertura mais cinco, sem ideologia.
const POR_RAMO := 6

# As dezoito políticas na ordem do barateamento: a abertura de cada ramo, depois a segunda de cada
# ramo, e assim por diante, que é o que faz a abertura de qualquer ramo ser a mais barata da tabela.
const IDS: Array[String] = [
	"ordem_abertura", "fronteira_abertura", "armas_abertura",
	"ordem_burocracia", "fronteira_colonizacao", "armas_instrucao",
	"ordem_celeiro_comum", "fronteira_oficinas", "armas_saque",
	"ordem_censo", "fronteira_assentamento", "armas_guarnicao",
	"ordem_obras_publicas", "fronteira_trabalho_livre", "armas_mobilizacao",
	"ordem_conclusao", "fronteira_conclusao", "armas_conclusao",
]

# As oito chaves de efeito, na ordem em que todo dicionário deste módulo as devolve. São fechadas de
# propósito: quem soma ou desenha o painel não precisa saber se a política tem efeito numérico.
const CHAVES: Array[String] = [
	"producao_pct", "ouro_pct", "ciencia_pct", "cultura_pct",
	"felicidade", "comida_pct", "movimento_naval", "custo_de_unidade_pct",
]

# Nome de cada chave na tela, no singular, para o texto do painel não ter duas grafias.
const NOMES_DAS_CHAVES := {
	"producao_pct": "produção", "ouro_pct": "ouro", "ciencia_pct": "ciência",
	"cultura_pct": "cultura", "felicidade": "felicidade", "comida_pct": "comida",
	"movimento_naval": "movimento naval", "custo_de_unidade_pct": "custo de unidade",
}

# A tabela: nome, ramo, custo, prosa do efeito e chaves numéricas, por id. O custo é a curva da nota
# e o resto é a tabela da nota sem número novo.
const TABELA := {
	"ordem_abertura": {
		"nome": "Abertura", "ramo": "ordem", "custo": 15,
		"efeito": "+3 de cultura na capital", "chaves": {},
	},
	"ordem_burocracia": {
		"nome": "Burocracia", "ramo": "ordem", "custo": 40,
		"efeito": "+2 de produção na capital", "chaves": {},
	},
	"ordem_celeiro_comum": {
		"nome": "Celeiro Comum", "ramo": "ordem", "custo": 85,
		"efeito": "+2 de comida na capital", "chaves": {},
	},
	"ordem_censo": {
		"nome": "Censo", "ramo": "ordem", "custo": 145,
		"efeito": "+1 de felicidade na capital para cada 4 cidadãos", "chaves": {},
	},
	"ordem_obras_publicas": {
		"nome": "Obras Públicas", "ramo": "ordem", "custo": 220,
		"efeito": "+25% de produção ao construir maravilha", "chaves": {"producao_pct": 25},
	},
	"ordem_conclusao": {
		"nome": "Conclusão", "ramo": "ordem", "custo": 315,
		"efeito": "+15% de crescimento em todas as cidades e +2 de comida por cidade",
		"chaves": {"comida_pct": 15},
	},
	"fronteira_abertura": {
		"nome": "Abertura", "ramo": "fronteira", "custo": 20,
		"efeito": "+1 de cultura em cada cidade", "chaves": {},
	},
	"fronteira_colonizacao": {
		"nome": "Colonização", "ramo": "fronteira", "custo": 55,
		"efeito": "-25% no custo de colono e +1 de movimento para colono",
		"chaves": {"custo_de_unidade_pct": -25},
	},
	"fronteira_oficinas": {
		"nome": "Oficinas", "ramo": "fronteira", "custo": 105,
		"efeito": "+1 de produção em cada cidade", "chaves": {},
	},
	"fronteira_assentamento": {
		"nome": "Assentamento", "ramo": "fronteira", "custo": 170,
		"efeito": "+1 de felicidade em cada cidade com 3 ou mais cidadãos", "chaves": {},
	},
	"fronteira_trabalho_livre": {
		"nome": "Trabalho Livre", "ramo": "fronteira", "custo": 250,
		"efeito": "trabalhador conclui melhoria 25% mais rápido", "chaves": {},
	},
	"fronteira_conclusao": {
		"nome": "Conclusão", "ramo": "fronteira", "custo": 350,
		"efeito": "uma grande pessoa grátis na capital, à escolha entre cientista, artista e general",
		"chaves": {},
	},
	"armas_abertura": {
		"nome": "Abertura", "ramo": "armas", "custo": 30,
		"efeito": "+25% de força contra bárbaro e +5 de ouro por acampamento destruído",
		"chaves": {},
	},
	"armas_instrucao": {
		"nome": "Instrução", "ramo": "armas", "custo": 70,
		"efeito": "unidade militar produzida começa com 10 de XP", "chaves": {},
	},
	"armas_saque": {
		"nome": "Saque", "ramo": "armas", "custo": 125,
		"efeito": "+2 de ouro por unidade inimiga destruída", "chaves": {},
	},
	"armas_guarnicao": {
		"nome": "Guarnição", "ramo": "armas", "custo": 195,
		"efeito": "unidade em guarnição não custa manutenção e a cidade ganha +25% de defesa",
		"chaves": {},
	},
	"armas_mobilizacao": {
		"nome": "Mobilização", "ramo": "armas", "custo": 280,
		"efeito": "-25% no custo de manutenção de unidade",
		"chaves": {"custo_de_unidade_pct": -25},
	},
	"armas_conclusao": {
		"nome": "Conclusão", "ramo": "armas", "custo": 385,
		"efeito": "+20% de força ao atacar cidade", "chaves": {},
	},
}


# A ficha da política, com cópia das chaves: a tabela é constante do módulo e quem chama não pode
# riscar uma linha dela sem querer.
static func ficha(id: String) -> Dictionary:
	var chave := id.strip_edges()
	if not TABELA.has(chave):
		return {}
	var linha: Dictionary = TABELA[chave]
	var chaves: Dictionary = linha.get("chaves", {})
	return {
		"id": chave,
		"nome": String(linha.get("nome", chave)),
		"ramo": String(linha.get("ramo", "")),
		"custo": int(linha.get("custo", 0)),
		"efeito": String(linha.get("efeito", "")),
		"chaves": chaves.duplicate(true),
	}


# O nome de tela da política, que é o que o painel escreve na lista do ramo.
static func nome(id: String) -> String:
	return String(ficha(id).get("nome", id))


# O nome de tela do ramo, que é o que o painel escreve no cabeçalho da lista, com a mesma tabela de
# nomes do módulo para não haver duas grafias do mesmo ramo na tela.
static func nome_do_ramo(ramo: String) -> String:
	var chave := ramo.strip_edges()
	if NOMES_DOS_RAMOS.has(chave):
		return String(NOMES_DOS_RAMOS[chave])
	return chave.capitalize()


# O ramo da política, vazio quando o id não existe: é por aqui que o painel agrupa a lista.
static func ramo_de(id: String) -> String:
	var chave := id.strip_edges()
	if not TABELA.has(chave):
		return ""
	var linha: Dictionary = TABELA[chave]
	return String(linha.get("ramo", ""))


# Ids de um ramo na ordem da fila dele, que é a ordem de IDS filtrada pelo campo ramo.
static func do_ramo(ramo: String) -> Array[String]:
	var saida: Array[String] = []
	var alvo := ramo.strip_edges()
	for bruto in IDS:
		var id := String(bruto)
		if ramo_de(id) == alvo:
			saida.append(id)
	return saida


# A posição da política dentro do ramo, de 0 a 5, e -1 quando o id não existe: é o que decide a
# política anterior da fila.
static func posicao_no_ramo(id: String) -> int:
	var ramo := ramo_de(id)
	if ramo.is_empty():
		return -1
	return do_ramo(ramo).find(id.strip_edges())


# A política que precisa vir antes desta na fila do ramo, e vazio quando é a abertura do ramo.
static func anterior_de(id: String) -> String:
	var posicao := posicao_no_ramo(id)
	if posicao <= 0:
		return ""
	return do_ramo(ramo_de(id))[posicao - 1]


# Quantas políticas do ramo já foram escolhidas, contadas sem repetir: a mesma política duas vezes na
# lista não pode fechar um ramo de seis com cinco.
static func quantas_do_ramo(ramo: String, escolhidas: Array) -> int:
	var alvo := ramo.strip_edges()
	var vistas := {}
	for bruto in escolhidas:
		var id := str(bruto)
		if ramo_de(id) == alvo:
			vistas[id] = true
	return vistas.size()


# O preço da política, zero quando o id não existe: preço zero nunca é barato de verdade, é id errado.
static func custo(id: String) -> int:
	return int(ficha(id).get("custo", 0))


# O preço do ramo inteiro, que é o que o painel mostra como "faltam N de cultura para fechar".
static func custo_do_ramo(ramo: String) -> int:
	var total := 0
	for id in do_ramo(ramo):
		total += custo(id)
	return total


# A fila que o saldo de cultura paga de ponta a ponta, do mais barato para o mais caro. Gasta de
# verdade: cada política comprada come o saldo da próxima, e a fila para na primeira que não cabe.
static func gasta_disponivel(cultura_gasta: int) -> Array[String]:
	var saida: Array[String] = []
	var restante := int(cultura_gasta)
	for bruto in IDS:
		var id := String(bruto)
		var preco := custo(id)
		if preco <= 0 or preco > restante:
			break
		saida.append(id)
		restante -= preco
	return saida


# O motivo do bloqueio, vazio quando pode escolher. O ramo completo vem antes de "ja escolhida" porque
# num ramo de seis a sexta escolhida é a última: com a ordem invertida o motivo do ramo completo nunca
# apareceria.
static func bloqueio(id: String, cultura_gasta: int, escolhidas: Array) -> String:
	var f := ficha(id)
	if f.is_empty():
		return "politica que nao existe"
	var ramo := String(f.get("ramo", ""))
	if quantas_do_ramo(ramo, escolhidas) >= POR_RAMO:
		return "ramo ja completo"
	if escolhidas.has(id.strip_edges()):
		return "ja escolhida"
	var anterior := anterior_de(id)
	if not anterior.is_empty() and not escolhidas.has(anterior):
		return "a anterior deste ramo ainda nao foi escolhida"
	if int(cultura_gasta) < int(f.get("custo", 0)):
		return "exige %d de cultura" % int(f.get("custo", 0))
	return ""


# A pergunta do painel: pode escolher agora? É o mesmo caminho de `bloqueio`, para a tela e a regra não
# divergirem.
static func pode_escolher(id: String, cultura_gasta: int, escolhidas: Array) -> bool:
	return bloqueio(id, cultura_gasta, escolhidas).is_empty()


# A soma das chaves das políticas escolhidas, sempre com as oito chaves presentes: quem desenha não
# precisa saber se alguma política rende alguma coisa. Id desconhecido é ignorado, e id repetido conta
# duas vezes, porque somar é somar.
static func soma_dos_efeitos(escolhidas: Array) -> Dictionary:
	var saida := {}
	for bruto in CHAVES:
		saida[String(bruto)] = 0
	for escolha in escolhidas:
		var f := ficha(str(escolha))
		if f.is_empty():
			continue
		var chaves: Dictionary = f.get("chaves", {})
		for chave_variante in chaves.keys():
			var chave := String(chave_variante)
			if not saida.has(chave):
				continue
			saida[chave] = int(saida[chave]) + int(chaves[chave_variante])
	return saida


# O efeito somado em texto curto, para o painel: só o que a chave numérica sabe representar, com o
# sinal certo. Política que só tem prosa devolve vazio aqui, porque a prosa dela está em `ficha`.
static func texto_do_efeito(escolhidas: Array) -> String:
	var soma := soma_dos_efeitos(escolhidas)
	var partes := PackedStringArray()
	for bruto in CHAVES:
		var chave := String(bruto)
		var valor := int(soma.get(chave, 0))
		if valor == 0:
			continue
		var rotulo := String(NOMES_DAS_CHAVES.get(chave, chave))
		if chave.ends_with("_pct"):
			partes.append("%+d%% de %s" % [valor, rotulo])
		else:
			partes.append("%+d de %s" % [valor, rotulo])
	return ", ".join(partes)
