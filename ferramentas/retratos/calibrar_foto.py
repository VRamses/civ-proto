"""Calibracao rapida: projeta a foto e marca as orbitas e a boca da malha em verde.

Renderiza so a cor (emissao), 320 px, para iterar em segundos.
"""
import bpy
import math
import sys
from mathutils import Vector

BASE = (r"C:\Users\victo\Documents\Projetos\CivProto\ferramentas\retratos\base"
        r"\cabeca-base.blend")
FOTO = (r"C:\Users\victo\Documents\Projetos\CivProto\ferramentas\retratos\base\fotos"
        r"\dom-pedro-ii.jpg")
SAIDA = r"C:\Users\victo\Documents\Projetos\CivProto\build\capturas\calibrar-foto.png"

argumentos = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
ESCALA = float(argumentos[0]) if len(argumentos) > 0 else 0.00135
X_EIXO = float(argumentos[1]) if len(argumentos) > 1 else 595.0
Y_OLHO = float(argumentos[2]) if len(argumentos) > 2 else 420.0
Z_OLHO = float(argumentos[3]) if len(argumentos) > 3 else 0.524

LARGURA_PX = 1280.0
ALTURA_PX = 1717.0

bpy.ops.wm.open_mainfile(filepath=BASE)
cabeca = bpy.data.objects["CabecaBase"]
for nome in ("OlhoDireito", "OlhoEsquerdo", "IrisDireita", "IrisEsquerda"):
    objeto = bpy.data.objects.get(nome)
    if objeto:
        bpy.data.objects.remove(objeto, do_unlink=True)

material = bpy.data.materials.new("PeleFoto")
material.use_nodes = True
nos = material.node_tree.nodes
links = material.node_tree.links
for no in list(nos):
    if no.type != "OUTPUT_MATERIAL":
        nos.remove(no)
saida = nos["Material Output"]
emissao = nos.new("ShaderNodeEmission")
emissao.location = (200, 0)
links.new(emissao.outputs["Emission"], saida.inputs["Surface"])

imagem = bpy.data.images.load(FOTO)
textura = nos.new("ShaderNodeTexImage")
textura.image = imagem
textura.extension = "EXTEND"
textura.location = (-200, 0)

coord = nos.new("ShaderNodeTexCoord")
coord.location = (-900, 0)
separa = nos.new("ShaderNodeSeparateXYZ")
separa.location = (-700, 0)
links.new(coord.outputs["Object"], separa.inputs["Vector"])

mult_u = nos.new("ShaderNodeMath")
mult_u.operation = "MULTIPLY"
mult_u.inputs[1].default_value = 1.0 / (ESCALA * LARGURA_PX)
mult_u.location = (-500, 150)
links.new(separa.outputs["X"], mult_u.inputs[0])
soma_u = nos.new("ShaderNodeMath")
soma_u.operation = "ADD"
soma_u.inputs[1].default_value = X_EIXO / LARGURA_PX
soma_u.location = (-320, 150)
links.new(mult_u.outputs[0], soma_u.inputs[0])

mult_v = nos.new("ShaderNodeMath")
mult_v.operation = "MULTIPLY"
mult_v.inputs[1].default_value = 1.0 / (ESCALA * ALTURA_PX)
mult_v.location = (-500, -100)
links.new(separa.outputs["Z"], mult_v.inputs[0])
soma_v = nos.new("ShaderNodeMath")
soma_v.operation = "ADD"
soma_v.inputs[1].default_value = 1.0 - Y_OLHO / ALTURA_PX - Z_OLHO / (ESCALA * ALTURA_PX)
soma_v.location = (-320, -100)
links.new(mult_v.outputs[0], soma_v.inputs[0])

junta = nos.new("ShaderNodeCombineXYZ")
junta.location = (-140, 0)
links.new(soma_u.outputs[0], junta.inputs["X"])
links.new(soma_v.outputs[0], junta.inputs["Y"])
links.new(junta.outputs["Vector"], textura.inputs["Vector"])
links.new(textura.outputs["Color"], emissao.inputs["Color"])
cabeca.data.materials.clear()
cabeca.data.materials.append(material)

material_marca = bpy.data.materials.new("Marca")
material_marca.use_nodes = True
nos_marca = material_marca.node_tree.nodes
for no in list(nos_marca):
    if no.type != "OUTPUT_MATERIAL":
        nos_marca.remove(no)
saida_marca = nos_marca["Material Output"]
brilho = nos_marca.new("ShaderNodeEmission")
brilho.inputs["Color"].default_value = (0.05, 1.0, 0.15, 1.0)
brilho.inputs["Strength"].default_value = 3.0
material_marca.node_tree.links.new(brilho.outputs["Emission"], saida_marca.inputs["Surface"])
for ponto in ((-0.144, 0.524), (0.144, 0.524), (0.0, 0.220), (0.0, 0.396)):
    bpy.ops.mesh.primitive_torus_add(location=(ponto[0], -0.22, ponto[1]),
                                     major_radius=0.016, minor_radius=0.0016,
                                     major_segments=28, minor_segments=6,
                                     rotation=(math.radians(90.0), 0.0, 0.0))
    anel = bpy.context.object
    anel.data.materials.append(material_marca)

bpy.ops.object.camera_add(location=(0.0, -2.10, 0.50))
camera = bpy.context.object
camera.data.lens = 85.0
camera.rotation_euler = (math.radians(90.0), 0.0, 0.0)
bpy.context.scene.camera = camera

cena = bpy.context.scene
cena.render.engine = "CYCLES"
cena.cycles.device = "GPU"
cena.cycles.samples = 10
cena.render.resolution_x = 340
cena.render.resolution_y = 340
cena.world.node_tree.nodes["Background"].inputs[0].default_value = (0.0, 0.0, 0.0, 1.0)
cena.view_settings.view_transform = "Standard"
cena.render.filepath = SAIDA
bpy.ops.render.render(write_still=True)
print("CALIB escala=%.5f eixo=%.0f olho_y=%.0f olho_z=%.3f" % (ESCALA, X_EIXO, Y_OLHO, Z_OLHO))
print("CALIB %s" % SAIDA)
