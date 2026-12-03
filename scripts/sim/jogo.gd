extends RefCounted
# Estado do jogo, sem nó, sem malha e sem interface.
# Tudo entra por comando e sai por estado: mesma semente e mesmos comandos produzem a mesma assinatura.
# A view (main.gd) lê este objeto e desenha; ela não guarda verdade nenhuma.

const MAPA := preload("res://scripts/sim/mapa.gd")
const COMBATE := preload("res://scripts/sim/combate.gd")
const TERRITORIO := preload("res://scripts/sim/territorio.gd")
const IA_RIVAL := preload("res://scripts/sim/ia_rival.gd")
const VITORIA := preload("res://scripts/sim/vitoria.gd")
const DIPLOMACIA := preload("res://scripts/sim/diplomacia.gd")
const VISAO := preload("res://scripts/sim/visao.gd")
const ARQUIVO_TECNOLOGIAS := "res://data/sim/tecnologias.json"
const ARQUIVO_UNIDADES := "res://data/sim/unidades.json"
const ARQUIVO_EDIFICIOS := "res://data/sim/edificios.json"
const ARQUIVO_LIDERES := "res://data/sim/lideres.json"

# A interface joga pelo jogador 0; o rival (jogador 1) recebe ordens da IA no fim do turno.
const DONO_DA_VEZ := 0
const DONO_RIVAL := 1

const OURO_BASE := 2
const CIENCIA_BASE := 2
const CULTURA_BASE := 1
const MOVIMENTOS_PADRAO := 2
const CUSTO_CRESCIMENTO_BASE := 10
const CUSTO_CRESCIMENTO_PASSO := 6
const CURA_POR_TURNO := 5
const TURNO_LIMITE := 300
# A defesa do edifício saiu do código na fase 11: Muralha e Quartel declaram `defesa` no
# dado, que é o campo que faltava no esquema. Ver docs/estudio/24-contrato-fase-11.md.
#
# Manutenção de ouro: duas unidades por cidade não custam nada e o que passa disso custa
# um de ouro cada. A isenção é metade do teto de quatro por cidade, e é isso que faz a
# conta fechar: exército cheio custa dois por cidade, que é o que a cidade rende quando a
# população passa de vinte. Medido em 02/12/2026, três sementes: turno 60 com 19 unidades
# em 5 cidades dá manutenção 9 contra 10 de ouro bruto, e turno 120 dá 10 contra 22.
const ISENCAO_POR_CIDADE := 2
# Felicidade local: a cidade começa com dois, o edifício soma e a população divide. Com
# população 10 e nenhum edifício a cidade fica infeliz, que é a pressão para construir
# Monumento, Templo, Teatro, Aqueduto ou Catedral.
const FELICIDADE_BASE := 2
const FELICIDADE_POR_POPULACAO := 3
const MULTIPLICADOR_CONTENTE := 1.25
const MULTIPLICADOR_INFELIZ := 0.75

const NOMES := [
	"Roma", "Ur", "Atenas", "Tebas", "Cartago", "Mênfis",
	"Babilônia", "Nínive", "Esparta", "Corinto", "Tiro", "Susa",
]

var mapa
var semente := 0
var turno := 1
var jogadores := []
var unidades := []
var cidades := []
var pesquisa := {}
var tecnologias := {}
var catalogo_unidades := {}
var catalogo_edificios := {}
var lideres := {}
# Um líder por partida, sorteado da semente, e o diário da relação com ele.
var lider_atual := ""
var relacao := {}
var eventos := []
var _proximo_id := 1

# Névoa de guerra do jogador, e só dele. O rival continua jogando com o retrato
# inteiro: dar visão limitada a ele mudaria o balanceamento medido em
# docs/estudio/21-relatorio-balance.md, e essa conta não é desta fase. A divergência
# está registrada na seção 6 do docs/estudio/28-contrato-fase-15.md.
# Chave dos dois dicionários é Vector2i da casa, valor é true. O visível é recalculado
# a cada mudança de peça; o explorado só cresce e é o que vai para o arquivo salvo.
var visivel_do_jogador := {}
var explorado_do_jogador := {}

# Alavancas do balance, medidas antes de fixar. O padrão é o que vale no jogo; a
# ferramenta de diagnóstico sobrescreve antes de `iniciar` e compara configurações.
# Teto zero desliga o teto, meta zero usa o tamanho da árvore de tecnologia.
#
# O padrão saiu da bateria de 20 sementes de docs/estudio/23-contrato-fase-10.md:
# sem teto o jogador terminava com até 185 unidades e a leva levava 840 s de máquina;
# com quatro por cidade ficam 12 a 20 unidades e 258 s, e com o multiplicador de ciência
# junto a leva fecha em 169 s. Teto por população fica em zero porque nunca mordeu:
# medido, a razão unidade por habitante não passou de 1,23, e o teto de 2 ou de 4 por
# habitante deu o mesmo resultado do jogo sem teto.
var teto_por_populacao := 0
var teto_por_cidade := 4
# A meta de 30 tecnologias nunca fechava: a cultura fechava primeiro, e o jogador
# terminava entre 10 e 13 tecnologias. Com 14 a corrida de ciência existe de fato.
var meta_de_ciencia := 14
# Sem o multiplicador a meta de 14 continua morta, porque a cultura fecha antes.
# Com x2 a ciência vence quase sempre e a cultura morre. Medido, x1.5 deixa as duas
# rotas vivas: 16 vitórias por ciência e 4 por cultura na leva do padrão.
var multiplicador_de_ciencia := 1.5
# Dois lados sem cidade e sem colono não têm como voltar ao jogo; fechar na hora
# evita arrastar até o limite de 300 turnos, que era o que acontecia.
var fim_imediato_por_legado := true


# ------------------------------------------------------------------ ciclo de vida

func iniciar(semente_nova: int, largura := 34, altura := 24) -> bool:
	if not _carregar_catalogos():
		return false
	semente = semente_nova
	turno = 1
	jogadores.clear()
	unidades.clear()
	cidades.clear()
	pesquisa.clear()
	eventos.clear()
	_proximo_id = 1
	visivel_do_jogador = {}
	explorado_do_jogador = {}

	mapa = MAPA.new()
	mapa.gerar(semente, largura, altura)

	jogadores = [
		{"id": 0, "nome": "Jogador", "cor": "verde", "ouro": 20, "ciencia": CIENCIA_BASE, "cultura": CULTURA_BASE, "cultura_total": CULTURA_BASE},
		{"id": 1, "nome": "Rival", "cor": "vermelho", "ouro": 20, "ciencia": CIENCIA_BASE, "cultura": CULTURA_BASE, "cultura_total": CULTURA_BASE},
	]
	for j in jogadores:
		pesquisa[j.id] = {"atual": "", "acumulado": 0, "concluidas": []}

	# O rival desta partida tem nome, título e perfil: a semente decide qual dos oito.
	_escolher_lider()
	relacao = DIPLOMACIA.nova_relacao(lider_atual, turno) if lider_atual != "" else {}
	if not lider_atual == "":
		var perfil := lider()
		_avisar("diplomacia", "O rival é %s, %s." % [
			String(perfil.get("nome", "um líder")), String(perfil.get("titulo", "sem título"))])

	var inicios := _inicios()
	for i in range(inicios.size()):
		var p: Vector2i = inicios[i]
		_criar_unidade(i, "colono", p, 2)
		# Guerreiro em casa vizinha livre: duas unidades no mesmo tile fazem o de baixo
		# ficar inalcançável pelo clique e imune a ataque, porque a busca acha só a primeira.
		var vizinha: Array = _tile_livre_proximo(p)
		var casa_guerreiro: Vector2i = vizinha[0] if not vizinha.is_empty() else p
		_criar_unidade(i, "guerreiro", casa_guerreiro, 2)
		_escolher_pesquisa(i, _melhor_pesquisa(i))
	_avisar("inicio", "Você começa com um colono e um guerreiro.")
	# A partida nasce com a névoa fechada fora do alcance das duas peças iniciais.
	_recalcular_visao()
	return true


func _inicios() -> Array:
	var livres: Array = mapa.terrenos_passaveis()
	if livres.size() < 2:
		return []
	var c := Vector2(0.5, 0.5)
	var alvos := [c, Vector2(0.88, 0.72)]
	var saida := []
	for alvo: Vector2 in alvos:
		var melhor: Vector2i = livres[0]
		var melhor_dist := 99999.0
		for p in livres:
			var d := (Vector2(float(p.x) / float(mapa.largura), float(p.y) / float(mapa.altura)) - alvo).length()
			if d < melhor_dist - 0.0001:
				melhor_dist = d
				melhor = p
		if saida.has(melhor):
			melhor = livres[livres.size() - 1]
		saida.append(melhor)
	return saida


func _criar_unidade(dono: int, tipo: String, p: Vector2i, movimentos: int) -> int:
	var id := _proximo_id
	_proximo_id += 1
	var dados: Dictionary = catalogo_unidades.get(tipo, {})
	unidades.append({
		"id": id, "dono": dono, "tipo": tipo, "tile": p,
		"movimentos": movimentos, "movimentos_max": movimentos,
		"vida": COMBATE.VIDA_MAX,
		"forca": int(dados.get("forca", 0)),
		"alcance": int(dados.get("alcance", 1)),
	})
	# Peça nova é origem de visão nova. A recusa de ataque por falta de vista depende
	# disso: unidade criada de fora do turno (produção, cenário de prova, unidade inicial)
	# precisa entrar na conta na hora, e não só no fim do turno.
	_recalcular_visao()
	return id


# ------------------------------------------------------------------ consultas

func jogador(id: int) -> Dictionary:
	for j in jogadores:
		if int(j.id) == id:
			return j
	return {}


func unidade_por_id(id: int) -> Dictionary:
	for u in unidades:
		if int(u.id) == id:
			return u
	return {}


func cidade_por_id(id: int) -> Dictionary:
	for c in cidades:
		if int(c.id) == id:
			return c
	return {}


func unidade_no_tile(p: Vector2i) -> Dictionary:
	for u in unidades:
		if u.tile == p:
			return u
	return {}


func cidade_no_tile(p: Vector2i) -> Dictionary:
	for c in cidades:
		if c.tile == p:
			return c
	return {}


func rendimento(dono: int) -> Dictionary:
	var r := {"ouro": OURO_BASE, "ciencia": CIENCIA_BASE, "cultura": CULTURA_BASE, "producao": 0}
	for c in cidades:
		if int(c.dono) != dono:
			continue
		var casas := _rendimento_das_casas(c)
		# Piso de 1 por cidade em cada moeda. A tabela de terreno só dá ouro em água e não dá
		# ciência em terreno nenhum, então sem o piso cidade de interior pararia a pesquisa.
		r.ouro += maxi(1, int(casas.ouro))
		r.ciencia += maxi(1, int(casas.ciencia))
		r.cultura += maxi(1, int(casas.cultura))
		r.producao += maxi(1, int(casas.producao))
		# Edifício que rende ouro, ciência ou cultura muda a barra de cima no turno
		# seguinte. Sem isto o painel vende Monumento e Biblioteca sem efeito nenhum.
		for ed_id in c.get("edificios", []):
			var ed := String(ed_id)
			r.ouro += _rendimento_do_edificio(ed, "ouro")
			r.ciencia += _rendimento_do_edificio(ed, "ciencia")
			r.cultura += _rendimento_do_edificio(ed, "cultura")
	if multiplicador_de_ciencia > 1.0:
		# Alavanca de diagnóstico: a ciência do turno vale mais, e o painel de cima lê o
		# mesmo número, então barra e pesquisa não divergem.
		r.ciencia = roundi(float(r.ciencia) * multiplicador_de_ciencia)
	return r


# ------------------------------------------------------------------ ouro e manutenção

# O que o império paga por turno. Duas unidades por cidade não custam nada, para a guarnição
# não virar dívida antes de a cidade render, e o que passa disso custa um de ouro cada. O
# edifício cobra o campo `manutencao` do dado, que hoje só morde acima de 100 de custo.
func manutencao_de_unidades(dono: int) -> int:
	var quantas := 0
	for c in cidades:
		if int(c.dono) == dono:
			quantas += 1
	# Soma o campo `manutencao` da unidade, que hoje é zero para civil e um para militar e
	# naval. A soma existe para a unidade cara poder custar dois no futuro sem mexer na regra.
	var pagas := 0
	for u in unidades:
		if int(u.dono) != dono:
			continue
		pagas += int(catalogo_unidades.get(String(u.tipo), {}).get("manutencao", 0))
	# O piso de uma cidade vale mesmo antes de fundar a primeira: no começo da partida a
	# unidade inicial não pode nascer devendo ouro.
	var isentos := ISENCAO_POR_CIDADE * maxi(1, quantas)
	return maxi(0, pagas - isentos)


func manutencao_de_edificios(dono: int) -> int:
	var total := 0
	for c in cidades:
		if int(c.dono) != dono:
			continue
		for ed_id in c.get("edificios", []):
			var ed: Dictionary = catalogo_edificios.get(String(ed_id), {})
			total += int(ed.get("manutencao", 0))
	return total


func manutencao_do_dono(dono: int) -> int:
	return manutencao_de_unidades(dono) + manutencao_de_edificios(dono)


func saldo_de_ouro(dono: int) -> int:
	return int(rendimento(dono).ouro) - manutencao_do_dono(dono)


# Dívida é derivada, não guardada: o retrato salvo não ganha campo novo e a conta sempre
# fecha com o estado do turno. É o que falta para a manutenção caber no ouro bruto.
func divida_do_dono(dono: int) -> int:
	return maxi(0, manutencao_do_dono(dono) - int(rendimento(dono).ouro))


# ------------------------------------------------------------------ território

# O que as casas trabalhadas por esta cidade rendem. A conta mora no módulo puro
# scripts/sim/territorio.gd: aqui só entra o estado da cidade (centro, raio, população).
func _rendimento_das_casas(c: Dictionary) -> Dictionary:
	var centro: Vector2i = c.tile
	return TERRITORIO.rendimento_da_cidade(
		mapa, centro, int(c.get("raio", TERRITORIO.RAIO_INICIAL)), int(c.get("populacao", 1))
	)


# Rendimento das casas de uma cidade, para o painel da casa e para as provas.
func rendimento_da_cidade(cidade_id: int) -> Dictionary:
	var vazio := {"comida": 0, "producao": 0, "ouro": 0, "ciencia": 0, "cultura": 0}
	var c := cidade_por_id(cidade_id)
	if c.is_empty():
		return vazio
	return _rendimento_das_casas(c)


func comida_da_cidade(cidade_id: int) -> int:
	var c := cidade_por_id(cidade_id)
	if c.is_empty():
		return 0
	# Sem piso, cidade cercada de montanha e colina nunca cresce.
	return maxi(1, int(_rendimento_das_casas(c).comida))


func cidade_do_tile(p: Vector2i) -> int:
	# Casa pertence a no máximo uma cidade. A varredura é curta: são poucas cidades.
	for c in cidades:
		for casa_bruta in c.get("tiles", []):
			var casa: Vector2i = casa_bruta
			if casa == p:
				return int(c.id)
	return -1


func dono_do_tile(p: Vector2i) -> int:
	var cidade_id := cidade_do_tile(p)
	if cidade_id < 0:
		return -1
	var c := cidade_por_id(cidade_id)
	if c.is_empty():
		return -1
	return int(c.dono)


func tiles_da_cidade(cidade_id: int) -> Array:
	var c := cidade_por_id(cidade_id)
	if c.is_empty():
		return []
	return c.get("tiles", []).duplicate()


func preco_do_tile(cidade_id: int) -> int:
	var c := cidade_por_id(cidade_id)
	if c.is_empty():
		return 0
	return TERRITORIO.custo_de_compra_de_tile(c.get("tiles", []).size())


# Cultura que falta para a próxima expansão automática desta cidade.
func cultura_para_expandir(cidade_id: int) -> int:
	var c := cidade_por_id(cidade_id)
	if c.is_empty():
		return 0
	return TERRITORIO.custo_de_expansao_de_cultura(c.get("tiles", []).size())


# Casas livres encostadas no território da cidade, em ordem determinística.
func _casas_livres_vizinhas(c: Dictionary) -> Array:
	var minhas := {}
	for casa_bruta in c.get("tiles", []):
		var casa: Vector2i = casa_bruta
		minhas[casa] = true
	var candidatas := {}
	for casa_bruta in c.get("tiles", []):
		var casa: Vector2i = casa_bruta
		for vizinha_bruta in mapa.vizinhos(casa):
			var vizinha: Vector2i = vizinha_bruta
			if minhas.has(vizinha) or candidatas.has(vizinha):
				continue
			if cidade_do_tile(vizinha) >= 0:
				continue
			candidatas[vizinha] = true
	var saida := candidatas.keys()
	saida.sort_custom(func(a, b): return a.y < b.y or (a.y == b.y and a.x < b.x))
	return saida


# A melhor casa livre para a cidade anexar, com o mesmo desempate do módulo puro.
func _melhor_casa_livre(c: Dictionary) -> Vector2i:
	var melhor := Vector2i(-1, -1)
	var melhor_valor := {}
	for casa_bruta in _casas_livres_vizinhas(c):
		var casa: Vector2i = casa_bruta
		var valor: Dictionary = TERRITORIO.rendimento_do_tile(String(mapa.tipo(casa)))
		if melhor_valor.is_empty() or _melhor_que_o_tile(valor, melhor_valor):
			melhor = casa
			melhor_valor = valor
	return melhor


func _melhor_que_o_tile(a: Dictionary, b: Dictionary) -> bool:
	for chave: String in TERRITORIO.CHAVES:
		var valor_a := int(a.get(chave, 0))
		var valor_b := int(b.get(chave, 0))
		if valor_a != valor_b:
			return valor_a > valor_b
	return false


func _anexar_casa(c: Dictionary, p: Vector2i) -> void:
	var casas: Array = c.get("tiles", [])
	casas.append(p)
	c.tiles = casas
	var dist := _distancia_hex(c.tile, p)
	c.raio = maxi(int(c.get("raio", TERRITORIO.RAIO_INICIAL)), dist)


# Expansão automática por cultura: uma casa por turno por cidade, e só quando a cultura
# do dono cobre o custo. Devolve os avisos, no mesmo formato do resto do turno.
func expandir_fronteiras(dono: int) -> Array:
	var avisos := []
	var j := jogador(dono)
	if j.is_empty():
		return avisos
	for c in cidades:
		if int(c.dono) != dono:
			continue
		var custo := cultura_para_expandir(int(c.id))
		if int(j.cultura) < custo:
			continue
		var alvo := _melhor_casa_livre(c)
		if alvo.x < 0:
			continue
		_anexar_casa(c, alvo)
		j.cultura = int(j.cultura) - custo
		c.cultura_gasta = int(c.get("cultura_gasta", 0)) + custo
		_avisar("fronteira", "A fronteira de %s cresceu." % String(c.nome))
		avisos.append("fronteira")
	return avisos


func _comando_comprar_tile(comando: Dictionary) -> Dictionary:
	var c := cidade_por_id(int(comando.get("cidade", -1)))
	if c.is_empty():
		return _falha("cidade inexistente")
	var dono := int(c.dono)
	if dono != int(comando.get("jogador", DONO_DA_VEZ)):
		return _falha("cidade de outro jogador")
	var p := _ponto(comando.get("alvo", null))
	if not mapa.existe(p):
		return _falha("casa fora do mapa")
	if cidade_do_tile(p) >= 0:
		return _falha("casa já tem dono")
	var livres := _casas_livres_vizinhas(c)
	if not livres.has(p):
		return _falha("casa não encosta no território")
	var preco := preco_do_tile(int(c.id))
	var j := jogador(dono)
	if int(j.get("ouro", 0)) < preco:
		return _falha("ouro insuficiente")
	j.ouro = int(j.ouro) - preco
	_anexar_casa(c, p)
	_avisar("fronteira", "%s comprou uma casa por %d de ouro." % [String(c.nome), preco])
	# Casa comprada é casa do jogador: entra em visão na hora, sem esperar o turno virar.
	_recalcular_visao()
	return {"ok": true, "motivo": "", "eventos": ["fronteira"]}


# Cidade do dono que encosta nesta casa livre, ou -1 quando nenhuma encosta.
func _cidade_compradora(p: Vector2i, dono: int) -> int:
	for c in cidades:
		if int(c.dono) != dono:
			continue
		var casas: Array = c.get("tiles", [])
		for vizinha_bruta in mapa.vizinhos(p):
			var vizinha: Vector2i = vizinha_bruta
			if casas.has(vizinha):
				return int(c.id)
	return -1


# Tudo o que o painel da casa desenha, já calculado: terreno, rendimento da casa, dono,
# preço da compra e motivo quando a compra não passa. A view não decide nada.
func dados_da_casa(p: Vector2i, dono_da_vez := DONO_DA_VEZ) -> Dictionary:
	var dados := {
		"alvo": p, "existe": false, "terreno": "",
		"rendimento": TERRITORIO.rendimento_do_tile(""),
		"dono": -1, "dono_nome": "", "cidade": -1, "cidade_nome": "",
		"pode_comprar": false, "preco": 0, "motivo": "",
	}
	if not mapa.existe(p):
		dados.motivo = "Fora do mapa."
		return dados
	dados.existe = true
	dados.terreno = String(mapa.tipo(p))
	dados.rendimento = TERRITORIO.rendimento_do_tile(String(dados.terreno))
	var cidade_id := cidade_do_tile(p)
	if cidade_id >= 0:
		var c := cidade_por_id(cidade_id)
		dados.cidade = cidade_id
		dados.cidade_nome = String(c.nome)
		dados.dono = int(c.dono)
		dados.dono_nome = String(jogador(int(c.dono)).get("nome", ""))
		dados.motivo = "A casa já pertence a %s." % String(c.nome)
		return dados
	var compradora := _cidade_compradora(p, dono_da_vez)
	if compradora < 0:
		dados.motivo = "Nenhuma cidade sua encosta nesta casa."
		return dados
	var cidade := cidade_por_id(compradora)
	dados.cidade = compradora
	dados.cidade_nome = String(cidade.nome)
	dados.preco = preco_do_tile(compradora)
	var ouro := int(jogador(dono_da_vez).get("ouro", 0))
	dados.pode_comprar = ouro >= int(dados.preco)
	if not bool(dados.pode_comprar):
		dados.motivo = "Falta ouro: %d de %d." % [ouro, int(dados.preco)]
	return dados



# Muralha e Quartel não rendem por turno, defendem, e o número vem do dado desde a fase 11:
# o campo `defesa` do edifício. Enquanto ele não existia no esquema, a conta morava aqui.
func defesa_da_cidade(cidade_id: int) -> int:
	var c := cidade_por_id(cidade_id)
	if c.is_empty():
		return 0
	return _defesa_do_alvo(c)


func _defesa_do_alvo(c: Dictionary) -> int:
	var total: int = COMBATE.defesa_de_cidade(int(c.get("populacao", 1)))
	for ed_id in c.get("edificios", []):
		var ed: Dictionary = catalogo_edificios.get(String(ed_id), {})
		total += int(ed.get("defesa", 0))
	return total


func producao_turno(cidade_id: int) -> int:
	# Produção que a cidade entrega por turno: as casas trabalhadas mais o que os edifícios
	# rendem. O piso de 1 evita cidade em água parar a fila para sempre.
	var c := cidade_por_id(cidade_id)
	if c.is_empty():
		return 0
	var total := maxi(1, int(_rendimento_das_casas(c).producao))
	for ed_id in c.get("edificios", []):
		total += _rendimento_do_edificio(String(ed_id), "producao")
	return total


func _rendimento_do_edificio(ed_id: String, chave: String) -> int:
	var e: Dictionary = catalogo_edificios.get(ed_id, {})
	if e.is_empty():
		return 0
	var rend: Dictionary = e.get("rendimento", {})
	return int(rend.get(chave, 0))


# ------------------------------------------------------------------ felicidade

# Felicidade é da cidade, não do império. Começa em dois, o edifício de cultura e de fé soma
# e cada três de população tira um. Com população 10 e nenhum edifício a cidade fica infeliz:
# é a pressão que dá função a Monumento, Templo, Teatro, Aqueduto e Catedral.
func felicidade_da_cidade(cidade_id: int) -> int:
	var partes := _partes_da_felicidade(cidade_id)
	return int(partes.base) + int(partes.edificios) + int(partes.populacao)


func _partes_da_felicidade(cidade_id: int) -> Dictionary:
	var c := cidade_por_id(cidade_id)
	if c.is_empty():
		return {"base": 0, "edificios": 0, "populacao": 0}
	var edificios := 0
	for ed_id in c.get("edificios", []):
		edificios += _rendimento_do_edificio(String(ed_id), "felicidade")
	var populacao := -int(int(c.get("populacao", 1)) / FELICIDADE_POR_POPULACAO)
	return {"base": FELICIDADE_BASE, "edificios": edificios, "populacao": populacao}


func faixa_da_felicidade(cidade_id: int) -> String:
	var valor := felicidade_da_cidade(cidade_id)
	if valor >= 4:
		return "contente"
	if valor >= 1:
		return "neutra"
	return "infeliz"


# O multiplicador vale só para a produção. Ciência, cultura e ouro ficam de fora de propósito:
# a meta de 14 e o placar de 900 da cultura foram medidos sem felicidade na fase 10, e o ouro
# já é governado pela manutenção, para as duas alavancas não se atropelarem.
func multiplicador_da_felicidade(cidade_id: int) -> float:
	match faixa_da_felicidade(cidade_id):
		"contente":
			return MULTIPLICADOR_CONTENTE
		"infeliz":
			return MULTIPLICADOR_INFELIZ
	return 1.0


# Produção que o turno entrega de verdade: a base passa pela felicidade e, quando o dono está
# em dívida, cai pela metade. É o número que a fila da cidade acumula e que o painel mostra.
func producao_efetiva(cidade_id: int) -> int:
	var base := producao_turno(cidade_id)
	var c := cidade_por_id(cidade_id)
	if c.is_empty():
		return base
	var valor := roundi(float(base) * multiplicador_da_felicidade(cidade_id))
	if divida_do_dono(int(c.dono)) > 0:
		valor = maxi(1, roundi(float(valor) / 2.0))
	return valor


func opcoes_producao(dono: int) -> Array:
	# O que o dono pode enfileirar, com o bloqueio olhando os edifícios de todas as cidades dele.
	var construidos := {}
	for c in cidades:
		if int(c.dono) != dono:
			continue
		for ed_id in c.get("edificios", []):
			construidos[String(ed_id)] = true
	return _opcoes_producao_com(construidos)


func opcoes_da_cidade(cidade_id: int) -> Array:
	# Mesma lista, mas o bloqueio olha só os edifícios desta cidade.
	var c := cidade_por_id(cidade_id)
	if c.is_empty():
		return []
	var construidos := {}
	for ed_id in c.get("edificios", []):
		construidos[String(ed_id)] = true
	return _opcoes_producao_com(construidos)


func _opcoes_producao_com(construidos: Dictionary) -> Array:
	var saida := []
	for chave in catalogo_unidades.keys():
		var u: Dictionary = catalogo_unidades[chave]
		saida.append({
			"id": String(u.id), "nome": String(u.nome), "tipo": "unidade",
			"custo": int(u.custo), "bloqueio": "",
		})
	for chave in catalogo_edificios.keys():
		var e: Dictionary = catalogo_edificios[chave]
		var bloqueio := ""
		if construidos.has(String(e.id)):
			bloqueio = "Ja construido"
		saida.append({
			"id": String(e.id), "nome": String(e.nome), "tipo": "edificio",
			"custo": int(e.custo), "bloqueio": bloqueio,
			# A IA escolhe o edifício pela felicidade e pela defesa, então as duas vêm na
			# lista em vez de ela ter de conhecer o catálogo.
			"felicidade": _rendimento_do_edificio(String(e.id), "felicidade"),
			"defesa": int(e.get("defesa", 0)),
		})
	saida.sort_custom(func(a, b):
		if int(a.custo) == int(b.custo):
			return String(a.id) < String(b.id)
		return int(a.custo) < int(b.custo)
	)
	return saida


func cidade_detalhe(cidade_id: int) -> Dictionary:
	# Tudo o que o painel da cidade desenha, já calculado pela simulação.
	var c := cidade_por_id(cidade_id)
	if c.is_empty():
		return {}
	var producao_base := producao_turno(cidade_id)
	var producao := producao_efetiva(cidade_id)
	var fila := String(c.get("fila", ""))
	var progresso := int(c.get("progresso", 0))
	var custo := 0
	var restantes := 0
	if fila != "":
		var item := _item_do_catalogo(fila)
		if not item.is_empty():
			custo = int(item.custo)
			restantes = ceili(float(custo - progresso) / float(maxi(producao, 1)))
	var felicidade := _partes_da_felicidade(cidade_id)
	return {
		"id": int(c.id), "nome": String(c.nome), "dono": int(c.dono),
		"pop": int(c.populacao), "tile": c.tile, "producao": producao,
		"producao_base": producao_base,
		"fila": fila, "progresso": progresso, "custo": custo,
		"turnos_restantes": restantes, "opcoes": opcoes_da_cidade(cidade_id),
		"travada": bool(c.get("travada", false)),
		"motivo_travada": _texto_da_travada(c),
		# Felicidade da cidade e a conta aberta que o painel mostra, parcela por parcela.
		"felicidade": felicidade_da_cidade(cidade_id),
		"faixa_felicidade": faixa_da_felicidade(cidade_id),
		"multiplicador_producao": multiplicador_da_felicidade(cidade_id),
		"felicidade_base": int(felicidade.base),
		"felicidade_edificios": int(felicidade.edificios),
		"felicidade_populacao": int(felicidade.populacao),
		# Ouro: quanto esta cidade paga e quanto falta para a manutenção do dono caber.
		"manutencao": manutencao_de_edificios(int(c.dono)),
		"divida": divida_do_dono(int(c.dono)),
		# Território: o painel mostra de quantas casas a cidade vive e o que elas rendem.
		"tiles": c.get("tiles", []).size(), "raio": int(c.get("raio", TERRITORIO.RAIO_INICIAL)),
		"rendimento": rendimento_da_cidade(cidade_id),
		"comida": int(c.comida), "comida_por_turno": comida_da_cidade(cidade_id),
		"preco_tile": preco_do_tile(cidade_id), "cultura_expandir": cultura_para_expandir(cidade_id),
	}


func custo_pesquisa(tec_id: String) -> int:
	var t: Dictionary = tecnologias.get(tec_id, {})
	return int(t.get("custo", 0))


func tecnologias_concluidas(dono: int) -> Array:
	return pesquisa.get(dono, {}).get("concluidas", [])


func disponiveis(dono: int) -> Array:
	var prontas: Array = tecnologias_concluidas(dono)
	var saida := []
	for tec_id in tecnologias.keys():
		if prontas.has(tec_id):
			continue
		var ok := true
		for req in tecnologias[tec_id].get("requer", []):
			if not prontas.has(req):
				ok = false
				break
		if ok:
			saida.append(tec_id)
	saida.sort()
	return saida


func estado_pesquisa(dono: int) -> Dictionary:
	return pesquisa.get(dono, {})


# ------------------------------------------------------------------ comandos

func executar(comando: Dictionary) -> Dictionary:
	var tipo := String(comando.get("tipo", ""))
	match tipo:
		"mover":
			return _comando_mover(comando)
		"fundar":
			return _comando_fundar(comando)
		"pesquisar":
			return _comando_pesquisar(comando)
		"produzir":
			return _comando_produzir(comando)
		"cancelar":
			return _comando_cancelar(comando)
		"atacar":
			return _comando_atacar(comando)
		"comprar_tile":
			return _comando_comprar_tile(comando)
		"diplomacia":
			return _comando_diplomacia(comando)
		"turno":
			return avancar_turno()
		_:
			return {"ok": false, "motivo": "comando desconhecido: " + tipo, "eventos": []}


func _ponto(v) -> Vector2i:
	if v is Vector2i:
		return v
	if v is Array and v.size() == 2:
		return Vector2i(int(v[0]), int(v[1]))
	if v is Vector2:
		return Vector2i(int(v.x), int(v.y))
	return Vector2i(-9999, -9999)


func caminho(origem: Vector2i, destino: Vector2i, alcance: int) -> Array:
	return _caminho(origem, destino, alcance)


func _comando_mover(comando: Dictionary) -> Dictionary:
	var u := unidade_por_id(int(comando.get("unidade", -1)))
	if u.is_empty():
		return _falha("unidade inexistente")
	if int(u.dono) != int(comando.get("jogador", DONO_DA_VEZ)):
		return _falha("unidade de outro jogador")
	var destino := _ponto(comando.get("destino", null))
	if not mapa.existe(destino) or not mapa.passavel(destino):
		return _falha("destino inválido")
	if destino == u.tile:
		return _falha("destino igual à origem")
	var ocupante: Dictionary = unidade_no_tile(destino)
	if not ocupante.is_empty() and int(ocupante.id) != int(u.id):
		return _falha("casa ocupada")
	if not cidade_no_tile(destino).is_empty():
		var c: Dictionary = cidade_no_tile(destino)
		if int(c.get("dono", -1)) != int(u.dono):
			return _falha("casa ocupada")
	if int(u.movimentos) <= 0:
		return _falha("unidade sem movimentos")
	var caminho := _caminho(u.tile, destino, int(u.movimentos))
	if caminho.is_empty():
		return _falha("sem caminho no alcance")
	var gasto := 0
	for passo in caminho:
		gasto += mapa.custo_movimento(passo)
	u.tile = caminho[caminho.size() - 1]
	u.movimentos = int(u.movimentos) - gasto
	_recalcular_visao()
	return {"ok": true, "motivo": "", "eventos": [], "gasto": gasto}


func _caminho(origem: Vector2i, destino: Vector2i, alcance: int) -> Array:
	var fila := [origem]
	var veio := {origem: origem}
	var custo := {origem: 0}
	while not fila.is_empty():
		var atual: Vector2i = fila.pop_front()
		if atual == destino:
			break
		for n in mapa.vizinhos(atual):
			if not mapa.passavel(n) or veio.has(n):
				continue
			var novo: int = int(custo[atual]) + mapa.custo_movimento(n)
			if novo > alcance:
				continue
			veio[n] = atual
			custo[n] = novo
			fila.append(n)
	if not veio.has(destino):
		return []
	var caminho := []
	var passo: Vector2i = destino
	while passo != origem:
		caminho.push_front(passo)
		passo = veio[passo]
	return caminho


func _comando_fundar(comando: Dictionary) -> Dictionary:
	var u := unidade_por_id(int(comando.get("unidade", -1)))
	if u.is_empty():
		return _falha("unidade inexistente")
	if int(u.dono) != int(comando.get("jogador", DONO_DA_VEZ)):
		return _falha("unidade de outro jogador")
	if u.tipo != "colono":
		return _falha("só o colono funda cidade")
	var p: Vector2i = u.tile
	if not mapa.passavel(p):
		return _falha("terreno não permite cidade")
	if not cidade_no_tile(p).is_empty():
		return _falha("já existe cidade aqui")
	var dono := int(u.dono)
	var nome := _proximo_nome(dono)
	var id := _proximo_id
	_proximo_id += 1
	cidades.append({
		"id": id, "dono": dono, "nome": nome, "tile": p,
		"populacao": 1, "comida": 0, "vida": COMBATE.vida_de_cidade(1),
		"fila": "", "progresso": 0, "edificios": [], "travada": false,
		# Território: a cidade nasce com as 7 casas do raio 1 e daí cresce por cultura
		# ou por ouro. A lista de casas é a verdade; "raio" é só o alcance alcançado.
		"tiles": TERRITORIO.tiles_validos(mapa, p, TERRITORIO.RAIO_INICIAL),
		"raio": TERRITORIO.RAIO_INICIAL, "cultura_gasta": 0,
	})
	unidades.erase(u)
	_avisar("cidade", "A cidade de %s foi fundada." % nome)
	# A peça muda, então a visão muda. Medido: colono e cidade têm o mesmo raio na mesma
	# casa, então fundar não abre casa nova por si; o que entra em visão é o território
	# de sete casas que nasce com a cidade, e é isso que a prova da fase 15 confere.
	_recalcular_visao()
	# Fundar perto da fronteira dele é ato que ele guarda: expansão tem preço na memória.
	if dono == DONO_DA_VEZ and not relacao.is_empty():
		DIPLOMACIA.registrar_cidade_fundada(relacao, lider(), turno,
			_perto_da_fronteira_rival(p, 3), nome)
	return {"ok": true, "motivo": "", "eventos": ["cidade"]}


func _proximo_nome(dono: int) -> String:
	var usados := {}
	for c in cidades:
		usados[c.nome] = true
	for i in range(NOMES.size()):
		if not usados.has(NOMES[i]):
			return NOMES[i]
	return "Cidade %d" % (_proximo_id)


func _comando_pesquisar(comando: Dictionary) -> Dictionary:
	var dono := int(comando.get("jogador", 0))
	var tec_id := String(comando.get("tecnologia", ""))
	if not tecnologias.has(tec_id):
		return _falha("tecnologia inexistente")
	if not disponiveis(dono).has(tec_id):
		return _falha("pré-requisito não cumprido")
	_escolher_pesquisa(dono, tec_id)
	return {"ok": true, "motivo": "", "eventos": []}


func _escolher_pesquisa(dono: int, tec_id: String) -> void:
	if not pesquisa.has(dono) or tec_id == "":
		return
	pesquisa[dono].atual = tec_id
	pesquisa[dono].acumulado = 0


func _melhor_pesquisa(dono: int) -> String:
	var lista := disponiveis(dono)
	if lista.is_empty():
		return ""
	var melhor := String(lista[0])
	for tec_id in lista:
		if custo_pesquisa(tec_id) < custo_pesquisa(melhor):
			melhor = tec_id
	return melhor


func _comando_produzir(comando: Dictionary) -> Dictionary:
	# Só o dono da vez enfileira, e só na própria cidade.
	var dono := int(comando.get("jogador", DONO_DA_VEZ))
	var c := cidade_por_id(int(comando.get("cidade", -1)))
	if c.is_empty() or int(c.dono) != dono:
		return _falha("cidade invalida")
	var item_id := String(comando.get("item", ""))
	var item := _item_do_catalogo(item_id)
	if item.is_empty():
		return _falha("item invalido")
	for ed_id in c.get("edificios", []):
		if String(ed_id) == item_id:
			return _falha("item bloqueado")
	# Repetir o pedido do item que ja esta na fila nao zera o progresso.
	if String(c.get("fila", "")) == item_id and not bool(c.get("travada", false)):
		return {"ok": true, "motivo": "", "eventos": []}
	c.fila = item_id
	c.progresso = 0
	c.travada = false
	return {"ok": true, "motivo": "", "eventos": ["producao"]}


func _comando_cancelar(comando: Dictionary) -> Dictionary:
	# Desistir da fila custa o acumulado, e o painel avisa disso antes do clique.
	var dono := int(comando.get("jogador", DONO_DA_VEZ))
	var c := cidade_por_id(int(comando.get("cidade", -1)))
	if c.is_empty() or int(c.dono) != dono:
		return _falha("cidade invalida")
	if String(c.get("fila", "")) == "" and int(c.get("progresso", 0)) == 0:
		return _falha("nada na fila")
	c.fila = ""
	c.progresso = 0
	c.travada = false
	return {"ok": true, "motivo": "", "eventos": ["producao"]}


func _item_do_catalogo(item_id: String) -> Dictionary:
	# Unidade e edifício viram a mesma forma para a fila e para o painel.
	if catalogo_unidades.has(item_id):
		var u: Dictionary = catalogo_unidades[item_id]
		return {
			"id": String(u.id), "nome": String(u.nome),
			"tipo": "unidade", "custo": int(u.custo),
		}
	if catalogo_edificios.has(item_id):
		var e: Dictionary = catalogo_edificios[item_id]
		return {
			"id": String(e.id), "nome": String(e.nome),
			"tipo": "edificio", "custo": int(e.custo),
		}
	return {}


# ------------------------------------------------------------------ combate

func _distancia_hex(a: Vector2i, b: Vector2i) -> int:
	var dq := b.x - a.x
	var dr := b.y - a.y
	return int((absi(dq) + absi(dr) + absi(dq + dr)) / 2)


func _alvo_em(p: Vector2i, dono: int) -> Dictionary:
	# O que está no tile e não é do dono. Unidade vem antes da cidade: quem guarnece leva o golpe.
	var u := unidade_no_tile(p)
	if not u.is_empty() and int(u.dono) != dono:
		return {"tipo": "unidade", "dados": u}
	var c := cidade_no_tile(p)
	if not c.is_empty() and int(c.dono) != dono:
		return {"tipo": "cidade", "dados": c}
	return {}


func _motivo_do_ataque(u: Dictionary, alvo_tile: Vector2i) -> String:
	if int(u.get("movimentos", 0)) <= 0:
		return "sem movimento"
	if int(u.get("forca", 0)) <= 0:
		return "unidade civil nao ataca"
	if not mapa.existe(alvo_tile):
		return "alvo invalido"
	if _distancia_hex(u.tile, alvo_tile) > int(u.get("alcance", 1)):
		return "alvo fora de alcance"
	if _alvo_em(alvo_tile, int(u.dono)).is_empty():
		return "alvo invalido"
	return ""


func previsao_ataque(unidade_id: int, alvo_tile: Vector2i) -> Dictionary:
	# Mesma função que aplica o ataque: o número mostrado antes do clique não pode divergir do resultado.
	var vazio := {"ok": false, "motivo": "unidade inexistente", "dano_no_alvo": 0, "dano_no_atacante": 0, "mata": false}
	var u := unidade_por_id(unidade_id)
	if u.is_empty():
		return vazio
	var motivo := _motivo_do_ataque(u, alvo_tile)
	if motivo != "":
		vazio.motivo = motivo
		return vazio
	return _resolver_ataque(u, alvo_tile, false)


func _resolver_ataque(u: Dictionary, alvo_tile: Vector2i, aplicar: bool) -> Dictionary:
	var alvo := _alvo_em(alvo_tile, int(u.dono))
	var saida := {
		"ok": true, "motivo": "", "dano_no_alvo": 0, "dano_no_atacante": 0,
		"mata": false, "capturou": false, "eventos": [],
	}
	if alvo.is_empty():
		saida.ok = false
		saida.motivo = "alvo invalido"
		return saida
	var eh_cidade := String(alvo.tipo) == "cidade"
	var d: Dictionary = alvo.dados
	var forca_alvo: int = _defesa_do_alvo(d) if eh_cidade else int(d.forca)
	var pedido := {
		"forca_atacante": int(u.forca), "vida_atacante": int(u.vida),
		"forca_defensor": forca_alvo, "vida_defensor": int(d.vida),
		"alcance": int(u.alcance), "alvo_e_cidade": eh_cidade,
	}
	var r: Dictionary = COMBATE.resolver(pedido)
	saida.dano_no_alvo = int(r.dano_no_defensor)
	saida.dano_no_atacante = int(r.dano_no_atacante)
	saida.mata = bool(r.defensor_morreu)
	# Cidade não morre: ela é tomada, e só por quem está encostado. Sem isto a prévia
	# de um arqueiro a dois tiles anunciaria a morte de um alvo que continua de pé.
	if eh_cidade and not (int(u.alcance) <= 1 and _distancia_hex(u.tile, alvo_tile) == 1):
		saida.mata = false
	if not aplicar:
		return saida

	# O ato existe a partir daqui: a simulação vai aplicar o dano de verdade.
	_registrar_guerra_do_ataque(int(u.dono), int(d.get("dono", -1)))

	u.vida = maxi(0, int(u.vida) - int(r.dano_no_atacante))
	u.movimentos = maxi(0, int(u.movimentos) - 1)
	var quem := String(jogador(int(u.dono)).get("nome", "?"))
	var avisos: Array = saida.eventos

	if not eh_cidade:
		if bool(r.defensor_morreu):
			unidades.erase(d)
			_avisar("combate", "%s destruiu um %s." % [quem, String(d.tipo)])
			avisos.append("combate")
		else:
			d.vida = maxi(1, int(d.vida) - int(r.dano_no_defensor))
		if int(u.vida) <= 0:
			unidades.erase(u)
			_avisar("combate", "%s perdeu um %s em combate." % [quem, String(u.tipo)])
			if not avisos.has("combate"):
				avisos.append("baixa")
		return saida

	# Ataque a cidade: só captura quem é de corpo a corpo e mata a última defesa.
	if bool(saida.mata):
		_capturar_cidade(d, int(u.dono))
		if int(u.dono) == DONO_DA_VEZ and not relacao.is_empty():
			DIPLOMACIA.registrar_cidade_capturada(relacao, lider(), turno, String(d.nome))
		u.tile = alvo_tile
		u.movimentos = 0
		saida.capturou = true
		_avisar("conquista", "%s tomou %s." % [quem, String(d.nome)])
		avisos.append("conquista")
	else:
		d.vida = maxi(0, int(d.vida) - int(r.dano_no_defensor))
	if int(u.vida) <= 0:
		unidades.erase(u)
		if not avisos.has("conquista"):
			_avisar("combate", "%s perdeu um %s diante de %s." % [quem, String(u.tipo), String(d.nome)])
			avisos.append("baixa")
	return saida


func _capturar_cidade(c: Dictionary, novo_dono: int) -> void:
	c.dono = novo_dono
	c.populacao = maxi(1, int(c.populacao) / 2)
	c.vida = maxi(1, COMBATE.vida_de_cidade(int(c.populacao)) / 2)
	c.comida = 0
	c.fila = ""
	c.progresso = 0
	c.travada = false
	# Cidade que troca de dono muda de quem enxerga o quê nos dois lados.
	_recalcular_visao()


func _comando_atacar(comando: Dictionary) -> Dictionary:
	var u := unidade_por_id(int(comando.get("unidade", -1)))
	if u.is_empty():
		return _falha("unidade inexistente")
	if int(u.dono) != int(comando.get("jogador", DONO_DA_VEZ)):
		return _falha("unidade de outro jogador")
	# Tratado em vigor fecha o ataque dos dois lados: romper exige denúncia, e a denúncia
	# é ato com preço na memória dele. Sem isso o tratado não seria tratado.
	if _tem_tratado():
		return _falha("Há tratado com %s: denuncie antes de atacar." % String(lider().get("nome", "o rival")))
	var alvo_tile := _ponto(comando.get("alvo", null))
	var motivo := _motivo_do_ataque(u, alvo_tile)
	if motivo != "":
		return _falha(motivo)
	# Atacar depende de ver. Casa explorada mas fora da visão de agora guarda memória, não
	# alvo: o rival anda, e bater no que se lembra seria bater no vazio. A checagem vem
	# depois das recusas de sempre para o motivo delas não mudar. O rival responde sempre
	# visível (seção 6 do contrato da fase 15), então a regra só morde no humano.
	if not visivel_para(int(u.dono), alvo_tile):
		return _falha("alvo fora de vista")
	# O combate pode matar peça dos dois lados, então a visão é recalculada aqui: sem isso
	# o disco de uma unidade morta continuaria revelando terreno até o fim do turno.
	var saida: Dictionary = _resolver_ataque(u, alvo_tile, true)
	_recalcular_visao()
	return saida


func _tem_tratado() -> bool:
	if relacao.is_empty():
		return false
	var tratado: Dictionary = relacao.get("tratado", {})
	return bool(tratado.get("ativo", false))


# ------------------------------------------------------------------ estado da partida

func _tem_cidades_ou_unidades(dono: int) -> bool:
	for c in cidades:
		if int(c.dono) == dono:
			return true
	for u in unidades:
		if int(u.dono) == dono:
			return true
	return false


# Retrato só com o que o módulo de vitória lê: os objetos da partida (cidade, unidade)
# não são dicionários, então a avaliação recebe uma cópia rasa em vez de mexer neles.
func estado_para_vitoria() -> Dictionary:
	var lista_jogadores := []
	for j in jogadores:
		lista_jogadores.append({
			"id": int(j.get("id", 0)),
			"nome": String(j.get("nome", "")),
			"ouro": int(j.get("ouro", 0)),
			"cultura": int(j.get("cultura", 0)),
			# Cultura acumulada, que só cresce: a cultura do turno também é gasta na
			# expansão do território, então o saldo sozinho não serve de placar.
			"cultura_total": int(j.get("cultura_total", int(j.get("cultura", 0)))),
		})
	var lista_cidades := []
	for c in cidades:
		lista_cidades.append({"dono": int(c.dono), "populacao": int(c.populacao), "tiles": c.tiles})
	var lista_unidades := []
	for u in unidades:
		# A classe importa para a diplomacia: o líder cobra tropa na fronteira, e civil
		# não conta como tropa.
		lista_unidades.append({"dono": int(u.dono), "classe": _classe_de(String(u.tipo))})
	return {
		"turno": turno,
		"meta_ciencia": meta_de_ciencia,
		"jogadores": lista_jogadores,
		"cidades": lista_cidades,
		"unidades": lista_unidades,
		"pesquisa": pesquisa,
	}


func _classe_de(tipo: String) -> String:
	var dados: Dictionary = catalogo_unidades.get(tipo, {})
	return String(dados.get("classe", "militar"))


func avaliacao_de_vitoria() -> Dictionary:
	return VITORIA.avaliar(estado_para_vitoria())


# Números da barra e do painel de fim: progresso das três condições e Legado dos dois
# lados. A cena não recalcula nada, só desenha.
func resumo_de_vitoria() -> Dictionary:
	var estado: Dictionary = estado_para_vitoria()
	var pontos: Dictionary = VITORIA.legado(estado)
	return {
		"progresso": VITORIA.progresso(estado, DONO_DA_VEZ),
		"legado": int(pontos.get(DONO_DA_VEZ, 0)),
		"legado_rival": int(pontos.get(DONO_RIVAL, 0)),
	}


# A fase é da simulação, e agora ela lê o módulo de vitória: dominação, ciência e cultura
# decidem aqui, na ordem do módulo. O limite de turnos continua valendo como derrota para
# a partida não ficar sem fim quando ninguém fecha condição nenhuma.
# O que a tela de diplomacia desenha: nome, faixa, opinião, motivos com turno, promessa,
# tratado e o motivo de cada ação aceita ou recusada. A cena não recalcula nada.
func visao_diplomacia() -> Dictionary:
	if relacao.is_empty() or lider_atual == "":
		return {"ok": false, "motivo": "Nenhum líder nesta partida."}
	var resumo: Dictionary = DIPLOMACIA.resumo(estado_para_vitoria(), relacao, lider(), turno)
	resumo["ok"] = true
	resumo["motivo"] = ""
	resumo["turno"] = turno
	return resumo


func executar_diplomacia(acao: String) -> Dictionary:
	var resultado: Dictionary = executar({"tipo": "diplomacia", "acao": acao, "jogador": DONO_DA_VEZ})
	return resultado


func _comando_diplomacia(comando: Dictionary) -> Dictionary:
	# Só o jogador negocia: o rival responde pelo perfil, não por comando.
	if int(comando.get("jogador", DONO_DA_VEZ)) != DONO_DA_VEZ:
		return _falha("só o jogador conduz a diplomacia")
	if relacao.is_empty() or lider_atual == "":
		return _falha("nenhum líder nesta partida")
	var acao := String(comando.get("acao", ""))
	if not DIPLOMACIA.ACOES.has(acao):
		return _falha("ação diplomática desconhecida: " + acao)
	var retrato: Dictionary = estado_para_vitoria()
	var permissao: Dictionary = DIPLOMACIA.aceitaria(retrato, relacao, lider(), acao, turno)
	if not bool(permissao.get("ok", false)):
		return _falha(String(permissao.get("motivo", "")))
	var custo := int(permissao.get("custo", 0))
	if custo > int(jogadores[DONO_DA_VEZ].get("ouro", 0)):
		return _falha("Ouro insuficiente: %s custa %d de ouro." % [acao, custo])
	var resultado: Dictionary = DIPLOMACIA.aplicar(retrato, relacao, lider(), acao, turno)
	if not bool(resultado.get("ok", false)):
		return _falha(String(resultado.get("motivo", "")))
	if custo > 0:
		jogadores[DONO_DA_VEZ].ouro = int(jogadores[DONO_DA_VEZ].get("ouro", 0)) - custo
		if acao == DIPLOMACIA.TRIBUTO:
			jogadores[DONO_RIVAL].ouro = int(jogadores[DONO_RIVAL].get("ouro", 0)) + custo
	var marcadores := []
	for texto_bruto in resultado.get("eventos", []):
		_avisar("diplomacia", String(texto_bruto))
		marcadores.append("diplomacia")
	return {"ok": true, "motivo": "", "eventos": marcadores, "custo": custo}


# Fronteira do rival em casas do mapa: a promessa de expansão fala de cidade fundada perto,
# e o que conta é a distância até o território dele, não até o centro.
func _perto_da_fronteira_rival(p: Vector2i, raio: int) -> bool:
	for c in cidades:
		if int(c.dono) != DONO_RIVAL:
			continue
		for casa_bruta in c.get("tiles", []):
			var casa: Vector2i = casa_bruta
			if _distancia_hex(p, casa) <= raio:
				return true
	return false


# Registra a guerra do ponto de vista da relação. Ataque do jogador entra na memória uma
# vez por turno (registrar descarta repetição no mesmo turno); ataque do rival só liga o
# estado de guerra, porque a frase culpada é a do jogador e não a dele.
func _registrar_guerra_do_ataque(dono_atacante: int, dono_alvo: int) -> void:
	if relacao.is_empty() or dono_atacante == dono_alvo:
		return
	if dono_atacante != DONO_DA_VEZ and dono_alvo != DONO_DA_VEZ:
		return
	if dono_atacante == DONO_DA_VEZ:
		DIPLOMACIA.registrar_ataque(relacao, lider(), turno)
	else:
		relacao["guerra"] = true


func estado_partida() -> Dictionary:
	var estado: Dictionary = estado_para_vitoria()
	var avaliacao: Dictionary = VITORIA.avaliar(estado)
	var resumo := {
		"progresso": VITORIA.progresso(estado, DONO_DA_VEZ),
		"legado": avaliacao.get("legado", {}),
	}
	if bool(avaliacao.get("fim", false)):
		var vencedor := int(avaliacao.get("vencedor", -1))
		resumo["fase"] = "vitoria" if vencedor == DONO_DA_VEZ else "derrota"
		resumo["motivo"] = String(avaliacao.get("motivo", ""))
		resumo["tipo"] = String(avaliacao.get("tipo", ""))
		resumo["vencedor"] = vencedor
		return resumo
	resumo["fase"] = "jogando"
	resumo["motivo"] = ""
	resumo["tipo"] = ""
	resumo["vencedor"] = -1
	if not _tem_cidades_ou_unidades(DONO_DA_VEZ):
		resumo["fase"] = "derrota"
		resumo["motivo"] = "Você perdeu a última cidade e a última unidade."
		resumo["tipo"] = "dominacao"
		resumo["vencedor"] = DONO_RIVAL
	elif fim_imediato_por_legado and not _alguem_tem_cidade() and not _alguem_tem_colono():
		# Sem cidade dos dois lados ninguém fecha dominação, ciência ou cultura, e a
		# partida arrastava até o turno 301 só para o Legado decidir. Aqui o Legado decide
		# na hora: o placar não tem mais como virar quando não sobrou cidade para produzir
		# nem colono para fundar outra. O colono no mapa adia a regra: ele ainda é uma
		# cidade em potencial, e no turno 2 todo mundo tem um.
		var placar_imediato := _placar_do_legado(estado, resumo)
		resumo["motivo"] = "%s venceu por Legado: nenhum dos dois lados ficou com cidade, e o placar fechou em %d contra %d." % [
			String(placar_imediato.nome), int(placar_imediato.maior), int(placar_imediato.menor)]
	elif turno > TURNO_LIMITE:
		# Fim por limite de turnos: quem tem mais Legado leva. Sem isso, toda partida em
		# que ninguém fecha dominação, ciência ou cultura terminava sem vencedor, e o
		# limite era a única coisa que decidia a partida na prática.
		var placar_limite := _placar_do_legado(estado, resumo)
		resumo["motivo"] = "%s venceu por Legado: o limite de %d turnos acabou com %d pontos contra %d." % [
			String(placar_limite.nome), TURNO_LIMITE, int(placar_limite.maior), int(placar_limite.menor)]
	return resumo


# Preenche fase, tipo e vencedor de um fim por Legado e devolve o nome e os dois placares.
# Cada motivo escreve a própria frase: o limite de turnos e o fim por falta de cidade não
# dizem a mesma coisa.
func _placar_do_legado(estado: Dictionary, resumo: Dictionary) -> Dictionary:
	var pontos: Dictionary = VITORIA.legado(estado)
	var meu_legado := int(pontos.get(DONO_DA_VEZ, 0))
	var legado_rival := int(pontos.get(DONO_RIVAL, 0))
	# Empate no Legado fica com quem está no teclado: a partida não pode terminar sem
	# vencedor, e critério escondido de desempate é pior que critério declarado.
	var venceu := meu_legado >= legado_rival
	resumo["fase"] = "vitoria" if venceu else "derrota"
	resumo["tipo"] = "legado"
	resumo["vencedor"] = DONO_DA_VEZ if venceu else DONO_RIVAL
	return {
		"nome": VITORIA.nome_do_dono(estado, int(resumo["vencedor"])),
		"maior": maxi(meu_legado, legado_rival),
		"menor": mini(meu_legado, legado_rival),
	}


func _alguem_tem_cidade() -> bool:
	for c in cidades:
		var dono := int(c.dono)
		if dono == DONO_DA_VEZ or dono == DONO_RIVAL:
			return true
	return false


# Colono no mapa é uma cidade que ainda pode nascer: enquanto existir um, a partida não
# está morta e o fim por Legado espera.
func _alguem_tem_colono() -> bool:
	for u in unidades:
		var dono := int(u.dono)
		if (dono == DONO_DA_VEZ or dono == DONO_RIVAL) and String(u.tipo) == "colono":
			return true
	return false


# ------------------------------------------------------------------ rival

func visao_rival(dono: int) -> Dictionary:
	# Retrato somente leitura para a IA: ela não conhece este objeto nem a regra de vizinhança do hexágono.
	var grade := {}
	var vizinhos := {}
	for linha in range(mapa.altura):
		for coluna in range(mapa.largura):
			var p := Vector2i(coluna, linha)
			grade[p] = {"passavel": mapa.passavel(p), "custo": mapa.custo_movimento(p)}
	for p in grade.keys():
		if not bool(grade[p].passavel):
			continue
		var lista := []
		for n in mapa.vizinhos(p):
			if mapa.passavel(n):
				lista.append(n)
		vizinhos[p] = lista

	var us := []
	for u in unidades:
		us.append({
			"id": int(u.id), "dono": int(u.dono), "tipo": String(u.tipo),
			"classe": String(catalogo_unidades.get(String(u.tipo), {}).get("classe", "")),
			"tile": u.tile, "movimentos": int(u.movimentos),
			"movimentos_max": int(u.movimentos_max), "vida": int(u.vida),
			"forca": int(u.forca), "alcance": int(u.alcance),
		})

	var cs := []
	for c in cidades:
		cs.append({
			"id": int(c.id), "dono": int(c.dono), "tile": c.tile,
			"nome": String(c.nome), "populacao": int(c.populacao),
			"vida": int(c.vida), "defesa": _defesa_do_alvo(c),
			"fila": String(c.get("fila", "")),
			"felicidade": felicidade_da_cidade(int(c.id)),
		})

	var prod := {}
	for c in cidades:
		if int(c.dono) != dono:
			continue
		var lista := []
		for op in opcoes_da_cidade(int(c.id)):
			if String(op.get("bloqueio", "")) != "":
				continue
			var item_id := String(op.get("id", ""))
			lista.append({
				"id": item_id,
				"tipo": String(op.get("tipo", "")),
				"custo": int(op.get("custo", 0)),
				"classe": String(catalogo_unidades.get(item_id, {}).get("classe", "")),
				"felicidade": int(op.get("felicidade", 0)),
				"defesa": int(op.get("defesa", 0)),
			})
		prod[int(c.id)] = lista

	var atual: String = ""
	if pesquisa.has(dono):
		atual = String(pesquisa[dono].atual)

	return {
		"dono": dono, "turno": turno,
		"largura": mapa.largura, "altura": mapa.altura,
		"grade": grade, "vizinhos": vizinhos,
		"unidades": us, "cidades": cs,
		"producao_disponivel": prod,
		"tecnologias": disponiveis(dono),
		"pesquisa_atual": atual,
		# Teto de unidades do dono, para a IA parar de pedir unidade que a regra vai recusar
		# e passar a pedir edifício. Zero significa sem teto.
		"teto_unidades": teto_de_unidades(dono),
		# Tratado em vigor: a IA não planeja ataque, senão a ordem seria recusada no motor.
		"tratado": _tem_tratado(),
	}


func jogar_rival() -> Array:
	# A IA devolve comandos; este método é o único que os aplica, e descarta o que for recusado.
	var aplicados := []
	var recusados := 0
	var visao := visao_rival(DONO_RIVAL)
	for cmd in IA_RIVAL.planejar(visao):
		if typeof(cmd) != TYPE_DICTIONARY:
			continue
		# O rival joga como dono 1: sem isso, produzir e mover caem na validação do jogador 0.
		var pedido: Dictionary = cmd.duplicate()
		pedido["jogador"] = DONO_RIVAL
		var res: Dictionary = executar(pedido)
		if bool(res.get("ok", false)):
			aplicados.append(pedido)
		else:
			recusados += 1
	if not aplicados.is_empty():
		var tipos := {}
		for cmd in aplicados:
			tipos[String(cmd.get("tipo", ""))] = int(tipos.get(String(cmd.get("tipo", "")), 0)) + 1
		var partes := PackedStringArray()
		for t in ["fundar", "produzir", "mover", "atacar", "pesquisar"]:
			if tipos.has(t):
				partes.append("%s %d" % [t, int(tipos[t])])
		var texto := "O rival agiu: " + ", ".join(partes) + "."
		if recusados > 0:
			# Visível de propósito: ordem recusada é sintoma de IA desalinhada com a regra.
			texto += " %d ordem(ns) recusada(s)." % recusados
		_avisar("rival", texto)
	return aplicados


# ------------------------------------------------------------------ turno

func avancar_turno() -> Dictionary:
	var avisos := []
	for j in jogadores:
		var dono := int(j.id)
		var r := rendimento(dono)
		# Manutenção entra antes de o ouro somar: o que não cabe vira dívida, o saldo nunca
		# fica negativo e o painel mostra o motivo em vez de só pintar o número de vermelho.
		var manutencao := manutencao_do_dono(dono)
		j.ouro = maxi(0, int(j.ouro) + int(r.ouro) - manutencao)
		if manutencao > int(r.ouro):
			_avisar("ouro", "Manutenção de %d não cabe no ouro de %s: a produção caiu pela metade e as unidades não curam." % [manutencao, String(j.nome)])
			if not avisos.has("ouro"):
				avisos.append("ouro")
		j.ciencia = int(r.ciencia)
		j.cultura = int(j.cultura) + int(r.cultura)
		# Placar da vitória cultural: soma o que o turno rendeu, sem descontar o que a
		# expansão do território gasta do saldo, para o número nunca andar para trás.
		j.cultura_total = int(j.get("cultura_total", 0)) + int(r.cultura)

		# A fronteira cresce depois de a cultura do turno entrar e antes do crescimento,
		# porque a casa nova já vale para a comida e para a produção deste turno.
		for aviso_fronteira in expandir_fronteiras(dono):
			if not avisos.has(aviso_fronteira):
				avisos.append(aviso_fronteira)

		for c in cidades:
			if int(c.dono) != dono:
				continue
			var pop := int(c.populacao)
			c.comida = int(c.comida) + comida_da_cidade(int(c.id))
			var alvo := CUSTO_CRESCIMENTO_BASE + CUSTO_CRESCIMENTO_PASSO * (pop - 1)
			if int(c.comida) >= alvo:
				c.comida = int(c.comida) - alvo
				c.populacao = pop + 1
				_avisar("crescimento", "%s cresceu para %d." % [c.nome, pop + 1])
				avisos.append("crescimento")

		# A produção entra depois do crescimento: o turno já conta a população nova.
		for c in cidades:
			if int(c.dono) != dono:
				continue
			_produzir_cidade(c, avisos)

		var p: Dictionary = pesquisa[dono]
		if String(p.atual) == "":
			var escolha := _melhor_pesquisa(dono)
			if escolha != "":
				_escolher_pesquisa(dono, escolha)
				p = pesquisa[dono]
		if String(p.atual) != "":
			p.acumulado = int(p.acumulado) + int(r.ciencia)
			var guarda := 0
			while guarda < 32:
				guarda += 1
				var atual := String(p.atual)
				if atual == "" or not tecnologias.has(atual):
					break
				var custo := custo_pesquisa(atual)
				if int(p.acumulado) < custo:
					break
				p.acumulado = int(p.acumulado) - custo
				p.concluidas.append(atual)
				_avisar("tecnologia", "%s concluiu a pesquisa de %s." % [j.nome, tecnologias[atual].nome])
				avisos.append("tecnologia")
				var proxima := _melhor_pesquisa(dono)
				p.atual = proxima
				if proxima == "":
					break

	_defender_cidades(avisos)

	for u in unidades:
		# Em dívida a tropa não cura; o movimento volta de qualquer jeito, senão o turno
		# fica travado e o jogador não tem como sair da dívida.
		if divida_do_dono(int(u.dono)) == 0:
			u.vida = mini(int(COMBATE.VIDA_MAX), int(u.vida) + CURA_POR_TURNO)
		u.movimentos = int(u.movimentos_max)

	jogar_rival()

	# Promessa vencida fecha no fim do turno: cumprida vira crédito, quebrada vira trava.
	if not relacao.is_empty():
		for texto_promessa in DIPLOMACIA.fechar_promessas(relacao, lider(), turno):
			_avisar("diplomacia", String(texto_promessa))
			if not avisos.has("diplomacia"):
				avisos.append("diplomacia")

	var fim := estado_partida()
	if String(fim.fase) != "jogando" and not avisos.has("fim"):
		_avisar("fim", String(fim.motivo))
		avisos.append("fim")

	turno += 1
	# Visão de novo no fim do turno: peça que morreu, cidade que caiu e fronteira que cresceu
	# mudaram o que o jogador enxerga.
	_recalcular_visao()
	return {"ok": true, "motivo": "", "eventos": avisos, "fase": String(fim.fase)}


func _defender_cidades(avisos: Array) -> void:
	# Cidade não troca golpe corpo a corpo: ela bate sozinha, por turno, em quem está encostado nela.
	for c in cidades:
		var dano := COMBATE.dano_de_cidade(int(c.populacao))
		var alvos := []
		for u in unidades:
			if int(u.dono) == int(c.dono):
				continue
			if _distancia_hex(u.tile, c.tile) != 1:
				continue
			alvos.append(u)
		for u in alvos:
			u.vida = maxi(0, int(u.vida) - dano)
			if int(u.vida) <= 0:
				unidades.erase(u)
				_avisar("combate", "%s derrubou um %s." % [String(c.nome), String(u.tipo)])
				if not avisos.has("combate"):
					avisos.append("combate")


# Teto de unidades do dono: quantas ele pode manter. Zero significa sem teto, e o teto
# nunca fica abaixo de uma unidade, senão uma cidade de população 1 não produz nada.
# Duas contas concorrentes, porque a primeira não morde: por população (a população chegava
# a 150 e o teto virava 300) e por cidade, que é a que segura a espiral.
func teto_de_unidades(dono: int) -> int:
	if teto_por_populacao > 0:
		var populacao := 0
		for c in cidades:
			if int(c.dono) == dono:
				populacao += int(c.populacao)
		return maxi(1, teto_por_populacao * maxi(1, populacao))
	if teto_por_cidade > 0:
		var quantas := 0
		for c in cidades:
			if int(c.dono) == dono:
				quantas += 1
		return maxi(1, teto_por_cidade * maxi(1, quantas))
	return 0


func unidades_do_dono(dono: int) -> int:
	var total := 0
	for u in unidades:
		if int(u.dono) == dono:
			total += 1
	return total


func _bateu_no_teto(dono: int) -> bool:
	var teto := teto_de_unidades(dono)
	return teto > 0 and unidades_do_dono(dono) >= teto


func _texto_da_travada(c: Dictionary) -> String:
	if not bool(c.get("travada", false)):
		return ""
	if String(c.get("motivo_travada", "")) == "teto":
		return "Teto de unidades: %d de %d" % [unidades_do_dono(int(c.dono)), teto_de_unidades(int(c.dono))]
	return "Sem casa livre para a unidade"


func _produzir_cidade(c: Dictionary, avisos: Array) -> void:
	# Acumula a produção do turno na cidade e entrega o item quando o custo fecha.
	var item_id := String(c.get("fila", ""))
	if item_id == "":
		return
	var item := _item_do_catalogo(item_id)
	if item.is_empty():
		# Fila com item fora do catálogo é descartada sem aviso.
		c.fila = ""
		c.progresso = 0
		c.travada = false
		return

	var nome := String(c.nome)
	c.progresso = int(c.get("progresso", 0)) + producao_efetiva(int(c.id))
	var custo := int(item.custo)
	if int(c.progresso) < custo:
		return

	if String(item.tipo) == "unidade":
		if _bateu_no_teto(int(c.dono)):
			# O teto segura a unidade pronta, como o tile sem espaço: o progresso para no
			# custo e o painel diz o motivo, em vez de a fila sumir sem explicação.
			c.progresso = custo
			if not bool(c.get("travada", false)) or String(c.get("motivo_travada", "")) != "teto":
				c.travada = true
				c.motivo_travada = "teto"
				_avisar("cidade", "Teto de unidades em %s: %d de %d. Cresça a cidade ou gaste a tropa." % [
					nome, unidades_do_dono(int(c.dono)), teto_de_unidades(int(c.dono))])
				avisos.append("teto")
			return
		var livres := _tile_livre_proximo(c.tile)
		if livres.is_empty():
			# Unidade pronta sem tile livre: segura o progresso no custo e avisa uma vez só.
			c.progresso = custo
			if not bool(c.get("travada", false)):
				c.travada = true
				c.motivo_travada = "espaco"
				_avisar("cidade", "Sem espaço para a unidade de %s." % nome)
				avisos.append("sem espaco")
			return
		var destino: Vector2i = livres[0]
		# O movimento vem do catálogo: cavaleiro e trirreme andam 4, o trabalhador anda 3.
		var passos: int = int(catalogo_unidades.get(item_id, {}).get("movimento", MOVIMENTOS_PADRAO))
		_criar_unidade(int(c.dono), item_id, destino, passos)
		_avisar("cidade", "Unidade pronta em %s." % nome)
	else:
		var lista: Array = c.get("edificios", [])
		lista.append(item_id)
		c.edificios = lista
		_avisar("edificio", "Edifício concluído em %s." % nome)

	c.fila = ""
	c.progresso = 0
	c.travada = false


func _tile_livre_proximo(origem: Vector2i) -> Array:
	# Busca em largura por um tile passável e sem unidade. Devolve [destino] ou [].
	var fila := [origem]
	var vistos := {origem: true}
	while not fila.is_empty():
		var atual: Vector2i = fila.pop_front()
		if mapa.passavel(atual) and unidade_no_tile(atual).is_empty():
			return [atual]
		for n in mapa.vizinhos(atual):
			if vistos.has(n) or not mapa.passavel(n):
				continue
			vistos[n] = true
			fila.append(n)
	return []


func _avisar(tipo: String, texto: String) -> void:
	eventos.append({"turno": turno, "tipo": tipo, "texto": texto})


func _falha(motivo: String) -> Dictionary:
	return {"ok": false, "motivo": motivo, "eventos": []}


# ------------------------------------------------------------------ dados

func _carregar_tecnologias() -> bool:
	if not tecnologias.is_empty():
		return true
	var bruto := FileAccess.get_file_as_string(ARQUIVO_TECNOLOGIAS)
	if bruto == "":
		push_error("não consegui ler " + ARQUIVO_TECNOLOGIAS)
		return false
	var lista = JSON.parse_string(bruto)
	if lista == null or not (lista is Array):
		push_error("json inválido em " + ARQUIVO_TECNOLOGIAS)
		return false
	for item in lista:
		var t := {
			"id": String(item.id),
			"nome": String(item.nome),
			"era": String(item.era),
			"custo": int(item.custo),
			"requer": item.get("requer", []),
			"desbloqueia": item.get("desbloqueia", []),
		}
		tecnologias[t.id] = t
	return not tecnologias.is_empty()


func _carregar_catalogos() -> bool:
	var ok_tecnologias := _carregar_tecnologias()
	var ok_unidades := _carregar_unidades()
	var ok_edificios := _carregar_edificios()
	var ok_lideres := _carregar_lideres()
	return ok_tecnologias and ok_unidades and ok_edificios and ok_lideres


func _carregar_unidades() -> bool:
	if not catalogo_unidades.is_empty():
		return true
	var bruto := FileAccess.get_file_as_string(ARQUIVO_UNIDADES)
	if bruto == "":
		push_error("não consegui ler " + ARQUIVO_UNIDADES)
		return false
	var lista = JSON.parse_string(bruto)
	if lista == null or not (lista is Array):
		push_error("json inválido em " + ARQUIVO_UNIDADES)
		return false
	for item in lista:
		var u := {
			"id": String(item.id),
			"nome": String(item.nome),
			"era": String(item.get("era", "")),
			"classe": String(item.get("classe", "")),
			"custo": int(item.get("custo", 0)),
			"forca": int(item.get("forca", 0)),
			"alcance": int(item.get("alcance", 1)),
			"movimento": int(item.get("movimento", MOVIMENTOS_PADRAO)),
			# Manutenção de ouro da unidade: zero para civil, um para militar e naval.
			"manutencao": int(item.get("manutencao", 0)),
		}
		catalogo_unidades[u.id] = u
	return not catalogo_unidades.is_empty()


func _carregar_lideres() -> bool:
	if not lideres.is_empty():
		return true
	var bruto := FileAccess.get_file_as_string(ARQUIVO_LIDERES)
	if bruto == "":
		push_error("não consegui ler " + ARQUIVO_LIDERES)
		return false
	var lista = JSON.parse_string(bruto)
	if lista == null or not (lista is Array):
		push_error("json inválido em " + ARQUIVO_LIDERES)
		return false
	for item in lista:
		var eixos: Dictionary = item.get("eixos", {})
		var eixos_limpos := {}
		for eixo_bruto in DIPLOMACIA.EIXOS:
			var eixo: String = eixo_bruto
			eixos_limpos[eixo] = clampi(int(eixos.get(eixo, 0)), 0, 10)
		var l := {
			"id": String(item.id),
			"nome": String(item.nome),
			"titulo": String(item.get("titulo", "")),
			"eixos": eixos_limpos,
			"promessa": String(item.get("promessa", "")),
			"prazo_promessa": clampi(int(item.get("prazo_promessa", 10)), 5, 30),
			"segredo": String(item.get("segredo", "")),
		}
		lideres[l.id] = l
	return not lideres.is_empty()


# O líder da partida sai da semente, em ordem de id: a mesma semente da sempre o mesmo
# rival, que e o que deixa balance e teste reproduzirem a partida.
func _escolher_lider() -> void:
	var ids := []
	for id_bruto in lideres.keys():
		ids.append(String(id_bruto))
	ids.sort()
	if ids.is_empty():
		lider_atual = ""
		relacao = {}
		return
	var indice := absi(semente) % ids.size()
	lider_atual = String(ids[indice])


func lider() -> Dictionary:
	return lideres.get(lider_atual, {})
func _carregar_edificios() -> bool:
	if not catalogo_edificios.is_empty():
		return true
	var bruto := FileAccess.get_file_as_string(ARQUIVO_EDIFICIOS)
	if bruto == "":
		push_error("não consegui ler " + ARQUIVO_EDIFICIOS)
		return false
	var lista = JSON.parse_string(bruto)
	if lista == null or not (lista is Array):
		push_error("json inválido em " + ARQUIVO_EDIFICIOS)
		return false
	for item in lista:
		var rend: Dictionary = item.get("rendimento", {})
		var e := {
			"id": String(item.id),
			"nome": String(item.nome),
			"era": String(item.get("era", "")),
			"custo": int(item.get("custo", 0)),
			"rendimento": {
				"ouro": int(rend.get("ouro", 0)),
				"ciencia": int(rend.get("ciencia", 0)),
				"cultura": int(rend.get("cultura", 0)),
				"producao": int(rend.get("producao", 0)),
				"felicidade": int(rend.get("felicidade", 0)),
			},
			# Defesa e manutenção vieram do dado na fase 11: eram número escrito no código.
			"defesa": int(item.get("defesa", 0)),
			"manutencao": int(item.get("manutencao", 0)),
		}
		catalogo_edificios[e.id] = e
	return not catalogo_edificios.is_empty()


# ------------------------------------------------------------------ névoa de guerra

# Recalcula a visão do jogador a partir das peças dele. Cada origem vale o raio do
# próprio tipo mais o bônus de relevo: batedor enxerga uma casa a mais que o guerreiro, e
# qualquer peça em relevo nível 3 ou mais enxerga uma casa a mais que a mesma peça no
# plano. O território do jogador entra como origem de raio zero, para casa comprada ou
# conquistada nunca sumir da tela por falta de unidade em cima.
func _recalcular_visao() -> void:
	var origens := []
	for u in unidades:
		if int(u.dono) != DONO_DA_VEZ:
			continue
		var casa: Vector2i = u.tile
		origens.append({"tile": casa, "raio": VISAO.raio_de(String(u.tipo), mapa.nivel(casa))})
	for c in cidades:
		if int(c.dono) != DONO_DA_VEZ:
			continue
		var centro: Vector2i = c.tile
		origens.append({"tile": centro, "raio": VISAO.raio_da_cidade(mapa.nivel(centro))})
		for casa_bruta in c.tiles:
			var casa_da_cidade: Vector2i = casa_bruta
			origens.append({"tile": casa_da_cidade, "raio": 0})
	visivel_do_jogador = _so_casas_do_mapa(VISAO.visivel(origens))
	explorado_do_jogador = _so_casas_do_mapa(VISAO.fundir(explorado_do_jogador,
		visivel_do_jogador))


# O módulo de visão não conhece a grade: o alcance de uma peça na borda cai fora do mapa.
# Filtrar é tarefa do jogo, que é o dono do mapa; casa inexistente no conjunto virava
# contagem inventada no HUD e consulta verdadeira para coordenada que não existe.
func _so_casas_do_mapa(conjunto: Dictionary) -> Dictionary:
	var dentro := {}
	for chave in conjunto.keys():
		var casa: Vector2i = chave
		if mapa.existe(casa):
			dentro[casa] = true
	return dentro


# Visível agora para o dono. O rival responde sempre verdadeiro porque a IA recebe o
# retrato inteiro; quem tiver dúvida leia a seção 6 do contrato da fase 15.
func visivel_para(dono: int, p: Vector2i) -> bool:
	if dono != DONO_DA_VEZ:
		return true
	return VISAO.cobre(visivel_do_jogador, p)


# Já visto alguma vez nesta partida. Casa desconhecida é a que nunca entrou em visão.
func explorado_por(dono: int, p: Vector2i) -> bool:
	if dono != DONO_DA_VEZ:
		return true
	return VISAO.cobre(explorado_do_jogador, p)


# Casas visíveis agora, em ordem estável de leitura (y e depois x), para a view poder
# montar a névoa sem depender da ordem de iteração de dicionário.
func tiles_visiveis(dono := DONO_DA_VEZ) -> Array:
	if dono != DONO_DA_VEZ:
		return []
	return _casas_ordenadas(visivel_do_jogador.keys())


func tiles_explorados(dono := DONO_DA_VEZ) -> Array:
	if dono != DONO_DA_VEZ:
		return []
	return _casas_ordenadas(explorado_do_jogador.keys())


func _casas_ordenadas(lista: Array) -> Array:
	var casas := []
	for bruta in lista:
		casas.append(Vector2i(bruta))
	casas.sort_custom(func(a: Vector2i, b: Vector2i):
		return a.y < b.y or (a.y == b.y and a.x < b.x))
	return casas


# Quantas casas o jogador já viu, para o HUD e para prova de progresso de exploração.
func casas_exploradas(dono := DONO_DA_VEZ) -> int:
	if dono != DONO_DA_VEZ:
		return 0
	return explorado_do_jogador.size()


func casas_visiveis(dono := DONO_DA_VEZ) -> int:
	if dono != DONO_DA_VEZ:
		return 0
	return visivel_do_jogador.size()


# ------------------------------------------------------------------ assinatura e retrato

func assinatura() -> String:
	var partes := PackedStringArray()
	partes.append("semente=%d turno=%d" % [semente, turno])
	partes.append(mapa.assinatura())
	for j in jogadores:
		partes.append("j%d:%d:%d:%d" % [int(j.id), int(j.ouro), int(j.ciencia), int(j.cultura)])
	var us := unidades.duplicate()
	us.sort_custom(func(a, b): return int(a.id) < int(b.id))
	for u in us:
		partes.append("u%d:%d:%s:%d,%d:%d:%d" % [
			int(u.id), int(u.dono), u.tipo, u.tile.x, u.tile.y,
			int(u.movimentos), int(u.vida),
		])
	var cs := cidades.duplicate()
	cs.sort_custom(func(a, b): return int(a.id) < int(b.id))
	for c in cs:
		var eds := []
		for ed_id in c.get("edificios", []):
			eds.append(String(ed_id))
		eds.sort()
		partes.append("c%d:%d:%s:%d,%d:%d:%d:%d:%s:%d:%s" % [
			int(c.id), int(c.dono), c.nome, c.tile.x, c.tile.y, int(c.populacao), int(c.comida),
			int(c.vida), String(c.get("fila", "")), int(c.get("progresso", 0)), ",".join(eds),
		])
		partes.append("t%d:%d:%d:%s" % [
			int(c.id), int(c.get("raio", TERRITORIO.RAIO_INICIAL)),
			int(c.get("cultura_gasta", 0)),
			",".join(_casas_em_texto(c.get("tiles", []))),
		])
	for dono in pesquisa.keys():
		var p: Dictionary = pesquisa[dono]
		var concluidas: Array = p.concluidas.duplicate()
		concluidas.sort()
		partes.append("p%d:%s:%d:%s" % [int(dono), String(p.atual), int(p.acumulado), ",".join(concluidas)])
	partes.append("eventos=%d" % eventos.size())
	partes.append("lider=%s" % lider_atual)
	var tratado_assinatura: Dictionary = relacao.get("tratado", {})
	partes.append("diplomacia:guerra=%s:tratado=%s:%d:%d:segredo=%s" % [
		str(bool(relacao.get("guerra", false))), str(bool(tratado_assinatura.get("ativo", false))),
		int(tratado_assinatura.get("desde", 0)), int(tratado_assinatura.get("trava_ate", 0)),
		str(bool(relacao.get("segredo_revelado", false))),
	])
	var promessa: Dictionary = relacao.get("promessa", {})
	partes.append("promessa=%s:%d:%d:%s" % [
		String(promessa.get("tipo", "")), int(promessa.get("inicio", 0)),
		int(promessa.get("prazo", 0)), str(bool(relacao.get("promessa_fechada", false)))])
	var memoria := PackedStringArray()
	for bruto_memoria in relacao.get("memoria", []):
		var registro: Dictionary = bruto_memoria
		memoria.append("%s:%d:%d" % [
			String(registro.get("tipo", "")), int(registro.get("turno", 0)), int(registro.get("peso", 0))])
	memoria.sort()
	partes.append("memoria=" + ",".join(memoria))
	return "\n".join(partes)


func retrato() -> Dictionary:
	return {
		"semente": semente,
		"turno": turno,
		"jogadores": jogadores.duplicate(true),
		"unidades": unidades.duplicate(true),
		"cidades": cidades.duplicate(true),
		"pesquisa": pesquisa.duplicate(true),
		"eventos": eventos.duplicate(true),
		"lider": lider_atual,
		"relacao": relacao.duplicate(true),
		# Memória do mapa. O visível de agora não entra: ele é consequência da posição das
		# peças, e sai de graça quando o retrato volta pelo _recalcular_visao.
		"explorado": tiles_explorados(),
	}


# ------------------------------------------------------------------ salvar e carregar

# O retrato guarda Vector2i e chaves inteiras, que JSON não carrega. Para arquivo,
# toda casa vira {"x", "y"} e a volta converte de novo para Vector2i, senão a
# unidade carregada anda para a casa zero.
func retrato_para_arquivo() -> Dictionary:
	var r: Dictionary = retrato()
	r["largura"] = mapa.largura
	r["altura"] = mapa.altura
	r["proximo_id"] = _proximo_id
	for u in r["unidades"]:
		u["tile"] = _tile_para_dict(u["tile"])
	for c in r["cidades"]:
		c["tile"] = _tile_para_dict(c["tile"])
		var casas := []
		for casa_bruta in c.get("tiles", []):
			var casa: Vector2i = casa_bruta
			casas.append(_tile_para_dict(casa))
		c["tiles"] = casas
	# Lista de casas exploradas: sai como {"x", "y"} e volta pelo _dict_para_tile, senão o
	# JSON devolveria texto e a névoa carregada acharia que o mapa nunca foi visto.
	var vistas := []
	for casa_vista in r.get("explorado", []):
		vistas.append(_tile_para_dict(casa_vista))
	r["explorado"] = vistas
	return r


func _tile_para_dict(t) -> Dictionary:
	var casa: Vector2i = t
	return {"x": casa.x, "y": casa.y}


# Casas de uma cidade em texto ordenado, para a assinatura e para o save não dependerem
# da ordem em que o território cresceu.
func _casas_em_texto(lista) -> PackedStringArray:
	var casas := []
	for casa_bruta in lista:
		var casa: Vector2i = casa_bruta
		casas.append(casa)
	casas.sort_custom(func(a, b): return a.y < b.y or (a.y == b.y and a.x < b.x))
	var saida := PackedStringArray()
	for casa in casas:
		saida.append("%d,%d" % [casa.x, casa.y])
	return saida


func _dict_para_tile(d) -> Vector2i:
	if d is Vector2i:
		return d
	if d is Dictionary:
		return Vector2i(int(d.get("x", 0)), int(d.get("y", 0)))
	if d is Array and d.size() >= 2:
		return Vector2i(int(d[0]), int(d[1]))
	return Vector2i.ZERO


func _lista_de_strings(lista) -> Array:
	var saida := []
	for item in lista:
		saida.append(String(item))
	return saida


# Relação que volta do arquivo: o JSON devolve número como float e chave como texto, então
# cada campo é reescrito no tipo que o módulo de diplomacia espera. Campo que falta recebe
# o valor neutro em vez de derrubar o carregamento.
func _relacao_do_arquivo(salva: Dictionary, lider_id: String, turno_atual: int) -> Dictionary:
	var relacao_nova: Dictionary = DIPLOMACIA.nova_relacao(lider_id, turno_atual)
	var memoria := []
	for bruto in salva.get("memoria", []):
		if typeof(bruto) != TYPE_DICTIONARY:
			continue
		var r: Dictionary = bruto
		memoria.append({
			"tipo": String(r.get("tipo", "")), "turno": int(r.get("turno", 0)),
			"peso": int(r.get("peso", 0)), "texto": String(r.get("texto", "")),
		})
	while memoria.size() > DIPLOMACIA.MEMORIA_MAX:
		memoria.pop_front()
	relacao_nova["memoria"] = memoria
	var promessa: Dictionary = salva.get("promessa", {})
	relacao_nova["promessa"] = promessa.duplicate(true) if not promessa.is_empty() else {}
	var tratado: Dictionary = salva.get("tratado", {})
	relacao_nova["tratado"] = {
		"ativo": bool(tratado.get("ativo", false)),
		"desde": int(tratado.get("desde", 0)),
		"trava_ate": int(tratado.get("trava_ate", 0)),
	}
	relacao_nova["opiniao"] = clampi(int(salva.get("opiniao", DIPLOMACIA.OPINIAO_INICIAL)),
		DIPLOMACIA.OPINIAO_MIN, DIPLOMACIA.OPINIAO_MAX)
	relacao_nova["guerra"] = bool(salva.get("guerra", false))
	relacao_nova["segredo_revelado"] = bool(salva.get("segredo_revelado", false))
	relacao_nova["ultimo_tributo"] = int(salva.get("ultimo_tributo", 0))
	relacao_nova["ultima_acao"] = int(salva.get("ultima_acao", 0))
	return relacao_nova


# Devolve verdadeiro só quando a partida voltou inteira. O mapa é regerado da
# semente porque ele não é estado, é consequência dela.
func carregar_retrato(novo: Dictionary) -> bool:
	if novo.is_empty():
		return false
	if not _carregar_catalogos():
		return false
	semente = int(novo.get("semente", 0))
	mapa = MAPA.new()
	mapa.gerar(semente, int(novo.get("largura", 34)), int(novo.get("altura", 24)))
	turno = int(novo.get("turno", 1))

	jogadores = []
	for j in novo.get("jogadores", []):
		var jd: Dictionary = j
		jogadores.append({
			"id": int(jd.get("id", 0)), "nome": String(jd.get("nome", "")),
			"cor": String(jd.get("cor", "")), "ouro": int(jd.get("ouro", 0)),
			"ciencia": int(jd.get("ciencia", CIENCIA_BASE)),
			"cultura": int(jd.get("cultura", CULTURA_BASE)),
			# Save antigo não tem o placar acumulado: nesse caso ele começa no saldo, para
			# a partida carregada não perder o caminho da vitória cultural já andado.
			"cultura_total": int(jd.get("cultura_total", int(jd.get("cultura", CULTURA_BASE)))),
		})

	unidades = []
	for u in novo.get("unidades", []):
		var ud: Dictionary = u
		unidades.append({
			"id": int(ud.get("id", 0)), "dono": int(ud.get("dono", 0)),
			"tipo": String(ud.get("tipo", "")), "tile": _dict_para_tile(ud.get("tile", {})),
			"movimentos": int(ud.get("movimentos", 0)),
			"movimentos_max": int(ud.get("movimentos_max", MOVIMENTOS_PADRAO)),
			"vida": int(ud.get("vida", COMBATE.VIDA_MAX)),
			"forca": int(ud.get("forca", 0)), "alcance": int(ud.get("alcance", 1)),
		})

	cidades = []
	for c in novo.get("cidades", []):
		var cd: Dictionary = c
		var centro := _dict_para_tile(cd.get("tile", {}))
		var casas := []
		for casa_bruta in cd.get("tiles", []):
			casas.append(_dict_para_tile(casa_bruta))
		if casas.is_empty():
			# Arquivo da versão 1: aceita o que sabia (o centro) e reconstrói o raio 1,
			# em vez de inventar território que a partida antiga não tinha.
			casas = TERRITORIO.tiles_validos(mapa, centro, TERRITORIO.RAIO_INICIAL)
		cidades.append({
			"id": int(cd.get("id", 0)), "dono": int(cd.get("dono", 0)),
			"nome": String(cd.get("nome", "")), "tile": centro,
			"populacao": int(cd.get("populacao", 1)), "comida": int(cd.get("comida", 0)),
			"vida": int(cd.get("vida", COMBATE.vida_de_cidade(1))),
			"fila": String(cd.get("fila", "")), "progresso": int(cd.get("progresso", 0)),
			"edificios": _lista_de_strings(cd.get("edificios", [])),
			"travada": bool(cd.get("travada", false)),
			"tiles": casas,
			"raio": int(cd.get("raio", TERRITORIO.RAIO_INICIAL)),
			"cultura_gasta": int(cd.get("cultura_gasta", 0)),
		})

	# Memória do mapa: arquivo versão 3 traz as casas já vistas; arquivo versão 1 e 2 não
	# traz, e aí a névoa nasce só com o que a visão do momento cobre. O arquivo antigo não
	# guardava o que o jogador já tinha visto, e inventar mapa seria mentir para ele.
	# O filtro do mapa vale aqui também: arquivo gravado antes do conserto pode ter trazido
	# coordenada fora da grade, e casa que não existe não pode voltar para o conjunto.
	explorado_do_jogador = {}
	for vista_bruta in novo.get("explorado", []):
		explorado_do_jogador[_dict_para_tile(vista_bruta)] = true
	explorado_do_jogador = _so_casas_do_mapa(explorado_do_jogador)
	_recalcular_visao()

	# Chave de dicionário vira texto no JSON, e a simulação procura por inteiro.
	pesquisa = {}
	var salva: Dictionary = novo.get("pesquisa", {})
	for chave in salva.keys():
		var p: Dictionary = salva[chave]
		# A chave chega inteira do retrato em memória e texto do JSON, então str() serve
		# para os dois casos (o construtor String() não aceita inteiro no Godot 4.7).
		pesquisa[int(str(chave))] = {
			"atual": String(p.get("atual", "")),
			"acumulado": int(p.get("acumulado", 0)),
			"concluidas": _lista_de_strings(p.get("concluidas", [])),
		}

	eventos = []
	for e in novo.get("eventos", []):
		eventos.append(Dictionary(e).duplicate(true))

	# Diplomacia: save antigo não traz relação, e nesse caso ela nasce neutra com o líder
	# sorteado da semente, para a partida carregada não ficar sem tela de diplomacia.
	var lider_salvo := String(novo.get("lider", ""))
	if lider_salvo == "" or not lideres.has(lider_salvo):
		_escolher_lider()
	else:
		lider_atual = lider_salvo
	var relacao_salva: Dictionary = novo.get("relacao", {})
	if relacao_salva.is_empty() or lider_atual == "":
		relacao = DIPLOMACIA.nova_relacao(lider_atual, turno) if lider_atual != "" else {}
	else:
		relacao = _relacao_do_arquivo(relacao_salva, lider_atual, turno)

	var maior := 0
	for u in unidades:
		maior = maxi(maior, int(u.id))
	for c in cidades:
		maior = maxi(maior, int(c.id))
	_proximo_id = maxi(int(novo.get("proximo_id", 1)), maior + 1)
	return not jogadores.is_empty() and not unidades.is_empty()
