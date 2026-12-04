# Construções da cidade em Blender.
#
# Roda sem interface, uma vez, e escreve um .glb por arquétipo em assets/modelos/construcao/.
# O Godot importa o .glb; a cor continua sendo do jogo (scripts/construcao.gd), então aqui só
# sai geometria, sem textura, sem material e sem cor de vértice.
#
# Uso:
#   blender.exe -b --factory-startup -P ferramentas/blender/construcoes.py
#
# Regras da peça, tiradas de docs/estudio/02-arte.md e de ferramentas/forma/LEIA.md:
#   base em z=0, Z para cima (a importação do glTF vira Y para cima sozinha);
#   pegada e altura iguais às da malha em código que estas peças substituem, para o prédio
#   continuar assentando na praça do hexágono sem encostar na borda;
#   orçamento de docs/estudio/02-arte.md, seção Orçamento de modelo: 200 a 600 triângulos
#   por edifício de cidade (o desenho em código estava em 18 a 40, muito abaixo do permitido);
#   sem textura e sem material com cor: quem pinta é o jogo.

import math
import os
import sys

import bpy

# Pegada e altura por arquétipo, as mesmas da malha em código. Mudar aqui muda o assentamento.
MEDIDAS = {
    "casa":     {"largura": 0.260, "profundidade": 0.260},
    "torre":    {"largura": 0.210, "profundidade": 0.210},
    "muro":     {"largura": 0.680, "profundidade": 0.180},
    "mercado":  {"largura": 0.460, "profundidade": 0.320},
    "oficina":  {"largura": 0.320, "profundidade": 0.280},
    "estudo":   {"largura": 0.380, "profundidade": 0.300},
}


class Geometria:
    """Acumula vértices e faces. Face de 3 ou 4 lados; o exportador triangula o resto."""

    def __init__(self):
        self.vertices = []
        self.faces = []

    def vertice(self, x, y, z):
        self.vertices.append((x, y, z))
        return len(self.vertices) - 1

    def face(self, indices):
        self.faces.append(tuple(indices))

    # ---------------------------------------------------------------- primitivas

    def caixa(self, cx, cy, z0, largura, profundidade, altura):
        """Caixa centrada em (cx, cy), da base z0 até z0 + altura."""
        x0, x1 = cx - largura / 2.0, cx + largura / 2.0
        y0, y1 = cy - profundidade / 2.0, cy + profundidade / 2.0
        z1 = z0 + altura
        v = [
            self.vertice(x0, y0, z0), self.vertice(x1, y0, z0),
            self.vertice(x1, y1, z0), self.vertice(x0, y1, z0),
            self.vertice(x0, y0, z1), self.vertice(x1, y0, z1),
            self.vertice(x1, y1, z1), self.vertice(x0, y1, z1),
        ]
        self.face([v[0], v[3], v[2], v[1]])          # fundo
        self.face([v[4], v[5], v[6], v[7]])          # topo
        self.face([v[0], v[1], v[5], v[4]])          # frente (-y)
        self.face([v[2], v[3], v[7], v[6]])          # trás (+y)
        self.face([v[1], v[2], v[6], v[5]])          # direita (+x)
        self.face([v[3], v[0], v[4], v[7]])          # esquerda (-x)

    def piramide(self, cx, cy, z0, raio, altura):
        """Tronco: base quadrada de meia-aresta raio, ápice no centro."""
        z1 = z0 + altura
        a = self.vertice(cx - raio, cy - raio, z0)
        b = self.vertice(cx + raio, cy - raio, z0)
        c = self.vertice(cx + raio, cy + raio, z0)
        d = self.vertice(cx - raio, cy + raio, z0)
        t = self.vertice(cx, cy, z1)
        self.face([a, d, c, b])
        self.face([a, b, t])
        self.face([b, c, t])
        self.face([c, d, t])
        self.face([d, a, t])

    def telhado(self, cx, cy, z0, meia_largura, meia_profundidade, altura, beiral=0.0):
        """Duas águas ao longo de y, com beiral nas quatro bordas."""
        x = meia_largura + beiral
        y = meia_profundidade + beiral
        z1 = z0 + altura
        frente_e = self.vertice(cx - x, cy - y, z0)
        frente_d = self.vertice(cx + x, cy - y, z0)
        tras_d = self.vertice(cx + x, cy + y, z0)
        tras_e = self.vertice(cx - x, cy + y, z0)
        cume_f = self.vertice(cx, cy - y, z1)
        cume_t = self.vertice(cx, cy + y, z1)
        self.face([frente_e, cume_f, cume_t, tras_e])   # água esquerda
        self.face([frente_d, tras_d, cume_t, cume_f])   # água direita
        self.face([frente_e, frente_d, cume_f])         # oitão da frente
        self.face([tras_e, cume_t, tras_d])             # oitão de trás
        # Taraud: fecha o vão entre o beiral e a parede, senão o telhado flutua visto de lado.
        self.face([frente_e, tras_e, tras_d, frente_d])

    def cilindro(self, cx, cy, z0, raio, altura, lados=8):
        """Cilindro com tampo e fundo fechados."""
        z1 = z0 + altura
        base, topo = [], []
        for i in range(lados):
            ang = 2.0 * math.pi * i / lados
            x = cx + raio * math.cos(ang)
            y = cy + raio * math.sin(ang)
            base.append(self.vertice(x, y, z0))
            topo.append(self.vertice(x, y, z1))
        for i in range(lados):
            j = (i + 1) % lados
            self.face([base[i], base[j], topo[j], topo[i]])
        self.face(list(reversed(base)))
        self.face(topo)

    def cone(self, cx, cy, z0, raio, altura, lados=8):
        z1 = z0 + altura
        base = []
        for i in range(lados):
            ang = 2.0 * math.pi * i / lados
            base.append(self.vertice(cx + raio * math.cos(ang), cy + raio * math.sin(ang), z0))
        t = self.vertice(cx, cy, z1)
        for i in range(lados):
            self.face([base[i], base[(i + 1) % lados], t])
        self.face(list(reversed(base)))

    # ---------------------------------------------------------------- detalhes

    def ameias(self, cx, cy, z0, largura, profundidade, passo=0.055, altura=0.035):
        """Merlões em volta de uma laje, o que faz a peça ler como muralha e não como caixa."""
        x0, x1 = cx - largura / 2.0, cx + largura / 2.0
        y0, y1 = cy - profundidade / 2.0, cy + profundidade / 2.0
        x = x0
        while x + passo <= x1 + 1e-6:
            self.caixa(x + passo / 2.0, y0 + passo / 2.0, z0, passo * 0.62, passo * 0.62, altura)
            self.caixa(x + passo / 2.0, y1 - passo / 2.0, z0, passo * 0.62, passo * 0.62, altura)
            x += passo
        y = y0 + passo
        while y + passo <= y1 - passo + 1e-6:
            self.caixa(x0 + passo / 2.0, y + passo / 2.0, z0, passo * 0.62, passo * 0.62, altura)
            self.caixa(x1 - passo / 2.0, y + passo / 2.0, z0, passo * 0.62, passo * 0.62, altura)
            y += passo

    def colunata(self, cx, cy, z0, largura, profundidade, altura, lados=6, raio=0.012):
        """Fileira de colunas na frente: é o que separa templo de galpão."""
        x = cx - largura / 2.0
        while x <= cx + largura / 2.0 + 1e-6:
            self.cilindro(x, cy - profundidade / 2.0, z0, raio, altura, lados)
            self.cilindro(x, cy + profundidade / 2.0, z0, raio, altura, lados)
            x += max(0.045, largura / 4.0)
        # Arquitrave por cima das colunas fecha a frente.
        self.caixa(cx, cy - profundidade / 2.0, z0 + altura, largura + 0.02, raio * 3.0, 0.022)
        self.caixa(cx, cy + profundidade / 2.0, z0 + altura, largura + 0.02, raio * 3.0, 0.022)

    def triangulos(self):
        return sum(len(f) - 2 for f in self.faces)


# -------------------------------------------------------------------- arquétipos

def casa(g):
    """Casa de vila: parede com cunhais de pedra, duas águas, chaminé e anexo baixo.

    É a peça mais frequente da tela, porque toda cidade pequena desenha três: por isso é a que
    mais detalhe leva por triângulo gasto. Cunhal e cume existem para a silhueta não ser um
    trapézio liso quando a câmera está longe.
    """
    g.caixa(0.0, 0.0, 0.0, 0.235, 0.245, 0.165)           # parede
    g.caixa(0.0, 0.0, 0.0, 0.255, 0.265, 0.022)           # embasamento de pedra
    for x in (-0.1115, 0.1115):
        for y in (-0.1165, 0.1165):
            g.caixa(x, y, 0.0, 0.030, 0.030, 0.178)       # cunhal
    g.telhado(0.0, 0.0, 0.170, 0.1175, 0.1225, 0.125, 0.024)
    g.caixa(0.0, 0.0, 0.288, 0.032, 0.292, 0.020)         # cume
    g.caixa(0.070, 0.055, 0.200, 0.034, 0.034, 0.095)     # chaminé
    g.caixa(0.070, 0.055, 0.295, 0.046, 0.046, 0.014)     # aba da chaminé
    g.cilindro(0.070, 0.055, 0.309, 0.014, 0.028, 6)      # tacho
    g.caixa(0.0, -0.1225, 0.0, 0.048, 0.014, 0.092)       # porta
    g.caixa(-0.075, -0.1225, 0.080, 0.034, 0.012, 0.032)  # janela
    g.caixa(0.075, -0.1225, 0.080, 0.034, 0.012, 0.032)   # janela
    g.caixa(0.148, 0.030, 0.0, 0.072, 0.120, 0.098)       # anexo
    g.caixa(0.148, 0.030, 0.098, 0.084, 0.132, 0.014)     # telhadinho do anexo


def torre(g):
    """Torre de menagem: corpo em pedra, cintas, seteiras e coruchéu."""
    g.caixa(0.0, 0.0, 0.0, 0.185, 0.185, 0.430)
    g.caixa(0.0, 0.0, 0.0, 0.205, 0.205, 0.030)           # embasamento
    g.caixa(0.0, 0.0, 0.140, 0.196, 0.196, 0.018)         # cinta
    g.caixa(0.0, 0.0, 0.290, 0.196, 0.196, 0.018)         # cinta
    g.caixa(0.0, 0.0, 0.430, 0.212, 0.212, 0.026)         # laje de ronda
    g.ameias(0.0, 0.0, 0.456, 0.212, 0.212, 0.052, 0.032)
    g.caixa(0.0, 0.0, 0.456, 0.120, 0.120, 0.070)         # casa do vigia
    g.piramide(0.0, 0.0, 0.526, 0.088, 0.140)
    for z in (0.090, 0.240, 0.360):
        g.caixa(0.0, -0.0925, z, 0.030, 0.010, 0.048)     # seteira
    g.caixa(0.0925, 0.0, 0.090, 0.010, 0.030, 0.048)


def muro(g):
    """Muralha com dois cubos de flanco e merlões no pano."""
    g.caixa(0.0, 0.0, 0.0, 0.500, 0.130, 0.185)           # pano
    g.caixa(0.0, 0.0, 0.0, 0.500, 0.150, 0.020)           # sapata
    g.ameias(0.0, 0.0, 0.185, 0.500, 0.130, 0.062, 0.036)
    for cx in (-0.255, 0.255):
        g.caixa(cx, 0.0, 0.0, 0.130, 0.180, 0.280)        # flanco
        g.caixa(cx, 0.0, 0.0, 0.148, 0.198, 0.024)
        g.caixa(cx, 0.0, 0.280, 0.148, 0.198, 0.020)      # laje
        g.ameias(cx, 0.0, 0.300, 0.148, 0.198, 0.042, 0.030)
    g.caixa(0.0, -0.065, 0.0, 0.070, 0.020, 0.120)        # portão


def mercado(g):
    """Mercado: tenda de quatro águas sobre banco de pedra, com parede de fundo e carga.

    A parede de fundo é o que impede a peça de ler como bandeja com tampa: sem ela a sombra da
    tenda abre um vão escuro e o olho lê duas peças soltas em vez de uma barraca.
    """
    g.caixa(0.0, 0.0, 0.0, 0.400, 0.250, 0.050)           # piso
    g.caixa(0.0, 0.0, 0.050, 0.360, 0.210, 0.100)         # banco
    g.caixa(0.0, 0.098, 0.050, 0.360, 0.030, 0.170)       # parede de fundo
    for x in (-0.168, 0.168):
        for y in (-0.104, 0.104):
            g.caixa(x, y, 0.150, 0.022, 0.022, 0.086)     # poste
    g.caixa(0.0, 0.0, 0.236, 0.410, 0.260, 0.012)         # tela da tenda
    g.piramide(0.0, 0.0, 0.248, 0.215, 0.072)             # quatro águas
    g.caixa(-0.135, -0.072, 0.150, 0.056, 0.070, 0.038)   # bancada da frente
    g.caixa(0.100, -0.072, 0.150, 0.056, 0.070, 0.038)
    g.caixa(-0.135, -0.072, 0.188, 0.040, 0.040, 0.026)   # caixote em cima da bancada
    g.caixa(0.100, -0.072, 0.188, 0.034, 0.034, 0.022)
    g.cilindro(-0.135, -0.072, 0.214, 0.022, 0.034, 6)    # saco
    g.caixa(0.230, -0.060, 0.050, 0.062, 0.062, 0.048)    # caixote no chão
    g.caixa(-0.232, 0.020, 0.050, 0.058, 0.058, 0.044)


def oficina(g):
    """Oficina: galpão de madeira com duas águas, forno de pedra, chaminé e alpendre."""
    g.caixa(0.0, 0.0, 0.0, 0.280, 0.230, 0.160)           # galpão
    g.caixa(0.0, 0.0, 0.0, 0.300, 0.250, 0.020)           # sapata
    g.telhado(0.0, 0.0, 0.160, 0.140, 0.115, 0.090, 0.022)
    g.caixa(0.0, 0.0, 0.248, 0.026, 0.268, 0.016)         # cume
    g.caixa(0.098, 0.055, 0.0, 0.095, 0.095, 0.230)       # forno
    g.cilindro(0.098, 0.055, 0.230, 0.030, 0.120, 6)      # chaminé
    g.caixa(0.098, 0.055, 0.350, 0.044, 0.044, 0.012)     # boca da chaminé
    g.caixa(-0.055, -0.115, 0.0, 0.070, 0.014, 0.112)     # portão
    g.caixa(-0.115, 0.0, 0.065, 0.014, 0.070, 0.048)      # janela
    g.caixa(-0.152, -0.060, 0.0, 0.072, 0.130, 0.088)     # alpendre
    g.caixa(-0.152, -0.060, 0.088, 0.084, 0.142, 0.014)   # telhadinho
    g.caixa(0.010, -0.132, 0.020, 0.090, 0.030, 0.030)    # bancada de fora


def estudo(g):
    """Estudo: casa alta de duas águas, alpendre de colunas e claraboia."""
    g.caixa(0.0, 0.0, 0.0, 0.330, 0.260, 0.270)           # corpo
    g.caixa(0.0, 0.0, 0.0, 0.350, 0.280, 0.022)           # embasamento
    g.telhado(0.0, 0.0, 0.270, 0.165, 0.130, 0.190, 0.022)
    g.caixa(0.0, -0.130, 0.075, 0.230, 0.048, 0.022)      # alpendre
    g.colunata(0.0, -0.150, 0.022, 0.200, 0.060, 0.098, 6, 0.011)
    g.caixa(0.0, -0.130, 0.0, 0.060, 0.012, 0.075)        # porta
    g.caixa(-0.100, -0.130, 0.120, 0.045, 0.010, 0.060)   # janela alta
    g.caixa(0.100, -0.130, 0.120, 0.045, 0.010, 0.060)
    g.caixa(0.0, 0.060, 0.330, 0.070, 0.070, 0.070)       # claraboia
    g.cone(0.0, 0.060, 0.400, 0.052, 0.055, 6)


ARQUETIPOS = {
    "casa": casa,
    "torre": torre,
    "muro": muro,
    "mercado": mercado,
    "oficina": oficina,
    "estudo": estudo,
}


# -------------------------------------------------------------------- exportação

def exportar(nome, g, destino):
    me = bpy.data.meshes.new(nome)
    me.from_pydata(g.vertices, [], g.faces)
    me.validate(verbose=False)
    me.update()
    for poly in me.polygons:
        poly.use_smooth = False
    ob = bpy.data.objects.new(nome, me)
    bpy.context.scene.collection.objects.link(ob)

    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob

    caminho = os.path.join(destino, nome + ".glb")
    argumentos = dict(
        filepath=caminho,
        export_format="GLB",
        use_selection=True,
        export_apply=True,
        export_yup=True,
        export_normals=True,
        export_texcoords=False,
        export_tangents=False,
        export_materials="NONE",
        export_animations=False,
        export_cameras=False,
        export_lights=False,
    )
    try:
        bpy.ops.export_scene.gltf(**argumentos)
    except TypeError:
        for chave in ("export_tangents", "export_materials", "export_lights"):
            argumentos.pop(chave, None)
        bpy.ops.export_scene.gltf(**argumentos)
    return caminho, os.path.getsize(caminho)


def main():
    raiz = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    destino = os.path.join(raiz, "assets", "modelos", "construcao")
    if not os.path.isdir(destino):
        os.makedirs(destino)

    bpy.ops.wm.read_factory_settings(use_empty=True)

    total = 0
    for nome in sorted(ARQUETIPOS):
        g = Geometria()
        ARQUETIPOS[nome](g)
        triangulos = g.triangulos()
        caminho, tamanho = exportar(nome, g, destino)
        total += triangulos
        print("PECA %-8s tri=%3d vert=%3d bytes=%6d %s"
              % (nome, triangulos, len(g.vertices), tamanho, os.path.basename(caminho)))
    print("TOTAL tri=%d pecas=%d" % (total, len(ARQUETIPOS)))


if __name__ == "__main__":
    main()
