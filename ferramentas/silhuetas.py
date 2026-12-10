# -*- coding: utf-8 -*-
"""Mede o que separa uma peca de infantaria da outra na tela, e acusa as gemeas.

Por que isso existe: no mapa a unidade tem cerca de 40 pixels de altura, entao o que
separa uma peca da outra e o contorno. Duas pecas com o mesmo contorno sao a mesma peca
para quem joga, mesmo com cor e capacete diferentes. A revisao externa de 10/12/2026
achou quatro grupos de gemeas e nenhum teste nosso media isso.

Por que nao basta medir o corpo inteiro: o torso, a cabeca e as pernas saem do mesmo
pedaco de codigo em todas as pecas, entao duas pecas quaisquer ja se sobrepoem em 60% a
80% so por isso, e um limite nessa medida ou nao acusa nada ou acusa tudo. O que
distingue a peca e o que sobra fora desse nucleo comum. Entao o script calcula:

- `nucleo`: pixels que TODAS as pecas tem, na mesma escala. E o soldadinho generico.
- `assinatura`: os pixels da peca que nao estao no nucleo. E a arma, o escudo, o
  capacete, o chapéu, a capa, a postura dos bracos. E isso que se ve a 40 px.
- `proprio`: a fracao da peca que nao e nucleo. Peca com pouco proprio e peca sem
  identidade: ela existe no arquivo e nao existe na tela.

Duas pecas sao a mesma silhueta quando a assinatura de uma cobre a da outra. O limite de
gemeo e 0,80 na sobreposicao das assinaturas, e peca com menos de 12% de proprio e
acusada de nao ter assinatura.

O que este script le: a geometria do `.glb`, sem Blender e sem Godot. Projeta os vertices
na vista frontal, rasteriza os triangulos com a peca normalizada para 40 pixels de altura,
pe no chao e centro em X no meio, e compara as mascaras par a par.

Atencao ao eixo: no `.glb` a altura e o eixo **Y**, porque glTF e Y para cima. No Blender
a altura e Z, e o `soldadinho.py` trabalha em Z. Projetar em Z da a profundidade da peca
como se fosse altura, a mascara sai deitada, todo par parece gemeo e o numero nao vale
nada. A primeira versao deste script errou assim.

Uso:
    python ferramentas/silhuetas.py                tabela por peca e pares de assinatura
    python ferramentas/silhuetas.py --ascii peca    desenha a mascara, `#` peca e `o` nucleo
"""

import json
import os
import struct
import sys

ALTURA_PX = 40
LARGURA_PX = 48
LIMITE_GEMEO = 0.80
LIMITE_PROPRIO = 0.12
PASTA_GLB = "assets/modelos"

INFANTARIA = [
    "arqueiro", "arqueiro_longo", "atlatlista", "batedor", "besteiro", "civil",
    "colono", "espadachim", "fundibulario", "fuzileiro", "guerreiro", "legiao",
    "mosquete", "piqueiro",
]

# componentType do glTF para (formato do struct, tamanho em bytes)
FORMATOS = {5120: ("b", 1), 5121: ("B", 1), 5122: ("h", 2), 5123: ("H", 2),
            5125: ("I", 4), 5126: ("f", 4)}
# type do accessor para quantos componentes
COMPONENTES = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


def _blocos(caminho):
    """Devolve (doc JSON, bytes do bloco BIN) do arquivo GLB."""
    dados = open(caminho, "rb").read()
    if dados[:4] != b"glTF":
        raise SystemExit("nao e GLB: %s" % caminho)
    doc = None
    binario = b""
    pos = 12
    while pos + 8 <= len(dados):
        tam, tipo = struct.unpack_from("<II", dados, pos)
        corpo = dados[pos + 8:pos + 8 + tam]
        if tipo == 0x4E4F534A:
            doc = json.loads(corpo.decode("utf-8"))
        elif tipo == 0x004E4942:
            binario = corpo
        pos += 8 + tam + ((4 - tam % 4) % 4)
    if doc is None:
        raise SystemExit("GLB sem bloco JSON: %s" % caminho)
    return doc, binario


def _accessor(doc, binario, indice):
    """Le um accessor e devolve a lista de tuplas de componentes."""
    acc = doc["accessors"][indice]
    vista = doc["bufferViews"][acc["bufferView"]]
    fmt, tam = FORMATOS[acc["componentType"]]
    quantos = COMPONENTES[acc["type"]]
    passo = vista.get("byteStride") or (tam * quantos)
    base = vista.get("byteOffset", 0) + acc.get("byteOffset", 0)
    saida = []
    for i in range(acc["count"]):
        vals = struct.unpack_from("<" + fmt * quantos, binario, base + i * passo)
        saida.append(vals if quantos > 1 else (vals[0],))
    return saida


def triangulos(caminho):
    """Devolve a lista de triangulos, cada um com tres vertices (x, y, z) do glTF."""
    doc, binario = _blocos(caminho)
    saida = []
    for malha in doc.get("meshes", []):
        for prim in malha.get("primitives", []):
            if prim.get("mode", 4) != 4:
                continue
            pontos = _accessor(doc, binario, prim["attributes"]["POSITION"])
            if "indices" in prim:
                ordem = [i[0] for i in _accessor(doc, binario, prim["indices"])]
            else:
                ordem = list(range(len(pontos)))
            for i in range(0, len(ordem) - 2, 3):
                a, b, c = ordem[i], ordem[i + 1], ordem[i + 2]
                saida.append((pontos[a], pontos[b], pontos[c]))
    return saida


def _dentro(px, py, p0, p1, p2):
    """Diz se o ponto esta dentro do triangulo, por sinal das areas parciais."""
    def lado(ax, ay, bx, by):
        return (bx - ax) * (py - ay) - (by - ay) * (px - ax)
    d0 = lado(p0[0], p0[1], p1[0], p1[1])
    d1 = lado(p1[0], p1[1], p2[0], p2[1])
    d2 = lado(p2[0], p2[1], p0[0], p0[1])
    tem_neg = (d0 < 0) or (d1 < 0) or (d2 < 0)
    tem_pos = (d0 > 0) or (d1 > 0) or (d2 > 0)
    return not (tem_neg and tem_pos)


def mascara(tris, altura_px=ALTURA_PX):
    """Rasteriza a silhueta normalizada e devolve (pixels, largura em px).

    A peca e escalada para `altura_px` de altura, o pe fica na linha de baixo e o centro
    horizontal no meio de uma tela de largura fixa. A tela fixa e o que permite comparar
    pixel a pixel: se cada mascara tivesse a propria largura, `(3, 7)` de uma peca e
    `(3, 7)` de outra seriam pontos diferentes do corpo.

    Vista frontal: largura em X, altura em Y (glTF e Y para cima), camera ao longo de Z.
    """
    if not tris:
        return set(), 0
    xs = [v[0] for t in tris for v in t]
    ys = [v[1] for t in tris for v in t]
    larg_m = max(xs) - min(xs)
    alt_m = max(ys) - min(ys)
    if alt_m <= 0:
        return set(), 0
    escala = float(altura_px) / alt_m
    larg_px = max(1, int(round(larg_m * escala)))
    meio_x = (max(xs) + min(xs)) / 2.0
    base_y = min(ys)
    desloc = LARGURA_PX / 2.0
    pixels = set()
    for tri in tris:
        pts = [((v[0] - meio_x) * escala + desloc, (v[1] - base_y) * escala)
               for v in tri]
        x0 = max(0, int(min(p[0] for p in pts)))
        x1 = min(LARGURA_PX - 1, int(max(p[0] for p in pts)) + 1)
        y0 = max(0, int(min(p[1] for p in pts)))
        y1 = min(altura_px - 1, int(max(p[1] for p in pts)) + 1)
        for py in range(y0, y1 + 1):
            for px in range(x0, x1 + 1):
                if _dentro(px + 0.5, py + 0.5, pts[0], pts[1], pts[2]):
                    pixels.add((px, py))
    return pixels, larg_px


def comparar(a, b):
    """Devolve (intersecao, iou, contido) entre dois conjuntos de pixels."""
    if not a or not b:
        return 0, 0.0, 0.0
    inter = len(a & b)
    uniao = len(a | b)
    iou = inter / float(uniao) if uniao else 0.0
    contido = inter / float(min(len(a), len(b)))
    return inter, iou, contido


def _ascii(pixels, nucleo, altura):
    """Desenha a mascara, com `#` na peca e `o` no que todas as pecas tem."""
    usados = [p[0] for p in pixels] or [0]
    x0, x1 = min(usados), max(usados)
    linhas = []
    for y in range(altura - 1, -1, -1):
        parte = []
        for x in range(x0, x1 + 1):
            if (x, y) in pixels and (x, y) in nucleo:
                parte.append("o")
            elif (x, y) in pixels:
                parte.append("#")
            elif (x, y) in nucleo:
                parte.append("+")
            else:
                parte.append(".")
        linhas.append("".join(parte))
    return linhas


def _carregar(nomes):
    tabela = {}
    for nome in nomes:
        caminho = os.path.join(PASTA_GLB, nome + ".glb")
        if not os.path.exists(caminho):
            print("FALTA %s" % caminho)
            continue
        pixels, larg = mascara(triangulos(caminho))
        tabela[nome] = (pixels, larg)
    return tabela


def _nucleo(tabela):
    """Pixels presentes em todas as mascaras: o soldadinho generico."""
    conjuntos = [p for p, _ in tabela.values()]
    if not conjuntos:
        return set()
    return set.intersection(*conjuntos)


def _portao(tabela, nucleo):
    """Modo portao: imprime so o que falha e devolve 1 quando ha falha.

    Duas falhas contam: peca sem assinatura propria e par de pecas com a mesma
    assinatura. O resto do relatorio fica para quando alguem pede.
    """
    falhas = []
    assinaturas = {}
    for nome in INFANTARIA:
        if nome not in tabela:
            falhas.append("%s: arquivo faltando" % nome)
            continue
        pixels, _ = tabela[nome]
        assinatura = pixels - nucleo
        assinaturas[nome] = assinatura
        fracao = len(assinatura) / float(len(pixels)) if pixels else 0.0
        if fracao < LIMITE_PROPRIO:
            falhas.append("%s: so %.0f%% de assinatura propria (minimo %.0f%%)"
                          % (nome, fracao * 100.0, LIMITE_PROPRIO * 100.0))
    pares = 0
    for i, a in enumerate(INFANTARIA):
        for b in INFANTARIA[i + 1:]:
            if a not in assinaturas or b not in assinaturas:
                continue
            inter, iou, contido = comparar(assinaturas[a], assinaturas[b])
            if contido >= LIMITE_GEMEO and iou >= LIMITE_GEMEO:
                pares += 1
                falhas.append("%s e %s: mesma silhueta, sobreposicao %.3f e iou %.3f"
                              % (a, b, contido, iou))
    for linha in falhas:
        print(linha)
    print("silhuetas: %d pecas, nucleo %d px, %d pares de mesma peca, %d falhas"
          % (len(tabela), len(nucleo), pares, len(falhas)))
    return 1 if falhas else 0


def principal(argv):
    tabela = _carregar(INFANTARIA)
    if not tabela:
        print("nenhuma peca encontrada em %s" % PASTA_GLB)
        return 1
    nucleo = _nucleo(tabela)

    if "--portao" in argv:
        return _portao(tabela, nucleo)

    if "--ascii" in argv:
        nomes = [a for a in argv[argv.index("--ascii") + 1:] if not a.startswith("-")]
        blocos = []
        for nome in nomes:
            if nome not in tabela:
                continue
            pixels, _ = tabela[nome]
            blocos.append([nome] + _ascii(pixels, nucleo, ALTURA_PX))
        largura = max(len(s) for b in blocos for s in b)
        for i in range(max(len(b) for b in blocos)):
            print("  ".join((b[i] if i < len(b) else "").ljust(largura)
                            for b in blocos).rstrip())
        return 0

    print("pecas: %d   altura: %d px   tela: %d px   nucleo comum: %d px"
          % (len(tabela), ALTURA_PX, LARGURA_PX, len(nucleo)))
    print("limites: assinatura propria >= %.2f   sobreposicao de assinatura < %.2f"
          % (LIMITE_PROPRIO, LIMITE_GEMEO))
    print("")
    print("%-16s %5s %6s %7s %7s %7s" % ("peca", "larg", "area", "nucleo", "proprio", "fracao"))
    assinaturas = {}
    for nome in INFANTARIA:
        if nome not in tabela:
            continue
        pixels, larg = tabela[nome]
        dentro = pixels & nucleo
        assinatura = pixels - nucleo
        assinaturas[nome] = assinatura
        fracao = len(assinatura) / float(len(pixels)) if pixels else 0.0
        print("%-16s %5d %6d %7d %7d %7.2f%s" % (nome, larg, len(pixels), len(dentro),
                                                 len(assinatura), fracao,
                                                 "" if fracao >= LIMITE_PROPRIO else "  SEM ASSINATURA"))
    print("")
    pares = []
    for i, a in enumerate(INFANTARIA):
        for b in INFANTARIA[i + 1:]:
            if a not in assinaturas or b not in assinaturas:
                continue
            inter, iou, contido = comparar(assinaturas[a], assinaturas[b])
            pares.append((contido, iou, inter, a, b))
    pares.sort(reverse=True)
    print("pares ordenados pela sobreposicao das assinaturas:")
    print("%-16s %-16s %8s %6s %6s" % ("peca A", "peca B", "contido", "iou", "px"))
    gemeos = 0
    for contido, iou, inter, a, b in pares:
        marca = "MESMA PECA" if contido >= LIMITE_GEMEO and iou >= LIMITE_GEMEO else ""
        if marca:
            gemeos += 1
        print("%-16s %-16s %8.3f %6.3f %6d %s" % (a, b, contido, iou, inter, marca))
    print("")
    print("pares de mesma peca: %d de %d" % (gemeos, len(pares)))
    return 0


if __name__ == "__main__":
    sys.exit(principal(sys.argv[1:]))
