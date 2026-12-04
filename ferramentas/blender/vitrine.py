# Vitrine das construções: desenha os seis arquétipos lado a lado para conferir a silhueta.
#
# É ferramenta de conferência, não de produção: não escreve nada em assets/. O .glb que o jogo usa
# sai de construcoes.py. Aqui a pergunta é outra, e é de olho: a peça lê como construção ou como
# caixa com telhado?
#
# Uso:
#   blender.exe -b --factory-startup -P ferramentas/blender/vitrine.py
#
# Saída: build/blender-pecas.png, 1600 por 560, argila lisa com luz de estúdio, sem textura.

import importlib.util
import math
import os
import sys

import bpy

AQUI = os.path.dirname(os.path.abspath(__file__))


def carregar_gerador():
    spec = importlib.util.spec_from_file_location("construcoes", os.path.join(AQUI, "construcoes.py"))
    modulo = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(modulo)
    return modulo


def material_de_argila():
    mat = bpy.data.materials.new("argila")
    mat.use_nodes = True
    no = mat.node_tree.nodes["Principled BSDF"]
    no.inputs["Base Color"].default_value = (0.42, 0.38, 0.32, 1.0)
    no.inputs["Roughness"].default_value = 0.72
    return mat


def montar_peca(gerador, nome, deslocamento, mat):
    g = gerador.Geometria()
    gerador.ARQUETIPOS[nome](g)
    me = bpy.data.meshes.new(nome)
    me.from_pydata(g.vertices, [], g.faces)
    me.validate(verbose=False)
    me.update()
    for poly in me.polygons:
        poly.use_smooth = False
    me.materials.append(mat)
    ob = bpy.data.objects.new(nome, me)
    ob.location = (deslocamento, 0.0, 0.0)
    bpy.context.scene.collection.objects.link(ob)
    return g.triangulos()


def main():
    raiz = os.path.dirname(os.path.dirname(AQUI))
    saida = os.path.join(raiz, "build", "blender-pecas.png")
    if not os.path.isdir(os.path.dirname(saida)):
        os.makedirs(os.path.dirname(saida))

    bpy.ops.wm.read_factory_settings(use_empty=True)
    gerador = carregar_gerador()
    mat = material_de_argila()

    ordem = ["casa", "oficina", "mercado", "estudo", "torre", "muro"]
    passo = 0.78
    for i, nome in enumerate(ordem):
        x = (i - (len(ordem) - 1) / 2.0) * passo
        t = montar_peca(gerador, nome, x, mat)
        print("VITRINE %-8s tri=%3d x=%+.3f" % (nome, t, x))

    cena = bpy.context.scene

    # Chão de conferência: sem ele a peça flutua e não dá para julgar o assentamento em z=0.
    bpy.ops.mesh.primitive_plane_add(size=12.0, location=(0.0, 0.0, 0.0))
    chao = bpy.context.active_object
    chao.data.materials.append(mat)

    sol = bpy.data.objects.new("sol", bpy.data.lights.new("sol", type="SUN"))
    sol.data.energy = 3.2
    sol.data.angle = math.radians(12.0)
    sol.rotation_euler = (math.radians(56.0), 0.0, math.radians(38.0))
    cena.collection.objects.link(sol)

    alvo = bpy.data.objects.new("alvo", None)
    alvo.location = (0.0, 0.0, 0.22)
    cena.collection.objects.link(alvo)

    camera = bpy.data.objects.new("camera", bpy.data.cameras.new("camera"))
    # Ortográfica de propósito: em perspectiva a peça da ponta sai deformada e a comparação de
    # silhueta entre arquétipos deixa de valer.
    camera.data.type = "ORTHO"
    camera.data.ortho_scale = 4.65
    camera.location = (0.0, -6.0, 1.35)
    cena.collection.objects.link(camera)
    trilho = camera.constraints.new(type="TRACK_TO")
    trilho.target = alvo
    trilho.track_axis = "TRACK_NEGATIVE_Z"
    trilho.up_axis = "UP_Y"
    cena.camera = camera

    cena.render.resolution_x = 1600
    cena.render.resolution_y = 560
    cena.render.film_transparent = False
    cena.world = bpy.data.worlds.new("mundo")
    cena.world.use_nodes = True
    cena.world.node_tree.nodes["Background"].inputs[0].default_value = (0.09, 0.10, 0.12, 1.0)
    cena.world.node_tree.nodes["Background"].inputs[1].default_value = 1.1

    for motor in ("BLENDER_EEVEE_NEXT", "BLENDER_EEVEE", "CYCLES"):
        try:
            cena.render.engine = motor
            break
        except TypeError:
            continue
    if cena.render.engine == "CYCLES":
        cena.cycles.samples = 24
        cena.cycles.use_denoising = True

    cena.render.filepath = saida
    bpy.ops.render.render(write_still=True)
    print("VITRINE motor=%s arquivo=%s bytes=%d"
          % (cena.render.engine, saida, os.path.getsize(saida)))


if __name__ == "__main__":
    main()
