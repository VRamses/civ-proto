import bpy, bmesh, math, sys
from mathutils import Matrix, Vector, Euler

# Mosqueteiro de brinquedo, reconstrucao 2, seguindo regra-de-construcao.md.
# Sem SUBSURF, sem SKIN e sem DECIMATE: a peca nasce em 776 triangulos.
# Correcao desta versao: a arma fica a frente do tronco e as duas maos fecham nela,
# porque os bracos sao posicionados por ombro e mao, nao por angulo chutado.

PALETA = {
    "pele": (0.63, 0.45, 0.33),
    "ferro": (0.46, 0.48, 0.52),
    "ferro_escuro": (0.26, 0.28, 0.31),
    "tecido": (0.20, 0.28, 0.42),
    "tecido_claro": (0.30, 0.38, 0.52),
    "couro": (0.31, 0.21, 0.13),
    "ouro": (0.66, 0.50, 0.17),
    "vermelho": (0.52, 0.13, 0.12),
    "branco": (0.80, 0.78, 0.72),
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
    # a paleta esta em sRGB e o atributo de cor do Blender guarda linear: 0,20 linear
    # rende 0,48 em tela, que era o motivo de a peca sair lavada
    r, g, b = [c ** 2.2 for c in PALETA[cor]]
    for i in range(len(me.vertices)):
        ca.data[i].color = (r, g, b, 1.0)
    PARTES.append(ob)
    return ob


def caixa(nome, larg, prof, alt, loc, rot=(0.0, 0.0, 0.0), cor="ferro"):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bm.transform(Matrix.Translation(Vector(loc)) @ Euler(rot, 'XYZ').to_matrix().to_4x4()
                 @ Matrix.Diagonal(Vector((larg, prof, alt, 1.0))))
    bm.normal_update()
    return _novo(nome, bm, cor)


def conico(nome, r_base, r_topo, alt, loc, rot=(0.0, 0.0, 0.0), cor="ferro", lados=8):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=lados,
                          radius1=r_base, radius2=r_topo, depth=alt)
    bm.transform(Matrix.Translation(Vector(loc)) @ Euler(rot, 'XYZ').to_matrix().to_4x4())
    bm.normal_update()
    return _novo(nome, bm, cor)


def esfera(nome, raio, loc, cor="pele", seg=6, anel=4):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=anel, radius=raio)
    bm.transform(Matrix.Translation(Vector(loc)))
    bm.normal_update()
    return _novo(nome, bm, cor)


def entre(nome, raio, a, b, cor="ferro", lados=6, corte=1.0):
    """cilindro de a ate b, com corte de fracao do comprimento a partir de a"""
    a, b = Vector(a), Vector(b)
    d = b - a
    comp = d.length * corte
    loc = a + d * (corte / 2.0)
    rot = EIXO_Z.rotation_difference(d.normalized()).to_euler()
    return conico(nome, raio, raio, comp, loc, (rot.x, rot.y, rot.z), cor, lados)

def base_oval(nome, raio_x, raio_y, alt, cor="tecido_claro", lados=8):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=lados,
                          radius1=1.0, radius2=1.0, depth=alt)
    bm.transform(Matrix.Translation(Vector((0.0, -0.006, alt / 2.0)))
                 @ Matrix.Diagonal(Vector((raio_x, raio_y, 1.0, 1.0))))
    bm.normal_update()
    return _novo(nome, bm, cor)


def braco(rotulo, ombro, mao, cor_braco="tecido", cor_mao="pele", raio=0.035,
          cor_ombro=None, cor_punho=None, cotovelo=None):
    ombro, mao = Vector(ombro), Vector(mao)
    meio = Vector(cotovelo) if cotovelo else (ombro + mao) / 2.0
    esfera("ombro_" + rotulo, raio * 1.22, ombro, cor_ombro or cor_braco, 5, 3)
    entre("braco_" + rotulo, raio, ombro, meio, cor_braco, 6)
    esfera("cotovelo_" + rotulo, raio * 1.02, meio, cor_braco, 5, 3)
    if cor_punho:
        corte = meio.lerp(mao, 0.66)
        entre("antebraco_" + rotulo, raio * 0.90, meio, corte, cor_braco, 6)
        entre("punho_" + rotulo, raio * 0.94, corte, mao, cor_punho, 6)
    else:
        entre("antebraco_" + rotulo, raio * 0.90, meio, mao, cor_braco, 6)
    esfera("mao_" + rotulo, raio * 1.10, mao, cor_mao, 4, 2)


def principal():
    for ob in list(bpy.data.objects):
        bpy.data.objects.remove(ob, do_unlink=True)
    args = sys.argv[sys.argv.index("--") + 1:]
    glb, png = args[0], args[1]

    # ---- pernas: quadril 0,360, joelho 0,185, bota 0 a 0,090, sola 0,018
    for lado in (-1, 1):
        x = 0.060 * lado
        entre("coxa_%d" % lado, 0.044, (x, 0.0, 0.360), (x, -0.004, 0.185), "tecido", 6)
        entre("canela_%d" % lado, 0.037, (x, -0.004, 0.190), (x, -0.006, 0.085), "tecido_claro", 6)
        caixa("bota_%d" % lado, 0.072, 0.098, 0.062, (x, -0.012, 0.050), cor="couro")
        caixa("sola_%d" % lado, 0.076, 0.104, 0.016, (x, -0.014, 0.008), cor="ferro_escuro")
        # greva: tira fina de ferro na frente da canela
        caixa("greva_%d" % lado, 0.040, 0.010, 0.056, (x, -0.040, 0.140), cor="ferro")

    # ---- quadril, saia, tronco afunilado e cinto
    conico("saia", 0.104, 0.094, 0.092, (0.0, 0.0, 0.348), cor="tecido", lados=8)
    conico("tronco", 0.086, 0.100, 0.200, (0.0, 0.0, 0.476), cor="tecido", lados=8)
    conico("cinto", 0.108, 0.108, 0.026, (0.0, 0.0, 0.380), cor="couro", lados=8)
    caixa("fivela", 0.032, 0.014, 0.026, (0.0, -0.112, 0.380), cor="ouro")
    # ---- cruz de correias brancas: e o sinal que mais le como soldadinho de brinquedo
    for i, lado in enumerate((-1, 1)):
        a = Vector((0.078 * lado, -0.118, 0.548))
        b = Vector((-0.078 * lado, -0.118, 0.356))
        meio = (a + b) / 2.0
        d = b - a
        angulo = math.atan2(d.x, d.z)
        caixa("correia_%d" % i, 0.030, 0.016, d.length, (meio.x, meio.y, meio.z),
              rot=(0.0, angulo, 0.0), cor="branco")
    caixa("cruz", 0.044, 0.014, 0.044, (0.0, -0.128, 0.452), cor="ouro")

    # ---- mosquete em postura de sentido: cano para cima, encostado no lado direito,
    # com a culatra apoiada na base. As duas maos fecham no cano.
    culatra = Vector((0.118, 0.026, 0.022))
    boca = Vector((0.108, -0.104, 0.658))
    eixo = (boca - culatra).normalized()
    comp = (boca - culatra).length
    rot_arma = EIXO_Z.rotation_difference(eixo).to_euler()
    meio_coronha = culatra + eixo * (comp * 0.16)
    caixa("coronha", 0.026, 0.050, comp * 0.26, (meio_coronha.x, meio_coronha.y, meio_coronha.z),
          rot=(rot_arma.x, rot_arma.y, rot_arma.z), cor="couro")
    entre("cano", 0.017, culatra + eixo * (comp * 0.31), boca, "ferro_escuro", 6)
    entre("boca_cano", 0.021, boca - eixo * 0.034, boca, "ouro", 6)
    conico("baioneta", 0.009, 0.001, 0.058, boca + eixo * 0.029,
           (rot_arma.x, rot_arma.y, rot_arma.z), "ferro", 6)
    # braco direito segura alto, o esquerdo cruza o corpo e segura mais embaixo
    braco("dir", (0.104, 0.0, 0.548), culatra + eixo * (comp * 0.71), raio=0.033,
          cor_ombro="ouro", cor_punho="vermelho", cotovelo=(0.158, -0.020, 0.540))
    braco("esq", (-0.104, 0.0, 0.548), culatra + eixo * (comp * 0.50), raio=0.033,
          cor_ombro="ouro", cor_punho="vermelho", cotovelo=(-0.026, -0.122, 0.448))

    # ---- pescoco, cabeca e chapeu de aba larga
    entre("pescoco", 0.032, (0.0, 0.0, 0.578), (0.0, 0.0, 0.616), "pele", 8)
    esfera("cabeca", 0.084, (0.0, -0.004, 0.674), "pele", 8, 5)
    caixa("nariz", 0.020, 0.024, 0.024, (0.0, -0.084, 0.674), cor="pele")
    for lado in (-1, 1):
        caixa("olho_%d" % lado, 0.016, 0.010, 0.012, (0.030 * lado, -0.078, 0.696), cor="ferro_escuro")
    conico("aba", 0.150, 0.128, 0.014, (0.0, -0.004, 0.724), cor="couro", lados=8)
    conico("copa", 0.082, 0.074, 0.060, (0.0, -0.004, 0.760), cor="couro", lados=6)
    conico("fita", 0.086, 0.086, 0.018, (0.0, -0.004, 0.738), cor="ouro", lados=8)
    conico("pluma", 0.030, 0.006, 0.115, (0.062, -0.012, 0.786),
           (0.34, 0.26, 0.0), "vermelho", 5)
    # cartucheira no quadril direito, encostada

    # ---- juntar numa malha so
    bpy.ops.object.select_all(action='DESELECT')
    for ob in PARTES:
        ob.select_set(True)
    bpy.context.view_layer.objects.active = PARTES[0]
    bpy.ops.object.join()
    malha = bpy.context.view_layer.objects.active
    malha.name = "forma_mesh"
    malha.data.name = "forma_mesh"

    zs = [v.co.z for v in malha.data.vertices]
    malha.location.z -= min(zs)
    bpy.context.view_layer.update()
    co = [v.co for v in malha.data.vertices]
    larg = max(c.x for c in co) - min(c.x for c in co)
    prof = max(c.y for c in co) - min(c.y for c in co)
    alt = max(c.z for c in co) - min(c.z for c in co)
    tris = sum(len(p.vertices) - 2 for p in malha.data.polygons)
    print("TRIANGULOS: %d" % tris)
    print("VERTICES: %d" % len(malha.data.vertices))
    print("DIMENSOES: %.3f %.3f %.3f" % (larg, prof, alt))
    print("BASE Z: %.3f" % min(zs))
    print("VOLUME: %.4f" % (larg * prof * alt))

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
    cam.data.ortho_scale = 0.95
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
    enchimento.rotation_euler = (Vector((0.0, 0.0, 0.40)) - enchimento.location).to_track_quat('-Z', 'Y').to_euler()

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
