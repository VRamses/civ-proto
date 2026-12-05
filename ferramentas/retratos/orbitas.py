"""Acha as bordas livres da cabeca (orbitas, corte do pescoco) e imprime os centros."""
import bpy
from collections import defaultdict

BASE = (r"C:\Users\victo\Documents\Projetos\CivProto\ferramentas\retratos\base"
        r"\cabeca-base.blend")
bpy.ops.wm.open_mainfile(filepath=BASE)
cabeca = bpy.data.objects["CabecaBase"]
malha = cabeca.data

contagem = defaultdict(int)
for poligono in malha.polygons:
    chave = tuple(sorted(poligono.vertices))
    for a, b in zip(chave, chave[1:] + chave[:1]):
        contagem[(a, b)] += 1

livres = [par for par, n in contagem.items() if n == 1]
print("BORDAS_LIVRES %d" % len(livres))

# agrupa em ilhas por conectividade
vizinhos = defaultdict(set)
for a, b in livres:
    vizinhos[a].add(b)
    vizinhos[b].add(a)

vistos = set()
ilhas = []
for inicio in vizinhos:
    if inicio in vistos:
        continue
    pilha = [inicio]
    vistos.add(inicio)
    ilha = []
    while pilha:
        atual = pilha.pop()
        ilha.append(atual)
        for proximo in vizinhos[atual]:
            if proximo not in vistos:
                vistos.add(proximo)
                pilha.append(proximo)
    ilhas.append(ilha)

ilhas.sort(key=len)
for ilha in ilhas:
    pontos = [malha.vertices[i].co for i in ilha]
    cx = sum(p.x for p in pontos) / len(pontos)
    cy = sum(p.y for p in pontos) / len(pontos)
    cz = sum(p.z for p in pontos) / len(pontos)
    xs = max(p.x for p in pontos) - min(p.x for p in pontos)
    zs = max(p.z for p in pontos) - min(p.z for p in pontos)
    print("ILHA v=%-4d centro=(%.3f %.3f %.3f) larg=%.3f alt=%.3f"
          % (len(ilha), cx, cy, cz, xs, zs))
