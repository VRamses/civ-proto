# -*- coding: utf-8 -*-
"""Aplica cada registro de retrato na tela de diplomacia real e monta a prancha.

A tela de fundo e a captura de verdade do jogo (--diplomacia em 1600x900), nao um desenho
de como ela seria. O que este arquivo acrescenta e so a moldura do retrato: o cartao do
dossie ja ocupa 200..1398 e sobra a cortina a esquerda, onde o retrato cabe em 188x264
sem empurrar nenhuma linha do cartao.

Uso:
    python ferramentas/retratos/montar_mockup_diplomacia.py
"""
import os
import sys

from PIL import Image, ImageDraw, ImageFont, ImageOps

AQUI = os.path.dirname(os.path.abspath(__file__))
SAIDAS = os.path.join(AQUI, "saidas")
FUNDO = os.path.join(SAIDAS, "ui_diplomacia.png")
PRANCHA = os.path.join(SAIDAS, "prancha_diplomacia.png")
FONTE_INTER = r"..\..\assets\ui\fontes\Inter-Variable.ttf"

# Cores do jogo, lidas da captura e de scripts/tema.gd.
PAPEL = (245, 238, 224)
CARTAO_ALTO = (249, 247, 241)
TINTA = (31, 22, 13)
BORDA = (58, 46, 28)
FRACO = (123, 99, 66)
COR_DO_POVO = (69, 196, 192)   # #45C4C0, "cor" do Egito em data/sim/lideres.json

# Retangulo medido do cartao na captura de 1600x900.
CARTAO_X0, CARTAO_X1 = 201, 1398
CARTAO_Y0, CARTAO_Y1 = 153, 747

MOLDURA_L = 188
RECHEIO = 6
IMAGEM_L = MOLDURA_L - 2 * RECHEIO
IMAGEM_A = 272
RODAPE = 34
MOLDURA_A = RECHEIO + IMAGEM_A + RODAPE
# Mesmo raio do cartao do dossie (scripts/tema.gd, RAIO_CARTAO).
RAIO = 8
RAIO_FOTO = 4

OPCOES = [
    ("A", "iluminura como saiu (saturacao 131)", "registros/iluminura.png"),
    ("A'", "a mesma arte com a paleta travada no papel", "registros/iluminura_travada.png"),
    ("B", "oleo realista, o que estava sendo gerado", "hatshepsut.png"),
    ("C", "gravura a buril, sem cor", "registros/gravura.png"),
]


def paleta_travada(origem, destino, forca=0.45, lavagem=0.28):
    """Aproxima o que uma paleta travada faria com a iluminura, sem passar pela GPU.

    Nao e o render final: e a mesma arte com a saturacao cortada e um banho de tinta e
    papel por cima, para medir o quanto a cor estava gritando dentro do cartao.
    """
    with Image.open(origem) as im:
        h, s, v = im.convert("RGB").convert("HSV").split()
    s = s.point(lambda x: int(round(x * forca)))
    contida = Image.merge("HSV", (h, s, v)).convert("RGB")
    duotone = ImageOps.colorize(contida.convert("L"), TINTA, PAPEL)
    Image.blend(contida, duotone, lavagem).save(destino)


def _inter(tamanho, peso=600):
    caminho = os.path.normpath(os.path.join(AQUI, FONTE_INTER))
    fonte = ImageFont.truetype(caminho, tamanho)
    try:
        fonte.set_variation_by_axes([peso])
    except Exception:
        pass
    return fonte


def recorte(caminho, largura, altura):
    """Crop de cabeca e ombros no aspecto pedido, sem esticar o rosto."""
    with Image.open(caminho) as im:
        im = im.convert("RGB")
        alvo = largura / float(altura)
        largura_corte = im.width
        altura_corte = int(round(largura_corte / alvo))
        if altura_corte > im.height:
            altura_corte = im.height
            largura_corte = int(round(altura_corte * alvo))
        esquerda = (im.width - largura_corte) // 2
        topo = max(0, int(im.height * 0.02))
        if topo + altura_corte > im.height:
            topo = im.height - altura_corte
        return im.crop((esquerda, topo, esquerda + largura_corte, topo + altura_corte)).resize(
            (largura, altura), Image.LANCZOS)


def aplicar(rotulo, caminho_retrato, destino):
    fundo = Image.open(FUNDO).convert("RGB")
    x0 = CARTAO_X0 - 8 - MOLDURA_L
    # Alinhado ao topo do cartao: a placa do retrato e o dossie sao duas pecas da mesma
    # tela, entao comecam na mesma linha.
    y0 = CARTAO_Y0 + 8

    desenho = ImageDraw.Draw(fundo)
    # Sombra curta: o painel esta sobre a cortina escura e sem ela flutua.
    desenho.rounded_rectangle([x0 + 4, y0 + 5, x0 + MOLDURA_L - 1 + 4,
                               y0 + MOLDURA_A - 1 + 5], radius=RAIO, fill=(14, 11, 8))
    # A placa e desenhada fora do fundo para poder recortar o canto arredondado e a foto
    # de uma vez: colar a foto direto no fundo deixava o canto dela quadrado dentro de uma
    # moldura redonda, e isso aparece a 62 px tanto quanto a 400.
    placa = Image.new("RGB", (MOLDURA_L, MOLDURA_A), PAPEL)
    mascara = Image.new("L", (MOLDURA_L, MOLDURA_A), 0)
    ImageDraw.Draw(mascara).rounded_rectangle([0, 0, MOLDURA_L - 1, MOLDURA_A - 1],
                                              radius=RAIO, fill=255)
    foto = recorte(caminho_retrato, IMAGEM_L, IMAGEM_A)
    mascara_foto = Image.new("L", (IMAGEM_L, IMAGEM_A), 0)
    ImageDraw.Draw(mascara_foto).rounded_rectangle([0, 0, IMAGEM_L - 1, IMAGEM_A - 1],
                                                   radius=RAIO_FOTO, fill=255)
    placa.paste(foto, (RECHEIO, RECHEIO), mascara_foto)
    desenho_placa = ImageDraw.Draw(placa)
    desenho_placa.rounded_rectangle([0, 0, MOLDURA_L - 1, MOLDURA_A - 1], radius=RAIO,
                                    outline=BORDA)
    # Faixa da cor do povo na lateral: e ela que liga o retrato ao Egito no resto da tela.
    desenho_placa.rectangle([0, RAIO, 3, MOLDURA_A - RAIO], fill=COR_DO_POVO)
    base_y = RECHEIO + IMAGEM_A + 10
    desenho_placa.rectangle([RECHEIO, base_y + 5, RECHEIO + 18, base_y + 8],
                            fill=COR_DO_POVO)
    fonte = _inter(13, 640)
    # Nome do povo com espacamento manual: o PIL nao tem letter-spacing.
    cursor = RECHEIO + 26
    for letra in "EGITO":
        desenho_placa.text((cursor, base_y), letra, font=fonte, fill=TINTA)
        cursor += desenho_placa.textlength(letra, font=fonte) + 1.6
    fundo.paste(placa, (x0, y0), mascara)
    fundo.save(destino)
    print("%s  %s" % (rotulo, destino))
    return destino


def prancha(paineis):
    """Grade 2x2: os quatro paineis cabem numa imagem que da para ler de uma vez."""
    escala = 0.64
    largura = int(858 * escala)
    altura_painel = int(650 * escala)
    passo_y = altura_painel + 40
    colunas = 2
    linhas = (len(paineis) + colunas - 1) // colunas
    FUNDO_FOLHA = (28, 23, 17)
    folha = Image.new("RGB", (colunas * largura + (colunas + 1) * 20, linhas * passo_y + 24),
                      FUNDO_FOLHA)
    desenho = ImageDraw.Draw(folha)
    fonte = _inter(17, 620)
    for i, caminho in enumerate(paineis):
        coluna, linha = i % colunas, i // colunas
        x = 20 + coluna * (largura + 20)
        y = 24 + linha * passo_y
        letra, texto = OPCOES[i][0], OPCOES[i][1]
        desenho.text((x, y), "%s · %s" % (letra, texto), font=fonte, fill=PAPEL)
        with Image.open(caminho) as im:
            # 858 e o fim da coluna de texto: a faixa "neutro" fecha em 844 e a placa de
            # acoes comeca em 864. Cortar antes de 858 cortaria a palavra ao meio.
            pedaco = im.convert("RGB").crop((0, 130, 858, 780))
        folha.paste(pedaco.resize((largura, altura_painel), Image.LANCZOS), (x, y + 28))
    folha.save(PRANCHA)
    print("prancha: %s (%dx%d)" % (PRANCHA, folha.width, folha.height))


def main():
    origem_a = os.path.join(SAIDAS, "registros", "iluminura.png")
    travada = os.path.join(SAIDAS, "registros", "iluminura_travada.png")
    if os.path.exists(origem_a):
        paleta_travada(origem_a, travada)
        print("A travada: %s" % travada)

    caminhos = []
    for letra, texto, relativo in OPCOES:
        origem = os.path.join(SAIDAS, relativo.replace("/", os.sep))
        if not os.path.exists(origem):
            print("falta %s" % origem)
            continue
        nome = letra.lower().replace("'", "_travada")
        caminhos.append(aplicar(letra, origem,
                                os.path.join(SAIDAS, "mock_%s.png" % nome)))
    if len(caminhos) == len(OPCOES):
        prancha(caminhos)
    return 0


if __name__ == "__main__":
    sys.exit(main())
