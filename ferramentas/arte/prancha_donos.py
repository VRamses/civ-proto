# -*- coding: utf-8 -*-
"""As tres paletas de dono: lider no papel, peca no mapa, faixa de fronteira.

Le as tres fontes do proprio codigo, em vez de repetir os valores aqui:
  data/sim/lideres.json      campo "cor"     (retrato, diplomacia)
  scripts/main.gd            CORES_DONO       (peca, telhado, praca)
  scripts/fronteira3d.gd     CORES_DONO       (faixa de fronteira)

Se as tres concordassem, a distancia entre elas seria zero. Mede em CIE76.
"""
import json
import os
import re
import sys

from PIL import Image, ImageDraw, ImageFont

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.normpath(os.path.join(AQUI, "..", ".."))
SAIDAS = os.path.join(AQUI, "saidas")
PRANCHA = os.path.join(SAIDAS, "prancha_donos.png")

FUNDO = (20, 17, 13)
PAPEL = (245, 238, 224)
FRACO = (150, 132, 104)
CORPO = (206, 190, 162)
LINHA = (44, 36, 25)
SERIF = os.path.join(RAIZ, "assets", "ui", "fontes", "SourceSerif4-Variable.ttf")
INTER = os.path.join(RAIZ, "assets", "ui", "fontes", "Inter-Variable.ttf")


def ler_cor_de_lista(caminho, nome_da_const):
    with open(caminho, encoding="utf-8") as f:
        texto = f.read()
    inicio = texto.find("const %s := [" % nome_da_const)
    if inicio < 0:
        raise SystemExit("nao achei %s em %s" % (nome_da_const, caminho))
    fim = texto.find("]", inicio)
    bloco = texto[inicio:fim]
    cores = []
    for achado in re.finditer(r"Color\(\s*([\d.]+)\s*,\s*([\d.]+)\s*,\s*([\d.]+)", bloco):
        r, g, b = (float(achado.group(i)) for i in (1, 2, 3))
        cores.append((round(r * 255), round(g * 255), round(b * 255)))
    return cores


def hexa_para_rgb(texto):
    texto = texto.lstrip("#")
    return tuple(int(texto[i:i + 2], 16) for i in (0, 2, 4))


def linear(c):
    c = c / 255.0
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def lab(cor):
    r, g, b = (linear(c) for c in cor)
    x = (0.4124 * r + 0.3576 * g + 0.1805 * b) / 0.95047
    y = (0.2126 * r + 0.7152 * g + 0.0722 * b) / 1.0
    z = (0.0193 * r + 0.1192 * g + 0.9505 * b) / 1.08883

    def f(t):
        return t ** (1.0 / 3.0) if t > 0.008856 else 7.787 * t + 16.0 / 116.0

    fx, fy, fz = f(x), f(y), f(z)
    return (116 * fy - 16, 500 * (fx - fy), 200 * (fy - fz))


def delta_e(a, b):
    la, lb = lab(a), lab(b)
    return ((la[0] - lb[0]) ** 2 + (la[1] - lb[1]) ** 2 + (la[2] - lb[2]) ** 2) ** 0.5


def hexa(cor):
    return "#%02X%02X%02X" % cor


def fonte(caminho, tamanho):
    f = ImageFont.truetype(caminho, tamanho)
    try:
        f.set_variation_by_axes([560])
    except Exception:
        pass
    return f


def main():
    with open(os.path.join(RAIZ, "data", "sim", "lideres.json"), encoding="utf-8") as f:
        lideres = json.load(f)
    do_lider = [hexa_para_rgb(l["cor"]) for l in lideres[:6]]
    nomes = [l["nome"] for l in lideres[:6]]
    da_peca = ler_cor_de_lista(os.path.join(RAIZ, "scripts", "main.gd"), "CORES_DONO")
    da_faixa = ler_cor_de_lista(os.path.join(RAIZ, "scripts", "fronteira3d.gd"), "CORES_DONO")

    print("dono          lider      peca       faixa      dE lider-peca  dE lider-faixa")
    for i in range(6):
        print("%-13s %s  %s  %s      %5.1f          %5.1f" % (
            nomes[i], hexa(do_lider[i]), hexa(da_peca[i]), hexa(da_faixa[i]),
            delta_e(do_lider[i], da_peca[i]), delta_e(do_lider[i], da_faixa[i])))

    largura = 1000
    altura = 540
    folha = Image.new("RGB", (largura, altura), FUNDO)
    d = ImageDraw.Draw(folha)
    f_titulo = fonte(SERIF, 22)
    f_nome = fonte(INTER, 13)
    f_valor = fonte(INTER, 12)

    d.text((8, 6), "O mesmo dono tem três cores", font=f_titulo, fill=PAPEL)
    d.text((8, 34), "lido de data/sim/lideres.json, scripts/main.gd:26 e scripts/fronteira3d.gd:41",
           font=f_nome, fill=FRACO)

    linhas = (
        ("no papel, no retrato e na diplomacia", do_lider),
        ("na peça, no telhado e na praça", da_peca),
        ("na faixa de fronteira", da_faixa),
    )
    x0 = 8
    passo = 156
    altura_da_linha = 128
    for j, (rotulo, cores) in enumerate(linhas):
        y = 64 + j * altura_da_linha
        d.text((x0, y), rotulo, font=f_nome, fill=CORPO)
        for i, cor in enumerate(cores):
            x = x0 + i * passo
            d.rectangle([x, y + 20, x + 144, y + 84], fill=cor)
            d.text((x, y + 88), hexa(cor), font=f_valor, fill=PAPEL)
            if j > 0:
                salto = delta_e(do_lider[i], cor)
                d.text((x, y + 102), "ΔE %.0f do retrato" % salto,
                       font=f_valor, fill=FRACO)

    y = 64 + 3 * altura_da_linha + 4
    d.line([x0, y, largura - 8, y], fill=LINHA)
    for i, texto in enumerate((
            "Nenhuma das três tabelas conhece as outras: a peça é escura, a faixa é pastel",
            "e o retrato é outra cor ainda. ΔE acima de 20 já é outra cor para o olho, e o",
            "próprio main.gd:24 comemora 25,7 como distância mínima entre dois donos.")):
        d.text((x0, y + 10 + i * 18), texto, font=f_valor, fill=CORPO)

    folha.save(PRANCHA)
    print("prancha: %s (%dx%d)" % (PRANCHA, folha.width, folha.height))
    return 0


if __name__ == "__main__":
    sys.exit(main())
