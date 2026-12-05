"""Segundo passe: poe a cabeca real no referencial do gerador usando medidas do perfil.

Referencial de destino (o mesmo da cabeca procedural antiga):
    coroa em z=0.98, queixo em z=0.05  -> altura 0.93
    ponta do nariz em y=-0.452 (a frente do rosto)
    eixo x centralizado
O queixo e achado no perfil: e a primeira faixa, subindo do pescoco, em que a frente
central salta para frente (o pescoco fica em y ~ -0.02 e o queixo em y ~ -0.07).
"""
import bpy
from mathutils import Vector

BASE = (r"C:\Users\victo\Documents\Projetos\CivProto\ferramentas\retratos\base"
        r"\cabeca-base.blend")

ALTURA = 0.93
COROA = 0.98
QUEIXO = 0.05
FRENTE = -0.452

bpy.ops.wm.open_mainfile(filepath=BASE)
cabeca = bpy.data.objects["CabecaBase"]
pontos = [v.co.copy() for v in cabeca.data.vertices]

z_max = max(p.z for p in pontos)
z_min = min(p.z for p in pontos)
x_centro = (min(p.x for p in pontos) + max(p.x for p in pontos)) / 2.0
y_frente = min(p.y for p in pontos)

# queixo: sobe faixa a faixa ate a frente central passar de -0.05
passo = 0.004
z_queixo = None
faixa = z_min
while faixa < z_max:
    centro = [p for p in pontos if faixa <= p.z < faixa + passo and abs(p.x) < 0.030]
    if centro and min(p.y for p in centro) < -0.050:
        z_queixo = faixa
        break
    faixa += passo

print("MEDIDA bruto z=[%.4f %.4f] queixo=%.4f frente=%.4f" % (z_min, z_max, z_queixo, y_frente))
escala = ALTURA / (z_max - z_queixo)
print("MEDIDA escala=%.5f altura_bruta=%.4f" % (escala, z_max - z_queixo))

for objeto in bpy.data.objects:
    if objeto.type != "MESH":
        continue
    for vertice in objeto.data.vertices:
        vertice.co = Vector(((vertice.co.x - x_centro) * escala,
                             (vertice.co.y - y_frente) * escala + FRENTE,
                             (vertice.co.z - z_queixo) * escala + QUEIXO))
    objeto.data.update()

depois = [v.co for v in cabeca.data.vertices]
print("DEPOIS z=[%.3f %.3f] x=[%.3f %.3f] y=[%.3f %.3f]"
      % (min(p.z for p in depois), max(p.z for p in depois),
         min(p.x for p in depois), max(p.x for p in depois),
         min(p.y for p in depois), max(p.y for p in depois)))

# perfil novo, para achar olho, nariz e boca no referencial de destino
faixa = 0.0
while faixa < 1.05:
    dentro = [p for p in depois if faixa <= p.z < faixa + 0.02]
    centro = [p for p in dentro if abs(p.x) < 0.04]
    if dentro:
        frente = min((p.y for p in centro), default=9.0)
        print("NOVO z=%.2f n=%-4d frente=%.3f largura=%.3f"
              % (faixa + 0.01, len(dentro), frente, max(abs(p.x) for p in dentro)))
    faixa += 0.02

bpy.ops.wm.save_as_mainfile(filepath=BASE)
print("SALVO %s" % BASE)
