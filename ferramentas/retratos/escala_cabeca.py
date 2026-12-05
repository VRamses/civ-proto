"""Cabeca real com escala graduada ao lado: cada marca mostra o z em unidades do gerador."""
import bpy
import math

BASE = (r"C:\Users\victo\Documents\Projetos\CivProto\ferramentas\retratos\base"
        r"\cabeca-base.blend")
SAIDA = r"C:\Users\victo\Documents\Projetos\CivProto\build\capturas\escala-cabeca.png"

bpy.ops.wm.open_mainfile(filepath=BASE)
cabeca = bpy.data.objects["CabecaBase"]
for nome in ("OlhoDireito", "OlhoEsquerdo", "IrisDireita", "IrisEsquerda"):
    objeto = bpy.data.objects.get(nome)
    if objeto:
        bpy.data.objects.remove(objeto, do_unlink=True)

material_pele = bpy.data.materials.new("Pele")
material_pele.use_nodes = True
principal = material_pele.node_tree.nodes["Principled BSDF"]
principal.inputs["Base Color"].default_value = (0.72, 0.62, 0.55, 1.0)
principal.inputs["Roughness"].default_value = 0.68
cabeca.data.materials.clear()
cabeca.data.materials.append(material_pele)
modificador = cabeca.modifiers.new("Suave", "SUBSURF")
modificador.levels = 1
modificador.render_levels = 2

material_marca = bpy.data.materials.new("Marca")
material_marca.use_nodes = True
nos = material_marca.node_tree.nodes
nos["Principled BSDF"].inputs["Base Color"].default_value = (0.02, 0.02, 0.02, 1.0)
nos["Principled BSDF"].inputs["Roughness"].default_value = 0.9

# linhas de 0.05 em 0.05, so na margem esquerda, para nao cobrir o rosto
passo = 0.05
z = 0.0
while z <= 1.0:
    comprimento = 0.055 if abs(z * 20.0 - round(z * 20.0)) < 1e-6 else 0.030
    grosso = 0.0022 if abs(z * 10.0 - round(z * 10.0)) < 1e-6 else 0.0012
    bpy.ops.mesh.primitive_cube_add(location=(-0.40 + comprimento / 2.0, -0.55, z))
    marca = bpy.context.object
    marca.scale = (comprimento / 2.0, 0.002, grosso)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    marca.data.materials.append(material_marca)
    z += passo

for valor in (0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9):
    curva = bpy.data.curves.new(type="FONT", name="Num%d" % int(valor * 100))
    curva.body = "%.1f" % valor
    curva.size = 0.038
    curva.align_x = "LEFT"
    texto = bpy.data.objects.new("Num%d" % int(valor * 100), curva)
    texto.location = (-0.56, -0.55, valor - 0.016)
    texto.rotation_euler = (math.radians(90.0), 0.0, 0.0)
    texto.data.materials.append(material_marca)
    bpy.context.scene.collection.objects.link(texto)

bpy.ops.object.light_add(type="AREA", location=(-1.2, -1.8, 1.6))
luz = bpy.context.object
luz.data.energy = 150.0
luz.data.size = 2.0
luz.rotation_euler = (math.radians(50.0), 0.0, math.radians(-34.0))
bpy.ops.object.light_add(type="AREA", location=(1.8, -1.4, 0.3))
luz2 = bpy.context.object
luz2.data.energy = 40.0
luz2.data.size = 2.0
luz2.rotation_euler = (math.radians(86.0), 0.0, math.radians(54.0))

bpy.ops.object.camera_add(location=(0.08, -3.30, 0.50))
camera = bpy.context.object
camera.data.lens = 85.0
camera.rotation_euler = (math.radians(90.0), 0.0, math.radians(1.4))
bpy.context.scene.camera = camera

cena = bpy.context.scene
cena.render.engine = "CYCLES"
cena.cycles.device = "GPU"
cena.cycles.samples = 40
cena.render.resolution_x = 640
cena.render.resolution_y = 693
cena.render.film_transparent = False
cena.world.node_tree.nodes["Background"].inputs[0].default_value = (0.20, 0.20, 0.22, 1.0)
cena.view_settings.view_transform = "AgX"
cena.view_settings.look = "AgX - Medium High Contrast"
cena.render.filepath = SAIDA
bpy.ops.render.render(write_still=True)
print("ESCALA %s" % SAIDA)
