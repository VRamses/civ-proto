# -*- coding: utf-8 -*-
"""Refaz o bruto de um lider a partir da foto historica, por img2img.

O lote de 07/12/2026 escrevia o lider so por texto. Em onze dos dezesseis o rosto saiu o que
o pedido descrevia, mas em cinco a cara ficou de outra pessoa: o Getulio Vargas saiu um senhor
generico de chapeu, e o dono apontou a diferenca com a foto de 1930 (turno 59). Texto nao
carrega semelhanca; a foto carrega.

Aqui a foto entra como imagem de inicio do img2img: o modelo mantem a estrutura do rosto e
reescreve o resto no estilo de gravura do lote, com a forca medindo o quanto ele solta. Forca
baixa demais devolve fotografia com veu de buril; alta demais troca a cara. A faixa util fica
entre 0,60 e 0,80, e cada candidato vai para saidas/lote/candidatos com a forca no nome.

Uso:
    python ferramentas/retratos/retrato_da_foto.py --lider pai_dos_pobres --forcas 0.6 0.7 0.8
    python ferramentas/retratos/retrato_da_foto.py --lider pai_dos_pobres --forca 0.7 --semente 4711
"""
from __future__ import annotations

import os
import subprocess
import sys
import time

import cv2
from PIL import Image

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)

from piloto_sdxl import MODELO, NEGATIVO  # noqa: E402
from piloto_sdxl_v2 import ESTILO_GRAVURA  # noqa: E402

SD = r"D:\IA\sd-cpp\sd-cli.exe"
LOTE = os.path.join(AQUI, "saidas", "lote")
FOTOS = os.path.join(AQUI, "base", "fotos")
CANDIDATOS = os.path.join(LOTE, "candidatos")
LARGURA, ALTURA = 832, 1216
PAPEL = (245, 238, 224)

# id do lider: (arquivo da foto, assunto). O assunto repete a ficha do lote_16 para o estilo e
# o guarda-roupa continuarem os mesmos; o que muda e a cara, que vem da foto.
FOTOS_E_ASSUNTOS = {
    "pai_dos_pobres": (
        "getulio-vargas.jpg",
        "Getulio Vargas, Brazilian statesman, 55 years old, full round face with heavy jowls, "
        "thinning dark hair combed back, thin moustache, thick dark eyebrows, dark brown eyes, "
        "dark wool suit, white wing collar and bow tie, ceremonial sash with a star medal, "
        "composed and severe expression"),
}


def tela(caminho_foto):
    """Leva a foto para o quadro de 832x1216 cobrindo o quadro inteiro, sem distorcer."""
    with Image.open(caminho_foto) as foto:
        foto = foto.convert("RGB")
        escala = max(LARGURA / float(foto.width), ALTURA / float(foto.height))
        nova = (max(LARGURA, int(round(foto.width * escala))),
                max(ALTURA, int(round(foto.height * escala))))
        reduziida = foto.resize(nova, Image.LANCZOS)
        esquerda = (reduziida.width - LARGURA) // 2
        topo = (reduziida.height - ALTURA) // 2
        return reduziida.crop((esquerda, topo, esquerda + LARGURA, topo + ALTURA))


def sobre_papel(tela_foto):
    """Troca a parede escura da foto por papel, antes do img2img.

    A foto de estudio tem fundo quase preto, e o img2img obedece o inicio: com a parede escura
    o bruto sai com fundo escuro, e a placa fica uma chapa negra entre quinze de papel. A troca
    aqui e grosseira de proposito: escuro e sem detalhe vira papel, o contorno fica serrilhado,
    e o proprio img2img repinta a serra quando a forca passa de 0,6. Foi assim que o casaco
    preto se dissolveu no papel em vez de virar um recorte colado.
    """
    import numpy as np
    a = np.asarray(tela_foto, dtype=np.float32)
    lum = a[..., 0] * 0.299 + a[..., 1] * 0.587 + a[..., 2] * 0.114
    media = cv2.blur(lum, (15, 15))
    quadrado = cv2.blur(lum * lum, (15, 15))
    desvio = np.sqrt(np.maximum(quadrado - media * media, 0))
    parede = ((lum < 70) & (desvio < 9)).astype(np.float32)
    parede = cv2.GaussianBlur(parede, (9, 9), 0)[..., None]
    papel = np.array(PAPEL, np.float32)[None, None, :]
    return Image.fromarray(np.clip(a * (1.0 - parede) + papel * parede, 0, 255).astype(np.uint8))


def chamar(assunto, inicio, forca, semente, destino):
    comando = [SD, "-m", MODELO, "-p", ESTILO_GRAVURA + assunto, "-n", NEGATIVO,
               "-W", str(LARGURA), "-H", str(ALTURA), "--steps", "30", "--cfg-scale", "6.0",
               "-s", str(semente), "-o", destino,
               "--backend", "diffusion=vulkan0", "--log-level", "warn"]
    if inicio:
        comando += ["-i", inicio, "--strength", str(forca)]
    relogio = time.time()
    r = subprocess.run(comando, capture_output=True, text=True, errors="replace")
    if r.returncode != 0 or not os.path.exists(destino):
        print("FALHOU rc=%s %s" % (r.returncode, r.stderr[-600:]), flush=True)
        return None
    return round(time.time() - relogio, 1)


def main():
    argumentos = sys.argv[1:]
    lider = "pai_dos_pobres"
    if "--lider" in argumentos:
        lider = argumentos[argumentos.index("--lider") + 1]
    semente = 4316
    if "--semente" in argumentos:
        semente = int(argumentos[argumentos.index("--semente") + 1])
    # O assunto por texto atrapalha a semelhanca: com "thin moustache, thick dark eyebrows" o
    # modelo desenha um bigode de opereta e troca a cara. Sem nenhum traco de rosto, a foto manda
    # e o estilo so encosta o buril.
    assunto = None
    if "--assunto" in argumentos:
        assunto = argumentos[argumentos.index("--assunto") + 1]
    if "--forcas" in argumentos:
        inicio = argumentos.index("--forcas") + 1
        forcas = []
        for valor in argumentos[inicio:]:
            if valor.startswith("--"):
                break
            forcas.append(float(valor))
    elif "--forca" in argumentos:
        forcas = [float(argumentos[argumentos.index("--forca") + 1])]
    else:
        forcas = [0.65, 0.75]

    foto, assunto_do_lote = FOTOS_E_ASSUNTOS[lider]
    if assunto is None:
        assunto = assunto_do_lote
    os.makedirs(CANDIDATOS, exist_ok=True)
    entrada = os.path.join(CANDIDATOS, "%s__foto.png" % lider)
    base = tela(os.path.join(FOTOS, foto))
    sobre_papel(base).save(entrada)
    print("entrada %s" % entrada, flush=True)
    for forca in forcas:
        nome = "%s__forca%.2f_s%d%s.png" % (lider, forca, semente,
                                            "" if assunto == assunto_do_lote else "_limpo")
        destino = os.path.join(CANDIDATOS, nome)
        segundos = chamar(assunto, entrada, forca, semente, destino)
        print("CANDIDATO %s %ss" % (nome, segundos), flush=True)


if __name__ == "__main__":
    main()
