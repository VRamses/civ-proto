# -*- coding: utf-8 -*-
"""Enquadra a placa do retrato pelo busto inteiro, com margem de papel.

O lote de 07/12/2026 gerava em 832x1216 e recortava o quadrado pelo alto do quadro. Como o
busto ocupa quase os 832 px de largura, o quadrado terminava no queixo: a coroa ficava a 3%
da borda de cima e o queixo era a ultima linha da placa. Na tela o rosto lia como cortado, e o
dono reclamou com razao (turno 58).

A correcao nao precisa de placa nova: o bruto de 832x1216 tem o busto inteiro. Este arquivo
mede a cabeca no bruto (topo da coroa, queixo, centro), reduz o bruto o bastante para o busto
caber com 10% de papel acima da coroa (FRACAO_DO_BUSTO 0,78), e completa o resto do quadrado
com o tom da parede medido linha a linha e coluna a coluna nas bordas do proprio bruto, entao
o fundo em volta continua sendo a parede da gravura, sem cartao colado nem emenda de cor
chapada. Bruto com fundo liso dispensa o preenchimento e fica so a margem de papel.

Depois do quadro pronto vem a reducao para 512, a trava de cor e a conversao para duas tintas;
quem escreve em assets/retratos/ e o --instalar, e so ele. As medidas de enquadramento de cada
lider ficam em ferramentas/retratos/enquadramento.json, versionado, e sao o contrato que a
suite tools/teste_retrato.gd cobra.

Uso:
    python ferramentas/retratos/enquadrar.py --medir     # so mede os 16 brutos
    python ferramentas/retratos/enquadrar.py --instalar  # grava as 16 placas do jogo
    python ferramentas/retratos/enquadrar.py --folha     # prancha antes e depois
    python ferramentas/retratos/enquadrar.py --quads     # grava as placas em saidas/
"""
from __future__ import annotations

import hashlib
import json
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)

LOTE = os.path.join(AQUI, "saidas", "lote")
EXPRESSOES = os.path.join(AQUI, "saidas", "expressoes")
ASSETS = os.path.join(AQUI, "..", "..", "assets", "retratos")
FOLHA = os.path.join(AQUI, "saidas", "lote", "enquadramento.png")
# As medidas do enquadramento vao para um arquivo versionado, fora de saidas/: e o contrato que
# a suite de retrato le (coroa com ar e queixo dentro do quadro). Em saidas/ o .gitignore
# apagaria a prova.
MEDIDAS = os.path.join(AQUI, "enquadramento.json")

from duas_tintas import duas_tintas  # noqa: E402
from travar_sdxl import travar  # noqa: E402

LADO = 832
PLACA = 512
# Quanto do lado do quadro o busto (coroa ao queixo) ocupa. 0,72 com 8% de papel acima da coroa
# poe o queixo em 0,80 do lado: sobra pescoco e ombro abaixo dele, que e o que faz o rosto ler
# como rosto. Na primeira tentativa a fracao era 0,78 com o queixo medido errado e a placa
# terminava na boca (reclamação do dono no turno 59). O busto do bruto continua para baixo e
# sangra na borda de baixo de proposito, como num retrato.
FRACAO_DO_BUSTO = 0.72
MARGEM_DE_CIMA = 0.08
# Tinta 12% mais escura que o fundo: a parede dos brutos fica de 4 a 10% abaixo do papel, o
# rosto e o adorno ficam bem abaixo disso.
LIMIAR = 0.12
# Abaixo desta fracao da largura maxima a linha e pescoco, nao cabeca: e o que separa o queixo
# das orelhas e do colar.
FRACAO_DO_PESCOCO = 0.30

ESPELHAR = {"general_de_ferro", "guardia_do_bosque"}
FONTE = ImageFont.truetype(r"C:\Windows\Fonts\segoeui.ttf", 20)
TINTA_TEXTO = (31, 25, 20)

# Topo da coroa e queixo lidos na regua_queixos2.png, regua de 1:1 recortada em volta do rosto
# com o valor em px do bruto impresso em cada linha. A regua anterior era uma reducao do bruto
# com as linhas ja em px do bruto, e por isso todo queixo saiu cerca de 20% acima do lugar: a
# placa terminava na boca. O queixo daqui e o fim da massa do queixo, barba incluida, e o da
# deteccao automatica do rosto (YuNet) serve de conferencia, nao de fonte: a caixa do detector
# fecha acima do queixo. Queixo a mais aqui so encolhe o busto dentro do quadro, nunca corta.
MEDIDO = {
    "arauto_do_templo": (30, 770),
    "defensor_da_ilha": (46, 845),
    "forjador_do_vale": (81, 665),
    "general_de_ferro": (44, 700),
    "guardia_do_bosque": (20, 845),
    "imperador_do_estandarte": (49, 690),
    "mestre_dos_astros": (46, 745),
    "pai_dos_pobres": (35, 655),
    "patrono_das_artes": (74, 790),
    "peregrino_do_sal": (54, 840),
    "presidente_da_lua": (35, 815),
    "rainha_do_rio": (39, 880),
    "reformador_do_reino": (22, 800),
    "senhor_do_canal": (43, 705),
    "senhora_das_estradas": (109, 800),
    "voz_das_aldeias": (51, 835),
}


def cinza(imagem):
    return np.asarray(imagem.convert("L"), dtype=np.float32) / 255.0


def nivel_do_fundo(a):
    faixa = max(3, min(a.shape) // 40)
    borda = np.concatenate([a[:faixa, :].ravel(), a[-faixa:, :].ravel(),
                            a[:, :faixa].ravel(), a[:, -faixa:].ravel()])
    return float(np.median(borda))


def medir_cabeca(imagem, ident=""):
    """Devolve topo da coroa, queixo e centro da cabeca, em pixels do bruto.

    O topo da coroa e a primeira linha com tinta de verdade (4% da largura): as paredes dos
    brutos tem vinheta fraca nas quinas. O queixo vem de MEDIDO, lido na regua_do_queixo.png:
    por contraste ele nao se acha, porque o colar e a barba escurecem a mesma faixa do pescoco.
    Sem medida, cai num queixo generico a 64% da altura, que so encolhe mais o busto.
    """
    a = cinza(imagem)
    altura, largura = a.shape
    fundo = nivel_do_fundo(a)
    tinta = a < fundo - LIMIAR
    por_linha = tinta.sum(axis=1) / float(largura)
    topo_detectado = 0
    for y in range(altura):
        if por_linha[y] >= 0.04:
            topo_detectado = y
            break
    largura_max = float(tinta.sum(axis=1).max()) if tinta.any() else float(largura)
    if ident in MEDIDO:
        topo, queixo = MEDIDO[ident]
    else:
        topo = topo_detectado
        queixo = topo + int(altura * 0.64)
    topo = max(0, min(altura - 1, topo))
    queixo = max(topo + 1, min(altura, queixo))
    colunas = tinta[topo:queixo].sum(axis=0)
    if colunas.sum() > 0:
        centro_x = float((np.arange(largura) * colunas).sum() / colunas.sum())
    else:
        centro_x = largura * 0.5
    return {"fundo": fundo, "topo": topo, "queixo": queixo, "centro_x": centro_x,
            "largura_max": largura_max, "topo_detectado": topo_detectado}


def cor_do_papel(imagem):
    """Tom claro da parede, tirado do anel da borda do bruto.

    O preenchimento em volta do busto usa este tom, e nao a ultima coluna da imagem: a parede
    dos brutos tem vinheta, entao repetir a borda levava para o papel um tom mais escuro que a
    zona morta das duas tintas, e a faixa ficava com um retangulo visivel. Com o tom claro da
    parede, tudo em volta cai no papel chapado e a emenda desaparece.
    """
    a = np.asarray(imagem.convert("RGB"), dtype=np.float32)
    altura, largura = a.shape[:2]
    faixa = max(2, int(round(min(altura, largura) * 0.025)))
    anel = np.concatenate([a[:faixa].reshape(-1, 3), a[-faixa:].reshape(-1, 3),
                           a[:, :faixa].reshape(-1, 3), a[:, -faixa:].reshape(-1, 3)])
    return np.percentile(anel, 75, axis=0)


def tons_da_parede(interior, papel):
    """Tom da parede linha a linha e coluna a coluna, so com os pixels claros.

    A parede dos brutos nao e lisa: tem vinheta e as vezes uma gravura de fundo mais escura.
    Preencher a faixa com um tom unico deixava um retangulo; este tom acompanha a parede do
    lado de dentro da emenda, ignorando o que e busto.
    """
    brilho = interior.mean(axis=2)
    limiar = float(np.mean(papel)) * 0.86
    claro = brilho >= limiar
    altura, largura = brilho.shape
    banda = max(6, min(48, largura // 8, altura // 8))

    def por_linha(pedaco, claro_pedaco):
        sujo = np.where(claro_pedaco[..., None], pedaco, np.nan)
        with np.errstate(all="ignore"):
            tom = np.nanmedian(sujo, axis=1)
        bons = claro_pedaco.sum(axis=1) >= max(2, pedaco.shape[1] // 4)
        tom[~bons] = np.nan
        return tom

    def sem_buraco(tom, padrao):
        tom = np.array(tom, dtype=np.float32)
        vazio = np.isnan(tom).any(axis=1)
        if vazio.all():
            return np.tile(padrao, (tom.shape[0], 1))
        indices = np.where(~vazio)[0]
        for canal in range(3):
            tom[:, canal] = np.interp(np.arange(tom.shape[0]), indices, tom[indices, canal])
        if tom.shape[0] >= 9:
            janela = np.ones(9, dtype=np.float32) / 9.0
            for canal in range(3):
                tom[:, canal] = np.convolve(tom[:, canal], janela, mode="same")
                tom[:4, canal] = tom[4, canal]
                tom[-4:, canal] = tom[-5, canal]
        return tom

    esquerda = sem_buraco(por_linha(interior[:, :banda], claro[:, :banda]), papel)
    direita = sem_buraco(por_linha(interior[:, -banda:], claro[:, -banda:]), papel)
    topo = sem_buraco(por_linha(interior[:banda, :].transpose(1, 0, 2),
                                claro[:banda, :].transpose(1, 0)), papel)
    base = sem_buraco(por_linha(interior[-banda:, :].transpose(1, 0, 2),
                                claro[-banda:, :].transpose(1, 0)), papel)
    return esquerda, direita, topo, base


def _md5(caminho):
    with open(caminho, "rb") as arquivo:
        return hashlib.md5(arquivo.read()).hexdigest()


def carregar_medidas():
    """Le o JSON de enquadramento que ja esta no disco, para nao perder carimbo de outro script."""
    if not os.path.exists(MEDIDAS):
        return {}
    try:
        with open(MEDIDAS, encoding="utf-8") as arquivo:
            return json.load(arquivo)
    except (ValueError, OSError):
        return {}


def carimbo(medidas, ident, caminho):
    """Anota o md5 do arquivo instalado. A prova do jogo confere esse carimbo: placa trocada a mao
    ou humor gerado sobre a placa antiga nao passam por enquadrados."""
    arquivos = medidas.get(ident, {}).get("arquivos", {})
    arquivos[os.path.basename(caminho)] = _md5(caminho)
    medidas.setdefault(ident, {})["arquivos"] = arquivos


def gravar_medidas(medidas):
    """Grava as medidas preservando os carimbos que outro script ja pos no arquivo."""
    antigo = carregar_medidas()
    for ident, dados in medidas.items():
        arquivos = antigo.get(ident, {}).get("arquivos", {})
        arquivos.update(dados.get("arquivos", {}))
        dados["arquivos"] = arquivos
    with open(MEDIDAS, "w", encoding="utf-8", newline="\n") as arquivo:
        json.dump(medidas, arquivo, ensure_ascii=False, indent=1)


def enquadrar(imagem, ident=""):
    """Busto inteiro no quadrado, com a parede continuada em volta."""
    medida = medir_cabeca(imagem, ident)
    bruto = imagem.convert("RGB")
    largura, altura = bruto.size
    span = max(1, medida["queixo"] - medida["topo"])
    escala = min(1.0, FRACAO_DO_BUSTO * LADO / span)
    novo_largura = max(1, int(round(largura * escala)))
    novo_altura = max(1, int(round(altura * escala)))
    reduzida = bruto.resize((novo_largura, novo_altura), Image.LANCZOS)
    ox = int(round(LADO * 0.5 - medida["centro_x"] * escala))
    oy = int(round(LADO * MARGEM_DE_CIMA - medida["topo"] * escala))
    a = np.asarray(reduzida, dtype=np.float32)
    papel = cor_do_papel(bruto)
    x0, y0 = max(0, ox), max(0, oy)
    x1 = min(LADO, ox + novo_largura)
    y1 = min(LADO, oy + novo_altura)
    if x1 <= x0 or y1 <= y0:
        raise ValueError("enquadramento vazio para %s" % (medida,))
    interior = a[y0 - oy:y1 - oy, x0 - ox:x1 - ox]
    esquerda, direita, topo, base = tons_da_parede(interior, papel)
    tela = np.empty((LADO, LADO, 3), dtype=np.float32)
    tela[:, :, :] = papel[None, None, :]
    tela[y0:y1, x0:x1] = interior
    if x0 > 0:
        tela[y0:y1, :x0, :] = esquerda[:, None, :]
    if x1 < LADO:
        tela[y0:y1, x1:, :] = direita[:, None, :]
    if y0 > 0:
        topo_cheio = np.empty((y0, LADO, 3), dtype=np.float32)
        topo_cheio[:, :, :] = papel[None, None, :]
        topo_cheio[:, x0:x1, :] = topo[None, :, :]
        if x0 > 0:
            topo_cheio[:, :x0, :] = 0.5 * (esquerda[:1, None, :] + topo[:1, None, :])
        if x1 < LADO:
            topo_cheio[:, x1:, :] = 0.5 * (direita[:1, None, :] + topo[-1:, None, :])
        tela[:y0, :, :] = topo_cheio
    if y1 < LADO:
        base_cheia = np.empty((LADO - y1, LADO, 3), dtype=np.float32)
        base_cheia[:, :, :] = papel[None, None, :]
        base_cheia[:, x0:x1, :] = base[None, :, :]
        if x0 > 0:
            base_cheia[:, :x0, :] = 0.5 * (esquerda[-1:, None, :] + base[:1, None, :])
        if x1 < LADO:
            base_cheia[:, x1:, :] = 0.5 * (direita[-1:, None, :] + base[-1:, None, :])
        tela[y1:, :, :] = base_cheia
    quadro = Image.fromarray(np.clip(tela, 0, 255).astype(np.uint8), "RGB")
    detalhe = dict(medida)
    detalhe.update({"escala": round(escala, 3), "deslocamento": [ox, oy],
                    "topo_no_quadro": round((oy + medida["topo"] * escala) / LADO, 3),
                    "queixo_no_quadro": round((oy + medida["queixo"] * escala) / LADO, 3)})
    return quadro, detalhe


def moldura(imagem, lado):
    """Margem de tinta no quadro: nenhuma linha ou coluna da borda pode ter tinta."""
    a = cinza(imagem)
    fundo = nivel_do_fundo(a)
    tinta = a < fundo - LIMIAR
    faixa = max(1, lado // 40)
    return (float(tinta[:faixa, :].mean()), float(tinta[-faixa:, :].mean()),
            float(tinta[:, :faixa].mean()), float(tinta[:, -faixa:].mean()))


def brutos_da_base():
    """Os dezesseis brutos do busto: onze do lote e cinco das bases refeitas."""
    saida = {}
    with open(os.path.join(AQUI, "..", "..", "data", "sim", "lideres.json"),
              encoding="utf-8") as arquivo:
        ids = [lider["id"] for lider in json.load(arquivo)]
    for ident in ids:
        caminho = os.path.join(LOTE, "bruto_%s.png" % ident)
        if not os.path.exists(caminho):
            continue
        saida[ident] = caminho
    return saida


def bruto_da_base_refeita(ident):
    caminho = os.path.join(EXPRESSOES, "bruto_%s__base.png" % ident)
    return caminho if os.path.exists(caminho) else ""


def main():
    modo = sys.argv[1] if len(sys.argv) > 1 else "--medir"
    fontes = brutos_da_base()
    for ident in ("imperador_do_estandarte", "presidente_da_lua", "reformador_do_reino",
                  "peregrino_do_sal", "voz_das_aldeias"):
        nova = bruto_da_base_refeita(ident)
        if nova:
            fontes[ident] = nova
    if not fontes:
        print("sem brutos em %s" % LOTE)
        return
    medidas = {}
    quadros = {}
    for ident, caminho in sorted(fontes.items()):
        with Image.open(caminho) as bruto:
            quadro, detalhe = enquadrar(bruto, ident)
        medidas[ident] = detalhe
        quadros[ident] = quadro
        topo, base, esquerda, direita = moldura(quadro, LADO)
        print("%-26s topo=%3d queixo=%4d span=%4d esc=%.3f moldura=%.4f/%.4f/%.4f/%.4f"
              % (ident, detalhe["topo"], detalhe["queixo"],
                 detalhe["queixo"] - detalhe["topo"], detalhe["escala"],
                 topo, base, esquerda, direita),
              flush=True)
    if modo == "--medir":
        return
    if modo == "--quads":
        destino_lote = os.path.join(LOTE, "quads")
        destino_exp = os.path.join(EXPRESSOES, "quads")
        os.makedirs(destino_lote, exist_ok=True)
        os.makedirs(destino_exp, exist_ok=True)
        for ident, quadro in quadros.items():
            # A trava de cor acontece depois da reducao a 512, como no lote_16. O espelho dos
            # dois canhotos entra aqui tambem: o quad e a foto de trabalho do img2img, e ela
            # tem de ser a mesma placa que o jogo desenha, senao a proxima rodada de humor
            # nasce com o rosto virado para o lado errado.
            placa = travar(quadro.resize((PLACA, PLACA), Image.LANCZOS))
            if ident in ESPELHAR:
                placa = placa.transpose(Image.FLIP_LEFT_RIGHT)
            placa.save(os.path.join(destino_lote, "%s.png" % ident))
            placa.save(os.path.join(destino_exp, "%s__base.png" % ident))
        print("gravadas %d placas em %s e %s" % (len(quadros), destino_lote, destino_exp))
        return
    if modo == "--instalar":
        # Instala direto em assets/retratos: enquadra o bruto, reduz a 512, trava a cor, passa
        # para as duas tintas e so entao espelha os dois canhotos (o bruto deles ja vem na
        # orientacao certa, o espelho e so para a placa ficar olhando para a esquerda).
        os.makedirs(ASSETS, exist_ok=True)
        os.makedirs(os.path.join(LOTE, "quads"), exist_ok=True)
        for ident, quadro in sorted(quadros.items()):
            placa = travar(quadro.resize((PLACA, PLACA), Image.LANCZOS))
            placa.save(os.path.join(LOTE, "quads", "%s.png" % ident))
            tinta = duas_tintas(placa.convert("RGB"))
            if ident in ESPELHAR:
                tinta = tinta.transpose(Image.FLIP_LEFT_RIGHT)
            destino = os.path.join(ASSETS, "%s.png" % ident)
            tinta.save(destino)
            carimbo(medidas, ident, destino)
        print("instaladas %d placas em %s" % (len(quadros), ASSETS))
        gravar_medidas(medidas)
        print("medidas %s" % MEDIDAS)
        return
    # --folha: antes (placa no jogo) e depois (enquadrada, duas tintas), grande e na tela.
    linhas = len(quadros)
    altura_linha = 232
    folha = Image.new("RGB", (16 + 232 + 232 + 200, 48 + linhas * altura_linha), (245, 238, 224))
    desenho = ImageDraw.Draw(folha)
    desenho.text((16, 16), "atual no jogo 512", font=FONTE, fill=TINTA_TEXTO)
    desenho.text((248, 16), "enquadrada 512", font=FONTE, fill=TINTA_TEXTO)
    desenho.text((480, 16), "na placa de 168", font=FONTE, fill=TINTA_TEXTO)
    for indice, ident in enumerate(sorted(quadros)):
        y = 48 + indice * altura_linha
        atual = os.path.join(ASSETS, "%s.png" % ident)
        if os.path.exists(atual):
            with Image.open(atual) as velha:
                folha.paste(velha.convert("RGB").resize((200, 200), Image.LANCZOS), (16, y))
        nova = duas_tintas(quadros[ident].convert("RGB"))
        folha.paste(nova.resize((200, 200), Image.LANCZOS), (248, y))
        folha.paste(nova.resize((168, 168), Image.LANCZOS), (480, y))
        desenho.text((480, y + 172), ident, font=FONTE, fill=TINTA_TEXTO)
    folha.save(FOLHA)
    print("prancha %s %dx%d" % (FOLHA, folha.width, folha.height))
    with open(MEDIDAS, "w", encoding="utf-8", newline="\n") as arquivo:
        json.dump(medidas, arquivo, ensure_ascii=False, indent=1)


if __name__ == "__main__":
    main()
