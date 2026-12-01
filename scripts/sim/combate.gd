extends RefCounted
# Matemática do combate: funções puras, sem estado, sem arquivo e sem conhecer jogo.gd.
# Contrato: docs/estudio/08-contrato-combate-ia.md, seção 1.
# Carregado por preload: const COMBATE := preload("res://scripts/sim/combate.gd")

const VIDA_MAX := 100
const DANO_BASE := 50.0
const DANO_MIN := 5
const DANO_MAX := 100
const CUSTO_POR_NIVEL := 20.0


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
