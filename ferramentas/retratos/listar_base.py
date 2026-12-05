"""Lista os objetos do pacote de malhas base (CC0) e o tamanho de cada um."""
import bpy

CAMINHO = (r"C:\Users\victo\Documents\Projetos\CivProto\ferramentas\retratos\base"
           r"\human-base-meshes-bundle-v1.4.1\human_base_meshes_bundle.blend")

with bpy.data.libraries.load(CAMINHO, link=False) as (origem, destino):
    print("OBJETOS %d" % len(origem.objects))
    for nome in origem.objects:
        print("NOME %s" % nome)
    destino.objects = list(origem.objects)

for objeto in destino.objects:
    if objeto is None or objeto.type != "MESH":
        continue
    malha = objeto.data
    xs = [v.co.x for v in malha.vertices]
    ys = [v.co.y for v in malha.vertices]
    zs = [v.co.z for v in malha.vertices]
    print("MALHA %-40s v=%-6d x=[%.3f %.3f] y=[%.3f %.3f] z=[%.3f %.3f]"
          % (objeto.name, len(malha.vertices), min(xs), max(xs), min(ys), max(ys),
             min(zs), max(zs)))
