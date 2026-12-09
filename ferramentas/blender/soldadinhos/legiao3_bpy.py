# Constrói o legionário no Blender e exporta GLB com cor por vértice, sem material.
# Uso: blender.exe --background --factory-startup --python legiao2_bpy.py -- <saida.glb> <render.png>
import bpy
import bmesh
import math
import sys

argv = sys.argv
argv = argv[argv.index("--") + 1:] if "--" in argv else []
SAIDA = argv[0] if len(argv) > 0 else "C:/tmp/legiao.glb"
TETO = 800
RENDER = argv[1] if len(argv) > 1 else ""

COR = {
    "pele": (0.63, 0.45, 0.33),
    "ferro": (0.46, 0.48, 0.52),
    "ferro_escuro": (0.26, 0.28, 0.31),
    "tecido": (0.42, 0.11, 0.10),
    "couro": (0.31, 0.21, 0.13),
    "madeira": (0.36, 0.26, 0.14),
    "ouro": (0.66, 0.50, 0.17),
}
pecas = []


def pintar(objeto, cor):
    me = objeto.data
    camada = me.color_attributes.new(name="Col", type='FLOAT_COLOR', domain='POINT')
    me.color_attributes.active_color = camada
    rgb = COR[cor] if isinstance(cor, str) else cor
    for i in range(len(me.vertices)):
        camada.data[i].color = (rgb[0], rgb[1], rgb[2], 1.0)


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
    import sys as _s
    print('PARTE linha=%d tris=%d dims=%.3f,%.3f,%.3f' % (_s._getframe(1).f_lineno,
          len(objeto.data.polygons), objeto.dimensions[0], objeto.dimensions[1], objeto.dimensions[2]))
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


def bola(r, segs, aneis, loc, esc=(1, 1, 1), rot=(0, 0, 0), cor="pele"):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segs, ring_count=aneis, radius=r,
                                        location=loc, rotation=rot)
    o = bpy.context.object
    o.scale = esc
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return guardar(o, cor)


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


def construir():
    # pernas: coxa e canela num cone só, botina de couro, joelho discreto
    for lado in (-1, 1):
        x = 0.050 * lado
        tronco_cone(0.038, 0.030, 0.295, 8, (x, 0.0, 0.148), cor="couro")
        caixa(0.055, 0.085, 0.045, (x, -0.012, 0.022), cor="couro", bevel=0.006)
    # túnica em sino com bainha mais larga
    tronco_cone(0.082, 0.106, 0.150, 10, (0.0, 0.0, 0.372), cor="tecido")
    # cinto de couro com fivela
    tronco_cone(0.084, 0.084, 0.032, 10, (0.0, 0.0, 0.452), cor="couro")
    caixa(0.030, 0.014, 0.026, (0.0, -0.080, 0.452), cor="ouro", bevel=0.0)
    # tronco: lorica segmentata, caixa arredondada e mais estreita na cintura
    caixa(0.150, 0.100, 0.190, (0.0, 0.0, 0.548), cor="ferro", bevel=0.020, subsurf=0)
    for z in (0.512, 0.584):
        caixa(0.156, 0.106, 0.008, (0.0, 0.0, z), cor="ferro_escuro", bevel=0.0)
    # ombreiras
    for lado in (-1, 1):
        bola(0.042, 6, 4, (0.076 * lado, 0.0, 0.612), esc=(1.0, 0.9, 0.75), cor="ferro")
    # braço esquerdo: desce colado ao corpo e a mão segura a alça do escudo
    tronco_cone(0.028, 0.026, 0.150, 8, (-0.100, 0.0, 0.540),
                rot=(0, math.radians(-6), 0), cor="pele")
    tronco_cone(0.026, 0.024, 0.135, 8, (-0.104, -0.040, 0.436),
                rot=(math.radians(18), 0, 0), cor="pele")
    bola(0.022, 5, 3, (-0.104, -0.068, 0.374), cor="pele")
    # braço direito: para a frente, mão fechada no centro do pilo
    tronco_cone(0.028, 0.026, 0.150, 8, (0.100, 0.0, 0.540),
                rot=(0, math.radians(6), 0), cor="pele")
    tronco_cone(0.026, 0.024, 0.145, 8, (0.108, -0.062, 0.442),
                rot=(math.radians(58), 0, math.radians(4)), cor="pele")
    bola(0.022, 5, 3, (0.108, -0.116, 0.404), cor="pele")
    # pescoço, cabeça, capacete, crista em arco e protetor de nuca
    tronco_cone(0.028, 0.032, 0.048, 10, (0.0, 0.0, 0.655), cor="pele")
    bola(0.055, 8, 5, (0.0, -0.006, 0.712), esc=(0.94, 1.0, 1.06), cor="pele")
    bola(0.061, 8, 5, (0.0, 0.002, 0.730), esc=(1.02, 1.03, 0.74), cor="ferro")
    caixa(0.028, 0.024, 0.030, (0.0, -0.058, 0.742), cor="ferro", bevel=0.004)
    caixa(0.150, 0.052, 0.016, (0.0, 0.030, 0.706), rot=(math.radians(14), 0, 0),
          cor="ferro_escuro", bevel=0.005)
    # crista: cinco lâminas em arco, de orelha a orelha
    for i, ang in enumerate((-40, -20, 0, 20, 40)):
        rad = math.radians(ang)
        caixa(0.020, 0.058, 0.052, (0.062 * math.sin(rad), 0.004, 0.774 + 0.016 * math.cos(rad)),
              rot=(0, rad, 0), cor="tecido", bevel=0.008)
    # escudo curvo: caixa achatada, bisel generoso e curvatura por deformação
    escudo = caixa(0.152, 0.024, 0.288, (-0.096, -0.086, 0.432), cor="tecido", bevel=0.012, subsurf=0)
    m = escudo.modifiers.new("curve", 'SIMPLE_DEFORM')
    m.deform_method = 'BEND'
    m.deform_axis = 'Z'
    m.angle = math.radians(-40)
    caixa(0.126, 0.014, 0.012, (-0.096, -0.100, 0.566), cor="ouro", bevel=0.0)
    caixa(0.126, 0.014, 0.012, (-0.096, -0.100, 0.298), cor="ouro", bevel=0.0)
    bola(0.021, 6, 4, (-0.096, -0.106, 0.432), esc=(1.0, 0.85, 1.0), cor="ouro")
    # pilo em pe, na frente do braco direito: a haste deitada atravessava o corpo e o bico
    # aparecia encostado no chao, que lia como erro de montagem (captura de 09/12/2026)
    tronco_cone(0.007, 0.007, 0.380, 6, (0.108, -0.104, 0.410), cor="madeira")
    tronco_cone(0.011, 0.0015, 0.100, 6, (0.108, -0.104, 0.650), cor="ferro")


def material_para_render(objeto):
    mat = bpy.data.materials.new("cor_vertice")
    mat.use_nodes = True
    nós = mat.node_tree.nodes
    elos = mat.node_tree.links
    for n in list(nós):
        nós.remove(n)
    saida = nós.new("ShaderNodeOutputMaterial")
    bsdf = nós.new("ShaderNodeBsdfPrincipled")
    cor = nós.new("ShaderNodeVertexColor")
    cor.layer_name = objeto.data.color_attributes[0].name
    elos.new(cor.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = 0.55
    elos.new(bsdf.outputs["BSDF"], saida.inputs["Surface"])
    objeto.data.materials.append(mat)


def render(caminho):
    cena = bpy.context.scene
    cena.render.engine = 'BLENDER_EEVEE_NEXT'
    cena.render.resolution_x = 900
    cena.render.resolution_y = 1100
    mundo = bpy.data.worlds.new("mundo")
    cena.world = mundo
    mundo.use_nodes = True
    fundo = mundo.node_tree.nodes["Background"]
    fundo.inputs[0].default_value = (0.55, 0.60, 0.48, 1.0)
    fundo.inputs[1].default_value = 0.9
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
    sol.data.energy = 3.2
    sol.data.angle = math.radians(12)
    sol.rotation_euler = (math.radians(46), math.radians(4), math.radians(40))
    bpy.ops.object.light_add(type='SUN', location=(-1.2, -0.8, 1.0))
    preenche = bpy.context.object
    preenche.data.energy = 1.1
    preenche.rotation_euler = (math.radians(70), 0, math.radians(-60))
    cena.render.filepath = caminho
    bpy.ops.render.render(write_still=True)


def principal():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    construir()
    aplicar()
    objeto = juntar()
    # O nome do no tem de ser o mesmo das pecas de forma: a suite exige um no de desenho so,
    # com o mesmo nome nas 28 pecas, para o carregador nao depender de nome por peca.
    objeto.name = "forma_mesh"
    me = objeto.data
    objeto.data.color_attributes.active_color = me.color_attributes[0]
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.triangulate(bm, faces=bm.faces[:], quad_method='SHORT_EDGE')
    bm.to_mesh(me)
    bm.free()
    me.update()
    # Orcamento: a peca tem de caber no teto do jogo, entao o corte e feito aqui e medido,
    # ate o numero de triangulos passar. Cada volta mede de novo em vez de confiar na conta.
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
    material_para_render(objeto)
    triangulos = len(me.polygons)
    dimensoes = objeto.dimensions
    print("TRIANGULOS:", triangulos)
    print("VERTICES:", len(me.vertices))
    print("DIMENSOES: %.3f %.3f %.3f" % (dimensoes.x, dimensoes.y, dimensoes.z))
    if RENDER:
        render(RENDER)
    # A camera e a luz do render são adicionadas depois e roubam a seleção: sem reselecionar
    # aqui o export com use_selection sai vazio (GLB de 132 bytes, medido em 09/12/2026).
    bpy.ops.object.select_all(action='DESELECT')
    objeto.select_set(True)
    bpy.context.view_layer.objects.active = objeto
    bpy.ops.export_scene.gltf(filepath=SAIDA, export_format='GLB', use_selection=True,
                              export_apply=True, export_materials='NONE',
                              export_vertex_color='ACTIVE', export_yup=True)
    print("OK", SAIDA)


principal()
