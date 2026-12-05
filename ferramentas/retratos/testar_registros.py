# -*- coding: utf-8 -*-
"""Compara registros graficos para o retrato do lider, com o mesmo assunto.

A duvida do dono: o retrato a oleo realista destoa do jogo, que e um mapa de hexagonos
com sombreamento chapado e um HUD de papel e tinta. Este arquivo gera o mesmo rosto em
tres registros de impressao e monta uma prancha com o retrato em 400, 160 e 62 px, que
sao os tres tamanhos em que ele aparece de verdade (tela de diplomacia, cartao, lista).

Uso:
    python ferramentas/retratos/testar_registros.py
"""
import os
import subprocess
import sys
import time

from PIL import Image, ImageDraw, ImageFont

SD = r"D:\IA\sd-cpp\sd-cli.exe"
MODELO = r"D:\IA\models\juggernaut-xl-v9-Q8_0.gguf"
AQUI = os.path.dirname(os.path.abspath(__file__))
SAIDA = os.path.join(AQUI, "saidas", "registros")
PRANCHA = os.path.join(AQUI, "saidas", "prancha_registros.png")

PAPEL = (245, 238, 224)
TINTA = (31, 22, 13)
BORDA = (58, 46, 28)

# O mesmo assunto nos tres registros: a unica variavel e o meio.
ASSUNTO = ("portrait of an ancient Egyptian queen in her late thirties, warm olive brown "
           "Egyptian skin, long neck, fine narrow nose, dark almond eyes outlined in green "
           "kohl, black hair cut in a blunt bob, a wide gold band across the forehead, a "
           "broad gold collar inlaid with lapis and carnelian, pleated white linen dress, "
           "calm regal gaze, head and shoulders, three quarter view")

NEGATIVO_COMUM = ("oversaturated, neon, vivid colours, modern clothing, text, watermark, "
                  "signature, blurry, low quality, deformed, extra limbs, extra fingers, "
                  "cartoon, anime, 3d render, cgi, doll, mannequin, bindi, forehead jewel, "
                  "crown, tiara, fantasy headdress, animal skull, bone ornament, feathers")

REGISTROS = {
    # Gravura a buril: linha no lugar de pele. E o registro em que o retrato de governante
    # circulava impresso, e o unico que nao tem como branquear rosto: nao ha cor de pele.
    "gravura": (
        "copperplate engraving, nineteenth century book plate, fine cross hatching and "
        "stipple, black ink on cream laid paper, no colour, high contrast line work, "
        "restrained, ",
        "oil painting, oil on canvas, photograph, photorealistic, colour, smooth skin, "
        "gradient shading, soft focus, painting, brushwork, "),
    # Iluminura: gouache chapado com contorno de tinta, o registro de manuscrito.
    "iluminura": (
        "medieval manuscript illumination, gouache on vellum, flat fills, ink outline, "
        "three earth tones only: ochre, umber and dull blue, no gradient, no shading, "
        "gold leaf accents, miniature painting, ",
        "oil painting, photograph, photorealistic, smooth gradient, airbrush, soft focus, "
        "glossy, 3d render, "),
    # Gravura lavada a mao: linha de buril com aguada chapada por cima. Junta a leitura da
    # gravura com a cor que identifica o povo.
    "gravura_lavada": (
        "hand coloured engraving, engraving line work with flat watercolour wash, cream "
        "laid paper, dull ochre and umber wash, muted palette, ink outline, book plate, ",
        "oil painting, photograph, photorealistic, glossy, smooth gradient, airbrush, "
        "neon, vivid colours, "),
}


def gerar(nome, estilo, negativo):
    os.makedirs(SAIDA, exist_ok=True)
    destino = os.path.join(SAIDA, nome + ".png")
    cmd = [SD, "-m", MODELO, "-p", estilo + ASSUNTO,
           "-n", NEGATIVO_COMUM + ", " + negativo,
           "-W", "832", "-H", "1216", "--steps", "30", "--cfg-scale", "6.0",
           "-s", "1201", "-o", destino,
           "--backend", "diffusion=vulkan0", "--log-level", "warn"]
    inicio = time.time()
    r = subprocess.run(cmd, capture_output=True, text=True, errors="replace")
    segundos = time.time() - inicio
    if not os.path.exists(destino):
        print("%-16s FALHOU em %.0f s" % (nome, segundos))
        print((r.stdout or "")[-600:])
        print((r.stderr or "")[-600:])
        return ""
    print("%-16s ok %3.0f s" % (nome, segundos))
    return destino


def _fonte(tamanho):
    for caminho in (r"C:\Windows\Fonts\segoeui.ttf", r"C:\Windows\Fonts\arial.ttf"):
        if os.path.exists(caminho):
            return ImageFont.truetype(caminho, tamanho)
    return ImageFont.load_default()


def prancha(caminhos):
    # Tres colunas com o retrato nos tres tamanhos reais: 400 (tela de diplomacia), 160
    # (lista) e 62 (cartao da unidade e da cidade).
    coluna, margem, topo = 480, 40, 96
    largura = margem * 2 + coluna * len(caminhos)
    altura = topo + 400 + 32 + 160 + 32 + 62 + 56
    folha = Image.new("RGB", (largura, altura), PAPEL)
    desenho = ImageDraw.Draw(folha)
    titulo = _fonte(26)
    rotulo = _fonte(20)
    desenho.text((margem, 24), "Mesmo rosto, tres registros: 400, 160 e 62 px", font=titulo,
                 fill=TINTA)
    for i, caminho in enumerate(caminhos):
        x = margem + i * coluna
        nome = os.path.splitext(os.path.basename(caminho))[0]
        desenho.text((x, topo - 34), nome, font=rotulo, fill=TINTA)
        y = topo
        with Image.open(caminho) as im:
            im = im.convert("RGB")
            for tamanho in (400, 160, 62):
                caixa = int(tamanho * 0.685)
                quadrada = im.crop((0, 0, im.width, int(im.width * 1.46))).resize(
                    (tamanho, int(tamanho * 1.46)), Image.LANCZOS)
                topo_y = y
                centro = tamanho * 0.24
                recorte = quadrada.crop((0, int(centro), tamanho,
                                         int(centro) + caixa))
                desenho.rectangle([x, topo_y, x + tamanho, topo_y + caixa], outline=BORDA)
                folha.paste(recorte, (x, topo_y))
                y = topo_y + caixa + 32
    folha.save(PRANCHA)
    print("prancha: " + PRANCHA)


def main():
    caminhos = []
    for nome, (estilo, negativo) in REGISTROS.items():
        caminho = gerar(nome, estilo, negativo)
        if caminho:
            caminhos.append(caminho)
    if len(caminhos) == len(REGISTROS):
        prancha(caminhos)
    return 0


if __name__ == "__main__":
    sys.exit(main())
