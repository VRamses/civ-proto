extends RefCounted
# Camada da doutrina por era: a escolha de uma por era, o teto de 30 por cento e o efeito somado das
# dezesseis doutrinas.
#
# Vive separado de jogo.gd pelo mesmo motivo de maravilhas.gd e politicas.gd: aqui é leitura pura de
# uma tabela, sem dono, sem cidade e sem turno. Os números moram em constantes deste arquivo, e não em
# data/sim/, pela mesma decisão da família B: a nota 84 fechou as dezesseis doutrinas numa tabela só, e
# não há segunda fonte para justificar arquivo de dado.
# Carregado por preload: const DOUTRINAS := preload("res://scripts/sim/doutrinas.gd")
#
# Tabela da nota 84, na ordem das eras e com os ids da era no vocabulário de data/sim/tecnologias.json:
#
# antiga         culto_da_pedra      +1 de produção em cada cidade
# antiga         culto_da_fogueira   +2 de cultura na capital
# classica       legado_do_forum     +10% de cultura
# classica       legado_da_falange   +10% de força na defesa
# medieval       legado_da_guilda    +1 de ouro em cada cidade
# medieval       legado_do_monasterio +1 de ciência em cada cidade
# renascentista  legado_da_academia  +10% de ciência
# renascentista  legado_do_estaleiro +1 de movimento naval e +1 de movimento embarcado
# industrial     legado_da_forja     +10% de produção
# industrial     legado_do_banco     +10% de ouro
# moderna        legado_da_radio     +1 de cultura em cada cidade
# moderna        legado_do_estado_maior +10 de XP inicial em unidade militar
# contemporanea  legado_do_reator    +10% de produção e +1 de felicidade em cada cidade
# contemporanea  legado_da_rede      +10% de ciência
# futuro         legado_da_fusao     +2 de ouro em cada cidade
# futuro         legado_orbital      +10% de ciência e +1 de felicidade na capital
#
# Três decisões que valem escrita, porque a nota deixou as três em aberto:
#
# 1. A doutrina só abre na era dela, e a era é comparada por igualdade. O motivo "exige a era X" é o
#    contrato, e não existe doutrina de era anterior ou posterior aceita por antecipação. A nota diz
#    que a primeira escolha acontece na clássica, mas a tabela tem o par da antiga: decidir QUANDO a
#    era oferece escolha é regra da partida, não deste módulo, então o par da antiga é escolhível na
#    era antiga se a partida chamar.
# 2. As chaves de efeito são as oito de politicas.gd mais as próprias deste módulo, porque a base não
#    tem chave de rendimento por cidade nem de XP. Toda chave plana é efeito por cidade, na capital ou
#    por unidade, e nunca percentual: assim o teto de 30 por cento sabe exatamente quais chaves pegar.
# 3. O teto é por chave de porcentagem e só para cima, aplicado na soma e não na ficha: sete doutrinas
#    de +10% dariam +70% e quebrariam a economia, e a nota fecha o teto em 30 por rendimento. O texto
#    do painel lê a soma já com o teto, então o que o jogador vê é o que a partida aplica.

const ERAS: Array[String] = [
	"antiga", "classica", "medieval", "renascentista",
	"industrial", "moderna", "contemporanea", "futuro",
]

# Nome de tela de cada era, igual ao de scripts/sim/tecnologias.gd, para o motivo do bloqueio e a tela
# não inventarem uma segunda grafia do mesmo vocabulário.
const NOMES_DAS_ERAS := {
	"antiga": "Antiga", "classica": "Clássica", "medieval": "Medieval",
	"renascentista": "Renascentista", "industrial": "Industrial", "moderna": "Moderna",
	"contemporanea": "Contemporânea", "futuro": "Futuro",
}

# Duas por era, como o Humankind oferece dez por era e a nossa escala encolheu para duas.
const POR_ERA := 2

# As sete doutrinas ativas no fim da partida: oito eras, primeira escolha na clássica, uma por era.
const MAXIMAS := 7

# O teto de qualquer rendimento percentual somado pelas doutrinas, da nota 84.
const TETO_DE_EFEITO := 30

# As dezesseis doutrinas na ordem das eras, a primeira de cada era antes da segunda.
const IDS: Array[String] = [
	"culto_da_pedra", "culto_da_fogueira",
	"legado_do_forum", "legado_da_falange",
	"legado_da_guilda", "legado_do_monasterio",
	"legado_da_academia", "legado_do_estaleiro",
	"legado_da_forja", "legado_do_banco",
	"legado_da_radio", "legado_do_estado_maior",
	"legado_do_reator", "legado_da_rede",
	"legado_da_fusao", "legado_orbital",
]

# As chaves de efeito: as oito de politicas.gd, na mesma ordem, mais as próprias deste módulo, que são
# as de rendimento por cidade, na capital, XP e força na defesa. Fechadas de propósito.
const CHAVES: Array[String] = [
	"producao_pct", "ouro_pct", "ciencia_pct", "cultura_pct",
	"felicidade", "comida_pct", "movimento_naval", "custo_de_unidade_pct",
	"producao_por_cidade", "ouro_por_cidade", "ciencia_por_cidade", "cultura_por_cidade",
	"cultura_na_capital", "felicidade_por_cidade", "felicidade_na_capital",
	"forca_defesa_pct", "xp_inicial", "movimento_embarcado",
]

# As chaves que o teto de 30 pega, listadas uma a uma em vez de deduzidas do sufixo: o teto é regra de
# nota, e quem mexer numa chave nova precisa decidir de propósito se ela entra.
const PERCENTUAIS: Array[String] = [
	"producao_pct", "ouro_pct", "ciencia_pct", "cultura_pct",
	"comida_pct", "custo_de_unidade_pct", "forca_defesa_pct",
]

# Nome de cada chave na tela, no singular, para o texto do painel não ter duas grafias.
const NOMES_DAS_CHAVES := {
	"producao_pct": "produção", "ouro_pct": "ouro", "ciencia_pct": "ciência",
	"cultura_pct": "cultura", "felicidade": "felicidade", "comida_pct": "comida",
	"movimento_naval": "movimento naval", "custo_de_unidade_pct": "custo de unidade",
	"producao_por_cidade": "produção em cada cidade", "ouro_por_cidade": "ouro em cada cidade",
	"ciencia_por_cidade": "ciência em cada cidade", "cultura_por_cidade": "cultura em cada cidade",
	"cultura_na_capital": "cultura na capital", "felicidade_por_cidade": "felicidade em cada cidade",
	"felicidade_na_capital": "felicidade na capital", "forca_defesa_pct": "força na defesa",
	"xp_inicial": "XP inicial", "movimento_embarcado": "movimento embarcado",
}

# A tabela: nome, era, prosa do efeito e chaves numéricas, por id, sem número que a nota não tenha.
const TABELA := {
	"culto_da_pedra": {
		"nome": "Culto da Pedra", "era": "antiga",
		"efeito": "+1 de produção em cada cidade", "chaves": {"producao_por_cidade": 1},
	},
	"culto_da_fogueira": {
		"nome": "Culto da Fogueira", "era": "antiga",
		"efeito": "+2 de cultura na capital", "chaves": {"cultura_na_capital": 2},
	},
	"legado_do_forum": {
		"nome": "Legado do Fórum", "era": "classica",
		"efeito": "+10% de cultura", "chaves": {"cultura_pct": 10},
	},
	"legado_da_falange": {
		"nome": "Legado da Falange", "era": "classica",
		"efeito": "+10% de força na defesa", "chaves": {"forca_defesa_pct": 10},
	},
	"legado_da_guilda": {
		"nome": "Legado da Guilda", "era": "medieval",
		"efeito": "+1 de ouro em cada cidade", "chaves": {"ouro_por_cidade": 1},
	},
	"legado_do_monasterio": {
		"nome": "Legado do Monastério", "era": "medieval",
		"efeito": "+1 de ciência em cada cidade", "chaves": {"ciencia_por_cidade": 1},
	},
	"legado_da_academia": {
		"nome": "Legado da Academia", "era": "renascentista",
		"efeito": "+10% de ciência", "chaves": {"ciencia_pct": 10},
	},
	"legado_do_estaleiro": {
		"nome": "Legado do Estaleiro", "era": "renascentista",
		"efeito": "+1 de movimento naval e +1 de movimento embarcado",
		"chaves": {"movimento_naval": 1, "movimento_embarcado": 1},
	},
	"legado_da_forja": {
		"nome": "Legado da Forja", "era": "industrial",
		"efeito": "+10% de produção", "chaves": {"producao_pct": 10},
	},
	"legado_do_banco": {
		"nome": "Legado do Banco", "era": "industrial",
		"efeito": "+10% de ouro", "chaves": {"ouro_pct": 10},
	},
	"legado_da_radio": {
		"nome": "Legado da Rádio", "era": "moderna",
		"efeito": "+1 de cultura em cada cidade", "chaves": {"cultura_por_cidade": 1},
	},
	"legado_do_estado_maior": {
		"nome": "Legado do Estado-Maior", "era": "moderna",
		"efeito": "+10 de XP inicial em unidade militar", "chaves": {"xp_inicial": 10},
	},
	"legado_do_reator": {
		"nome": "Legado do Reator", "era": "contemporanea",
		"efeito": "+10% de produção e +1 de felicidade em cada cidade",
		"chaves": {"producao_pct": 10, "felicidade_por_cidade": 1},
	},
	"legado_da_rede": {
		"nome": "Legado da Rede", "era": "contemporanea",
		"efeito": "+10% de ciência", "chaves": {"ciencia_pct": 10},
	},
	"legado_da_fusao": {
		"nome": "Legado da Fusão", "era": "futuro",
		"efeito": "+2 de ouro em cada cidade", "chaves": {"ouro_por_cidade": 2},
	},
	"legado_orbital": {
		"nome": "Legado Orbital", "era": "futuro",
		"efeito": "+10% de ciência e +1 de felicidade na capital",
		"chaves": {"ciencia_pct": 10, "felicidade_na_capital": 1},
	},
}


# A ficha da doutrina, com cópia das chaves: a tabela é constante do módulo e quem chama não pode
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
		"era": String(linha.get("era", "")),
		"efeito": String(linha.get("efeito", "")),
		"chaves": chaves.duplicate(true),
	}


# O nome de tela da doutrina, que é o que o painel escreve no cartão da era.
static func nome(id: String) -> String:
	return String(ficha(id).get("nome", id))


# A era da doutrina, vazia quando o id não existe: é a chave da comparação de `bloqueio`.
static func era_de(id: String) -> String:
	var chave := id.strip_edges()
	if not TABELA.has(chave):
		return ""
	var linha: Dictionary = TABELA[chave]
	return String(linha.get("era", ""))


# Nome de tela da era, com o mesmo vocabulário de tecnologias.gd, para o motivo do bloqueio sair em
# português acentuado e não em id de dado.
static func nome_da_era(era: String) -> String:
	var chave := era.strip_edges()
	if chave.is_empty():
		return ""
	if NOMES_DAS_ERAS.has(chave):
		return String(NOMES_DAS_ERAS[chave])
	return chave.capitalize()


# As doutrinas de uma era, na ordem da era no arquivo, e vazio para era que não existe.
static func da_era(era: String) -> Array[String]:
	var saida: Array[String] = []
	var alvo := era.strip_edges()
	for bruto in IDS:
		var id := String(bruto)
		if era_de(id) == alvo:
			saida.append(id)
	return saida


# Quantas doutrinas da lista já foram escolhidas, contadas sem repetir: a mesma doutrina duas vezes na
# lista não pode chegar a sete e travar a partida.
static func quantas_escolhidas(escolhidas: Array) -> int:
	var vistas := {}
	for bruto in escolhidas:
		var id := str(bruto)
		if TABELA.has(id):
			vistas[id] = true
	return vistas.size()


# O motivo do bloqueio, vazio quando pode escolher. A era vem antes do teto para o jogador que ainda
# está na era errada ler o motivo que ele pode resolver agora.
static func bloqueio(id: String, era_atual: String, escolhidas: Array) -> String:
	var f := ficha(id)
	if f.is_empty():
		return "doutrina que nao existe"
	if escolhidas.has(id.strip_edges()):
		return "ja escolhida"
	var era := String(f.get("era", ""))
	if era != era_atual.strip_edges():
		return "exige a era " + nome_da_era(era)
	if quantas_escolhidas(escolhidas) >= MAXIMAS:
		return "as sete ja foram escolhidas"
	return ""


# A pergunta do painel: pode escolher agora? É o mesmo caminho de `bloqueio`, para a tela e a regra não
# divergirem.
static func pode_escolher(id: String, era_atual: String, escolhidas: Array) -> bool:
	return bloqueio(id, era_atual, escolhidas).is_empty()


# A soma das chaves das doutrinas escolhidas, sempre com todas as chaves presentes e com o teto de 30
# por cento aplicado por chave de porcentagem. Id desconhecido é ignorado, e id repetido conta duas
# vezes, porque somar é somar.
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
	for bruto in PERCENTUAIS:
		var chave := String(bruto)
		saida[chave] = mini(int(saida[chave]), TETO_DE_EFEITO)
	return saida


# O efeito somado em texto curto, para o painel, já com o teto de 30 e com o sinal certo. Doutrina de
# chaves vazias não existe nesta tabela, e escolhida vazia devolve vazio.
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
