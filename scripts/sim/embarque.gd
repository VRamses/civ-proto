extends RefCounted
## Embarque de unidades na água: tecnologia que libera, movimento por era, oceano e os
## modificadores de combate. O módulo é puro: quem move informa a era e recebe o custo, quem
## luta informa as promoções e recebe o fator. Os números saem da nota 84, seção 8.

const TECH := "navegacao"
const CUSTO_TECH := 110
const CUSTO_DA_AGUA := 1
const DEFESA_EMBARCADA := 5
const PENALIDADE_DE_ATAQUE := 0.5
const BONUS_DO_NAVIO := 1.0
const PROMOCAO_ANULA := "ampibio"
const MARAVILHA_FAROL := "farol_alexandria"
const MOVIMENTO_DO_FAROL := 1

## Navios que não entram em oceano: trirreme, galera e caravela têm `precisa_costa` verdadeiro.
const NAVIOS_COSTEIROS: Array[String] = ["trirreme", "galera", "caravela"]

## Faixas de era do embarque. A antiga não embarca: antes de navegacao não há como pisar na água.
const FAIXA_CLASSICA := "classica_medieval"
const FAIXA_RENASCENTISTA := "renascentista_industrial"
const FAIXA_MODERNA := "moderna_futuro"

## Movimento embarcado por faixa, em tiles. Os números saem da tabela da nota 84.
const MOVIMENTO_DA_FAIXA := {
	FAIXA_CLASSICA: 2,
	FAIXA_RENASCENTISTA: 3,
	FAIXA_MODERNA: 4,
}


static func faixa_da_era(era: String) -> String:
	match era:
		"classica", "medieval":
			return FAIXA_CLASSICA
		"renascentista", "industrial":
			return FAIXA_RENASCENTISTA
		"moderna", "contemporanea", "futuro":
			return FAIXA_MODERNA
	return ""


## Movimento embarcado da era, em tiles. A antiga e a era desconhecida devolvem zero, porque
## não embarcam.
static func movimento_da_era(era: String) -> int:
	var faixa := faixa_da_era(era)
	if faixa == "":
		return 0
	return int(MOVIMENTO_DA_FAIXA.get(faixa, 0))


## Oceano só a partir da renascentista: na clássica e na medieval o embarque fica na costa.
static func pode_oceano(era: String) -> bool:
	var faixa := faixa_da_era(era)
	return faixa == FAIXA_RENASCENTISTA or faixa == FAIXA_MODERNA


static func pode_embarcar(classe: String) -> bool:
	return classe == "militar" or classe == "civil"


static func custo_do_passo_na_agua() -> int:
	return CUSTO_DA_AGUA


## Defesa da unidade embarcada é fixa, independente da era.
static func defesa_embarcada() -> int:
	return DEFESA_EMBARCADA


## Fator de ataque a partir da água: metade da força, anulado pela promoção Ampíbio.
static func fator_do_ataque_da_agua(tem_ampibio: bool) -> float:
	if tem_ampibio:
		return 1.0
	return PENALIDADE_DE_ATAQUE


static func anula_penalidade(promocoes: Array) -> bool:
	return promocoes.has(PROMOCAO_ANULA)


## Dano extra do navio contra unidade embarcada: +100%.
static func bonus_do_navio() -> float:
	return BONUS_DO_NAVIO


static func navio_precisa_costa(tipo: String) -> bool:
	return NAVIOS_COSTEIROS.has(tipo)


## Movimento extra do Farol de Alexandria, quando o dono tem a maravilha.
static func movimento_extra_do_farol(tem_farol: bool) -> int:
	if tem_farol:
		return MOVIMENTO_DO_FAROL
	return 0
