# -*- coding: utf-8 -*-
"""Acha const de arquivo declarado e nunca usado no CivProto.

Varre os .gd do repositorio (pasta scripts, tools e ferramentas), pega cada
`const NOME` na coluna zero, que e escopo de arquivo, e conta quantas vezes o
nome aparece em qualquer .gd do repositorio, incluindo o uso com ponto
(`RETRATO.ADORNOS`). Tambem diz se o nome aparece fora do .gd, em documento ou
json, para separar codigo morto de nome que so ficou na prosa.

Uso:
    python ferramentas/checar_mortos.py            # relatorio
    python ferramentas/checar_mortos.py --falhar   # codigo 1 se achar morto

`scripts/ui/tokens.gd` fica de fora: e arquivo GERADO (`ferramentas/paleta/gerar_tokens.py`) e
carrega a paleta inteira de proposito, entao const sem uso ali e vocabulario, nao
sobra. O relatorio conta quantos nomes do arquivo gerado estao nessa situacao.
"""
import io
import os
import re
import sys

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PASTAS = ["scripts", "tools", "ferramentas", os.path.join("testes") if
          os.path.isdir(os.path.join(RAIZ, "testes")) else ""]
EXTRA = ["*.md", "*.json", "*.py", "*.cfg", "*.godot", "*.tscn"]
# Arquivo gerado: o catalogo de tokens e a paleta, nao codigo de fluxo.
GERADOS = {os.path.join("scripts", "ui", "tokens.gd")}

DEF = re.compile(r"^const\s+([A-Za-z_]\w*)")


def _gd(raiz):
    for pasta in PASTAS:
        if not pasta:
            continue
        base = os.path.join(raiz, pasta)
        for dirpath, dirnames, filenames in os.walk(base):
            dirnames[:] = [d for d in dirnames if d not in (".godot", "build")]
            for nome in filenames:
                if nome.endswith(".gd"):
                    yield os.path.join(dirpath, nome)


def _outros(raiz):
    achados = []
    for dirpath, dirnames, filenames in os.walk(raiz):
        dirnames[:] = [d for d in dirnames if d not in (".godot", "build", ".git")]
        for nome in filenames:
            if nome.endswith((".md", ".json", ".py", ".cfg", ".godot", ".tscn")):
                achados.append(os.path.join(dirpath, nome))
    return achados


def main():
    arquivos = sorted(_gd(RAIZ))
    textos = {}
    for caminho in arquivos:
        textos[caminho] = io.open(caminho, encoding="utf-8", errors="replace").read()
    outros = _outros(RAIZ)
    textos_outros = {}
    for caminho in outros:
        try:
            textos_outros[caminho] = io.open(caminho, encoding="utf-8",
                                             errors="replace").read()
        except OSError:
            pass

    mortos = []
    do_gerado = 0
    total = 0
    for caminho, texto in textos.items():
        for linha in texto.split("\n"):
            casou = DEF.match(linha)
            if not casou:
                continue
            total += 1
            nome = casou.group(1)
            padrao = re.compile(r"\b%s\b" % re.escape(nome))
            usos = 0
            for outro_caminho, outro_texto in textos.items():
                achou = padrao.findall(outro_texto)
                usos += len(achou)
                if outro_caminho == caminho:
                    usos -= 1  # tira a propria declaracao
            if usos > 0:
                continue
            if os.path.relpath(caminho, RAIZ) in GERADOS:
                do_gerado += 1
                continue
            fora = [os.path.relpath(c, RAIZ) for c, t in textos_outros.items()
                    if padrao.search(t)]
            mortos.append((os.path.relpath(caminho, RAIZ), nome, fora))

    print("const de arquivo: %d" % total)
    print("sem uso em .gd: %d" % len(mortos))
    for caminho, nome, fora in mortos:
        marca = " (citado em %d arquivo(s) fora do .gd)" % len(fora) if fora else ""
        print("  %-24s %-34s %s%s" % (caminho.replace("\\", "/"), nome, "", marca))
    print("no catalogo gerado (vocabulario, ignorado): %d" % do_gerado)
    if "--falhar" in sys.argv and mortos:
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
