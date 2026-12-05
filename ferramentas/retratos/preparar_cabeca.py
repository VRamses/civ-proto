"""Recorta a cabeca realista do pacote CC0 e a poe no referencial do gerador.

Saida: base/cabeca-base.blend com quatro objetos ja transformados:
    CabecaBase  (a cabeca)
    OlhoDireito / OlhoEsquerdo   (esclera)
    IrisDireita / IrisEsquerda

O referencial do gerador tem a coroa em z=0.98 e o queixo em z=0.05 (altura 0.93),
com x e y centrados em zero e a frente do rosto para y negativo.
"""
import bpy
from mathutils import Vector

PACOTE = (r"C:\Users\victo\Documents\Projetos\CivProto\ferramentas\retratos\base"
          r"\human-base-meshes-bundle-v1.4.1\human_base_meshes_bundle.blend")
SAIDA = (r"C:\Users\victo\Documents\Projetos\CivProto\ferramentas\retratos\base"
         r"\cabeca-base.blend")

ALTURA = 0.93
COROA = 0.98

# limpa a cena
for objeto in list(bpy.data.objects):
    bpy.data.objects.remove(objeto, do_unlink=True)

with bpy.data.libraries.load(PACOTE, link=False) as (origem, destino):
    destino.objects = list(origem.objects)

# libraries.load so traz o dado: o objeto precisa ser ligado na cena para ser medido.
for objeto in destino.objects:
    if objeto is not None:
        bpy.context.scene.collection.objects.link(objeto)

alvos = {}
for objeto in bpy.context.scene.objects:
    nome = objeto.name
    if nome.startswith("GEO-head_sculpting_realistic"):
        sufixo = nome.split("GEO-head_sculpting_realistic", 1)[1]
        alvos[sufixo] = objeto
print("ALVOS %s" % sorted(alvos))

cabeca = alvos[""]
esclera = [alvos[".sclera.L"], alvos[".sclera.R"]]

# Os olhos sao objetos com transformacao propria: assa a matriz na malha antes de medir,
# senao matrix_world ainda vem identidade e todo mundo cai na origem.
bpy.context.view_layer.update()
from mathutils import Matrix
for objeto in alvos.values():
    if objeto is None:
        continue
    objeto.data.transform(objeto.matrix_world)
    objeto.matrix_world = Matrix.Identity(4)
bpy.context.view_layer.update()

# medidas na cabeca (coordenadas de mundo, o objeto nao tem transformacao)
pontos = [cabeca.matrix_world @ v.co for v in cabeca.data.vertices]
z_coroa = max(p.z for p in pontos)
z_baixo = min(p.z for p in pontos)
x_min = min(p.x for p in pontos)
x_max = max(p.x for p in pontos)
y_min = min(p.y for p in pontos)
y_max = max(p.y for p in pontos)

centros = []
for olho in esclera:
    ps = [olho.matrix_world @ v.co for v in olho.data.vertices]
    centros.append(Vector((sum(p.x for p in ps) / len(ps),
                           sum(p.y for p in ps) / len(ps),
                           sum(p.z for p in ps) / len(ps))))
z_olho = sum(c.z for c in centros) / 2.0
x_olho = abs(centros[0].x - centros[1].x) / 2.0
y_olho = sum(c.y for c in centros) / 2.0
print("MEDIDA coroa=%.4f base=%.4f x=[%.4f %.4f] y=[%.4f %.4f]"
      % (z_coroa, z_baixo, x_min, x_max, y_min, y_max))
print("MEDIDA olho z=%.4f x=+-%.4f y=%.4f" % (z_olho, x_olho, y_olho))

# A linha dos olhos fica na metade da altura coroa-queixo, entao o queixo se deduz dela.
z_queixo = 2.0 * z_olho - z_coroa
escala = ALTURA / (z_coroa - z_queixo)
print("MEDIDA queixo=%.4f altura_bruta=%.4f escala=%.5f" % (z_queixo, z_coroa - z_queixo, escala))
print("MEDIDA largura_final=%.4f profundidade_final=%.4f"
      % ((x_max - x_min) * escala, (y_max - y_min) * escala))

centro_x = (x_min + x_max) / 2.0
centro_y = (y_min + y_max) / 2.0

for objeto in alvos.values():
    if objeto is None:
        continue
    for vertice in objeto.data.vertices:
        vertice.co = Vector(((vertice.co.x - centro_x) * escala,
                             (vertice.co.y - centro_y) * escala,
                             (vertice.co.z - z_coroa) * escala + COROA))
    objeto.data.update()

nomes = {"": "CabecaBase",
         ".sclera.L": "OlhoEsquerdo", ".sclera.R": "OlhoDireito",
         ".iris.L": "IrisEsquerda", ".iris.R": "IrisDireita"}
for sufixo, objeto in alvos.items():
    if objeto is None:
        continue
    objeto.name = nomes.get(sufixo, "Extra" + sufixo)
    print("GUARDADO %s v=%d" % (objeto.name, len(objeto.data.vertices)))

# so os objetos da cabeca vao para o arquivo final
for objeto in list(bpy.data.objects):
    if objeto.name not in nomes.values():
        bpy.data.objects.remove(objeto, do_unlink=True)

bpy.ops.wm.save_as_mainfile(filepath=SAIDA)
print("SALVO %s" % SAIDA)
