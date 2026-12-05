"""Perfil da orbita medido de fora para dentro."""
import bpy
from mathutils import Vector

bpy.ops.wm.open_mainfile(
    filepath=r"C:\Users\victo\Documents\Projetos\CivProto\ferramentas\retratos\base"
            r"\cabeca-base.blend")
cabeca = bpy.data.objects["CabecaBase"]


def frente(x, z):
    acerto, ponto, _n, _i = cabeca.ray_cast(Vector((x, -1.20, z)), Vector((0.0, 1.0, 0.0)))
    return ponto.y if acerto else None


for x in (0.0, 0.070, 0.110, 0.144, 0.180, 0.215):
    linha = []
    z = 0.42
    while z <= 0.645:
        y = frente(x, z)
        linha.append("%.2f:%s" % (z, "VAZIO" if y is None else "%.3f" % y))
        z += 0.015
    print("COLUNA x=%.3f  %s" % (x, " ".join(linha)))