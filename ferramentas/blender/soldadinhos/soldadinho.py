# Construtor parametrico das pecas de soldado do CivProto.
# Uma anatomia comum, uma tabela de pecas e uma arma por peca: peca nova e linha de dados.
# Regras em ferramentas/blender/soldadinhos/regra-de-construcao.md.
#
# Uso:
#   blender -b --factory-startup --python soldadinho.py -- <peca> <saida.glb> <saida.png>
#
# Sem SUBSURF, sem SKIN e sem DECIMATE: a peca nasce dentro do orcamento de 700 a 800 triangulos.

import bpy
import math
import sys
from mathutils import Vector

# A paleta esta em sRGB e o atributo Col guarda linear: por isso o c ** 2.2 em _novo().
PALETA = {
    "pele": (0.63, 0.45, 0.33),
    "ferro": (0.46, 0.48, 0.52),
    "ferro_escuro": (0.26, 0.28, 0.31),
    "bronze": (0.50, 0.33, 0.15),
    "bronze_escuro": (0.38, 0.26, 0.13),
    "tecido": (0.20, 0.28, 0.42),
    "tecido_claro": (0.30, 0.38, 0.52),
    "verde": (0.22, 0.33, 0.20),
    "verde_claro": (0.34, 0.45, 0.28),
    "couro": (0.31, 0.21, 0.13),
    "ouro": (0.66, 0.50, 0.17),
    "vermelho": (0.52, 0.13, 0.12),
    "branco": (0.80, 0.78, 0.72),
    "bege": (0.62, 0.56, 0.44),
    "terra": (0.42, 0.30, 0.19),
    "linho": (0.74, 0.70, 0.58),
    "ocre": (0.60, 0.44, 0.22),
    "pelo": (0.22, 0.14, 0.09),
    "madeira": (0.40, 0.26, 0.14),
}
PARTES = []
EIXO_Z = Vector((0.0, 0.0, 1.0))


def _novo(nome, bm, cor):
    me = bpy.data.meshes.new(nome)
    bm.to_mesh(me)
    bm.free()
    for p in me.polygons:
        p.use_smooth = False
    ob = bpy.data.objects.new(nome, me)
    bpy.context.collection.objects.link(ob)
    ca = me.color_attributes.new(name="Col", type='FLOAT_COLOR', domain='POINT')
    r, g, b = [c ** 2.2 for c in PALETA[cor]]
    for v in me.vertices:
        ca.data[v.index].color = (r, g, b, 1.0)
    PARTES.append(ob)
    return ob


def _bm():
    import bmesh
    return bmesh.new()


def caixa(nome, larg, prof, alt, centro, rot=None, cor="tecido"):
    bm = _bm()
    import bmesh
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co.x *= larg
        v.co.y *= prof
        v.co.z *= alt
    ob = _novo(nome, bm, cor)
    ob.location = Vector(centro)
    if rot:
        ob.rotation_euler = rot
    return ob


def conico(nome, r1, r2, alt, centro, rot=None, cor="tecido", lados=8):
    bm = _bm()
    import bmesh
    bmesh.ops.create_cone(bm, cap_ends=True, segments=lados, radius1=r1, radius2=r2, depth=alt)
    ob = _novo(nome, bm, cor)
    ob.location = Vector(centro)
    if rot:
        ob.rotation_euler = rot
    return ob


def esfera(nome, raio, centro, cor="pele", seg=8, anel=5):
    bm = _bm()
    import bmesh
    bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=anel, radius=raio)
    ob = _novo(nome, bm, cor)
    ob.location = Vector(centro)
    return ob


def entre(nome, raio, a, b, cor="tecido", lados=6):
    a, b = Vector(a), Vector(b)
    d = b - a
    comp = d.length
    if comp <= 0.0001:
        return None
    rot = EIXO_Z.rotation_difference(d.normalized()).to_euler()
    return conico(nome, raio, raio, comp, (a + b) / 2.0, (rot.x, rot.y, rot.z), cor, lados)


def entre_afina(nome, r1, r2, a, b, cor="tecido", lados=6):
    a, b = Vector(a), Vector(b)
    d = b - a
    rot = EIXO_Z.rotation_difference(d.normalized()).to_euler()
    return conico(nome, r1, r2, d.length, (a + b) / 2.0, (rot.x, rot.y, rot.z), cor, lados)


def _curva(rotulo, a, b, bojo, raio, cor, partes=4, lados=5):
    # Bezier quadratico de a ate b passando por bojo. Peca curva de verdade (arco, corda da funda):
    # com dois segmentos retos o arco lia como cajado e a corda como varinha, defeitos que o dono
    # viu em 10/12/2026.
    a, b, bojo = Vector(a), Vector(b), Vector(bojo)
    controle = bojo * 2.0 - (a + b) / 2.0
    anterior = a
    for i in range(1, partes + 1):
        t = i / float(partes)
        ponto = (a * (1.0 - t) ** 2 + controle * (2.0 * (1.0 - t) * t) + b * t ** 2)
        entre("%s_%d" % (rotulo, i - 1), raio, anterior, ponto, cor, lados)
        anterior = ponto


def punho_fechado(rotulo, centro, direcao, cor="pele"):
    # Mao de brinquedo e punho fechado: caixa comprida no eixo da peca mais o polegar atravessado.
    # O eixo vem da arma quando ela e longa e fina, e nao do antebraco: com o eixo do antebraco a
    # caixa cortava o cano de travers e o fuzil aparecia ao lado da mao, sem pegada (defeito que o
    # dono viu em 10/12/2026). Esfera solta na ponta nao le como pegada, defeito anterior na espada.
    eixo = direcao.normalized()
    rot = EIXO_Z.rotation_difference(eixo).to_euler()
    caixa("mao_" + rotulo, 0.048, 0.046, 0.070, centro.to_tuple(),
          rot=(rot.x, rot.y, rot.z), cor=cor)
    perp = eixo.cross(Vector((0.0, 1.0, 0.0)))
    if perp.length < 0.2:
        perp = eixo.cross(Vector((1.0, 0.0, 0.0)))
    perp = perp.normalized()
    caixa("polegar_" + rotulo, 0.024, 0.022, 0.030,
          (centro + perp * 0.019 - eixo * 0.014).to_tuple(),
          rot=(rot.x, rot.y, rot.z), cor=cor)


# --------------------------------------------------------------------------------------------
# Lei do braco. O cotovelo deixou de ser coordenada fixa por peca: e resolvido por cinematica
# inversa de dois ossos, com comprimento fixo e vetor polo. Era a coordenada fixa que deixava o
# antebraco dentro do peito em 11 das 14 pecas (reprovacao do Opus 5.5 em 10/12/2026).
# --------------------------------------------------------------------------------------------

OSSO_BRACO = 0.100
OSSO_ANTEBRACO = 0.115
TETO_DE_INFANTARIA = 2500
TRONCO_X = 0.104
TRONCO_Y = 0.092
TRONCO_Z = (0.330, 0.600)
MAO_FORA = []
ALCANCOS = []
PECA_ATUAL = [""]


def cotovelo_de(ombro, mao, polo, osso=OSSO_BRACO, antebraco=OSSO_ANTEBRACO):
    # Duas esferas de raio fixo: o cotovelo fica no circulo onde elas se cruzam, e o polo escolhe
    # o ponto desse circulo. Sem polo o braco girava para dentro do corpo em vez de para fora.
    ombro, mao = Vector(ombro), Vector(mao)
    eixo = mao - ombro
    dist = eixo.length
    if dist < 1e-4:
        return ombro + Vector(polo).normalized() * osso
    eixo = eixo / dist
    dist = min(dist, osso + antebraco - 0.002)
    p = Vector(polo)
    p = p - eixo * p.dot(eixo)
    if p.length < 1e-4:
        p = Vector((0.0, 0.0, -1.0))
        p = p - eixo * p.dot(eixo)
    p = p.normalized()
    a = (osso * osso - antebraco * antebraco + dist * dist) / (2.0 * dist)
    h = max(osso * osso - a * a, 0.0) ** 0.5
    return ombro + eixo * a + p * h


def fora_do_tronco(ponto, ombro):
    # Guarda da lei: cotovelo e antebraco nao entram no volume do tronco. Se entram, o ponto sai
    # pelo lado do ombro, que e o lado onde o braco esta.
    ponto = Vector(ponto)
    dentro = (abs(ponto.x) < TRONCO_X and -TRONCO_Y < ponto.y < 0.070
              and TRONCO_Z[0] < ponto.z < TRONCO_Z[1])
    if dentro:
        sinal = 1.0 if Vector(ombro).x >= 0.0 else -1.0
        ponto.x = sinal * TRONCO_X
    return ponto

def braco(rotulo, ombro, mao, cor_braco="tecido", cor_mao="pele", raio=0.033,
          cor_ombro=None, cor_punho=None, cotovelo=None, antebraco_nu=False,
          cor_bracelete=None, eixo_punho=None):
    ombro, mao = Vector(ombro), Vector(mao)
    # O cotovelo que a peca sugere vira apenas a direcao do polo: o ponto final vem da lei.
    polo = (Vector(cotovelo) - (ombro + mao) / 2.0) if cotovelo else None
    if polo is None or polo.length < 1e-4:
        polo = Vector((1.0 if ombro.x >= 0.0 else -1.0, 0.30, -1.0))
    meio = fora_do_tronco(cotovelo_de(ombro, mao, polo), ombro)
    distancia = (mao - ombro).length
    ALCANCOS.append("%s %.3f de %.3f" % (rotulo, distancia, OSSO_BRACO + OSSO_ANTEBRACO))
    # A lei cobra o alcance do ombro ate a mao, e nao o antebraco: mao fora da esfera de alcance
    # quer dizer empunhadura no lugar errado, e o conserto e mover a arma, nao o braco.
    if distancia > OSSO_BRACO + OSSO_ANTEBRACO:
        MAO_FORA.append("%s/%s %.3f ombro(%.3f %.3f %.3f) mao(%.3f %.3f %.3f)" % (PECA_ATUAL[0], rotulo, distancia, ombro.x, ombro.y, ombro.z, mao.x, mao.y, mao.z))
    esfera("ombro_" + rotulo, raio * 1.22, ombro, cor_ombro or cor_braco, 5, 3)
    entre("braco_" + rotulo, raio, ombro, meio, cor_braco, 6)
    esfera("cotovelo_" + rotulo, raio * 1.02, meio, cor_braco, 5, 3)
    if cor_punho:
        corte = meio.lerp(mao, 0.66)
        entre("antebraco_" + rotulo, raio * 0.90, meio, corte, cor_braco, 6)
        entre("punho_" + rotulo, raio * 0.94, corte, mao, cor_punho, 6)
    else:
        entre("antebraco_" + rotulo, raio * (0.80 if antebraco_nu else 0.90), meio, mao,
              cor_braco, 6)
    if cor_bracelete:
        # bracelete de couro ou bronze no antebraco: fecha o braco nu da tunica antiga
        entre("bracelete_" + rotulo, raio * 1.16, meio.lerp(mao, 0.30), meio.lerp(mao, 0.72),
              cor_bracelete, 6)
    punho_fechado(rotulo, mao, eixo_punho if eixo_punho else (mao - meio), cor_mao)


# --------------------------------------------------------------------------------------------
# Armas. Cada uma devolve os pontos onde as maos fecham.
# --------------------------------------------------------------------------------------------

def arma_gladio(cfg):
    # Espada curta empunhada na direita, ponta para cima e para fora do corpo. Dentro do peito
    # ela lia como tira cinza na tunica, que foi o defeito do primeiro desenho.
    punho = Vector((0.146, -0.104, 0.384))
    eixo = Vector((0.198, -0.112, 0.974)).normalized()
    ponta = punho + eixo * 0.252
    rot = EIXO_Z.rotation_difference(eixo).to_euler()
    # Lamina escura e guarda dourada: em ferro claro sobre a tunica creme a espada sumia, e o dono
    # viu isso em 10/12/2026. O contraste e o que faz a peca ler como espada a 40 pixels.
    caixa("lamina", 0.040, 0.014, 0.208, (punho + eixo * 0.136).to_tuple(),
          rot=(rot.x, rot.y, rot.z), cor="ferro_escuro")
    entre_afina("ponta_lamina", 0.028, 0.002, punho + eixo * 0.232, ponta, "ferro_escuro", 4)
    caixa("guarda", 0.104, 0.034, 0.020, (punho + eixo * 0.030).to_tuple(),
          rot=(rot.x, rot.y, rot.z), cor="ouro")
    esfera("pomo", 0.019, punho - eixo * 0.018, "ouro", 6, 4)
    return (punho + eixo * 0.006, punho + eixo * 0.020)


def arma_fuzil(cfg):
    # Mosquete apoiado no chao ao lado do pe direito, com a mao direita fechando na madeira na
    # altura do quadril e o braco esquerdo caido ao lado do corpo. Antes as duas maos fechavam na
    # peca e o braco esquerdo atravessava o peito de ponta a ponta, o que o dono reprovou em
    # 10/12/2026: com uma mao so a peca continua lendo como mosquete de sentinela e a anatomia
    # fecha.
    culatra = Vector((0.126, 0.022, 0.020))
    boca = Vector((0.124, -0.094, 0.634))
    eixo = (boca - culatra).normalized()
    comp = (boca - culatra).length
    rot = EIXO_Z.rotation_difference(eixo).to_euler()
    entre_afina("coronha", 0.028, 0.017, culatra, culatra + eixo * (comp * 0.58), "madeira", 6)
    entre("cano", 0.018, culatra + eixo * (comp * 0.56), boca, "ferro_escuro", 6)
    entre("boca_cano", 0.024, boca - eixo * 0.034, boca, "ouro", 6)
    conico("baioneta", 0.009, 0.001, 0.058, boca + eixo * 0.029, (rot.x, rot.y, rot.z), "ferro", 6)
    # punho centrado no eixo da madeira, na altura do quadril
    return (culatra + eixo * (comp * 0.62), Vector(MAOS_CAIDAS[1]))


def arma_fuzil_ombro(cfg):
    # Fuzil descansado no chao ao lado do pe direito ("descansar armas"): a coronha toca o chao, o
    # cano se apoia no ombro e a mao direita fecha na madeira na altura do quadril. Antes a coronha
    # flutuava na altura do quadril e a mao fechava no cano fino acima dela, entao a peca lia como
    # cacete pendurado com a mao apoiada em cima: defeito que o dono viu em 10/12/2026.
    culatra = Vector((0.206, 0.034, 0.016))
    boca = Vector((0.150, -0.032, 0.796))
    eixo = (boca - culatra).normalized()
    comp = (boca - culatra).length
    rot = EIXO_Z.rotation_difference(eixo).to_euler()
    # A madeira cobre so o terco de baixo, como num fuzil de verdade: da coronha no chao ate a
    # chapa, e o cano escuro domina o resto do comprimento. A v3 tinha a madeira ate 60% da peca e
    # lia como remo apoiado no corpo.
    entre_afina("coronha", 0.030, 0.016, culatra, culatra + eixo * (comp * 0.46), "madeira", 6)
    entre("cano", 0.0135, culatra + eixo * (comp * 0.44), boca, "ferro_escuro", 6)
    caixa("boca_cano", 0.017, 0.017, 0.026, (boca - eixo * 0.020).to_tuple(),
          rot=(rot.x, rot.y, rot.z), cor="ouro")
    caixa("chapa", 0.031, 0.031, 0.012, (culatra + eixo * 0.006).to_tuple(),
          rot=(rot.x, rot.y, rot.z), cor="bronze")
    # A mao fecha na madeira na altura da coxa, que e onde a mao chega com o braco caido.
    return (culatra + eixo * (comp * 0.44), culatra + eixo * (comp * 0.24))


def arma_sarissa(cfg):
    # Pica longa apoiada no chao ao lado do pe direito, com a mao direita na haste na altura do
    # ombro quando a esquerda esta no escudo.
    # A pica do legiao, que leva escudo, planta em diagonal para fora: o medidor de silhueta
    # achou ele e o espadachim com 0,931 de sobreposicao, e a diagonal e o que os separa a 40 px.
    # O piqueiro, sem escudo, mantem a pica na vertical, que e a identidade dele.
    if cfg["escudo"]:
        pe = Vector((0.064, -0.030, 0.020))
        topo = Vector((0.237, -0.010, 0.762))
    else:
        pe = Vector((0.150, -0.048, 0.020))
        topo = Vector((0.192, 0.016, 0.762))
    eixo = (topo - pe).normalized()
    comp = (topo - pe).length
    rot = EIXO_Z.rotation_difference(eixo).to_euler()
    entre("haste", 0.011, pe, topo, "madeira", 6)
    entre_afina("ponta_pica", 0.020, 0.001, topo, topo + eixo * 0.086, "ferro", 6)
    # Com escudo a mao esquerda vai para o escudo, entao so a direita fecha na haste: sem essa
    # condicao ficava uma faixa de dedos solta na lanca, na altura do quadril. A altura da mao
    # subiu de 46% para 70% da haste (altura do ombro) porque na altura do quadril o antebraco
    # deitava sobre a coxa e lia como faixa verde atravessada: o dono reprovou a anatomia do
    # piqueiro em 10/12/2026. O punho fecha centrado no eixo, como no fuzil.
    fracao_mao = 0.70 if cfg["escudo"] else 0.46
    # Uma mao so: com a pica ao lado do pe direito, a esquerda nao alcanca a haste em altura nenhuma
    # (ficava a 0,396 do ombro esquerdo). Era essa a anatomia sem sentido que o dono reprovou no
    # piqueiro em 10/12/2026. A esquerda cai ao lado do corpo, como no fuzil.
    for i, fracao in enumerate((fracao_mao,)):
        ponto = pe + eixo * (comp * fracao)
        caixa("dedos_%d" % i, 0.042, 0.016, 0.046, ponto.to_tuple(),
              rot=(rot.x, rot.y, rot.z), cor="pele")
    mao_d = pe + eixo * (comp * fracao_mao)
    if cfg["escudo"]:
        return (mao_d, mao_d)
    return (mao_d, pe + eixo * (comp * 0.32))


def arma_pilum(cfg):
    # Pilum do legiao: haste de madeira plantada no chao ao lado do pe direito, talo de ferro fino
    # e ponta piramidal, com a mao direita fechando na madeira na altura do quadril. O legiao leva
    # o escudo na esquerda, entao a direita e a unica mao na arma.
    # O talo comprido de ferro e o que separa o pilum da pica a 40 pixels: a pica e uma linha fina
    # de ponta curta, o pilum tem um terco de metal no alto. A pica tambem sai da peca, porque a
    # legiao e romana e a sarissa e macedonia.
    base = Vector((0.100, 0.014, 0.020))
    topo = Vector((0.150, -0.026, 0.598))
    eixo = (topo - base).normalized()
    comp = (topo - base).length
    rot = EIXO_Z.rotation_difference(eixo).to_euler()
    entre("haste_pilum", 0.010, base, topo, "madeira", 6)
    talo = topo + eixo * 0.014
    entre("talo_pilum", 0.006, talo, talo + eixo * 0.186, "ferro_escuro", 5)
    # A luva era uma caixa de 2,6 cm quadrada e lia como cubo cinza solto no peito. Virou colar
    # conico de 1,4 cm de raio, que cobre o encaixe da madeira com o ferro sem inventar volume.
    conico("luva_pilum", 0.014, 0.011, 0.026, (topo + eixo * 0.010).to_tuple(),
           rot=(rot.x, rot.y, rot.z), cor="ferro", lados=8)
    # A ponta em ferro claro sumia contra ceu e contra terreno claro. Ferro escuro e mais larga:
    # o alto da peca vira uma linha escura continua, que e o que separa o pilum da pica.
    entre_afina("ponta_pilum", 0.020, 0.002, talo + eixo * 0.186, talo + eixo * 0.250,
                "ferro_escuro", 4)
    # A mao fecha na madeira na altura do quadril: 0,122 do ombro, contra o teto de 0,215 da lei
    # do braco. Mais alto o antebraco deita sobre a coxa, que foi o defeito do piqueiro. O segundo
    # ponto devolvido e outro ponto da haste, so para o punho girar no eixo dela.
    mao = base + eixo * (comp * 0.72)
    return (mao, mao + eixo * 0.06)


def arma_funda(cfg):
    # Funda no giro: a mao direita sobe acima do ombro, a corda sai num arco aberto e a pedra
    # grande fecha a ponta. Antes eram uma corda de 6 cm e uma pedra de 2,4 cm coladas no quadril,
    # que nao apareciam a 40 pixels e deixavam o fundibulario igual ao batedor.
    mao = Vector((0.176, -0.086, 0.648))
    # A pedra desce ate a altura do quadril e a corda abre num arco para fora: com 0,10 de corda
    # colada no ombro a funda lia como martelo, e era o defeito do fundibulario.
    pedra = Vector((0.226, -0.118, 0.408))
    _curva("corda_funda", mao, pedra, Vector((0.240, -0.108, 0.520)), 0.007, "couro", partes=6)
    esfera("pedra", 0.030, pedra, "ferro_escuro", 6, 4)
    entre("alca", 0.005, mao + Vector((0.0, 0.0, -0.006)),
          mao + Vector((0.014, 0.026, -0.096)), "couro", 4)
    return (mao, mao)


def arma_bastao(cfg):
    # Batedor: bastao de caminhada plantado na diagonal, do chao a frente ate acima do ombro
    # direito. A diagonal separa a silhueta dele da do fundibulario e da do trabalhador, que
    # carrega o cajado na vertical.
    mao = Vector((0.131, -0.109, 0.420))
    entre("bastao", 0.012, Vector((0.020, -0.110, 0.030)), Vector((0.190, -0.108, 0.650)),
          "madeira", 6)
    return (mao, mao)


def arma_arco(cfg):
    # Arco curto na diagonal com a corda em V puxada ate o rosto: a diagonal e o V sao o que
    # separam o arqueiro dos outros a 40 pixels. Antes era um pau reto com a corda reta entre as
    # pontas e lia como cajado (defeito que o dono viu em 10/12/2026).
    ponta_baixa = Vector((-0.030, -0.132, 0.232))
    ponta_alta = Vector((-0.180, -0.104, 0.690))
    mao = Vector((-0.158, -0.126, 0.436))
    _curva("arco", ponta_baixa, ponta_alta, mao, 0.011, "madeira", partes=5)
    # A corda fecha em V ate a direita, junto ao rosto: o arco e seguro pela esquerda e puxado pela
    # direita. Antes o arco ficava na direita e a corda no centro, a 0,274 do ombro esquerdo, onde
    # nenhum braco chega.
    puxada = Vector((0.030, -0.100, 0.580))
    entre("corda_baixa", 0.003, ponta_baixa, puxada, "branco", 4)
    entre("corda_alta", 0.003, ponta_alta, puxada, "branco", 4)
    return (puxada, mao)


def arma_arco_longo(cfg):
    # Arco longo medieval com a curva para o lado da camera, e a corda reta entre as pontas
    # fechando um D. E o D que le como arco de longe, e o comprimento separa o arqueiro longo
    # do arqueiro de arco curto.
    pe = Vector((-0.075, -0.108, 0.160))
    topo = Vector((-0.174, -0.108, 0.762))
    curva = Vector((-0.208, -0.108, 0.462))
    for i, (a, b) in enumerate(((pe, curva), (curva, topo))):
        entre("arco_%d" % i, 0.011, a, b, "madeira", 5)
    caixa("empunhadura", 0.032, 0.032, 0.078, curva.to_tuple(), cor="couro")
    # A corda reta entre as pontas fechava um D bonito, mas a mao que a segurava ficava a 0,274 do
    # ombro esquerdo. Agora ela fecha em V ate a direita, no rosto, e o arco fica na esquerda.
    puxada = Vector((0.010, -0.086, 0.574))
    entre("corda_baixa", 0.003, pe, puxada, "branco", 4)
    entre("corda_alta", 0.003, topo, puxada, "branco", 4)
    return (puxada, curva + Vector((0.010, 0.0, 0.0)))


def arma_atlatl(cfg):
    # Atlatl na pose de arremesso: braco direito esticado para fora e para baixo, dardo grosso
    # subindo em diagonal com a ponta de silex escura no canto de cima, penas vermelhas no punho e a
    # prancha do arremessador passando dentro da mao, com empunhadura em T embaixo e gancho em cima.
    # A prancha era uma tabua larga na frente do peito, que lia como remo, e a ponta do dardo era um
    # bico claro escondido abaixo do cabelo (defeitos medidos em 12/12/2026).
    mao = Vector((0.196, -0.095, 0.585))
    eixo = Vector((0.340, -0.100, 0.935)).normalized()
    topo = mao + eixo * 0.150
    rot = EIXO_Z.rotation_difference(eixo).to_euler()
    entre("dardo", 0.014, mao - eixo * 0.030, topo, "madeira", 5)
    # ponta de silex de quatro lados, escura e larga, no canto de cima: e o pixel escuro que
    # aparece acima da linha do ombro do lado de fora do corpo, e o que diz que o dardo tem ponta
    entre_afina("ponta_dardo", 0.028, 0.002, topo - eixo * 0.008, topo + eixo * 0.048,
                "ferro_escuro", 4)
    for lado, nome in ((1.0, "dir"), (-1.0, "esq")):
        caixa("pena_%s" % nome, 0.010, 0.030, 0.090,
              (mao - eixo * 0.062 + Vector((0.0, 0.028 * lado, 0.0))).to_tuple(),
              rot=(rot.x, rot.y, rot.z), cor="vermelho")
    # prancha do atlatl: vara fina que passa dentro do punho, desce por tras do antebraco e termina
    # na empunhadura em T. Era a peca que faltava: sem ela o conjunto lia como remo, nao como
    # arremesso
    pe = mao + eixo * 0.070
    base = mao - eixo * 0.150
    eixo_p = (pe - base).normalized()
    rot_p = EIXO_Z.rotation_difference(eixo_p).to_euler()
    entre_afina("prancha", 0.011, 0.007, base, pe, "couro", 5)
    caixa("empunhadura", 0.048, 0.020, 0.026, (base - eixo_p * 0.014).to_tuple(),
          rot=(rot_p.x, rot_p.y, rot_p.z), cor="couro")
    caixa("gancho", 0.014, 0.018, 0.030, (pe + eixo_p * 0.010).to_tuple(),
          rot=(rot_p.x, rot_p.y, rot_p.z), cor="ferro")
    return (mao, mao - eixo * 0.045)


def arma_besta(cfg):
    # Besta em mira na altura do queixo: a coronha encosta no ombro direito, o fuste vai reto para
    # a frente e o arco transversal passa na frente do pescoco. O arco tem 0,34 de ponta a ponta,
    # mais largo que os ombros, e e a unica barra horizontal da figura a 40 pixels: e ele que faz a
    # besta ler. Antes o fuste apontava para baixo e o arco morava dentro da largura do corpo, entao
    # a peca lia como um molho de cacetes no peito (defeito medido em 12/12/2026).
    culatra = Vector((0.110, 0.010, 0.600))
    bico = Vector((-0.020, -0.135, 0.640))
    eixo = (bico - culatra).normalized()
    comp = (bico - culatra).length
    rot = EIXO_Z.rotation_difference(eixo).to_euler()
    entre_afina("fuste", 0.021, 0.014, culatra, bico, "madeira", 6)
    caixa("encosto", 0.040, 0.030, 0.058, (culatra + eixo * 0.010).to_tuple(),
          rot=(rot.x, rot.y, rot.z), cor="couro")
    caixa("chapa", 0.032, 0.024, 0.010, (culatra + eixo * 0.044).to_tuple(),
          rot=(rot.x, rot.y, rot.z), cor="ferro")
    # arco transversal na ponta do fuste: 0,36 de ponta a ponta, na frente do pescoco, com as
    # pontas viradas para a frente e a corda em V puxada ate a noz
    pontas = []
    for lado, nome in ((1.0, "dir"), (-1.0, "esq")):
        base = bico - eixo * 0.006
        ponta = base + Vector((0.180 * lado, 0.024, 0.002))
        entre("haste_%s" % nome, 0.017, base, ponta, "ferro_escuro", 5)
        entre("ponta_%s" % nome, 0.011, ponta, ponta + Vector((0.016 * lado, 0.014, 0.0)),
              "ferro", 5)
        pontas.append(ponta)
    noz = culatra + eixo * (comp * 0.60)
    for i, ponta in enumerate(pontas):
        entre("corda_%d" % i, 0.004, ponta, noz, "branco", 4)
    caixa("noz", 0.034, 0.028, 0.026, noz.to_tuple(), rot=(rot.x, rot.y, rot.z), cor="ferro")
    # virote grosso apontado para a frente, com a pena branca aparecendo na ponta do fuste
    entre("virote", 0.008, bico - eixo * 0.012, bico + eixo * 0.052, "ferro_escuro", 5)
    caixa("pena_virote", 0.022, 0.004, 0.034, (bico + eixo * 0.018).to_tuple(),
          rot=(rot.x, rot.y, rot.z), cor="branco")
    caixa("gatilho", 0.010, 0.014, 0.026, (noz - Vector((0.0, 0.0, 0.030))).to_tuple(),
          rot=(rot.x, rot.y, rot.z), cor="ferro_escuro")
    # a mao direita fecha no gatilho, na altura do ombro, e a esquerda segura o fuste na frente,
    # com o braco esticado: e a pose de quem aponta, nao de quem apoia a besta no peito
    return (culatra + eixo * (comp * 0.60) - Vector((0.0, 0.0, 0.006)),
            culatra + eixo * (comp * 0.90))


def arma_machado(cfg):
    mao = Vector((0.126, -0.050, 0.330))
    topo = Vector((0.134, -0.078, 0.560))
    eixo = (topo - mao).normalized()
    rot = EIXO_Z.rotation_difference(eixo).to_euler()
    entre("cabo_machado", 0.012, mao, topo, "madeira", 6)
    caixa("lamina_machado", 0.084, 0.016, 0.056, (topo + eixo * 0.020).to_tuple(),
          rot=(rot.x, rot.y, rot.z), cor="ferro")
    caixa("costa_machado", 0.020, 0.018, 0.034, (topo + eixo * 0.020).to_tuple(),
          rot=(rot.x, rot.y, rot.z), cor="ferro_escuro")
    return (topo, topo - eixo * 0.066)


def arma_clava(cfg):
    # Clava de ferro erguida na altura da cabeca: o cabo sai do punho na altura do quadril, a cabeca
    # escura fica ao lado do rosto, acima da linha do ombro, e os seis espinhos claros apontam para
    # cima e para dentro, onde nao gastam largura. Era a peca que lia inteira marrom a 40 pixels,
    # com a cabeca da clava pequena e na altura do ombro, dentro da largura do corpo (defeito
    # medido em 12/12/2026). A cabeca encostada no cabelo tambem nao pode passar da altura do
    # cabelo: peca que cresce para cima encolhe o corpo inteiro na normalizacao de 40 pixels.
    mao = Vector((0.150, -0.072, 0.436))
    cabeca = Vector((0.162, -0.052, 0.716))
    eixo = (cabeca - mao).normalized()
    rot = EIXO_Z.rotation_difference(eixo).to_euler()
    entre("cabo_clava", 0.019, mao, cabeca, "madeira", 6)
    caixa("empunhadura_clava", 0.034, 0.034, 0.030, (mao + eixo * 0.030).to_tuple(),
          rot=(rot.x, rot.y, rot.z), cor="couro")
    esfera("cabeca_clava", 0.050, cabeca, "ferro_escuro", 8, 5)
    caixa("anel_clava", 0.040, 0.040, 0.020, (cabeca - eixo * 0.064).to_tuple(),
          rot=(rot.x, rot.y, rot.z), cor="ferro")
    # seis espinhos de ferro claro no plano da figura, todos virados para cima, para a esquerda ou
    # para baixo: os claros desenham a borda da cabeca contra o fundo sem empurrar a largura da peca
    for grau in (70.0, 110.0, 150.0, 190.0, 230.0, 270.0):
        ang = math.radians(grau)
        dir_e = Vector((math.cos(ang), 0.0, math.sin(ang)))
        entre_afina("espinho_%d" % int(grau), 0.015, 0.003, cabeca + dir_e * 0.042,
                    cabeca + dir_e * 0.074, "ferro", 5)
    return (mao, mao)


def arma_fardo(cfg):
    # Colono: pau atravessado no ombro direito com o feixe de lenha amarrado atras do ombro,
    # subindo acima da linha do ombro. Sete varas grossas, com as pontas cortadas em alturas
    # diferentes e a face clara do corte aparecendo, dizem lenha a 40 pixels; antes era um rolo
    # gordo e fechado com duas argolas e um rolo de esteira embaixo, que lia como barril e custava
    # mais volume que o teto (defeito medido em 12/12/2026). O feixe tem que ser gordo tambem
    # porque e ele que aparece ao lado da cabeca na vista de 52 graus.
    mao = Vector((0.150, -0.070, 0.352))
    ponta = Vector((0.130, 0.120, 0.700))
    entre("pau_fardo", 0.013, mao, ponta, "madeira", 6)
    base = Vector((0.112, 0.098, 0.470))
    alto = Vector((0.178, 0.108, 0.740))
    eixo_f = (alto - base).normalized()
    rot_f = EIXO_Z.rotation_difference(eixo_f).to_euler()
    varas = ((0.000, 0.000, 0.000), (0.040, 0.000, 0.008), (-0.040, 0.000, -0.006),
             (0.020, 0.026, 0.014), (-0.020, -0.026, -0.010), (0.020, -0.026, 0.006),
             (-0.020, 0.026, -0.014))
    for i, desvio in enumerate(varas):
        passo = Vector(desvio)
        a = base + passo
        b = alto + passo
        entre("vara_%d" % i, 0.021, a, b, "madeira", 6)
        entre("corte_%d" % i, 0.017, b, b + eixo_f * 0.010, "bege", 6)
    for i, t in enumerate((0.30, 0.72)):
        pos = base + (alto - base) * t
        conico("cinta_feixe_%d" % i, 0.060, 0.060, 0.016, pos.to_tuple(),
               (rot_f.x, rot_f.y, rot_f.z), "linho", 8)
    return (mao, mao)


def arma_cajado(cfg):
    mao = Vector((0.126, -0.070, 0.352))
    pe = Vector((0.148, -0.086, 0.010))
    entre("cajado", 0.014, pe, mao + Vector((0.006, 0.0, 0.130)), "madeira", 6)
    return (mao, mao - Vector((0.0, 0.0, 0.056)))


ARMAS = {
    "cajado": arma_cajado,
    "fardo": arma_fardo,
    "gladio": arma_gladio,
    "fuzil": arma_fuzil,
    "fuzil_ombro": arma_fuzil_ombro,
    "pilum": arma_pilum,
    "sarissa": arma_sarissa,
    "funda": arma_funda,
    "bastao": arma_bastao,
    "arco": arma_arco,
    "arco_longo": arma_arco_longo,
    "atlatl": arma_atlatl,
    "besta": arma_besta,
    "machado": arma_machado,
    "clava": arma_clava,
}


# --------------------------------------------------------------------------------------------
# Tabela das pecas. So entra o que difere da anatomia padrao.
# epoca: "antiga" (tunica, pernas nuas, sandalia, capacete de bronze) ou "renascentista" (casaca,
# calca, bota, chapeu de aba). O mosqueteiro e o unico de polvora; as seis pecas de infantaria
# antiga usam tunica e sandalia, que e o que a era dela desenha na tela.
# --------------------------------------------------------------------------------------------

PADRAO = dict(
    epoca="antiga",
    tunica="linho",
    pernas="pele",
    calcado="sandalia",
    acento="bronze",
    capacete="galea",
    capa=False,
    correias=False,
    peitoral=False,
    escudo=False,
    escudo_cor="couro",
    grevas=False,
    braceletes=False,
    cabelo=False,
    barba=False,
    chapeu="aba",
    casaco="longo",
    arma=None,
    ombros=((0.104, 0.0, 0.548), (-0.104, 0.0, 0.548)),
    cotovelos=((0.150, -0.020, 0.480), (-0.134, -0.020, 0.440)),
    extras=(),
    altura=0.800,
)

PECAS = {
    "espadachim": dict(
        tunica="linho",
        acento="bronze",
        capacete="galea",
        escudo=True,
        escudo_cor="couro",
        grevas=True,
        arma="gladio",
        cotovelos=((0.150, -0.024, 0.470), (-0.150, -0.030, 0.462)),
    ),
    "piqueiro": dict(
        tunica="verde",
        acento="bronze",
        peitoral=True,
        grevas=True,
        arma="sarissa",
        cotovelos=((0.144, -0.014, 0.428), (-0.150, -0.030, 0.462)),
    ),
    "legiao": dict(
        tunica="ocre",
        acento="ferro",
        escudo="scutum",
        escudo_cor="vermelho",
        grevas=True,
        cabelo=True,
        extras=("sacola",),
        arma="pilum",
        cotovelos=((0.156, -0.030, 0.470), (-0.150, -0.030, 0.462)),
    ),
    "guerreiro": dict(
        tunica="terra",
        # ferro como acento e escudo de madeira clara: o acento antes era couro, e couro sobre
        # terra deixava a peca inteira marrom a 40 pixels (defeito medido em 12/12/2026)
        acento="ferro",
        capacete="nenhum",
        grevas=True,
        braceletes=True,
        cabelo=True,
        barba=True,
        escudo=True,
        escudo_cor="bege",
        arma="clava",
        extras=("sacola",),
        cotovelos=((0.156, -0.024, 0.470), (-0.120, -0.090, 0.410)),
    ),
    "batedor": dict(
        tunica="verde",
        acento="verde_claro",
        capacete="nenhum",
        capa=True,
        grevas=True,
        braceletes=True,
        cabelo=True,
        barba=True,
        arma="bastao",
        cotovelos=((0.152, -0.086, 0.496), (-0.110, -0.080, 0.400)),
    ),
    "fundibulario": dict(
        tunica="bege",
        acento="couro",
        capacete="nenhum",
        grevas=True,
        braceletes=True,
        cabelo=True,
        barba=True,
        arma="funda",
        cotovelos=((0.168, -0.048, 0.556), (-0.110, -0.080, 0.400)),
    ),
    "besteiro": dict(
        epoca="medieval",
        tunica="ocre",
        casaca="ocre",
        acento="couro",
        calca="tecido",
        meia="tecido",
        capacete="aba",
        casaco="longo",
        barba=True,
        grevas=True,
        braceletes=True,
        arma="besta",
        cotovelos=((0.140, -0.036, 0.480), (-0.058, -0.118, 0.492)),
        altura=0.780,
    ),
    "atlatlista": dict(
        tunica="linho",
        acento="vermelho",
        capacete="nenhum",
        grevas=True,
        braceletes=True,
        cabelo=True,
        arma="atlatl",
        cotovelos=((0.186, -0.036, 0.524), (-0.120, -0.060, 0.420)),
    ),
    "arqueiro_longo": dict(
        epoca="medieval",
        tunica="verde",
        casaca="verde",
        acento="couro",
        calca="tecido",
        meia="tecido",
        capacete="barrete",
        casaco="longo",
        barba=True,
        grevas=True,
        braceletes=True,
        arma="arco_longo",
        extras=("aljava",),
        cotovelos=((0.168, -0.040, 0.452), (-0.080, -0.116, 0.446)),
    ),
    "arqueiro": dict(
        tunica="verde_claro",
        acento="couro",
        capacete="nenhum",
        grevas=True,
        braceletes=True,
        cabelo=True,
        arma="arco",
        cotovelos=((0.168, -0.062, 0.468), (-0.090, -0.062, 0.512)),
        extras=("aljava",),
    ),
    "civil": dict(
        tunica="linho",
        acento="branco",
        capacete="nenhum",
        casaco="longo",
        grevas=True,
        braceletes=True,
        cabelo=True,
        arma="cajado",
        altura=0.780,
        extras=("sacola",),
    ),
    "colono": dict(
        # Campones que abre o mapa: camisa de linho, barrete verde e pernas nuas, para nao sair
        # marrom de cima a baixo como a versao anterior (tunica terra mais barrete de bronze mais
        # bota de couro). O dono perguntou se ele era todo marrom em 10/12/2026.
        tunica="linho",
        acento="verde",
        capacete="barrete",
        casaco="longo",
        grevas=False,
        braceletes=False,
        cabelo=True,
        arma="fardo",
        altura=0.780,
        cotovelos=((0.156, -0.026, 0.470), (-0.108, -0.062, 0.404)),
    ),
    "fuzileiro": dict(
        epoca="renascentista",
        casaco="longo",
        casaca="tecido",
        calca="linho",
        meia="branco",
        capacete="nenhum",
        cabelo=True,
        acento="branco",
        correias=True,
        arma="fuzil_ombro",
        ombros=((0.104, 0.0, 0.548), (-0.104, 0.0, 0.548)),
        cotovelos=((0.140, 0.030, 0.430), (-0.120, -0.030, 0.410)),
    ),
    "mosquete": dict(
        epoca="renascentista",
        casaco="longo",
        casaca="tecido",
        calca="tecido",
        meia="tecido_claro",
        # morriao em vez do galea herdado do padrao: o mosqueteiro estava de capacete romano com
        # crista vermelha, o "chapeu esquisito" que o dono apontou em 10/12/2026.
        capacete="morrion",
        acento="vermelho",
        correias=True,
        arma="fuzil",
        ombros=((0.104, 0.0, 0.548), (-0.104, 0.0, 0.548)),
        cotovelos=((0.148, -0.024, 0.470), (-0.120, -0.030, 0.440)),
    ),
}

MAOS_CAIDAS = ((0.120, -0.030, 0.340), (-0.120, -0.030, 0.340))


def raio_tronco(z):
    # Raio do cone do tronco na altura z: o tronco vai de 0.086 embaixo a 0.100 em cima, entre
    # z 0.376 e 0.576. Serve para deitar fita e correia sobre o pano em vez de flutuar na frente.
    t = max(0.0, min(1.0, (z - 0.376) / 0.200))
    return 0.086 + (0.100 - 0.086) * t


def corpo(cfg):
    antiga = cfg["epoca"] == "antiga"
    pernas = cfg["pernas"]
    for lado in (-1, 1):
        x = 0.048 * lado
        if antiga:
            entre("coxa_%d" % lado, 0.046, (x, 0.0, 0.372), (x, -0.004, 0.196), pernas, 6)
            entre("canela_%d" % lado, 0.038, (x, -0.004, 0.200), (x, -0.006, 0.060), pernas, 6)
            caixa("sandalia_%d" % lado, 0.078, 0.112, 0.030, (x, -0.014, 0.026), cor="couro")
            # tira da sandalia cruzada no peito do pe
            caixa("tira_%d" % lado, 0.062, 0.030, 0.012, (x, -0.024, 0.048), cor="couro")
            if cfg["grevas"]:
                # greva de bronze ou couro na canela, que e o que separa o soldado do campones
                entre("greva_%d" % lado, 0.040, (x, -0.004, 0.166), (x, -0.006, 0.080),
                      "bronze", 8)
        else:
            entre("coxa_%d" % lado, 0.044, (x, 0.0, 0.360), (x, -0.004, 0.185), cfg["calca"], 6)
            entre("canela_%d" % lado, 0.037, (x, -0.004, 0.190), (x, -0.006, 0.085),
                  cfg["meia"], 6)
            caixa("bota_%d" % lado, 0.072, 0.098, 0.062, (x, -0.012, 0.050), cor="couro")
            caixa("sola_%d" % lado, 0.076, 0.104, 0.016, (x, -0.014, 0.008), cor="ferro_escuro")

    # tunica: na era antiga a saia cobre a coxa e a cintura fica marcada por cinto de couro
    if antiga and cfg["casaco"] == "longo":
        conico("saia", 0.100, 0.112, 0.170, (0.0, 0.0, 0.330), cor=cfg["tunica"], lados=8)
    elif antiga:
        conico("saia", 0.102, 0.108, 0.096, (0.0, 0.0, 0.340), cor=cfg["tunica"], lados=8)
    elif cfg["casaco"] == "longo":
        conico("saia", 0.104, 0.094, 0.092, (0.0, 0.0, 0.348), cor=cfg["casaca"], lados=8)
    else:
        conico("saia", 0.100, 0.098, 0.048, (0.0, 0.0, 0.372), cor=cfg["casaca"], lados=8)

    tronco_cor = cfg["tunica"] if antiga else cfg["casaca"]
    conico("tronco", 0.086, 0.100, 0.200, (0.0, 0.0, 0.476), cor=tronco_cor, lados=8)
    conico("cinto", 0.108, 0.108, 0.026, (0.0, 0.0, 0.380), cor="couro", lados=8)
    caixa("fivela", 0.032, 0.014, 0.026, (0.0, -0.112, 0.380), cor=cfg["acento"])

    if cfg["peitoral"]:
        # lorica: placa de bronze na frente do peito, na frente do pano
        rot_peito = EIXO_Z.rotation_difference(Vector((0.0, -1.0, 0.0))).to_euler()
        conico("peitoral", 0.098, 0.098, 0.030, (0.0, -0.090, 0.492),
               (rot_peito.x, rot_peito.y, rot_peito.z), cfg["acento"], 8)
        conico("umbo_peito", 0.030, 0.016, 0.026, (0.0, -0.108, 0.492),
               (rot_peito.x, rot_peito.y, rot_peito.z), "ferro", 6)
    if cfg["capa"]:
        caixa("capa", 0.152, 0.022, 0.250, (0.0, 0.112, 0.462), cor=cfg["acento"])
    if cfg["correias"]:
        # As duas correias cruzadas sao uma fita que segue a superficie do casaco, do ombro ao
        # quadril oposto, quebrada em seis trechos curtos sobre o cone do tronco. Antes eram duas
        # tabuas retas em y fixo, 0.020 a frente do pano, com as pontas para fora do corpo: liam
        # como um X solto na frente da peca (defeito que o dono apontou em 10/12/2026).
        for i, lado in enumerate((-1, 1)):
            z_topo, z_base = 0.552, 0.386
            ang_topo = math.radians(54.0) * lado
            ang_base = math.radians(-54.0) * lado
            anterior = None
            for passo in range(7):
                t = passo / 6.0
                z = z_topo + (z_base - z_topo) * t
                ang = ang_topo + (ang_base - ang_topo) * t
                r = raio_tronco(z) + 0.008
                ponto = Vector((r * math.sin(ang), -r * math.cos(ang), z))
                if anterior is not None:
                    d = ponto - anterior
                    rot_fita = EIXO_Z.rotation_difference(d.normalized()).to_euler()
                    caixa("correia_%d_%d" % (i, passo), 0.034, 0.014, d.length * 1.18,
                          ((ponto + anterior) / 2.0).to_tuple(),
                          rot=(rot_fita.x, rot_fita.y, rot_fita.z), cor="branco")
                anterior = ponto
        # fivela no cruzamento, tambem deitada sobre o pano
        caixa("cruz", 0.046, 0.014, 0.046, (0.0, -(raio_tronco(0.470) + 0.018), 0.470),
              cor="ouro")

    entre("pescoco", 0.032, (0.0, 0.0, 0.578), (0.0, 0.0, 0.616), "pele", 8)
    esfera("cabeca", 0.084, (0.0, -0.004, 0.674), "pele", 12, 7)
    caixa("nariz", 0.020, 0.024, 0.024, (0.0, -0.084, 0.674), cor="pele")
    for lado in (-1, 1):
        caixa("olho_%d" % lado, 0.016, 0.010, 0.012, (0.030 * lado, -0.078, 0.696),
              cor="ferro_escuro")
    if cfg["cabelo"]:
        esfera("cabelo", 0.080, (0.0, 0.018, 0.710), "pelo", 8, 4)
    if cfg["barba"]:
        caixa("barba", 0.070, 0.026, 0.030, (0.0, -0.066, 0.626), cor="pelo")

    cap = cfg["capacete"]
    if cap == "galea":
        # Cupula em tres aneis, faixa na testa e crista de crina. O cone unico lia como chapéu
        # conico e a aba larga lia como chapeu de palha: a cupula arredondada resolve os dois.
        conico("faixa_galea", 0.100, 0.100, 0.020, (0.0, -0.004, 0.718), cor=cfg["acento"],
               lados=12)
        conico("galea", 0.098, 0.092, 0.048, (0.0, -0.004, 0.750), cor=cfg["acento"], lados=12)
        conico("topo_galea", 0.092, 0.042, 0.046, (0.0, -0.004, 0.796), cor=cfg["acento"],
               lados=12)
        caixa("crista", 0.022, 0.132, 0.072, (0.0, -0.006, 0.836), cor="vermelho")
        caixa("protege_nuca", 0.100, 0.022, 0.048, (0.0, 0.080, 0.712), cor=cfg["acento"])
    elif cap == "aba":
        # aba de 0.132 de raio: a de 0.150 era mais larga que os ombros e lia como sombrero, alem
        # de estourar o teto de volume da peca com a besta na frente.
        conico("aba", 0.132, 0.114, 0.014, (0.0, -0.004, 0.724), cor="couro", lados=8)
        conico("copa", 0.076, 0.070, 0.060, (0.0, -0.004, 0.760), cor="couro", lados=6)
        conico("fita", 0.080, 0.080, 0.018, (0.0, -0.004, 0.738), cor="ouro", lados=8)
        conico("pluma", 0.030, 0.006, 0.115, (0.058, -0.012, 0.786),
               (0.34, 0.26, 0.0), cfg["acento"], 5)
    elif cap == "barrete":
        conico("barrete", 0.086, 0.044, 0.070, (0.0, -0.004, 0.744), cor=cfg["acento"], lados=6)
    elif cap == "morrion":
        # Morriao do seculo XVI, para o mosqueteiro: aba estreita virada para baixo, cupula de 12
        # lados e crista baixa no sentido frente-fundo. O cone de 8 lados com aba lisa lia como
        # bacia de metal virada na cabeca.
        conico("aba_capacete", 0.108, 0.100, 0.016, (0.0, -0.004, 0.716), cor="ferro_escuro",
               lados=12)
        conico("capacete", 0.092, 0.078, 0.060, (0.0, -0.004, 0.754), cor="ferro", lados=12)
        conico("topo_capacete", 0.078, 0.038, 0.034, (0.0, -0.004, 0.800), cor="ferro", lados=12)
        caixa("crista_capacete", 0.014, 0.140, 0.038, (0.0, -0.004, 0.804), cor="ferro_escuro")
        esfera("botao_capacete", 0.015, (0.0, -0.004, 0.822), "bronze", 6, 4)

    if "sacola" in cfg["extras"]:
        caixa("sacola", 0.070, 0.052, 0.080, (-0.104, 0.010, 0.348), cor="couro")
    if "aljava" in cfg["extras"]:
        caixa("aljava", 0.040, 0.040, 0.140, (-0.060, 0.086, 0.470), cor="couro")
    if cfg["escudo"] == "scutum":
        escudo_retangular(Vector((-0.106, -0.098, 0.430)), cfg["escudo_cor"], cfg["acento"])
    elif cfg["escudo"]:
        escudo(0.098, Vector((-0.130, -0.084, 0.446)), cfg["escudo_cor"], cfg["acento"])


def escudo_retangular(centro, cor, umbo="ferro"):
    # Scutum romano: tabua retangular curvada em cinco paineis, aro de ferro em cima e embaixo,
    # espinha dourada no meio e umbo de ferro. O clipeo redondo era o erro de origem: a legiao e
    # romana, e a tabua retangular e o que carrega a identidade dela a 40 pixels.
    # A altura e 0,520, do joelho ao ombro, e nao custa volume: o teto do volume olha largura,
    # profundidade e altura da peca, e a peca ja nasce com 0,800 de altura. O painel do meio fica
    # na frente e os outros quatro recuam na curva, que e a curva de verdade do scutum.
    raio, passo, alt = 0.222, 0.30, 0.520
    larg = 2.0 * raio * math.sin(passo / 2.0) * 1.06
    for i in range(-2, 3):
        ang = i * passo
        desvio = Vector((raio * math.sin(ang), raio * (1.0 - math.cos(ang)), 0.0))
        caixa("escudo_%d" % i, larg, 0.026, alt, (centro + desvio).to_tuple(),
              rot=(0.0, 0.0, ang), cor=cor)
        for z, nome in ((alt * 0.5 - 0.010, "aro_sup_%d"), (-alt * 0.5 + 0.010, "aro_inf_%d")):
            caixa(nome % i, larg * 1.00, 0.033, 0.020,
                  (centro + desvio + Vector((0.0, 0.0, z))).to_tuple(),
                  rot=(0.0, 0.0, ang), cor="ferro_escuro")
    caixa("espinha", 0.018, 0.036, alt * 0.92, (centro + Vector((0.0, -0.024, 0.0))).to_tuple(),
          cor="ouro")
    # O umbo era um cone truncado de 8 lados e lia como pedra amassada: as facas planas pegavam a
    # luz cada uma de um jeito. Virou calota esferica de 12 lados assentada num aro escuro, que e
    # como o umbo do scutum se le: circulo claro dentro de anel escuro, no meio do campo vermelho.
    rot_umbo = EIXO_Z.rotation_difference(Vector((0.0, -1.0, 0.0))).to_euler()
    # O anel fica na frente da espinha e a calota sai pouco dele, so 0,012: o umbo do scutum e
    # raso, nao e bola. Tambem e o que cabe no teto de volume, que mede a caixa e nao a forma.
    # O umbo era um cone truncado de 8 lados e lia como pedra amassada. Agora e prato escuro de
    # 0,052 de raio com umbo de 16 lados por cima, base 0,048 e frente 0,028: 16 lados leem
    # redondo a 40 pixels, e 8 lados liam facetado como pedra. O prato aparece como anel escuro
    # em volta do umbo claro, que e o que faz o centro do escudo ler como peca de metal.
    conico("umbo_aro", 0.052, 0.052, 0.008, (centro + Vector((0.0, -0.012, 0.010))).to_tuple(),
           (rot_umbo.x, rot_umbo.y, rot_umbo.z), "ferro_escuro", 12)
    conico("umbo", 0.048, 0.028, 0.034, (centro + Vector((0.0, -0.029, 0.010))).to_tuple(),
           (rot_umbo.x, rot_umbo.y, rot_umbo.z), umbo, 16)


def escudo(raio, centro, cor, umbo="bronze"):
    # Clipeo de 12 lados: prancha de madeira, aro de bronze e umbo conico no meio.
    rot = EIXO_Z.rotation_difference(Vector((0.0, -1.0, 0.0))).to_euler()
    conico("escudo", raio, raio, 0.026, centro.to_tuple(), (rot.x, rot.y, rot.z), cor, 12)
    conico("aro", raio * 1.04, raio * 1.04, 0.020, (centro + Vector((0.0, 0.004, 0.0))).to_tuple(),
           (rot.x, rot.y, rot.z), "bronze_escuro", 12)
    conico("umbo", raio * 0.30, raio * 0.16, 0.038,
           (centro + Vector((0.0, -0.026, 0.0))).to_tuple(),
           (rot.x, rot.y, rot.z), umbo, 6)


# Armas em que a mao esquerda realmente segura a peca, e nao so acompanha o punho direito.
MAOS_DUPLAS = {"fuzil", "arco", "arco_longo", "besta"}

# Armas seguradas por uma mao so: a esquerda cai ao lado do corpo, sem fechar na peca.
MAOS_SO_DIR = {"fuzil"}

# Armas seguradas por uma mao em que o punho tem de girar para o eixo da haste. O pilum entra
# aqui porque a haste passa reta pela mao: com o punho na direcao do antebraco ele deitava
# atravessado na haste e lia como bracelete (visto no primeiro corte do legiao, em 10/12/2026).
MAOS_NA_HASTE = {"pilum"}


def montar(cfg):
    corpo(cfg)
    # Eixo da peca na mao: em quase toda arma os dois pontos devolvidos estao sobre ela, entao a
    # diferenca entre eles e o eixo em que o punho deve fechar. Fica antes da mao esquerda cair
    # porque a arma de uma mao so, como o pilum, ainda precisa do eixo para girar o punho direito.
    eixo_d = eixo_e = None
    if cfg["arma"]:
        mao_d, mao_e = ARMAS[cfg["arma"]](cfg)
        if cfg["arma"] in MAOS_NA_HASTE and (mao_d - mao_e).length > 0.03:
            eixo_d = mao_d - mao_e
        if cfg["arma"] not in MAOS_DUPLAS:
            mao_e = MAOS_CAIDAS[1]
    elif cfg["escudo"]:
        mao_d, mao_e = MAOS_CAIDAS[0], Vector((-0.150, -0.060, 0.420))
    else:
        mao_d, mao_e = MAOS_CAIDAS
    if cfg["escudo"]:
        mao_e = Vector((-0.150, -0.062, 0.424))
    ombro_d, ombro_e = cfg["ombros"]
    cot_d, cot_e = cfg["cotovelos"]
    cor_manga = cfg["tunica"] if cfg["epoca"] == "antiga" else cfg["casaca"]
    cor_bracelete = cfg["acento"] if cfg["braceletes"] else None
    if cfg["arma"] and cfg["arma"] in MAOS_DUPLAS:
        if (mao_d - mao_e).length > 0.03:
            eixo_d = mao_d - mao_e
            eixo_e = mao_e - mao_d
    if cfg["arma"] in MAOS_SO_DIR:
        # uma mao so na peca: a esquerda cai e nao gira para o eixo da arma
        mao_e = Vector(MAOS_CAIDAS[1])
        eixo_e = None
    for rotulo, ombro, mao, cot, eixo_mao in (("dir", ombro_d, mao_d, cot_d, eixo_d),
                                              ("esq", ombro_e, mao_e, cot_e, eixo_e)):
        # na era antiga a tunica tem manga curta: antebraco de pele, sem punho de cor
        braco(rotulo, ombro, mao, cor_manga, "pele", 0.033,
              cor_ombro=cor_manga if cfg["epoca"] == "renascentista" else None,
              cor_punho=cfg["acento"] if cfg["epoca"] == "renascentista" else None,
              cotovelo=cot,
              antebraco_nu=cfg["epoca"] == "antiga",
              cor_bracelete=cor_bracelete, eixo_punho=eixo_mao)


def principal():
    for ob in list(bpy.data.objects):
        bpy.data.objects.remove(ob, do_unlink=True)
    args = sys.argv[sys.argv.index("--") + 1:]
    peca, glb, png = args[0], args[1], args[2]
    if peca not in PECAS:
        raise SystemExit("PECA DESCONHECIDA: %s (tabela: %s)" % (peca, ", ".join(sorted(PECAS))))
    cfg = dict(PADRAO)
    PECA_ATUAL[0] = peca
    cfg.update(PECAS[peca])

    montar(cfg)

    bpy.ops.object.select_all(action='DESELECT')
    for ob in PARTES:
        ob.select_set(True)
    bpy.context.view_layer.objects.active = PARTES[0]
    bpy.ops.object.join()
    malha = bpy.context.view_layer.objects.active
    malha.name = "forma_mesh"
    malha.data.name = "forma_mesh"

    # A altura total e presa no alvo da peca: o jogo compara as pecas a pe entre si, e a faixa
    # de combate e 0,75 a 0,82, entao toda peca nasce com a mesma altura de 0,800.
    bpy.context.view_layer.update()
    co = [malha.matrix_world @ v.co for v in malha.data.vertices]
    alt = max(c.z for c in co) - min(c.z for c in co)
    fator = cfg["altura"] / alt
    for v in malha.data.vertices:
        v.co = v.co * fator
    bpy.context.view_layer.update()

    # Depois do join a origem fica na peca ativa, nao no mundo: o piso se mede em mundo.
    co = [malha.matrix_world @ v.co for v in malha.data.vertices]
    malha.location.z -= min(c.z for c in co)
    bpy.context.view_layer.update()
    bpy.context.view_layer.objects.active = malha
    malha.select_set(True)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    bpy.context.view_layer.update()
    co = [malha.matrix_world @ v.co for v in malha.data.vertices]
    larg = max(c.x for c in co) - min(c.x for c in co)
    prof = max(c.y for c in co) - min(c.y for c in co)
    alt = max(c.z for c in co) - min(c.z for c in co)
    tris = sum(len(p.vertices) - 2 for p in malha.data.polygons)
    print("PECA: %s" % peca)
    print("TRIANGULOS: %d" % tris)
    print("VERTICES: %d" % len(malha.data.vertices))
    print("DIMENSOES: %.3f %.3f %.3f" % (larg, prof, alt))
    print("BASE Z: %.3f" % min(c.z for c in co))
    print("VOLUME: %.4f" % (larg * prof * alt))
    if tris > TETO_DE_INFANTARIA:
        print("FORA DO ORCAMENTO: %d triangulos, o teto da infantaria e %d" % (tris, TETO_DE_INFANTARIA))
    if tris < 700:
        print("FORA DO ORCAMENTO: %d triangulos, o piso e 700" % tris)
    print("ALCANCE OMBRO MAO: %s" % ", ".join(ALCANCOS))
    if MAO_FORA:
        print("MAO FORA DE ALCANCE: %s" % ", ".join(MAO_FORA))
    else:
        print("MAO FORA DE ALCANCE: nenhuma, as %d maos dentro dos 0,215" % len(ALCANCOS))
    if larg * prof * alt > 0.0900:
        print("FORA DO VOLUME: %.4f, o teto e 0.0900" % (larg * prof * alt))

    _render(malha, png)
    _exportar(malha, glb)


def _render(malha, png):
    mat = bpy.data.materials.new("cor_vertice")
    mat.use_nodes = True
    nt = mat.node_tree
    for n in list(nt.nodes):
        nt.nodes.remove(n)
    saida = nt.nodes.new("ShaderNodeOutputMaterial")
    difuso = nt.nodes.new("ShaderNodeBsdfPrincipled")
    atributo = nt.nodes.new("ShaderNodeVertexColor")
    atributo.layer_name = "Col"
    difuso.inputs["Roughness"].default_value = 0.62
    nt.links.new(atributo.outputs["Color"], difuso.inputs["Base Color"])
    nt.links.new(difuso.outputs["BSDF"], saida.inputs["Surface"])
    malha.data.materials.append(mat)

    bpy.ops.object.camera_add(location=(1.45, -1.95, 1.05))
    cam = bpy.context.object
    cam.rotation_euler = (Vector((0.0, 0.0, 0.40)) - cam.location).to_track_quat('-Z', 'Y').to_euler()
    cam.data.type = 'ORTHO'
    cam.data.ortho_scale = 1.00
    bpy.context.scene.camera = cam

    bpy.ops.object.light_add(type='AREA', location=(1.5, -1.7, 2.1))
    luz = bpy.context.object
    luz.data.energy = 75
    luz.data.size = 2.4
    luz.rotation_euler = (Vector((0.0, 0.0, 0.45)) - luz.location).to_track_quat('-Z', 'Y').to_euler()
    bpy.ops.object.light_add(type='AREA', location=(-1.6, -1.2, 0.9))
    enchimento = bpy.context.object
    enchimento.data.energy = 22
    enchimento.data.size = 2.0
    enchimento.rotation_euler = (Vector((0.0, 0.0, 0.40)) - enchimento.location
                                 ).to_track_quat('-Z', 'Y').to_euler()

    mundo = bpy.context.scene.world
    mundo.use_nodes = True
    mundo.node_tree.nodes["Background"].inputs[0].default_value = (0.15, 0.16, 0.15, 1.0)
    cena = bpy.context.scene
    cena.render.engine = 'BLENDER_EEVEE_NEXT'
    cena.render.resolution_x = 900
    cena.render.resolution_y = 1100
    cena.render.filepath = png
    cena.view_settings.view_transform = 'Standard'
    bpy.ops.render.render(write_still=True)
    print("OK PNG %s" % png)
    malha.data.materials.clear()


def _exportar(malha, glb):
    bpy.ops.object.select_all(action='DESELECT')
    malha.select_set(True)
    bpy.context.view_layer.objects.active = malha
    bpy.ops.export_scene.gltf(filepath=glb, export_format='GLB', use_selection=True,
                              export_apply=True, export_vertex_color='ACTIVE',
                              export_materials='NONE', export_cameras=False, export_lights=False,
                              export_yup=True)
    print("OK GLB %s" % glb)


principal()
