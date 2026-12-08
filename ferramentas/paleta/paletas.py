# -*- coding: utf-8 -*-
"""Desenho e prova das tres direcoes de linguagem visual.

Calcula contraste WCAG (razao de luminancia relativa) para cada tinta contra o fundo em
que ela aparece de verdade no HUD de diplomacia, compondo alfa quando o StyleBox do HUD
usa cor com transparencia (emblema de 10% e botao de perigo de 10%).

Tres correcoes em relacao a versao anterior, todas com prova no hud.gd:

1. O botao de perigo nao fica sobre CONTROLE. Ele nasce dentro da placa de acoes, cujo
   fundo e CARTAO_ALTO (hud.gd:2246-2273, _botao(nome, false, acao == GUERRA)). Medir o
   vermelho contra CONTROLE media um botao que nao existe na tela.
2. O emblema de delta e desenhado dentro do cartao (hud.gd:2491-2503), portanto o fundo
   dele e o cartao com a cor a 10%, como ja era. O que faltava era a tinta do emblema
   positivo: o verde puro sobre o proprio verde nao passa, e o negativo ja tinha variante
   propria em tokens.gd (vermelho_do_emblema, linhas 88-94). Agora os dois tem.
3. Os rotulos da barra do topo ficam numa superficie propria (FUNDO, hud.gd:397-409), que
   nao e a do cartao. Numa direcao de papel claro a tinta escura do cartao sumiria ali,
   entao cada direcao declara as tintas do topo (TINTA_DO_TOPO e companhia).

Uso: python ferramentas/paleta/paletas.py
"""


def hexa(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4))


def canal_linear(c):
    if c <= 0.04045:
        return c / 12.92
    return ((c + 0.055) / 1.055) ** 2.4


def luminancia(rgb):
    r, g, b = (canal_linear(c) for c in rgb[:3])
    return 0.2126 * r + 0.7152 * g + 0.0722 * b


def razao(rgb_a, rgb_b):
    la, lb = luminancia(rgb_a), luminancia(rgb_b)
    if la < lb:
        la, lb = lb, la
    return (la + 0.05) / (lb + 0.05)


def sobre(frente, fundo, alfa):
    """Compoe frente sobre fundo opaco, como o StyleBoxFlat faz com bg_color alfa."""
    return tuple(frente[i] * alfa + fundo[i] * (1.0 - alfa) for i in range(3))


def saturanca(rgb):
    maior = max(rgb[:3])
    menor = min(rgb[:3])
    if maior <= 0:
        return 0.0
    return (maior - menor) / maior


def hsl(rgb):
    r, g, b = rgb[:3]
    maior, menor = max(r, g, b), min(r, g, b)
    lum = (maior + menor) / 2.0
    if maior == menor:
        return (0.0, 0.0, lum)
    d = maior - menor
    s = d / (2.0 - maior - menor) if lum > 0.5 else d / (maior + menor)
    if maior == r:
        h = ((g - b) / d + (6.0 if g < b else 0.0)) / 6.0
    elif maior == g:
        h = ((b - r) / d + 2.0) / 6.0
    else:
        h = ((r - g) / d + 4.0) / 6.0
    return (h, s, lum)


def hx(rgb):
    return "#%02X%02X%02X" % tuple(max(0, min(255, round(c * 255))) for c in rgb[:3])


# ------------------------------------------------------------------ paletas
# Cada direcao define o conjunto inteiro. As chaves sao os nomes de token do
# scripts/ui/tokens.gd, para o gerador escrever o arquivo sem traducao no meio.
#
# As luminancias nao foram escolhidas a olho: cada superficie sai da exigencia que ela
# precisa cumprir. O cartao precisa de 3:1 sobre o fundo, entao fica no meio da escala; o
# botao precisa de 3:1 sobre a placa; a placa, para o texto caber em cima do botao, fica
# no escuro. Desse encadeamento sai a maior parte dos valores abaixo.

COMUM = {
    "SOMBRA_DA_TELA": 18,
    "APAGADO": 0.45,
    "RECUADO": 0.55,
    "ANEL_DE_FOCO": 3.0,
    "TINTA_DO_ANEL": 0.50,
}

DIRECOES = {}

# A. Oficina: madeira e bronze. O cartao e couro claro, a placa de acoes e um poco escuro,
# o botao e uma pastilha de couro mais clara. O ambar e o unico metal, e a tinta de texto e
# creme, nao branco.
DIRECOES["A"] = {
    "nome": "A",
    "conceito": "OFICINA",
    "frase": "Bancada de madeira e bronze: cartao de couro, poco escuro para as acoes e o ambar como unico metal.",
    # A frase do console fica sem acento (saida de console e ASCII); esta vai acentuada
    # para a imagem de comparacao e para o documento, e e a mesma nos dois.
    "frase_doc": "Bancada de madeira e bronze: cartão de couro, poço escuro para as ações e o âmbar como único metal.",
    "cores": {
        "FUNDO": "#070604",
        "CARTAO": "#77583D",
        "CARTAO_ALTO": "#080706",
        "CONTROLE": "#785A44",
        "CONTROLE_ALTO": "#8B684E",
        "BORDA": "#FFFFFF",          # alfa em bordas_a
        "BORDA_FORTE": "#FFFFFF",
        "BORDA_DE_FOCO": "#FFFFFF",
        "FRACO": "#E1D8CD",
        "TEXTO_SECUNDARIO": "#F1EFEB",
        "TEXTO": "#FBFAF9",
        "AMBAR": "#F6D695",
        "CIVILIZACAO": "#F6D695",
        "VERDE": "#C4E3B5",
        "VERMELHO": "#F3D3CE",
        "AZUL": "#BFD4E4",
        "ROXO": "#DACDE4",
        "VERDE_DO_EMBLEMA": "#E3F1DB",
        "VERMELHO_DO_EMBLEMA": "#F9EAE7",
        "BORDA_DO_TOPO": "#FFFFFF",
        "TINTA_DO_TOPO": "#FBFAF9",
        "TINTA_SECUNDARIA_DO_TOPO": "#F1EFEB",
        "TINTA_FRACA_DO_TOPO": "#E1D8CD",
        "OURO_DO_TOPO": "#F6D695",
        "CIENCIA_DO_TOPO": "#BFD4E4",
        "CULTURA_DO_TOPO": "#DACDE4",
    },
    "bordas_a": {"BORDA": 0.62, "BORDA_FORTE": 0.72, "BORDA_DE_FOCO": 0.86},
    "tipografia": [13, 14, 16, 18, 22, 27],
    "raios": {"RAIO_BARRA": 2, "RAIO_CONTROLE": 6, "RAIO_CARTAO": 10, "RAIO_TELA": 12},
}

# B. Papel: documento de estado. O cartao e marfim, a placa de acoes e uma folha ainda mais
# clara, o botao e a unica superficie de tom medio (ocre sujo) e por isso carrega a tinta
# escura. A serifa entra nos titulos.
DIRECOES["B"] = {
    "nome": "B",
    "conceito": "PAPEL",
    "frase": "Documento de estado sobre o mapa: papel marfim, tinta de nanquim, ocre de carimbo.",
    "frase_doc": "Documento de estado sobre o mapa: papel marfim, tinta de nanquim, ocre de carimbo.",
    "cores": {
        "FUNDO": "#1C1711",
        "CARTAO": "#F5EEE0",
        "CARTAO_ALTO": "#F9F7F1",
        "CONTROLE": "#A38358",
        "CONTROLE_ALTO": "#B39772",
        "BORDA": "#3A2E1C",          # alfa em bordas_a: no papel a linha e escura
        "BORDA_FORTE": "#3A2E1C",
        "BORDA_DE_FOCO": "#3A2E1C",
        "FRACO": "#7B6342",
        "TEXTO_SECUNDARIO": "#2A1E12",
        "TEXTO": "#1F160D",
        "AMBAR": "#84550F",
        "CIVILIZACAO": "#195764",
        "VERDE": "#316526",
        "VERMELHO": "#A42112",
        "AZUL": "#29597B",
        "ROXO": "#633D7E",
        "VERDE_DO_EMBLEMA": "#316526",
        "VERMELHO_DO_EMBLEMA": "#A42112",
        "BORDA_DO_TOPO": "#F5EEE0",
        "TINTA_DO_TOPO": "#F3EEE6",
        "TINTA_SECUNDARIA_DO_TOPO": "#E2D9C8",
        "TINTA_FRACA_DO_TOPO": "#CABEA6",
        "OURO_DO_TOPO": "#F0C97B",
        "CIENCIA_DO_TOPO": "#AFD0E8",
        "CULTURA_DO_TOPO": "#D6C1E4",
    },
    "bordas_a": {"BORDA": 0.74, "BORDA_FORTE": 0.82, "BORDA_DE_FOCO": 0.90},
    "tipografia": [13, 14, 17, 19, 23, 28],
    "raios": {"RAIO_BARRA": 1, "RAIO_CONTROLE": 4, "RAIO_CARTAO": 6, "RAIO_TELA": 8},
}

# C. Instrumento: aco e vidro. Cartao cinza azulado, placa escura, botao um degrau acima,
# e um unico acento saturado, o verde-agua do povo. Sem ambar.
DIRECOES["C"] = {
    "nome": "C",
    "conceito": "INSTRUMENTO",
    "frase": "Painel de aco e vidro: cinza azulado chapado, linha clara separando as superficies e acentos lavados.",
    "frase_doc": "Painel de aço e vidro: cinza azulado chapado, linha clara separando as superfícies e acentos lavados.",
    "cores": {
        "FUNDO": "#040608",
        "CARTAO": "#4F616D",
        "CARTAO_ALTO": "#060809",
        "CONTROLE": "#4F6371",
        "CONTROLE_ALTO": "#5B7383",
        "BORDA": "#FFFFFF",
        "BORDA_FORTE": "#FFFFFF",
        "BORDA_DE_FOCO": "#FFFFFF",
        "FRACO": "#D5DADD",
        "TEXTO_SECUNDARIO": "#EEEFF0",
        "TEXTO": "#FAFAFB",
        "AMBAR": "#8AEAE2",
        "CIVILIZACAO": "#8AEAE2",
        "VERDE": "#C6E0D3",
        "VERMELHO": "#F1D3D0",
        "AZUL": "#C4D3E3",
        "ROXO": "#D6CEE0",
        "VERDE_DO_EMBLEMA": "#E4F1EB",
        "VERMELHO_DO_EMBLEMA": "#F9EAE9",
        "BORDA_DO_TOPO": "#FFFFFF",
        "TINTA_DO_TOPO": "#FAFAFB",
        "TINTA_SECUNDARIA_DO_TOPO": "#EEEFF0",
        "TINTA_FRACA_DO_TOPO": "#D5DADD",
        "OURO_DO_TOPO": "#8AEAE2",
        "CIENCIA_DO_TOPO": "#C4D3E3",
        "CULTURA_DO_TOPO": "#D6CEE0",
    },
    "bordas_a": {"BORDA": 0.62, "BORDA_FORTE": 0.72, "BORDA_DE_FOCO": 0.86},
    "tipografia": [12, 13, 15, 17, 21, 25],
    "raios": {"RAIO_BARRA": 1, "RAIO_CONTROLE": 3, "RAIO_CARTAO": 4, "RAIO_TELA": 6},
}

# ------------------------------------------------------------------ o antes
# Copia congelada da versao anterior deste arquivo (commit b68e4f0), so para a tabela de
# antes e depois sair do mesmo medidor. Nao mexa: e o retrato do que o dono viu antes.
ANTES = {
    "A": {
        "cores": {
            "FUNDO": "#171310", "CARTAO": "#221C17", "CARTAO_ALTO": "#2C241D",
            "CONTROLE": "#3A3026", "CONTROLE_ALTO": "#463A2D",
            "BORDA": "#FFFFFF", "BORDA_FORTE": "#FFFFFF", "BORDA_DE_FOCO": "#FFFFFF",
            "FRACO": "#A99B8A", "TEXTO_SECUNDARIO": "#CFC2B0", "TEXTO": "#F2E9DC",
            "AMBAR": "#D9A441", "CIVILIZACAO": "#3E8FB0", "VERDE": "#8FC07A",
            "VERMELHO": "#E07A6C", "AZUL": "#8FB6D8", "ROXO": "#B79BCB",
        },
        "bordas_a": {"BORDA": 0.10, "BORDA_FORTE": 0.16, "BORDA_DE_FOCO": 0.26},
    },
    "B": {
        "cores": {
            "FUNDO": "#1A1712", "CARTAO": "#EFE8DA", "CARTAO_ALTO": "#E2D8C6",
            "CONTROLE": "#D6CAB4", "CONTROLE_ALTO": "#CBBEA6",
            "BORDA": "#3A2E1C", "BORDA_FORTE": "#3A2E1C", "BORDA_DE_FOCO": "#3A2E1C",
            "FRACO": "#6B5C46", "TEXTO_SECUNDARIO": "#4A3D2C", "TEXTO": "#241C12",
            "AMBAR": "#8A5A14", "CIVILIZACAO": "#1F5F6B", "VERDE": "#33632A",
            "VERMELHO": "#9C2F22", "AZUL": "#2A5A7A", "ROXO": "#5B3A6B",
        },
        "bordas_a": {"BORDA": 0.16, "BORDA_FORTE": 0.26, "BORDA_DE_FOCO": 0.55},
    },
    "C": {
        "cores": {
            "FUNDO": "#0D1216", "CARTAO": "#151C21", "CARTAO_ALTO": "#1D262D",
            "CONTROLE": "#29343D", "CONTROLE_ALTO": "#33414C",
            "BORDA": "#FFFFFF", "BORDA_FORTE": "#FFFFFF", "BORDA_DE_FOCO": "#FFFFFF",
            "FRACO": "#8595A2", "TEXTO_SECUNDARIO": "#AFBEC9", "TEXTO": "#E6EFF5",
            "AMBAR": "#2DBFA9", "CIVILIZACAO": "#2DBFA9", "VERDE": "#7FA396",
            "VERMELHO": "#C9756C", "AZUL": "#8FADC2", "ROXO": "#9AA6B4",
        },
        "bordas_a": {"BORDA": 0.09, "BORDA_FORTE": 0.15, "BORDA_DE_FOCO": 0.24},
    },
}

# Tinta do emblema que a versao anterior nao declarava: ela subia na direcao da tinta clara
# ate passar de 4,5:1. Fica aqui so para o antes ser medido com o mesmo criterio do depois.
def tinta_do_emblema(cores, acento):
    base = hexa(cores[acento])
    claro = hexa(cores["TEXTO"])
    chip = sobre(base, hexa(cores["CARTAO"]), 0.10)
    for passo in range(0, 101):
        f = passo / 100.0
        tinta = tuple(base[i] + (claro[i] - base[i]) * f for i in range(3))
        if razao(tinta, chip) >= 4.5:
            return tinta
    return base


def cor(d, nome):
    """Le a cor declarada, com os apelidos que a versao anterior nao tinha."""
    cores = d["cores"]
    if nome in cores:
        return hexa(cores[nome])
    if nome == "VERDE_DO_EMBLEMA":
        return tinta_do_emblema(cores, "VERDE")
    if nome == "VERMELHO_DO_EMBLEMA":
        return tinta_do_emblema(cores, "VERMELHO")
    if nome == "BORDA_DO_TOPO":
        return hexa(cores["BORDA"])
    apelido = {"OURO_DO_TOPO": "AMBAR", "CIENCIA_DO_TOPO": "AZUL",
               "CULTURA_DO_TOPO": "ROXO", "TINTA_DO_TOPO": "TEXTO",
               "TINTA_SECUNDARIA_DO_TOPO": "TEXTO_SECUNDARIO",
               "TINTA_FRACA_DO_TOPO": "FRACO"}[nome]
    return hexa(cores[apelido])


def pares_da_direcao(d):
    """Cada par: (papel, tinta, fundo, exigencia). O fundo e composto como na tela."""
    alfas = d["bordas_a"]
    C = lambda n: cor(d, n)
    card = C("CARTAO")
    alto = C("CARTAO_ALTO")
    ctrl = C("CONTROLE")
    vermelho = C("VERMELHO")
    verde = C("VERDE")
    fundo = C("FUNDO")
    # O emblema de delta mora dentro do cartao (hud.gd:2491-2503).
    emblema_bom = sobre(verde, card, 0.10)
    emblema_ruim = sobre(vermelho, card, 0.10)
    # O botao de perigo mora dentro da placa de acoes (hud.gd:2246-2273).
    perigo = sobre(vermelho, alto, 0.10)
    # A cortina e o FUNDO a 0.92 sobre o mapa; aqui o mapa entra como cinza medio escuro.
    cortina = sobre(fundo, hexa("#1B1B1B"), 0.92)
    return [
        ("texto primario sobre o cartao", C("TEXTO"), card, 4.5),
        ("texto primario sobre a placa de acoes", C("TEXTO"), alto, 4.5),
        ("texto primario sobre o botao de acao", C("TEXTO"), ctrl, 4.5),
        ("texto secundario sobre o cartao", C("TEXTO_SECUNDARIO"), card, 4.5),
        ("texto secundario sobre a placa", C("TEXTO_SECUNDARIO"), alto, 4.5),
        ("texto secundario sobre o botao", C("TEXTO_SECUNDARIO"), ctrl, 4.5),
        ("texto fraco sobre o cartao", C("FRACO"), card, 4.5),
        ("texto fraco sobre a placa", C("FRACO"), alto, 4.5),
        ("acento de marca sobre o cartao", C("AMBAR"), card, 4.5),
        ("acento de marca sobre a placa", C("AMBAR"), alto, 4.5),
        ("tinta do emblema positivo", C("VERDE_DO_EMBLEMA"), emblema_bom, 4.5),
        ("tinta do emblema negativo", C("VERMELHO_DO_EMBLEMA"), emblema_ruim, 4.5),
        ("perigo sobre o botao de perigo", vermelho, perigo, 4.5),
        ("ouro do topo sobre a cortina", C("OURO_DO_TOPO"), cortina, 4.5),
        ("ciencia do topo sobre a cortina", C("CIENCIA_DO_TOPO"), cortina, 4.5),
        ("cultura do topo sobre a cortina", C("CULTURA_DO_TOPO"), cortina, 4.5),
    ] + [
        ("grafico: barra do acento sobre o cartao", C("AMBAR"), card, 3.0),
        ("grafico: trilho da barra sobre o cartao",
         sobre(C("BORDA_FORTE"), card, alfas["BORDA_FORTE"]), card, 3.0),
        ("grafico: botao sobre a placa", ctrl, alto, 3.0),
        ("grafico: cartao sobre o fundo", card, fundo, 3.0),
        ("grafico: borda do cartao sobre o cartao",
         sobre(C("BORDA"), card, alfas["BORDA"]), card, 3.0),
    ]


def relatorio():
    total = 0
    for chave in ("A", "B", "C"):
        d = DIRECOES[chave]
        antes = ANTES[chave]
        print("=" * 96)
        print("DIRECAO %s  (%s)" % (chave, d["conceito"]))
        print("%s" % d["frase"])
        novos = pares_da_direcao(d)
        velhos = pares_da_direcao(antes)
        f_antes = [0, 0]
        f_depois = [0, 0]
        print("  %-44s %14s  %14s" % ("par", "antes", "depois"))
        for (papel, fr, fo, exige), (_, ar, ao, _) in zip(novos, velhos):
            ra, rd = razao(ar, ao), razao(fr, fo)
            if ra < exige:
                f_antes[0 if exige >= 4.5 else 1] += 1
            if rd < exige:
                f_depois[0 if exige >= 4.5 else 1] += 1
            print("  %-44s %6.2f:1 %-4s  %6.2f:1 %-4s  (min %.1f)" % (
                papel, ra, "ok" if ra >= exige else "FALHA",
                rd, "ok" if rd >= exige else "FALHA", exige))
        print("  falhas: antes %d de texto, %d de grafico | depois %d de texto, %d de grafico" % (
            f_antes[0], f_antes[1], f_depois[0], f_depois[1]))
        total += f_depois[0] + f_depois[1]
        print("  saturacao do acento de marca: %.2f   da cor de civilizacao: %.2f" % (
            saturanca(cor(d, "AMBAR")), saturanca(cor(d, "CIVILIZACAO"))))
        h, s, l = hsl(cor(d, "FUNDO"))
        print("  matiz do fundo: %.0f graus, saturacao %.2f, luminosidade %.2f" % (h * 360, s, l))
        h, s, l = hsl(cor(d, "CARTAO"))
        print("  matiz do cartao: %.0f graus, saturacao %.2f, luminosidade %.2f" % (h * 360, s, l))
    print("=" * 96)
    print("falhas totais depois: %d" % total)
    return total


if __name__ == "__main__":
    relatorio()
