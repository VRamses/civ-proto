# -*- coding: utf-8 -*-
"""Confere que toda peca 3D tem fonte versionada, e que a fonte declara a contagem certa.

A arte 3D do jogo tem duas fontes, e so duas: o texto `.forma` (motor de modelagem
por codigo, `ferramentas/forma/`) e o script de Blender (`ferramentas/blender/`). O
`.glb` de `assets/modelos/` e o produto: o jogo le o produto, ninguem le a fonte em
tempo de execucao. Sem esta conferencia, tres erros passam calados:

  1. Peca sem fonte. O `.glb` esta no repositorio e o texto que o gerou nao, entao a
     peca nao pode ser refeita. Era o caso das seis pecas de infantaria antiga, que
     hoje vem do Blender e tem script versionado.
  2. Fonte aposentada que volta. Quando a peca troca de fonte, o texto antigo
     continua valendo se ninguem o tira: rodar `npx -y forma-3d eval` sobre o
     `batedor.forma` de 08/12/2026 regravaria o `.glb` de 132 triangulos por cima da
     peca de 776 que esta na tela. Por isso a fonte antiga mora em
     `ferramentas/forma/_aposentado/`, que este script nao varre, e a volta dela
     para a pasta viva e reprovada.
  3. Contagem que mente. O cabecalho do `.forma` diz o custo em triangulos, e esse
     numero e o orcamento da peca. Se o texto muda e o numero nao, o orcamento vira
     ficcao: em 09/12/2026 dois cabecalhos estavam errados (arvore_baixa dizia 133
     para uma peca de 134, arvore_folhosa dizia 205 para uma de 208) e quatro nao
     tinham numero nenhum.

O que este script le: o bloco JSON do `.glb`, sem Godot e sem Blender. Conta
triangulo pela accessor de indices (ou pela de posicao, quando a primitiva nao tem
indice), soma vertice pela accessor de posicao da primeira primitiva de cada malha e
le o custo declarado na linha `Custo:` do cabecalho do `.forma`.

O script tambem cobra a versao presa no comando de geracao do `ferramentas/forma/LEIA.md`.
`npx -y forma-3d` sem o `@` pega a ultima publicada, e a 0.4.6 triangula diferente da 0.4.1
em cinco pecas da pasta (blindado 136 para 142, drone 152 para 160, elefante 152 para 168,
helice 156 para 170, mecha 158 para 160): regerar com a versao solta troca a geometria de
cinco pecas do mapa sem erro nenhum aparecer. Com a versao presa, as 25 pecas da pasta viva
reproduzem a contagem do `.glb` instalado.

Uso:
    python ferramentas/checar_fontes.py            # relatorio com a tabela
    python ferramentas/checar_fontes.py --falhar   # codigo 1 se achar problema
"""
import glob
import io
import json
import os
import re
import struct
import sys

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PASTA_GLB = "assets/modelos"
PASTA_FORMA = "ferramentas/forma"
APOSENTADOS = "ferramentas/forma/_aposentado"
LEIA_DA_FORMA = "ferramentas/forma/LEIA.md"
SCRIPT_DOS_SOLDADINHOS = "ferramentas/blender/soldadinhos"
SCRIPT_DAS_CONSTRUCOES = "ferramentas/blender/construcoes.py"
COMANDO_DE_GERACAO = re.compile(r"forma-3d(@\d+\.\d+\.\d+)?.*\beval\b")
VERSAO_PRESA = re.compile(r"forma-3d@(\d+\.\d+\.\d+)")

# As pecas de infantaria que sairam da forma para o Blender. Desde 09/12/2026 as nove saem do
# mesmo construtor parametrico, o soldadinho.py, que recebe o nome da peca por argumento: um
# script por peca virou nove copias da mesma regra. O lanceiro segue no script proprio.
SOLDADINHOS = {
    "arqueiro": "soldadinho.py",
    "besteiro": "soldadinho.py",
    "arqueiro_longo": "soldadinho.py",
    "atlatlista": "soldadinho.py",
    "fuzileiro": "soldadinho.py",
    "batedor": "soldadinho.py",
    "civil": "soldadinho.py",
    "colono": "soldadinho.py",
    "espadachim": "soldadinho.py",
    "fundibulario": "soldadinho.py",
    "guerreiro": "soldadinho.py",
    "lanceiro": "lanceiro_bpy.py",
    "legiao": "soldadinho.py",
    "mosquete": "soldadinho.py",
    "piqueiro": "soldadinho.py",
}
TRIANGULOS_MIN = 700
# Teto do dono, revisto em 09/12/2026: eram 800 por unidade, ele pediu 1.200 para dar cabo do
# serrilhado do escudo e da cabeca.
TRIANGULOS_MAX = 1200
# Teto da infantaria, autorizado pelo dono em 10/12/2026. Vale so para as 14 pecas do
# soldadinho.py, que sao as que aparecem em maior numero no mapa e as que precisam de perfil
# proprio: medidas a 40 pixels de altura, tres pares tinham a mesma silhueta em 10/12/2026.
TRIANGULOS_MAX_INFANTARIA = 2500

# As seis pecas de construcao, todas geradas pelo mesmo script de Blender.
CONSTRUCOES = ["casa", "estudo", "mercado", "muro", "oficina", "torre"]

# Classificacao para os totais: unidade, cenario e construcao somam os 37 arquivos.
UNIDADES = [
    "aereo", "arqueiro", "batedor", "besteiro", "arqueiro_longo", "atlatlista", "fuzileiro", "blindado", "canhao", "carro", "cavalo_leve",
    "cerco", "civil", "colono", "drone", "elefante", "espadachim", "fundibulario",
    "galera",
    "guerreiro", "helice", "lanceiro", "legiao", "mecha", "montado", "mosquete",
    "piqueiro", "veleiro",
]
CENARIO = [
    "arvore", "arvore_baixa", "arvore_folhosa", "arvore_pinheiro",
    "fazenda", "mina", "rocha", "serraria",
]
NUMERO_NO_CABECALHO = re.compile(r"(\d{1,4})\s*tri[a-z]*")


def _geometria(caminho):
    """Devolve (triangulos, vertices, bytes, nomes de no) lidos do bloco JSON."""
    dados = open(caminho, "rb").read()
    if dados[:4] != b"glTF":
        raise SystemExit("nao e GLB: %s" % caminho)
    tamanho = struct.unpack("<I", dados[12:16])[0]
    doc = json.loads(dados[20:20 + tamanho].decode("utf-8"))
    triangulos = 0
    vertices = 0
    for malha in doc.get("meshes", []):
        for prim in malha.get("primitives", []):
            modo = prim.get("mode", 4)
            if "indices" in prim:
                quantos = doc["accessors"][prim["indices"]]["count"]
            else:
                quantos = doc["accessors"][prim["attributes"]["POSITION"]]["count"]
            if modo == 4:
                triangulos += quantos // 3
            elif modo == 5:
                triangulos += max(0, quantos - 2)
        for prim in malha.get("primitives", [])[:1]:
            vertices += doc["accessors"][prim["attributes"]["POSITION"]]["count"]
    nos = [no.get("name", "") for no in doc.get("nodes", [])]
    return triangulos, vertices, len(dados), nos


def _custo_declarado(caminho):
    """Devolve (numero, e_teto) do custo declarado, ou (None, False).

    So vale a linha que comeca com `Custo:`, que e a convencao do LEIA da pasta. Procurar
    o primeiro numero seguido de "triangulos" em qualquer linha do cabecalho da errado: a
    galera.forma conta que a peca fechava em 174 triangulos com a verga atravessando o
    mastro e em 150 com ela so encostada, e o 174 e historia, nao custo.
    """
    for linha in io.open(caminho, encoding="utf-8").read().splitlines():
        limpa = linha.strip().lstrip("#").strip()
        if not limpa:
            continue
        if not limpa.lower().startswith("custo"):
            continue
        achado = NUMERO_NO_CABECALHO.search(limpa)
        if not achado:
            return None, False
        antes = limpa[max(0, achado.start() - 6):achado.start()].lower()
        return int(achado.group(1)), ("ate" in antes)
    return None, False


def _rel(caminho):
    return os.path.relpath(caminho, RAIZ).replace("\\", "/")


def main():
    falhar = "--falhar" in sys.argv[1:]
    problemas = []
    sem_fonte = []
    linhas = []
    totais = {}
    arquivos = 0
    com_fonte = 0

    alvos = sorted(glob.glob(os.path.join(RAIZ, PASTA_GLB, "**", "*.glb"), recursive=True))
    for caminho in alvos:
        arquivos += 1
        rel = _rel(caminho)
        nome = os.path.splitext(os.path.basename(caminho))[0]
        pasta = os.path.basename(os.path.dirname(caminho))
        em_construcao = pasta == "construcao"
        chave = nome
        triangulos, vertices, bytes_, nos = _geometria(caminho)
        classe = ("construcao" if em_construcao and chave in CONSTRUCOES
                  else "cenario" if chave in CENARIO
                  else "unidade" if chave in UNIDADES
                  else "fora da tabela")
        soma = totais.setdefault(classe, [0, 0, 0])
        soma[0] += 1
        soma[1] += triangulos
        soma[2] += vertices
        if len(nos) != 1 or nos[0] not in ("forma_mesh",) + tuple(CONSTRUCOES):
            problemas.append("%s tem %d no(s) de desenho: %s" % (rel, len(nos), ",".join(nos)))

        if chave in SOLDADINHOS:
            script = SCRIPT_DOS_SOLDADINHOS + "/" + SOLDADINHOS[chave]
            fonte = script
            com_fonte += 1
            if not os.path.isfile(os.path.join(RAIZ, script)):
                problemas.append("%s diz vir de %s, que nao existe" % (rel, script))
            if not (TRIANGULOS_MIN <= triangulos <= TRIANGULOS_MAX_INFANTARIA):
                problemas.append("%s tem %d triangulos no .glb e o soldadinho tem de %d a %d"
                                 % (rel, triangulos, TRIANGULOS_MIN, TRIANGULOS_MAX_INFANTARIA))
            viva = os.path.join(RAIZ, PASTA_FORMA, chave + ".forma")
            if os.path.isfile(viva):
                problemas.append("%s vem do Blender mas a fonte aposentada %s.forma esta na "
                                 "pasta viva: rodar a forma regravaria a peca" % (rel, chave))
        elif em_construcao:
            fonte = SCRIPT_DAS_CONSTRUCOES
            com_fonte += 1
            if not os.path.isfile(os.path.join(RAIZ, SCRIPT_DAS_CONSTRUCOES)):
                problemas.append("%s diz vir de %s, que nao existe" % (rel, SCRIPT_DAS_CONSTRUCOES))
        else:
            forma = os.path.join(RAIZ, PASTA_FORMA, chave + ".forma")
            if not os.path.isfile(forma):
                fonte = "SEM FONTE"
                sem_fonte.append(rel)
            else:
                fonte = _rel(forma)
                com_fonte += 1
                declarado, e_teto = _custo_declarado(forma)
                if declarado is None:
                    problemas.append("%s nao declara custo em triangulos no cabecalho" % fonte)
                elif e_teto and triangulos > declarado:
                    problemas.append("%s declara teto de %d triangulos e o .glb tem %d"
                                     % (fonte, declarado, triangulos))
                elif not e_teto and triangulos != declarado:
                    problemas.append("%s declara %d triangulos e o .glb %s tem %d"
                                     % (fonte, declarado, rel, triangulos))
        linhas.append("%-38s %5d tris %5d vert %s" % (rel, triangulos, vertices, fonte))

    aposentados = sorted(glob.glob(os.path.join(RAIZ, APOSENTADOS, "*.forma")))
    for caminho in aposentados:
        nome = os.path.splitext(os.path.basename(caminho))[0]
        if nome not in SOLDADINHOS:
            problemas.append("%s esta aposentado e nao e peca de soldadinho" % _rel(caminho))

    versao = ""
    linhas_do_leia = io.open(os.path.join(RAIZ, LEIA_DA_FORMA), encoding="utf-8").read().splitlines()
    comandos = [l.strip() for l in linhas_do_leia if COMANDO_DE_GERACAO.search(l)]
    if not comandos:
        problemas.append("%s nao mostra comando de geracao" % LEIA_DA_FORMA)
    for comando in comandos:
        presa = VERSAO_PRESA.search(comando)
        if not presa:
            problemas.append("%s documenta comando sem versao presa: %s" % (LEIA_DA_FORMA, comando))
        else:
            versao = presa.group(1)

    for linha in linhas:
        print("  " + linha)
    for item in problemas:
        print("  PROBLEMA: " + item)
    print("FONTES: %d arquivo(s) de .glb, %d com fonte versionada, %d sem fonte, "
          "%d problema(s), %d fonte(s) aposentada(s), forma presa em %s"
          % (arquivos, com_fonte, len(sem_fonte), len(problemas), len(aposentados),
             versao or "versao nenhuma"))
    for classe in ("unidade", "cenario", "construcao"):
        if classe in totais:
            n, tri, vert = totais[classe]
            print("  %-11s %2d peca(s) %6d triangulos %6d vertices" % (classe, n, tri, vert))
    if problemas or sem_fonte:
        print("RESULTADO: falha")
        return 1 if falhar else 0
    print("RESULTADO: ok")
    return 0


if __name__ == "__main__":
    sys.exit(main())
