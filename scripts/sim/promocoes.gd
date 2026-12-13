extends RefCounted
## Promoções de unidade: experiência ganha em combate, dois níveis por classe, compra direta sem
## árvore. O módulo é puro: quem luta informa o evento e recebe XP, quem aplica a promoção pede o
## efeito numérico. Os números saem da nota 84, seção 1, e são regra, não conteúdo, então moram aqui
## e não em data/.
##
## A classe civil não luta (o colono é consumido ao fundar cidade), então as duas promoções dela não
## custam XP: são traço escolhido na produção, e por isso têm custo zero na ficha.

const XP_DA_PRIMEIRA := 15
const XP_DA_SEGUNDA := 40
const XP_MAXIMO := 40
const TETO_XP_BARBARO := 20

const IDS: Array[String] = [
	"choque",
	"cobertura",
	"marcha_forcada",
	"pioneiro",
	"navegacao_costeira",
	"abordagem",
]

const CHOQUE := "choque"
const COBERTURA := "cobertura"
const MARCHA_FORCADA := "marcha_forcada"
const PIONEIRO := "pioneiro"
const NAVEGACAO_COSTEIRA := "navegacao_costeira"
const ABORDAGEM := "abordagem"

## Fator de cada promoção ofensiva. Fica em constante nomeada para o teste não repetir número solto.
const FATOR_CHOQUE := 1.2
const FATOR_ABORDAGEM := 1.25
const CORTE_COBERTURA := 0.75

const _FICHAS := {
	"choque": {
		"id": "choque",
		"nome": "Choque",
		"classe": "militar",
		"custo": XP_DA_PRIMEIRA,
		"efeito": "+20% de forca quando ataca em campo aberto",
		"valor": 20,
	},
	"cobertura": {
		"id": "cobertura",
		"nome": "Cobertura",
		"classe": "militar",
		"custo": XP_DA_SEGUNDA,
		"efeito": "-25% de dano recebido de ataque a distancia",
		"valor": 25,
	},
	"marcha_forcada": {
		"id": "marcha_forcada",
		"nome": "Marcha Forcada",
		"classe": "civil",
		"custo": 0,
		"efeito": "+1 de movimento e ignora o custo extra de colina e floresta",
		"valor": 1,
	},
	"pioneiro": {
		"id": "pioneiro",
		"nome": "Pioneiro",
		"classe": "civil",
		"custo": 0,
		"efeito": "a cidade fundada comeca com +1 de producao e +1 de cultura por 10 turnos",
		"valor": 10,
	},
	"navegacao_costeira": {
		"id": "navegacao_costeira",
		"nome": "Navegacao Costeira",
		"classe": "naval",
		"custo": XP_DA_PRIMEIRA,
		"efeito": "+1 de movimento em agua",
		"valor": 1,
	},
	"abordagem": {
		"id": "abordagem",
		"nome": "Abordagem",
		"classe": "naval",
		"custo": XP_DA_SEGUNDA,
		"efeito": "+25% de forca contra unidade embarcada e ao atacar cidade costeira",
		"valor": 25,
	},
}


# O mesmo catálogo em português de tela. A ficha acima é a versão da máquina: nome e efeito sem
# acento, curtos, do jeito que a prova compara. Esta é a que o jogador lê no cartão, e as duas
# andam juntas porque a lista de ids é a mesma.
const _NA_TELA := {
	"choque": {"efeito": "+20% de força quando ataca em campo aberto"},
	"cobertura": {"efeito": "-25% do dano recebido de ataque à distância"},
	"marcha_forcada": {"efeito": "+1 de movimento e ignora o custo extra de colina e floresta"},
	"pioneiro": {"efeito": "a cidade fundada começa com +1 de produção e +1 de cultura por 10 turnos"},
	"navegacao_costeira": {"efeito": "+1 de movimento em água"},
	"abordagem": {"efeito": "+25% de força contra unidade embarcada e ao atacar cidade costeira"},
}


static func existe(id: String) -> bool:
	return _FICHAS.has(id)


# Texto de tela da promoção. Devolve vazio para id desconhecido, para a tela não escrever "null".
static func efeito_na_tela(id: String) -> String:
	if not _NA_TELA.has(id):
		return ""
	return String((_NA_TELA[id] as Dictionary).get("efeito", ""))


# A ficha da promoção, ou dicionário vazio quando o id não existe: quem chama não precisa conferir.
static func ficha(id: String) -> Dictionary:
	if not _FICHAS.has(id):
		return {}
	return (_FICHAS[id] as Dictionary).duplicate(true)


static func nome(id: String) -> String:
	return String(ficha(id).get("nome", ""))


static func classe(id: String) -> String:
	return String(ficha(id).get("classe", ""))


static func custo(id: String) -> int:
	return int(ficha(id).get("custo", 0))


# As promoções de uma classe, na ordem de IDS: militar e naval por XP, civil por traço.
static func da_classe(nome_da_classe: String) -> Array[String]:
	var saida: Array[String] = []
	for id in IDS:
		if classe(id) == nome_da_classe:
			saida.append(id)
	return saida


# XP de um ataque que causou dano: corpo a corpo vale o dobro do ataque à distância, porque o
# corpo a corpo se expõe para bater.
static func xp_do_ataque(alcance: int) -> int:
	if alcance <= 1:
		return 4
	return 2


static func xp_de_ser_atacado() -> int:
	return 2


static func xp_de_destruir() -> int:
	return 2


static func xp_de_acampamento() -> int:
	return 5


static func xp_de_cidade() -> int:
	return 2


# Soma XP respeitando os dois tetos: 20 vindos de combate contra bárbaro e 40 no total. Devolve
# também quanto entrou de fato, que é o que o HUD mostra no cartão da unidade.
static func somar_xp(xp_atual: int, xp_barbaro_atual: int, ganho: int, contra_barbaro: bool) -> Dictionary:
	var atual := maxi(0, xp_atual)
	var barbaro := maxi(0, xp_barbaro_atual)
	if ganho <= 0 or atual >= XP_MAXIMO:
		return {"xp": atual, "xp_barbaro": barbaro, "ganho": 0}
	var entra := ganho
	if contra_barbaro:
		var espaco := maxi(0, TETO_XP_BARBARO - barbaro)
		entra = mini(entra, espaco)
	var depois := mini(XP_MAXIMO, atual + entra)
	entra = depois - atual
	if not contra_barbaro:
		return {"xp": depois, "xp_barbaro": barbaro, "ganho": entra}
	return {"xp": depois, "xp_barbaro": mini(TETO_XP_BARBARO, barbaro + entra), "ganho": entra}


# Nível pela XP: 0 sem promoção, 1 com a primeira comprada, 2 com a segunda. O teto de 40 é o que
# limita o nível a 2 sem precisar de contador próprio.
static func nivel(xp: int) -> int:
	if xp >= XP_DA_SEGUNDA:
		return 2
	if xp >= XP_DA_PRIMEIRA:
		return 1
	return 0


# A próxima XP que rende promoção, ou -1 quando a unidade já está no teto.
static func proximo_marco(xp: int) -> int:
	if xp < XP_DA_PRIMEIRA:
		return XP_DA_PRIMEIRA
	if xp < XP_DA_SEGUNDA:
		return XP_DA_SEGUNDA
	return -1


static func pode_escolher(id: String, nome_da_classe: String, xp: int, escolhidas: Array) -> bool:
	return bloqueio(id, nome_da_classe, xp, escolhidas) == ""


# Motivo em PT-BR sem acento, pronto para o cartão da unidade. Vazio quer dizer que pode escolher.
static func bloqueio(id: String, nome_da_classe: String, xp: int, escolhidas: Array) -> String:
	if not existe(id):
		return "promocao desconhecida"
	if escolhidas.has(id):
		return "ja escolhida"
	if classe(id) != nome_da_classe:
		return "nao e desta classe"
	var c := custo(id)
	if c <= 0:
		return "escolhida na producao"
	if xp < c:
		return "exige %d de experiencia" % c
	return ""


# Força com as promoções ofensivas aplicadas. O contexto diz o que vale naquele ataque: campo
# aberto, alvo embarcado, cidade costeira. Choque e Abordagem não se somam porque não podem valer
# no mesmo ataque, então o fator é o maior dos dois que couber.
static func forca_efetiva(base: int, escolhidas: Array, contexto: Dictionary) -> float:
	var fator := 1.0
	var atacando := bool(contexto.get("atacando", false))
	if atacando and bool(contexto.get("campo_aberto", false)) and escolhidas.has(CHOQUE):
		fator = maxf(fator, FATOR_CHOQUE)
	var abordagem_vale := bool(contexto.get("alvo_embarcado", false)) or bool(contexto.get("cidade_costeira", false))
	if abordagem_vale and escolhidas.has(ABORDAGEM):
		fator = maxf(fator, FATOR_ABORDAGEM)
	return float(base) * fator


# Dano recebido depois da Cobertura. O piso de 1 existe para promoção não transformar ataque em
# nada, e o arredondamento é para baixo porque o jogo trabalha com inteiro.
static func dano_recebido(dano: int, escolhidas: Array, origem_distancia: bool) -> int:
	if dano <= 0:
		return 0
	if not origem_distancia or not escolhidas.has(COBERTURA):
		return dano
	return maxi(1, int(floor(float(dano) * CORTE_COBERTURA)))


# Movimento com a promoção aplicada. Navegação Costeira só vale em água; Marcha Forcada vale em
# qualquer terreno e é a única que soma movimento fora da água.
static func movimento_efetivo(base: int, escolhidas: Array, em_agua: bool, terreno_acidentado: bool) -> int:
	var movimento := base
	if em_agua and escolhidas.has(NAVEGACAO_COSTEIRA):
		movimento += 1
	if escolhidas.has(MARCHA_FORCADA):
		movimento += 1
	return movimento


# Custo de entrar no terreno. Marcha Forcada zera o extra de colina e floresta, que é o que a nota
# chama de ignorar o custo.
static func custo_do_terreno(custo_base: int, escolhidas: Array, terreno_acidentado: bool) -> int:
	if terreno_acidentado and escolhidas.has(MARCHA_FORCADA):
		return 1
	return custo_base


# O traço que a unidade civil já nasce tendo, escolhido na produção. Colono recebe Pioneiro porque
# o trabalho dele é fundar; trabalhador recebe Marcha Forcada porque o trabalho dele é andar.
static func traco_da_producao(unidade_id: String) -> String:
	if unidade_id == "colono":
		return PIONEIRO
	if unidade_id == "trabalhador":
		return MARCHA_FORCADA
	return ""


# O que a cidade fundada por um Pioneiro ganha nos primeiros turnos. Devolve dicionário vazio para
# quem não é Pioneiro, e o chamador é que conta os 10 turnos.
static func bonus_da_cidade_fundada(traco: String) -> Dictionary:
	if traco != PIONEIRO:
		return {}
	return {"producao": 1, "cultura": 1, "turnos": 10}
