# -*- coding: utf-8 -*-
"""Expressoes dos dezesseis lideres: base refeita de cinco e tres humores nos dezesseis.

O dono pediu no turno 54 que o retrato mude conforme a negociacao: raiva quando a guerra e
declarada, desconfianca quando a relacao esfria, rosto aberto quando ela melhora. A gravura
a buril do lote_16 continua sendo a receita; o que muda e a frase de expressao no fim do
pedido e a semente, para o rosto nao repetir o mesmo clique.

Sai em saidas/expressoes, separado do lote aprovado: nada aqui toca assets/retratos.

Uso:
    python ferramentas/retratos/lote_expressoes.py --gerar       # o que falta
    python ferramentas/retratos/lote_expressoes.py --gerar --refazer
    python ferramentas/retratos/lote_expressoes.py --exportar    # duas tintas, 512 px
"""
import hashlib
import json
import os
import subprocess
import sys
import time

from PIL import Image, ImageOps

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)

from piloto_sdxl import MODELO, NEGATIVO, SD  # noqa: E402
from piloto_sdxl_v2 import ESTILO_GRAVURA  # noqa: E402
from travar_sdxl import medidas, travar  # noqa: E402
from duas_tintas import duas_tintas  # noqa: E402

RAIZ = os.path.join(AQUI, "saidas", "expressoes")
QUADS = os.path.join(RAIZ, "quads")
REGISTRO = os.path.join(RAIZ, "expressoes.json")
LADO = 512

# Os mesmos dezesseis do lote_16, com quatro frases corrigidas pelo que saiu errado:
# o diadema de perolas virou mulher em Constantino, o chapeu cinza envelheceu Kennedy,
# a peruca de po virou caricatura em Pombal e o barrete de Gandhi virou desenho animado.
# A quinta troca e a pessoa: Rigoberta Menchu esta viva, entao a Maya passa a ser
# Yohl Ik'nal, rainha de Palenque no seculo VII.
LIDERES = {
    "rainha_do_rio": (
        "a tall Egyptian headdress with a uraeus cobra and a translucent veil over braided black "
        "hair, worn by Hatshepsut, pharaoh queen of Egypt, 45 years old, slender face, warm light "
        "brown skin, gold collar necklace, pale linen dress", 4301),
    "general_de_ferro": (
        "a gold laurel wreath on the head of Julius Caesar, Roman general, 50 years old, lean "
        "severe face, receding grey hair, deep red embroidered wool toga, gold clasp, thin mouth",
        4302),
    "guardia_do_bosque": (
        "a tall quetzal feather headdress over long black hair, worn by K'inich Janaab Pakal, Maya "
        "king of Palenque, 60 years old, broad flat face, deep bronze skin, jade ear flares, jade "
        "bead collar, cotton mantle", 4303),
    "senhora_das_estradas": (
        "a plain dark wool round cap on the head of Thomas Jefferson, American statesman, 55 years "
        "old, long thin face, ruddy fair skin, thin lips, grey eyes, high collar of white linen, "
        "dark coat", 4304),
    "mestre_dos_astros": (
        "a wide brimmed black felt hat on the head of Infante Dom Henrique of Portugal, navigator "
        "prince, 45 years old, narrow weathered face, pale skin, thin mouth, plain dark tunic with "
        "a gold cross", 4305),
    "arauto_do_templo": (
        "a wrapped silk turban with a single gold jewel on the head of Ashoka, Mauryan emperor of "
        "India, 50 years old, round calm face, warm brown skin, short beard, plain white cotton "
        "robe", 4306),
    "forjador_do_vale": (
        "a small gold diamond diadem over dark hair parted in the middle, worn by Queen Victoria of "
        "England, 40 years old, round soft face, pale skin, small mouth, black lace mourning dress "
        "with a white lace collar", 4307),
    "patrono_das_artes": (
        "a modest imperial crown of gold leaves and a short grey beard, worn by Dom Pedro II, "
        "emperor of Brazil, 50 years old, long pale face, blue eyes, dark green military coat with "
        "gold embroidery", 4308),
    "senhor_do_canal": (
        "a plain dark military cap on the head of Gamal Abdel Nasser, Egyptian president, 45 years "
        "old, strong square face, olive skin, short black hair, khaki military shirt with "
        "epaulettes", 4309),
    "imperador_do_estandarte": (
        "a plain gold laurel wreath on short dark hair, worn by Constantine the Great, Roman "
        "emperor, 45 years old, long strong face, square jaw, thick neck, clean shaven, purple "
        "woollen cloak with gold clasp", 4310),
    "voz_das_aldeias": (
        "a woven Maya headdress wound like a turban in red and blue thread with a single jade bead, "
        "worn by Yohl Ik'nal, Maya queen of Palenque, 40 years old, oval face, warm brown skin, "
        "dark eyes, embroidered huipil blouse with red and yellow flowers", 4311),
    "presidente_da_lua": (
        "short thick brown hair neatly combed, no hat, worn by John F. Kennedy, American president, "
        "45 years old, long thin handsome face, fair skin, dark suit, white shirt, narrow tie",
        4312),
    "reformador_do_reino": (
        "a powdered white wig with a small gold coronet on the head of the Marquis of Pombal, "
        "Portuguese statesman, 55 years old, heavy square jowled face, straight strong nose, dark "
        "eyes, black velvet coat with gold buttons", 4313),
    "peregrino_do_sal": (
        "a plain white homespun cotton shawl over the shoulders of Mahatma Gandhi, 60 years old, "
        "thin gaunt face, dark brown skin, small round wire spectacles, shaved head", 4314),
    "defensor_da_ilha": (
        "a black bowler hat with a rounded brim on the head of Winston Churchill, British prime "
        "minister, 65 years old, round heavy face, pink pale skin, sparse grey hair, dark three "
        "piece suit, polka dot bow tie", 4315),
    "pai_dos_pobres": (
        "a dark felt fedora with a wide brim on the head of Getulio Vargas, Brazilian statesman, 55 "
        "years old, full round face, light brown skin, thin moustache, dark wool suit, white shirt "
        "collar, gold tie pin", 4316),
}

# Só estes cinco têm a base refeita: os quatro que saíram errados e a Maya que trocou de pessoa.
BASES_A_REFAZER = [
    "imperador_do_estandarte",
    "presidente_da_lua",
    "reformador_do_reino",
    "peregrino_do_sal",
    "voz_das_aldeias",
]

HUMORES = {
    "raiva": ("furious angry expression, deep frown, bared teeth, glaring, clenched jaw, "
              "furrowed brow, hostile stare"),
    "desconfiado": ("narrow eyed suspicious look, sidelong glance, pursed lips, raised brow, "
                    "wary and cold"),
    "amigo": "broad warm smile, laughing friendly eyes, relaxed open face, cheerful",
}

PREFIXO = "strict side profile facing left, head and shoulders, "
POSICAO = {ident: indice for indice, ident in enumerate(LIDERES)}

# Receita de 07/12/2026, medida em dois ensaios (saidas/ensaio): semente solta dava expressao
# forte mas trocava o rosto e o adorno de onze lideres; a mesma semente do retrato parado
# segurava a pessoa e nao mexia na cara. O img2img a partir da placa aprovada com forca 0,65
# manteve turban, chapeu e rosto e ainda mudou a testa e a boca. Acima de 0,8 a chapa ganha
# mancha de papel no fundo e o adorno comeca a trocar de forma.
FORCA = 0.65
# O perfil estrito come parte da expressao na placa de 168 px. O peso do traco devolve o
# degrau sem mexer no papel nem na cor: guerra carrega mais buril, amizade alivia.
PESO_POR_HUMOR = {"raiva": 0.78, "desconfiado": 0.95, "amigo": 1.15, "base": 1.0}
PAPEL = (245, 238, 224)


def placa_base(ident):
    """Chapa de onde o humor sai: a base refeita deste lote ou a placa ja aprovada no jogo."""
    nova = os.path.join(RAIZ, "duas_tintas", "%s__base.png" % ident)
    if ident in BASES_A_REFAZER and os.path.exists(nova):
        return nova
    return os.path.join(AQUI, "..", "..", "assets", "retratos", "%s.png" % ident)


def tela_para_img2img(caminho_placa):
    """Leva a placa quadrada para o quadro de 832x1216 do gerador, no mesmo enquadramento.

    O lote recorta o quadrado pelo alto da imagem de 832x1216, entao a placa e o topo do
    quadro: colar a placa no alto devolve o enquadramento original e o recorte do fim cai no
    mesmo lugar. O resto do quadro vira papel.
    """
    tela = Image.new("RGB", (832, 1216), PAPEL)
    with Image.open(caminho_placa) as placa:
        tela.paste(placa.convert("RGB").resize((832, 832), Image.LANCZOS), (0, 0))
    return tela


def chamar(pedido, semente, destino, inicio=None, forca=None):
    """Uma imagem no sd-cli. Com `inicio`, vira img2img e `forca` decide quanto solta."""
    comando = [SD, "-m", MODELO, "-p", ESTILO_GRAVURA + pedido, "-n", NEGATIVO,
               "-W", "832", "-H", "1216", "--steps", "30", "--cfg-scale", "6.0",
               "-s", str(semente), "-o", destino,
               "--backend", "diffusion=vulkan0", "--log-level", "warn"]
    if inicio:
        comando += ["-i", inicio, "--strength", str(forca if forca is not None else FORCA)]
    relogio = time.time()
    r = subprocess.run(comando, capture_output=True, text=True, errors="replace")
    if r.returncode != 0 or not os.path.exists(destino):
        print("FALHOU rc=%s %s" % (r.returncode, r.stderr[-800:]), flush=True)
        return None
    return round(time.time() - relogio, 1)


def quadrado(caminho_bruto, destino):
    """Mesmo recorte do lote_16: quadrado pelo alto da imagem, trava de cor, 512 px."""
    with Image.open(caminho_bruto) as im:
        im = im.convert("RGB")
        if im.width >= im.height:
            esquerda = (im.width - im.height) // 2
            caixa = (esquerda, 0, esquerda + im.height, im.height)
        else:
            caixa = (0, 0, im.width, im.width)
        recortada = im.crop(caixa).resize((LADO, LADO), Image.LANCZOS)
    recortada = travar(recortada)
    recortada.save(destino)
    return recortada


def tarefas():
    """Lista de (chave, id, humor, assunto, semente): cinco bases e quarenta e oito humores.

    O humor usa a semente do rosto parado e a placa aprovada como inicio: semente solta trocava
    a pessoa, e a placa e o que segura turban, chapeu e formato do rosto.
    """
    saida = []
    for ident in BASES_A_REFAZER:
        assunto, semente = LIDERES[ident]
        saida.append(("%s__base" % ident, ident, "base", assunto, semente))
    for ident, (assunto, semente) in LIDERES.items():
        for humor, cauda in HUMORES.items():
            saida.append(("%s__%s" % (ident, humor), ident, humor, assunto + ", " + cauda,
                          semente))
    return saida


def gerar_tudo(refazer, so_humores=False):
    os.makedirs(QUADS, exist_ok=True)
    registros = {}
    if os.path.exists(REGISTRO) and not refazer:
        with open(REGISTRO, encoding="utf-8") as arquivo:
            registros = json.load(arquivo).get("quadros", {})
    lista = tarefas()
    if so_humores:
        # `--refazer` com `--so-humores` refaz so os quarenta e oito humores e deixa as cinco
        # bases escolhidas a mao em paz: foi assim que a base do Pombal sobreviveu ao lote.
        lista = [tarefa for tarefa in lista if tarefa[2] != "base"]
    inicio_lote = time.time()
    telas = {}
    for chave, ident, humor, assunto, semente in lista:
        bruto = os.path.join(RAIZ, "bruto_%s.png" % chave)
        quad = os.path.join(QUADS, "%s.png" % chave)
        if os.path.exists(quad) and os.path.exists(bruto) and not refazer:
            print("PRONTO %-34s (ja existe)" % chave, flush=True)
            continue
        pedido = PREFIXO + assunto
        origem = None
        if humor != "base":
            if ident not in telas:
                telas[ident] = os.path.join(RAIZ, "inicio_%s.png" % ident)
                placa = placa_base(ident)
                if not os.path.exists(placa):
                    print("SEM PLACA %s em %s" % (ident, placa), flush=True)
                    continue
                tela_para_img2img(placa).save(telas[ident])
            origem = telas[ident]
        segundos = chamar(pedido, semente, bruto, inicio=origem)
        if segundos is None:
            print("FALHOU %s" % chave, flush=True)
            continue
        quadrado(bruto, quad)
        with Image.open(bruto) as im:
            saturacao_bruta, acima_bruta = medidas(im.convert("RGB"))
        with Image.open(quad) as im:
            saturacao, acima = medidas(im.convert("RGB"))
        registros[chave] = {
            "lider": ident,
            "humor": humor,
            "bruto": bruto.replace("\\", "/"),
            "quadrado": quad.replace("\\", "/"),
            "sha256_bruto": hashlib.sha256(open(bruto, "rb").read()).hexdigest(),
            "sha256_quadrado": hashlib.sha256(open(quad, "rb").read()).hexdigest(),
            "modelo": os.path.basename(MODELO),
            "passos": 30,
            "cfg": 6.0,
            "tamanho": [832, 1216],
            "semente": semente,
            "segundos": segundos,
            "receita": "img2img %.2f sobre a placa" % FORCA if origem else "txt2img",
            "inicio": os.path.relpath(origem, AQUI).replace("\\", "/") if origem else "",
            "assunto": pedido,
            "saturacao_bruta": round(saturacao_bruta, 1),
            "saturacao_travada": round(saturacao, 1),
            "acima_de_25_bruta": round(acima_bruta, 1),
            "acima_de_25_travada": round(acima, 1),
        }
        with open(REGISTRO, "w", encoding="utf-8", newline="\n") as arquivo:
            json.dump({"quadros": registros}, arquivo, ensure_ascii=False, indent=1)
        restantes = len(lista) - len(registros)
        print("LOTE %-34s %5.1fs s=%.1f->%.1f alto=%.0f%%->%.0f%% faltam=%d decorrido=%.0fs"
              % (chave, segundos, saturacao_bruta, saturacao, acima_bruta, acima,
                 max(0, restantes), time.time() - inicio_lote), flush=True)
    print("FIM %d de %d em %.0fs" % (len(registros), len(lista), time.time() - inicio_lote))
    print("registro %s" % REGISTRO)


ESPELHAR = {"general_de_ferro", "guardia_do_bosque"}


def exportar():
    """Duas tintas em 512 px, sem espelhar: o espelho ja vem do bruto.

    A placa base instalada em assets/retratos e que entra no img2img, e ela ja esta virada
    para a esquerda (o espelho dos dois canhotos acontece no enquadrar.py). Espelhar de novo
    aqui virava espelho duplo: general_de_ferro e guardia_do_bosque olhavam para a direita
    so nas placas de humor, e a cara trocava de lado junto com a expressao.

    O peso do traco muda por humor: guerra carrega mais tinta, amizade alivia. Sem isso a
    chapa de raiva e a parada ficavam quase iguais na placa de 168 px.
    """
    destino = os.path.join(RAIZ, "duas_tintas")
    os.makedirs(destino, exist_ok=True)
    quantos = 0
    for caminho in sorted(os.listdir(QUADS)):
        if not caminho.endswith(".png"):
            continue
        chave = caminho[:-4]
        ident, _, humor = chave.partition("__")
        foto = Image.open(os.path.join(QUADS, caminho))
        duas_tintas(foto, PESO_POR_HUMOR.get(humor or "base", 1.0)).save(
            os.path.join(destino, caminho))
        quantos += 1
    print("exportados %d em %s" % (quantos, destino))


if __name__ == "__main__":
    if "--exportar" in sys.argv:
        exportar()
    else:
        gerar_tudo("--refazer" in sys.argv, "--so-humores" in sys.argv)
