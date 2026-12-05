"""Compara a posicao projetada das orbitas da malha com as pupilas da foto renderizada."""
import bpy
import math
import numpy as np
from mathutils import Vector
from bpy_extras.object_utils import world_to_camera_view

CAMINHO = r"C:\Users\victo\Documents\Projetos\CivProto\build\capturas\calibrar-foto.png"
ESCALA = 0.001443

bpy.ops.wm.open_mainfile(
    filepath=r"C:\Users\victo\Documents\Projetos\CivProto\ferramentas\retratos\base"
            r"\cabeca-base.blend")
bpy.ops.object.camera_add(location=(0.0, -2.10, 0.50))
camera = bpy.context.object
camera.data.lens = 85.0
camera.rotation_euler = (math.radians(90.0), 0.0, 0.0)
cena = bpy.context.scene
cena.camera = camera
cena.render.resolution_x = 340
cena.render.resolution_y = 340
bpy.context.view_layer.update()

imagem = bpy.data.images.load(CAMINHO)
largura, altura = imagem.size
pixels = np.array(imagem.pixels[:]).reshape(altura, largura, 4)[::-1]
luz = (pixels[:, :, 0] + pixels[:, :, 1] + pixels[:, :, 2]) / 3.0


def tela(x, y, z):
    coord = world_to_camera_view(cena, camera, Vector((x, y, z)))
    return (coord.y * altura, coord.x * largura)


for nome, ponto in (("olho_esq", (-0.146, -0.152, 0.524)),
                    ("olho_dir", (0.142, -0.152, 0.524)),
                    ("boca", (0.0, -0.392, 0.220))):
    ty, tx = tela(*ponto)
    y0, y1 = max(0, int(ty) - 24), min(altura, int(ty) + 24)
    x0, x1 = max(0, int(tx) - 24), min(largura, int(tx) + 24)
    janela = luz[y0:y1, x0:x1]
    plano = janela.flatten()
    ordem = np.argsort(plano)[:25]
    ys = ordem // janela.shape[1] + y0
    xs = ordem % janela.shape[1] + x0
    print("PONTO %-9s tela=(%.1f %.1f) escuro=(%.1f %.1f) dy=%+.1f dx=%+.1f"
          % (nome, ty, tx, ys.mean(), xs.mean(), ys.mean() - ty, xs.mean() - tx))
