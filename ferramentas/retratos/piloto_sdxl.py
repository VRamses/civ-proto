# -*- coding: utf-8 -*-
"""Piloto do retrato pintado por SDXL para tres lideres reais do jogo.

O que este arquivo prova: os dezesseis lideres nao sao inventados, cada um tem nome historico
(Hatshepsut, Julio Cesar, Getulio Vargas) e a ficha visual em ficha.json. O estudo de 06/12/2026
foi recusado por saturacao, entao aqui o retrato passa pela mesma trava de cor do
travar_sdxl.py antes de ir para a placa de 176x272, e a comparacao e com a placa de hoje.

Nada de imagem de entrada: a referencia historica orienta o texto, nao entra como img2img.

Uso:
    python ferramentas/retratos/piloto_sdxl.py
"""
import hashlib
import json
import os
import subprocess
import sys
import time

from PIL import Image, ImageDraw, ImageFont

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)

from travar_sdxl import ALTURA, ALVO, LARGURA, medidas, recorte, travar  # noqa: E402

SD = r"D:\IA\sd-cpp\sd-cli.exe"
MODELO = r"D:\IA\models\juggernaut-xl-v9-Q8_0.gguf"
SAIDAS = os.path.join(AQUI, "saidas")
DESTINO = os.path.join(SAIDAS, "teste-sdxl", "piloto")
PLACAS = os.path.abspath(os.path.join(AQUI, "..", "..", "assets", "retratos"))
REGISTRO = os.path.join(DESTINO, "piloto.json")

ESTILO = ("painted portrait, classical realism, oil on canvas, restrained muted palette, "
          "subdued earthen colours, low chroma, matte finish, matte skin without sheen, "
          "soft diffused north light, aged varnish, visible brushwork, head and shoulders, "
          "three quarter view facing the viewer, ")

NEGATIVO = ("oversaturated, garish colours, neon, high chroma, vivid saturated background, "
            "glossy plastic skin, shiny skin, specular highlights, airbrushed, photograph, "
            "photo, selfie, text, watermark, signature, picture frame, ornate frame, blurry, "
            "low quality, deformed, extra limbs, extra fingers, cartoon, anime, 3d render, cgi, "
            "doll, mannequin, lettering")

# id: (assunto escrito a partir da ficha e do titulo do jogo, semente)
LIDERES = {
    "rainha_do_rio": (
        "Hatshepsut, ancient Egyptian pharaoh queen, 45 years old, slender face, warm light "
        "brown skin, black straight hair pulled back, dark brown eyes, translucent linen veil "
        "over Egyptian braids with small gold beads, pale linen dress, gold ornaments, calm and "
        "severe expression", 4101),
    "general_de_ferro": (
        "Julius Caesar, Roman general, 55 years old, lean and severe face, balding with grey hair "
        "at the sides, pale tan skin, dark brown eyes, golden laurel wreath on the forehead, deep "
        "red embroidered wool toga, gold clasp, thin mouth", 4102),
    "pai_dos_pobres": (
        "Getulio Vargas, Brazilian statesman, 55 years old, full round face, light brown skin, "
        "short wavy dark hair, thin moustache, dark brown eyes, dark felt fedora with a wide brim, "
        "dark wool suit, white shirt collar, gold tie pin", 4103),
}


def gerar(assunto, semente, destino, estilo=None):
    comando = [SD, "-m", MODELO, "-p", (estilo or ESTILO) + assunto, "-n", NEGATIVO,
               "-W", "832", "-H", "1216", "--steps", "30", "--cfg-scale", "6.0",
               "-s", str(semente), "-o", destino,
               "--backend", "diffusion=vulkan0", "--log-level", "warn"]
    inicio = time.time()
    r = subprocess.run(comando, capture_output=True, text=True, errors="replace")
    if r.returncode != 0 or not os.path.exists(destino):
        print("FALHOU %s rc=%s" % (assunto[:20], r.returncode))
        print(r.stderr[-1500:])
        return None
    return round(time.time() - inicio, 1)


def main():
    os.makedirs(DESTINO, exist_ok=True)
    fonte = ImageFont.truetype("C:/Windows/Fonts/segoeui.ttf", 17)
    titulo_fonte = ImageFont.truetype("C:/Windows/Fonts/segoeui.ttf", 22)
    registros = {}
    linhas = []
    for lider, (assunto, semente) in LIDERES.items():
        bruto = os.path.join(DESTINO, "bruto_%s.png" % lider)
        if os.path.exists(bruto) and "--refazer" not in sys.argv:
            segundos = 0.0
        else:
            segundos = gerar(assunto, semente, bruto)
            if segundos is None:
                continue
        with Image.open(bruto) as im:
            antes = recorte(im)
        depois = travar(antes)
        depois.save(os.path.join(DESTINO, "travado_%s.png" % lider))
        sa, ga = medidas(antes)
        sd, gd = medidas(depois)
        with open(bruto, "rb") as arquivo:
            sha = hashlib.sha256(arquivo.read()).hexdigest()
        registros[lider] = {
            "arquivo": bruto.replace("\\", "/"),
            "sha256": sha,
            "modelo": os.path.basename(MODELO),
            "passos": 30,
            "cfg": 6.0,
            "tamanho": [832, 1216],
            "semente": semente,
            "segundos": segundos,
            "assunto": assunto,
            "saturacao_bruta": round(sa, 1),
            "saturacao_travada": round(sd, 1),
            "acima_de_25_bruta": round(ga, 1),
            "acima_de_25_travada": round(gd, 1),
            "alvo_da_trava": ALVO,
        }
        print("PILOTO %-18s %5.1fs s=%.1f -> %.1f alto=%.0f%% -> %.0f%%"
              % (lider, segundos or 0.0, sa, sd, ga, gd))
        linhas.append((lider, antes, depois))

    coluna = LARGURA + 24
    topo = 96
    prancha = Image.new("RGB", (coluna * 3 + 24, topo + len(linhas) * (ALTURA + 50) + 30),
                        (24, 22, 20))
    desenho = ImageDraw.Draw(prancha)
    desenho.text((20, 18), "Piloto SDXL nos tres lideres reais", font=titulo_fonte,
                 fill=(232, 224, 208))
    desenho.text((20, 52), "bruto, travado na faixa 28 a 68, e a placa de hoje em 176x272",
                 font=fonte, fill=(170, 160, 146))
    for i, rotulo in enumerate(["bruto", "travado", "placa de hoje"]):
        desenho.text((20 + i * coluna, topo - 26), rotulo, font=fonte, fill=(170, 160, 146))
    for j, (lider, antes, depois) in enumerate(linhas):
        y = topo + j * (ALTURA + 50)
        prancha.paste(antes, (20, y))
        prancha.paste(depois, (20 + coluna, y))
        caminho_placa = os.path.join(PLACAS, "%s.png" % lider)
        if os.path.exists(caminho_placa):
            with Image.open(caminho_placa) as placa:
                prancha.paste(recorte(placa), (20 + coluna * 2, y))
        dados = registros[lider]
        desenho.text((20, y + ALTURA + 6), "%s  s=%.1f" % (lider, dados["saturacao_bruta"]),
                     font=fonte, fill=(206, 196, 178))
        desenho.text((20 + coluna, y + ALTURA + 6), "s=%.1f" % dados["saturacao_travada"],
                     font=fonte, fill=(216, 206, 186))
    prancha.save(os.path.join(DESTINO, "prancha_piloto.png"))
    escala = 168.0 / ALTURA
    prancha.resize((int(prancha.width * escala), int(prancha.height * escala)),
                   Image.LANCZOS).save(os.path.join(DESTINO, "prancha_piloto_168.png"))
    with open(REGISTRO, "w", encoding="utf-8", newline="\n") as arquivo:
        json.dump({"lideres": registros}, arquivo, ensure_ascii=False, indent=1)
    print("prancha %s" % os.path.join(DESTINO, "prancha_piloto.png"))
    print("registro %s" % REGISTRO)


if __name__ == "__main__":
    main()
