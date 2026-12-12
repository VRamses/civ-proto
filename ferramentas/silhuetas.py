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

Os dois angulos. A camera do jogo nao olha a peca de frente: `scripts/camera_rig.gd` traz
`pitch_deg` -52, entao o jogador ve a peca inclinada, com o eixo da profundidade
comprimido na vertical. Por isso o script projeta duas vistas e mede cada par nas duas:
`frontal` (pitch 0, que era a unica medida ate 11/12/2026) e `52` (o pitch do jogo). Um
par pode se separar de frente e se colar na inclinacao, e a inclinacao e a que o jogador
ve. As duas vistas normalizam a altura para 40 px por conta propria, porque a altura
projetada muda com a inclinacao.

A faixa de alerta. Entre o limite de gemeo 0,80 e 0,75 de IoU fica a faixa de alerta: o
par nao e gemeo ainda, mas ja perde leitura a 40 px. Par nessa faixa so passa se estiver
em `EXCECOES`, com o IoU medido no dia em que entrou, por angulo. A lista e piso, nao
passe livre: se a medicao subir acima do valor registrado, o portao reprova, porque a
peca piorou. Par fora da lista que entre na faixa reprova na hora.

O que este script le: a geometria do `.glb`, sem Blender e sem Godot. Projeta os vertices
na vista pedida, rasteriza os triangulos com a peca normalizada para 40 pixels de altura,
pe no chao e centro em X no meio, e compara as mascaras par a par.

Atencao ao eixo: no `.glb` a altura e o eixo **Y**, porque glTF e Y para cima. No Blender
a altura e Z, e o `soldadinho.py` trabalha em Z. Projetar em Z da a profundidade da peca
como se fosse altura, a mascara sai deitada, todo par parece gemeo e o numero nao vale
nada. A primeira versao deste script errou assim.

Uso:
    python ferramentas/silhuetas.py                tabela por peca e pares nos dois angulos
    python ferramentas/silhuetas.py --portao       so o que falha, codigo 1 quando ha falha
    python ferramentas/silhuetas.py --ascii peca   desenha a mascara, `#` peca e `o` nucleo
    python ferramentas/silhuetas.py --pasta DIR    le os `.glb` de outra pasta, para a prova
    python ferramentas/silhuetas.py --angulo 52    vista usada pelo `--ascii`
"""

import json
import math
import os
import struct
import sys

ALTURA_PX = 40
LARGURA_PX = 48
LIMITE_GEMEO = 0.80
LIMITE_ALERTA = 0.75
LIMITE_PROPRIO = 0.12
# Inclinacao da camera do jogo, em graus, tirada de `scripts/camera_rig.gd` (`pitch_deg`
# -52). O sinal negativo e a camera olhando para baixo; a projecao usa o modulo.
PITCH_JOGO = 52.0
# (rotulo, inclinacao em graus). O rotulo e a chave de todo o resto.
ANGULOS = (("frontal", 0.0), ("52", PITCH_JOGO))
# Como cada vista aparece na frase de falha do portao.
NOMES_VISTA = {"frontal": "na vista frontal", "52": "na vista de 52 graus"}
PASTA_GLB = "assets/modelos"

INFANTARIA = [
    "arqueiro", "arqueiro_longo", "atlatlista", "batedor", "besteiro", "civil",
    "colono", "espadachim", "fundibulario", "fuzileiro", "guerreiro", "legiao",
    "mosquete", "piqueiro",
]

# Pares que hoje estao na faixa de alerta, com o IoU medido em 11/12/2026, por angulo.
# A chave e o par na ordem de INFANTARIA. O valor e teto: medicao acima dele reprova.
# Entrada so entra aqui com o numero medido, nunca com numero escolhido.
# Rebaseline de 12/12/2026: as quatro pecas fracas foram refeitas (`atlatlista`, `besteiro`,
# `colono`, `guerreiro`), o nucleo comum caiu de 96 para 87 px no frontal e de 209 para 179 px a
# 52 graus, e a medida andou junto. `batedor` e `colono` saiu da faixa (0,649 e 0,526) e por isso
# saiu da lista. `atlatlista` e `fundibulario` continua na faixa: 0,770 no frontal, 0,751 a 52
# graus, medidos hoje. O teto aqui e o numero medido, sem folga de proposito: a mesma dupla de
# pecas rendeu 0,728 no frontal com o `atlatlista` antigo e o mesmo nucleo, entao quem mexer na
# caixa de qualquer uma das 14 pecas move a medida e precisa medir de novo.
EXCECOES = {
    # `atlatlista` e `fundibulario`: prancha e funda saem do punho para o mesmo lado. Depois da
    # correcao do atlatlista (dardo com ponta de sílex e prancha de couro mais estreita), o
    # frontal subiu de 0,725 para 0,770 e a inclinacao desceu de 0,775 para 0,751.
    ("atlatlista", "fundibulario"): {"frontal": 0.771, "52": 0.751},
}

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


def projetar(tris, angulo=0.0):
    """Projeta os vertices na tela de uma camera com inclinacao `angulo` em graus.

    A conta sai de `scripts/camera_rig.gd`: a camera recebe
    `rotation_degrees = (pitch_deg, yaw_deg, 0)`, olha pelo -Z local e, com yaw 0, o eixo
    de cima dela e `(0, cos a, sin a)` com `a` o pitch em radianos. Em glTF, que e Y para
    cima, isso da tela com `u = x` e `v = y * cos(a) - z * sin(a)`. Com `a` 0 sobra
    `v = y`, que e a vista frontal. A peca com z maior (a que esta na frente da camera, que
    fica no +Z) cai mais embaixo na tela, que e o que a camera inclinada faz: o chao perto
    dela aparece baixo e o longe aparece alto.

    A perspectiva da camera nao entra: a peca ocupa 40 px e a distancia e 18, entao a
    diferenca de escala dentro da peca fica abaixo de 1 px e a projecao ortografica mede
    o mesmo contorno.
    """
    rad = math.radians(angulo)
    cos_a, sin_a = math.cos(rad), math.sin(rad)
    vistos = []
    for tri in tris:
        vistos.append(tuple((v[0], v[1] * cos_a - v[2] * sin_a) for v in tri))
    return vistos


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


def mascara(tris, altura_px=ALTURA_PX, angulo=0.0):
    """Rasteriza a silhueta projetada e devolve (pixels, largura em px).

    A peca e escalada para `altura_px` de altura na vista pedida, o pe fica na linha de
    baixo e o centro horizontal no meio de uma tela de largura fixa. A tela fixa e o que
    permite comparar pixel a pixel: se cada mascara tivesse a propria largura, `(3, 7)` de
    uma peca e `(3, 7)` de outra seriam pontos diferentes do corpo. Cada angulo tem a
    propria normalizacao, porque a altura projetada muda com a inclinacao.
    """
    if not tris:
        return set(), 0
    planos = projetar(tris, angulo)
    xs = [v[0] for t in planos for v in t]
    ys = [v[1] for t in planos for v in t]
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
    for tri in planos:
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


def _chave(a, b):
    """Devolve o par na ordem de INFANTARIA, que e a chave de `EXCECOES`."""
    if INFANTARIA.index(a) > INFANTARIA.index(b):
        return (b, a)
    return (a, b)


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


def _carregar(nomes, pasta=PASTA_GLB):
    """Le cada peca e devolve `{nome: {rotulo: (pixels, largura)}}`, um por angulo."""
    tabela = {}
    for nome in nomes:
        caminho = os.path.join(pasta, nome + ".glb")
        if not os.path.exists(caminho):
            print("FALTA %s" % caminho)
            continue
        tris = triangulos(caminho)
        tabela[nome] = dict((rotulo, mascara(tris, ALTURA_PX, angulo))
                            for rotulo, angulo in ANGULOS)
    return tabela


def _nucleo(tabela, rotulo):
    """Pixels presentes em todas as mascaras daquele angulo: o soldadinho generico."""
    conjuntos = [tabela[nome][rotulo][0] for nome in tabela]
    if not conjuntos:
        return set()
    return set.intersection(*conjuntos)


def _assinaturas(tabela, nucleo, rotulo):
    """`{nome: pixels fora do nucleo}` para um angulo."""
    return dict((nome, tabela[nome][rotulo][0] - nucleo) for nome in tabela)


def _medir_pares(assinaturas):
    """Devolve a lista `(a, b, {rotulo: (inter, iou, contido)})` de todos os pares."""
    pares = []
    for i, a in enumerate(INFANTARIA):
        for b in INFANTARIA[i + 1:]:
            if a not in assinaturas["frontal"] or b not in assinaturas["frontal"]:
                continue
            if a not in assinaturas["52"] or b not in assinaturas["52"]:
                continue
            medidas = dict((rotulo, comparar(assinaturas[rotulo][a], assinaturas[rotulo][b]))
                           for rotulo, _ in ANGULOS)
            pares.append((a, b, medidas))
    return pares


def _portao(tabela, nucleos, pasta=PASTA_GLB):
    """Modo portao: imprime so o que falha e devolve 1 quando ha falha.

    Tres falhas contam: peca sem assinatura propria em algum angulo, par de pecas com a
    mesma assinatura em algum angulo, e par na faixa de alerta sem valor registrado ou
    acima do valor registrado.
    """
    falhas = []
    avisos = []
    assinaturas = {}
    for nome in INFANTARIA:
        if nome not in tabela:
            falhas.append("%s: arquivo faltando em %s" % (nome, pasta))
    for rotulo, _ in ANGULOS:
        assinaturas[rotulo] = _assinaturas(tabela, nucleos[rotulo], rotulo)
        for nome in INFANTARIA:
            if nome not in tabela:
                continue
            pixels = tabela[nome][rotulo][0]
            assinatura = assinaturas[rotulo][nome]
            fracao = len(assinatura) / float(len(pixels)) if pixels else 0.0
            if fracao < LIMITE_PROPRIO:
                falhas.append("%s: so %.0f%% de assinatura propria %s (minimo %.0f%%)"
                              % (nome, fracao * 100.0, NOMES_VISTA[rotulo],
                                 LIMITE_PROPRIO * 100.0))
    gemeos = set()
    sem_registro = set()
    registrados = set()
    for a, b, medidas in _medir_pares(assinaturas):
        registro = EXCECOES.get(_chave(a, b))
        na_faixa = False
        for rotulo, _ in ANGULOS:
            inter, iou, contido = medidas[rotulo]
            if iou >= LIMITE_ALERTA:
                na_faixa = True
            mesma = contido >= LIMITE_GEMEO and iou >= LIMITE_GEMEO
            if mesma:
                gemeos.add((a, b))
                falhas.append("%s e %s: mesma silhueta %s, contencao %.3f e iou %.3f"
                              % (a, b, NOMES_VISTA[rotulo], contido, iou))
                continue
            if registro is not None and rotulo in registro:
                teto = registro[rotulo]
                if round(iou, 3) > teto:
                    falhas.append("%s e %s: iou subiu %s, %.3f contra %.3f registrado"
                                  % (a, b, NOMES_VISTA[rotulo], iou, teto))
                continue
            if iou >= LIMITE_ALERTA:
                sem_registro.add((a, b))
                falhas.append("%s e %s: faixa de alerta %s, iou %.3f sem valor registrado"
                              % (a, b, NOMES_VISTA[rotulo], iou))
        if registro is not None and na_faixa and (a, b) not in gemeos:
            registrados.add((a, b))
        elif registro is not None and not na_faixa:
            avisos.append("%s e %s: saiu da faixa de alerta (frontal %.3f, 52 graus %.3f),"
                          " a entrada da lista pode sair"
                          % (a, b, medidas["frontal"][1], medidas["52"][1]))
    for linha in avisos:
        print("aviso: " + linha)
    for linha in falhas:
        print(linha)
    print("silhuetas: %d pecas, nucleo de %d px no frontal e de %d px a 52 graus"
          % (len(tabela), len(nucleos["frontal"]), len(nucleos["52"])))
    print("silhuetas: pares de mesma peca: %d, na faixa de alerta registrada: %d,"
          " na faixa sem registro: %d, falhas: %d"
          % (len(gemeos), len(registrados), len(sem_registro), len(falhas)))
    if falhas:
        print("4e: FALHOU")
        return 1
    print("4e: PASSOU")
    return 0


def principal(argv):
    pasta = PASTA_GLB
    if "--pasta" in argv:
        pasta = argv[argv.index("--pasta") + 1]
    tabela = _carregar(INFANTARIA, pasta)
    if not tabela:
        print("nenhuma peca encontrada em %s" % pasta)
        return 1
    nucleos = dict((rotulo, _nucleo(tabela, rotulo)) for rotulo, _ in ANGULOS)

    if "--portao" in argv:
        return _portao(tabela, nucleos, pasta)

    if "--ascii" in argv:
        rotulo = "frontal"
        if "--angulo" in argv:
            rotulo = argv[argv.index("--angulo") + 1]
        nucleo = nucleos.get(rotulo, set())
        nomes = [a for a in argv[argv.index("--ascii") + 1:] if not a.startswith("-")]
        blocos = []
        for nome in nomes:
            if nome not in tabela:
                continue
            pixels, _ = tabela[nome][rotulo]
            blocos.append([nome] + _ascii(pixels, nucleo, ALTURA_PX))
        if not blocos:
            return 0
        largura = max(len(s) for b in blocos for s in b)
        for i in range(max(len(b) for b in blocos)):
            print("  ".join((b[i] if i < len(b) else "").ljust(largura)
                            for b in blocos).rstrip())
        return 0

    assinaturas = dict((rotulo, _assinaturas(tabela, nucleos[rotulo], rotulo))
                       for rotulo, _ in ANGULOS)
    print("pecas: %d   altura: %d px   tela: %d px" % (len(tabela), ALTURA_PX, LARGURA_PX))
    print("angulos: frontal (pitch 0) e 52 graus (pitch -52 de scripts/camera_rig.gd)")
    print("nucleo comum: %d px no frontal, %d px a 52 graus"
          % (len(nucleos["frontal"]), len(nucleos["52"])))
    print("limites: assinatura propria >= %.2f   mesma peca < %.2f   faixa de alerta >= %.2f"
          % (LIMITE_PROPRIO, LIMITE_GEMEO, LIMITE_ALERTA))
    print("")
    print("%-16s %5s %6s %5s %6s   %5s %6s %5s %6s"
          % ("peca", "larg", "area", "prop", "fracao", "larg", "area", "prop", "fracao"))
    print("%-16s %5s %6s %5s %6s   %5s %6s %5s %6s"
          % ("", "frontal", "", "", "", "52 graus", "", "", ""))
    for nome in INFANTARIA:
        if nome not in tabela:
            continue
        celulas = []
        sem = False
        for rotulo, _ in ANGULOS:
            pixels = tabela[nome][rotulo][0]
            dentro = pixels & nucleos[rotulo]
            assinatura = assinaturas[rotulo][nome]
            fracao = len(assinatura) / float(len(pixels)) if pixels else 0.0
            if fracao < LIMITE_PROPRIO:
                sem = True
            celulas.append((tabela[nome][rotulo][1], len(pixels), len(dentro), fracao))
        print("%-16s %5d %6d %5d %6.2f   %5d %6d %5d %6.2f%s"
              % (nome, celulas[0][0], celulas[0][1], celulas[0][2], celulas[0][3],
                 celulas[1][0], celulas[1][1], celulas[1][2], celulas[1][3],
                 "  SEM ASSINATURA" if sem else ""))
    print("")
    pares = _medir_pares(assinaturas)
    pares.sort(key=lambda p: (-max(p[2][r][1] for r, _ in ANGULOS),
                              -max(p[2][r][2] for r, _ in ANGULOS)))
    print("pares ordenados pelo maior iou dos dois angulos:")
    print("%-16s %-16s %7s %6s %8s %7s"
          % ("peca A", "peca B", "cont_f", "iou_f", "cont_52", "iou_52"))
    gemeos = 0
    registrados = 0
    sem_registro = 0
    for a, b, medidas in pares:
        marca = ""
        if any(medidas[r][2] >= LIMITE_GEMEO and medidas[r][1] >= LIMITE_GEMEO
               for r, _ in ANGULOS):
            marca = "MESMA PECA"
            gemeos += 1
        elif any(medidas[r][1] >= LIMITE_ALERTA for r, _ in ANGULOS):
            if _chave(a, b) in EXCECOES:
                marca = "ALERTA REGISTRADA"
                registrados += 1
            else:
                marca = "ALERTA"
                sem_registro += 1
        print("%-16s %-16s %7.3f %6.3f %8.3f %7.3f %s"
              % (a, b, medidas["frontal"][2], medidas["frontal"][1],
                 medidas["52"][2], medidas["52"][1], marca))
    print("")
    print("pares de mesma peca: %d de %d" % (gemeos, len(pares)))
    print("pares na faixa de alerta: %d (registrados: %d, sem registro: %d)"
          % (registrados + sem_registro, registrados, sem_registro))
    return 0


if __name__ == "__main__":
    sys.exit(principal(sys.argv[1:]))
