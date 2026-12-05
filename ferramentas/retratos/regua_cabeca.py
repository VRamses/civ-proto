"""Renderiza a cabeca base com uma regua na frente: cada faixa marca 0,15 em z."""
import bpy
import math

BASE = (r"C:\Users\victo\Documents\Projetos\CivProto\ferramentas\retratos\base"
        r"\cabeca-base.blend")
SAIDA = r"C:\Users\victo\Documents\Projetos\CivProto\build\capturas\regua-cabeca.png"

bpy.ops.wm.open_mainfile(filepath=BASE)
for chave in ("CabecaBase",):
    objeto = bpy.data.objects.get(chave)
    print("TEM %s v=%d" % (chave, len(objeto.data.vertices) if objeto else -1))

material = bpy.data.materials.new("Regua")
material.use_nodes = True
principal = material.node_tree.nodes["Principled BSDF"]
principal.inputs["Base Color"].default_value = (1.0, 0.15, 0.05, 1.0)
principal.inputs["Emission Color"].default_value = (1.0, 0.15, 0.05, 1.0)
principal.inputs["Emission Strength"].default_value = 2.0

for passo in range(0, 8):
    z = 0.05 + 0.15 * passo
    bpy.ops.mesh.primitive_cube_add(location=(0.0, -0.30, z))
    faixa = bpy.context.object
    faixa.scale = (0.26, 0.002, 0.0015)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    faixa.data.materials.append(material)
    print("FAIXA z=%.2f" % z)

bpy.ops.object.light_add(type="AREA", location=(-0.7, -0.9, 0.9))
luz = bpy.context.object
luz.data.energy = 120.0
luz.data.size = 0.9
luz.rotation_euler = (math.radians(58.0), 0.0, math.radians(-38.0))

bpy.ops.object.camera_add(location=(0.0, -1.55, 0.52))
camera = bpy.context.object
camera.data.lens = 85.0
camera.rotation_euler = (math.radians(90.0), 0.0, 0.0)
bpy.context.scene.camera = camera

cena = bpy.context.scene
cena.render.engine = "CYCLES"
cena.cycles.device = "GPU"
cena.cycles.samples = 24
cena.render.resolution_x = 480
cena.render.resolution_y = 640
cena.render.film_transparent = False
cena.world.node_tree.nodes["Background"].inputs[0].default_value = (0.05, 0.05, 0.06, 1.0)
cena.render.filepath = SAIDA
bpy.ops.render.render(write_still=True)
print("REGUA %s" % SAIDA)
