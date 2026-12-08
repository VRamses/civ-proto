# -*- coding: utf-8 -*-
"""Chapa parada (neutra) de um lider, refeita no mesmo pipeline das chapas de humor.

O lote_expressoes gerou as tres caras de cada lider por img2img em cima da placa aprovada,
mas a placa parada continuou sendo a do lote antigo. Na rainha_do_rio isso apareceu na tela:
a parada vinha menor, mais clara e com o pontilhado de papel que o duas_tintas sabe apagar,
entao ela destoava das tres irmas na troca de humor. Este arquivo refaz so a chapa parada,
pela mesma receita (semente do lider, sem cauda de expressao, 832x1216, gravura a buril), e
devolve a medida do traco para comparar antes de instalar.

Rodar a ferramenta duas vezes sobre a mesma placa carrega o traco de novo (a rainha foi de
10,8 para 15,4 de gradiente na segunda passada, com mancha preta no queixo), entao o normal e
rodar uma vez e conferir. Para instalar uma chapa ja conferida sem gerar outra, `--arquivo`.

Uso:
    python ferramentas/retratos/base_neutra.py rainha_do_rio
    python ferramentas/retratos/base_neutra.py rainha_do_rio --de rainha_do_rio_raiva --forca 0.50
    python ferramentas/retratos/base_neutra.py rainha_do_rio --instalar
    python ferramentas/retratos/base_neutra.py rainha_do_rio --arquivo <chapa.png> --instalar

`--instalar` copia para assets/retratos/<lider>.png e carimba o md5 no enquadramento.json,
que e o arquivo versionado que a suite de retrato confere. Sem ele, a chapa fica em
saidas/expressoes/neutras/, separada do que o jogo desenha.
"""
import argparse
import hashlib
import os
import shutil
import sys
import time

import numpy as np
from PIL import Image

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)

from duas_tintas import duas_tintas  # noqa: E402
from lote_expressoes import LIDERES, PREFIXO, RAIZ, chamar, quadrado  # noqa: E402
from lote_expressoes import tela_para_img2img  # noqa: E402

RETRATOS = os.path.join(AQUI, "..", "..", "assets", "retratos")
NEUTRAS = os.path.join(RAIZ, "neutras")

# A cauda pede a cara parada. Sem ela o img2img puxa a expressao da chapa de partida.
CAUDA_NEUTRA = (", calm neutral expression, closed mouth, level gaze, no frown, quiet and "
                "severe")
NEGATIVO_EXTRA = (", angry, furious, frown, scowl, gritted teeth, bared teeth, glare, smile, "
                  "laughing, open mouth")
# Peso do traco da chapa parada no duas_tintas: o mesmo das bases do lote.
PESO = 1.0


def _md5(caminho):
    with open(caminho, "rb") as arquivo:
        return hashlib.md5(arquivo.read()).hexdigest()


def gradiente(caminho):
    """Forca media do traco na area de tinta, e a caixa da tinta.

    Numero que ja existe no estudio (docs/estudio/56-retrato-enquadrado.md): quanto maior,
    mais firme o buril. Serve para comparar chapas do mesmo lider, nao entre lideres.
    """
    v = np.asarray(Image.open(caminho).convert("L")).astype("float32")
    ys, xs = np.nonzero(v < 170.0)
    recorte = v[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    gy, gx = np.gradient(recorte)
    return float(np.sqrt(gx * gx + gy * gy).mean()), (int(xs.min()), int(xs.max()),
                                                      int(ys.min()), int(ys.max()))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("lider", choices=sorted(LIDERES))
    ap.add_argument("--de", default=None, help="placa de partida (padrao: a parada instalada)")
    ap.add_argument("--forca", type=float, default=0.65,
                    help="quanto o img2img solta da placa de partida")
    ap.add_argument("--semente", type=int, default=None)
    ap.add_argument("--arquivo", default=None,
                    help="chapa ja gerada a instalar, sem gerar outra")
    ap.add_argument("--nota", default="",
                    help="receita em uma linha, gravada no enquadramento.json")
    ap.add_argument("--instalar", action="store_true")
    args = ap.parse_args()

    assunto, semente = LIDERES[args.lider]
    semente = args.semente if args.semente is not None else semente
    os.makedirs(NEUTRAS, exist_ok=True)

    if args.arquivo:
        final = args.arquivo
        if not os.path.exists(final):
            raise SystemExit("chapa nao existe: %s" % final)
        g_final, caixa_final = gradiente(final)
        print("chapa    %s  gradiente %.3f  tinta %s" % (os.path.basename(final), g_final,
                                                         caixa_final), flush=True)
        receita = {"arquivo": os.path.basename(final), "semente": semente, "via": "arquivo"}
    else:
        partida = os.path.join(RETRATOS, "%s.png" % (args.de or args.lider))
        if not os.path.exists(partida):
            raise SystemExit("placa de partida nao existe: %s" % partida)
        g_partida, caixa_partida = gradiente(partida)

        tela = os.path.join(NEUTRAS, "inicio_%s.png" % args.lider)
        tela_para_img2img(partida).save(tela)
        bruto = os.path.join(NEUTRAS, "bruto_%s.png" % args.lider)
        quad = os.path.join(NEUTRAS, "%s__quad.png" % args.lider)
        final = os.path.join(NEUTRAS, "%s.png" % args.lider)

        print("partida %s  gradiente %.3f  tinta %s" % (os.path.basename(partida), g_partida,
                                                        caixa_partida), flush=True)
        # O negativo extra entra no modulo que o chamar() le, para nao repetir aqui a linha de
        # comando do sd-cli.
        import lote_expressoes
        import piloto_sdxl
        original = lote_expressoes.NEGATIVO
        lote_expressoes.NEGATIVO = piloto_sdxl.NEGATIVO + NEGATIVO_EXTRA
        try:
            segundos = chamar(PREFIXO + assunto + CAUDA_NEUTRA, semente, bruto, inicio=tela,
                              forca=args.forca)
        finally:
            lote_expressoes.NEGATIVO = original
        if segundos is None:
            raise SystemExit("o sd-cli falhou")
        quadrado(bruto, quad)
        duas_tintas(Image.open(quad).convert("RGB"), PESO).save(final)
        g_final, caixa_final = gradiente(final)
        print("nova    %s  gradiente %.3f  tinta %s  %.1fs" % (os.path.basename(final), g_final,
                                                               caixa_final, segundos), flush=True)
        print("traco %.0f%% da partida" % (100.0 * g_final / g_partida), flush=True)
        receita = {"arquivo": os.path.basename(final), "semente": semente,
                   "forca": args.forca, "partida": os.path.basename(partida),
                   "gradiente_partida": round(g_partida, 3)}

    if not args.instalar:
        print("nao instalada; conferir %s e rodar de novo com --instalar" % final, flush=True)
        return
    with Image.open(final) as chapa:
        if chapa.size != (512, 512):
            raise SystemExit("chapa fora do padrao: %s" % (chapa.size,))
    destino = os.path.join(RETRATOS, "%s.png" % args.lider)
    shutil.copyfile(final, destino)
    # O carimbo e a prova de procedencia da suite: quem instala a placa escreve o md5, como o
    # enquadrar.py faz com as placas enquadradas por ele.
    from enquadrar import carimbo, carregar_medidas, gravar_medidas
    medidas = carregar_medidas()
    carimbo(medidas, args.lider, destino)
    receita.update({"gradiente": round(g_final, 3), "tinta": list(caixa_final)})
    if args.nota:
        receita["nota"] = args.nota
    medidas[args.lider]["base_neutra"] = receita
    gravar_medidas(medidas)
    print("instalada em %s, carimbo %s" % (destino, _md5(destino)[:8]), flush=True)


if __name__ == "__main__":
    inicio = time.time()
    main()
    print("total %.0fs" % (time.time() - inicio))
