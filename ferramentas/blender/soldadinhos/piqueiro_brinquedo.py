# Constrói o piqueiro no Blender, no mesmo estilo soldadinho do fundibulário: corpo de brinquedo,
# elmo de aço e pica segurada nas duas mãos, apontada para a frente e para baixo. Uso:
#   blender.exe --background --factory-startup --python piqueiro_brinquedo.py -- <saida.glb> <render.png>
import bpy
import bmesh
import math
import sys

argv = sys.argv
argv = argv[argv.index("--") + 1:] if "--" in argv else []
SAIDA = argv[0] if len(argv) > 0 else "C:/tmp/fundibulario.glb"
RENDER = argv[1] if len(argv) > 1 else ""
TETO = 800

# Paleta pensada para o mapa, não para o render: o que separa a peça a distância de jogo é a
# diferença entre as partes. Linho claro contra couro escuro dá quase quatro vezes de luminância, e
# o cabelo escuro fecha a cabeça sem elmo. Medido na primeira versão do batedor: partes a 28% uma da
# outra desaparecem no mapa depois que _pintar() leva a média da peça para a tinta da classe.
COR = {
    "pele": (0.92, 0.74, 0.56),
    "terracota": (0.78, 0.32, 0.15),
    "terracota_clara": (0.90, 0.44, 0.22),
    "calca": (0.62, 0.55, 0.42),
    "couro": (0.42, 0.28, 0.16),
    "couro_escuro": (0.20, 0.14, 0.10),
    "acento": (0.95, 0.78, 0.24),
    "pedra": (0.74, 0.72, 0.66),
    "corda": (0.90, 0.84, 0.62),
    "aco": (0.62, 0.65, 0.68),
    "ferro": (0.45, 0.47, 0.50),
    "sombra": (0.06, 0.05, 0.045),
}
pecas = []


def pintar(objeto, cor):
    me = objeto.data
    camada = me.color_attributes.new(name="Col", type='FLOAT_COLOR', domain='POINT')
    me.color_attributes.active_color = camada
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


def caixa(larg, prof, alt, loc, rot=(0, 0, 0), cor="couro", bevel=0.010, subsurf=0):
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc, rotation=rot)
    o = bpy.context.object
    o.scale = (larg, prof, alt)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return guardar(o, cor, bevel, 2, subsurf)


def cone(r_topo, r_base, alt, segs, loc, estica=(1, 1, 1), cor="pele", rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cone_add(vertices=segs, radius1=r_base, radius2=r_topo,
                                   depth=alt, location=loc, rotation=rot)
    o = bpy.context.object
    o.scale = estica
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return guardar(o, cor)


def cilindro(raio, comp, segs, loc, rot=(0, 0, 0), cor="couro", estica=(1, 1, 1)):
    bpy.ops.mesh.primitive_cylinder_add(vertices=segs, radius=raio, depth=comp,
                                        location=loc, rotation=rot)
    o = bpy.context.object
    o.scale = estica
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return guardar(o, cor)


def bola(r, segs, aneis, loc, esc=(1, 1, 1), rot=(0, 0, 0), cor="pele"):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segs, ring_count=aneis, radius=r,
                                         location=loc, rotation=rot)
    o = bpy.context.object
    o.scale = esc
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return guardar(o, cor)


# Regra do brinquedo: blocos grossos, cor chapada por parte e nada de detalhe que suma a 40 px. O
# piqueiro e o fundibulario com o corpo igual, elmo de aco no lugar da boina e a pica nas duas maos.
def altura_da_pica(t):
    # Haste apontada para a frente e para baixo, doze graus abaixo da horizontal, passando no plano do
    # meio do corpo. A pica deitada e o que separa esta peca das outras cinco da infantaria antiga: a
    # fundura passa de 0,5 contra 0,33 do fundibulario.
    return (0.0, -0.170 - 0.978 * t, 0.440 - 0.208 * t)


def braco_ate(lado, mao):
    # Braco em dois segmentos com cotovelo para fora e para cima: um cilindro so, do ombro a mao,
    # vira cano e foi o que o primeiro render mostrou. O ombro e o mesmo das outras pecas.
    ombro = (0.082 * lado, -0.004, 0.505)
    cotovelo = ((ombro[0] + mao[0]) * 0.5 + 0.018 * lado,
                (ombro[1] + mao[1]) * 0.5 + 0.008,
                (ombro[2] + mao[2]) * 0.5 + 0.026)
    for (a, b, raio) in ((ombro, cotovelo, 0.030), (cotovelo, mao, 0.027)):
        dy = b[1] - a[1]
        dz = b[2] - a[2]
        comp = math.sqrt((b[0] - a[0]) ** 2 + dy * dy + dz * dz)
        centro = ((a[0] + b[0]) * 0.5, (a[1] + b[1]) * 0.5, (a[2] + b[2]) * 0.5)
        cilindro(raio, comp, 8, centro, rot=(math.atan2(-dy, dz), 0, 0), cor="pele")


def construir():
    for lado in (-1, 1):
        x = 0.062 * lado
        caixa(0.086, 0.122, 0.078, (x, -0.014, 0.039), cor="couro_escuro", bevel=0.012)
        caixa(0.072, 0.022, 0.014, (x, -0.058, 0.070), cor="couro", bevel=0.004)
        cone(0.038, 0.042, 0.262, 10, (x, 0.0, 0.201), cor="calca")
    cone(0.102, 0.112, 0.080, 12, (0.0, 0.0, 0.360), estica=(1.0, 0.90, 1.0), cor="terracota")
    cone(0.104, 0.106, 0.032, 12, (0.0, 0.0, 0.414), estica=(1.0, 0.90, 1.0), cor="couro_escuro")
    caixa(0.034, 0.018, 0.024, (0.0, -0.094, 0.414), cor="acento", bevel=0.005)
    cone(0.090, 0.102, 0.135, 12, (0.0, 0.0, 0.498), estica=(1.0, 0.90, 1.0), cor="terracota")
    for lado in (-1, 1):
        cone(0.036, 0.052, 0.084, 10, (0.082 * lado, 0.0, 0.522),
             estica=(1.0, 0.94, 1.0), cor="terracota_clara")
    # As duas maos na haste, a direita perto do corpo e a esquerda a frente: e o que faz a peca ler
    # como quem empunha a pica, e nao como quem passeia com ela.
    atras = altura_da_pica(-0.055)
    frente = altura_da_pica(0.030)
    # Punho encostado na haste, e nao ao lado dela: a 3 mm de folga o render mostra a haste passando
    # por baixo da mao, como se a peca estivesse pendurada no ar.
    punho_direito = (0.038, atras[1], atras[2])
    punho_esquerdo = (-0.038, frente[1], frente[2])
    braco_ate(1, punho_direito)
    braco_ate(-1, punho_esquerdo)
    for mao in (punho_direito, punho_esquerdo):
        bola(0.035, 8, 6, mao, cor="pele")
    # Bolota de ombro para tapar a junta: o cilindro do braco sai inclinado para a frente e o corte
    # da ponta aparece ao lado da manga.
    for lado in (-1, 1):
        bola(0.036, 8, 6, (0.082 * lado, -0.002, 0.505), esc=(1.0, 1.0, 0.90), cor="terracota_clara")
    # Cabeca, elmo de aco e crista no alto. O elmo e liso de proposito: acima de 0,86 da altura a
    # cor vira a cor do dono, entao o que identifica a peca de longe e a silhueta.
    cilindro(0.042, 0.042, 10, (0.0, 0.0, 0.572), cor="pele")
    bola(0.070, 10, 6, (0.0, 0.002, 0.664), esc=(1.0, 0.96, 1.0), cor="pele")
    bola(0.074, 10, 6, (0.0, 0.004, 0.700), esc=(1.0, 1.0, 0.72), cor="aco")
    # Pinaculo no alto do elmo em vez da crista em quilha: a quilha virava uma nadadeira no render e
    # nao aparece a 40 px. O pinaculo tambem da folga de altura, que sem ele ficava em 0,757.
    cone(0.002, 0.017, 0.042, 8, (0.0, 0.002, 0.758), cor="ferro")
    for lado in (-1, 1):
        bola(0.012, 8, 5, (0.027 * lado, -0.062, 0.672), esc=(1.0, 0.6, 1.0), cor="sombra")
    # Haste de madeira, ponta de ferro na frente e contraforte de couro atras.
    cilindro(0.011, 0.480, 6, (0.0, -0.170, 0.440), rot=(math.radians(102.0), 0, 0), cor="couro")
    ponta = altura_da_pica(0.240)
    cone(0.002, 0.015, 0.066, 6, (ponta[0], ponta[1] - 0.032, ponta[2] - 0.007),
         rot=(math.radians(102.0), 0, 0), cor="ferro")
    rabo = altura_da_pica(-0.240)
    cone(0.012, 0.003, 0.028, 6, (rabo[0], rabo[1] + 0.014, rabo[2] + 0.003),
         rot=(math.radians(102.0), 0, 0), cor="ferro")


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
    # O join herda a origem da primeira peca criada (a bota), entao o no do GLB sai com translacao e
    # a base do AABB no arquivo fica 0,039 acima do chao. Assar a transformacao no dado resolve na
    # origem: o teste _conferir_arquivo() cobra a base do arquivo em y=0.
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
    # Base exatamente em zero, depois do corte, que move vértices.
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
