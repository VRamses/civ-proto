"""Teste: projeta a foto real na cabeca realista e renderiza um busto frontal."""
import bpy
import math
from mathutils import Vector

BASE = (r"C:\Users\victo\Documents\Projetos\CivProto\ferramentas\retratos\base"
        r"\cabeca-base.blend")
FOTO = (r"C:\Users\victo\Documents\Projetos\CivProto\ferramentas\retratos\base\fotos"
        r"\dom-pedro-ii.jpg")
SAIDA = r"C:\Users\victo\Documents\Projetos\CivProto\build\capturas\teste-foto.png"

# ancoras lidas na foto de 1280x1717 px
LARGURA_PX = 1280.0
ALTURA_PX = 1717.0
X_EIXO_PX = 610.0     # eixo vertical do rosto
Y_COROA_PX = 110.0    # topo da cabeca
Y_QUEIXO_PX = 730.0   # queixo deduzido pela regra da metade (olhos a 420)
Z_COROA = 0.98
Z_QUEIXO = 0.05

bpy.ops.wm.open_mainfile(filepath=BASE)
cabeca = bpy.data.objects["CabecaBase"]
for nome in ("OlhoDireito", "OlhoEsquerdo", "IrisDireita", "IrisEsquerda"):
    objeto = bpy.data.objects.get(nome)
    if objeto:
        bpy.data.objects.remove(objeto, do_unlink=True)

escala = (Z_COROA - Z_QUEIXO) / (Y_QUEIXO_PX - Y_COROA_PX)

material = bpy.data.materials.new("PeleFoto")
material.use_nodes = True
nos = material.node_tree.nodes
links = material.node_tree.links
for no in list(nos):
    if no.type != "OUTPUT_MATERIAL":
        nos.remove(no)
saida = nos["Material Output"]
principal = nos.new("ShaderNodeBsdfPrincipled")
principal.location = (200, 0)
links.new(principal.outputs["BSDF"], saida.inputs["Surface"])
principal.inputs["Roughness"].default_value = 0.62
principal.inputs["Specular IOR Level"].default_value = 0.28

imagem = bpy.data.images.load(FOTO)
textura = nos.new("ShaderNodeTexImage")
textura.image = imagem
textura.extension = "EXTEND"
textura.interpolation = "Linear"
textura.location = (-200, 0)

coord = nos.new("ShaderNodeTexCoord")
coord.location = (-900, 0)
separa = nos.new("ShaderNodeSeparateXYZ")
separa.location = (-700, 0)
links.new(coord.outputs["Object"], separa.inputs["Vector"])

# u = x/(escala*LARGURA) + X_EIXO/LARGURA ; v = (0.98 - z)/(escala*ALTURA) ... em UV
mult_u = nos.new("ShaderNodeMath")
mult_u.operation = "MULTIPLY"
mult_u.inputs[1].default_value = 1.0 / (escala * LARGURA_PX)
mult_u.location = (-500, 150)
links.new(separa.outputs["X"], mult_u.inputs[0])
soma_u = nos.new("ShaderNodeMath")
soma_u.operation = "ADD"
soma_u.inputs[1].default_value = X_EIXO_PX / LARGURA_PX
soma_u.location = (-320, 150)
links.new(mult_u.outputs[0], soma_u.inputs[0])

mult_v = nos.new("ShaderNodeMath")
mult_v.operation = "MULTIPLY"
mult_v.inputs[1].default_value = 1.0 / (escala * ALTURA_PX)
mult_v.location = (-500, -100)
links.new(separa.outputs["Z"], mult_v.inputs[0])
soma_v = nos.new("ShaderNodeMath")
soma_v.operation = "ADD"
soma_v.inputs[1].default_value = 1.0 - Y_COROA_PX / ALTURA_PX - Z_COROA / (escala * ALTURA_PX)
soma_v.location = (-320, -100)
links.new(mult_v.outputs[0], soma_v.inputs[0])

junta = nos.new("ShaderNodeCombineXYZ")
junta.location = (-140, 0)
links.new(soma_u.outputs[0], junta.inputs["X"])
links.new(soma_v.outputs[0], junta.inputs["Y"])
links.new(junta.outputs["Vector"], textura.inputs["Vector"])
links.new(textura.outputs["Color"], principal.inputs["Base Color"])
print("MAPA escala=%.6f u=%.4f+v*%.4f v=%.4f+z*%.4f"
      % (escala, X_EIXO_PX / LARGURA_PX, 1.0 / (escala * LARGURA_PX),
         1.0 - Y_COROA_PX / ALTURA_PX + Z_COROA / (escala * ALTURA_PX),
         -1.0 / (escala * ALTURA_PX)))

cabeca.data.materials.clear()
cabeca.data.materials.append(material)

bpy.ops.object.select_all(action="DESELECT")
cabeca.select_set(True)
bpy.context.view_layer.objects.active = cabeca
modificador = cabeca.modifiers.new("Suave", "SUBSURF")
modificador.levels = 1
modificador.render_levels = 2

bpy.ops.object.light_add(type="AREA", location=(-1.1, -1.6, 1.5))
chave = bpy.context.object
chave.data.energy = 90.0
chave.data.size = 1.6
chave.rotation_euler = (math.radians(52.0), 0.0, math.radians(-34.0))

bpy.ops.object.light_add(type="AREA", location=(1.6, -1.2, 0.4))
preenche = bpy.context.object
preenche.data.energy = 18.0
preenche.data.size = 2.0
preenche.rotation_euler = (math.radians(88.0), 0.0, math.radians(52.0))

bpy.ops.object.camera_add(location=(0.0, -2.24, 0.44))
camera = bpy.context.object
camera.data.lens = 85.0
camera.rotation_euler = (math.radians(90.0), 0.0, 0.0)
bpy.context.scene.camera = camera

cena = bpy.context.scene
cena.render.engine = "CYCLES"
cena.cycles.device = "GPU"
cena.cycles.samples = 48
cena.render.resolution_x = 520
cena.render.resolution_y = 520
cena.render.film_transparent = True
cena.world.node_tree.nodes["Background"].inputs[0].default_value = (0.06, 0.05, 0.04, 1.0)
cena.view_settings.view_transform = "AgX"
cena.view_settings.look = "AgX - Medium High Contrast"
cena.render.filepath = SAIDA
bpy.ops.render.render(write_still=True)
print("PRONTO %s" % SAIDA)
