# -*- coding: utf-8 -*-
"""Mede a paleta de cada tela do jogo e monta a prancha dos registros.

A pergunta que este script responde com numero: quantas linguagens de cor diferentes
aparecem no mesmo jogo. Ele nao julga bonito, so conta.

Para cada captura em ferramentas/arte/saidas:
  - paleta dominante (mediana de 8 cores) com o hex e a fatia de area;
  - saturacao e valor medios do quadro inteiro;
  - quantas familias de matiz passam de 3% da area (o numero da colcha de retalhos).
"""
import os
import sys

from PIL import Image, ImageDraw, ImageFont, ImageStat

AQUI = os.path.dirname(os.path.abspath(__file__))
SAIDAS = os.path.join(AQUI, "saidas")
PRANCHA = os.path.join(SAIDAS, "prancha_registros.png")

TELAS = [
    ("tela_jogo.png", "Mapa aberto"),
    ("tela_vila.png", "Vila em close"),
    ("tela_cidade.png", "Painel de cidade"),
    ("tela_tecnologia.png", "Arvore de tecnologia"),
    ("tela_lista.png", "Lista de unidades"),
    ("tela_combate.png", "Combate"),
    ("tela_menu.png", "Menu"),
]

FAMILIAS = 12          # baldes de matiz de 30 graus
PISO_DA_FAMILIA = 0.03  # uma familia so conta se ocupar 3% da area


def _font(tamanho, peso=560):
    caminho = os.path.normpath(os.path.join(
        AQUI, "..", "..", "assets", "ui", "fontes", "Inter-Variable.ttf"))
    fonte = ImageFont.truetype(caminho, tamanho)
    try:
        fonte.set_variation_by_axes([peso])
    except Exception:
        pass
    return fonte


def paleta(im, cores=8):
    pequena = im.convert("RGB").resize((240, 135), Image.LANCZOS)
    quantizada = pequena.quantize(colors=cores, method=Image.MEDIANCUT, dither=0)
    usadas = quantizada.getcolors()
    total = float(sum(n for n, _ in usadas))
    saida = []
    for n, indice in sorted(usadas, reverse=True):
        r, g, b = quantizada.getpalette()[indice * 3:indice * 3 + 3]
        saida.append(((r, g, b), n / total))
    return saida


def familias_de_matiz(im):
    pequena = im.convert("RGB").resize((240, 135), Image.LANCZOS)
    hsv = pequena.convert("HSV")
    h, s, v = hsv.split()
    hist_h = h.histogram()
    hist_s = s.histogram()
    baldes = [0] * FAMILIAS
    total = 0
    for matiz in range(256):
        peso = hist_h[matiz]
        if peso == 0:
            continue
        # pixel quase cinza nao tem matiz: nao entra como familia de cor
        if hist_s[matiz] < 40:
            continue
        baldes[int(matiz * FAMILIAS / 256)] += peso
        total += peso
    if total == 0:
        return 0, []
    cheias = [(i, q / float(total)) for i, q in enumerate(baldes)
              if q / float(total) >= PISO_DA_FAMILIA]
    return len(cheias), cheias


def medir(caminho):
    with Image.open(caminho) as im:
        im = im.convert("RGB")
        hsv = ImageStat.Stat(im.convert("HSV")).mean
        valor = ImageStat.Stat(im.convert("L")).mean[0]
        return {
            "paleta": paleta(im),
            "saturacao": hsv[1],
            "matiz": hsv[0],
            "valor": valor,
            "familias": familias_de_matiz(im)[0],
        }


def hexa(cor):
    return "#%02X%02X%02X" % cor


def prancha(linhas):
    largura, altura = 480, 270
    caixa = 128
    colunas = 2
    passo_x = largura + 24
    passo_y = altura + caixa + 20
    linhas_n = (len(linhas) + colunas - 1) // colunas
    folha = Image.new("RGB", (colunas * passo_x + 24, linhas_n * passo_y + 40),
                      (24, 20, 16))
    desenho = ImageDraw.Draw(folha)
    fonte_nome = _font(15, 640)
    fonte_hex = _font(11, 520)
    fonte_num = _font(12, 500)
    for i, (nome, dados, caminho) in enumerate(linhas):
        coluna, linha = i % colunas, i // colunas
        x = 24 + coluna * passo_x
        y = 32 + linha * passo_y
        with Image.open(caminho) as im:
            quadro = im.convert("RGB").resize((largura, altura), Image.LANCZOS)
        folha.paste(quadro, (x, y))
        desenho.text((x, y + altura + 8), nome, font=fonte_nome, fill=(245, 238, 224))
        texto = "sat %d   valor %d   familias de matiz %d" % (
            round(dados["saturacao"]), round(dados["valor"] / 2.55), dados["familias"])
        desenho.text((x, y + altura + 28), texto, font=fonte_num, fill=(150, 132, 104))
        for j, (cor, fatia) in enumerate(dados["paleta"][:6]):
            cx = x + j * 80
            cy = y + altura + 50
            desenho.rectangle([cx, cy, cx + 72, cy + 40], fill=cor)
            desenho.text((cx, cy + 44), hexa(cor), font=fonte_hex, fill=(196, 180, 152))
            desenho.text((cx, cy + 58), "%d%%" % round(fatia * 100), font=fonte_hex,
                         fill=(120, 106, 84))
    folha.save(PRANCHA)
    print("prancha: %s (%dx%d)" % (PRANCHA, folha.width, folha.height))


def main():
    linhas = []
    for arquivo, nome in TELAS:
        caminho = os.path.join(SAIDAS, arquivo)
        if not os.path.exists(caminho):
            print("falta %s" % caminho)
            continue
        dados = medir(caminho)
        linhas.append((nome, dados, caminho))
        topo = "  ".join("%s %d%%" % (hexa(c), round(f * 100)) for c, f in dados["paleta"][:4])
        print("%-20s sat %3d  valor %3d  familias %d   %s" % (
            nome, round(dados["saturacao"]), round(dados["valor"] / 2.55),
            dados["familias"], topo))
    if linhas:
        prancha(linhas)
    return 0


if __name__ == "__main__":
    sys.exit(main())
