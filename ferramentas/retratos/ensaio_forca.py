# -*- coding: utf-8 -*-
"""Ensaio de forca: quanto o img2img pode soltar a expressao sem trocar a pessoa.

O ensaio de 0,45 manteve o rosto e o chapeu, mas a expressao saiu quase parada. Aqui o mesmo
lider e o mesmo humor rodam com forca maior e uma frase de expressao mais forte, para achar
o ponto em que a raiva aparece na placa de 168 px sem o rosto virar outro.

Uso:
    python ferramentas/retratos/ensaio_forca.py                     # Jefferson, raiva
    python ferramentas/retratos/ensaio_forca.py <id> <humor> 0.6 0.75
"""
import os
import sys

from PIL import Image, ImageDraw, ImageFont

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)

from lote_expressoes import LIDERES, PREFIXO  # noqa: E402
from ensaio_humor import ENSAIO, chamar, quadrado, tela_para_img2img  # noqa: E402
from duas_tintas import duas_tintas  # noqa: E402

# Frases mais duras que as do lote: o dono quer ver a raiva, nao adivinhar.
FORTES = {
    "raiva": "furious angry expression, deep frown, bared teeth, glaring, clenched jaw, "
             "furrowed brow, hostile stare",
    "desconfiado": "narrow eyed suspicious look, sidelong glance, pursed lips, raised brow, "
                   "wary and cold",
    "amigo": "broad warm smile, laughing friendly eyes, relaxed open face, cheerful",
}
PAPEL = (245, 238, 224)


def main():
    ident = sys.argv[1] if len(sys.argv) > 1 else "senhora_das_estradas"
    humor = sys.argv[2] if len(sys.argv) > 2 else "raiva"
    forcas = [float(valor) for valor in sys.argv[3:]] or [0.6, 0.75]
    os.makedirs(ENSAIO, exist_ok=True)
    assunto, semente = LIDERES[ident]
    placa = os.path.join(AQUI, "..", "..", "assets", "retratos", "%s.png" % ident)
    inicio = os.path.join(ENSAIO, "inicio_%s.png" % ident)
    if not os.path.exists(inicio):
        tela_para_img2img(placa).save(inicio)
    pedido = PREFIXO + assunto + ", " + FORTES[humor]
    saidas = [("aprovada", placa)]
    for forca in forcas:
        bruto = os.path.join(ENSAIO, "%s__%s__f%s_bruto.png" % (ident, humor, forca))
        chapa = os.path.join(ENSAIO, "%s__%s__f%s.png" % (ident, humor, forca))
        segundos = chamar(pedido, semente, bruto, inicio=inicio, forca=forca)
        if segundos is None:
            continue
        quadrado(bruto, chapa)
        print("FORCA %s %s %.2f %.1fs" % (ident, humor, forca, segundos), flush=True)
        saidas.append(("forca %.2f" % forca, chapa))
    lado = 168
    margem = 24
    titulo = ImageFont.truetype(r"C:\Windows\Fonts\segoeuib.ttf", 22)
    rotulo = ImageFont.truetype(r"C:\Windows\Fonts\segoeui.ttf", 16)
    folha = Image.new("RGB", (margem * 2 + lado * len(saidas), margem * 2 + 40 + lado + 26), PAPEL)
    desenho = ImageDraw.Draw(folha)
    desenho.text((margem, margem), "%s, %s: forca do img2img" % (ident, humor),
                 font=titulo, fill=(31, 25, 20))
    for indice, (nome, caminho) in enumerate(saidas):
        x = margem + indice * lado
        y = margem + 40
        with Image.open(caminho) as imagem:
            folha.paste(duas_tintas(imagem.convert("RGB")).resize((lado, lado), Image.LANCZOS),
                        (x, y))
        desenho.rectangle([x, y, x + lado, y + lado], outline=(120, 106, 88))
        desenho.text((x, y + lado + 4), nome, font=rotulo, fill=(31, 25, 20))
    destino = os.path.join(ENSAIO, "forca_%s_%s.png" % (ident, humor))
    folha.save(destino)
    print("folha %s" % destino)


if __name__ == "__main__":
    main()
