# Constrói o batedor no Blender: mesmo corpo orgânico do espadachim, com capuz, capa e dardo.
# Uso: blender.exe --background --factory-startup --python batedor_bpy.py -- <saida.glb> <render.png>
import bpy
import bmesh
import math
import sys

argv = sys.argv
argv = argv[argv.index("--") + 1:] if "--" in argv else []
SAIDA = argv[0] if len(argv) > 0 else "C:/tmp/batedor.glb"
RENDER = argv[1] if len(argv) > 1 else ""
TETO = 800

COR = {
    "pele": (0.72, 0.54, 0.40),
    "ferro": (0.46, 0.48, 0.52),
    "ferro_escuro": (0.26, 0.28, 0.31),
    "aco": (0.58, 0.60, 0.63),
    "tecido": (0.20, 0.28, 0.42),
    "tecido_claro": (0.30, 0.38, 0.52),
    "couro": (0.37, 0.25, 0.15),
    "madeira": (0.36, 0.26, 0.14),
    "ouro": (0.66, 0.50, 0.17),
    "pano": (0.27, 0.35, 0.23),
    "pano_escuro": (0.085, 0.125, 0.075),
    "couro_claro": (0.52, 0.38, 0.24),
    "sombra": (0.07, 0.07, 0.06),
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


# Esqueleto do corpo: pontos em Z para cima, frente em Y negativo, altura total 0,80. Cada ponto
# leva dois raios (x e z do corte transversal) e o modificador Skin infla uma membrana entre eles,
# que é o que dá ombro e quadril arredondados em vez de caixa empilhada.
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
    # Cor por altura, nos aneis do modificador Skin: botina de couro, calca de pano ate a cintura,
    # gibao de couro no tronco e pele so no rosto e nas maos. Nada de ferro, que e do espadachim.
    z = co[2]
    if z < 0.070:
        return COR["couro"]
    if z < 0.340:
        return COR["pano"]
    if z < 0.630:
        return COR["couro"]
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
    caixa(0.026, 0.014, 0.022, (0.0, -0.078, 0.398), cor="ferro_escuro", bevel=0.004)
    # Capuz de pano em vez de elmo: o batedor não usa ferro na cabeça. A esfera fica recuada em Y
    # para o rosto aparecer na frente, e a ponta do capuz cai para trás, que é o que dá a silhueta.
    bpy.ops.mesh.primitive_uv_sphere_add(segments=10, ring_count=7, radius=0.060,
                                        location=(0.0, 0.024, 0.714))
    capuz = bpy.context.object
    capuz.scale = (1.02, 1.12, 1.02)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    guardar(capuz, "pano_escuro")
    bola(0.028, 8, 5, (0.0, 0.086, 0.678), esc=(0.85, 1.35, 1.0), cor="pano_escuro")
    # Rosto: pele aparece sob o capuz, e sem ele a cabeça vira um capacete de pano sem rosto.
    bola(0.031, 12, 8, (0.0, -0.044, 0.702), esc=(1.05, 0.55, 1.15), cor="sombra")
    # Gola fina do capuz, só o bastante para ligar o pano ao ombro. O aro de cima tem de ficar
    # DENTRO da esfera do capuz: na altura z=0,665 a esfera (centro 0,714, semi-eixo 0,0672) tem
    # raio horizontal 0,042, e o aro de 0,050 atravessava o pano e aparecia como uma aba dura em
    # volta da cabeça. Com 0,038 o aro some dentro do capuz e a gola lê como pano que continua.
    tronco_cone(0.038, 0.074, 0.026, 10, (0.0, 0.020, 0.652), cor="pano_escuro")
    # Botina de couro e canela enrolada em tira de pano: sem greva, porque greva é armadura.
    for lado in (-1, 1):
        x = 0.058 * lado
        caixa(0.070, 0.100, 0.055, (x, -0.018, 0.030), cor="couro", bevel=0.010)
        caixa(0.058, 0.048, 0.030, (x, -0.080, 0.024), cor="couro", bevel=0.008)
        tronco_cone(0.042, 0.036, 0.120, 8, (x, 0.0, 0.120), cor="pano")
        tronco_cone(0.040, 0.042, 0.022, 8, (x, 0.0, 0.186), cor="couro")
    # Capa presa no ombro, aberta na frente: duas folhas de pano que caem até a canela e são o que
    # muda a silhueta a distância de jogo.
    bpy.ops.mesh.primitive_cone_add(vertices=12, radius1=0.152, radius2=0.086, depth=0.410,
                                   location=(0.0, 0.078, 0.400))
    capa = bpy.context.object
    capa.scale = (0.92, 0.62, 1.0)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    guardar(capa, "pano_escuro")
    # Presilha de couro no ombro, que é o que explica a capa presa no corpo.
    caixa(0.150, 0.028, 0.024, (0.0, 0.020, 0.612), cor="couro", bevel=0.006)
    caixa(0.032, 0.020, 0.300, (0.0, -0.052, 0.520), rot=(0, math.radians(24), 0),
          cor="couro", bevel=0.005)
    # Bolsa de couro no quadril esquerdo: o batedor carrega o que precisa e nada mais.
    caixa(0.052, 0.044, 0.070, (-0.086, 0.014, 0.372), rot=(0, 0, math.radians(8)),
          cor="couro", bevel=0.008)
    # Dardo na mão direita: haste de madeira inclinada e ponta de ferro, mais alto que o capuz.
    caixa(0.014, 0.014, 0.450, (0.124, -0.020, 0.535),
          rot=(math.radians(3), 0, math.radians(2)), cor="madeira", bevel=0.004)
    bpy.ops.mesh.primitive_cone_add(vertices=8, radius1=0.014, radius2=0.0, depth=0.055,
                                   location=(0.131, -0.032, 0.780),
                                   rotation=(math.radians(3), 0, math.radians(2)))
    guardar(bpy.context.object, "ferro")
    # Duas voltas de corda no punho do dardo, que é o que segura a peça na mão.
    for altura in (0.470, 0.492):
        tronco_cone(0.013, 0.013, 0.010, 6, (0.122, -0.016, altura), cor="couro")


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
    me = objeto.data

    objeto.data.color_attributes.active_color = me.color_attributes[0]
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.triangulate(bm, faces=bm.faces[:], quad_method='SHORT_EDGE')
    bm.to_mesh(me)
    bm.free()
    me.update()
    tentativas = 0
    while len(me.polygons) > TETO and tentativas < 6:
        razao = min(0.97, (TETO - 24) / float(len(me.polygons)))
        mod = objeto.modifiers.new("corte", 'DECIMATE')
        mod.decimate_type = 'COLLAPSE'
        mod.ratio = razao
        bpy.context.view_layer.objects.active = objeto
        bpy.ops.object.modifier_apply(modifier=mod.name)
        bm = bmesh.new()
        bm.from_mesh(me)
        bmesh.ops.triangulate(bm, faces=bm.faces[:], quad_method='SHORT_EDGE')
        bm.to_mesh(me)
        bm.free()
        me.update()
        tentativas += 1
        print("corte %d: %d triangulos" % (tentativas, len(me.polygons)))
    bpy.ops.object.select_all(action='DESELECT')
    objeto.select_set(True)
    bpy.context.view_layer.objects.active = objeto
    bpy.ops.object.shade_smooth()
    try:
        bpy.ops.object.shade_auto_smooth(angle=math.radians(40))
    except Exception as e:
        print("auto smooth falhou:", e)
    # Base exatamente em zero, depois do corte: o DECIMATE move vertices, e nivelar antes dele
    # deixava a peca flutuando 0,0045 acima do chao.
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
