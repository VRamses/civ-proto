"""Mapa de profundidade da frente do rosto: raios de y=-1 para +y em grade x/z."""
import bpy
from mathutils import Vector

BASE = (r"C:\Users\victo\Documents\Projetos\CivProto\ferramentas\retratos\base"
        r"\cabeca-base.blend")
bpy.ops.wm.open_mainfile(filepath=BASE)
cabeca = bpy.data.objects["CabecaBase"]
dg = bpy.context.evaluated_depsgraph_get()
bvhtree = None
from mathutils.bvhtree import BVHTree
bvhtree = BVHTree.FromObject(cabeca, dg)

PASSO_X = 0.025
PASSO_Z = 0.020
linhas = []
z = 0.98
melhor = (9.0, 0.0, 0.0)
while z > 0.0:
    linha = ""
    x = -0.30
    while x <= 0.30:
        origem = Vector((x, -1.0, z))
        direcao = Vector((0.0, 1.0, 0.0))
        acerto, normal, indice, distancia = bvhtree.ray_cast(origem, direcao)
        if acerto is None:
            linha += " "
        else:
            # y do acerto: mais negativo = mais para frente. Escala de 7 niveis.
            profundidade = (acerto.y + 0.452) / 0.20
            if profundidade < 0.0:
                profundidade = 0.0
            if profundidade > 1.0:
                profundidade = 1.0
            linha += " .:-=+*#"[int(profundidade * 6.999)]
            if z > 0.40 and abs(x) < 0.16 and acerto.y > melhor[0]:
                melhor = (acerto.y, x, z)
        x += PASSO_X
    linhas.append("%.2f %s" % (z, linha))
    z -= PASSO_Z
print("FUNDO (olho mais recuado) y=%.3f x=%.3f z=%.3f" % melhor)
for linha in linhas:
    print("MAPA " + linha)
