# Retratos dos lideres em Blender.
#
# Roda sem interface e escreve um PNG por lider em assets/retratos/. O Godot carrega o PNG
# (scripts/ui/retrato.gd); o desenho em vetor continua la como reserva, para o caso de o PNG
# faltar.
#
# Uso:
#   blender.exe -b --factory-startup -P ferramentas/retratos/gerar.py -- --lider patrono_das_artes
#   blender.exe -b --factory-startup -P ferramentas/retratos/gerar.py -- --todos --amostras 128
#   blender.exe -b --factory-startup -P ferramentas/retratos/gerar.py -- --lider X --inventario
#
# Regras da peca, tiradas de docs/estudio/42-identidade-dos-lideres.md:
#   busto recortado no peito, rosto de frente com o olhar na camera, fundo transparente para o
#   cartao pintar o proprio fundo;
#   a cabeca ocupa cerca de 0,58 da altura do quadro, para o rosto continuar legivel a 62 px;
#   um lider por arquivo, nome igual ao id de data/sim/lideres.json;
#   nada de textura de imagem: pele, pano e metal sao material procedural do Blender.
#
# Como a cabeca e feita, e por que assim:
#   a superficie nasce de uma grade de latitude e longitude sobre um elipsoide, sem costura;
#   as feicoes (testa, nariz, labios, queixo) sao deslocamento para a frente medido em
#   coordenada de rosto, com mascara de "quanto este ponto olha para a frente", entao elas caem
#   na cara e nao no meio do cranio;
#   olhos e sobrancelhas sao posicionados por raycast na superficie pronta, nunca por coordenada
#   chutada: foi o erro da primeira versao, que deixou os olhos enterrados dentro da malha;
#   adornos usam o raio do cranio na altura em que assentam, senao a coroa flutua.

import json
import math
import os
import sys
from collections import deque

import bmesh
import bpy
from mathutils import Matrix, Vector

RAIZ = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
SAIDA = os.path.join(RAIZ, "assets", "retratos")
FICHA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "ficha.json")

# Espaco normalizado da cabeca: queixo em z=0, topo do cranio em z=1, frente para -y.
RAIO_CABECA = (0.372, 0.452, 0.488)
CENTRO_CABECA = (0.0, 0.0, 0.492)
ALTURA_CABECA = 0.235          # metros, cabeca de gente de verdade
FRACAO_CABECA = 0.66           # quanto da altura do quadro a cabeca ocupa
Z_FUNDO = -0.38                # onde o busto e cortado, em coordenada de cabeca

# Cabeca de escultura (CC0 human base meshes), ja posta neste mesmo espaco de cabeca por
# ferramentas/retratos/ajustar_cabeca.py: queixo em 0.05, topo em 0.98, frente para -y.
# Quando a ficha pede, ela substitui a cabeca de elipsoide e as medidas passam a ser tiradas
# dela, nunca de constante.
DIRETORIO_BASE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "base")
ARQUIVO_CABECA = os.path.join(DIRETORIO_BASE, "cabeca-base.blend")
CABECA_REAL = None

# Ficha do rosto por lider, carregada com --rosto. A cabeca de escultura e uma so para os
# dezesseis, entao sem esta ficha o que muda de um lider para o outro e cabelo, barba, adorno e
# cor de pele; o nariz, a testa e a mandibula sao os mesmos. Os valores sao multiplicadores em
# volta de 1.0, e o lider que nao aparece aqui sai exatamente como saia antes.
ROSTOS = {}

PADRAO_DO_ROSTO = {
    "nariz": 1.0,      # comprimento e projecao da ponta
    "arco": 1.0,       # dorso do nariz, o convexo do perfil aquilino
    "asas": 1.0,       # largura das asas do nariz
    "testa": 1.0,      # arco superciliar
    "macas": 1.0,      # maca do rosto para a frente
    "mandibula": 1.0,  # largura do angulo da mandibula
    "queixo": 1.0,     # projecao do queixo
    "labios": 1.0,     # volume da boca
    "olhos": 1.0,      # fundura da orbita
    "idade": 1.0,      # sulco nasogeniano e bochecha funda
}

# --------------------------------------------------------------- o registro da imagem
#
# O retrato e lido a 62 px dentro de um cartao de papel, ao lado de tipografia serifada e de
# uma paleta de quatro tintas. Render realista nesse tamanho vira boneco de cera: o especular
# da pele faz a testa brilhar, o olho branco vira bola de pingue-pongue e o adorno vira bacia de
# plastico. O registro certo e o da estampa: cor chapada em poucos degraus, nenhum brilho, um
# contorno de tinta e sombra chapada. `CHAPADO` faz isso.
CHAPADO = False
FAIXAS = 5                     # degraus por canal na quantizacao (5 = estampa, 12 = quase foto)
TINTA = (0.055, 0.043, 0.031, 1.0)   # contorno, na cor da tinta do jogo (#1F160D)
ESPESSURA_DO_TRACO = 1.15      # px no tamanho final do PNG

# Retrato pintado: tres quartos, uma luz so, fundo escuro. De frente e com luz chapada
# qualquer busto vira manequim de vitrine, porque o rosto humano nao e simetrico e a sombra
# e o que diz que aquilo tem volume. GIRO e o angulo do rosto em relacao a camera.
PINTADO = False
GIRO = math.radians(90.0)
ALTURA_DO_OLHAR = math.radians(2.5)   # camera um dedo abaixo do queixo do retratado

# Selo: o retrato vira massa de tinta. A malha base nao tem boca, olho nem expressao, so a
# forma; com luz, tudo o que foi colado nela (barba, olho, adorno) aparece como adesivo. Sem
# superficie nao existe adesivo, e sobra a silhueta, que e o que um selo tem de verdade.
SELO = True
TINTA_DO_SELO = (0.014, 0.010, 0.007, 1.0)   # linear: no papel creme sai como tinta #23180F
PAPEL_DO_ROSTO = (0.330, 0.262, 0.185, 1.0)  # linear: rosto em ocre, entre a tinta e o cartao


# ------------------------------------------------------------------ utilidades

def hex_para_linear(texto):
    """Converte #RRGGBB de sRGB para o linear que o Blender espera no material."""
    texto = texto.strip().lstrip("#")
    canais = [int(texto[i:i + 2], 16) / 255.0 for i in (0, 2, 4)]

    def para_linear(c):
        return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4

    return tuple(para_linear(c) for c in canais) + (1.0,)


def limpar_cena():
    global CABECA_REAL
    CABECA_REAL = None
    for objeto in list(bpy.data.objects):
        bpy.data.objects.remove(objeto, do_unlink=True)
    for bloco in (bpy.data.meshes, bpy.data.materials, bpy.data.lights, bpy.data.cameras,
                  bpy.data.metaballs, bpy.data.worlds):
        for item in list(bloco):
            bloco.remove(item)


def criar_material(nome, cor, rugosidade=0.55, metalico=0.0, subsurface=0.0,
                   sheen=0.0, transmite=0.0, ior=1.45, variacao=0.0, escala_ruido=12.0,
                   relevo=0.0, fio=1.0):
    material = bpy.data.materials.new(nome)
    material.use_nodes = True
    material.node_tree.nodes.clear()
    saida = material.node_tree.nodes.new("ShaderNodeOutputMaterial")
    if SELO:
        # Cameo de duas tintas, como uma gravura de livro antigo: pele e esclera saem em papel,
        # cabelo, barba, adorno e roupa em tinta. O rosto nao precisa de feicao porque e a luz
        # do papel; o que da identidade e o contorno do cabelo, da barba e do chapeu.
        claro = nome in ("Pele", "Esclera")
        emissor = material.node_tree.nodes.new("ShaderNodeEmission")
        emissor.inputs["Color"].default_value = PAPEL_DO_ROSTO if claro else TINTA_DO_SELO
        material.node_tree.links.new(emissor.outputs[0], saida.inputs[0])
        return material
    if CHAPADO:
        # Estampa: um Toon BSDF de dois degraus com terminador duro. A cor chapada de um lado,
        # sombra cheia do outro, e o contorno de tinta fecha a forma. Especular nao existe, e
        # por isso a testa para de brilhar como acrilico.
        toon = material.node_tree.nodes.new("ShaderNodeBsdfToon")
        toon.component = "DIFFUSE"
        toon.inputs["Color"].default_value = cor
        toon.inputs["Size"].default_value = 0.62
        toon.inputs["Smooth"].default_value = 0.015
        material.node_tree.links.new(toon.outputs[0], saida.inputs[0])
        return material
    principal = material.node_tree.nodes.new("ShaderNodeBsdfPrincipled")
    material.node_tree.links.new(principal.outputs[0], saida.inputs[0])
    entradas = principal.inputs
    entradas["Base Color"].default_value = cor
    entradas["Roughness"].default_value = rugosidade
    entradas["Metallic"].default_value = metalico
    entradas["IOR"].default_value = ior
    if "Sheen Weight" in entradas:
        entradas["Sheen Weight"].default_value = sheen
    if "Subsurface Weight" in entradas:
        entradas["Subsurface Weight"].default_value = subsurface
        if "Subsurface Radius" in entradas:
            entradas["Subsurface Radius"].default_value = (0.040, 0.018, 0.012)
        if "Subsurface Scale" in entradas:
            entradas["Subsurface Scale"].default_value = 0.050
    if transmite > 0.0 and "Transmission Weight" in entradas:
        entradas["Transmission Weight"].default_value = transmite
    if variacao > 0.0:
        # Pele e pano de verdade nao tem cor chapada: um ruido fino quebra o aspecto de plastico.
        nos = material.node_tree.nodes
        ligas = material.node_tree.links
        coordenadas = nos.new("ShaderNodeTexCoord")
        ruido = nos.new("ShaderNodeTexNoise")
        ruido.inputs["Scale"].default_value = escala_ruido
        ruido.inputs["Detail"].default_value = 8.0
        ruido.inputs["Roughness"].default_value = 0.55
        ligas.new(coordenadas.outputs["Object"], ruido.inputs["Vector"])
        faixa = nos.new("ShaderNodeValToRGB")
        faixa.color_ramp.elements[0].position = 0.40
        faixa.color_ramp.elements[1].position = 0.62
        faixa.color_ramp.elements[0].color = tuple(c * (1.0 - variacao) for c in cor[:3]) + (1.0,)
        faixa.color_ramp.elements[1].color = tuple(min(1.0, c * (1.0 + variacao * 0.45))
                                                   for c in cor[:3]) + (1.0,)
        ligas.new(ruido.outputs["Fac"], faixa.inputs["Fac"])
        ligas.new(faixa.outputs["Color"], principal.inputs["Base Color"])
        faixa_r = nos.new("ShaderNodeValToRGB")
        faixa_r.color_ramp.elements[0].position = 0.35
        faixa_r.color_ramp.elements[1].position = 0.65
        faixa_r.color_ramp.elements[0].color = (rugosidade * 0.86, 0.0, 0.0, 1.0)
        faixa_r.color_ramp.elements[1].color = (min(1.0, rugosidade * 1.14), 0.0, 0.0, 1.0)
        ligas.new(ruido.outputs["Fac"], faixa_r.inputs["Fac"])
        if not CHAPADO:
            ligas.new(faixa_r.outputs["Color"], principal.inputs["Roughness"])
    if relevo > 0.0:
        # Micro-relevo: poro de pele, fio de cabelo, trama de pano. E o que tira o aspecto de
        # plastico liso, principalmente no tamanho pequeno do cartao.
        nos = material.node_tree.nodes
        ligas = material.node_tree.links
        coordenadas = nos.new("ShaderNodeTexCoord")
        mapeamento = nos.new("ShaderNodeMapping")
        # `fio` estica o ruido num eixo: 1 e isotropico, 8 vira fio comprido.
        mapeamento.inputs["Scale"].default_value = (escala_ruido * 0.9,
                                                    escala_ruido * 0.9 * fio,
                                                    escala_ruido * 0.9)
        ligas.new(coordenadas.outputs["Object"], mapeamento.inputs["Vector"])
        granulado = nos.new("ShaderNodeTexNoise")
        granulado.inputs["Scale"].default_value = 1.0
        granulado.inputs["Detail"].default_value = 10.0
        granulado.inputs["Roughness"].default_value = 0.72
        ligas.new(mapeamento.outputs["Vector"], granulado.inputs["Vector"])
        altura = nos.new("ShaderNodeBump")
        altura.inputs["Strength"].default_value = relevo
        altura.inputs["Distance"].default_value = 0.004
        ligas.new(granulado.outputs["Fac"], altura.inputs["Height"])
        ligas.new(altura.outputs["Normal"], principal.inputs["Normal"])
    return material


def suavizar(objeto, repeticoes=1, fator=0.35):
    malha = objeto.data
    bm = bmesh.new()
    bm.from_mesh(malha)
    for _ in range(repeticoes):
        bmesh.ops.smooth_vert(bm, verts=bm.verts, factor=fator,
                              use_axis_x=True, use_axis_y=True, use_axis_z=True)
    bm.to_mesh(malha)
    bm.free()
    malha.update()


def aplicar_modificador(objeto, modificador):
    bpy.context.view_layer.objects.active = objeto
    for alvo in bpy.context.selected_objects:
        alvo.select_set(False)
    objeto.select_set(True)
    bpy.ops.object.modifier_apply(modifier=modificador.name)


def aplicar_subsurf(objeto, niveis=1):
    modificador = objeto.modifiers.new("subsurf", "SUBSURF")
    modificador.levels = niveis
    modificador.render_levels = niveis
    aplicar_modificador(objeto, modificador)


def criar_malha(nome, vertices, faces, material=None):
    malha = bpy.data.meshes.new(nome)
    malha.from_pydata(vertices, [], faces)
    malha.validate()
    objeto = bpy.data.objects.new(nome, malha)
    if material is not None:
        objeto.data.materials.append(material)
    bpy.context.collection.objects.link(objeto)
    for face in objeto.data.polygons:
        face.use_smooth = True
    return objeto


def gauss(valor, centro, largura):
    d = (valor - centro) / largura
    return math.exp(-0.5 * d * d)


def suave_entre(a, b, x):
    t = min(1.0, max(0.0, (x - a) / (b - a)))
    return t * t * (3.0 - 2.0 * t)


# ------------------------------------------------------------------ a cabeca

def _relevo_do_rosto(x, z):
    """Quanto a face se projeta para a frente em (x, z). Positivo empurra para -y.

    Tudo aqui e medido em coordenada de cabeca (z de 0 a 1, x de -0.5 a 0.5) e ja inclui a
    testa, o nariz, os labios e o queixo, para o perfil sair de uma funcao so.
    """
    relevo = 0.0
    meia_largura = 0.375

    # Testa: arco suave que acompanha a curva do cranio.
    relevo += 0.018 * gauss(z, 0.680, 0.075) * gauss(x, 0.0, 0.230)
    # Glabela e dorso do nariz: faixa estreita no meio.
    if 0.430 < z < 0.660:
        t = suave_entre(0.660, 0.470, z)
        relevo += 0.050 * t * math.exp(-((x / 0.052) ** 2))
    # Ponta do nariz e asas.
    relevo += 0.062 * gauss(z, 0.452, 0.030) * gauss(x, 0.0, 0.070)
    relevo += 0.020 * gauss(z, 0.437, 0.026) * (gauss(x, 0.070, 0.030) + gauss(x, -0.070, 0.030))
    # Maçãs do rosto.
    relevo += 0.016 * gauss(z, 0.500, 0.075) * (gauss(x, 0.235, 0.105) + gauss(x, -0.235, 0.105))
    # Labio superior, linha da boca e labio inferior.
    relevo += 0.020 * gauss(z, 0.342, 0.028) * gauss(x, 0.0, 0.105)
    relevo -= 0.012 * gauss(z, 0.316, 0.011) * gauss(x, 0.0, 0.100)
    relevo += 0.017 * gauss(z, 0.292, 0.026) * gauss(x, 0.0, 0.092)
    # Filtro entre o nariz e a boca.
    relevo -= 0.006 * gauss(z, 0.395, 0.020) * gauss(x, 0.0, 0.024)
    # Queixo.
    relevo += 0.028 * gauss(z, 0.175, 0.055) * gauss(x, 0.0, 0.135)
    # Orbitas: buraco onde o olho assenta.
    relevo -= 0.030 * gauss(z, 0.588, 0.058) * (gauss(x, 0.152, 0.082) + gauss(x, -0.152, 0.082))
    # Sulco nasogeniano, do nariz ao canto da boca.
    for lado in (-1.0, 1.0):
        relevo -= 0.008 * gauss(z, 0.390, 0.045) * gauss(x, lado * 0.115, 0.028)
    # Fonte e temporas, para o cranio nao ficar redondo demais.
    relevo -= 0.010 * gauss(z, 0.700, 0.090) * (gauss(x, 0.310, 0.070) + gauss(x, -0.310, 0.070))
    return relevo * (1.0 - 0.55 * suave_entre(0.28, 0.46, abs(x)))


def construir_cabeca(material_pele, escala=1.0, mandibula=1.0, queixo=1.0):
    segmentos, aneis = 128, 96
    rx, ry, rz = RAIO_CABECA
    cx, cy, cz = CENTRO_CABECA
    vertices, faces = [], []
    for i in range(aneis + 1):
        v = math.pi * i / aneis
        seno, cosseno = math.sin(v), math.cos(v)
        # O topo e a base nao podem virar ponta: achata os dois extremos.
        for j in range(segmentos):
            u = 2.0 * math.pi * j / segmentos
            d = Vector((seno * math.cos(u), seno * math.sin(u), cosseno))
            ponto = Vector((d.x * rx, d.y * ry, d.z * rz)) + Vector((cx, cy, cz))
            normal = Vector((d.x / rx, d.y / ry, d.z / rz)).normalized()

            # 1) mandibula: estreita para o queixo, e o angulo da mandibula fica marcado.
            abaixo = suave_entre(0.44, 0.04, ponto.z)
            estreita = 1.0 - (1.0 - 0.56 * mandibula) * abaixo ** 1.4
            ponto.x *= estreita
            # 2) o queixo avanca para a frente.
            ponto.y -= 0.045 * queixo * suave_entre(0.26, 0.05, ponto.z)
            # 3) base da cabeca plana: o pescoco encaixa por baixo, sem bico.
            if ponto.z < 0.09:
                ponto.z = 0.09 - (0.09 - ponto.z) * 0.45
            # 4) feicoes do rosto, na direcao da normal da frente.
            frente = max(0.0, -normal.y)
            if frente > 0.02:
                ponto += Vector((0.0, -1.0, 0.0)) * (_relevo_do_rosto(ponto.x, ponto.z)
                                                     * frente ** 1.6)
            # 5) nuca um pouco achatada.
            if ponto.y > 0.18:
                ponto.y -= 0.020 * suave_entre(0.18, 0.45, ponto.y)
            vertices.append(tuple(ponto))
    for i in range(aneis):
        for j in range(segmentos):
            a = i * segmentos + j
            b = i * segmentos + (j + 1) % segmentos
            c = (i + 1) * segmentos + (j + 1) % segmentos
            d = (i + 1) * segmentos + j
            # Ordem invertida de proposito: a grade anda de cima para baixo, entao (a,b,c,d)
            # deixaria a normal apontando para dentro e cabelo, barba e veu cresceriam para
            # dentro do cranio.
            faces.append((d, c, b, a))
    objeto = criar_malha("Cabeca", vertices, faces, material_pele)
    suavizar(objeto, repeticoes=1, fator=0.25)
    aplicar_subsurf(objeto, 1)
    bpy.context.view_layer.update()
    return objeto


def raio_do_cranio(z, folga=0.0):
    """Raio horizontal do cranio na altura z, em coordenada de cabeca.

    Com a cabeca de escultura, o raio e medido por raio de luz: e o unico jeito de a coroa
    assentar no cranio de verdade, que nao e elipsoide.
    """
    if CABECA_REAL is not None and z >= 0.020:
        rx = 0.0
        acerto, ponto, _normal, _indice = CABECA_REAL.ray_cast(
            Vector((1.20, 0.010, z)), Vector((-1.0, 0.0, 0.0)))
        if acerto:
            rx = abs(ponto.x)
        ry = 0.0
        acerto, ponto, _normal, _indice = CABECA_REAL.ray_cast(
            Vector((0.0, -1.20, z)), Vector((0.0, 1.0, 0.0)))
        if acerto:
            ry = abs(0.010 - ponto.y)
        if rx > 0.03 and ry > 0.03:
            return rx + folga, ry + folga
    t = (z - CENTRO_CABECA[2]) / RAIO_CABECA[2]
    t = max(-0.995, min(0.995, t))
    return RAIO_CABECA[0] * math.sqrt(1.0 - t * t) + folga, \
        RAIO_CABECA[1] * math.sqrt(1.0 - t * t) + folga


def superficie_da_cabeca(cabeca, x, z):
    """Onde a frente da cabeca esta em (x, z). Devolve o y medido, nao o suposto.

    O raio vem de fora para dentro: a cabeca de escultura tem casca interna, e um raio que
    nasce dentro dela bate na casca e devolve um y que nao e o da pele.
    """
    origem = Vector((x, -1.20, z))
    acerto, ponto, _normal, _indice = cabeca.ray_cast(origem, Vector((0.0, 1.0, 0.0)))
    if not acerto:
        return -0.30
    return ponto.y


# ------------------------------------------------------------------ olhos e sobrancelhas

def construir_olhos(cabeca, ficha, material_pele):
    if CHAPADO or PINTADO:
        # Sem esclera branca: no tamanho do cartao, branco vira bola de pingue-pongue e o rosto
        # inteiro passa a parecer boneca. Um marfim queimado le como olho sob a sobrancelha.
        material_branco = criar_material("Esclera", (0.235, 0.196, 0.158, 1.0))
    else:
        material_branco = criar_material("Esclera", (0.60, 0.53, 0.47, 1.0), rugosidade=0.18,
                                         subsurface=0.10)
    material_iris = criar_material("Iris", hex_para_linear(ficha["olhos"]), rugosidade=0.20)
    material_pupila = criar_material("Pupila", (0.004, 0.004, 0.005, 1.0), rugosidade=0.12)
    raio = 0.0505
    for lado in (-1.0, 1.0):
        if CABECA_REAL is not None:
            # A escultura tem a fenda das palpebras em z 0.505..0.555 e, atras dela, uma cupula
            # de apoio. O globo tem de ficar no plano do rosto, senao a orbita vira um buraco
            # preto: mede-se o plano logo acima e logo abaixo da fenda.
            x, z = lado * 0.144, 0.530
            acima = superficie_da_cabeca(cabeca, x, z + 0.048)
            abaixo = superficie_da_cabeca(cabeca, x, z - 0.048)
            plano = min(acima, abaixo)
            centro = Vector((x, plano + raio - 0.004, z))
        else:
            x, z = lado * 0.148, 0.586
            y_superficie = superficie_da_cabeca(cabeca, x, z)
            centro = Vector((x, y_superficie + raio * 0.78, z))
        bpy.ops.mesh.primitive_uv_sphere_add(segments=40, ring_count=24, radius=raio,
                                             location=centro)
        globo = bpy.context.object
        globo.name = "Globo"
        globo.data.materials.append(material_branco)
        for face in globo.data.polygons:
            face.use_smooth = True
        frente = centro.y - raio
        for nome, raio_iris, material, afasta in (("Iris", 0.0290, material_iris, 0.0025),
                                                  ("Pupila", 0.0125, material_pupila, 0.0018)):
            bpy.ops.mesh.primitive_uv_sphere_add(segments=32, ring_count=16, radius=raio_iris,
                                                 location=(centro.x, frente + afasta, centro.z))
            disco = bpy.context.object
            disco.name = nome
            disco.scale = (1.0, 0.22, 1.0)
            bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
            disco.data.materials.append(material)
            for face in disco.data.polygons:
                face.use_smooth = True
        # Palpebras: calotas de pele sobre o globo. Sem elas o olho fica uma bola colada.
        palpebras = (("PalpebraSuperior", 0.013, 1.0), ("PalpebraInferior", 0.036, -1.0))
        if CABECA_REAL is not None:
            palpebras = ()
        for nome, corte, sinal in palpebras:
            bpy.ops.mesh.primitive_uv_sphere_add(segments=40, ring_count=24,
                                                 radius=raio * 1.05, location=centro)
            palpebra = bpy.context.object
            palpebra.name = nome
            malha = palpebra.data
            bm = bmesh.new()
            bm.from_mesh(malha)
            limite = corte * sinal   # o objeto tem origem no centro do globo, entao co e local
            if sinal > 0:
                apagar = [v for v in bm.verts if v.co.z < limite]
            else:
                apagar = [v for v in bm.verts if v.co.z > limite]
            bmesh.ops.delete(bm, geom=apagar, context="VERTS")
            bm.to_mesh(malha)
            bm.free()
            malha.materials.append(material_pele)
            for face in malha.polygons:
                face.use_smooth = True
            solido = palpebra.modifiers.new("solido", "SOLIDIFY")
            solido.thickness = 0.008
            solido.offset = 0.0
            aplicar_modificador(palpebra, solido)


def construir_sobrancelhas(cabeca, material, arqueada=0.0, altura=0.638, largura=1.0,
                           espessura=1.0):
    for lado in (-1.0, 1.0):
        for k in range(3):
            x = lado * (0.088 + 0.052 * k)
            z = altura + 0.010 * math.sin(k * 1.2) - arqueada * 0.05 * k
            y = superficie_da_cabeca(cabeca, x, z)
            bpy.ops.mesh.primitive_uv_sphere_add(segments=20, ring_count=12, radius=1.0,
                                                 location=(x, y + 0.004, z))
            pelo = bpy.context.object
            pelo.name = "Sobrancelha"
            pelo.scale = ((0.040 if k == 0 else 0.030) * largura, 0.009 * espessura,
                          0.0062 * espessura)
            pelo.rotation_euler = (0.0, 0.0, lado * (-0.16 + 0.10 * k))
            bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
            pelo.data.materials.append(material)
            for face in pelo.data.polygons:
                face.use_smooth = True


def construir_orelhas(cabeca, material_pele):
    for lado in (-1.0, 1.0):
        x = lado * (raio_do_cranio(0.520)[0] - 0.010)
        z = 0.520
        y = superficie_da_cabeca(cabeca, x * 0.98, z) + 0.075
        bpy.ops.mesh.primitive_uv_sphere_add(segments=24, ring_count=16, radius=1.0,
                                             location=(x, y, z))
        orelha = bpy.context.object
        orelha.name = "Orelha"
        orelha.scale = (0.028, 0.055, 0.098)
        orelha.rotation_euler = (0.0, 0.0, lado * 0.18)
        bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
        orelha.data.materials.append(material_pele)
        for face in orelha.data.polygons:
            face.use_smooth = True


# ------------------------------------------------------------------ corpo

PERFIL_TORSO = [
    (-0.98, 0.52, 0.290),
    (-0.78, 0.62, 0.310),
    (-0.60, 0.72, 0.330),
    (-0.42, 0.80, 0.345),   # ombro
    (-0.30, 0.74, 0.330),
    (-0.20, 0.50, 0.280),
    (-0.11, 0.28, 0.215),
    (-0.04, 0.20, 0.185),   # base do pescoco
]


def construir_torso(material_roupa, meia_largura_ombro=0.80):
    lados, expoente = 72, 2.5
    vertices, faces = [], []
    for z, meia_largura, meia_profundidade in PERFIL_TORSO:
        largura = meia_largura * (meia_largura_ombro / 0.80)
        for i in range(lados):
            ang = 2.0 * math.pi * i / lados
            c, s = math.cos(ang), math.sin(ang)
            x = largura * math.copysign(abs(c) ** (2.0 / expoente), c)
            y = meia_profundidade * math.copysign(abs(s) ** (2.0 / expoente), s)
            vertices.append((x, y, z))
    aneis = len(PERFIL_TORSO)
    for i in range(aneis - 1):
        for j in range(lados):
            a = i * lados + j
            b = i * lados + (j + 1) % lados
            c = (i + 1) * lados + (j + 1) % lados
            d = (i + 1) * lados + j
            faces.append((a, b, c, d))
    centro = len(vertices)
    vertices.append((0.0, 0.0, PERFIL_TORSO[0][0]))
    for j in range(lados):
        faces.append((centro, (j + 1) % lados, j))
    objeto = criar_malha("Torso", vertices, faces, material_roupa)
    aplicar_subsurf(objeto, 1)
    return objeto


def construir_pescoco(material_pele):
    lados, aneis = 48, 8
    vertices, faces = [], []
    for i in range(aneis):
        t = i / (aneis - 1.0)
        z = -0.14 + 0.34 * t
        raio_x = 0.148 + 0.014 * t
        raio_y = 0.140 + 0.026 * t
        for j in range(lados):
            ang = 2.0 * math.pi * j / lados
            vertices.append((raio_x * math.cos(ang), raio_y * math.sin(ang) + 0.010, z))
    for i in range(aneis - 1):
        for j in range(lados):
            a = i * lados + j
            b = i * lados + (j + 1) % lados
            c = (i + 1) * lados + (j + 1) % lados
            d = (i + 1) * lados + j
            faces.append((a, b, c, d))
    return criar_malha("Pescoco", vertices, faces, material_pele)


def construir_gola(material, altura=0.13, folga=0.030, sobe=-0.02, expoente=2.2):
    lados, aneis = 56, 5
    vertices, faces = [], []
    for i in range(aneis):
        t = i / (aneis - 1.0)
        z = -0.14 + altura * t + sobe
        raio = 0.152 + folga + 0.026 * t
        for j in range(lados):
            ang = 2.0 * math.pi * j / lados
            c, s = math.cos(ang), math.sin(ang)
            x = raio * math.copysign(abs(c) ** (2.0 / expoente), c)
            y = raio * 0.94 * math.copysign(abs(s) ** (2.0 / expoente), s) + 0.010
            vertices.append((x, y, z))
    for i in range(aneis - 1):
        for j in range(lados):
            a = i * lados + j
            b = i * lados + (j + 1) % lados
            c = (i + 1) * lados + (j + 1) % lados
            d = (i + 1) * lados + j
            faces.append((a, b, c, d))
    objeto = criar_malha("Gola", vertices, faces, material)
    solido = objeto.modifiers.new("solido", "SOLIDIFY")
    solido.thickness = 0.032
    solido.offset = 1.0
    aplicar_modificador(objeto, solido)
    aplicar_subsurf(objeto, 1)
    return objeto


def superficie_do_torso(torso, x, z):
    """Onde esta a frente do torso em (x, z). Usado para assentar lapela e camisa no pano."""
    origem = Vector((x, 0.0, z))
    acerto, ponto, _normal, _indice = torso.ray_cast(origem, Vector((0.0, -1.0, 0.0)))
    if not acerto:
        return -0.20
    return ponto.y


def construir_lapelas(torso, material_lapela, material_camisa):
    """Paleto aberto em V: da volume de roupa ao peito, que senao fica um cone liso."""
    for lado in (-1.0, 1.0):
        linhas, colunas = 7, 4
        vertices, faces = [], []
        for i in range(linhas):
            t = i / (linhas - 1.0)
            z = -0.080 - 0.400 * t
            interna = 0.030 + 0.115 * t
            externa = interna + 0.145 + 0.055 * t
            for j in range(colunas):
                u = j / (colunas - 1.0)
                x = lado * (interna + (externa - interna) * u)
                y = superficie_do_torso(torso, x, z) - 0.014 - 0.020 * u
                vertices.append((x, y, z))
        for i in range(linhas - 1):
            for j in range(colunas - 1):
                a = i * colunas + j
                faces.append((a, a + 1, a + 1 + colunas, a + colunas))
        lapela = criar_malha("Lapela", vertices, faces, material_lapela)
        solido = lapela.modifiers.new("solido", "SOLIDIFY")
        solido.thickness = 0.016
        solido.offset = 0.0
        aplicar_modificador(lapela, solido)
        aplicar_subsurf(lapela, 1)

    # Camisa no vao do paleto.
    linhas, colunas = 6, 5
    vertices, faces = [], []
    for i in range(linhas):
        t = i / (linhas - 1.0)
        z = -0.070 - 0.420 * t
        meia = 0.034 + 0.120 * t
        for j in range(colunas):
            u = j / (colunas - 1.0)
            x = meia * (2.0 * u - 1.0)
            y = superficie_do_torso(torso, x, z) - 0.008
            vertices.append((x, y, z))
    for i in range(linhas - 1):
        for j in range(colunas - 1):
            a = i * colunas + j
            faces.append((a, a + 1, a + 1 + colunas, a + colunas))
    camisa = criar_malha("Camisa", vertices, faces, material_camisa)
    solido = camisa.modifiers.new("solido", "SOLIDIFY")
    solido.thickness = 0.010
    solido.offset = 0.0
    aplicar_modificador(camisa, solido)
    aplicar_subsurf(camisa, 1)
    return camisa



def construir_boca(cabeca, cor_pele):
    """Labios com volume e a linha escura da boca: sem isso o rosto nao tem boca."""
    cor_labio = (min(1.0, cor_pele[0] * 0.92 + 0.06), cor_pele[1] * 0.66, cor_pele[2] * 0.68, 1.0)
    material_labio = criar_material("Labio", cor_labio, rugosidade=0.42, subsurface=0.30,
                                    variacao=0.05, escala_ruido=60.0)
    material_linha = criar_material("LinhaDaBoca", (0.035, 0.012, 0.010, 1.0), rugosidade=0.55)
    y_superficie = superficie_da_cabeca(cabeca, 0.0, 0.330)
    for nome, z, escala in (("LabioSuperior", 0.352, (0.064, 0.015, 0.013)),
                            ("LabioInferior", 0.300, (0.056, 0.017, 0.016))):
        bpy.ops.mesh.primitive_uv_sphere_add(segments=40, ring_count=20, radius=1.0,
                                             location=(0.0, y_superficie - 0.004, z))
        labio = bpy.context.object
        labio.name = nome
        labio.scale = escala
        bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
        labio.data.materials.append(material_labio)
        for face in labio.data.polygons:
            face.use_smooth = True
    bpy.ops.mesh.primitive_cube_add(location=(0.0, y_superficie - 0.006, 0.327))
    linha = bpy.context.object
    linha.name = "LinhaDaBoca"
    linha.scale = (0.056, 0.010, 0.004)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    linha.data.materials.append(material_linha)



# ------------------------------------------------------------------ cabelo e barba

def _casca(origem, nome, material, manter, empurra, espessura, nivel=1, afinada=None,
           borda_certa=None):
    """Copia a superficie da cabeca, guarda a parte mascarada e da volume a ela.

    `afinada` liga o modo sem degrau: mede quantos aneis cada vertice esta da borda do recorte
    e leva o empurrao E a espessura a zero nela. Sem isso a casca termina numa parede de 2 cm
    apoiada na pele, que e o que denuncia cabelo e barba colados em vez de nascidos.
    """
    copia = origem.copy()
    copia.data = origem.data.copy()
    copia.name = nome
    copia.data.materials.clear()
    copia.data.materials.append(material)
    bpy.context.collection.objects.link(copia)
    malha = copia.data
    bm = bmesh.new()
    bm.from_mesh(malha)
    bm.normal_update()
    for vertice in bm.verts:
        vertice.co += vertice.normal * empurra(vertice.co)
    sobrando = [v for v in bm.verts if not manter(v.co)]
    bmesh.ops.delete(bm, geom=sobrando, context="VERTS")
    if borda_certa is not None:
        # O recorte e por vertice, entao a borda sai em degraus de escada. Assentar cada vertice
        # de borda na curva da linha do cabelo troca a escada por uma linha continua.
        for vertice in bm.verts:
            if any(len(aresta.link_faces) == 1 for aresta in vertice.link_edges):
                vertice.co = borda_certa(vertice.co)
    bm.to_mesh(malha)
    bm.free()
    malha.update()
    if len(malha.vertices) < 12:
        bpy.data.objects.remove(copia, do_unlink=True)
        return None
    if afinada is None:
        solido = copia.modifiers.new("volume", "SOLIDIFY")
        solido.thickness = espessura
        solido.offset = 0.0
        aplicar_modificador(copia, solido)
    else:
        bm = bmesh.new()
        bm.from_mesh(malha)
        bm.normal_update()
        borda = [aresta for aresta in bm.edges if len(aresta.link_faces) == 1]
        # Distancia em aneis ate a borda, por largura: a rampa tem a espessura de 3 aneis.
        distancia = {vertice: 0 for aresta in borda for vertice in aresta.verts}
        fila = deque(distancia)
        while fila:
            atual = fila.popleft()
            for aresta in atual.link_edges:
                vizinho = aresta.other_vert(atual)
                if vizinho not in distancia:
                    distancia[vizinho] = distancia[atual] + 1
                    fila.append(vizinho)
        profundidade = max(distancia.values()) if distancia else 1

        def rampa(vertice):
            # A rampa tem de ser proporcional ao tamanho do recorte: em aneis fixos ela engolia
            # a barba inteira, porque a malha da cabeca e rala e 3 aneis sao meio rosto.
            largura_da_rampa = max(1.0, 0.15 * profundidade)
            return suave_entre(0.0, largura_da_rampa, float(distancia.get(vertice, 99)))

        for vertice in bm.verts:
            vertice.co += vertice.normal * empurra(vertice.co) * rampa(vertice)
        originais = list(bm.verts)
        internos = {}
        for vertice in originais:
            interna = bm.verts.new(vertice.co - vertice.normal * espessura * rampa(vertice))
            internos[vertice] = interna
        bm.verts.ensure_lookup_table()
        for face in list(bm.faces):
            try:
                bm.faces.new([internos[v] for v in reversed(face.verts)])
            except ValueError:
                pass
        for aresta in borda:
            a, b = aresta.verts
            try:
                bm.faces.new([a, b, internos[b], internos[a]])
            except ValueError:
                pass
        bm.normal_update()
        bm.to_mesh(malha)
        bm.free()
        malha.update()
    # No selo a borda do recorte aparece como degrau de escada (a malha e rala e o recorte e por
    # vertice): um nivel a mais de subdivisao arredonda a linha do cabelo.
    aplicar_subsurf(copia, 2 if SELO else nivel)
    for face in copia.data.polygons:
        face.use_smooth = True
    return copia


def _linha_do_cabelo(x, recuo=0.0, estilo="curto"):
    lateral = abs(x) / RAIO_CABECA[0]
    base = 0.735 - 0.105 * lateral ** 2 + recuo
    if estilo == "longo":
        base -= 0.045
    if estilo == "rapado":
        base -= 0.030
    return base


def construir_cabelo(cabeca, material, estilo="curto", recuo=0.0):
    if estilo == "calvo":
        return None

    if estilo == "calvo_com_lados":
        # Calvicie de quem tem idade: coroa careca, cabelo nas temporas e na nuca. E o desenho
        # de Dom Pedro II nas fotos, que sao a referencia do rosto dele.
        def manter_calvo(p):
            if p.z > 0.790:
                return False
            if p.z < 0.270:
                return False
            # Cabelo so atras da linha da face: na frente isso virava uma faixa branca na
            # bochecha, que e o que dava a impressao de fone de ouvido no retrato.
            return p.y > 0.060 or abs(p.x) > 0.330

        def empurra_calvo(p):
            return 0.014 + 0.004 * math.sin(13.0 * p.z)

        return _casca(cabeca, "Cabelo", material, manter_calvo, empurra_calvo, 0.018,
                       afinada=True)

    def manter(p):
        if p.y < -0.05:
            # Frente: a linha do cabelo, que sobe no meio e desce nas temporas.
            return p.z > _linha_do_cabelo(p.x, recuo, estilo)
        if p.z > 0.560:
            # Lateral: passa acima da orelha.
            return True
        # Atras: desce ate a nuca. No selo o cabelo para acima da mandibula, senao em 62 px ele
        # engole a bochecha e sobra um fio de rosto.
        return p.y > 0.040 and p.z > (0.430 if SELO else 0.300)

    def empurra(p):
        base = {"rapado": 0.010, "curto": 0.030, "medio": 0.034, "longo": 0.040,
                "preso": 0.032}.get(estilo, 0.030)
        if SELO:
            # Menos volume: no selo o cabelo e uma massa de tinta, nao um capacete.
            base *= 0.55
        onda = 0.006 * math.sin(11.0 * p.x) * math.cos(9.0 * p.z)
        # Volume no alto: cabelo penteado tem altura, nao e uma camada de tinta no cranio.
        alto = 0.026 * suave_entre(0.70, 0.95, p.z) * suave_entre(-0.10, 0.10, p.y)
        return base + onda + alto

    espessura = {"rapado": 0.012, "curto": 0.026, "medio": 0.030, "longo": 0.034,
                 "preso": 0.028}.get(estilo, 0.026)

    def borda_certa(p):
        if p.y < -0.05:
            return Vector((p.x, p.y, _linha_do_cabelo(p.x, recuo, estilo)))
        if p.z > 0.560:
            return p
        return Vector((p.x, p.y, 0.300))

    return _casca(cabeca, "Cabelo", material, manter, empurra, espessura, afinada=True,
                  borda_certa=borda_certa)


def construir_barba(cabeca, material, tipo="nenhuma", boca_z=0.312, boca_largura=0.088,
                    boca_altura=0.032):
    if tipo == "nenhuma":
        return None

    def manter(p):
        if tipo == "bigode":
            return (-0.46 < p.y < -0.16 and boca_z < p.z < boca_z + 0.060
                    and abs(p.x) < 0.135)
        limite = 0.300 + 0.075 * (abs(p.x) / 0.30) ** 1.3
        if tipo == "longa":
            limite += 0.020
        if p.z > limite or p.z < 0.030:
            return False
        if p.y > -0.045:
            return False
        if abs(p.x) > 0.300:
            return False
        # Boca livre: um oval, nao uma janela retangular. A altura vem da cabeca: na escultura
        # a boca fica em 0.222 e nao em 0.312.
        if ((p.x / boca_largura) ** 2 + ((p.z - boca_z) / boca_altura) ** 2) < 1.0:
            return False
        return True

    def empurra(p):
        if tipo == "bigode":
            return 0.012
        return 0.020 + 0.006 * math.sin(14.0 * p.x)

    espessura = 0.012 if tipo == "bigode" else 0.020
    barba = _casca(cabeca, "Barba", material, manter, empurra, espessura, afinada=True)
    if tipo in ("media", "longa"):
        def manter_bigode(p):
            return (-0.44 < p.y < -0.10 and boca_z + 0.010 < p.z < boca_z + 0.052
                    and abs(p.x) < 0.128 and p.z < boca_z + 0.010 + 0.048 * math.cos(
                        min(1.0, abs(p.x) / 0.128) * math.pi / 2.0))
        _casca(cabeca, "Bigode", material, manter_bigode, lambda p: 0.010, 0.008)
    return barba


# ------------------------------------------------------------------ adornos

def _por_primitiva(tipo, nome, material, local=(0, 0, 0), giro=(0, 0, 0), escala=(1, 1, 1)):
    if tipo == "esfera":
        bpy.ops.mesh.primitive_uv_sphere_add(segments=32, ring_count=16, radius=1.0,
                                             location=local)
    elif tipo == "cilindro":
        bpy.ops.mesh.primitive_cylinder_add(vertices=48, radius=1.0, depth=2.0, location=local)
    elif tipo == "cone":
        bpy.ops.mesh.primitive_cone_add(vertices=32, radius1=1.0, radius2=0.0, depth=2.0,
                                        location=local)
    elif tipo == "toro":
        bpy.ops.mesh.primitive_torus_add(location=local, major_radius=1.0, minor_radius=0.10,
                                         major_segments=64, minor_segments=16)
    elif tipo == "cubo":
        bpy.ops.mesh.primitive_cube_add(size=2.0, location=local)
    else:
        raise SystemExit("primitiva desconhecida: %s" % tipo)
    objeto = bpy.context.object
    objeto.name = nome
    objeto.rotation_euler = giro
    objeto.scale = escala
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    objeto.data.materials.append(material)
    for face in objeto.data.polygons:
        face.use_smooth = True
    return objeto


FOLGA_DE_CABELO = 0.0   # quanto o adorno sobe por causa do volume do cabelo
DIAGNOSTICO = False     # pinta cabelo e barba de magenta para conferir o recorte


def _anel(z, folga, lados=64):
    """Elipse que acompanha o cranio na altura z, com folga."""
    rx, ry = raio_do_cranio(z, folga + FOLGA_DE_CABELO)
    return [((rx * math.cos(2.0 * math.pi * i / lados), ry * math.sin(2.0 * math.pi * i / lados)))
            for i in range(lados)]


def _faixa_de_metal(nome, z0, z1, folga, material, espessura=0.012):
    """Banda fechada em volta do cranio, entre duas alturas."""
    lados = 72
    vertices, faces = [], []
    for z, f in ((z0, folga), (z1, folga + 0.004)):
        for x, y in _anel(z, f, lados):
            vertices.append((x, y + 0.010, z))
    for i in range(lados):
        a, b = i, (i + 1) % lados
        faces.append((a, b, b + lados, a + lados))
    objeto = criar_malha(nome, vertices, faces, material)
    solido = objeto.modifiers.new("solido", "SOLIDIFY")
    solido.thickness = espessura
    solido.offset = 1.0
    aplicar_modificador(objeto, solido)
    aplicar_subsurf(objeto, 1)
    return objeto


def construir_adorno(tipo, cabeca, material_metal, material_tecido, material_gema):
    pecas = []

    if tipo == "coroa":
        z_banda = 0.845 if CABECA_REAL is None else 0.800
        pecas.append(_faixa_de_metal("CoroaBanda", z_banda, z_banda + 0.075, 0.016,
                                     material_metal, 0.014))
        rx, ry = raio_do_cranio(z_banda + 0.075, 0.020)
        for i in range(9):
            ang = -math.pi / 2.0 + (i - 4) * 0.34
            x, y = rx * math.cos(ang), ry * math.sin(ang) + 0.010
            pecas.append(_por_primitiva("cone", "CoroaPonta", material_metal,
                                        local=(x, y, z_banda + 0.125),
                                        escala=(0.038, 0.038, 0.058)))
            pecas.append(_por_primitiva("esfera", "CoroaPerola", material_gema,
                                        local=(x * 0.97, y * 0.97, z_banda + 0.180),
                                        escala=(0.015, 0.015, 0.015)))
        z_topo = z_banda + 0.160
        pecas.append(_por_primitiva("esfera", "CoroaGlobo", material_metal,
                                    local=(0.0, 0.010, z_topo), escala=(0.048, 0.048, 0.048)))
        pecas.append(_por_primitiva("cubo", "CoroaCruzVertical", material_metal,
                                    local=(0.0, 0.010, z_topo + 0.070),
                                    escala=(0.010, 0.010, 0.044)))
        pecas.append(_por_primitiva("cubo", "CoroaCruzBraco", material_metal,
                                    local=(0.0, 0.010, z_topo + 0.076),
                                    escala=(0.030, 0.010, 0.010)))

    elif tipo == "coroa_de_louros":
        z = 0.880
        rx, ry = raio_do_cranio(z, 0.014)
        for i in range(30):
            ang = -0.60 * math.pi + (i / 29.0) * 1.20 * math.pi
            x, y = rx * math.cos(ang), ry * math.sin(ang) + 0.010
            folha = _por_primitiva("esfera", "Folha", material_metal,
                                   local=(x, y, z + 0.018 * math.sin(ang * 3.0)),
                                   escala=(0.050, 0.020, 0.013))
            folha.rotation_euler = (0.0, 0.0, ang + math.pi / 2.0)
            bpy.ops.object.transform_apply(location=False, rotation=True, scale=False)
            pecas.append(folha)

    elif tipo == "diadema":
        z = 0.868
        pecas.append(_faixa_de_metal("Diadema", z, z + 0.030, 0.010, material_metal, 0.008))
        rx, ry = raio_do_cranio(z + 0.015, 0.012)
        pecas.append(_por_primitiva("esfera", "DiademaGema", material_gema,
                                    local=(0.0, -ry + 0.004, z + 0.018),
                                    escala=(0.026, 0.018, 0.032)))
        for lado in (-1.0, 1.0):
            pecas.append(_por_primitiva("cone", "DiademaPonta", material_metal,
                                        local=(lado * 0.115, -ry * 0.93 + 0.006, z + 0.030),
                                        escala=(0.014, 0.014, 0.032)))

    elif tipo == "chapeu_de_aba":
        z_aba = 0.845
        pecas.append(_por_primitiva("cilindro", "ChapeuAba", material_tecido,
                                    local=(0.0, 0.014, z_aba), escala=(0.475, 0.500, 0.012)))
        copa_z = z_aba + 0.105
        pecas.append(_por_primitiva("cilindro", "ChapeuCopa", material_tecido,
                                    local=(0.0, 0.014, copa_z), escala=(0.250, 0.275, 0.100)))
        pecas.append(_por_primitiva("esfera", "ChapeuTopo", material_tecido,
                                    local=(0.0, 0.014, copa_z + 0.098),
                                    escala=(0.250, 0.275, 0.038)))
        pecas.append(_por_primitiva("cilindro", "ChapeuFita", material_gema,
                                    local=(0.0, 0.014, z_aba + 0.030),
                                    escala=(0.256, 0.281, 0.022)))

    elif tipo == "gorro":
        z = 0.800
        rx, ry = raio_do_cranio(z, 0.022)

        def manter_calota(p):
            return p.z > z

        calota = _casca(cabeca, "GorroCalota", material_tecido, manter_calota,
                        lambda p: 0.030, 0.016)
        if calota is not None:
            pecas.append(calota)
        pecas.append(_faixa_de_metal("GorroAro", z - 0.020, z + 0.012, 0.024, material_tecido,
                                     0.020))

    elif tipo == "turbante":
        for i in range(5):
            z = 0.838 + 0.042 * i
            rx, ry = raio_do_cranio(z, 0.030 - 0.004 * i)
            volta = _faixa_de_metal("TurbanteVolta", z, z + 0.048, 0.026 - 0.004 * i,
                                    material_tecido, 0.018)
            volta.scale = (1.0 + 0.02 * i, 1.0 + 0.02 * i, 1.0)
            pecas.append(volta)
        rx, ry = raio_do_cranio(0.880, 0.034)
        pecas.append(_por_primitiva("esfera", "TurbanteJoia", material_gema,
                                    local=(0.0, -ry + 0.006, 0.878),
                                    escala=(0.030, 0.020, 0.036)))

    elif tipo == "veu":
        def manter_veu(p):
            # Cobre o cranio e desce pela nuca, deixando o rosto de fora.
            oval_do_rosto = (p.y < -0.10 and abs(p.x) < 0.30 and 0.16 < p.z < 0.80)
            return not oval_do_rosto and p.z > 0.05

        veu = _casca(cabeca, "VeuCalota", material_tecido, manter_veu, lambda p: 0.034, 0.008)
        if veu is not None:
            pecas.append(veu)
        for lado in (-1.0, 1.0):
            vertices, faces = [], []
            linhas, colunas = 9, 7
            for i in range(linhas):
                t = i / (linhas - 1.0)
                z = 0.860 - 0.900 * t
                for j in range(colunas):
                    u = j / (colunas - 1.0)
                    x = lado * (0.150 + 0.260 * u) * (0.80 + 0.34 * t)
                    y = -0.130 + 0.560 * u - 0.140 * t * u + 0.030 * t
                    zz = z + 0.05 * math.sin(3.1 * u) + 0.03 * math.cos(2.3 * u + t)
                    vertices.append((x, y, zz))
            for i in range(linhas - 1):
                for j in range(colunas - 1):
                    a = i * colunas + j
                    faces.append((a, a + 1, a + 1 + colunas, a + colunas))
            pecas.append(criar_malha("VeuPano", vertices, faces, material_tecido))

    elif tipo == "penacho":
        z = 0.870
        rx, ry = raio_do_cranio(z, 0.020)
        for i in range(17):
            t = i / 16.0
            ang = -1.15 + 2.30 * t
            comprimento = 0.34 + 0.16 * math.cos(ang * 1.1)
            x = 0.62 * rx * math.sin(ang)
            y = ry * 0.55 + 0.10 * math.cos(ang)
            pena = _por_primitiva("esfera", "Pena", material_tecido,
                                  local=(x, y, z + comprimento * 0.42),
                                  escala=(0.030, 0.011, comprimento))
            pena.rotation_euler = (0.0, ang * 0.62, 0.0)
            bpy.ops.object.transform_apply(location=False, rotation=True, scale=False)
            pecas.append(pena)
        pecas.append(_faixa_de_metal("PenachoAro", z - 0.020, z + 0.010, 0.018,
                                     material_metal, 0.014))
    return pecas


# ------------------------------------------------------------------ luz, camera, render

def montar_luzes():
    if SELO:
        # Selo nao tem luz: a tinta e a propria cor.
        return

    def area(nome, local, energia, tamanho, cor=(1.0, 1.0, 1.0)):
        dado = bpy.data.lights.new(nome, type="AREA")
        dado.energy = energia
        dado.size = tamanho
        dado.color = cor
        objeto = bpy.data.objects.new(nome, dado)
        objeto.location = local
        bpy.context.collection.objects.link(objeto)
        direcao = Vector((0.0, 0.0, 0.50)) - Vector(local)
        objeto.rotation_euler = direcao.to_track_quat("-Z", "Y").to_euler()
        return objeto

    # Chave alta e a esquerda: e o que desenha o volume do rosto (sombra do nariz, orbita,
    # mandibula). Preenchimento fraco, so para a sombra nao fechar em preto.
    if CHAPADO:
        # Uma chave grande e distante (sombra macia e pouca queda) mais uma contra-forte baixa
        # que so abre a sombra o bastante para nao virar borrao. Nada de recorte por tras: luz
        # de recorte e o que desenha aquele contorno de acrilico na bochecha.
        area("Chave", (-0.55, -1.10, 0.85), 150.0, 1.60, (1.0, 0.975, 0.93))
        area("Preenchimento", (1.10, -0.90, 0.05), 55.0, 2.20, (0.94, 0.96, 1.0))
        return
    if PINTADO:
        # Perfil: a chave vem do lado da camera, alta e dura, e deixa o contorno do nariz, da
        # boca e do queixo aceso contra o fundo escuro. O que nao existe no mesh (boca, olho)
        # nao precisa existir: em perfil a silhueta e a propria semelhanca.
        area("Chave", (0.72, -0.34, 0.38), 42.0, 0.45, (1.0, 0.955, 0.885))
        area("Preenchimento", (0.10, -0.55, -0.02), 5.0, 1.20, (0.88, 0.92, 1.0))
        area("Fundo", (-0.35, 0.45, 0.30), 20.0, 0.85, (1.0, 0.93, 0.82))
        return
    # Chave alta e a esquerda: e o que desenha o volume do rosto (sombra do nariz, orbita,
    # mandibula). Preenchimento fraco, so para a sombra nao fechar em preto.
    area("Chave", (-0.80, -0.70, 0.95), 58.0, 0.95, (1.0, 0.955, 0.88))
    area("Preenchimento", (0.95, -0.55, 0.10), 8.0, 1.40, (0.86, 0.91, 1.0))
    # Recorte por tras separa a silhueta do fundo escuro do cartao.
    area("Recorte", (0.45, 0.90, 0.95), 85.0, 0.35, (1.0, 0.96, 0.90))
    area("Contra", (-0.90, 0.60, 0.20), 30.0, 0.50, (0.90, 0.93, 1.0))


def caixa_da_cena():
    """Caixa do busto em metros, sem a parede de fundo."""
    minimo = Vector((1e9, 1e9, 1e9))
    maximo = Vector((-1e9, -1e9, -1e9))
    for objeto in bpy.context.scene.objects:
        if objeto.type != "MESH" or objeto.name == "Parede":
            continue
        for canto in objeto.bound_box:
            ponto = objeto.matrix_world @ Vector(canto)
            minimo = Vector((min(minimo.x, ponto.x), min(minimo.y, ponto.y),
                             min(minimo.z, ponto.z)))
            maximo = Vector((max(maximo.x, ponto.x), max(maximo.y, ponto.y),
                             max(maximo.z, ponto.z)))
    return minimo, maximo


def montar_camera(topo, fracao=FRACAO_CABECA, alvo_xy=(0.0, 0.0)):
    """Enquadra o busto: cabeca em `fracao` da altura do quadro, corte no peito em Z_FUNDO."""
    altura_cabeca = ALTURA_CABECA
    altura_do_quadro = altura_cabeca / fracao
    fundo = (Z_FUNDO * altura_cabeca)
    centro = (topo + 0.012 * altura_cabeca + fundo) / 2.0
    if SELO:
        # Selo nao cabe pela conta da foto: em perfil a largura do busto e a profundidade da
        # cabeca, nao a largura do rosto. Mede a cabeca de fato e deixa o corte do peito sangrar
        # fora do quadro, como numa moeda.
        cabeca = bpy.data.objects.get("Cabeca") or bpy.data.objects.get("CabecaBase")
        z_corte = Z_FUNDO * ALTURA_CABECA
        base = z_corte - 0.004
        if cabeca is not None:
            pontos = [cabeca.matrix_world @ Vector(canto) for canto in cabeca.bound_box]
            frente = min(ponto.y for ponto in pontos)
            tras = max(ponto.y for ponto in pontos)
            topo_da_cabeca = max(ponto.z for ponto in pontos)
        else:
            frente, tras = -0.11, 0.03
            topo_da_cabeca = topo
        # Tamanho da cabeca fixo em 62 % do quadro: sem isso cada adorno muda o enquadramento e
        # os dezesseis selos saem em tamanhos diferentes. Em 74 % o cabelo encosta na borda da
        # placa de 62 px; em 62 % sobra ar e a silhueta continua inteira.
        queixo = 0.05 * ALTURA_CABECA
        quadro = max((topo_da_cabeca - queixo) / 0.62, (tras - frente) / 0.90)
        altura_do_quadro = quadro
        centro = base + quadro / 2.0
        alvo_xy = (0.0, (frente + tras) / 2.0)
    distancia = altura_do_quadro * 85.0 / 36.0
    dado = bpy.data.cameras.new("Camera")
    dado.lens = 85.0
    dado.sensor_width = 36.0
    camera = bpy.data.objects.new("Camera", dado)
    if PINTADO or SELO:
        # Roda a camera em torno da cabeca e aponta para um alvo: em perfil o nariz sai do
        # centro do quadro, entao o alvo anda com o angulo em vez de ficar no eixo do mundo.
        alvo = Vector((alvo_xy[0], alvo_xy[1], centro))
        direcao = Vector((math.sin(GIRO), -math.cos(GIRO), 0.0))
        camera.location = alvo + direcao * distancia
        camera.location.z -= math.tan(ALTURA_DO_OLHAR) * distancia
        camera.rotation_euler = (alvo - camera.location).to_track_quat("-Z", "Y").to_euler()
    else:
        camera.location = (0.0, -distancia, centro)
        camera.rotation_euler = (math.pi / 2.0, 0.0, 0.0)
    bpy.context.collection.objects.link(camera)
    bpy.context.scene.camera = camera
    return camera, altura_do_quadro


def _quantizar_cores(cena):
    """Reduz cada canal a FAIXAS degraus. E o que transforma degrade de pele em cor chapada."""
    # O Blender 5 trocou a composicao por um node group da cena; o 4.x usava cena.node_tree.
    if hasattr(cena, "compositing_node_group"):
        if cena.compositing_node_group is None:
            cena.compositing_node_group = bpy.data.node_groups.new(
                "Composicao", "CompositorNodeTree")
        arvore = cena.compositing_node_group
        novo = True
    else:
        cena.use_nodes = True
        arvore = cena.node_tree
        novo = False
    arvore.nodes.clear()
    camadas = arvore.nodes.new("CompositorNodeRLayers")
    separa = arvore.nodes.new("CompositorNodeSeparateColor")
    junta = arvore.nodes.new("CompositorNodeCombineColor")
    if novo:
        # No 5.x a composicao e um node group da cena: a saida e o Group Output, e a tomada
        # "Image" precisa existir na interface antes do no.
        if not any(item.name == "Image" for item in arvore.interface.items_tree
                   if getattr(item, "in_out", "") == "OUTPUT"):
            arvore.interface.new_socket("Image", in_out="OUTPUT", socket_type="NodeSocketColor")
        saida = arvore.nodes.new("NodeGroupOutput")
    else:
        saida = arvore.nodes.new("CompositorNodeComposite")
    arvore.links.new(camadas.outputs["Image"], separa.inputs[0])
    for canal in ("Red", "Green", "Blue"):
        multiplica = arvore.nodes.new("ShaderNodeMath")
        multiplica.operation = "MULTIPLY"
        multiplica.inputs[1].default_value = float(FAIXAS)
        arvore.links.new(separa.outputs[canal], multiplica.inputs[0])
        arredonda = arvore.nodes.new("ShaderNodeMath")
        arredonda.operation = "FLOOR"
        arvore.links.new(multiplica.outputs[0], arredonda.inputs[0])
        divide = arvore.nodes.new("ShaderNodeMath")
        divide.operation = "DIVIDE"
        divide.inputs[1].default_value = float(FAIXAS)
        arvore.links.new(arredonda.outputs[0], divide.inputs[0])
        arvore.links.new(divide.outputs[0], junta.inputs[canal])
    arvore.links.new(separa.outputs["Alpha"], junta.inputs["Alpha"])
    arvore.links.new(junta.outputs[0], saida.inputs[0])


def configurar_render(amostras, resolucao):
    cena = bpy.context.scene
    cena.render.engine = "CYCLES"
    cena.render.resolution_x = resolucao
    cena.render.resolution_y = resolucao
    cena.render.resolution_percentage = 100
    cena.render.film_transparent = not PINTADO or SELO
    cena.render.image_settings.file_format = "PNG"
    cena.render.image_settings.color_mode = "RGBA"
    cena.render.image_settings.color_depth = "8"
    cena.cycles.samples = 4 if SELO else amostras
    cena.cycles.use_denoising = not SELO
    cena.cycles.max_bounces = 8
    cena.cycles.transmission_bounces = 8
    cena.cycles.transparent_max_bounces = 16
    preferencias = bpy.context.preferences.addons["cycles"].preferences
    preferencias.compute_device_type = "HIP"
    preferencias.get_devices()
    for dispositivo in preferencias.devices:
        dispositivo.use = dispositivo.type == "HIP"
    cena.cycles.device = "GPU"
    cena.view_settings.view_transform = "AgX"
    try:
        cena.view_settings.look = "AgX - Medium High Contrast"
    except TypeError:
        pass
    if SELO:
        # A tinta precisa sair na cor exata do jogo, nao interpretada por curva de filme.
        cena.view_settings.view_transform = "Standard"
        cena.view_settings.look = "None"
    mundo = bpy.data.worlds.new("Mundo")
    mundo.use_nodes = True
    if PINTADO:
        mundo.node_tree.nodes["Background"].inputs[0].default_value = (0.016, 0.012, 0.009, 1.0)
    else:
        mundo.node_tree.nodes["Background"].inputs[0].default_value = (0.020, 0.022, 0.026, 1.0)
    mundo.node_tree.nodes["Background"].inputs[1].default_value = 1.0
    cena.world = mundo
    if CHAPADO:
        cena.view_settings.view_transform = "Standard"
        cena.view_settings.look = "None"
        # Contorno de tinta no proprio render: o traco acompanha a silhueta e as dobras
        # internas (nasal, orbita, borda do adorno), que e o que faz a imagem ler como
        # gravura em vez de foto plastificada.
        cena.render.use_freestyle = True
        cena.render.line_thickness_mode = "ABSOLUTE"
        cena.render.line_thickness = ESPESSURA_DO_TRACO
        vista = bpy.context.view_layer
        vista.use_freestyle = True
        linhas = vista.freestyle_settings
        linhas.crease_angle = math.radians(140.0)
        if linhas.linesets:
            conjunto = linhas.linesets[0]
        else:
            conjunto = linhas.linesets.new("Tinta")
            conjunto.select_silhouette = True
        conjunto.select_silhouette = True
        conjunto.select_border = True
        conjunto.select_crease = True
        conjunto.select_edge_mark = True
        conjunto.linestyle.color = TINTA[:3]
        conjunto.linestyle.thickness = ESPESSURA_DO_TRACO
        _quantizar_cores(cena)


# ------------------------------------------------------------------ a ficha de cada lider

SILHUETAS = {
    "esguio":   {"escala": 0.96, "mandibula": 0.86, "queixo": 0.92, "ombro": 0.74},
    "marcial":  {"escala": 1.06, "mandibula": 1.14, "queixo": 1.08, "ombro": 0.86},
    "compacto": {"escala": 1.03, "mandibula": 1.04, "queixo": 0.98, "ombro": 0.82},
    "ereto":    {"escala": 1.00, "mandibula": 0.94, "queixo": 0.94, "ombro": 0.80},
    "curvado":  {"escala": 0.97, "mandibula": 0.88, "queixo": 1.06, "ombro": 0.76},
    "sereno":   {"escala": 1.03, "mandibula": 1.06, "queixo": 0.94, "ombro": 0.78},
    "robusto":  {"escala": 1.02, "mandibula": 1.10, "queixo": 1.06, "ombro": 0.84},
    "barbado":  {"escala": 1.00, "mandibula": 1.12, "queixo": 1.02, "ombro": 0.82},
}

ROUPAS = {
    "camisa": ("camisa", 0.055),
    "alta": ("alta", 0.075),
    "xale": ("xale", 0.045),
    "pelagem": ("pelagem", 0.090),
    "nenhuma": ("nenhuma", 0.030),
}


def escalar_para_metros(fator):
    for objeto in list(bpy.context.scene.objects):
        if objeto.type == "MESH":
            objeto.location = objeto.location * fator
            objeto.scale = (objeto.scale.x * fator, objeto.scale.y * fator,
                            objeto.scale.z * fator)
    bpy.context.view_layer.update()


def topo_da_cena():
    topo = -1e9
    for objeto in bpy.context.scene.objects:
        if objeto.type != "MESH":
            continue
        for canto in objeto.bound_box:
            ponto = objeto.matrix_world @ Vector(canto)
            topo = max(topo, ponto.z)
    return topo


def inventario():
    for objeto in sorted(bpy.context.scene.objects, key=lambda o: o.name):
        if objeto.type != "MESH":
            continue
        zs = [(objeto.matrix_world @ Vector(c)).z for c in objeto.bound_box]
        material = objeto.data.materials[0].name if objeto.data.materials else "-"
        print("PECA %-16s v=%-6d z=[%.3f %.3f] %s" % (objeto.name, len(objeto.data.vertices),
                                                      min(zs), max(zs), material))


def carregar_cabeca_real(material_pele):
    """Traz a cabeca de escultura de base/cabeca-base.blend para a cena, com a pele do lider."""
    global CABECA_REAL
    if not os.path.exists(ARQUIVO_CABECA):
        raise SystemExit("falta %s: rode antes ferramentas/retratos/ajustar_cabeca.py"
                         % ARQUIVO_CABECA)
    with bpy.data.libraries.load(ARQUIVO_CABECA, link=False) as (origem, destino):
        destino.objects = [nome for nome in origem.objects if nome == "CabecaBase"]
    if not destino.objects:
        raise SystemExit("CabecaBase nao esta em %s" % ARQUIVO_CABECA)
    cabeca = destino.objects[0]
    bpy.context.scene.collection.objects.link(cabeca)
    bpy.context.view_layer.update()
    if cabeca.matrix_world != Matrix.Identity(4):
        cabeca.data.transform(cabeca.matrix_world)
        cabeca.matrix_world = Matrix.Identity(4)
        bpy.context.view_layer.update()
    cabeca.data.materials.clear()
    cabeca.data.materials.append(material_pele)
    # A base de escultura tem cranio largo e mandibula estreita, o que le como boneco de vitrine.
    # Alargar o maxilar por 20 % poe o angulo da mandibula perto de 0.85 da largura zigomatica,
    # que e a proporcao humana.
    for vertice in cabeca.data.vertices:
        if vertice.co.z < 0.450:
            vertice.co.x *= 1.0 + 0.20 * suave_entre(0.450, 0.120, vertice.co.z)
    for face in cabeca.data.polygons:
        face.use_smooth = True
    CABECA_REAL = cabeca
    return cabeca


def deformar_rosto(cabeca, rosto):
    """Muda o rosto da cabeca de escultura conforme a ficha daquele lider.

    Cada feicao e um campo gaussiano em coordenada de cabeca, empurrado na direcao da normal do
    vertice: e o mesmo principio de _relevo_do_rosto, so que aplicado sobre uma malha que ja tem
    anatomia. A mascara "quanto este ponto olha para a frente" evita que o campo caia no cranio.
    """
    p = dict(PADRAO_DO_ROSTO)
    for chave, valor in rosto.items():
        if chave in p:
            p[chave] = float(valor)
    if all(abs(v - 1.0) < 1e-6 for v in p.values()):
        return cabeca
    for vertice in cabeca.data.vertices:
        x, z = vertice.co.x, vertice.co.z
        frente = max(0.0, -vertice.normal.y)
        deslocamento = 0.0
        if frente > 0.02:
            # Ponta do nariz, dorso e asas.
            deslocamento += 0.050 * (p["nariz"] - 1.0) * gauss(z, 0.385, 0.045) * gauss(x, 0.0, 0.060)
            deslocamento += 0.032 * (p["arco"] - 1.0) * gauss(z, 0.468, 0.042) * gauss(x, 0.0, 0.048)
            deslocamento += 0.016 * (p["asas"] - 1.0) * gauss(z, 0.352, 0.032) * (
                gauss(x, 0.060, 0.026) + gauss(x, -0.060, 0.026))
            # Arco superciliar.
            deslocamento += 0.022 * (p["testa"] - 1.0) * gauss(z, 0.604, 0.048) * gauss(x, 0.0, 0.155)
            # Maca do rosto.
            deslocamento += 0.024 * (p["macas"] - 1.0) * gauss(z, 0.512, 0.058) * (
                gauss(x, 0.210, 0.078) + gauss(x, -0.210, 0.078))
            # Queixo e boca.
            deslocamento += 0.026 * (p["queixo"] - 1.0) * gauss(z, 0.130, 0.048) * gauss(x, 0.0, 0.100)
            deslocamento += 0.016 * (p["labios"] - 1.0) * gauss(z, 0.222, 0.026) * gauss(x, 0.0, 0.085)
            # Orbita mais funda.
            deslocamento -= 0.018 * (p["olhos"] - 1.0) * gauss(z, 0.600, 0.050) * (
                gauss(x, 0.150, 0.072) + gauss(x, -0.150, 0.072))
            # Sulco nasogeniano e bochecha funda.
            deslocamento -= 0.012 * (p["idade"] - 1.0) * gauss(z, 0.300, 0.042) * (
                gauss(x, 0.108, 0.028) + gauss(x, -0.108, 0.028))
            deslocamento -= 0.014 * (p["idade"] - 1.0) * gauss(z, 0.408, 0.062) * (
                gauss(x, 0.228, 0.062) + gauss(x, -0.228, 0.062))
        if abs(deslocamento) > 1e-7:
            vertice.co += vertice.normal * (deslocamento * frente)
        if abs(p["mandibula"] - 1.0) > 1e-6 and 0.10 < z < 0.44:
            vertice.co.x *= 1.0 + (p["mandibula"] - 1.0) * suave_entre(0.44, 0.14, z)
    for face in cabeca.data.polygons:
        face.use_smooth = True
    bpy.context.view_layer.update()
    return cabeca


def montar_lider(ficha, amostras=96, resolucao=512, destino=None, so_inventario=False):
    limpar_cena()
    silhueta = SILHUETAS.get(ficha.get("silhueta", "ereto"), SILHUETAS["ereto"])
    cor_pele = hex_para_linear(ficha["pele"])
    cor_roupa = hex_para_linear(ficha["roupa_cor"])
    real = ficha.get("cabeca") == "real"
    # Pele de escultura nao tem poro nenhum: sem relevo mais fino e com subsurface alto ela
    # sai com cara de manequim de plastico.
    pele = criar_material("Pele", cor_pele,
                          rugosidade=0.75 if PINTADO else 0.58,
                          subsurface=0.06 if PINTADO else (0.13 if real else 0.22),
                          variacao=0.16 if real else 0.10, escala_ruido=46.0 if real else 18.0,
                          relevo=0.42 if real else 0.16, fio=1.0)
    cabelo = criar_material("Cabelo", (0.85, 0.02, 0.60, 1.0) if DIAGNOSTICO
                            else hex_para_linear(ficha["cabelo_cor"]), rugosidade=0.36,
                            sheen=0.55, variacao=0.09, escala_ruido=42.0, relevo=0.60, fio=9.0)
    roupa = criar_material("Roupa", cor_roupa, rugosidade=0.78, sheen=0.50, variacao=0.07,
                           escala_ruido=26.0, relevo=0.22, fio=1.0)
    roupa_escura = criar_material("RoupaEscura",
                                  tuple(c * 0.62 for c in cor_roupa[:3]) + (1.0,),
                                  rugosidade=0.70, sheen=0.40, variacao=0.06, escala_ruido=26.0)
    camisa = criar_material("Camisa", (0.78, 0.73, 0.62, 1.0), rugosidade=0.82, sheen=0.55,
                            variacao=0.05)
    metal = criar_material("Metal", hex_para_linear(ficha["metal"]), rugosidade=0.22,
                           metalico=1.0)
    gema = criar_material("Gema", (0.20, 0.012, 0.028, 1.0), rugosidade=0.08, metalico=0.10)

    cabeca = None
    rosto = ROSTOS.get(ficha["id"], {})
    if real:
        cabeca = carregar_cabeca_real(pele)
        if rosto:
            deformar_rosto(cabeca, rosto)
        if not SELO:
            # No selo nao existe olho desenhado: em perfil o globo ocular encosta na silhueta e
            # sai como um risco solto na frente do rosto.
            construir_olhos(cabeca, ficha, pele)
            # Sobrancelha de gente nao e da cor do cabelo branco: senao vira nuvem no rosto.
            cor_sobrancelha = tuple(c * 0.42 for c in hex_para_linear(ficha["cabelo_cor"])[:3]) + (1.0,)
            sobrancelha = criar_material("Sobrancelha", cor_sobrancelha, rugosidade=0.62,
                                         variacao=0.10, escala_ruido=60.0, relevo=0.40, fio=6.0)
            construir_sobrancelhas(cabeca, sobrancelha, altura=0.606, largura=1.05, espessura=0.85)
    else:
        cabeca = construir_cabeca(pele, escala=silhueta["escala"], mandibula=silhueta["mandibula"],
                                  queixo=silhueta["queixo"])
        construir_orelhas(cabeca, pele)
        if not SELO:
            construir_olhos(cabeca, ficha, pele)
            construir_boca(cabeca, cor_pele)
            construir_sobrancelhas(cabeca, cabelo)
        construir_pescoco(pele)
    torso = construir_torso(roupa, silhueta["ombro"])
    bpy.context.view_layer.update()
    construir_gola(roupa)
    construir_lapelas(torso, roupa_escura, camisa)
    estilo_cabelo = ficha.get("cabelo_estilo", "curto")
    global FOLGA_DE_CABELO
    FOLGA_DE_CABELO = 0.044 if estilo_cabelo not in ("calvo", "rapado") else 0.010
    if SELO:
        # No selo o cabelo nao pode avancar sobre a face: a sombra de tinta na bochecha le como
        # uma nodoa. Recua o casco de cabelo para tras da linha do olho. Na cabeca de elipsoide
        # o recuo engole o cabelo inteiro, entao ele so vale para a cabeca de escultura.
        recuo_do_cabelo = 0.08 if real else 0.0
    else:
        recuo_do_cabelo = 0.05 if ficha.get("idade_aparente", 45) > 58 else 0.0
    construir_cabelo(cabeca, cabelo, estilo_cabelo, recuo=recuo_do_cabelo)
    construir_barba(cabeca, pele if SELO else cabelo, ficha.get("barba", "nenhuma"),
                    boca_z=0.222 if real else 0.312,
                    boca_largura=0.095 if real else 0.088,
                    boca_altura=0.042 if real else 0.032)
    construir_adorno(ficha.get("adorno", ""), cabeca, metal, roupa, gema)

    if so_inventario:
        inventario()
        return None

    escalar_para_metros(ALTURA_CABECA)
    montar_luzes()
    montar_camera(topo_da_cena(), alvo_xy=(0.0, -0.040) if (PINTADO or SELO) else (0.0, 0.0))
    if PINTADO and not SELO:
        # Fundo proprio, nao o vazio: uma parede escura logo atras do busto e a luz de fundo
        # que abre o halo. Sem ela, a sombra do rosto encosta no papel do cartao e some. Nasce
        # depois da camera porque a parede nao pode entrar na conta do enquadramento.
        parede = criar_material("Fundo", (0.030, 0.023, 0.016, 1.0), rugosidade=0.95)
        bpy.ops.mesh.primitive_plane_add(size=3.2, location=(0.0, 0.55, 0.02),
                                         rotation=(math.pi / 2.0, 0.0, 0.0))
        fundo = bpy.context.object
        fundo.name = "Parede"
        fundo.data.materials.append(parede)
    configurar_render(amostras, resolucao)
    if destino is None:
        destino = os.path.join(SAIDA, "%s.png" % ficha["id"])
    os.makedirs(os.path.dirname(destino), exist_ok=True)
    bpy.context.scene.render.filepath = destino
    bpy.ops.render.render(write_still=True)
    print("RETRATO %s -> %s (%d px, %d amostras)" % (ficha["id"], destino, resolucao, amostras))
    return destino


def ler_ficha():
    with open(FICHA, "r", encoding="utf-8") as arquivo:
        return json.load(arquivo)


def argumentos():
    argv = sys.argv
    argv = argv[argv.index("--") + 1:] if "--" in argv else []
    opcoes = {"lider": None, "todos": False, "amostras": 96, "resolucao": 512,
              "inventario": False, "diag": False, "saida": None, "cabeca": None,
              "rosto": None, "registro": None, "faixas": None}
    i = 0
    while i < len(argv):
        if argv[i] == "--todos":
            opcoes["todos"] = True
        elif argv[i] == "--diag":
            opcoes["diag"] = True
        elif argv[i] == "--inventario":
            opcoes["inventario"] = True
        elif argv[i] == "--registro":
            i += 1
            opcoes["registro"] = argv[i]
        elif argv[i] == "--faixas":
            i += 1
            opcoes["faixas"] = argv[i]
        elif argv[i] == "--saida":
            i += 1
            opcoes["saida"] = argv[i]
        elif argv[i] == "--rosto":
            i += 1
            opcoes["rosto"] = argv[i]
        elif argv[i] == "--cabeca":
            i += 1
            opcoes["cabeca"] = argv[i]
        elif argv[i] == "--lider":
            i += 1
            opcoes["lider"] = argv[i]
        elif argv[i] == "--amostras":
            i += 1
            opcoes["amostras"] = int(argv[i])
        elif argv[i] == "--resolucao":
            i += 1
            opcoes["resolucao"] = int(argv[i])
        i += 1
    return opcoes


def principal():
    global DIAGNOSTICO, ROSTOS, SELO, CHAPADO, PINTADO, FAIXAS
    opcoes = argumentos()
    DIAGNOSTICO = opcoes["diag"]
    if opcoes["registro"]:
        # Um registro por vez: os tres sao excludentes, e o selo e o que esta no jogo.
        registro = opcoes["registro"].lower()
        if registro not in ("selo", "chapado", "pintado"):
            raise SystemExit("registro desconhecido: %s" % registro)
        SELO = registro == "selo"
        CHAPADO = registro == "chapado"
        PINTADO = registro == "pintado"
    if opcoes["faixas"]:
        FAIXAS = int(opcoes["faixas"])
    if opcoes["rosto"]:
        with open(opcoes["rosto"], "r", encoding="utf-8") as arquivo:
            ROSTOS = json.load(arquivo)
    ficha = {linha["id"]: linha for linha in ler_ficha()}
    if opcoes["todos"]:
        alvos = list(ficha.values())
    elif opcoes["lider"]:
        if opcoes["lider"] not in ficha:
            raise SystemExit("lider desconhecido: %s" % opcoes["lider"])
        alvos = [ficha[opcoes["lider"]]]
    else:
        raise SystemExit("use --lider <id> ou --todos")
    base = opcoes["saida"]
    # Com --todos, --saida e pasta: sem isso cada lider sobrescreve o PNG do anterior e so o
    # ultimo sobrevive.
    pasta = bool(base) and opcoes["todos"] and not base.lower().endswith(".png")
    if pasta:
        os.makedirs(base, exist_ok=True)
    for linha in alvos:
        linha = dict(linha)
        if opcoes["cabeca"] == "elipsoide":
            linha.pop("cabeca", None)
        destino = os.path.join(base, "%s.png" % linha["id"]) if pasta else base
        montar_lider(linha, amostras=opcoes["amostras"], resolucao=opcoes["resolucao"],
                     destino=destino, so_inventario=opcoes["inventario"])


principal()
