"""Acha os centros das orbitas e as referencias do rosto por varredura de raios."""
import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree

BASE = (r"C:\Users\victo\Documents\Projetos\CivProto\ferramentas\retratos\base"
        r"\cabeca-base.blend")
bpy.ops.wm.open_mainfile(filepath=BASE)
cabeca = bpy.data.objects["CabecaBase"]
bvh = BVHTree.FromObject(cabeca, bpy.context.evaluated_depsgraph_get())


def y_da_frente(x, z):
    acerto, normal, indice, distancia = bvh.ray_cast(Vector((x, -1.0, z)), Vector((0.0, 1.0, 0.0)))
    return acerto.y if acerto else None


def mais_recuado(x0, x1, z0, z1, passo=0.004):
    melhor = (None, 0.0, 0.0)
    x = x0
    while x <= x1:
        z = z0
        while z <= z1:
            y = y_da_frente(x, z)
            if y is not None and (melhor[0] is None or y > melhor[0]):
                melhor = (y, x, z)
            z += passo
        x += passo
    return melhor


esquerda = mais_recuado(-0.19, -0.05, 0.46, 0.58)
direita = mais_recuado(0.05, 0.19, 0.46, 0.58)
print("ORBITA esquerda y=%.4f x=%.3f z=%.3f" % esquerda)
print("ORBITA direita  y=%.4f x=%.3f z=%.3f" % direita)

# ponto mais saliente do nariz, da boca e do queixo
def mais_saliente(x0, x1, z0, z1, passo=0.004):
    melhor = (None, 0.0, 0.0)
    x = x0
    while x <= x1:
        z = z0
        while z <= z1:
            y = y_da_frente(x, z)
            if y is not None and (melhor[0] is None or y < melhor[0]):
                melhor = (y, x, z)
            z += passo
        x += passo
    return melhor


print("NARIZ  %.4f x=%.3f z=%.3f" % mais_saliente(-0.06, 0.06, 0.28, 0.40))
print("BOCA   %.4f x=%.3f z=%.3f" % mais_saliente(-0.06, 0.06, 0.14, 0.24))
print("QUEIXO %.4f x=%.3f z=%.3f" % mais_saliente(-0.05, 0.05, 0.04, 0.12))
print("TESTA  %.4f x=%.3f z=%.3f" % mais_saliente(-0.06, 0.06, 0.60, 0.72))

# largura do cranio em varios z
for z in (0.30, 0.40, 0.50, 0.60, 0.70, 0.80, 0.90):
    largura = 0.0
    x = 0.0
    while x < 0.45:
        if y_da_frente(x, z) is not None:
            largura = x
        x += 0.004
    largura2 = 0.0
    x = 0.0
    while x > -0.45:
        if y_da_frente(x, z) is not None:
            largura2 = x
        x -= 0.004
    print("LARGURA z=%.2f x=[%.3f %.3f]" % (z, largura2, largura))
