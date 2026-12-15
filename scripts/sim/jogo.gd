extends RefCounted
# Estado do jogo, sem nó, sem malha e sem interface.
# Tudo entra por comando e sai por estado: mesma semente e mesmos comandos produzem a mesma assinatura.
# A view (main.gd) lê este objeto e desenha; ela não guarda verdade nenhuma.

const MAPA := preload("res://scripts/sim/mapa.gd")
const COMBATE := preload("res://scripts/sim/combate.gd")
const TERRITORIO := preload("res://scripts/sim/territorio.gd")
const MELHORIAS := preload("res://scripts/sim/melhorias.gd")
const RECURSOS := preload("res://scripts/sim/recursos.gd")
const MARAVILHAS := preload("res://scripts/sim/maravilhas.gd")
const PROMOCOES := preload("res://scripts/sim/promocoes.gd")
const POLITICAS := preload("res://scripts/sim/politicas.gd")
const DOUTRINAS := preload("res://scripts/sim/doutrinas.gd")
const DOURADA := preload("res://scripts/sim/dourada.gd")
const GRANDES := preload("res://scripts/sim/grandes_pessoas.gd")
const BARBAROS := preload("res://scripts/sim/barbaros.gd")
const EMBARQUE := preload("res://scripts/sim/embarque.gd")
const CIDADES_ESTADO := preload("res://scripts/sim/cidades_estado.gd")
const IA_RIVAL := preload("res://scripts/sim/ia_rival.gd")
const VITORIA := preload("res://scripts/sim/vitoria.gd")
const DIPLOMACIA := preload("res://scripts/sim/diplomacia.gd")
const VISAO := preload("res://scripts/sim/visao.gd")
const TECNOLOGIAS := preload("res://scripts/sim/tecnologias.gd")
const ARQUIVO_TECNOLOGIAS := "res://data/sim/tecnologias.json"
const ARQUIVO_UNIDADES := "res://data/sim/unidades.json"
const ARQUIVO_UNIDADES_EXCLUSIVAS := "res://data/sim/unidades-exclusivas.json"
const ARQUIVO_EDIFICIOS := "res://data/sim/edificios.json"
const ARQUIVO_MARAVILHAS := "res://data/sim/maravilhas.json"
const ARQUIVO_LIDERES := "res://data/sim/lideres.json"
# Nação e líder passaram a ser dados separados: povos.json diz quais são os oito povos (cor,
# emblema, unidade exclusiva) e lideres.json diz quem os lidera, dois líderes por povo. O
# arquivo de povos é opcional de propósito: sem ele o jogo monta um povo por líder, que é
# exatamente o comportamento antigo, e é assim que um projeto sem povos.json continua rodando.
const ARQUIVO_POVOS := "res://data/sim/povos.json"

# A interface joga pelo jogador 0; os outros donos (1 até numero_de_donos() - 1) recebem
# ordens da IA no fim do turno. DONO_RIVAL é o primeiro deles e continua sendo o nome usado
# onde o código antigo falava de um adversário só.
const DONO_DA_VEZ := 0
const DONO_RIVAL := 1
# Dono das peças bárbaras: fora do índice de jogadores, para a dívida e a cura não tentarem
# cobrar nem fechar a vida delas.
const DONO_BARBARO := -1
# Dono das cidades-estado e da guarnição delas: fora do índice de jogadores, como o bárbaro,
# para a manutenção, a dívida e a cura não cobrarem quem não tem império. Fica em -2 para o
# ataque saber que a guerra contra a cidade-estado não é guerra contra povo nenhum.
const DONO_CIDADE_ESTADO := -2
# Civil desprotegida na mira do bárbaro: sem peça de combate do mesmo dono a até esta distância.
const RAIO_PROTECAO_CIVIL := 2
# Teto de donos por partida. Seis cabe no mapa normal e no grande com folga medida em
# teste_sim (as seis âncoras de início ficam a 6 casas ou mais entre si); o mapa pequeno
# aceita quatro, e quem decide é `maximo_de_donos`, não este número.
const MAX_JOGADORES := 6
# Âncoras de início por dono, em fração do mapa. As duas primeiras são as de sempre e a
# busca delas não mudou: partida de dois donos nasce nas mesmas duas casas de antes. As
# outras quatro existem para os donos 2 a 5, e o distanciamento entre elas é conferido.
const ALVOS_DOS_INICIOS := [
	Vector2(0.5, 0.5),
	Vector2(0.88, 0.72),
	Vector2(0.12, 0.45),
	Vector2(0.78, 0.18),
	Vector2(0.22, 0.82),
	Vector2(0.92, 0.92),
]
# Distância mínima, em casas de hexágono, entre dois inícios. É o mesmo piso que
# teste_sim já cobrava dos dois inícios antigos, agora valendo para todos os donos.
const DISTANCIA_MINIMA_DOS_INICIOS := 6

const OURO_BASE := 2
const CIENCIA_BASE := 2
const CULTURA_BASE := 1
const MOVIMENTOS_PADRAO := 2
# Teto de custo da rota agendada. A ordem de movimento vale para qualquer destino do mapa, e não
# só para o que cabe no movimento do turno, então a busca de rota não pode usar o movimento como
# alcance. O número é folgado de propósito: quem limita o passo do turno é o movimento da unidade.
const ALCANCE_DA_ROTA := 1 << 30
const CUSTO_CRESCIMENTO_BASE := 10
const CUSTO_CRESCIMENTO_PASSO := 6
const CURA_POR_TURNO := 5
const TURNO_LIMITE := 300
# Limite do nome que o jogador dá à cidade. Vinte e quatro caracteres cabem na linha do painel
# sem reticências: "Mênfis do Nilo Acima" tem 21 e passa, um parágrafo não passa.
const LIMITE_NOME_DE_CIDADE := 24
# Caracteres que o jogador pode digitar no nome da cidade: letra, número, espaço, hífen e
# apóstrofo. A lista é explícita porque GDScript não tem "é letra": o teste é de pertinência, e
# deixa de fora o que não é nome (barra, dois-pontos, cifrão, emoji, sinal de menor).
const CARACTERES_DO_NOME := "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 -'áàâãäéèêëíìîïóòôõöúùûüçñÁÀÂÃÄÉÈÊËÍÌÎÏÓÒÔÕÖÚÙÛÜÇÑ"
# Custo de uma casa de água para quem anda na água. A tabela de terreno cobra zero da água de
# propósito (cidade não tira comida do mar), mas para o navio ela é o caminho: sem este piso a
# rota do navio custa zero e a caminhada nunca anda, porque custo zero é rota inválida.
const CUSTO_NAVIO := 1
# A defesa do edifício saiu do código na fase 11: Muralha e Quartel declaram `defesa` no
# dado, que é o campo que faltava no esquema. Ver docs/estudio/24-contrato-fase-11.md. Regra de
# 10/12/2026: esse bônus só conta para a cidade que se defende, ou seja, com Muralha erguida ou
# com unidade de combate na própria casa.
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

# Nomes de cidade de emergência, para um povo sem lista no arquivo: antes esta era a única
# lista, e o resultado era o Brasil fundar Roma. Hoje cada povo tem a sua em povos.json, na
# ordem em que nascem as cidades, e é ela que manda.
const NOMES := [
	"Roma", "Ur", "Atenas", "Tebas", "Cartago", "Mênfis",
	"Babilônia", "Nínive", "Esparta", "Corinto", "Tiro", "Susa",
]
# Nomes das oito cidades-estado, na ordem em que nascem no mapa. Lista própria, fora dos nomes
# de cidade dos povos, para o jogador nunca fundar uma cidade com o nome de uma cidade-estado
# que ainda está por achar e para as duas listas poderem mudar sem se atropelar.
const NOMES_DE_CIDADES_ESTADO := [
	"Genebra", "Ragusa", "Valletta", "Sidon", "Monaco", "Bruxelas", "Lassa", "Tiro",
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
# Maravilhas do mundo: id -> ficha de data/sim/maravilhas.json. O catálogo diz o que a obra exige
# e o que ela rende; a lista `maravilhas` abaixo diz quais já estão de pé e de quem são.
var catalogo_maravilhas := {}
# Maravilhas erguidas no mundo, na ordem em que ficaram de pé: {"id", "dono", "cidade", "turno"}.
# É a fonte única do "já construída", porque maravilha é única no MAPA e não por dono: erguida por
# um, sai da lista de todo mundo. Edifício com peca_unica é o contrário, uma por dono.
var maravilhas := []
var lideres := {}
# Povos do catálogo, no formato {id_da_nacao: {...}} com nome, cor, emblema, resumo e a lista
# de líderes. Sem povos.json o dicionário nasce com um povo por líder e o id do povo é o id do
# líder, que é o que mantém a partida antiga igual nos testes e nos arquivos salvos.
var povos := {}
# Unidade exclusiva por NACAO, no formato {nacao: {id_da_base: id_da_exclusiva}}. É o que faz a
# lista de produção trocar a base pela exclusiva em vez de oferecer as duas. O nome "povo" do
# dicionário é o do conceito; o que era ambíguo era o VALOR da chave, que guardava id de líder
# e agora guarda id de nação.
var exclusivas_por_povo := {}
# Tecnologia que libera cada unidade, no formato {id_da_unidade: id_da_tecnologia}. Ela não vem
# de um campo da unidade: vem da lista "desbloqueia" da tecnologia, que já era a fonte da
# verdade do painel de pesquisa. Unidade fora de todas as listas é unidade de largada, e é o
# caso do guerreiro, do colono e do batedor. A exclusiva herda a tecnologia da base que
# substitui, senão a unidade de um povo nasceria liberada no primeiro turno.
var tecnologia_da_unidade := {}
# Líder do outro lado da partida, o dono 1. Mantém o nome antigo porque a tela e os testes o
# leem assim; é o mesmo que lider_do_dono(DONO_RIVAL).
var lider_atual := ""
# Nação e líder do jogador 0. Antes desta fase o jogador não tinha povo: o único líder da
# partida era o do adversário. Agora os dois lados têm um, e é pela nação que a barra do topo
# escreve o nome e pela unidade exclusiva que o povo entra na produção.
var povo_jogador := ""
var lider_jogador := ""
# Nações dos outros donos, na ordem dos donos 1, 2, 3... O líder de cada um sai de
# lider_do_dono, que devolve o padrão da nação quando ninguém escolheu um nome.
var oponentes: Array[String] = []
var relacao := {}
# Relação diplomática por dono: {dono: relação com o jogador}. A chave 1 é o mesmo OBJETO do
# campo `relacao`, e isso é de propósito: a tela e os testes mexem em `relacao` direto, e a
# mudança precisa aparecer na relação por dono sem cópia nenhuma para sincronizar.
var relacoes := {}
# Donos que o jogador já encontrou no mapa: {dono: true}. Enquanto o dono não está aqui, o
# HUD não escreve nem o povo nem o líder dele, e a tela de diplomacia não abre: descobrir
# quem são os outros povos é parte da partida, e o nome não pode sair no primeiro turno.
var contatos := {}
# Passo a passo do último `avancar_turno`: um item por dono da IA, na ordem em que jogaram,
# com o que cada um fez. É o que o HUD usa para mostrar de quem é a vez. Nasce vazio e é
# reescrito a cada turno; não vai para o arquivo, porque é leitura do turno, não estado.
var passos_do_turno := []
# Silêncio dos encontros durante a carga de partida: o save pode revelar contato que o
# jogador já tinha, e reapresentar o povo a cada F9 seria mentira.
var _mudo := false
# Pedidos da tela de partida nova: o líder, o povo do jogador e os oponentes. Vazio quer dizer
# sorteio pela semente, que é o comportamento antigo e o dos testes de três argumentos.
var lider_pedido := ""
var povo_pedido := ""
var oponentes_pedidos: Array[String] = []
# Contagem de oponentes pedida no lugar da lista, para a tela poder oferecer "seis jogadores"
# sem nomear os cinco. Negativo quer dizer "não pedi contagem, use a lista ou o padrão".
var quantos_oponentes := -1

# Tamanhos oferecidos na tela de partida nova, em casas. O normal é o mapa que o jogo
# sempre usou; os outros dois existem para a partida durar menos ou mais.
const TAMANHOS_DE_MAPA := {
	"pequeno": Vector2i(24, 18),
	"normal": Vector2i(34, 24),
	"grande": Vector2i(44, 30),
}
var eventos := []
# Guerra entre dois povos que não são o jogador, para o aviso do mundo: chave "menor:maior"
# com o turno do primeiro golpe e o do último. Sem ela o dono não teria como saber que dois
# outros povos se declararam guerra, que é um dos quatro avisos que ele pediu pelo nome.
var guerras_dos_outros := {}
# Povos que perderam a última cidade e a última peça: o aviso de eliminado sai uma vez por povo.
var eliminados := []
# Acampamentos bárbaros em pé: {id, tile, era, turno_da_unidade}. A era é a do mundo no
# nascimento e não troca depois; o turno_da_unidade marca quando saiu a última peça.
var acampamentos := []
# Cidades-estado do mundo: {id, tipo, nome, tile, territorio, vida, guarnicao}. O tile é o
# centro; o territorio são as 7 casas do raio 1; a guarnicao é o id da unidade que defende a
# cidade. Não entram em `cidades` de propósito: cidade-estado não produz, não cresce e não tem
# império, então a lista dos povos ficaria cheia de dono -2 sem capital para conferir.
var cidades_estado := []
# Influência do jogador sobre cada cidade-estado: ce_influencia[dono][id_da_ce] = decimal. Nasce
# vazio; primeiro contato cria a entrada com 0. Amizade começa em 10, aliança em 25, e o
# decaimento de 1 por turno corrói a influência de quem não presenteia. É decimal para a política
# que reduz o decaimento em 25% não zerar o efeito da redução ao longo dos turnos.
var ce_influencia := {}
# Cidades-estado que o dono já avistou: ce_conhecidas[id_da_ce] = true. Só depois de avistada a
# cidade-estado aparece, como no Civ V, e só conhecida ela pode receber presente e pagar bônus.
var ce_conhecidas := {}
# Missões de cada cidade-estado conhecida: ce_missoes[id_da_ce] = {tipo, progresso, concluida};
# a de recurso guarda ainda "conectados", o conjunto de recursos da revelação, que o save v7
# preserva para o primeiro turno depois de carregar não concluir a missão sozinha.
# Nascem na revelação, escolhidas pelo resto do id (determinístico): destruir acampamento, conectar
# recurso ou matar bárbaros perto da fronteira. Cada missão paga influência quando concluída.
var ce_missoes := {}
# Opção de mapa "bárbaros furiosos": dobra a chance de acampamento e reduz o ritmo de peça.
var barbaros_furiosos := false
# Turnos sem golpe depois dos quais dois povos da IA fazem as pazes. A paz precisa de uma
# regra, porque entre eles não existe tela de diplomacia; a prova de tools/teste_eventos.gd
# cobre o prazo.
const PAZ_DOS_OUTROS_APOS := 6
var _proximo_id := 1

# Névoa de guerra do jogador, e só dele. O adversário continua jogando com o retrato
# inteiro: dar visão limitada a ele mudaria o balanceamento medido em
# docs/estudio/21-relatorio-balance.md, e essa conta não é desta fase. A divergência
# está registrada na seção 6 do docs/estudio/28-contrato-fase-15.md.
# Chave dos dois dicionários é Vector2i da casa, valor é true. O visível é recalculado
# a cada mudança de peça; o explorado só cresce e é o que vai para o arquivo salvo.
var visivel_do_jogador := {}
var explorado_do_jogador := {}

# Melhorias de terreno já erguidas: chave Vector2i da casa, valor o id de data/sim/melhorias.json.
# Casa fora do dicionário é casa sem melhoria. O trabalhador é quem ergue, e a obra fica guardada
# na unidade (obra_id, obra_turnos, obra_casa) enquanto os turnos não fecham.
var melhorias_das_casas := {}
# Catálogo de melhorias carregado no iniciar: id -> dado. Vazio quer dizer catálogo ausente, e aí
# nenhuma obra é aceita, porque sem dado não existe melhoria para erguer.
var catalogo_melhorias := {}

# Metade do retrato do rival que não depende do dono: terreno e vizinhança de cada casa. O mapa só
# muda no `gerar`, então a chave guarda semente e tamanho, que é o que identifica um mapa gerado.
# Sem esta memória, cada dono pagava a varredura de largura x altura e as seis leituras de vizinho
# por casa a cada turno, que era o custo mais caro do retrato.
var _retrato_terreno := {}
var _retrato_vizinhos := {}
var _retrato_chave := Vector3i(-1, 0, 0)

# Memória do rendimento das casas dentro do bloco dos donos do `avancar_turno`, e só dele. No
# bloco a melhoria de terreno não muda e o mapa não muda, então o rendimento das casas de uma
# cidade só depende da população e do raio: é isso que a chave guarda. Fora do bloco a conta é a
# de sempre, porque quem escreve a memória limpa no começo e no fim do bloco.
var _casas_do_bloco := {}
# A memória acima só existe acesa dentro do bloco dos donos. Fora dele a conta é sempre a do
# estado atual, porque nada de fora do bloco pode escrever nem ler o que ficou guardado.
var _memoria_das_casas_acesa := false
# Os extras das melhorias na forma que territorio.gd espera, montados uma vez por bloco. A
# montagem percorre todas as melhorias do mundo e antes acontecia uma vez por cidade que
# errava a memória das casas; dentro do bloco a melhoria não muda, então vale a mesma guarda
# da memória acima e ele morre junto com ela.
var _extras_do_bloco := {}

# Metade do retrato do rival que não fala de quem pergunta: a grade de casas (dono, terreno,
# melhoria, centro). Ela só muda em quatro pontos conhecidos do turno, e cada um deles avança
# `_visao_versao`. Com a versão igual, os donos do turno compartilham a mesma grade em vez de
# cada um pagar a varredura do mapa inteiro: é a conta mais cara da visão, e a resposta é a
# mesma para todos, porque a grade não depende de quem pergunta. O contrato é o de `vizinhos`:
# o retrato é somente leitura, e quem recebe não escreve na grade.
var _visao_versao := 0
var _visao_versao_da_grade := -1
var _visao_grade := {}

# Censo de distância até a cidade mais próxima, do plano da IA. Depende só de onde estão as
# cidades no mapa, e é isso que deixa ele valer para os cinco donos do turno em vez de um:
# a conta é a mesma busca em largura do mapa inteiro, feita uma vez por versão da geometria.
var _visao_mapa_de_cidades := {}
var _visao_mapa_de_cidades_versao := -1

# Distância em passos de vizinhança por casa de origem, do plano da IA. Só depende da topologia
# do mapa, que não muda depois de gerado: vale para o turno inteiro e para os turnos seguintes,
# e é descartada quando o mapa nasce e quando um retrato é carregado. A busca é a conta cara do
# plano, e a mesma peça parada, a mesma cidade e o mesmo alvo de marcha não pagam de novo.
# O teto de casas guardadas é da IA, que é quem escreve nela: TETO_DA_MEMORIA_DE_PASSOS.
var _passos_do_mapa := {}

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
# Modo construção, o do Civ V: a vitória por ciência vira corrida de obras erguidas nas
# cidades, e não contagem de tecnologias. Nasce desligado aqui e ligado na tela de partida
# nova, para a partida criada por ferramenta e pelos testes antigos continuar com o fim
# medido na fase 10. `obras_da_vitoria` vazio vale a lista do módulo de vitória.
var vitoria_por_construcao := false
var obras_da_vitoria: Array = []
# Modelo da vitória por cultura, preso na partida: "cultura_900" é o placar acumulado e
# "influencia_por_rival" é a influência sobre cada rival fechada pela Utopia. Fica em campo
# porque virar a chave do JSON no meio de uma partida em curso mudaria a regra debaixo do
# jogador, e o save guarda o modelo com que a partida começou. Vazio vale o modelo do JSON.
var modelo_de_vitoria := ""
# Dificuldade do rival: "branda", "normal" ou "dura". Guardada na partida pelo mesmo motivo do
# modelo de vitória, e sem ela a IA joga no normal, que é o comportamento medido até aqui. A
# conta de cada nível mora em ia_rival.gd; aqui só se guarda a escolha e se repassa ao plano.
# Ressalva 6 do dono: a IA estava agressiva demais e ele pediu um seletor.
var dificuldade_do_rival := IA_RIVAL.DIFICULDADE_PADRAO
# Dois lados sem cidade e sem colono não têm como voltar ao jogo; fechar na hora
# evita arrastar até o limite de 300 turnos, que era o que acontecia.
var fim_imediato_por_legado := true
# Bônus somado de política social e doutrina, por dono. São dezoito chaves lidas por cidade, por
# turno e por combate; somar de novo a cada leitura seria caro e a soma só muda quando alguém
# adota alguma coisa, então ela fica guardada e é jogada fora a cada escolha.
var _bonus_das_escolhas := {}

# Era dourada por dono: turnos que faltam, quantas já ocorreram (o limiar sobe 3 a cada uma) e há
# quantos turnos a última terminou, com -1 em "nunca houve". A conta mora em dourada.gd, que não
# guarda estado; quem guarda é este dicionário.
var douradas := {}

# Grandes pessoas por dono: os pontos de cada tipo, quantas do tipo já nasceram, as que estão na
# mão esperando uso, os generais vivos no mapa e o contador do rodízio. A conta mora em
# grandes_pessoas.gd, que também não guarda estado.
var grandes := {}


# ------------------------------------------------------------------ ciclo de vida

# `config` é o que a tela de partida nova manda: `{"povo_jogador": "<id de nação>",
# "lider": "<id de líder>", "oponentes": ["<id de nação>", ...]}`. `oponentes` também aceita um
# número, que pede essa quantidade de adversários e deixa os nomes para o sorteio. Chave
# ausente ou id desconhecido volta ao sorteio pela semente, então quem chama com três
# argumentos, como todos os testes antigos, não vê diferença nenhuma: dois donos, um oponente.
func iniciar(semente_nova: int, largura := 34, altura := 24, config := {}) -> bool:
	if not _carregar_catalogos():
		return false
	largura = maxi(12, largura)
	altura = maxi(10, altura)
	# Os pedidos são lidos e conferidos antes de qualquer coisa ser apagada: pedido impossível
	# devolve false com a partida anterior inteira, em vez de deixar meia partida nova no lugar.
	lider_pedido = String(config.get("lider", ""))
	povo_pedido = String(config.get("povo_jogador", ""))
	# O modo de vitória só é tocado quando a configuração pede: a partida criada por código
	# já o define no campo, como faz com `meta_de_ciencia`, e `iniciar` não pode zerar isso.
	# A tela de partida nova manda `vitoria_construcao: true`.
	if config.has("vitoria_construcao"):
		vitoria_por_construcao = bool(config.get("vitoria_construcao"))
	if config.has("obras_da_vitoria"):
		obras_da_vitoria = []
		for bruto_obra in _lista_de_strings(config.get("obras_da_vitoria")):
			var id_obra := String(bruto_obra)
			if catalogo_edificios.has(id_obra) and not obras_da_vitoria.has(id_obra):
				obras_da_vitoria.append(id_obra)
	# O modelo da cultura é preso na partida como o modo de vitória: pedido válido na configuração
	# manda, campo já posto pela criação por código continua valendo, e sem nenhum dos dois vale
	# o modelo ligado no JSON. Assim a partida criada por ferramenta e pelos testes antigos vê o
	# modelo do arquivo, e a que começou com um modelo não troca de regra no meio.
	var modelo_pedido := String(config.get("modelo_vitoria", "")).strip_edges()
	if VITORIA.MODELOS_CONHECIDOS.has(modelo_pedido):
		modelo_de_vitoria = modelo_pedido
	elif not VITORIA.MODELOS_CONHECIDOS.has(modelo_de_vitoria):
		modelo_de_vitoria = VITORIA.modelo_ativo({})
	# Bárbaros furiosos: opção de mapa. Sem a chave, partida nova volta ao ritmo normal.
	barbaros_furiosos = bool(config.get("barbaros_furiosos", false))
	# Dificuldade do rival: pedido válido manda, e o que não for nível conhecido cai no normal,
	# porque partida criada por ferramenta e teste antigo não traz a chave.
	if config.has("dificuldade"):
		dificuldade_do_rival = IA_RIVAL.dificuldade_de_configuracao(config.get("dificuldade"))
	oponentes_pedidos = []
	quantos_oponentes = -1
	var pedido_de_oponentes = config.get("oponentes", [])
	if typeof(pedido_de_oponentes) == TYPE_INT or typeof(pedido_de_oponentes) == TYPE_FLOAT:
		quantos_oponentes = int(pedido_de_oponentes)
	elif typeof(pedido_de_oponentes) == TYPE_ARRAY:
		for bruto in pedido_de_oponentes:
			var nacao := povo_do_dado(String(bruto))
			if nacao != "" and not oponentes_pedidos.has(nacao):
				oponentes_pedidos.append(nacao)
	elif typeof(pedido_de_oponentes) == TYPE_STRING and String(pedido_de_oponentes) != "":
		var so := povo_do_dado(String(pedido_de_oponentes))
		if so != "":
			oponentes_pedidos.append(so)
	var total := _total_de_donos(largura, altura)
	if total <= 0:
		return false
	# Daqui para baixo o número de donos é o que vai valer, e o sorteio recebe o mesmo número
	# para não completar oponente que o pedido não pediu.
	quantos_oponentes = total - 1
	while oponentes_pedidos.size() > quantos_oponentes:
		oponentes_pedidos.pop_back()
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
	melhorias_das_casas = {}
	acampamentos = []
	cidades_estado.clear()
	ce_influencia = {}
	ce_conhecidas = {}
	ce_missoes = {}
	_memoria_das_casas_acesa = false
	_casas_do_bloco.clear()
	_extras_do_bloco.clear()
	# Mapa novo a partir daqui: a memória da visão e a dos passos do plano são do mapa velho.
	_visao_versao += 1
	_visao_versao_da_grade = -1
	_visao_grade = {}
	_passos_do_mapa.clear()

	mapa = MAPA.new()
	mapa.gerar(semente, largura, altura)

	jogadores = []
	# Escolha de política e de doutrina zera junto com a lista de jogadores: a soma guardada é
	# derivada dela, e um cache que sobrevive ao recomeço aplicaria a escolha da partida anterior.
	_bonus_das_escolhas.clear()
	# Era dourada e grandes pessoas zeram junto: são estado da partida que acabou, e um jogo que
	# começa de novo não herda era em curso nem pessoa na mão.
	douradas = {}
	grandes = {}
	for i in range(total):
		# O nome do dono é o nome da nação, escrito por _nomear_os_povos logo abaixo; "Jogador" e
		# "Rival" são só o rascunho de quem ainda não tem povo (projeto sem catálogo de líderes).
		jogadores.append({
			"id": i, "nome": "Jogador" if i == 0 else "Rival",
			"cor": "verde" if i == 0 else "vermelho",
			"ouro": 20, "ciencia": CIENCIA_BASE, "cultura": CULTURA_BASE, "cultura_total": CULTURA_BASE,
			# Política social e doutrina adotadas, na ordem da escolha. Ficam no jogador, como a
			# pesquisa, porque o arquivo salvo grava o jogador inteiro e a partida carregada tem
			# de voltar com as escolhas que o dono fez.
			"politicas": [], "doutrinas": [],
		})
	for j in jogadores:
		# A pesquisa nasce sem escolha. Quem escolhe é o jogador, pela ordem "pesquisar", e o
		# adversário, pelo plano da IA no fim do turno. Sem escolha o turno não acumula ciência, e
		# é isso que faz a escolha valer alguma coisa. "progresso" guarda a ciência que ficou
		# parada em cada nó que o jogador largou: trocar de pesquisa ou cancelar não perde nada.
		pesquisa[j.id] = {"atual": "", "acumulado": 0, "progresso": {}, "concluidas": []}

	# Todo lado tem povo: o jogador o que ele escolheu na tela de partida nova, os outros os
	# que a semente sortear, e nenhum repete. É o povo que decide a unidade exclusiva de cada
	# lado e o nome escrito na barra do topo.
	_escolher_lider()
	_nomear_os_povos()
	_abrir_relacoes()
	# Ninguém se apresenta de saída: os outros povos existem, mas quem são só se descobre
	# encontrando.
	contatos = {}
	passos_do_turno = []
	guerras_dos_outros = {}
	eliminados = []
	# A abertura não publica aviso nenhum, e isso é decisão de tela, não esquecimento: o
	# primeiro turno chegava com três cartões empilhados (outro povo, composição inicial e
	# "escolha uma pesquisa"), todos sobre coisas que o jogador ainda não tinha feito. O
	# "outro povo" virou uma linha no rodapé do cartão do tutorial, e a composição inicial e a
	# pesquisa são o assunto dos dois primeiros passos dele. Medido: 0 cartões no turno 1 e
	# 0,00% dos cartões da partida até o turno 3.

	var inicios := _inicios(mini(total, ALVOS_DOS_INICIOS.size()))
	for i in range(inicios.size()):
		var p: Vector2i = inicios[i]
		_criar_unidade(i, "colono", p, 2)
		# Guerreiro em casa vizinha livre. A regra da casa até permite uma peça de combate e uma
		# civil juntas, mas a busca do clique devolve só uma peça por casa e é a de combate que
		# vem primeiro: o colono empilhado ficaria inalcançável pelo ponteiro. A abertura
		# continua separando as duas peças.
		var vizinha: Array = _tile_livre_proximo(p)
		var casa_guerreiro: Vector2i = vizinha[0] if not vizinha.is_empty() else p
		_criar_unidade(i, "guerreiro", casa_guerreiro, 2)
	# As cidades-estado nascem depois das peças iniciais: a guarnição entra na lista de unidades
	# sem disputar casa com colono nem guerreiro, e o mapa já tem os inícios para medir a distância.
	_gerar_cidades_estado(inicios)
	# A partida nasce com a névoa fechada fora do alcance das duas peças iniciais.
	_recalcular_visao()
	return true


# As oito cidades-estado, colocadas na geração do mapa. A ordem das casas é a do próprio mapa
# (terrenos_passaveis), então mesma semente e mesmo tamanho produzem as mesmas oito: é o que a
# assinatura do estado precisa para continuar determinística.
func _gerar_cidades_estado(inicios: Array) -> void:
	var tipos: Array[String] = [
		"cultural", "cultural", "cultural",
		"mercantil", "mercantil", "mercantil",
		"militarista", "militarista",
	]
	# Três costeiras e cinco interiores, uma costeira de cada tipo para o litoral não ficar
	# monotônico. A lista é paralela à de tipos: casa 0 (cultural), 3 (mercantil) e 6 (militarista)
	# nascem na costa, as outras no interior.
	var costeiras: Array[bool] = [true, false, false, true, false, false, true, false]
	for i in range(CIDADES_ESTADO.QUANTIDADE):
		var tipo: String = tipos[i]
		var costeira: bool = costeiras[i]
		var casa: Vector2i = _casa_para_cidade_estado(inicios, costeira)
		if casa == Vector2i(-1, -1):
			continue
		var territorio: Array = TERRITORIO.tiles_validos(mapa, casa, 1)
		var ce := {
			"id": i + 1,
			"tipo": tipo,
			"nome": NOMES_DE_CIDADES_ESTADO[i],
			"tile": casa,
			"territorio": territorio,
			"vida": COMBATE.vida_de_cidade(1),
			"guarnicao": -1,
			# Contador da unidade grátis do tipo militarista, por dono: ce.contador[dono] = turnos
			# que faltam. Nasce vazio e só começa a contar quando alguém vira amigo ou aliado.
			"contador": {},
		}
		ce["guarnicao"] = _criar_guarnicao_de_ce(ce)
		cidades_estado.append(ce)


# A casa da próxima cidade-estado: a primeira, na ordem do mapa, que respeita distância das
# capitais, distância das outras cidades-estado, costa ou interior e que não cai em cima de peça
# inicial. O luxo no território é preferido, não exigido: mapa sem luxo alcançável ainda assim
# enche as oito, e o contrato só promete o luxo quando a geografia dá.
func _casa_para_cidade_estado(inicios: Array, costeira: bool) -> Vector2i:
	var reserva := Vector2i(-1, -1)
	for casa_bruta in mapa.terrenos_passaveis():
		var casa: Vector2i = casa_bruta
		if not unidades_no_tile(casa).is_empty():
			continue
		if costeira != _tem_agua_ao_lado(casa):
			continue
		var longe_das_capitais := true
		for inicio_bruto in inicios:
			if _distancia_hex(casa, Vector2i(inicio_bruto)) < CIDADES_ESTADO.DISTANCIA_DA_CAPITAL:
				longe_das_capitais = false
				break
		if not longe_das_capitais:
			continue
		var longe_das_outras := true
		for ce in cidades_estado:
			if _distancia_hex(casa, Vector2i(ce.tile)) < CIDADES_ESTADO.DISTANCIA_ENTRE:
				longe_das_outras = false
				break
		if not longe_das_outras:
			continue
		if reserva == Vector2i(-1, -1):
			reserva = casa
		if _tem_luxo_na_territorio(casa):
			return casa
	return reserva


func _tem_luxo_na_territorio(p: Vector2i) -> bool:
	for casa_bruta in TERRITORIO.tiles_validos(mapa, p, 1):
		var casa: Vector2i = casa_bruta
		var recurso_id: String = mapa.recurso(casa)
		if not recurso_id.is_empty() and RECURSOS.eh_luxo(mapa.catalogo_recursos, recurso_id):
			return true
	return false


# A guarnição da cidade-estado: uma unidade de combate da era antiga, com a força do bárbaro da
# era, como manda o contrato. Não passa por _criar_unidade de propósito, porque o saqueador não
# existe no catálogo de unidades: a força, o alcance e o movimento vêm do módulo de bárbaros.
func _criar_guarnicao_de_ce(ce: Dictionary) -> int:
	var ficha: Dictionary = BARBAROS.tipo_da_era("antiga")
	var tipo_do_barbaro := String(ficha.get("id", ""))
	var forca: int = int(ficha.get("forca", 0))
	var alcance: int = int(ficha.get("alcance", 1))
	var movimento: int = int(ficha.get("movimento", 2))
	var id := _proximo_id
	_proximo_id += 1
	unidades.append({
		"id": id, "dono": DONO_CIDADE_ESTADO, "tipo": tipo_do_barbaro,
		"tile": ce.tile,
		"movimentos": movimento, "movimentos_max": movimento,
		"vida": COMBATE.VIDA_MAX,
		"forca": forca, "alcance": alcance,
		"rota": [], "motivo_parada": "",
		"obra_id": "", "obra_turnos": 0, "obra_casa": Vector2i(-1, -1),
		"xp": 0, "xp_barbaro": 0, "promocoes": [],
	})
	return id


# Teto de donos do tamanho de mapa, para a tela de partida nova perguntar antes de oferecer.
# Sai da área, não do nome do tamanho: 24x18 = 432 casas comportam quatro inícios a seis casas
# um do outro, e 34x24 = 816 comportam seis. O piso de 700 casas é o que separa os dois casos.
# Estático porque só depende do tamanho: a tela de partida nova pergunta o teto antes de existir
# partida, e a conta fica escrita uma vez só, sem a tela oferecer o que `iniciar` recusa.
static func maximo_de_donos(largura: int, altura: int) -> int:
	if largura * altura < 700:
		return 4
	return MAX_JOGADORES


# Quantos donos a partida vai ter, entre 2 e o teto do mapa. Zero quer dizer pedido impossível,
# e é o único caso em que `iniciar` devolve false: preferir recusar a partida a jogar com menos
# adversários do que a tela pediu, porque o pedido era o contrato.
func _total_de_donos(largura: int, altura: int) -> int:
	var teto := maximo_de_donos(largura, altura)
	var pedidos := quantos_oponentes
	if pedidos <= 0:
		pedidos = oponentes_pedidos.size()
	if pedidos <= 0:
		return 2
	if 1 + pedidos > teto:
		return 0
	return 1 + pedidos


# Inícios dos donos, na ordem dos donos. Os dois primeiros são os de sempre, com a mesma busca
# de antes (âncora por fração do mapa e menor distância), para a partida de dois donos nascer
# nas mesmas casas byte a byte. Do terceiro em diante quem manda é o distanciamento: a casa
# livre que maximiza a menor distância até os inícios já escolhidos, com a âncora desempatando
# e a primeira casa da varredura decidindo o empate total, que é o que mantém a semente
# determinística.
func _inicios(total := 2) -> Array:
	var livres: Array = mapa.terrenos_passaveis()
	if livres.size() < 2:
		return []
	var saida := []
	for i in range(mini(total, ALVOS_DOS_INICIOS.size())):
		var alvo: Vector2 = ALVOS_DOS_INICIOS[i]
		var melhor: Vector2i = livres[0]
		var melhor_dist := 99999.0
		if i < 2:
			for p in livres:
				var d := (Vector2(float(p.x) / float(mapa.largura), float(p.y) / float(mapa.altura)) - alvo).length()
				if d < melhor_dist - 0.0001:
					melhor_dist = d
					melhor = p
			if saida.has(melhor):
				melhor = livres[livres.size() - 1]
			saida.append(melhor)
			continue
		var melhor_afastamento := -1
		for p in livres:
			if saida.has(p):
				continue
			var perto := 99999
			for outro in saida:
				perto = mini(perto, _distancia_hex(p, outro))
			var aqui := (Vector2(float(p.x) / float(mapa.largura), float(p.y) / float(mapa.altura)) - alvo).length()
			if perto > melhor_afastamento or (perto == melhor_afastamento and aqui < melhor_dist - 0.0001):
				melhor_afastamento = perto
				melhor_dist = aqui
				melhor = p
		if saida.has(melhor):
			melhor = _primeira_casa_livre(livres, saida)
		saida.append(melhor)
	return saida


# Primeira casa passável que nenhum início ocupou. É a saída de emergência de `_inicios` quando
# a busca por âncora cai numa casa repetida: mapa apertado não pode ficar sem início.
func _primeira_casa_livre(livres: Array, ocupadas: Array) -> Vector2i:
	for p in livres:
		if not ocupadas.has(p):
			return p
	return livres[livres.size() - 1]


# Cria a peça na casa pedida. A casa aceita uma unidade de combate e uma civil ao mesmo tempo, e
# por isso a peça de família diferente nasce onde foi pedida, dividindo a casa com a outra. Já a
# peça da mesma família não pode entrar: aí vale o comportamento de antes, procurar casa livre
# vizinha, e sem vizinha livre a unidade não nasce (-1), que é o mesmo desfecho da fila da cidade
# quando não há casa para a peça sair.
# Promoção que a unidade já nasce tendo. Colono e trabalhador não lutam: o traço deles é a
# promoção civil da classe, escolhida na produção e não comprada com XP. O resto nasce sem nada.
func _promocoes_de_nascimento(tipo: String) -> Array:
	var traco := PROMOCOES.traco_da_producao(tipo)
	if traco == "":
		return []
	return [traco]


func _criar_unidade(dono: int, tipo: String, p: Vector2i, movimentos: int) -> int:
	var casa := p
	if not cabe_na_casa({"tipo": tipo, "dono": dono}, p):
		var livres: Array = _tile_livre_proximo(p, tipo, dono)
		if livres.is_empty():
			return -1
		casa = Vector2i(livres[0])
	var id := _proximo_id
	_proximo_id += 1
	var dados: Dictionary = catalogo_unidades.get(tipo, {})
	var bonus_do_dono := bonus_das_escolhas(dono)
	# Doutrina de navegação dá um movimento a mais, e só à peça naval: a classe é lida do catálogo,
	# como em toda regra de embarque, e o movimento a mais entra no nascimento e no máximo.
	if String(dados.get("classe", "")) == "naval":
		movimentos += int(bonus_do_dono.get("movimento_naval", 0))
	# XP de nascença da doutrina: só a unidade de combate nasce com ele. A civil nasce com o traço
	# da classe, que é promoção escolhida na produção e não custa XP.
	var xp_de_nascenca := int(bonus_do_dono.get("xp_inicial", 0))
	if int(dados.get("forca", 0)) <= 0:
		xp_de_nascenca = 0
	unidades.append({
		"id": id, "dono": dono, "tipo": tipo, "tile": casa,
		"movimentos": movimentos, "movimentos_max": movimentos,
		"vida": COMBATE.VIDA_MAX,
		"forca": int(dados.get("forca", 0)),
		"alcance": int(dados.get("alcance", 1)),
		# Rota agendada: as casas que faltam andar, na ordem, sem a casa atual dentro. Vazio é
		# unidade parada, que é como toda unidade nasce e como ela fica ao chegar.
		"rota": [],
		# Por que a caminhada parou, quando ela parou sozinha (destino que ficou sem caminho,
		# passo que virou intransponível). Vazio é unidade que não teve rota interrompida.
		"motivo_parada": "",
		# Obra de melhoria em curso, do trabalhador. Vazio é unidade sem obra: a casa é
		# obra_casa, os turnos que faltam são obra_turnos e o id é o de melhorias.json.
		"obra_id": "", "obra_turnos": 0, "obra_casa": Vector2i(-1, -1),
		# Experiência de combate e as promoções já compradas. A unidade civil nasce com o traço
		# dela, que é promoção escolhida na produção e não custa XP: por isso a lista começa
		# preenchida para o colono e para o trabalhador, e a XP deles nunca sobe.
		"xp": xp_de_nascenca, "xp_barbaro": 0,
		"promocoes": _promocoes_de_nascimento(tipo),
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


func dano_de_referencia(id_da_unidade: int) -> int:
	# A régua que o cartão da unidade mostra ao lado da força: o dano que esta unidade faria
	# num defensor de força igual e vida cheia. É a mesma conta do combate de verdade, então
	# força deixa de ser número solto e o jogador vê a vida baixa derrubando o ataque.
	var u: Dictionary = unidade_por_id(id_da_unidade)
	if u.is_empty():
		return 0
	return COMBATE.dano_de_ataque(int(u.get("forca", 0)), int(u.get("vida", 0)),
		int(u.get("forca", 0)))


# Família da peça, lida do catálogo: "militar" e "naval" brigam, "civil" não. A casa aceita no
# máximo uma de cada família, e é esta resposta que decide a vaga. Tipo fora do catálogo (retrato
# montado à mão, save de antes do campo `classe`) cai na força, que é o sinal que sobrou.
func unidade_e_de_combate(tipo: String) -> bool:
	# Bárbaro é sempre peça de combate, mesmo sem estar no catálogo de produção.
	if BARBAROS.eh_barbaro(tipo):
		return true
	var dados: Dictionary = catalogo_unidades.get(tipo, {})
	var classe := String(dados.get("classe", ""))
	if classe == "civil":
		return false
	if classe == "militar" or classe == "naval":
		return true
	return int(dados.get("forca", 0)) > 0


# Todas as unidades da casa, em ordem de id. A casa comporta duas agora, uma de combate e uma
# civil, então quem precisa das duas não pode perguntar para `unidade_no_tile`, que devolve uma só.
func unidades_no_tile(p: Vector2i) -> Array:
	var saida := []
	for u in unidades:
		if u.tile == p:
			saida.append(u)
	saida.sort_custom(func(a, b): return int(a.id) < int(b.id))
	return saida


# A unidade que responde pela casa. Com duas peças juntas, a de combate vem primeiro porque quem
# pergunta "quem está na casa" quer o ocupante que briga: é ele que ataca, que leva o golpe e que
# segura a cidade. Sem peça de combate devolve a civil; sem ninguém, o dicionário vazio.
func unidade_no_tile(p: Vector2i) -> Dictionary:
	var civil := {}
	for u in unidades:
		if u.tile != p:
			continue
		if unidade_e_de_combate(String(u.tipo)):
			return u
		if civil.is_empty():
			civil = u
	return civil


# A regra da casa: cabe a peça de família que ainda não está lá. Uma de combate e uma civil
# dividem a casa; duas de combate ou duas civis, nunca. `u` pode ser amostra de peça que ainda não
# existe na partida (só tipo e dono), e aí a própria peça nunca conta como ocupante.
func cabe_na_casa(u: Dictionary, destino: Vector2i) -> bool:
	var da_minha_familia := unidade_e_de_combate(String(u.get("tipo", "")))
	var meu_id := int(u.get("id", -1))
	# Varredura direta na lista, sem montar e ordenar a lista da casa: a busca de caminho chama
	# esta função para cada casa vizinha de cada nó, e ordenar ali pesaria sem necessidade.
	for bruta in unidades:
		var outra: Dictionary = bruta
		if outra.tile != destino:
			continue
		if meu_id >= 0 and int(outra.get("id", -1)) == meu_id:
			continue
		# Ocupante de outro dono nunca divide a casa: casa com peça adversária se ataca, não se
		# entra, e isso vale mesmo quando a família é a outra (militar entrando no civil rival).
		if int(outra.get("dono", -1)) != int(u.get("dono", -1)):
			return false
		if unidade_e_de_combate(String(outra.get("tipo", ""))) == da_minha_familia:
			return false
	return true


# Ocupante da casa que disputa a vaga com esta peça, ou vazio quando a casa está livre ou quando
# quem está lá é da outra família e divide o lugar. É a pergunta do cruzamento: só peça da mesma
# família pode ficar presa esperando a outra sair.
func _ocupante_da_mesma_familia(u: Dictionary, casa: Vector2i) -> Dictionary:
	var da_minha_familia := unidade_e_de_combate(String(u.get("tipo", "")))
	var meu_id := int(u.get("id", -1))
	for bruta in unidades_no_tile(casa):
		var outra: Dictionary = bruta
		if int(outra.get("id", -1)) == meu_id:
			continue
		if unidade_e_de_combate(String(outra.get("tipo", ""))) == da_minha_familia:
			return outra
	return {}


func cidade_no_tile(p: Vector2i) -> Dictionary:
	for c in cidades:
		if c.tile == p:
			return c
	return {}


func cidade_estado_no_tile(p: Vector2i) -> Dictionary:
	for ce in cidades_estado:
		if ce.tile == p:
			return ce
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
	# Maravilha entra na mesma porta do edifício, e no império inteiro de propósito: a obra é da
	# civilização que a ergueu, não da cidade que pagou a conta. Produção e felicidade, que são
	# medidas por cidade, somam no lugar delas (producao_turno e _partes_da_felicidade).
	var maravilhas_do_dono: Array = MARAVILHAS.do_dono(maravilhas, dono)
	if not maravilhas_do_dono.is_empty():
		r.ouro += MARAVILHAS.soma(maravilhas_do_dono, catalogo_maravilhas, "ouro")
		r.ciencia += MARAVILHAS.soma(maravilhas_do_dono, catalogo_maravilhas, "ciencia")
		r.cultura += MARAVILHAS.soma(maravilhas_do_dono, catalogo_maravilhas, "cultura")
	# Política social e doutrina entram depois de cidade, edifício e maravilha, e antes da
	# alavanca de diagnóstico: o percentual incide sobre o total que o império já rende, e a
	# alavanca continua sendo o último número da conta. As chaves por cidade valem cada uma por
	# cidade, e a da capital vale uma vez só, na capital do dono.
	var bonus := bonus_das_escolhas(dono)
	var quantas := 0
	for c in cidades:
		if int(c.dono) == dono:
			quantas += 1
	if quantas > 0:
		r.ouro += int(bonus.get("ouro_por_cidade", 0)) * quantas
		r.ciencia += int(bonus.get("ciencia_por_cidade", 0)) * quantas
		r.cultura += int(bonus.get("cultura_por_cidade", 0)) * quantas
	if capital_do_dono(dono) >= 0:
		r.cultura += int(bonus.get("cultura_na_capital", 0))
	# Cidade-estado cultural amiga ou aliada rende cultura de império, na faixa da era da nota 84.
	# Entra antes da alavanca de diagnóstico para o percentual incidir sobre o total que o povo
	# rende, como acontece com política, doutrina e maravilha.
	r.cultura += _bonus_de_cultura_das_ces(dono)
	r.ouro = roundi(float(r.ouro) * (1.0 + float(bonus.get("ouro_pct", 0)) / 100.0))
	r.ciencia = roundi(float(r.ciencia) * (1.0 + float(bonus.get("ciencia_pct", 0)) / 100.0))
	r.cultura = roundi(float(r.cultura) * (1.0 + float(bonus.get("cultura_pct", 0)) / 100.0))
	# Era dourada entra depois de política e doutrina e antes da alavanca de diagnóstico: vinte por
	# cento no ouro e um ponto de cultura por cidade, que é o bônus plano da tabela da nota. A
	# ciência fica de fora de propósito, e a produção é medida por cidade em producao_efetiva.
	if dourada_em_curso(dono):
		r.ouro = DOURADA.rendimento_com_dourada(int(r.ouro), "ouro", true)
		if quantas > 0:
			r.cultura += DOURADA.bonus_plano("cultura", true) * quantas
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
# scripts/sim/territorio.gd: aqui só entra o estado da cidade (centro, raio, população) e o
# extra das melhorias de terreno erguidas nas casas dela.
func _rendimento_das_casas(c: Dictionary) -> Dictionary:
	var id := int(c.get("id", -1))
	var populacao := int(c.get("populacao", 1))
	var raio := int(c.get("raio", TERRITORIO.RAIO_INICIAL))
	# A memória do bloco vale só para a mesma população e o mesmo raio: cidade que cresceu no
	# meio do bloco é conta nova, e cidade que nasceu fora dele nem passa por aqui com chave.
	if id >= 0 and _memoria_das_casas_acesa:
		var guardado: Dictionary = _casas_do_bloco.get(id, {})
		if not guardado.is_empty() and int(guardado.populacao) == populacao and int(guardado.raio) == raio:
			return guardado.renda
	var renda := TERRITORIO.rendimento_da_cidade(
		mapa, c.tile, raio, populacao, _extras_das_casas()
	)
	if id >= 0 and _memoria_das_casas_acesa:
		_casas_do_bloco[id] = {"populacao": populacao, "raio": raio, "renda": renda}
	return renda


# Rendimento que as melhorias de terreno erguidas e os recursos do mapa somam, na forma que
# territorio.gd espera: casa -> delta de cinco chaves. Vazio é mundo sem melhoria e sem recurso,
# e aí a conta é a de sempre.
func _extras_das_casas() -> Dictionary:
	if _memoria_das_casas_acesa and not _extras_do_bloco.is_empty():
		return _extras_do_bloco
	var saida := {}
	for casa_bruta in melhorias_das_casas.keys():
		var casa: Vector2i = casa_bruta
		var melhoria_id := String(melhorias_das_casas[casa])
		if melhoria_id.is_empty():
			continue
		saida[casa] = MELHORIAS.rendimento(catalogo_melhorias, melhoria_id)
	# O recurso entra pela mesma porta da melhoria: é delta de casa, não campo novo. Casa com
	# melhoria e recurso soma os dois, e é isso que faz uma fazenda sobre trigo valer mais que
	# uma fazenda sobre planície limpa.
	var casas_do_recurso: Dictionary = mapa.casas_com_recurso()
	for casa_bruta in casas_do_recurso.keys():
		var casa_do_recurso: Vector2i = casa_bruta
		var do_recurso: Dictionary = mapa.rendimento_do_recurso(casa_do_recurso)
		var da_melhoria: Dictionary = saida.get(casa_do_recurso, {})
		var somado := {}
		for chave: String in TERRITORIO.CHAVES:
			somado[chave] = int(do_recurso.get(chave, 0)) + int(da_melhoria.get(chave, 0))
		saida[casa_do_recurso] = somado
	if _memoria_das_casas_acesa:
		_extras_do_bloco = saida
	return saida


# A melhoria erguida nesta casa, ou "" quando a casa está limpa.
func melhoria_da_casa(p: Vector2i) -> String:
	return String(melhorias_das_casas.get(p, ""))


# Quantas melhorias o mundo já tem. É leitura curta para o painel e para as provas.
func melhorias_erguidas() -> int:
	var quantas := 0
	for casa_bruta in melhorias_das_casas.keys():
		if not String(melhorias_das_casas[casa_bruta]).is_empty():
			quantas += 1
	return quantas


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
	var base := maxi(1, int(_rendimento_das_casas(c).comida))
	# Doutrina de comida incide sobre o que as casas rendem, e o piso entra antes do percentual:
	# assim cidade de uma casa não vira zero por arredondamento.
	var pct := int(bonus_das_escolhas(int(c.dono)).get("comida_pct", 0))
	if pct != 0:
		return maxi(1, roundi(float(base) * (1.0 + float(pct) / 100.0)))
	return base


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
	# Território novo é dono de casa novo: a grade da visão do rival perde a validade aqui.
	_visao_versao += 1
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
		_avisar_em("fronteira", "A fronteira de %s cresceu." % String(c.nome),
			_casa_da_cidade(c), dono)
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
	_avisar_em("fronteira", "%s comprou uma casa por %d de ouro." % [String(c.nome), preco],
		p, dono)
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
		"melhoria": "", "dono": -1, "dono_nome": "", "cidade": -1, "cidade_nome": "",
		"pode_comprar": false, "preco": 0, "motivo": "",
	}
	if not mapa.existe(p):
		dados.motivo = "Fora do mapa."
		return dados
	dados.existe = true
	dados.terreno = String(mapa.tipo(p))
	# O painel mostra a casa como ela é hoje: terreno mais a melhoria erguida nela. A função do
	# módulo já devolve a base quando o id está vazio, então não há dois caminhos de conta.
	dados.melhoria = melhoria_da_casa(p)
	dados.rendimento = MELHORIAS.rendimento_do_tile(catalogo_melhorias, String(dados.terreno), String(dados.melhoria))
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



# A cidade se defende de duas maneiras: pela Muralha erguida nela ou por uma unidade de combate
# estacionada na casa dela. As duas valem por si, e é delas que sai o bônus de edifício da defesa.
func cidade_tem_muralha(c: Dictionary) -> bool:
	for ed_id in c.get("edificios", []):
		if String(ed_id) == "muralha":
			return true
	return false


# Guarnição é a unidade de combate do dono parada na casa da cidade. Civil não segura cidade, e
# peça de outro dono também não: quem ocupa a casa é o dono dela.
func tem_guarnicao_militar(c: Dictionary) -> bool:
	for bruta in unidades_no_tile(Vector2i(c.get("tile", Vector2i(-1, -1)))):
		var u: Dictionary = bruta
		if int(u.get("dono", -1)) != int(c.get("dono", -2)):
			continue
		if unidade_e_de_combate(String(u.get("tipo", ""))):
			return true
	return false


# Regra de 10/12/2026: cidade sem Muralha e sem unidade de combate na própria casa não se defende.
# Quem não tem com o que responder não atira e não conta com o bônus de edifício: o Quartel sozinho
# não defende.
func cidade_se_defende(cidade_id: int) -> bool:
	var c := cidade_por_id(cidade_id)
	if c.is_empty():
		return false
	return cidade_tem_muralha(c) or tem_guarnicao_militar(c)


# Muralha e Quartel não rendem por turno, defendem, e o número vem do dado desde a fase 11:
# o campo `defesa` do edifício. Enquanto ele não existia no esquema, a conta morava aqui.
func defesa_da_cidade(cidade_id: int) -> int:
	var c := cidade_por_id(cidade_id)
	if c.is_empty():
		return 0
	return _defesa_do_alvo(c)


func _defesa_do_alvo(c: Dictionary) -> int:
	var total: int = COMBATE.defesa_de_cidade(int(c.get("populacao", 1)))
	# Sem muralha e sem tropa na casa não há bônus de edifício, o Quartel sozinho não defende. A
	# conta base, que é população mais o piso do módulo de combate, continua valendo para todos.
	if not cidade_se_defende(int(c.get("id", -1))):
		return total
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
	# A maravilha erguida pela cidade rende produção nela. Jardins Suspensos e as outras obras de
	# felicidade mexem na faixa da cidade; esta linha só cuida da produção da obra.
	var obras_da_cidade: Array = MARAVILHAS.da_cidade(maravilhas, int(c.get("id", -1)))
	if not obras_da_cidade.is_empty():
		total += MARAVILHAS.soma(obras_da_cidade, catalogo_maravilhas, "producao")
	# Produção de doutrina por cidade entra aqui, junto com casa, edifício e maravilha, e antes
	# da felicidade, que multiplica o total em producao_efetiva.
	total += int(bonus_das_escolhas(int(c.dono)).get("producao_por_cidade", 0))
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
	return int(partes.base) + int(partes.edificios) + int(partes.populacao) + int(partes.luxos) + int(partes.maravilhas) + int(partes.escolhas) + int(partes.dourada)


func _partes_da_felicidade(cidade_id: int) -> Dictionary:
	var c := cidade_por_id(cidade_id)
	if c.is_empty():
		return {"base": 0, "edificios": 0, "populacao": 0, "luxos": 0, "maravilhas": 0, "escolhas": 0, "dourada": 0}
	var edificios := 0
	for ed_id in c.get("edificios", []):
		edificios += _rendimento_do_edificio(String(ed_id), "felicidade")
	var populacao := -int(int(c.get("populacao", 1)) / FELICIDADE_POR_POPULACAO)
	# Felicidade de maravilha é parcela própria, e não edifício: a obra única é do mapa inteiro e a
	# cidade precisa poder explicar de onde vieram os dois pontos dos Jardins Suspensos.
	var maravilhas_da_cidade := MARAVILHAS.soma(
		MARAVILHAS.da_cidade(maravilhas, int(c.id)), catalogo_maravilhas, "felicidade")
	# Felicidade de política e de doutrina é parcela própria, como a da maravilha: o painel da
	# cidade precisa poder dizer que o ponto veio da escolha, e não de um edifício que ela não tem.
	# A chave `felicidade` é a mesma coisa que `felicidade_por_cidade`: a tabela de política só
	# declara a primeira quando o texto é por cidade, então as duas somam no mesmo lugar.
	var do_dono := int(c.get("dono", -1))
	var bonus_local := bonus_das_escolhas(do_dono)
	var escolhas := int(bonus_local.get("felicidade", 0)) + int(bonus_local.get("felicidade_por_cidade", 0))
	if capital_do_dono(do_dono) == int(c.id):
		escolhas += int(bonus_local.get("felicidade_na_capital", 0))
	return {
		"base": FELICIDADE_BASE,
		"edificios": edificios,
		"populacao": populacao,
		"luxos": _luxos_da_cidade(c),
		"maravilhas": maravilhas_da_cidade,
		"escolhas": escolhas,
		# Era dourada é parcela própria pela mesma razão da maravilha: é o painel da cidade que
		# precisa poder dizer que o ponto veio da era, e não de um prédio que ela não tem.
		"dourada": DOURADA.bonus_plano("felicidade", dourada_em_curso(do_dono)),
	}


# Um ponto de felicidade por luxo distinto que a cidade alcança, no mesmo raio das casas que ela
# trabalha, sem exigir que a casa esteja sendo trabalhada. Repetir o mesmo luxo não soma: o
# conjunto é de ids, não de casas, então duas pratas não contentam ninguém duas vezes.
func _luxos_da_cidade(c: Dictionary) -> int:
	var raio := int(c.get("raio", TERRITORIO.RAIO_INICIAL))
	var centro: Vector2i = c.tile
	var vistos := {}
	var felicidade := 0
	for casa_bruta in TERRITORIO.tiles_validos(mapa, centro, raio):
		var casa: Vector2i = casa_bruta
		var recurso_id: String = mapa.recurso(casa)
		if recurso_id.is_empty() or vistos.has(recurso_id):
			continue
		vistos[recurso_id] = true
		felicidade += RECURSOS.felicidade(mapa.catalogo_recursos, recurso_id)
	return felicidade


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
	# Produção de política e doutrina entra depois da felicidade, sobre o que a cidade já entrega
	# contente ou infeliz. O percentual de obra vale só quando a fila está numa maravilha, que é o
	# que o texto da política promete: "+25% de produção ao construir maravilha".
	var bonus_local := bonus_das_escolhas(int(c.dono))
	var pct := int(bonus_local.get("producao_pct", 0))
	if catalogo_maravilhas.has(String(c.get("fila", ""))):
		pct += int(bonus_local.get("producao_de_maravilha_pct", 0))
	if pct != 0:
		valor = maxi(1, roundi(float(valor) * (1.0 + float(pct) / 100.0)))
	# Era dourada por último, sobre o que a cidade já entrega: os vinte por cento da tabela valem
	# para a produção, e o número é o mesmo que o HUD mostra na barra do dono.
	if dourada_em_curso(int(c.dono)):
		valor = DOURADA.rendimento_com_dourada(valor, "producao", true)
	if divida_do_dono(int(c.dono)) > 0:
		valor = maxi(1, roundi(float(valor) / 2.0))
	return valor


func opcoes_producao(dono: int) -> Array:
	# Retrato do dono inteiro, sem cidade: o bloqueio olha a tecnologia dele e o "já construído"
	# de qualquer cidade dele. Regra que depende da casa, como a costa, fica de fora de
	# propósito nesta lista de visão geral; quem manda nela é disponibilidade(), cidade a cidade.
	var construidos := _edificios_do_dono(dono)
	return _opcoes_producao_com(construidos, dono, _tecnologias_do_dono(dono))


func opcoes_da_cidade(cidade_id: int) -> Array:
	# A lista que o painel da cidade mostra. Cada linha é o resultado de disponibilidade(),
	# então a tela não recalcula regra nenhuma: só escreve o motivo que vier.
	var c := cidade_por_id(cidade_id)
	if c.is_empty():
		return []
	var saida := []
	var dono := int(c.dono)
	var povo := povo_do_dono(dono)
	# A lista inteira faz a mesma pergunta quarenta e quatro vezes: o que o dono já ergueu em
	# qualquer cidade e o que ele já pesquisou não mudam de um item para o outro. Montar os dois
	# uma vez por lista é a mesma conta, no lugar certo: nada fica guardado entre chamadas.
	var construidos := {}
	for ed_id in c.get("edificios", []):
		construidos[String(ed_id)] = true
	var erguidos := _edificios_do_dono(dono)
	var prontas := _tecnologias_do_dono(dono)
	for chave in catalogo_unidades.keys():
		var u: Dictionary = catalogo_unidades[chave]
		var id := String(u.id)
		if not unidade_na_lista(povo, id):
			continue
		# Mesma pergunta de `_disponibilidade_com`, sem o dicionário de resposta: a lista inteira
		# passa por aqui e só o motivo interessa, então o dicionário por item era sobra.
		var motivo := _bloqueio_do_catalogo(dono, id, construidos, erguidos, prontas)
		if motivo == "" and bool(u.get("precisa_costa", false)) and not _cidade_tem_costa(c):
			motivo = "exige cidade costeira"
		saida.append({
			"id": id, "nome": String(u.nome), "tipo": "unidade",
			# O preço da lista é o que a cidade vai pagar, com o desconto de política e doutrina:
			# painel com um número e fila cobrando outro é o defeito que a função evita.
			"custo": custo_de_unidade(id, dono), "bloqueio": motivo,
		})
	for chave in catalogo_edificios.keys():
		var e: Dictionary = catalogo_edificios[chave]
		var id := String(e.id)
		saida.append({
			"id": id, "nome": String(e.nome), "tipo": "edificio",
			"custo": int(e.custo), "bloqueio": _bloqueio_do_catalogo(dono, id, construidos, erguidos, prontas),
			# A IA escolhe o edifício pela felicidade e pela defesa, então as duas vêm na
			# lista em vez de ela ter de conhecer o catálogo.
			"felicidade": _rendimento_do_edificio(String(e.id), "felicidade"),
			"defesa": int(e.get("defesa", 0)),
		})
	# Maravilha entra na lista da cidade pelo mesmo caminho do edifício: a linha diz o custo, o
	# que rende e o motivo do bloqueio, e nenhuma tela recalcula regra.
	for chave in catalogo_maravilhas.keys():
		saida.append(_linha_da_maravilha(dono, String(chave), construidos, prontas))
	saida.sort_custom(func(a, b):
		if int(a.custo) == int(b.custo):
			return String(a.id) < String(b.id)
		return int(a.custo) < int(b.custo)
	)
	return saida


func disponibilidade(cidade_id: int, alvo: String) -> Dictionary:
	# A regra única do que a cidade pode enfileirar agora, para edifício e para unidade. Quem
	# decide se o pedido passa é esta função: opcoes_da_cidade() só escreve o resultado na tela
	# e _comando_produzir() só recusa com o motivo dela, para não existirem duas versões da
	# mesma regra. Motivo vazio quer dizer que pode.
	var c := cidade_por_id(cidade_id)
	if c.is_empty():
		return {"pode": false, "motivo": "cidade inexistente"}
	var construidos := {}
	for ed_id in c.get("edificios", []):
		construidos[String(ed_id)] = true
	return _disponibilidade_com(c, alvo, construidos, {}, {})


# O corpo da consulta, com o que já foi montado por quem chamou. Lista com conjunto vazio pede
# que o jogo descubra na hora, que é o caminho de uma consulta só.
func _disponibilidade_com(c: Dictionary, alvo: String, construidos: Dictionary, erguidos: Dictionary, prontas: Dictionary) -> Dictionary:
	var motivo := _bloqueio_do_catalogo(int(c.dono), alvo, construidos, erguidos, prontas)
	if motivo == "" and catalogo_unidades.has(alvo):
		if bool(catalogo_unidades[alvo].get("precisa_costa", false)) and not _cidade_tem_costa(c):
			motivo = "exige cidade costeira"
	return {"pode": motivo == "", "motivo": motivo}


func _bloqueio_do_catalogo(dono: int, alvo: String, construidos: Dictionary, erguidos := {}, prontas := {}) -> String:
	# Parte da disponibilidade que não olha a casa: tecnologia do dono, o que já está erguido
	# na cidade que pergunta e o povo do dono. Vale para as duas listas, a da cidade e a do dono.
	# `erguidos` e `prontas` chegam prontos de quem monta a lista inteira, e vazio quer dizer
	# "pergunta ao jogo": é o caminho de uma consulta só, como a do pedido de produção.
	if catalogo_edificios.has(alvo):
		if construidos.has(alvo):
			return "já construído"
		# Peça única é da civilização, não da cidade: erguida numa cidade, sai da lista das
		# outras. A Nave é o caso, como as peças de nave do Civ V: uma por dono.
		if bool(catalogo_edificios[alvo].get("peca_unica", false)) and _erguido(dono, alvo, erguidos):
			return "já construído"
		var exige := String(catalogo_edificios[alvo].get("requer_tecnologia", ""))
		if exige != "" and not _concluida(dono, exige, prontas):
			return "exige a tecnologia %s" % _nome_da_tecnologia(exige)
		# Obra que exige outra obra: conta o que o dono tem erguido em qualquer cidade,
		# porque a obra é da civilização e não da cidade que pergunta. É a porta da Nave,
		# que só existe depois da base científica.
		var faltam := []
		for obra_bruta in catalogo_edificios[alvo].get("requer_edificios", []):
			var obra := String(obra_bruta)
			if not _erguido(dono, obra, erguidos):
				faltam.append(_nome_do_edificio(obra))
		if not faltam.is_empty():
			return "exige %s" % " e ".join(faltam)
		# A Nave é o último degrau da corrida científica e o dado diz que ela é da era industrial.
		# O portão de era fica só nela: a Academia e a Catedral já são liberadas por tecnologia
		# de era anterior e a Utopia tem o próprio requisito de influência, então um portão
		# geral mudaria essas três e a regra de vitória. O dono precisa ter chegado à era ou
		# ter passado dela: quem já está na Moderna, Contemporânea ou Futuro continua podendo
		# erguer a Nave industrial. O motivo usa o mesmo vocabulário do bloqueio de doutrina,
		# que é o que o painel já sabe mostrar.
		if alvo == "nave":
			var era_da_obra := String(catalogo_edificios[alvo].get("era", ""))
			var posicao_da_obra := DOUTRINAS.ERAS.find(era_da_obra)
			if posicao_da_obra >= 0 and DOUTRINAS.ERAS.find(era_do_dono(dono)) < posicao_da_obra:
				return "exige a era %s" % DOUTRINAS.nome_da_era(era_da_obra)
		# Requisito de vitória que o edifício carrega. Hoje só a Utopia tem, e o motor pergunta
		# à regra de vitória em vez de repetir a conta da influência aqui: quem constrói a
		# Utopia é quem já é Dominante com todos os rivais, e o motivo do bloqueio sai com o
		# mesmo texto que o módulo usa na tela, para não existirem duas frases para a faixa.
		var exige_vitoria := String(catalogo_edificios[alvo].get("requisito_vitoria", ""))
		if exige_vitoria == VITORIA.REQUISITO_DOMINANTE_EM_TODOS and not VITORIA.requisito_da_utopia(_retrato_da_influencia(), dono):
			return "exige %s" % String(VITORIA.obra_da_utopia().get("requisito_texto", VITORIA.REQUISITO_DA_UTOPIA))
		return ""
	if catalogo_unidades.has(alvo):
		# A unidade é liberada pela tecnologia que a lista em "desbloqueia", do mesmo jeito que
		# o edifício é liberado pelo requer_tecnologia dele. Antes desta regra a única condição
		# da unidade era o povo, e por isso o mosqueteiro aparecia no turno 1: o dado dizia que
		# a Pólvora o libera e a simulação não perguntava nada.
		var exige := String(tecnologia_da_unidade.get(alvo, ""))
		if exige != "" and not _concluida(dono, exige, prontas):
			return "exige a tecnologia %s" % _nome_da_tecnologia(exige)
		return _bloqueio_da_unidade(povo_do_dono(dono), catalogo_unidades[alvo])
	if catalogo_maravilhas.has(alvo):
		# Maravilha é única no MUNDO, e não no dono: a lista `maravilhas` é a única fonte do "já
		# erguida". O motivo diz de quem é a obra para o jogador entender que perdeu a corrida,
		# e não que errou a conta.
		var dona := MARAVILHAS.dono_da_maravilha(maravilhas, alvo)
		if dona >= 0:
			if dona == dono:
				return "já construída por você"
			return "já construída por %s" % nome_do_dono(dona)
		var exige_maravilha := MARAVILHAS.tecnologia(catalogo_maravilhas, alvo)
		if exige_maravilha != "" and not _concluida(dono, exige_maravilha, prontas):
			return "exige a tecnologia %s" % _nome_da_tecnologia(exige_maravilha)
		return ""
	return "alvo inexistente"


# A unidade que o povo do dono não pode enfileirar. Vazio quer dizer que pode.
func _bloqueio_da_unidade(povo: String, u: Dictionary) -> String:
	var exclusiva := String(u.get("exclusiva_de", ""))
	if exclusiva != "" and (povo == "" or exclusiva != povo):
		return "unidade exclusiva de %s" % nome_do_povo(exclusiva)
	var tabela: Dictionary = exclusivas_por_povo.get(povo, {})
	if tabela.has(String(u.id)):
		var troca: Dictionary = catalogo_unidades[String(tabela[String(u.id)])]
		return "substituída por %s" % String(troca.get("nome", ""))
	return ""


# Se a unidade aparece na lista de produção de quem tem este povo. A base que o povo
# substitui sai da lista, como no Rise of Nations: quem tem a exclusiva não vê a base, e
# a exclusiva dos outros povos não aparece para ninguém além do dono dela.
func unidade_na_lista(povo: String, id_da_unidade: String) -> bool:
	if not catalogo_unidades.has(id_da_unidade):
		return false
	var u: Dictionary = catalogo_unidades[id_da_unidade]
	var exclusiva := String(u.get("exclusiva_de", ""))
	if exclusiva != "":
		return povo != "" and exclusiva == povo
	if povo == "":
		return true
	var tabela: Dictionary = exclusivas_por_povo.get(povo, {})
	return not tabela.has(id_da_unidade)


func _cidade_tem_costa(c: Dictionary) -> bool:
	# Cidade costeira: alguma casa vizinha do centro é água. É a mesma vizinhança de seis casas
	# que o movimento usa, então vale água de verdade no mapa e não uma distância inventada.
	for vizinha_bruta in mapa.vizinhos(c.tile):
		var casa: Vector2i = vizinha_bruta
		if String(mapa.tipo(casa)) == "água":
			return true
	return false


func _opcoes_producao_com(construidos: Dictionary, dono: int, prontas := {}) -> Array:
	var saida := []
	var povo := povo_do_dono(dono)
	for chave in catalogo_unidades.keys():
		var u: Dictionary = catalogo_unidades[chave]
		if not unidade_na_lista(povo, String(u.id)):
			continue
		saida.append({
			"id": String(u.id), "nome": String(u.nome), "tipo": "unidade",
			"custo": custo_de_unidade(String(u.id), dono),
			# A lista do dono passa pela mesma regra da cidade: a IA não pode enfileirar o que
			# a tecnologia dele ainda não liberou. Só a costa fica de fora, porque ela depende
			# da casa e não do dono.
			"bloqueio": _bloqueio_do_catalogo(dono, String(u.id), construidos, construidos, prontas),
		})
	for chave in catalogo_edificios.keys():
		var e: Dictionary = catalogo_edificios[chave]
		saida.append({
			"id": String(e.id), "nome": String(e.nome), "tipo": "edificio",
			"custo": int(e.custo),
			"bloqueio": _bloqueio_do_catalogo(dono, String(e.id), construidos, construidos, prontas),
			# A IA escolhe o edifício pela felicidade e pela defesa, então as duas vêm na
			# lista em vez de ela ter de conhecer o catálogo.
			"felicidade": _rendimento_do_edificio(String(e.id), "felicidade"),
			"defesa": int(e.get("defesa", 0)),
		})
	# Maravilha entra na mesma lista pelo mesmo caminho: o bloqueio diz se pode, a linha diz
	# quanto custa e o que rende. A IA lê a mesma lista, então o rival corre com o jogador.
	for chave in catalogo_maravilhas.keys():
		saida.append(_linha_da_maravilha(dono, String(chave), construidos, prontas))
	saida.sort_custom(func(a, b):
		if int(a.custo) == int(b.custo):
			return String(a.id) < String(b.id)
		return int(a.custo) < int(b.custo)
	)
	return saida


# A linha da maravilha na lista de produção. Existe uma vez só para a lista do dono e a da cidade
# não divergirem no formato: id, nome, tipo, custo, bloqueio e o que a obra rende e vale.
func _linha_da_maravilha(dono: int, id: String, construidos: Dictionary, prontas: Dictionary) -> Dictionary:
	return {
		"id": id, "nome": MARAVILHAS.nome(catalogo_maravilhas, id), "tipo": "maravilha",
		"custo": MARAVILHAS.custo(catalogo_maravilhas, id),
		"bloqueio": _bloqueio_do_catalogo(dono, id, construidos, construidos, prontas),
		"felicidade": MARAVILHAS.rendimento(catalogo_maravilhas, id, "felicidade"),
		"defesa": 0,
		"legado": MARAVILHAS.pontos_de_legado(catalogo_maravilhas, id),
	}


# A lista de produção de cada cidade do dono, montada uma vez por dono em vez de uma vez por
# cidade. A visão da IA pergunta esta lista para as cidades de cada rival em cada turno, e
# `opcoes_da_cidade` responde item por item: trinta e quatro unidades, trinta e cinco edifícios e
# seis maravilhas, tudo recalculado por cidade. Só duas coisas da linha dependem da cidade, o que
# ela já ergueu e a costa; o resto é do dono e vale igual em todas. A lista sai com as mesmas
# linhas, na mesma ordem e com o mesmo texto de bloqueio de `opcoes_da_cidade`, e é isso que a
# prova de `tools/teste_ia.gd` confere turno a turno. Quem chama é só a visão; a tela continua
# usando `opcoes_da_cidade`, que é a regra contada do começo.
func _producao_para_ia(dono: int) -> Dictionary:
	var saida := {}
	var minhas := []
	for c in cidades:
		if int(c.dono) == dono:
			minhas.append(c)
	if minhas.is_empty():
		return saida
	var povo := povo_do_dono(dono)
	var erguidos := _edificios_do_dono(dono)
	var prontas := _tecnologias_do_dono(dono)
	var modelos := []
	for chave in catalogo_unidades.keys():
		var u: Dictionary = catalogo_unidades[chave]
		var id := String(u.id)
		if not unidade_na_lista(povo, id):
			continue
		# O que a cidade ergueu não muda a linha da unidade: o bloqueio dela olha tecnologia e
		# povo, e a costa é a única pergunta da casa, respondida adiante.
		modelos.append({
			"id": id, "nome": String(u.nome), "tipo": "unidade",
			"custo": custo_de_unidade(id, dono),
			"bloqueio": _bloqueio_do_catalogo(dono, id, {}, erguidos, prontas),
			"costeira": bool(u.get("precisa_costa", false)),
		})
	for chave in catalogo_edificios.keys():
		var e: Dictionary = catalogo_edificios[chave]
		# O edifício da cidade é a exceção: `construidos` entra vazio aqui e a linha de cada
		# cidade troca o bloqueio por "já construído" quando ela tem a obra. É a mesma ordem de
		# perguntas de `_bloqueio_do_catalogo`, que testa a obra da cidade antes de tudo.
		modelos.append({
			"id": String(e.id), "nome": String(e.nome), "tipo": "edificio",
			"custo": int(e.custo),
			"bloqueio": _bloqueio_do_catalogo(dono, String(e.id), {}, erguidos, prontas),
			"felicidade": _rendimento_do_edificio(String(e.id), "felicidade"),
			"defesa": int(e.get("defesa", 0)),
		})
	for chave in catalogo_maravilhas.keys():
		modelos.append(_linha_da_maravilha(dono, String(chave), {}, prontas))
	for c in minhas:
		var construidos := {}
		for ed_id in c.get("edificios", []):
			construidos[String(ed_id)] = true
		var costeira := _cidade_tem_costa(c)
		var linhas := []
		for modelo in modelos:
			var linha: Dictionary = modelo.duplicate()
			linha.erase("costeira")
			var bloqueio := String(linha["bloqueio"])
			if String(linha["tipo"]) == "edificio" and construidos.has(String(linha["id"])):
				bloqueio = "já construído"
			elif bloqueio == "" and bool(modelo.get("costeira", false)) and not costeira:
				bloqueio = "exige cidade costeira"
			linha["bloqueio"] = bloqueio
			linhas.append(linha)
		linhas.sort_custom(func(a, b):
			if int(a.custo) == int(b.custo):
				return String(a.id) < String(b.id)
			return int(a.custo) < int(b.custo)
		)
		saida[int(c.id)] = linhas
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
		var item := _item_do_catalogo(fila, int(c.dono))
		if not item.is_empty():
			custo = int(item.custo)
			restantes = ceili(float(custo - progresso) / float(maxi(producao, 1)))
	var felicidade := _partes_da_felicidade(cidade_id)
	return {
		"id": int(c.id), "nome": String(c.nome), "dono": int(c.dono),
		# Nome do povo dono, para a ficha da cidade dizer de quem ela é em vez de "Rival".
		"dono_nome": nome_do_dono(int(c.dono)),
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
		# Luxo é recurso raro dentro do raio da cidade: cada um distinto vale um ponto, e é a
		# quarta parcela da conta que o painel abre (fatia A1).
		"felicidade_luxos": int(felicidade.luxos),
		# A quinta parcela, da fatia A2: maravilha erguida pela cidade que soma felicidade.
		"felicidade_maravilhas": int(felicidade.maravilhas),
		# As maravilhas erguidas nesta cidade, para o painel listar o que ela já tem de pé.
		"maravilhas": MARAVILHAS.da_cidade(maravilhas, cidade_id),
		# Ouro: quanto esta cidade paga e quanto falta para a manutenção do dono caber.
		"manutencao": manutencao_de_edificios(int(c.dono)),
		"divida": divida_do_dono(int(c.dono)),
		# Território: o painel mostra de quantas casas a cidade vive e o que elas rendem.
		"tiles": c.get("tiles", []).size(), "raio": int(c.get("raio", TERRITORIO.RAIO_INICIAL)),
		"rendimento": rendimento_da_cidade(cidade_id),
		"comida": int(c.comida), "comida_por_turno": comida_da_cidade(cidade_id),
		"preco_tile": preco_do_tile(cidade_id), "cultura_expandir": cultura_para_expandir(cidade_id),
		# Defesa da cidade como um número só, mais as duas condições que a ligam: Muralha
		# erguida ou unidade de combate na casa. O painel precisa das três para explicar o bônus.
		"defesa": defesa_da_cidade(cidade_id),
		"muralha": cidade_tem_muralha(c),
		"guarnicao": tem_guarnicao_militar(c),
		"se_defende": cidade_se_defende(cidade_id),
	}


func custo_pesquisa(tec_id: String, dono: int = 0) -> int:
	# O desconto por pré-requisito (10 por cento em cada nó que exige pré-requisito, desde
	# 08/12/2026) é derivado do que o dono já conhece, não é estado salvo: a mesma tecnologia
	# pode custar diferente para cada jogador na mesma partida. O padrão zero existe porque
	# quem desenha o painel é o humano; a virada de turno passa o dono de propósito.
	return TECNOLOGIAS.custo_com_desconto(tecnologias, tec_id, tecnologias_concluidas(dono))


func tecnologias_concluidas(dono: int) -> Array:
	return pesquisa.get(dono, {}).get("concluidas", [])


func disponiveis(dono: int) -> Array:
	# Nome antigo da mesma consulta, mantido porque a IA e o painel já chamam assim.
	return tecnologias_disponiveis(dono)


# Tecnologias que o jogador pode escolher agora, na ordem do arquivo de tecnologias, que é a
# ordem da árvore e a ordem em que o painel desenha os nós. Fica de fora o que ele já concluiu e
# o que ainda tem pré-requisito pendente. É leitura pura: não muda a escolha nem o acumulado.
func tecnologias_disponiveis(jogador: int = 0) -> Array[String]:
	var prontas: Array = tecnologias_concluidas(jogador)
	var saida: Array[String] = []
	for chave in tecnologias.keys():
		var tec_id := String(chave)
		if prontas.has(tec_id):
			continue
		var ok := true
		for req in tecnologias[tec_id].get("requer", []):
			if not prontas.has(req):
				ok = false
				break
		if ok:
			saida.append(tec_id)
	return saida


# Id da tecnologia que o jogador está pesquisando neste momento. Vazio quer dizer que ele ainda
# não escolheu, que cancelou ou que a última escolha terminou e ele ainda não escolheu a próxima.
func pesquisa_atual(jogador: int = 0) -> String:
	return String(pesquisa.get(jogador, {}).get("atual", ""))


# Ciência que já está parada numa tecnologia. Se ela é a pesquisa atual, é o próprio acumulado;
# se o jogador largou o nó (trocou de pesquisa ou cancelou), é o que ficou guardado nele. É leitura
# pura: não escolhe, não acumula e não perde nada.
func progresso_pesquisa(tec_id: String, dono: int = 0) -> int:
	if tec_id == "":
		return 0
	var p: Dictionary = pesquisa.get(dono, {})
	if String(p.get("atual", "")) == tec_id:
		return int(p.get("acumulado", 0))
	return _progresso_guardado(p, tec_id)


# Ciência guardada no nó que o jogador largou. O mapa é o único lugar onde essa sobra vive:
# "acumulado" é sempre o da pesquisa atual, para o cabeçalho e o save continuarem com um número.
func _progresso_guardado(p: Dictionary, tec_id: String) -> int:
	if not (p.get("progresso") is Dictionary):
		return 0
	var mapa: Dictionary = p["progresso"]
	return int(mapa.get(tec_id, 0))


# Guarda no mapa o que a pesquisa atual já rendeu. Chamado antes de largar o nó, na troca e no
# cancelamento: é o que faz a ciência investida sobreviver em vez de sumir (Civ V faz assim).
func _guardar_progresso(p: Dictionary) -> void:
	var atual := String(p.get("atual", ""))
	if atual == "":
		return
	if not (p.get("progresso") is Dictionary):
		p["progresso"] = {}
	var mapa: Dictionary = p["progresso"]
	mapa[atual] = int(p.get("acumulado", 0))


# Era que a tecnologia acabou de fechar, ou vazio quando ainda falta alguma da mesma era. Era
# não é estado da partida, é agrupamento do catálogo: por isso a resposta sai da lista de
# concluídas no instante em que a tecnologia entra nela, e não de um campo salvo. Assim o aviso
# de fim de era sai uma vez só, sem carimbo para manter e sem versão de save nova.
func era_fechada_por(dono: int, tec_id: String) -> String:
	var era := String(tecnologias.get(tec_id, {}).get("era", ""))
	if era.is_empty():
		return ""
	var conhecidas: Array = tecnologias_concluidas(dono)
	if not conhecidas.has(tec_id):
		return ""
	for chave in tecnologias.keys():
		if String(tecnologias[chave].get("era", "")) != era:
			continue
		if not conhecidas.has(String(chave)):
			return ""
	return era


func _nome_da_tecnologia(tec_id: String) -> String:
	# O nome é o que a recusa escreve na tela; sem ele, o id cru é melhor do que nada.
	return String(tecnologias.get(tec_id, {}).get("nome", tec_id))


func _nome_do_edificio(ed_id: String) -> String:
	# Mesma regra do nome da tecnologia, para o motivo da recusa sair em português.
	return String(catalogo_edificios.get(ed_id, {}).get("nome", ed_id))


# Se alguma cidade do dono tem este edifício erguido. A obra é da civilização e não da
# cidade: a Nave pergunta se a base científica existe na partida, não em que casa ela está.
func _dono_tem_edificio(dono: int, ed_id: String) -> bool:
	for c in cidades:
		if int(c.dono) != dono:
			continue
		for erguido in c.get("edificios", []):
			if String(erguido) == ed_id:
				return true
	return false


# Tudo o que um dono ergueu em qualquer cidade, em conjunto, para a lista inteira perguntar uma
# vez por item em vez de varrer as cidades quarenta e quatro vezes.
func _edificios_do_dono(dono: int) -> Dictionary:
	var conjunto := {}
	for c in cidades:
		if int(c.dono) != dono:
			continue
		for ed_id in c.get("edificios", []):
			conjunto[String(ed_id)] = true
	return conjunto


# As tecnologias concluídas do dono em conjunto. A lista guardada na pesquisa é uma matriz de
# strings e o `.has()` dela é varredura: a pergunta é a mesma para todos os itens da lista.
func _tecnologias_do_dono(dono: int) -> Dictionary:
	var conjunto := {}
	for concluida in tecnologias_concluidas(dono):
		conjunto[String(concluida)] = true
	return conjunto


# "O dono já ergueu isto?" pelo conjunto pronto, com queda para a varredura quando o conjunto não
# veio de uma lista.
func _erguido(dono: int, ed_id: String, erguidos: Dictionary) -> bool:
	if not erguidos.is_empty():
		return erguidos.has(ed_id)
	return _dono_tem_edificio(dono, ed_id)


# "O dono já pesquisou isto?" com a mesma regra.
func _concluida(dono: int, id_da_tecnologia: String, prontas: Dictionary) -> bool:
	if not prontas.is_empty():
		return prontas.has(id_da_tecnologia)
	return tecnologias_concluidas(dono).has(id_da_tecnologia)


func estado_pesquisa(dono: int) -> Dictionary:
	return pesquisa.get(dono, {})


# ------------------------------------------------------------------ comandos

# Ordens aceitas. Toda ordem de unidade vence a anterior, inclusive a rota agendada: quem recebeu
# ordem nova não continua a caminhada velha.
# - mover {"tipo": "mover", "unidade": id, "destino": Vector2i}: guarda a rota inteira na unidade
#   e gasta o movimento deste turno andando o que couber. Nos turnos seguintes a unidade continua
#   sozinha, sem ordem nova, até chegar ou ser interrompida. Não recusa por falta de movimento, nem
#   com zero: a rota fica agendada e a caminhada começa (ou continua) no turno seguinte, porque a
#   rota pode custar mais caro do que o turno paga. Recusa só o que nenhum turno resolve, com a
#   mensagem de sempre: destino fora do mapa, casa não passável, casa ocupada por peça da mesma
#   família (a de outra família divide a casa e não recusa), unidade de outro
#   jogador, unidade inexistente, destino igual à origem e rota nenhuma no mapa (destino sem
#   caminho até ele). A rota que não cabe no turno fica agendada em vez de virar erro.
# - parar {"tipo": "parar", "unidade": id}: cancela a rota e deixa a unidade parada na casa em que
#   ela está; o movimento que sobrou continua com ela. É a ordem explícita de desistir do destino,
#   e existe com nome próprio porque "cancelar" já é a ordem que desiste da fila da cidade.
# - fundar {"tipo": "fundar", "unidade": id}: o colono sai do mapa, então a rota morre com ele.
# - atacar {"tipo": "atacar", "unidade": id, "alvo": Vector2i}: o ataque também vence a rota e
#   gasta todo o movimento que sobrou; atacar encerra o turno da unidade, não o do jogador. Quem
#   atacou não move nem ataca de novo no mesmo turno, e as outras peças continuam agindo.
# - renomear {"tipo": "renomear", "cidade": id, "nome": "..."}: troca o nome da cidade do
#   jogador, com acento, até 24 caracteres. Recusa cidade inexistente, cidade de outro jogador,
#   nome vazio ou só de espaços e nome longo demais. O nome novo é o que o painel lê e o que o
#   arquivo salvo guarda, porque a cidade é gravada inteira.
# - pesquisar {"tipo": "pesquisar", "tecnologia": id}: escolhe a tecnologia do dono. Trocar de
#   escolha guarda no nó largado a ciência que já rendeu nele, em vez de zerar.
# - cancelar_pesquisa {"tipo": "cancelar_pesquisa"}: o dono para de pesquisar sem perder o que já
#   rendeu: a ciência fica guardada no nó e volta quando ele escolher aquela tecnologia de novo.
# - pesquisar, produzir, cancelar (fila da cidade), comprar_tile, diplomacia e turno não são
#   ordens de unidade e não mexem em rota de ninguém.
func executar(comando: Dictionary) -> Dictionary:
	var tipo := String(comando.get("tipo", ""))
	match tipo:
		"mover":
			return _comando_mover(comando)
		"parar":
			return _comando_parar(comando)
		"fundar":
			return _comando_fundar(comando)
		"renomear":
			return _comando_renomear(comando)
		"pesquisar":
			return _comando_pesquisar(comando)
		"cancelar_pesquisa":
			return _comando_cancelar_pesquisa(comando)
		"produzir":
			return _comando_produzir(comando)
		"cancelar":
			return _comando_cancelar(comando)
		"atacar":
			return _comando_atacar(comando)
		"fortificar":
			return _comando_fortificar(comando)
		"promover":
			return _comando_promover(comando)
		"adotar_politica":
			return _comando_adotar_politica(comando)
		"escolher_doutrina":
			return _comando_escolher_doutrina(comando)
		"usar_grande_pessoa":
			return _comando_usar_grande_pessoa(comando)
		"dormir":
			return _comando_dormir(comando)
		"despertar":
			return _comando_despertar(comando)
		"melhorar":
			return _comando_melhorar(comando)
		"explorar":
			return _comando_explorar(comando)
		"desbandar":
			return _comando_desbandar(comando)
		"comprar_tile":
			return _comando_comprar_tile(comando)
		"diplomacia":
			return _comando_diplomacia(comando)
		"presentear_ouro":
			return _comando_presentear_ouro(comando)
		"presentear_unidade":
			return _comando_presentear_unidade(comando)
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
	# Casa que veio do arquivo: o retrato grava {"x", "y"} e sem esta linha o general carregava com
	# a casa sentinela, que é o que a prova de assinatura do autoteste pegou em 13/12/2026.
	if v is Dictionary and v.has("x") and v.has("y"):
		return Vector2i(int(v["x"]), int(v["y"]))
	return Vector2i(-9999, -9999)


# O oceano não existe como tipo no mapa: só há "água". A distinção costa/oceano é derivada, como
# manda a nota 84, seção 8: água sem nenhum vizinho de terra é oceano, e água com terra ao lado é
# costa. Quem embarca na clássica/medieval fica na costa; oceano vem na renascentista.
func _eh_oceano(casa: Vector2i) -> bool:
	if String(mapa.tipo(casa)) != "água":
		return false
	for vizinho_bruto in mapa.vizinhos(casa):
		var vizinho: Vector2i = vizinho_bruto
		if mapa.passavel(vizinho):
			return false
	return true


# Peça de terra em cima da água está embarcada. O estado é inferido da casa, não guardado: o navio
# é da água por classe e nunca embarca. Só militar e civil embarcam, como diz o módulo.
func _embarcada(unidade: Dictionary) -> bool:
	if _classe_de(String(unidade.get("tipo", ""))) == "naval":
		return false
	return String(mapa.tipo(unidade.get("tile", Vector2i(-9999, -9999)))) == "água"


# O dono só embarca com a tecnologia de navegação concluída. Bárbaro (dono negativo) não tem
# pesquisa e nunca embarca.
func _dono_pode_embarcar(dono: int) -> bool:
	if int(dono) < 0:
		return false
	var concluidas: Array = tecnologias_concluidas(int(dono))
	return concluidas.has(EMBARQUE.TECH)


# O Farol de Alexandria vale para quem o ergueu: mais um movimento para as peças embarcadas.
func _tem_farol(dono: int) -> bool:
	return MARAVILHAS.dono_da_maravilha(maravilhas, EMBARQUE.MARAVILHA_FAROL) == int(dono)


# Movimento com que a peça acorda no turno. Embarque troca o número: a era dá 2/3/4 e o Farol soma
# 1. Fora da água vale o movimento de sempre, que é o campo movimentos_max gravado na criação.
func _movimento_do_turno(unidade: Dictionary) -> int:
	if _embarcada(unidade):
		var dono := int(unidade.get("dono", DONO_DA_VEZ))
		return EMBARQUE.movimento_da_era(era_do_dono(dono)) + EMBARQUE.movimento_extra_do_farol(_tem_farol(dono))
	return int(unidade.get("movimentos_max", MOVIMENTOS_PADRAO))


# Domínio do movimento: quem anda em terra não entra em água, e quem anda em água não entra em
# terra. O dado já declara a classe (naval no trirreme, na galera e na caravela; o resto do
# catálogo é terra, colono incluído), então a regra é uma só e mora aqui: comando de mover, passo
# da rota, busca de caminho, prévia do ponteiro e casa onde a unidade nasce perguntam para esta
# função. Cidade de outro dono também não é casa de passagem: entrar nela é ataque, e ataque é
# outra ordem, com outra prévia.
# Com embarque (fase C9) a regra ganha duas exceções: terra com navegação entra na água, e o navio
# costeiro (trirreme, galera, caravela) não entra em oceano; a água aberta só vem na renascentista.
func passavel_pela_unidade(unidade: Dictionary, casa: Vector2i) -> bool:
	if not mapa.existe(casa):
		return false
	var tipo := String(unidade.get("tipo", ""))
	var dono := int(unidade.get("dono", DONO_DA_VEZ))
	var agua := String(mapa.tipo(casa)) == "água"
	if _classe_de(tipo) == "naval":
		if not agua:
			return false
		if EMBARQUE.navio_precisa_costa(tipo) and _eh_oceano(casa):
			return false
	elif agua:
		if not _dono_pode_embarcar(dono):
			return false
		if not EMBARQUE.pode_oceano(era_do_dono(dono)) and _eh_oceano(casa):
			return false
	elif not mapa.passavel(casa):
		return false
	var cidade: Dictionary = cidade_no_tile(casa)
	if not cidade.is_empty() and int(cidade.get("dono", -1)) != dono:
		return false
	return true


# Custo de entrar na casa para esta unidade. Em terra vale a tabela do mapa, sem invenção; na água
# o navio paga CUSTO_NAVIO por casa e a peça embarcada paga o custo da água, porque a tabela cobra
# zero da água e rota de custo zero não anda.
func custo_do_passo(unidade: Dictionary, casa: Vector2i) -> int:
	if _classe_de(String(unidade.get("tipo", ""))) == "naval":
		return CUSTO_NAVIO if String(mapa.tipo(casa)) == "água" else 0
	if String(mapa.tipo(casa)) == "água":
		return EMBARQUE.custo_do_passo_na_agua()
	var custo := int(mapa.custo_movimento(casa))
	# A estrada corta o custo da casa: fica valendo o menor entre o terreno e a melhoria. Casa
	# com floresta a 2 passa a 1 com estrada, casa de planície que já custa 1 não muda. A leitura
	# do catálogo é a mesma da conta de rendimento, então obra recém-terminada conta na hora.
	var da_casa := String(melhorias_das_casas.get(casa, ""))
	if not da_casa.is_empty():
		var da_estrada := MELHORIAS.custo_de_movimento(catalogo_melhorias, da_casa)
		if da_estrada > 0:
			custo = mini(custo, da_estrada)
	return custo


# A casa tem água vizinha? É a pergunta que o porto faz antes de aceitar a obra, e quem responde
# é o mapa: a melhoria não conhece geometria e a casa de água não aceita obra de terra.
func encosta_na_agua(casa: Vector2i) -> bool:
	for vizinha_variante in mapa.vizinhos(casa):
		if String(mapa.tipo(vizinha_variante)) == "água":
			return true
	return false


# A busca de caminho é a mesma para todo mundo; o que muda é de quem é o caminho. Sem unidade
# (chamada antiga da interface e das ferramentas) vale a regra de terra de sempre, que é o caminho
# de mapa que existia antes do domínio.
func caminho(origem: Vector2i, destino: Vector2i, alcance: int, unidade := {}) -> Array:
	return _caminho(origem, destino, alcance, unidade)


func _passavel_no_caminho(unidade, casa: Vector2i) -> bool:
	if typeof(unidade) != TYPE_DICTIONARY or not unidade.has("tipo"):
		return mapa.passavel(casa)
	return passavel_pela_unidade(unidade, casa)


func _custo_no_caminho(unidade, casa: Vector2i) -> int:
	if typeof(unidade) != TYPE_DICTIONARY or not unidade.has("tipo"):
		return int(mapa.custo_movimento(casa))
	return custo_do_passo(unidade, casa)


# A rota do jogador pisa só em casa que ele já viu. Sem esta guarda a busca recebia o mapa
# inteiro e escolhia o desvio pelo terreno que o jogador não conhece: a linha desenhada parava
# na névoa, mas o pedaço visível dela já tinha sido calculado com a informação escondida. Para
# o rival nada aperta, porque `explorado_por` responde verdadeiro para quem não é o dono da vez
# (decisão escrita da névoa: o rival enxerga tudo de propósito).
func _conhecida_no_caminho(unidade, casa: Vector2i) -> bool:
	if typeof(unidade) != TYPE_DICTIONARY or not unidade.has("dono"):
		return true
	return explorado_por(int(unidade.dono), casa)


# Rota que falta percorrer, começando pela casa atual: é o que a interface desenha como linha da
# unidade até o destino. Devolve vazio para unidade inexistente, unidade parada e unidade que já
# chegou. É leitura pura: não gasta movimento, não recalcula visão e não toca em nó de cena.
func rota_da_unidade(id: int) -> Array[Vector2i]:
	var saida: Array[Vector2i] = []
	var u := unidade_por_id(id)
	if u.is_empty():
		return saida
	var restante: Array = u.get("rota", [])
	if restante.is_empty():
		return saida
	saida.append(u.tile)
	for passo_bruto in restante:
		var passo: Vector2i = passo_bruto
		saida.append(passo)
	return saida


# Onde a unidade vai parar ao fim de cada turno da rota agendada, para a interface numerar as
# casas. Devolve uma lista de {turno, indice, casa}: o turno começa em 1 (o turno em curso), o
# índice é a posição na rota que rota_da_unidade devolve (0 é a casa atual) e a casa é o destino
# daquele turno. O último item é o destino quando a rota termina; um bloqueio no caminho deixa a
# numeração na última parada antes do bloqueio, e a caminhada de verdade recalcula a cada turno.
#
# A conta roda numa cópia da unidade, com o mesmo _andar_pela_rota da regra, e em silêncio: o
# jogador não recebe aviso de parada por uma simulação que ele nem pediu. É leitura pura: o
# estado da partida não muda. Rota que o turno atual já consome inteira devolve lista vazia,
# porque não há parada futura para numerar; rota que o turno atual não começa (movimento zero ou
# primeiro passo caro) devolve o número 1 na casa em que a unidade está.
func paradas_da_rota(id: int) -> Array[Dictionary]:
	var saida: Array[Dictionary] = []
	var u := unidade_por_id(id)
	if u.is_empty():
		return saida
	var restante: Array = u.get("rota", [])
	if restante.is_empty():
		return saida
	var caminho := rota_da_unidade(id)
	var copia: Dictionary = u.duplicate(true)
	copia["rota"] = restante.duplicate()
	_andar_pela_rota(copia, true)
	if String(copia.get("motivo_parada", "")) != "":
		return saida
	var andados_agora := restante.size() - (copia.get("rota", []) as Array).size()
	if andados_agora >= restante.size():
		return saida
	saida.append({"turno": 1, "indice": andados_agora, "casa": caminho[andados_agora]})
	var turno := 2
	var total := andados_agora
	while not (copia.get("rota", []) as Array).is_empty():
		var antes: int = (copia.get("rota", []) as Array).size()
		var movimentos := _movimento_do_turno(copia)
		if movimentos <= 0:
			break
		copia.movimentos = movimentos
		_andar_pela_rota(copia, true)
		if String(copia.get("motivo_parada", "")) != "":
			break
		var depois: int = (copia.get("rota", []) as Array).size()
		if depois >= antes:
			break
		total += antes - depois
		saida.append({"turno": turno, "indice": total, "casa": caminho[total]})
		turno += 1
	return saida


# Por que a caminhada desta unidade parou sozinha, ou vazio quando ela não foi interrompida. É
# leitura pura, e é o que o painel mostra ao lado do cartão da unidade.
func motivo_da_parada(id: int) -> String:
	var u := unidade_por_id(id)
	if u.is_empty():
		return ""
	return String(u.get("motivo_parada", ""))


# Prévia da ordem de mover: a validação do comando, sem tocar no estado. Existe porque a interface
# desenha a hipótese do ponteiro, e a prévia precisa responder mesmo quando a unidade já tem rota
# agendada: a rota é desenho, e o ponteiro continua sendo pergunta. Devolve o motivo exato da
# recusa, a rota inteira e o custo dela em movimento.
func previsao_de_movimento(unidade_id: int, destino: Vector2i, jogador := DONO_DA_VEZ) -> Dictionary:
	var u := unidade_por_id(unidade_id)
	if u.is_empty():
		return {"ok": false, "motivo": "unidade inexistente", "rota": [], "custo": 0}
	if int(u.dono) != int(jogador):
		return {"ok": false, "motivo": "unidade de outro jogador", "rota": [], "custo": 0}
	var ordem := _avaliar_mover(u, destino, false)
	var motivo := String(ordem.motivo)
	if motivo != "":
		return {"ok": false, "motivo": motivo, "rota": [], "custo": 0}
	var rota: Array = ordem.get("rota", [])
	var custo := 0
	for passo_bruto in rota:
		custo += custo_do_passo(u, passo_bruto)
	return {"ok": true, "motivo": "", "rota": rota, "custo": custo,
		"parcial": bool(ordem.get("parcial", false)),
		"ate": Vector2i(rota[rota.size() - 1]) if not rota.is_empty() else destino}


# ------------------------------------------------------- ordem em grupo (fatia 10)
# Seleção múltipla não empilha, porque o jogo não empilha: o grupo recebe o mesmo destino, uma peça
# por vez, e cada peça depois da primeira fica na casa livre mais perto do destino. Quem escolhe a
# vaga é esta função, não a cena, para a ordem ser a mesma em qualquer máquina e para a suíte poder
# provar o plano sem abrir tela.
const RAIO_DO_GRUPO := 2
const VAGA_NENHUMA := Vector2i(-999, -999)


# O plano do grupo, em função pura sobre ids e casas: a mesma seleção dá sempre o mesmo plano.
# A peça de menor id fica com a casa clicada, quando ela é legal para essa peça; as seguintes
# recebem a vaga mais perto do destino dentro de RAIO_DO_GRUPO, por anel crescente e, dentro do
# anel, por linha e depois por coluna. Casa já prometida a outra peça não é oferecida de novo.
# Devolve o plano, as peças que já estavam no destino e as recusas com o motivo exato.
func plano_do_grupo(ids: Array, destino: Vector2i, jogador := DONO_DA_VEZ) -> Dictionary:
	var pedidos: Array[int] = []
	for bruto in ids:
		var id := int(bruto)
		if not pedidos.has(id):
			pedidos.append(id)
	pedidos.sort()
	var plano: Array = []
	var parados: Array = []
	var recusados: Array = []
	var tomadas: Dictionary = {}
	for id in pedidos:
		var u := unidade_por_id(id)
		if u.is_empty():
			recusados.append({"unidade": id, "motivo": "unidade inexistente"})
			continue
		if int(u.dono) != int(jogador):
			recusados.append({"unidade": id, "motivo": "unidade de outro jogador"})
			continue
		if u.tile == destino:
			parados.append({"unidade": id, "motivo": "já está na casa do destino"})
			continue
		var alvo := destino
		if tomadas.has(alvo) or String(_avaliar_mover(u, alvo, false).motivo) != "":
			alvo = _vaga_do_grupo(u, destino, tomadas)
		if alvo == VAGA_NENHUMA:
			recusados.append({"unidade": id, "motivo": "sem casa livre perto do destino"})
			continue
		tomadas[alvo] = id
		plano.append({"unidade": id, "destino": alvo})
	return {"destino": destino, "plano": plano, "parados": parados, "recusados": recusados}


# A vaga de uma peça do grupo: anel a anel a partir do destino, sem repetir casa já prometida,
# sem casa ocupada, sem casa que a peça não atravessa e sem casa que a ordem recusaria.
func _vaga_do_grupo(u: Dictionary, destino: Vector2i, tomadas: Dictionary) -> Vector2i:
	for raio in range(1, RAIO_DO_GRUPO + 1):
		for y in range(destino.y - raio, destino.y + raio + 1):
			for x in range(destino.x - raio, destino.x + raio + 1):
				var casa := Vector2i(x, y)
				if _distancia_hex(destino, casa) != raio:
					continue
				if tomadas.has(casa) or not mapa.existe(casa):
					continue
				if not unidade_no_tile(casa).is_empty():
					continue
				if not passavel_pela_unidade(u, casa):
					continue
				if String(_avaliar_mover(u, casa, false).motivo) != "":
					continue
				return casa
	return VAGA_NENHUMA


# A ordem do grupo de verdade: planeja e executa na ordem do plano, que é a ordem dos ids. Cada
# peça passa pelo mesmo comando de mover de sempre, então vale a mesma validação, a mesma rota
# guardada e o mesmo gasto de movimento de uma peça sozinha. Peça recusada não trava as outras.
func mover_em_grupo(ids: Array, destino: Vector2i, jogador := DONO_DA_VEZ) -> Dictionary:
	var conta := plano_do_grupo(ids, destino, jogador)
	var feitos: Array = []
	var recusados: Array = conta.recusados.duplicate()
	for item in conta.plano:
		var id := int(item["unidade"])
		var res := executar({"tipo": "mover", "unidade": id, "destino": item["destino"]})
		if bool(res.get("ok", false)):
			feitos.append(id)
		else:
			recusados.append({"unidade": id, "motivo": String(res.get("motivo", ""))})
	return {"ok": not feitos.is_empty(), "feitos": feitos, "recusados": recusados,
		"parados": conta.parados, "plano": conta.plano}


# A validação da ordem de mover, em um lugar só: o comando e a prévia do ponteiro perguntam para
# cá, e é isso que faz a casa destacada ser exatamente a casa que o clique aceita. Devolve o
# motivo da recusa (vazio quando a ordem vale) e a rota inteira que a ordem usaria.
func _avaliar_mover(u: Dictionary, destino: Vector2i, aguardar: bool) -> Dictionary:
	if not mapa.existe(destino):
		return {"motivo": "destino inválido", "rota": []}
	if destino == u.tile:
		return {"motivo": "destino igual à origem", "rota": []}
	var cidade: Dictionary = cidade_no_tile(destino)
	if not cidade.is_empty() and int(cidade.get("dono", -1)) != int(u.dono):
		return {"motivo": "casa ocupada", "rota": []}
	# O domínio da unidade vem antes da ocupação: casa onde a peça não entra é destino inválido,
	# mesmo que tenha alguém nela.
	if not passavel_pela_unidade(u, destino):
		return {"motivo": "destino inválido", "rota": []}
	# A casa aceita uma peça de combate e uma civil: só o ocupante da mesma família disputa a
	# vaga e recusa a entrada. A de outra família divide a casa sem motivo de recusa.
	if not cabe_na_casa(u, destino):
		# `aguardar` é o pedido do adversário em lote, não o clique do jogador: em vez de recusar, a
		# unidade agenda o destino e espera a casa vagar no próximo turno. Sem isso duas peças
		# do adversário que querem passar uma pela outra viram ordem recusada na tela do jogador,
		# que é sintoma de plano desalinhado, não de regra.
		if not aguardar:
			return {"motivo": "casa ocupada", "rota": []}
	# Falta de movimento não recusa ordem de mover: a rota é agendada e a unidade anda quando o
	# movimento renovar no turno seguinte. Era essa a promessa do "Botão direito move", e a recusa
	# "unidade sem movimentos" a quebrava: com 0 de 2 o clique não deixava nem a linha desenhada.
	# O que continua sendo recusa é o que nenhum turno resolve: destino fora do mapa, casa onde a
	# peça não entra, casa com peça da mesma família e destino sem caminho nenhum.
	# A rota é a inteira, sem teto de movimento: o que o turno não alcança fica agendado. A
	# mensagem da recusa por falta de rota continua sendo a de hoje ("no alcance"), mas o alcance
	# de agora é o mapa inteiro: o que sobra de impossível é destino ilhado, sem caminho nenhum.
	# Névoa antes da busca: a rota do jogador só pisa em casa que ele já viu, e é a busca que
	# recusa o resto. Sem esta regra o caminho inteiro saía do mapa conhecido, então a parte
	# visível da linha carregava desvio escolhido em terreno escondido (fatia 12).
	var rota: Array = _caminho(u.tile, destino, ALCANCE_DA_ROTA, u)
	# Destino que o dono ainda não viu: o plano vai até a casa conhecida que mais aproxima a peça
	# do destino, e o turno seguinte, com a névoa que o próprio passo abriu, continua de onde
	# parou. A ordem não é recusada, porque marchar para o escuro é gesto de sempre do jogador.
	if rota.is_empty():
		rota = _rota_ate_a_nevoa(u, destino)
	if rota.is_empty():
		return {"motivo": "sem caminho no alcance", "rota": []}
	var parcial := Vector2i(rota[rota.size() - 1]) != destino
	return {"motivo": "", "rota": rota, "parcial": parcial}


func _comando_mover(comando: Dictionary) -> Dictionary:
	var u := unidade_por_id(int(comando.get("unidade", -1)))
	if u.is_empty():
		return _falha("unidade inexistente")
	if int(u.dono) != int(comando.get("jogador", DONO_DA_VEZ)):
		return _falha("unidade de outro jogador")
	var destino := _ponto(comando.get("destino", null))
	var ordem := _avaliar_mover(u, destino, bool(comando.get("aguardar", false)))
	var motivo := String(ordem.motivo)
	if motivo != "":
		return _falha(motivo)
	u.rota = ordem.get("rota", [])
	# Ordem dada à mão vence a exploração automática: o jogador toma o comando de volta.
	u.explorando = false
	# Sair da casa cancela a obra: melhoria se ergue parada, e o turno de trabalho já feito
	# não fica guardado para quando a peça voltar. A taxa de cancelamento é a mesma regra do
	# fim do turno; aqui ela roda na hora para o painel não mostrar obra de peça que saiu.
	_cancelar_obra(u)
	# Ordem nova é caminhada nova: o motivo da parada anterior deixa de valer.
	u.motivo_parada = ""
	var gasto := _andar_pela_rota(u)
	_recalcular_visao()
	# `parcial` avisa a tela que o destino ainda está na névoa e que a peça vai só até a borda do
	# que o jogador conhece: a linha desenhada é a rota inteira do plano, sem passo escondido.
	return {"ok": true, "motivo": "", "eventos": [], "gasto": gasto,
		"parcial": bool(ordem.get("parcial", false))}


func _comando_parar(comando: Dictionary) -> Dictionary:
	var u := unidade_por_id(int(comando.get("unidade", -1)))
	if u.is_empty():
		return _falha("unidade inexistente")
	if int(u.dono) != int(comando.get("jogador", DONO_DA_VEZ)):
		return _falha("unidade de outro jogador")
	# Desistir da rota é ordem explícita e não custa movimento: a unidade fica na casa em que
	# está e para de andar sozinha. Desistir de quem já está parado é aceito e não faz nada.
	u.rota = []
	u.motivo_parada = ""
	return {"ok": true, "motivo": "", "eventos": []}


# Posturas da unidade: fortificar, dormir, despertar, explorar e desbandar. Nenhuma delas move
# a peça no mesmo clique por acaso: a postura muda o que acontece nos turnos seguintes, e quem lê
# o estado é o combate (defesa), a virada do turno (quem acorda, quem anda sozinho) e o cartão.
# O retrato da unidade carrega as marcas "fortificado" e "dormindo", então a tela não guarda
# estado paralelo.
func _comando_fortificar(comando: Dictionary) -> Dictionary:
	var u := unidade_por_id(int(comando.get("unidade", -1)))
	if u.is_empty():
		return _falha("unidade inexistente")
	if int(u.dono) != int(comando.get("jogador", DONO_DA_VEZ)):
		return _falha("unidade de outro jogador")
	if int(u.get("forca", 0)) <= 0:
		return _falha("unidade civil nao fortifica")
	# Entrincheirar custa o movimento do turno: quem fortifica não anda mais hoje. A defesa
	# maior vale enquanto a unidade não sai da casa, e quem a tira de lá é _largar_postura.
	u.fortificado = true
	u.dormindo = false
	u.explorando = false
	u.rota = []
	u.movimentos = 0
	return {"ok": true, "motivo": "", "eventos": []}


# - promover {"tipo": "promover", "unidade": id, "promocao": id}: gasta a experiência da unidade
#   numa das promoções da classe dela. A recusa sai com o motivo da ficha, e não com um texto
#   novo: o painel mostra o mesmo motivo antes do clique. Promoção que mexe em movimento sobe o
#   teto da unidade e o movimento que sobrou no turno, senão ela só valeria amanhã.
func _comando_promover(comando: Dictionary) -> Dictionary:
	var u := unidade_por_id(int(comando.get("unidade", -1)))
	if u.is_empty():
		return _falha("unidade inexistente")
	if int(u.dono) != int(comando.get("jogador", DONO_DA_VEZ)):
		return _falha("unidade de outro jogador")
	var id := String(comando.get("promocao", ""))
	var escolhidas: Array = u.get("promocoes", [])
	var motivo := PROMOCOES.bloqueio(id, _classe_de(String(u.tipo)), int(u.get("xp", 0)), escolhidas)
	if motivo != "":
		return _falha(motivo)
	escolhidas.append(id)
	u["promocoes"] = escolhidas
	_ajustar_movimento_da_promocao(u)
	return {"ok": true, "motivo": "", "eventos": [], "promocoes": escolhidas.duplicate(),
		"xp": int(u.get("xp", 0)), "nivel": PROMOCOES.nivel(int(u.get("xp", 0)))}


# Movimento depois de promoção. O teto vem da tabela de unidades mais o que as promoções somam,
# e a diferença entra também no movimento do turno: comprar Navegação Costeira no meio do turno
# tem de deixar o navio andar a casa nova agora, não no turno que vem.
func _ajustar_movimento_da_promocao(u: Dictionary) -> void:
	var tipo := String(u.get("tipo", ""))
	var base := int(catalogo_unidades.get(tipo, {}).get("movimento", MOVIMENTOS_PADRAO))
	var em_agua := _classe_de(tipo) == "naval"
	var teto := PROMOCOES.movimento_efetivo(base, u.get("promocoes", []), em_agua, false)
	var diferenca := teto - int(u.get("movimentos_max", base))
	if diferenca != 0:
		u["movimentos_max"] = teto
		u["movimentos"] = maxi(0, int(u.get("movimentos", 0)) + diferenca)


# Tudo o que o cartão da unidade precisa saber sobre promoção, numa resposta só: XP, nível, o
# marco seguinte, o que já foi escolhido e, para cada opção que ainda não foi comprada, o motivo
# de ela estar liberada ou travada. O painel não recria a regra, ele desenha esta lista.
func promocoes_da_unidade(unidade_id: int) -> Dictionary:
	var u := unidade_por_id(unidade_id)
	if u.is_empty():
		return {}
	var classe := _classe_de(String(u.tipo))
	var xp := int(u.get("xp", 0))
	var escolhidas: Array = u.get("promocoes", [])
	var opcoes: Array = []
	for bruto in PROMOCOES.da_classe(classe):
		var id := String(bruto)
		opcoes.append({
			"id": id, "nome": PROMOCOES.nome(id), "efeito": String(PROMOCOES.ficha(id).get("efeito", "")),
			"custo": PROMOCOES.custo(id), "escolhida": escolhidas.has(id),
			"bloqueio": PROMOCOES.bloqueio(id, classe, xp, escolhidas),
		})
	return {
		"unidade": unidade_id, "classe": classe, "xp": xp, "xp_barbaro": int(u.get("xp_barbaro", 0)),
		"nivel": PROMOCOES.nivel(xp), "proximo_marco": PROMOCOES.proximo_marco(xp),
		"escolhidas": escolhidas.duplicate(), "opcoes": opcoes,
	}


# O que o botão Promover precisa para nascer aceso ou apagado: as opções livres agora e, quando
# não há nenhuma, o motivo em português de jogador. A tradução mora aqui, junto da regra, para o
# painel não manter uma segunda cópia dos bloqueios do módulo.
func promocao_do_cartao(unidade_id: int) -> Dictionary:
	var cartao := promocoes_da_unidade(unidade_id)
	if cartao.is_empty():
		return {"pode": false, "motivo": "", "opcoes": []}
	var livres: Array = []
	var motivo := ""
	for bruto in cartao.get("opcoes", []):
		var opcao: Dictionary = bruto
		if bool(opcao.get("escolhida", false)):
			continue
		var bloqueio := String(opcao.get("bloqueio", ""))
		if bloqueio == "":
			livres.append({
				"id": String(opcao.get("id", "")),
				"nome": PROMOCOES.nome(String(opcao.get("id", ""))),
				"efeito": PROMOCOES.efeito_na_tela(String(opcao.get("id", ""))),
			})
		elif motivo == "":
			motivo = _texto_do_bloqueio_da_promocao(bloqueio)
	return {
		"pode": not livres.is_empty(), "motivo": motivo if livres.is_empty() else "",
		"opcoes": livres, "xp": int(cartao.get("xp", 0)), "nivel": int(cartao.get("nivel", 0)),
		"proximo_marco": int(cartao.get("proximo_marco", -1)),
		"escolhidas": (cartao.get("escolhidas", []) as Array).duplicate(),
	}


func _texto_do_bloqueio_da_promocao(bloqueio: String) -> String:
	# O módulo devolve o bloqueio em chave curta e sem acento; a tela escreve a frase do jogador.
	if bloqueio.begins_with("exige "):
		return "Exige %s de experiência" % bloqueio.trim_prefix("exige ").get_slice(" ", 0)
	match bloqueio:
		"ja escolhida":
			return "Já escolhida"
		"escolhida na producao":
			return "Escolhida na produção"
		"nao e desta classe":
			return "Não é desta classe"
		"promocao desconhecida":
			return "Promoção desconhecida"
	return bloqueio.capitalize()


# ------------------------------------------------------------------ política e doutrina


# As dezoito chaves de efeito, somadas, por dono. Política social e doutrina são dois catálogos,
# mas o efeito é um número só: quem aplica lê esta soma e não precisa saber de onde veio. O cache
# é refeito a cada escolha e ao recomeçar a partida, e não a cada turno, porque adotar é a única
# coisa que muda a soma.
func bonus_das_escolhas(dono: int) -> Dictionary:
	var chave := int(dono)
	if _bonus_das_escolhas.has(chave):
		return _bonus_das_escolhas[chave]
	var soma := {}
	for nome_bruto in DOUTRINAS.CHAVES:
		soma[String(nome_bruto)] = 0
	# Chave que não é do catálogo de doutrina mas o agregador precisa: o percentual de produção
	# que vale só ao erguer maravilha.
	soma["producao_de_maravilha_pct"] = 0
	var j := jogador(dono)
	if not j.is_empty():
		var da_politica: Dictionary = POLITICAS.soma_dos_efeitos(j.get("politicas", []))
		# O producao_pct da política é "+25% de produção ao construir maravilha" e o da doutrina é
		# "+10% de produção" geral: é a mesma chave com dois sentidos. A política sai da soma geral
		# e entra na chave da obra, senão a doutrina viraria bônus de maravilha e a política,
		# produção de tudo. O desvio fica dito aqui porque é o único do agregador.
		soma["producao_de_maravilha_pct"] = int(da_politica.get("producao_pct", 0))
		da_politica.erase("producao_pct")
		_somar_no_bonus(soma, da_politica)
		_somar_no_bonus(soma, DOUTRINAS.soma_dos_efeitos(j.get("doutrinas", [])))
	_bonus_das_escolhas[chave] = soma
	return soma


func _somar_no_bonus(soma: Dictionary, fonte: Dictionary) -> void:
	for nome in fonte.keys():
		var chave := String(nome)
		soma[chave] = int(soma.get(chave, 0)) + int(fonte[nome])


# Era do dono é a da tecnologia mais adiantada que ele concluiu, na mesma ordem de eras que a
# doutrina usa. Quem não concluiu nada está na era antiga, que é onde a partida começa: sem isso
# a primeira doutrina ficaria presa para sempre, porque a era não existe em lugar nenhum do estado.
func era_do_dono(dono: int) -> String:
	var atual := 0
	var concluidas: Array = pesquisa.get(int(dono), {}).get("concluidas", [])
	for tec_bruta in concluidas:
		var era := String(tecnologias.get(String(tec_bruta), {}).get("era", ""))
		var posicao := DOUTRINAS.ERAS.find(era)
		if posicao > atual:
			atual = posicao
	return String(DOUTRINAS.ERAS[atual])


# Custo de unidade com o desconto de política e doutrina. A conta mora numa função só porque o
# painel da cidade, a lista do dono e a fila de produção precisam do mesmo número: desconto
# aplicado num lugar e não no outro faria a tela anunciar um preço e a cidade pagar outro. A
# chave é negativa na tabela (desconto), então o sinal entra direto no multiplicador.
func custo_de_unidade(tipo: String, dono: int) -> int:
	var dados: Dictionary = catalogo_unidades.get(tipo, {})
	var base := int(dados.get("custo", 0))
	var pct := int(bonus_das_escolhas(dono).get("custo_de_unidade_pct", 0))
	if pct == 0 or base <= 0:
		return base
	return maxi(1, roundi(float(base) * (1.0 + float(pct) / 100.0)))


func _comando_adotar_politica(comando: Dictionary) -> Dictionary:
	# Adotar política gasta cultura do saldo do dono e não pede cidade: a escolha é do império.
	var dono := int(comando.get("jogador", DONO_DA_VEZ))
	var j := jogador(dono)
	if j.is_empty():
		return _falha("jogador invalido")
	var id := String(comando.get("politica", ""))
	var escolhidas: Array = j.get("politicas", [])
	var motivo := POLITICAS.bloqueio(id, int(j.cultura), escolhidas)
	if motivo != "":
		# A recusa leva a frase de tela junto: quem chama não precisa conhecer a tabela de
		# motivos do módulo, e o texto acentuado mora do lado de quem desenha.
		var recusa := _falha(motivo)
		recusa["motivo_jogador"] = _texto_do_bloqueio_da_politica(motivo)
		return recusa
	var custo := POLITICAS.custo(id)
	j.cultura = maxi(0, int(j.cultura) - custo)
	var lista: Array = escolhidas.duplicate()
	lista.append(id)
	j["politicas"] = lista
	_bonus_das_escolhas.clear()
	_avisar("politica", "%s adotou a política %s." % [String(j.nome), POLITICAS.nome(id)], dono)
	return {"ok": true, "motivo": "", "eventos": ["politica"]}


func _comando_escolher_doutrina(comando: Dictionary) -> Dictionary:
	# Doutrina não custa cultura: ela é conquistada pela era, e a escolha é qual das duas daquela
	# era vale. O bloqueio do módulo é quem confere era, repetida e o teto de sete.
	var dono := int(comando.get("jogador", DONO_DA_VEZ))
	var j := jogador(dono)
	if j.is_empty():
		return _falha("jogador invalido")
	var id := String(comando.get("doutrina", ""))
	var escolhidas: Array = j.get("doutrinas", [])
	var motivo := DOUTRINAS.bloqueio(id, era_do_dono(dono), escolhidas)
	if motivo != "":
		var recusa := _falha(motivo)
		recusa["motivo_jogador"] = _texto_do_bloqueio_da_doutrina(motivo)
		return recusa
	var lista: Array = escolhidas.duplicate()
	lista.append(id)
	j["doutrinas"] = lista
	_bonus_das_escolhas.clear()
	_avisar("doutrina", "%s escolheu a doutrina %s." % [String(j.nome), DOUTRINAS.nome(id)], dono)
	return {"ok": true, "motivo": "", "eventos": ["doutrina"]}


# O motivo da recusa em texto de tela. O módulo fala em texto de máquina (sem acento, para as
# provas), e a tradução mora aqui, do lado de quem desenha: é a mesma divisão da promoção.
func _texto_do_bloqueio_da_politica(motivo: String) -> String:
	match motivo:
		"politica que nao existe":
			return "Política que não existe"
		"ramo ja completo":
			return "Este ramo já está completo"
		"ja escolhida":
			return "Já adotada"
		"a anterior deste ramo ainda nao foi escolhida":
			return "A anterior deste ramo ainda não foi adotada"
	if motivo.begins_with("exige "):
		return "Exige %s" % motivo.substr(6)
	return motivo


func _texto_do_bloqueio_da_doutrina(motivo: String) -> String:
	match motivo:
		"doutrina que nao existe":
			return "Doutrina que não existe"
		"ja escolhida":
			return "Já escolhida"
		"as sete ja foram escolhidas":
			return "As sete já foram escolhidas"
	if motivo.begins_with("exige a era "):
		return "Exige a era %s" % motivo.substr(12)
	return motivo


# O catálogo da tela de políticas, no formato que a placa genérica de escolhas desenha. As três
# seções são os três ramos, na ordem do módulo, e cada linha diz o preço, o efeito e por que está
# travada quando está. `custo_texto` existe para a placa não precisar saber que política custa
# cultura e doutrina não custa nada.
func catalogo_de_politicas(dono: int) -> Dictionary:
	var j := jogador(dono)
	var escolhidas: Array = j.get("politicas", [])
	var saldo := int(j.get("cultura", 0))
	var secoes := []
	for ramo_bruto in POLITICAS.RAMOS:
		var ramo := String(ramo_bruto)
		var itens := []
		for id_bruto in POLITICAS.do_ramo(ramo):
			var id := String(id_bruto)
			itens.append(_item_de_politica(id, saldo, escolhidas))
		secoes.append({"titulo": POLITICAS.nome_do_ramo(ramo), "itens": itens})
	return {
		"titulo": "Políticas sociais",
		"resumo": "%d de %d adotadas" % [escolhidas.size(), POLITICAS.IDS.size()],
		"saldo": "%d de cultura" % saldo,
		"rodape": "Clique numa política livre para adotar. Esc fecha.",
		"fechar_texto": "Fechar",
		"secoes": secoes,
	}


func _item_de_politica(id: String, saldo: int, escolhidas: Array) -> Dictionary:
	var motivo := POLITICAS.bloqueio(id, saldo, escolhidas)
	var estado := "livre"
	if escolhidas.has(id):
		estado = "adotada"
	elif motivo != "":
		estado = "bloqueada"
	return {
		"id": id, "nome": POLITICAS.nome(id),
		"custo_texto": "%d de cultura" % POLITICAS.custo(id),
		"efeito": String(POLITICAS.ficha(id).get("efeito", "")),
		"estado": estado,
		"motivo": "" if estado != "bloqueada" else _texto_do_bloqueio_da_politica(motivo),
	}


# O catálogo da tela de doutrinas: uma seção por era, as oito sempre na tela. Mostrar a era que
# ainda não chegou é de propósito, porque a doutrina é a recompensa de chegar nela e o jogador
# precisa ver o que está esperando.
func catalogo_de_doutrinas(dono: int) -> Dictionary:
	var j := jogador(dono)
	var escolhidas: Array = j.get("doutrinas", [])
	var era := era_do_dono(dono)
	var secoes := []
	for era_bruta in DOUTRINAS.ERAS:
		var da_era := String(era_bruta)
		var itens := []
		for id_bruto in DOUTRINAS.da_era(da_era):
			var id := String(id_bruto)
			itens.append(_item_de_doutrina(id, era, escolhidas))
		var titulo := DOUTRINAS.nome_da_era(da_era)
		if da_era == era:
			titulo += "  ·  era atual"
		secoes.append({"titulo": titulo, "itens": itens})
	return {
		"titulo": "Doutrinas",
		"resumo": "%d de %d escolhidas" % [escolhidas.size(), DOUTRINAS.MAXIMAS],
		"saldo": "Era %s" % DOUTRINAS.nome_da_era(era),
		"rodape": "Uma doutrina por era, até sete. Esc fecha.",
		"fechar_texto": "Fechar",
		"secoes": secoes,
	}


func _item_de_doutrina(id: String, era: String, escolhidas: Array) -> Dictionary:
	var motivo := DOUTRINAS.bloqueio(id, era, escolhidas)
	var estado := "livre"
	if escolhidas.has(id):
		estado = "adotada"
	elif motivo != "":
		estado = "bloqueada"
	return {
		"id": id, "nome": DOUTRINAS.nome(id),
		"custo_texto": "sem custo",
		"efeito": String(DOUTRINAS.ficha(id).get("efeito", "")),
		"estado": estado,
		"motivo": "" if estado != "bloqueada" else _texto_do_bloqueio_da_doutrina(motivo),
	}


# O catálogo da tela de grandes pessoas: a mão do dono e os generais que já estão no mapa. O ponto
# de cada tipo mora no saldo porque é ele que diz quanto falta para a próxima nascer, junto da era
# dourada em curso: são os dois estados que não cabem na barra de treze pixels.
func catalogo_de_pessoas(dono: int) -> Dictionary:
	var estado := _estado_das_pessoas(dono)
	var nascidos: Dictionary = estado.get("nascidos", {})
	var pontos: Dictionary = estado.get("pontos", {})
	var progresso := PackedStringArray()
	var nascidas := 0
	for tipo_bruto in GRANDES.TIPOS:
		var tipo := String(tipo_bruto)
		var quantas := int(nascidos.get(tipo, 0))
		nascidas += quantas
		if quantas >= GRANDES.LIMITE_POR_TIPO:
			progresso.append(tipo + " no teto")
			continue
		progresso.append("%s %d/%d" % [tipo, int(pontos.get(tipo, 0)), GRANDES.limiar(quantas)])
	var barra := barra_da_dourada(dono)
	var saldo := "  ·  ".join(progresso)
	if barra != "":
		saldo += "  ·  " + barra
	var contagem := {}
	for bruto in estado.get("disponiveis", []):
		if typeof(bruto) != TYPE_DICTIONARY:
			continue
		var tipo := String(bruto.get("tipo", ""))
		if tipo.is_empty():
			continue
		contagem[tipo] = int(contagem.get(tipo, 0)) + 1
	var na_mao := []
	var somados := 0
	for tipo_bruto in GRANDES.TIPOS:
		var tipo := String(tipo_bruto)
		var quantos := int(contagem.get(tipo, 0))
		if quantos <= 0:
			continue
		somados += quantos
		var nome := "Grande " + tipo
		if quantos > 1:
			nome += "  ·  %d esperando" % quantos
		na_mao.append({
			"id": tipo, "nome": nome, "custo_texto": "sem custo",
			"efeito": _texto_do_efeito_da_pessoa(tipo),
			"estado": "livre", "motivo": "",
		})
	if na_mao.is_empty():
		na_mao.append({
			"id": "nenhuma", "nome": "Nenhuma grande pessoa esperando",
			"custo_texto": "sem custo",
			"efeito": "O ponto de cada tipo sobe com o rendimento das cidades grandes e com as maravilhas. O general soma no combate.",
			"estado": "bloqueada", "motivo": "junte pontos",
		})
	var no_mapa := []
	for bruto in estado.get("generais", []):
		if typeof(bruto) != TYPE_DICTIONARY:
			continue
		var general: Dictionary = bruto
		var casa: Vector2i = general.get("tile", Vector2i(-1, -1))
		var onde := "fora do mapa"
		if casa.x >= 0:
			var da_cidade: Dictionary = cidade_no_tile(casa)
			onde = "em " + String(da_cidade.get("nome", "casa %d,%d" % [casa.x, casa.y]))
		no_mapa.append({
			"id": "general_no_mapa", "nome": "Grande general  ·  " + onde,
			"custo_texto": "no mapa",
			"efeito": "Dá quinze por cento de força às peças de terra a até duas casas dele e não se gasta.",
			"estado": "bloqueada", "motivo": "fica no mapa",
		})
	var secoes := [{"titulo": "Na mão", "itens": na_mao}]
	if not no_mapa.is_empty():
		secoes.append({"titulo": "No mapa", "itens": no_mapa})
	return {
		"titulo": "Grandes pessoas",
		"resumo": "%d na mão  ·  %d nascidas" % [somados, nascidas],
		"saldo": saldo,
		"rodape": "Clique numa pessoa para usar. O general não se usa: ele fica no mapa. Esc fecha.",
		"fechar_texto": "Fechar",
		"secoes": secoes,
	}


# O efeito de cada tipo na língua do jogador. O texto de máquina do módulo não serve aqui: a tela
# é o que ele lê antes de gastar a pessoa, e o número de turnos tem de estar escrito.
func _texto_do_efeito_da_pessoa(tipo: String) -> String:
	match tipo:
		"artista":
			return "Começa agora uma era dourada de dez turnos, mesmo no meio da recarga."
		"cientista":
			return "Seis turnos de ciência do império entram na pesquisa atual."
		"general":
			return "Fica no mapa e reforça as peças de terra em volta."
	return GRANDES.texto_do_nascimento(tipo)


# A IA escolhe como o jogador escolhe: pelos comandos, e recusa é recusa. Uma política por turno,
# e só com o que sobra depois de guardar a cultura da próxima casa de fronteira; uma doutrina por
# turno, a primeira livre da era dela. Ordem fixa de catálogo, então a mesma semente dá a mesma
# escolha, que é o que a assinatura do estado exige.
func _adotar_escolhas_da_ia(dono: int) -> void:
	var j := jogador(dono)
	if j.is_empty():
		return
	var reserva := 0
	var capital := capital_do_dono(dono)
	if capital >= 0:
		reserva = cultura_para_expandir(capital)
	var escolhidas: Array = j.get("politicas", [])
	for id_bruto in POLITICAS.IDS:
		var id := String(id_bruto)
		if not POLITICAS.pode_escolher(id, int(j.cultura) - reserva, escolhidas):
			continue
		executar({"tipo": "adotar_politica", "politica": id, "jogador": dono})
		break
	var da_era: Array = j.get("doutrinas", [])
	var era := era_do_dono(dono)
	for id_bruto in DOUTRINAS.da_era(era):
		var id := String(id_bruto)
		if not DOUTRINAS.pode_escolher(id, era, da_era):
			continue
		executar({"tipo": "escolher_doutrina", "doutrina": id, "jogador": dono})
		break


func _comando_dormir(comando: Dictionary) -> Dictionary:
	var u := unidade_por_id(int(comando.get("unidade", -1)))
	if u.is_empty():
		return _falha("unidade inexistente")
	if int(u.dono) != int(comando.get("jogador", DONO_DA_VEZ)):
		return _falha("unidade de outro jogador")
	# Dormir serve para as três classes e não gasta movimento por si: a unidade só deixa de
	# pedir ordem. Quem dorme não está fortificado, e acorda sozinha com inimigo a duas casas.
	u.dormindo = true
	u.fortificado = false
	u.explorando = false
	u.rota = []
	return {"ok": true, "motivo": "", "eventos": []}


func _comando_despertar(comando: Dictionary) -> Dictionary:
	var u := unidade_por_id(int(comando.get("unidade", -1)))
	if u.is_empty():
		return _falha("unidade inexistente")
	if int(u.dono) != int(comando.get("jogador", DONO_DA_VEZ)):
		return _falha("unidade de outro jogador")
	u.dormindo = false
	return {"ok": true, "motivo": "", "eventos": []}


func _comando_explorar(comando: Dictionary) -> Dictionary:
	var u := unidade_por_id(int(comando.get("unidade", -1)))
	if u.is_empty():
		return _falha("unidade inexistente")
	if int(u.dono) != int(comando.get("jogador", DONO_DA_VEZ)):
		return _falha("unidade de outro jogador")
	# Explorar é do batedor e dos navios: para o resto, andar para o escuro é o mover comum, e
	# sem esta guarda o exército ganharia um segundo caminho de movimento.
	var ficha: Dictionary = catalogo_unidades.get(String(u.tipo), {})
	if String(u.tipo) != "batedor" and String(ficha.get("classe", "")) != "naval":
		return _falha("so batedor e navio exploram")
	if int(u.get("movimentos", 0)) <= 0:
		return _falha("sem movimento")
	var passos := _caminho_para_o_escuro(u)
	if passos.is_empty():
		return _falha("nada a revelar por perto")
	# Explorar é ordem que dura: a unidade anda para o escuro agora e continua andando nas
	# viradas de turno até não haver mais casa por revelar. Ordem dada à mão vence a exploração.
	u.explorando = true
	u.dormindo = false
	u.fortificado = false
	u.rota = passos
	_andar_pela_rota(u)
	return {"ok": true, "motivo": "", "eventos": []}


# Melhorar {"tipo": "melhorar", "unidade": id, "melhoria": "fazenda"}: o trabalhador começa a
# erguer a melhoria na casa em que está. A obra custa o movimento do turno e os turnos que faltam
# ficam na própria unidade; a virada do turno desconta um por virada e, no último, a melhoria
# entra na casa e o rendimento dela passa a contar na cidade. A regra de onde cabe e o que exige
# mora em MELHORIAS.pode_construir, e o motivo que a simulação devolve é o mesmo que o painel
# escreve na ajuda: uma versão só da regra.
func _comando_melhorar(comando: Dictionary) -> Dictionary:
	var u := unidade_por_id(int(comando.get("unidade", -1)))
	if u.is_empty():
		return _falha("unidade inexistente")
	if int(u.dono) != int(comando.get("jogador", DONO_DA_VEZ)):
		return _falha("unidade de outro jogador")
	if String(u.tipo) != "trabalhador":
		return _falha("so o trabalhador ergue melhoria")
	if String(u.get("obra_id", "")) != "":
		return _falha("o trabalhador ja esta em obra")
	if catalogo_melhorias.is_empty():
		return _falha("catalogo de melhorias ausente")
	var casa: Vector2i = u.tile
	if not cidade_no_tile(casa).is_empty():
		return _falha("nao se constroi no centro da cidade")
	if dono_do_tile(casa) != int(u.dono):
		return _falha("casa fora do territorio")
	var melhoria_id := String(comando.get("melhoria", ""))
	var veredito: Dictionary = MELHORIAS.pode_construir(catalogo_melhorias, melhoria_id,
		String(mapa.tipo(casa)), tecnologias_concluidas(int(u.dono)), melhoria_da_casa(casa),
		encosta_na_agua(casa))
	if not bool(veredito.get("pode", false)):
		return _falha(String(veredito.get("motivo", "nao se constroi aqui")))
	# Obra é ordem que ocupa a peça: a rota morre, as posturas caem e o movimento do turno
	# acaba. Sem isso o trabalhador andava até longe e a obra continuava sozinha.
	u.obra_id = melhoria_id
	u.obra_casa = casa
	u.obra_turnos = maxi(MELHORIAS.TURNOS_MINIMO, MELHORIAS.turnos(catalogo_melhorias, melhoria_id))
	u.rota = []
	u.motivo_parada = ""
	u.dormindo = false
	u.fortificado = false
	u.explorando = false
	u.movimentos = 0
	return {"ok": true, "motivo": "", "eventos": ["obra"]}


# Zera a obra da unidade. Chamado quando ela sai da casa e quando a obra termina.
func _cancelar_obra(u: Dictionary) -> void:
	u.obra_id = ""
	u.obra_turnos = 0
	u.obra_casa = Vector2i(-1, -1)


# Um turno de obra de cada trabalhador que está construindo. A obra só anda com a peça parada
# na casa dela: peça que saiu perdeu o trabalho, e o aviso diz que perdeu. No último turno a
# melhoria entra no mundo e o rendimento da casa muda na conta da cidade deste mesmo turno.
func _obra_do_turno(avisos: Array) -> void:
	for u in unidades:
		var melhoria_id := String(u.get("obra_id", ""))
		if melhoria_id.is_empty():
			continue
		var casa: Vector2i = u.get("obra_casa", Vector2i(-1, -1))
		if casa != u.tile:
			_cancelar_obra(u)
			_avisar_em("obra", "A obra de %s parou: o trabalhador saiu da casa." % MELHORIAS.nome(catalogo_melhorias, melhoria_id), casa, int(u.dono))
			if not avisos.has("obra"):
				avisos.append("obra")
			continue
		u.obra_turnos = maxi(0, int(u.get("obra_turnos", 0)) - 1)
		if int(u.obra_turnos) > 0:
			continue
		melhorias_das_casas[casa] = melhoria_id
		# Melhoria erguida muda a grade da visão do rival: a versão avança aqui.
		_visao_versao += 1
		# E muda o extra que a conta das casas soma: a cópia do bloco morre junto.
		_extras_do_bloco.clear()
		_cancelar_obra(u)
		_avisar_em("obra", "%s ergueu %s em %d,%d." % [String(jogador(int(u.dono)).get("nome", "")), MELHORIAS.nome(catalogo_melhorias, melhoria_id), casa.x, casa.y], casa, int(u.dono))
		if not avisos.has("obra"):
			avisos.append("obra")


func _comando_desbandar(comando: Dictionary) -> Dictionary:
	var id := int(comando.get("unidade", -1))
	var u := unidade_por_id(id)
	if u.is_empty():
		return _falha("unidade inexistente")
	if int(u.dono) != int(comando.get("jogador", DONO_DA_VEZ)):
		return _falha("unidade de outro jogador")
	# A peça sai do mapa e não volta: a manutenção dela some do orçamento já neste turno,
	# porque a conta é feita sobre a lista de unidades. A visão só encolhe, e a virada do
	# turno a refaz, então não há o que recalcular aqui.
	for i in range(unidades.size()):
		if int(unidades[i].id) == id:
			unidades.remove_at(i)
			break
	return {"ok": true, "motivo": "", "eventos": []}


# Casa mais próxima que o dono ainda não viu, em passos, no mesmo formato da rota. Busca em
# largura rasa: casa com peça da mesma família não entra no caminho e cidade de outro dono também
# não, porque explorar é reconhecer o mapa, não atacar. Sem casa a revelar, volta vazio.
func _caminho_para_o_escuro(u: Dictionary) -> Array:
	# Unidade sem casa é retrato de tela, não peça do mapa: sem esta guarda, um cartão montado à
	# mão derrubava a busca.
	if not u.has("tile"):
		return []
	var inicio: Vector2i = u.tile
	var dono := int(u.dono)
	var veio := {inicio: inicio}
	var fila: Array[Vector2i] = [inicio]
	var cabeca := 0
	var achado := Vector2i(-1, -1)
	while cabeca < fila.size():
		var casa: Vector2i = fila[cabeca]
		cabeca += 1
		if casa != inicio and not explorado_por(dono, casa):
			achado = casa
			break
		for vizinha_bruta in mapa.vizinhos(casa):
			var vizinha: Vector2i = vizinha_bruta
			if veio.has(vizinha):
				continue
			if not mapa.existe(vizinha) or not passavel_pela_unidade(u, vizinha):
				continue
			if not cabe_na_casa(u, vizinha):
				continue
			var cidade: Dictionary = cidade_no_tile(vizinha)
			if not cidade.is_empty() and int(cidade.get("dono", -1)) != dono:
				continue
			veio[vizinha] = casa
			fila.append(vizinha)
	if achado.x < 0:
		return []
	var caminho := []
	var atual := achado
	while atual != inicio:
		caminho.push_front(atual)
		atual = veio[atual]
	return caminho


# O que o cartão pergunta: ainda há escuro alcançável para esta unidade? A conta é a mesma da
# ordem, então o botão aceso nunca recusa o clique e o apagado nunca esconde um caminho.
func exploracao_possivel(u: Dictionary) -> bool:
	return not _caminho_para_o_escuro(u).is_empty()


# Andar desfaz postura de combate e de descanso. Explorar não entra aqui: a rota da exploração
# passa por esta função e apagaria a própria ordem que a criou.
func _largar_postura(u: Dictionary) -> void:
	u.fortificado = false
	u.dormindo = false


# Posturas na virada do turno, depois do movimento novo e antes da rota: quem dorme acorda com
# inimigo a duas casas, e quem explora recebe a rota do turno. Acordar não vira aviso: a pilha de
# notícias existe para o que o jogador não vê, e a unidade acordada está no mapa com o cartão
# escrito.
func _posturas_do_turno() -> void:
	for u in unidades:
		if bool(u.get("dormindo", false)) and _inimigo_a_vista(u):
			u.dormindo = false
		if bool(u.get("explorando", false)) and u.get("rota", []).is_empty():
			var passos := _caminho_para_o_escuro(u)
			if passos.is_empty():
				u.explorando = false
				continue
			u.rota = passos
			_andar_pela_rota(u)


# Inimigo a duas casas de hexágono, contado no mapa e não na visão: a sentinela que só acorda
# quando o inimigo já entrou na casa dela não serve para nada.
func _inimigo_a_vista(u: Dictionary) -> bool:
	var dono := int(u.dono)
	var casa: Vector2i = u.tile
	for bruta in unidades:
		var outra: Dictionary = bruta
		if outra.is_empty() or int(outra.get("dono", -1)) == dono:
			continue
		if _distancia_hex(casa, outra.get("tile", Vector2i(-1, -1))) <= 2:
			return true
	for bruta in cidades:
		var cidade: Dictionary = bruta
		if cidade.is_empty() or int(cidade.get("dono", -1)) == dono:
			continue
		if _distancia_hex(casa, cidade.get("tile", Vector2i(-1, -1))) <= 2:
			return true
	return false


# Anda o que o movimento do turno paga, passo a passo, e devolve o custo gasto. A rota guardada
# não inclui a casa atual: cada passo é uma casa à frente, na ordem que a busca de rota decidiu.
# Três coisas param a caminhada, e elas não são a mesma coisa:
# - o passo custa mais do que o movimento que sobrou: a unidade espera o próximo turno e a rota
#   continua guardada, porque é assim que a ordem de destino longe vale em vários turnos;
# - a casa do passo tem peça da mesma família: a unidade para e tenta de novo no próximo turno, com
#   a rota intacta. É o que faz duas unidades que se cruzam esperarem em vez de se travarem, e o
#   cruzamento em que as duas querem a casa uma da outra é resolvido antes, em _resolver_cruzamentos;
# - a casa saiu do mapa, deixou de ser casa que esta unidade alcança ou tem cidade de outro dono:
#   a caminhada acaba com motivo guardado, e não some em silêncio.
func _andar_pela_rota(u: Dictionary, silencioso := false) -> int:
	var gasto := 0
	var restante: Array = u.get("rota", [])
	while not restante.is_empty() and int(u.movimentos) > 0:
		var passo: Vector2i = restante[0]
		if not mapa.existe(passo) or not passavel_pela_unidade(u, passo):
			_parar_com_motivo(u, _motivo_do_passo_bloqueado(u, passo), silencioso)
			return gasto
		var custo := custo_do_passo(u, passo)
		# O teto é o movimento do turno NA CASA ATUAL: em terra vale o passo de sempre, e na água
		# vale o passo embarcado (era 2/3/4 mais o Farol).
		var teto := _movimento_do_turno(u)
		if custo <= 0 or custo > teto:
			_parar_com_motivo(u, "o passo custa mais que o movimento da unidade", silencioso)
			return gasto
		# A peça da outra família divide a casa e não segura a caminhada: só a da mesma família,
		# que disputa a vaga, segura. Casa com peça de outro dono nunca é atravessada: ali se
		# ataca, não se passa.
		if not cabe_na_casa(u, passo):
			var bloqueio := _ocupante_da_mesma_familia(u, passo)
			# Passagem pela casa do próprio dono (ressalva 9 do dono): com para onde seguir no
			# mesmo turno, a unidade atravessa a casa do aliado e termina na seguinte, pagando os
			# dois passos. O aliado fica onde está, e a regra da casa continua valendo: ninguém
			# termina o turno dividindo casa com peça da mesma família. Sem essa passagem a peça
			# esperava para sempre atrás do aliado parado, que é o que o dono viu.
			# Atravessar só vale para a casa do próprio dono: peça de outro dono é alvo de ataque,
			# nunca caminho, então o bloqueio de dono alheio para a caminhada como sempre parou.
			if bloqueio.is_empty() or int(bloqueio.get("dono", -1)) != int(u.dono) or restante.size() < 2:
				break
			var seguinte: Vector2i = restante[1]
			if not mapa.existe(seguinte) or not passavel_pela_unidade(u, seguinte):
				break
			if not cabe_na_casa(u, seguinte) or int(u.get("movimentos", 0)) <= custo:
				break
			var origem: Vector2i = u.tile
			u.tile = passo
			var custo_do_seguinte := custo_do_passo(u, seguinte)
			u.tile = origem
			if custo_do_seguinte <= 0 or custo_do_seguinte > teto:
				break
			if custo + custo_do_seguinte > int(u.movimentos):
				break
			var saiu_da_agua := String(mapa.tipo(u.tile)) == "água"
			u.tile = seguinte
			_largar_postura(u)
			u.movimentos = int(u.movimentos) - custo - custo_do_seguinte
			if saiu_da_agua != (String(mapa.tipo(seguinte)) == "água"):
				u.movimentos = 0
			gasto += custo + custo_do_seguinte
			restante.remove_at(0)
			restante.remove_at(0)
			continue
		if custo > int(u.movimentos):
			break
		var saia_da_agua := String(mapa.tipo(u.tile)) == "água"
		var entre_na_agua := String(mapa.tipo(passo)) == "água"
		u.tile = passo
		_largar_postura(u)
		u.movimentos = int(u.movimentos) - custo
		# Embarque e desembarque consomem o movimento restante do turno: a peça pisa na água (ou
		# volta para a terra) e só continua no turno seguinte.
		if saia_da_agua != entre_na_agua:
			u.movimentos = 0
		gasto += custo
		restante.remove_at(0)
	u.rota = restante
	if restante.is_empty():
		u.motivo_parada = ""
	return gasto


# Encerra a caminhada com o motivo na mão: some a rota, guarda o porquê na unidade (é o que
# motivo_da_parada devolve para o painel) e escreve no diário do jogador. Rota que acaba calada é
# a que faz o jogador achar que o clique se perdeu.
func _parar_com_motivo(u: Dictionary, motivo: String, silencioso := false) -> void:
	u.rota = []
	u.motivo_parada = motivo
	if not silencioso and int(u.dono) == DONO_DA_VEZ:
		_avisar_em("rota", "A caminhada da unidade %d parou: %s." % [int(u.id), motivo],
		u.tile, int(u.dono))


func _motivo_do_passo_bloqueado(u: Dictionary, passo: Vector2i) -> String:
	if not mapa.existe(passo):
		return "a rota saiu do mapa"
	var cidade: Dictionary = cidade_no_tile(passo)
	if not cidade.is_empty() and int(cidade.get("dono", -1)) != int(u.dono):
		return "a rota passa por cidade de outro jogador"
	if _classe_de(String(u.tipo)) == "naval":
		return "a rota passa por terra"
	return "a rota passa por terreno intransponível"


func _motivo_sem_caminho(u: Dictionary, destino: Vector2i) -> String:
	if not mapa.existe(destino):
		return "o destino saiu do mapa"
	var cidade: Dictionary = cidade_no_tile(destino)
	if not cidade.is_empty() and int(cidade.get("dono", -1)) != int(u.dono):
		return "o destino virou cidade de outro jogador"
	if not passavel_pela_unidade(u, destino):
		if _classe_de(String(u.tipo)) == "naval":
			return "o destino virou terra"
		return "o destino virou terreno intransponível"
	return "não há caminho até o destino"


# A rota guardada continua valendo quando cada passo ainda é vizinho do anterior e ainda é casa
# que esta unidade alcança. É a conferência barata: o caminho já foi escolhido pela busca, e
# refazê-lo a cada turno trocaria a rota do jogador por outra de mesmo custo sem precisar.
func _rota_ainda_serve(u: Dictionary) -> bool:
	var anterior: Vector2i = u.tile
	for passo_bruto in u.get("rota", []):
		var passo: Vector2i = passo_bruto
		if not mapa.vizinhos(anterior).has(passo):
			return false
		if not passavel_pela_unidade(u, passo):
			return false
		anterior = passo
	return true


# Refaz a rota a partir da casa atual até o destino que o jogador pediu. Devolve falso quando o
# destino ficou inalcançável, e aí a unidade para com o motivo na mão em vez de andar errado.
func _revalidar_rota(u: Dictionary) -> bool:
	var restante: Array = u.get("rota", [])
	if restante.is_empty():
		return false
	var destino: Vector2i = restante[restante.size() - 1]
	var nova: Array = _caminho(u.tile, destino, ALCANCE_DA_ROTA, u)
	if nova.is_empty():
		_parar_com_motivo(u, _motivo_sem_caminho(u, destino))
		return false
	u.rota = nova
	return true


# Duas unidades encostadas, cada uma querendo a casa da outra, esperam para sempre: o passo de
# cada uma está ocupado, e o ocupante só sai quando andar, e não anda porque o passo dele também
# está ocupado. Como elas querem exatamente trocar de casa, a saída é trocar agora: cada uma paga
# o próprio passo e as duas seguem viagem. Qualquer outra espera continua sendo espera, porque a
# casa da frente pode vagar no turno seguinte. O par é sempre da mesma família, porque é a única
# que disputa a vaga: a peça da outra família divide a casa e não trava ninguém.
func _resolver_cruzamentos() -> void:
	for u in unidades:
		var rota_a: Array = u.get("rota", [])
		if rota_a.is_empty():
			continue
		var passo_a: Vector2i = rota_a[0]
		var v := _ocupante_da_mesma_familia(u, passo_a)
		if v.is_empty():
			continue
		# O par é resolvido uma vez só, por quem tem o menor id.
		if int(u.id) > int(v.id):
			continue
		var rota_b: Array = v.get("rota", [])
		if rota_b.is_empty() or Vector2i(rota_b[0]) != Vector2i(u.tile):
			continue
		if not passavel_pela_unidade(u, passo_a) or not passavel_pela_unidade(v, u.tile):
			continue
		var custo_a := custo_do_passo(u, passo_a)
		var custo_b := custo_do_passo(v, u.tile)
		if custo_a <= 0 or custo_b <= 0:
			continue
		if custo_a > int(u.movimentos) or custo_b > int(v.movimentos):
			continue
		var casa_a: Vector2i = u.tile
		u.tile = passo_a
		v.tile = casa_a
		_largar_postura(u)
		_largar_postura(v)
		u.movimentos = int(u.movimentos) - custo_a
		v.movimentos = int(v.movimentos) - custo_b
		rota_a.remove_at(0)
		rota_b.remove_at(0)
		u.rota = rota_a
		v.rota = rota_b
		if rota_a.is_empty():
			u.motivo_parada = ""
		if rota_b.is_empty():
			v.motivo_parada = ""


# Rota agendada continua sozinha: chamada no começo do turno, quando o movimento de todas as
# unidades já voltou, e antes de o adversário jogar, para o adversário enxergar a peça na casa nova. A rota
# é conferida antes de andar porque ela foi calculada no dia do clique: cidade fundada no caminho,
# casa que virou território alheio e mapa que mudou deixam a lista velha. Rota que ainda serve fica
# como está; rota que não serve é refeita a partir da casa atual; destino que ficou sem caminho
# encerra a caminhada com motivo.
func _continuar_rotas() -> void:
	_resolver_cruzamentos()
	for u in unidades:
		var restante: Array = u.get("rota", [])
		if restante.is_empty():
			continue
		if not _rota_ainda_serve(u) and not _revalidar_rota(u):
			continue
		_andar_pela_rota(u)


# Marcha para destino que o dono ainda não viu, ou que só tem caminho por casa desconhecida: a
# busca anda pelo mesmo custo da marcha normal, mas só por casa conhecida, e para na casa conhecida
# que mais aproxima a peça do destino. O resto da marcha é do turno seguinte, com a névoa que o
# próprio passo abriu. Antes, a única forma de aceitar o clique no escuro era planejar com o mapa
# inteiro, e era isso que fazia a linha visível carregar desvio escondido (fatia 12).
# Desempate: distância em hex primeiro, custo depois, e por fim y e x, para o plano não depender da
# ordem em que o dicionário do mapa veio.
func _rota_ate_a_nevoa(unidade: Dictionary, destino: Vector2i) -> Array:
	if not unidade.has("tile"):
		return []
	var origem: Vector2i = unidade.tile
	if origem == destino:
		return []
	var veio := {origem: origem}
	var custo := {origem: 0}
	var baldes := {0: [origem]}
	var nivel := 0
	var maior := 0
	var melhor := origem
	var melhor_distancia: int = VISAO.distancia(origem, destino)
	var melhor_custo := 0
	var melhor_casa := origem
	while nivel <= maior:
		var do_nivel: Array = baldes.get(nivel, [])
		baldes.erase(nivel)
		if not do_nivel.is_empty():
			do_nivel.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
				return a.y < b.y or (a.y == b.y and a.x < b.x))
			for entrada in do_nivel:
				var atual: Vector2i = entrada
				if int(custo[atual]) != nivel:
					continue
				var distancia: int = VISAO.distancia(atual, destino)
				if _mais_perto_do_destino(distancia, nivel, atual,
					melhor_distancia, melhor_custo, melhor_casa):
					melhor = atual
					melhor_distancia = distancia
					melhor_custo = nivel
					melhor_casa = atual
				for n in mapa.vizinhos(atual):
					if not _passavel_no_caminho(unidade, n):
						continue
					if not _conhecida_no_caminho(unidade, n):
						continue
					var novo: int = nivel + _custo_no_caminho(unidade, n)
					if not custo.has(n) or novo < int(custo[n]):
						custo[n] = novo
						veio[n] = atual
						if not baldes.has(novo):
							baldes[novo] = []
						baldes[novo].append(n)
						if novo > maior:
							maior = novo
		nivel += 1
	if melhor == origem:
		return []
	var caminho := []
	var passo: Vector2i = melhor
	while passo != origem:
		caminho.push_front(passo)
		passo = veio[passo]
	return caminho


# Ordem do desempate da casa que mais aproxima a peça do destino, em `_rota_ate_a_nevoa`.
func _mais_perto_do_destino(distancia: int, custo: int, casa: Vector2i,
		melhor_distancia: int, melhor_custo: int, melhor_casa: Vector2i) -> bool:
	if distancia != melhor_distancia:
		return distancia < melhor_distancia
	if custo != melhor_custo:
		return custo < melhor_custo
	if casa.y != melhor_casa.y:
		return casa.y < melhor_casa.y
	return casa.x < melhor_casa.x


func _caminho(origem: Vector2i, destino: Vector2i, alcance: int, unidade := {}) -> Array:
	# Caminho de custo mínimo de verdade: Dijkstra, não BFS. O BFS marcava a primeira rota que
	# chegava na casa, e a primeira rota nem sempre é a mais barata: dois passos por campina
	# custam menos que um passo por floresta. Com isso o mapa grande recusava movimento que a
	# IA via como possível, e a unidade repetia a mesma ordem recusada todo turno. O custo da
	# regra não muda, só passa a escolher a rota mais barata dentro do alcance.
	#
	# A fila é por baldes de custo, e não a varredura do conjunto aberto a cada passo: o custo de
	# cada casa é inteiro pequeno, então o balde do custo menor é o próximo a sair. Dentro do
	# balde a ordem é a mesma da varredura antiga, y e depois x, então a rota escolhida não muda.
	var veio := {origem: origem}
	var custo := {origem: 0}
	var baldes := {0: [origem]}
	var nivel := 0
	var maior := 0
	var achou := false
	while nivel <= maior and not achou:
		var do_nivel: Array = baldes.get(nivel, [])
		baldes.erase(nivel)
		if not do_nivel.is_empty():
			do_nivel.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
				return a.y < b.y or (a.y == b.y and a.x < b.x))
			for entrada in do_nivel:
				var atual: Vector2i = entrada
				# Entrada velha: a casa foi melhorada depois de entrar neste balde, e quem paga o
				# custo novo é o balde novo. A entrada antiga não relaxa nada.
				if int(custo[atual]) != nivel:
					continue
				if atual == destino:
					achou = true
					break
				for n in mapa.vizinhos(atual):
					if not _passavel_no_caminho(unidade, n):
						continue
					if not _conhecida_no_caminho(unidade, n):
						continue
					# A ocupação não entra na busca de caminho: passar pela casa de outra peça é
					# permitido, e quem decide se a casa aceita a peça é a chegada, em `cabe_na_casa`.
					# Filtrar aqui sumia com rota que existia e virava recusa "sem caminho no alcance":
					# medido em 10/12/2026 no teste da partida, 6 e 7 ordens do rival recusadas.
					var novo: int = nivel + _custo_no_caminho(unidade, n)
					if novo > alcance:
						continue
					if not custo.has(n) or novo < int(custo[n]):
						custo[n] = novo
						veio[n] = atual
						if not baldes.has(novo):
							baldes[novo] = []
						baldes[novo].append(n)
						if novo > maior:
							maior = novo
		nivel += 1
	if not achou or not veio.has(destino):
		return []
	var caminho := []
	var passo: Vector2i = destino
	while passo != origem:
		caminho.push_front(passo)
		passo = veio[passo]
	return caminho


# Cidade nova fecha a passagem da casa para todo mundo menos o dono dela. Rota agendada que
# atravessa a cidade passa a carregar um passo que nunca vai poder ser dado, e a caminhada morre
# ali de qualquer jeito; cortar no nascimento da cidade é o que mantém o estado honesto, e é o
# que impede a assinatura de guardar cauda morta (13/12/2026: rota de saqueador bárbaro
# atravessava a cidade que o jogador fundou depois, e a partida salva voltava com a rota cortada).
# O corte avisa como a parada avisaria: motivo na unidade e a linha no diário de quem perdeu a rota.
func _cortar_rotas_na_casa(casa: Vector2i, dono_da_cidade: int) -> void:
	for bruta in unidades:
		var u: Dictionary = bruta
		if int(u.get("dono", -1)) == dono_da_cidade:
			continue
		var rota: Array = u.get("rota", [])
		if rota.is_empty():
			continue
		for indice in range(rota.size()):
			if rota[indice] == casa:
				var era_o_destino := indice == rota.size() - 1
				_parar_com_motivo(u, "o destino virou cidade de outro jogador" if era_o_destino
					else "a rota passa por cidade de outro jogador")
				break


func _comando_fundar(comando: Dictionary) -> Dictionary:
	var u := unidade_por_id(int(comando.get("unidade", -1)))
	if u.is_empty():
		return _falha("unidade inexistente")
	if int(u.dono) != int(comando.get("jogador", DONO_DA_VEZ)):
		return _falha("unidade de outro jogador")
	if u.tipo != "colono":
		return _falha("só o colono funda cidade")
	var p: Vector2i = u.tile
	# Fundar é regra de terreno, e o terreno é o que esta unidade alcança: colono é unidade de
	# terra, então a conta é a mesma de sempre, mas passa pela função do domínio para não haver
	# dois juízos de passagem no modelo.
	if not passavel_pela_unidade(u, p):
		return _falha("terreno não permite cidade")
	if not cidade_no_tile(p).is_empty():
		return _falha("já existe cidade aqui")
	var dono := int(u.dono)
	var nome := _proximo_nome(dono)
	# A primeira cidade do povo é a capital dele: é ela que o aviso de capital dominada
	# persegue, e o posto passa para outra cidade quando a capital cai.
	var capital := capital_do_dono(dono) < 0
	var id := _proximo_id
	_proximo_id += 1
	# Cidade nova é dono de casa e centro novos: a grade da visão do rival perde a validade.
	_visao_versao += 1
	cidades.append({
		"id": id, "dono": dono, "nome": nome, "tile": p,
		"populacao": 1, "comida": 0, "vida": COMBATE.vida_de_cidade(1),
		"fila": "", "progresso": 0, "edificios": [], "travada": false, "capital": capital,
		# Território: a cidade nasce com as 7 casas do raio 1 e daí cresce por cultura
		# ou por ouro. A lista de casas é a verdade; "raio" é só o alcance alcançado.
		"tiles": TERRITORIO.tiles_validos(mapa, p, TERRITORIO.RAIO_INICIAL),
		"raio": TERRITORIO.RAIO_INICIAL, "cultura_gasta": 0,
	})
	unidades.erase(u)
	_cortar_rotas_na_casa(p, dono)
	_avisar_em("cidade", "A cidade de %s foi fundada." % nome, p, dono)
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
	# Cada povo batiza as cidades com nomes da própria história, na ordem do arquivo: a
	# primeira da lista é a capital. Antes havia uma lista única de doze cidades da
	# Antiguidade, então o Brasil fundava Roma, o que não quer dizer nada.
	for nome in nomes_do_povo(povo_do_dono(dono)):
		if not usados.has(nome):
			return nome
	# Lista do povo esgotada: nome neutro, nunca um nome emprestado de outra cultura.
	return "Cidade %d" % (_proximo_id)


# Nomes de cidade de um povo, na ordem em que nascem. A lista vazia só acontece em dado antigo,
# sem povos.json: aí o nome sai da lista de emergência, que é o comportamento de antes.
func nomes_do_povo(id_da_nacao: String) -> Array:
	var povo: Dictionary = povos.get(id_da_nacao, {})
	var lista: Array = povo.get("cidades", [])
	if not lista.is_empty():
		return lista
	return NOMES


func _comando_renomear(comando: Dictionary) -> Dictionary:
	# O nome é do dono da cidade: o adversário não batiza a sua capital. O limite de 24 caracteres é
	# o do painel, para o nome caber na linha da lista da cidade sem virar reticências.
	# Quatro regras além do limite, cada uma com a própria frase de recusa: nome que só tem
	# espaço, caractere que não é letra, número, espaço, hífen ou apóstrofo, e nome igual ao de
	# outra cidade do mesmo dono. Nome repetido com maiúscula diferente é o mesmo nome, e espaço
	# repetido ou na ponta não é nome diferente: "Roma  " e "Roma" são a mesma cidade.
	var dono := int(comando.get("jogador", DONO_DA_VEZ))
	var c := cidade_por_id(int(comando.get("cidade", -1)))
	if c.is_empty():
		return _falha("cidade inexistente")
	if int(c.dono) != dono:
		return _falha("cidade de outro jogador")
	var nome := _nome_de_cidade_normalizado(String(comando.get("nome", "")))
	if nome == "":
		return _falha("nome vazio")
	if not _nome_de_cidade_permitido(nome):
		return _falha("o nome só aceita letra, número, espaço, hífen e apóstrofo")
	if nome.length() > LIMITE_NOME_DE_CIDADE:
		return _falha("nome longo demais")
	for outra in cidades:
		if int(outra.id) == int(c.id) or int(outra.dono) != dono:
			continue
		if String(outra.nome).to_lower() == nome.to_lower():
			return _falha("já existe cidade com esse nome")
	var antigo := String(c.nome)
	c.nome = nome
	_avisar("cidade", "A cidade %s passou a se chamar %s." % [antigo, nome], dono)
	return {"ok": true, "motivo": "", "eventos": ["cidade"]}


# Espaço na ponta e espaço repetido não são nome diferente: o painel mostraria duas cidades iguais
# com nomes que só o espaço distingue. Normalizar antes de comparar é o que faz a regra do nome
# repetido valer também para "Roma   do  Nilo".
func _nome_de_cidade_normalizado(bruto: String) -> String:
	return " ".join(bruto.strip_edges().split(" ", false))


func _nome_de_cidade_permitido(nome: String) -> bool:
	for i in range(nome.length()):
		if not CARACTERES_DO_NOME.contains(nome[i]):
			return false
	return true


func _comando_pesquisar(comando: Dictionary) -> Dictionary:
	var dono := int(comando.get("jogador", 0))
	var tec_id := String(comando.get("tecnologia", ""))
	if not tecnologias.has(tec_id):
		return _falha("tecnologia inexistente")
	if tecnologias_concluidas(dono).has(tec_id):
		return _falha("tecnologia já pesquisada")
	# A lista de disponíveis já olha os pré-requisitos: cair fora dela é pré-requisito pendente.
	if not tecnologias_disponiveis(dono).has(tec_id):
		return _falha("pré-requisito não cumprido")
	_escolher_pesquisa(dono, tec_id)
	return {"ok": true, "motivo": "", "eventos": []}


func _escolher_pesquisa(dono: int, tec_id: String) -> void:
	if not pesquisa.has(dono) or tec_id == "":
		return
	var p: Dictionary = pesquisa[dono]
	# Repetir a escolha da mesma tecnologia não joga fora o que já foi acumulado nela: é o que
	# impede o jogador de perder o turno por clicar de novo no nó que já está pesquisando.
	if String(p.get("atual", "")) != tec_id:
		# Trocar de pesquisa também não joga nada fora: o que rendeu no nó largado fica guardado
		# nele e o nó que entra retoma o que já tinha, em vez de começar do zero.
		_guardar_progresso(p)
		p.acumulado = _progresso_guardado(p, tec_id)
	p.atual = tec_id


# Cancelar para de investir sem perder o que já rendeu: a ciência acumulada fica guardada no nó
# e volta a valer quando o jogador escolher aquela tecnologia de novo. É a regra do Civ V, e é
# diferente de trocar de pesquisa, que também guarda: aqui o jogador fica sem pesquisa nenhuma.
func _comando_cancelar_pesquisa(comando: Dictionary) -> Dictionary:
	var dono := int(comando.get("jogador", DONO_DA_VEZ))
	if not pesquisa.has(dono):
		return _falha("jogador inexistente")
	var p: Dictionary = pesquisa[dono]
	if String(p.get("atual", "")) == "":
		return _falha("nenhuma pesquisa em andamento")
	_guardar_progresso(p)
	p.atual = ""
	p.acumulado = 0
	return {"ok": true, "motivo": "", "eventos": []}


func _comando_produzir(comando: Dictionary) -> Dictionary:
	# Só o dono da vez enfileira, e só na própria cidade.
	var dono := int(comando.get("jogador", DONO_DA_VEZ))
	var c := cidade_por_id(int(comando.get("cidade", -1)))
	if c.is_empty() or int(c.dono) != dono:
		return _falha("cidade invalida")
	var item_id := String(comando.get("item", ""))
	var item := _item_do_catalogo(item_id, dono)
	if item.is_empty():
		return _falha("item invalido")
	# Quem decide se o item entra na fila é disponibilidade(), a mesma consulta que o painel usa
	# para escrever o motivo: assim não existem duas versões da regra de desbloqueio. E a recusa
	# leva o motivo real junto ("exige a tecnologia X", "exige cidade costeira", "já construído"),
	# porque "item bloqueado" sozinho não diz ao jogador o que fazer para desbloquear.
	var disp := disponibilidade(int(c.id), item_id)
	if not bool(disp.pode):
		return _falha(String(disp.get("motivo", "item bloqueado")))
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


func _item_do_catalogo(item_id: String, dono := -1) -> Dictionary:
	# Unidade e edifício viram a mesma forma para a fila e para o painel. O desconto de política e
	# de doutrina vale para a unidade, e só quando quem pergunta diz de quem é a fila: sem dono
	# (consulta de catálogo pura) o número é o da tabela.
	if catalogo_unidades.has(item_id):
		var u: Dictionary = catalogo_unidades[item_id]
		return {
			"id": String(u.id), "nome": String(u.nome),
			"tipo": "unidade", "custo": custo_de_unidade(item_id, dono) if dono >= 0 else int(u.custo),
		}
	if catalogo_edificios.has(item_id):
		var e: Dictionary = catalogo_edificios[item_id]
		return {
			"id": String(e.id), "nome": String(e.nome),
			"tipo": "edificio", "custo": int(e.custo),
		}
	# Maravilha é o terceiro tipo da fila: custo da tabela, nome da tabela, e o mesmo tratamento
	# de progresso que a unidade e o edifício, porque a fila só guarda id.
	if catalogo_maravilhas.has(item_id):
		return {
			"id": item_id, "nome": MARAVILHAS.nome(catalogo_maravilhas, item_id),
			"tipo": "maravilha", "custo": MARAVILHAS.custo(catalogo_maravilhas, item_id),
		}
	return {}


# ------------------------------------------------------------------ era dourada e grandes pessoas

# A era dourada é do dono e vive em três números: os turnos que faltam, quantas já ocorreram (o
# limiar sobe três a cada uma) e há quantos turnos a última terminou, com -1 em "nunca houve".
# A conta é toda de dourada.gd; o estado é do jogo, como o módulo pede no cabeçalho dele.
func _estado_da_dourada(dono: int) -> Dictionary:
	if not douradas.has(dono):
		douradas[dono] = {"turnos": 0, "quantas": 0, "desde": -1}
	return douradas[dono]


func turnos_da_dourada(dono: int) -> int:
	return int(_estado_da_dourada(dono).get("turnos", 0))


func dourada_em_curso(dono: int) -> bool:
	return DOURADA.em_curso(turnos_da_dourada(dono))


func eras_douradas_do_dono(dono: int) -> int:
	return int(_estado_da_dourada(dono).get("quantas", 0))


# O aviso curto da era dourada para o HUD, e vazio quando não há era dourada valendo.
func texto_da_dourada(dono: int) -> String:
	var turnos := turnos_da_dourada(dono)
	if turnos <= 0:
		return ""
	return DOURADA.texto_do_aviso(turnos)


# A barra de duração da era dourada, e vazio quando ela não está valendo.
func barra_da_dourada(dono: int) -> String:
	var turnos := turnos_da_dourada(dono)
	if turnos <= 0:
		return ""
	return DOURADA.texto_da_barra(turnos)


# Soma da felicidade das cidades do dono, que é o gatilho da era dourada. Devolve -1 quando não há
# cidade nenhuma ou quando alguma está abaixo de zero: a nota exige a soma no limiar e nenhuma
# cidade infeliz, e quem soma é o jogo, porque o módulo só recebe o número pronto.
func felicidade_do_imperio(dono: int) -> int:
	var soma := 0
	var achou := false
	for c in cidades:
		if int(c.dono) != dono:
			continue
		var f := felicidade_da_cidade(int(c.id))
		if f < 0:
			return -1
		soma += f
		achou = true
	# Cidade-estado mercantil amiga ou aliada soma felicidade de império, além do luxo extra que
	# o tipo aliado paga. A soma entra depois das cidades para não mudar o -1 de império sem cidade.
	if achou:
		soma += _felicidade_das_ces_mercantis(dono)
	return soma if achou else -1


# Um passo da era dourada por dono, no começo do turno dele e antes do rendimento: a era que começa
# agora já vale neste turno, e a que termina não vale mais. Devolve os avisos para o resto do turno.
func _avancar_dourada(dono: int, avisos: Array) -> void:
	var e := _estado_da_dourada(dono)
	var turnos := int(e.get("turnos", 0))
	if turnos > 0:
		turnos = DOURADA.avancar(turnos)
		e["turnos"] = turnos
		if turnos == 0:
			e["desde"] = 0
			_avisar("dourada", "A era dourada de %s terminou." % String(jogador(dono).get("nome", "")), dono)
			if not avisos.has("dourada"):
				avisos.append("dourada")
		elif DOURADA.acabando(turnos):
			_avisar("dourada", DOURADA.texto_do_aviso(turnos) + ".", dono)
			if not avisos.has("dourada"):
				avisos.append("dourada")
		return
	if int(e.get("desde", -1)) >= 0:
		e["desde"] = int(e["desde"]) + 1
	var soma := felicidade_do_imperio(dono)
	if soma < 0:
		return
	var limiar := DOURADA.limiar(int(e.get("quantas", 0)))
	if not DOURADA.deve_comecar_no_limiar(soma, false, 0, int(e.get("desde", -1)), limiar):
		return
	_comecar_dourada(dono, avisos)


# Começa uma era dourada agora, sem passar pela recarga: é o caminho do gatilho da felicidade, que
# já conferiu as duas regras, e o do grande artista, que a nota manda começar na hora, mesmo no
# meio da recarga. Quem chama decide; este trecho só liga a contagem e avisa.
func _comecar_dourada(dono: int, avisos: Array) -> void:
	var e := _estado_da_dourada(dono)
	e["turnos"] = DOURADA.comecar()
	e["quantas"] = int(e.get("quantas", 0)) + 1
	e["desde"] = -1
	_avisar("dourada", "Começou uma era dourada para %s: %d turnos." % [
		String(jogador(dono).get("nome", "")), int(e["turnos"])], dono)
	if not avisos.has("dourada"):
		avisos.append("dourada")


# O estado das grandes pessoas de um dono: pontos e nascidos por tipo, a mão de quem espera uso, os
# generais vivos e o contador do rodízio. Nasce vazio e é criado na primeira leitura.
func _estado_das_pessoas(dono: int) -> Dictionary:
	if not grandes.has(dono):
		grandes[dono] = {
			"pontos": {"artista": 0, "cientista": 0, "general": 0},
			"nascidos": {"artista": 0, "cientista": 0, "general": 0},
			"disponiveis": [],
			"generais": [],
			"sequencia": 0,
		}
	return grandes[dono]


func pontos_de_grande_pessoa(dono: int) -> Dictionary:
	return _estado_das_pessoas(dono).get("pontos", {})


func grandes_pessoas_disponiveis(dono: int) -> Array:
	return _estado_das_pessoas(dono).get("disponiveis", [])


func generais_do_dono(dono: int) -> Array:
	return _estado_das_pessoas(dono).get("generais", [])


# O resumo das grandes pessoas na mão, para o HUD: um item por tipo na ordem do módulo.
func texto_das_grandes_pessoas(dono: int) -> String:
	var lista := grandes_pessoas_disponiveis(dono)
	if lista.is_empty():
		return ""
	var partes := PackedStringArray()
	for bruto in lista:
		if typeof(bruto) != TYPE_DICTIONARY:
			continue
		var tipo := String(bruto.get("tipo", ""))
		if tipo.is_empty():
			continue
		partes.append("grande " + tipo)
	return ", ".join(partes)


# As fichas de edifício e de maravilha que a cidade tem de pé, na forma que grandes_pessoas.gd lê:
# o módulo quer o rendimento da ficha e não conhece catálogo.
func _fichas_da_cidade(c: Dictionary) -> Dictionary:
	var edificios := []
	for bruto_ed in c.get("edificios", []):
		var ed := String(bruto_ed)
		if catalogo_edificios.has(ed):
			edificios.append(catalogo_edificios[ed])
	var obras := []
	# `da_cidade` devolve as entradas da lista do mundo, não ids: cada uma é
	# `{id, dono, cidade, turno}`, então o id da ficha sai do campo e não da conversão do bruto.
	for bruto_obra in MARAVILHAS.da_cidade(maravilhas, int(c.get("id", -1))):
		if typeof(bruto_obra) != TYPE_DICTIONARY:
			continue
		var obra_id := String(Dictionary(bruto_obra).get("id", ""))
		if catalogo_maravilhas.has(obra_id):
			obras.append(catalogo_maravilhas[obra_id])
	return {"edificios": edificios, "maravilhas": obras}


# O PGP que o império do dono junta no turno, somando cidade por cidade: prédio e maravilha rendem
# metade do rendimento em pontos, e o general não tem prédio (o XP de combate é a fonte dele).
func _pontos_de_grandes_do_dono(dono: int) -> Dictionary:
	var total := {"artista": 0, "cientista": 0, "general": 0}
	for c in cidades:
		if int(c.dono) != dono:
			continue
		var fichas := _fichas_da_cidade(c)
		var do_turno: Dictionary = GRANDES.pontos_do_turno_por_tipo(
			fichas.get("edificios", []), fichas.get("maravilhas", []))
		for bruto_tipo in GRANDES.TIPOS:
			var tipo := String(bruto_tipo)
			total[tipo] = int(total.get(tipo, 0)) + int(do_turno.get(tipo, 0))
	return total


# Soma os pontos do turno e faz nascer quem cruzou o limiar do tipo. O limiar dobra por pessoa que
# já nasceu e o teto de cinco por tipo fecha a conta, como a tabela da nota manda.
func _somar_pontos_de_pessoas(dono: int, origem: Dictionary, avisos: Array) -> void:
	var e := _estado_das_pessoas(dono)
	for bruto_tipo in GRANDES.TIPOS:
		var tipo := String(bruto_tipo)
		var gerados := int(origem.get(tipo, 0))
		if gerados <= 0:
			continue
		var nascidos := int(e["nascidos"].get(tipo, 0))
		if nascidos >= GRANDES.LIMITE_POR_TIPO:
			continue
		var resultado: Dictionary = GRANDES.acumular_com_limiar(
			int(e["pontos"].get(tipo, 0)), gerados, GRANDES.limiar(nascidos))
		e["pontos"][tipo] = int(resultado.get("pontos", 0))
		if bool(resultado.get("nasceu", false)):
			_nascer_grande_pessoa(dono, tipo, avisos)


# Os pontos do general saem do combate e não de prédio: cada ponto de experiência vira um ponto de
# general do império, com o mesmo limiar que dobra e o mesmo teto de cinco por tipo.
func _somar_pontos_do_general(dono: int, xp: int) -> void:
	if dono < 0 or xp <= 0:
		return
	var e := _estado_das_pessoas(dono)
	var nascidos := int(e["nascidos"].get("general", 0))
	if nascidos >= GRANDES.LIMITE_POR_TIPO:
		return
	var resultado: Dictionary = GRANDES.acumular_com_limiar(
		int(e["pontos"].get("general", 0)), GRANDES.pontos_do_general(xp), GRANDES.limiar(nascidos))
	e["pontos"]["general"] = int(resultado.get("pontos", 0))
	if bool(resultado.get("nasceu", false)):
		_nascer_grande_pessoa(dono, "general", [])


# A pessoa que nasce entra na mão do dono, ou, no caso do general, fica no mapa a partir da capital
# dele. O general não é consumido: a aura vale enquanto ele existir, como a tabela fecha.
func _nascer_grande_pessoa(dono: int, tipo: String, avisos: Array) -> void:
	var e := _estado_das_pessoas(dono)
	e["nascidos"][tipo] = int(e["nascidos"].get(tipo, 0)) + 1
	e["sequencia"] = int(e.get("sequencia", 0)) + 1
	if tipo == "general":
		var casa := Vector2i(-1, -1)
		var capital := cidade_por_id(capital_do_dono(dono))
		if not capital.is_empty():
			casa = capital.tile
		e["generais"].append({"tipo": tipo, "turno": turno, "tile": casa})
	else:
		e["disponiveis"].append({"tipo": tipo, "turno": turno})
	_avisar("pessoa", _texto_do_nascimento_da_pessoa(tipo), dono)
	if not avisos.has("pessoa"):
		avisos.append("pessoa")


# O aviso do nascimento diz o que fazer com a pessoa: a fita da tela é a única superfície que o
# jogador vê sem abrir nada, e "nasceu um grande artista" sozinho não ensina a tecla.
func _texto_do_nascimento_da_pessoa(tipo: String) -> String:
	var texto := GRANDES.texto_do_nascimento(tipo) + "."
	if tipo == "general":
		return texto + " Ele fica no mapa e reforça as peças de terra em volta."
	return texto + " K abre a tela das grandes pessoas."


# A aura do grande general, em pontos percentuais: quinze para peça de terra a até duas casas de um
# general do mesmo dono. Peça naval não recebe, porque a aura é de terra firme na tabela.
func _aura_do_general(dono: int, casa: Vector2i, tipo_da_peca: String) -> int:
	if dono < 0 or not grandes.has(dono):
		return 0
	var classe := String(catalogo_unidades.get(tipo_da_peca, {}).get("classe", ""))
	if classe == "naval":
		return 0
	var bonus_do_general: Dictionary = GRANDES.bonus_do_consumo("general")
	var raio := int(bonus_do_general.get("raio", 0))
	for bruto in generais_do_dono(dono):
		if typeof(bruto) != TYPE_DICTIONARY:
			continue
		var do_general: Dictionary = bruto
		var origem: Vector2i = do_general.get("tile", Vector2i(-1, -1))
		if origem.x < 0:
			continue
		if _distancia_hex(origem, casa) <= raio:
			return int(bonus_do_general.get("valor", 0))
	return 0


# A ciência do grande cientista entra na pesquisa do dono como se fosse rendimento de turnos: o
# acumulado sobe e as tecnologias que couberem fecham na hora, com o mesmo aviso do turno. A sobra
# de uma tecnologia concluída zera, que é a regra do próprio turno; o excedente além do acumulado
# não é guardado em outro lugar, para o jogo não ter duas contabilidades de ciência.
func _aplicar_ciencia_na_pesquisa(dono: int, ciencia: int, avisos: Array) -> void:
	if ciencia <= 0 or not pesquisa.has(dono):
		return
	var p: Dictionary = pesquisa[dono]
	p["acumulado"] = int(p.get("acumulado", 0)) + ciencia
	var guarda := 0
	while guarda < 32:
		guarda += 1
		var atual := String(p.get("atual", ""))
		if atual == "" or not tecnologias.has(atual):
			break
		var custo := custo_pesquisa(atual, dono)
		if int(p.acumulado) < custo:
			break
		p.acumulado = int(p.acumulado) - custo
		p.concluidas.append(atual)
		_avisar("tecnologia", "%s concluiu a pesquisa de %s." % [
			String(jogador(dono).get("nome", "")), tecnologias[atual].nome], dono)
		if not avisos.has("tecnologia"):
			avisos.append("tecnologia")
		p.atual = ""
		p.acumulado = 0
		if p.get("progresso") is Dictionary:
			var guardado: Dictionary = p["progresso"]
			guardado.erase(atual)


func _comando_usar_grande_pessoa(comando: Dictionary) -> Dictionary:
	# Usar a pessoa é um comando do império, como adotar política: não pede cidade. O campo "pessoa"
	# escolhe o tipo, e o vazio usa a mais antiga da mão, que é o caminho do atalho de teclado.
	var dono := int(comando.get("jogador", DONO_DA_VEZ))
	if jogador(dono).is_empty():
		return _falha("jogador invalido")
	var tipo := String(comando.get("pessoa", ""))
	var lista: Array = grandes_pessoas_disponiveis(dono)
	var escolhida := -1
	for i in lista.size():
		var registro: Dictionary = lista[i]
		if tipo.is_empty() or String(registro.get("tipo", "")) == tipo:
			escolhida = i
			break
	if escolhida < 0:
		return _falha("nenhuma grande pessoa disponivel")
	var da_vez: Dictionary = lista[escolhida]
	var tipo_da_vez := String(da_vez.get("tipo", ""))
	var bonus: Dictionary = GRANDES.bonus_do_consumo(tipo_da_vez)
	if bonus.is_empty():
		return _falha("grande pessoa sem acao")
	var avisos := []
	match String(bonus.get("tipo", "")):
		"pesquisa":
			var ciencia := int(rendimento(dono).get("ciencia", 0)) * int(bonus.get("valor", 0))
			_aplicar_ciencia_na_pesquisa(dono, ciencia, avisos)
		"era_dourada":
			_comecar_dourada(dono, avisos)
		_:
			return _falha("grande pessoa sem acao")
	# Só a que agiu sai da mão. O general nem chega aqui: ele não está na lista de disponíveis.
	lista.remove_at(escolhida)
	_avisar("pessoa", "%s usou o grande %s." % [
		String(jogador(dono).get("nome", "")), tipo_da_vez], dono)
	if not avisos.has("pessoa"):
		avisos.append("pessoa")
	return {"ok": true, "tipo": tipo_da_vez, "avisos": avisos, "eventos": []}


# ------------------------------------------------------------------ combate

func _distancia_hex(a: Vector2i, b: Vector2i) -> int:
	var dq := b.x - a.x
	var dr := b.y - a.y
	return int((absi(dq) + absi(dr) + absi(dq + dr)) / 2)


func _alvo_em(p: Vector2i, dono: int) -> Dictionary:
	# A casa pode ter duas peças inimigas. A ordem do alvo é a de quem briga: primeiro a unidade de
	# combate, que é a que revida e a que morre defendendo; depois a civil, que fica exposta quando
	# não há tropa; por último a cidade, que só entra quando não há ninguém em cima dela. Atacar a
	# civil antes da tropa desperdiçaria o golpe em quem não defende, e a regra da cidade só conta
	# com guarnição de combate.
	var civil := {}
	for bruta in unidades_no_tile(p):
		var u: Dictionary = bruta
		if int(u.dono) == dono:
			continue
		if unidade_e_de_combate(String(u.tipo)):
			return {"tipo": "unidade", "dados": u}
		if civil.is_empty():
			civil = u
	if not civil.is_empty():
		return {"tipo": "unidade", "dados": civil}
	var c := cidade_no_tile(p)
	if not c.is_empty() and int(c.dono) != dono:
		return {"tipo": "cidade", "dados": c}
	# A cidade-estado só vira alvo quando a guarnição morreu: enquanto a peça de combate
	# defende, ela é o alvo, como manda a ordem acima. Sem guarnição, o centro da cidade-estado
	# é capturável, do mesmo jeito que a cidade de um povo sem tropa em cima.
	var ce := cidade_estado_no_tile(p)
	if not ce.is_empty():
		return {"tipo": "cidade_estado", "dados": ce}
	return {}


func _motivo_do_ataque(u: Dictionary, alvo_tile: Vector2i) -> String:
	if int(u.get("movimentos", 0)) <= 0:
		return "sem movimento"
	if int(u.get("forca", 0)) <= 0:
		return "unidade civil nao ataca"
	if _embarcada(u) and int(u.get("alcance", 1)) >= 2:
		return "unidade a distancia nao ataca embarcada"
	if not mapa.existe(alvo_tile):
		return "alvo invalido"
	if _distancia_hex(u.tile, alvo_tile) > int(u.get("alcance", 1)):
		return "alvo fora de alcance"
	if _alvo_em(alvo_tile, int(u.dono)).is_empty():
		return "alvo invalido"
	return ""


func previsao_ataque(unidade_id: int, alvo_tile: Vector2i) -> Dictionary:
	# Mesma função que aplica o ataque: o número mostrado antes do clique não pode divergir do resultado.
	# Atacar gasta todo o movimento que sobrou, então o custo da prévia é esse saldo inteiro.
	var vazio := {"ok": false, "motivo": "unidade inexistente", "dano_no_alvo": 0, "dano_no_atacante": 0, "mata": false,
		"movimentos": 0, "custo": 0}
	var u := unidade_por_id(unidade_id)
	if u.is_empty():
		return vazio
	vazio["movimentos"] = int(u.get("movimentos", 0))
	var motivo := _motivo_do_ataque(u, alvo_tile)
	if motivo != "":
		vazio.motivo = motivo
		return vazio
	return _resolver_ataque(u, alvo_tile, false)


# Força com que a unidade se defende. Fortificado vale metade a mais, arredondada para baixo:
# guerreiro de 8 se defende com 12. A conta mora aqui e não no combate porque a prévia do ataque
# e o resultado lêem a mesma função, então o número escrito na tela é o que o dado aplica.
func _forca_de_defesa(u: Dictionary) -> int:
	# Embarcada a defesa é fixa em cinco, sem fortificar, doutrina nem aura: o navio pega a peça
	# indefesa na água. A prévia do ataque lê esta mesma função, então o número é o do resultado.
	if _embarcada(u):
		return EMBARQUE.defesa_embarcada()
	var base := int(u.get("forca", 0))
	if bool(u.get("fortificado", false)):
		base += int(floor(float(base) * 0.5))
	# Doutrina de defesa incide sobre a força final do defensor, depois do fortificar. A prévia do
	# ataque lê esta mesma função, então o número escrito na tela é o que o combate aplica.
	var pct := int(bonus_das_escolhas(int(u.get("dono", -1))).get("forca_defesa_pct", 0))
	if pct != 0 and base > 0:
		base = roundi(float(base) * (1.0 + float(pct) / 100.0))
	# Aura do grande general: quinze por cento para a peça de terra a até duas casas de um general do
	# mesmo dono. Nesta fatia o general não é peça no mapa, e a aura sai da casa onde ele nasceu;
	# a prévia do ataque lê esta mesma função, então o número escrito é o que o combate aplica.
	var aura := _aura_do_general(int(u.get("dono", -1)), u.get("tile", Vector2i(-1, -1)),
		String(u.get("tipo", "")))
	if aura != 0 and base > 0:
		base = roundi(float(base) * (1.0 + float(aura) / 100.0))
	return base


# Campo aberto é o que a promoção Choque quer dizer: terra de passo um, sem serra nem floresta.
# A água também não é campo aberto. A conta lê o custo do mapa em vez de listar terrenos, então
# terreno novo entra na regra sozinho.
func _campo_aberto(casa: Vector2i) -> bool:
	if not mapa.existe(casa):
		return false
	if String(mapa.tipo(casa)) == "água":
		return false
	return int(mapa.custo_movimento(casa)) <= 1


# Cidade costeira para a promoção Abordagem: alguma casa vizinha é água.
func _tem_agua_ao_lado(casa: Vector2i) -> bool:
	for vizinha in mapa.vizinhos(casa):
		if String(mapa.tipo(Vector2i(vizinha))) == "água":
			return true
	return false


func _resolver_ataque(u: Dictionary, alvo_tile: Vector2i, aplicar: bool) -> Dictionary:
	var alvo := _alvo_em(alvo_tile, int(u.dono))
	# Atacar gasta todo o movimento que sobrou: o custo que a prévia anuncia é o saldo inteiro,
	# e quem atacou fica sem movimento para repetir o golpe ou sair andando no mesmo turno.
	var saida := {
		"ok": true, "motivo": "", "dano_no_alvo": 0, "dano_no_atacante": 0,
		"mata": false, "capturou": false, "eventos": [],
		"movimentos": int(u.get("movimentos", 0)), "custo": int(u.get("movimentos", 0)),
	}
	if alvo.is_empty():
		saida.ok = false
		saida.motivo = "alvo invalido"
		return saida
	var eh_cidade := String(alvo.tipo) == "cidade"
	var eh_cidade_estado := String(alvo.tipo) == "cidade_estado"
	# Centro de cidade-estado é capturável como cidade: mesma defesa, mesma regra de só tomar de
	# perto, mesmo silêncio de retaliação. A diferença fica na entrega da conquista, logo abaixo.
	var eh_alvo_de_cidade := eh_cidade or eh_cidade_estado
	var d: Dictionary = alvo.dados
	var forca_alvo: int = 0
	if eh_cidade:
		forca_alvo = _defesa_do_alvo(d)
	elif eh_cidade_estado:
		forca_alvo = COMBATE.defesa_de_cidade(1)
	else:
		forca_alvo = _forca_de_defesa(d)
	# Unidade à distância não ataca da água: tem de desembarcar primeiro. A prévia já barrou, mas o
	# bárbaro chama _resolver_ataque direto, então a trava mora aqui também.
	if _embarcada(u) and int(u.alcance) >= 2:
		saida.ok = false
		saida.motivo = "unidade a distancia nao ataca embarcada"
		return saida
	var alvo_embarcado := (not eh_alvo_de_cidade) and _embarcada(d)
	# A promoção entra na conta por aqui, e não no combate: o combate recebe força, e quem sabe
	# qual promoção vale neste ataque é a partida, que conhece o terreno e o alvo. O contexto é
	# montado uma vez e usado pela prévia também, então o número da prévia é o do resultado.
	var contexto := {
		"atacando": true,
		"campo_aberto": _campo_aberto(u.tile) and _campo_aberto(alvo_tile),
		"alvo_embarcado": alvo_embarcado,
		"cidade_costeira": eh_alvo_de_cidade and _tem_agua_ao_lado(alvo_tile),
	}
	var forca_atacante := int(round(PROMOCOES.forca_efetiva(int(u.forca), u.get("promocoes", []), contexto)))
	# Ataque a partir da água: metade da força, anulado pela promoção Ampíbio.
	if _embarcada(u):
		forca_atacante = int(round(float(forca_atacante) * EMBARQUE.fator_do_ataque_da_agua(EMBARQUE.anula_penalidade(u.get("promocoes", [])))))
	# Navio contra peça embarcada: dobra o dano.
	if _classe_de(String(u.get("tipo", ""))) == "naval" and alvo_embarcado:
		forca_atacante = int(round(float(forca_atacante) * (1.0 + EMBARQUE.bonus_do_navio())))
	var pedido := {
		"forca_atacante": forca_atacante, "vida_atacante": int(u.vida),
		"forca_defensor": forca_alvo, "vida_defensor": int(d.vida),
		"alcance": int(u.alcance), "alvo_e_cidade": eh_alvo_de_cidade,
	}
	var r: Dictionary = COMBATE.resolver(pedido)
	var dano_aplicado := int(r.dano_no_defensor)
	# Cobertura do defensor corta o dano de ataque à distância. Cidade não tem promoção, então a
	# conta só olha unidade, e o número que sai daqui é o que a prévia anuncia.
	if not eh_alvo_de_cidade:
		dano_aplicado = PROMOCOES.dano_recebido(dano_aplicado, d.get("promocoes", []), int(u.alcance) >= 2)
	saida.dano_no_alvo = dano_aplicado
	saida.dano_no_atacante = int(r.dano_no_atacante)
	# A morte do defensor é recalculada sobre o dano depois da Cobertura: sem isto a prévia
	# anunciaria morte que o corte de 25 por cento não deixa acontecer.
	saida.mata = dano_aplicado >= int(d.vida)
	# Cidade não morre: ela é tomada, e só por quem está encostado. Sem isto a prévia
	# de um arqueiro a dois tiles anunciaria a morte de um alvo que continua de pé.
	if eh_alvo_de_cidade and not (int(u.alcance) <= 1 and _distancia_hex(u.tile, alvo_tile) == 1):
		saida.mata = false
	# Revide da cidade (ressalva 12 do dono): a cidade de pé acerta quem a atacou de perto, uma vez
	# por turno, sem exigir muralha nem guarnição. A conta é do módulo de combate; aqui só se monta
	# o pedido com a defesa que a cidade já tem e se deixa o resultado na prévia. A marca do turno
	# só é gravada no ato, porque prever o revide não é revidar, e a prévia tem de dizer a
	# verdade ao jogador antes de ele gastar o movimento.
	# Só o corpo a corpo leva o troco: no Civ V quem bombardeia de duas casas não é atingido pela
	# cidade, senão o arqueiro não teria por que existir no cerco. A cidade continua com o ataque
	# de fim de turno dela (_defender_cidades), que é outro golpe e pede Muralha ou guarnição.
	var revide: Dictionary = {}
	if eh_cidade and not bool(saida.mata) and int(u.alcance) <= 1:
		var pedido_de_revide := {
			"populacao": int(d.get("populacao", 1)),
			"defesa": forca_alvo,
			"vida_da_cidade": maxi(0, int(d.vida) - dano_aplicado),
			"turno": turno,
			"distancia": _distancia_hex(u.tile, alvo_tile),
			"alcance": 1,
			"atacante": {"id": int(u.id), "vida": int(u.vida)},
		}
		pedido_de_revide[COMBATE.CAMPO_DO_TURNO_DO_REVIDE] = int(d.get(COMBATE.CAMPO_DO_TURNO_DO_REVIDE, 0))
		revide = COMBATE.revide_da_cidade(pedido_de_revide)
		saida.dano_no_atacante = int(revide.get("dano", 0))
	if not aplicar:
		return saida

	# O ato existe a partir daqui: a simulação vai aplicar o dano de verdade.
	_registrar_guerra_do_ataque(int(u.dono), int(d.get("dono", -1)))

	u.vida = maxi(0, int(u.vida) - int(r.dano_no_atacante))
	# Atacar encerra o turno da unidade: gasta o movimento que sobrou, não um custo fixo. A
	# unidade não ataca nem anda de novo neste turno; o turno do jogador e as outras peças seguem.
	u.movimentos = 0
	var quem := "Bárbaro" if int(u.dono) == DONO_BARBARO else String(jogador(int(u.dono)).get("nome", "?"))
	var avisos: Array = saida.eventos

	if not eh_alvo_de_cidade:
		if bool(saida.mata):
			unidades.erase(d)
			_avisar_combate("%s destruiu um %s." % [quem, String(d.tipo)], int(u.dono), int(d.dono), alvo_tile)
			avisos.append("combate")
			# Missão de cidade-estado: bárbaro morto pelo jogador perto da fronteira conta para
			# as cidades-estado a até duas casas do local da baixa.
			if int(d.dono) == DONO_BARBARO and int(u.dono) == DONO_DA_VEZ:
				_contar_barbaro_morto_perto(alvo_tile)
		else:
			d.vida = maxi(1, int(d.vida) - dano_aplicado)
		if int(u.vida) <= 0:
			unidades.erase(u)
			_avisar_combate("%s perdeu um %s em combate." % [quem, String(u.tipo)], int(u.dono), int(d.dono), alvo_tile)
			if not avisos.has("combate"):
				avisos.append("baixa")
		# A experiência só é creditada depois do dano: quem morreu no ataque não promove nada,
		# e por isso a função confere sozinha quem continua no mapa.
		_premiar_combate(u, d, false, dano_aplicado)
		return saida

	# Ataque a cidade ou a cidade-estado: só captura quem é de corpo a corpo e mata a última
	# defesa. A cidade-estado vira cidade comum do conquistador, sem bônus do tipo.
	if bool(saida.mata):
		var dono_antigo := int(d.get("dono", -1))
		var era_capital := bool(d.get("capital", false))
		if eh_cidade_estado:
			_conquistar_cidade_estado(d, int(u.dono))
		else:
			_capturar_cidade(d, int(u.dono))
			if int(u.dono) == DONO_DA_VEZ and not relacao.is_empty():
				DIPLOMACIA.registrar_cidade_capturada(relacao, lider(), turno, String(d.nome))
		u.tile = alvo_tile
		_largar_postura(u)
		u.movimentos = 0
		saida.capturou = true
		var texto_da_conquista := "%s tomou %s." % [quem, String(d.nome)]
		if era_capital:
			texto_da_conquista = "%s tomou a capital de %s: %s." % [
				quem, rotulo_do_dono(dono_antigo), String(d.nome)]
		_avisar_em("conquista", texto_da_conquista, alvo_tile, int(u.dono), dono_antigo,
			era_capital)
		avisos.append("conquista")
	else:
		d.vida = maxi(0, int(d.vida) - dano_aplicado)
		# Cidade sob ataque é coisa do império de quem a tem: sem este aviso o dono via a vida
		# cair no painel sem nenhuma frase dizer por quê. A cidade-estado não tem dono jogável,
		# então o aviso dela aponta para o próprio estado.
		_avisar_combate("%s atacou %s: restam %d de vida." % [
			quem, String(d.nome), int(d.vida)], int(u.dono), int(d.get("dono", DONO_CIDADE_ESTADO)), alvo_tile)
		# O revide chega agora, na mesma batida em que a cidade levou o golpe. A vida da unidade
		# muda aqui e o "perdeu um" logo abaixo já enxerga a baixa do revide, sem um segundo
		# lugar para matar unidade.
		if bool(revide.get("revida", false)):
			u.vida = int(revide.get("vida_do_alvo", u.vida))
			d[COMBATE.CAMPO_DO_TURNO_DO_REVIDE] = int(revide.get(COMBATE.CAMPO_DO_TURNO_DO_REVIDE, turno))
			_avisar_combate("%s revidou: %s perdeu %d de vida." % [
				String(d.nome), String(u.tipo), int(revide.get("dano", 0))],
				int(u.dono), int(d.get("dono", DONO_CIDADE_ESTADO)), alvo_tile)
	if int(u.vida) <= 0:
		unidades.erase(u)
		if not avisos.has("conquista"):
			_avisar_combate("%s perdeu um %s diante de %s." % [quem, String(u.tipo), String(d.nome)], int(u.dono), int(d.get("dono", DONO_CIDADE_ESTADO)), alvo_tile)
			avisos.append("baixa")
	_premiar_combate(u, d, true, dano_aplicado)
	return saida


# Experiência do combate. O atacante aprende atacando (4 de perto, 2 de longe), mais 2 por
# destruir a unidade e mais 2 por bater em cidade; o defensor que sobrevive aprende apanhando,
# 2 por ataque sofrido. Contra bárbaro o ganho para no teto de 20: é a regra que impede a
# unidade de virar veterana limpando acampamento. Quem morreu no combate não leva nada, e é por
# isso que a função começa conferindo se a unidade ainda está no mapa.
func _premiar_combate(u: Dictionary, d: Dictionary, eh_cidade: bool, dano_aplicado: int) -> void:
	if dano_aplicado <= 0 or not unidades.has(u):
		return
	var contra_barbaro := not eh_cidade and int(d.get("dono", -1)) < 0
	var ganho := PROMOCOES.xp_do_ataque(int(u.alcance))
	if eh_cidade:
		ganho += PROMOCOES.xp_de_cidade()
	elif not unidades.has(d):
		ganho += PROMOCOES.xp_de_destruir()
	var antes := int(u.get("xp", 0))
	var soma: Dictionary = PROMOCOES.somar_xp(antes, int(u.get("xp_barbaro", 0)), ganho, contra_barbaro)
	u["xp"] = int(soma.get("xp", antes))
	u["xp_barbaro"] = int(soma.get("xp_barbaro", 0))
	# O general é o único que nasce de combate: cada ponto de experiência vira um ponto de general
	# do império, e o teto de cinco por tipo fecha a conta como nas outras duas fontes.
	if int(u.dono) >= 0:
		_somar_pontos_do_general(int(u.dono), ganho)
	# Defensor vivo e unidade de terra: quem levou o ataque também acumula, com o mesmo teto.
	if not eh_cidade and unidades.has(d):
		var soma_def: Dictionary = PROMOCOES.somar_xp(
			int(d.get("xp", 0)), int(d.get("xp_barbaro", 0)), PROMOCOES.xp_de_ser_atacado(), int(u.dono) < 0)
		d["xp"] = int(soma_def.get("xp", 0))
		d["xp_barbaro"] = int(soma_def.get("xp_barbaro", 0))


func _capturar_cidade(c: Dictionary, novo_dono: int) -> void:
	var antigo := int(c.dono)
	# Capital tomada deixa de ser capital: o povo que perdeu muda a sede para outra cidade,
	# e o aviso de capital dominada continua querendo dizer alguma coisa depois.
	c["capital"] = false
	c.dono = novo_dono
	# Cidade tomada fecha a casa para quem perdeu, então rota do antigo dono que passava por
	# cima dela morre aqui, do mesmo jeito que na fundação.
	_cortar_rotas_na_casa(c.tile, novo_dono)
	# Cidade tomada troca o dono das casas dela: a grade da visão do rival perde a validade.
	_visao_versao += 1
	c.populacao = maxi(1, int(c.populacao) / 2)
	c.vida = maxi(1, COMBATE.vida_de_cidade(int(c.populacao)) / 2)
	c.comida = 0
	c.fila = ""
	c.progresso = 0
	c.travada = false
	# Cidade que troca de dono muda de quem enxerga o quê nos dois lados.
	_recalcular_visao()
	_garantir_capitais()
	_talvez_eliminar(antigo)


# Conquista de cidade-estado: o centro vira uma cidade comum do conquistador, sem o bônus do
# tipo. A guarnição já morreu no combate que abriu a tomada; se sobrou alguma referência, ela é
# removida junto. O vínculo de influência e o conhecimento morrem com o estado.
func _conquistar_cidade_estado(ce: Dictionary, novo_dono: int) -> void:
	cidades_estado.erase(ce)
	for dono in ce_influencia.keys():
		ce_influencia[dono].erase(int(ce.get("id", -1)))
	ce_conhecidas.erase(int(ce.get("id", -1)))
	ce_missoes.erase(int(ce.get("id", -1)))
	for u in unidades:
		if int(u.get("id", -1)) == int(ce.get("guarnicao", -1)):
			unidades.erase(u)
			break
	# A cidade nova herda o nome e o território do estado, mas entra no império como qualquer
	# cidade fundada: população 1 e vida cortada, igual à cidade tomada de outro povo.
	var id := _proximo_id
	_proximo_id += 1
	_visao_versao += 1
	cidades.append({
		"id": id, "dono": novo_dono, "nome": String(ce.get("nome", "")), "tile": ce.get("tile", Vector2i(-1, -1)),
		"populacao": 1, "comida": 0, "vida": maxi(1, COMBATE.vida_de_cidade(1) / 2),
		"fila": "", "progresso": 0, "edificios": [], "travada": false, "capital": false,
		"tiles": ce.get("territorio", []), "raio": TERRITORIO.RAIO_INICIAL, "cultura_gasta": 0,
	})
	# O centro do estado vira cidade de verdade: fecha a passagem para os outros donos.
	_cortar_rotas_na_casa(ce.get("tile", Vector2i(-1, -1)), novo_dono)
	_recalcular_visao()


# ------------------------------------------------------------------ cidades-estado: vínculo e bônus

# Cidade-estado pelo id (1 a 8), ou vazio. Os ids não dividem espaço com os de unidade e cidade.
func ce_por_id(id: int) -> Dictionary:
	for ce in cidades_estado:
		if int(ce.get("id", -1)) == id:
			return ce
	return {}


func _influencia_da_ce(dono: int, ce_id: int) -> float:
	var por_ce: Dictionary = ce_influencia.get(dono, {})
	return float(por_ce.get(ce_id, 0.0))


# Soma (ou subtrai, com delta negativo) influência de um dono sobre uma cidade-estado, com o piso
# de não-hostilidade em 0. A chave nasce aqui, para o primeiro contato poder deixar a entrada em 0.
func _mudar_influencia_da_ce(dono: int, ce_id: int, delta: float) -> void:
	if not ce_influencia.has(dono):
		ce_influencia[dono] = {}
	var por_ce: Dictionary = ce_influencia[dono]
	por_ce[ce_id] = maxf(float(CIDADES_ESTADO.INFLUENCIA_MINIMA),
		float(por_ce.get(ce_id, 0.0)) + delta)


# Nível do vínculo: aliado em 25, amigo em 10, neutro abaixo. A nota usa só as duas faixas.
func _nivel_da_ce(dono: int, ce_id: int) -> String:
	var influencia := _influencia_da_ce(dono, ce_id)
	if influencia >= float(CIDADES_ESTADO.ALIANCA):
		return "aliado"
	if influencia >= float(CIDADES_ESTADO.AMIZADE):
		return "amigo"
	return "neutro"


# "Amigo" nos bônus da nota vale para amigo e aliado: as duas colunas somam a faixa de cima.
func _vinculado_a_ce(dono: int, ce_id: int) -> bool:
	return _nivel_da_ce(dono, ce_id) != "neutro"


func _aliado_da_ce(dono: int, ce_id: int) -> bool:
	return _nivel_da_ce(dono, ce_id) == "aliado"


# A política que reduz o decaimento de influência é do ramo da Fronteira ou das Armas (nota 84).
func _tem_politica_que_segura_influencia(dono: int) -> bool:
	var j := jogador(dono)
	if j.is_empty():
		return false
	for id_bruto in j.get("politicas", []):
		var ramo := POLITICAS.ramo_de(String(id_bruto))
		if ramo == "fronteira" or ramo == "armas":
			return true
	return false


# Revelação: quem avista o centro da cidade-estado pela primeira vez ganha o ouro do primeiro
# contato, e a cidade passa a valer para presente, bônus e missão. Chamado de _recalcular_visao.
func _revelar_cidades_estado() -> void:
	for ce in cidades_estado:
		var ce_id := int(ce.get("id", -1))
		if bool(ce_conhecidas.get(ce_id, false)):
			continue
		if not visivel_do_jogador.has(ce.tile):
			continue
		ce_conhecidas[ce_id] = true
		_mudar_influencia_da_ce(DONO_DA_VEZ, ce_id, 0.0)
		_criar_missao_da_ce(ce_id)
		var j := jogador(DONO_DA_VEZ)
		if not j.is_empty():
			j["ouro"] = int(j.get("ouro", 0)) + CIDADES_ESTADO.PRIMEIRO_CONTATO_OURO
		if not _mudo:
			_avisar("cidade_estado", "Conhecemos a cidade-estado de %s: +%d de ouro." % [
				String(ce.get("nome", "")), CIDADES_ESTADO.PRIMEIRO_CONTATO_OURO], DONO_DA_VEZ)


# A missão nasce na revelação e é determinística pelo resto do id: 1, 4 e 7 conectam recurso;
# 2, 5 e 8 pedem três bárbaros mortos perto da fronteira; 3 e 6 pedem um acampamento destruído.
func _criar_missao_da_ce(ce_id: int) -> void:
	var tipo := "acampamento"
	match ce_id % 3:
		1:
			tipo = "recurso"
		2:
			tipo = "barbaros"
	var missao := {"tipo": tipo, "progresso": 0, "concluida": false}
	if tipo == "recurso":
		# A missão de recurso compara o conjunto de agora com o da revelação: o que chegar
		# depois conclui. O conjunto vira a memória da missão, não o progresso.
		missao["conectados"] = _recursos_conectados(DONO_DA_VEZ)
	ce_missoes[ce_id] = missao


# Recursos distintos que o dono tem em casa de cidade. É o "conectado" da missão: sem exigir
# que a casa esteja sendo trabalhada, como o luxo da felicidade.
func _recursos_conectados(dono: int) -> Dictionary:
	var vistos := {}
	for c in cidades:
		if int(c.dono) != dono:
			continue
		for casa_bruta in c.get("tiles", []):
			var casa: Vector2i = casa_bruta
			var recurso_id := String(mapa.recurso(casa))
			if not recurso_id.is_empty():
				vistos[recurso_id] = true
	return vistos


# Conjunto de recursos que veio no arquivo. Só a chave importa, como em _recursos_conectados; o
# valor é descartado para a comparação da missão não depender de como o JSON escreveu o booleano.
func _conectados_do_arquivo(bruto: Dictionary) -> Dictionary:
	var vistos := {}
	for chave in bruto.keys():
		var recurso_id := String(chave)
		if not recurso_id.is_empty():
			vistos[recurso_id] = true
	return vistos


func _concluir_missao_da_ce(ce_id: int) -> void:
	var missao: Dictionary = ce_missoes.get(ce_id, {})
	if missao.is_empty() or bool(missao.get("concluida", false)):
		return
	missao["concluida"] = true
	_mudar_influencia_da_ce(DONO_DA_VEZ, ce_id, float(CIDADES_ESTADO.MISSAO))
	var ce := ce_por_id(ce_id)
	if not ce.is_empty() and not _mudo:
		_avisar("cidade_estado", "Missão de %s cumprida: +%d de influência." % [
			String(ce.get("nome", "")), CIDADES_ESTADO.MISSAO], DONO_DA_VEZ)


# Um acampamento destruído satisfaz toda cidade-estado com missão de acampamento, como no Civ V:
# cada uma pede a mesma coisa e vê a mesma queda.
func _concluir_missoes_de_acampamento() -> void:
	for ce_id_bruto in ce_missoes.keys():
		var ce_id := int(ce_id_bruto)
		var missao: Dictionary = ce_missoes[ce_id]
		if String(missao.get("tipo", "")) == "acampamento" and not bool(missao.get("concluida", false)):
			_concluir_missao_da_ce(ce_id)


# Bárbaro morto até duas casas do centro da cidade-estado conta para a missão de fronteira dela.
func _contar_barbaro_morto_perto(casa: Vector2i) -> void:
	for ce in cidades_estado:
		if _distancia_hex(casa, Vector2i(ce.tile)) > 2:
			continue
		var ce_id := int(ce.get("id", -1))
		var missao: Dictionary = ce_missoes.get(ce_id, {})
		if missao.is_empty() or String(missao.get("tipo", "")) != "barbaros":
			continue
		if bool(missao.get("concluida", false)):
			continue
		missao["progresso"] = int(missao.get("progresso", 0)) + 1
		if int(missao["progresso"]) >= 3:
			_concluir_missao_da_ce(ce_id)


# Missões de recurso: comparam o conjunto conectado de agora com o da revelação. Quem chegar
# depois conclui. Chamado todo turno, depois do decaimento.
func _conferir_missoes_de_recurso() -> void:
	var conectados := _recursos_conectados(DONO_DA_VEZ)
	for ce_id_bruto in ce_missoes.keys():
		var ce_id := int(ce_id_bruto)
		var missao: Dictionary = ce_missoes[ce_id]
		if String(missao.get("tipo", "")) != "recurso" or bool(missao.get("concluida", false)):
			continue
		var antes: Dictionary = missao.get("conectados", {})
		for recurso_id in conectados.keys():
			if not antes.has(recurso_id):
				_concluir_missao_da_ce(ce_id)
				break


# Unidade grátis do tipo militarista: sai ao lado do centro, com o tipo e a força do bárbaro da
# era do dono, como manda a nota 84. Só o tipo militarista chega aqui.
func _presentear_unidade_militarista(ce: Dictionary, dono: int) -> void:
	var era := era_do_dono(dono)
	var ficha: Dictionary = BARBAROS.tipo_da_era(era)
	if ficha.is_empty():
		return
	var tipo := String(ficha.get("id", ""))
	var forca := int(ficha.get("forca", 0))
	var alcance := int(ficha.get("alcance", 1))
	var movimento := int(ficha.get("movimento", 2))
	var livres := _tile_livre_proximo(Vector2i(ce.tile), tipo, dono)
	if livres.is_empty():
		return
	var id := _proximo_id
	_proximo_id += 1
	unidades.append({
		"id": id, "dono": dono, "tipo": tipo, "tile": Vector2i(livres[0]),
		"movimentos": movimento, "movimentos_max": movimento,
		"vida": COMBATE.VIDA_MAX, "forca": forca, "alcance": alcance,
		"rota": [], "motivo_parada": "",
		"obra_id": "", "obra_turnos": 0, "obra_casa": Vector2i(-1, -1),
		"xp": 0, "xp_barbaro": 0, "promocoes": [],
	})
	if not _mudo:
		_avisar("cidade_estado", "%s deu uma unidade: %s." % [
			String(ce.get("nome", "")), String(ficha.get("nome", tipo))], dono)


# A roda das cidades-estado no fim do turno: influência decai para todos os donos, o militarista
# conta a unidade grátis e a missão de recurso compara o território. Chamado em fechar_turno.
func _cidades_estado_do_turno() -> void:
	var donos_com_vinculo := []
	for dono_bruto in ce_influencia.keys():
		var dono := int(dono_bruto)
		var por_ce: Dictionary = ce_influencia[dono]
		var reduz := CIDADES_ESTADO.decaimento_por_turno(_tem_politica_que_segura_influencia(dono))
		var ids_das_ces: Array = por_ce.keys()
		for ce_id_bruto in ids_das_ces:
			_mudar_influencia_da_ce(dono, int(ce_id_bruto), -reduz)
		donos_com_vinculo.append(dono)
	for ce in cidades_estado:
		if String(ce.get("tipo", "")) != CIDADES_ESTADO.TIPO_MILITARISTA:
			continue
		var ce_id := int(ce.get("id", -1))
		var contador: Dictionary = ce.get("contador", {})
		for dono in donos_com_vinculo:
			if not _vinculado_a_ce(dono, ce_id):
				contador.erase(dono)
				continue
			var ritmo := CIDADES_ESTADO.ritmo_militarista(_aliado_da_ce(dono, ce_id))
			if not contador.has(dono):
				contador[dono] = ritmo
			var faltam := int(contador.get(dono, ritmo)) - 1
			if faltam <= 0:
				_presentear_unidade_militarista(ce, dono)
				faltam = ritmo
			contador[dono] = faltam
	_conferir_missoes_de_recurso()


# Bônus de cultura do tipo cultural: soma o valor da faixa da era para cada cidade-estado cultural
# com vínculo. Entra no rendimento do império, antes da alavanca percentual.
func _bonus_de_cultura_das_ces(dono: int) -> int:
	var era := era_do_dono(dono)
	var total := 0
	for ce in cidades_estado:
		if String(ce.get("tipo", "")) != CIDADES_ESTADO.TIPO_CULTURAL:
			continue
		var ce_id := int(ce.get("id", -1))
		if not _vinculado_a_ce(dono, ce_id):
			continue
		total += CIDADES_ESTADO.bonus_cultural(era, _aliado_da_ce(dono, ce_id))
	return total


# Bônus do tipo mercantil em felicidade: cada luxo extra vale um ponto, como o luxo da cidade.
func _felicidade_das_ces_mercantis(dono: int) -> int:
	var total := 0
	for ce in cidades_estado:
		if String(ce.get("tipo", "")) != CIDADES_ESTADO.TIPO_MERCANTIL:
			continue
		var ce_id := int(ce.get("id", -1))
		if not _vinculado_a_ce(dono, ce_id):
			continue
		var bonus: Dictionary = CIDADES_ESTADO.bonus_mercantil(_aliado_da_ce(dono, ce_id))
		total += int(bonus.get("felicidade", 0)) + int(bonus.get("luxo", 0))
	return total


func _comando_presentear_ouro(comando: Dictionary) -> Dictionary:
	var dono := int(comando.get("jogador", DONO_DA_VEZ))
	var j := jogador(dono)
	if j.is_empty():
		return _falha("jogador invalido")
	var ce_id := int(comando.get("ce", -1))
	var ce := ce_por_id(ce_id)
	if ce.is_empty():
		return _falha("cidade-estado inexistente")
	if not bool(ce_conhecidas.get(ce_id, false)):
		return _falha("cidade-estado ainda nao avistada")
	var ouro := int(comando.get("ouro", 0))
	var influencia := CIDADES_ESTADO.influencia_por_presente_de_ouro(ouro)
	if influencia <= 0:
		return _falha("presente pequeno demais: 15 de ouro por ponto de influencia")
	if int(j.get("ouro", 0)) < ouro:
		return _falha("ouro insuficiente")
	j["ouro"] = int(j.get("ouro", 0)) - ouro
	_mudar_influencia_da_ce(dono, ce_id, float(influencia))
	if not _mudo:
		_avisar("cidade_estado", "Presente de %d de ouro para %s: +%d de influência." % [
			ouro, String(ce.get("nome", "")), influencia], dono)
	return {"ok": true, "motivo": "", "eventos": []}


func _comando_presentear_unidade(comando: Dictionary) -> Dictionary:
	var dono := int(comando.get("jogador", DONO_DA_VEZ))
	var ce_id := int(comando.get("ce", -1))
	var ce := ce_por_id(ce_id)
	if ce.is_empty():
		return _falha("cidade-estado inexistente")
	if not bool(ce_conhecidas.get(ce_id, false)):
		return _falha("cidade-estado ainda nao avistada")
	var u := unidade_por_id(int(comando.get("unidade", -1)))
	if u.is_empty():
		return _falha("unidade inexistente")
	if int(u.dono) != dono:
		return _falha("unidade de outro jogador")
	if not unidade_e_de_combate(String(u.tipo)):
		return _falha("so unidade de combate vira presente")
	unidades.erase(u)
	_mudar_influencia_da_ce(dono, ce_id, float(CIDADES_ESTADO.PRESENTE_UNIDADE))
	if not _mudo:
		_avisar("cidade_estado", "Unidade entregue a %s: +%d de influência." % [
			String(ce.get("nome", "")), CIDADES_ESTADO.PRESENTE_UNIDADE], dono)
	return {"ok": true, "motivo": "", "eventos": []}


func _comando_atacar(comando: Dictionary) -> Dictionary:
	var u := unidade_por_id(int(comando.get("unidade", -1)))
	if u.is_empty():
		return _falha("unidade inexistente")
	if int(u.dono) != int(comando.get("jogador", DONO_DA_VEZ)):
		return _falha("unidade de outro jogador")
	# Tratado em vigor fecha o ataque dos dois lados: romper exige denúncia, e a denúncia
	# é ato com preço na memória dele. Sem isso o tratado não seria tratado. O alvo é lido
	# antes para o tratado ser o do dono ATACADO, e o dono 1 continua sendo o caminho em que a
	# recusa vem antes de qualquer outro motivo: é assim que a mensagem antiga sai igual.
	var alvo_tile := _ponto(comando.get("alvo", null))
	var dono_alvo := _dono_do_alvo(alvo_tile, int(u.dono))
	var dono_do_tratado := dono_alvo if dono_alvo > DONO_RIVAL else -1
	if _tem_tratado(dono_do_tratado):
		return _falha("Há tratado com %s: denuncie antes de atacar." % _nome_do_oponente(dono_do_tratado))
	var motivo := _motivo_do_ataque(u, alvo_tile)
	if motivo != "":
		return _falha(motivo)
	# Atacar depende de ver. Casa explorada mas fora da visão de agora guarda memória, não
	# alvo: o adversário anda, e bater no que se lembra seria bater no vazio. A checagem vem
	# depois das recusas de sempre para o motivo delas não mudar. O adversário responde sempre
	# visível (seção 6 do contrato da fase 15), então a regra só morde no humano.
	if not visivel_para(int(u.dono), alvo_tile):
		return _falha("alvo fora de vista")
	# O combate pode matar peça dos dois lados, então a visão é recalculada aqui: sem isso
	# o disco de uma unidade morta continuaria revelando terreno até o fim do turno.
	var saida: Dictionary = _resolver_ataque(u, alvo_tile, true)
	# Ordem nova vence a rota agendada: quem atacou não continua a caminhada velha, e a unidade
	# que tomou cidade não sai andando de dentro dela. A unidade pode ter morrido no ataque.
	var sobrevivente := unidade_por_id(int(u.id))
	if not sobrevivente.is_empty():
		sobrevivente.rota = []
	_recalcular_visao()
	return saida


# Dono do alvo que está numa casa, ou -1 quando a casa não tem alvo. A busca é a mesma do
# combate (`_alvo_em`), para a diplomacia nunca ver um alvo diferente do que o ataque resolve.
func _dono_do_alvo(p: Vector2i, atacante: int) -> int:
	var alvo: Dictionary = _alvo_em(p, atacante)
	if alvo.is_empty():
		return -1
	var dados: Dictionary = alvo.get("dados", {})
	return int(dados.get("dono", -1))


# Nome do outro lado na frase de recusa do ataque: o dono 1 usa o nome do líder da partida,
# como sempre, e os outros donos usam o nome do povo deles.
func _nome_do_oponente(dono: int) -> String:
	if int(dono) < 0:
		return String(lider().get("nome", "o rival"))
	return nome_do_dono(int(dono))


# Tratado em vigor. Sem argumento é o do dono 1, que é o adversário de sempre e o caminho de recusa
# antigo; com dono, é o daquele dono, e é o que fecha o ataque contra ele e o que faz a IA dele
# parar de planejar ataque.
func _tem_tratado(dono := -1) -> bool:
	var r: Dictionary = relacao if int(dono) < 0 else relacao_com(int(dono))
	if r.is_empty():
		return false
	var tratado: Dictionary = r.get("tratado", {})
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


# Retrato com só o que a pergunta da Utopia lê: a lista de jogadores e a cultura de cada um.
func _retrato_da_influencia() -> Dictionary:
	# A pergunta da Utopia é uma só: a cultura acumulada do dono domina a de cada rival. Para
	# ela o módulo de vitória lê apenas a lista de jogadores, e não as cidades, as unidades e a
	# pesquisa do retrato inteiro. Como a disponibilidade faz essa pergunta uma vez por cidade,
	# o retrato inteiro (0,48 ms) virava mais de dez montagens por turno; esta montagem leva os
	# mesmos campos do jogador, da mesma fonte, e responde exatamente o mesmo.
	var lista_jogadores := []
	for j in jogadores:
		lista_jogadores.append({
			"id": int(j.get("id", 0)),
			"nome": String(j.get("nome", "")),
			"ouro": int(j.get("ouro", 0)),
			"cultura": int(j.get("cultura", 0)),
			"cultura_total": int(j.get("cultura_total", int(j.get("cultura", 0)))),
		})
	return {"turno": turno, "modelo": modelo_de_vitoria, "jogadores": lista_jogadores}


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
		# Os edifícios entram porque a vitória por construção conta o que a cidade ergueu.
		# A fila entra porque o aviso de rival perto da vitória precisa saber se a Utopia já
		# está sendo erguida: dominar todos sem ter começado a obra ainda não é perto do fim.
		lista_cidades.append({
			"dono": int(c.dono), "populacao": int(c.populacao), "tiles": c.tiles,
			"edificios": _lista_de_strings(c.get("edificios", [])),
			"produzindo": String(c.get("fila", "")),
		})
	var lista_unidades := []
	for u in unidades:
		# A classe importa para a diplomacia: o líder cobra tropa na fronteira, e civil
		# não conta como tropa.
		lista_unidades.append({"dono": int(u.dono), "classe": _classe_de(String(u.tipo))})
	return {
		"turno": turno,
		"meta_ciencia": meta_de_ciencia,
		# O modelo da cultura vai no retrato porque é a partida que sabe com que regra ela
		# começou: o módulo de vitória não lê o JSON por baixo do save nem da partida em curso.
		"modelo": modelo_de_vitoria,
		"vitoria_construcao": vitoria_por_construcao,
		"obras_da_corrida": _obras_com_nome(),
		# As maravilhas de pé entram no retrato da vitória porque o Legado conta cada uma. O
		# módulo não lê o catálogo por baixo: quem manda o valor já somado é a partida.
		"maravilhas": _maravilhas_para_a_vitoria(),
		"jogadores": lista_jogadores,
		"cidades": lista_cidades,
		"unidades": lista_unidades,
		"pesquisa": pesquisa,
	}


# As maravilhas erguidas como dono e pontos de Legado já calculados, que é a forma que o módulo de
# vitória lê no retrato. O módulo não conhece a tabela de maravilhas de propósito: a regra de
# quanto vale cada obra mora em maravilhas.gd, e o retrato leva o resultado pronto.
func _maravilhas_para_a_vitoria() -> Array:
	var saida := []
	for bruto in maravilhas:
		var entrada: Dictionary = bruto
		var id := String(entrada.get("id", ""))
		saida.append({
			"id": id, "dono": int(entrada.get("dono", -1)),
			"pontos": MARAVILHAS.pontos_de_legado(catalogo_maravilhas, id),
		})
	return saida


# As obras da corrida desta partida como id e nome de tela, que é a forma que o módulo de
# vitória lê no retrato. Lista vazia na partida vale a padrão do módulo.
func obras_da_corrida() -> Array:
	if not obras_da_vitoria.is_empty():
		return obras_da_vitoria.duplicate()
	return VITORIA.OBRAS_DA_CORRIDA.duplicate()


func _obras_com_nome() -> Array:
	var saida := []
	for bruto in obras_da_corrida():
		var id := String(bruto)
		var dados: Dictionary = catalogo_edificios.get(id, {})
		saida.append({"id": id, "nome": String(dados.get("nome", id))})
	return saida


func _classe_de(tipo: String) -> String:
	# Pirata e corsário são navais; os outros bárbaros andam por terra. Sem esta regra o bárbaro
	# naval nascia em cima do campo, porque o catálogo não conhece o id dele.
	if BARBAROS.eh_barbaro(tipo):
		return "naval" if BARBAROS.papel_do_tipo(tipo) == "naval" else "militar"
	var dados: Dictionary = catalogo_unidades.get(tipo, {})
	return String(dados.get("classe", "militar"))


func avaliacao_de_vitoria() -> Dictionary:
	return VITORIA.avaliar(estado_para_vitoria())


# Números da barra e do painel de fim: progresso das três condições e Legado do jogador
# contra o melhor dos outros donos. A cena não recalcula nada, só desenha. Com dois donos o
# "melhor dos outros" é o adversário de sempre, e a barra não muda.
func resumo_de_vitoria() -> Dictionary:
	var estado: Dictionary = estado_para_vitoria()
	var pontos: Dictionary = VITORIA.legado(estado)
	var rival := _melhor_outro_dono(estado)
	return {
		"progresso": VITORIA.progresso(estado, DONO_DA_VEZ),
		"legado": int(pontos.get(DONO_DA_VEZ, 0)),
		"legado_rival": int(pontos.get(rival, 0)),
	}


# A fase é da simulação, e agora ela lê o módulo de vitória: dominação, ciência e cultura
# decidem aqui, na ordem do módulo. O limite de turnos continua valendo como derrota para
# a partida não ficar sem fim quando ninguém fecha condição nenhuma.
# O que a tela de diplomacia desenha: nome, faixa, opinião, motivos com turno, promessa,
# tratado e o motivo de cada ação aceita ou recusada. A cena não recalcula nada.
func visao_diplomacia() -> Dictionary:
	if relacao.is_empty() or lider_atual == "":
		return {"ok": false, "motivo": "Nenhum líder nesta partida."}
	var resumo: Dictionary = DIPLOMACIA.resumo(estado_para_vitoria(), relacao, lider(), turno,
		DONO_RIVAL, IA_RIVAL.limiar_de_paz(dificuldade_do_rival))
	resumo["ok"] = true
	resumo["motivo"] = ""
	resumo["turno"] = turno
	return resumo


func executar_diplomacia(acao: String) -> Dictionary:
	var resultado: Dictionary = executar({"tipo": "diplomacia", "acao": acao, "jogador": DONO_DA_VEZ})
	return resultado


func _comando_diplomacia(comando: Dictionary) -> Dictionary:
	# Só o jogador negocia: o adversário responde pelo perfil, não por comando.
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
	# Segunda porta da paz, agora pela dificuldade: o rival brando larga a guerra com uma opinião
	# que o duro ainda recusa. A conta do preço continua sendo da diplomacia; aqui só se pergunta
	# se o nível escolhido aceita assinar, para a ressalva 6 alcançar a mesa de negociação.
	if acao == DIPLOMACIA.PAZ:
		var parecer: Dictionary = DIPLOMACIA.pedido_de_paz(retrato, relacao, lider(), turno)
		if not IA_RIVAL.aceita_paz(int(parecer.get("opiniao", 0)), dificuldade_do_rival):
			return _falha("%s não assina paz no nível %s: com a opinião em %d ele precisa de %d." % [
				rotulo_do_dono(DONO_RIVAL), dificuldade_do_rival, int(parecer.get("opiniao", 0)),
				IA_RIVAL.limiar_de_paz(dificuldade_do_rival)])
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
		_avisar("diplomacia", String(texto_bruto), DONO_DA_VEZ)
		marcadores.append("diplomacia")
	return {"ok": true, "motivo": "", "eventos": marcadores, "custo": custo}


# Fronteira do adversário em casas do mapa: a promessa de expansão fala de cidade fundada perto,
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


# Registra a guerra do ponto de vista da relação. Ataque do jogador entra na memória do dono
# atacado uma vez por turno (registrar descarta repetição no mesmo turno); ataque de um dono
# contra o jogador só liga o estado de guerra da relação dele, porque a frase culpada é a do
# jogador e não a do outro. Ataque entre dois donos da IA não tem relação para registrar.
func _registrar_guerra_do_ataque(dono_atacante: int, dono_alvo: int) -> void:
	if dono_atacante == dono_alvo or dono_alvo < 0 or dono_atacante < 0:
		return
	if dono_atacante == DONO_DA_VEZ:
		var do_alvo := relacao_com(dono_alvo)
		if do_alvo.is_empty():
			return
		DIPLOMACIA.registrar_ataque(do_alvo, lideres.get(lider_do_dono(dono_alvo), {}), turno)
	elif dono_alvo == DONO_DA_VEZ:
		var do_atacante := relacao_com(dono_atacante)
		if do_atacante.is_empty():
			return
		if not bool(do_atacante.get("guerra", false)):
			# A declaração entra pela diplomacia, que grava na memória de quem foi a guerra
			# (ressalva 11 do dono: quem só revida não pode perder opinião por isso).
			DIPLOMACIA.registrar_declaracao_do_lider(do_atacante,
				lideres.get(lider_do_dono(dono_atacante), {}), turno)
			# Guerra declarada contra o jogador é coisa do império dele: ele precisa ouvir a
			# frase na hora em que o primeiro golpe cai, e não descobrir pela vida da cidade.
			_avisar("guerra", "%s declarou guerra a você." % rotulo_do_dono(dono_atacante),
				dono_atacante, DONO_DA_VEZ)
	else:
		# Dois povos da IA: a guerra entre eles não tem relação para registrar, mas é notícia
		# do mundo, e é justamente essa que o dono pediu. Só o primeiro golpe declara; cada
		# golpe seguinte renova o prazo da paz, e guerra sem golpe vira paz em _paz_dos_outros.
		var chave := _chave_da_guerra(dono_atacante, dono_alvo)
		if guerras_dos_outros.has(chave):
			guerras_dos_outros[chave]["ultimo_golpe"] = turno
		else:
			guerras_dos_outros[chave] = {"desde": turno, "ultimo_golpe": turno}
			_avisar("guerra", _texto_da_guerra(dono_atacante, dono_alvo),
				dono_atacante, dono_alvo)


func estado_partida() -> Dictionary:
	var estado: Dictionary = estado_para_vitoria()
	var avaliacao: Dictionary = VITORIA.avaliar(estado)
	var resumo := {
		"progresso": VITORIA.progresso(estado, DONO_DA_VEZ),
		"legado": avaliacao.get("legado", {}),
		# Nome dos donos junto do resumo: o motivo já vem escrito pela simulação com o nome do
		# povo que venceu, e o HUD precisa da mesma lista para trocar o nome do jogador por
		# "Você" na tela do fim sem adivinhar quem é quem.
		"jogadores": estado.get("jogadores", []),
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
		# Quem ficou com o mapa é o outro dono mais forte no Legado. Com dois donos é o adversário
		# de sempre, e a frase da derrota não muda.
		resumo["vencedor"] = _melhor_outro_dono(estado)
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


# Dono da IA com mais Legado. É contra ele que o jogador disputa o fim por Legado e é ele que
# herda o mapa quando o jogador perde a última peça. Com dois donos devolve o adversário de sempre.
func _melhor_outro_dono(estado: Dictionary) -> int:
	var pontos: Dictionary = VITORIA.legado(estado)
	var melhor := DONO_RIVAL
	var maior := -1
	for i in range(1, numero_de_donos()):
		var valor := int(pontos.get(i, 0))
		if valor > maior:
			maior = valor
			melhor = i
	return melhor


# Preenche fase, tipo e vencedor de um fim por Legado e devolve o nome e os dois placares.
# Cada motivo escreve a própria frase: o limite de turnos e o fim por falta de cidade não
# dizem a mesma coisa.
func _placar_do_legado(estado: Dictionary, resumo: Dictionary) -> Dictionary:
	var pontos: Dictionary = VITORIA.legado(estado)
	var meu_legado := int(pontos.get(DONO_DA_VEZ, 0))
	# O placar é contra o MELHOR dos outros donos: com mais de dois lados, quem decide o fim
	# por Legado é o mais forte deles, não um adversário escolhido a dedo.
	var melhor := _melhor_outro_dono(estado)
	var legado_rival := int(pontos.get(melhor, 0))
	# Empate no Legado fica com quem está no teclado: a partida não pode terminar sem
	# vencedor, e critério escondido de desempate é pior que critério declarado.
	var venceu := meu_legado >= legado_rival
	resumo["fase"] = "vitoria" if venceu else "derrota"
	resumo["tipo"] = "legado"
	resumo["vencedor"] = DONO_DA_VEZ if venceu else melhor
	return {
		"nome": VITORIA.nome_do_dono(estado, int(resumo["vencedor"])),
		"maior": maxi(meu_legado, legado_rival),
		"menor": mini(meu_legado, legado_rival),
	}


func _alguem_tem_cidade() -> bool:
	for c in cidades:
		var dono := int(c.dono)
		if dono >= DONO_DA_VEZ and dono < numero_de_donos():
			return true
	return false


# Colono no mapa é uma cidade que ainda pode nascer: enquanto existir um, a partida não
# está morta e o fim por Legado espera.
func _alguem_tem_colono() -> bool:
	for u in unidades:
		var dono := int(u.dono)
		if dono >= DONO_DA_VEZ and dono < numero_de_donos() and String(u.tipo) == "colono":
			return true
	return false


# ------------------------------------------------------------------ rival

func retrato_do_terreno() -> void:
	# Metade do retrato que é do mapa e não do dono: terreno e vizinhança de cada casa. É a mesma
	# grade para todos os donos do turno, e ela só muda quando `gerar` reescreve o mapa, por isso a
	# chave é semente mais tamanho (o `gerar` não troca o objeto do mapa, reescreve o de dentro).
	if Vector3i(int(mapa.semente), int(mapa.largura), int(mapa.altura)) == _retrato_chave and not _retrato_terreno.is_empty():
		return
	_retrato_chave = Vector3i(int(mapa.semente), int(mapa.largura), int(mapa.altura))
	_retrato_terreno = {}
	_retrato_vizinhos = {}
	for linha in range(mapa.altura):
		for coluna in range(mapa.largura):
			var p := Vector2i(coluna, linha)
			var tipo := String(mapa.tipo(p))
			# `passavel` e `custo` são a leitura de terra, que é a que a IA usa para as peças de
			# terra. `agua` e `custo_navio` dizem o outro lado do domínio: a IA não manda navio
			# por terra, e a grade é quem guarda essa resposta para quem quiser planejar mar.
			_retrato_terreno[p] = {
				"passavel": mapa.passavel(p), "custo": mapa.custo_movimento(p),
				"agua": tipo == "água", "custo_navio": CUSTO_NAVIO, "tipo": tipo,
			}
	for p in _retrato_terreno.keys():
		if not bool(_retrato_terreno[p].passavel):
			continue
		var lista := []
		for n in mapa.vizinhos(p):
			if mapa.passavel(n):
				lista.append(n)
		_retrato_vizinhos[p] = lista


func _grade_da_visao() -> Dictionary:
	# A grade do retrato do rival, montada uma vez por versão e dividida entre os donos do
	# turno. Dono da casa e centro de cidade viram mapa antes da varredura, porque o retrato
	# fala de toda casa do mapa e a varredura de cidade por casa seria o custo mais caro.
	if _visao_versao_da_grade == _visao_versao and not _visao_grade.is_empty():
		return _visao_grade
	var dono_da_casa := {}
	var centros := {}
	for c in cidades:
		centros[c.tile] = true
		for casa_bruta in c.get("tiles", []):
			# Mesma resposta de dono_do_tile: a primeira cidade da lista responde pela casa.
			if not dono_da_casa.has(casa_bruta):
				dono_da_casa[casa_bruta] = int(c.dono)
	var grade := {}
	retrato_do_terreno()
	for p in _retrato_terreno.keys():
		var base: Dictionary = _retrato_terreno[p]
		# O resto é o que a IA precisa saber da casa para decidir obra de terreno: de quem é, que
		# terreno é, que melhoria já tem e se ali é centro de cidade, que não recebe obra. A regra
		# de onde cabe não vem por aqui: vem do catálogo de melhorias.
		grade[p] = {
			"passavel": base.passavel, "custo": base.custo,
			"agua": base.agua, "custo_navio": base.custo_navio,
			"dono": int(dono_da_casa.get(p, -1)), "tipo": base.tipo,
			"melhoria": String(melhorias_das_casas.get(p, "")),
			"centro": centros.has(p),
		}
	_visao_grade = grade
	_visao_versao_da_grade = _visao_versao
	return _visao_grade


func _mapa_de_cidades_da_visao(retrato: Dictionary) -> Dictionary:
	# A busca em largura que o plano de cada rival faz a partir de todas as cidades não depende de
	# quem pergunta: só de onde elas estão. Guardada por versão da geometria, os cinco donos do
	# turno pagam uma vez o que antes pagavam cinco, e o resultado é bit a bit o mesmo.
	if _visao_mapa_de_cidades_versao == _visao_versao and not _visao_mapa_de_cidades.is_empty():
		return _visao_mapa_de_cidades
	var origens := []
	for bruto in retrato.get("cidades", []):
		origens.append(Vector2i(Dictionary(bruto).get("tile", Vector2i(-1, -1))))
	if origens.is_empty():
		return {}
	_visao_mapa_de_cidades = IA_RIVAL._mapa_multi(retrato, origens)
	_visao_mapa_de_cidades_versao = _visao_versao
	return _visao_mapa_de_cidades


func visao_rival(dono: int) -> Dictionary:
	# Retrato somente leitura para a IA: ela não conhece este objeto nem a regra de vizinhança do hexágono.
	# A grade vem da memória do turno: ela não depende de quem pergunta, e o dono que chega
	# depois não paga de novo a varredura do mapa. Ela avança de versão nos quatro pontos em
	# que muda, e é isso que garante que ninguém recebe grade velha.
	var grade := _grade_da_visao()
	# A lista de vizinhos é a guardada, e não uma cópia por dono: o retrato é somente leitura por
	# contrato, e é isso que deixa a montagem valer para o turno inteiro.
	var vizinhos: Dictionary = _retrato_vizinhos

	var us := []
	for u in unidades:
		us.append({
			"id": int(u.id), "dono": int(u.dono), "tipo": String(u.tipo),
			"classe": String(catalogo_unidades.get(String(u.tipo), {}).get("classe", "")),
			"tile": u.tile, "movimentos": int(u.movimentos),
			"movimentos_max": int(u.movimentos_max), "vida": int(u.vida),
			"forca": int(u.forca), "alcance": int(u.alcance),
			# Obra em curso: a IA precisa saber que a peça está ocupada, porque sair da casa
			# cancela o trabalho, e em que casa ela está. Unidade sem obra leva id vazio.
			"obra_id": String(u.get("obra_id", "")),
			"obra_casa": u.get("obra_casa", Vector2i(-1, -1)),
		})

	var cs := []
	for c in cidades:
		cs.append({
			"id": int(c.id), "dono": int(c.dono), "tile": c.tile,
			"nome": String(c.nome), "populacao": int(c.populacao),
			"vida": int(c.vida), "defesa": _defesa_do_alvo(c),
			"fila": String(c.get("fila", "")),
			# A felicidade só é lida para as cidades do próprio dono, na hora de escolher o que
			# produzir: cidade alheia leva zero e economiza a conta das partes de todas elas em
			# cada um dos cinco retratos do turno.
			"felicidade": felicidade_da_cidade(int(c.id)) if int(c.dono) == dono else 0,
		})

	# A lista de produção vem montada uma vez por dono (ver `_producao_para_ia`): as cinco
	# cidades do rival não pagam cada uma a varredura do catálogo inteiro.
	var prod := {}
	var opcoes_do_dono := _producao_para_ia(dono)
	for id_da_cidade in opcoes_do_dono.keys():
		var lista := []
		for op in opcoes_do_dono[id_da_cidade]:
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
		prod[int(id_da_cidade)] = lista

	var atual := pesquisa_atual(dono)

	var retrato := {
		"dono": dono,
		"largura": mapa.largura, "altura": mapa.altura,
		"grade": grade, "vizinhos": vizinhos,
		# Turno da partida e guerra em curso com este dono: as duas respostas são da dificuldade
		# da IA. Sem o turno, o plano lê 1 e a janela de tranquilidade da branda nunca vence,
		# então o rival brando fica em paz a partida inteira; sem a guerra, o brando que já está
		# em guerra não revida até a janela vencer, e fica de saco de pancada.
		"turno": turno,
		"guerra": em_guerra_com(dono),
		# Memória de distância em passos do plano da IA: a partida é dona dela, porque só a
		# topologia do mapa manda na resposta, e o plano devolve o que somou para a próxima
		# peça e para o próximo turno não pagarem a mesma busca.
		"passos_do_mapa": _passos_do_mapa,
		"unidades": us, "cidades": cs,
		"producao_disponivel": prod,
		"tecnologias": disponiveis(dono),
		# Tecnologias concluídas do dono, que é o que abre a melhoria. A lista acima é a das
		# que ainda podem ser escolhidas: são coisas diferentes, e a IA precisa das duas.
		"tecnologias_concluidas": tecnologias_concluidas(dono).duplicate(),
		# Tabela de melhorias com id, nome, tecnologia que exige, turnos, onde cabe e o que
		# soma. A IA escolhe a obra por estes campos: não lê o arquivo do jogo nem conhece a
		# regra de onde cabe, que continua numa versão só, a de MELHORIAS.pode_construir.
		"melhorias": catalogo_melhorias,
		"pesquisa_atual": atual,
		# Teto de unidades do dono, para a IA parar de pedir unidade que a regra vai recusar
		# e passar a pedir edifício. Zero significa sem teto.
		"teto_unidades": teto_de_unidades(dono),
		# Tratado em vigor com ESTE dono: a IA dele não planeja ataque, senão a ordem seria
		# recusada no motor. Com dois donos é o tratado de sempre.
		"tratado": _tem_tratado(dono),
		# Obras da corrida que ainda faltam a este dono, para a IA perseguir a vitória por
		# construção. Vazio no modo de tecnologias e no dono que já fechou a corrida: nos dois
		# casos a produção da IA segue exatamente o caminho de antes.
		"vitoria_obras": _obras_que_faltam(dono),
	}

	# O censo de distância até a cidade mais próxima entra pronto no retrato: o plano da IA usa o
	# que vier e só calcula quando o campo falta, que é o caso das ferramentas que montam a visão
	# à mão.
	retrato["mapa_de_cidades"] = _mapa_de_cidades_da_visao(retrato)
	return retrato


# Obras que fecham a corrida e que o dono ainda não ergueu, na ordem da corrida. A cidade que
# já tem a obra a tem no próprio `edificios`: obra é de cidade, e a vitória conta o conjunto do
# dono.
func _obras_que_faltam(dono: int) -> Array:
	var tem := {}
	for c in cidades:
		if int(c.dono) != dono:
			continue
		for id_bruto in _lista_de_strings(c.get("edificios", [])):
			tem[String(id_bruto)] = true
	var faltam := []
	if vitoria_por_construcao:
		for id_bruto in obras_da_corrida():
			var id := String(id_bruto)
			if not tem.has(id):
				faltam.append(id)
	# A Utopia não está na lista da corrida de ciência: ela é a peça final da cultura, e entra
	# aqui quando a partida está no modelo de influência. Oferecê-la desde o começo não antecipa
	# nada, porque ela só aparece na lista de construção de quem já é Dominante com todos os
	# rivais, e a IA escolhe entre as obras disponíveis da cidade.
	if VITORIA.modelo_ativo({"modelo": modelo_de_vitoria}) == VITORIA.MODELO_INFLUENCIA:
		var utopia := String(VITORIA.obra_da_utopia().get("id", ""))
		if utopia != "" and not tem.has(utopia):
			faltam.append(utopia)
	return faltam


# Todos os donos da IA jogam, na ordem dos donos. O plano de um não enxerga o do outro, e a
# ordem é fixa para a mesma semente dar a mesma partida. Com dois donos é a chamada única de
# sempre, com o mesmo evento e o mesmo texto.
func jogar_rival() -> Array:
	var aplicados := []
	for dono in range(DONO_RIVAL, numero_de_donos()):
		var da_vez := _jogar_ia(dono)
		for cmd in da_vez:
			aplicados.append(cmd)
	return aplicados


func _jogar_ia(dono: int) -> Array:
	# A IA devolve comandos; este método é o único que os aplica, e descarta o que for recusado.
	# Mover tem segunda passada: duas unidades do adversário podem querer passar uma pela outra, e a
	# que anda primeiro espera na casa da outra. Como o plano é um lote, a ordem entre os
	# movimentos não é intenção da IA: o que falhou por casa ocupada é tentado de novo depois de
	# o resto andar. O que continuar impossível é recusado e aparece na tela como antes.
	var aplicados := []
	var recusados := 0
	var movimentos_pendentes: Array = []
	var visao := visao_rival(dono)
	# O plano lê a dificuldade presa na partida: sem ela o módulo joga no normal, que é o mesmo
	# plano de antes da ressalva 6.
	for cmd in IA_RIVAL.planejar(visao, dificuldade_do_rival):
		if typeof(cmd) != TYPE_DICTIONARY:
			continue
		# O dono joga como ele mesmo: sem isso, produzir e mover caem na validação do jogador 0.
		var pedido: Dictionary = cmd.duplicate()
		pedido["jogador"] = dono
		var res: Dictionary = executar(pedido)
		if bool(res.get("ok", false)):
			aplicados.append(pedido)
		elif String(pedido.get("tipo", "")) == "mover":
			movimentos_pendentes.append(pedido)
		else:
			recusados += 1
	for pedido in movimentos_pendentes:
		# A segunda passada é o que faz a peça esperar em vez de virar recusa: o destino fica
		# agendado na rota e ela entra na casa assim que a peça da frente sair.
		pedido["aguardar"] = true
		if bool(executar(pedido).get("ok", false)):
			aplicados.append(pedido)
		else:
			recusados += 1
	var tipos := {}
	# A escolha de governo da IA entra depois do plano e fora da lista `aplicados`: ela não é uma
	# ordem do catálogo de ações do turno, e o passo do turno e o aviso continuam contando só o que
	# a IA planejou. O anúncio da adoção sai pelo _avisar de dentro do próprio comando.
	_adotar_escolhas_da_ia(dono)
	for cmd in aplicados:
		tipos[String(cmd.get("tipo", ""))] = int(tipos.get(String(cmd.get("tipo", "")), 0)) + 1
	# O passo entra na lista do turno antes de qualquer texto: é daqui que o HUD tira de quem
	# é a vez e o que aquele povo fez, sem o HUD ter de reinterpretar o plano da IA.
	passos_do_turno.append({
		"dono": int(dono), "acoes": tipos.duplicate(), "recusadas": recusados,
		"guerra": em_guerra_com(int(dono)),
	})
	if not aplicados.is_empty():
		var partes := PackedStringArray()
		for t in ["fundar", "produzir", "melhorar", "mover", "atacar", "pesquisar"]:
			if tipos.has(t):
				partes.append("%s %d" % [t, int(tipos[t])])
		# O dono 1 é "o rival" de sempre; os outros se apresentam pelo nome do povo, senão a
		# linha da tela não diria de quem foi a ordem em partida de seis. Povo que o jogador
		# ainda não encontrou não ganha nome nem aqui: o aviso diz que alguém agiu, não quem.
		var texto := "O rival agiu: " if dono == DONO_RIVAL else "%s agiu: " % rotulo_do_dono(dono)
		texto += ", ".join(partes) + "."
		if recusados > 0:
			# Visível de propósito: ordem recusada é sintoma de IA desalinhada com a regra.
			texto += " %d ordem(ns) recusada(s)." % recusados
		_avisar("rival", texto, int(dono))
	return aplicados


# ------------------------------------------------------------------ turno

func avancar_turno() -> Dictionary:
	# Um passo só: abre, deixa cada rival jogar e fecha. É o caminho da suíte, do portão 2 e
	# do autoteste, onde o turno precisa estar inteiro quando a chamada volta. A cena usa as
	# três partes em quadros separados para a janela não congelar entre donos; a divisão é só
	# de lugar, o que cada parte faz é o mesmo de antes.
	var abertura := abrir_turno()
	jogar_rival()
	return fechar_turno(abertura["avisos"], abertura["ataques"])


# ------------------------------------------------------------------ bárbaros (nota 84, seção 7)
# Os bárbaros não têm dono: nascem na névoa, saem do acampamento e atacam quem aparecer. A regra
# de nascimento é determinística por semente, turno e casa, então a mesma partida vê os mesmos
# acampamentos. O comportamento de mover e atacar fica na fatia de comportamento; aqui entra o
# mundo deles: acampamento, peça, névoa, teto e ritmo.

func _barbaros_do_turno() -> void:
	# Acampamento ocupado por tropa que não é bárbara: limpa e paga os 25 de ouro.
	_limpar_acampamentos()
	# Acampamento novo na névoa, sem recurso e fora de território, até o teto da névoa.
	var teto := BARBAROS.teto_de_acampamentos(_tiles_de_nevoa().size())
	if acampamentos.size() < teto:
		var chance := BARBAROS.chance_de_acampamento(barbaros_furiosos)
		for casa in _tiles_elegiveis_de_acampamento():
			if acampamentos.size() >= teto:
				break
			if _sorteio_barbaro(casa) < chance:
				_criar_acampamento(casa)
	# Peça nova por acampamento, no ritmo da fúria, se o acampamento não passou do teto de peças.
	var ritmo := BARBAROS.ritmo_de_unidade(barbaros_furiosos)
	for acampamento in acampamentos:
		if int(acampamento.get("turno_da_unidade", 0)) + ritmo > turno:
			continue
		if _unidades_do_acampamento(acampamento).size() >= BARBAROS.MAX_UNIDADES_POR_ACAMPAMENTO:
			continue
		_criar_barbaro_do_acampamento(acampamento)
	# Depois de nascer, a peça age no mesmo turno: ferida recua, sã caça e bate.
	_comportamento_barbaro()


func _limpar_acampamentos() -> void:
	var limpos := []
	var jogador_limpou := false
	for acampamento in acampamentos:
		var casa: Vector2i = acampamento.get("tile", Vector2i(-1, -1))
		for u in unidades:
			if u.tile != casa:
				continue
			var dono := int(u.get("dono", DONO_DA_VEZ))
			if dono == DONO_BARBARO:
				continue
			jogadores[dono].ouro = int(jogadores[dono].get("ouro", 0)) + BARBAROS.RECOMPENSA_ACAMPAMENTO
			if dono == DONO_DA_VEZ:
				jogador_limpou = true
			limpos.append(acampamento)
			break
	for acampamento in limpos:
		acampamentos.erase(acampamento)
	# Missão de cidade-estado: um acampamento destruído pelo jogador satisfaz toda missão de
	# acampamento em aberto, como no Civ V, onde cada estado pede a mesma queda e vê a mesma.
	if jogador_limpou:
		_concluir_missoes_de_acampamento()


func _criar_acampamento(casa: Vector2i) -> void:
	var id := _proximo_id
	_proximo_id += 1
	var acampamento := {"id": id, "tile": casa, "era": _era_dos_barbaros(), "turno_da_unidade": turno}
	acampamentos.append(acampamento)
	# O acampamento nasce já com a primeira peça; as seguintes respeitam o ritmo do turno.
	_criar_barbaro_do_acampamento(acampamento)


func _criar_barbaro_do_acampamento(acampamento: Dictionary) -> void:
	var era := String(acampamento.get("era", ""))
	var ficha: Dictionary = BARBAROS.tipo_da_era(era)
	if ficha.is_empty():
		return
	var centro: Vector2i = acampamento.get("tile", Vector2i(-1, -1))
	var livres := _tile_livre_proximo(centro, String(ficha.get("id", "")), DONO_BARBARO)
	if livres.is_empty():
		return
	var casa: Vector2i = livres[0]
	var id := _proximo_id
	_proximo_id += 1
	var movimentos := int(ficha.get("movimento", 2))
	unidades.append({
		"id": id, "dono": DONO_BARBARO, "tipo": String(ficha.get("id", "")),
		"tile": casa, "movimentos": movimentos, "movimentos_max": movimentos,
		"vida": COMBATE.VIDA_MAX, "forca": BARBAROS.forca_limitada(era, _forca_militar_mais_forte()),
		"alcance": int(ficha.get("alcance", 1)),
		"rota": [], "motivo_parada": "",
		"obra_id": "", "obra_turnos": 0, "obra_casa": Vector2i(-1, -1),
		"xp": 0, "xp_barbaro": 0, "promocoes": [],
	})
	acampamento["turno_da_unidade"] = turno


func _unidades_do_acampamento(acampamento: Dictionary) -> Array:
	var centro: Vector2i = acampamento.get("tile", Vector2i(-1, -1))
	var saida := []
	for u in unidades:
		if int(u.get("dono", DONO_DA_VEZ)) != DONO_BARBARO:
			continue
		if _distancia_hex(u.tile, centro) <= BARBAROS.RAIO_UNIDADES:
			saida.append(u)
	return saida


# Comportamento da peça bárbara (nota 84, seção 7): ferida recua para o acampamento; sã caça
# unidade ferida ou civil desprotegida e bate no que estiver ao alcance, seja qual for a ficha.
func _comportamento_barbaro() -> void:
	var ativos := []
	for u in unidades:
		if int(u.get("dono", DONO_DA_VEZ)) == DONO_BARBARO:
			ativos.append(u)
	var houve_combate := false
	for u in ativos:
		if not unidades.has(u):
			continue
		if int(u.get("vida", 0)) < COMBATE.VIDA_MAX:
			_recuar_para_o_acampamento(u)
			continue
		var alvo: Dictionary = _alvo_do_barbaro(u)
		if alvo.is_empty():
			continue
		var casa: Vector2i = alvo.get("tile", Vector2i(-1, -1))
		if _distancia_hex(u.tile, casa) <= int(u.get("alcance", 1)) and int(u.get("movimentos", 0)) > 0:
			_resolver_ataque(u, casa, true)
			houve_combate = true
		elif _alvo_fraco_do_barbaro(alvo):
			_aproximar_barbaro(u, casa)
	if houve_combate:
		_recalcular_visao()


# Alvo do bárbaro: a peça não bárbara de maior peso. Civil desprotegida vale mais, depois civil
# protegida e tropa ferida, e por último tropa sã. Empate decide por distância e, por fim, id menor.
func _alvo_do_barbaro(u: Dictionary) -> Dictionary:
	var melhor := {}
	var melhor_peso := -1
	var melhor_dist := 999999
	var melhor_id := 999999
	for outra in unidades:
		if int(outra.get("dono", DONO_DA_VEZ)) == DONO_BARBARO or int(outra.get("vida", 0)) <= 0:
			continue
		var peso := _peso_do_alvo_barbaro(outra)
		var d := _distancia_hex(u.tile, outra.tile)
		# Bárbaro não enxerga o mapa inteiro: presa fora do raio de caça não é alvo dele, e é isso
		# que mantém a busca de caminho no bairro do acampamento (13/12/2026: sem o filtro, cada
		# bárbaro fazia Dijkstra no mapa inteiro e o fechamento do turno custava 189 ms).
		if d > BARBAROS.ALCANCE_DE_CACA:
			continue
		var id := int(outra.get("id", -1))
		if peso > melhor_peso or (peso == melhor_peso and (d < melhor_dist or (d == melhor_dist and id < melhor_id))):
			melhor = outra
			melhor_peso = peso
			melhor_dist = d
			melhor_id = id
	return melhor


func _peso_do_alvo_barbaro(outra: Dictionary) -> int:
	if not unidade_e_de_combate(String(outra.get("tipo", ""))):
		return 3 if _civil_desprotegida(outra) else 2
	return 2 if int(outra.get("vida", 0)) < COMBATE.VIDA_MAX else 0


# Civil desprotegida: sem peça de combate do mesmo dono a até duas casas. É a presa preferida.
func _civil_desprotegida(civil: Dictionary) -> bool:
	var dono := int(civil.get("dono", DONO_DA_VEZ))
	for outra in unidades:
		if int(outra.get("dono", DONO_DA_VEZ)) != dono:
			continue
		if not unidade_e_de_combate(String(outra.get("tipo", ""))):
			continue
		if _distancia_hex(civil.tile, outra.tile) <= RAIO_PROTECAO_CIVIL:
			return false
	return true


# O bárbaro persegue a presa fraca (ferida ou civil); tropa sã só se defende, não se caça.
func _alvo_fraco_do_barbaro(alvo: Dictionary) -> bool:
	return not unidade_e_de_combate(String(alvo.get("tipo", ""))) or int(alvo.get("vida", 0)) < COMBATE.VIDA_MAX


# Recua para o acampamento mais próximo: é a regra do ferido, e a casa do acampamento aceita a
# peça como qualquer casa passável.
func _recuar_para_o_acampamento(u: Dictionary) -> void:
	var acampamento := _acampamento_de(u)
	if acampamento.is_empty():
		return
	_aproximar_barbaro(u, acampamento.get("tile", Vector2i(-1, -1)))


func _acampamento_de(u: Dictionary) -> Dictionary:
	var melhor := {}
	var melhor_dist := 999999
	for acampamento in acampamentos:
		var d := _distancia_hex(u.tile, acampamento.get("tile", Vector2i(-1, -1)))
		if d < melhor_dist:
			melhor = acampamento
			melhor_dist = d
	return melhor


# Anda para a casa usando a mesma rota e o mesmo custo das outras peças, sem atravessar dono nem
# entrar em casa ocupada: o bárbaro respeita o mapa e para encostado no alvo, não em cima dele.
func _aproximar_barbaro(u: Dictionary, destino: Vector2i) -> void:
	var alvo := destino
	if not passavel_pela_unidade(u, destino):
		alvo = _agua_mais_perto_de(u, destino)
		if alvo == Vector2i(-9999, -9999):
			return
	# Alcance de busca do bárbaro: quatro vezes o raio de caça, que cobre desvio por terreno caro
	# dentro do raio com folga e ainda deixa a busca pequena. Rota de jogador continua com
	# ALCANCE_DA_ROTA, que é sem teto de propósito.
	var rota: Array = _caminho(u.tile, alvo, BARBAROS.ALCANCE_DE_CACA * 4, u)
	if rota.is_empty():
		return
	u.rota = rota
	_andar_pela_rota(u)


# Casa de água mais perto da casa dada, para o navio bárbaro mirar a costa: ele ataca a terra de
# perto, mas só alcança o que encosta no mar. Casa sem água vizinha não tem como alcançar.
func _agua_mais_perto_de(u: Dictionary, destino: Vector2i) -> Vector2i:
	var melhor := Vector2i(-9999, -9999)
	var melhor_d := 999999
	for n in mapa.vizinhos(destino):
		if passavel_pela_unidade(u, n):
			var d := _distancia_hex(u.tile, n)
			if d < melhor_d:
				melhor = n
				melhor_d = d
	return melhor


## Casa sem visão do jogador: a névoa onde o acampamento pode nascer. Só o jogador tem névoa
## no modelo; os outros donos enxergam o retrato inteiro, como sempre.
func _tiles_de_nevoa() -> Array:
	var casas := []
	for y in range(mapa.altura):
		for x in range(mapa.largura):
			var casa := Vector2i(x, y)
			if mapa.existe(casa) and not visivel_do_jogador.has(casa):
				casas.append(casa)
	return casas


func _tiles_elegiveis_de_acampamento() -> Array:
	var casas := []
	for casa in _tiles_de_nevoa():
		if not mapa.passavel(casa):
			continue
		if mapa.tem_recurso(casa):
			continue
		if _casa_em_territorio(casa):
			continue
		casas.append(casa)
	return casas


func _casa_em_territorio(casa: Vector2i) -> bool:
	for c in cidades:
		if (c.get("tiles", []) as Array).has(casa):
			return true
	return false


## Sorteio 0..99 por semente, turno e casa: o mesmo mapa dá os mesmos acampamentos, sem estado
## global de aleatoriedade que a carga do save teria de reconstruir.
func _sorteio_barbaro(casa: Vector2i) -> int:
	var n := absi(semente * 1103515245 + turno * 12345 + casa.x * 73856093 + casa.y * 19349663)
	return n % 100


## Era do bárbaro: a era mais avançada que qualquer dono já alcançou, com a era antiga no chão.
## O acampamento guarda a era no nascimento e não troca quando o mundo avança.
func _era_dos_barbaros() -> String:
	var melhor := 0
	for dono in range(0, numero_de_donos()):
		for bruto_tech in pesquisa.get(dono, {}).get("concluidas", []):
			var era := String(tecnologias.get(String(bruto_tech), {}).get("era", ""))
			var indice := BARBAROS.ERAS.find(era)
			if indice > melhor:
				melhor = indice
	return BARBAROS.ERAS[melhor]


## Unidade militar mais forte já liberada por qualquer dono, para o teto de força do bárbaro.
func _forca_militar_mais_forte() -> int:
	var maior := 0
	for tipo in catalogo_unidades.keys():
		var dados: Dictionary = catalogo_unidades[tipo]
		if String(dados.get("classe", "")) == "civil":
			continue
		var forca := int(dados.get("forca", 0))
		if forca <= 0:
			continue
		var tech := String(tecnologia_da_unidade.get(tipo, ""))
		# Sem tecnologia exigida, a unidade está livre desde o começo.
		if tech == "":
			maior = maxi(maior, forca)
			continue
		for dono in range(0, numero_de_donos()):
			if tech in (pesquisa.get(dono, {}).get("concluidas", []) as Array):
				maior = maxi(maior, forca)
				break
	return maior


# Primeira parte do turno: tudo o que acontece antes de o rival jogar. Devolve as duas listas
# que atravessam o turno, os tipos de aviso e os ataques de cidade, porque a cena fatia o turno
# em quadros e precisa carregar as duas de uma parte para a outra.
func abrir_turno() -> Dictionary:
	var avisos := []
	# Passo a passo deste avanço, na ordem em que cada povo jogou: o HUD mostra um por um.
	passos_do_turno = []
	# Registro das cidades que bateram neste avanço, na ordem em que bateram: é a prova de que
	# a defesa da cidade aconteceu e de quanto ela tirou. Quem só quer jogar não precisa dele.
	var ataques: Array = []
	# O bloco dos donos começa com a memória do rendimento das casas vazia: o que ela guarda só
	# vale lá dentro, onde nem a melhoria nem o mapa mudam. Quem a esvazia de novo é o fim do
	# bloco, antes da obra do turno.
	_casas_do_bloco.clear()
	_extras_do_bloco.clear()
	_memoria_das_casas_acesa = true
	for j in jogadores:
		var dono := int(j.id)
		# A cidade do dono bate no começo do turno dele, antes de ouro, comida e produção: quem
		# está encostado na cidade inimiga apanha já na abertura, não no fim do turno.
		_defender_cidades(dono, avisos, ataques)
		# A era dourada anda no começo do turno do dono e antes do rendimento: a que começa agora já
		# vale neste turno, e a que acabou não vale mais.
		_avancar_dourada(dono, avisos)
		var r := rendimento(dono)
		# Manutenção entra antes de o ouro somar: o que não cabe vira dívida, o saldo nunca
		# fica negativo e o painel mostra o motivo em vez de só pintar o número de vermelho.
		var manutencao := manutencao_do_dono(dono)
		j.ouro = maxi(0, int(j.ouro) + int(r.ouro) - manutencao)
		if manutencao > int(r.ouro):
			_avisar("ouro", "Manutenção de %d não cabe no ouro de %s: a produção caiu pela metade e as unidades não curam." % [manutencao, String(j.nome)], dono)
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
				_avisar_em("crescimento", "%s cresceu para %d." % [c.nome, pop + 1],
					_casa_da_cidade(c), dono)
				avisos.append("crescimento")

		# A produção entra depois do crescimento: o turno já conta a população nova.
		for c in cidades:
			if int(c.dono) != dono:
				continue
			_produzir_cidade(c, avisos)

		# Grandes pessoas fecham a parte do dono: os pontos do turno saem dos prédios e das
		# maravilhas que já estão de pé, e quem nasce neste turno entra na mão na hora.
		_somar_pontos_de_pessoas(dono, _pontos_de_grandes_do_dono(dono), avisos)

		var p: Dictionary = pesquisa[dono]
		# Só acumula quem escolheu. Sem escolha o turno passa e a ciência não vira pesquisa:
		# é essa diferença que faz a escolha da tecnologia valer alguma coisa.
		if String(p.get("atual", "")) != "":
			p.acumulado = int(p.acumulado) + int(r.ciencia)
			var guarda := 0
			while guarda < 32:
				guarda += 1
				var atual := String(p.get("atual", ""))
				if atual == "" or not tecnologias.has(atual):
					break
				var custo := custo_pesquisa(atual, dono)
				if int(p.acumulado) < custo:
					break
				p.acumulado = int(p.acumulado) - custo
				p.concluidas.append(atual)
				_avisar("tecnologia", "%s concluiu a pesquisa de %s." % [j.nome, tecnologias[atual].nome], dono)
				avisos.append("tecnologia")
				# Fim de era: a última tecnologia da era fecha o bloco e entra como notícia
				# própria. O gancho mora aqui porque é aqui que a lista de concluídas ganha o
				# item, e o aviso sai uma vez: a checagem é sobre a era da tecnologia que
				# acabou de entrar, não sobre todas as eras conhecidas.
				var era_fechada := era_fechada_por(dono, atual)
				if era_fechada != "":
					_avisar("era", "%s entrou na era %s." % [j.nome,
						TECNOLOGIAS.nome_da_era(era_fechada)], dono)
					if not avisos.has("era"):
						avisos.append("era")
				# A escolha acaba junto com a tecnologia. A próxima é do jogador, pela ordem
				# "pesquisar"; o adversário escolhe a dele no plano dele, no fim deste mesmo turno.
				# O acumulado volta a zero porque a sobra era da tecnologia que terminou, e o nó
				# sai do mapa de progresso: tecnologia concluída não guarda sobra nenhuma.
				p.atual = ""
				p.acumulado = 0
				if p.get("progresso") is Dictionary:
					var guardado: Dictionary = p["progresso"]
					guardado.erase(atual)

	# A dívida é do dono e não muda dentro deste laço: só vida e movimentos mudam aqui, e a
	# dívida é manutenção (tipo e edifício da unidade) contra renda do território, que não lê
	# nenhum dos dois. Guardar por dono troca uma varredura de cidades e unidades por peça por
	# uma por dono, e a fatia era 30.735 ms de 86.392 ms num turno de 44x30 com seis povos.
	var dividas := {}
	for u in unidades:
		var dono_da_peca := int(u.dono)
		# Bárbaro não cura nem tem dívida: a peça de dono -1 fica fora da conta e só o
		# movimento volta, como manda a nota 84, seção 7. A guarnição da cidade-estado
		# (dono -2) segue a mesma regra: não há império para cobrar manutenção nem para
		# fechar a vida dela, e a guarnição parada não precisa de movimento.
		if dono_da_peca == DONO_BARBARO or dono_da_peca == DONO_CIDADE_ESTADO:
			u.movimentos = _movimento_do_turno(u)
			continue
		if not dividas.has(dono_da_peca):
			dividas[dono_da_peca] = divida_do_dono(dono_da_peca)
		# Em dívida a tropa não cura; o movimento volta de qualquer jeito, senão o turno
		# fica travado e o jogador não tem como sair da dívida.
		if int(dividas[dono_da_peca]) == 0:
			u.vida = mini(int(COMBATE.VIDA_MAX), int(u.vida) + CURA_POR_TURNO)
		u.movimentos = _movimento_do_turno(u)

	# Obra de melhoria anda antes das posturas: quem terminou a casa no turno já rende na conta
	# da cidade do turno seguinte, e quem saiu da casa perde o trabalho aqui, com aviso.
	# A memória do rendimento morre aqui: a obra muda a melhoria de uma casa, e daqui para a
	# frente a conta é sempre a do estado atual.
	_casas_do_bloco.clear()
	_extras_do_bloco.clear()
	_memoria_das_casas_acesa = false
	_obra_do_turno(avisos)

	# Posturas antes das rotas: quem dorme acorda com inimigo a duas casas, e quem explora
	# recebe a rota do turno. A rota que o jogador deu à mão manda: explorar não rouba ordem.
	_posturas_do_turno()

	# Rota agendada anda agora, com o movimento do turno já na mão e antes de o adversário jogar: o
	# adversário decide olhando a peça na casa nova, e não na casa velha. Sem esta chamada a ordem de
	# destino longe morria no primeiro turno e o jogador tinha de repetir o clique todo turno.
	_continuar_rotas()
	return {"avisos": avisos, "ataques": ataques}


# Um dono só da IA, na mesma ordem de antes: é o pedaço que a cena pode separar por quadro.
func jogar_rival_de(dono: int) -> Array:
	return _jogar_ia(int(dono))


# Última parte do turno: o que acontece depois de todos os rivais jogarem, incluindo o
# fechamento da conta, a visão nova e o retorno que a cena e o autoteste leem.
func fechar_turno(avisos: Array, ataques: Array) -> Dictionary:
	# Paz entre os outros povos: quem não troca golpe há seis turnos senta para conversar. A
	# regra é da simulação, não do aviso: sem ela, "fizeram as pazes" nunca aconteceria.
	_paz_dos_outros()

	# Promessa vencida fecha no fim do turno: cumprida vira crédito, quebrada vira trava. Cada
	# dono da IA tem a relação e as promessas dele, e quem responde pela frase é o líder dele.
	for i in range(DONO_RIVAL, numero_de_donos()):
		var da_vez := relacao_com(i)
		if da_vez.is_empty():
			continue
		for texto_promessa in DIPLOMACIA.fechar_promessas(da_vez, lideres.get(lider_do_dono(i), {}), turno):
			_avisar("diplomacia", String(texto_promessa), DONO_DA_VEZ)
			if not avisos.has("diplomacia"):
				avisos.append("diplomacia")

	var fim := estado_partida()
	if String(fim.fase) != "jogando" and not avisos.has("fim"):
		_avisar("fim", String(fim.motivo))
		avisos.append("fim")

	turno += 1
	# Cidades-estado: decaimento de influência, unidade grátis do militarista e missão de recurso.
	# Vem depois de virar o turno para a conta de 20/15 turnos contar do vínculo, não do fim dele.
	_cidades_estado_do_turno()
	# Visão de novo no fim do turno: peça que morreu, cidade que caiu e fronteira que cresceu
	# mudaram o que o jogador enxerga. É aqui também que o povo que apareceu no campo de visão
	# se apresenta pela primeira vez.
	_recalcular_visao()
	# Bárbaros: a névoa de agora decide onde nasce acampamento, e a vez deles é depois de todo
	# mundo. A ficha do jogador fecha a roda em seguida.
	_barbaros_do_turno()
	# O jogador fecha a roda: a ficha dele é a última da sequência, e o que ele fez no turno
	# fica registrado como o dos outros. Sem ordem nova: guerra não troca a vez de ninguém.
	passos_do_turno.append({"dono": DONO_DA_VEZ, "acoes": {}, "recusadas": 0, "guerra": false})
	return {"ok": true, "motivo": "", "eventos": avisos, "fase": String(fim.fase),
		"ataques_de_cidade": ataques, "passos": passos_do_turno.duplicate(true)}


# Ataque da cidade do dono, no começo do turno dele. Fórmula do dano, que é a defesa que a
# cidade já tem: COMBATE.defesa_de_cidade(população), que é 6 mais a população, mais a soma do
# campo `defesa` dos edifícios erguidos nela (muralha 3, quartel 2), e o bônus só conta para a
# cidade que se defende. Com população 1 a cidade bate 7; com população 1 e muralha, 10; com
# muralha e quartel, 12. Uma vez por turno, num alvo só: o de menor vida entre as unidades
# inimigas encostadas nela, com empate desempatado pelo menor id para a mesma semente dar sempre
# o mesmo alvo. Unidade zerada sai do mapa.
# Regra de 10/12/2026: quem não tem Muralha nem unidade de combate na própria casa não se defende,
# então não atira e não entra na lista de ataques do turno. Sem esta guarda, cidade nua batia com
# a defesa de população e o Quartel virava muralha de graça.
func _defender_cidades(dono: int, avisos: Array, ataques: Array) -> void:
	for c in cidades:
		if int(c.dono) != dono:
			continue
		if not cidade_se_defende(int(c.id)):
			continue
		var encostadas := {}
		for casa_bruta in mapa.vizinhos(c.tile):
			encostadas[casa_bruta] = true
		var alvo := {}
		for u in unidades:
			if int(u.dono) == dono or int(u.vida) <= 0:
				continue
			if not encostadas.has(u.tile):
				continue
			if alvo.is_empty():
				alvo = u
				continue
			var vida := int(u.vida)
			var vida_do_alvo := int(alvo.vida)
			if vida < vida_do_alvo or (vida == vida_do_alvo and int(u.id) < int(alvo.id)):
				alvo = u
		if alvo.is_empty():
			continue
		var dano := defesa_da_cidade(int(c.id))
		alvo.vida = maxi(0, int(alvo.vida) - dano)
		var derrubou := int(alvo.vida) <= 0
		ataques.append({
			"cidade": int(c.id), "nome": String(c.nome), "alvo": int(alvo.id),
			"tipo_alvo": String(alvo.tipo), "dano": dano, "vida": int(alvo.vida),
			"derrubou": derrubou,
		})
		if derrubou:
			_avisar_em("combate", "%s derrubou um %s com %d de dano." % [
				String(c.nome), String(alvo.tipo), dano], _casa_da_cidade(c),
				int(c.dono), int(alvo.dono))
			unidades.erase(alvo)
		else:
			_avisar_em("combate", "%s acertou um %s: %d de dano, restam %d de vida." % [
				String(c.nome), String(alvo.tipo), dano, int(alvo.vida)], _casa_da_cidade(c),
				int(c.dono), int(alvo.dono))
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


# Motivo para arquivo antigo que guardou a cidade travada sem dizer por quê. Refaz a mesma conta
# de _produzir_cidade, primeiro o teto e depois a casa livre, sobre as cidades e unidades que
# acabaram de ser carregadas; se o arquivo traz o motivo, ele manda, porque a cidade pode ter
# sido travada por um motivo que já não é o de agora e o jogador ainda não viu o aviso novo.
func _motivo_da_travada_inferido(c: Dictionary) -> String:
	if not bool(c.get("travada", false)):
		return ""
	var item_id := String(c.get("fila", ""))
	var dono := int(c.get("dono", DONO_DA_VEZ))
	var item := _item_do_catalogo(item_id, dono)
	if item.is_empty() or String(item.get("tipo", "")) != "unidade":
		return ""
	if int(c.get("progresso", 0)) < int(item.get("custo", 0)):
		return ""
	if _bateu_no_teto(dono):
		return "teto"
	if _tile_livre_proximo(c.get("tile", Vector2i(-1, -1)), item_id, dono).is_empty():
		return "espaco"
	return ""


func _produzir_cidade(c: Dictionary, avisos: Array) -> void:
	# Acumula a produção do turno na cidade e entrega o item quando o custo fecha.
	var item_id := String(c.get("fila", ""))
	if item_id == "":
		return
	var item := _item_do_catalogo(item_id, int(c.dono))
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
				_avisar_em("cidade", "Teto de unidades em %s: %d de %d. Cresça a cidade ou gaste a tropa." % [
					nome, unidades_do_dono(int(c.dono)), teto_de_unidades(int(c.dono))],
					_casa_da_cidade(c), int(c.dono))
				avisos.append("teto")
			return
		var livres := _tile_livre_proximo(c.tile, item_id, int(c.dono))
		if livres.is_empty():
			# Unidade pronta sem tile livre: segura o progresso no custo e avisa uma vez só.
			c.progresso = custo
			if not bool(c.get("travada", false)):
				c.travada = true
				c.motivo_travada = "espaco"
				_avisar_em("cidade", "Sem espaço para a unidade de %s." % nome,
					_casa_da_cidade(c), int(c.dono))
				avisos.append("sem espaco")
			return
		var destino: Vector2i = livres[0]
		# O movimento vem do catálogo: cavaleiro e trirreme andam 4, o trabalhador anda 3.
		var passos: int = int(catalogo_unidades.get(item_id, {}).get("movimento", MOVIMENTOS_PADRAO))
		# A busca acima já devolve casa que aceita a peça. A guarda cobre a corrida em que a casa
		# foi tomada entre a busca e a criação: a unidade não nasce em cima da mesma família e o
		# progresso fica no custo, como no tile sem espaço.
		if _criar_unidade(int(c.dono), item_id, destino, passos) < 0:
			c.progresso = custo
			if not bool(c.get("travada", false)):
				c.travada = true
				c.motivo_travada = "espaco"
				_avisar_em("cidade", "Sem espaço para a unidade de %s." % nome,
					_casa_da_cidade(c), int(c.dono))
				avisos.append("sem espaco")
			return
		_avisar_em("cidade", "Unidade pronta em %s." % nome, _casa_da_cidade(c), int(c.dono))
	elif String(item.tipo) == "maravilha":
		# A corrida da maravilha é resolvida aqui, no turno em que a conta fecha: quem chega
		# primeiro ergue, e quem já tinha o item na fila perde a obra e o progresso. Sem este
		# teste, dois donos ergueriam a mesma obra única, que é o que a lista do mundo impede.
		var dona := MARAVILHAS.dono_da_maravilha(maravilhas, item_id)
		if dona >= 0:
			c.fila = ""
			c.progresso = 0
			c.travada = false
			_avisar_em("maravilha", "Outro povo ergueu %s antes: %s perdeu a obra e a produção." % [
				String(item.nome), nome], _casa_da_cidade(c), int(c.dono), int(c.id), true)
			return
		maravilhas.append(MARAVILHAS.entrada_nova(item_id, int(c.dono), int(c.id), turno))
		_avisar_em("maravilha", "Maravilha concluída em %s: %s (%s). Legado +%d." % [
			nome, String(item.nome), MARAVILHAS.texto_da_renda(catalogo_maravilhas, item_id),
			MARAVILHAS.pontos_de_legado(catalogo_maravilhas, item_id)], _casa_da_cidade(c),
			int(c.dono), int(c.id), true)
	else:
		var lista: Array = c.get("edificios", [])
		lista.append(item_id)
		c.edificios = lista
		_avisar_em("edificio", "Edifício concluído em %s." % nome, _casa_da_cidade(c),
			int(c.dono))

	c.fila = ""
	c.progresso = 0
	c.travada = false


func _tile_livre_proximo(origem: Vector2i, tipo := "", dono := DONO_DA_VEZ) -> Array:
	# Busca em largura por um tile que a unidade alcança e que aceita a peça. Devolve [destino]
	# ou []. O tipo importa porque a casa de nascimento segue o domínio do movimento: unidade
	# naval nasce na água encostada na cidade, e não em cima do campo, que é onde a busca de terra
	# largava o trirreme. Importa também pela família: casa com peça da mesma família não serve,
	# e casa com peça da outra família serve, que é a regra da casa.
	var amostra := {"tipo": tipo, "dono": dono}
	var fila := [origem]
	var vistos := {origem: true}
	while not fila.is_empty():
		var atual: Vector2i = fila.pop_front()
		if passavel_pela_unidade(amostra, atual) and cabe_na_casa(amostra, atual):
			return [atual]
		for n in mapa.vizinhos(atual):
			if vistos.has(n) or not passavel_pela_unidade(amostra, n):
				continue
			vistos[n] = true
			fila.append(n)
	return []


# `dono` é quem age, `alvo` é quem sofre e `capital` marca a cidade que era a capital de um
# povo. Os três entram no evento porque o filtro de notificação (scripts/sim/eventos.gd)
# precisa saber de quem é o fato: sem isso o boletim do rival voltava a passar, que é
# exatamente o que o dono mandou calar em 05/12/2026.
func _avisar(tipo: String, texto: String, dono := -1, alvo := -1, capital := false,
		casa := Vector2i(-1, -1)) -> void:
	var e := {"turno": turno, "tipo": tipo, "texto": texto, "dono": int(dono), "alvo": int(alvo)}
	if capital:
		e["capital"] = true
	if casa.x >= 0 and casa.y >= 0:
		# Duas chaves inteiras, e não um Vector2i: o evento é gravado junto do estado e volta pelo
		# mesmo caminho, e inteiro atravessa o formato sem depender de conversão de tipo. A casa é
		# o que deixa o aviso clicável no HUD (ressalva 7 do dono), que leva a câmera até o lugar.
		e["casa_x"] = int(casa.x)
		e["casa_y"] = int(casa.y)
	eventos.append(e)


# Aviso que já sabe onde aconteceu: mesma função de cima, com a casa na frente, para as chamadas
# que têm o lugar na mão não escreverem três valores padrão no meio da frase.
func _avisar_em(tipo: String, texto: String, casa: Vector2i, dono := -1, alvo := -1,
		capital := false) -> void:
	_avisar(tipo, texto, dono, alvo, capital, casa)


# A casa da cidade como Vector2i: o dicionário já guarda o tile assim, e esta função só nomeia a
# leitura para a chamada do aviso não parecer um cast perdido.
func _casa_da_cidade(c: Dictionary) -> Vector2i:
	return c.get("tile", Vector2i(-1, -1))


# Combate em que nem o atacante nem o alvo são jogador: é o bárbaro batendo na cidade-estado,
# que desde a fatia C8 acontece de verdade no mapa. Esse cartão não é de ninguém, então ele
# vai para o jogador só quando a briga cai no que ele enxerga; fora da visão o fato passa sem
# aviso, em vez de sair sem dono nem alvo, que era o defeito pego pela suíte de eventos em
# 13/12/2026. Devolve se o aviso saiu, para quem precisar contar o cartão.
func _avisar_combate(texto: String, dono: int, alvo: int, casa: Vector2i) -> bool:
	if dono < 0 and alvo < 0:
		if not visivel_para(DONO_DA_VEZ, casa):
			return false
		dono = DONO_DA_VEZ
	_avisar("combate", texto, dono, alvo, false, casa)
	return true


# ------------------------------------------------------------------ avisos do mundo


# Id da capital do povo, ou -1 quando ele ainda não fundou cidade.
func capital_do_dono(dono: int) -> int:
	for c in cidades:
		if int(c.dono) == int(dono) and bool(c.get("capital", false)):
			return int(c.id)
	return -1


# Todo povo que tem cidade tem uma capital: a primeira cidade da lista, que é a primeira que
# ele fundou, ou a mais antiga quando o arquivo não guardava a marca. Capital tomada passa o
# posto adiante, senão "capital dominada" só poderia acontecer uma vez por povo na partida.
func _garantir_capitais() -> void:
	var donos := {}
	for c in cidades:
		donos[int(c.dono)] = true
	for dono in donos.keys():
		if capital_do_dono(int(dono)) >= 0:
			continue
		for c in cidades:
			if int(c.dono) == int(dono):
				c["capital"] = true
				break


# Eliminado é quem perdeu a última cidade e a última peça. Só é conferido depois de uma
# captura, que é a única forma de perder a última cidade, e por isso povo que ainda não
# fundou nada no primeiro turno não é eliminado por engano.
func _talvez_eliminar(dono: int) -> void:
	var d := int(dono)
	if d < 0 or eliminados.has(d):
		return
	for c in cidades:
		if int(c.dono) == d:
			return
	for u in unidades:
		if int(u.dono) == d:
			return
	eliminados.append(d)
	var texto := "Um povo que você ainda não encontrou foi eliminado do mapa."
	if conhece(d):
		texto = "%s foi eliminado do mapa." % nome_do_dono(d)
	_avisar("eliminacao", texto, d)


func _chave_da_guerra(um: int, outro: int) -> String:
	return "%d:%d" % [mini(um, outro), maxi(um, outro)]


# Nome de povo que o jogador ainda não encontrou não aparece: o aviso do mundo diz que dois
# povos brigaram, não quem, que é a mesma regra do primeiro contato.
func _texto_da_guerra(atacante: int, alvo: int) -> String:
	if conhece(atacante) and conhece(alvo):
		return "%s declarou guerra a %s." % [nome_do_dono(atacante), nome_do_dono(alvo)]
	if conhece(atacante):
		return "%s declarou guerra a um povo que você ainda não encontrou." % nome_do_dono(atacante)
	if conhece(alvo):
		return "Um povo que você ainda não encontrou declarou guerra a %s." % nome_do_dono(alvo)
	return "Dois povos que você ainda não encontrou entraram em guerra."


func _texto_da_paz(um: int, outro: int) -> String:
	if conhece(um) and conhece(outro):
		return "%s e %s fizeram as pazes." % [nome_do_dono(um), nome_do_dono(outro)]
	return "Dois povos que você ainda não encontrou fizeram as pazes."


# Guerra entre os outros que não troca golpe há seis turnos vira paz. Roda depois do turno
# da IA, para o golpe deste turno contar antes de o prazo ser medido.
func _paz_dos_outros() -> void:
	for chave in guerras_dos_outros.keys():
		var par: Dictionary = guerras_dos_outros[chave]
		if turno - int(par.get("ultimo_golpe", turno)) < PAZ_DOS_OUTROS_APOS:
			continue
		guerras_dos_outros.erase(chave)
		var partes := String(chave).split(":")
		if partes.size() != 2:
			continue
		_avisar("paz", _texto_da_paz(int(partes[0]), int(partes[1])), int(partes[0]), int(partes[1]))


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
			"desconto_por_requisito": clampi(int(item.get("desconto_por_requisito", 0)), 0, 100),
			"desbloqueia": item.get("desbloqueia", []),
		}
		tecnologias[t.id] = t
	return not tecnologias.is_empty()


func _carregar_catalogos() -> bool:
	var ok_tecnologias := _carregar_tecnologias()
	var ok_unidades := _carregar_unidades()
	var ok_lideres := _carregar_lideres()
	# Povos antes de exclusivas: o arquivo de exclusivas nomeia a NAÇÃO, e é o catálogo de
	# povos que sabe traduzir esse nome para o id da nação.
	var ok_povos := _carregar_povos()
	var ok_exclusivas := _carregar_exclusivas()
	var ok_edificios := _carregar_edificios()
	# Melhoria de terreno é catálogo opcional, como povos.json: projeto sem o arquivo continua
	# abrindo, e só a ordem de erguer melhoria é recusada, porque sem dado não há obra.
	_carregar_melhorias()
	# Maravilha também é catálogo opcional, e pela mesma razão da melhoria: projeto sem o arquivo
	# abre e joga, só não oferece obra única nenhuma na fila.
	catalogo_maravilhas = MARAVILHAS.carregar()
	_montar_tecnologia_das_unidades()
	return ok_tecnologias and ok_unidades and ok_lideres and ok_povos and ok_exclusivas and ok_edificios


func _carregar_melhorias() -> void:
	if not catalogo_melhorias.is_empty():
		return
	catalogo_melhorias = MELHORIAS.carregar()


func _montar_tecnologia_das_unidades() -> void:
	# O dado já dizia qual tecnologia libera qual unidade: a lista "desbloqueia" da tecnologia.
	# Até agora só o edifício lia isso, porque o edifício carrega o próprio requer_tecnologia.
	# Ler a mesma lista para a unidade é o que impede o mosqueteiro de nascer no turno 1, e é o
	# que mantém uma fonte de verdade só. Depois das listas, a exclusiva herda a da base.
	tecnologia_da_unidade.clear()
	for chave in tecnologias.keys():
		var tech: Dictionary = tecnologias[chave]
		for alvo_bruto in tech.get("desbloqueia", []):
			var alvo := String(alvo_bruto)
			if not catalogo_unidades.has(alvo):
				continue
			if tecnologia_da_unidade.has(alvo):
				continue
			tecnologia_da_unidade[alvo] = String(tech.id)
	for chave in catalogo_unidades.keys():
		var u: Dictionary = catalogo_unidades[chave]
		if tecnologia_da_unidade.has(String(u.id)):
			continue
		var base := String(u.get("substitui", ""))
		if base != "" and tecnologia_da_unidade.has(base):
			tecnologia_da_unidade[String(u.id)] = String(tecnologia_da_unidade[base])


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
		var u := _unidade_do_item(item)
		catalogo_unidades[u.id] = u
	return not catalogo_unidades.is_empty()


# A unidade exclusiva entra no MESMO catálogo da base: assim o item da fila, a ficha da
# unidade, o combate e o arquivo salvo não precisam saber que ela é exclusiva. O que muda é
# só a lista de produção, que troca a base pela exclusiva do povo do dono.
func _carregar_exclusivas() -> bool:
	if not exclusivas_por_povo.is_empty():
		return true
	if catalogo_unidades.is_empty() and not _carregar_unidades():
		return false
	var bruto := FileAccess.get_file_as_string(ARQUIVO_UNIDADES_EXCLUSIVAS)
	if bruto == "":
		push_error("não consegui ler " + ARQUIVO_UNIDADES_EXCLUSIVAS)
		return false
	var lista = JSON.parse_string(bruto)
	if lista == null or not (lista is Array):
		push_error("json inválido em " + ARQUIVO_UNIDADES_EXCLUSIVAS)
		return false
	for item in lista:
		var u := _unidade_do_item(item)
		# A dona da unidade exclusiva é a NAÇÃO. O campo `povo` do arquivo antigo guardava id
		# de LÍDER, e continua sendo lido como reserva: o projeto que ainda não reindexou o
		# arquivo abre com o povo que o líder governa, em vez de não abrir.
		var nacao := povo_do_dado(String(item.get("nacao", "")))
		if nacao == "":
			nacao = povo_do_dado(String(item.get("povo", "")))
		var base := String(item.get("substitui", ""))
		u["exclusiva_de"] = nacao
		u["substitui"] = base
		catalogo_unidades[u.id] = u
		if nacao == "":
			continue
		if not exclusivas_por_povo.has(nacao):
			exclusivas_por_povo[nacao] = {}
		exclusivas_por_povo[nacao][base] = String(u.id)
		# O catálogo de povos é quem responde "qual é a exclusiva desta nação" para a tela.
		if povos.has(nacao):
			povos[nacao]["exclusiva"] = String(u.id)
			povos[nacao]["substitui"] = base
	return not exclusivas_por_povo.is_empty()


# Promoções que vieram do arquivo, filtradas pelo catálogo: id que esta versão não conhece é
# descartado em vez de virar chave solta dentro da unidade.
func _promocoes_do_arquivo(lista) -> Array:
	var saida: Array = []
	if not (lista is Array):
		return saida
	for bruto in lista:
		var id := String(bruto)
		if PROMOCOES.existe(id) and not saida.has(id):
			saida.append(id)
	return saida


func _unidade_do_item(item) -> Dictionary:
	return {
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
		# Unidade naval só sai de cidade com água vizinha. O campo vem do dado e é a
		# única coisa que separa trirreme de guerreiro na hora de enfileirar.
		"precisa_costa": bool(item.get("precisa_costa", false)),
	}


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
			# Nação do líder. Ausente no dado antigo, e aí o povo do líder é ele mesmo: é
			# essa linha que faz um lideres.json sem o campo continuar valendo um líder por
			# partida, do jeito que era antes de o povo virar dado separado.
			"povo": String(item.get("povo", "")),
			# Gênero do personagem, para a tela falar dele em terceira pessoa sem errar:
			# "opinião dela sobre você" na Rainha Vitória e "dele" no Kennedy. O id não
			# serve de pista (`senhora_das_estradas` é o Jefferson), então é dado, e o
			# padrão "m" mantém o arquivo antigo abrindo com o texto que ele já tinha.
			"genero": "f" if String(item.get("genero", "m")).to_lower().begins_with("f") else "m",
		}
		# Os campos visuais ficam no perfil do líder porque é a tela de identidade que os
		# desenha, e ela lê daqui em vez de recortar o json outra vez.
		for chave in ["cor", "papel_cor", "emblema", "adorno", "silhueta"]:
			if item.has(chave):
				l[chave] = String(item[chave])
		if String(l["povo"]) == "":
			l["povo"] = String(l["id"])
		lideres[l.id] = l
	return not lideres.is_empty()


# Catálogo de nações, uma por povo do arquivo de povos. Sem o arquivo, nasce um povo por líder
# e o id do povo é o id do líder: é o projeto antigo abrindo com o mesmo comportamento de
# antes, com a diferença de que agora o povo tem nome de nação e lista de líderes de um.
func _carregar_povos() -> bool:
	if not povos.is_empty():
		return true
	if lideres.is_empty() and not _carregar_lideres():
		return false
	var bruto := FileAccess.get_file_as_string(ARQUIVO_POVOS)
	var lista = null
	if bruto != "":
		var lido = JSON.parse_string(bruto)
		if lido is Array:
			lista = lido
	if lista == null:
		for id_bruto in lideres.keys():
			var l: Dictionary = lideres[id_bruto]
			var sozinho := String(id_bruto)
			povos[sozinho] = {
				"id": sozinho,
				"nome": String(l.get("nome", "")),
				"cor": String(l.get("cor", "")),
				"papel_cor": String(l.get("papel_cor", "texto")),
				"emblema": String(l.get("emblema", "")),
				"resumo": "",
				"cidades": [],
				"exclusiva": "",
				"substitui": "",
				"lideres": [sozinho],
			}
		return not povos.is_empty()
	for item in lista:
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var id := String(item.get("id", ""))
		if id == "":
			continue
		var meus := _lideres_da_nacao_no_dado(id)
		# Nomes das cidades do povo, na ordem do arquivo: é a lista que dá nome a cada cidade
		# fundada, então o primeiro nome é o da capital e nenhum povo usa nome de outro.
		var nomes_de_cidade: Array = []
		var brutos: Variant = item.get("cidades", [])
		if typeof(brutos) == TYPE_ARRAY:
			for nome_bruto in brutos:
				var nome_de_cidade := String(nome_bruto).strip_edges()
				if nome_de_cidade != "":
					nomes_de_cidade.append(nome_de_cidade)
		povos[id] = {
			"id": id,
			"nome": String(item.get("nome", id)),
			"cor": String(item.get("cor", "")),
			"papel_cor": String(item.get("papel_cor", "marca")),
			"emblema": String(item.get("emblema", "")),
			"resumo": String(item.get("resumo", "")),
			"cidades": nomes_de_cidade,
			# A exclusiva é preenchida por _carregar_exclusivas, que é quem lê o arquivo
			# delas; aqui só fica a promessa do arquivo de povos, que serve de reserva.
			"exclusiva": String(item.get("unidade_exclusiva", "")),
			"substitui": "",
			"lideres": meus,
		}
	return not povos.is_empty()


# Líderes de uma nação na ordem do arquivo de líderes. A ordem importa: o primeiro é o líder
# padrão da nação, o que a partida usa quando ninguém escolheu um nome.
func _lideres_da_nacao_no_dado(id_da_nacao: String) -> Array:
	var meus := []
	for id_bruto in lideres.keys():
		if String(lideres[id_bruto].get("povo", "")) == id_da_nacao:
			meus.append(String(id_bruto))
	if meus.is_empty() and lideres.has(id_da_nacao):
		# Dado antigo, sem o campo `povo` no líder: o líder é o povo.
		meus.append(id_da_nacao)
	return meus


# Minúsculas, sem acento e com um underscore no lugar do que não é letra ou número. Serve para
# a tela poder mandar "Estados Unidos" ou "estados-unidos" e cair na mesma nação.
static func _slug(texto: String) -> String:
	var acentos := {
		"á": "a", "à": "a", "ã": "a", "â": "a", "ä": "a", "é": "e", "ê": "e", "è": "e",
		"í": "i", "ì": "i", "î": "i", "ó": "o", "ô": "o", "õ": "o", "ò": "o", "ö": "o",
		"ú": "u", "ù": "u", "û": "u", "ü": "u", "ç": "c", "ñ": "n",
	}
	var saida := ""
	var minusculo := texto.to_lower()
	for i in minusculo.length():
		var c := minusculo.substr(i, 1)
		if acentos.has(c):
			saida += String(acentos[c])
		elif (c >= "a" and c <= "z") or (c >= "0" and c <= "9"):
			saida += c
		else:
			saida += "_"
	while saida.find("__") != -1:
		saida = saida.replace("__", "_")
	while saida.begins_with("_"):
		saida = saida.substr(1)
	while saida.ends_with("_"):
		saida = saida.substr(0, saida.length() - 1)
	return saida


# Traduz o que a tela mandou para id de nação: id de nação, nome de nação, id de líder ou
# título de líder. Desconhecido devolve vazio, e vazio é o que faz o sorteio cobrir o pedido:
# recusar a partida por causa de um nome errado seria pior que sortear.
func povo_do_dado(bruto: String) -> String:
	if bruto == "":
		return ""
	if povos.has(bruto):
		return bruto
	if lideres.has(bruto):
		return povo_do_lider(bruto)
	var alvo := _slug(bruto)
	if alvo == "":
		return ""
	for id_bruto in povos.keys():
		if _slug(String(povos[id_bruto].get("nome", ""))) == alvo:
			return String(id_bruto)
	for id_bruto in povos.keys():
		if _slug(String(id_bruto)) == alvo:
			return String(id_bruto)
	for id_bruto in lideres.keys():
		if _slug(String(lideres[id_bruto].get("titulo", ""))) == alvo:
			return povo_do_lider(String(id_bruto))
	return ""


# Nação de um líder. Projeto antigo sem o campo `povo` no líder devolve o próprio id dele,
# que é o que mantém o id de povo igual ao de líder quando só existe um catálogo.
func povo_do_lider(id_do_lider: String) -> String:
	if id_do_lider == "":
		return ""
	var l: Dictionary = lideres.get(id_do_lider, {})
	if l.is_empty():
		return ""
	var nacao := String(l.get("povo", ""))
	return nacao if nacao != "" else id_do_lider


# Líder padrão da nação: o primeiro da ordem do arquivo. Vazio quando a nação não existe.
func _lider_padrao(id_da_nacao: String) -> String:
	var meus := lideres_da_nacao(id_da_nacao)
	if meus.is_empty():
		return ""
	# A lista traz o registro de cada líder, não o id solto: o id mora no campo "id".
	return String(meus[0].get("id", ""))


# Os líderes de uma nação, na ordem do arquivo, cada um com id, nome e título. É o que a tela
# de partida nova mostra quando o jogador escolhe primeiro a nação e depois quem a lidera.
func lideres_da_nacao(id_da_nacao: String) -> Array:
	var lista := []
	for bruto in _lideres_da_nacao_no_dado(String(id_da_nacao)):
		var l: Dictionary = lideres.get(String(bruto), {})
		if l.is_empty():
			continue
		lista.append({
			"id": String(l.get("id", bruto)),
			"nome": String(l.get("nome", "")),
			"titulo": String(l.get("titulo", "")),
			# O dado do líder não tem resumo: a promessa é o texto de apresentação que ele
			# já tem, e inventar um campo novo seria inventar conteúdo no código.
			"resumo": String(l.get("promessa", "")),
			"eixos": l.get("eixos", {}),
			# Identidade própria do líder: sem estes quatro campos o retrato da tela caía no
			# emblema e na cor da nação, e os dois líderes do mesmo povo desenhavam o mesmo
			# busto. O dado já tem os quatro por líder, distintos dentro da nação.
			"cor": String(l.get("cor", "")),
			"emblema": String(l.get("emblema", "")),
			"adorno": String(l.get("adorno", "")),
			"silhueta": String(l.get("silhueta", "")),
		})
	return lista


# Nação que a semente sorteia quando o jogador não escolhe nenhuma: a lista de ids que chegou,
# em ordem, e o passo de um, que é a regra que a partida já usava antes de a tela mostrar o
# sorteio. Fica aqui, e não na tela, porque a tela e o motor precisam responder igual: duas
# cópias da conta divergiriam no dia em que uma delas mudasse. A tela de partida nova chama
# esta mesma função para desenhar o cartão do líder sorteado.
static func povo_do_sorteio(ids: Array, semente_pedida: int) -> String:
	if ids.is_empty():
		return ""
	return String(ids[(absi(semente_pedida) % ids.size() + 1) % ids.size()])


# Sorteia o povo do jogador e os oponentes, e decide o líder de cada lado. O sorteio é sempre
# pela semente e pela lista de ids de POVO em ordem, então a mesma semente dá a mesma partida.
# `quantos` é o número de oponentes que já foi validado pelo mapa; zero deixa a decisão com os
# pedidos guardados, que é o caminho do sorteio puro.
func _escolher_lider(quantos := 0) -> void:
	var ids := lideres_para_escolha_ids()
	povo_jogador = ""
	lider_jogador = ""
	lider_atual = ""
	oponentes = []
	if ids.is_empty():
		return
	# Pedido de povo manda; pedido de líder escolhe o povo dele. Sem pedido, o jogador fica
	# com o povo seguinte ao sorteado, que é o que a partida de antes fazia.
	var meu_povo := povo_do_dado(povo_pedido)
	if meu_povo == "":
		meu_povo = povo_do_dado(lider_pedido)
	if meu_povo == "":
		meu_povo = povo_do_sorteio(ids, semente)
	povo_jogador = meu_povo
	var pedido_de_lider := lider_pedido
	# O líder pedido só vale se for da nação do jogador. Pedido que briga com a nação perde para
	# ela: a nação é a escolha primária da tela, e trocar de nação por causa de um nome de líder
	# velho no arquivo salvo mudaria o povo do jogador sem ele ter pedido.
	if lideres.has(pedido_de_lider) and povo_do_lider(pedido_de_lider) == meu_povo:
		lider_jogador = pedido_de_lider
	else:
		lider_jogador = _lider_padrao(meu_povo)
	var total := quantos
	if total <= 0:
		total = quantos_oponentes
		if total <= 0:
			total = maxi(1, oponentes_pedidos.size())
	oponentes = _oponentes_do_sorteio(meu_povo, total)
	lider_atual = lider_do_dono(DONO_RIVAL)


# Oponentes na ordem dos donos 1, 2, 3... A lista pedida entra primeiro, na ordem em que a
# tela mandou; o que faltar para a contagem sai do sorteio em ordem cíclica a partir do povo
# sorteado. Com dois donos e sem lista isso dá exatamente o adversário de antes: o povo sorteado,
# ou o seguinte quando o sorteio cai no povo do jogador.
func _oponentes_do_sorteio(meu_povo: String, quantos: int) -> Array[String]:
	var saida: Array[String] = []
	for bruto in oponentes_pedidos:
		if saida.size() >= quantos:
			break
		if bruto != meu_povo and bruto != "" and not saida.has(bruto):
			saida.append(bruto)
	var ids := lideres_para_escolha_ids()
	if ids.size() <= 1:
		return saida
	var indice := absi(semente) % ids.size()
	var passo := 0
	while saida.size() < quantos and passo < ids.size() * 2:
		var id := String(ids[(indice + passo) % ids.size()])
		passo += 1
		if id != meu_povo and not saida.has(id):
			saida.append(id)
	return saida


# Abre a relação com cada outro dono. O jogador não tem relação consigo mesmo, e o dicionário
# `relacoes` fica com as chaves dos donos da IA, que são os que respondem por perfil. A chave
# do dono 1 é o MESMO objeto do campo `relacao`: é o que faz a tela antiga, que mexe em
# `relacao` direto, continuar enxergando a mesma relação que a diplomacia por dono.
func _abrir_relacoes() -> void:
	relacoes = {}
	relacao = {}
	for i in range(1, jogadores.size()):
		var lider_do_outro := lider_do_dono(i)
		relacoes[i] = DIPLOMACIA.nova_relacao(lider_do_outro, turno) if lider_do_outro != "" else {}
	relacao = relacoes.get(DONO_RIVAL, {})


# Nome do povo ("Egito"), que é o campo `nome` da nação no catálogo de povos. Vazio quando não
# há povo, e o id quando o povo existe sem nome.
func nome_do_povo(id_do_povo: String) -> String:
	if id_do_povo == "":
		return ""
	var p: Dictionary = povos.get(id_do_povo, {})
	if not p.is_empty():
		return String(p.get("nome", id_do_povo))
	# Projeto antigo sem povos.json: o povo é o líder, e o nome da nação era o campo `nome`
	# dele, então é daqui que sai o mesmo texto de antes.
	var l: Dictionary = lideres.get(id_do_povo, {})
	return String(l.get("nome", id_do_povo))


# Povo que governa um dono: o jogador 0 tem o povo que ele escolheu, os outros têm o da lista
# de oponentes, na ordem dos donos. É por aqui que a unidade exclusiva de cada lado entra na
# lista de produção, e por isso a resposta é id de NAÇÃO.
func povo_do_dono(dono: int) -> String:
	var d := int(dono)
	if d == DONO_DA_VEZ:
		return povo_jogador
	if d < 1:
		return ""
	if d - 1 < oponentes.size() and oponentes[d - 1] != "":
		return oponentes[d - 1]
	if d == DONO_RIVAL:
		return povo_do_lider(lider_atual)
	return ""


# Líder que governa um dono. O do jogador é o que ele escolheu; o dos oponentes é o padrão da
# nação deles, porque a tela escolhe contra qual povo jogar e não qual pessoa o governa.
func lider_do_dono(dono: int) -> String:
	var d := int(dono)
	if d == DONO_DA_VEZ:
		return lider_jogador
	var nacao := povo_do_dono(d)
	if nacao == "":
		return ""
	# O dono 1 respeita o líder que veio no save, desde que ele ainda seja da nação do oponente
	# dele: um save com o par trocado não pode devolver líder de outra nação.
	if d == DONO_RIVAL and lider_atual != "" and povo_do_lider(lider_atual) == nacao:
		return lider_atual
	return _lider_padrao(nacao)


func numero_de_donos() -> int:
	return jogadores.size()


func donos() -> Array:
	var lista := []
	for i in range(jogadores.size()):
		lista.append(i)
	return lista


# Relação diplomática de um dono com o jogador. O dono 0 não tem relação (não se negocia
# consigo mesmo) e devolve vazio, como um dono que ainda não abriu relação.
func relacao_com(dono: int) -> Dictionary:
	var d := int(dono)
	if d == DONO_RIVAL:
		return relacao
	if d < 2:
		return {}
	return relacoes.get(d, {})


func _nomear_os_povos() -> void:
	# O nome do dono no estado é o do povo: na barra do topo, no painel de diplomacia e na
	# ficha da cidade não existe mais "Jogador" nem "Rival", existe o povo que está jogando.
	for i in range(jogadores.size()):
		jogadores[i]["nome"] = nome_do_povo(povo_do_dono(i))


# Lista para a tela de partida nova: uma entrada por NAÇÃO, em ordem de id, com os líderes
# dela dentro. O nome antigo ficou porque a tela já chamava esta função.
func lideres_para_escolha() -> Array:
	return povos_para_escolha()


# A mesma lista, com o nome do contrato: povo, cor, emblema, resumo, exclusiva e os líderes.
# É daqui que a tela de partida nova monta as duas escolhas, primeiro o povo e depois o líder.
func povos_para_escolha() -> Array:
	var lista := []
	for id_bruto in lideres_para_escolha_ids():
		var p: Dictionary = povos.get(String(id_bruto), {})
		if p.is_empty():
			continue
		lista.append({
			"id": String(p.get("id", id_bruto)),
			"nome": String(p.get("nome", "")),
			"cor": String(p.get("cor", "")),
			"emblema": String(p.get("emblema", "")),
			"resumo": String(p.get("resumo", "")),
			"exclusiva": String(p.get("exclusiva", "")),
			"lideres": lideres_da_nacao(String(id_bruto)),
		})
	return lista


func lideres_para_escolha_ids() -> Array:
	if povos.is_empty():
		# Tela de partida nova chamada antes de qualquer partida: carrega o catálogo aqui para
		# o menu não abrir vazio. `iniciar` recarrega de qualquer jeito, e o carregamento é
		# idempotente.
		if _carregar_lideres():
			_carregar_povos()
	var ids := []
	for id_bruto in povos.keys():
		ids.append(String(id_bruto))
	ids.sort()
	return ids


# Nome do tamanho de mapa a partir de largura e altura, para a tela dizer o que está valendo.
static func nome_do_tamanho(largura: int, altura: int) -> String:
	for nome in TAMANHOS_DE_MAPA.keys():
		var t: Vector2i = TAMANHOS_DE_MAPA[nome]
		if t.x == largura and t.y == altura:
			return String(nome)
	return "%dx%d" % [largura, altura]


func lider() -> Dictionary:
	return lideres.get(lider_atual, {})


# O líder do jogador, no mesmo contrato de `lider()`: `lider()` é o do outro povo, o que fala
# com você no dossiê, e a placa do espelho precisa da mesma ficha filtrada do seu lado.
func lider_do_jogador() -> Dictionary:
	return lideres.get(lider_jogador, {})


# Nome do dono como ele aparece na tela: o nome do povo ("Egito", "Roma").
func nome_do_dono(dono: int) -> String:
	var j: Dictionary = jogador(int(dono))
	return String(j.get("nome", ""))


# O que o jogador já pode ler sobre um dono. Enquanto não houve encontro, o povo é
# "desconhecido" e nenhum texto do jogo escreve o nome dele: nem a barra do topo, nem o
# aviso da IA, nem a ficha do turno.
func rotulo_do_dono(dono: int) -> String:
	if not conhece(int(dono)):
		return "Povo desconhecido"
	return nome_do_dono(int(dono))


# Encontro feito? O jogador conhece a si mesmo; dos outros, só quem ele já viu.
func conhece(dono: int) -> bool:
	if int(dono) == DONO_DA_VEZ:
		return true
	return bool(contatos.get(int(dono), false))


# Marca o encontro sem escrever aviso nenhum: serve para a carga de partida e para as provas
# que precisam da tela de diplomacia aberta sem passar pelo mapa.
func marcar_contato(dono: int) -> bool:
	var d := int(dono)
	if d <= DONO_DA_VEZ or d >= jogadores.size():
		return false
	if bool(contatos.get(d, false)):
		return false
	contatos[d] = true
	return true


func em_guerra_com(dono: int) -> bool:
	return bool(relacao_com(int(dono)).get("guerra", false))


# Título completo do líder de um dono ("Hatshepsut, a Rainha do Nilo"), que é o texto que a
# tela de diplomacia e a barra do topo mostram. Vazio é povo ainda não encontrado.
func titulo_do_dono(dono: int) -> String:
	var id := lider_do_dono(int(dono))
	return String(lideres.get(id, {}).get("titulo", ""))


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
			# Tecnologia que destrava o edifício, vazia para o que existe desde o começo. É
			# este campo que manda, e não a lista `desbloqueia` da tecnologia: seis edifícios
			# da era antiga aparecem nela e mesmo assim nascem liberados.
			"requer_tecnologia": String(item.get("requer_tecnologia", "")),
			# Obras que o dono precisa ter erguidas antes de este edifício aparecer na
			# lista. Vazio em todos os edifícios menos a Nave, que é o último degrau da
			# escada científica: sem a base erguida ela nem entra na fila.
			"requer_edificios": _lista_de_strings(item.get("requer_edificios", [])),
			# Peça única da civilização: erguida numa cidade, sai da lista das outras. Só a
			# Nave é marcada, e a marca vem do dado, não do id.
			"peca_unica": bool(item.get("peca_unica", false)),
			# Requisito de vitória que o edifício carrega, vazio em todos menos a Utopia. Sem
			# esta linha o campo morria no carregamento e o portão da Utopia nunca fechava,
			# porque o motor lê este dicionário e não o JSON.
			"requisito_vitoria": String(item.get("requisito_vitoria", "")),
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
	# Cidade-estado só aparece quando avistada, e a revelação paga o ouro do primeiro contato.
	# Vem antes dos contatos porque o evento dela é tão "primeira vez" quanto o dos povos.
	_revelar_cidades_estado()
	_atualizar_contatos()


# Encontro é ver: unidade ou cidade do outro povo numa casa que o jogador enxerga agora. Sai
# um aviso por dono, só na primeira vez, com o povo e o título do líder, que é o que a tela de
# diplomacia passa a mostrar. Chamado de dentro de _recalcular_visao, então vale para mover,
# fundar, atacar, fim de turno e carga de partida, sem porta nova: onde a visão muda o
# encontro pode acontecer, e é exatamente onde o jogador olha.
func _atualizar_contatos() -> void:
	for dono in range(DONO_RIVAL, numero_de_donos()):
		if bool(contatos.get(dono, false)) or not _avista_o_dono(dono):
			continue
		contatos[dono] = true
		if _mudo:
			continue
		var titulo := String(lideres.get(lider_do_dono(dono), {}).get("titulo", ""))
		var texto := "Encontramos %s" % nome_do_povo(povo_do_dono(dono))
		if titulo != "":
			texto += ": %s" % titulo
		_avisar("diplomacia", texto + ".", DONO_DA_VEZ)


func _avista_o_dono(dono: int) -> bool:
	for u in unidades:
		if int(u.dono) == dono and visivel_do_jogador.has(u.tile):
			return true
	for c in cidades:
		if int(c.dono) == dono and visivel_do_jogador.has(c.tile):
			return true
	return false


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


# Visível agora para o dono. O adversário responde sempre verdadeiro porque a IA recebe o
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
		# Política e doutrina mexem em rendimento, felicidade, preço e combate, então entram na
		# assinatura: sem elas, duas partidas com escolhas diferentes assinariam igual. Ficam de
		# fora quando não existe nenhuma, para a partida sem escolha assinar como antes da fatia.
		var escolhas := []
		for id_politica in j.get("politicas", []):
			escolhas.append(String(id_politica))
		for id_doutrina in j.get("doutrinas", []):
			escolhas.append(String(id_doutrina))
		if not escolhas.is_empty():
			partes.append("e%d:%s" % [int(j.id), ",".join(escolhas)])
		# Era dourada é estado com efeito no ouro, na cultura, na felicidade e na produção: turnos
		# que faltam, quantas já houve e a recarga. Só entra quando existe alguma, para a partida
		# sem era dourada assinar como assinava antes da fatia.
		if douradas.has(int(j.id)):
			var dourada_do_dono: Dictionary = douradas[int(j.id)]
			if int(dourada_do_dono.get("quantas", 0)) > 0 or int(dourada_do_dono.get("turnos", 0)) > 0:
				partes.append("d%d:%d:%d:%d" % [
					int(j.id), int(dourada_do_dono.get("turnos", 0)),
					int(dourada_do_dono.get("quantas", 0)), int(dourada_do_dono.get("desde", -1)),
				])
		# Grande pessoa é estado: pontos por tipo, quantas nasceram, quem está na mão e onde estão os
		# generais. Sem esta linha, duas partidas com pessoas diferentes assinariam igual. O HUD lê a
		# mão ao desenhar e materializa a entrada vazia do dono: ela não é estado, então a linha só
		# entra quando existe ponto, nascido, mão ou general, para a cena e a simulação nua assinarem
		# igual no turno 1.
		if grandes.has(int(j.id)):
			var do_dono: Dictionary = grandes[int(j.id)]
			var maos := []
			for bruto_pessoa in do_dono.get("disponiveis", []):
				maos.append(String(Dictionary(bruto_pessoa).get("tipo", "")))
			var generais := []
			for bruto_general in do_dono.get("generais", []):
				var do_general: Dictionary = bruto_general
				var casa_do_general: Vector2i = do_general.get("tile", Vector2i(-1, -1))
				generais.append("%d,%d" % [casa_do_general.x, casa_do_general.y])
			var nascidos: Dictionary = do_dono.get("nascidos", {})
			var pontos: Dictionary = do_dono.get("pontos", {})
			var tem_pessoa := (not maos.is_empty()) or (not generais.is_empty())
			for bruto_chave in ["artista", "cientista", "general"]:
				if int(nascidos.get(bruto_chave, 0)) > 0 or int(pontos.get(bruto_chave, 0)) > 0:
					tem_pessoa = true
					break
			if tem_pessoa:
				partes.append("g%d:%d,%d,%d:%d,%d,%d:%s:%s" % [
					int(j.id),
					int(nascidos.get("artista", 0)), int(nascidos.get("cientista", 0)),
					int(nascidos.get("general", 0)),
					int(pontos.get("artista", 0)), int(pontos.get("cientista", 0)),
					int(pontos.get("general", 0)), ",".join(maos), ";".join(generais),
				])
	var us := unidades.duplicate()
	us.sort_custom(func(a, b): return int(a.id) < int(b.id))
	for u in us:
		partes.append("u%d:%d:%s:%d,%d:%d:%d" % [
			int(u.id), int(u.dono), u.tipo, u.tile.x, u.tile.y,
			int(u.movimentos), int(u.vida),
		])
		# Rota agendada é estado: duas partidas com a mesma semente e os mesmos comandos
		# têm de estar na mesma casa do mesmo jeito, inclusive com a mesma caminhada à frente.
		var rota: Array = u.get("rota", [])
		if not rota.is_empty():
			partes.append("r%d:%s" % [int(u.id), _rota_em_texto(rota)])
		# Obra em curso também é estado: mesma semente e mesmos comandos precisam estar no
		# mesmo turno da mesma obra, senão duas partidas diferentes assinam igual.
		var obra := String(u.get("obra_id", ""))
		if not obra.is_empty():
			partes.append("o%d:%s:%d:%d,%d" % [
				int(u.id), obra, int(u.get("obra_turnos", 0)),
				int(u.get("obra_casa", Vector2i(-1, -1)).x), int(u.get("obra_casa", Vector2i(-1, -1)).y),
			])
		# Experiência e promoção são estado: duas partidas com a mesma semente e os mesmos
		# comandos têm de ter a mesma veterana no mesmo turno. A linha só entra quando existe,
		# para a partida sem combate continuar assinando igual à de antes desta fatia.
		var promocoes_da_peca: Array = u.get("promocoes", [])
		if int(u.get("xp", 0)) > 0 or not promocoes_da_peca.is_empty():
			var nomes := PackedStringArray()
			for bruto in promocoes_da_peca:
				nomes.append(String(bruto))
			partes.append("x%d:%d:%d:%s" % [int(u.id), int(u.get("xp", 0)),
				int(u.get("xp_barbaro", 0)), ",".join(nomes)])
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
		partes.append("p%d:%s:%d:%s:%s" % [int(dono), String(p.atual), int(p.acumulado),
			",".join(concluidas), _progresso_em_texto(p)])
	partes.append("eventos=%d" % eventos.size())
	# Melhoria erguida muda o que a cidade rende, então entra na assinatura antes das relações.
	var melhorias_assinatura := melhorias_em_texto()
	if not melhorias_assinatura.is_empty():
		partes.append("melhorias=" + ",".join(melhorias_assinatura))
	# Maravilha erguida muda o rendimento do império e trava a obra para os outros, então entra na
	# assinatura do mesmo jeito que a melhoria: só quando existe, para a partida sem maravilha
	# continuar assinando igual à de antes desta fatia.
	if not maravilhas.is_empty():
		var maravilhas_assinatura := PackedStringArray()
		for bruto_obra in maravilhas:
			var obra: Dictionary = bruto_obra
			maravilhas_assinatura.append("%s:%d:%d" % [
				String(obra.get("id", "")), int(obra.get("dono", -1)), int(obra.get("cidade", -1))])
		partes.append("maravilhas=" + ",".join(maravilhas_assinatura))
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
	# Os donos 2 em diante entram na assinatura só quando existem: partida de dois donos
	# continua com exatamente as mesmas linhas de antes, e a de seis não deixa duas relações
	# diferentes assinarem igual. O mesmo vale para o líder do jogador, que só entra quando
	# não é o padrão da nação dele.
	if numero_de_donos() > 2 or (lider_jogador != "" and lider_jogador != _lider_padrao(povo_jogador)):
		partes.append("povo=%s:lider_jogador=%s" % [povo_jogador, lider_jogador])
	for dono in range(2, numero_de_donos()):
		var outra := relacao_com(dono)
		var tratado_outro: Dictionary = outra.get("tratado", {})
		var promessa_outra: Dictionary = outra.get("promessa", {})
		var memoria_outra := PackedStringArray()
		for bruto_memoria in outra.get("memoria", []):
			var registro_outro: Dictionary = bruto_memoria
			memoria_outra.append("%s:%d:%d" % [
				String(registro_outro.get("tipo", "")), int(registro_outro.get("turno", 0)),
				int(registro_outro.get("peso", 0))])
		memoria_outra.sort()
		partes.append("dono%d:guerra=%s:tratado=%s:%d:%d:segredo=%s:promessa=%s:%d:%d:%s:memoria=%s" % [
			dono, str(bool(outra.get("guerra", false))), str(bool(tratado_outro.get("ativo", false))),
			int(tratado_outro.get("desde", 0)), int(tratado_outro.get("trava_ate", 0)),
			str(bool(outra.get("segredo_revelado", false))), String(promessa_outra.get("tipo", "")),
			int(promessa_outra.get("inicio", 0)), int(promessa_outra.get("prazo", 0)),
			str(bool(outra.get("promessa_fechada", false))), ",".join(memoria_outra)])
	# As nações dos oponentes também são estado: são elas que decidem a unidade exclusiva de cada
	# lado, e duas partidas com oponentes trocados não podem assinar igual. Só entra quando há
	# mais de dois donos, para a partida de dois continuar com exatamente as linhas de antes.
	if numero_de_donos() > 2:
		var nacoes_da_partida := PackedStringArray()
		for dono in range(DONO_RIVAL, numero_de_donos()):
			nacoes_da_partida.append("%d:%s" % [dono, povo_do_dono(dono)])
		partes.append("oponentes=" + ",".join(nacoes_da_partida))
	# Bárbaros: acampamentos em ordem de id e a opção de mapa que muda o ritmo. Sem as linhas,
	# duas partidas iguais assinariam igual com acampamentos diferentes, que é estado escondido.
	if barbaros_furiosos:
		partes.append("barbaros_furiosos")
	# Dificuldade entra na assinatura só quando não é o normal: no normal a partida assina
	# exatamente como assinava antes da ressalva 6, e o rebaseline feito para as outras frentes
	# não precisa de uma linha a mais por causa desta.
	if dificuldade_do_rival != IA_RIVAL.DIFICULDADE_PADRAO:
		partes.append("dificuldade=" + dificuldade_do_rival)
	var acampamentos_assinatura := PackedStringArray()
	var ordem_dos_acampamentos := acampamentos.duplicate()
	ordem_dos_acampamentos.sort_custom(func(a, b): return int(a.id) < int(b.id))
	for bruto_acampamento in ordem_dos_acampamentos:
		var acampamento: Dictionary = bruto_acampamento
		var casa: Vector2i = acampamento.get("tile", Vector2i(-1, -1))
		acampamentos_assinatura.append("%d:%d,%d:%s" % [
			int(acampamento.get("id", 0)), casa.x, casa.y, String(acampamento.get("era", ""))])
	if not acampamentos_assinatura.is_empty():
		partes.append("acampamentos=" + ",".join(acampamentos_assinatura))
	return "\n".join(partes)


# Sobra guardada por nó, em texto ordenado. Entra na assinatura porque muda o que o próximo turno
# faz: duas partidas com a mesma tecnologia escolhida e sobras diferentes não podem assinar igual.
func _progresso_em_texto(p: Dictionary) -> String:
	if not (p.get("progresso") is Dictionary):
		return ""
	var mapa: Dictionary = p["progresso"]
	var chaves: Array = mapa.keys()
	chaves.sort()
	var partes := PackedStringArray()
	for chave in chaves:
		partes.append("%s:%d" % [String(chave), int(mapa[chave])])
	return ",".join(partes)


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
		"povo_jogador": povo_jogador,
		"lider_jogador": lider_jogador,
		# Os oponentes na ordem dos donos: é o que diz, ao carregar, quem é o dono 2, o 3 e o 4.
		"oponentes": oponentes.duplicate(),
		"relacao": relacao.duplicate(true),
		# Uma relação por dono da IA, com chave inteira na memória (o arquivo vira texto, e o
		# carregamento converte de volta).
		"relacoes": _relacoes_do_retrato(),
		# Quem o jogador já encontrou. Sem isto no arquivo, o save volta sabendo o nome de
		# todo mundo, que é o que o jogo fazia antes dos encontros.
		"contatos": contatos.duplicate(),
		# Memória do mapa. O visível de agora não entra: ele é consequência da posição das
		# peças, e sai de graça quando o retrato volta pelo _recalcular_visao.
		"explorado": tiles_explorados(),
		# Melhorias de terreno erguidas, em texto ordenado: casa e id. Sem isto no arquivo, o
		# save voltava com as casas limpas e a cidade rendendo menos do que rendia.
		"melhorias": melhorias_em_texto(),
		# Maravilhas de pé: sem elas no arquivo, carregar uma partida derrubava as obras do mapa e
		# a corrida voltava a oferecer uma maravilha que já tinha dono.
		"maravilhas": maravilhas.duplicate(true),
		# Guerra entre os outros povos e quem já saiu do mapa: sem os dois no arquivo, carregar
		# uma partida esquecia a guerra em curso e voltava a anunciar o mesmo eliminado.
		"guerras_dos_outros": guerras_dos_outros.duplicate(true),
		"eliminados": eliminados.duplicate(),
		# A regra da partida vai no save: sem ela, carregar uma partida de vitória por obras
		# voltava a medir tecnologia, e o jogador via a corrida dele desaparecer do cartão.
		# A lista de obras só existe no modo ligado, e vazia quer dizer a corrida padrão.
		"vitoria_construcao": vitoria_por_construcao,
		"obras_da_vitoria": obras_da_vitoria.duplicate(),
		# O modelo da cultura vai junto pela mesma razão: com ele preso na partida, virar a
		# chave do JSON não muda a regra de um save em curso. Arquivo antigo não tem a chave e
		# cai no modelo do JSON ao carregar, que é o que a partida dele já usava.
		"modelo_de_vitoria": modelo_de_vitoria,
		# A dificuldade do rival vai junto pelo mesmo motivo: carregar uma partida branda não
		# pode devolver a IA dura. Arquivo antigo não tem a chave e cai no normal.
		"dificuldade": dificuldade_do_rival,
		# Era dourada e grandes pessoas: sem elas no arquivo, carregar uma partida esquecia a era em
		# curso, os pontos acumulados e a pessoa esperando uso. As chaves são por dono e vão em
		# texto porque chave de dicionário vira texto no JSON de qualquer jeito.
		"douradas": _mapa_por_dono_em_texto(douradas),
		"grandes": _mapa_por_dono_em_texto(grandes),
		# Bárbaros: acampamentos e a opção de mapa. Sem eles no arquivo, carregar uma partida
		# esquecia os acampamentos e o ritmo furioso da opção escolhida.
		"acampamentos": acampamentos.duplicate(true),
		"barbaros_furiosos": barbaros_furiosos,
		# Cidades-estado: as oito do mapa, a influência de cada dono, quais já foram avistadas e o
		# progresso das missões. As chaves por dono e por cidade vão em texto no arquivo.
		"cidades_estado": cidades_estado.duplicate(true),
		"ce_influencia": ce_influencia.duplicate(true),
		"ce_conhecidas": ce_conhecidas.duplicate(true),
		"ce_missoes": ce_missoes.duplicate(true),
	}


# Um dicionário com chave de dono (inteiro) em versão de texto, para o retrato e para o arquivo.
# O carregamento converte de volta com int(str(chave)), como o resto do save faz.
func _mapa_por_dono_em_texto(mapa_do_dono: Dictionary) -> Dictionary:
	var saida := {}
	for chave in mapa_do_dono.keys():
		var valor = mapa_do_dono[chave]
		if typeof(valor) != TYPE_DICTIONARY:
			continue
		saida[str(int(chave))] = Dictionary(valor).duplicate(true)
	return saida


# Melhorias erguidas em texto ordenado, no formato "x,y:id". É o que a assinatura e o arquivo
# guardam, e a ordem sai do texto da casa para duas partidas iguais assinarem igual.
func melhorias_em_texto() -> PackedStringArray:
	var casas := []
	for casa_bruta in melhorias_das_casas.keys():
		var casa: Vector2i = casa_bruta
		var melhoria_id := String(melhorias_das_casas[casa])
		if melhoria_id.is_empty():
			continue
		casas.append(casa)
	casas.sort_custom(func(a, b): return a.y < b.y or (a.y == b.y and a.x < b.x))
	var saida := PackedStringArray()
	for casa in casas:
		saida.append("%d,%d:%s" % [casa.x, casa.y, String(melhorias_das_casas[casa])])
	return saida


func _relacoes_do_retrato() -> Dictionary:
	var copia := {}
	for dono in relacoes.keys():
		copia[int(dono)] = relacoes[dono].duplicate(true)
	return copia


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
		# Rota agendada em {"x", "y"}: JSON não guarda Vector2i, e sem esta conversão a
		# caminhada que falta voltaria como número solto e a unidade carregada pararia.
		var rota_do_arquivo := []
		for passo_bruto in u.get("rota", []):
			rota_do_arquivo.append(_tile_para_dict(passo_bruto))
		u["rota"] = rota_do_arquivo
		# Obra em curso: a casa da obra também é Vector2i e precisa da mesma conversão, senão a
		# obra volta como número solto e o trabalhador perde o turno em que estava.
		u["obra_casa"] = _tile_para_dict(u.get("obra_casa", Vector2i(-1, -1)))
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
	# Relações por dono: a chave é o número do dono, e no arquivo ela vira texto. A conversão é
	# explícita para o arquivo não depender de como o JSON trata chave de dicionário.
	var relacoes_do_arquivo := {}
	var relacoes_memoria: Dictionary = r.get("relacoes", {})
	for dono in relacoes_memoria.keys():
		relacoes_do_arquivo[str(int(dono))] = relacoes_memoria[dono]
	r["relacoes"] = relacoes_do_arquivo
	# Encontros: chave inteira na memória, texto no arquivo, como as relações.
	var contatos_do_arquivo := {}
	var contatos_memoria: Dictionary = r.get("contatos", {})
	for dono in contatos_memoria.keys():
		contatos_do_arquivo[str(int(dono))] = bool(contatos_memoria[dono])
	r["contatos"] = contatos_do_arquivo
	# Acampamentos bárbaros: a casa é Vector2i e precisa virar {"x", "y"}, como as peças.
	for acampamento in r.get("acampamentos", []):
		acampamento["tile"] = _tile_para_dict(acampamento.get("tile", Vector2i(-1, -1)))
	# Generais das grandes pessoas: a casa do general é Vector2i e vai como {"x", "y"}. Sem esta
	# conversão o general voltava com a casa sentinela e o bônus de aura desaparecia do mapa
	# (o autoteste pegou pela assinatura, que guarda a casa de cada general).
	var grandes_do_arquivo: Dictionary = r.get("grandes", {})
	for chave_grande in grandes_do_arquivo.keys():
		var pessoa_do_dono: Dictionary = grandes_do_arquivo[chave_grande]
		for general_bruto in pessoa_do_dono.get("generais", []):
			var general_do_arquivo: Dictionary = general_bruto
			general_do_arquivo["tile"] = _tile_para_dict(
				general_do_arquivo.get("tile", Vector2i(-1, -1)))
	# Cidades-estado (fatia C7): as quatro listas são estado de partida. Sem elas no arquivo,
	# carregar uma partida esquecia as oito cidades, a amizade conquistada, quais já foram
	# avistadas e o progresso das missões, e o jogador perdia tudo ao sair do jogo.
	var cidades_estado_do_arquivo := []
	for ce_bruta in r.get("cidades_estado", []):
		var ce_do_arquivo: Dictionary = Dictionary(ce_bruta).duplicate(true)
		ce_do_arquivo["tile"] = _tile_para_dict(ce_do_arquivo.get("tile", Vector2i(-1, -1)))
		var territorio_do_arquivo := []
		for casa_ce in ce_do_arquivo.get("territorio", []):
			territorio_do_arquivo.append(_tile_para_dict(casa_ce))
		ce_do_arquivo["territorio"] = territorio_do_arquivo
		var contador_do_arquivo := {}
		var contador_memoria: Dictionary = ce_do_arquivo.get("contador", {})
		for dono in contador_memoria.keys():
			contador_do_arquivo[str(int(dono))] = int(contador_memoria[dono])
		ce_do_arquivo["contador"] = contador_do_arquivo
		cidades_estado_do_arquivo.append(ce_do_arquivo)
	r["cidades_estado"] = cidades_estado_do_arquivo
	r["ce_influencia"] = _influencia_em_texto(r.get("ce_influencia", {}))
	var conhecidas_do_arquivo := {}
	var conhecidas_memoria: Dictionary = r.get("ce_conhecidas", {})
	for ce_id in conhecidas_memoria.keys():
		conhecidas_do_arquivo[str(int(ce_id))] = bool(conhecidas_memoria[ce_id])
	r["ce_conhecidas"] = conhecidas_do_arquivo
	var missoes_do_arquivo := {}
	var missoes_memoria: Dictionary = r.get("ce_missoes", {})
	for ce_id in missoes_memoria.keys():
		missoes_do_arquivo[str(int(ce_id))] = Dictionary(missoes_memoria[ce_id]).duplicate(true)
	r["ce_missoes"] = missoes_do_arquivo
	return r


# Influência sobre as cidades-estado por dono e por cidade, com as duas chaves em texto: o arquivo
# é JSON e chave de dicionário vira texto de qualquer jeito.
func _influencia_em_texto(influencia: Dictionary) -> Dictionary:
	var saida := {}
	for dono in influencia.keys():
		var por_ce: Dictionary = influencia[dono]
		var em_texto := {}
		for ce_id in por_ce.keys():
			em_texto[str(int(ce_id))] = float(por_ce[ce_id])
		saida[str(int(dono))] = em_texto
	return saida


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


# Rota em texto na ordem em que a unidade vai andar: a assinatura precisa da ordem, então aqui
# não serve a ordenação por casa que a assinatura do território usa.
func _rota_em_texto(lista) -> String:
	var partes := PackedStringArray()
	for passo_bruto in lista:
		var passo: Vector2i = passo_bruto
		partes.append("%d,%d" % [passo.x, passo.y])
	return ";".join(partes)


func _dict_para_tile(d) -> Vector2i:
	if d is Vector2i:
		return d
	if d is Dictionary:
		return Vector2i(int(d.get("x", 0)), int(d.get("y", 0)))
	if d is Array and d.size() >= 2:
		return Vector2i(int(d[0]), int(d[1]))
	return Vector2i.ZERO


# Rota que volta do arquivo, em Vector2i. O passo que não encosta no anterior ou que não é casa
# que esta unidade alcança encerra a rota ali: arquivo torto não pode teleportar unidade nem
# deixá-la andando por dentro de montanha ou de água, e o resto da caminhada é o que ainda dá para
# aproveitar.
func _rota_do_arquivo(lista, origem: Vector2i, unidade := {}) -> Array:
	var saida := []
	if typeof(lista) != TYPE_ARRAY:
		return saida
	var anterior := origem
	for bruto in lista:
		var tipo := typeof(bruto)
		if tipo != TYPE_DICTIONARY and tipo != TYPE_ARRAY and tipo != TYPE_VECTOR2I and tipo != TYPE_VECTOR2:
			break
		var passo := _dict_para_tile(bruto)
		if not mapa.vizinhos(anterior).has(passo) or not _passavel_no_caminho(unidade, passo):
			break
		saida.append(passo)
		anterior = passo
	return saida


func _lista_de_strings(lista) -> Array:
	var saida := []
	for item in lista:
		saida.append(String(item))
	return saida


# Sobra guardada por nó volta do arquivo com a chave que já é texto (id de tecnologia) e o valor
# em ponto flutuante, porque é assim que o JSON devolve número. Zero e lixo ficam de fora: sobra
# que não vale nada é a mesma coisa que sobra nenhuma, e arquivo antigo não tem o campo.
func _progresso_do_salvo(bruto) -> Dictionary:
	var saida := {}
	if not (bruto is Dictionary):
		return saida
	var mapa: Dictionary = bruto
	for chave in mapa.keys():
		var tec_id := String(chave)
		if tec_id == "":
			continue
		var valor := 0
		var numero = mapa[chave]
		if typeof(numero) == TYPE_INT or typeof(numero) == TYPE_FLOAT:
			valor = int(numero)
		elif typeof(numero) == TYPE_STRING:
			valor = String(numero).to_int()
		if valor > 0:
			saida[tec_id] = valor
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
	var guerra_salva := bool(salva.get("guerra", false))
	relacao_nova["guerra"] = guerra_salva
	# Save anterior a 1.2.0 nao tem `guerra_desde`: em guerra, o relogio do desgaste comeca no
	# carregamento, para o jogador nao receber de graca um desgaste que nao viveu; em paz, zero.
	var guerra_desde := int(salva.get("guerra_desde", 0))
	if not guerra_salva:
		guerra_desde = 0
	elif guerra_desde <= 0 or guerra_desde > turno_atual:
		guerra_desde = turno_atual
	relacao_nova["guerra_desde"] = guerra_desde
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
	# Regra da partida: arquivo gravado antes dela não tem a chave, e a ausência volta à meta de
	# tecnologias, que é o que aquela partida jogava. A lista de obras é lida ao lado porque o
	# id precisa existir no catálogo, do mesmo jeito que na configuração da partida nova.
	vitoria_por_construcao = bool(novo.get("vitoria_construcao", false))
	obras_da_vitoria = []
	for bruto_obra in _lista_de_strings(novo.get("obras_da_vitoria", [])):
		var id_da_obra := String(bruto_obra)
		if catalogo_edificios.has(id_da_obra) and not obras_da_vitoria.has(id_da_obra):
			obras_da_vitoria.append(id_da_obra)
	# O modelo da cultura vem do arquivo pela mesma razão da regra acima. Arquivo gravado antes
	# dele não tem a chave e cai no modelo ligado no JSON, que é a regra que aquela partida
	# estava jogando quando foi gravada.
	var modelo_do_arquivo := String(novo.get("modelo_de_vitoria", "")).strip_edges()
	modelo_de_vitoria = modelo_do_arquivo if VITORIA.MODELOS_CONHECIDOS.has(modelo_do_arquivo) else VITORIA.modelo_ativo({})

	jogadores = []
	# A soma guardada de política e doutrina é derivada da lista de jogadores: carregar uma partida
	# com a soma velha na memória aplicaria a escolha do jogo anterior.
	_bonus_das_escolhas.clear()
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
			# Escolhas de governo: save de antes desta família não tem as listas, e elas voltam
			# vazias, que é o estado honesto de uma partida que nunca adotou nada.
			"politicas": _lista_de_strings(jd.get("politicas", [])),
			"doutrinas": _lista_de_strings(jd.get("doutrinas", [])),
		})

	unidades = []
	for u in novo.get("unidades", []):
		var ud: Dictionary = u
		var casa_da_unidade := _dict_para_tile(ud.get("tile", {}))
		var tipo_da_unidade := String(ud.get("tipo", ""))
		var dono_da_unidade := int(ud.get("dono", 0))
		unidades.append({
			"id": int(ud.get("id", 0)), "dono": dono_da_unidade,
			"tipo": tipo_da_unidade, "tile": casa_da_unidade,
			"movimentos": int(ud.get("movimentos", 0)),
			"movimentos_max": int(ud.get("movimentos_max", MOVIMENTOS_PADRAO)),
			"vida": int(ud.get("vida", COMBATE.VIDA_MAX)),
			"forca": int(ud.get("forca", 0)), "alcance": int(ud.get("alcance", 1)),
			# Arquivo da versão 3 e anterior não guarda rota: a ausência é a verdade dele, e
			# rota vazia é unidade parada, que é como a partida antiga continuava. A rota passa
			# pelo domínio da unidade: navio carregado com rota de terra para no primeiro passo.
			"rota": _rota_do_arquivo(ud.get("rota", []), casa_da_unidade,
				{"tipo": tipo_da_unidade, "dono": dono_da_unidade}),
			# Arquivo anterior à fase 18 não tem motivo de parada, e vazio é unidade que não
			# teve caminhada interrompida.
			"motivo_parada": String(ud.get("motivo_parada", "")),
			# Obra em curso do trabalhador. Arquivo v4 e anterior não guarda obra, e vazio é
			# unidade sem obra, que é a verdade daquela partida: nenhuma melhoria existia.
			"obra_id": String(ud.get("obra_id", "")),
			"obra_turnos": int(ud.get("obra_turnos", 0)),
			"obra_casa": _dict_para_tile(ud.get("obra_casa", Vector2i(-1, -1))),
			# Experiência e promoções. Arquivo v anterior não guarda nenhuma das duas, e a
			# ausência é a verdade dele: partida antiga tem unidade sem XP e sem promoção, e a
			# civil daquela partida nasce sem traço porque o traço é desta fatia em diante.
			"xp": int(ud.get("xp", 0)),
			"xp_barbaro": int(ud.get("xp_barbaro", 0)),
			"promocoes": _promocoes_do_arquivo(ud.get("promocoes", [])),
		})

	cidades = []
	var cidades_sem_motivo: Array = []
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
		var travada := bool(cd.get("travada", false))
		var motivo_travada := String(cd.get("motivo_travada", ""))
		if motivo_travada != "teto" and motivo_travada != "espaco":
			motivo_travada = ""
		var cidade := {
			"id": int(cd.get("id", 0)), "dono": int(cd.get("dono", 0)),
			"nome": String(cd.get("nome", "")), "tile": centro,
			"populacao": int(cd.get("populacao", 1)), "comida": int(cd.get("comida", 0)),
			"vida": int(cd.get("vida", COMBATE.vida_de_cidade(1))),
			"fila": String(cd.get("fila", "")), "progresso": int(cd.get("progresso", 0)),
			"edificios": _lista_de_strings(cd.get("edificios", [])),
			"travada": travada,
			# A v7 guarda o motivo junto da trava. Arquivo anterior pode não ter a chave;
			# nesse caso o motivo é refeito depois do laço, quando todas as cidades já
			# contam no teto e as unidades já estão de volta no tabuleiro.
			"motivo_travada": motivo_travada,
			"tiles": casas,
			"raio": int(cd.get("raio", TERRITORIO.RAIO_INICIAL)),
			"cultura_gasta": int(cd.get("cultura_gasta", 0)),
			# Arquivo antigo não guardava a capital: _garantir_capitais abaixo marca a
			# primeira cidade de cada povo, que é o que ele era sem saber.
			"capital": bool(cd.get("capital", false)),
		}
		cidades.append(cidade)
		if travada and motivo_travada.is_empty():
			cidades_sem_motivo.append(cidade)

	_garantir_capitais()
	for cidade_sem_motivo in cidades_sem_motivo:
		cidade_sem_motivo["motivo_travada"] = _motivo_da_travada_inferido(cidade_sem_motivo)

	# Memória do mapa: arquivo versão 3 traz as casas já vistas; arquivo versão 1 e 2 não
	# traz, e aí a névoa nasce só com o que a visão do momento cobre. O arquivo antigo não
	# guardava o que o jogador já tinha visto, e inventar mapa seria mentir para ele.
	# O filtro do mapa vale aqui também: arquivo gravado antes do conserto pode ter trazido
	# coordenada fora da grade, e casa que não existe não pode voltar para o conjunto.
	explorado_do_jogador = {}
	for vista_bruta in novo.get("explorado", []):
		explorado_do_jogador[_dict_para_tile(vista_bruta)] = true
	explorado_do_jogador = _so_casas_do_mapa(explorado_do_jogador)
	# Melhorias erguidas: o arquivo guarda "x,y:id". Id que não existe no catálogo é descartado
	# em vez de derrubar a carga, e casa fora do mapa também, pela mesma razão do explorado.
	melhorias_das_casas = {}
	_memoria_das_casas_acesa = false
	_casas_do_bloco.clear()
	_extras_do_bloco.clear()
	# Retrato carregado: a grade compartilhada da visão e a memória de passos são do que havia
	# antes da carga e não valem para o estado que acabou de entrar.
	_visao_versao += 1
	_visao_versao_da_grade = -1
	_visao_grade = {}
	_passos_do_mapa.clear()
	for bruto in novo.get("melhorias", []):
		var texto := String(bruto)
		var separado := texto.split(":", false, 1)
		if separado.size() != 2:
			continue
		var partes := separado[0].split(",", false, 1)
		if partes.size() != 2:
			continue
		var casa := Vector2i(int(partes[0]), int(partes[1]))
		var melhoria_id := String(separado[1]).strip_edges()
		if not mapa.existe(casa) or melhoria_id.is_empty():
			continue
		if not catalogo_melhorias.is_empty() and not catalogo_melhorias.has(melhoria_id):
			continue
		melhorias_das_casas[casa] = melhoria_id
	# Maravilhas erguidas: arquivo anterior à fatia A2 não tem a chave, e a ausência quer dizer
	# mundo sem obra única, que é a verdade daquela partida. Id fora do catálogo e id repetido
	# são descartados em vez de derrubar a carga, pela mesma razão das melhorias.
	maravilhas = []
	for bruto_maravilha in novo.get("maravilhas", []):
		if typeof(bruto_maravilha) != TYPE_DICTIONARY:
			continue
		var entrada_da_obra: Dictionary = bruto_maravilha
		var id_da_obra := String(entrada_da_obra.get("id", "")).strip_edges()
		if id_da_obra.is_empty() or not catalogo_maravilhas.has(id_da_obra):
			continue
		if MARAVILHAS.construida(maravilhas, id_da_obra):
			continue
		maravilhas.append(MARAVILHAS.entrada_nova(id_da_obra,
			int(entrada_da_obra.get("dono", -1)),
			int(entrada_da_obra.get("cidade", -1)),
			int(entrada_da_obra.get("turno", 0))))
	# Encontros: o arquivo novo traz quem o jogador já viu; o antigo não trazia nada e volta
	# com todo mundo conhecido, que é o que aquela partida sabia. Mudo para o encontro já
	# registrado não se apresentar de novo a cada carga.
	contatos = {}
	if novo.has("contatos"):
		var contatos_salvos: Dictionary = novo.get("contatos", {})
		for chave in contatos_salvos.keys():
			var dono_do_contato := int(str(chave))
			if bool(contatos_salvos[chave]) and dono_do_contato > DONO_DA_VEZ \
					and dono_do_contato < jogadores.size():
				contatos[dono_do_contato] = true
	else:
		for dono_antigo in range(DONO_RIVAL, jogadores.size()):
			contatos[dono_antigo] = true
	_mudo = true
	_recalcular_visao()
	_mudo = false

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
			"progresso": _progresso_do_salvo(p.get("progresso", {})),
			"concluidas": _lista_de_strings(p.get("concluidas", [])),
		}

	# Era dourada e grandes pessoas: arquivo anterior à fatia B não tem nenhuma das duas chaves, e a
	# ausência quer dizer partida sem era e sem pessoa, que é a verdade daquela partida. Chave de
	# dono chega em texto do arquivo e inteira do retrato em memória, então str() serve para os dois.
	douradas = {}
	var douradas_salvas: Dictionary = novo.get("douradas", {})
	for chave_dourada in douradas_salvas.keys():
		if typeof(douradas_salvas[chave_dourada]) != TYPE_DICTIONARY:
			continue
		var dourada_salva: Dictionary = douradas_salvas[chave_dourada]
		douradas[int(str(chave_dourada))] = {
			"turnos": maxi(0, int(dourada_salva.get("turnos", 0))),
			"quantas": maxi(0, int(dourada_salva.get("quantas", 0))),
			"desde": int(dourada_salva.get("desde", -1)),
		}
	grandes = {}
	var grandes_salvas: Dictionary = novo.get("grandes", {})
	for chave_grande in grandes_salvas.keys():
		if typeof(grandes_salvas[chave_grande]) != TYPE_DICTIONARY:
			continue
		var grande_salva: Dictionary = grandes_salvas[chave_grande]
		var nascidos_salvos: Dictionary = grande_salva.get("nascidos", {})
		var pontos_salvos: Dictionary = grande_salva.get("pontos", {})
		var maos := []
		for bruto_mao in grande_salva.get("disponiveis", []):
			if typeof(bruto_mao) != TYPE_DICTIONARY:
				continue
			var pessoa: Dictionary = bruto_mao
			var tipo_da_pessoa := String(pessoa.get("tipo", ""))
			if tipo_da_pessoa == "":
				continue
			maos.append({"tipo": tipo_da_pessoa, "turno": int(pessoa.get("turno", 0))})
		var generais := []
		for bruto_general_salvo in grande_salva.get("generais", []):
			if typeof(bruto_general_salvo) != TYPE_DICTIONARY:
				continue
			var general_salvo: Dictionary = bruto_general_salvo
			var casa_bruta = general_salvo.get("tile", null)
			var casa := _ponto(casa_bruta)
			generais.append({"tipo": "general", "turno": int(general_salvo.get("turno", 0)), "tile": casa})
		grandes[int(str(chave_grande))] = {
			"pontos": {
				"artista": maxi(0, int(pontos_salvos.get("artista", 0))),
				"cientista": maxi(0, int(pontos_salvos.get("cientista", 0))),
				"general": maxi(0, int(pontos_salvos.get("general", 0))),
			},
			"nascidos": {
				"artista": maxi(0, int(nascidos_salvos.get("artista", 0))),
				"cientista": maxi(0, int(nascidos_salvos.get("cientista", 0))),
				"general": maxi(0, int(nascidos_salvos.get("general", 0))),
			},
			"disponiveis": maos,
			"generais": generais,
			"sequencia": maxi(0, int(grande_salva.get("sequencia", 0))),
		}

	# Bárbaros: acampamentos e a opção de mapa. Arquivo anterior à fatia C não tem nenhuma das
	# duas chaves, e a ausência quer dizer partida sem bárbaro, que é a verdade daquele save.
	acampamentos = []
	for bruto_acampamento in novo.get("acampamentos", []):
		if typeof(bruto_acampamento) != TYPE_DICTIONARY:
			continue
		var acampamento: Dictionary = bruto_acampamento
		var casa := _dict_para_tile(acampamento.get("tile", {}))
		var era := String(acampamento.get("era", ""))
		if not mapa.existe(casa) or not BARBAROS.existe_era(era):
			continue
		acampamentos.append({
			"id": int(acampamento.get("id", 0)),
			"tile": casa,
			"era": era,
			"turno_da_unidade": int(acampamento.get("turno_da_unidade", 0)),
		})
	barbaros_furiosos = bool(novo.get("barbaros_furiosos", false))
	# Dificuldade: o arquivo manda, e o que faltar ou não for nível conhecido volta ao normal.
	# A leitura passa pela mesma função da partida nova, então um save com texto estragado não
	# vira nível inventado.
	dificuldade_do_rival = IA_RIVAL.dificuldade_de_configuracao(novo.get("dificuldade", ""))

	# Cidades-estado: as oito voltam com a casa, o território, a vida e a guarnição, e a memória do
	# jogador (influência, avistadas, missões) volta junto. Arquivo anterior à fatia C não tem
	# nenhuma das quatro chaves, e a ausência quer dizer partida sem cidade-estado, que é a verdade
	# daquele save; a partida carregada não inventa oito cidades que não estavam lá.
	cidades_estado = []
	for bruto_ce in novo.get("cidades_estado", []):
		if typeof(bruto_ce) != TYPE_DICTIONARY:
			continue
		var ce_salva: Dictionary = bruto_ce
		var casa_da_ce: Vector2i = _dict_para_tile(ce_salva.get("tile", {}))
		var tipo_da_ce := String(ce_salva.get("tipo", ""))
		if not mapa.existe(casa_da_ce) or not CIDADES_ESTADO.existe_tipo(tipo_da_ce):
			continue
		var territorio := []
		for casa_territorio in ce_salva.get("territorio", []):
			var casa_valida := _dict_para_tile(casa_territorio)
			if mapa.existe(casa_valida):
				territorio.append(casa_valida)
		var contador := {}
		var contador_salvo: Dictionary = ce_salva.get("contador", {})
		for chave_dono in contador_salvo.keys():
			contador[int(str(chave_dono))] = int(contador_salvo[chave_dono])
		cidades_estado.append({
			"id": int(ce_salva.get("id", 0)),
			"tipo": tipo_da_ce,
			"nome": String(ce_salva.get("nome", "")),
			"tile": casa_da_ce,
			"territorio": territorio,
			"vida": maxi(1, int(ce_salva.get("vida", 0))),
			"guarnicao": int(ce_salva.get("guarnicao", -1)),
			"contador": contador,
		})
	ce_influencia = {}
	var influencia_salva: Dictionary = novo.get("ce_influencia", {})
	for chave_dono in influencia_salva.keys():
		var por_ce_salvo: Dictionary = influencia_salva[chave_dono]
		var por_ce := {}
		for chave_ce in por_ce_salvo.keys():
			por_ce[int(str(chave_ce))] = float(por_ce_salvo[chave_ce])
		ce_influencia[int(str(chave_dono))] = por_ce
	ce_conhecidas = {}
	var conhecidas_salvas: Dictionary = novo.get("ce_conhecidas", {})
	for chave_ce in conhecidas_salvas.keys():
		ce_conhecidas[int(str(chave_ce))] = bool(conhecidas_salvas[chave_ce])
	ce_missoes = {}
	var missoes_salvas: Dictionary = novo.get("ce_missoes", {})
	for chave_ce in missoes_salvas.keys():
		var missao_salva: Dictionary = missoes_salvas[chave_ce]
		var tipo_missao := String(missao_salva.get("tipo", ""))
		var concluida := bool(missao_salva.get("concluida", false))
		var missao := {
			"tipo": tipo_missao,
			"progresso": int(missao_salva.get("progresso", 0)),
			"concluida": concluida,
		}
		if tipo_missao == "recurso":
			# A missão de recurso compara o conjunto conectado de agora com o da revelação.
			# Sem essa memória, o primeiro turno depois de carregar comparava com o vazio,
			# concluía sozinha e dava +8 de influência e o aviso de missão cumprida de novo.
			# Arquivo antigo sem a chave recebe como base o conjunto de agora, que é o mais
			# perto da revelação que ele permite saber; o que for conectado depois conclui.
			var conectados_salvos: Variant = missao_salva.get("conectados", null)
			if typeof(conectados_salvos) == TYPE_DICTIONARY:
				missao["conectados"] = _conectados_do_arquivo(conectados_salvos)
			elif not concluida:
				missao["conectados"] = _recursos_conectados(DONO_DA_VEZ)
		ce_missoes[int(str(chave_ce))] = missao

	eventos = []
	for e in novo.get("eventos", []):
		eventos.append(Dictionary(e).duplicate(true))
	# Guerra entre os outros povos e eliminados: arquivo antigo não tem nenhum dos dois, e a
	# partida volta sem guerra antiga e sem eliminado, que é o que ele sabia até aqui.
	guerras_dos_outros = {}
	var guerras_salvas: Dictionary = novo.get("guerras_dos_outros", {})
	for chave_guerra in guerras_salvas.keys():
		if typeof(guerras_salvas[chave_guerra]) != TYPE_DICTIONARY:
			continue
		var par_salvo: Dictionary = guerras_salvas[chave_guerra]
		guerras_dos_outros[String(chave_guerra)] = {
			"desde": int(par_salvo.get("desde", turno)),
			"ultimo_golpe": int(par_salvo.get("ultimo_golpe", turno)),
		}
	eliminados = []
	for bruto_eliminado in novo.get("eliminados", []):
		eliminados.append(int(bruto_eliminado))

	# Povos e líderes: o save antigo não trazia o povo nem o líder do jogador, e nesse caso a
	# semente decide, que é o que ele era. O save novo trazia os dois, e o arquivo manda, senão
	# carregar partida de outro povo mostrava a civilização errada na lista de produção.
	var povo_salvo := povo_do_dado(String(novo.get("povo_jogador", "")))
	var meu_lider_salvo := String(novo.get("lider_jogador", ""))
	var lider_salvo := String(novo.get("lider", ""))
	if povo_salvo == "":
		_escolher_lider()
	else:
		povo_jogador = povo_salvo
		lider_jogador = meu_lider_salvo
		if not lideres.has(lider_jogador) or povo_do_lider(lider_jogador) != povo_jogador:
			lider_jogador = _lider_padrao(povo_jogador)
	# Oponentes, na ordem dos donos. Sem a lista (save de dois donos, ou arquivo anterior a ela),
	# o oponente 1 é o povo do líder salvo; sem líder salvo, o sorteio da semente cobre, que é o
	# caminho de antes de existir lista de oponentes.
	var oponentes_do_arquivo: Array[String] = []
	for bruto in _lista_de_strings(novo.get("oponentes", [])):
		var nacao := povo_do_dado(String(bruto))
		if nacao == "" or nacao == povo_jogador or oponentes_do_arquivo.has(nacao):
			continue
		oponentes_do_arquivo.append(nacao)
	if oponentes_do_arquivo.is_empty():
		var nacao_do_lider := povo_do_lider(lider_salvo) if lideres.has(lider_salvo) else ""
		if nacao_do_lider != "" and nacao_do_lider != povo_jogador:
			oponentes_do_arquivo.append(nacao_do_lider)
		else:
			var ids := lideres_para_escolha_ids()
			if not ids.is_empty():
				var indice := absi(semente) % ids.size()
				var sorteado := String(ids[indice])
				var outro := sorteado if sorteado != povo_jogador else String(ids[(indice + 1) % ids.size()])
				if outro != povo_jogador:
					oponentes_do_arquivo.append(outro)
	oponentes = oponentes_do_arquivo
	# Arquivo cortado, com menos oponentes do que donos: o que falta sai do sorteio, para nenhum
	# dono da IA ficar sem povo e sem relação. E arquivo com oponentes demais perde o excedente,
	# porque dono que não existe não joga.
	var quantos_da_ia := maxi(0, jogadores.size() - 1)
	while oponentes.size() < quantos_da_ia:
		var antes := oponentes.size()
		for nacao_bruta in _oponentes_do_sorteio(povo_jogador, quantos_da_ia):
			if oponentes.size() >= quantos_da_ia:
				break
			if not oponentes.has(String(nacao_bruta)):
				oponentes.append(String(nacao_bruta))
		if oponentes.size() == antes:
			break
	while oponentes.size() > quantos_da_ia:
		oponentes.remove_at(oponentes.size() - 1)
	# O líder do dono 1 é o que veio no arquivo quando ele é da nação do oponente 1; qualquer
	# outra coisa volta para o líder padrão daquela nação.
	lider_atual = ""
	if lider_salvo != "" and lideres.has(lider_salvo) and povo_do_lider(lider_salvo) == povo_do_dono(DONO_RIVAL):
		lider_atual = lider_salvo
	else:
		lider_atual = lider_do_dono(DONO_RIVAL)
	# Uma relação por dono da IA. O dono 1 usa o campo `relacao` antigo quando ele existe: é o que
	# faz o save de dois donos voltar com a relação que ele tinha, e não com uma relação neutra.
	var relacoes_do_arquivo: Dictionary = novo.get("relacoes", {})
	var relacao_um: Dictionary = novo.get("relacao", {})
	relacoes = {}
	for dono in range(DONO_RIVAL, numero_de_donos()):
		# Nome próprio: `salva` já é o dicionário da pesquisa no alto desta função e o GDScript
		# não aceita uma variável de dentro do laço com o mesmo nome de uma de fora.
		var relacao_salva: Dictionary = {}
		if relacoes_do_arquivo.has(dono):
			relacao_salva = relacoes_do_arquivo[dono]
		elif relacoes_do_arquivo.has(str(dono)):
			relacao_salva = relacoes_do_arquivo[str(dono)]
		elif dono == DONO_RIVAL:
			relacao_salva = relacao_um
		var lider_do_outro := lider_do_dono(dono)
		if lider_do_outro == "":
			relacoes[dono] = {}
		elif relacao_salva.is_empty():
			relacoes[dono] = DIPLOMACIA.nova_relacao(lider_do_outro, turno)
		else:
			relacoes[dono] = _relacao_do_arquivo(relacao_salva, lider_do_outro, turno)
	relacao = relacoes.get(DONO_RIVAL, {})

	var maior := 0
	for u in unidades:
		maior = maxi(maior, int(u.id))
	for c in cidades:
		maior = maxi(maior, int(c.id))
	_proximo_id = maxi(int(novo.get("proximo_id", 1)), maior + 1)
	return not jogadores.is_empty() and not unidades.is_empty()
