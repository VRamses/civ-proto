# Constrói o lanceiro no Blender: corpo orgânico pelo modificador Skin, elmo com aba larga, escudo
# pequeno e lança comprida em riste, no mesmo estilo soldadinho das outras peças.
# Uso: blender.exe --background --factory-startup --python lanceiro_bpy.py -- <saida.glb> <render.png>
import bpy
import bmesh
import math
import sys

argv = sys.argv
argv = argv[argv.index("--") + 1:] if "--" in argv else []
SAIDA = argv[0] if len(argv) > 0 else "C:/tmp/lanceiro.glb"
RENDER = argv[1] if len(argv) > 1 else ""
ALVO = 776

COR = {
    "pele": (0.63, 0.45, 0.33),
    "ferro": (0.46, 0.48, 0.52),
    "ferro_escuro": (0.26, 0.28, 0.31),
    "aco": (0.58, 0.60, 0.63),
    "tecido": (0.20, 0.28, 0.42),
    "tecido_claro": (0.30, 0.38, 0.52),
    "couro": (0.31, 0.21, 0.13),
    "madeira": (0.36, 0.26, 0.14),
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


# Esqueleto do corpo: pontos em Z para cima, frente em Y negativo, mesma altura do espadachim.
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
    ("cotovelo_d", 0.112, 0.010, 0.520, 0.030, 0.029),
    ("mao_d", 0.118, -0.020, 0.455, 0.023, 0.022),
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
    # Cor por altura, e a altura e o que faz o corpo ler armadura em vez de pijama: botina de
    # couro, greva de ferro ate o joelho, calca de tecido ate a cintura, cota de malha no tronco e
    # pele so no rosto e nas maos.
    x, y, z = co[0], co[1], co[2]
    if z < 0.075:
        return COR["couro"]
    if z < 0.380:
        return COR["tecido"]
    if z < 0.648:
        return COR["ferro"]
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


# A lança é o que separa esta peça das outras cinco da infantaria antiga. Ela é longa, vinte e oito
# graus acima da horizontal, apoiada no punho direito, com a ponta para cima e para a frente: o gesto
# lê como lança em riste. A primeira versão inclinava para baixo e o render mostrou a peça apoiada no
# chão como cajado, com o contraforte saindo atrás do ombro.
#
# A regra de volume da suite compara a caixa do soldado a pé com a da galera, e uma peça que carrega
# arma comprida tem a caixa dominada pela arma: a 45 graus a haste sobe e estica a altura, a 12 graus
# ela estica a fundura. Por isso o lanceiro saiu daquela comparação, igual ao piqueiro, e a regra
# segue valendo para as peças cujo volume é o do corpo.
ANGULO = math.radians(28.0)
X_LANCA = 0.125
Y_PUNHO = -0.032
Z_PUNHO = 0.451
Y_TRAS = 0.120
Y_FRENTE = -0.430
ROT_LANCA = (math.radians(90) - ANGULO, 0.0, 0.0)


def z_da_lanca(y):
    # Altura do eixo da lança para um dado Y: reta que passa no punho e sobe em direção à frente.
    return Z_PUNHO + (Y_PUNHO - y) * math.tan(ANGULO)


def construir():
    corpo()
    # Cinto e fivela: marcam a cintura que o corpo orgânico já tem.
    tronco_cone(0.088, 0.092, 0.030, 10, (0.0, 0.0, 0.398), cor="couro")
    caixa(0.030, 0.014, 0.026, (0.0, -0.078, 0.398), cor="ouro", bevel=0.004)
    # Elmo com aba larga: a aba é o que a forma velha do lanceiro já desenhava e o que separa este
    # elmo do espadachim, que usa elmo liso sem aba.
    cilindro(0.080, 0.012, 12, (0.0, 0.0, 0.674), cor="ferro")
    bpy.ops.mesh.primitive_uv_sphere_add(segments=10, ring_count=7, radius=0.058,
                                        location=(0.0, 0.0, 0.702))
    elmo = bpy.context.object
    elmo.scale = (1.0, 1.05, 0.95)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    guardar(elmo, "ferro_escuro")
    tronco_cone(0.002, 0.016, 0.034, 8, (0.0, 0.0, 0.766), cor="ouro")
    # Greva de ferro na canela e botina com bico: o corpo é tubo liso, e é a peça que dá volume.
    for lado in (-1, 1):
        x = 0.058 * lado
        tronco_cone(0.044, 0.038, 0.180, 8, (x, 0.0, 0.180), cor="ferro_escuro")
        caixa(0.070, 0.100, 0.055, (x, -0.018, 0.030), cor="couro", bevel=0.010)
        caixa(0.058, 0.048, 0.030, (x, -0.080, 0.024), cor="couro", bevel=0.008)
    # Saia da túnica curta, logo abaixo do cinto: é o que separa a cintura da calça.
    tronco_cone(0.092, 0.108, 0.095, 12, (0.0, 0.0, 0.352), cor="tecido_claro")
    # Ombreiras de placas: dão volume ao ombro que o Skin deixa fino.
    for lado in (-1, 1):
        bola(0.038, 8, 5, (0.096 * lado, 0.0, 0.614), esc=(1.15, 1.05, 0.55), cor="ferro")
    # Escudo pequeno no braço esquerdo: aro de couro, frente de madeira e umbo de aço. Menor que o
    # do espadachim porque aqui a silhueta já é ocupada pela lança, e de madeira para não sumir
    # contra o azul da túnica.
    cilindro(0.050, 0.016, 12, (-0.092, -0.078, 0.486),
             rot=(math.radians(90), 0, math.radians(25)), cor="couro")
    cilindro(0.042, 0.022, 12, (-0.092, -0.086, 0.486),
             rot=(math.radians(90), 0, math.radians(25)), cor="madeira")
    bola(0.017, 8, 5, (-0.092, -0.098, 0.486), esc=(1.0, 0.55, 1.0), cor="aco")
    # Lança: haste de madeira, ponta de aço na frente e contraforte de couro atrás.
    y_haste_tras = 0.130
    y_haste_frente = -0.352
    comprimento = (y_haste_tras - y_haste_frente) / math.cos(ANGULO)
    cilindro(0.011, comprimento, 6,
             (X_LANCA, (y_haste_tras + y_haste_frente) * 0.5,
              z_da_lanca((y_haste_tras + y_haste_frente) * 0.5)),
             rot=ROT_LANCA, cor="madeira")
    y_centro_ponta = y_haste_frente - 0.054 * math.cos(ANGULO)
    tronco_cone(0.0015, 0.022, 0.108, 6, (X_LANCA, y_centro_ponta,
                                         z_da_lanca(y_centro_ponta)),
                rot=ROT_LANCA, cor="aco")
    cilindro(0.012, 0.024, 8, (X_LANCA, Y_TRAS - 0.008, z_da_lanca(Y_TRAS - 0.008)),
             rot=ROT_LANCA, cor="couro")
    # Punho direito fechado na haste: sem ele a mão do Skin fica ao lado da madeira e a lança
    # parece pendurada no ar.
    bola(0.032, 8, 6, (X_LANCA, Y_PUNHO, Z_PUNHO), cor="pele")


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
