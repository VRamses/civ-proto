# -*- coding: utf-8 -*-
"""Ensaio de humor: mesma pessoa, expressao diferente. Compara duas receitas.

O lote de humor saiu com semente propria (5100, 5200, 5300 mais a posicao), e por isso cada
placa virou um rosto diferente do retrato parado: chapeu que muda de forma, turba de outro
tamanho, bigode que aparece e some. Este ensaio mede duas formas de segurar a identidade:

  A  mesma semente do retrato parado, com a frase de expressao acrescentada no fim do pedido
  B  img2img a partir da propria placa aprovada, com forca baixa, para o desenho nao fugir

Roda um lider e dois humores em cada receita, monta uma folha no tamanho da placa (168 px) e
nao toca em assets/retratos.

Uso:
    python ferramentas/retratos/ensaio_humor.py                 # Jefferson, raiva e amigo
    python ferramentas/retratos/ensaio_humor.py <id> <humor> ...
"""
import os
import sys
import time

from PIL import Image, ImageDraw, ImageFont

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)

from piloto_sdxl import MODELO, SD, NEGATIVO  # noqa: E402
from piloto_sdxl_v2 import ESTILO_GRAVURA  # noqa: E402
from lote_expressoes import HUMORES, LIDERES, PREFIXO  # noqa: E402
from duas_tintas import duas_tintas  # noqa: E402

RAIZ = os.path.dirname(AQUI)
ENSAIO = os.path.join(AQUI, "saidas", "ensaio")

LADO = 512
FORCA = 0.45
PAPEL = (245, 238, 224)


def placa_do_jogo(ident):
    return os.path.join(AQUI, "..", "..", "assets", "retratos", "%s.png" % ident)


def tela_para_img2img(caminho_placa):
    """Leva a placa quadrada para o quadro de 832x1216 do gerador, no mesmo enquadramento.

    O lote recorta o quadrado pelo alto da imagem de 832x1216, entao a placa e o topo do
    quadro: colar a placa no alto do quadro devolve o enquadramento original, e o recorte do
    fim cai no mesmo lugar. O resto do quadro vira papel.
    """
    tela = Image.new("RGB", (832, 1216), PAPEL)
    with Image.open(caminho_placa) as placa:
        tela.paste(placa.convert("RGB").resize((832, 832), Image.LANCZOS), (0, 0))
    return tela


def chamar(pedido, semente, destino, inicio=None, forca=None):
    comando = [SD, "-m", MODELO, "-p", ESTILO_GRAVURA + pedido, "-n", NEGATIVO,
               "-W", "832", "-H", "1216", "--steps", "30", "--cfg-scale", "6.0",
               "-s", str(semente), "-o", destino,
               "--backend", "diffusion=vulkan0", "--log-level", "warn"]
    if inicio:
        comando += ["-i", inicio, "--strength", str(forca if forca is not None else FORCA)]
    relogio = time.time()
    import subprocess
    r = subprocess.run(comando, capture_output=True, text=True, errors="replace")
    if r.returncode != 0 or not os.path.exists(destino):
        print("FALHOU rc=%s %s" % (r.returncode, r.stderr[-800:]))
        return None
    return round(time.time() - relogio, 1)


def quadrado(bruto, destino):
    with Image.open(bruto) as im:
        im = im.convert("RGB")
        if im.width >= im.height:
            esquerda = (im.width - im.height) // 2
            caixa = (esquerda, 0, esquerda + im.height, im.height)
        else:
            caixa = (0, 0, im.width, im.width)
        im.crop(caixa).resize((LADO, LADO), Image.LANCZOS).save(destino)


def main():
    ident = sys.argv[1] if len(sys.argv) > 1 else "senhora_das_estradas"
    humores = sys.argv[2:] or ["raiva", "amigo"]
    os.makedirs(ENSAIO, exist_ok=True)
    assunto, semente = LIDERES[ident]
    placa = placa_do_jogo(ident)
    if not os.path.exists(placa):
        print("sem placa aprovada em %s" % placa)
        return
    inicio = os.path.join(ENSAIO, "inicio_%s.png" % ident)
    tela_para_img2img(placa).save(inicio)
    saidas = [("aprovada", placa)]
    for humor in humores:
        cauda = HUMORES[humor][0]
        pedido = PREFIXO + assunto + ", " + cauda
        for receita in ("mesma", "img2img"):
            bruto = os.path.join(ENSAIO, "%s__%s__%s_bruto.png" % (ident, humor, receita))
            quad = os.path.join(ENSAIO, "%s__%s__%s.png" % (ident, humor, receita))
            segundos = chamar(pedido, semente, bruto,
                              inicio=inicio if receita == "img2img" else None)
            if segundos is None:
                continue
            quadrado(bruto, quad)
            print("ENSAIO %s %s %s %.1fs" % (ident, humor, receita, segundos), flush=True)
            saidas.append(("%s %s" % (humor, receita), quad))
    folha_de_comparacao(ident, saidas)


def folha_de_comparacao(ident, saidas):
    lado = 168
    margem = 24
    titulo = ImageFont.truetype(r"C:\Windows\Fonts\segoeuib.ttf", 22)
    rotulo = ImageFont.truetype(r"C:\Windows\Fonts\segoeui.ttf", 16)
    largura = margem * 2 + lado * len(saidas)
    folha = Image.new("RGB", (largura, margem * 2 + 40 + lado + 26), PAPEL)
    desenho = ImageDraw.Draw(folha)
    desenho.text((margem, margem), "%s: mesma pessoa, expressao diferente" % ident,
                 font=titulo, fill=(31, 25, 20))
    for indice, (nome, caminho) in enumerate(saidas):
        x = margem + indice * lado
        y = margem + 40
        with Image.open(caminho) as imagem:
            folha.paste(duas_tintas(imagem.convert("RGB")).resize((lado, lado), Image.LANCZOS),
                        (x, y))
        desenho.rectangle([x, y, x + lado, y + lado], outline=(120, 106, 88))
        desenho.text((x, y + lado + 4), nome, font=rotulo, fill=(31, 25, 20))
    destino = os.path.join(ENSAIO, "comparacao_%s.png" % ident)
    folha.save(destino)
    print("folha %s" % destino)


if __name__ == "__main__":
    main()
