# Constrói o mosqueteiro no Blender: corpo orgânico pelo modificador Skin, chapéu de aba larga,
# bandoleira no peito e mosquete comprido apoiado no ombro direito, no estilo soldadinho das outras.
# Uso: blender.exe --background --factory-startup --python mosquete_bpy.py -- <saida.glb> <render.png>
import bpy
import bmesh
import math
import sys

argv = sys.argv
argv = argv[argv.index("--") + 1:] if "--" in argv else []
SAIDA = argv[0] if len(argv) > 0 else "C:/tmp/mosquete.glb"
RENDER = argv[1] if len(argv) > 1 else ""
ALVO = 776

COR = {
    "pele": (0.63, 0.45, 0.33),
    "ferro": (0.46, 0.48, 0.52),
    "ferro_escuro": (0.26, 0.28, 0.31),
    "tecido": (0.20, 0.28, 0.42),
    "tecido_claro": (0.30, 0.38, 0.52),
    "couro": (0.31, 0.21, 0.13),
    "ouro": (0.66, 0.50, 0.17),
}
pecas = []


def pintar(objeto, cor):
    me = objeto.data
    camada = me.color_attributes.new(name="Col", type='FLOAT_COLOR', domain='POINT')
    me.color_attributes.active_color = camada
    if callable(cor):
        for i, v in enumerate(me.vertices):
            rgb = cor(v.co.copy())
            camada.data[i].color = (rgb[0], rgb[1], rgb[2], 1.0)
        return camada
    rgb = COR[cor] if isinstance(cor, str) else cor
    for i in range(len(me.vertices)):
        camada.data[i].color = (rgb[0], rgb[1], rgb[2], 1.0)
    return camada


def guardar(objeto, cor, bevel=0.0, segs=2, subsurf=0, angle=35.0):
    pintar(objeto, cor)
    if bevel > 0.0:
        m = objeto.modifiers.new("bevel", 'BEVEL')
        m.width = bevel
        m.segments = segs
        m.limit_method = 'ANGLE'
        m.angle_limit = math.radians(angle)
    if subsurf > 0:
        m = objeto.modifiers.new("subsurf", 'SUBSURF')
        m.levels = subsurf
        m.render_levels = subsurf
    pecas.append(objeto)
    print('PARTE tris=%d dims=%.3f,%.3f,%.3f' % (len(objeto.data.polygons),
          objeto.dimensions[0], objeto.dimensions[1], objeto.dimensions[2]))
    return objeto


def caixa(larg, prof, alt, loc, rot=(0, 0, 0), cor="ferro", bevel=0.008, subsurf=0):
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc, rotation=rot)
    o = bpy.context.object
    o.scale = (larg, prof, alt)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return guardar(o, cor, bevel, 1, subsurf)


def tronco_cone(r_topo, r_base, alt, segs, loc, rot=(0, 0, 0), cor="pele"):
    bpy.ops.mesh.primitive_cone_add(vertices=segs, radius1=r_base, radius2=r_topo,
                                   depth=alt, location=loc, rotation=rot)
    return guardar(bpy.context.object, cor)


def cilindro(raio, prof, segs, loc, rot=(0, 0, 0), cor="ferro"):
    bpy.ops.mesh.primitive_cylinder_add(vertices=segs, radius=raio, depth=prof,
                                       location=loc, rotation=rot)
    return guardar(bpy.context.object, cor)


def bola(r, segs, aneis, loc, esc=(1, 1, 1), rot=(0, 0, 0), cor="pele"):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segs, ring_count=aneis, radius=r,
                                        location=loc, rotation=rot)
    o = bpy.context.object
    o.scale = esc
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return guardar(o, cor)


# O mosquete é o que separa esta peça das outras sete da infantaria, e é ele que estica a fundura:
# a caixa do soldado a pé tem de ficar com fundura entre 1,20 vez a do guerreiro (0,343) e o teto de
# volume de 0,0905, que com 0,300 de largura e 0,80 de altura limita em 0,382. Em riste ao lado da
# bota a peça dava 0,227, então a arma passa a atravessar o plano de trás: a coronha fica baixa e à
# frente do quadril direito, o cano sobe por fora do ombro direito e a boca sai atrás e acima do
# chapéu, de modo que a arma sai da frente do corpo. Cruzar o peito na horizontal, como o desenho
# velho do .forma, só daria fundura passando por dentro do tronco.
CORONHA = (0.120, -0.128, 0.370)
BOCA = (0.058, 0.202, 0.786)
_VETOR = (BOCA[0] - CORONHA[0], BOCA[1] - CORONHA[1], BOCA[2] - CORONHA[2])
COMPRIMENTO = math.sqrt(_VETOR[0] ** 2 + _VETOR[1] ** 2 + _VETOR[2] ** 2)
EIXO = (_VETOR[0] / COMPRIMENTO, _VETOR[1] / COMPRIMENTO, _VETOR[2] / COMPRIMENTO)
# Ângulos de Euler que levam o +Z local para o eixo da arma: primeiro gira em X, depois em Y.
_ARMA_X = math.asin(-EIXO[1])
_ARMA_Y = math.atan2(EIXO[0], EIXO[2])
ROT_ARMA = (_ARMA_X, _ARMA_Y, 0.0)
# Eixos locais da arma já girados, para pendurar fecho, cão e bandas do lado de fora do cano.
LOCAL_X = (math.cos(_ARMA_Y), 0.0, -math.sin(_ARMA_Y))
LOCAL_Y = (math.sin(_ARMA_X) * math.sin(_ARMA_Y), math.cos(_ARMA_X),
           math.sin(_ARMA_X) * math.cos(_ARMA_Y))
# O punho da arma fica onde a mão direita alcança sem abrir o braço: é essa altura que fecha a mão.
T_PUNHO = 0.100


def ponto_da_arma(t, lx=0.0, ly=0.0):
    # Ponto do eixo do mosquete: t é a distância em metros a partir do pé da coronha, positivo para
    # a boca. lx desloca no corte transversal para o lado de fora do corpo e ly para trás.
    return (CORONHA[0] + t * EIXO[0] + lx * LOCAL_X[0] + ly * LOCAL_Y[0],
            CORONHA[1] + t * EIXO[1] + lx * LOCAL_X[1] + ly * LOCAL_Y[1],
            CORONHA[2] + t * EIXO[2] + lx * LOCAL_X[2] + ly * LOCAL_Y[2])


PUNHO = ponto_da_arma(T_PUNHO)


# Esqueleto do corpo: pontos em Z para cima, frente em Y negativo, mesma altura do lanceiro.
# Cada ponto leva dois raios (x e z do corte transversal) e o modificador Skin infla a membrana
# entre eles, que é o que dá ombro e quadril arredondados em vez de caixa empilhada.
OSSOS = [
    # nome, x, y, z, raio_lateral, raio_frente
    ("quadril", 0.000, 0.000, 0.395, 0.072, 0.055),
    ("barriga", 0.000, 0.000, 0.470, 0.062, 0.047),
    ("peito", 0.000, 0.000, 0.560, 0.086, 0.058),
    ("pescoco", 0.000, 0.000, 0.638, 0.029, 0.028),
    ("cabeca", 0.000, 0.000, 0.702, 0.054, 0.052),
    ("topo", 0.000, 0.000, 0.745, 0.040, 0.038),
    ("ombro_e", -0.098, 0.000, 0.605, 0.040, 0.038),
    ("cotovelo_e", -0.112, 0.010, 0.520, 0.030, 0.029),
    ("mao_e", -0.118, -0.020, 0.455, 0.023, 0.022),
    ("ombro_d", 0.098, 0.000, 0.605, 0.040, 0.038),
    # O braço direito desce e vai à frente do quadril para fechar no punho da arma, por isso o
    # cotovelo e a mão saem do descanso e vêm do eixo do mosquete.
    ("cotovelo_d", 0.108, -0.032, 0.528, 0.030, 0.029),
    ("mao_d", PUNHO[0], PUNHO[1], PUNHO[2], 0.023, 0.022),
    ("quadril_e", -0.052, 0.000, 0.375, 0.048, 0.046),
    ("joelho_e", -0.058, 0.000, 0.230, 0.040, 0.038),
    ("tornozelo_e", -0.060, 0.000, 0.055, 0.030, 0.030),
    ("pe_e", -0.060, -0.052, 0.030, 0.030, 0.062),
    ("quadril_d", 0.052, 0.000, 0.375, 0.048, 0.046),
    ("joelho_d", 0.058, 0.000, 0.230, 0.040, 0.038),
    ("tornozelo_d", 0.060, 0.000, 0.055, 0.030, 0.030),
    ("pe_d", 0.060, -0.052, 0.030, 0.030, 0.062),
]

LIGACOES = [
    ("quadril", "barriga"), ("barriga", "peito"), ("peito", "pescoco"),
    ("pescoco", "cabeca"), ("cabeca", "topo"),
    ("peito", "ombro_e"), ("ombro_e", "cotovelo_e"), ("cotovelo_e", "mao_e"),
    ("peito", "ombro_d"), ("ombro_d", "cotovelo_d"), ("cotovelo_d", "mao_d"),
    ("quadril", "quadril_e"), ("quadril_e", "joelho_e"), ("joelho_e", "tornozelo_e"),
    ("tornozelo_e", "pe_e"),
    ("quadril", "quadril_d"), ("quadril_d", "joelho_d"), ("joelho_d", "tornozelo_d"),
    ("tornozelo_d", "pe_d"),
]


def cor_do_corpo(co):
    # Cor por altura: botina de couro, calça de tecido escuro, casaca de tecido claro no tronco e
    # nos braços, pele só no rosto. Sem cota de malha aqui: mosqueteiro é casaca, não armadura.
    z = co[2]
    if z < 0.075:
        return COR["couro"]
    if z < 0.380:
        return COR["tecido"]
    if z < 0.648:
        return COR["tecido_claro"]
    return COR["pele"]


def corpo():
    nomes = [o[0] for o in OSSOS]
    indice = {n: i for i, n in enumerate(nomes)}
    verts = [(o[1], o[2], o[3]) for o in OSSOS]
    arestas = [(indice[a], indice[b]) for a, b in LIGACOES]
    me = bpy.data.meshes.new("corpo")
    me.from_pydata(verts, arestas, [])
    me.update()
    objeto = bpy.data.objects.new("corpo", me)
    bpy.context.collection.objects.link(objeto)
    bpy.context.view_layer.objects.active = objeto
    objeto.select_set(True)
    # O modificador Skin cria a camada de raios ao entrar; marcamos a raiz no quadril para a
    # membrana crescer a partir dali e não duplicar membro.
    skin = objeto.modifiers.new("skin", 'SKIN')
    skin.use_smooth_shade = True
    camada = me.skin_vertices[0]
    for i, o in enumerate(OSSOS):
        camada.data[i].radius = (o[4], o[5])
        camada.data[i].use_root = (o[0] == "quadril")
    sub = objeto.modifiers.new("subsurf", 'SUBSURF')
    sub.levels = 1
    sub.render_levels = 1
    for m in list(objeto.modifiers):
        bpy.ops.object.modifier_apply(modifier=m.name)
    pintar(objeto, cor_do_corpo)
    pecas.append(objeto)
    print('CORPO tris=%d dims=%.3f,%.3f,%.3f' % (len(objeto.data.polygons),
          objeto.dimensions[0], objeto.dimensions[1], objeto.dimensions[2]))
    return objeto


def construir():
    corpo()
    # Cinto e fivela: marcam a cintura que o corpo orgânico já tem.
    tronco_cone(0.088, 0.092, 0.030, 10, (0.0, 0.0, 0.398), cor="couro")
    caixa(0.030, 0.014, 0.026, (0.0, -0.078, 0.398), cor="ouro", bevel=0.004)
    # Chapéu de aba larga: a aba é o que separa este chapéu do elmo do lanceiro, e a fita de ouro
    # marca a copa a distância de jogo. A aba sobe acima da sobrancelha para o rosto não sumir na
    # sombra dela.
    cilindro(0.094, 0.012, 14, (0.0, 0.004, 0.708), cor="couro")
    bola(0.060, 10, 7, (0.0, 0.004, 0.724), esc=(1.0, 1.02, 0.85), cor="couro")
    cilindro(0.062, 0.012, 12, (0.0, 0.004, 0.720), cor="ouro")
    # Greva de ferro na canela e botina com bico: o corpo é tubo liso, e é a peça que dá volume.
    for lado in (-1, 1):
        x = 0.058 * lado
        tronco_cone(0.044, 0.038, 0.180, 8, (x, 0.0, 0.180), cor="ferro_escuro")
        caixa(0.070, 0.100, 0.055, (x, -0.018, 0.030), cor="couro", bevel=0.010)
        caixa(0.058, 0.048, 0.030, (x, -0.080, 0.024), cor="couro", bevel=0.008)
    # Saia da casaca curta, logo abaixo do cinto: é o que separa a cintura da calça.
    tronco_cone(0.092, 0.108, 0.095, 12, (0.0, 0.0, 0.352), cor="tecido")
    # Ombreiras de placas: dão volume ao ombro que o Skin deixa fino, e aqui são o único metal do
    # tronco, porque o resto é casaca.
    for lado in (-1, 1):
        bola(0.038, 8, 5, (0.096 * lado, 0.0, 0.614), esc=(1.15, 1.05, 0.55), cor="ferro")
    # Bandoleira de couro atravessada no peito, do ombro esquerdo ao quadril direito, com as cargas
    # de pólvora em ouro e a cartucheira fechando a ponta de baixo. É o que lê mosqueteiro mesmo de
    # longe, junto com o chapéu.
    caixa(0.032, 0.014, 0.240, (0.0, -0.066, 0.503),
          rot=(0.0, math.radians(-37), 0.0), cor="couro", bevel=0.004)
    for s in (-0.058, -0.014, 0.030):
        bola(0.010, 8, 5, (s * -0.602, -0.074, 0.503 + s * 0.799), cor="ouro")
    caixa(0.048, 0.032, 0.046, (0.078, -0.056, 0.404), cor="couro", bevel=0.006)
    caixa(0.014, 0.014, 0.014, (0.078, -0.074, 0.404), cor="ouro", bevel=0.003)
    # Mosquete ao ombro, atravessado no plano de trás: coronha de couro baixa à frente do quadril
    # direito, chapa de ferro no pé da coronha, cano de ferro grosso o bastante para ler a 40 px,
    # braçadeiras de ouro e o fecho com o cão do lado de fora do cano, acima do punho, que é onde o
    # render enxerga o mecanismo em vez de escondê-lo atrás da mão. A culatra e o punho vão em dois
    # blocos, largura de ombreira e largura de mão, senão um bloco só vira tábua pendurada na perna.
    caixa(0.038, 0.058, 0.100, ponto_da_arma(0.055), rot=ROT_ARMA, cor="couro", bevel=0.008)
    caixa(0.028, 0.042, 0.175, ponto_da_arma(0.190), rot=ROT_ARMA, cor="couro", bevel=0.006)
    caixa(0.040, 0.064, 0.026, ponto_da_arma(-0.002), rot=ROT_ARMA, cor="ferro", bevel=0.005)
    cilindro(0.0155, 0.272, 8, ponto_da_arma(0.386), rot=ROT_ARMA, cor="ferro")
    cilindro(0.0185, 0.026, 8, ponto_da_arma(0.505), rot=ROT_ARMA, cor="ouro")
    cilindro(0.0172, 0.016, 8, ponto_da_arma(0.385), rot=ROT_ARMA, cor="ouro")
    cilindro(0.0175, 0.018, 8, ponto_da_arma(0.262), rot=ROT_ARMA, cor="ouro")
    caixa(0.011, 0.034, 0.052, ponto_da_arma(0.205, 0.014),
          rot=ROT_ARMA, cor="ferro", bevel=0.003)
    caixa(0.008, 0.012, 0.026, ponto_da_arma(0.250, 0.016),
          rot=ROT_ARMA, cor="ferro_escuro", bevel=0.003)
    # Guarda-mato em ouro embaixo do fecho e vareta de ferro sob o cano: são os dois detalhes que
    # fazem a arma ler como mosquete mesmo quando o render só pega a silhueta.
    caixa(0.008, 0.030, 0.056, ponto_da_arma(0.215, 0.0, -0.026),
          rot=ROT_ARMA, cor="ouro", bevel=0.003)
    cilindro(0.0052, 0.230, 6, ponto_da_arma(0.380, 0.0, -0.020), rot=ROT_ARMA, cor="ferro")
    # Punho direito fechado na arma: sem ele a mão do Skin fica ao lado do mosquete e a peça
    # parece carregar o fuzil no ar.
    bola(0.030, 8, 6, PUNHO, cor="pele")


def aplicar():
    for o in pecas:
        bpy.context.view_layer.objects.active = o
        for m in list(o.modifiers):
            bpy.ops.object.modifier_apply(modifier=m.name)


def juntar():
    bpy.ops.object.select_all(action='DESELECT')
    for o in pecas:
        o.select_set(True)
    bpy.context.view_layer.objects.active = pecas[0]
    bpy.ops.object.join()
    return bpy.context.view_layer.objects.active


def cortar(objeto, alvo):
    # O DECIMATE não entrega número redondo: cada razão corta uma quantidade diferente. A busca
    # binária na razão, recriando a malha original a cada tentativa, acha a razão que cai no alvo
    # exato de 776 e não acumula dano de um corte sobre o outro.
    original = objeto.data.copy()
    total = len(original.polygons)
    print("BASE:", total)
    baixo, alto = 0.02, 1.0
    for tentativa in range(20):
        meio = (baixo + alto) * 0.5
        objeto.data = original.copy()
        me = objeto.data
        mod = objeto.modifiers.new("corte", 'DECIMATE')
        mod.decimate_type = 'COLLAPSE'
        mod.ratio = meio
        bpy.context.view_layer.objects.active = objeto
        bpy.ops.object.modifier_apply(modifier=mod.name)
        bm = bmesh.new()
        bm.from_mesh(me)
        bmesh.ops.triangulate(bm, faces=bm.faces[:], quad_method='SHORT_EDGE')
        bm.to_mesh(me)
        bm.free()
        me.update()
        n = len(me.polygons)
        print("corte %d razao %.5f: %d triangulos" % (tentativa + 1, meio, n))
        if n == alvo:
            print("ALVO", alvo, "na razao", round(meio, 5))
            return
        if n > alvo:
            alto = meio
        else:
            baixo = meio
    print("AVISO: nao achei exatamente %d" % alvo)


def material_para_render(objeto):
    mat = bpy.data.materials.new("cor_vertice")
    mat.use_nodes = True
    nos = mat.node_tree.nodes
    elos = mat.node_tree.links
    for n in list(nos):
        nos.remove(n)
    saida = nos.new("ShaderNodeOutputMaterial")
    bsdf = nos.new("ShaderNodeBsdfPrincipled")
    cor = nos.new("ShaderNodeVertexColor")
    cor.layer_name = objeto.data.color_attributes[0].name
    elos.new(cor.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = 0.55
    elos.new(bsdf.outputs["BSDF"], saida.inputs["Surface"])
    objeto.data.materials.append(mat)


def render(caminho):
    cena = bpy.context.scene
    cena.render.engine = 'BLENDER_EEVEE_NEXT'
    # Standard em vez do AgX padrao: o AgX lava a cor quando o sol bate forte e a paleta pintada
    # deixa de ser comparavel com o que o jogo mostra. Exposure em zero para medir a cor crua.
    cena.view_settings.view_transform = 'Standard'
    cena.view_settings.look = 'None'
    cena.view_settings.exposure = 0.0
    cena.render.resolution_x = 900
    cena.render.resolution_y = 1100
    mundo = bpy.data.worlds.new("mundo")
    cena.world = mundo
    mundo.use_nodes = True
    fundo = mundo.node_tree.nodes["Background"]
    fundo.inputs[0].default_value = (0.16, 0.18, 0.15, 1.0)
    fundo.inputs[1].default_value = 0.55
    bpy.ops.object.camera_add(location=(1.55, -1.85, 1.20))
    cam = bpy.context.object
    cam.data.type = 'ORTHO'
    cam.data.ortho_scale = 0.95
    alvo = bpy.data.objects.new("alvo", None)
    bpy.context.collection.objects.link(alvo)
    alvo.location = (0.0, 0.0, 0.42)
    t = cam.constraints.new('TRACK_TO')
    t.target = alvo
    t.track_axis = 'TRACK_NEGATIVE_Z'
    t.up_axis = 'UP_Y'
    cena.camera = cam
    bpy.ops.object.light_add(type='SUN', location=(1.1, -1.5, 2.2))
    sol = bpy.context.object
    sol.data.energy = 1.15
    sol.data.angle = math.radians(12)
    sol.rotation_euler = (math.radians(46), math.radians(4), math.radians(40))
    bpy.ops.object.light_add(type='SUN', location=(-1.2, -0.8, 1.0))
    preenche = bpy.context.object
    preenche.data.energy = 0.42
    preenche.rotation_euler = (math.radians(70), 0, math.radians(-60))
    cena.render.filepath = caminho
    bpy.ops.render.render(write_still=True)


def principal():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    construir()
    aplicar()
    objeto = juntar()
    objeto.name = "forma_mesh"
    # O join herda a origem da primeira peça, então assar a transformação garante a base da peça
    # em y=0 no arquivo exportado.
    bpy.ops.object.select_all(action='DESELECT')
    objeto.select_set(True)
    bpy.context.view_layer.objects.active = objeto
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    me = objeto.data

    objeto.data.color_attributes.active_color = me.color_attributes[0]
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.triangulate(bm, faces=bm.faces[:], quad_method='SHORT_EDGE')
    bm.to_mesh(me)
    bm.free()
    me.update()
    cortar(objeto, ALVO)
    me = objeto.data
    bpy.ops.object.select_all(action='DESELECT')
    objeto.select_set(True)
    bpy.context.view_layer.objects.active = objeto
    bpy.ops.object.shade_smooth()
    try:
        bpy.ops.object.shade_auto_smooth(angle=math.radians(40))
    except Exception as e:
        print("auto smooth falhou:", e)
    # Base exatamente em zero, depois do corte: o DECIMATE move vertices, e nivelar antes dele
    # deixava a peca flutuando acima do chao.
    menor = min(v.co.z for v in me.vertices)
    for v in me.vertices:
        v.co.z -= menor
    me.update()
    material_para_render(objeto)
    triangulos = len(me.polygons)
    print("TRIANGULOS:", triangulos)
    print("VERTICES:", len(me.vertices))
    print("DIMENSOES: %.3f %.3f %.3f" % (objeto.dimensions[0], objeto.dimensions[1],
                                         objeto.dimensions[2]))
    print("BASE Z: %.3f" % min(v.co.z for v in me.vertices))
    if RENDER:
        render(RENDER)
    bpy.ops.object.select_all(action='DESELECT')
    objeto.select_set(True)
    bpy.context.view_layer.objects.active = objeto
    bpy.ops.export_scene.gltf(filepath=SAIDA, export_format='GLB', use_selection=True,
                              export_apply=True, export_materials='NONE',
                              export_vertex_color='ACTIVE', export_yup=True)
    print("OK", SAIDA)


principal()
