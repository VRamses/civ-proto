"""Perfil da cabeca base: por faixa de z, a frente (min y) no centro e a largura."""
import bpy

BASE = (r"C:\Users\victo\Documents\Projetos\CivProto\ferramentas\retratos\base"
        r"\cabeca-base.blend")
bpy.ops.wm.open_mainfile(filepath=BASE)
cabeca = bpy.data.objects["CabecaBase"]
pontos = [v.co.copy() for v in cabeca.data.vertices]
z_min = min(p.z for p in pontos)
z_max = max(p.z for p in pontos)
passo = 0.010
faixa = z_min
while faixa < z_max:
    dentro = [p for p in pontos if faixa <= p.z < faixa + passo]
    centro = [p for p in dentro if abs(p.x) < 0.030 and p.y < 0.0]
    if dentro:
        frente = min((p.y for p in centro), default=9.0)
        largura = max(abs(p.x) for p in dentro)
        print("PERFIL z=%.3f n=%-4d frente=%.4f largura=%.4f"
              % (faixa + passo * 0.5, len(dentro), frente, largura))
    faixa += passo
print("TOTAL v=%d z=[%.4f %.4f]" % (len(pontos), z_min, z_max))
