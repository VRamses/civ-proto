extends RefCounted
# Matemática do combate: funções puras, sem estado, sem arquivo e sem conhecer jogo.gd.
# Contrato: docs/estudio/08-contrato-combate-ia.md, seção 1. O revide da cidade atende à
# ressalva 12 de docs/estudio/94-ressalvas-do-dono.md e está na seção 1 do contrato.
# Carregado por preload: const COMBATE := preload("res://scripts/sim/combate.gd")

const VIDA_MAX := 100
const DANO_BASE := 50.0
const DANO_MIN := 5
const DANO_MAX := 100
const CUSTO_POR_NIVEL := 20.0

# Revide da cidade, no modelo do Civ V: a cidade acerta à distância quem a atacou, e o alcance
# de duas casas alcança arqueiro, catapulta e fundibulário, mas deixa a artilharia de fora.
const ALCANCE_DO_REVIDE := 2
# Chave da marca de turno dentro do dicionário da cidade. O jogo já guarda a cidade como
# dicionário, então a marca mora nele e não precisa de campo novo na partida; o valor ausente
# vale zero, que é o mesmo que "esta cidade ainda não revidou nesta partida".
const CAMPO_DO_TURNO_DO_REVIDE := "turno_do_revide"


static func dano_de_ataque(forca_atacante: int, vida_atacante: int, forca_defensor: int) -> int:
	var bruto: float = DANO_BASE * pow(2.0, float(forca_atacante - forca_defensor) / CUSTO_POR_NIVEL) * (0.5 + 0.5 * float(vida_atacante) / float(VIDA_MAX))
	return clampi(int(round(bruto)), DANO_MIN, DANO_MAX)


static func dano_de_retaliacao(forca_defensor: int, vida_defensor: int, forca_atacante: int) -> int:
	return dano_de_ataque(forca_defensor, vida_defensor, forca_atacante)


static func defesa_de_cidade(populacao: int) -> int:
	return 6 + populacao


static func vida_de_cidade(populacao: int) -> int:
	return mini(200 + 50 * populacao, 400)


static func dano_de_cidade(populacao: int) -> int:
	return mini(10 + 2 * populacao, 40)


# Dano do revide: a força da cidade é a defesa que ela já tem, que é 6 mais a população mais o
# campo `defesa` dos edifícios defensivos. É o mesmo número que o ataque de início de turno da
# cidade já usa hoje, então o revide não muda o equilíbrio de uma vez. A fórmula de unidade não
# serve aqui: a vida da cidade (250 a 400) passa de VIDA_MAX e jogaria o fator de vida no teto,
# fazendo cidade pequena tirar 85 de uma unidade de 100. O piso por defesa_de_cidade garante que
# cidade populosa nunca atire menos que a própria base, mesmo que quem chame passe defesa zerada.
static func dano_de_revide(populacao: int, defesa: int) -> int:
	return maxi(defesa_de_cidade(populacao), defesa)


# Revide da cidade quando ela é atacada. Puro: recebe o pedido, devolve o resultado e não toca no
# dicionário recebido. `ataque` traz:
#   populacao        população do centro
#   defesa           o valor de defesa_da_cidade, que já inclui população e edifícios
#   vida_da_cidade   vida atual; zero ou menos é cidade destruída, que não revida
#   turno            turno atual do jogo, obrigatório
#   turno_do_revide  marca guardada na cidade, na chave CAMPO_DO_TURNO_DO_REVIDE; ausente é zero
#   distancia        distância hexagonal entre o centro e o atacante
#   atacante         {"id": int, "vida": int} da unidade que atacou
#   alcance          opcional; o padrão é ALCANCE_DO_REVIDE
# Devolve revida, motivo, dano, alvo, vida_do_alvo, matou e a marca turno_do_revide que quem
# chama grava na cidade. `motivo` é vazio quando a cidade revida. Não exige muralha nem
# guarnição: no Civ V a cidade sempre atira em quem a ataca, e o bônus de edifício entra pelo
# `defesa` que quem chama passa.
static func revide_da_cidade(ataque: Dictionary) -> Dictionary:
	var populacao: int = ataque.get("populacao", 1)
	var defesa: int = ataque.get("defesa", defesa_de_cidade(populacao))
	var vida_da_cidade: int = ataque.get("vida_da_cidade", vida_de_cidade(populacao))
	var turno: int = ataque.get("turno", 0)
	var marca: int = int(ataque.get(CAMPO_DO_TURNO_DO_REVIDE, 0))
	var distancia: int = ataque.get("distancia", 0)
	var alcance: int = ataque.get("alcance", ALCANCE_DO_REVIDE)
	var atacante: Dictionary = ataque.get("atacante", {})
	var alvo: int = int(atacante.get("id", -1))
	var vida_do_alvo: int = int(atacante.get("vida", 0))

	var saida: Dictionary = {
		"revida": false, "motivo": "", "dano": 0, "alvo": -1,
		"vida_do_alvo": -1, "matou": false,
	}
	saida[CAMPO_DO_TURNO_DO_REVIDE] = marca

	# Cidade destruída não revida: quem chegou a zero já perdeu o centro, e golpe depois da
	# queda seria ataque de cidade que não existe mais.
	if vida_da_cidade <= 0:
		saida.motivo = "cidade destruida"
		return saida
	# Um revide por turno por cidade: a marca é o turno do último revide dela. O `>=` em vez de
	# `==` também segura o caso de arquivo salvo com marca à frente do relógio da partida.
	if marca >= turno:
		saida.motivo = "ja revidou neste turno"
		return saida
	if atacante.is_empty() or alvo < 0:
		saida.motivo = "sem atacante"
		return saida
	# Atacante já derrubado não leva segundo golpe: duas cidades podem revidar no mesmo turno,
	# e a segunda não pode matar de novo quem a primeira já derrubou.
	if vida_do_alvo <= 0:
		saida.motivo = "atacante ja esta morto"
		return saida
	# Fora de alcance não é atingido: a artilharia atira de três casas e a cidade só alcança
	# duas. Distância negativa também cai aqui, porque distância desconhecida não é alcance.
	if distancia < 0 or distancia > alcance:
		saida.motivo = "atacante fora de alcance"
		return saida

	var dano: int = dano_de_revide(populacao, defesa)
	saida.revida = true
	saida.dano = dano
	saida.alvo = alvo
	saida.vida_do_alvo = maxi(0, vida_do_alvo - dano)
	saida.matou = int(saida.vida_do_alvo) <= 0
	saida[CAMPO_DO_TURNO_DO_REVIDE] = turno
	return saida


static func resolver(ataque: Dictionary) -> Dictionary:
	var forca_atacante: int = ataque.get("forca_atacante", 0)
	var vida_atacante: int = ataque.get("vida_atacante", VIDA_MAX)
	var forca_defensor: int = ataque.get("forca_defensor", 0)
	var vida_defensor: int = ataque.get("vida_defensor", VIDA_MAX)
	var alcance: int = ataque.get("alcance", 1)
	var alvo_e_cidade: bool = ataque.get("alvo_e_cidade", false)

	var dano_no_defensor: int = dano_de_ataque(forca_atacante, vida_atacante, forca_defensor)
	var defensor_morreu: bool = dano_no_defensor >= vida_defensor
	var dano_no_atacante: int = 0
	if not defensor_morreu and alcance == 1 and not alvo_e_cidade:
		dano_no_atacante = dano_de_retaliacao(forca_defensor, vida_defensor, forca_atacante)
	var atacante_morreu: bool = dano_no_atacante > 0 and dano_no_atacante >= vida_atacante

	return {
		"dano_no_defensor": dano_no_defensor,
		"dano_no_atacante": dano_no_atacante,
		"defensor_morreu": defensor_morreu,
		"atacante_morreu": atacante_morreu,
	}
