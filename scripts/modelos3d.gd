extends RefCounted
# Vista das unidades e do cenario. A peca autoral em ferramentas/forma entrega so a geometria
# (assets/modelos/<arquetipo>.glb, gerada por `npx forma-3d`); a cor, o material e o assentamento
# no hexagono sao do jogo. Nada aqui decide regra: o modelo de simulacao diz qual unidade existe,
# esta vista so sabe com que forma ela aparece. A mesma familia desenha a melhoria de terreno
# erguida na casa: PECA_DA_MELHORIA e a unica tabela que junta o id de data/sim/melhorias.json ao
# arquetipo que aparece no mapa.
#
# A cor nao vem de textura nem de tabela de arte: sai de uma regra legivel, medida na propria
# malha. Tampo mais claro que lateral, fundo escuro, e a faixa de time no alto da peca para a
# unidade se ler de quem e a quarenta pixels de distancia.

const ConstrucaoScript := preload("res://scripts/construcao.gd")

# Teto medido por peca, contado depois da conversao. Serve de portao: suite e provas de cena
# falham se uma peca nova estourar. Era 160, medido em 02/12/2026 nas nove pecas de entao, onde a
# unidade mais cara tinha 156 triangulos. Em 09/12/2026 o dono autorizou 800 por unidade para a
# peca modelada no Blender caber: as 23 pecas de forma somam 3.390 triangulos, a de Blender entra
# com 776, e peca acima de 800 continua falhando a suite.
const TETO_POR_UNIDADE := 1200
const TETO_CENARIO := 60

# Teto da infantaria, autorizado pelo dono em 10/12/2026. A infantaria e a peca que aparece em
# maior numero no mapa e a que mais precisa de perfil proprio: as 14 pecas do soldadinho mediam
# 15.428 triangulos no total em 10/12/2026 e, medidas a 40 pixels de altura, tres pares tinham a
# mesma silhueta (batedor e fundibulario com 1.000 de sobreposicao). Subir so a infantaria evita
# gastar orcamento nas 14 pecas de forma, que continuam em TETO_POR_UNIDADE.
const TETO_DE_INFANTARIA := 2500
const PECAS_DE_INFANTARIA := [
	"arqueiro", "arqueiro_longo", "atlatlista", "batedor", "besteiro", "civil", "colono",
	"espadachim", "fundibulario", "fuzileiro", "guerreiro", "legiao", "mosquete", "piqueiro",
]


static func teto_da_peca(peca: String) -> int:
	if PECAS_DE_INFANTARIA.has(peca):
		return TETO_DE_INFANTARIA
	return TETO_POR_UNIDADE

# Textura compartilhada das unidades, autorizada pelo dono em 09/12/2026 junto com o teto de 800.
# Sai uma imagem de 256 por 256 gerada uma vez em memoria, com grão entre 0,70 e 1,00, aplicada em
# triplanar porque peça vinda de GLB não traz coordenada de textura: nenhuma das 23 tem UV. O grão
# é seno de frequência inteira sobre o lado, então a emenda do tile fecha exata, sem costura.
const TEXTURA_LADO := 256
const TEXTURA_GRAO := 0.16
const TEXTURA_ESCALA := 6.0
const TEXTURA_ENCONTRO := 0.06

# Classe de cada arquetipo. A altura e cobrada por classe, e nao numa faixa unica para tudo:
# soldado a pe, montaria, maquina de cerco, casco e enfeite nao competem entre si. A faixa unica
# de 0.40 a 0.85 que existia aqui deixava passar montaria da altura de soldado e casco da
# largura de homem. Medido em 07/12/2026: ver docs/estudio/60-modelos-3d.md.
const CLASSE := {
	"guerreiro": "combate",
	"espadachim": "combate",
	"legiao": "combate",
	"piqueiro": "combate",
	"batedor": "combate",
	"fundibulario": "combate",
	"lanceiro": "combate",
	"arqueiro": "combate",
	"besteiro": "combate",
	"arqueiro_longo": "combate",
	"atlatlista": "combate",
	"mosquete": "combate",
	"fuzileiro": "combate",
	"civil": "civil",
	"colono": "civil",
	"montado": "montado",
	"cavalo_leve": "montado",
	"cerco": "cercado",
	"galera": "naval",
	"veleiro": "naval",
	"aereo": "aereo",
	"helice": "aereo",
	"drone": "aereo",
	"blindado": "blindado",
	"elefante": "elefante",
	"carro": "carro",
	"mecha": "mecha",
	"canhao": "canhao",
	"arvore": "cenario",
	"rocha": "cenario",
	"fazenda": "cenario",
	"mina": "cenario",
	"serraria": "cenario",
	"pasto": "cenario",
	"estrada": "cenario",
	"porto": "cenario",
}

# Faixa de altura pintada por classe, em unidade de jogo (antes da escala da cena, 1.28). A
# montaria tem de passar o soldado a pe mais alto, que hoje mede 0.80, e o casco com mastro fica
# na faixa do navio em vez de na faixa de infante. O aereo e a unica classe baixa e chata: a peca e
# um planador de 0.30 de altura, e quem diz que ela nao esta no chao e o deslocamento vertical da
# vista mais a sombra no tampo, nao a altura da malha. Medido em 08/12/2026 nas duas pecas novas:
# jato 0.30, helicoptero 0.31.
const FAIXA_DE_ALTURA := {
	"combate": Vector2(0.75, 0.82),
	"civil": Vector2(0.72, 0.80),
	"montado": Vector2(0.85, 0.95),
	"cercado": Vector2(0.42, 0.55),
	"naval": Vector2(0.70, 0.80),
	"aereo": Vector2(0.28, 0.42),
	"blindado": Vector2(0.26, 0.40),
	"elefante": Vector2(0.88, 0.98),
	"carro": Vector2(0.64, 0.76),
	"mecha": Vector2(0.84, 0.96),
	"canhao": Vector2(0.46, 0.56),
	"cenario": Vector2(0.15, 0.50),
}

# Altura de voo das pecas aereas, em unidade de jogo (a mesma do mundo antes da escala da cena). A
# classe aerea e a unica que nao assenta no tampo: no forma a peca nasce com a base em y=0 como as
# outras, e quem levanta a peca no mapa e a vista. Sem esse deslocamento o jato le como maquete
# pousada no tile e a unica dica de que aquela unidade voa some. Escolhido em 08/12/2026 na captura a
# 2560x1440: 0.20 poe a base da peca acima da sombra que o sol projeta no tampo, e a peca com alarme
# de vida continua dentro da faixa de altura do tile.
const DESLOCAMENTO_AEREO := 0.20

# Sombra no tampo das pecas aereas, o segundo sinal de que a peca voa. O sol da cena nao desenha
# sombra de unidade: medido em 08/12/2026 nas capturas do cavaleiro e do jato, o tampo fica limpo
# embaixo da peca mesmo com a chave de sombras ligada, porque a peca e pequena demais para o mapa de
# sombra de 90 unidades. Sem essa sombra o deslocamento vertical le como peca pintada mais alto no
# tile, e nao como peca no ar. O disco e redondo, achatado no eixo z porque a peca aerea e mais
# comprida do que larga, e tem duas coroas para a borda nao virar contorno de adesivo. O alfa alto
# compensa a metade do disco que fica escondida embaixo da peca (ver `material_da_sombra()`).
const SOMBRA_RAIO := 0.34
const SOMBRA_ACHATADA := 0.72
const SOMBRA_ALFA := 0.45
const SOMBRA_LADOS := 24
const SOMBRA_MIOLO := 0.85

# Para onde o disco anda. Centrado, ele deixava a peca voando com sombra debaixo dos pes, que le como
# peca pousada mais alta no tile, e nao como peca no ar. O sol da cena entra em (-48, -38) graus,
# entao a luz caminha para (+0.62, -0.79) no plano do chao e a sombra cai para esse lado, o oposto do
# sol. O disco anda um terco da projecao real: com 0.34 de altura media e o sol a 48 graus de
# inclinacao, a sombra verdadeira cairia a 0.31 do pe da peca, mais longe que o proprio raio do disco,
# e o contato sumia. 0.10 poe o lado escuro para fora sem soltar o disco de baixo da peca.
const SOMBRA_DESLOCAMENTO := 0.10

# Envelope (largura, profundidade) maxima por classe. O hexagono tem 0.87 de apotema, entao a
# peca mais larga (o carro de guerra, com 0.85) ainda fica com 0.43 de meia largura e nao
# encosta na fronteira do tile.
#
# A montaria, o cerco e o navio sao compridos de proposito no eixo x: a camera olha do sul com
# giro zero, e peca comprida em z chega na tela de proa. Medido em 08/12/2026 nas capturas: o
# cavalo de frente lia como soldado e o casco de proa lia como balde. Por isso a largura dessas
# tres classes passa da largura da infantaria, e a profundidade cai.
#
# O aereo entra na mesma regra pelo mesmo motivo: o jato mede 0.55 de comprimento contra 0.42 de
# envergadura, e o helicoptero 0.59 contra 0.26, entao os dois chegam de perfil na tela. O limite de
# 0.60 e o comprimento do jato com a deriva, e nao a envergadura, que cabe folgada.
const ENVELOPE := {
	"combate": Vector2(0.46, 0.63),
	"civil": Vector2(0.40, 0.63),
	"montado": Vector2(0.74, 0.32),
	"cercado": Vector2(0.42, 0.34),
	"naval": Vector2(0.56, 0.36),
	"aereo": Vector2(0.60, 0.46),
	"blindado": Vector2(0.62, 0.38),
	"elefante": Vector2(0.86, 0.44),
	"carro": Vector2(0.90, 0.34),
	"mecha": Vector2(0.52, 0.42),
	"canhao": Vector2(0.78, 0.40),
	"cenario": Vector2(0.45, 0.40),
}

# Escala relativa entre pecas, aplicada na conversao do GLB. O .forma entrega a forma no tamanho
# do autor e continua sendo a fonte; a proporcao que faz a peca ler no mapa e do jogo, como a
# cor. Medido em 07/12/2026: o montado vinha com 0.798 de altura, abaixo do lanceiro (0.800), e
# o casco com 0.300 de largura, a mesma de um soldado. As duas pecas chegavam sem silhueta de
# cavalo e de navio na distancia de jogo.
# Em 08/12/2026 a galera entra no lugar do barco com 1.20: o .forma entrega 0.617 de altura e
# 0.284 de boca, entao a 1.20 a peca chega a 0.740 de altura, 0.538 de comprimento e 0.341 de
# boca, dentro da faixa naval de 0.70 a 0.80 e do envelope de 0.56 por 0.36. O volume fica em
# 0.136, acima dos 0.123 que a prova exige.
# Em 08/12/2026 o elefante entrou com 1.10: o .forma entrega 0.84 de altura, e a 1.00 ele ficaria
# abaixo do cavalo (0.92 na escala de 1.15) apesar de ser a peca terrestre mais pesada. Com 1.10
# ele chega a 0.924 de altura e 0.814 de comprimento, o que ainda cabe no apotema de 0.87.
# Em 08/12/2026 o veleiro entra com 1.26: o .forma entrega 0.63 de altura, entao a peca chega a
# 0.794, ainda dentro da faixa naval de 0.70 a 0.80 e acima da galera (0.740). A altura e o que
# separa as duas pecas navais na tela, junto com o segundo mastro.
# Em 08/12/2026 o cavalo leve entra com 1.12: o .forma entrega 0.80 de altura, e a 1.00 ele
# ficaria abaixo da faixa de montaria (0.85 a 0.95). Com 1.12 chega a 0.896, dentro da faixa e
# abaixo do cavaleiro (0.918), que e o que separa o cavalo de hussardo do cavalo de armadura.
const ESCALA_POR_ARQUETIPO := {
	"montado": 1.15,
	"cavalo_leve": 1.12,
	"galera": 1.20,
	"veleiro": 1.26,
	"elefante": 1.10,
}

# Faixa de time: a partir de que altura relativa a cor do dono entra, e com que peso. O dono
# continua sendo lido do modelo, aqui so virou tinta.
# O corte era 0.58 e pintava 59% dos triangulos do colono: no mapa o colono ficava de barrete
# verde chapado e o guerreiro de cabeca verde, sem rosto. Com 0.86 a faixa pega so a coroa da
# cabeca e o topo do chapeu, que e onde o dono se le de longe, e o rosto volta a ter cor. Medido
# nos .glb em 10/12/2026: colono 493 de 832 triangulos na faixa com 0.58, 138 com 0.86 (16,6%,
# contra 59,3%); guerreiro 532 (52,0%) contra 118 (11,5%).
const FAIXA_DE_TIME := 0.86
const PESO_DE_TIME := 0.9
# A cor do dono em CORES_DONO ja e escura; multiplicar deixa a faixa na mesma familia de brilho
# do corpo, e nao um brilho de brinquedo em cima de um soldado apagado.
const ESCALA_DE_TIME := 0.50
# Palha do povo de trabalho. A cor do dono entra na faixa de time puxada para a palha, e e isso que
# faz o trabalhador e o colono lerem como povo de trabalho em vez de um soldado de cor. O peso mora
# aqui, e nao na vista: cor de peca e decisao do desenho, e a vista so entrega o dono. Hoje main.gd
# ainda faz o mesmo lerp de 0.45 no arquetipo civil antes de chamar a malha, entao o civil fica com
# peso 0.0 para nao somar dois banhos; quando essa linha da vista sair, o peso do civil vira 0.45
# (o colono ja nasce com 0.45, que e o mesmo banho do trabalhador, e o prato de posse continua
# usando a cor do dono pura, porque quem identifica o dono e o prato e nao a faixa).
const PALHA := Color(0.95, 0.88, 0.62)
const PESO_DA_PALHA := {
	"civil": 0.0,
	"colono": 0.45,
}

# Peca com cor autoral nao pode ser repintada: a legiao tem tunica vermelha, aco e ouro, e a regra
# de faixa antiga, de 0.58 com peso 0.9, apagava tudo isso e ainda cortava o escudo no meio. Nela a
# faixa vira um corte reto no alto, e so no alto: a crista e o capacete dizem de quem e a unidade e o resto
# da peca guarda o material inteiro. O corte e reto de proposito, e nao um banho que sobe suave,
# porque banho no corpo inteiro entra na media da faixa de baixo e desmancha a separacao entre o
# alto e o pe (medido em 09/12/2026: com banho de 0.05 o pe da legiao ficava a 0.097 da cor do dono
# e o alto a 0.133, ou seja o pe parecia mais time que o alto). Peso 1.0 no alto: o capacete e
# exatamente a cor do dono, e o teste _conferir_cor_autoral cobra isso nas duas cores de dono.
const FAIXA_DE_TIME_AUTORAL := 0.86
const PESO_DE_TIME_AUTORAL := 1.0
# Teto de brilho da cor autoral, em linear. O ganho so age quando a paleta passa daqui, entao
# paleta inteira abaixo de 0.88 chega na tela exatamente como saiu do Blender. Com 0.50 a peca
# continuava escura: no mapa a luz de lateral e fraca (o sol bate no tampo) e a cor de vertice
# entrava na tela com 37% do albedo, que e o que fazia todo soldado parecer preto.
const GANHO_MAXIMO := 0.88

# Tinta base por arquetipo, em cor linear. Calibrada na luz da cena (sol 1.25 mais ambiente 0.42):
# a cor de vertice e linear e a luz multiplica, entao 0.24 de tinta chega a tela perto de branco.
# Medido em 02/12/2026: com 0.24 o soldado saia da mesma cor da parede da cidade. A faixa util e
# 0.03 a 0.13: acima de 0.2 estoura, abaixo de 0.02 vira silhueta preta. As tres pecas aereas entram
# no terco de baixo (0.06) porque quase toda a face delas e tampo, e o tampo leva FATOR_DE_TOPO: com
# a tinta da infantaria a asa e o rotor estouravam para cinza claro no tile de areia, medido em
# 08/12/2026 nas capturas do jogo.
const TINTA := {
	"guerreiro": Color(0.105, 0.098, 0.086),
	"espadachim": Color(0.108, 0.104, 0.096),
	"legiao": Color(0.106, 0.100, 0.088),
	"piqueiro": Color(0.104, 0.102, 0.090),
	"batedor": Color(0.118, 0.104, 0.082),
	"fundibulario": Color(0.112, 0.100, 0.078),
	"lanceiro": Color(0.100, 0.100, 0.092),
	"arqueiro": Color(0.086, 0.100, 0.076),
	"besteiro": Color(0.096, 0.092, 0.070),
	"arqueiro_longo": Color(0.080, 0.104, 0.080),
	"atlatlista": Color(0.104, 0.088, 0.060),
	"mosquete": Color(0.092, 0.094, 0.090),
	"fuzileiro": Color(0.070, 0.086, 0.124),
	"civil": Color(0.120, 0.108, 0.080),
	# O colono ganhou peca propria em 10/12/2026 e a tinta ficou faltando aqui: a peca caia no
	# padrao claro (0.24, 0.22, 0.19) do get abaixo, o dobro do brilho do trabalhador, e saia
	# branca no tile. A cor fica na mesma familia do civil, um tico mais quente, e a palha dele
	# entra pela faixa de time (PESO_DA_PALHA), que e o mesmo lugar onde o trabalhador recebe a
	# palha hoje.
	"colono": Color(0.118, 0.106, 0.076),
	"montado": Color(0.110, 0.096, 0.078),
	"cavalo_leve": Color(0.100, 0.094, 0.086),
	"cerco": Color(0.094, 0.080, 0.062),
	"galera": Color(0.072, 0.064, 0.050),
	"veleiro": Color(0.076, 0.068, 0.052),
	"aereo": Color(0.040, 0.044, 0.052),
	"helice": Color(0.058, 0.068, 0.058),
	"drone": Color(0.052, 0.056, 0.060),
	"blindado": Color(0.055, 0.062, 0.048),
	"elefante": Color(0.062, 0.058, 0.050),
	"carro": Color(0.055, 0.052, 0.046),
	"mecha": Color(0.056, 0.054, 0.048),
	"canhao": Color(0.058, 0.056, 0.046),
	"arvore": Color(0.030, 0.062, 0.026),
	"rocha": Color(0.082, 0.079, 0.072),
	# A melhoria de terreno entra como cenario, nao como unidade: madeira e palha na fazenda e na
	# serraria, pedra na mina. Ficam na mesma faixa de brilho da arvore e da rocha, porque dividem o
	# mesmo tampo e a mesma luz de mapa.
	"fazenda": Color(0.086, 0.070, 0.046),
	"mina": Color(0.070, 0.068, 0.062),
	"serraria": Color(0.078, 0.062, 0.042),
	# As tres obras da fatia 11 seguem a mesma faixa das outras melhorias: pasto e palha seca, a
	# estrada e o chao mais claro do mapa (e isso que a separa da grama na leitura), e o porto e
	# madeira curada com o azulado do cais molhado.
	"pasto": Color(0.074, 0.078, 0.040),
	"estrada": Color(0.092, 0.085, 0.070),
	"porto": Color(0.062, 0.068, 0.072),
}

# Fator da regra por direcao da face. A luz da cena e forte e a cor de vertice e linear: sem esta
# separacao o tampo e a lateral chegam com o mesmo brilho e a peca vira um borrao.
const FATOR_DE_TOPO := 1.45
const FATOR_DE_LATERAL := 1.0
const FATOR_DE_FUNDO := 0.42

# Os vinte e seis ids de data/sim/unidades.json em vinte e tres arquetipos. Mesma ideia da cidade: o
# catalogo cresce, a forma nao precisa crescer junto. As duas pecas aereas sao a oitava e a nona do
# mapa e entraram em 08/12/2026: ate entao o jato, o helicoptero e o drone desenhavam o arqueiro.
# O blindado e o decimo: ate 08/12/2026 o carro de combate desenhava o cavalo. O elefante e o
# decimo primeiro e o carro de guerra o decimo segundo, no mesmo dia: ate entao o elefante de
# guerra e o carro de guerra desenhavam o mesmo cavalo do cavaleiro. O mecha e o decimo terceiro:
# ate 08/12/2026 ele desenhava a catapulta, que e a peca do cerco, sem nenhuma leitura de maquina
# articulada. O desenho de frente foi medido em 08/12/2026 e ficou ruim: a camera olha de cima, com 52
# graus, entao a peca e lida pelo tampo e nao pela frente. Virou um andarilho de quatro pernas abertas
# para os cantos, que de cima mostra uma planta que nenhuma outra peca do catalogo tem. O canhao e
# o decimo quarto, e sai do cerco no mesmo dia: a bombarda e a artilharia desenhavam a catapulta, e a
# catapulta e a peca de braco, nao de tubo. A peca de tubo fica baixa e comprida, com o eixo e as duas
# rodas em uma ponta e a boca reforcada na outra, entao de cima ela le como um T deitado. O veleiro
# e o decimo quinto, e sai do barco, que a galera substituiu: a caravela e a nau, as duas navais de
# vela redonda, desenhavam o barco, que tem escudo na borda e um mastro so. O veleiro tem casco de
# convoo com castelo de popa e dois mastros com duas velas, e a boca e mais estreita que a da
# galera, entao de cima ele mostra dois panos ao longo do casco em vez de um pano no meio. O mosquete e o decimo sexto, e sai do arqueiro:
# o mosqueteiro e o fuzileiro, as duas unidades de arma de fogo, desenhavam o arco recurvo e o capuz
# do arqueiro, e a infantaria moderna desenhava o escudo e a lanca do guerreiro. O mosquete tem helmo
# de aba curta, mochila atras e o fuzil comprido atravessado no peito, que de cima e uma linha reta
# saindo do ombro. A familia de infantaria fica com tres desenhos: escudo e lanca, arco e capuz, e
# fuzil e mochila. O cavalo leve e o decimo setimo, e sai do guerreiro: o hussardo e o guarda
# imperial, as duas unidades montadas que nao eram o cavaleiro, apareciam no mapa como soldado a
# pe com escudo. A peca usa o mesmo cavalo de perfil do montado, com manta curta, shako alto no
# lugar do elmo e o sabre erguido na diagonal para tras: de cima o sabre vira uma faixa clara
# atravessada, que nenhuma outra peca do catalogo tem. A galera e a decima oitava peca e a
# primeira que substitui uma peca em vez de sair dela: o trirreme e a galera desenhavam o barco,
# que tinha escudo na borda e um pano so, e o barco saiu do catalogo. O casco de convoo baixo, os
# tres pares de remo de cada lado e a vela latina de hipotenusa na diagonal passam a ser a peca
# naval antiga, na frente do veleiro, que e a de dois mastros e vela redonda. De cima a galera
# mostra o banco de remos atravessado e o bico do esporao, que nenhuma outra peca tem. O drone e a
# decima nona peca, e a primeira que separa duas unidades que dividiam a mesma malha: ate 08/12/2026
# o drone de combate desenhava o jato, e as duas unidades aereas chegavam iguais no mapa. A asa reta
# de 0.44 de envergadura contra a asa em delta de 0.42 do jato separa as silhuetas a distancia de
# jogo, e a helice impulsora e o sensor sob o nariz sao pecas que nenhuma outra unidade tem.
const ARQUETIPO := {
	"guerreiro": "guerreiro",
	"batedor": "batedor",
	"fundibulario": "fundibulario",
	"espadachim": "espadachim",
	"piqueiro": "piqueiro",
	"hussardo": "cavalo_leve",
	"infantaria": "mosquete",
	"lanceiro": "lanceiro",
	"arqueiro": "arqueiro",
	"besteiro": "besteiro",
	"mosqueteiro": "mosquete",
	"jato": "aereo",
	"drone_de_combate": "drone",
	"helicoptero": "helice",
	# O colono ganhou peca propria em 10/12/2026: o dono pediu modelo diferente do trabalhador,
	# e a trouxa no ombro separa os dois a 40 px.
	"colono": "colono",
	"trabalhador": "civil",
	"cavaleiro": "montado",
	"cavalaria_leve": "montado",
	"blindado": "blindado",
	"catapulta": "cerco",
	"bombarda": "canhao",
	"artilharia": "canhao",
	"mecha": "mecha",
	"trirreme": "galera",
	"galera": "galera",
	"caravela": "veleiro",
	# As oito unidades exclusivas de data/sim/unidades-exclusivas.json entram no mesmo
	# arquetipo da base que elas substituem, com o desvio que a peça pede: o carro de guerra,
	# o elefante de guerra, a nau e o guarda imperial tem peça própria desde 08/12/2026, o
	# resto segue a forma da base.
	"carro_de_guerra": "carro",
	"legiao": "legiao",
	"arqueiro_de_pluma": "atlatlista",
	"fuzileiro": "fuzileiro",
	"nau": "veleiro",
	"elefante_de_guerra": "elefante",
	"arqueiro_longo": "arqueiro_longo",
	"guarda_imperial": "cavalo_leve",
	# Os oito tipos de barbaro da fatia C8 (scripts/sim/barbaros.gd) nao estao em
	# data/sim/unidades.json, mas nascem no mapa como qualquer peca e precisam de malha: sem esta
	# linha o desenho cai no marcador generico de 3456 triangulos, que estoura o teto da peca e
	# nao usa o material unico do mapa. Cada barbaro veste o arquetipo da unidade da mesma funcao
	# (o saqueador como guerreiro, o pirata como galera, o corsario como veleiro, o miliciano e o
	# guerrilheiro como fuzileiro, o insurgente como mosquete, o mercenario como espadachim e o
	# saqueador sintetico como drone), entao nenhuma malha nova entra no projeto.
	"saqueador": "guerreiro",
	"pirata": "galera",
	"mercenario": "espadachim",
	"corsario": "veleiro",
	"insurgente": "mosquete",
	"guerrilheiro": "fuzileiro",
	"miliciano": "fuzileiro",
	"saqueador_sintetico": "drone",
}

# Arquetipos que nao recebem faixa de time: cenario nao tem dono. A melhoria erguida tambem nao:
# ela e terreno, e quem diz de quem e a casa e a praca da cidade, nao uma faixa na peca.
const CENARIO := ["arvore", "rocha", "fazenda", "mina", "serraria", "pasto", "estrada", "porto"]

# A melhoria de terreno escolhe a peca que aparece na casa. A chave e o id de
# data/sim/melhorias.json e o valor e o arquetipo desenhado; hoje os dois nomes coincidem, e a
# tabela existe para essa coincidencia nao virar regra espalhada na vista. Fica aqui porque e o
# unico ponto que junta id de simulacao com nome de peca: jogo.gd nao sabe de desenho e a vista
# nao le data/sim.
const PECA_DA_MELHORIA := {
	"fazenda": "fazenda",
	"mina": "mina",
	"serraria": "serraria",
	"pasto": "pasto",
	"estrada": "estrada",
	"porto": "porto",
}

# Base de posse e de classe. Toda peca de unidade assenta num prato chato, do tamanho de um selo, e
# o prato fica na MESMA malha da peca: mesma superficie, mesmo material, sem no novo e sem segundo
# desenho na cena. O dono se le pela cor e a classe pela forma do prato. A cor do dono nao podia sair
# da _cor_da_face, porque la ela so entra na faixa de time e com ESCALA_DE_TIME 0.50 (a base ficaria
# escura demais e a distancia entre donos cairia): o prato tem caminho de tinta proprio, com a cor do
# dono inteira, o mesmo FATOR_DE_TOPO do tampo e sem ganho autoral. So peca de unidade ganha prato;
# cenario (arvore, rocha, melhoria) nao tem dono.
# A prova de forma e de giro mede a PEGADA do prato, so as faces de tampo com normal para cima, e nao a
# malha inteira: o aro de 0.018 e parede 3D vista de lado, e a faixa visivel dele encurta conforme a
# peca gira, entao ele mexeria na conta de area sem a marca de chao mudar. A area da malha inteira, com
# o aro, sai no log de tools/medir_leitura.gd ao lado da pegada e so como informacao. Medido em
# 11/12/2026 na janela de verdade, com a peca a 40 px de altura e a grade de 0,25 px: a malha inteira do
# prato cobre de 593 a 1704 px2 por classe. Pela mesma projecao, a pegada cobre de 500 a 1540 px2 e a
# menor distancia de Jaccard entre duas classes fica em 0,33; o aro responde pela diferenca entre as
# duas areas, de 70 a 170 px2, uns 5% a 18% da pegada.
# O raio maximo do contorno e 0.40, menor que o raio de dentro do anel de gasto (0.56), entao o prato
# nao encosta no anel. O prato nao entra na altura da peca: o topo dele fica em 0.018 e toda peca de
# unidade e mais alta que isso, entao altura() e a barra de vida nao mudam.
const BASE_ALTURA := 0.018
const BASE_LADOS := 24
# A marca e a classe da peca e a forma e o desenho da marca. A tabela por arquetipo e a regra
# congelada a partir de data/sim/unidades.json (classe e alcance) pela funcao marca_da_unidade, e a
# suite refaz a conta a partir do json e cobra a igualdade, para a tabela nao virar verdade propria.
# Limite honesto, que nao tem conserto no prato: atlatlista e besteiro sao as duas de distancia,
# entao o prato separa a legiao dessas pecas, nao o par entre elas; e mosquete e fuzileiro leem como
# corpo porque o alcance deles no json e 1, e o prato nao tem como saber que sao de fogo.
const MARCA_POR_ARQUETIPO := {
	"aereo": "aereo",
	"arqueiro": "distancia",
	"arqueiro_longo": "distancia",
	"atlatlista": "distancia",
	"batedor": "corpo",
	"besteiro": "distancia",
	"blindado": "corpo",
	"canhao": "cerco",
	"carro": "montado",
	"cavalo_leve": "montado",
	"cerco": "cerco",
	"civil": "civil",
	"colono": "civil",
	"drone": "aereo",
	"elefante": "montado",
	"espadachim": "corpo",
	"fundibulario": "distancia",
	"fuzileiro": "corpo",
	"galera": "naval",
	"guerreiro": "corpo",
	"helice": "aereo",
	"lanceiro": "corpo",
	"legiao": "corpo",
	"mecha": "distancia",
	"montado": "montado",
	"mosquete": "corpo",
	"piqueiro": "corpo",
	"veleiro": "naval",
}
# O contorno de cada marca, no plano xz da peca e no raio local. A area projetada de cada forma e o
# que separa as classes a 40 px, entao a medida e o desenho: o disco e o anel do naval ocupam o
# prato inteiro, o losango do civil e o triangulo do cerco sao os dois mais magros e ficam longe de
# tudo. "miolo" e o raio de dentro das estrelas e do anel.
const GEOMETRIA_DA_MARCA := {
	"corpo": {"forma": "disco", "raio": 0.32},
	"civil": {"forma": "losango", "raio": 0.255},
	"cerco": {"forma": "triangulo", "raio": 0.34},
	"montado": {"forma": "barra", "raio": 0.34},
	"naval": {"forma": "anel", "raio": 0.40, "miolo": 0.60},
	"aereo": {"forma": "seis_pontas", "raio": 0.40, "miolo": 0.50},
	"distancia": {"forma": "quatro_pontas", "raio": 0.32, "miolo": 0.36},
}

var _construcao = ConstrucaoScript.new()
var _malhas := {}
var _alturas := {}
var _ausentes := {}
var _sombra: ArrayMesh = null
var _material_da_sombra: StandardMaterial3D = null
var _material_da_unidade: StandardMaterial3D = null
var _textura_da_unidade: ImageTexture = null


func arquetipo_de(id_da_unidade: String) -> String:
	if ARQUETIPO.has(id_da_unidade):
		return String(ARQUETIPO[id_da_unidade])
	return ""


func arquetipo_da_melhoria(melhoria_id: String) -> String:
	# Peca que desenha a melhoria, ou "" quando o id nao tem desenho proprio (melhoria nova do
	# catalogo, casa limpa). Quem chama trata "" como casa sem peca, e nao como erro.
	if PECA_DA_MELHORIA.has(melhoria_id):
		return String(PECA_DA_MELHORIA[melhoria_id])
	return ""


func material_unico() -> StandardMaterial3D:
	# Um material só para as 23 peças de unidade, agora com textura. O da cidade continua sendo
	# outro, o de construcao.gd, que não tem textura e não muda por causa desta frente.
	if _material_da_unidade != null:
		return _material_da_unidade
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color.WHITE
	mat.roughness = 0.88
	# Especular baixo de proposito: a peca e pequena, o ceu e claro e o reflexo do ceu entrava como
	# um cinza neutro por cima da cor de vertice, que e o que apagava o soldado. Fosco, a cor
	# pintada e que manda no que aparece.
	mat.metallic_specular = 0.15
	mat.albedo_texture = textura_compartilhada()
	# Peça sem UV: o triplanar projeta o grão pelos três eixos em espaço local, e a mesma textura
	# serve às 23 peças sem coordenada nenhuma no GLB.
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3.ONE * TEXTURA_ESCALA
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_material_da_unidade = mat
	return _material_da_unidade


func textura_compartilhada() -> ImageTexture:
	# Gerada uma vez e presa no cache: quem desenha a cena pede sempre esta imagem, e a prova
	# compara o ponteiro para saber que é a mesma.
	if _textura_da_unidade != null:
		return _textura_da_unidade
	var lado := float(TEXTURA_LADO)
	var img := Image.create(TEXTURA_LADO, TEXTURA_LADO, true, Image.FORMAT_RGBA8)
	for y in TEXTURA_LADO:
		for x in TEXTURA_LADO:
			# Três senos de período inteiro sobre o lado: grosso em x, médio na diagonal e fino em y.
			# Cada termo fecha em x = 0 e x = lado, então o tile repete sem emenda.
			var grosso := sin(TAU * 2.0 * float(x) / lado) * sin(TAU * 3.0 * float(y) / lado)
			var medio := sin(TAU * 5.0 * float(x) / lado + 1.3) * cos(TAU * 4.0 * float(y) / lado + 0.7)
			var fino := sin(TAU * 13.0 * float(x) / lado) * sin(TAU * 11.0 * float(y) / lado)
			var soma := 0.45 * (0.5 + 0.5 * grosso) + 0.35 * (0.5 + 0.5 * medio)
			soma += 0.20 * (0.5 + 0.5 * fino)
			# O valor nunca passa de 1: a textura só escurece a cor do vértice, nunca estoura o branco.
			var v := 1.0 - TEXTURA_GRAO * soma
			img.set_pixel(x, y, Color(v, v, v, 1.0))
	# O Image.create com mipmaps ligado nasce com a cadeia de mip em preto, e nao com a media do
	# nivel 0. A 40 px de distancia o triplanar pede mip alto, entao a peca lia preta no mapa e
	# colorida so de perto, que foi o "soldadinho preto" de 09/12/2026. Gerar a cadeia aqui e o que
	# faz a peca manter a cor com a distancia.
	img.generate_mipmaps()
	_textura_da_unidade = ImageTexture.create_from_image(img)
	return _textura_da_unidade


func tem_faixa_de_time(arquetipo: String) -> bool:
	return not CENARIO.has(arquetipo)


func malha(arquetipo: String, cor_do_dono: Color) -> ArrayMesh:
	return _malha_de(arquetipo, cor_do_dono, true)


# A peca sem o prato de posse. E a malha que responde por caixa, altura e cor do corpo: o prato muda
# o chao da peca de proposito, e prova de caixa do corpo nao pode medir o prato junto.
func malha_do_corpo(arquetipo: String, cor_do_dono: Color) -> ArrayMesh:
	return _malha_de(arquetipo, cor_do_dono, false)


# So o prato, sem o corpo: e o que a ferramenta de leitura rasteriza a 40 px para medir area e
# distancia entre classes, e o que a suite mede de cor do dono. A malha de jogo e a malha(), com
# corpo e prato na mesma superficie.
func malha_da_base(arquetipo: String, cor_do_dono: Color) -> ArrayMesh:
	var chave := "base|%s|%s" % [arquetipo, cor_do_dono.to_html(false)]
	if _malhas.has(chave):
		return _malhas[chave]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_emitir_base(st, arquetipo, cor_do_dono)
	var prato := st.commit()
	if prato == null:
		prato = ArrayMesh.new()
	_malhas[chave] = prato
	return prato


func _malha_de(arquetipo: String, cor_do_dono: Color, com_base: bool) -> ArrayMesh:
	var chave := "%s|%s|%s" % ["peca" if com_base else "corpo", arquetipo, cor_do_dono.to_html(false)]
	if _malhas.has(chave):
		return _malhas[chave]
	var origem := _malha_do_glb(arquetipo)
	if origem == null:
		# Peca ausente nao derruba a cena: o mapa abre com a unidade invisivel e o registro fica
		# no log, porque sumir calado e pior que faltar uma peca.
		_malhas[chave] = ArrayMesh.new()
		return _malhas[chave]
	var pintada := _pintar(origem, arquetipo, cor_do_dono, com_base)
	_malhas[chave] = pintada
	return pintada


func triangulos(arquetipo: String, cor_do_dono := Color.WHITE) -> int:
	return malha(arquetipo, cor_do_dono).get_faces().size() / 3


func triangulos_do_corpo(arquetipo: String, cor_do_dono := Color.WHITE) -> int:
	return malha_do_corpo(arquetipo, cor_do_dono).get_faces().size() / 3


func triangulos_do_id(id_da_unidade: String, cor_do_dono := Color.WHITE) -> int:
	return triangulos(arquetipo_de(id_da_unidade), cor_do_dono)


# ---------------------------------------------------------------------------------------------
# Base de posse e de classe
#
# Limite honesto, que vale para o desenho e para a prova: o prato diz a CLASSE e o dono, nao a
# unidade. Duas unidades da mesma classe e de donos diferentes se separam por ele (a cor), mas duas
# unidades da mesma classe e do mesmo dono nao: atlatlista e besteiro sao as duas de distancia,
# entao o prato separa a legiao dessas pecas e nao o par entre elas, e mosquete e fuzileiro leem
# como corpo porque o alcance dos dois em data/sim/unidades.json e 1, mesmo sendo de fogo. Quem
# separa unidade de unidade continua sendo a forma da peca, que e o que o portao de silhueta mede.

func marca_de(arquetipo: String) -> String:
	# Peca de cenario nao tem dono, logo nao tem prato nem marca. Arquetipo fora da tabela devolve
	# vazio em vez de cair num padrao: prato de classe errada e pior que prato nenhum.
	if not tem_faixa_de_time(arquetipo):
		return ""
	return String(MARCA_POR_ARQUETIPO.get(arquetipo, ""))


func marca_da_unidade(classe_militar: String, classe_da_peca: String, alcance: int) -> String:
	# A regra que gerou MARCA_POR_ARQUETIPO, e o unico ponto do desenho que olha o catalogo: classe
	# da peca primeiro (quem e civil, quem navega, quem voa, quem monta, quem e de cerco), alcance
	# depois. O alcance e o unico campo do json que separa quem atira de quem encosta, e ele vale 1
	# para mosquete e fuzileiro, entao os dois ficam como corpo. A suite refaz esta conta a partir
	# dos dois json de unidade e cobra a tabela peca por peca, entao a regra nao pode divergir da
	# tabela sem a prova cair.
	if classe_da_peca.is_empty():
		return ""
	if classe_da_peca == "civil":
		return "civil"
	if classe_militar == "naval" or classe_da_peca == "naval":
		return "naval"
	if classe_da_peca == "aereo":
		return "aereo"
	if classe_da_peca in ["montado", "elefante", "carro"]:
		return "montado"
	if classe_da_peca in ["cercado", "canhao"]:
		return "cerco"
	if alcance >= 2:
		return "distancia"
	return "corpo"


func triangulos_da_base(arquetipo: String, cor_do_dono := Color.WHITE) -> int:
	return malha_da_base(arquetipo, cor_do_dono).get_faces().size() / 3


func contorno_da_marca(marca: String) -> PackedVector2Array:
	# Contorno no plano xz da peca, em raio local. O angulo cresce de +x para -z, que e o sentido
	# que faz o leque de topo nascer com a face para cima e a parede nascer para fora; o mesmo
	# sentido no contorno inteiro e o que dispensa normal invertida na hora de montar.
	var geo: Dictionary = GEOMETRIA_DA_MARCA.get(marca, {})
	var pontos := PackedVector2Array()
	if geo.is_empty():
		return pontos
	var raio := float(geo["raio"])
	var miolo := float(geo.get("miolo", 1.0))
	var forma := String(geo["forma"])
	match forma:
		"disco", "anel":
			for i in range(BASE_LADOS):
				var angulo := TAU * float(i) / float(BASE_LADOS)
				pontos.append(Vector2(cos(angulo) * raio, -sin(angulo) * raio))
		"losango":
			for ponto in [Vector2(1.0, 0.0), Vector2(0.0, -1.0), Vector2(-1.0, 0.0), Vector2(0.0, 1.0)]:
				pontos.append(ponto * raio)
		"triangulo":
			# Ponta para tras (-z), que e o sentido em que a peca anda na tela: a base de tres
			# lados e a mais estreita das sete e le de longe como cunha.
			for i in range(3):
				var angulo := PI * 0.5 + TAU * float(i) / 3.0
				pontos.append(Vector2(cos(angulo) * raio, -sin(angulo) * raio))
		"barra":
			# Octogono esticado em x: le como casco de montaria visto de cima, e nao como disco.
			for ponto in [Vector2(1.15, -0.35), Vector2(0.85, -0.52), Vector2(-0.85, -0.52), Vector2(-1.15, -0.35), Vector2(-1.15, 0.35), Vector2(-0.85, 0.52), Vector2(0.85, 0.52), Vector2(1.15, 0.35)]:
				pontos.append(ponto * raio)
		"seis_pontas", "quatro_pontas":
			var pontas := 6
			var fase := 0.0
			if forma == "quatro_pontas":
				pontas = 4
				fase = PI * 0.25
			for i in range(pontas * 2):
				var angulo := fase + PI * float(i) / float(pontas)
				var r := raio
				if i % 2 == 1:
					r = raio * miolo
				pontos.append(Vector2(cos(angulo) * r, -sin(angulo) * r))
	return pontos


func _emitir_base(st: SurfaceTool, arquetipo: String, cor_do_dono: Color) -> void:
	var marca := marca_de(arquetipo)
	if marca.is_empty():
		return
	var geo: Dictionary = GEOMETRIA_DA_MARCA.get(marca, {})
	if geo.is_empty():
		return
	var contorno := contorno_da_marca(marca)
	if contorno.size() < 3:
		return
	var cor_do_topo := _cor_da_base(Vector3.UP, cor_do_dono)
	var cor_da_parede := _cor_da_base(Vector3.RIGHT, cor_do_dono)
	var centro := Vector3(0.0, BASE_ALTURA, 0.0)
	if String(geo["forma"]) == "anel":
		# Anel: coroa de topo entre o contorno de fora e o de dentro, mais as duas paredes. O miolo
		# vazio e o que faz o prato do naval ler como casco visto de cima em vez de disco.
		var interno := PackedVector2Array()
		for ponto in contorno:
			interno.append(ponto * float(geo["miolo"]))
		for i in range(contorno.size()):
			var j := (i + 1) % contorno.size()
			var fora0 := Vector3(contorno[i].x, BASE_ALTURA, contorno[i].y)
			var fora1 := Vector3(contorno[j].x, BASE_ALTURA, contorno[j].y)
			var dentro0 := Vector3(interno[i].x, BASE_ALTURA, interno[i].y)
			var dentro1 := Vector3(interno[j].x, BASE_ALTURA, interno[j].y)
			_emitir_triangulo(st, fora0, fora1, dentro1, Vector3.UP, cor_do_topo)
			_emitir_triangulo(st, fora0, dentro1, dentro0, Vector3.UP, cor_do_topo)
		_emitir_parede(st, contorno, cor_da_parede, true)
		_emitir_parede(st, interno, cor_da_parede, false)
		return
	# Forma cheia: leque de topo a partir do centro mais a parede para fora. Sem tampa embaixo: a
	# peca assenta no tampo do hexagono e o fundo do prato nunca aparece, entao face para baixo so
	# custaria triangulo no teto da infantaria.
	for i in range(contorno.size()):
		var j := (i + 1) % contorno.size()
		var p0 := Vector3(contorno[i].x, BASE_ALTURA, contorno[i].y)
		var p1 := Vector3(contorno[j].x, BASE_ALTURA, contorno[j].y)
		_emitir_triangulo(st, centro, p0, p1, Vector3.UP, cor_do_topo)
	_emitir_parede(st, contorno, cor_da_parede, true)


func _emitir_parede(st: SurfaceTool, contorno: PackedVector2Array, cor: Color, para_fora: bool) -> void:
	var n := contorno.size()
	for i in range(n):
		var j := (i + 1) % n
		var a := contorno[i]
		var b := contorno[j]
		var meio := (a + b) * 0.5
		var normal := Vector3(meio.x, 0.0, meio.y)
		if normal.length() < 0.0001:
			normal = Vector3.RIGHT
		normal = normal.normalized()
		if not para_fora:
			normal = -normal
		var p0 := Vector3(a.x, 0.0, a.y)
		var p1 := Vector3(b.x, 0.0, b.y)
		var q0 := Vector3(a.x, BASE_ALTURA, a.y)
		var q1 := Vector3(b.x, BASE_ALTURA, b.y)
		if para_fora:
			_emitir_triangulo(st, p0, p1, q1, normal, cor)
			_emitir_triangulo(st, p0, q1, q0, normal, cor)
		else:
			_emitir_triangulo(st, p0, q1, p1, normal, cor)
			_emitir_triangulo(st, p0, q0, q1, normal, cor)


func _emitir_triangulo(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, normal: Vector3, cor: Color) -> void:
	# Godot desenha como face da frente a de giro HORARIO visto de fora, e o material_unico e
	# CULL_BACK. Por isso os vertices saem em (a, c, b): quem chama pensa na regra da mao direita,
	# com (b - a) x (c - a) apontando para fora, e a inversao aqui converte para o giro do Godot.
	# Sem essa inversao o prato de posse inteiro nasce virado para dentro e desaparece do mapa, que
	# foi o defeito medido em 11/12/2026: as faces do corpo vem dos .glb ja na convencao do Godot e
	# as do prato eram as unicas fora dela. Custou o prato invisivel, com as medidas de area e de
	# distancia de cor passando verde, porque elas rasterizam a geometria e nao perguntam ao
	# descarte de face de tras.
	# A normal vai explicita porque a peca e facetada de proposito.
	for v in [a, c, b]:
		st.set_color(cor)
		st.set_normal(normal)
		st.add_vertex(v)


func _cor_da_base(normal: Vector3, cor_do_dono: Color) -> Color:
	# O prato usa a cor do dono inteira, com o mesmo fator de luz do corpo (tampo no topo, lateral na
	# parede) e sem ganho autoral: a cor do dono nao passa pela faixa de time aqui, senao ela sairia
	# com ESCALA_DE_TIME 0.50 e a distancia entre donos cairia abaixo do que o mapa precisa.
	var fator := FATOR_DE_LATERAL
	if normal.y > 0.7:
		fator = FATOR_DE_TOPO
	return Color(
		minf(1.0, cor_do_dono.r * fator),
		minf(1.0, cor_do_dono.g * fator),
		minf(1.0, cor_do_dono.b * fator)
	)


func altura(arquetipo: String) -> float:
	if _alturas.has(arquetipo):
		return _alturas[arquetipo]
	var m := malha(arquetipo, Color.WHITE)
	var h := 0.0
	if m.get_surface_count() > 0:
		h = m.get_aabb().size.y
	_alturas[arquetipo] = h
	return h


func deslocamento(arquetipo: String) -> float:
	# Deslocamento vertical que a vista aplica ao montar a peca. Nao entra na malha: o GLB guarda a
	# peca com a base em y=0, e a suite cobra isso peca por peca. Aqui so a classe aerea levanta.
	if String(CLASSE.get(arquetipo, "")) == "aereo":
		return DESLOCAMENTO_AEREO
	return 0.0


func tem_sombra(arquetipo: String) -> bool:
	# So a peca que voa ganha sombra no tampo. As outras classes assentam na casa e a sombra delas
	# seria um segundo desenho do mesmo contato, que o sol da cena ja nao faz.
	return deslocamento(arquetipo) > 0.0


func _ponto_do_disco(angulo: float, raio: float) -> Vector3:
	return Vector3(cos(angulo) * raio, 0.0, sin(angulo) * raio * SOMBRA_ACHATADA)


func malha_da_sombra() -> ArrayMesh:
	# Disco de 24 lados, plano em y=0, montado uma vez e reaproveitado por todas as pecas aereas. Era
	# um hexagono, e com 6 lados o canto reto aparecia na tela e lia como adesivo colado no tile; com
	# 24 lados o contorno le como circulo.
	#
	# O disco tem duas coroas. A de dentro, ate `SOMBRA_MIOLO` do raio, sai com alfa de vertice cheio; a
	# de fora cai para zero na borda, e e isso que tira o contorno duro de adesivo. Fora do meio, a cor
	# de vertice nao andava porque o disco estava escondido atras do tile (ver a prioridade de desenho
	# no material), nao por causa da cor de vertice. O achatamento no eixo z e do disco, nao do no da
	# cena: a vista so posiciona a sombra.
	if _sombra != null:
		return _sombra
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tinta := Color(0.03, 0.04, 0.03)
	var cheio := Color(tinta, 1.0)
	var some := Color(tinta, 0.0)
	for lado in range(SOMBRA_LADOS):
		var a0 := TAU * float(lado) / float(SOMBRA_LADOS)
		# O último lado fecha no primeiro vértice pelo módulo: com TAU o cosseno volta 1 mas o seno
		# volta -2e-16, e a costura virava um vértice de borda a mais.
		var a1 := TAU * float((lado + 1) % SOMBRA_LADOS) / float(SOMBRA_LADOS)
		var m0 := _ponto_do_disco(a0, SOMBRA_RAIO * SOMBRA_MIOLO)
		var m1 := _ponto_do_disco(a1, SOMBRA_RAIO * SOMBRA_MIOLO)
		var p0 := _ponto_do_disco(a0, SOMBRA_RAIO)
		var p1 := _ponto_do_disco(a1, SOMBRA_RAIO)
		st.set_color(cheio)
		st.add_vertex(Vector3.ZERO)
		st.set_color(cheio)
		st.add_vertex(m0)
		st.set_color(cheio)
		st.add_vertex(m1)
		st.set_color(cheio)
		st.add_vertex(m0)
		st.set_color(some)
		st.add_vertex(p0)
		st.set_color(some)
		st.add_vertex(p1)
		st.set_color(cheio)
		st.add_vertex(m0)
		st.set_color(some)
		st.add_vertex(p1)
		st.set_color(cheio)
		st.add_vertex(m1)
	st.generate_normals()
	_sombra = st.commit() as ArrayMesh
	return _sombra


func deslocamento_da_sombra(direcao_da_luz: Vector3) -> Vector3:
	# So a parte horizontal da luz manda, porque o disco esta no plano do chao. Luz a pino nao move
	# o disco: sem lado, nao ha para onde a sombra cair, e o desenho de antes fica valendo.
	var plano := Vector3(direcao_da_luz.x, 0.0, direcao_da_luz.z)
	if plano.length() < 0.001:
		return Vector3.ZERO
	return plano.normalized() * SOMBRA_DESLOCAMENTO


func material_da_sombra() -> StandardMaterial3D:
	# Sem luz e sem recorte: a sombra nao pode escurecer com o sol nem sumir de perfil. O alfa baixo
	# deixa o capim e a estrada aparecerem por baixo do disco. A cor de vertice do disco manda no
	# alfa, e a prioridade 1 poe o disco na frente do tile: o tile tambem e transparente, e sem a
	# prioridade ele era desenhado depois e cobria o disco quase inteiro (medido em 08/12/2026).
	if _material_da_sombra != null:
		return _material_da_sombra
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	mat.render_priority = 1
	mat.albedo_color = Color(1.0, 1.0, 1.0, SOMBRA_ALFA)
	_material_da_sombra = mat
	return _material_da_sombra


func material_do_cenario() -> StandardMaterial3D:
	# Cenario e melhoria erguida ficam no material chapado da cidade. Grao de tecido em copa de
	# arvore le como sujeira na folhagem, e a mata e lida a quarenta pixels: textura ali so custa.
	# Medido em 09/12/2026: a primeira versao desta frente deixou a mata inteira manchada, e o dono
	# viu antes de mim.
	return _construcao.material_unico()


func material_da_peca(arquetipo: String) -> StandardMaterial3D:
	# Uma regra so para escolher entre os dois materiais, e ela olha o arquetipo, nao quem chamou:
	# peca de terreno nao recebe grao em nenhuma chamada, nem em montar() nem em quem monta a mata.
	var de_terreno := CENARIO.has(arquetipo)
	if not de_terreno:
		for chave in PECA_DA_MELHORIA:
			if String(PECA_DA_MELHORIA[chave]) == arquetipo:
				de_terreno = true
				break
	if de_terreno:
		return material_do_cenario()
	return material_unico()


func montar(pai: Node3D, arquetipo: String, cor_do_dono: Color, escala := 1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = malha(arquetipo, cor_do_dono)
	mi.material_override = material_da_peca(arquetipo)
	mi.scale = Vector3.ONE * escala
	pai.add_child(mi)
	return mi


func _malha_do_glb(arquetipo: String) -> ArrayMesh:
	var caminho := "res://assets/modelos/%s.glb" % arquetipo
	if not ResourceLoader.exists(caminho):
		if not _ausentes.has(arquetipo):
			_ausentes[arquetipo] = true
			print("aviso: peca ausente em ", caminho, ", a unidade fica sem desenho")
		return null
	var recurso = load(caminho)
	if recurso == null:
		return null
	var raiz = (recurso as PackedScene).instantiate()
	if raiz == null:
		return null
	var achada: ArrayMesh = null
	var fila: Array[Node] = [raiz]
	while not fila.is_empty() and achada == null:
		var no: Node = fila.pop_back()
		if no is MeshInstance3D:
			var mi := no as MeshInstance3D
			if mi.mesh is ArrayMesh and (mi.mesh as ArrayMesh).get_surface_count() > 0:
				achada = mi.mesh as ArrayMesh
		for filho in no.get_children():
			fila.push_back(filho)
	raiz.free()
	return achada


func _pintar(origem: ArrayMesh, arquetipo: String, cor_do_dono: Color, com_base := true) -> ArrayMesh:
	var baixo := origem.get_aabb().position.y
	var alto := origem.get_aabb().end.y
	var vao := alto - baixo
	var escala: float = float(ESCALA_POR_ARQUETIPO.get(arquetipo, 1.0))
	var tinta: Color = TINTA.get(arquetipo, Color(0.24, 0.22, 0.19))
	# A palha do povo de trabalho entra na cor do dono, e nao na tinta: a tinta e o corpo da peca e
	# tem que ficar escura (a faixa util medida e 0.03 a 0.13), enquanto a palha e faixa de time, que
	# e a parte que o dono le de longe. O prato de posse usa a cor do dono pura, sem palha.
	var cor_da_faixa := cor_do_dono
	var peso_da_palha: float = float(PESO_DA_PALHA.get(arquetipo, 0.0))
	if peso_da_palha > 0.0:
		cor_da_faixa = cor_do_dono.lerp(PALHA, peso_da_palha)
	# Peca autoral, que hoje e so a legiao vinda do Blender, chega com cor por vertice. A cor
	# autoral entra como matiz e nao como brilho: o ganho leva a media da peca para a luminancia da
	# tinta, entao o vermelho da tunica continua mais escuro que o aco do peitoral e a peca inteira
	# fica com o brilho que a classe pede. Peca sem cor autoral, que e o caso de todas as de forma,
	# segue a tinta pura como antes.
	var ganho := _ganho_da_cor_autoral(origem, tinta)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for superficie in range(origem.get_surface_count()):
		var arrays := origem.surface_get_arrays(superficie)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var indices = arrays[Mesh.ARRAY_INDEX]
		var normais = arrays[Mesh.ARRAY_NORMAL]
		var autorais = arrays[Mesh.ARRAY_COLOR]
		var ordem: PackedInt32Array
		if indices == null:
			ordem = PackedInt32Array()
			ordem.resize(vertices.size())
			for i in range(vertices.size()):
				ordem[i] = i
		else:
			ordem = indices
		var passo := 0
		while passo + 2 < ordem.size():
			var ia := int(ordem[passo])
			var ib := int(ordem[passo + 1])
			var ic := int(ordem[passo + 2])
			var a := vertices[ia]
			var b := vertices[ib]
			var c := vertices[ic]
			var normal := _normal_da_face(a, b, c, normais, ia, ib, ic)
			var meio := (a.y + b.y + c.y) / 3.0
			var relativo := 0.5
			if vao > 0.0001:
				relativo = clampf((meio - baixo) / vao, 0.0, 1.0)
			var base := tinta
			if autorais != null and ganho > 0.0:
				var autoral: Color = (autorais[ia] + autorais[ib] + autorais[ic]) / 3.0
				base = Color(autoral.r * ganho, autoral.g * ganho, autoral.b * ganho)
			var cor := _cor_da_face(arquetipo, normal, relativo, cor_da_faixa, base, ganho > 0.0)
			# Normal da face nos tres cantos: a peca e low poly de proposito, e o faceted da
			# estereotomia que le como volume no mapa. Normal suave apagaria o bevel.
			# A base e baixada para y=0 na conversao: assim toda peca assenta no tampo do
			# hexagono, mesmo que o autor tenha modelado a peca centrada na origem. A escala
			# relativa do arquetipo entra antes de assentar, entao a caixa pintada ja nasce no
			# tamanho de jogo e altura() e a barra de vida acompanham sem mudar quem chama.
			for v in [a, b, c]:
				var ponto: Vector3 = v
				st.set_color(cor)
				st.set_normal(normal)
				st.add_vertex((ponto - Vector3(0.0, baixo, 0.0)) * escala)
			passo += 3
	# O prato entra depois do corpo, no mesmo SurfaceTool e com a cor do dono pura: e a ultima coisa
	# da superficie, entao a malha continua com uma superficie, uma cor por vertice e o mesmo
	# material, e a peca no mapa nao ganha no nenhum.
	if com_base:
		_emitir_base(st, arquetipo, cor_do_dono)
	var pintada := st.commit()
	if pintada == null:
		return ArrayMesh.new()
	return pintada


func _ganho_da_cor_autoral(origem: ArrayMesh, tinta: Color) -> float:
	# Devolve zero quando a peca nao traz cor autoral util, e a razao de brilho quando traz. Cor
	# uniforme conta como ausente: peca de forma as vezes chega com branco em todo vertice, e pintar
	# branco ali apagaria a tinta da classe. O corte de 0.01 em luminancia separa cor de verdade de
	# ruido de quantizacao.
	var soma := 0.0
	var contados := 0
	var menor := 9.0
	var maior := -9.0
	for superficie in range(origem.get_surface_count()):
		var cores = origem.surface_get_arrays(superficie)[Mesh.ARRAY_COLOR]
		if cores == null:
			continue
		for cor in cores:
			var luminancia := _luminancia_da_cor(cor)
			soma += luminancia
			contados += 1
			menor = minf(menor, luminancia)
			maior = maxf(maior, luminancia)
	if contados == 0 or soma <= 0.0001 or maior - menor < 0.01:
		return 0.0
	# Soldado de brinquedo: a peca chega na tela com o brilho que o Blender exportou, em vez de ser
	# rebaixada para a luminancia da tinta da classe (0.10), que era o que deixava todo mundo preto.
	# O ganho so corta o topo, porque acima de GANHO_MAXIMO o sol da cena estoura para branco e a
	# cor chapada some. A razao entre as partes fica intacta: quem era escuro continua escuro.
	return minf(1.0, GANHO_MAXIMO / maxf(maior, 0.0001))


func _luminancia_da_cor(cor: Color) -> float:
	return 0.2126 * cor.r + 0.7152 * cor.g + 0.0722 * cor.b


func _normal_da_face(a: Vector3, b: Vector3, c: Vector3, normais, ia: int, ib: int, ic: int) -> Vector3:
	# A malha do forma chega com normal por vertice. Somar as tres e mais fiel que o produto
	# vetorial, que depende do sentido de giro escolhido pelo exportador.
	if normais != null:
		var soma: Vector3 = normais[ia] + normais[ib] + normais[ic]
		if soma.length() > 0.0001:
			return soma.normalized()
	var produto := (b - a).cross(c - a)
	if produto.length() < 0.0001:
		return Vector3.UP
	return produto.normalized()


func _cor_da_face(arquetipo: String, normal: Vector3, relativo: float, cor_do_dono: Color, base: Color, autoral: bool) -> Color:
	var fator := FATOR_DE_LATERAL
	if normal.y > 0.7:
		fator = FATOR_DE_TOPO
	elif normal.y < -0.5:
		fator = FATOR_DE_FUNDO
	var cor := Color(base.r * fator, base.g * fator, base.b * fator)
	if tem_faixa_de_time(arquetipo):
		var time := Color(cor_do_dono.r * ESCALA_DE_TIME, cor_do_dono.g * ESCALA_DE_TIME, cor_do_dono.b * ESCALA_DE_TIME)
		if autoral:
			# Corte reto no alto: o corpo guarda a cor autoral e so a cabeca e o capacete dizem de
			# quem e a unidade.
			if relativo > FAIXA_DE_TIME_AUTORAL:
				cor = cor.lerp(time, PESO_DE_TIME_AUTORAL)
		elif relativo > FAIXA_DE_TIME:
			cor = cor.lerp(time, PESO_DE_TIME)
	return cor
